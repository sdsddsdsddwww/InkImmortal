# -*- coding: utf-8 -*-
"""Download curated CC0 music & non-combat SFX from GitHub zuujis-cc0 mirrors via GitHub Contents API.
Audio binaries are saved to E:\GODOT\sfx_raw_backup\p7_dl (outside project, E drive only).
"""
import json
import os
import re
import time
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed

OUT_ROOT = r"E:\GODOT\sfx_raw_backup\p7_dl"
MUSIC_DIR = os.path.join(OUT_ROOT, "music")
SFX_DIR = os.path.join(OUT_ROOT, "sfx")
os.makedirs(MUSIC_DIR, exist_ok=True)
os.makedirs(SFX_DIR, exist_ok=True)

TOKEN = os.environ.get("GH_TOKEN", "")
MI = json.load(open(r"E:\GODOT\temp\oga_music_index.json", encoding="utf-8"))
SI = json.load(open(r"E:\GODOT\temp\oga_sfx_index.json", encoding="utf-8"))

# Build lookup: filename_lower -> list of (repo, path)
MUS_BY_NAME = {}
SFX_BY_NAME = {}
for r, info in MI.items():
    for p in info.get("files", []):
        MUS_BY_NAME.setdefault(p.split("/")[-1].lower(), []).append((r, p))
for r, info in SI.items():
    for p in info.get("files", []):
        SFX_BY_NAME.setdefault(p.split("/")[-1].lower(), []).append((r, p))


def resolve_sfx(filename, folder_hint=""):
    cands = SFX_BY_NAME.get(filename.lower(), [])
    cands = [(r, p) for (r, p) in cands if "/._" not in p and "macosx" not in p.lower()]
    if folder_hint:
        hinted = [(r, p) for (r, p) in cands if folder_hint.lower() in p.lower()]
        if hinted:
            cands = hinted
    if not cands:
        raise RuntimeError("SFX not found in index: %s (%s)" % (filename, folder_hint))
    return cands[0]


def resolve_music(filename, folder_hint=""):
    cands = MUS_BY_NAME.get(filename.lower(), [])
    cands = [(r, p) for (r, p) in cands if "/._" not in p and "macosx" not in p.lower()]
    if folder_hint:
        hinted = [(r, p) for (r, p) in cands if folder_hint.lower() in p.lower()]
        if hinted:
            cands = hinted
    if not cands:
        raise RuntimeError("Music not found in index: %s (%s)" % (filename, folder_hint))
    return cands[0]


# (local_name, filename, folder_hint, role_note)
MUSIC_PICKS = [
    ("menu_asianoriental1.ogg", "asianoriental1_0.ogg", "asianoriental1", "菜单/序章：Koto筝+Shakuhachi尺八+弦乐群"),
    ("hub1_rpjian.ogg", "japnkoto_0.ogg", "rpjian", "山门1：RpJian剑之曲 Koto+弦乐平和"),
    ("hub2_garden.ogg", "tyhosigarden3_0.ogg", "tyhosi-garden-3", "山门2：Koto+尺八平和旋律"),
    ("hub3_valley.ogg", "orien1_0.ogg", "orient-peace-valley", "山门3：东方山谷平和曲"),
    ("battle1_nightshift.wav", "nightshift.wav", "night-shift", "地牢战斗1：Oriental Dark Fantasy 循环"),
    ("battle2_whispers.ogg", "whispers_in_the_fog.ogg", "whispers-in-the-fog", "地牢战斗2：暗色奇幻迷雾地牢无缝循环"),
    ("battle3_mystical.mp3", "mystical place.mp3", "cco-mystical-music", "地牢战斗3：神秘诡谲地牢曲"),
    ("swordtomb_oriented.ogg", "Oriented_0.ogg", "oriented", "剑冢秘境：幽暗东方慢节奏背景"),
    ("crypt_somber.ogg", "orientalsomber_0.ogg", "oriental-somber", "黄泉陵墓：Koto+三味线+尺八忧郁东方曲"),
    ("boss1_final.ogg", "the_final_battle.ogg", "the-final-battle", "妖将殿Boss：史诗管弦决战曲"),
    ("boss2_koto.mp3", "boss_koto.mp3", "bosskoto", "古筝Boss战曲 Boss Koto"),
    ("victory_jingle.ogg", "hyoshiareaclear_0.ogg", "hyoshi-area-clear", "东方风区域肃清胜利短句"),
    ("lose_gong.ogg", "gameoverdark.ogg", "game-over-dark-short-music-clips", "黑暗铜锣 Game Over"),
    ("lose_asian.mp3", "Death of a Ninja (Game Over).mp3", "death-of-a-ninja-game-over", "东方乐器失败短曲"),
]

# (filename, folder_hint, category) — category used to group local downloaded files
SFX_PICKS = [
    ("wood_01.ogg", "80-CC0-RPG-SFX", "ui_wood"), ("wood_02.ogg", "80-CC0-RPG-SFX", "ui_wood"),
    ("wood_03.ogg", "80-CC0-RPG-SFX", "ui_wood"), ("wood_04.ogg", "80-CC0-RPG-SFX", "ui_wood"),
    ("wood_05.ogg", "80-CC0-RPG-SFX", "ui_wood"),
    ("item_wood_01.ogg", "80-CC0-RPG-SFX", "item_wood"), ("item_wood_02.ogg", "80-CC0-RPG-SFX", "item_wood"),
    ("item_wood_03.ogg", "80-CC0-RPG-SFX", "item_wood"),
    ("book_01.ogg", "80-CC0-RPG-SFX", "book"), ("book_02.ogg", "80-CC0-RPG-SFX", "book"),
    ("book_03.ogg", "80-CC0-RPG-SFX", "book"), ("book_04.ogg", "80-CC0-RPG-SFX", "book"),
    ("item_coins_01.ogg", "80-CC0-RPG-SFX", "coins"), ("item_coins_02.ogg", "80-CC0-RPG-SFX", "coins"),
    ("item_coins_03.ogg", "80-CC0-RPG-SFX", "coins"), ("item_coins_04.ogg", "80-CC0-RPG-SFX", "coins"),
    ("item_gem_01.ogg", "80-CC0-RPG-SFX", "gem"), ("item_gem_02.ogg", "80-CC0-RPG-SFX", "gem"),
    ("item_gem_03.ogg", "80-CC0-RPG-SFX", "gem"), ("item_gem_04.ogg", "80-CC0-RPG-SFX", "gem"),
    ("beads.wav", "inventory", "beads"), ("armor-light.wav", "inventory", "armor"),
    ("metal-small1.wav", "inventory", "armor"), ("metal-small2.wav", "inventory", "armor"),
    ("bottle-clay-uncork-01.wav", "fantasy-accessory", "uncork"), ("bottle-clay-uncork-02.wav", "fantasy-accessory", "uncork"),
    ("bottle-clay-uncork-03.wav", "fantasy-accessory", "uncork"),
    ("coinflip-01.wav", "fantasy-accessory", "coinflip"), ("coinflip-02.wav", "fantasy-accessory", "coinflip"),
    ("coins-shake-01.wav", "fantasy-accessory", "coins_shake"), ("coins-shake-02.wav", "fantasy-accessory", "coins_shake"),
    ("coins-shake-03.wav", "fantasy-accessory", "coins_shake"),
    ("bell_01.ogg", "100-CC0-SFX", "bell"), ("bell_02.ogg", "100-CC0-SFX", "bell"), ("bell_03.ogg", "100-CC0-SFX", "bell"),
    ("bell_ding1.wav", "bell-dingschimes", "chime"), ("bell_ding2.wav", "bell-dingschimes", "chime"),
    ("bell_ding3.wav", "bell-dingschimes", "chime"), ("bell_ding4.wav", "bell-dingschimes", "chime"),
    ("gong_01.ogg", "100-CC0-SFX", "gong"), ("gong_02.ogg", "100-CC0-SFX", "gong"),
    ("paper_01.ogg", "100-CC0-SFX", "paper"), ("paper_02.ogg", "100-CC0-SFX", "paper"), ("paper_03.ogg", "100-CC0-SFX", "paper"),
    ("forger_0.ogg", "hammer-on-anvil", "forge"), ("blacksmithhammer.wav", "blacksmiths-hammer", "forge"),
    ("workshop - metal hammering 2.wav", "68-workshop", "forge"), ("workshop - metal hammering 3.wav", "68-workshop", "forge"),
    ("workshop - metal hammering 5.wav", "68-workshop", "forge"),
    ("chestopen.wav", "beansjam-mobile", "chest"), ("open chest_0.wav", "open-chest-sfx", "chest"),
    ("grind_stone.wav", "various-sound-effects", "stone"), ("move_boulder_0.ogg", "moving-boulder", "stone"),
    ("theircoming_0.ogg", "their-coming", "horn"), ("theircoming3_0.ogg", "their-coming", "horn"),
    ("windy_ambiance_0.ogg", "windy-ambient-noise", "amb_wind"), ("water_flowing.ogg", "30-cc0-sfx-loops", "amb_water"),
    ("bird.wav", "birdsCrickets", "bird"), ("bird2.wav", "birdsCrickets", "bird"),
    ("birdchirping071414.wav", "bird-chirping-sounds", "bird_chirp"),
    ("ambience-1.wav", "dark-ambiences", "amb_dark"), ("ambience-2.wav", "dark-ambiences", "amb_dark"),
    ("hurt_01.ogg", "80-CC0-creature-SFX_0/", "hurt_voice"), ("hurt_02.ogg", "80-CC0-creature-SFX_0/", "hurt_voice"),
    ("hurt_03.ogg", "80-CC0-creature-SFX_0/", "hurt_voice"), ("hurt_04.ogg", "80-CC0-creature-SFX_0/", "hurt_voice"),
    ("grunt_01.ogg", "80-CC0-creature-SFX_0/", "grunt_voice"), ("grunt_02.ogg", "80-CC0-creature-SFX_0/", "grunt_voice"),
    ("death pain grunts.wav", "grunts-male-death-and-pain", "male_grunts"),
    ("creature_die_01.ogg", "80-CC0-RPG-SFX", "creature_die"),
]

# Also add wood-bowl spoon hits as wooden fish clack candidates
wood_bowl = []
for fn_list in SFX_BY_NAME.values():
    pass
for repo, info in SI.items():
    for p in info.get("files", []):
        b = p.split("/")[-1].lower()
        if b.startswith("wood-bowl-hit-wood-spoon-") and b.endswith(".wav") and len(wood_bowl) < 4:
            wood_bowl.append((b, "wood-bowl-hit-wood-spoon", "wood_bowl"))
SFX_PICKS.extend(wood_bowl)


def gh_download_raw(repo, path, dest):
    url = "https://api.github.com/repos/zuujis-cc0/%s/contents/%s" % (repo, urllib.parse.quote(path, safe="/"))
    for attempt in range(4):
        try:
            req = urllib.request.Request(url, headers={
                "User-Agent": "InkImmortal-Tool",
                "Accept": "application/vnd.github.raw",
                **({"Authorization": "Bearer " + TOKEN} if TOKEN else {}),
            })
            with urllib.request.urlopen(req, timeout=120) as r:
                data = r.read()
            if len(data) < 100:
                raise RuntimeError("too small (%d bytes)" % len(data))
            with open(dest, "wb") as f:
                f.write(data)
            return len(data)
        except Exception as e:
            if attempt == 3:
                raise
            time.sleep(2.0 * (attempt + 1))


def fetch_oga_meta(slug):
    try:
        req = urllib.request.Request("https://opengameart.org/content/" + slug, headers={"User-Agent": "Mozilla/5.0"})
        h = urllib.request.urlopen(req, timeout=20).read().decode("utf-8", "ignore")
        def clean(s):
            return re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", s).replace("&nbsp;", " ")).strip()
        lm = re.search(r"License\(s\):(.*?)(?:Collections:|Copyright)", h, re.S)
        am = re.search(r"/users/[a-z0-9\-]+\"[^>]*>(.*?)</a>", h, re.S)
        return {"slug": slug, "author": clean(am.group(1)) if am else "", "license": clean(lm.group(1)) if lm else "", "url": "https://opengameart.org/content/" + slug}
    except Exception as e:
        return {"slug": slug, "error": str(e)}


def main():
    tasks = []
    manifest = {"music": [], "sfx": []}
    for local_name, fname, hint, note in MUSIC_PICKS:
        r, p = resolve_music(fname, hint)
        dest = os.path.join(MUSIC_DIR, local_name)
        tasks.append((r, p, dest))
        manifest["music"].append({"local": local_name, "repo": r, "path": p, "note": note, "folder_slug": p.split("/")[0]})

    for fname, hint, cat in SFX_PICKS:
        r, p = resolve_sfx(fname, hint)
        local = "%s__%s" % (cat, os.path.basename(p).replace(" ", "_"))
        dest = os.path.join(SFX_DIR, local)
        tasks.append((r, p, dest))
        manifest["sfx"].append({"local": local, "cat": cat, "repo": r, "path": p})

    print("downloading %d files from GitHub zuujis-cc0..." % len(tasks), flush=True)
    t0 = time.time()
    fails = []
    done_bytes = [0]
    with ThreadPoolExecutor(max_workers=8) as ex:
        futs = {ex.submit(gh_download_raw, r, p, d): (r, p, d) for (r, p, d) in tasks}
        for i, f in enumerate(as_completed(futs), 1):
            r, p, d = futs[f]
            try:
                n = f.result()
                done_bytes[0] += n
            except Exception as e:
                fails.append((r, p, str(e)))
            if i % 20 == 0 or i == len(tasks):
                print("  %d/%d done (%.1f MB, %.1fs)" % (i, len(tasks), done_bytes[0] / 1048576, time.time() - t0), flush=True)

    with open(os.path.join(OUT_ROOT, "download_manifest.json"), "w", encoding="utf-8") as fp:
        json.dump({"manifest": manifest, "fails": fails}, fp, ensure_ascii=False, indent=2)
    print("done. fails=%d total MB=%.2f" % (len(fails), done_bytes[0] / 1048576), flush=True)
    for fl in fails:
        print("  FAIL:", fl)

    # Licenses metadata from OGA pages
    slugs = set()
    for m in manifest["music"]:
        slugs.add(m["folder_slug"])
    for extra_slug in [
        "80-cc0-rpg-sfx", "80-cc0-creature-sfx", "100-cc0-sfx", "rpg-sound-pack",
        "fantasy-accessory-sfx-library", "bell-dingschimes", "blacksmiths-hammer",
        "hammer-on-anvil", "68-workshop-sounds", "beansjam-mobile-soundpack-by-m1chiboi",
        "open-chest-sfx", "various-sound-effects", "moving-boulder",
        "their-coming-generic-horn-sound", "windy-ambient-noise", "30-cc0-sfx-loops",
        "birdcricketfrog-and-mosquito-sounds", "bird-chirping-sounds", "dark-ambiences",
        "grunts-male-death-and-pain",
    ]:
        slugs.add(extra_slug)
    metas = []
    with ThreadPoolExecutor(max_workers=8) as ex:
        for m in ex.map(fetch_oga_meta, sorted(slugs)):
            metas.append(m)
    with open(r"E:\GODOT\InkImmortal\docs\licenses\p7_audio_sources.json", "w", encoding="utf-8") as fp:
        json.dump({"download_manifest": manifest, "oga_pages": metas}, fp, ensure_ascii=False, indent=2)
    non_cc0 = [m for m in metas if "license" in m and "CC0" not in m["license"].replace(" ", "") and "CC Zero" not in m["license"] and "PublicDomain" not in m["license"].replace(" ", "")]
    print("OGA pages checked:", len(metas), "non-CC0 flagged:", [(m['slug'], m.get('license')) for m in non_cc0])


if __name__ == "__main__":
    main()
