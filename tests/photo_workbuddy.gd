extends SceneTree
## WorkBuddy《九泉引灯录》模型入游戏 · 实机抓图（真人可跑的真渲染路径）
## godot --path E:\GODOT\InkImmortal --script res://tests/photo_workbuddy.gd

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
	img.save_png(out_dir + "/wb_" + nm + ".png")
	print("WB_SHOT  ", nm)


func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	await _wait(1.6)
	await _shot("00_menu_yunyi")
	main._on_skin_pressed()
	await _wait(0.4)
	await _shot("01_menu_yanzhao")
	if main.hero_skin != "yanzhao":
		print("WB_ERR skin not switched")
	var miss: Array = []
	for nm in ["Idle", "Walk", "Run", "Meditate", "Punch1", "Punch2", "Kick3", "DrawSword", "Sheathe", "Attack1", "Attack2", "Attack3", "Cast", "Dash", "Hit", "Death", "Victory"]:
		if not main.hero.anim.has_animation(nm):
			miss.append(nm)
	print("WB_ANIM_MISSING ", miss, " sword_mesh=", main.hero.sword_mesh != null, " sheath=", main.hero.sheath_mesh != null, " hand_bone=", main.hero._hand_bone)
	# 进入山门
	main.ui.start_pressed.emit()
	await _wait(0.4)
	for i in 3:
		var _btns: Array = main.ui.dialog_buttons.get_children()
		if _btns.size() > 0:
			(_btns[0] as Button).pressed.emit()
		await _wait(0.25)
		if main.state == "hub":
			break
	await _wait(0.8)
	print("WB_STATE ", main.state, " skin=", main.hero.skin, " model=", main.hero.model.name if main.hero.model != null else "null", " anim=", main.hero.cur_anim)
	main.hero.position = Vector3(0.0, 0.0, -9.6)
	main.hero.face_dir = Vector3(0.0, 0.0, -1.0)
	await _wait(1.2)
	await _shot("02_hub_yanzhao")
	# 走两步看动作
	main.hero.anim.speed_scale = 1.0
	main.hero.play_loop("Walk", 0.0)
	await _wait(0.5)
	await _shot("03_hub_yanzhao_walk")
	# 四套战斗场景的 WorkBuddy 远景
	for bn in ["bagua", "bamboo", "palace"]:
		main.arena.build_arena(bn)
		main.hero.position = Vector3(0.0, 0.0, -9.0)
		main.hero.face_dir = Vector3(0.0, 0.0, -1.0)
		main.hero.play_loop("Idle", 0.0)
		await _wait(1.0)
		await _shot("04_arena_" + bn)
	print("WB_PHOTO_DONE")
	quit(0)