extends Resource
class_name Skill

@export var id: String = ""
@export var name: String = "未命名技能"
@export var icon: Texture2D
@export var description: String = ""
@export var cooldown: float = 1.0

func execute(player: Node):
	print("▶ 执行技能: ", name)
