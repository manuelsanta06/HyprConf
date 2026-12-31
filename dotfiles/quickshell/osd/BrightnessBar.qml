import QtQuick
import QtQuick.Window
import Quickshell
import "../components"
import ".."

OsdWindow{
  id:brightnessOsdWindow
  osdActive:osd.isOsdActive
  implicitWidth:osd.width
  implicitHeight:osd.height
  anchors{right:true;top:true}
  margins{top:Screen.height/4-osd.height/2}
  Connections{
    target:BrightnessState
    function onLevelChanged(){osd.triggerShow()}
  }

  OsdBar{
    id:osd
    position:"right"
    percentage:Math.round(BrightnessState.level*100)
    icon:"󰃠"
    accentColor:Theme.accentAlt
  }
}
