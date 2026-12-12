extends Sprite2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	position = Vector2(17.37, 18.064)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _input(event: InputEvent):
	# ===== 数字键切换技能（写死坐标） =====
	if event is InputEventKey and event.is_pressed():
		var cursor = get_parent().get_node("UI/选中光标")
		
		if event.keycode == KEY_1:
			position = Vector2(17.37, 18.064)
			print("切换到技能: 1")
		
		elif event.keycode == KEY_2:
			position = Vector2(56.278, 18.064)
			print("切换到技能: 2")
		
		elif event.keycode == KEY_3:
			position = Vector2(95.186, 18.064)
			print("切换到技能: 3")
		
		elif event.keycode == KEY_4:
			position = Vector2(134.094, 18.064)
			print("切换到技能: 4")
		
		elif event.keycode == KEY_5:
			position = Vector2(173.002, 18.064)
			print("切换到技能: 5")
		
		elif event.keycode == KEY_TAB:
			print("打开背包（待实现）")
