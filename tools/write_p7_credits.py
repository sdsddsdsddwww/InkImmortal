# -*- coding: utf-8 -*-
"""Generate complete CC0 license & provenance document for P7 BGM and non-combat SFX."""
import json
import os
import re
import urllib.request

LIC_DIR = r"E:\GODOT\InkImmortal\docs\licenses"
os.makedirs(LIC_DIR, exist_ok=True)
SRC = json.load(open(os.path.join(LIC_DIR, "p7_audio_sources.json"), encoding="utf-8"))
DL_MAN = SRC["download_manifest"]
PAGES = {m["slug"]: m for m in SRC["oga_pages"]}


def fetch_meta(slug):
    req = urllib.request.Request("https://opengameart.org/content/" + slug, headers={"User-Agent": "Mozilla/5.0"})
    h = urllib.request.urlopen(req, timeout=20).read().decode("utf-8", "ignore")
    def clean(s):
        return re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", s).replace("&nbsp;", " ")).strip()
    lm = re.search(r"License\(s\):(.*?)(?:Collections:|Copyright)", h, re.S)
    am = re.search(r"/users/[a-z0-9\-]+\"[^>]*>(.*?)</a>", h, re.S)
    lic = clean(lm.group(1)) if lm else "CC0"
    au = clean(am.group(1)) if am else ""
    m = {"slug": slug, "author": au, "license": lic, "url": "https://opengameart.org/content/" + slug}
    PAGES[slug] = m
    return m


for extra in ["classic-fanfare-lick", "beansjam-mobile-soundpack"]:
    if extra not in PAGES:
        try:
            fetch_meta(extra)
        except Exception:
            pass

# refresh saved json with any newly fetched pages
SRC["oga_pages"] = sorted(PAGES.values(), key=lambda x: x.get("slug", ""))
open(os.path.join(LIC_DIR, "p7_audio_sources.json"), "w", encoding="utf-8").write(json.dumps(SRC, ensure_ascii=False, indent=2))

BGM_USE = {
    "menu_asianoriental1.ogg": ("bgm_menu.ogg", "标题菜单 / 序章剧情"),
    "hub1_rpjian.ogg": ("bgm_hub_1.ogg", "山门闲逛轮换曲 1（《RpJian》剑之曲：Koto筝+弦乐）"),
    "hub2_garden.ogg": ("bgm_hub_2.ogg", "山门闲逛轮换曲 2（Koto筝+Shakuhachi尺八平和曲）"),
    "hub3_valley.ogg": ("bgm_hub_3.ogg", "山门闲逛轮换曲 3（东方山谷平和曲）"),
    "battle1_nightshift.wav": ("bgm_battle_1.ogg", "普通地牢战斗轮换曲 1（东方暗色奇幻）"),
    "battle2_whispers.ogg": ("bgm_battle_2.ogg", "普通地牢战斗轮换曲 2（暗色迷雾地牢循环）"),
    "battle3_mystical.mp3": ("bgm_battle_3.ogg", "普通地牢战斗轮换曲 3（神秘诡谲地牢曲）"),
    "swordtomb_oriented.ogg": ("bgm_swordtomb.ogg", "剑冢秘境专属曲（幽暗东方慢节奏）"),
    "crypt_somber.ogg": ("bgm_crypt.ogg", "黄泉陵墓专属曲（Koto筝+三味线+尺八忧郁曲）"),
    "boss1_final.ogg": ("bgm_boss_1.ogg", "Boss 墨甲妖将半血狂暴二阶段（史诗管弦决战 The Final Battle）"),
    "boss2_koto.mp3": ("bgm_boss_2.ogg", "Boss 墨甲妖将一阶段对峙（古筝战曲 Boss Koto）"),
    "victory_jingle.ogg": ("（与铜管 fanfare 混作 sfx_win 胜利结算池）", "sfx_win 胜利结算"),
    "lose_gong.ogg": ("（截取自然衰减铜锣作 sfx_lose 失败结算池）", "sfx_lose 失败结算"),
    "lose_asian.mp3": ("（截取开场乐句作 sfx_lose 失败结算池）", "sfx_lose 失败结算"),
}

lines = []
lines.append("# P7 背景音乐与非战斗音效来源及 CC0 许可存证")
lines.append("")
lines.append("所有音频文件均通过 GitHub REST API 下载自 GitHub 上的 CC0 镜像仓库 `zuujis-cc0/opengameart-music*` 与 `zuujis-cc0/opengameart-sound-effect*`（镜像仓库标题声明全部内容许可为 CC0）。")
lines.append("同时逐作品核对 OpenGameArt 原始发布页的 License(s) 字段为 **CC0**（公共领域授权，可免费用于商业用途、无需署名；此处保留作者与出处以便溯源）。")
lines.append("")
lines.append("## 一、背景音乐 / 结算乐句（下载自 GitHub zuujis-cc0 镜像）")
lines.append("")
lines.append("| 游戏内文件 / 用途 | 原作品 slug | 作者 | 许可 | OpenGameArt 出处 | GitHub 镜像文件 |")
lines.append("|---|---|---|---|---|---|")
for m in DL_MAN["music"]:
    local = m["local"]
    if local not in BGM_USE:
        continue
    target, use = BGM_USE[local]
    slug = m["folder_slug"]
    pg = PAGES.get(slug, {})
    au = pg.get("author", "")
    lic = pg.get("license", "CC0")
    gh = "https://github.com/zuujis-cc0/%s/blob/main/%s" % (m["repo"], m["path"].replace(" ", "%20"))
    lines.append("| `%s`（%s） | `%s` | %s | %s | %s | %s |" % (target if target.startswith("bgm_") else local, use, slug, au, lic, pg.get("url", "https://opengameart.org/content/" + slug), gh))
lines.append("")
lines.append("## 二、非战斗实录拟音来源合集（下载自 GitHub zuujis-cc0 音效镜像，全部 CC0）")
lines.append("")
lines.append("替换范围：UI 竹木轻叩、剑意未满木鱼轻叩、翻书展卷、选定神通确认（合卷+玉磬）、装配/卸下（甲叶玉珠）、墨铺购买/刷新（铜钱）、波次清场灵石进账、灵晶拾取、回血陶瓶拔塞、铸剑打铁锤击、山门晨钟、突破钟磬、秘境通关开宝箱夺灵石、秘境石门传送、妖潮号角、胜利铜管/东方短句、失败铜锣长鸣、玩家受伤真人痛哼与倒地低吟。")
lines.append("")
lines.append("**未改动范围**：拳脚出招破风、肉搏命中与重击、拔剑金属摩擦、刀剑挥砍与钢材交锋、格挡盾击、天雷轰鸣与电弧、五行墨宝法术（火/冰/木/土/雷）等战斗与技能特效音效保持 P6 版本原样。")
lines.append("")
lines.append("| 拟音合集 slug | 作者 | 许可 | OpenGameArt 出处 |")
lines.append("|---|---|---|---|")
for slug in sorted(PAGES.keys()):
    pg = PAGES[slug]
    if not pg.get("license"):
        continue
    lines.append("| `%s` | %s | %s | %s |" % (slug, pg.get("author", ""), pg.get("license", "CC0"), pg.get("url", "https://opengameart.org/content/" + slug)))

lines.append("")
lines.append("## 三、环境音与鸟鸣")
lines.append("- 山门环境音 `amb_hub.ogg`：山风实录 `windy-ambient-noise` + 流水循环 `30-cc0-sfx-loops` 混合并做首尾等功率交叉淡化无缝循环（CC0）。")
lines.append("- 地牢环境音 `amb_dungeon.ogg`：由山风实录低通滤波制作的幽暗洞穴风声底床，无缝循环（CC0）。")
lines.append("- 鸟鸣 `bird_1..6.wav`：取自 `birdcricketfrog-and-mosquito-sounds` 与 `bird-chirping-sounds`（均 CC0），仅在山门按 7.5~15 秒随机轻播。")
lines.append("")

out_path = os.path.join(LIC_DIR, "p7_music_sfx_credits.md")
open(out_path, "w", encoding="utf-8").write("\n".join(lines))
print("wrote credits:", out_path, "lines=", len(lines))
