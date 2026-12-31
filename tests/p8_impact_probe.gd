extends SceneTree
## P8 专项验证：敌人骨骼动画接入、贴地步态/招式、打击感强化、受击白闪与打断、尸体抛飞与清理。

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
		main.hitstop_t = 0.0
		main.slowmo_t = 0.0
		await process_frame


func _shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(shots_dir + "/" + name + ".png")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var save_abs: String = ProjectSettings.globalize_path("user://save.cfg")
	if FileAccess.file_exists(save_abs):
		DirAccess.remove_absolute(save_abs)
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	await _wait(1.2)
	main._start_run()
	await _wait(1.0)
	_check(main.state == "playing", "P8: 已进入战斗", "state=" + str(main.state))
	if main.pet != null:
		main.pet.atk_t = 999.0
		main.pet.ult_t = 999.0
	main.hero.invuln_t = 9999.0

	# 把初始波次妖物挪远并冻结，避免干扰特写与定位
	for e in main.enemies:
		if is_instance_valid(e):
			e.position = Vector3(40, 0, 40)
			e.stun_t = 99.0
			e.speed = 0.0

	var hero_pos := Vector3(0.0, 0.0, 0.0)
	main.hero.position = hero_pos
	main.hero._vel = Vector3.ZERO

	# 1) 骨骼模型与动画轨验证
	var w1 = main.spawn_enemy("wolf", Vector3(2.6, 0, -1.4), {})
	var w2 = main.spawn_enemy("wolf", Vector3(3.2, 0, 0.6), {})
	var w3 = main.spawn_enemy("wolf", Vector3(2.4, 0, 2.2), {})
	var p1 = main.spawn_enemy("puppet", Vector3(-3.0, 0, -1.2), {})
	var b1 = main.spawn_enemy("boss", Vector3(0.0, 0, -5.5), {})
	await _wait(0.15)
	for w in [w1, w2, w3, p1, b1]:
		if w != null and is_instance_valid(w):
			w.face_dir = (main.hero.position - w.position).normalized()
	_check(w1.anim != null and w1.anim.has_animation("Run") and w1.anim.has_animation("Attack") and w1.anim.has_animation("Death"), "模型: 妖狼已换骨骼模型且含 Run/Attack/Death")
	_check(p1.anim != null and p1.anim.has_animation("Attack") and p1.anim.has_animation("Hit"), "模型: 纸傀儡已换骨骼模型且含 Attack/Hit")
	_check(b1.anim != null and b1.anim.has_animation("Heavy") and b1.anim.has_animation("Charge") and b1.anim.has_animation("Cast"), "模型: 墨甲妖将已换骨骼模型且含 Heavy/Charge/Cast")

	# 2) 实拍：三匹狼 gallop 奔跑姿态（停帧在腾空伸展相位）
	var wolves = [w1, w2, w3]
	for i in range(wolves.size()):
		var w = wolves[i]
		w.state = "chase"
		w.face_dir = Vector3(0.2, 0, 1.0).normalized()
		w.rotation.y = atan2(w.face_dir.x, w.face_dir.z)
		w._play_clip("Run", 0.05, 1.0, true)
		w.anim.seek(0.16 + i * 0.04, true)
		w.anim.speed_scale = 0.0
		w.model.rotation.x = 0.0
		w.model.rotation.z = 0.0
	await process_frame
	await process_frame
	await _shot("p8_wolf_run")
	for w in wolves:
		w.anim.speed_scale = 1.0

	# 傀儡突刺命中帧姿态
	p1.state = "recover"
	p1.state_t = 0.4
	p1._play_clip("Attack", 0.02, 1.0, true)
	p1.anim.seek(0.56, true)
	p1.anim.speed_scale = 0.0
	await process_frame
	await _shot("p8_puppet_thrust")
	p1.anim.speed_scale = 1.0

	# 妖将 Heavy 高举过顶与砸地命中姿态
	b1._play_clip("Heavy", 0.02, 1.0, true)
	b1.anim.seek(0.68, true)
	b1.anim.speed_scale = 0.0
	b1.model.rotation.x = 0.0
	b1.model.rotation.z = 0.0
	await process_frame
	await _shot("p8_boss_slam_windup")
	b1.anim.seek(0.78, true)
	await process_frame
	await _shot("p8_boss_slam_impact")
	b1.anim.speed_scale = 1.0

	# 3) 受击硬直打断 + 白闪 + 击退 + 顿帧骨骼冻结
	main.hero.position = Vector3(0, 0, 0)
	for w in wolves:
		w.position = Vector3(2.2, 0, -0.4 + (w1.position.y))
	var test_w = wolves[0]
	test_w.position = Vector3(1.85, 0, 0.0)
	test_w.stun_t = 0.0
	test_w.state = "windup"
	test_w.state_dur = 0.4
	test_w.state_t = 0.35
	test_w.hp = 500.0
	test_w.hp_max = 500.0
	main.damage_enemy(test_w, 12.0, {"dir": Vector3.RIGHT, "knock": 6.5, "kind": "fist", "hit_vfx": "fist"})
	_check(test_w.stun_t >= 0.12 and test_w.state == "chase", "受击: 普攻硬直打断妖狼前摇并复位为追击态", "stun=%.2f state=%s" % [test_w.stun_t, test_w.state])
	_check(test_w.flash_mat != null and test_w.flash_mat.albedo_color.a > 0.6, "受击: 实心白模爆闪 alpha 生效", "a=%.2f" % (test_w.flash_mat.albedo_color.a if test_w.flash_mat != null else -1.0))
	_check(test_w.knock.length() > 4.0 and test_w.cur_anim == "Hit", "受击: 强击退速度 + 骨骼播放 Hit 受击动作", "knock=%.2f anim=%s" % [test_w.knock.length(), test_w.cur_anim])

	main.hitstop(0.2)
	await process_frame
	await process_frame
	_check(test_w.anim.speed_scale == 0.0, "顿帧: hitstop 期间敌人骨骼动画 speed_scale=0 完全冻结")
	main.hitstop_t = 0.0
	await process_frame
	await process_frame

	# 4) Boss 不被普通拳硬控但有震身微退反馈
	b1.stun_t = 0.0
	b1.state = "chase"
	main.damage_enemy(b1, 10.0, {"dir": Vector3.FORWARD, "knock": 5.0, "kind": "fist", "hit_vfx": "fist"})
	_check(b1.stun_t == 0.0 and b1._boss_recoil_t > 0.0, "Boss: 普通拳脚不打断 Boss 硬直但触发受击震身", "stun=%.2f recoil=%.2f" % [b1.stun_t, b1._boss_recoil_t])

	# 5) 软锁敌 + 突进贴身：目标在侧前方 2.7m 偏角约 26° 处，鼠标却指向正右偏外，一拳应自动贴向目标并命中
	for w in wolves:
		w.position = Vector3(20, 0, 20 + wolves.find(w) * 2.0)
		w.stun_t = 99.0
	var target = main.spawn_enemy("wolf", Vector3(2.55, 0, -1.05), {})
	target.hp = 800.0
	target.hp_max = 800.0
	target.stun_t = 99.0  # 固定靶测量主角突进位移与磁吸角度
	await _wait(0.05)
	main.hero.position = Vector3(0, 0, 0)
	main.hero._vel = Vector3.ZERO
	main.hero.atk_t = 0.0
	main.hero.action_lock = 0.0
	main.hero.atk_idx = 0
	main.aim_override = Vector3(4.0, 0.0, 0.0)  # 鼠标瞄准正右 +X（目标在右上方约 22° 偏离处）
	await _wait(0.06)
	main.hero.atk_t = 0.0
	main.hero.action_lock = 0.0
	var hp0: float = target.hp
	# 停掉目标击退：把 knock 断言位移换算为主角与目标的初始距离差
	main.hero._cast_fist_combo()
	var p_start: Vector3 = main.hero.position
	await _wait(0.45)
	var closed: float = p_start.distance_to(Vector3(2.55, 0, -1.05)) - main.hero.position.distance_to(Vector3(2.55, 0, -1.05))
	_check(target.hp < hp0 - 0.5, "磁吸: 鼠标偏角约22°时出拳自动吸附命中附近目标", "hp %.1f->%.1f" % [hp0, target.hp])
	_check(closed > 0.35, "突进: 拳脚垫步贴身向目标推进了距离（非原地滑拳）", "closed=%.2fm" % closed)
	main.aim_override = null
	main.hitstop_t = 0.0
	main.slowmo_t = 0.0

	# 6) 实拍拳拳到肉瞬间（白闪+火星+顿帧冲击环）
	main.hitstop_t = 0.0
	for e in main.enemies:
		if is_instance_valid(e) and e != target:
			e.position = Vector3(30, 0, 30)
	main.hero.position = Vector3(0, 0, 0)
	main.hero.face_dir = Vector3(1, 0, 0)
	main.hero.atk_idx = 2
	target.position = Vector3(1.8, 0, 0.0)
	target.face_dir = Vector3(-1, 0, 0)
	target.rotation.y = atan2(-1.0, 0.0)
	await _wait(0.06)
	main.hero._cast_fist_combo()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 900:
		if target.hp < 790.0:
			break
		await process_frame
	target.hit_flash = 0.18
	target.tick(0.016)
	await process_frame
	await _shot("p8_fist_impact")

	# 7) 尸体抛飞留存与自动消散
	var cw = main.spawn_enemy("wolf", Vector3(-2.0, 0, 1.2), {})
	cw.hp = 20.0
	cw.hp_max = 20.0
	await _wait(0.08)
	var c_start: Vector3 = cw.position
	main.damage_enemy(cw, 999.0, {"dir": Vector3(-1, 0, 0.25).normalized(), "knock": 9.0, "kind": "fist", "fist": true, "hit_vfx": "fist"})
	_check(is_instance_valid(cw) and cw.dead and not main.enemies.has(cw), "尸体: 击杀瞬间不再蒸发（节点保留、脱离存活列表）")
	await _wait(0.75)
	_check(is_instance_valid(cw) and cw.position.distance_to(c_start) > 0.6, "尸体: 尸体沿击打方向抛飞滑退并倒地", "moved=%.2f" % (cw.position.distance_to(c_start) if is_instance_valid(cw) else -1.0))
	await _shot("p8_corpse_fall")
	await _wait(1.2)
	_check(not is_instance_valid(cw), "尸体: 停留消散后自动释放，不残留内存与节点")

	# Boss 伏诛尸体也要留存播完倒地（不立刻 queue_free）
	main.hitstop_t = 0.0
	main.slowmo_t = 0.0
	main.damage_enemy(b1, 999999.0, {"dir": Vector3(0.6, 0, -0.8).normalized(), "knock": 8.0, "kind": "fist", "fist": true})
	_check(is_instance_valid(b1) and b1.dead, "Boss尸体: 妖将伏诛后尸体保留播放倒地", "valid=%s dead=%s" % [str(is_instance_valid(b1)), str(b1.dead if is_instance_valid(b1) else true)])
	main.hitstop_t = 0.0
	main.slowmo_t = 0.0
	await _wait(1.3)
	await _shot("p8_boss_corpse")

	print("P8 PROBE RESULT passes=%d fails=%d" % [passes, fails])
	quit(0 if fails == 0 else 1)
