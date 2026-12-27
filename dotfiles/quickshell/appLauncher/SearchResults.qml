import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import ".."

ListView{
  id:resultsList
  signal activated(var result)

  spacing:5
  clip:true
  model:[]

  highlightMoveDuration:150
  highlight:Rectangle{color:Theme.accent;radius:8}

  delegate:ItemDelegate{
    id:appDelegate
    width:resultsList.width
    height:50

    background:Rectangle{
      color:Qt.alpha(Theme.surface,0.2)
      radius:8
    }

    required property var modelData
    property string appName:modelData.name
    property string appIcon:modelData.icon

    RowLayout{
      anchors.fill:parent
      anchors.leftMargin:18
      anchors.rightMargin:18
      spacing:15

      IconImage{
        implicitSize:28
        source:Quickshell.iconPath(appIcon,"archlinux-logo")
        Layout.alignment:Qt.AlignVCenter
      }

      Text{
        text:appName
        textFormat:Text.PlainText
        elide:Text.ElideRight
        color:appDelegate.ListView.isCurrentItem?Theme.accentFor:Theme.foreground
        font.pixelSize:18
        Layout.fillWidth:true
        Layout.alignment:Qt.AlignVCenter
      }
    }

    ToolTip.visible:hovered
    ToolTip.delay:500
    ToolTip.text:appName
    onClicked:resultsList.activated(modelData)
  }
}
