extends SceneTree
## 单独验证妖将砸地风压掀动披帛（无修为珠升级干扰）。

var main


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	call_deferred("_run")


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://docs/shots/") + "/" + name + ".png")


func _mag() -> float:
	var m := 0.0
	for r in main.hero.cloth:
		m = maxf(m, r.extra.length())
	return m


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _wait(1.6)
	main._start_run()
	await _wait(0.8)
	main.wave_active = false
	for e in main.enemies.duplicate():
		e.queue_free()
		main.enemies.erase(e)
	for p in main.pickups.duplicate():
		p.queue_free()
		main.pickups.erase(p)
	main.hero.position = Vector3(0, 0, 3.4)
	main.hero.face_dir = Vector3(0, 0, -1)
	main.hero.rotation = Vector3(0, PI, 0)
	main.hero.invuln_t = 99999.0
	var boss = main.spawn_enemy("boss", Vector3(0, 0, -1.0), {})
	boss.attack_cd = 999.0
	await _wait(0.5)
	for r in main.hero.cloth:
		r.extra = Vector3.ZERO
	boss.state = "slam_tel"
	boss.state_t = 0.03
	boss.state_dur = 0.6
	var peak := 0.0
	for k in 8:
		await process_frame
		peak = maxf(peak, _mag())
	print("BOSS SLAM PEAK EXTRA=", peak, " boss_state=", boss.state)
	await _shot("p5_boss_slam_wind")
	if peak > 80.0:
		print("BOSS_SLAM_CLOTH_OK")
	else:
		print("BOSS_SLAM_CLOTH_FAIL")
	quit(0)
