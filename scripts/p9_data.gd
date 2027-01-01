extends RefCounted
class_name P9Data
## P9 赛博武侠 · 暗黑地牢 + 四职业 BD 数据表（纯静态数据，不写 UI 禁字「回」）

const CLASS_ORDER := ["sword", "mage", "ferry", "warrior"]
const EQUIP_SLOTS := ["weapon", "armor", "ring", "amulet"]
const EQUIP_SLOT_NAMES := {"weapon": "兵刃", "armor": "战甲", "ring": "戒指", "amulet": "项链"}

# 暗黑风格五档稀有度：凡白 / 灵蓝 / 玄金 / 仙橙 / 神红
const ITEM_RARITY := [
	{"name": "凡品", "color": "d8d8d8", "affixes": 1, "mult": 1.0},
	{"name": "灵品", "color": "5b8cff", "affixes": 2, "mult": 1.22},
	{"name": "玄品", "color": "ffd24a", "affixes": 3, "mult": 1.5},
	{"name": "仙品", "color": "ff7a1a", "affixes": 4, "mult": 1.85},
	{"name": "神品", "color": "ff3b4e", "affixes": 5, "mult": 2.3},
]

const CLASSES := {
	"sword": {
		"name": "剑仙 · 青冥剑修", "short": "剑仙", "glyph": "剑",
		"color": "38e8ff", "model": "cyber_sword.glb",
		"desc": "赛博斗笠 · 高频青冥光刃 · 肩胛浮游剑群。剑气纵横、攻速飘逸，剑仙中的灵动刺杀流派。",
		"weapon": "高频光刃", "basic_range": 3.05, "basic_name": "青冥剑三连",
		"base": {"hp": 135.0, "mp": 105.0, "speed": 4.55, "atk": 27.0, "crit": 0.15, "crit_dmg": 1.75, "dr": 0.0, "mr": 5.5, "ls": 0.0},
		"skills": [
			{"key": "Q", "name": "青冥剑气", "glyph": "气", "cd": 2.3, "mp": 14.0, "color": "38e8ff", "anim": "Attack3", "lock": 0.72, "desc": "扇形斩出多道高频青冥剑气，穿透妖群"},
			{"key": "E", "name": "万剑磁暴", "glyph": "剑", "cd": 8.5, "mp": 26.0, "color": "6cf2ff", "anim": "Cast", "lock": 1.05, "desc": "召唤浮游磁暴飞剑环绕护主，随后激射追杀群妖"},
			{"key": "R", "name": "雷弧拔刀斩", "glyph": "拔", "cd": 6.8, "mp": 28.0, "color": "9ff6ff", "anim": "DrawSword", "lock": 1.05, "desc": "按住刀柄蓄势，瞬步拔刀，沿途斩出雷霆十字光弧"},
			{"key": "Shift", "name": "九天剑域", "glyph": "域", "cd": 18.0, "mp": 48.0, "color": "5ce8ff", "anim": "Heavy", "lock": 1.25, "desc": "在目标区域展开巨型剑阵领域，天剑持续坠落轰击"},
		],
	},
	"mage": {
		"name": "法师 · 秘法执政官", "short": "法师", "glyph": "法",
		"color": "c07aff", "model": "cyber_mage.glb",
		"desc": "尖顶秘法兜帽 · 紫晶符文法杖 · 脑域悬浮法环。远程弹幕、引力黑洞与末日星陨的元素主宰。",
		"weapon": "紫晶法杖", "basic_range": 17.5, "basic_name": "秘法飞弹",
		"base": {"hp": 108.0, "mp": 155.0, "speed": 4.25, "atk": 31.0, "crit": 0.12, "crit_dmg": 1.7, "dr": 0.0, "mr": 8.5, "ls": 0.0},
		"skills": [
			{"key": "Q", "name": "奥术雷枪", "glyph": "雷", "cd": 2.1, "mp": 16.0, "color": "b98cff", "anim": "Attack2", "lock": 0.78, "desc": "发射贯穿整排敌人的高能奥术雷霆长枪"},
			{"key": "E", "name": "虚空引力阱", "glyph": "涡", "cd": 8.5, "mp": 30.0, "color": "9b5cff", "anim": "Cast", "lock": 1.05, "desc": "在指定区域撕开引力黑洞，拉扯并持续碾碎敌群"},
			{"key": "R", "name": "霜火爆裂", "glyph": "霜", "cd": 7.5, "mp": 28.0, "color": "7ad8ff", "anim": "Attack3", "lock": 0.95, "desc": "先爆极寒新星冻结减速四周，0.35 秒后引爆炽炎冲击"},
			{"key": "Shift", "name": "末日星陨", "glyph": "星", "cd": 16.0, "mp": 55.0, "color": "ff8a3d", "anim": "Cast", "lock": 1.25, "desc": "召唤 8 颗奥术陨石轰炸指定区域，红光预警接连爆炸"},
		],
	},
	"ferry": {
		"name": "灵魂摆渡人 · 幽都引灯使", "short": "灵魂摆渡人", "glyph": "渡",
		"color": "35f5a8", "model": "cyber_ferry.glb",
		"desc": "冥青风衣 · 宽檐冥帽垂符箓 · 肩挑引魂灯笼与幽绿巨镰。勾魂摄魄、吞噬灵魂恢复气血的暗夜行者。",
		"weapon": "引魂巨镰", "basic_range": 3.5, "basic_name": "幽冥勾魂斩",
		"base": {"hp": 145.0, "mp": 125.0, "speed": 4.3, "atk": 25.0, "crit": 0.12, "crit_dmg": 1.65, "dr": 0.05, "mr": 6.5, "ls": 0.05},
		"skills": [
			{"key": "Q", "name": "引魂勾镰", "glyph": "钩", "cd": 2.5, "mp": 12.0, "color": "35f5a8", "anim": "Attack1", "lock": 0.82, "desc": "甩出翡翠魂镰链芒，大范围拉拽近身并汲取气血"},
			{"key": "E", "name": "幽灯摄魂", "glyph": "灯", "cd": 7.5, "mp": 24.0, "color": "52ffbe", "anim": "U_Throw", "lock": 0.95, "desc": "引魂灯震荡幽魂冲击波，收割周围魂火为充盈灵力"},
			{"key": "R", "name": "百鬼夜行", "glyph": "鬼", "cd": 8.0, "mp": 32.0, "color": "2be89a", "anim": "Cast", "lock": 1.0, "desc": "释放一群追魂厉鬼自动追踪撕咬敌人"},
			{"key": "Shift", "name": "冥河摆渡", "glyph": "冥", "cd": 19.0, "mp": 48.0, "color": "2aff9e", "anim": "Heavy", "lock": 1.25, "desc": "召唤随行的冥河魂域，持续吞噬敌军并收割残血妖魂"},
		],
	},
	"warrior": {
		"name": "武士 · 赤刃修罗将", "short": "武士", "glyph": "武",
		"color": "ff5238", "model": "cyber_warrior.glb",
		"desc": "热能鬼面武士甲 · 金月牙兜鍪 · 背载推进器与红橙野太刀。大开大合重刃劈砍、崩山裂地的正面霸主。",
		"weapon": "热能野太刀", "basic_range": 3.3, "basic_name": "热能重刃斩",
		"base": {"hp": 185.0, "mp": 90.0, "speed": 4.15, "atk": 35.0, "crit": 0.13, "crit_dmg": 1.85, "dr": 0.12, "mr": 5.0, "ls": 0.0},
		"skills": [
			{"key": "Q", "name": "炎刃十字斩", "glyph": "炎", "cd": 2.7, "mp": 12.0, "color": "ff6a3a", "anim": "Attack2", "lock": 0.86, "desc": "向前方斩出十字交错的热能火焰刀波，贯穿灼烧"},
			{"key": "E", "name": "崩山裂地", "glyph": "崩", "cd": 7.2, "mp": 24.0, "color": "ff8b38", "anim": "Heavy", "lock": 1.35, "desc": "踏步凌空重劈大地，岩浆地裂环三次向外爆发"},
			{"key": "R", "name": "修罗旋风", "glyph": "旋", "cd": 8.5, "mp": 26.0, "color": "ff4530", "anim": "Attack3", "lock": 1.0, "desc": "化作赤刃旋风持续绞杀周围一切敌人，可缓步移动"},
			{"key": "Shift", "name": "不动明王·修罗降", "glyph": "王", "cd": 20.0, "mp": 45.0, "color": "ff2a44", "anim": "Heavy", "lock": 1.3, "desc": "修罗战吼震碎大地，8 秒内攻防速全面提升并获得护盾"},
		],
	},
}

# 功法符文（在山门天机碑自由装配 3 枚，搭配装备与属性点形成 BD）
const RUNES := {
	"crit_edge": {"name": "锋芒毕露", "glyph": "锋", "color": "ffd24a", "desc": "暴击率 +12%，暴击伤害 +45%（暴击爆发核心）"},
	"arcane_flow": {"name": "灵能奔涌", "glyph": "灵", "color": "6fa8ff", "desc": "法力上限 +45，每秒灵能再生 +4.0，冷却缩减 +18%（技能连发核心）"},
	"blood_pact": {"name": "血煞噬魂", "glyph": "血", "color": "ff5266", "desc": "攻击吸血 +4.5%，击杀恢复 7 点气血，气血上限 +30（永动续航核心）"},
	"storm_echo": {"name": "剑气分化", "glyph": "分", "color": "5ff2d8", "desc": "投射类技能额外发射 +1 道剑气 / 法术，投射伤害 +12%（多重弹幕核心）"},
	"iron_body": {"name": "玄铁不坏", "glyph": "玄", "color": "b8c4d8", "desc": "护甲减伤 +18%，受击伤害再降 10%，入场护盾 +40（钢铁坦克核心）"},
	"swift_thunder": {"name": "雷灵极速", "glyph": "迅", "color": "b5ff52", "desc": "移速 +14%，普攻间隔 -16%，闪避冷却 -30%（灵动刺杀核心）"},
}
const RUNE_ORDER := ["crit_edge", "arcane_flow", "blood_pact", "storm_echo", "iron_body", "swift_thunder"]

const BIOME_ORDER := ["yizhuang", "forgepit", "soulferry", "sanctum"]
const BIOMES := {
	"yizhuang": {
		"name": "霓虹赛博义庄", "sub": "第 1 区 · 义庄深处的霓虹棺阵与义体工坊",
		"floor_tex": "stone_floor", "wall_tex": "dark_wall", "floor_tint": Color(0.62, 0.68, 0.86), "wall_tint": Color(0.42, 0.48, 0.68),
		"neon": Color("22e8ff"), "neon2": Color("ff3ca8"), "fog": Color(0.035, 0.05, 0.10), "amb": Color(0.28, 0.36, 0.58),
		"sun": Color(0.62, 0.80, 1.0), "boss": "warden",
	},
	"forgepit": {
		"name": "机械剑冢工坊", "sub": "第 2 区 · 铆接钢板与熔炉火脉交织的铸剑重工业地牢",
		"floor_tex": "metal_plates", "wall_tex": "metal_rust", "floor_tint": Color(0.78, 0.74, 0.70), "wall_tint": Color(0.68, 0.58, 0.52),
		"neon": Color("ff8b24"), "neon2": Color("38e8ff"), "fog": Color(0.065, 0.038, 0.03), "amb": Color(0.48, 0.34, 0.28),
		"sun": Color(1.0, 0.78, 0.55), "boss": "reaver",
	},
	"soulferry": {
		"name": "冥河灵魂渡场", "sub": "第 3 区 · 幽绿魂火与忘川古桥辉映的西幻冥渡",
		"floor_tex": "rock_wall", "wall_tex": "dark_wall", "floor_tint": Color(0.58, 0.78, 0.68), "wall_tint": Color(0.40, 0.56, 0.52),
		"neon": Color("2dff9b"), "neon2": Color("7a68ff"), "fog": Color(0.02, 0.065, 0.055), "amb": Color(0.26, 0.50, 0.42),
		"sun": Color(0.55, 1.0, 0.78), "boss": "boss",
	},
	"sanctum": {
		"name": "血蚀西方圣殿", "sub": "第 4 区 · 哥特玫瑰窗、圣裁石柱与赤红血月交织的堕落圣殿",
		"floor_tex": "marble", "wall_tex": "dark_wall", "floor_tint": Color(0.78, 0.62, 0.70), "wall_tint": Color(0.56, 0.42, 0.52),
		"neon": Color("ff2d4e"), "neon2": Color("ffcc55"), "fog": Color(0.075, 0.02, 0.045), "amb": Color(0.52, 0.28, 0.36),
		"sun": Color(1.0, 0.60, 0.68), "boss": "knight",
	},
}

const BOSSES := {
	"boss": {"name": "血蚀剑魔 · 墨渊", "title": "血洗青云山门的幕后元凶", "model": "p10/boss_jianmo.glb", "accent": "ff2233", "scale": 1.36, "hp": 860.0, "speed": 2.35, "radius": 1.45, "dmg": 21.0},
	"knight": {"name": "紫霄灭道魔尊", "title": "执掌紫霄神雷与灭道晶杖的宗门宿敌", "model": "p10/boss_tianfa.glb", "accent": "b45cff", "scale": 1.42, "hp": 960.0, "speed": 2.25, "radius": 1.5, "dmg": 24.0},
	"reaver": {"name": "赤霄刀魔 · 烈焚", "title": "修炼赤霄焚天刀的狂热刀魔", "model": "p10/boss_reaver.glb", "accent": "ff5a2a", "scale": 1.36, "hp": 820.0, "speed": 2.65, "radius": 1.38, "dmg": 22.0},
	"warden": {"name": "幽冥渡主 · 夜荼", "title": "执掌冥河魂火与勾魂巨镰的引魂尊主", "model": "p10/boss_duzhu.glb", "accent": "2dff9b", "scale": 1.40, "hp": 900.0, "speed": 2.3, "radius": 1.45, "dmg": 22.0},
}

const ITEM_PREFIX := {
	"weapon": ["青冥", "赤霄", "断魂", "幽荧", "天枢", "紫电"],
	"armor": ["玄铁", "冥夜", "赤鳞", "太虚", "暗星", "金阙"],
	"ring": ["摄魂", "雷纹", "血玉", "星轨", "磁暴"],
	"amulet": ["引灯", "九幽", "龙髓", "晶核", "不灭"],
}
const ITEM_SUFFIX := {
	"weapon": ["光刃", "太刀", "灵剑", "魔杖", "魂刃", "电浆剑"],
	"armor": ["战袍", "重铠", "义体外骨骼", "风衣", "法袍"],
	"ring": ["指环", "扳指", "魔戒", "晶戒"],
	"amulet": ["护符", "吊坠", "圣徽", "芯片"],
}

# 词缀池：key -> 名称格式与基础值区间（随楼层 ilvl 与稀有度提升）
const AFFIX_POOL := [
	{"key": "atk_flat", "fmt": "攻击力 +%d", "lo": 8.0, "hi": 16.0},
	{"key": "hp_flat", "fmt": "气血上限 +%d", "lo": 24.0, "hi": 48.0},
	{"key": "mp_flat", "fmt": "法力上限 +%d", "lo": 18.0, "hi": 36.0},
	{"key": "crit_pct", "fmt": "暴击率 +%.1f%%", "lo": 0.035, "hi": 0.07},
	{"key": "cdmg_pct", "fmt": "暴击伤害 +%.1f%%", "lo": 0.12, "hi": 0.26},
	{"key": "cdr_pct", "fmt": "冷却缩减 +%.1f%%", "lo": 0.05, "hi": 0.11},
	{"key": "ls_pct", "fmt": "攻击吸血 +%.2f%%", "lo": 0.02, "hi": 0.045},
	{"key": "dr_pct", "fmt": "护甲减伤 +%.1f%%", "lo": 0.04, "hi": 0.09},
	{"key": "mr_flat", "fmt": "每秒灵能再生 +%.1f", "lo": 1.5, "hi": 3.5},
	{"key": "spd_pct", "fmt": "移动速度 +%.1f%%", "lo": 0.05, "hi": 0.11},
	{"key": "dmg_pct", "fmt": "最终伤害 +%.1f%%", "lo": 0.06, "hi": 0.13},
]


static func class_id_of_skin(skin_name: String) -> String:
	if CLASSES.has(skin_name):
		return skin_name
	return "legacy"


static func make_item(rng: RandomNumberGenerator, ilvl: int, min_rarity: int = 0, slot_hint: String = "") -> Dictionary:
	var r := min_rarity
	var roll := rng.randf()
	if roll < 0.06 + float(ilvl) * 0.004:
		r = maxi(r, 3)
	elif roll < 0.20 + float(ilvl) * 0.008:
		r = maxi(r, 2)
	elif roll < 0.48:
		r = maxi(r, 1)
	if r >= 3 and rng.randf() < 0.16:
		r = mini(4, r + 1)
	var slot: String = slot_hint if slot_hint in EQUIP_SLOTS else str(EQUIP_SLOTS[rng.randi_range(0, EQUIP_SLOTS.size() - 1)])
	var rd: Dictionary = ITEM_RARITY[r]
	var n_aff: int = int(rd["affixes"])
	var mult: float = float(rd["mult"]) * (1.0 + 0.085 * float(ilvl - 1))
	var pool: Array = AFFIX_POOL.duplicate(true)
	# 兵刃/戒指更偏向攻击词缀，战甲/项链更偏向生存资源词缀
	if slot == "weapon" or slot == "ring":
		pool.push_front(pool.pop_at(0))  # atk_flat 优先
	var chosen: Array = []
	for _i in n_aff:
		if pool.is_empty():
			break
		var idx := rng.randi_range(0, pool.size() - 1)
		chosen.append(pool[idx])
		pool.remove_at(idx)
	var base_val := float(ilvl) * 2.5 * mult
	var atk_base := (10.0 + float(ilvl) * 2.4) * mult if slot == "weapon" else (5.0 + float(ilvl) * 1.0) * mult * 0.5
	var hp_base := (16.0 + float(ilvl) * 5.0) * mult if slot == "armor" else (8.0 + float(ilvl) * 2.5) * mult * 0.5
	var affixes: Array = []
	for a in chosen:
		var k: String = str(a["key"])
		var v: float = rng.randf_range(float(a["lo"]), float(a["hi"])) * sqrt(mult)
		affixes.append({"key": k, "val": snappedf(v, 0.001)})
	# 主属性基础项
	if slot == "weapon":
		affixes.push_front({"key": "atk_flat", "val": snappedf(atk_base, 0.1)})
	if slot == "armor":
		affixes.push_front({"key": "hp_flat", "val": snappedf(hp_base * 1.5, 0.1)})
	var pre: Array = ITEM_PREFIX[slot]
	var suf: Array = ITEM_SUFFIX[slot]
	var nm := "%s·%s" % [str(pre[rng.randi_range(0, pre.size() - 1)]), str(suf[rng.randi_range(0, suf.size() - 1)])]
	return {
		"uid": "%d_%d" % [int(rng.randi_range(10000, 999999)), Time.get_ticks_msec()],
		"slot": slot, "name": nm, "rarity": r, "ilvl": ilvl, "enh": 0,
		"base_hp": snappedf(hp_base, 0.1), "base_atk": snappedf(atk_base, 0.1),
		"affixes": affixes, "base_val": snappedf(base_val, 0.1),
	}


static func affix_text(af: Dictionary) -> String:
	var k := str(af["key"])
	var v := float(af["val"])
	match k:
		"atk_flat":
			return "攻击力 +%d" % int(round(v))
		"hp_flat":
			return "气血上限 +%d" % int(round(v))
		"mp_flat":
			return "法力上限 +%d" % int(round(v))
		"crit_pct":
			return "暴击率 +%.1f%%" % (v * 100.0)
		"cdmg_pct":
			return "暴击伤害 +%.1f%%" % (v * 100.0)
		"cdr_pct":
			return "冷却缩减 +%.1f%%" % (v * 100.0)
		"ls_pct":
			return "攻击吸血 +%.2f%%" % (v * 100.0)
		"dr_pct":
			return "护甲减伤 +%.1f%%" % (v * 100.0)
		"mr_flat":
			return "每秒灵能再生 +%.1f" % v
		"spd_pct":
			return "移动速度 +%.1f%%" % (v * 100.0)
		"dmg_pct":
			return "最终伤害 +%.1f%%" % (v * 100.0)
	return str(k)


static func enhance_mult(enh: int) -> float:
	return 1.0 + 0.12 * float(enh)


static func item_affixes_scaled(item: Dictionary) -> Array:
	var m := enhance_mult(int(item.get("enh", 0)))
	var out: Array = []
	for af in item.get("affixes", []):
		out.append({"key": str(af["key"]), "val": float(af["val"]) * m})
	return out


static func item_power(item: Dictionary) -> float:
	var p := float(item.get("ilvl", 1)) * 12.0 * enhance_mult(int(item.get("enh", 0))) * (1.0 + 0.28 * int(item.get("rarity", 0)))
	return snappedf(p, 0.1)


static func item_lines(item: Dictionary) -> Array:
	if item.is_empty():
		return []
	var lines: Array = []
	lines.append("【%s · %s】%s · 物等 %d%s" % [str(ITEM_RARITY[int(item["rarity"])]["name"]), str(EQUIP_SLOT_NAMES.get(str(item["slot"]), "装备")), str(item["name"]), int(item.get("ilvl", 1)), (" · 强化 +%d" % int(item["enh"])) if int(item.get("enh", 0)) > 0 else ""])
	for af in item_affixes_scaled(item):
		lines.append("  · " + affix_text(af))
	return lines


static func enhance_cost(item: Dictionary) -> int:
	return 24 + int(item.get("ilvl", 1)) * 6 + int(item.get("enh", 0)) * 18


static func sell_price(item: Dictionary) -> int:
	return 14 + int(item.get("ilvl", 1)) * 4 + int(item.get("rarity", 0)) * 18 + int(item.get("enh", 0)) * 12


static func default_hub_p9() -> Dictionary:
	var eq := {}
	for s in EQUIP_SLOTS:
		eq[s] = {}
	return {
		"class_id": "sword",
		"attr_str": 0, "attr_int": 0, "attr_con": 0, "attr_agi": 0,
		"attr_points": 5,
		"runes": ["crit_edge", "arcane_flow"],
		"eq": eq, "bag": [],
		"max_floor": 1, "sel_floor": 1,
	}
