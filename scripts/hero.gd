extends Node3D
class_name Hero
## 云逸 — 青云剑宗遗孤 · 暗夜剑修 (realistic dark 2.5D model, 20 bones, 18 baked actions)
## 平时只用拳脚（Punch1 左刺拳 → Punch2 右重拳 → Kick3 鞭腿侧踹）积攒剑意；
## 剑意满 3 层按 R / 右键 拔剑出鞘（DrawSword），出鞘 9 秒内左键 剑三连（Attack1 斜劈 → Attack2 反撩 → Attack3 突刺），
## 时间到自动收剑入鞘（Sheathe）。移动为真实加减速 + 摄像机相对八向输入，播放速率与地面速度同步（由 Blender 实测步幅换算，脚不打滑）。
## Ticked manually by main.gd so upgrades / pause / drafts / hit-stop freeze the world cleanly.

signal died

const HERO_SCENE := preload("res://assets/models/hero_ml.glb")
## 主角皮肤表：yunyi = 青云剑宗遗孤·云逸（墨衣剑修）；yanzhao = 《九泉引灯录》执灯人·晏昭（WorkBuddy 设定图 → Blender 建模）
const HERO_SCENES := {
	"yunyi": "res://assets/models/hero_ml.glb",
	"yanzhao": "res://assets/models/hero_ml_yz.glb",
}
const SKIN_INFO := {
	"yunyi": {"name": "云逸 · 暗夜剑修", "desc": "手绘设定 → Blender 写实建模 · 20 骨骼 · 18 段动作"},
	"yanzhao": {"name": "晏昭 · 执灯人", "desc": "《九泉引灯录》设定图 → Blender 建模 · 乌纱高冠 · 腰悬青灯 · 米白朱边道袍"},
}
var skin := "yunyi"
const SWORD_SCENE := preload("res://assets/models/sword.glb")
const BOUND := 13.2
const HUB_BOUND := 14.4
## 动捕实测自然步速（Cosindra 切片循环，脚速与位移严格匹配 → 不打滑）
## Walk f94..124：30f/24fps=1.25s 双步循环、前移 1.52m → 1.22 m/s；Run f65..86：21f=0.875s、前移 2.35m → 2.68 m/s
const NAT_WALK := 1.22
const NAT_RUN := 2.68
## 走/跑切换速度阈值（约 Walk 的 1.5 倍）
const WALK_MAX_SPEED := 1.83
const HUB_WALK_SPEED := 2.9
const ACCEL := 26.0
const DECEL := 50.0
const SWORD_CHARGE_MAX := 3
const SWORD_STANCE_TIME := 9.0
const ONESHOTS := ["Punch1", "Punch2", "Kick3", "DrawSword", "Sheathe", "Attack1", "Attack2", "Attack3", "Cast", "Dash", "Hit", "Victory",
	"U_Spell_Enter", "U_Spell_Shoot", "U_Roll", "U_Interact", "U_Consume", "U_Sword_RegA", "U_Sword_RegB", "U_Sword_RegC",
	"U_Sword_Heavy", "U_Sword_Dash", "U_Sword_Block", "U_Melee_Hook", "U_Throw", "U_Ninja_Start", "U_Ninja_Land", "U_ChestOpen"]
const ACTION_SPEED := {"Punch1": 1.15, "Punch2": 1.04, "Kick3": 1.0, "DrawSword": 0.95, "Sheathe": 1.05, "Attack1": 0.98, "Attack2": 1.05, "Attack3": 1.05, "Cast": 1.0, "Dash": 1.0, "Hit": 1.0}
## 拳脚三段：前摇→命中帧→收招（hit = 从按下到命中帧的秒数，取自动捕手速峰值帧）
const FIST_HIT_DELAY := [0.16, 0.21, 0.23]
## 输入缓冲：冷却中按下的攻击键保留 0.2s，冷却结束立刻打出（取消窗口提前 0.06s 接招）
const INPUT_BUFFER_TIME := 0.24
const CANCEL_WINDOW := 0.06
## 剑第一段：动捕 Attack1 切片（0.917s / 命中帧 0.458s）播放倍率与命中延迟
const SWORD_ATK1_SPEED := 0.95
const SWORD_ATK1_HIT := 0.32
const REALMS := ["炼气一层", "炼气二层", "炼气三层", "炼气四层", "炼气五层", "炼气六层", "炼气七层",
	"炼气八层", "炼气九层", "筑基初期", "筑基中期", "筑基后期", "金丹初期", "金丹中期", "金丹后期",
	"元婴初期", "元婴中期", "化神初期"]

var main: Node = null
var model: Node3D = null
var anim: AnimationPlayer = null

# ---- base stats (reset every run) ----
var hp := 100.0
var hp_max := 100.0
var shield := 0.0
var shield_max := 0.0
var shield_t := 0.0
var shield_cd := 12.0
var level := 1
var xp := 0.0
var xp_next := 8.0
var move_speed := 4.3
var dmg_mult := 1.0
# 《墨境》式乘区：暴击 / 最终 / 墨灵 / 减伤
var crit_rate := 0.12
var crit_dmg := 1.65
var final_mult := 1.0
var pet_mult := 1.0
var pet_cd_mult := 1.0
var pet_rate_mult := 1.0
var dmg_taken_mult := 1.0

var atk_cd := 0.36
var atk_t := 0.0
var atk_extra := 0
var atk_pierce := 2
var atk_size := 1.0
var atk_dmg := 15.0
var qi_mult := 1.0

var thunder_cd := 3.6
var thunder_t := 0.0
var heavy_t := 0.0
var parry_t := 0.0
var thunder_radius := 3.0
var thunder_dmg := 42.0
var thunder_mult := 1.0
var thunder_chains := 0
var thunder_punish := 0

var swords_cd := 9.0
var swords_t := 0.0
var swords_duration := 5.0
var swords_active := 0.0
var swords_count := 8
var swords_dmg := 11.0
var swords_mult := 1.0
var swords_radius := 2.75
var swords_rot := 0.0
var swords_tick := 0.0
var swords_glow_t := 0.0
var swords_root: Node3D = null
var swords_ring: MeshInstance3D = null
var sword_nodes: Array = []

var dash_cd := 1.5
var dash_t := 0.0
var dash_active := 0.0
var dash_dir := Vector3.ZERO
var dash_speed := 26.6
var dash_hit: Dictionary = {}
var dash_dmg := 0.0
var dash_trail_t := 0.0

var regen := 0.0
var thorns := 0.0
var meteor_every := 0.0
var meteor_t := 0.0
var kill_max := 0
var kill_stacks := 0
var xp_gain := 1.0

# ---- 武打连招 / 移动 / 剑出鞘 ----
var atk_idx := 0
var atk_chain_t := 0.0
var lunge_t := 0.0
var lunge_dir := Vector3.FORWARD
var lunge_speed := 0.0
var _vel := Vector3.ZERO
var sword_mesh: Node3D = null
var sheath_mesh: Node3D = null
var sword_charge := 0
var sword_stance_t := 0.0
var sword_draw_pending := 0.0
var _sword_in_hand := false

# ---- runtime ----
var face_dir := Vector3(0, 0, 1)
var action_lock := 0.0
var invuln_t := 0.0
var hurt_t := 0.0
var dead := false
var input_enabled := false
var is_moving := false
var cur_anim := ""
var hub_mode := false
var meditating := false
var _anim_speed := 1.0
var _frozen := false
# 延迟命中帧（前摇结束才结算伤害与刀光）
var _hit_t := 0.0
var _hit_cb := Callable()
# ---- P3 3D 剑光拖尾：手掌骨骼 hand_R 驱动的剑尖/剑身世界空间采样 ----
var trail: SwordTrail = null
var _skel: Skeleton3D = null
var _hand_bone := -1
var _tip_local := Vector3.ZERO
var _hilt_local := Vector3.ZERO
# 攻击键输入缓冲
var buffer_atk := 0.0
# ---- P4 质感升级：布料模拟（腰后双飘带）/ 重心转移（前倾侧倾下蹲换脚）/ 脚步扬尘 / 剑身动态光 ----
var cloth: Array = []
var _hips_bone := -1
var _clip_local: Array = []
var _vel_prev := Vector3.ZERO
var _lean_p := 0.0
var _lean_r := 0.0
var _crouch := 0.0
var _crouch_v := 0.0
var _stride_acc := 0.0
var _stride_side := 1.0
var _bob := 0.0
var blade_glow := 0.0
var blade_pos := Vector3.ZERO
var blade_col := Color(0.62, 0.92, 1.0)


func setup(m: Node) -> void:
	main = m
	_attach_model(skin)
	if trail == null:
		trail = SwordTrail.new()
		add_child(trail)


## 换肤（标题界面「换装」按钮 / 存档读取）：释放旧模型，按皮肤重建模型引用并续播当前动作
func apply_skin(skin_name: String) -> void:
	if not HERO_SCENES.has(skin_name):
		skin_name = "yunyi"
	if skin_name == skin and model != null:
		return
	skin = skin_name
	var keep_anim := cur_anim
	var keep_speed := anim.speed_scale if anim != null else 1.0
	_attach_model(skin_name)
	if anim != null:
		if keep_anim != "" and anim.has_animation(keep_anim) and keep_anim != "Idle":
			anim.play(keep_anim, 0.0)
			anim.speed_scale = keep_speed
		else:
			cur_anim = "Idle"
			anim.play("Idle", 0.0)
			anim.speed_scale = 1.0
	_set_sword_in_hand(_sword_in_hand)


func _attach_model(skin_name: String) -> void:
	if model != null and is_instance_valid(model):
		remove_child(model)
		model.queue_free()
	var ps: PackedScene = load(str(HERO_SCENES.get(skin_name, HERO_SCENES["yunyi"])))
	model = ps.instantiate()
	model.scale = Vector3.ONE * 1.0
	add_child(model)
	anim = model.find_child("AnimationPlayer", true, false)
	sword_mesh = model.find_child("HeroSword", true, false)
	sheath_mesh = model.find_child("HeroSheath", true, false)
	# P3 剑光拖尾：从骨架 hand_R 骨骼反推剑尖/剑柄在手掌局部空间的偏移（hero_ml.glb 静止姿态：剑尖 y≈0.0、剑柄 y≈0.80）
	_skel = model.find_child("Skeleton3D", true, false) as Skeleton3D
	if _skel == null:
		for ch in model.find_children("*", "Skeleton3D", true, false):
			_skel = ch as Skeleton3D
			break
	_hand_bone = -1
	_hips_bone = -1
	if _skel != null:
		_hand_bone = _skel.find_bone("hand_R")
		_hips_bone = _skel.find_bone("hips")
		if _hand_bone >= 0:
			var rest_inv: Transform3D = _skel.get_bone_global_rest(_hand_bone).affine_inverse()
			_tip_local = rest_inv * Vector3(-0.21, 0.0, 0.03)
			_hilt_local = rest_inv * Vector3(-0.21, 0.80, 0.03)
	_setup_cloth(skin_name)
	_set_sword_in_hand(false)
	if anim != null:
		for nm in ["Idle", "Walk", "Run", "Meditate", "U_Spell_Idle", "U_Lantern_Idle", "U_IdleArms"]:
			if anim.has_animation(nm):
				anim.get_animation(nm).loop_mode = Animation.LOOP_LINEAR
		anim.play("Idle")
		cur_anim = "Idle"


## 山门里的师魂残影用：手里无剑，只留背鞘
func hide_hand_sword() -> void:
	_set_sword_in_hand(false)


func _set_sword_in_hand(on: bool) -> void:
	_sword_in_hand = on
	if sword_mesh != null and is_instance_valid(sword_mesh):
		sword_mesh.visible = on
	if sheath_mesh != null and is_instance_valid(sheath_mesh):
		sheath_mesh.visible = not on


func reset_run() -> void:
	_vel = Vector3.ZERO
	_vel_prev = Vector3.ZERO
	_lean_p = 0.0
	_lean_r = 0.0
	_crouch = 0.0
	_crouch_v = 0.0
	_stride_acc = 0.0
	_bob = 0.0
	blade_glow = 0.0
	if model != null and is_instance_valid(model):
		model.rotation = Vector3.ZERO
		model.position = Vector3.ZERO
	hub_mode = false
	meditating = false
	hp_max = 100.0
	hp = 100.0
	shield = 0.0
	shield_max = 0.0
	shield_t = 0.0
	shield_cd = 12.0
	level = 1
	xp = 0.0
	xp_next = 8.0
	move_speed = 4.3
	dmg_mult = 1.0
	crit_rate = 0.12
	crit_dmg = 1.65
	final_mult = 1.0
	pet_mult = 1.0
	pet_cd_mult = 1.0
	pet_rate_mult = 1.0
	dmg_taken_mult = 1.0
	atk_cd = 0.36
	atk_t = 0.0
	atk_extra = 0
	atk_pierce = 2
	atk_size = 1.0
	atk_dmg = 15.0
	qi_mult = 1.0
	thunder_cd = 3.6
	thunder_t = 0.0
	heavy_t = 0.0
	parry_t = 0.0
	thunder_radius = 3.0
	thunder_dmg = 42.0
	thunder_mult = 1.0
	thunder_chains = 0
	thunder_punish = 0
	swords_cd = 9.0
	swords_t = 0.0
	swords_active = 0.0
	swords_duration = 5.0
	swords_count = 8
	swords_dmg = 11.0
	swords_mult = 1.0
	swords_radius = 2.75
	swords_rot = 0.0
	swords_tick = 0.0
	swords_glow_t = 0.0
	dash_cd = 1.5
	dash_t = 0.0
	dash_active = 0.0
	dash_dmg = 0.0
	dash_hit.clear()
	regen = 0.0
	thorns = 0.0
	meteor_every = 0.0
	meteor_t = 0.0
	kill_max = 0
	kill_stacks = 0
	xp_gain = 1.0
	atk_idx = 0
	atk_chain_t = 0.0
	lunge_t = 0.0
	lunge_speed = 0.0
	_vel = Vector3.ZERO
	sword_charge = 0
	sword_stance_t = 0.0
	sword_draw_pending = 0.0
	_set_sword_in_hand(false)
	_hit_t = 0.0
	_hit_cb = Callable()
	if trail != null:
		trail.clear_now()
	buffer_atk = 0.0

	position = Vector3.ZERO
	rotation = Vector3.ZERO
	face_dir = Vector3(0, 0, 1)
	action_lock = 0.0
	invuln_t = 0.0
	hurt_t = 0.0
	dead = false
	input_enabled = false
	is_moving = false
	_clear_swords(true)
	# 山门积累：修炼境界 + 装备强化（持久成长）
	if main != null:
		apply_persistent(main.hub_state)
	if anim != null:
		_anim_speed = 1.0
		anim.speed_scale = 1.0
		anim.play("Idle", 0.1)
		cur_anim = "Idle"


## 山门持久成长（灵台修炼 / 青锋剑 / 玄墨道袍 / 护心玉）
func apply_persistent(p) -> void:
	if p == null:
		return
	var cult := int(p.get("cult", 0)) if p is Dictionary else int(p.cult)
	var sword := int(p.get("sword_lv", 0)) if p is Dictionary else int(p.sword_lv)
	var robe := int(p.get("robe_lv", 0)) if p is Dictionary else int(p.robe_lv)
	var pend := int(p.get("pendant_lv", 0)) if p is Dictionary else int(p.pendant_lv)
	hp_max += 12.0 * float(cult) + 16.0 * float(robe)
	hp = hp_max
	atk_dmg += 1.4 * float(cult) + 4.0 * float(sword)
	qi_mult += 0.05 * float(sword)
	thunder_dmg += 2.0 * float(cult) + 5.0 * float(pend)
	thunder_radius += 0.12 * float(cult)
	move_speed += 0.05 * float(cult)
	shield_max += 6.0 * float(robe)
	if shield_max > 0.0:
		shield = shield_max
		shield_t = shield_cd
	regen += 0.25 * float(pend)
	xp_gain += 0.06 * float(pend)
	if sword >= 3:
		atk_pierce += 1
	if cult >= 3:
		atk_size += 0.08


## 仅计算「山门持久成长」后的面板数值（给山门 HUD / 面板展示用），不改动实际状态。
static func preview_persistent(p) -> Dictionary:
	var out := {"hp_max": 100.0, "atk": 15.0, "thunder": 42.0, "shield": 0.0, "regen": 0.0, "speed": 4.3, "qi_mult": 1.0, "xp_gain": 1.0}
	if p == null:
		return out
	var cult := int(p.get("cult", 0)) if p is Dictionary else int(p.cult)
	var sword := int(p.get("sword_lv", 0)) if p is Dictionary else int(p.sword_lv)
	var robe := int(p.get("robe_lv", 0)) if p is Dictionary else int(p.robe_lv)
	var pend := int(p.get("pendant_lv", 0)) if p is Dictionary else int(p.pendant_lv)
	out["hp_max"] += 12.0 * float(cult) + 16.0 * float(robe)
	out["atk"] += 1.4 * float(cult) + 4.0 * float(sword)
	out["qi_mult"] += 0.05 * float(sword)
	out["thunder"] += 2.0 * float(cult) + 5.0 * float(pend)
	out["shield"] += 6.0 * float(robe)
	out["regen"] += 0.25 * float(pend)
	out["xp_gain"] += 0.06 * float(pend)
	out["speed"] += 0.05 * float(cult)
	return out


func reset_hub(pos: Vector3) -> void:
	hub_mode = true
	meditating = false
	position = Vector3(pos.x, 0.0, pos.z)
	rotation = Vector3.ZERO
	face_dir = Vector3(0, 0, -1)
	action_lock = 0.0
	invuln_t = 0.0
	hurt_t = 0.0
	dead = false
	input_enabled = true
	is_moving = false
	dash_active = 0.0
	lunge_t = 0.0
	swords_active = 0.0
	_vel = Vector3.ZERO
	sword_charge = 0
	sword_stance_t = 0.0
	sword_draw_pending = 0.0
	_set_sword_in_hand(false)
	_clear_swords(false)
	_hit_t = 0.0
	_hit_cb = Callable()
	if trail != null:
		trail.clear_now()
	buffer_atk = 0.0
	if anim != null:
		_anim_speed = 1.0
		anim.speed_scale = 1.0
		anim.play("Idle", 0.15)
		cur_anim = "Idle"


func set_meditating(on: bool) -> void:
	meditating = on
	if on and anim != null:
		play_loop("Meditate", 0.25)
	elif anim != null and hub_mode:
		play_loop("Idle", 0.25)


func set_frozen(f: bool) -> void:
	if _frozen == f:
		return
	_frozen = f
	if anim != null:
		anim.speed_scale = 0.0 if f else _anim_speed


func realm() -> String:
	return REALMS[clampi(level - 1, 0, REALMS.size() - 1)]


func mult() -> float:
	return dmg_mult * (1.0 + 0.03 * float(kill_stacks))


static func xp_next_for(lv: int) -> float:
	return float(int(8 + (lv - 1) * 4 + pow(float(lv - 1), 1.35) * 1.2))


# ===========================================================================
# TICK
# ===========================================================================
func tick(dt: float) -> void:
	if dead:
		return
	if hub_mode:
		_tick_hub(dt)
		_tick_steps(dt)
		_tick_cloth(dt)
		_weight_shift(dt)
		return
	action_lock = maxf(0.0, action_lock - dt)
	invuln_t = maxf(0.0, invuln_t - dt)
	hurt_t = maxf(0.0, hurt_t - dt)
	atk_t = maxf(0.0, atk_t - dt)
	atk_chain_t = maxf(0.0, atk_chain_t - dt)
	if atk_chain_t <= 0.0:
		atk_idx = 0
	# 延迟命中帧：前摇走完才结算（顿帧/冻结期间不推进）
	if _hit_t > 0.0:
		_hit_t -= dt
		if _hit_t <= 0.0:
			var cb: Callable = _hit_cb
			_hit_cb = Callable()
			if cb.is_valid() and not dead:
				cb.call()
	buffer_atk = maxf(0.0, buffer_atk - dt)
	thunder_t = maxf(0.0, thunder_t - dt)
	swords_t = maxf(0.0, swords_t - dt)
	dash_t = maxf(0.0, dash_t - dt)
	heavy_t = maxf(0.0, heavy_t - dt)
	parry_t = maxf(0.0, parry_t - dt)

	if shield_max > 0.0:
		shield_t -= dt
		if shield_t <= 0.0 and shield < shield_max:
			shield = shield_max
			shield_t = shield_cd
			main.vfx.ring_pulse(position, 1.5, Color(0.45, 0.95, 0.82, 0.9), 0.5)
	if regen > 0.0 and hp < hp_max:
		hp = minf(hp_max, hp + regen * dt)

	# 剑出鞘倒计时 / 自动收剑
	if sword_stance_t > 0.0:
		sword_stance_t = maxf(0.0, sword_stance_t - dt)
		if sword_stance_t <= 0.0 and not dead:
			_end_sword_stance()
	if sword_draw_pending > 0.0:
		sword_draw_pending -= dt
		if sword_draw_pending <= 0.0:
			_on_sword_drawn()

	var mv := Vector3.ZERO
	if input_enabled:
		mv = _move_input_world()
		_update_move_facing(mv, dt)
		_try_input(mv)

	# 移动：加减速速度矢量（不是贴图平移）—— 起步蹬地加速、松键滑步刹停、出招时刹步有重量
	if dash_active > 0.0:
		var step: float = minf(dash_active, dt)
		position += dash_dir * dash_speed * step
		dash_active -= dt
		dash_trail_t -= dt
		_vel = dash_dir * dash_speed * 0.5
		if dash_trail_t <= 0.0:
			dash_trail_t = 0.045
			main.vfx.dash_trail(position, Color(0.55, 0.9, 0.98))
		if dash_dmg > 0.0:
			_dash_hit_enemies()
		is_moving = false
	else:
		var desired := mv * move_speed
		var rate := ACCEL if mv.length() > 0.08 else DECEL
		if lunge_t > 0.0:
			var ls: float = minf(lunge_t, dt)
			position += lunge_dir * lunge_speed * ls
			lunge_t -= dt
			desired = Vector3.ZERO
		elif action_lock > 0.05:
			# 出拳/拔剑硬直里脚步刹停（由动作本身驱动重心）
			desired = Vector3.ZERO
			rate = DECEL * 2.2
		_vel = _vel.move_toward(desired, rate * dt)
		if _vel.length() > 0.02:
			position += _vel * dt
		is_moving = _vel.length() > 0.55

	var flat := Vector3(position.x, 0.0, position.z)
	if flat.length() > BOUND:
		flat = flat.normalized() * BOUND
	position = Vector3(flat.x, 0.0, flat.z)

	var target_yaw := atan2(face_dir.x, face_dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(1.0 - exp(-20.0 * dt), 0.0, 1.0))

	if swords_active > 0.0:
		_tick_swords(dt)
	if meteor_every > 0.0:
		meteor_t -= dt
		if meteor_t <= 0.0:
			_cast_meteor()
			meteor_t = meteor_every
	_tick_trail(dt)
	_update_anim()
	_tick_steps(dt)
	_tick_cloth(dt)
	_weight_shift(dt)


## 3D 剑光拖尾：持剑挥砍（Attack1/2/3/Heavy）期间每帧沿 hand_R 骨骼取剑身内缘与剑尖世界坐标，
## 剑意越满拖尾越金（0 层青白 → 3 层鎏金），不挥砍即停止采样让残影自然淡出；
## 同时输出剑身动态光（blade_pos / blade_col / blade_glow）给 main 的剑光点光源
func _tick_trail(dt: float = 0.0) -> void:
	if _skel == null or _hand_bone < 0 or not is_instance_valid(_skel):
		blade_glow = maxf(0.0, blade_glow - 5.0 * maxf(dt, 0.016))
		return
	var swinging: bool = _sword_in_hand and not dead and (cur_anim in ["Attack1", "Attack2", "Attack3", "Heavy", "U_Sword_RegA", "U_Sword_RegB", "U_Sword_RegC", "U_Sword_Heavy", "U_Sword_Dash"])
	var holding: bool = _sword_in_hand and not dead and (cur_anim == "DrawSword" or cur_anim == "Sheathe" or cur_anim == "Cast")
	if not swinging and not holding:
		if trail != null:
			trail.stop()
		blade_glow = maxf(0.0, blade_glow - 5.0 * maxf(dt, 0.016))
		return
	var g: Transform3D = _skel.global_transform * _skel.get_bone_global_pose(_hand_bone)
	var hilt: Vector3 = g * _hilt_local
	var tip: Vector3 = g * _tip_local
	var col: Color = Color(0.62, 0.92, 1.0, 1.0)
	if sword_charge >= 2:
		col = Color(1.0, 0.84, 0.42, 1.0)
	elif sword_charge == 1:
		col = Color(0.82, 0.95, 1.0, 1.0)
	blade_pos = hilt.lerp(tip, 0.72)
	blade_col = col
	blade_glow = 1.0 if swinging else 0.55
	if not swinging:
		if trail != null:
			trail.stop()
		return
	if trail != null:
		trail.push_point(hilt.lerp(tip, 0.12), tip, col)


# ===========================================================================
# P4 质感升级：布料模拟 / 重心转移 / 脚步扬尘
# ===========================================================================
func _setup_cloth(skin_name: String) -> void:
	var c_root := Color(0.34, 0.06, 0.06)
	var c_tip := Color(0.86, 0.18, 0.12)
	if skin_name == "yanzhao":
		c_root = Color(0.40, 0.08, 0.06)
		c_tip = Color(0.96, 0.38, 0.16)
	if cloth.is_empty():
		for i in 2:
			var rb := ClothRibbon.new()
			rb.name = "ClothRibbon%d" % i
			add_child(rb)
			cloth.append(rb)
	var phases := [0.0, 1.9]
	for i in cloth.size():
		var rb: ClothRibbon = cloth[i]
		rb.style(c_root, c_tip, 0.30, 10, 0.155, 0.112, float(phases[i % 2]))
		rb._ready_sim = false
	# 钉点：上背肩胛两侧（仙侠披帛飘带从肩后垂下，跑动/出招时向后甩起，45° 镜头下清晰可见）
	_clip_local.clear()
	if _skel != null and _hips_bone >= 0:
		var rest_inv: Transform3D = _skel.get_bone_global_rest(_hips_bone).affine_inverse()
		_clip_local.append(rest_inv * Vector3(0.105, 1.40, -0.145))
		_clip_local.append(rest_inv * Vector3(-0.105, 1.40, -0.145))
	else:
		_clip_local.append(Vector3(0.105, 1.40, -0.145))
		_clip_local.append(Vector3(-0.105, 1.40, -0.145))


func _cloth_tops() -> Array:
	var out: Array = [Vector3.ZERO, Vector3.ZERO]
	if _skel != null and _hips_bone >= 0 and is_instance_valid(_skel) and _clip_local.size() >= 2:
		var g: Transform3D = _skel.global_transform * _skel.get_bone_global_pose(_hips_bone)
		out[0] = g * (_clip_local[0] as Vector3)
		out[1] = g * (_clip_local[1] as Vector3)
	elif _clip_local.size() >= 2:
		out[0] = global_transform * (_clip_local[0] as Vector3)
		out[1] = global_transform * (_clip_local[1] as Vector3)
	return out


func _tick_cloth(dt: float) -> void:
	if cloth.is_empty() or dt <= 0.0:
		return
	var tops := _cloth_tops()
	var body_c := Vector3(position.x, 0.95, position.z)
	var t: float = main.game_time if main != null else 0.0
	var back: Vector3 = -face_dir if face_dir.length() > 0.01 else Vector3(0.0, 0.0, -1.0)
	for r in cloth:
		var rb: ClothRibbon = r
		if not is_instance_valid(rb):
			continue
		if not rb._ready_sim:
			rb.reset_to(tops[0], tops[1], back)
		rb.simulate(dt, tops[0], tops[1], body_c, 0.25, _vel, t)


## 布料冲量：出招/闪避/受击时给飘带一个瞬时加速度（衰减很快，像被动作甩出去）
func _cloth_kick(v: Vector3) -> void:
	for r in cloth:
		if is_instance_valid(r):
			(r as ClothRibbon).kick(v * 30.0)


## 脚步事件：按行走距离/步幅触发（慢走短步幅、奔跑长步幅），每次落脚 → 扬尘 + 尘印；返回是否落脚
func _tick_steps(dt: float) -> void:
	var spd := _vel.length()
	if spd < 0.75 or dt <= 0.0 or dash_active > 0.0:
		return
	var slen: float = 0.68 + 0.42 * clampf(spd / 4.3, 0.0, 1.0)
	_stride_acc += spd * dt
	if _stride_acc >= slen:
		_stride_acc -= slen
		_stride_side = -_stride_side
		if main != null and main.vfx != null:
			var right: Vector3 = face_dir.cross(Vector3.UP)
			var fp: Vector3 = position + right * (0.10 * _stride_side) - face_dir * 0.10
			main.vfx.footstep(fp, right * _stride_side, spd > WALK_MAX_SPEED and not hub_mode)
		if main != null and main.has_method("sfx") and (main.state == "playing" or main.state == "hub"):
			main.sfx("sfx_step_lib", 0.12 if hub_mode else 0.16, randf_range(0.9, 1.12))


## 重心转移：程序化体态层（叠在动捕之上）
##  - 加速前倾 / 变向侧倾（加速度 → 躯干倾角，弹簧平滑）
##  - 闪避/出拳蓄力的下蹲压重心（二阶弹簧回弹）
##  - 换脚起伏（按步幅相位上下 + 左右微摆）, 贴地感与力量感来自这里
func _weight_shift(dt: float) -> void:
	if model == null or not is_instance_valid(model):
		return
	if dt <= 0.0:
		return
	var acc := (_vel - _vel_prev) / dt
	_vel_prev = _vel
	acc.y = 0.0
	var spd := _vel.length()
	var fwd := face_dir
	fwd.y = 0.0
	if fwd.length() < 0.01:
		fwd = Vector3(0.0, 0.0, 1.0)
	fwd = fwd.normalized()
	var right: Vector3 = fwd.cross(Vector3.UP)
	var a_f: float = acc.dot(fwd)
	var a_r: float = acc.dot(right)
	var v_r: float = _vel.dot(right)
	var spd_n: float = clampf(spd / 7.0, 0.0, 1.2)
	var target_p: float = clampf(a_f * 0.016 + spd_n * 2.6, -9.0, 12.0)
	var target_r: float = clampf(-a_r * 0.022 - v_r * 1.5, -11.0, 11.0)
	_lean_p = lerpf(_lean_p, target_p, clampf(1.0 - exp(-9.0 * dt), 0.0, 1.0))
	_lean_r = lerpf(_lean_r, target_r, clampf(1.0 - exp(-11.0 * dt), 0.0, 1.0))
	# 下蹲：闪避中重心压低、出拳/突刺时蓄力下压、收招回弹
	var target_c := 0.0
	if dash_active > 0.0:
		target_c = 0.95
	elif action_lock > 0.0 and (cur_anim == "Punch1" or cur_anim == "Punch2" or cur_anim == "Kick3" or cur_anim == "Attack3" or cur_anim == "Attack1"):
		target_c = 0.34
	_crouch_v += ((target_c - _crouch) * 230.0 - _crouch_v * 21.0) * dt
	_crouch = clampf(_crouch + _crouch_v * dt, -0.12, 1.25)
	# 换脚起伏：步幅相位（与 _tick_steps 步幅公式严格一致）
	var slen: float = 0.68 + 0.42 * clampf(spd / 4.3, 0.0, 1.0)
	var moving: bool = is_moving and spd > 0.55
	var phase: float = _stride_acc / slen
	var want_bob: float = (sin(phase * TAU) * clampf(spd / 5.5, 0.25, 1.0)) if moving else 0.0
	_bob = lerpf(_bob, want_bob, clampf(1.0 - exp(-16.0 * dt), 0.0, 1.0))
	model.rotation = Vector3(deg_to_rad(_lean_p), 0.0, deg_to_rad(_lean_r))
	var sway: float = sin(phase * TAU) * 0.024 * clampf(spd / 5.5, 0.0, 1.0) if moving else 0.0
	model.position = Vector3(sway, -_crouch * 0.10 - _bob * 0.026, 0.0)


func _reset_weight() -> void:
	_vel_prev = Vector3.ZERO
	_lean_p = 0.0
	_lean_r = 0.0
	_crouch = 0.0
	_crouch_v = 0.0
	_stride_acc = 0.0
	_bob = 0.0
	blade_glow = 0.0
	if model != null and is_instance_valid(model):
		model.rotation = Vector3.ZERO
		model.position = Vector3.ZERO


func _tick_hub(dt: float) -> void:
	action_lock = maxf(0.0, action_lock - dt)
	var mv := Vector3.ZERO
	if input_enabled and not meditating:
		mv = _move_input_world()
	# 山门闲逛：同样走加减速模型（起步 → 快步 → 收步），脚速与地面速度同步
	var desired := mv * HUB_WALK_SPEED
	var rate := ACCEL if mv.length() > 0.08 else DECEL
	_vel = _vel.move_toward(desired, rate * dt)
	if _vel.length() > 0.03:
		position += _vel * dt
	is_moving = _vel.length() > 0.45
	if mv.length() > 0.08:
		face_dir = mv.normalized()
	var flat := Vector3(position.x, 0.0, position.z)
	if flat.length() > HUB_BOUND:
		flat = flat.normalized() * HUB_BOUND
	position = Vector3(flat.x, 0.0, flat.z)
	var target_yaw := atan2(face_dir.x, face_dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(1.0 - exp(-11.0 * dt), 0.0, 1.0))
	if anim == null or action_lock > 0.0:
		return
	var spd := _vel.length()
	var want := "Idle"
	var sp := 1.0
	if meditating:
		want = "Meditate"
	elif is_moving:
		# 慢走用动捕 Walk、快走/小跑用动捕 Run；播放速率 = 地面速度 / 动捕实测步速
		if spd <= WALK_MAX_SPEED:
			want = "Walk"
			sp = clampf(spd / NAT_WALK, 0.6, 1.6)
		else:
			want = "Run"
			sp = clampf(spd / NAT_RUN, 0.68, 2.2)
	if cur_anim != want or not anim.is_playing():
		play_loop(want, 0.18)
	if want == "Walk" or want == "Run":
		_anim_speed = sp
		if not _frozen:
			anim.speed_scale = sp


## 屏幕相对输入 → 世界方向（镜头绕 Y 偏转 45°，WASD 跟随画面上下左右）
func _move_input_world() -> Vector3:
	var ax := Input.get_axis("move_left", "move_right")
	var az := Input.get_axis("move_up", "move_down")
	var v := Vector2(ax, az)
	if v.length() < 0.01:
		return Vector3.ZERO
	if v.length() > 1.0:
		v = v.normalized()
	var cam: Camera3D = main.cam if main != null else null
	if cam == null:
		return Vector3(v.x, 0.0, v.y)
	var fwd := -cam.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() > 0.001:
		fwd = fwd.normalized()
	else:
		fwd = Vector3(0.0, 0.0, -1.0)
	var right := cam.global_transform.basis.x
	right.y = 0.0
	if right.length() > 0.001:
		right = right.normalized()
	else:
		right = Vector3(1.0, 0.0, 0.0)
	return (right * v.x - fwd * v.y).normalized() * minf(1.0, v.length())


func _aim_dir() -> Vector3:
	if main == null:
		return face_dir
	var fv: Vector3 = main.aim_point - position
	fv.y = 0.0
	if fv.length() < 0.06:
		return face_dir
	return fv.normalized()


func _turn_face_toward(target_dir: Vector3, max_rad: float) -> void:
	if target_dir.length_squared() < 0.0001:
		return
	var cur_a := atan2(face_dir.x, face_dir.z)
	var tgt_a := atan2(target_dir.x, target_dir.z)
	var diff := wrapf(tgt_a - cur_a, -PI, PI)
	var na := cur_a + clampf(diff, -max_rad, max_rad)
	face_dir = Vector3(sin(na), 0.0, cos(na))


func _update_move_facing(mv: Vector3, dt: float) -> void:
	# 哈迪斯式朝向状态机：闪避朝位移方向；出手前摇微追踪鼠标；发力/收招锁朝向；自由移动面朝移动方向（消除滑步/太空步）；静止站定对峙鼠标
	if dash_active > 0.0:
		face_dir = dash_dir
		return
	if _hit_t > 0.0:
		# 出招磁吸锁定期间咬住目标（敌人移动也跟住），除非玩家大幅甩动鼠标超过 40° 主动改向
		if _magnet_target != null and is_instance_valid(_magnet_target) and not _magnet_target.dead:
			var td: Vector3 = _magnet_target.position - position
			td.y = 0.0
			var ad := _aim_dir()
			var aim_off := acos(clampf(face_dir.dot(ad), -1.0, 1.0)) if td.length_squared() > 0.001 else 0.0
			if td.length_squared() > 0.001 and acos(clampf(td.normalized().dot(ad), -1.0, 1.0)) < deg_to_rad(40.0):
				_turn_face_toward(td.normalized(), 22.0 * dt)
			elif aim_off > deg_to_rad(40.0):
				_turn_face_toward(ad, 14.0 * dt)
		else:
			_turn_face_toward(_aim_dir(), 11.0 * dt)
		return
	if action_lock > 0.0:
		return
	if mv.length() > 0.08:
		_turn_face_toward(mv.normalized(), 15.0 * dt)
	else:
		_turn_face_toward(_aim_dir(), 16.0 * dt)


func _snap_face_to_aim() -> void:
	face_dir = _aim_dir()


## 哈迪斯/墨境式软锁敌磁吸：附近扇形内有妖物时把拳锋/剑锋吸向最近目标（贴身目标放宽角度自动缠斗）
var _magnet_target: Node3D = null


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
	_magnet_target = best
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


func _try_input(_mv: Vector3) -> void:
	if Input.is_action_pressed("attack"):
		if atk_t <= 0.0 and action_lock <= 0.02:
			_cast_slash()
		else:
			# 攻击键按下落在冷却/收招里 → 记入输入缓冲，窗口一开立刻接招
			buffer_atk = INPUT_BUFFER_TIME
	elif buffer_atk > 0.0 and atk_t <= CANCEL_WINDOW and action_lock <= 0.03:
		buffer_atk = 0.0
		_cast_slash()
	if Input.is_action_just_pressed("sword_draw"):
		_try_draw_sword()
	if Input.is_action_just_pressed("skill_thunder") and thunder_t <= 0.0:
		_cast_thunder()
	if Input.is_action_just_pressed("skill_swords") and swords_t <= 0.0:
		_cast_swords()
	if Input.is_action_just_pressed("dash") and dash_t <= 0.0:
		_cast_dash(_mv)
	if Input.is_action_just_pressed("heavy_strike") and heavy_t <= 0.0:
		_cast_heavy_strike()
	if Input.is_action_just_pressed("parry") and parry_t <= 0.0:
		_cast_parry()


# ===========================================================================
# 剑意 / 拔剑出鞘 / 收剑入鞘
# ===========================================================================
func _try_draw_sword() -> void:
	if sword_stance_t > 0.0 or sword_draw_pending > 0.0 or action_lock > 0.0 or dead:
		return
	if sword_charge < SWORD_CHARGE_MAX:
		main.sfx("sfx_wood_deny", 0.45, 1.0)
		main.vfx.float_text(position + Vector3(0.0, 1.95, 0.0), "剑意未满 %d/3 · 拳脚命中蓄势" % sword_charge, Color("cfd6e6"), 0.72)
		return
	# 探手搭柄：剑仍背在身后
	_snap_face_to_aim()
	play_action("DrawSword", 0.52, float(ACTION_SPEED["DrawSword"]))
	sword_draw_pending = 0.33
	main.sfx("sfx_sword_draw", 0.85, 1.0)


func _on_sword_drawn() -> void:
	_set_sword_in_hand(true)
	sword_charge = 0
	sword_stance_t = SWORD_STANCE_TIME
	invuln_t = maxf(invuln_t, 0.15)
	main.sfx("sfx_sword_ring", 0.7, 1.05)
	main.sfx("sfx_steel_clash", 0.28, 1.12)
	main.vfx.flip(14, position + Vector3(0.0, 1.0, 0.0), 2.4, true, Color(0.78, 0.96, 1.0, 0.95), 44.0)
	main.vfx.ring_pulse(position, 2.6, Color(0.62, 0.92, 1.0, 0.95), 0.36)
	if main.gh != null:
		main.gh.slash(position + Vector3(0, 1.15, 0), face_dir, 3.0, 210.0, 12.0, Color(0.6, 0.94, 1.0), 0.36, false, false)
		main.gh.cast_ring(position + Vector3(0, 1.2, 0), Color(0.55, 0.9, 1.0), 3.4, 0.42)
	# 出鞘气浪：青霜回旋环弧（墨金书法斩贴图）
	main.vfx.add_card("real_star_flare_cyan", position, Vector3.ZERO, 4.4, 0.42, Color(0.88, 0.98, 1.0), 45.0, 1.55, 0.0)
	main.vfx.add_card("real_shock_ring", position, Vector3.ZERO, 3.6, 0.34, Color(0.8, 0.95, 1.0), 0.0, 0.55, 0.0)
	main.vfx.pack_card("magic_bagua_gold", position, Vector3.ZERO, 3.8, 0.6, Color(1.0, 0.93, 0.74), 60.0, 0.26, 0.0)
	main.vfx.slash_card("slash_ring", position, Vector3.ZERO, 3.2, false, 0.36, Color(0.86, 0.97, 1.0), 95.0, 1.0, 0.0)
	main.vfx.slash_card("slash_cyan", position, face_dir, 3.4, false, 0.30, Color(0.92, 0.98, 1.0), 0.0, 1.05, 0.3)
	main.vfx.spark(position + Vector3(0.0, 1.0, 0.0), Color(0.82, 0.97, 1.0, 0.95), 14, 8.0, 0.34, 0.22, main.vfx.spr("sparkle"), true, -1.5)
	main.vfx.float_text(position + Vector3(0.0, 2.0, 0.0), "剑出鞘！", Color("a8e8ff"), 1.0, true)
	main.punch(0.18)


func _end_sword_stance() -> void:
	sword_stance_t = 0.0
	sword_draw_pending = 0.0
	_set_sword_in_hand(false)
	if action_lock <= 0.0 and not hub_mode and not dead:
		play_action("Sheathe", 0.42, float(ACTION_SPEED["Sheathe"]))


func _add_sword_charge(n: int) -> void:
	if sword_stance_t > 0.0 or sword_draw_pending > 0.0:
		return
	var prev := sword_charge
	sword_charge = mini(SWORD_CHARGE_MAX, sword_charge + n)
	if sword_charge == prev:
		return
	if sword_charge >= SWORD_CHARGE_MAX:
		main.sfx("sfx_sword_ring", 0.6, 1.2)
		main.vfx.ring_pulse(position, 1.7, Color(0.62, 0.92, 1.0, 0.9), 0.34)
		main.vfx.flip(14, position + Vector3(0.0, 1.05, 0.0), 1.7, true, Color(0.8, 0.97, 1.0, 0.9), 44.0)
		main.vfx.float_text(position + Vector3(0.0, 2.05, 0.0), "剑意圆满 · 按 R 拔剑", Color("9fe6ff"), 0.86)
	else:
		main.vfx.spark(position + Vector3(0.0, 1.1, 0.0), Color(0.72, 0.93, 1.0, 0.85), 4, 3.6, 0.26, 0.16, main.vfx.spr("sparkle"), true, -1.0)


# ===========================================================================
# SKILLS — 平时拳脚三连（攒剑意），出鞘后剑三连
# ===========================================================================
func _cast_slash() -> void:
	buffer_atk = 0.0
	if sword_stance_t > 0.0:
		_cast_sword_combo()
	else:
		_cast_fist_combo()


## 拳脚三连：左刺拳 → 右重拳 → 鞭腿侧踹。三段式：按下 = 前摇起手 + 垫步，命中帧才出拳风/结算伤害，
## 收招阶段可被输入缓冲提前取消接下一段。命中帧时刻取自动捕手速峰值（Punch1 f14 / Punch2 f22）。
func _cast_fist_combo() -> void:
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
	main.sfx("sfx_punch_whoosh", 0.16, 0.90 if step == 2 else 1.02)
	# 出拳甩动腰后飘带（左右手交替 → 飘带反向甩）
	var rgt: Vector3 = face_dir.cross(Vector3.UP)
	_cloth_kick(-face_dir * 2.1 + Vector3(0.0, 0.95, 0.0) + rgt * (1.25 if step == 1 else -1.05))


func _schedule_hit(delay: float, cb: Callable) -> void:
	_hit_t = delay
	_hit_cb = cb


func _fist_hit_punch(step: int, base_dmg: float) -> void:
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
		_add_sword_charge(2 if n >= 2 else 1)


func _fist_hit_kick(base_dmg: float) -> void:
	main.vfx.slash_arc(position, face_dir, 2.55, 116.0, Color(1.0, 0.84, 0.56), 0.0, 0.2, 14.0)
	# 墨金书法斩 · 鞭腿重弧
	main.vfx.slash_card("slash_heavy", position, face_dir, 3.5, false, 0.28, Color(1.0, 0.96, 0.88), 14.0)
	main.vfx.pack_card("melee_kick_arc", position, face_dir, 3.9, 0.26, Color(1.0, 0.95, 0.86), 0.0, 1.05, 0.45)
	main.vfx.add_card("real_slash_trail", position, face_dir, 3.8, 0.24, Color(1.0, 0.88, 0.66), 0.0, 1.06, 0.5)
	if main.gh != null:
		main.gh.slash(position + Vector3(0, 0.75, 0) + face_dir * 0.4, face_dir, 2.6, 110.0, -10.0, Color(1.0, 0.78, 0.38), 0.26, true, false)
	var n: int = main.melee_arc(position + face_dir * 1.0, face_dir, 2.65, 62.0, base_dmg * 2.05, {
		"kind": "fist", "hit_vfx": "fist", "knock": 11.2, "big": true, "fist": true, "finisher": true,
	})
	if n > 0:
		_push_lunge(0.36, 0.09)
		_add_sword_charge(2 if n >= 2 else 1)
	else:
		main.sfx("sfx_punch_whoosh", 0.52, 0.86)


## 剑出鞘后的剑三连（斜劈 → 反撩 → 突刺）+ 剑气纵横
func _cast_sword_combo() -> void:
	_snap_face_to_aim()
	_soft_aim(5.4, 64.0)
	var step := atk_idx
	atk_idx = (atk_idx + 1) % 3
	atk_chain_t = 1.1
	sword_stance_t = minf(SWORD_STANCE_TIME + 2.0, sword_stance_t + 0.5)
	_cloth_kick(-face_dir * 2.2 + Vector3(0.0, 1.05, 0.0) + face_dir.cross(Vector3.UP) * (1.5 if step == 1 else -1.5))
	var base_dmg: float = atk_dmg * qi_mult * mult()
	if step == 2:
		# 第三段 · 突刺：后撤蓄劲压剑 → 弓步突刺命中 → 定势收势
		atk_t = maxf(atk_cd * 1.45, 0.66)
		play_action("Attack3", 0.56, float(ACTION_SPEED["Attack3"]))
		lunge_t = 0.16
		lunge_dir = face_dir
		lunge_speed = _closing_step(2.0, 1.75) / lunge_t
		_schedule_hit(0.28, _sword_thrust_hit.bind(base_dmg))
	elif step == 0:
		# 第一段 · 斜劈：高举过顶前摇 → 刀锋峰值落点结算 → 顺势收刀
		atk_t = 0.64
		play_action("Attack1", 0.54, SWORD_ATK1_SPEED)
		lunge_t = 0.16
		lunge_dir = face_dir
		lunge_speed = _closing_step(1.65, 1.35) / lunge_t
		_schedule_hit(SWORD_ATK1_HIT, _sword_slash_hit.bind(0, -20.0, base_dmg))
	else:
		# 第二段 · 反撩：翻腕沉刃前摇 → 反手撩刃金弧 → 回身收势
		atk_t = 0.56
		play_action("Attack2", 0.44, float(ACTION_SPEED["Attack2"]))
		lunge_t = 0.12
		lunge_dir = face_dir
		lunge_speed = _closing_step(1.65, 1.25) / lunge_t
		_schedule_hit(0.20, _sword_slash_hit.bind(1, 16.0, base_dmg))


func _sword_thrust_hit(base_dmg: float) -> void:
	lunge_dir = face_dir
	lunge_t = 0.09
	lunge_speed = 4.2
	var center: Vector3 = position + face_dir * 1.15
	main.sfx("sfx_sword_swing", 0.9, 0.92)
	var n_thrust: int = main.melee_arc(center, face_dir, 3.35, 44.0, base_dmg * 2.05, {
		"kind": "slash", "hit_vfx": "slash", "knock": 8.6, "big": true, "tilt": 0.0, "arc_span": 150.0, "finisher": true,
	})
	if n_thrust > 0:
		_push_lunge(0.30, 0.08)
	main.vfx.thrust_streak(position, face_dir, 5.2, Color(0.80, 0.97, 1.0, 1.0), 0.26)
	if main.gh != null:
		main.gh.slash(position + Vector3(0, 1.05, 0) + face_dir * 0.9, face_dir, 2.4, 42.0, 0.0, Color(0.62, 0.95, 1.0), 0.30, false, false)
	main.vfx.slash_card("slash_thrust", position, face_dir, 5.0, false, 0.30, Color(1.0, 0.97, 0.88), 0.0, 1.0, 0.9)
	main.punch(0.20)
	_spawn_sword_qi(2, base_dmg)


## 挥剑命中帧：墨金书法斩 · 斜劈（正手金弧）/ 反撩（反手镜像金弧）+ 弧形判定 + 破风声
func _sword_slash_hit(step: int, tilt: float, base_dmg: float) -> void:
	main.sfx("sfx_sword_swing", 0.85 if step == 0 else 0.95, randf_range(0.92, 1.04) if step == 0 else randf_range(1.04, 1.12))
	if main.gh != null:
		main.gh.slash(position + Vector3(0, 1.08, 0) + face_dir * 0.25, face_dir, 3.2, 128.0, -24.0 if step == 0 else 22.0,
			Color(0.72, 0.94, 1.0) if step == 0 else Color(1.0, 0.84, 0.45), 0.34, step == 1, false)
	main.vfx.slash_card("slash_gold", position, face_dir, 3.8, step == 1, 0.34, Color(1.0, 0.97, 0.9), 16.0 if step == 0 else -16.0)
	var n_sl: int = main.melee_arc(position + face_dir * 0.35, face_dir, 2.95, 74.0, base_dmg * 1.22, {
		"kind": "slash", "hit_vfx": "slash", "knock": 5.4, "big": false, "tilt": tilt, "arc_span": 132.0,
		"yaw_extra": -18.0 if step == 0 else 18.0,
	})
	if n_sl > 0:
		_push_lunge(0.24, 0.08)
	_spawn_sword_qi(step, base_dmg)


func _spawn_sword_qi(step: int, base_dmg: float) -> void:
	var count := 1 + atk_extra
	var spread_total := deg_to_rad(11.0 * float(count - 1))
	for i in count:
		var a := 0.0
		if count > 1:
			a = lerpf(-spread_total * 0.5, spread_total * 0.5, float(i) / float(count - 1))
		var d := face_dir.rotated(Vector3.UP, a)
		var start := position + Vector3(0, 0.95, 0) + d * 0.95
		main.spawn_shot("sword_qi", start, d, {
			"speed": 17.0 if step == 2 else 15.5, "life": 0.95, "radius": 0.9 * atk_size,
			"dmg": base_dmg * (0.9 if step == 2 else 0.72), "pierce": atk_pierce, "size": atk_size * (1.25 if step == 2 else 1.0),
		})
	main.vfx.sword_qi_cast(position, face_dir, step == 2)

func _cast_thunder() -> void:
	thunder_t = thunder_cd
	var target: Vector3 = main.aim_point
	var off: Vector3 = target - position
	off.y = 0.0
	if off.length() > 11.5:
		off = off.normalized() * 11.5
	target = position + off
	play_action("U_Throw", 0.52, 1.2)
	face_dir = (target - position).normalized() if Vector2(target.x - position.x, target.z - position.z).length() > 0.2 else face_dir
	_cloth_kick(Vector3(0, 2.2, 0) - face_dir * 1.4)
	if main.gh != null:
		main.gh.seal(target, thunder_radius * 0.92, Color(0.65, 0.9, 1.0), 0.58, 4, 1.4)
		main.gh.cast_ring(position + Vector3(0, 1.5, 0), Color(0.65, 0.88, 1.0), 2.2, 0.40)
	main.cast_thunder(target, thunder_radius, thunder_dmg * thunder_mult * mult(), 0.50)


func _cast_swords() -> void:
	swords_t = swords_cd
	swords_active = swords_duration
	swords_tick = 0.0
	swords_glow_t = 0.0
	_snap_face_to_aim()
	play_action("U_Spell_Enter", 0.42, 1.1)
	_cloth_kick(Vector3(0, 2.4, 0) + face_dir * 0.8)
	if main.gh != null:
		main.gh.seal(position, swords_radius + 0.6, Color(0.45, 0.85, 1.0), 2.2, 8, 0.35)
		main.gh.cast_ring(position + Vector3(0, 1.2, 0), Color(0.45, 0.85, 1.0), swords_radius * 2.2, 0.5)
	main.sfx("sfx_sword_ring", 0.55)
	main.sfx("sfx_sword_draw", 0.5, 1.15)
	_spawn_swords()


func _spawn_swords() -> void:
	_clear_swords(false)
	if swords_root == null:
		swords_root = Node3D.new()
		swords_root.name = "SwordArray"
		main.add_child(swords_root)
	sword_nodes.clear()
	for i in swords_count:
		var s: Node3D = SWORD_SCENE.instantiate()
		swords_root.add_child(s)
		s.scale = Vector3.ONE * 1.3
		sword_nodes.append(s)
	swords_ring = FxUtil.ground_quad(FxUtil.TEX_DIR + "glow_ring.png", Color(0.7, 0.95, 1.0, 0.75),
		Vector2(swords_radius * 2.0 / 0.72, swords_radius * 2.0 / 0.72), true)
	swords_root.add_child(swords_ring)
	swords_ring.position = Vector3(position.x, 0.09, position.z)
	swords_ring.scale = Vector3(0.62, 0.62, 0.62)
	main.vfx.add_card("real_rune_ring", position, Vector3.ZERO, 6.6, 0.75, Color(0.72, 0.94, 1.0), 70.0, 0.3, 0.0)
	main.vfx.pack_card("magic_sword_array", position, Vector3.ZERO, 5.6, 0.65, Color(1.0, 0.95, 0.82), 28.0, 1.25, 0.0)
	main.vfx.flip(13, position + Vector3(0, 0.5, 0), 4.4, true, Color(0.75, 0.95, 1.0, 0.9), 32.0)
	main.vfx.ring_pulse(position, 3.2, Color(0.62, 0.92, 1.0, 0.9), 0.42)


func _clear_swords(free_root: bool) -> void:
	for s in sword_nodes:
		if is_instance_valid(s):
			s.queue_free()
	sword_nodes.clear()
	if swords_ring != null and is_instance_valid(swords_ring):
		swords_ring.queue_free()
	swords_ring = null
	if free_root and swords_root != null and is_instance_valid(swords_root):
		swords_root.queue_free()
		swords_root = null


func _tick_swords(dt: float) -> void:
	swords_active -= dt
	swords_rot += dt * (1.75 + 0.14 * float(maxi(0, swords_count - 8)))
	var base := Vector3(position.x, 1.08, position.z)
	var n := sword_nodes.size()
	for i in n:
		var a: float = swords_rot + TAU * float(i) / float(maxi(n, 1))
		var s: Node3D = sword_nodes[i]
		if not is_instance_valid(s):
			continue
		var bob := sin(main.game_time * 3.0 + float(i) * 0.8) * 0.14
		s.position = base + Vector3(cos(a) * swords_radius, bob, sin(a) * swords_radius)
		s.rotation = Vector3(PI * 0.5, -a, 0.0)
	if swords_ring != null and is_instance_valid(swords_ring):
		swords_ring.position = Vector3(position.x, 0.09, position.z)
		var pulse := 1.0 + 0.04 * sin(main.game_time * 5.0)
		swords_ring.scale = Vector3(0.62 * pulse, 0.62 * pulse, 0.62 * pulse)
	swords_tick -= dt
	if swords_tick <= 0.0:
		swords_tick = 0.34
		var hit_any := false
		for e in main.enemies.duplicate():
			if not is_instance_valid(e):
				continue
			var d: float = Vector2(e.position.x - position.x, e.position.z - position.z).length()
			if absf(d - swords_radius) <= 1.35 + e.radius * 0.5:
				hit_any = true
				main.damage_enemy(e, swords_dmg * swords_mult * mult(), {
					"kind": "sword", "pos": e.position, "hit_vfx": "sword",
					"knock": 1.4, "dir": e.position - position,
				})
		if hit_any:
			main.sfx("sfx_sword_hit", 0.32, randf_range(1.3, 1.6))
		swords_glow_t -= 0.34
		if swords_glow_t <= 0.0:
			swords_glow_t = 1.0
			main.vfx.flip(14, base + Vector3(0, 0.25, 0), 2.4, true, Color(0.7, 0.96, 1.0, 0.55), 30.0)
	if swords_active <= 0.0:
		_clear_swords(false)


func _cast_dash(mv: Vector3) -> void:
	dash_t = dash_cd
	var dd := mv if mv.length() > 0.15 else face_dir
	dash_dir = dd.normalized()
	face_dir = dash_dir
	dash_speed = 3.6 / 0.30
	dash_active = 0.30
	dash_trail_t = 0.0
	dash_hit.clear()
	invuln_t = maxf(invuln_t, 0.36)
	if _sword_in_hand:
		play_action("U_Sword_Dash", 0.32, 1.7)
	else:
		play_action("U_Roll", 0.32, 1.9)
	main.sfx("sfx_dash", 0.6, 1.05)
	main.vfx.flip(14, position + Vector3(0, 0.9, 0), 2.2, true, Color(0.75, 0.96, 1.0, 0.9), 40.0)
	main.vfx.slash_arc(position, dash_dir, 2.2, 190.0, Color(0.62, 0.9, 1.0), 0.0, 0.26)
	_cloth_kick(Vector3(0.0, 1.5, 0.0) - dash_dir * 3.8)


func _dash_hit_enemies() -> void:
	for e in main.enemies.duplicate():
		if not is_instance_valid(e):
			continue
		if dash_hit.has(e.get_instance_id()):
			continue
		if Vector2(e.position.x - position.x, e.position.z - position.z).length() <= 1.9 + e.radius * 0.5:
			dash_hit[e.get_instance_id()] = true
			main.damage_enemy(e, dash_dmg * mult(), {
				"kind": "dash", "pos": e.position, "hit_vfx": "qi", "knock": 5.0, "dir": dash_dir, "big": true,
			})


func _cast_meteor() -> void:
	# 星陨：自动劈向离玩家最近的妖物
	var best: Enemy = null
	var best_d := 12.0
	for e in main.enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var d: float = Vector2(e.position.x - position.x, e.position.z - position.z).length()
		if d < best_d:
			best_d = d
			best = e
	if best == null:
		return
	play_action("U_Throw", 0.15, 2.6)
	main.cast_thunder(best.position, 2.3, 34.0 * thunder_mult * mult(), 0.1, {"meteor": true, "silent": true})


## Shift / V 重击：平时为蓄力拧腰勾拳（U_Melee_Hook），拔剑后为裂空斩（U_Sword_Heavy）
func _cast_heavy_strike() -> void:
	_snap_face_to_aim()
	_soft_aim(5.2, 62.0)
	heavy_t = 0.92 if not _sword_in_hand else 1.15
	var base_dmg: float = atk_dmg * qi_mult * mult()
	lunge_t = 0.14
	lunge_dir = face_dir
	lunge_speed = 4.2
	if _sword_in_hand:
		sword_stance_t = minf(SWORD_STANCE_TIME + 1.0, sword_stance_t + 0.4)
		play_action("U_Sword_Heavy", 0.62, 1.15)
		_cloth_kick(-face_dir * 3.2 + Vector3(0.0, 1.3, 0.0) + face_dir.cross(Vector3.UP) * 1.8)
		_schedule_hit(0.30, _heavy_sword_hit.bind(base_dmg))
	else:
		atk_t = 0.56
		play_action("U_Melee_Hook", 0.50, 1.05)
		_cloth_kick(-face_dir * 2.8 + Vector3(0.0, 1.1, 0.0) + face_dir.cross(Vector3.UP) * 1.6)
		_schedule_hit(0.20, _heavy_fist_hit.bind(base_dmg))
		main.sfx("sfx_punch_whoosh", 0.4, 0.8)


func _heavy_fist_hit(base_dmg: float) -> void:
	_soft_aim(5.0, 60.0)
	var n: int = main.melee_arc(position + face_dir * 1.05, face_dir, 2.9, 72.0, base_dmg * 2.55, {
		"kind": "fist", "hit_vfx": "fist", "knock": 12.5, "big": true, "fist": true, "finisher": true,
	})
	if n > 0:
		_push_lunge(0.38, 0.09)
	else:
		main.sfx("sfx_heavy_thud", 0.30, 1.05)
	if main.gh != null:
		main.gh.slash(position + Vector3(0, 1.05, 0) + face_dir * 0.35, face_dir, 2.3, 92.0, -18.0, Color(1.0, 0.78, 0.38), 0.28, false, false)
		main.gh.fire_ring(position + face_dir * 1.1, 2.8, Color(0.85, 0.38, 0.06), Color(1.0, 0.8, 0.36), 0.42, 2)
		main.gh.emit_particles(position + face_dir * 1.1 + Vector3(0, 0.9, 0), "flare_01.png", Color(1.0, 0.88, 0.55), 8, 6.5, 0.3, 0.5, face_dir, 50.0, -4.0)
	main.vfx.impact(position + face_dir * 1.2 + Vector3(0, 1.0, 0), face_dir, Color(1.0, 0.86, 0.5), true)
	main.punch(0.3)
	if n > 0:
		_add_sword_charge(2)


func _heavy_sword_hit(base_dmg: float) -> void:
	main.sfx("sfx_sword_swing", 0.95, 0.86)
	if main.gh != null:
		main.gh.slash(position + Vector3(0, 1.1, 0) + face_dir * 0.3, face_dir, 4.0, 150.0, -32.0, Color(0.62, 0.94, 1.0), 0.36, false, true)
	main.vfx.slash_card("slash_thrust", position, face_dir, 5.6, false, 0.3, Color(0.9, 0.98, 1.0), 0.0, 1.1, 0.0)
	main.vfx.thrust_streak(position, face_dir, 6.0, Color(0.7, 0.95, 1.0), 0.26)
	var n_hs: int = main.melee_arc(position + face_dir * 0.6, face_dir, 3.5, 80.0, base_dmg * 2.6, {
		"kind": "slash", "hit_vfx": "slash", "knock": 9.0, "big": true, "tilt": -28.0, "arc_span": 150.0, "finisher": true,
	})
	if n_hs > 0:
		_push_lunge(0.34, 0.09)
	_cloth_kick(-face_dir * 2.0 + Vector3(0, 0.8, 0))


## C 键格挡：提臂架剑/架掌（U_Sword_Block），短时无敌 + 护体气环震开近身妖物
func _cast_parry() -> void:
	parry_t = 1.35
	_snap_face_to_aim()
	play_action("U_Sword_Block", 0.46, 1.55)
	invuln_t = maxf(invuln_t, 0.52)
	_cloth_kick(face_dir * 2.4 + Vector3(0, 1.2, 0))
	main.sfx("sfx_steel_clash", 0.78, 1.02)
	main.sfx("sfx_shield_block", 0.6, 1.0)
	if main.gh != null:
		main.gh.cast_ring(position + Vector3(0, 1.1, 0), Color(0.5, 0.9, 1.0), 3.0, 0.45)
		main.gh.fire_ring(position, 3.2, Color(0.2, 0.6, 1.0), Color(0.7, 0.95, 1.0), 0.45)
	main.vfx.ring_pulse(position, 2.8, Color(0.55, 0.92, 1.0, 0.95), 0.35)
	main.area_damage(position, 3.0, atk_dmg * qi_mult * mult() * 0.6, {
		"kind": "parry", "hit_vfx": "qi", "knock": 6.5, "dir": face_dir, "color": Color(0.65, 0.92, 1.0),
	})
	vfx_float_guard()


func vfx_float_guard() -> void:
	if main.vfx != null:
		main.vfx.float_text(position + Vector3(0, 2.0, 0), "架招 · 护身气劲", Color("a8e8ff"), 0.9)


# ===========================================================================
# DAMAGE / HEALING / XP
# ===========================================================================
func take_damage(amount: float, _from_pos: Vector3 = Vector3.ZERO) -> void:
	if dead:
		return
	var total := amount * dmg_taken_mult
	if shield > 0.0:
		var s := minf(shield, total)
		shield -= s
		total -= s
		if shield <= 0.001:
			shield = 0.0
			shield_t = shield_cd
	if total > 0.0:
		hp -= total
	main.vfx.float_text(position + Vector3(0, 1.2, 0), "-%d" % int(round(total)), Color("ff7a6a"), 0.95, true)
	_cloth_kick(-face_dir * 1.3 + Vector3(0.0, 0.4, 0.0))
	main.vfx.spark(position + Vector3(0, 1.1, 0), Color(1.0, 0.45, 0.35, 0.95), 10, 5.5, 0.35, 0.24, main.vfx.spr("star"))
	main.vfx.ember_burst(position + Vector3(0, 0.6, 0), Color(1.0, 0.35, 0.3), 6, 3.0)
	if thorns > 0.0:
		main.area_damage(position, 3.2, thorns * mult(), {"kind": "thorns", "hit_vfx": "ink", "color": Color(0.95, 0.8, 0.5)})
	if hurt_t <= 0.0:
		play_action("Hit", 0.26, 1.0)
	hurt_t = 0.45
	invuln_t = maxf(invuln_t, 0.35)
	if hp <= 0.0:
		hp = 0.0
		_die()


func _die() -> void:
	if dead:
		return
	dead = true
	input_enabled = false
	action_lock = 2.0
	swords_active = 0.0
	sword_draw_pending = 0.0
	sword_stance_t = 0.0
	_hit_t = 0.0
	_hit_cb = Callable()
	if trail != null:
		trail.clear_now()
	buffer_atk = 0.0
	_clear_swords(false)
	if anim != null:
		_anim_speed = 1.0
		anim.speed_scale = 1.0
		anim.play("Death", 0.1, 1.0)
	cur_anim = "Death"
	_reset_weight()
	died.emit()


func heal(amount: float) -> void:
	if dead:
		return
	hp = minf(hp_max, hp + amount)
	main.vfx.float_text(position + Vector3(0, 1.2, 0), "+%d" % int(round(amount)), Color("8ff0b5"), 0.9)


func gain_xp(amount: float) -> void:
	if dead:
		return
	xp += amount * xp_gain
	while xp >= xp_next:
		xp -= xp_next
		level += 1
		xp_next = xp_next_for(level)
		main.on_level_up()


# ===========================================================================
# UPGRADES (神通)
# ===========================================================================
func apply_upgrade(id: String) -> void:
	match id:
		"sword_heart":
			qi_mult += 0.20
		"wind_step":
			move_speed *= 1.10
		"body_temper":
			hp_max += 25.0
			hp = minf(hp_max, hp + 25.0)
		"spring":
			regen += 1.2
		"qi_flow":
			atk_extra += 1
		"thunder_mastery":
			thunder_cd *= 0.80
			thunder_radius += 0.45
		"thunder_chain":
			thunder_chains += 1
		"sword_expand":
			swords_count += 2
		"sword_devour":
			swords_mult += 0.35
		"wind_breath":
			dash_cd *= 0.75
		"golden_bell":
			shield_max += 30.0
			shield = shield_max
			shield_t = shield_cd
		"killing_intent":
			kill_max += 10
		"thunder_punish":
			thunder_punish += 2
		"void_sword":
			atk_pierce += 2
			atk_size += 0.25
		"gather_qi":
			xp_gain += 0.20
		"starfall":
			if meteor_every <= 0.0:
				meteor_every = 6.0
				meteor_t = 0.8
			else:
				meteor_every = maxf(2.6, meteor_every * 0.75)
		"thorns":
			thorns += 16.0
		"wind_strike":
			dash_dmg += 26.0


# ===========================================================================
# ANIMATION
# ===========================================================================
func play_loop(name: String, blend: float = 0.2) -> void:
	if anim == null or not anim.has_animation(name):
		return
	_anim_speed = 1.0
	if not _frozen:
		anim.speed_scale = 1.0
	anim.play(name, blend, 1.0)
	cur_anim = name


func play_action(name: String, lock: float, speed: float = 1.0, force: bool = false) -> void:
	if dead or anim == null:
		return
	if action_lock > 0.0 and not force:
		return
	if not anim.has_animation(name):
		return
	_anim_speed = speed
	if not _frozen:
		anim.speed_scale = speed
	anim.play(name, 0.06, 1.0)
	action_lock = lock
	cur_anim = name


func _update_anim() -> void:
	if anim == null or dead:
		return
	if action_lock > 0.0:
		return
	if cur_anim in ONESHOTS and anim.is_playing():
		return
	# 移动：加减速模型 → 慢走播动捕 Walk、快走/奔袭播动捕 Run，播放速率 = 实际地面速度 / 动捕实测步速（脚不打滑）
	var spd := _vel.length()
	var want := "Idle"
	var sp := 1.0
	if is_moving and spd > 0.55:
		if spd <= WALK_MAX_SPEED:
			want = "Walk"
			sp = clampf(spd / NAT_WALK, 0.5, 1.65)
		else:
			want = "Run"
			sp = clampf(spd / NAT_RUN, 0.6, 2.4)
	if want == "Idle":
		if swords_active > 0.0 and anim.has_animation("U_Spell_Idle"):
			want = "U_Spell_Idle"
		elif hub_mode and skin == "yanzhao" and anim.has_animation("U_Lantern_Idle"):
			want = "U_Lantern_Idle"
		elif _sword_in_hand and sword_stance_t > 0.0 and anim.has_animation("U_IdleArms"):
			want = "U_IdleArms"
	if cur_anim != want or not anim.is_playing():
		play_loop(want, 0.14)
	if want != "Idle":
		_anim_speed = sp
		if not _frozen:
			anim.speed_scale = sp


