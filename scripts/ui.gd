extends CanvasLayer
class_name GameUI
## Dark-fantasy UI layer (仙侠版《哈迪斯》 UI): 夜色卷轴菜单 / 山门枢纽 HUD / 对话·剧情·修炼·炼器 面板 /
## 战斗 HUD / 三选一神通 / 暂歇 / 结算. Owns the cinematic post-process shader (layer 10):
## cold-shadow & warm-highlight grade, contrast S-curve, chromatic fringe, film grain, heavy vignette, danger edge.

signal start_pressed
signal restart_pressed
signal menu_pressed
signal resume_pressed
signal title_pressed
signal card_chosen(index: int)
signal sound_requested(sound_name: String)
signal dialog_choice(id: String)
signal skin_pressed
var skin_btn: Button = null
var menu_hero_name: Label = null
var menu_hero_desc: Label = null

const FONT_BRUSH := preload("res://assets/fonts/MaShanZheng-Regular.ttf")
const FONT_BODY := preload("res://assets/fonts/ZCOOLXiaoWei-Regular.ttf")
const FONT_NUM := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const TEX_DIR := "res://assets/textures/"
const OrbScript = preload("res://scripts/ui_orb.gd")
const MinimapScript = preload("res://scripts/ui_minimap.gd")

const C_PANEL := Color(0.058, 0.050, 0.086, 0.92)
const C_PANEL_SOLID := Color(0.072, 0.064, 0.108, 0.985)
const C_CARD := Color(0.090, 0.080, 0.125, 0.985)
const C_EDGE := Color("8a6a34")
const C_EDGE_HI := Color("e0b25a")
const C_TEXT := Color("efe3c8")
const C_TEXT_DIM := Color("a89c86")
const C_CRIMSON := Color("b6352c")
const C_CRIMSON_HI := Color("e05545")
const C_GOLD := Color("e4b763")
const C_OUTLINE := Color(0.03, 0.025, 0.05, 0.95)

const POST_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D grain_tex : repeat_enable, filter_linear;
uniform float grain_strength : hint_range(0.0, 0.3) = 0.06;
uniform float vignette : hint_range(0.0, 1.0) = 0.64;
uniform float danger : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	float ca = 0.0014 + 0.0018 * dot(d, d);
	vec3 col;
	col.r = texture(screen_tex, uv + d * ca).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - d * ca).b;
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, col * vec3(0.86, 0.90, 1.14) + vec3(0.010, 0.008, 0.024), (1.0 - smoothstep(0.0, 0.30, l)) * 0.62);
	col = mix(col, col * vec3(1.14, 1.02, 0.84), smoothstep(0.48, 1.0, l) * 0.46);
	col = clamp(col, 0.0, 1.0);
	col = (col * col * (3.0 - 2.0 * col) * 0.28 + col * 0.72) * 0.95;
	float l2 = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l2), col, 1.06);
	float g = texture(grain_tex, uv * vec2(5.0, 2.8)).r - 0.5;
	col += g * grain_strength;
	float v = smoothstep(0.28, 0.86, length(d * vec2(1.0, 0.84)));
	col *= mix(1.0, 0.30, v * vignette);
	float edge = smoothstep(0.24, 0.66, length(d * vec2(1.0, 0.85)));
	col = mix(col, vec3(0.74, 0.07, 0.05), edge * danger * 0.62);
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
# ---- P2 impact frame（顿帧定格：全屏黑白反相 + 径向速度线，持续 1–3 帧）----
const IMPACT_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(screen_tex, uv).rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float inv = clamp(1.0 - smoothstep(0.35, 0.72, l), 0.0, 1.0);
	vec3 mono = vec3(inv);
	vec2 p = uv - vec2(0.5);
	float r = length(p * vec2(1.0, 0.78));
	float a = atan(p.y, p.x);
	float lines = smoothstep(0.55, 1.0, sin(a * 46.0 + sin(r * 9.0) * 2.0)) * smoothstep(0.16, 0.62, r);
	vec3 col = mix(c, mono, 0.85 * strength);
	col += vec3(0.9, 0.82, 0.65) * lines * 0.45 * strength;
	COLOR = vec4(col, 1.0);
}
"""
var impact_layer: CanvasLayer
var impact_rect: ColorRect
var impact_mat: ShaderMaterial
var impact_t := 0.0
var impact_dur := 0.05

# ---- menu ----
var menu_root: Control
var menu_bg: TextureRect
var menu_best_label: Label
var menu_best_stars: StarRow
var menu_runs_label: Label
var start_btn: Button

# ---- hub HUD ----
var hub_root: Control
var hub_name_lbl: Label = null
var hub_hint_lbl: Label = null
var hub_cult_label: Label
var hub_lingshi_label: Label
var hub_stats_label: Label
var hub_relic_label: Label
var hub_goal_label: Label
var hub_equip_labels: Array = []
var hub_hp_fill: ColorRect
var hub_hp_label: Label
var prompt_panel: PanelContainer
var prompt_label: Label

# ---- dialog ----
var dialog_root: Control
var dialog_panel: PanelContainer
var dialog_title: Label
var dialog_sub: Label
var dialog_lines: VBoxContainer
var dialog_buttons: GridContainer
var dialog_txt_scroll: ScrollContainer = null
var dialog_btn_scroll: ScrollContainer = null
var dialog_body_h: HBoxContainer = null
var p9_box: Control = null
var p9_orb_hp = null
var p9_orb_mp = null
var p9_minimap = null
var p9_map_title: Label = null
var p9_loot_label: RichTextLabel = null
var p9_power_label: Label = null
var p9_slots: Array = []
var p9_legacy_sb: Node = null
var p9_legacy_hp: Node = null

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
var hud_pet_label: Label

# ---- banner ----
var banner_box: VBoxContainer
var banner_title: Label
var banner_sub: Label
var _banner_tween: Tween

# ---- draft ----
var draft_root: Control
var draft_row: HBoxContainer
var draft_title: Label
var draft_sub: Label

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
	_build_hub_hud()
	_build_prompt()
	_build_dialog()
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
	if prompt_panel != null and prompt_panel.visible:
		prompt_panel.modulate.a = 0.82 + 0.18 * sin(pulse_t * 6.0)
	if impact_t > 0.0:
		impact_t = maxf(0.0, impact_t - dt)
		var s: float = clampf(impact_t / maxf(0.01, impact_dur), 0.0, 1.0)
		impact_mat.set_shader_parameter("strength", s)
		if impact_t <= 0.0:
			impact_rect.visible = false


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
		s.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
		s.shadow_size = 14
		s.shadow_offset = Vector2(0, 5)
	if pad > 0:
		s.set_content_margin_all(pad)
	return s


func _bar_bg(bg: Color = Color(0.035, 0.030, 0.055, 0.95)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = Color(C_EDGE.r, C_EDGE.g, C_EDGE.b, 0.85)
	s.set_border_width_all(1)
	s.set_corner_radius_all(6)
	return s


func _bar_fill(bg: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(6)
	return s


func _lbl(text: String, fs: int, color: Color, font: Font = null, outline: int = 0, outline_color: Color = C_OUTLINE) -> Label:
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
	p.custom_minimum_size = Vector2(58, 0)
	p.add_theme_stylebox_override("panel", _sb(bg, C_EDGE_HI, 2, 5, false, 4))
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
		b.add_theme_stylebox_override("normal", _sb(Color("9c2a22"), C_EDGE_HI, 2, 10, true, 6))
		b.add_theme_stylebox_override("hover", _sb(Color("c64232"), Color("ffd98a"), 3, 10, true, 6))
		b.add_theme_stylebox_override("pressed", _sb(Color("7a1f19"), C_EDGE_HI, 2, 10, false, 6))
		b.add_theme_color_override("font_color", Color("fff3dc"))
		b.add_theme_color_override("font_hover_color", Color("ffffff"))
		b.add_theme_color_override("font_pressed_color", Color("f0dcb8"))
		b.add_theme_color_override("font_disabled_color", Color(0.55, 0.50, 0.45))
	else:
		b.add_theme_stylebox_override("normal", _sb(Color(0.105, 0.092, 0.145, 0.96), Color(0.42, 0.36, 0.26), 2, 10, true, 6))
		b.add_theme_stylebox_override("hover", _sb(Color(0.16, 0.135, 0.20, 0.98), C_EDGE_HI, 2, 10, true, 6))
		b.add_theme_stylebox_override("pressed", _sb(Color(0.075, 0.065, 0.11, 0.98), C_EDGE, 2, 10, false, 6))
		b.add_theme_color_override("font_color", C_TEXT)
		b.add_theme_color_override("font_hover_color", C_GOLD)
		b.add_theme_color_override("font_pressed_color", C_TEXT_DIM)
		b.add_theme_color_override("font_disabled_color", Color(0.45, 0.42, 0.38))
		b.add_theme_stylebox_override("disabled", _sb(Color(0.07, 0.062, 0.095, 0.9), Color(0.24, 0.21, 0.17), 2, 10, false, 6))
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
	post_mat.set_shader_parameter("grain_strength", 0.065)
	post_mat.set_shader_parameter("vignette", 0.64)
	rect.material = post_mat
	fx_layer.add_child(rect)
	_full(rect)


# ===========================================================================
# MENU (夜色卷轴)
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

	# 夜色罩染：把旧宣纸插画压成暗夜山门
	var wash := ColorRect.new()
	wash.color = Color(0.035, 0.028, 0.075, 0.60)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(wash)
	_full(wash)
	var wash2 := ColorRect.new()
	wash2.color = Color(0.32, 0.06, 0.05, 0.10)
	wash2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_root.add_child(wash2)
	_full(wash2)

	# left dark scroll
	var scroll := PanelContainer.new()
	scroll.add_theme_stylebox_override("panel", _sb(C_PANEL, C_EDGE, 3, 14, true, 26))
	scroll.anchor_left = 0.0
	scroll.anchor_top = 0.0
	scroll.anchor_right = 0.0
	scroll.anchor_bottom = 1.0
	scroll.offset_left = 44.0
	scroll.offset_top = 38.0
	scroll.offset_right = 676.0
	scroll.offset_bottom = -42.0
	menu_root.add_child(scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	scroll.add_child(v)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 18)
	v.add_child(title_row)
	var title := _lbl("墨仙途", 148, C_TEXT, FONT_BRUSH, 10, Color(0.35, 0.06, 0.05, 0.9))
	title_row.add_child(title)
	var seal_col := VBoxContainer.new()
	seal_col.add_theme_constant_override("separation", 8)
	seal_col.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_child(seal_col)
	seal_col.add_child(_seal("仙\n侠", C_CRIMSON, 38))
	seal_col.add_child(_seal("复\n仇", Color("33427a"), 28))

	var sub := _lbl("中国仙侠 · 暗夜地牢肉鸽 · 手绘写实 2.5D · 45° 斜俯视 · 一剑雪仇", 26, C_CRIMSON_HI, FONT_BRUSH)
	v.add_child(sub)
	var div := ColorRect.new()
	div.color = Color(C_EDGE_HI.r, C_EDGE_HI.g, C_EDGE_HI.b, 0.6)
	div.custom_minimum_size = Vector2(0, 3)
	v.add_child(div)
	var desc := _lbl("十年前血夜，血蚀魔宗灭青云剑宗满门三百一十七口；\n师父燃魂封山，将年幼的云逸送下山去。\n十年后云逸归来——山门空寂，剑冢犹寒，师魂犹在。\n在山门打坐修炼、铸剑炉炼器，再踏传送阵直入妖渊，\n斩墨甲妖将，向墨渊讨还这笔血债。", 22, Color(0.86, 0.80, 0.68), FONT_BODY)
	desc.add_theme_constant_override("line_spacing", 6)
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

	skin_btn = _make_button("主 角 换 装 · 云逸", false, Vector2(390, 56), 26)
	skin_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	skin_btn.tooltip_text = "在「云逸 · 暗夜剑修」与《九泉引灯录》「晏昭 · 执灯人」之间切换主角模型（动作/打击/特效共用同一套骨骼动作库）"
	skin_btn.pressed.connect(func() -> void:
		_click()
		skin_pressed.emit())
	v.add_child(skin_btn)

	var best_row := HBoxContainer.new()
	best_row.add_theme_constant_override("separation", 12)
	v.add_child(best_row)
	menu_best_label = _lbl("山门志 · 尚无记录", 21, C_TEXT, FONT_BODY)
	best_row.add_child(menu_best_label)
	menu_best_stars = StarRow.new()
	menu_best_stars.total = 3
	menu_best_stars.custom_minimum_size = Vector2(96, 28)
	menu_best_stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	best_row.add_child(menu_best_stars)
	menu_runs_label = _lbl("", 18, C_TEXT_DIM, FONT_BODY)
	best_row.add_child(menu_runs_label)

	var ctrl := _lbl("山门：WASD 闲逛 · F 交互　｜　战斗：WASD 移动 · 鼠标瞄准 · 左键 拳脚三连（攒剑意）· 剑意满按 R / 右键 拔剑出鞘 · 出鞘后左键 剑三连 · Q 天雷诀 · E 万剑归宗 · 空格 御风步 · Shift 重击 · C 格挡 · Esc 暂歇", 15, C_TEXT_DIM, FONT_BODY)
	ctrl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctrl.custom_minimum_size = Vector2(560, 0)
	v.add_child(ctrl)

	# hero card (bottom-right)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _sb(C_PANEL, C_EDGE, 3, 10, true, 12))
	card.anchor_left = 1.0
	card.anchor_top = 1.0
	card.anchor_right = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = -452.0
	card.offset_top = -372.0
	card.offset_right = -40.0
	card.offset_bottom = -62.0
	menu_root.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 4)
	card.add_child(cv)
	var tr := TextureRect.new()
	tr.texture = FxUtil.tex(TEX_DIR + "hero25d_card.png")
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.custom_minimum_size = Vector2(364, 198)
	cv.add_child(tr)
	menu_hero_name = _lbl("云逸 · 暗夜剑修", 30, C_GOLD, FONT_BRUSH)
	cv.add_child(menu_hero_name)
	menu_hero_desc = _lbl("手绘设定 → Blender 写实建模 · 20 骨骼 · 39 段动作", 15, C_TEXT_DIM, FONT_BODY)
	menu_hero_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(menu_hero_desc)

	var foot := _lbl("Godot 4.8 · Blender 4.5 · GitHub 版本管理 · 技能特效素材 OpenGameArt CC0 · UI 借鉴 GamRef 成熟模式", 14, Color(C_TEXT_DIM.r, C_TEXT_DIM.g, C_TEXT_DIM.b, 0.85), FONT_BODY)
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
		menu_best_label.text = "山门志 · 尚无记录，静候归人"
	else:
		menu_best_label.text = "山门志 · 最高境界 %s" % Hero.REALMS[clampi(lv - 1, 0, Hero.REALMS.size() - 1)]
	menu_best_stars.set_filled(int(best.get("best_stars", 0)))
	var runs: int = int(best.get("runs", 0))
	menu_runs_label.text = "" if runs <= 0 else "· 入妖渊 %d 次" % runs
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
# HUB HUD (山门枢纽)
# ===========================================================================
func _build_hub_hud() -> void:
	hub_root = Control.new()
	hub_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hub_root)
	_full(hub_root)
	hub_root.visible = false

	# top-left: 云逸 / 修炼境界 / 灵石
	var tl := PanelContainer.new()
	tl.add_theme_stylebox_override("panel", _sb(C_PANEL, C_EDGE, 2, 12, true, 14))
	tl.position = Vector2(20, 16)
	tl.custom_minimum_size = Vector2(430, 0)
	hub_root.add_child(tl)
	var tlv := VBoxContainer.new()
	tlv.add_theme_constant_override("separation", 6)
	tl.add_child(tlv)
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 12)
	tlv.add_child(r1)
	var portrait := Panel.new()
	portrait.custom_minimum_size = Vector2(64, 64)
	portrait.add_theme_stylebox_override("panel", _sb(C_CRIMSON, C_EDGE_HI, 2, 32, false))
	r1.add_child(portrait)
	var pl := _lbl("逸", 40, Color("fff4dd"), FONT_BRUSH)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portrait.add_child(pl)
	pl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 1)
	r1.add_child(rv)
	hub_name_lbl = _lbl("云逸 · 青云遗孤", 32, C_TEXT, FONT_BRUSH)
	rv.add_child(hub_name_lbl)
	hub_cult_label = _lbl("山门修炼 · 初入山门", 19, C_GOLD, FONT_BODY)
	rv.add_child(hub_cult_label)
	var lrow := HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 8)
	rv.add_child(lrow)
	var lg := _seal("石", Color("3a3550"), 20)
	lg.custom_minimum_size = Vector2(30, 30)
	lrow.add_child(lg)
	hub_lingshi_label = _lbl("灵石 0", 26, C_GOLD, FONT_NUM)
	lrow.add_child(hub_lingshi_label)

	hub_hp_label = _lbl("气血 100 / 100", 17, C_TEXT_DIM, FONT_BODY)
	tlv.add_child(hub_hp_label)
	var hp_bg := Panel.new()
	hp_bg.custom_minimum_size = Vector2(0, 16)
	hp_bg.add_theme_stylebox_override("panel", _sb(Color("120e1c"), C_EDGE, 1, 6, false))
	tlv.add_child(hp_bg)
	hub_hp_fill = ColorRect.new()
	hub_hp_fill.color = FxUtil.COL_HP
	hub_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(hub_hp_fill)
	hub_hp_fill.anchor_top = 0.0
	hub_hp_fill.anchor_bottom = 1.0
	hub_hp_fill.anchor_left = 0.0
	hub_hp_fill.anchor_right = 1.0
	hub_hp_fill.offset_left = 2.0
	hub_hp_fill.offset_top = 2.0
	hub_hp_fill.offset_right = -2.0
	hub_hp_fill.offset_bottom = -2.0
	hub_stats_label = _lbl("", 17, C_TEXT_DIM, FONT_BODY)
	hub_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tlv.add_child(hub_stats_label)
	hub_relic_label = _lbl("墨宝 · —", 16, Color("d8c08a"), FONT_BODY)
	hub_relic_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tlv.add_child(hub_relic_label)

	# top-center: 场景名 + 当前目标（避开左上 / 右上两块面板，居中于中间空带）
	var tc := VBoxContainer.new()
	tc.anchor_left = 0.0
	tc.anchor_right = 1.0
	tc.offset_left = 466.0
	tc.offset_right = -356.0
	tc.offset_top = 12.0
	tc.add_theme_constant_override("separation", 0)
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hub_root.add_child(tc)
	var tt := _lbl("青云剑宗 · 山门", 42, C_TEXT, FONT_BRUSH, 10, Color(0.04, 0.03, 0.07, 0.92))
	tt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc.add_child(tt)
	hub_goal_label = _lbl("", 19, C_GOLD, FONT_BODY, 8, Color(0.04, 0.03, 0.07, 0.92))
	hub_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hub_goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tc.add_child(hub_goal_label)

	# top-right: 装备
	var tr := PanelContainer.new()
	tr.add_theme_stylebox_override("panel", _sb(C_PANEL, C_EDGE, 2, 12, true, 12))
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.offset_left = -338.0
	tr.offset_right = -20.0
	tr.offset_top = 16.0
	hub_root.add_child(tr)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 4)
	tr.add_child(tv)
	tv.add_child(_lbl("随 身 法 器", 20, C_GOLD, FONT_BRUSH))
	for i in 3:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		tv.add_child(row)
		var s := _seal(["剑", "袍", "玉"][i], [Color("3a4a7a"), Color("5a2b2b"), Color("2f5a4c")][i], 20)
		s.custom_minimum_size = Vector2(32, 32)
		row.add_child(s)
		var l := _lbl("", 21, C_TEXT, FONT_BODY)
		row.add_child(l)
		hub_equip_labels.append(l)

	var hint2 := _lbl("WASD 闲逛　·　靠近静修台 / 铸剑炉 / 墨宝阁 / 师魂 / 传送阵 / 剑冢与陵墓秘境按 F 交互　·　Esc 暂歇", 16, C_TEXT_DIM, FONT_BODY, 6, Color(0.04, 0.03, 0.07, 0.86))
	hub_hint_lbl = hint2
	hint2.anchor_left = 0.0
	hint2.anchor_top = 1.0
	hint2.anchor_right = 1.0
	hint2.anchor_bottom = 1.0
	hint2.offset_left = 24.0
	hint2.offset_top = -36.0
	hint2.offset_bottom = -10.0
	hint2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hub_root.add_child(hint2)


func show_hub_hud() -> void:
	hud_root.visible = false
	if p9_box != null:
		p9_box.visible = false
	if p9_minimap != null:
		p9_minimap.visible = false
	hub_root.visible = true
	hub_root.modulate.a = 1.0


func hide_hub_hud() -> void:
	hub_root.visible = false
	hide_prompt()


func update_hub_hud(d: Dictionary) -> void:
	if not hub_root.visible:
		return
	hub_cult_label.text = "山门修炼 · 第 %d / 10 重 · %s" % [int(d.get("cult", 0)), str(d.get("cult_name", ""))]
	hub_lingshi_label.text = "灵石 %d" % int(d.get("lingshi", 0))
	var r: float = clampf(float(d.get("hp", 0.0)) / maxf(1.0, float(d.get("hp_max", 1.0))), 0.0, 1.0)
	hub_hp_fill.anchor_right = r
	hub_hp_label.text = "气血 %d / %d" % [int(round(float(d.get("hp_max", 100.0)))), int(round(float(d.get("hp_max", 100.0))))]
	hub_stats_label.text = "剑罡 %d　天雷 %d　护盾 %d　调息 %.2f/秒　移速 %.1f" % [int(round(float(d.get("atk", 0.0)))), int(round(float(d.get("thunder", 0.0)))), int(round(float(d.get("shield", 0.0)))), float(d.get("regen", 0.0)), float(d.get("speed", 6.3))]
	hub_goal_label.text = str(d.get("goal", ""))
	if hub_relic_label != null:
		hub_relic_label.text = "墨宝 · " + str(d.get("relic_text", "—"))
	var names := ["青锋剑", "玄墨道袍", "护心玉"]
	var keys := ["sword_lv", "robe_lv", "pendant_lv"]
	for i in 3:
		var lv: int = int(d.get(keys[i], 0))
		var lbl: Label = hub_equip_labels[i]
		lbl.text = ("%s · 第 %d 重" % [names[i], lv]) if lv > 0 else ("%s · 未炼" % names[i])
		lbl.add_theme_color_override("font_color", C_TEXT if lv > 0 else C_TEXT_DIM)


func _build_prompt() -> void:
	prompt_panel = PanelContainer.new()
	prompt_panel.add_theme_stylebox_override("panel", _sb(Color(0.09, 0.07, 0.11, 0.92), C_EDGE_HI, 2, 10, true, 10))
	prompt_panel.anchor_left = 0.5
	prompt_panel.anchor_right = 0.5
	prompt_panel.anchor_top = 1.0
	prompt_panel.anchor_bottom = 1.0
	prompt_panel.offset_left = -260.0
	prompt_panel.offset_right = 260.0
	prompt_panel.offset_top = -112.0
	prompt_panel.offset_bottom = -58.0
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(prompt_panel)
	prompt_label = _lbl("", 30, C_GOLD, FONT_BRUSH)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_panel.add_child(prompt_label)
	prompt_panel.visible = false


func show_prompt(text: String) -> void:
	if text == "":
		hide_prompt()
		return
	prompt_label.text = text
	prompt_panel.visible = true


func hide_prompt() -> void:
	if prompt_panel != null:
		prompt_panel.visible = false


# ===========================================================================
# DIALOG (剧情 / 对话 / 修炼 / 炼器 / 传送阵)
# ===========================================================================
func _build_dialog() -> void:
	dialog_root = Control.new()
	dialog_root.mouse_filter = Control.MOUSE_FILTER_STOP
	dialog_root.z_index = 80
	add_child(dialog_root)
	_full(dialog_root)
	dialog_root.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.016, 0.04, 0.74)
	dialog_root.add_child(dim)
	_full(dim)
	var center := CenterContainer.new()
	dialog_root.add_child(center)
	_full(center)
	dialog_panel = PanelContainer.new()
	dialog_panel.add_theme_stylebox_override("panel", _sb(Color(0.060, 0.052, 0.090, 0.975), C_EDGE, 3, 16, true, 34))
	dialog_panel.custom_minimum_size = Vector2(1020, 0)
	center.add_child(dialog_panel)
	dialog_panel.pivot_offset = Vector2(510, 240)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	dialog_panel.add_child(v)
	dialog_title = _lbl("", 60, C_GOLD, FONT_BRUSH, 8, Color(0.2, 0.04, 0.03, 0.9))
	dialog_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(dialog_title)
	dialog_sub = _lbl("", 23, C_CRIMSON_HI, FONT_BRUSH)
	dialog_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(dialog_sub)
	var div := ColorRect.new()
	div.color = Color(C_EDGE_HI.r, C_EDGE_HI.g, C_EDGE_HI.b, 0.5)
	div.custom_minimum_size = Vector2(0, 2)
	v.add_child(div)
	dialog_body_h = HBoxContainer.new()
	dialog_body_h.add_theme_constant_override("separation", 20)
	dialog_body_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(dialog_body_h)
	dialog_txt_scroll = ScrollContainer.new()
	dialog_txt_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialog_txt_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	dialog_txt_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialog_body_h.add_child(dialog_txt_scroll)
	dialog_lines = VBoxContainer.new()
	dialog_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialog_lines.add_theme_constant_override("separation", 6)
	dialog_txt_scroll.add_child(dialog_lines)
	dialog_btn_scroll = ScrollContainer.new()
	dialog_btn_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialog_btn_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	dialog_btn_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialog_body_h.add_child(dialog_btn_scroll)
	dialog_buttons = GridContainer.new()
	dialog_buttons.columns = 1
	dialog_buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialog_buttons.add_theme_constant_override("h_separation", 8)
	dialog_buttons.add_theme_constant_override("v_separation", 6)
	dialog_btn_scroll.add_child(dialog_buttons)


## cfg: {title, sub, lines:[String], buttons:[{id,text,primary?,disabled?}], accent?:Color}
func show_dialog(cfg: Dictionary) -> void:
	var btns: Array = cfg.get("buttons", [])
	var lns: Array = cfg.get("lines", [])
	var two: bool = btns.size() >= 6
	var tight: bool = btns.size() >= 4 or lns.size() >= 5
	dialog_title.text = str(cfg.get("title", ""))
	dialog_title.add_theme_color_override("font_color", cfg.get("accent", C_GOLD))
	dialog_title.add_theme_font_size_override("font_size", 40 if two else (44 if tight else 54))
	var sb_txt: String = str(cfg.get("sub", ""))
	dialog_sub.text = sb_txt
	dialog_sub.visible = sb_txt != ""
	dialog_sub.add_theme_font_size_override("font_size", 18 if two else (20 if tight else 22))
	dialog_lines.add_theme_constant_override("separation", 5 if two else 6)
	for ch in dialog_lines.get_children():
		dialog_lines.remove_child(ch)
		ch.queue_free()
	for line in lns:
		var l := _lbl(str(line), 18 if two else (21 if tight else 23), Color(0.93, 0.89, 0.80), FONT_BODY)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if two else HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(0, 0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dialog_lines.add_child(l)
	dialog_panel.custom_minimum_size = Vector2(1050 if two else 800, 0)
	dialog_txt_scroll.custom_minimum_size = Vector2(500 if two else 480, 0)
	dialog_btn_scroll.custom_minimum_size = Vector2(488 if two else 260, 0)
	for ch in dialog_buttons.get_children():
		dialog_buttons.remove_child(ch)
		ch.queue_free()
	dialog_buttons.columns = 2 if two else 1
	for bcfg in btns:
		var primary: bool = bool(bcfg.get("primary", false))
		var b := _make_button(str(bcfg.get("text", "确定")), primary, Vector2(232, 44) if two else Vector2(246, 48), 16 if two else 19)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_FILL
		var disabled: bool = bool(bcfg.get("disabled", false))
		b.disabled = disabled
		var bid: String = str(bcfg.get("id", "close"))
		if not disabled:
			b.pressed.connect(func() -> void:
				_click()
				dialog_choice.emit(bid))
		dialog_buttons.add_child(b)
	var cols_n := 2 if two else 1
	var rows := maxi(1, int(ceil(float(btns.size()) / float(cols_n))))
	var need_h: float = clampf(maxf(float(rows) * 50.0 + 12.0, float(lns.size()) * (25.5 if two else 32.0) + 12.0), 160.0, 548.0)
	dialog_body_h.custom_minimum_size = Vector2(0, need_h)
	if not dialog_root.visible:
		dialog_root.visible = true
		dialog_root.modulate.a = 0.0
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(dialog_root, "modulate:a", 1.0, 0.18)
		dialog_panel.scale = Vector2(0.94, 0.94)
		tw.tween_property(dialog_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_dialog() -> void:
	dialog_root.visible = false


# ===========================================================================
# HUD (战斗)
# ===========================================================================
func _stat_row(parent: Node, ch_name: String) -> Label:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var nl := _lbl(ch_name, 19, C_TEXT_DIM, FONT_BODY, 6, Color(0.04, 0.03, 0.07, 0.9))
	nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(nl)
	var vl := _lbl("0", 27, C_TEXT, FONT_NUM, 6, Color(0.04, 0.03, 0.07, 0.9))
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
	tl.add_theme_stylebox_override("panel", _sb(C_PANEL, C_EDGE, 2, 12, true, 12))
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
	portrait.add_theme_stylebox_override("panel", _sb(C_CRIMSON, C_EDGE_HI, 2, 31, false))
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
	hud_realm = _lbl("炼气一层", 30, C_TEXT, FONT_BRUSH)
	trow.add_child(hud_realm)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(sp)
	hud_level = _lbl("Lv.1", 22, C_CRIMSON_HI, FONT_NUM)
	hud_level.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trow.add_child(hud_level)
	hud_xp = ProgressBar.new()
	hud_xp.show_percentage = false
	hud_xp.custom_minimum_size = Vector2(0, 15)
	hud_xp.min_value = 0.0
	hud_xp.max_value = 1.0
	hud_xp.step = 0.001
	hud_xp.value = 0.0
	hud_xp.add_theme_stylebox_override("background", _bar_bg())
	hud_xp.add_theme_stylebox_override("fill", _bar_fill(Color("3aa690")))
	rv.add_child(hud_xp)
	hud_xp_text = _lbl("修为 0 / 8", 14, C_TEXT_DIM, FONT_BODY)
	rv.add_child(hud_xp_text)

	# hp bar
	var hp_bg := Panel.new()
	hp_bg.custom_minimum_size = Vector2(0, 26)
	hp_bg.add_theme_stylebox_override("panel", _sb(Color("140d14"), C_EDGE, 2, 8, false))
	tlv.add_child(hp_bg)
	p9_legacy_hp = hp_bg
	hud_hp_fill = ColorRect.new()
	hud_hp_fill.color = Color("c23a2e")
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
	hud_hp_label = _lbl("气血 100 / 100", 17, Color("fff6e6"), FONT_BODY, 6, Color(0.08, 0.05, 0.06, 0.95))
	hud_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_bg.add_child(hud_hp_label)
	hud_hp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp_bg.visible = false

	# shield row (hidden until 金钟罩 acquired)
	hud_shield_wrap = VBoxContainer.new()
	hud_shield_wrap.add_theme_constant_override("separation", 2)
	tlv.add_child(hud_shield_wrap)
	var srow := HBoxContainer.new()
	hud_shield_wrap.add_child(srow)
	hud_shield_label = _lbl("金钟护盾 0 / 0", 14, Color("6fd6bd"), FONT_BODY)
	srow.add_child(hud_shield_label)
	var sbg := Panel.new()
	sbg.custom_minimum_size = Vector2(0, 8)
	sbg.add_theme_stylebox_override("panel", _sb(Color("0c1a1a"), C_EDGE, 1, 4, false))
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
	hud_wave_title = _lbl("第一重 · 妖潮初现", 40, C_TEXT, FONT_BRUSH, 12, Color(0.04, 0.03, 0.07, 0.92))
	hud_wave_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc.add_child(hud_wave_title)
	hud_wave_sub = _lbl("余妖 0", 20, C_GOLD, FONT_BODY, 8, Color(0.04, 0.03, 0.07, 0.92))
	hud_wave_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tc.add_child(hud_wave_sub)
	hud_boss_box = VBoxContainer.new()
	hud_boss_box.add_theme_constant_override("separation", 2)
	hud_boss_box.visible = false
	tc.add_child(hud_boss_box)
	hud_boss_name = _lbl("墨甲妖将", 32, Color("ff6a52"), FONT_BRUSH, 10, Color(0.04, 0.02, 0.03, 0.95))
	hud_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_boss_box.add_child(hud_boss_name)
	var bbg := Panel.new()
	bbg.custom_minimum_size = Vector2(400, 24)
	bbg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bbg.add_theme_stylebox_override("panel", _sb(Color("160a0c"), C_EDGE_HI, 2, 8, false))
	hud_boss_box.add_child(bbg)
	hud_boss_fill = ColorRect.new()
	hud_boss_fill.color = Color("c23a2e")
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
		tick.color = Color(0.95, 0.85, 0.6, 0.65)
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
	hud_boss_phase = _lbl("", 18, C_GOLD, FONT_BODY, 6, Color(0.04, 0.02, 0.03, 0.95))
	hud_boss_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_boss_box.add_child(hud_boss_phase)

	# ---------- top-right: run stats ----------
	var tr := VBoxContainer.new()
	tr.anchor_left = 1.0
	tr.anchor_right = 1.0
	tr.anchor_top = 0.0
	tr.offset_left = -292.0
	tr.offset_right = -22.0
	tr.offset_top = 288.0
	tr.add_theme_constant_override("separation", 4)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(tr)
	hud_time = _stat_row(tr, "用时")
	hud_kills = _stat_row(tr, "斩妖")
	hud_combo = _stat_row(tr, "连斩")
	hud_combo.add_theme_color_override("font_color", C_GOLD)

	# ---------- bottom-center: skill bar ----------
	var sb := HBoxContainer.new()
	sb.anchor_left = 0.5
	sb.anchor_right = 0.5
	sb.anchor_top = 1.0
	sb.anchor_bottom = 1.0
	sb.offset_left = -410.0
	sb.offset_right = 410.0
	sb.offset_top = -138.0
	sb.offset_bottom = -20.0
	sb.alignment = BoxContainer.ALIGNMENT_CENTER
	sb.add_theme_constant_override("separation", 14)
	sb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(sb)
	p9_legacy_sb = sb
	var defs := [
		["拳", "左键 · 拳脚三连", Color("e9ddc2")],
		["雷", "Q · 天雷诀", Color("f4c56c")],
		["阵", "E · 万剑归宗", Color("82e3cd")],
		["风", "空格 · 御风步", Color("8fd6ff")],
		["墨", "1 · 墨宝", Color("f0a45a")],
		["灵", "2 · 墨宝", Color("b6a6ff")],
	]
	for df in defs:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(96, 112)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sb.add_child(slot)
		var pnl := Panel.new()
		pnl.add_theme_stylebox_override("panel", _sb(Color(0.075, 0.065, 0.11, 0.94), C_EDGE, 2, 12, true))
		pnl.position = Vector2(0, 0)
		pnl.size = Vector2(96, 96)
		pnl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(pnl)
		var glyph := _lbl(df[0], 50, df[2], FONT_BRUSH, 6, Color(0.03, 0.02, 0.04, 0.9))
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glyph.position = Vector2(0, 0)
		glyph.size = Vector2(96, 86)
		pnl.add_child(glyph)
		var cd_rect := ColorRect.new()
		cd_rect.color = Color(0.02, 0.02, 0.04, 0.70)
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
		var cd_label := _lbl("", 32, Color("fff4dd"), FONT_NUM, 8, Color(0.05, 0.04, 0.06, 0.95))
		cd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cd_label.position = Vector2(0, 0)
		cd_label.size = Vector2(96, 96)
		cd_label.visible = false
		pnl.add_child(cd_label)
		var key := _lbl(df[1], 15, C_TEXT_DIM, FONT_BODY, 6, Color(0.04, 0.03, 0.07, 0.9))
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.position = Vector2(-26, 97)
		key.size = Vector2(148, 20)
		slot.add_child(key)
		# 槽内底部状态徽标（第 0 槽显示剑意层数 / 出鞘倒计时 / 圆满提示）
		var badge := _lbl("", 14, Color("cfd6e6"), FONT_BODY, 6, Color(0.03, 0.02, 0.05, 0.95))
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.position = Vector2(0, 68)
		badge.size = Vector2(96, 26)
		pnl.add_child(badge)
		skill_slots.append({"cd_rect": cd_rect, "cd_label": cd_label, "panel": pnl, "glyph": glyph, "key": key, "badge": badge})

	hint_label = _lbl("左键 拳脚/剑 · R 拔剑 · Shift 重击 · C 格挡 · 1/2 墨宝 · Esc 暂歇", 16, C_TEXT_DIM, FONT_BODY, 6, Color(0.04, 0.03, 0.07, 0.88))
	hud_pet_label = _lbl("墨灵", 18, Color("e8d6b0"), FONT_BRUSH, 8, Color(0.04, 0.03, 0.07, 0.92))
	hud_pet_label.anchor_left = 0.5
	hud_pet_label.anchor_right = 0.5
	hud_pet_label.anchor_top = 1.0
	hud_pet_label.anchor_bottom = 1.0
	hud_pet_label.offset_left = -360.0
	hud_pet_label.offset_right = 360.0
	hud_pet_label.offset_top = -172.0
	hud_pet_label.offset_bottom = -142.0
	hud_pet_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_pet_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(hud_pet_label)
	hint_label.anchor_left = 0.0
	hint_label.anchor_top = 1.0
	hint_label.anchor_right = 0.6
	hint_label.anchor_bottom = 1.0
	hint_label.offset_left = 24.0
	hint_label.offset_top = -208.0
	hint_label.offset_right = 880.0
	hint_label.offset_bottom = -182.0
	hud_root.add_child(hint_label)
	_p9_build_hud()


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
	# 武器槽：平时「拳」+ 槽内徽标显示剑意层数；满 3 层金色提示拔剑；出鞘后变「剑」并倒计剩余时间
	if skill_slots.size() > 0:
		var s0: Dictionary = skill_slots[0]
		var g0: Label = s0["glyph"]
		var k0: Label = s0["key"]
		var b0: Label = s0["badge"]
		var stance: float = float(d.get("sword_stance", 0.0))
		var charge: int = int(d.get("sword_charge", 0))
		if stance > 0.0:
			g0.text = "剑"
			g0.add_theme_color_override("font_color", Color("9fe6ff"))
			k0.text = "左键 · 剑三连"
			k0.add_theme_color_override("font_color", Color("8fd6ff"))
			b0.text = "出鞘 %.0fs" % ceilf(stance)
			b0.add_theme_color_override("font_color", Color("9fe6ff"))
		elif charge >= 3:
			g0.text = "拳"
			g0.add_theme_color_override("font_color", Color("ffe2a0"))
			k0.text = "左键 · 拳脚三连"
			k0.add_theme_color_override("font_color", C_TEXT_DIM)
			b0.text = "满 · R 拔剑"
			b0.add_theme_color_override("font_color", Color("ffd24a"))
		else:
			g0.text = "拳"
			g0.add_theme_color_override("font_color", Color("e9ddc2"))
			k0.text = "左键 · 拳脚三连"
			k0.add_theme_color_override("font_color", C_TEXT_DIM)
			b0.text = "剑意 %d/3" % charge
			b0.add_theme_color_override("font_color", Color("cfd6e6"))
	# 墨宝 2 槽（索引 4、5）：五行字 + 名称 + 冷却遮罩 / 就绪徽标
	var rcards: Array = d.get("relics", [])
	for si in 2:
		var ri: int = 4 + si
		if ri >= skill_slots.size():
			break
		var rc: Dictionary = rcards[si] if si < rcards.size() else {}
		var sl: Dictionary = skill_slots[ri]
		var rg: Label = sl["glyph"]
		var rk: Label = sl["key"]
		var rb: Label = sl["badge"]
		var rrect: ColorRect = sl["cd_rect"]
		var rlbl: Label = sl["cd_label"]
		if rc.is_empty() or bool(rc.get("empty", true)):
			rg.text = "空"
			rg.add_theme_color_override("font_color", Color("6f6a63"))
			rk.text = "%d · 空墨槽" % (si + 1)
			rk.add_theme_color_override("font_color", C_TEXT_DIM)
			rb.text = ""
			rrect.visible = false
			rlbl.visible = false
			continue
		var rcol: Color = rc.get("color", C_GOLD)
		rg.text = str(rc.get("glyph", "墨"))
		rg.add_theme_color_override("font_color", rcol)
		rk.text = "%d · %s" % [si + 1, str(rc.get("name", ""))]
		rk.add_theme_color_override("font_color", rcol)
		rb.text = ("就绪" if bool(rc.get("ready", false)) else str(rc.get("text", "")))
		rb.add_theme_color_override("font_color", Color("fff0c8") if bool(rc.get("ready", false)) else Color("a9b2c4"))
		var rr: float = clampf(float(rc.get("ratio", 0.0)), 0.0, 1.0)
		if rr > 0.02 or not bool(rc.get("ready", false)):
			rrect.visible = true
			rrect.anchor_top = 1.0 - rr
			rlbl.visible = true
			rlbl.text = str(rc.get("text", ""))
		else:
			rrect.visible = false
			rlbl.visible = false
	# 墨灵条
	if hud_pet_label != null:
		if bool(d.get("pet_on", false)):
			hud_pet_label.visible = true
			hud_pet_label.text = "墨灵 · %s〔%s〕　灵技「%s」%s" % [str(d.get("pet_name", "")), str(d.get("pet_tier", "")), str(d.get("pet_ult", "")), (" · " + str(d.get("pet_ult_text", ""))) if str(d.get("pet_ult_text", "")) != "" else ""]
			var pc: Color = d.get("pet_color", Color("b6a6ff"))
			hud_pet_label.add_theme_color_override("font_color", Color(minf(1.0, pc.r * 0.55 + 0.52), minf(1.0, pc.g * 0.55 + 0.52), minf(1.0, pc.b * 0.55 + 0.52)))
		else:
			hud_pet_label.visible = false
	_p9_update_hud(d)


func show_hud() -> void:
	hud_root.visible = true
	hud_root.modulate.a = 1.0


func hide_hud() -> void:
	hud_root.visible = false
	if p9_box != null:
		p9_box.visible = false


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
	banner_title = _lbl("", 78, C_TEXT, FONT_BRUSH, 18, Color(0.04, 0.03, 0.07, 0.94))
	banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_box.add_child(banner_title)
	banner_sub = _lbl("", 28, C_CRIMSON_HI, FONT_BRUSH, 12, Color(0.04, 0.03, 0.07, 0.94))
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_box.add_child(banner_sub)


func banner(title: String, sub: String = "", hold: float = 1.5) -> void:
	banner_title.text = title
	banner_sub.text = sub
	banner_sub.visible = sub != ""
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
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
	# impact frame 叠层：独立 CanvasLayer 30，盖在全部 UI 之上，仅暴击/斩杀瞬间可见
	impact_layer = CanvasLayer.new()
	impact_layer.layer = 30
	add_child(impact_layer)
	impact_rect = ColorRect.new()
	impact_rect.color = Color(1, 1, 1, 1)
	impact_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	impact_rect.visible = false
	impact_mat = ShaderMaterial.new()
	var ish := Shader.new()
	ish.code = IMPACT_SHADER
	impact_mat.shader = ish
	impact_mat.set_shader_parameter("strength", 0.0)
	impact_rect.material = impact_mat
	impact_layer.add_child(impact_rect)
	_full(impact_rect)


## 顿帧定格（Impact Frame）：整屏 1–3 帧黑白反相 + 径向速度线，strength 在 dur 秒内线性衰减
func screen_impact(dur: float = 0.05) -> void:
	impact_dur = maxf(0.02, dur)
	impact_t = impact_dur
	impact_mat.set_shader_parameter("strength", 1.0)
	impact_rect.visible = true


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
	dim.color = Color(0.02, 0.016, 0.04, 0.72)
	draft_root.add_child(dim)
	_full(dim)
	var center := CenterContainer.new()
	draft_root.add_child(center)
	_full(center)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	center.add_child(dv)
	var t := _lbl("顿 悟", 80, C_GOLD, FONT_BRUSH, 18, Color(0.10, 0.04, 0.04, 0.96))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dv.add_child(t)
	draft_title = t
	var sub := _lbl("择一神通，以证长生", 26, C_TEXT, FONT_BRUSH, 8, Color(0.05, 0.04, 0.07, 0.92))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dv.add_child(sub)
	draft_sub = sub
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	dv.add_child(gap)
	draft_row = HBoxContainer.new()
	draft_row.alignment = BoxContainer.ALIGNMENT_CENTER
	draft_row.add_theme_constant_override("separation", 26)
	dv.add_child(draft_row)
	var hint := _lbl("按 1 / 2 / 3 或点击卡牌选择　·　卡牌等级越高，神通越强", 18, Color(0.85, 0.80, 0.70, 0.85), FONT_BODY, 6, Color(0.05, 0.04, 0.07, 0.9))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dv.add_child(hint)


func _build_draft_card(i: int, card: Dictionary) -> Button:
	var rcol: Color = card.get("color", C_TEXT_DIM)
	rcol = Color(minf(1.0, rcol.r * 1.35 + 0.06), minf(1.0, rcol.g * 1.35 + 0.06), minf(1.0, rcol.b * 1.35 + 0.06))
	var desc_txt: String = str(card.get("desc", ""))
	var long_desc: bool = desc_txt.length() > 46 or desc_txt.contains("\n")
	var card_h: float = 446.0 if long_desc else 420.0
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(332, card_h)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", _sb(C_CARD, rcol, 2, 14, true, 0))
	b.add_theme_stylebox_override("hover", _sb(Color(0.14, 0.12, 0.185, 0.99), rcol, 3, 14, true, 0))
	b.add_theme_stylebox_override("pressed", _sb(Color(0.08, 0.07, 0.11, 0.99), rcol, 3, 14, false, 0))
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
	var sl := _lbl(str(card.get("rarity_char", "凡")), 26, Color("14101c"), FONT_BRUSH)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(sl)
	var rl := _lbl("%s · %s" % [str(card.get("rarity_name", "凡品")), str(card.get("level_text", ""))], 18, rcol, FONT_BODY)
	rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(rl)

	var card_name: String = str(card.get("name", ""))
	var long_name: bool = card_name.length() >= 7
	var glyph := _lbl(str(card.get("glyph", "道")), 60 if long_desc else (78 if long_name else 92), rcol, FONT_BRUSH)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(glyph)
	var nm := _lbl(card_name, 38 if (long_desc or long_name) else 46, C_TEXT, FONT_BRUSH)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nm)
	var div := ColorRect.new()
	div.color = Color(rcol.r, rcol.g, rcol.b, 0.55)
	div.custom_minimum_size = Vector2(0, 2)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(div)
	var desc := _lbl(desc_txt, 19 if long_desc else 22, Color(0.82, 0.77, 0.67), FONT_BODY)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.custom_minimum_size = Vector2(284, 112 if long_desc else 92)
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(desc)
	var hint_txt: String = str(card.get("hint", "〔 %d 〕 领悟" % (i + 1)))
	var hint := _lbl(hint_txt, 21, rcol, FONT_BRUSH)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)

	b.pivot_offset = Vector2(166, card_h * 0.5)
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


func show_draft(cards: Array, title: String = "顿 悟", sub: String = "择一神通，以证长生") -> void:
	if draft_title != null:
		draft_title.text = title
		draft_title.add_theme_font_size_override("font_size", 64 if title.length() <= 3 else 80)
	if draft_sub != null:
		draft_sub.text = sub
	for ch in draft_row.get_children():
		draft_row.remove_child(ch)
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
	dim.color = Color(0.02, 0.016, 0.04, 0.66)
	pause_root.add_child(dim)
	_full(dim)
	var center := CenterContainer.new()
	pause_root.add_child(center)
	_full(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _sb(C_PANEL_SOLID, C_EDGE, 3, 14, true, 30))
	panel.custom_minimum_size = Vector2(500, 0)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var t := _lbl("暂 歇", 76, C_GOLD, FONT_BRUSH)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := _lbl("山风未止，道心且定。", 22, C_TEXT_DIM, FONT_BODY)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var b1 := _make_button("继续修行", true, Vector2(370, 68), 36)
	b1.pressed.connect(func() -> void:
		_click()
		resume_pressed.emit())
	v.add_child(b1)
	var b2 := _make_button("归山门（妖渊所得灵石减半）", false, Vector2(370, 58), 27)
	b2.pressed.connect(func() -> void:
		_click()
		menu_pressed.emit())
	v.add_child(b2)
	var b3 := _make_button("退至主菜单", false, Vector2(370, 54), 27)
	b3.pressed.connect(func() -> void:
		_click()
		title_pressed.emit())
	v.add_child(b3)
	var ctrl := _lbl("WASD 移动 · 鼠标瞄准 · 左键 拳脚三连／出鞘后剑三连 · 剑意满 R/右键 拔剑 · Q 天雷诀 · E 万剑归宗 · 空格 御风步 · Shift 重击 · C 格挡", 15, C_TEXT_DIM, FONT_BODY)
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
func _stat_line(k: String, v: String, vcol: Color = C_TEXT) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var kl := _lbl(k, 24, C_TEXT_DIM, FONT_BODY)
	row.add_child(kl)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	var vl := _lbl(v, 24, vcol, FONT_BODY)
	row.add_child(vl)
	return row


func _build_result() -> void:
	result_root = Control.new()
	result_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(result_root)
	_full(result_root)
	result_root.visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.016, 0.04, 0.72)
	result_root.add_child(dim)
	_full(dim)
	var center := CenterContainer.new()
	result_root.add_child(center)
	_full(center)
	result_panel = PanelContainer.new()
	result_panel.add_theme_stylebox_override("panel", _sb(C_PANEL_SOLID, C_EDGE, 4, 16, true, 28))
	result_panel.custom_minimum_size = Vector2(780, 600)
	center.add_child(result_panel)
	result_panel.pivot_offset = Vector2(390, 300)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	result_panel.add_child(v)
	result_title = _lbl("妖将伏诛", 88, C_CRIMSON_HI, FONT_BRUSH)
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(result_title)
	result_sub = _lbl("", 22, C_TEXT_DIM, FONT_BODY)
	result_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(result_sub)
	result_stars = StarRow.new()
	result_stars.total = 3
	result_stars.custom_minimum_size = Vector2(340, 72)
	result_stars.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(result_stars)
	result_rating = _lbl("", 42, C_GOLD, FONT_BRUSH)
	result_rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(result_rating)
	var div := ColorRect.new()
	div.color = Color(C_EDGE_HI.r, C_EDGE_HI.g, C_EDGE_HI.b, 0.5)
	div.custom_minimum_size = Vector2(0, 2)
	v.add_child(div)
	result_stats = VBoxContainer.new()
	result_stats.add_theme_constant_override("separation", 4)
	v.add_child(result_stats)
	result_best = _lbl("", 28, C_GOLD, FONT_BRUSH)
	result_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_best.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(result_best)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	v.add_child(gap)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 24)
	v.add_child(btns)
	var b_retry := _make_button("再入妖渊", true, Vector2(320, 74), 40)
	b_retry.pressed.connect(func() -> void:
		_click()
		restart_pressed.emit())
	btns.add_child(b_retry)
	var b_hub := _make_button("归山门", false, Vector2(250, 60), 30)
	b_hub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b_hub.pressed.connect(func() -> void:
		_click()
		menu_pressed.emit())
	btns.add_child(b_hub)


func show_result(data: Dictionary) -> void:
	var win: bool = bool(data.get("win", false))
	result_title.text = "妖 将 伏 诛" if win else "魂 归 山 门"
	result_title.add_theme_color_override("font_color", C_CRIMSON_HI if win else C_TEXT_DIM)
	result_sub.text = str(data.get("sub", ""))
	result_rating.text = str(data.get("rating", ""))
	result_rating.add_theme_color_override("font_color", C_GOLD if win else C_TEXT_DIM)
	result_stars.set_filled(0)
	for ch in result_stats.get_children():
		result_stats.remove_child(ch)
		ch.queue_free()
	var rows: Array = data.get("stats", [])
	for row in rows:
		result_stats.add_child(_stat_line(str(row[0]), str(row[1]), C_GOLD if (row.size() > 2 and str(row[2]) == "gold") else C_TEXT))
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

# ===========================================================================
# P9 暗黑破坏神风战斗 HUD：左下红蓝玻璃双球 + 暗铁技能栏 + 右上迷雾小地图 + 右下装备拾取列表
# ===========================================================================
func _p9_build_hud() -> void:
	if hud_root == null:
		return
	p9_box = Control.new()
	p9_box.name = "P9HudBox"
	p9_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(p9_box)
	_full(p9_box)

	# P11：左下大红血球；魔法蓝球挪到右下角与红球彻底分开，且只有习得魔法技能的角色才显示
	p9_orb_hp = OrbScript.new()
	p9_box.add_child(p9_orb_hp)
	p9_orb_hp.anchor_left = 0.0
	p9_orb_hp.anchor_right = 0.0
	p9_orb_hp.anchor_top = 1.0
	p9_orb_hp.anchor_bottom = 1.0
	p9_orb_hp.offset_left = 16.0
	p9_orb_hp.offset_right = 160.0
	p9_orb_hp.offset_top = -160.0
	p9_orb_hp.offset_bottom = -16.0
	p9_orb_hp.liquid_top = Color("ef3d36")
	p9_orb_hp.liquid_bottom = Color("5e0914")
	p9_orb_hp.rim_color = Color("c49a52")
	p9_orb_hp.attach_labels(FONT_BODY)
	if p9_orb_hp.name_label != null:
		p9_orb_hp.name_label.visible = false

	p9_orb_mp = OrbScript.new()
	p9_box.add_child(p9_orb_mp)
	p9_orb_mp.anchor_left = 1.0
	p9_orb_mp.anchor_right = 1.0
	p9_orb_mp.anchor_top = 1.0
	p9_orb_mp.anchor_bottom = 1.0
	p9_orb_mp.offset_left = -126.0
	p9_orb_mp.offset_right = -16.0
	p9_orb_mp.offset_top = -126.0
	p9_orb_mp.offset_bottom = -16.0
	p9_orb_mp.liquid_top = Color("2d8cff")
	p9_orb_mp.liquid_bottom = Color("081d63")
	p9_orb_mp.rim_color = Color("b88e48")
	p9_orb_mp.attach_labels(FONT_BODY)
	if p9_orb_mp.name_label != null:
		p9_orb_mp.name_label.visible = false
	p9_orb_mp.visible = false

	# 暗铁铆钉技能底栏（P11 缩小槽位：50×44 技能图槽 + 键位提示，整体宽度收窄到 492）
	var belt := Panel.new()
	belt.position = Vector2(168, 0)
	belt.anchor_top = 1.0
	belt.anchor_bottom = 1.0
	belt.offset_left = 168.0
	belt.offset_right = 660.0
	belt.offset_top = -72.0
	belt.offset_bottom = -10.0
	belt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	belt.add_theme_stylebox_override("panel", _sb(Color(0.05, 0.042, 0.058, 0.95), Color("9c7838"), 2, 8, true))
	p9_box.add_child(belt)

	var keys := ["左键", "Q", "E", "R", "Shift", "Space", "1", "2"]
	var glyphs := ["剑", "剑", "御", "雷", "破", "闪", "墨", "墨"]
	var gcols := [Color("9feaff"), Color("8fe8ff"), Color("9d8cff"), Color("ffd166"), Color("ff8a5c"), Color("8fe6c8"), Color("ffb35c"), Color("c6a8ff")]
	for i in 8:
		var slot := Control.new()
		slot.custom_minimum_size = Vector2(56, 60)
		slot.size = Vector2(56, 60)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		belt.add_child(slot)
		slot.position = Vector2(8.0 + float(i) * 60.0, 4.0)
		var pnl := Panel.new()
		pnl.position = Vector2(0, 0)
		pnl.size = Vector2(50, 44)
		pnl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pnl.clip_contents = true
		pnl.add_theme_stylebox_override("panel", _sb(Color(0.085, 0.072, 0.11, 0.96), Color("6c5328"), 2, 6, false))
		slot.add_child(pnl)
		var icon := TextureRect.new()
		icon.position = Vector2(1, 1)
		icon.size = Vector2(48, 42)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.visible = false
		pnl.add_child(icon)
		var glyph := _lbl(glyphs[i], 26, gcols[i], FONT_BRUSH, 5, Color(0, 0, 0, 0.95))
		glyph.position = Vector2(0, -2)
		glyph.size = Vector2(50, 44)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pnl.add_child(glyph)
		var cd_rect := ColorRect.new()
		cd_rect.color = Color(0.01, 0.01, 0.03, 0.72)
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
		var cd_label := _lbl("", 17, Color("fff6de"), FONT_NUM, 6, Color(0, 0, 0, 0.95))
		cd_label.position = Vector2(0, 0)
		cd_label.size = Vector2(50, 44)
		cd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cd_label.visible = false
		pnl.add_child(cd_label)
		var mp_lbl := _lbl("", 10, Color("74b9ff"), FONT_NUM, 3, Color(0, 0, 0, 0.9))
		mp_lbl.position = Vector2(27, -1)
		mp_lbl.size = Vector2(23, 13)
		mp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		mp_lbl.visible = false
		pnl.add_child(mp_lbl)
		var lv_lbl := _lbl("", 9, Color("ffe08a"), FONT_NUM, 3, Color(0, 0, 0, 0.95))
		lv_lbl.position = Vector2(2, 29)
		lv_lbl.size = Vector2(46, 13)
		lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		lv_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		lv_lbl.visible = false
		pnl.add_child(lv_lbl)
		var key_lbl := _lbl(keys[i], 11, Color("d6c49c"), FONT_BODY, 4, Color(0, 0, 0, 0.95))
		key_lbl.position = Vector2(-2, 45)
		key_lbl.size = Vector2(54, 15)
		key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.add_child(key_lbl)
		p9_slots.append({"pnl": pnl, "glyph": glyph, "icon": icon, "icon_path": "", "lv_lbl": lv_lbl, "cd_rect": cd_rect, "cd_label": cd_label, "mp_lbl": mp_lbl, "key_lbl": key_lbl})

	# 槽上方：职业与核心面板摘要
	p9_power_label = _lbl("", 13, Color("e7c87a"), FONT_BODY, 6, Color(0.02, 0.02, 0.04, 0.95))
	p9_power_label.anchor_top = 1.0
	p9_power_label.anchor_bottom = 1.0
	p9_power_label.offset_left = 170.0
	p9_power_label.offset_right = 720.0
	p9_power_label.offset_top = -94.0
	p9_power_label.offset_bottom = -76.0
	p9_power_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	p9_box.add_child(p9_power_label)

	# 右上迷雾小地图与层数标题
	p9_map_title = _lbl("", 18, Color("f0c96c"), FONT_BODY, 6, Color(0, 0, 0, 0.95))
	p9_map_title.anchor_left = 1.0
	p9_map_title.anchor_right = 1.0
	p9_map_title.offset_left = -248.0
	p9_map_title.offset_right = -20.0
	p9_map_title.offset_top = 20.0
	p9_map_title.offset_bottom = 46.0
	p9_map_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p9_map_title.visible = false
	p9_box.add_child(p9_map_title)

	p9_minimap = MinimapScript.new()
	p9_minimap.set_font(FONT_BODY)
	p9_minimap.anchor_left = 1.0
	p9_minimap.anchor_right = 1.0
	p9_minimap.anchor_top = 0.0
	p9_minimap.anchor_bottom = 0.0
	p9_minimap.offset_left = -248.0
	p9_minimap.offset_right = -20.0
	p9_minimap.offset_top = 48.0
	p9_minimap.offset_bottom = 276.0
	p9_minimap.visible = false
	p9_box.add_child(p9_minimap)

	# 右下装备词缀与拾取信息列表（纯展示不拦截鼠标，不弹面板）
	p9_loot_label = RichTextLabel.new()
	p9_loot_label.bbcode_enabled = true
	p9_loot_label.scroll_active = false
	p9_loot_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p9_loot_label.anchor_left = 1.0
	p9_loot_label.anchor_right = 1.0
	p9_loot_label.anchor_top = 1.0
	p9_loot_label.anchor_bottom = 1.0
	p9_loot_label.offset_left = -460.0
	p9_loot_label.offset_right = -16.0
	p9_loot_label.offset_top = -440.0
	p9_loot_label.offset_bottom = -146.0
	p9_loot_label.add_theme_font_override("normal_font", FONT_BODY)
	p9_loot_label.add_theme_font_override("bold_font", FONT_BODY)
	p9_loot_label.add_theme_font_size_override("normal_font_size", 15)
	p9_loot_label.add_theme_font_size_override("bold_font_size", 16)
	p9_loot_label.add_theme_color_override("default_color", Color("d8d0be"))
	p9_loot_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	p9_loot_label.add_theme_constant_override("outline_size", 6)
	p9_box.add_child(p9_loot_label)

	if p9_legacy_sb != null and is_instance_valid(p9_legacy_sb):
		p9_legacy_sb.visible = false
	if p9_legacy_hp != null and is_instance_valid(p9_legacy_hp):
		p9_legacy_hp.visible = false
	if hud_pet_label != null:
		hud_pet_label.offset_left = 1060.0
		hud_pet_label.offset_right = 1660.0
		hud_pet_label.anchor_left = 0.0
		hud_pet_label.anchor_right = 0.0
		hud_pet_label.offset_top = -104.0
		hud_pet_label.offset_bottom = -76.0
		hud_pet_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		hud_pet_label.visible = false


func _p9_slot_icon(sl: Dictionary, path: String, mod_col: Color) -> bool:
	var ic: TextureRect = sl.get("icon", null)
	if ic == null:
		return false
	if path == "" or not ResourceLoader.exists(path):
		ic.visible = false
		return false
	var cur := str(sl.get("icon_path", ""))
	if cur != path:
		ic.texture = load(path)
		sl["icon_path"] = path
	ic.visible = true
	ic.modulate = mod_col
	return true


func _p9_update_hud(d: Dictionary) -> void:
	if p9_box == null:
		return
	var pd: Dictionary = d.get("p9", {})
	p9_box.visible = hud_root.visible and bool(pd.get("combat_hud", true))
	if not p9_box.visible:
		return
	var hp_cur := float(d.get("hp", 0.0))
	var hp_max := maxf(1.0, float(d.get("hp_max", 1.0)))
	p9_orb_hp.set_values(hp_cur / hp_max, hp_cur, hp_max, "气血")
	# P11：蓝球只在“习得魔法技能”后出现（右下角），与左侧红球分开；没学过法术技能时法力条彻底隐藏
	var show_mp := bool(pd.get("show_mp", true))
	p9_orb_mp.visible = show_mp
	if show_mp:
		var mp_cur := float(pd.get("mp", 0.0))
		var mp_max := maxf(1.0, float(pd.get("mp_max", 1.0)))
		p9_orb_mp.set_values(mp_cur / mp_max, mp_cur, mp_max, "法力")

	# 槽 0：普攻；槽 1..4：职业技能（Q E R Shift，未习得则显示暗色图标+“未学”）；槽 5：空格闪避；槽 6..7：墨宝
	var cds: Array = d.get("cds", [])
	for i in p9_slots.size():
		var sl: Dictionary = p9_slots[i]
		var g: Label = sl["glyph"]
		var r: ColorRect = sl["cd_rect"]
		var cl: Label = sl["cd_label"]
		var ml: Label = sl["mp_lbl"]
		var pl: Panel = sl["pnl"]
		var lvl: Label = sl.get("lv_lbl", null)
		if i == 0:
			g.text = str(pd.get("basic_glyph", "拳"))
			g.add_theme_color_override("font_color", Color("d8f4ff"))
			var has_bic: bool = _p9_slot_icon(sl, str(pd.get("basic_icon", "")), Color(1, 1, 1, 1))
			g.visible = not has_bic
			r.visible = false
			cl.visible = false
			ml.visible = false
			if lvl != null:
				lvl.visible = false
		elif i >= 1 and i <= 4:
			var sks: Array = pd.get("skills", [])
			if sks.size() >= i:
				var sk: Dictionary = sks[i - 1]
				var locked := bool(sk.get("locked", false))
				var lv_n := int(sk.get("lv", 0))
				var has_ic: bool = _p9_slot_icon(sl, str(sk.get("icon", "")), Color(0.28, 0.30, 0.40, 0.92) if locked else Color(1, 1, 1, 1))
				g.text = str(sk.get("glyph", "技"))
				var col: Color = sk.get("color", Color.WHITE)
				g.add_theme_color_override("font_color", col if bool(sk.get("mp_ok", true)) else Color("5d6b82"))
				g.visible = not has_ic
				if lvl != null:
					lvl.visible = true
					lvl.text = "未学" if lv_n <= 0 else "Lv%d" % lv_n
					lvl.add_theme_color_override("font_color", Color("ff9d6b") if lv_n <= 0 else (Color("ffe08a") if lv_n >= 5 else Color("d8e6f6")))
				if locked:
					r.visible = false
					cl.visible = false
					ml.visible = false
					pl.modulate.a = 1.0
					continue
				var ratio := float(sk.get("ratio", 0.0))
				if ratio > 0.02:
					r.visible = true
					r.anchor_top = 1.0 - ratio
					cl.visible = true
					cl.text = str(sk.get("text", ""))
				else:
					r.visible = false
					cl.visible = false
				ml.visible = true
				ml.text = str(int(sk.get("mp", 0)))
				ml.add_theme_color_override("font_color", Color("6fc0ff") if bool(sk.get("mp_ok", true)) else Color("ff6b5b"))
			else:
				# legacy 拳脚模式：映射旧 Q / E / R / Shift 槽位冷却
				_p9_slot_icon(sl, "", Color.WHITE)
				g.visible = true
				if lvl != null:
					lvl.visible = false
				var legacy_idx := i - 1
				var lc: Dictionary = cds[legacy_idx + 1] if legacy_idx + 1 < cds.size() else {}
				var lr := float(lc.get("ratio", 0.0)) if i <= 3 else 0.0
				r.visible = lr > 0.02
				r.anchor_top = 1.0 - lr
				cl.visible = lr > 0.02
				cl.text = str(lc.get("text", "")) if lr > 0.02 else ""
				ml.visible = false
		elif i == 5:
			g.text = "闪"
			g.add_theme_color_override("font_color", Color("9ef0cf"))
			var has_dic: bool = _p9_slot_icon(sl, str(pd.get("dash_icon", "")), Color(1, 1, 1, 1))
			g.visible = not has_dic
			if lvl != null:
				lvl.visible = false
			var dash_c: Dictionary = cds[3] if cds.size() > 3 else {}
			var dr := float(dash_c.get("ratio", 0.0))
			r.visible = dr > 0.02
			r.anchor_top = 1.0 - dr
			cl.visible = dr > 0.02
			cl.text = str(dash_c.get("text", "")) if dr > 0.02 else ""
			ml.visible = false
		else:
			var rcards: Array = d.get("relics", [])
			var rc: Dictionary = rcards[i - 6] if i - 6 < rcards.size() else {}
			var rrect: ColorRect = sl["cd_rect"]
			var rlbl: Label = sl["cd_label"]
			_p9_slot_icon(sl, "", Color.WHITE)
			g.visible = true
			if lvl != null:
				lvl.visible = false
			ml.visible = false
			if rc.is_empty() or bool(rc.get("empty", true)):
				g.text = "空"
				g.add_theme_color_override("font_color", Color("5e5a52"))
				rrect.visible = false
				rlbl.visible = false
			else:
				g.text = str(rc.get("glyph", "墨"))
				g.add_theme_color_override("font_color", rc.get("color", C_GOLD))
				var rr := float(rc.get("ratio", 0.0))
				rrect.visible = rr > 0.02 or not bool(rc.get("ready", false))
				rrect.anchor_top = 1.0 - maxf(0.12, rr)
				rlbl.visible = rr > 0.05
				rlbl.text = str(rc.get("text", ""))
		pl.modulate.a = 1.0

	p9_power_label.text = str(pd.get("class_label", ""))
	var map_on := bool(pd.get("map_on", false))
	p9_minimap.visible = map_on and hud_root.visible
	p9_map_title.visible = p9_minimap.visible
	p9_map_title.text = str(pd.get("map_title", ""))
	if p9_minimap.visible:
		p9_minimap.queue_redraw()
	var ll: Array = pd.get("loot_lines", [])
	if ll.is_empty():
		p9_loot_label.text = ""
	else:
		p9_loot_label.text = "[right]" + "\n".join(PackedStringArray(ll)) + "[/right]"
	if p9_minimap != null and p9_minimap.visible:
		if hud_pet_label != null:
			hud_pet_label.visible = false
		if hint_label != null:
			hint_label.text = "左键点地移动/点怪攻击 · Q E R Shift 技能 · Space 闪避 · F 宝箱/圣坛/传送门"
			hint_label.modulate.a = 0.9
