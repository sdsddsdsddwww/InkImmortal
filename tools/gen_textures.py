"""Generate hand-drawn style 2D textures for InkImmortal with Pillow.

Outputs (assets/textures):
  paper.png          宣纸纹理（UI/背景）
  stone_floor.png    石板地面（平铺）
  bagua_disc.png     八卦台地面贴图
  ink_slash.png      青白月牙剑气
  ink_splat.png      墨点/墨爆
  soft_circle.png    柔光圆
  glow_ring.png      环形光环
  menu_bg.jpg        主菜单背景（由概念图缩放）
  hero_sheet.jpg     角色转面（由概念图缩放）
Run:  PYTHONPATH=E:/GODOT/pylibs python tools/gen_textures.py
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = "E:/GODOT/InkImmortal"
TEX = os.path.join(ROOT, "assets", "textures")
CONCEPT = os.path.join(ROOT, "docs", "design", "concept")
os.makedirs(TEX, exist_ok=True)
random.seed(20261226)


def save(im, name):
    p = os.path.join(TEX, name)
    im.save(p)
    print("TEX", name, im.size, im.mode, os.path.getsize(p))


def add_grain(im, strength=10, alpha=60):
    """Overlay luminance noise on RGB(A) image."""
    noise = Image.effect_noise(im.size, strength).convert("L")
    overlay = Image.merge("RGB", (noise, noise, noise))
    base = im.convert("RGB")
    mixed = Image.blend(base, overlay, alpha / 255.0 * 1.6)
    if im.mode == "RGBA":
        mixed.putalpha(im.getchannel("A"))
    return mixed


# ---------------------------------------------------------------------------
def gen_paper():
    W = H = 512
    base = Image.new("RGB", (W, H), (243, 234, 214))
    dr = ImageDraw.Draw(base, "RGBA")
    for _ in range(900):
        x = random.randint(0, W)
        y = random.randint(0, H)
        ln = random.randint(8, 46)
        ang = random.uniform(-0.45, 0.45) + (math.pi / 2 if random.random() < 0.35 else 0)
        x2 = x + math.cos(ang) * ln
        y2 = y + math.sin(ang) * ln
        shade = random.choice([(255, 250, 238), (206, 190, 160), (255, 255, 250)])
        dr.line([(x, y), (x2, y2)], fill=shade + (random.randint(10, 26),), width=1)
    for _ in range(26):
        x, y = random.randint(0, W), random.randint(0, H)
        r = random.randint(20, 70)
        dr.ellipse([x - r, y - r, x + r, y + r], fill=(212, 196, 165, 7))
    base = base.filter(ImageFilter.GaussianBlur(0.35))
    base = add_grain(base, 8, 40)
    save(base, "paper.png")


def gen_stone_floor():
    W = H = 512
    im = Image.new("RGB", (W, H), (214, 202, 176))
    dr = ImageDraw.Draw(im, "RGBA")
    n = 4
    cell = W // n
    for gy in range(n):
        for gx in range(n):
            off = (cell // 2) if gy % 2 else 0
            x0 = gx * cell + off
            y0 = gy * cell
            col = random.choice([(214, 202, 176), (206, 193, 166), (220, 209, 184), (200, 188, 162)])
            for ox in (-W, 0, W):
                dr.rectangle([x0 + ox + 3, y0 + 3, x0 + ox + cell - 3, y0 + cell - 3], fill=col + (255,))
            # cracks / speckles
            for _ in range(5):
                px = x0 + random.randint(12, cell - 12)
                py = y0 + random.randint(12, cell - 12)
                dr.line([(px, py), (px + random.randint(-14, 14), py + random.randint(-14, 14))],
                        fill=(120, 108, 88, 60), width=1)
    # seams
    for gy in range(n + 1):
        y = gy * cell
        dr.line([(0, y), (W, y)], fill=(92, 82, 68, 150), width=4)
        dr.line([(0, y + 4), (W, y + 4)], fill=(255, 250, 236, 46), width=2)
    for gy in range(n):
        off = (cell // 2) if gy % 2 else 0
        for gx in range(n + 1):
            x = gx * cell + off
            dr.line([(x, gy * cell), (x, (gy + 1) * cell)], fill=(92, 82, 68, 150), width=4)
            dr.line([(x + 4, gy * cell), (x + 4, (gy + 1) * cell)], fill=(255, 250, 236, 40), width=2)
    # moss specks in corners
    for _ in range(40):
        x, y = random.randint(0, W), random.randint(0, H)
        r = random.randint(1, 4)
        dr.ellipse([x - r, y - r, x + r, y + r], fill=(92, 130, 92, random.randint(30, 90)))
    im = add_grain(im, 12, 46)
    save(im, "stone_floor.png")


def gen_bagua_disc():
    S = 1024
    SS = 2
    W = S * SS
    cx = cy = W // 2
    im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im, "RGBA")

    def circle(r, fill=None, outline=None, width=1):
        dr.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill, outline=outline, width=width)

    # stone disc
    circle(W * 0.49, fill=(203, 188, 157, 255))
    circle(W * 0.445, fill=(188, 172, 141, 255))
    circle(W * 0.435, fill=(205, 190, 159, 255))
    # subtle radial stone joints
    for i in range(16):
        a = i * math.tau / 16
        dr.line([(cx + math.cos(a) * W * 0.30, cy + math.sin(a) * W * 0.30),
                 (cx + math.cos(a) * W * 0.435, cy + math.sin(a) * W * 0.435)], fill=(120, 106, 84, 70), width=SS * 2)
    circle(W * 0.49, outline=(34, 33, 38, 255), width=SS * 12)
    circle(W * 0.462, outline=(34, 33, 38, 200), width=SS * 4)
    circle(W * 0.452, outline=(184, 58, 44, 220), width=SS * 5)

    # trigram ring
    trigrams = [  # (bottom, middle, top) bits, 1 solid / 0 broken
        (1, 1, 1), (1, 1, 0), (1, 0, 1), (1, 0, 0),
        (0, 1, 1), (0, 1, 0), (0, 0, 1), (0, 0, 0),
    ]
    for i, bits in enumerate(trigrams):
        ang = i * math.tau / 8 - math.pi / 2
        for j, bit in enumerate(bits):  # j=0 inner, 2 outer
            rad = W * (0.315 + j * 0.043)
            bar_len = W * 0.105
            bar_h = W * 0.017
            px = cx + math.cos(ang) * rad
            py = cy + math.sin(ang) * rad
            # tangent direction
            tx, ty = -math.sin(ang), math.cos(ang)
            nx, ny = math.cos(ang), math.sin(ang)
            col = (36, 35, 42, 235) if i not in (3, 7) else (156, 48, 38, 235)
            if bit == 1:
                segs = [(-bar_len / 2, bar_len / 2)]
            else:
                segs = [(-bar_len / 2, -bar_len * 0.13), (bar_len * 0.13, bar_len / 2)]
            for a0, a1 in segs:
                pts = []
                for (u, v) in ((a0, -bar_h), (a1, -bar_h), (a1, bar_h), (a0, bar_h)):
                    pts.append((px + tx * u + nx * v, py + ty * u + ny * v))
                dr.polygon(pts, fill=col)

    # decorative arcs between trigrams
    for i in range(8):
        a = i * math.tau / 8 + math.tau / 16 - math.pi / 2
        r0, r1 = W * 0.305, W * 0.437
        dr.arc([cx - r1, cy - r1, cx + r1, cy + r1], math.degrees(a) - 9, math.degrees(a) + 9,
               fill=(178, 56, 44, 180), width=SS * 4)
        px = cx + math.cos(a) * W * 0.415
        py = cy + math.sin(a) * W * 0.415
        circle_pts = [px - W * 0.012, py - W * 0.012, px + W * 0.012, py + W * 0.012]
        dr.ellipse(circle_pts, fill=(61, 143, 122, 230))

    # inner rings
    circle(W * 0.288, fill=(196, 180, 148, 255))
    circle(W * 0.285, outline=(36, 35, 42, 235), width=SS * 7)
    circle(W * 0.268, outline=(36, 35, 42, 160), width=SS * 3)

    # taiji
    R = W * 0.245
    circle(R, fill=(239, 230, 212, 255), outline=(30, 29, 35, 255), width=SS * 9)
    # ink half (left half via pieslice)
    dr.pieslice([cx - R, cy - R, cx + R, cy + R], 90, 270, fill=(32, 31, 38, 255))
    # top small half circle (light) in ink half? standard: yin-yang rotated
    r2 = R / 2
    dr.pieslice([cx - r2, cy - R, cx + r2, cy], 270, 90, fill=(239, 230, 212, 255))  # top bulge light
    # actually draw explicit: light head on top half? we drew ink left; keep classic vertical arrangement
    # redo cleanly:
    dr.pieslice([cx - R, cy - R, cx + R, cy + R], 90, 270, fill=(32, 31, 38, 255))
    dr.pieslice([cx - r2, cy - R, cx + r2, cy], 270, 90, fill=(239, 230, 212, 255))
    dr.pieslice([cx - r2, cy, cx + r2, cy + R], 90, 270, fill=(32, 31, 38, 255))
    circle(r2 * 0.34, fill=(32, 31, 38, 255))  # dot in light (top)
    # move dot: top circle center is cy - r2
    dr.ellipse([cx - r2 * 0.36, cy - r2 - r2 * 0.36, cx + r2 * 0.36, cy - r2 + r2 * 0.36], fill=(32, 31, 38, 255))
    dr.ellipse([cx - r2 * 0.36, cy + r2 - r2 * 0.36, cx + r2 * 0.36, cy + r2 + r2 * 0.36], fill=(239, 230, 212, 255))
    circle(R, outline=(30, 29, 35, 255), width=SS * 9)

    # cloud scrolls in the outer ring
    for i in range(4):
        a = i * math.tau / 4 + math.pi / 4
        px = cx + math.cos(a) * W * 0.466
        py = cy + math.sin(a) * W * 0.466
        rr = W * 0.020
        dr.ellipse([px - rr, py - rr, px + rr, py + rr], fill=(61, 143, 122, 240), outline=(30, 29, 35, 255), width=SS * 3)

    im = im.resize((S, S), Image.LANCZOS)
    # grain overlay inside alpha
    rgb = add_grain(im, 10, 36)
    rgb.putalpha(im.getchannel("A"))
    save(rgb, "bagua_disc.png")


def gen_ink_slash():
    W, H = 512, 256
    SS = 2
    im = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im, "RGBA")
    # crescent convex to +X: outer arc centre left, inner arc centre left+offset
    cy = H * SS // 2
    cxo = 70 * SS
    Ro = 200 * SS
    cxi = 10 * SS
    Ri = 200 * SS
    a0, a1 = math.radians(-58), math.radians(58)

    def arc_pts(cx, R, a_start, a_end, steps=48):
        pts = []
        for k in range(steps + 1):
            a = a_start + (a_end - a_start) * k / steps
            pts.append((cx + math.cos(a) * R, cy + math.sin(a) * R))
        return pts

    outer = arc_pts(cxo, Ro, a0, a1)
    inner = arc_pts(cxi, Ri, a1, a0)
    poly = outer + inner
    raw = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    d2 = ImageDraw.Draw(raw, "RGBA")
    d2.polygon(poly, fill=(255, 255, 255, 255))
    # taper the crescent ends by multiplying with a horizontal fade mask
    mask = Image.new("L", (W * SS, H * SS), 255)
    md = ImageDraw.Draw(mask)
    # stroke texture: cut a few dry-brush streaks ("飞白")
    for k in range(5):
        yy = cy + random.randint(-70, 70) * SS
        x0 = random.randint(90, 230) * SS
        md.line([(x0, yy), (x0 + random.randint(70, 150) * SS, yy + random.randint(-8, 8) * SS)],
                fill=random.randint(60, 150), width=random.randint(2, 5) * SS)
    raw.putalpha(Image.composite(raw.getchannel("A"), Image.new("L", raw.size, 0), mask))

    # color layers: outer cyan glow, mid teal, core white
    def colored(src, col):
        layer = Image.new("RGBA", src.size, col + (0,))
        layer.putalpha(src.getchannel("A"))
        return layer

    glow = colored(raw, (96, 224, 240)).filter(ImageFilter.GaussianBlur(10 * SS))
    mid = colored(raw, (150, 238, 250)).filter(ImageFilter.GaussianBlur(3 * SS))
    core = colored(raw, (255, 255, 255))
    # inner bright core: erode shape by scaling down around centroid-ish
    out = Image.new("RGBA", raw.size, (0, 0, 0, 0))
    for layer, a in ((glow, 200), (mid, 235), (core, 255)):
        tmp = layer.copy()
        tmp.putalpha(tmp.getchannel("A").point(lambda v: int(v * a / 255)))
        out = Image.alpha_composite(out, tmp)
    # hot inner core (narrower crescent)
    inner_raw = Image.new("RGBA", raw.size, (0, 0, 0, 0))
    d3 = ImageDraw.Draw(inner_raw, "RGBA")
    outer2 = arc_pts(cxo + 30 * SS, Ro - 22 * SS, a0 + 0.20, a1 - 0.20)
    inner2 = arc_pts(cxi + 30 * SS, Ri - 22 * SS, a1 - 0.20, a0 + 0.20)
    d3.polygon(outer2 + inner2, fill=(255, 255, 255, 255))
    hot = inner_raw.filter(ImageFilter.GaussianBlur(2 * SS))
    out = Image.alpha_composite(out, hot)
    out = out.resize((W, H), Image.LANCZOS)
    save(out, "ink_slash.png")


def gen_ink_splat():
    W = 256
    SS = 2
    im = Image.new("RGBA", (W * SS, W * SS), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im, "RGBA")
    cx = cy = W * SS // 2
    n = 26
    pts = []
    for i in range(n):
        a = i * math.tau / n
        base = 78 + 24 * math.sin(3 * a + 0.7) + 14 * math.sin(5 * a + 2.1) + random.randint(-10, 12)
        pts.append((cx + math.cos(a) * base * SS, cy + math.sin(a) * base * SS))
    dr.polygon(pts, fill=(28, 27, 34, 255))
    for _ in range(22):
        a = random.uniform(0, math.tau)
        r = random.uniform(84, 120) * SS
        rr = random.uniform(2, 9) * SS
        px, py = cx + math.cos(a) * r, cy + math.sin(a) * r
        dr.ellipse([px - rr, py - rr, px + rr, py + rr], fill=(28, 27, 34, random.randint(170, 255)))
    im = im.filter(ImageFilter.GaussianBlur(0.8 * SS))
    im = im.resize((W, W), Image.LANCZOS)
    save(im, "ink_splat.png")


def gen_radial(name, ring=False, size=256):
    SS = 2
    W = size * SS
    im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    px = im.load()
    c = W / 2
    for y in range(W):
        for x in range(W):
            d = math.hypot(x - c, y - c) / c
            if ring:
                v = max(0.0, 1.0 - abs(d - 0.72) / 0.16)
                v = v * v * (3 - 2 * v)
            else:
                v = max(0.0, 1.0 - d)
                v = v * v * (3 - 2 * v)
            if v > 0.003:
                px[x, y] = (255, 255, 255, int(255 * v))
    im = im.resize((size, size), Image.LANCZOS)
    save(im, name)


def gen_cloud_sea():
    W, H = 1024, 512
    base = Image.new("RGB", (W, H), (238, 231, 214))
    dr = ImageDraw.Draw(base, "RGBA")
    for layer in range(5):
        y_base = H * (0.25 + layer * 0.14)
        alpha = 40 + layer * 22
        col = (255, 252, 244) if layer % 2 == 0 else (226, 220, 204)
        for k in range(26):
            x = random.randint(-80, W + 80)
            y = int(y_base + random.randint(-40, 40))
            rw = random.randint(70, 170)
            rh = random.randint(24, 58)
            dr.ellipse([x - rw, y - rh, x + rw, y + rh], fill=col + (alpha,))
    base = base.filter(ImageFilter.GaussianBlur(3))
    save(base, "cloud_sea.png")


def gen_concept_copies():
    for src, dst, size, q in (("arena_scene.png", "menu_bg.jpg", 1600, 88), ("hero_turnaround.png", "hero_sheet.jpg", 1400, 88),
                              ("enemies_sheet.png", "enemies_sheet.jpg", 1400, 86), ("vfx_sheet.png", "vfx_sheet.jpg", 1280, 86)):
        im = Image.open(os.path.join(CONCEPT, src)).convert("RGB")
        im.thumbnail((size, size), Image.LANCZOS)
        p = os.path.join(TEX, dst)
        im.save(p, quality=q)
        print("CONCEPT_COPY", dst, im.size, os.path.getsize(p))


def main():
    gen_paper()
    gen_stone_floor()
    gen_bagua_disc()
    gen_ink_slash()
    gen_ink_splat()
    gen_radial("soft_circle.png", ring=False)
    gen_radial("glow_ring.png", ring=True)
    gen_cloud_sea()
    gen_concept_copies()
    print("TEXTURES_DONE")


if __name__ == "__main__":
    main()
