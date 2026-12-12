extends Panel

@export var slot_index: int = 0
var current_skill = null

@onready var icon_display = $图标   # 前提是技能槽X下面有叫“图标”的子节点

func _ready():
	print("✅ 技能槽 ", slot_index, " 脚本已运行！")

func update_display():
	if icon_display == null:
		print("⚠️ 技能槽 ", slot_index, " 缺少 '图标' 子节点")
		return
	
	if current_skill and current_skill.icon:
		icon_display.texture = current_skill.icon
		modulate = Color(1, 1, 1, 1)
	else:
		icon_display.texture = null
		modulate = Color(1, 1, 1, 0.3)
