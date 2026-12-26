"""Compose the dark hero card (title screen) from Blender hero25d preview renders.
Usage:  python tools/compose_hero_card.py   (needs Pillow; PYTHONPATH=E:\\GODOT\\pylibs)
Output: assets/textures/hero25d_card.png  (1092x594, ratio 1.838)
"""
import os, math
from PIL import Image, ImageFilter, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = r"E:\GODOT\temp\hero25d"
OUT = os.path.join(ROOT, "assets", "textures", "hero25d_card.png")

W, H = 1092, 594
CELLS = ["turn_1.png", "act_Attack2_front_3.png", "act_Attack3_side_3.png"]
CELL_OFFSETS = [(-14, 0), (0, -10), (10, 0)]
CELL_SCALE = [0.90, 0.90, 0.90]


def key_out(im: Image.Image) -> Image.Image:
    """Remove the flat grey Blender world background via colour distance keying."""
    im = im.convert("RGBA")
    px = im.load()
    w, h = im.size
    # estimate bg from corners
    corners = [px[2, 2], px[w - 3, 2], px[2, h - 3], px[w - 3, h - 3]]
    bg = tuple(sum(c[i] for c in corners) / 4.0 for i in range(3))
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            d = math.sqrt((r - bg[0]) ** 2 + (g - bg[1]) ** 2 + (b - bg[2]) ** 2)
            if d < 20.0:
                px[x, y] = (r, g, b, 0)
            elif d < 42.0:
                px[x, y] = (r, g, b, int(255.0 * (d - 20.0) / 22.0))
    return im


def main() -> None:
    # --- dark vertical gradient + radial glow backdrop ---
    canvas = Image.new("RGBA", (W, H), (10, 8, 18, 255))
    draw = ImageDraw.Draw(canvas)
    for y in range(H):
        t = y / float(H - 1)
        r = int(16 + 20 * t + 26 * max(0.0, 1.0 - abs(t - 0.56) * 4.0))
        g = int(12 + 10 * t + 8 * max(0.0, 1.0 - abs(t - 0.56) * 4.0))
        b = int(30 + 30 * t + 34 * max(0.0, 1.0 - abs(t - 0.56) * 4.0))
        draw.line([(0, y), (W, y)], fill=(min(r, 255), min(g, 255), min(b, 255), 255))

    # cold moon halo behind the middle figure + crimson ember wash at the bottom
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([330, -140, 760, 420], fill=(64, 96, 190, 120))
    gd.ellipse([-160, 420, 1250, 760], fill=(150, 34, 26, 110))
    glow = glow.filter(ImageFilter.GaussianBlur(90))
    canvas = Image.alpha_composite(canvas, glow)

    # --- keyed figures ---
    n = len(CELLS)
    col_w = W // n
    for i, name in enumerate(CELLS):
        p = os.path.join(SRC, name)
        if not os.path.exists(p):
            print("MISSING", p)
            continue
        c = key_out(Image.open(p))
        cw, ch = c.size
        # scale so the cell height ~ H
        sc = (H * 1.02 / ch) * CELL_SCALE[i]
        nw, nh = int(cw * sc), int(ch * sc)
        c = c.resize((nw, nh), Image.LANCZOS)
        # soft shadow behind figure for separation
        alpha = c.split()[3]
        sh = Image.new("RGBA", c.size, (0, 0, 0, 0))
        sh.putalpha(alpha.point(lambda v: int(v * 0.55)))
        sh = sh.filter(ImageFilter.GaussianBlur(10))
        ox = int(col_w * i + (col_w - nw) * 0.5) + CELL_OFFSETS[i][0]
        oy = int((H - nh) * 0.5) + 12 + CELL_OFFSETS[i][1]
        canvas.alpha_composite(sh, (max(0, ox + 6), max(0, oy + 8)))
        canvas.alpha_composite(c, (max(0, ox), max(0, oy)))

    # --- bottom fade & crimson rim ---
    fade = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fade)
    for y in range(H - 110, H):
        a = int(200 * ((y - (H - 110)) / 110.0) ** 1.4)
        fd.line([(0, y), (W, y)], fill=(8, 6, 14, a))
    for y in range(0, 40):
        a = int(120 * (1.0 - y / 40.0))
        fd.line([(0, y), (W, y)], fill=(8, 6, 14, a))
    canvas = Image.alpha_composite(canvas, fade)

    # subtle frame line
    dr = ImageDraw.Draw(canvas)
    dr.rectangle([0, 0, W - 1, H - 1], outline=(138, 106, 52, 220), width=3)

    canvas.convert("RGB").save(OUT, "PNG")
    print("HERO_CARD_DONE", OUT, os.path.getsize(OUT))


if __name__ == "__main__":
    main()
