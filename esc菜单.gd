extends Panel
@onready var rebind_panel = get_parent().get_node("改键面板")


func _on_改键_pressed() -> void:
	rebind_panel.open()
	visible = false  # 关闭ESC菜单


func _on_返回_pressed() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_退出游戏_pressed() -> void:
	get_tree().quit()
