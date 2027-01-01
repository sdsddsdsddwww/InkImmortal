extends Node3D
## P9 赛博武侠 + 西方暗黑哥特 多房间程序化地牢：
## 网格树+环路生成 10–14 房间与走廊；SurfaceTool 合并网格 + PBR 三平面材质（高性能低 draw call）；
## 墙段按「外侧是否连通其他矩形」自动开走廊门洞；矩形并集滑墙碰撞；迷雾小地图；宝箱/圣坛/可破坏物/传送门。

const P9D = preload("res://scripts/p9_data.gd")
const TEX_DIR := "res://assets/textures/p9/"
const CELL := 26.0
const CORR_W := 3.9

var main: Node = null
var floor_num := 1
var biome_id := "yizhuang"
var theme: Dictionary = {}
var rng := RandomNumberGenerator.new()

var rooms: Array = []
var corridors: Array = []
var walk_rects: Array = []
var cell_map := {}
var edges: Array = []  # Vector2i pairs (a -> b)

var start_pos := Vector3.ZERO
var exit_portal_pos := Vector3.ZERO
var exit_portal_active := false
var exit_portal_node: Node3D = null
var portal_swirl: MeshInstance3D = null

var drops: Array = []       # {item, node, pos, t, beam_mat}
var chests: Array = []      # {pos, node, room_id, opened}
var shrines: Array = []     # {pos, node, room_id, used, crystal}
var breakables: Array = []  # {pos, node, hp, broken, r, col}
var _floaters: Array = []   # 悬浮晶石等动画节点 {node, base_y, ph}

var _mats := {}
var _light_budget := 0
static var _KK_INFO: Dictionary = {}   # 跨楼层缓存 {key: {"mesh": ArrayMesh, "mat": Material}}
var _kk_mats_local: Dictionary = {}     # 本楼层染色材质缓存
var _torch_flames: Array = []           # {pos: Vector3, col: Color}
var _torch_lights: Array = []           # 动态跟随玩家的暖光 OmniLight 池
var _flame_mm: MultiMesh = null
var _tl_timer := 0.0


func _tex_mat(tex_key: String, tint: Color, scale_uv: float = 0.25, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var a := TEX_DIR + tex_key + "_albedo.jpg"
	var n := TEX_DIR + tex_key + "_normal.jpg"
	var r := TEX_DIR + tex_key + "_rough.jpg"
	if ResourceLoader.exists(a):
		m.albedo_texture = load(a)
	if ResourceLoader.exists(n):
		m.normal_enabled = true
		m.normal_texture = load(n)
	if ResourceLoader.exists(r):
		m.roughness_texture = load(r)
	m.albedo_color = tint
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(scale_uv, scale_uv, scale_uv)
	return m


func _plain_mat(col: Color, rough: float = 0.65, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _neon_mat(col: Color, energy: float = 2.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.roughness = 0.25
	return m


func _glow_disc_mat(col: Color, alpha: float = 0.35) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = load("res://assets/fx_textures/soft_circle.png") if ResourceLoader.exists("res://assets/fx_textures/soft_circle.png") else load("res://assets/textures/soft_circle.png")
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func build_dungeon(m: Node, fnum: int, b_id: String) -> void:
	main = m
	floor_num = maxi(1, fnum)
	biome_id = b_id if P9D.BIOMES.has(b_id) else P9D.BIOME_ORDER[(floor_num - 1) % 4]
	theme = P9D.BIOMES[biome_id]
	rng.seed = int(Time.get_ticks_usec() % 1000000000) + floor_num * 7919
	rooms.clear()
	corridors.clear()
	walk_rects.clear()
	cell_map.clear()
	edges.clear()
	_generate_layout()
	_build_geometry()
	_apply_atmosphere()
	_populate_rooms()
	print("P9 DUNGEON BUILT floor=%d biome=%s rooms=%d corridors=%d" % [floor_num, biome_id, rooms.size(), corridors.size()])


# ===========================================================================
# 布局算法
# ===========================================================================
func _cell_key(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


func _adj_cells(c: Vector2i) -> Array:
	return [c + Vector2i(1, 0), c + Vector2i(-1, 0), c + Vector2i(0, 1), c + Vector2i(0, -1)]


func _generate_layout() -> void:
	var target_n := clampi(10 + int(floor_num / 2), 10, 14)
	var origin := Vector2i(0, 0)
	cell_map[_cell_key(origin)] = {"cell": origin}
	var frontier: Array = _adj_cells(origin)
	var guard := 0
	while cell_map.size() < target_n and guard < 800:
		guard += 1
		var fc: Vector2i = frontier[rng.randi_range(0, frontier.size() - 1)]
		if cell_map.has(_cell_key(fc)):
			continue
		var neighbors: Array = []
		for ac in _adj_cells(fc):
			if cell_map.has(_cell_key(ac)):
				neighbors.append(ac)
		if neighbors.is_empty():
			continue
		var parent: Vector2i = neighbors[rng.randi_range(0, neighbors.size() - 1)]
		cell_map[_cell_key(fc)] = {"cell": fc}
		edges.append([parent, fc])
		# 环路：25% 概率再连一条邻接边，探索路线不死板
		if neighbors.size() > 1 and rng.randf() < 0.28:
			var extra: Vector2i = neighbors[rng.randi_range(0, neighbors.size() - 1)]
			if extra != parent:
				edges.append([extra, fc])
		for ac2 in _adj_cells(fc):
			if not cell_map.has(_cell_key(ac2)) and not frontier.has(ac2):
				frontier.append(ac2)

	# BFS 距离求最远房间作 Boss 房
	var dist := {_cell_key(origin): 0}
	var queue: Array = [origin]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		var cd: int = int(dist[_cell_key(cur)])
		for e in edges:
			var a: Vector2i = e[0]
			var b: Vector2i = e[1]
			var nxt := Vector2i(-99, -99)
			if a == cur:
				nxt = b
			elif b == cur:
				nxt = a
			if nxt.x > -50 and not dist.has(_cell_key(nxt)):
				dist[_cell_key(nxt)] = cd + 1
				queue.append(nxt)
	var boss_cell := origin
	var best_d := -1
	for k in dist.keys():
		if int(dist[k]) > best_d:
			best_d = int(dist[k])
			boss_cell = cell_map[k]["cell"]

	var non_boss: Array = []
	for ck in cell_map.keys():
		var c: Vector2i = cell_map[ck]["cell"]
		var rt := "pack"
		if c == origin:
			rt = "start"
		elif c == boss_cell:
			rt = "boss"
		else:
			non_boss.append(ck)
		var w := rng.randf_range(12.5, 16.5)
		var h := rng.randf_range(12.0, 16.5)
		if rt == "boss":
			w = 22.0
			h = 21.0
		elif rt == "start":
			w = 14.0
			h = 14.0
		elif rt == "treasure":
			w = 12.5
			h = 12.5
		var wc: Vector3 = Vector3(float(c.x) * CELL, 0.0, float(c.y) * CELL)
		# 网格对齐的房间尺寸微调为偶数以对齐走廊墙段
		w = snappedf(w, 0.5)
		h = snappedf(h, 0.5)
		var rect := Rect2(wc.x - w * 0.5, wc.z - h * 0.5, w, h)
		rooms.append({
			"id": rooms.size(), "cell": c, "center": wc, "rect": rect, "type": rt,
			"explored": rt == "start", "spawned": rt == "start", "cleared": rt == "start",
			"enemy_list": [], "boss_ref": null, "boss_dead": false, "chest_opened": false, "shrine_used": false,
		})
		walk_rects.append({"rect": rect, "kind": "room"})
		cell_map[ck]["room_id"] = rooms.size() - 1
		if rt == "start":
			start_pos = wc

	# 非 Boss 房分配功能房：宝箱房 / 圣坛房 / 精英房
	var remaining: Array = []
	for r in rooms:
		if str(r["type"]) != "pack":
			continue
		remaining.append(r)
	var bag_types: Array = ["treasure", "treasure", "shrine", "shrine", "elite"]
	for t in bag_types:
		if remaining.is_empty():
			break
		# 宝箱房与圣坛房尽量放较偏远房间
		var pick_i := rng.randi_range(0, remaining.size() - 1)
		remaining[pick_i]["type"] = t
		remaining.remove_at(pick_i)

	# 走廊（直角直廊连接正交相邻房间）
	for e in edges:
		var a: Vector2i = e[0]
		var b: Vector2i = e[1]
		var ac: Vector3 = Vector3(float(a.x) * CELL, 0.0, float(a.y) * CELL)
		var bc: Vector3 = Vector3(float(b.x) * CELL, 0.0, float(b.y) * CELL)
		var cr := Rect2()
		if absi(a.x - b.x) == 1:
			# 左右相连：z 相同
			var left_c: float = minf(ac.x, bc.x)
			var right_c: float = maxf(ac.x, bc.x)
			# 房宽约 13m，走廊从 x=left_c 到 right_c（两端深入房间内部保证连通）
			cr = Rect2(left_c, ac.z - CORR_W * 0.5, right_c - left_c, CORR_W)
		else:
			var top_c: float = minf(ac.z, bc.z)
			var bot_c: float = maxf(ac.z, bc.z)
			cr = Rect2(ac.x - CORR_W * 0.5, top_c, CORR_W, bot_c - top_c)
		corridors.append({"rect": cr, "explored": false})
		walk_rects.append({"rect": cr, "kind": "corridor"})


# ===========================================================================
# 碰撞与可行走区域（矩形并集 + 轴向滑墙）
# ===========================================================================
func _in_rect_margin(p: Vector3, rc: Rect2, margin: float) -> bool:
	return p.x >= rc.position.x + margin and p.x <= rc.position.x + rc.size.x - margin and p.z >= rc.position.y + margin and p.z <= rc.position.y + rc.size.y - margin


func is_walkable(p: Vector3, margin: float = 0.4) -> bool:
	for w in walk_rects:
		if _in_rect_margin(p, w["rect"], margin):
			return true
	return false


func is_walkable_except(p: Vector3, margin: float, skip_rect: Rect2) -> bool:
	for w in walk_rects:
		var rc: Rect2 = w["rect"]
		if rc == skip_rect:
			continue
		if _in_rect_margin(p, rc, margin):
			return true
	return false


func resolve_move(from_pos: Vector3, to_pos: Vector3, margin: float = 0.42) -> Vector3:
	if is_walkable(to_pos, margin):
		return Vector3(to_pos.x, 0.0, to_pos.z)
	var try_x := Vector3(to_pos.x, 0.0, from_pos.z)
	if is_walkable(try_x, margin):
		return try_x
	var try_z := Vector3(from_pos.x, 0.0, to_pos.z)
	if is_walkable(try_z, margin):
		return try_z
	if is_walkable(from_pos, margin):
		return Vector3(from_pos.x, 0.0, from_pos.z)
	return nearest_walkable(to_pos, margin)


func nearest_walkable(p: Vector3, margin: float = 0.4) -> Vector3:
	var best := start_pos
	var best_d := 1e12
	for w in walk_rects:
		var rc: Rect2 = w["rect"]
		var cx := clampf(p.x, rc.position.x + margin, rc.position.x + rc.size.x - margin)
		var cz := clampf(p.z, rc.position.y + margin, rc.position.y + rc.size.y - margin)
		var d := Vector2(p.x - cx, p.z - cz).length_squared()
		if d < best_d:
			best_d = d
			best = Vector3(cx, 0.0, cz)
	return best


func room_at(pos: Vector3, grow_m: float = 0.0) -> Dictionary:
	for r in rooms:
		var rc: Rect2 = r["rect"]
		if rc.grow(grow_m).has_point(Vector2(pos.x, pos.z)):
			return r
	return {}


func is_pos_explored(pos: Vector3) -> bool:
	for r in rooms:
		if bool(r["explored"]) and (r["rect"] as Rect2).has_point(Vector2(pos.x, pos.z)):
			return true
	return false


# ===========================================================================
# 几何构建（合并网格 + PBR 三平面材质 + 自动门洞 + 赛博武侠与哥特装饰）
# ===========================================================================
func _st_add_box(st: SurfaceTool, c: Vector3, s: Vector3) -> void:
	var hx := s.x * 0.5
	var hy := s.y * 0.5
	var hz := s.z * 0.5
	# 6 个面：法线 + 四角
	var faces := [
		[Vector3(0, 0, 1), Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz)],
		[Vector3(0, 0, -1), Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz)],
		[Vector3(1, 0, 0), Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz)],
		[Vector3(-1, 0, 0), Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz)],
		[Vector3(0, 1, 0), Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz)],
		[Vector3(0, -1, 0), Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz)],
	]
	var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for f in faces:
		var nrm: Vector3 = f[0]
		var p0: Vector3 = c + f[1]
		var p1: Vector3 = c + f[2]
		var p2: Vector3 = c + f[3]
		var p3: Vector3 = c + f[4]
		for idx in [0, 1, 2, 0, 2, 3]:
			var pt: Vector3 = [p0, p1, p2, p3][idx]
			st.set_normal(nrm)
			st.set_uv(uvs[idx])
			st.add_vertex(pt)


func _st_add_quad_top(st: SurfaceTool, x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(0, 0)); st.add_vertex(Vector3(x0, y, z0))
	st.set_uv(Vector2(1, 0)); st.add_vertex(Vector3(x1, y, z0))
	st.set_uv(Vector2(1, 1)); st.add_vertex(Vector3(x1, y, z1))
	st.set_uv(Vector2(0, 0)); st.add_vertex(Vector3(x0, y, z0))
	st.set_uv(Vector2(1, 1)); st.add_vertex(Vector3(x1, y, z1))
	st.set_uv(Vector2(0, 1)); st.add_vertex(Vector3(x0, y, z1))


func _commit(st: SurfaceTool, mat: Material, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


# ===========================================================================
# KayKit Dungeon Remastered 视觉层：精确矩形并集地板 + 精确碰撞边界 4m 模块石墙 + MultiMesh 批渲染
# 保留全部 walk_rects / corridors / resolve_move 碰撞接口不变，视觉与碰撞逐厘米对齐
# ===========================================================================
const KK_DIR := "res://assets/models/kk_dungeon/"

func _kk_collect_meshes(n: Node, xf: Transform3D, st: SurfaceTool, mats_out: Array) -> void:
	var cur: Transform3D = xf
	if n is Node3D:
		cur = xf * (n as Node3D).transform
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				st.append_from(mi.mesh, s, cur)
			if mats_out.is_empty() and mi.mesh.get_surface_count() > 0:
				mats_out.append(mi.mesh.surface_get_material(0))
	for ch in n.get_children():
		_kk_collect_meshes(ch, cur, st, mats_out)


func _kk_info(key: String) -> Dictionary:
	if _KK_INFO.has(key):
		return _KK_INFO[key]
	var path := KK_DIR + key + ".glb"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mats_out: Array = []
	if ResourceLoader.exists(path):
		var ps: PackedScene = load(path)
		if ps != null:
			var tmp: Node = ps.instantiate()
			_kk_collect_meshes(tmp, Transform3D.IDENTITY, st, mats_out)
			tmp.free()
	var arr: ArrayMesh = st.commit()
	if arr.get_surface_count() == 0:
		# 兜底：若某模块加载失败则用方块占位（正常不会发生）
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st_add_box(st, Vector3(0, 1, 0), Vector3(2, 2, 2))
		arr = st.commit()
	var base_mat: Material = mats_out[0] if not mats_out.is_empty() else null
	_KK_INFO[key] = {"mesh": arr, "mat": base_mat}
	return _KK_INFO[key]


func _kk_mat(key: String, tint: Color) -> Material:
	var ck := "%s_%s" % [key, tint.to_html()]
	if _kk_mats_local.has(ck):
		return _kk_mats_local[ck]
	var info := _kk_info(key)
	var m: StandardMaterial3D
	var bm = info.get("mat")
	if bm is StandardMaterial3D:
		m = (bm as StandardMaterial3D).duplicate() as StandardMaterial3D
	else:
		m = StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = 0.88
	m.metallic = 0.04
	_kk_mats_local[ck] = m
	return m


func _kk_mm(key: String, xforms: Array, tint: Color, shadows: bool = true) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _kk_info(key)["mesh"]
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _kk_mat(key, tint)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _kk_node(key: String, parent: Node3D, local_pos: Vector3, yaw: float, scl: Vector3, tint: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _kk_info(key)["mesh"]
	mi.material_override = _kk_mat(key, tint)
	mi.position = local_pos
	mi.rotation = Vector3(0, yaw, 0)
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _pt_in_walk(x: float, z: float) -> bool:
	var v := Vector2(x, z)
	for w in walk_rects:
		if (w["rect"] as Rect2).has_point(v):
			return true
	return false


func _exact_floor_rects() -> Array:
	var xs: Array = []
	var zs: Array = []
	for w in walk_rects:
		var rc: Rect2 = w["rect"]
		xs.append(rc.position.x)
		xs.append(rc.end.x)
		zs.append(rc.position.y)
		zs.append(rc.end.y)
	xs.sort()
	zs.sort()
	var ux: Array = []
	var uz: Array = []
	for v in xs:
		if ux.is_empty() or absf(float(v) - float(ux[-1])) > 0.001:
			ux.append(v)
	for v in zs:
		if uz.is_empty() or absf(float(v) - float(uz[-1])) > 0.001:
			uz.append(v)
	var nx := ux.size() - 1
	var nz := uz.size() - 1
	if nx <= 0 or nz <= 0:
		return []
	var cell_ok: Array = []
	for j in range(nz):
		var row: Array = []
		var zc := (float(uz[j]) + float(uz[j + 1])) * 0.5
		for i in range(nx):
			var xc := (float(ux[i]) + float(ux[i + 1])) * 0.5
			row.append(_pt_in_walk(xc, zc))
		cell_ok.append(row)
	var used: Array = []
	for j in range(nz):
		var urow: Array = []
		for i in range(nx):
			urow.append(false)
		used.append(urow)
	var rects: Array = []
	for j in range(nz):
		for i in range(nx):
			if not bool(cell_ok[j][i]) or bool(used[j][i]):
				continue
			# 先向右扩展到最长连续未占用可走格
			var e := i
			while e + 1 < nx and bool(cell_ok[j][e + 1]) and not bool(used[j][e + 1]):
				e += 1
			# 再向下扩展整行均可用的最大高度
			var d := j
			var can_expand := true
			while can_expand and d + 1 < nz:
				for k in range(i, e + 1):
					if not bool(cell_ok[d + 1][k]) or bool(used[d + 1][k]):
						can_expand = false
						break
				if can_expand:
					d += 1
			for jj in range(j, d + 1):
				for ii in range(i, e + 1):
					used[jj][ii] = true
			rects.append(Rect2(float(ux[i]), float(uz[j]), float(ux[e + 1]) - float(ux[i]), float(uz[d + 1]) - float(uz[j])))
	return rects


func _floor_tint_col() -> Color:
	var ft: Color = theme.get("floor_tint", Color(0.6, 0.62, 0.7))
	return ft.lerp(Color(0.36, 0.38, 0.46), 0.55) * 0.58


func _wall_tint_col() -> Color:
	var wt: Color = theme.get("wall_tint", Color(0.5, 0.55, 0.68))
	return wt.lerp(Color(0.32, 0.34, 0.42), 0.50) * 0.66


func _build_floor_tiles() -> void:
	var arr: Array = []
	var rng_t := RandomNumberGenerator.new()
	rng_t.seed = 918273
	for r in _exact_floor_rects():
		var rc: Rect2 = r
		var nx := maxi(1, int(round(rc.size.x / 4.0)))
		var nz := maxi(1, int(round(rc.size.y / 4.0)))
		var tw := rc.size.x / float(nx)
		var td := rc.size.y / float(nz)
		var sx := tw / 4.0
		var sz := td / 4.0
		for j in range(nz):
			for i in range(nx):
				var cx := rc.position.x + (float(i) + 0.5) * tw
				var cz := rc.position.y + (float(j) + 0.5) * td
				var rot_b := Basis(Vector3.UP, float(rng_t.randi() % 4) * (PI * 0.5))
				var b_scaled := Basis(rot_b.x * sx, rot_b.y, rot_b.z * sz)
				arr.append(Transform3D(b_scaled, Vector3(cx, -0.05, cz)))
	_kk_mm("floor_tile_large", arr, _floor_tint_col(), false)


func _wall_variant_for(seed_v: int) -> String:
	var m := posmod(seed_v, 100)
	if m < 42:
		return "wall"
	elif m < 64:
		return "wall_arched"
	elif m < 79:
		return "wall_cracked"
	elif m < 91:
		return "wall_pillar"
	elif m < 96:
		return "wall_window_open"
	return "wall"


func _banner_for_biome() -> String:
	match biome_id:
		"yizhuang":
			return "banner_blue" if rng.randf() < 0.5 else "banner_thin_blue"
		"forgepit":
			return "banner_patternA_brown" if rng.randf() < 0.5 else "banner_red"
		"soulferry":
			return "banner_green" if rng.randf() < 0.5 else "banner_shield_green"
		_:
			return "banner_red" if rng.randf() < 0.5 else "banner_shield_red"


func _emit_wall_side(is_x: bool, fixed: float, a0: float, b0: float, out_v: Vector3, rc: Rect2, batches: Dictionary, decor_batches: Dictionary, vrng: RandomNumberGenerator) -> void:
	var in_v := -out_v
	var yaw := atan2(in_v.x, in_v.z)
	var rot_b := Basis(Vector3.UP, yaw)
	var steps := maxi(1, int(round((b0 - a0) / 0.5)))
	var flags: Array = []
	for s in range(steps):
		var t := a0 + (float(s) + 0.5) * 0.5
		var p := Vector3(t, 0.0, fixed) if is_x else Vector3(fixed, 0.0, t)
		flags.append(not is_walkable_except(p + out_v * 1.15, 0.12, rc))
	var s_idx := 0
	while s_idx < steps:
		if not bool(flags[s_idx]):
			s_idx += 1
			continue
		var e_idx := s_idx
		while e_idx + 1 < steps and bool(flags[e_idx + 1]):
			e_idx += 1
		var run_a := a0 + float(s_idx) * 0.5
		var run_b := a0 + float(e_idx + 1) * 0.5
		var run_l := run_b - run_a
		var n_pieces := maxi(1, int(round(run_l / 3.6)))
		var pl := run_l / float(n_pieces)
		for k in range(n_pieces):
			var tc := run_a + (float(k) + 0.5) * pl
			var base_p := Vector3(tc, 0.0, fixed) if is_x else Vector3(fixed, 0.0, tc)
			var wpos := base_p + out_v * 0.5
			var sc := Vector3(pl / 4.0, 1.0, 1.0)
			var wb := Basis(rot_b.x * sc.x, rot_b.y * sc.y, rot_b.z * sc.z)
			var wkey := _wall_variant_for(int(tc * 7.0 + fixed * 3.0) + int(run_a * 5.0))
			if wkey == "wall_doorway_sides" and pl < 3.2:
				wkey = "wall"
			batches[wkey].append(Transform3D(wb, wpos))
			var h := vrng.randi() % 12
			var face_p := base_p
			if h < 5 and pl >= 1.8:
				var tp := face_p + Vector3(0.0, 2.45, 0.0)
				decor_batches["torch_mounted"].append(Transform3D(rot_b, tp))
				var fpos := tp + in_v * 0.44 + Vector3(0.0, 0.54, 0.0)
				_torch_flames.append({"pos": fpos, "col": Color(1.0, 0.64, 0.30)})
			elif h < 8 and pl >= 2.3:
				var bk := _banner_for_biome()
				if not decor_batches.has(bk):
					decor_batches[bk] = []
				decor_batches[bk].append(Transform3D(rot_b, wpos))
			elif h == 8 and pl >= 2.4:
				var pb := rot_b * Basis(Vector3(0.62, 0, 0), Vector3(0, 1, 0), Vector3(0.60, 0, 0))
				decor_batches["pillar"].append(Transform3D(pb, wpos + in_v * 0.02))
		s_idx = e_idx + 1


func _build_walls(batches: Dictionary, decor_batches: Dictionary, vrng: RandomNumberGenerator) -> void:
	for r in rooms:
		var rc: Rect2 = r["rect"]
		var x0 := rc.position.x
		var x1 := rc.end.x
		var z0 := rc.position.y
		var z1 := rc.end.y
		_emit_wall_side(true, z0, x0, x1, Vector3(0, 0, -1), rc, batches, decor_batches, vrng)
		_emit_wall_side(true, z1, x0, x1, Vector3(0, 0, 1), rc, batches, decor_batches, vrng)
		_emit_wall_side(false, x0, z0, z1, Vector3(-1, 0, 0), rc, batches, decor_batches, vrng)
		_emit_wall_side(false, x1, z0, z1, Vector3(1, 0, 0), rc, batches, decor_batches, vrng)
	for c in corridors:
		var rc2: Rect2 = c["rect"]
		var cx0 := rc2.position.x
		var cx1 := rc2.end.x
		var cz0 := rc2.position.y
		var cz1 := rc2.end.y
		_emit_wall_side(true, cz0, cx0, cx1, Vector3(0, 0, -1), rc2, batches, decor_batches, vrng)
		_emit_wall_side(true, cz1, cx0, cx1, Vector3(0, 0, 1), rc2, batches, decor_batches, vrng)
		_emit_wall_side(false, cx0, cz0, cz1, Vector3(-1, 0, 0), rc2, batches, decor_batches, vrng)
		_emit_wall_side(false, cx1, cz0, cz1, Vector3(1, 0, 0), rc2, batches, decor_batches, vrng)


func _build_room_clutter(vrng: RandomNumberGenerator, batches: Dictionary) -> void:
	# 墙根道具与立柱：全部靠墙内侧 1.2~1.6m，远离走廊口，不堵中线与宝箱/圣坛
	for pk in ["barrel_small_stack", "barrel_small", "keg", "keg_decorated", "crates_stacked", "wall_shelves"]:
		if not batches.has(pk):
			batches[pk] = []
	for r in rooms:
		var rc: Rect2 = r["rect"]
		var c: Vector3 = r["center"]
		# 四角壁柱嵌入墙角
		for corner in [Vector3(rc.position.x + 0.58, 0, rc.position.y + 0.58), Vector3(rc.end.x - 0.58, 0, rc.position.y + 0.58), Vector3(rc.position.x + 0.58, 0, rc.end.y - 0.58), Vector3(rc.end.x - 0.58, 0, rc.end.y - 0.58)]:
			batches["pillar"].append(Transform3D(Basis.IDENTITY, corner))
		if str(r["type"]) == "boss":
			continue
		var props := ["barrel_small_stack", "barrel_small", "keg", "keg_decorated", "crates_stacked"]
		var n_p := vrng.randi_range(5, 9)
		for i in range(n_p):
			var side_idx := vrng.randi() % 4
			var t := vrng.randf_range(0.18, 0.82)
			var pos: Vector3
			var yaw := 0.0
			if side_idx == 0:
				pos = Vector3(lerpf(rc.position.x, rc.end.x, t), 0, rc.position.y + 1.45)
				yaw = 0.0
			elif side_idx == 1:
				pos = Vector3(lerpf(rc.position.x, rc.end.x, t), 0, rc.end.y - 1.45)
				yaw = PI
			elif side_idx == 2:
				pos = Vector3(rc.position.x + 1.45, 0, lerpf(rc.position.y, rc.end.y, t))
				yaw = PI * 0.5
			else:
				pos = Vector3(rc.end.x - 1.45, 0, lerpf(rc.position.y, rc.end.y, t))
				yaw = -PI * 0.5
			if Vector2(pos.x - c.x, pos.z - c.z).length() < 3.6:
				continue
			if not is_walkable(pos, 1.2):
				continue
			var key: String = props[vrng.randi() % props.size()]
			var sc := 0.66
			batches[key].append(Transform3D(Basis(Vector3.UP, yaw + vrng.randf_range(-0.3, 0.3)) * Basis(Vector3(sc, 0, 0), Vector3(0, sc, 0), Vector3(0, 0, sc)), Vector3(pos.x, 0.0, pos.z)))
		# 书架墙（非 Boss 非起始房 35% 概率布置一组）
		if str(r["type"]) != "start" and vrng.randf() < 0.45:
			var sp := Vector3(lerpf(rc.position.x, rc.end.x, 0.5), 0, rc.position.y + 0.52)
			batches["wall_shelves"].append(Transform3D(Basis.IDENTITY, sp + Vector3(0, 0, 0)))


func _build_geometry() -> void:
	_mats["gold"] = _plain_mat(Color("b98e46"), 0.38, 0.78)
	_mats["dark_metal"] = _plain_mat(Color("1c1f2a"), 0.5, 0.6)
	_mats["wall"] = _plain_mat(_wall_tint_col(), 0.9)
	_mats["neon"] = _neon_mat(theme["neon"], 2.2)
	_mats["neon2"] = _neon_mat(theme["neon2"], 2.0)

	# 深渊底板
	var void_q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(640, 640)
	void_q.mesh = pm
	void_q.position = Vector3(start_pos.x, -1.5, start_pos.z)
	void_q.material_override = _plain_mat(Color(0.016, 0.018, 0.028), 1.0, 0.0)
	void_q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(void_q)

	var vrng := RandomNumberGenerator.new()
	vrng.seed = int(floor_num) * 104729 + biome_id.hash()
	_build_floor_tiles()

	var wall_batches := {"wall": [], "wall_arched": [], "wall_cracked": [], "wall_pillar": [], "wall_window_open": [], "wall_doorway_sides": []}
	var decor_batches := {"torch_mounted": [], "pillar": []}
	_build_walls(wall_batches, decor_batches, vrng)
	_build_room_clutter(vrng, decor_batches)

	var wt := _wall_tint_col()
	for wk in wall_batches.keys():
		_kk_mm(str(wk), wall_batches[wk], wt, true)
	for dk in decor_batches.keys():
		var tcol := Color(0.88, 0.88, 0.92)
		var dks := str(dk)
		if dks.begins_with("banner"):
			tcol = Color(0.56, 0.46, 0.48)
		elif dks == "torch_mounted":
			tcol = Color(0.85, 0.82, 0.80)
		elif dks == "pillar":
			tcol = Color(0.62, 0.63, 0.70)
		else:
			tcol = Color(0.56, 0.52, 0.50)
		_kk_mm(dks, decor_batches[dk], tcol, true)

	# 所有火把火苗发光芯合并为 1 个 MultiMesh（无光照纯发光，GL Compatibility 极省）
	if not _torch_flames.is_empty():
		var fmm := MultiMesh.new()
		fmm.transform_format = MultiMesh.TRANSFORM_3D
		var sm := SphereMesh.new()
		sm.radius = 0.13
		sm.height = 0.36
		sm.radial_segments = 10
		sm.rings = 6
		fmm.mesh = sm
		fmm.instance_count = _torch_flames.size()
		for i in range(_torch_flames.size()):
			var fp: Vector3 = _torch_flames[i]["pos"]
			fmm.set_instance_transform(i, Transform3D(Basis.IDENTITY, fp))
		var fmat := StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.albedo_color = Color(1.0, 0.80, 0.36)
		fmat.emission_enabled = true
		fmat.emission = Color(1.0, 0.52, 0.14)
		fmat.emission_energy_multiplier = 3.0
		_flame_mm = fmm
		var fmi := MultiMeshInstance3D.new()
		fmi.multimesh = fmm
		fmi.material_override = fmat
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fmi)

	# 22 盏暖火把光池（跟随玩家附近最近的 22 个火把动态分配，暖冷对比有地牢层次）
	_torch_lights.clear()
	for i in range(22):
		var om := OmniLight3D.new()
		om.omni_range = 13.5
		om.light_color = Color(1.0, 0.62, 0.28)
		om.light_energy = 1.55
		om.shadow_enabled = false
		om.visible = false
		add_child(om)
		_torch_lights.append(om)


func _apply_atmosphere() -> void:
	if main == null:
		return
	var env: Environment = main.env
	if env != null:
		env.background_color = theme["fog"]
		env.fog_light_color = theme["fog"]
		env.fog_density = 0.017
		env.ambient_light_color = (theme["amb"] as Color).lerp(Color(0.36, 0.37, 0.48), 0.42)
		env.ambient_light_energy = 0.24
		env.tonemap_exposure = 0.96
		env.glow_intensity = 0.52
		env.glow_bloom = 0.04
		env.glow_hdr_threshold = 0.95
	if main.sun != null:
		main.sun.light_color = (theme["sun"] as Color).lerp(Color(0.86, 0.78, 0.66), 0.42)
		main.sun.light_energy = 0.74
		main.sun.rotation_degrees = Vector3(-54.0, 36.0, 0.0)
	if main.fill_light != null:
		main.fill_light.light_color = theme["neon"]
		main.fill_light.light_energy = 0.08


# ===========================================================================
# 房间装饰与互动对象
# ===========================================================================
func _add_glow_disc(pos: Vector3, radius: float, col: Color, alpha: float = 0.28) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = q
	mi.position = Vector3(pos.x, 0.04, pos.z)
	mi.material_override = _glow_disc_mat(col, alpha)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _box_node(parent: Node3D, pos: Vector3, s: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl_node(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, sides: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = sides
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _make_neon_pillar(pos: Vector3, col: Color, height: float = 3.4) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	_box_node(root, Vector3(0, 0.18, 0), Vector3(0.95, 0.36, 0.95), _mats["dark_metal"])
	_box_node(root, Vector3(0, height * 0.5, 0), Vector3(0.52, height, 0.52), _mats["trim"])
	_box_node(root, Vector3(0, height * 0.5, 0.27), Vector3(0.09, height * 0.78, 0.02), _neon_mat(col, 2.8))
	_box_node(root, Vector3(0, height * 0.5, -0.27), Vector3(0.09, height * 0.78, 0.02), _neon_mat(col, 2.8))
	_box_node(root, Vector3(0, height + 0.08, 0), Vector3(1.15, 0.16, 1.15), _mats["gold"])
	_box_node(root, Vector3(0, height + 0.28, 0), Vector3(0.72, 0.28, 0.72), _neon_mat(col, 2.2))
	_add_glow_disc(pos, 3.2, col, 0.30)
	_light_budget += 1
	if _light_budget <= 14:
		var om := OmniLight3D.new()
		om.position = Vector3(0, height - 0.2, 0)
		om.omni_range = 11.5
		om.light_color = col
		om.light_energy = 1.45
		root.add_child(om)


func _populate_rooms() -> void:
	for r in rooms:
		var rc: Rect2 = r["rect"]
		var c: Vector3 = r["center"]
		var rt: String = str(r["type"])
		_ground_sigil(c, minf(rc.size.x, rc.size.y) * 0.17, rt == "boss")

		# 可破坏木桶/木箱/酒桶（靠墙摆放）
		var n_crates := 3 if rt != "boss" else 0
		for k in n_crates:
			var ang := (float(k) / float(n_crates)) * TAU + float(r["id"]) * 0.7
			var bp := c + Vector3(cos(ang) * (rc.size.x * 0.37), 0, sin(ang) * (rc.size.y * 0.37))
			if is_walkable(bp, 0.6):
				_make_breakable(bp, theme["neon2"])

		if rt == "treasure":
			_make_chest(c, r)
			# 宝箱周围金币堆与宝箱装饰
			for off in [Vector3(-1.3, 0, -0.5), Vector3(1.25, 0, -0.3), Vector3(0.6, 0, -1.15), Vector3(-0.9, 0, 1.1)]:
				_kk_node("coin_stack_large", self, (c + off) + Vector3(0, 0, 0), rng.randf() * 6.0, Vector3.ONE * 0.55, Color(1.05, 0.98, 0.85))
		elif rt == "shrine":
			_make_shrine(c, r)
		elif rt == "boss":
			# Boss 房四角火盆（石柱托 + 暖红火盆光）
			for cc in [Vector2(rc.position.x + 3.0, rc.position.y + 3.0), Vector2(rc.end.x - 3.0, rc.position.y + 3.0), Vector2(rc.position.x + 3.0, rc.end.y - 3.0), Vector2(rc.end.x - 3.0, rc.end.y - 3.0)]:
				_make_brazier(Vector3(cc.x, 0, cc.y))


func _ground_sigil(center: Vector3, radius: float, is_boss: bool) -> void:
	var kinds := ["magic_sword_array", "magic_bagua_cyan", "magic_hexagram", "magic_taiji_ink"]
	var tex_name: String = "magic_bagua_crimson" if is_boss else kinds[int(rng.randi() % kinds.size())]
	var path := "res://assets/vfx/pack/" + tex_name + ".png"
	if not ResourceLoader.exists(path):
		return
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = q
	mi.position = Vector3(center.x, 0.035, center.z)
	mi.rotation_degrees = Vector3(0, float(rng.randi() % 360), 0)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = load(path)
	var nc: Color = theme["neon"]
	m.albedo_color = Color(0.72, 0.24, 0.20, 0.22) if is_boss else Color(nc.r * 0.55 + 0.16, nc.g * 0.55 + 0.14, nc.b * 0.5 + 0.10, 0.13)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _make_brazier(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	_kk_node("pillar", root, Vector3(0, -2.85, 0), 0.0, Vector3(0.82, 0.72, 0.82), Color(0.8, 0.8, 0.85))
	_kk_node("candle_triple", root, Vector3(0, 1.15, 0), rng.randf() * 6.0, Vector3.ONE * 0.75, Color(1, 1, 1))
	_cyl_node(root, Vector3(0, 1.32, 0), 0.42, 0.26, 0.26, _mats["dark_metal"], 12)
	var fire := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.30
	sm.height = 0.78
	fire.mesh = sm
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(1.0, 0.62, 0.24)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.38, 0.1)
	fm.emission_energy_multiplier = 3.5
	fire.material_override = fm
	fire.position = Vector3(0, 1.62, 0)
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(fire)
	_floaters.append({"node": fire, "base_y": 1.62, "ph": pos.x})
	_add_glow_disc(pos, 3.0, Color(1.0, 0.45, 0.2), 0.22)


func _make_chest(pos: Vector3, r: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	# 面向房间中心偏镜头方向摆放
	var yaw := atan2((r["center"] as Vector3).x - pos.x, (r["center"] as Vector3).z - pos.z)
	_kk_node("chest_gold", root, Vector3.ZERO, yaw, Vector3.ONE * 0.86, Color(1.02, 0.96, 0.88))
	_add_glow_disc(pos, 2.4, Color("ffd24a"), 0.20)
	chests.append({"pos": pos, "node": root, "room_id": int(r["id"]), "opened": false})


func _make_shrine(pos: Vector3, r: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	# 石祭坛桌 + 蜡烛 + 悬浮灵晶（crystal 字段保留供圣坛交互后隐藏）
	_kk_node("table_medium", root, Vector3(0, 0, 0), 0.0, Vector3(0.82, 0.95, 0.72), Color(0.86, 0.88, 0.96))
	_kk_node("candle_triple", root, Vector3(-0.48, 0.95, -0.28), 0.4, Vector3.ONE * 0.85, Color(1, 1, 1))
	_kk_node("candle_lit", root, Vector3(0.52, 0.95, 0.25), 1.2, Vector3.ONE * 0.8, Color(1, 1, 1))
	var crystal := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.52, 1.0, 0.52)
	crystal.mesh = pm
	crystal.material_override = _neon_mat(Color("62ffd2"), 2.6)
	crystal.position = Vector3(0, 1.78, 0)
	root.add_child(crystal)
	_floaters.append({"node": crystal, "base_y": 1.78, "ph": float(r["id"])})
	_add_glow_disc(pos, 3.2, Color("52ffd0"), 0.26)
	shrines.append({"pos": pos, "node": root, "room_id": int(r["id"]), "used": false, "crystal": crystal})


func _make_breakable(pos: Vector3, col: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	var k := int(absf(pos.x * 3.0 + pos.z * 7.0)) % 3
	if k == 0:
		_kk_node("barrel_large", root, Vector3.ZERO, rng.randf() * 6.0, Vector3.ONE * 0.52, Color(0.62, 0.58, 0.54))
	elif k == 1:
		_kk_node("keg", root, Vector3.ZERO, rng.randf() * 6.0, Vector3.ONE * 0.48, Color(0.60, 0.55, 0.50))
	else:
		_kk_node("crates_stacked", root, Vector3.ZERO, rng.randf() * 1.5, Vector3.ONE * 0.62, Color(0.60, 0.56, 0.52))
	breakables.append({"pos": pos, "node": root, "hp": 22.0, "broken": false, "r": 0.55, "col": col})


func damage_breakables(center: Vector3, radius: float, amount: float) -> void:
	for b in breakables:
		if bool(b["broken"]):
			continue
		var d: float = Vector2(b["pos"].x - center.x, b["pos"].z - center.z).length()
		if d <= radius + float(b["r"]):
			b["hp"] = float(b["hp"]) - amount
			if float(b["hp"]) <= 0.0:
				b["broken"] = true
				if b["node"] != null and is_instance_valid(b["node"]):
					b["node"].queue_free()
					b["node"] = null
				if main != null:
					main.vfx.spark(Vector3(b["pos"].x, 0.6, b["pos"].z), b["col"], 14, 7.0, 0.4, 0.3, main.vfx.spr("sparkle"), true, -2.0)
					main.vfx.ring_pulse(b["pos"], 2.4, Color(b["col"].r, b["col"].g, b["col"].b, 0.8), 0.35)
					main.sfx("sfx_heavy_thud", 0.55, 1.25)
					main.run_lingshi += 3
					# 魂瓮爆裂对周围妖物也有范围溅射
					main.area_damage(b["pos"], 3.0, 38.0 + floor_num * 8.0, {"kind": "barrel", "hit_vfx": "spark", "color": b["col"], "knock": 6.0})


# ===========================================================================
# 掉落光柱
# ===========================================================================
func spawn_item_drop(pos: Vector3, item: Dictionary) -> void:
	var rc_col := Color(str(P9D.ITEM_RARITY[int(item["rarity"])]["color"]))
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.0, pos.z)
	add_child(root)
	# 装备底座光圈
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 0.72
	tm.rings = 24
	tm.ring_segments = 8
	ring.mesh = tm
	ring.material_override = _neon_mat(rc_col, 3.0)
	ring.position = Vector3(0, 0.06, 0)
	root.add_child(ring)
	# 冲天彩色光柱（半透加色圆柱）
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.22
	cm.bottom_radius = 0.36
	cm.height = 5.2
	cm.radial_segments = 14
	beam.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(rc_col.r, rc_col.g, rc_col.b, 0.28)
	beam.material_override = bm
	beam.position = Vector3(0, 2.6, 0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	# 悬浮旋转的小装备剪影（武器剑形 / 其它八面体晶石）
	var item_mesh := MeshInstance3D.new()
	if str(item["slot"]) == "weapon":
		var bm2 := BoxMesh.new()
		bm2.size = Vector3(0.12, 1.05, 0.06)
		item_mesh.mesh = bm2
	else:
		var pm2 := PrismMesh.new()
		pm2.size = Vector3(0.52, 0.75, 0.52)
		item_mesh.mesh = pm2
	item_mesh.material_override = _neon_mat(rc_col, 2.6)
	item_mesh.position = Vector3(0, 1.0, 0)
	root.add_child(item_mesh)
	_floaters.append({"node": item_mesh, "base_y": 1.0, "ph": rng.randf() * 6.0})
	_add_glow_disc(pos, 1.8, rc_col, 0.38)

	var lbl := Label3D.new()
	lbl.text = str(item["name"])
	lbl.font_size = 30
	lbl.modulate = rc_col
	lbl.outline_modulate = Color(0, 0, 0, 0.95)
	lbl.outline_size = 10
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0, 2.15, 0)
	lbl.pixel_size = 0.011
	root.add_child(lbl)
	drops.append({"item": item, "node": root, "pos": Vector3(pos.x, 0.0, pos.z), "t": 0.0})


# ===========================================================================
# 刷怪与探索状态机
# ===========================================================================
func _random_point_in_room(r: Dictionary, inset: float = 1.6) -> Vector3:
	var rc: Rect2 = r["rect"]
	for _i in 20:
		var px := rng.randf_range(rc.position.x + inset, rc.position.x + rc.size.x - inset)
		var pz := rng.randf_range(rc.position.y + inset, rc.position.y + rc.size.y - inset)
		var p := Vector3(px, 0.0, pz)
		if Vector2(px - start_pos.x, pz - start_pos.z).length() > 4.0:
			return p
	return r["center"]


func _spawn_room_pack(r: Dictionary) -> void:
	r["spawned"] = true
	var rt: String = str(r["type"])
	var room_id: int = int(r["id"])
	if rt == "start":
		return
	if rt == "boss":
		var bk := str(theme["boss"])
		var bp: Vector3 = r["center"] + Vector3(0, 0, -3.5)
		var boss_e: Enemy = main.spawn_enemy(bk, bp, {"floor": floor_num, "room_id": room_id})
		r["boss_ref"] = boss_e
		r["enemy_list"] = [boss_e]
		main.p9_announce_boss(bk)
		return
	var kinds := ["wolf", "puppet", "golem", "wisp"]
	var count = 7 + (r["id"] % 4) + int(floor_num / 3)
	if rt == "elite":
		count = maxi(6, count - 2)
	elif rt == "treasure":
		count = maxi(5, count - 3)
	elif rt == "shrine":
		count = maxi(4, count - 4)
	for i in count:
		var kind: String = "wolf"
		var roll := rng.randf()
		if roll < 0.34:
			kind = "wolf"
		elif roll < 0.62:
			kind = "puppet"
		elif roll < 0.80:
			kind = "golem"
		else:
			kind = "wisp"
		var is_el = rt == "elite" and i < 3
		if is_el:
			kind = ["puppet", "golem"][i % 2]
		var p := _random_point_in_room(r, 1.7)
		var e: Enemy = main.spawn_enemy(kind, p, {"elite": is_el, "floor": floor_num, "room_id": room_id})
		(r["enemy_list"] as Array).append(e)
	# 房间内的怪先警戒休眠，玩家靠近后仇恨激活（dungeon.spawned 时先给较长前摇缓冲）
	for e in r["enemy_list"]:
		if is_instance_valid(e):
			e.attack_cd = maxf(float(e.attack_cd), 0.85)


func tick_dungeon(dt: float) -> void:
	if main == null or main.hero == null:
		return
	var hp: Vector3 = main.hero.position
	var hxz := Vector2(hp.x, hp.z)
	# 探索与房间触发
	for r in rooms:
		var rc: Rect2 = r["rect"]
		if not bool(r["explored"]) and rc.grow(2.2).has_point(hxz):
			r["explored"] = true
		if not bool(r["spawned"]) and rc.grow(3.2).has_point(hxz):
			_spawn_room_pack(r)
		if bool(r["spawned"]) and not bool(r["cleared"]) and str(r["type"]) != "boss":
			var alive: Array = []
			for e in (r["enemy_list"] as Array):
				if is_instance_valid(e) and not e.dead:
					alive.append(e)
			r["enemy_list"] = alive
			if alive.is_empty():
				r["cleared"] = true
				var bonus := 24 if str(r["type"]) == "elite" else 9
				main.run_lingshi += bonus
				if str(r["type"]) == "elite":
					spawn_item_drop(r["center"], P9D.make_item(rng, floor_num + 1, 1))
					main.vfx.float_text(Vector3(hp.x, 2.2, hp.z), "精英房肃清 · 灵石 +%d · 掉落宝装！" % bonus, Color("ffd24a"), 0.95)
				else:
					main.vfx.float_text(Vector3(hp.x, 2.0, hp.z), "妖群肃清 · 灵石 +%d" % bonus, Color("b8f2ff"), 0.8)
		elif bool(r["spawned"]) and str(r["type"]) == "boss" and not bool(r["boss_dead"]):
			var br = r["boss_ref"]
			if br != null and (not is_instance_valid(br) or br.dead):
				r["boss_dead"] = true
				r["cleared"] = true
				_activate_exit_portal(r)
	for c in corridors:
		if not bool(c["explored"]):
			if (c["rect"] as Rect2).grow(2.5).has_point(hxz):
				c["explored"] = true

	# 悬浮小物件动画
	for f in _floaters:
		if is_instance_valid(f["node"]):
			f["node"].rotation.y += dt * 2.4
			f["node"].position.y = float(f["base_y"]) + sin(Time.get_ticks_msec() * 0.003 + float(f["ph"])) * 0.12

	# 拾取掉落装备（走近自动吸取入包，强力装备自动换装）
	for i in range(drops.size() - 1, -1, -1):
		var d: Dictionary = drops[i]
		d["t"] = float(d["t"]) + dt
		if d["node"] != null and is_instance_valid(d["node"]):
			d["node"].position.y = 0.0
		if Vector2(hp.x - d["pos"].x, hp.z - d["pos"].z).length() <= 2.5:
			main.p9_collect_item(d["item"])
			if d["node"] != null and is_instance_valid(d["node"]):
				d["node"].queue_free()
			drops.remove_at(i)


func _activate_exit_portal(r: Dictionary) -> void:
	exit_portal_active = true
	exit_portal_pos = (r["center"] as Vector3) + Vector3(0.0, 0.0, 4.5)
	exit_portal_node = Node3D.new()
	exit_portal_node.position = exit_portal_pos
	add_child(exit_portal_node)
	_cyl_node(exit_portal_node, Vector3(0, 0.08, 0), 2.1, 2.3, 0.16, _mats["gold"], 24)
	portal_swirl = _cyl_node(exit_portal_node, Vector3(0, 0.22, 0), 1.8, 1.8, 0.08, _neon_mat(Color("52ffd2"), 3.0), 32)
	# 传送门光柱
	var beam := _cyl_node(exit_portal_node, Vector3(0, 3.2, 0), 1.6, 1.8, 6.0, _glow_beam_mat(Color("52ffd2")), 24)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_glow_disc(exit_portal_pos, 5.0, Color("52ffd2"), 0.42)
	if main.has_method("p9_on_boss_defeated"):
		main.p9_on_boss_defeated()


func _glow_beam_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, 0.18)
	return m


func _process(delta: float) -> void:
	if portal_swirl != null and is_instance_valid(portal_swirl) and exit_portal_active:
		portal_swirl.rotation.y += delta * 2.6
	if _torch_lights.is_empty():
		return
	_tl_timer -= delta
	if _tl_timer <= 0.0:
		_tl_timer = 0.22
		var ref_pos := global_position
		if main != null and main.get("hero") != null and is_instance_valid(main.hero):
			ref_pos = (main.hero as Node3D).global_position
		elif get_viewport() != null and get_viewport().get_camera_3d() != null:
			ref_pos = get_viewport().get_camera_3d().global_position
		var near: Array = []
		for f in _torch_flames:
			var fp: Vector3 = f["pos"]
			var d2 := fp.distance_squared_to(ref_pos)
			if d2 < 42.0 * 42.0:
				near.append({"pos": fp, "d": d2})
		near.sort_custom(func(a, b): return float(a["d"]) < float(b["d"]))
		for i in range(_torch_lights.size()):
			var om: OmniLight3D = _torch_lights[i]
			if i < near.size():
				om.visible = true
				om.position = (near[i]["pos"] as Vector3) + Vector3(0, -0.25, 0) + Vector3(0, 0, 0)
				om.set_meta("base_pos", om.position)
			else:
				om.visible = false
	var now_s := Time.get_ticks_msec() * 0.001
	for i in range(_torch_lights.size()):
		var om2: OmniLight3D = _torch_lights[i]
		if om2.visible:
			om2.light_energy = 1.50 + 0.22 * sin(now_s * 9.5 + float(i) * 1.73) + 0.10 * sin(now_s * 17.0 + float(i))


func explored_count() -> int:
	var n := 0
	for r in rooms:
		if bool(r["explored"]):
			n += 1
	return n


func nearest_interactable(pos: Vector3) -> Dictionary:
	# 返回 {kind, text, idx, pos} 供 main 按 F 交互
	if exit_portal_active and Vector2(pos.x - exit_portal_pos.x, pos.z - exit_portal_pos.z).length() <= 3.2:
		return {"kind": "portal", "text": "F · 进入传送门 · 前往地牢下一层 / 凯旋归山"}
	for c in chests:
		if not bool(c["opened"]) and Vector2(pos.x - c["pos"].x, pos.z - c["pos"].z).length() <= 3.0:
			return {"kind": "chest", "idx": chests.find(c), "text": "F · 开启暗黑秘宝箱（掉落多件词缀装备）"}
	for s in shrines:
		if not bool(s["used"]) and Vector2(pos.x - s["pos"].x, pos.z - s["pos"].z).length() <= 3.2:
			return {"kind": "shrine", "idx": shrines.find(s), "text": "F · 祈祷秘法圣坛（选取祝福强化流派）"}
	return {}



