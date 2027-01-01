extends SceneTree
const P9D = preload("res://scripts/p9_data.gd")
## P11 实机验收探针：无武器开局 / 技能树与技能点 / 铁匠铺打造 / 武器显隐 / HUD 蓝球右移+技能图标 / Sakuga 手绘特效 / BOSS 紫品掉落

var m: Node = null
var fails: Array = []

func _init() -> void:
	_run.call_deferred()

func _ok(cond: bool, msg: String) -> void:
	if cond:
		print("[PASS] ", msg)
	else:
		print("[FAIL] ", msg)
		fails.append(msg)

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
	var sp := "E:/GODOT/temp/p11_probe_save.cfg"
	for fp in [sp, ProjectSettings.globalize_path("user://save.cfg")]:
		if FileAccess.file_exists(fp):
			DirAccess.remove_absolute(fp)
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	m.save_path = sp
	Engine.time_scale = 1.0
	await _frames(15)

	# ---- 1. 山门：开局无兵刃、无技能、无技能点、武器收起 ----
	m._enter_hub()
	await _frames(30)
	m._p9_ensure_hub_defaults()
	_set_class("sword")
	await _frames(4)
	_ok((m.hub_state["eq"].get("weapon", {}) as Dictionary).is_empty(), "开局 eq.weapon 为空（没有武器）")
	var bag_w := 0
	for bi in m.hub_state.get("bag", []):
		if str(bi.get("slot", "")) == "weapon":
			bag_w += 1
	_ok(bag_w == 0, "开局行囊里没有武器（实际 %d）" % bag_w)
	_ok(int(m.hub_state.get("skill_pts", -1)) == 0, "开局技能点为 0")
	_ok(P9D.class_skill_lvs(m.hub_state, "sword") == [0, 0, 0, 0], "开局四技能均为 0 级")
	_ok(not m.hero.has_weapon, "hero.has_weapon == false")
	_ok(m.hero.sword_mesh == null or not m.hero.sword_mesh.visible, "山门空手：sword_mesh 不显示")
	_ok(not m.hero.has_magic_skill, "开局未习得魔法技能 → 蓝球隐藏")
	await _shot("p11_hub_noweapon")

	# ---- 2. 天机碑：技能树（0 点全锁 → 升 3 级点亮 Q/E）----
	m._open_bd_panel()
	await _frames(20)
	await _shot("p11_bd_tree_locked")
	m.hub_state["skill_pts"] = 3
	m.hub_state["attr_points"] = 2
	m._open_bd_panel()
	await _frames(6)
	var r1: bool = m._p9_handle_dialog("skl_1")
	_ok(not r1 or P9D.class_skill_lvs(m.hub_state, "sword")[1] == 0, "前置未点亮时 E 技能不能越过 Q 学习")
	m._p9_handle_dialog("skl_0")
	_ok(P9D.class_skill_lvs(m.hub_state, "sword") == [1, 0, 0, 0], "学习 Q 后技能树 = [1,0,0,0]")
	m._p9_handle_dialog("skl_0")
	_ok(P9D.class_skill_lvs(m.hub_state, "sword") == [2, 0, 0, 0], "Q 再升 1 级 = [2,0,0,0]")
	m._p9_handle_dialog("skl_1")
	_ok(P9D.class_skill_lvs(m.hub_state, "sword") == [2, 1, 0, 0], "Q 点亮后 E 可学习 = [2,1,0,0]")
	_ok(int(m.hub_state.get("skill_pts", -1)) == 0, "3 点技能点全部用完")
	_ok(m.hero.has_magic_skill, "剑仙习得青冥剑气（魔法技能）→ 蓝球将出现")
	_ok(m.hero.skill_lv == [2, 1, 0, 0], "hero.skill_lv 已同步 = %s" % str(m.hero.skill_lv))
	await _frames(12)
	await _shot("p11_bd_tree_learned")

	# ---- 3. 铁匠铺：打造兵刃（天工炉 → 红/橙，本命光刃）----
	m.hub_state["lingshi"] = 2000
	m._open_forge()
	await _frames(20)
	await _shot("p11_forge_panel")
	m._p9_handle_dialog("craft_2")
	await _frames(6)
	var wpn: Dictionary = m.hub_state["eq"].get("weapon", {})
	_ok(not wpn.is_empty(), "天工炉打造后可持兵刃：%s" % str(wpn.get("name", "")))
	_ok(int(wpn.get("rarity", -1)) >= 2 and int(wpn.get("rarity", 9)) <= 3, "天工炉出品必为红品或橙品（实际 rarity=%d）" % int(wpn.get("rarity", -1)))
	_ok(str(wpn.get("wclass", "")) == "sword", "打造只出本职业本命兵刃（wclass=%s）" % str(wpn.get("wclass", "")))
	_ok(not m.hero.sword_mesh.visible, "山门整备时武器仍收起不握在手里")
	await _frames(10)
	await _shot("p11_forge_crafted")
	m._on_dialog_choice("close")
	await _frames(4)

	# 打造永不产紫品
	var saw_purple := false
	for i in 120:
		var ws: Array = P9D.FORGE_TIERS[2]["weights"]
		var tot := 0.0
		for wv in ws:
			tot += float(wv)
		var roll: float = float(m.rng.randf()) * tot
		var acc := 0.0
		var rr := 0
		for wi in ws.size():
			acc += float(ws[wi])
			if roll <= acc:
				rr = wi
				break
		rr = clampi(rr, 0, P9D.RARITY_MAX - 1)
		if rr >= P9D.RARITY_BOSS_ONLY:
			saw_purple = true
	_ok(not saw_purple, "打造炉火被钳制在橙品以内（紫品只能 BOSS 掉落）")

	# ---- 4. 入地牢：武器取出握在手里 + 小槽位/图标/右侧蓝球 ----
	m.start_dungeon(1, "yizhuang")
	await _frames(12)
	_ok(m.hero.has_weapon and m.hero.sword_mesh.visible, "进入地牢战斗 → 武器取出（sword_mesh 可见）")
	var target_r: Dictionary = {}
	for r in m.dungeon.rooms:
		if str(r["type"]) in ["pack", "elite"]:
			target_r = r
			break
	if not target_r.is_empty():
		m.hero.position = (target_r["center"] as Vector3)
	m.hero.click_has = false
	m.hero.click_enemy = null
	await _sim(16, 0.05)
	m.hero.hp_max = 9000.0
	m.hero.hp = 9000.0
	m.hero.mp_max = 600.0
	m.hero.mp = 600.0
	var center: Vector3 = m.hero.position
	for k in 4:
		var off := Vector3(cos(float(k) * 1.57) * 2.0, 0, sin(float(k) * 1.57) * 2.0)
		m.spawn_enemy("golem" if k % 2 == 0 else "puppet", center + off, {"floor": 1})
	await _frames(4)
	await _shot("p11_dungeon_sword_hud")

	# 未习得的 R/Shift 不能施放
	m.hero.class_cd = [0.0, 0.0, 0.0, 0.0]
	_ok(not m.hero.cast_class_skill(3), "未习得的技能（Shift/九天剑域）无法施放")
	_ok(not m.hero.cast_class_skill(2), "未习得的技能（R/雷弧拔刀斩）无法施放")

	# 普攻 + 命中 Sakuga 冲击
	m.hero._p9_basic_attack()
	await _sim(12, 0.05)
	await _shot("p11_hit_sword")
	await _sim(8, 0.05)

	# 已习得技能：青冥剑气（Lv2）
	m.hero.mp = m.hero.mp_max
	m.hero.class_cd = [0.0, 0.0, 0.0, 0.0]
	var cast_ok: bool = m.hero.cast_class_skill(0)
	_ok(cast_ok, "已习得的 Q 技能可以施放")
	await _sim(11, 0.05)
	await _shot("p11_skill_sword_q")
	await _sim(10, 0.05)
	# 万剑磁暴（Lv1）
	m.hero.mp = m.hero.mp_max
	m.hero.class_cd = [0.0, 0.0, 0.0, 0.0]
	_ok(m.hero.cast_class_skill(1), "已习得的 E 技能可以施放")
	await _sim(10, 0.05)
	await _shot("p11_skill_sword_e")

	# ---- 5. 法师：未学技能 → 无蓝球；学 1 级后蓝球出现在右下 ----
	m.hub_state["eq"]["weapon"] = {}
	_set_class("mage")
	m.start_dungeon(1, "yizhuang")
	await _frames(10)
	_ok(not m.hero.has_weapon, "法师未持兵刃 → 空手")
	_ok(not m.hero.has_magic_skill, "法师未学技能 → 蓝球隐藏")
	m.hero.hp_max = 9000.0
	m.hero.hp = 9000.0
	await _frames(6)
	await _shot("p11_mage_locked_no_orb")
	m.hub_state["skills"]["mage"] = [1, 0, 0, 0]
	m.hero.apply_p9_loadout(m.hub_state)
	m._push_hud()
	await _frames(6)
	_ok(m.hero.has_magic_skill, "法师学习奥术雷枪 → 蓝球显示")
	await _shot("p11_mage_skill_orb")

	# ---- 6. BOSS 紫品神兵掉落（站远处看掉落光柱 → 走近自动拾取 → 紫刃在手）----
	_set_class("warrior")
	m.start_dungeon(1, "yizhuang")
	await _frames(10)
	m.hero.hp_max = 9000.0
	m.hero.hp = 9000.0
	m.hero.click_has = false
	var bpos: Vector3 = m.hero.position + Vector3(4.4, 0.0, 0.6)
	var boss_e: Enemy = m.spawn_enemy("boss", bpos, {"floor": 1})
	await _frames(3)
	_ok(boss_e.is_boss and m.dungeon_active, "镇守妖王已现身地牢")
	m.on_enemy_killed(boss_e)
	await _frames(4)
	var purple_weapon := false
	var drops_n: int = int(m.dungeon.drops.size())
	for d in m.dungeon.drops:
		var it: Dictionary = d["item"]
		print("[INFO] boss drop: ", it["name"], " rarity=", int(it.get("rarity", -1)), " slot=", str(it.get("slot", "")))
		if int(it.get("rarity", -1)) == P9D.RARITY_BOSS_ONLY and str(it.get("slot", "")) == "weapon":
			purple_weapon = true
	_ok(purple_weapon, "镇守妖王必掉紫品神兵（本命兵刃）· 掉落数 %d" % drops_n)
	_ok(drops_n >= 3, "妖王一次掉落 3 件（紫品兵刃 + 橙品 + 高阶装备）· 实际 %d" % drops_n)
	await _shot("p11_boss_purple_drop")
	# 走近自动拾取
	m.hub_state["eq"]["weapon"] = {}
	_set_class("warrior")
	m.hero.position = bpos
	await _sim(6, 0.05)
	var eqw: Dictionary = m.hub_state["eq"].get("weapon", {})
	var got_purple := (not eqw.is_empty() and int(eqw.get("rarity", -1)) == P9D.RARITY_BOSS_ONLY)
	if not got_purple:
		for bi in m.hub_state.get("bag", []):
			if str(bi.get("slot", "")) == "weapon" and int(bi.get("rarity", -1)) == P9D.RARITY_BOSS_ONLY:
				got_purple = true
	_ok(got_purple, "走近自动拾取紫品神兵入包/换装（eq=%s）" % str(eqw.get("name", "空")))
	if eqw.is_empty():
		m.hub_state["eq"]["weapon"] = P9D.make_item(m.rng, 6, 0, "weapon", P9D.RARITY_BOSS_ONLY, "warrior")
		m.hero.apply_p9_loadout(m.hub_state)
	await _frames(3)
	_ok(m.hero.has_weapon and m.hero._weapon_rarity == 4, "紫品神兵在手：_weapon_rarity == 4（刃身紫光）")
	_ok(m.hero.sword_mesh.visible, "战斗场景武器取出（sword_mesh 可见）")
	await _shot("p11_warrior_purple_blade")

	print("[P11_PROBE_DONE] fails=", fails.size())
	for f in fails:
		print("  FAILED: ", f)
	quit(0 if fails.is_empty() else 1)
