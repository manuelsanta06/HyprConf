import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Io
import Quickshell
import Quickshell.Hyprland
import "../components"
import ".."


ShellRoot{
  id:root
  readonly property bool wallpaperMode:searchInput.text.trim().startsWith("@")
  property string targetMonitor:""
  property size targetSize:Qt.size(1920,1080)

  MathSearch{
    id:mathSearch
    query:searchInput.text.trim()
    onUpdated:{
      resultsList.model=results
      resultsList.currentIndex=results.length?0:-1
    }
  }

  GlobalShortcut{
    name:"launcher"
    description:"Toggle app launcher"
    onPressed:root.toggleLauncher()
  }

  GlobalShortcut{
    name:"wallpapers"
    description:"Toggle wallpaper picker"
    onPressed:root.toggleLauncher("@")
  }

  function toggleLauncher(query){
    if(launcher.state==="visible"&&(query===undefined||searchInput.text.trim().startsWith(query))){
      launcher.hide()
      return
    }
    if(launcher.state!=="visible"){
      targetMonitor=Hyprland.focusedMonitor?Hyprland.focusedMonitor.name:launcherWindow.screen.name
      const monitor=Hyprland.focusedMonitor?Hyprland.focusedMonitor.lastIpcObject:
        {width:launcherWindow.screen.width,height:launcherWindow.screen.height,transform:0}
      targetSize=monitor.transform%2?Qt.size(monitor.height,monitor.width):Qt.size(monitor.width,monitor.height)
      const screen=Quickshell.screens.find(screen=>screen.name===targetMonitor)
      if(screen)launcherWindow.screen=screen
    }
    if(query!==undefined){
      searchInput.text=query
      searchInput.cursorPosition=query.length
    }
    launcher.show()
    Qt.callLater(function(){searchInput.forceActiveFocus()})
  }

  HyprlandFocusGrab{
    active:launcher.state==="visible"
    windows:[launcherWindow]
    onCleared:{
      if(launcher.state==="visible"){
        launcher.hide()
        resetLauncher()
      }
    }
  }

  Process{
    id:appSearcher
    property string query:""
    command:["bombini",""]
    running:false

    stdout:StdioCollector{
      onStreamFinished:{
        if(appSearcher.query!==searchInput.text.trim()||mathSearch.active||root.wallpaperMode)return
        let rawOutput=text.trim()
        if(rawOutput.length>0){
          try{
            let results=JSON.parse(rawOutput)
            resultsList.model=results
            resultsList.currentIndex=0
          }catch(e){
            console.log("Error parsing JSON:",e)
          }
        }else resultsList.model=[]
      }
    }
    onExited:{
      const query=searchInput.text.trim()
      if(query&&query!==appSearcher.query&&!query.startsWith("=")&&!query.startsWith("?")&&!root.wallpaperMode)debounceTimer.restart()
    }
  }

  Process{
    id:appRunner
    running:false
  }

  Process{id:clipboard}

  Process{
    id:wallpaperSetter
    stderr:StdioCollector{
      onStreamFinished:if(text.trim())console.warn("Wallpaper:",text.trim())
    }
  }

  function applyWallpaper(path){
    if(wallpaperSetter.running)return
    wallpaperSetter.command=["rWallpaper.sh",path,targetMonitor]
    wallpaperSetter.running=true
    launcher.hide()
    resetLauncher()
  }

  function activateSelection(saveOnly){
    if(wallpaperMode){
      wallpaperPicker.activateSelection(saveOnly)
    }else if(resultsList.count>0){
      activateResult(resultsList.model[resultsList.currentIndex])
    }else{
      const command=searchInput.text.trim()
      if(command&&!command.startsWith("=")&&!command.startsWith("?"))launchSelectedApp(command+" &")
    }
  }

  function handleDefaultSearch(query){
    if(appSearcher.running)return
    appSearcher.query=query
    appSearcher.command=["bombini",query]
    appSearcher.running=true
  }
  function handleWebSearch(query){
    if (query.length === 0){
      resultsList.model = [{
        name: "Web search...",
        exec: "",
        icon: "/usr/share/icons/Adwaita/symbolic/legacy/web-browser-symbolic"
      }]
      return
    }
    
    let url = "https://www.duckduckgo.com/search?q=" + encodeURIComponent(query)

    resultsList.model = [{
      name: 'Web search: "' + query + '"',
      exec: 'xdg-open "' + url + '"', 
      icon: "/usr/share/icons/Adwaita/symbolic/legacy/web-browser-symbolic"
    }]
    resultsList.currentIndex = 0
  }
  function activateResult(result){
    if(!result)return
    if(result.value!==undefined){
      clipboard.exec(["wl-copy","--type","text/plain","--",result.value])
      launcher.hide()
      resetLauncher()
    }else launchSelectedApp(result.exec)
  }

  Timer{
    id:debounceTimer
    //replace '0' with something like 150 if quickshell struggles to show the app list
    interval:0
    repeat:false
    onTriggered:{
      let query=searchInput.text.trim()
      if(query.length<=0){
        resultsList.model=[]
        return
      }
      switch(query[0]){
        case '@':
          resultsList.model=[]
          break
        case '=':
          resultsList.model=mathSearch.results
          resultsList.currentIndex=mathSearch.results.length?0:-1
          break
        case '?':
          handleWebSearch(query.substring(1).trim())
          break
        default:
          handleDefaultSearch(query)
          break
      }
    }
  }

  function resetLauncher(){
    searchInput.clear()
    resultsList.model=[]
  }

  function launchSelectedApp(execCommand){
    if(!execCommand)return
    appRunner.running=false
    appRunner.command=["sh","-c","setsid "+execCommand+" </dev/null >/dev/null 2>&1 &"]
    appRunner.running=true
    launcher.hide()
    resetLauncher()
  }

  PanelWindow{
    id:launcherWindow
    visible:launcher.isOsdActive
    implicitWidth:Screen.width
    implicitHeight:Screen.height
    color:"transparent"
    focusable:true
    aboveWindows:true
    exclusionMode:ExclusionMode.Ignore

    onVisibleChanged:{
      if(visible)Qt.callLater(function(){searchInput.forceActiveFocus()})
    }
    MouseArea{
      anchors.fill:parent
      onClicked:{
        launcher.hide()
        resetLauncher()
      }
    }

    OsdBase{
      id:launcher
      position:"top"
      keepOpen:true
      backgroundColor:Theme.background
      width:root.wallpaperMode?launcherWindow.screen.width/2:520
      height:root.wallpaperMode?launcherWindow.screen.height/2:85+Math.min(resultsList.count*55,500)

      anchors.top: parent.top
      anchors.horizontalCenter: parent.horizontalCenter

      Behavior on width{
        NumberAnimation{
          duration:300
          easing.type:Easing.OutCubic
        }
      }

      Behavior on height{
        NumberAnimation{
          duration:300
          easing.type:Easing.OutCubic
        }
      }

      ColumnLayout{
        anchors.fill:parent
        spacing:5

        TextField{
          id:searchInput
          Layout.fillWidth:true
          Layout.preferredHeight:60
          leftPadding:18
          rightPadding:18

          color:"white"
          selectionColor:Theme.accent
          selectedTextColor:Theme.accentFor
          font.pixelSize:24
          verticalAlignment:TextInput.AlignVCenter
          
          placeholderText:"Search..."
          placeholderTextColor:Theme.muted
          
          background:Rectangle{
            color:"transparent"
            Rectangle{
              width:parent.width
              height:1
              color:Theme.muted
              anchors.bottom:parent.bottom
              visible:resultsList.count>0||true
            }
          }

          clip:true
          focus:true

          onTextEdited:{
            debounceTimer.restart()
          }
          Keys.onPressed:event=>{
            if(root.wallpaperMode&&event.key===Qt.Key_Space&&event.modifiers===Qt.ControlModifier){
              if(!event.isAutoRepeat)wallpaperPicker.togglePreview()
              event.accepted=true
            }else if(root.wallpaperMode&&wallpaperPicker.online&&event.key===Qt.Key_R&&event.modifiers===Qt.ControlModifier){
              if(!event.isAutoRepeat)wallpaperPicker.refreshOnline()
              event.accepted=true
            }
          }
          Keys.onEscapePressed:{
            launcher.hide()
            resetLauncher()
          }
          Keys.onUpPressed:{
            if(root.wallpaperMode)wallpaperPicker.moveSelection(-4)
            else if(resultsList.count>0){
              resultsList.decrementCurrentIndex()
            }
          }
          Keys.onDownPressed:{
            if(root.wallpaperMode)wallpaperPicker.moveSelection(4)
            else if(resultsList.count>0){
              resultsList.incrementCurrentIndex()
            }
          }
          Keys.onLeftPressed:event=>{
            if(root.wallpaperMode&&event.modifiers===Qt.NoModifier)wallpaperPicker.moveSelection(-1)
            else event.accepted=false
          }
          Keys.onRightPressed:event=>{
            if(root.wallpaperMode&&event.modifiers===Qt.NoModifier)wallpaperPicker.moveSelection(1)
            else event.accepted=false
          }
          Keys.onTabPressed:event=>{
            if(root.wallpaperMode)wallpaperPicker.toggleFolders()
            else event.accepted=false
          }
          Keys.onBacktabPressed:event=>{
            if(root.wallpaperMode)wallpaperPicker.toggleFolders()
            else event.accepted=false
          }
          Keys.onReturnPressed:event=>activateSelection(!!(event.modifiers&Qt.ControlModifier))
          Keys.onEnterPressed:event=>activateSelection(!!(event.modifiers&Qt.ControlModifier))
        }

        Item{
          Layout.fillWidth:true
          Layout.fillHeight:true
          clip:true

          SearchResults{
            id:resultsList
            anchors.fill:parent
            opacity:root.wallpaperMode?0:1
            visible:opacity>0
            enabled:!root.wallpaperMode
            onActivated:result=>activateResult(result)
            Behavior on opacity{NumberAnimation{duration:150}}
          }

          WallpaperPicker{
            id:wallpaperPicker
            anchors.fill:parent
            opacity:root.wallpaperMode?1:0
            visible:opacity>0
            enabled:root.wallpaperMode
            active:root.wallpaperMode&&launcher.state==="visible"
            query:searchInput.text.trim()
            monitor:root.targetMonitor
            screenSize:root.targetSize
            onQueryRequested:query=>{
              searchInput.text=query
              searchInput.forceActiveFocus()
            }
            onActivated:path=>applyWallpaper(path)
            onInputFocusRequested:searchInput.forceActiveFocus()
            Behavior on opacity{NumberAnimation{duration:150}}
          }
        }
      }
    }
  }
}
