# -*- coding: utf-8 -*-
"""Analyze downloaded P7 raw music & SFX (durations, RMS, peak) and find sub-segments by silence gaps."""
import json
import os
import sys
sys.path.insert(0, r"E:\GODOT\tools\pylibs")
import numpy as np
import soundfile as sf

ROOT = r"E:\GODOT\sfx_raw_backup\p7_dl"


def load_mono(path):
    data, sr = sf.read(path, always_2d=True)
    x = data.mean(axis=1).astype(np.float64)
    peak = float(np.max(np.abs(x))) if len(x) else 1.0
    if peak > 1e-9:
        x = x / peak * 0.95
    return x, sr


def rms_segs(x, sr, thresh_db=-38, min_sil=0.16, min_len=0.08):
    win = max(64, int(sr * 0.02))
    n = len(x) // win
    env = np.sqrt(np.mean(x[:n * win].reshape(n, win) ** 2, axis=1))
    active = 20 * np.log10(np.maximum(env, 1e-9)) > thresh_db
    # fill short silent gaps (< min_sil)
    max_gap_frames = int(min_sil / 0.02)
    i = 0
    while i < n:
        if not active[i]:
            j = i
            while j < n and not active[j]:
                j += 1
            if i > 0 and j < n and (j - i) <= max_gap_frames:
                active[i:j] = True
            i = j
        else:
            i += 1
    segs = []
    i = 0
    while i < n:
        if active[i]:
            j = i
            while j < n and active[j]:
                j += 1
            s = max(0, i * win - int(sr * 0.015))
            e = min(len(x), j * win + int(sr * 0.05))
            if (e - s) / sr >= min_len:
                segs.append((round(s / sr, 3), round(e / sr, 3), round((e - s) / sr, 3)))
            i = j
        else:
            i += 1
    return segs


print("=== MUSIC durations & levels ===")
mdir = os.path.join(ROOT, "music")
for fn in sorted(os.listdir(mdir)):
    p = os.path.join(mdir, fn)
    try:
        info = sf.info(p)
        x, sr = load_mono(p)
        rms = 20 * np.log10(max(1e-9, np.sqrt(np.mean(x ** 2))))
        print("%-28s dur=%7.2fs sr=%d ch=%d rms=%.1fdB" % (fn, len(x) / sr, sr, info.channels, rms))
    except Exception as e:
        print(fn, "ERR:", e)

print("\n=== SFX files by category ===")
sdir = os.path.join(ROOT, "sfx")
by_cat = {}
for fn in sorted(os.listdir(sdir)):
    if not fn.lower().endswith((".wav", ".ogg", ".flac", ".mp3")):
        continue
    cat = fn.split("__")[0]
    by_cat.setdefault(cat, []).append(fn)
for cat in sorted(by_cat):
    lens = []
    for fn in by_cat[cat]:
        try:
            x, sr = load_mono(os.path.join(sdir, fn))
            lens.append("%s:%.2fs" % (fn.split("__")[1][:24], len(x) / sr))
        except Exception as e:
            lens.append("%s:ERR" % fn[:16])
    print("%-14s (%d): %s" % (cat, len(by_cat[cat]), ", ".join(lens)))

print("\n=== Multi-segment candidates breakdown ===")
for fn in os.listdir(sdir):
    if any(k in fn for k in ("male_grunts", "forge__", "bird_chirp", "horn__", "stone__")):
        x, sr = load_mono(os.path.join(sdir, fn))
        segs = rms_segs(x, sr, thresh_db=-38, min_sil=0.16)
        print("%s (total %.2fs): %d segs -> %s" % (fn, len(x) / sr, len(segs), segs[:30]))
