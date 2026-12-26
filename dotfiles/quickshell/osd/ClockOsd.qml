pragma ComponentBehavior:Bound

import QtQuick
import QtQml
import Quickshell
import Quickshell.Wayland
import "../components"
import ".."

Scope{
  Instantiator{
    model:Quickshell.screens

    delegate:PanelWindow{
      required property var modelData
      screen:modelData
      visible:toast.isOsdActive
      implicitWidth:toast.width+24
      implicitHeight:toast.height
      color:"transparent"
      anchors.top:true
      margins.top:9
      exclusionMode:ExclusionMode.Ignore
      focusable:false
      mask:Region{item:toast.keepOpen?toast:null}
      WlrLayershell.layer:WlrLayer.Overlay
      WlrLayershell.namespace:"clock-reminder"

      ToastBase{
        id:toast
        property string time:""
        property real shakeOffset:0
        x:12
        transform:Translate{x:toast.shakeOffset}
        position:"top"
        width:Math.max(timeLabel.implicitWidth,alarmLabel.implicitWidth)+88
        height:toast.keepOpen?128:104
        hideDelay:3000
        keepOpen:ClockState.timerExpired&&ClockState.alarmMonitor===modelData.name
        onKeepOpenChanged:{
          if(keepOpen){show();shake.restart()}
          else{
            shake.stop()
            shakeOffset=0
            if(isOsdActive)hide()
          }
        }

        SequentialAnimation{
          id:shake
          NumberAnimation{target:toast;property:"shakeOffset";to:-8;duration:70}
          NumberAnimation{target:toast;property:"shakeOffset";to:8;duration:100}
          NumberAnimation{target:toast;property:"shakeOffset";to:-5;duration:100}
          NumberAnimation{target:toast;property:"shakeOffset";to:0;duration:70}
        }
        Timer{
          interval:8000
          repeat:true
          running:toast.keepOpen
          onTriggered:shake.restart()
        }
        MouseArea{
          anchors.fill:parent
          enabled:toast.keepOpen
          onClicked:ClockState.dismissTimer()
        }

        Text{
          id:timeLabel
          anchors.horizontalCenter:parent.horizontalCenter
          anchors.verticalCenter:parent.verticalCenter
          anchors.verticalCenterOffset:toast.keepOpen?-12:0
          text:toast.keepOpen?Qt.formatTime(ClockState.now,"HH:mm"):toast.time
          color:Theme.foreground
          font.pixelSize:36
          font.weight:Font.DemiBold
          font.letterSpacing:-1
        }
      }

      Text{
        id:alarmLabel
        parent:timeLabel.parent
        anchors.horizontalCenter:parent.horizontalCenter
        anchors.top:timeLabel.bottom
        anchors.topMargin:4
        visible:toast.keepOpen
        text:"⏱  Time's up"
        color:Theme.accent
        font.pixelSize:13
      }

      Connections{
        target:ClockState
        function onShowRequested(monitor,time){
          if(monitor!==modelData.name||ClockState.timerExpired)return
          toast.time=time
          toast.show()
        }
        function onHideRequested(){if(!toast.keepOpen)toast.hide()}
      }
    }
  }
}
