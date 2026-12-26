import QtQuick
import ".."

OsdBase{
  id:root
  default property alias body:card.data

  position:"bottom"
  height:92
  padding:8
  backgroundColor:"transparent"
  hideDelay:1100
  animationDuration:260
  opacity:state==="visible"?1:0
  Behavior on opacity{NumberAnimation{duration:160;easing.type:Easing.OutCubic}}

  content:[
    Rectangle{
      anchors.fill:parent
      anchors.topMargin:5
      anchors.bottomMargin:-5
      radius:22
      color:"#18000000"
    },
    Rectangle{
      id:card
      anchors.fill:parent
      radius:20
      color:Qt.alpha(Theme.background,0.97)
      border.width:1
      border.color:Qt.alpha(Theme.foreground,0.12)
    }
  ]
}
