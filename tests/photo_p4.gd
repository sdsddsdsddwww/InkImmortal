extends SceneTree
## P4 质感升级（混合材质 / 布料模拟 / 动态光影 / 粒子 / 表面附着 / 置换贴图 / 重心转移）实机抓图
## godot --path E:\GODOT\InkImmortal --script res://tests/photo_p4.gd

var main
var out_dir := ""


func _initialize() -> void:
	out_dir = ProjectSettings.globalize_path("res://docs/shots")
	call_deferred("_run")


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(nm: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(out_dir + "/p4_" + nm + ".png")
	print("P4_SHOT  ", nm, "  fps=", Engine.get_frames_per_second())


func _act(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


func _tap(action: String, hold_frames: int = 2) -> void:
	_act(action, true)
	for i in hold_frames + 1:
		await process_frame
	_act(action, false)
	for i in 2:
		await process_frame


func _clear_draft() -> void:
	var t0 := Time.get_ticks_msec()
	while main.state == "draft" and Time.get_ticks_msec() - t0 < 3000:
		main.ui.card_chosen.emit(0)
		await _wait(0.15)


func _diag(tag: String) -> void:
	var h = main.hero
	var fl_mat = null
	var fl_node = null
	for c in main.arena.get_children():
		if c is MeshInstance3D and str(c.name).begins_with("DisplacedFloor"):
			fl_mat = c.material_override
			fl_node = c
	print("P4_DIAG [", tag, "] cloth=", h.cloth.size(), " cloth_rows=", (h.cloth[0].rows if h.cloth.size() > 0 else -1),
		" cloth_pts=", (h.cloth[0]._pts.size() if h.cloth.size() > 0 else 0),
		" roam=", not main.arena._roam.is_empty(),
		" floor_mat=", (fl_mat.get_class() if fl_mat != null else "NONE"),
		" floor_verts=", (fl_node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() if fl_node != null else 0),
		" decals=", main.vfx._decals.size(), " anim=", h.cur_anim, " state=", main.state)


func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	await _wait(1.4)
	# 进山门
	main.ui.start_pressed.emit()
	await _wait(0.4)
	for i in 3:
		var _btns: Array = main.ui.dialog_buttons.get_children()
		if _btns.size() > 0:
			(_btns[0] as Button).pressed.emit()
		await _wait(0.25)
		if main.state == "hub":
			break
	await _wait(0.6)
	main.hero.position = Vector3(0.4, 0.0, -3.2)
	main.hero.face_dir = Vector3(0.0, 0.0, -1.0)
	main.hero._reset_weight()
	await _wait(1.0)
	_diag("hub_idle")
	await _shot("01_hub_idle")

	# 近景（放大主角 2.4 倍）看布料飘带 / 贴地 / 脚步扬尘与尘印
	main.hero.scale = Vector3(2.4, 2.4, 2.4)
	main.hero.position = Vector3(2.0, 0.0, -1.0)
	await _wait(1.0)
	await _shot("01b_close_idle")
	_act("move_right", true)
	await _wait(0.95)
	await _shot("01c_close_run")
	_act("move_right", false)
	await _wait(0.45)
	_act("move_down", true)
	await _wait(0.95)
	await _shot("01d_close_run2")
	_act("move_down", false)
	await _wait(0.4)
	main.hero.scale = Vector3.ONE
	main.hero._reset_weight()
	main.hero.position = Vector3(0.4, 0.0, -3.2)
	main.hero.face_dir = Vector3(0.0, 0.0, -1.0)
	await _wait(0.6)

	# 山门闲逛：向右跑起来（布料拖尾 + 重心前倾 + 脚步扬尘 + 尘印）
	_act("move_right", true)
	await _wait(0.95)
	_diag("hub_run_right")
	await _shot("02_hub_run_right")
	_act("move_right", false)
	await _wait(0.35)
	_act("move_up", true)
	await _wait(1.1)
	_diag("hub_run_up")
	await _shot("03_hub_run_up")
	_act("move_up", false)
	await _wait(0.6)
	await _shot("04_hub_stop")

	# 进入战斗（八卦玄台）
	main._start_run()
	await _wait(1.0)
	main.hero.invuln_t = 60.0
	main.hero.xp_gain = 0.0
	main.hero.xp = 0.0
	main.hero.position = Vector3(0.0, 0.0, 1.6)
	main.hero.face_dir = Vector3(0.0, 0.0, -1.0)
	main.aim_override = Vector3(0.0, 0.0, -2.0)
	await _wait(0.6)
	_diag("bagua_idle")
	await _shot("05_bagua_idle")

	# 近景拳脚（放大 1.9 倍）：看拳脚体态重心 / 飘带甩动 / 墨渍贴花 / 命中闪灯
	main.hero.scale = Vector3(1.9, 1.9, 1.9)
	main.spawn_enemy("wolf", Vector3(0.2, 0.0, -0.6))
	await _wait(0.5)
	_act("attack", true)
	await _wait(0.15)
	await _shot("05b_close_punch1")
	await _wait(0.16)
	_act("attack", false)
	await _wait(0.12)
	_act("attack", true)
	await _wait(0.2)
	await _shot("05c_close_punch2")
	_act("attack", false)
	await _wait(0.6)
	main.hero.scale = Vector3.ONE
	main.hero._reset_weight()
	main.hero.position = Vector3(0.0, 0.0, 1.6)
	for e in main.enemies.duplicate():
		if is_instance_valid(e) and not e.dead:
			main.damage_enemy(e, 99999.0, {"kind": "test", "hit_vfx": "spark"})
	await _wait(0.5)

	# 拳脚三连打木桩：扬尘 / 命中闪灯 / 墨渍裂纹贴花
	main.spawn_enemy("wolf", Vector3(0.2, 0.0, -1.1))
	await _wait(0.3)
	_act("attack", true)
	await _wait(0.16)
	await _shot("06_punch1")
	await _wait(0.14)
	_act("attack", false)
	await _wait(0.12)
	_act("attack", true)
	await _wait(0.22)
	await _shot("07_punch2_hit")
	await _wait(0.2)
	_act("attack", false)
	await _wait(0.2)
	await _shot("08_after_punches")
	_diag("after_punches")

	# 闪避：下蹲压重心 + 尘浪 + 布料甩动
	_act("move_left", true)
	_act("dash", true)
	await _wait(0.1)
	_act("dash", false)
	await _wait(0.12)
	await _shot("09_dash")
	_act("move_left", false)
	await _wait(0.5)
	await _clear_draft()

	# 拔剑三连：剑身动态光 + 拖尾 + 布料甩动
	main.hero.sword_charge = 3
	main.hero.sword_stance_t = 0.0
	main.hero._on_sword_drawn()
	await _wait(0.35)
	main.hero.position = Vector3(0.0, 0.0, 1.4)
	await _wait(0.25)
	_act("attack", true)
	await _wait(0.26)
	await _shot("10_sword_slash1")
	await _wait(0.16)
	_act("attack", false)
	await _wait(0.14)
	_act("attack", true)
	await _wait(0.2)
	await _shot("11_sword_slash2")
	_act("attack", false)
	await _wait(0.3)
	await _clear_draft()

	# 天雷：雷击闪灯 + 地面焦痕裂纹贴花
	main.hero.thunder_t = 0.0
	_act("skill_thunder", true)
	await _wait(0.05)
	_act("skill_thunder", false)
	await _wait(0.5)
	await _shot("12_thunder_strike")
	await _wait(0.9)
	await _shot("13_thunder_decals")
	_diag("after_thunder")
	await _clear_draft()
	# 清掉残留妖物，避免把战斗结算/顿悟面板带进场景展示
	for e in main.enemies.duplicate():
		if is_instance_valid(e) and not e.dead:
			main.damage_enemy(e, 99999.0, {"kind": "test", "hit_vfx": "spark"})
	await _wait(0.5)
	await _clear_draft()
	main.state = "playing"
	main.wave_spawn_t = 99.0
	main.wave_spawn_idx = main.wave_spawns.size()
	await _wait(0.3)

	# 其余两境（置换石地 + 混合材质墙 + 旗幡 + 引魂灯 + 落叶）
	main.arena.build_arena("bamboo")
	main.hero.position = Vector3(0.0, 0.0, 1.6)
	main.hero.face_dir = Vector3(0.0, 0.0, -1.0)
	main.hero.play_loop("Idle", 0.0)
	await _wait(1.0)
	await _shot("14_bamboo")
	main.arena.build_arena("palace")
	main.hero.position = Vector3(0.0, 0.0, 1.6)
	main.hero.play_loop("Idle", 0.0)
	await _wait(1.0)
	await _shot("15_palace")
	print("P4_PHOTO_DONE fps=", Engine.get_frames_per_second())
	quit(0)
