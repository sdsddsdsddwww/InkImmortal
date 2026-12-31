import os, shutil

SCRIPTS = r"E:\GODOT\InkImmortal\scripts"
BAK = r"E:\GODOT\temp\p8_backup"
os.makedirs(BAK, exist_ok=True)
for f in ["hero.gd", "main.gd", "enemy.gd"]:
    src = os.path.join(SCRIPTS, f)
    dst = os.path.join(BAK, f)
    if not os.path.exists(dst):
        shutil.copy2(src, dst)


def apply(path, edits):
    with open(path, "r", encoding="utf-8") as f:
        t = f.read()
    for i, (old, new) in enumerate(edits):
        cnt = t.count(old)
        assert cnt == 1, f"{os.path.basename(path)} edit #{i} expected 1 match, got {cnt}: {old[:90]!r}"
        t = t.replace(old, new, 1)
    with open(path, "w", encoding="utf-8") as f:
        f.write(t)
    print(f"OK {os.path.basename(path)}: {len(edits)} edits applied")


# ================= HERO =================
hero_edits = [
    (
        'const ACTION_SPEED := {"Punch1": 1.05, "Punch2": 0.92, "Kick3": 0.92, "DrawSword": 0.95, "Sheathe": 1.05, "Attack1": 0.95, "Attack2": 1.0, "Attack3": 1.0, "Cast": 1.0, "Dash": 1.0, "Hit": 1.0}',
        'const ACTION_SPEED := {"Punch1": 1.15, "Punch2": 1.04, "Kick3": 1.0, "DrawSword": 0.95, "Sheathe": 1.05, "Attack1": 0.98, "Attack2": 1.05, "Attack3": 1.05, "Cast": 1.0, "Dash": 1.0, "Hit": 1.0}',
    ),
    ('const FIST_HIT_DELAY := [0.18, 0.23, 0.24]', 'const FIST_HIT_DELAY := [0.16, 0.21, 0.23]'),
    ('const SWORD_ATK1_HIT := 0.35', 'const SWORD_ATK1_HIT := 0.32'),
    (
        '''func _snap_face_to_aim() -> void:
	face_dir = _aim_dir()
''',
        '''func _snap_face_to_aim() -> void:
	face_dir = _aim_dir()


## 哈迪斯/墨境式软锁敌磁吸：附近扇形内有妖物时把拳锋/剑锋吸向最近目标（贴身目标放宽角度自动缠斗）
func _soft_aim(mrange: float, cone_deg: float) -> void:
	if main == null:
		return
	var best: Node3D = null
	var best_score := 999999.0
	var half_c := deg_to_rad(cone_deg)
	for e in main.enemies:
		if e == null or not is_instance_valid(e) or e.dead:
			continue
		var d: Vector3 = e.position - position
		d.y = 0.0
		var dist := d.length()
		if dist > mrange or dist < 0.05:
			continue
		var ang := acos(clampf(face_dir.dot(d / dist), -1.0, 1.0))
		var allowed := half_c
		if dist < 2.3:
			allowed = deg_to_rad(118.0)
		if ang > allowed:
			continue
		var score := dist + rad_to_deg(ang) * 0.022
		if score < best_score:
			best_score = score
			best = e
	if best != null:
		var td: Vector3 = best.position - position
		td.y = 0.0
		if td.length_squared() > 0.001:
			face_dir = td.normalized()


## 贴身突进步幅：目标在理想接触距离之外就多垫步贴上去，贴脸只进小半步；空挥也保留小重心前送
func _closing_step(ideal_dist: float, max_step: float) -> float:
	var step := max_step * 0.40
	if main == null:
		return step
	for e in main.enemies:
		if e == null or not is_instance_valid(e) or e.dead:
			continue
		var v: Vector3 = e.position - position
		v.y = 0.0
		var dist := v.length()
		if dist > 5.2 or dist < 0.05:
			continue
		var ang := acos(clampf(face_dir.dot(v / dist), -1.0, 1.0))
		if ang > deg_to_rad(52.0):
			continue
		step = maxf(step, clampf(dist - ideal_dist, 0.0, max_step))
	return step


## 短促冲步推进（可用于命中后的穿身跟进）
func _push_lunge(dist: float, dur: float) -> void:
	if dur <= 0.001 or dist <= 0.0:
		return
	lunge_dir = face_dir
	lunge_t = dur
	lunge_speed = dist / dur
''',
    ),
    (
        '''func _cast_fist_combo() -> void:
	_snap_face_to_aim()
	var step := atk_idx
	atk_idx = (atk_idx + 1) % 3
	atk_chain_t = 1.05
	var base_dmg: float = atk_dmg * qi_mult * mult()
	if step == 2:
		# 第三段 · 右鞭腿侧踹：沉胯起势 → 鞭甩命中（脚速峰值帧）→ 收腿回架
		atk_t = 0.64
		play_action("Kick3", 0.48, float(ACTION_SPEED["Kick3"]))
		lunge_t = 0.15
		lunge_dir = face_dir
		lunge_speed = 4.8
		_schedule_hit(float(FIST_HIT_DELAY[2]), _fist_hit_kick.bind(base_dmg))
	else:
		# 第一段 左刺拳 / 第二段 右重拳：拧腰送肩前摇 → 击中帧 → 收拳回架
		atk_t = 0.42 if step == 0 else 0.50
		var aspd: float = float(ACTION_SPEED["Punch1"]) if step == 0 else float(ACTION_SPEED["Punch2"])
		play_action("Punch1" if step == 0 else "Punch2", 0.28 if step == 0 else 0.36, aspd)
		lunge_t = 0.11 if step == 0 else 0.13
		lunge_dir = face_dir
		lunge_speed = 3.0 if step == 0 else 4.0
		_schedule_hit(float(FIST_HIT_DELAY[step]), _fist_hit_punch.bind(step, base_dmg))
	main.sfx("sfx_punch_whoosh", 0.22, 0.85 if step == 2 else 0.95)''',
        '''func _cast_fist_combo() -> void:
	_snap_face_to_aim()
	_soft_aim(4.8, 60.0)
	var step := atk_idx
	atk_idx = (atk_idx + 1) % 3
	atk_chain_t = 1.05
	var base_dmg: float = atk_dmg * qi_mult * mult()
	if step == 2:
		# 第三段 · 右鞭腿侧踹：沉胯起势 → 垫步鞭甩命中 → 收腿回架
		atk_t = 0.62
		play_action("Kick3", 0.44, float(ACTION_SPEED["Kick3"]))
		lunge_t = 0.14
		lunge_dir = face_dir
		lunge_speed = _closing_step(1.35, 1.50) / lunge_t
		_schedule_hit(float(FIST_HIT_DELAY[2]), _fist_hit_kick.bind(base_dmg))
	else:
		# 第一段 左刺拳 / 第二段 右重拳：拧腰送肩前摇 → 垫步打出穿透力 → 击中帧 → 收拳回架
		atk_t = 0.40 if step == 0 else 0.48
		var aspd: float = float(ACTION_SPEED["Punch1"]) if step == 0 else float(ACTION_SPEED["Punch2"])
		play_action("Punch1" if step == 0 else "Punch2", 0.26 if step == 0 else 0.34, aspd)
		lunge_t = 0.11 if step == 0 else 0.13
		lunge_dir = face_dir
		lunge_speed = _closing_step(1.32 if step == 0 else 1.42, 1.20 if step == 0 else 1.38) / lunge_t
		_schedule_hit(float(FIST_HIT_DELAY[step]), _fist_hit_punch.bind(step, base_dmg))
	# 起手只播轻微衣袖风声，命中闷响留给接触帧分层爆发（避免破风声盖过肉搏声）
	main.sfx("sfx_punch_whoosh", 0.16, 0.90 if step == 2 else 1.02)''',
    ),
    (
        '''func _fist_hit_punch(step: int, base_dmg: float) -> void:
	main.sfx("sfx_punch_whoosh", 0.52 if step == 0 else 0.68, randf_range(1.1, 1.28) if step == 0 else randf_range(0.92, 1.05))
	var n: int = main.melee_arc(position + face_dir * (0.72 if step == 0 else 0.86), face_dir, 2.0 if step == 0 else 2.2, 54.0 if step == 0 else 66.0, base_dmg * (1.08 if step == 0 else 1.34), {
		"kind": "fist", "hit_vfx": "fist", "knock": 3.0 if step == 0 else 5.2, "big": false, "fist": true,
	})
	if step == 1:
		main.punch(0.14)
	if n > 0:
		_add_sword_charge(2 if n >= 2 else 1)''',
        '''func _fist_hit_punch(step: int, base_dmg: float) -> void:
	var n: int = main.melee_arc(position + face_dir * (0.72 if step == 0 else 0.86), face_dir, 2.05 if step == 0 else 2.25, 56.0 if step == 0 else 68.0, base_dmg * (1.12 if step == 0 else 1.45), {
		"kind": "fist", "hit_vfx": "fist", "knock": 3.8 if step == 0 else 6.6, "big": false, "fist": true,
		"heavy_fist": step == 1,
	})
	if n == 0:
		# 只有空挥才在拳锋落点补一记破风声，命中时纯肉搏闷响不掺水
		main.sfx("sfx_punch_whoosh", 0.38, randf_range(1.12, 1.26) if step == 0 else randf_range(0.94, 1.04))
	else:
		if step == 1:
			_push_lunge(0.26, 0.08)
		_add_sword_charge(2 if n >= 2 else 1)''',
    ),
    (
        '''func _fist_hit_kick(base_dmg: float) -> void:
	main.sfx("sfx_punch_whoosh", 0.72, 0.88)''',
        '''func _fist_hit_kick(base_dmg: float) -> void:''',
    ),
    (
        '''	var n: int = main.melee_arc(position + face_dir * 1.0, face_dir, 2.6, 60.0, base_dmg * 1.95, {
		"kind": "fist", "hit_vfx": "fist", "knock": 8.6, "big": true, "fist": true,
	})
	if n > 0:
		_add_sword_charge(2 if n >= 2 else 1)''',
        '''	var n: int = main.melee_arc(position + face_dir * 1.0, face_dir, 2.65, 62.0, base_dmg * 2.05, {
		"kind": "fist", "hit_vfx": "fist", "knock": 11.2, "big": true, "fist": true, "finisher": true,
	})
	if n > 0:
		_push_lunge(0.36, 0.09)
		_add_sword_charge(2 if n >= 2 else 1)
	else:
		main.sfx("sfx_punch_whoosh", 0.52, 0.86)''',
    ),
    (
        '''func _cast_sword_combo() -> void:
	_snap_face_to_aim()''',
        '''func _cast_sword_combo() -> void:
	_snap_face_to_aim()
	_soft_aim(5.4, 64.0)''',
    ),
    (
        '''		lunge_t = 0.18
		lunge_dir = face_dir
		lunge_speed = 5.4
		_schedule_hit(0.28, _sword_thrust_hit.bind(base_dmg))''',
        '''		lunge_t = 0.16
		lunge_dir = face_dir
		lunge_speed = _closing_step(2.0, 1.75) / lunge_t
		_schedule_hit(0.28, _sword_thrust_hit.bind(base_dmg))''',
    ),
    (
        '''		play_action("Attack1", 0.54, SWORD_ATK1_SPEED)
		_schedule_hit(SWORD_ATK1_HIT, _sword_slash_hit.bind(0, -20.0, base_dmg))''',
        '''		play_action("Attack1", 0.54, SWORD_ATK1_SPEED)
		lunge_t = 0.16
		lunge_dir = face_dir
		lunge_speed = _closing_step(1.65, 1.35) / lunge_t
		_schedule_hit(SWORD_ATK1_HIT, _sword_slash_hit.bind(0, -20.0, base_dmg))''',
    ),
    (
        '''		lunge_t = 0.11
		lunge_dir = face_dir
		lunge_speed = 3.4
		_schedule_hit(0.21, _sword_slash_hit.bind(1, 16.0, base_dmg))''',
        '''		lunge_t = 0.12
		lunge_dir = face_dir
		lunge_speed = _closing_step(1.65, 1.25) / lunge_t
		_schedule_hit(0.20, _sword_slash_hit.bind(1, 16.0, base_dmg))''',
    ),
    (
        '''	main.melee_arc(center, face_dir, 3.35, 44.0, base_dmg * 1.95, {
		"kind": "slash", "hit_vfx": "slash", "knock": 7.0, "big": true, "tilt": 0.0, "arc_span": 150.0,
	})''',
        '''	var n_thrust: int = main.melee_arc(center, face_dir, 3.35, 44.0, base_dmg * 2.05, {
		"kind": "slash", "hit_vfx": "slash", "knock": 8.6, "big": true, "tilt": 0.0, "arc_span": 150.0, "finisher": true,
	})
	if n_thrust > 0:
		_push_lunge(0.30, 0.08)''',
    ),
    (
        '''	lunge_dir = face_dir
	lunge_t = 0.1
	lunge_speed = 2.4
	main.sfx("sfx_sword_swing", 0.85 if step == 0 else 0.95, randf_range(0.92, 1.04) if step == 0 else randf_range(1.04, 1.12))''',
        '''	main.sfx("sfx_sword_swing", 0.85 if step == 0 else 0.95, randf_range(0.92, 1.04) if step == 0 else randf_range(1.04, 1.12))''',
    ),
    (
        '''	main.melee_arc(position + face_dir * 0.35, face_dir, 2.95, 72.0, base_dmg * 1.15, {
		"kind": "slash", "hit_vfx": "slash", "knock": 4.2, "big": false, "tilt": tilt, "arc_span": 132.0,
		"yaw_extra": -18.0 if step == 0 else 18.0,
	})
	main.punch(0.12)''',
        '''	var n_sl: int = main.melee_arc(position + face_dir * 0.35, face_dir, 2.95, 74.0, base_dmg * 1.22, {
		"kind": "slash", "hit_vfx": "slash", "knock": 5.4, "big": false, "tilt": tilt, "arc_span": 132.0,
		"yaw_extra": -18.0 if step == 0 else 18.0,
	})
	if n_sl > 0:
		_push_lunge(0.24, 0.08)''',
    ),
    (
        '''func _heavy_fist_hit(base_dmg: float) -> void:
	main.sfx("sfx_heavy_thud", 0.55, 0.9)
	var n: int = main.melee_arc(position + face_dir * 1.05, face_dir, 2.85, 70.0, base_dmg * 2.45, {
		"kind": "fist", "hit_vfx": "fist", "knock": 9.2, "big": true, "fist": true,
	})''',
        '''func _heavy_fist_hit(base_dmg: float) -> void:
	_soft_aim(5.0, 60.0)
	var n: int = main.melee_arc(position + face_dir * 1.05, face_dir, 2.9, 72.0, base_dmg * 2.55, {
		"kind": "fist", "hit_vfx": "fist", "knock": 12.5, "big": true, "fist": true, "finisher": true,
	})
	if n > 0:
		_push_lunge(0.38, 0.09)
	else:
		main.sfx("sfx_heavy_thud", 0.30, 1.05)''',
    ),
    (
        '''	main.melee_arc(position + face_dir * 0.6, face_dir, 3.5, 80.0, base_dmg * 2.5, {
		"kind": "slash", "hit_vfx": "slash", "knock": 7.5, "big": true, "tilt": -28.0, "arc_span": 150.0,
	})
	main.punch(0.28)''',
        '''	var n_hs: int = main.melee_arc(position + face_dir * 0.6, face_dir, 3.5, 80.0, base_dmg * 2.6, {
		"kind": "slash", "hit_vfx": "slash", "knock": 9.0, "big": true, "tilt": -28.0, "arc_span": 150.0, "finisher": true,
	})
	if n_hs > 0:
		_push_lunge(0.34, 0.09)''',
    ),
    (
        '''func _cast_heavy_strike() -> void:
	_snap_face_to_aim()''',
        '''func _cast_heavy_strike() -> void:
	_snap_face_to_aim()
	_soft_aim(5.2, 62.0)''',
    ),
]
apply(os.path.join(SCRIPTS, "hero.gd"), hero_edits)


# ================= MAIN =================
main_edits = [
    ("var enemies: Array = []", "var enemies: Array = []\nvar corpses: Array = []"),
    (
        '''		if fist:
			# 拳拳到肉：分级顿帧（轻 0.07s / 重 0.115s / 暴击 +0.028s）+ trauma 震屏 + 方向 punch + FOV 收缩 + 低沉闷响
			hitstop((0.115 if big else 0.07) + crit_bonus)
			shake(0.52 if big else 0.34)
			punch(0.52 if big else 0.32, d)
			if big:
				sfx("sfx_punch_heavy", 0.92, rng.randf_range(0.88, 1.02))
				sfx("sfx_heavy_thud", 0.35, 0.95)
			else:
				sfx("sfx_punch_impact", 0.86, rng.randf_range(0.94, 1.08))
		else:
			hitstop((0.105 if big else 0.055) + crit_bonus)
			shake(0.42 if big else 0.24)
			punch(0.36 if big else 0.2, d)
			sfx("sfx_sword_hit", 0.72 if big else 0.58, rng.randf_range(0.94, 1.06))
		if hit_was_crit:
			# 暴击：叠一层金属泛音（剑鸣）+ 重击暴击触发 impact frame 与 0.08s 慢动作收尾
			sfx("sfx_sword_ring", 0.26, 1.75)
			shake(0.16)
			if big:
				impact_frame(0.05)
				hitstop(0.0, 0.08)''',
        '''		var heavy_fist: bool = bool(opts.get("heavy_fist", false))
		var finisher: bool = bool(opts.get("finisher", false))
		if fist:
			# 拳拳到肉：分级顿帧（刺拳 0.078s / 右重拳 0.095s / 鞭腿重击 0.13s）+ trauma 震屏 + 方向 punch + 三层低频肉搏声
			hitstop((0.13 if big else (0.095 if heavy_fist else 0.078)) + crit_bonus)
			shake(0.72 if big else (0.52 if heavy_fist else 0.40))
			punch(0.78 if big else (0.58 if heavy_fist else 0.44), d)
			if big:
				sfx("sfx_punch_heavy", 1.22, rng.randf_range(0.86, 0.96))
				sfx("sfx_meat", 1.05, rng.randf_range(0.88, 0.98))
				sfx("sfx_heavy_thud", 0.72, rng.randf_range(0.80, 0.88))
			elif heavy_fist:
				sfx("sfx_punch_impact", 1.15, rng.randf_range(0.90, 1.0))
				sfx("sfx_punch_heavy", 0.78, rng.randf_range(0.96, 1.05))
				sfx("sfx_meat", 0.75, rng.randf_range(0.95, 1.05))
			else:
				sfx("sfx_punch_impact", 1.15, rng.randf_range(0.96, 1.08))
				sfx("sfx_meat", 0.62, rng.randf_range(1.0, 1.12))
				sfx("sfx_heavy_thud", 0.28, rng.randf_range(1.05, 1.15))
		else:
			hitstop((0.115 if big else 0.068) + crit_bonus)
			shake(0.62 if big else 0.34)
			punch(0.55 if big else 0.32, d)
			sfx("sfx_sword_hit", 1.05 if big else 0.86, rng.randf_range(0.92, 1.06))
			sfx("sfx_meat", 0.62 if big else 0.38, rng.randf_range(1.02, 1.14))
			if big:
				sfx("sfx_heavy_thud", 0.42, 0.95)
		if finisher:
			# 终结技/重击破杀：冲击黑白定格帧 + 0.10s 微慢动作 + 地面冲击波环
			impact_frame(0.06)
			hitstop(0.0, 0.10)
			vfx.ring_pulse(center + d * 0.8, 3.2, Color(1.0, 0.80, 0.38, 0.92), 0.28)
			shake(0.25)
		if hit_was_crit:
			sfx("sfx_sword_ring", 0.18 if fist else 0.32, 1.75)
			shake(0.2)
			if big and not finisher:
				impact_frame(0.055)
				hitstop(0.0, 0.09)''',
    ),
    (
        '''		trauma = maxf(0.0, trauma - 1.35 * dt)
		var k: float = trauma * trauma
		var ts := game_time
		cam.position += Vector3(
			sin(ts * 67.0) + 0.5 * sin(ts * 113.0),
			cos(ts * 59.0) + 0.5 * sin(ts * 97.0),
			sin(ts * 73.0) + 0.5 * cos(ts * 127.0)) * k * 0.62
		cam.rotate_object_local(Vector3(0.0, 0.0, 1.0), sin(ts * 83.0) * 0.035 * k)''',
        '''		trauma = maxf(0.0, trauma - 2.6 * dt)
		var k: float = trauma * trauma
		var ts := game_time
		cam.position += Vector3(
			sin(ts * 67.0) + 0.5 * sin(ts * 113.0),
			cos(ts * 59.0) + 0.5 * sin(ts * 97.0),
			sin(ts * 73.0) + 0.5 * cos(ts * 127.0)) * k * 1.95
		cam.rotate_object_local(Vector3(0.0, 0.0, 1.0), sin(ts * 83.0) * 0.06 * k)''',
    ),
    (
        '''	trauma = minf(1.0, trauma + amount * 0.6)''',
        '''	trauma = minf(1.0, trauma + amount * 0.85)''',
    ),
    (
        '''	punch_amt = minf(0.7, maxf(punch_amt, amount))''',
        '''	punch_amt = minf(1.05, maxf(punch_amt, amount))''',
    ),
    (
        '''		cam.position += pd * punch_amt * 1.05''',
        '''		cam.position += pd * punch_amt * 1.25''',
    ),
    (
        '''			num_col = Color("fff0d2")
			num_size = 1.12 if big else 0.94
		"slash":
			# 近战斩击：冲击白核 + 环 + 火星 + 余烬 + 刀口方向火花
			vfx.impact(pos, dirv, Color(1.0, 0.88, 0.66) if not big else Color(1.0, 0.92, 0.7), big)
			num_col = Color("ffe9b8")
			num_size = 1.0''',
        '''			num_col = Color("fff0d2")
			num_size = 1.42 if big else (1.24 if bool(opts.get("heavy_fist", false)) else 1.12)
		"slash":
			# 近战斩击：冲击白核 + 环 + 火星 + 余烬 + 刀口方向火花
			vfx.impact(pos, dirv, Color(1.0, 0.88, 0.66) if not big else Color(1.0, 0.92, 0.7), big)
			num_col = Color("ffe9b8")
			num_size = 1.38 if big else 1.20''',
    ),
    (
        '''	vfx.float_text(pos + Vector3(0.0, 0.55, 0.0), str(int(round(amt))) + ("!" if crit else ""), tcol, num_size, crit)''',
        '''	vfx.float_text(pos + Vector3(0.0, 0.95, 0.0), str(int(round(amt))) + ("!" if crit else ""), tcol, num_size, crit)''',
    ),
    (
        '''func on_enemy_killed(e: Enemy) -> void:
	if not enemies.has(e):
		return
	enemies.erase(e)''',
        '''func on_enemy_killed(e: Enemy) -> void:
	if not enemies.has(e):
		return
	enemies.erase(e)
	if not corpses.has(e):
		corpses.append(e)''',
    ),
    (
        '''	if is_boss:
		e.queue_free()
		sfx("sfx_boss_slam", 0.9, 0.78)''',
        '''	if is_boss:
		sfx("sfx_boss_slam", 0.95, 0.78)''',
    ),
    (
        '''	hitstop(0.03)
	sfx("sfx_die", 0.3, rng.randf_range(0.9, 1.14))''',
        '''	hitstop(0.042)
	sfx("sfx_meat", 0.88, rng.randf_range(0.84, 0.96))
	sfx("sfx_die", 0.16, rng.randf_range(0.92, 1.1))''',
    ),
    (
        '''	if rng.randf() < 0.06:
		spawn_pickup(pos, "heal", 12.0)
	e.queue_free()


func _begin_victory() -> void:''',
        '''	if rng.randf() < 0.06:
		spawn_pickup(pos, "heal", 12.0)


func _begin_victory() -> void:''',
    ),
    (
        '''func _clear_run() -> void:
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()''',
        '''func _clear_run() -> void:
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	for c in corpses:
		if is_instance_valid(c):
			c.queue_free()
	corpses.clear()''',
    ),
]
apply(os.path.join(SCRIPTS, "main.gd"), main_edits)


# ================= ENEMY =================
old_tick = '''func tick(dt: float) -> void:
	if dead:
		return
	t += dt
	_tick_status(dt)
	if dead:
		return
	attack_cd = maxf(0.0, attack_cd - dt)
	hit_flash = maxf(0.0, hit_flash - dt)
	if flash_mat != null:
		# 受击白闪：0.15s 内从 0.92 衰减到 0，受击瞬间整只妖物过曝发白
		flash_mat.albedo_color.a = clampf(hit_flash / 0.15, 0.0, 1.0) * 0.92
	if knock.length_squared() > 0.01:
		position += knock * dt
		knock = knock.lerp(Vector3.ZERO, clampf(dt * 8.0, 0.0, 1.0))
	# 受击弹缩：命中瞬间被压扁（横向略胀、纵向压低），比单纯放大更有肉感
	var hf: float = hit_flash / 0.15
	model.scale = Vector3(base_scale * (1.0 + hit_flash * 0.45), base_scale * (1.0 - hf * 0.10 + hit_flash * 0.2), base_scale * (1.0 + hit_flash * 0.45))
	if stun_t > 0.0:
		stun_t -= dt
		model.rotation.x = -0.12 * clampf(stun_t * 4.0, 0.0, 1.0)
		model.rotation.z = sin(t * 46.0) * 0.07 * clampf(stun_t * 3.0, 0.0, 1.0)
		_apply_float(dt)
		return
	model.rotation.x = 0.0
	model.rotation.z = 0.0
	match kind:
		"wisp":
			_tick_wisp(dt)
		"boss":
			_tick_boss(dt)
		_:
			_tick_melee(dt)
	_apply_float(dt)
	rotation.y = lerp_angle(rotation.y, atan2(face_dir.x, face_dir.z), clampf(dt * 9.0, 0.0, 1.0))'''

new_tick = '''const ATTACK_PEAK_T := 0.533
var anim: AnimationPlayer = null
var cur_anim := ""
var _anim_speed := 1.0
var _was_frozen := false
var _last_state := ""
var _last_nonrecover := "chase"
var _dead_t := 0.0
var _dead_dur := 1.6
var _knock_dead := Vector3.ZERO
var _last_hit_dir := Vector3.FORWARD
var _boss_recoil_t := 0.0


func tick(dt: float) -> void:
	if dead:
		return
	if dt <= 0.00001:
		# 顿帧期间冻结敌人骨骼动画，把妖物定格在挨打姿态（不再身体定住腿还在跑）
		if anim != null:
			anim.speed_scale = 0.0
		_was_frozen = true
		return
	if _was_frozen:
		_was_frozen = false
		if anim != null:
			anim.speed_scale = _anim_speed
	t += dt
	_tick_status(dt)
	if dead:
		return
	attack_cd = maxf(0.0, attack_cd - dt)
	hit_flash = maxf(0.0, hit_flash - dt)
	if flash_mat != null:
		# 白模爆闪（BLEND_MODE_MIX 实心白剪影，哈迪斯式受击白闪）
		flash_mat.albedo_color = Color(1.0, 0.97, 0.92, clampf(hit_flash / 0.18, 0.0, 1.0) * 0.88)
	if knock.length_squared() > 0.01:
		position += knock * dt
		knock = knock.lerp(Vector3.ZERO, clampf(dt * 7.0, 0.0, 1.0))
	# 受击肉感弹缩：命中瞬间横向微胀、纵向微压，随白闪一起弹回
	var hf: float = clampf(hit_flash / 0.18, 0.0, 1.0)
	model.scale = Vector3(base_scale * (1.0 + hf * 0.11), base_scale * (1.0 - hf * 0.09), base_scale * (1.0 + hf * 0.11))
	if is_boss:
		if _boss_recoil_t > 0.0:
			_boss_recoil_t = maxf(0.0, _boss_recoil_t - dt)
			var rk := _boss_recoil_t / 0.14
			model.position.x = sin(_boss_recoil_t * 95.0) * 0.075 * rk
			model.position.z = cos(_boss_recoil_t * 81.0) * 0.05 * rk
		else:
			model.position.x = lerpf(model.position.x, 0.0, clampf(dt * 20.0, 0.0, 1.0))
			model.position.z = lerpf(model.position.z, 0.0, clampf(dt * 20.0, 0.0, 1.0))
	if stun_t > 0.0:
		stun_t -= dt
		if anim == null:
			model.rotation.x = -0.22 * clampf(stun_t * 4.0, 0.0, 1.0)
			model.rotation.z = sin(t * 46.0) * 0.08 * clampf(stun_t * 3.0, 0.0, 1.0)
		_apply_float(dt)
		if stun_t <= 0.0:
			_last_state = ""  # 硬直结束立即由状态机恢复对应步态动画
		return
	model.rotation.x = 0.0
	model.rotation.z = 0.0
	match kind:
		"wisp":
			_tick_wisp(dt)
		"boss":
			_tick_boss(dt)
		_:
			_tick_melee(dt)
	if anim != null:
		# 骨骼模型的动作交给 AnimationPlayer，容器层不再前倾叠加（防止与动作双重前倾）
		model.rotation.x = 0.0
		model.rotation.z = 0.0
	_apply_float(dt)
	if anim != null and kind != "wisp":
		model.position.y = model_y
	rotation.y = lerp_angle(rotation.y, atan2(face_dir.x, face_dir.z), clampf(dt * (14.0 if anim != null else 9.0), 0.0, 1.0))
	_tick_anims(dt)
	_last_state = state
	if state != "recover":
		_last_nonrecover = state


func _set_clip_speed(sp: float) -> void:
	_anim_speed = sp
	if anim != null:
		anim.speed_scale = sp


func _play_clip(clip_name: String, blend: float = 0.12, sp: float = 1.0, restart: bool = false) -> void:
	if anim == null or not anim.has_animation(clip_name):
		return
	if cur_anim == clip_name and not restart and anim.is_playing():
		_set_clip_speed(sp)
		return
	cur_anim = clip_name
	_set_clip_speed(sp)
	anim.play(clip_name, blend, 1.0)


func _seek_clip(pos: float) -> void:
	if anim != null and anim.is_playing():
		anim.seek(pos, true)


func _tick_anims(_dt: float) -> void:
	if anim == null or main == null or main.hero == null:
		return
	var to_h: Vector3 = main.hero.position - position
	to_h.y = 0.0
	var stop_d := 3.3 if kind == "boss" else ((1.6 if kind == "wolf" else 1.9) + radius * 0.35)
	var moving := to_h.length() > stop_d and state == "chase"
	var spd_now := eff_speed() * (1.12 if (is_elite and not is_boss) else 1.0)

	if state == "windup" and _last_state != "windup":
		_play_clip("Attack", 0.06, ATTACK_PEAK_T / maxf(state_dur, 0.12), true)
	elif state == "recover" and _last_state != "recover":
		if _last_nonrecover == "windup" and cur_anim == "Attack":
			anim.play("Attack", 0.05, 1.0)
			cur_anim = "Attack"
			_seek_clip(ATTACK_PEAK_T)
			var clen := anim.get_animation("Attack").length
			_set_clip_speed(maxf(0.05, (clen - ATTACK_PEAK_T) / maxf(state_dur, 0.08)))
		elif kind == "boss" and _last_nonrecover == "slam_tel":
			anim.play("Heavy", 0.06, 1.0)
			cur_anim = "Heavy"
			_seek_clip(0.77)
			var hlen := anim.get_animation("Heavy").length
			_set_clip_speed(maxf(0.05, (hlen - 0.77) / maxf(state_dur, 0.1)))
		elif cur_anim != "Idle":
			_play_clip("Idle", 0.18, 1.0, false)
	elif state != "windup" and state != "recover":
		match state:
			"chase":
				if kind == "wolf":
					if moving:
						_play_clip("Run", 0.14, clampf(spd_now / 5.2, 0.6, 1.8))
					else:
						_play_clip("Idle", 0.18, 1.0)
				elif moving:
					_play_clip("Walk", 0.16, clampf(spd_now / (1.9 if kind == "puppet" else 2.1), 0.55, 1.8))
				else:
					_play_clip("Idle", 0.18, 1.0)
			"slam_tel":
				if _last_state != "slam_tel":
					_play_clip("Heavy", 0.08, 0.733 / maxf(state_dur, 0.2), true)
			"charge_tel":
				if _last_state != "charge_tel":
					_play_clip("Charge", 0.1, 0.35, true)
			"charge":
				if _last_state != "charge":
					_play_clip("Charge", 0.08, 1.25, true)
			"summon":
				if _last_state != "summon":
					_play_clip("Cast", 0.1, 1.0 / maxf(state_dur, 0.2), true)


## 尸体抛飞与消散：由节点自身 _process 驱动（死亡后立即从 enemies 移除，不挡波次清场与碰撞）
func _process(delta: float) -> void:
	if not dead or not is_inside_tree():
		return
	if main != null and str(main.state) not in ["playing", "dying", "ending", "result"]:
		return
	var dt := minf(delta, 0.05)
	if main != null and float(main.hitstop_t) > 0.0:
		return
	if dt <= 0.0:
		return
	_dead_t += dt
	position += _knock_dead * exp(-5.5 * _dead_t) * dt
	if anim != null and anim.has_animation("Death"):
		if cur_anim == "Death":
			var alen := anim.get_animation("Death").length
			if anim.current_animation_position >= alen - 0.025 or not anim.is_playing():
				anim.speed_scale = 0.0
	else:
		model.rotation.x = lerpf(model.rotation.x, -1.5, clampf(dt * 8.0, 0.0, 1.0))
		model.rotation.z = lerpf(model.rotation.z, 0.35, clampf(dt * 6.0, 0.0, 1.0))
	if flash_mat != null:
		flash_mat.albedo_color.a = maxf(0.0, flash_mat.albedo_color.a - dt * 4.5)
	var fade_start := _dead_dur - 0.42
	if _dead_t > fade_start:
		position.y -= dt * 1.45
	if _dead_t >= _dead_dur:
		if main != null and main.get("corpses") != null:
			main.corpses.erase(self)
		queue_free()'''

enemy_edits = [
    ('"wolf": preload("res://assets/models/wolf.glb"),', '"wolf": preload("res://assets/models/wolf_rig.glb"),'),
    ('"puppet": preload("res://assets/models/puppet.glb"),', '"puppet": preload("res://assets/models/puppet_rig.glb"),'),
    ('"boss": preload("res://assets/models/boss.glb"),', '"boss": preload("res://assets/models/boss_rig.glb"),'),
    (
        '''	model = (MODEL_SCENES[k] as PackedScene).instantiate()
	add_child(model)''',
        '''	model = (MODEL_SCENES[k] as PackedScene).instantiate()
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null:
		for loop_name in ["Idle", "Walk", "Run", "Charge"]:
			if anim.has_animation(loop_name):
				anim.get_animation(loop_name).loop_mode = Animation.LOOP_LINEAR
		if anim.has_animation("Idle"):
			anim.play("Idle", 0.0)''',
    ),
    (
        '''	flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD''',
        '''	flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX''',
    ),
    (old_tick, new_tick),
    (
        '''func take_damage(amount: float, opts: Dictionary = {}) -> void:
	if dead:
		return
	hp -= amount
	hit_flash = 0.15
	var stun_amt: float = float(opts.get("stun", 0.0))
	var kb: float = float(opts.get("knock", 0.0))
	if stun_amt > 0.0 and not is_boss:
		stun_t = maxf(stun_t, stun_amt)
	elif stun_amt > 0.3 and is_boss:
		stun_t = maxf(stun_t, stun_amt * 0.35)
	elif not is_boss and hp > 0.0:
		# 拳拳到肉的受击硬直：无专门硬直的普通招式也至少打出 0.085–0.24s 僵直，越重（knock 越大）僵直越久
		stun_t = maxf(stun_t, clampf(0.085 + kb * 0.012, 0.085, 0.24))
	if kb > 0.0 and not is_boss:
		var kd: Vector3 = opts.get("dir", Vector3.ZERO)
		kd.y = 0.0
		knock += kd.normalized() * kb * (0.35 if kind == "puppet" else 1.0)
	if hp <= 0.0:
		hp = 0.0
		dead = true
		main.on_enemy_killed(self)''',
        '''func take_damage(amount: float, opts: Dictionary = {}) -> void:
	if dead:
		return
	hp -= amount
	hit_flash = 0.18
	var stun_amt: float = float(opts.get("stun", 0.0))
	var kb: float = float(opts.get("knock", 0.0))
	var kd: Vector3 = opts.get("dir", Vector3.ZERO)
	kd.y = 0.0
	if kd.length_squared() < 0.001:
		kd = main.hero.position - position if main != null and main.hero != null else Vector3.FORWARD
		kd.y = 0.0
	_knock_dir_set(kd.normalized() if kd.length_squared() > 0.001 else Vector3.FORWARD)
	if stun_amt > 0.0 and not is_boss:
		stun_t = maxf(stun_t, stun_amt)
	elif stun_amt > 0.3 and is_boss:
		stun_t = maxf(stun_t, stun_amt * 0.35)
	elif not is_boss and hp > 0.0:
		# 拳拳到肉的受击硬直：0.12–0.32s，且硬直直接打断敌人当前出手前摇（重置回追击态避免硬直结束零预警反击）
		stun_t = maxf(stun_t, clampf(0.12 + kb * 0.016, 0.12, 0.32))
	if not is_boss and stun_t > 0.0 and hp > 0.0:
		state = "chase"
		state_t = 0.0
		attack_cd = maxf(attack_cd, 0.42)
		if anim != null and anim.has_animation("Hit"):
			_play_clip("Hit", 0.04, 0.33 / maxf(stun_t, 0.14), true)
		_last_state = "stun"
	if kb > 0.0:
		if not is_boss:
			knock += _last_hit_dir * kb * 1.35 * (0.45 if kind == "puppet" else 1.0)
		else:
			# Boss 不被硬控滑退，但给微退身+震身反馈，重击砸在妖将身上也有肉感
			knock = (knock + _last_hit_dir * kb * 0.08).limit_length(2.2)
			_boss_recoil_t = 0.14
	if hp <= 0.0:
		hp = 0.0
		dead = true
		stun_t = 0.0
		knock = Vector3.ZERO
		_dead_t = 0.0
		_dead_dur = 2.4 if is_boss else 1.6
		_knock_dead = _last_hit_dir * clampf(kb * 1.5 + 5.0, 6.0, 14.5) * (0.42 if is_boss else 1.0)
		set_meta("corpse", true)
		# 隐藏头顶非模型子节点（如血条挂点），只留尸体模型
		for ch in get_children():
			if ch != model and ch is Node3D:
				(ch as Node3D).visible = false
		if anim != null and anim.has_animation("Death"):
			cur_anim = "Death"
			anim.play("Death", 0.05, 1.0)
			anim.speed_scale = anim.get_animation("Death").length / (0.95 if is_boss else 0.72)
		main.on_enemy_killed(self)


func _kknock_dummy() -> void:
	pass


func _k(dir_v: Vector3) -> void:
	_last_hit_dir = dir_v


func _k_n(dir_v: Vector3) -> void:
	_last_hit_dir = dir_v


func _last_dir(v: Vector3) -> void:
	_last_hit_dir = v


func _dir(v: Vector3) -> void:
	_last_hit_dir = v


func _knock_dir_set(d: Vector3) -> void:
	_last_hit_dir = d''',
    ),
]
apply(os.path.join(SCRIPTS, "enemy.gd"), enemy_edits)
print("ALL P8 PATCHES APPLIED")
