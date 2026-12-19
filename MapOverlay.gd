extends Control

## 简易沙盒地图：静态绘制测试地图结构，并从分组读取玩家/敌人/锚点/机关/掩体/交互点。

const WORLD_MIN := Vector2(-22.0, -22.0)
const WORLD_MAX := Vector2(22.0, 22.0)

const COLOR_BG := Color(0.02, 0.035, 0.055, 0.96)
const COLOR_GRID := Color(0.12, 0.22, 0.28, 0.45)
const COLOR_WALL := Color(0.35, 0.48, 0.58, 0.95)
const COLOR_FENCE := Color(0.25, 0.85, 1.0, 0.95)
const COLOR_PLATFORM := Color(0.24, 0.38, 0.48, 0.9)
const COLOR_PLAYER := Color(1.0, 0.95, 0.6, 1.0)
const COLOR_ENEMY := Color(1.0, 0.35, 0.3, 1.0)
const COLOR_ANCHOR := Color(0.35, 0.95, 1.0, 1.0)
const COLOR_MECH := Color(1.0, 0.6, 0.2, 1.0)
const COLOR_COVER := Color(0.7, 0.5, 0.3, 1.0)
const COLOR_INTERACT := Color(1.0, 0.85, 0.35, 1.0)

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_BG)

	# 网格
	for i in range(0, 12):
		var t := float(i) / 11.0
		var x := t * size.x
		var y := t * size.y
		draw_line(Vector2(x, 0), Vector2(x, size.y), COLOR_GRID, 1.0)
		draw_line(Vector2(0, y), Vector2(size.x, y), COLOR_GRID, 1.0)

	# 外边界
	_draw_world_rect(-22, -22, 44, 44, COLOR_WALL, false, 4.0)

	# 北侧栅栏房间：x -8..8，z -14..-4
	_draw_world_rect(-8.15, -14.15, 16.3, 10.3, COLOR_WALL, false, 4.0)
	_draw_world_rect(-8.0, -14.0, 16.0, 10.0, Color(0.1, 0.2, 0.28, 0.35), true, 1.0)
	_draw_world_line(-8.0, -4.0, 8.0, -4.0, COLOR_FENCE, 5.0)
	_draw_world_label(-13.0, -17.0, "栅栏房", COLOR_FENCE)

	# 门缝测试墙：z=10，中间 0.28m 缝
	_draw_world_rect(-6.0, 9.75, 5.86, 0.5, COLOR_WALL, true, 1.0)
	_draw_world_rect(0.14, 9.75, 5.86, 0.5, COLOR_WALL, true, 1.0)
	_draw_world_line(0.0, 9.3, 0.0, 10.6, Color(1.0, 0.8, 0.35, 1.0), 3.0)
	_draw_world_label(-1.2, 8.3, "门缝", Color(1.0, 0.8, 0.35, 1.0))

	# 双段轻功平台与钩索高台
	_draw_world_rect(12.0, 12.0, 5.0, 5.0, COLOR_PLATFORM, true, 1.0)
	_draw_world_rect(-16.5, 2.0, 5.0, 6.0, COLOR_PLATFORM, true, 1.0)
	_draw_world_label(12.0, 17.6, "轻功台", COLOR_PLATFORM)
	_draw_world_label(-18.5, 1.0, "钩索高台", COLOR_PLATFORM)

	# 断流机关区域
	_draw_world_rect(-15.5, 14.0, 5.0, 4.5, Color(0.16, 0.26, 0.32, 0.6), true, 1.0)
	_draw_world_label(-17.3, 19.4, "断流机关", COLOR_MECH)

	# 交互点/宝箱标记
	_draw_group_marker("interactable", COLOR_INTERACT, 6.0, true)
	# 敌人
	_draw_group_marker("enemies", COLOR_ENEMY, 4.5, false)
	# 锚点
	_draw_group_marker("grapple_anchor", COLOR_ANCHOR, 5.5, false, true)
	# 机关
	_draw_group_marker("mechanisms", COLOR_MECH, 5.0, true)
	# 掩体
	_draw_group_marker("destructible", COLOR_COVER, 4.0, true)

	# 玩家与朝向
	for node in get_tree().get_nodes_in_group("player"):
		if node is Node3D:
			var p := _to_map((node as Node3D).global_position)
			var forward := -(node as Node3D).global_transform.basis.z
			var dir := Vector2(forward.x, forward.z).normalized()
			var tip := p + dir * 11.0
			var side := Vector2(-dir.y, dir.x) * 6.0
			draw_colored_polygon(PackedVector2Array([tip, p - dir * 5.0 + side, p - dir * 5.0 - side]), COLOR_PLAYER)

func _draw_group_marker(group_name: String, color: Color, marker_size: float, square: bool, circle_outline: bool = false) -> void:
	for node in get_tree().get_nodes_in_group(group_name):
		if not (node is Node3D):
			continue
		var p := _to_map((node as Node3D).global_position)
		if not Rect2(Vector2.ZERO, size).has_point(p):
			continue
		if circle_outline:
			draw_arc(p, marker_size, 0.0, TAU, 16, color, 2.0)
		elif square:
			draw_rect(Rect2(p - Vector2.ONE * marker_size, Vector2.ONE * marker_size * 2.0), color, true)
		else:
			draw_circle(p, marker_size, color)

func _draw_world_rect(x: float, z: float, width: float, depth: float, color: Color, filled: bool, line_width: float) -> void:
	var a := _to_map(Vector3(x, 0.0, z))
	var b := _to_map(Vector3(x + width, 0.0, z + depth))
	if b.x < a.x:
		var tmp := a.x
		a.x = b.x
		b.x = tmp
	if b.y < a.y:
		var tmpy := a.y
		a.y = b.y
		b.y = tmpy
	if filled:
		draw_rect(Rect2(a, b - a), color, true)
	else:
		var r := Rect2(a, b - a)
		draw_rect(r, color, false, line_width)

func _draw_world_line(x1: float, z1: float, x2: float, z2: float, color: Color, line_width: float) -> void:
	draw_line(_to_map(Vector3(x1, 0, z1)), _to_map(Vector3(x2, 0, z2)), color, line_width)

func _draw_world_label(x: float, z: float, text: String, color: Color) -> void:
	var p := _to_map(Vector3(x, 0.0, z))
	draw_string(ThemeDB.fallback_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)

func _to_map(world_position: Vector3) -> Vector2:
	var tx := clampf((world_position.x - WORLD_MIN.x) / (WORLD_MAX.x - WORLD_MIN.x), 0.0, 1.0)
	var tz := clampf((world_position.z - WORLD_MIN.y) / (WORLD_MAX.y - WORLD_MIN.y), 0.0, 1.0)
	return Vector2(tx * size.x, tz * size.y)
