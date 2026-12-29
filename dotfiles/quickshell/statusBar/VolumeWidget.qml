import QtQuick
import ".."

SliderWidget{
  id: root

  readonly property real vol:AudioState.volume
  readonly property bool isMuted:AudioState.muted

  level:Math.max(0,Math.min(1,root.vol))
  icon:root.isMuted?"󰝟":(root.vol>0.5?"":"")
  progressColor:root.isMuted?Theme.muted:Theme.accent
  iconColor: root.level > 0.15?Theme.accentFor:Theme.accent
  valueText: Math.round(root.vol*100)+"%"
  valueColor: root.level>0.85?Theme.accentFor:Theme.accent
  secondaryActionEnabled:true
  iconActionEnabled:true

  onLevelRequested:level=>AudioState.setVolume(level)
  onSecondaryActionRequested:AudioState.toggleMute()
}
