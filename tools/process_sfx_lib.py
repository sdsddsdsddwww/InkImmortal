import os
import sys
import shutil
sys.path.insert(0, r"E:\GODOT\tools\pylibs")
import numpy as np
import soundfile as sf

RAW_DIR = r"E:\GODOT\InkImmortal\assets\audio\lib"
OUT_DIR = r"E:\GODOT\InkImmortal\assets\audio\sfx_lib"
os.makedirs(OUT_DIR, exist_ok=True)

TARGET_SR = 44100


def to_mono_resample(path):
    data, sr = sf.read(path, dtype="float32", always_2d=True)
    mono = data.mean(axis=1)
    if sr != TARGET_SR:
        n_new = int(round(len(mono) * TARGET_SR / sr))
        x_old = np.linspace(0.0, 1.0, len(mono), endpoint=False)
        x_new = np.linspace(0.0, 1.0, n_new, endpoint=False)
        mono = np.interp(x_new, x_old, mono).astype(np.float32)
        sr = TARGET_SR
    peak = float(np.max(np.abs(mono))) if len(mono) else 0.0
    return mono, sr, peak


def process_single(src_name, out_name, max_dur=1.6, fade_out=0.12, min_peak_ratio=0.02):
    src = os.path.join(RAW_DIR, src_name)
    if not os.path.exists(src):
        print("MISSING", src_name)
        return None
    x, sr, orig_peak = to_mono_resample(src)
    if orig_peak < 1e-4:
        print("SILENT", src_name)
        return None
    # trim leading silence up to 10ms before first audible sample
    thr = max(orig_peak * min_peak_ratio, 0.002)
    above = np.where(np.abs(x) > thr)[0]
    start = max(0, int(above[0]) - int(0.012 * sr)) if len(above) else 0
    end = min(len(x), start + int(max_dur * sr))
    seg = x[start:end].copy()
    _write_clean(seg, sr, os.path.join(OUT_DIR, out_name), fade_out)
    return out_name, len(seg) / sr


def _write_clean(seg, sr, out_path, fade_out=0.12):
    fi = min(int(0.005 * sr), len(seg) // 2)
    fo = min(int(fade_out * sr), len(seg) // 2)
    if fi > 0:
        seg[:fi] *= np.linspace(0.0, 1.0, fi)
    if fo > 0:
        seg[-fo:] *= np.linspace(1.0, 0.0, fo) ** 1.4
    p = float(np.max(np.abs(seg))) if len(seg) else 0.0
    if p > 1e-5:
        seg = seg * (0.88 / p)
    seg = np.clip(seg, -0.99, 0.99)
    sf.write(out_path, seg, sr, subtype="PCM_16")


def process_multi(src_name, prefix, max_dur=1.3, max_clips=6, min_gap=0.28, fade_out=0.14, min_dur=0.09):
    src = os.path.join(RAW_DIR, src_name)
    if not os.path.exists(src):
        print("MISSING", src_name)
        return []
    x, sr, orig_peak = to_mono_resample(src)
    # envelope: 15ms window, 10ms hop
    win = int(0.015 * sr)
    hop = int(0.010 * sr)
    n_win = max(1, (len(x) - win) // hop + 1)
    env = np.empty(n_win, dtype=np.float32)
    for i in range(n_win):
        w = x[i * hop: i * hop + win]
        env[i] = np.sqrt(np.mean(w * w) + 1e-12)
    env_peak = float(np.max(env))
    noise_floor = float(np.percentile(env, 20))
    thr = max(env_peak * 0.09, noise_floor * 2.5, 0.004)
    active = env > thr
    segs = []
    cur_s = None
    last_on = 0
    for i, a in enumerate(active):
        t = i * hop / sr
        if a:
            if cur_s is None:
                cur_s = t
            last_on = t + win / sr
        else:
            if cur_s is not None and (t - (last_on)) >= min_gap:
                segs.append((cur_s, last_on))
                cur_s = None
    if cur_s is not None:
        segs.append((cur_s, last_on))
    # filter & cap
    cands = []
    for (s, e) in segs:
        s2 = max(0.0, s - 0.02)
        e2 = min(s2 + max_dur, e + 0.22)
        if e2 - s2 < min_dur:
            continue
        seg = x[int(s2 * sr): int(e2 * sr)]
        rms = float(np.sqrt(np.mean(seg * seg) + 1e-12))
        if rms >= env_peak * 0.12:
            cands.append((s2, seg))
    # pick evenly distributed max_clips
    chosen = []
    if len(cands) <= max_clips:
        chosen = cands
    else:
        idxs = np.linspace(0, len(cands) - 1, max_clips).round().astype(int)
        chosen = [cands[i] for i in sorted(set(idxs))]
    out_names = []
    for j, (_, seg) in enumerate(chosen, 1):
        name = f"{prefix}_{j}.wav"
        _write_clean(seg.copy(), sr, os.path.join(OUT_DIR, name), fade_out)
        out_names.append(name)
    print(f"MULTI {src_name}: dur={len(x)/sr:.1f}s raw_segs={len(segs)} valid={len(cands)} -> {len(out_names)} clips {[round(l,2) for l in []]}")
    return out_names


summary = {}
# --- Long studio multi-take files -> slice into real single takes ---
summary["katana_swing"] = process_multi("katana_swing_1.wav", "katana_swing", 1.15, 6, 0.30, 0.14)
summary["sabre_swing"] = process_multi("sabre_swing_1.wav", "sabre_swing", 1.2, 6, 0.30, 0.14)
summary["axe_swing"] = process_multi("axe_swing_1.wav", "axe_swing", 1.1, 4, 0.30, 0.14)
summary["sword_swing"] = summary["katana_swing"] + summary["sabre_swing"] + summary["axe_swing"]

summary["katana_draw"] = process_multi("katana_draw_fast.wav", "katana_draw_fast", 1.5, 4, 0.35, 0.18, 0.12)
summary["katana_draw_slow"] = process_multi("katana_draw_slow.wav", "katana_draw_slow", 1.8, 4, 0.35, 0.2, 0.15)
summary["sword_draw_extra"] = summary["katana_draw"] + summary["katana_draw_slow"]

summary["clash_steel"] = process_multi("clash_steel_1.wav", "clash_1", 1.4, 5, 0.32, 0.20, 0.08)
summary["clash_steel"] += process_multi("clash_steel_2.wav", "clash_2", 1.4, 4, 0.32, 0.20, 0.08)
summary["clash_steel"] += process_multi("clash_steel_3.wav", "clash_3", 1.4, 4, 0.32, 0.20, 0.08)

# Potion mp3s: check if multi-sip or single
for idx, fn in enumerate(["potion_1.mp3", "potion_2.mp3"], 1):
    d, sr0 = sf.read(os.path.join(RAW_DIR, fn))
    print(f"POTION {fn}: dur={len(d)/sr0:.2f}s")

# --- Short single-shot samples ---
singles = [
    # group, raw file, out file, max_dur, fade_out
    ("punch_med", "punch_med_0.ogg", "punch_med_0.wav", 0.7, 0.08),
    ("punch_med", "punch_med_1.ogg", "punch_med_1.wav", 0.7, 0.08),
    ("punch_med", "punch_med_2.ogg", "punch_med_2.wav", 0.7, 0.08),
    ("punch_med", "punch_med_3.ogg", "punch_med_3.wav", 0.7, 0.08),
    ("punch_med", "punch_med_4.ogg", "punch_med_4.wav", 0.7, 0.08),
    ("punch_heavy", "punch_heavy_0.ogg", "punch_heavy_0.wav", 0.8, 0.1),
    ("punch_heavy", "punch_heavy_1.ogg", "punch_heavy_1.wav", 0.8, 0.1),
    ("punch_heavy", "punch_heavy_2.ogg", "punch_heavy_2.wav", 0.8, 0.1),
    ("punch_heavy", "punch_heavy_3.ogg", "punch_heavy_3.wav", 0.8, 0.1),
    ("punch_heavy", "punch_heavy_4.ogg", "punch_heavy_4.wav", 0.8, 0.1),
    ("meat", "meat_1.ogg", "meat_1.wav", 0.75, 0.1),
    ("meat", "meat_2.ogg", "meat_2.wav", 0.75, 0.1),
    ("meat", "meat_3.ogg", "meat_3.wav", 0.75, 0.1),
    ("meat", "meat_4.ogg", "meat_4.wav", 0.75, 0.1),
    ("heavy_thud", "heavy_thud_0.ogg", "heavy_thud_0.wav", 0.85, 0.12),
    ("heavy_thud", "heavy_thud_1.ogg", "heavy_thud_1.wav", 0.85, 0.12),
    ("cloth_whoosh", "cloth_1.ogg", "cloth_1.wav", 0.55, 0.08),
    ("cloth_whoosh", "cloth_2.ogg", "cloth_2.wav", 0.55, 0.08),
    ("cloth_whoosh", "cloth_3.ogg", "cloth_3.wav", 0.55, 0.08),
    ("air_whoosh", "air_whoosh_1.ogg", "air_whoosh_1.wav", 0.7, 0.1),
    ("air_whoosh", "air_whoosh_2.ogg", "air_whoosh_2.wav", 0.7, 0.1),
    ("air_whoosh", "air_whoosh_3.ogg", "air_whoosh_3.wav", 0.7, 0.1),
    ("air_whoosh", "air_move.wav", "air_move.wav", 0.85, 0.1),
    ("air_whoosh", "whoosh_extra_1.wav", "whoosh_extra.wav", 0.85, 0.1),
    ("knife_draw", "knife_draw_1.ogg", "knife_draw_1.wav", 0.9, 0.12),
    ("knife_draw", "knife_draw_2.ogg", "knife_draw_2.wav", 0.9, 0.12),
    ("knife_draw", "knife_draw_3.ogg", "knife_draw_3.wav", 0.9, 0.12),
    ("slice", "slice_1.ogg", "slice_1.wav", 0.8, 0.1),
    ("slice", "slice_2.ogg", "slice_2.wav", 0.8, 0.1),
    ("chop", "chop.ogg", "chop.wav", 0.75, 0.1),
    ("sword_atk", "sword_atk_1.ogg", "sword_atk_1.wav", 1.2, 0.15),
    ("sword_atk", "sword_atk_2.ogg", "sword_atk_2.wav", 1.2, 0.15),
    ("sword_atk", "sword_atk_3.ogg", "sword_atk_3.wav", 1.2, 0.15),
    ("sword_atk", "sword_atk_4.ogg", "sword_atk_4.wav", 1.2, 0.15),
    ("sword_atk", "sword_atk_5.ogg", "sword_atk_5.wav", 1.2, 0.15),
    ("sword_atk", "sword_atk_6.ogg", "sword_atk_6.wav", 1.2, 0.15),
    ("sword_clash", "sword_clash_1.ogg", "sword_clash_1.wav", 1.2, 0.16),
    ("sword_clash", "sword_clash_2.ogg", "sword_clash_2.wav", 1.2, 0.16),
    ("sword_clash", "sword_clash_3.ogg", "sword_clash_3.wav", 1.2, 0.16),
    ("sword_clash", "sword_clash_4.ogg", "sword_clash_4.wav", 1.2, 0.16),
    ("shield_blk", "shield_blk_1.ogg", "shield_blk_1.wav", 1.0, 0.14),
    ("shield_blk", "shield_blk_2.ogg", "shield_blk_2.wav", 1.0, 0.14),
    ("shield_blk", "shield_blk_3.ogg", "shield_blk_3.wav", 1.0, 0.14),
    ("shield_blk", "shield_blk_4.ogg", "shield_blk_4.wav", 1.0, 0.14),
    ("step_stone", "step_stone_0.ogg", "step_stone_0.wav", 0.4, 0.06),
    ("step_stone", "step_stone_1.ogg", "step_stone_1.wav", 0.4, 0.06),
    ("step_stone", "step_stone_2.ogg", "step_stone_2.wav", 0.4, 0.06),
    ("step_stone", "step_stone_3.ogg", "step_stone_3.wav", 0.4, 0.06),
    ("step_stone", "step_stone_4.ogg", "step_stone_4.wav", 0.4, 0.06),
    ("thunder_real", "thunder_real_1.ogg", "thunder_real_1.wav", 2.8, 0.55),
    ("fire_imp", "fire_imp_1.wav", "fire_imp_1.wav", 2.0, 0.22),
    ("fire_imp", "fire_imp_2.wav", "fire_imp_2.wav", 2.0, 0.22),
    ("fire_imp", "fire_imp_3.wav", "fire_imp_3.wav", 2.0, 0.22),
    ("fire_imp", "fire_imp_4.wav", "fire_imp_4.wav", 2.0, 0.22),
    ("ice_imp", "ice_imp_1.wav", "ice_imp_1.wav", 2.0, 0.22),
    ("ice_imp", "ice_imp_2.wav", "ice_imp_2.wav", 2.0, 0.22),
    ("ice_imp", "ice_imp_3.wav", "ice_imp_3.wav", 2.0, 0.22),
    ("ice_imp", "ice_imp_4.wav", "ice_imp_4.wav", 2.0, 0.22),
    ("light_imp", "light_imp_1.wav", "light_imp_1.wav", 2.2, 0.25),
    ("light_imp", "light_imp_2.wav", "light_imp_2.wav", 2.2, 0.25),
    ("light_imp", "light_imp_3.wav", "light_imp_3.wav", 2.2, 0.25),
    ("light_imp", "light_imp_4.wav", "light_imp_4.wav", 2.2, 0.25),
    ("earth_imp", "earth_imp_1.wav", "earth_imp_1.wav", 2.0, 0.22),
    ("earth_imp", "earth_imp_2.wav", "earth_imp_2.wav", 2.0, 0.22),
    ("earth_imp", "earth_imp_3.wav", "earth_imp_3.wav", 2.0, 0.22),
    ("earth_imp", "earth_imp_4.wav", "earth_imp_4.wav", 2.0, 0.22),
    ("plant_imp", "plant_imp_1.wav", "plant_imp_1.wav", 2.0, 0.22),
    ("plant_imp", "plant_imp_2.wav", "plant_imp_2.wav", 2.0, 0.22),
    ("plant_imp", "plant_imp_3.wav", "plant_imp_3.wav", 2.0, 0.22),
    ("plant_imp", "plant_imp_4.wav", "plant_imp_4.wav", 2.0, 0.22),
    ("zap", "zap_1.wav", "zap_1.wav", 1.4, 0.15),
    ("zap", "zap_2.wav", "zap_2.wav", 1.4, 0.15),
    ("zap", "zap_3.wav", "zap_3.wav", 1.4, 0.15),
    ("blast", "blast_1.wav", "blast_1.wav", 2.0, 0.25),
    ("blast", "blast_2.wav", "blast_2.wav", 2.0, 0.25),
    ("coins", "coins_1.ogg", "coins_1.wav", 1.0, 0.12),
    ("coins", "coins_2.ogg", "coins_2.wav", 1.0, 0.12),
]

for grp, raw_name, out_name, md, fo in singles:
    r = process_single(raw_name, out_name, md, fo)
    summary.setdefault(grp, [])
    if r:
        summary[grp].append(r[0])

# Potion single slices (first 1.8s each)
summary["potion"] = []
for i in (1, 2):
    r = process_single(f"potion_{i}.mp3", f"potion_{i}.wav", 1.8, 0.2)
    if r:
        summary["potion"].append(r[0])

# Save manifest json for GDScript mapping reference
import json
with open(r"E:\GODOT\InkImmortal\tools\sfx_manifest.json", "w", encoding="utf-8") as f:
    json.dump(summary, f, indent=2)

for k, v in summary.items():
    print(f"{k:18s} -> {len(v):2d} clips: {v[:5]}{' ...' if len(v)>5 else ''}")
total_bytes = sum(os.path.getsize(os.path.join(OUT_DIR, fn)) for fn in os.listdir(OUT_DIR) if fn.endswith(".wav"))
print(f"TOTAL clean wavs: {len([f for f in os.listdir(OUT_DIR) if f.endswith('.wav')])}, size={total_bytes/1024/1024:.1f} MB")
