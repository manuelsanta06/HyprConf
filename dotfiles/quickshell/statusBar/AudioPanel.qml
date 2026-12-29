pragma ComponentBehavior:Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import ".."

PopupWindow{
  id:root
  property bool inputMode:false
  property bool shareMode:false
  property var selected:[]
  readonly property var devices:inputMode?AudioState.inputs:AudioState.outputs
  readonly property var current:inputMode?AudioState.source:AudioState.node
  readonly property bool routingActive:AudioState.busy

  implicitWidth:320
  implicitHeight:Math.min(body.implicitHeight+24,screen?screen.height-32:600)
  color:"transparent"
  grabFocus:true
  anchor.edges:Edges.Right|Edges.Top
  anchor.gravity:Edges.Right|Edges.Bottom
  anchor.adjustment:PopupAdjustment.Flip|PopupAdjustment.Slide
  anchor.margins.left:20

  function toggle(button){
    if(visible){visible=false;return}
    anchor.item=button
    shareMode=AudioState.shared.active
    selected=shareMode?AudioState.shared.members.slice():AudioState.node?[AudioState.node.name]:[]
    inputMode=false
    AudioState.scheduleRefresh()
    visible=true
  }

  function choose(node){
    if(inputMode){AudioState.selectInput(node);return}
    if(!shareMode){AudioState.selectOutput(node);return}
    const available=selected.filter(name=>AudioState.outputs.some(node=>node.name===name))
    const next=available.includes(node.name)?available.filter(name=>name!==node.name):available.concat([node.name])
    if(!next.length)return
    selected=next
    AudioState.share(next)
  }

  onRoutingActiveChanged:{
    if(!routingActive&&AudioState.shared.active){
      selected=AudioState.shared.members.slice()
    }else if(!routingActive&&AudioState.error){
      shareMode=AudioState.shared.active
      selected=shareMode?AudioState.shared.members.slice():AudioState.node?[AudioState.node.name]:[]
    }
  }
  onVisibleChanged:if(visible)Qt.callLater(()=>content.forceActiveFocus())

  Rectangle{
    anchors.fill:parent
    radius:14
    color:Qt.alpha(Theme.background,0.97)
    border.width:1
    border.color:Qt.alpha(Theme.foreground,0.14)

    FocusScope{
      id:content
      anchors.fill:parent
      anchors.margins:12
      focus:true
      Keys.onEscapePressed:root.visible=false

      ColumnLayout{
        id:body
        width:parent.width
        spacing:8

        RowLayout{
          Layout.fillWidth:true
          Layout.minimumHeight:32
          Layout.maximumHeight:32
          spacing:4
          Repeater{
            model:["Output","Input"]
            delegate:Button{
              id:tab
              required property int index
              required property string modelData
              readonly property bool selected:root.inputMode===(index===1)
              Layout.fillWidth:true
              Layout.fillHeight:true
              onClicked:root.inputMode=index===1
              contentItem:Text{
                text:tab.modelData
                color:tab.selected?Theme.accentFor:Theme.muted
                font.pixelSize:12
                font.weight:Font.DemiBold
                horizontalAlignment:Text.AlignHCenter
                verticalAlignment:Text.AlignVCenter
              }
              background:Rectangle{radius:8;color:tab.selected?Theme.accent:"transparent"}
            }
          }
        }

        Text{
          Layout.fillWidth:true
          text:root.current?AudioState.deviceName(root.current):"No device available"
          color:Theme.muted
          font.pixelSize:11
          elide:Text.ElideRight
        }
        AudioLevel{Layout.fillWidth:true;node:root.current}

        RowLayout{
          visible:!root.inputMode
          Layout.fillWidth:true
          Layout.minimumHeight:30
          Layout.maximumHeight:30
          Text{Layout.fillWidth:true;text:"Share audio";color:Theme.foreground;font.pixelSize:12}
          Switch{
            id:shareSwitch
            checked:root.shareMode
            enabled:!AudioState.busy&&AudioState.outputs.length>0
            onClicked:{
              root.shareMode=checked
              if(checked){
                root.selected=AudioState.shared.active?AudioState.shared.members.slice():AudioState.node?[AudioState.node.name]:[]
              }else AudioState.stopSharing()
            }
            indicator:Rectangle{
              x:shareSwitch.leftPadding
              y:shareSwitch.topPadding+(shareSwitch.availableHeight-height)/2
              implicitWidth:32
              implicitHeight:18
              radius:9
              color:shareSwitch.checked?Theme.accent:Theme.outline
              Rectangle{
                x:shareSwitch.checked?16:2
                y:2
                width:14
                height:14
                radius:7
                color:shareSwitch.checked?Theme.accentFor:Theme.foreground
                Behavior on x{NumberAnimation{duration:120}}
              }
            }
          }
        }

        Text{
          visible:root.shareMode&&!root.inputMode
          Layout.fillWidth:true
          text:root.selected.length<2?"Select another output to share audio":"Audio is sent to the selected outputs"
          color:Theme.muted
          font.pixelSize:10
          wrapMode:Text.WordWrap
        }

        Rectangle{Layout.fillWidth:true;implicitHeight:1;color:Qt.alpha(Theme.foreground,0.1)}

        ListView{
          id:list
          Layout.fillWidth:true
          Layout.preferredHeight:Math.min(contentHeight,Math.max(80,(root.screen?root.screen.height:800)-300))
          clip:true
          spacing:4
          model:root.devices
          ScrollBar.vertical:ScrollBar{policy:ScrollBar.AsNeeded}
          delegate:Item{
            id:device
            required property var modelData
            readonly property bool chosen:root.shareMode&&!root.inputMode?
              root.selected.includes(modelData.name):root.current===modelData
            readonly property bool unavailable:!root.inputMode&&(AudioState.shared.unavailable||[]).includes(modelData.name)
            width:list.width
            height:root.shareMode&&!root.inputMode&&chosen?76:42
            opacity:unavailable?0.45:1

            Rectangle{
              anchors.fill:parent
              radius:8
              color:device.chosen?Qt.alpha(Theme.accent,0.1):mouse.containsMouse?Qt.alpha(Theme.foreground,0.06):"transparent"
            }
            Rectangle{
              x:10
              y:12
              width:18
              height:18
              radius:root.shareMode&&!root.inputMode?4:9
              color:device.chosen?Theme.accent:"transparent"
              border.width:1
              border.color:device.chosen?Theme.accent:Theme.outline
              Text{
                anchors.centerIn:parent
                text:root.shareMode&&!root.inputMode?"✓":"•"
                visible:device.chosen
                font.pixelSize:14
                color:Theme.accentFor
              }
            }
            Text{
              x:38
              y:0
              width:parent.width-x-10
              height:42
              text:AudioState.deviceName(device.modelData)
              color:device.chosen?Theme.foreground:Theme.muted
              font.pixelSize:12
              verticalAlignment:Text.AlignVCenter
              elide:Text.ElideRight
            }
            MouseArea{
              id:mouse
              width:parent.width
              height:42
              hoverEnabled:true
              enabled:!AudioState.busy&&!device.unavailable
              cursorShape:Qt.PointingHandCursor
              onClicked:root.choose(device.modelData)
            }
            AudioLevel{
              x:38
              y:42
              width:parent.width-x-10
              height:28
              visible:root.shareMode&&!root.inputMode&&device.chosen
              node:device.modelData
            }
          }
        }

        Text{
          visible:root.devices.length===0
          Layout.fillWidth:true
          text:root.inputMode?"No inputs available":"No outputs available"
          color:Theme.muted
          font.pixelSize:11
        }
        Text{
          visible:AudioState.error!==""
          Layout.fillWidth:true
          text:AudioState.error
          color:Theme.error
          font.pixelSize:10
          wrapMode:Text.Wrap
          maximumLineCount:3
          elide:Text.ElideRight
        }
      }
    }
  }
}
