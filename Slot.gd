extends Panel

## 快捷栏技能槽：显示图标、按键提示（R/E/Q）和冷却数字。

@export var slot_index: int = 0
var current_skill: Skill = null
var _cooldown_label: Label
var _key_label: Label
var _cooldown_remaining: float = 0.0

@onready var icon_display: TextureRect = $图标

func _ready() -> void:
	_key_label = get_node_or_null("按键提示") as Label
	for child in get_children():
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon_display != null:
		icon_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ensure_cooldown_label()
	update_display()

func _ensure_cooldown_label() -> void:
	_cooldown_label = get_node_or_null("冷却") as Label
	if _cooldown_label != null:
		return
	_cooldown_label = Label.new()
	_cooldown_label.name = "冷却"
	_cooldown_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cooldown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cooldown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cooldown_label.add_theme_font_size_override("font_size", 26)
	_cooldown_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_cooldown_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_cooldown_label.add_theme_constant_override("outline_size", 4)
	_cooldown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cooldown_label.visible = false
	add_child(_cooldown_label)

func set_skill(skill: Skill) -> void:
	current_skill = skill
	update_display()

func set_cooldown(remaining: float, _total: float) -> void:
	_cooldown_remaining = remaining
	if _cooldown_label != null:
		if remaining > 0.01:
			_cooldown_label.text = str(ceili(remaining))
			_cooldown_label.visible = true
		else:
			_cooldown_label.visible = false
	var alpha := 1.0 if current_skill != null else 0.35
	if remaining > 0.01 and current_skill != null:
		alpha = 0.55
	modulate = Color(1, 1, 1, alpha)

func update_display() -> void:
	if icon_display == null:
		return
	if current_skill != null and current_skill.icon != null:
		icon_display.texture = current_skill.icon
	else:
		icon_display.texture = null
	if _key_label != null:
		_key_label.text = ["R", "E", "Q"][clampi(slot_index, 0, 2)]
	if current_skill != null:
		tooltip_text = "%s\n%s" % [current_skill.name, current_skill.description]
	else:
		tooltip_text = "空技能槽"
	modulate = Color(1, 1, 1, 1.0 if current_skill != null else 0.35)
