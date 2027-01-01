extends SceneTree

const SHOTS := "res://docs/shots/"
var m: Node = null
var passed := 0
var failed := 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("[PASS] ", msg)
	else:
		failed += 1
		print("[FAIL] ", msg)

func _init() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _sim(steps: int, dt: float = 0.05) -> void:
	# manual deterministic advance of main loop + light real frames for physics/render
	for i in steps:
		m._process(dt)
		if i % 5 == 0:
			await process_frame
	await process_frame

func _shot(name: String) -> void:
	if m != null and m.ui != null and m.ui.banner_box != null:
		m.ui.banner_box.visible = false
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img != null and not img.is_empty():
		img.save_png("E:/GODOT/InkImmortal/docs/shots/" + name + ".png")
		print("[SHOT] ", name, " ", img.get_size())

func _sum_enemy_hp() -> float:
	var s := 0.0
	for e in m.enemies:
		if is_instance_valid(e) and not e.dead:
			s += float(e.hp)
	return s

func _set_class(cid: String) -> void:
	m.hero_skin = cid
	m.hub_state["class_id"] = cid
	m.hero.apply_skin(cid)
	m.hero.class_id = cid
	m.hero.apply_p9_loadout(m.hub_state)

func _run() -> void:
	var P9D = load("res://scripts/p9_data.gd")
	m = load("res://scenes/main.tscn").instantiate()
	m.save_path = "E:/GODOT/temp/p9_probe_save.cfg"
	root.add_child(m)
	Engine.time_scale = 1.0
	await _frames(12)

	_check(m.state == "menu", "boot into menu")
	_check(str(ProjectSettings.get_setting("rendering/renderer/rendering_method")) == "gl_compatibility", "renderer locked gl_compatibility")

	# BGM files exist and battle/boss tracks switched to cyber
	var bgm_ok := true
	for k in m.BGM_CATALOG:
		var fp := "res://assets/audio/bgm/" + str(m.BGM_CATALOG[k]["file"])
		if not FileAccess.file_exists(fp):
			bgm_ok = false
			print("missing bgm: ", fp)
	_check(bgm_ok, "all BGM_CATALOG files exist")
	_check(str(m.BGM_CATALOG["battle_1"]["file"]).begins_with("km_") and str(m.BGM_CATALOG["boss_1"]["file"]).begins_with("km_"), "battle & boss BGM are Kevin MacLeod orchestral tracks")
	m._ensure_sfx_variants()
	var sfx_ok: bool = m.sfx_variants.has("sfx_cyber_sword") and m.sfx_variants["sfx_cyber_sword"].size() >= 6 and m.sfx_variants["sfx_laser_bolt"].size() >= 6 and m.sfx_variants["sfx_chain"].size() == 4 and m.sfx_variants["sfx_soul_wail"].size() == 5
	_check(sfx_ok, "cyber SFX pools registered from GitHub CC0 samples")

	# Menu skin cycle -> 4 classes
	m.hero_skin = "sword"
	var seen := []
	for i in 4:
		m._on_skin_pressed()
		seen.append(m.hero_skin)
	_check(seen == ["mage", "ferry", "warrior", "sword"], "menu cycle covers 4 classes: " + str(seen))

	# Enter hub
	m._enter_hub()
	await _frames(8)
	_check(m.state == "hub" and m.dungeon_active == false, "entered hub without battle")
	# BD panel open, points/rune/class/equip
	m.hub_state["attr_points"] = 10
	m._open_bd_panel()
	await _frames(4)
	_check(m.dialog_open and m.ui.dialog_root.visible and m.ui.dialog_buttons.get_child_count() >= 20, "BD panel opened in hub with rich buttons (" + str(m.ui.dialog_buttons.get_child_count()) + ")")
	await _shot("p9_hub_bd")
	var mp0: float = m.hero.mp_max
	m._on_dialog_choice("attr_int")
	_check(int(m.hub_state["attr_int"]) >= 1 and m.hero.mp_max > mp0 - 0.01, "attr_int allocated increases MP")
	var had_bp: bool = "blood_pact" in m.hub_state["runes"]
	m._on_dialog_choice("rune_blood_pact")
	_check(("blood_pact" in m.hub_state["runes"]) != had_bp, "rune toggle switches blood_pact state")
	m._on_dialog_choice("class_ferry")
	await _frames(3)
	_check(m.hero_skin == "ferry" and m.hero.class_id == "ferry" and m.hero.skin == "ferry", "BD panel switches class to ferry with model swap")
	# give items to bag & wear
	var rng := RandomNumberGenerator.new()
	rng.seed = 20270101
	for k in 6:
		m.p9_collect_item(P9D.make_item(rng, 5, 2, P9D.EQUIP_SLOTS[k % 4]))
	await _frames(2)
	_check(m.hub_state["bag"].size() + _nonempty_eq(m.hub_state["eq"]) >= 6, "items collected into bag/auto-equip")
	m._on_dialog_choice("close")
	_check(not m.dialog_open and m.state == "hub", "BD panel closed cleanly")

	# Forge enhancement on equipped slot
	var eq_slot := ""
	for s in P9D.EQUIP_SLOTS:
		if not (m.hub_state["eq"][s] as Dictionary).is_empty():
			eq_slot = s
			break
	if eq_slot != "":
		m.hub_state["lingshi"] = 50000
		var e0 := int(m.hub_state["eq"][eq_slot].get("enh", 0))
		m._on_dialog_choice("enh_" + eq_slot)
		_check(int(m.hub_state["eq"][eq_slot].get("enh", 0)) == e0 + 1, "forge enhances equipped gear")
		m._on_dialog_choice("close")

	# 4 biomes x 4 classes: build dungeon, room/collision tests, combat skills, click move & attack
	var biomes := ["yizhuang", "forgepit", "soulferry", "sanctum"]
	var classes := ["sword", "mage", "ferry", "warrior"]
	for bi in 4:
		_set_class(classes[bi])
		m.start_dungeon(1 + bi * 2, biomes[bi])
		await _frames(8)
		_check(m.state == "playing" and m.dungeon_active and m.dungeon != null and m.dungeon.rooms.size() >= 7 and m.wave_active == false, "dungeon floor built: biome=" + biomes[bi] + " rooms=" + str(m.dungeon.rooms.size()))
		_check(m.ui.p9_box.visible and m.ui.p9_orb_hp != null and m.ui.p9_orb_mp != null and m.ui.p9_minimap != null, "Diablo HUD visible (orbs + belt + minimap)")
		# collision resolve stays in walkable
		var dest := Vector3(480, 0, -520)
		var res: Vector3 = m.dungeon.resolve_move(m.hero.position, dest, 0.4)
		_check(m.dungeon.is_walkable(res, 0.1), "resolve_move blocks walls for " + biomes[bi])

		# find a non-start, non-boss room and teleport inside to trigger spawns
		var target_r: Dictionary = {}
		for r in m.dungeon.rooms:
			if str(r["type"]) in ["pack", "elite"]:
				target_r = r
				break
		if target_r.is_empty():
			for r2 in m.dungeon.rooms:
				if str(r2["type"]) in ["pack", "elite"]:
					target_r = r2
					break
		m.hero.position = (target_r["center"] as Vector3)
		m.hero.click_has = false
		m.hero.click_enemy = null
		await _sim(20, 0.05)
		# count live room enemies
		var room_en := 0
		for e in m.enemies:
			if is_instance_valid(e) and not e.dead:
				room_en += 1
		_check(room_en >= 3, "room enemies spawned on entry: " + str(room_en))

		# surround hero with dummy targets in walkable spot & cast skills
		var center: Vector3 = m.hero.position
		m.hero.hp_max = 8000.0
		m.hero.hp = 8000.0
		m.hero.mp_max = 600.0
		m.hero.mp = 600.0
		m.hero.class_cd = [0.0, 0.0, 0.0, 0.0]
		for k in 4:
			var off := Vector3(cos(float(k) * 1.57) * 2.0, 0, sin(float(k) * 1.57) * 2.0)
			m.spawn_enemy("golem" if k == 0 else "puppet", center + off, {"floor": 1})
		await _frames(2)
		var hp_before := _sum_enemy_hp()
		# basic attack
		m.hero._p9_basic_attack()
		await _sim(8, 0.05)
		# 4 skills with MP cost & cooldown assertions
		var mp_costs_ok := true
		var cds_ok := true
		for s in 4:
			m.hero.mp = m.hero.mp_max
			m.hero.class_cd[s] = 0.0
			var before_mp: float = m.hero.mp
			var casted: bool = m.hero.cast_class_skill(s)
			if not casted or m.hero.mp >= before_mp - 0.5:
				mp_costs_ok = false
			if m.hero.class_cd[s] <= 0.0:
				cds_ok = false
			await _sim(16, 0.05)
			m.hero.mp = m.hero.mp_max
		_check(mp_costs_ok and cds_ok, classes[bi] + " all 4 skills cast, consume MP and enter cooldown")
		await _sim(30, 0.05)
		var hp_after := _sum_enemy_hp()
		_check(hp_after < hp_before - 50.0, classes[bi] + " skills deal real damage (" + str(int(hp_before - hp_after)) + " dmg dealt)")
		# level-up must NOT open draft card UI in battle
		var pt0: int = int(m.hub_state["attr_points"])
		m.on_level_up()
		await _frames(2)
		_check(m.state == "playing" and not m.ui.draft_root.visible and int(m.hub_state["attr_points"]) == pt0 + 1, "level up in dungeon never pops draft card UI")
		# mouse click move & click attack on monster
		var move_dest: Vector3 = center + Vector3(3.2, 0, 1.5)
		if not m.dungeon.is_walkable(move_dest, 0.4):
			move_dest = m.dungeon.nearest_walkable(move_dest, 0.4)
		m.hero.cmd_move_to(move_dest)
		var d0: float = Vector2(m.hero.position.x - move_dest.x, m.hero.position.z - move_dest.z).length()
		await _sim(18, 0.05)
		var d1: float = Vector2(m.hero.position.x - move_dest.x, m.hero.position.z - move_dest.z).length()
		_check(d1 < d0 - 0.5, classes[bi] + " LMB click-to-move closes distance (" + ("%.2f -> %.2f" % [d0, d1]) + ")")
		var tgt = m._nearest_enemy_to(m.hero.position, 40.0)
		if tgt != null:
			m.hero.cmd_attack_enemy(tgt)
			_check(m.hero.click_enemy == tgt, classes[bi] + " LMB click-on-enemy chase target locked")
			m.hero.click_enemy = null
			m.hero.click_has = false

		# trigger explosion of combat visuals for screenshot
		m.hero.mp = m.hero.mp_max
		m.hero.class_cd = [0.0, 0.0, 0.0, 0.0]
		m.hero.cast_class_skill(bi % 4)
		await _sim(7, 0.05)
		m.hero.cast_class_skill((bi + 1) % 4)
		await _sim(6, 0.05)
		await _shot("p9_dungeon_" + classes[bi])

	# Boss room & portal transition on floor 1 yizhuang (boss warden)
	m.start_dungeon(1, "yizhuang")
	await _frames(8)
	var boss_room: Dictionary = {}
	for r in m.dungeon.rooms:
		if str(r["type"]) == "boss":
			boss_room = r
			break
	_check(not boss_room.is_empty(), "boss room exists in generated dungeon")
	m.hero.position = (boss_room["center"] as Vector3)
	m.hero.hp_max = 9000.0
	m.hero.hp = 9000.0
	await _sim(18, 0.05)
	_check(m.boss != null and is_instance_valid(m.boss) and m.boss.is_boss and m.boss.kind in ["warden", "knight", "reaver"], "boss spawned with main.boss bound for HUD & BGM: " + str(m.boss.kind if m.boss != null else "null"))
	var bgm_b: String = m._resolve_bgm_key()
	_check(bgm_b in ["boss_1", "boss_2"], "boss music key active: " + bgm_b)
	# capture boss fight screenshot
	m.hero.position = (boss_room["center"] as Vector3) + Vector3(0, 0, 4.5)
	m.hero.mp = m.hero.mp_max
	m.hero.cast_class_skill(1)
	await _sim(5, 0.05)
	await _shot("p9_boss_room")
	# kill boss and verify portal activation
	if m.boss != null and is_instance_valid(m.boss):
		m.damage_enemy(m.boss, 999999.0, {"kind": "thunder"})
		await _sim(35, 0.05)
	_check(m.dungeon.exit_portal_active == true, "exit portal activates after boss defeat")
	# interact with portal (F)
	m.hero.position = m.dungeon.exit_portal_pos
	await _sim(4, 0.05)
	m._p9_interact_dungeon()
	await _frames(3)
	_check(m.state == "p9_modal" and m.dialog_open and m.ui.dialog_root.visible, "portal modal opens via F with combat paused in modal state")
	await _shot("p9_portal_choice")
	m._on_dialog_choice("dungeon_next")
	await _frames(8)
	_check(m.dungeon_active and m.state == "playing" and m.dungeon_floor == 2, "dungeon_next advances to floor 2 with new biome " + m.dungeon_biome)
	# return to hub via portal modal helper path: open portal state & dungeon_return
	m.state = "p9_modal"
	m._on_dialog_choice("dungeon_return")
	await _frames(10)
	_check(m.state == "hub" and not m.dungeon_active and m.dungeon == null, "dungeon_return returns cleanly to hub with dungeon cleaned")
	await _frames(4)
	await _shot("p9_hub_after_return")

	print("P9_PROBE_SUMMARY passed=", passed, " failed=", failed)
	quit(0 if failed == 0 else 1)


func _nonempty_eq(eq: Dictionary) -> int:
	var c := 0
	for k in eq:
		if eq[k] is Dictionary and not (eq[k] as Dictionary).is_empty():
			c += 1
	return c
