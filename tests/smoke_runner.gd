extends SceneTree
## 墨仙途 Ink Immortal — smoke / visual runner (run with real rendering):
##   godot --path E:\GODOT\InkImmortal --script res://tests/smoke_runner.gd
## Loads the real main scene, plays the menu -> run -> draft -> skills -> 5 waves -> boss ->
## victory -> retry -> defeat -> back to menu loop with simulated input, verifies game logic
## and saves screenshots to res://docs/shots/.

var main
var passes := 0
var fails := 0
var shots_dir := ""


func _initialize() -> void:
	shots_dir = ProjectSettings.globalize_path("res://docs/shots")
	DirAccess.make_dir_recursive_absolute(shots_dir)
	# deterministic run: start from a clean user save
	var save_abs: String = ProjectSettings.globalize_path("user://save.cfg")
	if FileAccess.file_exists(save_abs):
		DirAccess.remove_absolute(save_abs)
	call_deferred("_run")


func _finish() -> void:
	Engine.time_scale = 1.0
	print("SMOKE RESULT  passes=%d fails=%d" % [passes, fails])
	quit(1 if fails > 0 else 0)


func _check(cond: bool, check_name: String, detail: String = "") -> void:
	if cond:
		passes += 1
		print("PASS  ", check_name)
	else:
		fails += 1
		print("FAIL  ", check_name, "   ", detail)


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame


func _wait_until(cond: Callable, timeout: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _shot(shot_name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(shots_dir + "/" + shot_name + ".png")
	print("SHOT  ", shot_name)


# ---------------------------------------------------------------------------
# input simulation
# ---------------------------------------------------------------------------
func _set_action(action: String, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


func _tap_action(action: String, hold_frames: int = 2) -> void:
	# parse_input_event is buffered: the press lands on the next frame's input flush,
	# so wait hold_frames + 1 frames before releasing and one more before anyone reads state.
	_set_action(action, true)
	for i in hold_frames + 1:
		await process_frame
	_set_action(action, false)
	await process_frame


func _send_key(keycode: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode as Key
	ev.physical_keycode = keycode as Key
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	var ev2 := InputEventKey.new()
	ev2.keycode = keycode as Key
	ev2.physical_keycode = keycode as Key
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await process_frame


func _release_moves() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		_set_action(a, false)


func _steer_to(target: Vector3) -> void:
	var d: Vector3 = target - main.hero.position
	d.y = 0.0
	var want_left: bool = d.x < -0.45
	var want_right: bool = d.x > 0.45
	var want_up: bool = d.z < -0.45
	var want_down: bool = d.z > 0.45
	for pair in [["move_left", want_left], ["move_right", want_right], ["move_up", want_up], ["move_down", want_down]]:
		_set_action(str(pair[0]), bool(pair[1]))


# ---------------------------------------------------------------------------
# helpers reading game state
# ---------------------------------------------------------------------------
func _nearest_enemy():
	var best = null
	var best_d := 1e9
	if main.hero == null:
		return null
	for e in main.enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var d: float = Vector2(e.position.x - main.hero.position.x, e.position.z - main.hero.position.z).length()
		if d < best_d:
			best_d = d
			best = e
	return best


func _count_kind(kind: String) -> int:
	var n := 0
	for e in main.enemies:
		if is_instance_valid(e) and not e.dead and e.kind == kind:
			n += 1
	return n


func _nearest_pickup_pos():
	var best = Vector3.ZERO
	var best_d := 1e9
	for p in main.pickups:
		if p.node == null or not is_instance_valid(p.node):
			continue
		var d: float = Vector2(p.node.position.x - main.hero.position.x, p.node.position.z - main.hero.position.z).length()
		if d < best_d:
			best_d = d
			best = p.node.position
	if best_d > 1e8:
		return null
	return best


func _snap_enemies() -> Array:
	var out: Array = []
	for e in main.enemies:
		if is_instance_valid(e) and not e.dead:
			out.append([e, e.hp])
	return out


func _snap_hurt(snap: Array) -> bool:
	for pair in snap:
		var e = pair[0]
		if not is_instance_valid(e) or e.dead or e.hp < float(pair[1]) - 0.5:
			return true
	return false


func _upgrade_sig(h, id: String) -> float:
	match id:
		"sword_heart":
			return h.qi_mult
		"wind_step":
			return h.move_speed
		"body_temper":
			return h.hp_max
		"gather_qi":
			return h.xp_gain
		"spring":
			return h.regen
		"qi_flow":
			return float(h.atk_extra)
		"thunder_mastery":
			return h.thunder_cd * 100.0 + h.thunder_radius
		"thunder_chain":
			return float(h.thunder_chains) + h.thunder_dmg
		"sword_expand":
			return float(h.swords_count)
		"sword_devour":
			return h.swords_mult
		"wind_breath":
			return h.dash_cd
		"thorns":
			return h.thorns
		"wind_strike":
			return h.dash_dmg
		"thunder_punish":
			return float(h.thunder_punish)
		"golden_bell":
			return h.shield_max
		"starfall":
			return 1.0 if h.meteor_every > 0.0 else 0.0
		"killing_intent":
			return float(h.kill_max)
		"void_sword":
			return float(h.atk_pierce) * 100.0 + h.atk_size
	return -99999.0


func _clear_drafts(max_wait: float = 6.0) -> int:
	var picked := 0
	var t0 := Time.get_ticks_msec()
	while main.state == "draft" and Time.get_ticks_msec() - t0 < int(max_wait * 1000.0):
		main.ui.card_chosen.emit(0)
		picked += 1
		await _wait(0.1)
	return picked


func _vacuum_pickups() -> void:
	# harness helper: sweep leftover xp orbs so late level-ups cannot interrupt scripted skill checks
	for p in main.pickups:
		if p.node != null and is_instance_valid(p.node):
			p.node.queue_free()
	main.pickups.clear()


func _wait_playing(cond: Callable, timeout: float) -> bool:
	# like _wait_until, but resolves any level-up draft that opens while waiting
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		if main.state == "draft":
			await _clear_drafts()
			_vacuum_pickups()
			continue
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _cast_skill(action: String, ready: Callable, fired: Callable, aim_to = null, tries: int = 4) -> bool:
	# taps a skill key; if a level-up draft swallowed the press, resolve it and try again
	for attempt in tries:
		await _clear_drafts()
		if main.state != "playing":
			return false
		if not ready.call():
			await _wait(0.12)
			continue
		if aim_to != null:
			main.aim_override = aim_to
		await _tap_action(action, 2)
		if fired.call():
			return true
	return false


func _auto_until(cond: Callable, timeout: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		if main.state == "draft":
			await _clear_drafts()
			continue
		if cond.call():
			return true
		if main.state == "playing" and main.hero != null and not main.hero.dead:
			if main.hero.hp < 45.0:
				main.hero.hp = main.hero.hp_max
			for e in main.enemies.duplicate():
				if is_instance_valid(e) and not e.dead:
					main.damage_enemy(e, 99999.0, {"kind": "test", "hit_vfx": ""})
					break
		await process_frame
	return cond.call()


# ===========================================================================
# MAIN TEST SCRIPT
# ===========================================================================
func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	await _wait(1.5)

	# ================= MENU =================
	print("== MENU ==")
	_check(main.state == "menu", "boot_menu_state", "state=%s" % str(main.state))
	_check(main.ui != null and main.ui.menu_root.visible, "menu_visible")
	_check(main.arena != null and main.arena.get_child_count() > 30, "arena_built", "children=%d" % main.arena.get_child_count())
	_check(main.hero != null and main.hero.model != null and main.hero.anim != null, "hero_model_and_anim")
	_check(main.hero.anim.has_animation("Idle") and main.hero.anim.has_animation("Run") and main.hero.anim.has_animation("Attack") and main.hero.anim.has_animation("Cast") and main.hero.anim.has_animation("Dash") and main.hero.anim.has_animation("Hit") and main.hero.anim.has_animation("Death"), "hero_7_actions_imported")
	_check(main.hero.anim.get_animation("Idle").loop_mode == Animation.LOOP_LINEAR and main.hero.anim.get_animation("Run").loop_mode == Animation.LOOP_LINEAR, "idle_run_looping")
	# static validation of the roguelike tables
	var ids := {}
	var rarity_ok := true
	for up in main.UPGRADES:
		ids[str(up["id"])] = true
		if int(up["rarity"]) < 0 or int(up["rarity"]) > 3 or int(up["max"]) <= 0 or str(up["desc"]) == "":
			rarity_ok = false
	_check(main.UPGRADES.size() == 18 and ids.size() == 18, "upgrades_18_unique", "n=%d" % main.UPGRADES.size())
	_check(rarity_ok and main.RARITY.size() == 4, "upgrade_rarity_table")
	var rolled: Array = main._roll_cards(3)
	var rolled_ids := {}
	for c in rolled:
		rolled_ids[str(c["id"])] = true
	_check(rolled.size() == 3 and rolled_ids.size() == 3, "draft_rolls_3_unique")
	_check(main.WAVES.size() == 5 and str(main.WAVES[4]["spawns"][0]) == "boss", "waves_table_boss_last")
	await _shot("01_menu")

	# ================= START =================
	print("== START ==")
	main.ui.start_btn.pressed.emit()
	await _wait(0.8)
	_check(main.state == "playing", "start_button_begins_run", "state=%s" % str(main.state))
	_check(main.hero.input_enabled, "hero_input_enabled")
	_check(main.ui.hud_root.visible and not main.ui.menu_root.visible, "hud_shown_menu_hidden")
	_check(is_equal_approx(main.hero.hp, 100.0) and is_equal_approx(main.hero.hp_max, 100.0), "hero_full_hp")
	_check(main.wave_index == 0 and main.kills == 0, "run_started_at_wave1")
	var spawned: bool = await _wait_until(func() -> bool: return main.enemies.size() >= 2, 5.0)
	_check(spawned and main.enemies[0].kind == "wolf", "wave1_spawns_wolves", "n=%d" % main.enemies.size())
	await _wait(0.3)
	await _shot("02_wave1")

	# ================= COMBAT: sword qi + movement + pickups =================
	print("== COMBAT ==")
	var px0: Vector3 = main.hero.position
	_set_action("attack", true)
	var first_shot_seen := false
	var keyboard_choice_checked := false
	var upgrade_effect_checked := false
	var t_start := Time.get_ticks_msec()
	var got_draft := false
	while Time.get_ticks_msec() - t_start < 16000:
		if main.state == "draft":
			got_draft = true
			break
		if main.state != "playing":
			break
		if main.shots.size() > 0:
			first_shot_seen = true
		var ne = _nearest_enemy()
		if ne != null:
			main.aim_override = ne.position
		var pu = _nearest_pickup_pos()
		if pu != null and main.hero.position.distance_to(pu) > 0.8:
			_steer_to(pu)
		else:
			_release_moves()
		if main.hero.hp < 38.0:
			main.hero.hp = main.hero.hp_max * 0.85
		await process_frame
	_set_action("attack", false)
	_release_moves()
	_check(first_shot_seen, "sword_qi_projectile_spawned")
	_check(main.hero.position.distance_to(px0) > 0.6, "hero_moved_with_wasd_and_collected_orbs", "moved=%.2f" % main.hero.position.distance_to(px0))
	_check(main.kills >= 1, "wolves_killed_by_sword_qi", "kills=%d" % main.kills)
	_check(main.combo >= 1 and main.max_combo >= 1, "combo_tracked", "combo=%d" % main.combo)
	_check(got_draft, "level_up_opened_draft", "state=%s level=%d kills=%d" % [str(main.state), main.hero.level, main.kills])

	if got_draft:
		await _wait(0.5)
		_check(main.state == "draft" and main.ui.draft_root.visible, "draft_overlay_visible")
		_check(main.draft_cards.size() == 3, "draft_has_3_cards", "n=%d" % main.draft_cards.size())
		var card_ok := true
		for c in main.draft_cards:
			if not (str(c["rarity_char"]) in ["凡", "灵", "玄", "天"]) or str(c["glyph"]) == "" or str(c["name"]) == "" or str(c["desc"]) == "" or not c.has("color"):
				card_ok = false
		_check(card_ok, "draft_card_fields_complete")
		_check(not main.hero.input_enabled, "draft_freezes_hero_input")
		await _shot("03_draft")
		# choose the second card with the keyboard "2"
		var key_id: String = str(main.draft_cards[1]["id"])
		var sig_before: float = _upgrade_sig(main.hero, key_id)
		await _send_key(KEY_2)
		await _wait(0.3)
		keyboard_choice_checked = main.upgrade_levels.has(key_id) and int(main.upgrade_levels[key_id]) == 1
		upgrade_effect_checked = not is_equal_approx(_upgrade_sig(main.hero, key_id), sig_before)
		_check(keyboard_choice_checked, "draft_key_2_chose_second_card", "want=%s have=%s" % [key_id, str(main.upgrade_levels.keys())])
		_check(upgrade_effect_checked, "chosen_upgrade_changed_hero_stat", "id=%s" % key_id)
		var extra: int = await _clear_drafts()
		if extra > 0:
			print("INFO  cleared %d extra pending drafts" % extra)
		await _wait(0.4)
		_check(main.state == "playing" and main.hero.input_enabled, "draft_closed_back_to_playing", "state=%s" % str(main.state))
		await _shot("04_after_draft")
	else:
		_check(false, "draft_flow_not_reached", "state=%s" % str(main.state))

	# ================= SKILLS =================
	print("== SKILLS ==")
	_vacuum_pickups()
	# ---- 天雷诀 ----
	var has_enemy: bool = await _wait_playing(func() -> bool: return _nearest_enemy() != null and main.hero.thunder_t <= 0.0, 9.0)
	_check(has_enemy, "thunder_ready_with_target")
	if has_enemy:
		_vacuum_pickups()
		var tgt = _nearest_enemy()
		var hp0: float = tgt.hp
		var cast_ok: bool = await _cast_skill("skill_thunder", func() -> bool: return main.hero.thunder_t <= 0.0, func() -> bool: return main.hero.thunder_t > 0.0, tgt.position)
		_check(cast_ok, "thunder_on_cooldown", "t=%.2f state=%s" % [main.hero.thunder_t, str(main.state)])
		_check(cast_ok and main.timers.size() >= 1, "thunder_impact_scheduled", "timers=%d" % main.timers.size())
		await _wait(0.18)
		await _shot("05_thunder_telegraph")
		await _wait(0.17)
		await _shot("05_thunder")
		await _wait(0.3)
		await _shot("05_thunder_bloom")
		await _wait(0.3)
		var thunder_hit: bool = (not is_instance_valid(tgt)) or tgt.dead or tgt.hp < hp0 - 0.5
		_check(thunder_hit, "thunder_damaged_target", "hp0=%.1f" % hp0)

	# ---- 万剑归宗 ----
	await _clear_drafts()
	_vacuum_pickups()
	var near_ok: bool = await _wait_playing(func() -> bool:
		var e = _nearest_enemy()
		return main.hero.swords_t <= 0.0 and e != null and e.position.distance_to(main.hero.position) < 4.4, 12.0)
	_check(near_ok, "swords_ready_with_enemy_in_ring")
	if near_ok:
		_vacuum_pickups()
		main.hero.hp = main.hero.hp_max
		var sw_ok: bool = await _cast_skill("skill_swords", func() -> bool: return main.hero.swords_t <= 0.0, func() -> bool: return main.hero.swords_active > 4.4 and main.hero.sword_nodes.size() == main.hero.swords_count and main.hero.sword_nodes.size() >= 8)
		_check(sw_ok, "sword_array_summoned", "n=%d count=%d active=%.2f" % [main.hero.sword_nodes.size(), main.hero.swords_count, main.hero.swords_active])
		_check(main.hero.swords_t > 0.0, "swords_on_cooldown")
		await _wait(0.3)
		await _shot("06_swords")
		var snap: Array = _snap_enemies()
		await _wait(1.2)
		if main.state == "draft":
			await _clear_drafts()
		_check(_snap_hurt(snap), "sword_array_dealt_damage")
		_check(not main.hero.sword_nodes.is_empty() or main.hero.swords_active <= 0.0, "sword_nodes_alive_during_duration")

	# ---- 御风步 ----
	_release_moves()
	_set_action("attack", false)
	await _clear_drafts()
	_vacuum_pickups()
	if main.state == "playing":
		main.aim_override = Vector3.ZERO
		main.hero.hp = main.hero.hp_max
		var d0: Vector3 = main.hero.position
		var dash_cast: bool = await _cast_skill("dash", func() -> bool: return main.hero.dash_t <= 0.0, func() -> bool: return main.hero.dash_t > 0.0 and main.hero.invuln_t > 0.1)
		_check(dash_cast, "dash_started_with_iframes", "dash_t=%.2f inv=%.2f state=%s" % [main.hero.dash_t, main.hero.invuln_t, str(main.state)])
		if dash_cast:
			var t_dash := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t_dash < 2500:
				if main.state == "draft":
					await _clear_drafts()
					_vacuum_pickups()
					continue
				if main.hero.dash_active <= 0.0 and main.hero.invuln_t <= 0.0:
					break
				await process_frame
		var dash_dist: float = main.hero.position.distance_to(d0)
		_check(dash_dist > 2.0, "dash_moved_hero", "dist=%.2f state=%s" % [dash_dist, str(main.state)])

	# ---- 金钟罩 shield + hurt_hero ----
	await _clear_drafts()
	_vacuum_pickups()
	if main.state == "playing":
		main.hero.hp = main.hero.hp_max
		main.hero.apply_upgrade("golden_bell")
		await _wait(0.1)
		_check(is_equal_approx(main.hero.shield_max, 30.0) and is_equal_approx(main.hero.shield, 30.0), "golden_bell_grants_shield")
		_check(main.ui.hud_shield_wrap.visible, "shield_row_visible_on_hud")
		await _wait_until(func() -> bool: return main.hero.invuln_t <= 0.0, 2.5)
		await _clear_drafts()
		_vacuum_pickups()
		main.hero.shield = 30.0
		main.hero.invuln_t = 0.0
		var hp_pre: float = main.hero.hp
		main.hurt_hero(10.0, main.hero.position)
		_check(is_equal_approx(main.hero.shield, 20.0) and is_equal_approx(main.hero.hp, hp_pre), "shield_absorbed_damage", "shield=%.1f hp=%.1f" % [main.hero.shield, main.hero.hp])
		await _wait(0.12)
		await _shot("07_shield_hud")
		await _wait_until(func() -> bool: return main.hero.invuln_t <= 0.0, 2.5)
		await _clear_drafts()
		_vacuum_pickups()
		# shield broken: HP must take the hit now
		main.hero.hp = main.hero.hp_max
		main.hero.shield = 0.0
		main.hero.shield_t = 999.0
		main.hero.invuln_t = 0.0
		var hp_pre2: float = main.hero.hp
		main.hurt_hero(12.0, main.hero.position)
		await process_frame
		_check(main.hero.hp <= hp_pre2 - 10.5 and main.hero.hp >= hp_pre2 - 12.01, "hp_damaged_after_shield_broken", "hp=%.2f pre=%.2f" % [main.hero.hp, hp_pre2])
		main.hero.shield_t = 0.05

	# ================= PAUSE =================
	print("== PAUSE ==")
	await _clear_drafts()
	_vacuum_pickups()
	if main.state == "playing":
		main.hero.hp = main.hero.hp_max
		await _wait(0.15)
		await _send_key(KEY_ESCAPE)
		await _wait(0.3)
		_check(main.state == "paused" and main.ui.pause_root.visible, "esc_pauses_run", "state=%s" % str(main.state))
		var rt0: float = main.run_time
		await _wait(0.35)
		_check(is_equal_approx(main.run_time, rt0), "world_frozen_while_paused", "%.2f vs %.2f" % [rt0, main.run_time])
		await _shot("08_pause")
		await _send_key(KEY_ESCAPE)
		await _wait(0.25)
		_check(main.state != "paused" and not main.ui.pause_root.visible and main.run_time > rt0, "esc_resumes_run", "state=%s" % str(main.state))
		if main.state == "draft":
			# orbs that were already flying to the hero may level it up right after resuming
			await _clear_drafts()
			_vacuum_pickups()
			await _wait(0.1)
		_check(main.state == "playing", "playing_after_resume", "state=%s" % str(main.state))

	# ================= AUTO-CLEAR WAVES 1-4 =================
	print("== WAVES ==")
	for a in ["attack", "skill_thunder", "skill_swords", "dash"]:
		_set_action(a, false)
	_release_moves()
	main.aim_override = Vector3.ZERO
	Engine.time_scale = 2.0
	var boss_timeout := 150000
	var t_wave := Time.get_ticks_msec()
	var reached_boss := false
	while Time.get_ticks_msec() - t_wave < boss_timeout:
		if main.state == "draft":
			await _clear_drafts()
			continue
		if main.state != "playing":
			break
		if main.wave_index >= 4 and main.boss != null and is_instance_valid(main.boss):
			reached_boss = true
			break
		if main.hero.hp < 45.0:
			main.hero.hp = main.hero.hp_max
		for e in main.enemies.duplicate():
			if is_instance_valid(e) and not e.dead:
				main.damage_enemy(e, 99999.0, {"kind": "test", "hit_vfx": ""})
				break
		await process_frame
	Engine.time_scale = 1.0
	_check(reached_boss, "auto_cleared_four_waves_and_reached_boss", "wave=%d kills=%d state=%s" % [main.wave_index, main.kills, str(main.state)])
	await _clear_drafts()
	_check(main.wave_index == 4 and main.boss != null, "wave5_is_boss_wave")
	_check(Array(main.upgrade_levels.values()).size() >= 1, "upgrades_accumulated_in_run", "levels=%s" % str(main.upgrade_levels))

	# ================= BOSS =================
	print("== BOSS ==")
	var b = main.boss
	if b != null and is_instance_valid(b):
		await _wait(0.4)
		_check(b.kind == "boss" and b.display_name == "墨甲妖将" and b.is_boss, "boss_instance_is_ink_general")
		_check(b.hp_max >= 680.0, "boss_hp_scaled", "hp_max=%.0f" % b.hp_max)
		_check(main.ui.hud_boss_box.visible and main.ui.hud_boss_name.text == "墨甲妖将", "boss_hud_visible")
		_check(main.ui.hud_boss_phase.text.contains("第一形态"), "boss_hud_phase1_text", main.ui.hud_boss_phase.text)
		main.hero.hp = main.hero.hp_max
		main.aim_override = b.position
		# wait for the boss to perform an attack so the opening telegraph is on screen
		var acted: bool = await _wait_until(func() -> bool:
			if main.state == "draft":
				return false
			return b.state == "slam_tel" or b.state == "charge" or b.state == "windup", 7.0)
		if acted and b.state == "slam_tel":
			await _wait(0.5)
		await _shot("09_boss")
		b = main.boss
		main.hero.hp = main.hero.hp_max
		# --- phase 1: summon ghosts below 67% hp ---
		await _wait_until(func() -> bool: return b.state == "chase" or b.state == "recover", 5.0)
		await _wait_until(func() -> bool: return b.state == "chase", 4.0)
		var wisps0: int = _count_kind("wisp")
		b.hp = b.hp_max * 0.60
		main.damage_enemy(b, 10.0, {"kind": "test", "hit_vfx": ""})
		main.hero.hp = main.hero.hp_max
		var p1_trig: bool = await _wait_until(func() -> bool: return b.summon_flags[0], 3.0)
		_check(p1_trig, "boss_phase1_summon_triggered_below_67pct")
		var p1_sum: bool = await _wait_until(func() -> bool: return _count_kind("wisp") > wisps0, 4.0)
		_check(p1_sum, "boss_summoned_wisps", "before=%d after=%d" % [wisps0, _count_kind("wisp")])
		_check(b.phase == 1, "boss_still_phase1_after_first_summon")
		# --- phase 2: enrage below 34% hp ---
		main.hero.hp = main.hero.hp_max
		await _wait_until(func() -> bool: return b.state == "chase", 5.0)
		b.hp = b.hp_max * 0.30
		main.damage_enemy(b, 10.0, {"kind": "test", "hit_vfx": ""})
		var p2_trig: bool = await _wait_until(func() -> bool: return b.phase == 2, 3.0)
		_check(p2_trig, "boss_phase2_enrage_below_34pct")
		await _wait(0.25)
		_check(main.ui.hud_boss_phase.text.contains("狂怒"), "boss_hud_phase2_text", main.ui.hud_boss_phase.text)
		var boss_hp_ratio: float = main.ui.hud_boss_fill.anchor_right
		_check(boss_hp_ratio < 0.4 and boss_hp_ratio > 0.2, "boss_hp_bar_ratio_tracks_hp", "ratio=%.2f" % boss_hp_ratio)
		main.hero.hp = main.hero.hp_max
		main.aim_override = b.position
		await _shot("10_boss_phase2")
		# --- slay the boss ---
		main.hero.hp = main.hero.hp_max
		await _clear_drafts()
		main.damage_enemy(b, 99999.0, {"kind": "test", "hit_vfx": ""})
		await _wait(0.15)
		_check(main.state == "ending" and main.boss == null, "boss_death_starts_victory_ending", "state=%s" % str(main.state))
		await _wait(0.35)
		await _shot("11_boss_death")
		var res_ok: bool = await _wait_until(func() -> bool: return main.state == "result", 5.0)
		_check(res_ok, "ending_moves_to_result", "state=%s" % str(main.state))
	else:
		_check(false, "boss_missing_after_wave5")

	# ================= VICTORY RESULT =================
	print("== RESULT (WIN) ==")
	await _wait(0.2)
	_check(main.ui.result_root.visible and main.ui.result_title.text == "渡劫成功", "win_result_panel", main.ui.result_title.text)
	_check(main.ui.result_rating.text == "天仙", "win_full_hp_rating_tiansian", main.ui.result_rating.text)
	_check(int(main.best["best_stars"]) == 3 and int(main.best["runs"]) == 1 and float(main.best["best_time"]) > 0.0, "win_updates_best_and_runs", str(main.best))
	_check(main.ui.result_best.text.contains("新纪录") or main.ui.result_best.text.contains("山门志"), "win_best_caption", main.ui.result_best.text)
	await _wait(1.5)
	_check(main.ui.result_stars.filled == 3, "result_star_row_lit_3", "filled=%d" % main.ui.result_stars.filled)
	_check(not main.ui.hud_root.visible, "hud_hidden_on_result")
	await _shot("12_result_win")
	# save file on disk
	var cf := ConfigFile.new()
	var cf_err: int = cf.load(main.save_path)
	_check(cf_err == OK and int(cf.get_value("best", "stars", -1)) == 3 and int(cf.get_value("best", "runs", -1)) == 1, "save_file_persisted", "path=%s err=%d" % [main.save_path, cf_err])

	# ================= RETRY -> DEFEAT -> MENU =================
	print("== RETRY / DEFEAT / MENU ==")
	main.ui.restart_pressed.emit()
	await _wait(0.6)
	_check(main.state == "playing" and not main.ui.result_root.visible and main.ui.hud_root.visible, "retry_starts_new_run", "state=%s" % str(main.state))
	_check(is_equal_approx(main.hero.hp, main.hero.hp_max) and is_equal_approx(main.hero.shield_max, 0.0) and main.upgrade_levels.is_empty() and main.kills == 0 and main.wave_index == 0, "retry_reset_hero_stats_and_progress")
	var respawn_ok: bool = await _wait_until(func() -> bool: return main.enemies.size() >= 1, 4.0)
	_check(respawn_ok, "retry_spawns_wave1_again")
	main.hero.take_damage(99999.0)
	await _wait(0.3)
	_check(main.state == "dying" and main.hero.dead, "fatal_damage_starts_dying", "state=%s" % str(main.state))
	await _wait(0.45)
	await _shot("13_dying")
	var lose_ok: bool = await _wait_until(func() -> bool: return main.state == "result", 5.0)
	_check(lose_ok, "dying_moves_to_result", "state=%s" % str(main.state))
	await _wait(0.2)
	_check(main.ui.result_title.text == "身陨道消" and main.ui.result_rating.text == "凡夫", "lose_result_text", "%s / %s" % [main.ui.result_title.text, main.ui.result_rating.text])
	_check(int(main.best["runs"]) == 2 and int(main.best["best_stars"]) == 3, "lose_keeps_best_stars_and_counts_run", str(main.best))
	await _wait(1.3)
	_check(main.ui.result_stars.filled == 0, "lose_zero_stars", "filled=%d" % main.ui.result_stars.filled)
	await _shot("14_result_lose")
	main.ui.menu_pressed.emit()
	await _wait(0.9)
	_check(main.state == "menu" and main.ui.menu_root.visible and not main.ui.hud_root.visible, "back_to_menu", "state=%s" % str(main.state))
	_check(int(main.best["best_level"]) >= 2 and main.ui.menu_best_label.text.contains("最高境界") and main.ui.menu_best_stars.filled == 3, "menu_shows_best_record", main.ui.menu_best_label.text)
	await _shot("15_menu_after")

	_finish()
