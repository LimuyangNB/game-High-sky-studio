extends StaticBody3D

## 技能箱：打开后把 断流 / 钢卷 / 钩索 加入玩家的已拥有技能并自动装备。

@export var skills: Array[Skill] = []

@onready var title_label: Label3D = get_node_or_null("TitleLabel") as Label3D
@onready var glow: MeshInstance3D = get_node_or_null("Glow") as MeshInstance3D

var opened: bool = false

func _ready() -> void:
	add_to_group("interactable")

func get_prompt(_player: Node) -> String:
	if opened:
		return "技能箱已开启"
	return "按 F 打开技能箱（断流 / 钢卷 / 钩索）"

func interact(player: Node) -> void:
	if opened or player == null:
		return
	opened = true
	if title_label != null:
		title_label.text = "技能箱 · 已开启"
	if glow != null:
		glow.visible = false
	var granted: Array[Skill] = []
	if player.has_method("unlock_skills"):
		granted = player.unlock_skills(skills)
	if player.has_method("show_message") and granted.size() > 0:
		var names := PackedStringArray()
		for skill in granted:
			if skill != null:
				names.append(skill.name)
		player.show_message("获得技能：" + "、".join(names), 3.0)
	if player.has_method("open_backpack"):
		player.open_backpack()
