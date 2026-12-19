extends SceneTree

## Beta 2.1.1 无头逻辑与视觉配置检查
## godot --headless --path <project> --script res://tests/prototype_test.gd

class DummyEnemy extends Node3D:
	var health: float = 100.0
	var hit_count: int = 0
	var knockback_calls: int = 0

	func take_damage(amount: float) -> void:
		health -= amount
		hit_count += 1

	func apply_knockback(_direction: Vector3, _force: float) -> void:
		knockback_calls += 1

	func apply_duanliu() -> void:
		pass

	func on_hooked(_player_position: Vector3) -> void:
		pass

var _failures: int = 0
var _checks: int = 0
var _map: Node
var _player: CharacterBody3D
var _ui: CanvasLayer
var _enemy_a: CharacterBody3D
var _enemy_b: CharacterBody3D

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	print("========== Beta 2.1.1 prototype test ==========")
	_test_project_settings()
	_test_input_map()

	_map = load("res://test_map.tscn").instantiate()
	root.add_child(_map)
	await _wait_physics(5)

	_player = _map.get_node("Player") as CharacterBody3D
	_ui = _player.ui
	_enemy_a = _map.get_node("EnemyA/Enemies/Enemy1") as CharacterBody3D
	_enemy_b = _map.get_node("EnemyB/Enemies/Enemy1") as CharacterBody3D
	_expect(_player != null, "test_map 中存在 Player")
	_expect(_ui != null, "Player 的 ui 已绑定")
	if _player == null or _ui == null:
		_finish()
		return
	_enemy_a.set_physics_process(false)
	_enemy_b.set_physics_process(false)

	await _test_visuals()
	_test_ui_and_scene()
	_test_camera()
	_test_initial_skills()
	await _test_chest_and_backpack()
	await _test_supply_station()
	await _test_two_dimensional()
	await _test_double_jump()
	await _test_crouch_slide()
	await _test_attack()
	await _test_block_and_parry()
	await _test_charge()
	await _test_duanliu()
	await _test_steel_coil()
	await _test_grapple()
	await _test_map_scan_tab()
	await _test_loadout_drag()

	_finish()

func _test_project_settings() -> void:
	_expect(str(ProjectSettings.get_setting("application/config/version")) == "2.1.1", "project version = 2.1.1")
	_expect(str(ProjectSettings.get_setting("application/config/name")) == "Beta 2.1.1", "project name = Beta 2.1.1")
	_expect(str(ProjectSettings.get_setting("application/run/main_scene")).ends_with("test_map.tscn"), "main scene = test_map.tscn")

func _test_input_map() -> void:
	_expect(_has_physical_key(&"move_forward", KEY_W), "W 移动")
	_expect(_has_physical_key(&"sprint", KEY_SHIFT), "Shift 疾跑")
	_expect(_has_physical_key(&"crouch", KEY_CTRL), "Ctrl 下蹲")
	_expect(not _has_physical_key(&"crouch", KEY_C), "C 不再绑定下蹲")
	_expect(_has_physical_key(&"slide", KEY_C), "C 滑铲")
	_expect(_has_physical_key(&"jump", KEY_SPACE), "空格 跳跃")
	_expect(_has_physical_key(&"interact", KEY_F), "F 交互")
	_expect(_has_physical_key(&"tab", KEY_TAB), "Tab 背包")
	_expect(_has_physical_key(&"map", KEY_M), "M 地图")
	_expect(_has_physical_key(&"scan", KEY_V), "V 义眼")
	_expect(_has_physical_key(&"flashlight", KEY_L), "L 手电")
	_expect(_has_mouse_button(&"attack", MOUSE_BUTTON_LEFT), "鼠标左键 普攻")
	_expect(_has_mouse_button(&"block", MOUSE_BUTTON_RIGHT), "鼠标右键 格挡")
	_expect(_has_physical_key(&"skill_1", KEY_Q), "Q 技能 1")
	_expect(_has_physical_key(&"skill_2", KEY_E), "E 技能 2")
	_expect(_has_physical_key(&"skill_3", KEY_R), "R 技能 3")
	_expect(_has_physical_key(&"skill_4", KEY_X), "X 技能 4")
	_expect(_has_physical_key(&"skill_5", KEY_G), "G 技能 5")

func _test_visuals() -> void:
	var world_env := _map.get_node_or_null("WorldEnvironment") as WorldEnvironment
	_expect(world_env != null and world_env.environment != null, "存在 WorldEnvironment")
	if world_env != null and world_env.environment != null:
		var env := world_env.environment
		_expect(env.background_mode == 2 and env.sky != null, "背景使用天空")
		_expect(env.glow_enabled, "环境启用 Glow 辉光")
		_expect(env.fog_enabled, "环境启用雾")
		var sky_mat := env.sky.sky_material
		_expect(sky_mat is ShaderMaterial and (sky_mat as ShaderMaterial).shader != null and (sky_mat as ShaderMaterial).shader.resource_path.ends_with("dusk_sky.gdshader"), "天空使用程序化黄昏着色器")

	var ground := _map.get_node_or_null("Ground/MeshInstance3D") as MeshInstance3D
	var floor_mat: Material = null
	if ground != null and ground.mesh != null:
		floor_mat = ground.mesh.material
	_expect(floor_mat != null and floor_mat.resource_path.ends_with("mat_whitebox_floor.tres"), "地面使用白色块材质")
	var wall := _map.get_node_or_null("OuterWallWest/MeshInstance3D") as MeshInstance3D
	var wall_mat: Material = null
	if wall != null and wall.mesh != null:
		wall_mat = wall.mesh.material
	_expect(wall_mat != null and wall_mat.resource_path.ends_with("mat_whitebox_wall.tres"), "墙面使用白色块材质")

	var sun := _map.get_node_or_null("Sun") as DirectionalLight3D
	_expect(sun != null and sun.light_energy > 1.0 and sun.shadow_enabled, "存在低角度暖色太阳且启用阴影")

	var torches := get_nodes_in_group("torch")
	_expect(torches.size() == 7, "地图包含 7 个火把")
	var shadowed := 0
	var all_have_fx := true
	for torch in torches:
		var light := torch.get_node_or_null("Light") as OmniLight3D
		if light == null or torch.get_node_or_null("Flame") == null or torch.get_node_or_null("Glow") == null:
			all_have_fx = false
		if light != null and light.shadow_enabled:
			shadowed += 1
	_expect(all_have_fx, "火把均有灯光、火焰与光晕")
	_expect(shadowed >= 4, "至少 4 个火把投射动态阴影")
	if torches.size() > 0:
		var torch0: Node = torches[0]
		var light0 := torch0.get_node_or_null("Light") as OmniLight3D
		if light0 != null:
			var energy_before := light0.light_energy
			await _wait_process(20)
			_expect(absf(light0.light_energy - energy_before) > 0.0001, "火把光强会闪烁变化")

	var sign_gap := _map.get_node_or_null("SignGap") as Label3D
	_expect(sign_gap != null and sign_gap.outline_size > 0 and sign_gap.no_depth_test == false, "世界标签带描边并参与深度遮挡")

func _test_ui_and_scene() -> void:
	_expect(_ui.get_node_or_null("维度指示器") == null, "左上角形态指示器已删除")
	var hotbar := _ui.get_node_or_null("快捷栏")
	_expect(hotbar != null and hotbar.get_child_count() == 5, "快捷栏为 5 个技能槽")
	if hotbar != null and hotbar.get_child_count() >= 5:
		var expected := ["Q", "E", "R", "X", "G"]
		for i in 5:
			var slot := hotbar.get_child(i)
			var key_label := slot.get_node_or_null("按键提示") as Label
			_expect(key_label != null and key_label.text == expected[i], "槽位 %d 键标 %s" % [i, expected[i]])
	var status_label := _ui.get_node_or_null("状态提示/状态提示") as Label
	_expect(status_label != null and status_label.text.contains("2.1.1"), "HUD 版本显示 2.1.1")
	_expect(_map.find_children("*", "CanvasLayer", true, false).size() == 1, "场景中只有一个 HUD 实例")
	_expect(_ui.get_node_or_null("地图面板") != null, "存在地图面板")
	_expect(_ui.get_node_or_null("义眼遮罩") != null, "存在义眼遮罩")
	var backpack := _ui.get_node_or_null("背包面板")
	_expect(backpack != null, "存在技能背包")
	if backpack != null:
		var bg := backpack.get_node_or_null("材质背景") as TextureRect
		_expect(bg != null and bg.texture != null, "背包使用下载的皮革材质")
	_expect(_map.get_node_or_null("SkillChest") != null, "地图包含技能箱")
	_expect(_map.get_node_or_null("SupplyStation") != null, "地图包含补给站")
	_expect(_map.get_node_or_null("Mechanism") != null, "地图包含断流机关")
	_expect(_map.get_node_or_null("DoubleJumpPlatform") != null, "地图包含二段轻功平台")
	_expect(_map.get_node_or_null("GrapplePlatform") != null, "地图包含钩索高台")
	_expect(get_nodes_in_group("grapple_anchor").size() == 2, "地图包含 2 个钩索锚点")
	_expect(get_nodes_in_group("destructible").size() == 3, "地图包含 3 个可破坏掩体")
	_expect(get_nodes_in_group("enemies").size() == 2, "地图包含 2 个敌人")

func _test_camera() -> void:
	var camera := _player.get_node_or_null("CameraPivot/CameraArm/Camera3D") as Camera3D
	_expect(camera != null and camera.current, "第三人称相机 current")
	_expect(camera.global_position.distance_to(_player.global_position) > 2.0, "SpringArm 将相机拉到角色后方")

func _test_initial_skills() -> void:
	_expect(_player._owned_skills.size() == 2, "初始拥有 2 个技能")
	_expect(_player.skill_slots[0] != null and _player.skill_slots[0].id == "erxiangbo", "Q 槽初始为二向箔")
	_expect(_player.skill_slots[1] != null and _player.skill_slots[1].id == "chongfeng", "E 槽初始为冲锋")
	_expect(_player.skill_slots[2] == null and _player.skill_slots[3] == null and _player.skill_slots[4] == null, "R/X/G 槽初始为空")

func _test_chest_and_backpack() -> void:
	_player.global_position = Vector3(-4, 1.0, 15.0)
	_player.rotation = Vector3.ZERO
	_player.velocity = Vector3.ZERO
	await _wait_physics(30)
	var chest := _map.get_node("SkillChest")
	_expect(_player._nearby_interactable == chest, "靠近技能箱后检测到交互点")
	Input.action_press(&"interact")
	await _wait_physics(4)
	Input.action_release(&"interact")
	await _wait_physics(2)
	_expect(chest.opened, "F 打开技能箱")
	_expect(_player._owned_skills.size() == 5, "技能箱解锁 3 个技能，共 5 个")
	_expect(_player.skill_slots[2] != null and _player.skill_slots[2].id == "duanliu", "R 槽装备断流")
	_expect(_player.skill_slots[3] != null and _player.skill_slots[3].id == "steel_coil", "X 槽装备钢卷")
	_expect(_player.skill_slots[4] != null and _player.skill_slots[4].id == "grapple", "G 槽装备钩索")
	var backpack := _ui.get_node("背包面板")
	_expect(backpack.visible, "开箱后自动打开技能背包")
	var grid := backpack.get_node("技能网格") as GridContainer
	_expect(grid.get_child_count() == 5, "技能背包显示 5 个已拥有技能")
	await _send_key(KEY_TAB)
	_expect(not backpack.visible, "Tab 关闭技能背包")

func _test_supply_station() -> void:
	await _place(Vector3(4, 1.0, 15.0))
	var station := _map.get_node("SupplyStation")
	_expect(_player._nearby_interactable == station, "靠近补给站后检测到交互点")
	_player.take_damage(40.0)
	_expect(absf(_player.current_health - 60.0) < 0.01, "受伤后生命 60")
	Input.action_press(&"interact")
	await _wait_physics(4)
	Input.action_release(&"interact")
	await _wait_physics(2)
	_expect(absf(_player.current_health - _player.max_health) < 0.01, "F 交互恢复满血")

func _test_two_dimensional() -> void:
	await _place(Vector3(0, 1.0, 0.5))
	Input.action_press(&"move_forward")
	await _wait_physics(90)
	Input.action_release(&"move_forward")
	await _wait_physics(2)
	_expect(_player.global_position.z > -3.9, "3D 形态被栅栏挡住（z=%.2f）" % _player.global_position.z)

	await _place(Vector3(0, 1.0, 0.5))
	_player._cooldown_remaining[0] = 0.0
	await _tap_action(&"skill_1")
	_expect(_player.is_two_dimensional, "Q 输入动作进入 2D")
	_expect(_player._cooldown_remaining[0] > 17.0, "二向箔冷却 18 秒")
	Input.action_press(&"move_forward")
	await _wait_physics(100)
	Input.action_release(&"move_forward")
	await _wait_physics(2)
	_expect(_player.global_position.z < -4.0, "2D 形态穿过栅栏（z=%.2f）" % _player.global_position.z)
	await _wait_physics(105)
	_expect(not _player.is_two_dimensional, "二向箔 3 秒后自动恢复 3D")

	await _place(Vector3(0, 1.0, 12.0))
	_player.activate_two_dimensional()
	await _wait_physics(2)
	Input.action_press(&"move_forward")
	await _wait_physics(100)
	Input.action_release(&"move_forward")
	await _wait_physics(2)
	_expect(_player.global_position.z < 9.6, "2D 形态穿过 0.28m 门缝（z=%.2f）" % _player.global_position.z)
	_player._end_two_dimensional("timeout")

	await _place(Vector3(5, 1.0, 12.0))
	_player.activate_two_dimensional()
	await _wait_physics(2)
	Input.action_press(&"move_forward")
	await _wait_physics(100)
	Input.action_release(&"move_forward")
	await _wait_physics(2)
	_expect(_player.global_position.z > 10.1, "2D 不能穿实心墙（z=%.2f）" % _player.global_position.z)
	_player._end_two_dimensional("timeout")

	_player.heal(_player.max_health)
	_player.activate_two_dimensional()
	await _wait_physics(2)
	_player.take_aoe_damage(10.0)
	_expect(absf(_player.current_health - 87.0) < 0.01, "2D 状态范围伤害 +30%（100→87）")
	_expect(not _player.is_two_dimensional, "受击提前恢复 3D")

	_player.heal(_player.max_health)
	_player.activate_two_dimensional()
	await _wait_physics(2)
	_player._attack_cooldown_left = 0.0
	_player._try_attack()
	_expect(not _player.is_two_dimensional, "攻击提前恢复 3D")

	await _place(Vector3(0, 1.0, 16.5))
	_player.activate_two_dimensional()
	await _wait_physics(2)
	Input.action_press(&"interact")
	await _wait_physics(3)
	Input.action_release(&"interact")
	_expect(not _player.is_two_dimensional, "交互提前恢复 3D")

	_player.heal(_player.max_health)
	_player.activate_two_dimensional()
	await _wait_physics(2)
	_player.take_damage(1.0)
	_expect(not _player.is_two_dimensional, "受击提前恢复 3D")

func _test_double_jump() -> void:
	_player.heal(_player.max_health)
	await _place(Vector3(0, 1.2, 16.5))
	await _tap_action(&"jump")
	await _wait_physics(6)
	_expect(not _player.is_on_floor(), "第一段跳跃离地")
	await _tap_action(&"jump")
	await _wait_physics(2)
	_expect(_player._air_jumps_left == 0, "二段轻功消耗空中跳跃")
	await _wait_physics(80)

func _test_crouch_slide() -> void:
	_player.heal(_player.max_health)
	await _place(Vector3(0, 1.2, 16.5))
	Input.action_press(&"crouch")
	await _wait_physics(4)
	_expect(_player.is_crouching and not _player.is_sliding, "Ctrl 只触发下蹲")
	var shape := _player.get_node("CollisionShape3D") as CollisionShape3D
	var box := shape.shape as BoxShape3D
	_expect(box != null and absf(box.size.y - 0.9) < 0.01, "下蹲碰撞高度 0.9")
	Input.action_release(&"crouch")
	await _wait_physics(6)
	_expect(not _player.is_crouching, "松开 Ctrl 起立")

	await _place(Vector3(0, 1.2, 6.0))
	Input.action_press(&"sprint")
	Input.action_press(&"move_forward")
	await _wait_physics(45)
	Input.action_press(&"slide")
	await _wait_physics(3)
	_expect(_player.is_sliding, "C 在疾跑中触发滑铲")
	_expect(_player.is_crouching, "滑铲时保持低姿态")
	Input.action_release(&"slide")
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	await _wait_physics(50)
	_expect(not _player.is_sliding, "滑铲结束")

func _test_attack() -> void:
	_player.heal(_player.max_health)
	await _place(Vector3(0, 1.2, 6.0))
	var dummy := DummyEnemy.new()
	_map.add_child(dummy)
	dummy.add_to_group("enemies")
	dummy.global_position = Vector3(0, 0.9, 4.4)
	_player._attack_cooldown_left = 0.0
	Input.action_press(&"attack")
	await _wait_physics(3)
	Input.action_release(&"attack")
	_expect(dummy.hit_count == 1, "鼠标左键普攻命中")
	_expect(absf(dummy.health - 85.0) < 0.01, "普攻伤害 15")
	dummy.queue_free()
	await _wait_physics(2)

func _test_block_and_parry() -> void:
	_player.heal(_player.max_health)
	await _place(Vector3(0, 1.2, 16.5))
	Input.action_press(&"block")
	await _wait_physics(2)
	_expect(_player.is_blocking, "鼠标右键进入格挡")
	_player._block_started_msec = Time.get_ticks_msec()
	_player.take_damage(20.0)
	_expect(absf(_player.current_health - _player.max_health) < 0.01, "招架窗口内免伤")
	_player._block_started_msec = Time.get_ticks_msec() - 1000
	_player.take_damage(20.0)
	_expect(absf(_player.current_health - 94.0) < 0.01, "格挡非招架状态减伤 70%（20→6）")
	Input.action_release(&"block")
	await _wait_physics(3)

func _test_charge() -> void:
	_player.heal(_player.max_health)
	await _place(Vector3(0, 1.2, 6.0))
	var dummy := DummyEnemy.new()
	_map.add_child(dummy)
	dummy.add_to_group("enemies")
	dummy.global_position = Vector3(0, 0.9, 2.0)
	_player._cooldown_remaining[1] = 0.0
	await _tap_action(&"skill_2")
	await _wait_physics(25)
	_expect(dummy.hit_count == 1, "冲锋命中一次")
	_expect(absf(dummy.health - 76.0) < 0.01, "冲锋伤害 20×1.2=24")
	_expect(_player.global_position.z < 1.5, "冲锋向前位移（z=%.2f）" % _player.global_position.z)
	_expect(not _player.weapon.visible, "冲锋结束收起武器")
	_expect(_player._cooldown_remaining[1] > 14.0, "冲锋冷却 15 秒")
	dummy.queue_free()
	await _wait_physics(2)

func _test_duanliu() -> void:
	_player.heal(_player.max_health)
	await _place(Vector3(0, 1.2, 6.0))
	_enemy_a.global_position = Vector3(0, 0.9, 4.0)
	_enemy_a._duanliu_mark_left = 0.0
	_enemy_a._skill_cooldown_left = 0.0
	_player._cooldown_remaining[2] = 0.0
	await _tap_action(&"skill_3")
	_expect(_enemy_a._duanliu_mark_left > 2.0, "R 断流给敌人挂 2.5 秒标记")
	_expect(_player._cooldown_remaining[2] > 19.0, "断流冷却 20 秒")
	_enemy_a._try_start_special_skill()
	_expect(_enemy_a._skill_cooldown_left >= 6.9, "断流打断下一次技能并额外 1 秒冷却")
	_expect(_enemy_a._duanliu_mark_left == 0.0, "打断后消耗断流标记")

	_enemy_a._skill_windup_left = 0.5
	_enemy_a._duanliu_mark_left = 0.0
	_enemy_a._skill_cooldown_left = 0.0
	_enemy_a.apply_duanliu()
	_expect(_enemy_a._skill_windup_left == 0.0, "蓄力中被断流立即打断")
	_expect(_enemy_a._skill_cooldown_left >= 6.9, "蓄力打断后进入 7 秒冷却")

	var mechanism := _map.get_node("Mechanism")
	mechanism.set_physics_process(false)
	var old_layer: int = mechanism.collision_layer
	mechanism.collision_layer = 0
	await _place(Vector3(-13, 1.0, 18.5))
	_player.cast_duanliu()
	_expect(mechanism.is_frozen(), "R 断流定住机关")
	await _place(Vector3(0, 1.2, 16.5))
	mechanism.collision_layer = old_layer
	mechanism.set_physics_process(true)
	await _wait_physics(130)
	_expect(not mechanism.is_frozen(), "机关定住 2 秒后恢复")

func _test_steel_coil() -> void:
	_player.heal(_player.max_health)
	await _place(Vector3(10.5, 1.0, 8.5))
	var dummy := DummyEnemy.new()
	_map.add_child(dummy)
	dummy.add_to_group("enemies")
	dummy.global_position = Vector3(10.5, 0.9, 5.0)
	_player._cooldown_remaining[3] = 0.0
	await _tap_action(&"skill_4")
	_expect(_player._cooldown_remaining[3] > 29.0, "钢卷冷却 30 秒")
	await _wait_physics(100)
	_expect(dummy.hit_count == 1, "钢卷命中路径敌人")
	_expect(absf(dummy.health - 82.0) < 0.01, "钢卷伤害 18")
	_expect(dummy.knockback_calls >= 1, "钢卷击退敌人")
	_expect(get_nodes_in_group("destructible").is_empty(), "钢卷摧毁 3 个简易掩体")
	dummy.queue_free()
	await _wait_physics(20)

	await _place(Vector3(5, 1.2, 13.5))
	_player.cast_steel_coil()
	await _wait_physics(2)
	var coil: Node = null
	for child in _map.get_children():
		if child.has_method("start") and child.has_method("_finish"):
			coil = child
			break
	_expect(coil != null, "生成钢卷实体")
	if coil != null:
		await _wait_physics(18)
		_expect(coil.get("_bounced") == true, "钢卷撞墙反弹一次")
		await _wait_physics(40)
		_expect(not is_instance_valid(coil), "钢卷反弹后消失")

	# 2D 纸片被钢卷吹飞的梗元素
	await _place(Vector3(0, 1.2, 16.5))
	_player.activate_two_dimensional()
	await _wait_physics(2)
	var blow_coil: Node = load("res://SteelCoil.tscn").instantiate()
	_map.add_child(blow_coil)
	blow_coil.start(_player.global_position + Vector3.FORWARD * 0.8, Vector3.FORWARD, 4.0)
	await _wait_physics(3)
	_expect(_player._blown_time_left > 0.0, "2D 纸片被钢卷吹飞")
	blow_coil.queue_free()
	_player._end_two_dimensional("timeout")
	await _wait_physics(30)

func _test_grapple() -> void:
	_player.heal(_player.max_health)
	await _place(Vector3(14.5, 1.2, 18.5))
	_player._cooldown_remaining[4] = 0.0
	_player.pitch = deg_to_rad(18.0)
	_player.camera_pivot.rotation.x = _player.pitch
	await _wait_physics(3)
	await _tap_action(&"skill_5")
	_expect(_player.is_grappling, "G 钩索命中锚点并开始拉拽")
	_expect(_player._cooldown_remaining[4] > 11.0, "钩索冷却 12 秒")
	var anchor_b := _map.get_node("AnchorB") as Node3D
	await _wait_physics(45)
	_expect(_player.global_position.y > 1.6, "钩索把玩家拉向高处（y=%.2f）" % _player.global_position.y)
	_expect(_player.global_position.distance_to(anchor_b.global_position) < 4.0, "钩索把玩家拉近锚点")
	await _wait_physics(30)

	_enemy_a._skill_windup_left = 0.5
	_enemy_a._skill_cooldown_left = 0.0
	_enemy_a.on_hooked(_player.global_position)
	_expect(_enemy_a._skill_windup_left == 0.0, "钩索打断敌人蓄力")
	_expect(_enemy_a._skill_cooldown_left >= 6.9, "钩索打断后技能额外冷却")
	_expect(_enemy_a._pull_time > 0.0, "钩索将敌人拉近")

func _test_map_scan_tab() -> void:
	await _place(Vector3(0, 1.2, 16.5))
	var map_panel := _ui.get_node("地图面板")
	await _send_key(KEY_M)
	_expect(map_panel.visible, "M 打开地图")
	await _send_key(KEY_M)
	_expect(not map_panel.visible, "M 关闭地图")

	var scan_overlay := _ui.get_node("义眼遮罩")
	await _send_key(KEY_V)
	_expect(scan_overlay.visible, "V 打开义眼遮罩")
	var anchor_b := _map.get_node("AnchorB")
	var marker := anchor_b.get_node_or_null("ScanMarker") as Node3D
	_expect(marker != null and marker.visible, "义眼标记钩索锚点")
	await _send_key(KEY_V)
	_expect(not scan_overlay.visible, "V 关闭义眼遮罩")

	var backpack := _ui.get_node("背包面板")
	await _send_key(KEY_TAB)
	_expect(backpack.visible, "Tab 打开技能背包")
	await _send_key(KEY_TAB)
	_expect(not backpack.visible, "Tab 关闭技能背包")

func _test_loadout_drag() -> void:
	var hotbar := _ui.get_node("快捷栏")
	var slot0 := hotbar.get_child(0)
	var slot4 := hotbar.get_child(4)
	_expect(slot0.current_skill != null and slot0.current_skill.id == "erxiangbo", "装备前 Q 槽为二向箔")
	_expect(slot4.current_skill != null and slot4.current_skill.id == "grapple", "装备前 G 槽为钩索")
	slot0._drop_data(Vector2.ZERO, {"skill": slot4.current_skill, "source_slot": 4})
	await _wait_physics(2)
	_expect(slot0.current_skill != null and slot0.current_skill.id == "grapple", "HUD 槽位拖放交换成功")
	_expect(slot4.current_skill != null and slot4.current_skill.id == "erxiangbo", "拖放交换后源槽位为二向箔")
	slot4._drop_data(Vector2.ZERO, {"skill": slot0.current_skill, "source_slot": 0})
	await _wait_physics(2)
	_expect(slot0.current_skill != null and slot0.current_skill.id == "erxiangbo", "拖放可恢复原装备")

# ============================================================
func _has_physical_key(action: StringName, keycode: int) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and (event as InputEventKey).physical_keycode == keycode:
			return true
	return false

func _has_mouse_button(action: StringName, button_index: int) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == button_index:
			return true
	return false

func _wait_physics(frames: int) -> void:
	for _i in frames:
		await physics_frame

func _wait_process(frames: int) -> void:
	for _i in frames:
		await process_frame

func _tap_action(action: StringName) -> void:
	Input.action_press(action)
	await _wait_physics(2)
	Input.action_release(action)
	await _wait_physics(1)

func _send_key(keycode: int) -> void:
	var down := InputEventKey.new()
	down.physical_keycode = keycode
	down.pressed = true
	Input.parse_input_event(down)
	await process_frame
	var up := InputEventKey.new()
	up.physical_keycode = keycode
	up.pressed = false
	Input.parse_input_event(up)
	await process_frame
	await physics_frame
	await physics_frame

func _place(position: Vector3) -> void:
	_player.global_position = position
	_player.rotation = Vector3.ZERO
	_player.velocity = Vector3.ZERO
	_player.pitch = deg_to_rad(-18.0)
	_player.camera_pivot.rotation.x = _player.pitch
	await _wait_physics(28)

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
	for action in [&"move_forward", &"move_backward", &"move_left", &"move_right", &"sprint", &"jump", &"crouch", &"slide", &"attack", &"block", &"interact", &"skill_1", &"skill_2", &"skill_3", &"skill_4", &"skill_5"]:
		Input.action_release(action)
	print("========== %d checks, %d failures ==========" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
