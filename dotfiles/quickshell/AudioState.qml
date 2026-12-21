pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton{
  id:root

  readonly property var node:Pipewire.defaultAudioSink
  readonly property var audio:node?node.audio:null
  readonly property real volume:audio&&!isNaN(audio.volume)?audio.volume:0
  readonly property bool muted:audio?audio.muted:false

  PwObjectTracker{objects:root.node?[root.node]:[]}

  function setVolume(level){
    if(!audio)return
    audio.muted=false
    audio.volume=Math.max(0,Math.min(1,level))
  }

  function toggleMute(){
    if(audio)audio.muted=!audio.muted
  }
}
