extends SceneTree
## P6 专项验证：出招节奏前摇/命中/收招、朝向去滑步、步速匹配、GitHub 真实音效池。

var main
var passes := 0
var fails := 0
var shots_dir := ""


func _initialize() -> void:
	shots_dir = ProjectSettings.globalize_path("res://docs/shots")
	DirAccess.make_dir_recursive_absolute(shots_dir)
	call_deferred("_run")


func _check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passes += 1
		print("PASS  ", name)
	else:
		fails += 1
		print("FAIL  ", name, "   ", detail)


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _set_action(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


func _tap_action(action: String, hold_frames: int = 2) -> void:
	_set_action(action, true)
	for i in hold_frames + 1:
		await process_frame
	_set_action(action, false)
	for i in 2:
		await process_frame


func _shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(shots_dir + "/" + name + ".png")


func _release_moves() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		_set_action(a, false)


func _steer_vec(d: Vector3) -> void:
	d.y = 0.0
	if d.length() < 0.01:
		_release_moves()
		return
	d = d.normalized()
	var cam: Camera3D = main.cam
	var right: Vector3 = cam.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	var fwd: Vector3 = -cam.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var sx := d.dot(right)
	var sz := -d.dot(fwd)
	_set_action("move_left", sx < -0.2)
	_set_action("move_right", sx > 0.2)
	_set_action("move_up", sz < -0.2)
	_set_action("move_down", sz > 0.2)


func _place_dummy(dir_hint: Vector3, dist: float):
	for e in main.enemies:
		if is_instance_valid(e):
			e.position = Vector3(0.0, 0.0, 55.0)
	await process_frame
	var p: Vector3 = main.hero.position + dir_hint.normalized() * dist
	var d = main.spawn_enemy("wolf", p, {})
	await process_frame
	await process_frame
	d.hp = 2000.0
	d.hp_max = 2000.0
	d.stun_t = 2.0
	return d


func _run() -> void:
	var save_abs: String = ProjectSettings.globalize_path("user://save.cfg")
	if FileAccess.file_exists(save_abs):
		DirAccess.remove_absolute(save_abs)
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	await _wait(1.4)
	main._start_run()
	await _wait(1.0)
	_check(main.state == "playing", "P6: 已进入战斗", "state=" + str(main.state))
	main.pet.atk_t = 999.0
	main.pet.ult_t = 999.0

	# 1) 音效池完整性与时长检查
	main._ensure_sfx_variants()
	_check(main.sfx_variants.size() >= 20, "音效: 音效变体映射组 >= 20", str(main.sfx_variants.size()))
	var total_streams := 0
	var all_len_ok := true
	for k in main.sfx_variants.keys():
		var pool: Array = main._load_sfx_pool(str(k))
		if pool.is_empty():
			all_len_ok = false
			print("EMPTY POOL: ", k)
			continue
		for st in pool:
			total_streams += 1
			var L: float = (st as AudioStream).get_length()
			if L < 0.08 or L > 3.2:
				all_len_ok = false
				print("BAD DURATION ", k, " len=", L)
		main.sfx(str(k), 0.01, 1.0)
	_check(all_len_ok, "音效: 全部变体 WAV 可加载且单段时长 0.08~3.2s（无多连录长文件混入）", "total_streams=%d" % total_streams)
	print("AUDIO POOL STREAMS LOADED = ", total_streams)
	_check(main._load_sfx_pool("sfx_punch_impact").size() >= 8, "音效: 拳拳到肉闷响池 >=8 个采样", str(main._load_sfx_pool("sfx_punch_impact").size()))
	_check(main._load_sfx_pool("sfx_sword_swing").size() >= 10, "音效: 真实挥剑破空池 >=10 个采样", str(main._load_sfx_pool("sfx_sword_swing").size()))
	_check(main._load_sfx_pool("sfx_steel_clash").size() >= 15, "音效: 真实刀剑相击池 >=15 个采样", str(main._load_sfx_pool("sfx_steel_clash").size()))

	# 2) 拳脚第一拳前摇（不可瞬间扣血，0.14~0.30s 内命中）+ 拳脚不出剑气
	main.hero.position = Vector3(0.0, 0.0, 0.0)
	main.hero._vel = Vector3.ZERO
	main.hero.atk_t = 0.0
	main.hero.action_lock = 0.0
	var d1 = await _place_dummy(Vector3(1.0, 0.0, 0.0), 1.9)
	main.aim_override = d1.position
	await _wait(0.05)
	main.hero.atk_t = 0.0
	main.hero.action_lock = 0.0
	var hp0: float = d1.hp
	main.hitstop_t = 0.0
	main.slowmo_t = 0.0
	var prev_idx: int = main.hero.atk_idx
	_set_action("attack", true)
	await process_frame
	_set_action("attack", false)
	if main.hero.atk_idx == prev_idx:
		await process_frame
	var gt0: float = main.game_time
	var hp_early: float = d1.hp
	var t_hit := -1.0
	while main.game_time - gt0 < 1.2:
		if d1.hp < hp0 - 0.5:
			t_hit = main.game_time - gt0
			break
		await process_frame
	_check(hp_early >= hp0 - 0.01, "拳脚节奏: 按下瞬间处于前摇未立即结算", "hp0=%.1f hp_early=%.1f" % [hp0, hp_early])
	_check(t_hit >= 0.12 and t_hit <= 0.34, "拳脚节奏: 第一拳命中帧在 0.12~0.34s 窗口（可看清出拳）", "t_hit=%.3fs" % t_hit)
	await _shot("p6_fist_impact")
	await _wait(0.65)
	_check(main.hero.sword_charge >= 0, "拳脚后状态正常", str(main.hero.sword_charge))
	var qi_fist := 0
	for s in main.shots:
		if s.kind == "sword_qi":
			qi_fist += 1
	_check(qi_fist == 0, "拳脚: 拳脚阶段绝不产生剑气", str(qi_fist))

	# 3) 拔剑 + 剑招前摇/命中分离（Attack1 0.35s 命中，Attack2 0.21s 命中）
	main.hero.sword_charge = 3
	main.hero.atk_t = 0.0
	main.hero.action_lock = 0.0
	await _tap_action("sword_draw", 2)
	await _wait(0.6)
	_check(main.hero.sword_mesh.visible and main.hero.sword_stance_t > 0.0, "拔剑: 剑已出鞘", "stance=%.2f" % main.hero.sword_stance_t)

	main.hero.position = Vector3(0.0, 0.0, 0.0)
	main.hero._vel = Vector3.ZERO
	main.hero.atk_t = 0.0
	main.hero.action_lock = 0.0
	d1 = await _place_dummy(Vector3(1.0, 0.0, 0.0), 2.2)
	main.aim_override = d1.position
	await _wait(0.06)
	main.hero.atk_t = 0.0
	main.hero.action_lock = 0.0
	hp0 = d1.hp
	main.hitstop_t = 0.0
	main.slowmo_t = 0.0
	prev_idx = main.hero.atk_idx
	_set_action("attack", true)
	await process_frame
	_set_action("attack", false)
	if main.hero.atk_idx == prev_idx:
		await process_frame
	gt0 = main.game_time
	while main.game_time - gt0 < 0.12:
		await process_frame
	hp_early = d1.hp
	var anim_mid: String = main.hero.cur_anim
	t_hit = -1.0
	while main.game_time - gt0 < 1.5:
		if d1.hp < hp0 - 0.5:
			t_hit = main.game_time - gt0
			break
		await process_frame
	_check(hp_early >= hp0 - 0.01 and anim_mid == "Attack1", "剑招前摇: 斜劈前摇期（约0.13s）未结算伤害且播放 Attack1", "anim=%s hp=%.1f->%.1f" % [anim_mid, hp0, hp_early])
	_check(t_hit >= 0.26 and t_hit <= 0.50, "剑招命中: 斜劈命中帧在 0.26~0.50s 窗口（看清招式）", "t_hit=%.3fs" % t_hit)
	await _shot("p6_sword_slash_impact")
	await _wait(0.55)
	var qi_sword := 0
	for s in main.shots:
		if s.kind == "sword_qi":
			qi_sword += 1
	_check(qi_sword > 0, "剑招: 落刀后剑气仍在飞行（未被吞）", str(qi_sword))

	# 第二段反撩前摇验证（手动重置硬直模拟连击窗口）
	for e in main.enemies:
		if is_instance_valid(e) and e != d1:
			e.position = Vector3(0.0, 0.0, 55.0)
	main.hero.atk_t = 0.0
	main.hero.action_lock = 0.0
	main.hero._hit_t = 0.0
	main.aim_override = d1.position
	hp0 = d1.hp
	main.hitstop_t = 0.0
	main.slowmo_t = 0.0
	prev_idx = main.hero.atk_idx
	_set_action("attack", true)
	await process_frame
	_set_action("attack", false)
	if main.hero.atk_idx == prev_idx:
		await process_frame
	gt0 = main.game_time
	_check(main.hero.atk_idx != prev_idx, "剑连招: 第二段索引递增", str(main.hero.atk_idx))
	while main.game_time - gt0 < 0.08:
		await process_frame
	hp_early = d1.hp
	t_hit = -1.0
	while main.game_time - gt0 < 1.2:
		if d1.hp < hp0 - 0.5:
			t_hit = main.game_time - gt0
			break
		await process_frame
	_check(hp_early >= hp0 - 0.01, "反撩节奏: 反撩不再按下瞬间 t=0 出伤，有 0.08s+ 前摇", "hp_early=%.1f hp0=%.1f" % [hp_early, hp0])
	_check(t_hit >= 0.12 and t_hit <= 0.36, "反撩命中: 反撩在 0.12~0.36s 窗口内命中", "t_hit=%.3fs" % t_hit)
	await _wait(0.7)

	# 4) 朝向状态机：向屏幕右方移动但鼠标指向屏幕左方 → 身体必须转向移动方向（不滑步）
	_release_moves()
	main.hero.position = Vector3(0.0, 0.0, 0.0)
	main.hero._vel = Vector3.ZERO
	main.hero.action_lock = 0.0
	main.hero._hit_t = 0.0
	main.hero.sword_stance_t = 0.0
	await process_frame
	var cam: Camera3D = main.cam
	var right: Vector3 = cam.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	main.aim_override = main.hero.position - right * 8.0  # 鼠标在左
	_steer_vec(right)  # 身体向右跑
	var p_start: Vector3 = main.hero.position
	await _wait(0.75)
	var disp: Vector3 = main.hero.position - p_start
	disp.y = 0.0
	_release_moves()
	var face_angle_deg := rad_to_deg(acos(clampf(main.hero.face_dir.normalized().dot(disp.normalized()), -1.0, 1.0))) if disp.length() > 0.05 else 999.0
	_check(disp.length() > 2.0, "移动降速: 0.75s 奔跑位移适中不漂移（>2m）", "disp=%.2fm" % disp.length())
	_check(face_angle_deg < 25.0, "去滑步: 身体朝向面朝移动方向（与位移夹角 < 25°，鼠标在反方向也不倒走）", "angle=%.1f deg disp=%.2fm" % [face_angle_deg, disp.length()])
	# 步速同步：恢复移动并读取 _anim_speed 与地面速率比
	_steer_vec(right)
	await _wait(0.4)
	var spd: float = main.hero._vel.length()
	_release_moves()
	print("LOCO state: anim=", main.hero.cur_anim, " spd=", spd, " anim_speed=", main.hero._anim_speed, " ratio=", spd / maxf(0.01, main.hero.NAT_RUN))
	if main.hero.cur_anim == "Run":
		_check(absf(main.hero._anim_speed - spd / main.hero.NAT_RUN) < 0.06, "步速匹配: Run 动画速率 == 实际地速 / 自然步速（脚不打滑）", "anim_sp=%.3f expect=%.3f spd=%.3f" % [main.hero._anim_speed, spd / main.hero.NAT_RUN, spd])

	# 5) 闪避距离收到 3.6m 左右
	await _wait(0.5)
	main.hero.dash_t = 0.0
	main.hero.action_lock = 0.0
	main.hero.position = Vector3(0.0, 0.0, 0.0)
	_steer_vec(right)
	await process_frame
	var dp0: Vector3 = main.hero.position
	await _tap_action("dash", 2)
	_release_moves()
	await _wait(0.38)
	var ddist: float = main.hero.position.distance_to(dp0)
	_check(ddist > 2.8 and ddist < 4.4, "御风步: 闪避收短至 3.6m 左右不再 6.4m 瞬移（且 >2.5m 满足 smoke）", "dist=%.2fm" % ddist)

	print("P6 PROBE RESULT passes=%d fails=%d" % [passes, fails])
	quit(1 if fails > 0 else 0)
