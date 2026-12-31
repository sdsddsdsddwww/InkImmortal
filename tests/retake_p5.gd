extends SceneTree
## 补拍 4 张干净成品图：无遮挡剑冢入口、EDGEFLUX 3D 刀光剑招、干净秘境宝箱、无横幅 Boss 风压。

var main


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	call_deferred("_run")


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://docs/shots/") + "/" + name + ".png")
	print("RETAKEN ", name)


func _clean_draft() -> void:
	if main.state == "draft":
		main.ui.card_chosen.emit(0)
		await _wait(0.1)
	main.pending_drafts = 0


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _wait(1.6)

	# 1. 无遮挡剑冢秘境入口（正等在门内，横幅散尽）
	main._enter_hub()
	await _wait(0.5)
	main.hero.position = Vector3(8.4, 0.0, -4.8)
	main.hero.face_dir = Vector3(0, 0, -1)
	await _wait(3.2)
	print("PORTAL CHECK nearest=", main.nearest_hub)
	await _shot("p5_hub_portal_sword")

	# 2. 干净的 EDGEFLUX 3D 刀光剑招（Attack1 起势帧，避开火环/灵技残留）
	main._start_run()
	await _wait(0.8)
	main.wave_active = false
	main.wave_spawns.clear()
	main._clear_run()
	main.wave_active = false
	if main.pet != null:
		main.pet.visible = false
	main.hero.invuln_t = 99999.0
	main.hero.position = Vector3(-1.0, 0.0, 2.5)
	main.hero.face_dir = Vector3(0.35, 0.0, -1.0).normalized()
	main.hero.rotation = Vector3(0, atan2(main.hero.face_dir.x, main.hero.face_dir.z), 0)
	main.hero._set_sword_in_hand(true)
	main.hero.sword_stance_t = 10.0
	main.hero.atk_idx = 0
	main.hero.action_lock = 0.0
	# 清掉环境常驻闪电符箓残留
	main.gh.clear_all()
	await _wait(0.2)
	# 用一组干净的三刀流：白虎第二段扫斩动作 + EDGEFLUX 3D 弯月刀光（展示纯刀光与动作体态）
	main.hero.play_action("U_Sword_RegB", 0.45, 1.9)
	main.hero._cloth_kick(-main.hero.face_dir * 2.6 + Vector3(0, 1.0, 0) + main.hero.face_dir.cross(Vector3.UP) * -1.4)
	await _frames(4)
	main.gh.slash(main.hero.position + Vector3(0, 1.08, 0), main.hero.face_dir, 3.5, 136.0, -24.0, Color(0.62, 0.92, 1.0), 0.36, false, false)
	await _frames(5)
	await _shot("p5_sword_3d_slash_cloth")

	# 3. 干净秘境宝箱（正常终结伤害，无巨型测试数字，先清拾取物防顿悟）
	main.enter_secret_realm("swordtomb")
	main.hero.invuln_t = 99999.0
	await _wait(1.6)
	# 直接把秘境剩余队列与当前怪用精确 HP 伤害清空
	main.wave_spawns.clear()
	main.wave_spawn_idx = 999
	for e in main.enemies.duplicate():
		if is_instance_valid(e) and not e.dead:
			var h: float = e.hp + 1.0
			main.damage_enemy(e, h, {"kind": "slash", "hit_vfx": "slash"})
	await _wait(0.15)
	await _clean_draft()
	await _frames(10)
	print("CLEAR STATE state=", main.state, " secret_biome=", main.secret_biome, " wave_clearing=", main.wave_clearing)
	await _shot("p5_secret_clear_treasure")

	# 4. 干净 Boss 砸地风压（等 Boss 登场横幅完全消散后再砸）
	main._enter_hub()
	await _wait(0.3)
	main._start_run()
	await _wait(0.8)
	main.wave_active = false
	main.wave_spawns.clear()
	main._clear_run()
	main.wave_active = false
	main.hero.invuln_t = 99999.0
	main.hero.position = Vector3(0.6, 0.0, 3.6)
	main.hero.face_dir = Vector3(0, 0, -1)
	main.hero.rotation = Vector3(0, PI, 0)
	main.hero._set_sword_in_hand(false)
	var boss = main.spawn_enemy("boss", Vector3(0.0, 0.0, -1.2), {})
	boss.attack_cd = 999.0
	boss.summon_flags = [true, true]
	
	await _wait(3.5)
	if main.state == "draft":
		main.ui.card_chosen.emit(0)
		await _wait(0.15)
	for r in main.hero.cloth:
		r.extra = Vector3.ZERO
	boss.state = "slam_tel"
	boss.state_t = 0.04
	boss.state_dur = 0.6
	await _frames(7)
	await _shot("p5_boss_slam_wind")

	quit(0)
