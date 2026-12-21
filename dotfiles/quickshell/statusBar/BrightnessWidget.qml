import QtQuick
import ".."

SliderWidget{
  id: root

  implicitHeight:45

  level:BrightnessState.level
  icon: "󰃠"
  progressColor:Theme.accentAlt
  iconColor: root.level>0.15?"#0f0f14":Theme.accentAlt
  valueColor: root.level>0.85?"#0f0f14":Theme.accentAlt
  leftMargin: 16
  rightMargin: 16
  cornerRadius: 6

  onLevelRequested:level=>BrightnessState.setLevel(level)
}
