pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton{
  id:root

  readonly property date now:clock.date
  property var settings:({enabled:false,interval:30})
  readonly property bool reminderEnabled:settings.enabled
  readonly property int reminderInterval:settings.interval
  property bool ready:false
  property bool storageReady:false
  property double lastMinute:-1

  signal showRequested(string monitor,string time)
  signal hideRequested()

  function configureReminder(minutes){
    if(!ready||![0,15,20,30].includes(minutes))return
    lastMinute=Math.floor(Date.now()/60000)
    settings={enabled:minutes>0,interval:minutes||reminderInterval}
    hideRequested()
    if(storageReady)settingsFile.setText(JSON.stringify(settings))
  }

  function tick(date){
    const minute=Math.floor(date.getTime()/60000)
    const consecutive=minute===lastMinute+1
    lastMinute=minute
    if(!ready||!reminderEnabled||!consecutive||date.getMinutes()%reminderInterval!==0)return
    if(Math.abs(Date.now()-minute*60000)>5000)return
    const monitor=Hyprland.focusedMonitor?Hyprland.focusedMonitor.name:
      Quickshell.screens.length?Quickshell.screens[0].name:""
    if(monitor)showRequested(monitor,Qt.formatTime(date,"HH:mm"))
  }

  SystemClock{
    id:clock
    precision:SystemClock.Minutes
    onDateChanged:root.tick(date)
  }

  Process{
    command:["mkdir","-p",Quickshell.stateDir]
    running:true
    onExited:exitCode=>{
      if(exitCode===0)root.storageReady=true
      else{
        root.ready=true
        console.warn("Could not prepare clock settings directory")
      }
    }
  }

  FileView{
    id:settingsFile
    path:root.storageReady?Quickshell.statePath("clock-reminder.json"):""
    printErrors:false
    onLoaded:{
      try{
        const settings=JSON.parse(text())
        if(typeof settings.enabled==="boolean"&&[15,20,30].includes(settings.interval))
          root.settings=settings
      }catch(error){console.warn("Could not read clock reminder settings:",error)}
      root.lastMinute=Math.floor(Date.now()/60000)
      root.ready=true
    }
    onLoadFailed:{
      root.lastMinute=Math.floor(Date.now()/60000)
      root.ready=true
    }
    onSaveFailed:console.warn("Could not save clock reminder settings")
  }
}
