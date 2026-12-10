pragma ComponentBehavior:Bound

import Quickshell
import Quickshell.Io
import QtQuick

Scope{
  id:root

  property string query:""
  readonly property bool active:query.startsWith("=")
  readonly property string icon:"/usr/share/icons/Adwaita/symbolic/legacy/accessories-calculator-symbolic.svg"
  property var results:[]
  property int revision:0
  signal updated()

  onQueryChanged:{
    revision++
    results=[]
    updated()
    if(query.startsWith("=")&&query.slice(1).trim())debounce.restart()
    else debounce.stop()
  }

  function refresh(){
    if(!active||!query.slice(1).trim()||worker.running)return
    worker.revision=revision
    worker.command=["launcher-calc",query.slice(1).trim()]
    worker.running=true
  }

  Process{
    id:worker
    property int revision:0
    stdout:StdioCollector{
      onStreamFinished:{
        if(worker.revision!==root.revision||!root.active)return
        try{
          const response=JSON.parse(text)
          root.results=response.results||[{name:response.error||"Could not calculate"}]
          root.results=root.results.map(row=>Object.assign({icon:root.icon},row))
        }catch(error){root.results=[{name:"Could not calculate",icon:root.icon}]}
        root.updated()
      }
    }
    onExited:if(worker.revision!==root.revision&&root.active)debounce.restart()
  }

  Timer{id:debounce;interval:100;onTriggered:root.refresh()}
}
