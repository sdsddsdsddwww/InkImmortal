# -*- coding: utf-8 -*-
"""墨金·书法斩 —— 近战刀光/冲击贴图（纯 Pillow 程序生成，原创，无第三方版权素材）

参考 Mythic Slash VFX 的「Ink & Gold / Calligraphy」流派气质自研：
  金边 + 墨体 + 飞白干笔 + 溅墨，暗夜地牢里用加色混合直接发光。
输出到 assets/vfx/slash/：
  slash_gold.png   墨金横斩（金边墨体飞白弧）
  slash_cyan.png   青霜剑弧
  slash_heavy.png  重劈·金焰宽弧（鞭腿 / 突刺终结）
  slash_ring.png   回旋斩 310° 环弧
  slash_thrust.png 突刺·枪芒（竖直，+Y 为锋尖）
  ink_burst.png    命中墨爆（拳脚落点）
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter

OUT = r"E:\GODOT\InkImmortal\assets\vfx\slash"
os.makedirs(OUT, exist_ok=True)
random.seed(20261227)


def smooth(a, b, x):
    if a == b:
        return 0.0 if x < a else 1.0
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3.0 - 2.0 * t)


def lerp3(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


def make_noise(n, passes=2):
    arr = [random.random() for _ in range(n)]
    for _ in range(passes):
        arr = [(arr[i - 1] + arr[i] * 2.0 + arr[(i + 1) % n]) * 0.25 for i in range(n)]
    return arr


def save(img, name):
    img.save(os.path.join(OUT, name))
    print("saved", name, img.size)


# ---- 配色（0..1）----
PAL_GOLD = {"body": (0.10, 0.07, 0.05), "mid": (0.86, 0.60, 0.20), "rim": (1.00, 0.84, 0.42), "core": (1.00, 0.97, 0.86)}
PAL_CYAN = {"body": (0.04, 0.10, 0.17), "mid": (0.26, 0.70, 0.95), "rim": (0.68, 0.94, 1.00), "core": (0.95, 1.00, 1.00)}
PAL_FLAME = {"body": (0.16, 0.05, 0.04), "mid": (0.95, 0.45, 0.16), "rim": (1.00, 0.80, 0.36), "core": (1.00, 0.97, 0.82)}
PAL_INK = {"body": (0.10, 0.09, 0.10), "mid": (0.32, 0.28, 0.26), "rim": (0.92, 0.74, 0.38), "core": (1.00, 0.92, 0.70)}


def gen_arc(name, pal=PAL_GOLD, size=768, cx=384, cy=890, R=640, T=160, half=52.0, ring=False,
            gap_strength=0.82, splatter=26):
    """弧光：圆心在 (cx, cy)，弧顶朝 +Y（画布上方），半张角 half（度）。ring=True 时为居中圆环。"""
    half_r = math.radians(half)
    nf = make_noise(512, 2)
    nc = make_noise(96, 2)
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    if ring:
        x0, y0, x1, y1 = 0, 0, size - 1, size - 1
    else:
        x0 = max(0, int(cx - R - 2))
        x1 = min(size - 1, int(cx + R + 2))
        y0 = max(0, int(cy - R - 2))
        y1 = min(size - 1, int(cy - R + T + 4))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            dx = x - cx
            dy = cy - y
            phi = math.atan2(dx, dy)
            if phi < -half_r or phi > half_r:
                continue
            r = math.sqrt(dx * dx + dy * dy)
            if r > R + 1.5 or r < R - T - 1.0:
                continue
            u = phi / half_r
            shape = math.cos(u * math.pi * 0.5) ** 1.35 if not ring else math.cos(u * math.pi * 0.5) ** 0.9
            th = T * shape
            if th < 1.2:
                continue
            inner = R - th
            if r < inner:
                continue
            v = (r - inner) / th
            a = smooth(0.0, 0.40, v)
            edge = R - r
            if edge < 2.2:
                a *= max(0.0, edge / 2.2)
            if a <= 0.004:
                continue
            c = lerp3(pal["body"], pal["mid"], smooth(0.34, 0.62, v))
            c = lerp3(c, pal["rim"], smooth(0.64, 0.88, v))
            c = lerp3(c, pal["core"], smooth(0.92, 0.995, v))
            # 飞白干笔：沿笔势方向的细条状断墨，靠笔尾（|u| 大）更明显，不伤金边
            rim_w = smooth(0.82, 0.56, v)
            fade_u = 1.0 - abs(u) * 0.45
            k = int((u * 0.5 + 0.5) * 511) % 512
            s_fine = nf[(k * 7 + int(v * 5)) % 512]
            s_coarse = nc[(k + int(v * 2)) % 96]
            gap = smooth(0.50, 0.72, s_fine) * 0.55 + smooth(0.54, 0.74, s_coarse) * 0.45
            a *= 1.0 - gap * gap_strength * rim_w * fade_u
            px[x, y] = (int(c[0] * 255), int(c[1] * 255), int(c[2] * 255), int(max(0.0, min(1.0, a)) * 255))
    # 溅墨：弧外缘碎点
    ov = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    dr = ImageDraw.Draw(ov)
    for i in range(splatter):
        ang = random.uniform(-half_r * 1.04, half_r * 1.04) if not ring else random.uniform(-math.pi, math.pi)
        rr = R + random.uniform(-T * 1.35, 46.0)
        sx = cx + math.sin(ang) * rr
        sy = cy - math.cos(ang) * rr
        s = random.uniform(1.4, 6.0)
        col = pal["rim"] if i % 3 else pal["mid"]
        al = random.randint(120, 235)
        dr.ellipse([sx - s, sy - s, sx + s, sy + s], fill=(int(col[0] * 255), int(col[1] * 255), int(col[2] * 255), al))
    img = Image.alpha_composite(img, ov.filter(ImageFilter.GaussianBlur(0.6)))
    save(img, name)


def gen_thrust(name="slash_thrust.png", pal=PAL_GOLD, size=768, y_tail=96, y_tip=704):
    """竖直枪芒：+Y 为锋尖，尾部有墨溅与飞白。"""
    nf = make_noise(400, 2)
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    cx = size * 0.5
    span = float(y_tip - y_tail)
    for y in range(y_tail - 6, y_tip + 6):
        t = (y - y_tail) / span            # 0 尾端 → 1 锋尖
        if t < -0.02 or t > 1.02:
            continue
        tt = max(0.0, min(1.0, t))
        rise = smooth(0.0, 0.26, tt) ** 0.7
        fall = (1.0 - tt) ** 1.12
        w = 46.0 * rise * fall + 0.8
        for x in range(int(cx - w - 3), int(cx + w + 3) + 1):
            dx = abs(x - cx)
            if dx > w + 1.2:
                continue
            v = dx / max(w, 0.001)          # 0 中轴 → 1 外缘
            a = (1.0 - smooth(0.42, 1.0, v) * 0.94)
            a *= smooth(0.0, 8.0, w - dx + 1.0)
            if a <= 0.004:
                continue
            c = lerp3(pal["mid"], pal["body"], smooth(0.25, 0.72, v))
            c = lerp3(c, pal["rim"], smooth(0.55, 0.86, v))
            c = lerp3(c, pal["core"], smooth(0.86, 0.985, v))
            # 纵向飞白
            k = int((tt * 0.9 + v * 0.1) * 399) % 400
            s = nf[(k * 3 + int(v * 22)) % 400]
            a *= 1.0 - smooth(0.52, 0.75, s) * 0.55 * (1.0 - tt * 0.5) * smooth(0.9, 0.5, v)
            px[x, y] = (int(c[0] * 255), int(c[1] * 255), int(c[2] * 255), int(max(0.0, min(1.0, a)) * 255))
    # 尾部墨溅
    ov = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    dr = ImageDraw.Draw(ov)
    for i in range(34):
        ang = random.uniform(0, math.tau)
        rr = random.uniform(6, 58)
        sx = cx + math.cos(ang) * rr
        sy = y_tail + random.uniform(-26, 52) + math.sin(ang) * rr * 0.6
        s = random.uniform(1.4, 5.2)
        col = pal["rim"] if i % 3 else pal["mid"]
        al = random.randint(110, 220)
        dr.ellipse([sx - s, sy - s, sx + s, sy + s], fill=(int(col[0] * 255), int(col[1] * 255), int(col[2] * 255), al))
    img = Image.alpha_composite(img, ov.filter(ImageFilter.GaussianBlur(0.6)))
    save(img, name)


def gen_ink_burst(name="ink_burst.png", size=512):
    """命中墨爆：墨色放射芒 + 金圈 + 金屑。"""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    c = size * 0.5
    R = c - 4.0
    for y in range(size):
        for x in range(size):
            dx = x - c
            dy = y - c
            rn = math.sqrt(dx * dx + dy * dy) / R
            if rn > 1.0:
                continue
            # 墨核 → 金环（rn 0.30~0.46）→ 外晕
            ao = smooth(1.0, 0.30, rn) * 0.92
            col = lerp3((0.20, 0.13, 0.09), (0.98, 0.80, 0.40), smooth(0.16, 0.40, rn))
            col = lerp3(col, (0.90, 0.42, 0.12), smooth(0.44, 0.70, rn))
            ao *= 1.0 - smooth(0.52, 0.98, rn) * 0.85
            if rn < 0.14:
                col = lerp3(col, (1.0, 0.97, 0.86), smooth(0.14, 0.0, rn))
                ao = max(ao, smooth(0.16, 0.02, rn))
            px[x, y] = (int(col[0] * 255), int(col[1] * 255), int(col[2] * 255), int(max(0.0, min(1.0, ao)) * 255))
    ov = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    dr = ImageDraw.Draw(ov)
    # 放射墨芒
    for i in range(26):
        ang = random.uniform(0, math.tau) if i > 5 else -math.pi * 0.5 + (i - 2) * 0.42
        L = R * random.uniform(0.50, 0.98)
        wb = R * random.uniform(0.030, 0.075)
        ca, sa = math.cos(ang), math.sin(ang)
        tip = (c + ca * L, c + sa * L)
        b1 = (c + ca * R * 0.12 - sa * wb, c + sa * R * 0.12 + ca * wb)
        b2 = (c + ca * R * 0.12 + sa * wb, c + sa * R * 0.12 - ca * wb)
        dr.polygon([b1, tip, b2], fill=(24, 18, 14, 235))
        # 金边细线
        dr.line([b1, tip], fill=(255, 205, 110, 210), width=2)
        dr.line([b2, tip], fill=(255, 190, 90, 150), width=1)
    for i in range(30):
        ang = random.uniform(0, math.tau)
        rr = R * random.uniform(0.42, 1.0)
        sx = c + math.cos(ang) * rr
        sy = c + math.sin(ang) * rr
        s = random.uniform(1.5, 5.0)
        dr.ellipse([sx - s, sy - s, sx + s, sy + s], fill=(255, random.randint(190, 235), random.randint(90, 150), random.randint(150, 240)))
    img = Image.alpha_composite(img, ov.filter(ImageFilter.GaussianBlur(0.5)))
    save(img, name)


def contact_sheet():
    names = ["slash_gold.png", "slash_cyan.png", "slash_heavy.png", "slash_ring.png", "slash_thrust.png", "ink_burst.png"]
    cell = 256
    sheet = Image.new("RGB", (cell * 3, cell * 2), (16, 12, 22))
    for i, n in enumerate(names):
        im = Image.open(os.path.join(OUT, n)).convert("RGBA").resize((cell, cell), Image.LANCZOS)
        bg = Image.new("RGBA", (cell, cell), (16, 12, 22, 255))
        # 贴近游戏里的加色混合观感
        px = im.load()
        bgp = bg.load()
        for y in range(cell):
            for x in range(cell):
                r, g, b, a = px[x, y]
                f = a / 255.0
                br, bgc, bb, _ = bgp[x, y]
                bgp[x, y] = (min(255, int(br + r * f)), min(255, int(bgc + g * f)), min(255, int(bb + b * f)), 255)
        sheet.paste(bg.convert("RGB"), ((i % 3) * cell, (i // 3) * cell))
    p = os.path.join(OUT, "_preview_sheet.png")
    sheet.save(p)
    print("sheet", p)


if __name__ == "__main__":
    gen_arc("slash_gold.png", PAL_GOLD, half=54.0, T=160, gap_strength=0.82)
    gen_arc("slash_cyan.png", PAL_CYAN, half=46.0, T=120, gap_strength=0.70)
    gen_arc("slash_heavy.png", PAL_FLAME, half=40.0, T=220, gap_strength=0.66, splatter=36)
    gen_arc("slash_ring.png", PAL_INK, size=768, cx=384, cy=384, R=326, T=104, half=156.0, ring=True, gap_strength=0.72, splatter=44)
    gen_thrust("slash_thrust.png", PAL_GOLD)
    gen_ink_burst("ink_burst.png")
    contact_sheet()