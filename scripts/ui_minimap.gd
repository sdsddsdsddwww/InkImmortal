extends Control
## 暗黑风右上小地图：迷雾探索显示（只画已探索房间/走廊）、Boss/宝箱/传送门图标、敌群红点与主角箭头。

var dungeon: Node = null
var player_pos := Vector3.ZERO
var player_yaw := 0.0
var enemies: Array = []
var title_txt := ""

var _font: Font = null

func _init() -> void:
	custom_minimum_size = Vector2(232, 232)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_font(f: Font) -> void:
	_font = f

func _draw() -> void:
	var w := size.x
	var h := size.y
	# 铁框底座
	draw_rect(Rect2(0, 0, w, h), Color(0.035, 0.03, 0.05, 0.92))
	draw_rect(Rect2(3, 3, w - 6, h - 6), Color(0.015, 0.014, 0.024, 0.95))
	draw_rect(Rect2(0, 0, w, h), Color("8a6d3b"), false, 2.0)
	draw_rect(Rect2(4, 4, w - 8, h - 8), Color(0.55, 0.42, 0.22, 0.45), false, 1.0)
	if dungeon == null or not is_instance_valid(dungeon) or dungeon.rooms.is_empty():
		return

	# 世界坐标范围 → 小地图缩放
	var min_x := 1e9
	var max_x := -1e9
	var min_z := 1e9
	var max_z := -1e9
	for r in dungeon.walk_rects:
		var rc: Rect2 = r["rect"]
		min_x = minf(min_x, rc.position.x)
		max_x = maxf(max_x, rc.position.x + rc.size.x)
		min_z = minf(min_z, rc.position.y)
		max_z = maxf(max_z, rc.position.y + rc.size.y)
	var span := maxf(max_x - min_x, max_z - min_z) + 8.0
	var map_sz := minf(w, h) - 34.0
	var sc := map_sz / maxf(span, 10.0)
	var mid_w := Vector2((min_x + max_x) * 0.5, (min_z + max_z) * 0.5)
	var mid_s := Vector2(w * 0.5, h * 0.5 + 5.0)

	# 已探索走廊与房间
	for c in dungeon.corridors:
		if not bool(c.get("explored", false)):
			continue
		var cr: Rect2 = c["rect"]
		var p0 := mid_s + (Vector2(cr.position.x, cr.position.y) - mid_w) * sc
		var sz := cr.size * sc
		draw_rect(Rect2(p0, sz), Color(0.12, 0.13, 0.19, 0.92))
	for r in dungeon.rooms:
		if not bool(r.get("explored", false)):
			continue
		var rr: Rect2 = r["rect"]
		var p0 := mid_s + (Vector2(rr.position.x, rr.position.y) - mid_w) * sc
		var sz := rr.size * sc
		var col := Color(0.19, 0.21, 0.30, 0.95)
		match str(r["type"]):
			"treasure":
				col = Color(0.30, 0.25, 0.14, 0.95)
			"shrine":
				col = Color(0.15, 0.28, 0.25, 0.95)
			"boss":
				col = Color(0.34, 0.14, 0.18, 0.95)
		draw_rect(Rect2(p0, sz), col)
		draw_rect(Rect2(p0, sz), Color(0.75, 0.62, 0.34, 0.7), false, 1.4)
		var rc_mid := p0 + sz * 0.5
		match str(r["type"]):
			"treasure":
				if not bool(r.get("chest_opened", false)):
					draw_rect(Rect2(rc_mid - Vector2(4, 4), Vector2(8, 8)), Color("ffd24a"))
			"boss":
				draw_circle(rc_mid, 6.0 if not bool(r.get("boss_dead", false)) else 5.0, Color("ff3b4e") if not bool(r.get("boss_dead", false)) else Color("38f2b8"))

	# 已探索区域内的敌人与掉落
	if dungeon.has_method("is_pos_explored"):
		for e in enemies:
			if is_instance_valid(e) and not e.dead and dungeon.is_pos_explored(e.position):
				var ep := mid_s + (Vector2(e.position.x, e.position.z) - mid_w) * sc
				draw_circle(ep, 2.4 if not e.is_boss else 4.0, Color("ff4a5a"))
		for d in dungeon.drops:
			if d.get("node") != null and is_instance_valid(d["node"]) and dungeon.is_pos_explored(d["pos"]):
				var dp := mid_s + (Vector2(d["pos"].x, d["pos"].z) - mid_w) * sc
				draw_circle(dp, 2.6, Color("ffd24a"))

	# 玩家位置点 + 朝向短线
	var pp := mid_s + (Vector2(player_pos.x, player_pos.z) - mid_w) * sc
	var dir := Vector2(sin(player_yaw), cos(player_yaw))
	draw_circle(pp, 4.8, Color("ffd86b"))
	draw_circle(pp, 2.8, Color("ffffff"))
	draw_line(pp, pp + dir * 9.0, Color("ffd86b"), 2.4)

	if _font != null:
		draw_string(_font, Vector2(10, 17), title_txt, HORIZONTAL_ALIGNMENT_LEFT, w - 20.0, 13, Color("e6cfa0"))
