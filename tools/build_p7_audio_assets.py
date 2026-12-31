# -*- coding: utf-8 -*-
"""Build P7 BGM (OGG), ambience loops (OGG), birds and non-combat SFX (WAV) from downloaded GitHub CC0 sources."""
import json
import math
import os
import subprocess
import sys

sys.path.insert(0, r"E:\GODOT\tools\pylibs")
import numpy as np
import soundfile as sf

FF = r"E:\DownloadAUTO\ffmpeg.exe"
DL = r"E:\GODOT\sfx_raw_backup\p7_dl"
MDIR = os.path.join(DL, "music")
SDIR = os.path.join(DL, "sfx")
PROJ_AUDIO = r"E:\GODOT\InkImmortal\assets\audio"
SFX_OUT = os.path.join(PROJ_AUDIO, "sfx_lib")
BGM_OUT = os.path.join(PROJ_AUDIO, "bgm")
TMP_WAV = r"E:\GODOT\temp\p7_bgm_wav"
for d in (SFX_OUT, BGM_OUT, TMP_WAV):
    os.makedirs(d, exist_ok=True)
SR = 44100


def decode(path, ch=1):
    out = subprocess.run([FF, "-v", "error", "-i", path, "-ac", str(ch), "-ar", str(SR), "-f", "s16le", "-"],
                         capture_output=True, check=True).stdout
    arr = np.frombuffer(out, dtype="<i2").astype(np.float64) / 32768.0
    if ch == 2:
        arr = arr.reshape(-1, 2)
    return arr


def sfx(name):
    return os.path.join(SDIR, name)


def mus(name):
    return os.path.join(MDIR, name)


def active_trim(x, rel_db=-36, pre=0.008, post=0.05, max_dur=None):
    peak = float(np.max(np.abs(x))) + 1e-12
    win = int(SR * 0.01)
    n = len(x) // win
    env = np.sqrt(np.mean(x[:n * win].reshape(n, win) ** 2, axis=1))
    idx = np.where(env > peak * (10 ** (rel_db / 20.0)))[0]
    if len(idx) == 0:
        return x
    s = max(0, idx[0] * win - int(pre * SR))
    e = min(len(x), (idx[-1] + 1) * win + int(post * SR))
    if max_dur is not None and (e - s) / SR > max_dur:
        e = s + int(max_dur * SR)
    return x[s:e]


def pitch(x, factor):
    # factor < 1 -> slower & lower pitch, > 1 -> faster & higher
    n_out = int(len(x) / factor)
    if n_out <= 2:
        return x
    pos = np.arange(n_out) * factor
    if x.ndim == 1:
        return np.interp(pos, np.arange(len(x)), x)
    return np.column_stack([np.interp(pos, np.arange(len(x)), x[:, c]) for c in range(x.shape[1])])


def rms_segs(x, thresh_db=-38, min_sil=0.18, min_len=0.12):
    pk = float(np.max(np.abs(x))) + 1e-12
    x = x / pk  # normalize internally so quiet recordings still segment properly
    win = max(64, int(SR * 0.02))
    n = len(x) // win
    env = np.sqrt(np.mean(x[:n * win].reshape(n, win) ** 2, axis=1))
    active = 20 * np.log10(np.maximum(env, 1e-9)) > thresh_db
    max_gap = int(min_sil / 0.02)
    i = 0
    while i < n:
        if not active[i]:
            j = i
            while j < n and not active[j]:
                j += 1
            if i > 0 and j < n and (j - i) <= max_gap:
                active[i:j] = True
            i = j
        else:
            i += 1
    out = []
    i = 0
    while i < n:
        if active[i]:
            j = i
            while j < n and active[j]:
                j += 1
            s = max(0, i * win - int(SR * 0.01))
            e = min(len(x), j * win + int(SR * 0.04))
            if (e - s) / SR >= min_len:
                out.append(x[s:e])
            i = j
        else:
            i += 1
    return out


def mix(base, layer, offset_s, gain=1.0):
    off = max(0, int(offset_s * SR))
    if len(layer.shape) != len(base.shape):
        layer = layer if base.ndim == 1 else np.column_stack([layer, layer])
    n = max(len(base), off + len(layer))
    out = np.zeros((n,) + base.shape[1:], dtype=np.float64)
    out[:len(base)] += base
    out[off:off + len(layer)] += layer * gain
    return out


def fade_edges(x, in_s=0.003, out_s=0.15):
    out = x.copy()
    ni = min(len(out), int(in_s * SR))
    no = min(len(out), int(out_s * SR))
    if ni > 1:
        ramp = 0.5 - 0.5 * np.cos(np.linspace(0, math.pi, ni))
        out[:ni] *= ramp[:, None] if out.ndim == 2 else ramp
    if no > 1:
        ramp = 0.5 + 0.5 * np.cos(np.linspace(0, math.pi, no))
        out[-no:] *= ramp[:, None] if out.ndim == 2 else ramp
    return out


pools = {}
sfx_stats = {}


def write_sfx_pool(pool_key, name, clips, peak=0.88, max_dur=3.05):
    files = []
    dmin, dmax = 999.0, 0.0
    for i, c in enumerate(clips):
        y = np.asarray(c, dtype=np.float64)
        if len(y) / SR > max_dur:
            cap = int(max_dur * SR)
            y = y[:cap]
        p = float(np.max(np.abs(y))) + 1e-12
        y = y * (peak / p)
        y = fade_edges(y, 0.004, min(0.35, len(y) / SR * 0.35))
        dur = len(y) / SR
        assert 0.10 <= dur <= 3.15, "%s_%d dur=%.3f" % (name, i, dur)
        fn = "p7_%s_%d.wav" % (name, i)
        sf.write(os.path.join(SFX_OUT, fn), y, SR, subtype="PCM_16")
        files.append(fn)
        dmin, dmax = min(dmin, dur), max(dmax, dur)
    pools[pool_key] = files
    sfx_stats[pool_key] = (len(files), round(dmin, 2), round(dmax, 2))


# ---------------- load SFX raw clips ----------------
ui_wood = [active_trim(decode(sfx(f))) for f in (
    "ui_wood__wood_01.ogg", "ui_wood__wood_02.ogg", "ui_wood__wood_03.ogg", "ui_wood__wood_04.ogg", "ui_wood__wood_05.ogg")]
bowl_file = [f for f in os.listdir(SDIR) if f.startswith("wood_bowl__")][0]
bowl = active_trim(decode(sfx(bowl_file)))
write_sfx_pool("ui_tap", "ui_tap", ui_wood + [bowl])

write_sfx_pool("wood_deny", "wood_deny", [
    active_trim(pitch(ui_wood[2], 0.76), post=0.06),
    active_trim(pitch(bowl, 0.80), post=0.06),
], peak=0.82)

books = [active_trim(decode(sfx("book__book_0%d.ogg" % i)), max_dur=1.4) for i in range(1, 5)]
papers = [active_trim(decode(sfx("paper__paper_0%d.ogg" % i)), max_dur=1.2) for i in range(1, 4)]
write_sfx_pool("scroll", "scroll", books + papers)

chimes = [active_trim(decode(sfx("chime__bell_ding%d.wav" % i)), rel_db=-44, max_dur=2.5) for i in range(1, 5)]
confirm_clips = []
for bk, ch, dl_s in [(books[2], chimes[0], 0.13), (books[3], chimes[1], 0.12), (ui_wood[1], chimes[3], 0.10)]:
    b_short = bk[:int(min(len(bk), 0.45 * SR))]
    confirm_clips.append(mix(b_short, ch, dl_s, gain=0.72)[:int(1.65 * SR)])
write_sfx_pool("confirm", "confirm", confirm_clips)

write_sfx_pool("relic_chime", "relic_chime", chimes)

coins = [active_trim(decode(sfx("coins__item_coins_0%d.ogg" % i)), max_dur=1.7) for i in range(1, 5)]
coinflips = [active_trim(decode(sfx(f)), max_dur=0.45) for f in os.listdir(SDIR) if f.startswith("coinflip__")]
write_sfx_pool("coins", "coins", coins + coinflips[:2])

shakes = [active_trim(decode(sfx(f)), max_dur=0.9) for f in sorted(os.listdir(SDIR)) if f.startswith("coins_shake__")]
shop_clips = [coins[0], coins[1], coins[2]] + shakes
write_sfx_pool("shop", "shop", shop_clips[:6])

gems = [active_trim(decode(sfx("gem__item_gem_0%d.ogg" % i))) for i in range(1, 5)]
write_sfx_pool("gem", "gem", gems)

uncorks = [active_trim(decode(sfx(f)), max_dur=0.62) for f in sorted(os.listdir(SDIR)) if f.startswith("uncork__")]
write_sfx_pool("heal_bottle", "heal_bottle", uncorks)

item_woods = [active_trim(decode(sfx("item_wood__item_wood_0%d.ogg" % i))) for i in range(1, 4)]
armors = [active_trim(decode(sfx(f)), max_dur=0.6) for f in ("armor__armor-light.wav", "armor__metal-small1.wav", "armor__metal-small2.wav")]
beads = active_trim(decode(sfx("beads__beads.wav")), max_dur=0.6)
equip_clips = [
    mix(armors[0], beads, 0.06, gain=0.8),
    mix(armors[1], item_woods[1], 0.05, gain=0.85),
    mix(armors[2], pitch(beads, 1.05), 0.07, gain=0.75),
    mix(item_woods[0], armors[0], 0.08, gain=0.65),
]
write_sfx_pool("equip", "equip", equip_clips)

# forge: single strikes from workshop metal hammering 3 + blacksmithhammer + forger tail ring
wh3 = decode(sfx([f for f in os.listdir(SDIR) if f.startswith("forge__workshop_-_metal_hammering_3")][0]))
hsegs = rms_segs(wh3, thresh_db=-38, min_sil=0.18, min_len=0.18)
forge_clips = [active_trim(decode(sfx("forge__blacksmithhammer.wav")))]
for seg in hsegs[:6]:
    forge_clips.append(active_trim(seg, post=0.12))
forger = active_trim(decode(sfx("forge__forger_0.ogg")))
forge_clips.append(forger[:int(2.2 * SR)])
write_sfx_pool("forge", "forge", forge_clips, peak=0.9)

bells = [decode(sfx("bell__bell_01.ogg")), decode(sfx("bell__bell_02.ogg")), decode(sfx("bell__bell_03.ogg"))]
b1 = active_trim(bells[0], rel_db=-44)
b3 = active_trim(bells[2], rel_db=-44)
b2 = active_trim(bells[1], rel_db=-44)
write_sfx_pool("bell", "bell", [b1, b3, pitch(b1, 0.75), pitch(b3, 0.80)], max_dur=3.0)
write_sfx_pool("levelup", "levelup", [b1, b3] + chimes[:4], max_dur=3.0)

# treasure mixes
chest_a = decode(sfx("chest__chestopen.wav"))
chest_b_files = [f for f in os.listdir(SDIR) if f.startswith("chest__open_chest_0")]
chest_b = decode(sfx(chest_b_files[0]))
treasure_clips = [
    mix(chest_a, shakes[0], 0.28, gain=0.8),
    mix(chest_a, coins[3], 0.35, gain=0.85),
    mix(chest_b[:int(1.3 * SR)], coins[1], 0.40, gain=0.85),
    mix(chest_b[:int(1.3 * SR)], shakes[1], 0.30, gain=0.8),
]
write_sfx_pool("treasure", "treasure", treasure_clips, max_dur=2.5)

stone_g = active_trim(decode(sfx("stone__grind_stone.wav")))
stone_m = active_trim(decode(sfx("stone__move_boulder_0.ogg")))
write_sfx_pool("portal", "portal", [stone_g, mix(stone_g, stone_m, 0.45, gain=0.7), pitch(stone_g, 0.85)], max_dur=2.4)

# horn: 3 real horn phrases from theircoming_0 + 1 from theircoming3
h0 = decode(sfx("horn__theircoming_0.ogg"))
h3 = decode(sfx("horn__theircoming3_0.ogg"))
horn_clips = [
    h0[int(0.0 * SR):int(2.85 * SR)],
    h0[int(3.405 * SR):int(3.405 * SR + 2.85 * SR)],
    h0[int(6.825 * SR):int(6.825 * SR + 2.85 * SR)],
    pitch(h3[int(0.0 * SR):int(2.85 * SR)], 0.94),
]
write_sfx_pool("wave_horn", "wave_horn", horn_clips, max_dur=2.9)

# win: classic brass fanfare + oriental phrase with soft gong accent
fanfare = active_trim(decode(sfx("extra_00__fanfare_3.ogg")), rel_db=-42)
gong1 = active_trim(decode(sfx("gong__gong_01.ogg")))
gong2 = active_trim(decode(sfx("gong__gong_02.ogg")))
vj = decode(mus("victory_jingle.ogg"), ch=1)
# find a nice 2.75s phrase ending at local energy dip between 2.3s and 3.1s after 0.48s
vj_s = vj[int(0.48 * SR):int(0.48 * SR + 2.8 * SR)]
win_mix = mix(vj_s, gong2, 0.0, gain=0.35)
win_clips = [
    fanfare,
    mix(fanfare, gong1, 0.0, gain=0.22),
    win_mix,
]
write_sfx_pool("win", "win", win_clips, max_dur=2.95)

# lose: real dark gong decay + oriental game-over opening
lg = decode(mus("lose_gong.ogg"), ch=1)
la = decode(mus("lose_asian.mp3"), ch=1)
lose_clips = [
    lg[int(1.15 * SR):int(3.55 * SR)],
    lg[int(3.50 * SR):int(6.30 * SR)],
    la[int(0.02 * SR):int(2.90 * SR)],
]
write_sfx_pool("lose", "lose", lose_clips, max_dur=2.95)

# hurt & die from real male pain grunts
mg = decode(sfx("male_grunts__death_pain_grunts.wav"))
msegs = rms_segs(mg, thresh_db=-40, min_sil=0.20, min_len=0.15)
short_g = [s for s in msegs if 0.38 <= len(s) / SR <= 0.86]
mid_g = [s for s in msegs if 0.90 <= len(s) / SR <= 1.45]
print("male grunt short count:", len(short_g), "mid count:", len(mid_g))
hurt_clips = list(short_g[:6])
if len(hurt_clips) < 6:
    for s in mid_g:
        hurt_clips.append(s[:int(0.82 * SR)])
        if len(hurt_clips) >= 6:
            break
write_sfx_pool("hurt", "hurt", hurt_clips[:6], peak=0.85, max_dur=0.95)
write_sfx_pool("die", "die", mid_g[:5] if len(mid_g) >= 5 else msegs[-5:], peak=0.85, max_dur=1.45)


# ---------------- BGM & ambience OGG ----------------
def write_bgm_ogg(src_name, out_name, target_rms_db=-21.5, q=4):
    x = decode(mus(src_name), ch=2)
    # trim leading 0.15s DC fade only, keep musical length
    rms = float(np.sqrt(np.mean(x ** 2))) + 1e-12
    gain = (10 ** (target_rms_db / 20.0)) / rms
    pk = float(np.max(np.abs(x)) * gain)
    if pk > 0.86:
        gain *= 0.86 / pk
    x = x * gain
    x = fade_edges(x, 0.12, 0.32)
    tmp = os.path.join(TMP_WAV, out_name + ".wav")
    sf.write(tmp, x, SR, subtype="PCM_16")
    out_path = os.path.join(BGM_OUT, out_name)
    subprocess.run([FF, "-y", "-v", "error", "-i", tmp, "-ar", "44100", "-c:a", "libvorbis", "-q:a", str(q), out_path], check=True)
    os.remove(tmp)
    info = sf.info(out_path)
    print("BGM %-22s dur=%7.2fs size=%.2fMB" % (out_name, info.duration, os.path.getsize(out_path) / 1048576))


BGM_LIST = [
    ("menu_asianoriental1.ogg", "bgm_menu.ogg"),
    ("hub1_rpjian.ogg", "bgm_hub_1.ogg"),
    ("hub2_garden.ogg", "bgm_hub_2.ogg"),
    ("hub3_valley.ogg", "bgm_hub_3.ogg"),
    ("battle1_nightshift.wav", "bgm_battle_1.ogg"),
    ("battle2_whispers.ogg", "bgm_battle_2.ogg"),
    ("battle3_mystical.mp3", "bgm_battle_3.ogg"),
    ("swordtomb_oriented.ogg", "bgm_swordtomb.ogg"),
    ("crypt_somber.ogg", "bgm_crypt.ogg"),
    ("boss1_final.ogg", "bgm_boss_1.ogg"),
    ("boss2_koto.mp3", "bgm_boss_2.ogg"),
]
for src, out in BGM_LIST:
    write_bgm_ogg(src, out)


def make_seamless(x, cross_s=2.5):
    # crossfade tail into head -> continuous loop of length len - cross
    c = int(cross_s * SR)
    body = x[:-c]
    tail = x[-c:]
    head = x[:c]
    t = np.linspace(0, math.pi, c)
    if x.ndim == 2:
        t = t[:, None]
    blended = tail * (0.5 + 0.5 * np.cos(t)) + head * (0.5 - 0.5 * np.cos(t))
    out = body.copy()
    out[:c] = blended
    return out


# amb_hub: mountain wind + mirrored tiled water stream
wind_st = decode(sfx("amb_wind__windy_ambiance_0.ogg"), ch=2)
wind_seg = wind_st[int(12 * SR):int(54 * SR)].copy()
water_m = decode(sfx("amb_water__water_flowing.ogg"), ch=1)
w_unit = np.concatenate([water_m, water_m[::-1]])
reps = int(math.ceil(len(wind_seg) / len(w_unit))) + 1
wt = np.tile(w_unit, reps)[:len(wind_seg)]
water_st = np.column_stack([wt, np.roll(wt, int(0.37 * SR))])
# equalize wind RMS vs water RMS
w_rms = np.sqrt(np.mean(wind_seg ** 2)) + 1e-12
wa_rms = np.sqrt(np.mean(water_st ** 2)) + 1e-12
wind_norm = wind_seg / w_rms
water_norm = water_st / wa_rms
hub_amb = wind_norm * 1.0 + water_norm * 0.55
hub_amb = make_seamless(hub_amb, 3.0)
r = np.sqrt(np.mean(hub_amb ** 2)) + 1e-12
hub_amb *= (10 ** (-22.5 / 20.0)) / r
tmp = os.path.join(TMP_WAV, "amb_hub.wav")
sf.write(tmp, hub_amb, SR, subtype="PCM_16")
subprocess.run([FF, "-y", "-v", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "3", os.path.join(BGM_OUT, "amb_hub.ogg")], check=True)
os.remove(tmp)
print("amb_hub.ogg seamless dur=%.2fs" % (len(hub_amb) / SR))

# amb_dungeon: FFT low-pass cavern wind (natural wind recording darkened to subterranean cave wind)
cave_src = wind_st[int(60 * SR):int(96 * SR)].mean(axis=1)
freqs = np.fft.rfftfreq(len(cave_src), d=1.0 / SR)
H_low = 1.0 / np.sqrt(1.0 + (freqs / 170.0) ** 6)
H_mid = 1.0 / np.sqrt(1.0 + (freqs / 520.0) ** 6) * (freqs / (freqs + 110.0))
spec = np.fft.rfft(cave_src)
cave_low = np.fft.irfft(spec * H_low, n=len(cave_src))
cave_mid = np.fft.irfft(spec * H_mid, n=len(cave_src))
cave_mix = cave_low / (np.sqrt(np.mean(cave_low ** 2)) + 1e-12) + 0.32 * cave_mid / (np.sqrt(np.mean(cave_mid ** 2)) + 1e-12)
cave_st = np.column_stack([cave_mix, np.roll(cave_mix, int(0.021 * SR))])
cave_st = make_seamless(cave_st, 3.0)
r = np.sqrt(np.mean(cave_st ** 2)) + 1e-12
cave_st *= (10 ** (-23.5 / 20.0)) / r
tmp = os.path.join(TMP_WAV, "amb_dungeon.wav")
sf.write(tmp, cave_st, SR, subtype="PCM_16")
subprocess.run([FF, "-y", "-v", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "3", os.path.join(BGM_OUT, "amb_dungeon.ogg")], check=True)
os.remove(tmp)
print("amb_dungeon.ogg seamless dur=%.2fs" % (len(cave_st) / SR))

# bird chirps (6 short clips, mono WAV in bgm dir)
bird_files = []
b_a = active_trim(decode(sfx("bird__bird.wav")))
b_b = active_trim(decode(sfx("bird__bird2.wav")))
bc_all = decode(sfx([f for f in os.listdir(SDIR) if f.startswith("bird_chirp__")][0]))
bc_segs = rms_segs(bc_all, thresh_db=-38, min_sil=0.15, min_len=0.18)
raw_birds = [b_a, b_b] + bc_segs[:4]
for i, b in enumerate(raw_birds[:6]):
    y = active_trim(b, rel_db=-34)
    y = fade_edges(y * (0.55 / (float(np.max(np.abs(y))) + 1e-12)), 0.006, 0.06)
    fn = "bird_%d.wav" % (i + 1)
    sf.write(os.path.join(BGM_OUT, fn), y, SR, subtype="PCM_16")
    bird_files.append(fn)
print("bird chirp files:", len(bird_files))

meta = {"pools": pools, "stats": sfx_stats, "birds": bird_files}
with open(r"E:\GODOT\temp\p7_sfx_pools.json", "w", encoding="utf-8") as fp:
    json.dump(meta, fp, ensure_ascii=False, indent=2)

print("\n=== SFX POOL SUMMARY ===")
for k, v in sfx_stats.items():
    print("  %-14s files=%d dur=%.2f..%.2fs" % (k, v[0], v[1], v[2]))
print("TOTAL new p7 wav files:", sum(v[0] for v in sfx_stats.values()))
