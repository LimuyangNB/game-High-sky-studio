extends Skill

## 钢卷·大运压境：召唤钢卷沿地面滚动。
func execute(player: Node) -> bool:
	if player == null or not player.has_method("cast_steel_coil"):
		return false
	return player.cast_steel_coil()
