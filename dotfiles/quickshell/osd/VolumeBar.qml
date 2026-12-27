import QtQuick
import QtQuick.Window
import Quickshell
import "../components/"
import ".."

PanelWindow {
  id: volumeOsdWindow
  readonly property real vol:AudioState.volume
  readonly property bool isMuted:AudioState.muted

  visible: osd.isOsdActive
  implicitWidth: osd.width
  implicitHeight: osd.height
  color: "transparent"

  anchors{right:true;top:true}
  margins{top:Screen.height/4*3-osd.height/2}

  Connections{
    target:AudioState
    function onVolumeChanged(){osd.triggerShow()}
    function onMutedChanged(){osd.triggerShow()}
  }

  OsdBar{
    id:osd
    position:"right"
    percentage:Math.round((isNaN(volumeOsdWindow.vol)?0:volumeOsdWindow.vol)*100)
    icon:volumeOsdWindow.isMuted?"󰝟":volumeOsdWindow.vol>0.5?"":""
    accentColor:volumeOsdWindow.isMuted?Theme.muted:(isNaN(volumeOsdWindow.vol)?0:volumeOsdWindow.vol)>1?Theme.error:Theme.accent
  }
}
