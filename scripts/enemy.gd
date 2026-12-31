extends Node3D
class_name Enemy
## Ink beast enemy. Kinds: wolf (墨妖狼, fast melee), puppet (纸傀儡, slow tanky spear), wisp (鬼火, ranged),
## boss (墨甲妖将, AoE slam / charge / summons). AI is ticked manually by main.gd so the game can pause cleanly.

const MODEL_SCENES := {
	"wolf": preload("res://assets/models/wolf.glb"),
	"puppet": preload("res://assets/models/puppet.glb"),
	"wisp": preload("res://assets/models/wisp.glb"),
	"boss": preload("res://assets/models/boss.glb"),
}
const NAMES := {"wolf": "墨妖狼", "puppet": "纸傀儡", "wisp": "鬼火", "boss": "墨甲妖将"}
const HIT_COLORS := {
	"wolf": Color("4a4a5c"), "puppet": Color("e6cf92"), "wisp": Color("7fe9f5"), "boss": Color("b0544e"),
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
	match k:
		"wolf":
			hp_max = 26.0 + 9.0 * float(wave - 1)
			speed = 4.25 + 0.12 * float(wave)
			radius = 0.85
			dmg = 9.0 + float(wave)
			xp = 5.0
			base_scale = 1.1
		"puppet":
			hp_max = 72.0 + 16.0 * float(wave - 1)
			speed = 2.35 + 0.05 * float(wave)
			radius = 0.9
			dmg = 13.0 + float(wave)
			xp = 9.0
			base_scale = 1.0
		"wisp":
			hp_max = 20.0 + 6.0 * float(wave - 1)
			speed = 3.3
			radius = 0.65
			dmg = 8.0 + 0.6 * float(wave)
			xp = 5.0
			base_scale = 1.0
			model_y = 0.55
		"boss":
			hp_max = 680.0 + 40.0 * float(wave - 5)
			speed = 2.75
			radius = 1.4
			dmg = 19.0
			xp = 50.0
			base_scale = 1.0
			is_boss = true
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
	flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flash_mat.no_depth_test = false
	flash_mat.albedo_color = Color(1.0, 0.96, 0.9, 0.0)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = flash_mat
	attack_cd = 1.3 if is_boss else randf_range(0.5, 1.4)
	face_dir = Vector3(0, 0, 1)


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


func tick(dt: float) -> void:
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
	rotation.y = lerp_angle(rotation.y, atan2(face_dir.x, face_dir.z), clampf(dt * 9.0, 0.0, 1.0))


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
			var reach: float = (1.95 if kind == "wolf" else 2.55) + (0.25 if is_elite else 0.0)
			if d <= reach and attack_cd <= 0.0:
				state = "windup"
				state_dur = 0.36 if kind == "wolf" else 0.55
				state_t = state_dur
		"windup":
			state_t -= dt
			var pr: float = clampf(1.0 - state_t / state_dur, 0.0, 1.0)
			model.rotation.x = 0.24 * pr
			if state_t <= 0.0:
				var hit_reach: float = (2.35 if kind == "wolf" else 3.05) + (0.3 if is_elite else 0.0)
				if d <= hit_reach:
					main.hurt_hero(dmg * (1.2 if is_elite else 1.0), position)
				if kind == "puppet":
					main.vfx.flip(6, position + Vector3(0, 1.0, 0) + face_dir * 1.5, 1.9, true, Color(1.0, 0.86, 0.58, 0.95))
				state = "recover"
				state_t = 0.3 if kind == "wolf" else 0.42
				attack_cd = 1.15 if kind == "wolf" else 1.75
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
				state_dur = 0.42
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
		main.on_enemy_killed(self)
