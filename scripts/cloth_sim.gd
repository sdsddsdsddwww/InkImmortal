extends MeshInstance3D
class_name ClothRibbon
## ============================================================================
## 布料模拟（Verlet 粒子栅格 → ImmediateMesh 飘带）
##  - 顶行（COLS 个钉点）由主角每帧给出世界坐标（挂在 hips 骨骼上）
##  - 受力：重力 + 阵风（双频正弦）+ 人物速度惯性（拖尾）+ 出招/落地冲量
##  - 约束：行列结构距离约束 ×4 轮迭代 + 身体球碰撞 + 地面碰撞（贴地拖行）
##  - 固定步长 1/90s 累加，帧率波动不影响布料手感
## 着色：shaders/cloth_ribbon.gdshader（根→梢渐变、透光、梢部自发光）
## ============================================================================

const COLS := 2

var rows := 8
var seg_len := 0.108
var width := 0.105
var gravity := Vector3(0.0, -7.2, 0.0)
var damping := 0.985
var wind := 1.5
var breeze := Vector3(0.42, 0.16, 0.5)
var phase := 0.0
var ground_y := 0.045
var extra := Vector3.ZERO          # 冲量加速度（逐帧衰减）
var mat: ShaderMaterial = null

var _pts: PackedVector3Array = PackedVector3Array()
var _prev: PackedVector3Array = PackedVector3Array()
var _im: ImmediateMesh = null
var _acc := 0.0
var _ready_sim := false
var _rest_len_h: float = 0.0


func _init() -> void:
	# 顶点是世界坐标：脱离父节点变换（主角缩放/倾斜/换肤都不影响布料落点）
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.0
	_im = ImmediateMesh.new()
	mesh = _im
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/cloth_ribbon.gdshader")
	mat = sm
	material_override = sm


func style(c_root: Color, c_tip: Color, emit_e: float = 0.22, p_rows: int = 8, p_width: float = 0.105, p_seg: float = 0.108, p_phase: float = 0.0) -> void:
	rows = p_rows
	width = p_width
	seg_len = p_seg
	phase = p_phase
	if mat != null:
		mat.set_shader_parameter("col_root", c_root)
		mat.set_shader_parameter("col_tip", c_tip)
		mat.set_shader_parameter("emit_energy", emit_e)
	_ready_sim = false


func kick(acc: Vector3) -> void:
	extra += acc


## 立刻把布料摆成从 top_l/top_r 垂下的静止形态（换肤 / 传送后不闪现）
func reset_to(top_l: Vector3, top_r: Vector3, back: Vector3) -> void:
	_pts.resize(rows * COLS)
	_prev.resize(rows * COLS)
	for r in rows:
		var down: float = float(r) * seg_len
		var drag: float = float(r) * seg_len * 0.55
		var y: float = maxf(ground_y, top_l.y - down * 0.92)
		var p_l := Vector3(top_l.x, y, top_l.z) + back * drag
		var p_r := Vector3(top_r.x, y, top_r.z) + back * drag
		if r == 0:
			p_l = top_l
			p_r = top_r
		_pts[r * COLS + 0] = p_l
		_pts[r * COLS + 1] = p_r
		_prev[r * COLS + 0] = p_l
		_prev[r * COLS + 1] = p_r
	_ready_sim = true
	_rebuild_mesh()


## 每帧调用：top_l/top_r = 两个钉点世界坐标；body_c/body_r = 身体球碰撞；
## velocity = 主角世界速度（布料惯性拖尾）；t = 全局时间（风相位）
func simulate(dt: float, top_l: Vector3, top_r: Vector3, body_c: Vector3, body_r: float, velocity: Vector3, t: float) -> void:
	if not _ready_sim:
		reset_to(top_l, top_r, Vector3(0.0, 0.0, -1.0))
	extra *= exp(-7.5 * dt)
	var h := 1.0 / 90.0
	_acc = minf(_acc + dt, h * 4.0)
	while _acc >= h:
		_acc -= h
		_step(h, top_l, top_r, body_c, body_r, velocity, t)
	_rebuild_mesh()


func _step(h: float, top_l: Vector3, top_r: Vector3, body_c: Vector3, body_r: float, velocity: Vector3, t: float) -> void:
	# 阵风：双频，斜向吹拂 + 轻微上扬（让飘带末端翻卷）；breeze = 恒定微风，让静止时飘带也微微向后飘开
	var w := (Vector3(
		sin(t * 2.15 + phase) * 0.95 + sin(t * 5.3 + phase * 1.7) * 0.32,
		0.22 * sin(t * 3.1 + phase * 0.6) + 0.1,
		cos(t * 1.65 + phase) * 0.8 + sin(t * 4.1 + phase * 2.1) * 0.25
	) + breeze) * wind
	# 人物惯性：身体加速时布料滞后（反向拖尾）
	var drag := -velocity * 1.9
	var acc := gravity + w + drag + extra
	var i0 := 0
	for r in rows:
		for c in COLS:
			var i := i0 + r * COLS + c
			var p := _pts[i]
			var v := (p - _prev[i]) * damping
			_prev[i] = p
			_pts[i] = p + v + acc * h * h
	# 钉点
	_pts[0] = top_l
	_pts[1] = top_r
	# 结构约束
	var w_h: float = width
	for it in 4:
		# 行向（沿垂坠方向）
		for r in range(1, rows):
			for c in COLS:
				var a := r * COLS + c
				var b := (r - 1) * COLS + c
				var pa := _pts[a]
				var pb := _pts[b]
				var d := pa - pb
				var l := d.length()
				if l > 0.0001:
					var corr := d * ((l - seg_len) / l)
					if r == 1:
						_pts[a] = pa - corr * 0.85
					else:
						_pts[a] = pa - corr * 0.6
						_pts[b] = pb + corr * 0.4
		# 列向（横向保持幅宽，末端略收窄成尖角）
		for r in rows:
			var a := r * COLS + 0
			var b := r * COLS + 1
			var pa := _pts[a]
			var pb := _pts[b]
			var d := pa - pb
			var l := d.length()
			var want: float = w_h * (1.0 - 0.35 * float(r) / float(rows))
			if l > 0.0001:
				var corr := d * ((l - want) / l) * 0.5
				if r > 0:
					_pts[a] = pa - corr
					_pts[b] = pb + corr
		# 碰撞：身体球 + 地面
		for i in range(COLS, rows * COLS):
			var p := _pts[i]
			var dv := p - body_c
			dv.y = 0.0
			var dl := dv.length()
			var rr: float = body_r
			if dl < rr and dl > 0.0001:
				p += dv * ((rr - dl) / dl)
			if p.y < ground_y:
				p.y = ground_y
				# 触地摩擦：水平速度衰减 + 略微推开
				var pr := _prev[i]
				pr.x = lerpf(pr.x, p.x, 0.55)
				pr.z = lerpf(pr.z, p.z, 0.55)
				_prev[i] = pr
			_pts[i] = p


func _rebuild_mesh() -> void:
	if _im == null:
		return
	_im.clear_surfaces()
	if _pts.size() < COLS * rows:
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(0, rows - 1):
		for c in range(0, COLS - 1):
			var p00 := _pts[r * COLS + c]
			var p01 := _pts[r * COLS + c + 1]
			var p10 := _pts[(r + 1) * COLS + c]
			var p11 := _pts[(r + 1) * COLS + c + 1]
			var n := (p10 - p00).cross(p01 - p00).normalized()
			var v0: float = float(r) / float(rows - 1)
			var v1: float = float(r + 1) / float(rows - 1)
			var u0: float = float(c) / float(COLS - 1)
			var u1: float = float(c + 1) / float(COLS - 1)
			_vert(p00, n, Vector2(u0, v0))
			_vert(p10, n, Vector2(u0, v1))
			_vert(p01, n, Vector2(u1, v0))
			_vert(p01, n, Vector2(u1, v0))
			_vert(p10, n, Vector2(u0, v1))
			_vert(p11, n, Vector2(u1, v1))
	_im.surface_end()


func _vert(p: Vector3, n: Vector3, uv: Vector2) -> void:
	_im.surface_set_normal(n)
	_im.surface_set_uv(uv)
	_im.surface_add_vertex(p)
