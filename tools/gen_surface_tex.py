# -*- coding: utf-8 -*-
"""生成「混合材质 / 置换贴图」所需的程序化贴图（Pillow，纯 CPU，可重复执行）：
  assets/textures/light/floor_disp.png  (RGBA 512, 可平铺)
      R = 高度图（置换贴图：石板高、砖缝低；直接驱动 shaders/surface_blend.gdshader 的顶点位移 + 程序化法线）
      G = 积水洼掩膜（低洼处积水 → 着色器里降低粗糙度、压暗反照率，出湿石反光）
      B = 尘垢 / 青苔掩膜（石板缝 + 噪声 → 混合第二层材质 moss_dirt.png）
  assets/textures/light/moss_dirt.png   (RGB 512, 可平铺) 第二层材质：暗青苔泥垢
运行： $env:PYTHONPATH='E:\GODOT\pylibs'; python tools/gen_surface_tex.py
"""
import os
import random
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "textures", "light")
SRC = os.path.join(ROOT, "assets", "textures", "stone_floor.png")
SIZE = 512


def noise(size, cells, seed):
    """可平铺 value noise：小随机网格平铺 3x3 双三次放大后裁中心块。"""
    rng = random.Random(seed)
    small = Image.new("L", (cells, cells))
    small.putdata([rng.randrange(256) for _ in range(cells * cells)])
    big = Image.new("L", (cells * 3, cells * 3))
    for j in range(3):
        for i in range(3):
            big.paste(small, (i * cells, j * cells))
    big = big.resize((size * 3, size * 3), Image.BICUBIC)
    return [v / 255.0 for v in big.crop((size, size, size * 2, size * 2)).getdata()]


def fbm(size, base, octaves, seed, gain=0.5):
    acc = [0.0] * (size * size)
    amp = 1.0
    tot = 0.0
    for k in range(octaves):
        n = noise(size, base * (2 ** k), seed + k * 37)
        for i in range(size * size):
            acc[i] += n[i] * amp
        tot += amp
        amp *= gain
    return [a / tot for a in acc]


def smooth(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def main():
    os.makedirs(OUT, exist_ok=True)
    n = SIZE * SIZE
    # --- 1. 石板亮度 → 高度基础（砖缝暗 = 低）---
    src = Image.open(SRC).convert("L").resize((SIZE, SIZE), Image.BICUBIC)
    lum = [v / 255.0 for v in src.getdata()]
    # 细颗粒（石板表面凹凸）
    grain = fbm(SIZE, 16, 4, 91, 0.55)
    # 中频起伏（整片地面的缓坡，让 45° 俯视下边缘出现明暗起伏）
    swell = fbm(SIZE, 3, 3, 173, 0.5)
    # 积水洼（中低频团块，别太大太密）
    puddle_n = fbm(SIZE, 5, 4, 311, 0.52)
    # 尘垢 / 青苔（中频团块 + 砖缝积垢）
    grime_n = fbm(SIZE, 6, 5, 509, 0.55)

    h = [0.0] * n
    g_ch = [0.0] * n
    b_ch = [0.0] * n
    for i in range(n):
        l = lum[i]
        # 石板面 ~0.72-0.9 → 高；砖缝 ~0.35-0.5 → 低
        slab = (l - 0.42) / 0.40
        slab = max(0.0, min(1.0, slab))
        hh = 0.16 + slab * 0.66 + (grain[i] - 0.5) * 0.20 + (swell[i] - 0.5) * 0.16
        # 积水洼：只出现在较低处（石板缝 / 缓坡低点）
        pud = smooth(0.585, 0.70, puddle_n[i]) * (0.45 + 0.55 * (1.0 - slab))
        hh -= pud * 0.26
        h[i] = max(0.0, min(1.0, hh))
        g_ch[i] = max(0.0, min(1.0, pud))
        # 尘垢：砖缝越多 + 团块
        joint = 1.0 - slab
        gr = smooth(0.44, 0.70, grime_n[i]) * 0.62 + joint * 0.55 + (grime_n[i] - 0.5) * 0.18
        # 积水洼里不带苔（水把泥冲开了）
        gr *= 1.0 - pud * 0.85
        b_ch[i] = max(0.0, min(1.0, gr))

    disp = Image.new("RGBA", (SIZE, SIZE))
    disp.putdata([(int(h[i] * 255), int(g_ch[i] * 255), int(b_ch[i] * 255), 255) for i in range(n)])
    disp.save(os.path.join(OUT, "floor_disp.png"))

    # --- 2. 第二层材质：暗青苔泥垢（可平铺）---
    m1 = fbm(SIZE, 5, 5, 733, 0.58)
    m2 = fbm(SIZE, 24, 3, 977, 0.5)
    moss = Image.new("RGB", (SIZE, SIZE))
    px = []
    for i in range(n):
        t = m1[i]
        # 深褐泥 → 暗青苔
        r = 34 + 62 * t + (m2[i] - 0.5) * 46
        g = 40 + 78 * t + (m2[i] - 0.5) * 52
        b = 24 + 42 * t + (m2[i] - 0.5) * 30
        # 细碎苔点
        if m2[i] > 0.70:
            k = (m2[i] - 0.70) / 0.30
            r += 34 * k
            g += 64 * k
            b += 20 * k
        px.append((int(max(0, min(255, r))), int(max(0, min(255, g))), int(max(0, min(255, b)))))
    moss.putdata(px)
    moss.save(os.path.join(OUT, "moss_dirt.png"))

    # 统计（写进 stdout 方便核对均值）
    mh = sum(h) / n
    print("floor_disp.png OK  mean_h=%.3f  puddle=%.3f  grime=%.3f" % (mh, sum(g_ch) / n, sum(b_ch) / n))
    print("moss_dirt.png OK")


if __name__ == "__main__":
    main()
