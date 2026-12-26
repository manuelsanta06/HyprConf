import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

SpinBox{
    id:control
    from:1
    to:1440
    value:15
    editable:true
    Layout.fillWidth:true
    Layout.fillHeight:true
    font.pixelSize:12
    palette.text:Theme.foreground
    palette.base:Qt.alpha(Theme.foreground,0.06)
    palette.button:Theme.background
    palette.buttonText:Theme.foreground
    background:Rectangle{radius:6;color:Qt.alpha(Theme.foreground,0.06)}
  }

