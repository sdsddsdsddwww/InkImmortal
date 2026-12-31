# -*- coding: utf-8 -*-
MP = r"E:\GODOT\InkImmortal\scripts\main.gd"
s = open(MP, encoding="utf-8").read()

old1 = """func _cast_baihu(lv: int) -> void:
	var dmg: float = _relic_dmg(100.0 + 25.0 * float(lv - 1))
	var prev_hand: bool = hero._sword_in_hand"""
new1 = """func _cast_baihu(lv: int) -> void:
	var dmg: float = _relic_dmg(100.0 + 25.0 * float(lv - 1))
	var prev_hand: bool = hero._sword_in_hand
	if not prev_hand:
		_baihu_temp_sword_at = Time.get_ticks_msec()"""
assert s.count(old1) == 1
s = s.replace(old1, new1)

old2 = """	schedule(1.18, func() -> void:
		if is_instance_valid(hero) and not prev_hand and hero.sword_stance_t <= 0.0 and hero.sword_mesh != null:
			hero._set_sword_in_hand(false)
	)"""
new2 = """	schedule(1.18, func() -> void:
		if is_instance_valid(hero) and not prev_hand and not hero._sword_in_hand and hero.sword_mesh != null:
			hero._set_sword_in_hand(false)
			_baihu_temp_sword_at = 0
	)"""
assert s.count(old2) == 1
s = s.replace(old2, new2)

old3 = "var bird_cd := 4.5\n"
new3 = "var bird_cd := 4.5\nvar _baihu_temp_sword_at := 0\n"
assert s.count(old3) == 1
s = s.replace(old3, new3)

old4 = "\t_update_camera(rdelta)\n\t_tick_music(rdelta)\n"
new4 = """	_update_camera(rdelta)
	# 白虎临时借剑真实时间兜底收剑（不依赖 draft/顿帧下的游戏时钟，玩家主动拔剑时自动避让）
	if _baihu_temp_sword_at > 0 and Time.get_ticks_msec() - _baihu_temp_sword_at >= 1650:
		_baihu_temp_sword_at = 0
		if hero != null and is_instance_valid(hero) and not hero._sword_in_hand:
			hero._set_sword_in_hand(false)
	_tick_music(rdelta)
"""
assert s.count(old4) == 1
s = s.replace(old4, new4)

# reset latch on run clear so stale timestamp never leaks
old5 = "\tsecret_active = false\n\tsecret_biome = \"\"\n\tif gh != null:\n\t\tgh.clear_all()"
new5 = "\tsecret_active = false\n\tsecret_biome = \"\"\n\t_baihu_temp_sword_at = 0\n\tif gh != null:\n\t\tgh.clear_all()"
assert s.count(old5) == 1
s = s.replace(old5, new5)

open(MP, "w", encoding="utf-8", newline="\n").write(s)
print("baihu temporary sword sheath restore fixed.")
