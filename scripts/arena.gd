extends Node3D
class_name InkArena
## Builds the floating 八卦台 arena, 山门, bamboo, maple, lanterns, censers, rock, cloud sea,
## far ink mountains and ambient particles. Design source: docs/design/concept/arena_scene.png

const MODEL_DIR := "res://assets/models/"
const TEX := "res://assets/textures/"
const PLAY_RADIUS := 13.4

var _scenes: Dictionary = {}


func _scene(file: String) -> PackedScene:
	if not _scenes.has(file):
		_scenes[file] = load(MODEL_DIR + file)
	return _scenes[file]


func _place(file: String, pos: Vector3, rot_y: float = 0.0, s: float = 1.0) -> Node3D:
	var n: Node3D = _scene(file).instantiate()
	add_child(n)
	n.position = pos
	n.rotation_degrees.y = rot_y
	n.scale = Vector3.ONE * s
	return n


func _tex_mat(path: String, color: Color = Color.WHITE, alpha: bool = false, unshaded: bool = false, uv_scale: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = FxUtil.tex(path)
	m.albedo_color = color
	m.roughness = 0.95
	m.metallic_specular = 0.1
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if uv_scale != 1.0:
		m.uv1_scale = Vector3(uv_scale, uv_scale, 1.0)
	return m


func build() -> void:
	_build_ground()
	_build_props()
	_build_backdrop()
	_build_particles()


# ---------------------------------------------------------------------------
func _build_ground() -> void:
	# thick platform rim (visible silhouette)
	var rim := MeshInstance3D.new()
	var rim_mesh := CylinderMesh.new()
	rim_mesh.top_radius = 17.6
	rim_mesh.bottom_radius = 16.4
	rim_mesh.height = 1.5
	rim_mesh.radial_segments = 48
	rim.mesh = rim_mesh
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color("8d8779")
	rim_mat.roughness = 1.0
	rim.material_override = rim_mat
	rim.position = Vector3(0, -0.95, 0)
	add_child(rim)
	# rock skirt under platform (inverted cone) for the "floating" feel
	var skirt := MeshInstance3D.new()
	var sk := CylinderMesh.new()
	sk.top_radius = 16.6
	sk.bottom_radius = 2.0
	sk.height = 9.0
	sk.radial_segments = 20
	skirt.mesh = sk
	var sk_mat := StandardMaterial3D.new()
	sk_mat.albedo_color = Color("7f7b72")
	sk_mat.roughness = 1.0
	skirt.material_override = sk_mat
	skirt.position = Vector3(0, -6.7, 0)
	add_child(skirt)

	# stone floor
	var floor_mi := MeshInstance3D.new()
	var fmesh := CylinderMesh.new()
	fmesh.top_radius = 17.4
	fmesh.bottom_radius = 17.4
	fmesh.height = 0.5
	fmesh.radial_segments = 56
	floor_mi.mesh = fmesh
	floor_mi.material_override = _tex_mat(TEX + "stone_floor.png", Color(0.44, 0.45, 0.48), false, false, 3.0)
	floor_mi.position = Vector3(0, -0.27, 0)
	add_child(floor_mi)

	# 八卦阵盘 (planar quad, alpha cut-out disc)
	var disc := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(14.9, 14.9)
	disc.mesh = qm
	disc.material_override = _tex_mat(TEX + "bagua_disc.png", Color(0.62, 0.61, 0.6), true)
	disc.rotation_degrees = Vector3(-90, 0, 0)
	disc.position = Vector3(0, 0.03, 0)
	add_child(disc)

	# cloud sea + paper underlay
	var sea := MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(260, 180)
	sea.mesh = sq
	sea.material_override = _tex_mat(TEX + "cloud_sea.png", Color(0.62, 0.62, 0.63), false, false, 2.2)
	sea.rotation_degrees = Vector3(-90, 0, 0)
	sea.position = Vector3(0, -4.4, -24)
	add_child(sea)

	var under := MeshInstance3D.new()
	var uq := QuadMesh.new()
	uq.size = Vector2(420, 420)
	under.mesh = uq
	var um := StandardMaterial3D.new()
	um.albedo_color = Color("b3a58c")
	um.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	under.material_override = um
	under.rotation_degrees = Vector3(-90, 0, 0)
	under.position = Vector3(0, -5.6, -20)
	add_child(under)


# ---------------------------------------------------------------------------
func _build_props() -> void:
	# 山门牌坊 behind the arena
	_place("gate_paifang.glb", Vector3(0, 0.02, -9.4), 0.0, 1.02)

	# stone lanterns
	for p in [Vector2(8.7, 4.7), Vector2(-8.7, 4.7), Vector2(8.3, -4.9), Vector2(-8.3, -4.9)]:
		_place("stone_lantern.glb", Vector3(p.x, 0.02, p.y), 0.0, 1.05)

	# bronze censers
	for p in [Vector2(2.9, -7.7), Vector2(-2.9, -7.7), Vector2(8.9, 1.1)]:
		_place("censer.glb", Vector3(p.x, 0.02, p.y), randf_range(-20, 20), 1.1)

	# bamboo groves
	var bamboos := [
		[Vector3(11.4, 0, -3.4), 1.28, 10.0], [Vector3(-11.5, 0, -3.2), 1.22, 80.0],
		[Vector3(12.0, 0, 4.8), 1.18, 140.0], [Vector3(-12.0, 0, 4.6), 1.26, 220.0],
		[Vector3(9.6, 0, -8.2), 1.05, 35.0], [Vector3(-9.8, 0, -8.0), 1.08, 300.0],
	]
	for b in bamboos:
		_place("bamboo.glb", b[0], b[2], b[1])

	# red maples
	var maples := [
		[Vector3(12.6, 0, -6.8), 1.12, 15.0], [Vector3(-12.7, 0, -6.6), 1.1, 130.0],
		[Vector3(-13.6, 0, 2.6), 0.95, 250.0], [Vector3(13.8, 0, 2.4), 0.95, 60.0],
	]
	for m in maples:
		_place("maple.glb", m[0], m[2], m[1])

	# welcome pines behind the gate
	var pines := [
		[Vector3(-6.4, 0, -12.8), 1.3, 0.0], [Vector3(6.8, 0, -13.0), 1.24, 180.0],
		[Vector3(-15.0, 0, -6.6), 1.18, 40.0], [Vector3(15.2, 0, -5.8), 1.14, 200.0],
	]
	for pn in pines:
		_place("pine.glb", pn[0], pn[2], pn[1])

	# rocks
	var rocks := [
		[Vector3(8.3, 0, 7.0), 0.95, 20.0], [Vector3(-8.5, 0, 6.7), 1.0, 140.0],
		[Vector3(12.2, 0, -7.3), 1.3, 80.0], [Vector3(-12.3, 0, -7.0), 1.35, 260.0],
	]
	for r in rocks:
		_place("rock.glb", r[0], r[2], r[1])

	# floating clouds around the platform
	var clouds := [
		[Vector3(-15.8, 2.6, -9.2), 2.8, 20.0], [Vector3(15.8, 1.7, -8.4), 2.6, -15.0],
		[Vector3(-17.4, 1.2, 3.6), 2.4, 60.0], [Vector3(17.4, 2.9, 3.2), 2.2, 110.0],
		[Vector3(0.0, 2.0, -16.8), 3.2, 0.0], [Vector3(-8.4, 3.9, -15.4), 2.4, 45.0],
		[Vector3(9.2, 3.3, -15.8), 2.2, 160.0], [Vector3(-19.6, -0.6, -0.2), 2.6, 30.0],
		[Vector3(19.8, 0.0, -1.6), 2.6, 200.0], [Vector3(12.6, -1.4, 10.0), 2.0, 70.0],
		[Vector3(-13.0, -1.2, 9.6), 2.2, 280.0], [Vector3(4.0, -2.0, 12.4), 1.7, 100.0],
	]
	for c in clouds:
		_place("cloud.glb", c[0], c[2], c[1])


func _build_backdrop() -> void:
	# far 水墨群山: karst-like pillars fading into fog
	var peaks := [
		[Vector3(-30, 0, -48), 9.5, 24.0, Color("8ea1a8")],
		[Vector3(28, 0, -54), 10.5, 28.0, Color("7d949c")],
		[Vector3(-4, 0, -62), 12.5, 33.0, Color("9aa9a6")],
		[Vector3(12, 0, -46), 7.0, 18.0, Color("93a5a8")],
		[Vector3(-20, 0, -37), 6.0, 15.0, Color("889ea4")],
		[Vector3(20, 0, -36), 6.5, 16.5, Color("9fada9")],
		[Vector3(-40, 0, -22), 10.0, 26.0, Color("8ea1a8")],
		[Vector3(38, 0, -20), 11.0, 27.0, Color("7f959c")],
		[Vector3(-36, 0, -2), 9.0, 21.0, Color("99a8a6")],
		[Vector3(36, 0, 0), 8.5, 19.0, Color("8ea1a8")],
		[Vector3(-26, 0, -68), 13.5, 37.0, Color("a7b3ae")],
		[Vector3(24, 0, -72), 14.5, 39.0, Color("b0bab2")],
		[Vector3(-50, 0, -46), 13.0, 30.0, Color("a4b0ab")],
		[Vector3(50, 0, -42), 12.0, 28.0, Color("9fa9a6")],
	]
	for pk in peaks:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = float(pk[1]) * 0.28
		cm.bottom_radius = pk[1]
		cm.height = pk[2]
		cm.radial_segments = 7
		cm.rings = 2
		mi.mesh = cm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = pk[3]
		mat.roughness = 1.0
		mat.metallic_specular = 0.0
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pos: Vector3 = pk[0]
		mi.position = Vector3(pos.x, float(pk[2]) * 0.5 - 5.5, pos.z)
		mi.rotation_degrees.y = randf_range(0, 60)
		add_child(mi)


func _particle_quad(tex_path: String, additive: bool, vertex_color: bool = true) -> QuadMesh:
	var qm := QuadMesh.new()
	qm.size = Vector2(1, 1)
	qm.material = FxUtil.billboard_material(tex_path, Color.WHITE, additive, vertex_color)
	return qm


func _build_particles() -> void:
	# drifting maple petals
	var petals := CPUParticles3D.new()
	petals.amount = 34
	petals.lifetime = 11.0
	petals.preprocess = 7.0
	petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	petals.emission_box_extents = Vector3(17.0, 0.6, 11.0)
	petals.position = Vector3(0, 9.5, -1.0)
	petals.direction = Vector3(0.35, -1.0, 0.1)
	petals.spread = 24.0
	petals.gravity = Vector3(0.4, -1.35, 0.18)
	petals.initial_velocity_min = 0.5
	petals.initial_velocity_max = 1.5
	petals.scale_amount_min = 0.13
	petals.scale_amount_max = 0.27
	petals.angle_min = -180.0
	petals.angle_max = 180.0
	petals.angular_velocity_min = -120.0
	petals.angular_velocity_max = 120.0
	petals.mesh = _particle_quad(TEX + "soft_circle.png", false, true)
	petals.color = Color(0.83, 0.38, 0.25, 0.9)
	petals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(petals)

	# cyan / gold spirit motes
	var motes := CPUParticles3D.new()
	motes.amount = 26
	motes.lifetime = 6.5
	motes.preprocess = 4.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(14.0, 1.6, 10.0)
	motes.position = Vector3(0, 2.3, 0)
	motes.direction = Vector3.UP
	motes.spread = 180.0
	motes.gravity = Vector3(0.0, 0.22, 0.0)
	motes.initial_velocity_min = 0.1
	motes.initial_velocity_max = 0.55
	motes.scale_amount_min = 0.1
	motes.scale_amount_max = 0.26
	motes.mesh = _particle_quad(FxUtil.SPR_DIR + "sparkle_a.png", true, true)
	motes.color = Color(1.0, 0.9, 0.62, 0.8)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)

	# incense smoke rising from the censers
	for c in [Vector2(2.9, -7.7), Vector2(-2.9, -7.7), Vector2(8.9, 1.1)]:
		var smoke := CPUParticles3D.new()
		smoke.amount = 9
		smoke.lifetime = 3.4
		smoke.preprocess = 2.2
		smoke.position = Vector3(c.x, 1.55, c.y)
		smoke.direction = Vector3.UP
		smoke.spread = 10.0
		smoke.gravity = Vector3(0.16, 0.42, 0.04)
		smoke.initial_velocity_min = 0.35
		smoke.initial_velocity_max = 0.65
		smoke.scale_amount_min = 0.4
		smoke.scale_amount_max = 0.95
		smoke.mesh = _particle_quad(TEX + "soft_circle.png", false, true)
		smoke.color = Color(0.86, 0.84, 0.8, 0.3)
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(smoke)
