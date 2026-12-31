extends SceneTree
## 验收 GitHub VFX 库在 GL Compatibility 下的实机渲染效果 + UAL 新动作加载情况。
## godot --path E:\GODOT\InkImmortal --script res://tests/vfx_lib_probe.gd

const GhVfxScript = preload("res://scripts/vfx_lib/gh_vfx.gd")

var gh
var out_dir := "E:/GODOT/temp/vfxlib_shots"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for i in n:
		await process_frame


func _wait_sec(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(out_dir + "/" + nm + ".png")
	print("VFX_SHOT ", nm, " fps=", Engine.get_frames_per_second())


func _run() -> void:
	# 1. 模型动画检查
	for path in ["res://assets/models/hero_ml.glb", "res://assets/models/hero_ml_yz.glb"]:
		var ps: PackedScene = load(path)
		var inst: Node3D = ps.instantiate()
		var ap: AnimationPlayer = inst.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if ap == null:
			for ch in inst.find_children("*", "AnimationPlayer", true, false):
				ap = ch as AnimationPlayer
				break
		var names: PackedStringArray = ap.get_animation_list() if ap != null else PackedStringArray()
		var u_names: Array = []
		for n in names:
			if n.begins_with("U_"):
				u_names.append("%s(%.2fs)" % [n, ap.get_animation(n).length])
		print("HERO_ANIM_CHECK ", path, " total=", names.size(), " U_count=", u_names.size())
		print("HERO_U_LIST ", ", ".join(u_names))
		var ico: Node3D = inst.find_child("Icosphere", true, false) as Node3D
		if ico != null:
			var mi := ico as MeshInstance3D
			var mat: Material = mi.get_active_material(0) if mi != null else null
			print("ICOSPHERE_INFO visible=", ico.visible, " alpha=", mat.get("albedo_color") if mat != null else null, " transparency=", mat.get("transparency") if mat != null else null)
		inst.free()

	# 2. 搭一个 45° 暗色调测试台
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.04, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.48, 0.58)
	env.ambient_light_energy = 0.65
	env_node.environment = env
	root.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.4
	sun.rotation_degrees = Vector3(-52, 35, 0)
	root.add_child(sun)

	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.17, 0.16, 0.19)
	gm.roughness = 0.85
	ground.material_override = gm
	root.add_child(ground)

	var cam := Camera3D.new()
	cam.position = Vector3(9.5, 10.5, 11.5)
	cam.fov = 50.0
	root.add_child(cam)
	cam.look_at(Vector3(0, 0.8, 0), Vector3.UP)
	cam.make_current()
	root.size = Vector2i(1280, 720)

	gh = GhVfxScript.new()
	root.add_child(gh)
	gh.top_level = true
	await _wait_sec(0.4)

	# A. EDGEFLUX 3 连刀光（横斩/反斩/十字交叉）
	gh.slash(Vector3(-3.5, 1.1, 0), Vector3(0, 0, 1), 3.2, 135.0, 18.0, Color(0.55, 0.9, 1.0), 0.6, false, false)
	gh.slash(Vector3(0, 1.1, 0), Vector3(0, 0, 1), 3.2, 135.0, 32.0, Color(1.0, 0.35, 0.22), 0.6, true, false)
	gh.slash(Vector3(3.5, 1.2, 0), Vector3(0, 0, 1), 3.0, 150.0, 35.0, Color(0.75, 0.5, 1.0), 0.65, false, true)
	await _wait_sec(0.2)
	await _shot("01_edgeflux_slashes")

	# B. ARCFLUX 多道分叉雷 + 地面雷痕
	gh.bolt(Vector3(-3.5, 11, 0), Vector3(-3.5, 0, 0), Color(1.0, 0.85, 0.4), 0.22, 1.2, true)
	gh.bolt(Vector3(0, 11, -1), Vector3(0.4, 0, 0.5), Color(0.45, 0.85, 1.0), 0.26, 1.2, true)
	gh.bolt(Vector3(3.5, 11, 0), Vector3(3.2, 0, -0.3), Color(0.75, 0.55, 1.0), 0.2, 1.2, true)
	await _wait_sec(0.12)
	await _shot("02_arcflux_bolts")
	await _wait_sec(0.45)
	await _shot("03_arcflux_ground_scorch")

	# C. PYROLUX 朱雀火环 + Magic Cast 施法环
	gh.fire_ring(Vector3(-3.0, 0.0, 0), 4.2, Color(0.85, 0.14, 0.02), Color(1.0, 0.52, 0.1), 1.2)
	gh.cast_ring(Vector3(3.0, 1.4, 0), Color(0.45, 0.9, 0.65), 5.5, 0.9)
	gh.burst(Vector3(0, 1.6, 0), "twirl_02.png", Color(1.0, 0.85, 0.35), Color(0.8, 0.2, 0.3), 6.0, 1.1)
	await _wait_sec(0.35)
	await _shot("04_pyrolux_ring_magic_cast")

	# D. GLACILUX 冰刺 nova + 3D 符文法阵
	gh.ice_nova(Vector3(-3.0, 0, 0), 3.8, 3.0, Color(0.18, 0.48, 0.82), Color(0.45, 0.88, 1.0))
	gh.seal(Vector3(3.0, 0, 0), 3.4, Color(0.4, 0.95, 0.5), 3.0, 5, 0.6)
	gh.seal(Vector3(-3.0, 0, 0), 4.2, Color(0.45, 0.85, 1.0), 3.0, 4, -0.5)
	await _wait_sec(0.65)
	await _shot("05_glacilux_spikes_and_seals")
	gh.clear_all()
	print("VFX_PROBE_DONE")
	quit(0)
