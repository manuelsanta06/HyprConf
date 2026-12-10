import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Io
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import "../components"
import ".."


ShellRoot{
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
    onPressed:{
      launcher.toggle()
      if(launcher.state==="visible")Qt.callLater(function(){searchInput.forceActiveFocus()})
    }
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
        if(appSearcher.query!==searchInput.text.trim()||mathSearch.active)return
        let rawOutput=text.trim()
        if(rawOutput.length>0){
          try{
            let results=JSON.parse(rawOutput)
            resultsList.model=results
            resultsList.currentIndex=0
          }catch(e){
            console.log("Error parseando JSON:",e)
          }
        }else resultsList.model=[]
      }
    }
    onExited:{
      const query=searchInput.text.trim()
      if(query&&query!==appSearcher.query&&!query.startsWith("=")&&!query.startsWith("?"))debounceTimer.restart()
    }
  }

  Process{
    id:appRunner
    running:false
  }

  Process{id:clipboard}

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
      width:520
      height:85+Math.min(resultsList.count*55,500)

      anchors.top: parent.top
      anchors.horizontalCenter: parent.horizontalCenter

      Behavior on height{
        NumberAnimation{
          duration:300
          easing.type:Easing.OutQuad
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
          selectedTextColor:"#1e1e2e"
          font.pixelSize:24
          verticalAlignment:TextInput.AlignVCenter
          
          placeholderText:"Search..."
          placeholderTextColor:"#6c7086"
          
          background:Rectangle{
            color:"transparent"
            Rectangle{
              width:parent.width
              height:1
              color:"#9597aa"
              anchors.bottom:parent.bottom
              visible:resultsList.count>0||true
            }
          }

          clip:true
          focus:true

          onTextEdited:{
            debounceTimer.restart()
          }
          Keys.onEscapePressed:{
            launcher.hide()
            resetLauncher()
          }
          Keys.onUpPressed:{
            if(resultsList.count>0){
              resultsList.decrementCurrentIndex()
            }
          }
          Keys.onDownPressed:{
            if(resultsList.count>0){
              resultsList.incrementCurrentIndex()
            }
          }
          Keys.onReturnPressed:{
            if(resultsList.count>0){
              activateResult(resultsList.model[resultsList.currentIndex])
            }else{
              let customCommand=searchInput.text.trim()
              if(customCommand.length>0&&!customCommand.startsWith("=")&&!customCommand.startsWith("?")){
                launchSelectedApp(customCommand +" &")
              }
            }
          }
        }

        ListView{
          id:resultsList
          Layout.fillWidth:true
          Layout.fillHeight:true
          spacing:5
          clip:true
          model:[]
          
          highlightMoveDuration:150
          highlight:Rectangle{color:Theme.accent;radius:8}

          delegate:ItemDelegate{
            id:appDelegate
            width:resultsList.width
            height:50
            
            background:Rectangle{
              color:"#32343e7f"
              radius:8
            }
            
            required property var modelData
            property string appName:modelData.name
            property string appIcon:modelData.icon

            RowLayout{
              anchors.fill:parent
              anchors.leftMargin:18
              anchors.rightMargin:18
              spacing:15

              IconImage{
                implicitSize:28
                source:Quickshell.iconPath(appIcon,"archlinux-logo")
                Layout.alignment:Qt.AlignVCenter
              }

              Text{
                text:appName
                textFormat:Text.PlainText
                elide:Text.ElideRight
                color:appDelegate.ListView.isCurrentItem?Theme.accentFor:Theme.foreground
                font.pixelSize:18
                Layout.fillWidth:true
                Layout.alignment:Qt.AlignVCenter
              }
            }

            ToolTip.visible:hovered
            ToolTip.delay:500
            ToolTip.text:appName
            onClicked:activateResult(modelData)
          }
        }
      }
    }
  }
}
