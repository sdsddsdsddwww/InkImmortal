extends SceneTree
func _init() -> void:
	var ps: PackedScene = load("res://assets/models/hero_ml.glb")
	if ps == null:
		print("LOAD_FAIL")
		quit(1); return
	var root := ps.instantiate()
	var ap: AnimationPlayer = root.find_child("AnimationPlayer", true, false)
	print("AP=", ap != null)
	if ap != null:
		for nm in ap.get_animation_list():
			var a := ap.get_animation(nm)
			print("ANIM %-18s len=%.2fs tracks=%d loop=%d" % [nm, a.length, a.get_track_count(), a.loop_mode])
	quit(0)
