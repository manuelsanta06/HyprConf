import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import ".."

PanelWindow{
  id: root
  //Tunables
  readonly property int hideDelayMs:500
  readonly property int revealMs:200
  readonly property int barWidth:220
  readonly property int triggerPx:4 
  readonly property int hideMs:300


  required property var modelData
  screen: modelData

  // Layer-shell config
  aboveWindows:true
  focusable:!root.menuOpen&&root.revealed&&clockWidget.expanded
  exclusionMode:ExclusionMode.Ignore
  WlrLayershell.namespace:"statusbar"
  HyprlandWindow.visibleMask:Region{
    Region{item:barBody}
    Region{item:triggerZone}
  }

  anchors{left:true;top:true;bottom:true;}

  // width:barWidth
  implicitWidth:(root.revealed||xAnim.running)?root.barWidth:root.triggerPx
  color:"transparent"


  property bool revealed:false
  readonly property bool menuOpen:systemTray.menuOpen||optionsMenu.audioMenuOpen||networkWidget.menuOpen||bluetoothWidget.menuOpen
  onMenuOpenChanged:{
    if(menuOpen){
      hideTimer.stop()
      externalHideTimer.stop()
      root.revealed=true
    }else if(!rootHover.hovered)hideTimer.restart()
  }
  readonly property int defaultShowDurationMs:3000

  function showFor(durationMs:int):void{
    const duration=Math.max(500,durationMs>0?durationMs:root.defaultShowDurationMs);
    hideTimer.stop();
    fileDrawer.refreshFiles();
    fileDrawer.expanded=true;
    root.revealed=true;
    externalHideTimer.interval=duration;
    externalHideTimer.restart();
  }

  // Keep a small input strip alive while the bar is hidden.
  Item{
    id:triggerZone
    width:root.triggerPx
    height:root.height
  }

  //Auto-hide timer
  Timer{
    id:hideTimer
    interval:root.hideDelayMs
    repeat:false
    onTriggered:if(!root.menuOpen&&!rootHover.hovered)root.revealed=false
  }

  Timer{
    id:externalHideTimer
    repeat:false
    onTriggered: {
      if(!root.menuOpen&&!rootHover.hovered)root.revealed=false;
    }
  }

  IpcHandler{
    target:"statusbar"
    enabled:modelData===Quickshell.screens[0]

    function show():void{
      root.showFor(root.defaultShowDurationMs);
    }

    function showFor(durationMs:int):void{
      root.showFor(durationMs);
    }
  }

  HoverHandler{
    id:rootHover
    onHoveredChanged:{
      if(hovered){hideTimer.stop();root.revealed=true;}
      else if(!root.menuOpen){hideTimer.restart();}
    }
  }

  //Bar panel
  Rectangle{
    id:barBody
    color:Theme.background.alpha(0.7)

    x:root.revealed?0:-root.barWidth
    y:0
    width:root.barWidth
    height:root.height
    clip:true


    Behavior on x{
      NumberAnimation{
        id: xAnim
        duration:root.revealed?root.revealMs:root.hideMs
        easing.type:Easing.InOutQuart
      }
    }
    Rectangle{
      anchors{right:parent.right;top:parent.top;bottom:parent.bottom}
      width:1
      color:"#44ffffff"
    }

    // ---CONTENT------------------------------------------------------------
    ColumnLayout{
      anchors{fill:parent;margins:12;}
      spacing:8

      // TOP
      Options{id:optionsMenu;active:root.revealed}

      Rectangle{Layout.fillWidth:true;implicitHeight:1;color:"#22ffffff"}
      WorkspaceWidget{active:root.revealed}
      GithubStreak{textBottom:false}
      MediaPLayer{notificationEnabled:modelData===Quickshell.screens[0]}

      // MIDDLE
      Item{Layout.fillHeight:true}
      Item{Layout.fillHeight:true}

      // BOTTOM
      SystemTrayWidget{
        id:systemTray
        Layout.fillWidth:true
        active:root.revealed
      }
      FileDrawer{id:fileDrawer}
      Rectangle{Layout.fillWidth:true;implicitHeight:1;color:"#22ffffff" }
      RowLayout{
        id:connectivityRow
        Layout.fillWidth:true
        spacing:6
        NetworkWidget{id:networkWidget;active:root.revealed;panelAnchor:connectivityRow}
        BluetoothWidget{id:bluetoothWidget;active:root.revealed;panelAnchor:connectivityRow}
      }
      Battery{}
      Clock{id:clockWidget;textBottom:true}
    }
  }

  //File drop target
  DropArea{
    id:barDropArea
    anchors{left:parent.left;top:parent.top;bottom:parent.bottom}
    width:root.triggerPx
    enabled:!fileDrawer.printing&&!fileDrawer.copying

    onEntered:root.revealed=true
    onDropped:function(drop){
      if(!fileDrawer.printing&&!fileDrawer.copying&&drop.urls&&drop.urls.length>0){
        drop.accept(Qt.CopyAction);
        fileDrawer.expanded=true;
        fileDrawer.sendToDrawer(drop.urls);
      }
    }

    Rectangle{
      anchors.fill:parent
      visible:barDropArea.containsDrag&&!fileDrawer.printing&&!fileDrawer.copying
      color:"#401793d1"
      border.width:1
      border.color:Theme.accent
    }
  }
}
