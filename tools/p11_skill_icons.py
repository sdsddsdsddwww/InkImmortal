# -*- coding: utf-8 -*-
"""P11 技能图标生成：四职业 × 4 技能 + 普攻 + 闪避（128x128 RGBA，赛博修仙霓虹徽章风）"""
import os, sys, math, random
sys.path.insert(0, r"E:\GODOT\pylibs")
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUT = r"E:\GODOT\InkImmortal\assets\ui\skills"
os.makedirs(OUT, exist_ok=True)
FONT_BRUSH = r"E:\GODOT\InkImmortal\assets\fonts\MaShanZheng-Regular.ttf"
FONT_SLIM = r"E:\GODOT\InkImmortal\assets\fonts\ZCOOLXiaoWei-Regular.ttf"

S = 512  # 超采样画布


def hex2rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(3))


def rgba(c, a=255):
    return (c[0], c[1], c[2], a)


def glow_layer(size, draw_fn, color, blur, alpha=255):
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    draw_fn(d, rgba(color, alpha))
    return im.filter(ImageFilter.GaussianBlur(blur))


def motif_slash(d, col, seed):
    """Q：月牙斩光"""
    cx, cy = S // 2, S // 2
    rnd = random.Random(seed)
    for k, (r, w, a0, a1) in enumerate([(188, 26, 200, 300), (150, 14, 225, 275), (196, 10, 40, 120)]):
        bbox = [cx - r, cy - r, cx + r, cy + r]
        d.arc(bbox, a0, a1, fill=col, width=w)
    for _ in range(7):
        ang = rnd.uniform(0, math.tau)
        rr = rnd.uniform(120, 220)
        px, py = cx + math.cos(ang) * rr, cy + math.sin(ang) * rr
        s = rnd.uniform(4, 9)
        d.line([(px - s, py), (px + s, py)], fill=col, width=4)
        d.line([(px, py - s), (px, py + s)], fill=col, width=4)


def motif_vortex(d, col, seed):
    """E：法阵 / 引力阱"""
    cx, cy = S // 2, S // 2
    for r, w in [(200, 8), (156, 5), (96, 4)]:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=col, width=w)
    rnd = random.Random(seed)
    for i in range(8):
        ang = i * math.tau / 8 + 0.3
        px, py = cx + math.cos(ang) * 200, cy + math.sin(ang) * 200
        d.ellipse([px - 12, py - 12, px + 12, py + 12], fill=col)
    for i in range(3):
        r = 176 - i * 34
        d.arc([cx - r, cy - r, cx + r, cy + r], 30 + i * 110, 150 + i * 110, fill=col, width=14)


def motif_cross(d, col, seed):
    """R：交叉斩 / 雷弧"""
    cx, cy = S // 2, S // 2
    d.line([(cx - 170, cy - 170), (cx + 170, cy + 170)], fill=col, width=28)
    d.line([(cx + 170, cy - 170), (cx - 170, cy + 170)], fill=col, width=28)
    d.line([(cx - 180, cy + 60), (cx + 180, cy - 60)], fill=col, width=12)
    d.ellipse([cx - 210, cy - 210, cx + 210, cy + 210], outline=col, width=6)
    for a in (45, 135, 225, 315):
        ang = math.radians(a)
        px, py = cx + math.cos(ang) * 210, cy + math.sin(ang) * 210
        d.ellipse([px - 9, py - 9, px + 9, py + 9], fill=col)


def motif_domain(d, col, seed):
    """Shift：领域法阵（六芒/八卦射线）"""
    cx, cy = S // 2, S // 2
    for r, w in [(212, 7), (176, 4)]:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=col, width=w)
    for i in range(2):
        tri = []
        for k in range(3):
            ang = -math.pi / 2 + i * math.pi / 3 + k * math.tau / 3
            tri.append((cx + math.cos(ang) * 178, cy + math.sin(ang) * 178))
        d.polygon(tri, outline=col, width=8)
    for i in range(16):
        ang = i * math.tau / 16
        d.line([(cx + math.cos(ang) * 184, cy + math.sin(ang) * 184),
                (cx + math.cos(ang) * 210, cy + math.sin(ang) * 210)], fill=col, width=6)


MOTIFS = [motif_slash, motif_vortex, motif_cross, motif_domain]

SKILLS = {
    "sword": [("气", "38e8ff"), ("剑", "6cf2ff"), ("拔", "9ff6ff"), ("域", "5ce8ff")],
    "mage": [("雷", "b98cff"), ("涡", "9b5cff"), ("霜", "7ad8ff"), ("星", "ff8a3d")],
    "ferry": [("钩", "35f5a8"), ("灯", "52ffbe"), ("鬼", "2be89a"), ("冥", "2aff9e")],
    "warrior": [("炎", "ff6a3a"), ("崩", "ff8b38"), ("旋", "ff4530"), ("王", "ff2a44")],
}
EXTRAS = [("basic_sword", "剑", "38e8ff", 1), ("basic_mage", "法", "c07aff", 0), ("basic_ferry", "镰", "35f5a8", 2),
          ("basic_warrior", "刃", "ff6a3a", 0), ("dash", "闪", "8fe6c8", 1)]


def rounded(d, box, r, **kw):
    d.rounded_rectangle(box, radius=r, **kw)


def make_icon(glyph, color_hex, slot, path, seed=0):
    col = hex2rgb(color_hex)
    hot = mix(col, (255, 255, 255), 0.72)
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    # 背景板
    bg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bg)
    rounded(bd, [10, 10, S - 10, S - 10], 58, fill=rgba(mix(col, (6, 8, 16), 0.90), 255))
    grad = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grad)
    for y in range(14, S - 14):
        t = abs((y - S / 2) / (S / 2))
        gd.line([(14, y), (S - 14, y)], fill=rgba(mix(col, (10, 12, 24), 0.42 + 0.5 * t), int(72 + 90 * (1 - t))))
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).rounded_rectangle([10, 10, S - 10, S - 10], radius=58, fill=255)
    im.paste(Image.alpha_composite(bg, grad), (0, 0), mask)

    # 扫描线
    sc = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sc)
    for y in range(18, S - 18, 12):
        sd.line([(18, y), (S - 18, y)], fill=(0, 0, 0, 42), width=2)
    clipped = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    clipped.paste(sc, (0, 0), mask)
    im = Image.alpha_composite(im, clipped)

    # 中心辉光 + 纹样
    halo = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo)
    hd.ellipse([70, 70, S - 70, S - 70], fill=rgba(col, 120))
    halo = halo.filter(ImageFilter.GaussianBlur(60))
    hc = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    hc.paste(halo, (0, 0), mask)
    im = Image.alpha_composite(im, hc)

    motif = MOTIFS[slot % len(MOTIFS)]
    m_glow = glow_layer(S, lambda d, c: motif(d, c, seed), col, 10, 170)
    m_line = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    motif(ImageDraw.Draw(m_line), rgba(mix(col, (255, 255, 255), 0.25), 215), seed)
    clipped = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    clipped.paste(Image.alpha_composite(m_glow, m_line), (0, 0), mask)
    im = Image.alpha_composite(im, clipped)

    # 字形阴影 / 发光 / 主体
    font = ImageFont.truetype(FONT_BRUSH, 286)
    tmp = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    td = ImageDraw.Draw(tmp)
    bb = td.textbbox((0, 0), glyph, font=font)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    tx, ty = (S - tw) // 2 - bb[0], (S - th) // 2 - bb[1] - 6

    def draw_glyph(d, c):
        d.text((tx, ty), glyph, font=font, fill=c, stroke_width=6, stroke_fill=c)

    sh = glow_layer(S, draw_glyph, (0, 0, 0), 0, 0)
    shd = ImageDraw.Draw(sh)
    shd.text((tx + 8, ty + 10), glyph, font=font, fill=(0, 0, 0, 200), stroke_width=8, stroke_fill=(0, 0, 0, 200))
    sh = sh.filter(ImageFilter.GaussianBlur(10))
    im = Image.alpha_composite(im, sh)
    gl = glow_layer(S, draw_glyph, mix(col, (255, 255, 255), 0.35), 16, 255)
    gl2 = glow_layer(S, draw_glyph, col, 30, 230)
    im = Image.alpha_composite(im, Image.alpha_composite(gl2, gl))
    gl3 = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(gl3).text((tx, ty), glyph, font=font, fill=rgba(hot, 255), stroke_width=5, stroke_fill=rgba(mix(col, (255, 255, 255), 0.85), 255))
    gl3 = gl3.filter(ImageFilter.GaussianBlur(0.8))
    im = Image.alpha_composite(im, gl3)

    # 外框（霓虹描边 + 金属内框）
    fr = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fr)
    fd.rounded_rectangle([8, 8, S - 8, S - 8], radius=60, outline=rgba(mix(col, (255, 255, 255), 0.35), 255), width=10)
    fd.rounded_rectangle([26, 26, S - 26, S - 26], radius=48, outline=rgba((196, 154, 82), 150), width=4)
    fr = Image.alpha_composite(fr.filter(ImageFilter.GaussianBlur(8)), fr)
    im = Image.alpha_composite(im, fr)

    # 四角铆钉
    cd = ImageDraw.Draw(im)
    for (px, py) in [(64, 64), (S - 64, 64), (64, S - 64), (S - 64, S - 64)]:
        cd.ellipse([px - 9, py - 9, px + 9, py + 9], fill=rgba(mix(col, (255, 255, 255), 0.5), 255))

    out = im.resize((128, 128), Image.LANCZOS)
    out.save(path)
    return out


if __name__ == "__main__":
    n = 0
    for cid, arr in SKILLS.items():
        for i, (g, c) in enumerate(arr):
            make_icon(g, c, i, os.path.join(OUT, "%s_%d.png" % (cid, i)), seed=n)
            n += 1
    for name, g, c, slot in EXTRAS:
        make_icon(g, c, slot, os.path.join(OUT, "%s.png" % name), seed=n)
        n += 1
    # 锁定遮罩：暗色 + 斜纹 + 锁形
    lock = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ld = ImageDraw.Draw(lock)
    ld.rounded_rectangle([10, 10, S - 10, S - 10], radius=58, fill=(6, 8, 14, 200))
    for x in range(-S, S, 34):
        ld.line([(x, 0), (x + S, S)], fill=(140, 150, 170, 46), width=8)
    lock = lock.resize((128, 128), Image.LANCZOS)
    lock.save(os.path.join(OUT, "_lock.png"))
    print("icons done:", n + 1)
