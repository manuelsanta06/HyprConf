pragma ComponentBehavior:Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Networking
import ".."

Item{
  id:netWidget
  Layout.fillWidth:true
  implicitHeight:45

  property bool active:false
  property Item panelAnchor:netWidget
  readonly property bool menuOpen:networkPanel.visible
  property var devices:Networking.devices.values
  property var wifiDevice:findWifiDevice()
  property var activeDevice:findActiveDevice()
  property var activeNetwork:findActiveNetwork(netWidget.activeDevice)
  property string ssid:netWidget.activeNetwork
    ?netWidget.activeNetwork.name
    :(netWidget.activeDevice?netWidget.activeDevice.name:"Disconnected")
  property string type:netWidget.activeDevice&&
    netWidget.activeDevice.type===DeviceType.Wired?"ethernet":"wifi"
  property int strength:netWidget.activeNetwork&&netWidget.type==="wifi"
    ?Math.round(netWidget.activeNetwork.signalStrength*100)
    :netWidget.activeDevice?100:0
  property string accent:netWidget.activeDevice?Theme.accent:Theme.error
  property var selectedNetwork:null
  property string connectionMessage:""
  property string passwordText:""
  property bool passwordRequired:false
  property int networkRevision:0
  property var visibleNetworks:{
    let revision=netWidget.networkRevision;
    let values=netWidget.wifiDevice
      ?netWidget.wifiDevice.networks.values:[];
    let result=[];

    for(let i=0;i<values.length;i++)
      result.push(values[i]);

    result.sort((a,b)=>b.signalStrength-a.signalStrength);
    return result;
  }

  function findWifiDevice(){
    for(let i=0;i<netWidget.devices.length;i++)
      if(netWidget.devices[i].type===DeviceType.Wifi)return netWidget.devices[i];
    return null;
  }

  function findActiveDevice(){
    for(let i=0;i<netWidget.devices.length;i++)
      if(netWidget.devices[i].connected)return netWidget.devices[i];
    return null;
  }

  function findActiveNetwork(device){
    if(!device)return null;
    if(device.type===DeviceType.Wired)return device.network;

    let networks=device.networks.values;
    for(let i=0;i<networks.length;i++)
      if(networks[i].connected)return networks[i];
    return null;
  }

  function getIcon(){
    if(netWidget.ssid==="Disconnected")return "󱍢";
    if(netWidget.type==="ethernet")return "󰈀";
    if(netWidget.strength<25)return "󰤟";
    if(netWidget.strength<50)return "󰤢";
    if(netWidget.strength<75)return "󰤥";
    return "󰤨";
  }

  function supportsPsk(network){
    if(!network)return false;
    return network.security===WifiSecurityType.WpaPsk||
      network.security===WifiSecurityType.Wpa2Psk||
      network.security===WifiSecurityType.Sae;
  }

  function securityLabel(network){
    return network.security===WifiSecurityType.Open?"Open":"Locked";
  }

  function refresh(){
    if(!netWidget.wifiDevice)return;

    netWidget.wifiDevice.scannerEnabled=false;
    netWidget.wifiDevice.scannerEnabled=true;
    netWidget.networkRevision++;
  }

  function selectNetwork(network){
    if(!network||network.stateChanging)return;

    netWidget.selectedNetwork=network;
    netWidget.passwordText="";
    netWidget.passwordRequired=false;

    if(network.connected){
      netWidget.connectionMessage="Connected";
      return;
    }

    if(network.known||network.security===WifiSecurityType.Open){
      netWidget.connectionMessage="Connecting...";
      network.connect();
      return;
    }

    if(netWidget.supportsPsk(network)){
      netWidget.connectionMessage="Password required";
      netWidget.passwordRequired=true;
    }else{
      netWidget.connectionMessage="Use nmtui for this security type";
    }
  }

  function connectSelected(){
    if(!netWidget.selectedNetwork||netWidget.passwordText==="")return;

    netWidget.connectionMessage="Connecting...";
    netWidget.selectedNetwork.connectWithPsk(netWidget.passwordText);
    netWidget.passwordText="";
    netWidget.passwordRequired=false;
  }

  function clearSelection(){
    netWidget.selectedNetwork=null;
    netWidget.passwordText="";
    netWidget.passwordRequired=false;
    netWidget.connectionMessage="";
  }

  onActiveChanged:if(!active)networkPanel.visible=false
  onMenuOpenChanged:{
    if(menuOpen)refresh()
    else{
      clearSelection()
      if(wifiDevice)wifiDevice.scannerEnabled=false
    }
  }
  onWifiDeviceChanged:if(menuOpen)refresh()
  Component.onDestruction:if(menuOpen&&wifiDevice)wifiDevice.scannerEnabled=false

  function openSettings(){
    networkPanel.visible=false
    cmdRunner.exec(["kitty","nmtui"])
  }

  Connections{
    target:netWidget.wifiDevice?netWidget.wifiDevice.networks:null
    function onValuesChanged(){netWidget.networkRevision++}
  }

  Connections{
    target:netWidget.selectedNetwork
    function onConnectedChanged(){
      if(netWidget.selectedNetwork&&netWidget.selectedNetwork.connected){
        netWidget.connectionMessage="Connected";
        netWidget.passwordRequired=false;
      }
    }
    function onConnectionFailed(reason){
      netWidget.connectionMessage=ConnectionFailReason.toString(reason);
      if(reason===ConnectionFailReason.NoSecrets&&
        netWidget.supportsPsk(netWidget.selectedNetwork))
        netWidget.passwordRequired=true;
    }
  }

  Process{id:cmdRunner}

  NetworkPanel{id:networkPanel;network:netWidget}

  Rectangle{
    anchors.fill:parent
    radius:6
    color:Qt.alpha(Theme.foreground,0.1)
  }

  RowLayout{
    anchors.fill:parent
    anchors.leftMargin:16
    anchors.rightMargin:16
    spacing:12

    Text{
      text:netWidget.getIcon()
      font.pixelSize:18
      color:netWidget.ssid!=="Disconnected"?netWidget.accent:Theme.error
    }

    Text{
      Layout.fillWidth:true
      text:netWidget.ssid
      color:Theme.foreground
      font.pixelSize:13
      font.bold:true
      elide:Text.ElideRight
    }
  }


  MouseArea{
    anchors.fill:parent
    acceptedButtons:Qt.LeftButton|Qt.RightButton
    cursorShape:Qt.PointingHandCursor
    onClicked:mouse=>{
      if(mouse.button===Qt.RightButton)netWidget.openSettings()
      else networkPanel.toggle(netWidget.panelAnchor)
    }
  }
}
