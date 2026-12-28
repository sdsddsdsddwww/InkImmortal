# -*- coding: utf-8 -*-
"""WorkBuddy《九泉引灯录》设定图 -> 3D 模型（Blender 无头，ink_lib 程序化建模）
产出 (assets/models/):
  siming.glb          酆都司命组像（冕旒司命坐像+宝座 + 三判使立像）
  scene_guixu.glb     归墟门庭（雕龙石门大殿 / 朱柱水榭 / 渡船 / 石灯 / 彼岸花）
  scene_huangquan.glb 黄泉芦野（石碑 / 石拱桥 / 垂柳 / 芦草 / 提灯 / 鬼火）
  scene_yaofang.glb   骨瓷窑坊（红柱瓦檐厂房 / 陶窑 / 陶俑架 / 熔炉 / 陶罐）
  scene_yujing.glb    星槎玉京（白玉台 / 牌坊 / 钟亭 / 星槎 / 云松 / 灯楼）
坐标：Blender +Z 上、面朝 -Y（导出后在 Godot 里 +Z 朝向镜头）；模型原点在脚下中心。
Run: blender.exe --background --factory-startup --python tools/gen_workbuddy_models.py [-- only name]
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector

import ink_lib as L
from ink_lib import add_box, add_cone, add_cyl, add_ico, add_sphere, add_strip, add_torus


def _s(ob, sx, sy, sz):
    ob.scale = (sx, sy, sz)
    return ob


def lantern(x, y, z, s=1.0, glow="yx_lantern"):
    add_cyl("LnCap", (x, y, z + 0.10 * s), (x, y, z + 0.06 * s), 0.13 * s, 0.08 * s, "yz_gold_d", verts=8)
    add_cyl("LnGlass", (x, y, z + 0.06 * s), (x, y, z - 0.09 * s), 0.085 * s, 0.085 * s, glow, verts=8)
    add_cyl("LnBase", (x, y, z - 0.09 * s), (x, y, z - 0.12 * s), 0.08 * s, 0.06 * s, "yz_gold_d", verts=8)


# ============================================================================
# 1. 酆都司命（坐像 + 宝座 + 三判使）
# ============================================================================
def build_siming():
    # ---- 宝座 ----
    add_box("ThStep", (0, 0.55, 0.09), (2.3, 1.5, 0.18), "yx_bronze_d", bevel=0.03)
    add_box("ThBase", (0, 0.60, 0.36), (1.7, 1.0, 0.40), "yz_char", bevel=0.03)
    add_box("ThSeat", (0, 0.58, 0.66), (1.32, 0.86, 0.24), "yz_black_l", bevel=0.03)
    add_box("ThBack", (0, 0.98, 1.42), (1.42, 0.22, 1.62), "yz_char", bevel=0.03)
    add_box("ThBackPanel", (0, 0.86, 1.42), (0.86, 0.06, 1.20), "yz_black_l", bevel=0.02)
    add_box("ThCrest", (0, 0.98, 2.28), (1.70, 0.30, 0.22), "yz_gold_d", bevel=0.04)
    for s in (1.0, -1.0):
        add_box("ThArm", (s * 0.72, 0.56, 0.96), (0.16, 0.86, 0.18), "yz_gold_d", bevel=0.03)
        add_sphere("ThDragon", (s * 0.74, 0.86, 2.16), (0.20, 0.20, 0.20), "yz_gold_d")
        add_cone("ThHorn", (s * 0.74, 0.86, 2.30), (s * 0.86, 0.80, 2.52), 0.07, "yz_gold_d", verts=6)
        add_cyl("ThPost", (s * 0.72, 0.98, 0.70), (s * 0.72, 0.98, 2.20), 0.08, 0.08, "yz_gold_d", verts=8)

    # ---- 司命坐像（玄黑长袍 · 青铜面具 · 冕旒）----
    add_cyl("SmSkirt", (0, 0.30, 0.14), (0, 0.50, 0.86), 0.66, 0.40, "yz_black", verts=18)
    add_cyl("SmTorso", (0, 0.56, 0.84), (0, 0.62, 1.46), 0.34, 0.40, "yz_black_l", verts=16)
    add_sphere("SmShoulder", (0, 0.60, 1.46), (0.46, 0.28, 0.15), "yz_black")
    add_cyl("SmSash", (0, 0.57, 1.00), (0, 0.58, 1.10), 0.43, 0.43, "yx_bronze_d", verts=16)
    add_sphere("SmSashGem", (0, 0.14, 1.05), (0.09, 0.05, 0.09), "yz_teal")
    add_strip("SmPanel", (0, 0.16, 0.20), (0, 0.24, 1.02), 0.26, 0.04, "yz_black_l")
    add_strip("SmPanelTrim", (0, 0.14, 0.24), (0, 0.22, 0.96), 0.05, 0.05, "yx_bronze_d")
    add_sphere("SmSpirit", (0, 0.10, 1.24), (0.09, 0.03, 0.09), "yx_bronze")
    for s in (1.0, -1.0):
        add_cyl("SmSleeveUp", (s * 0.40, 0.58, 1.40), (s * 0.52, 0.42, 1.08), 0.14, 0.18, "yz_black_l", verts=12)
        add_cyl("SmSleeveLo", (s * 0.52, 0.42, 1.08), (s * 0.40, 0.20, 0.92), 0.17, 0.22, "yz_black", verts=12)
        add_sphere("SmHand", (s * 0.34, 0.16, 0.88), (0.08, 0.09, 0.07), "yx_bronze")
        add_strip("SmLapel", (s * 0.12, 0.30, 1.44), (0, 0.28, 1.12), 0.07, 0.05, "yx_bronze_d")
    add_cyl("SmNeck", (0, 0.58, 1.44), (0, 0.57, 1.58), 0.10, 0.11, "yx_bronze_d", verts=10)
    add_sphere("SmHead", (0, 0.54, 1.68), (0.135, 0.145, 0.165), "yx_bronze")
    add_sphere("SmNose", (0, 0.40, 1.665), (0.022, 0.03, 0.045), "yx_bronze")
    add_box("SmMouth", (0, 0.40, 1.615), (0.055, 0.02, 0.012), "yz_char")
    for s in (1.0, -1.0):
        add_box("SmBrow", (s * 0.055, 0.405, 1.73), (0.075, 0.02, 0.018), "yz_char", rot=(0, -s * 16, 0))
        add_sphere("SmEye", (s * 0.052, 0.40, 1.695), (0.020, 0.012, 0.013), "yz_teal")
    # 冕冠：冠体 + 平顶冕板 + 前后垂旒
    add_cyl("SmCrown", (0, 0.55, 1.80), (0, 0.55, 1.94), 0.16, 0.15, "yx_bronze_d", verts=14)
    add_cyl("SmCrownBand", (0, 0.55, 1.79), (0, 0.55, 1.82), 0.168, 0.168, "yz_gold", verts=14)
    add_box("SmBoard", (0, 0.50, 1.975), (0.68, 0.42, 0.055), "yz_char", bevel=0.015)
    for bx in (-0.27, -0.09, 0.09, 0.27):
        for k in range(4):
            add_sphere("SmBead", (bx, 0.305, 1.94 - 0.065 * k), (0.028, 0.028, 0.028), "yz_teal" if k % 2 == 0 else "yz_gold")
        add_cyl("SmBeadStr", (bx, 0.305, 1.95), (bx, 0.305, 1.71), 0.008, 0.008, "yz_gold_d", verts=5)

    # ---- 三判使（灰袍高帽 · 青铜面具）----
    def judge(x, y, variant):
        add_cyl("JdRobe", (x, y, 0.02), (x, y, 0.62), 0.48, 0.34, "yx_bronze", verts=16)
        add_cyl("JdRobeHem", (x, y, 0.02), (x, y, 0.12), 0.49, 0.49, "yz_black_l", verts=16)
        add_cyl("JdTorso", (x, y, 0.62), (x, y, 1.42), 0.34, 0.31, "yx_bronze", verts=14)
        add_sphere("JdShoulder", (x, y, 1.40), (0.40, 0.22, 0.14), "yx_bronze")
        add_strip("JdLapelL", (x + 0.08, y - 0.30, 1.42), (x - 0.06, y - 0.33, 1.08), 0.11, 0.03, "yz_black_l")
        add_strip("JdLapelR", (x - 0.08, y - 0.30, 1.42), (x + 0.04, y - 0.33, 1.16), 0.11, 0.03, "yz_black")
        add_cyl("JdSash", (x, y, 0.86), (x, y, 0.96), 0.355, 0.355, "yz_black")
        add_box("JdBuckle", (x, y - 0.34, 0.91), (0.12, 0.05, 0.10), "yz_gold", bevel=0.02)
        add_strip("JdTassel", (x + 0.10, y - 0.34, 0.86), (x + 0.12, y - 0.36, 0.60), 0.06, 0.02, "yz_red")
        for s in (1.0, -1.0):
            add_cyl("JdSleeve", (x + s * 0.32, y, 1.34), (x + s * 0.40, y - 0.14, 0.72), 0.15, 0.30, "yx_bronze", verts=12)
            add_strip("JdRobeTrim", (x + s * 0.16, y - 0.32, 0.60), (x + s * 0.20, y - 0.36, 0.10), 0.05, 0.03, "yx_bronze_d")
        add_cyl("JdNeck", (x, y, 1.40), (x, y, 1.52), 0.075, 0.08, "yx_bronze_d", verts=8)
        add_sphere("JdHead", (x, y - 0.02, 1.62), (0.115, 0.125, 0.145), "yx_bronze")
        add_box("JdMouth", (x, y - 0.135, 1.575), (0.045, 0.02, 0.010), "yz_char")
        for s in (1.0, -1.0):
            add_box("JdBrow", (x + s * 0.048, y - 0.13, 1.665), (0.06, 0.02, 0.014), "yz_char", rot=(0, -s * 16, 0))
            add_sphere("JdEye", (x + s * 0.045, y - 0.125, 1.64), (0.016, 0.01, 0.011), "yz_teal")
        # 高冠
        add_cyl("JdHat", (x, y, 1.72), (x, y, 2.02), 0.115, 0.125, "yx_bronze_d", verts=12)
        add_cyl("JdHatBand", (x, y, 1.72), (x, y, 1.76), 0.122, 0.122, "yz_gold", verts=12)
        add_box("JdHatCrest", (x, y - 0.11, 1.90), (0.10, 0.05, 0.14), "yz_gold_d", bevel=0.015)
        add_cyl("JdHatPin", (x - 0.20, y, 1.80), (x + 0.20, y, 1.80), 0.014, 0.014, "yz_gold_d", verts=6)
        if variant == 0:      # 执笏（青玉笏板）
            add_strip("JdTablet", (x, y - 0.36, 0.98), (x, y - 0.32, 1.44), 0.14, 0.05, "yz_teal")
            add_sphere("JdHandL", (x - 0.08, y - 0.34, 1.08), (0.07, 0.07, 0.07), "yx_bronze")
            add_sphere("JdHandR", (x + 0.08, y - 0.34, 1.02), (0.07, 0.07, 0.07), "yx_bronze")
            add_torus("JdKnot", (x, y - 0.40, 0.88), 0.07, 0.022, "yz_red", rot=(90, 0, 0), maj_seg=12, min_seg=5)
        elif variant == 1:    # 执笔 + 墨云
            add_cyl("JdBrush", (x - 0.36, y - 0.30, 1.00), (x + 0.16, y - 0.42, 1.28), 0.03, 0.028, "yx_wood_d", verts=8)
            add_cone("JdBrushTip", (x + 0.16, y - 0.42, 1.28), (x + 0.32, y - 0.46, 1.36), 0.045, "yz_char", verts=8)
            add_torus("JdInkSwirl", (x + 0.06, y - 0.36, 0.94), 0.22, 0.05, "yz_char", rot=(90, 0, 0), maj_seg=16, min_seg=5, scale=(1.2, 0.8, 1.0))
            add_sphere("JdHandL", (x - 0.30, y - 0.32, 1.00), (0.07, 0.07, 0.07), "yx_bronze")
            add_sphere("JdHandR", (x + 0.14, y - 0.40, 1.26), (0.07, 0.07, 0.07), "yx_bronze")
        else:                 # 牛角面具 + 提灯
            add_cone("JdHornL", (x - 0.14, y, 1.72), (x - 0.26, y + 0.02, 2.00), 0.075, "yx_bronze_d", verts=8)
            add_cone("JdHornR", (x + 0.14, y, 1.72), (x + 0.26, y + 0.02, 2.00), 0.075, "yx_bronze_d", verts=8)
            add_cyl("JdChain", (x - 0.36, y - 0.20, 1.02), (x - 0.36, y - 0.24, 0.78), 0.012, 0.012, "yz_gold_d", verts=5)
            add_sphere("JdLantern", (x - 0.36, y - 0.26, 0.66), (0.15, 0.15, 0.17), "yx_bronze_d")
            add_sphere("JdLanternGlow", (x - 0.36, y - 0.36, 0.66), (0.07, 0.05, 0.08), "yx_lantern")
            add_cyl("JdLTassel", (x - 0.36, y - 0.26, 0.50), (x - 0.36, y - 0.26, 0.30), 0.012, 0.05, "yz_red", verts=8)

    judge(-2.15, 0.0, 0)
    judge(-1.05, -0.25, 1)
    judge(1.62, -0.25, 2)
    L.finish_static("siming.glb", "Siming", outline=0.018)


# ============================================================================
# 2. 归墟门庭
# ============================================================================
def build_guixu():
    # 石台与台阶（前低后高）
    add_box("QuayMain", (0, 1.2, 0.20), (12.0, 6.0, 0.40), "stone_dark", bevel=0.04)
    add_box("QuayTop", (0, 1.6, 0.42), (11.0, 4.6, 0.10), "stone", bevel=0.03)
    for i in range(3):
        add_box("Step%d" % i, (-0.4, -2.2 - 0.42 * i, 0.22 - 0.08 * i), (4.6 + 0.4 * i, 0.42, 0.16 + 0.02 * i), "stone", bevel=0.02)
    # 前栏石柱 + 绳链
    posts = [(-5.2, -1.6), (-4.0, -1.7), (-2.7, -1.8), (2.0, -1.8), (3.4, -1.7), (5.2, -1.5), (6.0, 0.2), (6.0, 2.2)]
    for i, (px, py) in enumerate(posts):
        add_cyl("RailPost", (px, py, 0.42), (px, py, 1.24), 0.12, 0.10, "stone", verts=8)
        add_sphere("RailCap", (px, py, 1.30), (0.14, 0.14, 0.11), "stone")
        if i + 1 < len(posts):
            nx, ny = posts[i + 1]
            if abs(nx - px) < 2.2:
                add_strip("RailRope", (px, py, 1.02), (nx, ny, 1.02), 0.05, 0.05, "yx_bronze_d")
    # 石灯（青绿灯芯）
    for (lx, ly) in ((-4.6, 0.6), (-1.9, 1.7), (1.7, 1.9), (5.4, -0.6)):
        add_box("SlBase", (lx, ly, 0.52), (0.52, 0.52, 0.16), "stone_dark", bevel=0.03)
        add_cyl("SlPost", (lx, ly, 0.6), (lx, ly, 1.84), 0.15, 0.12, "stone", verts=8)
        add_box("SlCap", (lx, ly, 2.06), (0.56, 0.56, 0.12), "stone_dark", bevel=0.03)
        add_cone("SlRoof", (lx, ly, 2.12), (lx, ly, 2.40), 0.40, "tile_dark", verts=4)
        add_box("SlGlass", (lx, ly, 1.96), (0.30, 0.30, 0.24), "yx_lantern")
    # 大殿（右侧）：四柱 + 重檐歇山顶 + 雕龙门
    gx, gy = 2.6, 1.9
    for cx in (-2.4, -0.9, 0.9, 2.4):
        add_cyl("GhPillar", (gx + cx, gy - 0.9, 0.44), (gx + cx, gy - 0.9, 4.0), 0.24, 0.22, "yx_wood", verts=10)
        add_cyl("GhPillarBase", (gx + cx, gy - 0.9, 0.44), (gx + cx, gy - 0.9, 0.72), 0.30, 0.28, "stone", verts=10)
    add_box("GhBeam", (gx, gy - 0.9, 3.86), (5.6, 0.34, 0.36), "yx_wood_d", bevel=0.04)
    add_box("GhDoorFrame", (gx, gy - 0.82, 2.25), (3.1, 0.26, 3.3), "yx_bronze_d", bevel=0.04)
    for s in (1.0, -1.0):
        add_box("GhDoor", (gx + s * 0.72, gy - 0.96, 2.20), (1.34, 0.10, 2.9), "yz_black_l", bevel=0.02)
        add_torus("GhDragonA", (gx + s * 0.72, gy - 1.02, 2.72), 0.26, 0.07, "yx_bronze", rot=(90, 0, 0), maj_seg=14, min_seg=6)
        add_torus("GhDragonB", (gx + s * 0.72, gy - 1.02, 2.12), 0.22, 0.06, "yx_bronze", rot=(90, 0, 0), maj_seg=14, min_seg=6)
        add_strip("GhDragonTail", (gx + s * 0.90, gy - 1.02, 1.86), (gx + s * 0.56, gy - 1.02, 1.54), 0.10, 0.06, "yx_bronze")
        add_sphere("GhDragonEye", (gx + s * 0.72, gy - 1.08, 2.86), (0.07, 0.05, 0.07), "yx_lantern")
    # 屋顶（两层）
    add_box("GhRoof1", (gx, gy + 0.1, 4.30), (6.8, 3.4, 0.34), "tile_dark", bevel=0.06)
    add_box("GhRoof1Trim", (gx, gy - 1.5, 4.18), (6.9, 0.16, 0.16), "yx_wood_l")
    add_box("GhRoof2", (gx, gy + 0.3, 4.92), (5.2, 2.4, 0.30), "tile_dark", bevel=0.06)
    add_box("GhRidge", (gx, gy + 0.3, 5.22), (5.4, 0.34, 0.26), "yx_bronze_d", bevel=0.05)
    for s in (1.0, -1.0):
        add_cone("GhEaveTip", (gx + s * 3.40, gy - 1.30, 4.42), (gx + s * 3.90, gy - 1.45, 4.74), 0.13, "yx_bronze", verts=6)
        add_sphere("GhRidgeOrn", (gx + s * 2.55, gy + 0.3, 5.44), (0.16, 0.16, 0.24), "yx_bronze", smooth_flag=False) if False else add_sphere("GhRidgeOrn", (gx + s * 2.55, gy + 0.3, 5.44), (0.16, 0.16, 0.24), "yx_bronze")
    # 水榭小亭（左前）
    px, py = -4.6, 0.4
    for (cx, cy) in ((-0.75, -0.75), (0.75, -0.75), (-0.75, 0.75), (0.75, 0.75)):
        add_cyl("PvCol", (px + cx, py + cy, 0.42), (px + cx, py + cy, 2.72), 0.11, 0.10, "yx_wood_l", verts=8)
        add_sphere("PvLantern", (px + cx * 1.15, py + cy * 1.15, 2.42), (0.10, 0.10, 0.14), "yx_lantern")
        add_cyl("PvHang", (px + cx * 1.15, py + cy * 1.15, 2.50), (px + cx * 1.15, py + cy * 1.15, 2.72), 0.02, 0.02, "yz_gold_d", verts=5)
    add_box("PvRoof1", (px, py, 2.88), (2.5, 2.5, 0.22), "tile_dark", bevel=0.05)
    add_cone("PvRoof2", (px, py, 2.96), (px, py, 3.72), 1.45, "tile_dark", verts=4)
    add_sphere("PvFinial", (px, py, 3.76), (0.10, 0.10, 0.16), "yx_bronze")
    # 渡船（前中水面）
    bx, by = -1.0, -0.9
    _s(add_sphere("BoatHull", (bx, by, 0.52), (2.3, 0.62, 0.34), "yx_wood_d"), 1, 1, 1)
    add_box("BoatDeck", (bx, by, 0.74), (3.4, 0.72, 0.08), "yx_wood", bevel=0.02)
    add_box("BoatCabin", (bx + 0.2, by, 1.18), (1.6, 0.74, 0.86), "yx_wood", bevel=0.03)
    add_box("BoatCabinRoof", (bx + 0.2, by, 1.72), (2.0, 0.96, 0.16), "tile_dark", bevel=0.04)
    add_sphere("BoatProw", (bx - 2.15, by, 0.86), (0.30, 0.26, 0.34), "yx_bronze")
    add_cone("BoatProwHorn", (bx - 2.30, by, 1.02), (bx - 2.62, by, 1.36), 0.10, "yx_bronze", verts=6)
    add_sphere("BoatStern", (bx + 2.10, by, 0.84), (0.26, 0.24, 0.30), "yx_wood_d")
    for sx in (-1.6, -0.5, 0.9, 1.9):
        add_cyl("BoatLanternPole", (bx + sx, by + 0.30, 0.78), (bx + sx, by + 0.30, 1.30), 0.025, 0.025, "yx_wood_d", verts=5)
        add_sphere("BoatLantern", (bx + sx, by + 0.30, 1.34), (0.09, 0.09, 0.12), "yx_lantern")
    # 红彼岸花（前场）
    def lily(cx, cy, n, seed):
        for k in range(n):
            a = seed + k * 2.1
            r = 0.28 + 0.20 * math.sin(k * 1.7 + seed)
            fx, fy = cx + math.cos(a) * r, cy + math.sin(a) * r
            add_cyl("LilyStem", (fx, fy, 0.42), (fx, fy, 0.92), 0.018, 0.014, "yx_moss", verts=5)
            add_sphere("LilyBloom", (fx, fy, 0.95), (0.14, 0.14, 0.07), "yz_red")
            add_cone("LilyPetal", (fx, fy, 0.96), (fx + 0.16 * math.cos(a), fy + 0.16 * math.sin(a), 1.08), 0.05, "yz_red_l", verts=5)

    lily(-3.4, -1.2, 4, 0.3)
    lily(3.6, -1.3, 5, 1.4)
    lily(0.6, -1.5, 3, 2.2)
    lily(5.6, 0.8, 4, 0.9)
    # 远景浮岛楼阁（后左、后右）
    for s, fx, fy in ((1.0, -5.6, 4.6), (-1.0, -0.4, 6.2)):
        add_cone("FlRock", (fx, fy, 0.2), (fx, fy, 2.6), 1.7, "stone_dark", verts=7)
        add_box("FlBody", (fx, fy, 3.1), (1.9, 1.5, 0.9), "yx_wood_d", bevel=0.04)
        add_box("FlRoof1", (fx, fy, 3.72), (2.5, 2.0, 0.22), "tile_dark", bevel=0.05)
        add_box("FlRoof2", (fx, fy, 4.12), (1.7, 1.4, 0.20), "tile_dark", bevel=0.05)
        add_cone("FlRoof3", (fx, fy, 4.24), (fx, fy, 4.86), 1.05, "tile_dark", verts=4)
        add_sphere("FlWindow", (fx, fy - 0.78, 3.1), (0.28, 0.06, 0.24), "amber")
    L.finish_static("scene_guixu.glb", "SceneGuixu", outline=0.022)


# ============================================================================
# 3. 黄泉芦野
# ============================================================================
def build_huangquan():
    # 土丘与芦荡水面
    add_cyl("WildGround", (0, 0.3, 0.0), (0, 0.3, 0.26), 6.6, 6.2, "bamboo_dark", verts=20)
    add_cyl("WildPath", (0, -0.4, 0.26), (0, -0.4, 0.31), 3.4, 3.0, "stone", verts=16)
    add_cyl("WildWater", (-3.8, 2.2, 0.05), (-3.8, 2.2, 0.20), 2.4, 2.3, "teal_dark" if False else "bamboo_dark", verts=16)
    # 石碑群（歪斜、带碑帽与碑文刻线）
    def stele(x, y, h=1.7, lean=6.0, ry=0.0):
        add_box("StBody", (x, y, 0.26 + h * 0.5), (0.62, 0.16, h), "stone", rot=(lean, 0, ry), bevel=0.03)
        add_box("StCap", (x, y, 0.26 + h + 0.10), (0.78, 0.24, 0.18), "stone_dark", rot=(lean, 0, ry), bevel=0.04)
        add_sphere("StTop", (x, y, 0.26 + h + 0.24), (0.24, 0.12, 0.14), "stone_dark")
        for k in range(3):
            add_strip("StText", (x - 0.14, y - 0.095, 0.26 + h * 0.72 - k * 0.26), (x + 0.14, y - 0.095, 0.26 + h * 0.72 - k * 0.26), 0.035, 0.02, "yx_bronze_d")
        add_cone("StFlame", (x + 0.30, y - 0.05, 0.26 + h + 0.45), (x + 0.34, y - 0.07, 0.26 + h + 0.78), 0.09, "yx_lantern", verts=6)

    stele(-3.4, 0.2, 1.9, 8.0, 12.0)
    stele(-2.2, 2.0, 1.7, -5.0, -8.0)
    stele(-4.4, -1.2, 1.6, 12.0, 20.0)
    stele(0.4, 3.0, 1.5, 4.0, -4.0)
    # 石拱桥（右后）：立面上的半圆石环 + 桥面石板 + 残栏
    bx, by = 3.6, 1.6
    add_torus("BrArch", (bx, by, 0.55), 1.65, 0.24, "stone", rot=(90, 0, 0), maj_seg=18, min_seg=7)
    add_torus("BrArchTrim", (bx, by, 0.55), 1.88, 0.10, "stone_dark", rot=(90, 0, 0), maj_seg=18, min_seg=5)
    for k in range(7):
        a = math.radians(24 + k * 22)
        px = bx + 1.65 * math.cos(a)
        pz = 0.55 + 1.65 * math.sin(a)
        add_box("BrDeck", (px, by, pz + 0.26), (0.52, 1.05, 0.14), "stone_dark", rot=(0, -(90 - math.degrees(a)), 0), bevel=0.02)
        if k % 2 == 0:
            add_box("BrPost", (px, by - 0.50, pz + 0.48), (0.16, 0.16, 0.36), "stone", bevel=0.02)
    add_box("BrBankL", (bx - 1.85, by, 0.72), (1.1, 1.5, 1.1), "stone_dark", bevel=0.06)
    add_box("BrBankR", (bx + 1.75, by, 0.78), (0.9, 1.4, 1.0), "stone_dark", bevel=0.06)
    add_sphere("BrMoss", (bx - 0.9, by + 0.25, 1.55), (0.55, 0.26, 0.20), "yx_moss")
    add_sphere("BrMoss2", (bx + 0.9, by - 0.1, 1.50), (0.48, 0.26, 0.18), "yx_moss")
    # 垂柳（两株）
    def willow(x, y, h=3.8, lean=0.5, ry=0.0):
        add_cyl("WlTrunk", (x, y, 0.24), (x + lean, y + 0.1, h * 0.62), 0.28, 0.18, "yx_bronze_d", verts=9)
        add_cyl("WlTrunk2", (x + lean, y + 0.1, h * 0.62), (x + lean * 1.6, y + 0.2, h), 0.18, 0.10, "yx_bronze_d", verts=8)
        top = Vector((x + lean * 1.6, y + 0.2, h))
        for k in range(9):
            a = k * 2.399 + ry
            r = 0.5 + 0.5 * (k % 3) * 0.45
            fx, fy = top.x + math.cos(a) * r, top.y + math.sin(a) * r
            add_sphere("WlLeaf", (fx, fy, h - 0.1 + 0.12 * math.sin(k)), (0.55, 0.55, 0.26), "pine")
            add_cyl("WlStrand", (fx, fy, h - 0.2), (fx + 0.12 * math.cos(a), fy + 0.12 * math.sin(a), h - 1.5 - 0.3 * (k % 2)), 0.035, 0.02, "yx_moss", verts=5)

    willow(-4.6, 2.8, 4.2, 0.5, 0.4)
    willow(4.9, 3.6, 4.0, -0.4, 1.2)
    # 芦草（成丛：细杆 + 穗）
    def reeds(cx, cy, n, seed, hmax=1.9):
        for k in range(n):
            a = seed + k * 1.31
            r = 0.15 + 0.55 * abs(math.sin(k * 2.3 + seed))
            rx, ry = cx + math.cos(a) * r, cy + math.sin(a) * r * 0.7
            h = hmax * (0.65 + 0.35 * abs(math.sin(k * 1.7 + seed)))
            add_cone("ReedStem", (rx, ry, 0.24), (rx + 0.10 * math.sin(a), ry + 0.08 * math.cos(a), 0.24 + h), 0.045, "yx_reed", verts=5)
            add_sphere("ReedPlume", (rx + 0.11 * math.sin(a), ry + 0.09 * math.cos(a), 0.24 + h + 0.10), (0.09, 0.07, 0.22), "yx_reed" if k % 3 else "paper")

    for (cx, cy, n, sd) in ((-5.0, 0.2, 7, 0.2), (-4.2, -1.8, 6, 1.1), (-1.4, -2.4, 5, 2.0), (1.2, -2.6, 5, 0.7),
                            (5.0, -0.6, 7, 1.7), (4.6, 1.0, 5, 2.6), (-2.8, 3.6, 6, 0.5), (0.8, 3.8, 4, 1.9), (2.0, -1.8, 4, 2.9)):
        reeds(cx, cy, n, sd)
    # 提灯（暖黄）
    for (lx, ly, lz) in ((-3.1, -0.9, 1.28), (3.7, 0.35, 1.22)):
        add_cyl("LpPost", (lx, ly, 0.26), (lx, ly, lz + 0.16), 0.06, 0.05, "yx_wood_d", verts=6)
        lanternglow = add_sphere("LpLantern", (lx, ly, lz), (0.16, 0.16, 0.20), "glow_warm")
        add_cone("LpCap", (lx, ly, lz + 0.18), (lx, ly, lz + 0.32), 0.20, "yx_wood_d", verts=6)
    # 鬼火（青绿）
    for (gx, gy, gz) in ((-2.6, 1.2, 1.9), (1.9, 2.4, 1.6), (4.9, -0.9, 1.3), (-0.8, -1.6, 1.2)):
        add_sphere("GhostFire", (gx, gy, gz), (0.20, 0.20, 0.24), "yx_lantern")
        add_cone("GhostWisp", (gx, gy, gz + 0.2), (gx + 0.16, gy + 0.05, gz + 0.72), 0.10, "yx_lantern", verts=6)
    # 散落石块与纸钱
    for (rx, ry, rs) in ((1.4, 0.6, 0.42), (-1.6, -1.2, 0.34), (2.7, -0.6, 0.30), (-0.2, 1.6, 0.36)):
        add_ico("WlRock", (rx, ry, 0.26 + rs * 0.4), (rs, rs * 0.8, rs * 0.7), "stone_dark")
    for k in range(9):
        a = 0.6 + k * 0.72
        rr = 1.2 + 0.9 * (k % 3)
        add_box("PaperSlip", (math.cos(a) * rr, math.sin(a) * rr - 0.4, 0.34), (0.26, 0.16, 0.015), "paper", rot=(0, 0, (k * 37) % 180))
    L.finish_static("scene_huangquan.glb", "SceneHuangquan", outline=0.020)


# ============================================================================
# 4. 骨瓷窑坊
# ============================================================================
def build_yaofang():
    # 院子地面 + 中央石砖（红框 + 青裂发光）
    add_box("YfFloor", (0, 0.4, 0.10), (11.0, 7.6, 0.20), "tile_dark", bevel=0.04)
    add_box("YfSquare", (0, 0.2, 0.215), (3.8, 3.0, 0.05), "stone_dark", bevel=0.02)
    for s in (1.0, -1.0):
        add_strip("YfFrameX", (-2.15, 0.2 + s * 1.70, 0.23), (2.15, 0.2 + s * 1.70, 0.23), 0.16, 0.04, "yx_wood_l")
        add_strip("YfFrameZ", (s * 2.15, 0.2 - 1.70, 0.23), (s * 2.15, 0.2 + 1.70, 0.23), 0.16, 0.04, "yx_wood_l")
    for (c1, c2) in (((-1.2, -0.8), (-0.2, 0.3)), ((-0.2, 0.3), (0.9, -0.2)), ((0.9, -0.2), (1.4, 0.9)), ((-1.5, 0.6), (-0.6, -0.4))):
        add_strip("YfCrack", (c1[0], 0.2 + c1[1], 0.245), (c2[0], 0.2 + c2[1], 0.245), 0.06, 0.03, "yz_teal")
    # 主厂房：四红柱 + 双坡瓦顶 + 挂面具 + 货架陶罐
    hy = 3.0
    for cx in (-3.6, -1.2, 1.2, 3.6):
        add_cyl("YfPillar", (cx, hy, 0.20), (cx, hy, 3.9), 0.26, 0.24, "yx_terracotta", verts=10)
        add_cyl("YfPillarBand", (cx, hy, 0.22), (cx, hy, 0.52), 0.31, 0.30, "yx_bronze_d", verts=10)
        add_cyl("YfPillarRing", (cx, hy, 3.60), (cx, hy, 3.74), 0.29, 0.29, "yx_wood_d", verts=10)
    add_box("YfBackWall", (0, hy + 0.55, 2.0), (8.4, 0.30, 3.6), "yx_wood_d", bevel=0.03)
    add_box("YfBeam", (0, hy, 3.86), (8.6, 0.40, 0.40), "yx_wood_l", bevel=0.04)
    add_box("YfBeamSign", (0, hy - 0.24, 3.72), (2.8, 0.10, 0.42), "yx_wood_l", bevel=0.02)
    add_box("YfRoofLow", (0, hy + 0.1, 4.16), (9.6, 2.6, 0.26), "tile_dark", bevel=0.05)
    add_box("YfRoofMid", (0, hy + 0.2, 4.56), (8.4, 1.8, 0.24), "tile_dark", bevel=0.05)
    add_box("YfRidge", (0, hy + 0.2, 4.82), (8.8, 0.34, 0.26), "yx_bronze_d", bevel=0.05)
    for s in (1.0, -1.0):
        add_cone("YfEave", (s * 4.7, hy - 1.05, 4.22), (s * 5.25, hy - 1.15, 4.62), 0.14, "yx_bronze", verts=6)
        # 檐下悬挂的青铜面具
        for mx in (2.2, 2.5):
            add_sphere("YfMask", (s * mx, hy - 0.42, 3.38), (0.20, 0.10, 0.26), "yx_bronze")
            add_box("YfMaskEye", (s * mx - 0.07, hy - 0.51, 3.42), (0.05, 0.03, 0.03), "yz_char")
            add_box("YfMaskEye", (s * mx + 0.07, hy - 0.51, 3.42), (0.05, 0.03, 0.03), "yz_char")
            add_cyl("YfMaskCord", (s * mx, hy - 0.42, 3.62), (s * mx, hy - 0.42, 3.86), 0.015, 0.015, "yz_red", verts=5)
    # 货架（左后 / 右后）：陶罐、碗、瓷瓶
    def shelf(x, y, ry=0.0, jars=4):
        add_box("YfShelf", (x, y, 1.20), (0.50, 1.7, 2.0), "yx_wood_d", rot=(0, 0, ry), bevel=0.02)
        for lv in range(3):
            z = 0.72 + lv * 0.52
            add_box("YfShelfBoard", (x, y - 0.22, z - 0.06), (0.62, 1.76, 0.07), "yx_wood", rot=(0, 0, ry), bevel=0.02)
            for k in range(jars):
                jx = x - 0.6 + k * 1.2 / max(1, jars - 1)
                add_sphere("YfJar", (jx, y - 0.22, z + 0.14), (0.13, 0.13, 0.18), "yx_clay" if (k + lv) % 2 else "yx_porcelain")
                add_cyl("YfJarMouth", (jx, y - 0.22, z + 0.30), (jx, y - 0.22, z + 0.38), 0.075, 0.09, "yx_clay", verts=8)

    shelf(-4.0, 1.2, 0.18, 4)
    shelf(4.0, 1.0, -0.22, 4)
    # 陶窑两座（后中左 / 后中右）
    def kiln(x, y, s=1.0):
        add_box("KlBase", (x, y, 0.40), (1.4 * s, 1.2 * s, 0.40), "stone_dark", bevel=0.05)
        add_cyl("KlBody", (x, y, 0.60), (x, y, 1.55 * s), 0.62 * s, 0.52 * s, "yx_clay", verts=14)
        add_cyl("KlDome", (x, y, 1.55 * s), (x, y, 1.92 * s), 0.52 * s, 0.20 * s, "yx_clay", verts=14)
        add_cyl("KlChimney", (x, y, 1.88 * s), (x, y, 2.55 * s), 0.16 * s, 0.13 * s, "stone_dark", verts=8)
        add_box("KlMouth", (x, y - 0.56 * s, 0.94 * s), (0.62 * s, 0.16, 0.72 * s), "yx_bronze_d", bevel=0.04)
        add_box("KlFire", (x, y - 0.62 * s, 0.94 * s), (0.44 * s, 0.10, 0.52 * s), "yx_fire")
        add_box("KlArch", (x, y - 0.58 * s, 0.94 * s + 0.44 * s), (0.74 * s, 0.20, 0.12 * s), "stone", bevel=0.03)

    kiln(-2.4, 2.1, 1.0)
    kiln(2.2, 2.1, 1.05)
    # 左侧「陶俑架」：一排排小陶俑
    tx, ty = -4.6, -0.8
    add_box("TwRack", (tx, ty, 1.10), (0.9, 2.0, 0.08), "yx_wood_d", rot=(0, 0, 70), bevel=0.02)
    add_cyl("TwLegA", (tx - 0.42, ty + 0.70, 0.2), (tx - 0.42, ty + 0.70, 1.10), 0.07, 0.07, "yx_wood_d", verts=6)
    add_cyl("TwLegB", (tx - 0.42, ty - 0.70, 0.2), (tx - 0.42, ty - 0.70, 1.10), 0.07, 0.07, "yx_wood_d", verts=6)
    for row in range(2):
        for k in range(4):
            wx = tx + 0.10 + row * 0.32
            wy = ty - 0.72 + k * 0.48
            wz = 1.14 + row * 0.5 if row == 0 else 1.14
            add_cyl("TwBody", (wx, wy, wz + 0.0), (wx, wy, wz + 0.42), 0.11, 0.09, "yx_terracotta", verts=8)
            add_sphere("TwHead", (wx, wy, wz + 0.52), (0.085, 0.085, 0.10), "yx_terracotta")
            add_cyl("TwHat", (wx, wy, wz + 0.58), (wx, wy, wz + 0.68), 0.06, 0.085, "yx_bronze_d", verts=7)
    # 前景三座圆火炉 + 熔浆沟
    def furnace(x, y, s=1.0):
        add_cyl("FnBody", (x, y, 0.22), (x, y, 0.86 * s), 0.78 * s, 0.66 * s, "stone_dark", verts=16)
        add_cyl("FnRing", (x, y, 0.86 * s), (x, y, 1.0 * s), 0.72 * s, 0.72 * s, "yx_bronze_d", verts=16)
        add_cyl("FnMolten", (x, y, 0.90 * s), (x, y, 1.02 * s), 0.56 * s, 0.54 * s, "yx_fire", verts=16)
        add_sphere("FnBubble", (x + 0.12 * s, y - 0.08 * s, 1.06 * s), (0.16 * s, 0.16 * s, 0.10 * s), "ember")
        add_sphere("FnBubble2", (x - 0.20 * s, y + 0.05 * s, 1.04 * s), (0.11 * s, 0.11 * s, 0.08 * s), "amber")

    furnace(-3.3, -2.2, 1.0)
    furnace(0.0, -2.9, 1.05)
    furnace(3.3, -2.2, 1.0)
    add_strip("FnLavaA", (-3.3, -2.2, 0.23), (-1.6, -1.2, 0.23), 0.22, 0.10, "yx_fire")
    add_strip("FnLavaB", (3.3, -2.2, 0.23), (1.6, -1.2, 0.23), 0.22, 0.10, "yx_fire")
    add_strip("FnLavaC", (0.0, -2.9, 0.23), (0.0, -2.0, 0.23), 0.22, 0.10, "yx_fire")
    # 大染缸/坩埚 + 散落陶罐木桶
    add_cyl("YfVat", (2.4, -0.5, 0.22), (2.4, -0.5, 1.05), 0.62, 0.72, "yx_bronze_d", verts=16)
    add_cyl("YfVatLiquid", (2.4, -0.5, 0.98), (2.4, -0.5, 1.06), 0.60, 0.58, "yx_fire", verts=16)
    for (vx, vy, vs) in ((-1.6, 0.6, 0.30), (1.0, 1.4, 0.26), (-0.9, -0.3, 0.22), (3.6, 1.9, 0.28), (-3.5, 1.9, 0.24)):
        add_sphere("YfPot", (vx, vy, 0.22 + vs), (vs, vs, vs * 1.25), "yx_porcelain" if int(vx * 10) % 2 else "yx_clay")
        add_cyl("YfPotNeck", (vx, vy, 0.22 + vs * 2.0), (vx, vy, 0.22 + vs * 2.35), vs * 0.55, vs * 0.68, "yx_clay", verts=8)
    L.finish_static("scene_yaofang.glb", "SceneYaofang", outline=0.020)


# ============================================================================
# 5. 星槎玉京
# ============================================================================
def build_yujing():
    # 八角白玉台 + 台阶
    add_cyl("JpBase", (0, 0, 0.0), (0, 0, 0.46), 5.6, 5.9, "yx_jade", verts=8)
    add_cyl("JpTop", (0, 0, 0.46), (0, 0, 0.56), 5.5, 5.5, "yx_jade_l", verts=8)
    for i in range(4):
        add_box("JpStep%d" % i, (0, -5.7 - 0.42 * i, 0.40 - 0.10 * i), (3.4 + 0.3 * i, 0.44, 0.20 - 0.02 * i), "yx_jade_l", bevel=0.03)
    # 台面星纹法阵
    add_torus("JpRingA", (0, 0, 0.58), 2.3, 0.05, "yx_jade_d", maj_seg=28, min_seg=5)
    add_torus("JpRingB", (0, 0, 0.58), 1.55, 0.045, "yx_jade_d", maj_seg=24, min_seg=5)
    add_torus("JpRingC", (0, 0, 0.58), 0.62, 0.05, "yx_blue", maj_seg=18, min_seg=5)
    for k in range(8):
        a = k * math.pi / 4.0
        add_strip("JpRay", (math.cos(a) * 0.70, math.sin(a) * 0.70, 0.575), (math.cos(a) * 1.50, math.sin(a) * 1.50, 0.575), 0.07, 0.03, "yx_jade_d")
    # 望柱石栏（沿台缘）
    n_post = 14
    prev = None
    for k in range(n_post):
        a = k * math.tau / n_post + 0.12
        if abs(math.sin(a)) > 0.86 and math.cos(a) < 0.2:
            prev = None
            continue
        r = 5.3
        px, py = math.cos(a) * r, math.sin(a) * r
        add_cyl("JpPost", (px, py, 0.56), (px, py, 1.56), 0.13, 0.11, "yx_jade", verts=8)
        add_sphere("JpPostCap", (px, py, 1.66), (0.16, 0.16, 0.15), "yx_jade_l")
        if k % 3 == 0:
            add_sphere("JpPostKnot", (px, py - 0.16, 1.38), (0.11, 0.06, 0.11), "yz_red")
        if prev is not None:
            add_strip("JpRail", (prev[0], prev[1], 1.36), (px, py, 1.36), 0.12, 0.10, "yx_jade_l")
            add_strip("JpRail2", (prev[0], prev[1], 0.94), (px, py, 0.94), 0.10, 0.08, "yx_jade")
        prev = (px, py)
    # 白玉牌坊（后中）
    px, py = -0.9, 2.9
    for cx in (-1.75, -0.70, 0.70, 1.75):
        add_box("PfCol", (px + cx, py, 2.35), (0.34, 0.34, 3.6), "yx_jade_l", bevel=0.04)
        add_box("PfColBase", (px + cx, py, 0.82), (0.52, 0.52, 0.50), "yx_jade", bevel=0.05)
    add_box("PfLintel1", (px, py, 3.52), (4.4, 0.36, 0.34), "yx_jade_l", bevel=0.05)
    add_box("PfLintel2", (px, py, 4.26), (4.0, 0.40, 0.30), "yx_jade_l", bevel=0.05)
    add_box("PfCarve", (px, py - 0.21, 3.90), (2.6, 0.08, 0.36), "yx_jade", bevel=0.02)
    add_box("PfRoof", (px, py, 4.58), (4.6, 0.90, 0.18), "yx_tile", bevel=0.05)
    add_box("PfRoofTop", (px, py, 4.78), (3.4, 0.60, 0.14), "yx_tile", bevel=0.04)
    for s in (1.0, -1.0):
        add_cone("PfEave", (px + s * 2.28, py, 4.62), (px + s * 2.66, py, 4.86), 0.10, "yx_tile", verts=6)
        add_torus("PfKnot", (px + s * 0.98, py - 0.24, 3.24), 0.12, 0.04, "yz_red", rot=(90, 0, 0), maj_seg=12, min_seg=5)
        add_cyl("PfKnotTassel", (px + s * 0.98, py - 0.24, 3.12), (px + s * 0.98, py - 0.24, 2.82), 0.025, 0.06, "yz_red", verts=6)
    # 钟亭（右）
    tx, ty = 3.5, 0.35
    for (cx, cy) in ((-0.62, -0.62), (0.62, -0.62), (-0.62, 0.62), (0.62, 0.62)):
        add_box("BlCol", (tx + cx, ty + cy, 2.10), (0.18, 0.18, 3.0), "yx_jade_l", bevel=0.03)
        add_box("BlColBase", (tx + cx, ty + cy, 0.70), (0.30, 0.30, 0.28), "yx_jade", bevel=0.03)
    add_box("BlBeam", (tx, ty, 3.56), (1.80, 1.80, 0.18), "yx_jade", bevel=0.04)
    add_cone("BlRoof", (tx, ty, 3.66), (tx, ty, 4.72), 1.62, "yx_tile", verts=4)
    add_sphere("BlFinial", (tx, ty, 4.74), (0.12, 0.12, 0.20), "yx_jade_l")
    add_cyl("BlBell", (tx, ty, 2.62), (tx, ty, 3.44), 0.34, 0.22, "yx_bronze", verts=12)
    add_sphere("BlClapper", (tx, ty, 2.54), (0.10, 0.10, 0.12), "yx_bronze_d")
    for s in (1.0, -1.0):
        add_torus("BlKnot", (tx + s * 1.0, ty - 0.4, 3.34), 0.10, 0.035, "yz_red", rot=(90, 0, 0), maj_seg=12, min_seg=5)
    # 星槎（左后 · 白玉星船 + 云帆）
    sx, sy = -4.3, 1.2
    _s(add_sphere("StarHull", (sx, sy, 1.05), (2.9, 0.80, 0.62), "yx_jade"), 1, 1, 1)
    add_box("StarDeck", (sx, sy, 1.38), (4.2, 0.9, 0.10), "yx_jade_l", bevel=0.03)
    add_sphere("StarProw", (sx - 2.65, sy, 1.28), (0.42, 0.34, 0.46), "yx_jade_l")
    add_cone("StarProwHorn", (sx - 2.80, sy, 1.46), (sx - 3.10, sy, 2.02), 0.14, "yx_jade_l", verts=6)
    add_sphere("StarStern", (sx + 2.55, sy, 1.22), (0.34, 0.32, 0.40), "yx_jade")
    add_cyl("StarMast", (sx - 0.6, sy, 1.4), (sx - 0.6, sy, 5.2), 0.075, 0.055, "yx_wood", verts=8)
    add_box("StarSail", (sx - 0.42, sy, 3.62), (1.95, 0.06, 2.15), "yx_jade_l", bevel=0.02)
    add_torus("StarEmblem", (sx - 0.42, sy - 0.07, 3.70), 0.44, 0.07, "yx_star", rot=(90, 0, 0), maj_seg=18, min_seg=5)
    for k in range(4):
        add_strip("StarSailRib", (sx - 1.3, sy - 0.04, 2.80 + k * 0.55), (sx + 0.45, sy - 0.04, 2.80 + k * 0.55), 0.05, 0.05, "yx_jade_d")
    add_strip("StarRopeA", (sx - 0.6, sy, 5.15), (sx - 2.5, sy, 1.62), 0.04, 0.04, "yx_wood")
    add_strip("StarRopeB", (sx - 0.6, sy, 5.15), (sx + 1.5, sy, 1.60), 0.04, 0.04, "yx_wood")
    # 云松（两株，层叠针叶球）
    def cloudpine(x, y, h=3.4, flip=1.0):
        add_cyl("CpTrunk", (x, y, 0.56), (x + 0.30 * flip, y, h * 0.60), 0.20, 0.13, "yx_bronze_d", verts=8)
        add_cyl("CpTrunk2", (x + 0.30 * flip, y, h * 0.60), (x + 0.10 * flip, y - 0.1, h), 0.13, 0.08, "yx_bronze_d", verts=8)
        for (dx, dy, dz, sc) in ((0.10, 0.0, 1.0, 0.95), (-0.55, 0.25, 0.80, 0.72), (0.80, -0.2, 0.84, 0.70), (0.30, 0.1, 1.10, 0.60)):
            add_sphere("CpPad", (x + dx * flip, y + dy, h * dz), (sc, sc * 0.85, sc * 0.24), "pine")
            add_sphere("CpPadLight", (x + dx * flip, y + dy - 0.1, h * dz + 0.14), (sc * 0.7, sc * 0.6, sc * 0.16), "pine_light")

    cloudpine(4.7, -2.0, 3.6, -1.0)
    cloudpine(-2.6, 3.4, 3.2, 1.0)
    # 远处灯楼（后右 + 后左）
    for (tx2, ty2, th, sc) in ((3.6, 3.6, 2.2, 1.0), (-3.8, 3.2, 2.0, 0.85)):
        add_box("PgBody1", (tx2, ty2, 0.9), (2.0 * sc, 1.7 * sc, 1.2), "yx_jade", bevel=0.05)
        add_box("PgRoof1", (tx2, ty2, 1.60), (2.6 * sc, 2.2 * sc, 0.20), "yx_tile", bevel=0.05)
        add_box("PgBody2", (tx2, ty2, 2.05), (1.5 * sc, 1.3 * sc, 0.9), "yx_jade_l", bevel=0.04)
        add_box("PgRoof2", (tx2, ty2, 2.60), (2.1 * sc, 1.8 * sc, 0.18), "yx_tile", bevel=0.05)
        add_cone("PgTop", (tx2, ty2, 2.68), (tx2, ty2, 3.30 * sc), 0.95 * sc, "yx_tile", verts=4)
        add_sphere("PgWindow", (tx2, ty2 - 0.66 * sc, 2.05), (0.26 * sc, 0.06, 0.22 * sc), "amber")
    # 云团（台缘）
    for (cx, cy, cz, cs) in ((-5.6, -1.6, 0.9, 1.5), (5.4, -1.8, 0.8, 1.4), (0.6, 5.4, 1.0, 1.8), (-2.4, -5.0, 0.7, 1.3), (3.4, 4.9, 0.8, 1.4)):
        add_sphere("YjCloud", (cx, cy, cz), (cs, cs * 0.8, cs * 0.42), "yx_jade_l")
        add_sphere("YjCloudB", (cx + cs * 0.6, cy + 0.2, cz + 0.18), (cs * 0.7, cs * 0.6, cs * 0.34), "yx_jade_l")
    L.finish_static("scene_yujing.glb", "SceneYujing", outline=0.022)


BUILDERS = [
    ("siming", build_siming),
    ("scene_guixu", build_guixu),
    ("scene_huangquan", build_huangquan),
    ("scene_yaofang", build_yaofang),
    ("scene_yujing", build_yujing),
]

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = set(argv)
    for name, fn in BUILDERS:
        if only and name not in only:
            continue
        L.reset()
        try:
            fn()
            print("WB_BUILT", name, flush=True)
        except Exception as e:  # noqa
            import traceback
            traceback.print_exc()
            print("WB_FAIL", name, e, flush=True)