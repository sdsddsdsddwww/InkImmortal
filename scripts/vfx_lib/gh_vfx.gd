extends Node3D
class_name GhVfx
## GitHub 开源特效整合层（全部验证不含屏幕读取着色器，兼容 GL Compatibility）：
##  - EDGEFLUX slash   (MIT, gennai / kai777123/godot-4-free-vfx) — 3D 弧面扫掠刀光 + 残影
##  - ARCFLUX lightning(MIT, 同上) — 程序化分叉闪电（ArcfluxPath + ArcfluxRibbon）+ 地面雷痕
##  - PYROLUX ring     (MIT, 同上) — 火焰/能量冲击环
##  - GLACILUX spikes  (MIT, 同上) — GPU 驱动地刺冰晶（刺出/悬停/下沉全在 vertex shader）
##  - Magic Cast Lite  (MIT, seloc0des) — 施法扩散环 magic_ring / 贴图溶解爆发 magic_burst
##  - Magic Circle Lite(MIT, Dimension Almios) — 3D 地面符文法阵 magic_circle（改为 spatial）

const EF_SLASH: Shader = preload("res://shaders/vfx_lib/edgeflux_slash.gdshader")
const AF_RIBBON: Shader = preload("res://shaders/vfx_lib/arcflux_ribbon.gdshader")
const AF_GROUND: Shader = preload("res://shaders/vfx_lib/arcflux_ground.gdshader")
const PY_RING: Shader = preload("res://shaders/vfx_lib/pyrolux_ring.gdshader")
const GL_SPIKE: Shader = preload("res://shaders/vfx_lib/glacilux_spike.gdshader")
const MC_RING: Shader = preload("res://shaders/vfx_lib/magic_ring.gdshader")
const MC_BURST: Shader = preload("res://shaders/vfx_lib/magic_burst.gdshader")
const MC_CIRCLE: Shader = preload("res://shaders/vfx_lib/magic_circle.gdshader")

const ArcPath = preload("res://scripts/vfx_lib/arcflux_path.gd")
const ArcRibbon = preload("res://scripts/vfx_lib/arcflux_ribbon.gd")

const KENNEY := "res://assets/vfx/kenney/"
const NOISE_TEX := "res://assets/vfx/noise_256.png"

var rng := RandomNumberGenerator.new()
var _root: Node3D
var _noise: Texture2D
var _ktex: Dictionary = {}
var _ef_meshes: Dictionary = {}
var _prism_cache: Dictionary = {}


func _ready() -> void:
	rng.seed = 20261231
	_root = Node3D.new()
	_root.name = "GhFxRoot"
	add_child(_root)
	_noise = load(NOISE_TEX)


func clear_all() -> void:
	if _root == null:
		return
	for c in _root.get_children():
		_root.remove_child(c)
		c.queue_free()


func ktex(name: String) -> Texture2D:
	if not _ktex.has(name):
		_ktex[name] = load(KENNEY + name)
	return _ktex[name]


func _mi_top(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.top_level = true
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
	_root.add_child(mi)
	mi.global_transform = Transform3D.IDENTITY
	return mi


# ===========================================================================
# 1. EDGEFLUX 3D 弧面刀光（UV.x 沿弧 0..1，UV.y 外刃 0→内弧 1，UV2.x 延迟）
# ===========================================================================
func _arc_mesh(radius: float, band: float, arc_deg: float, strands: Array) -> ArrayMesh:
	var key := "%.2f_%.2f_%d_%d" % [radius, band, int(arc_deg), strands.size()]
	if _ef_meshes.has(key):
		return _ef_meshes[key]
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var idx := PackedInt32Array()
	var segments := 40
	for si in strands.size():
		var st: Dictionary = strands[si]
		var roll: float = deg_to_rad(float(st.get("roll", 0.0)))
		var yaw: float = deg_to_rad(float(st.get("yaw", 0.0)))
		var rad_mult: float = float(st.get("radius", 1.0))
		var arc_d: float = float(st.get("arc", arc_deg))
		var delay: float = float(st.get("delay", 0.0))
		var off: Vector3 = st.get("offset", Vector3.ZERO)
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, roll)
		var rad: float = radius * rad_mult
		var arc: float = deg_to_rad(arc_d)
		var b0: int = verts.size()
		for i in segments + 1:
			var u: float = float(i) / float(segments)
			var ang: float = -arc * 0.5 + arc * u
			var dir := Vector3(sin(ang), 0.0, -cos(ang))
			verts.append(basis * (dir * rad) + off)
			verts.append(basis * (dir * maxf(rad - band, 0.0)) + off)
			uvs.append(Vector2(u, 0.0))
			uvs.append(Vector2(u, 1.0))
			uv2s.append(Vector2(delay, float(si)))
			uv2s.append(Vector2(delay, float(si)))
		for i in segments:
			var a: int = b0 + i * 2
			idx.append_array(PackedInt32Array([a, a + 2, a + 1, a + 1, a + 2, a + 3]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_ef_meshes[key] = mesh
	return mesh


func slash(pos: Vector3, dir: Vector3, radius: float = 3.0, arc_deg: float = 130.0, tilt_deg: float = 22.0, color: Color = Color(0.65, 0.92, 1.0), dur: float = 0.32, flip: bool = false, cross: bool = false) -> void:
	if _root.get_child_count() > 330:
		return
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length_squared() < 1e-4:
		d = Vector3.FORWARD
	d = d.normalized()
	# 以 -Z 朝前构造刀光局部系，再绕 -Z 滚转形成斜劈/竖劈
	var basis := Basis.looking_at(d, Vector3.UP)
	basis = basis.rotated(basis.z, deg_to_rad(tilt_deg))
	var band: float = radius * 0.34
	var strands: Array = [{"roll": 0.0}]
	if cross:
		strands = [{"roll": 0.0}, {"roll": 68.0, "delay": 0.12}]
	elif arc_deg >= 300.0:
		strands = [{"arc": 360.0}, {"arc": 360.0, "delay": 0.12, "radius": 0.88}]
	var mesh := _arc_mesh(radius, band, arc_deg, strands)

	# 主刀光
	var m := ShaderMaterial.new()
	m.shader = EF_SLASH
	m.set_shader_parameter("core_color", Color(1, 1, 1).lerp(color, 0.25))
	m.set_shader_parameter("glow_color", color)
	m.set_shader_parameter("tail_color", Color(color.r * 0.35, color.g * 0.45, color.b, 1.0))
	m.set_shader_parameter("outline_color", Color(0.02, 0.03, 0.08, 1.0))
	m.set_shader_parameter("core_energy", 2.6)
	m.set_shader_parameter("glow_energy", 1.7)
	m.set_shader_parameter("intensity", 1.0)
	m.set_shader_parameter("trail_length", 0.62)
	m.set_shader_parameter("thickness", 0.88)
	m.set_shader_parameter("edge_width", 0.08)
	m.set_shader_parameter("dissolve", 0.5)
	m.set_shader_parameter("streaks", 0.55)
	m.set_shader_parameter("symmetric", false)
	m.set_shader_parameter("flip", flip)
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("seed", rng.randf() * 30.0)
	var mi := _mi_top(mesh, m)
	mi.global_transform = Transform3D(basis, pos)

	# 残影层（更宽更淡、滞后消散）
	var gm := m.duplicate() as ShaderMaterial
	gm.set_shader_parameter("trail_length", 1.0)
	gm.set_shader_parameter("thickness", 0.48)
	gm.set_shader_parameter("edge_width", 0.0)
	gm.set_shader_parameter("dissolve", 1.0)
	gm.set_shader_parameter("intensity", 0.55)
	var gmi := _mi_top(mesh, gm)
	gmi.global_transform = Transform3D(basis.scaled(Vector3(1.12, 1.0, 1.12)), pos)

	var tw := create_tween()
	tw.tween_method(func(u: float) -> void:
		if not is_instance_valid(m): return
		var e := 1.0 - pow(1.0 - u, 2.0)
		m.set_shader_parameter("progress", e)
		m.set_shader_parameter("time", u * dur * 3.0)
		if is_instance_valid(gm):
			gm.set_shader_parameter("progress", e * 0.94)
			gm.set_shader_parameter("time", u * dur * 3.0)
	, 0.0, 1.0, dur)
	tw.tween_callback(func() -> void:
		if is_instance_valid(mi): mi.queue_free()
		if is_instance_valid(gmi): gmi.queue_free())

	# 沿刀光刃口撒 Kenney 火星
	if sparks_enabled():
		var nsp: int = 8
		for i in nsp:
			var u: float = (float(i) / float(nsp - 1)) - 0.5
			var ang: float = u * deg_to_rad(arc_deg)
			var local_p := Vector3(sin(ang), 0.0, -cos(ang)) * radius
			var wp: Vector3 = pos + basis * local_p
			emit_particles(wp, "spark_02.png", color, 3, 5.5, 0.32, 0.16, (wp - pos).normalized() + Vector3.UP * 0.3, 55.0, -9.0)


# ===========================================================================
# 2. ARCFLUX 程序化分叉闪电 + 地面雷痕
# ===========================================================================
func bolt(from_pos: Vector3, to_pos: Vector3, col: Color = Color(1.0, 0.86, 0.45), width: float = 0.2, dur: float = 0.5, ground: bool = true) -> void:
	var dist: float = from_pos.distance_to(to_pos)
	var shp = ArcPath.Shape.new()
	shp.segment_length = clampf(dist * 0.035, 0.16, 0.4)
	shp.chaos = 0.28
	shp.branches = 4.5
	shp.branch_length = 0.42
	shp.branch_angle = 0.62
	shp.branch_depth = 2
	shp.end_width = 0.5
	var strands: Array = ArcPath.build(from_pos, to_pos, shp, rng)

	var rb = ArcRibbon.new()
	for s in strands:
		rb.add_strand(s, width, 1.0, false)
	# 宽幅柔光晕层（平滑主干折线防止拐角鳍片）
	var main_s = strands[0]
	var sm_pts = ArcPath.smoothed(main_s.points, 2, 2)
	rb.add_polyline(sm_pts, PackedFloat32Array(), PackedFloat32Array(), width * 6.0, 0, 1.0, 1.0, PackedFloat32Array(), 0.15)
	var mesh := ArrayMesh.new()
	rb.commit(mesh)
	if mesh.get_surface_count() == 0:
		return
	var m := ShaderMaterial.new()
	m.shader = AF_RIBBON
	m.set_shader_parameter("core_color", Color(1, 1, 1).lerp(col, 0.35))
	m.set_shader_parameter("glow_color", col)
	m.set_shader_parameter("core_energy", 5.5)
	m.set_shader_parameter("glow_energy", 2.4)
	m.set_shader_parameter("core_ratio", 0.3)
	m.set_shader_parameter("crackle", 0.45)
	m.set_shader_parameter("seed", rng.randf() * 50.0)
	m.set_shader_parameter("reveal", 0.0)
	m.set_shader_parameter("intensity", 0.0)
	var mi := _mi_top(mesh, m)

	var tw := create_tween()
	tw.tween_method(func(u: float) -> void:
		if not is_instance_valid(m): return
		m.set_shader_parameter("reveal", minf(1.3, u * 12.0))
		m.set_shader_parameter("phase", u * 6.0)
		# 先导下劈后 3 次回击闪烁，随后余晖指数衰减
		var it: float = 1.0
		if u < 0.05: it = 1.3
		elif u < 0.12: it = 0.35
		elif u < 0.2: it = 1.15
		elif u < 0.28: it = 0.3
		elif u < 0.36: it = 0.85
		else: it = 0.85 * pow(maxf(0.0, (1.0 - u) / 0.64), 1.6)
		m.set_shader_parameter("intensity", it)
	, 0.0, 1.0, dur)
	tw.tween_callback(mi.queue_free)

	flash(to_pos + Vector3(0, 1.0, 0), col, 5.0, 9.0, 0.24)
	if ground:
		ground_arc(to_pos, col, maxf(2.6, width * 22.0), dur * 2.6)
		emit_particles(to_pos + Vector3(0, 0.2, 0), "spark_01.png", col, 14, 8.0, 0.42, 0.2, Vector3.UP, 95.0, -14.0)


func ground_arc(pos: Vector3, col: Color, size: float = 3.4, dur: float = 1.2) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(size * 2.0, size * 2.0)
	var m := ShaderMaterial.new()
	m.shader = AF_GROUND
	m.set_shader_parameter("core_color", Color(1, 1, 1).lerp(col, 0.3))
	m.set_shader_parameter("glow_color", col)
	m.set_shader_parameter("core_energy", 1.3)
	m.set_shader_parameter("glow_energy", 1.05)
	m.set_shader_parameter("ember_color", col.lerp(Color(1.0, 0.45, 0.15), 0.5))
	m.set_shader_parameter("flash", 0.7)
	m.set_shader_parameter("ring", 0.9)
	m.set_shader_parameter("ring_radius", 0.08)
	m.set_shader_parameter("scorch", 0.55)
	m.set_shader_parameter("embers", 1.2)
	m.set_shader_parameter("seed", rng.randf() * 20.0)
	m.set_shader_parameter("phase", 0.0)
	var mi := _mi_top(q, m)
	mi.global_transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3(pos.x, 0.065, pos.z))

	var tw := create_tween()
	tw.tween_method(func(u: float) -> void:
		if not is_instance_valid(m): return
		m.set_shader_parameter("flash", 0.85 * pow(1.0 - minf(1.0, u * 5.0), 2.0))
		m.set_shader_parameter("ring", 0.95 * maxf(0.0, 1.0 - u * 2.2))
		m.set_shader_parameter("ring_radius", 0.06 + 0.9 * (1.0 - pow(1.0 - minf(1.0, u * 2.2), 3.0)))
		m.set_shader_parameter("embers", 1.3 * pow(1.0 - u, 1.8))
		m.set_shader_parameter("phase", u * 3.0)
	, 0.0, 1.0, dur)
	tw.tween_callback(mi.queue_free)


# ===========================================================================
# 3. PYROLUX 火环冲击波（vertex shader 由 em_origin/em_x.. 驱动，节点须在原点）
# ===========================================================================
func fire_ring(pos: Vector3, radius: float = 5.5, cool: Color = Color(0.85, 0.18, 0.03), hot: Color = Color(1.0, 0.58, 0.12), dur: float = 0.62, kind: int = 0) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	var m := ShaderMaterial.new()
	m.shader = PY_RING
	m.set_shader_parameter("em_origin", pos)
	m.set_shader_parameter("em_x", Vector3(1.0, 0.0, 0.0))
	m.set_shader_parameter("em_y", Vector3(0.0, 1.0, 0.0))
	m.set_shader_parameter("em_z", Vector3(0.0, 0.0, 1.0))
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("expand", 7.0)
	m.set_shader_parameter("duration", dur)
	m.set_shader_parameter("thickness", 0.38)
	m.set_shader_parameter("height_offset", 0.06)
	m.set_shader_parameter("facing", 0)
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("age", 0.0)
	m.set_shader_parameter("intensity", 1.35)
	m.set_shader_parameter("col_cool", cool)
	m.set_shader_parameter("col_hot", hot)
	m.set_shader_parameter("col_core", Color(1.0, 0.94, 0.72, 1.0))
	m.set_shader_parameter("seed", int(rng.randi() % 97) + 1)
	var mi := _mi_top(q, m)
	mi.global_transform = Transform3D.IDENTITY
	var tw := create_tween()
	tw.tween_method(func(u: float) -> void:
		if not is_instance_valid(m): return
		m.set_shader_parameter("age", u * (dur + 0.05))
		m.set_shader_parameter("time", u * dur)
	, 0.0, 1.0, dur + 0.06)
	tw.tween_callback(mi.queue_free)


# ===========================================================================
# 4. GLACILUX GPU 冰刺（顶点属性: UV=(lx,ly), UV2=(lz,idx), COLOR=(order, 1.0, var, 1)）
# ===========================================================================


func ice_nova(pos: Vector3, radius: float = 5.0, dur: float = 1.75, body_col: Color = Color(0.2, 0.5, 0.85), glow_col: Color = Color(0.5, 0.86, 1.0)) -> void:
	var m := ShaderMaterial.new()
	m.shader = GL_SPIKE
	# 节点在全局原点，em_origin 平移到目标点；UV/UV2 存的局部偏移相对 em_origin
	m.set_shader_parameter("em_origin", pos)
	m.set_shader_parameter("em_x", Vector3.RIGHT)
	m.set_shader_parameter("em_y", Vector3.UP)
	m.set_shader_parameter("em_z", Vector3(0, 0, 1))
	m.set_shader_parameter("gx_time", 0.0)
	m.set_shader_parameter("burst_start", 0.0)
	m.set_shader_parameter("stagger", 0.42)
	m.set_shader_parameter("rise_time", 0.2)
	m.set_shader_parameter("overshoot", 0.55)
	m.set_shader_parameter("hold_time", dur - 1.0)
	m.set_shader_parameter("leave_time", 0.45)
	m.set_shader_parameter("leave_mode", 0)
	m.set_shader_parameter("height", 1.55)
	m.set_shader_parameter("radius", 0.2)
	m.set_shader_parameter("lean", 0.22)
	m.set_shader_parameter("col_body", body_col)
	m.set_shader_parameter("col_frost", Color(0.88, 0.96, 1.0, 1.0))
	m.set_shader_parameter("col_glow", glow_col)
	m.set_shader_parameter("emission", 0.85)
	m.set_shader_parameter("seed", int(rng.randi() % 97) + 1)
	var mesh := _build_spike_mesh(radius, 26)
	var mi := _mi_top(mesh, m)
	mi.global_transform = Transform3D.IDENTITY
	var tw := create_tween()
	_p(tw, m, "gx_time", 0.0, dur + 0.3, dur + 0.3)
	tw.tween_callback(mi.queue_free)


func _build_spike_mesh(radius: float, count_outer: int) -> ArrayMesh:
	var key := "real_%.2f_%d" % [radius, count_outer]
	if _prism_cache.has(key):
		return _prism_cache[key]
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var ts := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var cols := PackedColorArray()
	var idxs := PackedInt32Array()
	var r := RandomNumberGenerator.new()
	r.seed = 7717 + int(radius * 100.0)
	var rings := [
		{"r": radius * 0.28, "n": 10},
		{"r": radius * 0.62, "n": 18},
		{"r": radius * 0.94, "n": count_outer},
	]
	for ri in rings.size():
		var ring_d: Dictionary = rings[ri]
		var rr_ring: float = float(ring_d["r"])
		var cnt: int = int(ring_d["n"])
		for i in cnt:
			var idx_i: int = vs.size() / 6  # 非精确，仅用 UV2.y 占位
			var a: float = TAU * float(i) / float(cnt) + float(ri) * 0.2 + r.randf_range(-0.08, 0.08)
			var rad_pt: float = rr_ring * r.randf_range(0.92, 1.05)
			var sp := Vector3(cos(a) * rad_pt, 0.0, sin(a) * rad_pt)
			var order: float = (float(ri) / 3.0) * 0.65 + (float(i) / float(cnt)) * 0.35
			var sz_var: float = r.randf()
			var spin: float = r.randf() * TAU
			var sides := 5
			var base_ring: Array = []
			var mid_ring: Array = []
			for k in sides:
				var ka: float = spin + TAU * float(k) / float(sides)
				base_ring.append(Vector3(cos(ka), 0.0, sin(ka)))
				mid_ring.append(Vector3(cos(ka) * 0.74, 0.58, sin(ka) * 0.74))
			var tip := Vector3(cos(spin) * 0.14, 1.0, sin(spin) * 0.14)
			for k in sides:
				var k2: int = (k + 1) % sides
				_spike_emit(vs, ns, ts, uvs, uv2s, cols, idxs, sp, [base_ring[k], base_ring[k2], mid_ring[k2], mid_ring[k]], order, sz_var, idx_i)
				_spike_emit(vs, ns, ts, uvs, uv2s, cols, idxs, sp, [mid_ring[k], mid_ring[k2], tip], order, sz_var, idx_i)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vs
	arrays[Mesh.ARRAY_NORMAL] = ns
	arrays[Mesh.ARRAY_TANGENT] = ts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idxs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_prism_cache[key] = mesh
	return mesh


func _spike_emit(vs: PackedVector3Array, ns: PackedVector3Array, ts: PackedFloat32Array, uvs: PackedVector2Array, uv2s: PackedVector2Array, cols: PackedColorArray, idxs: PackedInt32Array,
		sp: Vector3, local_pts: Array, order: float, sz_var: float, elem_idx: int) -> void:
	var fn: Vector3 = (local_pts[2] - local_pts[0]).cross(local_pts[1] - local_pts[0])
	fn = fn.normalized() if fn.length_squared() > 1e-6 else Vector3.UP
	var base: int = vs.size()
	for j in local_pts.size():
		vs.append(sp)
		ns.append(Vector3.UP)
		ts.append_array([fn.x, fn.y, fn.z, 1.0])
		uvs.append(Vector2(local_pts[j].x, local_pts[j].y))
		uv2s.append(Vector2(local_pts[j].z, float(elem_idx)))
		cols.append(Color(order, 1.0, sz_var, 1.0))
	idxs.append_array(PackedInt32Array([base, base + 1, base + 2]))
	if local_pts.size() == 4:
		idxs.append_array(PackedInt32Array([base, base + 2, base + 3]))


# ===========================================================================
# 5. Magic Cast VFX Lite：施法环（magic_ring）+ 贴图爆发（magic_burst）
# ===========================================================================
func cast_ring(pos: Vector3, col: Color, size: float = 3.0, dur: float = 0.45) -> void:
	if _root.get_child_count() > 330:
		return
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := ShaderMaterial.new()
	m.shader = MC_RING
	m.set_shader_parameter("noise_tex", _noise)
	m.set_shader_parameter("ring_color", col)
	m.set_shader_parameter("hot_color", Color(1, 0.96, 0.86, 1).lerp(col, 0.35))
	m.set_shader_parameter("emission_energy", 2.0)
	m.set_shader_parameter("ring_width", 0.13)
	m.set_shader_parameter("progress", 0.0)
	var mi := _mi_top(q, m)
	mi.global_transform = Transform3D(Basis.IDENTITY, pos)
	var tw := create_tween()
	_p(tw, m, "progress", 0.0, 1.0, dur, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	tw.tween_callback(mi.queue_free)


func burst(pos: Vector3, tex_name: String = "twirl_02.png", col_a: Color = Color(1.0, 0.8, 0.4), col_b: Color = Color(1.0, 0.3, 0.1), size: float = 4.0, dur: float = 0.5, spin: float = 2.5) -> void:
	if _root.get_child_count() > 320:
		return
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := ShaderMaterial.new()
	m.shader = MC_BURST
	m.set_shader_parameter("tex", ktex(tex_name))
	m.set_shader_parameter("noise_tex", _noise)
	m.set_shader_parameter("color_a", col_a)
	m.set_shader_parameter("color_b", col_b)
	m.set_shader_parameter("emission_energy", 2.4)
	m.set_shader_parameter("dissolve_amount", 0.85)
	m.set_shader_parameter("distortion", 0.25)
	m.set_shader_parameter("spin", spin)
	m.set_shader_parameter("angle_offset", rng.randf_range(0.0, TAU))
	m.set_shader_parameter("black_cut", 0.08)
	m.set_shader_parameter("progress", 0.0)
	var mi := _mi_top(q, m)
	mi.global_transform = Transform3D(Basis.IDENTITY, pos)
	var tw := create_tween()
	_p(tw, m, "progress", 0.0, 1.0, dur, Tween.TRANS_SINE, Tween.EASE_OUT)
	tw.tween_callback(mi.queue_free)


# ===========================================================================
# 6. 3D 地面符文法阵（magic_circle spatial 版）
# ===========================================================================
func seal(pos: Vector3, radius: float = 2.6, col: Color = Color(0.55, 0.85, 1.0), dur: float = 1.6, star: int = 3, spin: float = 0.5) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(radius * 2.0, radius * 2.0)
	var m := ShaderMaterial.new()
	m.shader = MC_CIRCLE
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("glow", 1.3)
	m.set_shader_parameter("star_points", clampi(star, 3, 8))
	m.set_shader_parameter("spin", spin)
	m.set_shader_parameter("runes", 28.0)
	m.set_shader_parameter("appear", 0.0)
	m.set_shader_parameter("intensity", 1.0)
	var mi := _mi_top(q, m)
	mi.global_transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3(pos.x, 0.085, pos.z))
	var t_in: float = minf(0.28, dur * 0.22)
	var tw := create_tween()
	tw.tween_method(func(u: float) -> void:
		if not is_instance_valid(m): return
		var tm: float = u * dur
		var ap: float = minf(1.0, tm / maxf(t_in, 0.01))
		ap = 1.0 - pow(1.0 - ap, 2.0)
		var it: float = 1.0 if tm < dur - 0.38 else maxf(0.0, (dur - tm) / 0.38)
		m.set_shader_parameter("appear", ap)
		m.set_shader_parameter("intensity", it)
	, 0.0, 1.0, dur)
	tw.tween_callback(mi.queue_free)

	return mi


# ===========================================================================
# 工具：闪灯 & Kenney 粒子爆发
# ===========================================================================
func _p(tw: Tween, m: ShaderMaterial, param: String, a: float, b: float, dur: float, tr: int = Tween.TRANS_LINEAR, ease: int = Tween.EASE_IN_OUT) -> void:
	tw.parallel().tween_method(func(v: float) -> void:
		if is_instance_valid(m):
			m.set_shader_parameter(param, v)
	, a, b, dur).set_trans(tr).set_ease(ease)


func flash(pos: Vector3, color: Color, energy: float = 5.0, rng_range: float = 9.0, dur: float = 0.22) -> void:
	if _root.get_child_count() > 360:
		return
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng_range
	l.omni_attenuation = 1.7
	l.shadow_enabled = false
	l.top_level = true
	_root.add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


func sparks_enabled() -> bool:
	return _root != null and _root.get_child_count() < 320


func emit_particles(pos: Vector3, tex_name: String, col: Color, amount: int = 12, speed: float = 6.0, life: float = 0.4, size: float = 0.22, dir: Vector3 = Vector3.UP, spread: float = 60.0, gravity: float = -8.0) -> void:
	if not sparks_enabled():
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.94
	p.amount = amount
	p.lifetime = life
	p.position = pos
	p.direction = dir.normalized() if dir.length_squared() > 1e-4 else Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, gravity, 0.0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.25
	p.top_level = true
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	p.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = ktex(tex_name)
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	p.material_override = m
	_root.add_child(p)
	p.global_position = pos
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(life + 0.25)
	tw.tween_callback(p.queue_free)
