extends Node3D
class_name InkPet
## 墨灵（参考《墨境》墨宠「墨啾」）：常随主角身侧，自动向最近妖物吐墨弹；
## 按两件墨宝的五行组合化形（21 种形态，见 MoJing.pet_form），冷却一到自动放「灵技」。

var main: Node = null
var form: Dictionary = {}
var atk_t := 1.2
var ult_t := 5.0
var _orbit := 0.0
var _bob := 0.0

var core: MeshInstance3D
var core_mat: StandardMaterial3D
var halo: MeshInstance3D
var halo_mat: StandardMaterial3D
var star: MeshInstance3D
var star_mat: StandardMaterial3D
var light: OmniLight3D


func setup(m: Node) -> void:
	main = m
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)

	# 墨核：乌墨球体 + 五行元素自发光
	core = MeshInstance3D.new()
	core.name = "PetCore"
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	sm.radial_segments = 20
	sm.rings = 10
	core.mesh = sm
	core_mat = StandardMaterial3D.new()
	core_mat.albedo_color = Color(0.055, 0.055, 0.075)
	core_mat.roughness = 0.32
	core_mat.emission_enabled = true
	core_mat.emission = Color(0.9, 0.4, 0.25)
	core_mat.emission_energy_multiplier = 1.5
	core.material_override = core_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(core)

	# 元素光晕
	halo = MeshInstance3D.new()
	halo.mesh = qm
	halo_mat = StandardMaterial3D.new()
	halo_mat.albedo_texture = FxUtil.tex(FxUtil.TEX_DIR + "soft_circle.png")
	halo_mat.albedo_color = Color(0.9, 0.4, 0.25, 0.55)
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo_mat.billboard_keep_scale = true
	halo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	halo.material_override = halo_mat
	halo.scale = Vector3(1.7, 1.7, 1.7)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)

	# 星芒（魂火）
	star = MeshInstance3D.new()
	star.mesh = qm
	star_mat = StandardMaterial3D.new()
	star_mat.albedo_texture = FxUtil.tex(FxUtil.SPR_DIR + "star_a.png")
	star_mat.albedo_color = Color(1.0, 0.9, 0.8, 0.9)
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	star_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	star_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	star_mat.billboard_keep_scale = true
	star_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	star_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	star.material_override = star_mat
	star.scale = Vector3(0.62, 0.62, 0.62)
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(star)

	# 五行灵光
	light = OmniLight3D.new()
	light.light_color = Color(0.9, 0.4, 0.25)
	light.light_energy = 1.0
	light.omni_range = 4.6
	light.omni_attenuation = 1.5
	light.shadow_enabled = false
	add_child(light)

	set_form(MoJing.pet_form("", ""))
	visible = false


func set_form(f: Dictionary) -> void:
	form = f
	var col: Color = f.get("color", Color(0.56, 0.62, 0.78))
	var mult: float = float(f.get("mult", 1.0))
	core_mat.emission = col
	core_mat.emission_energy_multiplier = 1.3 + (mult - 1.0) * 1.5
	halo_mat.albedo_color = Color(col.r, col.g, col.b, 0.5)
	star_mat.albedo_color = Color(minf(1.0, col.r + 0.2), minf(1.0, col.g + 0.2), minf(1.0, col.b + 0.2), 0.9)
	light.light_color = col
	light.light_energy = 0.9 + 0.45 * mult
	core.scale = Vector3.ONE * (0.9 + 0.22 * (mult - 1.0))
	star.scale = Vector3.ONE * (0.55 + 0.3 * (mult - 1.0))


func form_color() -> Color:
	return form.get("color", Color(0.56, 0.62, 0.78))


func reset_at(pos: Vector3, f: Dictionary) -> void:
	set_form(f)
	position = pos
	_orbit = 0.0
	_bob = 0.0
	atk_t = 0.9
	ult_t = 5.0
	visible = true


func tick(dt: float, hero_pos: Vector3) -> void:
	if main == null or not visible:
		return
	_bob += dt
	_orbit += dt * 0.62
	var target: Vector3 = hero_pos + Vector3(cos(_orbit) * 1.75, 1.15 + sin(_bob * 2.6) * 0.14, sin(_orbit) * 1.75)
	position = position.lerp(target, clampf(1.0 - exp(-4.6 * dt), 0.0, 1.0))
	var mult: float = float(form.get("mult", 1.0))
	halo.scale = Vector3.ONE * (1.6 + 0.5 * (mult - 1.0)) * (1.0 + 0.08 * sin(_bob * 4.2))
	core.rotation.y += dt * 1.6
	core.rotation.x += dt * 0.7
	if main.state != "playing":
		return
	var hero: Hero = main.hero
	if hero == null or hero.dead:
		return
	atk_t = maxf(0.0, atk_t - dt)
	ult_t = maxf(0.0, ult_t - dt)
	if atk_t <= 0.0:
		if main.pet_auto_attack(self):
			atk_t = 1.7 * float(hero.pet_rate_mult)
	if ult_t <= 0.0:
		if main.pet_cast_ult(self):
			ult_t = 13.0 * float(hero.pet_cd_mult)
	if main.rng.randf() < dt * 5.0:
		var c := form_color()
		main.vfx.spark(position, Color(c.r, c.g, c.b, 0.8), 1, 1.1, 0.42, 0.14, main.vfx.spr("sparkle"), true, 0.8)