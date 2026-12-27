extends Node3D
## 墨仙途 Ink Immortal — 中国仙侠版《哈迪斯》.
## 山门枢纽 (hub: 闲逛 / 师魂对话 / 静修台修炼 / 铸剑炉炼器 / 古传送阵) →
## 妖渊三重境 (八卦玄台 → 血月竹林 → 妖将殿) 5 重妖潮 + 墨甲妖将 →
## 18 神通三选一 / 三段武打连招 / hit-stop 顿帧 / 镜头推拉 / 复仇主线.

const ARENA_LIMIT := 13.6
const CN_NUM := ["零", "一", "二", "三", "四", "五", "六", "七", "八", "九"]
const HUB_SPAWN := Vector3(0.0, 0.0, 3.4)
## 哈迪斯式 45° 斜角俯视机位：水平半径 R（沿 +X+Z 45° 方向）+ 高度 H，俯角 = atan(H/R)
const CAM_BATTLE_R := 15.6     # 战斗：俯角 ≈ 43°
const CAM_BATTLE_H := 14.6
const CAM_HUB_R := 20.6        # 山门：俯角 ≈ 39°，更广
const CAM_HUB_H := 16.6
const CULT_MAX := 10
const CULT_BASE := 40
const CULT_STEP := 30
const CULT_NAMES := ["初入山门", "引气入体", "炼气小成", "炼气大成", "筑基初期", "筑基大成", "金丹初成", "金丹圆满", "元婴初现", "元婴圆满", "化神一线"]

const HUB_RADIUS := {"master": 2.7, "cultivate": 2.6, "forge": 3.0, "portal": 3.0}
const HUB_PROMPTS := {
	"master": "F · 参拜师魂 · 玄清真人",
	"cultivate": "F · 静修台 · 打坐修炼",
	"forge": "F · 铸剑炉 · 炼器升级",
	"portal": "F · 古传送阵 · 入妖渊",
}

const EQUIP := {
	"sword": {"name": "青锋剑", "glyph": "剑", "max": 5, "base": 60, "step": 45},
	"robe": {"name": "玄墨道袍", "glyph": "袍", "max": 5, "base": 55, "step": 40},
	"pendant": {"name": "护心玉", "glyph": "玉", "max": 5, "base": 50, "step": 40},
}

const STORY_INTRO: Array = [
	{"title": "序 · 血夜", "sub": "十年前的青云剑宗",
		"lines": ["十年前，血月当空。",
			"血蚀魔宗宗主墨渊，率麾下墨甲妖将夜袭青云剑宗。",
			"满门三百一十七口，一夜之间尽数化作剑冢前的枯骨。",
			"师父玄清真人燃尽神魂，以最后一道剑意封住山门，将年幼的云逸送下山去。"]},
	{"title": "序 · 归山", "sub": "十年后，山门依旧",
		"lines": ["十年后，云逸修成归来。",
			"石阶生苔，牌坊朱漆剥落，静修台前却仍立着一缕残魂。",
			"师父的残魂守着这座空山，也守着山门之下那道妖渊。",
			"妖渊深处，盘踞着当年那把饮尽同门鲜血的刀——墨甲妖将。"]},
	{"title": "序 · 复仇", "sub": "中国仙侠 · 暗夜肉鸽",
		"lines": ["复仇，就从这座荒废的山门开始。",
			"可先在【山门】闲逛：参拜师魂、静修台打坐修炼、铸剑炉淬炼兵刃。",
			"准备妥当后，踏南侧【古传送阵】直入妖渊。",
			"斩墨甲妖将，雪当年血仇——这只是向墨渊讨债的第一步。"]},
]

const UPGRADES: Array = [
	{"id": "sword_heart", "name": "剑心通明", "glyph": "剑", "rarity": 0, "max": 5, "desc": "剑气伤害 +20%。"},
	{"id": "wind_step", "name": "踏风诀", "glyph": "风", "rarity": 0, "max": 4, "desc": "御风而行，移动速度 +10%。"},
	{"id": "body_temper", "name": "淬体诀", "glyph": "体", "rarity": 0, "max": 5, "desc": "气血上限 +25，并立刻恢复 25 点气血。"},
	{"id": "gather_qi", "name": "聚气术", "glyph": "聚", "rarity": 0, "max": 3, "desc": "拾取灵韵所求得的修为 +20%。"},
	{"id": "spring", "name": "春生诀", "glyph": "春", "rarity": 0, "max": 3, "desc": "生生不息，每秒恢复 1.2 点气血。"},
	{"id": "qi_flow", "name": "剑气纵横", "glyph": "纵", "rarity": 1, "max": 2, "desc": "剑气扇形齐发，额外 +1 道。"},
	{"id": "thunder_mastery", "name": "雷法精通", "glyph": "雷", "rarity": 1, "max": 3, "desc": "天雷诀冷却 -20%，落雷范围 +15%。"},
	{"id": "sword_expand", "name": "剑阵扩张", "glyph": "阵", "rarity": 1, "max": 3, "desc": "万剑归宗飞剑 +2 柄。"},
	{"id": "wind_breath", "name": "御风凝气", "glyph": "御", "rarity": 1, "max": 3, "desc": "御风步冷却 -25%。"},
	{"id": "thorns", "name": "荆棘", "glyph": "荆", "rarity": 1, "max": 2, "desc": "受击时反震四周妖物 16 点伤害。"},
	{"id": "wind_strike", "name": "踏风破", "glyph": "破", "rarity": 1, "max": 2, "desc": "御风步穿过的妖物受到 26 点伤害。"},
	{"id": "thunder_chain", "name": "雷链", "glyph": "链", "rarity": 2, "max": 2, "desc": "天雷命中后向附近妖物弹射 1 道连锁雷（50% 伤害）。"},
	{"id": "sword_devour", "name": "剑阵噬灵", "glyph": "噬", "rarity": 2, "max": 3, "desc": "万剑归宗飞剑伤害 +35%。"},
	{"id": "golden_bell", "name": "金钟罩", "glyph": "钟", "rarity": 2, "max": 3, "desc": "得 30 点护盾，护盾碎裂 12 秒后自行重凝。"},
	{"id": "starfall", "name": "星陨", "glyph": "星", "rarity": 2, "max": 2, "desc": "每 6 秒召来一道星雷轰击最近的妖物；再选则间隔 -25%。"},
	{"id": "thunder_punish", "name": "雷罚", "glyph": "罚", "rarity": 2, "max": 2, "desc": "天雷诀落点额外降下 2 道余雷（60% 伤害）。"},
	{"id": "killing_intent", "name": "杀意", "glyph": "杀", "rarity": 3, "max": 1, "desc": "每击杀一只妖物伤害 +3%，最多叠加 10 层。"},
	{"id": "void_sword", "name": "太虚剑意", "glyph": "虚", "rarity": 3, "max": 2, "desc": "剑气穿透 +2，剑气体积与伤害范围 +25%。"},
]

const WAVES: Array = [
	{"title": "第一重 · 妖潮初现", "sub": "墨妖狼自玄台夜雾中扑出", "time": 1.35, "biome": "bagua",
		"spawns": ["wolf", "wolf", "wolf", "wolf", "wolf", "wolf"]},
	{"title": "第二重 · 纸傀夜行", "sub": "纸傀儡与鬼火现身玄台", "time": 1.25, "biome": "bagua",
		"spawns": ["wolf", "wolf", "wolf", "wolf", "puppet", "puppet", "wisp", "wisp"]},
	{"title": "第三重 · 血月竹林", "sub": "月染血色，竹影藏妖", "time": 1.15, "biome": "bamboo",
		"spawns": ["wolf", "wolf", "wolf", "wolf", "wolf", "wolf", "puppet", "puppet", "wisp", "wisp", "wisp"]},
	{"title": "第四重 · 竹海伏兵", "sub": "妖将亲率妖潮压境", "time": 1.05, "biome": "bamboo",
		"spawns": ["wolf", "wolf", "wolf", "puppet", "puppet", {"k": "puppet", "elite": true}, "wisp", "wisp", "wisp"]},
	{"title": "第五重 · 妖将殿", "sub": "斩墨甲妖将者，可雪此血仇", "time": 0.9, "biome": "palace",
		"spawns": ["boss", "wisp", "wisp"]},
]


class Shot:
	var kind := ""
	var pos := Vector3.ZERO
	var dir := Vector3.FORWARD
	var speed := 10.0
	var life := 1.0
	var radius := 0.8
	var dmg := 10.0
	var pierce := 1
	var hit: Dictionary = {}
	var node: Node3D = null
	var size := 1.0


class Pickup:
	var node: Node3D = null
	var kind := "xp"
	var val := 1.0
	var vel := Vector3.ZERO
	var t := 0.3
	var age := 0.0
	var phase := 0.0


# ---- world nodes ----
var ui: GameUI = null
var hero: Hero = null
var master: Hero = null
var arena: InkArena = null
var vfx: GameVFX = null
var cam: Camera3D = null
var sun: DirectionalLight3D = null
var fill_light: DirectionalLight3D = null
var hero_light: OmniLight3D = null
var env: Environment = null
var audio_players: Array = []

# ---- state ----
var state := "menu"
var game_time := 0.0
var run_time := 0.0
var wave_index := 0
var wave_spawn_idx := 0
var wave_spawn_t := 0.0
var wave_active := false
var wave_clearing := false
var between_t := 0.0
var kills := 0
var combo := 0
var combo_t := 0.0
var max_combo := 0
var end_t := 0.0
var boss: Enemy = null
var current_biome := ""

# ---- hub / story / meta ----
var hub_state: Dictionary = {"lingshi": 0, "cult": 0, "sword_lv": 0, "robe_lv": 0, "pendant_lv": 0, "story": 0, "boss_slain": 0, "runs": 0}
var run_lingshi := 0
var dialog_open := false
var dialog_mode := ""
var story_page := 0
var nearest_hub := ""

# ---- entities ----
var enemies: Array = []
var shots: Array = []
var pickups: Array = []
var timers: Array = []

# ---- draft ----
var upgrade_levels: Dictionary = {}
var pending_drafts := 0
var draft_cards: Array = []

# ---- aiming / camera / feel ----
var aim_point := Vector3(0.0, 0.0, 3.0)
var aim_override = null
var cam_focus := Vector3.ZERO
var shake_amt := 0.0
var shake_t := 0.0
var shake_dur := 0.32
var punch_amt := 0.0
var hitstop_t := 0.0

# ---- rng / audio / save ----
var rng := RandomNumberGenerator.new()
var audio_idx := 0
var stream_cache: Dictionary = {}
var save_path := "user://save.cfg"
var best: Dictionary = {"best_level": 0, "best_stars": 0, "best_time": 0.0, "runs": 0}

var RARITY: Dictionary = {
	0: {"char": "凡", "name": "凡品", "color": Color("9a9488"), "weight": 10.0},
	1: {"char": "灵", "name": "灵品", "color": Color("4fb89c"), "weight": 7.0},
	2: {"char": "玄", "name": "玄品", "color": Color("6f93e8"), "weight": 4.5},
	3: {"char": "天", "name": "天品", "color": Color("f0b44a"), "weight": 2.0},
}


func _ready() -> void:
	rng.randomize()
	_setup_input()
	_setup_save_path()
	_load_save()
	_build_world()
	_connect_ui()
	_apply_mood("hub")
	arena.build_hub()
	hero.visible = false
	ui.show_menu(best)


# ===========================================================================
# SETUP
# ===========================================================================
func _setup_input() -> void:
	var keys := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"skill_thunder": [KEY_Q],
		"skill_swords": [KEY_E],
		"dash": [KEY_SPACE],
		"interact": [KEY_F],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for kc in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = kc as Key
			InputMap.action_add_event(action, ev)
	if not InputMap.has_action("attack"):
		InputMap.add_action("attack", 0.2)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", mb)
	# 剑出鞘：剑意满 3 层后按 R / 鼠标右键拔剑（平时只用拳脚）
	if not InputMap.has_action("sword_draw"):
		InputMap.add_action("sword_draw", 0.2)
	var ev_r := InputEventKey.new()
	ev_r.physical_keycode = KEY_R as Key
	InputMap.action_add_event("sword_draw", ev_r)
	var mb2 := InputEventMouseButton.new()
	mb2.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("sword_draw", mb2)


func _setup_save_path() -> void:
	if OS.has_feature("template"):
		save_path = OS.get_executable_path().get_base_dir().path_join("InkImmortal_save.cfg")
	else:
		save_path = "user://save.cfg"


func _load_save() -> void:
	var cf := ConfigFile.new()
	if cf.load(save_path) != OK:
		return
	best["best_level"] = int(cf.get_value("best", "level", 0))
	best["best_stars"] = int(cf.get_value("best", "stars", 0))
	best["best_time"] = float(cf.get_value("best", "time", 0.0))
	best["runs"] = int(cf.get_value("best", "runs", 0))
	for k in ["lingshi", "cult", "sword_lv", "robe_lv", "pendant_lv", "story", "boss_slain", "runs"]:
		hub_state[k] = int(cf.get_value("hub", k, int(hub_state.get(k, 0))))


func _save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("best", "level", int(best.get("best_level", 0)))
	cf.set_value("best", "stars", int(best.get("best_stars", 0)))
	cf.set_value("best", "time", float(best.get("best_time", 0.0)))
	cf.set_value("best", "runs", int(best.get("runs", 0)))
	for k in ["lingshi", "cult", "sword_lv", "robe_lv", "pendant_lv", "story", "boss_slain", "runs"]:
		cf.set_value("hub", k, int(hub_state.get(k, 0)))
	cf.save(save_path)


func _build_world() -> void:
	# --- environment: 暗夜地牢（哈迪斯式暗色调）---
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.024, 0.022, 0.047)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.30, 0.52)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.98
	# 光影分层 · 辉光层：高亮（火盆焰心/符阵/加色特效贴图）溢出柔光，暗部保持沉黑
	# Forward+ 下辉光按 HDR 计算，比 Compatibility 更亮更散，阈值抬高、强度收小，避免雾带/烟团被吹成白块
	env.glow_enabled = true
	env.glow_intensity = 0.30
	env.glow_strength = 0.95
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.25
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	# Forward+ 专属：SSAO 屏幕空间环境光遮蔽（墙根/柱脚/石缝接触阴影，Compatibility 下自动忽略）
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.8
	env.ssao_power = 1.5
	env.fog_enabled = true
	env.fog_light_color = Color(0.055, 0.050, 0.105)
	env.fog_density = 0.0105
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.16
	env.adjustment_saturation = 1.04
	we.environment = env
	add_child(we)

	# --- lights: 冷月光 + 暖余烬补光 ---
	sun = DirectionalLight3D.new()
	sun.name = "Moon"
	sun.rotation_degrees = Vector3(-46.0, 152.0, 0.0)
	sun.light_color = Color(0.55, 0.62, 0.95)
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 62.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.6
	add_child(sun)

	fill_light = DirectionalLight3D.new()
	fill_light.name = "EmberFill"
	fill_light.rotation_degrees = Vector3(-30.0, -30.0, 0.0)
	fill_light.light_color = Color(1.0, 0.52, 0.36)
	fill_light.light_energy = 0.10
	fill_light.shadow_enabled = false
	add_child(fill_light)

	# --- camera ---
	cam = Camera3D.new()
	cam.name = "Camera"
	cam.fov = 38.0
	cam.near = 0.5
	cam.far = 260.0
	add_child(cam)
	cam.make_current()

	# --- arena + vfx + hero ---
	arena = InkArena.new()
	arena.name = "Arena"
	add_child(arena)

	vfx = GameVFX.new()
	vfx.name = "VFX"
	add_child(vfx)

	hero = Hero.new()
	hero.name = "Hero"
	add_child(hero)
	hero.setup(self)
	hero.died.connect(_on_hero_died)

	# 主角随身暖光（夜色里读清人物与刀光）
	hero_light = OmniLight3D.new()
	hero_light.name = "HeroLight"
	hero_light.light_color = Color(1.0, 0.74, 0.52)
	hero_light.light_energy = 2.2
	hero_light.omni_range = 8.2
	hero_light.omni_attenuation = 1.45
	hero_light.shadow_enabled = false
	add_child(hero_light)

	# --- audio pool ---
	for i in 14:
		var ap := AudioStreamPlayer.new()
		add_child(ap)
		audio_players.append(ap)

	# --- UI ---
	ui = GameUI.new()
	ui.name = "UI"
	add_child(ui)


func _connect_ui() -> void:
	ui.start_pressed.connect(_on_start_pressed)
	ui.restart_pressed.connect(_restart_from_ui)
	ui.menu_pressed.connect(_on_menu_pressed)
	ui.resume_pressed.connect(_resume)
	ui.title_pressed.connect(_to_title)
	ui.card_chosen.connect(_choose_card)
	ui.dialog_choice.connect(_on_dialog_choice)
	ui.sound_requested.connect(func(n: String) -> void: sfx(n, 0.7))


# ===========================================================================
# MAIN LOOP
# ===========================================================================
func _process(delta: float) -> void:
	var rdelta := delta
	var dt: float = minf(delta, 0.05)
	game_time += dt
	if hitstop_t > 0.0:
		hitstop_t = maxf(0.0, hitstop_t - rdelta)
		dt = 0.0
	if hero != null:
		hero.set_frozen(hitstop_t > 0.0)
	_update_aim()
	match state:
		"playing":
			_tick_playing(dt)
		"dying":
			_tick_dying(dt)
		"ending":
			_tick_ending(dt)
		"hub":
			_tick_hub(dt)
		_:
			pass
	_update_hero_light(dt)
	_update_camera(rdelta)
	if state == "hub" or state == "story":
		_push_hub_hud()
	elif state != "menu" and state != "result":
		_push_hud()


func _update_hero_light(_dt: float) -> void:
	if hero_light == null or hero == null:
		return
	var p: Vector3 = hero.position
	hero_light.position = Vector3(p.x + 0.7, 2.35, p.z + 1.05)
	var flick := 0.92 + 0.08 * sin(game_time * 6.5) + 0.04 * sin(game_time * 17.0)
	hero_light.light_energy = (2.15 if state == "hub" or state == "story" else 1.95) * flick
	hero_light.visible = (state != "menu" and state != "result") and hero.visible


func _update_aim() -> void:
	if aim_override != null:
		aim_point = aim_override
		return
	if cam == null:
		return
	var mp := get_viewport().get_mouse_position()
	var origin := cam.project_ray_origin(mp)
	var dir := cam.project_ray_normal(mp)
	if absf(dir.y) < 0.0001:
		return
	var t: float = -origin.y / dir.y
	if t > 0.0:
		var hit := origin + dir * t
		aim_point = Vector3(hit.x, 0.0, hit.z)


func _tick_playing(dt: float) -> void:
	run_time += dt
	_tick_entities(dt)
	if state != "playing":
		return
	_tick_wave(dt)
	if combo > 0:
		combo_t -= dt
		if combo_t <= 0.0:
			combo = 0
			combo_t = 0.0
	var hp_ratio: float = hero.hp / maxf(1.0, hero.hp_max)
	ui.set_danger(clampf((0.42 - hp_ratio) / 0.42, 0.0, 1.0))
	if run_time > 10.0 and ui.hint_label != null and ui.hint_label.modulate.a > 0.0:
		ui.hint_label.modulate.a = maxf(0.0, ui.hint_label.modulate.a - dt * 0.7)


func _tick_hub(dt: float) -> void:
	if hero != null and not hero.dead:
		hero.tick(dt)
	if dialog_open:
		hero.input_enabled = false
		ui.hide_prompt()
		return
	hero.input_enabled = true
	# 最近的可交互点
	var best_id := ""
	var best_d := 1e9
	for id in arena.HUB_POINTS:
		var p: Vector3 = arena.HUB_POINTS[id]
		var d: float = Vector2(hero.position.x - p.x, hero.position.z - p.z).length()
		if d <= float(HUB_RADIUS.get(id, 2.6)) and d < best_d:
			best_d = d
			best_id = id
	nearest_hub = best_id
	if best_id != "":
		ui.show_prompt(str(HUB_PROMPTS.get(best_id, "")))
	else:
		ui.hide_prompt()


func _tick_entities(dt: float) -> void:
	if hero != null and not hero.dead:
		hero.tick(dt)
	for e in enemies.duplicate():
		if is_instance_valid(e) and not e.dead:
			e.tick(dt)
	_tick_shots(dt)
	_tick_pickups(dt)
	_tick_timed(dt)


func _tick_dying(dt: float) -> void:
	_tick_entities(dt)
	end_t -= dt
	if end_t <= 0.0:
		_show_result(false)


func _tick_ending(dt: float) -> void:
	_tick_entities(dt)
	end_t -= dt
	if end_t <= 0.0:
		_show_result(true)


func schedule(delay: float, fn: Callable) -> void:
	timers.append({"t": maxf(0.0, delay), "fn": fn})


func _tick_timed(dt: float) -> void:
	if timers.is_empty():
		return
	var due: Array = []
	for tm in timers:
		tm["t"] = float(tm["t"]) - dt
		if float(tm["t"]) <= 0.0:
			due.append(tm)
	if due.is_empty():
		return
	for d in due:
		timers.erase(d)
		var fn: Callable = d["fn"]
		if fn.is_valid():
			fn.call()


func _update_camera(dt: float) -> void:
	if cam == null:
		return
	if state == "menu":
		# 标题画面：45° 斜俯视缓移，展示整座山门（牌坊 / 台阶 / 火盆）
		var t := game_time
		var ma := t * 0.07
		cam.position = Vector3(17.0 + sin(ma) * 3.4, 16.8, 7.0 + cos(ma) * 3.4)
		cam.look_at(Vector3(0.0, 3.0, -4.6), Vector3.UP)
		return
	var target_focus: Vector3 = hero.position
	if state == "playing" or state == "draft" or state == "dying" or state == "ending":
		# 2.5D 取景：妖将出场时镜头略向妖将偏移，保证主角与 Boss 同框
		var boss_node: Node3D = null
		for e in enemies:
			if is_instance_valid(e) and not e.dead and e.is_boss:
				boss_node = e
				break
		if boss_node != null:
			var off: Vector3 = boss_node.position - hero.position
			off.y = 0.0
			target_focus = hero.position + off.limit_length(3.4) * 0.45
	cam_focus = cam_focus.lerp(target_focus, clampf(1.0 - exp(-5.5 * dt), 0.0, 1.0))
	# 哈迪斯式 45° 斜角俯视：机位绕世界 Y 轴偏转 45°、俯角约 43°，拉远取景，画面呈菱形、纵深层次强
	if state == "hub" or state == "story":
		cam.position = cam_focus + Vector3(CAM_HUB_R * 0.7071, CAM_HUB_H, CAM_HUB_R * 0.7071)
		cam.look_at(cam_focus + Vector3(0.0, 1.0, -1.2), Vector3.UP)
	else:
		cam.position = cam_focus + Vector3(CAM_BATTLE_R * 0.7071, CAM_BATTLE_H, CAM_BATTLE_R * 0.7071)
		cam.look_at(cam_focus + Vector3(0.0, 0.6, 0.0), Vector3.UP)
	# 顿挫推拉：命中瞬间镜头沿视线方向压近落点
	punch_amt = lerpf(punch_amt, 0.0, clampf(1.0 - exp(-9.5 * dt), 0.0, 1.0))
	if punch_amt > 0.002:
		cam.position += Vector3(-0.5, -0.72, -0.5) * punch_amt
	if shake_t > 0.0:
		shake_t -= dt
		var k: float = clampf(shake_t / maxf(0.01, shake_dur), 0.0, 1.0) * shake_amt
		cam.position += Vector3(sin(shake_t * 63.0) * 0.75, cos(shake_t * 51.0) * 0.6, sin(shake_t * 39.0) * 0.75) * k * 0.62
		if shake_t <= 0.0:
			shake_amt = 0.0


func _push_hud() -> void:
	var w: Dictionary = WAVES[clampi(wave_index, 0, WAVES.size() - 1)]
	var sub := ""
	if wave_clearing:
		sub = "妖潮暂退 · 下一重将至 %.1f" % maxf(0.0, between_t)
	else:
		var left: int = 0
		for e in enemies:
			if is_instance_valid(e) and not e.dead:
				left += 1
		var spawns: Array = w["spawns"]
		left += maxi(0, spawns.size() - wave_spawn_idx)
		sub = "余妖 %d　·　灵石 +%d" % [left, run_lingshi]
	var boss_on: bool = boss != null and is_instance_valid(boss) and not boss.dead
	var cds: Array = [
		{"ratio": 0.0, "text": ""},
		{"ratio": clampf(hero.thunder_t / maxf(0.01, hero.thunder_cd), 0.0, 1.0), "text": "%.1f" % maxf(0.0, hero.thunder_t)},
		{"ratio": clampf(hero.swords_t / maxf(0.01, hero.swords_cd), 0.0, 1.0), "text": "%.1f" % maxf(0.0, hero.swords_t)},
		{"ratio": clampf(hero.dash_t / maxf(0.01, hero.dash_cd), 0.0, 1.0), "text": "%.1f" % maxf(0.0, hero.dash_t)},
	]
	var d := {
		"realm": hero.realm(),
		"level": hero.level,
		"xp_ratio": hero.xp / maxf(0.01, hero.xp_next),
		"xp_text": "修为 %d / %d" % [int(hero.xp), int(round(hero.xp_next))],
		"hp": hero.hp,
		"hp_max": hero.hp_max,
		"shield": hero.shield,
		"shield_max": hero.shield_max,
		"wave_title": str(w["title"]),
		"wave_sub": sub,
		"boss_on": boss_on,
		"boss_name": boss.display_name if boss_on else "",
		"boss_hp": boss.hp if boss_on else 0.0,
		"boss_max": boss.hp_max if boss_on else 1.0,
		"boss_phase": ("狂怒 · 妖气暴涨" if boss.phase == 2 else "妖将 · 第一形态") if boss_on else "",
		"time": run_time,
		"kills": kills,
		"combo": combo,
		"cds": cds,
		"sword_charge": hero.sword_charge,
		"sword_stance": hero.sword_stance_t,
	}
	ui.update_hud(d)


func _hub_goal_text() -> String:
	var cult: int = int(hub_state.get("cult", 0))
	var sword: int = int(hub_state.get("sword_lv", 0))
	if int(hub_state.get("boss_slain", 0)) > 0:
		return "妖渊暂靖 · 墨渊仍在血海深处，继续修炼以待来日"
	if sword <= 0:
		return "目标：往东侧【铸剑炉】淬炼青锋剑"
	if cult <= 0:
		return "目标：往西侧【静修台】打坐修炼（先拜见师魂）"
	return "目标：踏南侧【古传送阵】入妖渊，斩墨甲妖将"


func _push_hub_hud() -> void:
	var st: Dictionary = Hero.preview_persistent(hub_state)
	ui.update_hub_hud({
		"hp": hero.hp, "hp_max": float(st["hp_max"]),
		"lingshi": int(hub_state.get("lingshi", 0)),
		"cult": int(hub_state.get("cult", 0)),
		"cult_name": str(CULT_NAMES[clampi(int(hub_state.get("cult", 0)), 0, CULT_NAMES.size() - 1)]),
		"sword_lv": int(hub_state.get("sword_lv", 0)),
		"robe_lv": int(hub_state.get("robe_lv", 0)),
		"pendant_lv": int(hub_state.get("pendant_lv", 0)),
		"atk": float(st["atk"]), "thunder": float(st["thunder"]), "shield": float(st["shield"]),
		"regen": float(st["regen"]), "speed": float(st["speed"]),
		"goal": _hub_goal_text(),
	})


# ===========================================================================
# MOOD / BIOME
# ===========================================================================
func _apply_mood(name: String) -> void:
	var m: Dictionary = InkArena.MOODS[name]
	env.background_color = m["bg"]
	env.ambient_light_color = m["amb"]
	env.ambient_light_energy = float(m["amb_e"])
	env.fog_light_color = m["fog"]
	env.fog_density = float(m["fog_d"])
	env.tonemap_exposure = float(m["exposure"])
	sun.light_color = m["sun"]
	sun.light_energy = float(m["sun_e"])
	sun.rotation_degrees = m["sun_rot"]
	fill_light.light_color = m["fill"]
	fill_light.light_energy = float(m["fill_e"])


func _set_biome(b: String) -> void:
	if current_biome == b and arena.get_child_count() > 0:
		return
	current_biome = b
	arena.build_arena(b)
	_apply_mood(b)


# ===========================================================================
# STORY / HUB FLOW
# ===========================================================================
func _on_start_pressed() -> void:
	sfx("sfx_card", 0.6, 0.9)
	ui.hide_menu()
	_prepare_hub_scene()
	state = "story"
	story_page = 0
	dialog_open = true
	dialog_mode = "story"
	_show_story_page()


func _show_story_page() -> void:
	var pg: Dictionary = STORY_INTRO[clampi(story_page, 0, STORY_INTRO.size() - 1)]
	var last: bool = story_page >= STORY_INTRO.size() - 1
	dialog_open = true
	dialog_mode = "story"
	ui.show_dialog({
		"title": str(pg["title"]), "sub": str(pg["sub"]), "lines": pg["lines"],
		"buttons": [{"id": "story_done" if last else "story_next", "text": "踏入山门 · 开始" if last else "继续", "primary": true}],
	})


func _prepare_hub_scene() -> void:
	_clear_run()
	_apply_mood("hub")
	arena.build_hub()
	current_biome = "hub"
	hero.visible = true
	hero.reset_hub(HUB_SPAWN)
	hero.input_enabled = false
	cam_focus = hero.position
	_ensure_master()


func _ensure_master() -> void:
	if master == null:
		master = Hero.new()
		master.name = "MasterGhost"
		add_child(master)
		master.setup(self)
		master.hide_hand_sword()
		_apply_ghost(master.model)
		# 残魂灵光
		var aura := FxUtil.billboard(FxUtil.TEX_DIR + "soft_circle.png", Color(0.32, 0.72, 1.0, 0.42), 3.0, true)
		aura.position = Vector3(0.0, 1.15, 0.0)
		master.add_child(aura)
		var gl := OmniLight3D.new()
		gl.light_color = Color(0.45, 0.82, 1.0)
		gl.light_energy = 1.6
		gl.omni_range = 6.5
		gl.omni_attenuation = 1.3
		gl.position = Vector3(0.0, 1.6, 0.4)
		master.add_child(gl)
		var mp := CPUParticles3D.new()
		mp.amount = 14
		mp.lifetime = 3.4
		mp.preprocess = 2.0
		mp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		mp.emission_sphere_radius = 0.75
		mp.position = Vector3(0.0, 1.1, 0.0)
		mp.direction = Vector3.UP
		mp.spread = 35.0
		mp.gravity = Vector3(0.0, 0.35, 0.0)
		mp.initial_velocity_min = 0.2
		mp.initial_velocity_max = 0.6
		mp.scale_amount_min = 0.08
		mp.scale_amount_max = 0.18
		var qm := QuadMesh.new()
		qm.size = Vector2(1, 1)
		qm.material = FxUtil.billboard_material(FxUtil.SPR_DIR + "sparkle_a.png", Color.WHITE, true, true)
		mp.mesh = qm
		mp.color = Color(0.6, 0.92, 1.0, 0.85)
		mp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		master.add_child(mp)
	master.visible = true
	master.position = arena.HUB_POINTS["master"]
	master.rotation.y = 0.0
	if master.anim != null:
		if master.anim.has_animation("Meditate"):
			master.anim.get_animation("Meditate").loop_mode = Animation.LOOP_LINEAR
			master.anim.play("Meditate", 0.0, 0.55)
		else:
			master.anim.play("Idle", 0.0, 0.6)


func _apply_ghost(model_root: Node3D) -> void:
	if model_root == null:
		return
	var overlay := StandardMaterial3D.new()
	overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay.albedo_color = Color(0.42, 0.82, 1.0, 0.5)
	overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	overlay.cull_mode = BaseMaterial3D.CULL_DISABLED
	overlay.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_set_ghost_recursive(model_root, overlay)


func _set_ghost_recursive(n: Node, overlay: Material) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		mi.material_overlay = overlay
		mi.transparency = 0.62
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_set_ghost_recursive(c, overlay)


func _enter_hub() -> void:
	_prepare_hub_scene()
	state = "hub"
	dialog_open = false
	hero.input_enabled = true
	ui.hide_menu()
	ui.hide_pause()
	ui.hide_result()
	ui.hide_draft()
	ui.hide_dialog()
	ui.hide_hud()
	ui.set_danger(0.0)
	ui.show_hub_hud()
	ui.hide_prompt()
	nearest_hub = ""
	sfx("sfx_wave", 0.4, 0.9)
	var bsub := "夜雾苍茫，故人残魂犹在"
	if int(hub_state.get("boss_slain", 0)) > 0:
		bsub = "血仇初雪 · 山门暂靖"
	ui.banner("青云剑宗 · 山门", bsub, 1.5)


func _on_menu_pressed() -> void:
	# 结算/暂歇 返回山门
	if state == "paused":
		run_lingshi = int(floor(float(run_lingshi) * 0.5)) if run_lingshi > 0 else 0
		hub_state["lingshi"] = int(hub_state.get("lingshi", 0)) + run_lingshi
		run_lingshi = 0
		_save()
	_enter_hub()


func _to_title() -> void:
	_clear_run()
	dialog_open = false
	sfx("sfx_card", 0.5, 0.85)
	ui.hide_pause()
	ui.hide_result()
	ui.hide_hud()
	ui.hide_hub_hud()
	ui.hide_dialog()
	ui.set_danger(0.0)
	state = "menu"
	hero.visible = false
	if master != null:
		master.visible = false
	arena.build_hub()
	current_biome = "hub"
	_apply_mood("hub")
	ui.show_menu(best)


func _on_dialog_choice(id: String) -> void:
	match id:
		"story_next":
			story_page += 1
			_show_story_page()
		"story_done":
			dialog_open = false
			ui.hide_dialog()
			hub_state["story"] = 1
			_save()
			_enter_hub()
		"close":
			dialog_open = false
			ui.hide_dialog()
			if hero != null:
				hero.set_meditating(false)
		"cult_do":
			_do_cultivate()
		"forge_sword":
			_do_forge("sword")
		"forge_robe":
			_do_forge("robe")
		"forge_pendant":
			_do_forge("pendant")
		"descend":
			dialog_open = false
			ui.hide_dialog()
			_save()
			_start_run()


# ---------------------------------------------------------------------------
# HUB INTERACTION
# ---------------------------------------------------------------------------
func _hub_interact(id: String) -> void:
	match id:
		"master":
			_open_master()
		"cultivate":
			_open_cultivate()
		"forge":
			_open_forge()
		"portal":
			_open_portal()


func _hub_interact_nearest() -> void:
	if nearest_hub != "":
		_hub_interact(nearest_hub)


func _open_master() -> void:
	var boss_slain: int = int(hub_state.get("boss_slain", 0))
	var cult: int = int(hub_state.get("cult", 0))
	var sword: int = int(hub_state.get("sword_lv", 0))
	var lines: Array = []
	if boss_slain > 0:
		lines = ["墨甲妖将已诛，血仇初雪。",
			"但墨渊仍在血海深处——他座下尚有八位妖将，一座血蚀魔宫。",
			"继续修炼，继续淬剑。待你结成金丹，为师便告诉你破开血蚀宗的最后一剑。"]
	elif cult <= 0 and sword <= 0:
		lines = ["云逸……你终于归来了。",
			"十年前血夜，墨渊与墨甲妖将踏破山门，三百一十七名同门无一生还。",
			"为师仅余这一缕残魂，困守空山，只为等你归来。",
			"先往静修台打坐，凝练修为；再到铸剑炉，重铸你的青锋；",
			"最后踏南侧古传送阵入妖渊，斩了墨甲妖将——他便是墨渊手中的那把刀。"]
	else:
		lines = ["你的气息又沉稳了几分……",
			"妖渊不等人。养精蓄锐之后，便去会一会墨甲妖将。",
			"记住：他的刀落之处，必有红圈为记，见圈即避。"]
	ui.show_dialog({
		"title": "玄清真人 · 残魂", "sub": "青云剑宗 · 末代掌教", "accent": Color("8fdcff"),
		"lines": lines,
		"buttons": [{"id": "close", "text": "弟子谨记", "primary": true}],
	})
	dialog_open = true
	dialog_mode = "hub"


func _cult_cost() -> int:
	return CULT_BASE + CULT_STEP * int(hub_state.get("cult", 0))


func _forge_cost(key: String) -> int:
	var e: Dictionary = EQUIP[key]
	return int(e["base"]) + int(e["step"]) * int(hub_state.get(str(key) + "_lv", 0))


func _open_cultivate() -> void:
	var cult: int = int(hub_state.get("cult", 0))
	var lingshi: int = int(hub_state.get("lingshi", 0))
	var st: Dictionary = Hero.preview_persistent(hub_state)
	var maxed: bool = cult >= CULT_MAX
	var cost: int = _cult_cost()
	var lines: Array = []
	lines.append("当前境界：第 %d / %d 重 · %s" % [cult, CULT_MAX, str(CULT_NAMES[clampi(cult, 0, CULT_NAMES.size() - 1)])])
	lines.append("气血上限 %d　剑罡 %d　天雷 %d　移速 %.2f" % [int(round(float(st["hp_max"]))), int(round(float(st["atk"]))), int(round(float(st["thunder"]))), float(st["speed"])])
	if maxed:
		lines.append("灵台清明，已至山门残魂所能授之极限。余下的道，须去妖渊里亲自去悟。")
	else:
		lines.append("下一重：气血 +12　剑罡 +1.4　天雷 +2　移速 +0.05")
		lines.append("所需灵石：%d　（库中现有 %d）" % [cost, lingshi])
	ui.show_dialog({
		"title": "静修台 · 打坐修炼", "sub": "以灵石为引，凝练修为（永久生效）",
		"lines": lines,
		"buttons": [
			{"id": "cult_do", "text": ("已是化神一线" if maxed else "打坐修炼（-%d 灵石）" % cost), "primary": true, "disabled": maxed or lingshi < cost},
			{"id": "close", "text": "起身离开"},
		],
	})
	dialog_open = true
	dialog_mode = "hub"


func _open_forge() -> void:
	var lingshi: int = int(hub_state.get("lingshi", 0))
	var lines: Array = []
	var btns: Array = []
	for key in ["sword", "robe", "pendant"]:
		var e: Dictionary = EQUIP[key]
		var lv: int = int(hub_state.get(str(key) + "_lv", 0))
		var cost: int = _forge_cost(key)
		var maxed: bool = lv >= int(e["max"])
		var status := "已淬至极致" if maxed else ("下一重需 %d 灵石" % cost)
		lines.append("「%s」%s · 第 %d / %d 重 —— %s" % [str(e["glyph"]), str(e["name"]), lv, int(e["max"]), status])
		btns.append({"id": "forge_" + str(key), "text": ("%s 已臻圆满" % str(e["name"])) if maxed else ("淬炼%s（-%d 灵石）" % [str(e["name"]), cost]), "primary": lv == 0, "disabled": maxed or lingshi < cost})
	lines.append("剑：剑罡 +4/重，剑气 +5%%/重（三重后穿透 +1）　袍：气血 +16/重，护盾 +6/重")
	lines.append("玉：天雷 +5/重，调息 +0.25/秒·重，修为获取 +6%%/重　　库中灵石 %d" % lingshi)
	btns.append({"id": "close", "text": "离开铸剑炉"})
	ui.show_dialog({
		"title": "铸剑炉 · 炼器升级", "sub": "赤焰未熄，重铸青锋（永久生效，下次入妖渊时生效）",
		"lines": lines, "buttons": btns,
	})
	dialog_open = true
	dialog_mode = "hub"


func _open_portal() -> void:
	var st: Dictionary = Hero.preview_persistent(hub_state)
	var lines: Array = [
		"妖渊三重境：八卦玄台 → 血月竹林 → 妖将殿。",
		"妖潮分五重涌来；每斩妖得修为，顿悟时三选一神通。",
		"墨甲妖将坐镇妖将殿——他便是十年前血洗山门的刽子手。",
		"当前：气血 %d　剑罡 %d　天雷 %d　移速 %.2f" % [int(round(float(st["hp_max"]))), int(round(float(st["atk"]))), int(round(float(st["thunder"]))), float(st["speed"])],
		"随身：青锋剑 %d 重 · 玄墨道袍 %d 重 · 护心玉 %d 重　·　库中灵石 %d" % [int(hub_state.get("sword_lv", 0)), int(hub_state.get("robe_lv", 0)), int(hub_state.get("pendant_lv", 0)), int(hub_state.get("lingshi", 0))],
	]
	ui.show_dialog({
		"title": "古传送阵 · 妖渊入口", "sub": "十年血仇，自今日始", "accent": Color("ff7a8c"),
		"lines": lines,
		"buttons": [
			{"id": "descend", "text": "踏入妖渊 · 开始复仇", "primary": true},
			{"id": "close", "text": "再整备一番"},
		],
	})
	dialog_open = true
	dialog_mode = "hub"


func _do_cultivate() -> void:
	var cult: int = int(hub_state.get("cult", 0))
	var cost: int = _cult_cost()
	if cult >= CULT_MAX or int(hub_state.get("lingshi", 0)) < cost:
		return
	hub_state["lingshi"] = int(hub_state.get("lingshi", 0)) - cost
	hub_state["cult"] = cult + 1
	_save()
	hero.set_meditating(true)
	sfx("sfx_levelup", 0.7)
	ui.flash(Color(0.5, 0.82, 1.0), 0.22, 0.55)
	vfx.level_up(hero.position)
	vfx.ring_pulse(arena.HUB_POINTS["cultivate"], 3.2, Color(0.5, 0.88, 1.0, 0.95), 0.65)
	vfx.float_text(hero.position, "修炼 · " + str(CULT_NAMES[clampi(cult + 1, 0, CULT_NAMES.size() - 1)]), Color(0.74, 0.93, 1.0), 1.1)
	_open_cultivate()


func _do_forge(key: String) -> void:
	var e: Dictionary = EQUIP[key]
	var lv: int = int(hub_state.get(str(key) + "_lv", 0))
	var cost: int = _forge_cost(key)
	if lv >= int(e["max"]) or int(hub_state.get("lingshi", 0)) < cost:
		return
	hub_state["lingshi"] = int(hub_state.get("lingshi", 0)) - cost
	hub_state[str(key) + "_lv"] = lv + 1
	_save()
	sfx("sfx_sword_ring", 0.72, 0.9 + 0.05 * float(lv))
	vfx.ring_pulse(arena.HUB_POINTS["forge"], 3.0, Color(1.0, 0.60, 0.26, 0.95), 0.55)
	vfx.ember_burst(arena.HUB_POINTS["forge"] + Vector3(0.0, 1.2, 0.0), Color(1.0, 0.55, 0.22), 22, 6.0)
	vfx.impact(arena.HUB_POINTS["forge"] + Vector3(0.0, 0.6, 0.0), Vector3.ZERO, Color(1.0, 0.72, 0.4), true)
	vfx.float_text(hero.position + Vector3(0.0, 0.4, 0.0), "%s · 第 %d 重" % [str(e["name"]), lv + 1], Color(1.0, 0.84, 0.5), 1.05)
	_open_forge()


# ===========================================================================
# RUN / STATE TRANSITIONS
# ===========================================================================
func _start_run() -> void:
	_clear_run()
	dialog_open = false
	ui.hide_dialog()
	ui.hide_menu()
	ui.hide_pause()
	ui.hide_result()
	ui.hide_draft()
	ui.hide_hub_hud()
	ui.hide_prompt()
	ui.show_hud()
	if ui.hint_label != null:
		ui.hint_label.modulate.a = 1.0
	if master != null:
		master.visible = false
	hero.visible = true
	state = "playing"
	current_biome = ""
	_set_biome("bagua")
	hero.reset_run()
	hero.input_enabled = true
	hero.position = Vector3.ZERO
	hero.rotation = Vector3.ZERO
	cam_focus = Vector3.ZERO
	run_time = 0.0
	run_lingshi = 0
	wave_index = 0
	kills = 0
	combo = 0
	combo_t = 0.0
	max_combo = 0
	upgrade_levels.clear()
	pending_drafts = 0
	draft_cards.clear()
	boss = null
	hitstop_t = 0.0
	punch_amt = 0.0
	ui.set_danger(0.0)
	_wave_prepare(0)


func _restart_from_ui() -> void:
	_start_run()


func _clear_run() -> void:
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	for s in shots:
		if s.node != null and is_instance_valid(s.node):
			s.node.queue_free()
	shots.clear()
	for p in pickups:
		if p.node != null and is_instance_valid(p.node):
			p.node.queue_free()
	pickups.clear()
	timers.clear()
	boss = null
	wave_active = false
	wave_clearing = false
	wave_spawn_idx = 0
	wave_spawn_t = 0.0
	between_t = 0.0
	end_t = 0.0
	combo = 0
	combo_t = 0.0
	shake_amt = 0.0
	shake_t = 0.0
	punch_amt = 0.0
	hitstop_t = 0.0
	nearest_hub = ""
	ui.hide_draft()
	ui.hide_prompt()
	ui.set_danger(0.0)
	if hero != null:
		hero.reset_run()


func _pause() -> void:
	if state != "playing":
		return
	state = "paused"
	ui.show_pause()


func _resume() -> void:
	if state != "paused":
		return
	ui.hide_pause()
	state = "playing"


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	var kc: int = ke.keycode
	if kc == 0:
		kc = ke.physical_keycode
	if kc == KEY_ESCAPE:
		if state == "playing":
			_pause()
			get_viewport().set_input_as_handled()
		elif state == "paused":
			_resume()
			get_viewport().set_input_as_handled()
		elif (state == "hub" or state == "story") and dialog_open:
			if state == "hub":
				_on_dialog_choice("close")
			get_viewport().set_input_as_handled()
		return
	if state == "story" and dialog_open and (kc == KEY_SPACE or kc == KEY_ENTER or kc == KEY_F):
		_on_dialog_choice("story_done" if story_page >= STORY_INTRO.size() - 1 else "story_next")
		get_viewport().set_input_as_handled()
		return
	if state == "hub" and not dialog_open and (kc == KEY_F or kc == KEY_E):
		if nearest_hub != "":
			_hub_interact(nearest_hub)
			get_viewport().set_input_as_handled()
		return
	if state == "draft":
		if kc == KEY_1 or kc == KEY_KP_1:
			_choose_card(0)
			get_viewport().set_input_as_handled()
		elif kc == KEY_2 or kc == KEY_KP_2:
			_choose_card(1)
			get_viewport().set_input_as_handled()
		elif kc == KEY_3 or kc == KEY_KP_3:
			_choose_card(2)
			get_viewport().set_input_as_handled()


# ===========================================================================
# WAVES
# ===========================================================================
func _wave_prepare(idx: int) -> void:
	wave_index = clampi(idx, 0, WAVES.size() - 1)
	var w: Dictionary = WAVES[wave_index]
	_set_biome(str(w.get("biome", "bagua")))
	wave_active = true
	wave_clearing = false
	wave_spawn_idx = 0
	wave_spawn_t = 0.35
	between_t = 0.0
	ui.banner(str(w["title"]), str(w["sub"]), 1.1)
	sfx("sfx_wave", 0.55)


func _tick_wave(dt: float) -> void:
	if state != "playing":
		return
	if wave_clearing:
		between_t -= dt
		if between_t <= 0.0:
			wave_clearing = false
			_wave_prepare(wave_index + 1)
		return
	if not wave_active:
		return
	var w: Dictionary = WAVES[wave_index]
	var spawns: Array = w["spawns"]
	if wave_spawn_idx < spawns.size():
		wave_spawn_t -= dt
		if wave_spawn_t <= 0.0:
			wave_spawn_t = float(w["time"])
			var entry = spawns[wave_spawn_idx]
			wave_spawn_idx += 1
			_spawn_from_entry(entry)
	elif enemies.is_empty():
		_wave_cleared()


func _spawn_from_entry(entry) -> void:
	var kind := ""
	var opts: Dictionary = {}
	if entry is Dictionary:
		var ed := entry as Dictionary
		kind = str(ed.get("k", "wolf"))
		opts = ed.duplicate()
		opts.erase("k")
	else:
		kind = str(entry)
	spawn_enemy(kind, _spawn_pos(kind), opts)


func _spawn_pos(kind: String) -> Vector3:
	if kind == "boss":
		return Vector3(0.0, 0.0, -5.6)
	for attempt in 24:
		var a := rng.randf() * TAU
		var r := rng.randf_range(7.2, 12.4)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if p.distance_to(hero.position) >= 5.5:
			return p
	var a2 := atan2(hero.position.z, hero.position.x) + PI
	return Vector3(cos(a2), 0.0, sin(a2)) * 11.0


func spawn_enemy(kind: String, pos: Vector3, opts: Dictionary = {}) -> Enemy:
	var e := Enemy.new()
	e.name = "Enemy_%s_%d" % [kind, enemies.size()]
	add_child(e)
	e.setup(self, kind, wave_index + 1, opts)
	e.position = Vector3(pos.x, 0.0, pos.z)
	enemies.append(e)
	if kind == "boss":
		boss = e
		ui.banner("墨甲妖将", "十年前血洗山门的刽子手", 1.3)
		sfx("sfx_boss_roar", 0.95)
		shake(0.45)
		punch(0.3)
	vfx.ring_pulse(e.position, e.radius * 2.4, Color(0.9, 0.25, 0.22, 0.85), 0.5)
	vfx.ink_drops(e.position + Vector3(0, 0.2, 0), 6, 0.26, 3.0)
	return e


func _wave_cleared() -> void:
	wave_active = false
	if wave_index >= WAVES.size() - 1:
		return
	wave_clearing = true
	between_t = 2.2
	run_lingshi += 12
	hero.heal(18.0)
	vfx.ring_pulse(hero.position, 2.3, Color(0.55, 0.95, 0.75, 0.9), 0.6)
	vfx.spark(hero.position + Vector3(0, 0.9, 0), Color(0.6, 1.0, 0.78, 0.9), 10, 4.5, 0.6, 0.24, vfx.spr("sparkle"), true, 2.0)
	sfx("sfx_pickup", 0.55, 1.15)
	ui.banner("妖潮暂退", "调息凝气 · 气血 +18 · 灵石 +12", 1.1)


# ===========================================================================
# MELEE ARC（三段连招的扇形斩击判定 + 刀光 + 顿帧）
# ===========================================================================
func melee_arc(center: Vector3, dir: Vector3, radius: float, arc_deg: float, dmg: float, opts: Dictionary = {}) -> int:
	if state != "playing":
		return 0
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.001:
		d = Vector3.FORWARD
	d = d.normalized()
	var half := deg_to_rad(arc_deg) * 0.5
	var big: bool = bool(opts.get("big", false))
	var fist: bool = bool(opts.get("fist", false))
	var span: float = float(opts.get("arc_span", arc_deg * 2.0))
	# 刀光：以主角为圆心沿出手方向甩出弧形（拳脚不出刀光，改由 hero 播拳风 / 尘土爆点）
	if not fist:
		var src: Vector3 = hero.position if hero != null else center
		vfx.slash_arc(src, d, radius * 1.02, span, Color(0.56, 0.88, 1.0), float(opts.get("tilt", 0.0)), 0.24, float(opts.get("yaw_extra", 0.0)))
	var n := 0
	for e in enemies.duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		var dx: float = e.position.x - center.x
		var dz: float = e.position.z - center.z
		var dist: float = sqrt(dx * dx + dz * dz)
		if dist > radius + e.radius * 0.55:
			continue
		if dist > 0.6:
			var ang: float = acos(clampf((dx * d.x + dz * d.z) / dist, -1.0, 1.0))
			if ang > half + 0.26:
				continue
		var o: Dictionary = opts.duplicate()
		o["dir"] = d
		o["pos"] = e.position
		damage_enemy(e, dmg, o)
		n += 1
	if n > 0:
		if fist:
			# 拳拳到肉：重顿帧 + 强震屏 + 镜头猛压 + 低沉闷响
			hitstop(0.105 if big else 0.062)
			shake(0.46 if big else 0.3)
			punch(0.5 if big else 0.3)
			sfx("sfx_hit", 0.85 if big else 0.62, rng.randf_range(0.82, 0.95) if big else rng.randf_range(0.92, 1.05))
			if big:
				sfx("sfx_slash", 0.34, 0.62)
		else:
			hitstop(0.095 if big else 0.05)
			shake(0.36 if big else 0.2)
			punch(0.32 if big else 0.16)
			sfx("sfx_sword_hit", 0.62 if big else 0.48, rng.randf_range(0.92, 1.06))
	return n


# ===========================================================================
# PROJECTILES
# ===========================================================================
func spawn_shot(kind: String, pos: Vector3, dir: Vector3, opts: Dictionary = {}) -> void:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.001:
		d = Vector3.FORWARD
	d = d.normalized()
	var s := Shot.new()
	s.kind = kind
	s.pos = Vector3(pos.x, 0.0, pos.z)
	s.dir = d
	s.speed = float(opts.get("speed", 10.0))
	s.life = float(opts.get("life", 1.0))
	s.radius = float(opts.get("radius", 0.8))
	s.dmg = float(opts.get("dmg", 10.0))
	s.pierce = int(opts.get("pierce", 1))
	s.size = float(opts.get("size", 1.0))

	if kind == "sword_qi":
		# 剑气：青白弧月贴地飞出，拖一条冷光尾迹
		var yaw := rad_to_deg(atan2(-d.z, d.x))
		var root := Node3D.new()
		root.name = "SwordQi"
		add_child(root)
		root.position = s.pos + Vector3(0.0, 0.14, 0.0)
		var decal: MeshInstance3D = FxUtil.ground_quad(FxUtil.TEX_DIR + "ink_slash.png",
			Color(0.72, 0.95, 1.0, 0.98), Vector2(4.0 * s.size, 2.5 * s.size), true, yaw)
		root.add_child(decal)
		var glow: MeshInstance3D = FxUtil.ground_quad(FxUtil.TEX_DIR + "soft_circle.png",
			Color(0.36, 0.80, 1.0, 0.40), Vector2(4.6 * s.size, 2.8 * s.size), true, yaw)
		glow.position = Vector3(0.0, 0.02, 0.0)
		root.add_child(glow)
		var glint: MeshInstance3D = FxUtil.billboard(FxUtil.SPR_DIR + "sparkle_a.png",
			Color(0.78, 0.98, 1.0, 0.85), 1.4 * s.size, true)
		glint.position = Vector3(0.0, 0.75, 0.0)
		root.add_child(glint)
		s.node = root
	elif kind == "ghost_fire":
		var root2 := Node3D.new()
		root2.name = "GhostFire"
		add_child(root2)
		root2.position = s.pos + Vector3(0.0, 1.05, 0.0)
		var halo: MeshInstance3D = FxUtil.billboard(FxUtil.SPR_DIR + "aura_a.png", Color(0.3, 0.78, 1.0, 0.55), 1.8, true)
		root2.add_child(halo)
		var core: MeshInstance3D = FxUtil.billboard(FxUtil.TEX_DIR + "soft_circle.png", Color(0.72, 0.96, 1.0, 0.95), 0.8, true)
		root2.add_child(core)
		var tip: MeshInstance3D = FxUtil.billboard(FxUtil.SPR_DIR + "star_a.png", Color(0.86, 1.0, 1.0, 0.9), 0.88, true)
		root2.add_child(tip)
		s.node = root2
	shots.append(s)


func _tick_shots(dt: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s: Shot = shots[i]
		s.life -= dt
		var gone := false
		if s.kind == "sword_qi":
			s.pos += s.dir * s.speed * dt
			if s.node != null and is_instance_valid(s.node):
				s.node.position = Vector3(s.pos.x, 0.14 + 0.04 * sin(game_time * 22.0 + float(i)), s.pos.z)
			for e in enemies.duplicate():
				if not is_instance_valid(e) or e.dead:
					continue
				if s.hit.has(e.get_instance_id()):
					continue
				var dx: float = e.position.x - s.pos.x
				var dz: float = e.position.z - s.pos.z
				var rr: float = s.radius + e.radius * 0.7
				if dx * dx + dz * dz <= rr * rr:
					s.hit[e.get_instance_id()] = true
					damage_enemy(e, s.dmg, {
						"kind": "sword_qi", "hit_vfx": "qi", "knock": 3.5, "dir": s.dir, "big": s.size > 1.1,
					})
					if s.hit.size() >= s.pierce:
						gone = true
						break
			if s.life <= 0.0 or Vector2(s.pos.x, s.pos.z).length() > ARENA_LIMIT + 2.5:
				gone = true
		elif s.kind == "ghost_fire":
			s.pos += s.dir * s.speed * dt
			if s.node != null and is_instance_valid(s.node):
				s.node.position = Vector3(s.pos.x, 1.05 + 0.08 * sin(game_time * 9.0 + float(i) * 1.7), s.pos.z)
			if state == "playing" and not hero.dead:
				var hx: float = hero.position.x - s.pos.x
				var hz: float = hero.position.z - s.pos.z
				if hx * hx + hz * hz <= (s.radius + 0.5) * (s.radius + 0.5):
					hurt_hero(s.dmg, s.pos)
					vfx.flip(7, s.pos + Vector3(0.0, 0.9, 0.0), 2.0, true, Color(0.6, 0.95, 1.0, 0.95))
					vfx.spark(s.pos + Vector3(0.0, 0.9, 0.0), Color(0.65, 0.95, 1.0, 0.9), 5, 4.0, 0.3, 0.2, vfx.spr("sparkle"))
					gone = true
			if s.life <= 0.0 or Vector2(s.pos.x, s.pos.z).length() > ARENA_LIMIT + 2.0:
				if s.life <= 0.0:
					vfx.flip(7, s.pos + Vector3(0.0, 1.0, 0.0), 1.6, true, Color(0.5, 0.9, 1.0, 0.85))
				gone = true
		if gone:
			if s.node != null and is_instance_valid(s.node):
				s.node.queue_free()
			shots.remove_at(i)


# ===========================================================================
# THUNDER (天雷诀 / 星陨 / 雷链 / 雷罚)
# ===========================================================================
func cast_thunder(pos: Vector3, radius: float, dmg: float, delay: float = 0.42, opts: Dictionary = {}) -> void:
	var p := Vector3(pos.x, 0.0, pos.z)
	var silent: bool = bool(opts.get("silent", false))
	if not silent and delay > 0.05:
		vfx.telegraph(p, radius, delay, Color(1.0, 0.80, 0.36))
		sfx("sfx_thunder_ready", 0.5, 1.05)
	var d: float = maxf(0.0, delay)
	schedule(d, func() -> void: _thunder_impact(p, radius, dmg, opts))


func _thunder_impact(p: Vector3, radius: float, dmg: float, flags: Dictionary) -> void:
	var small: bool = bool(flags.get("small", false))
	var meteor: bool = bool(flags.get("meteor", false))
	var gold := Color(1.0, 0.86, 0.45)
	if small:
		vfx.thunder_strike(p, radius * 0.85, gold)
		sfx("sfx_thunder", 0.3, 1.35)
	else:
		vfx.thunder_strike(p, radius, gold)
		sfx("sfx_thunder", 0.82, 1.15 if meteor else 1.0)
		shake(0.46 if meteor else 0.34)
		punch(0.42 if meteor else 0.3)
		hitstop(0.05)
		if meteor:
			vfx.flip(10, p + Vector3(0.0, 0.8, 0.0), radius * 2.4, true, Color(0.85, 0.95, 1.0, 0.9), 38.0)
	area_damage(p, radius, dmg, {
		"kind": "thunder", "hit_vfx": "spark", "color": gold,
		"stun": 0.22 if meteor else 0.12, "big": dmg >= 30.0,
	})

	# 雷链
	if not small and not bool(flags.get("no_chain", false)) and hero.thunder_chains > 0:
		var cands: Array = []
		for e in enemies:
			if is_instance_valid(e) and not e.dead:
				var dd: float = Vector2(e.position.x - p.x, e.position.z - p.z).length()
				if dd <= 6.2 and dd > 0.25:
					cands.append([dd, e])
		cands.sort_custom(func(a, b) -> bool: return float(a[0]) < float(b[0]))
		var n: int = mini(hero.thunder_chains, cands.size())
		for ci in n:
			var te: Enemy = cands[ci][1]
			_chain_strike(te.position, dmg * 0.5, 0.14 + 0.16 * float(ci))

	# 雷罚
	if not small and not bool(flags.get("no_punish", false)) and hero.thunder_punish > 0 and state == "playing":
		for pi in hero.thunder_punish:
			var off := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0))
			if off.length() < 0.05:
				off = Vector3(0.6, 0.0, 0.3)
			off = off.normalized() * radius * rng.randf_range(0.45, 1.05)
			_punish_bolt(p + off, radius * 0.7, dmg * 0.6, 0.26 + 0.2 * float(pi) + rng.randf() * 0.12, pi)


func _punish_bolt(tp: Vector3, radius: float, dmg: float, delay: float, idx: int) -> void:
	vfx.telegraph(tp, radius, delay, Color(1.0, 0.78, 0.36))
	schedule(delay, func() -> void:
		var c := Color(1.0, 0.8, 0.42)
		vfx.thunder_strike(tp, radius, c)
		sfx("sfx_thunder", 0.36, 1.28 + 0.06 * float(idx))
		shake(0.18)
		area_damage(tp, radius, dmg, {"kind": "thunder", "hit_vfx": "spark", "color": c, "small": true}))


func _chain_strike(to: Vector3, dmg: float, delay: float) -> void:
	schedule(delay, func() -> void:
		var c := Color(0.72, 0.9, 1.0)
		vfx.lightning(to, c, 4.0)
		vfx.flip(7, to + Vector3(0.0, 0.7, 0.0), 2.4, true, Color(0.75, 0.93, 1.0, 0.9), 40.0)
		sfx("sfx_thunder", 0.32, 1.42)
		area_damage(to, 1.9, dmg, {"kind": "thunder", "hit_vfx": "spark", "color": c, "small": true}))


# ===========================================================================
# DAMAGE
# ===========================================================================
func damage_enemy(e: Enemy, amount: float, opts: Dictionary = {}) -> void:
	if e == null or not is_instance_valid(e) or e.dead:
		return
	if state != "playing":
		return
	var kind: String = str(opts.get("kind", "hit"))
	var crit: bool = rng.randf() < 0.12 and kind != "thorns"
	var amt: float = maxf(1.0, amount * (1.65 if crit else 1.0))
	e.take_damage(amt, opts)
	if not is_instance_valid(e) or e.dead:
		if crit:
			vfx.float_text(e.position + Vector3(0.0, 1.3, 0.0), str(int(round(amt))) + "!", Color("ffd24a"), 1.25, true)
		return
	# hit feedback
	var hv: String = str(opts.get("hit_vfx", "qi"))
	var big: bool = bool(opts.get("big", false))
	var pos := e.position
	var num_col := Color(1.0, 0.97, 0.9)
	var num_size := 0.86
	var dirv: Vector3 = opts.get("dir", Vector3.ZERO)
	match hv:
		"fist":
			# 拳脚命中：暖金冲击核 + 震荡环 + 放射火星 + 余烬 + 沿出拳方向的迸射火花 + 墨金墨爆
			vfx.impact(pos, dirv, Color(1.0, 0.84, 0.55), big)
			vfx.hit_burst(pos, big)
			vfx.spark(pos + Vector3(0.0, 0.95, 0.0), Color(1.0, 0.94, 0.8, 0.95), 8 if big else 5, 8.5, 0.24, 0.2, vfx.spr("sparkle"), true, -2.0)
			vfx.ink_drops(pos + Vector3(0.0, 0.75, 0.0), 5 if big else 3, 0.24, 4.2)
			num_col = Color("fff0d2")
			num_size = 1.12 if big else 0.94
		"slash":
			# 近战斩击：冲击白核 + 环 + 火星 + 余烬 + 刀口方向火花
			vfx.impact(pos, dirv, Color(1.0, 0.88, 0.66) if not big else Color(1.0, 0.92, 0.7), big)
			num_col = Color("ffe9b8")
			num_size = 1.0
		"qi":
			vfx.hit_spark(pos + Vector3(0.0, 0.15, 0.0), Color(0.72, 0.96, 1.0, 0.95), 2.3 if big else 1.7)
			vfx.ember_burst(pos + Vector3(0.0, 0.5, 0.0), Color(0.55, 0.85, 1.0), 5, 3.0)
			num_col = Color("eaf7ff")
			num_size = 1.05 if big else 0.88
		"spark":
			var c := Color(1.0, 0.86, 0.45)
			if opts.has("color"):
				c = opts["color"]
			vfx.flip(7, pos + Vector3(0.0, 0.85, 0.0), 1.9 if big else 1.5, true, Color(c.r, c.g, c.b, 0.9), 46.0)
			vfx.spark(pos + Vector3(0.0, 0.95, 0.0), Color(c.r, c.g, c.b, 0.95), 6 if big else 4, 6.0, 0.3, 0.22, vfx.spr("star"))
			vfx.ember_burst(pos + Vector3(0.0, 0.6, 0.0), c, 6, 3.5)
			num_col = Color("ffd978")
			num_size = 1.12 if big else 0.9
		"sword":
			vfx.spark(pos + Vector3(0.0, 1.0, 0.0), Color(0.8, 0.96, 1.0, 0.95), 4, 5.5, 0.24, 0.18, vfx.spr("sparkle"))
			vfx.flip(14, pos + Vector3(0.0, 1.0, 0.0), 1.3, true, Color(0.8, 0.98, 1.0, 0.85), 48.0)
			num_col = Color("bff1ff")
			num_size = 0.74
		"ink":
			var c2 := Color(0.95, 0.8, 0.5)
			if opts.has("color"):
				c2 = opts["color"]
			vfx.ink_drops(pos + Vector3(0.0, 0.8, 0.0), 5, 0.28, 4.0)
			vfx.spark(pos + Vector3(0.0, 1.0, 0.0), Color(c2.r, c2.g, c2.b, 0.95), 5, 4.5, 0.3, 0.22, vfx.spr("star"))
			num_col = Color("ffe2a8")
			num_size = 0.85
		_:
			vfx.spark(pos + Vector3(0.0, 1.0, 0.0), Color(0.95, 0.9, 0.82, 0.9), 4, 4.0, 0.3, 0.2, vfx.spr("sparkle"))
			num_size = 0.85
	var tcol: Color = Color("ffd24a") if crit else num_col
	vfx.float_text(pos + Vector3(0.0, 0.55, 0.0), str(int(round(amt))) + ("!" if crit else ""), tcol, num_size, crit)
	if big and kind == "thunder":
		vfx.ink_drops(pos + Vector3(0.0, 0.6, 0.0), 5, 0.3, 5.0)
	if big:
		shake(0.14)


func area_damage(center: Vector3, radius: float, amount: float, opts: Dictionary = {}) -> int:
	if state != "playing":
		return 0
	var n := 0
	for e in enemies.duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		var dx: float = e.position.x - center.x
		var dz: float = e.position.z - center.z
		if dx * dx + dz * dz <= (radius + e.radius * 0.6) * (radius + e.radius * 0.6):
			var o: Dictionary = opts.duplicate()
			if not o.has("dir"):
				o["dir"] = e.position - center
			damage_enemy(e, amount, o)
			n += 1
	return n


func hurt_hero(amount: float, from_pos: Vector3 = Vector3.ZERO) -> void:
	if state != "playing" or hero == null or hero.dead:
		return
	if hero.invuln_t > 0.0:
		return
	hero.take_damage(amount, from_pos)
	if hero.dead:
		return
	shake(minf(0.55, 0.2 + amount * 0.014))
	hitstop(0.04)
	punch(0.22)
	ui.flash(Color(0.75, 0.10, 0.08), 0.24, 0.32)
	sfx("sfx_hurt", 0.6, rng.randf_range(0.95, 1.06))


func on_enemy_killed(e: Enemy) -> void:
	if not enemies.has(e):
		return
	enemies.erase(e)
	if e == boss:
		boss = null
	var pos := e.position
	var kind := e.kind
	var is_boss := e.is_boss
	var is_elite := e.is_elite
	var xp_val := e.xp
	vfx.death_burst(pos, kind, is_boss)
	kills += 1
	combo += 1
	combo_t = 3.0
	max_combo = maxi(max_combo, combo)
	# 灵石
	var gain: int = 3
	if kind == "puppet":
		gain = 5
	elif kind == "boss":
		gain = 80
	if is_elite:
		gain *= 2
	run_lingshi += gain
	if hero != null and hero.kill_max > 0 and not hero.dead:
		hero.kill_stacks = mini(hero.kill_max, hero.kill_stacks + 1)
	if is_boss:
		e.queue_free()
		sfx("sfx_boss_slam", 0.9, 0.78)
		hitstop(0.16)
		punch(0.6)
		_begin_victory()
		return
	hitstop(0.03)
	sfx("sfx_die", 0.3, rng.randf_range(0.9, 1.14))
	var n_drop: int = 1
	if xp_val >= 9.0:
		n_drop = 2
	if is_elite:
		n_drop = 4
	for i in n_drop:
		spawn_pickup(pos, "xp", xp_val / float(n_drop))
	if rng.randf() < 0.06:
		spawn_pickup(pos, "heal", 12.0)
	e.queue_free()


func _begin_victory() -> void:
	if state != "playing":
		return
	state = "ending"
	end_t = 2.3
	hero.input_enabled = false
	if hero != null:
		hero.action_lock = 0.0
		hero.play_action("Victory", 2.4, 1.0)
	# turn any leftover minions into drifting spirit orbs
	for e in enemies.duplicate():
		if is_instance_valid(e):
			vfx.death_burst(e.position, e.kind, false)
			spawn_pickup(e.position, "xp", e.xp)
			enemies.erase(e)
			e.queue_free()
	boss = null
	vfx.level_up(hero.position)
	vfx.ring_pulse(hero.position, 5.5, Color(1.0, 0.86, 0.5, 0.95), 0.9)
	sfx("sfx_levelup", 0.85)
	shake(0.75)
	punch(0.5)
	ui.flash(Color(1.0, 0.9, 0.62), 0.5, 0.8)
	ui.banner("妖将伏诛", "血仇初雪 · 此劫已渡", 0.85)


func _on_hero_died() -> void:
	if state != "playing":
		return
	state = "dying"
	end_t = 2.0
	hitstop_t = 0.0
	ui.set_danger(0.0)
	ui.flash(Color(0.72, 0.1, 0.08), 0.36, 0.62)
	sfx("sfx_lose", 0.75)
	shake(0.6)
	vfx.death_burst(hero.position, "wolf", false)
	vfx.ink_drops(hero.position + Vector3(0.0, 0.8, 0.0), 18, 0.4, 7.0)


func shake(amount: float, dur: float = 0.32) -> void:
	shake_amt = minf(1.4, maxf(shake_amt, amount))
	shake_dur = dur
	shake_t = dur


func punch(amount: float) -> void:
	punch_amt = minf(0.7, maxf(punch_amt, amount))


func hitstop(t: float) -> void:
	hitstop_t = maxf(hitstop_t, t)


func sfx(sfx_name: String, vol: float = 1.0, pitch: float = 1.0) -> void:
	if not stream_cache.has(sfx_name):
		var p := "res://assets/audio/%s.wav" % sfx_name
		if ResourceLoader.exists(p):
			stream_cache[sfx_name] = load(p)
		else:
			stream_cache[sfx_name] = null
	var st = stream_cache[sfx_name]
	if st == null or audio_players.is_empty():
		return
	var pl: AudioStreamPlayer = audio_players[audio_idx]
	audio_idx = (audio_idx + 1) % audio_players.size()
	pl.stream = st
	pl.volume_db = linear_to_db(clampf(vol, 0.001, 2.0))
	pl.pitch_scale = clampf(pitch, 0.5, 2.2)
	pl.play()


# ===========================================================================
# PICKUPS
# ===========================================================================
func spawn_pickup(pos: Vector3, kind: String, val: float) -> void:
	var p := Pickup.new()
	p.kind = kind
	p.val = val
	p.phase = rng.randf() * TAU
	var root := Node3D.new()
	root.name = "Pickup_" + kind
	add_child(root)
	if kind == "xp":
		root.add_child(FxUtil.billboard(FxUtil.TEX_DIR + "soft_circle.png", Color(0.32, 0.82, 0.92, 0.5), 1.15, true))
		root.add_child(FxUtil.billboard(FxUtil.SPR_DIR + "star_a.png", Color(0.62, 0.96, 1.0, 0.95), 0.62, true))
	else:
		root.add_child(FxUtil.billboard(FxUtil.TEX_DIR + "soft_circle.png", Color(0.32, 0.9, 0.62, 0.5), 1.1, true))
		root.add_child(FxUtil.billboard(FxUtil.SPR_DIR + "sparkle_a.png", Color(0.62, 1.0, 0.78, 0.95), 0.7, true))
	root.position = Vector3(pos.x, 0.95, pos.z)
	root.scale = Vector3.ONE * 0.2
	p.node = root
	var a := rng.randf() * TAU
	var sp := rng.randf_range(2.0, 4.4)
	p.vel = Vector3(cos(a) * sp, rng.randf_range(3.4, 5.2), sin(a) * sp)
	p.t = rng.randf_range(0.26, 0.4)
	p.age = 0.0
	pickups.append(p)


func _tick_pickups(dt: float) -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var p: Pickup = pickups[i]
		var node: Node3D = p.node
		if node == null or not is_instance_valid(node):
			pickups.remove_at(i)
			continue
		p.age += dt
		var hx: float = hero.position.x - node.position.x
		var hz: float = hero.position.z - node.position.z
		var dist_h: float = sqrt(hx * hx + hz * hz)
		if p.t > 0.0:
			p.t -= dt
			p.vel.y -= 16.0 * dt
			node.position += p.vel * dt
			if node.position.y < 0.55:
				node.position.y = 0.55
				if p.vel.y < -1.2:
					p.vel.y = -p.vel.y * 0.35
				else:
					p.vel.y = 0.0
				p.vel.x *= 0.6
				p.vel.z *= 0.6
			if p.t <= 0.0:
				node.position.y = 0.55
		elif state == "playing" and not hero.dead:
			var pull: float = clampf(1.0 - dist_h / 7.5, 0.0, 1.0)
			var spd: float = lerpf(5.5, 19.0, pull * pull)
			var inv: float = 1.0 / maxf(0.001, dist_h)
			node.position.x += hx * inv * spd * dt
			node.position.z += hz * inv * spd * dt
			node.position.y = lerpf(node.position.y, 0.95, clampf(dt * 6.0, 0.0, 1.0))
		var sc: float = (1.0 + 0.1 * sin(game_time * 7.0 + p.phase)) * clampf(p.age * 7.0, 0.2, 1.0)
		node.scale = Vector3(sc, sc, sc)
		if state == "playing" and not hero.dead and p.t <= 0.0 and dist_h <= 0.92:
			var fx_pos := Vector3(node.position.x, 1.0, node.position.z)
			if p.kind == "xp":
				hero.gain_xp(p.val)
				if rng.randf() < 0.3:
					sfx("sfx_pickup", 0.2, rng.randf_range(1.08, 1.4))
				vfx.spark(fx_pos, Color(0.6, 0.95, 1.0, 0.9), 3, 2.5, 0.25, 0.16, vfx.spr("sparkle"))
			else:
				hero.heal(p.val)
				vfx.heal_burst(hero.position)
				sfx("sfx_pickup", 0.6, 0.95)
			node.queue_free()
			pickups.remove_at(i)


# ===========================================================================
# LEVEL UP / DRAFT
# ===========================================================================
func on_level_up() -> void:
	pending_drafts += 1
	if vfx != null and hero != null:
		vfx.level_up(hero.position)
		vfx.float_text(hero.position, "突破 · " + hero.realm(), Color(1.0, 0.9, 0.6), 1.15, true)
	sfx("sfx_levelup", 0.78)
	ui.flash(Color(1.0, 0.9, 0.62), 0.26, 0.45)
	if state == "playing":
		_open_draft()


func _open_draft() -> void:
	state = "draft"
	hero.input_enabled = false
	draft_cards = _roll_cards(3)
	if draft_cards.is_empty():
		pending_drafts = 0
		state = "playing"
		hero.input_enabled = true
		return
	ui.show_draft(draft_cards)


func _roll_cards(n: int) -> Array:
	var pool: Array = []
	for up in UPGRADES:
		var id: String = str(up["id"])
		var lv: int = int(upgrade_levels.get(id, 0))
		if lv < int(up["max"]):
			pool.append(up)
	var out: Array = []
	for k in n:
		if pool.is_empty():
			break
		var total := 0.0
		for up in pool:
			total += float(RARITY[int(up["rarity"])]["weight"])
		var r := rng.randf() * total
		var pick: Dictionary = pool[0]
		for up in pool:
			r -= float(RARITY[int(up["rarity"])]["weight"])
			if r <= 0.0:
				pick = up
				break
		pool.erase(pick)
		var id2: String = str(pick["id"])
		var lv2: int = int(upgrade_levels.get(id2, 0))
		var rar: Dictionary = RARITY[int(pick["rarity"])]
		out.append({
			"id": id2,
			"name": str(pick["name"]),
			"glyph": str(pick["glyph"]),
			"desc": str(pick["desc"]),
			"rarity": int(pick["rarity"]),
			"rarity_char": str(rar["char"]),
			"rarity_name": str(rar["name"]),
			"color": rar["color"],
			"level_text": "初悟" if lv2 <= 0 else "第%s重" % _cn_num(lv2 + 1),
		})
	return out


func _cn_num(n: int) -> String:
	if n >= 0 and n < CN_NUM.size():
		return CN_NUM[n]
	return str(n)


func _choose_card(index: int) -> void:
	if state != "draft":
		return
	if index < 0 or index >= draft_cards.size():
		return
	var card: Dictionary = draft_cards[index]
	var id: String = str(card["id"])
	upgrade_levels[id] = int(upgrade_levels.get(id, 0)) + 1
	hero.apply_upgrade(id)
	ui.hide_draft()
	sfx("sfx_card", 0.8)
	var col: Color = card["color"]
	vfx.ring_pulse(hero.position, 2.4, Color(col.r, col.g, col.b, 0.95), 0.5)
	vfx.flip(7, hero.position + Vector3(0.0, 0.9, 0.0), 2.6, true, Color(col.r, col.g, col.b, 0.8), 40.0)
	vfx.float_text(hero.position, "悟 · " + str(card["name"]), col, 1.05)
	pending_drafts = maxi(0, pending_drafts - 1)
	if pending_drafts > 0:
		_open_draft()
	else:
		draft_cards.clear()
		state = "playing"
		hero.input_enabled = true


# ===========================================================================
# RESULT
# ===========================================================================
func _fmt_time(sec: float) -> String:
	var total: int = int(round(sec))
	return "%02d:%02d" % [total / 60, total % 60]


func _total_upgrades() -> int:
	var n := 0
	for k in upgrade_levels:
		n += int(upgrade_levels[k])
	return n


func _show_result(win: bool) -> void:
	var hp_ratio: float = clampf(hero.hp / maxf(1.0, hero.hp_max), 0.0, 1.0)
	var stars := 0
	var rating := "凡夫"
	if win:
		if hp_ratio >= 0.55:
			stars = 3
			rating = "天仙之姿"
		else:
			stars = 2
			rating = "真仙之姿"
	elif wave_index >= 2:
		stars = 1
		rating = "散仙之姿"
	# --- 灵石入库 / 复仇进度 ---
	hub_state["runs"] = int(hub_state.get("runs", 0)) + 1
	hub_state["lingshi"] = int(hub_state.get("lingshi", 0)) + run_lingshi
	if win:
		hub_state["boss_slain"] = int(hub_state.get("boss_slain", 0)) + 1
	# --- persist bests ---
	best["runs"] = int(best.get("runs", 0)) + 1
	var prev_stars: int = int(best.get("best_stars", 0))
	var prev_level: int = int(best.get("best_level", 0))
	var new_best_text := ""
	if win:
		var bt: float = float(best.get("best_time", 0.0))
		if bt <= 0.0 or run_time < bt - 0.01:
			best["best_time"] = run_time
			new_best_text = "新纪录 · 斩将用时 %s　·　血仇初雪，复仇第一步已踏出" % _fmt_time(run_time)
		else:
			new_best_text = "山门志 · 最佳斩将用时 %s　·　血仇初雪" % _fmt_time(bt)
	else:
		new_best_text = "道途未竟 · 灵石 +%d 已携归山门，以利再战" % run_lingshi
	if stars > prev_stars:
		best["best_stars"] = stars
	if hero.level > prev_level:
		best["best_level"] = hero.level
		if win:
			new_best_text += "　·　最高境界 %s" % hero.realm()
	_save()
	# --- present ---
	ui.hide_draft()
	ui.hide_pause()
	ui.hide_hud()
	ui.hide_hub_hud()
	ui.set_danger(0.0)
	state = "result"
	hitstop_t = 0.0
	var sub := "血仇初雪 · 墨甲妖将授首，墨渊仍在血海深处"
	if win and stars == 2:
		sub = "妖将虽诛，气血未复——归山门调息再战"
	elif not win:
		sub = "道途未竟 · 魂归山门，师魂犹在等你"
	var stats: Array = [
		["境界", "%s　Lv.%d" % [hero.realm(), hero.level]],
		["斩妖", "%d" % kills],
		["用时", _fmt_time(run_time)],
		["最高连斩", "×%d" % max_combo],
		["抵达", str(WAVES[clampi(wave_index, 0, WAVES.size() - 1)]["title"])],
		["领悟神通", "%d 重" % _total_upgrades()],
		["所获灵石", "+%d（已归山门库房）" % run_lingshi, "gold"],
	]
	ui.show_result({
		"win": win, "sub": sub, "rating": rating, "stars": stars,
		"new_best": new_best_text, "stats": stats,
	})
	sfx("sfx_win" if win else "sfx_lose", 0.8)
	if win:
		ui.flash(Color(1.0, 0.92, 0.7), 0.32, 0.7)