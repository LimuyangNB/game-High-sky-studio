extends CharacterBody3D

@export var health: float = 100.0
@export var walk_speed: float = 2.0
@export var run_speed: float = 4.0
@export var detection_range: float = 15.0
@export var attack_range: float = 1.5
@export var attack_damage: float = 10.0
@export var attack_cooldown: float = 1.5
@export var gravity: float = 20.0
@export var special_range: float = 6.0
@export var special_windup: float = 0.85
@export var special_cooldown: float = 6.0
@export var special_damage: float = 18.0
@export var duanliu_mark_duration: float = 2.5

const BILLBOARD_FX := preload("res://BillboardEffect.gd")
const SPECIAL_TEX := preload("res://assets/textures/effects/kenney/magic_02.png")

@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player") as CharacterBody3D
@onready var state_label: Label3D = get_node_or_null("StateLabel") as Label3D

enum State { PATROL, CHASE, ATTACK, DEAD }
var current_state: State = State.PATROL
var patrol_points: Array[Vector3] = []
var current_patrol_index: int = 0
var last_attack_time: float = 0.0

var _skill_cooldown_left: float = 0.0
var _skill_windup_left: float = 0.0
var _duanliu_mark_left: float = 0.0
var _knockback_time: float = 0.0
var _knockback_dir: Vector3 = Vector3.ZERO
var _knockback_force: float = 12.0
var _pull_time: float = 0.0
var _pull_target: Vector3 = Vector3.ZERO

func _ready() -> void:
	add_to_group("enemies")
	# 敌人：第 3 层；与 world / player / fence 碰撞
	collision_layer = 4
	collision_mask = 1 | 2 | 8
	patrol_points = [
		global_position + Vector3(3, 0, 0),
		global_position + Vector3(-3, 0, 0),
		global_position + Vector3(0, 0, 3),
		global_position + Vector3(0, 0, -3)
	]

func _physics_process(delta: float) -> void:
	if current_state == State.DEAD:
		return
	_tick_timers(delta)

	if _knockback_time > 0.0:
		_knockback_time -= delta
		velocity.x = _knockback_dir.x * _knockback_force
		velocity.z = _knockback_dir.z * _knockback_force
		_move_with_gravity(delta)
		_update_state_label()
		return

	if _pull_time > 0.0:
		_pull_time -= delta
		var pull_direction := _pull_target - global_position
		pull_direction.y = 0.0
		if pull_direction.length() > 1.0:
			pull_direction = pull_direction.normalized()
			velocity.x = pull_direction.x * 11.0
			velocity.z = pull_direction.z * 11.0
		else:
			velocity.x = 0.0
			velocity.z = 0.0
		_move_with_gravity(delta)
		_update_state_label()
		return

	if _skill_windup_left > 0.0:
		_skill_windup_left -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		_move_with_gravity(delta)
		if _skill_windup_left <= 0.0:
			_finish_special_skill()
		_update_state_label()
		return

	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as CharacterBody3D
		if player == null:
			_move_with_gravity(delta)
			return

	var distance_to_player := global_position.distance_to(player.global_position)
	if distance_to_player <= attack_range:
		current_state = State.ATTACK
	elif distance_to_player <= detection_range and current_state != State.CHASE:
		current_state = State.CHASE
	elif distance_to_player > detection_range:
		current_state = State.PATROL

	if _skill_cooldown_left <= 0.0 and distance_to_player > attack_range and distance_to_player <= special_range:
		_try_start_special_skill()
		if _skill_windup_left > 0.0:
			velocity.x = 0.0
			velocity.z = 0.0
			_move_with_gravity(delta)
			_update_state_label()
			return

	var move_dir := Vector3.ZERO
	var speed := 0.0
	match current_state:
		State.PATROL:
			if not patrol_points.is_empty():
				var target_point := patrol_points[current_patrol_index]
				var to_target := target_point - global_position
				to_target.y = 0.0
				if to_target.length() < 0.5:
					current_patrol_index = (current_patrol_index + 1) % patrol_points.size()
				elif to_target.length_squared() > 0.001:
					move_dir = to_target.normalized()
					speed = walk_speed
		State.CHASE:
			_face_player()
			var to_player := player.global_position - global_position
			to_player.y = 0.0
			if to_player.length_squared() > 0.001:
				move_dir = to_player.normalized()
				speed = run_speed
		State.ATTACK:
			_face_player()
			if Time.get_ticks_msec() - last_attack_time > attack_cooldown * 1000.0:
				last_attack_time = Time.get_ticks_msec()
				if player.has_method("take_damage"):
					player.take_damage(attack_damage)

	velocity.x = move_dir.x * speed
	velocity.z = move_dir.z * speed
	_move_with_gravity(delta)
	_update_state_label()

func _tick_timers(delta: float) -> void:
	_skill_cooldown_left = maxf(0.0, _skill_cooldown_left - delta)
	_duanliu_mark_left = maxf(0.0, _duanliu_mark_left - delta)

func _move_with_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()

func _face_player() -> void:
	if not is_instance_valid(player):
		return
	var look_dir := player.global_position - global_position
	look_dir.y = 0.0
	if look_dir.length_squared() > 0.01:
		look_at(global_position + look_dir, Vector3.UP)

func _try_start_special_skill() -> void:
	if _skill_windup_left > 0.0:
		return
	if _duanliu_mark_left > 0.0:
		_interrupt_special_skill()
		return
	_skill_windup_left = special_windup
	_update_state_label()

func _finish_special_skill() -> void:
	_skill_windup_left = 0.0
	_skill_cooldown_left = special_cooldown
	if is_instance_valid(player):
		var distance_to_player := global_position.distance_to(player.global_position)
		if distance_to_player <= special_range + 1.5:
			if player.has_method("take_aoe_damage"):
				player.take_aoe_damage(special_damage)
			elif player.has_method("take_damage"):
				player.take_damage(special_damage)
	_spawn_special_effect()
	_update_state_label()

func _interrupt_special_skill() -> void:
	_skill_windup_left = 0.0
	_duanliu_mark_left = 0.0
	_skill_cooldown_left = special_cooldown + 1.0
	_update_state_label()
	print("断流触发：敌人技能被打断")

func _spawn_special_effect() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var fx := Sprite3D.new()
	fx.set_script(BILLBOARD_FX)
	parent.add_child(fx)
	fx.global_position = global_position + Vector3.UP * 0.2
	fx.call("setup", SPECIAL_TEX, Color(1.0, 0.55, 0.2, 0.7), 1.4, 2.6, 0.35)

func _update_state_label() -> void:
	if state_label == null:
		return
	if _skill_windup_left > 0.0:
		state_label.text = "蓄力"
		state_label.modulate = Color(1.0, 0.55, 0.2, 1.0)
		state_label.visible = true
	elif _duanliu_mark_left > 0.0:
		state_label.text = "断流 %.1fs" % _duanliu_mark_left
		state_label.modulate = Color(0.4, 0.9, 1.0, 1.0)
		state_label.visible = true
	else:
		state_label.visible = false

func take_damage(amount: float) -> void:
	if current_state == State.DEAD or amount <= 0.0:
		return
	health -= amount
	print("敌人剩余血量: ", health)
	if health <= 0.0:
		die()
	else:
		current_state = State.CHASE

func apply_duanliu() -> void:
	if current_state == State.DEAD:
		return
	if _skill_windup_left > 0.0:
		_interrupt_special_skill()
	else:
		_duanliu_mark_left = maxf(_duanliu_mark_left, duanliu_mark_duration)
	_update_state_label()

func apply_knockback(direction: Vector3, force: float) -> void:
	if current_state == State.DEAD:
		return
	_knockback_dir = Vector3(direction.x, 0.0, direction.z)
	if _knockback_dir.length_squared() < 0.0001:
		_knockback_dir = Vector3.BACK
	_knockback_dir = _knockback_dir.normalized()
	_knockback_force = force
	_knockback_time = 0.25

func on_hooked(player_position: Vector3) -> void:
	if current_state == State.DEAD:
		return
	if _skill_windup_left > 0.0:
		_interrupt_special_skill()
	_pull_target = player_position
	_pull_time = 0.25

func is_winding_up_skill() -> bool:
	return _skill_windup_left > 0.0

func die() -> void:
	current_state = State.DEAD
	collision_layer = 0
	collision_mask = 0
	queue_free()
