extends SceneTree
var stage: Node3D
var spawned: Array = []

func _initialize() -> void:
	call_deferred("_run")

func _wait(n: int) -> void:
	for i in range(n):
		await process_frame

func _clear_spawned() -> void:
	for n in spawned:
		if is_instance_valid(n):
			stage.remove_child(n)
			n.queue_free()
	spawned.clear()

func _shot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://docs/shots/" + name + ".png"))

func _place(model_file: String, pos: Vector3, clip: String, t: float, yaw_deg: float, sc: float = 1.0) -> Node3D:
	var ps: PackedScene = load("res://assets/models/" + model_file)
	var m: Node3D = ps.instantiate()
	m.position = pos
	m.rotation_degrees.y = yaw_deg
	m.scale = Vector3.ONE * sc
	stage.add_child(m)
	spawned.append(m)
	var a: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
	if a != null:
		var use_c := clip
		if not a.has_animation(use_c):
			for alt in ["Attack1", "Attack", "Heavy", "Cast", "Skill", "Idle"]:
				if a.has_animation(alt):
					use_c = alt
					break
		if a.has_animation(use_c):
			a.play(use_c, 0.0, 1.0)
			a.seek(t, true)
			a.pause()
	return m

func _run() -> void:
	var P9D = load("res://scripts/p9_data.gd")
	root.size = Vector2i(1600, 900)
	stage = Node3D.new()
	root.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.09, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.78)
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 30)
	floor_mi.mesh = pm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.16, 0.17, 0.22)
	fmat.roughness = 0.7
	floor_mi.material_override = fmat
	stage.add_child(floor_mi)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 28, 0)
	sun.light_energy = 2.0
	sun.shadow_enabled = true
	stage.add_child(sun)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 3.5, -3.5)
	fill.omni_range = 20.0
	fill.light_energy = 1.8
	stage.add_child(fill)
	var cam := Camera3D.new()
	cam.fov = 38
	stage.add_child(cam)
	cam.current = true

	var files := ["cyber_sword.glb", "cyber_mage.glb", "cyber_ferry.glb", "cyber_warrior.glb"]
	for i in range(4):
		_place(files[i], Vector3(-3.3 + i * 2.2, 0, 0), "Idle", 0.15 * i, 180.0)
	cam.position = Vector3(0, 2.4, -8.2)
	cam.look_at(Vector3(0, 1.0, 0), Vector3.UP)
	await _wait(4)
	await _shot("p9_heroes_idle")

	_clear_spawned()
	for i in range(4):
		_place(files[i], Vector3(-3.3 + i * 2.2, 0, 0), ["Attack1", "Attack1", "Attack1", "Heavy"][i], 0.45 if i != 3 else 0.72, 180.0)
	await _wait(4)
	await _shot("p9_heroes_action")

	_clear_spawned()
	var bkeys := ["knight", "reaver", "warden"]
	var bfiles := ["boss_knight_rig.glb", "boss_reaver_rig.glb", "boss_warden_rig.glb", "enemy_golem_rig.glb"]
	var bsc: Array = [float(P9D.BOSSES[bkeys[0]]["scale"]), float(P9D.BOSSES[bkeys[1]]["scale"]), float(P9D.BOSSES[bkeys[2]]["scale"]), 1.26]
	for i in range(4):
		_place(bfiles[i], Vector3(-4.6 + i * 3.1, 0, 0), "Idle", 0.2, 180.0, bsc[i])
	cam.position = Vector3(0, 2.8, -10.4)
	cam.look_at(Vector3(0, 1.35, 0), Vector3.UP)
	await _wait(4)
	await _shot("p9_bosses_idle")

	_clear_spawned()
	for i in range(4):
		_place(bfiles[i], Vector3(-4.6 + i * 3.1, 0, 0), ["Heavy", "Attack", "Cast", "Attack"][i], 0.68 if i == 0 else 0.56, 180.0, bsc[i])
	await _wait(4)
	await _shot("p9_bosses_action")
	print("P9 MODEL QA CLEAN SHOTS SAVED")
	quit(0)
