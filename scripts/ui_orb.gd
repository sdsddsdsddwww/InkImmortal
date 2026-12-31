extends Control
## 暗黑破坏神风玻璃液球（红血球 / 蓝法球）：分层液体渐变、弯月液面高光、金属鎏金外环与玻璃反光。

var ratio := 1.0
var liquid_top := Color("ef4a4a")
var liquid_bottom := Color("6e0b16")
var rim_color := Color("c9a25e")
var num_label: Label = null
var name_label: Label = null

var _font: Font = null

func _init() -> void:
	custom_minimum_size = Vector2(156, 156)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_values(v_ratio: float, cur: float, mx: float, label_txt: String) -> void:
	ratio = clampf(v_ratio, 0.0, 1.0)
	if num_label != null:
		num_label.text = str(int(ceil(cur)))
		name_label.text = "%s %d/%d" % [label_txt, int(ceil(cur)), int(round(mx))]
	queue_redraw()

func _draw() -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.5 - 8.0)
	var r_out := minf(size.x, size.y) * 0.5 - 10.0
	var r_in := r_out - 10.0
	# 外框阴影底座
	draw_circle(c + Vector2(0, 3), r_out + 3.0, Color(0.0, 0.0, 0.0, 0.55))
	# 空球暗腔
	draw_circle(c, r_in, Color("120c14"))
	# 液体水平切片（圆截面弦宽精确填充）
	var slices := 44
	var lh := (2.0 * r_in) / float(slices)
	var top_y := c.y + r_in - (2.0 * r_in) * ratio
	if ratio > 0.005:
		for i in slices:
			var y0 := c.y + r_in - float(i + 1) * lh
			if y0 < top_y:
				continue
			var mid_y := y0 + lh * 0.5
			var dy := mid_y - c.y
			var half_w := sqrt(maxf(0.0, r_in * r_in - dy * dy))
			if half_w <= 0.1:
				continue
			# 越接近液面越鲜亮（底部深沉，表面发光）
			var up_t := clampf((c.y + r_in - mid_y) / maxf(1.0, 2.0 * r_in * ratio), 0.0, 1.0)
			var col: Color = liquid_bottom.lerp(liquid_top, 0.25 + 0.75 * up_t)
			draw_rect(Rect2(c.x - half_w, y0 - 0.5, half_w * 2.0, lh + 1.2), col)
		# 液面弯月高光层
		var m_dy := top_y - c.y
		var m_hw := sqrt(maxf(0.0, r_in * r_in - m_dy * m_dy))
		if m_hw > 1.0:
			draw_rect(Rect2(c.x - m_hw, top_y - 1.0, m_hw * 2.0, 3.4), Color(1.0, 0.95, 0.88, 0.78))
			draw_rect(Rect2(c.x - m_hw * 0.92, top_y + 2.4, m_hw * 1.84, 5.0), Color(liquid_top.r, liquid_top.g, liquid_top.b, 0.45))
	# 玻璃内缘暗晕（立体球面厚度）
	draw_arc(c, r_in - 1.0, 0.0, TAU, 64, Color(0, 0, 0, 0.45), 5.0, true)
	# 左上玻璃高光弧与右下反光
	draw_arc(c, r_in - 6.0, deg_to_rad(205.0), deg_to_rad(262.0), 22, Color(1, 1, 1, 0.26), 5.5, true)
	draw_arc(c, r_in - 8.0, deg_to_rad(215.0), deg_to_rad(248.0), 14, Color(1, 1, 1, 0.34), 2.5, true)
	draw_arc(c, r_in - 5.0, deg_to_rad(30.0), deg_to_rad(75.0), 18, Color(1, 0.9, 0.8, 0.12), 3.0, true)
	# 金属外环（暗铁 + 暗金）
	draw_arc(c, r_out - 4.5, 0.0, TAU, 72, Color("201916"), 9.0, true)
	draw_arc(c, r_out - 5.0, 0.0, TAU, 72, rim_color, 2.6, true)
	draw_arc(c, r_out + 0.5, 0.0, TAU, 72, Color("4a3824"), 2.0, true)
	# 四个方位的铆钉护爪
	for a_deg in [45.0, 135.0, 225.0, 315.0]:
		var p: Vector2 = c + Vector2(cos(deg_to_rad(a_deg)), sin(deg_to_rad(a_deg))) * (r_out - 4.5)
		draw_circle(p, 5.2, Color("1b1512"))
		draw_circle(p, 3.4, rim_color)

func attach_labels(font: Font) -> void:
	_font = font
	num_label = Label.new()
	num_label.add_theme_font_override("font", font)
	num_label.add_theme_font_size_override("font_size", 32)
	num_label.add_theme_color_override("font_color", Color("fff4e8"))
	num_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	num_label.add_theme_constant_override("outline_size", 9)
	num_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(num_label)
	num_label.anchor_left = 0.0
	num_label.anchor_right = 1.0
	num_label.anchor_top = 0.5
	num_label.anchor_bottom = 0.5
	num_label.offset_top = -30.0
	num_label.offset_bottom = 12.0

	name_label = Label.new()
	name_label.add_theme_font_override("font", font)
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.add_theme_color_override("font_color", Color("d8c7a4"))
	name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	name_label.add_theme_constant_override("outline_size", 5)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(name_label)
	name_label.anchor_left = 0.0
	name_label.anchor_right = 1.0
	name_label.anchor_top = 1.0
	name_label.anchor_bottom = 1.0
	name_label.offset_top = -28.0
	name_label.offset_bottom = -6.0
