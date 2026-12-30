pragma ComponentBehavior:Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import ".."

PopupWindow{
  id:root
  required property var network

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
    visible=true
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
          Layout.minimumHeight:28
          Layout.maximumHeight:28

          Text{
            Layout.fillWidth:true
            text:"Available networks"
            color:Theme.foreground
            font.pixelSize:13
            font.bold:true
          }

          Rectangle{
            Layout.preferredWidth:30
            Layout.preferredHeight:28
            radius:4
            color:hover.hovered?Theme.accent.alpha(0.2):"transparent"

            Text{
              anchors.centerIn:parent
              text:"󰑐"
              color:Theme.foreground
              font.pixelSize:17
            }

            HoverHandler{id:hover}
            TapHandler{onTapped:root.network.refresh()}
          }
        }

        Text{
          Layout.fillWidth:true
          visible:root.network.connectionMessage!==""
          text:root.network.connectionMessage
          color:Theme.muted
          font.pixelSize:11
          elide:Text.ElideRight
        }

        RowLayout{
          Layout.fillWidth:true
          Layout.minimumHeight:30
          Layout.preferredHeight:30
          Layout.maximumHeight:30
          visible:root.network.passwordRequired

          Rectangle{
            Layout.fillWidth:true
            Layout.fillHeight:true
            radius:4
            color:Qt.alpha(Theme.surface,0.13)
            border.color:Theme.outline
            border.width:1

            TextInput{
              anchors.fill:parent
              anchors.leftMargin:8
              anchors.rightMargin:8
              text:root.network.passwordText
              color:Theme.foreground
              font.pixelSize:12
              verticalAlignment:TextInput.AlignVCenter
              echoMode:TextInput.Normal
              clip:true
              onTextChanged:root.network.passwordText=text
              onVisibleChanged:if(visible)
                Qt.callLater(function(){if(visible&&root.visible){clear();forceActiveFocus()}})
              Keys.onReturnPressed:root.network.connectSelected()
            }
          }

          Rectangle{
            Layout.preferredWidth:58
            Layout.fillHeight:true
            radius:4
            color:Theme.accent.alpha(0.2)

            Text{
              anchors.centerIn:parent
              text:"Connect"
              color:Theme.foreground
              font.pixelSize:11
            }

            TapHandler{onTapped:root.network.connectSelected()}
          }
        }

        ListView{
          id:networkList
          Layout.fillWidth:true
          Layout.preferredHeight:Math.min(Math.max(40,contentHeight),Math.max(80,(root.screen?root.screen.height:800)-230))
          clip:true
          spacing:4
          ScrollBar.vertical:ScrollBar{policy:ScrollBar.AsNeeded}
          model:root.network.visibleNetworks

          delegate:Rectangle{
            required property var modelData
            width:networkList.width
            height:32
            radius:4
            color:modelData.connected?Theme.accent.alpha(0.2):Qt.alpha(Theme.surface,0.07)

            RowLayout{
              anchors.fill:parent
              anchors.leftMargin:8
              anchors.rightMargin:8
              spacing:8

              Text{
                Layout.fillWidth:true
                text:modelData.name
                color:Theme.foreground
                font.pixelSize:12
                elide:Text.ElideRight
              }

              Text{
                text:modelData.known?"󰌾":root.network.securityLabel(modelData)
                color:Theme.muted
                font.pixelSize:modelData.known?13:10
              }

              Text{
                text:Math.round(modelData.signalStrength*100)+"%"
                color:Theme.muted
                font.pixelSize:11
              }
            }

            TapHandler{
              enabled:!modelData.stateChanging
              onTapped:root.network.selectNetwork(modelData)
            }
          }

          Text{
            anchors.centerIn:parent
            visible:root.network.visibleNetworks.length===0
            text:root.network.wifiDevice?"No networks found":"No Wi-Fi device"
            color:Theme.muted
            font.pixelSize:12
          }
        }

        Button{
          id:settingsButton
          Layout.fillWidth:true
          Layout.minimumHeight:28
          Layout.maximumHeight:28
          text:"Advanced settings"
          onClicked:root.network.openSettings()
          contentItem:Text{
            text:settingsButton.text
            color:Theme.muted
            font.pixelSize:11
            horizontalAlignment:Text.AlignHCenter
            verticalAlignment:Text.AlignVCenter
          }
          background:Rectangle{radius:6;color:Qt.alpha(Theme.foreground,0.06)}
        }
      }
    }
  }
}
