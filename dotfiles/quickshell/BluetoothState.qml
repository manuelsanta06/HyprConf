pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

Singleton{
  id:root
  property var adapterState:({path:"",enabled:false,powerState:"off",searching:false})
  readonly property var adapter:Bluetooth.adapters.values.find(item=>item.dbusPath===adapterState.path)||null
  readonly property bool enabled:adapterState.enabled
  readonly property bool blocked:adapterState.powerState.endsWith("blocked")
  readonly property bool powerChanging:["off-enabling","on-disabling"].includes(adapterState.powerState)
  readonly property var devices:adapter?adapter.devices.values:[]
  readonly property var connected:devices.filter(device=>device.connected)
  readonly property bool busy:operationProcess.running
  readonly property bool searching:adapterState.searching
  property string operation:""
  property string devicePath:""
  property string deviceLabel:""
  property string error:""
  property string message:""
  property var request:({})


  onEnabledChanged:if(!enabled)stopSearch()
  onSearchingChanged:{
    if(searching)searchTimeout.restart()
    else searchTimeout.stop()
  }
  Component.onDestruction:stopSearch()

  function label(device){return device.name||device.deviceName||device.address}

  function rows(){
    return devices.filter(device=>device.connected||device.paired||device.bonded||searching)
      .map(device=>({device:device,group:device.connected?"Connected":device.paired||device.bonded?"Saved":"Nearby"}))
      .sort((a,b)=>{
        const order={Connected:0,Saved:1,Nearby:2}
        return order[a.group]-order[b.group]||label(a.device).toLocaleLowerCase().localeCompare(label(b.device).toLocaleLowerCase())||a.device.address.localeCompare(b.device.address)
      })
  }

  function setPower(value){
    error=""
    if(!adapter)return
    if(blocked&&value){error="Bluetooth is blocked by the system";return}
    adapterMonitor.write(JSON.stringify({action:"power",value:value})+"\n")
  }

  function stopSearch(){
    if(adapterMonitor.running)adapterMonitor.write('{"action":"scan","value":false}\n')
    searchTimeout.stop()
  }

  function toggleSearch(){
    if(!enabled||busy)return
    error=""
    adapterMonitor.write(JSON.stringify({action:"scan",value:!searching})+"\n")
  }

  function run(action,device){
    if(busy||!device)return
    operation=action
    devicePath=device.dbusPath
    deviceLabel=label(device)
    error=""
    request={}
    message=action==="pair"?"Pairing with "+deviceLabel+"...":action==="connect"?
      "Connecting to "+deviceLabel+"...":action==="disconnect"?"Disconnecting...":"Forgetting device..."
    operationProcess.command=["bluetooth-device",action,devicePath]
    operationProcess.running=true
  }

  function respond(accept,value){
    if(!busy)return
    error=""
    operationProcess.write(JSON.stringify({accept:accept,value:value||""})+"\n")
  }

  function cancelPairing(){
    if(busy&&operation==="pair")operationProcess.write('{"cancel":true}\n')
  }

  Timer{id:searchTimeout;interval:60000;onTriggered:root.stopSearch()}

  Timer{id:monitorRestart;interval:1500;onTriggered:adapterMonitor.running=true}

  // Read adapter properties from BlueZ directly; the native adapter can retain stale values.
  Process{
    id:adapterMonitor
    command:["bluetooth-device","watch"]
    running:true
    stdinEnabled:true
    stdout:SplitParser{
      onRead:data=>{
        try{
          const event=JSON.parse(data)
          if(event.state)root.adapterState=event.state
          if(event.error)root.error=event.error
        }catch(error){root.error="Could not read Bluetooth adapter state"}
      }
    }
    onExited:monitorRestart.restart()
  }

  Process{
    id:operationProcess
    stdinEnabled:true
    stdout:SplitParser{
      onRead:data=>{
        try{
          const event=JSON.parse(data)
          if(event.request!==undefined)root.request=event.request
          if(event.error)root.error=event.error
          if(event.done){
            root.request={}
            root.message=event.error?"":"Done"
            if(root.operation==="pair")root.stopSearch()
          }
        }catch(error){root.error="Could not read Bluetooth response"}
      }
    }
    onExited:exitCode=>{
      if(exitCode!==0&&!root.error)root.error="Bluetooth operation failed"
      root.request={}
      root.operation=""
    }
  }
}
