extends SceneTree
var main
var shots_dir := ""

func _initialize() -> void:
	shots_dir = ProjectSettings.globalize_path("res://docs/shots")
	call_deferred("_run")

func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame

func _shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(shots_dir + "/" + name + ".png")

func _pose(e, clip: String, t: float, dir: Vector3) -> void:
	e.stun_t = 99.0
	e.state = "pose_hold"
	e.face_dir = dir.normalized()
	e.rotation.y = atan2(e.face_dir.x, e.face_dir.z)
	e.model.rotation = Vector3.ZERO
	e.anim.speed_scale = 1.0
	if e.anim.has_method("pause"):
		e.anim.pause()
	e.anim.play(clip, 0.0, 1.0)
	e.cur_anim = clip
	e.anim.seek(t, true)
	e.anim.pause()

func _run() -> void:
	root.size = Vector2i(1280, 720)
	var save_abs: String = ProjectSettings.globalize_path("user://save.cfg")
	if FileAccess.file_exists(save_abs):
		DirAccess.remove_absolute(save_abs)
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(1.2)
	main._start_run()
	await _wait(1.2)
	main.pet.visible = false
	main.ui.visible = false
	main.hero.invuln_t = 9999.0
	main.hero.position = Vector3(0, 0, 8.0)
	for e in main.enemies.duplicate():
		e.queue_free()
	main.enemies.clear()
	await _wait(0.1)

	# 狼奔跑侧面三连相（一只狼朝 +X 跑，相机 45° 斜俯视看侧面四肢摆动）
	var w = main.spawn_enemy("wolf", Vector3.ZERO, {})
	_pose(w, "Run", 0.10, Vector3(1, 0, 0))
	await _shot("qa_wolf_run_a")
	_pose(w, "Run", 0.36, Vector3(1, 0, 0))
	await _shot("qa_wolf_run_b")
	_pose(w, "Attack", 0.58, Vector3(1, 0, 0))
	await _shot("qa_wolf_bite")
	w.queue_free()
	main.enemies.erase(w)

	# 纸傀儡长枪突刺（朝 +X 平刺）
	var p = main.spawn_enemy("puppet", Vector3.ZERO, {})
	_pose(p, "Walk", 0.25, Vector3(1, 0, 0.2))
	await _shot("qa_puppet_walk")
	_pose(p, "Attack", 0.56, Vector3(1, 0, 0))
	await _shot("qa_puppet_thrust")
	_pose(p, "Death", 0.84, Vector3(1, 0, 0))
	await _shot("qa_puppet_death")
	p.queue_free()
	main.enemies.erase(p)

	# 墨甲妖将 Heavy 过顶 → 砸地 + Death
	var b = main.spawn_enemy("boss", Vector3.ZERO, {})
	_pose(b, "Idle", 0.2, Vector3(0.7, 0, 0.7))
	await _shot("qa_boss_idle")
	_pose(b, "Heavy", 0.68, Vector3(0.85, 0, 0.5))
	await _shot("qa_boss_overhead")
	_pose(b, "Heavy", 0.78, Vector3(0.85, 0, 0.5))
	await _shot("qa_boss_slam")
	_pose(b, "Death", 0.90, Vector3(1, 0, 0))
	await _shot("qa_boss_death")
	b.queue_free()

	print("PHOTO QA DONE")
	quit(0)
