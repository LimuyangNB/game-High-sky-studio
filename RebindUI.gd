extends Panel

const ACTIONS := [
	"move_forward",
	"move_backward",
	"move_left",
	"move_right",
	"jump",
	"sprint",
	"crouch",
	"slide",
	"attack",
	"block",
	"interact",
	"tab",
	"map",
	"scan",
	"flashlight",
	"skill_1",
	"skill_2",
	"skill_3",
	"skill_4",
	"skill_5",
]

const DISPLAY_NAMES := {
	"move_forward": "前进",
	"move_backward": "后退",
	"move_left": "左移",
	"move_right": "右移",
	"jump": "跳跃 / 二段轻功",
	"sprint": "疾跑",
	"crouch": "下蹲",
	"slide": "滑铲",
	"attack": "普攻（鼠标左键）",
	"block": "格挡 / 招架（鼠标右键）",
	"interact": "交互",
	"tab": "技能背包",
	"map": "地图",
	"scan": "赛博义眼",
	"flashlight": "手电筒",
	"skill_1": "技能 1（Q 槽）",
	"skill_2": "技能 2（E 槽）",
	"skill_3": "技能 3（R 槽）",
	"skill_4": "技能 4（X 槽）",
	"skill_5": "技能 5（G 槽）",
}

var waiting_for_action: String = ""
var button_map: Dictionary = {}

@onready var action_list: VBoxContainer = $动作列表滚动/动作列表
@onready var reset_button: Button = $重置按钮
@onready var close_button: Button = $关闭按钮

func _ready() -> void:
	if action_list == null or reset_button == null or close_button == null:
		push_error("RebindUI: 缺少动作列表/重置/关闭节点")
		return
	reset_button.pressed.connect(_on_reset_pressed)
	close_button.pressed.connect(_on_close_pressed)
	build_action_rows()
	visible = false
	print("✅ 改键面板初始化成功")

func build_action_rows() -> void:
	for child in action_list.get_children():
		action_list.remove_child(child)
		child.queue_free()
	button_map.clear()
	for i in ACTIONS.size():
		var action: String = ACTIONS[i]
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var label := Label.new()
		label.text = str(DISPLAY_NAMES.get(action, action))
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var btn := Button.new()
		btn.text = get_action_key_text(action)
		btn.custom_minimum_size = Vector2(130, 30)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		btn.pressed.connect(_on_key_button_pressed.bind(action, btn))
		button_map[action] = btn

		row.add_child(label)
		row.add_child(btn)
		action_list.add_child(row)
		if i < ACTIONS.size() - 1:
			action_list.add_child(HSeparator.new())

func _mouse_button_name(index: int) -> String:
	match index:
		MOUSE_BUTTON_LEFT:
			return "鼠标左键"
		MOUSE_BUTTON_RIGHT:
			return "鼠标右键"
		MOUSE_BUTTON_MIDDLE:
			return "鼠标中键"
		MOUSE_BUTTON_WHEEL_UP:
			return "滚轮上"
		MOUSE_BUTTON_WHEEL_DOWN:
			return "滚轮下"
		_:
			return "鼠标键 %d" % index

func get_action_key_text(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key_event := event as InputEventKey
			var code: int = key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode
			if code != 0:
				return OS.get_keycode_string(code)
		elif event is InputEventMouseButton:
			var mouse_event := event as InputEventMouseButton
			return _mouse_button_name(mouse_event.button_index)
	return "未绑定"

func _on_key_button_pressed(action: String, btn: Button) -> void:
	if waiting_for_action == action:
		waiting_for_action = ""
		btn.text = get_action_key_text(action)
		return
	if waiting_for_action != "":
		var old_btn: Button = button_map.get(waiting_for_action)
		if old_btn != null:
			old_btn.text = get_action_key_text(waiting_for_action)
	waiting_for_action = action
	btn.text = "按下任意键..."

func _input(event: InputEvent) -> void:
	if waiting_for_action == "" or not visible:
		return
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			return
		var action := waiting_for_action
		var btn: Button = button_map.get(action)
		if btn == null:
			return
		var key_event := event as InputEventKey
		var code: int = key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode
		if code == 0:
			return
		InputMap.action_erase_events(action)
		var new_event := InputEventKey.new()
		new_event.physical_keycode = code
		InputMap.action_add_event(action, new_event)
		btn.text = OS.get_keycode_string(code)
		waiting_for_action = ""
		save_bindings()

func save_bindings() -> void:
	var config := ConfigFile.new()
	for action in ACTIONS:
		var codes: Array[int] = []
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				var key_event := event as InputEventKey
				var key_code: int = key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode
				if key_code != 0:
					codes.append(key_code)
			elif event is InputEventMouseButton:
				codes.append(-(event as InputEventMouseButton).button_index)
		config.set_value("bindings", action, codes)
	config.save("user://keybindings.cfg")
	print("✅ 按键配置已保存")

func load_bindings() -> void:
	var config := ConfigFile.new()
	if config.load("user://keybindings.cfg") != OK:
		return
	for action in ACTIONS:
		var codes: Array = config.get_value("bindings", action, [])
		if codes.is_empty():
			continue
		InputMap.action_erase_events(action)
		for code in codes:
			var value := int(code)
			if value > 0:
				var key_event := InputEventKey.new()
				key_event.physical_keycode = value
				InputMap.action_add_event(action, key_event)
			elif value < 0:
				var mouse_event := InputEventMouseButton.new()
				mouse_event.button_index = -value
				InputMap.action_add_event(action, mouse_event)
	print("✅ 按键配置已加载")

func _make_binding_event(spec: Array) -> InputEvent:
	if str(spec[0]) == "mouse":
		var mouse_event := InputEventMouseButton.new()
		mouse_event.button_index = int(spec[1])
		return mouse_event
	var key_event := InputEventKey.new()
	key_event.physical_keycode = int(spec[1])
	return key_event

func _default_bindings() -> Dictionary:
	return {
		"move_forward": ["key", KEY_W],
		"move_backward": ["key", KEY_S],
		"move_left": ["key", KEY_A],
		"move_right": ["key", KEY_D],
		"jump": ["key", KEY_SPACE],
		"sprint": ["key", KEY_SHIFT],
		"crouch": ["key", KEY_CTRL],
		"slide": ["key", KEY_C],
		"attack": ["mouse", MOUSE_BUTTON_LEFT],
		"block": ["mouse", MOUSE_BUTTON_RIGHT],
		"interact": ["key", KEY_F],
		"tab": ["key", KEY_TAB],
		"map": ["key", KEY_M],
		"scan": ["key", KEY_V],
		"flashlight": ["key", KEY_L],
		"skill_1": ["key", KEY_Q],
		"skill_2": ["key", KEY_E],
		"skill_3": ["key", KEY_R],
		"skill_4": ["key", KEY_X],
		"skill_5": ["key", KEY_G],
	}

func _on_reset_pressed() -> void:
	reset_to_default()
	for action in ACTIONS:
		var btn: Button = button_map.get(action)
		if btn != null:
			btn.text = get_action_key_text(action)
	save_bindings()

func reset_to_default() -> void:
	var defaults := _default_bindings()
	for action in ACTIONS:
		InputMap.action_erase_events(action)
		var spec: Array = defaults.get(action, [])
		if not spec.is_empty():
			InputMap.action_add_event(action, _make_binding_event(spec))

func _on_close_pressed() -> void:
	visible = false
	waiting_for_action = ""
	for action in ACTIONS:
		var btn: Button = button_map.get(action)
		if btn != null:
			btn.text = get_action_key_text(action)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func open() -> void:
	load_bindings()
	for action in ACTIONS:
		var btn: Button = button_map.get(action)
		if btn != null:
			btn.text = get_action_key_text(action)
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
