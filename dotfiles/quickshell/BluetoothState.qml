pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

Singleton{
  id:root
  readonly property var adapter:Bluetooth.defaultAdapter
  readonly property bool enabled:adapter?adapter.enabled:false
  readonly property bool blocked:adapter?adapter.state===BluetoothAdapterState.Blocked:false
  readonly property bool powerChanging:adapter?
    adapter.state===BluetoothAdapterState.Enabling||adapter.state===BluetoothAdapterState.Disabling:false
  readonly property var devices:adapter?adapter.devices.values:[]
  readonly property var connected:devices.filter(device=>device.connected)
  readonly property bool busy:operationProcess.running
  property bool searching:false
  property string operation:""
  property string devicePath:""
  property string deviceLabel:""
  property string error:""
  property string message:""
  property var request:({})

  onEnabledChanged:if(!enabled)stopSearch()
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
    if(blocked){error="Bluetooth is blocked by the system";return}
    if(!value)stopSearch()
    adapter.enabled=value
  }

  function stopSearch(){
    if(searching&&adapter)adapter.discovering=false
    searching=false
    searchTimeout.stop()
  }

  function toggleSearch(){
    if(searching){stopSearch();return}
    if(!enabled||busy)return
    error=""
    searching=true
    adapter.discovering=true
    searchTimeout.restart()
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
