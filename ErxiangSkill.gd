extends Skill

## 二向箔：在 3D / 2D 形态之间切换。
## 2D 形态会缩窄水平碰撞体，并且不再与 fence 层碰撞。

func execute(player: Node) -> bool:
	if player == null or not player.has_method("toggle_two_dimensional"):
		return false
	return player.toggle_two_dimensional()
