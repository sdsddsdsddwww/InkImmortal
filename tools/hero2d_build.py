"""InkImmortal 2D hero builder: 云逸 (normal-proportion sword cultivator, ~7.5 heads tall) ->
orthographic 2D sprite frames (8 directions x 7 actions, transparent RGBA).

Source concept: docs/design/concept/hero_turnaround_v2.png
- Height 1.80 m (plus topknot), head ~0.235 m => 7.6 heads, no straw hat, long high ponytail.
- Rigid-skinned single mesh + 20-bone armature (19 + ponytail).
- 7 actions: Idle(48f) Run(16f) Attack(12f) Cast(22f) Dash(10f) Hit(8f) Death(24f) @24fps
- Renders sampled frames for 8 camera azimuths (0..315 deg, 45 deg steps) at 52 deg elevation,
  256x256 RGBA into E:/GODOT/temp/frames2d/hero/<action>_<dir>_<idx>.png
Run:
  blender.exe --background --factory-startup --python E:/GODOT/InkImmortal/tools/hero2d_build.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy
from mathutils import Euler, Matrix, Vector

import ink_lib as L
from ink_lib import add_box, add_cone, add_cyl, add_sphere, add_strip, add_torus

FRAMES_DIR = "E:/GODOT/temp/frames2d/hero"
os.makedirs(FRAMES_DIR, exist_ok=True)
CELL = 256
ORTHO = 1.86
ELEV = 46.0
TARGET = (0.0, 0.0, 0.95)

BONES = [
    ("root", (0, 0, 0.0), (0, 0, 0.18), None),
    ("hips", (0, 0, 0.96), (0, 0, 1.08), "root"),
    ("spine", (0, 0, 1.08), (0, 0, 1.24), "hips"),
    ("chest", (0, 0, 1.24), (0, 0, 1.46), "spine"),
    ("neck", (0, 0, 1.46), (0, 0, 1.55), "chest"),
    ("head", (0, 0, 1.55), (0, 0, 1.82), "neck"),
    ("ponytail", (0, 0.05, 1.80), (0.02, 0.17, 1.36), "head"),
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


def _scaled(ob, s):
    ob.scale = s
    return ob


# ============================================================================
# 1. MESH PARTS (normal proportions: 1.80 m, 7.6 heads)
# ============================================================================
def build_parts():
    parts = []

    def reg(ob, bind):
        parts.append((ob, bind))

    # ---------------- robe torso ----------------
    torso = add_cyl("RobeTorso", (0, 0, 1.055), (0, 0, 1.435), 0.134, 0.166, "robe", verts=16)
    torso.scale = (1.0, 0.70, 1.0)
    reg(torso, "chest")
    reg(add_sphere("Yoke", (0, 0, 1.425), (0.186, 0.104, 0.066), "robe"), "chest")
    # waist sash under the jade belt
    ws = add_cyl("WaistWrap", (0, 0, 1.0), (0, 0, 1.05), 0.137, 0.140, "robe_shade", verts=16)
    ws.scale = (1.0, 0.72, 1.0)
    reg(ws, "hips")

    # ---------------- long robe skirt ----------------
    skirt = add_cyl("Skirt", (0, 0, 0.42), (0, 0, 1.06), 0.208, 0.138, "robe", verts=22)
    skirt.scale = (1.0, 0.80, 1.0)
    reg(skirt, "skirt")
    hem = _scaled(add_cyl("Hem", (0, 0, 0.405), (0, 0, 0.475), 0.213, 0.200, "ink_soft", verts=22), (1.0, 0.80, 1.0))
    reg(hem, "skirt")
    hg = _scaled(add_cyl("HemGold", (0, 0, 0.475), (0, 0, 0.492), 0.202, 0.198, "gold", verts=22), (1.0, 0.80, 1.0))
    reg(hg, "skirt")
    # front split (ink-edged opening showing dark trousers)
    reg(add_strip("SplitL", (0.030, -0.178, 0.42), (0.010, -0.116, 1.04), 0.024, 0.016, "ink_soft"), "skirt")
    reg(add_strip("SplitR", (-0.030, -0.178, 0.42), (-0.010, -0.116, 1.04), 0.024, 0.016, "ink_soft"), "skirt")
    # ink cloud embroidery on the skirt
    for sx in (1.0, -1.0):
        reg(add_strip("CloudA", (sx * 0.088, -0.150, 0.56), (sx * 0.132, -0.130, 0.68), 0.022, 0.016, "ink_soft"), "skirt")
        reg(add_strip("CloudB", (sx * 0.136, -0.128, 0.70), (sx * 0.098, -0.146, 0.60), 0.018, 0.016, "ink_soft"), "skirt")
        reg(add_strip("CloudC", (sx * 0.130, -0.118, 0.88), (sx * 0.104, -0.126, 0.78), 0.018, 0.014, "ink_soft"), "skirt")

    # ---------------- collar / belt ----------------
    reg(add_sphere("NeckOpening", (0, -0.074, 1.44), (0.044, 0.036, 0.056), "skin"), "chest")
    reg(add_strip("CollarL", (0.076, -0.104, 1.452), (-0.026, -0.117, 1.165), 0.040, 0.018, "ink"), "chest")
    reg(add_strip("CollarR", (-0.076, -0.104, 1.452), (0.004, -0.118, 1.24), 0.040, 0.018, "ink"), "chest")
    reg(add_strip("CollarTrim", (0.084, -0.106, 1.455), (0.018, -0.119, 1.31), 0.012, 0.014, "ink_soft"), "chest")

    belt = _scaled(add_cyl("Belt", (0, 0, 1.035), (0, 0, 1.115), 0.144, 0.144, "jade", verts=18), (1.0, 0.72, 1.0))
    reg(belt, "hips")
    for z0 in (1.035, 1.097):
        r = _scaled(add_cyl("BeltEdge", (0, 0, z0), (0, 0, z0 + 0.018), 0.147, 0.147, "jade_dark", verts=18), (1.0, 0.72, 1.0))
        reg(r, "hips")
    reg(add_box("Buckle", (0, -0.110, 1.075), (0.064, 0.026, 0.052), "gold", bevel=0.010), "hips")
    reg(add_sphere("BuckleGem", (0, -0.126, 1.075), (0.015, 0.012, 0.015), "jade_glow"), "hips")

    # red gourd on the right hip
    reg(add_sphere("GourdLow", (-0.158, -0.052, 0.915), (0.048, 0.048, 0.054), "red"), "hips")
    reg(add_sphere("GourdHigh", (-0.158, -0.052, 0.980), (0.033, 0.033, 0.037), "red"), "hips")
    reg(add_torus("GourdCord", (-0.158, -0.052, 0.952), 0.035, 0.010, "gold", maj_seg=16, min_seg=6), "hips")
    reg(add_strip("GourdString", (-0.140, -0.098, 1.045), (-0.158, -0.058, 0.992), 0.016, 0.012, "gold"), "hips")
    reg(add_cyl("GourdTassel", (-0.158, -0.052, 0.775), (-0.158, -0.052, 0.86), 0.005, 0.024, "red", verts=8), "hips")

    # ---------------- arms (fitted sleeves with flared cuffs) ----------------
    for side, s in (("L", 1.0), ("R", -1.0)):
        up = "upper_arm_" + side
        fo = "forearm_" + side
        ha = "hand_" + side
        reg(add_sphere("Shoulder" + side, (s * 0.170, 0, 1.425), (0.062, 0.060, 0.060), "robe"), up)
        reg(add_cyl("UpperSleeve" + side, (s * 0.172, 0, 1.44), (s * 0.203, 0, 1.17), 0.052, 0.060, "robe", verts=12), up)
        reg(add_sphere("Elbow" + side, (s * 0.203, 0, 1.17), (0.060, 0.058, 0.058), "robe"), fo)
        reg(add_cyl("SleeveFlare" + side, (s * 0.203, 0, 1.17), (s * 0.210, -0.02, 0.905), 0.060, 0.080, "robe", verts=12), fo)
        reg(add_cyl("SleeveCuff" + side, (s * 0.209, -0.017, 0.955), (s * 0.211, -0.021, 0.893), 0.075, 0.085, "ink_soft", verts=12), fo)
        reg(add_cyl("SleeveHole" + side, (s * 0.211, -0.021, 0.893), (s * 0.2115, -0.0215, 0.884), 0.070, 0.070, "robe_shade", verts=12), fo)
        reg(add_sphere("Hand" + side, (s * 0.211, -0.03, 0.845), (0.036, 0.036, 0.052), "skin"), ha)
        reg(add_sphere("Thumb" + side, (s * 0.183, -0.042, 0.860), (0.016, 0.020, 0.028), "skin"), ha)

    # ---------------- legs ----------------
    for side, s in (("L", 1.0), ("R", -1.0)):
        th = "thigh_" + side
        sh = "shin_" + side
        ft = "foot_" + side
        reg(add_cyl("Thigh" + side, (s * 0.095, 0, 0.94), (s * 0.10, 0, 0.50), 0.070, 0.058, "pants", verts=10), th)
        reg(add_sphere("Knee" + side, (s * 0.10, -0.006, 0.50), (0.060, 0.062, 0.062), "pants"), sh)
        reg(add_cyl("Shin" + side, (s * 0.10, 0, 0.50), (s * 0.095, 0.008, 0.09), 0.057, 0.048, "pants", verts=10), sh)
        reg(add_cyl("BootShaft" + side, (s * 0.095, 0.006, 0.10), (s * 0.095, -0.002, 0.36), 0.056, 0.064, "boot", verts=10), sh)
        reg(add_cyl("BootCuff" + side, (s * 0.095, -0.002, 0.355), (s * 0.095, -0.004, 0.385), 0.068, 0.069, "ink", verts=10), sh)
        reg(add_box("Sole" + side, (s * 0.095, -0.05, 0.016), (0.105, 0.27, 0.032), "ink", bevel=0.010), ft)
        reg(add_sphere("Foot" + side, (s * 0.095, -0.045, 0.060), (0.058, 0.122, 0.048), "boot"), ft)
        reg(add_sphere("Toe" + side, (s * 0.095, -0.152, 0.060), (0.048, 0.050, 0.040), "ink"), ft)

    # ---------------- head (normal proportions) ----------------
    reg(add_cyl("Neck", (0, -0.004, 1.44), (0, -0.006, 1.56), 0.040, 0.042, "skin", verts=10), "neck")
    reg(add_sphere("Head", (0, -0.006, 1.655), (0.092, 0.098, 0.116), "skin"), "head")
    for s in (1.0, -1.0):
        reg(add_sphere("Ear", (s * 0.090, -0.002, 1.650), (0.016, 0.024, 0.032), "skin"), "head")
        reg(add_sphere("Eye", (s * 0.036, -0.093, 1.654), (0.010, 0.008, 0.014), "ink"), "head")
        reg(add_box("Brow", (s * 0.040, -0.098, 1.688), (0.040, 0.008, 0.007), "hair", rot=(0, -s * 8, 0)), "head")
        reg(add_sphere("SideLock", (s * 0.086, -0.045, 1.635), (0.020, 0.030, 0.075), "hair"), "head")
    reg(add_sphere("HairCap", (0, 0.016, 1.682), (0.099, 0.100, 0.101), "hair"), "head")
    reg(add_sphere("FringeL", (0.034, -0.082, 1.722), (0.044, 0.026, 0.030), "hair", rot=(0, 0, -18)), "head")
    reg(add_sphere("FringeR", (-0.036, -0.080, 1.724), (0.040, 0.026, 0.028), "hair", rot=(0, 0, 16)), "head")
    reg(add_sphere("FringeMid", (0.0, -0.093, 1.712), (0.018, 0.017, 0.040), "hair"), "head")
    reg(add_box("Mouth", (0, -0.097, 1.598), (0.022, 0.008, 0.006), "skin_dark"), "head")
    reg(add_sphere("Bun", (0, 0.022, 1.792), (0.042, 0.042, 0.046), "hair"), "head")
    reg(add_torus("Crown", (0, 0.022, 1.772), 0.040, 0.012, "gold", maj_seg=16, min_seg=6), "head")
    reg(add_cyl("CrownPin", (-0.07, 0.022, 1.786), (0.07, 0.022, 1.786), 0.008, 0.008, "gold", verts=6), "head")

    # ---------------- long high ponytail (own bone for secondary sway) ----------------
    reg(add_cyl("Tail1", (0, 0.06, 1.80), (0.01, 0.125, 1.60), 0.034, 0.030, "hair", verts=10), "ponytail")
    reg(add_cyl("Tail2", (0.01, 0.125, 1.60), (0.02, 0.165, 1.42), 0.030, 0.022, "hair", verts=10), "ponytail")
    reg(add_cone("Tail3", (0.02, 0.165, 1.42), (0.03, 0.20, 1.24), 0.022, "hair", verts=10), "ponytail")

    # ---------------- sword slung across the back ----------------
    p0 = Vector((-0.145, 0.165, 0.92))
    p1 = Vector((0.155, 0.165, 1.56))
    d = p1 - p0
    dn = d.normalized()
    ang = math.degrees(math.atan2(d.x, d.z))
    reg(add_cyl("Scabbard", p0, p1, 0.032, 0.028, "ink", verts=10), "chest")
    for t in (0.07, 0.20, 0.82, 0.92):
        reg(add_cyl("ScabBand", p0 + d * (t - 0.03), p0 + d * (t + 0.03), 0.036, 0.036, "gold", verts=10), "chest")
    guard_pos = p1 + dn * 0.012
    reg(add_box("SwordGuard", (guard_pos.x, guard_pos.y, guard_pos.z), (0.12, 0.05, 0.042), "gold", rot=(0, ang, 0), bevel=0.010), "chest")
    grip_end = p1 + dn * 0.21
    reg(add_cyl("SwordGrip", p1 + dn * 0.03, grip_end, 0.024, 0.022, "wood", verts=10), "chest")
    reg(add_cyl("SwordWrap", p1 + dn * 0.085, p1 + dn * 0.165, 0.026, 0.026, "red", verts=10), "chest")
    reg(add_sphere("SwordPommel", grip_end + dn * 0.018, (0.034, 0.034, 0.034), "gold"), "chest")
    reg(add_cyl("SwordTassel", (grip_end.x + 0.02, grip_end.y + 0.02, grip_end.z - 0.01),
                (grip_end.x + 0.05, grip_end.y + 0.04, grip_end.z - 0.20), 0.016, 0.005, "red", verts=8), "chest")

    return parts


# ============================================================================
# 2. RIG + SKIN
# ============================================================================
def build_hero():
    L.reset()
    parts = build_parts()

    for ob, _ in parts:
        L.apply_transform(ob)

    for ob, bind in parts:
        if bind == "skirt":
            gh = ob.vertex_groups.new(name="hips")
            gl = ob.vertex_groups.new(name="thigh_L")
            gr = ob.vertex_groups.new(name="thigh_R")
            for v in ob.data.vertices:
                t = max(0.0, min(1.0, (1.06 - v.co.z) / 0.64))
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

    hero = L.join_objs([ob for ob, _ in parts], "Hero")
    L.apply_transform(hero)

    arm_data = bpy.data.armatures.new("HeroRig2D")
    arm = bpy.data.objects.new("HeroRig2D", arm_data)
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

    L.add_ink_outline(hero, 0.008)

    hero.parent = arm
    mod = hero.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    arm.animation_data_create()
    return arm, hero


# ============================================================================
# 3. ANIMATION (same pose vocabulary as v1, retuned for the taller body)
# ============================================================================
BASE = {
    "hips": (0.0, 0.0, 0.0),
    "spine": (0.0, 0.0, 0.0), "chest": (0.0, 0.0, 0.0), "neck": (0.0, 0.0, 0.0), "head": (0.0, 0.0, 0.0),
    "ponytail": (0.0, 0.0, 0.0),
    "upper_arm_L": (0.0, -6.0, 0.0), "upper_arm_R": (0.0, 6.0, 0.0),
    "forearm_L": (-8.0, 0.0, 0.0), "forearm_R": (-8.0, 0.0, 0.0),
    "hand_L": (0.0, 0.0, 0.0), "hand_R": (0.0, 0.0, 0.0),
    "thigh_L": (0.0, 0.0, 0.0), "thigh_R": (0.0, 0.0, 0.0),
    "shin_L": (2.0, 0.0, 0.0), "shin_R": (2.0, 0.0, 0.0),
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


def anim_idle(t):
    s = math.sin(2 * math.pi * t)
    s2 = math.sin(4 * math.pi * t + 0.6)
    return P(
        spine=(0.8 + 1.3 * s, 0, 0.6 * s),
        chest=(0.7 * s, 0, -0.4 * s),
        neck=(-0.6 * s, 0, 0.4 * s2),
        head=(-1.0 * s, 0, 1.8 * math.sin(2 * math.pi * t + 0.9)),
        ponytail=(3.0 + 2.0 * math.sin(2 * math.pi * t - 0.7), 0, 3.5 * math.sin(2 * math.pi * t + 0.4)),
        upper_arm_L=(2.0 * s, -6.0 - 1.2 * s, 0),
        upper_arm_R=(2.0 * s, 6.0 + 1.2 * s, 0),
        forearm_L=(-10.0 - 2.5 * s, 0, 0),
        forearm_R=(-10.0 - 2.5 * s, 0, 0),
        thigh_L=(0.8 * s, 0, 0), thigh_R=(-0.8 * s, 0, 0),
        shin_L=(2.0, 0, 0), shin_R=(2.0, 0, 0),
        _hips_off=(0, 0, 0.006 * s + 0.003),
    )


def anim_run(t):
    ph = 2 * math.pi * t
    sp = math.sin(ph)
    return P(
        spine=(8.0 + 1.5 * math.sin(2 * ph), 0, -5.0 * sp),
        chest=(5.0, 0, 10.0 * sp),
        neck=(-5.0, 0, -2.0 * sp),
        head=(-7.0, 0, -3.0 * sp),
        ponytail=(14.0 + 7.0 * math.sin(2 * ph + 0.6), 0, 4.0 * sp),
        upper_arm_L=(-40.0 * sp + 4.0, -9.0, 0),
        upper_arm_R=(40.0 * sp + 4.0, 9.0, 0),
        forearm_L=(-58.0 + 16.0 * math.sin(ph + 1.0), 0, 0),
        forearm_R=(-58.0 - 16.0 * math.sin(ph + 1.0), 0, 0),
        thigh_L=(38.0 * sp - 5.0, 0, 0),
        thigh_R=(-38.0 * sp - 5.0, 0, 0),
        shin_L=(max(4.0, 24.0 + 40.0 * math.sin(ph - 1.9)), 0, 0),
        shin_R=(max(4.0, 24.0 - 40.0 * math.sin(ph - 1.9)), 0, 0),
        foot_L=(-8.0 * math.sin(ph + 0.6), 0, 0),
        foot_R=(8.0 * math.sin(ph + 0.6), 0, 0),
        _hips_off=(0, 0, 0.036 * abs(sp) + 0.006),
    )


KEYS_ATTACK = [
    (0.00, P()),
    (0.30, P(spine=(4, 0, 12), chest=(2, 0, 26), head=(-2, 0, -12), ponytail=(-6, 0, 8),
             upper_arm_R=(38, 30, 0), forearm_R=(-98, 0, 0), hand_R=(-10, 0, 0),
             upper_arm_L=(-30, -16, 0), forearm_L=(-70, 0, 0),
             thigh_L=(-14, 0, 0), thigh_R=(14, 0, 0), shin_L=(8, 0, 0), shin_R=(24, 0, 0),
             _hips_off=(0, 0.03, -0.02))),
    (0.52, P(spine=(14, 0, -12), chest=(8, 0, -30), head=(-4, 0, 10), ponytail=(16, 0, -6),
             upper_arm_R=(-92, 10, 0), forearm_R=(-8, 0, 0), hand_R=(-12, 0, 0),
             upper_arm_L=(28, -26, 0), forearm_L=(-48, 0, 0),
             thigh_L=(-26, 0, 0), thigh_R=(22, 0, 0), shin_L=(14, 0, 0), shin_R=(28, 0, 0),
             foot_L=(-8, 0, 0), foot_R=(10, 0, 0),
             _hips_off=(0, -0.075, -0.06))),
    (0.68, P(spine=(12, 0, -14), chest=(7, 0, -36), head=(-4, 0, 12), ponytail=(10, 0, -4),
             upper_arm_R=(-68, 26, 0), forearm_R=(-26, 0, 0),
             upper_arm_L=(22, -28, 0), forearm_L=(-56, 0, 0),
             thigh_L=(-22, 0, 0), thigh_R=(20, 0, 0), shin_L=(12, 0, 0), shin_R=(24, 0, 0),
             _hips_off=(0, -0.055, -0.045))),
    (1.00, P()),
]

KEYS_CAST = [
    (0.00, P()),
    (0.38, P(spine=(-6, 0, 0), chest=(-6, 0, 0), head=(-14, 0, 0), ponytail=(-10, 0, 0),
             upper_arm_L=(-116, -20, 0), upper_arm_R=(-116, 20, 0),
             forearm_L=(-24, 0, 0), forearm_R=(-24, 0, 0),
             thigh_L=(2, 0, 0), thigh_R=(2, 0, 0),
             _hips_off=(0, 0.025, 0.02))),
    (0.56, P(spine=(-9, 0, 0), chest=(-8, 0, 0), head=(-17, 0, 0), ponytail=(-14, 0, 0),
             upper_arm_L=(-126, -24, 0), upper_arm_R=(-126, 24, 0),
             forearm_L=(-16, 0, 0), forearm_R=(-16, 0, 0),
             _hips_off=(0, 0.035, 0.03))),
    (0.78, P(spine=(18, 0, 0), chest=(10, 0, 0), head=(6, 0, 0), ponytail=(18, 0, 0),
             upper_arm_L=(-38, -14, 0), upper_arm_R=(-38, 14, 0),
             forearm_L=(-20, 0, 0), forearm_R=(-20, 0, 0),
             thigh_L=(-30, 0, 0), thigh_R=(-18, 0, 0), shin_L=(46, 0, 0), shin_R=(38, 0, 0),
             foot_L=(-16, 0, 0), foot_R=(-12, 0, 0),
             _hips_off=(0, -0.04, -0.10))),
    (0.90, P(spine=(10, 0, 0), chest=(5, 0, 0), head=(0, 0, 0), ponytail=(10, 0, 0),
             upper_arm_L=(-26, -10, 0), upper_arm_R=(-26, 10, 0),
             forearm_L=(-18, 0, 0), forearm_R=(-18, 0, 0),
             thigh_L=(-14, 0, 0), thigh_R=(-8, 0, 0), shin_L=(24, 0, 0), shin_R=(18, 0, 0),
             _hips_off=(0, -0.02, -0.045))),
    (1.00, P()),
]

KEYS_DASH = [
    (0.00, P()),
    (0.25, P(spine=(26, 0, 0), chest=(12, 0, 0), head=(-24, 0, 0), ponytail=(30, 0, 0),
             upper_arm_L=(56, -24, 0), upper_arm_R=(56, 24, 0),
             forearm_L=(-14, 0, 0), forearm_R=(-14, 0, 0),
             thigh_L=(-40, 0, 0), shin_L=(34, 0, 0), foot_L=(-10, 0, 0),
             thigh_R=(34, 0, 0), shin_R=(18, 0, 0), foot_R=(14, 0, 0),
             _hips_off=(0, -0.05, -0.10))),
    (0.70, P(spine=(24, 0, 0), chest=(11, 0, 0), head=(-22, 0, 0), ponytail=(26, 0, 0),
             upper_arm_L=(52, -24, 0), upper_arm_R=(52, 24, 0),
             forearm_L=(-12, 0, 0), forearm_R=(-12, 0, 0),
             thigh_L=(-32, 0, 0), shin_L=(40, 0, 0), foot_L=(-12, 0, 0),
             thigh_R=(30, 0, 0), shin_R=(22, 0, 0), foot_R=(12, 0, 0),
             _hips_off=(0, -0.035, -0.085))),
    (1.00, P()),
]

KEYS_HIT = [
    (0.00, P()),
    (0.30, P(spine=(-17, 0, 5), chest=(-10, 0, 4), head=(14, 0, -5), ponytail=(-16, 0, 4),
             upper_arm_L=(-22, -28, 0), upper_arm_R=(-16, 26, 0),
             forearm_L=(-52, 0, 0), forearm_R=(-46, 0, 0),
             thigh_L=(-10, 0, 0), thigh_R=(9, 0, 0), shin_L=(14, 0, 0), shin_R=(16, 0, 0),
             _hips_off=(0, 0.065, -0.02))),
    (1.00, P()),
]

KEYS_DEATH = [
    (0.00, P()),
    (0.22, P(spine=(-20, 0, 0), chest=(-8, 0, 0), head=(10, 0, 0), ponytail=(-12, 0, 0),
             upper_arm_L=(-40, -42, 0), upper_arm_R=(-36, 42, 0),
             forearm_L=(-36, 0, 0), forearm_R=(-36, 0, 0),
             thigh_L=(-16, 0, 0), thigh_R=(10, 0, 0), shin_L=(20, 0, 0), shin_R=(15, 0, 0),
             _hips_off=(0, 0.10, 0.0))),
    (0.58, P(hips=(-55, 0, 0), spine=(14, 0, 0), chest=(9, 0, 0), head=(24, 0, 0), ponytail=(20, 0, 0),
             upper_arm_L=(-20, -60, 0), upper_arm_R=(-15, 60, 0),
             forearm_L=(-26, 0, 0), forearm_R=(-26, 0, 0),
             thigh_L=(-36, 0, 0), thigh_R=(-20, 0, 0), shin_L=(56, 0, 0), shin_R=(40, 0, 0),
             _hips_off=(0, 0.26, -0.50))),
    (0.80, P(hips=(-86, 0, 0), spine=(6, 0, 0), chest=(4, 0, 0), head=(18, 0, 10), ponytail=(-10, 0, 0),
             upper_arm_L=(8, -66, 0), upper_arm_R=(14, 62, 0),
             forearm_L=(-16, 0, 0), forearm_R=(-26, 0, 0),
             thigh_L=(-14, 0, 0), thigh_R=(-7, 0, 0), shin_L=(20, 0, 0), shin_R=(12, 0, 0),
             _hips_off=(0, 0.42, -0.80))),
    (1.00, P(hips=(-88, 0, 0), spine=(5, 0, 0), chest=(3, 0, 0), head=(16, 0, 12), ponytail=(-12, 0, 0),
             upper_arm_L=(10, -68, 0), upper_arm_R=(14, 64, 0),
             forearm_L=(-14, 0, 0), forearm_R=(-24, 0, 0),
             thigh_L=(-12, 0, 0), thigh_R=(-6, 0, 0), shin_L=(18, 0, 0), shin_R=(10, 0, 0),
             _hips_off=(0, 0.45, -0.82))),
]

ACTIONS = [
    ("Idle", 48, True, anim_idle),
    ("Run", 16, True, anim_run),
    ("Attack", 12, False, lambda t: interp(KEYS_ATTACK, t)),
    ("Cast", 22, False, lambda t: interp(KEYS_CAST, t)),
    ("Dash", 10, False, lambda t: interp(KEYS_DASH, t)),
    ("Hit", 8, False, lambda t: interp(KEYS_HIT, t)),
    ("Death", 24, False, lambda t: interp(KEYS_DEATH, t)),
]

# sampled action frames (1-based Blender frames) per action -> 2D sprite frames
SAMPLES = {
    "Idle": [1, 13, 25, 37],
    "Run": [1, 3, 5, 7, 9, 11, 13, 15],
    "Attack": [1, 4, 6, 7, 9, 11],
    "Cast": [1, 6, 10, 13, 17, 21],
    "Dash": [1, 4, 8],
    "Hit": [2, 4],
    "Death": [3, 8, 13, 19, 24],
}
# short action names used in sprite file names
SHORT = {"Idle": "idle", "Run": "run", "Attack": "attack", "Cast": "cast", "Dash": "dash", "Hit": "hit", "Death": "death"}
# per-action camera override: Death lies down, so pull the ortho camera back and re-centre
ACTION_VIEW = {"Death": {"ortho": 2.70, "target": (0.0, 0.25, 0.72)}}


def rest_quat(arm, bone):
    return arm.data.bones[bone].matrix_local.to_quaternion()


def apply_pose(arm, pose):
    for pb in arm.pose.bones:
        ang = pose.get(pb.name, (0.0, 0.0, 0.0))
        qw = Euler((math.radians(ang[0]), math.radians(ang[1]), math.radians(ang[2])), "XYZ").to_quaternion()
        rq = rest_quat(arm, pb.name)
        pb.rotation_quaternion = rq.inverted() @ qw @ rq
    off = Vector(pose.get("_hips_off", (0.0, 0.0, 0.0)))
    rq = rest_quat(arm, "hips")
    arm.pose.bones["hips"].location = rq.inverted() @ off


def bake_action(arm, name, fn, frames, loop):
    """Bake the pose function into an Action (so frame_set drives the pose deterministically)."""
    pose = {}
    for f in range(1, frames + 2 if loop else frames + 1):
        t = (f - 1) / float(frames)
        pose[f] = fn(min(1.0, t))
    return pose


def set_pose_at(arm, pose_map, frame):
    fr = int(round(frame))
    pose = pose_map.get(fr)
    if pose is None:
        # nearest existing key
        keys = sorted(pose_map.keys())
        fr = min(keys, key=lambda k: abs(k - fr))
        pose = pose_map[fr]
    apply_pose(arm, pose)


# ============================================================================
# 4. RENDER SETUP (2D frames: orthographic, elevated 52 deg, RGBA transparent)
# ============================================================================
def setup_render():
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE_NEXT"
    sc.render.resolution_x = CELL
    sc.render.resolution_y = CELL
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.film_transparent = True
    try:
        sc.eevee.taa_render_samples = 8
    except Exception:
        pass
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"

    world = bpy.data.worlds.new("PaperWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = L.srgb("ece3cd")
    bg.inputs[1].default_value = 0.55
    sc.world = world

    key_d = bpy.data.lights.new("KeyLight", "SUN")
    key_d.energy = 3.2
    key_d.color = (1.0, 0.94, 0.82)
    key_d.angle = math.radians(5.0)
    key_o = bpy.data.objects.new("KeyLight", key_d)
    sc.collection.objects.link(key_o)
    key_o.rotation_euler = Euler((math.radians(52), 0, math.radians(-28)), "XYZ")
    sc["key_obj"] = key_o.name

    fill_d = bpy.data.lights.new("FillLight", "SUN")
    fill_d.energy = 1.15
    fill_d.color = (0.74, 0.85, 1.0)
    fill_d.use_shadow = False
    fill_o = bpy.data.objects.new("FillLight", fill_d)
    sc.collection.objects.link(fill_o)
    fill_o.rotation_euler = Euler((math.radians(62), 0, math.radians(150)), "XYZ")
    sc["fill_obj"] = fill_o.name

    cam_d = bpy.data.cameras.new("TurnCam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = ORTHO
    cam = bpy.data.objects.new("TurnCam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    return cam


def place_cam(cam, angle_deg, target=TARGET, dist=7.0, ortho=ORTHO, elev=ELEV):
    a = math.radians(angle_deg)
    th = math.radians(elev)
    cam.location = (target[0] + math.sin(a) * math.cos(th) * dist,
                    target[1] - math.cos(a) * math.cos(th) * dist,
                    target[2] + math.sin(th) * dist)
    d = Vector(target) - cam.location
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    cam.data.ortho_scale = ortho


def render_png(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def render_sprites(arm, pose_maps, cam):
    # dir index mapping (2D top-down, y down): 0=down/front, 2=right, 4=up/back, 6=left
    # camera azimuth a: 0 = in front of the rest-pose hero (he faces -Y) -> a = (-di*45) mod 360
    sc = bpy.context.scene
    key_o = bpy.data.objects[sc["key_obj"]]
    fill_o = bpy.data.objects[sc["fill_obj"]]
    only = os.environ.get("HERO2D_ONLY", "")
    only_set = set([x.strip() for x in only.split(",") if x.strip()])
    for an, _frames, _loop, _fn in ACTIONS:
        if only_set and an not in only_set:
            continue
        short = SHORT[an]
        frs = SAMPLES[an]
        view = ACTION_VIEW.get(an, {})
        for di in range(8):
            az = (-di * 45.0) % 360.0
            place_cam(cam, az, target=view.get("target", TARGET), ortho=view.get("ortho", ORTHO))
            key_o.rotation_euler = Euler((math.radians(52), 0, math.radians(az - 28.0)), "XYZ")
            fill_o.rotation_euler = Euler((math.radians(62), 0, math.radians(az + 150.0)), "XYZ")
            for fi, fr in enumerate(frs):
                set_pose_at(arm, pose_maps[an], fr)
                bpy.context.view_layer.update()
                render_png(os.path.join(FRAMES_DIR, "%s_%d_%d.png" % (short, di, fi)).replace("\\", "/"))
        print("RENDERED_ACTION", an, len(frs), "frames x 8 dirs", flush=True)
    print("HERO2D_FRAMES_DONE")


def main():
    arm, hero = build_hero()
    pose_maps = {}
    for an, frames, loop, fn in ACTIONS:
        pose_maps[an] = bake_action(arm, an, fn, frames, loop)
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    print("HERO2D_POLYGONS", len(hero.data.polygons), "VERTS", len(hero.data.vertices), "MATS", len(hero.data.materials))
    cam = setup_render()
    render_sprites(arm, pose_maps, cam)
    print("HERO2D_DONE")


if __name__ == "__main__":
    main()