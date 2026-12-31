import io

MAIN = r"E:\GODOT\InkImmortal\scripts\main.gd"


def apply_patch(path, pairs):
    with io.open(path, "r", encoding="utf-8") as f:
        s = f.read()
    for i, (old, new) in enumerate(pairs):
        cnt = s.count(old)
        if cnt != 1:
            raise RuntimeError(f"{path} pair #{i} expected count=1 got {cnt}: {old[:120]!r}")
    for old, new in pairs:
        s = s.replace(old, new, 1)
    with io.open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(s)
    print(f"Patched {path}: {len(pairs)} replacements OK")


main_pairs = [
    ("\tfor i in 14:\n\t\tvar ap := AudioStreamPlayer.new()",
     "\tfor i in 24:\n\t\tvar ap := AudioStreamPlayer.new()"),
    # melee_arc punch & sword impact audio
    (
        "\t\t\tpunch(0.52 if big else 0.32, d)\n\t\t\tsfx(\"sfx_hit\", 0.85 if big else 0.62, rng.randf_range(0.82, 0.95) if big else rng.randf_range(0.92, 1.05))\n\t\t\tif big:\n\t\t\t\tsfx(\"sfx_slash\", 0.34, 0.62)\n\t\telse:\n\t\t\thitstop((0.105 if big else 0.055) + crit_bonus)\n\t\t\tshake(0.42 if big else 0.24)\n\t\t\tpunch(0.36 if big else 0.2, d)\n\t\t\tsfx(\"sfx_sword_hit\", 0.62 if big else 0.48, rng.randf_range(0.92, 1.06))",
        "\t\t\tpunch(0.52 if big else 0.32, d)\n\t\t\tif big:\n\t\t\t\tsfx(\"sfx_punch_heavy\", 0.92, rng.randf_range(0.88, 1.02))\n\t\t\t\tsfx(\"sfx_heavy_thud\", 0.35, 0.95)\n\t\t\telse:\n\t\t\t\tsfx(\"sfx_punch_impact\", 0.86, rng.randf_range(0.94, 1.08))\n\t\telse:\n\t\t\thitstop((0.105 if big else 0.055) + crit_bonus)\n\t\t\tshake(0.42 if big else 0.24)\n\t\t\tpunch(0.36 if big else 0.2, d)\n\t\t\tsfx(\"sfx_sword_hit\", 0.72 if big else 0.58, rng.randf_range(0.94, 1.06))"
    ),
    # chain lightning crackle
    (
        "\t\tsfx(\"sfx_thunder\", 0.32, 1.42)",
        "\t\tsfx(\"sfx_thunder\", 0.28, 1.42)\n\t\tsfx(\"sfx_electric_zap\", 0.38, rng.randf_range(1.05, 1.25))"
    ),
    # sfx pool system
    (
        """func sfx(sfx_name: String, vol: float = 1.0, pitch: float = 1.0) -> void:
\tif not stream_cache.has(sfx_name):
\t\tvar p := "res://assets/audio/%s.wav" % sfx_name
\t\tif ResourceLoader.exists(p):
\t\t\tstream_cache[sfx_name] = load(p)
\t\telse:
\t\t\tstream_cache[sfx_name] = null
\tvar st = stream_cache[sfx_name]
\tif st == null or audio_players.is_empty():
\t\treturn""",
        """const SFX_LIB_DIR := "res://assets/audio/sfx_lib/"
var sfx_variants: Dictionary = {}
var _last_sfx_pick: Dictionary = {}


func _seq_files(prefix: String, nums: Array) -> Array:
\tvar out: Array = []
\tfor n in nums:
\t\tout.append("%s%d.wav" % [prefix, int(n)])
\treturn out


func _ensure_sfx_variants() -> void:
\tif not sfx_variants.is_empty():
\t\treturn
\t# 拳脚：布料甩风声 + 空气破风声；命中 = Kenney 冲击拳肉闷响 + Fresh Meat 真实肉响
\tsfx_variants["sfx_punch_whoosh"] = _seq_files("cloth_", [1, 2, 3]) + _seq_files("air_whoosh_", [1, 2, 3])
\tsfx_variants["sfx_punch_impact"] = _seq_files("punch_med_", [0, 1, 2, 3, 4]) + _seq_files("meat_", [1, 2, 3, 4])
\tsfx_variants["sfx_punch_heavy"] = _seq_files("punch_heavy_", [0, 1, 2, 3, 4])
\tsfx_variants["sfx_meat"] = _seq_files("meat_", [1, 2, 3, 4])
\tsfx_variants["sfx_heavy_thud"] = _seq_files("heavy_thud_", [0, 1])
\t# 刀剑：Katana / Sabre / Axe 真实挥剑破空（多连录自动切单招）；拔刀 = 快拔刀 + 慢拔刀 + 出鞘金属摩擦
\tsfx_variants["sfx_sword_swing"] = _seq_files("katana_swing_", [1, 2, 3]) + _seq_files("sabre_swing_", [1, 2, 3, 4]) + _seq_files("axe_swing_", [1, 2, 3, 4])
\tsfx_variants["sfx_sword_draw"] = ["katana_draw_fast_1.wav", "katana_draw_fast_2.wav", "katana_draw_slow_1.wav"] + _seq_files("knife_draw_", [1, 2, 3])
\t# 刀剑交击：17 种真实钢材相击（Medieval Weapon Impacts + StarNinjas Sword Clash）
\tsfx_variants["sfx_steel_clash"] = _seq_files("clash_1_", [1, 2, 3, 4, 5]) + _seq_files("clash_2_", [1, 2, 3, 4]) + _seq_files("clash_3_", [1, 2, 3, 4]) + _seq_files("sword_clash_", [1, 2, 3, 4])
\t# 五行法术：150 Game Effects Sounds（火/冰/木/土/雷）
\tsfx_variants["sfx_fire_cast"] = _seq_files("fire_imp_", [1, 2, 3, 4]) + ["blast_1.wav"]
\tsfx_variants["sfx_ice_cast"] = _seq_files("ice_imp_", [1, 2, 3, 4])
\tsfx_variants["sfx_plant_cast"] = _seq_files("plant_imp_", [1, 2, 3, 4])
\tsfx_variants["sfx_earth_cast"] = _seq_files("earth_imp_", [1, 2, 3, 4]) + ["heavy_thud_0.wav"]
\tsfx_variants["sfx_electric_zap"] = _seq_files("zap_", [1, 2, 3]) + ["light_imp_2.wav"]
\tsfx_variants["sfx_shield_block"] = _seq_files("shield_blk_", [1, 2, 3, 4])
\tsfx_variants["sfx_potion"] = ["potion_take_1_1.wav", "potion_take_1_2.wav", "potion_take_2_1.wav", "potion_take_2_2.wav"]
\tsfx_variants["sfx_step_lib"] = _seq_files("step_stone_", [0, 1, 2, 3, 4])
\t# 旧逻辑 key 映射到真实录制变体（不再使用程序合成音）
\tsfx_variants["sfx_slash"] = ["slice_1.wav", "slice_2.wav", "chop.wav", "katana_swing_1.wav", "sabre_swing_2.wav"]
\tsfx_variants["sfx_sword_hit"] = _seq_files("sword_atk_", [1, 2, 3, 4, 5, 6]) + ["slice_1.wav", "slice_2.wav"]
\tsfx_variants["sfx_hit"] = ["punch_med_0.wav", "punch_med_1.wav", "meat_1.wav", "meat_2.wav"]
\tsfx_variants["sfx_thunder"] = ["thunder_real_1.wav", "light_imp_1.wav", "light_imp_3.wav", "light_imp_4.wav"]
\tsfx_variants["sfx_thunder_ready"] = ["zap_1.wav", "zap_2.wav"]
\tsfx_variants["sfx_dash"] = _seq_files("air_whoosh_", [1, 2, 3]) + ["air_move.wav"]


func _load_sfx_pool(sfx_name: String) -> Array:
\t_ensure_sfx_variants()
\tvar pool: Array = []
\tif sfx_variants.has(sfx_name):
\t\tfor fn in sfx_variants[sfx_name]:
\t\t\tvar lp := SFX_LIB_DIR + str(fn)
\t\t\tif ResourceLoader.exists(lp):
\t\t\t\tvar st: AudioStream = load(lp)
\t\t\t\tif st != null:
\t\t\t\t\tpool.append(st)
\tif pool.is_empty():
\t\tvar p := "res://assets/audio/%s.wav" % sfx_name
\t\tif ResourceLoader.exists(p):
\t\t\tvar st2: AudioStream = load(p)
\t\t\tif st2 != null:
\t\t\t\tpool.append(st2)
\treturn pool


func sfx(sfx_name: String, vol: float = 1.0, pitch: float = 1.0) -> void:
\tif not stream_cache.has(sfx_name):
\t\tstream_cache[sfx_name] = _load_sfx_pool(sfx_name)
\tvar pool: Array = stream_cache[sfx_name]
\tif pool.is_empty() or audio_players.is_empty():
\t\treturn
\tvar idx := rng.randi_range(0, pool.size() - 1)
\tif pool.size() > 1 and int(_last_sfx_pick.get(sfx_name, -1)) == idx:
\t\tidx = (idx + 1 + rng.randi_range(0, pool.size() - 2)) % pool.size()
\t_last_sfx_pick[sfx_name] = idx
\tvar st: AudioStream = pool[idx]
\tif st == null:
\t\treturn"""
    ),
    # elixir consume
    (
        "\thero.play_action(\"U_Consume\", 0.55, 1.85)\n\tsfx(\"sfx_levelup\", 0.6, 1.15)",
        "\thero.play_action(\"U_Consume\", 0.72, 1.25)\n\tsfx(\"sfx_potion\", 0.75, rng.randf_range(0.96, 1.06))\n\tsfx(\"sfx_levelup\", 0.42, 1.15)"
    ),
    # zhuque
    (
        "\thero.play_action(\"U_Spell_Shoot\", 0.30, 1.7)",
        "\thero._snap_face_to_aim()\n\thero.play_action(\"U_Spell_Shoot\", 0.44, 1.15)"
    ),
    (
        "\tsfx(\"sfx_boss_slam\", 0.5, 1.25)\n\tshake(0.34)",
        "\tsfx(\"sfx_fire_cast\", 0.88, rng.randf_range(0.96, 1.06))\n\tsfx(\"sfx_boss_slam\", 0.22, 0.75)\n\tshake(0.34)"
    ),
    # baihu
    (
        "\tschedule(1.2, func() -> void:\n\t\tif is_instance_valid(hero) and not prev_hand and hero.sword_stance_t <= 0.0 and hero.sword_mesh != null:",
        "\thero._snap_face_to_aim()\n\tschedule(1.85, func() -> void:\n\t\tif is_instance_valid(hero) and not prev_hand and hero.sword_stance_t <= 0.0 and hero.sword_mesh != null:"
    ),
    (
        "\tvar locks := [0.26, 0.26, 0.44]\n\tvar spds := [2.2, 2.3, 2.7]\n\tvar tilts := [-28.0, 32.0, 8.0]\n\tfor i in 3:\n\t\tvar idx := i\n\t\tschedule(0.14 * float(idx), func() -> void:",
        "\tvar locks := [0.36, 0.38, 0.52]\n\tvar spds := [1.2, 1.25, 1.15]\n\tvar tilts := [-28.0, 32.0, 8.0]\n\tfor i in 3:\n\t\tvar idx := i\n\t\tschedule(0.30 * float(idx), func() -> void:"
    ),
    (
        "\t\t\tvar dd: Vector3 = hero.face_dir\n\t\t\tdd.y = 0.0\n\t\t\tdd = dd.normalized() if dd.length() > 0.1 else Vector3.FORWARD\n\t\t\thero.rotation.y = atan2(dd.x, dd.z)\n\t\t\thero.play_action(acts[idx], locks[idx], spds[idx], idx > 0)",
        "\t\t\tvar dd: Vector3 = hero.face_dir if idx > 0 else (aim_point - hero.position)\n\t\t\tif idx == 0:\n\t\t\t\thero._snap_face_to_aim()\n\t\t\tdd = hero.face_dir\n\t\t\tdd.y = 0.0\n\t\t\tdd = dd.normalized() if dd.length() > 0.1 else Vector3.FORWARD\n\t\t\thero.rotation.y = atan2(dd.x, dd.z)\n\t\t\thero.action_lock = 0.0\n\t\t\thero.play_action(acts[idx], locks[idx], spds[idx], idx > 0)"
    ),
    (
        "\t\t\tsfx(\"sfx_slash\", 0.5, 1.05 + 0.06 * float(idx)))",
        "\t\t\tsfx(\"sfx_sword_swing\", 0.85, 1.05 + 0.06 * float(idx)))"
    ),
    # qingmu
    (
        "\thero.play_action(\"U_Spell_Enter\", 0.34, 1.5)\n\tif gh != null:\n\t\tgh.seal(hero.position, 6.3, col, 1.7, 6, 0.4)",
        "\thero._snap_face_to_aim()\n\thero.play_action(\"U_Spell_Enter\", 0.42, 1.1)\n\tif gh != null:\n\t\tgh.seal(hero.position, 6.3, col, 1.7, 6, 0.4)"
    ),
    (
        "\tsfx(\"sfx_wave\", 0.5, 1.2)\n\tpunch(0.18)",
        "\tsfx(\"sfx_plant_cast\", 0.85, rng.randf_range(0.96, 1.05))\n\tsfx(\"sfx_sword_ring\", 0.22, 1.4)\n\tpunch(0.18)"
    ),
    # xuanming
    (
        "\thero.play_action(\"U_Throw\", 0.32, 2.6)\n\tif gh != null:\n\t\tgh.ice_nova",
        "\thero._snap_face_to_aim()\n\thero.play_action(\"U_Throw\", 0.48, 1.35)\n\tif gh != null:\n\t\tgh.ice_nova"
    ),
    (
        "\tsfx(\"sfx_dash\", 0.6, 0.8)\n\tshake(0.3)",
        "\tsfx(\"sfx_ice_cast\", 0.9, rng.randf_range(0.96, 1.04))\n\tsfx(\"sfx_dash\", 0.22, 1.1)\n\tshake(0.3)"
    ),
    # zhenyue
    (
        "\thero.play_action(\"U_Ninja_Start\", 0.28, 1.7)\n\tif gh != null:\n\t\tgh.seal(tp, 3.3, col, 0.42, 3, 1.4)\n\tvfx.telegraph(tp, 3.3, 0.35, Color(0.85, 0.7, 0.4))\n\tschedule(0.35, func() -> void:\n\t\tif state != \"playing\":\n\t\t\treturn\n\t\thero.play_action(\"U_Ninja_Land\", 0.36, 2.4, true)",
        "\thero._snap_face_to_aim()\n\thero.play_action(\"U_Ninja_Start\", 0.42, 1.15)\n\tif gh != null:\n\t\tgh.seal(tp, 3.3, col, 0.54, 3, 1.4)\n\tvfx.telegraph(tp, 3.3, 0.46, Color(0.85, 0.7, 0.4))\n\tschedule(0.46, func() -> void:\n\t\tif state != \"playing\":\n\t\t\treturn\n\t\thero.action_lock = 0.0\n\t\thero.play_action(\"U_Ninja_Land\", 0.55, 1.2, true)"
    ),
    (
        "\t\tsfx(\"sfx_boss_slam\", 0.55, 1.15)\n\t\tshake(0.4)",
        "\t\tsfx(\"sfx_earth_cast\", 0.95, rng.randf_range(0.95, 1.04))\n\t\tsfx(\"sfx_boss_slam\", 0.3, 0.75)\n\t\tshake(0.4)"
    ),
]

apply_patch(MAIN, main_pairs)
