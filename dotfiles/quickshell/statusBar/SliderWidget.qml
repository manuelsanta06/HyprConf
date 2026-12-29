import QtQuick
import ".."
import QtQuick.Layouts

//common presentation and interaction for level controls
//concrete components handle reading from and writing to the backend
Item{
  id:root

  Layout.fillWidth:true
  implicitHeight:40

  // Whether the parent status bar is visible.
  property bool active:true

  // Normalized value. The visual bar is always clamped to [0,1].
  property real level:0
  property string icon:""
  property string valueText:Math.round(root.level*100)+"%"

  property color backgroundColor:Qt.alpha(Theme.foreground,0.1)
  property color progressColor:Theme.accent
  property color iconColor:root.level>root.iconThreshold?Theme.accentFor:Theme.foreground
  property color valueColor:root.level>root.valueThreshold?Theme.accentFor:Theme.foreground

  property real iconThreshold:0.15
  property real valueThreshold:0.85
  property int leftMargin:12
  property int rightMargin:12
  property int cornerRadius:8
  property bool secondaryActionEnabled:false
  property bool iconActionEnabled:false

  readonly property real visualLevel:Math.max(0,Math.min(1,root.level))

  signal levelRequested(real level)
  signal secondaryActionRequested()
  signal iconRequested()

  function requestLevel(mouse){
    const requestedLevel=Math.max(0,Math.min(1,mouse.x/width));
    root.levelRequested(requestedLevel);
  }

  Rectangle{
    anchors.fill:parent
    color:root.backgroundColor
    radius:root.cornerRadius
    clip:true

    Rectangle{
      width:parent.width*root.visualLevel
      height:parent.height
      color:root.progressColor
      radius:root.cornerRadius

      Behavior on width{
        NumberAnimation{
          duration:150
          easing.type:Easing.OutCubic
        }
      }

      Behavior on color{
        ColorAnimation{duration:200}
      }
    }

    RowLayout{
      anchors.fill:parent
      anchors.leftMargin:root.leftMargin
      anchors.rightMargin:root.rightMargin

      Text{
        id:iconLabel
        text:root.icon
        color:root.iconColor
        font.pixelSize:16

        Behavior on color{
          ColorAnimation{duration:200}
        }
      }

      Item{Layout.fillWidth:true}

      Text{
        text:root.valueText
        color:root.valueColor
        font.pixelSize:11
        font.bold:true

        Behavior on color{
          ColorAnimation{duration:200}
        }
      }
    }

    MouseArea{
      anchors.fill:parent
      preventStealing:true
      acceptedButtons:root.secondaryActionEnabled
        ?Qt.LeftButton|Qt.RightButton
        :Qt.LeftButton

      onPressed:(mouse)=>{
        if(mouse.button===Qt.RightButton){
          root.secondaryActionRequested();
        }else{
          root.requestLevel(mouse);
        }
      }

      onPositionChanged:(mouse)=>{
        if(mouse.buttons&Qt.LeftButton)root.requestLevel(mouse);
      }

      onWheel:(wheel)=>{
        if(!wheel.angleDelta.y){wheel.accepted=false;return;}
        const step=(wheel.modifiers&Qt.ShiftModifier)?0.01:0.05;
        const level=root.level+wheel.angleDelta.y/120*step;
        root.levelRequested(Math.max(0,Math.min(1,level)));
        wheel.accepted=true;
      }
    }

    MouseArea{
      x:root.leftMargin-6
      y:0
      width:iconLabel.width+12
      height:parent.height
      enabled:root.iconActionEnabled
      acceptedButtons:Qt.LeftButton
      cursorShape:Qt.PointingHandCursor
      onClicked:root.iconRequested()
      onWheel:wheel=>wheel.accepted=false
    }
  }
}
