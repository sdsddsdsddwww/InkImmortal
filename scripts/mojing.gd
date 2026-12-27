class_name MoJing
extends RefCounted
## 《墨境》式构筑数据层（参考 Realm of Ink 的墨宝 / 灵宠 / 奇珍 / 丹药 / 五行相生相克）：
##  - 墨宝：2 槽，每件 = 五行 + 被动 + 主动（战斗中按 1 / 2 释放），可升至三重
##  - 墨灵：两件墨宝的五行组合决定形态：初形 1 + 单系 5 + 同系真形 5 + 相生 5 + 相克 5 = 21 种
##  - 奇珍：与墨宝联动的被动奇物（墨铺 / 顿悟获得）
##  - 丹药：丹房 / 墨铺获得的本局一次性强化

const ELEMENTS := {
	"jin": {"name": "金", "color": Color("e8c15a")},
	"mu": {"name": "木", "color": Color("6fc08a")},
	"shui": {"name": "水", "color": Color("62a8ee")},
	"huo": {"name": "火", "color": Color("ee6a48")},
	"tu": {"name": "土", "color": Color("c69a5e")},
}
## 相生：木→火→土→金→水→木
const SHENG := {"mu": "huo", "huo": "tu", "tu": "jin", "jin": "shui", "shui": "mu"}
## 相克：金克木、木克土、土克水、水克火、火克金
const KE := {"jin": "mu", "mu": "tu", "tu": "shui", "shui": "huo", "huo": "jin"}

const RELIC_ORDER := ["zhuque", "baihu", "qingmu", "xuanming", "zhenyue"]
const RELICS := {
	"zhuque": {"name": "朱雀墨", "element": "huo", "glyph": "雀", "cd": 9.0, "active": "雀火燎原", "unlock": 0},
	"baihu": {"name": "白虎墨", "element": "jin", "glyph": "虎", "cd": 8.0, "active": "白虎啸风", "unlock": 0},
	"qingmu": {"name": "青木墨", "element": "mu", "glyph": "木", "cd": 10.0, "active": "青藤缚", "unlock": 80},
	"xuanming": {"name": "玄冥墨", "element": "shui", "glyph": "水", "cd": 9.0, "active": "玄冥潮", "unlock": 100},
	"zhenyue": {"name": "镇岳墨", "element": "tu", "glyph": "岳", "cd": 12.0, "active": "镇岳印", "unlock": 120},
}

const CURIOS := {
	"zhiguang": {"name": "织光梭", "glyph": "梭", "desc": "对同一妖物每累计施加 3 次异常，追加 30 点真伤（无视防御）"},
	"tongxin": {"name": "同心锁", "glyph": "锁", "desc": "墨灵伤害 +40%"},
	"bolang": {"name": "拨浪鼓", "glyph": "鼓", "desc": "墨灵出手间隔 -28%"},
	"shuangyu": {"name": "双鱼佩", "glyph": "鱼", "desc": "墨神灵技冷却 -25%"},
	"zhusha": {"name": "朱砂笔", "glyph": "笔", "desc": "灼烧上限 +3 层，灼烧伤害 +50%"},
	"zhenzhi": {"name": "玄铁镇纸", "glyph": "砚", "desc": "得 25 点护盾，受击反震 +12"},
	"tongqian": {"name": "铜钱剑穗", "glyph": "钱", "desc": "灵石获取 +25%"},
	"guijia": {"name": "龟甲", "glyph": "甲", "desc": "所受伤害 -12%"},
}
const CURIO_ORDER := ["zhiguang", "tongxin", "bolang", "shuangyu", "zhusha", "zhenzhi", "tongqian", "guijia"]

const ELIXIRS := [
	{"id": "hugu", "name": "虎骨丹", "glyph": "虎", "desc": "全能伤害 +15%（本局有效）"},
	{"id": "longyan", "name": "龙眼丹", "glyph": "龙", "desc": "暴击率 +10%，暴击伤害 +25%（本局有效）"},
	{"id": "tongling", "name": "通灵丹", "glyph": "灵", "desc": "墨灵伤害 +30%，灵技冷却 -15%（本局有效）"},
	{"id": "guixi", "name": "龟息丹", "glyph": "龟", "desc": "气血上限 +25 并立刻恢复 25 气血"},
	{"id": "juling", "name": "聚灵丹", "glyph": "聚", "desc": "天雷诀 / 万剑归宗 冷却 -20%（本局有效）"},
]

const SINGLE := {
	"jin": ["锐金墨灵", "金戈裂空"],
	"mu": ["青藤墨灵", "万木回春"],
	"shui": ["玄冥墨灵", "玄冥潮涌"],
	"huo": ["赤焰墨灵", "赤焰燎原"],
	"tu": ["磐石墨灵", "磐石镇压"],
}
const SHENG_COMBO := {
	"mu+huo": ["青鸾墨灵", "青鸾炎舞"],
	"huo+tu": ["麒麟墨灵", "麒麟踏焰"],
	"tu+jin": ["白泽墨灵", "白泽啸金"],
	"jin+shui": ["玄武墨灵", "玄武镇海"],
	"shui+mu": ["青龙墨灵", "青龙盘木"],
}
const KE_COMBO := {
	"jin+mu": ["穷奇墨灵", "穷奇噬木"],
	"mu+tu": ["饕餮墨灵", "饕餮吞岳"],
	"tu+shui": ["混沌墨灵", "混沌覆海"],
	"shui+huo": ["腾蛇墨灵", "腾蛇焚天"],
	"huo+jin": ["毕方墨灵", "毕方灼金"],
}

const STATUS_COLORS := {
	"burn": Color("ff8a3c"),
	"poison": Color("7de06a"),
	"vuln": Color("ff5a6a"),
	"slow": Color("6ab8ff"),
	"zhiguang": Color("ffe08a"),
}


static func element_color(el: String) -> Color:
	if ELEMENTS.has(el):
		return ELEMENTS[el]["color"]
	return Color("b8b0a0")


static func element_name(el: String) -> String:
	if ELEMENTS.has(el):
		return str(ELEMENTS[el]["name"])
	return "无"


static func relic_color(id: String) -> Color:
	if RELICS.has(id):
		return element_color(str(RELICS[id]["element"]))
	return Color("b8b0a0")


static func relic_element(id: String) -> String:
	if RELICS.has(id):
		return str(RELICS[id]["element"])
	return ""


static func base_cost(id: String) -> int:
	return int(RELICS[id]["cd"])


## 墨宝·被动（按等级 1~3 生成数值文案）
static func relic_passive(id: String, lv: int) -> String:
	var l: int = clampi(lv, 1, 3)
	match id:
		"zhuque":
			return "攻击 %d%% 概率点燃妖物；灼烧 4 秒，每秒 6×层数（可叠 5 层）" % (30 + 10 * (l - 1))
		"baihu":
			return "暴击率 +%d%%，暴击伤害 +%d%%" % [10 + 5 * (l - 1), 20 + 10 * (l - 1)]
		"qingmu":
			return "击杀补血 %d%% 气血，调息 +%.1f/秒" % [2 + (l - 1), 0.5 * float(l)]
		"xuanming":
			return "命中令妖物减速 %d%%，持续 1.8 秒" % (25 + 8 * (l - 1))
		"zhenyue":
			return "得护盾 %d 点，破碎 12 秒后重凝" % (20 + 10 * (l - 1))
	return ""


## 墨宝·主动（按等级 1~3 生成数值文案；伤害均以「剑罡」百分比表示）
static func relic_active(id: String, lv: int) -> String:
	var l: int = clampi(lv, 1, 3)
	match id:
		"zhuque":
			return "%s：吞噬 6 码内全部灼烧，每层引爆 %d%% 剑罡" % [str(RELICS[id]["active"]), 150 + 60 * (l - 1)]
		"baihu":
			return "%s：向前连斩 3 道金风，每道 %d%% 剑罡" % [str(RELICS[id]["active"]), 100 + 25 * (l - 1)]
		"qingmu":
			return "%s：缠缚 6.5 码内妖物 2.2 秒并染毒（每秒 %d%% 剑罡）" % [str(RELICS[id]["active"]), 15 + 8 * (l - 1)]
		"xuanming":
			return "%s：5.2 码水潮，%d%% 剑罡伤害，击退并令其易伤 +25%% 6 秒" % [str(RELICS[id]["active"]), 110 + 30 * (l - 1)]
		"zhenyue":
			return "%s：落点 3.3 码，%d%% 剑罡伤害并眩晕 1.2 秒" % [str(RELICS[id]["active"]), 140 + 35 * (l - 1)]
	return ""


## 五行关系："same" 同系 / "sheng" 相生 / "ke" 相克 / "single" 只有一件 / "none" 无墨宝
static func relation(a: String, b: String) -> String:
	if a == "" and b == "":
		return "none"
	if a == "" or b == "":
		return "single"
	if a == b:
		return "same"
	if str(SHENG.get(a, "")) == b or str(SHENG.get(b, "")) == a:
		return "sheng"
	if str(KE.get(a, "")) == b or str(KE.get(b, "")) == a:
		return "ke"
	return "single"


static func _mix_col(a: Color, b: Color) -> Color:
	return Color((a.r + b.r) * 0.5, (a.g + b.g) * 0.5, (a.b + b.b) * 0.5)


## 墨灵形态：由两件墨宝的五行决定。返回 {key, name, ult, color, mult, crit, elements, tier, desc}
static func pet_form(e1: String, e2: String) -> Dictionary:
	var rel := relation(e1, e2)
	var els: Array = []
	if e1 != "":
		els.append(e1)
	if e2 != "" and e2 != e1:
		els.append(e2)
	if rel == "none":
		return {"key": "base", "name": "墨灵·初形", "ult": "墨灵弹", "color": Color(0.56, 0.62, 0.78), "mult": 1.0, "crit": 0.0, "elements": [], "tier": "初形", "desc": "未得墨宝 · 墨灵只以墨弹助战"}
	if rel == "single":
		var e: String = e1 if e1 != "" else e2
		var nm: Array = SINGLE[e]
		return {"key": "s_" + e, "name": str(nm[0]), "ult": str(nm[1]), "color": element_color(e), "mult": 1.0, "crit": 0.0, "elements": [e], "tier": "单系形态", "desc": "单系墨宝化形 · 灵技附带%s系异常" % element_name(e)}
	if rel == "same":
		var nm2: Array = SINGLE[e1]
		return {"key": "true_" + e1, "name": str(nm2[0]) + "·真形", "ult": str(nm2[1]) + "·真", "color": element_color(e1), "mult": 1.5, "crit": 0.0, "elements": [e1], "tier": "同系真形", "desc": "两件同系墨宝共鸣 · 墨灵伤害 +50%"}
	var key_a: String = e1 + "+" + e2
	var key_b: String = e2 + "+" + e1
	var table: Dictionary = SHENG_COMBO if rel == "sheng" else KE_COMBO
	var nm3: Array = table.get(key_a, table.get(key_b, SINGLE[e1]))
	var col: Color = _mix_col(element_color(e1), element_color(e2))
	if rel == "sheng":
		return {"key": "sheng_" + key_a, "name": str(nm3[0]), "ult": str(nm3[1]), "color": col, "mult": 1.35, "crit": 0.0, "elements": els, "tier": "相生形态", "desc": "五行相生 · 墨灵伤害 +35%，灵技范围 +25%"}
	return {"key": "ke_" + key_a, "name": str(nm3[0]), "ult": str(nm3[1]), "color": col, "mult": 1.35, "crit": 0.15, "elements": els, "tier": "相克形态", "desc": "五行相克 · 墨灵伤害 +35%，暴击率 +15%"}


## 全部墨灵形态数（供回归测试校验「15+ 形态」）
static func pet_form_count() -> int:
	return 1 + SINGLE.size() + SINGLE.size() + SHENG_COMBO.size() + KE_COMBO.size()


static func elixir_by_id(id: String) -> Dictionary:
	for e in ELIXIRS:
		if str(e["id"]) == id:
			return e
	return {}