pragma ComponentBehavior:Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Io
import Quickshell.Widgets
import ".."

Item{
  id:root

  property string query:""
  property string monitor:""
  property size screenSize:Qt.size(1920,1080)
  property bool active:false
  property bool previewing:false
  property var catalog:({files:[],folders:[],current:{}})
  property string error:""
  property int folderIndex:-1
  property int restoreIndex:-1
  property string downloadDirectory:""
  property string lastLocalDirectory:""
  readonly property bool online:query.startsWith("@?")
  readonly property string search:query.slice(online?2:1).trim()
  readonly property string localDirectory:{
    const prefix=search.slice(0,search.lastIndexOf("/")+1)
    return catalog.folders.includes(prefix)?prefix:""
  }
  readonly property string directory:online?downloadDirectory:localDirectory
  readonly property var files:online?wallhaven.results:catalog.files.filter(file=>
    file.path.startsWith(directory)&&file.path.toLowerCase().includes(search.toLowerCase()))
  readonly property var selected:grid.currentIndex>=0&&grid.currentIndex<files.length?files[grid.currentIndex]:null
  readonly property int actionIndex:folders.length+(online?2:0)
  readonly property var sizeOptions:{
    if(!online||!selected)return [{label:"Screen size",width:0,height:0}]
    const width=selected.width,height=selected.height
    const scale=Math.min(1,screenSize.width/width,screenSize.height/height)
    const sizes=[{label:Math.round(width*scale)+"×"+Math.round(height*scale),
      width:Math.round(width*scale),height:Math.round(height*scale)}]
    for(const limit of [2160,1440,1080,900,720]){
      if(limit<sizes[0].height)sizes.push({label:Math.round(width*limit/height)+"×"+limit,
        width:Math.round(width*limit/height),height:limit})
    }
    if(scale<1)sizes.push({label:"Original · "+width+"×"+height,width:0,height:0})
    return sizes
  }
  readonly property var saveSize:sizeOptions[sizeChoice.currentIndex]||sizeOptions[0]
  readonly property string selectionPath:{
    if(!selected)return ""
    if(!online)return selected.path
    const resized=saveSize.width>0&&(saveSize.width!==selected.width||saveSize.height!==selected.height)
    const name=resized?selected.path.replace(/(\.[^.]+)$/,"-"+saveSize.width+"x"+saveSize.height+"$1"):selected.path
    return directory+name
  }
  readonly property var folders:{
    const entries=[]
    if(directory){
      const parent=directory.slice(0,-1)
      entries.push({name:"../",path:parent.slice(0,parent.lastIndexOf("/")+1)})
    }
    for(const path of catalog.folders){
      if(path.startsWith(directory)&&path!==directory&&!path.slice(directory.length,-1).includes("/"))
        entries.push({name:path.slice(directory.length,-1),path:path})
    }
    return entries
  }

  signal queryRequested(string query)
  signal activated(string path)
  signal inputFocusRequested()

  onActiveChanged:{
    folderIndex=-1
    previewing=false
    if(active&&!listing.running)listing.running=true
    if(!active){
      ratioChoice.popup.close()
      sizeChoice.popup.close()
    }
  }
  onOnlineChanged:{
    previewing=false
    if(online&&lastLocalDirectory)downloadDirectory=lastLocalDirectory
    if(!online&&active&&!listing.running)listing.running=true
  }
  onDirectoryChanged:if(!online)lastLocalDirectory=directory
  onQueryChanged:folderIndex=-1
  onFoldersChanged:folderIndex=-1
  onFilesChanged:Qt.callLater(function(){
    grid.currentIndex=root.files.length?Math.max(0,Math.min(root.restoreIndex,root.files.length-1)):-1
    if(root.restoreIndex<0)grid.positionViewAtBeginning()
    else grid.positionViewAtIndex(grid.currentIndex,GridView.Contain)
    root.restoreIndex=-1
  })

  function selectFolder(index){
    folderIndex=Math.max(0,Math.min(actionIndex,index))
    if(folderIndex>=folders.length)return
    const button=folderButtons.itemAt(folderIndex)
    if(!button)return
    if(button.x<folderStrip.contentX)folderStrip.contentX=button.x
    else if(button.x+button.width>folderStrip.contentX+folderStrip.width)
      folderStrip.contentX=button.x+button.width-folderStrip.width
  }

  function toggleFolders(){
    if(folderIndex>=0)folderIndex=-1
    else selectFolder(0)
  }

  function togglePreview(){
    if(!previewing&&(grid.currentIndex<0||!files.length))return
    previewing=!previewing
    folderIndex=-1
  }

  function refreshOnline(){
    if(!active||!online)return
    folderIndex=-1
    previewing=false
    wallhaven.refresh()
  }

  function moveSelection(offset){
    if(folderIndex>=0){
      if(Math.abs(offset)===1)selectFolder(folderIndex+offset)
      else if(offset>0)folderIndex=-1
      return
    }
    if(offset===-4&&grid.currentIndex<4){
      selectFolder(0)
      return
    }
    if(!files.length)return
    grid.currentIndex=Math.max(0,Math.min(files.length-1,grid.currentIndex+offset))
    grid.positionViewAtIndex(grid.currentIndex,GridView.Contain)
    if(online&&grid.currentIndex>=files.length-4)wallhaven.loadMore()
  }

  function navigateDirectory(path){
    if(online)downloadDirectory=path
    else queryRequested("@"+path)
  }

  function chooseSelected(saveOnly){
    if(!selected)return
    if(online)wallhaven.download(selected,downloadDirectory,saveSize,!saveOnly)
    else activated(selected.path)
  }

  function activateSelection(saveOnly){
    if(folderIndex===actionIndex){
      if(online)chooseSelected(true)
      else activated(search)
    }else if(online&&folderIndex===folders.length){
      ratioChoice.currentIndex=1-ratioChoice.currentIndex
      wallhaven.screenRatio=ratioChoice.currentIndex===0
    }else if(online&&folderIndex===folders.length+1){
      sizeChoice.currentIndex=(sizeChoice.currentIndex+1)%sizeOptions.length
    }else if(folderIndex>=0)navigateDirectory(folders[folderIndex].path)
    else chooseSelected(saveOnly)
  }

  WallhavenSearch{
    id:wallhaven
    active:root.active&&root.online
    query:root.online?root.search:""
    screenSize:root.screenSize
    onResultsUpdating:append=>{root.restoreIndex=append?grid.currentIndex:-1}
    onApplyRequested:path=>root.activated(path)
  }

  Process{
    id:listing
    command:["wallpaper-list"]
    stdout:StdioCollector{
      onStreamFinished:{
        try{
          const response=JSON.parse(text)
          root.catalog=response
          root.error=response.error||""
        }catch(error){root.error="Could not load wallpapers"}
      }
    }
    onExited:exitCode=>{if(exitCode!==0)root.error="Could not load wallpapers"}
  }

  ColumnLayout{
    anchors.fill:parent
    spacing:8

    RowLayout{
      Layout.fillWidth:true
      Layout.minimumHeight:34
      Layout.maximumHeight:34
      spacing:8

      Text{
        visible:root.online
        Layout.preferredWidth:160
        text:"Save to: "+(root.directory||"wallpapers/")
        color:Theme.accentAlt
        font.pixelSize:12
        textFormat:Text.PlainText
        elide:Text.ElideMiddle
      }

      Flickable{
        id:folderStrip
        Layout.fillWidth:true
        Layout.fillHeight:true
        contentWidth:folderRow.width
        contentHeight:height
        flickableDirection:Flickable.HorizontalFlick
        boundsBehavior:Flickable.StopAtBounds
        clip:true

        Row{
          id:folderRow
          height:parent.height
          spacing:6

          Repeater{
            id:folderButtons
            model:root.folders
            delegate:Button{
              id:folderButton
              required property var modelData
              required property int index
              readonly property bool selected:root.folderIndex===index
              height:34
              leftPadding:12
              rightPadding:12
              focusPolicy:Qt.NoFocus
              text:modelData.name
              onClicked:root.navigateDirectory(modelData.path)

              contentItem:Text{
                text:folderButton.text
                textFormat:Text.PlainText
                color:folderButton.selected?Theme.accentFor:Theme.accentAlt
                font.pixelSize:13
                verticalAlignment:Text.AlignVCenter
              }
              background:Rectangle{
                color:folderButton.selected?Theme.accent:
                  folderButton.hovered?Qt.lighter(Theme.background,1.6):Qt.lighter(Theme.background,1.25)
                radius:8
              }
            }
          }
        }
      }

      WallpaperOption{
        id:ratioChoice
        visible:root.online
        Layout.preferredWidth:112
        Layout.fillHeight:true
        selected:root.folderIndex===root.folders.length
        model:[{label:"Screen ratio"},{label:"Any ratio"}]
        onActivated:wallhaven.screenRatio=currentIndex===0
        onInputFocusRequested:if(root.active)root.inputFocusRequested()
      }

      WallpaperOption{
        id:sizeChoice
        visible:root.online
        enabled:!!root.selected
        Layout.preferredWidth:140
        Layout.fillHeight:true
        selected:root.folderIndex===root.folders.length+1
        model:root.sizeOptions
        onModelChanged:currentIndex=0
        onInputFocusRequested:if(root.active)root.inputFocusRequested()
      }

      Button{
        id:randomButton
        readonly property bool selected:root.folderIndex===root.actionIndex
        Layout.preferredWidth:38
        Layout.preferredHeight:34
        focusPolicy:Qt.NoFocus
        enabled:!root.online||(!!root.selected&&!wallhaven.downloading)
        onClicked:{
          if(root.online)root.chooseSelected(true)
          else root.activated(root.search)
        }
        ToolTip.visible:hovered
        ToolTip.delay:500
        ToolTip.text:root.online?"Download wallpaper":"Random wallpaper"

        contentItem:Text{
          text:root.online?"↓":"⚄"
          font.pixelSize:22
          color:randomButton.selected?Theme.accentFor:Theme.accentAlt
          horizontalAlignment:Text.AlignHCenter
          verticalAlignment:Text.AlignVCenter
        }
        background:Rectangle{
          color:randomButton.selected?Theme.accent:
            randomButton.hovered?Qt.lighter(Theme.background,1.6):Qt.lighter(Theme.background,1.25)
          radius:8
        }
      }
    }

    Item{
      id:galleryArea
      Layout.fillWidth:true
      Layout.fillHeight:true
      clip:true

      GridView{
        id:grid
        anchors.fill:parent
        opacity:root.previewing&&count>0?0:1
        visible:opacity>0
        enabled:!root.previewing
        Behavior on opacity{NumberAnimation{duration:260;easing.type:Easing.OutCubic}}
        model:root.files
        cellWidth:width/4
        cellHeight:cellWidth*9/16+10
        clip:true
        boundsBehavior:Flickable.StopAtBounds
        keyNavigationEnabled:false
        onContentYChanged:if(root.online&&contentY+height>=contentHeight-cellHeight)wallhaven.loadMore()
        ScrollBar.vertical:ScrollBar{policy:ScrollBar.AsNeeded}

        delegate:Item{
          id:tile
          required property var modelData
          required property int index
          width:grid.cellWidth
          height:grid.cellHeight

          Rectangle{
            anchors.fill:parent
            anchors.margins:4
            color:"transparent"
            radius:10
            border.width:2
            border.color:root.folderIndex<0&&tile.GridView.isCurrentItem?Theme.accent:"transparent"

            ClippingRectangle{
              anchors.fill:parent
              anchors.margins:4
              radius:6
              color:Qt.lighter(Theme.background,1.4)

              Image{
                anchors.fill:parent
                source:tile.modelData.url
                sourceSize.width:480
                sourceSize.height:270
                fillMode:Image.PreserveAspectCrop
                asynchronous:true
              }
            }

            Rectangle{
              anchors.top:parent.top
              anchors.right:parent.right
              anchors.margins:10
              width:20
              height:20
              radius:10
              color:Theme.accent
              visible:root.online?!!wallhaven.saved[tile.modelData.id]:root.catalog.current[root.monitor]===tile.modelData.path

              Text{
                anchors.centerIn:parent
                text:"✓"
                color:Theme.accentFor
                font.pixelSize:13
              }
            }
          }

          MouseArea{
            anchors.fill:parent
            hoverEnabled:true
            onEntered:{
              root.folderIndex=-1
              grid.currentIndex=tile.index
            }
            onClicked:mouse=>{
              grid.currentIndex=tile.index
              root.chooseSelected(!!(mouse.modifiers&Qt.ControlModifier))
            }
          }
        }

        Text{
          anchors.centerIn:parent
          visible:grid.count===0
          text:root.online?(wallhaven.loading?"Searching Wallhaven…":wallhaven.error||"No wallpapers found"):
            listing.running?"Loading wallpapers…":root.error||"No wallpapers found"
          color:Theme.accentAlt
          font.pixelSize:16
          textFormat:Text.PlainText
        }
      }

      ClippingRectangle{
        id:preview
        readonly property real imageRatio:root.online&&root.selected?root.selected.width/root.selected.height:
          fullImage.implicitHeight>0?fullImage.implicitWidth/fullImage.implicitHeight:16/9
        readonly property real fittedWidth:Math.min(galleryArea.width,galleryArea.height*imageRatio)
        readonly property real fittedHeight:Math.min(galleryArea.height,galleryArea.width/imageRatio)
        x:(grid.currentIndex%4)*grid.cellWidth+8
        y:Math.floor(grid.currentIndex/4)*grid.cellHeight-grid.contentY+8
        width:Math.max(1,grid.cellWidth-16)
        height:Math.max(1,grid.cellHeight-16)
        radius:6
        color:"transparent"
        visible:(root.previewing&&grid.count>0)||previewAnimation.running
        enabled:root.previewing&&grid.count>0

        states:State{
          name:"large"
          when:root.previewing&&grid.count>0
          PropertyChanges{
            target:preview
            x:(galleryArea.width-preview.fittedWidth)/2
            y:(galleryArea.height-preview.fittedHeight)/2
            width:preview.fittedWidth
            height:preview.fittedHeight
            radius:0
          }
        }
        transitions:Transition{
          NumberAnimation{
            id:previewAnimation
            properties:"x,y,width,height,radius"
            duration:260
            easing.type:Easing.OutCubic
          }
        }

        Image{
          id:fullImage
          anchors.fill:parent
          source:(root.active||previewAnimation.running)&&grid.currentIndex>=0&&grid.currentIndex<root.files.length?
            root.files[grid.currentIndex].preview||root.files[grid.currentIndex].url:""
          sourceSize.width:Math.max(1,Math.ceil(galleryArea.width))
          sourceSize.height:Math.max(1,Math.ceil(galleryArea.height))
          fillMode:Image.PreserveAspectCrop
          asynchronous:true
        }

        MouseArea{
          anchors.fill:parent
          onClicked:mouse=>root.chooseSelected(!!(mouse.modifiers&Qt.ControlModifier))
        }
      }
    }

    RowLayout{
      Layout.fillWidth:true
      Layout.minimumHeight:24
      Layout.maximumHeight:24
      spacing:16

      Text{
        Layout.fillWidth:true
        Layout.minimumWidth:0
        leftPadding:4
        text:root.online?(wallhaven.downloading?"Downloading…":wallhaven.error||wallhaven.message||
          (wallhaven.loading&&wallhaven.page>0?"Loading more…":root.selectionPath)):root.selectionPath
        color:Theme.accentAlt
        font.pixelSize:13
        textFormat:Text.PlainText
        elide:Text.ElideMiddle
      }

      Row{
        spacing:12

        Repeater{
          model:(root.online?[{key:"Ctrl+R",action:"shuffle"},{key:"Ctrl+↵",action:"download"}]:[]).concat([
            {key:"↑↓←→",action:"navigate"},
            {key:"Tab",action:"categories"},
            {key:"Ctrl+Space",action:"toggle big image"},
            {key:"↵",action:"apply"},
            {key:"Esc",action:"close"}
          ])
          delegate:Row{
            id:hint
            required property var modelData
            height:24
            spacing:4

            Text{
              height:parent.height
              text:hint.modelData.key
              color:Theme.foreground
              font.pixelSize:10
              font.bold:true
              verticalAlignment:Text.AlignVCenter
            }
            Text{
              height:parent.height
              text:hint.modelData.action
              color:Theme.accentAlt
              font.pixelSize:11
              verticalAlignment:Text.AlignVCenter
            }
          }
        }
      }
    }
  }
}
