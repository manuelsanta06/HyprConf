pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton{
  id:root

  readonly property date now:clock.date
  property var settings:({enabled:false,interval:30,sound:true})
  readonly property bool reminderEnabled:settings.enabled
  readonly property int reminderInterval:settings.interval
  readonly property bool soundEnabled:settings.sound!==false
  property double timerDeadline:0
  property int timerRemaining:0
  property bool timerPaused:false
  property bool timerExpired:false
  property string alarmMonitor:""
  readonly property bool timerActive:timerDeadline>0||timerPaused
  readonly property string timerText:Math.floor(timerRemaining/60)+":"+
    String(timerRemaining%60).padStart(2,"0")
  property bool ready:false
  property bool storageReady:false
  property double lastMinute:-1

  signal showRequested(string monitor,string time)
  signal hideRequested()

  function saveSettings(){
    if(storageReady)settingsFile.setText(JSON.stringify(settings))
  }

  function configureReminder(minutes){
    if(!ready||!Number.isInteger(minutes)||minutes<0||minutes>60)return
    lastMinute=Math.floor(Date.now()/60000)
    settings={enabled:minutes>0,interval:minutes||reminderInterval,sound:soundEnabled}
    hideRequested()
    saveSettings()
  }

  function toggleSound(){
    settings={enabled:reminderEnabled,interval:reminderInterval,sound:!soundEnabled}
    if(!soundEnabled)alarmSound.running=false
    saveSettings()
  }

  function startTimer(minutes){
    if(!Number.isInteger(minutes)||minutes<1||minutes>1440)return
    dismissTimer()
    timerRemaining=minutes*60
    timerPaused=false
    timerDeadline=Date.now()+timerRemaining*1000
  }

  function pauseTimer(){
    if(!timerActive)return
    if(timerPaused){
      timerDeadline=Date.now()+timerRemaining*1000
      timerPaused=false
    }else{
      updateTimer()
      if(timerExpired)return
      timerPaused=true
      timerDeadline=0
    }
  }

  function dismissTimer(){
    timerDeadline=0
    timerRemaining=0
    timerPaused=false
    timerExpired=false
    alarmMonitor=""
    alarmSound.running=false
  }

  function updateTimer(){
    if(!timerDeadline)return
    timerRemaining=Math.max(0,Math.ceil((timerDeadline-Date.now())/1000))
    if(timerRemaining)return
    timerDeadline=0
    alarmMonitor=Hyprland.focusedMonitor?Hyprland.focusedMonitor.name:
      Quickshell.screens.length?Quickshell.screens[0].name:""
    timerExpired=true
    if(soundEnabled)alarmSound.running=true
  }

  Timer{
    interval:250
    repeat:true
    running:root.timerDeadline>0
    onTriggered:root.updateTimer()
  }

  Process{
    id:alarmSound
    command:["pw-play","--volume=0.5","/usr/share/sounds/freedesktop/stereo/complete.oga"]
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
        if(typeof settings.enabled==="boolean"&&Number.isInteger(settings.interval)&&
          settings.interval>=1&&settings.interval<=60)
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
