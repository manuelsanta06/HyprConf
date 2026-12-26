import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../components"
import ".."

ExpandableModule{
  id:clockWidget
  
  property bool textBottom:false
  textOnBottom:textBottom
  clickeable:true
  collapsedHeight:28 
  expandedHeight:140

  collapsedContent:Component{
    Item{
      Text{
        id:timeLabel
        anchors.centerIn:parent
        text:Qt.formatTime(ClockState.now,"HH:mm")
        font.pixelSize:18
        font.family:"monospace"
        color:ClockState.timerExpired?Theme.accent:Theme.foreground
        font.weight:Font.Bold
      }

      Text{
        anchors.left:parent.left
        anchors.leftMargin:8
        anchors.verticalCenter:parent.verticalCenter
        width:Math.max(0,(parent.width-timeLabel.width)/2-16)
        text:ClockState.now.toLocaleDateString(Qt.locale("en_US"),"d ddd")
        color:Qt.alpha(Theme.foreground,0.75)
        font.pixelSize:10
        elide:Text.ElideRight
      }

      Text{
        anchors.right:parent.right
        anchors.rightMargin:8
        anchors.verticalCenter:parent.verticalCenter
        width:Math.max(0,(parent.width-timeLabel.width)/2-16)
        text:ClockState.now.toLocaleDateString(Qt.locale("en_US"),"MMMM")
        color:Qt.alpha(Theme.foreground,0.75)
        font.pixelSize:10
        horizontalAlignment:Text.AlignRight
        elide:Text.ElideRight
      }
    }
  }

  expandedContent:Component{
    ColumnLayout{
      anchors.fill:parent
      anchors.margins:8
      spacing:8

      RowLayout{
        Layout.fillWidth:true
        Layout.minimumHeight:28
        Layout.maximumHeight:28
        Text{
          Layout.fillWidth:true
          text:ClockState.timerExpired?"Time's up":ClockState.timerActive?
            "Timer · "+ClockState.timerText:"Timer"
          color:ClockState.timerExpired?Theme.accent:Theme.accentAlt
          font.pixelSize:11
        }
        ClockButton{
          Layout.minimumWidth:60
          Layout.maximumWidth:60
          text:ClockState.soundEnabled?"Sound":"Muted"
          enabled:ClockState.ready
          onClicked:ClockState.toggleSound()
        }
      }

      RowLayout{
        Layout.fillWidth:true
        Layout.minimumHeight:28
        Layout.maximumHeight:28
        spacing:4
        MinutesInput{
          id:timerMinutes
          Layout.minimumWidth:0
          Layout.preferredWidth:1
          visible:!ClockState.timerActive&&!ClockState.timerExpired
        }
        Item{Layout.fillWidth:true;visible:ClockState.timerExpired}
        ClockButton{
          Layout.fillWidth:ClockState.timerActive
          Layout.minimumWidth:ClockState.timerActive?0:60
          Layout.maximumWidth:ClockState.timerActive?Infinity:60
          text:ClockState.timerActive?(ClockState.timerPaused?"Resume":"Pause"):
            ClockState.timerExpired?"Dismiss":"Start"
          onClicked:{
            if(ClockState.timerActive)ClockState.pauseTimer()
            else if(ClockState.timerExpired)ClockState.dismissTimer()
            else ClockState.startTimer(timerMinutes.value)
          }
        }
        ClockButton{
          visible:ClockState.timerActive
          Layout.minimumWidth:60
          Layout.maximumWidth:60
          text:"Cancel"
          onClicked:ClockState.dismissTimer()
        }
      }

      Text{
        text:"Time reminder"
        color:Theme.accentAlt
        font.pixelSize:11
      }

      RowLayout{
        Layout.fillWidth:true
        Layout.minimumHeight:28
        Layout.maximumHeight:28
        spacing:4
        Repeater{
          model:[0,15,20,30]
          delegate:ClockButton{
            required property int modelData
            Layout.fillWidth:true
            selected:ClockState.reminderEnabled?
              modelData===ClockState.reminderInterval:modelData===0
            text:modelData?modelData+"m":"Off"
            enabled:ClockState.ready
            onClicked:ClockState.configureReminder(modelData)
          }
        }
      }
    }
  }
}
