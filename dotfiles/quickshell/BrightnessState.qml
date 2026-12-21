pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton{
  id:root

  property var snapshot:["",0,0]
  readonly property string device:snapshot[0]
  readonly property int brightness:snapshot[1]
  readonly property int maximum:snapshot[2]
  readonly property real level:maximum>0?brightness/maximum:0
  property int revision:0
  property int pending:-1

  function refresh(){
    revision++
    refreshTimer.restart()
  }

  function setLevel(level){
    if(!device||maximum<=0)return
    pending=Math.round(Math.max(0,Math.min(1,level))*maximum)
    if(!writeTimer.running)writeTimer.start()
  }

  Timer{
    id:refreshTimer
    interval:25
    onTriggered:{
      if(reader.running)return
      reader.revision=root.revision
      reader.running=true
    }
  }

  Process{
    id:reader
    property int revision:0
    command:["brightnessctl","-m","-c","backlight","info"]
    running:true
    stdout:StdioCollector{
      onStreamFinished:{
        if(reader.revision!==root.revision)return
        const fields=text.trim().split("\n")[0].split(",")
        const current=Number(fields[2]),maximum=Number(fields[4])
        if(fields.length>=5&&Number.isFinite(current)&&maximum>0)
          root.snapshot=[fields[0],current,maximum]
      }
    }
    onExited:exitCode=>{
      if(reader.revision!==root.revision)refreshTimer.restart()
      else if(exitCode!==0)root.snapshot=["",0,0]
    }
  }

  Process{
    id:monitor
    command:["stdbuf","-oL","udevadm","monitor","--udev","--subsystem-match=backlight"]
    running:true
    stdout:SplitParser{
      onRead:data=>{if(/^UDEV\s+\[/.test(data))root.refresh()}
    }
    onExited:restartTimer.restart()
  }

  Timer{id:restartTimer;interval:1000;onTriggered:monitor.running=true}

  Timer{
    id:writeTimer
    interval:25
    onTriggered:{
      if(writer.running||root.pending<0)return
      writer.command=["brightnessctl","-q","-c","backlight","-d",root.device,"s",String(root.pending)]
      root.pending=-1
      writer.running=true
    }
  }

  Process{
    id:writer
    onExited:{
      root.refresh()
      if(root.pending>=0)writeTimer.restart()
    }
  }
}
