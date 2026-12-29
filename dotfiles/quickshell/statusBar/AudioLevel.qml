import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import ".."

RowLayout{
  id:root
  property var node:null
  readonly property var audio:node?node.audio:null
  implicitHeight:28
  spacing:8
  enabled:audio!==null

  Text{
    Layout.preferredWidth:22
    text:root.node&&!root.node.isSink?(root.audio&&root.audio.muted?"󰍭":"󰍬"):
      root.audio&&root.audio.muted?"󰝟":"󰕾"
    color:root.audio&&root.audio.muted?Theme.muted:Theme.accent
    font.pixelSize:16
    horizontalAlignment:Text.AlignHCenter
    MouseArea{
      anchors.fill:parent
      cursorShape:Qt.PointingHandCursor
      onClicked:if(root.audio)root.audio.muted=!root.audio.muted
    }
  }

  Slider{
    id:level
    Layout.fillWidth:true
    Layout.minimumHeight:28
    Layout.maximumHeight:28
    implicitWidth:160
    implicitHeight:28
    from:0
    to:1
    value:root.audio?Math.min(1,root.audio.volume):0
    stepSize:0.01
    onMoved:AudioState.setNodeVolume(root.node,level.value)
    background:Rectangle{
      implicitWidth:160
      implicitHeight:4
      x:level.leftPadding
      y:level.topPadding+(level.availableHeight-height)/2
      width:level.availableWidth
      height:4
      radius:2
      color:Theme.outline
      Rectangle{
        width:parent.width*level.visualPosition
        height:parent.height
        radius:2
        color:root.audio&&root.audio.muted?Theme.muted:Theme.accent
      }
    }
    handle:Rectangle{
      x:level.leftPadding+level.visualPosition*(level.availableWidth-width)
      y:level.topPadding+(level.availableHeight-height)/2
      implicitWidth:10
      implicitHeight:10
      radius:5
      color:Theme.foreground
    }
  }

  Text{
    Layout.preferredWidth:34
    text:Math.round((root.audio?root.audio.volume:0)*100)+"%"
    color:Theme.muted
    font.pixelSize:10
    horizontalAlignment:Text.AlignRight
  }
}
