extends SceneTree
## 字体缺字自检：扫描脚本里用到的所有非 ASCII 字符，报告 FONT_BRUSH / FONT_BODY 缺哪些字形。
##   godot --headless --path E:\GODOT\InkImmortal --script res://tests/font_check.gd

func _initialize() -> void:
	var fonts := {
		"brush(MaShanZheng)": "res://assets/fonts/MaShanZheng-Regular.ttf",
		"body(ZCOOLXiaoWei)": "res://assets/fonts/ZCOOLXiaoWei-Regular.ttf",
	}
	var files := [
		"res://scripts/main.gd", "res://scripts/mojing.gd", "res://scripts/ui.gd",
		"res://scripts/hero.gd", "res://scripts/enemy.gd", "res://scripts/ink_pet.gd",
		"res://scripts/arena.gd",
	]
	var seen := {}
	for f in files:
		var txt := FileAccess.get_file_as_string(f)
		for ch in txt:
			var c := ch.unicode_at(0)
			if c > 127:
				seen[c] = true
	for key in fonts:
		var fnt: Font = load(fonts[key])
		var missing: Array = []
		for c in seen.keys():
			if not fnt.has_char(c):
				missing.append("%s(U+%04X)" % [char(c), c])
		print("[FONT] ", key, " missing=", missing.size(), " : ", " ".join(missing))
	quit()