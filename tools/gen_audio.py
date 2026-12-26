"""Synthesize all InkImmortal sound effects (pure stdlib, no samples needed).

Outputs 16-bit mono WAV files into E:/GODOT/InkImmortal/assets/audio:
  sfx_slash  sfx_hit  sfx_thunder  sfx_sword_ring  sfx_sword_hit  sfx_dash  sfx_hurt  sfx_die
  sfx_pickup  sfx_levelup  sfx_card  sfx_boss_roar  sfx_boss_slam  sfx_win  sfx_lose  sfx_ui
  sfx_wave  sfx_thunder_ready
Run: python tools/gen_audio.py
"""
import math
import os
import random
import struct
import wave

ROOT = "E:/GODOT/InkImmortal"
OUT = os.path.join(ROOT, "assets", "audio")
os.makedirs(OUT, exist_ok=True)
SR = 22050
random.seed(7)


def write_wav(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    norm = min(1.0, 0.92 / peak)
    p = os.path.join(OUT, name + ".wav")
    with wave.open(p, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s * norm)) * 32000)) for s in samples))
    print("WAV", name, len(samples), "samples", round(len(samples) / SR, 2), "s")


def env(i, n, a=0.02, d=0.9, curve=1.5):
    t = i / float(SR)
    total = n / float(SR)
    att = min(1.0, t / max(a, 1e-4))
    dec = max(0.0, 1.0 - t / total) ** curve
    return att * dec


def sine(freq, dur, amp=1.0, a=0.005, d=1.5, freq_end=None):
    n = int(dur * SR)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / float(SR)
        f = freq if freq_end is None else freq + (freq_end - freq) * (i / n)
        ph += 2 * math.pi * f / SR
        out.append(math.sin(ph) * amp * env(i, n, a, d))
    return out


def noise(dur, amp=1.0, lp=0.2, a=0.002, d=1.8, hp=0.0):
    n = int(dur * SR)
    out = []
    prev = 0.0
    hp_prev = 0.0
    for i in range(n):
        r = random.uniform(-1, 1)
        prev = prev + lp * (r - prev)
        s = prev
        if hp > 0.0:
            hp_prev = hp_prev + hp * (s - hp_prev)
            s = s - hp_prev
        out.append(s * amp * env(i, n, a, d))
    return out


def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, s in enumerate(t):
            out[i] += s
    return out


def delay(track, sec, gain=0.6):
    d = int(sec * SR)
    return [0.0] * d + [s * gain for s in track]


def pluck(freq, dur, amp=1.0, damping=0.996, bright=0.5):
    """Karplus-Strong plucked string (guzheng-ish)."""
    n = int(SR / freq)
    buf = [random.uniform(-1, 1) for _ in range(n)]
    out = []
    total = int(dur * SR)
    idx = 0
    for i in range(total):
        v = buf[idx]
        nxt = buf[(idx + 1) % n]
        buf[idx] = (v + nxt) * 0.5 * damping
        out.append(v * amp * max(0.0, 1.0 - i / total) ** 0.8)
        idx = (idx + 1) % n
    lp = 0.0
    for i in range(len(out)):
        lp += (out[i] - lp) * (0.25 + bright * 0.65)
        out[i] = lp
    return out


def seq(notes, step, amp=1.0, overlap=1.0, **kw):
    """Arrange (freq, dur, gain) notes sequentially with optional overlap tails."""
    n = int(step * len(notes) * SR) + int(SR * 1.2)
    out = [0.0] * n
    for i, (f, d, g) in enumerate(notes):
        if f <= 0:
            continue
        s = pluck(f, d, amp * g, **kw)
        start = int(i * step * SR)
        for j, v in enumerate(s):
            if start + j < n:
                out[start + j] += v
    return out


def main():
    # sword qi swish
    write_wav("sfx_slash", mix(noise(0.18, 0.8, lp=0.55, a=0.01, d=2.2, hp=0.62), sine(1500, 0.14, 0.12, 0.01, 2.0, 700)))
    # light hit
    write_wav("sfx_hit", mix(noise(0.09, 0.7, lp=0.35, a=0.001, d=2.6, hp=0.3), sine(140, 0.1, 0.5, 0.001, 2.4, 70)))
    # thunder crack + rumble
    tb = mix(noise(0.5, 1.0, lp=0.85, a=0.001, d=2.4, hp=0.55), sine(70, 0.9, 0.7, 0.002, 1.4, 38))
    write_wav("sfx_thunder", mix(tb, delay(noise(0.35, 0.45, lp=0.4, a=0.002, d=2.0), 0.07, 0.8), delay(sine(180, 0.2, 0.2, 0.001, 3.0, 50), 0.02, 0.7)))
    # thunder ready chime
    write_wav("sfx_thunder_ready", mix(pluck(880, 0.3, 0.5), delay(pluck(1320, 0.35, 0.4), 0.06)))
    # sword formation conjure (metallic shimmer)
    notes = [(784, 0.5, 0.7), (1046, 0.5, 0.6), (1318, 0.6, 0.55), (1568, 0.7, 0.5), (2093, 0.7, 0.4)]
    write_wav("sfx_sword_ring", mix(seq(notes, 0.055, 0.8, damping=0.994, bright=0.8), noise(0.35, 0.25, lp=0.9, a=0.03, d=1.6, hp=0.6)))
    # flying sword slash tick
    write_wav("sfx_sword_hit", mix(noise(0.08, 0.6, lp=0.8, a=0.001, d=2.4, hp=0.55), sine(1900, 0.08, 0.3, 0.001, 2.6, 900)))
    # wind dash
    write_wav("sfx_dash", mix(noise(0.32, 0.9, lp=0.4, a=0.02, d=1.6, hp=0.42), sine(320, 0.28, 0.18, 0.03, 1.6, 620)))
    # hero hurt
    write_wav("sfx_hurt", mix(sine(190, 0.22, 0.8, 0.002, 2.0, 90), noise(0.16, 0.4, lp=0.3, a=0.001, d=2.2, hp=0.2)))
    # enemy ink poof
    write_wav("sfx_die", mix(sine(420, 0.22, 0.5, 0.002, 2.0, 120), noise(0.24, 0.55, lp=0.25, a=0.004, d=1.8, hp=0.05)))
    # xp orb pickup
    write_wav("sfx_pickup", mix(sine(1320, 0.1, 0.5, 0.002, 2.4), sine(1980, 0.12, 0.25, 0.002, 2.8)))
    # level up guzheng arpeggio
    lvl = [(523, 1.1, 0.8), (659, 1.1, 0.7), (784, 1.1, 0.7), (1046, 1.4, 0.85), (1318, 1.6, 0.6)]
    write_wav("sfx_levelup", mix(seq(lvl, 0.085, 0.9, damping=0.997, bright=0.65), delay(sine(523, 0.9, 0.12, 0.03, 1.4), 0.0, 0.7)))
    # card flick
    write_wav("sfx_card", noise(0.09, 0.7, lp=0.75, a=0.003, d=2.4, hp=0.62))
    # boss roar
    n = int(0.85 * SR)
    roar = []
    ph = 0.0
    lp = 0.0
    for i in range(n):
        t = i / float(SR)
        f = 62 + 14 * math.sin(t * 23.0) - 18 * (t / 0.85)
        ph += 2 * math.pi * f / SR
        raw = math.sin(ph) + 0.5 * math.sin(ph * 2.02) + 0.3 * math.sin(ph * 3.1)
        lp += (raw + random.uniform(-0.5, 0.5) - lp) * 0.22
        roar.append(lp * env(i, n, 0.06, 1.3))
    write_wav("sfx_boss_roar", roar)
    # boss slam
    write_wav("sfx_boss_slam", mix(sine(58, 0.7, 1.0, 0.002, 1.8, 30), noise(0.5, 0.9, lp=0.22, a=0.002, d=2.0, hp=0.05)))
    # victory melody
    win = [(523, 1.4, 0.8), (587, 1.2, 0.6), (659, 1.2, 0.65), (784, 1.4, 0.7), (880, 1.4, 0.55),
           (1046, 2.0, 0.9), (880, 1.3, 0.5), (1046, 2.4, 0.7)]
    write_wav("sfx_win", seq(win, 0.17, 0.85, damping=0.997, bright=0.6))
    # defeat drone
    lose = []
    for i in range(int(1.5 * SR)):
        t = i / float(SR)
        f = 196 - 70 * (t / 1.5)
        s = math.sin(2 * math.pi * f * t) * max(0.0, 1 - t / 1.5) ** 1.2
        s += 0.3 * math.sin(2 * math.pi * f * 0.5 * t) * max(0.0, 1 - t / 1.5)
        lose.append(s * (0.5 + 0.5 * math.sin(t * 9.0)) * 0.6)
    write_wav("sfx_lose", lose)
    # ui click
    write_wav("sfx_ui", mix(sine(740, 0.06, 0.5, 0.001, 2.6), sine(1110, 0.07, 0.25, 0.001, 2.8)))
    # wave gong
    gong = []
    for i in range(int(1.1 * SR)):
        t = i / float(SR)
        f = 98
        s = math.sin(2 * math.pi * f * t) + 0.5 * math.sin(2 * math.pi * f * 2.01 * t) + 0.25 * math.sin(2 * math.pi * f * 2.98 * t)
        gong.append(s * math.exp(-t * 3.0) * (0.7 + 0.3 * math.sin(t * 40.0)))
    write_wav("sfx_wave", mix(gong, noise(0.15, 0.5, lp=0.4, a=0.001, d=2.0)))
    print("AUDIO_DONE")


if __name__ == "__main__":
    main()
