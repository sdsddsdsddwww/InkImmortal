"""InkImmortal 2.5D v3 hero SKIN: 晏昭 · 九泉执灯人 (WorkBuddy 九泉引灯录设定图) (realistic dark palette, 7.5 heads, 1.80 m)
-> assets/models/hero.glb  (skinned 20-bone armature, 13 baked actions @24fps)
-> docs/design/actions/*.png (multi-angle action preview contact sheets)

Actions: Idle(48) Walk(28) Run(16) Attack1(14) Attack2(14) Attack3(20) Heavy(26)
         Cast(22) Dash(10) Hit(10) Death(28) Meditate(48) Victory(40)
Design: dark indigo-charcoal layered robe (交领), crimson sash & trims, leather bracers,
left steel pauldron, crimson-black half cape (own bone), high ponytail, drawn jian in right hand
with glowing edge.  All parts carry an inverted-hull ink outline shell (Hades-like look).

Run (export GLB):
  blender.exe --background --factory-startup --python E:/GODOT/InkImmortal/tools/hero25d_build.py
Env:
  H25_PREVIEW=1   also render multi-angle action sheets to docs/design/actions/
  H25_ONLY=A,B    limit preview to listed actions
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy
from mathutils import Euler, Quaternion, Vector

import ink_lib as L
from ink_lib import add_box, add_cone, add_cyl, add_sphere, add_strip, add_torus

ROOT = "E:/GODOT/InkImmortal"
SHEET_DIR = ROOT + "/docs/design/actions"
TMP_DIR = "E:/GODOT/temp/hero25d"
os.makedirs(SHEET_DIR, exist_ok=True)
os.makedirs(TMP_DIR, exist_ok=True)

# ============================================================================
# 1. RIG
# ============================================================================
BONES = [
    ("root", (0, 0, 0.0), (0, 0, 0.18), None),
    ("hips", (0, 0, 0.96), (0, 0, 1.08), "root"),
    ("spine", (0, 0, 1.08), (0, 0, 1.24), "hips"),
    ("chest", (0, 0, 1.24), (0, 0, 1.46), "spine"),
    ("neck", (0, 0, 1.46), (0, 0, 1.55), "chest"),
    ("head", (0, 0, 1.55), (0, 0, 1.82), "neck"),
    ("ponytail", (0, 0.05, 1.80), (0.02, 0.17, 1.36), "head"),
    ("cape", (0, 0.10, 1.44), (0, 0.32, 0.62), "chest"),
    ("upper_arm_L", (0.172, 0, 1.445), (0.203, 0, 1.17), "chest"),
    ("forearm_L", (0.203, 0, 1.17), (0.210, -0.02, 0.905), "upper_arm_L"),
    ("hand_L", (0.210, -0.02, 0.905), (0.211, -0.03, 0.80), "forearm_L"),
    ("upper_arm_R", (-0.172, 0, 1.445), (-0.203, 0, 1.17), "chest"),
    ("forearm_R", (-0.203, 0, 1.17), (-0.210, -0.02, 0.905), "upper_arm_R"),
    ("hand_R", (-0.210, -0.02, 0.905), (-0.211, -0.03, 0.80), "forearm_R"),
    ("thigh_L", (0.095, 0, 0.94), (0.10, 0, 0.50), "hips"),
    ("shin_L", (0.10, 0, 0.50), (0.095, 0.008, 0.09), "thigh_L"),
    ("foot_L", (0.095, 0.008, 0.09), (0.095, -0.13, 0.04), "shin_L"),
    ("thigh_R", (-0.095, 0, 0.94), (-0.10, 0, 0.50), "hips"),
    ("shin_R", (-0.10, 0, 0.50), (-0.095, 0.008, 0.09), "thigh_R"),
    ("foot_R", (-0.095, 0.008, 0.09), (-0.095, -0.13, 0.04), "shin_R"),
]


# ============================================================================
# 2. MESH PARTS — 晏昭 · 九泉执灯人（WorkBuddy 设定图转 3D：米白道袍 / 朱红镶边 / 乌纱高冠 / 悬灯佩剑）
#    与云逸共用同一套 20 骨骼，所有既有动作 + 动捕切片直接可用
# ============================================================================
def build_parts():
    parts = []

    def reg(ob, bind):
        parts.append((ob, bind))

    # ---------------- robe torso (米白底袍 + 朱红交领) ----------------
    torso = add_cyl("RobeTorso", (0, 0, 1.045), (0, 0, 1.435), 0.132, 0.160, "yz_cream", verts=18)
    torso.scale = (1.0, 0.72, 1.0)
    reg(torso, "chest")
    reg(add_sphere("Yoke", (0, 0, 1.425), (0.184, 0.102, 0.064), "yz_cream_l"), "chest")
    # 交领：黑内领 + 朱红外襟压边 + 金线
    reg(add_strip("InnerCollarL", (0.058, -0.096, 1.452), (-0.024, -0.112, 1.285), 0.034, 0.018, "yz_black"), "chest")
    reg(add_strip("InnerCollarR", (-0.058, -0.096, 1.452), (0.024, -0.112, 1.285), 0.034, 0.018, "yz_black"), "chest")
    reg(add_strip("JiaoLingL", (0.082, -0.102, 1.448), (-0.034, -0.114, 1.135), 0.052, 0.022, "yz_red"), "chest")
    reg(add_strip("JiaoLingR", (-0.082, -0.102, 1.448), (0.022, -0.116, 1.215), 0.052, 0.022, "yz_cream_l"), "chest")
    reg(add_strip("JiaoLingTrim", (-0.088, -0.103, 1.452), (-0.062, -0.112, 1.352), 0.012, 0.018, "yz_red"), "chest")
    reg(add_strip("JiaoLingGold", (0.092, -0.104, 1.448), (0.040, -0.118, 1.300), 0.010, 0.016, "yz_gold"), "chest")
    reg(add_sphere("NeckOpening", (0, -0.072, 1.444), (0.044, 0.034, 0.052), "yz_skin"), "chest")
    # 胸前祥云绣（朱红小云头）
    for (sx, sz, ln) in ((0.060, 1.360, 0.050), (0.096, 1.318, 0.038), (-0.088, 1.372, 0.042)):
        reg(add_strip("CloudChest", (sx, -0.110, sz), (sx - ln, -0.112, sz - 0.012), 0.012, 0.014, "yz_red_l"), "chest")

    # ---------------- waist: 墨玉腰带 + 金云扣 + 朱红垂带 + 悬灯 ----------------
    sash = add_cyl("Sash", (0, 0, 0.992), (0, 0, 1.082), 0.140, 0.144, "yz_black_l", verts=18)
    sash.scale = (1.0, 0.72, 1.0)
    reg(sash, "hips")
    belt = add_cyl("Belt", (0, 0, 1.048), (0, 0, 1.108), 0.148, 0.148, "yz_char", verts=18)
    belt.scale = (1.0, 0.72, 1.0)
    reg(belt, "hips")
    reg(add_box("Buckle", (0, -0.112, 1.080), (0.078, 0.028, 0.058), "yz_gold", bevel=0.012), "hips")
    reg(add_sphere("BuckleGem", (0, -0.128, 1.080), (0.020, 0.012, 0.020), "yz_red_l"), "hips")
    for sx in (-0.04, 0.04):
        reg(add_sphere("BuckleStud", (sx, -0.124, 1.080), (0.010, 0.010, 0.010), "yz_gold_d"), "hips")
    # 朱红垂带（左前两条长带）
    reg(add_strip("RibbonLong", (0.068, -0.116, 1.020), (0.086, -0.156, 0.540), 0.056, 0.012, "yz_red"), "hips")
    reg(add_strip("RibbonLongEdge", (0.084, -0.122, 1.010), (0.108, -0.150, 0.610), 0.016, 0.013, "yz_red_l"), "hips")
    reg(add_strip("RibbonShort", (0.110, -0.100, 1.014), (0.140, -0.130, 0.660), 0.040, 0.012, "yz_red_d"), "hips")
    reg(add_strip("RibbonRight", (-0.075, -0.112, 1.014), (-0.095, -0.140, 0.700), 0.036, 0.012, "yz_red"), "hips")
    # 青云佩珠
    reg(add_torus("JadeRing", (-0.116, -0.110, 0.996), 0.026, 0.009, "jade_v3", maj_seg=14, min_seg=6), "hips")
    reg(add_cyl("JadeTassel", (-0.116, -0.110, 0.966), (-0.116, -0.110, 0.870), 0.005, 0.020, "yz_red"), "hips")
    # 腰间悬灯（右前胯 · 青玉灯芯自发光 + 金顶 + 朱穗）
    lx, ly = 0.168, -0.100
    reg(add_cyl("LanternCord", (lx - 0.030, -0.078, 1.034), (lx, ly, 0.930), 0.006, 0.006, "yz_gold", verts=6), "hips")
    reg(add_sphere("LanternHook", (lx, ly, 0.930), (0.016, 0.016, 0.016), "yz_gold"), "hips")
    reg(add_cone("LanternCap", (lx, ly, 0.905), (lx, ly, 0.858), 0.050, "yz_gold", verts=8), "hips")
    reg(add_cyl("LanternGlass", (lx, ly, 0.858), (lx, ly, 0.742), 0.036, 0.036, "yz_teal", verts=8), "hips")
    reg(add_torus("LanternRing", (lx, ly, 0.742), 0.038, 0.008, "yz_gold", maj_seg=14, min_seg=5), "hips")
    reg(add_cyl("LanternBase", (lx, ly, 0.742), (lx, ly, 0.716), 0.030, 0.026, "yz_gold", verts=8), "hips")
    reg(add_cyl("LanternTassel", (lx, ly, 0.716), (lx, ly, 0.600), 0.006, 0.020, "yz_red", verts=8), "hips")
    for k in range(4):
        ang = k * 1.5708 + 0.785
        ox, oy = 0.040 * math.cos(ang), 0.040 * math.sin(ang)
        reg(add_cyl("LanternRib", (lx + ox, ly + oy, 0.858), (lx + ox, ly + oy, 0.742), 0.005, 0.005, "yz_gold_d", verts=5), "hips")

    # ---------------- long robe skirt (米白长袍 + 墨色内衬裙 + 朱红镶边) ----------------
    under = add_cyl("UnderSkirt", (0, 0, 0.30), (0, 0, 0.70), 0.186, 0.164, "yz_black", verts=20)
    under.scale = (1.0, 0.78, 1.0)
    reg(under, "skirt")
    skirt = add_cyl("Skirt", (0, 0, 0.36), (0, 0, 1.04), 0.214, 0.138, "yz_cream", verts=24)
    skirt.scale = (1.0, 0.80, 1.0)
    reg(skirt, "skirt")
    hem = add_cyl("Hem", (0, 0, 0.345), (0, 0, 0.398), 0.218, 0.214, "yz_cream_d", verts=24)
    hem.scale = (1.0, 0.80, 1.0)
    reg(hem, "skirt")
    hg = add_cyl("HemTrim", (0, 0, 0.398), (0, 0, 0.416), 0.214, 0.212, "yz_red_l", verts=24)
    hg.scale = (1.0, 0.80, 1.0)
    reg(hg, "skirt")
    # 前摆中缝：朱红镶边 + 金色细线，中间露出墨色内衬
    reg(add_strip("SplitTrimL", (0.052, -0.172, 0.36), (0.020, -0.116, 1.03), 0.014, 0.015, "yz_red"), "skirt")
    reg(add_strip("SplitTrimR", (-0.052, -0.172, 0.36), (-0.020, -0.116, 1.03), 0.014, 0.015, "yz_red"), "skirt")
    reg(add_strip("SplitGoldL", (0.064, -0.170, 0.37), (0.032, -0.115, 1.02), 0.007, 0.015, "yz_gold"), "skirt")
    reg(add_strip("SplitGoldR", (-0.064, -0.170, 0.37), (-0.032, -0.115, 1.02), 0.007, 0.015, "yz_gold"), "skirt")
    # 下摆海水江崖 · 朱红云线（左右对称）
    for sx in (1.0, -1.0):
        reg(add_strip("WaveA", (sx * 0.086, -0.160, 0.430), (sx * 0.128, -0.134, 0.470), 0.014, 0.014, "yz_red_l"), "skirt")
        reg(add_strip("WaveB", (sx * 0.130, -0.132, 0.500), (sx * 0.094, -0.156, 0.470), 0.012, 0.014, "yz_red_l"), "skirt")
        reg(add_strip("CloudA", (sx * 0.090, -0.150, 0.560), (sx * 0.134, -0.128, 0.640), 0.016, 0.014, "yz_red"), "skirt")
        reg(add_strip("CloudB", (sx * 0.138, -0.126, 0.670), (sx * 0.100, -0.146, 0.600), 0.012, 0.014, "yz_red_l"), "skirt")

    # ---------------- 背后长发（沿用 ponytail 摆骨：高冠后披发垂至腰际） ----------------
    reg(add_strip("HairBackA", (0.050, 0.088, 1.800), (0.040, 0.168, 1.420), 0.110, 0.030, "yz_hair"), "ponytail")
    reg(add_strip("HairBackB", (-0.050, 0.088, 1.800), (-0.040, 0.168, 1.420), 0.110, 0.030, "yz_hair"), "ponytail")
    reg(add_cyl("HairTail1", (0, 0.110, 1.700), (0.01, 0.175, 1.420), 0.068, 0.052, "yz_hair", verts=12), "ponytail")
    reg(add_cone("HairTail2", (0.01, 0.175, 1.420), (0.02, 0.215, 1.120), 0.052, "yz_hair", verts=12), "ponytail")

    # ---------------- arms: 米白宽袖 + 朱红袖口 + 墨皮护腕（金箍） ----------------
    for side, s in (("L", 1.0), ("R", -1.0)):
        up = "upper_arm_" + side
        fo = "forearm_" + side
        ha = "hand_" + side
        reg(add_sphere("Shoulder" + side, (s * 0.172, 0, 1.428), (0.062, 0.060, 0.058), "yz_cream"), up)
        reg(add_cyl("UpperSleeve" + side, (s * 0.172, 0, 1.445), (s * 0.203, 0, 1.17), 0.056, 0.066, "yz_cream", verts=12), up)
        reg(add_sphere("Elbow" + side, (s * 0.203, 0, 1.17), (0.060, 0.059, 0.058), "yz_cream", smooth=False) if False else add_sphere("Elbow" + side, (s * 0.203, 0, 1.17), (0.060, 0.059, 0.058), "yz_cream"), fo)
        reg(add_cyl("SleeveFore" + side, (s * 0.203, 0, 1.17), (s * 0.208, -0.012, 1.010), 0.062, 0.082, "yz_cream", verts=12), fo)
        reg(add_cyl("CuffTrim" + side, (s * 0.208, -0.012, 1.022), (s * 0.208, -0.013, 1.004), 0.084, 0.084, "yz_red", verts=12), fo)
        reg(add_cyl("Bracer" + side, (s * 0.209, -0.014, 1.012), (s * 0.211, -0.022, 0.885), 0.062, 0.050, "yz_leather", verts=12), fo)
        reg(add_cyl("BracerBand" + side, (s * 0.2095, -0.016, 0.990), (s * 0.2095, -0.017, 0.968), 0.066, 0.066, "yz_gold", verts=12), fo)
        reg(add_cyl("BracerCord" + side, (s * 0.211, -0.021, 0.915), (s * 0.211, -0.0215, 0.900), 0.058, 0.058, "yz_red", verts=12), fo)
        reg(add_sphere("Hand" + side, (s * 0.211, -0.03, 0.845), (0.036, 0.036, 0.052), "yz_skin"), ha)
        reg(add_sphere("Thumb" + side, (s * 0.183, -0.042, 0.860), (0.016, 0.020, 0.028), "yz_skin"), ha)

    # ---------------- legs: 墨裤 + 黑靴红绳 ----------------
    for side, s in (("L", 1.0), ("R", -1.0)):
        th = "thigh_" + side
        sh = "shin_" + side
        ft = "foot_" + side
        reg(add_cyl("Thigh" + side, (s * 0.095, 0, 0.94), (s * 0.10, 0, 0.50), 0.070, 0.058, "yz_black_l", verts=10), th)
        reg(add_sphere("Knee" + side, (s * 0.10, -0.006, 0.50), (0.060, 0.062, 0.062), "yz_black_l"), sh)
        reg(add_cyl("Shin" + side, (s * 0.10, 0, 0.50), (s * 0.095, 0.008, 0.09), 0.057, 0.048, "yz_black_l", verts=10), sh)
        reg(add_cyl("BootShaft" + side, (s * 0.095, 0.006, 0.10), (s * 0.095, -0.002, 0.40), 0.058, 0.068, "yz_black", verts=10), sh)
        reg(add_cyl("BootCuff" + side, (s * 0.095, -0.002, 0.395), (s * 0.095, -0.004, 0.422), 0.072, 0.073, "yz_red_d", verts=10), sh)
        reg(add_cyl("BootStrap" + side, (s * 0.095, 0.0, 0.20), (s * 0.095, 0.0, 0.226), 0.067, 0.067, "yz_red", verts=10), sh)
        reg(add_box("Sole" + side, (s * 0.095, -0.05, 0.016), (0.105, 0.27, 0.032), "yz_char", bevel=0.010), ft)
        reg(add_sphere("Foot" + side, (s * 0.095, -0.045, 0.060), (0.058, 0.122, 0.048), "yz_black"), ft)
        reg(add_sphere("ToeCap" + side, (s * 0.095, -0.146, 0.062), (0.050, 0.050, 0.042), "yz_leather"), ft)

    # ---------------- head + 乌纱高冠（金焰纹 + 簪） ----------------
    reg(add_cyl("Neck", (0, -0.004, 1.44), (0, -0.006, 1.56), 0.040, 0.042, "yz_skin", verts=10), "neck")
    reg(add_sphere("Head", (0, -0.006, 1.655), (0.090, 0.098, 0.114), "yz_skin"), "head")
    reg(add_sphere("Jaw", (0, -0.030, 1.600), (0.068, 0.072, 0.060), "yz_skin"), "head")
    reg(add_sphere("Nose", (0, -0.102, 1.646), (0.014, 0.022, 0.026), "yz_skin_d"), "head")
    for s in (1.0, -1.0):
        reg(add_sphere("Ear", (s * 0.089, -0.002, 1.650), (0.015, 0.024, 0.032), "yz_skin_d"), "head")
        reg(add_sphere("Eye", (s * 0.036, -0.094, 1.656), (0.012, 0.008, 0.011), "ink"), "head")
        reg(add_box("Brow", (s * 0.040, -0.099, 1.684), (0.044, 0.008, 0.008), "yz_hair", rot=(0, -s * 12, 0)), "head")
        reg(add_sphere("SideLock", (s * 0.086, -0.040, 1.632), (0.020, 0.032, 0.090), "yz_hair"), "head")
    reg(add_sphere("HairCap", (0, 0.018, 1.684), (0.099, 0.102, 0.103), "yz_hair"), "head")
    reg(add_sphere("FringeL", (0.042, -0.082, 1.716), (0.040, 0.026, 0.030), "yz_hair", rot=(0, 0, -22)), "head")
    reg(add_sphere("FringeR", (-0.044, -0.080, 1.718), (0.038, 0.026, 0.028), "yz_hair", rot=(0, 0, 20)), "head")
    reg(add_sphere("FringeMid", (0.0, -0.094, 1.706), (0.014, 0.014, 0.038), "yz_hair"), "head")
    reg(add_box("Mouth", (0, -0.098, 1.596), (0.024, 0.008, 0.006), "yz_skin_d"), "head")
    # 乌纱高冠
    reg(add_cyl("HatBand", (0, 0.014, 1.742), (0, 0.014, 1.792), 0.100, 0.096, "yz_black", verts=16), "head")
    reg(add_cyl("HatGoldBand", (0, 0.014, 1.792), (0, 0.014, 1.806), 0.092, 0.090, "yz_gold", verts=16), "head")
    reg(add_cyl("HatCrown", (0, 0.014, 1.806), (0, 0.018, 2.010), 0.084, 0.094, "yz_black_l", verts=14), "head")
    reg(add_sphere("HatTop", (0, 0.018, 2.016), (0.097, 0.095, 0.040), "yz_black"), "head")
    reg(add_sphere("HatEmblem", (0, -0.094, 1.905), (0.034, 0.015, 0.056), "yz_gold"), "head")
    reg(add_sphere("HatEmblemGem", (0, -0.108, 1.876), (0.014, 0.010, 0.016), "yz_teal"), "head")
    reg(add_cyl("HatPin", (-0.112, 0.016, 1.850), (0.112, 0.016, 1.850), 0.007, 0.007, "yz_gold", verts=6), "head")
    for s in (1.0, -1.0):
        reg(add_sphere("HatPinCap", (s * 0.116, 0.016, 1.850), (0.014, 0.014, 0.014), "yz_red_l"), "head")

    # ---------------- drawn jian in right hand (separate skinned mesh "HeroSword", bound hand_R) ----------------
    sword_parts = []

    def sreg(ob):
        sword_parts.append((ob, "hand_R"))

    hx, hy = -0.211, -0.030
    sreg(add_sphere("SwordPommel", (hx, hy, 0.912), (0.026, 0.026, 0.026), "yz_gold"))
    sreg(add_cyl("SwordGrip", (hx, hy, 0.905), (hx, hy, 0.800), 0.019, 0.018, "yz_leather", verts=10))
    sreg(add_cyl("SwordGripWrap", (hx, hy, 0.878), (hx, hy, 0.836), 0.021, 0.021, "yz_red"), verts=10) if False else sreg(add_cyl("SwordGripWrap", (hx, hy, 0.878), (hx, hy, 0.836), 0.021, 0.021, "yz_red", verts=10))
    sreg(add_box("SwordGuard", (hx, hy, 0.792), (0.130, 0.040, 0.030), "yz_gold", bevel=0.008))
    sreg(add_box("SwordBlade", (hx, hy, 0.430), (0.042, 0.014, 0.700), "steel_d", bevel=0.006))
    sreg(add_box("SwordFuller", (hx, hy, 0.430), (0.012, 0.017, 0.640), "steel"))
    sreg(add_box("SwordEdgeGlow", (hx + 0.024, hy, 0.430), (0.006, 0.019, 0.640), "yz_teal"))
    sreg(add_cone("SwordTip", (hx, hy, 0.080), (hx, hy, -0.010), 0.030, "steel_d", verts=8))
    sreg(add_strip("SwordTassel", (hx - 0.010, hy + 0.018, 0.900), (hx - 0.045, hy + 0.050, 0.740), 0.024, 0.012, "yz_red"))

    # ---------------- scabbard strapped on the back ("HeroSheath", bound chest) ----------------
    sheath_parts = []

    def hreg(ob):
        sheath_parts.append((ob, "chest"))

    sx0, sy0, sz0 = 0.172, 0.150, 1.500
    sx1, sy1, sz1 = -0.138, 0.168, 0.800
    hreg(add_strip("SheathBody", (sx0, sy0, sz0), (sx1, sy1, sz1), 0.080, 0.042, "yz_leather"))
    hreg(add_strip("SheathMouth", (sx0, sy0, sz0 - 0.004), (sx0 - 0.022, sy0 + 0.002, sz0 - 0.056), 0.092, 0.052, "yz_gold"))
    mid = (0.55 * sx0 + 0.45 * sx1, 0.55 * sy0 + 0.45 * sy1, 0.55 * sz0 + 0.45 * sz1)
    hreg(add_strip("SheathBand", (mid[0] + 0.012, mid[1], mid[2] + 0.026), (mid[0] - 0.012, mid[1] + 0.001, mid[2] - 0.026), 0.090, 0.050, "yz_gold_d"))
    hreg(add_strip("SheathChape", (sx1 + 0.024, sy1 - 0.001, sz1 + 0.052), (sx1, sy1, sz1), 0.090, 0.050, "yz_gold"))
    hreg(add_strip("SheathStrapA", (0.150, 0.132, 1.470), (-0.090, 0.140, 1.180), 0.040, 0.016, "yz_leather"))
    hreg(add_strip("SheathStrapB", (-0.108, 0.140, 1.470), (0.052, 0.136, 1.260), 0.040, 0.016, "yz_leather"))
    hx0, hy0, hz0 = sx0, sy0, sz0
    hx1, hy1, hz1 = 0.232, 0.128, 1.712
    hreg(add_cyl("SheathHilt", (hx0, hy0, hz0), (hx1, hy1, hz1), 0.020, 0.018, "yz_leather", verts=10))
    hreg(add_cyl("SheathHiltWrap", (hx0 + 0.016, hy0 - 0.004, hz0 + 0.052), (hx0 + 0.034, hy0 - 0.009, hz0 + 0.112), 0.022, 0.022, "yz_red", verts=10))
    hreg(add_sphere("SheathPommel", (hx1, hy1, hz1), (0.027, 0.027, 0.027), "yz_gold"))
    hreg(add_box("SheathGuard", (sx0 + 0.002, sy0 - 0.004, sz0 + 0.012), (0.130, 0.046, 0.032), "yz_gold", rot=(0, 26, 0), bevel=0.008))

    return parts, sword_parts, sheath_parts


# ============================================================================
# 3. BUILD (skin + armature + outline)
# ============================================================================
def _skin(ob, bind):
    if bind == "skirt":
        gh = ob.vertex_groups.new(name="hips")
        gl = ob.vertex_groups.new(name="thigh_L")
        gr = ob.vertex_groups.new(name="thigh_R")
        for v in ob.data.vertices:
            t = max(0.0, min(1.0, (1.04 - v.co.z) / 0.66))
            side_l = max(0.0, min(1.0, 0.5 + v.co.x / 0.18))
            wl = t * side_l * 0.85
            wr = t * (1.0 - side_l) * 0.85
            wh = 1.0 - wl - wr
            gh.add([v.index], wh, "REPLACE")
            if wl > 0.001:
                gl.add([v.index], wl, "REPLACE")
            if wr > 0.001:
                gr.add([v.index], wr, "REPLACE")
    else:
        vg = ob.vertex_groups.new(name=bind)
        vg.add(list(range(len(ob.data.vertices))), 1.0, "REPLACE")


def build_hero():
    L.reset()
    parts, sword_parts, sheath_parts = build_parts()
    for grp in (parts, sword_parts, sheath_parts):
        for ob, _ in grp:
            L.apply_transform(ob)
    for grp in (parts, sword_parts, sheath_parts):
        for ob, bind in grp:
            _skin(ob, bind)

    hero = L.join_objs([ob for ob, _ in parts], "Hero")
    L.apply_transform(hero)
    sword = L.join_objs([ob for ob, _ in sword_parts], "HeroSword")
    L.apply_transform(sword)
    sheath = L.join_objs([ob for ob, _ in sheath_parts], "HeroSheath")
    L.apply_transform(sheath)

    arm_data = bpy.data.armatures.new("HeroRig25D")
    arm = bpy.data.objects.new("HeroRig25D", arm_data)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for name, head, tail, parent in BONES:
        eb = arm_data.edit_bones.new(name)
        eb.head = Vector(head)
        eb.tail = Vector(tail)
        eb.roll = 0.0
        if parent:
            eb.parent = arm_data.edit_bones[parent]
            eb.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")

    L.add_ink_outline(hero, 0.007)
    L.add_ink_outline(sword, 0.004)
    L.add_ink_outline(sheath, 0.005)

    for ob in (hero, sword, sheath):
        ob.parent = arm
        mod = ob.modifiers.new("Armature", "ARMATURE")
        mod.object = arm
    arm.animation_data_create()
    return arm, hero, sword, sheath


# ============================================================================
# 4. POSES  (Euler in armature space: rx<0 swings a hanging limb forward,
#            rx>0 leans a torso forward; rz = yaw (+ = turn to character-left))
# ============================================================================
BASE = {
    "hips": (0.0, 0.0, 0.0),
    "spine": (0.0, 0.0, 0.0), "chest": (0.0, 0.0, 0.0), "neck": (0.0, 0.0, 0.0), "head": (0.0, 0.0, 0.0),
    "ponytail": (0.0, 0.0, 0.0), "cape": (0.0, 0.0, 0.0),
    "upper_arm_L": (0.0, -8.0, 0.0), "upper_arm_R": (0.0, 10.0, 0.0),
    "forearm_L": (-14.0, 0.0, 0.0), "forearm_R": (-24.0, 0.0, 0.0),
    "hand_L": (0.0, 0.0, 0.0), "hand_R": (-12.0, 0.0, 0.0),
    "thigh_L": (0.0, 0.0, 0.0), "thigh_R": (0.0, 0.0, 0.0),
    "shin_L": (3.0, 0.0, 0.0), "shin_R": (3.0, 0.0, 0.0),
    "foot_L": (0.0, 0.0, 0.0), "foot_R": (0.0, 0.0, 0.0),
    "_hips_off": (0.0, 0.0, 0.0),
}


def P(**kw):
    d = dict(BASE)
    for k, v in kw.items():
        d[k] = v
    return d


def smooth(u):
    u = max(0.0, min(1.0, u))
    return u * u * (3.0 - 2.0 * u)


def lerp_pose(a, b, u):
    out = {}
    for k in BASE:
        va = a.get(k, BASE[k])
        vb = b.get(k, BASE[k])
        out[k] = tuple(va[i] + (vb[i] - va[i]) * u for i in range(3))
    return out


def interp(keys, t):
    if t <= keys[0][0]:
        return keys[0][1]
    for i in range(len(keys) - 1):
        t0, p0 = keys[i]
        t1, p1 = keys[i + 1]
        if t <= t1:
            return lerp_pose(p0, p1, smooth((t - t0) / max(t1 - t0, 1e-6)))
    return keys[-1][1]


def keys_fn(keys):
    return lambda t: interp(keys, t)


# ---------------- loops ----------------
def anim_idle(t):
    s = math.sin(2 * math.pi * t)
    s2 = math.sin(4 * math.pi * t + 0.6)
    return P(
        spine=(0.8 + 1.2 * s, 0, 0.5 * s), chest=(0.6 * s, 0, -0.4 * s),
        neck=(-0.6 * s, 0, 0.4 * s2), head=(-1.0 * s, 0, 2.0 * math.sin(2 * math.pi * t + 0.9)),
        ponytail=(3.0 + 2.5 * math.sin(2 * math.pi * t - 0.7), 0, 3.5 * math.sin(2 * math.pi * t + 0.4)),
        cape=(3.0 + 1.8 * math.sin(2 * math.pi * t - 1.1), 0, 2.0 * math.sin(2 * math.pi * t + 0.2)),
        upper_arm_L=(1.5 * s, -8.0 - 1.0 * s, 0), forearm_L=(-14.0 - 2.0 * s, 0, 0),
        upper_arm_R=(1.5 * s, 11.0 + 1.0 * s, 0), forearm_R=(-26.0 - 2.5 * s, 0, 0), hand_R=(-14.0, 0, 0),
        thigh_L=(0.7 * s, 0, 0), thigh_R=(-0.7 * s, 0, 0), shin_L=(3.0, 0, 0), shin_R=(3.0, 0, 0),
        _hips_off=(0, 0, 0.006 * s + 0.003),
    )


def _loop3(table, p):
    """Sample a cyclic key table [(p, a, b, c), ...] (p in [0,1)) with cosine easing between keys."""
    p = p % 1.0
    n = len(table)
    for i in range(n):
        p0, a0, b0, c0 = table[i]
        p1, a1, b1, c1 = table[(i + 1) % n]
        span = (p1 - p0) % 1.0
        if span <= 1e-9:
            span = 1.0
        d = (p - p0) % 1.0
        if d <= span + 1e-9:
            u = smooth(d / span)
            return (a0 + (a1 - a0) * u, b0 + (b1 - b0) * u, c0 + (c1 - c0) * u)
    return (table[0][1], table[0][2], table[0][3])


# 步态相位表: (相位, 大腿 rx, 小腿 rx, 脚掌 rx)  —— 0.00 脚跟着地 → 0.62 蹬离 → 摆动期
WALK_LEG = [
    (0.00, -26.0, 6.0, -12.0),   # 脚跟着地，勾脚尖
    (0.10, -20.0, 17.0, 2.0),    # 承重，全脚掌贴地
    (0.30, 0.0, 5.0, 0.0),       # 支撑中期，腿直立
    (0.50, 16.0, 8.0, 6.0),      # 支撑末期，脚跟离地
    (0.62, 26.0, 22.0, 24.0),    # 脚趾蹬地离地
    (0.72, 12.0, 64.0, 12.0),    # 摆动初期，屈膝提脚
    (0.84, -14.0, 48.0, -6.0),   # 摆动中期，大腿前摆
    (0.94, -29.0, 18.0, -15.0),  # 摆动末期，伸膝准备落地
]

RUN_LEG = [
    (0.00, -36.0, 24.0, 4.0),    # 前脚掌着地
    (0.08, -22.0, 46.0, 8.0),    # 屈膝缓冲（重心最低）
    (0.22, 2.0, 24.0, 2.0),      # 支撑中期
    (0.36, 30.0, 16.0, 30.0),    # 后蹬发力，蹬伸离地
    (0.46, 28.0, 104.0, 14.0),   # 折叠小腿，脚踵向臀
    (0.60, -18.0, 96.0, 0.0),    # 提膝前摆
    (0.76, -48.0, 70.0, -6.0),   # 高抬膝
    (0.90, -50.0, 32.0, -8.0),   # 前伸探步
]


def anim_walk(t):
    """真实步态行走（24 帧 = 1.0 s 一个完整两步周期）：脚跟着地 → 承重 → 蹬离 → 屈膝摆动，
    骨盆左右转移 + 反向转体，摆臂与腿反相；着地脚由 apply_pose 的自动贴地求解器压实在 z=0。"""
    ph = 2 * math.pi * t
    lT, lS, lF = _loop3(WALK_LEG, t)
    rT, rS, rF = _loop3(WALK_LEG, t + 0.5)
    c1 = math.cos(ph)
    s1 = math.sin(ph)
    return P(
        hips=(-1.5, 1.2 * s1, -5.0 * c1),
        spine=(3.5 + 0.9 * math.sin(2 * ph + 0.3), 0, 2.5 * c1),
        chest=(1.5, 0, 5.5 * c1),
        neck=(-2.0, 0, -1.0 * c1), head=(-2.5 - 1.0 * math.sin(2 * ph + 0.5), 0, -2.0 * c1),
        ponytail=(8.0 + 4.0 * math.sin(2 * ph - 1.0), 0, 4.0 * math.sin(ph - 0.6)),
        cape=(9.0 + 3.5 * math.sin(2 * ph - 0.8), 0, 3.0 * math.sin(ph - 0.5)),
        upper_arm_L=(2.0 + 24.0 * c1, -7.0, 0),
        forearm_L=(-20.0 - 16.0 * (0.5 - 0.5 * c1), 0, 0), hand_L=(-8.0, 0, 0),
        upper_arm_R=(4.0 - 24.0 * c1, 9.0, 0),
        forearm_R=(-24.0 - 16.0 * (0.5 + 0.5 * c1), 0, 0), hand_R=(-14.0, 0, 0),
        thigh_L=(lT, -3.0, 0), shin_L=(lS, 0, 0), foot_L=(lF, 0, 0),
        thigh_R=(rT, 3.0, 0), shin_R=(rS, 0, 0), foot_R=(rF, 0, 0),
        _hips_off=(0.024 * s1, 0.0, 0.0),
    )


def anim_run(t):
    """真实奔跑步态（16 帧 ≈ 0.667 s 一个周期）：前脚掌着地 → 屈膝缓冲 → 后蹬 → 折腿提膝高抬，
    上体前倾、髋肩反向扭转、屈肘 90° 摆臂；支撑脚自动贴地。"""
    ph = 2 * math.pi * t
    lT, lS, lF = _loop3(RUN_LEG, t)
    rT, rS, rF = _loop3(RUN_LEG, t + 0.5)
    c1 = math.cos(ph)
    s1 = math.sin(ph)
    return P(
        hips=(3.0, 2.0 * s1, -9.0 * c1),
        spine=(11.0 + 1.6 * math.sin(2 * ph + 0.3), 0, 4.0 * c1),
        chest=(6.0, 0, 11.0 * c1),
        neck=(-7.0, 0, -2.0 * c1), head=(-9.0 - 1.2 * math.sin(2 * ph + 0.5), 0, -4.0 * c1),
        ponytail=(26.0 + 8.0 * math.sin(2 * ph + 0.5), 0, 6.0 * math.sin(ph + 0.3)),
        cape=(34.0 + 8.0 * math.sin(2 * ph + 0.4), 0, 5.0 * math.sin(ph + 0.2)),
        upper_arm_L=(8.0 + 52.0 * c1, -10.0, 0),
        forearm_L=(-80.0 + 18.0 * c1, 0, 0), hand_L=(-18.0, 0, 0),
        upper_arm_R=(8.0 - 52.0 * c1, 12.0, 0),
        forearm_R=(-80.0 - 18.0 * c1, 0, 0), hand_R=(-20.0, 0, 0),
        thigh_L=(lT, -3.0, 0), shin_L=(lS, 0, 0), foot_L=(lF, 0, 0),
        thigh_R=(rT, 3.0, 0), shin_R=(rS, 0, 0), foot_R=(rF, 0, 0),
        _hips_off=(0.014 * s1, 0.0, 0.0),
    )


def anim_meditate(t):
    s = math.sin(2 * math.pi * t)
    s2 = math.sin(4 * math.pi * t + 0.4)
    return P(
        spine=(9.0 + 1.0 * s, 0, 0), chest=(6.0 + 0.8 * s, 0, 0), neck=(5.0, 0, 0), head=(9.0 - 0.8 * s, 0, 0),
        ponytail=(4.0 + 2.0 * s, 0, 2.0 * s2), cape=(7.0 + 1.5 * s, 0, 0),
        upper_arm_L=(-30.0, -14.0, 0), forearm_L=(-68.0, 0, 0), hand_L=(0, 0, 0),
        upper_arm_R=(-36.0 + 0.6 * s, 8.0, 0), forearm_R=(-100.0, 0, 0), hand_R=(0, 0, 0),
        thigh_L=(-6.0, -4.0, 0), thigh_R=(-6.0, 4.0, 0), shin_L=(126.0, 0, 0), shin_R=(126.0, 0, 0),
        foot_L=(30.0, 0, 0), foot_R=(30.0, 0, 0),
        _hips_off=(0, 0.0, -0.42 + 0.004 * s),
    )


# ---------------- Attack1 · 斜劈（右上一刀斩落左下） ----------------
KEYS_A1 = [
    (0.00, P()),
    (0.26, P(spine=(-5, 0, -10), chest=(-4, 0, -34), neck=(0, 0, 12), head=(-2, 0, 24),
             ponytail=(-8, 0, -10), cape=(-6, 0, -8),
             upper_arm_R=(30, 42, 0), forearm_R=(-104, 0, 0), hand_R=(-20, 0, 0),
             upper_arm_L=(-40, -18, 0), forearm_L=(-78, 0, 0),
             thigh_L=(-16, 0, 0), shin_L=(14, 0, 0), thigh_R=(12, 0, 0), shin_R=(20, 0, 0), foot_R=(6, 0, 0),
             _hips_off=(0, 0.05, -0.04))),
    (0.44, P(spine=(14, 0, 10), chest=(8, 0, 34), neck=(0, 0, -8), head=(-4, 0, -18),
             ponytail=(18, 0, 10), cape=(20, 0, 10),
             upper_arm_R=(-92, -22, 0), forearm_R=(-12, 0, 0), hand_R=(-8, 0, 0),
             upper_arm_L=(26, -30, 0), forearm_L=(-40, 0, 0),
             thigh_L=(-34, 0, 0), shin_L=(26, 0, 0), foot_L=(-6, 0, 0),
             thigh_R=(24, 0, 0), shin_R=(22, 0, 0), foot_R=(14, 0, 0),
             _hips_off=(0, -0.12, -0.09))),
    (0.62, P(spine=(12, 0, 12), chest=(7, 0, 42), neck=(0, 0, -10), head=(-4, 0, -22),
             ponytail=(10, 0, 6), cape=(12, 0, 8),
             upper_arm_R=(-66, -46, 0), forearm_R=(-26, 0, 0), hand_R=(-6, 0, 0),
             upper_arm_L=(20, -34, 0), forearm_L=(-50, 0, 0),
             thigh_L=(-30, 0, 0), shin_L=(22, 0, 0), thigh_R=(22, 0, 0), shin_R=(20, 0, 0),
             _hips_off=(0, -0.09, -0.075))),
    (1.00, P()),
]

# ---------------- Attack2 · 反撩（左下回挑右上） ----------------
KEYS_A2 = [
    (0.00, P()),
    (0.24, P(spine=(6, 0, 10), chest=(4, 0, 26), head=(-2, 0, -14), ponytail=(-6, 0, 8), cape=(-4, 0, 6),
             upper_arm_R=(-38, -44, 0), forearm_R=(-74, 0, 0), hand_R=(-16, 0, 0),
             upper_arm_L=(16, -24, 0), forearm_L=(-48, 0, 0),
             thigh_L=(-10, 0, 0), shin_L=(16, 0, 0), thigh_R=(10, 0, 0), shin_R=(22, 0, 0),
             _hips_off=(0, 0.03, -0.07))),
    (0.42, P(spine=(-8, 0, -14), chest=(-6, 0, -30), head=(4, 0, 14), ponytail=(-14, 0, -8), cape=(-10, 0, -6),
             upper_arm_R=(-132, 24, 0), forearm_R=(-14, 0, 0), hand_R=(0, 0, 0),
             upper_arm_L=(24, -24, 0), forearm_L=(-46, 0, 0),
             thigh_R=(-30, 0, 0), shin_R=(24, 0, 0), foot_R=(-6, 0, 0),
             thigh_L=(22, 0, 0), shin_L=(20, 0, 0), foot_L=(12, 0, 0),
             _hips_off=(0, -0.08, 0.01))),
    (0.60, P(spine=(-6, 0, -12), chest=(-4, 0, -26), head=(2, 0, 12), ponytail=(-8, 0, -5), cape=(-6, 0, -4),
             upper_arm_R=(-146, 34, 0), forearm_R=(-22, 0, 0),
             upper_arm_L=(20, -28, 0), forearm_L=(-50, 0, 0),
             thigh_R=(-24, 0, 0), shin_R=(20, 0, 0), thigh_L=(18, 0, 0), shin_L=(18, 0, 0),
             _hips_off=(0, -0.05, -0.02))),
    (1.00, P()),
]

# ---------------- Attack3 · 突刺（弓步长刺） ----------------
KEYS_A3 = [
    (0.00, P()),
    (0.34, P(spine=(4, 0, -14), chest=(2, 0, -30), head=(-2, 0, 26), ponytail=(-8, 0, -8), cape=(-8, 0, -6),
             upper_arm_R=(30, 16, 0), forearm_R=(-112, 0, 0), hand_R=(-10, 0, 0),
             upper_arm_L=(-64, -12, 0), forearm_L=(-16, 0, 0),
             thigh_L=(-20, 0, 0), shin_L=(30, 0, 0), thigh_R=(26, 0, 0), shin_R=(36, 0, 0), foot_R=(18, 0, 0),
             _hips_off=(0, 0.10, -0.14))),
    (0.48, P(spine=(18, 0, 14), chest=(10, 0, 30), neck=(-6, 0, -8), head=(-8, 0, -14),
             ponytail=(22, 0, 12), cape=(26, 0, 10),
             upper_arm_R=(-96, 2, 0), forearm_R=(-2, 0, 0), hand_R=(-2, 0, 0),
             upper_arm_L=(44, -26, 0), forearm_L=(-28, 0, 0),
             thigh_L=(-56, 0, 0), shin_L=(56, 0, 0), foot_L=(-10, 0, 0),
             thigh_R=(36, 0, 0), shin_R=(4, 0, 0), foot_R=(34, 0, 0),
             _hips_off=(0, -0.30, -0.20))),
    (0.64, P(spine=(16, 0, 12), chest=(9, 0, 28), neck=(-5, 0, -6), head=(-6, 0, -12),
             ponytail=(16, 0, 8), cape=(18, 0, 8),
             upper_arm_R=(-92, 4, 0), forearm_R=(-6, 0, 0), hand_R=(-2, 0, 0),
             upper_arm_L=(40, -26, 0), forearm_L=(-30, 0, 0),
             thigh_L=(-52, 0, 0), shin_L=(54, 0, 0), foot_L=(-10, 0, 0),
             thigh_R=(34, 0, 0), shin_R=(6, 0, 0), foot_R=(32, 0, 0),
             _hips_off=(0, -0.26, -0.18))),
    (0.82, P(spine=(8, 0, 4), chest=(4, 0, 10), head=(-2, 0, -4), ponytail=(6, 0, 2), cape=(8, 0, 2),
             upper_arm_R=(-40, 12, 0), forearm_R=(-50, 0, 0), hand_R=(-12, 0, 0),
             upper_arm_L=(10, -12, 0), forearm_L=(-30, 0, 0),
             thigh_L=(-30, 0, 0), shin_L=(30, 0, 0), thigh_R=(18, 0, 0), shin_R=(14, 0, 0),
             _hips_off=(0, -0.08, -0.08))),
    (1.00, P()),
]

# ---------------- Heavy · 旋风斩（360° 横扫） ----------------
KEYS_HEAVY = [
    (0.00, P()),
    (0.22, P(hips=(0, 0, -46), spine=(10, 0, -14), chest=(6, 0, -18), head=(-2, 0, 44),
             ponytail=(-8, 0, 20), cape=(0, 0, 18),
             upper_arm_R=(20, 50, 0), forearm_R=(-70, 0, 0), hand_R=(-14, 0, 0),
             upper_arm_L=(-30, -26, 0), forearm_L=(-70, 0, 0),
             thigh_L=(-18, 0, 0), shin_L=(34, 0, 0), thigh_R=(14, 0, 0), shin_R=(30, 0, 0),
             _hips_off=(0, 0.04, -0.16))),
    (0.42, P(hips=(0, 0, 150), spine=(8, 0, 8), chest=(4, 0, 14), head=(0, 0, -10),
             ponytail=(4, 0, -24), cape=(10, 0, -26),
             upper_arm_R=(-86, 62, 0), forearm_R=(-10, 0, 0), hand_R=(-4, 0, 0),
             upper_arm_L=(-86, -62, 0), forearm_L=(-10, 0, 0),
             thigh_L=(-22, 0, 0), shin_L=(30, 0, 0), thigh_R=(20, 0, 0), shin_R=(28, 0, 0),
             _hips_off=(0, -0.02, -0.14))),
    (0.60, P(hips=(0, 0, 318), spine=(8, 0, 8), chest=(4, 0, 14), head=(0, 0, -10),
             ponytail=(6, 0, 22), cape=(12, 0, 24),
             upper_arm_R=(-86, 62, 0), forearm_R=(-10, 0, 0), hand_R=(-4, 0, 0),
             upper_arm_L=(-86, -62, 0), forearm_L=(-10, 0, 0),
             thigh_L=(-22, 0, 0), shin_L=(30, 0, 0), thigh_R=(20, 0, 0), shin_R=(28, 0, 0),
             _hips_off=(0, -0.02, -0.14))),
    (0.78, P(hips=(0, 0, 360), spine=(12, 0, 6), chest=(6, 0, 8), head=(-4, 0, -6),
             ponytail=(14, 0, -10), cape=(16, 0, -8),
             upper_arm_R=(-34, 22, 0), forearm_R=(-34, 0, 0), hand_R=(-10, 0, 0),
             upper_arm_L=(-30, -22, 0), forearm_L=(-36, 0, 0),
             thigh_L=(-22, 0, 0), shin_L=(30, 0, 0), thigh_R=(18, 0, 0), shin_R=(26, 0, 0),
             _hips_off=(0, -0.05, -0.12))),
    (1.00, P(hips=(0, 0, 360))),
]

# ---------------- Cast · 剑指引雷 ----------------
KEYS_CAST = [
    (0.00, P()),
    (0.36, P(spine=(-8, 0, 0), chest=(-6, 0, 0), head=(-12, 0, 0), ponytail=(-10, 0, 0), cape=(-8, 0, 0),
             upper_arm_R=(-150, 16, 0), forearm_R=(-26, 0, 0), hand_R=(10, 0, 0),
             upper_arm_L=(-46, -14, 0), forearm_L=(-96, 0, 0),
             thigh_L=(4, 0, 0), thigh_R=(-6, 0, 0), shin_L=(6, 0, 0), shin_R=(10, 0, 0),
             _hips_off=(0, 0.03, 0.01))),
    (0.56, P(spine=(-10, 0, 0), chest=(-8, 0, 0), head=(-16, 0, 0), ponytail=(-14, 0, 0), cape=(-12, 0, 0),
             upper_arm_R=(-162, 20, 0), forearm_R=(-18, 0, 0), hand_R=(14, 0, 0),
             upper_arm_L=(-46, -14, 0), forearm_L=(-96, 0, 0),
             thigh_L=(4, 0, 0), thigh_R=(-6, 0, 0), shin_L=(6, 0, 0), shin_R=(10, 0, 0),
             _hips_off=(0, 0.04, 0.025))),
    (0.76, P(spine=(20, 0, 0), chest=(10, 0, 0), head=(4, 0, 0), ponytail=(20, 0, 0), cape=(22, 0, 0),
             upper_arm_R=(-54, 6, 0), forearm_R=(-8, 0, 0), hand_R=(-6, 0, 0),
             upper_arm_L=(-58, -6, 0), forearm_L=(-10, 0, 0),
             thigh_L=(-30, 0, 0), thigh_R=(-16, 0, 0), shin_L=(46, 0, 0), shin_R=(36, 0, 0),
             foot_L=(-14, 0, 0), foot_R=(-10, 0, 0),
             _hips_off=(0, -0.05, -0.12))),
    (0.90, P(spine=(10, 0, 0), chest=(5, 0, 0), ponytail=(8, 0, 0), cape=(8, 0, 0),
             upper_arm_R=(-30, 10, 0), forearm_R=(-22, 0, 0),
             upper_arm_L=(-28, -10, 0), forearm_L=(-22, 0, 0),
             thigh_L=(-14, 0, 0), thigh_R=(-6, 0, 0), shin_L=(24, 0, 0), shin_R=(16, 0, 0),
             _hips_off=(0, -0.02, -0.05))),
    (1.00, P()),
]

# ---------------- Dash · 瞬步 ----------------
KEYS_DASH = [
    (0.00, P()),
    (0.25, P(spine=(28, 0, 0), chest=(12, 0, 0), neck=(-10, 0, 0), head=(-22, 0, 0),
             ponytail=(34, 0, 0), cape=(38, 0, 0),
             upper_arm_L=(58, -30, 0), forearm_L=(-18, 0, 0),
             upper_arm_R=(52, 34, 0), forearm_R=(-18, 0, 0), hand_R=(-30, 0, 0),
             thigh_L=(-50, 0, 0), shin_L=(54, 0, 0), foot_L=(-10, 0, 0),
             thigh_R=(40, 0, 0), shin_R=(14, 0, 0), foot_R=(26, 0, 0),
             _hips_off=(0, -0.08, -0.16))),
    (0.70, P(spine=(25, 0, 0), chest=(11, 0, 0), neck=(-9, 0, 0), head=(-20, 0, 0),
             ponytail=(28, 0, 0), cape=(34, 0, 0),
             upper_arm_L=(54, -30, 0), forearm_L=(-16, 0, 0),
             upper_arm_R=(48, 34, 0), forearm_R=(-16, 0, 0), hand_R=(-26, 0, 0),
             thigh_L=(-40, 0, 0), shin_L=(48, 0, 0), foot_L=(-8, 0, 0),
             thigh_R=(34, 0, 0), shin_R=(18, 0, 0), foot_R=(20, 0, 0),
             _hips_off=(0, -0.06, -0.13))),
    (1.00, P()),
]

# ---------------- Hit · 受击硬直 ----------------
KEYS_HIT = [
    (0.00, P()),
    (0.28, P(spine=(-18, 0, 6), chest=(-12, 0, 6), neck=(8, 0, 0), head=(14, 0, -6),
             ponytail=(-18, 0, 6), cape=(-14, 0, 4),
             upper_arm_L=(-18, -34, 0), forearm_L=(-46, 0, 0),
             upper_arm_R=(-10, 30, 0), forearm_R=(-38, 0, 0), hand_R=(-20, 0, 0),
             thigh_L=(-12, 0, 0), thigh_R=(10, 0, 0), shin_L=(16, 0, 0), shin_R=(18, 0, 0),
             _hips_off=(0, 0.09, -0.03))),
    (1.00, P()),
]

# ---------------- Death · 力竭倒地 ----------------
KEYS_DEATH = [
    (0.00, P()),
    (0.20, P(spine=(-22, 0, 0), chest=(-10, 0, 0), head=(12, 0, 0), ponytail=(-14, 0, 0), cape=(-10, 0, 0),
             upper_arm_L=(-36, -44, 0), forearm_L=(-30, 0, 0), upper_arm_R=(-26, 44, 0), forearm_R=(-30, 0, 0),
             thigh_L=(-18, 0, 0), thigh_R=(10, 0, 0), shin_L=(22, 0, 0), shin_R=(14, 0, 0),
             _hips_off=(0, 0.10, 0.0))),
    (0.50, P(hips=(-30, 0, 0), spine=(16, 0, 0), chest=(10, 0, 0), head=(20, 0, 0), ponytail=(18, 0, 0), cape=(10, 0, 0),
             upper_arm_L=(-10, -56, 0), forearm_L=(-22, 0, 0), upper_arm_R=(-6, 50, 0), forearm_R=(-24, 0, 0),
             thigh_L=(-44, 0, 0), thigh_R=(-30, 0, 0), shin_L=(70, 0, 0), shin_R=(60, 0, 0),
             foot_L=(-20, 0, 0), foot_R=(-20, 0, 0), _hips_off=(0, 0.22, -0.62))),
    (0.78, P(hips=(-84, 0, 0), spine=(8, 0, 0), chest=(4, 0, 0), head=(16, 0, 10), ponytail=(-8, 0, 0), cape=(-20, 0, 0),
             upper_arm_L=(6, -66, 0), forearm_L=(-14, 0, 0), upper_arm_R=(10, 60, 0), forearm_R=(-22, 0, 0),
             thigh_L=(-14, 0, 0), thigh_R=(-8, 0, 0), shin_L=(22, 0, 0), shin_R=(12, 0, 0),
             _hips_off=(0, 0.44, -0.80))),
    (1.00, P(hips=(-86, 0, 0), spine=(7, 0, 0), chest=(3, 0, 0), head=(14, 0, 12), ponytail=(-10, 0, 0), cape=(-22, 0, 0),
             upper_arm_L=(8, -66, 0), forearm_L=(-14, 0, 0), upper_arm_R=(12, 60, 0), forearm_R=(-22, 0, 0),
             thigh_L=(-12, 0, 0), thigh_R=(-6, 0, 0), shin_L=(18, 0, 0), shin_R=(10, 0, 0),
             _hips_off=(0, 0.46, -0.82))),
]

# ---------------- Victory · 收剑傲立 ----------------
KEYS_VICTORY = [
    (0.00, P()),
    (0.25, P(spine=(-6, 0, -6), chest=(-4, 0, -10), head=(-10, 0, 6), ponytail=(-6, 0, -4), cape=(-4, 0, -4),
             upper_arm_R=(-150, 22, 0), forearm_R=(-20, 0, 0), hand_R=(4, 0, 0),
             upper_arm_L=(14, -10, 0), forearm_L=(-70, 0, 0),
             _hips_off=(0, 0, 0.01))),
    (0.55, P(spine=(2, 0, 4), chest=(1, 0, 6), head=(-4, 0, -2), ponytail=(6, 0, 4), cape=(8, 0, 4),
             upper_arm_R=(-20, 30, 0), forearm_R=(-18, 0, 0), hand_R=(-20, 0, 0),
             upper_arm_L=(14, -10, 0), forearm_L=(-70, 0, 0),
             _hips_off=(0, 0, -0.01))),
    (0.80, P(spine=(-2, 0, 0), chest=(-2, 0, 0), head=(0, 0, 0),
             upper_arm_R=(2, 16, 0), forearm_R=(-26, 0, 0), hand_R=(-16, 0, 0),
             upper_arm_L=(14, -10, 0), forearm_L=(-70, 0, 0))),
    (1.00, P()),
]

# ============================================================================
# 拳脚武打（平时只用拳脚）＋ 拔剑 / 收剑
# 站架：左脚在前、右脚在后、侧身约 30°、双拳护于下颌，膝微屈重心下沉
# ============================================================================
GUARD = P(
    hips=(2, 0, -10), spine=(6, 0, -8), chest=(4, 0, -6), neck=(0, 0, 6), head=(-4, 0, 12),
    ponytail=(-4, 0, -4), cape=(5, 0, -4),
    upper_arm_L=(-52, -22, 0), forearm_L=(-104, 0, 0), hand_L=(-10, 0, 0),
    upper_arm_R=(-38, 26, 0), forearm_R=(-112, 0, 0), hand_R=(-14, 0, 0),
    thigh_L=(-18, -8, 0), shin_L=(30, 0, 0), foot_L=(-6, 0, 0),
    thigh_R=(14, 8, 0), shin_R=(34, 0, 0), foot_R=(12, 0, 0),
    _hips_off=(0.0, 0.02, -0.05),
)

# ---------------- Punch1 · 左刺拳（12 帧）：蓄势拧腰 → 左拳直出 → 迅速回架 ----------------
KEYS_P1 = [
    (0.00, GUARD),
    (0.24, P(hips=(2, 0, 8), spine=(6, 0, 10), chest=(5, 0, 14), neck=(0, 0, -6), head=(-4, 0, -10),
             ponytail=(-6, 0, 6), cape=(4, 0, 4),
             upper_arm_L=(-38, -24, 0), forearm_L=(-120, 0, 0), hand_L=(-10, 0, 0),
             upper_arm_R=(-42, 24, 0), forearm_R=(-118, 0, 0), hand_R=(-14, 0, 0),
             thigh_L=(-20, -8, 0), shin_L=(36, 0, 0), foot_L=(-8, 0, 0),
             thigh_R=(16, 8, 0), shin_R=(40, 0, 0), foot_R=(14, 0, 0),
             _hips_off=(0.0, 0.05, -0.075))),
    (0.42, P(hips=(4, 0, -14), spine=(8, 0, -14), chest=(6, 0, -26), neck=(0, 0, 10), head=(-4, 0, 22),
             ponytail=(12, 0, -12), cape=(12, 0, -10),
             upper_arm_L=(-90, -4, 0), forearm_L=(-4, 0, 0), hand_L=(-2, 0, 0),
             upper_arm_R=(-30, 30, 0), forearm_R=(-126, 0, 0), hand_R=(-14, 0, 0),
             thigh_L=(-32, -8, 0), shin_L=(30, 0, 0), foot_L=(-2, 0, 0),
             thigh_R=(26, 8, 0), shin_R=(10, 0, 0), foot_R=(28, 0, 0),
             _hips_off=(0.02, -0.10, -0.09))),
    (0.60, P(hips=(4, 0, -13), spine=(8, 0, -13), chest=(6, 0, -23), neck=(0, 0, 9), head=(-4, 0, 20),
             ponytail=(8, 0, -8), cape=(9, 0, -7),
             upper_arm_L=(-86, -4, 0), forearm_L=(-10, 0, 0), hand_L=(-2, 0, 0),
             upper_arm_R=(-30, 30, 0), forearm_R=(-124, 0, 0), hand_R=(-14, 0, 0),
             thigh_L=(-30, -8, 0), shin_L=(30, 0, 0), foot_L=(-2, 0, 0),
             thigh_R=(24, 8, 0), shin_R=(12, 0, 0), foot_R=(24, 0, 0),
             _hips_off=(0.015, -0.085, -0.085))),
    (0.82, P(hips=(2, 0, -11), spine=(6, 0, -9), chest=(5, 0, -10), neck=(0, 0, 6), head=(-4, 0, 12),
             ponytail=(-2, 0, -4), cape=(6, 0, -4),
             upper_arm_L=(-62, -18, 0), forearm_L=(-84, 0, 0), hand_L=(-8, 0, 0),
             upper_arm_R=(-36, 27, 0), forearm_R=(-116, 0, 0), hand_R=(-14, 0, 0),
             thigh_L=(-22, -8, 0), shin_L=(32, 0, 0), foot_L=(-4, 0, 0),
             thigh_R=(18, 8, 0), shin_R=(28, 0, 0), foot_R=(16, 0, 0),
             _hips_off=(0.0, 0.0, -0.06))),
    (1.00, GUARD),
]

# ---------------- Punch2 · 右重拳（14 帧）：沉肩蓄力 → 蹬地转胯 → 右拳爆冲贯穿 ----------------
KEYS_P2 = [
    (0.00, GUARD),
    (0.26, P(hips=(2, 0, 12), spine=(5, 0, 12), chest=(4, 0, 20), neck=(0, 0, -8), head=(-4, 0, -14),
             ponytail=(-6, 0, 8), cape=(2, 0, 6),
             upper_arm_L=(-66, -14, 0), forearm_L=(-66, 0, 0), hand_L=(-6, 0, 0),
             upper_arm_R=(-8, 46, 0), forearm_R=(-114, 0, 0), hand_R=(-22, 0, 0),
             thigh_L=(-16, -8, 0), shin_L=(34, 0, 0), foot_L=(-8, 0, 0),
             thigh_R=(18, 8, 0), shin_R=(43, 0, 0), foot_R=(14, 0, 0),
             _hips_off=(0.02, 0.05, -0.10))),
    (0.44, P(hips=(5, 0, -16), spine=(9, 0, -14), chest=(7, 0, -30), neck=(0, 0, 11), head=(-5, 0, 23),
             ponytail=(18, 0, -16), cape=(16, 0, -12),
             upper_arm_L=(-26, -30, 0), forearm_L=(-126, 0, 0), hand_L=(-8, 0, 0),
             upper_arm_R=(-88, 4, 0), forearm_R=(-6, 0, 0), hand_R=(-2, 0, 0),
             thigh_L=(-36, -8, 0), shin_L=(24, 0, 0), foot_L=(-4, 0, 0),
             thigh_R=(26, 8, 0), shin_R=(8, 0, 0), foot_R=(32, 0, 0),
             _hips_off=(-0.03, -0.12, -0.11))),
    (0.62, P(hips=(5, 0, -16), spine=(9, 0, -13), chest=(7, 0, -26), neck=(0, 0, 10), head=(-5, 0, 20),
             ponytail=(12, 0, -10), cape=(12, 0, -8),
             upper_arm_L=(-26, -30, 0), forearm_L=(-124, 0, 0), hand_L=(-8, 0, 0),
             upper_arm_R=(-80, -6, 0), forearm_R=(-24, 0, 0), hand_R=(-6, 0, 0),
             thigh_L=(-34, -8, 0), shin_L=(26, 0, 0), foot_L=(-4, 0, 0),
             thigh_R=(24, 8, 0), shin_R=(10, 0, 0), foot_R=(28, 0, 0),
             _hips_off=(-0.025, -0.10, -0.105))),
    (0.84, P(hips=(3, 0, -12), spine=(7, 0, -10), chest=(5, 0, -12), neck=(0, 0, 7), head=(-4, 0, 13),
             ponytail=(0, 0, -4), cape=(8, 0, -4),
             upper_arm_L=(-40, -26, 0), forearm_L=(-112, 0, 0), hand_L=(-10, 0, 0),
             upper_arm_R=(-52, 18, 0), forearm_R=(-76, 0, 0), hand_R=(-12, 0, 0),
             thigh_L=(-24, -8, 0), shin_L=(30, 0, 0), foot_L=(-5, 0, 0),
             thigh_R=(20, 8, 0), shin_R=(24, 0, 0), foot_R=(18, 0, 0),
             _hips_off=(-0.005, -0.02, -0.07))),
    (1.00, GUARD),
]

# ---------------- Kick3 · 右鞭腿侧踹（20 帧）：提膝收紧 → 拧胯弹出鞭腿 → 爆发踹出 → 收腿回架 ----------------
KEYS_K3 = [
    (0.00, GUARD),
    (0.20, P(hips=(-6, 0, -24), spine=(-5, 0, 18), chest=(-4, 0, 14), neck=(0, 0, -6), head=(-2, 0, -12),
             ponytail=(-8, 0, 8), cape=(10, 0, 10),
             upper_arm_L=(-58, -20, 0), forearm_L=(-96, 0, 0), hand_L=(-10, 0, 0),
             upper_arm_R=(18, 44, 0), forearm_R=(-96, 0, 0), hand_R=(-18, 0, 0),
             thigh_L=(-14, -6, 0), shin_L=(26, 0, 0), foot_L=(-2, 0, 0),
             thigh_R=(-72, 16, 0), shin_R=(116, 0, 0), foot_R=(18, 0, 0),
             _hips_off=(0.04, 0.06, -0.07))),
    (0.40, P(hips=(-14, 0, -34), spine=(-18, 0, 24), chest=(-8, 0, 18), neck=(4, 0, -6), head=(6, 0, -14),
             ponytail=(-14, 0, 16), cape=(18, 0, 18),
             upper_arm_L=(22, -44, 0), forearm_L=(-34, 0, 0), hand_L=(-10, 0, 0),
             upper_arm_R=(30, 52, 0), forearm_R=(-52, 0, 0), hand_R=(-16, 0, 0),
             thigh_L=(-4, -10, 0), shin_L=(18, 0, 0), foot_L=(6, 0, 0),
             thigh_R=(-80, 22, 0), shin_R=(6, 0, 0), foot_R=(-16, 0, 0),
             _hips_off=(0.06, 0.10, -0.03))),
    (0.58, P(hips=(-12, 0, -31), spine=(-15, 0, 21), chest=(-7, 0, 16), neck=(4, 0, -5), head=(5, 0, -12),
             ponytail=(-10, 0, 12), cape=(15, 0, 15),
             upper_arm_L=(18, -42, 0), forearm_L=(-38, 0, 0), hand_L=(-10, 0, 0),
             upper_arm_R=(26, 50, 0), forearm_R=(-56, 0, 0), hand_R=(-16, 0, 0),
             thigh_L=(-4, -10, 0), shin_L=(20, 0, 0), foot_L=(4, 0, 0),
             thigh_R=(-74, 21, 0), shin_R=(12, 0, 0), foot_R=(-12, 0, 0),
             _hips_off=(0.055, 0.085, -0.04))),
    (0.78, P(hips=(-4, 0, -18), spine=(-4, 0, 10), chest=(-2, 0, 8), neck=(0, 0, 0), head=(0, 0, -2),
             ponytail=(-2, 0, 4), cape=(8, 0, 6),
             upper_arm_L=(-40, -24, 0), forearm_L=(-84, 0, 0), hand_L=(-10, 0, 0),
             upper_arm_R=(-22, 32, 0), forearm_R=(-98, 0, 0), hand_R=(-16, 0, 0),
             thigh_L=(-14, -8, 0), shin_L=(28, 0, 0), foot_L=(-2, 0, 0),
             thigh_R=(-44, 10, 0), shin_R=(72, 0, 0), foot_R=(10, 0, 0),
             _hips_off=(0.03, 0.04, -0.06))),
    (1.00, GUARD),
]

# 剑出鞘后的持剑架势
SWORD_GUARD = P(
    hips=(2, 0, -12), spine=(6, 0, -8), chest=(4, 0, -16), neck=(0, 0, 6), head=(-2, 0, 14),
    ponytail=(4, 0, -4), cape=(8, 0, -4),
    upper_arm_R=(-34, 30, 0), forearm_R=(-64, 0, 0), hand_R=(-12, 0, 0),
    upper_arm_L=(-30, -22, 0), forearm_L=(-70, 0, 0), hand_L=(-6, 0, 0),
    thigh_L=(-22, -10, 0), shin_L=(32, 0, 0), foot_L=(-4, 0, 0),
    thigh_R=(16, 10, 0), shin_R=(28, 0, 0), foot_R=(8, 0, 0),
    _hips_off=(0.0, 0.0, -0.09),
)

# ---------------- DrawSword · 拔剑出鞘（16 帧）：右手横过胸前探向左肩剑柄 → 抽出 → 向右下挥洒成势 ----------------
KEYS_DRAW = [
    (0.00, P()),
    (0.22, P(hips=(1, 0, 6), spine=(3, 0, 5), chest=(3, 0, 10), neck=(0, 0, -4), head=(-4, 0, -8),
             ponytail=(-4, 0, 4), cape=(4, 0, 4),
             upper_arm_L=(6, -14, 0), forearm_L=(-20, 0, 0), hand_L=(-6, 0, 0),
             upper_arm_R=(-98, -40, 0), forearm_R=(-118, 0, 0), hand_R=(-10, 0, 0),
             thigh_L=(-12, -6, 0), shin_L=(20, 0, 0), foot_L=(-2, 0, 0),
             thigh_R=(10, 8, 0), shin_R=(18, 0, 0), foot_R=(4, 0, 0),
             _hips_off=(0.0, 0.02, -0.05))),
    (0.42, P(hips=(2, 0, 0), spine=(4, 0, -2), chest=(4, 0, -4), neck=(0, 0, 0), head=(-4, 0, 0),
             ponytail=(-2, 0, 0), cape=(6, 0, 0),
             upper_arm_L=(-4, -20, 0), forearm_L=(-40, 0, 0), hand_L=(-6, 0, 0),
             upper_arm_R=(-104, -6, 0), forearm_R=(-52, 0, 0), hand_R=(-8, 0, 0),
             thigh_L=(-18, -10, 0), shin_L=(26, 0, 0), foot_L=(-4, 0, 0),
             thigh_R=(16, 10, 0), shin_R=(26, 0, 0), foot_R=(8, 0, 0),
             _hips_off=(0.0, 0.0, -0.07))),
    (0.62, P(hips=(4, 0, -14), spine=(8, 0, -12), chest=(6, 0, -26), neck=(0, 0, 8), head=(-4, 0, 18),
             ponytail=(12, 0, -14), cape=(14, 0, -12),
             upper_arm_L=(-36, -26, 0), forearm_L=(-66, 0, 0), hand_L=(-8, 0, 0),
             upper_arm_R=(-18, 62, 0), forearm_R=(-14, 0, 0), hand_R=(-8, 0, 0),
             thigh_L=(-26, -10, 0), shin_L=(40, 0, 0), foot_L=(-6, 0, 0),
             thigh_R=(20, 12, 0), shin_R=(36, 0, 0), foot_R=(10, 0, 0),
             _hips_off=(-0.02, -0.02, -0.13))),
    (0.82, SWORD_GUARD),
    (1.00, SWORD_GUARD),
]

# ---------------- Sheathe · 收剑入鞘（12 帧）：抬剑横过肩头 → 剑柄对鞘口 → 按入归鞘 → 松手 ----------------
KEYS_SHEATHE = [
    (0.00, SWORD_GUARD),
    (0.32, P(hips=(1, 0, -4), spine=(3, 0, 2), chest=(3, 0, 6), neck=(0, 0, -2), head=(-4, 0, -6),
             ponytail=(-2, 0, 2), cape=(5, 0, 2),
             upper_arm_L=(4, -14, 0), forearm_L=(-30, 0, 0), hand_L=(-6, 0, 0),
             upper_arm_R=(-96, -30, 0), forearm_R=(-112, 0, 0), hand_R=(-10, 0, 0),
             thigh_L=(-14, -8, 0), shin_L=(24, 0, 0), foot_L=(-4, 0, 0),
             thigh_R=(12, 8, 0), shin_R=(22, 0, 0), foot_R=(6, 0, 0),
             _hips_off=(0.0, 0.02, -0.07))),
    (0.62, P(hips=(1, 0, -5), spine=(3, 0, 3), chest=(3, 0, 8), neck=(0, 0, -3), head=(-4, 0, -8),
             ponytail=(-4, 0, 4), cape=(4, 0, 4),
             upper_arm_L=(6, -13, 0), forearm_L=(-24, 0, 0), hand_L=(-6, 0, 0),
             upper_arm_R=(-104, -44, 0), forearm_R=(-122, 0, 0), hand_R=(-12, 0, 0),
             thigh_L=(-12, -6, 0), shin_L=(20, 0, 0), foot_L=(-2, 0, 0),
             thigh_R=(10, 8, 0), shin_R=(18, 0, 0), foot_R=(4, 0, 0),
             _hips_off=(0.0, 0.02, -0.05))),
    (1.00, P()),
]

ACTIONS = [
    ("Idle", 48, True, anim_idle),
    ("Walk", 24, True, anim_walk),
    ("Run", 16, True, anim_run),
    ("Punch1", 12, False, keys_fn(KEYS_P1)),
    ("Punch2", 14, False, keys_fn(KEYS_P2)),
    ("Kick3", 20, False, keys_fn(KEYS_K3)),
    ("DrawSword", 16, False, keys_fn(KEYS_DRAW)),
    ("Sheathe", 12, False, keys_fn(KEYS_SHEATHE)),
    ("Attack1", 14, False, keys_fn(KEYS_A1)),
    ("Attack2", 14, False, keys_fn(KEYS_A2)),
    ("Attack3", 20, False, keys_fn(KEYS_A3)),
    ("Heavy", 26, False, keys_fn(KEYS_HEAVY)),
    ("Cast", 22, False, keys_fn(KEYS_CAST)),
    ("Dash", 10, False, keys_fn(KEYS_DASH)),
    ("Hit", 10, False, keys_fn(KEYS_HIT)),
    ("Death", 28, False, keys_fn(KEYS_DEATH)),
    ("Meditate", 48, True, anim_meditate),
    ("Victory", 40, False, keys_fn(KEYS_VICTORY)),
]

# 需要自动贴地（求解髋高使最低脚底点落在 z=0）的动作；Death 躺倒除外（None = 不求解）
def ground_for(name):
    return None if name == "Death" else 0.0


SAMPLE_COUNTS = {"Idle": 4, "Walk": 8, "Run": 8, "Punch1": 6, "Punch2": 6, "Kick3": 7, "DrawSword": 6, "Sheathe": 5,
                 "Attack1": 6, "Attack2": 6, "Attack3": 6, "Heavy": 6,
                 "Cast": 6, "Dash": 5, "Hit": 4, "Death": 6, "Meditate": 4, "Victory": 5}


def _rest_quat(arm, bone):
    return arm.data.bones[bone].matrix_local.to_quaternion()


def _sole_min_z(arm):
    """Lowest sole sample point (armature space) of both boots for the current pose."""
    minz = 1e9
    for fs, sx in (("foot_L", 0.095), ("foot_R", -0.095)):
        pb = arm.pose.bones[fs]
        m = pb.matrix @ arm.data.bones[fs].matrix_local.inverted()
        for py in (0.085, -0.05, -0.185):
            p = m @ Vector((sx, py, 0.0))
            minz = min(minz, p.z)
    return minz


def apply_pose(arm, pose, ground=0.0):
    for pb in arm.pose.bones:
        ang = pose.get(pb.name, (0.0, 0.0, 0.0))
        qw = Euler((math.radians(ang[0]), math.radians(ang[1]), math.radians(ang[2])), "XYZ").to_quaternion()
        rq = _rest_quat(arm, pb.name)
        pb.rotation_quaternion = rq.inverted() @ qw @ rq
    hb = arm.pose.bones["hips"]
    off = Vector(pose.get("_hips_off", (0.0, 0.0, 0.0)))
    rq = _rest_quat(arm, "hips")
    hb.location = rq.inverted() @ off
    if ground is not None:
        # 自动贴地求解：把最低的脚底点压到地面 z = ground，杜绝悬空 / 入地
        bpy.context.view_layer.update()
        corr = ground - _sole_min_z(arm)
        hb.location = hb.location + rq.inverted() @ Vector((0.0, 0.0, corr))
    bpy.context.view_layer.update()


def measure_locomotion(arm):
    """量出 Walk / Run 一个周期的步幅，得到「脚不打滑」的自然地面速度 = 周期位移 / 周期时长。"""
    out = {}
    for an, frames, loop, fn in ACTIONS:
        if an not in ("Walk", "Run"):
            continue
        ys = []
        zs = []
        for f in range(1, frames + 1):
            t = (f - 1) / float(frames)
            apply_pose(arm, fn(t), 0.0)
            pb = arm.pose.bones["foot_L"]
            m = pb.matrix @ arm.data.bones["foot_L"].matrix_local.inverted()
            pts = [m @ Vector((0.095, py, 0.0)) for py in (0.085, -0.05, -0.185)]
            ys.append(pts[1].y)
            zs.append(min(p.z for p in pts))
        grounded = [y for y, z in zip(ys, zs) if z <= 0.012]
        step = (max(grounded) - min(grounded)) if len(grounded) >= 2 else 0.0
        cyc_t = frames / 24.0
        natural = 2.0 * step / cyc_t
        out[an] = (round(step, 3), round(cyc_t, 3), round(natural, 3))
        print("LOCOMOTION", an, "step_m %.3f" % step, "cycle_s %.3f" % cyc_t, "natural_mps %.3f" % natural,
              "grounded_frames", len(grounded), "/", frames, "foot_z_range %.3f..%.3f" % (min(zs), max(zs)),
              "foot_y_range %+.3f..%+.3f" % (min(ys), max(ys)), flush=True)
    return out


def bake_action(arm, name, fn, frames, loop):
    pose = {}
    for f in range(1, frames + 2 if loop else frames + 1):
        t = (f - 1) / float(frames)
        pose[f] = fn(min(1.0, t))
    return pose


# ============================================================================
# 5. GLB EXPORT (skinned + all actions)
# ============================================================================
def _new_action(arm, name):
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    ad = arm.animation_data
    ad.action = act
    if hasattr(act, "slots"):
        slot = act.slots[0] if len(act.slots) else act.slots.new(id_type="OBJECT", name=arm.name)
        try:
            ad.action_slot = slot
        except Exception as e:  # pragma: no cover
            print("SLOT_ASSIGN_FAIL", e)
    return act


def export_hero_glb():
    arm, hero, sword, sheath = build_hero()
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    sc = bpy.context.scene
    sc.render.fps = 24
    sc.frame_start = 1
    sc.frame_end = 60
    measure_locomotion(arm)
    for an, frames, loop, fn in ACTIONS:
        pose_map = bake_action(arm, an, fn, frames, loop)
        act = _new_action(arm, an)
        g = ground_for(an)
        for f in sorted(pose_map.keys()):
            apply_pose(arm, pose_map[f], g)
            for pb in arm.pose.bones:
                pb.keyframe_insert("rotation_quaternion", frame=f)
            arm.pose.bones["hips"].keyframe_insert("location", frame=f)
        print("ACTION", an, "range", act.frame_range[0], act.frame_range[1], "keys", len(pose_map), flush=True)
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.rotation_quaternion = Quaternion((1.0, 0.0, 0.0, 0.0))
        pb.location = Vector((0.0, 0.0, 0.0))
    bpy.context.view_layer.update()
    print("HERO25D_POLYGONS", len(hero.data.polygons), "VERTS", len(hero.data.vertices),
          "MATS", len(hero.data.materials), "BONES", len(arm.data.bones), flush=True)
    print("HERO25D_SWORD", len(sword.data.polygons), "SHEATH", len(sheath.data.polygons), flush=True)
    L.select_only(arm)
    hero.select_set(True)
    sword.select_set(True)
    sheath.select_set(True)
    L.export_glb("hero_yz.glb", animations=True)
    print("HERO25D_GLB_DONE", flush=True)


# ============================================================================
# 6. PREVIEW SHEETS (multi-angle action contact sheets)
# ============================================================================
def render_previews(arm, hero):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE_NEXT"
    cell = 200
    sc.render.resolution_x = cell
    sc.render.resolution_y = cell
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    sc.render.film_transparent = False
    sc.view_settings.view_transform = "Filmic"
    sc.view_settings.look = "None"
    world = bpy.data.worlds.new("PrevWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.16, 0.15, 0.20, 1.0)
    bg.inputs[1].default_value = 0.8
    sc.world = world

    ld = bpy.data.lights.new("PrevKey", "SUN")
    ld.energy = 4.0
    ld.color = (1.0, 0.93, 0.85)
    lo = bpy.data.objects.new("PrevKey", ld)
    sc.collection.objects.link(lo)
    lo.rotation_euler = Euler((math.radians(50), 0, math.radians(-35)), "XYZ")
    ld2 = bpy.data.lights.new("PrevRim", "SUN")
    ld2.energy = 2.0
    ld2.color = (0.55, 0.7, 1.0)
    lo2 = bpy.data.objects.new("PrevRim", ld2)
    sc.collection.objects.link(lo2)
    lo2.rotation_euler = Euler((math.radians(60), 0, math.radians(160)), "XYZ")

    cd = bpy.data.cameras.new("PrevCam")
    cd.type = "ORTHO"
    cam = bpy.data.objects.new("PrevCam", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam

    def place(az_deg, elev=22.0, ortho=2.75, target=(0.0, 0.0, 1.0), dist=8.0):
        a = math.radians(az_deg)
        th = math.radians(elev)
        cam.location = (target[0] + math.sin(a) * math.cos(th) * dist,
                        target[1] - math.cos(a) * math.cos(th) * dist,
                        target[2] + math.sin(th) * dist)
        d = Vector(target) - cam.location
        cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
        cam.data.ortho_scale = ortho

    only = os.environ.get("H25_ONLY", "")
    only_set = set([x.strip() for x in only.split(",") if x.strip()])
    pose_maps = {}
    for an, frames, loop, fn in ACTIONS:
        pose_maps[an] = bake_action(arm, an, fn, frames, loop)

    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"

    # 1) 8-direction turnaround of Idle
    for di in range(8):
        place(di * 45.0, elev=12.0, ortho=2.3, target=(0.0, 0.0, 0.98))
        apply_pose(arm, pose_maps["Idle"][1], 0.0)
        bpy.context.view_layer.update()
        sc.render.filepath = os.path.join(TMP_DIR, "turn_%d.png" % di).replace("\\", "/")
        bpy.ops.render.render(write_still=True)

    # 2) action sheets: ("front" 28°, "side" 96°) for all; ("q" = 游戏机位 45° 斜俯视 42°) for 新动作
    Q_ONLY = {"Walk", "Run", "Punch1", "Punch2", "Kick3", "DrawSword", "Sheathe"}
    sheets = [("front", 28.0, 20.0), ("side", 96.0, 14.0), ("q", 45.0, 42.0)]
    for sname, az, elev in sheets:
        for an, frames, loop, fn in ACTIONS:
            if only_set and an not in only_set:
                continue
            if sname == "q" and not only_set and an not in Q_ONLY:
                continue
            g = ground_for(an)
            n = SAMPLE_COUNTS.get(an, 5)
            for ci in range(n):
                fr = 1 + int(round((frames - 1) * float(ci) / float(max(1, n - 1))))
                if loop and ci == n - 1:
                    fr = frames
                fr = max(1, min(frames, fr))
                pm = pose_maps[an]
                near = min(pm.keys(), key=lambda k: abs(k - fr))
                apply_pose(arm, pm[near], g)
                place(az, elev=elev, ortho=2.7 if sname != "q" else 3.1, target=(0.0, 0.0, 0.95))
                bpy.context.view_layer.update()
                sc.render.filepath = os.path.join(TMP_DIR, "act_%s_%s_%d.png" % (an, sname, ci)).replace("\\", "/")
                bpy.ops.render.render(write_still=True)
            print("PREVIEW", an, sname, n, flush=True)


def main():
    preview = os.environ.get("H25_PREVIEW", "") == "1"
    if not preview:
        export_hero_glb()
        return
    arm, hero, sword, sheath = build_hero()
    sc = bpy.context.scene
    sc.frame_start = 1
    sc.frame_end = 60
    sc.render.fps = 24
    render_previews(arm, hero)
    print("H25_PREVIEW_DONE")


if __name__ == "__main__":
    main()