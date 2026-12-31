import os

SCRIPTS = r"E:\GODOT\InkImmortal\scripts"


def apply(path, edits):
    t = open(path, encoding="utf-8").read()
    for i, (old, new) in enumerate(edits):
        c = t.count(old)
        assert c == 1, f"{os.path.basename(path)} #{i} count={c}"
        t = t.replace(old, new, 1)
    open(path, "w", encoding="utf-8").write(t)
    print("OK", path)


apply(os.path.join(SCRIPTS, "hero.gd"), [
    (
        '''	if best != null:
		var td: Vector3 = best.position - position
		td.y = 0.0
		if td.length_squared() > 0.001:
			face_dir = td.normalized()''',
        '''	_magnet_target = best
	if best != null:
		var td: Vector3 = best.position - position
		td.y = 0.0
		if td.length_squared() > 0.001:
			face_dir = td.normalized()''',
    ),
    (
        '''func _soft_aim(mrange: float, cone_deg: float) -> void:
	if main == null:''',
        '''var _magnet_target: Node3D = null


func _soft_aim(mrange: float, cone_deg: float) -> void:
	if main == null:''',
    ),
    (
        '''	if _hit_t > 0.0:
		_turn_face_toward(_aim_dir(), 11.0 * dt)
		return''',
        '''	if _hit_t > 0.0:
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
		return''',
    ),
])

apply(os.path.join(SCRIPTS, "enemy.gd"), [
    (
        '''func tick(dt: float) -> void:
	if dead:
		return
	if dt <= 0.00001:''',
        '''func tick(dt: float) -> void:
	if dead:
		return
	if flash_mat != null:
		# 顿帧冻结前先刷新白闪，保证接触帧与顿帧全程都保持实心白剪影
		flash_mat.albedo_color = Color(1.0, 0.97, 0.92, clampf(hit_flash / 0.18, 0.0, 1.0) * 0.88)
	if dt <= 0.00001:''',
    ),
    (
        '''	hp -= amount
	hit_flash = 0.18''',
        '''	hp -= amount
	hit_flash = 0.18
	if flash_mat != null:
		flash_mat.albedo_color = Color(1.0, 0.97, 0.92, 0.88)''',
    ),
])

p8 = r"E:\GODOT\InkImmortal\tests\p8_impact_probe.gd"
t = open(p8, encoding="utf-8").read()
t = t.replace('''	for i in range(w1.size() if false else 3):
		pass
''', "")
t = t.replace('''	main.aim_override = Vector3(4.0, 0.0, 0.0)  # 鼠标瞄准正右 +X（目标在右上方约 22° 偏离处）
''', '''	main.aim_override = Vector3(4.0, 0.0, 0.0)  # 鼠标瞄准正右 +X（目标在右上方约 22° 偏离处）
	await _wait(0.06)
	main.hero.atk_t = 0.0
	main.hero.action_lock = 0.0
''')
t = t.replace('''	main.flash_mat_force()
''', '''	target.tick(0.016)
''')
open(p8, "w", encoding="utf-8").write(t)
print("OK probe fixed")
