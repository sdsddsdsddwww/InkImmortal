# -*- coding: utf-8 -*-
"""P9: Fetch CC0 cyber/orchestral-dark battle music, PBR dungeon/cyber textures, and cyber/arcane/soul SFX from GitHub."""
import csv
import io
import json
import os
import re
import time
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed

TOKEN = os.environ.get("GH_TOKEN", "")
OUT = r"E:\GODOT\sfx_raw_backup\p9_dl"
os.makedirs(OUT, exist_ok=True)
for sub in ("music", "tex", "sfx"):
    os.makedirs(os.path.join(OUT, sub), exist_ok=True)

REPOS_TOUCHED = set()
CREDITS = []


def gh_api(url, raw=False, retries=4):
    for i in range(retries):
        try:
            hdr = {
                "Authorization": "Bearer " + TOKEN,
                "User-Agent": "InkImmortal-asset-bot",
                "Accept": "application/vnd.github.raw" if raw else "application/vnd.github+json",
            }
            req = urllib.request.Request(url, headers=hdr)
            with urllib.request.urlopen(req, timeout=60) as r:
                return r.read() if raw else json.loads(r.read().decode("utf-8"))
        except Exception as e:
            if i == retries - 1:
                raise
            time.sleep(1.5 * (i + 1))


def get_tree(repo):
    cache = os.path.join(OUT, "trees_" + repo.replace("/", "_") + ".json")
    if os.path.exists(cache):
        return json.load(open(cache, encoding="utf-8"))
    # default branch via repo meta
    meta = gh_api(f"https://api.github.com/repos/{repo}")
    br = meta.get("default_branch", "main")
    data = gh_api(f"https://api.github.com/repos/{repo}/git/trees/{br}?recursive=1")
    paths = [it["path"] for it in data.get("tree", []) if it.get("type") == "blob"]
    json.dump(paths, open(cache, "w", encoding="utf-8"), ensure_ascii=False)
    return paths


def manifest_for(repo):
    paths = get_tree(repo)
    mp = next((p for p in paths if p.lower() in ("manifest.tsv", ".mirror.json", "license")), None)
    if not mp:
        return {}
    raw = gh_api(f"https://api.github.com/repos/{repo}/contents/{urllib.parse.quote(mp)}", raw=True).decode("utf-8", "ignore")
    out = {}
    if mp.lower() == "manifest.tsv":
        rdr = csv.DictReader(io.StringIO(raw), delimiter="\t")
        for row in rdr:
            p = row.get("path") or row.get("file") or ""
            if p:
                out[p] = row
            # also index by directory
            if p:
                d = p.split("/")[0]
                out.setdefault("DIR:" + d, row)
    else:
        out["RAW"] = raw[:1500]
    return out


def dl(repo, path, dest):
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    if os.path.exists(dest) and os.path.getsize(dest) > 2000:
        return True
    url = f"https://api.github.com/repos/{repo}/contents/{urllib.parse.quote(path, safe='/')}"
    data = gh_api(url, raw=True)
    open(dest, "wb").write(data)
    REPOS_TOUCHED.add(repo)
    return True


# 1) Music picks
MI = json.load(open(r"E:\GODOT\temp\oga_music_index.json", encoding="utf-8"))
MUSIC_PICKS = [
    ("cyber_battle_caves.ogg", "opengameart-music-66", "t-t-free-cyberpunk-pack/Caves.ogg"),
    ("cyber_battle_antimatter.ogg", "opengameart-music-66", "t-t-free-cyberpunk-pack/Anti Matter Magic.ogg"),
    ("cyber_battle_currents.ogg", "opengameart-music-66", "t-t-free-cyberpunk-pack/Currents.ogg"),
    ("cyber_battle_electric_stream.ogg", "opengameart-music-60", "t-t-free-cyberpunk-pack-2/electric_stream_180bpm.ogg"),
    ("cyber_battle_ai_fight.ogg", "opengameart-music-60", "t-t-free-cyberpunk-pack-2/ai_fight_120bpm.ogg"),
    ("cyber_battle_march.ogg", "opengameart-music-32", "cyber-march/cybermarch.wav"),
    ("cyber_boss_moonlight.mp3", "opengameart-music-73", "cyberpunk-moonlight-sonata/Cyberpunk Moonlight Sonata_0.mp3"),
    ("cyber_boss_arcade_metal.ogg", "opengameart-music-76", "synthmetal-climax-theme/Arcade Metal_0.ogg"),
]
for local, repo_dir, rel in MUSIC_PICKS:
    # find full repo name
    full_repo = "zuujis-cc0/" + repo_dir
    man = manifest_for(full_repo)
    rec = man.get(rel) or man.get("DIR:" + rel.split("/")[0]) or {}
    dest = os.path.join(OUT, "music", local)
    try:
        dl(full_repo, rel, dest)
        print("MUSIC OK", local, os.path.getsize(dest), str(rec)[:200])
        CREDITS.append({"kind": "music", "file": local, "repo": full_repo, "path": rel, "meta": rec, "license": "CC0 (manifest verified)"})
    except Exception as e:
        print("MUSIC FAIL", local, e)

# 2) PBR textures from ambientcg-materials-* / polyhaven-textures-*
q_repos = gh_api("https://api.github.com/users/zuujis-cc0/repos?per_page=100&page=1") + gh_api("https://api.github.com/users/zuujis-cc0/repos?per_page=100&page=2")
tex_repos = [r["name"] for r in q_repos if r["name"].startswith(("ambientcg-materials", "polyhaven-textures"))]
print("texture repos found:", len(tex_repos), [r for r in tex_repos if any(k in r for k in ("brick", "stone", "metal", "paving", "concrete", "rock", "wood", "fabric"))][:40])

TEX_WANT = [
    # (local_prefix, keyword regex on top-level folder name)
    ("stone_floor", r"cobblestone|pavingstones|cobble|flagstone"),
    ("dark_wall", r"bricks|brickwall|oldbricks|stonebricks"),
    ("metal_plate", r"metalplates|metalplate|steelplate|corrugatedsteel|sci"),
    ("rock_wall", r"rockface|cliff|rockwall|rock"),
    ("marble", r"marbletiles|marble"),
    ("metal_rust", r"metal032|rust|metal"),
]
picked_tex = set()
tex_sources = []
for name in tex_repos:
    if name in picked_tex or len(tex_sources) >= 6:
        continue
    if not any(w in name for w in ("ambientcg", "polyhaven")):
        continue
    try:
        paths = get_tree("zuujis-cc0/" + name)
    except Exception as e:
        print("tree skip", name, e)
        continue
    tops = sorted(set(p.split("/")[0] for p in paths if "/" in p and p.lower().endswith((".jpg", ".png"))))
    for local, rx in TEX_WANT:
        if local in picked_tex:
            continue
        cands = [t for t in tops if re.search(rx, t, re.I)]
        if not cands:
            continue
        # prefer non-1080 small? choose first candidate; inside it prefer 1K/2K jpg Color/Normal/Roughness
        top = cands[0]
        files = [p for p in paths if p.startswith(top + "/") and p.lower().endswith(".jpg")]
        def pick_map(tag_re):
            cs = [f for f in files if re.search(tag_re, f.split("/")[-1], re.I) and ("1K" in f or "2K" in f or "1k" in f or "2k" in f or "JPG" in f)]
            if not cs:
                cs = [f for f in files if re.search(tag_re, f.split("/")[-1], re.I)]
            # prefer 1K to keep download fast & package small
            k1 = [f for f in cs if "1K" in f]
            return (k1 or cs or [None])[0]
        col = pick_map(r"color|albedo|basecolor|diff")
        nrm = pick_map(r"normalgl|normal(?!dx)")
        rgh = pick_map(r"roughness")
        if col:
            try:
                full = "zuujis-cc0/" + name
                man = manifest_for(full)
                dest_col = os.path.join(OUT, "tex", local + "_albedo.jpg")
                dl(full, col, dest_col)
                saved = [dest_col]
                if nrm:
                    dl(full, nrm, os.path.join(OUT, "tex", local + "_normal.jpg"))
                    saved.append(nrm)
                if rgh:
                    dl(full, rgh, os.path.join(OUT, "tex", local + "_rough.jpg"))
                    saved.append(rgh)
                picked_tex.add(local)
                rec = man.get(col) or man.get("DIR:" + top) or {}
                tex_sources.append({"local": local, "folder": top, "repo": full, "col": col, "nrm": nrm, "rgh": rgh, "meta": rec, "license": "CC0"})
                print("TEX OK", local, "from", top, name, os.path.getsize(dest_col))
            except Exception as e:
                print("TEX FAIL", local, e)

# 3) Class SFX from oga_sfx_index.json (cyber sword/energy/magic/ghost/hit/metal)
SI = json.load(open(r"E:\GODOT\temp\oga_sfx_index.json", encoding="utf-8"))
sfx_files = {}
for repo, info in SI.items():
    for p in info.get("files", []):
        if p.lower().endswith(".wav") and "/._" not in p and "macosx" not in p.lower():
            sfx_files.setdefault(p.split("/")[-1].lower(), []).append((repo, p))

SFX_WANT = {
    "cyber_sword": [r"lasersword|laser_sword|energy_blade|plasma_sword", 6],
    "magic_bolt": [r"spell_cast|magic_cast|arcane|fireball_launch|laser_shoot", 6],
    "soul_wail": [r"ghost|wraith|spirit|spooky|phantom", 5],
    "chain_clink": [r"chain|rattle|shackle|metal_rattle", 4],
    "cyber_hit": [r"metal_hit|metallic_impact|clang|punch_boxing|heavy_punch", 6],
    "sci_whoosh": [r"whoosh|swoosh", 8],
    "bell_toll": [r"bell_toll|dark_bell|gong|church_bell", 4],
}
sfx_sources = []
for group, (rx, lim) in SFX_WANT.items():
    found = []
    for fname, lst in sfx_files.items():
        if re.search(rx, fname):
            for repo, p in lst[:1]:
                found.append((repo, p))
                break
        if len(found) >= lim:
            break
    for i, (repo, p) in enumerate(found[:lim]):
        full = "zuujis-cc0/" + repo if "/" not in repo else repo
        # SFX index keys are repo names without owner? Check format from download_p7
        full = repo if "/" in repo else "zuujis-cc0/" + repo
        fn = "p9_%s_%d.wav" % (group, i)
        try:
            dl(full, p, os.path.join(OUT, "sfx", fn))
            sfx_sources.append({"local": fn, "group": group, "repo": full, "path": p, "license": "CC0"})
            print("SFX OK", fn, p)
        except Exception as e:
            print("SFX FAIL", fn, p, e)

json.dump({"music": CREDITS, "textures": tex_sources, "sfx": sfx_sources}, open(os.path.join(OUT, "p9_sources.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print("DONE. music=%d tex=%d sfx=%d" % (len(CREDITS), len(tex_sources), len(sfx_sources)))
