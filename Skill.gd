extends Resource
class_name Skill

## 技能数据基类。具体技能继承本类并覆盖 execute()。
## execute() 返回 true 表示技能成功释放，玩家侧据此开始冷却。

@export var id: String = ""
@export var name: String = "未命名技能"
@export var icon: Texture2D
@export var description: String = ""
@export_range(0.0, 60.0, 0.1) var cooldown: float = 1.0

func execute(_player: Node) -> bool:
	push_warning("Skill '%s' 没有实现 execute()。" % name)
	return false
