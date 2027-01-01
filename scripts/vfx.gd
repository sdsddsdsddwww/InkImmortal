extends Node3D
class_name GameVFX
## Combat VFX director (dark-fantasy / 仙侠版《哈迪斯》打击感):
##  - procedural ribbon slashes (刀光弧), thrust streaks, whirl arcs, impact flashes
##  - CC0 flipbook sheets ("Animated particle effects #1" by para) + CC0 light plates
##  - procedural lightning ribbons, embers, ink/crimson splashes, screen-punch float text

const FLIP_DIR := "res://assets/vfx/flip/particlefx_%02d.png"
const TEX := "res://assets/textures/"

var rng := RandomNumberGenerator.new()
var _num_font: Font
var _flip_mats: Dictionary = {}

const SAKU_META := {
	"dark_charge_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 18, "size": 1.40, "anchor": "center", "form": "charge"},
	"dark_impact_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 2, "size": 2.00, "anchor": "center", "form": "impact"},
	"dark_impact_02": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 0, "size": 2.00, "anchor": "center", "form": "impact"},
	"dark_impact_03": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": true, "contact": 0, "size": 3.50, "anchor": "ground", "form": "impact"},
	"dark_projectile_01": {"gx": 8, "gy": 5, "n": 40, "fps": 30.0, "loop": true, "contact": 0, "size": 1.00, "anchor": "center", "form": "projectile"},
	"dark_slash_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 0, "size": 2.40, "anchor": "center", "form": "slash"},
	"fire_aura_01": {"gx": 8, "gy": 5, "n": 40, "fps": 30.0, "loop": true, "contact": 0, "size": 2.40, "anchor": "ground", "form": "aura"},
	"fire_charge_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 18, "size": 1.40, "anchor": "center", "form": "charge"},
	"fire_impact_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 3, "size": 2.00, "anchor": "center", "form": "impact"},
	"fire_impact_02": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 3, "size": 2.00, "anchor": "center", "form": "impact"},
	"fire_impact_03": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 3, "size": 2.70, "anchor": "center", "form": "impact"},
	"fire_projectile_01": {"gx": 8, "gy": 5, "n": 40, "fps": 30.0, "loop": true, "contact": 0, "size": 1.00, "anchor": "center", "form": "projectile"},
	"fire_slash_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 0, "size": 2.40, "anchor": "center", "form": "slash"},
	"ice_charge_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 14, "size": 1.40, "anchor": "center", "form": "charge"},
	"ice_impact_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 1, "size": 2.00, "anchor": "center", "form": "impact"},
	"ice_impact_02": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 3, "size": 3.50, "anchor": "ground", "form": "impact"},
	"ice_slash_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 0, "size": 2.40, "anchor": "center", "form": "slash"},
	"light_aura_01": {"gx": 8, "gy": 5, "n": 40, "fps": 30.0, "loop": true, "contact": 0, "size": 2.40, "anchor": "ground", "form": "aura"},
	"light_charge_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 14, "size": 1.40, "anchor": "center", "form": "charge"},
	"light_column_01": {"gx": 8, "gy": 7, "n": 56, "fps": 30.0, "loop": false, "contact": 5, "size": 3.20, "anchor": "ground", "form": "column"},
	"light_column_02": {"gx": 8, "gy": 7, "n": 56, "fps": 30.0, "loop": false, "contact": 6, "size": 3.20, "anchor": "ground", "form": "column"},
	"light_impact_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 2, "size": 2.00, "anchor": "center", "form": "impact"},
	"light_impact_02": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 0, "size": 2.00, "anchor": "center", "form": "impact"},
	"light_slash_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 0, "size": 2.40, "anchor": "center", "form": "slash"},
	"poison_impact_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 1, "size": 2.00, "anchor": "center", "form": "impact"},
	"poison_impact_02": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 1, "size": 3.50, "anchor": "ground", "form": "impact"},
	"poison_projectile_01": {"gx": 8, "gy": 5, "n": 40, "fps": 30.0, "loop": true, "contact": 0, "size": 1.00, "anchor": "center", "form": "projectile"},
	"poison_slash_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 0, "size": 2.40, "anchor": "center", "form": "slash"},
	"rock_charge_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 18, "size": 1.40, "anchor": "center", "form": "charge"},
	"rock_column_01": {"gx": 8, "gy": 7, "n": 56, "fps": 30.0, "loop": false, "contact": 2, "size": 3.20, "anchor": "ground", "form": "column"},
	"rock_impact_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 0, "size": 2.00, "anchor": "center", "form": "impact"},
	"thunder_impact_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 1, "size": 2.00, "anchor": "center", "form": "impact"},
	"thunder_impact_02": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 1, "size": 2.00, "anchor": "center", "form": "impact"},
	"thunder_slash_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 0, "size": 2.40, "anchor": "center", "form": "slash"},
	"thunder_strike_01": {"gx": 8, "gy": 7, "n": 56, "fps": 30.0, "loop": false, "contact": 1, "size": 4.00, "anchor": "ground", "form": "strike"},
	"thunder_strike_02": {"gx": 8, "gy": 7, "n": 56, "fps": 30.0, "loop": false, "contact": 11, "size": 4.00, "anchor": "ground", "form": "strike"},
	"water_column_01": {"gx": 8, "gy": 7, "n": 56, "fps": 30.0, "loop": false, "contact": 2, "size": 3.20, "anchor": "ground", "form": "column"},
	"water_impact_01": {"gx": 8, "gy": 8, "n": 45, "fps": 30.0, "loop": false, "contact": 0, "size": 2.00, "anchor": "center", "form": "impact"},
	"wind_impact_01": {"gx": 8, "gy": 8, "n": 41, "fps": 30.0, "loop": false, "contact": 0, "size": 2.00, "anchor": "center", "form": "impact"},
	"wind_slash_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 0, "size": 2.40, "anchor": "center", "form": "slash"},
	"wind_vortex_01": {"gx": 8, "gy": 8, "n": 64, "fps": 30.0, "loop": false, "contact": 0, "size": 2.80, "anchor": "ground", "form": "vortex"},
}
var _saku: Array = []
var _saku_mats: Dictionary = {}


func _ready() -> void:
	rng.seed = 20261226
	_num_font = load("res://assets/fonts/ZCOOLKuaiLe-Regular.ttf")


func spr(name: String) -> String:
	return FxUtil.SPR_DIR + name + "_a.png"


# ---------------------------------------------------------------------------
# Flipbook sprite (8x8 frames of 128px, 64 frames total)
# ---------------------------------------------------------------------------
func flip(idx: int, pos: Vector3, size: float = 2.4, additive: bool = true, tint: Color = Color.WHITE, fps: float = 36.0, life_scale: float = 1.0) -> void:
	var path: String = FLIP_DIR % clampi(idx, 1, 14)
	var s := Sprite3D.new()
	s.texture = FxUtil.tex(path)
	s.hframes = 8
	s.vframes = 8
	s.frame = 0
	s.pixel_size = size / 128.0
	s.shaded = false
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.modulate = Color.WHITE
	s.render_priority = 3
	s.position = pos
	if additive:
		var m := StandardMaterial3D.new()
		m.albedo_texture = s.texture
		m.albedo_color = tint
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.disable_receive_shadows = true
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.material_override = m
	else:
		s.modulate = tint
	add_child(s)
	var dur: float = 64.0 / fps * life_scale
	var tw := s.create_tween()
	tw.tween_method(func(f: float) -> void: s.frame = clampi(int(f), 0, 63), 0.0, 63.0, dur)
	tw.tween_callback(s.queue_free)


# ---------------------------------------------------------------------------
# CPU particle burst using CC0 light plates / procedural splats
# ---------------------------------------------------------------------------
func spark(pos: Vector3, color: Color, amount: int = 10, speed: float = 6.0, life: float = 0.45, size: float = 0.3, tex_path: String = "", additive: bool = true, gravity: float = -7.0, spread: float = 180.0, dir: Vector3 = Vector3.UP) -> void:
	if tex_path == "":
		tex_path = spr("star")
	var p := CPUParticles3D.new()
	p.amount = max(1, amount)
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.94
	p.randomness = 0.35
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.damping_min = 1.5
	p.damping_max = 4.0
	p.scale_amount_min = size * 0.55
	p.scale_amount_max = size
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -160.0
	p.angular_velocity_max = 160.0
	p.color = color
	var qm := QuadMesh.new()
	qm.size = Vector2(1, 1)
	qm.material = FxUtil.billboard_material(tex_path, Color.WHITE, additive, true)
	p.mesh = qm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = pos
	p.emitting = true
	var tm := get_tree().create_timer(life + 0.7, false)
	tm.timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.queue_free())


func ink_drops(pos: Vector3, amount: int = 10, size: float = 0.34, speed: float = 5.5, color: Color = Color(0.16, 0.15, 0.2, 0.95)) -> void:
	spark(pos, color, amount, speed, 0.5, size, TEX + "ink_splat.png", false, -13.0, 180.0)


func ember_burst(pos: Vector3, color: Color = Color(1.0, 0.55, 0.22), amount: int = 10, speed: float = 3.0) -> void:
	spark(pos, Color(color.r, color.g, color.b, 0.95), amount, speed, 0.9, 0.16, TEX + "soft_circle.png", true, 1.4, 120.0)


func float_text(pos: Vector3, text: String, color: Color = Color("fff3d0"), size: float = 1.0, crit: bool = false) -> void:
	if _num_font == null:
		_num_font = load("res://assets/fonts/ZCOOLKuaiLe-Regular.ttf")
	var l := Label3D.new()
	l.text = text
	l.font = _num_font
	l.font_size = 64
	l.pixel_size = 0.0085 * size * (1.55 if crit else 1.0)
	l.outline_size = 20 if crit else 16
	l.outline_modulate = Color(0.07, 0.05, 0.09, 0.96)
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.shaded = false
	l.fixed_size = false
	l.render_priority = 5
	l.outline_render_priority = 4
	add_child(l)
	l.global_position = pos + Vector3(0, 2.0, 0)
	l.scale = Vector3.ONE * (2.0 if crit else 1.7)
	var tw := l.create_tween()
	tw.set_parallel(true)
	# explosive pop -> settle
	tw.tween_property(l, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# arc: up fast then drift
	tw.tween_property(l, "global_position", l.global_position + Vector3(rng.randf_range(-0.25, 0.25), 1.35, 0.0), 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "global_position", l.global_position + Vector3(0, 0.55, 0), 0.35).set_delay(0.45)
	tw.tween_property(l, "modulate:a", 0.0, 0.30).set_delay(0.55)
	tw.tween_property(l, "outline_modulate:a", 0.0, 0.30).set_delay(0.55)
	tw.chain().tween_callback(l.queue_free)


# ---------------------------------------------------------------------------
# Ground rings & telegraphs
# ---------------------------------------------------------------------------
func ring_pulse(pos: Vector3, radius: float, color: Color, dur: float = 0.45, tex_path: String = "", additive: bool = true) -> void:
	if tex_path == "":
		tex_path = TEX + "glow_ring.png"
	var d := radius * 2.0 / 0.72
	var mi := FxUtil.ground_quad(tex_path, color, Vector2(d, d), additive)
	add_child(mi)
	mi.global_position = pos + Vector3(0, 0.07, 0)
	mi.scale = Vector3(0.35, 0.35, 0.35)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mi, "transparency", 1.0, dur).set_delay(dur * 0.3)
	tw.chain().tween_callback(mi.queue_free)


## Expanding "danger" marker that fills up during `dur` seconds (then caller triggers damage).
func telegraph(pos: Vector3, radius: float, dur: float, color: Color = Color(0.86, 0.23, 0.16)) -> void:
	var outer := FxUtil.ground_quad(TEX + "glow_ring.png", Color(color.r * 0.78, color.g * 0.7, color.b * 0.7, 0.62), Vector2(radius * 2.0 / 0.72, radius * 2.0 / 0.72), true)
	add_child(outer)
	outer.global_position = pos + Vector3(0, 0.085, 0)
	var fill := FxUtil.ground_quad(TEX + "soft_circle.png", Color(color.r * 0.75, color.g * 0.65, color.b * 0.65, 0.24), Vector2(radius * 2.0, radius * 2.0), true)
	add_child(fill)
	fill.global_position = pos + Vector3(0, 0.075, 0)
	fill.scale = Vector3(0.12, 0.12, 0.12)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(fill, "scale", Vector3.ONE, dur).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(fill, "transparency", 0.0, 0.01)
	tw.chain().tween_property(outer, "transparency", 1.0, 0.2)
	tw.parallel().tween_property(fill, "transparency", 1.0, 0.2)
	tw.chain().tween_callback(func() -> void:
		outer.queue_free()
		fill.queue_free())


# ---------------------------------------------------------------------------
# Ribbon arcs / streaks (ImmediateMesh, additive, one-shot)
# ---------------------------------------------------------------------------
func _fx_mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.disable_receive_shadows = true
	m.no_depth_test = false
	return m


func _arc_mesh(radius: float, width: float, arc_deg: float, segs: int = 22) -> ImmediateMesh:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in segs + 1:
		var u := float(i) / float(segs)
		var a := deg_to_rad(lerpf(-arc_deg * 0.5, arc_deg * 0.5, u))
		var taper := 0.22 + 0.78 * sin(u * PI)
		var inner := radius - width * taper
		im.surface_add_vertex(Vector3(sin(a) * inner, 0.0, cos(a) * inner))
		im.surface_add_vertex(Vector3(sin(a) * radius, 0.0, cos(a) * radius))
	im.surface_end()
	return im


## 刀光弧：crescent slash sweep in front of `dir` (world dir). `tilt_deg` leans the plane.
func slash_arc(pos: Vector3, dir: Vector3, radius: float = 2.6, arc_deg: float = 120.0, color: Color = Color(0.72, 0.95, 1.0), tilt_deg: float = 0.0, dur: float = 0.2, yaw_extra: float = 0.0) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.001:
		d = Vector3.FORWARD
	d = d.normalized()
	var kind := "slash_frost"
	if color.r > 0.72 and color.g > 0.62 and color.b < 0.55:
		kind = "slash_gold_wide"
	elif color.r > 0.72 and color.g > 0.36 and color.b < 0.45:
		kind = "slash_ember"
	elif color.r > 0.72 and color.g < 0.5:
		kind = "slash_crimson"
	elif color.g > color.r * 1.15 and color.g > color.b * 0.95:
		kind = "slash_jade"
	elif color.b > 0.78 and color.r > 0.42:
		kind = "slash_violet_bolt"
	slash_card(kind, pos, d, radius * 1.85, false, maxf(dur, 0.26), Color(1.15, 1.15, 1.15, 1.0), -8.0 + yaw_extra, 1.05, radius * 0.28, PACK_DIR, true)


## 突刺残影：a straight lance of light along `dir`.
func thrust_streak(pos: Vector3, dir: Vector3, length: float = 4.4, color: Color = Color(0.78, 0.96, 1.0), dur: float = 0.2) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.001:
		d = Vector3.FORWARD
	d = d.normalized()
	var root := Node3D.new()
	root.position = pos + Vector3(0.0, 1.0, 0.0) + d * 0.6
	root.rotation.y = atan2(d.x, d.z)
	add_child(root)
	for layer in 2:
		var w := 0.34 if layer == 0 else 0.09
		var col := color if layer == 0 else Color(1.0, 0.98, 0.95)
		var ln := length if layer == 0 else length * 0.85
		var im := ImmediateMesh.new()
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var segs := 6
		for i in segs + 1:
			var u := float(i) / float(segs)
			var z := ln * u
			var hw := w * (0.25 + 0.75 * sin(u * PI)) * (1.0 - 0.5 * u)
			im.surface_add_vertex(Vector3(-hw, 0.0, z))
			im.surface_add_vertex(Vector3(hw, 0.0, z))
		im.surface_end()
		var m := _fx_mat(Color(col.r, col.g, col.b, 0.95))
		var mi := MeshInstance3D.new()
		mi.mesh = im
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		var tw := root.create_tween()
		tw.tween_property(m, "albedo_color:a", 0.0, dur).set_ease(Tween.EASE_OUT)
	root.scale = Vector3(1.0, 1.0, 0.55)
	var tw2 := root.create_tween()
	tw2.tween_property(root, "scale", Vector3(1.0, 1.0, 1.12), dur).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw2.tween_callback(root.queue_free)
	spark(pos + Vector3(0.0, 1.0, 0.0) + d * 1.2, Color(color.r, color.g, color.b, 0.95), 8, 8.0, 0.28, 0.22, spr("sparkle"), true, -1.0, 30.0, d)


## ---------------------------------------------------------------------------
## 墨金·书法斩：相机朝向的刀光贴图卡（原创程序贴图 tools/gen_slash_vfx.py，Ink & Gold / Calligraphy 气质）
## ---------------------------------------------------------------------------
const SLASH_DIR := "res://assets/vfx/slash/"
const PACK_DIR := "res://assets/vfx/pack/"
const REAL_DIR := "res://assets/vfx/real/"

## 相机朝向刀光卡：贴图始终正对镜头（哈迪斯式 2D 刀光感），弧顶沿 `dir` 在屏幕上的投影方向展开。
## kind: slash_gold / slash_cyan / slash_heavy / slash_ring / slash_thrust / ink_burst
func slash_card(kind: String, pos: Vector3, dir: Vector3, size: float = 4.0, flip_x: bool = false, dur: float = 0.26, tint: Color = Color(1, 1, 1), spin_deg: float = 0.0, lift: float = 1.05, fwd: float = 0.55, dir_path: String = SLASH_DIR, additive: bool = false) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.001:
		d = Vector3.FORWARD
	d = d.normalized()
	var cam_b := cam.global_transform.basis
	var right := cam_b.x
	var cam_up := cam_b.y
	var back := cam_b.z.normalized()
	var sx := d.dot(right)
	var sy := d.dot(cam_up)
	if kind == "ink_burst" or kind == "slash_ring" or kind.begins_with("magic_"):
		sx = 0.0
		sy = 1.0
	var up_local := right * sx + cam_up * sy
	if up_local.length() < 0.001:
		up_local = cam_up
	up_local = up_local.normalized()
	var x_axis := up_local.cross(back).normalized()
	var root := Node3D.new()
	add_child(root)
	root.global_transform = Transform3D(Basis(x_axis, up_local, back), pos + Vector3(0.0, lift, 0.0) + d * fwd)
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = FxUtil.tex(dir_path + kind + ".png")
	m.albedo_color = Color(tint.r, tint.g, tint.b, 1.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.disable_receive_shadows = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(-size if flip_x else size, size, 1.0)
	root.add_child(mi)
	root.scale = Vector3.ONE * 0.62
	if absf(spin_deg) > 0.01:
		root.rotation.z += deg_to_rad(spin_deg)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE * 1.12, dur).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	if absf(spin_deg) > 0.01:
		tw.tween_property(root, "rotation:z", root.rotation.z + deg_to_rad(spin_deg), dur).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(root.queue_free)


## 命中墨爆（拳脚落点）：墨色放射芒 + 金环 + 金屑，贴在妖物身上朝镜头炸开
func hit_burst(pos: Vector3, big: bool = false, tint: Color = Color(1.0, 0.96, 0.86)) -> void:
	slash_card("ink_burst", pos, Vector3.ZERO, 2.5 if big else 1.5, false, 0.2, tint, 0.0, 0.9, 0.0)
	# 写实加色层：白热星爆 + 金火花
	add_card("real_impact_burst", pos, Vector3.ZERO, 2.7 if big else 1.6, 0.16, tint, 25.0 if big else 0.0, 1.0, 0.0)
	if big:
		add_card("real_spark_burst", pos, Vector3.ZERO, 4.2, 0.26, Color(1.0, 0.92, 0.78), 18.0, 1.05, 0.0)


## 50 张 1024×1024 VFX 大包卡（assets/vfx/pack/）：magic_* 自动正对镜头竖直陈列，其余沿 dir 展开
func pack_card(kind: String, pos: Vector3, dir: Vector3 = Vector3.ZERO, size: float = 4.0, dur: float = 0.32, tint: Color = Color(1, 1, 1), spin_deg: float = 0.0, lift: float = 1.05, fwd: float = 0.0) -> void:
	slash_card(kind, pos, dir, size, false, dur, tint, spin_deg, lift, fwd, PACK_DIR)


## Hovl 风格写实加色粒子卡（assets/vfx/real/，26 张 1024×1024，ADD 混合：白热核心 + 柔光晕 + 火花/烟团）
## kind 例：real_glow_gold / real_star_flare / real_star_flare_cyan / real_shock_ring / real_shock_ring_thick /
##         real_slash_trail / real_slash_trail_cyan / real_spark_burst / real_spark_burst_cyan / real_spark_dots /
##         real_energy_orb / real_energy_orb_fire / real_lightning_bolt / real_lightning_arc / real_fire_burst /
##         real_smoke_puff / real_light_pillar / real_rune_ring / real_ice_shards / real_ice_lotus /
##         real_plasma_swirl / real_impact_burst / real_ember_cracks / real_glow_white / real_glow_cyan / real_glow_violet
func add_card(kind: String, pos: Vector3, dir: Vector3 = Vector3.ZERO, size: float = 4.0, dur: float = 0.3, tint: Color = Color(1, 1, 1), spin_deg: float = 0.0, lift: float = 1.05, fwd: float = 0.0, flip_x: bool = false) -> void:
	slash_card(kind, pos, dir, size, flip_x, dur, tint, spin_deg, lift, fwd, REAL_DIR, true)


## 重击落点冲击：白色闪核 + 地面环 + 放射火花 + 余烬
func impact(pos: Vector3, dir: Vector3 = Vector3.ZERO, color: Color = Color(1.0, 0.9, 0.72), big: bool = false) -> void:
	var s: float = 1.55 if big else 1.05
	# 动态光影：命中瞬间在落点打一盏短促闪灯，把周围石地/墙体照亮一帧
	flash_light(pos + Vector3(0.0, 1.1, 0.0), color, 4.4 if big else 2.5, 9.0 if big else 6.5, 0.2)
	# 表面附着：拳脚/刀剑落点在地面留下墨渍或裂纹（渐隐）
	if big:
		ground_decal("crack", pos, 2.0, rng.randf_range(0.0, 360.0), Color(0.92, 0.88, 0.84, 0.9), 2.6, false)
	else:
		ground_decal("ink", pos, 1.15, rng.randf_range(0.0, 360.0), Color(0.10, 0.09, 0.13, 0.66), 5.0, false)
	flip(7, pos + Vector3(0.0, 0.95, 0.0), 2.2 * s, true, Color(color.r, color.g, color.b, 0.95), 48.0)
	var core := FxUtil.billboard(TEX + "soft_circle.png", Color(1.0, 0.97, 0.92, 0.95), 1.9 * s, true)
	add_child(core)
	core.global_position = pos + Vector3(0.0, 1.0, 0.0)
	var tw := core.create_tween()
	tw.set_parallel(true)
	tw.tween_property(core, "scale", Vector3.ONE * 0.3, 0.14).set_ease(Tween.EASE_IN)
	tw.tween_property(core, "transparency", 1.0, 0.14)
	tw.chain().tween_callback(core.queue_free)
	ring_pulse(pos, 1.7 * s, Color(color.r, color.g, color.b, 0.85), 0.32)
	spark(pos + Vector3(0.0, 1.0, 0.0), Color(color.r, color.g, color.b, 0.95), 12 if big else 7, 9.5 if big else 7.0, 0.32, 0.26, spr("star"), true, -5.0)
	spark(pos + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.98, 0.95, 0.9), 6, 5.0, 0.24, 0.20, spr("sparkle"), true, -2.0)
	ember_burst(pos + Vector3(0.0, 0.6, 0.0), color, 8 if big else 5, 3.4)
	if dir.length() > 0.01:
		var d := Vector3(dir.x, 0.0, dir.z).normalized()
		spark(pos + Vector3(0.0, 1.0, 0.0) + d * 0.4, Color(color.r, color.g, color.b, 0.95), 8, 11.0, 0.3, 0.24, spr("star"), true, -3.0, 34.0, d)
		# 方向性冲击星爆卡：沿击打方向被“打飞”出去的闪光，强化拳脚的方向感与爆发力
		add_card("real_spark_burst", pos + Vector3(0.0, 1.0, 0.0) + d * 0.5, d, 2.3 * s, 0.14, Color(color.r, color.g, color.b, 0.95), 0.0, 0.0, 0.28)


## 旋风斩：360° 大弧 + 双环 + 余烬
func heavy_whirl(pos: Vector3, radius: float = 3.4, color: Color = Color(0.74, 0.95, 1.0)) -> void:
	var d := Vector3(0.0, 0.0, 1.0)
	slash_arc(pos, d, radius, 320.0, color, 0.0, 0.34)
	slash_arc(pos, d, radius * 0.72, 300.0, Color(1.0, 0.98, 0.94), 0.0, 0.30)
	# 墨金书法斩 · 回旋环弧（墨体金边，带飞白）
	slash_card("slash_ring", pos, Vector3.ZERO, radius * 2.35, false, 0.36, Color(1.0, 0.95, 0.86), 110.0, 1.05, 0.0)
	ring_pulse(pos, radius * 1.02, Color(color.r, color.g, color.b, 0.9), 0.42)
	ring_pulse(pos, radius * 0.62, Color(1.0, 0.95, 0.9, 0.7), 0.3)
	ember_burst(pos + Vector3(0.0, 0.4, 0.0), color, 16, 6.0)
	spark(pos + Vector3(0.0, 0.9, 0.0), Color(color.r, color.g, color.b, 0.9), 18, 9.0, 0.36, 0.22, spr("sparkle"), true, -1.0, 180.0)


# ---------------------------------------------------------------------------
# Lightning ribbons (procedural, camera-facing strips via ImmediateMesh)
# ---------------------------------------------------------------------------
func _bolt_points(a: Vector3, b: Vector3, n: int, jitter: float) -> Array:
	var pts: Array = []
	var span := a.distance_to(b)
	for i in n + 1:
		var t := float(i) / float(n)
		var base := a.lerp(b, t)
		var env := sin(t * PI)
		var j := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.25, 0.25), rng.randf_range(-1, 1)) * jitter * env * (0.4 + span * 0.06)
		pts.append(base + j)
	pts[0] = a
	pts[n] = b
	return pts


func _ribbon_bolt(pts: Array, half_w: float, color: Color, life: float = 0.22) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cam_pos := cam.global_position
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in pts.size():
		var p: Vector3 = pts[i]
		var tan: Vector3
		if i == 0:
			tan = (pts[1] as Vector3) - p
		elif i == pts.size() - 1:
			tan = p - (pts[i - 1] as Vector3)
		else:
			tan = (pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)
		tan = tan.normalized()
		var to_cam := (cam_pos - p).normalized()
		var side := tan.cross(to_cam).normalized() * half_w * (1.0 - 0.55 * float(i) / float(pts.size() - 1))
		im.surface_add_vertex(p - side)
		im.surface_add_vertex(p + side)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.material_override = _fx_mat(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(mi, "transparency", 1.0, life)
	tw.tween_callback(mi.queue_free)


func lightning(pos: Vector3, gold: Color = Color(1.0, 0.86, 0.45), height: float = 15.0) -> void:
	var top := pos + Vector3(rng.randf_range(-2.0, 2.0), height, rng.randf_range(-1.2, 1.2))
	var pts := _bolt_points(top, pos + Vector3(0, 0.1, 0), 9, 1.15)
	_ribbon_bolt(pts, 0.55, Color(gold.r, gold.g, gold.b, 0.55), 0.3)
	_ribbon_bolt(pts, 0.20, Color(1.0, 0.98, 0.9, 1.0), 0.26)
	for b in 4:
		var idx := rng.randi_range(2, pts.size() - 3)
		var s: Vector3 = pts[idx]
		var e := s + Vector3(rng.randf_range(-2.6, 2.6), -rng.randf_range(1.6, 3.6), rng.randf_range(-1.8, 1.8))
		var bp := _bolt_points(s, e, 4, 0.55)
		_ribbon_bolt(bp, 0.22, Color(gold.r, gold.g, gold.b, 0.85), 0.28)
	var l := OmniLight3D.new()
	l.light_color = gold
	l.light_energy = 8.0
	l.omni_range = 10.0
	add_child(l)
	l.global_position = pos + Vector3(0, 1.6, 0)
	var tw2 := l.create_tween()
	tw2.tween_property(l, "light_energy", 0.0, 0.28)
	tw2.tween_callback(l.queue_free)


# ---------------------------------------------------------------------------
# Composite effects
# ---------------------------------------------------------------------------
func sword_qi_cast(pos: Vector3, dir: Vector3, big: bool = false) -> void:
	add_card("real_slash_trail_cyan", pos, dir, 3.8 if big else 3.2, 0.22, Color(0.86, 0.96, 1.0), 0.0, 1.05, 0.55)
	slash_arc(pos, dir, 2.9 if big else 2.4, 128.0 if big else 112.0, Color(0.70, 0.94, 1.0), -16.0, 0.22)
	flip(14, pos + Vector3(0, 1.0, 0) + dir * 0.8, 1.9, true, Color(0.82, 0.98, 1.0, 0.95))
	spark(pos + Vector3(0, 1.0, 0) + dir * 1.0, Color(0.66, 0.96, 1.0, 0.95), 7, 6.0, 0.3, 0.22, spr("sparkle"), true, -3.0, 50.0, dir)


func hit_spark(pos: Vector3, tint: Color = Color(0.75, 0.97, 1.0), size: float = 1.9) -> void:
	flip(7, pos + Vector3(0, 0.95, 0), size, true, tint)
	spark(pos + Vector3(0, 1.0, 0), Color(tint.r, tint.g, tint.b, 0.95), 9, 7.5, 0.32, 0.26, spr("star"))


func dash_trail(pos: Vector3, tint: Color = Color(0.55, 0.9, 0.98)) -> void:
	add_card("real_smoke_puff", pos, Vector3.ZERO, 2.2, 0.42, Color(0.55, 0.72, 0.82, 0.75), 25.0, 0.55, 0.0)
	pack_card("slash_wind", pos, Vector3.ZERO, 3.2, 0.26, Color(0.88, 0.98, 0.98), 30.0, 1.0, 0.0)
	flip(3, pos + Vector3(0, 0.9, 0), 2.5, false, Color(0.20, 0.45, 0.60, 0.6), 46.0, 0.75)
	flip(14, pos + Vector3(0, 0.9, 0), 1.8, true, Color(tint.r, tint.g, tint.b, 0.75), 48.0, 0.6)
	spark(pos + Vector3(0, 0.9, 0), Color(tint.r, tint.g, tint.b, 0.9), 5, 2.8, 0.3, 0.22, spr("sparkle"), true, 1.0)
	ember_burst(pos + Vector3(0, 0.5, 0), tint, 3, 1.6)
	dust_wave(pos, Color(0.6, 0.66, 0.7, 0.42), 1.7, 0.36)


func heal_burst(pos: Vector3) -> void:
	add_card("real_glow_cyan", pos, Vector3.ZERO, 2.6, 0.4, Color(0.7, 1.0, 0.86), 30.0, 1.0, 0.0)
	flip(7, pos + Vector3(0, 1.0, 0), 2.2, true, Color(0.6, 1.0, 0.78, 0.95))
	spark(pos + Vector3(0, 0.8, 0), Color(0.55, 1.0, 0.72, 0.95), 12, 4.0, 0.7, 0.26, spr("sparkle"), true, 3.0)
	ring_pulse(pos, 1.6, Color(0.5, 0.95, 0.7, 0.85), 0.5)


func level_up(pos: Vector3) -> void:
	add_card("real_light_pillar", pos, Vector3.ZERO, 4.6, 0.85, Color(1.0, 0.9, 0.68), 0.0, 0.2, 0.0)
	add_card("real_star_flare", pos, Vector3.ZERO, 4.4, 0.55, Color(1.0, 0.92, 0.72), 40.0, 1.7, 0.0)
	pack_card("magic_spirit_orb", pos, Vector3.ZERO, 5.0, 0.6, Color(1.0, 0.96, 0.86), 40.0, 1.35, 0.0)
	pack_card("magic_bagua_gold", pos, Vector3.ZERO, 4.6, 0.7, Color(1.0, 0.92, 0.72), 70.0, 0.28, 0.0)
	flip(13, pos + Vector3(0, 0.5, 0), 5.4, true, Color(1.0, 0.92, 0.7, 0.95), 30.0)
	ring_pulse(pos, 3.6, Color(1.0, 0.86, 0.5, 0.95), 0.7)
	ring_pulse(pos, 2.2, Color(1.0, 0.98, 0.9, 0.9), 0.4)
	spark(pos + Vector3(0, 1.2, 0), Color(1.0, 0.9, 0.6, 0.95), 24, 8.0, 0.9, 0.3, spr("sparkle"), true, 2.5)
	spark(pos + Vector3(0, 1.0, 0), Color(0.65, 0.95, 1.0, 0.95), 10, 5.0, 0.8, 0.26, spr("star"), true, 1.5)
	ember_burst(pos + Vector3(0, 0.5, 0), Color(1.0, 0.82, 0.45), 18, 5.0)


## 天雷诀 strike: lightning bolt + flipbook shockwave + sparks + ground glow.
func thunder_strike(pos: Vector3, radius: float, gold: Color = Color(1.0, 0.85, 0.45)) -> void:
	add_card("real_lightning_bolt", pos, Vector3.ZERO, radius * 4.2, 0.24, Color(0.82, 0.9, 1.0), 0.0, -1.6, 0.0)
	add_card("real_shock_ring", pos, Vector3.ZERO, radius * 3.4, 0.34, Color(0.8, 0.92, 1.0), 0.0, 0.35, 0.0)
	pack_card("magic_thunder_storm", pos, Vector3.ZERO, radius * 2.5, 0.44, Color(0.9, 0.95, 1.0), 0.0, 2.2, 0.0)
	pack_card("magic_talisman_thunder", pos, Vector3.ZERO, radius * 1.5, 0.55, Color(1.0, 1.0, 1.0), 0.0, 2.8, 0.0)
	lightning(pos, gold)
	flip(1, pos + Vector3(0, 0.35, 0), radius * 2.7, true, Color(1.0, 0.9, 0.62, 0.95), 52.0)
	flip(7, pos + Vector3(0, 0.6, 0), radius * 2.0, true, Color(0.8, 0.96, 1.0, 0.85), 55.0)
	flip(10, pos + Vector3(0, 0.8, 0), radius * 1.7, true, Color(1.0, 0.9, 0.75, 0.9), 52.0)
	ring_pulse(pos, radius * 1.35, Color(1.0, 0.88, 0.55, 0.95), 0.5)
	ring_pulse(pos, radius * 0.8, Color(0.85, 0.98, 1.0, 0.8), 0.35)
	spark(pos + Vector3(0, 0.6, 0), Color(1.0, 0.9, 0.6, 0.95), 22, 10.0, 0.5, 0.3, spr("star"))
	spark(pos + Vector3(0, 0.4, 0), Color(0.7, 0.96, 1.0, 0.95), 10, 7.0, 0.45, 0.24, spr("sparkle"))
	ember_burst(pos + Vector3(0, 0.3, 0), Color(1.0, 0.8, 0.45), 14, 4.5)
	# 天雷落点：焦痕裂纹贴地附着 + 大范围闪灯（照亮整个战场一瞬）
	ground_decal("burn", pos, radius * 2.6, rng.randf_range(0.0, 360.0), Color(1.0, 0.92, 0.78, 0.95), 4.5, false)
	ground_decal("crack", pos, radius * 2.1, rng.randf_range(0.0, 360.0), Color(1.0, 0.94, 0.86, 0.85), 3.4, false)
	flash_light(pos + Vector3(0.0, 2.6, 0.0), Color(1.0, 0.9, 0.62), 11.0, 18.0, 0.4)


func boss_slam(pos: Vector3, radius: float) -> void:
	add_card("real_fire_burst", pos, Vector3.ZERO, radius * 2.2, 0.4, Color(1.0, 0.94, 0.86), 0.0, 1.2, 0.0)
	add_card("real_shock_ring_thick", pos, Vector3.ZERO, radius * 3.6, 0.44, Color(1.0, 0.82, 0.6), 0.0, 0.3, 0.0)
	add_card("real_smoke_puff", pos, Vector3.ZERO, radius * 1.9, 0.8, Color(0.5, 0.42, 0.42, 0.8), 60.0, 0.9, 0.0)
	pack_card("magic_bagua_crimson", pos, Vector3.ZERO, radius * 2.6, 0.6, Color(1.0, 0.9, 0.86), 40.0, 0.3, 0.0)
	pack_card("melee_shockwave", pos, Vector3.ZERO, radius * 3.1, 0.5, Color(1.0, 0.82, 0.62), 0.0, 0.55, 0.0)
	flip(9, pos + Vector3(0, 0.4, 0), radius * 2.5, true, Color(1.0, 0.8, 0.66, 0.95), 34.0)
	flip(10, pos + Vector3(0, 0.7, 0), radius * 2.1, true, Color(1.0, 0.85, 0.7, 0.95), 36.0)
	flip(2, pos + Vector3(0, 1.1, 0), radius * 2.3, false, Color(0.20, 0.16, 0.22, 0.9), 30.0)
	ring_pulse(pos, radius * 1.25, Color(1.0, 0.72, 0.4, 0.95), 0.55)
	ring_pulse(pos, radius * 0.9, Color(0.95, 0.35, 0.25, 0.85), 0.4)
	spark(pos + Vector3(0, 0.6, 0), Color(1.0, 0.75, 0.45, 0.95), 26, 11.0, 0.55, 0.34, spr("star"))
	ink_drops(pos + Vector3(0, 0.6, 0), 16, 0.42, 8.0)
	ember_burst(pos + Vector3(0, 0.4, 0), Color(1.0, 0.55, 0.25), 22, 6.5)
	flash_light(pos + Vector3(0.0, 1.6, 0.0), Color(1.0, 0.72, 0.42), 8.0, 14.0, 0.32)
	ground_decal("crack", pos, radius * 2.3, rng.randf_range(0.0, 360.0), Color(1.0, 0.86, 0.74, 0.92), 6.0, false)
	dust_wave(pos, Color(0.62, 0.5, 0.42, 0.5), radius * 2.6, 0.55)


func death_burst(pos: Vector3, kind: String, is_boss: bool = false) -> void:
	if kind == "wisp":
		flip(7, pos + Vector3(0, 1.1, 0), 2.3, true, Color(0.72, 0.96, 1.0, 0.95), 42.0)
		spark(pos + Vector3(0, 1.1, 0), Color(0.65, 0.95, 1.0, 0.95), 10, 5.5, 0.4, 0.24, spr("sparkle"))
		ink_drops(pos + Vector3(0, 1.0, 0), 4, 0.22, 3.5, Color(0.2, 0.36, 0.45, 0.85))
		return
	if is_boss:
		add_card("real_spark_burst", pos, Vector3.ZERO, 7.0, 0.55, Color(1.0, 0.9, 0.72), 30.0, 1.4, 0.0)
		add_card("real_star_flare", pos, Vector3.ZERO, 7.6, 0.7, Color(1.0, 0.92, 0.75), 60.0, 1.8, 0.0)
		pack_card("magic_hexagram", pos, Vector3.ZERO, 7.4, 0.75, Color(1.0, 0.92, 0.78), 50.0, 1.6, 0.0)
		pack_card("melee_guard_spark", pos, Vector3.ZERO, 6.0, 0.45, Color(1.0, 0.9, 0.72), 0.0, 1.2, 0.0)
		flip(9, pos + Vector3(0, 0.6, 0), 6.2, true, Color(1.0, 0.86, 0.7, 0.95), 30.0)
		flip(10, pos + Vector3(0, 0.9, 0), 5.2, true, Color(1.0, 0.9, 0.8, 0.95), 32.0)
		flip(2, pos + Vector3(0, 1.5, 0), 6.0, false, Color(0.18, 0.15, 0.22, 0.92), 26.0)
		flip(3, pos + Vector3(0, 1.8, 0), 4.6, false, Color(0.9, 0.88, 0.84, 0.8), 30.0)
		ring_pulse(pos, 6.2, Color(1.0, 0.82, 0.5, 0.95), 0.8)
		ring_pulse(pos, 3.6, Color(1.0, 0.95, 0.88, 0.9), 0.5)
		spark(pos + Vector3(0, 1.2, 0), Color(1.0, 0.86, 0.55, 0.95), 40, 12.0, 1.0, 0.36, spr("star"), true, -4.0)
		ink_drops(pos + Vector3(0, 1.2, 0), 30, 0.5, 10.0)
		ember_burst(pos + Vector3(0, 1.0, 0), Color(1.0, 0.6, 0.3), 36, 8.0)
		return
	# ink beasts dissolve into a splash of ink + coloured flecks
	add_card("real_smoke_puff", pos, Vector3.ZERO, 2.6, 0.55, Color(0.6, 0.58, 0.66, 0.8), 30.0, 0.9, 0.0)
	add_card("real_spark_dots", pos, Vector3.ZERO, 3.0, 0.45, Color(1.0, 0.92, 0.78), 0.0, 1.1, 0.0)
	pack_card("melee_ink_splat", pos, Vector3.ZERO, 2.9, 0.3, Color(1.0, 0.96, 0.9), 0.0, 0.9, 0.0)
	var fleck := Color(0.95, 0.45, 0.35, 0.9) if kind == "wolf" else Color(0.95, 0.82, 0.5, 0.9)
	flip(2, pos + Vector3(0, 0.8, 0), 2.7, false, Color(0.20, 0.17, 0.24, 0.9), 36.0)
	flip(3, pos + Vector3(0, 0.7, 0), 2.1, false, Color(0.34, 0.30, 0.4, 0.6), 40.0)
	play_ink_splash(pos)
	ground_decal("ink", pos, 2.4, rng.randf_range(0.0, 360.0), Color(0.09, 0.085, 0.11, 0.78), 7.0, false)
	spark(pos + Vector3(0, 0.9, 0), fleck, 8, 6.0, 0.45, 0.26, spr("star"))
	ink_drops(pos + Vector3(0, 0.8, 0), 9, 0.34, 6.0)
	ember_burst(pos + Vector3(0, 0.6, 0), fleck, 6, 3.0)


func play_ink_splash(pos: Vector3) -> void:
	# tiny extra ink puff near the ground
	spark(pos + Vector3(0, 0.2, 0), Color(0.12, 0.10, 0.16, 0.9), 6, 3.0, 0.5, 0.5, TEX + "ink_splat.png", false, -2.0)


# ===========================================================================
# 动态光影 · 瞬时闪灯（命中 / 天雷 / 重击 / 砸地）
# ===========================================================================
func flash_light(pos: Vector3, color: Color, energy: float = 5.0, rng_range: float = 9.0, dur: float = 0.22) -> void:
	if get_child_count() > 560:
		return
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng_range
	l.omni_attenuation = 1.7
	l.shadow_enabled = false
	add_child(l)
	l.global_position = pos
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


# ===========================================================================
# 表面附着 · 贴地贴花（GL Compatibility 无 Decal 节点 → 贴地 quad 贴花池，随时间淡出）
#   kind: crack(裂纹) burn(余烬焦痕) ink(墨渍) ink_pack(墨爆) soft(尘印) ring(光环) dust(尘浪)
# ===========================================================================
const DECAL_DIR := {
	"crack": PACK_DIR + "melee_ground_crack.png",
	"burn": REAL_DIR + "real_ember_cracks.png",
	"ink": TEX + "ink_splat.png",
	"ink_pack": PACK_DIR + "melee_ink_splat.png",
	"soft": TEX + "soft_circle.png",
	"ring": TEX + "glow_ring.png",
	"dust": PACK_DIR + "melee_dust_dash.png",
}
var _decals: Array = []


func ground_decal(kind: String, pos: Vector3, size: float = 1.6, rot_deg: float = 0.0, color: Color = Color.WHITE, life: float = 2.4, additive: bool = false) -> MeshInstance3D:
	if not DECAL_DIR.has(kind):
		return null
	while _decals.size() >= 16:
		var old = _decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var q := FxUtil.ground_quad(str(DECAL_DIR[kind]), color, Vector2(size, size), additive, rot_deg)
	q.material_override = q.material_override.duplicate()   # 独立材质才能单独淡出，不污染缓存
	q.position = Vector3(pos.x, 0.058 + randf() * 0.006, pos.z)
	add_child(q)
	_decals.append(q)
	var m: StandardMaterial3D = q.material_override
	var tw := q.create_tween()
	tw.tween_interval(maxf(0.05, life * 0.45))
	tw.tween_property(m, "albedo_color:a", 0.0, maxf(0.1, life * 0.55)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_decals.erase(q)
		if is_instance_valid(q):
			q.queue_free())
	return q


# ===========================================================================
# 粒子系统 · 脚步扬尘（落地尘印）/ 地面尘浪
# ===========================================================================
func footstep(pos: Vector3, side: Vector3 = Vector3.ZERO, running: bool = false, dust_col: Color = Color(0.66, 0.61, 0.54, 0.36)) -> void:
	var p := Vector3(pos.x, 0.05, pos.z)
	var sd := side
	sd.y = 0.0
	spark(p + Vector3(0.0, 0.05, 0.0), dust_col, 7 if running else 4, 1.9 if running else 1.2, 0.6, 0.46 if running else 0.32, TEX + "soft_circle.png", false, 0.25, 75.0, Vector3.UP + sd * 0.5)
	if running:
		spark(p + Vector3(0.0, 0.04, 0.0) - sd * 0.25, Color(1.0, 0.9, 0.68, 0.85), 3, 3.4, 0.24, 0.12, spr("sparkle"), true, -1.2, 60.0, -sd + Vector3(0.0, 0.6, 0.0))
	# 表面附着：尘印（快步=扬尘印，慢走=淡鞋印）
	ground_decal("soft", p - sd * 0.14, 0.66 if running else 0.44, rng.randf_range(0.0, 360.0), Color(0.56, 0.51, 0.45, 0.5 if running else 0.34), 2.2 if running else 1.5, false)


func dust_wave(pos: Vector3, color: Color = Color(0.66, 0.60, 0.52, 0.52), size: float = 2.4, dur: float = 0.4) -> void:
	var p := Vector3(pos.x, 0.07, pos.z)
	var q := FxUtil.ground_quad(TEX + "glow_ring.png", color, Vector2(size * 0.45, size * 0.45), false, rng.randf_range(0.0, 360.0))
	q.material_override = q.material_override.duplicate()
	add_child(q)
	q.position = p
	var tw := q.create_tween()
	tw.set_parallel(true)
	tw.tween_property(q, "scale", Vector3(size, size, 1.0), dur).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(q.material_override, "albedo_color:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(q.queue_free)
	spark(p + Vector3(0.0, 0.08, 0.0), color, 12, size * 1.3, dur + 0.18, 0.5, TEX + "soft_circle.png", false, 0.45, 88.0, Vector3.UP)


# ===========================================================================
# P11 手绘动作 VFX（GitHub: kanaworksai-hue/kanaworks-sakuga-vfx，90 组手绘序列帧，免费使用并署名 @KanaWorks_AI）
# 用 Sprite3D + hframes/vframes 逐帧播放，作为命中/技能/打击感的主视觉层
# ===========================================================================
const SAKU_DIR := "res://assets/vfx/sakuga/"


func _saku_mat(add: bool, tint: Color, tex: Texture2D = null) -> StandardMaterial3D:
	# 注意：Sprite3D 一旦挂 material_override，节点自身 texture 不再自动绑定，必须在材质里显式 albedo_texture
	var tkey := (tex.resource_path if tex != null else "")
	var key := "%s|%s|%s" % [str(add), tint.to_html(), tkey]
	if _saku_mats.has(key):
		return _saku_mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED if add else BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	m.disable_receive_shadows = true
	m.disable_fog = true
	m.albedo_color = tint
	_saku_mats[key] = m
	return m


## 播放一组手绘序列帧特效。opts: add/flip/tint/fps/start/loop/life/ground/rot/alpha/anchor_ground
func sakuga(id: String, pos: Vector3, size: float = -1.0, opts: Dictionary = {}) -> Sprite3D:
	var meta: Dictionary = SAKU_META.get(id, {})
	if meta.is_empty():
		return null
	var tex: Texture2D = FxUtil.tex(SAKU_DIR + id + ".png")
	if tex == null:
		return null
	var form := str(meta.get("form", ""))
	var ground_auto: bool = str(meta.get("anchor", "center")) == "ground" and (form in ["column", "strike", "vortex", "aura"])
	var on_ground: bool = bool(opts.get("ground", ground_auto))
	var gx := int(meta["gx"])
	var gy := int(meta["gy"])
	var n := int(meta["n"])
	var w := float(tex.get_width()) / float(gx)
	var h := float(tex.get_height()) / float(gy)
	if size <= 0.0:
		size = float(meta["size"]) * 0.92
	var s := Sprite3D.new()
	s.texture = tex
	s.hframes = gx
	s.vframes = gy
	s.frame = clampi(int(opts.get("start", meta.get("contact", 0))), 0, n - 1)
	s.pixel_size = size / w
	s.shaded = false
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.modulate = Color.WHITE
	s.render_priority = 2
	s.flip_h = bool(opts.get("flip", false))
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var add: bool = bool(opts.get("add", false))
	var al: float = float(opts.get("alpha", 1.0))
	var tint: Color = opts.get("tint", Color(1, 1, 1))
	tint = Color(tint.r, tint.g, tint.b, al)
	var m: StandardMaterial3D = _saku_mat(add, tint, tex)
	if on_ground:
		var gm := m.duplicate() as StandardMaterial3D
		gm.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		s.material_override = gm
		s.rotation = Vector3(-PI * 0.5, 0.0, float(opts.get("rot", 0.0)))
		s.position = Vector3(pos.x, 0.06 + float(opts.get("lift", 0.0)), pos.z)
	else:
		s.material_override = m
		var yoff := 0.0
		if form in ["column", "strike"] and not bool(opts.get("no_lift", false)):
			yoff = 0.5 * (h / w) * size * 0.92
		s.position = Vector3(pos.x, pos.y + yoff, pos.z)
	add_child(s)
	var loop: bool = bool(opts.get("loop", meta.get("loop", false)))
	var fps: float = float(opts.get("fps", float(meta["fps"])))
	_saku.append({
		"s": s, "n": n, "fps": fps, "t": 0.0, "f": float(s.frame), "loop": loop,
		"life": float(opts.get("life", float(n) / maxf(1.0, fps))), "size": size,
	})
	return s


## 命中冲击：按元素挑选手绘冲击波（风=拳脚 / 冰=剑仙青蓝 / 火=武士 / 毒=摆渡人 / 暗=法师 / 雷 / 光）
func sakuga_hit(elem: String, pos: Vector3, big: bool = false, tint: Color = Color.WHITE) -> void:
	var id := "wind_impact_01"
	match elem:
		"sword":
			id = "ice_impact_02" if big else "ice_impact_01"
		"fire":
			id = "fire_impact_02" if big else "fire_impact_01"
		"thunder":
			id = "thunder_impact_02" if big else "thunder_impact_01"
		"dark":
			id = "dark_impact_02" if big else "dark_impact_01"
		"poison":
			id = "poison_impact_02" if big else "poison_impact_01"
		"light":
			id = "light_impact_02" if big else "light_impact_01"
		"rock":
			id = "rock_impact_01"
		"water":
			id = "water_impact_01"
		_:
			id = "wind_impact_01"
	sakuga(id, pos, 3.7 if big else 2.5, {"fps": 34.0 if big else 40.0, "tint": tint})
	if elem == "fist" and big:
		sakuga("rock_impact_01", Vector3(pos.x, 0.55, pos.z), 3.2, {"fps": 36.0})


func _process(delta: float) -> void:
	if _saku.is_empty():
		return
	for i in range(_saku.size() - 1, -1, -1):
		var e: Dictionary = _saku[i]
		var s: Sprite3D = e["s"]
		if s == null or not is_instance_valid(s):
			_saku.remove_at(i)
			continue
		e["t"] = float(e["t"]) + delta
		var tt: float = float(e["t"])
		var f: int = int(e["f"]) + int(tt * float(e["fps"]))
		if bool(e["loop"]):
			if tt >= float(e["life"]):
				s.queue_free()
				_saku.remove_at(i)
				continue
			f = f % int(e["n"])
		elif f >= int(e["n"]):
			s.queue_free()
			_saku.remove_at(i)
			continue
		if f != s.frame:
			s.frame = f
