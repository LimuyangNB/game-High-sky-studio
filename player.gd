extends CharacterBody3D

# ===== 血量 =====
var max_health: float = 100.0
var current_health: float = max_health

var selected_slot: int = 0  # 0~4
var skill_slots: Array = [null, null, null, null, null]

# ===== 移动参数 =====
@export var move_speed: float = 2.75
@export var sprint_speed: float = 8.0
@export var jump_force: float = 4.5
@export var gravity: float = 19.6
@export var mouse_sensitivity: float = 0.002

# ===== 视角限制 =====
@export var min_pitch: float = -55.0
@export var max_pitch: float = 55.0

# ===== 节点引用（场景内） =====
@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var flashlight: SpotLight3D = $Flashlight


@export var ui: CanvasLayer

# ===== 状态变量 =====
var is_sprinting: bool = false
var pitch: float = 0.0

# ============================================================
func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	flashlight.visible = false
	
	# 加载按键配置（由 UI 负责）
	if ui:
		var rebind = ui.get_node("改键面板")
		if rebind and rebind.has_method("load_bindings"):
			rebind.load_bindings()
	
	# 验证 UI 是否拖进去了
	if ui == null:
		print("⚠️ 警告：UI 节点没有拖拽到检查器的 'ui' 属性中！")
	else:
		print("✅ UI 已成功引用")

	# 监听快捷栏槽位的技能更新
	var slots = ui.get_node("快捷栏").get_children()
	for i in range(slots.size()):
		if slots[i] is Panel and slots[i].has_method("set_skill"):
			slots[i].set_skill(skill_slots[i])

# ============================================================
func _input(event: InputEvent):
	# ----- 鼠标视角 -----
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		pitch -= event.relative.y * mouse_sensitivity
		pitch = clamp(pitch, deg_to_rad(min_pitch), deg_to_rad(max_pitch))
		camera_pivot.rotation.x = pitch
	
	# ----- 手电筒开关 -----
	if Input.is_action_just_pressed("flashlight"):
		flashlight.visible = not flashlight.visible
	
	# ----- 暂停/释放鼠标（P键）-----
	if Input.is_action_just_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
	
	# ----- Esc 键开关菜单（带判空保护）-----
	if event is InputEventKey and event.is_pressed() and event.keycode == KEY_ESCAPE:
		if ui == null:
			print("❌ 错误：ui 是 null，请把 UI 节点拖到检查器中！")
			return
		
		var menu = ui.get_node("ESC菜单")
		if menu == null:
			print("❌ 错误：找不到 'ESC菜单' 节点，请检查名称是否一致！")
			return
		
		menu.visible = not menu.visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu.visible else Input.MOUSE_MODE_CAPTURED
	
	if event is InputEventKey and event.is_pressed() and event.keycode == KEY_Q:
		var skill = skill_slots[selected_slot]
		if skill != null:
			skill.execute(self)
		else:
			print("当前选中槽位没有技能")
			
		# ----- Tab 键切换背包 -----
	if event is InputEventKey and event.is_pressed() and event.keycode == KEY_TAB:
		if ui == null:
			return
		var backpack = ui.get_node("背包面板")
		if backpack == null:
			print("⚠️ 找不到背包面板节点")
			return
		backpack.visible = not backpack.visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if backpack.visible else Input.MOUSE_MODE_CAPTURED
# ============================================================
func _physics_process(delta: float):
	# ----- 移动输入 -----
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	# ----- 冲刺 -----
	is_sprinting = Input.is_action_pressed("sprint") and direction.length() > 0
	var speed: float = sprint_speed if is_sprinting else move_speed
	
	# ----- 应用移动 -----
	if direction.length() > 0:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
	
	# ----- 跳跃 -----
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_force
	
	# ----- 重力 -----
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	move_and_slide()

# ============================================================
func take_damage(amount: float):
	current_health -= amount
	print("玩家剩余血量: ", current_health)
	if current_health <= 0:
		die()

# ============================================================
func die():
	print("玩家死亡！")
	get_tree().reload_current_scene()
	
# 新增：供槽位调用的方法
func set_slot_skill(index: int, skill: Skill):
	if index >= 0 and index < skill_slots.size():
		skill_slots[index] = skill
		print("槽位 ", index + 1, " 设置了技能: ", skill.name if skill else "空")
