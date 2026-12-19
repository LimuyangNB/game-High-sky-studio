extends CharacterBody3D

signal health_changed(current: float, maximum: float)
signal skills_changed

const SKILL_ACTIONS := [&"skill_1", &"skill_2", &"skill_3", &"skill_4", &"skill_5"]
const MASK_WORLD := 1
const MASK_ENEMY := 4
const MASK_FENCE := 8
const MASK_ANCHOR := 16
const DEFAULT_SKILL_ERXIANG := preload("res://skill_list.tres")
const DEFAULT_SKILL_CHARGE := preload("res://chongfeng.tres")
const DEFAULT_SLOT_BY_ID := {
	"erxiangbo": 0,
	"chongfeng": 1,
	"duanliu": 2,
	"steel_coil": 3,
	"grapple": 4,
}
const STEEL_COIL_SCENE := preload("res://SteelCoil.tscn")
const BILLBOARD_FX := preload("res://BillboardEffect.gd")
const LINE_FX := preload("res://LineEffect.gd")
const SLASH_TEX := preload("res://assets/textures/effects/kenney/slash_02.png")
const MAGIC_TEX := preload("res://assets/textures/effects/kenney/magic_03.png")
const SMOKE_TEX := preload("res://assets/textures/effects/kenney/smoke_05.png")
const SPARK_TEX := preload("res://assets/textures/effects/kenney/spark_04.png")
const FLARE_TEX := preload("res://assets/textures/effects/kenney/flare_01.png")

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
@export var air_jump_force: float = 4.6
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
@export var two_dimensional_duration: float = 3.0
@export_range(0.0, 2.0, 0.05) var two_dimensional_aoe_bonus: float = 0.3
@export var duanliu_range: float = 2.8
@export_range(10.0, 120.0, 1.0) var duanliu_half_angle_degrees: float = 55.0
@export var steel_coil_distance: float = 8.0
@export var grapple_range: float = 18.0
@export var grapple_pull_speed: float = 18.0
@export var grapple_pull_time: float = 0.9
@export_range(0.0, 60.0, 1.0) var grapple_aim_assist_degrees: float = 25.0

# ===== 普攻 / 格挡 =====
@export_group("Combat")
@export var attack_range: float = 2.2
@export var attack_damage: float = 15.0
@export var attack_cooldown: float = 0.45
@export_range(10.0, 120.0, 1.0) var attack_half_angle_degrees: float = 60.0
@export var parry_window: float = 0.25
@export_range(0.0, 1.0, 0.05) var block_damage_reduction: float = 0.7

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
@onready var block_guard: MeshInstance3D = $BlockGuard
@onready var paper_mark: Sprite3D = $PaperMark

@export var ui: CanvasLayer

# ===== 状态变量 =====
var is_sprinting: bool = false
var pitch: float = 0.0
var is_two_dimensional: bool = false
var is_crouching: bool = false
var is_sliding: bool = false
var is_charging: bool = false
var is_grappling: bool = false
var is_blocking: bool = false
var _scan_active: bool = false

var _slide_time_left: float = 0.0
var _slide_direction: Vector3 = Vector3.ZERO
var _charge_time_left: float = 0.0
var _charge_direction: Vector3 = Vector3.ZERO
var _charge_previous_position: Vector3 = Vector3.ZERO
var _charge_hit_enemies: Array[Node] = []
var _charge_trail_timer: float = 0.0
var _grapple_target: Vector3 = Vector3.ZERO
var _grapple_time_left: float = 0.0
var _two_dimensional_left: float = 0.0
var _attack_cooldown_left: float = 0.0
var _air_jumps_left: int = 0
var _block_started_msec: int = 0
var _blown_time_left: float = 0.0
var _blown_velocity: Vector3 = Vector3.ZERO
var _cooldown_remaining: Array[float] = []
var _owned_skills: Array[Skill] = []
var _nearby_interactable: Node = null
var _interact_check_timer: float = 0.0
var _slot_nodes: Array[Node] = []
var _esc_menu: Control = null
var _backpack_panel: Control = null
var _rebind_panel: Control = null
var _map_panel: Control = null
var _mouse_look_ready: bool = false

# ============================================================
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if ui == null:
		ui = get_node_or_null("ui") as CanvasLayer
	_cache_ui()
	flashlight.visible = false
	weapon.visible = false
	block_guard.visible = false
	if collision_shape.shape != null:
		collision_shape.shape = collision_shape.shape.duplicate()
	_prepare_skills()
	_apply_body_shape()
	_update_collision_mask()
	_update_visual()
	pitch = deg_to_rad(initial_pitch_degrees)
	camera_pivot.rotation.x = pitch
	camera_pivot.position.y = standing_pivot_height
	_setup_ui()
	health_changed.emit(current_health, max_health)

func _cache_ui() -> void:
	if ui == null:
		return
	_esc_menu = ui.get_node_or_null("ESC菜单") as Control
	_backpack_panel = ui.get_node_or_null("背包面板") as Control
	_rebind_panel = ui.get_node_or_null("改键面板") as Control
	_map_panel = ui.get_node_or_null("地图面板") as Control

func _prepare_skills() -> void:
	if skill_slots.is_empty():
		skill_slots.resize(5)
		skill_slots[0] = DEFAULT_SKILL_ERXIANG
		skill_slots[1] = DEFAULT_SKILL_CHARGE
	if _owned_skills.is_empty():
		for skill in skill_slots:
			if skill != null and _owned_index(skill.id) < 0:
				_owned_skills.append(skill)
	_cooldown_remaining.resize(skill_slots.size())
	_cooldown_remaining.fill(0.0)

func _owned_index(skill_id: String) -> int:
	for i in _owned_skills.size():
		if _owned_skills[i] != null and _owned_skills[i].id == skill_id:
			return i
	return -1

func _setup_ui() -> void:
	_slot_nodes.clear()
	if ui == null:
		push_warning("Player: ui 未绑定，HUD 不会更新。")
		return
	if ui.has_method("set_health"):
		ui.set_health(current_health, max_health)
	if ui.has_method("set_prompt"):
		ui.set_prompt("")
	var hotbar := ui.get_node_or_null("快捷栏")
	if hotbar != null:
		for child in hotbar.get_children():
			if child.has_method("set_skill") and child.has_method("set_cooldown"):
				var raw_index: Variant = child.get("slot_index")
				if raw_index == null:
					continue
				_slot_nodes.append(child)
				if child.has_signal("skill_dropped"):
					child.connect("skill_dropped", _on_slot_skill_dropped)
	_refresh_hotbar()
	_update_slot_cooldowns()
	if _rebind_panel != null and _rebind_panel.has_method("load_bindings"):
		_rebind_panel.load_bindings()

func _refresh_hotbar() -> void:
	for child in _slot_nodes:
		var raw_index: Variant = child.get("slot_index")
		if raw_index == null:
			continue
		var index := int(raw_index)
		if index >= 0 and index < skill_slots.size():
			child.set_skill(skill_slots[index])

func _on_slot_skill_dropped(slot_index: int, skill: Skill, source_slot: int) -> void:
	equip_skill(slot_index, skill, source_slot)

func equip_skill(target_index: int, skill: Skill, source_slot: int = -1) -> void:
	if target_index < 0 or target_index >= skill_slots.size() or skill == null:
		return
	if source_slot >= 0 and source_slot < skill_slots.size() and source_slot != target_index:
		_swap_skills(target_index, source_slot)
		return
	for i in skill_slots.size():
		if i != target_index and skill_slots[i] != null and skill_slots[i].id == skill.id:
			_swap_skills(target_index, i)
			return
	if _owned_index(skill.id) < 0:
		_owned_skills.append(skill)
		skills_changed.emit()
	skill_slots[target_index] = skill
	_cooldown_remaining[target_index] = 0.0
	_refresh_hotbar()
	_update_slot_cooldowns()

func _swap_skills(a_index: int, b_index: int) -> void:
	var a_skill := skill_slots[a_index]
	skill_slots[a_index] = skill_slots[b_index]
	skill_slots[b_index] = a_skill
	_cooldown_remaining[a_index] = 0.0
	_cooldown_remaining[b_index] = 0.0
	_refresh_hotbar()
	_update_slot_cooldowns()

func get_owned_skills() -> Array[Skill]:
	return _owned_skills

func unlock_skills(new_skills: Array[Skill]) -> Array[Skill]:
	var newly: Array[Skill] = []
	for skill in new_skills:
		if skill == null or _owned_index(skill.id) >= 0:
			continue
		_owned_skills.append(skill)
		newly.append(skill)
		var default_slot := int(DEFAULT_SLOT_BY_ID.get(skill.id, -1))
		var target := -1
		if default_slot >= 0 and default_slot < skill_slots.size() and skill_slots[default_slot] == null:
			target = default_slot
		else:
			for i in skill_slots.size():
				if skill_slots[i] == null:
					target = i
					break
		if target >= 0:
			skill_slots[target] = skill
			_cooldown_remaining[target] = 0.0
	if not newly.is_empty():
		_refresh_hotbar()
		_update_slot_cooldowns()
		skills_changed.emit()
	return newly

func open_backpack() -> void:
	if _backpack_panel != null and not _backpack_panel.visible:
		_toggle_panel("背包面板")

func show_message(text: String, duration: float = 2.5) -> void:
	if ui != null and ui.has_method("show_message"):
		ui.show_message(text, duration)

# ============================================================
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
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
		if _rebind_panel != null and _rebind_panel.visible:
			if event.is_action_pressed("pause"):
				_rebind_panel.visible = false
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if event.is_action_pressed("pause"):
			if _map_panel != null and _map_panel.visible:
				_map_panel.visible = false
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			else:
				_toggle_panel("ESC菜单")
			return
		if event.is_action_pressed("map"):
			if _map_panel != null and _map_panel.visible:
				_map_panel.visible = false
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			elif not _is_gameplay_locked():
				_toggle_panel("地图面板")
			return
		if event.is_action_pressed("tab"):
			_toggle_panel("背包面板")
			return
		if event.is_action_pressed("scan") and not _is_gameplay_locked():
			_toggle_scan()
			return
		if event.is_action_pressed("flashlight") and not _is_gameplay_locked():
			flashlight.visible = not flashlight.visible

func _toggle_panel(panel_name: String) -> void:
	if ui == null:
		return
	var panel := ui.get_node_or_null(panel_name) as Control
	if panel == null:
		return
	var will_open := not panel.visible
	for other_name in ["ESC菜单", "背包面板", "改键面板", "地图面板"]:
		if other_name == panel_name:
			continue
		var other := ui.get_node_or_null(other_name) as Control
		if other != null:
			other.visible = false
	panel.visible = will_open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if will_open else Input.MOUSE_MODE_CAPTURED

func _is_gameplay_locked() -> bool:
	if _esc_menu != null and _esc_menu.visible:
		return true
	if _backpack_panel != null and _backpack_panel.visible:
		return true
	if _rebind_panel != null and _rebind_panel.visible:
		return true
	if _map_panel != null and _map_panel.visible:
		return true
	return false

func _toggle_scan() -> void:
	_scan_active = not _scan_active
	if ui != null and ui.has_method("set_scan_overlay"):
		ui.set_scan_overlay(_scan_active)
	var count := 0
	for group_name in ["enemies", "grapple_anchor"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node == null or not is_instance_valid(node) or not (node is Node3D):
				continue
			var marker := node.get_node_or_null("ScanMarker")
			if marker is Node3D:
				if _scan_active:
					var in_range := (node as Node3D).global_position.distance_to(global_position) <= 25.0
					marker.visible = in_range
					if in_range:
						count += 1
				else:
					marker.visible = false
	if ui != null and ui.has_method("show_message"):
		if _scan_active:
			ui.show_message("赛博义眼：开启 · 标记 %d 个目标" % count, 2.0)
		else:
			ui.show_message("赛博义眼：关闭", 1.2)

# ============================================================
func _physics_process(delta: float) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_mouse_look_ready = false

	_update_cooldowns(delta)
	_attack_cooldown_left = maxf(0.0, _attack_cooldown_left - delta)
	if is_two_dimensional:
		_two_dimensional_left -= delta
		if _two_dimensional_left <= 0.0:
			_end_two_dimensional("timeout")
	_update_interaction(delta)

	var locked := _is_gameplay_locked()
	_update_blocking(locked)
	if not locked:
		_handle_skill_input()
		if Input.is_action_just_pressed("attack"):
			_try_attack()
		if Input.is_action_just_pressed("interact"):
			if is_two_dimensional:
				_end_two_dimensional("interact")
			if _nearby_interactable != null and _nearby_interactable.has_method("interact"):
				_nearby_interactable.interact(self)

	var crouch_held := Input.is_action_pressed("crouch") and not locked
	if not is_charging and not is_grappling:
		if not locked and not is_blocking and Input.is_action_just_pressed("slide") and is_on_floor() and not is_sliding and _horizontal_speed() > move_speed * 0.75:
			_start_slide()
		if is_sliding:
			_slide_time_left -= delta
			if _slide_time_left <= 0.0 or not is_on_floor():
				_end_slide(crouch_held)
		if not is_sliding:
			_set_crouching(crouch_held)

	if is_charging:
		_update_charge(delta)
	elif is_grappling:
		_update_grapple(delta)
	elif _blown_time_left > 0.0:
		_blown_time_left -= delta
		velocity.x = _blown_velocity.x
		velocity.z = _blown_velocity.z
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
	else:
		_update_normal_movement(delta, locked)

	_update_camera_pivot(delta)

func _update_normal_movement(delta: float, locked: bool) -> void:
	var input_dir := Vector2.ZERO
	if not locked:
		input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	is_sprinting = not locked and not is_crouching and not is_sliding and not is_blocking and Input.is_action_pressed("sprint") and direction.length_squared() > 0.0001
	var speed := move_speed
	if is_crouching:
		speed = crouch_speed
	elif is_sprinting:
		speed = sprint_speed
	if is_blocking:
		speed *= 0.5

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

	var jump_pressed := Input.is_action_just_pressed("jump") and not locked and not is_crouching and not is_sliding and not is_blocking
	if is_on_floor():
		if velocity.y <= 0.0:
			velocity.y = 0.0
		_air_jumps_left = 1
		if jump_pressed:
			velocity.y = jump_force
	else:
		velocity.y -= gravity * delta
		if jump_pressed and _air_jumps_left > 0:
			velocity.y = air_jump_force
			_air_jumps_left -= 1
	move_and_slide()

func _update_charge(delta: float) -> void:
	_charge_time_left -= delta
	velocity.x = _charge_direction.x * charge_speed
	velocity.z = _charge_direction.z * charge_speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	_charge_previous_position = global_position
	move_and_slide()
	_apply_charge_damage()

	_charge_trail_timer -= delta
	if _charge_trail_timer <= 0.0:
		_charge_trail_timer = 0.06
		_spawn_sprite_effect(SLASH_TEX, global_position + Vector3.UP * 0.2, Color(0.7, 0.95, 1.0, 0.45), 0.9, 0.16)

	if is_on_wall() or _charge_time_left <= 0.0:
		_end_charge()

func _update_grapple(delta: float) -> void:
	_grapple_time_left -= delta
	var to_target := _grapple_target - global_position
	if to_target.length() <= 0.6 or _grapple_time_left <= 0.0:
		is_grappling = false
		velocity = Vector3.ZERO
		return
	velocity = to_target.normalized() * grapple_pull_speed
	move_and_slide()

func _update_blocking(locked: bool) -> void:
	var want_block := Input.is_action_pressed("block") and not locked and not is_charging and not is_grappling and not is_sliding
	if want_block and not is_blocking:
		is_blocking = true
		_block_started_msec = Time.get_ticks_msec()
	elif not want_block:
		is_blocking = false
	if block_guard != null:
		block_guard.visible = is_blocking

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
	if _is_gameplay_locked():
		return
	if index < 0 or index >= skill_slots.size() or is_charging or is_grappling or is_blocking:
		return
	if _cooldown_remaining[index] > 0.0:
		return
	var skill := skill_slots[index]
	if skill == null:
		show_message("该技能槽为空，打开技能箱获取技能", 1.4)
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

func _try_attack() -> void:
	if _is_gameplay_locked() or is_charging or is_grappling or is_blocking:
		return
	if _attack_cooldown_left > 0.0:
		return
	if is_two_dimensional:
		_end_two_dimensional("attack")
	_attack_cooldown_left = attack_cooldown
	var forward := _forward_horizontal()
	var cos_limit := cos(deg_to_rad(attack_half_angle_degrees))
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == null or not is_instance_valid(enemy) or not (enemy is Node3D):
			continue
		var to_enemy := (enemy as Node3D).global_position - global_position
		to_enemy.y = 0.0
		if to_enemy.length() > attack_range or to_enemy.length_squared() < 0.0001:
			continue
		if forward.dot(to_enemy.normalized()) >= cos_limit:
			if enemy.has_method("take_damage"):
				enemy.take_damage(attack_damage)
	_spawn_sprite_effect(SLASH_TEX, global_position + forward * 1.1 + Vector3.UP * 0.4, Color(0.78, 0.96, 1.0, 0.95), 1.0, 0.18)

func activate_two_dimensional() -> bool:
	if _is_gameplay_locked() or is_two_dimensional:
		return false
	is_two_dimensional = true
	_two_dimensional_left = two_dimensional_duration
	_update_collision_mask()
	_apply_body_shape()
	_update_visual()
	_spawn_sprite_effect(FLARE_TEX, global_position + Vector3.UP * 0.2, Color(0.45, 0.9, 1.0, 0.55), 0.8, 0.3)
	show_message("二向箔·纸片化", 1.5)
	return true

func blow_away(direction: Vector3, force: float) -> void:
	if not is_two_dimensional:
		return
	var blow_dir := Vector3(direction.x, 0.0, direction.z)
	if blow_dir.length_squared() < 0.0001:
		blow_dir = _forward_horizontal()
	blow_dir = blow_dir.normalized()
	_blown_velocity = blow_dir * force
	_blown_time_left = 0.4
	velocity = Vector3(blow_dir.x * force, 2.2, blow_dir.z * force)
	show_message("纸片被钢卷吹飞！", 1.2)

func _end_two_dimensional(reason: String) -> void:
	if not is_two_dimensional:
		return
	is_two_dimensional = false
	_two_dimensional_left = 0.0
	_update_collision_mask()
	_apply_body_shape()
	_update_visual()
	if reason != "timeout":
		_spawn_sprite_effect(FLARE_TEX, global_position + Vector3.UP * 0.2, Color(0.5, 0.9, 1.0, 0.4), 0.6, 0.22)

func start_charge() -> bool:
	if is_charging or is_grappling or _is_gameplay_locked():
		return false
	is_blocking = false
	if block_guard != null:
		block_guard.visible = false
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
	_charge_trail_timer = 0.0
	_charge_hit_enemies.clear()
	_charge_previous_position = global_position
	weapon.visible = true
	_update_collision_mask()
	_spawn_sprite_effect(SLASH_TEX, global_position + _charge_direction * 1.0 + Vector3.UP * 0.3, Color(0.75, 0.95, 1.0, 0.75), 0.9, 0.2)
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
			_spawn_sprite_effect(SPARK_TEX, target, Color(0.75, 0.95, 1.0, 0.8), 0.7, 0.2)

func cast_duanliu() -> bool:
	if _is_gameplay_locked() or is_charging or is_grappling or is_blocking:
		return false
	var forward := _forward_horizontal()
	var cos_limit := cos(deg_to_rad(duanliu_half_angle_degrees))
	for group_name in ["enemies", "mechanisms"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node == null or not is_instance_valid(node) or not (node is Node3D):
				continue
			if not node.has_method("apply_duanliu"):
				continue
			var to_node := (node as Node3D).global_position - global_position
			to_node.y = 0.0
			if to_node.length() > duanliu_range or to_node.length_squared() < 0.0001:
				continue
			if forward.dot(to_node.normalized()) >= cos_limit:
				node.apply_duanliu()
	_spawn_sprite_effect(MAGIC_TEX, global_position + forward * 1.2 + Vector3.UP * 0.3, Color(0.35, 0.95, 1.0, 0.85), 1.2, 0.25)
	return true

func cast_steel_coil() -> bool:
	if _is_gameplay_locked() or is_charging or is_grappling or is_blocking:
		return false
	var forward := _forward_horizontal()
	var origin := global_position + forward * 1.4
	var coil := STEEL_COIL_SCENE.instantiate()
	var parent := get_parent()
	if parent == null:
		coil.free()
		return false
	parent.add_child(coil)
	if coil.has_method("start"):
		coil.start(origin, forward, steel_coil_distance)
	show_message("大运来了！", 1.4)
	return true

func cast_grapple() -> bool:
	if _is_gameplay_locked() or is_charging or is_grappling or is_blocking:
		return false
	var from_point := global_position + Vector3.UP * 0.6
	var look_dir := -camera.global_transform.basis.z
	var target_node := _find_grapple_target(from_point, look_dir)
	if target_node == null:
		show_message("钩索未命中", 1.0)
		return false
	var hit_position := (target_node as Node3D).global_position
	_spawn_line_effect(from_point, hit_position, Color(0.7, 0.95, 1.0, 0.9))
	_spawn_sprite_effect(SPARK_TEX, hit_position, Color(0.65, 0.95, 1.0, 0.85), 0.6, 0.2)
	if target_node.is_in_group("grapple_anchor"):
		_start_grapple(hit_position)
	elif target_node.is_in_group("enemies"):
		if target_node.has_method("on_hooked"):
			target_node.on_hooked(global_position)
	return true

func _find_grapple_target(from_point: Vector3, look_dir: Vector3) -> Node3D:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from_point, from_point + look_dir * grapple_range, MASK_WORLD | MASK_ENEMY | MASK_ANCHOR)
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var collider: Object = hit.get("collider")
		if collider is Node3D and (collider.is_in_group("grapple_anchor") or collider.is_in_group("enemies")):
			return collider as Node3D

	var max_angle := deg_to_rad(grapple_aim_assist_degrees)
	var best_node: Node3D = null
	var best_angle := max_angle
	for group_name in ["grapple_anchor", "enemies"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node == null or not is_instance_valid(node) or not (node is Node3D):
				continue
			var target := (node as Node3D).global_position
			var to_target := target - from_point
			var distance := to_target.length()
			if distance < 0.2 or distance > grapple_range:
				continue
			var angle := look_dir.angle_to(to_target.normalized())
			if angle >= best_angle:
				continue
			var line_query := PhysicsRayQueryParameters3D.create(from_point, target, MASK_WORLD)
			line_query.exclude = [get_rid()]
			if not space.intersect_ray(line_query).is_empty():
				continue
			best_angle = angle
			best_node = node as Node3D
	return best_node

func _start_grapple(target_position: Vector3) -> void:
	is_blocking = false
	if block_guard != null:
		block_guard.visible = false
	if is_sliding:
		_end_slide(false)
	_set_crouching(false)
	is_grappling = true
	_grapple_target = target_position
	_grapple_time_left = grapple_pull_time
	velocity = Vector3.ZERO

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

func _forward_horizontal() -> Vector3:
	var forward := -global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return Vector3.FORWARD
	return forward.normalized()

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
	if paper_mark != null:
		paper_mark.visible = is_two_dimensional

# ============================================================
func _spawn_sprite_effect(texture: Texture2D, world_position: Vector3, color: Color, from_size: float, life: float, to_size: float = -1.0) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var fx := Sprite3D.new()
	fx.set_script(BILLBOARD_FX)
	parent.add_child(fx)
	fx.global_position = world_position
	var end_size := to_size if to_size > 0.0 else from_size * 1.5
	fx.call("setup", texture, color, from_size, end_size, life)

func _spawn_line_effect(from_point: Vector3, to_point: Vector3, color: Color) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var fx := MeshInstance3D.new()
	fx.set_script(LINE_FX)
	parent.add_child(fx)
	fx.call("setup", from_point, to_point, color, 0.025, 0.22)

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
func take_aoe_damage(amount: float) -> void:
	take_damage(amount, "aoe")

func take_damage(amount: float, damage_type: String = "normal") -> void:
	if amount <= 0.0:
		return
	if damage_type == "normal" and is_blocking:
		var elapsed := Time.get_ticks_msec() - _block_started_msec
		if elapsed <= int(parry_window * 1000.0):
			_trigger_parry()
			return
		amount *= (1.0 - block_damage_reduction)
	if is_two_dimensional:
		if damage_type == "aoe":
			amount *= (1.0 + two_dimensional_aoe_bonus)
		_end_two_dimensional("hit")
	current_health = maxf(0.0, current_health - amount)
	health_changed.emit(current_health, max_health)
	if ui != null and ui.has_method("set_health"):
		ui.set_health(current_health, max_health)
	print("玩家剩余血量: ", current_health)
	if current_health <= 0.0:
		die()

func _trigger_parry() -> void:
	var forward := _forward_horizontal()
	_spawn_sprite_effect(SPARK_TEX, global_position + forward * 0.8 + Vector3.UP * 0.2, Color(0.7, 0.95, 1.0, 0.9), 0.7, 0.2)
	show_message("招架！", 1.0)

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

# 兼容旧接口
func set_slot_skill(index: int, skill: Skill) -> void:
	equip_skill(index, skill)
