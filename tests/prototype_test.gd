extends SceneTree

## 无头逻辑测试：
##   godot --headless --path <project> --script res://tests/prototype_test.gd
## 覆盖 2.0.0 版本、输入映射、相机、2D 形态穿栅栏、冲锋伤害、蹲/滑铲、F 交互。

class DummyEnemy extends Node3D:
	var health: float = 100.0
	var hit_count: int = 0

	func take_damage(amount: float) -> void:
		health -= amount
		hit_count += 1

var _failures: int = 0
var _checks: int = 0
var _map: Node
var _player: CharacterBody3D
var _ui: CanvasLayer

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	print("========== Beta 2.0.0 prototype test ==========")
	_test_project_settings()
	_test_input_map()

	_map = load("res://test_map.tscn").instantiate()
	root.add_child(_map)
	await _wait_physics(3)

	_player = _map.get_node("Player") as CharacterBody3D
	_ui = _player.ui
	_expect(_player != null, "test_map 中存在 Player")
	_expect(_ui != null, "Player 的 ui 已绑定")
	if _player == null or _ui == null:
		_finish()
		return

	_test_ui()
	_test_camera()
	_test_enemy_present()
	_remove_enemy()
	await _wait_physics(2)

	await _test_two_dimensional_fence()
	await _test_charge()
	await _test_crouch_slide()
	await _test_interaction()
	await _test_exit_two_dimensional()
	await _test_skill_input_action()

	_finish()

func _test_project_settings() -> void:
	_expect(str(ProjectSettings.get_setting("application/config/version")) == "2.0.0", "project version = 2.0.0")
	_expect(str(ProjectSettings.get_setting("application/config/name")) == "Beta 2.0.0", "project name = Beta 2.0.0")
	_expect(str(ProjectSettings.get_setting("application/run/main_scene")).ends_with("test_map.tscn"), "main scene = test_map.tscn")

func _test_input_map() -> void:
	_expect(_has_physical_key(&"move_forward", KEY_W), "W 移动")
	_expect(_has_physical_key(&"sprint", KEY_SHIFT), "Shift 疾跑")
	_expect(_has_physical_key(&"crouch", KEY_C), "C 下蹲/滑铲")
	_expect(_has_physical_key(&"crouch", KEY_CTRL), "Ctrl 下蹲/滑铲")
	_expect(_has_physical_key(&"interact", KEY_F), "F 交互")
	_expect(_has_physical_key(&"skill_1", KEY_R), "R 技能槽 1")
	_expect(_has_physical_key(&"skill_2", KEY_E), "E 技能槽 2")
	_expect(_has_physical_key(&"skill_3", KEY_Q), "Q 技能槽 3")
	_expect(_has_physical_key(&"flashlight", KEY_L), "L 手电")

func _test_ui() -> void:
	var hotbar := _ui.get_node_or_null("快捷栏")
	_expect(hotbar != null, "HUD 存在快捷栏")
	if hotbar != null:
		_expect(hotbar.get_child_count() == 3, "快捷栏为 3 个技能槽")
		if hotbar.get_child_count() >= 2:
			var slot1 := hotbar.get_child(0)
			var slot2 := hotbar.get_child(1)
			_expect(slot1.current_skill != null and slot1.current_skill.name == "二向箔", "R 槽=二向箔")
			_expect(slot2.current_skill != null and slot2.current_skill.name == "冲锋", "E 槽=冲锋")
	var version_label := _ui.get_node_or_null("状态提示/状态提示") as Label
	_expect(version_label != null and version_label.text.contains("2.0.0"), "HUD 版本显示 2.0.0")
	_expect(_map.find_children("*", "CanvasLayer", true, false).size() == 1, "场景中只有一个 HUD 实例")

func _test_camera() -> void:
	var camera := _player.get_node_or_null("CameraPivot/CameraArm/Camera3D") as Camera3D
	_expect(camera != null, "存在 Camera3D")
	if camera == null:
		return
	_expect(camera.current, "第三人称相机 current")
	_expect(camera.global_position.distance_to(_player.global_position) > 2.0, "SpringArm 将相机拉到角色后方")

func _test_enemy_present() -> void:
	var enemies := get_nodes_in_group("enemies")
	_expect(enemies.size() >= 1, "测试地图包含敌人")

func _remove_enemy() -> void:
	var enemy_root := _map.get_node_or_null("Enemy")
	if enemy_root != null:
		enemy_root.queue_free()

func _test_two_dimensional_fence() -> void:
	_player.global_position = Vector3(0, 1.0, 0.5)
	_player.rotation = Vector3.ZERO
	_player.velocity = Vector3.ZERO
	_player.toggle_two_dimensional() # 确保先从 3D 开始
	if _player.is_two_dimensional:
		_player.toggle_two_dimensional()
	await _wait_physics(20)

	Input.action_press(&"move_forward")
	await _wait_physics(80)
	Input.action_release(&"move_forward")
	await _wait_physics(2)
	_expect(_player.global_position.z > -1.9, "3D 形态被栅栏挡住（z=%.2f）" % _player.global_position.z)
	_expect(_player.global_position.z < -1.0, "3D 形态确实走到栅栏附近（z=%.2f）" % _player.global_position.z)
	_expect(not _player.is_two_dimensional, "开始为 3D 形态")

	_player.global_position = Vector3(0, 1.0, 0.5)
	_player.rotation = Vector3.ZERO
	_player.velocity = Vector3.ZERO
	_player._try_use_skill(0) # 通过二向箔技能资源进入 2D
	await _wait_physics(3)
	_expect(_player.is_two_dimensional, "R 二向箔切换到 2D")
	_expect((_player.collision_mask & 8) == 0, "2D 形态忽略 fence 层")
	var mode_label := _ui.get_node_or_null("维度指示器/模式文本") as Label
	_expect(mode_label != null and mode_label.text.contains("2D"), "HUD 显示 2D 形态")
	var visual_root := _player.get_node("VisualRoot") as Node3D
	_expect(visual_root.scale.x < 0.5 and visual_root.scale.z < 0.2, "2D 形态模型被压扁")
	_expect(_player._cooldown_remaining.size() > 0 and _player._cooldown_remaining[0] > 0.5, "二向箔进入冷却")

	Input.action_press(&"move_forward")
	await _wait_physics(80)
	Input.action_release(&"move_forward")
	await _wait_physics(2)
	_expect(_player.global_position.z < -2.3, "2D 形态穿过栅栏（z=%.2f）" % _player.global_position.z)

func _test_charge() -> void:
	var dummy := DummyEnemy.new()
	_map.add_child(dummy)
	dummy.add_to_group("enemies")
	dummy.global_position = Vector3(10, 1.0, 7.0)

	_player.global_position = Vector3(10, 1.2, 10.0)
	_player.rotation = Vector3.ZERO
	_player.velocity = Vector3.ZERO
	await _wait_physics(25)

	_player._try_use_skill(1) # 冲锋（E 槽）
	await _wait_physics(25)
	Input.action_release(&"skill_2")
	_expect(dummy.hit_count == 1, "冲锋命中一次")
	_expect(absf(dummy.health - 76.0) < 0.01, "冲锋伤害 = 20 * 1.2 = 24（剩余 %.1f）" % dummy.health)
	_expect(_player.global_position.z < 8.0, "冲锋向前位移（z=%.2f）" % _player.global_position.z)
	_expect(not _player.weapon.visible, "冲锋结束收起武器")
	_expect(_player._cooldown_remaining.size() > 1 and _player._cooldown_remaining[1] > 14.0, "冲锋冷却约 15 秒")
	dummy.queue_free()
	await _wait_physics(2)

func _test_crouch_slide() -> void:
	_player.global_position = Vector3(10, 1.2, 16.0)
	_player.rotation = Vector3.ZERO
	_player.velocity = Vector3.ZERO
	await _wait_physics(25)

	Input.action_press(&"sprint")
	Input.action_press(&"move_forward")
	await _wait_physics(40)
	Input.action_press(&"crouch")
	await _wait_physics(3)
	_expect(_player.is_sliding, "疾跑中按 C/Ctrl 触发滑铲")
	_expect(_player.is_crouching, "滑铲时碰撞体降低")
	var shape := _player.get_node("CollisionShape3D") as CollisionShape3D
	var box := shape.shape as BoxShape3D
	_expect(box != null and absf(box.size.y - 0.9) < 0.01, "滑铲碰撞高度 0.9")
	var visual_root := _player.get_node("VisualRoot") as Node3D
	_expect(visual_root.scale.y < 0.6, "滑铲时模型高度压缩")
	Input.action_release(&"crouch")
	await _wait_physics(70)
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await _wait_physics(10)
	_expect(not _player.is_sliding, "滑铲结束")
	_expect(not _player.is_crouching, "松开后恢复站立")
	_expect(box != null and absf(box.size.y - 1.8) < 0.01, "站立碰撞高度 1.8")
	_expect(visual_root.scale.y > 0.9, "站立后模型恢复高度")

func _test_interaction() -> void:
	_player.global_position = Vector3(2.5, 1.0, 6.3)
	_player.rotation = Vector3.ZERO
	_player.velocity = Vector3.ZERO
	await _wait_physics(30)
	_expect(_player._nearby_interactable != null, "靠近补给站后检测到交互点")
	var prompt := _ui.get_node_or_null("交互提示") as Label
	_expect(prompt != null and prompt.visible and prompt.text.contains("F"), "HUD 显示 F 交互提示")

	_player.take_damage(30.0)
	await _wait_physics(2)
	var bar := _ui.get_node_or_null("生命值条") as ProgressBar
	_expect(absf(_player.current_health - 70.0) < 0.01, "受伤后生命 70")
	_expect(bar != null and absf(bar.value - 70.0) < 0.01, "HUD 生命条同步 70")

	Input.action_press(&"interact")
	await _wait_physics(3)
	Input.action_release(&"interact")
	await _wait_physics(2)
	_expect(absf(_player.current_health - _player.max_health) < 0.01, "F 交互恢复满血")
	_expect(bar != null and absf(bar.value - _player.max_health) < 0.01, "HUD 生命条同步满血")

func _test_exit_two_dimensional() -> void:
	await _wait_physics(70)
	_player._try_use_skill(0)
	await _wait_physics(3)
	_expect(not _player.is_two_dimensional, "再次使用二向箔恢复 3D")
	var shape := _player.get_node("CollisionShape3D") as CollisionShape3D
	var box := shape.shape as BoxShape3D
	_expect(box != null and absf(box.size.x - 0.5) < 0.01, "恢复 3D 碰撞宽度 0.5")
	var visual_root := _player.get_node("VisualRoot") as Node3D
	_expect(visual_root.scale.x > 0.9 and visual_root.scale.z > 0.9, "恢复 3D 后模型复原")

func _test_skill_input_action() -> void:
	await _wait_physics(70)
	Input.action_press(&"skill_1")
	await _wait_physics(3)
	Input.action_release(&"skill_1")
	_expect(_player.is_two_dimensional, "输入动作 skill_1（R）触发二向箔")
	Input.action_press(&"skill_3")
	await _wait_physics(3)
	Input.action_release(&"skill_3")
	_expect(_player.is_two_dimensional, "空 Q 槽不会改变形态")

# ============================================================
func _has_physical_key(action: StringName, keycode: int) -> bool:
	if not InputMap.has_action(action):
		return false
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and (event as InputEventKey).physical_keycode == keycode:
			return true
	return false

func _wait_physics(frames: int) -> void:
	for _i in frames:
		await physics_frame

func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("PASS: ", message)
	else:
		_failures += 1
		print("FAIL: ", message)

func _finish() -> void:
	if _map != null and is_instance_valid(_map):
		_map.queue_free()
	for action in [&"move_forward", &"move_backward", &"move_left", &"move_right", &"sprint", &"crouch", &"interact", &"skill_1", &"skill_2", &"skill_3"]:
		Input.action_release(action)
	print("========== %d checks, %d failures ==========" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
