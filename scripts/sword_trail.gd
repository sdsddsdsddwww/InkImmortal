extends MeshInstance3D
class_name SwordTrail
## 3D 剑光拖尾（Trail3D 自研版）：不依赖贴图卡，沿手掌骨骼驱动的剑身（内缘 = 剑柄侧、外缘 = 剑尖）
## 每帧记录一对世界坐标点，用 ImmediateMesh 拼一条随时间淡出的三角带，加色混合。
## 用 top_level 让网格直接写在世界空间里，不受主角旋转/缩放影响。

const MAX_SAMPLES := 26

var life := 0.17
var points: Array = []
var active := false
var _im: ImmediateMesh
var _mat: StandardMaterial3D


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_im = ImmediateMesh.new()
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = _mat
	visible = false
	set_process(false)


## 每帧喂一个采样：inner = 剑身靠手一侧，tip = 剑尖，c = 基色
func push_point(inner: Vector3, tip: Vector3, c: Color) -> void:
	active = true
	visible = true
	set_process(true)
	if points.size() > 0:
		var last: Dictionary = points[points.size() - 1]
		if (last["r"] as Vector3).distance_squared_to(tip) < 0.0003:
			# 几乎没动（蓄势停顿）：只续命不加重叠顶点
			last["t"] = 0.0
			last["l"] = inner
			last["r"] = tip
			_rebuild()
			return
	points.append({"l": inner, "r": tip, "t": 0.0, "c": c})
	if points.size() > MAX_SAMPLES:
		points.pop_front()
	_rebuild()


## 挥剑结束：停止采样，让残留拖尾自然淡完再隐藏
func stop() -> void:
	active = false


func clear_now() -> void:
	active = false
	points.clear()
	_im.clear_surfaces()
	visible = false
	set_process(false)


func _process(dt: float) -> void:
	if points.is_empty():
		if not active:
			visible = false
			set_process(false)
		return
	for p in points:
		p["t"] = float(p["t"]) + dt
	while points.size() > 0 and float(points[0]["t"]) >= life:
		points.pop_front()
	if points.size() < 2:
		_im.clear_surfaces()
		if not active:
			visible = false
			set_process(false)
		return
	_rebuild()
	if not active and points.is_empty():
		visible = false
		set_process(false)


func _rebuild() -> void:
	_im.clear_surfaces()
	if points.size() < 2:
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p in points:
		var k: float = clampf(1.0 - float(p["t"]) / life, 0.0, 1.0)
		k = k * k
		var c: Color = p["c"]
		var l: Vector3 = p["l"]
		var r: Vector3 = p["r"]
		# 内缘（靠手）压暗压透明，外缘（剑尖）亮 —— 模拟真实剑光「刃亮身淡」
		_im.surface_set_color(Color(c.r * 0.45, c.g * 0.5, c.b * 0.6, k * 0.16))
		_im.surface_add_vertex(l)
		_im.surface_set_color(Color(c.r, c.g, c.b, k * 1.0))
		_im.surface_add_vertex(r)
	_im.surface_end()