extends Node3D
## 墨仙途 Ink Immortal — main controller.
## Owns the run state machine (menu / playing / draft / paused / dying / ending / result),
## the 5-wave ink-demon tide + boss, 18 roguelike 神通 (3-choice draft on level up),
## projectiles, thunder-chain / punishment timers, pickups, camera, save data and HUD push.
## Every entity is ticked manually from here so pause / draft / result freeze the world cleanly.

const ARENA_LIMIT := 13.6
const CN_NUM := ["零", "一", "二", "三", "四", "五", "六", "七", "八", "九"]

const UPGRADES: Array = [
	{"id": "sword_heart", "name": "剑心通明", "glyph": "剑", "rarity": 0, "max": 5, "desc": "剑气伤害 +20%。"},
	{"id": "wind_step", "name": "踏风诀", "glyph": "风", "rarity": 0, "max": 4, "desc": "御风而行，移动速度 +10%。"},
	{"id": "body_temper", "name": "淬体诀", "glyph": "体", "rarity": 0, "max": 5, "desc": "气血上限 +25，并立刻回复 25 点气血。"},
	{"id": "gather_qi", "name": "聚气术", "glyph": "聚", "rarity": 0, "max": 3, "desc": "拾取灵韵所求得的修为 +20%。"},
	{"id": "spring", "name": "回春术", "glyph": "春", "rarity": 0, "max": 3, "desc": "生生不息，每秒回复 1.2 点气血。"},
	{"id": "qi_flow", "name": "剑气纵横", "glyph": "纵", "rarity": 1, "max": 2, "desc": "剑气扇形齐发，额外 +1 道。"},
	{"id": "thunder_mastery", "name": "雷法精通", "glyph": "雷", "rarity": 1, "max": 3, "desc": "天雷诀冷却 -20%，落雷范围 +15%。"},
	{"id": "sword_expand", "name": "剑阵扩张", "glyph": "阵", "rarity": 1, "max": 3, "desc": "万剑归宗飞剑 +2 柄。"},
	{"id": "wind_breath", "name": "御风回气", "glyph": "御", "rarity": 1, "max": 3, "desc": "御风步冷却 -25%。"},
	{"id": "thorns", "name": "荆棘", "glyph": "荆", "rarity": 1, "max": 2, "desc": "受击时反震四周妖物 16 点伤害。"},
	{"id": "wind_strike", "name": "踏风破", "glyph": "破", "rarity": 1, "max": 2, "desc": "御风步穿过的妖物受到 26 点伤害。"},
	{"id": "thunder_chain", "name": "雷链", "glyph": "链", "rarity": 2, "max": 2, "desc": "天雷命中后向附近妖物弹射 1 道连锁雷（50% 伤害）。"},
	{"id": "sword_devour", "name": "剑阵噬灵", "glyph": "噬", "rarity": 2, "max": 3, "desc": "万剑归宗飞剑伤害 +35%。"},
	{"id": "golden_bell", "name": "金钟罩", "glyph": "钟", "rarity": 2, "max": 3, "desc": "得 30 点护盾，护盾碎裂 12 秒后自行回充。"},
	{"id": "starfall", "name": "星陨", "glyph": "星", "rarity": 2, "max": 2, "desc": "每 6 秒召来一道星雷轰击最近的妖物；再选则间隔 -25%。"},
	{"id": "thunder_punish", "name": "雷罚", "glyph": "罚", "rarity": 2, "max": 2, "desc": "天雷诀落点额外降下 2 道余雷（60% 伤害）。"},
	{"id": "killing_intent", "name": "杀意", "glyph": "杀", "rarity": 3, "max": 1, "desc": "每击杀一只妖物伤害 +3%，最多叠加 10 层。"},
	{"id": "void_sword", "name": "太虚剑意", "glyph": "虚", "rarity": 3, "max": 2, "desc": "剑气穿透 +2，剑气体积与伤害范围 +25%。"},
]

const WAVES: Array = [
	{"title": "第一重 · 妖潮初现", "sub": "墨妖狼自山雾中而来", "time": 1.35,
		"spawns": ["wolf", "wolf", "wolf", "wolf", "wolf", "wolf"]},
	{"title": "第二重 · 纸傀夜行", "sub": "纸傀儡与鬼火现身", "time": 1.25,
		"spawns": ["wolf", "wolf", "wolf", "wolf", "puppet", "puppet", "wisp", "wisp"]},
	{"title": "第三重 · 群妖环伺", "sub": "妖潮渐盛，切勿恋战", "time": 1.15,
		"spawns": ["wolf", "wolf", "wolf", "wolf", "wolf", "wolf", "puppet", "puppet", "wisp", "wisp", "wisp"]},
	{"title": "第四重 · 妖将压境", "sub": "墨甲妖将亲率妖潮而来", "time": 1.05,
		"spawns": ["wolf", "wolf", "wolf", "puppet", "puppet", {"k": "puppet", "elite": true}, "wisp", "wisp", "wisp"]},
	{"title": "第五重 · 斩将渡劫", "sub": "斩墨甲妖将者，可渡此劫", "time": 0.9,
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
var arena: InkArena = null
var vfx: GameVFX = null
var cam: Camera3D = null
var sun: DirectionalLight3D = null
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

# ---- entities ----
var enemies: Array = []
var shots: Array = []
var pickups: Array = []
var timers: Array = []

# ---- draft ----
var upgrade_levels: Dictionary = {}
var pending_drafts := 0
var draft_cards: Array = []

# ---- aiming / camera ----
var aim_point := Vector3(0.0, 0.0, 3.0)
var aim_override = null
var cam_focus := Vector3.ZERO
var shake_amt := 0.0
var shake_t := 0.0

# ---- rng / audio / save ----
var rng := RandomNumberGenerator.new()
var audio_idx := 0
var stream_cache: Dictionary = {}
var save_path := "user://save.cfg"
var best: Dictionary = {"best_level": 0, "best_stars": 0, "best_time": 0.0, "runs": 0}

var RARITY: Dictionary = {
	0: {"char": "凡", "name": "凡品", "color": Color("6b665e"), "weight": 10.0},
	1: {"char": "灵", "name": "灵品", "color": Color("2f7d6b"), "weight": 7.0},
	2: {"char": "玄", "name": "玄品", "color": Color("3f5fa6"), "weight": 4.5},
	3: {"char": "天", "name": "天品", "color": Color("b8862b"), "weight": 2.0},
}


func _ready() -> void:
	rng.randomize()
	_setup_input()
	_setup_save_path()
	_load_save()
	_build_world()
	_connect_ui()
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


func _setup_save_path() -> void:
	# exported build: keep the save file next to the exe (portable); in the editor: user://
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


func _save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("best", "level", int(best.get("best_level", 0)))
	cf.set_value("best", "stars", int(best.get("best_stars", 0)))
	cf.set_value("best", "time", float(best.get("best_time", 0.0)))
	cf.set_value("best", "runs", int(best.get("runs", 0)))
	cf.save(save_path)


func _build_world() -> void:
	# --- environment: bright paper-toned sky, warm light, distance fog ---
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("d5cdbd")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ece4d6")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color("ddd2bd")
	env.fog_density = 0.0058
	we.environment = env
	add_child(we)

	# --- lights ---
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-54.0, -36.0, 0.0)
	sun.light_color = Color("fff4e4")
	sun.light_energy = 0.98
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 62.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.4
	add_child(sun)

	var fill_light := DirectionalLight3D.new()
	fill_light.name = "Fill"
	fill_light.rotation_degrees = Vector3(-32.0, 140.0, 0.0)
	fill_light.light_color = Color("cfe1ff")
	fill_light.light_energy = 0.3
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

	# --- arena ---
	arena = InkArena.new()
	arena.name = "Arena"
	add_child(arena)
	arena.build()

	# --- vfx director + hero ---
	vfx = GameVFX.new()
	vfx.name = "VFX"
	add_child(vfx)

	hero = Hero.new()
	hero.name = "Hero"
	add_child(hero)
	hero.setup(self)
	hero.died.connect(_on_hero_died)

	# --- audio pool ---
	for i in 12:
		var ap := AudioStreamPlayer.new()
		add_child(ap)
		audio_players.append(ap)

	# --- UI ---
	ui = GameUI.new()
	ui.name = "UI"
	add_child(ui)


func _connect_ui() -> void:
	ui.start_pressed.connect(_start_run)
	ui.restart_pressed.connect(_restart_from_ui)
	ui.menu_pressed.connect(_back_to_menu)
	ui.resume_pressed.connect(_resume)
	ui.card_chosen.connect(_choose_card)
	ui.sound_requested.connect(func(n: String) -> void: sfx(n, 0.7))


# ===========================================================================
# MAIN LOOP
# ===========================================================================
func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	game_time += dt
	_update_aim()
	match state:
		"playing":
			_tick_playing(dt)
		"dying":
			_tick_dying(dt)
		"ending":
			_tick_ending(dt)
		_:
			pass
	_update_camera(dt)
	if state != "menu" and state != "result":
		_push_hud()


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
	# controls hint fades out after the first seconds of a run
	if run_time > 9.0 and ui.hint_label != null and ui.hint_label.modulate.a > 0.0:
		ui.hint_label.modulate.a = maxf(0.0, ui.hint_label.modulate.a - dt * 0.7)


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
		var t := game_time
		cam.position = Vector3(sin(t * 0.12) * 2.4, 8.2, 16.4)
		cam.look_at(Vector3(0.0, 2.6, -3.4), Vector3.UP)
		return
	var target_focus: Vector3 = hero.position
	if state != "result":
		# 2.5D 取景：妖将出场时镜头略向妖将偏移，保证主角与 Boss 同框
		var boss: Node3D = null
		for e in enemies:
			if is_instance_valid(e) and not e.dead and e.is_boss:
				boss = e
				break
		if boss != null:
			var off: Vector3 = boss.position - hero.position
			off.y = 0.0
			target_focus = hero.position + off.limit_length(3.4) * 0.45
	cam_focus = cam_focus.lerp(target_focus, clampf(1.0 - exp(-5.5 * dt), 0.0, 1.0))
	# 2.5D 哈迪斯式固定斜俯视镜头：约 52° 俯角、正北朝上，跟随主角，人物约占画面 1/5 高
	cam.position = cam_focus + Vector3(0.0, 11.0, 8.5)
	cam.look_at(cam_focus + Vector3(0.0, 0.6, 0.0), Vector3.UP)
	if shake_t > 0.0:
		shake_t -= dt
		var k: float = clampf(shake_t / 0.32, 0.0, 1.0) * shake_amt
		cam.position += Vector3(sin(shake_t * 63.0), cos(shake_t * 51.0) * 0.6, sin(shake_t * 39.0)) * k * 0.55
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
		sub = "余妖 %d" % left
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
	}
	ui.update_hud(d)


# ===========================================================================
# RUN / STATE TRANSITIONS
# ===========================================================================
func _start_run() -> void:
	_clear_run()
	ui.hide_menu()
	ui.hide_pause()
	ui.hide_result()
	ui.hide_draft()
	ui.show_hud()
	if ui.hint_label != null:
		ui.hint_label.modulate.a = 1.0
	state = "playing"
	hero.reset_run()
	hero.input_enabled = true
	cam_focus = Vector3.ZERO
	run_time = 0.0
	wave_index = 0
	kills = 0
	combo = 0
	combo_t = 0.0
	max_combo = 0
	upgrade_levels.clear()
	pending_drafts = 0
	draft_cards.clear()
	boss = null
	ui.set_danger(0.0)
	_wave_prepare(0)


func _restart_from_ui() -> void:
	_start_run()


func _back_to_menu() -> void:
	_clear_run()
	_save()
	state = "menu"
	ui.hide_pause()
	ui.hide_result()
	ui.hide_hud()
	ui.set_danger(0.0)
	ui.show_menu(best)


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
	ui.hide_draft()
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
		ui.banner("墨甲妖将", "此妖已修成妖将之躯，慎之", 1.25)
		sfx("sfx_boss_roar", 0.9)
		shake(0.4)
	vfx.ring_pulse(e.position, e.radius * 2.4, Color(0.24, 0.21, 0.3, 0.8), 0.5)
	vfx.ink_drops(e.position + Vector3(0, 0.2, 0), 6, 0.26, 3.0)
	return e


func _wave_cleared() -> void:
	wave_active = false
	if wave_index >= WAVES.size() - 1:
		return
	wave_clearing = true
	between_t = 2.2
	hero.heal(18.0)
	vfx.ring_pulse(hero.position, 2.3, Color(0.55, 0.95, 0.75, 0.9), 0.6)
	vfx.spark(hero.position + Vector3(0, 0.9, 0), Color(0.6, 1.0, 0.78, 0.9), 10, 4.5, 0.6, 0.24, vfx.spr("sparkle"), true, 2.0)
	sfx("sfx_pickup", 0.55, 1.15)
	ui.banner("妖潮暂退", "调息回气 · 气血 +18", 1.1)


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
		# CC0/procedural ink crescent decal skimming the ground, rotated to travel direction
		var yaw := rad_to_deg(atan2(-d.z, d.x))
		var root := Node3D.new()
		root.name = "SwordQi"
		add_child(root)
		root.position = s.pos + Vector3(0.0, 0.14, 0.0)
		var decal: MeshInstance3D = FxUtil.ground_quad(FxUtil.TEX_DIR + "ink_slash.png",
			Color(1.0, 0.97, 0.94, 0.96), Vector2(3.9 * s.size, 2.4 * s.size), true, yaw)
		root.add_child(decal)
		var glow: MeshInstance3D = FxUtil.ground_quad(FxUtil.TEX_DIR + "soft_circle.png",
			Color(0.45, 0.88, 1.0, 0.34), Vector2(4.4 * s.size, 2.6 * s.size), true, yaw)
		glow.position = Vector3(0.0, 0.02, 0.0)
		root.add_child(glow)
		var glint: MeshInstance3D = FxUtil.billboard(FxUtil.SPR_DIR + "sparkle_a.png",
			Color(0.72, 0.97, 1.0, 0.8), 1.35 * s.size, true)
		glint.position = Vector3(0.0, 0.75, 0.0)
		root.add_child(glint)
		s.node = root
	elif kind == "ghost_fire":
		var root2 := Node3D.new()
		root2.name = "GhostFire"
		add_child(root2)
		root2.position = s.pos + Vector3(0.0, 1.05, 0.0)
		var halo: MeshInstance3D = FxUtil.billboard(FxUtil.SPR_DIR + "aura_a.png", Color(0.3, 0.82, 1.0, 0.5), 1.75, true)
		root2.add_child(halo)
		var core: MeshInstance3D = FxUtil.billboard(FxUtil.TEX_DIR + "soft_circle.png", Color(0.7, 0.96, 1.0, 0.95), 0.78, true)
		root2.add_child(core)
		var tip: MeshInstance3D = FxUtil.billboard(FxUtil.SPR_DIR + "star_a.png", Color(0.86, 1.0, 1.0, 0.9), 0.86, true)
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
		vfx.telegraph(p, radius, delay, Color(1.0, 0.82, 0.38))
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
		shake(0.42 if meteor else 0.32)
		if meteor:
			vfx.flip(10, p + Vector3(0.0, 0.8, 0.0), radius * 2.4, true, Color(0.85, 0.95, 1.0, 0.9), 38.0)
	area_damage(p, radius, dmg, {
		"kind": "thunder", "hit_vfx": "spark", "color": gold,
		"stun": 0.22 if meteor else 0.12, "big": dmg >= 30.0,
	})

	# 雷链: chain to nearby enemies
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

	# 雷罚: extra delayed bolts around the impact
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
		shake(0.16)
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
	var amt: float = maxf(1.0, amount)
	var kind: String = str(opts.get("kind", "hit"))
	e.take_damage(amt, opts)
	if not is_instance_valid(e) or e.dead:
		return
	# hit feedback
	var hv: String = str(opts.get("hit_vfx", "qi"))
	var big: bool = bool(opts.get("big", false))
	var pos := e.position
	var num_col := Color(1.0, 0.97, 0.9)
	var num_size := 0.82
	match hv:
		"qi":
			vfx.hit_spark(pos + Vector3(0.0, 0.15, 0.0), Color(0.72, 0.96, 1.0, 0.95), 2.3 if big else 1.7)
			num_col = Color("fff6e0")
			num_size = 1.05 if big else 0.85
		"spark":
			var c := Color(1.0, 0.86, 0.45)
			if opts.has("color"):
				c = opts["color"]
			vfx.flip(7, pos + Vector3(0.0, 0.85, 0.0), 1.9 if big else 1.5, true, Color(c.r, c.g, c.b, 0.9), 46.0)
			vfx.spark(pos + Vector3(0.0, 0.95, 0.0), Color(c.r, c.g, c.b, 0.95), 6 if big else 4, 6.0, 0.3, 0.22, vfx.spr("star"))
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
	vfx.float_text(pos + Vector3(0.0, 0.55, 0.0), str(int(round(amt))), num_col, num_size)
	if big and kind == "thunder":
		vfx.ink_drops(pos + Vector3(0.0, 0.6, 0.0), 5, 0.3, 5.0)
	if big:
		shake(0.12)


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
	shake(minf(0.5, 0.16 + amount * 0.012))
	ui.flash(Color(0.75, 0.12, 0.1), 0.2, 0.3)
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
	if hero != null and hero.kill_max > 0 and not hero.dead:
		hero.kill_stacks = mini(hero.kill_max, hero.kill_stacks + 1)
	if is_boss:
		e.queue_free()
		sfx("sfx_boss_slam", 0.9, 0.78)
		_begin_victory()
		return
	var n_drop: int = 1
	if xp_val >= 9.0:
		n_drop = 2
	if is_elite:
		n_drop = 4
	for i in n_drop:
		spawn_pickup(pos, "xp", xp_val / float(n_drop))
	if rng.randf() < 0.06:
		spawn_pickup(pos, "heal", 12.0)
	sfx("sfx_die", 0.3, rng.randf_range(0.9, 1.14))
	e.queue_free()


func _begin_victory() -> void:
	if state != "playing":
		return
	state = "ending"
	end_t = 1.9
	hero.input_enabled = false
	# turn any leftover minions into drifting spirit orbs
	for e in enemies.duplicate():
		if is_instance_valid(e):
			vfx.death_burst(e.position, e.kind, false)
			spawn_pickup(e.position, "xp", e.xp)
			enemies.erase(e)
			e.queue_free()
	boss = null
	vfx.level_up(hero.position)
	sfx("sfx_levelup", 0.85)
	shake(0.7)
	ui.flash(Color(1.0, 0.9, 0.62), 0.45, 0.7)
	ui.banner("妖将伏诛", "天光垂落 · 此劫已渡", 0.72)


func _on_hero_died() -> void:
	if state != "playing":
		return
	state = "dying"
	end_t = 2.0
	ui.set_danger(0.0)
	ui.flash(Color(0.72, 0.1, 0.08), 0.32, 0.6)
	sfx("sfx_lose", 0.75)
	shake(0.55)
	vfx.death_burst(hero.position, "wolf", false)
	vfx.ink_drops(hero.position + Vector3(0.0, 0.8, 0.0), 18, 0.4, 7.0)


func shake(amount: float) -> void:
	shake_amt = minf(1.4, maxf(shake_amt, amount))
	shake_t = 0.32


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
			# pop out of the slain demon, bounce once, settle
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
		vfx.float_text(hero.position, "突破 · " + hero.realm(), Color(1.0, 0.9, 0.6), 1.15)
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
			rating = "天仙"
		else:
			stars = 2
			rating = "真仙"
	elif wave_index >= 2:
		stars = 1
		rating = "散仙"
	# --- persist bests ---
	best["runs"] = int(best.get("runs", 0)) + 1
	var prev_stars: int = int(best.get("best_stars", 0))
	var prev_level: int = int(best.get("best_level", 0))
	var new_best_text := ""
	if win:
		var bt: float = float(best.get("best_time", 0.0))
		if bt <= 0.0 or run_time < bt - 0.01:
			best["best_time"] = run_time
			new_best_text = "新纪录 · 渡劫用时 %s" % _fmt_time(run_time)
		else:
			new_best_text = "山门志 · 最佳用时 %s" % _fmt_time(bt)
	if stars > prev_stars:
		best["best_stars"] = stars
	if hero.level > prev_level:
		best["best_level"] = hero.level
		if new_best_text == "":
			new_best_text = "山门志 · 最高境界 %s" % hero.realm()
	_save()
	# --- present ---
	ui.hide_draft()
	ui.hide_pause()
	ui.hide_hud()
	ui.set_danger(0.0)
	state = "result"
	var sub := "妖将伏诛，剑心通明"
	if win and stars == 2:
		sub = "妖将虽诛，气血未复"
	elif not win:
		sub = "道途未竟，来世再修"
	var stats: Array = [
		["境界", "%s　Lv.%d" % [hero.realm(), hero.level]],
		["斩妖", "%d" % kills],
		["用时", _fmt_time(run_time)],
		["最高连斩", "×%d" % max_combo],
		["抵达", str(WAVES[clampi(wave_index, 0, WAVES.size() - 1)]["title"])],
		["领悟神通", "%d 重" % _total_upgrades()],
	]
	ui.show_result({
		"win": win, "sub": sub, "rating": rating, "stars": stars,
		"new_best": new_best_text, "stats": stats,
	})
	sfx("sfx_win" if win else "sfx_lose", 0.8)
	if win:
		ui.flash(Color(1.0, 0.92, 0.7), 0.32, 0.7)
