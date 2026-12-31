extends SceneTree
## P7 专项验证：非战斗电子音效替换为 GitHub CC0 实录拟音，BGM/环境音按场景与 Boss 阶段真实播放切换。

var main
var passes := 0
var fails := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passes += 1
		print("PASS  ", name)
	else:
		fails += 1
		print("FAIL  ", name, "   ", detail)


func _tick_music_manual(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		main._tick_music(0.1)
		t += 0.1


func _run() -> void:
	var save_abs: String = ProjectSettings.globalize_path("user://save.cfg")
	if FileAccess.file_exists(save_abs):
		DirAccess.remove_absolute(save_abs)
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	for i in range(20):
		await process_frame

	# 1) 非战斗音效 key 全部指向 p7_ 实录 WAV（不回退旧合成电子 WAV）
	var noncombat_keys := [
		"sfx_ui", "sfx_card", "sfx_pickup", "sfx_levelup", "sfx_wave", "sfx_win", "sfx_lose",
		"sfx_hurt", "sfx_die", "sfx_shop", "sfx_coins", "sfx_forge", "sfx_bell", "sfx_treasure",
		"sfx_portal", "sfx_confirm", "sfx_equip", "sfx_relic_chime", "sfx_heal_pickup", "sfx_wood_deny",
	]
	main._ensure_sfx_variants()
	var all_p7 := true
	var noncombat_streams := 0
	for k in noncombat_keys:
		var pool: Array = main._load_sfx_pool(k)
		if pool.is_empty():
			all_p7 = false
			print("EMPTY NONCOMBAT POOL: ", k)
		for st in pool:
			var rp: String = st.resource_path
			if not rp.contains("/sfx_lib/p7_"):
				all_p7 = false
				print("NON-P7 FILE IN ", k, ": ", rp)
			var L: float = st.get_length()
			if L < 0.08 or L > 3.2:
				all_p7 = false
				print("BAD LEN: ", k, " ", rp, " ", L)
			noncombat_streams += 1
	_check(all_p7, "非战斗 20 个音效池全部指向 p7_ 实录 WAV 且时长合规", "streams=%d" % noncombat_streams)

	# 2) 战斗出招 / 技能法术特效池完全未被本次改动触碰
	var combat_keys := [
		"sfx_punch_impact", "sfx_punch_heavy", "sfx_heavy_thud", "sfx_punch_whoosh",
		"sfx_sword_swing", "sfx_sword_draw", "sfx_steel_clash", "sfx_sword_hit",
		"sfx_thunder", "sfx_fire_cast", "sfx_ice_cast", "sfx_plant_cast", "sfx_earth_cast",
		"sfx_electric_zap", "sfx_shield_block",
	]
	var combat_untouched := true
	for ck in combat_keys:
		var cpool: Array = main._load_sfx_pool(ck)
		if cpool.is_empty():
			combat_untouched = false
		for cst in cpool:
			if cst.resource_path.contains("/sfx_lib/p7_"):
				combat_untouched = false
				print("COMBAT POOL POLLUTED: ", ck, " ", cst.resource_path)
	_check(combat_untouched, "拳脚/刀剑/格挡/天雷/五行法术战斗音效池零改动", "")

	# 所有 sfx_variants 键均可正常 sfx() 播放且时长在 0.08~3.2s
	main._ensure_sfx_variants()
	var len_ok := true
	for k2 in main.sfx_variants.keys():
		var pool2: Array = main._load_sfx_pool(str(k2))
		if pool2.is_empty():
			len_ok = false
		for st2 in pool2:
			var L2: float = (st2 as AudioStream).get_length()
			if L2 < 0.08 or L2 > 3.2:
				len_ok = false
		main.sfx(str(k2), 0.01, 1.0)
	_check(len_ok, "全部 %d 个音效池非空且时长在 0.08~3.2s（兼容 P6 探针约束）" % main.sfx_variants.size(), "")

	# 3) BGM / 环境音 / 鸟鸣资源真实存在且时长充足
	var bgm_ok := true
	for bk in main.BGM_CATALOG.keys():
		var p: String = main.BGM_DIR + str(main.BGM_CATALOG[bk]["file"])
		if not ResourceLoader.exists(p):
			bgm_ok = false
			continue
		var stb: AudioStream = load(p)
		if stb == null or stb.get_length() < 5.0:
			bgm_ok = false
	for ambf in ["amb_hub.ogg", "amb_dungeon.ogg"]:
		if not ResourceLoader.exists(main.BGM_DIR + ambf):
			bgm_ok = false
	_check(bgm_ok and main.bird_streams.size() == 6, "11 首 BGM + 2 个无缝环境音 OGG + 6 段鸟鸣全部可加载", "birds=%d" % main.bird_streams.size())

	# 4) 状态机驱动的真实切曲与淡入淡出（关闭 main 自动 _process 避免战斗推进干扰）
	main.set_process(false)
	main.state = "menu"
	_tick_music_manual(3.0)
	await process_frame
	await process_frame
	_check(main.bgm_cur_id == "menu" and (main.bgm_players[main.bgm_front] as AudioStreamPlayer).playing, "菜单播放标题民乐 bgm_menu 且播放器 playing=true", main.bgm_cur_id)

	main.state = "hub"
	_tick_music_manual(3.0)
	await process_frame
	await process_frame
	_check(main.bgm_cur_id.begins_with("hub_") and main.amb_cur_key == "amb_hub", "山门闲逛自动切至山门曲列表并铺山风溪水环境音", "%s / %s" % [main.bgm_cur_id, main.amb_cur_key])

	# 山门单曲播完后轮换下一首
	var prev_hub_id: String = main.bgm_cur_id
	(main.bgm_players[main.bgm_front] as AudioStreamPlayer).stop()
	_tick_music_manual(3.0)
	_check(main.bgm_cur_id.begins_with("hub_") and main.bgm_cur_id != prev_hub_id, "山门当前曲播完自动轮换下一首不同民乐曲", "%s -> %s" % [prev_hub_id, main.bgm_cur_id])

	main.state = "playing"
	main.secret_active = false
	_tick_music_manual(3.0)
	await process_frame
	_check(main.bgm_cur_id.begins_with("battle_") and main.amb_cur_key == "amb_dungeon", "普通地牢战斗切至暗色东方/迷雾战斗曲列表 + 洞穴风声底音", "%s / %s" % [main.bgm_cur_id, main.amb_cur_key])

	# Boss 一阶段古筝 Boss 曲，半血以下切史诗管弦
	var b = main.spawn_enemy("boss", Vector3(0, 0, -5.6), {})
	await process_frame
	await process_frame
	_tick_music_manual(3.0)
	var boss_p1_ok: bool = main.bgm_cur_id == "boss_2"
	b.hp = b.hp_max * 0.4
	_tick_music_manual(3.0)
	var boss_p2_ok: bool = main.bgm_cur_id == "boss_1"
	_check(boss_p1_ok and boss_p2_ok, "Boss 战双阶段配乐：一阶段古筝战曲，半血狂暴交叉淡入史诗管弦", "%s -> %s" % [str(boss_p1_ok), str(boss_p2_ok)])

	# 清理临时 Boss 节点，不触发死亡结算
	if is_instance_valid(b):
		main.enemies.erase(b)
		if main.boss == b:
			main.boss = null
		b.queue_free()
	await process_frame

	main.secret_active = true
	main.secret_biome = "swordtomb"
	_tick_music_manual(3.0)
	var st1: bool = main.bgm_cur_id == "swordtomb"
	main.secret_biome = "crypt"
	_tick_music_manual(3.0)
	var st2: bool = main.bgm_cur_id == "crypt"
	_check(st1 and st2, "剑冢秘境与黄泉陵墓各自专属暗色东方配乐", "%s / %s" % ["swordtomb", main.bgm_cur_id])

	main.secret_active = false
	main.secret_biome = ""
	main.state = "paused"
	var before_pause_id: String = main.bgm_cur_id
	_tick_music_manual(1.0)
	_check(main.bgm_cur_id == before_pause_id and absf(main._bgm_vol_mult() - 0.32) < 0.001, "暂停菜单保持当前曲目不切歌并压低音量至 32%", main.bgm_cur_id)

	main.state = "menu"
	_tick_music_manual(3.0)
	main.set_process(true)
	print("P7 AUDIO PROBE RESULT passes=%d fails=%d" % [passes, fails])
	quit(0 if fails == 0 else 1)
