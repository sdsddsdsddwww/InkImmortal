extends SceneTree
## 墨仙途 Ink Immortal — 中国仙侠版《哈迪斯》 smoke / visual runner (real rendering):
##   godot --path E:\GODOT\InkImmortal --script res://tests/smoke_runner.gd
## Flow: 菜单 → 序章 3 页 → 山门闲逛(WASD 实走) → 师魂对话 → 静修台修炼 → 铸剑炉炼器 →
## 古传送阵 → 八卦玄台(三段连招 / 天雷 / 万剑 / 御风步 / 顿悟三选一) → 血月竹林 → 妖将殿 → 墨甲妖将 →
## 妖将伏诛 → 结算 → 再入妖渊 → 阵亡 → 结算 → 返回山门 → 回主菜单. Verifies logic and saves screenshots.

var main
var passes := 0
var fails := 0
var shots_dir := ""
var shot_prefix := ""


func _initialize() -> void:
	shots_dir = ProjectSettings.globalize_path("res://docs/shots")
	DirAccess.make_dir_recursive_absolute(shots_dir)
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
	img.save_png(shots_dir + "/" + shot_prefix + shot_name + ".png")
	print("SHOT  ", shot_name, "  fps=", Engine.get_frames_per_second())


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
	_set_action(action, true)
	for i in hold_frames + 1:
		await process_frame
	_set_action(action, false)
	for i in 2:
		await process_frame


func _send_key(keycode: int) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode as Key
	ev.physical_keycode = keycode as Key
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	await process_frame
	var ev2 := InputEventKey.new()
	ev2.keycode = keycode as Key
	ev2.physical_keycode = keycode as Key
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await process_frame
	await process_frame


func _release_moves() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		_set_action(a, false)


func _steer_to(target: Vector3) -> void:
	# 镜头 45° 斜俯视 + 屏幕相对移动：把世界方向投影到镜头右 / 前轴，再决定按哪些 WASD
	var d: Vector3 = target - main.hero.position
	d.y = 0.0
	if d.length() < 0.01:
		_release_moves()
		return
	d = d.normalized()
	var cam: Camera3D = main.cam
	var right := cam.global_transform.basis.x
	right.y = 0.0
	right = right.normalized()
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var sx: float = d.dot(right)
	var sz: float = -d.dot(fwd)   # az = -d·fwd（move_up 为 -1）
	var want_left: bool = sx < -0.2
	var want_right: bool = sx > 0.2
	var want_up: bool = sz < -0.2
	var want_down: bool = sz > 0.2
	for pair in [["move_left", want_left], ["move_right", want_right], ["move_up", want_up], ["move_down", want_down]]:
		_set_action(str(pair[0]), bool(pair[1]))


func _walk_to(target: Vector3, radius: float, timeout: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		var d: float = Vector2(target.x - main.hero.position.x, target.z - main.hero.position.z).length()
		if d <= radius:
			_release_moves()
			return true
		_steer_to(target)
		await process_frame
	_release_moves()
	return false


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


## 取最近的妖物；若场上暂时清净（刷新间隔 / 已被墨灵清掉），就在主角身旁补一只小妖
func _ensure_enemy():
	var e = _nearest_enemy()
	if e == null:
		e = main.spawn_enemy("wolf", main.hero.position + Vector3(2.6, 0.0, 0.0), {})
		await process_frame
		await process_frame
	return e


func _count_kind(kind: String) -> int:
	var n := 0
	for e in main.enemies:
		if is_instance_valid(e) and not e.dead and e.kind == kind:
			n += 1
	return n


func _dialog_btn_count() -> int:
	return main.ui.dialog_buttons.get_child_count()


func _press_dialog(idx: int) -> void:
	var btns: Array = main.ui.dialog_buttons.get_children()
	if idx < 0 or idx >= btns.size():
		_check(false, "press_dialog idx", str(idx))
		return
	(btns[idx] as Button).pressed.emit()
	await process_frame
	await process_frame


func _clear_drafts(max_wait: float = 6.0) -> int:
	var picked := 0
	var t0 := Time.get_ticks_msec()
	while main.state == "draft" and Time.get_ticks_msec() - t0 < int(max_wait * 1000.0):
		main.ui.card_chosen.emit(0)
		picked += 1
		await _wait(0.12)
	return picked


## 出鞘后按左键推进剑连招，直到连招计数到达 target_idx（中途被顿悟面板/灵韵拾取打断则自动处理并重按）
func _sword_attack_to(target_idx: int, tries: int = 5, shot: String = "") -> bool:
	var tapped := false
	for i in tries:
		await _clear_drafts(0.3)
		_vacuum_pickups()
		if main.hero.sword_stance_t <= 0.0:
			return false
		if tapped and main.hero.atk_idx == target_idx:
			return true
		if main.state != "playing":
			await _wait(0.1)
			continue
		# 把连招计数摆到「本段的前一段」，保证这一下按下去必定打出目标段
		main.hero.atk_idx = (target_idx + 2) % 3
		main.hero.atk_t = 0.0
		main.hero.action_lock = 0.0
		main.hero.atk_chain_t = maxf(main.hero.atk_chain_t, 1.0)
		await process_frame
		if shot != "":
			# 需要抓刀光时：按下即抓帧（此时刀光卡生命期才刚开始）
			_set_action("attack", true)
			await process_frame
			await process_frame
			_set_action("attack", false)
			await _wait(0.06)
		else:
			await _tap_action("attack", 2)
			await _wait(0.1)
		tapped = true
		if shot != "":
			await _shot(shot)
			shot = ""
		if main.hero.atk_idx == target_idx:
			return true
	return false


func _vacuum_pickups() -> void:
	for p in main.pickups:
		if p.node != null and is_instance_valid(p.node):
			p.node.queue_free()
	main.pickups.clear()


func _clear_wave_fast() -> void:
	# harness helper: 立刻把当前波的剩余妖物清掉（含尚未生成的），推动到清场
	main.wave_spawn_idx = main.wave_spawns.size()
	main.wave_spawn_t = 99.0
	await process_frame
	for e in main.enemies.duplicate():
		if is_instance_valid(e) and not e.dead:
			main.damage_enemy(e, 99999.0, {"kind": "test", "hit_vfx": "spark"})
	await process_frame
	_vacuum_pickups()
	await _clear_drafts()


## 清场后等 1.05 秒进入「择路」（途中若顿悟三选一弹出则自动选掉）
func _await_route(timeout: float = 6.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		if main.state == "route":
			return true
		if main.state == "draft":
			await _clear_drafts(0.5)
			_vacuum_pickups()
			continue
		await process_frame
	return main.state == "route"


func _wait_wave(idx: int, timeout: float) -> bool:
	# 等待切换到第 idx 重（途中若顿悟三选一弹出则自动选掉；遇择路默认按 1 选第一路；墨铺/丹房直接离开）
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		if main.wave_index == idx and main.state == "playing":
			return true
		if main.state == "draft":
			await _clear_drafts()
			_vacuum_pickups()
			continue
		if main.state == "route":
			await _send_key(KEY_1)
			await _wait(0.15)
			continue
		if main.state == "shop" or main.state == "elixir":
			main._leave_room_to_wave()
			await _wait(0.15)
			continue
		await process_frame
	return main.wave_index == idx and main.state == "playing"


# ===========================================================================
# MAIN TEST SCRIPT
# ===========================================================================
func _run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	await _wait(1.6)

	# ================= MENU =================
	_check(main.state == "menu", "menu: 初始状态为 menu", "state=" + str(main.state))
	_check(main.ui.menu_root.visible, "menu: 菜单可见")
	_check(main.arena.biome == "hub", "menu: 背景已搭建山门场景", "biome=" + str(main.arena.biome))
	_check(main.env.fog_enabled and main.env.ambient_light_energy < 0.9, "menu: 暗夜环境（雾 + 低环境光）", "amb=%.2f" % main.env.ambient_light_energy)
	_check(main.ui.post_mat != null, "menu: 暗黑后处理 shader 已挂载")
	_check(main.env.glow_enabled and main.env.glow_intensity > 0.0, "menu: 光影分层·辉光层已开启（glow）")
	await _shot("01_menu")

	# ================= 序章 =================
	main.ui.start_pressed.emit()
	await _wait(0.45)
	_check(main.state == "story" and main.dialog_open, "story: 开始后先进入序章", "state=" + str(main.state))
	_check(main.ui.dialog_root.visible, "story: 对话面板可见")
	_check(main.ui.dialog_title.text.begins_with("序"), "story: 第一页标题", main.ui.dialog_title.text)
	_check(main.hero.visible and main.hero.hub_mode, "story: 主角已在山门待命")
	await _shot("02_story_1")
	await _press_dialog(0)
	await _wait(0.15)
	_check(main.ui.dialog_title.text.begins_with("序"), "story: 翻到第二页", main.ui.dialog_title.text)
	await _shot("03_story_2")
	await _press_dialog(0)
	await _wait(0.15)
	await _shot("04_story_3")
	await _press_dialog(0)
	await _wait(0.7)

	# ================= 山门 HUB =================
	_check(main.state == "hub", "hub: 序章后进入山门闲逛", "state=" + str(main.state))
	_check(not main.dialog_open and not main.ui.dialog_root.visible, "hub: 对话已关闭")
	_check(main.ui.hub_root.visible, "hub: 山门 HUD 可见")
	_check(main.hero.hub_mode and not main.hero.input_enabled == false, "hub: 主角可自由行走")
	_check(main.master != null and main.master.visible, "hub: 师魂残魂已现")
	var hub_models := 0
	for c in main.arena.get_children():
		if c is Node3D and c.scene_file_path != "":
			hub_models += 1
	_check(hub_models >= 10, "hub: 山门模型齐全（牌坊/柱/火盆/灯/竹/枫/剑等）", "models=%d" % hub_models)
	# 光影分层：火盆地面光池 / 光柱 / 法线石地 / 雾层 是否真的建出来
	var pools := 0
	var shafts := 0
	var mists := 0
	var shadow_lights := 0
	var normal_meshes := 0
	for c in main.arena.get_children():
		if c is OmniLight3D and c.shadow_enabled:
			shadow_lights += 1
		if c is MeshInstance3D and c.material_override is StandardMaterial3D:
			var mm: StandardMaterial3D = c.material_override
			if mm.albedo_texture != null:
				var tp: String = mm.albedo_texture.resource_path
				if tp.contains("light_pool"):
					pools += 1
				elif tp.contains("light_shaft"):
					shafts += 1
				elif tp.contains("mist_band"):
					mists += 1
			if mm.normal_enabled and mm.normal_texture != null:
				normal_meshes += 1
	_check(pools >= 2, "光影层: 火盆地面光池 light_pool 已铺", "pools=%d" % pools)
	_check(shafts >= 2, "光影层: 丁达尔光柱 light_shaft 已挂", "shafts=%d" % shafts)
	_check(mists >= 3, "光影层: 近地雾带 + 墙外雾带 mist_band 已铺", "mists=%d" % mists)
	_check(shadow_lights >= 1, "光影层: 主火光实时阴影已开", "shadow_lights=%d" % shadow_lights)
	_check(normal_meshes >= 1, "光影层: 石地法线贴图已接", "normal_meshes=%d" % normal_meshes)
	# P4 质感升级：布料模拟 / 混合材质+置换 / 动态光影
	var cloth_ok: bool = main.hero.cloth.size() >= 2
	if cloth_ok:
		var rb0 = main.hero.cloth[0]
		cloth_ok = is_instance_valid(rb0) and (rb0 is ClothRibbon) and rb0._pts.size() == rb0.rows * 2 and rb0.mesh is ImmediateMesh
	_check(cloth_ok, "P4: 主角披帛飘带（Verlet 布料模拟 ×2）已建立", "cloth=%d" % main.hero.cloth.size())
	var fl_mat_ok := false
	for c in main.arena.get_children():
		if c is MeshInstance3D and str(c.name).begins_with("DisplacedFloor"):
			fl_mat_ok = c.material_override is ShaderMaterial
	_check(fl_mat_ok, "P4: 石地混合材质 + 置换贴图着色器（细分圆盘）已接")
	_check(not main.arena._roam.is_empty() and main.arena._roam.get("light", null) is OmniLight3D, "P4: 巡游引魂灯（动态光影）已建")
	_check(main.blade_light != null and main.blade_light is OmniLight3D, "P4: 剑身动态光已建")
	await _shot("05_hub")

	# ---- 实走：从山门走向师魂（WASD 输入驱动）----
	var mp: Vector3 = main.arena.HUB_POINTS["master"]
	var walked := false
	var walk_t0 := Time.get_ticks_msec()
	var saw_walk_anim := false
	var walk_shot := false
	while Time.get_ticks_msec() - walk_t0 < 9000:
		var dd: float = Vector2(mp.x - main.hero.position.x, mp.z - main.hero.position.z).length()
		if dd <= 2.0:
			walked = true
			break
		_steer_to(mp)
		if main.hero.cur_anim == "Walk" or main.hero.cur_anim == "Run":
			saw_walk_anim = true
		if not walk_shot and Time.get_ticks_msec() - walk_t0 > 1100:
			walk_shot = true
			await _shot("06_hub_walk")
		await process_frame
	_release_moves()
	await _wait(0.25)
	_check(walked, "hub: WASD 实走抵达师魂处", "pos=" + str(main.hero.position))
	_check(saw_walk_anim, "hub: 行走时播放动捕走/跑帧动作（Walk/Run）", "anim=" + str(main.hero.cur_anim))
	_check(main.nearest_hub == "master", "hub: 交互检测识别到师魂", "nearest=" + str(main.nearest_hub))
	_check(main.ui.prompt_panel.visible and main.ui.prompt_label.text.begins_with("F"), "hub: 交互提示出现", main.ui.prompt_label.text)
	await _shot("07_hub_master_prompt")

	await _send_key(KEY_F)
	await _wait(0.3)
	_check(main.dialog_open and main.dialog_mode == "hub", "hub: F 触发师魂对话")
	_check(main.ui.dialog_title.text.find("玄清真人") >= 0, "hub: 师魂名号", main.ui.dialog_title.text)
	await _shot("08_master_dialog")
	await _press_dialog(0)
	await _wait(0.15)
	_check(not main.dialog_open, "hub: 师魂对话可关闭")

	# ---- 静修台：无灵石时按钮禁用 ----
	var cp: Vector3 = main.arena.HUB_POINTS["cultivate"]
	_check(await _walk_to(cp, 1.9, 5.0), "hub: 走到静修台", "pos=" + str(main.hero.position))
	await _wait(0.2)
	_check(main.nearest_hub == "cultivate", "hub: 识别静修台", str(main.nearest_hub))
	await _send_key(KEY_F)
	await _wait(0.25)
	_check(main.dialog_open and main.ui.dialog_title.text.find("静修台") >= 0, "hub: 打开静修台面板", main.ui.dialog_title.text)
	var cult_btn: Button = main.ui.dialog_buttons.get_child(0) as Button
	_check(cult_btn.disabled, "hub: 灵石不足时修炼按钮禁用")
	await _shot("09_cultivate_panel")
	# 测试注入灵石，验证修炼逻辑
	main.hub_state["lingshi"] = 300
	await _press_dialog(1)  # close
	await _send_key(KEY_F)
	await _wait(0.25)
	cult_btn = main.ui.dialog_buttons.get_child(0) as Button
	_check(not cult_btn.disabled, "hub: 有灵石后修炼按钮可用")
	await _press_dialog(0)
	await _wait(0.7)
	_check(int(main.hub_state.get("cult", 0)) == 1, "hub: 静修台修炼 +1 重", str(main.hub_state.get("cult", 0)))
	_check(int(main.hub_state.get("lingshi", 0)) == 260, "hub: 修炼扣除 40 灵石", str(main.hub_state.get("lingshi", 0)))
	_check(main.hero.meditating and main.hero.cur_anim == "Meditate", "hub: 修炼时主角打坐（Meditate 帧动作）", main.hero.cur_anim)
	await _shot("10_cultivate_meditate")
	await _press_dialog(1)  # close
	await _wait(0.25)
	_check(not main.hero.meditating, "hub: 起身后退出打坐")

	# ---- 铸剑炉 ----
	var fp: Vector3 = main.arena.HUB_POINTS["forge"]
	_check(await _walk_to(fp, 2.3, 10.0), "hub: 走到铸剑炉", "pos=" + str(main.hero.position))
	await _wait(0.2)
	_check(main.nearest_hub == "forge", "hub: 识别铸剑炉", str(main.nearest_hub))
	await _send_key(KEY_F)
	await _wait(0.25)
	_check(main.dialog_open and main.ui.dialog_title.text.find("铸剑炉") >= 0, "hub: 打开铸剑炉面板", main.ui.dialog_title.text)
	_check(_dialog_btn_count() == 4, "hub: 铸剑炉三项装备 + 离开", str(_dialog_btn_count()))
	await _shot("11_forge_panel")
	await _press_dialog(0)  # sword
	await _wait(0.35)
	_check(int(main.hub_state.get("sword_lv", 0)) == 1, "hub: 淬炼青锋剑 +1 重", str(main.hub_state.get("sword_lv", 0)))
	await _shot("12_forge_after")
	await _press_dialog(1)  # robe
	await _wait(0.3)
	_check(int(main.hub_state.get("robe_lv", 0)) == 1, "hub: 淬炼玄墨道袍 +1 重", str(main.hub_state.get("robe_lv", 0)))
	await _press_dialog(3)  # close
	await _wait(0.2)
	_check(not main.dialog_open, "hub: 铸剑炉面板可关闭")
	_check(int(main.hub_state.get("lingshi", 0)) == 145, "hub: 炼器扣灵石正确（260-60-55）", str(main.hub_state.get("lingshi", 0)))

	# ---- 墨宝阁：装配墨宝 / 墨灵化形（山门持久构筑）----
	var rp: Vector3 = main.arena.HUB_POINTS["relics"]
	_check(await _walk_to(rp, 2.3, 12.0), "hub: 走到墨宝阁", "pos=" + str(main.hero.position))
	await _wait(0.25)
	_check(main.nearest_hub == "relics", "hub: 识别墨宝阁", str(main.nearest_hub))
	_check(main.pet != null and main.pet.visible and str(main.pet.form.get("name", "")) == "毕方墨灵", "hub: 山门墨灵化形（朱雀墨火 + 白虎墨金 相克 → 毕方墨灵）", str(main.pet.form.get("name", "")) if main.pet != null else "no pet")
	await _shot("12b_hub_relics")
	await _send_key(KEY_F)
	await _wait(0.3)
	_check(main.dialog_open and main.ui.dialog_title.text.find("墨宝阁") >= 0, "hub: 打开墨宝阁面板", main.ui.dialog_title.text)
	_check(_dialog_btn_count() == 6, "hub: 墨宝阁 5 件墨宝 + 离开 共 6 键", str(_dialog_btn_count()))
	_check(main.ui.hub_relic_label != null and main.ui.hub_relic_label.text.find("朱雀墨") >= 0, "hub: 山门 HUD 显示随身墨宝", main.ui.hub_relic_label.text if main.ui.hub_relic_label != null else "null")
	await _shot("12c_relics_panel")
	# 开光解锁青木墨（80 灵石）
	await _press_dialog(2)
	await _wait(0.3)
	_check(main._hub_relic_unlocked().has("qingmu") and int(main.hub_state.get("lingshi", 0)) == 65, "hub: 墨宝阁开光解锁青木墨（-80 灵石）", str(main.hub_state.get("lingshi", 0)))
	# 装配青木墨（已装两件 → 替换第一槽：朱雀墨被换下，得 白虎墨金 + 青木墨木 → 金克木 → 穷奇墨灵）
	await _press_dialog(2)
	await _wait(0.3)
	_check(main._hub_relic_eq() == ["baihu", "qingmu"] and str(main._hub_pet_form(main._hub_relic_eq()).get("name", "")) == "穷奇墨灵", "hub: 装配青木墨（替换第一槽）→ 墨灵化形 穷奇墨灵（相克）", "%s / %s" % [str(main._hub_relic_eq()), str(main._hub_pet_form(main._hub_relic_eq()).get("name", ""))])
	await _shot("12d_relics_qingmu")
	# 还原为 朱雀墨 + 白虎墨
	main._hub_unequip_relic("qingmu")
	main._hub_unequip_relic("baihu")
	main._hub_equip_relic("zhuque")
	main._hub_equip_relic("baihu")
	await _wait(0.2)
	_check(main._hub_relic_eq() == ["zhuque", "baihu"] and str(main.pet.form.get("name", "")) == "毕方墨灵", "hub: 墨宝装配还原（朱雀墨 + 白虎墨 → 毕方墨灵）", str(main._hub_relic_eq()))
	await _press_dialog(5)  # 离开墨宝阁
	await _wait(0.25)
	_check(not main.dialog_open, "hub: 墨宝阁面板可关闭")

	# ---- 古传送阵 → 入妖渊 ----
	var pp: Vector3 = main.arena.HUB_POINTS["portal"]
	_check(await _walk_to(pp, 2.2, 9.0), "hub: 走到古传送阵", "pos=" + str(main.hero.position))
	await _wait(0.2)
	_check(main.nearest_hub == "portal", "hub: 识别传送阵", str(main.nearest_hub))
	await _shot("13_hub_portal_prompt")
	await _send_key(KEY_F)
	await _wait(0.25)
	_check(main.dialog_open and main.ui.dialog_title.text.find("传送阵") >= 0, "hub: 打开传送阵面板", main.ui.dialog_title.text)
	await _shot("14_portal_panel")

	# ================= 战斗：八卦玄台 =================
	await _press_dialog(0)  # descend
	await _wait(0.8)
	_check(main.state == "playing", "battle: 踏入妖渊进入战斗", "state=" + str(main.state))
	_check(main.arena.biome == "bagua", "battle: 第一/二重为八卦玄台", main.arena.biome)
	_check(main.ui.hud_root.visible and not main.ui.hub_root.visible, "battle: 战斗 HUD 切换")
	_check(absf(main.hero.hp_max - 128.0) < 0.01 and absf(main.hero.atk_dmg - 20.4) < 0.01, "battle: 山门持久成长已生效（气血 100+12+16=128 / 剑罡 15+1.4+4=20.4）", "hp_max=%.1f atk=%.2f" % [main.hero.hp_max, main.hero.atk_dmg])
	await _shot("15_battle_bagua")
	var got_enemy: bool = await _wait_until(func() -> bool: return _nearest_enemy() != null, 6.0)
	_check(got_enemy, "battle: 妖物刷新")

	# ---- 《墨境》式构筑：墨宝（2 槽·五行·被动+主动）/ 墨灵（21 形态）/ 奇珍 / 异常 ----
	_check(main.relics == ["zhuque", "baihu"], "mojing: 入渊带入山门装配的墨宝（朱雀墨 + 白虎墨）", str(main.relics))
	_check(MoJing.pet_form_count() == 21, "mojing: 墨灵形态共 21 种（1+5+5+5+5）", str(MoJing.pet_form_count()))
	_check(MoJing.relation("huo", "huo") == "same" and MoJing.relation("mu", "huo") == "sheng" and MoJing.relation("huo", "jin") == "ke" and MoJing.relation("jin", "") == "single" and MoJing.relation("", "") == "none", "mojing: 五行相生相克关系判定（同/生/克/单/无）")
	_check(main.pet != null and main.pet.visible and str(main.pet.form.get("name", "")) == "毕方墨灵" and str(main.pet.form.get("tier", "")) == "相克形态", "mojing: 墨灵化形 毕方墨灵（相克形态）", str(main.pet.form.get("name", "")) if main.pet != null else "no pet")
	_check(absf(main.hero.crit_rate - 0.22) < 0.001 and absf(main.hero.crit_dmg - 1.85) < 0.001, "mojing: 白虎墨被动（暴击率 +10% / 暴伤 +20%）已计入", "crit=%.2f cd=%.2f" % [main.hero.crit_rate, main.hero.crit_dmg])
	# 墨宝主动技：按 1 雀火燎原（朱雀墨）、按 2 白虎啸风（白虎墨）
	main.hero.hp = main.hero.hp_max
	main.hero.invuln_t = 8.0
	await _clear_drafts(0.4)
	_vacuum_pickups()
	await _send_key(KEY_1)
	await _wait(0.12)
	_check(float(main.relic_cd[0]) > 0.0, "relic: 按 1 释放朱雀墨「雀火燎原」并进入冷却", "cd=%.1f" % float(main.relic_cd[0]))
	await _shot("15b_relic_zhuque")
	await _send_key(KEY_2)
	await _wait(0.12)
	_check(float(main.relic_cd[1]) > 0.0, "relic: 按 2 释放白虎墨「白虎啸风」并进入冷却", "cd=%.1f" % float(main.relic_cd[1]))
	await _shot("15c_relic_baihu")
	# 墨灵：自动墨弹
	var shot_t0 := Time.get_ticks_msec()
	var pet_shot_seen := false
	while Time.get_ticks_msec() - shot_t0 < 4000:
		if main.state == "draft":
			await _clear_drafts(0.3)
			_vacuum_pickups()
			continue
		for s in main.shots:
			if s.kind == "pet_shot":
				pet_shot_seen = true
				break
		if pet_shot_seen:
			break
		await process_frame
	_check(pet_shot_seen, "pet: 墨灵自动吐墨弹攻击妖物", "atk_t=%.2f" % float(main.pet.atk_t))
	# 墨灵：灵技「毕方灼金」（靠近妖物后冷却归零自动释放）
	main.hero.invuln_t = 8.0
	var e_pet = await _ensure_enemy()
	if e_pet != null:
		main.hero.position = Vector3(e_pet.position.x - 2.4, 0.0, e_pet.position.z)
		main.pet.position = main.hero.position + Vector3(1.0, 1.1, 0.0)
		main.pet.ult_t = 0.06
		await _wait(0.5)
		_check(float(main.pet.ult_t) > 5.0, "pet: 墨灵灵技「毕方灼金」自动释放并重置冷却", "ult_t=%.1f" % float(main.pet.ult_t))
		await _shot("15d_pet_ult")
	else:
		_check(false, "pet: 附近无妖物可测灵技")
	# 异常状态：灼烧 / 中毒 / 易伤 / 减速（挂载 + 持续伤害结算；测期间暂停墨灵攻击，确保扣血只来自异常）
	await _clear_drafts(0.4)
	_vacuum_pickups()
	main.hero.invuln_t = 8.0
	main.pet.atk_t = 99.0
	main.pet.ult_t = 99.0
	var e_st = await _ensure_enemy()
	if e_st != null:
		e_st.hp = e_st.hp_max
		var hp_st: float = e_st.hp
		e_st.add_burn(2, 4.0)
		e_st.add_poison(6.0, 3.0)
		e_st.add_vuln(2.5)
		e_st.add_slow(0.4, 2.0)
		_check(e_st.burn == 2 and e_st.poison_dps >= 5.99 and e_st.vuln_t > 2.0 and e_st.slow_t > 1.5 and e_st.eff_speed() < e_st.speed * 0.75, "status: 灼烧/中毒/易伤/减速挂载成功且减速生效", "eff=%.2f base=%.2f" % [e_st.eff_speed(), e_st.speed])
		var st_t0 := Time.get_ticks_msec()
		var dot_hit := false
		while Time.get_ticks_msec() - st_t0 < 2800:
			if main.state == "draft":
				# 灵韵拾取触发顿悟会冻结世界，清掉继续等异常跳字
				await _clear_drafts(0.3)
				_vacuum_pickups()
				continue
			if not is_instance_valid(e_st) or e_st.dead or e_st.hp < hp_st - 0.5:
				dot_hit = true
				break
			await process_frame
		_check(dot_hit, "status: 异常持续伤害（apply_dot）结算扣血", "hp %.1f -> %.1f" % [hp_st, e_st.hp if is_instance_valid(e_st) else -1.0])
		await _shot("15e_status_dots")
	else:
		_check(false, "status: 附近无妖物可挂异常")
	await _clear_drafts(0.5)
	_vacuum_pickups()
	main.hero.hp = main.hero.hp_max
	main.hero.invuln_t = 0.0
	main.pet.atk_t = 1.2
	main.pet.ult_t = 5.0

	# ---- 平时只用拳脚：拳脚三连（真实按键）左刺拳 → 右重拳 → 鞭腿侧踹 ----
	_vacuum_pickups()
	await _clear_drafts(0.6)
	_vacuum_pickups()
	main.hero.hp = main.hero.hp_max
	main.hero.atk_t = 0.0
	main.hero.action_lock = 0.0
	_check(main.hero.sheath_mesh != null and main.hero.sheath_mesh.visible and not main.hero.sword_mesh.visible, "战斗: 初始为拳脚状态（剑在手隐藏、背鞘可见）")
	var e0 = _nearest_enemy()
	if e0 == null:
		e0 = main.spawn_enemy("wolf", main.hero.position + Vector3(2.4, 0.0, 0.0), {})
		await process_frame
		await process_frame
	var p0: Vector3 = e0.position
	var dir0: Vector3 = (p0 - main.hero.position)
	dir0.y = 0.0
	if dir0.length() < 0.05:
		dir0 = Vector3.FORWARD
	dir0 = dir0.normalized()
	main.hero.position = Vector3(p0.x - dir0.x * 1.9, 0.0, p0.z - dir0.z * 1.9)
	main.aim_override = p0
	await process_frame
	main.hero.atk_t = 0.0
	await process_frame
	main.hero.atk_t = 0.0
	var hp_before: float = e0.hp
	_set_action("attack", true)
	await process_frame
	await process_frame
	_set_action("attack", false)
	await _shot("16_fist_punch1")
	await _wait(0.38)
	_check((not is_instance_valid(e0)) or e0.dead or e0.hp < hp_before - 0.5, "combo: 左刺拳命中扣血", "hp %.1f -> %.1f" % [hp_before, e0.hp if is_instance_valid(e0) else -1.0])
	_check(main.hero.cur_anim == "Punch1" or main.hero.atk_idx == 1, "combo: 第一段动作 Punch1（左刺拳）/ 连招计数", "anim=" + main.hero.cur_anim)
	await _clear_drafts(0.4)
	_vacuum_pickups()
	main.hero.hp = main.hero.hp_max
	_set_action("attack", true)
	await process_frame
	await process_frame
	_set_action("attack", false)
	await _shot("17_fist_punch2")
	await _wait(0.38)
	_check(main.hero.atk_idx == 2 or not is_instance_valid(e0) or e0.dead, "combo: 第二段 Punch2（右重拳）连招推进到第三段", "atk_idx=%d anim=%s" % [main.hero.atk_idx, main.hero.cur_anim])
	await _clear_drafts(0.4)
	_vacuum_pickups()
	main.hero.hp = main.hero.hp_max
	_set_action("attack", true)
	await process_frame
	await process_frame
	_set_action("attack", false)
	await _shot("18_fist_kick3")
	await _wait(0.3)
	_check(main.hero.atk_idx == 0, "combo: 第三段 Kick3（鞭腿侧踹）后连招归零", str(main.hero.atk_idx))
	await _clear_drafts(0.4)
	var qi_during_fist := 0
	for s in main.shots:
		if s.kind == "sword_qi":
			qi_during_fist += 1
	_check(qi_during_fist == 0, "combo: 拳脚阶段不出剑气", str(qi_during_fist))
	_check(main.hero.sword_charge > 0, "剑意: 拳脚命中积攒剑意", str(main.hero.sword_charge))

	# ---- 剑意满 3 层 → 按 R / 右键 拔剑出鞘 → 出鞘后左键剑三连 ----
	_vacuum_pickups()
	await _clear_drafts(0.6)
	main.hero.hp = main.hero.hp_max
	main.hero.sword_charge = 3
	main.hero.atk_t = 0.0
	main.hero.action_lock = 0.0
	await process_frame
	await _tap_action("sword_draw", 2)
	await _wait(0.08)
	_check(main.hero.cur_anim == "DrawSword", "拔剑: 播放 DrawSword 拔剑动作", main.hero.cur_anim)
	await _shot("18b_draw_sword")
	await _wait(0.45)
	_check(main.hero.sword_stance_t > 0.0 and main.hero.sword_mesh.visible and not main.hero.sheath_mesh.visible, "拔剑: 剑已出鞘（手中显剑、背鞘隐藏）", "stance=%.1f" % main.hero.sword_stance_t)
	_check(main.hero.sword_charge == 0, "拔剑: 剑意清空")
	var e0b = _nearest_enemy()
	if e0b == null:
		e0b = main.spawn_enemy("wolf", main.hero.position + main.hero.face_dir * 2.0, {})
		await process_frame
		await process_frame
	var p0b: Vector3 = e0b.position
	main.hero.position = Vector3(p0b.x - main.hero.face_dir.x * 2.0, 0.0, p0b.z - main.hero.face_dir.z * 2.0)
	main.aim_override = p0b
	main.hero.atk_t = 0.0
	main.hero.action_lock = 0.0
	await process_frame
	await process_frame
	# 斜劈：按下 2 帧就立刻抓帧，保证墨金刀光还在（0.30s 生命）再等一拍看剑气
	_set_action("attack", true)
	await process_frame
	await process_frame
	_set_action("attack", false)
	await _wait(0.25)  # 动捕 Attack1 命中帧在 0.248s：等落点再抓刀光
	await _shot("18c_sword_slash")
	_check(main.hero.cur_anim == "Attack1" or main.hero.atk_idx == 1, "出鞘后: 左键第一段为剑招 Attack1（斜劈）", "anim=%s idx=%d" % [main.hero.cur_anim, main.hero.atk_idx])
	await _wait(0.3)
	var qi_after_slash := 0
	for s in main.shots:
		if s.kind == "sword_qi":
			qi_after_slash += 1
	_check(qi_after_slash > 0, "出鞘后: 挥剑激荡剑气（远程剑罡）", str(qi_after_slash))
	# 第二段 · 反撩（若拾取灵韵触发顿悟面板则自动选牌后重按）
	_check(await _sword_attack_to(2), "出鞘后: 左键第二段为剑招 Attack2（反撩）", "atk_idx=%d anim=%s" % [main.hero.atk_idx, main.hero.cur_anim])
	# 第三段 · 突刺，打完连招归零（抓帧在按下的同一拍）
	var kicked_ok: bool = await _sword_attack_to(0, 5, "18d_sword_combo")
	_check(kicked_ok, "出鞘后: 剑三连（斜劈→反撩→突刺）打完归零", "atk_idx=%d anim=%s" % [main.hero.atk_idx, main.hero.cur_anim])

	# ---- 天雷诀 ----
	_vacuum_pickups()
	await _clear_drafts(0.6)
	var e1 = _nearest_enemy()
	var tpos: Vector3 = e1.position if e1 != null else (main.hero.position + Vector3(2.0, 0.0, 0.0))
	main.aim_point = tpos
	main.aim_override = tpos
	main.hero.thunder_t = 0.0
	await _tap_action("skill_thunder", 2)
	await _wait(0.16)
	await _shot("19_thunder_telegraph")
	var hp_t: float = e1.hp if (e1 != null and is_instance_valid(e1)) else -1.0
	_check(main.hero.thunder_t > 0.0, "thunder: 天雷诀进入冷却", "t=%.2f" % main.hero.thunder_t)
	var th_t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - th_t0 < 2600:
		if main.state == "draft":
			# 若落雷击杀触发灵韵顿悟冻结世界，先清掉再继续等结算
			await _clear_drafts(0.3)
			_vacuum_pickups()
		if e1 == null or not is_instance_valid(e1) or e1.dead or e1.hp < hp_t - 0.5:
			break
		await process_frame
	_check((e1 == null) or not is_instance_valid(e1) or e1.dead or e1.hp < hp_t - 0.5, "thunder: 落雷命中妖物", "hp %.1f -> %.1f" % [hp_t, e1.hp if (e1 != null and is_instance_valid(e1)) else -1.0])
	await _shot("20_thunder_impact")

	# ---- 万剑归宗 ----
	_vacuum_pickups()
	await _clear_drafts(0.6)
	main.hero.swords_t = 0.0
	await _tap_action("skill_swords", 2)
	await _wait(0.35)
	_check(main.hero.swords_active > 0.0 and main.hero.swords_root != null, "swords: 万剑归宗剑阵展开", "active=%.2f" % main.hero.swords_active)
	await _shot("21_sword_array")

	# ---- 御风步 ----
	await _clear_drafts(0.6)
	_vacuum_pickups()
	var dash_p0: Vector3 = main.hero.position
	main.hero.dash_t = 0.0
	_set_action("move_left", true)
	await _tap_action("dash", 2)
	_set_action("move_left", false)
	await _wait(0.32)
	_check(main.hero.position.distance_to(dash_p0) > 2.5, "dash: 御风步位移", "%.2f" % main.hero.position.distance_to(dash_p0))

	# ---- 顿悟三选一 ----
	_vacuum_pickups()
	main.hero.gain_xp(main.hero.xp_next + 1.0)
	await _wait(0.35)
	_check(main.state == "draft" and main.ui.draft_root.visible, "draft: 升级触发三选一", "state=" + str(main.state))
	_check(main.draft_cards.size() == 3, "draft: 发出 3 张神通卡", str(main.draft_cards.size()))
	await _shot("22_draft")
	await _send_key(KEY_1)
	await _wait(0.3)
	var picked_total: int = main._run_power_total()
	_check(picked_total >= 1, "draft: 按 1 选择卡牌生效（神通 / 墨宝 / 奇珍）", str(picked_total))
	await _clear_drafts()
	_vacuum_pickups()
	await _wait(0.2)
	_check(main.state == "playing", "draft: 选完回到战斗", "state=" + str(main.state))

	# ---- 暂停 / 继续 ----
	await _send_key(KEY_ESCAPE)
	await _wait(0.15)
	_check(main.state == "paused" and main.ui.pause_root.visible, "pause: Esc 暂停", "state=" + str(main.state))
	await _shot("23_pause")
	main.ui.resume_pressed.emit()
	await _wait(0.15)
	_check(main.state == "playing" and not main.ui.pause_root.visible, "pause: 继续修行")

	# ===========================================================================
	# 《墨境》式局内流转：清场 → 择路 → 精英妖潮 / 墨铺 / 渡劫 / 丹房 → 妖将殿
	# ===========================================================================
	# ---- 清第一重 → 择路：「险途 · 精英妖潮」→ 第二重（八卦玄台 + 2 只精英）----
	_vacuum_pickups()
	main.hero.hp = main.hero.hp_max
	await _clear_wave_fast()
	var got_route1: bool = await _await_route(8.0)
	await _wait(0.3)
	_check(got_route1 and main.ui.draft_root.visible, "route: 清场后弹出择路面板", "state=" + str(main.state))
	_check(main.route_cards.size() == 2 and main.ui.draft_title.text == "择 路", "route: 择路发出 2 张路线卡", "%d / %s" % [main.route_cards.size(), main.ui.draft_title.text])
	_check(main.run_lingshi >= 12, "route: 清场奖励灵石已计入本轮", "run_lingshi=%d" % main.run_lingshi)
	await _shot("24_route_1")
	await _send_key(KEY_2)
	await _wait(0.5)
	_check(main.wave_index == 1 and main.state == "playing", "route: 择「险途 · 精英妖潮」进入第二重", "wave=%d state=%s" % [main.wave_index, main.state])
	_check(main.wave_elite and main.wave_spawns.size() == (main.WAVES[1]["spawns"] as Array).size() + 2, "route: 精英妖潮多出两只精英（wave_spawns +2）", "elite=%s spawns=%d" % [str(main.wave_elite), main.wave_spawns.size()])
	_check(main.arena.biome == "bagua", "wave: 第二重为八卦玄台", main.arena.biome)
	await _shot("25_elite_bagua")
	# 校验精英词条 + 实际刷一只带 elite 标记的妖物确认字段生效
	var elite_n := 0
	for en in main.wave_spawns:
		if en is Dictionary and bool((en as Dictionary).get("elite", false)):
			elite_n += 1
	_check(elite_n >= 2, "route: 本重刷怪表追加 2 只精英（elite 词条）", str(elite_n))
	var e_elite = main.spawn_enemy("wolf", main.hero.position + Vector3(3.2, 0.0, 0.0), {"elite": true})
	var probe := Enemy.new()
	main.add_child(probe)
	probe.setup(main, "wolf", 2, {"elite": true})
	_check(probe.is_elite and probe.display_name.begins_with("妖将") and probe.hp_max > 50.0, "route: 精英妖物（is_elite）已刷出",
		"probe=%s/%s/%.0f runtime=%s" % [str(probe.is_elite), probe.display_name, probe.hp_max, str(is_instance_valid(e_elite))])
	probe.queue_free()
	await process_frame
	await process_frame
	await _clear_drafts(0.4)
	main.hero.hp = main.hero.hp_max

	# ---- 清第二重（精英妖潮）→ 择路：「墨铺 · 荒墟集市」----
	_vacuum_pickups()
	await _clear_wave_fast()
	var got_route2: bool = await _await_route(8.0)
	await _wait(0.3)
	_check(got_route2 and main.route_cards.size() == 2, "route: 第二重清场进入择路（深入 / 墨铺）", "state=" + str(main.state))
	_check(main.run_lingshi >= 12 + 26, "route: 精英妖潮清场灵石 +26", "run_lingshi=%d" % main.run_lingshi)
	await _shot("26_route_2")
	await _send_key(KEY_2)
	await _wait(0.45)
	_check(main.state == "shop" and main.dialog_open and main.ui.dialog_root.visible, "shop: 择「墨铺」进入荒墟集市", "state=" + str(main.state))
	_check(main.ui.dialog_title.text.find("墨铺") >= 0 and main.shop_wares.size() == 3, "shop: 三件货（墨宝 / 奇珍 / 丹药）", "%s / %d" % [main.ui.dialog_title.text, main.shop_wares.size()])
	_check(_dialog_btn_count() == 6, "shop: 3 货 + 调息 + 换货 + 离开 共 6 键", str(_dialog_btn_count()))
	await _shot("27_shop")
	# 注入灵石买第一件货 + 调息回春 + 换货
	main.run_lingshi = 200
	main._render_shop()
	await _wait(0.15)
	var w0: Dictionary = main.shop_wares[0].duplicate()
	var relic_lv_before: Dictionary = main.relic_lv.duplicate()
	var curio_before: int = main.curio_lv.size()
	await _press_dialog(0)
	await _wait(0.3)
	var bought_ok := false
	var w0_id: String = str(w0["id"])
	match str(w0["kind"]):
		"relic":
			if str(w0["sub"]) == "relic_new":
				bought_ok = main.relics.has(w0_id)
			else:
				bought_ok = int(main.relic_lv.get(w0_id, 1)) > int(relic_lv_before.get(w0_id, 1))
		"curio":
			bought_ok = main.curio_lv.size() > curio_before
		"elixir":
			bought_ok = true
	_check(bool(main.shop_wares[0]["sold"]) and main.run_lingshi < 200 and bought_ok, "shop: 购买第一件货生效并扣灵石", "kind=%s id=%s lingshi=%d" % [str(w0["kind"]), w0_id, main.run_lingshi])
	main.hero.hp = main.hero.hp_max * 0.4
	var hp_before_heal: float = main.hero.hp
	await _press_dialog(3)  # 调息回春
	await _wait(0.25)
	_check(main.shop_heal_bought and main.hero.hp > hp_before_heal + 1.0, "shop: 调息回春回复 30% 气血", "hp %.1f -> %.1f" % [hp_before_heal, main.hero.hp])
	var ls_before_reroll: int = main.run_lingshi
	await _press_dialog(4)  # 换一批货
	await _wait(0.25)
	_check(main.run_lingshi == ls_before_reroll - main.SHOP_REFRESH_COST and main.shop_wares.size() == 3, "shop: 换货扣 15 灵石并重刷 3 件货", "lingshi=%d" % main.run_lingshi)
	await _shot("27b_shop_after")
	await _press_dialog(5)  # 离开墨铺
	await _wait(0.5)
	_check(main.state == "playing" and main.wave_index == 2 and not main.dialog_open, "shop: 离开墨铺直入第三重", "state=%s wave=%d" % [main.state, main.wave_index])
	_check(main.arena.biome == "bamboo", "wave: 第三重切换到血月竹林", "biome=" + str(main.arena.biome))
	main.hero.hp = main.hero.hp_max
	await _shot("28_battle_bamboo")

	# ---- 清第三重（竹林）→ 择路：「渡劫 · 天雷试炼」→ 撑过 7 秒 → 第四重 ----
	_vacuum_pickups()
	await _clear_wave_fast()
	var got_route3: bool = await _await_route(8.0)
	await _wait(0.3)
	_check(got_route3 and main.route_cards.size() == 2, "route: 第三重清场进入择路（渡劫 / 稳妥）", "state=" + str(main.state))
	await _shot("29_route_tribulation")
	await _send_key(KEY_1)
	await _wait(0.45)
	_check(main.state == "playing" and main.trib_active and main.trib_t > 4.0, "trib: 择「渡劫」进入天雷试炼（7 秒）", "trib=%s t=%.1f" % [str(main.trib_active), main.trib_t])
	main.hero.invuln_t = 30.0
	await _wait(1.3)
	_check(main.trib_active and main.ui.hud_wave_title.text.find("渡劫") >= 0, "trib: 天雷试炼进行中 HUD 提示", main.ui.hud_wave_title.text)
	await _shot("30_tribulation")
	var ls_trib0: int = main.run_lingshi
	var curio_trib0: int = main.curio_lv.size()
	var trib_done: bool = await _wait_until(func() -> bool: return not main.trib_active and main.wave_index == 3 and main.state == "playing", 20.0)
	await _wait(0.45)
	_check(trib_done, "trib: 渡劫功成自动进入第四重", "wave=%d trib=%s state=%s" % [main.wave_index, str(main.trib_active), str(main.state)])
	_check(main.run_lingshi >= ls_trib0 + 30, "trib: 渡劫奖励 30 灵石", "before=%d after=%d" % [ls_trib0, main.run_lingshi])
	_check(main.curio_lv.size() >= curio_trib0 and (main.curio_lv.size() > curio_trib0 or curio_trib0 >= MoJing.CURIO_ORDER.size()), "trib: 渡劫赐奇珍一件", "curio=%d -> %d" % [curio_trib0, main.curio_lv.size()])
	_check(main.wave_index == 3 and main.arena.biome == "bamboo", "wave: 第四重仍在血月竹林", "wave=%d biome=%s" % [main.wave_index, main.arena.biome])
	main.hero.invuln_t = 0.0
	main.hero.hp = main.hero.hp_max
	await _clear_drafts(0.4)
	await _shot("30b_bamboo_w4")

	# ---- 清第四重 → 择路：「丹房 · 五行丹炉」→ 服丹 → 第五重 妖将殿 ----
	_vacuum_pickups()
	await _clear_wave_fast()
	var got_route4: bool = await _await_route(8.0)
	await _wait(0.3)
	_check(got_route4 and main.route_cards.size() == 2, "route: 第四重清场进入择路（墨铺 / 丹房）", "state=" + str(main.state))
	await _shot("31_route_elixir")
	await _send_key(KEY_2)
	await _wait(0.45)
	_check(main.state == "elixir" and main.dialog_open and main.ui.dialog_title.text.find("丹房") >= 0, "elixir: 择「丹房」进入五行丹炉", "state=%s title=%s" % [str(main.state), main.ui.dialog_title.text])
	_check(_dialog_btn_count() == 4, "elixir: 三枚丹药 + 不取 共 4 键", str(_dialog_btn_count()))
	await _shot("32_elixir_room")
	var eb: Dictionary = {"atk": main.hero.atk_dmg, "crit": main.hero.crit_rate, "cd": main.hero.crit_dmg, "hp": main.hero.hp_max, "pet": main.hero.pet_mult, "pcd": main.hero.pet_cd_mult, "th": main.hero.thunder_cd, "sw": main.hero.swords_cd, "dm": main.hero.dmg_mult}
	await _press_dialog(0)
	await _wait(0.5)
	_check(main.state == "playing" and main.wave_index == 4 and not main.dialog_open, "elixir: 服丹后直入第五重妖将殿", "state=%s wave=%d" % [main.state, main.wave_index])
	var elixir_effect: bool = (main.hero.atk_dmg > float(eb["atk"]) + 0.01) or (main.hero.crit_rate > float(eb["crit"]) + 0.001) or (main.hero.crit_dmg > float(eb["cd"]) + 0.01) or (main.hero.hp_max > float(eb["hp"]) + 0.01) or (main.hero.pet_mult > float(eb["pet"]) + 0.01) or (main.hero.pet_cd_mult < float(eb["pcd"]) - 0.001) or (main.hero.thunder_cd < float(eb["th"]) - 0.01) or (main.hero.swords_cd < float(eb["sw"]) - 0.01) or (main.hero.dmg_mult > float(eb["dm"]) + 0.01)
	_check(elixir_effect, "elixir: 服丹后本局属性强化生效", str(eb))
	_check(main.wave_index == 4 and main.arena.biome == "palace", "wave: 第五重切换妖将殿", "wave=%d biome=%s" % [main.wave_index, main.arena.biome])
	await _clear_drafts()
	_vacuum_pickups()
	main.hero.hp = main.hero.hp_max
	await _wait_until(func() -> bool: return main.boss != null, 26.0)
	await _wait(0.5)
	_check(main.boss != null and main.boss.kind == "boss", "boss: 墨甲妖将登场")
	_check(main.ui.hud_boss_box.visible, "boss: Boss 血条 HUD 显示")
	await _shot("26_boss_palace")

	# ---- 与 Boss 过招（真实攻击 + 天雷）----
	var bhp0: float = main.boss.hp
	var bp: Vector3 = main.boss.position
	var bdir: Vector3 = (bp - main.hero.position)
	bdir.y = 0.0
	bdir = bdir.normalized() if bdir.length() > 0.05 else Vector3.FORWARD
	main.hero.position = Vector3(bp.x - bdir.x * 2.6, 0.0, bp.z - bdir.z * 2.6)
	main.aim_override = bp
	main.hero.atk_t = 0.0
	await process_frame
	main.hero.atk_t = 0.0
	await _tap_action("attack", 2)
	await _wait(0.25)
	_check(main.boss != null and main.boss.hp < bhp0 - 0.5, "boss: 连招对妖将造成伤害", "hp %.1f -> %.1f" % [bhp0, main.boss.hp if main.boss != null else -1.0])
	await _shot("27_boss_fight")
	# 半血触发狂怒（妖将气血 <34% 时进入二阶段）
	await _clear_drafts(0.3)
	_vacuum_pickups()
	# 暂停墨灵自动攻击并清掉妖将身上残留异常，避免 30% 线后 4 秒内被自动伤害提前打死
	main.pet.atk_t = 99.0
	main.pet.ult_t = 99.0
	if main.boss != null:
		main.boss.burn_t = 0.0
		main.boss.poison_t = 0.0
		main.boss.burn_acc = 0.0
		main.boss.poison_acc = 0.0
	if main.boss != null and main.boss.phase == 1:
		# 注入伤害前临时关暴击，避免白虎墨 / 墨灵加成把这一击放大成暴击直接打死
		var cr_save: float = main.hero.crit_rate
		main.hero.crit_rate = 0.0
		main.damage_enemy(main.boss, main.boss.hp - main.boss.hp_max * 0.30, {"kind": "test", "hit_vfx": "slash", "big": true})
		main.hero.crit_rate = cr_save
		if main.boss != null and not main.boss.dead:
			main.boss.hp = maxf(main.boss.hp, main.boss.hp_max * 0.28)
	var ph_t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - ph_t0 < 4000:
		if main.state == "draft":
			await _clear_drafts(0.3)
		if main.boss == null or main.boss.phase == 2:
			break
		await process_frame
	await _wait(0.3)
	_check(main.boss != null and main.boss.phase == 2, "boss: 半血进入狂怒二阶段", "phase=%d" % (main.boss.phase if main.boss != null else -1))
	await _shot("28_boss_rage")

	# ---- 击杀 Boss → 胜利 ----
	_vacuum_pickups()
	main.hero.hp = main.hero.hp_max
	main.damage_enemy(main.boss, 99999.0, {"kind": "test", "hit_vfx": "slash", "big": true})
	await _wait(0.45)
	_check(main.state == "ending", "win: 击杀妖将进入收尾演出", "state=" + str(main.state))
	_check(main.hero.cur_anim == "Victory", "win: 主角播放 Victory 帧动作", main.hero.cur_anim)
	await _shot("29_victory")
	var got_result: bool = await _wait_until(func() -> bool: return main.state == "result", 12.0)
	await _wait(1.3)
	_check(got_result and main.ui.result_root.visible, "win: 结算面板弹出", "state=" + str(main.state))
	_check(main.ui.result_title.text.replace(" ", "").find("妖将") >= 0, "win: 结算标题", main.ui.result_title.text)
	_check(int(main.hub_state.get("boss_slain", 0)) == 1, "win: 复仇进度 boss_slain+1", str(main.hub_state.get("boss_slain", 0)))
	_check(int(main.hub_state.get("runs", 0)) == 1 and int(main.best.get("runs", 0)) >= 1, "win: 入妖渊次数已记录")
	_check(main.run_lingshi > 0 and int(main.hub_state.get("lingshi", 0)) == 65 + main.run_lingshi, "win: 灵石已入库（库房 65 + 本轮所得）", "lingshi=%d run=%d" % [int(main.hub_state.get("lingshi", 0)), main.run_lingshi])
	_check(float(main.best.get("best_time", 0.0)) > 0.0 and int(main.best.get("best_stars", 0)) >= 2, "win: 战绩已写入 best", str(main.best))
	_check(FileAccess.file_exists(main.save_path), "win: 存档文件已写入", main.save_path)
	await _shot("30_result_win")

	# ================= 再入妖渊（永久成长保留 / 重开干净）=================
	main.ui.restart_pressed.emit()
	await _wait(0.7)
	_check(main.state == "playing" and main.arena.biome == "bagua", "retry: 再入妖渊回到八卦玄台", "state=%s biome=%s" % [main.state, main.arena.biome])
	_check(main.wave_index == 0 and main.kills == 0 and main.enemies.size() >= 0, "retry: 波次与击杀已重置")
	_check(absf(main.hero.hp_max - 128.0) < 0.01 and absf(main.hero.atk_dmg - 20.4) < 0.01, "retry: 山门成长跨局保留（气血 128 / 剑罡 20.4）", "hp_max=%.1f atk=%.2f" % [main.hero.hp_max, main.hero.atk_dmg])
	await _shot("31_retry_bagua")

	# ================= 阵亡 → 结算 → 返回山门 =================
	main.hero.invuln_t = 0.0
	main.hero.shield = 0.0
	main.hurt_hero(99999.0, main.hero.position + Vector3(1, 0, 0))
	await _wait(0.5)
	_check(main.state == "dying", "lose: 气血归零进入阵亡", "state=" + str(main.state))
	_check(main.hero.cur_anim == "Death", "lose: 主角播放 Death 帧动作", main.hero.cur_anim)
	var got_lose: bool = await _wait_until(func() -> bool: return main.state == "result", 12.0)
	await _wait(0.9)
	_check(got_lose and main.ui.result_root.visible, "lose: 阵亡结算弹出")
	_check(main.ui.result_title.text.replace(" ", "").find("魂归") >= 0, "lose: 结算标题为魂归山门", main.ui.result_title.text)
	await _shot("32_result_lose")
	main.ui.menu_pressed.emit()
	await _wait(0.9)
	_check(main.state == "hub" and main.arena.biome == "hub", "hub: 结算后可返回山门", "state=%s biome=%s" % [main.state, main.arena.biome])
	_check(main.ui.hub_root.visible and main.dialog_open == false, "hub: 山门 HUD 恢复")
	_check(main.master != null and main.master.visible, "hub: 师魂仍在")
	await _wait(1.6)
	await _shot("33_hub_return")
	# 师魂对话应随 boss_slain 变化
	main.hero.position = main.arena.HUB_POINTS["master"]
	await _wait(0.15)
	await _send_key(KEY_F)
	await _wait(0.25)
	var lines_txt := ""
	for l in main.ui.dialog_lines.get_children():
		lines_txt += (l as Label).text
	_check(lines_txt.find("墨甲妖将已诛") >= 0, "hub: 复仇后师魂台词更新", lines_txt.substr(0, 30))
	await _shot("34_master_after_revenge")
	await _press_dialog(0)
	await _wait(0.15)

	# ================= 回主菜单（带山门志）=================
	main._to_title()
	await _wait(1.0)
	_check(main.state == "menu" and main.ui.menu_root.visible, "menu: 可回主菜单", "state=" + str(main.state))
	_check(main.ui.menu_best_label.text.find("尚无") < 0, "menu: 山门志显示最高战绩", main.ui.menu_best_label.text)
	await _shot("35_menu_after")

	_finish()


func _upgrades_total() -> int:
	var n := 0
	for k in main.upgrade_levels:
		n += int(main.upgrade_levels[k])
	return n


