extends Node3D
class_name GameVFX
## Ink-wash VFX director. Mixes OpenGameArt CC0 flipbook sheets ("Animated particle effects #1" by para),
## CC0 light plates ("Lens-Flares and Particles" by hackcraft.de) and procedural ink / lightning ribbons.

const FLIP_DIR := "res://assets/vfx/flip/particlefx_%02d.png"
const TEX := "res://assets/textures/"

var rng := RandomNumberGenerator.new()
var _num_font: Font
var _flip_mats: Dictionary = {}


func _ready() -> void:
	rng.seed = 20261226
	_num_font = load("res://assets/fonts/ZCOOLKuaiLe-Regular.ttf")


func spr(name: String) -> String:
	return FxUtil.SPR_DIR + name + "_a.png"


# ---------------------------------------------------------------------------
# Flipbook sprite (8x8 frames of 128px, 64 frames total)
# ---------------------------------------------------------------------------
func flip(idx: int, pos: Vector3, size: float = 2.4, additive: bool = true, tint: Color = Color.WHITE, fps: float = 36.0, life_scale: float = 1.0) -> void:
	var path: String = FLIP_DIR % idx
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


func float_text(pos: Vector3, text: String, color: Color = Color("fff3d0"), size: float = 1.0) -> void:
	if _num_font == null:
		_num_font = load("res://assets/fonts/ZCOOLKuaiLe-Regular.ttf")
	var l := Label3D.new()
	l.text = text
	l.font = _num_font
	l.font_size = 64
	l.pixel_size = 0.0085 * size
	l.outline_size = 16
	l.outline_modulate = Color(0.09, 0.08, 0.1, 0.95)
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.shaded = false
	l.fixed_size = false
	l.render_priority = 5
	l.outline_render_priority = 4
	add_child(l)
	l.global_position = pos + Vector3(0, 2.0, 0)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position", l.global_position + Vector3(0, 1.0, 0), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.6).set_delay(0.2)
	tw.tween_property(l, "outline_modulate:a", 0.0, 0.6).set_delay(0.2)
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
	tw.tween_property(mi, "transparency", 1.0, dur).set_delay(dur * 0.35)
	tw.chain().tween_callback(mi.queue_free)


## Expanding "danger" marker that fills up during `dur` seconds (then caller triggers damage).
func telegraph(pos: Vector3, radius: float, dur: float, color: Color = Color(0.86, 0.23, 0.16)) -> void:
	var outer := FxUtil.ground_quad(TEX + "glow_ring.png", Color(color.r, color.g, color.b, 0.9), Vector2(radius * 2.0 / 0.72, radius * 2.0 / 0.72), true)
	add_child(outer)
	outer.global_position = pos + Vector3(0, 0.085, 0)
	var fill := FxUtil.ground_quad(TEX + "soft_circle.png", Color(color.r, color.g, color.b, 0.42), Vector2(radius * 2.0, radius * 2.0), true)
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
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(mi, "transparency", 1.0, life)
	tw.tween_callback(mi.queue_free)


func lightning(pos: Vector3, gold: Color = Color(1.0, 0.86, 0.45), height: float = 15.0) -> void:
	var top := pos + Vector3(rng.randf_range(-2.0, 2.0), height, rng.randf_range(-1.2, 1.2))
	var pts := _bolt_points(top, pos + Vector3(0, 0.1, 0), 9, 1.15)
	_ribbon_bolt(pts, 0.5, Color(gold.r, gold.g, gold.b, 0.55), 0.3)
	_ribbon_bolt(pts, 0.19, Color(1.0, 0.98, 0.9, 1.0), 0.26)
	for b in 4:
		var idx := rng.randi_range(2, pts.size() - 3)
		var s: Vector3 = pts[idx]
		var e := s + Vector3(rng.randf_range(-2.6, 2.6), -rng.randf_range(1.6, 3.6), rng.randf_range(-1.8, 1.8))
		var bp := _bolt_points(s, e, 4, 0.55)
		_ribbon_bolt(bp, 0.22, Color(gold.r, gold.g, gold.b, 0.85), 0.28)
	var l := OmniLight3D.new()
	l.light_color = gold
	l.light_energy = 6.5
	l.omni_range = 9.0
	add_child(l)
	l.global_position = pos + Vector3(0, 1.6, 0)
	var tw2 := l.create_tween()
	tw2.tween_property(l, "light_energy", 0.0, 0.25)
	tw2.tween_callback(l.queue_free)


# ---------------------------------------------------------------------------
# Composite effects
# ---------------------------------------------------------------------------
func sword_qi_cast(pos: Vector3, dir: Vector3) -> void:
	flip(14, pos + Vector3(0, 1.0, 0) + dir * 0.7, 1.7, true, Color(0.82, 0.98, 1.0, 0.95))
	spark(pos + Vector3(0, 1.0, 0) + dir * 0.9, Color(0.6, 0.95, 1.0, 0.95), 5, 4.5, 0.3, 0.22, spr("sparkle"))


func hit_spark(pos: Vector3, tint: Color = Color(0.75, 0.97, 1.0), size: float = 1.9) -> void:
	flip(7, pos + Vector3(0, 0.95, 0), size, true, tint)
	spark(pos + Vector3(0, 1.0, 0), Color(tint.r, tint.g, tint.b, 0.95), 7, 6.5, 0.32, 0.26, spr("star"))


func dash_trail(pos: Vector3, tint: Color = Color(0.55, 0.9, 0.98)) -> void:
	flip(3, pos + Vector3(0, 0.9, 0), 2.3, false, Color(0.32, 0.55, 0.62, 0.55), 44.0, 0.8)
	spark(pos + Vector3(0, 0.9, 0), Color(tint.r, tint.g, tint.b, 0.9), 4, 2.4, 0.3, 0.22, spr("sparkle"), true, 1.0)


func heal_burst(pos: Vector3) -> void:
	flip(7, pos + Vector3(0, 1.0, 0), 2.2, true, Color(0.6, 1.0, 0.78, 0.95))
	spark(pos + Vector3(0, 0.8, 0), Color(0.55, 1.0, 0.72, 0.95), 12, 4.0, 0.7, 0.26, spr("sparkle"), true, 3.0)
	ring_pulse(pos, 1.6, Color(0.5, 0.95, 0.7, 0.85), 0.5)


func level_up(pos: Vector3) -> void:
	flip(13, pos + Vector3(0, 0.5, 0), 5.4, true, Color(1.0, 0.92, 0.7, 0.95), 30.0)
	ring_pulse(pos, 3.6, Color(1.0, 0.86, 0.5, 0.95), 0.7)
	spark(pos + Vector3(0, 1.2, 0), Color(1.0, 0.9, 0.6, 0.95), 24, 8.0, 0.9, 0.3, spr("sparkle"), true, 2.5)
	spark(pos + Vector3(0, 1.0, 0), Color(0.65, 0.95, 1.0, 0.95), 10, 5.0, 0.8, 0.26, spr("star"), true, 1.5)


## 天雷诀 strike: lightning bolt + flipbook shockwave + sparks + ground glow.
func thunder_strike(pos: Vector3, radius: float, gold: Color = Color(1.0, 0.85, 0.45)) -> void:
	lightning(pos, gold)
	flip(1, pos + Vector3(0, 0.35, 0), radius * 2.7, true, Color(1.0, 0.9, 0.62, 0.95), 52.0)
	flip(7, pos + Vector3(0, 0.6, 0), radius * 2.0, true, Color(0.8, 0.96, 1.0, 0.85), 55.0)
	flip(10, pos + Vector3(0, 0.8, 0), radius * 1.7, true, Color(1.0, 0.9, 0.75, 0.9), 52.0)
	ring_pulse(pos, radius * 1.25, Color(1.0, 0.88, 0.55, 0.95), 0.5)
	ring_pulse(pos, radius * 0.8, Color(0.85, 0.98, 1.0, 0.8), 0.35)
	spark(pos + Vector3(0, 0.6, 0), Color(1.0, 0.9, 0.6, 0.95), 22, 10.0, 0.5, 0.3, spr("star"))
	spark(pos + Vector3(0, 0.4, 0), Color(0.7, 0.96, 1.0, 0.95), 10, 7.0, 0.45, 0.24, spr("sparkle"))


func boss_slam(pos: Vector3, radius: float) -> void:
	flip(9, pos + Vector3(0, 0.4, 0), radius * 2.5, true, Color(1.0, 0.85, 0.7, 0.95), 34.0)
	flip(10, pos + Vector3(0, 0.7, 0), radius * 2.1, true, Color(1.0, 0.88, 0.72, 0.95), 36.0)
	flip(2, pos + Vector3(0, 1.1, 0), radius * 2.3, false, Color(0.26, 0.24, 0.3, 0.85), 30.0)
	ring_pulse(pos, radius * 1.2, Color(1.0, 0.72, 0.4, 0.95), 0.55)
	ring_pulse(pos, radius * 0.9, Color(0.95, 0.35, 0.25, 0.85), 0.4)
	spark(pos + Vector3(0, 0.6, 0), Color(1.0, 0.75, 0.45, 0.95), 26, 11.0, 0.55, 0.34, spr("star"))
	ink_drops(pos + Vector3(0, 0.6, 0), 16, 0.42, 8.0)


func death_burst(pos: Vector3, kind: String, is_boss: bool = false) -> void:
	if kind == "wisp":
		flip(7, pos + Vector3(0, 1.1, 0), 2.3, true, Color(0.72, 0.96, 1.0, 0.95), 42.0)
		spark(pos + Vector3(0, 1.1, 0), Color(0.65, 0.95, 1.0, 0.95), 10, 5.5, 0.4, 0.24, spr("sparkle"))
		ink_drops(pos + Vector3(0, 1.0, 0), 4, 0.22, 3.5, Color(0.2, 0.36, 0.45, 0.85))
		return
	if is_boss:
		flip(9, pos + Vector3(0, 0.6, 0), 6.2, true, Color(1.0, 0.88, 0.72, 0.95), 30.0)
		flip(10, pos + Vector3(0, 0.9, 0), 5.2, true, Color(1.0, 0.9, 0.8, 0.95), 32.0)
		flip(2, pos + Vector3(0, 1.5, 0), 6.0, false, Color(0.24, 0.22, 0.28, 0.92), 26.0)
		flip(3, pos + Vector3(0, 1.8, 0), 4.6, false, Color(0.9, 0.88, 0.84, 0.8), 30.0)
		ring_pulse(pos, 5.4, Color(1.0, 0.82, 0.5, 0.95), 0.8)
		spark(pos + Vector3(0, 1.2, 0), Color(1.0, 0.86, 0.55, 0.95), 40, 12.0, 1.0, 0.36, spr("star"), true, -4.0)
		ink_drops(pos + Vector3(0, 1.2, 0), 30, 0.5, 10.0)
		return
	# ink beasts dissolve into a splash of ink + coloured flecks
	var fleck := Color(0.95, 0.45, 0.35, 0.9) if kind == "wolf" else Color(0.95, 0.82, 0.5, 0.9)
	flip(2, pos + Vector3(0, 0.8, 0), 2.7, false, Color(0.24, 0.22, 0.28, 0.9), 36.0)
	flip(3, pos + Vector3(0, 0.7, 0), 2.1, false, Color(0.34, 0.32, 0.4, 0.6), 40.0)
	play_ink_splash(pos)
	spark(pos + Vector3(0, 0.9, 0), fleck, 8, 6.0, 0.45, 0.26, spr("star"))
	ink_drops(pos + Vector3(0, 0.8, 0), 9, 0.34, 6.0)


func play_ink_splash(pos: Vector3) -> void:
	# tiny extra ink puff near the ground
	spark(pos + Vector3(0, 0.2, 0), Color(0.15, 0.14, 0.19, 0.9), 6, 3.0, 0.5, 0.5, TEX + "ink_splat.png", false, -2.0)
