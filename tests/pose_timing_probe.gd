extends SceneTree

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load("res://assets/models/hero_ml.glb")
	var root3d: Node3D = packed.instantiate()
	root.add_child(root3d)
	var ap := _find_ap(root3d)
	var skel := _find_skel(root3d)
	if ap == null or skel == null:
		print("PROBE_FAIL ap/skel null")
		quit(1)
		return
	var b_hr := skel.find_bone("hand_R")
	var b_hl := skel.find_bone("hand_L")
	var b_foot := skel.find_bone("foot_R")
	var hips_idx := skel.find_bone("hips")
	print("BONES hand_R=", b_hr, " hand_L=", b_hl, " foot_R=", b_foot)
	for aname in ["Punch1", "Punch2", "Kick3", "Attack1", "Attack2", "Attack3", "DrawSword"]:
		if not ap.has_animation(aname):
			print("MISSING ", aname)
			continue
		var anim: Animation = ap.get_animation(aname)
		var length := anim.length
		ap.play(aname, 0.0, 1.0)
		var steps := int(length * 120.0)
		var prev_hr := Vector3.ZERO
		var prev_hl := Vector3.ZERO
		var prev_f := Vector3.ZERO
		var max_hr_reach := -999.0
		var max_hl_reach := -999.0
		var t_max_reach := 0.0
		var max_hr_speed := -1.0
		var t_max_hr_speed := 0.0
		var max_hl_speed := -1.0
		var t_max_hl_speed := 0.0
		var max_f_speed := -1.0
		var t_max_f_speed := 0.0
		# Note: skeleton local bone poses from ap.seek update immediately
		for s in steps + 1:
			var t := float(s) / 120.0
			ap.seek(t, true)
			var hips_p: Vector3 = skel.get_bone_global_pose(hips_idx).origin
			var hr_p: Vector3 = skel.get_bone_global_pose(b_hr).origin
			var hl_p: Vector3 = skel.get_bone_global_pose(b_hl).origin
			var f_p: Vector3 = skel.get_bone_global_pose(b_foot).origin
			# use max reach in any horizontal direction from hips (pelvis-relative strike extension)
			var dr := Vector2(hr_p.x - hips_p.x, hr_p.z - hips_p.z).length()
			var dl := Vector2(hl_p.x - hips_p.x, hl_p.z - hips_p.z).length()
			if max(dr, dl) > max_hr_reach:
				max_hr_reach = maxf(dr, dl)
				t_max_reach = t
			if s > 0:
				var hs := Vector2(hr_p.x - prev_hr.x, hr_p.z - prev_hr.z).length() * 120.0
				var hls := Vector2(hl_p.x - prev_hl.x, hl_p.z - prev_hl.z).length() * 120.0
				var fs := Vector2(f_p.x - prev_f.x, f_p.z - prev_f.z).length() * 120.0
				var bhs := maxf(hs, hls)
				if bhs > max_hr_speed:
					max_hr_speed = bhs
					t_max_hr_speed = t
				if hs > max_hl_speed:
					max_hl_speed = hs
					t_max_hl_speed = t
				if fs > max_f_speed:
					max_f_speed = fs
					t_max_f_speed = t
			prev_hr = hr_p
			prev_hl = hl_p
			prev_f = f_p
		print("ANIM %-10s len=%.3f | maxHandExt=%.3fm @%.3fs | bestHandSpd=%.1fm/s @%.3fs | maxFootSpd=%.1fm/s @%.3fs" % [
			aname, length, max_hr_reach, t_max_reach, max_hr_speed, t_max_hr_speed, max_f_speed, t_max_f_speed])
	quit(0)


func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_ap(c)
		if r != null:
			return r
	return null


func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _find_skel(c)
		if r != null:
			return r
	return null
