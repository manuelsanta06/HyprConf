import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

Button{
  id:control
  property bool destructive:false
  Layout.minimumHeight:28
  Layout.maximumHeight:28
  padding:8
  focusPolicy:Qt.NoFocus
  opacity:enabled?1:0.45
  contentItem:Text{
    text:control.text
    color:control.destructive?Theme.error:control.highlighted?Theme.accentFor:Theme.foreground
    font.pixelSize:11
    horizontalAlignment:Text.AlignHCenter
    verticalAlignment:Text.AlignVCenter
  }
  background:Rectangle{
    radius:6
    color:control.highlighted?Theme.accent:Qt.alpha(Theme.foreground,control.hovered?0.12:0.06)
  }
}
