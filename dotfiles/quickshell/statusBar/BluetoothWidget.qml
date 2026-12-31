import QtQuick
import QtQuick.Layouts
import ".."

Rectangle{
  id:root
  property bool active:false
  property Item panelAnchor:root
  readonly property bool menuOpen:panel.visible
  implicitWidth:40
  implicitHeight:45
  Layout.minimumWidth:40
  Layout.maximumWidth:40
  radius:6
  color:menuOpen?Qt.alpha(Theme.accent,0.16):Qt.alpha(Theme.foreground,mouse.containsMouse?0.14:0.1)
  onActiveChanged:if(!active)panel.visible=false

  Text{
    anchors.centerIn:parent
    text:BluetoothState.enabled?"󰂯":"󰂲"
    color:BluetoothState.connected.length>0?Theme.accent:Theme.muted
    font.pixelSize:20
  }
  MouseArea{
    id:mouse
    anchors.fill:parent
    hoverEnabled:true
    cursorShape:Qt.PointingHandCursor
    onClicked:panel.toggle(root.panelAnchor)
  }
  BluetoothPanel{id:panel}
}
