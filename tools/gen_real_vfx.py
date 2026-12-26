# -*- coding: utf-8 -*-
"""Hovl 风格 · 写实 ARPG 特效贴图（20 张，1024×1024 RGBA，纯 Pillow 程序绘制，原创）

对应「RPG VFX Bundle」（Hovl Studio，Unity 付费资源）的写实加色粒子观感：
白热核心 + 柔光晕 + 长条星芒 + 火花流 + 体积烟团 + 闪电/火焰/光柱/符文环。
设计为加色混合（BLEND_MODE_ADD）：RGB 即光色、A 即光强，暗部透明无黑底。
输出到 assets/vfx/real/：
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter

import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_vfx_pack import SIZE, smooth, lerp3, cl8, rgba, new, radial_fn, make_noise  # noqa: E402

OUT = r"E:\GODOT\InkImmortal\assets\vfx\real"
os.makedirs(OUT, exist_ok=True)
RND = random.Random(2026122702)

WHITE = (1.0, 1.0, 1.0)
GOLD_HOT = (1.0, 0.97, 0.84)
GOLD_MID = (1.0, 0.74, 0.30)
GOLD_LOW = (0.92, 0.42, 0.08)
CYAN_HOT = (0.96, 1.0, 1.0)
CYAN_MID = (0.42, 0.86, 1.0)
CYAN_LOW = (0.10, 0.42, 0.85)
BLUE_HOT = (0.95, 0.98, 1.0)
BLUE_MID = (0.48, 0.70, 1.0)
BLUE_LOW = (0.14, 0.28, 0.85)
FIRE_HOT = (1.0, 0.98, 0.82)
FIRE_MID = (1.0, 0.62, 0.18)
FIRE_LOW = (0.86, 0.20, 0.05)
VIO_HOT = (0.98, 0.94, 1.0)
VIO_MID = (0.62, 0.42, 1.0)
VIO_LOW = (0.28, 0.12, 0.72)


def save(img, name):
    img = img.convert("RGBA")
    img.save(os.path.join(OUT, name))
    print("saved", name, img.size, flush=True)


def add_layer(base, layer):
    """加色合成（模拟游戏里 ADD 混合观感，供制作期叠加细节用）。"""
    import PIL.ImageChops as IC
    return IC.add(base, layer)


def glow(name, hot, mid, low, power=2.4, core=0.18, res=360):
    def fn(nx, ny, rx, phi):
        if rx > 1.0:
            return None
        c = lerp3(low, mid, smooth(0.95, 0.40, rx))
        c = lerp3(c, hot, smooth(0.42, core * 0.5, rx))
        a = max(0.0, 1.0 - rx) ** power
        return (c[0], c[1], c[2], a)
    img = radial_fn(res, fn)
    halo = img.filter(ImageFilter.GaussianBlur(6))
    save(Image.alpha_composite(halo, img), name)


def star_flare(name, mid, low, spikes=((0.0, 1.0, 0.012), (90.0, 0.86, 0.016), (45.0, 0.5, 0.03), (135.0, 0.5, 0.03))):
    def fn(nx, ny, rx, phi):
        if rx > 1.0:
            return None
        core = max(0.0, 1.0 - rx / 0.22) ** 2.2
        a = core
        for ang_deg, L, w in spikes:
            ang = math.radians(ang_deg)
            u = nx * math.cos(ang) + ny * math.sin(ang)
            v = -nx * math.sin(ang) + ny * math.cos(ang)
            s = max(0.0, 1.0 - abs(u) / L) ** 3.0 * max(0.0, 1.0 - abs(v) / (w * (1.0 - 0.55 * min(1.0, abs(u) / L)))) ** 1.1
            a = max(a, s)
        a = max(a, max(0.0, 1.0 - rx) ** 4.0 * 0.28)
        c = lerp3(low, mid, smooth(0.9, 0.25, rx))
        c = lerp3(c, WHITE, smooth(0.35, 0.05, rx))
        return (c[0], c[1], c[2], min(1.0, a))
    img = radial_fn(420, fn)
    save(Image.alpha_composite(img.filter(ImageFilter.GaussianBlur(5)), img), name)


def shock_ring(name, mid, low, r0=0.74, r1=0.84, thick=False, res=420):
    nf = make_noise(220, 2)

    def fn(nx, ny, rx, phi):
        if rx > 1.0:
            return None
        mid_r = (r0 + r1) * 0.5
        half = (r1 - r0) * 0.5
        d = abs(rx - mid_r) / half
        if d >= 1.0:
            haze = 0.0
        else:
            haze = (1.0 - d) ** (1.3 if thick else 2.0)
        if thick:
            k = int((phi + math.pi) / math.tau * 219) % 220
            haze *= 0.72 + 0.28 * nf[k]
        a = haze + max(0.0, 1.0 - rx / mid_r) ** 3.0 * 0.16
        if a <= 0.003:
            return None
        c = lerp3(low, mid, smooth(0.2, 0.8, haze))
        c = lerp3(c, WHITE, smooth(0.78, 1.0, haze))
        return (c[0], c[1], c[2], min(1.0, a))
    img = radial_fn(res, fn)
    save(Image.alpha_composite(img.filter(ImageFilter.GaussianBlur(6)), img), name)


def slash_trail(name, hot, mid, low, half=56.0, R=650.0, T=150.0):
    """加色刀光拖尾：只有亮边与柔光，无黑体（适合 ADD）。"""
    img = new()
    px = img.load()
    cy = SIZE * 0.87
    cx = SIZE * 0.5
    half_r = math.radians(half)
    for y in range(max(0, int(cy - R - 4)), min(SIZE - 1, int(cy - (R - T) * math.cos(min(half_r, 1.57)) + 6)) + 1):
        for x in range(max(0, int(cx - R - 4)), min(SIZE - 1, int(cx + R + 4)) + 1):
            dx = x - cx
            dy = cy - y
            phi = math.atan2(dx, dy)
            if phi < -half_r or phi > half_r:
                continue
            r = math.sqrt(dx * dx + dy * dy)
            if r > R or r < R - T:
                continue
            u = phi / half_r
            shape = math.cos(u * math.pi * 0.5) ** 1.3
            th = T * shape
            if th < 1.0:
                continue
            v = (r - (R - th)) / th            # 0 内缘 → 1 外缘亮边
            if v < 0.0 or v > 1.0:
                continue
            a = smooth(0.15, 1.0, v) ** 2.4
            edge = R - r
            if edge < 2.0:
                a *= max(0.0, edge / 2.0)
            if a <= 0.004:
                continue
            c = lerp3(low, mid, smooth(0.35, 0.85, v))
            c = lerp3(c, hot, smooth(0.86, 0.995, v))
            px[x, y] = (cl8(c[0]), cl8(c[1]), cl8(c[2]), cl8(a))
    save(Image.alpha_composite(img.filter(ImageFilter.GaussianBlur(7)), img), name)


def spark_burst(name, mid, low, n=150, inner=18.0, outer=500.0, width=(3.5, 10.0)):
    img = new()
    d = ImageDraw.Draw(img)
    c = SIZE * 0.5
    for i in range(n):
        ang = RND.uniform(0, math.tau)
        r0 = RND.uniform(inner, 90.0)
        L = RND.uniform(0.25, 1.0) ** 1.6 * outer
        w = RND.uniform(*width)
        ca, sa = math.cos(ang), math.sin(ang)
        p0 = (c + ca * r0, c + sa * r0)
        p1 = (c + ca * (r0 + L), c + sa * (r0 + L))
        nx, ny = -sa, ca
        col = lerp3(mid, low, RND.random())
        d.polygon([(p0[0] + nx * w, p0[1] + ny * w), p1, (p0[0] - nx * w, p0[1] - ny * w)], fill=rgba(col, RND.uniform(0.4, 0.85)))
        d.line([p0, p1], fill=rgba(WHITE, RND.uniform(0.5, 0.95)), width=max(2, int(w * 0.3)))
        s = w * RND.uniform(1.0, 1.9)
        d.ellipse([p1[0] - s, p1[1] - s, p1[0] + s, p1[1] + s], fill=rgba(WHITE, 0.95))
    img = Image.alpha_composite(img.filter(ImageFilter.GaussianBlur(5)), img)
    save(img, name)


def spark_dots(name, mid, low, n=180):
    img = new()
    d = ImageDraw.Draw(img)
    for i in range(n):
        x = RND.uniform(30, SIZE - 30)
        y = RND.uniform(30, SIZE - 30)
        s = RND.uniform(2.5, 11.0) * (0.6 + 0.6 * RND.random())
        col = lerp3(mid, low, RND.random())
        d.ellipse([x - s * 2.2, y - s * 2.2, x + s * 2.2, y + s * 2.2], fill=rgba(col, 0.35))
        d.ellipse([x - s, y - s, x + s, y + s], fill=rgba(WHITE, 0.95))
    img = Image.alpha_composite(img.filter(ImageFilter.GaussianBlur(6)), img)
    save(img, name)


def energy_orb(name, hot, mid, low, res=380, rays=26):
    nf = make_noise(96, 2)

    def fn(nx, ny, rx, phi):
        if rx > 1.0:
            return None
        k = int((phi + math.pi) / math.tau * 95) % 96
        wob = 0.86 + 0.14 * nf[k]
        rr = rx / wob
        if rr > 1.0:
            return None
        c = lerp3(low, mid, smooth(0.95, 0.45, rr))
        c = lerp3(c, hot, smooth(0.5, 0.12, rr))
        c = lerp3(c, WHITE, smooth(0.16, 0.02, rr))
        ring = smooth(0.52, 0.60, rr) * (1.0 - smooth(0.66, 0.76, rr)) * 0.45
        a = max(max(0.0, 1.0 - rr) ** 1.8, ring) + max(0.0, 1.0 - rr / 0.3) ** 3.0 * 0.5
        return (c[0], c[1], c[2], min(1.0, a))
    img = radial_fn(res, fn)
    # 日冕细丝
    ov = new()
    d = ImageDraw.Draw(ov)
    c = SIZE * 0.5
    for i in range(rays):
        ang = i * math.tau / rays + RND.uniform(-0.08, 0.08)
        r0 = RND.uniform(120, 190)
        L = RND.uniform(60, 240)
        w = RND.uniform(2.0, 6.5)
        p0 = (c + math.cos(ang) * r0, c + math.sin(ang) * r0)
        p1 = (c + math.cos(ang) * (r0 + L), c + math.sin(ang) * (r0 + L))
        d.line([p0, p1], fill=rgba(mid, RND.uniform(0.3, 0.6)), width=int(w))
        d.line([p0, p1], fill=rgba(hot, RND.uniform(0.4, 0.75)), width=max(1, int(w * 0.4)))
    img = Image.alpha_composite(img, ov.filter(ImageFilter.GaussianBlur(3)))
    save(Image.alpha_composite(img.filter(ImageFilter.GaussianBlur(8)), img), name)


def lightning_bolt(name, hot, mid, low, seed=0, branches=6, vertical=True):
    rnd = random.Random(seed)
    img = new()
    glow = new()
    d = ImageDraw.Draw(glow)
    c = SIZE * 0.5
    for b in range(2):
        pts = []
        x = c + rnd.uniform(-40, 40)
        y = 20.0
        while y < SIZE - 20:
            pts.append((x, y))
            y += rnd.uniform(30, 62)
            x += rnd.uniform(-52, 52)
            x = max(80, min(SIZE - 80, x))
        pts.append((x, SIZE - 20))
        # 主雷：外晕 + 中芯 + 白芯
        d.line(pts, fill=rgba(low, 0.85), width=34, joint="curve")
        d.line(pts, fill=rgba(mid, 0.9), width=14, joint="curve")
        d.line(pts, fill=rgba(hot, 0.98), width=4, joint="curve")
        for k in range(branches):
            i0 = rnd.randint(2, len(pts) - 3)
            bx, by = pts[i0]
            bpts = [(bx, by)]
            ang = rnd.uniform(0.3, 1.2) * (1 if rnd.random() < 0.5 else -1)
            for s in range(rnd.randint(3, 7)):
                bx += math.cos(ang) * rnd.uniform(24, 52) + rnd.uniform(-18, 18)
                by += math.sin(ang) * rnd.uniform(24, 52)
                bpts.append((bx, by))
            d.line(bpts, fill=rgba(mid, 0.85), width=7, joint="curve")
            d.line(bpts, fill=rgba(hot, 0.95), width=2, joint="curve")
    img = Image.alpha_composite(glow.filter(ImageFilter.GaussianBlur(20)), glow.filter(ImageFilter.GaussianBlur(5)))
    img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(1.0)))
    save(img, name)


def fire_burst(name, n=46, seed=0):
    rnd = random.Random(seed)
    img = new()
    c = SIZE * 0.5
    layers = [(FIRE_LOW, 0, 0.42, 1.25, 30), (FIRE_MID, 1, 0.28, 0.98, 24), (FIRE_HOT, 2, 0.16, 0.70, 16), (WHITE, 3, 0.07, 0.42, 8)]
    for col, li, rad_s, h_s, cnt in layers:
        layer = new()
        d = ImageDraw.Draw(layer)
        for i in range(cnt):
            ang = rnd.uniform(0, math.tau) if li < 2 else rnd.uniform(0, math.tau)
            rr = rnd.uniform(0, 120) * rad_s
            H = rnd.uniform(260, 520) * h_s
            Wd = rnd.uniform(70, 150) * rad_s
            bx = c + math.cos(ang) * rr
            by = c + math.sin(ang) * rr * 0.55 + H * 0.30
            # 火舌：下圆上尖、带 S 形扭动
            pts_l, pts_r = [], []
            twist = rnd.uniform(-90, 90)
            for k in range(21):
                t = k / 20.0
                w = Wd * (math.sin(t * math.pi) ** 0.8) * (1.0 - t * 0.72)
                ox = math.sin(t * 4.0) * twist * t
                yy = by - t * H
                pts_l.append((bx + ox - w, yy))
                pts_r.append((bx + ox + w, yy))
            d.polygon(pts_l + pts_r[::-1], fill=rgba(col, 0.5 if li < 2 else 0.62))
        blur = 26 if li == 0 else (16 if li == 1 else (9 if li == 2 else 5))
        layer = layer.filter(ImageFilter.GaussianBlur(blur))
        img = Image.alpha_composite(img, layer)
    # 火星
    ov = new()
    d = ImageDraw.Draw(ov)
    for i in range(140):
        ang = rnd.uniform(-math.pi, 0)
        rr = rnd.uniform(80, 480)
        s = rnd.uniform(1.5, 5.5)
        x, y = c + math.cos(ang) * rr, c + 180 + math.sin(ang) * rr * 0.9
        d.ellipse([x - s, y - s, x + s, y + s], fill=rgba(FIRE_HOT, rnd.uniform(0.5, 0.95)))
    img = Image.alpha_composite(img, ov.filter(ImageFilter.GaussianBlur(0.8)))
    save(img, name)


def smoke_puff(name, n=40, seed=0, col=(0.62, 0.60, 0.64), hi=(0.86, 0.85, 0.88)):
    rnd = random.Random(seed)
    img = new()
    c = SIZE * 0.5
    for i in range(n):
        ang = rnd.uniform(0, math.tau)
        rr = rnd.uniform(0, 210)
        x, y = c + math.cos(ang) * rr, c + math.sin(ang) * rr * 0.85
        r = rnd.uniform(90, 230)
        layer = new()
        d = ImageDraw.Draw(layer)
        shade = lerp3(col, hi, rnd.uniform(0.0, 0.65) if y < c else rnd.uniform(0.0, 0.3))
        d.ellipse([x - r, y - r * 0.85, x + r, y + r * 0.85], fill=rgba(shade, rnd.uniform(0.16, 0.36)))
        img = Image.alpha_composite(img, layer.filter(ImageFilter.GaussianBlur(26)))
    save(img, name)


def lightning_arc(name, hot, mid, low, seed=0):
    """横向电弧（左 → 右）。"""
    rnd = random.Random(seed)
    img = new()
    d = ImageDraw.Draw(img)
    y0 = SIZE * 0.5
    for b in range(3):
        pts = [(20.0, y0 + rnd.uniform(-40, 40))]
        x = 20.0
        while x < SIZE - 20:
            x += rnd.uniform(32, 70)
            pts.append((x, y0 + rnd.uniform(-120, 120) * (0.4 + 0.6 * rnd.random())))
        pts.append((SIZE - 20.0, y0 + rnd.uniform(-40, 40)))
        d.line(pts, fill=rgba(low, 0.8), width=30, joint="curve")
        d.line(pts, fill=rgba(mid, 0.9), width=12, joint="curve")
        d.line(pts, fill=rgba(hot, 0.98), width=4, joint="curve")
    img = Image.alpha_composite(img.filter(ImageFilter.GaussianBlur(18)), img.filter(ImageFilter.GaussianBlur(5)))
    img = Image.alpha_composite(img, d._image.filter(ImageFilter.GaussianBlur(1.0)) if hasattr(d, "_image") else new())
    save(img, name)


def light_pillar(name, hot, mid, low):
    img = new()
    px = img.load()
    c = SIZE * 0.5
    for y in range(SIZE):
        t = y / (SIZE - 1.0)            # 0 顶 → 1 底
        prof = math.sin(t * math.pi) ** 0.7            # 上下收
        w = (30.0 + 110.0 * prof) * (1.15 - 0.35 * t)
        for x in range(int(c - w * 3.2), int(c + w * 3.2) + 1):
            dx = abs(x - c)
            v = dx / (w * 3.2)
            if v > 1.0:
                continue
            core = max(0.0, 1.0 - dx / max(w * 0.5, 1.0)) ** 1.5
            halo = max(0.0, 1.0 - v) ** 2.6
            a = min(1.0, core * 0.95 + halo * 0.42) * prof
            if a <= 0.004:
                continue
            col = lerp3(low, mid, smooth(0.0, 0.55, core + halo * 0.3))
            col = lerp3(col, hot, smooth(0.55, 0.95, core))
            col = lerp3(col, WHITE, smooth(0.82, 1.0, core))
            px[x, y] = (cl8(col[0]), cl8(col[1]), cl8(col[2]), cl8(a))
    base = radial_fn(220, lambda nx, ny, rx, phi: (*lerp3(mid, hot, smooth(0.7, 0.2, rx)), max(0.0, 1.0 - rx) ** 2.2))
    ba = base.split()[3].point(lambda v: int(v * 0.9))
    base.putalpha(ba)
    bi = base.resize((620, 260), Image.LANCZOS)
    img.alpha_composite(bi, (SIZE // 2 - 310, SIZE - 300))
    save(Image.alpha_composite(img.filter(ImageFilter.GaussianBlur(8)), img), name)


def rune_ring(name, mid, low, n=48):
    img = new()
    d = ImageDraw.Draw(img)
    c = SIZE * 0.5
    for r, w, a in [(430, 5, 0.55), (360, 10, 0.85), (300, 3, 0.4)]:
        d.ellipse([c - r, c - r, c + r, c + r], outline=rgba(mid, a), width=w)
    rnd = random.Random(77)
    for i in range(n):
        ang = i * math.tau / n
        r0, r1 = 320, 400
        tx, ty = -math.sin(ang), math.cos(ang)
        sx, sy = c + math.cos(ang) * 360, c + math.sin(ang) * 360
        kind = rnd.randint(0, 3)
        if kind == 0:
            d.line([c + math.cos(ang) * r0, c + math.sin(ang) * r0, c + math.cos(ang) * r1, c + math.sin(ang) * r1], fill=rgba(mid, 0.9), width=8)
        elif kind == 1:
            d.line([sx - tx * 22, sy - ty * 22, sx, sy - ty * 24], fill=rgba(mid, 0.9), width=7)
            d.line([sx + tx * 22, sy + ty * 22, sx, sy + ty * 24], fill=rgba(mid, 0.9), width=7)
        elif kind == 2:
            d.ellipse([sx - 12, sy - 12, sx + 12, sy + 12], outline=rgba(mid, 0.9), width=5)
        else:
            d.line([sx - tx * 26, sy - ty * 26, sx + tx * 26, sy + ty * 26], fill=rgba(low, 0.9), width=9)
    img = Image.alpha_composite(img.filter(ImageFilter.GaussianBlur(10)), img.filter(ImageFilter.GaussianBlur(2.0)))
    save(img, name)


def ice_shards(name, hot, mid, low, n=18, seed=0):
    rnd = random.Random(seed)
    img = new()
    c = SIZE * 0.5
    for i in range(n):
        ang = i * math.tau / n + rnd.uniform(-0.1, 0.1)
        r0 = rnd.uniform(110, 180)
        L = rnd.uniform(220, 400)
        w = rnd.uniform(26, 60)
        ca, sa = math.cos(ang), math.sin(ang)
        nx, ny = -sa, ca
        tip = (c + ca * (r0 + L), c + sa * (r0 + L))
        b = (c + ca * r0, c + sa * r0)
        p1 = (b[0] + nx * w, b[1] + ny * w)
        p2 = (b[0] - nx * w, b[1] - ny * w)
        layer = new()
        d = ImageDraw.Draw(layer)
        d.polygon([p1, tip, p2], fill=rgba(low, 0.65))
        d.polygon([(b[0] + nx * w * 0.5, b[1] + ny * w * 0.5), tip, b], fill=rgba(mid, 0.72))
        d.line([b, tip], fill=rgba(hot, 0.95), width=5)
        d.line([p1, tip, p2], fill=rgba(hot, 0.8), width=3)
        img = Image.alpha_composite(img, layer.filter(ImageFilter.GaussianBlur(14)))
        img = Image.alpha_composite(img, layer)
    save(img, name)


def ice_lotus_glow(name, hot, mid, low):
    """冰莲：八瓣玻璃质花瓣（加色）。"""
    img = new()
    c = SIZE * 0.5
    for k in range(8):
        pet = new()
        d = ImageDraw.Draw(pet)
        L, Wd = 380, 130
        pl, pr = [], []
        for i in range(25):
            t = i / 24.0
            w = Wd * (math.sin(t * math.pi) ** 0.7) * (1.0 - 0.35 * t)
            pl.append((c - w, c - 60 - t * L))
            pr.append((c + w, c - 60 - t * L))
        d.polygon(pl + pr[::-1], fill=rgba(low, 0.42))
        d.line(pl, fill=rgba(hot, 0.95), width=6, joint="curve")
        d.line(pr, fill=rgba(hot, 0.95), width=6, joint="curve")
        d.line([c, c - 90, c, c - 60 - L * 0.96], fill=rgba(mid, 0.9), width=5)
        rot = pet.rotate(k * 45.0 + 22.5, resample=Image.BICUBIC)
        img = Image.alpha_composite(img, rot)
    d = ImageDraw.Draw(img)
    for r, w, a, col in [(130, 12, 0.9, hot), (80, 8, 0.8, mid), (36, 0, 0, hot)]:
        if w > 0:
            d.ellipse([c - r, c - r, c + r, c + r], outline=rgba(col, a), width=w)
    d.ellipse([c - 36, c - 36, c + 36, c + 36], fill=rgba(hot, 0.95))
    save(Image.alpha_composite(img.filter(ImageFilter.GaussianBlur(12)), img), name)


def plasma_swirl(name, hot, mid, low, arms=3, turns=2.2):
    img = new()
    c = SIZE * 0.5
    for a in range(arms):
        base = a * math.tau / arms
        pts = []
        for i in range(160):
            t = i / 159.0
            th = base + t * turns * math.tau
            r = 40 + t * 450
            pts.append((c + math.cos(th) * r, c + math.sin(th) * r, t))
        layer = new()
        d = ImageDraw.Draw(layer)
        for i in range(len(pts) - 1):
            t = pts[i][2]
            w = max(2, int(6 + 54 * (t ** 1.6)))
            col = lerp3(mid, hot, t)
            col = lerp3(col, WHITE, smooth(0.9, 1.0, t) * 0.6)
            al = 0.9 * smooth(0.0, 0.08, t) * (1.0 - 0.82 * t)
            d.line([pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1]], fill=rgba(col, al), width=w)
        fine = ImageDraw.Draw(layer)
        fine.line([(p[0], p[1]) for p in pts], fill=rgba(WHITE, 0.85), width=4, joint="curve")
        img = Image.alpha_composite(img, layer.filter(ImageFilter.GaussianBlur(14)))
        img = Image.alpha_composite(img, layer.filter(ImageFilter.GaussianBlur(2.0)))
    save(img, name)


def impact_burst(name, hot, mid, low):
    """命中白热星爆：核 + 放射长芒 + 短针。"""
    def fn(nx, ny, rx, phi):
        if rx > 1.0:
            return None
        k = 1.0
        a = 0.0
        for j in range(12):
            ang = j * math.tau / 12 + 0.13
            u = nx * math.cos(ang) + ny * math.sin(ang)
            v = -nx * math.sin(ang) + ny * math.cos(ang)
            L = 0.95 if j % 2 == 0 else 0.55
            s = max(0.0, 1.0 - abs(u) / L) ** 5.5 * max(0.0, 1.0 - abs(v) / 0.06) ** 1.0
            a = max(a, s)
        a = max(a, max(0.0, 1.0 - rx / 0.34) ** 2.4)
        c = lerp3(low, mid, smooth(0.9, 0.45, rx))
        c = lerp3(c, hot, smooth(0.5, 0.18, rx))
        c = lerp3(c, WHITE, smooth(0.2, 0.04, rx))
        return (c[0], c[1], c[2], min(1.0, a))
    img = radial_fn(400, fn)
    save(Image.alpha_composite(img.filter(ImageFilter.GaussianBlur(6)), img), name)


def ember_cracks(name, hot, mid, low, cracks=13, seed=0):
    rnd = random.Random(seed)
    img = new()
    c = SIZE * 0.5
    d = ImageDraw.Draw(img)
    for i in range(cracks):
        ang = i * math.tau / cracks + rnd.uniform(-0.18, 0.18)
        L = rnd.uniform(320, 470)
        pts = [(c, c)]
        for s in range(12):
            t = (s + 1) / 12.0
            jit = rnd.uniform(-32, 32) * (0.4 + t)
            nx, ny = math.cos(ang), math.sin(ang)
            pts.append((c + nx * L * t - ny * jit, c + ny * L * t + nx * jit))
        d.line(pts, fill=rgba(low, 0.9), width=16, joint="curve")
        d.line(pts, fill=rgba(mid, 0.95), width=8, joint="curve")
        d.line(pts, fill=rgba(hot, 0.95), width=3, joint="curve")
    cr = radial_fn(220, lambda nx, ny, rx, phi: (*lerp3(mid, hot, smooth(0.5, 0.0, rx)), max(0.0, 1.0 - rx / 0.34) ** 2.0))
    img = Image.alpha_composite(img.filter(ImageFilter.GaussianBlur(14)), cr)
    img = Image.alpha_composite(img, d._image.filter(ImageFilter.GaussianBlur(1.5)) if hasattr(d, "_image") else new())
    # 重新画清晰芯
    d2 = ImageDraw.Draw(img)
    rnd = random.Random(seed)
    for i in range(cracks):
        ang = i * math.tau / cracks + rnd.uniform(-0.18, 0.18)
        L = rnd.uniform(320, 470)
        pts = [(c, c)]
        for s in range(12):
            t = (s + 1) / 12.0
            jit = rnd.uniform(-32, 32) * (0.4 + t)
            nx, ny = math.cos(ang), math.sin(ang)
            pts.append((c + nx * L * t - ny * jit, c + ny * L * t + nx * jit))
        d2.line(pts, fill=rgba(hot, 0.9), width=4, joint="curve")
    save(img, name)


def contact_sheet():
    names = sorted(n for n in os.listdir(OUT) if n.endswith(".png") and not n.startswith("_"))
    cols, cell = 5, 384
    rows = (len(names) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell, rows * cell), (10, 8, 16))
    for i, n in enumerate(names):
        im = Image.open(os.path.join(OUT, n)).convert("RGBA").resize((cell, cell), Image.LANCZOS)
        px = im.load()
        cellimg = Image.new("RGB", (cell, cell), (10, 8, 16))
        cp = cellimg.load()
        for y in range(cell):
            for x in range(cell):
                r, g, b, a = px[x, y]
                f = a / 255.0
                br, bg = cp[x, y][0], cp[x, y][1]
                bb = cp[x, y][2]
                cp[x, y] = (min(255, int(br + r * f)), min(255, int(bg + g * f)), min(255, int(bb + b * f)))
        sheet.paste(cellimg, ((i % cols) * cell, (i // cols) * cell))
    p = os.path.join(OUT, "_real_sheet.png")
    sheet.save(p)
    print("sheet", p, "count", len(names), flush=True)


def main():
    glow("real_glow_white.png", WHITE, (0.92, 0.94, 1.0), (0.35, 0.40, 0.62))
    glow("real_glow_gold.png", GOLD_HOT, GOLD_MID, GOLD_LOW)
    glow("real_glow_cyan.png", CYAN_HOT, CYAN_MID, CYAN_LOW)
    glow("real_glow_violet.png", VIO_HOT, VIO_MID, VIO_LOW)
    star_flare("real_star_flare.png", GOLD_MID, GOLD_LOW)
    star_flare("real_star_flare_cyan.png", CYAN_MID, CYAN_LOW,
               spikes=((0.0, 0.92, 0.014), (90.0, 0.80, 0.018), (45.0, 0.55, 0.028), (135.0, 0.55, 0.028)))
    shock_ring("real_shock_ring.png", CYAN_MID, CYAN_LOW, 0.80, 0.86, False)
    shock_ring("real_shock_ring_thick.png", GOLD_MID, GOLD_LOW, 0.68, 0.90, True)
    slash_trail("real_slash_trail.png", GOLD_HOT, GOLD_MID, GOLD_LOW)
    slash_trail("real_slash_trail_cyan.png", CYAN_HOT, CYAN_MID, CYAN_LOW, half=48.0, T=110.0)
    spark_burst("real_spark_burst.png", GOLD_MID, GOLD_LOW)
    spark_burst("real_spark_burst_cyan.png", CYAN_MID, CYAN_LOW, n=120)
    spark_dots("real_spark_dots.png", GOLD_MID, GOLD_LOW)
    energy_orb("real_energy_orb.png", CYAN_HOT, CYAN_MID, CYAN_LOW)
    energy_orb("real_energy_orb_fire.png", FIRE_HOT, FIRE_MID, FIRE_LOW)
    lightning_bolt("real_lightning_bolt.png", BLUE_HOT, BLUE_MID, BLUE_LOW, seed=5)
    lightning_arc("real_lightning_arc.png", BLUE_HOT, BLUE_MID, BLUE_LOW, seed=9)
    fire_burst("real_fire_burst.png", seed=3)
    smoke_puff("real_smoke_puff.png", seed=4)
    light_pillar("real_light_pillar.png", GOLD_HOT, GOLD_MID, GOLD_LOW)
    rune_ring("real_rune_ring.png", CYAN_MID, CYAN_LOW)
    ice_shards("real_ice_shards.png", CYAN_HOT, CYAN_MID, CYAN_LOW, seed=6)
    ice_lotus_glow("real_ice_lotus.png", CYAN_HOT, CYAN_MID, CYAN_LOW)
    plasma_swirl("real_plasma_swirl.png", VIO_HOT, VIO_MID, VIO_LOW)
    impact_burst("real_impact_burst.png", GOLD_HOT, GOLD_MID, GOLD_LOW)
    ember_cracks("real_ember_cracks.png", FIRE_HOT, FIRE_MID, FIRE_LOW, seed=8)
    contact_sheet()


if __name__ == "__main__":
    main()