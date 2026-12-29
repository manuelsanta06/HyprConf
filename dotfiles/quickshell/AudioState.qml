pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Singleton{
  id:root

  readonly property var node:Pipewire.defaultAudioSink
  readonly property var audio:node?node.audio:null
  readonly property real volume:audio&&!isNaN(audio.volume)?audio.volume:0
  readonly property bool muted:audio?audio.muted:false

  readonly property var source:Pipewire.defaultAudioSource
  readonly property var devices:Pipewire.nodes.values.filter(node=>node.audio&&!node.isStream)
  readonly property var outputs:devices.filter(node=>node.isSink&&!node.name.startsWith("quickshell_shared_"))
  readonly property var inputs:devices.filter(node=>!node.isSink&&!node.name.endsWith(".monitor"))
  property var shared:({active:false,members:[]})
  property bool busy:false
  property string error:""
  property bool refreshPending:false
  property var pendingAction:null

  PwObjectTracker{objects:root.devices}

  onOutputsChanged:scheduleRefresh()
  onInputsChanged:scheduleRefresh()
  onNodeChanged:scheduleRefresh()
  onSourceChanged:scheduleRefresh()
  Component.onCompleted:scheduleRefresh()

  function scheduleRefresh(){refreshDelay.restart()}

  function run(args){
    if(routing.running){
      if(args[0]==="status")refreshPending=true
      else{pendingAction=args;busy=true}
      return
    }
    busy=args[0]!=="status"
    if(busy)error=""
    routing.command=["audio-route"].concat(args)
    routing.running=true
  }

  function selectOutput(node){if(!busy)run(["output",node.name])}
  function selectInput(node){if(!busy)run(["input",node.name])}
  function share(names){if(!busy)run(["share"].concat(names))}
  function stopSharing(){if(!busy)run(["stop"])}

  function deviceName(node){return node.nickname||node.description||node.name}

  function isUnavailable(node){return (shared.unavailable||[]).includes(node.name)}

  function sortedDevices(nodes){
    return nodes.slice().sort((a,b)=>{
      const availability=Number(isUnavailable(a))-Number(isUnavailable(b))
      return availability||deviceName(a).toLocaleLowerCase().localeCompare(deviceName(b).toLocaleLowerCase())||a.name.localeCompare(b.name)
    })
  }

  function setNodeVolume(node,level){
    if(!node||!node.audio)return
    node.audio.muted=false
    node.audio.volume=Math.max(0,Math.min(1,level))
  }

  Timer{
    id:refreshDelay
    interval:120
    onTriggered:root.run(["status"])
  }

  Process{
    id:routing
    stdout:StdioCollector{id:result}
    onExited:exitCode=>{
      try{
        const state=JSON.parse(result.text)
        if(state.error)root.error=state.error
        else root.shared=state
      }catch(error){root.error="Could not read audio routing state"}
      root.busy=false
      if(root.pendingAction){
        const next=root.pendingAction
        root.pendingAction=null
        root.run(next)
      }else if(root.refreshPending){root.refreshPending=false;root.scheduleRefresh()}
    }
  }

  function setVolume(level){
    if(!audio)return
    audio.muted=false
    audio.volume=Math.max(0,Math.min(1,level))
  }

  function toggleMute(){
    if(audio)audio.muted=!audio.muted
  }
}
