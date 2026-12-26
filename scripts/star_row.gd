extends Control
class_name StarRow
## Hand-drawn star rating row (3 stars) used in menu best-record and result screens.

var total := 3
var filled := 0
var star_on := Color("d9a23f")
var star_off := Color(0.25, 0.23, 0.26, 0.20)
var star_edge := Color("23222a")
var star_soft := Color(0.25, 0.23, 0.26, 0.42)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_filled(n: int) -> void:
	filled = clampi(n, 0, total)
	queue_redraw()


func _star_pts(c: Vector2, ro: float, ri: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + float(i) * PI / 5.0
		var r := ro if i % 2 == 0 else ri
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


func _draw() -> void:
	var n: int = maxi(total, 1)
	var step: float = size.x / float(n)
	var r: float = minf(size.y * 0.46, step * 0.42)
	for i in n:
		var c := Vector2(step * (float(i) + 0.5), size.y * 0.5)
		var pts := _star_pts(c, r, r * 0.46)
		if i < filled:
			draw_colored_polygon(pts, star_on)
		else:
			draw_colored_polygon(pts, star_off)
		var outline := PackedVector2Array(pts)
		outline.append(pts[0])
		draw_polyline(outline, star_edge if i < filled else star_soft, maxf(2.0, r * 0.09), true)
