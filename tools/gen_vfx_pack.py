# -*- coding: utf-8 -*-
"""墨仙途 · VFX 贴图大包（50 张，1024×1024 RGBA，纯 Pillow 程序化绘制，原创无版权素材）

三组各 50 张，输出到 assets/vfx/pack/：
  slash_*  刀光 / 剑斩（20 张）  —— 弧斩、交叉斩、回旋环、螺旋、龙弧、羽斩、落英、枪芒、三叉芒
  magic_*  魔法 / 法术（19 张）  —— 八卦阵、六芒阵、太极印、符箓、冰莲、火旋、毒瘴、鬼火、星雨、万剑阵、
                                   灵球、月轮、雾帘、落花阵、雷暴、墨涡
  melee_*  近战 / 打击（11 张）  —— 拳劲、冲击环、掌印、地裂、尘烟、冲击波、星爆、腿影、招架火星、弹反闪、重墨溅

用法：python tools/gen_vfx_pack.py   （需要 $env:PYTHONPATH='E:\GODOT\pylibs' 的 Pillow）
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
OUT = r"E:\GODOT\InkImmortal\assets\vfx\pack"
os.makedirs(OUT, exist_ok=True)
RND = random.Random(20261227)


# ------------------------------------------------------------------ 基础工具
def smooth(a, b, x):
    if a == b:
        return 0.0 if x < a else 1.0
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3.0 - 2.0 * t)


def lerp3(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


def cl8(v):
    return max(0, min(255, int(v * 255.0 + 0.5)))


def rgba(c, a=1.0):
    return (cl8(c[0]), cl8(c[1]), cl8(c[2]), cl8(a))


def new(size=SIZE):
    return Image.new("RGBA", (size, size), (0, 0, 0, 0))


def make_noise(n, passes=2):
    arr = [RND.random() for _ in range(n)]
    for _ in range(passes):
        arr = [(arr[i - 1] + arr[i] * 2.0 + arr[(i + 1) % n]) * 0.25 for i in range(n)]
    return arr


def save(img, name):
    img = img.convert("RGBA")
    img.save(os.path.join(OUT, name))
    print("saved", name, img.size, flush=True)


def glow_under(img, blur_r=10, gain=1.0):
    halo = img.filter(ImageFilter.GaussianBlur(blur_r))
    if gain != 1.0:
        r, g, b, a = halo.split()
        a = a.point(lambda v: min(255, int(v * gain)))
        halo = Image.merge("RGBA", (r, g, b, a))
    return Image.alpha_composite(halo, img)


# ------------------------------------------------------------------ 配色
PAL_GOLD = {"body": (0.10, 0.07, 0.05), "mid": (0.86, 0.60, 0.20), "rim": (1.00, 0.84, 0.42), "core": (1.00, 0.97, 0.86)}
PAL_CYAN = {"body": (0.04, 0.10, 0.17), "mid": (0.26, 0.70, 0.95), "rim": (0.68, 0.94, 1.00), "core": (0.95, 1.00, 1.00)}
PAL_FLAME = {"body": (0.16, 0.05, 0.04), "mid": (0.95, 0.45, 0.16), "rim": (1.00, 0.80, 0.36), "core": (1.00, 0.97, 0.82)}
PAL_INK = {"body": (0.10, 0.09, 0.10), "mid": (0.32, 0.28, 0.26), "rim": (0.92, 0.74, 0.38), "core": (1.00, 0.92, 0.70)}
PAL_CRIMSON = {"body": (0.14, 0.02, 0.03), "mid": (0.86, 0.16, 0.12), "rim": (1.00, 0.52, 0.34), "core": (1.00, 0.93, 0.82)}
PAL_BLOOD = {"body": (0.10, 0.01, 0.04), "mid": (0.62, 0.08, 0.14), "rim": (1.00, 0.30, 0.32), "core": (1.00, 0.86, 0.80)}
PAL_VIOLET = {"body": (0.08, 0.03, 0.16), "mid": (0.48, 0.26, 0.92), "rim": (0.80, 0.66, 1.00), "core": (0.97, 0.94, 1.00)}
PAL_THUNDER = {"body": (0.06, 0.08, 0.16), "mid": (0.36, 0.58, 0.98), "rim": (0.78, 0.90, 1.00), "core": (1.00, 1.00, 1.00)}
PAL_FROST = {"body": (0.05, 0.11, 0.18), "mid": (0.42, 0.74, 0.94), "rim": (0.80, 0.95, 1.00), "core": (0.98, 1.00, 1.00)}
PAL_JADE = {"body": (0.03, 0.13, 0.09), "mid": (0.16, 0.72, 0.52), "rim": (0.58, 0.98, 0.78), "core": (0.93, 1.00, 0.95)}
PAL_EMBER = {"body": (0.14, 0.04, 0.03), "mid": (0.90, 0.34, 0.12), "rim": (1.00, 0.68, 0.28), "core": (1.00, 0.94, 0.74)}
PAL_WIND = {"body": (0.09, 0.13, 0.15), "mid": (0.58, 0.80, 0.82), "rim": (0.86, 0.98, 0.96), "core": (1.00, 1.00, 1.00)}
PAL_POISON = {"body": (0.04, 0.10, 0.04), "mid": (0.34, 0.68, 0.18), "rim": (0.72, 0.95, 0.40), "core": (0.95, 1.00, 0.85)}
PAL_GHOST = {"body": (0.02, 0.09, 0.10), "mid": (0.14, 0.62, 0.56), "rim": (0.52, 0.96, 0.86), "core": (0.92, 1.00, 0.98)}
PAL_ROSE = {"body": (0.12, 0.04, 0.08), "mid": (0.86, 0.36, 0.52), "rim": (1.00, 0.72, 0.80), "core": (1.00, 0.95, 0.96)}


# ------------------------------------------------------------------ 弧光引擎
def arc_layer(pal, half=52.0, T=160.0, R=650.0, cx=None, cy=None, gap=0.78, splatter=36, ring=False,
              jag=0.0, jag_freq=1.0, seed=0.0, solid=1.0, flare=0.0):
    """弧光图层：弧顶朝 +Y。ring=True 时居中圆环。flare>0 时弧顶加一团爆闪。"""
    if cx is None:
        cx = SIZE * 0.5
    if cy is None:
        cy = SIZE * 0.87
    if ring:
        cx = SIZE * 0.5
        cy = SIZE * 0.5
    half_r = math.radians(half)
    nf = make_noise(512, 2)
    nc = make_noise(96, 2)
    nj = make_noise(128, 1)
    img = new()
    px = img.load()
    if ring:
        x0, y0, x1, y1 = 0, 0, SIZE - 1, SIZE - 1
    else:
        x0 = max(0, int(cx - R - 2))
        x1 = min(SIZE - 1, int(cx + R + 2))
        y0 = max(0, int(cy - (R + jag * SIZE * 1.6) - 2))
        y1 = min(SIZE - 1, int(cy - (R - T) * math.cos(min(half_r, math.pi * 0.5)) + 4))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            dx = x - cx
            dy = cy - y
            phi = math.atan2(dx, dy)
            if phi < -half_r or phi > half_r:
                continue
            u = phi / half_r
            Rr = R
            if jag > 0.0:
                k = int((u * 0.5 + 0.5) * 127 * jag_freq + seed) % 128
                k2 = int((u * 0.5 + 0.5) * 127 * jag_freq * 0.37 + seed * 3) % 128
                Rr = R + (nj[k] - 0.5) * 2.0 * jag * SIZE + (nj[k2] - 0.5) * jag * SIZE
            r = math.sqrt(dx * dx + dy * dy)
            if r > Rr + 1.5 or r < Rr - T - 1.0:
                continue
            shape = math.cos(u * math.pi * 0.5) ** (0.9 if ring else 1.35)
            th = T * shape
            if flare > 0.0 and abs(u) < 0.24:
                th += T * flare * (math.cos(u / 0.24 * math.pi * 0.5) ** 2)
            if th < 1.2:
                continue
            inner = Rr - th
            if r < inner:
                continue
            v = (r - inner) / th
            a = smooth(0.0, 0.40, v)
            edge = Rr - r
            if edge < 2.2:
                a *= max(0.0, edge / 2.2)
            if a <= 0.004:
                continue
            c = lerp3(pal["body"], pal["mid"], smooth(0.34, 0.62, v))
            c = lerp3(c, pal["rim"], smooth(0.64, 0.88, v))
            c = lerp3(c, pal["core"], smooth(0.92, 0.995, v))
            rim_w = smooth(0.82, 0.56, v)
            fade_u = 1.0 - abs(u) * 0.45
            kk = int((u * 0.5 + 0.5) * 511) % 512
            s_fine = nf[(kk * 7 + int(v * 5)) % 512]
            s_coarse = nc[(kk + int(v * 2)) % 96]
            gp = smooth(0.50, 0.72, s_fine) * 0.55 + smooth(0.54, 0.74, s_coarse) * 0.45
            a *= 1.0 - gp * gap * solid * rim_w * fade_u
            px[x, y] = (cl8(c[0]), cl8(c[1]), cl8(c[2]), cl8(max(0.0, min(1.0, a))))
    # 溅墨 / 金屑
    if splatter > 0:
        ov = new()
        dr = ImageDraw.Draw(ov)
        for i in range(splatter):
            ang = RND.uniform(-half_r * 1.04, half_r * 1.04) if not ring else RND.uniform(-math.pi, math.pi)
            rr = R + RND.uniform(-T * 1.35, 52.0)
            sx = cx + math.sin(ang) * rr
            sy = cy - math.cos(ang) * rr
            s = RND.uniform(2.0, 8.5)
            col = pal["rim"] if i % 3 else pal["mid"]
            al = RND.randint(120, 240)
            dr.ellipse([sx - s, sy - s, sx + s, sy + s], fill=rgba(col, al / 255.0))
        img = Image.alpha_composite(img, ov.filter(ImageFilter.GaussianBlur(0.8)))
    return img


def compose_rot(layer, angles, center=(SIZE // 2, SIZE // 2)):
    out = new()
    for a in angles:
        out = Image.alpha_composite(out, layer.rotate(a, resample=Image.BICUBIC, center=center))
    return out


def scatter_dots(img, pal, n, r_min, r_max, size=(2.0, 8.0), color_key="rim"):
    ov = new()
    dr = ImageDraw.Draw(ov)
    c = SIZE * 0.5
    for i in range(n):
        ang = RND.uniform(0, math.tau)
        rr = RND.uniform(r_min, r_max)
        sx = c + math.cos(ang) * rr
        sy = c + math.sin(ang) * rr
        s = RND.uniform(*size)
        col = pal[color_key] if i % 3 else pal["mid"]
        dr.ellipse([sx - s, sy - s, sx + s, sy + s], fill=rgba(col, RND.randint(120, 240) / 255.0))
    return Image.alpha_composite(img, ov.filter(ImageFilter.GaussianBlur(0.8)))


def thrust_layer(pal, size=SIZE, half_w=62.0, y_tail=120, y_tip=940, gap=0.55):
    nf = make_noise(400, 2)
    img = new(size)
    px = img.load()
    cx = size * 0.5
    span = float(y_tip - y_tail)
    for y in range(max(0, y_tail - 8), min(size - 1, y_tip + 8)):
        t = (y - y_tail) / span
        if t < -0.02 or t > 1.02:
            continue
        tt = max(0.0, min(1.0, t))
        rise = smooth(0.0, 0.26, tt) ** 0.7
        fall = (1.0 - tt) ** 1.12
        w = half_w * rise * fall + 1.2
        for x in range(int(cx - w - 3), int(cx + w + 3) + 1):
            dx = abs(x - cx)
            if dx > w + 1.2:
                continue
            v = dx / max(w, 0.001)
            a = (1.0 - smooth(0.42, 1.0, v) * 0.94)
            a *= smooth(0.0, 8.0, w - dx + 1.0)
            if a <= 0.004:
                continue
            c = lerp3(pal["mid"], pal["body"], smooth(0.25, 0.72, v))
            c = lerp3(c, pal["rim"], smooth(0.55, 0.86, v))
            c = lerp3(c, pal["core"], smooth(0.86, 0.985, v))
            k = int((tt * 0.9 + v * 0.1) * 399) % 400
            s = nf[(k * 3 + int(v * 22)) % 400]
            a *= 1.0 - smooth(0.52, 0.75, s) * gap * (1.0 - tt * 0.5) * smooth(0.9, 0.5, v)
            px[x, y] = (cl8(c[0]), cl8(c[1]), cl8(c[2]), cl8(max(0.0, min(1.0, a))))
    ov = new(size)
    dr = ImageDraw.Draw(ov)
    for i in range(46):
        ang = RND.uniform(0, math.tau)
        rr = RND.uniform(8, 76)
        sx = cx + math.cos(ang) * rr
        sy = y_tail + RND.uniform(-34, 66) + math.sin(ang) * rr * 0.6
        s = RND.uniform(2.0, 7.0)
        col = pal["rim"] if i % 3 else pal["mid"]
        dr.ellipse([sx - s, sy - s, sx + s, sy + s], fill=rgba(col, RND.randint(110, 225) / 255.0))
    return Image.alpha_composite(img, ov.filter(ImageFilter.GaussianBlur(0.8)))


def radial_fn(res, fn):
    img = Image.new("RGBA", (res, res), (0, 0, 0, 0))
    px = img.load()
    c = (res - 1) * 0.5
    for y in range(res):
        for x in range(res):
            nx = (x - c) / c
            ny = (y - c) / c
            rx = math.hypot(nx, ny)
            phi = math.atan2(ny, nx)
            col = fn(nx, ny, rx, phi)
            if col is not None:
                r, g, b, a = col
                px[x, y] = (cl8(r), cl8(g), cl8(b), cl8(a))
    return img.resize((SIZE, SIZE), Image.LANCZOS)


def ring_gradient(pal, r_in=0.40, r_out=0.70, res=384, gap=0.0):
    """居中圆环（低分辨率求值后上采样，平滑）。"""
    nf = make_noise(180, 2)

    def fn(nx, ny, rx, phi):
        if rx < r_in - 0.02 or rx > r_out + 0.02 or rx > 1.0:
            return None
        mid = (r_in + r_out) * 0.5
        half = (r_out - r_in) * 0.5
        v = 1.0 - abs(rx - mid) / half        # 1 中心 0 边缘
        if v <= 0.0:
            return None
        a = smooth(0.0, 0.55, v)
        c = lerp3(pal["body"], pal["mid"], smooth(0.25, 0.55, v))
        c = lerp3(c, pal["rim"], smooth(0.60, 0.86, v))
        c = lerp3(c, pal["core"], smooth(0.90, 0.99, v))
        if gap > 0:
            k = int((phi + math.pi) / math.tau * 179) % 180
            a *= 1.0 - smooth(0.52, 0.74, nf[k]) * gap * smooth(0.9, 0.5, v)
        return (c[0], c[1], c[2], a)

    return radial_fn(res, fn)


# ------------------------------------------------------------------ 矢量类：法阵 / 符箓 / 太极
def _trigrams(d, c, pal, r0, L=52, step=30, wdt=14, rot=math.pi / 8, col_key="rim"):
    pats = [(1, 1, 1), (0, 1, 1), (1, 0, 1), (0, 0, 1), (1, 1, 0), (0, 1, 0), (1, 0, 0), (0, 0, 0)]
    for i, pat in enumerate(pats):
        ang = i * math.tau / 8 - math.pi / 2 + rot
        tx, ty = -math.sin(ang), math.cos(ang)
        rx, ry = math.cos(ang), math.sin(ang)
        for row, bit in enumerate(pat):
            rr = r0 + row * step
            bx, by = c + rx * rr, c + ry * rr
            if bit:
                d.line([bx - tx * L, by - ty * L, bx + tx * L, by + ty * L], fill=rgba(pal[col_key], 0.94), width=wdt)
            else:
                d.line([bx - tx * L, by - ty * L, bx - tx * 20, by - ty * 20], fill=rgba(pal[col_key], 0.94), width=wdt)
                d.line([bx + tx * 20, by + ty * 20, bx + tx * L, by + ty * L], fill=rgba(pal[col_key], 0.94), width=wdt)


def taiji(d, c, r, pal, ink=(0.06, 0.05, 0.07)):
    """太极双鱼：亮鱼=rim，暗鱼=墨。"""
    d.ellipse([c - r, c - r, c + r, c + r], fill=rgba(ink, 0.85), outline=rgba(pal["rim"], 0.96), width=max(4, int(r * 0.045)))
    d.pieslice([c - r, c - r, c + r, c + r], -90, 90, fill=rgba(pal["rim"], 0.92))
    r2 = r * 0.5
    d.ellipse([c - r2, c - r, c + r2, c + r2], fill=rgba(pal["rim"], 0.92))       # 上小圆（亮）
    d.ellipse([c - r2, c - r2, c + r2, c + r], fill=rgba(ink, 0.90))               # 下小圆（暗）
    r3 = r * 0.17
    d.ellipse([c - r3, c - r2 - r3, c + r3, c - r2 + r3], fill=rgba(ink, 0.95))
    d.ellipse([c - r3, c + r2 - r3, c + r3, c + r2 + r3], fill=rgba(pal["rim"], 0.95))


def bagua(pal, dots=70):
    img = new()
    d = ImageDraw.Draw(img)
    c = SIZE * 0.5
    for r, w, a, key in [(452, 10, 0.85, "mid"), (426, 4, 0.7, "rim"), (382, 5, 0.75, "rim"),
                         (300, 3, 0.6, "mid"), (246, 13, 0.9, "rim"), (228, 4, 0.65, "rim"), (148, 10, 0.85, "mid")]:
        d.ellipse([c - r, c - r, c + r, c + r], outline=rgba(pal[key], a), width=w)
    for i in range(36):
        ang = i * math.tau / 36
        r1 = 386
        r2 = 424 if i % 3 else 446
        d.line([c + math.cos(ang) * r1, c + math.sin(ang) * r1, c + math.cos(ang) * r2, c + math.sin(ang) * r2],
               fill=rgba(pal["rim"], 0.86), width=3 if i % 3 else 6)
    _trigrams(d, c, pal, 262)
    taiji(d, c, 138, pal)
    for i in range(8):
        ang = i * math.tau / 8
        sx, sy = c + math.cos(ang) * 336, c + math.sin(ang) * 336
        d.ellipse([sx - 11, sy - 11, sx + 11, sy + 11], fill=rgba(pal["core"], 0.95), outline=rgba(pal["mid"], 0.9), width=3)
    img = scatter_dots(img, pal, 26, 470, 508, (2.0, 6.0))
    return glow_under(img, 9, 1.25)


def hexagram(pal, cn=18):
    img = new()
    d = ImageDraw.Draw(img)
    c = SIZE * 0.5
    for r, w, a in [(452, 6, 0.8), (420, 3, 0.6), (180, 8, 0.85), (150, 3, 0.6)]:
        d.ellipse([c - r, c - r, c + r, c + r], outline=rgba(pal["rim"], a), width=w)
    for off in (0.0, math.pi):
        pts = [(c + math.cos(off + i * math.tau / 3 - math.pi / 2) * 420, c + math.sin(off + i * math.tau / 3 - math.pi / 2) * 420) for i in range(3)]
        d.line(pts + [pts[0]], fill=rgba(pal["rim"], 0.92), width=12, joint="curve")
        d.line(pts + [pts[0]], fill=rgba(pal["core"], 0.55), width=4, joint="curve")
    for i in range(cn):
        ang = i * math.tau / cn
        for rr in (idx_r := 240,):
            pass
        sx, sy = c + math.cos(ang) * 240, c + math.sin(ang) * 240
        tx, ty = -math.sin(ang), math.cos(ang)
        d.line([sx - tx * 22, sy - ty * 22, sx + tx * 22, sy + ty * 22], fill=rgba(pal["mid"], 0.9), width=5)
    for i, ang in enumerate((0.0, math.tau / 2)):
        sx, sy = c + math.cos(ang) * 420, c + math.sin(ang) * 420
        d.ellipse([sx - 26, sy - 26, sx + 26, sy + 26], outline=rgba(pal["core"], 0.95), width=6)
    orb_c = radial_fn(160, lambda nx, ny, rx, phi: (pal["core"][0], pal["core"][1], pal["core"][2], max(0.0, 1 - rx) ** 2.2))
    light = Image.new("RGBA", (320, 320), (0, 0, 0, 0))
    light.paste(orb_c.resize((320, 320), Image.LANCZOS), (0, 0))
    la = light.split()[3].point(lambda v: int(v * 0.85))
    light.putalpha(la)
    img.alpha_composite(light, (SIZE // 2 - 160, SIZE // 2 - 160))
    img = scatter_dots(img, pal, 40, 430, 505, (2.0, 6.0))
    return glow_under(img, 10, 1.25)


def talisman(pal, seed=1, glow_key="mid"):
    rnd = random.Random(seed)
    w, h = 320, 600
    img = new()
    d = ImageDraw.Draw(img)
    x0 = (SIZE - w) // 2
    y0 = (SIZE - h) // 2
    d.rounded_rectangle([x0 - 16, y0 - 16, x0 + w + 16, y0 + h + 16], 22, fill=rgba(pal[glow_key], 0.42))
    d.rounded_rectangle([x0, y0, x0 + w, y0 + h], 12, fill=(246, 228, 172, 246), outline=rgba(pal["rim"], 1.0), width=10)
    d.rounded_rectangle([x0 + 20, y0 + 20, x0 + w - 20, y0 + h - 20], 6, outline=rgba(pal["mid"], 0.92), width=5)
    ink = (26, 16, 12, 238)
    cx = SIZE // 2
    # 符头：敕令三横一竖 + 点
    for i, yy in enumerate((y0 + 62, y0 + 92, y0 + 122)):
        ww = 92 - i * 16
        d.line([cx - ww, yy, cx + ww, yy], fill=ink, width=12)
    d.line([cx, y0 + 48, cx, y0 + 150], fill=ink, width=12)
    d.ellipse([cx - 82, y0 + 142, cx - 52, y0 + 172], fill=ink)
    d.ellipse([cx + 52, y0 + 142, cx + 82, y0 + 172], fill=ink)
    y = y0 + 196
    while y < y0 + h - 128:
        kind = rnd.randint(0, 4)
        ww = rnd.randint(72, 122)
        hh = rnd.randint(44, 74)
        if kind == 0:
            d.arc([cx - ww // 2, y, cx + ww // 2, y + hh], 0, 360, fill=ink, width=11)
        elif kind == 1:
            d.line([cx - ww // 2, y, cx + ww // 2, y + hh], fill=ink, width=11)
            d.line([cx + ww // 2, y, cx - ww // 2, y + hh], fill=ink, width=11)
        elif kind == 2:
            d.line([cx - ww // 2, y, cx - ww // 2, y + hh, cx + ww // 2, y + hh, cx + ww // 2, y], fill=ink, width=11, joint="curve")
        elif kind == 3:
            d.arc([cx - ww // 2, y, cx + ww // 2, y + hh], 190, 520, fill=ink, width=11)
            d.line([cx, y + hh // 2, cx, y + hh + 8], fill=ink, width=11)
        else:
            d.line([cx - ww // 2, y + hh // 2, cx - ww // 4, y, cx, y + hh, cx + ww // 4, y + 4, cx + ww // 2, y + hh // 2],
                   fill=ink, width=11, joint="curve")
        y += rnd.randint(84, 104)
    # 符脚：朱砂印 + 焰尾
    d.ellipse([cx - 46, y0 + h - 118, cx + 46, y0 + h - 26], outline=rgba(pal["rim"], 0.98), width=11)
    d.ellipse([cx - 18, y0 + h - 90, cx + 18, y0 + h - 54], fill=rgba(pal["rim"], 0.95))
    img = glow_under(img, 14, 1.3)
    img = scatter_dots(img, pal, 34, 300, 500, (2.5, 8.0))
    return img


# ------------------------------------------------------------------ 矢量类：莲 / 涡 / 剑阵 / 月轮
def lotus(pal, n=10, layers=2, R=None):
    R = R or SIZE * 0.35
    c = SIZE * 0.5
    base = new()
    for li in range(layers):
        pet = new()
        pd = ImageDraw.Draw(pet)
        s = 1.0 - li * 0.30
        L = R * 1.25 * s
        Wd = 150 * s
        # 花瓣（尖椭圆）
        pts = []
        for i in range(41):
            t = i / 40.0
            ang = t * math.pi
            px_ = c - math.cos(ang) * Wd * 0.5 * (1 - 0.35 * math.sin(ang))
            py_ = c - L * (0.32 + 0.68 * math.sin(ang) ** 0.8)
            pts.append((px_, py_))
        pd.polygon(pts, fill=rgba(pal["mid"], 0.72), outline=rgba(pal["rim"], 0.95))
        pd.line(pts + [pts[0]], fill=rgba(pal["rim"], 0.95), width=7, joint="curve")
        pd.line([c, c - L * 0.34, c, c - L * 0.98], fill=rgba(pal["core"], 0.75), width=5)
        for k in range(n):
            rot = pet.rotate(k * 360.0 / n + li * 180.0 / n, resample=Image.BICUBIC)
            base = Image.alpha_composite(base, rot)
    d = ImageDraw.Draw(base)
    for r, w, a in [(96, 9, 0.95), (62, 5, 0.8)]:
        d.ellipse([c - r, c - r, c + r, c + r], outline=rgba(pal["rim"], a), width=w)
    d.ellipse([c - 44, c - 44, c + 44, c + 44], fill=rgba(pal["core"], 0.95))
    base = scatter_dots(base, pal, 46, 150, 480, (2.0, 7.0))
    return glow_under(base, 11, 1.25)


def swirl(pal, arms=4, turns=2.1, w0=10, w1=74, dots=70, dirn=1.0, start_r=46):
    img = new()
    d = ImageDraw.Draw(img)
    c = SIZE * 0.5
    for a in range(arms):
        base_ang = a * math.tau / arms
        pts = []
        for i in range(170):
            t = i / 169.0
            th = base_ang + dirn * t * turns * math.tau
            r = start_r + t * (SIZE * 0.47 - start_r)
            pts.append((c + math.cos(th) * r, c + math.sin(th) * r, t))
        for i in range(len(pts) - 1):
            t = pts[i][2]
            w = max(2, int(w0 + (w1 - w0) * (t ** 1.5)))
            col = lerp3(pal["mid"], pal["rim"], t)
            col = lerp3(col, pal["core"], smooth(0.86, 1.0, t) * 0.6)
            al = 0.96 * smooth(0.0, 0.08, t) * (1.0 - 0.82 * t)
            d.line([pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1]], fill=rgba(col, al), width=w)
        # 细亮芯
        fine = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
        fd = ImageDraw.Draw(fine)
        fd.line([(p[0], p[1]) for p in pts], fill=rgba(pal["core"], 0.65), width=max(2, w1 // 9), joint="curve")
        img = Image.alpha_composite(img, fine.filter(ImageFilter.GaussianBlur(2.0)))
    img = scatter_dots(img, pal, dots, 80, 500, (2.0, 7.5))
    return glow_under(img, 10, 1.3)


def _sword_sprite(pal, w=150, h=430):
    s = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(s)
    cx = w // 2
    blade = [(cx, 6), (cx + 26, 70), (cx + 20, 250), (cx, 296), (cx - 20, 250), (cx - 26, 70)]
    d.polygon(blade, fill=rgba(pal["rim"], 0.95), outline=rgba(pal["core"], 0.95))
    inner = [(cx, 34), (cx + 11, 86), (cx + 9, 244), (cx, 274), (cx - 9, 244), (cx - 11, 86)]
    d.polygon(inner, fill=rgba(pal["core"], 0.9))
    d.rectangle([cx - 62, 290, cx + 62, 318], fill=rgba(pal["mid"], 0.98), outline=rgba(pal["rim"], 0.95), width=4)
    d.rectangle([cx - 14, 318, cx + 14, 388], fill=rgba(pal["body"], 0.95), outline=rgba(pal["rim"], 0.9), width=4)
    d.ellipse([cx - 22, 386, cx + 22, 426], fill=rgba(pal["rim"], 0.98))
    return s


def sword_array(pal, n=12, R=310, scale=1.0):
    c = SIZE * 0.5
    sw = _sword_sprite(pal)
    sw = sw.resize((int(sw.width * scale), int(sw.height * scale)), Image.LANCZOS)
    base = new()
    for k in range(n):
        layer = new()
        layer.paste(sw, (int(c - sw.width // 2), int(c - R - sw.height // 2)), sw)
        rot = layer.rotate(k * 360.0 / n, resample=Image.BICUBIC, center=(c, c))
        base = Image.alpha_composite(base, rot)
    d = ImageDraw.Draw(base)
    for r, w, a in [(R - 96, 5, 0.75), (150, 10, 0.9), (126, 4, 0.65)]:
        d.ellipse([c - r, c - r, c + r, c + r], outline=rgba(pal["rim"], a), width=w)
    taiji(d, c, 74, pal)
    base = scatter_dots(base, pal, 44, 120, 500, (2.0, 7.0))
    return glow_under(base, 12, 1.35)


def moon_halo(pal, rays=28, r0=300, r1=470):
    img = new()
    d = ImageDraw.Draw(img)
    c = SIZE * 0.5
    for i in range(rays):
        ang = i * math.tau / rays + 0.07
        L = r1 if i % 2 == 0 else r1 - 60
        wb = 0.045 if i % 2 == 0 else 0.026
        ca, sa = math.cos(ang), math.sin(ang)
        tip = (c + ca * L, c + sa * L)
        b1 = (c + ca * r0 - sa * r0 * wb, c + sa * r0 + ca * r0 * wb)
        b2 = (c + ca * r0 + sa * r0 * wb, c + sa * r0 - ca * r0 * wb)
        d.polygon([b1, tip, b2], fill=rgba(pal["mid"], 0.55))
        d.line([b1, tip], fill=rgba(pal["rim"], 0.8), width=3)
        d.line([b2, tip], fill=rgba(pal["rim"], 0.8), width=3)
    ring = ring_gradient(pal, 0.36, 0.50, 384)
    img = Image.alpha_composite(ring, img.filter(ImageFilter.GaussianBlur(2.0)))
    # 月牙内芯
    cres = new()
    cd = ImageDraw.Draw(cres)
    r = 380
    cd.ellipse([c - r, c - r, c + r, c + r], fill=rgba(pal["rim"], 0.85))
    cd.ellipse([c - r + 78, c - r - 40, c + r + 78, c + r - 40], fill=(0, 0, 0, 0))
    img = Image.alpha_composite(img, cres)
    img = scatter_dots(img, pal, 54, 290, 500, (2.0, 7.0))
    return glow_under(img, 11, 1.3)


def star_rain(pal, n=64):
    img = new()
    d = ImageDraw.Draw(img)
    for i in range(n):
        x0 = RND.uniform(-80, SIZE * 0.95)
        y0 = RND.uniform(-40, SIZE * 0.55)
        L = RND.uniform(140, 460)
        ang = math.radians(RND.uniform(58, 68))
        x1 = x0 + math.cos(ang) * L
        y1 = y0 + math.sin(ang) * L
        w = RND.uniform(3.0, 11.0)
        nx, ny = -math.sin(ang), math.cos(ang)
        d.polygon([(x0, y0), (x1 + nx * 1.5, y1 + ny * 1.5), (x1, y1), (x1 - nx * 1.5, y1 - ny * 1.5)], fill=rgba(pal["mid"], 0.72))
        d.line([x0, y0, x1, y1], fill=rgba(pal["rim"], 0.85), width=max(2, int(w * 0.4)))
        d.line([x0 + (x1 - x0) * 0.55, y0 + (y1 - y0) * 0.55, x1, y1], fill=rgba(pal["core"], 0.92), width=max(2, int(w * 0.22)))
        s = RND.uniform(3, 10)
        d.ellipse([x1 - s, y1 - s, x1 + s, y1 + s], fill=rgba(pal["core"], 0.95))
    img = scatter_dots(img, pal, 80, 60, 510, (1.5, 5.0))
    return glow_under(img, 8, 1.3)


def cloud(pal, n=30, cx=512, cy=512, sx=300, sy=120, blur=30, a_max=0.85, bolts=0, seed=0):
    rnd = random.Random(seed)
    layer = new()
    d = ImageDraw.Draw(layer)
    for i in range(n):
        ex = cx + rnd.gauss(0, sx * 0.55)
        ey = cy + rnd.gauss(0, sy * 0.6)
        rx = rnd.uniform(90, 230)
        ry = rx * rnd.uniform(0.5, 0.85)
        col = lerp3(pal["body"], pal["mid"], rnd.random() * 0.62)
        d.ellipse([ex - rx, ey - ry, ex + rx, ey + ry], fill=rgba(col, rnd.uniform(0.45, a_max)))
    layer = layer.filter(ImageFilter.GaussianBlur(blur))
    img = layer
    # 亮芯烟团
    core = new()
    cd = ImageDraw.Draw(core)
    for i in range(n // 2):
        ex = cx + rnd.gauss(0, sx * 0.4)
        ey = cy + rnd.gauss(0, sy * 0.35)
        rx = rnd.uniform(40, 110)
        ry = rx * rnd.uniform(0.5, 0.8)
        col = lerp3(pal["mid"], pal["rim"], rnd.random() * 0.7)
        cd.ellipse([ex - rx, ey - ry, ex + rx, ey + ry], fill=rgba(col, rnd.uniform(0.18, 0.42)))
    img = Image.alpha_composite(img, core.filter(ImageFilter.GaussianBlur(10)))
    if bolts > 0:
        bl = new()
        bd = ImageDraw.Draw(bl)
        for b in range(bolts):
            x = cx + rnd.uniform(-sx * 0.6, sx * 0.6)
            y = cy + rnd.uniform(0, sy * 0.5)
            pts = [(x, y)]
            while y < cy + sy * 1.9:
                y += rnd.uniform(28, 60)
                x += rnd.uniform(-46, 46)
                pts.append((x, y))
            bd.line(pts, fill=rgba(pal["rim"], 0.92), width=7, joint="curve")
            bd.line(pts, fill=rgba(pal["core"], 0.95), width=3, joint="curve")
        img = Image.alpha_composite(img, bl.filter(ImageFilter.GaussianBlur(3)))
        bd2 = ImageDraw.Draw(bl)
    return img


def ghost_flame(pal, n=5, seed=0):
    rnd = random.Random(seed)
    img = new()
    c = SIZE * 0.5
    for i in range(n):
        ox = rnd.uniform(-170, 170) if i else 0
        oy = rnd.uniform(-90, 120) if i else 30
        H = rnd.uniform(190, 330) * (1.25 if i == 0 else 0.8)
        Wd = H * 0.42
        pts = []
        for k in range(25):
            t = k / 24.0
            w = Wd * (math.sin(t * math.pi) ** 0.75) * (1 - t * 0.55)
            yy = c + oy - t * H + H * 0.35
            pts.append((c + ox + w * (0.5 + 0.7 * t) * math.sin(t * 7 + i), yy))
        left = pts
        right = [(2 * (c + ox) - x, y) for x, y in pts][::-1]
        layer = new()
        d = ImageDraw.Draw(layer)
        d.polygon(left + right, fill=rgba(pal["mid"], 0.62))
        d.line(left, fill=rgba(pal["rim"], 0.9), width=8, joint="curve")
        d.line(right, fill=rgba(pal["rim"], 0.9), width=8, joint="curve")
        d.ellipse([c + ox - Wd * 0.5, c + oy - H * 0.25, c + ox + Wd * 0.5, c + oy + H * 0.35], fill=rgba(pal["core"], 0.55))
        img = Image.alpha_composite(img, layer)
    img = glow_under(img, 14, 1.35)
    img = scatter_dots(img, pal, 46, 120, 480, (2.0, 7.0))
    return img


def petal_shape(w=120, h=260):
    pet = Image.new("RGBA", (w + 8, h + 8), (0, 0, 0, 0))
    d = ImageDraw.Draw(pet)
    cx = w // 2 + 4
    pts = []
    for i in range(33):
        t = i / 32.0
        ang = t * math.pi
        x = cx - math.cos(ang) * (w * 0.5) * (math.sin(ang) ** 0.55)
        y = h - t * h
        pts.append((x + 4, y + 4))
    d.polygon(pts, fill=rgba(PAL_ROSE["mid"], 0.85), outline=rgba(PAL_ROSE["rim"], 0.95))
    d.line([cx, h * 0.86, cx, h * 0.10], fill=rgba(PAL_ROSE["core"], 0.55), width=4)
    return pet


# ------------------------------------------------------------------ 径向类：爆闪 / 星爆 / 火球 / 灵球
def orb(pal, rings=True, star=0.0):
    def fn(nx, ny, rx, phi):
        if rx > 1.0:
            return None
        col = lerp3(pal["mid"], pal["core"], smooth(0.62, 0.0, rx))
        col = lerp3(pal["rim"], col, smooth(0.78, 0.30, rx))
        if rings:
            rg = smooth(0.46, 0.55, rx) * (1.0 - smooth(0.62, 0.72, rx))
            col = lerp3(col, pal["rim"], rg * 0.7)
        if star > 0.0:
            sr = 0.30 + star * (abs(math.cos(2 * phi)) ** 4 * 0.55 + abs(math.sin(2 * phi)) ** 8 * 0.28)
            a = max(0.0, 1.0 - rx / sr) ** 1.2
            a = max(a, max(0.0, 1.0 - rx / 0.55) ** 2.0 * 0.9)
            col = lerp3(pal["rim"], pal["core"], smooth(sr, 0.0, rx))
            return (col[0], col[1], col[2], a)
        a = max(0.0, 1.0 - rx) ** 2.0
        a = max(a, smooth(0.52, 0.42, rx) * (1 - smooth(0.66, 0.78, rx)) * 0.9)
        return (col[0], col[1], col[2], a)

    return radial_fn(360, fn)


def rays_under(img, pal, n=18, r0=140, r1=470, wb=0.055, col_key="rim", a=0.85):
    ov = new()
    d = ImageDraw.Draw(ov)
    c = SIZE * 0.5
    for i in range(n):
        ang = i * math.tau / n + RND.uniform(-0.06, 0.06)
        L = r1 * RND.uniform(0.72, 1.0)
        ca, sa = math.cos(ang), math.sin(ang)
        tip = (c + ca * L, c + sa * L)
        b1 = (c + ca * r0 - sa * r0 * wb, c + sa * r0 + ca * r0 * wb)
        b2 = (c + ca * r0 + sa * r0 * wb, c + sa * r0 - ca * r0 * wb)
        d.polygon([b1, tip, b2], fill=rgba(pal[col_key], a * RND.uniform(0.5, 0.9)))
    return Image.alpha_composite(ov.filter(ImageFilter.GaussianBlur(1.6)), img)


def punch_burst(pal, n=18, r1=470):
    img = orb(pal, rings=False)
    img = rays_under(img, pal, n=n, r0=90, r1=r1, wb=0.06, a=0.8)
    d = ImageDraw.Draw(img)
    c = SIZE * 0.5
    for i in range(n):
        ang = i * math.tau / n + 0.17
        rr = r1 * RND.uniform(0.55, 0.95)
        s = RND.uniform(6, 15)
        d.ellipse([c + math.cos(ang) * rr - s, c + math.sin(ang) * rr - s, c + math.cos(ang) * rr + s, c + math.sin(ang) * rr + s],
                  fill=rgba(pal["rim"], 0.9))
    img = scatter_dots(img, pal, 40, 60, 500, (2.0, 8.0))
    img = glow_under(img, 9, 1.3)
    return img


def shockwave(pal, flat=0.46, r_in=0.52, r_out=0.92):
    ring = ring_gradient(pal, r_in, r_out, 360, gap=0.35)
    # 外圈细环
    ov = new()
    d = ImageDraw.Draw(ov)
    d.ellipse([4, 4, SIZE - 5, SIZE - 5], outline=rgba(pal["core"], 0.9), width=10)
    ring = Image.alpha_composite(ring, ov.filter(ImageFilter.GaussianBlur(2)))
    ring = glow_under(ring, 10, 1.3)
    h = int(SIZE * flat)
    flat_img = ring.resize((SIZE, h), Image.LANCZOS)
    out = new()
    out.alpha_composite(flat_img, (0, (SIZE - h) // 2))
    return out


def star_flash(pal, star=1.0, ring=True):
    img = orb(pal, rings=False, star=star)
    img = rays_under(img, pal, n=10, r0=110, r1=400, wb=0.05, col_key="rim", a=0.65)
    if ring:
        rg = ring_gradient(pal, 0.44, 0.56, 360, gap=0.5)
        img = Image.alpha_composite(img, rg)
    img = scatter_dots(img, pal, 36, 120, 500, (2.0, 7.0))
    return glow_under(img, 9, 1.4)


def kick_layers(pal_a, pal_b):
    out = new()
    specs = [(-18.0, 0.90, 1.0, 150.0, 0.72), (0.0, 1.0, 1.1, 210.0, 0.9), (19.0, 0.92, 1.0, 150.0, 0.72)]
    for ang, sc, ss, T, al in specs:
        pal = pal_b if ss > 1.0 else pal_a
        layer = arc_layer(pal, half=46.0, T=T, R=650.0 * sc, gap=0.62, splatter=18 if ss < 1.0 else 40, seed=7.0)
        layer = layer.rotate(ang, resample=Image.BICUBIC)
        # 降低两侧层的整体不透明度
        r, g, b, a = layer.split()
        a = a.point(lambda v: int(v * al))
        layer = Image.merge("RGBA", (r, g, b, a))
        out = Image.alpha_composite(out, layer)
    return glow_under(out, 8, 1.25)


# ------------------------------------------------------------------ 近战类：地裂 / 尘烟 / 掌印 / 火星 / 墨溅
def ground_crack(pal, cracks=13, seed=0):
    rnd = random.Random(seed)
    img = new()
    c = SIZE * 0.5
    core = new()
    cd = ImageDraw.Draw(core)
    glowl = new()
    gd = ImageDraw.Draw(glowl)
    for i in range(cracks):
        ang = i * math.tau / cracks + rnd.uniform(-0.16, 0.16)
        L = rnd.uniform(300, 470)
        pts = [(c, c)]
        x, y = c, c
        steps = 12
        for s in range(steps):
            t = (s + 1) / steps
            jit = rnd.uniform(-30, 30) * (0.4 + t)
            nx, ny = math.cos(ang), math.sin(ang)
            px_ = c + nx * L * t - ny * jit
            py_ = c + ny * L * t + nx * jit
            pts.append((px_, py_))
            if s > 2 and rnd.random() < 0.35:
                # 分叉
                ba = ang + rnd.uniform(-0.7, 0.7)
                bl = L * rnd.uniform(0.18, 0.36)
                gd.line([px_, py_, px_ + math.cos(ba) * bl, py_ + math.sin(ba) * bl], fill=rgba(pal["rim"], 0.85), width=7)
                cd.line([px_, py_, px_ + math.cos(ba) * bl, py_ + math.sin(ba) * bl], fill=rgba(pal["body"], 0.95), width=11)
        w = max(4, int(26 * (1 - i / (cracks * 1.6))))
        gd.line(pts, fill=rgba(pal["rim"], 0.9), width=w + 12, joint="curve")
        cd.line(pts, fill=rgba(pal["body"], 0.97), width=w, joint="curve")
        gd.line(pts, fill=rgba(pal["core"], 0.9), width=max(2, w // 3), joint="curve")
    # 中心坑
    def fn(nx, ny, rx, phi):
        if rx > 0.36:
            return None
        v = rx / 0.36
        col = lerp3(pal["core"], pal["mid"], smooth(0.15, 0.55, v))
        col = lerp3(col, pal["body"], smooth(0.55, 0.8, v))
        col = lerp3(col, pal["rim"], smooth(0.86, 0.99, v))
        a = (1 - smooth(0.6, 1.0, v)) * 0.97
        return (col[0], col[1], col[2], a)
    pit = radial_fn(220, fn)
    img = Image.alpha_composite(img, glowl.filter(ImageFilter.GaussianBlur(16)))
    img = Image.alpha_composite(img, pit)
    img = Image.alpha_composite(img, glowl.filter(ImageFilter.GaussianBlur(4)))
    img = Image.alpha_composite(img, core)
    # 飞溅碎石
    ov = new()
    od = ImageDraw.Draw(ov)
    for i in range(46):
        ang = rnd.uniform(0, math.tau)
        rr = rnd.uniform(120, 500)
        x, y = c + math.cos(ang) * rr, c + math.sin(ang) * rr
        s = rnd.uniform(5, 16)
        pts = [(x + math.cos(a_) * s * rnd.uniform(0.6, 1.3), y + math.sin(a_) * s * rnd.uniform(0.6, 1.3)) for a_ in
               [k * math.tau / 5 + rnd.uniform(0, 1) for k in range(5)]]
        od.polygon(pts, fill=(16 + rnd.randint(0, 20), 12, 10, 235), outline=rgba(pal["rim"], 0.85))
    img = Image.alpha_composite(img, ov)
    img = scatter_dots(img, pal, 54, 40, 500, (2.5, 9.0), "rim")
    return img


def dust_dash(pal=None, n=34, seed=0):
    col = (0.58, 0.52, 0.44)
    hi = (0.78, 0.72, 0.62)
    rnd = random.Random(seed)
    img = new()
    layer = new()
    d = ImageDraw.Draw(layer)
    cy = SIZE * 0.60
    for i in range(n):
        ex = rnd.gauss(SIZE * 0.42, 230)
        ey = cy + rnd.gauss(0, 95) - (SIZE * 0.5 - abs(ex - SIZE * 0.5)) * 0.02
        rx = rnd.uniform(50, 150)
        ry = rx * rnd.uniform(0.55, 0.9)
        d.ellipse([ex - rx, ey - ry, ex + rx, ey + ry], fill=rgba(col, rnd.uniform(0.34, 0.62)))
    img = layer.filter(ImageFilter.GaussianBlur(22))
    hi_l = new()
    hd = ImageDraw.Draw(hi_l)
    for i in range(n // 2):
        ex = rnd.gauss(SIZE * 0.45, 180)
        ey = cy + rnd.gauss(-20, 60)
        rx = rnd.uniform(30, 80)
        hd.ellipse([ex - rx, ey - rx * 0.6, ex + rx, ey + rx * 0.6], fill=rgba(hi, rnd.uniform(0.14, 0.3)))
    img = Image.alpha_composite(img, hi_l.filter(ImageFilter.GaussianBlur(12)))
    # 速度线
    sp = new()
    sd = ImageDraw.Draw(sp)
    for i in range(16):
        y = cy + rnd.uniform(-140, 150)
        x0 = rnd.uniform(40, 440)
        L = rnd.uniform(160, 420)
        sd.line([x0, y, x0 + L, y + rnd.uniform(-16, 16)], fill=rgba(hi, rnd.uniform(0.25, 0.55)), width=rnd.randint(2, 5))
    img = Image.alpha_composite(img, sp.filter(ImageFilter.GaussianBlur(2.0)))
    return img


def palm_qi(pal):
    img = new()
    layer = new()
    d = ImageDraw.Draw(layer)
    c = SIZE * 0.5
    d.ellipse([c - 150, c - 80, c + 150, c + 210], fill=rgba(pal["mid"], 0.62), outline=rgba(pal["rim"], 0.9))
    d.ellipse([c - 104, c - 40, c + 104, c + 160], fill=rgba(pal["core"], 0.38))
    for i, (ox, oy, L, wd, ang) in enumerate([(-118, -70, 170, 46, -24), (-52, -130, 200, 48, -8), (14, -150, 212, 48, 3),
                                               (78, -128, 196, 46, 14), (134, -74, 160, 44, 30)]):
        a = math.radians(ang)
        ex, ey = ox + math.sin(a) * L, -oy * 0 + (oy - math.cos(a) * L) - 150
        d.line([c + ox, c + oy - 150 + 190, c + ex, c + ey + 190], fill=rgba(pal["mid"], 0.66), width=wd)
    layer = layer.filter(ImageFilter.GaussianBlur(7))
    img = glow_under(layer, 16, 1.25)
    d = ImageDraw.Draw(img)
    d.ellipse([c - 105, c - 60, c + 105, c + 150], outline=rgba(pal["core"], 0.0), width=0)
    img = rays_under(img, pal, n=16, r0=170, r1=470, wb=0.045, a=0.5)
    img = scatter_dots(img, pal, 50, 150, 490, (2.0, 7.0))
    return img


def guard_spark(pal_a, pal_b, n=90, seed=0):
    rnd = random.Random(seed)
    img = new()
    layer = new()
    d = ImageDraw.Draw(layer)
    c = SIZE * 0.5
    for i in range(n):
        ang = rnd.uniform(0, math.tau)
        r0 = rnd.uniform(20, 130)
        L = rnd.uniform(60, 440) * (0.5 + rnd.random())
        w = rnd.uniform(2.0, 9.0)
        pal = pal_a if i % 3 else pal_b
        p0 = (c + math.cos(ang) * r0, c + math.sin(ang) * r0)
        p1 = (c + math.cos(ang) * (r0 + L), c + math.sin(ang) * (r0 + L))
        d.line([p0, p1], fill=rgba(pal["mid"], rnd.uniform(0.55, 0.9)), width=int(w))
        d.line([p0, p1], fill=rgba(pal["core"], rnd.uniform(0.6, 0.95)), width=max(2, int(w * 0.35)))
        s = rnd.uniform(3, 11)
        d.ellipse([p1[0] - s, p1[1] - s, p1[0] + s, p1[1] + s], fill=rgba(pal["core"], 0.95))
    img = layer.filter(ImageFilter.GaussianBlur(0.8))
    core = orb(pal_b, rings=False, star=0.9)
    img = Image.alpha_composite(img, core)
    img = glow_under(img, 8, 1.3)
    return img


def ink_splat(pal=None, n=18, satellites=60, seed=0, rim=True):
    """重墨溅（墨体 + 可选金边）。"""
    rnd = random.Random(seed)
    ink = (14, 11, 12)
    rimc = (236, 190, 96)
    img = new()
    layer = new()
    d = ImageDraw.Draw(layer)
    c = SIZE * 0.5
    for i in range(n):
        ang = rnd.uniform(0, math.tau)
        rr = rnd.uniform(0, 170)
        rx = rnd.uniform(50, 150)
        ry = rx * rnd.uniform(0.6, 1.0)
        ex, ey = c + math.cos(ang) * rr, c + math.sin(ang) * rr
        d.ellipse([ex - rx, ey - ry, ex + rx, ey + ry], fill=ink + (250,))
    # 甩墨拖尾
    for i in range(22):
        ang = rnd.uniform(0, math.tau)
        r0 = rnd.uniform(120, 230)
        L = rnd.uniform(80, 240)
        w = rnd.uniform(6, 22)
        nx, ny = -math.sin(ang), math.cos(ang)
        p0 = (c + math.cos(ang) * r0, c + math.sin(ang) * r0)
        p1 = (c + math.cos(ang) * (r0 + L), c + math.sin(ang) * (r0 + L))
        d.polygon([(p0[0] + nx * w, p0[1] + ny * w), p1, (p0[0] - nx * w, p0[1] - ny * w)], fill=ink + (235,))
        s = rnd.uniform(w * 0.4, w * 0.8)
        d.ellipse([p1[0] - s, p1[1] - s, p1[0] + s, p1[1] + s], fill=ink + (245,))
    # 卫星墨点
    for i in range(satellites):
        ang = rnd.uniform(0, math.tau)
        rr = rnd.uniform(170, 500)
        s = rnd.uniform(3, 16)
        ex, ey = c + math.cos(ang) * rr, c + math.sin(ang) * rr
        d.ellipse([ex - s, ey - s, ex + s, ey + s], fill=ink + (rnd.randint(180, 250),))
    if rim:
        # 金边：用模糊后取边缘的方式（对 alpha 做差分近似）——简化为对中心墨块描亮边
        a = layer.split()[3]
        edge = a.filter(ImageFilter.GaussianBlur(5))
        e = Image.new("RGBA", (SIZE, SIZE), rimc + (0,))
        ep = e.load()
        ap = a.load()
        bp = edge.load()
        for y in range(SIZE):
            for x in range(SIZE):
                av = ap[x, y]
                bv = bp[x, y]
                if av > 200 and bv < 150:
                    ep[x, y] = rimc + (210,)
        img = Image.alpha_composite(layer, Image.blend(layer, e, 0.35))
        img = Image.alpha_composite(e, img)
    else:
        img = layer
    img = glow_under(img, 10, 0.9)
    return img


# ================================================================== 50 张生成
def main():
    # ---------------- 刀光 / 剑斩（20 张） ----------------
    save(glow_under(arc_layer(PAL_GOLD, half=60.0, T=236.0, gap=0.80, splatter=52), 8, 1.2), "slash_gold_wide.png")
    save(glow_under(arc_layer(PAL_GOLD, half=68.0, T=96.0, R=690.0, gap=0.86, splatter=26), 8, 1.25), "slash_gold_thin.png")
    cross = arc_layer(PAL_GOLD, half=40.0, T=150.0, R=600.0, gap=0.74, splatter=24)
    save(glow_under(compose_rot(cross, (-36.0, 36.0)), 8, 1.25), "slash_gold_cross.png")
    save(glow_under(arc_layer(PAL_CRIMSON, half=52.0, T=176.0, gap=0.72, splatter=46), 8, 1.25), "slash_crimson.png")
    save(glow_under(arc_layer(PAL_BLOOD, ring=True, R=350.0, T=150.0, half=176.0, gap=0.66, solid=0.8, splatter=60), 10, 1.3),
         "slash_blood_moon.png")
    save(glow_under(arc_layer(PAL_VIOLET, half=50.0, T=128.0, gap=0.52, jag=0.035, jag_freq=2.2, seed=3.0, splatter=40), 8, 1.3),
         "slash_violet_bolt.png")
    save(glow_under(arc_layer(PAL_THUNDER, half=58.0, T=108.0, gap=0.44, jag=0.05, jag_freq=1.8, seed=11.0, splatter=46), 8, 1.3),
         "slash_thunder_arc.png")
    frost = arc_layer(PAL_FROST, half=54.0, T=148.0, gap=0.62, splatter=20)
    sh = new()
    sd = ImageDraw.Draw(sh)
    c = SIZE * 0.5
    for i in range(16):
        ang = math.radians(-64 + i * 8.6)
        rr = RND.uniform(620, 700)
        sx, sy = c + math.cos(ang - math.pi / 2) * rr, SIZE * 0.87 + math.sin(ang - math.pi / 2) * rr
        L = RND.uniform(26, 62)
        sd.polygon([(sx, sy - L), (sx + L * 0.34, sy), (sx, sy + L * 0.32), (sx - L * 0.34, sy)], fill=rgba(PAL_FROST["rim"], 0.9))
        sd.polygon([(sx, sy - L * 0.8), (sx + L * 0.2, sy), (sx, sy + L * 0.2), (sx - L * 0.2, sy)], fill=rgba(PAL_FROST["core"], 0.85))
    save(glow_under(Image.alpha_composite(frost, sh), 9, 1.3), "slash_frost.png")
    save(glow_under(arc_layer(PAL_JADE, half=52.0, T=162.0, gap=0.7, splatter=40), 8, 1.25), "slash_jade.png")
    save(glow_under(arc_layer(PAL_EMBER, half=46.0, T=196.0, gap=0.66, splatter=80, flare=0.35), 9, 1.3), "slash_ember.png")
    save(glow_under(arc_layer(PAL_WIND, half=64.0, T=116.0, R=660.0, gap=0.9, splatter=30), 8, 1.25), "slash_wind.png")
    r1 = arc_layer(PAL_GOLD, ring=True, R=400.0, T=74.0, half=178.0, gap=0.78, splatter=26)
    r2 = arc_layer(PAL_CYAN, ring=True, R=296.0, T=56.0, half=178.0, gap=0.82, splatter=20)
    save(glow_under(Image.alpha_composite(r1, r2), 9, 1.3), "slash_double_ring.png")
    sp = new()
    for i, (sc, pal) in enumerate([(0.78, PAL_GOLD), (0.94, PAL_FLAME), (1.06, PAL_GOLD)]):
        layer = arc_layer(pal, half=150.0, T=96.0, R=640.0 * sc, gap=0.74, splatter=18)
        sp = Image.alpha_composite(sp, layer.rotate(118.0 * i, resample=Image.BICUBIC))
    save(glow_under(sp, 8, 1.25), "slash_spiral.png")
    save(glow_under(arc_layer(PAL_INK, half=62.0, T=214.0, gap=0.30, solid=0.72, splatter=64), 9, 1.15), "slash_ink_crescent.png")
    fe = arc_layer(PAL_GOLD, half=50.0, T=120.0, gap=0.74, splatter=20)
    pd = petal_shape(96, 210)
    for i in range(13):
        ang = math.radians(-46 + i * 7.6)
        rr = 640.0
        layer = new()
        pet = pd.resize((int(pd.width * 0.52), int(pd.height * 0.52)), Image.LANCZOS)
        sx, sy = 512 + math.sin(ang) * rr, 890 - math.cos(ang) * rr
        layer.paste(pet, (int(sx - pet.width / 2), int(sy - pet.height * 0.3)), pet)
        layer = layer.rotate(-math.degrees(ang) * 0.5, resample=Image.BICUBIC)
        fe = Image.alpha_composite(fe, layer)
    save(glow_under(fe, 8, 1.25), "slash_feather.png")
    save(glow_under(arc_layer(PAL_JADE, half=56.0, T=150.0, gap=0.44, jag=0.062, jag_freq=1.4, seed=21.0, splatter=64, flare=0.3), 8, 1.3),
         "slash_dragon_jade.png")
    pe = arc_layer(PAL_ROSE, half=56.0, T=134.0, gap=0.72, splatter=30)
    for i in range(16):
        layer = new()
        pet = pd.resize((int(pd.width * 0.36), int(pd.height * 0.36)), Image.LANCZOS).rotate(RND.uniform(0, 360), resample=Image.BICUBIC)
        sx, sy = RND.uniform(120, 900), RND.uniform(120, 620)
        layer.paste(pet, (int(sx), int(sy)), pet)
        pe = Image.alpha_composite(pe, layer)
    save(glow_under(pe, 8, 1.25), "slash_petal.png")
    save(glow_under(thrust_layer(PAL_CYAN, half_w=60.0), 8, 1.3), "slash_thrust_cyan.png")
    save(glow_under(thrust_layer(PAL_CRIMSON, half_w=72.0), 8, 1.3), "slash_thrust_crimson.png")
    tri = thrust_layer(PAL_GOLD, half_w=46.0, y_tail=150, y_tip=900)
    tri = compose_rot(tri, (-17.0, 0.0, 17.0), center=(512, 940))
    save(glow_under(tri, 8, 1.3), "slash_trident.png")

    # ---------------- 魔法 / 法术（19 张） ----------------
    save(bagua(PAL_GOLD), "magic_bagua_gold.png")
    save(bagua(PAL_CYAN), "magic_bagua_cyan.png")
    save(bagua(PAL_CRIMSON), "magic_bagua_crimson.png")
    save(hexagram(PAL_VIOLET), "magic_hexagram.png")
    save(talisman(PAL_THUNDER, seed=11), "magic_talisman_thunder.png")
    save(talisman(PAL_EMBER, seed=23), "magic_talisman_fire.png")
    save(lotus(PAL_FROST, n=12, layers=2), "magic_ice_lotus.png")
    save(swirl(PAL_EMBER, arms=4, turns=2.0, w1=84), "magic_flame_swirl.png")
    save(glow_under(cloud(PAL_POISON, n=34, sx=300, sy=190, blur=26, seed=3, bolts=0), 10, 1.1), "magic_poison_cloud.png")
    save(ghost_flame(PAL_GHOST, n=6, seed=5), "magic_ghost_flame.png")
    save(star_rain(PAL_THUNDER, n=66), "magic_star_rain.png")
    save(swirl(PAL_INK, arms=5, turns=1.8, w1=70, dots=90), "magic_ink_swirl.png")
    save(sword_array(PAL_GOLD, n=12), "magic_sword_array.png")
    orb_img = orb(PAL_CYAN, rings=True)
    ov = new()
    od = ImageDraw.Draw(ov)
    for i in range(28):
        ang = RND.uniform(0, math.tau)
        rr = RND.uniform(90, 470)
        s = RND.uniform(3, 9)
        sx, sy = 512 + math.cos(ang) * rr, 512 + math.sin(ang) * rr
        od.polygon([(sx, sy - s * 1.6), (sx + s * 0.8, sy), (sx, sy + s * 1.6), (sx - s * 0.8, sy)], fill=rgba(PAL_CYAN["core"], 0.92))
    orb_img = Image.alpha_composite(orb_img, ov.filter(ImageFilter.GaussianBlur(0.8)))
    orb_img = rays_under(orb_img, PAL_CYAN, n=12, r0=210, r1=430, wb=0.035, a=0.5)
    save(glow_under(orb_img, 10, 1.4), "magic_spirit_orb.png")
    save(moon_halo(PAL_GOLD), "magic_moon_halo.png")
    save(glow_under(cloud(PAL_VIOLET, n=30, sx=260, sy=260, blur=30, seed=8), 8, 1.15), "magic_smoke_curtain.png")
    # 落花阵：旋转花瓣 + 环形花瓣散落
    ps = new()
    ring_l = ring_gradient(PAL_ROSE, 0.30, 0.42, 360, gap=0.55)
    ps = Image.alpha_composite(ps, ring_l)
    for i in range(24):
        layer = new()
        pet = pd.resize((int(pd.width * 0.40), int(pd.height * 0.40)), Image.LANCZOS).rotate(RND.uniform(0, 360), resample=Image.BICUBIC)
        ang = i * math.tau / 24 + RND.uniform(-0.1, 0.1)
        rr = RND.uniform(180, 460)
        sx, sy = 512 + math.cos(ang) * rr - pet.width / 2, 512 + math.sin(ang) * rr - pet.height / 2
        layer.paste(pet, (int(sx), int(sy)), pet)
        ps = Image.alpha_composite(ps, layer)
    ps = scatter_dots(ps, PAL_ROSE, 60, 120, 500, (2.0, 7.0))
    save(glow_under(ps, 8, 1.25), "magic_petal_storm.png")
    save(glow_under(cloud(PAL_THUNDER, n=32, sx=320, sy=150, blur=24, seed=13, bolts=3), 10, 1.25), "magic_thunder_storm.png")
    tj = bagua(PAL_INK, dots=0)
    tj = Image.composite(tj, new(), Image.new("L", (SIZE, SIZE), 255))
    save(tj, "magic_taiji_ink.png")

    # ---------------- 近战 / 打击（11 张） ----------------
    save(punch_burst(PAL_GOLD), "melee_punch_burst.png")
    save(shockwave(PAL_GOLD, flat=0.46), "melee_punch_ring.png")
    save(palm_qi(PAL_JADE), "melee_palm_qi.png")
    save(ground_crack(PAL_EMBER, cracks=14, seed=4), "melee_ground_crack.png")
    save(dust_dash(seed=2), "melee_dust_dash.png")
    save(shockwave(PAL_WIND, flat=0.42, r_in=0.56, r_out=0.94), "melee_shockwave.png")
    save(star_flash(PAL_GOLD, star=1.0), "melee_fist_impact.png")
    save(kick_layers(PAL_EMBER, PAL_FLAME), "melee_kick_arc.png")
    save(guard_spark(PAL_GOLD, PAL_WIND, seed=6), "melee_guard_spark.png")
    save(star_flash(PAL_FROST, star=1.35, ring=True), "melee_parry_flash.png")
    save(ink_splat(PAL_GOLD, seed=7), "melee_ink_splat.png")

    contact_sheet()


def contact_sheet():
    names = sorted(n for n in os.listdir(OUT) if n.endswith(".png") and not n.startswith("_"))
    cols, cell = 10, 192
    rows = (len(names) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * cell, rows * cell), (18, 14, 24))
    for i, n in enumerate(names):
        im = Image.open(os.path.join(OUT, n)).convert("RGBA")
        bg = Image.new("RGBA", (cell, cell), (18, 14, 24, 255))
        r = im.resize((cell, cell), Image.LANCZOS)
        bg = Image.alpha_composite(bg, r)
        sheet.paste(bg.convert("RGB"), ((i % cols) * cell, (i // cols) * cell))
    p = os.path.join(OUT, "_pack_sheet.png")
    sheet.save(p)
    print("sheet", p, "count", len(names), flush=True)


if __name__ == "__main__":
    main()