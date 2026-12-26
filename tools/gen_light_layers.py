r"""光影分层贴图生成器（Pillow 纯程序绘制，原创无版权素材）— “Nano Banana 3 × Godot” 夜景重打光管线的分层产物：
  1) 法线层   stone_floor_n.png    —— 由石地反照率贴图求高度/梯度烘焙的切线空间法线图（Godot 3D 法线贴图约定 +Y 向上）
  2) 法线层   bagua_disc_n.png     —— 由八卦台盘纹理烘焙的法线图（阵纹刻槽）
  3) 光池层   light_pool.png       —— 火盆/法阵在地面投下的暖色光池（加色混合，引擎内着色）
  4) 光柱层   light_shaft.png      —— 体积光柱/丁达尔光（上亮下散、带光丝，加色混合）
  5) 雾层     mist_band.png        —— 横向无缝雾带（低空流动雾，加色/混合皆可）
  6) 总览     _light_sheet.png     —— 分层贴图总览

输出：E:/GODOT/InkImmortal/assets/textures/light/
运行：$env:PYTHONPATH='E:\GODOT\pylibs'; python tools/gen_light_layers.py
"""
import math
import os
import random
import sys
import time

sys.path.insert(0, r"E:\GODOT\pylibs")
from PIL import Image, ImageChops, ImageFilter

ROOT = r"E:\GODOT\InkImmortal"
SRC = os.path.join(ROOT, "assets", "textures")
OUT = os.path.join(SRC, "light")
os.makedirs(OUT, exist_ok=True)


# ---------------------------------------------------------------------------
# 1) 法线图烘焙：高度 = 亮度（石缝暗=凹槽），Sobel 梯度 → 切线空间法线
# ---------------------------------------------------------------------------
def bake_normal(src_name, dst_name, strength=4.0, blur=1.2, wrap=True):
    src = Image.open(os.path.join(SRC, src_name)).convert("L")
    W, H = src.size
    if blur > 0:
        src = src.filter(ImageFilter.GaussianBlur(blur))
    px = src.load()
    out = Image.new("RGB", (W, H))
    op = out.load()

    def h(x, y):
        if wrap:
            x %= W
            y %= H
        else:
            x = max(0, min(W - 1, x))
            y = max(0, min(H - 1, y))
        return px[x, y] / 255.0

    for y in range(H):
        for x in range(W):
            # Sobel
            gx = (h(x + 1, y - 1) + 2.0 * h(x + 1, y) + h(x + 1, y + 1)
                  - h(x - 1, y - 1) - 2.0 * h(x - 1, y) - h(x - 1, y + 1)) / 8.0
            gy = (h(x - 1, y + 1) + 2.0 * h(x, y + 1) + h(x + 1, y + 1)
                  - h(x - 1, y - 1) - 2.0 * h(x, y - 1) - h(x + 1, y - 1)) / 8.0  # 图像 y 向下
            # 切线空间：+X 向右，+Y 向上（v 向上）→ n = (-dH/dx, +dH/dy_img, 1)
            nx = -gx * strength
            ny = gy * strength
            nz = 1.0
            ln = math.sqrt(nx * nx + ny * ny + nz * nz)
            nx /= ln
            ny /= ln
            nz /= ln
            op[x, y] = (int((nx * 0.5 + 0.5) * 255), int((ny * 0.5 + 0.5) * 255), int((nz * 0.5 + 0.5) * 255))
    out.save(os.path.join(OUT, dst_name))
    return out


# ---------------------------------------------------------------------------
# 2) 光池：径向暖光斑（加色混合，白底 alpha 衰减）
# ---------------------------------------------------------------------------
def make_light_pool(S=512):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    p = img.load()
    c = (S - 1) * 0.5
    random.seed(11)
    # 柔和的半径扰动，让光池边缘有一点点不规则，像火光而非几何圆
    wob = [random.uniform(0, math.tau) for _ in range(6)]
    for y in range(S):
        dy = (y - c) / c
        for x in range(S):
            dx = (x - c) / c
            r = math.sqrt(dx * dx + dy * dy)
            ang = math.atan2(dy, dx)
            rr = r * (1.0 + 0.035 * math.sin(ang * 3.0 + wob[0]) + 0.02 * math.sin(ang * 5.0 + wob[1]))
            if rr >= 1.0:
                continue
            t = 1.0 - rr
            a = (t ** 1.9) * 0.78 + (t ** 5.0) * 0.5        # 中心白热 + 外圈柔光衰减
            a = max(0.0, min(1.0, a))
            # 中心偏暖白，外缘偏橙（乘色后更有层次）
            col = (255, int(238 + 17 * t), int(205 + 50 * t))
            p[x, y] = (col[0], col[1], col[2], int(a * 255))
    return img


# ---------------------------------------------------------------------------
# 3) 光柱：上亮下散、带竖向光丝的丁达尔光柱（加色混合）
# ---------------------------------------------------------------------------
def make_light_shaft(W=256, H=512):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    p = img.load()
    cx = (W - 1) * 0.5
    random.seed(23)
    strands = [(random.uniform(0, math.tau), random.uniform(2.5, 9.0), random.uniform(0.25, 0.7)) for _ in range(9)]
    for y in range(H):
        t = y / (H - 1)                      # 0 = 顶部(光源) → 1 = 底部
        half_w = (0.20 + 0.46 * t) * W * 0.5  # 上窄下宽
        vert = (0.34 + 0.66 * (1.0 - t) ** 0.85) * (0.30 + 0.70 * math.exp(-((t - 0.16) / 0.30) ** 2)) * (1.0 - t * t * 0.55)
        for x in range(W):
            d = abs(x - cx) / max(1.0, half_w)
            if d >= 1.6:
                continue
            ax = math.exp(-(d * d) * 2.6)
            # 竖向光丝：沿 x 的周期条纹随时间向下轻微流动
            st = 1.0 + sum(a * math.sin(k * x * 0.085 + ph + t * 5.0) for ph, k, a in strands) / 9.0
            a = ax * vert * st * 0.62
            a = max(0.0, min(1.0, a))
            if a <= 0.003:
                continue
            p[x, y] = (255, int(240 + 15 * (1.0 - t)), int(214 + 40 * ax), int(a * 255))
    return img


# ---------------------------------------------------------------------------
# 4) 雾带：横向无缝的低空薄雾（周期正弦叠加成柔和云丝）
# ---------------------------------------------------------------------------
def make_mist_band(W=1024, H=256):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    p = img.load()
    random.seed(37)
    waves = [(random.randint(1, 5), random.uniform(0.6, 2.2), random.uniform(0, math.tau), random.uniform(0, 0.6)) for _ in range(7)]
    waves2 = [(random.randint(2, 8), random.uniform(0.8, 2.6), random.uniform(0, math.tau), random.uniform(0.0, 0.35)) for _ in range(5)]
    for y in range(H):
        t = y / (H - 1)
        # 上下两端渐变到 0，中段最浓（略带偏下的重心）
        vprof = math.exp(-((t - 0.52) / 0.30) ** 2)
        if vprof < 0.01:
            continue
        for x in range(W):
            u = x / W * math.tau
            # 左右两端做羽化（不要求横向平铺；离屏/拼接时不会出现硬边矩形）
            ux = x / (W - 1)
            edge = min(1.0, ux / 0.14) * min(1.0, (1.0 - ux) / 0.14)
            edge = edge * edge * (3.0 - 2.0 * edge)
            if edge <= 0.001:
                continue
            n = 0.0
            for k, amp, ph, yk in waves:
                n += amp * math.sin(u * k + ph + y * yk * 0.02)
            for k, amp, ph, yk in waves2:
                n += amp * math.sin(u * k + ph * 1.7 - y * yk * 0.03 + 1.3)
            n = n / 13.5 + 0.5
            n = max(0.0, min(1.0, n))
            a = vprof * (0.18 + 0.82 * (n ** 1.7)) * 0.9 * edge
            if a <= 0.004:
                continue
            p[x, y] = (255, 255, 255, int(a * 255))
    return img


# ---------------------------------------------------------------------------
# 总览拼图
# ---------------------------------------------------------------------------
def make_sheet(normal_floor, normal_disc, pool, shaft, mist):
    tiles = [
        ("stone_floor_n.png", normal_floor),
        ("bagua_disc_n.png", normal_disc),
        ("light_pool.png", pool),
        ("light_shaft.png", shaft),
        ("mist_band.png", mist),
    ]
    cell = 384
    gap = 16
    cols = 3
    rows = 2
    sheet = Image.new("RGB", (cols * cell + (cols + 1) * gap, rows * cell + (rows + 1) * gap), (18, 18, 26))
    for i, (name, im) in enumerate(tiles):
        t = im.convert("RGBA")
        # 垫一层暗底，方便看 alpha 贴图
        bg = Image.new("RGBA", t.size, (14, 14, 22, 255))
        bg.alpha_composite(t)
        t = bg.convert("RGB")
        t.thumbnail((cell, cell), Image.LANCZOS)
        ox = gap + (i % cols) * (cell + gap) + (cell - t.width) // 2
        oy = gap + (i // cols) * (cell + gap) + (cell - t.height) // 2
        sheet.paste(t, (ox, oy))
    sheet.save(os.path.join(OUT, "_light_sheet.png"))


def main():
    t0 = time.time()
    nf = bake_normal("stone_floor.png", "stone_floor_n.png", strength=4.6, blur=1.3, wrap=True)
    nd = bake_normal("bagua_disc.png", "bagua_disc_n.png", strength=3.2, blur=1.6, wrap=False)
    pool = make_light_pool(512)
    pool.save(os.path.join(OUT, "light_pool.png"))
    shaft = make_light_shaft(256, 512)
    shaft.save(os.path.join(OUT, "light_shaft.png"))
    mist = make_mist_band(1024, 256)
    mist.save(os.path.join(OUT, "mist_band.png"))
    make_sheet(nf, nd, pool, shaft, mist)
    print("light layers done in %.1fs -> %s" % (time.time() - t0, OUT))


if __name__ == "__main__":
    main()