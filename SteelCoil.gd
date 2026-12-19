extends Node3D

## 钢卷·大运压境
## 沿地面滚动 8 米，路径上造成伤害和击退，破坏简易掩体；
## 首次撞墙反弹并缩短回滚距离，再次撞墙或距离耗尽后消失。

@export var speed: float = 8.0
@export var coil_radius: float = 0.55
@export var coil_damage: float = 18.0
@export var knockback_force: float = 12.0
@export var bounce_return_distance: float = 2.0

const BILLBOARD_FX := preload("res://BillboardEffect.gd")
const SMOKE_TEX := preload("res://assets/textures/effects/kenney/smoke_05.png")
const DIRT_TEX := preload("res://assets/textures/effects/kenney/dirt_01.png")

@onready var spin: Node3D = $Spin

var _direction: Vector3 = Vector3.FORWARD
var _distance_left: float = 8.0
var _bounced: bool = false
var _started: bool = false
var _hit_enemies: Array[Node] = []
var _dust_timer: float = 0.0
var _previous_position: Vector3 = Vector3.ZERO

func start(origin: Vector3, direction: Vector3, distance: float = 8.0) -> void:
	global_position = origin
	_direction = Vector3(direction.x, 0.0, direction.z)
	if _direction.length_squared() < 0.0001:
		_direction = Vector3.FORWARD
	_direction = _direction.normalized()
	_distance_left = distance
	_bounced = false
	_started = true
	_hit_enemies.clear()
	look_at(global_position + _direction, Vector3.UP)
	_snap_to_ground()
	_previous_position = global_position
	_spawn_dust(false)

func _physics_process(delta: float) -> void:
	if not _started:
		return

	var step := speed * delta
	_distance_left -= step
	_dust_timer -= delta

	# 先检测前方墙体 / 栅栏 / 掩体
	var space := get_world_3d().direct_space_state
	var ray_length := step + coil_radius
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + _direction * ray_length, 1 | 8)
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var collider: Object = hit.get("collider")
		if collider != null and collider.is_in_group("destructible"):
			if collider.has_method("destroy"):
				collider.destroy()
		else:
			if _bounced:
				_finish()
				return
			_bounced = true
			_direction = -_direction
			_distance_left = minf(_distance_left, bounce_return_distance)
			look_at(global_position + _direction, Vector3.UP)
			_spawn_dust(true)
			# 本帧原地反弹，下一帧开始回滚
			_update_visual(step)
			return

	_previous_position = global_position
	global_position += _direction * step
	_snap_to_ground()
	_update_visual(step)

	# 路径伤害 / 击退
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == null or not is_instance_valid(enemy) or not (enemy is Node3D):
			continue
		if enemy in _hit_enemies:
			continue
		if not enemy.has_method("take_damage"):
			continue
		var target: Vector3 = (enemy as Node3D).global_position
		var closest := Geometry3D.get_closest_point_to_segment(target, _previous_position, global_position)
		if closest.distance_to(target) <= coil_radius + 0.65:
			enemy.take_damage(coil_damage)
			if enemy.has_method("apply_knockback"):
				enemy.apply_knockback(_direction, knockback_force)
			_hit_enemies.append(enemy)

	# 纸片玩家被钢卷吹飞（梗元素）
	var player_node := get_tree().get_first_node_in_group("player")
	if player_node is Node3D and player_node.has_method("blow_away") and player_node.get("is_two_dimensional") == true:
		if (player_node as Node3D).global_position.distance_to(global_position) <= coil_radius + 0.75:
			player_node.blow_away(_direction, 9.0)

	# 路径掩体
	for cover in get_tree().get_nodes_in_group("destructible"):
		if cover == null or not is_instance_valid(cover) or not (cover is Node3D):
			continue
		if cover.global_position.distance_to(global_position) <= coil_radius + 0.7:
			if cover.has_method("destroy"):
				cover.destroy()

	if _dust_timer <= 0.0 and _distance_left > 0.0:
		_dust_timer = 0.1
		_spawn_dust(false)

	if _distance_left <= 0.0:
		_finish()

func _update_visual(step: float) -> void:
	if spin != null:
		spin.rotation.x += step / maxf(coil_radius, 0.05)

func _snap_to_ground() -> void:
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var query := PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 1.5,
		global_position + Vector3.DOWN * 6.0,
		1
	)
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		global_position.y = (hit.position as Vector3).y + coil_radius

func _spawn_dust(burst: bool) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var fx := Sprite3D.new()
	fx.set_script(BILLBOARD_FX)
	parent.add_child(fx)
	fx.global_position = global_position + Vector3(0.0, -coil_radius * 0.4, 0.0)
	var texture: Texture2D = DIRT_TEX if burst else SMOKE_TEX
	fx.call("setup", texture, Color(0.72, 0.62, 0.48, 0.55), 0.8, 1.9, 0.5)

func _finish() -> void:
	_spawn_dust(true)
	queue_free()
