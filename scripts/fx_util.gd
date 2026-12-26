class_name FxUtil
extends RefCounted
## Shared palette, texture cache & billboard / ground-decal material factories.

const COL_INK := Color("23222a")
const COL_INK_SOFT := Color("4c4a52")
const COL_PAPER := Color("f3ead6")
const COL_PAPER_DARK := Color("e2d4b6")
const COL_VERMILION := Color("b83a2c")
const COL_JADE := Color("2f7d6b")
const COL_GOLD := Color("c9953e")
const COL_CYAN := Color("6fe3f2")
const COL_HP := Color("c23a2e")
const COL_HEAL := Color("5fbf8a")

# ---- 暗夜地牢 UI 色板（仙侠·哈迪斯式） ----
const COL_PANEL := Color(0.070, 0.064, 0.100, 0.94)
const COL_PANEL_SOLID := Color(0.080, 0.072, 0.112, 0.985)
const COL_PANEL_EDGE := Color("8a6a34")
const COL_GOLD_HI := Color("e4b763")
const COL_CRIMSON := Color("b6352c")
const COL_CRIMSON_HI := Color("e05545")
const COL_IVORY := Color("efe3c8")
const COL_MUTED := Color("9d927f")
const COL_CYAN_GLOW := Color("7fe6ff")

const TEX_DIR := "res://assets/textures/"
const SPR_DIR := "res://assets/vfx/sprites/"


static func col(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)

static var _tex_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}


static func tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path)
	return _tex_cache[path]


static func billboard_material(texture_path: String, color: Color, additive: bool, vertex_color: bool = false) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s" % [texture_path, color.to_html(), additive, vertex_color]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(texture_path)
	m.albedo_color = color
	m.vertex_color_use_as_albedo = vertex_color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED if additive else BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	m.disable_receive_shadows = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mat_cache[key] = m
	return m


static func ground_material(texture_path: String, color: Color, additive: bool) -> StandardMaterial3D:
	var key := "G|%s|%s|%s" % [texture_path, color.to_html(), additive]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(texture_path)
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED if additive else BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	m.disable_receive_shadows = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mat_cache[key] = m
	return m


## Camera-facing quad (billboard) sprite of world-space `size` (uniform).
static func billboard(texture_path: String, color: Color, size: float, additive: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	mi.mesh = qm
	mi.material_override = billboard_material(texture_path, color, additive)
	mi.scale = Vector3(size, size, size)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Quad lying flat on the ground (rotated -90 on X). `size` is world XZ footprint.
static func ground_quad(texture_path: String, color: Color, size: Vector2, additive: bool = true, yaw_deg: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	mi.mesh = qm
	mi.material_override = ground_material(texture_path, color, additive)
	mi.scale = Vector3(size.x, size.y, 1.0)
	mi.rotation_degrees = Vector3(-90.0, yaw_deg, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
