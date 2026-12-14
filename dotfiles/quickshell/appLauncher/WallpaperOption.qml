pragma ComponentBehavior:Bound

import QtQuick
import QtQuick.Controls
import ".."

ComboBox{
  id:control
  property bool selected:false
  signal inputFocusRequested()
  textRole:"label"
  focusPolicy:Qt.NoFocus
  leftPadding:10
  rightPadding:24
  onVisibleChanged:if(!visible&&popup)popup.close()

  contentItem:Text{
    text:control.displayText
    color:control.selected?Theme.accentFor:Theme.accentAlt
    font.pixelSize:12
    verticalAlignment:Text.AlignVCenter
    elide:Text.ElideRight
    textFormat:Text.PlainText
  }
  indicator:Text{
    x:control.width-width-8
    anchors.verticalCenter:parent.verticalCenter
    text:"⌄"
    font.pixelSize:14
    color:control.selected?Theme.accentFor:Theme.accentAlt
  }
  background:Rectangle{
    radius:8
    color:control.selected?Theme.accent:Qt.lighter(Theme.background,control.hovered?1.6:1.25)
  }
  delegate:ItemDelegate{
    required property var modelData
    required property int index
    focusPolicy:Qt.NoFocus
    width:control.width
    height:32
    contentItem:Text{
      text:modelData.label
      color:parent.highlighted?Theme.accentFor:Theme.foreground
      font.pixelSize:12
      verticalAlignment:Text.AlignVCenter
      textFormat:Text.PlainText
    }
    highlighted:control.highlightedIndex===index
    background:Rectangle{radius:6;color:parent.highlighted?Theme.accent:"transparent"}
  }
  popup:Popup{
    y:control.height+4
    width:control.width
    padding:4
    focus:false
    onClosed:control.inputFocusRequested()
    implicitHeight:Math.min(contentItem.implicitHeight+8,240)
    contentItem:ListView{
      clip:true
      implicitHeight:contentHeight
      model:control.popup.visible?control.delegateModel:null
      currentIndex:control.highlightedIndex
    }
    background:Rectangle{color:Theme.background;radius:8;border.color:Theme.accentAlt;border.width:1}
  }
}
