extends Panel

## 技能背包：列出已拥有技能；把图标拖到下方 Q/E/R/X/G 槽位即可装备或替换。
## 技能箱开启后会通过 Player.skills_changed 刷新列表。

@onready var grid: GridContainer = $技能网格
@onready var close_btn: Button = $关闭按钮

var _player: CharacterBody3D = null

func _ready() -> void:
	var candidates := get_tree().get_nodes_in_group("player")
	if not candidates.is_empty():
		_player = candidates[0] as CharacterBody3D
	if _player != null and _player.has_signal("skills_changed"):
		_player.connect("skills_changed", _on_skills_changed)
	close_btn.pressed.connect(_on_close_pressed)
	visibility_changed.connect(_on_visibility_changed)
	refresh()

func _on_visibility_changed() -> void:
	if visible:
		refresh()

func _on_skills_changed() -> void:
	if visible:
		refresh()

func refresh() -> void:
	if _player == null:
		var candidates := get_tree().get_nodes_in_group("player")
		if not candidates.is_empty():
			_player = candidates[0] as CharacterBody3D
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	if _player == null or not _player.has_method("get_owned_skills"):
		return
	for skill in _player.get_owned_skills():
		if skill == null:
			continue
		grid.add_child(_make_item(skill))

func _make_item(skill: Skill) -> Control:
	var item := VBoxContainer.new()
	item.custom_minimum_size = Vector2(96, 122)
	item.add_theme_constant_override("separation", 4)

	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(96, 96)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = skill.icon
	icon.modulate = Color(0.82, 0.96, 1.0, 1.0)
	icon.mouse_filter = Control.MOUSE_FILTER_STOP
	icon.set_meta("skill", skill)
	icon.tooltip_text = "%s\n%s" % [skill.name, skill.description]
	icon.set_script(preload("res://SkillIcon.gd"))

	var name_label := Label.new()
	name_label.text = skill.name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	item.add_child(icon)
	item.add_child(name_label)
	return item

func _on_close_pressed() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
