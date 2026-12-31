extends SceneTree
## 快速脚本/着色器加载自检（不跑游戏逻辑）：headless --script res://tests/compile_check.gd
func _init() -> void:
	var files := [
		"res://scripts/arena.gd", "res://scripts/hero.gd", "res://scripts/vfx.gd",
		"res://scripts/cloth_sim.gd", "res://scripts/main.gd", "res://scripts/fx_util.gd",
	]
	var bad := 0
	for f in files:
		var s = load(f)
		if s == null:
			bad += 1
			print("LOAD FAIL ", f)
		else:
			print("LOAD OK ", f)
	for sh in ["res://shaders/surface_blend.gdshader", "res://shaders/cloth_ribbon.gdshader", "res://shaders/banner_wind.gdshader"]:
		var s2 = load(sh)
		if s2 == null:
			bad += 1
			print("SHADER FAIL ", sh)
		else:
			print("SHADER OK ", sh)
	for t in ["res://assets/textures/light/floor_disp.png", "res://assets/textures/light/moss_dirt.png"]:
		var tx = load(t)
		print("TEX ", t, " -> ", tx != null)
		if tx == null:
			bad += 1
	print("COMPILE_CHECK bad=", bad)
	quit(1 if bad > 0 else 0)
