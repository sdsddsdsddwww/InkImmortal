"""InkImmortal hero builder: 云逸 (young sword cultivator) -> assets/models/hero.glb

Source concept: docs/design/concept/hero_turnaround.png
- Rigid-skinned single mesh (one vertex group per part) + 19-bone armature
- 7 actions: Idle(2.0s) Run(0.667s) Attack(0.5s) Cast(0.917s) Dash(0.417s) Hit(0.33s) Death(1.0s)
- Multi-angle frame renders (8 directions x 4 actions + action strips) go to E:/GODOT/temp/frames
Run:
  blender.exe --background --python E:/GODOT/InkImmortal/tools/hero_build.py
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy
from mathutils import Euler, Matrix, Quaternion, Vector

import ink_lib as L
from ink_lib import add_box, add_cone, add_cyl, add_sphere, add_strip, add_torus

FRAMES_DIR = "E:/GODOT/temp/frames"
os.makedirs(FRAMES_DIR, exist_ok=True)

BONES = [
    ("root", (0, 0, 0.0), (0, 0, 0.18), None),
    ("hips", (0, 0, 0.90), (0, 0, 1.04), "root"),
    ("spine", (0, 0, 1.04), (0, 0, 1.22), "hips"),
    ("chest", (0, 0, 1.22), (0, 0, 1.42), "spine"),
    ("neck", (0, 0, 1.42), (0, 0, 1.52), "chest"),
    ("head", (0, 0, 1.52), (0, 0, 1.76), "neck"),
    ("upper_arm_L", (0.19, 0, 1.36), (0.24, 0, 1.10), "chest"),
    ("forearm_L", (0.24, 0, 1.10), (0.25, -0.02, 0.87), "upper_arm_L"),
    ("hand_L", (0.25, -0.02, 0.87), (0.25, -0.02, 0.76), "forearm_L"),
    ("upper_arm_R", (-0.19, 0, 1.36), (-0.24, 0, 1.10), "chest"),
    ("forearm_R", (-0.24, 0, 1.10), (-0.25, -0.02, 0.87), "upper_arm_R"),
    ("hand_R", (-0.25, -0.02, 0.87), (-0.25, -0.02, 0.76), "forearm_R"),
    ("thigh_L", (0.09, 0, 0.90), (0.095, -0.005, 0.50), "hips"),
    ("shin_L", (0.095, -0.005, 0.50), (0.09, 0.01, 0.09), "thigh_L"),
    ("foot_L", (0.09, 0.01, 0.09), (0.09, -0.13, 0.04), "shin_L"),
    ("thigh_R", (-0.09, 0, 0.90), (-0.095, -0.005, 0.50), "hips"),
    ("shin_R", (-0.095, -0.005, 0.50), (-0.09, 0.01, 0.09), "thigh_R"),
    ("foot_R", (-0.09, 0.01, 0.09), (-0.09, -0.13, 0.04), "shin_R"),
]


# ============================================================================
# 1. MESH PARTS
# ============================================================================
def build_parts():
    parts = []

    def reg(ob, bind):
        parts.append((ob, bind))

    # ---------------- robe torso / skirt ----------------
    body = add_cyl("RobeBody", (0, 0, 0.86), (0, 0, 1.41), 0.225, 0.20, "robe", verts=14)
    body.scale = (1.0, 0.76, 1.0)
    reg(body, "chest")
    reg(add_sphere("Yoke", (0, 0, 1.36), (0.235, 0.155, 0.085), "robe"), "chest")

    skirt = add_cyl("Skirt", (0, 0, 0.30), (0, 0, 0.94), 0.345, 0.205, "robe", verts=18)
    skirt.scale = (1.0, 0.84, 1.0)
    reg(skirt, "skirt")
    hem = add_cyl("SkirtHem", (0, 0, 0.292), (0, 0, 0.39), 0.352, 0.322, "ink_soft", verts=18)
    hem.scale = (1.0, 0.84, 1.0)
    reg(hem, "skirt")
    reg(_scaled(add_cyl("SkirtHemGold", (0, 0, 0.388), (0, 0, 0.406), 0.326, 0.320, "gold", verts=18), (1.0, 0.84, 1.0)), "skirt")
    reg(add_strip("SkirtSplit", (0, -0.288, 0.30), (0, -0.182, 0.94), 0.046, 0.026, "ink_soft"), "skirt")

    # ink cloud embroidery stripes on the skirt front (stylised brush strokes)
    for sx, ang in ((0.13, 12), (-0.13, -12)):
        reg(add_strip("SkirtCloud", (sx * 0.8, -0.268, 0.45), (sx * 1.15, -0.238, 0.56), 0.028, 0.022, "ink_soft"), "skirt")

    # ---------------- collar / belt ----------------
    reg(add_sphere("NeckOpening", (0, -0.118, 1.375), (0.06, 0.045, 0.075), "skin"), "chest")
    reg(add_strip("CollarL", (0.095, -0.160, 1.405), (-0.03, -0.170, 1.17), 0.058, 0.024, "ink"), "chest")
    reg(add_strip("CollarR", (-0.095, -0.160, 1.405), (0.012, -0.172, 1.235), 0.058, 0.024, "ink"), "chest")

    belt = add_cyl("Belt", (0, 0, 0.922), (0, 0, 1.014), 0.236, 0.236, "jade", verts=16)
    belt.scale = (1.0, 0.80, 1.0)
    reg(belt, "hips")
    for z0 in (0.922, 0.992):
        r = add_cyl("BeltEdge", (0, 0, z0), (0, 0, z0 + 0.022), 0.240, 0.240, "jade_dark", verts=16)
        r.scale = (1.0, 0.80, 1.0)
        reg(r, "hips")
    reg(add_box("Buckle", (0, -0.194, 0.968), (0.092, 0.036, 0.072), "gold", bevel=0.012), "hips")
    reg(add_sphere("BuckleGem", (0, -0.216, 0.968), (0.022, 0.016, 0.022), "jade_glow"), "hips")

    # red gourd on right hip
    reg(add_sphere("GourdLow", (-0.205, -0.085, 0.795), (0.064, 0.064, 0.072), "red"), "hips")
    reg(add_sphere("GourdHigh", (-0.205, -0.085, 0.882), (0.044, 0.044, 0.048), "red"), "hips")
    reg(add_torus("GourdCord", (-0.205, -0.085, 0.845), 0.050, 0.012, "gold", rot=(0, 0, 0), maj_seg=16, min_seg=6), "hips")
    reg(add_strip("GourdString", (-0.185, -0.165, 0.95), (-0.205, -0.095, 0.888), 0.020, 0.014, "gold"), "hips")
    reg(add_cyl("GourdTassel", (-0.205, -0.085, 0.615), (-0.205, -0.085, 0.725), 0.006, 0.032, "red", verts=8), "hips")

    # ---------------- arms ----------------
    for side, s in (("L", 1.0), ("R", -1.0)):
        up = "upper_arm_" + side
        fo = "forearm_" + side
        ha = "hand_" + side
        reg(add_sphere("Shoulder" + side, (s * 0.205, 0, 1.355), (0.09, 0.088, 0.088), "robe"), up)
        reg(add_cyl("UpperSleeve" + side, (s * 0.19, 0, 1.36), (s * 0.238, 0, 1.10), 0.082, 0.102, "robe", verts=12), up)
        reg(add_sphere("Elbow" + side, (s * 0.238, 0, 1.10), (0.102, 0.10, 0.098), "robe"), fo)
        reg(add_cyl("SleeveFlare" + side, (s * 0.238, 0, 1.10), (s * 0.25, -0.02, 0.875), 0.10, 0.148, "robe", verts=12), fo)
        reg(add_cyl("SleeveCuff" + side, (s * 0.247, -0.017, 0.928), (s * 0.251, -0.021, 0.868), 0.136, 0.154, "ink_soft", verts=12), fo)
        reg(add_cyl("SleeveHole" + side, (s * 0.25, -0.02, 0.868), (s * 0.2505, -0.0205, 0.860), 0.126, 0.126, "robe_shade", verts=12), fo)
        reg(add_sphere("Hand" + side, (s * 0.252, -0.03, 0.815), (0.052, 0.052, 0.074), "skin"), ha)
        reg(add_sphere("Thumb" + side, (s * 0.205, -0.045, 0.835), (0.024, 0.028, 0.04), "skin"), ha)

    # ---------------- legs ----------------
    for side, s in (("L", 1.0), ("R", -1.0)):
        th = "thigh_" + side
        sh = "shin_" + side
        ft = "foot_" + side
        reg(add_cyl("Thigh" + side, (s * 0.09, 0, 0.90), (s * 0.095, -0.005, 0.50), 0.094, 0.078, "pants", verts=10), th)
        reg(add_sphere("Knee" + side, (s * 0.095, -0.008, 0.50), (0.082, 0.084, 0.084), "pants"), sh)
        reg(add_cyl("Shin" + side, (s * 0.095, -0.005, 0.50), (s * 0.09, 0.01, 0.10), 0.078, 0.062, "pants", verts=10), sh)
        reg(add_cyl("BootShaft" + side, (s * 0.09, 0.008, 0.11), (s * 0.09, 0.0, 0.34), 0.072, 0.084, "boot", verts=10), sh)
        reg(add_cyl("BootCuff" + side, (s * 0.09, 0.0, 0.335), (s * 0.09, -0.002, 0.37), 0.088, 0.09, "ink", verts=10), sh)
        reg(add_box("Sole" + side, (s * 0.09, -0.05, 0.018), (0.135, 0.33, 0.036), "ink", bevel=0.012), ft)
        reg(add_sphere("Foot" + side, (s * 0.09, -0.055, 0.068), (0.078, 0.15, 0.058), "boot"), ft)
        reg(add_sphere("Toe" + side, (s * 0.09, -0.175, 0.07), (0.062, 0.06, 0.048), "ink"), ft)

    # ---------------- head ----------------
    reg(add_cyl("Neck", (0, -0.005, 1.39), (0, -0.008, 1.53), 0.052, 0.055, "skin", verts=10), "neck")
    reg(add_sphere("Head", (0, -0.01, 1.615), (0.126, 0.122, 0.136), "skin"), "head")
    for s in (1.0, -1.0):
        reg(add_sphere("Ear", (s * 0.122, -0.002, 1.608), (0.022, 0.03, 0.038), "skin"), "head")
        reg(add_sphere("Eye", (s * 0.046, -0.119, 1.612), (0.018, 0.013, 0.028), "ink"), "head")
        reg(add_box("Brow", (s * 0.052, -0.123, 1.658), (0.056, 0.014, 0.014), "hair", rot=(0, -s * 12, 0)), "head")
        reg(add_sphere("SideLock", (s * 0.112, -0.06, 1.585), (0.03, 0.042, 0.105), "hair"), "head")
    reg(add_sphere("HairCap", (0, 0.024, 1.646), (0.134, 0.128, 0.132), "hair"), "head")
    reg(add_sphere("FringeL", (0.048, -0.108, 1.70), (0.058, 0.032, 0.036), "hair", rot=(0, 0, -20)), "head")
    reg(add_sphere("FringeR", (-0.05, -0.106, 1.70), (0.052, 0.032, 0.034), "hair", rot=(0, 0, 18)), "head")
    reg(add_sphere("FringeMid", (0.0, -0.121, 1.672), (0.022, 0.02, 0.052), "hair"), "head")
    reg(add_sphere("TopKnot", (0, 0.03, 1.768), (0.056, 0.056, 0.062), "hair"), "head")
    reg(add_torus("TopKnotRing", (0, 0.03, 1.742), 0.05, 0.013, "gold", maj_seg=16, min_seg=6), "head")
    reg(add_cyl("HairTail", (0, 0.11, 1.62), (0.02, 0.19, 1.39), 0.046, 0.022, "hair", verts=10), "head")
    reg(add_cone("HairTailTip", (0.02, 0.19, 1.39), (0.032, 0.222, 1.27), 0.022, "hair", verts=10), "head")
    reg(add_box("Mouth", (0, -0.127, 1.563), (0.03, 0.01, 0.008), "skin_dark"), "head")

    # ---------------- bamboo hat (built upright, then tilted forward) ----------------
    hat_parts = []
    hat_parts.append(add_cyl("HatUnder", (0, 0, 1.692), (0, 0, 1.708), 0.365, 0.365, "straw_dark", verts=24))
    hat_parts.append(add_cyl("HatCone", (0, 0, 1.70), (0, 0, 1.878), 0.372, 0.032, "straw", verts=24))
    hat_parts.append(add_torus("HatRim", (0, 0, 1.703), 0.368, 0.019, "straw_dark", maj_seg=24, min_seg=6))
    hat_parts.append(add_cyl("HatBand1", (0, 0, 1.735), (0, 0, 1.752), 0.305, 0.276, "straw_dark", verts=24))
    hat_parts.append(add_cyl("HatBand2", (0, 0, 1.805), (0, 0, 1.817), 0.166, 0.145, "straw_dark", verts=24))
    hat_parts.append(add_sphere("HatKnob", (0, 0, 1.885), (0.042, 0.042, 0.042), "ink"))
    hat_parts.append(add_torus("HatKnobRing", (0, 0, 1.875), 0.04, 0.012, "gold", maj_seg=14, min_seg=6))
    for s in (1.0, -1.0):
        # long red tassels at the sides
        hat_parts.append(add_sphere("TasselBead", (s * 0.30, -0.02, 1.70), (0.036, 0.036, 0.036), "gold"))
        hat_parts.append(add_cyl("TasselCord", (s * 0.30, -0.02, 1.70), (s * 0.318, -0.02, 1.44), 0.015, 0.018, "red", verts=8))
        hat_parts.append(add_cyl("TasselFringe", (s * 0.318, -0.02, 1.35), (s * 0.316, -0.02, 1.45), 0.006, 0.036, "red", verts=10))
        # shorter tassels at the back rim
        hat_parts.append(add_sphere("BackBead", (s * 0.17, 0.27, 1.70), (0.03, 0.03, 0.03), "gold"))
        hat_parts.append(add_cyl("BackTassel", (s * 0.18, 0.285, 1.50), (s * 0.175, 0.275, 1.70), 0.008, 0.03, "red", verts=8))
    hat = L.join_objs(hat_parts, "Hat")
    hat.matrix_world = (Matrix.Translation((0, 0, 1.71)) @ Matrix.Rotation(math.radians(7.0), 4, "X")
                        @ Matrix.Translation((0, 0, -1.71)) @ hat.matrix_world)
    reg(hat, "head")

    # ---------------- sword on back ----------------
    p0 = Vector((-0.165, 0.188, 0.84))
    p1 = Vector((0.175, 0.188, 1.50))
    d = p1 - p0
    ang = math.degrees(math.atan2(d.x, d.z))
    reg(add_cyl("Scabbard", p0, p1, 0.042, 0.038, "ink", verts=10), "chest")
    for t in (0.06, 0.14, 0.84, 0.93):
        q0 = p0 + d * (t - 0.03)
        q1 = p0 + d * (t + 0.03)
        reg(add_cyl("ScabBand", q0, q1, 0.047, 0.047, "gold", verts=10), "chest")
    guard_pos = p1 + d.normalized() * 0.015
    reg(add_box("SwordGuard", (guard_pos.x, guard_pos.y, guard_pos.z), (0.17, 0.075, 0.05), "gold", rot=(0, ang, 0), bevel=0.012), "chest")
    grip_end = p1 + d.normalized() * 0.24
    reg(add_cyl("SwordGrip", p1 + d.normalized() * 0.03, grip_end, 0.03, 0.028, "wood", verts=10), "chest")
    reg(add_cyl("SwordWrap", p1 + d.normalized() * 0.09, p1 + d.normalized() * 0.19, 0.033, 0.033, "red", verts=10), "chest")
    reg(add_sphere("SwordPommel", grip_end + d.normalized() * 0.02, (0.044, 0.044, 0.044), "gold"), "chest")
    reg(add_cyl("SwordTassel", (grip_end.x + 0.02, grip_end.y + 0.02, grip_end.z - 0.01),
                (grip_end.x + 0.05, grip_end.y + 0.05, grip_end.z - 0.24), 0.02, 0.006, "red", verts=8), "chest")

    return parts


def _scaled(ob, s):
    ob.scale = s
    return ob


# ============================================================================
# 2. RIG + SKIN
# ============================================================================
def build_hero():
    L.reset()
    parts = build_parts()

    # bake transforms so vertex coordinates are in armature space (needed for skirt weights)
    for ob, _ in parts:
        L.apply_transform(ob)

    for ob, bind in parts:
        if bind == "skirt":
            gh = ob.vertex_groups.new(name="hips")
            gl = ob.vertex_groups.new(name="thigh_L")
            gr = ob.vertex_groups.new(name="thigh_R")
            for v in ob.data.vertices:
                t = max(0.0, min(1.0, (0.94 - v.co.z) / 0.60))
                side_l = max(0.0, min(1.0, 0.5 + v.co.x / 0.20))
                wl = t * side_l * 0.82
                wr = t * (1.0 - side_l) * 0.82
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

    # armature
    arm_data = bpy.data.armatures.new("HeroRig")
    arm = bpy.data.objects.new("HeroRig", arm_data)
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

    # ink outline shell (vertex groups are inherited by solidify verts)
    L.add_ink_outline(hero, 0.011)

    hero.parent = arm
    mod = hero.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    arm.animation_data_create()
    return arm, hero


# ============================================================================
# 3. ANIMATION
# ============================================================================
BASE = {
    "hips": (0.0, 0.0, 0.0),
    "spine": (0.0, 0.0, 0.0), "chest": (0.0, 0.0, 0.0), "neck": (0.0, 0.0, 0.0), "head": (0.0, 0.0, 0.0),
    "upper_arm_L": (0.0, -7.0, 0.0), "upper_arm_R": (0.0, 7.0, 0.0),
    "forearm_L": (-9.0, 0.0, 0.0), "forearm_R": (-9.0, 0.0, 0.0),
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
        spine=(1.0 + 1.6 * s, 0, 0.8 * s),
        chest=(0.8 * s, 0, -0.5 * s),
        neck=(-0.8 * s, 0, 0.8 * s2 * 0.5),
        head=(-1.2 * s, 0, 2.2 * math.sin(2 * math.pi * t + 0.9)),
        upper_arm_L=(2.5 * s, -7.0 - 1.6 * s, 0),
        upper_arm_R=(2.5 * s, 7.0 + 1.6 * s, 0),
        forearm_L=(-11.0 - 3.0 * s, 0, 0),
        forearm_R=(-11.0 - 3.0 * s, 0, 0),
        thigh_L=(1.0 * s, 0, 0), thigh_R=(-1.0 * s, 0, 0),
        shin_L=(2.0, 0, 0), shin_R=(2.0, 0, 0),
        _hips_off=(0, 0, 0.008 * s + 0.004),
    )


def anim_run(t):
    ph = 2 * math.pi * t
    sp = math.sin(ph)
    return P(
        spine=(7.0 + 1.5 * math.sin(2 * ph), 0, -5.0 * sp),
        chest=(5.0, 0, 10.0 * sp),
        neck=(-5.0, 0, -2.0 * sp),
        head=(-7.0, 0, -3.0 * sp),
        upper_arm_L=(-42.0 * sp + 4.0, -10.0, 0),
        upper_arm_R=(42.0 * sp + 4.0, 10.0, 0),
        forearm_L=(-60.0 + 16.0 * math.sin(ph + 1.0), 0, 0),
        forearm_R=(-60.0 - 16.0 * math.sin(ph + 1.0), 0, 0),
        thigh_L=(40.0 * sp - 6.0, 0, 0),
        thigh_R=(-40.0 * sp - 6.0, 0, 0),
        shin_L=(max(4.0, 24.0 + 40.0 * math.sin(ph - 1.9)), 0, 0),
        shin_R=(max(4.0, 24.0 - 40.0 * math.sin(ph - 1.9)), 0, 0),
        foot_L=(-8.0 * math.sin(ph + 0.6), 0, 0),
        foot_R=(8.0 * math.sin(ph + 0.6), 0, 0),
        _hips_off=(0, 0, 0.038 * abs(sp) + 0.008),
    )


KEYS_ATTACK = [
    (0.00, P()),
    (0.30, P(spine=(4, 0, 12), chest=(2, 0, 28), head=(-2, 0, -12),
             upper_arm_R=(38, 32, 0), forearm_R=(-100, 0, 0), hand_R=(-10, 0, 0),
             upper_arm_L=(-30, -18, 0), forearm_L=(-72, 0, 0),
             thigh_L=(-14, 0, 0), thigh_R=(14, 0, 0), shin_L=(8, 0, 0), shin_R=(24, 0, 0),
             _hips_off=(0, 0.03, 0.0))),
    (0.52, P(spine=(14, 0, -12), chest=(8, 0, -32), head=(-4, 0, 10),
             upper_arm_R=(-96, 10, 0), forearm_R=(-8, 0, 0), hand_R=(-12, 0, 0),
             upper_arm_L=(28, -28, 0), forearm_L=(-48, 0, 0),
             thigh_L=(-26, 0, 0), thigh_R=(22, 0, 0), shin_L=(14, 0, 0), shin_R=(28, 0, 0),
             foot_L=(-8, 0, 0), foot_R=(10, 0, 0),
             _hips_off=(0, -0.075, -0.035))),
    (0.68, P(spine=(12, 0, -14), chest=(7, 0, -38), head=(-4, 0, 12),
             upper_arm_R=(-70, 26, 0), forearm_R=(-26, 0, 0),
             upper_arm_L=(22, -30, 0), forearm_L=(-56, 0, 0),
             thigh_L=(-22, 0, 0), thigh_R=(20, 0, 0), shin_L=(12, 0, 0), shin_R=(24, 0, 0),
             _hips_off=(0, -0.055, -0.025))),
    (1.00, P()),
]

KEYS_CAST = [
    (0.00, P()),
    (0.38, P(spine=(-6, 0, 0), chest=(-6, 0, 0), head=(-14, 0, 0),
             upper_arm_L=(-150, -18, 0), upper_arm_R=(-150, 18, 0),
             forearm_L=(-24, 0, 0), forearm_R=(-24, 0, 0),
             thigh_L=(2, 0, 0), thigh_R=(2, 0, 0),
             _hips_off=(0, 0.025, 0.025))),
    (0.56, P(spine=(-9, 0, 0), chest=(-8, 0, 0), head=(-17, 0, 0),
             upper_arm_L=(-162, -22, 0), upper_arm_R=(-162, 22, 0),
             forearm_L=(-16, 0, 0), forearm_R=(-16, 0, 0),
             _hips_off=(0, 0.035, 0.035))),
    (0.78, P(spine=(18, 0, 0), chest=(10, 0, 0), head=(6, 0, 0),
             upper_arm_L=(-38, -14, 0), upper_arm_R=(-38, 14, 0),
             forearm_L=(-20, 0, 0), forearm_R=(-20, 0, 0),
             thigh_L=(-30, 0, 0), thigh_R=(-18, 0, 0), shin_L=(46, 0, 0), shin_R=(38, 0, 0),
             foot_L=(-16, 0, 0), foot_R=(-12, 0, 0),
             _hips_off=(0, -0.04, -0.10))),
    (0.90, P(spine=(10, 0, 0), chest=(5, 0, 0), head=(0, 0, 0),
             upper_arm_L=(-26, -10, 0), upper_arm_R=(-26, 10, 0),
             forearm_L=(-18, 0, 0), forearm_R=(-18, 0, 0),
             thigh_L=(-14, 0, 0), thigh_R=(-8, 0, 0), shin_L=(24, 0, 0), shin_R=(18, 0, 0),
             _hips_off=(0, -0.02, -0.045))),
    (1.00, P()),
]

KEYS_DASH = [
    (0.00, P()),
    (0.25, P(spine=(26, 0, 0), chest=(12, 0, 0), head=(-24, 0, 0),
             upper_arm_L=(56, -24, 0), upper_arm_R=(56, 24, 0),
             forearm_L=(-14, 0, 0), forearm_R=(-14, 0, 0),
             thigh_L=(-40, 0, 0), shin_L=(34, 0, 0), foot_L=(-10, 0, 0),
             thigh_R=(34, 0, 0), shin_R=(18, 0, 0), foot_R=(14, 0, 0),
             _hips_off=(0, -0.05, -0.11))),
    (0.70, P(spine=(24, 0, 0), chest=(11, 0, 0), head=(-22, 0, 0),
             upper_arm_L=(52, -24, 0), upper_arm_R=(52, 24, 0),
             forearm_L=(-12, 0, 0), forearm_R=(-12, 0, 0),
             thigh_L=(-32, 0, 0), shin_L=(40, 0, 0), foot_L=(-12, 0, 0),
             thigh_R=(30, 0, 0), shin_R=(22, 0, 0), foot_R=(12, 0, 0),
             _hips_off=(0, -0.035, -0.095))),
    (1.00, P()),
]

KEYS_HIT = [
    (0.00, P()),
    (0.30, P(spine=(-17, 0, 5), chest=(-10, 0, 4), head=(14, 0, -5),
             upper_arm_L=(-22, -30, 0), upper_arm_R=(-16, 28, 0),
             forearm_L=(-52, 0, 0), forearm_R=(-46, 0, 0),
             thigh_L=(-10, 0, 0), thigh_R=(9, 0, 0), shin_L=(14, 0, 0), shin_R=(16, 0, 0),
             _hips_off=(0, 0.065, -0.02))),
    (1.00, P()),
]

KEYS_DEATH = [
    (0.00, P()),
    (0.22, P(spine=(-20, 0, 0), chest=(-8, 0, 0), head=(10, 0, 0),
             upper_arm_L=(-40, -46, 0), upper_arm_R=(-36, 46, 0),
             forearm_L=(-36, 0, 0), forearm_R=(-36, 0, 0),
             thigh_L=(-16, 0, 0), thigh_R=(10, 0, 0), shin_L=(20, 0, 0), shin_R=(15, 0, 0),
             _hips_off=(0, 0.10, 0.0))),
    (0.58, P(hips=(-55, 0, 0), spine=(14, 0, 0), chest=(9, 0, 0), head=(24, 0, 0),
             upper_arm_L=(-20, -70, 0), upper_arm_R=(-15, 70, 0),
             forearm_L=(-26, 0, 0), forearm_R=(-26, 0, 0),
             thigh_L=(-36, 0, 0), thigh_R=(-20, 0, 0), shin_L=(56, 0, 0), shin_R=(40, 0, 0),
             _hips_off=(0, 0.36, -0.46))),
    (0.80, P(hips=(-86, 0, 0), spine=(6, 0, 0), chest=(4, 0, 0), head=(18, 0, 10),
             upper_arm_L=(8, -78, 0), upper_arm_R=(14, 72, 0),
             forearm_L=(-16, 0, 0), forearm_R=(-26, 0, 0),
             thigh_L=(-14, 0, 0), thigh_R=(-7, 0, 0), shin_L=(20, 0, 0), shin_R=(12, 0, 0),
             _hips_off=(0, 0.60, -0.78))),
    (1.00, P(hips=(-88, 0, 0), spine=(5, 0, 0), chest=(3, 0, 0), head=(16, 0, 12),
             upper_arm_L=(10, -80, 0), upper_arm_R=(14, 74, 0),
             forearm_L=(-14, 0, 0), forearm_R=(-24, 0, 0),
             thigh_L=(-12, 0, 0), thigh_R=(-6, 0, 0), shin_L=(18, 0, 0), shin_R=(10, 0, 0),
             _hips_off=(0, 0.62, -0.79))),
]

ACTIONS = [
    # name, frame count, loop?, pose function
    ("Idle", 48, True, anim_idle),
    ("Run", 16, True, anim_run),
    ("Attack", 12, False, lambda t: interp(KEYS_ATTACK, t)),
    ("Cast", 22, False, lambda t: interp(KEYS_CAST, t)),
    ("Dash", 10, False, lambda t: interp(KEYS_DASH, t)),
    ("Hit", 8, False, lambda t: interp(KEYS_HIT, t)),
    ("Death", 24, False, lambda t: interp(KEYS_DEATH, t)),
]


def rest_quat(arm, bone):
    return arm.data.bones[bone].matrix_local.to_quaternion()


def apply_pose(arm, pose):
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        ang = pose.get(pb.name, (0.0, 0.0, 0.0))
        qw = Euler((math.radians(ang[0]), math.radians(ang[1]), math.radians(ang[2])), "XYZ").to_quaternion()
        rq = rest_quat(arm, pb.name)
        pb.rotation_quaternion = rq.inverted() @ qw @ rq
    off = Vector(pose.get("_hips_off", (0.0, 0.0, 0.0)))
    rq = rest_quat(arm, "hips")
    arm.pose.bones["hips"].location = rq.inverted() @ off


def new_action(arm, name):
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


def build_actions(arm):
    scene = bpy.context.scene
    actions = {}
    for name, frames, loop, fn in ACTIONS:
        act = new_action(arm, name)
        sample = 1 if frames <= 24 else 2
        last = frames + 1 if loop else frames
        f = 1
        while f <= last + 0.001:
            t = (f - 1) / float(frames) if loop else (f - 1) / float(frames)
            apply_pose(arm, fn(t))
            for pb in arm.pose.bones:
                pb.keyframe_insert("rotation_quaternion", frame=f)
            arm.pose.bones["hips"].keyframe_insert("location", frame=f)
            f += sample
        if loop:
            # make sure exact end frame key exists
            if (last - 1) % sample != 0:
                apply_pose(arm, fn(1.0))
                for pb in arm.pose.bones:
                    pb.keyframe_insert("rotation_quaternion", frame=last)
                arm.pose.bones["hips"].keyframe_insert("location", frame=last)
        actions[name] = act
        print("ACTION", name, "frames", act.frame_range[0], act.frame_range[1])
    arm.animation_data.action = None
    apply_pose(arm, P())
    return actions


def set_action(arm, act, frame):
    ad = arm.animation_data
    ad.action = act
    if act is not None and hasattr(act, "slots") and len(act.slots):
        try:
            ad.action_slot = act.slots[0]
        except Exception as e:  # pragma: no cover
            print("SET_ACTION_SLOT_FAIL", e)
    bpy.context.scene.frame_set(int(round(frame)))


# ============================================================================
# 4. RENDER SETUP (multi-angle frame sheets)
# ============================================================================
def setup_render():
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE_NEXT"
    sc.render.resolution_x = 256
    sc.render.resolution_y = 256
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    sc.render.film_transparent = False
    try:
        sc.eevee.taa_render_samples = 16
    except Exception:
        pass
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"

    world = bpy.data.worlds.new("PaperWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = L.srgb("ece3cd")
    bg.inputs[1].default_value = 0.78
    sc.world = world

    key_d = bpy.data.lights.new("KeyLight", "SUN")
    key_d.energy = 3.1
    key_d.color = (1.0, 0.93, 0.80)
    key_d.angle = math.radians(6.0)
    key_o = bpy.data.objects.new("KeyLight", key_d)
    sc.collection.objects.link(key_o)
    key_o.rotation_euler = Euler((math.radians(56), 0, math.radians(-28)), "XYZ")

    fill_d = bpy.data.lights.new("FillLight", "SUN")
    fill_d.energy = 1.0
    fill_d.color = (0.72, 0.84, 1.0)
    fill_d.use_shadow = False
    fill_o = bpy.data.objects.new("FillLight", fill_d)
    sc.collection.objects.link(fill_o)
    fill_o.rotation_euler = Euler((math.radians(62), 0, math.radians(150)), "XYZ")

    cam_d = bpy.data.cameras.new("TurnCam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = 2.45
    cam = bpy.data.objects.new("TurnCam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    return cam


def place_cam(cam, angle_deg, target=(0, 0, 1.0), dist=8.0, ortho=2.45, elev=1.04):
    a = math.radians(angle_deg)
    cam.location = (math.sin(a) * dist, -math.cos(a) * dist, elev)
    d = Vector(target) - cam.location
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    cam.data.ortho_scale = ortho


def render_png(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def render_sheets(arm, actions, cam):
    sc = bpy.context.scene

    # --- turnaround: 4 actions x 8 angles ---
    rows = [("Idle", 12), ("Run", 5), ("Attack", 7), ("Cast", 11)]
    for ri, (an, fr) in enumerate(rows):
        set_action(arm, actions[an], fr)
        for ai in range(8):
            place_cam(cam, ai * 45.0)
            render_png(os.path.join(FRAMES_DIR, "turn_r%d_a%d.png" % (ri, ai)).replace("\\", "/"))

    # --- action strips, 3/4 view ---
    place_cam(cam, 35.0)
    strips = [
        ("run", "Run", [1, 3, 5, 7, 9, 11, 13, 15]),
        ("attack", "Attack", [1, 3, 5, 6, 7, 9, 11, 13]),
        ("cast", "Cast", [1, 5, 9, 12, 15, 18, 20, 23]),
    ]
    for key, an, frs in strips:
        set_action(arm, actions[an], 1)
        for ci, fr in enumerate(frs):
            sc.frame_set(fr)
            render_png(os.path.join(FRAMES_DIR, "strip_%s_%d.png" % (key, ci)).replace("\\", "/"))

    mix = [("Dash", 2), ("Dash", 5), ("Hit", 2), ("Hit", 4), ("Death", 6), ("Death", 12), ("Death", 18), ("Death", 24)]
    for ci, (an, fr) in enumerate(mix):
        set_action(arm, actions[an], fr)
        render_png(os.path.join(FRAMES_DIR, "strip_mix_%d.png" % ci).replace("\\", "/"))
    print("FRAMES_RENDERED")


# ============================================================================
def main():
    arm, hero = build_hero()
    actions = build_actions(arm)
    print("HERO_POLYGONS", len(hero.data.polygons), "VERTS", len(hero.data.vertices), "MATS", len(hero.data.materials))
    L.select_only(arm)
    hero.select_set(True)
    L.export_glb("hero.glb", animations=True)

    cam = setup_render()
    render_sheets(arm, actions, cam)
    print("HERO_DONE")


if __name__ == "__main__":
    main()
