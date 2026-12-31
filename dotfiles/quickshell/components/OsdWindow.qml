import QtQuick
import Quickshell
import Quickshell.Hyprland

PanelWindow{
  property bool osdActive:false

  // Unmapping an OSD can dismiss unrelated Qt popups. Keep its surface mapped;
  // Hide its content while inactive so Qt can commit a fully transparent frame.
  visible:true
  color:"transparent"
  focusable:false
  exclusionMode:ExclusionMode.Ignore
  mask:Region{}
  contentItem.visible:osdActive
  HyprlandWindow.opacity:osdActive?1:0
}
