extends Panel

# ===== 需要改键的动作列表 =====
const ACTIONS = [
	"move_forward",
	"move_backward",
	"move_left",
	"move_right",
	"jump",
	"tab",
	"flashlight",
]

const DISPLAY_NAMES = {
	"move_forward": "前进",
	"move_backward": "后退",
	"move_left": "左移",
	"move_right": "右移",
	"jump": "跳跃",
	"tab": "背包",
	"flashlight": "手电筒",
}

# ===== 使用 $ 直接获取子节点（不需要拖拽） =====
@onready var action_list: VBoxContainer = $动作列表
@onready var reset_button: Button = $重置按钮
@onready var close_button: Button = $关闭按钮

# ===== 状态 =====
var waiting_for_action: String = ""
var button_map: Dictionary = {}

# ============================================================
func _ready():
	# 检查节点是否都存在
	if action_list == null:
		print("❌ 错误：找不到 '动作列表' 子节点，请检查节点名称")
		return
	if reset_button == null:
		print("❌ 错误：找不到 '重置按钮' 子节点，请检查节点名称")
		return
	if close_button == null:
		print("❌ 错误：找不到 '关闭按钮' 子节点，请检查节点名称")
		return
	
	# 连接信号
	reset_button.pressed.connect(_on_reset_pressed)
	close_button.pressed.connect(_on_close_pressed)
	
	# 构建动态动作行
	build_action_rows()
	
	# 默认隐藏
	visible = false
	print("✅ 改键面板初始化成功")

# ============================================================
func build_action_rows():
	# 清空旧内容（保留标题等？这里假设 action_list 是专门放行的容器）
	for child in action_list.get_children():
		child.queue_free()
	
	button_map.clear()
	
	for action in ACTIONS:
		var row = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		
		var label = Label.new()
		label.text = DISPLAY_NAMES.get(action, action)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		
		var btn = Button.new()
		btn.text = get_action_key_text(action)
		btn.custom_minimum_size = Vector2(100, 30)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		
		# 保存映射
		button_map[action] = btn
		# 连接信号
		btn.pressed.connect(_on_key_button_pressed.bind(action, btn))
		
		row.add_child(label)
		row.add_child(btn)
		action_list.add_child(row)
		
		# 添加分隔线
		if action != ACTIONS[-1]:
			var sep = HSeparator.new()
			action_list.add_child(sep)

# ============================================================
func get_action_key_text(action: String) -> String:
	var events = InputMap.action_get_events(action)
	for event in events:
		if event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			if code != 0:
				return OS.get_keycode_string(code)
	return "未绑定"

# ============================================================
func _on_key_button_pressed(action: String, btn: Button):
	if waiting_for_action == action:
		waiting_for_action = ""
		btn.text = get_action_key_text(action)
		return
	
	if waiting_for_action != "":
		var old_btn = button_map.get(waiting_for_action)
		if old_btn:
			old_btn.text = get_action_key_text(waiting_for_action)
	
	waiting_for_action = action
	btn.text = "按下任意键..."

# ============================================================
func _input(event: InputEvent):
	if waiting_for_action == "" or not visible:
		return
	
	if event is InputEventKey and event.is_pressed():
		if event.keycode == KEY_ESCAPE:
			return  # 禁止绑定 Esc
		
		var action = waiting_for_action
		var btn = button_map.get(action)
		if btn == null:
			return
		
		var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		if code == 0:
			return
		InputMap.action_erase_events(action)
		var key_event := InputEventKey.new()
		key_event.physical_keycode = code
		InputMap.action_add_event(action, key_event)
		
		btn.text = OS.get_keycode_string(code)
		waiting_for_action = ""
		save_bindings()

# ============================================================
func save_bindings():
	var config = ConfigFile.new()
	for action in ACTIONS:
		var events = InputMap.action_get_events(action)
		var keycodes: Array = []
		for ev in events:
			if ev is InputEventKey:
				var code: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
				if code != 0:
					keycodes.append(code)
		config.set_value("bindings", action, keycodes)
	config.save("user://keybindings.cfg")
	print("✅ 按键配置已保存")

# ============================================================
func load_bindings():
	var config = ConfigFile.new()
	if config.load("user://keybindings.cfg") != OK:
		return
	for action in ACTIONS:
		var keycodes: Array = config.get_value("bindings", action, [])
		if keycodes.is_empty():
			continue
		InputMap.action_erase_events(action)
		for keycode in keycodes:
			var ev = InputEventKey.new()
			ev.physical_keycode = int(keycode)
			InputMap.action_add_event(action, ev)
	print("✅ 按键配置已加载")

# ============================================================
func _on_reset_pressed():
	reset_to_default()
	for action in ACTIONS:
		var btn = button_map.get(action)
		if btn:
			btn.text = get_action_key_text(action)
	save_bindings()

# ============================================================
func reset_to_default():
	var defaults = {
		"move_forward": [KEY_W],
		"move_backward": [KEY_S],
		"move_left": [KEY_A],
		"move_right": [KEY_D],
		"jump": [KEY_SPACE],
		"tab": [KEY_TAB],
		"flashlight": [KEY_L],
	}
	for action in ACTIONS:
		var keys = defaults.get(action, [])
		InputMap.action_erase_events(action)
		for keycode in keys:
			var ev = InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(action, ev)

# ============================================================
func _on_close_pressed():
	visible = false
	waiting_for_action = ""
	for action in ACTIONS:
		var btn = button_map.get(action)
		if btn:
			btn.text = get_action_key_text(action)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# ============================================================
func open():
	load_bindings()
	for action in ACTIONS:
		var btn = button_map.get(action)
		if btn:
			btn.text = get_action_key_text(action)
	visible = true
