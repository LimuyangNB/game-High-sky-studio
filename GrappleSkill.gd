extends Skill

## 墨线钩索：向准星命中的锚点或敌人发射钩索。
func execute(player: Node) -> bool:
	if player == null or not player.has_method("cast_grapple"):
		return false
	return player.cast_grapple()
