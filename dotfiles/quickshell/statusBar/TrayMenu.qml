pragma ComponentBehavior:Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import ".."

PopupWindow{
  id:root

  property QsMenuHandle menu:null
  property var transformEntries:null
  property var trail:[]
  readonly property var entries:{
    if(trail.length)return trail[trail.length-1].opener.children.values
    const entries=opener.children.values
    return transformEntries?transformEntries(entries):entries
  }
  readonly property string title:trail.length?trail[trail.length-1].title:""
  signal dismissed()

  implicitWidth:260
  implicitHeight:Math.min(Math.max(48,list.contentHeight+16+(trail.length?40:0)),screen?screen.height-32:600)
  color:"transparent"
  grabFocus:true
  anchor.edges:Edges.Right|Edges.Top
  anchor.gravity:Edges.Right|Edges.Bottom
  anchor.adjustment:PopupAdjustment.Flip|PopupAdjustment.Slide
  anchor.margins.left:8

  function label(text){return text.replace(/&&/g,"\u0000").replace(/&/g,"").replace(/\u0000/g,"&")}

  function close(){root.visible=false}

  function open(button){
    anchor.item=button
    visible=true
  }

  function activate(index){
    const entry=entries[index]
    if(!entry||entry.isSeparator||!entry.enabled)return
    if(entry.hasChildren){
      // Keep parent openers alive while their submenu entries are in use.
      const child=openerFactory.createObject(root,{menu:entry})
      trail=trail.concat([{opener:child,title:label(entry.text),index:index}])
      list.currentIndex=-1
      list.positionViewAtBeginning()
    }else{
      entry.triggered()
      close()
    }
  }

  function back(){
    if(!trail.length)return
    const previous=trail[trail.length-1]
    trail=trail.slice(0,-1)
    previous.opener.destroy()
    list.currentIndex=previous.index
  }

  function step(direction){
    const start=list.currentIndex<0?(direction>0?-1:0):list.currentIndex
    for(let offset=1;offset<=entries.length;offset++){
      const index=(start+direction*offset+entries.length)%entries.length
      if(!entries[index].isSeparator&&entries[index].enabled){
        list.currentIndex=index
        list.positionViewAtIndex(index,ListView.Contain)
        return
      }
    }
  }

  onVisibleChanged:{
    if(visible){
      list.currentIndex=-1
      list.positionViewAtBeginning()
      Qt.callLater(()=>content.forceActiveFocus())
      appear.restart()
    }else{
      const previous=trail
      trail=[]
      for(let i=previous.length-1;i>=0;i--)previous[i].opener.destroy()
      dismissed()
    }
  }

  QsMenuOpener{id:opener;menu:root.menu}
  Component{id:openerFactory;QsMenuOpener{}}

  Rectangle{
    id:card
    anchors.fill:parent
    radius:14
    color:Qt.alpha(Theme.background,0.97)
    border.width:1
    border.color:Qt.alpha(Theme.foreground,0.14)

    FocusScope{
      id:content
      anchors.fill:parent
      anchors.margins:8
      focus:true

      Keys.onEscapePressed:root.close()
      Keys.onUpPressed:root.step(-1)
      Keys.onDownPressed:root.step(1)
      Keys.onReturnPressed:root.activate(list.currentIndex)
      Keys.onEnterPressed:root.activate(list.currentIndex)
      Keys.onSpacePressed:root.activate(list.currentIndex)
      Keys.onLeftPressed:root.back()
      Keys.onRightPressed:{
        const entry=root.entries[list.currentIndex]
        if(entry&&entry.hasChildren)root.activate(list.currentIndex)
      }

      Rectangle{
        id:backButton
        width:parent.width
        height:root.trail.length?36:0
        visible:root.trail.length>0
        radius:8
        color:backMouse.containsMouse?Qt.alpha(Theme.foreground,0.08):"transparent"

        Text{
          x:10
          anchors.verticalCenter:parent.verticalCenter
          text:"‹"
          font.pixelSize:24
          color:Theme.accent
        }
        Text{
          anchors{left:parent.left;right:parent.right;verticalCenter:parent.verticalCenter;leftMargin:34;rightMargin:10}
          text:root.title
          elide:Text.ElideRight
          font.pixelSize:12
          font.weight:Font.DemiBold
          color:Theme.foreground
        }
        MouseArea{id:backMouse;anchors.fill:parent;hoverEnabled:true;onClicked:root.back()}
      }

      ListView{
        id:list
        anchors{left:parent.left;right:parent.right;top:backButton.bottom;bottom:parent.bottom;topMargin:root.trail.length?4:0}
        model:root.entries
        clip:true
        boundsBehavior:Flickable.StopAtBounds
        currentIndex:-1
        ScrollBar.vertical:ScrollBar{policy:ScrollBar.AsNeeded}

        delegate:Rectangle{
          id:row
          required property var modelData
          required property int index
          readonly property bool separator:modelData.isSeparator
          readonly property bool selected:!separator&&modelData.enabled&&ListView.isCurrentItem
          readonly property bool toggle:!separator&&modelData.buttonType!==QsMenuButtonType.None

          width:ListView.view.width
          height:separator?9:34
          radius:8
          color:selected?Qt.alpha(Theme.accent,0.15):"transparent"
          Behavior on color{ColorAnimation{duration:90}}

          Rectangle{
            anchors{left:parent.left;right:parent.right;verticalCenter:parent.verticalCenter;leftMargin:10;rightMargin:10}
            height:1
            visible:row.separator
            color:Qt.alpha(Theme.foreground,0.1)
          }

          Item{
            anchors.fill:parent
            visible:!row.separator
            opacity:row.separator||row.modelData.enabled?1:0.35

            Image{
              x:9
              anchors.verticalCenter:parent.verticalCenter
              width:18
              height:18
              visible:!row.toggle
              source:row.separator?"":row.modelData.icon
              sourceSize:Qt.size(width,height)
            }
            Rectangle{
              x:10
              width:14
              height:14
              anchors.verticalCenter:parent.verticalCenter
              visible:row.toggle
              readonly property bool checked:row.toggle&&row.modelData.checkState!==Qt.Unchecked
              radius:!row.separator&&row.modelData.buttonType===QsMenuButtonType.RadioButton?7:4
              color:checked?Theme.accent:"transparent"
              border.width:1
              border.color:checked?Theme.accent:Qt.alpha(Theme.foreground,0.4)

              Text{
                anchors.centerIn:parent
                visible:parent.checked
                text:row.separator?"":row.modelData.checkState===Qt.PartiallyChecked?"−"
                  :row.modelData.buttonType===QsMenuButtonType.RadioButton?"•":"✓"
                font.pixelSize:11
                color:Theme.accentFor
              }
            }
            Text{
              anchors{left:parent.left;right:parent.right;verticalCenter:parent.verticalCenter;leftMargin:36;rightMargin:28}
              text:row.separator?"":root.label(row.modelData.text)
              elide:Text.ElideRight
              font.pixelSize:13
              color:row.selected?Theme.accent:Theme.foreground
            }
            Text{
              anchors{right:parent.right;verticalCenter:parent.verticalCenter;rightMargin:10}
              visible:!row.separator&&row.modelData.hasChildren
              text:"›"
              font.pixelSize:21
              color:Qt.alpha(Theme.foreground,0.55)
            }
          }

          MouseArea{
            anchors.fill:parent
            enabled:!row.separator&&row.modelData.enabled
            hoverEnabled:true
            onEntered:list.currentIndex=row.index
            onExited:if(list.currentIndex===row.index)list.currentIndex=-1
            onClicked:root.activate(row.index)
          }
        }

        Text{
          anchors.centerIn:parent
          visible:root.entries.length===0
          text:"No actions"
          font.pixelSize:12
          color:Qt.alpha(Theme.foreground,0.5)
        }
      }
    }
  }

  NumberAnimation{id:appear;target:card;property:"opacity";from:0;to:1;duration:110}
}
