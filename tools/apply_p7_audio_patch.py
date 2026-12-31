# -*- coding: utf-8 -*-
"""Apply P7 BGM + ambience + non-combat SFX replacement patch to main.gd and hero.gd (atomic)."""
import json
import os

MP = r"E:\GODOT\InkImmortal\scripts\main.gd"
HP = r"E:\GODOT\InkImmortal\scripts\hero.gd"
POOLS = json.load(open(r"E:\GODOT\temp\p7_sfx_pools.json", encoding="utf-8"))["pools"]


def rep_exact(text, old, new, label, expect=1):
    c = text.count(old)
    assert c == expect, "%s count=%d expected=%d" % (label, c, expect)
    return text.replace(old, new)


def replace_in_func(text, func_name, old, new):
    sig = "func " + func_name + "("
    start = text.find(sig)
    assert start >= 0, "function not found: " + func_name
    nxt = text.find("\nfunc ", start + len(sig))
    end = len(text) if nxt < 0 else nxt + 1
    chunk = text[start:end]
    c = chunk.count(old)
    assert c == 1, "in %s: %r count=%d" % (func_name, old, c)
    chunk2 = chunk.replace(old, new)
    return text[:start] + chunk2 + text[end:]


src = open(MP, encoding="utf-8").read()

# 1) member variables
var_anchor = "var stream_cache: Dictionary = {}\n"
extra_vars = var_anchor + """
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

const BGM_DIR := "res://assets/audio/bgm/"
const BGM_CROSS_RATE := 0.62
const BGM_CATALOG := {
	"menu": {"file": "bgm_menu.ogg", "loop": true, "vol": 0.95},
	"hub_1": {"file": "bgm_hub_1.ogg", "loop": false, "vol": 1.0},
	"hub_2": {"file": "bgm_hub_2.ogg", "loop": false, "vol": 1.0},
	"hub_3": {"file": "bgm_hub_3.ogg", "loop": false, "vol": 1.0},
	"battle_1": {"file": "bgm_battle_1.ogg", "loop": true, "vol": 0.9},
	"battle_2": {"file": "bgm_battle_2.ogg", "loop": true, "vol": 0.85},
	"battle_3": {"file": "bgm_battle_3.ogg", "loop": true, "vol": 0.95},
	"swordtomb": {"file": "bgm_swordtomb.ogg", "loop": true, "vol": 0.95},
	"crypt": {"file": "bgm_crypt.ogg", "loop": true, "vol": 0.95},
	"boss_1": {"file": "bgm_boss_1.ogg", "loop": true, "vol": 1.0},
	"boss_2": {"file": "bgm_boss_2.ogg", "loop": true, "vol": 1.0},
}
"""
src = rep_exact(src, var_anchor, extra_vars, "member vars")

# 2) audio setup
aud_real = """	# --- audio pool ---
	for i in 24:
		var ap := AudioStreamPlayer.new()
		add_child(ap)
		audio_players.append(ap)"""
aud_new = aud_real + """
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
			bird_streams.append(load(bird_p))"""
src = rep_exact(src, aud_real, aud_new, "setup audio")

# 3) _process hook
proc_anchor = "\t_update_camera(rdelta)\n\tif state == \"hub\" or state == \"story\":"
proc_new = "\t_update_camera(rdelta)\n\t_tick_music(rdelta)\n\tif state == \"hub\" or state == \"story\":"
src = rep_exact(src, proc_anchor, proc_new, "_process tick_music")

# 4) sfx_variants overrides (non-combat only; P6 combat pools untouched)
dash_line = '\tsfx_variants["sfx_dash"] = _seq_files("air_whoosh_", [1, 2, 3]) + ["air_move.wav"]\n'


def gd_arr(files):
    return "[" + ", ".join('"%s"' % f for f in files) + "]"


variant_lines = [dash_line, "\t# ---- P7 非战斗系统/界面/修炼音效替换为 GitHub CC0 实录拟音（拳脚刀剑与五法术战斗池保持不动） ----\n"]
key_map = {
    "sfx_ui": "ui_tap",
    "sfx_card": "scroll",
    "sfx_pickup": "gem",
    "sfx_levelup": "levelup",
    "sfx_wave": "wave_horn",
    "sfx_win": "win",
    "sfx_lose": "lose",
    "sfx_hurt": "hurt",
    "sfx_die": "die",
    "sfx_shop": "shop",
    "sfx_coins": "coins",
    "sfx_forge": "forge",
    "sfx_bell": "bell",
    "sfx_treasure": "treasure",
    "sfx_portal": "portal",
    "sfx_confirm": "confirm",
    "sfx_equip": "equip",
    "sfx_relic_chime": "relic_chime",
    "sfx_heal_pickup": "heal_bottle",
    "sfx_wood_deny": "wood_deny",
}
for k, pkey in key_map.items():
    assert pkey in POOLS and len(POOLS[pkey]) > 0, "missing pool " + pkey
    variant_lines.append('\tsfx_variants["%s"] = %s\n' % (k, gd_arr(POOLS[pkey])))
src = rep_exact(src, dash_line, "".join(variant_lines), "sfx_variants overrides")

# 5) BGM / ambience manager functions before PICKUPS section
pickups_anchor = "\n\n# ===========================================================================\n# PICKUPS\n# ==========================================================================="
bgm_funcs = """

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
"""
src = rep_exact(src, pickups_anchor, bgm_funcs + pickups_anchor, "insert bgm functions")

# 6) semantic call-site replacements (function-scoped exact)
func_repl = [
    ("_enter_hub", 'sfx("sfx_wave", 0.4, 0.9)', 'sfx("sfx_bell", 0.52, 1.0)'),
    ("_hub_unlock_relic", 'sfx("sfx_levelup", 0.7)', 'sfx("sfx_relic_chime", 0.75)'),
    ("_hub_equip_relic", 'sfx("sfx_card", 0.7)', 'sfx("sfx_equip", 0.75)'),
    ("_hub_unequip_relic", 'sfx("sfx_card", 0.5, 0.9)', 'sfx("sfx_equip", 0.6, 1.05)'),
    ("_do_forge", 'sfx("sfx_sword_ring", 0.72, 0.9 + 0.05 * float(lv))', 'sfx("sfx_forge", 0.9, 0.92 + 0.03 * float(lv))'),
    ("_wave_prepare", 'sfx("sfx_wave", 0.55)', 'sfx("sfx_wave", 0.68)'),
    ("_wave_cleared", 'sfx("sfx_pickup", 0.55, 1.15)', 'sfx("sfx_coins", 0.65, 1.0)'),
    ("enter_secret_realm", 'sfx("sfx_wave", 0.65, 0.9)', 'sfx("sfx_portal", 0.75, 1.0)'),
    ("_secret_realm_cleared", 'sfx("sfx_levelup", 0.8, 1.05)', 'sfx("sfx_treasure", 0.85, 1.0)'),
    ("_shop_buy", 'sfx("sfx_card", 0.8)', 'sfx("sfx_shop", 0.85)'),
    ("_shop_heal", 'sfx("sfx_pickup", 0.7, 1.1)', 'sfx("sfx_heal_pickup", 0.7)'),
    ("_shop_reroll", 'sfx("sfx_card", 0.6, 1.1)', 'sfx("sfx_shop", 0.6, 1.15)'),
    ("_tick_pickups", 'sfx("sfx_pickup", 0.6, 0.95)', 'sfx("sfx_heal_pickup", 0.5, 1.0)'),
    ("_choose_card", 'sfx("sfx_card", 0.8)', 'sfx("sfx_confirm", 0.9)'),
    ("_apply_elixir", 'sfx("sfx_levelup", 0.42, 1.15)', 'sfx("sfx_relic_chime", 0.38, 1.05)'),
    ("pet_auto_attack", 'sfx("sfx_pickup", 0.26, 1.3)', 'sfx("sfx_punch_whoosh", 0.13, 1.45)'),
    ("pet_cast_ult", 'sfx("sfx_levelup", 0.55, 1.12)', 'sfx("sfx_relic_chime", 0.55, 1.1)'),
    ("try_cast_relic", 'sfx("sfx_card", 0.55, 1.1)', 'sfx("sfx_relic_chime", 0.45, 1.1)'),
]
for fn, o, n in func_repl:
    src = replace_in_func(src, fn, o, n)

hsrc = open(HP, encoding="utf-8").read()
hsrc = rep_exact(hsrc, 'main.sfx("sfx_ui", 0.35, 0.7)', 'main.sfx("sfx_wood_deny", 0.45, 1.0)', "hero sword qi deny sfx")

# write both only after all assertions passed
open(MP, "w", encoding="utf-8", newline="\n").write(src)
open(HP, "w", encoding="utf-8", newline="\n").write(hsrc)
print("P7 audio patch applied successfully: main.gd and hero.gd written.")
