extends Node3D
## 墨仙途 Ink Immortal — 中国仙侠版《哈迪斯》.
## 山门枢纽 (hub: 闲逛 / 师魂对话 / 静修台修炼 / 铸剑炉炼器 / 古传送阵) →
## 妖渊三重境 (八卦玄台 → 血月竹林 → 妖将殿) 5 重妖潮 + 墨甲妖将 →
## 18 神通三选一 / 三段武打连招 / hit-stop 顿帧 / 镜头推拉 / 复仇主线.

const ARENA_LIMIT := 13.6
const CN_NUM := ["零", "一", "二", "三", "四", "五", "六", "七", "八", "九"]
const HUB_SPAWN := Vector3(0.0, 0.0, 0.9)
## 哈迪斯式 45° 斜角俯视机位：水平半径 R（沿 +X+Z 45° 方向）+ 高度 H，俯角 = atan(H/R)
const CAM_BATTLE_R := 15.6     # 战斗：俯角 ≈ 43°
const CAM_BATTLE_H := 14.6
const CAM_HUB_R := 20.6        # 山门：俯角 ≈ 39°，更广
const CAM_HUB_H := 16.6
const CULT_MAX := 10
const CULT_BASE := 40
const CULT_STEP := 30
const CULT_NAMES := ["初入山门", "引气入体", "炼气小成", "炼气大成", "筑基初期", "筑基大成", "金丹初成", "金丹圆满", "元婴初现", "元婴圆满", "化神一线"]

const HUB_RADIUS := {"master": 2.7, "cultivate": 2.6, "forge": 3.0, "portal": 3.0, "relics": 2.7, "secret_sword": 2.3, "secret_crypt": 2.6}
const P9D = preload("res://scripts/p9_data.gd")
const P9DungeonScript = preload("res://scripts/p9_dungeon.gd")

const HUB_PROMPTS := {
	"master": "F · 参拜师魂 · 玄清真人",
	"cultivate": "F · 静修台 · 打坐修炼",
	"forge": "F · 铁匠铺 · 打造兵刃 / 淬炼装备",
	"bd_hub": "F · 天机碑 · 技能树 / 功法与装备 BD（或按 B）",
	"portal": "F · 古传送阵 · 入妖渊",
	"relics": "F · 墨宝阁 · 装配墨宝 / 墨灵化形",
	"secret_sword": "F · 剑冢秘境 · 百兵试炼（胜则灵石 +50）",
	"secret_crypt": "F · 黄泉陵墓 · 古墓除煞（胜则灵石 +50）",
}
## 《墨境》式构筑常量
const RELIC_SLOTS := 2
const RELIC_MAX_LV := 3
const SHOP_REFRESH_COST := 15
const TRIB_TOTAL := 7.0
const WAVE_ELITE_BONUS := [{"k": "wolf", "elite": true}, {"k": "puppet", "elite": true}]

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
	var color := Color(1.0, 0.9, 0.8)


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
const GH_VFX_SCRIPT = preload("res://scripts/vfx_lib/gh_vfx.gd")
var gh = null
var secret_active := false
var secret_biome := ""
var secret_spawn_interval := 0.5
var _hit_cloth_cd := 0.0
var cam: Camera3D = null
var sun: DirectionalLight3D = null
var fill_light: DirectionalLight3D = null
var dungeon: Node = null
var dungeon_active := false
var dungeon_floor := 1
var dungeon_biome := "yizhuang"
var loot_feed: Array = []
var p9_projs: Array = []
var p9_orbiters: Array = []
var p9_domains: Array = []
var p9_meteors: Array = []
var p9_fx_nodes: Array = []
var p9_persist_shrine_idx := -1
var bag_sell_mode := false
var hero_light: OmniLight3D = null
var blade_light: OmniLight3D = null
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
var hub_state: Dictionary = {"lingshi": 0, "cult": 0, "sword_lv": 0, "robe_lv": 0, "pendant_lv": 0, "story": 0, "boss_slain": 0, "runs": 0, "relic_eq": "zhuque,baihu", "relic_unlocked": "zhuque,baihu"}
var run_lingshi := 0
var dialog_open := false
var dialog_mode := ""
var story_page := 0
var nearest_hub := ""

# ---- 《墨境》式构筑：墨宝 / 墨灵 / 奇珍 / 丹药 / 择路 / 渡劫 ----
var relics: Array = []              # 局内已装配墨宝 id（≤ 2）
var relic_lv: Dictionary = {}       # 墨宝 id -> 1..3 重
var relic_cd: Array = [0.0, 0.0]    # 两槽主动技冷却
var curio_lv: Dictionary = {}       # 奇珍 id -> 数量
var pet: InkPet = null
var burn_mult := 1.0
var relic_cd_mult := 1.0
var abnormal_hits: Dictionary = {}  # 织光梭：妖物 eid -> 累计异常次数
var route_cards: Array = []
var route_next: Array = []
var shop_wares: Array = []
var shop_heal_bought := false
var next_wave_elite := false
var wave_elite := false
var wave_spawns: Array = []
var trib_active := false
var trib_t := 0.0
var trib_bolt_t := 0.0
var trib_wave := 0

# ---- entities ----
var enemies: Array = []
var corpses: Array = []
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
# ---- P2 打击感：trauma 震屏 / 方向 punch / FOV kick / 慢动作收尾 / impact frame / 暴击标记 ----
var trauma := 0.0
var punch_dir := Vector3.ZERO
var fov_kick := 0.0
var slowmo_t := 0.0
var hit_was_crit := false
const BASE_FOV := 38.0

# ---- rng / audio / save ----
var rng := RandomNumberGenerator.new()
var audio_idx := 0
var stream_cache: Dictionary = {}

# ---- P7 BGM / 环境音 / 鸟鸣 ----
var bgm_players: Array = []
var bgm_front := 0
var bgm_cur_id := ""
var bgm_keys: Array = ["", ""]
var bgm_fades: Array = [0.0, 0.0]
var bgm_targets: Array = [0.0, 0.0]
var bgm_track_vol: Array = [1.0, 1.0]
var bgm_cache: Dictionary = {}
var bgm_elapsed := 0.0
var hub_bgm_idx := 0
var battle_bgm_idx := 0
var boss_phase2 := false
var amb_players: Array = []
var amb_front := 0
var amb_cur_key := ""
var amb_keys: Array = ["", ""]
var amb_fades: Array = [0.0, 0.0]
var amb_track_vol: Array = [1.0, 1.0]
var amb_cache: Dictionary = {}
var bird_player: AudioStreamPlayer = null
var bird_streams: Array = []
var bird_cd := 4.5
var _baihu_temp_sword_at := 0

const BGM_DIR := "res://assets/audio/bgm/"
const BGM_CROSS_RATE := 0.62
const BGM_CATALOG := {
	"menu": {"file": "km_despair_triumph.mp3", "loop": true, "vol": 0.88},
	"hub_1": {"file": "km_eastern_thought.mp3", "loop": false, "vol": 0.95},
	"hub_2": {"file": "km_ishikari_lore.mp3", "loop": false, "vol": 0.95},
	"hub_3": {"file": "km_arid_foothills.mp3", "loop": false, "vol": 0.95},
	"battle_1": {"file": "km_asian_drums.mp3", "loop": true, "vol": 0.86},
	"battle_2": {"file": "km_shenyang.mp3", "loop": true, "vol": 0.88},
	"battle_3": {"file": "km_the_descent.mp3", "loop": true, "vol": 0.88},
	"swordtomb": {"file": "km_rising_tide.mp3", "loop": true, "vol": 0.90},
	"crypt": {"file": "km_ossuary_air.mp3", "loop": true, "vol": 0.88},
	"boss_1": {"file": "km_five_armies.mp3", "loop": true, "vol": 0.98},
	"boss_2": {"file": "km_clash_defiant.mp3", "loop": true, "vol": 0.98},
}
var save_path := "user://save.cfg"
var best: Dictionary = {"best_level": 0, "best_stars": 0, "best_time": 0.0, "runs": 0}
var hero_skin := "sword"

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
	_refresh_skin_ui()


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
		"relic_1": [KEY_1],
		"relic_2": [KEY_2],
		"heavy_strike": [KEY_SHIFT, KEY_V],
		"parry": [KEY_C],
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
	hub_state["relic_eq"] = str(cf.get_value("hub", "relic_eq", str(hub_state.get("relic_eq", "zhuque,baihu"))))
	hub_state["relic_unlocked"] = str(cf.get_value("hub", "relic_unlocked", str(hub_state.get("relic_unlocked", "zhuque,baihu"))))
	hero_skin = str(cf.get_value("hub", "hero_skin", "sword"))
	if not Hero.HERO_SCENES.has(hero_skin):
		hero_skin = "sword"
	_p9_persist(cf, false)
	_p9_ensure_hub_defaults()
	hero_skin = str(hub_state.get("class_id", hero_skin)) if str(hub_state.get("class_id", "sword")) in P9D.CLASS_ORDER else hero_skin


func _save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("best", "level", int(best.get("best_level", 0)))
	cf.set_value("best", "stars", int(best.get("best_stars", 0)))
	cf.set_value("best", "time", float(best.get("best_time", 0.0)))
	cf.set_value("best", "runs", int(best.get("runs", 0)))
	for k in ["lingshi", "cult", "sword_lv", "robe_lv", "pendant_lv", "story", "boss_slain", "runs"]:
		cf.set_value("hub", k, int(hub_state.get(k, 0)))
	cf.set_value("hub", "relic_eq", str(hub_state.get("relic_eq", "zhuque,baihu")))
	cf.set_value("hub", "relic_unlocked", str(hub_state.get("relic_unlocked", "zhuque,baihu")))
	cf.set_value("hub", "hero_skin", hero_skin)
	_p9_persist(cf, true)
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
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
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

	gh = GH_VFX_SCRIPT.new()
	gh.name = "GhVFX"
	add_child(gh)

	hero = Hero.new()
	hero.name = "Hero"
	hero.skin = hero_skin
	add_child(hero)
	hero.setup(self)
	hero.died.connect(_on_hero_died)

	# 墨灵（《墨境》式墨宠）：跟随主角、自动吐墨弹、按墨宝五行化形、自动放灵技
	pet = InkPet.new()
	pet.name = "InkPet"
	add_child(pet)
	pet.setup(self)
	pet.position = Vector3(1.8, 1.1, 0.6)

	# 主角随身暖光（夜色里读清人物与刀光）
	hero_light = OmniLight3D.new()
	hero_light.name = "HeroLight"
	hero_light.light_color = Color(1.0, 0.74, 0.52)
	hero_light.light_energy = 2.2
	hero_light.omni_range = 8.2
	hero_light.omni_attenuation = 1.45
	hero_light.shadow_enabled = false
	add_child(hero_light)

	# 剑身动态光：随剑势在剑尖处游走（挥砍/拔剑/收剑时亮起，剑意越满越金），把周围石地与墙体刷亮
	blade_light = OmniLight3D.new()
	blade_light.name = "BladeLight"
	blade_light.light_color = Color(0.62, 0.92, 1.0)
	blade_light.light_energy = 0.0
	blade_light.omni_range = 7.2
	blade_light.omni_attenuation = 1.6
	blade_light.shadow_enabled = false
	blade_light.visible = false
	add_child(blade_light)

	# --- audio pool ---
	for i in 24:
		var ap := AudioStreamPlayer.new()
		add_child(ap)
		audio_players.append(ap)
	# --- P7 BGM / ambience players ---
	bgm_players.clear()
	for k in range(2):
		var bp := AudioStreamPlayer.new()
		bp.volume_db = -80.0
		add_child(bp)
		bgm_players.append(bp)
	amb_players.clear()
	for k2 in range(2):
		var ap2 := AudioStreamPlayer.new()
		ap2.volume_db = -80.0
		add_child(ap2)
		amb_players.append(ap2)
	bird_player = AudioStreamPlayer.new()
	bird_player.volume_db = -24.0
	add_child(bird_player)
	bird_streams.clear()
	for bi in range(1, 7):
		var bird_p := BGM_DIR + "bird_%d.wav" % bi
		if ResourceLoader.exists(bird_p):
			bird_streams.append(load(bird_p))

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
	ui.skin_pressed.connect(_on_skin_pressed)


## 主角换肤：《墨仙途》云逸 ↔ 《九泉引灯录》晏昭（WorkBuddy 设定图建模，同一套 25 动作动捕骨架）
func _on_skin_pressed() -> void:
	_p9_ensure_hub_defaults()
	var idx := P9D.CLASS_ORDER.find(hero_skin)
	idx = (idx + 1) % P9D.CLASS_ORDER.size() if idx >= 0 else 0
	hero_skin = str(P9D.CLASS_ORDER[idx])
	hub_state["class_id"] = hero_skin
	if hero != null:
		hero.apply_skin(hero_skin)
		hero.class_id = hero_skin
		hero.apply_p9_loadout(hub_state)
	_refresh_skin_ui()
	_save()


func _refresh_skin_ui() -> void:
	if ui == null:
		return
	if hero_skin in P9D.CLASS_ORDER:
		var cb: Dictionary = P9D.CLASSES[hero_skin]
		if ui.menu_hero_name != null:
			ui.menu_hero_name.text = str(cb["name"]) + " · 赛博侠客"
		if ui.menu_hero_desc != null:
			ui.menu_hero_desc.text = str(cb["desc"])
		if ui.skin_btn != null:
			var sn := str(cb["name"]).split(" · ")[0]
			ui.skin_btn.text = "职业 / 换装 · %s" % sn
			ui.skin_btn.tooltip_text = "点击切换四职业：剑仙 / 法师 / 灵魂摆渡人 / 武士"
		return
	var info: Dictionary = Hero.SKIN_INFO.get(hero_skin, Hero.SKIN_INFO["yunyi"])
	if ui.skin_btn != null:
		var short_nm := str(P9D.CLASSES[hero_skin]["name"]) if hero_skin in P9D.CLASS_ORDER else ("云逸" if hero_skin == "yunyi" else "晏昭")
		ui.skin_btn.text = "职业 / 换装 · %s" % short_nm
	if ui.menu_hero_name != null:
		ui.menu_hero_name.text = str(info["name"])
	if ui.menu_hero_desc != null:
		ui.menu_hero_desc.text = str(info["desc"])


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
	elif slowmo_t > 0.0:
		# 暴击/斩杀后的 0.1s 左右慢动作收尾（真实时间计时，不受自身减速影响）
		slowmo_t = maxf(0.0, slowmo_t - rdelta)
		dt *= 0.35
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
	# 白虎临时借剑真实时间兜底收剑（不依赖 draft/顿帧下的游戏时钟，玩家主动拔剑时自动避让）
	if _baihu_temp_sword_at > 0 and Time.get_ticks_msec() - _baihu_temp_sword_at >= 1650:
		_baihu_temp_sword_at = 0
		if hero != null and is_instance_valid(hero) and not hero._sword_in_hand:
			hero._set_sword_in_hand(false)
	_tick_music(rdelta)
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
	var shown: bool = (state != "menu" and state != "result") and hero.visible
	hero_light.visible = shown
	# 剑身动态光
	if blade_light != null:
		var bg: float = hero.blade_glow if hero != null else 0.0
		blade_light.visible = shown and bg > 0.02
		if blade_light.visible:
			blade_light.position = hero.blade_pos
			blade_light.light_color = hero.blade_col
			blade_light.light_energy = 5.4 * bg * (0.9 + 0.1 * sin(game_time * 22.0))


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
	if hero != null and not hero.dead:
		if Input.is_action_just_pressed("relic_1"):
			try_cast_relic(0)
		if Input.is_action_just_pressed("relic_2"):
			try_cast_relic(1)
	_tick_entities(dt)
	if state != "playing":
		return
	if dungeon_active:
		if dungeon != null and is_instance_valid(dungeon) and hero != null and not dialog_open:
			var it: Dictionary = dungeon.nearest_interactable(hero.position)
			if not it.is_empty():
				ui.show_prompt(str(it["text"]).replace("凯旋归山", "携宝归山"))
			else:
				ui.hide_prompt()
	elif trib_active:
		_tick_tribulation(dt)
	else:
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
	if pet != null and pet.visible:
		pet.tick(dt, hero.position)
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
	if pet != null and pet.visible:
		pet.tick(dt, hero.position)
	for i in relic_cd.size():
		relic_cd[i] = maxf(0.0, float(relic_cd[i]) - dt)
	for e in enemies.duplicate():
		if is_instance_valid(e) and not e.dead:
			e.tick(dt)
	_tick_shots(dt)
	_tick_pickups(dt)
	_tick_timed(dt)
	if dungeon_active and dungeon != null and is_instance_valid(dungeon) and state == "playing":
		dungeon.tick_dungeon(dt)
	if dungeon_active or not p9_projs.is_empty() or not p9_domains.is_empty() or not p9_fx_nodes.is_empty() or not p9_meteors.is_empty() or not p9_orbiters.is_empty():
		_tick_p9_runtime(dt)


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
		if dungeon_active:
			cam.position = cam_focus + Vector3(CAM_BATTLE_R * 0.88 * 0.7071, CAM_BATTLE_H * 0.88, CAM_BATTLE_R * 0.88 * 0.7071)
			cam.look_at(cam_focus + Vector3(0.0, 0.9, 0.0), Vector3.UP)
		else:
			cam.position = cam_focus + Vector3(CAM_BATTLE_R * 0.7071, CAM_BATTLE_H, CAM_BATTLE_R * 0.7071)
			cam.look_at(cam_focus + Vector3(0.0, 0.6, 0.0), Vector3.UP)
	# 顿挫推拉：命中瞬间镜头沿击打方向压近落点 + FOV 收缩回弹
	punch_amt = lerpf(punch_amt, 0.0, clampf(1.0 - exp(-9.5 * dt), 0.0, 1.0))
	fov_kick = lerpf(fov_kick, 0.0, clampf(1.0 - exp(-14.0 * dt), 0.0, 1.0))
	if punch_amt > 0.002:
		var pd := Vector3(-0.5, -0.72, -0.5)
		if punch_dir != Vector3.ZERO:
			pd = Vector3(-0.5, -0.72, -0.5) + punch_dir * 0.55
		pd = pd.normalized()
		cam.position += pd * punch_amt * 1.25
	cam.fov = BASE_FOV - fov_kick
	# trauma 模型震屏：幅度 = trauma²，多频叠加 + 轻微滚转（Squirrel Eiserloh）
	if trauma > 0.0:
		trauma = maxf(0.0, trauma - 2.6 * dt)
		var k: float = trauma * trauma
		var ts := game_time
		cam.position += Vector3(
			sin(ts * 67.0) + 0.5 * sin(ts * 113.0),
			cos(ts * 59.0) + 0.5 * sin(ts * 97.0),
			sin(ts * 73.0) + 0.5 * cos(ts * 127.0)) * k * 1.95
		cam.rotate_object_local(Vector3(0.0, 0.0, 1.0), sin(ts * 83.0) * 0.06 * k)
		shake_amt = trauma
		if trauma <= 0.0:
			shake_amt = 0.0


func _relic_cd(id: String) -> float:
	var lv: int = int(relic_lv.get(id, 1))
	return float(MoJing.RELICS[id]["cd"]) * (1.0 - 0.08 * float(lv - 1)) * relic_cd_mult


func _relics_text() -> String:
	if relics.is_empty():
		return "未装配"
	var parts: Array = []
	for rid in relics:
		parts.append("%s·%s重" % [str(MoJing.RELICS[rid]["name"]), _cn_num(int(relic_lv.get(rid, 1)))])
	return " / ".join(parts)


func _curios_text() -> String:
	if curio_lv.is_empty():
		return "无"
	var parts: Array = []
	for cid in curio_lv:
		if MoJing.CURIOS.has(cid):
			parts.append(str(MoJing.CURIOS[cid]["name"]))
	return "、".join(parts)


func _push_hud() -> void:
	var w: Dictionary = WAVES[clampi(wave_index, 0, WAVES.size() - 1)]
	var sub := ""
	if trib_active:
		sub = "天劫 · 撑过天雷 %.1f 秒　·　灵石 +%d" % [maxf(0.0, trib_t), run_lingshi]
	elif state == "route":
		sub = "择路 · 按 1 / 2 选择前路　·　灵石 +%d" % run_lingshi
	elif state == "shop":
		sub = "墨铺 · 荒墟集市　·　灵石 %d" % run_lingshi
	elif state == "elixir":
		sub = "丹房 · 五行丹炉　·　择一丹药"
	elif wave_clearing:
		sub = "妖潮暂退 · 吉凶自择"
	else:
		var left: int = 0
		for e in enemies:
			if is_instance_valid(e) and not e.dead:
				left += 1
		left += maxi(0, wave_spawns.size() - wave_spawn_idx)
		sub = "余妖 %d　·　灵石 +%d" % [left, run_lingshi]
	var boss_on: bool = boss != null and is_instance_valid(boss) and not boss.dead
	var cds: Array = [
		{"ratio": 0.0, "text": ""},
		{"ratio": clampf(hero.thunder_t / maxf(0.01, hero.thunder_cd), 0.0, 1.0), "text": "%.1f" % maxf(0.0, hero.thunder_t)},
		{"ratio": clampf(hero.swords_t / maxf(0.01, hero.swords_cd), 0.0, 1.0), "text": "%.1f" % maxf(0.0, hero.swords_t)},
		{"ratio": clampf(hero.dash_t / maxf(0.01, hero.dash_cd), 0.0, 1.0), "text": "%.1f" % maxf(0.0, hero.dash_t)},
	]
	var rcards: Array = []
	for si in RELIC_SLOTS:
		if si < relics.size():
			var rid: String = str(relics[si])
			var cdl: float = float(relic_cd[si]) if si < relic_cd.size() else 0.0
			var tot: float = _relic_cd(rid)
			rcards.append({
				"empty": false,
				"glyph": str(MoJing.RELICS[rid]["glyph"]),
				"name": str(MoJing.RELICS[rid]["name"]),
				"active": str(MoJing.RELICS[rid]["active"]),
				"color": MoJing.relic_color(rid),
				"ratio": clampf(cdl / maxf(0.01, tot), 0.0, 1.0),
				"text": ("%.1f" % maxf(0.0, cdl)) if cdl > 0.05 else "",
				"ready": cdl <= 0.05,
			})
		else:
			rcards.append({"empty": true, "glyph": "", "name": "空槽", "active": "墨宝未装配", "color": Color("8a7f70"), "ratio": 0.0, "text": "", "ready": false})
	var pet_on: bool = pet != null
	var pet_col: Color = pet.form_color() if pet_on else Color("8fa0c0")
	var pet_ult_tot: float = 13.0 * hero.pet_cd_mult
	var d := {
		"realm": hero.realm(),
		"level": hero.level,
		"xp_ratio": hero.xp / maxf(0.01, hero.xp_next),
		"xp_text": "修为 %d / %d" % [int(hero.xp), int(round(hero.xp_next))],
		"hp": hero.hp,
		"hp_max": hero.hp_max,
		"shield": hero.shield,
		"shield_max": hero.shield_max,
		"wave_title": ("剑冢秘境 · 万剑冢" if secret_active and secret_biome == "swordtomb" else ("黄泉陵墓 · 古墓除煞" if secret_active else ("渡劫 · 天雷试炼" if trib_active else str(w["title"])))),
		"wave_sub": sub,
		"boss_on": boss_on,
		"boss_name": boss.display_name if boss_on else "",
		"boss_hp": boss.hp if boss_on else 0.0,
		"boss_max": boss.hp_max if boss_on else 1.0,
		"boss_phase": ("狂怒 · 妖气暴涨" if boss.phase == 2 else ("镇守妖王 · 决战" if dungeon_active else "妖将 · 第一形态")) if boss_on else "",
		"time": run_time,
		"kills": kills,
		"combo": combo,
		"cds": cds,
		"sword_charge": hero.sword_charge,
		"sword_stance": hero.sword_stance_t,
		"relics": rcards,
		"pet_on": pet_on,
		"pet_name": str(pet.form.get("name", "墨灵·初形")) if pet_on else "墨灵",
		"pet_tier": str(pet.form.get("tier", "")) if pet_on else "",
		"pet_ult": str(pet.form.get("ult", "")) if pet_on else "",
		"pet_color": pet_col,
		"pet_ult_ratio": (1.0 - clampf(pet.ult_t / maxf(0.01, pet_ult_tot), 0.0, 1.0)) if pet_on else 0.0,
		"pet_ult_text": ("就绪" if (pet_on and pet.ult_t <= 0.05) else ("%.1f 秒" % (pet.ult_t if pet_on else 0.0))),
	}
	_push_p9_hud_extra(d)
	ui.update_hud(d)


func _hub_goal_text() -> String:
	if hero_skin in P9D.CLASS_ORDER:
		return "目标：按 B 打开【天机碑】搭配职业符文 BD → 南侧【古传送阵】踏入赛博地牢"
	var cult: int = int(hub_state.get("cult", 0))
	var sword: int = int(hub_state.get("sword_lv", 0))
	if int(hub_state.get("boss_slain", 0)) > 0:
		return "妖渊暂靖 · 墨渊仍在血海深处，继续修炼以待来日"
	if sword <= 0:
		return "目标：往东侧【铸剑炉】淬炼青锋剑"
	if cult <= 0:
		return "目标：往西侧【静修台】打坐修炼（先拜见师魂）"
	return "目标：先到西南【墨宝阁】装配墨宝，再踏南侧【古传送阵】入妖渊"


# ---- 山门墨宝阁：墨宝装配 / 墨灵化形（持久化）----
func _parse_csv(s: String) -> Array:
	var out: Array = []
	if s == "" or s == "none":
		return out
	for p in s.split(","):
		var t: String = p.strip_edges()
		if t != "":
			out.append(t)
	return out


func _hub_relic_eq() -> Array:
	var out: Array = []
	for rid in _parse_csv(str(hub_state.get("relic_eq", "zhuque,baihu"))):
		if MoJing.RELICS.has(rid) and out.size() < RELIC_SLOTS and not out.has(rid):
			out.append(rid)
	return out


func _hub_relic_unlocked() -> Array:
	var out: Array = _parse_csv(str(hub_state.get("relic_unlocked", "zhuque,baihu")))
	for rid in ["zhuque", "baihu"]:
		if not out.has(rid):
			out.append(rid)
	return out


func _hub_relic_text(eq: Array) -> String:
	if eq.is_empty():
		return "未装配"
	var parts: Array = []
	for rid in eq:
		parts.append("%s（%s）" % [str(MoJing.RELICS[rid]["name"]), MoJing.element_name(MoJing.relic_element(rid))])
	return " + ".join(parts)


func _hub_pet_form(eq: Array) -> Dictionary:
	var e1 := MoJing.relic_element(str(eq[0])) if eq.size() > 0 else ""
	var e2 := MoJing.relic_element(str(eq[1])) if eq.size() > 1 else ""
	return MoJing.pet_form(e1, e2)


func _sync_hub_pet() -> void:
	if pet == null or hero == null:
		return
	pet.reset_at(hero.position + Vector3(1.8, 1.1, 0.6), _hub_pet_form(_hub_relic_eq()))


func _sync_run_pet() -> void:
	if pet == null or hero == null:
		return
	var e1 := MoJing.relic_element(str(relics[0])) if relics.size() > 0 else ""
	var e2 := MoJing.relic_element(str(relics[1])) if relics.size() > 1 else ""
	pet.reset_at(hero.position + Vector3(1.8, 1.1, 0.6), MoJing.pet_form(e1, e2))


func _push_hub_hud() -> void:
	if ui.hub_name_lbl != null and hero_skin in P9D.CLASS_ORDER:
		ui.hub_name_lbl.text = str(P9D.CLASSES[hero_skin]["name"]) + " · " + str(P9D.CLASSES[hero_skin].get("title", "赛博侠客"))
	if ui.hub_hint_lbl != null and hero_skin in P9D.CLASS_ORDER:
		ui.hub_hint_lbl.text = "左键点地移动 · 靠近按 F 交互 · B 天机碑搭配 BD · 古传送阵入赛博地牢 · Esc 暂歇"
	var st: Dictionary = Hero.preview_persistent(hub_state)
	var eq := _hub_relic_eq()
	var hf := _hub_pet_form(eq)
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
		"relic_text": "%s　·　墨灵：%s（%s）" % [_hub_relic_text(eq), str(hf.get("name", "墨灵·初形")), str(hf.get("tier", "初形"))],
	})


# ===========================================================================
# MOOD / BIOME
# ===========================================================================
func _apply_mood(name: String) -> void:
	var m: Dictionary = InkArena.MOODS.get(name, InkArena.MOODS["bagua"])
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
	if hero.skin != hero_skin:
		hero.apply_skin(hero_skin)
	hero.class_id = P9D.class_id_of_skin(hero_skin)
	hero.apply_p9_loadout(hub_state)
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
	_sync_hub_pet()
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
	sfx("sfx_bell", 0.52, 1.0)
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
	if pet != null:
		pet.visible = false
	if master != null:
		master.visible = false
	arena.build_hub()
	current_biome = "hub"
	_apply_mood("hub")
	ui.show_menu(best)
	_refresh_skin_ui()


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
			if state == "p9_modal":
				p9_dungeon_close_modal()
			if hero != null:
				hero.set_meditating(false)
				if state == "playing":
					hero.input_enabled = true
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
		_:
			if _p9_handle_dialog(id):
				return
			if id.begins_with("relic_unlock_"):
				_hub_unlock_relic(id.substr(13))
			elif id.begins_with("relic_equip_"):
				_hub_equip_relic(id.substr(12))
			elif id.begins_with("relic_unequip_"):
				_hub_unequip_relic(id.substr(14))
			elif id.begins_with("shop_buy_"):
				_shop_buy(int(id.substr(9)))
			elif id == "shop_heal":
				_shop_heal()
			elif id == "shop_reroll":
				_shop_reroll()
			elif id == "shop_leave":
				_leave_room_to_wave()
			elif id.begins_with("elixir_pick_"):
				_elixir_room_pick(id.substr(12))
			elif id == "elixir_skip":
				_leave_room_to_wave()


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
		"bd_hub":
			_open_bd_panel()
		"portal":
			_open_portal()
		"relics":
			_open_relics()
		"secret_sword":
			enter_secret_realm("swordtomb")
		"secret_crypt":
			enter_secret_realm("crypt")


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
	_p9_ensure_hub_defaults()
	var lingshi: int = int(hub_state.get("lingshi", 0))
	var cid := str(hub_state.get("class_id", hero_skin))
	if cid not in P9D.CLASS_ORDER:
		cid = "sword"
	var lines: Array = []
	var btns: Array = []
	var eq: Dictionary = hub_state.get("eq", {})
	var wpn: Dictionary = eq.get("weapon", {})
	var wname := str(P9D.WEAPON_CLASS_NAMES.get(cid, "兵刃"))
	var held_txt := "空手（尚无兵刃）"
	if not wpn.is_empty():
		held_txt = "%s【%s】" % [str(wpn["name"]), str(P9D.ITEM_RARITY[clampi(int(wpn.get("rarity", 0)), 0, P9D.RARITY_MAX)]["name"])]
	lines.append("【兵刃打造】本命兵刃：%s　·　当前所持：%s" % [wname, held_txt])
	lines.append("品阶：绿 → 黄 → 红 → 橙 → 紫（紫品神兵为最高，只能由地牢镇守妖王掉落）；炉火只出本职业本命兵刃。")
	for ti in P9D.FORGE_TIERS.size():
		var ft: Dictionary = P9D.FORGE_TIERS[ti]
		var cost := int(ft["cost"])
		lines.append("  · %s（-%d 灵石）：%s" % [str(ft["name"]), cost, str(ft["desc"])])
		btns.append({"id": "craft_%d" % ti, "text": "打造兵刃 · %s（-%d 灵石）" % [str(ft["name"]), cost], "primary": ti == 0, "disabled": lingshi < cost})
	lines.append("库中灵石：%d　·　行囊：%d 件　·　当前通关最深：第 %d 层" % [lingshi, (hub_state.get("bag", []) as Array).size(), int(hub_state.get("max_floor", 1))])
	for s in P9D.EQUIP_SLOTS:
		var it: Dictionary = eq.get(s, {})
		if it.is_empty():
			continue
		var ecost: int = P9D.enhance_cost(it)
		var enh_lv := int(it.get("enh", 0))
		lines.append("装备强化：%s 当前 +%d · 下档战力提升约 8%%" % [str(it.get("name", "装备")), enh_lv])
		btns.append({"id": "enh_" + str(s), "text": "强化 %s（-%d 灵石）" % [str(it.get("name", "装备")), ecost], "disabled": lingshi < ecost})
	for key in ["sword", "robe", "pendant"]:
		var e: Dictionary = EQUIP[key]
		var lv: int = int(hub_state.get(str(key) + "_lv", 0))
		var cost2: int = _forge_cost(key)
		var maxed: bool = lv >= int(e["max"])
		var status := "已淬至极致" if maxed else ("下一重需 %d 灵石" % cost2)
		lines.append("「%s」%s · 第 %d / %d 重 —— %s" % [str(e["glyph"]), str(e["name"]), lv, int(e["max"]), status])
		btns.append({"id": "forge_" + str(key), "text": ("%s 已臻圆满" % str(e["name"])) if maxed else ("淬炼%s（-%d 灵石）" % [str(e["name"]), cost2]), "disabled": maxed or lingshi < cost2})
	lines.append("境界炼器：剑 剑罡+4/重·剑气+5%/重　袍 气血+16/重·护盾+6/重　玉 天雷+5/重·调息+0.25/秒·修为+6%/重")
	btns.append({"id": "close", "text": "离开铁匠铺"})
	ui.show_dialog({
		"title": "铁匠铺 · 铸兵炉", "sub": "兵刃不凭空而来：炉火打造，或深入妖渊斩妖夺刃（紫品神兵仅镇守妖王掉落）",
		"lines": lines, "buttons": btns,
	})
	dialog_open = true
	dialog_mode = "hub"


func _open_portal() -> void:
	_p9_ensure_hub_defaults()
	var sel_b := clampi(int(hub_state.get("sel_biome", 0)), 0, 3)
	var start_floors := [1, 3, 6, 9]
	var lines: Array = [
		"赛博暗黑地牢（多房间随机连通 · 迷雾探索 · 秘宝箱 · 圣坛 · 镇守妖王）：",
		"四大区域：幽冥义庄（第1层起）→ 赤焰熔城（第3层起）→ 冥河渡口（第6层起）→ 星骸圣殿（第9层起）。",
		"击败每层镇守妖王开启深渊传送门：可继续下一层或携宝归山。词缀装备走近自动拾取，更强装备自动换装。",
		"操作：左键点地移动 / 点怪追击普攻 · Q/E/R/Shift 释放四职业技能 · Space 闪避 · F 开宝箱/圣坛/传送门。",
		"当前职业：%s　库中灵石：%d　最高深入地牢纪录：第 %d 层" % [str(P9D.CLASSES.get(hero_skin, {}).get("name", "剑仙")), int(hub_state.get("lingshi", 0)), int(hub_state.get("max_floor", 1))],
	]
	var btns: Array = [
		{"id": "p9_enter_dungeon", "text": "踏入赛博暗黑地牢 · %s（第%d层）" % [str(P9D.BIOMES[P9D.BIOME_ORDER[sel_b]]["name"]), int(start_floors[sel_b])], "primary": true},
	]
	for bi in 4:
		var bid := str(P9D.BIOME_ORDER[bi])
		btns.append({"id": "p9_biome_%d" % bi, "text": ("【已选】%s" if bi == sel_b else "选境 · %s") % str(P9D.BIOMES[bid]["name"]), "disabled": false})
	btns.append({"id": "descend", "text": "旧式妖潮波次挑战（八卦玄台连战）"})
	btns.append({"id": "close", "text": "再整备一番"})
	ui.show_dialog({
		"title": "古传送阵 · 妖渊与赛博地牢", "sub": "十年血仇，自今日始", "accent": Color("ff7a8c"),
		"lines": lines,
		"buttons": btns,
	})
	dialog_open = true
	dialog_mode = "hub"


func _open_relics() -> void:
	var unlocked := _hub_relic_unlocked()
	var eq := _hub_relic_eq()
	var hf := _hub_pet_form(eq)
	var lingshi: int = int(hub_state.get("lingshi", 0))
	var lines: Array = []
	lines.append("已装配：%s" % _hub_relic_text(eq))
	lines.append("墨灵形态：%s · %s —— %s" % [str(hf.get("name", "")), str(hf.get("tier", "")), str(hf.get("desc", ""))])
	lines.append("墨宝二槽：每件皆有〔被动〕与〔主动 · 局内按 1 / 2 释放〕，顿悟或墨铺可升至三重。")
	lines.append("两件墨宝的五行组合决定墨灵化形：单系 5 · 同系真形 5 · 相生 5 · 相克 5 · 初形 1，共 %d 种。" % MoJing.pet_form_count())
	lines.append("库中灵石：%d　（已装两件时，装入新墨宝会替换第一槽）" % lingshi)
	var btns: Array = []
	for rid in MoJing.RELIC_ORDER:
		var r: Dictionary = MoJing.RELICS[rid]
		var nm := "%s（%s系）" % [str(r["name"]), MoJing.element_name(MoJing.relic_element(rid))]
		if not unlocked.has(rid):
			btns.append({"id": "relic_unlock_" + rid, "text": "开光解锁 %s · 被动 %s（-%d 灵石）" % [nm, MoJing.relic_passive(rid, 1), int(r["unlock"])], "disabled": lingshi < int(r["unlock"])})
		elif eq.has(rid):
			btns.append({"id": "relic_unequip_" + rid, "text": "卸下 %s" % nm})
		else:
			btns.append({"id": "relic_equip_" + rid, "text": "装配 %s" % nm, "primary": eq.size() < RELIC_SLOTS})
	btns.append({"id": "close", "text": "离开墨宝阁"})
	ui.show_dialog({
		"title": "墨宝阁 · 墨灵化形", "sub": "装配墨宝 / 开光解锁（入妖渊时生效）", "accent": Color("f0c469"),
		"lines": lines, "buttons": btns,
	})
	dialog_open = true
	dialog_mode = "hub"


func _hub_unlock_relic(rid: String) -> void:
	if not MoJing.RELICS.has(rid):
		return
	var unlocked := _hub_relic_unlocked()
	if unlocked.has(rid):
		return
	var cost: int = int(MoJing.RELICS[rid]["unlock"])
	if int(hub_state.get("lingshi", 0)) < cost:
		return
	hub_state["lingshi"] = int(hub_state.get("lingshi", 0)) - cost
	unlocked.append(rid)
	hub_state["relic_unlocked"] = ",".join(unlocked)
	_save()
	sfx("sfx_relic_chime", 0.75)
	var rp: Vector3 = arena.HUB_POINTS["relics"]
	ui.flash(Color(0.95, 0.75, 0.4), 0.2, 0.5)
	vfx.ring_pulse(rp, 3.0, Color(MoJing.relic_color(rid).r, MoJing.relic_color(rid).g, MoJing.relic_color(rid).b, 0.95), 0.6)
	vfx.float_text(rp + Vector3(0.0, 1.6, 0.0), "开光 · " + str(MoJing.RELICS[rid]["name"]), MoJing.relic_color(rid), 1.05)
	_open_relics()


func _hub_equip_relic(rid: String) -> void:
	if not MoJing.RELICS.has(rid) or not _hub_relic_unlocked().has(rid):
		return
	var eq := _hub_relic_eq()
	if eq.has(rid):
		return
	if eq.size() >= RELIC_SLOTS:
		eq.remove_at(0)
	eq.append(rid)
	hub_state["relic_eq"] = ",".join(eq) if not eq.is_empty() else "none"
	_save()
	sfx("sfx_equip", 0.75)
	_sync_hub_pet()
	var rp2: Vector3 = arena.HUB_POINTS["relics"]
	vfx.ring_pulse(rp2, 2.6, Color(MoJing.relic_color(rid).r, MoJing.relic_color(rid).g, MoJing.relic_color(rid).b, 0.95), 0.5)
	vfx.float_text(hero.position + Vector3(0.0, 1.9, 0.0), "装配 · " + str(MoJing.RELICS[rid]["name"]), MoJing.relic_color(rid), 0.95)
	_open_relics()


func _hub_unequip_relic(rid: String) -> void:
	var eq := _hub_relic_eq()
	if not eq.has(rid):
		return
	eq.erase(rid)
	hub_state["relic_eq"] = ",".join(eq) if not eq.is_empty() else "none"
	_save()
	sfx("sfx_equip", 0.6, 1.05)
	_sync_hub_pet()
	_open_relics()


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
	sfx("sfx_forge", 0.9, 0.92 + 0.03 * float(lv))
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
	# ---- 《墨境》式构筑初始化：墨宝（带山门装配的 2 件入场） / 墨灵 / 奇珍 / 丹药 ----
	relics.clear()
	for rid in _hub_relic_eq():
		if relics.size() < RELIC_SLOTS:
			relics.append(rid)
	relic_lv.clear()
	for rid in relics:
		relic_lv[rid] = 1
	relic_cd = [0.0, 0.0]
	curio_lv.clear()
	abnormal_hits.clear()
	burn_mult = 1.0
	relic_cd_mult = 1.0
	trib_active = false
	trib_t = 0.0
	trib_wave = 0
	next_wave_elite = false
	wave_elite = false
	route_cards.clear()
	route_next.clear()
	for rid in relics:
		_relic_passive_add(str(rid), 1, 1.0)
	_sync_run_pet()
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
	_p9_cleanup_dungeon()
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	for c in corpses:
		if is_instance_valid(c):
			c.queue_free()
	corpses.clear()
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
	trib_active = false
	trib_t = 0.0
	trib_bolt_t = 0.0
	trib_wave = 0
	secret_active = false
	secret_biome = ""
	_baihu_temp_sword_at = 0
	if gh != null:
		gh.clear_all()
	wave_elite = false
	next_wave_elite = false
	relic_cd = [0.0, 0.0]
	route_cards.clear()
	route_next.clear()
	if pet != null:
		pet.visible = false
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
		if state == "p9_modal" and dialog_open:
			_on_dialog_choice("close")
			get_viewport().set_input_as_handled()
		elif state == "playing" and dialog_open:
			_on_dialog_choice("close")
			get_viewport().set_input_as_handled()
		elif state == "playing":
			_pause()
			get_viewport().set_input_as_handled()
		elif state == "paused":
			_resume()
			get_viewport().set_input_as_handled()
		elif (state == "hub" or state == "story") and dialog_open:
			if state == "hub":
				_on_dialog_choice("close")
			get_viewport().set_input_as_handled()
		elif (state == "shop" or state == "elixir") and dialog_open:
			_leave_room_to_wave()
			get_viewport().set_input_as_handled()
		return
	if state == "story" and dialog_open and (kc == KEY_SPACE or kc == KEY_ENTER or kc == KEY_F):
		_on_dialog_choice("story_done" if story_page >= STORY_INTRO.size() - 1 else "story_next")
		get_viewport().set_input_as_handled()
		return
	if state == "playing" and dungeon_active and not dialog_open and kc == KEY_F:
		_p9_interact_dungeon()
		get_viewport().set_input_as_handled()
		return
	if state == "hub" and not dialog_open and kc == KEY_B:
		_open_bd_panel()
		get_viewport().set_input_as_handled()
		return
	if state == "hub" and not dialog_open and (kc == KEY_F or kc == KEY_E):
		if nearest_hub != "":
			_hub_interact(nearest_hub)
			get_viewport().set_input_as_handled()
		return
	if state == "draft" or state == "route":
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
	wave_spawns = (w["spawns"] as Array).duplicate()
	wave_elite = next_wave_elite
	if next_wave_elite:
		for bonus in WAVE_ELITE_BONUS:
			wave_spawns.append((bonus as Dictionary).duplicate())
		next_wave_elite = false
	wave_active = true
	wave_clearing = false
	wave_spawn_idx = 0
	wave_spawn_t = 0.35
	between_t = 0.0
	ui.banner(str(w["title"]), str(w["sub"]), 1.1)
	sfx("sfx_wave", 0.68)


func _tick_wave(dt: float) -> void:
	if state != "playing":
		return
	if wave_clearing:
		return
	if not wave_active:
		return
	var w: Dictionary = WAVES[wave_index]
	if wave_spawn_idx < wave_spawns.size():
		wave_spawn_t -= dt
		if wave_spawn_t <= 0.0:
			wave_spawn_t = secret_spawn_interval if secret_active else float(w["time"])
			var entry = wave_spawns[wave_spawn_idx]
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
	if secret_active:
		_secret_realm_cleared()
		return
	wave_active = false
	if wave_index >= WAVES.size() - 1:
		return
	wave_clearing = true
	var gain: int = 12
	if wave_elite:
		gain = 26
	run_lingshi += gain
	hero.heal(18.0)
	vfx.ring_pulse(hero.position, 2.3, Color(0.55, 0.95, 0.75, 0.9), 0.6)
	vfx.spark(hero.position + Vector3(0, 0.9, 0), Color(0.6, 1.0, 0.78, 0.9), 10, 4.5, 0.6, 0.24, vfx.spr("sparkle"), true, 2.0)
	sfx("sfx_coins", 0.65, 1.0)
	if wave_elite:
		ui.banner("精英妖潮尽退", "调息凝气 · 气血 +18 · 灵石 +26", 1.0)
	else:
		ui.banner("妖潮暂退", "调息凝气 · 气血 +18 · 灵石 +12", 1.0)
	schedule(1.05, _open_route)


# ===========================================================================
# 山门秘境试炼（GitHub KayKit 场景模型构建的全新空间：剑冢秘境 / 黄泉陵墓）
# 入口：山门西北「黄泉裂隙」与东北「剑冢石碑」，按 F 进入；破境后携 50 灵石凯旋归山。
# ===========================================================================
func enter_secret_realm(b: String) -> void:
	if b != "swordtomb" and b != "crypt":
		return
	if hero == null or hero.dead:
		return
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
	if master != null:
		master.visible = false
	hero.visible = true
	state = "playing"
	current_biome = ""
	secret_active = true
	secret_biome = b
	wave_index = 0
	kills = 0
	combo = 0
	run_time = 0.0
	run_lingshi = 0
	relics.clear()
	for rid in _hub_relic_eq():
		if relics.size() < RELIC_SLOTS:
			relics.append(rid)
	relic_lv.clear()
	for rid in relics:
		relic_lv[rid] = 1
	relic_cd = [0.0, 0.0]
	for rid in relics:
		_relic_passive_add(str(rid), 1, 1.0)
	_sync_run_pet()
	hero.reset_run()
	hero.input_enabled = true
	hero.position = Vector3(0.0, 0.0, 7.0)
	hero.face_dir = Vector3(0.0, 0.0, -1.0)
	hero.rotation = Vector3(0.0, PI, 0.0)
	cam_focus = hero.position
	_set_biome(b)
	if b == "swordtomb":
		wave_spawns = [
			"puppet", "wolf", "wisp", "puppet", {"k": "puppet", "elite": true},
			"puppet", "wolf", "wisp", "puppet", "wolf",
			{"k": "puppet", "elite": true}, "wisp", "puppet", "wolf", "wisp",
			{"k": "wolf", "elite": true}, "puppet", "puppet", "wisp", {"k": "puppet", "elite": true},
		]
		secret_spawn_interval = 0.55
		ui.banner("秘境 · 万剑冢", "百兵断剑聚怨成灵 · 破境可夺灵石五十", 2.2)
	else:
		wave_spawns = [
			"wisp", "wolf", "puppet", "wisp", {"k": "wolf", "elite": true},
			"wolf", "puppet", "wisp", "wisp", "puppet",
			{"k": "wisp", "elite": true}, "wolf", "puppet", "wolf", "wisp",
			{"k": "puppet", "elite": true}, "wolf", "wisp", "puppet", {"k": "wolf", "elite": true},
		]
		secret_spawn_interval = 0.5
		ui.banner("秘境 · 黄泉陵墓", "幽冥古冢阴煞横行 · 破境可夺灵石五十", 2.2)
	wave_active = true
	wave_clearing = false
	wave_spawn_idx = 0
	wave_spawn_t = 0.45
	next_wave_elite = false
	wave_elite = false
	sfx("sfx_portal", 0.75, 1.0)
	if gh != null:
		gh.seal(hero.position, 2.6, Color(0.6, 0.88, 1.0), 1.2, 6, 0.7)
		gh.cast_ring(hero.position + Vector3(0, 1.0, 0), Color(0.6, 0.88, 1.0), 4.2, 0.55)
	hero.play_action("U_Interact", 0.4, 2.1)
	cam_focus = hero.position


func _secret_realm_cleared() -> void:
	wave_active = false
	wave_clearing = true
	var gain: int = 50
	hub_state["lingshi"] = int(hub_state.get("lingshi", 0)) + gain
	hero.heal(hero.hp_max)
	hero.play_action("U_ChestOpen", 1.05, 1.35, true)
	if gh != null:
		gh.seal(hero.position, 3.6, Color(1.0, 0.82, 0.36), 1.9, 8, 0.6)
		gh.fire_ring(hero.position, 5.6, Color(0.8, 0.52, 0.1), Color(1.0, 0.88, 0.42), 0.75)
		gh.burst(hero.position + Vector3(0, 1.3, 0), "star_06.png", Color(1.0, 0.94, 0.6), Color(1.0, 0.62, 0.18), 4.2, 1.0, 2.0)
		gh.emit_particles(hero.position + Vector3(0, 0.9, 0), "star_04.png", Color(1.0, 0.9, 0.5), 24, 6.0, 0.8, 0.26, Vector3.UP, 65.0, -3.0)
	vfx.ring_pulse(hero.position, 4.0, Color(1.0, 0.85, 0.45, 0.95), 0.6)
	vfx.level_up(hero.position)
	sfx("sfx_treasure", 0.85, 1.0)
	ui.banner("秘境已破 · 宝光入囊", "灵石 +50 入山门库房 · 气血尽复 · 旋即归山", 2.0)
	pending_drafts = 0
	_save()
	var sbiome: String = secret_biome
	get_tree().create_timer(2.2, true, false, true).timeout.connect(func() -> void:
		if sbiome == "" or secret_biome != sbiome:
			return
		pending_drafts = 0
		draft_cards.clear()
		secret_active = false
		_enter_hub()
	)


# ===========================================================================
# 《墨境》式局内流转：择路 → 精英 / 墨铺 / 丹房 / 渡劫 / 深入
# ===========================================================================
func _add_route(glyph: String, card_name: String, sub: String, desc: String, tag: String, next_id: String, color: Color) -> void:
	var idx: int = route_next.size()
	route_next.append(next_id)
	route_cards.append({
		"id": "route_%d" % idx, "kind": "route", "name": card_name, "glyph": glyph, "desc": desc,
		"rarity": 2, "rarity_char": tag, "rarity_name": sub, "color": color,
		"level_text": "按 %s 择此路" % _cn_num(idx + 1),
		"hint": "〔 %s 〕 择此路" % _cn_num(idx + 1),
	})


func _open_route() -> void:
	if state != "playing" or hero == null or hero.dead or wave_index >= WAVES.size() - 1:
		return
	wave_clearing = false
	wave_active = false
	state = "route"
	hero.input_enabled = false
	route_cards.clear()
	route_next.clear()
	var nx: int = wave_index + 1
	var nw: Dictionary = WAVES[nx]
	match wave_index:
		0:
			_add_route("战", "深入 · 第二重", "直入下一重妖潮", "稳扎稳打，无额外风险：" + str(nw["title"]) + " · " + str(nw["sub"]), "稳妥", "normal", Color("7a9be8"))
			_add_route("险", "险途 · 精英妖潮", "下一重多出两只妖将级精英", "风险与机缘并存：清场灵石 +26，修为更丰。", "风险", "elite", Color("e05545"))
		1:
			_add_route("战", "深入 · 第三重", "直入下一重妖潮", str(nw["title"]) + " · " + str(nw["sub"]), "稳妥", "normal", Color("7a9be8"))
			_add_route("铺", "墨铺 · 荒墟集市", "以灵石换墨宝 / 奇珍 / 丹药", "清场后就地开市，离店再入下一重。", "墨铺", "shop", Color("e4b763"))
		2:
			_add_route("劫", "渡劫 · 天雷试炼", "原地撑过 7 秒天雷劫", "天雷追身落地，红圈之内不可久立；功成得 30 灵石并赐奇珍一件。", "渡劫", "tribulation", Color("f0b44a"))
			_add_route("战", "稳妥 · 直入第四重", "不渡劫，径往下一重", str(nw["title"]) + " · " + str(nw["sub"]), "稳妥", "normal", Color("7a9be8"))
		_:
			_add_route("铺", "墨铺 · 荒墟集市", "决战之前最后的补给", "以灵石换墨宝、奇珍与丹药；离店即入妖将殿。", "墨铺", "shop", Color("e4b763"))
			_add_route("丹", "丹房 · 五行丹炉", "免费三选一丹药", "服一枚丹药强化本局（伤害 / 暴击 / 墨灵 / 气血），再入妖将殿。", "丹房", "elixir", Color("7de06a"))
	sfx("sfx_card", 0.55, 0.95)
	ui.show_draft(route_cards, "择 路", "前路凶吉 · 按 1 / 2 自择")


func _choose_route(index: int) -> void:
	if state != "route" or index < 0 or index >= route_next.size():
		return
	var nx: String = str(route_next[index])
	ui.hide_draft()
	sfx("sfx_card", 0.75)
	route_cards.clear()
	route_next.clear()
	match nx:
		"normal":
			state = "playing"
			hero.input_enabled = true
			_wave_prepare(wave_index + 1)
		"elite":
			next_wave_elite = true
			state = "playing"
			hero.input_enabled = true
			_wave_prepare(wave_index + 1)
		"shop":
			_open_shop()
		"elixir":
			_open_elixir_room()
		"tribulation":
			_start_tribulation()
		_:
			state = "playing"
			hero.input_enabled = true
			_wave_prepare(wave_index + 1)


# ---- 墨铺 · 荒墟集市 ----
func _open_shop() -> void:
	state = "shop"
	hero.input_enabled = false
	shop_heal_bought = false
	_roll_shop()
	_render_shop()


func _roll_shop() -> void:
	shop_wares.clear()
	var relic_cands: Array = []
	for rid in MoJing.RELIC_ORDER:
		if relics.has(rid):
			if int(relic_lv.get(rid, 1)) < RELIC_MAX_LV:
				relic_cands.append({"sub": "relic_lv", "id": rid})
		elif relics.size() < RELIC_SLOTS:
			relic_cands.append({"sub": "relic_new", "id": rid})
	if not relic_cands.is_empty():
		var pick: Dictionary = relic_cands[rng.randi_range(0, relic_cands.size() - 1)]
		var rid2: String = str(pick["id"])
		var price: int = 42
		if str(pick["sub"]) == "relic_lv":
			price = 42 + 12 * int(relic_lv.get(rid2, 1))
		shop_wares.append({"kind": "relic", "sub": str(pick["sub"]), "id": rid2, "price": price, "sold": false})
	var cur_cands: Array = []
	for cid in MoJing.CURIO_ORDER:
		if not curio_lv.has(cid):
			cur_cands.append(cid)
	if not cur_cands.is_empty():
		shop_wares.append({"kind": "curio", "id": str(cur_cands[rng.randi_range(0, cur_cands.size() - 1)]), "price": 32, "sold": false})
	var el: Dictionary = MoJing.ELIXIRS[rng.randi_range(0, MoJing.ELIXIRS.size() - 1)]
	shop_wares.append({"kind": "elixir", "id": str(el["id"]), "price": 22, "sold": false})


func _ware_name(w: Dictionary) -> String:
	match str(w["kind"]):
		"relic":
			var rid: String = str(w["id"])
			var lv: int = int(relic_lv.get(rid, 1))
			var nm: String = str(MoJing.RELICS[rid]["name"])
			if str(w["sub"]) == "relic_new":
				return "墨宝·%s（%s系）" % [nm, MoJing.element_name(MoJing.relic_element(rid))]
			return "墨宝·%s 升至第%s重" % [nm, _cn_num(mini(RELIC_MAX_LV, lv + 1))]
		"curio":
			return "奇珍·%s" % str(MoJing.CURIOS[str(w["id"])]["name"])
		"elixir":
			return "丹药·%s" % str(MoJing.elixir_by_id(str(w["id"])).get("name", ""))
	return ""


func _render_shop() -> void:
	var lines: Array = []
	lines.append("灵石 %d　·　墨宝二槽：%s" % [run_lingshi, _relics_text()])
	lines.append("墨灵：%s（%s）　·　奇珍：%s" % [str(pet.form.get("name", "墨灵")), str(pet.form.get("tier", "")), _curios_text()])
	lines.append("荒墟集市只收灵石，离店即入下一重。")
	var btns: Array = []
	for wi in shop_wares.size():
		var w: Dictionary = shop_wares[wi]
		var sold: bool = bool(w.get("sold", false))
		var price: int = int(w["price"])
		btns.append({"id": "shop_buy_%d" % wi, "text": ("已售罄 · " if sold else "") + "%s（%d 灵石）" % [_ware_name(w), price], "primary": wi == 0 and not sold, "disabled": sold or run_lingshi < price})
	btns.append({"id": "shop_heal", "text": ("调息回春 · 已用" if shop_heal_bought else "调息回春（气血 +30% · 18 灵石）"), "disabled": shop_heal_bought or run_lingshi < 18})
	btns.append({"id": "shop_reroll", "text": "换一批货（-%d 灵石）" % SHOP_REFRESH_COST, "disabled": run_lingshi < SHOP_REFRESH_COST})
	btns.append({"id": "shop_leave", "text": "离开墨铺 · 入下一重", "primary": true})
	ui.show_dialog({"title": "墨铺 · 荒墟集市", "sub": "以灵石换机缘 · 离店即入下一重", "accent": Color("f0c469"), "lines": lines, "buttons": btns})
	dialog_open = true
	dialog_mode = "shop"


func _shop_buy(idx: int) -> void:
	if state != "shop" or idx < 0 or idx >= shop_wares.size():
		return
	var w: Dictionary = shop_wares[idx]
	if bool(w.get("sold", false)):
		return
	var price: int = int(w["price"])
	if run_lingshi < price:
		return
	run_lingshi -= price
	w["sold"] = true
	sfx("sfx_shop", 0.85)
	match str(w["kind"]):
		"relic":
			if str(w["sub"]) == "relic_new":
				_equip_relic(str(w["id"]), 1)
			else:
				_upgrade_relic(str(w["id"]))
		"curio":
			add_curio(str(w["id"]))
		"elixir":
			_apply_elixir(str(w["id"]))
	_render_shop()


func _shop_heal() -> void:
	if state != "shop" or shop_heal_bought or run_lingshi < 18:
		return
	run_lingshi -= 18
	shop_heal_bought = true
	hero.heal(hero.hp_max * 0.3)
	sfx("sfx_heal_pickup", 0.7)
	vfx.float_text(hero.position + Vector3(0.0, 1.6, 0.0), "调息回春", Color(0.7, 1.0, 0.8), 1.0)
	_render_shop()


func _shop_reroll() -> void:
	if state != "shop" or run_lingshi < SHOP_REFRESH_COST:
		return
	run_lingshi -= SHOP_REFRESH_COST
	sfx("sfx_shop", 0.6, 1.15)
	_roll_shop()
	_render_shop()


# ---- 丹房 · 五行丹炉 ----
func _open_elixir_room() -> void:
	state = "elixir"
	hero.input_enabled = false
	var pool: Array = MoJing.ELIXIRS.duplicate()
	var lines: Array = ["丹炉余温尚存，炉中三枚丹药任择其一（本局有效）。"]
	var btns: Array = []
	var shown := 0
	for k in 3:
		if pool.is_empty():
			break
		var e: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
		pool.erase(e)
		lines.append("「%s」%s" % [str(e["glyph"]), str(e["desc"])])
		btns.append({"id": "elixir_pick_" + str(e["id"]), "text": "服下 %s" % str(e["name"]), "primary": shown == 0})
		shown += 1
	btns.append({"id": "elixir_skip", "text": "不取丹药 · 直接入下一重"})
	ui.show_dialog({"title": "丹房 · 五行丹炉", "sub": "三枚丹药择一服下（本局有效）", "accent": Color("7de06a"), "lines": lines, "buttons": btns})
	dialog_open = true
	dialog_mode = "elixir"


func _elixir_room_pick(id: String) -> void:
	if state != "elixir":
		return
	_apply_elixir(id)
	_leave_room_to_wave()


func _leave_room_to_wave() -> void:
	dialog_open = false
	ui.hide_dialog()
	dialog_mode = ""
	state = "playing"
	hero.input_enabled = true
	_wave_prepare(wave_index + 1)


# ---- 渡劫 · 天雷试炼 ----
func _start_tribulation() -> void:
	state = "playing"
	hero.input_enabled = true
	wave_active = false
	wave_clearing = false
	trib_active = true
	trib_t = TRIB_TOTAL
	trib_bolt_t = 0.3
	trib_wave = 0
	ui.banner("渡劫 · 天雷试炼", "撑过 7 秒 · 落雷之处勿立", 1.15)
	sfx("sfx_boss_roar", 0.5, 1.15)


func _trib_target() -> Vector3:
	if rng.randf() < 0.62:
		var off := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0))
		if off.length() < 0.2:
			off = Vector3(0.5, 0.0, 0.3)
		off = off.normalized() * rng.randf_range(0.9, 1.5)
		return hero.position + off
	var a := rng.randf() * TAU
	var rad := rng.randf_range(2.2, 9.8)
	return Vector3(cos(a) * rad, 0.0, sin(a) * rad)


func _tick_tribulation(dt: float) -> void:
	trib_t -= dt
	trib_bolt_t -= dt
	if trib_bolt_t <= 0.0:
		trib_bolt_t = maxf(0.24, 0.56 - float(trib_wave) * 0.045)
		var tp := _trib_target()
		var warn: float = 0.85
		trib_wave += 1
		vfx.telegraph(tp, 2.5, warn, Color(0.72, 0.86, 1.0))
		sfx("sfx_thunder_ready", 0.42, 1.15)
		schedule(warn, func() -> void: _trib_strike(tp))
	if trib_t <= 0.0:
		_end_tribulation()


func _trib_strike(pos: Vector3) -> void:
	if not trib_active or state != "playing":
		return
	vfx.thunder_strike(pos, 2.5, Color(0.80, 0.90, 1.0))
	sfx("sfx_thunder", 0.6, 1.05)
	shake(0.26)
	punch(0.2)
	if hero != null and not hero.dead and Vector2(hero.position.x - pos.x, hero.position.z - pos.z).length() <= 2.3:
		hurt_hero(16.0, pos)


func _end_tribulation() -> void:
	if not trib_active:
		return
	trib_active = false
	run_lingshi += 30
	ui.flash(Color(0.78, 0.9, 1.0), 0.3, 0.6)
	sfx("sfx_levelup", 0.85)
	vfx.level_up(hero.position)
	vfx.ring_pulse(hero.position, 5.0, Color(0.82, 0.92, 1.0, 0.95), 0.8)
	var cid := _grant_random_curio()
	hero.heal(15.0)
	var cname: String = str(MoJing.CURIOS.get(cid, {}).get("name", ""))
	ui.banner("渡劫功成", "雷劫淬体 · 灵石 +30" + (" · 赐奇珍「%s」" % cname if cname != "" else ""), 1.3)
	schedule(1.25, func() -> void:
		if state == "playing" and not hero.dead:
			_wave_prepare(wave_index + 1))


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
	hit_was_crit = false
	# 刀光：以主角为圆心沿出手方向甩出弧形（拳脚不出刀光，改由 hero 播拳风 / 尘土爆点）
	if not fist and not bool(opts.get("no_slash", false)):
		var src: Vector3 = hero.position if hero != null else center
		var scol: Color = opts.get("color", Color(0.56, 0.88, 1.0))
		p9_spawn_arc_slash(src, d, scol, radius * 0.92, 1.12 if big else 0.95, 2 if big else 1)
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
		var crit_bonus: float = 0.028 if hit_was_crit else 0.0
		var heavy_fist: bool = bool(opts.get("heavy_fist", false))
		var finisher: bool = bool(opts.get("finisher", false))
		if fist:
			# 拳拳到肉：分级顿帧（刺拳 0.078s / 右重拳 0.095s / 鞭腿重击 0.13s）+ trauma 震屏 + 方向 punch + 三层低频肉搏声
			hitstop((0.13 if big else (0.095 if heavy_fist else 0.078)) + crit_bonus)
			shake(0.72 if big else (0.52 if heavy_fist else 0.40))
			punch(0.78 if big else (0.58 if heavy_fist else 0.44), d)
			if big:
				sfx("sfx_punch_heavy", 1.22, rng.randf_range(0.86, 0.96))
				sfx("sfx_meat", 1.05, rng.randf_range(0.88, 0.98))
				sfx("sfx_heavy_thud", 0.72, rng.randf_range(0.80, 0.88))
			elif heavy_fist:
				sfx("sfx_punch_impact", 1.15, rng.randf_range(0.90, 1.0))
				sfx("sfx_punch_heavy", 0.78, rng.randf_range(0.96, 1.05))
				sfx("sfx_meat", 0.75, rng.randf_range(0.95, 1.05))
			else:
				sfx("sfx_punch_impact", 1.15, rng.randf_range(0.96, 1.08))
				sfx("sfx_meat", 0.62, rng.randf_range(1.0, 1.12))
				sfx("sfx_heavy_thud", 0.28, rng.randf_range(1.05, 1.15))
		else:
			hitstop((0.115 if big else 0.068) + crit_bonus)
			shake(0.62 if big else 0.34)
			punch(0.55 if big else 0.32, d)
			sfx("sfx_sword_hit", 1.05 if big else 0.86, rng.randf_range(0.92, 1.06))
			sfx("sfx_meat", 0.62 if big else 0.38, rng.randf_range(1.02, 1.14))
			if big:
				sfx("sfx_heavy_thud", 0.42, 0.95)
		if finisher:
			# 终结技/重击破杀：冲击黑白定格帧 + 0.10s 微慢动作 + 地面冲击波环
			impact_frame(0.06)
			hitstop(0.0, 0.10)
			vfx.ring_pulse(center + d * 0.8, 3.2, Color(1.0, 0.80, 0.38, 0.92), 0.28)
			shake(0.25)
		if hit_was_crit:
			sfx("sfx_sword_ring", 0.18 if fist else 0.32, 1.75)
			shake(0.2)
			if big and not finisher:
				impact_frame(0.055)
				hitstop(0.0, 0.09)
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
	elif kind == "pet_shot":
		var pcol: Color = opts.get("color", Color(1.0, 0.9, 0.8))
		s.color = pcol
		var root3 := Node3D.new()
		root3.name = "PetShot"
		add_child(root3)
		root3.position = s.pos + Vector3(0.0, 1.05, 0.0)
		var phalo: MeshInstance3D = FxUtil.billboard(FxUtil.TEX_DIR + "soft_circle.png", Color(pcol.r, pcol.g, pcol.b, 0.55), 1.5, true)
		root3.add_child(phalo)
		var pcore: MeshInstance3D = FxUtil.billboard(FxUtil.SPR_DIR + "star_a.png", Color(1.0, 0.96, 0.9, 0.95), 0.62, true)
		root3.add_child(pcore)
		s.node = root3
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
		elif s.kind == "pet_shot":
			# 墨灵墨弹：自动追踪最近妖物，命中附带所化形五行的异常
			s.pos += s.dir * s.speed * dt
			if s.node != null and is_instance_valid(s.node):
				s.node.position = Vector3(s.pos.x, 1.05 + 0.06 * sin(game_time * 12.0 + float(i)), s.pos.z)
				if state == "playing":
					var tgt: Enemy = _nearest_enemy_to(s.pos, 4.2)
					if tgt != null:
						var td: Vector3 = tgt.position - s.pos
						td.y = 0.0
						if td.length() > 0.05:
							s.dir = s.dir.lerp(td.normalized(), clampf(dt * 6.0, 0.0, 1.0)).normalized()
			for e in enemies.duplicate():
				if not is_instance_valid(e) or e.dead:
					continue
				if s.hit.has(e.get_instance_id()):
					continue
				var pdx: float = e.position.x - s.pos.x
				var pdz: float = e.position.z - s.pos.z
				var prr: float = s.radius + e.radius * 0.7
				if pdx * pdx + pdz * pdz <= prr * prr:
					s.hit[e.get_instance_id()] = true
					damage_enemy(e, s.dmg, {"kind": "pet", "hit_vfx": "spark", "color": s.color, "dir": s.dir})
					_apply_pet_status(e)
					vfx.flip(7, e.position + Vector3(0.0, 0.9, 0.0), 1.6, true, Color(s.color.r, s.color.g, s.color.b, 0.9), 46.0)
					gone = true
					break
			if s.life <= 0.0 or Vector2(s.pos.x, s.pos.z).length() > ARENA_LIMIT + 2.0:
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
	if gh != null:
		var sky_p := p + Vector3(rng.randf_range(-1.3, 1.3), 13.5, rng.randf_range(-1.3, 1.3))
		gh.bolt(sky_p, p, gold if not meteor else Color(0.62, 0.94, 1.0), 0.13 if small else 0.23, 0.42 if small else 0.58, not small)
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
			_chain_strike(te.position, dmg * 0.5, 0.14 + 0.16 * float(ci), p)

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


func _chain_strike(to: Vector3, dmg: float, delay: float, from_pos: Vector3 = Vector3.ZERO) -> void:
	schedule(delay, func() -> void:
		var c := Color(0.72, 0.9, 1.0)
		if gh != null and from_pos.length_squared() > 0.01:
			gh.bolt(from_pos + Vector3(0, 0.9, 0), to + Vector3(0, 0.85, 0), c, 0.11, 0.34, false)
		vfx.lightning(to, c, 4.0)
		vfx.flip(7, to + Vector3(0.0, 0.7, 0.0), 2.4, true, Color(0.75, 0.93, 1.0, 0.9), 40.0)
		sfx("sfx_thunder", 0.28, 1.42)
		sfx("sfx_electric_zap", 0.38, rng.randf_range(1.05, 1.25))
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
	var crit: bool = kind != "thorns" and rng.randf() < hero.crit_rate
	var amt: float = maxf(1.0, amount * (hero.crit_dmg if crit else 1.0) * hero.final_mult)
	if e.vuln_t > 0.0:
		amt *= 1.25
	e.take_damage(amt, opts)
	if not is_instance_valid(e) or e.dead:
		if crit:
			vfx.float_text(e.position + Vector3(0.0, 1.3, 0.0), str(int(round(amt))) + "!", Color("ffd24a"), 1.25, true)
		return
	# ---- 墨宝被动：命中触发（朱雀点燃 / 玄冥减速）----
	if kind != "thorns":
		_apply_hit_passives(e)
	if crit:
		hit_was_crit = true
		# 暴击：金色冲击环 + 额外顿帧/震屏由 melee_arc 统一叠加
		vfx.ring_pulse(e.position, 1.8, Color(1.0, 0.82, 0.36, 0.9), 0.2)
	# ---- P10 打击命中层：落点精确在敌体朝向接触面，1024² 冲击贴图 + 3D 方向火花 + 顿帧震屏 ----
	var hv: String = str(opts.get("hit_vfx", "qi"))
	var big: bool = bool(opts.get("big", false))
	var pos := e.position
	var num_col := Color(1.0, 0.97, 0.9)
	var num_size := 0.86
	var dirv: Vector3 = opts.get("dir", Vector3.ZERO)
	var d2 := Vector3(dirv.x, 0.0, dirv.z)
	if d2.length_squared() < 0.001:
		d2 = (pos - (hero.position if hero != null else pos - Vector3.FORWARD))
	d2 = Vector3(d2.x, 0.0, d2.z)
	if d2.length_squared() < 0.001:
		d2 = Vector3.FORWARD
	d2 = d2.normalized()
	var hcol: Color = opts.get("color", Color(1.0, 0.85, 0.55))
	var hit_p := Vector3(pos.x, 1.02, pos.z) - d2 * 0.30
	var is_dot := kind.begins_with("domain_") or kind == "thorns" or kind == "barrel"
	if not is_dot:
		# P11：手绘序列帧冲击波（GitHub Sakuga VFX）叠加在落点，按元素/拳脚/暴击切换，big 用 *_02 重冲击
		var sk_elem := _sakuga_elem_for(hv, kind, hcol)
		vfx.sakuga_hit(sk_elem, hit_p + Vector3(0.0, 0.04, 0.0), big or crit, Color(1, 1, 1))
		if crit and not big:
			vfx.sakuga("light_impact_01", hit_p, 2.3, {"fps": 42.0, "add": true})
		match hv:
			"fist":
				vfx.pack_card("melee_fist_impact", hit_p, d2, 2.1 if big else 1.55, 0.17, Color(0.95, 0.86, 0.62), 18.0 if big else 0.0, 1.0, 0.0)
				vfx.add_card("real_spark_burst", hit_p, d2, 2.5 if big else 1.75, 0.24, Color(0.88, 0.76, 0.52), 24.0 if big else 12.0, 1.0, 0.0)
				if big:
					_p9_ground_tex_decal("melee_ground_crack", pos, 3.6, 1.1, Color(1.0, 0.72, 0.42, 0.9))
				if gh != null:
					gh.emit_particles(hit_p, "spark_04.png", Color(1.0, 0.88, 0.56), 20 if big else 12, 11.0, 0.30, 0.20, d2, 48.0, -16.0)
					gh.emit_particles(hit_p, "spark_02.png", Color(1.0, 0.60, 0.26), 8 if big else 4, 6.0, 0.42, 0.18, Vector3.UP, 80.0, -10.0)
				vfx.flash_light(hit_p, Color(1.0, 0.78, 0.45), 2.1 if big else 1.3, 6.5 if big else 5.0, 0.13)
				num_col = Color("fff0d2")
				num_size = 1.42 if big else (1.24 if bool(opts.get("heavy_fist", false)) else 1.12)
			"slash":
				var sl_tex := "slash_gold_wide" if hcol.r > 0.75 and hcol.g > 0.5 else ("slash_ember" if hcol.r > 0.75 else ("slash_jade" if hcol.g > hcol.r and hcol.g > hcol.b else "slash_frost"))
				vfx.pack_card(sl_tex, hit_p, d2, 2.3 if big else 1.75, 0.22, Color(0.94, 0.94, 0.94, 0.94), 0.0, 1.0, 0.15)
				vfx.add_card("real_spark_burst_cyan" if hcol.b >= hcol.r else "real_spark_burst", hit_p, d2, 2.0 if big else 1.5, 0.22, Color(0.85, 0.85, 0.85, 0.9), 18.0, 1.0, 0.1)
				if big:
					_p9_ground_tex_decal("melee_ground_crack", pos, 4.2, 1.0, Color(0.85, 0.92, 1.0, 0.85))
				if gh != null:
					gh.emit_particles(hit_p, "spark_02.png", Color(0.85, 0.96, 1.0).lerp(hcol, 0.3), 16 if big else 10, 12.0, 0.26, 0.18, d2, 42.0, -14.0)
				vfx.flash_light(hit_p, hcol, 1.7 if big else 1.05, 6.2, 0.11)
				num_col = Color("ffe9b8")
				num_size = 1.38 if big else 1.20
			"qi", "sword":
				vfx.add_card("real_star_flare_cyan", hit_p, d2, 2.0 if big else 1.4, 0.18, Color(0.82, 0.96, 1.0, 1), 20.0, 1.0, 0.0)
				if gh != null:
					gh.emit_particles(hit_p, "spark_04.png", hcol if hcol != Color.WHITE else Color(0.62, 0.92, 1.0), 9 if big else 6, 8.5, 0.25, 0.17, d2, 55.0, -9.0)
				num_col = Color("dff6ff")
				num_size = 1.08 if big else 0.90
			"spark":
				vfx.add_card("real_star_flare", hit_p, d2, 2.1 if big else 1.5, 0.20, hcol, 25.0, 1.0, 0.0)
				vfx.spark(hit_p, Color(hcol.r, hcol.g, hcol.b, 0.95), 10 if big else 6, 8.0, 0.3, 0.2, vfx.spr("star"), true, -6.0)
				num_col = Color("ffd978")
				num_size = 1.12 if big else 0.9
			_:
				vfx.add_card("real_impact_burst", hit_p, d2, 2.0 if big else 1.4, 0.18, hcol, 15.0, 1.0, 0.0)
				vfx.spark(hit_p, Color(hcol.r, hcol.g, hcol.b, 0.9), 6, 5.5, 0.26, 0.2, vfx.spr("sparkle"))
		if crit:
			vfx.add_card("real_star_flare", hit_p, Vector3.ZERO, 1.5, 0.20, Color(0.95, 0.82, 0.38, 0.9), 35.0, 1.0, 0.0)
		# 技能/投射物直接命中额外给轻顿帧与微震屏（近战 melee_arc 已有分级重顿帧，不重复叠加）
		if not (kind in ["melee", "slash", "sword_melee", "sword_p9", "warrior_p9", "ferry_p9"]) and not kind.begins_with("fist") and str(opts.get("src", "")) != "melee":
				hitstop(0.058 if big else 0.032)
				shake(0.30 if big else 0.13)
				punch(0.22 if big else 0.12, d2)
	if gh != null and not is_dot:
		if game_time - _hit_cloth_cd > 0.08:
			_hit_cloth_cd = game_time
			if hero != null and (hv == "fist" or hv == "slash"):
				hero._cloth_kick(-d2 * (1.6 if big else 1.05) + Vector3(0, 0.75, 0) + d2.cross(Vector3.UP) * (0.7 if crit else -0.5))
	var tcol: Color = Color("ffd24a") if crit else num_col
	vfx.float_text(pos + Vector3(0.0, 0.95, 0.0), str(int(round(amt))) + ("!" if crit else ""), tcol, num_size, crit)
	if big and kind == "thunder":
		vfx.ink_drops(pos + Vector3(0.0, 0.6, 0.0), 5, 0.3, 5.0)
	if big and is_dot == false and kind == "thunder":
		shake(0.20)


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
	if not corpses.has(e):
		corpses.append(e)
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
	if has_curio("tongqian"):
		gain = int(ceil(float(gain) * 1.25))
	run_lingshi += gain
	abnormal_hits.erase(e.get_instance_id())
	# 青木墨被动：击杀回复气血
	if hero != null and not hero.dead:
		for rid in relics:
			if str(rid) == "qingmu":
				var qlv: int = int(relic_lv.get("qingmu", 1))
				hero.heal(hero.hp_max * (0.02 + 0.01 * float(qlv - 1)))
				vfx.spark(hero.position + Vector3(0.0, 1.0, 0.0), Color(0.55, 0.95, 0.62, 0.9), 4, 3.0, 0.5, 0.2, vfx.spr("sparkle"), true, 2.0)
	if hero != null and hero.kill_max > 0 and not hero.dead:
		hero.kill_stacks = mini(hero.kill_max, hero.kill_stacks + 1)
	if is_boss and dungeon_active:
		sfx("sfx_boss_slam", 0.95, 0.78)
		hitstop(0.14)
		punch(0.55)
		shake(0.6)
		impact_frame(0.06)
		ui.flash(Color(1.0, 0.88, 0.5), 0.3, 0.55)
		run_lingshi += 120 + dungeon_floor * 25
		hub_state["max_floor"] = maxi(int(hub_state.get("max_floor", 1)), dungeon_floor + 1)
		if dungeon != null and is_instance_valid(dungeon) and dungeon.has_method("spawn_item_drop"):
			var bcid := str(hero.class_id) if hero != null else "sword"
			if bcid not in P9D.CLASS_ORDER:
				bcid = "sword"
			# P11：紫品神兵（最高阶）仅由镇守妖王掉落 —— 必掉本职业紫品本命兵刃 + 橙品 + 一件高阶装备
			dungeon.spawn_item_drop(pos, P9D.make_item(rng, dungeon_floor + 2, 0, "weapon", P9D.RARITY_BOSS_ONLY, bcid))
			dungeon.spawn_item_drop(pos + Vector3(1.3, 0, 0.7), P9D.make_item(rng, dungeon_floor + 2, 0, "", 3, bcid))
			dungeon.spawn_item_drop(pos + Vector3(-1.3, 0, 0.6), P9D.make_item(rng, dungeon_floor + 2, 2, "", -1, bcid))
			ui.banner("镇守妖王伏诛 · 紫品神兵现世", "本命兵刃「%s」已掉落 · 走近自动拾取" % str(P9D.WEAPON_CLASS_NAMES.get(bcid, "兵刃")), 2.6)
		_save()
		return
	if is_boss:
		sfx("sfx_boss_slam", 0.95, 0.78)
		hitstop(0.16)
		punch(0.6)
		# 首领伏诛：impact frame 定格 + 0.16s 慢动作收尾
		impact_frame(0.07)
		hitstop(0.0, 0.16)
		_begin_victory()
		return
	hitstop(0.042)
	sfx("sfx_meat", 0.88, rng.randf_range(0.84, 0.96))
	sfx("sfx_die", 0.16, rng.randf_range(0.92, 1.1))
	var n_drop: int = 1
	if xp_val >= 9.0:
		n_drop = 2
	if is_elite:
		n_drop = 4
	for i in n_drop:
		spawn_pickup(pos, "xp", xp_val / float(n_drop))
	if rng.randf() < 0.06:
		spawn_pickup(pos, "heal", 12.0)
	# P11：妖物也会掉落兵刃/装备（精英必掉 1 件 · 傀儡/石傀/魂火 2% 掉 · 普通 1.2%）
	var drop_item_chance := 0.012
	if is_elite:
		drop_item_chance = 1.0
	elif kind == "puppet" or kind == "golem" or kind == "wisp":
		drop_item_chance = 0.022
	if dungeon_active and dungeon != null and is_instance_valid(dungeon) and dungeon.has_method("spawn_item_drop") and rng.randf() < drop_item_chance:
		var dcid := str(hero.class_id) if hero != null else "sword"
		if dcid not in P9D.CLASS_ORDER:
			dcid = "sword"
		var dhint := "weapon" if rng.randf() < 0.45 else ""
		var ditem: Dictionary = P9D.make_item(rng, dungeon_floor + 1, 1 if is_elite else 0, dhint, -1, dcid)
		var dp := pos + Vector3(rng.randf_range(-0.8, 0.8), 0.0, rng.randf_range(-0.8, 0.8))
		if dungeon.has_method("nearest_walkable"):
			dp = dungeon.nearest_walkable(dp, 0.4)
		dungeon.spawn_item_drop(dp, ditem)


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


func shake(amount: float, _dur: float = 0.32) -> void:
	# trauma 累加模型：幅度按 trauma² 增长、线性衰减（轻击 0.15 / 重击 0.35 / 暴击 0.5）
	trauma = minf(1.0, trauma + amount * 0.85)
	shake_amt = trauma
	shake_t = 0.32


func punch(amount: float, dir: Vector3 = Vector3.ZERO) -> void:
	punch_amt = minf(1.05, maxf(punch_amt, amount))
	# 命中瞬间 FOV 收缩回弹（punch 0.3 → 约 1.35° ≈ 3.5%）
	fov_kick = maxf(fov_kick, amount * 4.5)
	if dir.length() > 0.05:
		punch_dir = Vector3(dir.x, 0.0, dir.z).normalized()


func hitstop(t: float, slow: float = 0.0) -> void:
	hitstop_t = maxf(hitstop_t, t)
	if slow > 0.0:
		slowmo_t = maxf(slowmo_t, slow)


## 顿帧定格（Impact Frame）：暴击/重击/斩杀瞬间全屏 1–2 帧黑白反色 + 径向速度线
func impact_frame(dur: float = 0.05) -> void:
	if ui == null:
		return
	ui.screen_impact(dur)


const SFX_LIB_DIR := "res://assets/audio/sfx_lib/"
var sfx_variants: Dictionary = {}
var _last_sfx_pick: Dictionary = {}


func _seq_files(prefix: String, nums: Array) -> Array:
	var out: Array = []
	for n in nums:
		out.append("%s%d.wav" % [prefix, int(n)])
	return out


func _ensure_sfx_variants() -> void:
	if not sfx_variants.is_empty():
		return
	# 拳脚：布料甩风声 + 空气破风声；命中 = Kenney 冲击拳肉闷响 + Fresh Meat 真实肉响
	sfx_variants["sfx_punch_whoosh"] = _seq_files("cloth_", [1, 2, 3]) + _seq_files("air_whoosh_", [1, 2, 3])
	sfx_variants["sfx_punch_impact"] = _seq_files("punch_med_", [0, 1, 2, 3, 4]) + _seq_files("meat_", [1, 2, 3, 4])
	sfx_variants["sfx_punch_heavy"] = _seq_files("punch_heavy_", [0, 1, 2, 3, 4])
	sfx_variants["sfx_meat"] = _seq_files("meat_", [1, 2, 3, 4])
	sfx_variants["sfx_heavy_thud"] = _seq_files("heavy_thud_", [0, 1])
	# 刀剑：Katana / Sabre / Axe 真实挥剑破空（多连录自动切单招）；拔刀 = 快拔刀 + 慢拔刀 + 出鞘金属摩擦
	sfx_variants["sfx_sword_swing"] = _seq_files("katana_swing_", [1, 2, 3]) + _seq_files("sabre_swing_", [1, 2, 3, 4]) + _seq_files("axe_swing_", [1, 2, 3, 4])
	sfx_variants["sfx_sword_draw"] = ["katana_draw_fast_1.wav", "katana_draw_fast_2.wav", "katana_draw_slow_1.wav"] + _seq_files("knife_draw_", [1, 2, 3])
	# 刀剑交击：17 种真实钢材相击（Medieval Weapon Impacts + StarNinjas Sword Clash）
	sfx_variants["sfx_steel_clash"] = _seq_files("clash_1_", [1, 2, 3, 4, 5]) + _seq_files("clash_2_", [1, 2, 3, 4]) + _seq_files("clash_3_", [1, 2, 3, 4]) + _seq_files("sword_clash_", [1, 2, 3, 4])
	# 五行法术：150 Game Effects Sounds（火/冰/木/土/雷）
	sfx_variants["sfx_fire_cast"] = _seq_files("fire_imp_", [1, 2, 3, 4]) + ["blast_1.wav"]
	sfx_variants["sfx_ice_cast"] = _seq_files("ice_imp_", [1, 2, 3, 4])
	sfx_variants["sfx_plant_cast"] = _seq_files("plant_imp_", [1, 2, 3, 4])
	sfx_variants["sfx_earth_cast"] = _seq_files("earth_imp_", [1, 2, 3, 4]) + ["heavy_thud_0.wav"]
	sfx_variants["sfx_electric_zap"] = _seq_files("zap_", [1, 2, 3]) + ["light_imp_2.wav"]
	sfx_variants["sfx_shield_block"] = _seq_files("shield_blk_", [1, 2, 3, 4])
	sfx_variants["sfx_potion"] = ["potion_take_1_1.wav", "potion_take_1_2.wav", "potion_take_2_1.wav", "potion_take_2_2.wav"]
	sfx_variants["sfx_step_lib"] = _seq_files("step_stone_", [0, 1, 2, 3, 4])
	# ---- P9 赛博武侠冷兵器/法术/机关/魂镰音效池（GitHub CC0 实录采样） ----
	sfx_variants["sfx_magic_bolt"] = _seq_files("p9_magic_bolt_", [0, 1, 2, 3, 4, 5]) + _seq_files("zap_", [1, 2, 3])
	sfx_variants["sfx_cyber_sword"] = _seq_files("p9_sword_draw_", [0, 1, 2, 3, 4]) + _seq_files("katana_swing_", [1, 2, 3])
	sfx_variants["sfx_laser_bolt"] = _seq_files("p9_magic_bolt_", [0, 1, 2, 3, 4, 5]) + ["zap_1.wav", "zap_3.wav"]
	sfx_variants["sfx_servo"] = ["p9_servo_mech_0.wav", "p9_servo_mech_1.wav"]
	sfx_variants["sfx_chain"] = _seq_files("p9_chain_clink_", [0, 1, 2, 3])
	sfx_variants["sfx_soul_wail"] = _seq_files("p9_soul_wail_", [0, 1, 2, 3, 4])
	sfx_variants["sfx_hit_impact"] = _seq_files("meat_", [1, 2, 3, 4]) + _seq_files("punch_heavy_", [0, 1, 2])
	# 旧逻辑 key 映射到真实录制变体（不再使用程序合成音）
	sfx_variants["sfx_slash"] = ["slice_1.wav", "slice_2.wav", "chop.wav", "katana_swing_1.wav", "sabre_swing_2.wav"]
	sfx_variants["sfx_sword_hit"] = _seq_files("sword_atk_", [1, 2, 3, 4, 5, 6]) + ["slice_1.wav", "slice_2.wav"]
	sfx_variants["sfx_hit"] = ["punch_med_0.wav", "punch_med_1.wav", "meat_1.wav", "meat_2.wav"]
	sfx_variants["sfx_thunder"] = ["thunder_real_1.wav", "light_imp_1.wav", "light_imp_3.wav", "light_imp_4.wav"]
	sfx_variants["sfx_thunder_ready"] = ["zap_1.wav", "zap_2.wav"]
	sfx_variants["sfx_dash"] = _seq_files("air_whoosh_", [1, 2, 3]) + ["air_move.wav"]
	# ---- P7 非战斗系统/界面/修炼音效替换为 GitHub CC0 实录拟音（拳脚刀剑与五法术战斗池保持不动） ----
	sfx_variants["sfx_ui"] = ["p7_ui_tap_0.wav", "p7_ui_tap_1.wav", "p7_ui_tap_2.wav", "p7_ui_tap_3.wav", "p7_ui_tap_4.wav", "p7_ui_tap_5.wav"]
	sfx_variants["sfx_card"] = ["p7_scroll_0.wav", "p7_scroll_1.wav", "p7_scroll_2.wav", "p7_scroll_3.wav", "p7_scroll_4.wav", "p7_scroll_5.wav", "p7_scroll_6.wav"]
	sfx_variants["sfx_pickup"] = ["p7_gem_0.wav", "p7_gem_1.wav", "p7_gem_2.wav", "p7_gem_3.wav"]
	sfx_variants["sfx_levelup"] = ["p7_levelup_0.wav", "p7_levelup_1.wav", "p7_levelup_2.wav", "p7_levelup_3.wav", "p7_levelup_4.wav", "p7_levelup_5.wav"]
	sfx_variants["sfx_wave"] = ["p7_wave_horn_0.wav", "p7_wave_horn_1.wav", "p7_wave_horn_2.wav", "p7_wave_horn_3.wav"]
	sfx_variants["sfx_win"] = ["p7_win_0.wav", "p7_win_1.wav", "p7_win_2.wav"]
	sfx_variants["sfx_lose"] = ["p7_lose_0.wav", "p7_lose_1.wav", "p7_lose_2.wav"]
	sfx_variants["sfx_hurt"] = ["p7_hurt_0.wav", "p7_hurt_1.wav", "p7_hurt_2.wav", "p7_hurt_3.wav", "p7_hurt_4.wav", "p7_hurt_5.wav"]
	sfx_variants["sfx_die"] = ["p7_die_0.wav", "p7_die_1.wav", "p7_die_2.wav", "p7_die_3.wav", "p7_die_4.wav"]
	sfx_variants["sfx_shop"] = ["p7_shop_0.wav", "p7_shop_1.wav", "p7_shop_2.wav", "p7_shop_3.wav", "p7_shop_4.wav", "p7_shop_5.wav"]
	sfx_variants["sfx_coins"] = ["p7_coins_0.wav", "p7_coins_1.wav", "p7_coins_2.wav", "p7_coins_3.wav", "p7_coins_4.wav", "p7_coins_5.wav"]
	sfx_variants["sfx_forge"] = ["p7_forge_0.wav", "p7_forge_1.wav", "p7_forge_2.wav", "p7_forge_3.wav", "p7_forge_4.wav", "p7_forge_5.wav", "p7_forge_6.wav", "p7_forge_7.wav"]
	sfx_variants["sfx_bell"] = ["p7_bell_0.wav", "p7_bell_1.wav", "p7_bell_2.wav", "p7_bell_3.wav"]
	sfx_variants["sfx_treasure"] = ["p7_treasure_0.wav", "p7_treasure_1.wav", "p7_treasure_2.wav", "p7_treasure_3.wav"]
	sfx_variants["sfx_portal"] = ["p7_portal_0.wav", "p7_portal_1.wav", "p7_portal_2.wav"]
	sfx_variants["sfx_confirm"] = ["p7_confirm_0.wav", "p7_confirm_1.wav", "p7_confirm_2.wav"]
	sfx_variants["sfx_equip"] = ["p7_equip_0.wav", "p7_equip_1.wav", "p7_equip_2.wav", "p7_equip_3.wav"]
	sfx_variants["sfx_relic_chime"] = ["p7_relic_chime_0.wav", "p7_relic_chime_1.wav", "p7_relic_chime_2.wav", "p7_relic_chime_3.wav"]
	sfx_variants["sfx_heal_pickup"] = ["p7_heal_bottle_0.wav", "p7_heal_bottle_1.wav", "p7_heal_bottle_2.wav"]
	sfx_variants["sfx_wood_deny"] = ["p7_wood_deny_0.wav", "p7_wood_deny_1.wav"]


func _load_sfx_pool(sfx_name: String) -> Array:
	_ensure_sfx_variants()
	var pool: Array = []
	if sfx_variants.has(sfx_name):
		for fn in sfx_variants[sfx_name]:
			var lp := SFX_LIB_DIR + str(fn)
			if ResourceLoader.exists(lp):
				var st: AudioStream = load(lp)
				if st != null:
					pool.append(st)
	if pool.is_empty():
		var p := "res://assets/audio/%s.wav" % sfx_name
		if ResourceLoader.exists(p):
			var st2: AudioStream = load(p)
			if st2 != null:
				pool.append(st2)
	return pool


func sfx(sfx_name: String, vol: float = 1.0, pitch: float = 1.0) -> void:
	if not stream_cache.has(sfx_name):
		stream_cache[sfx_name] = _load_sfx_pool(sfx_name)
	var pool: Array = stream_cache[sfx_name]
	if pool.is_empty() or audio_players.is_empty():
		return
	var idx := rng.randi_range(0, pool.size() - 1)
	if pool.size() > 1 and int(_last_sfx_pick.get(sfx_name, -1)) == idx:
		idx = (idx + 1 + rng.randi_range(0, pool.size() - 2)) % pool.size()
	_last_sfx_pick[sfx_name] = idx
	var st: AudioStream = pool[idx]
	if st == null:
		return
	var pl: AudioStreamPlayer = audio_players[audio_idx]
	audio_idx = (audio_idx + 1) % audio_players.size()
	pl.stream = st
	pl.volume_db = linear_to_db(clampf(vol, 0.001, 2.0))
	pl.pitch_scale = clampf(pitch, 0.5, 2.2)
	pl.play()


# ===========================================================================
# P7 BGM 场景配乐 / Boss 阶段音乐 / 自然与地牢环境音 / 山门鸟鸣
# ===========================================================================
func _resolve_bgm_key() -> String:
	if state == "paused":
		return bgm_cur_id if bgm_cur_id != "" else "menu"
	if state == "menu" or state == "story":
		return "menu"
	if state == "hub":
		return "hub_%d" % (hub_bgm_idx + 1)
	if state == "playing":
		if secret_active:
			return "swordtomb" if secret_biome == "swordtomb" else "crypt"
		if boss != null and is_instance_valid(boss) and not boss.dead:
			if boss.hp > boss.hp_max * 0.5:
				boss_phase2 = false
				return "boss_2"
			boss_phase2 = true
			return "boss_1"
		boss_phase2 = false
		return "battle_%d" % (battle_bgm_idx + 1)
	if state == "result":
		return "menu"
	return bgm_cur_id if bgm_cur_id != "" else "menu"


func _bgm_vol_mult() -> float:
	match state:
		"paused":
			return 0.32
		"dying", "ending":
			return 0.0
		"result":
			return 0.45
		_:
			return 1.0


func _start_bgm_player(idx: int, key: String) -> void:
	var pl: AudioStreamPlayer = bgm_players[idx]
	pl.stop()
	var path := BGM_DIR + str(BGM_CATALOG[key]["file"])
	if not bgm_cache.has(path):
		if not ResourceLoader.exists(path):
			return
		bgm_cache[path] = load(path)
	var st: AudioStream = bgm_cache[path]
	bgm_track_vol[idx] = float(BGM_CATALOG[key].get("vol", 1.0))
	if st is AudioStreamOggVorbis:
		var dup := (st as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		dup.loop = bool(BGM_CATALOG[key].get("loop", true))
		pl.stream = dup
	elif st is AudioStreamMP3:
		var dup_mp3 := (st as AudioStreamMP3).duplicate() as AudioStreamMP3
		dup_mp3.loop = bool(BGM_CATALOG[key].get("loop", true))
		pl.stream = dup_mp3
	else:
		pl.stream = st
	pl.pitch_scale = 1.0
	pl.volume_db = -80.0
	pl.play()


func _tick_bgm(rdelta: float) -> void:
	if bgm_players.size() != 2:
		return
	# 山门多曲轮换：一曲自然播完后切下一首（不重复单调循环同一首）
	if state == "hub" and bgm_cur_id.begins_with("hub_") and float(bgm_fades[bgm_front]) > 0.85:
		if not (bgm_players[bgm_front] as AudioStreamPlayer).playing:
			hub_bgm_idx = (hub_bgm_idx + 1) % 3
	# 普通地牢战斗曲每隔约 52s 轮换下一首，避免单曲长刷单调
	if state == "playing" and not secret_active and bgm_cur_id.begins_with("battle_"):
		bgm_elapsed += rdelta
		if bgm_elapsed >= 52.0:
			bgm_elapsed = 0.0
			battle_bgm_idx = (battle_bgm_idx + 1) % 3
	else:
		bgm_elapsed = 0.0
	var desired := _resolve_bgm_key()
	var mult := _bgm_vol_mult()
	if desired != bgm_cur_id and BGM_CATALOG.has(desired):
		bgm_targets[bgm_front] = 0.0
		bgm_front = 1 - bgm_front
		bgm_cur_id = desired
		bgm_keys[bgm_front] = desired
		bgm_targets[bgm_front] = 1.0
		bgm_fades[bgm_front] = 0.0
		_start_bgm_player(bgm_front, desired)
	for i in range(2):
		var pl: AudioStreamPlayer = bgm_players[i]
		var tgt: float = float(bgm_targets[i]) if i == bgm_front else 0.0
		bgm_targets[i] = tgt
		bgm_fades[i] = move_toward(float(bgm_fades[i]), tgt, rdelta * BGM_CROSS_RATE)
		var fade: float = clampf(float(bgm_fades[i]), 0.0, 1.0)
		var m: float = mult if i == bgm_front else 1.0
		pl.volume_db = linear_to_db(maxf(0.0001, fade * float(bgm_track_vol[i]) * m))
		if i != bgm_front and fade <= 0.002 and pl.playing:
			pl.stop()


func _resolve_amb_key() -> String:
	if state == "hub" or state == "story":
		return "amb_hub"
	if state == "playing":
		return "amb_dungeon"
	if state == "paused":
		return amb_cur_key
	return ""


func _start_amb_player(idx: int, key: String) -> void:
	var pl: AudioStreamPlayer = amb_players[idx]
	pl.stop()
	if key == "":
		return
	var fn := "amb_hub.ogg" if key == "amb_hub" else "amb_dungeon.ogg"
	var path := BGM_DIR + fn
	if not amb_cache.has(path):
		if not ResourceLoader.exists(path):
			return
		amb_cache[path] = load(path)
	var st: AudioStream = amb_cache[path]
	amb_track_vol[idx] = 0.62 if key == "amb_hub" else 0.58
	if st is AudioStreamOggVorbis:
		var dup := (st as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		dup.loop = true
		pl.stream = dup
	else:
		pl.stream = st
	pl.volume_db = -80.0
	pl.play()


func _tick_ambience(rdelta: float) -> void:
	if amb_players.size() != 2:
		return
	var desired := _resolve_amb_key()
	if desired != amb_cur_key:
		var old_front := amb_front
		amb_front = 1 - amb_front if desired != "" else amb_front
		if desired != "":
			amb_cur_key = desired
			amb_keys[amb_front] = desired
			_start_amb_player(amb_front, desired)
		# 旧播放器自然在循环里淡出
		if desired == "":
			amb_cur_key = ""
			amb_keys[old_front] = ""
	for i in range(2):
		var pl: AudioStreamPlayer = amb_players[i]
		var is_cur: bool = (amb_keys[i] != "" and amb_keys[i] == amb_cur_key)
		var tgt: float = 1.0 if (is_cur and amb_cur_key != "") else 0.0
		var cur_f: float = float(amb_fades[i])
		cur_f = move_toward(cur_f, tgt, rdelta * 0.6)
		amb_fades[i] = cur_f
		var mult: float = 0.35 if state == "paused" else 1.0
		pl.volume_db = linear_to_db(maxf(0.0001, cur_f * float(amb_track_vol[i]) * mult))
		if cur_f <= 0.002 and pl.playing:
			pl.stop()


func _tick_music(rdelta: float) -> void:
	_tick_bgm(rdelta)
	_tick_ambience(rdelta)
	# 山门随机远鸟鸣点缀（清幽山居氛围）
	if state == "hub" and bird_player != null and not bird_streams.is_empty():
		bird_cd -= rdelta
		if bird_cd <= 0.0:
			bird_cd = rng.randf_range(7.5, 15.0)
			if not bird_player.playing:
				bird_player.stream = bird_streams[rng.randi_range(0, bird_streams.size() - 1)]
				bird_player.pitch_scale = rng.randf_range(0.95, 1.1)
				bird_player.volume_db = linear_to_db(rng.randf_range(0.06, 0.11))
				bird_player.play()
	elif state != "hub":
		bird_cd = 4.0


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
				sfx("sfx_heal_pickup", 0.5, 1.0)
			node.queue_free()
			pickups.remove_at(i)


# ===========================================================================
# LEVEL UP / DRAFT
# ===========================================================================
func on_level_up() -> void:
	pending_drafts = 0
	hub_state["attr_points"] = int(hub_state.get("attr_points", 0)) + 1
	hub_state["skill_pts"] = int(hub_state.get("skill_pts", 0)) + 1
	var auto_cards: Array = _roll_cards(1)
	if auto_cards.size() > 0:
		_apply_card_effect(auto_cards[0])
	if vfx != null and hero != null:
		vfx.level_up(hero.position)
		vfx.float_text(hero.position + Vector3(0.0, 2.85, 0.0), "潜能点 +1 · 技能点 +1（山门天机碑分配/修习技能树）", Color("8fdcff"), 0.95)
	sfx("sfx_levelup", 0.78)
	ui.flash(Color(1.0, 0.9, 0.62), 0.2, 0.4)
	if state == "draft":
		state = "playing"
		ui.hide_draft()
		if hero != null:
			hero.input_enabled = true
	_save()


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
		if int(upgrade_levels.get(id, 0)) < int(up["max"]):
			pool.append({"kind": "upgrade", "id": id, "w": float(RARITY[int(up["rarity"])]["weight"])})
	# 墨宝：空槽可纳新墨宝（权重高）；已装配的墨宝可升重
	for rid in MoJing.RELIC_ORDER:
		if relics.has(rid):
			if int(relic_lv.get(rid, 1)) < RELIC_MAX_LV:
				pool.append({"kind": "relic_lv", "id": rid, "w": 6.0})
		elif relics.size() < RELIC_SLOTS:
			pool.append({"kind": "relic_new", "id": rid, "w": 9.0})
	# 奇珍：与墨宝 / 墨灵联动的被动
	for cid in MoJing.CURIO_ORDER:
		if not curio_lv.has(cid):
			pool.append({"kind": "curio", "id": cid, "w": 4.5})
	var out: Array = []
	for k in n:
		if pool.is_empty():
			break
		var total := 0.0
		for p in pool:
			total += float(p["w"])
		var r := rng.randf() * total
		var pick: Dictionary = pool[0]
		for p in pool:
			r -= float(p["w"])
			if r <= 0.0:
				pick = p
				break
		pool.erase(pick)
		var card := _make_card(pick)
		if not card.is_empty():
			out.append(card)
	return out


func _make_card(pick: Dictionary) -> Dictionary:
	var kind: String = str(pick["kind"])
	var id: String = str(pick["id"])
	match kind:
		"upgrade":
			for up in UPGRADES:
				if str(up["id"]) == id:
					var lv: int = int(upgrade_levels.get(id, 0))
					var rar: Dictionary = RARITY[int(up["rarity"])]
					return {
						"id": id, "kind": "upgrade", "name": str(up["name"]), "glyph": str(up["glyph"]),
						"desc": str(up["desc"]), "rarity": int(up["rarity"]),
						"rarity_char": str(rar["char"]), "rarity_name": str(rar["name"]), "color": rar["color"],
						"level_text": "初悟" if lv <= 0 else "第%s重" % _cn_num(lv + 1),
					}
		"relic_new", "relic_lv":
			var rl: Dictionary = MoJing.RELICS[id]
			var el: String = MoJing.relic_element(id)
			var slot: int = relics.find(id) if kind == "relic_lv" else relics.size()
			var lv2: int = mini(RELIC_MAX_LV, int(relic_lv.get(id, 1)) + 1) if kind == "relic_lv" else 1
			var key_num: int = clampi(slot + 1, 1, RELIC_SLOTS)
			return {
				"id": ("relic_new:" if kind == "relic_new" else "relic_lv:") + id, "kind": kind, "relic_id": id,
				"name": str(rl["name"]), "glyph": str(rl["glyph"]),
				"desc": "〔被动〕%s\n〔主动 · %d 键〕%s" % [MoJing.relic_passive(id, lv2), key_num, MoJing.relic_active(id, lv2)],
				"rarity": 2, "rarity_char": MoJing.element_name(el),
				"rarity_name": "墨宝 · %s系" % MoJing.element_name(el), "color": MoJing.element_color(el),
				"level_text": ("初得 · 入第 %d 槽" % (slot + 1)) if kind == "relic_new" else ("升至第%s重" % _cn_num(lv2)),
			}
		"curio":
			if MoJing.CURIOS.has(id):
				var c: Dictionary = MoJing.CURIOS[id]
				return {
					"id": "curio:" + id, "kind": "curio", "curio_id": id,
					"name": str(c["name"]), "glyph": str(c["glyph"]), "desc": "〔奇珍〕" + str(c["desc"]),
					"rarity": 2, "rarity_char": "珍", "rarity_name": "奇珍", "color": Color("d8b46a"),
					"level_text": "初得",
				}
	return {}


func _cn_num(n: int) -> String:
	if n >= 0 and n < CN_NUM.size():
		return CN_NUM[n]
	return str(n)


func _apply_card_effect(card: Dictionary) -> void:
	var kind: String = str(card.get("kind", "upgrade"))
	match kind:
		"relic_new":
			_equip_relic(str(card["relic_id"]), 1)
		"relic_lv":
			_upgrade_relic(str(card["relic_id"]))
		"curio":
			add_curio(str(card["curio_id"]))
		_:
			var id: String = str(card["id"])
			upgrade_levels[id] = int(upgrade_levels.get(id, 0)) + 1
			hero.apply_upgrade(id)


func _choose_card(index: int) -> void:
	if state == "route":
		_choose_route(index)
		return
	if state != "draft":
		return
	if index < 0 or index >= draft_cards.size():
		return
	var card: Dictionary = draft_cards[index]
	_apply_card_effect(card)
	ui.hide_draft()
	sfx("sfx_confirm", 0.9)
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
# 《墨境》式构筑：墨宝（被动 + 1/2 键主动） / 墨灵（21 形态·自动攻击·灵技） / 奇珍 / 丹药
# ===========================================================================
func has_curio(id: String) -> bool:
	return int(curio_lv.get(id, 0)) > 0


func _relic_passive_add(id: String, lv: int, sign: float) -> void:
	if hero == null:
		return
	match id:
		"baihu":
			hero.crit_rate = maxf(0.0, hero.crit_rate + sign * (0.10 + 0.05 * float(lv - 1)))
			hero.crit_dmg = maxf(1.0, hero.crit_dmg + sign * (0.20 + 0.10 * float(lv - 1)))
		"qingmu":
			hero.regen = maxf(0.0, hero.regen + sign * 0.5 * float(lv))
		"zhenyue":
			var sh: float = sign * (20.0 + 10.0 * float(lv - 1))
			hero.shield_max = maxf(0.0, hero.shield_max + sh)
			if sign > 0.0:
				hero.shield = hero.shield_max
				hero.shield_t = hero.shield_cd
			else:
				hero.shield = minf(hero.shield, hero.shield_max)


func _equip_relic(rid: String, lv: int) -> void:
	if not MoJing.RELICS.has(rid):
		return
	if relics.has(rid):
		_upgrade_relic(rid)
		return
	if relics.size() >= RELIC_SLOTS:
		# 满槽：替换第一槽，第二槽保留
		var old: String = str(relics[0])
		_relic_passive_add(old, int(relic_lv.get(old, 1)), -1.0)
		relic_lv.erase(old)
		relics.remove_at(0)
		relic_cd[0] = 0.0
	relics.append(rid)
	relic_lv[rid] = clampi(lv, 1, RELIC_MAX_LV)
	_relic_passive_add(rid, int(relic_lv[rid]), 1.0)
	_sync_run_pet()
	vfx.float_text(hero.position + Vector3(0.0, 2.0, 0.0), "墨宝 · %s（墨灵化形：%s）" % [str(MoJing.RELICS[rid]["name"]), str(pet.form.get("name", ""))], MoJing.relic_color(rid), 1.0)


func _upgrade_relic(rid: String) -> void:
	if not relics.has(rid):
		_equip_relic(rid, 1)
		return
	var lv: int = int(relic_lv.get(rid, 1))
	if lv >= RELIC_MAX_LV:
		return
	_relic_passive_add(rid, lv, -1.0)
	relic_lv[rid] = lv + 1
	_relic_passive_add(rid, lv + 1, 1.0)
	_sync_run_pet()
	vfx.float_text(hero.position + Vector3(0.0, 2.0, 0.0), "%s · 第%s重" % [str(MoJing.RELICS[rid]["name"]), _cn_num(lv + 1)], MoJing.relic_color(rid), 1.0)


func add_curio(id: String) -> void:
	if not MoJing.CURIOS.has(id):
		return
	curio_lv[id] = int(curio_lv.get(id, 0)) + 1
	match id:
		"tongxin":
			hero.pet_mult += 0.4
		"bolang":
			hero.pet_rate_mult *= 0.72
		"shuangyu":
			hero.pet_cd_mult *= 0.75
		"zhusha":
			burn_mult += 0.5
		"zhenzhi":
			hero.shield_max += 25.0
			hero.shield = hero.shield_max
			hero.shield_t = hero.shield_cd
			hero.thorns += 12.0
		"guijia":
			hero.dmg_taken_mult *= 0.88


func _grant_random_curio() -> String:
	var cands: Array = []
	for cid in MoJing.CURIO_ORDER:
		if not curio_lv.has(cid):
			cands.append(cid)
	if cands.is_empty():
		return ""
	var pick: String = str(cands[rng.randi_range(0, cands.size() - 1)])
	add_curio(pick)
	return pick


func _apply_elixir(id: String) -> void:
	var e: Dictionary = MoJing.elixir_by_id(id)
	if e.is_empty():
		return
	match id:
		"hugu":
			hero.dmg_mult += 0.15
		"longyan":
			hero.crit_rate += 0.10
			hero.crit_dmg += 0.25
		"tongling":
			hero.pet_mult += 0.30
			hero.pet_cd_mult *= 0.85
		"guixi":
			hero.hp_max += 25.0
			hero.heal(25.0)
		"juling":
			hero.thunder_cd *= 0.8
			hero.swords_cd *= 0.8
	hero.play_action("U_Consume", 0.72, 1.25)
	sfx("sfx_potion", 0.75, rng.randf_range(0.96, 1.06))
	sfx("sfx_relic_chime", 0.38, 1.05)
	vfx.ring_pulse(hero.position, 2.2, Color(0.55, 0.95, 0.65, 0.9), 0.5)
	if gh != null:
		gh.cast_ring(hero.position + Vector3(0, 1.0, 0), Color(1.0, 0.86, 0.42), 2.8, 0.65)
		gh.burst(hero.position + Vector3(0, 1.45, 0), "star_04.png", Color(1.0, 0.95, 0.65), Color(0.4, 0.92, 0.6), 2.5, 0.75, 1.8)
		gh.emit_particles(hero.position + Vector3(0, 0.4, 0), "magic_02.png", Color(1.0, 0.9, 0.5), 16, 2.2, 1.0, 0.2, Vector3.UP, 40.0, 2.0)
	vfx.float_text(hero.position + Vector3(0.0, 1.9, 0.0), "服丹 · " + str(e.get("name", "")), Color(0.78, 0.95, 0.8), 1.0)


func _apply_hit_passives(e: Enemy) -> void:
	if e == null or not is_instance_valid(e) or e.dead:
		return
	for rid in relics:
		var id: String = str(rid)
		var lv: int = int(relic_lv.get(id, 1))
		match id:
			"zhuque":
				if rng.randf() < 0.30 + 0.10 * float(lv - 1):
					var max_st: int = 5 + (3 if has_curio("zhusha") else 0)
					if e.burn < max_st:
						e.add_burn(1, 4.0)
						_note_abnormal(e)
			"xuanming":
				e.add_slow(0.25 + 0.08 * float(lv - 1), 1.8)


func _apply_pet_status(e: Enemy) -> void:
	if e == null or not is_instance_valid(e) or e.dead or pet == null:
		return
	if rng.randf() > 0.45:
		return
	var els: Array = pet.form.get("elements", [])
	if els.is_empty():
		return
	var el: String = str(els[rng.randi_range(0, els.size() - 1)])
	match el:
		"huo":
			var max_st: int = 5 + (3 if has_curio("zhusha") else 0)
			if e.burn < max_st:
				e.add_burn(1, 4.0)
				_note_abnormal(e)
		"mu":
			e.add_poison(maxf(3.0, hero.atk_dmg * 0.22 * _pet_scale()), 3.0)
			_note_abnormal(e)
		"shui":
			e.add_slow(0.30, 2.0)
		"jin":
			e.add_vuln(2.5)
			_note_abnormal(e)
		"tu":
			e.add_vuln(2.0)


## 织光梭：对同一妖物每累计 3 次异常，追加 30 真伤
func _note_abnormal(e: Enemy) -> void:
	_note_abnormal_n(e, 1)


func _note_abnormal_n(e: Enemy, times: int) -> void:
	if not has_curio("zhiguang") or e == null or not is_instance_valid(e) or e.dead:
		return
	var eid: int = e.get_instance_id()
	var n: int = int(abnormal_hits.get(eid, 0)) + times
	if n >= 3:
		abnormal_hits[eid] = 0
		var dmg: float = 30.0
		if is_instance_valid(e) and not e.dead:
			e.take_damage(dmg, {})
			vfx.float_text(e.position + Vector3(0.0, 1.05, 0.0), "梭 · %d" % int(dmg), Color("ffe08a"), 0.95, true)
			vfx.spark(e.position + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.9, 0.6, 0.95), 6, 5.0, 0.3, 0.2, vfx.spr("sparkle"), true, -2.0)
	else:
		abnormal_hits[eid] = n


## 异常伤害结算（由 Enemy._tick_status 每 0.5 秒汇总调用；不暴击、不再触发被动）
func apply_dot(e: Enemy, kind: String, amt: float) -> void:
	if e == null or not is_instance_valid(e) or e.dead or state != "playing":
		return
	var col: Color = MoJing.STATUS_COLORS.get(kind, Color(1.0, 0.8, 0.5))
	var dmg: float = amt * hero.final_mult
	e.take_damage(dmg, {})
	if is_instance_valid(e) and not e.dead:
		vfx.float_text(e.position + Vector3(0.0, 0.95 + 0.14 * sin(game_time * 9.0), 0.0), str(int(round(dmg))), col, 0.72)
		if kind == "burn":
			vfx.spark(e.position + Vector3(0.0, 0.8, 0.0), Color(1.0, 0.55, 0.25, 0.85), 2, 2.4, 0.3, 0.16, vfx.spr("sparkle"), true, 1.5)
		else:
			vfx.spark(e.position + Vector3(0.0, 0.8, 0.0), Color(0.5, 0.9, 0.45, 0.85), 2, 2.0, 0.34, 0.16, vfx.spr("sparkle"), true, 1.0)


# ---- 墨灵 ----
func _pet_scale() -> float:
	var m: float = float(pet.form.get("mult", 1.0)) if pet != null else 1.0
	return hero.pet_mult * m


func _pet_dmg(pct: float) -> float:
	return hero.atk_dmg * pct * 0.01 * _pet_scale() * hero.mult()


func _nearest_enemy_to(pos: Vector3, max_d: float) -> Enemy:
	var best: Enemy = null
	var bd: float = max_d * max_d
	for e in enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var dx: float = e.position.x - pos.x
		var dz: float = e.position.z - pos.z
		var d2: float = dx * dx + dz * dz
		if d2 < bd:
			bd = d2
			best = e
	return best


func pet_auto_attack(p: InkPet) -> bool:
	if state != "playing" or p == null or hero == null or hero.dead:
		return false
	var target: Enemy = _nearest_enemy_to(p.position, 11.0)
	if target == null:
		return false
	var dir: Vector3 = target.position - p.position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	spawn_shot("pet_shot", p.position, dir, {"speed": 17.0, "life": 0.85, "radius": 0.8, "dmg": _pet_dmg(90.0), "pierce": 1, "size": 1.0, "color": p.form_color()})
	sfx("sfx_punch_whoosh", 0.13, 1.45)
	return true


func pet_cast_ult(p: InkPet) -> bool:
	if state != "playing" or p == null or hero == null or hero.dead:
		return false
	var has_target := false
	for e in enemies:
		if is_instance_valid(e) and not e.dead and Vector2(e.position.x - hero.position.x, e.position.z - hero.position.z).length() <= 7.0:
			has_target = true
			break
	if not has_target:
		return false
	var col: Color = p.form_color()
	var radius: float = 4.8 * (1.25 if str(p.form.get("tier", "")) == "相生形态" else 1.0)
	var dmg: float = _pet_dmg(240.0)
	hero.play_action("U_Interact", 0.42, 2.1)
	_cloth_kick_pet(col)
	vfx.ring_pulse(p.position, 3.0, Color(col.r, col.g, col.b, 0.95), 0.5)
	if gh != null:
		gh.seal(hero.position, radius * 0.95, col, 1.3, 5, 0.85)
		gh.cast_ring(p.position + Vector3(0, 0.4, 0), col, radius * 1.15, 0.55)
		gh.burst(p.position + Vector3(0, 0.6, 0), "magic_03.png", Color(1, 1, 1).lerp(col, 0.4), col, radius * 1.2, 0.6, 2.8)
	vfx.ring_pulse(hero.position, radius, Color(col.r, col.g, col.b, 0.9), 0.6)
	vfx.add_card("real_star_flare", p.position + Vector3(0.0, 0.3, 0.0), Vector3.ZERO, radius * 1.5, 0.42, Color(minf(1.0, col.r + 0.2), minf(1.0, col.g + 0.2), minf(1.0, col.b + 0.2)), 40.0, 0.5, 0.0)
	vfx.flip(7, p.position + Vector3(0.0, 0.4, 0.0), radius * 0.9, true, Color(col.r, col.g, col.b, 0.9), 40.0)
	area_damage(hero.position, radius, dmg, {"kind": "pet", "hit_vfx": "spark", "color": col, "big": true})
	for e in enemies.duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		if Vector2(e.position.x - hero.position.x, e.position.z - hero.position.z).length() <= radius + e.radius:
			_apply_pet_status(e)
			_apply_pet_status(e)
	sfx("sfx_relic_chime", 0.55, 1.1)
	shake(0.3)
	punch(0.22)
	vfx.float_text(p.position + Vector3(0.0, 1.25, 0.0), "灵技 · " + str(p.form.get("ult", "墨灵弹")), Color(minf(1.0, col.r + 0.2), minf(1.0, col.g + 0.2), minf(1.0, col.b + 0.2)), 1.05, true)
	return true


func _cloth_kick_pet(col: Color) -> void:
	if hero != null:
		hero._cloth_kick(Vector3(0.0, 2.2, 0.0) - hero.face_dir * 1.4)


# ---- 墨宝主动技（1 / 2 键）----
func try_cast_relic(slot: int) -> bool:
	if state != "playing" or hero == null or hero.dead:
		return false
	if slot < 0 or slot >= RELIC_SLOTS:
		return false
	if slot >= relics.size():
		vfx.float_text(hero.position + Vector3(0.0, 2.05, 0.0), "第 %d 槽未装配墨宝" % (slot + 1), Color("cfd6e6"), 0.78)
		return false
	if float(relic_cd[slot]) > 0.0:
		return false
	var id: String = str(relics[slot])
	var lv: int = int(relic_lv.get(id, 1))
	relic_cd[slot] = _relic_cd(id)
	var col: Color = MoJing.relic_color(id)
	sfx("sfx_relic_chime", 0.45, 1.1)
	vfx.ring_pulse(hero.position, 2.2, Color(col.r, col.g, col.b, 0.9), 0.4)
	vfx.float_text(hero.position + Vector3(0.0, 2.05, 0.0), str(MoJing.RELICS[id]["active"]), col, 0.95, true)
	match id:
		"zhuque":
			_cast_zhuque(lv)
		"baihu":
			_cast_baihu(lv)
		"qingmu":
			_cast_qingmu(lv)
		"xuanming":
			_cast_xuanming(lv)
		"zhenyue":
			_cast_zhenyue(lv)
	return true


func _relic_dmg(pct: float) -> float:
	return hero.atk_dmg * hero.qi_mult * hero.mult() * pct * 0.01


func _cast_zhuque(lv: int) -> void:
	var radius := 6.0
	var per: float = _relic_dmg(150.0 + 60.0 * float(lv - 1))
	var col: Color = MoJing.relic_color("zhuque")
	var hit_any := 0
	var stacks_total := 0
	for e in enemies.duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		var dd: float = Vector2(e.position.x - hero.position.x, e.position.z - hero.position.z).length()
		if dd > radius + e.radius:
			continue
		var stacks: int = e.burn
		var dm: float = per * float(maxi(1, stacks))
		e.burn = 0
		e.burn_t = 0.0
		damage_enemy(e, dm, {"kind": "relic", "hit_vfx": "spark", "color": col, "big": stacks >= 2, "dir": (e.position - hero.position)})
		hit_any += 1
		stacks_total += stacks
	hero._snap_face_to_aim()
	hero.play_action("U_Spell_Shoot", 0.44, 1.15)
	hero._cloth_kick(-hero.face_dir * 2.4 + Vector3(0, 1.6, 0))
	if gh != null:
		gh.fire_ring(hero.position, radius * 0.95, Color(0.9, 0.12, 0.02), Color(1.0, 0.6, 0.12), 0.72)
		gh.fire_ring(hero.position, radius * 0.62, Color(1.0, 0.3, 0.04), Color(1.0, 0.9, 0.5), 0.5, 2)
		gh.burst(hero.position + hero.face_dir * 1.5 + Vector3(0, 1.15, 0), "flame_05.png", Color(1.0, 0.88, 0.42), col, radius * 1.2, 0.52, 3.2)
		gh.emit_particles(hero.position + Vector3(0, 0.5, 0), "flame_03.png", Color(1.0, 0.72, 0.3), 28, 6.0, 0.7, 0.55, Vector3.UP, 85.0, -2.0)
	vfx.add_card("real_star_flare", hero.position + Vector3(0.0, 0.8, 0.0), Vector3.ZERO, 5.4, 0.4, Color(1.0, 0.62, 0.32), 30.0, 0.9, 0.0)
	vfx.pack_card("magic_flame_swirl", hero.position, Vector3.ZERO, 5.6, 0.5, Color(1.0, 0.6, 0.3), 40.0, 0.25, 0.0)
	vfx.ring_pulse(hero.position, radius, Color(col.r, col.g, col.b, 0.9), 0.5)
	sfx("sfx_fire_cast", 0.88, rng.randf_range(0.96, 1.06))
	sfx("sfx_boss_slam", 0.22, 0.75)
	shake(0.34)
	punch(0.3)
	vfx.float_text(hero.position + Vector3(0.0, 2.2, 0.0), "雀火燎原 · 引爆 %d 层" % stacks_total, col, 0.95)


func _cast_baihu(lv: int) -> void:
	var dmg: float = _relic_dmg(100.0 + 25.0 * float(lv - 1))
	var prev_hand: bool = hero._sword_in_hand
	if not prev_hand:
		_baihu_temp_sword_at = Time.get_ticks_msec()
	if hero.sword_mesh != null:
		hero.sword_mesh.visible = true
	if hero.sheath_mesh != null:
		hero.sheath_mesh.visible = false
	hero._snap_face_to_aim()
	schedule(1.18, func() -> void:
		if is_instance_valid(hero) and not prev_hand and not hero._sword_in_hand and hero.sword_mesh != null:
			hero._set_sword_in_hand(false)
			_baihu_temp_sword_at = 0
	)
	var acts := ["U_Sword_RegA", "U_Sword_RegB", "U_Sword_RegC"]
	var locks := [0.36, 0.38, 0.52]
	var spds := [1.2, 1.25, 1.15]
	var tilts := [-28.0, 32.0, 8.0]
	for i in 3:
		var idx := i
		schedule(0.30 * float(idx), func() -> void:
			if state != "playing" or hero == null or hero.dead:
				return
			if idx == 0:
				hero._snap_face_to_aim()
			var dd: Vector3 = hero.face_dir
			dd.y = 0.0
			dd = dd.normalized() if dd.length() > 0.1 else Vector3.FORWARD
			hero.rotation.y = atan2(dd.x, dd.z)
			hero.action_lock = 0.0
			hero.play_action(acts[idx], locks[idx], spds[idx], idx > 0)
			if gh != null:
				gh.slash(hero.position + Vector3(0, 1.08, 0) + dd * 0.3, dd, 3.6 + 0.35 * float(idx), 138.0 if idx < 2 else 155.0,
					tilts[idx], Color(1.0, 0.86, 0.48), 0.32, idx == 1, idx == 2)
				if idx == 2:
					gh.fire_ring(hero.position, 4.6, Color(0.85, 0.55, 0.1), Color(1.0, 0.88, 0.45), 0.5)
			hero._cloth_kick(-dd * 2.8 + Vector3(0, 1.2, 0) + dd.cross(Vector3.UP) * (-1.6 if idx == 1 else 1.6))
			melee_arc(hero.position, dd, 5.6, 86.0, dmg, {"kind": "relic", "hit_vfx": "slash", "big": idx == 2, "dir": dd})
			vfx.slash_card("slash_gold", hero.position, dd, 4.8 + 0.5 * float(idx), idx % 2 == 0, 0.3, Color(1.0, 0.88, 0.55), -18.0 + 18.0 * float(idx), 1.05, 0.6)
			sfx("sfx_sword_swing", 0.85, 1.05 + 0.06 * float(idx)))


func _cast_qingmu(lv: int) -> void:
	var col: Color = MoJing.relic_color("qingmu")
	var dps: float = _relic_dmg(15.0 + 8.0 * float(lv - 1)) * 0.33
	var n := 0
	for e in enemies.duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		var dd: float = Vector2(e.position.x - hero.position.x, e.position.z - hero.position.z).length()
		if dd > 6.5 + e.radius:
			continue
		e.add_poison(dps, 3.5)
		e.stun_t = maxf(e.stun_t, 2.2 if not e.is_boss else 0.8)
		_note_abnormal_n(e, 2)
		vfx.ring_pulse(e.position, 1.5, Color(col.r, col.g, col.b, 0.85), 0.4)
		n += 1
	hero._snap_face_to_aim()
	hero.play_action("U_Spell_Enter", 0.42, 1.1)
	if gh != null:
		gh.seal(hero.position, 6.3, col, 1.7, 6, 0.4)
		gh.seal(hero.position, 4.3, col.lerp(Color(0.8, 1.0, 0.7), 0.4), 1.7, 3, -0.65)
		gh.cast_ring(hero.position + Vector3(0, 1.2, 0), col, 7.2, 0.55)
		gh.burst(hero.position + Vector3(0, 1.15, 0), "twirl_03.png", Color(0.85, 1.0, 0.65), col, 4.8, 0.6, 2.6)
		gh.emit_particles(hero.position + Vector3(0, 0.3, 0), "magic_02.png", col, 22, 3.2, 1.2, 0.24, Vector3.UP, 80.0, 1.5)
	vfx.pack_card("magic_poison_cloud", hero.position, Vector3.ZERO, 6.4, 0.6, Color(0.55, 0.92, 0.6), 20.0, 0.22, 0.0)
	vfx.ring_pulse(hero.position, 6.5, Color(col.r, col.g, col.b, 0.85), 0.55)
	sfx("sfx_plant_cast", 0.85, rng.randf_range(0.96, 1.05))
	sfx("sfx_sword_ring", 0.22, 1.4)
	punch(0.18)
	vfx.float_text(hero.position + Vector3(0.0, 2.2, 0.0), "青藤缚 · 缚 %d" % n, col, 0.95)


func _cast_xuanming(lv: int) -> void:
	var col: Color = MoJing.relic_color("xuanming")
	var dmg: float = _relic_dmg(110.0 + 30.0 * float(lv - 1))
	var radius := 5.2
	hero._snap_face_to_aim()
	hero.play_action("U_Throw", 0.48, 1.35)
	if gh != null:
		gh.ice_nova(hero.position, radius, 1.8, Color(0.16, 0.44, 0.82), Color(0.5, 0.9, 1.0))
		gh.seal(hero.position, radius, Color(0.45, 0.85, 1.0), 1.4, 6, -0.5)
		gh.burst(hero.position + Vector3(0, 1.0, 0), "circle_05.png", Color(0.85, 0.96, 1.0), col, radius * 1.5, 0.5, 2.0)
		gh.emit_particles(hero.position + Vector3(0, 0.4, 0), "magic_04.png", Color(0.7, 0.92, 1.0), 26, 6.5, 0.85, 0.3, Vector3.UP, 85.0, -5.0)
	vfx.pack_card("magic_ice_lotus", hero.position, Vector3.ZERO, 6.0, 0.6, Color(0.55, 0.80, 1.0), 60.0, 0.22, 0.0)
	vfx.ring_pulse(hero.position, radius, Color(col.r, col.g, col.b, 0.9), 0.55)
	sfx("sfx_ice_cast", 0.9, rng.randf_range(0.96, 1.04))
	sfx("sfx_dash", 0.22, 1.1)
	shake(0.3)
	punch(0.22)
	var n := 0
	for e in enemies.duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		var dd: float = Vector2(e.position.x - hero.position.x, e.position.z - hero.position.z).length()
		if dd > radius + e.radius:
			continue
		e.add_vuln(6.0)
		e.add_slow(0.35, 3.0)
		_note_abnormal_n(e, 2)
		damage_enemy(e, dmg, {"kind": "relic", "hit_vfx": "spark", "color": col, "big": true, "knock": 4.0, "dir": (e.position - hero.position)})
		n += 1
	vfx.float_text(hero.position + Vector3(0.0, 2.2, 0.0), "玄冥潮 · 易伤 %d" % n, col, 0.95)


func _cast_zhenyue(lv: int) -> void:
	var col: Color = MoJing.relic_color("zhenyue")
	var dmg: float = _relic_dmg(140.0 + 35.0 * float(lv - 1))
	var tp: Vector3 = aim_point
	var off: Vector3 = tp - hero.position
	off.y = 0.0
	if off.length() > 9.0:
		off = off.normalized() * 9.0
	if off.length() < 0.5:
		off = Vector3(0.0, 0.0, 3.5)
	tp = hero.position + off
	hero._snap_face_to_aim()
	hero.play_action("U_Ninja_Start", 0.42, 1.15)
	if gh != null:
		gh.seal(tp, 3.3, col, 0.54, 3, 1.4)
	vfx.telegraph(tp, 3.3, 0.46, Color(0.85, 0.7, 0.4))
	schedule(0.46, func() -> void:
		if state != "playing":
			return
		hero.action_lock = 0.0
		hero.play_action("U_Ninja_Land", 0.55, 1.2, true)
		if gh != null:
			gh.fire_ring(tp, 3.6, Color(0.55, 0.35, 0.08), Color(1.0, 0.84, 0.45), 0.62)
			gh.ground_arc(tp, col, 3.5, 1.35)
			gh.emit_particles(tp + Vector3(0, 0.15, 0), "dirt_01.png", Color(0.95, 0.82, 0.58), 20, 7.0, 0.55, 0.45, Vector3.UP, 75.0, -18.0)
			gh.emit_particles(tp + Vector3(0, 0.2, 0), "spark_01.png", col, 16, 9.0, 0.42, 0.24, Vector3.UP, 80.0, -14.0)
		hero._cloth_kick(Vector3(0, 2.6, 0) - (tp - hero.position).normalized() * 1.8)
		vfx.pack_card("melee_ground_crack", tp, Vector3.ZERO, 4.8, 0.5, Color(1.0, 0.85, 0.55), 12.0, 0.25, 0.0)
		vfx.ring_pulse(tp, 3.3, Color(col.r, col.g, col.b, 0.9), 0.5)
		sfx("sfx_earth_cast", 0.95, rng.randf_range(0.95, 1.04))
		sfx("sfx_boss_slam", 0.3, 0.75)
		shake(0.4)
		punch(0.34)
		hitstop(0.05)
		for e in enemies.duplicate():
			if not is_instance_valid(e) or e.dead:
				continue
			var dd: float = Vector2(e.position.x - tp.x, e.position.z - tp.z).length()
			if dd <= 3.3 + e.radius:
				damage_enemy(e, dmg, {"kind": "relic", "hit_vfx": "slash", "big": true, "dir": Vector3.ZERO})
				if is_instance_valid(e) and not e.dead:
					e.stun_t = maxf(e.stun_t, 1.2 if not e.is_boss else 0.4))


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


## 本局总成长（神通 + 墨宝重数 + 奇珍），供回归测试统计「选择是否生效」
func _run_power_total() -> int:
	var n: int = _total_upgrades()
	for rid in relics:
		n += int(relic_lv.get(rid, 1)) - 1
	for cid in curio_lv:
		n += int(curio_lv[cid])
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
		["墨宝墨灵", "%s ｜ %s" % [_relics_text(), str(pet.form.get("name", "墨灵"))]],
		["所获灵石", "+%d（已归山门库房）" % run_lingshi, "gold"],
	]
	ui.show_result({
		"win": win, "sub": sub, "rating": rating, "stars": stars,
		"new_best": new_best_text, "stats": stats,
	})
	sfx("sfx_win" if win else "sfx_lose", 0.8)
	if win:
		ui.flash(Color(1.0, 0.92, 0.7), 0.32, 0.7)

# ===========================================================================
# P9_CYBER_DUNGEON_RUNTIME  赛博武侠 · 暗黑地牢 · 四职业 BD · 投射物与领域运行时
# ===========================================================================
func _p9_ensure_hub_defaults() -> void:
	var def: Dictionary = P9D.default_hub_p9()
	for k in def.keys():
		if not hub_state.has(k):
			hub_state[k] = def[k]
	# 兼容配置读取时可能写入字符串的复杂结构
	if hub_state["eq"] is String:
		var ev = str_to_var(str(hub_state["eq"]))
		hub_state["eq"] = ev if ev is Dictionary else {}
	if hub_state["bag"] is String:
		var bv = str_to_var(str(hub_state["bag"]))
		hub_state["bag"] = bv if bv is Array else []
	if hub_state["runes"] is String:
		var rv = str_to_var(str(hub_state["runes"]))
		hub_state["runes"] = rv if rv is Array else ["crit_edge", "arcane_flow"]
	if not (hub_state.get("eq") is Dictionary):
		hub_state["eq"] = def["eq"]
	for s in P9D.EQUIP_SLOTS:
		if not (hub_state["eq"] as Dictionary).has(s):
			(hub_state["eq"] as Dictionary)[s] = {}
	if not (hub_state.get("bag") is Array):
		hub_state["bag"] = []
	if not (hub_state.get("runes") is Array):
		hub_state["runes"] = ["crit_edge"]
	# P11 技能树：skills = {职业: [Q, E, R, Shift 四技能等级 0..5]}，skill_pts = 升级攒下的技能点
	if hub_state.get("skills") is String:
		var skv = str_to_var(str(hub_state["skills"]))
		hub_state["skills"] = skv if skv is Dictionary else {}
	if not (hub_state.get("skills") is Dictionary):
		hub_state["skills"] = {}
	hub_state["skill_pts"] = int(hub_state.get("skill_pts", 0))
	# 首次进入 P9：只赠 3 件防具/饰品 + 3 件行囊装备；兵刃不再赠送（需铁匠铺打造或地牢掉落）
	if int(hub_state.get("p9_init", 0)) == 0:
		hub_state["p9_init"] = 1
		var eq0: Dictionary = hub_state["eq"]
		for s in P9D.EQUIP_SLOTS:
			if s == "weapon":
				eq0[s] = {}
				continue
			eq0[s] = P9D.make_item(rng, 2, 1, s)
		hub_state["eq"] = eq0
		var bag0: Array = hub_state["bag"]
		for i in 3:
			bag0.append(P9D.make_item(rng, 3, 0, str(P9D.EQUIP_SLOTS[(i + 1) % 4])))
		hub_state["bag"] = bag0
	# P11 迁移：旧档里初始赠送/残留的兵刃全部收回，落实「开局没有武器」
	if int(hub_state.get("p11_init", 0)) == 0:
		hub_state["p11_init"] = 1
		var eq1: Dictionary = hub_state["eq"]
		eq1["weapon"] = {}
		var kept: Array = []
		for bi in hub_state.get("bag", []):
			if bi is Dictionary and str(bi.get("slot", "")) == "weapon":
				continue
			kept.append(bi)
		hub_state["bag"] = kept
	if hero_skin in P9D.CLASS_ORDER:
		hub_state["class_id"] = hero_skin
	else:
		hero_skin = str(hub_state.get("class_id", "sword"))
		if hero_skin not in P9D.CLASS_ORDER:
			hero_skin = "sword"


func _p9_persist(cf: ConfigFile, do_save: bool) -> void:
	if do_save:
		cf.set_value("p9", "attr_points", int(hub_state.get("attr_points", 0)))
		cf.set_value("p9", "attr_str", int(hub_state.get("attr_str", 0)))
		cf.set_value("p9", "attr_int", int(hub_state.get("attr_int", 0)))
		cf.set_value("p9", "attr_con", int(hub_state.get("attr_con", 0)))
		cf.set_value("p9", "attr_agi", int(hub_state.get("attr_agi", 0)))
		cf.set_value("p9", "max_floor", int(hub_state.get("max_floor", 1)))
		cf.set_value("p9", "sel_biome", int(hub_state.get("sel_biome", 0)))
		cf.set_value("p9", "p9_init", int(hub_state.get("p9_init", 0)))
		cf.set_value("p9", "p11_init", int(hub_state.get("p11_init", 0)))
		cf.set_value("p9", "skill_pts", int(hub_state.get("skill_pts", 0)))
		cf.set_value("p9", "skills_str", var_to_str(hub_state.get("skills", {})))
		cf.set_value("p9", "eq_str", var_to_str(hub_state.get("eq", {})))
		cf.set_value("p9", "bag_str", var_to_str(hub_state.get("bag", [])))
		cf.set_value("p9", "runes_str", var_to_str(hub_state.get("runes", [])))
		cf.set_value("p9", "class_id", str(hub_state.get("class_id", hero_skin)))
	else:
		for pair in [["attr_points", 0], ["attr_str", 0], ["attr_int", 0], ["attr_con", 0], ["attr_agi", 0], ["max_floor", 1], ["sel_biome", 0], ["p9_init", 0], ["p11_init", 0], ["skill_pts", 0]]:
			var key := str(pair[0])
			hub_state[key] = int(cf.get_value("p9", key, int(hub_state.get(key, int(pair[1])))))
		var def: Dictionary = P9D.default_hub_p9()
		var eqv = str_to_var(str(cf.get_value("p9", "eq_str", var_to_str(def["eq"]))))
		var bagv = str_to_var(str(cf.get_value("p9", "bag_str", "[]")))
		var runev = str_to_var(str(cf.get_value("p9", "runes_str", var_to_str(def["runes"]))))
		if eqv is Dictionary:
			hub_state["eq"] = eqv
		if bagv is Array:
			hub_state["bag"] = bagv
		if runev is Array:
			hub_state["runes"] = runev
		var sklv = str_to_var(str(cf.get_value("p9", "skills_str", "{}")))
		hub_state["skills"] = sklv if sklv is Dictionary else {}
		hub_state["class_id"] = str(cf.get_value("p9", "class_id", "sword"))


func _p9_clear_fx_nodes() -> void:
	for arr in [p9_projs, p9_orbiters, p9_domains, p9_meteors, p9_fx_nodes]:
		for it in arr:
			var n = it.get("node", null)
			if n != null and is_instance_valid(n):
				n.queue_free()
		arr.clear()


func _p9_cleanup_dungeon() -> void:
	_p9_clear_fx_nodes()
	if dungeon != null and is_instance_valid(dungeon):
		if dungeon.get_parent() != null:
			dungeon.get_parent().remove_child(dungeon)
		dungeon.queue_free()
	dungeon = null
	dungeon_active = false
	loot_feed.clear()


func _p9_unbank_run_lingshi() -> void:
	if run_lingshi > 0:
		hub_state["lingshi"] = int(hub_state.get("lingshi", 0)) + run_lingshi
		run_lingshi = 0


func start_dungeon(floor_num: int = 1, biome_id: String = "", from_next: bool = false) -> void:
	# 入地牢前若处于旧战斗/秘境，先把战内灵石结算入山门库
	if state == "playing" and not dungeon_active and run_lingshi > 0:
		_p9_unbank_run_lingshi()
	_clear_run()
	dialog_open = false
	dialog_mode = ""
	arena._clear()
	if master != null and is_instance_valid(master):
		master.visible = false
	dungeon_active = true
	dungeon_floor = maxi(1, floor_num)
	if biome_id == "":
		biome_id = str(P9D.BIOME_ORDER[(dungeon_floor - 1) % P9D.BIOME_ORDER.size()])
	dungeon_biome = biome_id
	state = "playing"
	wave_index = 0
	wave_active = false
	wave_clearing = false
	wave_spawns = []
	wave_spawn_idx = 0
	trib_active = false
	secret_active = false
	boss = null
	boss_phase2 = false
	pending_drafts = 0
	draft_cards.clear()
	if not from_next:
		run_lingshi = 0
	loot_feed.clear()
	ui.hide_menu()
	ui.hide_pause()
	ui.hide_result()
	ui.hide_draft()
	ui.hide_dialog()
	ui.hide_hub_hud()
	ui.hide_prompt()
	ui.show_hud()
	ui.set_danger(0.0)

	var dg: Node = P9DungeonScript.new()
	dg.name = "P9Dungeon"
	add_child(dg)
	dungeon = dg

	hero.visible = true
	hero.hub_mode = false
	if hero.skin != hero_skin:
		hero.apply_skin(hero_skin)
	hero.reset_run()
	hero.skin = hero_skin
	hero.class_id = P9D.class_id_of_skin(hero_skin)
	hero.apply_p9_loadout(hub_state)
	if from_next:
		hero.heal_hp(hero.hp_max * 0.45)
	else:
		hero.hp = hero.hp_max
	hero.mp = hero.mp_max
	hero.invuln_t = 2.2
	hero.input_enabled = true

	dg.build_dungeon(self, dungeon_floor, dungeon_biome)
	hero.position = Vector3(dg.start_pos.x, 0.0, dg.start_pos.z)
	cam_focus = hero.position
	var th: Dictionary = dg.theme
	var rname := str(th.get("name", "赛博妖渊"))
	ui.banner(rname + " · 第 %d 层" % dungeon_floor, str(th.get("sub", "")) + " · 左键点地移动 / 点怪追击 · Q E R Shift 放技", 2.6)
	sfx("sfx_portal", 0.8, 1.0)
	_push_hud()
	_save()


func _p9_class_skills_hud() -> Array:
	var out: Array = []
	if hero == null:
		return out
	var cid := str(hero.class_id)
	if cid == "legacy" or not P9D.CLASSES.has(cid):
		return out
	var bd: Dictionary = P9D.CLASSES[cid]
	var sks: Array = bd["skills"]
	var lvs: Array = hero.skill_lv
	for i in mini(4, sks.size()):
		var sk: Dictionary = sks[i]
		var lv := int(lvs[i]) if i < lvs.size() else 0
		var cd_t := float(hero.class_cd[i])
		var cd_max := float(sk["cd"]) * P9D.skill_cd_mult(maxi(1, lv)) * (1.0 - float(hero.cdr))
		out.append({
			"key": ["Q", "E", "R", "Shift"][i],
			"glyph": str(sk["glyph"]),
			"name": str(sk["name"]),
			"color": Color(str(sk["color"])),
			"ratio": clampf(cd_t / maxf(0.01, cd_max), 0.0, 1.0),
			"text": ("%.1f" % cd_t) if cd_t > 0.05 else "",
			"mp": int(sk["mp"]),
			"mp_ok": hero.mp >= float(sk["mp"]),
			"icon": "res://assets/ui/skills/%s_%d.png" % [cid, i],
			"lv": lv,
			"locked": lv <= 0,
		})
	return out


func _push_p9_hud_extra(d: Dictionary) -> void:
	if ui == null or hero == null:
		return
	var pd: Dictionary = {
		"map_on": dungeon_active,
		"combat_hud": (state == "playing" or state == "p9_modal"),
		"map_title": "",
		"basic_glyph": str(P9D.CLASSES.get(hero.class_id, {}).get("glyph", "剑")) if hero.class_id != "legacy" else "拳",
		"basic_name": str(P9D.CLASSES.get(hero.class_id, {}).get("basic_name", "剑招")) if hero.class_id != "legacy" else "拳脚",
		"class_label": "",
		"mp": hero.mp,
		"mp_max": hero.mp_max,
		"skills": [],
		"loot_lines": [],
		"show_mp": bool(hero.has_magic_skill),
		"basic_icon": "res://assets/ui/skills/basic_%s.png" % str(hero.class_id),
		"dash_icon": "res://assets/ui/skills/dash.png",
	}
	if hero.class_id != "legacy" and P9D.CLASSES.has(hero.class_id):
		pd["class_label"] = "%s · 攻 %d · 术 %d%% · 暴 %d%% · 甲 %d%%" % [
			str(P9D.CLASSES[hero.class_id]["name"]), int(round(hero.atk_dmg)), int(round(hero.spell_mult * 100.0)),
			int(round(hero.crit_rate * 100.0)), int(round(hero.armor_dr * 100.0))]
	else:
		pd["class_label"] = "剑修 · 攻 %d · 暴 %d%%" % [int(round(hero.atk_dmg)), int(round(hero.crit_rate * 100.0))]
	pd["skills"] = _p9_class_skills_hud()
	if dungeon_active and dungeon != null and is_instance_valid(dungeon):
		pd["map_title"] = "%s · %d层" % [str(dungeon.theme.get("name", "地牢")), dungeon_floor]
		if ui.p9_minimap != null:
			ui.p9_minimap.dungeon = dungeon
			ui.p9_minimap.player_pos = hero.position
			ui.p9_minimap.player_yaw = hero.rotation.y
			ui.p9_minimap.enemies = enemies
		d["wave_title"] = "%s · 第 %d 层" % [str(dungeon.theme.get("name", "赛博地牢")), dungeon_floor]
		d["wave_sub"] = "已探房间 %d/%d · 场上妖物 %d · 灵石 +%d" % [dungeon.explored_count(), dungeon.rooms.size(), _p9_alive_enemies(), run_lingshi]
	var ll: Array = []
	for it in loot_feed:
		ll.append(str(it["bb"]))
	pd["loot_lines"] = ll
	d["p9"] = pd


func _p9_alive_enemies() -> int:
	var n := 0
	for e in enemies:
		if is_instance_valid(e) and not e.dead:
			n += 1
	return n


# ---------------------------------------------------------------------------
# 赛博武侠霓虹 3D 特效生成（全部 3D 几何网格，非纸片贴图）
# ---------------------------------------------------------------------------
func _p9_unshaded_mat(col: Color, alpha: float = 1.0, additive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	if alpha < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static var _p9_fly_sword_mesh: ArrayMesh = null

func _p9_flying_sword_mesh() -> ArrayMesh:
	if _p9_fly_sword_mesh != null:
		return _p9_fly_sword_mesh
	# 钻石四棱截面带血槽的 3D 飞剑：沿局部 -Z 伸展（Basis.looking_at 的 -Z 即飞行正方向）
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := 0.052
	var th := 0.016
	var z0 := 0.02
	var z1 := -0.98
	# 剑身中段 z0 -> z_mid -> 尖 z1（钻石截面4面：上左、上右、下右、下左）
	var z_mid := -0.78
	var rings := [
		[Vector3(-hw, 0, z0), Vector3(0, th, z0), Vector3(hw, 0, z0), Vector3(0, -th, z0)],
		[Vector3(-hw * 0.88, 0, z_mid), Vector3(0, th * 0.85, z_mid), Vector3(hw * 0.88, 0, z_mid), Vector3(0, -th * 0.85, z_mid)],
		[Vector3(0, 0, z1), Vector3(0, 0, z1), Vector3(0, 0, z1), Vector3(0, 0, z1)],
	]
	var faces_idx := [[0, 1, 4], [0, 4, 3], [1, 5, 4], [1, 2, 5], [2, 6, 5], [2, 3, 6], [3, 7, 6], [3, 0, 7],
		[4, 8, 7], [4, 11, 8], [5, 9, 11], [5, 10, 9], [6, 10, 11], [6, 9, 10], [7, 11, 8], [7, 8, 11]]
	# 直接显式构造 12 个三角形顶点索引（8 个截面角点 + 1 尖点）
	var v: Array = [
		Vector3(-hw, 0, z0), Vector3(0, th, z0), Vector3(hw, 0, z0), Vector3(0, -th, z0),
		Vector3(-hw * 0.85, 0, z_mid), Vector3(0, th * 0.8, z_mid), Vector3(hw * 0.85, 0, z_mid), Vector3(0, -th * 0.8, z_mid),
		Vector3(0, 0, z1), Vector3(0, 0, z1), Vector3(0, 0, z1), Vector3(0, 0, z1),
	]
	var tris := [
		[0, 1, 4], [1, 5, 4], [1, 2, 5], [2, 6, 5], [2, 3, 6], [3, 7, 6], [3, 0, 7], [3, 4, 7],
		[4, 5, 8], [5, 6, 8], [6, 7, 8], [7, 4, 8],
	]
	for t in tris:
		var p0: Vector3 = v[t[0]]
		var p1: Vector3 = v[t[1]]
		var p2: Vector3 = v[t[2]]
		var nrm := (p2 - p0).cross(p1 - p0).normalized()
		if nrm.y < -0.99 and (p0.y + p1.y + p2.y) > 0.0:
			nrm = -nrm
		st.set_normal(nrm)
		st.add_vertex(p0)
		st.set_normal(nrm)
		st.add_vertex(p2)
		st.set_normal(nrm)
		st.add_vertex(p1)
	_p9_fly_sword_mesh = st.commit()
	return _p9_fly_sword_mesh


func _p9_make_sword_node(col: Color, s: float = 1.0) -> Node3D:
	var root := Node3D.new()
	var blade := MeshInstance3D.new()
	blade.mesh = _p9_flying_sword_mesh()
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.86, 0.90, 0.96)
	bm.metallic = 0.88
	bm.roughness = 0.22
	blade.material_override = bm
	blade.scale = Vector3.ONE * s
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(blade)
	# 护手金铜横档
	var guard := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.24 * s, 0.035 * s, 0.045 * s)
	guard.mesh = gm
	guard.material_override = _p9_solid_pbr_mat(Color("d4af62"), 0.85, 0.3)
	guard.position = Vector3(0, 0, 0.025 * s)
	guard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(guard)
	# 剑柄（沿 Z 轴）
	var hilt := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.018 * s
	hm.bottom_radius = 0.018 * s
	hm.height = 0.22 * s
	hm.radial_segments = 8
	hilt.mesh = hm
	hilt.rotation_degrees.x = 90.0
	hilt.material_override = _p9_solid_pbr_mat(Color("23202b"), 0.4, 0.4)
	hilt.position = Vector3(0, 0, 0.15 * s)
	hilt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hilt)
	# 贴剑脊细灵纹光线（细窄圆柱而非光管团）
	var core := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.008 * s
	cm.bottom_radius = 0.011 * s
	cm.height = 0.85 * s
	cm.radial_segments = 6
	core.mesh = cm
	core.rotation_degrees.x = 90.0
	core.material_override = _p9_unshaded_mat(col, 0.95, true)
	core.position = Vector3(0, 0.004, -0.44 * s)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(core)
	return root


func _p9_solid_pbr_mat(col: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	return m


func _p9_ground_tex_decal(tex_name: String, pos: Vector3, size: float, life: float, tint: Color) -> void:
	var path := "res://assets/vfx/pack/" + tex_name + ".png"
	if not ResourceLoader.exists(path):
		return
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(size, size)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = load(path)
	m.albedo_color = tint
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position = Vector3(pos.x, 0.055, pos.z)
	mi.rotation.y = randf() * TAU
	var tw := mi.create_tween()
	tw.tween_interval(life * 0.35)
	tw.tween_property(m, "albedo_color:a", 0.0, life * 0.65).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_callback(mi.queue_free)


func _p9_slash_tex_for(col: Color) -> String:
	# 按元素色调分配对应的高像素月牙刀光贴图
	if col.r > 0.75 and col.g > 0.62 and col.b < 0.55:
		return "slash_gold_wide"
	if col.r > 0.75 and col.g > 0.36 and col.b < 0.45:
		return "slash_ember"
	if col.r > 0.72 and col.g < 0.5:
		return "slash_crimson"
	if col.g > col.r * 1.15 and col.g > col.b * 0.95:
		return "slash_jade"
	if col.b > 0.78 and col.r > 0.42:
		return "slash_violet_bolt"
	if col.b > 0.72:
		return "slash_frost"
	return "slash_wind"


func _p9_flat_tex_quad(tex_res_path: String, sz: Vector2, col: Color, alpha: float = 0.9) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = sz
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_texture = load(tex_res_path)
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func p9_spawn_proj(pos: Vector3, dir: Vector3, opts: Dictionary) -> void:
	var fdir := Vector3(dir.x, 0.0, dir.z)
	if fdir.length_squared() < 0.001:
		fdir = Vector3.FORWARD
	fdir = fdir.normalized()
	var col: Color = opts.get("color", Color("4de8ff"))
	var kind := str(opts.get("kind", "sword"))
	var sz := float(opts.get("size", 1.0))
	var node: Node3D
	if kind == "sword":
		node = _p9_make_sword_node(col, 0.85 * sz)
	else:
		node = Node3D.new()
		if kind == "crescent":
			# 水平贴地月牙剑气：QuadMesh 绕 X 转 -90° 后，贴图上方 +Y 映射到局部 -Z 即飞行方向
			var cres := _p9_flat_tex_quad("res://assets/vfx/pack/" + _p9_slash_tex_for(col) + ".png", Vector2(1.5 * sz, 1.5 * sz), Color(1, 1, 1), 0.95)
			cres.rotation_degrees = Vector3(-90, 0, 0)
			node.add_child(cres)
		else:
			var orb_q := _p9_flat_tex_quad("res://assets/vfx/pack/magic_spirit_orb.png", Vector2(1.15 * sz, 1.15 * sz), Color(1.25, 1.25, 1.25), 1.0)
			orb_q.material_override.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			node.add_child(orb_q)
			var core_q := _p9_flat_tex_quad("res://assets/vfx/real/real_glow_white.png", Vector2(0.55 * sz, 0.55 * sz), col.lerp(Color.WHITE, 0.4), 0.95)
			core_q.material_override.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			node.add_child(core_q)
	var root3 := node as Node3D
	add_child(root3)
	root3.position = pos
	root3.basis = Basis.looking_at(fdir, Vector3.UP)
	p9_projs.append({
		"node": root3, "dir": fdir, "speed": float(opts.get("speed", 20.0)),
		"life": float(opts.get("life", 1.2)), "dmg": float(opts.get("dmg", 20.0)),
		"pierce": int(opts.get("pierce", 0)), "radius": float(opts.get("radius", 0.55)) + 0.35 * sz,
		"homing": float(opts.get("homing", 0.0)), "col": col, "kind": kind,
		"hits": {}, "burn": float(opts.get("burn", 0.0)), "pull_to": opts.get("pull_to", Vector3.ZERO),
		"leech": float(opts.get("leech", 0.0)), "has_pull": opts.has("pull_to"),
	})


func _p9_make_arc_mesh(radius: float, inner_ratio: float, arc_deg: float, mat: Material) -> MeshInstance3D:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mat)
	var steps := 24
	var half := deg_to_rad(arc_deg) * 0.5
	for i in steps:
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var a0 := lerpf(-half, half, t0)
		var a1 := lerpf(-half, half, t1)
		var w0 := inner_ratio + (1.0 - inner_ratio) * sin(t0 * PI) * 0.85
		var w1 := inner_ratio + (1.0 - inner_ratio) * sin(t1 * PI) * 0.85
		var o0 := Vector3(sin(a0) * radius, 0.0, -cos(a0) * radius)
		var i0 := Vector3(sin(a0) * radius * w0, 0.0, -cos(a0) * radius * w0)
		var o1 := Vector3(sin(a1) * radius, 0.0, -cos(a1) * radius)
		var i1 := Vector3(sin(a1) * radius * w1, 0.0, -cos(a1) * radius * w1)
		im.surface_add_vertex(o0)
		im.surface_add_vertex(i0)
		im.surface_add_vertex(o1)
		im.surface_add_vertex(o1)
		im.surface_add_vertex(i0)
		im.surface_add_vertex(i1)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _p9_sakuga_slash_for(col: Color) -> String:
	if col.r >= 0.78 and col.g <= 0.62:
		return "fire_slash_01"
	if col.g >= col.b and col.g >= col.r:
		return "poison_slash_01"
	if col.r >= 0.6 and col.b >= 0.85 and col.g <= 0.62:
		return "dark_slash_01"
	if col.b >= 0.8 and col.r <= 0.55:
		return "ice_slash_01"
	if col.r >= 0.85 and col.g >= 0.72:
		return "light_slash_01"
	return "wind_slash_01"


func _sakuga_elem_for(hv: String, kind: String, col: Color) -> String:
	if kind == "thunder" or kind == "p9_line":
		return "thunder"
	if kind == "frost":
		return "ice"
	if kind == "fire" or kind == "slam" or kind == "slam2" or kind == "ult_warrior" or kind == "meteor":
		return "fire"
	if kind == "soul" or kind == "domain_river" or kind == "domain_gravity":
		return "dark"
	if kind == "domain_sword":
		return "sword"
	if hv == "fist" or kind.begins_with("fist") or kind == "spin" and col.r < 0.6:
		return "fist"
	if hv == "slash" or hv == "sword" or hv == "qi":
		if col.r >= 0.78 and col.g <= 0.62:
			return "fire"
		if col.g >= col.b and col.g >= col.r:
			return "poison"
		if col.r >= 0.6 and col.b >= 0.85 and col.g <= 0.62:
			return "dark"
		if col.b >= 0.8 and col.r <= 0.55:
			return "sword"
		if col.r >= 0.85 and col.g >= 0.72:
			return "light"
		return "ice"
	if hv == "spark":
		return "thunder" if col.b > 0.8 and col.g > 0.6 else "light"
	return "dark"


func p9_spawn_arc_slash(pos: Vector3, dir: Vector3, col: Color, radius: float = 3.4, scale_mult: float = 1.0, style = 1) -> void:
	var fdir := Vector3(dir.x, 0.0, dir.z)
	if fdir.length_squared() < 0.001:
		fdir = Vector3.FORWARD
	fdir = fdir.normalized()
	var st := int(style)
	var kind := _p9_slash_tex_for(col)
	var smul := minf(scale_mult, 1.32)
	var sz := radius * (1.42 if st == 1 else (1.62 if st == 2 else 1.82)) * smul
	var dur := 0.26 if st == 1 else 0.32
	vfx.pack_card(kind, pos, fdir, sz, dur, Color(0.92, 0.92, 0.92, 0.92), -10.0 if st == 1 else 14.0, 1.05, radius * 0.22)
	# 叠一层白亮刃芯窄弧（细月牙 gold_thin/wind 提亮边缘）
	vfx.pack_card("slash_wind" if kind in ["slash_frost", "slash_wind"] else "slash_gold_thin", pos, fdir, sz * 0.86, dur * 0.74, Color(col.r * 0.4 + 0.34, col.g * 0.4 + 0.34, col.b * 0.4 + 0.34, 0.78), 6.0, 1.08, radius * 0.26)
	if st == 3 or (st == 2 and scale_mult >= 1.3):
		# 重击交叉斩
		vfx.pack_card("slash_gold_cross", pos, fdir, sz * 0.82, dur * 1.05, Color(col.r * 0.45 + 0.30, col.g * 0.45 + 0.30, col.b * 0.45 + 0.30, 0.9), 0.0, 1.05, radius * 0.24)
	if gh != null:
		gh.slash(pos + Vector3(0, 1.08, 0), fdir, radius * 0.80 * minf(smul, 1.15), 115.0 if st == 1 else 148.0, -16.0 if st == 1 else 20.0, col, 0.28, st == 2, st == 3)
		gh.emit_particles(pos + Vector3(0, 1.05, 0) + fdir * (radius * 0.55), "spark_02.png", col.lerp(Color(1, 0.92, 0.7), 0.35), 6, 6.5, 0.22, 0.16, fdir, 70.0, -8.0)
	# P11：手绘刀光序列帧（按技能配色选 冰蓝/炎火/幽毒/暗紫/金光/风刃），重击换更宽体量
	var saku_sl := _p9_sakuga_slash_for(col)
	var sl_sz := radius * (0.94 if st == 1 else 1.14) * minf(smul, 1.25)
	vfx.sakuga(saku_sl, Vector3(pos.x, 1.10, pos.z) + fdir * (radius * 0.22), sl_sz, {"fps": 44.0 if st == 1 else 38.0, "flip": st == 2})
	if st == 3:
		vfx.sakuga(saku_sl, Vector3(pos.x, 1.22, pos.z) + fdir * (radius * 0.18), sl_sz * 0.88, {"fps": 36.0, "flip": true, "add": true})


func p9_spawn_orbit_swords(_center: Vector3, count: int, col: Color, dur: float, radius: float) -> void:
	var holder := Node3D.new()
	hero.add_child(holder)
	holder.position = Vector3(0.0, 1.15, 0.0)
	var rr := clampf(radius * 0.42, 1.8, 3.0)
	var blades: Array = []
	for i in count:
		var sw := _p9_make_sword_node(col, 0.72)
		holder.add_child(sw)
		var ang := TAU * float(i) / float(maxi(1, count))
		sw.position = Vector3(sin(ang) * rr, 0.0, cos(ang) * rr)
		sw.rotation.y = ang + PI * 0.5
		blades.append(sw)
	sfx("sfx_sword_draw", 0.7, 1.2)
	p9_orbiters.append({"node": holder, "t": dur, "dur": dur, "tick": 0.0, "col": col, "count": count, "rr": rr})


func p9_line_damage(a: Vector3, b: Vector3, half_w: float, amount: float, col: Color) -> void:
	var ab := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var len2 := ab.length_squared()
	var n := 0
	for e in enemies.duplicate():
		if not is_instance_valid(e) or e.dead:
			continue
		var ap := Vector3(e.position.x - a.x, 0.0, e.position.z - a.z)
		var t := clampf(ap.dot(ab) / maxf(len2, 0.001), 0.0, 1.0)
		var cp := Vector3(a.x, 0.0, a.z) + ab * t
		if Vector2(e.position.x - cp.x, e.position.z - cp.z).length() <= half_w + float(e.radius):
			damage_enemy(e, amount, {"color": col, "knock": 6.0, "kind": "p9_line"})
			n += 1
	# 3D 能量斩线：ARCFLUX 程序化能量束 + 1024² 直刺光束贴图 + 沿线火花
	var seg := b - a
	var seg_l := seg.length()
	if seg_l > 0.2 and hero != null:
		var dline := Vector3(seg.x, 0, seg.z).normalized()
		var mid := Vector3((a.x + b.x) * 0.5, 1.15, (a.z + b.z) * 0.5)
		var t_tex := "slash_thrust_cyan" if col.b > col.r else "slash_thrust_crimson"
		vfx.pack_card(t_tex, Vector3(mid.x, 0, mid.z), dline, maxf(seg_l * 1.15, 3.5), 0.28, Color(1.3, 1.3, 1.3, 1), 0.0, 0.0, 0.0)
		if gh != null:
			gh.bolt(a + Vector3(0, 1.2, 0), b + Vector3(0, 1.2, 0), col, maxf(0.16, half_w * 0.22), 0.34, true)
			gh.emit_particles(mid, "spark_04.png", col, 10, 7.0, 0.3, 0.2, dline, 80.0, -6.0)
		vfx.flash_light(mid, col, 1.8, 8.0, 0.16)


func p9_add_domain(pos: Vector3, radius: float, dur: float, col: Color, kind: String, dmg_tick: float, interval: float, follow_hero: bool = false) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(pos.x, 0.05, pos.z)
	var tex_name := "magic_bagua_gold"
	match kind:
		"sword":
			tex_name = "magic_sword_array"
		"gravity":
			tex_name = "magic_hexagram"
		"river":
			tex_name = "magic_bagua_cyan"
		_:
			tex_name = "magic_taiji_ink" if col.r > col.b else "magic_bagua_cyan"
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.15, radius * 2.15)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = load("res://assets/vfx/pack/" + tex_name + ".png")
	m.albedo_color = Color(col.r * 0.65 + 0.45, col.g * 0.65 + 0.45, col.b * 0.65 + 0.45, 0.82)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	if gh != null:
		gh.cast_ring(pos, col, radius * 1.15, 0.45)
	p9_domains.append({"node": root, "t": dur, "dur": dur, "tick": 0.05, "interval": interval, "radius": radius, "col": col, "kind": kind, "dmg": dmg_tick, "follow": follow_hero})


func p9_start_meteors(center: Vector3, count: int, col: Color, dmg: float) -> void:
	for i in count:
		var off := Vector3.ZERO
		if i > 0:
			var ang := randf() * TAU
			var rr := randf_range(1.4, 5.2)
			off = Vector3(cos(ang) * rr, 0.0, sin(ang) * rr)
		var tp := Vector3(center.x + off.x, 0.0, center.z + off.z)
		if dungeon_active and dungeon != null and is_instance_valid(dungeon):
			tp = dungeon.nearest_walkable(tp, 0.6)
		vfx.telegraph(tp, 3.3, 0.62 + 0.13 * float(i), col)
		p9_meteors.append({"phase": 0, "t": 0.55 + 0.13 * float(i), "target": tp, "col": col, "dmg": dmg, "node": null})


func damage_dungeon_breakables(center: Vector3, radius: float, amount: float) -> void:
	if dungeon != null and is_instance_valid(dungeon):
		dungeon.damage_breakables(center, radius, amount)


func _nearest_enemy_except(pos: Vector3, max_r: float, except: Dictionary) -> Node:
	var best: Node = null
	var bd := max_r
	for e in enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		if except.has(e.get_instance_id()):
			continue
		var d := Vector2(e.position.x - pos.x, e.position.z - pos.z).length()
		if d < bd:
			bd = d
			best = e
	return best


func _tick_p9_runtime(dt: float) -> void:
	if dt <= 0.0:
		return
	# ---- 玩家投射物 ----
	for i in range(p9_projs.size() - 1, -1, -1):
		var p: Dictionary = p9_projs[i]
		var n: Node3D = p["node"]
		if n == null or not is_instance_valid(n):
			p9_projs.remove_at(i)
			continue
		p["life"] = float(p["life"]) - dt
		var dir: Vector3 = p["dir"]
		var hom := float(p["homing"])
		if hom > 0.01:
			var tgt := _nearest_enemy_except(n.position, 15.0, p["hits"])
			if tgt != null:
				var want := Vector3(tgt.position.x - n.position.x, 0.0, tgt.position.z - n.position.z).normalized()
				dir = dir.lerp(want, clampf(hom * dt, 0.0, 1.0)).normalized()
				p["dir"] = dir
		var step: float = float(p["speed"]) * dt
		var next_p := n.position + dir * step
		n.position = next_p
		n.basis = Basis.looking_at(dir, Vector3.UP)
		# 地牢撞墙销毁
		if dungeon_active and dungeon != null and is_instance_valid(dungeon) and not dungeon.is_walkable(next_p, 0.15):
			vfx.spark(next_p, p["col"], 5, 4.0, 0.2, 0.18, vfx.spr("sparkle"), true, -1.0)
			n.queue_free()
			p9_projs.remove_at(i)
			continue
		var rad := float(p["radius"])
		var hits: Dictionary = p["hits"]
		for e in enemies.duplicate():
			if not is_instance_valid(e) or e.dead or hits.has(e.get_instance_id()):
				continue
			if Vector2(e.position.x - next_p.x, e.position.z - next_p.z).length() <= rad + float(e.radius) and absf(e.position.y - next_p.y) < 3.5:
				hits[e.get_instance_id()] = true
				damage_enemy(e, float(p["dmg"]), {"color": p["col"], "knock": 4.5, "kind": "p9_proj"})
				if float(p["burn"]) > 0.0 and e.has_method("add_burn"):
					e.add_burn(2, float(p["burn"]))
				if float(p["leech"]) > 0.0:
					hero.heal_hp(float(p["dmg"]) * float(p["leech"]))
				if bool(p["has_pull"]):
					var pt: Vector3 = p["pull_to"]
					var pull := Vector3(pt.x - e.position.x, 0.0, pt.z - e.position.z) * 0.32
					e.position += pull.limit_length(1.6)
				vfx.impact(next_p, dir, p["col"], false)
				if int(p["pierce"]) <= 0:
					break
				p["pierce"] = int(p["pierce"]) - 1
		if float(p["life"]) <= 0.0 or (int(p["pierce"]) <= 0 and hits.size() > 0 and str(p["kind"]) != "crescent"):
			if is_instance_valid(n):
				n.queue_free()
			p9_projs.remove_at(i)

	# ---- 环绕浮游剑 ----
	for i in range(p9_orbiters.size() - 1, -1, -1):
		var o: Dictionary = p9_orbiters[i]
		var node: Node3D = o["node"]
		if node == null or not is_instance_valid(node):
			p9_orbiters.remove_at(i)
			continue
		o["t"] = float(o["t"]) - dt
		node.rotation.y += dt * 7.5
		o["tick"] = float(o["tick"]) - dt
		if float(o["tick"]) <= 0.0:
			o["tick"] = 0.26
			area_damage(node.global_position - Vector3(0, 1.15, 0), float(o["rr"]) + 0.9, hero.atk_dmg * 0.38 * hero.spell_mult, {"color": o["col"], "knock": 2.5, "kind": "orbit"})
		if float(o["t"]) <= 0.0:
			node.queue_free()
			# 结束时向四周散射追踪飞剑
			var cnt := int(o["count"])
			for b in mini(cnt, 16):
				var ang := TAU * float(b) / float(maxi(1, cnt))
				var d2 := Vector3(sin(ang), 0.0, cos(ang))
				var ne: Node = _nearest_enemy_except(hero.position, 18.0, {})
				if ne != null:
					var tv: Vector3 = ne.position - hero.position
					tv.y = 0.0
					d2 = tv.normalized().rotated(Vector3.UP, deg_to_rad(float(b % 5 - 2) * 11.0))
				p9_spawn_proj(hero.position + Vector3(0, 1.2, 0) + d2 * 0.8, d2, {"speed": 24.0, "life": 1.1, "dmg": hero.atk_dmg * 0.72 * hero.spell_mult, "pierce": 1, "homing": 4.0, "kind": "sword", "color": o["col"], "size": 0.85})
			p9_orbiters.remove_at(i)

	# ---- 持续地面领域 ----
	for i in range(p9_domains.size() - 1, -1, -1):
		var dm: Dictionary = p9_domains[i]
		var node: Node3D = dm["node"]
		if node == null or not is_instance_valid(node):
			p9_domains.remove_at(i)
			continue
		dm["t"] = float(dm["t"]) - dt
		if bool(dm["follow"]) and hero != null:
			node.position = Vector3(hero.position.x, 0.04, hero.position.z)
		node.rotation.y += dt * 0.9
		dm["tick"] = float(dm["tick"]) - dt
		if float(dm["tick"]) <= 0.0:
			dm["tick"] = float(dm["interval"])
			var cpos := node.position
			var rr := float(dm["radius"])
			var kind := str(dm["kind"])
			var col: Color = dm["col"]
			if kind == "gravity":
				for e in enemies.duplicate():
					if not is_instance_valid(e) or e.dead:
						continue
					var to_c := Vector3(cpos.x - e.position.x, 0.0, cpos.z - e.position.z)
					if to_c.length() <= rr * 1.25 and to_c.length() > 0.4:
						e.position += to_c.normalized() * minf(1.35, to_c.length() * 0.24)
			if kind == "river":
				if hero != null and not hero.dead:
					hero.heal_hp(hero.hp_max * 0.032)
			area_damage(cpos, rr, float(dm["dmg"]), {"color": col, "knock": 0.8, "kind": "domain_" + kind})
			if kind == "river":
				for e in enemies.duplicate():
					if is_instance_valid(e) and not e.dead and not e.is_boss and e.hp <= e.hp_max * 0.2 and Vector2(e.position.x - cpos.x, e.position.z - cpos.z).length() <= rr:
						damage_enemy(e, e.hp + 20.0, {"color": col, "kind": "execute"})
			if kind == "sword":
				var a2 := randf() * TAU
				var r2 := randf_range(0.5, rr * 0.85)
				var sp := Vector3(cpos.x + cos(a2) * r2, 0.0, cpos.z + sin(a2) * r2)
				if gh != null:
					gh.bolt(sp + Vector3(0, 7.0, 0), sp + Vector3(0, 0.05, 0), col, 0.11, 0.26, false)
				vfx.spark(sp + Vector3(0, 0.3, 0), col, 6, 4.5, 0.25, 0.18, vfx.spr("sparkle"), true, -4.0)
		if float(dm["t"]) <= 0.0:
			node.queue_free()
			p9_domains.remove_at(i)

	# ---- 陨石雨 ----
	for i in range(p9_meteors.size() - 1, -1, -1):
		var m: Dictionary = p9_meteors[i]
		if int(m["phase"]) == 0:
			m["t"] = float(m["t"]) - dt
			if float(m["t"]) <= 0.0:
				var target: Vector3 = m["target"]
				var mn := MeshInstance3D.new()
				var sm := SphereMesh.new()
				sm.radius = 0.62
				sm.height = 1.24
				sm.radial_segments = 16
				sm.rings = 10
				mn.mesh = sm
				var mm := _p9_unshaded_mat(Color("ff9d4a"), 1.0, true)
				mn.material_override = mm
				add_child(mn)
				mn.position = target + Vector3(-2.5, 15.0, -2.5)
				m["node"] = mn
				m["mat"] = mm
				m["start_pos"] = mn.position
				m["phase"] = 1
				m["t"] = 0.0
		else:
			m["t"] = float(m["t"]) + dt
			var u := clampf(float(m["t"]) / 0.18, 0.0, 1.0)
			var mn2: Node3D = m["node"]
			if mn2 != null and is_instance_valid(mn2):
				mn2.position = (m["start_pos"] as Vector3).lerp((m["target"] as Vector3) + Vector3(0, 0.5, 0), u)
			if u >= 1.0:
				if mn2 != null and is_instance_valid(mn2):
					mn2.queue_free()
				var tp: Vector3 = m["target"]
				area_damage(tp, 3.5, float(m["dmg"]), {"color": m["col"], "knock": 6.0, "kind": "meteor"})
				vfx.boss_slam(tp, 3.2)
				vfx.sakuga("fire_impact_03", tp + Vector3(0, 0.75, 0), 4.8, {"fps": 38.0})
				vfx.ring_pulse(tp, 4.2, m["col"], 0.45)
				vfx.flash_light(tp + Vector3(0, 1.5, 0), m["col"], 4.0, 9.0, 0.25)
				sfx("sfx_fire_cast", 0.55, randf_range(0.85, 1.1))
				p9_meteors.remove_at(i)

	# ---- 短生命周期特效几何 ----
	for i in range(p9_fx_nodes.size() - 1, -1, -1):
		var fx: Dictionary = p9_fx_nodes[i]
		fx["t"] = float(fx["t"]) + dt
		var fnode: Node3D = fx["node"]
		if fnode == null or not is_instance_valid(fnode):
			p9_fx_nodes.remove_at(i)
			continue
		var u := clampf(float(fx["t"]) / maxf(0.01, float(fx["dur"])), 0.0, 1.0)
		var mats: Array = fx["mats"]
		for mm in mats:
			if mm is StandardMaterial3D:
				var c: Color = (mm as StandardMaterial3D).albedo_color
				(mm as StandardMaterial3D).albedo_color = Color(c.r, c.g, c.b, 0.88 * (1.0 - u))
		if str(fx["kind"]) == "slash":
			fnode.scale = Vector3.ONE * (1.0 + u * 0.16)
		elif str(fx["kind"]) == "drop":
			fnode.scale.x = 1.0 - u * 0.6
			fnode.scale.z = 1.0 - u * 0.6
		if u >= 1.0:
			fnode.queue_free()
			p9_fx_nodes.remove_at(i)


# ---------------------------------------------------------------------------
# 装备掉落 / 拾取 / 词缀提示（战斗中绝不弹选卡，只走非阻塞浮字与拾取信息列表）
# ---------------------------------------------------------------------------
func p9_collect_item(item: Dictionary) -> void:
	if item == null or item.is_empty():
		return
	_p9_ensure_hub_defaults()
	var bag: Array = hub_state["bag"]
	var eq: Dictionary = hub_state["eq"]
	var slot := str(item.get("slot", "ring"))
	var rarity := int(item.get("rarity", 0))
	var rcol := str(P9D.ITEM_RARITY[rarity]["color"])
	var ilines := P9D.item_lines(item)
	var title := str(ilines[0]) if ilines.size() > 0 else str(item.get("name", "装备"))
	# 自动装备更优词条装备（当前槽位为空或战力高 12% 以上），其余进背包
	var cur: Dictionary = eq.get(slot, {})
	var auto_eq := false
	var native_w: bool = true
	if slot == "weapon" and hero != null:
		native_w = P9D.weapon_is_native(str(hero.class_id), item)
	if native_w and (cur.is_empty() or P9D.item_power(item) > P9D.item_power(cur) * 1.12):
		eq[slot] = item
		if not cur.is_empty():
			bag.append(cur)
		auto_eq = true
	else:
		if bag.size() >= 40:
			# 背包满时自动出售最低战力旧件换灵石
			var worst_i := 0
			var worst_p := 1e9
			for bi in bag.size():
				var bp := P9D.item_power(bag[bi])
				if bp < worst_p:
					worst_p = bp
					worst_i = bi
			var sold: Dictionary = bag[worst_i]
			hub_state["lingshi"] = int(hub_state.get("lingshi", 0)) + P9D.sell_price(sold)
			bag.remove_at(worst_i)
		bag.append(item)
	hub_state["bag"] = bag
	hub_state["eq"] = eq
	if auto_eq and hero != null and hero.class_id != "legacy":
		hero.apply_p9_loadout(hub_state)
	var tag := "已自动装备" if auto_eq else "入背包（山门天机碑穿戴）"
	var bb := "[color=#%s]◆ %s[/color] [color=#b9c6dc]%s[/color]" % [rcol, title, tag]
	loot_feed.push_front({"bb": bb})
	if loot_feed.size() > 7:
		loot_feed.resize(7)
	sfx("sfx_equip" if auto_eq else "sfx_pickup", 0.65, 1.08 if rarity >= 2 else 0.95)
	if rarity >= P9D.RARITY_BOSS_ONLY:
		ui.banner("紫品神兵 · " + str(item["name"]), "最高阶兵刃入手 · " + tag, 1.9)
	elif rarity >= 2:
		ui.banner("珍稀装备入手 · " + str(item["name"]), tag, 1.4)


func p9_announce_boss(bk: String) -> void:
	for e in enemies:
		if is_instance_valid(e) and not e.dead and str(e.kind) == bk and e.is_boss:
			boss = e
			break
	var bd: Dictionary = P9D.BOSSES.get(bk, {"name": boss.display_name if boss != null else "妖王", "title": "地牢镇守者"})
	ui.banner(str(bd["name"]), str(bd.get("title", "深渊妖王 · 注意地面红圈预警")) + " · 留意出招前摇", 2.2)
	sfx("sfx_boss_roar", 0.95)
	sfx("sfx_soul_wail", 0.7, 0.8)
	shake(0.42)
	punch(0.28)


func p9_on_boss_defeated() -> void:
	ui.banner("镇守妖王伏诛 · 血仇再雪", "深渊传送门已开启 · 靠近后按 F 前往下一层或携宝归山", 2.6)
	sfx("sfx_win", 0.85)
	hub_state["max_floor"] = maxi(int(hub_state.get("max_floor", 1)), dungeon_floor + 1)
	_save()


# ---------------------------------------------------------------------------
# 地牢内 F 交互：宝箱（即时开启掉落，不弹窗） / 圣坛（三选一祝福） / 传送门
# ---------------------------------------------------------------------------
func _p9_interact_dungeon() -> void:
	if dungeon == null or not is_instance_valid(dungeon) or hero == null or state != "playing" or dialog_open:
		return
	var it: Dictionary = dungeon.nearest_interactable(hero.position)
	if it.is_empty():
		return
	match str(it["kind"]):
		"chest":
			var idx := int(it.get("idx", -1))
			if idx >= 0 and idx < dungeon.chests.size():
				var c: Dictionary = dungeon.chests[idx]
				c["opened"] = true
				if c.get("node") != null and is_instance_valid(c["node"]):
					for ch in (c["node"] as Node).get_children():
						if ch is MeshInstance3D:
							(ch as MeshInstance3D).modulate = Color(0.65, 0.58, 0.5)
				var pos: Vector3 = c["pos"]
				var n_items := 3 if rng.randf() < 0.35 else 2
				for k in n_items:
					var ipos := pos + Vector3(rng.randf_range(-1.4, 1.4), 0.0, rng.randf_range(1.0, 2.0))
					ipos = dungeon.nearest_walkable(ipos, 0.4)
					dungeon.spawn_item_drop(ipos, P9D.make_item(rng, dungeon_floor + 1, 1 if k == 0 else 0, "weapon" if (k == 0 and rng.randf() < 0.55) else "", -1, str(hero.class_id)))
				var bonus_l := 24 + dungeon_floor * 5
				run_lingshi += bonus_l
				vfx.ring_pulse(pos, 4.0, Color("ffd24a"), 0.6)
				vfx.spark(pos + Vector3(0, 1.0, 0), Color("ffd86b"), 24, 7.0, 0.6, 0.3, vfx.spr("sparkle"), true, -2.0)
				sfx("sfx_treasure", 0.85)
				ui.banner("暗黑秘宝箱开启", "词缀装备掉落已爆出 · 走近自动拾取 · 灵石 +%d" % bonus_l, 1.8)
		"shrine":
			var idx := int(it.get("idx", -1))
			if idx >= 0 and idx < dungeon.shrines.size():
				p9_persist_shrine_idx = idx
				state = "p9_modal"
				dialog_open = true
				hero.input_enabled = false
				hero._vel = Vector3.ZERO
				hero.click_has = false
				hero.click_enemy = null
				ui.show_dialog({
					"title": "秘法圣坛 · 深渊赐福", "sub": "择一永久本次深入地牢的强化祝福（选完即刻继续战斗）",
					"accent": Color("52ffd2"),
					"lines": ["圣坛幽光流转，三道法则之力任你引动一道：",
						"【血煞金身】气血上限 +18%，立即补满气血，并获得等量护体气盾。",
						"【神行雷引】8 分钟内攻速与冷却缩减大幅强化，立即刷新全部职业技能冷却。",
						"【灵海倒灌】法力上限 +35% 且灵能再生翻倍，立即释放一次环绕剑气冲击周围妖群。"],
					"buttons": [
						{"id": "shrine_0", "text": "血煞金身（气血与护盾）", "primary": true},
						{"id": "shrine_1", "text": "神行雷引（急速与刷新冷却）"},
						{"id": "shrine_2", "text": "灵海倒灌（法力与剑气冲击）"},
						{"id": "close", "text": "暂不祈祷 · 继续探索"},
					],
				})
		"portal":
			state = "p9_modal"
			dialog_open = true
			hero.input_enabled = false
			hero._vel = Vector3.ZERO
			hero.click_has = false
			hero.click_enemy = null
			ui.show_dialog({
				"title": "深渊传送门 · 抉择前路", "sub": "第 %d 层镇守妖王已灭 · 战利品尽数收入行囊" % dungeon_floor,
				"accent": Color("52ffd2"),
				"lines": ["通往下一层的光门已经开启，下方妖物更凶残，词缀宝装掉率也更高。",
					"也可携宝归山，前往天机碑搭配功法、穿戴新装备、再图复仇大计。"],
				"buttons": [
					{"id": "dungeon_next", "text": "深入下一层 · 第 %d 层" % (dungeon_floor + 1), "primary": true},
					{"id": "dungeon_return", "text": "携宝归山"},
					{"id": "close", "text": "暂留本层搜刮"},
				],
			})


func p9_dungeon_close_modal() -> void:
	if state == "p9_modal":
		state = "playing"
		dialog_open = false
		ui.hide_dialog()
		if hero != null:
			hero.input_enabled = true


func _p9_rune_names_str(runes: Array) -> String:
	if runes.is_empty():
		return "空"
	var out: Array = []
	for x in runes:
		out.append(str(P9D.RUNES.get(str(x), {}).get("name", str(x))))
	return " · ".join(PackedStringArray(out))


# ---------------------------------------------------------------------------
# 山门天机碑：四职业切换、四维加点、功法符文槽（3 枚）、行囊穿戴出售、装备强化
# ---------------------------------------------------------------------------
func _open_bd_panel() -> void:
	_p9_ensure_hub_defaults()
	var cid := str(hub_state.get("class_id", "sword"))
	if cid not in P9D.CLASS_ORDER:
		cid = "sword"
	hero_skin = cid
	if hero != null and hero.class_id != cid:
		hero.apply_skin(cid)
	if hero != null:
		hero.class_id = P9D.class_id_of_skin(cid)
		hero.apply_p9_loadout(hub_state)
	var bd: Dictionary = P9D.CLASSES[cid]
	var lingshi := int(hub_state.get("lingshi", 0))
	var pts := int(hub_state.get("attr_points", 0))
	var runes: Array = hub_state.get("runes", [])
	var eq: Dictionary = hub_state.get("eq", {})
	var bag: Array = hub_state.get("bag", [])
	var lines: Array = []
	lines.append("【当前职业】%s —— %s" % [str(bd["name"]), str(bd.get("desc", ""))])
	lines.append("普攻流派：%s　·　主武器：%s" % [str(bd.get("basic_name", "普攻")), str(bd.get("weapon", "法器"))])
	if hero != null:
		lines.append("面板战力：气血 %d ｜ 法力 %d（灵能再生 %.1f/秒）｜ 攻击 %d" % [int(round(hero.hp_max)), int(round(hero.mp_max)), float(hero.mp_regen), int(round(hero.atk_dmg))])
		lines.append("进阶属性：暴击 %d%% ｜ 暴伤 %d%% ｜ 术伤加成 %d%% ｜ 减伤 %d%% ｜ 吸血 %d%%" % [
			int(round(hero.crit_rate * 100.0)), int(round(hero.crit_dmg * 100.0)), int(round((hero.spell_mult - 1.0) * 100.0)),
			int(round(hero.armor_dr * 100.0)), int(round(hero.lifesteal * 100.0))])
	lines.append("可分配属性点：%d（臂力加攻暴伤 / 灵识加法力术伤 / 体魄加血减伤 / 身法加攻速移速暴击）" % pts)
	# P11 技能树：升级得技能点→逐级点亮；Q→E→R→Shift 依次解锁，每技能 5 级
	var skill_pts := int(hub_state.get("skill_pts", 0))
	var lvs: Array = P9D.class_skill_lvs(hub_state, cid)
	var sks_def: Array = bd["skills"]
	lines.append("【技能树 · %s】可用技能点 %d（角色每升 1 级 +1 点；开局未习得任何技能，点亮后才能施放）" % [str(bd["name"]), skill_pts])
	var sk_btns: Array = []
	for i in 4:
		var skd: Dictionary = sks_def[i]
		var slv := int(lvs[i])
		var prereq_ok: bool = i == 0 or int(lvs[i - 1]) >= 1
		var st_txt := "未习得（需 1 技能点）"
		if slv > 0:
			st_txt = "Lv %d/%d · 技能伤害 +%d%%%s" % [slv, P9D.SKILL_MAX_LV, int(round((P9D.skill_pow_mult(slv) - 1.0) * 100.0)), " · 已圆满" if slv >= P9D.SKILL_MAX_LV else ""]
		var lock_txt := "" if prereq_ok else "（需先点亮「%s」）" % str(sks_def[i - 1]["name"])
		lines.append("  · [%s] %s　%s%s —— %s" % [str(skd["key"]), str(skd["name"]), st_txt, lock_txt, str(skd["desc"])])
		if slv <= 0:
			sk_btns.append({"id": "skl_%d" % i, "text": "学习【%s】（-1 技能点）" % str(skd["name"]), "primary": i == 0 and skill_pts > 0, "disabled": (not prereq_ok) or skill_pts <= 0})
		elif slv < P9D.SKILL_MAX_LV:
			sk_btns.append({"id": "skl_%d" % i, "text": "升级【%s】Lv%d→Lv%d（-1 技能点）" % [str(skd["name"]), slv, slv + 1], "disabled": skill_pts <= 0})
	var rune_descs: Array = []
	for rk in P9D.RUNES.keys():
		var rd: Dictionary = P9D.RUNES[rk]
		var tag := "【已装配】" if str(rk) in runes else "　　"
		rune_descs.append("%s%s：%s" % [tag, str(rd.get("name", rk)), str(rd.get("desc", ""))])
	lines.append("功法槽（%d/3）：%s" % [runes.size(), _p9_rune_names_str(runes)])
	for rl in rune_descs:
		lines.append(rl)
	lines.append("已穿戴装备（铁匠铺可打造/强化）：")
	for s in P9D.EQUIP_SLOTS:
		var it: Dictionary = eq.get(s, {})
		if it.is_empty():
			lines.append("  · %s：%s" % [str(P9D.EQUIP_SLOT_NAMES.get(s, s)), "空手（未持兵刃 · 铁匠铺打造或地牢掉落）" if s == "weapon" else "未穿戴"])
		else:
			var enh := int(it.get("enh", 0))
			var rnm := str(P9D.ITEM_RARITY[clampi(int(it.get("rarity", 0)), 0, P9D.RARITY_MAX)]["name"])
			lines.append("  · %s：%s%s【%s】（战力 %d）" % [str(P9D.EQUIP_SLOT_NAMES.get(s, s)), str(it["name"]), (" +%d" % enh) if enh > 0 else "", rnm, int(round(P9D.item_power(it)))])
	lines.append("行囊共 %d 件（当前模式：%s）　库中灵石：%d" % [bag.size(), "出售换灵石" if bag_sell_mode else "穿戴替换", lingshi])

	var btns: Array = []
	for ckey in P9D.CLASS_ORDER:
		var cd2: Dictionary = P9D.CLASSES[ckey]
		var is_cur: bool = str(ckey) == cid
		btns.append({"id": "class_" + str(ckey), "text": ("当前 · %s" % str(cd2["name"])) if is_cur else ("转职 · %s" % str(cd2["name"])), "primary": is_cur, "disabled": is_cur})
	btns.append({"id": "attr_str", "text": "臂力 +1（%d）" % pts, "disabled": pts <= 0})
	btns.append({"id": "attr_int", "text": "灵识 +1（%d）" % pts, "disabled": pts <= 0})
	btns.append({"id": "attr_con", "text": "体魄 +1（%d）" % pts, "disabled": pts <= 0})
	btns.append({"id": "attr_agi", "text": "身法 +1（%d）" % pts, "disabled": pts <= 0})
	btns.append_array(sk_btns)
	for rk in P9D.RUNES.keys():
		var rd2: Dictionary = P9D.RUNES[rk]
		var eq_r: bool = str(rk) in runes
		btns.append({"id": "rune_" + str(rk), "text": ("卸下功法 · %s" % str(rd2.get("name", rk))) if eq_r else ("装配功法 · %s" % str(rd2.get("name", rk))), "primary": false})
	btns.append({"id": "toggle_bag_mode", "text": ("切换行囊模式：改为穿戴" if bag_sell_mode else "切换行囊模式：改为出售")})
	var show_n := mini(12, bag.size())
	for i in show_n:
		var bi: Dictionary = bag[i]
		var en_b := int(bi.get("enh", 0))
		var nm := str(bi.get("name", "装备")) + ("+%d" % en_b if en_b > 0 else "")
		if bag_sell_mode:
			btns.append({"id": "sell_%d" % i, "text": "出售 %s（+%d石）" % [nm, P9D.sell_price(bi)]})
		else:
			btns.append({"id": "wear_%d" % i, "text": "穿戴 %s" % nm, "primary": i < 2})
	btns.append({"id": "enh_to_forge", "text": "去铁匠铺 · 打造兵刃 / 强化装备"})
	btns.append({"id": "close", "text": "整备完毕 · 关闭天机碑", "primary": false})
	ui.show_dialog({
		"title": "天机碑 · 赛博修仙功法阁",
		"sub": "技能树修习 · 四职业转职 · 属性加点 · 功法符文 BD · 词缀装备搭配（战斗中不弹卡，全在山门定乾坤）",
		"accent": Color("6fe3ff"), "lines": lines, "buttons": btns,
	})
	dialog_open = true
	dialog_mode = "hub"


func _p9_handle_dialog(id: String) -> bool:
	if id.begins_with("skl_"):
		# 技能树：消耗 1 技能点点亮/升级（Q→E→R→Shift 前置链；每技能最高 5 级）
		var si := int(id.substr(4))
		var cid2 := str(hub_state.get("class_id", hero_skin))
		if cid2 not in P9D.CLASS_ORDER:
			return true
		var sk_all: Dictionary = hub_state.get("skills", {})
		if not (sk_all.get(cid2) is Array):
			sk_all[cid2] = [0, 0, 0, 0]
		var arr2: Array = sk_all[cid2]
		while arr2.size() < 4:
			arr2.append(0)
		if si >= 0 and si < 4 and int(hub_state.get("skill_pts", 0)) > 0:
			var ok_pre: bool = si == 0 or int(arr2[si - 1]) >= 1
			if ok_pre and int(arr2[si]) < P9D.SKILL_MAX_LV:
				arr2[si] = int(arr2[si]) + 1
				hub_state["skills"] = sk_all
				hub_state["skill_pts"] = int(hub_state["skill_pts"]) - 1
				if hero != null:
					hero.apply_p9_loadout(hub_state)
				_save()
				var skn: String = str(P9D.CLASSES[cid2]["skills"][si]["name"])
				var new_lv := int(arr2[si])
				sfx("sfx_levelup", 0.72, 1.05 if new_lv == 1 else 1.22)
				ui.banner("技能树 · %s" % skn, ("习得新技能" if new_lv == 1 else "升至 Lv %d" % new_lv) + " · 剩余技能点 %d" % int(hub_state["skill_pts"]), 1.5)
				if state == "hub":
					_open_bd_panel()
		return true
	if id.begins_with("craft_"):
		# 铁匠铺打造兵刃：消耗灵石按炉火概率出炉（最高橙品；紫品仅 BOSS 掉落）
		var ti2 := int(id.substr(6))
		if ti2 >= 0 and ti2 < P9D.FORGE_TIERS.size():
			var ft2: Dictionary = P9D.FORGE_TIERS[ti2]
			var cost3 := int(ft2["cost"])
			if int(hub_state.get("lingshi", 0)) >= cost3:
				hub_state["lingshi"] = int(hub_state["lingshi"]) - cost3
				var ws: Array = ft2["weights"]
				var total := 0.0
				for wv in ws:
					total += float(wv)
				var rollw := rng.randf() * total
				var rr := 0
				var acc := 0.0
				for wi in ws.size():
					acc += float(ws[wi])
					if rollw <= acc:
						rr = wi
						break
				rr = clampi(rr, 0, P9D.RARITY_MAX - 1)
				var cid3 := str(hub_state.get("class_id", hero_skin))
				if cid3 not in P9D.CLASS_ORDER:
					cid3 = "sword"
				var ilv := maxi(2, int(hub_state.get("max_floor", 1)) + 1)
				var new_w: Dictionary = P9D.make_item(rng, ilv, 0, "weapon", rr, cid3)
				var bag3: Array = hub_state.get("bag", [])
				var eq3: Dictionary = hub_state.get("eq", {})
				var cur_w: Dictionary = eq3.get("weapon", {})
				var auto_w := false
				if cur_w.is_empty() or P9D.item_power(new_w) > P9D.item_power(cur_w) * 1.10:
					if not cur_w.is_empty():
						bag3.append(cur_w)
					eq3["weapon"] = new_w
					auto_w = true
				else:
					bag3.append(new_w)
				hub_state["bag"] = bag3
				hub_state["eq"] = eq3
				if hero != null:
					hero.apply_p9_loadout(hub_state)
				_save()
				var rcol3 := Color(str(P9D.ITEM_RARITY[rr]["color"]))
				sfx("sfx_forge", 0.95, 0.94 + 0.05 * float(rr))
				sfx("sfx_equip", 0.7, 1.1)
				if vfx != null:
					vfx.ring_pulse(arena.HUB_POINTS["forge"], 3.2, rcol3, 0.6)
					vfx.ember_burst(arena.HUB_POINTS["forge"] + Vector3(0.0, 1.2, 0.0), rcol3, 28, 7.0)
					vfx.float_text(hero.position + Vector3(0, 2.4, 0), "%s【%s】" % [str(new_w["name"]), str(P9D.ITEM_RARITY[rr]["name"])], rcol3, 1.0)
				ui.banner("铁匠铺 · 兵刃出炉", "%s（%s）%s" % [str(new_w["name"]), str(P9D.ITEM_RARITY[rr]["name"]), " · 已自动装备" if auto_w else " · 已置入行囊"], 1.9)
				_open_forge()
		return true
	if id.begins_with("class_"):
		var cid := id.substr(6)
		if cid in P9D.CLASS_ORDER:
			hub_state["class_id"] = cid
			hero_skin = cid
			if hero != null:
				hero.apply_skin(cid)
				hero.class_id = cid
				hero.apply_p9_loadout(hub_state)
			_refresh_skin_ui()
			_save()
			sfx("sfx_equip", 0.8)
			if state == "hub":
				_open_bd_panel()
		return true
	if id in ["attr_str", "attr_int", "attr_con", "attr_agi"]:
		if int(hub_state.get("attr_points", 0)) > 0:
			hub_state["attr_points"] = int(hub_state["attr_points"]) - 1
			hub_state[id] = int(hub_state.get(id, 0)) + 1
			if hero != null:
				hero.apply_p9_loadout(hub_state)
			_save()
			sfx("sfx_levelup", 0.55, 1.15)
			_open_bd_panel()
		return true
	if id.begins_with("rune_") and id.substr(5) in P9D.RUNES:
		var rk := id.substr(5)
		var runes: Array = hub_state.get("runes", [])
		if rk in runes:
			runes.erase(rk)
		elif runes.size() < 3:
			runes.append(rk)
		else:
			vfx.float_text(hero.position + Vector3(0, 2.2, 0), "功法槽已满（3 枚）· 请先卸下一枚", Color("ff9d7a"), 0.95)
			sfx("sfx_ui", 0.6, 0.8)
		hub_state["runes"] = runes
		if hero != null:
			hero.apply_p9_loadout(hub_state)
		_save()
		_open_bd_panel()
		return true
	if id == "toggle_bag_mode":
		bag_sell_mode = not bag_sell_mode
		_open_bd_panel()
		return true
	if id.begins_with("wear_"):
		var idx := int(id.substr(5))
		var bag: Array = hub_state.get("bag", [])
		var eq: Dictionary = hub_state.get("eq", {})
		if idx >= 0 and idx < bag.size():
			var it: Dictionary = bag[idx]
			var slot := str(it.get("slot", "ring"))
			bag.remove_at(idx)
			var old: Dictionary = eq.get(slot, {})
			eq[slot] = it
			if not old.is_empty():
				bag.append(old)
			hub_state["bag"] = bag
			hub_state["eq"] = eq
			if hero != null:
				hero.apply_p9_loadout(hub_state)
			_save()
			sfx("sfx_equip", 0.8)
			_open_bd_panel()
		return true
	if id.begins_with("sell_"):
		var idx := int(id.substr(5))
		var bag: Array = hub_state.get("bag", [])
		if idx >= 0 and idx < bag.size():
			var it: Dictionary = bag[idx]
			var gain := P9D.sell_price(it)
			bag.remove_at(idx)
			hub_state["lingshi"] = int(hub_state.get("lingshi", 0)) + gain
			hub_state["bag"] = bag
			_save()
			sfx("sfx_coins", 0.8)
			_open_bd_panel()
		return true
	if id.begins_with("enh_"):
		var slot := id.substr(4)
		var eq: Dictionary = hub_state.get("eq", {})
		var it: Dictionary = eq.get(slot, {})
		if not it.is_empty():
			var cost := P9D.enhance_cost(it)
			if int(hub_state.get("lingshi", 0)) >= cost:
				hub_state["lingshi"] = int(hub_state["lingshi"]) - cost
				it["enh"] = int(it.get("enh", 0)) + 1
				eq[slot] = it
				hub_state["eq"] = eq
				if hero != null:
					hero.apply_p9_loadout(hub_state)
				_save()
				sfx("sfx_forge", 0.85)
				ui.banner("装备强化成功", "%s 强化至 +%d" % [str(it["name"]), int(it["enh"])], 1.3)
				_open_forge()
		return true
	if id == "enh_to_forge":
		dialog_open = false
		ui.hide_dialog()
		_open_forge()
		return true
	if id.begins_with("p9_biome_"):
		hub_state["sel_biome"] = clampi(int(id.substr(9)), 0, 3)
		_save()
		_open_portal()
		return true
	if id == "p9_enter_dungeon":
		var sel_b := clampi(int(hub_state.get("sel_biome", 0)), 0, 3)
		var start_floors := [1, 3, 6, 9]
		dialog_open = false
		ui.hide_dialog()
		start_dungeon(int(start_floors[sel_b]), str(P9D.BIOME_ORDER[sel_b]))
		return true
	if id == "dungeon_next":
		var next_b := str(P9D.BIOME_ORDER[dungeon_floor % P9D.BIOME_ORDER.size()])
		p9_dungeon_close_modal()
		start_dungeon(dungeon_floor + 1, next_b, true)
		return true
	if id == "dungeon_return":
		p9_dungeon_close_modal()
		_p9_unbank_run_lingshi()
		_enter_hub()
		_save()
		return true
	if id in ["shrine_0", "shrine_1", "shrine_2"]:
		if dungeon != null and is_instance_valid(dungeon) and p9_persist_shrine_idx >= 0 and p9_persist_shrine_idx < dungeon.shrines.size():
			var sh: Dictionary = dungeon.shrines[p9_persist_shrine_idx]
			sh["used"] = true
			if sh.get("crystal") != null and is_instance_valid(sh["crystal"]):
				(sh["crystal"] as Node3D).visible = false
		if hero != null:
			if id == "shrine_0":
				hero.hp_max = round(hero.hp_max * 1.18)
				hero.heal_hp(hero.hp_max)
				hero.shield_max = maxf(hero.shield_max, hero.hp_max * 0.22)
				hero.shield = hero.shield_max
			elif id == "shrine_1":
				hero.cdr = clampf(hero.cdr + 0.22, 0.0, 0.62)
				hero.atk_interval_mult *= 0.78
				hero.class_cd = [0.0, 0.0, 0.0, 0.0]
			elif id == "shrine_2":
				hero.mp_max = round(hero.mp_max * 1.35)
				hero.mp = hero.mp_max
				hero.mp_regen *= 2.0
				p9_spawn_orbit_swords(hero.position, 8, Color("52ffd2"), 6.0, 3.0)
				area_damage(hero.position, 6.5, hero.skill_dmg(2.2), {"color": Color("52ffd2"), "knock": 8.0, "kind": "shrine"})
			vfx.ring_pulse(hero.position, 5.0, Color("52ffd2"), 0.7)
			sfx("sfx_levelup", 0.85)
		p9_dungeon_close_modal()
		return true
	return false
