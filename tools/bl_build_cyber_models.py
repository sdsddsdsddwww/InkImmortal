# -*- coding: utf-8 -*-
"""Build cyber-wuxia 4 hero classes + 3 new bosses + 1 golem enemy rigged GLBs in Blender.
Usage: blender --background --factory-startup --python bl_build_cyber_models.py -- heroes|bosses
"""
import bpy
import math
import os
import sys
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bl_cyber_lib import (
    MeshCollector, make_material, load_clean_armature, assign_skin, export_glb,
    build_humanoid_anims, bake_actions, X_AXIS, Y_AXIS, Z_AXIS,
)

SRC_HERO = r"E:\GODOT\InkImmortal\assets\models\hero_ml.glb"
OUT_DIR = r"E:\GODOT\InkImmortal\assets\models"


class BodyBuilder:
    def __init__(self, arm, mats, mscale=1.0, bulk=1.0):
        self.arm = arm
        self.mats = mats
        self.mc = MeshCollector()
        self.s = mscale
        self.b = bulk
        # bone segment endpoints in scaled coords
        self.seg = {}
        for bn in arm.data.bones:
            self.seg[bn.name] = (bn.head_local.copy(), bn.tail_local.copy())

    def P(self, x, y, z):
        return Vector((x * self.s, y * self.s, z * self.s))

    def R(self, r):
        return r * self.s

    def loft_z(self, cx, cy, z_r_w_list, seg, mat, cap_s=True, cap_e=True):
        rings = []
        for (z, rx, ry, w) in z_r_w_list:
            rings.append((self.P(cx, cy, z), self.R(rx * self.b), self.R(ry * self.b), w))
        self.mc.loft(rings, seg, mat, cap_s, cap_e)

    def ellip(self, cx, cy, cz, rx, ry, rz, mat, w, seg=16, rings_n=10):
        rings = []
        for i in range(rings_n + 1):
            phi = math.pi * (i / rings_n)
            z = cz + math.cos(phi) * rz
            s = math.sin(phi)
            rings.append((self.P(cx, cy, z), self.R(max(0.001, rx * s)), self.R(max(0.001, ry * s)), w))
        self.mc.loft(rings, seg, mat, True, True)

    def box(self, cx, cy, cz, sx, sy, sz, mat, w, rot_z=0.0):
        self.mc.box(tuple(self.P(cx, cy, cz)), self.R(sx * self.b), self.R(sy * self.b), self.R(sz * self.b), mat, w, rot_z)

    def cone_hat(self, base_z, brim_r, top_z, mat, w, rim_mat=None, droop=0.0, y_off=0.0):
        # conical 斗笠/冥帽 with optional rim ring
        rings = []
        steps = 6
        for i in range(steps + 1):
            t = i / steps
            z = base_z + (top_z - base_z) * t
            r = brim_r * (1.0 - t * 0.94)
            rings.append(((0.0, y_off, z), self.R(r), self.R(r * 0.94), w))
        self.mc.loft(rings, 24, mat, False, True)
        if rim_mat is not None:
            # thin glowing neon rim torus approximation via loft ring at base_z
            r_rings = []
            for k in range(9):
                ang = 2 * math.pi * k / 8.0
                # small cross section circle oriented radially
                u = Vector((math.cos(ang), math.sin(ang), 0))
                v = Vector((0, 0, 1))
                center = self.P(u.x * brim_r, u.y * brim_r * 0.94 + y_off, base_z - 0.004)
                pass
            # simpler glowing flat brim band loft
            br = [(base_z + 0.006, brim_r + 0.004, brim_r * 0.94 + 0.004, w), (base_z - 0.006, brim_r + 0.004, brim_r * 0.94 + 0.004, w), (base_z - 0.008, brim_r - 0.012, brim_r * 0.94 - 0.012, w)]
            rr = [(self.P(0, y_off, z), self.R(rx), self.R(ry), w) for (z, rx, ry, w) in br]
            self.mc.loft(rr, 28, rim_mat, False, False)

    def limb(self, tag, z0, z1, r0, r1, mat, b0, b1, w_parent=None, b_max=1.0):
        # limb along upper->lower z with linear center x from bone positions
        hx0 = self.arm.data.bones[b0].head_local
        tx1 = self.arm.data.bones[b1].head_local if b1 in self.arm.data.bones else self.arm.data.bones[b0].tail_local
        p0 = self.arm.data.bones[b0].head_local
        p1 = self.arm.data.bones[b0].tail_local
        rings = []
        steps = 7
        for i in range(steps + 1):
            t = i / steps
            pos = p0.lerp(p1, t)
            r = (r0 + (r1 - r0) * t) * self.b
            # weight blend near ends
            if w_parent:
                pb, fb = w_parent, b0
                if t < 0.18:
                    f = t / 0.18
                    w = {pb: 1 - f, fb: f}
                else:
                    w = {b0: 1.0}
            elif b1:
                # child bone follows toward end (t near 1 blends into child b1)
                if t > 0.80 and b1 != b0:
                    f = (t - 0.80) / 0.20 * 0.55
                    w = {b0: 1 - f, b1: f}
                else:
                    w = {b0: 1.0}
            else:
                w = {b0: 1.0}
            rings.append((pos, self.R(r), self.R(r * 0.96), w))
        # Note limb goes from shoulder down: t=0 top -> b0 is upper bone; use custom b0 weight mapping
        self.mc.loft(rings, 16, mat, True, True)

    def finish(self, name, arm):
        # remap limb weighting correction not needed; build object
        o = self.mc.build_object(name, self.mats)
        o.parent = arm
        mod = o.modifiers.new("Armature", "ARMATURE")
        mod.object = arm
        return o


def build_character(spec):
    style = spec["style"]
    arm = load_clean_armature(SRC_HERO, 1.0)  # 游戏内 enemy.gd base_scale 负责体型放大，避免骨骼/网格比例错位
    M = spec.get("scale", 1.0)

    mats = [
        make_material("c_primary", spec["primary"], metallic=spec.get("prim_metal", 0.35), rough=0.42),   # 0 armor cloth
        make_material("c_under", spec["under"], metallic=0.1, rough=0.8),                                # 1 tech fabric
        make_material("c_metal", spec["metal"], metallic=0.88, rough=0.28),                              # 2 chrome/gunmetal
        make_material("c_neon", spec["accent"], metallic=0.0, rough=0.25, emit_rgb=spec["accent"], emit_strength=5.5),   # 3 main neon
        make_material("c_neon2", spec.get("accent2", spec["accent"]), metallic=0.0, rough=0.25, emit_rgb=spec.get("accent2", spec["accent"]), emit_strength=4.5),  # 4 second neon
        make_material("c_skin", spec.get("skin", (0.78, 0.60, 0.48)), rough=0.62),                      # 5 skin
        make_material("c_hair", spec.get("hair_col", (0.05, 0.05, 0.07)), rough=0.5),                   # 6 hair
        make_material("c_gold", spec.get("gold", (0.55, 0.40, 0.18)), metallic=0.82, rough=0.3),         # 7 trim gold/bronze
        make_material("c_boot", (0.06, 0.06, 0.08), metallic=0.4, rough=0.5),                           # 8 boots
    ]
    # local indices: 0 primary,1 under,2 metal,3 neon,4 neon2,5 skin,6 hair,7 gold,8 boot
    b = BodyBuilder(arm, mats, 1.0, spec.get("bulk", 1.0))

    # ---- Legs & boots ----
    for side, sgn in (("L", 1), ("R", -1)):
        x_hip = 0.095 * sgn
        x_knee = 0.10 * sgn
        # boot sole + upper foot
        b.ellip(x_hip, -0.045, 0.052, 0.062, 0.135, 0.052, 8, {"foot_" + side: 1.0}, seg=16, rings_n=8)
        b.box(x_hip, -0.045, 0.016, 0.12, 0.26, 0.026, 2, {"foot_" + side: 1.0})
        # neon sole line
        b.box(x_hip, -0.05, 0.03, 0.126, 0.20, 0.009, 3, {"foot_" + side: 1.0})
        # shin loft along actual shin bone (head z=0.5 to tail z=0.09)
        shin_b = "shin_" + side
        thigh_b = "thigh_" + side
        foot_b = "foot_" + side
        s_bone = arm.data.bones[shin_b]
        sh = s_bone.head_local
        st = s_bone.tail_local
        rings = []
        for i in range(8):
            t = i / 7.0
            p = st.lerp(sh, t)  # bottom to top
            r = 0.046 + 0.024 * t
            w = {shin_b: 1.0}
            if t < 0.16:
                w = {foot_b: 0.65 * (1 - t / 0.16), shin_b: 1 - 0.65 * (1 - t / 0.16)}
            elif t > 0.85:
                f = (t - 0.85) / 0.15 * 0.45
                w = {shin_b: 1 - f, thigh_b: f}
            rings.append((p, b.R(r), b.R(r * 1.03), w))
        b.mc.loft(rings, 16, 1, True, True)
        # shin armored greave plate
        b.box(x_knee, -0.052, 0.29, 0.105, 0.06, 0.25, 2, {shin_b: 1.0})
        b.box(x_knee, -0.085, 0.29, 0.014, 0.012, 0.20, 3, {shin_b: 1.0})
        # knee pad
        b.ellip(x_knee, -0.06, 0.50, 0.068, 0.055, 0.068, 0, {thigh_b: 0.55, shin_b: 0.45}, seg=12, rings_n=6)
        # thigh loft
        t_bone = arm.data.bones[thigh_b]
        th = t_bone.head_local
        tt = t_bone.tail_local
        rings = []
        for i in range(9):
            t = i / 8.0
            p = tt.lerp(th, t)
            r = 0.064 + 0.034 * t
            w = {thigh_b: 1.0} if t < 0.86 else {thigh_b: 0.7, "hips": 0.3}
            rings.append((p, b.R(r), b.R(r * 1.05), w))
        b.mc.loft(rings, 16, 1, True, True)
        # outer thigh neon strip
        b.box(x_hip + sgn * 0.072, -0.01, 0.74, 0.012, 0.02, 0.26, 3, {thigh_b: 1.0})

    # ---- Hips, belt & tassets ----
    b.loft_z(0, 0, [
        (0.88, 0.165, 0.112, {"hips": 1.0}),
        (0.97, 0.172, 0.118, {"hips": 1.0}),
        (1.06, 0.160, 0.110, {"hips": 0.65, "spine": 0.35}),
    ], 20, 1)
    b.loft_z(0, 0, [(1.01, 0.178, 0.126, {"hips": 1.0}), (1.06, 0.174, 0.122, {"hips": 1.0})], 20, 2, False, False)
    b.box(0, -0.128, 1.035, 0.07, 0.03, 0.045, 7, {"hips": 1.0})
    b.box(0, -0.144, 1.035, 0.036, 0.008, 0.02, 3, {"hips": 1.0})
    # waist hanging armored tassets (split front/left/right so legs free)
    for name, px, py, rz in [("fl", 0.105, -0.132, 0.15), ("fr", -0.105, -0.132, -0.15), ("sl", 0.195, 0.0, 1.45), ("sr", -0.195, 0.0, -1.45)]:
        side = "L" if px >= 0 else "R"
        w_top = {"hips": 0.85, "thigh_" + side: 0.15}
        w_bot = {"hips": 0.45, "thigh_" + side: 0.55}
        rings = [
            (b.P(px * 0.92, py * 0.92, 1.00), b.R(0.052), b.R(0.020), w_top),
            (b.P(px, py * 1.12, 0.77), b.R(0.062), b.R(0.022), w_bot),
            (b.P(px * 1.06, py * 1.2, 0.73), b.R(0.058), b.R(0.020), w_bot),
        ]
        # orient panel width along tangent perpendicular to radial
        ux = Vector((math.cos(rz), math.sin(rz), 0)) * 0.5
        # custom loft with rotation: use local basis via direct vertices
        start = len(b.mc.verts)
        basis_x = Vector((math.cos(rz + math.pi / 2), math.sin(rz + math.pi / 2), 0)) * 0.5
        for (c, rx, ry, w) in rings:
            for j in range(8):
                a = 2 * math.pi * j / 8
                co = Vector(c) + basis_x * (math.cos(a) * b.R(rx * 1.9)) + Vector((0, 0, math.sin(a) * b.R(ry)))
                b.mc.add_vert(co, w)
        for ri in range(2):
            for j in range(8):
                j2 = (j + 1) % 8
                b.mc.add_face((start + ri * 8 + j, start + ri * 8 + j2, start + (ri + 1) * 8 + j2, start + (ri + 1) * 8 + j), 0)
        # neon hem strip at bottom
        b.box(px * 1.05, py * 1.22, 0.735, 0.11 if abs(py) > 0.05 else 0.03, 0.03 if abs(py) > 0.05 else 0.11, 0.014, 3, w_bot)

    # ---- Torso V-taper + armor plates + neon circuit seams ----
    b.loft_z(0, 0, [
        (1.05, 0.158, 0.108, {"hips": 0.5, "spine": 0.5}),
        (1.16, 0.176, 0.120, {"spine": 0.8, "hips": 0.2}),
        (1.27, 0.198, 0.134, {"spine": 0.4, "chest": 0.6}),
        (1.38, 0.224, 0.140, {"chest": 1.0}),
        (1.45, 0.226, 0.125, {"chest": 1.0}),
        (1.50, 0.115, 0.082, {"chest": 0.8, "neck": 0.2}),
    ], 22, 0)
    # chest breastplate (front)
    b.box(0, -0.128, 1.34, 0.28, 0.045, 0.20, 2, {"chest": 1.0})
    # diagonal cyber sash from left shoulder to right hip
    sash = MeshCollector()
    # 胸前斜向窄皮带与霓虹能量核心（避免大块死板竖块）
    b.box(-0.09, -0.151, 1.35, 0.028, 0.016, 0.20, 7, {"chest": 1.0}, rot_z=0.0)
    b.ellip(0.0, -0.158, 1.37, 0.032, 0.014, 0.032, 3, {"chest": 1.0}, seg=12, rings_n=6)
    # glowing circuit seams on chest (vertical core + 2 angled ribs)
    b.box(0.0, -0.155, 1.34, 0.014, 0.01, 0.19, 3, {"chest": 1.0})
    b.box(0.065, -0.152, 1.38, 0.08, 0.009, 0.012, 3, {"chest": 1.0})
    b.box(-0.065, -0.152, 1.38, 0.08, 0.009, 0.012, 3, {"chest": 1.0})
    # back reactor ring
    b.ellip(0, 0.14, 1.34, 0.055, 0.02, 0.055, 3, {"chest": 1.0}, seg=14, rings_n=6)

    # neck & high collar or cowl
    b.loft_z(0, 0, [(1.47, 0.055, 0.055, {"neck": 1.0}), (1.58, 0.052, 0.052, {"neck": 0.5, "head": 0.5})], 14, 5)
    b.loft_z(0, 0, [(1.47, 0.088, 0.088, {"chest": 0.5, "neck": 0.5}), (1.56, 0.080, 0.082, {"neck": 1.0})], 16, 0, False, False)

    # ---- Shoulders & Arms ----
    for side, sgn in (("L", 1), ("R", -1)):
        ua, fa, ha = "upper_arm_" + side, "forearm_" + side, "hand_" + side
        # pauldron layered plates
        b.ellip(sgn * 0.218, 0.0, 1.445, 0.088, 0.108, 0.068, 0, {"chest": 0.6, ua: 0.4}, seg=16, rings_n=8)
        b.box(sgn * 0.225, -0.02, 1.42, 0.16, 0.19, 0.024, 2, {"chest": 0.5, ua: 0.5})
        b.box(sgn * 0.228, -0.11, 1.425, 0.13, 0.012, 0.014, 3, {"chest": 0.5, ua: 0.5})
        # upper arm loft along bone head->tail
        ub = arm.data.bones[ua]
        uh, ut = ub.head_local, ub.tail_local
        rings = []
        for i in range(7):
            t = i / 6.0
            p = ut.lerp(uh, t)
            r = 0.046 + 0.014 * t
            w = {ua: 1.0} if t > 0.12 else {ua: 0.75, fa: 0.25}
            rings.append((p, b.R(r), b.R(r), w))
        b.mc.loft(rings, 14, 2 if (side == "R" and spec.get("cyber_arm_R")) else 1, True, True)
        # forearm
        fb = arm.data.bones[fa]
        fh, ft = fb.head_local, fb.tail_local
        rings = []
        for i in range(7):
            t = i / 6.0
            p = ft.lerp(fh, t)
            r = 0.040 + 0.014 * t
            w = {fa: 1.0} if t > 0.85 or t < 0.85 else {fa: 1.0}
            if t < 0.14:
                w = {ha: 0.3, fa: 0.7}
            rings.append((p, b.R(r), b.R(r), w))
        b.mc.loft(rings, 14, 2 if (side == "R" and spec.get("cyber_arm_R")) else 0, True, True)
        # neon wrist ring + forearm circuit line
        wx = spec and (fh.x * 0.2 + ft.x * 0.8)
        wz = ft.z + 0.04
        b.ellip(ft.x / b.s, ft.y / b.s, wz / b.s, 0.048, 0.048, 0.012, 3, {fa: 1.0}, seg=12, rings_n=4)
        b.box(ft.x / b.s, (ft.y - 0.044) / b.s, (ft.z * 0.65 + fh.z * 0.35) / b.s, 0.01, 0.01, 0.15, 4, {fa: 1.0})
        # hand palm + fingers + thumb
        b.ellip(ha == "hand_L" and 0.21 or -0.21, -0.022, 0.885, 0.038, 0.026, 0.048, 2 if spec.get("cyber_arm_" + side) else 5, {ha: 1.0}, seg=12, rings_n=6)
        b.box(0.21 if side == "L" else -0.21, -0.026, 0.842, 0.06, 0.036, 0.042, 2 if spec.get("cyber_arm_" + side) else 5, {ha: 1.0})
        b.ellip((0.185 if side == "L" else -0.185), -0.045, 0.875, 0.014, 0.018, 0.028, 5 if not spec.get("cyber_arm_" + side) else 2, {ha: 1.0}, seg=8, rings_n=5)

    # ---- Head ----
    head_w = {"head": 1.0}
    b.loft_z(0, -0.005, [
        (1.545, 0.046, 0.056, head_w),
        (1.58, 0.065, 0.078, head_w),
        (1.66, 0.082, 0.090, head_w),
        (1.74, 0.082, 0.092, head_w),
        (1.80, 0.060, 0.070, head_w),
        (1.818, 0.02, 0.025, head_w),
    ], 20, 5)
    # nose bridge
    b.box(0, -0.092, 1.665, 0.022, 0.025, 0.05, 5, head_w)
    # hair cap
    b.loft_z(0, 0.012, [(1.69, 0.086, 0.095, head_w), (1.76, 0.088, 0.096, head_w), (1.815, 0.06, 0.072, head_w), (1.828, 0.015, 0.02, head_w)], 18, 6)
    # cyber visor strip
    b.box(0, -0.092, 1.705, 0.155, 0.024, 0.022, 3, head_w)
    # ponytail hair tail on ponytail bone
    if spec.get("ponytail", True):
        p_rings = [
            ((0.0, 0.08, 1.79), b.R(0.036), b.R(0.036), {"ponytail": 0.5, "head": 0.5}),
            ((0.0, 0.125, 1.71), b.R(0.032), b.R(0.032), {"ponytail": 1.0}),
            ((0.0, 0.155, 1.56), b.R(0.022), b.R(0.022), {"ponytail": 1.0}),
            ((0.0, 0.17, 1.45), b.R(0.009), b.R(0.009), {"ponytail": 1.0}),
        ]
        b.mc.loft(p_rings, 12, 6, True, True)
        b.ellip(0, 0.082, 1.785, 0.038, 0.038, 0.014, 3, {"head": 0.6, "ponytail": 0.4}, seg=12, rings_n=4)

    # Cape for knight/ferry/warrior/ferryman
    if spec.get("cape"):
        c_rings = []
        for i in range(8):
            t = i / 7.0
            z = 1.44 - 0.85 * t
            y = 0.15 + 0.09 * math.sin(t * 2.2)
            rx = 0.19 + 0.09 * t
            w = {"chest": 1.0 - t * 0.7, "hips": t * 0.7}
            c_rings.append(((0.0, y, z), b.R(rx), b.R(0.018), w))
        b.mc.loft(c_rings, 16, 0, True, True)

    # ---- Headgear / back gear / permanent weapons per kind ----
    kind = spec["kind"]
    w_r = {"hand_R": 1.0}
    if kind == "sword":
        # Cyber kasa bamboo hat + cyan neon brim ring
        b.cone_hat(1.795, 0.255, 1.91, 0, head_w, rim_mat=3, y_off=0.015)
        # 3 floating mini neon flying swords behind shoulders (chest bone)
        cw = {"chest": 1.0}
        for i, ang in enumerate((-0.42, 0.0, 0.42)):
            cx = math.sin(ang) * 0.28
            cz = 1.62 + math.cos(ang) * 0.06
            cy = 0.20 + abs(ang) * 0.06
            b.box(cx, cy, cz, 0.035, 0.012, 0.34, 3, cw, rot_z=ang)
            b.box(cx, cy + 0.004, cz + 0.17, 0.012, 0.012, 0.06, 2, cw)
        # Build HeroSword via clean helper
        s_mc = MeshCollector()
        s_mc.loft([(Vector((-0.21, -0.03, z)), rx, ry, w_r) for (z, rx, ry) in [(0.79, 0.019, 0.005), (0.04, 0.017, 0.004), (-0.02, 0.0015, 0.001)]], 12, 0, True, True)
        add_wbox(s_mc, (-0.21, -0.03, 0.80), (0.095, 0.034, 0.018), 1, w_r)  # metal guard
        add_wbox(s_mc, (-0.21, -0.03, 0.865), (0.026, 0.024, 0.12), 2, w_r)  # wrapped grip
        s_mc.loft([(Vector((-0.21, -0.03, z)), rx, ry, w_r) for (z, rx, ry) in [(0.94, 0.017, 0.014), (0.98, 0.013, 0.01)]], 10, 3, True, True)
        sword_o = s_mc.build_object("HeroSword", mats)
        sword_o.parent = arm
        m = sword_o.modifiers.new("Armature", "ARMATURE")
        m.object = arm
        # HeroSheath: sleek scabbard on left hip (hips bone)
        sh_mc = MeshCollector()
        add_wbox(sh_mc, (0.22, 0.02, 0.92), (0.045, 0.04, 0.68), 0, {"hips": 1.0})
        add_wbox(sh_mc, (0.22, 0.02, 1.25), (0.052, 0.045, 0.03), 3, {"hips": 1.0})
        add_wbox(sh_mc, (0.22, 0.02, 0.59), (0.05, 0.045, 0.04), 3, {"hips": 1.0})
        sheath_o = sh_mc.build_object("HeroSheath", mats)
        sheath_o.parent = arm
        sheath_o.modifiers.new("Armature", "ARMATURE").object = arm

    elif kind == "mage":
        # Arcane hood with point + floating golden rune halo behind head
        hw = head_w
        hood_r = [
            ((0.0, 0.02, 1.53), b.R(0.098), b.R(0.102), hw),
            ((0.0, 0.015, 1.72), b.R(0.096), b.R(0.105), hw),
            ((0.0, 0.05, 1.84), b.R(0.055), b.R(0.055), hw),
            ((0.0, 0.12, 1.88), b.R(0.015), b.R(0.015), hw),
        ]
        b.mc.loft(hood_r, 20, 0, True, True)
        # halo ring segments (24 segments circle in XZ plane at y=0.15, z=1.75, radius 0.19)
        for i in range(24):
            a0 = 2 * math.pi * i / 24.0
            a1 = 2 * math.pi * (i + 0.72) / 24.0
            am = (a0 + a1) / 2.0
            cx, cz = math.cos(am) * 0.19, 1.76 + math.sin(am) * 0.19
            b.box(cx, 0.155, cz, 0.042, 0.014, 0.016, 4 if i % 3 else 7, hw)
        # permanent Rune Staff in LEFT hand (hand_L bone, x=+0.23)
        b.box(0.235, -0.035, 0.92, 0.028, 0.028, 1.34, 2, {"hand_L": 1.0})  # shaft z 0.25..1.59
        b.box(0.235, -0.035, 0.56, 0.036, 0.036, 0.05, 7, {"hand_L": 1.0})
        b.box(0.235, -0.035, 1.26, 0.04, 0.04, 0.06, 7, {"hand_L": 1.0})
        # crystal head at z=1.70 (bipyramid)
        cr = [
            (1.86, 0.004, 0.004, {"hand_L": 1.0}),
            (1.76, 0.048, 0.048, {"hand_L": 1.0}),
            (1.61, 0.046, 0.046, {"hand_L": 1.0}),
            (1.55, 0.004, 0.004, {"hand_L": 1.0}),
        ]
        b.mc.loft([(b.P(0.235, -0.035, z), b.R(rx), b.R(ry), w) for (z, rx, ry, w) in cr], 6, 4, True, True)
        # glowing cage ring around crystal
        for i in range(8):
            a = 2 * math.pi * i / 8
            b.box(0.235 + math.cos(a) * 0.085, -0.035 + math.sin(a) * 0.085, 1.71, 0.022, 0.022, 0.035, 7, {"hand_L": 1.0})
        # HeroSword when drawn: arcane crystal dagger in right hand
        d_mc = MeshCollector()
        d_mc.loft([(Vector((-0.21, -0.03, z)), rx, ry, w_r) for (z, rx, ry) in [(0.80, 0.022, 0.006), (0.42, 0.018, 0.005), (0.38, 0.001, 0.001)]], 8, 4, True, True)
        add_wbox(d_mc, (-0.21, -0.03, 0.81), (0.08, 0.03, 0.016), 7, w_r)
        add_wbox(d_mc, (-0.21, -0.03, 0.88), (0.024, 0.022, 0.12), 2, w_r)
        sword_o = d_mc.build_object("HeroSword", mats)
        sword_o.parent = arm
        sword_o.modifiers.new("Armature", "ARMATURE").object = arm
        # HeroSheath: arcane grimoire tome at waist
        t_mc = MeshCollector()
        add_wbox(t_mc, (0.19, -0.07, 0.96), (0.045, 0.13, 0.17), 0, {"hips": 1.0})
        add_wbox(t_mc, (0.213, -0.07, 0.96), (0.008, 0.11, 0.15), 3, {"hips": 1.0})
        sheath_o = t_mc.build_object("HeroSheath", mats)
        sheath_o.parent = arm
        sheath_o.modifiers.new("Armature", "ARMATURE").object = arm

    elif kind == "ferry":
        # Wide drooping soul hat + glowing talisman tags + hood drape
        b.cone_hat(1.785, 0.285, 1.90, 0, head_w, rim_mat=3, y_off=0.01)
        for tx in (-0.09, 0.0, 0.09):
            b.box(tx, -0.235, 1.70, 0.036, 0.008, 0.11, 3, head_w)
            b.box(tx, -0.24, 1.76, 0.04, 0.012, 0.015, 7, head_w)
        # back soul lantern hook pole over right shoulder + glowing emerald lantern (chest bone)
        cw = {"chest": 1.0}
        b.box(-0.18, 0.22, 1.48, 0.022, 0.022, 0.72, 2, cw)
        b.box(-0.25, 0.22, 1.82, 0.18, 0.02, 0.022, 2, cw)
        # lantern body hanging from horizontal hook at z=1.82
        b.box(-0.31, 0.22, 1.62, 0.11, 0.11, 0.16, 3, cw)
        b.box(-0.31, 0.22, 1.72, 0.14, 0.14, 0.025, 7, cw)
        b.box(-0.31, 0.22, 1.52, 0.13, 0.13, 0.025, 7, cw)
        # 3 orbiting ghost fire orbs near shoulders
        for (ox, oy, oz) in [(0.32, 0.16, 1.62), (-0.36, -0.05, 1.58), (0.05, 0.26, 1.74)]:
            b.ellip(ox, oy, oz, 0.035, 0.035, 0.045, 3, cw, seg=10, rings_n=6)
        # Permanent Soul Scythe Staff in LEFT hand (hand_L)
        b.box(0.235, -0.035, 1.02, 0.028, 0.028, 1.85, 2, {"hand_L": 1.0})  # pole z 0.10..1.95
        b.box(0.235, -0.035, 1.62, 0.042, 0.042, 0.06, 7, {"hand_L": 1.0})
        # curved spectral blade at top sweeping along +X from 0.22 to 0.78
        blade_pts = [(0.22, 1.95), (0.38, 1.98), (0.56, 1.94), (0.72, 1.84), (0.80, 1.74)]
        bl_rings = []
        for i, (bx, bz) in enumerate(blade_pts):
            w_fac = 1.0 - i / (len(blade_pts) - 1) * 0.9
            bl_rings.append((b.P(bx, -0.035, bz), b.R(0.014), b.R(0.055 * w_fac + 0.006), {"hand_L": 1.0}))
        # blade cross section oriented: wide in Z, thin in Y -> use v_basis along Z
        scythe_clean = [(b.P(bx, -0.035, bz), b.R(0.009), b.R(0.05 * (1 - i / 4.0 * 0.85) + 0.004), {"hand_L": 1.0}) for i, (bx, bz) in enumerate(blade_pts)]
        b.mc.loft(scythe_clean, 10, 3, True, True, u_basis=Vector((0,1,0)), v_basis=Vector((0,0,1)))
        # hanging chain links from scythe head
        for k in range(5):
            b.box(0.32, -0.035, 1.90 - k * 0.042, 0.016, 0.012, 0.03, 7 if k % 2 == 0 else 3, {"hand_L": 1.0})
        # HeroSword drawn: emerald soul saber in right hand
        s_mc = MeshCollector()
        s_mc.loft([(Vector((-0.21, -0.03, z)), rx, ry, w_r) for (z, rx, ry) in [(0.79, 0.022, 0.005), (0.06, 0.018, 0.004), (0.0, 0.002, 0.001)]], 12, 4, True, True)
        add_wbox(s_mc, (-0.21, -0.03, 0.80), (0.085, 0.03, 0.02), 7, w_r)
        add_wbox(s_mc, (-0.21, -0.03, 0.87), (0.026, 0.024, 0.12), 2, w_r)
        sword_o = s_mc.build_object("HeroSword", mats)
        sword_o.parent = arm
        sword_o.modifiers.new("Armature", "ARMATURE").object = arm
        # HeroSheath: soul gourd (two spheres) at waist
        g_mc = MeshCollector()
        add_gourd(g_mc, (0.19, -0.09, 0.97), b.s, 7, 3)
        sheath_o = g_mc.build_object("HeroSheath", mats)
        sheath_o.parent = arm
        sheath_o.modifiers.new("Armature", "ARMATURE").object = arm

    elif kind == "warrior":
        # Oni cyber kabuto helmet + crescent gold crest + menpo face mask + back thrusters + sode armor
        b.loft_z(0, 0.01, [(1.70, 0.096, 0.104, head_w), (1.77, 0.098, 0.106, head_w), (1.815, 0.055, 0.065, head_w)], 20, 2)
        # crescent crest
        b.box(0, -0.105, 1.825, 0.16, 0.018, 0.022, 7, head_w)
        b.box(0.075, -0.105, 1.865, 0.018, 0.018, 0.10, 7, head_w)
        b.box(-0.075, -0.105, 1.865, 0.018, 0.018, 0.10, 7, head_w)
        # menpo iron mask with glowing vent teeth
        b.box(0, -0.092, 1.60, 0.135, 0.045, 0.075, 2, head_w)
        for k in range(4):
            b.box(-0.036 + k * 0.024, -0.116, 1.60, 0.01, 0.006, 0.045, 3, head_w)
        # extra sode shoulder plates
        for sgn in (1, -1):
            for i in range(3):
                b.box(sgn * 0.235, 0.0, 1.44 - i * 0.042, 0.19, 0.21, 0.022, 0, {"chest": 0.55, "upper_arm_L" if sgn > 0 else "upper_arm_R": 0.45})
        # back twin thruster vents
        for tx in (-0.10, 0.10):
            b.ellip(tx, 0.165, 1.31, 0.045, 0.045, 0.15, 2, {"chest": 1.0}, seg=12, rings_n=6)
            b.box(tx, 0.205, 1.28, 0.04, 0.012, 0.18, 3, {"chest": 1.0})
        # HeroSword: heated odachi broad long blade
        o_mc = MeshCollector()
        # curved blade center line from (-0.21, -0.03, 0.80) to (-0.26, -0.03, -0.12)
        pts = [(0.80, -0.21, 0.028), (0.3, -0.222, 0.027), (-0.06, -0.245, 0.024), (-0.13, -0.26, 0.003)]
        o_mc.loft([(Vector((cx, -0.03, z)), w, 0.007, w_r) for (z, cx, w) in pts], 10, 3, True, True)
        add_wbox(o_mc, (-0.21, -0.03, 0.805), (0.105, 0.05, 0.018), 7, w_r)
        add_wbox(o_mc, (-0.21, -0.03, 0.89), (0.032, 0.03, 0.16), 0, w_r)
        sword_o = o_mc.build_object("HeroSword", mats)
        sword_o.parent = arm
        sword_o.modifiers.new("Armature", "ARMATURE").object = arm
        # HeroSheath: thick scabbard
        sh_mc = MeshCollector()
        add_wbox(sh_mc, (0.235, 0.03, 0.90), (0.058, 0.05, 0.78), 0, {"hips": 1.0})
        add_wbox(sh_mc, (0.235, 0.03, 1.27), (0.066, 0.056, 0.035), 7, {"hips": 1.0})
        sheath_o = sh_mc.build_object("HeroSheath", mats)
        sheath_o.parent = arm
        sheath_o.modifiers.new("Armature", "ARMATURE").object = arm

    elif kind in ("knight", "reaver", "warden", "golem"):
        # Bosses & golem: headgear/shoulders baked into `b` before finish
        if kind == "knight":
            # greathelm pointed visor with cross neon slit + cathedral crown horns + cape
            b.loft_z(0, 0, [(1.53, 0.098, 0.105, head_w), (1.74, 0.104, 0.112, head_w), (1.87, 0.025, 0.025, head_w)], 16, 2)
            b.box(0, -0.112, 1.70, 0.022, 0.012, 0.13, 3, head_w)
            b.box(0, -0.112, 1.72, 0.11, 0.012, 0.018, 3, head_w)
            for sgn in (1, -1):
                b.box(sgn * 0.24, 0.0, 1.49, 0.20, 0.24, 0.12, 0, {"chest": 0.7, "upper_arm_L" if sgn > 0 else "upper_arm_R": 0.3})
                b.box(sgn * 0.24, -0.12, 1.49, 0.04, 0.012, 0.10, 7, {"chest": 0.7, "upper_arm_L" if sgn > 0 else "upper_arm_R": 0.3})
            # massive greatsword in right hand (visible inside `b`)
            bw = {"hand_R": 1.0}
            b.mc.loft([(Vector((-0.21, -0.03, z)), rx, ry, bw) for (z, rx, ry) in [(0.78, 0.042, 0.01), (0.0, 0.036, 0.008), (-0.12, 0.003, 0.003)]], 12, 3, True, True)
            b.box(-0.21, -0.03, 0.79, 0.24, 0.05, 0.03, 7, bw)
            b.box(-0.21, -0.03, 0.90, 0.038, 0.034, 0.22, 2, bw)
        elif kind == "reaver":
            # oni horns + crimson mono visor + spiked pauldrons + twin red blades in BOTH hands
            b.loft_z(0, 0, [(1.56, 0.09, 0.095, head_w), (1.76, 0.092, 0.098, head_w)], 16, 6)
            b.box(0, -0.095, 1.70, 0.17, 0.02, 0.032, 3, head_w)
            for sgn in (1, -1):
                hw = head_w
                horn = [((sgn * 0.065, -0.04, 1.76), 0.03, 0.03, hw), ((sgn * 0.10, -0.03, 1.90), 0.022, 0.022, hw), ((sgn * 0.135, -0.02, 2.00), 0.004, 0.004, hw)]
                b.mc.loft([(b.P(x, y, z), b.R(rx), b.R(ry), w) for ((x, y, z), rx, ry, w) in horn], 10, 3, True, True)
                b.box(sgn * 0.235, 0, 1.46, 0.20, 0.22, 0.08, 0, {"chest": 0.6, "upper_arm_L" if sgn > 0 else "upper_arm_R": 0.4})
                # twin crimson neon katanas inside `b` for both hands
                tx = -0.21 if sgn < 0 else 0.21
                tb = "hand_R" if sgn < 0 else "hand_L"
                bw = {tb: 1.0}
                b.mc.loft([(Vector((tx, -0.03, z)), w, 0.005, bw) for (z, w) in [(0.79, 0.019), (0.05, 0.017), (-0.04, 0.002)]], 10, 3, True, True)
                b.box(tx, -0.03, 0.80, 0.09, 0.032, 0.02, 7, bw)
                b.box(tx, -0.03, 0.88, 0.028, 0.025, 0.14, 0, bw)
        elif kind == "warden":
            # tall wide-brim witch/ferryman hat + giant emerald scythe + huge back soul lantern + floating skull-orbs
            b.cone_hat(1.77, 0.33, 2.06, 0, head_w, rim_mat=3, y_off=0.02)
            cw = {"chest": 1.0}
            b.box(-0.22, 0.22, 1.55, 0.03, 0.03, 1.1, 2, cw)
            b.box(-0.34, 0.22, 2.08, 0.28, 0.03, 0.03, 2, cw)
            b.box(-0.45, 0.22, 1.80, 0.18, 0.18, 0.28, 3, cw)
            b.box(-0.45, 0.22, 1.96, 0.22, 0.22, 0.04, 7, cw)
            for i in range(5):
                a = i * 2 * math.pi / 5
                b.ellip(math.cos(a) * 0.42, math.sin(a) * 0.32 + 0.08, 1.56, 0.048, 0.048, 0.058, 3, cw, seg=10, rings_n=6)
            # giant scythe in right hand `hand_R`
            bw = {"hand_R": 1.0}
            b.box(-0.21, -0.03, 1.10, 0.034, 0.034, 2.05, 2, bw)
            blade_pts = [(-0.20, 2.12), (-0.38, 2.16), (-0.62, 2.10), (-0.86, 1.96), (-1.0, 1.82)]
            scythe_clean = [(Vector((bx, -0.03, bz)), 0.012, 0.075 * (1 - i / 4.0 * 0.88) + 0.005, bw) for i, (bx, bz) in enumerate(blade_pts)]
            b.mc.loft(scythe_clean, 10, 3, True, True, u_basis=Vector((0,1,0)), v_basis=Vector((0,0,1)))
        elif kind == "golem":
            # angular mech golem helmet + glowing eye + core + oversized heavy fists
            b.box(0, 0, 1.67, 0.20, 0.21, 0.20, 0, head_w)
            b.box(0, -0.108, 1.69, 0.15, 0.014, 0.032, 3, head_w)
            b.box(0, -0.135, 1.28, 0.09, 0.02, 0.09, 3, {"chest": 1.0})
            for sgn, hb in ((1, "hand_L"), (-1, "hand_R")):
                b.box(sgn * 0.22, -0.02, 0.86, 0.16, 0.17, 0.19, 2, {hb: 1.0})
                b.box(sgn * 0.22, -0.105, 0.86, 0.12, 0.012, 0.04, 3, {hb: 1.0})

    hero_o = b.finish("Hero", arm)
    if kind in ("knight", "reaver", "warden", "golem"):
        # ensure no HeroSword/HeroSheath needed; export whole character meshes
        meshes = [o for o in arm.children if o.type == "MESH"]
    else:
        meshes = [o for o in arm.children if o.type == "MESH"]

    # fix weights for limb calls created above: all verts already have weights via collector
    anims = build_humanoid_anims(style if kind not in ("knight", "reaver", "warden", "golem") else ("warrior" if kind != "mage" else "mage"))
    if kind in ("mage", "ferry"):
        pass  # uses caster Attack1..3
    # hero.gd Kick3/Attack3 etc exist. For bosses/enemies create `Attack`, `Charge` aliases expected by enemy.gd
    if kind in ("knight", "reaver", "warden", "golem"):
        anims["Attack"] = anims.get("Attack1", anims["Attack3"])
        anims["Charge"] = anims["Run"]
    bake_actions(arm, meshes, anims)
    out_path = os.path.join(OUT_DIR, spec["file"])
    export_glb(arm, out_path)
    print("EXPORTED", out_path, os.path.getsize(out_path))


def add_wbox(mc, center, size, mat, w):
    cx, cy, cz = center
    sx, sy, sz = size
    corners = []
    for dz in (-1, 1):
        for dy in (-1, 1):
            for dx in (-1, 1):
                corners.append(Vector((cx + dx * sx * 0.5, cy + dy * sy * 0.5, cz + dz * sz * 0.5)))
    mc.flat_ids.update(range(len(mc.faces), len(mc.faces) + 6))
    ids = [mc.add_vert(p, w) for p in corners]
    for q in [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]:
        mc.add_face(tuple(ids[i] for i in q), mat)


def add_gourd(mc, center, s, gold_mat, neon_mat):
    cx, cy, cz = center
    w = {"hips": 1.0}
    for (dz, rx, rz, mat) in [(0.0, 0.045, 0.048, gold_mat), (0.065, 0.032, 0.034, gold_mat), (0.03, 0.046, 0.012, neon_mat)]:
        rings = []
        for i in range(9):
            phi = math.pi * i / 8
            rings.append((Vector((cx, cy, cz + dz + math.cos(phi) * rz)), max(0.002, math.sin(phi) * rx), max(0.002, math.sin(phi) * rx), w))
        mc.loft(rings, 12, mat, True, True)


HEROES = [
    {
        "file": "cyber_sword.glb", "kind": "sword", "style": "sword", "scale": 1.0, "bulk": 1.0, "cyber_arm_R": True, "ponytail": True,
        "primary": (0.06, 0.09, 0.14), "under": (0.10, 0.13, 0.19), "metal": (0.30, 0.38, 0.48),
        "accent": (0.12, 1.0, 0.85), "accent2": (0.22, 0.58, 1.0), "gold": (0.45, 0.62, 0.72),
    },
    {
        "file": "cyber_mage.glb", "kind": "mage", "style": "mage", "scale": 1.0, "bulk": 0.98, "cyber_arm_R": False, "ponytail": False,
        "primary": (0.15, 0.07, 0.28), "under": (0.09, 0.07, 0.15), "metal": (0.34, 0.28, 0.45),
        "accent": (0.74, 0.28, 1.0), "accent2": (0.30, 0.92, 1.0), "gold": (0.62, 0.45, 0.20), "skin": (0.82, 0.66, 0.56),
    },
    {
        "file": "cyber_ferry.glb", "kind": "ferry", "style": "ferry", "scale": 1.0, "bulk": 1.0, "cyber_arm_R": False, "ponytail": False,
        "primary": (0.04, 0.13, 0.12), "under": (0.06, 0.10, 0.11), "metal": (0.25, 0.31, 0.29),
        "accent": (0.20, 1.0, 0.55), "accent2": (0.48, 1.0, 0.88), "gold": (0.42, 0.33, 0.19), "skin": (0.76, 0.72, 0.66),
        "cape": True,
    },
    {
        "file": "cyber_warrior.glb", "kind": "warrior", "style": "warrior", "scale": 1.02, "bulk": 1.08, "cyber_arm_R": True, "ponytail": True,
        "primary": (0.26, 0.04, 0.06), "under": (0.09, 0.05, 0.07), "metal": (0.28, 0.27, 0.32),
        "accent": (1.0, 0.28, 0.04), "accent2": (1.0, 0.62, 0.12), "gold": (0.68, 0.46, 0.16),
    },
]

BOSSES = [
    {
        "file": "boss_knight_rig.glb", "kind": "knight", "style": "knight", "scale": 1.42, "bulk": 1.16, "ponytail": False, "cape": True,
        "primary": (0.17, 0.18, 0.24), "under": (0.08, 0.08, 0.12), "metal": (0.42, 0.44, 0.52),
        "accent": (1.0, 0.14, 0.20), "accent2": (1.0, 0.62, 0.18), "gold": (0.66, 0.48, 0.18),
    },
    {
        "file": "boss_reaver_rig.glb", "kind": "reaver", "style": "reaver", "scale": 1.28, "bulk": 1.06, "ponytail": True, "cape": True,
        "primary": (0.22, 0.03, 0.05), "under": (0.08, 0.03, 0.05), "metal": (0.24, 0.22, 0.28),
        "accent": (1.0, 0.08, 0.12), "accent2": (1.0, 0.36, 0.10), "gold": (0.45, 0.30, 0.22),
    },
    {
        "file": "boss_warden_rig.glb", "kind": "warden", "style": "warden", "scale": 1.32, "bulk": 1.04, "ponytail": False, "cape": True,
        "primary": (0.04, 0.11, 0.10), "under": (0.05, 0.08, 0.09), "metal": (0.22, 0.28, 0.27),
        "accent": (0.18, 1.0, 0.48), "accent2": (0.36, 0.95, 0.85), "gold": (0.38, 0.32, 0.2),
    },
    {
        "file": "enemy_golem_rig.glb", "kind": "golem", "style": "golem", "scale": 1.18, "bulk": 1.26, "ponytail": False, "cape": False,
        "primary": (0.16, 0.18, 0.22), "under": (0.10, 0.11, 0.14), "metal": (0.32, 0.34, 0.38),
        "accent": (0.20, 0.88, 1.0), "accent2": (0.25, 0.95, 1.0), "gold": (0.40, 0.38, 0.34),
    },
]

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["heroes"]
part = argv[0] if argv else "heroes"
lst = HEROES if part == "heroes" else BOSSES
only = set(k for k in os.environ.get("ONLY_KINDS", "").split(",") if k)
for spec in lst:
    if only and spec["kind"] not in only:
        continue
    build_character(spec)
print("BATCH DONE", part)

