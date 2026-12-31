# -*- coding: utf-8 -*-
"""P9 asset processing: pick energetic battle windows from GitHub CC0 tracks, normalize to OGG, convert SFX, copy PBR textures, verify CC0 sources."""
import io
import json
import os
import re
import subprocess
import sys
import time
import urllib.parse
import urllib.request

sys.path.insert(0, r"E:\GODOT\tools\pylibs")
import numpy as np
import soundfile as sf

FFMPEG = r"E:\DownloadAUTO\ffmpeg.exe"
SRC = r"E:\GODOT\sfx_raw_backup\p9_dl"
PROJ = r"E:\GODOT\InkImmortal"
BGM_OUT = os.path.join(PROJ, "assets", "audio", "bgm")
SFX_OUT = os.path.join(PROJ, "assets", "audio", "sfx_lib")
TEX_OUT = os.path.join(PROJ, "assets", "textures", "p9")
os.makedirs(TEX_OUT, exist_ok=True)
os.makedirs(SFX_OUT, exist_ok=True)
os.makedirs(BGM_OUT, exist_ok=True)
TOKEN = os.environ.get("GH_TOKEN", "")


def gh_raw(repo, path):
    url = f"https://api.github.com/repos/{repo}/contents/{urllib.parse.quote(path, safe='/')}"
    req = urllib.request.Request(url, headers={"Authorization": "Bearer " + TOKEN, "Accept": "application/vnd.github.raw", "User-Agent": "InkImmortal"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()


def gh_json(url):
    req = urllib.request.Request(url, headers={"Authorization": "Bearer " + TOKEN, "Accept": "application/vnd.github+json", "User-Agent": "InkImmortal"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.loads(r.read().decode("utf-8"))


# 1) Decode music to mono 22050 for energy analysis, and stereo 44100 for encoding
def decode_mono(path):
    cmd = [FFMPEG, "-v", "error", "-i", path, "-ac", "1", "-ar", "22050", "-f", "f32le", "-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32)


def pick_window(y, sr, length_sec=84.0):
    total = len(y) / sr
    if total <= length_sec + 6:
        return 0.0, min(total, length_sec)
    win = sr
    n = len(y) // win
    rms = np.sqrt(np.mean(y[:n * win].reshape(n, win) ** 2, axis=1) + 1e-12)
    # energy + percussive novelty (positive diff of rms)
    nov = np.maximum(0.0, np.diff(rms, prepend=rms[0]))
    score = rms / (np.max(rms) + 1e-9) + 0.8 * (nov / (np.max(nov) + 1e-9))
    L = int(length_sec)
    csum = np.cumsum(np.concatenate([[0.0], score]))
    sums = csum[L:] - csum[:-L]
    # skip first 8s (intro fade)
    best_i = 8 + int(np.argmax(sums[8:]))
    return float(best_i), float(length_sec)


def make_bgm_loop(src_name, out_name, length_sec=84.0):
    sp = os.path.join(SRC, "music", src_name)
    y = decode_mono(sp)
    st, dur = pick_window(y, 22050, length_sec)
    outp = os.path.join(BGM_OUT, out_name)
    # cut segment, apply 2.0s crossfade loop seam + loudnorm, encode ogg 128k
    seg_wav = os.path.join(SRC, "music", out_name + ".tmp.wav")
    # ffmpeg atrim + loudnorm + afade crossfade via filter_complex
    cf = (
        f"[0:a]atrim=start={st:.2f}:duration={dur:.2f},asetpts=PTS-STARTPTS,aresample=44100,aformat=channel_layouts=stereo,"
        f"loudnorm=I=-15.5:TP=-1.5:LRA=11,asplit[a1][a2];"
        f"[a1]atrim=duration={dur-2.0:.2f}[head];"
        f"[a2]atrim=start={dur-2.0:.2f}:duration=2.0,afade=t=in:st=0:d=2.0[tailin];"
        f"[a1]atrim=duration={dur-2.0:.2f}[dummy]"
    )
    # Simpler robust method: numpy crossfade on decoded stereo segment from ffmpeg float32
    cmd = [FFMPEG, "-v", "error", "-ss", f"{st:.3f}", "-t", f"{dur:.3f}", "-i", sp, "-ac", "2", "-ar", "44100", "-f", "f32le", "-"]
    raw = subprocess.run(cmd, capture_output=True, check=True).stdout
    stereo = np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).copy()
    cf_n = int(2.0 * 44100)
    if len(stereo) > cf_n * 3:
        a = stereo[:-cf_n].copy()
        b = stereo[-cf_n:].copy()
        fade_out = np.linspace(1, 0, cf_n)[:, None]
        fade_in = np.linspace(0, 1, cf_n)[:, None]
        a[-cf_n:] = a[-cf_n:] * fade_out + b * fade_in
        loop = a
    else:
        loop = stereo
    peak = np.max(np.abs(loop)) + 1e-9
    rms_db = 20 * np.log10(np.sqrt(np.mean(loop ** 2)) + 1e-9)
    gain = min(0.89 / peak, 10 ** (-15.0 / 20) / (np.sqrt(np.mean(loop ** 2)) + 1e-9))
    loop = np.clip(loop * gain, -0.98, 0.98).astype(np.float32)
    tmp_wav = os.path.join(SRC, "music", out_name + ".wav")
    sf.write(tmp_wav, loop, 44100, subtype="PCM_16")
    subprocess.run([FFMPEG, "-y", "-v", "error", "-i", tmp_wav, "-c:a", "libvorbis", "-q:a", "4", outp], check=True)
    print(f"BGM {out_name}: src={src_name} window={st:.1f}s+{dur:.0f}s out_len={len(loop)/44100:.2f}s bytes={os.path.getsize(outp)}")


make_bgm_loop("cyber_battle_electric_stream.ogg", "bgm_cyber_1.ogg", 80.39)
make_bgm_loop("cyber_battle_ai_fight.ogg", "bgm_cyber_2.ogg", 88.0)
make_bgm_loop("cyber_battle_march.ogg", "bgm_cyber_3.ogg", 88.0)
make_bgm_loop("cyber_boss_moonlight.mp3", "bgm_cyber_boss_1.ogg", 90.0)
make_bgm_loop("cyber_boss_arcade_metal.ogg", "bgm_cyber_boss_2.ogg", 88.0)

# Remove old disliked battle tracks from project
for i in (1, 2, 3):
    for ext in (".ogg", ".ogg.import"):
        p = os.path.join(BGM_OUT, f"bgm_battle_{i}{ext}")
        if os.path.exists(p):
            os.remove(p)

# 2) Fetch MetalPlates texture set + energy sword / sword draw / blade hit SFX
def dl_repo_file(repo, path, dest):
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    if not os.path.exists(dest):
        open(dest, "wb").write(gh_raw(repo, path))

tex_extra = []
for repo_name, top_hint in [("ambientcg-materials-metal-plates", None), ("ambientcg-materials-metal-walkway", None)]:
    paths = get_paths = None
    meta = gh_json(f"https://api.github.com/repos/zuujis-cc0/{repo_name}")
    tr = gh_json(f"https://api.github.com/repos/zuujis-cc0/{repo_name}/git/trees/{meta['default_branch']}?recursive=1")
    files = [x["path"] for x in tr.get("tree", []) if x.get("type") == "blob" and x["path"].lower().endswith(".jpg")]
    tops = sorted(set(p.split("/")[0] for p in files if "/" in p))
    if not tops:
        continue
    top = tops[0]
    local = "metal_deck" if "walkway" in repo_name else "metal_plates"
    for tag, outn in [(r"color", "_albedo.jpg"), (r"normalgl|normal(?!dx)", "_normal.jpg"), (r"roughness", "_rough.jpg")]:
        cs = [p for p in files if p.startswith(top + "/") and re.search(tag, p.split("/")[-1], re.I)]
        k1 = [p for p in cs if "1K" in p]
        chosen = (k1 or cs or [None])[0]
        if chosen:
            dl_repo_file("zuujis-cc0/" + repo_name, chosen, os.path.join(TEX_OUT, local + outn))
    tex_extra.append((local, top, "zuujis-cc0/" + repo_name))
print("extra metal textures:", tex_extra)

# copy base 6 texture sets to project (as .jpg)
for fn in sorted(os.listdir(os.path.join(SRC, "tex"))):
    if fn.endswith(".jpg"):
        data = open(os.path.join(SRC, "tex", fn), "rb").read()
        open(os.path.join(TEX_OUT, fn), "wb").write(data)

# Better SFX search in SFX index
SI = json.load(open(r"E:\GODOT\temp\oga_sfx_index.json", encoding="utf-8"))
idx = {}
for repo, info in SI.items():
    for p in info.get("files", []):
        if p.lower().endswith(".wav") and "/._" not in p and "macosx" not in p.lower():
            idx.setdefault(p.split("/")[-1].lower(), []).append((repo, p))

def find_sfx(rx, lim, exclude=r"glass|pan|whistle|chiptune|8bit|8-bit"):
    out = []
    for fn, lst in sorted(idx.items()):
        if re.search(rx, fn) and not re.search(exclude, fn):
            for r, p in lst:
                out.append((r, p))
                break
        if len(out) >= lim:
            break
    return out

energy_swords = find_sfx(r"lightsaber|light_saber|energy_sword|laser_sword|plasma_blade|energy_blade|sword_energy|saber", 5)
sword_draws = find_sfx(r"unsheathe|draw_sword|sword_draw|sheathe|katana", 5)
blade_hits = find_sfx(r"sword_clash|blade_clash|sword_hit|metal_sword|sword_impact|knife_hit", 5)
servo_mech = find_sfx(r"servo|hydraulic|mech_step|robot_step|metal_stomp", 4)
print("energy swords:", [x[1] for x in energy_swords])
print("sword draws:", [x[1] for x in sword_draws])
print("blade hits:", [x[1] for x in blade_hits])
print("servo mech:", [x[1] for x in servo_mech])

sfx_records = json.load(open(os.path.join(SRC, "p9_sources.json"), encoding="utf-8"))["sfx"]
for group, items in [("energy_sword", energy_swords), ("sword_draw", sword_draws), ("blade_hit", blade_hits), ("servo_mech", servo_mech)]:
    for i, (repo, p) in enumerate(items):
        full = repo if "/" in repo else "zuujis-cc0/" + repo
        fn = f"p9_{group}_{i}.wav"
        try:
            raw = gh_raw(full, p)
            tmp = os.path.join(SRC, "sfx", fn)
            open(tmp, "wb").write(raw)
            data, sr = sf.read(tmp, always_2d=True)
            # mono mix & trim to <=2.0s, strip leading near-silence
            mono = data.mean(axis=1)
            nz = np.where(np.abs(mono) > 0.015)[0]
            start = max(0, int(nz[0]) - int(sr * 0.01)) if len(nz) else 0
            mono = mono[start:start + int(min(2.0, len(mono) / sr - start / sr) * sr)]
            if len(mono) < int(sr * 0.09):
                continue
            # short fade out last 25ms
            fno = min(int(sr * 0.025), len(mono))
            mono[-fno:] *= np.linspace(1, 0, fno)
            pk = np.max(np.abs(mono)) + 1e-9
            mono = mono / pk * 0.88
            out_p = os.path.join(SFX_OUT, fn)
            sf.write(out_p, mono, sr, subtype="PCM_16")
            sfx_records.append({"local": fn, "group": group, "repo": full, "path": p, "license": "CC0"})
        except Exception as e:
            print("extra sfx fail", group, i, e)

# Process the earlier downloaded candidate SFX into project (filter out clangingglass etc.)
keep_groups = {"magic_bolt": 5, "soul_wail": 5, "chain_clink": 4, "sci_whoosh": 6}
clean_sfx_records = []
for r in sfx_records:
    g = r["group"]
    if g not in keep_groups and not g.startswith(("energy_sword", "sword_draw", "blade_hit", "servo_mech")):
        continue
    src_p = os.path.join(SRC, "sfx", r["local"])
    if not os.path.exists(src_p):
        continue
    data, sr = sf.read(src_p, always_2d=True)
    mono = data.mean(axis=1)
    dur = len(mono) / sr
    if dur > 2.4:
        mono = mono[:int(sr * 2.4)]
        dur = len(mono) / sr
    fno = min(int(sr * 0.03), len(mono))
    mono[-fno:] *= np.linspace(1, 0, fno)
    mono = mono / (np.max(np.abs(mono)) + 1e-9) * 0.85
    sf.write(os.path.join(SFX_OUT, r["local"]), mono, sr, subtype="PCM_16")
    clean_sfx_records.append(r)
json.dump(clean_sfx_records, open(os.path.join(SRC, "p9_sfx_clean.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print("clean p9 sfx written:", len(clean_sfx_records))
