pragma ComponentBehavior:Bound

import QtQuick
import Quickshell
import Quickshell.Io

Scope{
  id:root

  property string query:""
  property bool active:false
  property size screenSize:Qt.size(1920,1080)
  property bool screenRatio:true
  property var results:[]
  property var saved:({})
  property string error:""
  property string message:""
  property int revision:0
  property int page:0
  property int lastPage:0
  property string seed:""
  readonly property bool loading:active&&(debounce.running||worker.running)
  readonly property bool downloading:downloader.running
  signal applyRequested(string path)
  signal resultsUpdating(bool append)

  onQueryChanged:refresh()
  onActiveChanged:refresh()
  onScreenRatioChanged:refresh()
  onScreenSizeChanged:refresh()
  onMessageChanged:if(message)messageTimer.restart()

  function refresh(){
    revision++
    results=[]
    error=""
    message=""
    page=0
    lastPage=0
    let nextSeed=""
    for(let i=0;i<6;i++)nextSeed+=String.fromCharCode(97+Math.floor(Math.random()*26))
    seed=nextSeed
    if(active)debounce.restart()
    else debounce.stop()
  }

  function fetch(nextPage){
    if(!active||worker.running)return
    worker.revision=revision
    worker.page=nextPage
    worker.command=["wallhaven","search",query,"--page",String(nextPage),"--seed",seed,
      "--width",String(screenSize.width),"--height",String(screenSize.height)]
    if(!screenRatio)worker.command=worker.command.concat(["--any-ratio"])
    worker.running=true
  }

  function loadMore(){
    if(page>0&&page<lastPage&&!loading&&!error)fetch(page+1)
  }

  function download(image,directory,size,apply){
    if(!image||downloading)return
    error=""
    message=""
    downloader.revision=revision
    downloader.imageId=image.id
    downloader.apply=apply
    downloader.command=["wallhaven","download",image.id,directory,
      "--width",String(size.width),"--height",String(size.height)]
    downloader.running=true
  }

  Timer{id:debounce;interval:650;onTriggered:root.fetch(1)}
  Timer{id:messageTimer;interval:3000;onTriggered:root.message=""}

  Process{
    id:worker
    property int revision:0
    property int page:1
    stdout:StdioCollector{
      onStreamFinished:{
        if(worker.revision!==root.revision||!root.active)return
        try{
          const response=JSON.parse(text)
          if(response.error){root.error=response.error;return}
          const rows=response.results||[]
          const known=new Set(root.results.map(image=>image.id))
          root.resultsUpdating(worker.page>1)
          root.results=worker.page===1?rows:root.results.concat(rows.filter(image=>!known.has(image.id)))
          root.page=response.page
          root.lastPage=response.lastPage
        }catch(error){root.error="Could not read Wallhaven results"}
      }
    }
    onExited:exitCode=>{
      if(worker.revision!==root.revision&&root.active)debounce.restart()
      else if(exitCode!==0&&root.active)root.error="Could not search Wallhaven"
    }
  }

  Process{
    id:downloader
    property int revision:0
    property string imageId:""
    property bool apply:false
    stdout:StdioCollector{
      onStreamFinished:{
        try{
          const response=JSON.parse(text)
          if(response.error){root.error=response.error;return}
          root.saved=Object.assign({},root.saved,{[downloader.imageId]:response.path})
          if(downloader.revision!==root.revision||!root.active)return
          root.message="Saved: "+response.path
          if(downloader.apply)root.applyRequested(response.path)
        }catch(error){root.error="Could not download wallpaper"}
      }
    }
    onExited:exitCode=>{if(exitCode!==0)root.error="Could not download wallpaper"}
  }
}
