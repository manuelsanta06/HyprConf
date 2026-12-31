pragma ComponentBehavior:Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import ".."

PopupWindow{
  id:root
  property var expandedDevice:null
  readonly property var rows:BluetoothState.rows()
  readonly property var request:BluetoothState.request
  readonly property bool needsInput:request.type==="pin"||request.type==="passkey"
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
    expandedDevice=null
    BluetoothState.error=""
    if(!BluetoothState.busy)BluetoothState.message=""
    visible=true
  }

  function deviceIcon(device){
    const icon=device.icon||""
    if(icon.includes("headset")||icon.includes("headphone"))return "󰋋"
    if(icon.includes("audio"))return "󰓃"
    if(icon.includes("keyboard"))return "󰌌"
    if(icon.includes("mouse"))return "󰍽"
    if(icon.includes("phone"))return "󰏲"
    if(icon.includes("game"))return "󰊴"
    return "󰂯"
  }

  function actionText(device){
    if(BluetoothState.busy&&BluetoothState.devicePath===device.dbusPath)return "..."
    if(device.blocked)return "Unblock"
    if(device.connected)return "Disconnect"
    return device.paired||device.bonded?"Connect":"Pair"
  }

  function activate(device){
    if(device.blocked){device.blocked=false;return}
    BluetoothState.run(device.connected?"disconnect":device.paired||device.bonded?"connect":"pair",device)
  }

  onVisibleChanged:{
    if(visible)Qt.callLater(()=>content.forceActiveFocus())
    else{
      BluetoothState.stopSearch()
      BluetoothState.cancelPairing()
    }
  }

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
            text:"Bluetooth"
            color:Theme.foreground
            font.pixelSize:13
            font.bold:true
          }
          BluetoothButton{
            text:BluetoothState.powerChanging?"...":BluetoothState.enabled?"On":"Off"
            highlighted:BluetoothState.enabled
            enabled:BluetoothState.adapter!==null&&!BluetoothState.powerChanging&&!BluetoothState.busy
            Layout.minimumWidth:48
            Layout.maximumWidth:48
            onClicked:BluetoothState.setPower(!BluetoothState.enabled)
          }
        }

        Text{
          visible:!BluetoothState.adapter||!BluetoothState.enabled
          Layout.fillWidth:true
          text:!BluetoothState.adapter?"No Bluetooth adapter":BluetoothState.blocked?"Bluetooth is blocked by the system":"Bluetooth is off"
          color:Theme.muted
          font.pixelSize:11
          wrapMode:Text.WordWrap
        }

        ListView{
          id:list
          visible:BluetoothState.enabled&&root.rows.length>0
          Layout.fillWidth:true
          Layout.preferredHeight:Math.min(contentHeight,Math.max(80,(root.screen?root.screen.height:800)-440))
          clip:true
          spacing:4
          model:root.rows
          ScrollBar.vertical:ScrollBar{policy:ScrollBar.AsNeeded}
          delegate:Item{
            id:row
            required property int index
            required property var modelData
            readonly property var device:modelData.device
            readonly property bool heading:index<=0||!root.rows[index-1]||root.rows[index-1].group!==modelData.group
            readonly property bool expanded:root.expandedDevice===device
            readonly property real rowY:heading?24:0
            width:list.width
            height:rowY+54+(expanded?32:0)

            Text{
              visible:row.heading
              x:4
              y:2
              text:row.modelData.group.toUpperCase()
              color:Theme.muted
              font.pixelSize:10
              font.letterSpacing:0.6
            }
            Rectangle{
              y:row.rowY
              width:parent.width
              height:parent.height-y
              radius:8
              color:Qt.alpha(row.device.connected?Theme.accent:Theme.foreground,row.device.connected?0.1:0.04)
            }
            RowLayout{
              x:8
              y:row.rowY
              width:parent.width-16
              height:54
              spacing:8
              Text{
                text:root.deviceIcon(row.device)
                color:row.device.connected?Theme.accent:Theme.muted
                font.pixelSize:18
              }
              ColumnLayout{
                Layout.fillWidth:true
                spacing:2
                Text{
                  Layout.fillWidth:true
                  text:BluetoothState.label(row.device)
                  color:Theme.foreground
                  font.pixelSize:12
                  elide:Text.ElideRight
                }
                Text{
                  Layout.fillWidth:true
                  visible:row.device.batteryAvailable||row.device.pairing||row.device.blocked
                  text:row.device.pairing?"Pairing...":row.device.blocked?"Blocked":Math.round(row.device.battery*100)+"% battery"
                  color:Theme.muted
                  font.pixelSize:10
                }
              }
              BluetoothButton{
                text:root.actionText(row.device)
                enabled:!BluetoothState.busy
                onClicked:root.activate(row.device)
              }
              BluetoothButton{
                visible:row.device.paired||row.device.bonded
                text:"⋮"
                Layout.minimumWidth:24
                Layout.maximumWidth:24
                onClicked:root.expandedDevice=row.expanded?null:row.device
              }
            }
            BluetoothButton{
              x:38
              y:row.rowY+54
              width:parent.width-x-8
              height:28
              visible:row.expanded
              text:"Forget device"
              destructive:true
              enabled:!BluetoothState.busy
              onClicked:{root.expandedDevice=null;BluetoothState.run("forget",row.device)}
            }
          }
        }

        Text{
          visible:BluetoothState.enabled&&root.rows.length===0
          Layout.fillWidth:true
          text:BluetoothState.searching?"Searching for devices...":"No saved devices"
          color:Theme.muted
          font.pixelSize:11
        }

        Text{
          visible:BluetoothState.message!==""
          Layout.fillWidth:true
          text:BluetoothState.message
          color:Theme.muted
          font.pixelSize:11
          wrapMode:Text.WordWrap
        }

        ColumnLayout{
          visible:root.request.type!==undefined
          Layout.fillWidth:true
          spacing:6
          Text{
            Layout.fillWidth:true
            text:root.request.type==="display"?"Type this code on the other device":root.request.type==="confirm"?
              "Confirm this code matches the other device":root.needsInput?"Enter the code from the other device":"Allow this Bluetooth connection?"
            color:Theme.foreground
            font.pixelSize:11
            wrapMode:Text.WordWrap
          }
          Text{
            visible:root.request.code!==undefined
            Layout.alignment:Qt.AlignHCenter
            text:root.request.code||""
            color:Theme.accent
            font.family:"monospace"
            font.pixelSize:26
          }
          TextField{
            id:pairingInput
            visible:root.needsInput
            Layout.fillWidth:true
            Layout.minimumHeight:30
            Layout.maximumHeight:30
            color:Theme.foreground
            verticalAlignment:TextInput.AlignVCenter
            maximumLength:root.request.type==="passkey"?6:16
            inputMethodHints:root.request.type==="passkey"?Qt.ImhDigitsOnly:Qt.ImhNone
            background:Rectangle{radius:6;color:Theme.surface;border.width:1;border.color:Theme.outline}
            onVisibleChanged:if(visible)Qt.callLater(()=>{if(visible){clear();forceActiveFocus()}})
            onAccepted:BluetoothState.respond(true,text)
          }
          RowLayout{
            visible:root.request.type!=="display"
            Layout.fillWidth:true
            BluetoothButton{Layout.fillWidth:true;text:"Reject";onClicked:BluetoothState.respond(false)}
            BluetoothButton{Layout.fillWidth:true;text:"Confirm";highlighted:true;onClicked:BluetoothState.respond(true,pairingInput.text)}
          }
        }

        Text{
          visible:BluetoothState.error!==""
          Layout.fillWidth:true
          text:BluetoothState.error
          color:Theme.error
          font.pixelSize:10
          maximumLineCount:3
          elide:Text.ElideRight
          wrapMode:Text.WordWrap
        }
        BluetoothButton{
          visible:BluetoothState.busy&&BluetoothState.operation==="pair"
          Layout.fillWidth:true
          text:"Cancel pairing"
          onClicked:BluetoothState.cancelPairing()
        }
        BluetoothButton{
          visible:BluetoothState.enabled
          Layout.fillWidth:true
          text:BluetoothState.searching?"Stop searching":"Search devices"
          enabled:!BluetoothState.busy
          onClicked:BluetoothState.toggleSearch()
        }
      }
    }
  }
}
