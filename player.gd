extends CharacterBody3D

signal health_changed(current: float, maximum: float)

const SKILL_ACTIONS := [&"skill_1", &"skill_2", &"skill_3"]
const MASK_WORLD := 1
const MASK_ENEMY := 4
const MASK_FENCE := 8
const DEFAULT_SKILL_ERXIANG := preload("res://skill_list.tres")
const DEFAULT_SKILL_CHARGE := preload("res://chongfeng.tres")

# ===== 血量 =====
@export_group("Health")
@export var max_health: float = 100.0
@export var current_health: float = 100.0

# ===== 移动参数 =====
@export_group("Movement")
@export var move_speed: float = 3.0
@export var sprint_speed: float = 5.5
@export var crouch_speed: float = 1.6
@export var slide_speed: float = 8.0
@export var slide_duration: float = 0.6
@export var jump_force: float = 5.0
@export var gravity: float = 20.0
@export var acceleration: float = 18.0
@export var deceleration: float = 22.0
@export var mouse_sensitivity: float = 0.002

# ===== 第三人称相机 =====
@export_group("Camera")
@export var initial_pitch_degrees: float = -18.0
@export var min_pitch_degrees: float = -65.0
@export var max_pitch_degrees: float = 20.0
@export var standing_pivot_height: float = 0.7
@export var crouch_pivot_height: float = 0.35

# ===== 技能 =====
@export_group("Skills")
@export var skill_slots: Array[Skill] = []
@export var charge_speed: float = 26.0
@export var charge_duration: float = 0.25
@export var charge_base_damage: float = 20.0
@export_range(0.0, 2.0, 0.05) var charge_damage_bonus: float = 0.2
@export var charge_hit_radius: float = 1.0

# ===== 交互 =====
@export_group("Interaction")
@export var interact_range: float = 2.5
@export var interact_interval: float = 0.1

# ===== 节点引用 =====
@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera_arm: SpringArm3D = $CameraPivot/CameraArm
@onready var camera: Camera3D = $CameraPivot/CameraArm/Camera3D
@onready var flashlight: SpotLight3D = $Flashlight
@onready var visual_root: Node3D = $VisualRoot
@onready var weapon: Node3D = $Weapon
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

@export var ui: CanvasLayer

# ===== 状态变量 =====
var is_sprinting: bool = false
var pitch: float = 0.0
var is_two_dimensional: bool = false
var is_crouching: bool = false
var is_sliding: bool = false
var is_charging: bool = false

var _slide_time_left: float = 0.0
var _slide_direction: Vector3 = Vector3.ZERO
var _charge_time_left: float = 0.0
var _charge_direction: Vector3 = Vector3.ZERO
var _charge_previous_position: Vector3 = Vector3.ZERO
var _charge_hit_enemies: Array[Node] = []
var _cooldown_remaining: Array[float] = []
var _nearby_interactable: Node = null
var _interact_check_timer: float = 0.0
var _slot_nodes: Array[Node] = []
var _esc_menu: Control = null
var _backpack_panel: Control = null
var _rebind_panel: Control = null
var _mouse_look_ready: bool = false

# ============================================================
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if ui == null:
		ui = get_node_or_null("ui") as CanvasLayer
	flashlight.visible = false
	weapon.visible = false
	if collision_shape.shape != null:
		collision_shape.shape = collision_shape.shape.duplicate()
	if ui != null:
		_esc_menu = ui.get_node_or_null("ESC菜单") as Control
		_backpack_panel = ui.get_node_or_null("背包面板") as Control
		_rebind_panel = ui.get_node_or_null("改键面板") as Control

	_prepare_skills()
	_apply_body_shape()
	_update_collision_mask()
	_update_visual()
	pitch = deg_to_rad(initial_pitch_degrees)
	camera_pivot.rotation.x = pitch
	camera_pivot.position.y = standing_pivot_height
	_setup_ui()
	health_changed.emit(current_health, max_health)

# ============================================================
func _prepare_skills() -> void:
	if skill_slots.is_empty():
		skill_slots.append(DEFAULT_SKILL_ERXIANG)
		skill_slots.append(DEFAULT_SKILL_CHARGE)
		skill_slots.append(null)
	_cooldown_remaining.resize(skill_slots.size())
	_cooldown_remaining.fill(0.0)

func _setup_ui() -> void:
	_slot_nodes.clear()
	if ui == null:
		push_warning("Player: ui 未绑定，HUD 不会更新。")
		return
	if ui.has_method("set_health"):
		ui.set_health(current_health, max_health)
	if ui.has_method("set_mode_text"):
		ui.set_mode_text(_mode_text())
	if ui.has_method("set_prompt"):
		ui.set_prompt("")
	var hotbar := ui.get_node_or_null("快捷栏")
	if hotbar != null:
		for child in hotbar.get_children():
			if child.has_method("set_skill") and child.has_method("set_cooldown"):
				_slot_nodes.append(child)
				var raw_index: Variant = child.get("slot_index")
				if raw_index == null:
					continue
				var index := int(raw_index)
				if index >= 0 and index < skill_slots.size():
					child.set_skill(skill_slots[index])
	_update_slot_cooldowns()
	if _rebind_panel != null and _rebind_panel.has_method("load_bindings"):
		_rebind_panel.load_bindings()

func _mode_text() -> String:
	return "形态：2D（可穿过栅栏）" if is_two_dimensional else "形态：3D"

# ============================================================
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			# 刚捕获鼠标时可能产生一次剧烈的相对位移，忽略第一次事件。
			if not _mouse_look_ready:
				_mouse_look_ready = true
				return
			if not _is_gameplay_locked():
				rotate_y(-event.relative.x * mouse_sensitivity)
				pitch -= event.relative.y * mouse_sensitivity
				pitch = clampf(pitch, deg_to_rad(min_pitch_degrees), deg_to_rad(max_pitch_degrees))
				camera_pivot.rotation.x = pitch
		else:
			_mouse_look_ready = false

	if event is InputEventKey and event.pressed:
		if event.is_action_pressed("pause"):
			if _rebind_panel != null and _rebind_panel.visible:
				_rebind_panel.visible = false
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			else:
				_toggle_menu("ESC菜单")
		elif event.is_action_pressed("tab"):
			if not (_rebind_panel != null and _rebind_panel.visible):
				_toggle_menu("背包面板")

	if not _is_gameplay_locked() and event.is_action_pressed("flashlight"):
		flashlight.visible = not flashlight.visible

func _toggle_menu(menu_name: String) -> void:
	if ui == null:
		return
	var menu := ui.get_node_or_null(menu_name) as Control
	if menu == null:
		return
	var other_name := "背包面板" if menu_name == "ESC菜单" else "ESC菜单"
	var other := ui.get_node_or_null(other_name) as Control
	if other != null:
		other.visible = false
	menu.visible = not menu.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu.visible else Input.MOUSE_MODE_CAPTURED

func _is_gameplay_locked() -> bool:
	if _esc_menu != null and _esc_menu.visible:
		return true
	if _backpack_panel != null and _backpack_panel.visible:
		return true
	if _rebind_panel != null and _rebind_panel.visible:
		return true
	return false

# ============================================================
func _physics_process(delta: float) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_mouse_look_ready = false
	_update_cooldowns(delta)
	_update_interaction(delta)

	var locked := _is_gameplay_locked()
	if not locked:
		_handle_skill_input()
		if Input.is_action_just_pressed("interact") and _nearby_interactable != null:
			if _nearby_interactable.has_method("interact"):
				_nearby_interactable.interact(self)

	var crouch_held := Input.is_action_pressed("crouch") and not locked
	if not is_charging:
		if not locked and Input.is_action_just_pressed("crouch") and is_on_floor() and not is_sliding and _horizontal_speed() > sprint_speed * 0.6:
			_start_slide()
		if is_sliding:
			_slide_time_left -= delta
			if _slide_time_left <= 0.0 or not is_on_floor() or not crouch_held:
				_end_slide(crouch_held)
		if not is_sliding:
			_set_crouching(crouch_held)

	if is_charging:
		_charge_time_left -= delta
		velocity.x = _charge_direction.x * charge_speed
		velocity.z = _charge_direction.z * charge_speed
		if not is_on_floor():
			velocity.y -= gravity * delta
		_charge_previous_position = global_position
		move_and_slide()
		_apply_charge_damage()
		if _charge_time_left <= 0.0:
			_end_charge()
	else:
		var input_dir := Vector2.ZERO
		if not locked:
			input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
		var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
		is_sprinting = not locked and not is_crouching and not is_sliding and Input.is_action_pressed("sprint") and direction.length_squared() > 0.0001
		var speed := move_speed
		if is_crouching:
			speed = crouch_speed
		elif is_sprinting:
			speed = sprint_speed

		if is_sliding:
			var slide_t := 1.0 - clampf(_slide_time_left / slide_duration, 0.0, 1.0)
			var slide_current := lerpf(slide_speed, crouch_speed, slide_t)
			velocity.x = _slide_direction.x * slide_current
			velocity.z = _slide_direction.z * slide_current
		else:
			var target_velocity := direction * speed
			var rate := acceleration if direction.length_squared() > 0.0001 else deceleration
			velocity.x = move_toward(velocity.x, target_velocity.x, rate * delta)
			velocity.z = move_toward(velocity.z, target_velocity.z, rate * delta)

		if not is_on_floor():
			velocity.y -= gravity * delta
		elif Input.is_action_just_pressed("jump") and not locked and not is_crouching and not is_sliding:
			velocity.y = jump_force
		move_and_slide()

	_update_camera_pivot(delta)

func _update_camera_pivot(delta: float) -> void:
	var target_height := crouch_pivot_height if (is_crouching or is_sliding) else standing_pivot_height
	camera_pivot.position.y = lerpf(camera_pivot.position.y, target_height, minf(1.0, 12.0 * delta))
	camera_pivot.rotation.x = pitch

# ============================================================
func _handle_skill_input() -> void:
	for i in SKILL_ACTIONS.size():
		if Input.is_action_just_pressed(SKILL_ACTIONS[i]):
			_try_use_skill(i)

func _try_use_skill(index: int) -> void:
	if index < 0 or index >= skill_slots.size() or is_charging:
		return
	if _cooldown_remaining[index] > 0.0:
		return
	var skill: Skill = skill_slots[index]
	if skill == null:
		return
	if skill.execute(self):
		_cooldown_remaining[index] = skill.cooldown
		_update_slot_cooldowns()

func _update_cooldowns(delta: float) -> void:
	for i in _cooldown_remaining.size():
		if _cooldown_remaining[i] > 0.0:
			_cooldown_remaining[i] = maxf(0.0, _cooldown_remaining[i] - delta)
	_update_slot_cooldowns()

func _update_slot_cooldowns() -> void:
	for child in _slot_nodes:
		if not child.has_method("set_cooldown"):
			continue
		var raw_index: Variant = child.get("slot_index")
		if raw_index == null:
			continue
		var index := int(raw_index)
		if index < 0 or index >= _cooldown_remaining.size():
			continue
		var total := 0.0
		if index < skill_slots.size() and skill_slots[index] != null:
			total = skill_slots[index].cooldown
		child.set_cooldown(_cooldown_remaining[index], total)

func toggle_two_dimensional() -> bool:
	if _is_gameplay_locked():
		return false
	is_two_dimensional = not is_two_dimensional
	_update_collision_mask()
	_apply_body_shape()
	_update_visual()
	if ui != null and ui.has_method("set_mode_text"):
		ui.set_mode_text(_mode_text())
	return true

func start_charge() -> bool:
	if is_charging or _is_gameplay_locked():
		return false
	is_sliding = false
	_slide_time_left = 0.0
	_set_crouching(false)
	_charge_direction = -global_transform.basis.z
	_charge_direction.y = 0.0
	if _charge_direction.length_squared() < 0.0001:
		_charge_direction = Vector3.FORWARD
	_charge_direction = _charge_direction.normalized()
	is_charging = true
	_charge_time_left = charge_duration
	_charge_hit_enemies.clear()
	_charge_previous_position = global_position
	weapon.visible = true
	_update_collision_mask()
	return true

func _end_charge() -> void:
	is_charging = false
	weapon.visible = false
	velocity.x = 0.0
	velocity.z = 0.0
	_update_collision_mask()

func _apply_charge_damage() -> void:
	var damage := charge_base_damage * (1.0 + charge_damage_bonus)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == null or not is_instance_valid(enemy) or not (enemy is Node3D):
			continue
		if enemy in _charge_hit_enemies:
			continue
		if not enemy.has_method("take_damage"):
			continue
		var target: Vector3 = (enemy as Node3D).global_position
		var closest := Geometry3D.get_closest_point_to_segment(target, _charge_previous_position, global_position)
		if closest.distance_to(target) <= charge_hit_radius:
			enemy.take_damage(damage)
			_charge_hit_enemies.append(enemy)

# ============================================================
func _start_slide() -> void:
	var slide_dir := Vector3(velocity.x, 0.0, velocity.z)
	if slide_dir.length_squared() < 0.04:
		slide_dir = -global_transform.basis.z
	slide_dir.y = 0.0
	if slide_dir.length_squared() < 0.0001:
		return
	_slide_direction = slide_dir.normalized()
	_slide_time_left = slide_duration
	is_sliding = true
	_set_crouching(true)

func _end_slide(crouch_held: bool) -> void:
	is_sliding = false
	_slide_time_left = 0.0
	_set_crouching(crouch_held)

func _set_crouching(want_crouch: bool) -> void:
	if is_crouching == want_crouch:
		return
	is_crouching = want_crouch
	_apply_body_shape()
	_update_visual()

func _horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()

# ============================================================
func _apply_body_shape() -> void:
	var box := collision_shape.shape as BoxShape3D
	if box == null:
		return
	var height := 0.9 if (is_crouching or is_sliding) else 1.8
	var width := 0.08 if is_two_dimensional else 0.5
	box.size = Vector3(width, height, width)
	collision_shape.position = Vector3(0.0, (height - 1.8) * 0.5, 0.0)

func _update_collision_mask() -> void:
	var mask := MASK_WORLD
	if not is_charging:
		mask |= MASK_ENEMY
	if not is_two_dimensional:
		mask |= MASK_FENCE
	collision_mask = mask

func _update_visual() -> void:
	var flat_x := 0.35 if is_two_dimensional else 1.0
	var flat_z := 0.08 if is_two_dimensional else 1.0
	var crouched := is_crouching or is_sliding
	var height_scale := 0.5 if crouched else 1.0
	visual_root.scale = Vector3(flat_x, height_scale, flat_z)
	visual_root.position.y = -0.445 if crouched else 0.0

# ============================================================
func _update_interaction(delta: float) -> void:
	_interact_check_timer -= delta
	if _interact_check_timer > 0.0:
		return
	_interact_check_timer = interact_interval
	var best: Node = null
	var best_distance := interact_range
	for node in get_tree().get_nodes_in_group("interactable"):
		if node == null or not is_instance_valid(node) or not (node is Node3D):
			continue
		if not node.has_method("interact"):
			continue
		var distance := global_position.distance_to((node as Node3D).global_position)
		if distance <= best_distance:
			best_distance = distance
			best = node
	_nearby_interactable = best
	if ui != null and ui.has_method("set_prompt"):
		var prompt := ""
		if best != null:
			prompt = "按 F 交互"
			if best.has_method("get_prompt"):
				prompt = str(best.get_prompt(self))
		ui.set_prompt(prompt)

# ============================================================
func take_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	current_health = maxf(0.0, current_health - amount)
	health_changed.emit(current_health, max_health)
	if ui != null and ui.has_method("set_health"):
		ui.set_health(current_health, max_health)
	print("玩家剩余血量: ", current_health)
	if current_health <= 0.0:
		die()

func heal(amount: float) -> void:
	if amount <= 0.0:
		return
	current_health = minf(max_health, current_health + amount)
	health_changed.emit(current_health, max_health)
	if ui != null and ui.has_method("set_health"):
		ui.set_health(current_health, max_health)

func die() -> void:
	print("玩家死亡！")
	get_tree().call_deferred("reload_current_scene")

# 兼容旧调用：技能槽仍可由外部设置
func set_slot_skill(index: int, skill: Skill) -> void:
	if index >= 0 and index < skill_slots.size():
		skill_slots[index] = skill
		_cooldown_remaining[index] = 0.0
		_update_slot_cooldowns()
		var hotbar := ui.get_node_or_null("快捷栏") if ui != null else null
		if hotbar != null:
			for child in hotbar.get_children():
				if child.has_method("set_skill") and child.get("slot_index") != null and int(child.get("slot_index")) == index:
					child.set_skill(skill)
