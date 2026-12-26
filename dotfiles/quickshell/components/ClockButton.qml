import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

Button{
    id:control
    property bool selected:false
    Layout.fillHeight:true
    focusPolicy:Qt.NoFocus
    padding:6
    contentItem:Text{
      text:control.text
      color:control.selected?Theme.accentFor:Theme.foreground
      font.pixelSize:11
      horizontalAlignment:Text.AlignHCenter
      verticalAlignment:Text.AlignVCenter
    }
    background:Rectangle{
      radius:6
      color:control.selected?Theme.accent:Qt.alpha(Theme.foreground,control.hovered?0.14:0.07)
    }
  }

