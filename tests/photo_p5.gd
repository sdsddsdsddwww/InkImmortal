extends SceneTree
## P5 实机验收 v2：高血木偶靶（避免打死掉修为弹顿悟遮挡画面）+ 全动作/特效/秘境闭环验收。
## 运行：godot --path E:\GODOT\InkImmortal --script res://tests/photo_p5.gd

var main
var out_dir := ""
var fails: Array = []


func _initialize() -> void:
	out_dir = ProjectSettings.globalize_path("res://docs/shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.size = Vector2i(1280, 720)
	call_deferred("_run")


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(out_dir + "/" + name + ".png")
	print("SHOT  ", name, "  fps=", Engine.get_frames_per_second())


func _check(cond: bool, label: String) -> void:
	if cond:
		print("PASS  ", label)
	else:
		fails.append(label)
		print("FAIL  ", label)


func _clean_draft() -> void:
	if main.state == "draft":
		main.ui.card_chosen.emit(0)
		await _wait(0.08)
	if main.state == "draft":
		main.pending_drafts = 0
		main.draft_cards.clear()
		main.state = "playing"
		main.ui.hide_draft()
		main.hero.input_enabled = true


func _dummies(n: int) -> void:
	for i in n:
		var a := -0.75 + float(i) * 0.34
		var p: Vector3 = main.hero.position + Vector3(sin(a), 0, -cos(a)) * (2.5 + 0.4 * float(i % 2))
		var e = main.spawn_enemy("puppet" if i % 2 == 0 else "wolf", p, {})
		e.hp = 999999.0
		e.hp_max = 999999.0


func _kill_all() -> void:
	await _clean_draft()
	for e in main.enemies.duplicate():
		if is_instance_valid(e) and not e.dead:
			e.hp = 1.0
			main.damage_enemy(e, 99999999.0, {"kind": "test"})
	await _wait(0.12)
	await _clean_draft()


func _cloth_extra_mag() -> float:
	var m := 0.0
	for r in main.hero.cloth:
		if is_instance_valid(r):
			m = maxf(m, r.extra.length())
	return m


func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	await _wait(1.6)

	# ---- 1. 山门秘境传送点实景 ----
	main._enter_hub()
	await _wait(0.6)
	main.hero.position = Vector3(10.4, 0.0, -4.0)
	await _wait(1.2)
	_check(str(main.nearest_hub) == "secret_sword", "hub secret_sword F-prompt active (nearest=%s)" % str(main.nearest_hub))
	await _shot("p5_hub_portal_sword")

	main.hero.position = Vector3(-10.4, 0.0, -4.0)
	await _wait(1.2)
	await _shot("p5_hub_portal_crypt")

	# ---- 2. 八卦玄台动作与特效特写 ----
	main._start_run()
	await _wait(1.0)
	main.hero.invuln_t = 99999.0
	main.wave_active = false
	await _kill_all()
	main.hero.position = Vector3(0, 0, 1.5)
	main.hero.face_dir = Vector3(0, 0, -1)
	main.hero.rotation = Vector3(0, PI, 0)
	_dummies(5)
	await _wait(0.4)

	# 拳脚鞭腿 + 披帛甩动
	main.hero.atk_idx = 2
	main.hero.action_lock = 0.0
	var base_k: float = _cloth_extra_mag()
	main.hero._cast_fist_combo()
	var kick_k: float = _cloth_extra_mag()
	_check(kick_k > base_k + 60.0, "fist kick cloth impulse boosted (%.1f -> %.1f)" % [base_k, kick_k])
	await _frames(7)
	await _shot("p5_fist_kick_cloth")
	await _wait(0.5)
	await _clean_draft()

	# 徒手重击 U_Melee_Hook
	main.hero.action_lock = 0.0
	main.hero.heavy_t = 0.0
	main.hero._cast_heavy_strike()
	await _frames(10)
	await _shot("p5_heavy_fist_hook")
	_check(main.hero.cur_anim == "U_Melee_Hook", "heavy fist uses U_Melee_Hook (cur=%s)" % str(main.hero.cur_anim))
	await _wait(0.45)
	await _clean_draft()

	# C 格挡 U_Sword_Block
	main.hero.action_lock = 0.0
	main.hero.parry_t = 0.0
	main.hero._cast_parry()
	await _frames(6)
	await _shot("p5_parry_guard")
	_check(main.hero.cur_anim == "U_Sword_Block", "parry uses U_Sword_Block")
	await _wait(0.45)
	await _clean_draft()

	# Space 徒手翻滚 U_Roll
	main.hero.action_lock = 0.0
	main.hero.dash_t = 0.0
	main.hero._cast_dash(Vector3(0.7, 0.0, -0.7).normalized())
	await _frames(8)
	await _shot("p5_dash_roll")
	_check(main.hero.cur_anim == "U_Roll", "unarmed dash uses U_Roll")
	await _wait(0.5)
	main.hero.position = Vector3(0, 0, 1.5)
	main.hero.face_dir = Vector3(0, 0, -1)

	# Q 天雷 U_Throw + ARCFLUX 分叉雷（保持 Q 指向鼠标或最近敌人）
	main.hero.action_lock = 0.0
	main.hero.thunder_t = 0.0
	main.hero._cast_thunder()
	await _frames(6)
	await _shot("p5_thunder_cast_throw")
	await _wait(0.45)
	await _shot("p5_thunder_arcflux_strike")
	await _wait(0.6)
	await _clean_draft()

	# 拔剑：Attack1 + EDGEFLUX 3D 刀光 + 披帛
	main.hero._set_sword_in_hand(true)
	main.hero.sword_stance_t = 12.0
	main.hero.atk_idx = 0
	main.hero.action_lock = 0.0
	main.hero._cast_sword_combo()
	await _frames(9)
	await _shot("p5_sword_3d_slash_cloth")
	_check(main.hero.cur_anim == "Attack1" or main.hero.atk_idx >= 1, "sword combo1 unchanged")
	await _wait(0.55)
	await _clean_draft()

	# 持剑重击 U_Sword_Heavy 十字裂空斩
	main.hero.action_lock = 0.0
	main.hero.heavy_t = 0.0
	main.hero._cast_heavy_strike()
	await _frames(15)
	await _shot("p5_sword_heavy_cross")
	_check(main.hero.cur_anim == "U_Sword_Heavy", "sword heavy uses U_Sword_Heavy (cur=%s)" % str(main.hero.cur_anim))
	await _wait(0.6)
	await _clean_draft()

	# ---- 3. 五大墨宝专属动作与特效 ----
	main.hero._set_sword_in_hand(false)
	main.hero.position = Vector3(0, 0, 2.0)
	main.hero.face_dir = Vector3(0, 0, -1)
	main.hero.action_lock = 0.0

	main._cast_zhuque(1)
	_check(main.hero.anim.get_current_animation() == "U_Spell_Shoot", "zhuque starts U_Spell_Shoot immediately")
	await _frames(10)
	await _shot("p5_relic_zhuque_ring")
	await _wait(0.65)
	await _clean_draft()

	main.hero.action_lock = 0.0
	main._cast_baihu(1)
	await _frames(15)
	await _shot("p5_relic_baihu_3slashes")
	await _wait(1.2)
	await _clean_draft()

	main.hero.action_lock = 0.0
	main._cast_qingmu(1)
	_check(main.hero.anim.get_current_animation() == "U_Spell_Enter", "qingmu starts U_Spell_Enter")
	await _frames(14)
	await _shot("p5_relic_qingmu_seals")
	await _wait(0.65)
	await _clean_draft()

	main.hero.action_lock = 0.0
	main._cast_xuanming(1)
	_check(main.hero.anim.get_current_animation() == "U_Throw", "xuanming starts U_Throw")
	await _frames(16)
	await _shot("p5_relic_xuanming_ice")
	await _wait(0.65)
	await _clean_draft()

	main.hero.action_lock = 0.0
	main._cast_zhenyue(1)
	await _frames(25)
	_check(main.hero.anim.get_current_animation() == "U_Ninja_Land", "zhenyue landing uses U_Ninja_Land (cur=%s)" % str(main.hero.anim.get_current_animation()))
	await _shot("p5_relic_zhenyue_land")
	await _wait(0.7)
	await _clean_draft()

	# 服丹 U_Consume + 灵技 U_Interact
	main.hero.action_lock = 0.0
	main._apply_elixir(MoJing.ELIXIRS[0]["id"])
	_check(main.hero.anim.get_current_animation() == "U_Consume", "elixir starts U_Consume")
	await _frames(10)
	await _shot("p5_elixir_consume")
	await _wait(0.7)
	await _clean_draft()

	main.hero.action_lock = 0.0
	await _kill_all()
	main.hero.invuln_t = 99999.0
	main.hero.position = Vector3(0, 0, 2.0)
	main._sync_run_pet()
	if main.pet != null:
		main.pet.position = main.hero.position + Vector3(1.2, 0.4, -1.2)
		_dummies(2)
		await _wait(0.2)
		var ok_pet: bool = main.pet_cast_ult(main.pet)
		_check(ok_pet, "pet ult cast succeeded")
		await _frames(10)
		_check(main.hero.anim.get_current_animation() == "U_Interact", "pet ult uses U_Interact (cur=%s)" % str(main.hero.anim.get_current_animation()))
		await _shot("p5_pet_ult_channel")
		await _wait(0.6)

	# ---- 4. Boss 砸地布料风压验证 ----
	await _kill_all()
	var boss = main.spawn_enemy("boss", Vector3(0.0, 0.0, -1.0), {})
	main.hero.position = Vector3(0.0, 0.0, 3.2) # 站在 4.2m 处避开伤害，只受气浪风压
	main.hero.face_dir = Vector3(0, 0, -1)
	main.hero._vel = Vector3.ZERO
	main.state = "playing"
	await _wait(0.4)
	for r in main.hero.cloth:
		r.extra = Vector3.ZERO
	await _frames(1)
	for r in main.hero.cloth:
		r.extra = Vector3.ZERO
	var before_slam: float = _cloth_extra_mag()
	boss.state = "slam_tel"
	boss.state_t = 0.04
	boss.state_dur = 0.5
	var after_slam: float = 0.0
	for k in 6:
		await process_frame
		after_slam = maxf(after_slam, _cloth_extra_mag())
	print("CLOTH boss slam extra before=%.1f after=%.1f state=%s boss_state=%s" % [before_slam, after_slam, main.state, boss.state])
	_check(after_slam > before_slam + 30.0, "boss slam wind pushes cloth hard (%.1f -> %.1f)" % [before_slam, after_slam])
	await _shot("p5_boss_slam_wind")
	if is_instance_valid(boss):
		boss.hp = 1.0
		main.damage_enemy(boss, 99999999.0, {"kind": "test"})
	await _wait(0.5)
	await _clean_draft()

	# ---- 5. 剑冢秘境：战斗 + 通关宝箱动作 + 自动归山 ----
	var lingshi_before: int = int(main.hub_state.get("lingshi", 0))
	main.enter_secret_realm("swordtomb")
	main.hero.invuln_t = 99999.0
	await _wait(2.6)
	_check(main.secret_active and main.arena.biome == "swordtomb", "entered swordtomb secret realm")
	await _shot("p5_swordtomb_overview")

	main.hero.position = Vector3(0, 0, 2.5)
	main.hero.face_dir = Vector3(0, 0, -1)
	main.hero._set_sword_in_hand(true)
	main.hero.sword_stance_t = 8.0
	main.hero.action_lock = 0.0
	main.hero._cast_sword_combo()
	await _frames(10)
	await _shot("p5_swordtomb_sword_slash")
	await _clean_draft()

	# 停止后续刷怪并清光当前所有敌人，触发 _wave_cleared → _secret_realm_cleared
	main.wave_spawns.clear()
	main.wave_spawn_idx = main.wave_spawns.size()
	for e in main.enemies.duplicate():
		if is_instance_valid(e) and not e.dead:
			e.hp = 1.0
			main.damage_enemy(e, 99999999.0, {"kind": "test"})
	await _wait(0.3)
	_check(int(main.hub_state.get("lingshi", 0)) >= lingshi_before + 50, "secret reward +50 lingshi banked (%d -> %d)" % [lingshi_before, int(main.hub_state.get("lingshi", 0))])
	await _frames(8)
	await _shot("p5_secret_clear_treasure")

	await _wait(2.5)
	_check(main.state == "hub" and not main.secret_active and main.arena.biome == "hub", "auto returned to HUB after secret clear (state=%s biome=%s)" % [main.state, main.arena.biome])
	await _shot("p5_after_secret_back_hub")

	# ---- 6. 黄泉陵墓秘境：古墓群 + 冰潮 ----
	main.enter_secret_realm("crypt")
	main.hero.invuln_t = 99999.0
	await _wait(2.6)
	_check(main.secret_active and main.arena.biome == "crypt", "entered crypt secret realm")
	await _shot("p5_crypt_overview")

	main.hero.position = Vector3(0, 0, 3.0)
	main.hero.face_dir = Vector3(0, 0, -1)
	main.hero.action_lock = 0.0
	main._cast_xuanming(1)
	await _frames(16)
	await _shot("p5_crypt_ice_clash")

	print("PHOTO_P5_DONE fails=", fails.size(), " list=", fails)
	quit(0)
