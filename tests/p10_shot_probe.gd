extends SceneTree

var m: Node = null

func _init() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _sim(steps: int, dt: float = 0.05) -> void:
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

func _set_class(cid: String) -> void:
	m.hero_skin = cid
	m.hub_state["class_id"] = cid
	m.hero.apply_skin(cid)
	m.hero.class_id = cid
	m.hero.apply_p9_loadout(m.hub_state)

func _run() -> void:
	m = load("res://scenes/main.tscn").instantiate()
	m.save_path = "E:/GODOT/temp/p10_shot_save.cfg"
	root.add_child(m)
	Engine.time_scale = 1.0
	await _frames(15)

	m._enter_hub()
	await _frames(30)
	await _shot("p10_hub_gate")

	var biomes := ["yizhuang", "forgepit", "soulferry", "sanctum"]
	var classes := ["sword", "mage", "ferry", "warrior"]
	for bi in 4:
		_set_class(classes[bi])
		m.start_dungeon(1 + bi * 2, biomes[bi])
		await _frames(10)
		var target_r: Dictionary = {}
		for r in m.dungeon.rooms:
			if str(r["type"]) in ["pack", "elite"]:
				target_r = r
				break
		if not target_r.is_empty():
			m.hero.position = (target_r["center"] as Vector3)
		m.hero.click_has = false
		m.hero.click_enemy = null
		await _sim(18, 0.05)
		m.hero.hp_max = 9000.0
		m.hero.hp = 9000.0
		m.hero.mp_max = 600.0
		m.hero.mp = 600.0
		var center: Vector3 = m.hero.position
		for k in 3:
			var off := Vector3(cos(float(k) * 2.1) * 2.1, 0, sin(float(k) * 2.1) * 2.1)
			m.spawn_enemy("golem" if k == 0 else "puppet", center + off, {"floor": 1})
		await _frames(3)
		await _shot("p10_dungeon_" + classes[bi])
		m.hero.class_cd = [0.0, 0.0, 0.0, 0.0]
		m.hero._p9_basic_attack()
		await _sim(5, 0.05)
		await _shot("p10_hit_" + classes[bi])
		m.hero.mp = m.hero.mp_max
		m.hero.class_cd = [0.0, 0.0, 0.0, 0.0]
		m.hero.cast_class_skill(bi % 4)
		await _sim(7, 0.05)
		await _shot("p10_skill_" + classes[bi])

	m.start_dungeon(1, "yizhuang")
	await _frames(10)
	var boss_room: Dictionary = {}
	for r in m.dungeon.rooms:
		if str(r["type"]) == "boss":
			boss_room = r
			break
	if not boss_room.is_empty():
		m.hero.position = (boss_room["center"] as Vector3) + Vector3(0, 0, 4.5)
	m.hero.hp_max = 9000.0
	m.hero.hp = 9000.0
	m.hero.mp_max = 600.0
	m.hero.mp = 600.0
	await _sim(16, 0.05)
	m.hero.class_cd = [0.0, 0.0, 0.0, 0.0]
	m.hero._p9_basic_attack()
	await _sim(5, 0.05)
	await _shot("p10_boss_fight")
	await _sim(20, 0.05)
	await _shot("p10_boss_room")
	print("[P10_PROBE_DONE]")
	quit(0)
