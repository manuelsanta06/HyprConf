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
  expandedHeight:280

  QtObject{
    id:time
    readonly property date now:ClockState.now
    property string timeStr:Qt.formatTime(now,"HH:mm")
    
    property int day:now.getDate()
    property int month:now.getMonth()
    property int year:now.getFullYear()
    property var daysName:["L","M","M","J","V","S","D"]
    
    property int firstDayOffset:{
      let d=new Date(year,month,1).getDay();
      return(d===0)?6:d-1;
    }
    property int daysInMonth:new Date(year, month + 1, 0).getDate()
  }

  collapsedContent:Component{
    Item{
      Text{
        anchors.centerIn:parent
        text:time.timeStr
        font.pixelSize:18
        font.family:"monospace"
        color:"#e8e8f0"
        font.weight:Font.Bold
      }
    }
  }

  expandedContent:Component{
    ColumnLayout{
      anchors.fill:parent
      anchors.margins:8
      spacing:8

      Text{
        Layout.alignment:Qt.AlignHCenter
        text:Qt.formatDate(time.now,"MMMM yyyy").toUpperCase()
        color:Theme.accent
        font.pixelSize:11
        font.bold:true
        font.letterSpacing:1
      }

      GridLayout{
        columns:7
        rowSpacing:4
        columnSpacing:2
        Layout.fillWidth:true

        Repeater{
          model:time.daysName
          Text{
            text:modelData
            color:"#6c7086"
            font.pixelSize:10
            font.bold:true
            Layout.fillWidth:true
            horizontalAlignment:Text.AlignHCenter
          }
        }

        Repeater{
          model:time.firstDayOffset
          Item{ Layout.preferredWidth:22; Layout.preferredHeight:22 }
        }

        Repeater{
          model:time.daysInMonth
          Rectangle{
            Layout.preferredWidth:22
            Layout.preferredHeight:22
            radius:11
            // Highlight the current day.
            color:(index + 1 === time.day) ? Theme.accent :"transparent"

            Text{
              anchors.centerIn:parent
              text:index + 1
              font.pixelSize:9
              font.bold:(index + 1 === time.day)
              color:(index + 1 === time.day) ? "#11111b" :"#cdd6f4"
            }
          }
        }
      }

      Text{
        Layout.alignment:Qt.AlignHCenter
        text:Qt.formatDate(time.now, "dddd, d MMM")
        font.pixelSize:9
        color:"#6c7086"
        font.italic:true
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
          delegate:Button{
            id:reminderButton
            required property int modelData
            readonly property bool selected:ClockState.reminderEnabled?
              modelData===ClockState.reminderInterval:modelData===0
            Layout.fillWidth:true
            Layout.fillHeight:true
            enabled:ClockState.ready
            focusPolicy:Qt.NoFocus
            padding:0
            onClicked:ClockState.configureReminder(modelData)

            contentItem:Text{
              text:reminderButton.modelData?reminderButton.modelData+"m":"Off"
              color:reminderButton.selected?Theme.accentFor:Theme.foreground
              font.pixelSize:11
              horizontalAlignment:Text.AlignHCenter
              verticalAlignment:Text.AlignVCenter
            }
            background:Rectangle{
              radius:6
              color:reminderButton.selected?Theme.accent:
                Qt.alpha(Theme.foreground,reminderButton.hovered?0.12:0.06)
            }
          }
        }
      }
    }
  }
}
