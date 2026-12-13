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
  property bool active:false
  property bool previewing:false
  property var catalog:({files:[],folders:[],current:{}})
  property string error:""
  property int folderIndex:-1
  readonly property string search:query.slice(1)
  readonly property string directory:{
    const prefix=search.slice(0,search.lastIndexOf("/")+1)
    return catalog.folders.includes(prefix)?prefix:""
  }
  readonly property var files:catalog.files.filter(file=>
    file.path.startsWith(directory)&&file.path.toLowerCase().includes(search.toLowerCase()))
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

  onActiveChanged:{
    folderIndex=-1
    previewing=false
    if(active&&!listing.running)listing.running=true
  }
  onQueryChanged:folderIndex=-1
  onFoldersChanged:folderIndex=-1
  onFilesChanged:Qt.callLater(function(){
    grid.currentIndex=root.files.length?0:-1
    grid.positionViewAtBeginning()
  })

  function selectFolder(index){
    folderIndex=Math.max(0,Math.min(folders.length,index))
    if(folderIndex===folders.length)return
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
  }

  function activateSelection(){
    if(folderIndex===folders.length)activated(search)
    else if(folderIndex>=0)queryRequested("@"+folders[folderIndex].path)
    else if(grid.currentIndex>=0&&grid.currentIndex<files.length)activated(files[grid.currentIndex].path)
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
              onClicked:root.queryRequested("@"+modelData.path)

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

      Button{
        id:randomButton
        readonly property bool selected:root.folderIndex===root.folders.length
        Layout.preferredWidth:38
        Layout.preferredHeight:34
        focusPolicy:Qt.NoFocus
        onClicked:root.activated(root.search)
        ToolTip.visible:hovered
        ToolTip.delay:500
        ToolTip.text:"Random wallpaper"

        contentItem:Text{
          text:"⚄"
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
              visible:root.catalog.current[root.monitor]===tile.modelData.path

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
            onClicked:root.activated(tile.modelData.path)
          }
        }

        Text{
          anchors.centerIn:parent
          visible:grid.count===0
          text:listing.running?"Loading wallpapers…":root.error||"No wallpapers found"
          color:Theme.accentAlt
          font.pixelSize:16
          textFormat:Text.PlainText
        }
      }

      ClippingRectangle{
        id:preview
        readonly property real imageRatio:fullImage.implicitHeight>0?fullImage.implicitWidth/fullImage.implicitHeight:16/9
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
            root.files[grid.currentIndex].url:""
          sourceSize.width:Math.max(1,Math.ceil(galleryArea.width))
          sourceSize.height:Math.max(1,Math.ceil(galleryArea.height))
          fillMode:Image.PreserveAspectCrop
          asynchronous:true
        }

        MouseArea{
          anchors.fill:parent
          onClicked:if(grid.currentIndex>=0&&grid.currentIndex<root.files.length)
            root.activated(root.files[grid.currentIndex].path)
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
        text:grid.currentIndex>=0&&grid.currentIndex<root.files.length?root.files[grid.currentIndex].path:""
        color:Theme.accentAlt
        font.pixelSize:13
        textFormat:Text.PlainText
        elide:Text.ElideMiddle
      }

      Row{
        spacing:12

        Repeater{
          model:[
            {key:"↑↓←→",action:"navigate"},
            {key:"Tab",action:"categories"},
            {key:"Ctrl+Space",action:"toggle big image"},
            {key:"↵",action:"apply"},
            {key:"Esc",action:"close"}
          ]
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
