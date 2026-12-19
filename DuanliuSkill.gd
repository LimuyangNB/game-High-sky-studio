extends Skill

## 赛博点穴·断流：短扇形近战，给敌人挂断流标记，或定住机关。
func execute(player: Node) -> bool:
	if player == null or not player.has_method("cast_duanliu"):
		return false
	return player.cast_duanliu()
