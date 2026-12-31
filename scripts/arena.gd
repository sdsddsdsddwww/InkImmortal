extends Node3D
class_name InkArena
## Dark-fantasy scene builder for 墨仙途 (仙侠版《哈迪斯》气质的暗色调地牢):
##   build_hub()            — 山门夜境（枢纽：牌坊 / 静修台 / 铸剑炉 / 古传送阵，可闲逛）
##   build_arena("bagua")   — 战斗 · 八卦玄台（紫夜妖雾）
##   build_arena("bamboo")  — 战斗 · 血月竹林（赤月、竹影）
##   build_arena("palace")  — 战斗 · 妖将殿（幽红王座庭）
## Every build clears the previous scene. Fire lights flicker in _process().

const MODEL_DIR := "res://assets/models/"
const TEX := "res://assets/textures/"
const LIGHT := "res://assets/textures/light/"   # 光影分层贴图（法线 / 光池 / 光柱 / 雾带 / 重打光云海）
const VFX_PACK := "res://assets/vfx/pack/"
const PLAY_RADIUS := 13.4

const HUB_POINTS := {
	"master": Vector3(-7.4, 0.0, -4.2),
	"cultivate": Vector3(-7.4, 0.0, -0.4),
	"forge": Vector3(7.6, 0.0, -0.8),
	"bd_hub": Vector3(-4.2, 0.0, -6.2),
	"portal": Vector3(0.0, 0.0, 6.6),
	"relics": Vector3(-7.0, 0.0, 4.8),
	"secret_sword": Vector3(8.8, 0.0, -5.8),
	"secret_crypt": Vector3(-11.6, 0.0, -5.4),
}

## 环境氛围（由 main._apply_mood 灌入 Environment / 灯光）
const MOODS := {
	"hub": {
		"bg": Color(0.024, 0.022, 0.047), "amb": Color(0.27, 0.27, 0.46), "amb_e": 0.26,
		"fog": Color(0.045, 0.042, 0.090), "fog_d": 0.0105, "exposure": 0.94,
		"sun": Color(0.55, 0.62, 0.95), "sun_e": 0.62, "sun_rot": Vector3(-46.0, 152.0, 0.0),
		"fill": Color(1.0, 0.52, 0.36), "fill_e": 0.05,
	},
	"bagua": {
		"bg": Color(0.026, 0.018, 0.045), "amb": Color(0.26, 0.25, 0.44), "amb_e": 0.25,
		"fog": Color(0.050, 0.036, 0.090), "fog_d": 0.0120, "exposure": 0.98,
		"sun": Color(0.58, 0.62, 0.98), "sun_e": 0.64, "sun_rot": Vector3(-48.0, 146.0, 0.0),
		"fill": Color(0.95, 0.45, 0.40), "fill_e": 0.06,
	},
	"bamboo": {
		"bg": Color(0.020, 0.022, 0.030), "amb": Color(0.22, 0.32, 0.36), "amb_e": 0.30,
		"fog": Color(0.046, 0.040, 0.052), "fog_d": 0.0135, "exposure": 1.0,
		"sun": Color(0.72, 0.50, 0.56), "sun_e": 0.72, "sun_rot": Vector3(-40.0, 168.0, 0.0),
		"fill": Color(0.42, 0.85, 0.70), "fill_e": 0.08,
	},
	"palace": {
		"bg": Color(0.036, 0.012, 0.018), "amb": Color(0.34, 0.20, 0.26), "amb_e": 0.28,
		"fog": Color(0.085, 0.026, 0.034), "fog_d": 0.0110, "exposure": 1.0,
		"sun": Color(0.95, 0.46, 0.42), "sun_e": 0.60, "sun_rot": Vector3(-50.0, 176.0, 0.0),
		"fill": Color(0.55, 0.62, 1.0), "fill_e": 0.08,
	},
	"swordtomb": {"bg": Color(0.016, 0.028, 0.05), "amb": Color(0.32, 0.46, 0.66), "amb_e": 0.35, "fog": Color(0.035, 0.075, 0.13), "fog_d": 0.0115, "exposure": 1.06, "sun": Color(0.56, 0.8, 1.0), "sun_e": 0.82, "sun_rot": Vector3(-48, 132, 0), "fill": Color(1.0, 0.62, 0.32), "fill_e": 0.07},
	"crypt": {"bg": Color(0.016, 0.032, 0.028), "amb": Color(0.28, 0.5, 0.42), "amb_e": 0.36, "fog": Color(0.03, 0.085, 0.062), "fog_d": 0.012, "exposure": 1.06, "sun": Color(0.5, 0.96, 0.74), "sun_e": 0.75, "sun_rot": Vector3(-45, 160, 0), "fill": Color(1.0, 0.56, 0.24), "fill_e": 0.08},
}

var biome := "hub"
var _scenes: Dictionary = {}
var _flicker: Array = []
var _fog_mist: Array = []
var _roam: Dictionary = {}
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	for l in _flicker:
		if is_instance_valid(l):
			var base: float = float(l.get_meta("base_e", 2.0))
			var ph: float = float(l.get_meta("phase", 0.0))
			var f: float = 0.80 + 0.14 * sin(_t * 10.5 + ph) + 0.09 * sin(_t * 26.3 + ph * 2.3) + 0.05 * sin(_t * 41.0 + ph * 0.7)
			var li: OmniLight3D = l
			li.light_energy = base * f
	# 雾层缓慢横向漂移（空气在流动）
	for m in _fog_mist:
		var n = m["n"]
		if is_instance_valid(n):
			n.position.x += sin(_t * 0.21 + float(m.get("ph", 0.0))) * delta * 0.45
	# 动态光影：巡游引魂灯（光源 + 灯体 + 拖尾光尘）沿李萨如轨迹在场内游走
	if not _roam.is_empty():
		var nd = _roam.get("node", null)
		if is_instance_valid(nd):
			var sp: float = float(_roam.get("speed", 0.5))
			var c: Vector3 = _roam["center"]
			var rx: float = float(_roam.get("rx", 7.0))
			var rz: float = float(_roam.get("rz", 6.0))
			var hh: float = float(_roam.get("h", 2.6))
			var tt: float = _t * sp
			var pos := Vector3(c.x + cos(tt) * rx, hh + 0.32 * sin(tt * 2.3 + 0.7), c.z + sin(tt * 1.37) * rz)
			nd.position = pos
			var li2 = _roam.get("light", null)
			if is_instance_valid(li2):
				var e0: float = float(_roam.get("energy", 1.6))
				li2.light_energy = e0 * (0.86 + 0.1 * sin(_t * 6.3) + 0.06 * sin(_t * 17.1))


# ===========================================================================
# LOW-LEVEL HELPERS
# ===========================================================================
func _scene(file: String) -> PackedScene:
	if not _scenes.has(file):
		_scenes[file] = load(MODEL_DIR + file)
	return _scenes[file]


func _place(file: String, pos: Vector3, rot_y: float = 0.0, s: float = 1.0, parent: Node3D = null) -> Node3D:
	var n: Node3D = _scene(file).instantiate()
	if parent == null:
		add_child(n)
	else:
		parent.add_child(n)
	n.position = pos
	n.rotation_degrees.y = rot_y
	n.scale = Vector3.ONE * s
	return n


func _tex_mat(path: String, color: Color = Color.WHITE, alpha: bool = false, unshaded: bool = false, uv_scale: float = 1.0, additive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = FxUtil.tex(path)
	m.albedo_color = color
	m.roughness = 0.96
	m.metallic_specular = 0.06
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if uv_scale != 1.0:
		m.uv1_scale = Vector3(uv_scale, uv_scale, 1.0)
	return m


func _flat_mat(color: Color, rough: float = 0.92) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic_specular = 0.08
	return m


func _ground_disc(path: String, color: Color, size: float, y: float, additive: bool = true, uv: float = 1.0, normal_tex: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	mi.mesh = qm
	var gm := _tex_mat(path, color, true, additive, uv, additive)
	if normal_tex != "":
		# 受光贴地贴花（八卦盘/石面）+ 烘焙法线：让火盆/月光真正刻出阵纹与石缝的凹凸
		gm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		gm.normal_enabled = true
		gm.normal_texture = FxUtil.tex(normal_tex)
		gm.normal_scale = 1.35
		gm.roughness = 0.72
		gm.metallic_specular = 0.5
		gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mi.material_override = gm
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.position = Vector3(0.0, y, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _cylinder(radius_top: float, radius_bot: float, height: float, pos: Vector3, mat: Material, segs: int = 40) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius_top
	cm.bottom_radius = radius_bot
	cm.height = height
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


## 实时光源（会呼吸的火光）。shadow=开实时阴影（只给关键几盏）；pool=地面暖光池半径（0 关闭）；shaft=光柱高度（0 关闭）
func _fire_light(pos: Vector3, color: Color, energy: float, rng_range: float = 8.0, shadow: bool = false, pool: float = 0.0, shaft: float = 0.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng_range
	l.omni_attenuation = 1.45
	l.shadow_enabled = shadow
	if shadow:
		# Compatibility 渲染器只支持 CubeMap 全向阴影（Dual Paraboloid 会报错）
		l.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
		l.shadow_blur = 2.2
		l.shadow_bias = 0.06
	l.position = pos
	l.set_meta("base_e", energy)
	l.set_meta("phase", randf() * TAU)
	add_child(l)
	_flicker.append(l)
	if pool > 0.0:
		var gp := _ground_disc(LIGHT + "light_pool.png", Color(color.r, color.g * 0.90, color.b * 0.80, 0.34), pool, 0.055 + randf() * 0.008, true, 1.0)
		gp.position = Vector3(pos.x, 0.055 + randf() * 0.008, pos.z)
	if shaft > 0.0:
		# 丁达尔光柱：顶端落在火源处，向下散开淡出（加色 billboard，始终朝向镜头）
		var sh := FxUtil.billboard(LIGHT + "light_shaft.png", Color(color.r, color.g, color.b, 0.50), shaft * 1.25, true)
		sh.position = pos + Vector3(0.0, -shaft * 0.50, 0.0)
		add_child(sh)
	return l


## 低空薄雾条带：贴地横铺的雾丝（加色，随风轻摆），让灯火与月光出现「光在雾里」的体积层次
func _ground_mist(color: Color, alpha: float = 0.10, strips: int = 3, y: float = 0.07) -> void:
	for i in strips:
		var q := FxUtil.ground_quad(LIGHT + "mist_band.png", Color(color.r, color.g, color.b, alpha), Vector2(30.0, 10.0), true)
		q.position = Vector3(-2.0 + float(i) * 2.4, y + float(i) * 0.004, -9.0 + float(i) * 8.5)
		add_child(q)
		_fog_mist.append({"n": q, "ph": float(i) * 1.7})


## 远景雾墙：立在远端墙外低处的雾带（朝向 45° 镜头，加色）。45° 俯视下画面顶边只看到墙外低空，
## 所以雾带压在 y≈-3（云海之上、远墙之后），在画面顶缘垫出一层流动的夜雾与月光散射
func _mist_walls(color: Color, alpha: float = 0.22, y: float = -3.0, z: float = -23.0, count: int = 3, width: float = 34.0, height: float = 10.0) -> void:
	for i in count:
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(width, height)
		mi.mesh = qm
		mi.material_override = _tex_mat(LIGHT + "mist_band.png", Color(color.r, color.g, color.b, alpha), true, false, 1.0, true)
		mi.position = Vector3((float(i) - float(count - 1) * 0.5) * width * 0.62, y + float(i % 2) * 0.8, z - float(i) * 1.6)
		mi.rotation_degrees = Vector3(0.0, 45.0, 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_fog_mist.append({"n": mi, "ph": 0.9 + float(i) * 1.9})


func _moon(pos: Vector3, size: float, color: Color) -> void:
	var mi := FxUtil.billboard(TEX + "moon.png", color, size, false)
	mi.position = pos
	var mmat: StandardMaterial3D = mi.material_override.duplicate()
	mmat.render_priority = -2
	mi.material_override = mmat
	add_child(mi)
	var halo := FxUtil.billboard(TEX + "soft_circle.png", Color(color.r, color.g, color.b, 0.30), size * 2.3, true)
	halo.position = pos + Vector3(0.0, 0.0, 0.6)
	add_child(halo)


func _particle_quad(tex_path: String, additive: bool, vertex_color: bool = true) -> QuadMesh:
	var qm := QuadMesh.new()
	qm.size = Vector2(1, 1)
	qm.material = FxUtil.billboard_material(tex_path, Color.WHITE, additive, vertex_color)
	return qm


func _motes(tex: String, color: Color, additive: bool, amount: int, life: float, box: Vector3, pos: Vector3, dir: Vector3, spread: float, vel_min: float, vel_max: float, smin: float, smax: float, gravity: Vector3 = Vector3.ZERO) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.preprocess = life * 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.position = pos
	p.direction = dir
	p.spread = spread
	p.gravity = gravity
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.scale_amount_min = smin
	p.scale_amount_max = smax
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -60.0
	p.angular_velocity_max = 60.0
	p.mesh = _particle_quad(tex, additive, true)
	p.color = color
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func _smoke_at(pos: Vector3, color: Color, amount: int = 8, life: float = 4.0, smax: float = 1.1) -> void:
	var smoke := CPUParticles3D.new()
	smoke.amount = amount
	smoke.lifetime = life
	smoke.preprocess = life * 0.6
	smoke.position = pos
	smoke.direction = Vector3.UP
	smoke.spread = 12.0
	smoke.gravity = Vector3(0.22, 0.5, 0.05)
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 0.75
	smoke.scale_amount_min = 0.45
	smoke.scale_amount_max = smax
	smoke.mesh = _particle_quad(TEX + "soft_circle.png", false, true)
	smoke.color = color
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)


func _clear() -> void:
	_flicker.clear()
	_fog_mist.clear()
	_roam = {}
	for c in get_children():
		remove_child(c)
		c.queue_free()


# ===========================================================================
# P4 质感升级：混合材质 / 置换贴图 / 巡游引魂灯 / 飘动旗幡
# ===========================================================================
## 混合材质球：albedo_a（石板）+ albedo_b（青苔泥垢）三向投影混合；disp_tex 驱动置换与积水/凹凸
func _blend_mat(tint_a: Color, tint_b: Color, puddle: float = 1.0, grime_y: float = 99.0, disp_amp: float = 0.0, tile: float = 0.115, base_rough: float = 0.84, grime_scale: float = 0.62) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/surface_blend.gdshader")
	m.set_shader_parameter("albedo_a", FxUtil.tex(TEX + "stone_floor.png"))
	m.set_shader_parameter("albedo_b", FxUtil.tex(LIGHT + "moss_dirt.png"))
	m.set_shader_parameter("disp_tex", FxUtil.tex(LIGHT + "floor_disp.png"))
	m.set_shader_parameter("tint_a", tint_a)
	m.set_shader_parameter("tint_b", tint_b)
	m.set_shader_parameter("puddle_amount", puddle)
	m.set_shader_parameter("grime_y", grime_y)
	m.set_shader_parameter("disp_amp", disp_amp)
	m.set_shader_parameter("tile", tile)
	m.set_shader_parameter("base_rough", base_rough)
	m.set_shader_parameter("grime_scale", grime_scale)
	return m


## 极坐标细分圆盘（环 × 扇区）：给置换贴图足够的顶点去雕刻石板起伏（圆柱顶盖只有一圈顶点，无法置换）
func _displaced_disc(radius: float, rings: int, segs: int, y: float, mat: Material) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var idx := PackedInt32Array()
	verts.resize((rings + 1) * (segs + 1))
	norms.resize((rings + 1) * (segs + 1))
	for r in rings + 1:
		var rr: float = radius * float(r) / float(rings)
		for s in segs + 1:
			var a: float = TAU * float(s) / float(segs)
			var i := r * (segs + 1) + s
			verts[i] = Vector3(cos(a) * rr, y, sin(a) * rr)
			norms[i] = Vector3.UP
	for r in rings:
		for s in segs:
			var i0 := r * (segs + 1) + s
			var i1 := i0 + 1
			var i2 := i0 + segs + 1
			var i3 := i2 + 1
			idx.append(i0)
			idx.append(i1)
			idx.append(i2)
			idx.append(i1)
			idx.append(i3)
			idx.append(i2)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "DisplacedFloor"
	mi.mesh = am
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)
	return mi


## 巡游引魂灯：会走的动态光源（自带发光灯体 + 光晕 + 拖尾光尘），沿场内李萨如轨迹缓慢游走
func _roam_glow(color: Color, center: Vector3, rx: float = 7.0, rz: float = 6.0, h: float = 2.7, speed: float = 0.5, energy: float = 1.7, rng: float = 10.5) -> void:
	var node := Node3D.new()
	node.name = "RoamLantern"
	add_child(node)
	node.position = center + Vector3(rx, h, 0.0)
	var sm := SphereMesh.new()
	sm.radius = 0.13
	sm.height = 0.3
	sm.radial_segments = 14
	sm.rings = 7
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.06, 0.05, 0.07)
	mm.emission_enabled = true
	mm.emission = color
	mm.emission_energy_multiplier = 3.2
	mm.roughness = 0.4
	mi.material_override = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	var halo := FxUtil.billboard(TEX + "soft_circle.png", Color(color.r, color.g, color.b, 0.72), 1.5, true)
	node.add_child(halo)
	var core := FxUtil.billboard(TEX + "soft_circle.png", Color(1.0, 0.96, 0.9, 0.9), 0.5, true)
	node.add_child(core)
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.5
	l.shadow_enabled = false
	node.add_child(l)
	l.position = Vector3(0.0, 0.1, 0.0)
	# 拖尾光尘（粒子系统跟着灯走）
	var trail := CPUParticles3D.new()
	trail.amount = 14
	trail.lifetime = 1.4
	trail.preprocess = 1.2
	trail.local_coords = false
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	trail.emission_sphere_radius = 0.12
	trail.direction = Vector3.DOWN
	trail.spread = 60.0
	trail.gravity = Vector3(0.0, -0.3, 0.0)
	trail.initial_velocity_min = 0.05
	trail.initial_velocity_max = 0.3
	trail.scale_amount_min = 0.08
	trail.scale_amount_max = 0.2
	trail.mesh = _particle_quad(FxUtil.SPR_DIR + "sparkle_a.png", true, true)
	trail.color = Color(color.r, color.g, color.b, 0.8)
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(trail)
	_roam = {"node": node, "light": l, "center": center, "rx": rx, "rz": rz, "h": h, "speed": speed, "energy": energy}


## 飘动旗幡（顶点着色器摆动布面 + 金边 + 流苏感下摆），挂在牌坊/墙檐两侧
func _banner(pos: Vector3, size: Vector2, color: Color, trim: Color, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	pm.subdivide_width = 6
	pm.subdivide_depth = 14
	mi.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/banner_wind.gdshader")
	sm.set_shader_parameter("cloth_color", color)
	sm.set_shader_parameter("trim_color", trim)
	sm.set_shader_parameter("wind_amp", 0.16)
	sm.set_shader_parameter("wind_speed", 1.7)
	mi.material_override = sm
	mi.position = pos
	mi.rotation_degrees = Vector3(-90.0, rot_y, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


# ===========================================================================
# SHARED PIECES
# ===========================================================================
## 平台（石地 + 裙边 + 远景云海）。floor_n = 石地法线贴图路径；sea_tex = 重打光云海绘景；sea_uv = 云海 UV 平铺
func _build_platform(floor_tint: Color, rim_col: Color, skirt_col: Color, sea_tint: Color, floor_y: float = -0.27, sea_tex: String = "light/cloud_hub.png", sea_uv: float = 1.0) -> void:
	# 大平台（半径 23.2m）：竞技场方形围墙落在平台之内，镜头 45° 拉远后仍能看到墙外云海与远山
	_cylinder(23.5, 22.3, 1.5, Vector3(0, -0.95, 0), _flat_mat(rim_col, 1.0), 56)
	_cylinder(22.3, 2.0, 9.0, Vector3(0, -6.7, 0), _flat_mat(skirt_col, 1.0), 24)
	# 石地（P4 升级）：
	#  底层 = 原圆柱石地（法线贴图 + 受光材质，留作垫层，避免置换盘边缘漏光/穿帮）
	#  顶层 = 极坐标细分圆盘 + 混合材质着色器：石板 × 青苔泥垢（世界空间 fbm 混合）
	#         + 置换贴图（顶点起伏 + 程序化凹凸法线）+ 积水洼（低粗糙度湿石反光）
	var fm := _tex_mat(TEX + "stone_floor.png", floor_tint, false, false, 4.0)
	fm.normal_enabled = true
	fm.normal_texture = FxUtil.tex(LIGHT + "stone_floor_n.png")
	fm.normal_scale = 1.6
	fm.roughness = 0.74
	fm.metallic_specular = 0.5
	fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var floor_mi := _cylinder(23.3, 23.3, 0.5, Vector3(0, floor_y - 0.16, 0), fm, 64)
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# 顶层反照率 = floor_tint / 石板平均亮度(0.78)，保证和原色调一致；苔垢层偏暗青绿
	var tint_a := Color(floor_tint.r / 0.78, floor_tint.g / 0.78, floor_tint.b / 0.80)
	var floor_mat := _blend_mat(tint_a, Color(0.62, 0.74, 0.58), 1.0, 99.0, 0.125, 0.115, 0.80, 0.66)
	_displaced_disc(23.3, 38, 84, floor_y + 0.245, floor_mat)

	# 远景云海：AI 夜景重打光绘景（自发光，色调由 sea_tint 控制，雾会把远处压进夜色）
	var sea := MeshInstance3D.new()
	var sq := QuadMesh.new()
	sq.size = Vector2(280, 200)
	sea.mesh = sq
	sea.material_override = _tex_mat(TEX + sea_tex, sea_tint, false, true, sea_uv)
	sea.rotation_degrees = Vector3(-90, 0, 0)
	sea.position = Vector3(0, -4.8, -26)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

	var under := MeshInstance3D.new()
	var uq := QuadMesh.new()
	uq.size = Vector2(460, 460)
	under.mesh = uq
	var um := StandardMaterial3D.new()
	um.albedo_color = Color(sea_tint.r * 0.35, sea_tint.g * 0.35, sea_tint.b * 0.45)
	um.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	under.material_override = um
	under.rotation_degrees = Vector3(-90, 0, 0)
	under.position = Vector3(0, -6.2, -22)
	under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(under)


func _build_backdrop(cols: Array) -> void:
	var peaks := [
		[Vector2(-30, -48), 9.5, 24.0], [Vector2(28, -54), 10.5, 28.0], [Vector2(-4, -62), 12.5, 33.0],
		[Vector2(12, -46), 7.0, 18.0], [Vector2(-20, -37), 6.0, 15.0], [Vector2(20, -36), 6.5, 16.5],
		[Vector2(-40, -22), 10.0, 26.0], [Vector2(38, -20), 11.0, 27.0], [Vector2(-36, -2), 9.0, 21.0],
		[Vector2(36, 0), 8.5, 19.0], [Vector2(-26, -68), 13.5, 37.0], [Vector2(24, -72), 14.5, 39.0],
		[Vector2(-50, -46), 13.0, 30.0], [Vector2(50, -42), 12.0, 28.0],
	]
	var idx := 0
	for pk in peaks:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = float(pk[1]) * 0.28
		cm.bottom_radius = pk[1]
		cm.height = pk[2]
		cm.radial_segments = 7
		cm.rings = 2
		mi.mesh = cm
		mi.material_override = _flat_mat(cols[idx % cols.size()], 1.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var p2: Vector2 = pk[0]
		mi.position = Vector3(p2.x, float(pk[2]) * 0.5 - 5.8, p2.y)
		mi.rotation_degrees.y = float(idx * 23 % 60)
		add_child(mi)
		idx += 1


func _brazier(pos: Vector3, s: float = 1.0, light_col: Color = Color(1.0, 0.52, 0.22), energy: float = 2.2, light_range: float = 8.5, shadow: bool = false, pool: float = 0.0, shaft: float = 0.0) -> void:
	_place("brazier.glb", pos, randf_range(0.0, 360.0), s)
	_fire_light(pos + Vector3(0.0, 1.55 * s, 0.0), light_col, energy, light_range, shadow, pool, shaft)


func _pillar(pos: Vector3, s: float = 1.0, rot_y: float = 0.0) -> void:
	_place("pillar.glb", pos, rot_y, s)


func _box(size: Vector3, pos: Vector3, mat: Material, rot_y: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees.y = rot_y
	add_child(mi)
	return mi


## 哈迪斯式「室内」围合：方形高墙 + 壁柱 + 垛口 + 壁灯火焰 + 四角角楼（符纹徽记 + 塔顶）
## sides: "N"(z=-half) "S"(z=+half) "W"(x=-half) "E"(x=+half)；tower_corners: 形如 [[-1,-1],[1,-1]] 的角楼坐标符号
func _build_walls(half: float, wall_h: float, wall_col: Color, cap_col: Color, accent: Color, sides: Array, tower_corners: Array, tower_h: float = 6.8) -> void:
	var stone := _flat_mat(wall_col, 0.97)
	var stone_d := _flat_mat(wall_col.darkened(0.30), 1.0)
	var stone_l := _flat_mat(cap_col, 0.93)
	# 墙体主面：混合材质（石块 × 青苔泥垢，青苔从墙脚 grime_y 处往上爬 + 湿痕），比纯色 box 有肌理层次
	var wall_tint := Color(wall_col.r / 0.78, wall_col.g / 0.78, wall_col.b / 0.80)
	var stone_wall := _blend_mat(wall_tint, Color(0.66, 0.80, 0.62), 0.0, 1.15, 0.0, 0.26, 0.95, 0.85)
	var span := half * 2.0
	var H := wall_h
	for sd in sides:
		var horiz: bool = sd == "N" or sd == "S"
		var sign := -1.0 if (sd == "N" or sd == "W") else 1.0
		# 墙体 + 墙基 + 压顶
		if horiz:
			_box(Vector3(span + 1.0, H, 1.0), Vector3(0.0, H * 0.5, sign * half), stone_wall)
			_box(Vector3(span + 1.6, 0.6, 1.45), Vector3(0.0, 0.3, sign * half), stone_d)
			_box(Vector3(span + 1.4, 0.3, 1.3), Vector3(0.0, H + 0.15, sign * half), stone_l)
		else:
			_box(Vector3(1.0, H, span + 1.0), Vector3(sign * half, H * 0.5, 0.0), stone_wall)
			_box(Vector3(1.45, 0.6, span + 1.6), Vector3(sign * half, 0.3, 0.0), stone_d)
			_box(Vector3(1.3, 0.3, span + 1.4), Vector3(sign * half, H + 0.15, 0.0), stone_l)
		# 壁柱（7 根，向场内凸出）+ 柱顶 + 壁灯火焰
		var np := 7
		for i in np:
			var u: float = lerpf(-half + 2.3, half - 2.3, float(i) / float(np - 1))
			var base := Vector3(u, 0.0, sign * half) if horiz else Vector3(sign * half, 0.0, u)
			var to_c := Vector3(-base.x, 0.0, -base.z).normalized()
			var pp: Vector3 = base + to_c * 0.56
			_box(Vector3(0.78, H + 0.8, 0.78), Vector3(pp.x, (H + 0.8) * 0.5, pp.z), stone)
			_box(Vector3(1.02, 0.26, 1.02), Vector3(pp.x, H + 0.92, pp.z), stone_l)
			_box(Vector3(1.02, 0.3, 1.02), Vector3(pp.x, 0.55, pp.z), stone_d)
			# 柱间垛口
			if i < np - 1:
				var u2: float = lerpf(u, lerpf(-half + 2.3, half - 2.3, float(i + 1) / float(np - 1)), 0.5)
				var mp := Vector3(u2, 0.0, sign * half) if horiz else Vector3(sign * half, 0.0, u2)
				_box(Vector3(1.1, 0.62, 1.0), Vector3(mp.x, H + 0.46, mp.z), stone)
			# 壁灯：柱顶火焰（billboard）+ 暖光（仅部分）
			if i % 2 == 1 or (np == 7 and i == 0):
				var fp: Vector3 = Vector3(pp.x, H + 1.25, pp.z) + to_c * 0.15
				var flame := FxUtil.billboard(TEX + "soft_circle.png", Color(1.0, 0.52, 0.22, 0.88), 1.35 + 0.25 * float(i % 3), true)
				flame.position = fp
				add_child(flame)
				var core := FxUtil.billboard(TEX + "soft_circle.png", Color(1.0, 0.86, 0.55, 0.95), 0.55, true)
				core.position = fp + Vector3(0.0, 0.05, 0.0)
				add_child(core)
				if i == 3 or i == 1:
					_fire_light(fp + Vector3(0.0, 0.3, 0.0), Color(1.0, 0.56, 0.26), 1.55, 9.5)
	# 角楼：塔身 + 檐口 + 塔刹 + 符纹徽记
	for tc in tower_corners:
		var sx: float = float(tc[0])
		var sz: float = float(tc[1])
		var c := Vector3(sx * (half + 0.2), 0.0, sz * (half + 0.2))
		var to_c2 := Vector3(-c.x, 0.0, -c.z).normalized()
		_box(Vector3(3.6, 0.8, 3.6), c + Vector3(0.0, 0.4, 0.0), stone_d)
		_box(Vector3(3.2, tower_h, 3.2), c + Vector3(0.0, 0.8 + tower_h * 0.5, 0.0), stone)
		_box(Vector3(3.9, 0.45, 3.9), c + Vector3(0.0, 0.8 + tower_h + 0.22, 0.0), stone_l)
		_box(Vector3(2.5, 1.3, 2.5), c + Vector3(0.0, 0.8 + tower_h + 1.05, 0.0), stone_d)
		var spire := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 2.35
		cm.height = 2.8
		cm.radial_segments = 4
		spire.mesh = cm
		spire.material_override = _flat_mat(Color(cap_col.r * 0.82, cap_col.g * 0.82, cap_col.b * 0.92), 0.9)
		spire.position = c + Vector3(0.0, 0.8 + tower_h + 1.7 + 1.4, 0.0)
		spire.rotation_degrees.y = 45.0
		add_child(spire)
		# 塔身符纹徽记（面向场内的发光圆符）
		var emblem := FxUtil.billboard(TEX + "rune_circle.png", Color(accent.r, accent.g, accent.b, 0.72), 2.7, true)
		emblem.position = c + to_c2 * 1.62 + Vector3(0.0, 0.8 + tower_h * 0.56, 0.0)
		add_child(emblem)
		var halo := FxUtil.billboard(TEX + "soft_circle.png", Color(accent.r, accent.g, accent.b, 0.28), 4.6, true)
		halo.position = emblem.position + Vector3(0.0, 0.0, 0.02)
		add_child(halo)
		if sx < 0.0 and sz < 0.0:
			# 仅远端角楼（画面正后方）给一盏符纹冷光，勾出纵深
			_fire_light(c + to_c2 * 2.4 + Vector3(0.0, 4.4, 0.0), accent, 2.3, 13.0)


## 前景剪影：画面下缘两角的柱与柱顶灯焰（都压在可行走范围之外，主角走到下缘时拱出前景层次）
func _build_foreground_framing(tint: Color = Color(1.0, 0.5, 0.22), offset: float = 0.0) -> void:
	for p in [Vector3(13.9 + offset, 0.02, 2.6), Vector3(2.6, 0.02, 13.9 + offset)]:
		_pillar(p, 1.42, 0.0)
		# 前景柱离镜头极近：只留地面暖光池，不挂光柱（否则会糊在镜头前变成大色块）
		_fire_light(p + Vector3(-0.8, 2.9, -0.8), tint, 1.6, 9.0, false, 8.0, 0.0)
		var fl := FxUtil.billboard(TEX + "soft_circle.png", Color(tint.r, tint.g, tint.b, 0.85), 1.6, true)
		fl.position = p + Vector3(0.0, 3.85, 0.0)
		add_child(fl)


# ===========================================================================
# HUB · 山门夜境
# ===========================================================================
func build_hub() -> void:
	_clear()
	biome = "hub"
	_build_platform(Color(0.33, 0.33, 0.42), Color("232130"), Color("1a1826"), Color(0.92, 0.94, 1.0), -0.27, "light/cloud_hub.png")
	# 山门三面高墙 + 远端两座角楼（牌坊之后为墙，形成「山门院落」的围合感）
	_build_walls(16.6, 2.5, Color(0.115, 0.115, 0.16), Color(0.20, 0.20, 0.27), Color(0.45, 0.80, 1.0), ["N", "W", "E"], [[-1, -1], [1, -1]], 5.6)

	# 大道石板 · 中轴
	_ground_disc(TEX + "rune_circle.png", Color(0.42, 0.72, 1.0, 0.17), 7.2, 0.035, true)
	_ground_disc(TEX + "glow_ring.png", Color(0.35, 0.62, 1.0, 0.13), 8.6, 0.03, true)

	# ---- 山门牌坊 ----
	_place("gate_paifang.glb", Vector3(0, 0.02, -10.9), 0.0, 1.10)
	_pillar(Vector3(-3.9, 0.02, -10.2), 1.06, 0.0)
	_pillar(Vector3(3.9, 0.02, -10.2), 1.06, 0.0)
	# 牌坊前两座大火盆：一盏带实时阴影（牌坊/柱影斜投石阶），两盏都带地面光池与丁达尔光柱
	_brazier(Vector3(-5.9, 0.02, -8.7), 1.10, Color(1.0, 0.50, 0.20), 2.7, 10.5, false, 10.0, 4.0)
	_brazier(Vector3(5.9, 0.02, -8.7), 1.10, Color(1.0, 0.50, 0.20), 2.7, 10.5, false, 10.0, 4.0)
	_smoke_at(Vector3(-5.9, 2.2, -8.7), Color(0.55, 0.42, 0.35, 0.22), 7, 3.6, 0.85)
	_smoke_at(Vector3(5.9, 2.2, -8.7), Color(0.55, 0.42, 0.35, 0.22), 7, 3.6, 0.85)

	# ---- 静修台（西） ----
	var dais_c := HUB_POINTS["cultivate"]
	_cylinder(2.55, 2.75, 0.26, Vector3(dais_c.x, 0.13, dais_c.z), _flat_mat(Color(0.16, 0.15, 0.22), 0.98), 36)
	_cylinder(2.55, 2.55, 0.05, Vector3(dais_c.x, 0.27, dais_c.z), _flat_mat(Color(0.22, 0.20, 0.30), 0.9), 36)
	var rune := MeshInstance3D.new()
	var rq := QuadMesh.new()
	rq.size = Vector2(4.7, 4.7)
	rune.mesh = rq
	rune.material_override = _tex_mat(TEX + "rune_circle.png", Color(0.42, 0.86, 1.0, 0.58), true, false, 1.0, true)
	rune.rotation_degrees = Vector3(-90, 0, 0)
	rune.position = Vector3(dais_c.x, 0.305, dais_c.z)
	rune.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rune)
	var dais_glow := FxUtil.ground_quad(TEX + "soft_circle.png", Color(0.25, 0.62, 0.95, 0.22), Vector2(7.0, 7.0), true)
	dais_glow.position = Vector3(dais_c.x, 0.30, dais_c.z)
	add_child(dais_glow)
	_fire_light(Vector3(dais_c.x, 1.1, dais_c.z), Color(0.42, 0.80, 1.0), 2.0, 7.0, false, 7.5, 0.0)
	_place("stone_lantern.glb", Vector3(dais_c.x - 3.3, 0.02, dais_c.z + 0.6), 0.0, 1.0)
	_place("stone_lantern.glb", Vector3(dais_c.x + 3.3, 0.02, dais_c.z + 0.6), 0.0, 1.0)
	# master NPC marker: cold lotus flame
	_motes(FxUtil.SPR_DIR + "sparkle_a.png", Color(0.55, 0.90, 1.0, 0.85), true, 14, 3.6, Vector3(1.2, 0.9, 1.0), HUB_POINTS["master"] + Vector3(0, 1.0, 0), Vector3.UP, 60.0, 0.15, 0.6, 0.10, 0.22, Vector3(0, 0.25, 0))

	# ---- 天机碑（西北庭院）：赛博霓虹功法碑，四职业与 BD 总枢纽 ----
	var bd_c: Vector3 = HUB_POINTS["bd_hub"]
	_cylinder(1.35, 1.6, 0.32, Vector3(bd_c.x, 0.16, bd_c.z), _flat_mat(Color(0.14, 0.13, 0.20), 0.85), 8)
	_cylinder(1.0, 1.2, 0.24, Vector3(bd_c.x, 0.42, bd_c.z), _flat_mat(Color(0.22, 0.20, 0.30), 0.8), 8)
	var mono := MeshInstance3D.new()
	var mbm := BoxMesh.new()
	mbm.size = Vector3(1.55, 2.9, 0.56)
	mono.mesh = mbm
	var mmon := _flat_mat(Color(0.09, 0.10, 0.16), 0.55)
	mono.material_override = mmon
	mono.position = Vector3(bd_c.x, 1.85, bd_c.z)
	mono.rotation_degrees.z = -4.0
	add_child(mono)
	var neon_m := StandardMaterial3D.new()
	neon_m.albedo_color = Color("64e8ff")
	neon_m.emission_enabled = true
	neon_m.emission = Color("3ad8ff")
	neon_m.emission_energy_multiplier = 2.6
	for side_x in [-0.82, 0.82]:
		var bar := MeshInstance3D.new()
		var bbm := BoxMesh.new()
		bbm.size = Vector3(0.07, 2.75, 0.62)
		bar.mesh = bbm
		bar.material_override = neon_m
		bar.position = Vector3(bd_c.x + float(side_x), 1.86, bd_c.z)
		bar.rotation_degrees.z = -4.0
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bar)
	var core := MeshInstance3D.new()
	var csm := SphereMesh.new()
	csm.radius = 0.32
	csm.height = 0.64
	core.mesh = csm
	core.material_override = neon_m
	core.position = Vector3(bd_c.x, 3.65, bd_c.z)
	add_child(core)
	var bd_glow := FxUtil.ground_quad(TEX + "glow_ring.png", Color(0.25, 0.85, 1.0, 0.32), Vector2(6.2, 6.2), true)
	bd_glow.position = Vector3(bd_c.x, 0.05, bd_c.z)
	add_child(bd_glow)
	_fire_light(Vector3(bd_c.x, 2.4, bd_c.z + 0.8), Color(0.30, 0.86, 1.0), 2.6, 8.5, false, 8.0, 2.0)
	_motes(FxUtil.SPR_DIR + "sparkle_a.png", Color(0.45, 0.92, 1.0, 0.85), true, 16, 3.2, Vector3(1.1, 0.6, 0.5), Vector3(bd_c.x, 1.4, bd_c.z + 0.4), Vector3.UP, 40.0, 0.4, 1.2, 0.08, 0.18, Vector3(0, 0.35, 0))

	# ---- 铸剑炉（东） ----
	var fg_c := HUB_POINTS["forge"]
	_cylinder(1.5, 1.75, 0.5, Vector3(fg_c.x, 0.25, fg_c.z), _flat_mat(Color(0.19, 0.15, 0.15), 0.95), 24)
	_place("brazier.glb", Vector3(fg_c.x, 0.02, fg_c.z), 30.0, 1.95)
	_fire_light(Vector3(fg_c.x, 2.6, fg_c.z), Color(1.0, 0.45, 0.16), 3.4, 11.5, true, 12.0, 5.0)
	var forge_glow := FxUtil.ground_quad(TEX + "glow_ring.png", Color(1.0, 0.45, 0.18, 0.28), Vector2(7.4, 7.4), true)
	forge_glow.position = Vector3(fg_c.x, 0.045, fg_c.z)
	add_child(forge_glow)
	# sword rack: blades driven into the stone around the forge
	for sd in [[-1.5, 0.9, 14.0, 0.95], [1.5, 1.0, -12.0, 1.05], [1.25, -1.45, 22.0, 0.9], [-1.35, -1.2, -18.0, 1.0]]:
		var sw := _place("sword.glb", Vector3(fg_c.x + float(sd[0]), 0.28, fg_c.z + float(sd[1])), float(sd[2]), float(sd[3]))
		sw.rotation_degrees.z = 180.0
		sw.rotation_degrees.x = 180.0
	_smoke_at(Vector3(fg_c.x, 2.8, fg_c.z), Color(0.6, 0.34, 0.2, 0.22), 9, 3.2, 1.15)
	_place("stone_lantern.glb", Vector3(fg_c.x + 3.2, 0.02, fg_c.z + 1.0), 0.0, 1.0)

	# ---- 古传送阵（南） ----
	var pt_c := HUB_POINTS["portal"]
	_ground_disc(TEX + "rune_circle.png", Color(0.86, 0.24, 0.44, 0.58), 5.9, 0.04, true)
	var pt2 := FxUtil.ground_quad(TEX + "rune_circle.png", Color(0.6, 0.85, 1.0, 0.20), Vector2(4.2, 4.2), true)
	pt2.position = Vector3(pt_c.x, 0.05, pt_c.z)
	add_child(pt2)
	var pt3 := FxUtil.ground_quad(TEX + "soft_circle.png", Color(0.72, 0.16, 0.34, 0.26), Vector2(5.4, 5.4), true)
	pt3.position = Vector3(pt_c.x, 0.035, pt_c.z)
	add_child(pt3)
	_pillar(Vector3(pt_c.x - 3.3, 0.02, pt_c.z), 0.88, 0.0)
	_pillar(Vector3(pt_c.x + 3.3, 0.02, pt_c.z), 0.88, 0.0)
	_fire_light(Vector3(pt_c.x, 1.6, pt_c.z), Color(0.86, 0.28, 0.62), 2.4, 8.5, false, 8.0, 3.4)
	# rising blood-violet wisps from the portal
	_motes(FxUtil.SPR_DIR + "sparkle_a.png", Color(0.95, 0.35, 0.6, 0.85), true, 16, 2.8, Vector3(1.9, 0.1, 1.9), Vector3(pt_c.x, 0.15, pt_c.z), Vector3.UP, 18.0, 0.7, 1.7, 0.09, 0.2, Vector3(0, 0.4, 0))
	_motes(FxUtil.SPR_DIR + "star_a.png", Color(0.55, 0.85, 1.0, 0.7), true, 10, 2.2, Vector3(1.4, 0.1, 1.4), Vector3(pt_c.x, 0.15, pt_c.z), Vector3.UP, 30.0, 0.5, 1.2, 0.08, 0.16, Vector3(0, 0.2, 0))

	# ---- 墨宝阁（西南）：三枚悬空墨珠（火 / 金 / 水），装配墨宝、墨灵化形 ----
	var rl_c := HUB_POINTS["relics"]
	_ground_disc(TEX + "rune_circle.png", Color(0.92, 0.74, 0.36, 0.34), 4.8, 0.04, true)
	_cylinder(1.15, 1.35, 0.42, Vector3(rl_c.x, 0.21, rl_c.z), _flat_mat(Color(0.15, 0.15, 0.21), 0.95), 20)
	_cylinder(0.92, 1.0, 0.12, Vector3(rl_c.x, 0.48, rl_c.z), _flat_mat(Color(0.24, 0.22, 0.30), 0.9), 20)
	var orb_cols := [Color(0.96, 0.42, 0.28), Color(0.93, 0.78, 0.36), Color(0.40, 0.68, 0.96)]
	for oi in 3:
		var ang := TAU * float(oi) / 3.0 + 0.5
		var sm := SphereMesh.new()
		sm.radius = 0.23
		sm.height = 0.46
		sm.radial_segments = 16
		sm.rings = 8
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(0.08, 0.08, 0.1)
		mm.emission_enabled = true
		mm.emission = orb_cols[oi]
		mm.emission_energy_multiplier = 2.2
		mm.roughness = 0.3
		mi.material_override = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(rl_c.x + cos(ang) * 0.62, 1.28 + 0.14 * float(oi), rl_c.z + sin(ang) * 0.62)
		add_child(mi)
		var ohalo := FxUtil.billboard(FxUtil.TEX_DIR + "soft_circle.png", Color(orb_cols[oi].r, orb_cols[oi].g, orb_cols[oi].b, 0.5), 1.5, true)
		ohalo.position = mi.position
		add_child(ohalo)
	_fire_light(Vector3(rl_c.x, 1.7, rl_c.z), Color(1.0, 0.78, 0.42), 2.0, 7.0, false, 5.5, 0.0)
	_motes(FxUtil.SPR_DIR + "sparkle_a.png", Color(1.0, 0.86, 0.5, 0.8), true, 12, 3.0, Vector3(1.4, 0.8, 1.4), Vector3(rl_c.x, 1.2, rl_c.z), Vector3.UP, 60.0, 0.1, 0.4, 0.08, 0.18, Vector3(0, 0.3, 0))

	# ---- side props ----
	for p in [Vector2(-12.6, -2.0), Vector2(-12.4, 4.4), Vector2(13.6, -1.4), Vector2(12.6, 4.2), Vector2(-10.2, -8.6), Vector2(10.4, -8.6)]:
		_place("bamboo.glb", Vector3(p.x, 0.0, p.y), randf_range(0.0, 360.0), randf_range(1.05, 1.3))
	for m in [[-13.6, -7.2, 1.15, 20.0], [13.8, -7.0, 1.1, 140.0], [-14.6, 2.2, 0.95, 250.0], [14.4, 1.6, 1.0, 60.0]]:
		_place("maple.glb", Vector3(float(m[0]), 0.0, float(m[1])), float(m[3]), float(m[2]))
	for pn in [[-8.8, -12.6, 1.35, 0.0], [9.0, -12.8, 1.28, 180.0], [-15.2, -5.0, 1.2, 40.0], [15.4, -4.2, 1.16, 200.0]]:
		_place("pine.glb", Vector3(float(pn[0]), 0.0, float(pn[1])), float(pn[3]), float(pn[2]))
	for c in [[2.9, -8.6, 1.1], [-2.9, -8.6, 1.1], [10.0, 3.4, 1.05]]:
		_place("censer.glb", Vector3(float(c[0]), 0.02, float(c[1])), randf_range(-20.0, 20.0), float(c[2]))
		_smoke_at(Vector3(float(c[0]), 1.55, float(c[1])), Color(0.72, 0.72, 0.8, 0.26), 8, 3.6, 1.0)
	for r in [[9.4, 8.2, 1.05, 20.0], [-9.6, 8.0, 1.1, 140.0], [12.4, -8.0, 1.35, 80.0], [-12.6, -8.2, 1.4, 260.0], [-11.4, 9.2, 0.9, 200.0], [11.6, 9.4, 0.85, 300.0]]:
		_place("rock.glb", Vector3(float(r[0]), 0.0, float(r[1])), float(r[3]), float(r[2]))
	for c2 in [[-16.4, 2.6, -9.4, 2.9, 20.0], [16.4, 1.8, -8.6, 2.7, -15.0], [-18.0, 1.2, 3.6, 2.4, 60.0], [18.0, 2.9, 3.2, 2.2, 110.0], [19.6, -0.8, -0.4, 2.6, 30.0], [-19.8, -0.2, -1.8, 2.6, 200.0]]:
		_place("cloud.glb", Vector3(float(c2[0]), float(c2[1]), float(c2[2])), float(c2[4]), float(c2[3]))

	_build_backdrop([Color("262a46"), Color("1e2138"), Color("2c2f4e"), Color("20233c")])
	_moon(Vector3(19.0, 21.0, -48.0), 15.0, Color(0.86, 0.90, 1.0, 0.96))
	# 光影分层：近地流动雾带 + 墙外夜雾带（冷青月色）
	_ground_mist(Color(0.50, 0.60, 1.0), 0.15, 3)
	_mist_walls(Color(0.42, 0.52, 0.95), 0.24)

	# P4 动态光影：巡游引魂灯（会走的点光源 + 拖尾光尘）；牌坊两侧飘动旗幡（顶点风摆布料）
	_roam_glow(Color(0.56, 0.84, 1.0), Vector3(0.0, 0.0, -1.5), 7.6, 5.6, 2.9, 0.42, 1.8, 11.0)
	_banner(Vector3(-2.35, 4.0, -10.4), Vector2(0.95, 2.3), Color(0.36, 0.07, 0.07), Color(0.86, 0.70, 0.38), 0.0)
	_banner(Vector3(2.35, 4.0, -10.4), Vector2(0.95, 2.3), Color(0.36, 0.07, 0.07), Color(0.86, 0.70, 0.38), 0.0)

	# ---- WorkBuddy《九泉引灯录》归宿：墙外云海上的「归墟门庭」（雕龙石门大殿 + 水榭 + 渡船 + 石灯 + 彼岸花）----
	_place("scene_guixu.glb", Vector3(0.0, 1.1, -20.6), 0.0, 1.95)
	_place("scene_guixu.glb", Vector3(-11.6, 0.8, -18.4), -16.0, 0.95)
	_place("scene_guixu.glb", Vector3(11.8, 0.6, -18.2), 18.0, 0.90)
	_build_hub_secret_portals()
	# ---- GitHub KayKit CC0 山门器物点缀（酒坛/木箱/长案烛台/战旗/灯柱，避让 7 处功能点）----
	for bp in [Vector3(-13.6, 0.0, 2.2), Vector3(13.4, 0.0, 1.8), Vector3(13.2, 0.0, -9.6), Vector3(-13.2, 0.0, -10.8)]:
		_kk("kk_barrel", bp, 25.0, 0.42)
		_kk("kk_keg", bp + Vector3(0.95, 0.0, -0.55), -40.0, 0.34)
		_kk("kk_crates", bp + Vector3(-0.75, 0.0, 1.15), 12.0, 0.36)
	_kk("kk_banner_red", Vector3(-6.2, 0.02, -12.6), 0.0, 1.05)
	_kk("kk_banner_red", Vector3(6.2, 0.02, -12.6), 0.0, 1.05)
	_kk("kk_banner_blue", Vector3(-11.0, 0.02, 8.4), 40.0, 0.95)
	_kk("kk_banner_blue", Vector3(11.0, 0.02, 8.4), -40.0, 0.95)
	# 墨宝阁外茶案：桌面高 1.886*s
	var mt: Node3D = _kk("kk_table_med", Vector3(-10.8, 0.02, 1.4), 22.0, 0.5)
	_kk("kk_candle_triple", Vector3(-10.8, 1.886 * 0.5, 1.4), 0.0, 0.42)
	_kk("kk_coins_m", Vector3(-10.4, 1.886 * 0.5, 1.85), 0.0, 0.32)
	_kk("kk_lantern", Vector3(-11.3, 1.886 * 0.5, 1.05), 0.0, 0.62)
	_kk("kk_chest_gold", Vector3(12.4, 0.02, -7.4), -35.0, 0.52)

	# ---- particles ----
	_motes(TEX + "soft_circle.png", Color(1.0, 0.55, 0.25, 0.85), true, 26, 7.0, Vector3(13.0, 0.5, 9.0), Vector3(0.0, 1.2, 0.0), Vector3.UP, 20.0, 0.25, 0.8, 0.07, 0.16, Vector3(0.15, 0.45, 0.05))
	_motes(FxUtil.SPR_DIR + "sparkle_a.png", Color(0.62, 0.86, 1.0, 0.7), true, 20, 6.0, Vector3(13.0, 2.0, 9.0), Vector3(0.0, 2.6, 0.0), Vector3.UP, 180.0, 0.1, 0.45, 0.08, 0.2, Vector3(0.0, 0.12, 0.0))
	_motes(TEX + "soft_circle.png", Color(0.85, 0.30, 0.26, 0.75), false, 10, 12.0, Vector3(15.0, 0.5, 10.0), Vector3(0.0, 8.5, -1.0), Vector3(0.35, -1.0, 0.1), 26.0, 0.4, 1.1, 0.10, 0.20, Vector3(0.4, -1.1, 0.15))


# ===========================================================================
# COMBAT ARENAS
# ===========================================================================
func build() -> void:
	build_arena("bagua")


func build_arena(b: String) -> void:
	_clear()
	biome = b
	match b:
		"bamboo":
			_build_bamboo()
		"palace":
			_build_palace()
		"swordtomb":
			_build_swordtomb()
		"crypt":
			_build_crypt()
		_:
			_build_bagua()


func _build_bagua() -> void:
	_build_platform(Color(0.30, 0.29, 0.40), Color("221f30"), Color("181624"), Color(0.82, 0.74, 0.98), -0.27, "light/cloud_bagua.png")
	_kk_dress_bagua()
	# 四面高墙 + 四角角楼 + 前景柱：把露天圆台改造成「哈迪斯式暗夜石室大殿」
	_build_walls(15.7, 2.7, Color(0.105, 0.10, 0.15), Color(0.185, 0.18, 0.26), Color(0.62, 0.42, 1.0), ["N", "S", "E", "W"], [[-1, -1], [1, -1], [-1, 1], [1, 1]], 6.8)
	_build_foreground_framing(Color(1.0, 0.52, 0.24))
	# 八卦盘：受光 + 法线（阵纹刻槽被火盆与紫月刻出凹凸）
	_ground_disc(TEX + "bagua_disc.png", Color(0.46, 0.42, 0.46, 0.94), 15.2, 0.03, false, 1.0, LIGHT + "bagua_disc_n.png")
	_ground_disc(TEX + "rune_circle.png", Color(0.55, 0.34, 0.92, 0.24), 15.6, 0.042, true)

	_place("gate_paifang.glb", Vector3(0, 0.02, -11.6), 0.0, 1.12)
	var corners := [Vector2(-8.8, -8.8), Vector2(8.8, -8.8), Vector2(-8.8, 8.8), Vector2(8.8, 8.8)]
	for ci in corners.size():
		var p: Vector2 = corners[ci]
		_pillar(Vector3(p.x, 0.02, p.y), 1.02, 0.0)
		# 仅一盏火盆带实时阴影（Compatibility 全向阴影走 CubeMap，6 面渲染，核显上控制盏数保帧率）；其余只留光池 + 光柱
		_brazier(Vector3(p.x * 0.82, 0.02, p.y * 0.82), 1.0, Color(1.0, 0.48, 0.22), 2.2, 8.6, ci == 0, 8.6, 3.2)
	for p in [Vector2(8.7, 4.9), Vector2(-8.7, 4.9), Vector2(9.4, -4.2), Vector2(-9.4, -4.2)]:
		_place("stone_lantern.glb", Vector3(p.x, 0.02, p.y), 0.0, 1.05)
	for c in [[2.9, -9.0, 1.1], [-2.9, -9.0, 1.1], [9.4, 8.4, 1.1]]:
		_place("censer.glb", Vector3(float(c[0]), 0.02, float(c[1])), randf_range(-20.0, 20.0), float(c[2]))
		_smoke_at(Vector3(float(c[0]), 1.55, float(c[1])), Color(0.55, 0.5, 0.68, 0.26), 7, 3.5, 1.0)
	for b2 in [[11.6, -3.2, 1.3, 10.0], [-11.7, -3.0, 1.24, 80.0], [12.2, 4.8, 1.2, 140.0], [-12.2, 4.6, 1.28, 220.0], [10.0, -8.6, 1.06, 35.0], [-10.2, -8.4, 1.1, 300.0]]:
		_place("bamboo.glb", Vector3(float(b2[0]), 0.0, float(b2[1])), float(b2[3]), float(b2[2]))
	for m in [[13.2, -6.8, 1.15, 15.0], [-13.3, -6.6, 1.12, 130.0], [-14.0, 2.6, 0.95, 250.0], [14.0, 2.4, 0.95, 60.0]]:
		_place("maple.glb", Vector3(float(m[0]), 0.0, float(m[1])), float(m[3]), float(m[2]))
	for pn in [[-6.8, -13.0, 1.32, 0.0], [7.2, -13.2, 1.26, 180.0], [-15.4, -6.2, 1.2, 40.0], [15.6, -5.4, 1.16, 200.0]]:
		_place("pine.glb", Vector3(float(pn[0]), 0.0, float(pn[1])), float(pn[3]), float(pn[2]))
	for r in [[9.0, 8.6, 1.0, 20.0], [-9.2, 8.4, 1.05, 140.0], [13.0, -8.4, 1.34, 80.0], [-13.1, -8.2, 1.38, 260.0]]:
		_place("rock.glb", Vector3(float(r[0]), 0.0, float(r[1])), float(r[3]), float(r[2]))
	for c2 in [[-16.6, 2.6, -9.6, 2.9, 20.0], [16.6, 1.7, -8.8, 2.7, -15.0], [-18.2, 1.2, 3.6, 2.4, 60.0], [18.2, 2.9, 3.2, 2.2, 110.0], [-20.2, -0.6, -0.2, 2.6, 30.0], [20.4, 0.0, -1.6, 2.6, 200.0], [13.2, -1.4, 10.4, 2.0, 70.0], [-13.6, -1.2, 10.0, 2.2, 280.0], [4.2, -2.0, 12.8, 1.7, 100.0]]:
		_place("cloud.glb", Vector3(float(c2[0]), float(c2[1]), float(c2[2])), float(c2[4]), float(c2[3]))
	_build_backdrop([Color("23233e"), Color("1b1c33"), Color("2a2a4a"), Color("1f2039")])
	_moon(Vector3(-17.0, 22.0, -50.0), 12.0, Color(0.70, 0.72, 1.0, 0.92))
	# 光影分层：近地妖雾带 + 墙外紫雾
	_ground_mist(Color(0.56, 0.44, 1.0), 0.16, 3)
	_mist_walls(Color(0.52, 0.40, 0.98), 0.24)
	# P4 动态光影 / 旗幡 / 余烬粒子
	_roam_glow(Color(0.68, 0.50, 1.0), Vector3(0.0, 0.0, -1.2), 7.2, 5.6, 2.9, 0.5, 1.7, 11.0)
	_banner(Vector3(-7.4, 2.05, -14.86), Vector2(1.0, 1.9), Color(0.20, 0.13, 0.34), Color(0.74, 0.62, 0.98), 0.0)
	_banner(Vector3(7.4, 2.05, -14.86), Vector2(1.0, 1.9), Color(0.20, 0.13, 0.34), Color(0.74, 0.62, 0.98), 0.0)
	_motes(VFX_PACK + "slash_ember.png", Color(1.0, 0.64, 0.34, 0.9), true, 16, 6.0, Vector3(12.0, 0.4, 8.0), Vector3(0.0, 1.0, 0.0), Vector3.UP, 30.0, 0.3, 0.9, 0.10, 0.2, Vector3(0.2, 0.8, 0.1))
	# ---- WorkBuddy《九泉引灯录》：墙外悬空「星槎玉京」（白玉台 / 牌坊 / 钟亭 / 星槎 / 云松）----
	_place("scene_yujing.glb", Vector3(0.0, 2.4, -22.2), 0.0, 1.85)
	_place("scene_yujing.glb", Vector3(-12.6, 1.8, -19.8), 14.0, 0.85)
	_place("scene_yujing.glb", Vector3(12.8, 1.6, -19.6), -16.0, 0.82)
	# ambience: violet motes + embers + red petals
	_motes(TEX + "soft_circle.png", Color(1.0, 0.52, 0.25, 0.85), true, 22, 6.5, Vector3(13.0, 0.5, 9.0), Vector3(0.0, 1.2, 0.0), Vector3.UP, 20.0, 0.25, 0.8, 0.07, 0.16, Vector3(0.12, 0.42, 0.05))
	_motes(FxUtil.SPR_DIR + "sparkle_a.png", Color(0.72, 0.55, 1.0, 0.65), true, 18, 6.0, Vector3(13.0, 2.0, 9.0), Vector3(0.0, 2.4, 0.0), Vector3.UP, 180.0, 0.1, 0.45, 0.08, 0.2, Vector3(0.0, 0.1, 0.0))
	_motes(TEX + "soft_circle.png", Color(0.88, 0.30, 0.24, 0.8), false, 26, 11.0, Vector3(16.0, 0.5, 10.5), Vector3(0.0, 9.0, -1.0), Vector3(0.35, -1.0, 0.1), 26.0, 0.5, 1.4, 0.10, 0.22, Vector3(0.4, -1.3, 0.18))


func _build_bamboo() -> void:
	_build_platform(Color(0.22, 0.30, 0.29), Color("172422"), Color("101b1a"), Color(0.95, 0.70, 0.70), -0.27, "light/cloud_bamboo.png")
	_kk_dress_bamboo()
	_build_walls(15.7, 2.5, Color(0.085, 0.12, 0.115), Color(0.15, 0.21, 0.20), Color(0.42, 0.95, 0.78), ["N", "S", "E", "W"], [[-1, -1], [1, -1], [-1, 1], [1, 1]], 6.4)
	_build_foreground_framing(Color(0.55, 1.0, 0.72), 0.3)
	_ground_disc(TEX + "rune_circle.png", Color(0.45, 0.95, 0.80, 0.42), 13.0, 0.04, true)
	_ground_disc(TEX + "soft_circle.png", Color(0.10, 0.22, 0.20, 0.55), 26.0, 0.028, false)

	# dense bamboo forest ring (deterministic)
	for i in 26:
		var a: float = TAU * float(i) / 26.0 + 0.11 * sin(float(i) * 2.7)
		var rr: float = 14.4 + 0.9 * sin(float(i) * 1.9) + (0.9 if i % 4 == 0 else 0.0)
		_place("bamboo.glb", Vector3(cos(a) * rr, 0.0, sin(a) * rr), float((i * 53) % 360), 1.22 + 0.22 * sin(float(i) * 1.3))
	for i in 10:
		var a2: float = TAU * float(i) / 10.0 + 0.42
		var rr2: float = 11.2 + 0.7 * sin(float(i) * 2.3)
		_place("bamboo.glb", Vector3(cos(a2) * rr2, 0.0, sin(a2) * rr2), float((i * 97) % 360), 1.12 + 0.14 * sin(float(i) * 0.9))
	for p in [Vector2(-4.4, -9.8), Vector2(4.4, -9.8)]:
		_place("stone_lantern.glb", Vector3(p.x, 0.02, p.y), 0.0, 1.05)
	var jade_braziers := [Vector2(-8.2, 5.4), Vector2(8.2, 5.4), Vector2(-8.4, -5.2), Vector2(8.4, -5.2)]
	for bi in jade_braziers.size():
		var bp: Vector2 = jade_braziers[bi]
		_brazier(Vector3(bp.x, 0.02, bp.y), 0.98, Color(0.55, 1.0, 0.68), 2.5, 9.6, bi == 2, 9.2, 2.8)
	for m in [[-12.4, -6.4, 1.05, 15.0], [12.6, -6.2, 1.0, 130.0], [0.0, -12.2, 0.95, 40.0]]:
		_place("maple.glb", Vector3(float(m[0]), 0.0, float(m[1])), float(m[3]), float(m[2]))
	for r in [[9.4, 8.0, 1.0, 20.0], [-9.6, 7.8, 1.05, 140.0], [12.8, 3.6, 1.3, 80.0], [-13.0, 3.2, 1.34, 260.0], [3.4, 11.0, 0.9, 200.0], [-3.6, 10.8, 0.95, 300.0]]:
		_place("rock.glb", Vector3(float(r[0]), 0.0, float(r[1])), float(r[3]), float(r[2]))
	for c in [[-17.0, 0.4, -3.0, 2.4], [17.2, 0.6, -2.4, 2.4], [14.6, -1.6, 8.4, 1.9], [-14.8, -1.4, 8.8, 1.9]]:
		_place("cloud.glb", Vector3(float(c[0]), float(c[1]), float(c[2])), randf_range(0.0, 360.0), float(c[3]))
	_build_backdrop([Color("1c2a2c"), Color("14201f"), Color("22302f"), Color("18262a")])
	_moon(Vector3(-18.0, 21.0, -50.0), 15.0, Color(1.0, 0.30, 0.24, 0.96))
	# 光影分层：竹林青雾带 + 墙外赤月雾（青与红对冲）
	_ground_mist(Color(0.32, 0.90, 0.76), 0.15, 3)
	_mist_walls(Color(0.80, 0.32, 0.36), 0.22)
	# P4 动态光影 / 旗幡 / 漫天落叶粒子
	_roam_glow(Color(0.52, 1.0, 0.74), Vector3(0.0, 0.0, -0.6), 7.6, 6.0, 2.6, 0.46, 1.7, 11.0)
	_banner(Vector3(-7.4, 1.95, -14.86), Vector2(1.0, 1.8), Color(0.07, 0.19, 0.16), Color(0.50, 0.92, 0.76), 0.0)
	_banner(Vector3(7.4, 1.95, -14.86), Vector2(1.0, 1.8), Color(0.07, 0.19, 0.16), Color(0.50, 0.92, 0.76), 0.0)
	_motes(VFX_PACK + "slash_petal.png", Color(0.96, 0.44, 0.36, 0.92), false, 24, 11.0, Vector3(15.0, 0.5, 10.0), Vector3(0.0, 8.2, -1.0), Vector3(0.35, -1.0, 0.12), 24.0, 0.4, 1.2, 0.14, 0.28, Vector3(0.35, -1.05, 0.2))
	# ---- WorkBuddy《九泉引灯录》：墙外「黄泉芦野」（石碑群 / 石拱桥 / 垂柳 / 芦草 / 提灯 / 鬼火）----
	_place("scene_huangquan.glb", Vector3(-0.8, 0.7, -20.2), 8.0, 1.9)
	_place("scene_huangquan.glb", Vector3(-11.8, 0.4, -17.8), 24.0, 0.9)
	_place("scene_huangquan.glb", Vector3(11.8, 0.3, -18.0), -22.0, 0.86)
	# drifting blood-red fog + crimson leaves + jade fireflies
	_motes(TEX + "soft_circle.png", Color(0.85, 0.12, 0.12, 0.20), true, 16, 10.0, Vector3(12.0, 0.7, 8.0), Vector3(0.0, 0.9, 0.0), Vector3.UP, 40.0, 0.15, 0.5, 1.6, 3.2, Vector3(0.18, 0.04, 0.06))
	_motes(TEX + "soft_circle.png", Color(0.95, 0.28, 0.20, 0.85), false, 30, 9.0, Vector3(15.0, 0.5, 10.0), Vector3(0.0, 8.6, -1.0), Vector3(0.3, -1.0, 0.12), 26.0, 0.5, 1.5, 0.10, 0.2, Vector3(0.35, -1.2, 0.2))
	_motes(FxUtil.SPR_DIR + "sparkle_a.png", Color(0.55, 1.0, 0.82, 0.7), true, 18, 5.0, Vector3(12.0, 1.6, 8.0), Vector3(0.0, 2.0, 0.0), Vector3.UP, 180.0, 0.1, 0.4, 0.08, 0.18, Vector3(0.0, 0.14, 0.0))


func _build_palace() -> void:
	_build_platform(Color(0.33, 0.24, 0.25), Color("281b22"), Color("1d1419"), Color(0.95, 0.76, 0.68), -0.27, "light/cloud_palace.png")
	_kk_dress_palace()
	_build_walls(15.7, 3.1, Color(0.13, 0.085, 0.095), Color(0.23, 0.15, 0.16), Color(1.0, 0.35, 0.28), ["N", "S", "E", "W"], [[-1, -1], [1, -1], [-1, 1], [1, 1]], 7.6)
	_build_foreground_framing(Color(1.0, 0.36, 0.22), 0.3)
	_ground_disc(TEX + "bagua_disc.png", Color(0.38, 0.25, 0.26, 0.94), 15.2, 0.03, false, 1.0, LIGHT + "bagua_disc_n.png")
	_ground_disc(TEX + "rune_circle.png", Color(0.95, 0.22, 0.20, 0.44), 15.8, 0.044, true)
	_ground_disc(TEX + "soft_circle.png", Color(0.55, 0.06, 0.06, 0.28), 17.0, 0.036, true)

	_place("gate_paifang.glb", Vector3(0, 0.02, -12.0), 0.0, 1.18)
	# colonnade: 8 pillars in an inner ring
	for i in 8:
		var a: float = TAU * (float(i) + 0.5) / 8.0
		var rr: float = 10.9
		_pillar(Vector3(cos(a) * rr, 0.02, sin(a) * rr), 1.08, float((i * 45) % 360))
	var red_braziers := [Vector2(-8.6, 4.2), Vector2(8.6, 4.2), Vector2(-7.4, -7.4), Vector2(7.4, -7.4)]
	for bri in red_braziers.size():
		var rp: Vector2 = red_braziers[bri]
		_brazier(Vector3(rp.x, 0.02, rp.y), 1.22, Color(1.0, 0.32, 0.20), 2.8, 10.0, bri == 2, 9.8, 3.8)
	for p in [Vector2(-3.4, -9.4), Vector2(3.4, -9.4)]:
		_place("censer.glb", Vector3(p.x, 0.02, p.y), randf_range(-15.0, 15.0), 1.2)
		_smoke_at(Vector3(p.x, 1.7, p.y), Color(0.42, 0.22, 0.26, 0.32), 9, 3.2, 1.25)
	for p in [Vector2(-9.8, 1.0), Vector2(9.8, 1.0), Vector2(-6.0, 9.6), Vector2(6.0, 9.6)]:
		_place("stone_lantern.glb", Vector3(p.x, 0.02, p.y), 0.0, 1.08)
	for m in [[-13.2, -6.6, 1.08, 15.0], [13.4, -6.4, 1.05, 130.0]]:
		_place("maple.glb", Vector3(float(m[0]), 0.0, float(m[1])), float(m[3]), float(m[2]))
	for r in [[10.2, 9.0, 1.1, 20.0], [-10.4, 8.8, 1.15, 140.0], [13.4, 4.4, 1.3, 80.0], [-13.6, 4.2, 1.34, 260.0]]:
		_place("rock.glb", Vector3(float(r[0]), 0.0, float(r[1])), float(r[3]), float(r[2]))
	for c2 in [[-17.0, 2.8, -10.0, 3.0], [17.0, 2.0, -9.2, 2.8], [-18.6, 1.4, 3.4, 2.4], [18.6, 3.0, 3.0, 2.2], [-20.6, -0.4, -0.4, 2.6], [20.8, 0.2, -1.8, 2.6], [13.6, -1.4, 10.6, 2.0], [-14.0, -1.2, 10.2, 2.2]]:
		_place("cloud.glb", Vector3(float(c2[0]), float(c2[1]), float(c2[2])), randf_range(0.0, 360.0), float(c2[3]))
	_build_backdrop([Color("2a1a24"), Color("1e131b"), Color("34202a"), Color("24161f")])
	_moon(Vector3(16.0, 22.0, -50.0), 17.0, Color(0.95, 0.22, 0.20, 0.95))
	# 光影分层：殿内赤雾带 + 墙外血雾
	_ground_mist(Color(0.98, 0.34, 0.26), 0.16, 3)
	_mist_walls(Color(0.92, 0.28, 0.22), 0.23)
	# P4 动态光影 / 旗幡 / 赤色残瓣粒子
	_roam_glow(Color(1.0, 0.44, 0.30), Vector3(0.0, 0.0, -1.0), 7.0, 5.6, 3.0, 0.54, 1.8, 11.5)
	_banner(Vector3(-7.4, 2.2, -14.86), Vector2(1.0, 2.0), Color(0.32, 0.07, 0.07), Color(0.92, 0.74, 0.42), 0.0)
	_banner(Vector3(7.4, 2.2, -14.86), Vector2(1.0, 2.0), Color(0.32, 0.07, 0.07), Color(0.92, 0.74, 0.42), 0.0)
	_motes(VFX_PACK + "slash_petal.png", Color(0.95, 0.30, 0.24, 0.9), false, 20, 10.0, Vector3(14.0, 0.5, 9.0), Vector3(0.0, 8.6, -1.0), Vector3(0.32, -1.0, 0.12), 24.0, 0.4, 1.1, 0.13, 0.26, Vector3(0.3, -1.0, 0.18))
	# ---- WorkBuddy《九泉引灯录》：墙外「骨瓷窑坊」（红柱瓦檐厂房 / 陶窑 / 陶俑架 / 熔炉）----
	_place("scene_yaofang.glb", Vector3(0.0, 0.9, -23.0), 0.0, 2.1)
	_place("scene_yaofang.glb", Vector3(-12.8, 0.3, -19.2), 26.0, 0.95)
	_place("scene_yaofang.glb", Vector3(13.0, 0.3, -19.0), -26.0, 0.92)
	# 酆都司命坐殿：牌坊之后、正对妖将殿主位的判官座（冕旒司命 + 三途判使）
	_place("siming.glb", Vector3(0.0, 0.06, -14.6), 0.0, 1.75)
	_motes(TEX + "soft_circle.png", Color(1.0, 0.42, 0.20, 0.9), true, 30, 6.0, Vector3(13.0, 0.5, 9.0), Vector3(0.0, 1.2, 0.0), Vector3.UP, 20.0, 0.3, 0.95, 0.07, 0.17, Vector3(0.14, 0.55, 0.04))
	_motes(TEX + "soft_circle.png", Color(0.70, 0.14, 0.12, 0.22), true, 14, 9.0, Vector3(12.0, 0.8, 8.0), Vector3(0.0, 1.0, 0.0), Vector3.UP, 40.0, 0.15, 0.5, 1.8, 3.4, Vector3(0.12, 0.05, 0.04))
	_motes(FxUtil.SPR_DIR + "sparkle_a.png", Color(1.0, 0.45, 0.35, 0.7), true, 14, 4.5, Vector3(12.0, 1.8, 8.0), Vector3(0.0, 2.2, 0.0), Vector3.UP, 180.0, 0.1, 0.4, 0.08, 0.18, Vector3(0.0, 0.2, 0.0))


# ===========================================================================
# GitHub KayKit（CC0）场景资产构建工具与两大秘境 + 主线布景扩展
# ===========================================================================
func _kk(file: String, pos: Vector3, rot_y: float = 0.0, s: float = 1.0, tilt_x: float = 0.0, tilt_z: float = 0.0) -> Node3D:
	var n: Node3D = _place("kaykit/" + file + ".glb", pos, rot_y, s)
	if tilt_x != 0.0 or tilt_z != 0.0:
		n.rotation_degrees.x = tilt_x
		n.rotation_degrees.z = tilt_z
	return n


func _build_hub_secret_portals() -> void:
	# 东北 · 剑冢秘境入口：断剑环绕的青玉碑
	var sp: Vector3 = HUB_POINTS["secret_sword"]
	_ground_disc(TEX + "rune_circle.png", Color(0.42, 0.86, 1.0, 0.72), 5.2, 0.035, true, 1.0, TEX + "rune_circle.png")
	_cylinder(1.15, 1.35, 0.22, sp + Vector3(0, 0.08, 0), _flat_mat(Color("223247"), 0.8), 24)
	_kk("kk_shrine", sp + Vector3(0.0, 0.19, -0.45), 180.0, 1.05)
	for i in 10:
		var ang := TAU * float(i) / 10.0
		var r := 2.05
		_kk("kk_sword_broken", sp + Vector3(cos(ang) * r, -0.05, sin(ang) * r), rad_to_deg(ang) + 90.0, 0.62 + 0.08 * float(i % 3), -14.0 + 4.0 * float(i % 3), 8.0 * sin(ang * 2.0))
	_kk("kk_banner_blue", sp + Vector3(1.95, 0.0, -1.75), -135.0, 0.95)
	_kk("kk_pillar", sp + Vector3(-2.3, 0.0, -1.6), 15.0, 0.85)
	_fire_light(sp + Vector3(0, 2.4, 0.6), Color(0.4, 0.86, 1.0), 3.2, 8.5, false, 1.6, 0.0)
	_motes(FxUtil.SPR_DIR + "sparkle_a.png", Color(0.45, 0.92, 1.0, 0.9), true, 18, 6.0, Vector3(1.6, 0.3, 1.6), sp + Vector3(0, 0.6, 0), Vector3(0, 1, 0), 22.0, 0.3, 0.8, 0.08, 0.16)

	# 西北 · 黄泉陵墓秘境入口：古石函、残碑与幽冥鬼火
	var cp: Vector3 = HUB_POINTS["secret_crypt"]
	_ground_disc(TEX + "rune_circle.png", Color(0.36, 1.0, 0.66, 0.72), 5.2, 0.035, true, 1.0, TEX + "rune_circle.png")
	_cylinder(1.15, 1.35, 0.22, cp + Vector3(0, 0.08, 0), _flat_mat(Color("1d2c26"), 0.8), 24)
	_kk("kk_shrine_candles", cp + Vector3(0.0, 0.19, -0.45), 0.0, 1.05)
	_kk("kk_coffin_dec", cp + Vector3(0.15, 0.19, 0.62), 90.0, 0.42)
	_kk("kk_gravestone", cp + Vector3(-1.85, 0.0, -0.9), 22.0, 0.8, 0.0, 7.0)
	_kk("kk_grave_a", cp + Vector3(1.95, 0.0, -0.7), -24.0, 0.72, 0.0, -8.0)
	_kk("kk_tree_dead_m", cp + Vector3(-2.15, -0.05, -2.05), 40.0, 0.9)
	_kk("kk_skull_candle", cp + Vector3(1.35, 0.0, 1.55), 0.0, 0.65)
	_kk("kk_skull_candle", cp + Vector3(-1.45, 0.0, 1.45), 30.0, 0.62)
	_fire_light(cp + Vector3(0, 2.2, 0.7), Color(0.32, 1.0, 0.62), 3.3, 8.5, false, 1.7, 0.0)
	_motes(FxUtil.SPR_DIR + "sparkle_a.png", Color(0.4, 1.0, 0.65, 0.9), true, 20, 6.5, Vector3(2.0, 0.4, 2.0), cp + Vector3(0, 0.4, 0), Vector3(0, 1, 0), 26.0, 0.35, 0.9, 0.07, 0.15)


func _kk_dress_bagua() -> void:
	# 八卦台外圈：兵器祭架、残剑、石龛与石柱
	for i in 8:
		var a := TAU * (float(i) + 0.5) / 8.0
		var bp := Vector3(cos(a) * 12.6, 0.02, sin(a) * 12.6)
		_kk("kk_pillar_dec", bp, rad_to_deg(a) + 90.0, 1.0)
		if i % 2 == 0:
			_kk("kk_banner_red", bp + Vector3(cos(a + 0.2) * 1.6, 0, sin(a + 0.2) * 1.6), rad_to_deg(a) + 180.0, 1.0)
		else:
			_kk("kk_sword_shield", bp * 0.92, rad_to_deg(a) + 90.0, 0.95)
	for i in 12:
		var a2 := TAU * (float(i) + 0.2) / 12.0
		_kk("kk_sword_broken", Vector3(cos(a2) * 11.3, -0.05, sin(a2) * 11.3), rad_to_deg(a2), 0.58, -16.0, 7.0 * sin(float(i)))
	_kk("kk_shrine", Vector3(-13.8, 0.0, -6.4), 90.0, 1.0)
	_kk("kk_shrine", Vector3(13.8, 0.0, -6.4), -90.0, 1.0)


func _kk_dress_bamboo() -> void:
	# 竹影迷阵：酒坛堆、竹篓木箱、残桌与战旗
	for bp in [Vector3(-11.8, 0.0, -8.4), Vector3(12.2, 0.0, -8.6), Vector3(-11.6, 0.0, 8.8), Vector3(12.0, 0.0, 8.6)]:
		_kk("kk_barrel", bp, 20.0, 0.4)
		_kk("kk_barrel_dec", bp + Vector3(0.9, 0, 0.6), -30.0, 0.34)
		_kk("kk_keg", bp + Vector3(-0.8, 0, 0.7), 55.0, 0.32)
	_kk("kk_table_broken", Vector3(-9.8, 0.02, -11.8), 35.0, 0.65)
	_kk("kk_table_broken", Vector3(10.2, 0.02, 11.6), -145.0, 0.62)
	_kk("kk_banner_blue", Vector3(-13.4, 0.0, 0.6), 90.0, 1.0)
	_kk("kk_banner_blue", Vector3(13.4, 0.0, -0.6), -90.0, 1.0)


func _kk_dress_palace() -> void:
	# 赤霄妖殿：朱红战旗、金柜与刑架石柱
	for i in 8:
		var a := TAU * float(i) / 8.0 + 0.39
		var bp := Vector3(cos(a) * 12.8, 0.02, sin(a) * 12.8)
		_kk("kk_banner_red", bp, rad_to_deg(a) + 180.0, 1.1)
		if i % 2 == 0:
			_kk("kk_pillar", bp * 1.04, rad_to_deg(a), 1.1)
	_kk("kk_chest_gold", Vector3(-11.2, 0.02, -11.2), 45.0, 0.6)
	_kk("kk_chest_gold", Vector3(11.2, 0.02, -11.2), -45.0, 0.6)


func _build_swordtomb() -> void:
	# ================= 秘境一：万剑冢 =================
	_build_platform(Color("1c2b40"), Color("4d8ab8"), Color("121c2c"), Color("0c2238"), -0.27, "light/cloud_palace.png", 1.5)
	_build_walls(15.7, 2.8, Color("263852"), Color("486b91"), Color("5ab4ff"), ["N", "S", "E", "W"], [[-1, -1], [1, -1], [-1, 1], [1, 1]], 6.6)
	_build_backdrop([Color("102238"), Color("1a3858"), Color("0d1b30"), Color("08121f")])
	_build_foreground_framing(Color(0.45, 0.86, 1.0), 0.22)
	_ground_disc(TEX + "bagua_disc.png", Color(0.52, 0.78, 1.0, 0.5), 15.0, 0.03, false, 1.0, LIGHT + "bagua_disc_n.png")
	_ground_disc(TEX + "rune_circle.png", Color(0.45, 0.88, 1.0, 0.65), 9.4, 0.05, true, 1.0, TEX + "rune_circle.png")
	_ground_disc(TEX + "glow_ring.png", Color(0.4, 0.85, 1.0, 0.55), 21.0, 0.04, true)
	# 北位巨型断剑石门：KayKit 拱门 + 插地残剑群
	_kk("kk_arch_gate", Vector3(0.0, 0.0, -13.6), 0.0, 1.45)
	_kk("kk_sword_gold", Vector3(0.0, 0.1, -14.6), 0.0, 1.5)
	for sx in [-1.0, 1.0]:
		_kk("kk_pillar_dec", Vector3(sx * 4.4, 0.0, -12.8), 0.0, 1.2)
		_kk("kk_banner_blue", Vector3(sx * 6.1, 0.0, -13.2), 0.0, 1.1)
	# 三圈插地古剑（六十余柄，剑冢核心视觉）
	for ring_i in 3:
		var rr: float = float([11.2, 12.5, 13.8][ring_i])
		var cnt: int = int([26, 32, 38][ring_i])
		for j in cnt:
			var a := TAU * (float(j) + float(ring_i) * 0.33) / float(cnt)
			# 北面正中留给巨门
			var p := Vector3(cos(a) * rr, -0.06 - 0.04 * float((j + ring_i) % 3), sin(a) * rr)
			if p.z < -11.5 and absf(p.x) < 3.6:
				continue
			var tilt := -18.0 + float((j * 7) % 15)
			_kk("kk_sword_broken" if (j + ring_i) % 4 != 0 else "kk_sword_shield", p, rad_to_deg(a) + 90.0, 0.62 + 0.1 * float((j + ring_i) % 4), tilt, 8.0 * sin(a * 3.0))
	# 四角名剑金碑（金剑大模型放大做剑碑）
	for bp in [Vector3(-9.2, 0.0, -9.2), Vector3(9.2, 0.0, -9.2), Vector3(-9.2, 0.0, 9.2), Vector3(9.2, 0.0, 9.2)]:
		_cylinder(0.85, 1.05, 0.32, bp + Vector3(0, 0.12, 0), _flat_mat(Color("2a3c56"), 0.85), 20)
		_kk("kk_sword_gold", bp + Vector3(0, 0.26, 0), 45.0, 1.25)
		_kk("kk_shrine", bp + Vector3(signf(bp.x) * 1.3, 0.0, 0.0), 0.0, 0.85)
	# 剑匠旧营地残迹（残桌、酒坛、木箱、钱堆）
	_kk("kk_table_broken", Vector3(-12.4, 0.0, 4.2), 65.0, 0.72)
	_kk("kk_crates", Vector3(-13.4, 0.0, 6.2), 15.0, 0.46)
	_kk("kk_trunk", Vector3(-11.4, 0.0, 6.0), -20.0, 0.8)
	_kk("kk_barrel", Vector3(12.8, 0.0, -5.2), 10.0, 0.4)
	_kk("kk_boxes", Vector3(13.3, 0.0, -3.4), -25.0, 0.36)
	_kk("kk_coins_l", Vector3(0.0, 0.02, -11.2), 0.0, 0.65)
	# 冷青剑火火盆
	for i in 4:
		var a2 := TAU * float(i) / 4.0 + PI * 0.25
		_brazier(Vector3(cos(a2) * 6.4, 0.0, sin(a2) * 6.4), 0.92, Color(0.42, 0.88, 1.0), 2.5, 10.0, i == 0, 0.8, 0.5)
	_moon(Vector3(-18.0, 25.0, -38.0), 11.0, Color(0.5, 0.8, 1.0))
	_ground_mist(Color(0.36, 0.78, 1.0), 0.1, 4)
	_mist_walls(Color(0.32, 0.72, 1.0), 0.18)
	_roam_glow(Color(0.42, 0.86, 1.0), Vector3(0, 0, 0), 7.2, 5.8, 2.8, 0.5, 1.8, 11.0)
	_banner(Vector3(-7.4, 2.2, -14.86), Vector2(1.0, 2.0), Color(0.08, 0.18, 0.34), Color(0.55, 0.88, 1.0), 0.0)
	_banner(Vector3(7.4, 2.2, -14.86), Vector2(1.0, 2.0), Color(0.08, 0.18, 0.34), Color(0.55, 0.88, 1.0), 0.0)
	_motes(FxUtil.SPR_DIR + "sparkle_a.png", Color(0.5, 0.9, 1.0, 0.85), true, 46, 8.0, Vector3(16.0, 0.8, 12.0), Vector3(0.0, 6.0, -1.0), Vector3(0.05, -1.0, 0.05), 20.0, 0.4, 1.2, 0.08, 0.18)


func _build_crypt() -> void:
	# ================= 秘境二：黄泉陵墓 =================
	_build_platform(Color("1b2a24"), Color("4d8a6c"), Color("121e19"), Color("0a1c16"), -0.27, "light/cloud_palace.png", 1.4)
	_build_walls(15.7, 2.8, Color("23332c"), Color("3d5c4d"), Color("48d896"), ["N", "S", "E", "W"], [[-1, -1], [1, -1], [-1, 1], [1, 1]], 6.6)
	_build_backdrop([Color("0f2620"), Color("1a4236"), Color("0b1d18"), Color("06110e")])
	_build_foreground_framing(Color(0.42, 1.0, 0.68), 0.32)
	_ground_disc(TEX + "rune_circle.png", Color(0.36, 0.95, 0.62, 0.55), 12.0, 0.035, true, 1.0, TEX + "rune_circle.png")
	_ground_disc(TEX + "soft_circle.png", Color(0.25, 0.75, 0.5, 0.3), 18.0, 0.025, true)
	# 正北 KayKit 石墓陵寝（缩放至 3.84m 高，作为秘境主地标）
	_kk("kk_crypt", Vector3(0.0, 0.0, -12.6), 0.0, 0.48)
	_kk("kk_arch_gate", Vector3(0.0, 0.0, -9.6), 0.0, 0.92)
	# 围栏围出陵寝外围（南/东/西三段矮栏，留出战斗场）
	for sx in [-1.0, 1.0]:
		for k in 3:
			_kk("kk_fence", Vector3(sx * (5.6 + float(k) * 3.0), 0.0, -13.4), 0.0, 0.78)
	_kk("kk_fence_pillar", Vector3(-3.6, 0.0, -13.4), 0.0, 0.85)
	_kk("kk_fence_pillar", Vector3(3.6, 0.0, -13.4), 0.0, 0.85)
	# 墓碑阵（东西两侧错列排布，微微歪斜的古碑）
	for side in [-1.0, 1.0]:
		for j in 5:
			var zz := -6.8 + float(j) * 3.3
			var fname := "kk_grave_a" if j % 2 == 0 else "kk_grave_b"
			_kk(fname, Vector3(side * (11.4 + 0.4 * float(j % 2)), -0.03, zz), -side * 78.0, 0.74, -3.0, side * (5.0 if j % 2 == 0 else -6.0))
			_kk("kk_gravestone", Vector3(side * 12.8, -0.02, zz + 1.2), -side * 82.0, 0.78, 0.0, side * -5.0)
	# 棺木与石函散布在外圈（低矮不遮视野）
	for bp in [Vector3(-8.6, 0.0, -3.4), Vector3(8.8, 0.0, -2.8), Vector3(-8.4, 0.0, 5.6), Vector3(8.6, 0.0, 5.4)]:
		_kk("kk_coffin_dec", bp, 22.0 if bp.x < 0 else -24.0, 0.52)
		_kk("kk_candle_triple", bp + Vector3(0.9, 0.0, 0.6), 0.0, 0.5)
	_kk("kk_coffin", Vector3(-5.6, 0.0, -11.4), 14.0, 0.5)
	_kk("kk_coffin", Vector3(5.6, 0.0, -11.4), -18.0, 0.5)
	# 枯死鬼树环绕外墙内侧
	for i in 8:
		var a := TAU * float(i) / 8.0 + 0.22
		var tp := Vector3(cos(a) * 13.6, -0.05, sin(a) * 13.6)
		if tp.z < -10.0 and absf(tp.x) < 5.5:
			continue
		_kk("kk_tree_dead_l" if i % 2 == 0 else "kk_tree_dead_m", tp, rad_to_deg(a) + 30.0, 1.05)
	# 骷髅烛、神龛烛台与白骨散件点缀
	for bp in [Vector3(-7.2, 0.0, -7.4), Vector3(7.4, 0.0, -7.2), Vector3(-6.6, 0.0, 8.4), Vector3(6.8, 0.0, 8.6)]:
		_kk("kk_shrine_candles", bp, 0.0, 0.85)
		_kk("kk_skull_candle", bp + Vector3(1.1, 0.0, 0.5), 20.0, 0.6)
		_kk("kk_bones_a", bp + Vector3(-1.1, 0.03, 0.6), 45.0, 1.2)
		_kk("kk_ribcage", bp + Vector3(0.4, 0.02, -1.15), -30.0, 1.0)
	# 幽绿鬼火火盆
	for i in 4:
		var a2 := TAU * float(i) / 4.0 + PI * 0.25
		_brazier(Vector3(cos(a2) * 6.5, 0.0, sin(a2) * 6.5), 0.95, Color(0.32, 1.0, 0.62), 2.7, 10.5, i == 0, 0.85, 0.45)
	_moon(Vector3(14.0, 24.0, -38.0), 10.0, Color(0.42, 1.0, 0.72))
	_ground_mist(Color(0.32, 0.95, 0.62), 0.12, 4)
	_mist_walls(Color(0.28, 0.88, 0.58), 0.2)
	_roam_glow(Color(0.36, 1.0, 0.66), Vector3(0, 0, 0), 6.8, 5.6, 2.6, 0.46, 1.85, 11.0)
	_banner(Vector3(-7.4, 2.2, -14.86), Vector2(1.0, 2.0), Color(0.06, 0.22, 0.15), Color(0.48, 0.95, 0.68), 0.0)
	_banner(Vector3(7.4, 2.2, -14.86), Vector2(1.0, 2.0), Color(0.06, 0.22, 0.15), Color(0.48, 0.95, 0.68), 0.0)
	_motes(FxUtil.SPR_DIR + "sparkle_a.png", Color(0.4, 1.0, 0.65, 0.88), true, 52, 8.0, Vector3(16.0, 1.0, 12.0), Vector3(0.0, 5.5, 0.0), Vector3(0.0, 1.0, 0.0), 24.0, 0.4, 1.1, 0.08, 0.18)

