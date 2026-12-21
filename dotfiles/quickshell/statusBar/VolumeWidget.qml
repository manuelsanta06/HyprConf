import QtQuick
import ".."

SliderWidget{
  id: root

  readonly property real vol:AudioState.volume
  readonly property bool isMuted:AudioState.muted

  level:Math.max(0,Math.min(1,root.vol))
  icon:root.isMuted?"󰝟":(root.vol>0.5?"":"")
  progressColor:root.isMuted?"#6c7086":Theme.accent
  iconColor: root.level > 0.15?"#0f0f14":Theme.accent
  valueText: Math.round(root.vol*100)+"%"
  valueColor: root.level>0.85?"#0f0f14":Theme.accent
  secondaryActionEnabled:true

  onLevelRequested:level=>AudioState.setVolume(level)
  onSecondaryActionRequested:AudioState.toggleMute()
}
