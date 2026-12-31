import io

HERO = r"E:\GODOT\InkImmortal\scripts\hero.gd"


def apply_patch(path, pairs):
    with io.open(path, "r", encoding="utf-8") as f:
        s = f.read()
    for i, (old, new) in enumerate(pairs):
        cnt = s.count(old)
        if cnt != 1:
            raise RuntimeError(f"pair #{i} expected count=1 got {cnt}: {old[:120]!r}")
    for old, new in pairs:
        s = s.replace(old, new, 1)
    with io.open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(s)
    print(f"Patched {path}: {len(pairs)} replacements OK")


hero_pairs = [
    ("var move_speed := 6.3", "var move_speed := 4.3"),
    ("\tmove_speed = 6.3\n", "\tmove_speed = 4.3 + 0.04 * float(lvl_dict.get(\"cult\", 1))\n"),
    ("const ACCEL := 34.0\nconst DECEL := 42.0", "const ACCEL := 26.0\nconst DECEL := 50.0"),
    ('const ACTION_SPEED := {"Punch1": 1.95, "Punch2": 1.8, "Kick3": 1.7, "DrawSword": 1.3, "Sheathe": 1.35, "Attack1": 1.55, "Attack2": 1.55, "Attack3": 1.28, "Cast": 1.05, "Dash": 1.0, "Hit": 1.0}',
     'const ACTION_SPEED := {"Punch1": 1.05, "Punch2": 0.92, "Kick3": 0.92, "DrawSword": 0.95, "Sheathe": 1.05, "Attack1": 0.95, "Attack2": 1.0, "Attack3": 1.0, "Cast": 1.0, "Dash": 1.0, "Hit": 1.0}'),
    ("const FIST_HIT_DELAY := [0.128, 0.139, 0.12]", "const FIST_HIT_DELAY := [0.18, 0.23, 0.24]"),
    ("const INPUT_BUFFER_TIME := 0.20", "const INPUT_BUFFER_TIME := 0.24"),
    ("const SWORD_ATK1_SPEED := 1.85\nconst SWORD_ATK1_HIT := 0.248", "const SWORD_ATK1_SPEED := 0.95\nconst SWORD_ATK1_HIT := 0.35"),
    (
        "\tvar mv := Vector3.ZERO\n\tif input_enabled:\n\t\tmv = _move_input_world()\n\t\tvar fv: Vector3 = main.aim_point - position\n\t\tfv.y = 0.0\n\t\tif fv.length() > 0.25:\n\t\t\tface_dir = fv.normalized()\n\t\t_try_input(mv)",
        "\tvar mv := Vector3.ZERO\n\tif input_enabled:\n\t\tmv = _move_input_world()\n\t\t_update_move_facing(mv, dt)\n\t\t_try_input(mv)"
    ),
    (
        "\t\tvar rate := ACCEL if mv.length() > 0.08 else DECEL\n\t\tif lunge_t > 0.0:\n\t\t\tvar ls: float = minf(lunge_t, dt)\n\t\t\tposition += lunge_dir * lunge_speed * ls\n\t\t\tlunge_t -= dt\n\t\t\tdesired = Vector3.ZERO\n\t\telif action_lock > 0.05:\n\t\t\t# 出拳/拔剑硬直里脚步刹停（由动作本身驱动重心）\n\t\t\tdesired = Vector3.ZERO\n\t\t\trate = DECEL * 1.5",
        "\t\tvar rate := ACCEL if mv.length() > 0.08 else DECEL\n\t\tif lunge_t > 0.0:\n\t\t\tvar ls: float = minf(lunge_t, dt)\n\t\t\tposition += lunge_dir * lunge_speed * ls\n\t\t\tlunge_t -= dt\n\t\t\tdesired = Vector3.ZERO\n\t\telif action_lock > 0.05:\n\t\t\t# 出拳/拔剑硬直里脚步刹停（由动作本身驱动重心）\n\t\t\tdesired = Vector3.ZERO\n\t\t\trate = DECEL * 2.2"
    ),
    (
        "\trotation.y = lerp_angle(rotation.y, target_yaw, clampf(1.0 - exp(-16.0 * dt), 0.0, 1.0))",
        "\trotation.y = lerp_angle(rotation.y, target_yaw, clampf(1.0 - exp(-20.0 * dt), 0.0, 1.0))"
    ),
    (
        "func _try_input(_mv: Vector3) -> void:",
        """func _aim_dir() -> Vector3:
\tif main == null:
\t\treturn face_dir
\tvar fv: Vector3 = main.aim_point - position
\tfv.y = 0.0
\tif fv.length() < 0.06:
\t\treturn face_dir
\treturn fv.normalized()


func _turn_face_toward(target_dir: Vector3, max_rad: float) -> void:
\tif target_dir.length_squared() < 0.0001:
\t\treturn
\tvar cur_a := atan2(face_dir.x, face_dir.z)
\tvar tgt_a := atan2(target_dir.x, target_dir.z)
\tvar diff := wrapf(tgt_a - cur_a, -PI, PI)
\tvar na := cur_a + clampf(diff, -max_rad, max_rad)
\tface_dir = Vector3(sin(na), 0.0, cos(na))


func _update_move_facing(mv: Vector3, dt: float) -> void:
\t# 哈迪斯式朝向状态机：闪避朝位移方向；出手前摇微追踪鼠标；发力/收招锁朝向；自由移动面朝移动方向（消除滑步/太空步）；静止站定对峙鼠标
\tif dash_active > 0.0:
\t\tface_dir = dash_dir
\t\treturn
\tif _hit_t > 0.0:
\t\t_turn_face_toward(_aim_dir(), 11.0 * dt)
\t\treturn
\tif action_lock > 0.0:
\t\treturn
\tif mv.length() > 0.08:
\t\t_turn_face_toward(mv.normalized(), 15.0 * dt)
\telse:
\t\t_turn_face_toward(_aim_dir(), 16.0 * dt)


func _snap_face_to_aim() -> void:
\tface_dir = _aim_dir()


func _try_input(_mv: Vector3) -> void:"""
    ),
    (
        "\tvar slen: float = 0.72 + 0.46 * clampf(spd / 6.4, 0.0, 1.0)\n\t_stride_acc += spd * dt\n\tif _stride_acc >= slen:\n\t\t_stride_acc -= slen\n\t\t_stride_side = -_stride_side\n\t\tif main != null and main.vfx != null:\n\t\t\tvar right: Vector3 = face_dir.cross(Vector3.UP)\n\t\t\tvar fp: Vector3 = position + right * (0.10 * _stride_side) - face_dir * 0.10\n\t\t\tmain.vfx.footstep(fp, right * _stride_side, spd > WALK_MAX_SPEED and not hub_mode)",
        "\tvar slen: float = 0.68 + 0.42 * clampf(spd / 4.3, 0.0, 1.0)\n\t_stride_acc += spd * dt\n\tif _stride_acc >= slen:\n\t\t_stride_acc -= slen\n\t\t_stride_side = -_stride_side\n\t\tif main != null and main.vfx != null:\n\t\t\tvar right: Vector3 = face_dir.cross(Vector3.UP)\n\t\t\tvar fp: Vector3 = position + right * (0.10 * _stride_side) - face_dir * 0.10\n\t\t\tmain.vfx.footstep(fp, right * _stride_side, spd > WALK_MAX_SPEED and not hub_mode)\n\t\tif main != null and main.has_method(\"sfx\") and main.state == \"playing\":\n\t\t\tmain.sfx(\"sfx_step_lib\", 0.13 if hub_mode else 0.16, randf_range(0.9, 1.12))"
    ),
    (
        "\t# 探手搭柄：剑仍背在身后\n\tplay_action(\"DrawSword\", 0.46, float(ACTION_SPEED[\"DrawSword\"]))\n\tsword_draw_pending = 0.30\n\tmain.sfx(\"sfx_slash\", 0.3, 1.7)",
        "\t# 探手搭柄：剑仍背在身后\n\t_snap_face_to_aim()\n\tplay_action(\"DrawSword\", 0.52, float(ACTION_SPEED[\"DrawSword\"]))\n\tsword_draw_pending = 0.33\n\tmain.sfx(\"sfx_sword_draw\", 0.85, 1.0)"
    ),
    (
        "\tmain.sfx(\"sfx_sword_ring\", 0.85, 1.05)\n",
        "\tmain.sfx(\"sfx_sword_ring\", 0.7, 1.05)\n\tmain.sfx(\"sfx_steel_clash\", 0.28, 1.12)\n"
    ),
    (
        """func _cast_fist_combo() -> void:
\tvar step := atk_idx
\tatk_idx = (atk_idx + 1) % 3
\tatk_chain_t = 0.95
\tvar base_dmg: float = atk_dmg * qi_mult * mult()
\tif step == 2:
\t\t# 第三段 · 右鞭腿侧踹：短促暴冲 + 高伤 + 强击退 + 金色腿风
\t\tatk_t = 0.54
\t\tplay_action("Kick3", 0.34, float(ACTION_SPEED["Kick3"]))
\t\tlunge_t = 0.12
\t\tlunge_dir = face_dir
\t\tlunge_speed = 9.5
\t\t_schedule_hit(float(FIST_HIT_DELAY[2]), _fist_hit_kick.bind(base_dmg))
\telse:
\t\t# 第一段 左刺拳 / 第二段 右重拳：垫步进身，贴身短打
\t\tatk_t = 0.3 if step == 0 else 0.35
\t\tvar aspd: float = float(ACTION_SPEED["Punch1"]) if step == 0 else float(ACTION_SPEED["Punch2"])
\t\tplay_action("Punch1" if step == 0 else "Punch2", 0.2 if step == 0 else 0.24, aspd)
\t\tlunge_t = 0.075 if step == 0 else 0.1
\t\tlunge_dir = face_dir
\t\tlunge_speed = 6.0 if step == 0 else 7.6
\t\t_schedule_hit(float(FIST_HIT_DELAY[step]), _fist_hit_punch.bind(step, base_dmg))""",
        """func _cast_fist_combo() -> void:
\t_snap_face_to_aim()
\tvar step := atk_idx
\tatk_idx = (atk_idx + 1) % 3
\tatk_chain_t = 1.05
\tvar base_dmg: float = atk_dmg * qi_mult * mult()
\tif step == 2:
\t\t# 第三段 · 右鞭腿侧踹：沉胯起势 → 鞭甩命中（脚速峰值帧）→ 收腿回架
\t\tatk_t = 0.64
\t\tplay_action("Kick3", 0.48, float(ACTION_SPEED["Kick3"]))
\t\tlunge_t = 0.15
\t\tlunge_dir = face_dir
\t\tlunge_speed = 4.8
\t\t_schedule_hit(float(FIST_HIT_DELAY[2]), _fist_hit_kick.bind(base_dmg))
\telse:
\t\t# 第一段 左刺拳 / 第二段 右重拳：拧腰送肩前摇 → 击中帧 → 收拳回架
\t\tatk_t = 0.42 if step == 0 else 0.50
\t\tvar aspd: float = float(ACTION_SPEED["Punch1"]) if step == 0 else float(ACTION_SPEED["Punch2"])
\t\tplay_action("Punch1" if step == 0 else "Punch2", 0.28 if step == 0 else 0.36, aspd)
\t\tlunge_t = 0.11 if step == 0 else 0.13
\t\tlunge_dir = face_dir
\t\tlunge_speed = 3.0 if step == 0 else 4.0
\t\t_schedule_hit(float(FIST_HIT_DELAY[step]), _fist_hit_punch.bind(step, base_dmg))
\tmain.sfx("sfx_punch_whoosh", 0.22, 0.85 if step == 2 else 0.95)"""
    ),
    (
        "\tmain.sfx(\"sfx_slash\", 0.22 if step == 0 else 0.28, 1.9 if step == 0 else 1.72)\n",
        "\tmain.sfx(\"sfx_punch_whoosh\", 0.52 if step == 0 else 0.68, randf_range(1.1, 1.28) if step == 0 else randf_range(0.92, 1.05))\n"
    ),
    (
        "\tmain.sfx(\"sfx_slash\", 0.34, 1.5)\n\tmain.vfx.slash_arc(position, face_dir",
        "\tmain.sfx(\"sfx_punch_whoosh\", 0.72, 0.88)\n\tmain.vfx.slash_arc(position, face_dir"
    ),
    (
        """## 剑出鞘后的剑三连（斜劈 → 反撩 → 突刺）+ 剑气纵横
func _cast_sword_combo() -> void:
\tvar step := atk_idx
\tatk_idx = (atk_idx + 1) % 3
\tatk_chain_t = 1.05
\tsword_stance_t = minf(SWORD_STANCE_TIME + 2.0, sword_stance_t + 0.5)
\t_cloth_kick(-face_dir * 2.6 + Vector3(0.0, 1.05, 0.0) + face_dir.cross(Vector3.UP) * (1.5 if step == 1 else -1.5))
\tvar base_dmg: float = atk_dmg * qi_mult * mult()
\tif step == 2:
\t\t# 第三段 · 突刺：前冲 + 高伤 + 长刀光
\t\tatk_t = atk_cd * 1.45
\t\tplay_action("Attack3", 0.34, float(ACTION_SPEED["Attack3"]))
\t\tlunge_t = 0.135
\t\tlunge_dir = face_dir
\t\tlunge_speed = 10.5
\t\tvar center: Vector3 = position + face_dir * 1.15
\t\tmain.melee_arc(center, face_dir, 3.35, 44.0, base_dmg * 1.95, {
\t\t\t"kind": "slash", "hit_vfx": "slash", "knock": 7.0, "big": true, "tilt": 0.0, "arc_span": 150.0,
\t\t})
\t\tmain.vfx.thrust_streak(position, face_dir, 5.2, Color(0.80, 0.97, 1.0, 1.0), 0.22)
\t\tif main.gh != null:
\t\t\tmain.gh.slash(position + Vector3(0, 1.05, 0) + face_dir * 0.9, face_dir, 2.4, 42.0, 0.0, Color(0.62, 0.95, 1.0), 0.26, false, false)
\t\t# 墨金书法斩 · 突刺枪芒
\t\tmain.vfx.slash_card("slash_thrust", position, face_dir, 5.0, false, 0.24, Color(1.0, 0.97, 0.88), 0.0, 1.0, 0.9)
\t\tmain.sfx("sfx_slash", 0.62, 0.86)
\t\tmain.punch(0.20)
\telif step == 0:
\t\t# 第一段 · 斜劈：动捕挥剑（f10..f32 切片，0.458s 落点），命中帧才结算刀光与伤害
\t\tatk_t = 0.42
\t\tplay_action("Attack1", 0.30, SWORD_ATK1_SPEED)
\t\t_schedule_hit(SWORD_ATK1_HIT, _sword_slash_hit.bind(0, -20.0, base_dmg))
\telse:
\t\t# 第二段 · 反撩：旧脚本动作 + 反手翻腕金弧
\t\tatk_t = atk_cd
\t\tplay_action("Attack2", 0.24, float(ACTION_SPEED["Attack1"]))
\t\t_sword_slash_hit(1, 16.0, base_dmg)
\t# 剑气激荡（远程剑罡）
\tvar count := 1 + atk_extra
\tvar spread_total := deg_to_rad(11.0 * float(count - 1))
\tfor i in count:
\t\tvar a := 0.0
\t\tif count > 1:
\t\t\ta = lerpf(-spread_total * 0.5, spread_total * 0.5, float(i) / float(count - 1))
\t\tvar d := face_dir.rotated(Vector3.UP, a)
\t\tvar start := position + Vector3(0, 0.95, 0) + d * 0.95
\t\tmain.spawn_shot("sword_qi", start, d, {
\t\t\t"speed": 18.5 if step == 2 else 17.5, "life": 0.80, "radius": 0.9 * atk_size,
\t\t\t"dmg": base_dmg * (0.9 if step == 2 else 0.72), "pierce": atk_pierce, "size": atk_size * (1.25 if step == 2 else 1.0),
\t\t})
\tmain.vfx.sword_qi_cast(position, face_dir, step == 2)


## 挥剑命中帧：墨金书法斩 · 斜劈（正手金弧）/ 反撩（反手镜像金弧）+ 弧形判定 + 破风声
func _sword_slash_hit(step: int, tilt: float, base_dmg: float) -> void:
\tif main.gh != null:
\t\tmain.gh.slash(position + Vector3(0, 1.08, 0) + face_dir * 0.25, face_dir, 3.2, 128.0, -24.0 if step == 0 else 22.0,
\t\t\tColor(0.72, 0.94, 1.0) if step == 0 else Color(1.0, 0.84, 0.45), 0.3, step == 1, false)
\tmain.vfx.slash_card("slash_gold", position, face_dir, 3.8, step == 1, 0.30, Color(1.0, 0.97, 0.9), 16.0 if step == 0 else -16.0)
\tmain.melee_arc(position + face_dir * 0.35, face_dir, 2.95, 72.0, base_dmg * 1.15, {
\t\t"kind": "slash", "hit_vfx": "slash", "knock": 4.2, "big": false, "tilt": tilt, "arc_span": 132.0,
\t\t"yaw_extra": -18.0 if step == 0 else 18.0,
\t})
\tmain.sfx("sfx_slash", 0.5, randf_range(0.96, 1.1) if step == 0 else randf_range(1.06, 1.2))""",
        """## 剑出鞘后的剑三连（斜劈 → 反撩 → 突刺）+ 剑气纵横
func _cast_sword_combo() -> void:
\t_snap_face_to_aim()
\tvar step := atk_idx
\tatk_idx = (atk_idx + 1) % 3
\tatk_chain_t = 1.1
\tsword_stance_t = minf(SWORD_STANCE_TIME + 2.0, sword_stance_t + 0.5)
\t_cloth_kick(-face_dir * 2.2 + Vector3(0.0, 1.05, 0.0) + face_dir.cross(Vector3.UP) * (1.5 if step == 1 else -1.5))
\tvar base_dmg: float = atk_dmg * qi_mult * mult()
\tif step == 2:
\t\t# 第三段 · 突刺：后撤蓄劲压剑 → 弓步突刺命中 → 定势收势
\t\tatk_t = maxf(atk_cd * 1.45, 0.66)
\t\tplay_action("Attack3", 0.56, float(ACTION_SPEED["Attack3"]))
\t\tlunge_t = 0.18
\t\tlunge_dir = face_dir
\t\tlunge_speed = 5.4
\t\t_schedule_hit(0.28, _sword_thrust_hit.bind(base_dmg))
\telif step == 0:
\t\t# 第一段 · 斜劈：高举过顶前摇 → 刀锋峰值落点结算 → 顺势收刀
\t\tatk_t = 0.64
\t\tplay_action("Attack1", 0.54, SWORD_ATK1_SPEED)
\t\t_schedule_hit(SWORD_ATK1_HIT, _sword_slash_hit.bind(0, -20.0, base_dmg))
\telse:
\t\t# 第二段 · 反撩：翻腕沉刃前摇 → 反手撩刃金弧 → 回身收势
\t\tatk_t = 0.56
\t\tplay_action("Attack2", 0.44, float(ACTION_SPEED["Attack2"]))
\t\tlunge_t = 0.11
\t\tlunge_dir = face_dir
\t\tlunge_speed = 3.4
\t\t_schedule_hit(0.21, _sword_slash_hit.bind(1, 16.0, base_dmg))


func _sword_thrust_hit(base_dmg: float) -> void:
\tlunge_dir = face_dir
\tlunge_t = 0.09
\tlunge_speed = 4.2
\tvar center: Vector3 = position + face_dir * 1.15
\tmain.sfx("sfx_sword_swing", 0.9, 0.92)
\tmain.melee_arc(center, face_dir, 3.35, 44.0, base_dmg * 1.95, {
\t\t"kind": "slash", "hit_vfx": "slash", "knock": 7.0, "big": true, "tilt": 0.0, "arc_span": 150.0,
\t})
\tmain.vfx.thrust_streak(position, face_dir, 5.2, Color(0.80, 0.97, 1.0, 1.0), 0.26)
\tif main.gh != null:
\t\tmain.gh.slash(position + Vector3(0, 1.05, 0) + face_dir * 0.9, face_dir, 2.4, 42.0, 0.0, Color(0.62, 0.95, 1.0), 0.30, false, false)
\tmain.vfx.slash_card("slash_thrust", position, face_dir, 5.0, false, 0.30, Color(1.0, 0.97, 0.88), 0.0, 1.0, 0.9)
\tmain.punch(0.20)
\t_spawn_sword_qi(2, base_dmg)


## 挥剑命中帧：墨金书法斩 · 斜劈（正手金弧）/ 反撩（反手镜像金弧）+ 弧形判定 + 破风声
func _sword_slash_hit(step: int, tilt: float, base_dmg: float) -> void:
\tlunge_dir = face_dir
\tlunge_t = 0.1
\tlunge_speed = 2.4
\tmain.sfx("sfx_sword_swing", 0.85 if step == 0 else 0.95, randf_range(0.92, 1.04) if step == 0 else randf_range(1.04, 1.12))
\tif main.gh != null:
\t\tmain.gh.slash(position + Vector3(0, 1.08, 0) + face_dir * 0.25, face_dir, 3.2, 128.0, -24.0 if step == 0 else 22.0,
\t\t\tColor(0.72, 0.94, 1.0) if step == 0 else Color(1.0, 0.84, 0.45), 0.34, step == 1, false)
\tmain.vfx.slash_card("slash_gold", position, face_dir, 3.8, step == 1, 0.34, Color(1.0, 0.97, 0.9), 16.0 if step == 0 else -16.0)
\tmain.melee_arc(position + face_dir * 0.35, face_dir, 2.95, 72.0, base_dmg * 1.15, {
\t\t"kind": "slash", "hit_vfx": "slash", "knock": 4.2, "big": false, "tilt": tilt, "arc_span": 132.0,
\t\t"yaw_extra": -18.0 if step == 0 else 18.0,
\t})
\tmain.punch(0.12)
\t_spawn_sword_qi(step, base_dmg)


func _spawn_sword_qi(step: int, base_dmg: float) -> void:
\tvar count := 1 + atk_extra
\tvar spread_total := deg_to_rad(11.0 * float(count - 1))
\tfor i in count:
\t\tvar a := 0.0
\t\tif count > 1:
\t\t\ta = lerpf(-spread_total * 0.5, spread_total * 0.5, float(i) / float(count - 1))
\t\tvar d := face_dir.rotated(Vector3.UP, a)
\t\tvar start := position + Vector3(0, 0.95, 0) + d * 0.95
\t\tmain.spawn_shot("sword_qi", start, d, {
\t\t\t"speed": 17.0 if step == 2 else 15.5, "life": 0.95, "radius": 0.9 * atk_size,
\t\t\t"dmg": base_dmg * (0.9 if step == 2 else 0.72), "pierce": atk_pierce, "size": atk_size * (1.25 if step == 2 else 1.0),
\t\t})
\tmain.vfx.sword_qi_cast(position, face_dir, step == 2)"""
    ),
    (
        "\tplay_action(\"U_Throw\", 0.44, 1.75)",
        "\tplay_action(\"U_Throw\", 0.52, 1.2)"
    ),
    (
        "\t\tmain.gh.seal(target, thunder_radius * 0.92, Color(0.65, 0.9, 1.0), 0.5, 4, 1.4)\n\t\tmain.gh.cast_ring(position + Vector3(0, 1.5, 0), Color(0.65, 0.88, 1.0), 2.2, 0.32)\n\tmain.cast_thunder(target, thunder_radius, thunder_dmg * thunder_mult * mult(), 0.42)",
        "\t\tmain.gh.seal(target, thunder_radius * 0.92, Color(0.65, 0.9, 1.0), 0.58, 4, 1.4)\n\t\tmain.gh.cast_ring(position + Vector3(0, 1.5, 0), Color(0.65, 0.88, 1.0), 2.2, 0.40)\n\tmain.cast_thunder(target, thunder_radius, thunder_dmg * thunder_mult * mult(), 0.50)"
    ),
    (
        "\tplay_action(\"U_Spell_Enter\", 0.34, 1.5)\n\t_cloth_kick(Vector3(0, 2.4, 0) + face_dir * 0.8)",
        "\t_snap_face_to_aim()\n\tplay_action(\"U_Spell_Enter\", 0.42, 1.1)\n\t_cloth_kick(Vector3(0, 2.4, 0) + face_dir * 0.8)"
    ),
    (
        "\tmain.sfx(\"sfx_sword_ring\", 0.8)\n\t_spawn_swords()",
        "\tmain.sfx(\"sfx_sword_ring\", 0.55)\n\tmain.sfx(\"sfx_sword_draw\", 0.5, 1.15)\n\t_spawn_swords()"
    ),
    (
        """func _cast_dash(mv: Vector3) -> void:
\tdash_t = dash_cd
\tvar dd := mv if mv.length() > 0.15 else face_dir
\tdash_dir = dd.normalized()
\tdash_speed = 6.4 / 0.24
\tdash_active = 0.24
\tdash_trail_t = 0.0
\tdash_hit.clear()
\tinvuln_t = maxf(invuln_t, 0.34)
\tif _sword_in_hand:
\t\tplay_action("U_Sword_Dash", 0.25, 2.2)
\telse:
\t\tplay_action("U_Roll", 0.28, 2.6)
\tmain.sfx("sfx_dash", 0.7)""",
        """func _cast_dash(mv: Vector3) -> void:
\tdash_t = dash_cd
\tvar dd := mv if mv.length() > 0.15 else face_dir
\tdash_dir = dd.normalized()
\tface_dir = dash_dir
\tdash_speed = 3.6 / 0.30
\tdash_active = 0.30
\tdash_trail_t = 0.0
\tdash_hit.clear()
\tinvuln_t = maxf(invuln_t, 0.36)
\tif _sword_in_hand:
\t\tplay_action("U_Sword_Dash", 0.32, 1.7)
\telse:
\t\tplay_action("U_Roll", 0.32, 1.9)
\tmain.sfx("sfx_dash", 0.6, 1.05)"""
    ),
    (
        """func _cast_heavy_strike() -> void:
\theavy_t = 0.78 if not _sword_in_hand else 1.05
\tvar base_dmg: float = atk_dmg * qi_mult * mult()
\tlunge_t = 0.12
\tlunge_dir = face_dir
\tlunge_speed = 8.8
\tif _sword_in_hand:
\t\tsword_stance_t = minf(SWORD_STANCE_TIME + 1.0, sword_stance_t + 0.4)
\t\tplay_action("U_Sword_Heavy", 0.48, 1.55)
\t\t_cloth_kick(-face_dir * 3.2 + Vector3(0.0, 1.3, 0.0) + face_dir.cross(Vector3.UP) * 1.8)
\t\t_schedule_hit(0.24, _heavy_sword_hit.bind(base_dmg))
\telse:
\t\tatk_t = 0.46
\t\tplay_action("U_Melee_Hook", 0.36, 1.3)
\t\t_cloth_kick(-face_dir * 2.8 + Vector3(0.0, 1.1, 0.0) + face_dir.cross(Vector3.UP) * 1.6)
\t\t_schedule_hit(0.15, _heavy_fist_hit.bind(base_dmg))""",
        """func _cast_heavy_strike() -> void:
\t_snap_face_to_aim()
\theavy_t = 0.92 if not _sword_in_hand else 1.15
\tvar base_dmg: float = atk_dmg * qi_mult * mult()
\tlunge_t = 0.14
\tlunge_dir = face_dir
\tlunge_speed = 4.2
\tif _sword_in_hand:
\t\tsword_stance_t = minf(SWORD_STANCE_TIME + 1.0, sword_stance_t + 0.4)
\t\tplay_action("U_Sword_Heavy", 0.62, 1.15)
\t\t_cloth_kick(-face_dir * 3.2 + Vector3(0.0, 1.3, 0.0) + face_dir.cross(Vector3.UP) * 1.8)
\t\t_schedule_hit(0.30, _heavy_sword_hit.bind(base_dmg))
\telse:
\t\tatk_t = 0.56
\t\tplay_action("U_Melee_Hook", 0.50, 1.05)
\t\t_cloth_kick(-face_dir * 2.8 + Vector3(0.0, 1.1, 0.0) + face_dir.cross(Vector3.UP) * 1.6)
\t\t_schedule_hit(0.20, _heavy_fist_hit.bind(base_dmg))
\t\tmain.sfx("sfx_punch_whoosh", 0.4, 0.8)"""
    ),
    ("\tmain.sfx(\"sfx_boss_slam\", 0.32, 1.55)", "\tmain.sfx(\"sfx_heavy_thud\", 0.55, 0.9)"),
    ("\tmain.sfx(\"sfx_slash\", 0.62, 0.88)", "\tmain.sfx(\"sfx_sword_swing\", 0.95, 0.86)"),
    (
        "\tplay_action(\"U_Sword_Block\", 0.38, 2.4)\n\tinvuln_t = maxf(invuln_t, 0.52)\n\t_cloth_kick(face_dir * 2.4 + Vector3(0, 1.2, 0))\n\tmain.sfx(\"sfx_sword_ring\", 0.55, 1.3)",
        "\t_snap_face_to_aim()\n\tplay_action(\"U_Sword_Block\", 0.46, 1.55)\n\tinvuln_t = maxf(invuln_t, 0.52)\n\t_cloth_kick(face_dir * 2.4 + Vector3(0, 1.2, 0))\n\tmain.sfx(\"sfx_steel_clash\", 0.78, 1.02)\n\tmain.sfx(\"sfx_shield_block\", 0.6, 1.0)"
    ),
    (
        "\t\t\tsp = clampf(spd / NAT_WALK, 0.6, 1.6)\n\t\telse:\n\t\t\twant = \"Run\"\n\t\t\tsp = clampf(spd / NAT_RUN, 0.68, 2.6)",
        "\t\t\tsp = clampf(spd / NAT_WALK, 0.5, 1.65)\n\t\telse:\n\t\t\twant = \"Run\"\n\t\t\tsp = clampf(spd / NAT_RUN, 0.6, 2.4)"
    ),
]
apply_patch(HERO, hero_pairs)
