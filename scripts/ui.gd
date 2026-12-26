extends CanvasLayer
class_name GameUI
## Ink-wash UI layer: paper scroll menu, HUD (realm/HP/skills/wave/boss), 3-choice 神通 draft,
## pause and result screens. Follows GamRef-style mature patterns: stable corner HUD clusters,
## clear hierarchy, primary CTA larger than secondary, reward/star reveal before action prompts.
## Also owns the screen-space paper grain + vignette + low-HP danger post shader (layer 10).

signal start_pressed
signal restart_pressed
signal menu_pressed
signal resume_pressed
signal card_chosen(index: int)
signal sound_requested(sound_name: String)

const FONT_BRUSH := preload("res://assets/fonts/MaShanZheng-Regular.ttf")
const FONT_BODY := preload("res://assets/fonts/ZCOOLXiaoWei-Regular.ttf")
const FONT_NUM := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const TEX_DIR := "res://assets/textures/"

const POST_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D grain_tex : repeat_enable, filter_linear;
uniform float grain_strength : hint_range(0.0, 0.3) = 0.05;
uniform float vignette : hint_range(0.0, 1.0) = 0.34;
uniform float danger : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col = texture(screen_tex, uv).rgb;
	col = mix(col, col * vec3(1.02, 1.0, 0.965) + vec3(0.018, 0.014, 0.004), 0.55);
	float g = texture(grain_tex, uv * vec2(6.0, 3.375)).r - 0.5;
	col += g * grain_strength;
	vec2 d = uv - 0.5;
	float v = smoothstep(0.32, 0.80, length(d * vec2(1.0, 0.82)));
	col = mix(col, col * vec3(0.60, 0.53, 0.44), v * vignette);
	float edge = smoothstep(0.24, 0.64, length(d * vec2(1.0, 0.85)));
	col = mix(col, vec3(0.62, 0.09, 0.06), edge * danger * 0.55);
	COLOR = vec4(col, 1.0);
}
"""

# ---- post / overlay ----
var fx_layer: CanvasLayer
var post_mat: ShaderMaterial
var flash_rect: ColorRect
var danger_target := 0.0
var danger_now := 0.0
var pulse_t := 0.0

# ---- menu ----
var menu_root: Control
var menu_bg: TextureRect
var menu_best_label: Label
var menu_best_stars: StarRow
var menu_runs_label: Label
var start_btn: Button

# ---- hud ----
var hud_root: Control
var hud_realm: Label
var hud_level: Label
var hud_xp: ProgressBar
var hud_xp_text: Label
var hud_hp_fill: ColorRect
var hud_hp_label: Label
var hud_shield_wrap: VBoxContainer
var hud_shield_fill: ColorRect
var hud_shield_label: Label
var hud_wave_title: Label
var hud_wave_sub: Label
var hud_boss_box: VBoxContainer
var hud_boss_fill: ColorRect
var hud_boss_name: Label
var hud_boss_phase: Label
var hud_time: Label
var hud_kills: Label
var hud_combo: Label
var skill_slots: Array = []
var hint_label: Label

# ---- banner ----
var banner_box: VBoxContainer
var banner_title: Label
var banner_sub: Label
var _banner_tween: Tween

# ---- draft ----
var draft_root: Control
var draft_row: HBoxContainer

# ---- pause ----
var pause_root: Control

# ---- result ----
var result_root: Control
var result_panel: PanelContainer
var result_title: Label
var result_sub: Label
var result_stars: StarRow
var result_rating: Label
var result_stats: VBoxContainer
var result_best: Label


func _ready() -> void:
	layer = 20
	_build_post()
	_build_menu()
	_build_hud()
	_build_banner()
	_build_flash()
	_build_draft()
	_build_pause()
	_build_result()


func _process(dt: float) -> void:
	pulse_t += dt
	danger_now = lerpf(danger_now, danger_target, clampf(dt * 5.0, 0.0, 1.0))
	if post_mat != null:
		var pulse := 0.5 + 0.5 * sin(pulse_t * 5.4)
		post_mat.set_shader_parameter("danger", clampf(danger_now * (0.78 + 0.22 * pulse), 0.0, 1.0))


# ===========================================================================
# STYLE HELPERS
# ===========================================================================
func _sb(bg: Color, border: Color, bw: int = 2, radius: int = 8, shadow: bool = true, pad: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.anti_aliasing = true
	if shadow:
		s.shadow_color = Color(0.1, 0.08, 0.06, 0.26)
		s.shadow_size = 10
		s.shadow_offset = Vector2(0, 4)
	if pad > 0:
		s.set_content_margin_all(pad)
	return s


func _bar_bg(bg: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = FxUtil.COL_INK
	s.set_border_width_all(1)
	s.set_corner_radius_all(6)
	return s


func _bar_fill(bg: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(6)
	return s


func _lbl(text: String, fs: int, color: Color, font: Font = null, outline: int = 0, outline_color: Color = Color(0.96, 0.92, 0.83, 0.9)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font if font != null else FONT_BODY)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", outline_color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _full(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _seal(text: String, bg: Color, fs: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(56, 0)
	p.add_theme_stylebox_override("panel", _sb(bg, FxUtil.COL_INK, 2, 5, false, 4))
	var l := _lbl(text, fs, Color("fff4dd"), FONT_BRUSH)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("line_spacing", -6)
	p.add_child(l)
	return p


func _make_button(text: String, primary: bool, min_size: Vector2 = Vector2(260, 62), fs: int = 32) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", FONT_BRUSH)
	b.add_theme_font_size_override("font_size", fs)
	if primary:
		b.add_theme_stylebox_override("normal", _sb(FxUtil.COL_VERMILION, FxUtil.COL_INK, 3, 10, true, 6))
		b.add_theme_stylebox_override("hover", _sb(Color("cf4a3a"), FxUtil.COL_INK, 3, 10, true, 6))
		b.add_theme_stylebox_override("pressed", _sb(Color("962b21"), FxUtil.COL_INK, 3, 10, false, 6))
		b.add_theme_color_override("font_color", Color("fff4dd"))
		b.add_theme_color_override("font_hover_color", Color("ffffff"))
		b.add_theme_color_override("font_pressed_color", Color("f3e2c4"))
	else:
		b.add_theme_stylebox_override("normal", _sb(Color("f1e6cf"), FxUtil.COL_INK, 2, 10, true, 6))
		b.add_theme_stylebox_override("hover", _sb(Color("fff6e2"), FxUtil.COL_INK, 2, 10, true, 6))
		b.add_theme_stylebox_override("pressed", _sb(Color("decfb2"), FxUtil.COL_INK, 2, 10, false, 6))
		b.add_theme_color_override("font_color", FxUtil.COL_INK)
		b.add_theme_color_override("font_hover_color", FxUtil.COL_VERMILION)
		b.add_theme_color_override("font_pressed_color", FxUtil.COL_INK)
	return b


func _click() -> void:
	sound_requested.emit("sfx_ui")


# ===========================================================================
# POST LAYER
# ===========================================================================
func _build_post() -> void:
	fx_layer = CanvasLayer.new()
	fx_layer.layer = 10
	add_child(fx_layer)
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = POST_SHADER
	post_mat.shader = sh
	post_mat.set_shader_parameter("grain_tex", FxUtil.tex(TEX_DIR + "paper.png"))
	post_mat.set_shader_parameter("grain_strength", 0.05)
	post_mat.set_shader_parameter("vignette", 0.34)
	rect.material = post_mat
	fx_layer.add_child(rect)
	_full(rect)


# ===========================================================================
# MENU
# ===========================================================================
func _build_menu() -> void:
	menu_root = Control.new()
	menu_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(menu_root)
	_full(menu_root)

	menu_bg = TextureRect.new()
	menu_bg.texture = FxUtil.tex(TEX_DIR + "menu_bg.jpg")
	menu_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	menu_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	menu_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(menu_bg)
	_full(menu_bg)
	menu_bg.resized.connect(func() -> void: menu_bg.pivot_offset = menu_bg.size * 0.5)
	var kb := create_tween().set_loops()
	kb.tween_property(menu_bg, "scale", Vector2(1.07, 1.07), 15.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	kb.tween_property(menu_bg, "scale", Vector2(1.0, 1.0), 15.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var wash := ColorRect.new()
	wash.color = Color(0.95, 0.9, 0.8, 0.2)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(wash)
	_full(wash)

	# left paper scroll
	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", _sb(Color(0.957, 0.925, 0.85, 0.95), FxUtil.COL_INK, 3, 14, true, 26))
	scroll.anchor_left = 0.0
	scroll.anchor_top = 0.0
	scroll.anchor_right = 0.0
	scroll.anchor_bottom = 1.0
	scroll.offset_left = 44.0
	scroll.offset_top = 38.0
	scroll.offset_right = 652.0
	scroll.offset_bottom = -42.0
	menu_root.add_child(scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	scroll.add_child(v)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 18)
	v.add_child(title_row)
	var title := _lbl("墨仙途", 150, FxUtil.COL_INK, FONT_BRUSH)
	title_row.add_child(title)
	var seal_col := VBoxContainer.new()
	seal_col.add_theme_constant_override("separation", 8)
	seal_col.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_child(seal_col)
	seal_col.add_child(_seal("问\n道", FxUtil.COL_VERMILION, 38))
	seal_col.add_child(_seal("肉\n鸽", FxUtil.COL_INK, 28))

	var sub := _lbl("手绘水墨 · 2.5D 斜俯视修仙肉鸽 · 一剑破万法", 26, FxUtil.COL_VERMILION, FONT_BRUSH)
	v.add_child(sub)
	var div := ColorRect.new()
	div.color = Color(FxUtil.COL_INK.r, FxUtil.COL_INK.g, FxUtil.COL_INK.b, 0.72)
	div.custom_minimum_size = Vector2(0, 3)
	v.add_child(div)
	var desc := _lbl("妖潮涌上山门，云逸执剑入局。\n每重妖潮愈发凶险，每次顿悟择一神通。\n御剑、引雷、列阵、踏风——\n斩妖将者，渡劫证道。", 23, FxUtil.COL_INK_SOFT, FONT_BODY)
	desc.add_theme_constant_override("line_spacing", 7)
	v.add_child(desc)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	start_btn = _make_button("踏 入 山 门", true, Vector2(390, 86), 46)
	start_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	start_btn.pressed.connect(func() -> void:
		_click()
		start_pressed.emit())
	v.add_child(start_btn)

	var best_row := HBoxContainer.new()
	best_row.add_theme_constant_override("separation", 12)
	v.add_child(best_row)
	menu_best_label = _lbl("山门志 · 尚无记录", 21, FxUtil.COL_INK, FONT_BODY)
	best_row.add_child(menu_best_label)
	menu_best_stars = StarRow.new()
	menu_best_stars.total = 3
	menu_best_stars.custom_minimum_size = Vector2(96, 28)
	menu_best_stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	best_row.add_child(menu_best_stars)
	menu_runs_label = _lbl("", 18, FxUtil.COL_INK_SOFT, FONT_BODY)
	best_row.add_child(menu_runs_label)

	var ctrl := _lbl("WASD 移动　鼠标 瞄准　左键 剑气　Q 天雷诀　E 万剑归宗　空格 御风步　Esc 暂歇", 16, FxUtil.COL_INK_SOFT, FONT_BODY)
	ctrl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ctrl)

	# hero concept card (bottom-right)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _sb(Color(0.957, 0.925, 0.85, 0.94), FxUtil.COL_INK, 3, 10, true, 12))
	card.anchor_left = 1.0
	card.anchor_top = 1.0
	card.anchor_right = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = -452.0
	card.offset_top = -360.0
	card.offset_right = -40.0
	card.offset_bottom = -70.0
	menu_root.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 4)
	card.add_child(cv)
	var tr := TextureRect.new()
	tr.texture = FxUtil.tex(TEX_DIR + "hero_sheet.jpg")
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.custom_minimum_size = Vector2(364, 198)
	cv.add_child(tr)
	cv.add_child(_lbl("云逸 · 剑修", 30, FxUtil.COL_INK, FONT_BRUSH))
	cv.add_child(_lbl("手绘设定稿 → Blender 立体建模 · 七段骨骼动作", 15, FxUtil.COL_INK_SOFT, FONT_BODY))

	var foot := _lbl("Godot 4.8 · Blender 4.5 · GitHub 版本管理 · 技能特效素材 OpenGameArt CC0 · UI 借鉴 GamRef 成熟模式", 14, Color(FxUtil.COL_INK.r, FxUtil.COL_INK.g, FxUtil.COL_INK.b, 0.8), FONT_BODY)
	foot.anchor_left = 0.0
	foot.anchor_top = 1.0
	foot.anchor_right = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_left = 46.0
	foot.offset_top = -34.0
	foot.offset_right = -20.0
	foot.offset_bottom = -8.0
	menu_root.add_child(foot)


func show_menu(best: Dictionary) -> void:
	var lv: int = int(best.get("best_level", 0))
	if lv <= 0:
		menu_best_label.text = "山门志 · 尚无记录，静候有缘人"
	else:
		menu_best_label.text = "山门志 · 最高境界 %s" % Hero.REALMS[clampi(lv - 1, 0, Hero.REALMS.size() - 1)]
	menu_best_stars.set_filled(int(best.get("best_stars", 0)))
	var runs: int = int(best.get("runs", 0))
	menu_runs_label.text = "" if runs <= 0 else "· 入世 %d 次" % runs
	menu_root.visible = true
	menu_root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(menu_root, "modulate:a", 1.0, 0.45)


func hide_menu() -> void:
	if not menu_root.visible:
		return
	var tw := create_tween()
	tw.tween_property(menu_root, "modulate:a", 0.0, 0.22)
	tw.tween_callback(func() -> void: menu_root.visible = false)


# ===========================================================================
# HUD
# ===========================================================================
func _stat_row(parent: Node, ch_name: String) -> Label:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var nl := _lbl(ch_name, 19, FxUtil.COL_INK, FONT_BODY, 8, Color(0.96, 0.92, 0.83, 0.92))
	nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(nl)
	var vl := _lbl("0", 27, FxUtil.COL_INK, FONT_NUM, 8, Color(0.96, 0.92, 0.83, 0.92))
	row.add_child(vl)
	return vl


func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)
	_full(hud_root)
	hud_root.visible = false

	# ---------- top-left: player cluster ----------
	var tl := PanelContainer.new()
	tl.add_theme_stylebox_override("panel", _sb(Color(0.957, 0.925, 0.85, 0.94), FxUtil.COL_INK, 2, 12, true, 12))
	tl.position = Vector2(20, 16)
	tl.custom_minimum_size = Vector2(392, 0)
	hud_root.add_child(tl)
	var tlv := VBoxContainer.new()
	tlv.add_theme_constant_override("separation", 6)
	tl.add_child(tlv)
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 10)
	tlv.add_child(r1)
	var portrait := Panel.new()
	portrait.custom_minimum_size = Vector2(62, 62)
	portrait.add_theme_stylebox_override("panel", _sb(FxUtil.COL_VERMILION, FxUtil.COL_INK, 2, 31, false))
	r1.add_child(portrait)
	var pl := _lbl("逸", 40, Color("fff4dd"), FONT_BRUSH)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portrait.add_child(pl)
	pl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 3)
	r1.add_child(rv)
	var trow := HBoxContainer.new()
	rv.add_child(trow)
	hud_realm = _lbl("炼气一层", 30, FxUtil.COL_INK, FONT_BRUSH)
	trow.add_child(hud_realm)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(sp)
	hud_level = _lbl("Lv.1", 22, FxUtil.COL_VERMILION, FONT_NUM)
	hud_level.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trow.add_child(hud_level)
	hud_xp = ProgressBar.new()
	hud_xp.show_percentage = false
	hud_xp.custom_minimum_size = Vector2(0, 15)
	hud_xp.min_value = 0.0
	hud_xp.max_value = 1.0
	hud_xp.step = 0.001
	hud_xp.value = 0.0
	hud_xp.add_theme_stylebox_override("background", _bar_bg(Color("d9ccb2")))
	hud_xp.add_theme_stylebox_override("fill", _bar_fill(FxUtil.COL_JADE))
	rv.add_child(hud_xp)
	hud_xp_text = _lbl("修为 0 / 8", 14, FxUtil.COL_INK_SOFT, FONT_BODY)
	rv.add_child(hud_xp_text)

	# hp bar
	var hp_bg := Panel.new()
	hp_bg.custom_minimum_size = Vector2(0, 26)
	hp_bg.add_theme_stylebox_override("panel", _sb(Color("d9ccb2"), FxUtil.COL_INK, 2, 8, false))
	tlv.add_child(hp_bg)
	hud_hp_fill = ColorRect.new()
	hud_hp_fill.color = FxUtil.COL_HP
	hud_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(hud_hp_fill)
	hud_hp_fill.anchor_left = 0.0
	hud_hp_fill.anchor_top = 0.0
	hud_hp_fill.anchor_right = 1.0
	hud_hp_fill.anchor_bottom = 1.0
	hud_hp_fill.offset_left = 2.0
	hud_hp_fill.offset_top = 2.0
	hud_hp_fill.offset_right = -2.0
	hud_hp_fill.offset_bottom = -2.0
	hud_hp_label = _lbl("气血 100 / 100", 17, Color("fff6e6"), FONT_BODY, 6, Color(0.13, 0.1, 0.08, 0.95))
	hud_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_bg.add_child(hud_hp_label)
	hud_hp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# shield row (hidden until 金钟罩 acquired)
	hud_shield_wrap = VBoxContainer.new()
	hud_shield_wrap.add_theme_constant_override("separation", 2)
	tlv.add_child(hud_shield_wrap)
	var srow := HBoxContainer.new()
	hud_shield_wrap.add_child(srow)
	hud_shield_label = _lbl("金钟护盾 0 / 0", 14, FxUtil.COL_JADE, FONT_BODY)
	srow.add_child(hud_shield_label)
	var sbg := Panel.new()
	sbg.custom_minimum_size = Vector2(0, 8)
	sbg.add_theme_stylebox_override("panel", _sb(Color("d9ccb2"), FxUtil.COL_INK, 1, 4, false))
	hud_shield_wrap.add_child(sbg)
	hud_shield_fill = ColorRect.new()
	hud_shield_fill.color = Color("3fa98f")
	sbg.add_child(hud_shield_fill)
	hud_shield_fill.anchor_left = 0.0
	hud_shield_fill.anchor_top = 0.0
	hud_shield_fill.anchor_right = 1.0
	hud_shield_fill.anchor_bottom = 1.0
	hud_shield_fill.offset_left = 1.0
	hud_shield_fill.offset_top = 1.0
	hud_shield_fill.offset_right = -1.0
	hud_shield_fill.offset_bottom = -1.0
	hud_shield_wrap.visible = false

	# ---------- top-center: wave + boss ----------
	var tc := VBoxContainer.new()
	tc.anchor_left = 0.5
	tc.anchor_right = 0.5
	tc.anchor_top = 0.0
	tc.offset_left = -380.0
	tc.offset_right = 380.0
	tc.offset_top = 14.0
	tc.add_theme_constant_override("separation", 2)
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(tc)
	hud_wave_title = _lbl("第一重 · 妖潮初现", 40, FxUtil.COL_INK, FONT_BRUSH, 10, Color(0.96, 0.92, 0.83, 0.9))
	hud_wave_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc.add_child(hud_wave_title)
	hud_wave_sub = _lbl("余妖 0", 20, FxUtil.COL_INK_SOFT, FONT_BODY, 6, Color(0.96, 0.92, 0.83, 0.86))
	hud_wave_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc.add_child(hud_wave_sub)
	hud_boss_box = VBoxContainer.new()
	hud_boss_box.add_theme_constant_override("separation", 2)
	hud_boss_box.visible = false
	tc.add_child(hud_boss_box)
	hud_boss_name = _lbl("墨甲妖将", 30, Color("8f2318"), FONT_BRUSH, 8, Color(0.97, 0.93, 0.84, 0.92))
	hud_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_boss_box.add_child(hud_boss_name)
	var bbg := Panel.new()
	bbg.custom_minimum_size = Vector2(436, 22)
	bbg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bbg.add_theme_stylebox_override("panel", _sb(Color("d9ccb2"), FxUtil.COL_INK, 2, 8, false))
	hud_boss_box.add_child(bbg)
	hud_boss_fill = ColorRect.new()
	hud_boss_fill.color = Color("b83a2c")
	bbg.add_child(hud_boss_fill)
	hud_boss_fill.anchor_left = 0.0
	hud_boss_fill.anchor_top = 0.0
	hud_boss_fill.anchor_right = 1.0
	hud_boss_fill.anchor_bottom = 1.0
	hud_boss_fill.offset_left = 2.0
	hud_boss_fill.offset_top = 2.0
	hud_boss_fill.offset_right = -2.0
	hud_boss_fill.offset_bottom = -2.0
	for frac in [0.34, 0.67]:
		var tick := ColorRect.new()
		tick.color = Color(0.1, 0.09, 0.1, 0.55)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bbg.add_child(tick)
		tick.anchor_top = 0.0
		tick.anchor_bottom = 1.0
		tick.anchor_left = frac
		tick.anchor_right = frac
		tick.offset_left = -1.0
		tick.offset_right = 1.0
		tick.offset_top = 2.0
		tick.offset_bottom = -2.0
	hud_boss_phase = _lbl("", 17, Color("8f2318"), FONT_BODY, 6, Color(0.97, 0.93, 0.84, 0.92))
	hud_boss_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_boss_box.add_child(hud_boss_phase)

	# ---------- top-right: run stats ----------
	var tr := VBoxContainer.new()
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.anchor_top = 0.0
	tr.offset_left = -292.0
	tr.offset_right = -22.0
	tr.offset_top = 18.0
	tr.add_theme_constant_override("separation", 4)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(tr)
	hud_time = _stat_row(tr, "用时")
	hud_kills = _stat_row(tr, "斩妖")
	hud_combo = _stat_row(tr, "灵韵")
	hud_combo.add_theme_color_override("font_color", Color("a8741f"))

	# ---------- bottom-center: skill bar ----------
	var sb := HBoxContainer.new()
	sb.anchor_left = 0.5
	sb.anchor_right = 0.5
	sb.anchor_top = 1.0
	sb.anchor_bottom = 1.0
	sb.offset_left = -320.0
	sb.offset_right = 320.0
	sb.offset_top = -138.0
	sb.offset_bottom = -20.0
	sb.alignment = BoxContainer.ALIGNMENT_CENTER
	sb.add_theme_constant_override("separation", 18)
	sb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(sb)
	var defs := [
		["剑", "左键 · 剑气", FxUtil.COL_INK],
		["雷", "Q · 天雷", Color("9a6a1e")],
		["阵", "E · 剑阵", FxUtil.COL_JADE],
		["风", "空格 · 御风", Color("2f6f8c")],
	]
	for df in defs:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(96, 112)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sb.add_child(slot)
		var pnl := Panel.new()
		pnl.add_theme_stylebox_override("panel", _sb(Color(0.957, 0.925, 0.85, 0.94), FxUtil.COL_INK, 3, 12, true))
		pnl.position = Vector2(0, 0)
		pnl.size = Vector2(96, 96)
		pnl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(pnl)
		var glyph := _lbl(df[0], 50, df[2], FONT_BRUSH)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glyph.position = Vector2(0, 0)
		glyph.size = Vector2(96, 86)
		pnl.add_child(glyph)
		var cd_rect := ColorRect.new()
		cd_rect.color = Color(0.1, 0.09, 0.12, 0.66)
		cd_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pnl.add_child(cd_rect)
		cd_rect.anchor_left = 0.0
		cd_rect.anchor_right = 1.0
		cd_rect.anchor_top = 1.0
		cd_rect.anchor_bottom = 1.0
		cd_rect.offset_left = 0.0
		cd_rect.offset_right = 0.0
		cd_rect.offset_top = 0.0
		cd_rect.offset_bottom = 0.0
		cd_rect.visible = false
		var cd_label := _lbl("", 32, Color("fff4dd"), FONT_NUM, 8, Color(0.1, 0.09, 0.1, 0.95))
		cd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cd_label.position = Vector2(0, 0)
		cd_label.size = Vector2(96, 96)
		cd_label.visible = false
		pnl.add_child(cd_label)
		var key := _lbl(df[1], 15, FxUtil.COL_INK_SOFT, FONT_BODY, 6, Color(0.96, 0.92, 0.83, 0.9))
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.position = Vector2(-22, 97)
		key.size = Vector2(140, 20)
		slot.add_child(key)
		skill_slots.append({"cd_rect": cd_rect, "cd_label": cd_label, "panel": pnl})

	hint_label = _lbl("WASD 移动 · 左键 剑气 · Q 天雷诀 · E 剑阵 · 空格 御风 · Esc 暂歇", 15, FxUtil.COL_INK_SOFT, FONT_BODY, 6, Color(0.96, 0.92, 0.83, 0.86))
	hint_label.anchor_left = 0.0
	hint_label.anchor_top = 1.0
	hint_label.anchor_right = 0.6
	hint_label.anchor_bottom = 1.0
	hint_label.offset_left = 24.0
	hint_label.offset_top = -38.0
	hint_label.offset_right = 640.0
	hint_label.offset_bottom = -12.0
	hud_root.add_child(hint_label)


func update_hud(d: Dictionary) -> void:
	if not hud_root.visible:
		return
	hud_realm.text = str(d.get("realm", ""))
	hud_level.text = "Lv.%d" % int(d.get("level", 1))
	hud_xp.value = clampf(float(d.get("xp_ratio", 0.0)), 0.0, 1.0)
	hud_xp_text.text = str(d.get("xp_text", ""))
	var ratio: float = clampf(float(d.get("hp", 0.0)) / maxf(1.0, float(d.get("hp_max", 1.0))), 0.0, 1.0)
	hud_hp_fill.anchor_right = ratio
	hud_hp_label.text = "气血 %d / %d" % [int(ceil(float(d.get("hp", 0.0)))), int(round(float(d.get("hp_max", 0.0))))]
	var sm: float = float(d.get("shield_max", 0.0))
	if sm > 0.0:
		hud_shield_wrap.visible = true
		hud_shield_label.text = "金钟护盾 %d / %d" % [int(ceil(float(d.get("shield", 0.0)))), int(sm)]
		hud_shield_fill.anchor_right = clampf(float(d.get("shield", 0.0)) / sm, 0.0, 1.0)
	else:
		hud_shield_wrap.visible = false
	hud_wave_title.text = str(d.get("wave_title", ""))
	hud_wave_sub.text = str(d.get("wave_sub", ""))
	var boss_on: bool = bool(d.get("boss_on", false))
	hud_boss_box.visible = boss_on
	if boss_on:
		hud_boss_name.text = str(d.get("boss_name", ""))
		hud_boss_fill.anchor_right = clampf(float(d.get("boss_hp", 0.0)) / maxf(1.0, float(d.get("boss_max", 1.0))), 0.0, 1.0)
		hud_boss_phase.text = str(d.get("boss_phase", ""))
	var secs: int = int(d.get("time", 0.0))
	hud_time.text = "%02d:%02d" % [secs / 60, secs % 60]
	hud_kills.text = str(int(d.get("kills", 0)))
	hud_combo.text = "×%d" % int(d.get("combo", 0))
	var cds: Array = d.get("cds", [])
	for i in mini(cds.size(), skill_slots.size()):
		var c: Dictionary = cds[i]
		var r: float = clampf(float(c.get("ratio", 0.0)), 0.0, 1.0)
		var slot: Dictionary = skill_slots[i]
		var rect: ColorRect = slot["cd_rect"]
		var lbl: Label = slot["cd_label"]
		if r > 0.02:
			rect.visible = true
			rect.anchor_top = 1.0 - r
			lbl.visible = true
			lbl.text = str(c.get("text", ""))
		else:
			rect.visible = false
			lbl.visible = false


func show_hud() -> void:
	hud_root.visible = true
	hud_root.modulate.a = 1.0


func hide_hud() -> void:
	hud_root.visible = false


# ===========================================================================
# BANNER + FLASH
# ===========================================================================
func _build_banner() -> void:
	banner_box = VBoxContainer.new()
	banner_box.anchor_left = 0.0
	banner_box.anchor_right = 1.0
	banner_box.anchor_top = 0.5
	banner_box.anchor_bottom = 0.5
	banner_box.offset_top = -152.0
	banner_box.offset_bottom = -8.0
	banner_box.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_box.add_theme_constant_override("separation", 0)
	banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_box.modulate.a = 0.0
	add_child(banner_box)
	banner_title = _lbl("", 78, FxUtil.COL_INK, FONT_BRUSH, 16, Color(0.965, 0.93, 0.85, 0.96))
	banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_box.add_child(banner_title)
	banner_sub = _lbl("", 28, FxUtil.COL_VERMILION, FONT_BRUSH, 10, Color(0.965, 0.93, 0.85, 0.96))
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_box.add_child(banner_sub)


func banner(title: String, sub: String = "", hold: float = 1.5) -> void:
	banner_title.text = title
	banner_sub.text = sub
	banner_sub.visible = sub != ""
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	banner_box.pivot_offset = banner_box.size * 0.5
	banner_box.modulate.a = 0.0
	banner_box.scale = Vector2(0.9, 0.9)
	_banner_tween = create_tween()
	_banner_tween.set_parallel(true)
	_banner_tween.tween_property(banner_box, "modulate:a", 1.0, 0.2)
	_banner_tween.tween_property(banner_box, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.chain().tween_interval(hold)
	_banner_tween.chain().tween_property(banner_box, "modulate:a", 0.0, 0.42)


func _build_flash() -> void:
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash_rect)
	_full(flash_rect)


func flash(color: Color = Color(1, 1, 1), peak: float = 0.5, dur: float = 0.3) -> void:
	flash_rect.color = Color(color.r, color.g, color.b, 0.0)
	var tw := flash_rect.create_tween()
	tw.tween_property(flash_rect, "color:a", peak, maxf(0.03, dur * 0.22))
	tw.tween_property(flash_rect, "color:a", 0.0, maxf(0.05, dur * 0.78))


func set_danger(v: float) -> void:
	danger_target = clampf(v, 0.0, 1.0)


# ===========================================================================
# LEVEL-UP DRAFT (三选一神通)
# ===========================================================================
func _build_draft() -> void:
	draft_root = Control.new()
	draft_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(draft_root)
	_full(draft_root)
	draft_root.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.06, 0.08, 0.66)
	draft_root.add_child(dim)
	_full(dim)
	var center := CenterContainer.new()
	draft_root.add_child(center)
	_full(center)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	center.add_child(dv)
	var t := _lbl("顿 悟", 88, Color("ffe9b8"), FONT_BRUSH, 18, Color(0.13, 0.11, 0.09, 0.96))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dv.add_child(t)
	var sub := _lbl("择一神通，以证长生", 28, Color("f0e6d0"), FONT_BRUSH, 8, Color(0.1, 0.09, 0.09, 0.92))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dv.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	dv.add_child(gap)
	draft_row = HBoxContainer.new()
	draft_row.alignment = BoxContainer.ALIGNMENT_CENTER
	draft_row.add_theme_constant_override("separation", 26)
	dv.add_child(draft_row)
	var hint := _lbl("按 1 / 2 / 3 或点击卡牌选择　·　卡牌等级越高，神通越强", 18, Color(0.95, 0.9, 0.82, 0.82), FONT_BODY, 6, Color(0.08, 0.07, 0.08, 0.85))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dv.add_child(hint)


func _build_draft_card(i: int, card: Dictionary) -> Button:
	var rcol: Color = card.get("color", FxUtil.COL_INK_SOFT)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(332, 420)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", _sb(Color(0.957, 0.925, 0.85, 0.98), rcol, 3, 14, true, 0))
	b.add_theme_stylebox_override("hover", _sb(Color("fff8e9"), rcol, 4, 14, true, 0))
	b.add_theme_stylebox_override("pressed", _sb(Color("eadcc2"), rcol, 4, 14, false, 0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var mm := MarginContainer.new()
	mm.add_theme_constant_override("margin_left", 24)
	mm.add_theme_constant_override("margin_right", 24)
	mm.add_theme_constant_override("margin_top", 18)
	mm.add_theme_constant_override("margin_bottom", 16)
	mm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(mm)
	mm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mm.add_child(v)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top)
	var seal := PanelContainer.new()
	seal.custom_minimum_size = Vector2(44, 44)
	seal.add_theme_stylebox_override("panel", _sb(rcol, rcol, 1, 5, false, 0))
	top.add_child(seal)
	var sl := _lbl(str(card.get("rarity_char", "凡")), 26, Color("fff4dd"), FONT_BRUSH)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(sl)
	var rl := _lbl("%s · %s" % [str(card.get("rarity_name", "凡品")), str(card.get("level_text", ""))], 18, rcol, FONT_BODY)
	rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(rl)

	var glyph := _lbl(str(card.get("glyph", "道")), 92, rcol, FONT_BRUSH)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(glyph)
	var nm := _lbl(str(card.get("name", "")), 46, FxUtil.COL_INK, FONT_BRUSH)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nm)
	var div := ColorRect.new()
	div.color = Color(rcol.r, rcol.g, rcol.b, 0.5)
	div.custom_minimum_size = Vector2(0, 2)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(div)
	var desc := _lbl(str(card.get("desc", "")), 22, FxUtil.COL_INK_SOFT, FONT_BODY)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.custom_minimum_size = Vector2(280, 92)
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(desc)
	var hint := _lbl("〔 %d 〕 领悟" % (i + 1), 21, rcol, FONT_BRUSH)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)

	b.pivot_offset = Vector2(166, 210)
	b.mouse_entered.connect(func() -> void:
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.045, 1.045), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	b.mouse_exited.connect(func() -> void:
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.12))
	b.pressed.connect(func() -> void:
		_click()
		card_chosen.emit(i))
	return b


func show_draft(cards: Array) -> void:
	for ch in draft_row.get_children():
		ch.queue_free()
	draft_root.visible = true
	for i in cards.size():
		var btn := _build_draft_card(i, cards[i])
		btn.scale = Vector2(0.86, 0.86)
		btn.modulate.a = 0.0
		draft_row.add_child(btn)
		var tw := btn.create_tween()
		tw.set_parallel(true)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.24).set_delay(0.06 * float(i)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "modulate:a", 1.0, 0.2).set_delay(0.06 * float(i))


func hide_draft() -> void:
	draft_root.visible = false


# ===========================================================================
# PAUSE
# ===========================================================================
func _build_pause() -> void:
	pause_root = Control.new()
	pause_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pause_root)
	_full(pause_root)
	pause_root.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.06, 0.08, 0.62)
	pause_root.add_child(dim)
	_full(dim)
	var center := CenterContainer.new()
	pause_root.add_child(center)
	_full(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _sb(Color(0.957, 0.925, 0.85, 0.98), FxUtil.COL_INK, 4, 14, true, 30))
	panel.custom_minimum_size = Vector2(480, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var t := _lbl("暂 歇", 76, FxUtil.COL_INK, FONT_BRUSH)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := _lbl("山风未止，道心且定。", 22, FxUtil.COL_INK_SOFT, FONT_BODY)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var b1 := _make_button("继续修行", true, Vector2(360, 68), 36)
	b1.pressed.connect(func() -> void:
		_click()
		resume_pressed.emit())
	v.add_child(b1)
	var b2 := _make_button("重新入世", false, Vector2(360, 58), 30)
	b2.pressed.connect(func() -> void:
		_click()
		restart_pressed.emit())
	v.add_child(b2)
	var b3 := _make_button("返回山门", false, Vector2(360, 58), 30)
	b3.pressed.connect(func() -> void:
		_click()
		menu_pressed.emit())
	v.add_child(b3)
	var ctrl := _lbl("WASD 移动 · 鼠标瞄准 · 左键 剑气 · Q 天雷诀 · E 万剑归宗 · 空格 御风步", 15, FxUtil.COL_INK_SOFT, FONT_BODY)
	ctrl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctrl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ctrl)


func show_pause() -> void:
	pause_root.visible = true
	pause_root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(pause_root, "modulate:a", 1.0, 0.15)


func hide_pause() -> void:
	pause_root.visible = false


# ===========================================================================
# RESULT
# ===========================================================================
func _stat_line(k: String, v: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var kl := _lbl(k, 24, FxUtil.COL_INK_SOFT, FONT_BODY)
	row.add_child(kl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	var vl := _lbl(v, 24, FxUtil.COL_INK, FONT_BODY)
	row.add_child(vl)
	return row


func _build_result() -> void:
	result_root = Control.new()
	result_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(result_root)
	_full(result_root)
	result_root.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.06, 0.08, 0.66)
	result_root.add_child(dim)
	_full(dim)
	var center := CenterContainer.new()
	result_root.add_child(center)
	_full(center)
	result_panel = PanelContainer.new()
	result_panel.add_theme_stylebox_override("panel", _sb(Color(0.957, 0.925, 0.85, 0.985), FxUtil.COL_INK, 4, 16, true, 28))
	result_panel.custom_minimum_size = Vector2(760, 600)
	center.add_child(result_panel)
	result_panel.pivot_offset = Vector2(380, 300)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	result_panel.add_child(v)
	result_title = _lbl("渡劫成功", 88, Color("8f2318"), FONT_BRUSH)
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(result_title)
	result_sub = _lbl("", 22, FxUtil.COL_INK_SOFT, FONT_BODY)
	result_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(result_sub)
	result_stars = StarRow.new()
	result_stars.total = 3
	result_stars.custom_minimum_size = Vector2(340, 72)
	result_stars.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(result_stars)
	result_rating = _lbl("", 42, FxUtil.COL_GOLD, FONT_BRUSH)
	result_rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(result_rating)
	var div := ColorRect.new()
	div.color = Color(FxUtil.COL_INK.r, FxUtil.COL_INK.g, FxUtil.COL_INK.b, 0.6)
	div.custom_minimum_size = Vector2(0, 2)
	v.add_child(div)
	result_stats = VBoxContainer.new()
	result_stats.add_theme_constant_override("separation", 4)
	v.add_child(result_stats)
	result_best = _lbl("", 28, FxUtil.COL_VERMILION, FONT_BRUSH)
	result_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(result_best)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	v.add_child(gap)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 24)
	v.add_child(btns)
	var b_retry := _make_button("再入轮回", true, Vector2(320, 74), 40)
	b_retry.pressed.connect(func() -> void:
		_click()
		restart_pressed.emit())
	btns.add_child(b_retry)
	var b_menu := _make_button("返回山门", false, Vector2(230, 60), 30)
	b_menu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b_menu.pressed.connect(func() -> void:
		_click()
		menu_pressed.emit())
	btns.add_child(b_menu)


func show_result(data: Dictionary) -> void:
	var win: bool = bool(data.get("win", false))
	result_title.text = "渡劫成功" if win else "身陨道消"
	result_title.add_theme_color_override("font_color", Color("8f2318") if win else FxUtil.COL_INK)
	result_sub.text = str(data.get("sub", ""))
	result_rating.text = str(data.get("rating", ""))
	result_rating.add_theme_color_override("font_color", FxUtil.COL_GOLD if win else FxUtil.COL_INK_SOFT)
	result_stars.set_filled(0)
	for ch in result_stats.get_children():
		ch.queue_free()
	var rows: Array = data.get("stats", [])
	for row in rows:
		result_stats.add_child(_stat_line(str(row[0]), str(row[1])))
	result_best.text = str(data.get("new_best", ""))
	result_root.visible = true
	result_root.modulate.a = 0.0
	result_panel.scale = Vector2(0.9, 0.9)
	var tw := result_root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(result_root, "modulate:a", 1.0, 0.2)
	tw.tween_property(result_panel, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var stars_n: int = int(data.get("stars", 0))
	var star_t := result_stars.create_tween()
	star_t.tween_interval(0.3)
	star_t.tween_method(func(v: float) -> void: result_stars.set_filled(int(round(v))), 0.0, float(stars_n), 0.9)


func hide_result() -> void:
	result_root.visible = false
