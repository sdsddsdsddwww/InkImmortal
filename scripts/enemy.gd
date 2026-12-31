extends Node3D
class_name Enemy
## Ink beast enemy. Kinds: wolf (墨妖狼, fast melee), puppet (纸傀儡, slow tanky spear), wisp (鬼火, ranged),
## boss (墨甲妖将, AoE slam / charge / summons). AI is ticked manually by main.gd so the game can pause cleanly.

const P9D = preload("res://scripts/p9_data.gd")
const MODEL_SCENES := {
	"wolf": preload("res://assets/models/wolf_rig.glb"),
	"puppet": preload("res://assets/models/puppet_rig.glb"),
	"wisp": preload("res://assets/models/wisp.glb"),
	"boss": preload("res://assets/models/boss_rig.glb"),
	"golem": preload("res://assets/models/enemy_golem_rig.glb"),
	"knight": preload("res://assets/models/boss_knight_rig.glb"),
	"reaver": preload("res://assets/models/boss_reaver_rig.glb"),
	"warden": preload("res://assets/models/boss_warden_rig.glb"),
}
const NAMES := {"wolf": "霓虹妖狼", "puppet": "机关武偶", "wisp": "鬼火", "boss": "墨甲妖将", "golem": "奥钢魔像", "knight": "圣裁机甲骑士", "reaver": "赤霄双刀魔", "warden": "幽冥渡主"}
const HIT_COLORS := {
	"wolf": Color("4a4a5c"), "puppet": Color("e6cf92"), "wisp": Color("7fe9f5"), "boss": Color("b0544e"),
	"golem": Color("4ecbe8"), "knight": Color("e8c25a"), "reaver": Color("ff6b3d"), "warden": Color("3df2a4"),
}

var main: Node = null
var kind := "wolf"
var display_name := ""
var hp := 30.0
var hp_max := 30.0
var speed := 4.2
var radius := 0.85
var dmg := 8.0
var xp := 5.0
var is_boss := false
var is_elite := false
var dead := false

var model: Node3D = null
var base_scale := 1.0
var model_y := 0.0
var t := 0.0
var wobble := 0.0
var state := "chase"
var state_t := 0.0
var state_dur := 0.0
var attack_cd := 0.0
var hit_flash := 0.0
var flash_mat: StandardMaterial3D = null
var stun_t := 0.0
var knock := Vector3.ZERO
var face_dir := Vector3(0, 0, 1)
var charge_dir := Vector3.ZERO
var charge_hit := false
var charge_trail_t := 0.0
var summon_flags: Array = [false, false]
var phase := 1
var speed_mult := 1.0

# ---- 异常状态（《墨境》式异常乘区：灼烧 / 剧毒 / 易伤 / 减速）----
var burn := 0
var burn_t := 0.0
var poison_dps := 0.0
var poison_t := 0.0
var vuln_t := 0.0
var slow_t := 0.0
var slow_amt := 0.0
var burn_acc := 0.0
var poison_acc := 0.0
var _dot_flush_t := 0.5


func setup(m: Node, k: String, wave: int, opts: Dictionary = {}) -> void:
	main = m
	kind = k
	display_name = NAMES[k]
	wobble = randf() * 10.0
	model = (MODEL_SCENES[k] as PackedScene).instantiate()
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null:
		for loop_name in ["Idle", "Walk", "Run", "Charge"]:
			if anim.has_animation(loop_name):
				anim.get_animation(loop_name).loop_mode = Animation.LOOP_LINEAR
		for once_name in ["Attack", "Heavy", "Hit", "Cast", "Death"]:
			if anim.has_animation(once_name):
				anim.get_animation(once_name).loop_mode = Animation.LOOP_NONE
		if anim.has_animation("Idle"):
			anim.play("Idle", 0.0)
	match k:
		"wolf":
			hp_max = 26.0 + 9.0 * float(wave - 1)
			speed = 3.05 + 0.05 * float(wave)
			radius = 0.85
			dmg = 9.0 + float(wave)
			xp = 5.0
			base_scale = 1.1
		"puppet":
			hp_max = 72.0 + 16.0 * float(wave - 1)
			speed = 1.85 + 0.03 * float(wave)
			radius = 0.9
			dmg = 13.0 + float(wave)
			xp = 9.0
			base_scale = 1.0
		"wisp":
			hp_max = 20.0 + 6.0 * float(wave - 1)
			speed = 2.35
			radius = 0.65
			dmg = 8.0 + 0.6 * float(wave)
			xp = 5.0
			base_scale = 1.0
			model_y = 0.55
		"boss":
			hp_max = 680.0 + 40.0 * float(wave - 5)
			speed = 2.3
			radius = 1.4
			dmg = 19.0
			xp = 50.0
			base_scale = 1.0
			is_boss = true
		"golem":
			hp_max = 115.0 + 22.0 * float(maxi(0, wave - 1))
			speed = 1.72
			radius = 1.05
			dmg = 16.0 + float(wave)
			xp = 12.0
			base_scale = 1.26
			model_y = 0.0
		"knight", "reaver", "warden":
			var bd: Dictionary = P9D.BOSSES[k]
			is_boss = true
			display_name = str(bd["name"])
			hp_max = float(bd["hp"])
			speed = float(bd["speed"])
			radius = float(bd["radius"])
			dmg = float(bd["dmg"])
			xp = 60.0
			base_scale = float(bd["scale"])
			model_y = 0.0
	attack_peak_t = 0.60 if k in ["golem", "knight", "reaver", "warden"] else 0.533
	if int(opts.get("floor", 0)) > 0:
		var fl := int(opts["floor"])
		hp_max *= 1.0 + 0.22 * float(fl - 1)
		dmg *= 1.0 + 0.075 * float(fl - 1)
		speed *= minf(1.22, 1.0 + 0.012 * float(fl - 1))
	if bool(opts.get("elite", false)):
		is_elite = true
		hp_max *= 2.2
		dmg *= 1.25
		xp *= 2.0
		base_scale *= 1.22
		display_name = "妖将·" + display_name
	hp = hp_max
	model.scale = Vector3.ONE * base_scale
	model.position.y = model_y
	# 受击白闪材质：给模型下所有 MeshInstance3D 挂一层不受光、半透明白色 overlay，受伤瞬间瞬间变白
	flash_mat = StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	flash_mat.no_depth_test = false
	flash_mat.albedo_color = Color(1.0, 0.96, 0.9, 0.0)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = flash_mat
	attack_cd = 1.3 if is_boss else randf_range(0.5, 1.4)
	face_dir = Vector3(0, 0, 1)
	_build_overhead_bar()


func dist_to_hero() -> float:
	var v: Vector3 = main.hero.position - position
	v.y = 0.0
	return v.length()


## 实际移速（含减速异常）
func eff_speed() -> float:
	var s: float = speed * speed_mult
	if slow_t > 0.0:
		s *= 1.0 - clampf(slow_amt, 0.0, 0.75)
	if stun_t > 0.0:
		s = 0.0
	return s


## 点燃：叠层（由 main 控制层数上限），持续 dur 秒，每秒每层 6 点
func add_burn(stacks: int, dur: float = 4.0) -> void:
	if dead or stacks <= 0:
		return
	burn += stacks
	burn_t = maxf(burn_t, dur)


## 剧毒：每秒 dps 点，持续 dur 秒
func add_poison(dps: float, dur: float) -> void:
	if dead:
		return
	poison_dps = maxf(poison_dps, dps)
	poison_t = maxf(poison_t, dur)


## 易伤：受到伤害 +25%
func add_vuln(dur: float) -> void:
	if dead:
		return
	vuln_t = maxf(vuln_t, dur)


## 减速：移速 -amt（0~0.75）
func add_slow(amt: float, dur: float) -> void:
	if dead:
		return
	slow_amt = maxf(slow_amt, clampf(amt, 0.0, 0.75))
	slow_t = maxf(slow_t, dur)


func _tick_status(dt: float) -> void:
	if vuln_t > 0.0:
		vuln_t = maxf(0.0, vuln_t - dt)
	if slow_t > 0.0:
		slow_t = maxf(0.0, slow_t - dt)
		if slow_t <= 0.0:
			slow_amt = 0.0
	if burn_t > 0.0:
		var bmult: float = 1.0
		if main != null and "burn_mult" in main:
			bmult = float(main.burn_mult)
		burn_acc += 6.0 * float(burn) * bmult * dt
		burn_t -= dt
		if burn_t <= 0.0:
			burn = 0
			burn_t = 0.0
	if poison_t > 0.0:
		poison_acc += poison_dps * dt
		poison_t -= dt
		if poison_t <= 0.0:
			poison_dps = 0.0
	_dot_flush_t -= dt
	if _dot_flush_t <= 0.0:
		_dot_flush_t = 0.5
		if burn_acc >= 0.8:
			main.apply_dot(self, "burn", burn_acc)
			burn_acc = 0.0
		if poison_acc >= 0.8:
			main.apply_dot(self, "poison", poison_acc)
			poison_acc = 0.0


const ATTACK_PEAK_T := 0.533
var attack_peak_t := 0.533
var hp_bar_root: Node3D = null
var hp_bar_fg: MeshInstance3D = null
var hp_bar_w := 1.5
var _bar_t := 0.0
var _cur_move_spd := 0.0
var _prev_tick_state := ""
var _pos_pre_ai := Vector3.ZERO

func _build_overhead_bar() -> void:
	hp_bar_root = Node3D.new()
	hp_bar_root.position = Vector3(0.0, model_y + 2.05 * base_scale + (0.65 if is_boss else 0.2), 0.0)
	hp_bar_root.rotation_degrees = Vector3(0.0, -45.0, 0.0)
	add_child(hp_bar_root)
	hp_bar_w = 2.3 if is_boss else (1.7 if is_elite else 1.35)
	var bg := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(hp_bar_w + 0.12, 0.18 if is_boss else 0.13, 0.04)
	bg.mesh = bm
	var bgm := StandardMaterial3D.new()
	bgm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bgm.albedo_color = Color(0.06, 0.03, 0.05, 0.92)
	bg.material_override = bgm
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hp_bar_root.add_child(bg)
	hp_bar_fg = MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(hp_bar_w, 0.11 if is_boss else 0.085, 0.05)
	hp_bar_fg.mesh = fm
	var fgm := StandardMaterial3D.new()
	fgm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fgm.albedo_color = Color("ff3d4e") if not is_elite else Color("ff9e3d")
	hp_bar_fg.material_override = fgm
	hp_bar_fg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hp_bar_root.add_child(hp_bar_fg)
	hp_bar_root.visible = false


func _tick_bar(dt: float) -> void:
	if hp_bar_root == null or not is_instance_valid(hp_bar_root):
		return
	if dead or hp >= hp_max - 0.01:
		hp_bar_root.visible = false
		return
	_bar_t = maxf(0.0, _bar_t - dt)
	hp_bar_root.visible = true
	var r := clampf(hp / maxf(hp_max, 0.01), 0.0, 1.0)
	hp_bar_fg.scale = Vector3(r, 1.0, 1.0)
	hp_bar_fg.position.x = -(1.0 - r) * hp_bar_w * 0.5


func _soft_separation(dt: float) -> void:
	if main == null or main.get("enemies") == null:
		return
	var push := Vector3.ZERO
	for o in main.enemies:
		if o == self or o.dead:
			continue
		var dx: float = position.x - o.position.x
		var dz: float = position.z - o.position.z
		var min_d: float = (radius + o.radius) * 0.78
		var d2 := dx * dx + dz * dz
		if d2 < min_d * min_d and d2 > 0.0001:
			var d := sqrt(d2)
			var f := (min_d - d) / min_d
			push += Vector3(dx / d, 0.0, dz / d) * f * 4.5
	if push.length_squared() > 0.001:
		var target := position + push * dt
		if main.get("dungeon") != null and bool(main.get("dungeon_active")):
			position = main.dungeon.resolve_move(position, target, radius * 0.35)
		else:
			position = target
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
		if hp_bar_root != null and is_instance_valid(hp_bar_root):
			hp_bar_root.visible = false
		return
	if flash_mat != null:
		# 顿帧冻结前先刷新白闪，保证接触帧与顿帧全程都保持实心白剪影
		flash_mat.albedo_color = Color(1.0, 0.97, 0.92, clampf(hit_flash / 0.18, 0.0, 1.0) * 0.88)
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
	_soft_separation(dt)
	_pos_pre_ai = position
	match kind:
		"wisp":
			_tick_wisp(dt)
		_:
			if is_boss:
				_tick_boss(dt)
			else:
				_tick_melee(dt)
	if main != null and main.get("dungeon") != null and bool(main.get("dungeon_active")):
		position = main.dungeon.resolve_move(_pos_pre_ai, position, radius * 0.35)
	if anim != null:
		model.rotation.x = 0.0
		model.rotation.z = 0.0
	_apply_float(dt)
	if anim != null and kind != "wisp":
		model.position.y = model_y
	rotation.y = lerp_angle(rotation.y, atan2(face_dir.x, face_dir.z), clampf(dt * (11.0 if anim != null else 9.0), 0.0, 1.0))
	_cur_move_spd = (Vector2(position.x - _pos_pre_ai.x, position.z - _pos_pre_ai.z).length() / dt) if dt > 0.001 and stun_t <= 0.0 else 0.0
	_tick_anims(dt)
	_tick_bar(dt)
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
	if state == "recover" and _prev_tick_state != "recover":
		# 刚进入收势：计算剩余动作片长让收势在 state_t 内自然播完，不重头起手
		if cur_anim in ["Attack", "Heavy"] and anim.get_animation(cur_anim) != null:
			var rem := maxf(0.1, float(anim.get_animation(cur_anim).length) - attack_peak_t)
			_set_clip_speed(rem / maxf(state_t, 0.2))
	_prev_tick_state = state
	var stop_d := 3.3 if is_boss else ((1.8 if kind == "wolf" else 2.2) + radius * 0.3)
	match state:
		"windup":
			# 缓慢蓄力至武器击中峰值，峰值时刻与伤害结算完全重合
			var sp_w := clampf(attack_peak_t / maxf(state_dur, 0.15), 0.45, 1.3)
			_play_clip("Attack", 0.06, sp_w, false)
		"slam_tel":
			_play_clip("Heavy", 0.08, 0.72 / maxf(state_dur, 0.15), false)
		"recover":
			if cur_anim in ["Attack", "Heavy"] and anim.is_playing():
				pass
			else:
				_play_clip("Idle", 0.18, 1.0)
		"charge_tel", "summon":
			_play_clip("Charge" if anim.has_animation("Charge") else "Idle", 0.12, 0.85)
		"charge":
			_play_clip("Run", 0.08, 1.35)
		_:
			var move_amt := _cur_move_spd
			# 与目标距离判断辅助：靠近停步范围内直接站立
			if dist_to_hero() <= stop_d and state == "chase":
				move_amt = 0.0
			if move_amt > 0.18:
				if move_amt > 1.9:
					_play_clip("Run", 0.14, clampf(move_amt / (3.05 if kind in ["puppet", "golem"] else 3.25), 0.65, 1.75))
				else:
					_play_clip("Walk", 0.14, clampf(move_amt / 1.4, 0.65, 1.5))
			else:
				_play_clip("Idle", 0.2, 1.0)
	model.position.y = model_y + (absf(sin(t * 3.4 + wobble)) * 0.16 if kind == "wisp" else 0.0)
	model.rotation.x = 0.0
	model.rotation.z = 0.0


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
		queue_free()


func _apply_float(dt: float) -> void:
	if kind == "wisp":
		model.position.y = model_y + 0.12 + sin(t * 2.6 + wobble) * 0.13
		model.rotation.x = 0.0
	elif state == "chase":
		var moving := true
		model.position.y = lerpf(model.position.y, model_y + absf(sin(t * 7.5 + wobble)) * (0.05 if kind == "wolf" else 0.03), clampf(dt * 12.0, 0.0, 1.0))
		if not moving:
			model.position.y = model_y
	else:
		model.position.y = lerpf(model.position.y, model_y, clampf(dt * 12.0, 0.0, 1.0))


# ---------------------------------------------------------------------------
func _tick_melee(dt: float) -> void:
	var to_h: Vector3 = main.hero.position - position
	to_h.y = 0.0
	var d := to_h.length()
	var dir := to_h / d if d > 0.001 else Vector3.FORWARD
	match state:
		"chase":
			face_dir = face_dir.lerp(dir, clampf(dt * 7.0, 0.0, 1.0))
			var spd: float = eff_speed() * (1.12 if is_elite else 1.0)
			var stop: float = (1.6 if kind == "wolf" else 1.9) + radius * 0.35
			if d > stop:
				position += dir * spd * dt
			model.rotation.x = lerp_angle(model.rotation.x, 0.0, clampf(dt * 10.0, 0.0, 1.0))
			var reach: float = (2.0 if kind == "wolf" else (2.75 if kind == "golem" else 2.55)) + (0.25 if is_elite else 0.0)
			if d <= reach and attack_cd <= 0.0:
				state = "windup"
				state_dur = attack_peak_t + (0.22 if kind == "wolf" else 0.30)
				state_t = state_dur
				main.vfx.telegraph(Vector3(position.x, 0.0, position.z), (1.9 if kind == "wolf" else 2.6), state_dur, Color(0.92, 0.22, 0.2))
				if kind == "golem":
					main.sfx("sfx_servo", 0.7, 0.85)
		"windup":
			state_t -= dt
			model.rotation.x = 0.0 if anim != null else 0.0
			face_dir = face_dir.lerp(dir, clampf(dt * 3.5, 0.0, 1.0))
			if state_t <= 0.0:
				var hit_reach: float = (2.4 if kind == "wolf" else (3.2 if kind == "golem" else 3.1)) + (0.3 if is_elite else 0.0)
				if d <= hit_reach:
					main.hurt_hero(dmg * (1.2 if is_elite else 1.0), position)
				if kind == "puppet":
					main.vfx.flip(6, position + Vector3(0, 1.0, 0) + face_dir * 1.5, 1.9, true, Color(1.0, 0.86, 0.58, 0.95))
				elif kind == "golem":
					main.vfx.ring_pulse(position, 3.2, Color(0.3, 0.85, 1.0, 0.85), 0.4)
					main.sfx("sfx_boss_slam", 0.5, 1.3)
				state = "recover"
				state_t = (0.38 if kind == "wolf" else 0.48)
				attack_cd = 1.35 if kind == "wolf" else 1.85
				model.rotation.x = 0.0
		"recover":
			state_t -= dt
			model.rotation.x = lerp_angle(model.rotation.x, 0.0, clampf(dt * 12.0, 0.0, 1.0))
			if state_t <= 0.0:
				state = "chase"


func _tick_wisp(dt: float) -> void:
	var to_h: Vector3 = main.hero.position - position
	to_h.y = 0.0
	var d := to_h.length()
	var dir := to_h / d if d > 0.001 else Vector3.FORWARD
	face_dir = face_dir.lerp(dir, clampf(dt * 4.0, 0.0, 1.0))
	match state:
		"chase":
			var mv := Vector3.ZERO
			if d < 5.6:
				mv = -dir * eff_speed()
			elif d > 9.2:
				mv = dir * eff_speed() * 0.85
			else:
				var side := dir.cross(Vector3.UP)
				mv = side * eff_speed() * 0.55 * (1.0 if int(wobble * 10.0) % 2 == 0 else -1.0)
			position += mv * dt
			if attack_cd <= 0.0:
				state = "windup"
				state_dur = 0.62
				state_t = state_dur
		"windup":
			state_t -= dt
			model.rotation.z = 0.16 * (1.0 - state_t / state_dur)
			if state_t <= 0.0:
				model.rotation.z = 0.0
				var aim: Vector3 = main.hero.position - position
				aim.y = 0.0
				aim = aim.normalized() if aim.length() > 0.01 else face_dir
				main.spawn_shot("ghost_fire", position + Vector3(0, 1.05, 0) + aim * 0.75, aim,
					{"speed": 7.6, "life": 2.8, "radius": 0.55, "dmg": dmg, "size": 1.0})
				main.vfx.flip(14, position + Vector3(0, 1.15, 0), 1.5, true, Color(0.6, 0.95, 1.0, 0.95))
				state = "chase"
				attack_cd = 2.4 + randf() * 0.5


func _tick_boss(dt: float) -> void:
	var to_h: Vector3 = main.hero.position - position
	to_h.y = 0.0
	var d := to_h.length()
	var dir := to_h / d if d > 0.001 else Vector3.FORWARD
	var frac := hp / hp_max
	match state:
		"chase":
			face_dir = face_dir.lerp(dir, clampf(dt * 4.5, 0.0, 1.0))
			var spd := eff_speed() * (1.18 if phase == 2 else 1.0)
			if d > 3.3:
				position += dir * spd * dt
			model.rotation.x = lerp_angle(model.rotation.x, 0.0, clampf(dt * 10.0, 0.0, 1.0))
			if frac < 0.67 and not summon_flags[0]:
				summon_flags[0] = true
				state = "summon"
				state_dur = 0.8
				state_t = state_dur
				main.sfx("sfx_boss_roar", 0.9)
			elif frac < 0.34 and not summon_flags[1]:
				summon_flags[1] = true
				phase = 2
				state = "summon"
				state_dur = 0.8
				state_t = state_dur
				main.sfx("sfx_boss_roar", 0.96)
			elif attack_cd <= 0.0:
				if d < 4.6:
					state = "slam_tel"
					state_dur = 0.95
					state_t = state_dur
					main.vfx.telegraph(Vector3(position.x, 0.0, position.z), 3.35, state_dur, Color(0.86, 0.22, 0.15))
					main.vfx.ring_pulse(position, 1.9, Color(0.95, 0.55, 0.25, 0.7), 0.4)
				elif d > 5.6:
					state = "charge_tel"
					state_dur = 0.72
					state_t = state_dur
					charge_hit = false
					main.vfx.telegraph(Vector3(position.x, 0.0, position.z), 1.9, state_dur, Color(0.9, 0.5, 0.12))
				else:
					state = "recover"
					state_dur = 0.3
					state_t = state_dur
		"slam_tel":
			state_t -= dt
			face_dir = face_dir.lerp(dir, clampf(dt * 2.0, 0.0, 1.0))
			model.rotation.x = 0.24 * clampf(1.0 - state_t / state_dur, 0.0, 1.0)
			if state_t <= 0.0:
				model.rotation.x = 0.0
				main.vfx.boss_slam(Vector3(position.x, 0.0, position.z), 3.35)
				if main.gh != null:
					main.gh.fire_ring(position, 5.8, Color(0.75, 0.16, 0.04), Color(1.0, 0.6, 0.2), 0.58)
					main.gh.ground_arc(position, Color(1.0, 0.45, 0.18), 4.2, 1.25)
					main.gh.emit_particles(position + Vector3(0, 0.15, 0), "dirt_01.png", Color(0.85, 0.68, 0.5), 18, 6.5, 0.5, 0.42, Vector3.UP, 80.0, -16.0)
				# 妖将砸地气浪掀飞主角披帛：朝远离震中的方向给一记强劲风压冲量
				if main.hero != null and not main.hero.dead:
					var push_v: Vector3 = main.hero.position - position
					push_v.y = 0.0
					var push_dir: Vector3 = push_v.normalized() if push_v.length_squared() > 0.02 else Vector3(0, 0, 1)
					var prox: float = clampf(1.0 - push_v.length() / 11.0, 0.25, 1.0)
					main.hero._cloth_kick(push_dir * 4.8 * prox + Vector3(0.0, 2.4 * prox, 0.0))
				main.shake(0.62)
				main.sfx("sfx_boss_slam", 0.95)
				if dist_to_hero() <= 3.7:
					main.hurt_hero(dmg + 4.0, position)
				state = "recover"
				state_dur = 0.55
				state_t = state_dur
				attack_cd = 1.55 if phase == 2 else 1.85
		"charge_tel":
			state_t -= dt
			face_dir = face_dir.lerp(dir, clampf(dt * 6.0, 0.0, 1.0))
			model.rotation.x = 0.2 * (state_t / state_dur)
			if state_t <= 0.0:
				state = "charge"
				state_dur = 0.62
				state_t = state_dur
				charge_hit = false
				charge_trail_t = 0.0
				charge_dir = Vector3(face_dir.x, 0.0, face_dir.z).normalized()
				if charge_dir.length() < 0.1:
					charge_dir = Vector3.FORWARD
				main.vfx.flip(3, position + Vector3(0, 1.2, 0), 3.2, false, Color(0.3, 0.28, 0.34, 0.8), 34.0)
				main.sfx("sfx_dash", 0.75)
		"charge":
			state_t -= dt
			position += charge_dir * 16.5 * dt
			model.rotation.x = 0.3
			charge_trail_t -= dt
			if charge_trail_t <= 0.0:
				charge_trail_t = 0.07
				main.vfx.dash_trail(position, Color(0.75, 0.5, 0.55))
			if not charge_hit and dist_to_hero() <= 2.15:
				charge_hit = true
				main.hurt_hero(18.0, position)
				main.shake(0.4)
			if state_t <= 0.0:
				model.rotation.x = 0.0
				state = "recover"
				state_dur = 0.65
				state_t = state_dur
				attack_cd = 1.55 if phase == 2 else 1.75
		"summon":
			state_t -= dt
			model.rotation.x = -0.18 * sin(clampf(1.0 - state_t / state_dur, 0.0, 1.0) * PI)
			if state_t <= 0.0:
				model.rotation.x = 0.0
				var n := 3 if phase == 2 else 2
				for i in n:
					var ang := TAU * float(i) / float(n) + wobble
					var sp: Vector3 = position + Vector3(cos(ang), 0.0, sin(ang)) * 2.9
					main.spawn_enemy("wisp", sp, {})
				main.vfx.flip(2, position + Vector3(0, 0.8, 0), 3.8, false, Color(0.28, 0.26, 0.32, 0.88), 30.0)
				main.vfx.ring_pulse(position, 4.4, Color(0.92, 0.35, 0.28, 0.9), 0.6)
				state = "recover"
				state_dur = 0.45
				state_t = state_dur
		"recover":
			state_t -= dt
			model.rotation.x = lerp_angle(model.rotation.x, 0.0, clampf(dt * 10.0, 0.0, 1.0))
			if state_t <= 0.0:
				state = "chase"
				attack_cd = maxf(attack_cd, 0.45)


# ---------------------------------------------------------------------------
func take_damage(amount: float, opts: Dictionary = {}) -> void:
	if dead:
		return
	hp -= amount
	hit_flash = 0.18
	_bar_t = 3.5
	if hp_bar_root != null and is_instance_valid(hp_bar_root):
		hp_bar_root.visible = hp > 0.0
	if flash_mat != null:
		flash_mat.albedo_color = Color(1.0, 0.97, 0.92, 0.88)
	var stun_amt: float = float(opts.get("stun", 0.0))
	var kb: float = float(opts.get("knock", 0.0))
	var kd: Vector3 = opts.get("dir", Vector3.ZERO)
	kd.y = 0.0
	if kd.length_squared() < 0.001:
		kd = main.hero.position - position if main != null and main.hero != null else Vector3.FORWARD
		kd.y = 0.0
	_last_hit_dir = kd.normalized() if kd.length_squared() > 0.001 else Vector3.FORWARD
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
