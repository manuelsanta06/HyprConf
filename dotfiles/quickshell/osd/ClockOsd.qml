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
      implicitWidth:toast.width
      implicitHeight:toast.height
      color:"transparent"
      anchors.top:true
      margins.top:9
      exclusionMode:ExclusionMode.Ignore
      focusable:false
      mask:Region{}
      WlrLayershell.layer:WlrLayer.Overlay
      WlrLayershell.namespace:"clock-reminder"

      ToastBase{
        id:toast
        property string time:""
        position:"top"
        width:timeLabel.implicitWidth+48
        height:80
        hideDelay:3000

        Text{
          id:timeLabel
          anchors.centerIn:parent
          text:toast.time
          color:Theme.foreground
          font.pixelSize:36
          font.weight:Font.DemiBold
          font.letterSpacing:-1
        }
      }

      Connections{
        target:ClockState
        function onShowRequested(monitor,time){
          if(monitor!==modelData.name)return
          toast.time=time
          toast.show()
        }
        function onHideRequested(){toast.hide()}
      }
    }
  }
}
