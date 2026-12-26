"""Dark-fantasy texture set for the 仙侠-Hades look:
  moon.png        — pale cold moon with halo (billboard, tinted in-engine)
  rune_circle.png — glowing seal array (concentric rings + trigrams + rune ticks), additive-friendly (white on alpha)
Output: E:/GODOT/InkImmortal/assets/textures/
"""
import math
import os
import random
import sys

sys.path.insert(0, r"E:\GODOT\pylibs")
from PIL import Image, ImageDraw, ImageFilter

OUT = r"E:\GODOT\InkImmortal\assets\textures"
os.makedirs(OUT, exist_ok=True)


def moon():
    S = 512
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    halo = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo)
    for r, a in ((250, 30), (210, 46), (180, 70), (158, 95)):
        hd.ellipse([S // 2 - r, S // 2 - r, S // 2 + r, S // 2 + r], fill=(200, 215, 255, a))
    halo = halo.filter(ImageFilter.GaussianBlur(26))
    img = Image.alpha_composite(img, halo)

    disc = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dd = ImageDraw.Draw(disc)
    r = 120
    dd.ellipse([S // 2 - r, S // 2 - r, S // 2 + r, S // 2 + r], fill=(236, 238, 245, 255))
    random.seed(7)
    for _ in range(26):
        a = random.random() * math.tau
        d = random.random() ** 0.7 * (r - 22)
        cr = random.uniform(6, 26)
        cx, cy = S // 2 + math.cos(a) * d, S // 2 + math.sin(a) * d
        shade = random.randint(200, 224)
        dd.ellipse([cx - cr, cy - cr, cx + cr, cy + cr], fill=(shade - 8, shade - 4, shade + 6, 255))
    disc = disc.filter(ImageFilter.GaussianBlur(1.2))
    img = Image.alpha_composite(img, disc)
    # soft outer rim light
    rim = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rim)
    rd.ellipse([S // 2 - r, S // 2 - r, S // 2 + r, S // 2 + r], outline=(255, 255, 255, 190), width=6)
    rim = rim.filter(ImageFilter.GaussianBlur(5))
    img = Image.alpha_composite(img, rim)
    img.save(os.path.join(OUT, "moon.png"))
    print("WROTE moon.png")


def rune_circle():
    S = 1024
    c = S // 2
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    W = (255, 255, 255, 255)
    Ws = (255, 255, 255, 150)
    # outer double ring
    for r, w, col in ((470, 7, W), (452, 3, Ws), (392, 5, W), (300, 3, Ws), (196, 6, W), (186, 2, Ws)):
        d.ellipse([c - r, c - r, c + r, c + r], outline=col, width=w)
    # tick ring between 392 and 452
    for i in range(48):
        a = math.tau * i / 48.0
        r0 = 400 if i % 4 else 396
        r1 = 444 if i % 4 else 450
        d.line([c + math.cos(a) * r0, c + math.sin(a) * r0, c + math.cos(a) * r1, c + math.sin(a) * r1], fill=Ws if i % 4 else W, width=3 if i % 4 else 5)
    # 8 trigrams between 300 and 392
    for i in range(8):
        a0 = math.tau * i / 8.0 - math.pi / 2.0
        for j in range(3):
            rr = 318 + j * 24
            half = 0.115 - j * 0.004
            gap = 0.02
            broken = (i * 7 + j * 3 + i // 2) % 2 == 1
            a = a0
            if broken:
                for sgn in (-1, 1):
                    b0 = a + sgn * gap
                    b1 = a + sgn * half
                    p0 = (c + math.cos(b0) * rr, c + math.sin(b0) * rr)
                    p1 = (c + math.cos(b1) * rr, c + math.sin(b1) * rr)
                    d.line([p0, p1], fill=W, width=9)
            else:
                p0 = (c + math.cos(a - half) * rr, c + math.sin(a - half) * rr)
                p1 = (c + math.cos(a + half) * rr, c + math.sin(a + half) * rr)
                d.line([p0, p1], fill=W, width=9)
    # rune ticks / glyphs between 196 and 300 (pseudo-runes)
    random.seed(21)
    for i in range(24):
        a = math.tau * i / 24.0
        rx = c + math.cos(a) * 248
        ry = c + math.sin(a) * 248
        ca, sa = math.cos(a + math.pi / 2), math.sin(a + math.pi / 2)
        segs = random.randint(2, 4)
        for _ in range(segs):
            ox = random.uniform(-16, 16)
            oy = random.uniform(-22, 22)
            ln = random.uniform(10, 26)
            ang = random.uniform(-0.5, 0.5)
            dx = ca * math.cos(ang) * ln + math.cos(a) * math.sin(ang) * ln
            dy = sa * math.cos(ang) * ln + math.sin(a) * math.sin(ang) * ln
            d.line([rx + ca * ox + math.cos(a) * oy, ry + sa * ox + math.sin(a) * oy, rx + ca * ox + math.cos(a) * oy + dx, ry + sa * ox + math.sin(a) * oy + dy], fill=W, width=5)
    # inner octagram + core circles
    pts = [(c + math.cos(math.tau * i / 8.0 - math.pi / 2.0) * 196, c + math.sin(math.tau * i / 8.0 - math.pi / 2.0) * 196) for i in range(8)]
    for i in range(8):
        for step in (3, 4):
            d.line([pts[i], pts[(i + step) % 8]], fill=(255, 255, 255, 120), width=3)
    for r, w in ((120, 5), (64, 4), (22, 4)):
        d.ellipse([c - r, c - r, c + r, c + r], outline=W, width=w)
    # glow pass
    glow = img.filter(ImageFilter.GaussianBlur(14))
    img = Image.alpha_composite(glow, img)
    img.save(os.path.join(OUT, "rune_circle.png"))
    print("WROTE rune_circle.png")


if __name__ == "__main__":
    moon()
    rune_circle()