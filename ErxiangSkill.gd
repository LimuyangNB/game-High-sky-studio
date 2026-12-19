extends Skill

## 二向箔·纸片化：进入 2D 状态 3 秒，期间可穿过栅栏和窄缝。
func execute(player: Node) -> bool:
	if player == null or not player.has_method("activate_two_dimensional"):
		return false
	return player.activate_two_dimensional()
