extends Panel

@onready var grid = $技能网格
@onready var close_btn = $关闭按钮

@export var skill_list: Array[Skill] = []

func _ready():
	print("网格节点: ", grid)
	modulate = Color(1, 1, 1, 0.5)
	close_btn.pressed.connect(_on_close_pressed)
	populate_grid()

func populate_grid():
	for child in grid.get_children():
		child.queue_free()
	
	for skill in skill_list:
		if skill == null:
			print("⚠️ 发现空的技能资源，跳过")
			continue
		var icon = TextureRect.new()
		icon.texture = skill.icon   # 如果技能没有图标，texture 会是 null，但不会报错
		icon.size = Vector2(64, 64)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.set_meta("skill", skill)   # 存储技能对象
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		
		var script = preload("res://SkillIcon.gd")
		icon.set_script(script)
		
		grid.add_child(icon)

func _on_close_pressed():
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
