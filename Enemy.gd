extends CharacterBody3D

@export var health: float = 100.0
@export var walk_speed: float = 2.0
@export var run_speed: float = 4.0
@export var detection_range: float = 15.0
@export var attack_range: float = 1.5
@export var attack_damage: float = 10.0
@export var attack_cooldown: float = 1.5
@export var gravity: float = 20.0

@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player") as CharacterBody3D

enum State { PATROL, CHASE, ATTACK, DEAD }
var current_state: State = State.PATROL
var patrol_points: Array[Vector3] = []
var current_patrol_index: int = 0
var last_attack_time: float = 0.0

func _ready() -> void:
	add_to_group("enemies")
	# 敌人在第 3 层，与 world / player / fence 碰撞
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
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as CharacterBody3D
		if player == null:
			return

	var distance_to_player := global_position.distance_to(player.global_position)
	if distance_to_player <= attack_range:
		current_state = State.ATTACK
	elif distance_to_player <= detection_range and current_state != State.CHASE:
		current_state = State.CHASE
	elif distance_to_player > detection_range:
		current_state = State.PATROL

	var move_dir := Vector3.ZERO
	var speed := 0.0

	match current_state:
		State.PATROL:
			if patrol_points.is_empty():
				return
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

func take_damage(amount: float) -> void:
	if current_state == State.DEAD or amount <= 0.0:
		return
	health -= amount
	print("敌人剩余血量: ", health)
	if health <= 0.0:
		die()
	else:
		current_state = State.CHASE

func die() -> void:
	current_state = State.DEAD
	collision_layer = 0
	collision_mask = 0
	queue_free()
