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


func _build_geometry() -> void:
	var ft: Color = theme["floor_tint"]
	_mats["floor"] = _tex_mat(str(theme["floor_tex"]), Color(ft.r * 0.68, ft.g * 0.68, ft.b * 0.72), 0.18, 0.88)
	var wt: Color = theme["wall_tint"]
	_mats["wall"] = _tex_mat(str(theme["wall_tex"]), Color(wt.r * 0.64, wt.g * 0.64, wt.b * 0.70), 0.22, 0.82)
	_mats["trim"] = _tex_mat("metal_plates", Color(0.65, 0.66, 0.72), 0.45, 0.48)
	_mats["dark_metal"] = _plain_mat(Color("181b26"), 0.42, 0.75)
	_mats["gold"] = _plain_mat(Color("c9a25e"), 0.35, 0.82)
	_mats["neon"] = _neon_mat(theme["neon"], 2.6)
	_mats["neon2"] = _neon_mat(theme["neon2"], 2.4)

	var st_floor := SurfaceTool.new()
	st_floor.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_wall := SurfaceTool.new()
	st_wall.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_trim := SurfaceTool.new()
	st_trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_neon := SurfaceTool.new()
	st_neon.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_neon2 := SurfaceTool.new()
	st_neon2.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 深渊底板（房间外的黑暗深渊）
	var void_q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(360, 360)
	void_q.mesh = pm
	void_q.position = Vector3(start_pos.x, -1.4, start_pos.z)
	void_q.material_override = _plain_mat(Color("05060b"), 1.0, 0.0)
	void_q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(void_q)

	for w in walk_rects:
		var rc: Rect2 = w["rect"]
		_st_add_quad_top(st_floor, rc.position.x, rc.position.y, rc.position.x + rc.size.x, rc.position.y + rc.size.y, 0.0)

	# 房墙：步长 1.5m，若外侧连通其它矩形则开门洞
	var seg := 1.5
	var wall_h := 2.35
	for r in rooms:
		var rc: Rect2 = r["rect"]
		var x0 := rc.position.x
		var z0 := rc.position.y
		var x1 := x0 + rc.size.x
		var z1 := z0 + rc.size.y
		# N / S 边
		for x in range(int(round(x0 / seg)), int(round(x1 / seg))):
			var cx := (float(x) + 0.5) * seg
			if cx < x0 or cx > x1:
				continue
			for side in [[z0, -1.0], [z1, 1.0]]:
				var wz: float = side[0]
				var nrm_z: float = side[1]
				var p_out := Vector3(cx, 0.0, wz + nrm_z * 0.85)
				if is_walkable_except(p_out, 0.18, rc):
					continue
				_st_add_box(st_wall, Vector3(cx, wall_h * 0.5, wz), Vector3(seg + 0.04, wall_h, 0.85))
				_st_add_box(st_trim, Vector3(cx, wall_h + 0.08, wz), Vector3(seg + 0.06, 0.18, 1.02))
				# 墙顶霓虹线条（内侧朝房间一边）
				_st_add_box(st_neon, Vector3(cx, wall_h - 0.42, wz - nrm_z * 0.45), Vector3(seg, 0.06, 0.05))
		# W / E 边
		for z in range(int(round(z0 / seg)), int(round(z1 / seg))):
			var cz := (float(z) + 0.5) * seg
			if cz < z0 or cz > z1:
				continue
			for side in [[x0, -1.0], [x1, 1.0]]:
				var wx: float = side[0]
				var nrm_x: float = side[1]
				var p_out2 := Vector3(wx + nrm_x * 0.85, 0.0, cz)
				if is_walkable_except(p_out2, 0.18, rc):
					continue
				_st_add_box(st_wall, Vector3(wx, wall_h * 0.5, cz), Vector3(0.85, wall_h, seg + 0.04))
				_st_add_box(st_trim, Vector3(wx, wall_h + 0.08, cz), Vector3(1.02, 0.18, seg + 0.06))
				_st_add_box(st_neon2, Vector3(wx - nrm_x * 0.45, wall_h - 0.42, cz), Vector3(0.05, 0.06, seg))

		# 房间四角与边中点立柱（西方哥特束柱 + 中式斗拱霓虹顶）
		for corner in [Vector2(x0 + 0.5, z0 + 0.5), Vector2(x1 - 0.5, z0 + 0.5), Vector2(x0 + 0.5, z1 - 0.5), Vector2(x1 - 0.5, z1 - 0.5)]:
			_st_add_box(st_trim, Vector3(corner.x, 2.3, corner.y), Vector3(1.1, 4.6, 1.1))
			_st_add_box(st_neon, Vector3(corner.x, 4.3, corner.y), Vector3(1.22, 0.12, 1.22))

		# 门洞两侧赛博牌坊立柱 + 横梁（在走廊与房间的交界处生成门框，标志清晰）
		_make_room_portal_frames(r, st_neon, st_neon2, st_trim)

	# 走廊两侧矮墙与发光导条（长边外侧若不在任何房间内才加墙）
	for c in corridors:
		var rc: Rect2 = c["rect"]
		var horizontal := rc.size.x > rc.size.y
		if horizontal:
			for x in range(int(floor(rc.position.x / seg)), int(ceil((rc.position.x + rc.size.x) / seg))):
				var cx2 := (float(x) + 0.5) * seg
				for sgn in [-1.0, 1.0]:
					var wz2 := (rc.position.y - 0.32) if sgn < 0.0 else (rc.position.y + rc.size.y + 0.32)
					var p_outc := Vector3(cx2, 0.0, wz2 + sgn * 0.8)
					if is_walkable(p_outc, 0.1):
						continue
					_st_add_box(st_wall, Vector3(cx2, wall_h * 0.5, wz2), Vector3(seg + 0.02, wall_h, 0.64))
					_st_add_box(st_neon2, Vector3(cx2, wall_h - 0.4, wz2 - sgn * 0.33), Vector3(seg, 0.05, 0.04))
			# 走廊地面导光条（贯穿走廊中线两侧，像 Diablo 黑暗里的引路霓虹）
			_st_add_box(st_neon2, Vector3(rc.position.x + rc.size.x * 0.5, 0.025, rc.position.y - rc.size.y * 0.5 + 0.38), Vector3(rc.size.x, 0.03, 0.06))
			_st_add_box(st_neon2, Vector3(rc.position.x + rc.size.x * 0.5, 0.025, rc.position.y + rc.size.y * 0.5 - 0.38), Vector3(rc.size.x, 0.03, 0.06))
		else:
			for z in range(int(floor(rc.position.y / seg)), int(ceil((rc.position.y + rc.size.y) / seg))):
				var cz2 := (float(z) + 0.5) * seg
				for sgn2 in [-1.0, 1.0]:
					var wx2 := (rc.position.x - 0.32) if sgn2 < 0.0 else (rc.position.x + rc.size.x + 0.32)
					var p_outc2 := Vector3(wx2 + sgn2 * 0.8, 0.0, cz2)
					if is_walkable(p_outc2, 0.1):
						continue
					_st_add_box(st_wall, Vector3(wx2, wall_h * 0.5, cz2), Vector3(0.64, wall_h, seg + 0.02))
					_st_add_box(st_neon, Vector3(wx2 - sgn2 * 0.33, wall_h - 0.4, cz2), Vector3(0.04, 0.05, seg))
			_st_add_box(st_neon, Vector3(rc.position.x - rc.size.x * 0.5 + 0.38, 0.025, rc.position.y + rc.size.y * 0.5), Vector3(0.06, 0.03, rc.size.y))
			_st_add_box(st_neon, Vector3(rc.position.x + rc.size.x * 0.5 - 0.38, 0.025, rc.position.y + rc.size.y * 0.5), Vector3(0.06, 0.03, rc.size.y))

	_commit(st_floor, _mats["floor"], false)
	_commit(st_wall, _mats["wall"], true)
	_commit(st_trim, _mats["trim"], true)
	_commit(st_neon, _mats["neon"], false)
	_commit(st_neon2, _mats["neon2"], false)


func _make_room_portal_frames(r: Dictionary, st_neon: SurfaceTool, st_neon2: SurfaceTool, st_trim: SurfaceTool) -> void:
	# 检查房间四边哪些位置连着走廊，并在门洞处立中式赛博门框
	var rc: Rect2 = r["rect"]
	var c0: Vector3 = r["center"]
	for corr in corridors:
		var cr: Rect2 = corr["rect"]
		# 走廊与房间相交/邻接区域中心
		var inter: Rect2 = cr.intersection(rc.grow(0.4))
		if inter.size.x <= 0.2 or inter.size.y <= 0.2:
			continue
		var dmid := Vector3(inter.position.x + inter.size.x * 0.5, 0.0, inter.position.y + inter.size.y * 0.5)
		var dx: float = absf(dmid.x - c0.x)
		var dz: float = absf(dmid.z - c0.z)
		var hw: float = minf(1.85, maxf(1.2, minf(inter.size.x, inter.size.y) * 0.48))
		if dx > dz:
			# 门开在东/西墙，门跨沿 Z
			for sgn in [-1.0, 1.0]:
				_st_add_box(st_trim, Vector3(dmid.x, 1.75, dmid.z + sgn * (hw + 0.32)), Vector3(0.42, 3.5, 0.36))
				_st_add_box(st_neon, Vector3(dmid.x, 3.1, dmid.z + sgn * (hw + 0.1)), Vector3(0.14, 0.6, 0.08))
			_st_add_box(st_trim, Vector3(dmid.x, 3.55, dmid.z), Vector3(0.55, 0.3, (hw + 0.55) * 2.0))
			_st_add_box(st_neon2, Vector3(dmid.x, 3.74, dmid.z), Vector3(0.28, 0.08, (hw + 0.65) * 2.0))
		else:
			for sgn2 in [-1.0, 1.0]:
				_st_add_box(st_trim, Vector3(dmid.x + sgn2 * (hw + 0.32), 1.75, dmid.z), Vector3(0.36, 3.5, 0.42))
				_st_add_box(st_neon, Vector3(dmid.x + sgn2 * (hw + 0.1), 3.1, dmid.z), Vector3(0.08, 0.6, 0.14))
			_st_add_box(st_trim, Vector3(dmid.x, 3.55, dmid.z), Vector3((hw + 0.55) * 2.0, 0.3, 0.55))
			_st_add_box(st_neon2, Vector3(dmid.x, 3.74, dmid.z), Vector3((hw + 0.65) * 2.0, 0.08, 0.28))


func _apply_atmosphere() -> void:
	if main == null:
		return
	var env: Environment = main.env
	if env != null:
		env.background_color = theme["fog"]
		env.fog_light_color = theme["fog"]
		env.fog_density = 0.0135
		env.ambient_light_color = (theme["amb"] as Color).lerp(Color(0.42, 0.40, 0.50), 0.45)
		env.ambient_light_energy = 0.36
		env.tonemap_exposure = 1.0
		env.glow_intensity = 0.55
		env.glow_bloom = 0.05
		env.glow_hdr_threshold = 1.0
	if main.sun != null:
		main.sun.light_color = (theme["sun"] as Color).lerp(Color(1.0, 0.92, 0.80), 0.38)
		main.sun.light_energy = 1.22
		main.sun.rotation_degrees = Vector3(-54.0, 36.0, 0.0)
	if main.fill_light != null:
		main.fill_light.light_color = theme["neon"]
		main.fill_light.light_energy = 0.16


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
		# 地面暗金法阵纹章（房间中心的 Diablo 式法阵圆盘）
		_ground_sigil(c, minf(rc.size.x, rc.size.y) * 0.34, rt == "boss")
		# 墙边装饰霓虹柱与货箱/魂瓮（不堵走廊与门口）
		if rt != "boss":
			_make_neon_pillar(Vector3(rc.position.x + 1.5, 0, rc.position.y + 1.5), theme["neon"] if (r["id"] % 2 == 0) else theme["neon2"], 3.0)
			_make_neon_pillar(Vector3(rc.position.x + rc.size.x - 1.5, 0, rc.position.y + rc.size.y - 1.5), theme["neon2"] if (r["id"] % 2 == 0) else theme["neon"], 3.0)
		else:
			# Boss 房四角西式火盆光柱 + 金铜圣柱
			for cc in [Vector2(rc.position.x + 2.4, rc.position.y + 2.4), Vector2(rc.position.x + rc.size.x - 2.4, rc.position.y + 2.4), Vector2(rc.position.x + 2.4, rc.position.y + rc.size.y - 2.4), Vector2(rc.position.x + rc.size.x - 2.4, rc.position.y + rc.size.y - 2.4)]:
				_make_neon_pillar(Vector3(cc.x, 0, cc.y), Color("ff3344") if str(theme["boss"]) == "knight" else theme["neon"], 4.0)

		# 可破坏赛博魂瓮/能量桶（靠墙摆放）
		var n_crates := 3 if rt != "boss" else 0
		for k in n_crates:
			var ang := (float(k) / float(n_crates)) * TAU + float(r["id"]) * 0.7
			var bp := c + Vector3(cos(ang) * (rc.size.x * 0.36), 0, sin(ang) * (rc.size.y * 0.36))
			if is_walkable(bp, 0.6):
				_make_breakable(bp, theme["neon2"])

		if rt == "treasure":
			_make_chest(c, r)
		elif rt == "shrine":
			_make_shrine(c, r)
		elif rt == "start":
			# 起始房一根方向指示光柱（告知入口安全区）
			_make_neon_pillar(c + Vector3(-4.2, 0, -4.2), Color("6cf2ff"), 3.6)
			_make_neon_pillar(c + Vector3(4.2, 0, 4.2), Color("6cf2ff"), 3.6)


func _ground_sigil(center: Vector3, radius: float, is_boss: bool) -> void:
	# 地面几何圆环 + 符文辐条（与材质纹理无关的霓虹法阵）
	var segs := 48
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col_mat := _neon_mat(Color("ff3a55") if is_boss else theme["neon"], 1.5)
	# 画两条同心细环（扁平 quad 条）
	for ring_r in [radius, radius * 0.78]:
		for i in segs:
			var a0 := TAU * float(i) / float(segs)
			var a1 := TAU * float(i + 1) / float(segs)
			var w := 0.08
			var p0 := center + Vector3(cos(a0) * (ring_r - w), 0.03, sin(a0) * (ring_r - w))
			var p1 := center + Vector3(cos(a0) * (ring_r + w), 0.03, sin(a0) * (ring_r + w))
			var p2 := center + Vector3(cos(a1) * (ring_r + w), 0.03, sin(a1) * (ring_r + w))
			var p3 := center + Vector3(cos(a1) * (ring_r - w), 0.03, sin(a1) * (ring_r - w))
			for v in [p0, p1, p2, p0, p2, p3]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2.ZERO)
				st.add_vertex(v)
	_commit(st, col_mat, false)
	_add_glow_disc(center, radius * 1.15, theme["neon2"] if is_boss else theme["neon"], 0.14 if not is_boss else 0.26)


func _make_chest(pos: Vector3, r: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	_box_node(root, Vector3(0, 0.36, 0), Vector3(1.5, 0.72, 1.0), _mats["dark_metal"])
	_box_node(root, Vector3(0, 0.8, 0), Vector3(1.56, 0.22, 1.06), _mats["gold"])
	_box_node(root, Vector3(-0.52, 0.42, 0), Vector3(0.12, 0.85, 1.08), _mats["gold"])
	_box_node(root, Vector3(0.52, 0.42, 0), Vector3(0.12, 0.85, 1.08), _mats["gold"])
	_box_node(root, Vector3(0, 0.52, 0.52), Vector3(0.26, 0.28, 0.06), _neon_mat(Color("ffd24a"), 3.0))
	_add_glow_disc(pos, 3.2, Color("ffd24a"), 0.30)
	chests.append({"pos": pos, "node": root, "room_id": int(r["id"]), "opened": false})


func _make_shrine(pos: Vector3, r: Dictionary) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	_cyl_node(root, Vector3(0, 0.18, 0), 1.25, 1.45, 0.36, _mats["wall"], 8)
	_cyl_node(root, Vector3(0, 0.55, 0), 0.85, 1.05, 0.4, _mats["gold"], 8)
	var crystal := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.75, 1.4, 0.75)
	crystal.mesh = pm
	crystal.material_override = _neon_mat(Color("62ffd2"), 2.8)
	crystal.position = Vector3(0, 1.65, 0)
	root.add_child(crystal)
	_add_glow_disc(pos, 3.6, Color("52ffd0"), 0.34)
	var om := OmniLight3D.new()
	om.position = Vector3(0, 2.4, 0)
	om.omni_range = 10.0
	om.light_color = Color("52ffd0")
	om.light_energy = 1.6
	root.add_child(om)
	shrines.append({"pos": pos, "node": root, "room_id": int(r["id"]), "used": false, "crystal": crystal})


func _make_breakable(pos: Vector3, col: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	_cyl_node(root, Vector3(0, 0.42, 0), 0.36, 0.28, 0.84, _mats["dark_metal"], 10)
	_cyl_node(root, Vector3(0, 0.45, 0), 0.37, 0.37, 0.16, _neon_mat(col, 2.4), 10)
	_box_node(root, Vector3(0, 0.92, 0), Vector3(0.45, 0.1, 0.45), _mats["trim"])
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
