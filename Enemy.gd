extends CharacterBody3D

@export var health: float = 100.0
@export var walk_speed: float = 2.0
@export var run_speed: float = 4.0
@export var detection_range: float = 15.0
@export var attack_range: float = 1.5
@export var attack_damage: float = 10.0
@export var attack_cooldown: float = 1.5

@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")
#@onready var animation_player: AnimationPlayer = $AnimationPlayer

enum State { PATROL, CHASE, ATTACK, DEAD }
var current_state: State = State.PATROL
var patrol_points: Array[Vector3] = []
var current_patrol_index: int = 0
var last_attack_time: float = 0.0

func _ready():
	add_to_group("enemies")
	# 初始化巡逻点（可在编辑器中设置）
	patrol_points = [
		global_position + Vector3(5, 0, 0),
		global_position + Vector3(-5, 0, 0),
		global_position + Vector3(0, 0, 5),
		global_position + Vector3(0, 0, -5)
	]

func _physics_process(delta: float):
	if current_state == State.DEAD:
		return
	if not player:
		return
	var distance_to_player: float = global_position.distance_to(player.global_position)
	
	# 状态切换
	if distance_to_player <= attack_range and current_state != State.ATTACK:
		current_state = State.ATTACK
	elif distance_to_player <= detection_range and current_state != State.CHASE:
		current_state = State.CHASE
	elif distance_to_player > detection_range and current_state != State.PATROL:
		current_state = State.PATROL
	
	# 状态执行
	match current_state:
		State.PATROL:
			patrol(delta)
		State.CHASE:
			chase(delta)
		State.ATTACK:
			attack(delta)

# 巡逻逻辑
func patrol(delta: float):
	var target_point: Vector3 = patrol_points[current_patrol_index]
	var direction: Vector3 = (target_point - global_position).normalized()
	velocity = direction * walk_speed
	move_and_slide()
	
	if global_position.distance_to(target_point) < 0.5:
		current_patrol_index = (current_patrol_index + 1) % patrol_points.size()

# 追击逻辑
func chase(delta: float):
	look_at(player.global_position, Vector3.UP)
	var direction: Vector3 = (player.global_position - global_position).normalized()
	velocity = direction * run_speed
	move_and_slide()

# 攻击逻辑
func attack(delta: float):
	look_at(player.global_position, Vector3.UP)
	velocity = Vector3.ZERO
	
	if Time.get_ticks_msec() - last_attack_time > attack_cooldown * 1000:
		last_attack_time = Time.get_ticks_msec()
		# 玩家受击（需在Player.gd中实现take_damage）
		player.take_damage(attack_damage)

# 受击函数
func take_damage(amount: float):
	health -= amount
	if health <= 0:
		die()
	else:
		current_state = State.CHASE

# 死亡逻辑
func die():
	current_state = State.DEAD
	#animation_player.play("death")
	set_collision_layer_value(0, false)
	queue_free()
