extends Skill

## 冲锋：沿角色朝向前方快速位移，路径上的敌人受到伤害加成。

func execute(player: Node) -> bool:
	if player == null or not player.has_method("start_charge"):
		return false
	return player.start_charge()
