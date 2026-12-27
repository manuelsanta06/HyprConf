pragma ComponentBehavior:Bound

import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../components"
import ".."

ExpandableModule{
  id:root

  // The directory is the source of truth.
  // If a copy disappears, it disappears from the drawer too.
  readonly property string drawerDirectory:
    Quickshell.env("HOME")+"/.cache/statusbar/fileDrawer"

  property var    files:[]
  property var    pendingDropUrls:[]
  property string lastMessage:"Ready to use"
  property int    queuedPrinterJobs:0

  property string drawerOutput:""
  property string drawerError:""
  readonly property string drawerCommand:
    Quickshell.env("HOME")+"/resources/scripts/drawer"
  readonly property bool copying:drawerProcess.running

  // Print queue
  property bool   printing:false
  property bool   cancelRequested:false
  property var    printQueue:[]
  property var    activePrint:null
  property var    submittedJobs:[]
  property int    printIndex:0
  property int    printTotal:0
  property int    printFailureCount:0
  property string printOutput:""
  property string printError:""
  property bool   submissionFinished:false
  property bool   printTrackingAvailable:true
  property string printerOutput:""
  property bool   printerStatusAvailable:false
  property bool   refreshAfterCurrentPrinterQuery:false

  // Temporary LAN share (python http.server + qrencode)
  property bool   sharing:false
  property string shareHost:""
  property int    sharePort:0
  readonly property int shareListenPort:8765
  property string shareUrl:""
  property string qrPath:""
  property bool   qrReady:false
  property string shareStatusMessage:"Preparing link..."
  readonly property int shareTimeoutSeconds:600
  property int    shareSecondsLeft:0

  textOnBottom:true
  collapsedHeight:46
  expandedHeight:{
    let base=Math.min(300,Math.max(150,92+Math.min(root.files.length,6)*30));
    let shareSize=Math.min(260,Math.max(0,root.width-16));
    return root.sharing?base+shareSize+12:base;
  }
  clickeable:true
  backgroundColor:Qt.alpha(Theme.foreground,0.1)

  onExpandedChanged:if(root.expanded&&root.storageReady){
    root.refreshFiles();
    root.refreshPrinterStatus();
  }

  function pathToUrl(path){
    let segments=path.split("/");
    for(let i=0; i<segments.length; i++)
      segments[i]=encodeURIComponent(segments[i]);
    return "file://"+segments.join("/");
  }

  function pathFromUrl(url){
    if(!url)return "";

    if(typeof url.toLocalFile==="function"){
      let localPath=url.toLocalFile();
      if(localPath!=="")return localPath;
    }

    let rawUrl=typeof url.toString==="function"?url.toString():String(url);
    if(rawUrl.indexOf("file://")!==0)return"";
    return decodeURIComponent(rawUrl.substring(7));
  }

  function formatFileSize(bytes){
    let size=Number(bytes);
    let units=["B","KiB","MiB","GiB","TiB","PiB"];
    let unitIndex=0;

    if(!isFinite(size)||size<0)return "? B";

    while(size>=1024&&unitIndex<units.length-1){
      size/=1024;
      unitIndex++;
    }

    if(unitIndex===0)return Math.round(size)+" "+units[unitIndex];
    return size<10?size.toFixed(1)+" "+units[unitIndex]
      :Math.round(size)+" "+units[unitIndex];
  }

  function refreshFiles(){
    if(!storageReady||fileScanner.running)return;
    fileScanner.exec([
      "find",root.drawerDirectory,
      "-mindepth","1","-maxdepth","1","-type","f",
      "-printf","%s\\t%f\\n"
    ]);
  }

  function sendToDrawer(urls){
    if(root.printing||root.copying||!urls||urls.length===0)return;

    if(!storageReady){
      root.pendingDropUrls=root.pendingDropUrls.concat(urls);
      root.lastMessage="Preparing file drawer...";
      return;
    }

    let command=[root.drawerCommand,"--no-show","--"];
    let accepted=0;

    for(let i=0;i<urls.length;i++){
      let rawUrl=typeof urls[i].toString==="function"?urls[i].toString():String(urls[i]);
      let isWeb=rawUrl.startsWith("http://")||rawUrl.startsWith("https://");
      let source=isWeb?rawUrl:root.pathFromUrl(urls[i]);

      if(source===""){
        root.lastMessage="Only local files or web URLs can be added";
        continue;
      }

      command.push(source);
      accepted++;
    }

    if(accepted===0)return;

    root.drawerOutput="";
    root.drawerError="";
    root.lastMessage="Adding files...";
    drawerProcess.exec(command);
  }

  function deleteFile(file){
    if(root.printing||deleteProcess.running||!file)return;
    deleteProcess.exec(["rm","-f","--",file.path]);
  }

  function clearFiles(){
    if(root.printing||root.copying||root.files.length===0)return;

    let command=["rm","-f","--"];
    for(let i=0;i<root.files.length;i++)
      command.push(root.files[i].path);
    deleteProcess.exec(command);
  }

  function startPrinting(){
    if(root.printing||root.copying||root.files.length === 0)return;

    root.printQueue=root.files.slice();
    root.printTotal=root.printQueue.length;
    root.printIndex=0;
    root.printFailureCount=0;
    root.submittedJobs=[];
    root.cancelRequested=false;
    root.submissionFinished=false;
    root.printTrackingAvailable=true;
    root.printing=true;
    root.startNextPrint();
  }

  function startNextPrint(){
    if(!root.printing||root.cancelRequested)return;

    if(root.printIndex>=root.printQueue.length){
      root.submissionFinished=true;
      root.lastMessage=root.submittedJobs.length>0
        ?"Waiting for printer..."
       :"No jobs sent to printer";

      if(root.submittedJobs.length === 0||!root.printTrackingAvailable){
        root.finishPrinting(false);
      }else{
        root.refreshPrinterStatus();
      }
      return;
    }

    root.activePrint=root.printQueue[root.printIndex];
    root.lastMessage="Sending "+(root.printIndex+1)+
      "/"+root.printTotal+" to printer";
    printProcess.exec(["lp","--",root.activePrint.path]);
  }

  function extractJobId(output){
    let match=output.match(/request id is\s+(.+?)\s+\(/i);
    return match?match[1].trim():"";
  }

  function finishPrinting(wasCancelled){
    root.printing=false;
    root.activePrint=null;
    root.printQueue=[];

    if(wasCancelled){
      root.lastMessage="Print stopped";
    }else if(root.printFailureCount>0){
      root.lastMessage=root.printFailureCount+
        " file"+(root.printFailureCount===1?"":"s")+" couldn't be printed";
    } else{
      root.lastMessage=root.printTotal+" file"+
       (root.printTotal===1?"":"s")+" sent to printer";
    }

    root.cancelRequested=false;
    root.submissionFinished=false;
    root.refreshPrinterStatus();
  }

  function cancelPrinting(){
    if(!root.printing||root.cancelRequested)return;

    root.cancelRequested=true;
    root.lastMessage="Stopping print...";

    if(root.submittedJobs.length>0 && !cancelProcess.running)
      cancelProcess.exec(["cancel"].concat(root.submittedJobs));

    if(printProcess.running){
      printProcess.signal(15);
    }else{
      root.finishPrinting(true);
    }
  }

  function refreshPrinterStatus(){
    if(printerStatusProcess.running){
      if(root.submissionFinished)root.refreshAfterCurrentPrinterQuery=true;
      return;
    }
    printerStatusProcess.exec(["lpstat","-W","not-completed","-o"]);
  }

  function checkPrintCompletion(){
    if(!root.printing||!root.submissionFinished||
        !root.printTrackingAvailable||!root.printerStatusAvailable){
      return;
    }

    let lines=root.printerOutput===""
      ?[]:root.printerOutput.split(/\r?\n/);
    let activeJobs=0;

    for(let i=0; i<root.submittedJobs.length;i++){
      for(let j=0; j<lines.length; j++){
        let firstColumn=lines[j].trim().split(/\s+/)[0];
        if(firstColumn === root.submittedJobs[i]){
          activeJobs++;
          break;
        }
      }
    }

    if(activeJobs===0)root.finishPrinting(false);
  }

  function formatCountdown(totalSeconds){
    let seconds=totalSeconds<0?0:totalSeconds;
    let minutes=Math.floor(seconds/60);
    let remainder=seconds%60;
    return minutes+":"+(remainder<10?"0":"")+remainder;
  }

  // Serve drawerDirectory directly from the fixed share URL.
  function startSharing(){
    if(root.sharing||root.printing||root.files.length===0)return;

    root.qrPath=Quickshell.cachePath("statusbar-share-qr.svg");
    root.shareHost="";
    root.sharePort=0;
    root.shareUrl="";
    root.qrReady=false;
    root.shareStatusMessage="Preparing link...";
    root.sharing=true;

    shareServerProcess.exec([
      "python3","-u","-m","http.server",root.shareListenPort.toString(),
      "--directory",root.drawerDirectory,
      "--bind","0.0.0.0"
    ]);

    hostProcess.exec(["uname","-n"]);
  }

  function stopSharing(){
    if(!root.sharing&&!shareServerProcess.running)return;

    let qrToClean=root.qrPath;
    root.resetShareState("Share stopped");

    if(hostProcess.running)hostProcess.signal(15);
    if(shareServerProcess.running)shareServerProcess.signal(15);
    if(qrProcess.running)qrProcess.signal(15);
    if(qrFileCheckProcess.running)qrFileCheckProcess.signal(15);
    if(qrToClean!=="")shareCleanupProcess.exec(["rm","-f",qrToClean]);
  }

  function resetShareState(message){
    root.sharing=false;
    root.shareUrl="";
    root.qrReady=false;
    root.sharePort=0;
    root.shareHost="";
    shareTimeoutTimer.stop();
    if(message!==undefined)root.shareStatusMessage=message;
  }

  function tryFinalizeShareUrl(){
    if(!root.sharing||root.sharePort===0||root.shareHost==="")return;

    root.shareUrl="http://"+root.shareHost+".local:"+root.sharePort+"/";
    root.shareStatusMessage="Link ready";
    root.shareSecondsLeft=root.shareTimeoutSeconds;
    shareTimeoutTimer.restart();
    root.qrReady=false;
    qrProcess.exec([
      "qrencode","--type=SVG","--output",root.qrPath,root.shareUrl
    ]);
  }

  function handleShareServerLine(line){
    if(!root.sharing||root.sharePort!==0)return;

    let serverLine=String(line).trim();
    let match=serverLine.match(/\bport\s+(\d+)\b/i);
    if(match){
      root.sharePort=parseInt(match[1]);
      root.tryFinalizeShareUrl();
    }
  }

  Component.onCompleted:storageProcess.exec(["mkdir","-p",root.drawerDirectory])

  property bool storageReady:false

  Process{
    id:storageProcess

    onExited:function(exitCode){
      if(exitCode!==0){
        root.lastMessage="Error reading files";
        return;
      }

      root.storageReady=true;
      root.refreshFiles();
      root.refreshPrinterStatus();

      if(root.pendingDropUrls.length>0){
        let pendingUrls=root.pendingDropUrls.slice();
        root.pendingDropUrls=[];
        root.sendToDrawer(pendingUrls);
      }
    }
  }

  Process{
    id:fileScanner

    stdout:StdioCollector{
      onStreamFinished:{
        let lines=this.text.trim()===""
          ?[]:this.text.trim().split(/\r?\n/);

        let nextFiles=[];
        for(let i=0;i<lines.length;i++){
          if(lines[i]==="")continue;

          let separator=lines[i].indexOf("\t");
          let size=separator===-1
            ?0:Number(lines[i].substring(0,separator));
          let name=separator===-1
            ?lines[i]:lines[i].substring(separator+1);

          if(name==="")continue;
          nextFiles.push({
            name:name,
            path:root.drawerDirectory+"/"+name,
            size:size
          });
        }

        nextFiles.sort((a,b)=>a.name<b.name?-1:a.name>b.name?1:0);
        const becameEmpty=root.files.length>0&&nextFiles.length===0;
        root.files=nextFiles;
        if(becameEmpty)root.expanded=false;
      }
    }
  }

  Process{
    id:drawerProcess

    stdout:StdioCollector{
      onStreamFinished:root.drawerOutput=this.text.trim()
    }

    stderr:StdioCollector{
      onStreamFinished:root.drawerError=this.text.trim()
    }

    onExited:function(exitCode){
      let output=root.drawerOutput.replace(/\s+/g," ").trim();
      let error=root.drawerError.replace(/\s+/g," ").trim();

      if(exitCode!==0&&error!=="")
        root.lastMessage=output+" · "+error;
      else if(output!=="")
        root.lastMessage=output;
      else if(error!=="")
        root.lastMessage=error;
      else
        root.lastMessage=exitCode===0?"Files added":"Could not add files";

      root.refreshFiles();
    }
  }

  Process{
    id:deleteProcess

    stderr:StdioCollector{
      onStreamFinished:{
        let error=this.text.trim();
        if(error!=="")root.lastMessage=error;
      }
    }

    onExited:function(exitCode){
      if(exitCode===0)root.lastMessage="File deleted";
      root.refreshFiles();
    }
  }

  Process{
    id:printProcess
    environment:({ LC_ALL:"C" })

    stdout:StdioCollector{
      onStreamFinished:root.printOutput=this.text.trim()
    }

    stderr:StdioCollector{
      onStreamFinished:root.printError=this.text.trim()
    }

    onExited:function(exitCode){
      if(!root.activePrint)return;

      if(exitCode===0){
        let jobId=root.extractJobId(root.printOutput);
        if(jobId!==""){
          root.submittedJobs=root.submittedJobs.concat([jobId]);
        }else{
          root.printTrackingAvailable=false;
        }
      } else{
        root.printFailureCount++;
      }

      root.printIndex++;
      root.activePrint=null;

      if(root.cancelRequested){
        root.finishPrinting(true);
      }else{
        root.startNextPrint();
      }
    }
  }

  Process{id:cancelProcess}

  Process{
    id:printerStatusProcess
    environment:({ LC_ALL:"C" })

    stdout:StdioCollector{
      onStreamFinished:{
        root.printerStatusAvailable=true;
        root.printerOutput=this.text.trim();
        let lines=this.text.trim()===""
          ?[]
         :this.text.trim().split(/\r?\n/);
        root.queuedPrinterJobs=lines.length;
      }
    }

    stderr:StdioCollector{
      onStreamFinished:{
        if(this.text.trim()!==""){
          root.printerStatusAvailable=false;
          root.queuedPrinterJobs=-1;
        }
      }
    }

    onExited:function(exitCode){
      if(root.refreshAfterCurrentPrinterQuery){
        root.refreshAfterCurrentPrinterQuery=false;
        root.refreshPrinterStatus();
        return;
      }

      if(exitCode !== 0)root.printerStatusAvailable=false;
      root.checkPrintCompletion();
    }
  }

  Process{
    id:hostProcess

    stdout:StdioCollector{
      onStreamFinished:{
        root.shareHost=this.text.trim();
        root.tryFinalizeShareUrl();
      }
    }

    onExited:function(exitCode){
      if(exitCode!==0&&root.sharing&&root.shareHost===""){
        root.shareStatusMessage="Could not detect the device hostname";
      }
    }
  }

  // Read the long-running server's startup line as it streams.
  Process{
    id:shareServerProcess

    stdout:SplitParser{
      onRead:(line)=>root.handleShareServerLine(line)
    }

    stderr:SplitParser{
      onRead:(line)=>root.handleShareServerLine(line)
    }

    onExited:function(exitCode){
      let qrToClean=root.qrPath;
      let failedToStart=root.sharing&&root.sharePort===0;

      root.resetShareState(failedToStart
        ?"Could not start the server (is python3 installed?)"
        :"Share stopped");

      if(qrToClean!=="")shareCleanupProcess.exec(["rm","-f",qrToClean]);
    }
  }

  Process{
    id:qrProcess

    stderr:StdioCollector{
      onStreamFinished:{
        let error=this.text.trim();
        if(error!=="")root.shareStatusMessage="Could not generate the QR code (is qrencode installed?)";
      }
    }

    onExited:function(exitCode){
      if(!root.sharing)return;

      if(exitCode!==0){
        root.qrReady=false;
        root.shareStatusMessage="Could not generate the QR code (is qrencode installed?)";
        return;
      }

      qrFileCheckProcess.exec(["test","-s",root.qrPath]);
    }
  }

  Process{
    id:qrFileCheckProcess

    onExited:function(exitCode){
      if(!root.sharing)return;

      root.qrReady=(exitCode===0);
      if(exitCode!==0)
        root.shareStatusMessage="The QR code file was not created";
    }
  }

  Process{id:shareCleanupProcess}

  Timer{
    interval:3000
    running:root.storageReady&&(root.expanded||root.sharing)
    repeat:true
    onTriggered:root.refreshFiles()
  }

  Timer{
    interval:4000
    running:root.storageReady&&(root.expanded||root.printing)
    repeat:true
    onTriggered:root.refreshPrinterStatus()
  }

  Timer{
    id:shareTimeoutTimer
    interval:1000
    repeat:true
    running:false
    onTriggered:{
      root.shareSecondsLeft--;
      if(root.shareSecondsLeft<=0)root.stopSharing();
    }
  }

  Component.onDestruction:{
    if(shareServerProcess.running)shareServerProcess.signal(15);
  }

  collapsedContent:Component{
    Item{
      anchors.fill:parent

      RowLayout{
        anchors.fill:parent
        anchors.leftMargin:10
        anchors.rightMargin:12
        spacing:10

        Rectangle{
          Layout.preferredWidth:30
          Layout.preferredHeight:30
          radius:8
          color:root.printing?Theme.accentAlt.alpha(0.2)
              :root.sharing?Theme.accent.alpha(0.2)
              :Qt.alpha(Theme.foreground,0.1)

          Text{
            anchors.centerIn:parent
            text:root.printing?""
                :root.sharing?"󰐷"
                :"󰈙"
            color:root.printing?Theme.accentAlt
                :root.sharing?Theme.accent
                :Theme.foreground
            font.pixelSize:16
          }
        }

        ColumnLayout{
          Layout.fillWidth:true
          spacing:1

          Text{
            Layout.fillWidth:true
            text:root.printing?"Printing"
                :root.sharing?"Sharing"
                :"File drawer"
            color:Theme.foreground
            font.pixelSize:12
            font.bold:true
            elide:Text.ElideRight
          }

          Text{
            Layout.fillWidth:true
            text:root.printing
              ?(root.printIndex+" / "+root.printTotal)
             :root.sharing
                ?(root.shareUrl!==""
                ?"Active · "+root.formatCountdown(root.shareSecondsLeft)
                :"Preparing...")
             :(root.files.length+" file"+
               (root.files.length===1?"":"s"))
            color:root.printing?"#f9e2af":root.sharing?Theme.accent:Theme.muted
            font.pixelSize:10
            elide:Text.ElideRight
          }
        }

        Rectangle{
          Layout.preferredWidth:7
          Layout.preferredHeight:7
          radius:3.5
          visible:root.printing||root.sharing
          color:root.printing?"#f9e2af":"#a6e3a1"
        }
      }
    }
  }

  expandedContent:Component{
    Item{
      anchors.fill:parent
      anchors.margins:8

      ColumnLayout{
        anchors.fill:parent
        spacing:6

        Item{
          Layout.fillWidth:true
          Layout.fillHeight:true
          Layout.minimumHeight:0

          Text{
            anchors.centerIn:parent
            visible:root.files.length===0
            text:"Drop files here"
            color:Theme.muted
            font.pixelSize:11
            font.italic:true
          }

          ListView{
            anchors.fill:parent
            visible:root.files.length>0
            // verticalLayoutDirection:ListView.BottomToTop
            model:root.files
            spacing:4
            clip:true

            delegate:Item{
              required property var modelData
              property var fileData:modelData

              width:ListView.view.width
              height:28

              Rectangle{
                anchors.fill:parent
                radius:5
                color:fileDragHandler.active?Qt.alpha(Theme.accent,0.25):Theme.surface
                border.width:fileDragHandler.active?1:0
                border.color:Theme.accent
              }

              Text{
                anchors.left:parent.left
                anchors.leftMargin:8
                anchors.right:fileSizeText.left
                anchors.rightMargin:4
                anchors.verticalCenter:parent.verticalCenter
                text:"󰈙  "+fileData.name
                color:Theme.foreground
                font.pixelSize:10
                elide:Text.ElideRight
              }

              Text{
                id:fileSizeText
                anchors.right:deleteButton.left
                anchors.rightMargin:8
                anchors.verticalCenter:parent.verticalCenter
                text:root.formatFileSize(fileData.size)
                color:Theme.muted
                font.pixelSize:9
              }

              Drag.active:fileDragHandler.active&&!root.printing
              Drag.dragType:Drag.Automatic
              Drag.supportedActions:Qt.CopyAction
              Drag.proposedAction:Qt.CopyAction
              Drag.hotSpot.x:width/2
              Drag.hotSpot.y:height/2
              Drag.mimeData:({
                "text/uri-list":root.pathToUrl(fileData.path)+ "\r\n"
              })

              Text{
                id:deleteButton
                anchors.right:parent.right
                anchors.rightMargin:8
                anchors.verticalCenter:parent.verticalCenter
                text:"󰩺"
                color:deleteHover.hovered?Theme.error:Theme.muted
                font.pixelSize:15

                HoverHandler{id:deleteHover}
                TapHandler{
                  enabled:!root.printing
                  onTapped:root.deleteFile(fileData)
                }
              }

              DragHandler{
                id:fileDragHandler
                enabled:!root.printing
                target:null
                acceptedButtons:Qt.LeftButton
              }
            }
          }
        }

        Text{
          Layout.fillWidth:true
          text:root.printing?root.lastMessage
           :(root.lastMessage+(root.queuedPrinterJobs>=0?" · Queue:"+root.queuedPrinterJobs:""))
          color:root.printing?"#f9e2af":Theme.muted
          font.pixelSize:9
          elide:Text.ElideRight
        }

        Rectangle{
          Layout.fillWidth:true
          Layout.maximumWidth:260
          Layout.preferredHeight:Math.min(260,width)
          Layout.alignment:Qt.AlignHCenter
          visible:root.sharing
          radius:6
          color:Theme.surface

          Image{
            anchors.fill:parent
            anchors.margins:8
            source:root.qrReady?root.pathToUrl(root.qrPath):""
            fillMode:Image.PreserveAspectFit
            smooth:true
            cache:false
            visible:root.qrReady
          }

          Text{
            anchors.centerIn:parent
            visible:!root.qrReady
            text:"···"
            color:Theme.surface
            font.pixelSize:16
            font.bold:true
          }
        }

        RowLayout{
          Layout.fillWidth:true
          spacing:8

          Item{Layout.fillWidth:true}

          Rectangle{
            Layout.preferredWidth:34
            Layout.preferredHeight:34
            radius:17
            color:root.printing||root.copying||root.files.length===0
              ?Theme.outline:Qt.alpha(Theme.foreground,0.1)

            Text{
              anchors.centerIn:parent
              text:"󰆴"
              color:root.printing||root.copying||root.files.length===0
                ?Theme.muted:Theme.foreground
              font.pixelSize:17
            }

            TapHandler{
              enabled:!root.printing&&!root.copying&&root.files.length>0
              onTapped:root.clearFiles()
            }
          }

          Rectangle{
            Layout.preferredWidth:34
            Layout.preferredHeight:34
            radius:17
            color:root.printing?Theme.muted:
             (root.files.length>0&&!root.copying?Theme.accent:Theme.outline)

            Text{
              anchors.centerIn:parent
              text:root.printing?"󰜺":""
              color:root.printing||root.files.length>0?Theme.accentFor:Theme.muted
              font.pixelSize:17
            }

            TapHandler{
              enabled:root.printing ||(root.files.length>0 && !root.copying)
              onTapped:root.printing?root.cancelPrinting():root.startPrinting()
            }
          }

          Rectangle{
            Layout.preferredWidth:34
            Layout.preferredHeight:34
            radius:17
            color:root.sharing?Theme.error
                :(root.printing||root.copying||root.files.length===0?Theme.outline:Qt.alpha(Theme.foreground,0.1))

            Text{
              anchors.centerIn:parent
              text:root.sharing?"󰅖":"󰐷"
              color:root.sharing?Theme.errorFor
                  :(root.printing||root.copying||root.files.length===0?Theme.muted:Theme.foreground)
              font.pixelSize:17
            }

            TapHandler{
              enabled:root.sharing||(!root.printing&&!root.copying&&root.files.length>0)
              onTapped:root.sharing?root.stopSharing():root.startSharing()
            }
          }
        }
      }
    }
  }

  DropArea{
    id:drawerDropArea
    anchors.fill:parent
    enabled:!root.printing&&!root.copying

    onEntered:root.expanded=true
    onDropped:function(drop){
      if(!root.printing&&!root.copying&&drop.urls&&drop.urls.length>0){
        drop.accept(Qt.CopyAction);
        root.sendToDrawer(drop.urls);
      }
    }

    Rectangle{
      anchors.fill:parent
      visible:drawerDropArea.containsDrag&&!root.printing&&!root.copying
      radius:6
      color:Qt.alpha(Theme.accent,0.25)
      border.width:1
      border.color:Theme.accent

      Text{
        anchors.centerIn:parent
        text:"Drop to save"
        color:Theme.foreground
        font.pixelSize:11
        font.bold:true
      }
    }
  }
}
