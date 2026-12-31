# -*- coding: utf-8 -*-
"""Shared rig, smooth lofted mesh builder, and humanoid animation baker for cyber-wuxia classes & bosses.
Blender coordinates: Z up, character faces -Y, left side is +X (matches imported hero_ml.glb armature).
"""
import bpy
import bmesh
import math
from mathutils import Vector, Matrix, Quaternion

FPS = 30
X_AXIS = Vector((1, 0, 0))
Y_AXIS = Vector((0, 1, 0))
Z_AXIS = Vector((0, 0, 1))

BONE_ORDER = [
    "root", "hips", "spine", "chest", "neck", "head", "ponytail", "cape",
    "upper_arm_L", "forearm_L", "hand_L", "upper_arm_R", "forearm_R", "hand_R",
    "thigh_L", "shin_L", "foot_L", "thigh_R", "shin_R", "foot_R",
]


def q_axis(axis, deg):
    return Quaternion(axis, math.radians(deg))


def smoothstep(e0, e1, x):
    if abs(e1 - e0) < 1e-6:
        return 1.0 if x >= e1 else 0.0
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def make_material(name, rgb, metallic=0.0, rough=0.65, emit_rgb=None, emit_strength=0.0):
    m = bpy.data.materials.get(name)
    if m is not None:
        bpy.data.materials.remove(m)
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough
    if emit_rgb is not None and emit_strength > 0:
        bsdf.inputs["Emission Color"].default_value = (emit_rgb[0], emit_rgb[1], emit_rgb[2], 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_strength
    m.diffuse_color = (rgb[0], rgb[1], rgb[2], 1.0)
    return m


class MeshCollector:
    """Collects vertices, quad/tri faces, per-face material index, and per-vertex weight dict."""

    def __init__(self):
        self.verts = []
        self.faces = []
        self.fmat = []
        self.weights = []
        self.flat_ids = set()

    def _w(self, w):
        tot = sum(w.values())
        return {k: v / tot for k, v in w.items() if v > 0.002} if tot > 0 else {"hips": 1.0}

    def add_vert(self, co, w):
        self.verts.append((float(co[0]), float(co[1]), float(co[2])))
        self.weights.append(self._w(w))
        return len(self.verts) - 1

    def add_face(self, idxs, mat):
        self.faces.append(tuple(idxs))
        self.fmat.append(mat)

    def loft(self, rings, seg, mat, cap_start=True, cap_end=True, u_basis=None, v_basis=None):
        """rings: list of (center_tuple, rx, ry, weight_dict). Cross-section in local XY (u_basis, v_basis) or global XY plane."""
        start = len(self.verts)
        n = len(rings)
        for ri, (c, rx, ry, w) in enumerate(rings):
            c = Vector(c)
            if u_basis is None:
                ub, vb = Vector((1, 0, 0)), Vector((0, 1, 0))
            else:
                ub, vb = u_basis, v_basis
            for j in range(seg):
                a = 2.0 * math.pi * j / seg
                co = c + ub * (math.cos(a) * rx) + vb * (math.sin(a) * ry)
                self.add_vert(co, w)
        for ri in range(n - 1):
            r0 = start + ri * seg
            r1 = start + (ri + 1) * seg
            for j in range(seg):
                j2 = (j + 1) % seg
                self.add_face((r0 + j, r0 + j2, r1 + j2, r1 + j), mat)
        if cap_start:
            ci = self.add_vert(Vector(rings[0][0]), rings[0][3])
            for j in range(seg):
                self.add_face((ci, start + (j + 1) % seg, start + j), mat)
        if cap_end:
            last = start + (n - 1) * seg
            ci = self.add_vert(Vector(rings[-1][0]), rings[-1][3])
            for j in range(seg):
                self.add_face((ci, last + j, last + (j + 1) % seg), mat)

    def ellipsoid(self, center, rx, ry, rz, mat, weight, seg=16, rings_n=10):
        rings = []
        c = Vector(center)
        for i in range(rings_n + 1):
            phi = math.pi * (i / rings_n)
            z = c.z - math.cos(phi) * rz  # top phi=0 -> +rz? cos(0)=1 so z = c.z - rz is bottom; invert:
            z = c.z + math.cos(phi) * rz
            s = math.sin(phi)
            rings.append(((c.x, c.y, z), max(0.001, rx * s), max(0.001, ry * s), weight))
        self.loft(rings, seg, mat, True, True)

    def box(self, center, sx, sy, sz, mat, weight, rot_z=0.0):
        cx, cy, cz = center
        cz = Vector((cx, cy, cz))
        corners = []
        for dz in (-1, 1):
            for dy in (-1, 1):
                for dx in (-1, 1):
                    p = Vector((dx * sx * 0.5, dy * sy * 0.5, dz * sz * 0.5))
                    if rot_z != 0:
                        p = Matrix.Rotation(rot_z, 3, "Z") @ p
                    corners.append(cz + p)
        # idx: bit2=dz(1=top), bit1=dy, bit0=dx
        self.flat_ids.update(range(len(self.faces), len(self.faces) + 6))
        ids = [self.add_vert(p, weight) for p in corners]
        quads = [
            (0, 2, 3, 1),  # bottom
            (4, 5, 7, 6),  # top
            (0, 1, 5, 4),  # -y
            (2, 6, 7, 3),  # +y
            (0, 4, 6, 2),  # -x
            (1, 3, 7, 5),  # +x
        ]
        for q in quads:
            self.add_face(tuple(ids[i] for i in q), mat)

    def build_object(self, name, materials):
        mesh = bpy.data.meshes.new(name + "Mesh")
        mesh.from_pydata(self.verts, [], self.faces)
        mesh.update()
        for m in materials:
            mesh.materials.append(m)
        for i, poly in enumerate(mesh.polygons):
            poly.material_index = self.fmat[i]
            poly.use_smooth = (i not in self.flat_ids)
        # auto smooth normals via weighted normal? keep smooth shading only; boxes have small faces so shade smooth fine on organic, set sharp edges by angle
        o = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(o)
        vgs = {}
        for bn in BONE_ORDER:
            vgs[bn] = o.vertex_groups.new(name=bn)
        for vi, wd in enumerate(self.weights):
            for bn, w in wd.items():
                if bn in vgs:
                    vgs[bn].add([vi], float(w), "REPLACE")
        return o


def load_clean_armature(src_glb, model_scale=1.0):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    bpy.ops.import_scene.gltf(filepath=src_glb)
    arm = None
    for o in list(bpy.data.objects):
        if o.type == "ARMATURE":
            arm = o
        elif o.type == "MESH" or o.type == "EMPTY":
            bpy.data.objects.remove(o, do_unlink=True)
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act)
    # apply scale to armature rest bones cleanly by transforming bone positions via edit_bones
    if model_scale != 1.0:
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode="EDIT")
        for eb in arm.data.edit_bones:
            eb.head = Vector((eb.head.x * model_scale, eb.head.y * model_scale, eb.head.z * model_scale))
            eb.tail = Vector((eb.tail.x * model_scale, eb.tail.y * model_scale, eb.tail.z * model_scale))
        bpy.ops.object.mode_set(mode="OBJECT")
    arm.name = "HeroRig"
    return arm


def assign_skin(o, arm, extra_objs=None):
    o.parent = arm
    mod = o.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    targets = [o] + (extra_objs or [])
    for t in targets:
        if t == o:
            continue
        t.parent = arm
        # ensure same vertex groups exist and weights already set by collector
        tm = t.modifiers.new("Armature", "ARMATURE")
        tm.object = arm


def make_hero_sword_object(arm, parts_builder, mat_name_or_list):
    """Builds a HeroSword mesh object (skinned mostly to hand_R) so hero.gd visibility toggling and trail hooks work."""
    o = parts_builder.build_object("HeroSword", mat_name_or_list)
    # keep only hand_R / hand_L weights non-zero for sword vertices
    for vg in o.vertex_groups:
        pass
    o.parent = arm
    m = o.modifiers.new("Armature", "ARMATURE")
    m.object = arm
    return o


# ---------------------------------------------------------------------------
# Humanoid martial-arts / caster keyframe animation baker
# Angles in degrees; world axes at rest: +X = forward pitch (for spine), -X = limb swing forward.
# ---------------------------------------------------------------------------

def build_humanoid_anims(style="sword"):
    """style: 'sword', 'mage', 'ferry', 'warrior', 'knight', 'reaver', 'warden', 'golem' -> dict of clip specs."""
    anims = {}

    # IDLE (2.2s loop) subtle breathing & weight sway
    idle_keys = {}
    for f, br, sway in [(1, 0, 0), (18, 1.8, 1.2), (34, 0, 0), (50, 1.6, -1.2), (66, 0, 0)]:
        e = {
            "hips": [(Z_AXIS, sway * 2.0)],
            "spine": [(X_AXIS, br)],
            "chest": [(X_AXIS, br * 0.7), (Z_AXIS, -sway * 1.5)],
            "head": [(X_AXIS, -br * 0.6)],
            "upper_arm_L": [(X_AXIS, -18), (Z_AXIS, -6)],
            "forearm_L": [(X_AXIS, -38)],
            "upper_arm_R": [(X_AXIS, -20), (Z_AXIS, 6)],
            "forearm_R": [(X_AXIS, -42)],
            "thigh_L": [(Z_AXIS, 4)], "thigh_R": [(Z_AXIS, -4)],
        }
        if style in ("mage", "ferry"):
            e["upper_arm_L"] = [(X_AXIS, -14), (Z_AXIS, -10)]
            e["forearm_L"] = [(X_AXIS, -34)]
            e["upper_arm_R"] = [(X_AXIS, -14), (Z_AXIS, 12)]
            e["forearm_R"] = [(X_AXIS, -30)]
        idle_keys[f] = e
    anims["Idle"] = {"keys": idle_keys, "loop": True, "floor_default": 0.0}

    # WALK 1.04s loop — stride ~1.45m natural -> natural speed ~1.45 m/s
    walk_keys = {}
    for f in (1, 8, 16, 24, 32):
        ph = (f - 1) / 32.0 * 2.0 * math.pi
        sL = math.sin(ph)
        cL = math.cos(ph)
        walk_keys[f] = {
            "hips": [(Y_AXIS, 3.5 * sL), (Z_AXIS, 6.0 * sL)],
            "chest": [(Y_AXIS, -3.0 * sL), (Z_AXIS, -5.0 * sL)],
            "thigh_L": [(X_AXIS, -27.0 * sL)],
            "shin_L": [(X_AXIS, max(4.0, 34.0 * (0.5 - 0.5 * math.cos(ph - 0.7))))],
            "foot_L": [(X_AXIS, -8.0 * sL)],
            "thigh_R": [(X_AXIS, 27.0 * sL)],
            "shin_R": [(X_AXIS, max(4.0, 34.0 * (0.5 - 0.5 * math.cos(ph + math.pi - 0.7))))],
            "foot_R": [(X_AXIS, 8.0 * sL)],
            "upper_arm_L": [(X_AXIS, 20.0 * sL - 10), (Z_AXIS, -5)],
            "forearm_L": [(X_AXIS, -26.0 - 8.0 * max(0, -sL))],
            "upper_arm_R": [(X_AXIS, -20.0 * sL - 12), (Z_AXIS, 5)],
            "forearm_R": [(X_AXIS, -30.0 - 8.0 * max(0, sL))],
            "root": (0, 0, 0.024 * abs(cL)),
        }
    anims["Walk"] = {"keys": walk_keys, "loop": True, "floor_default": 0.0}

    # RUN 0.68s loop — strong forward lean, high knee drive, arm pump; stride ~2.85m -> ~4.2 m/s at scale 1
    run_keys = {}
    for f in (1, 6, 11, 16, 21):
        ph = (f - 1) / 21.0 * 2.0 * math.pi
        sL = math.sin(ph)
        cL = math.cos(ph)
        run_keys[f] = {
            "spine": [(X_AXIS, 11.0)],
            "chest": [(X_AXIS, 9.0), (Z_AXIS, -11.0 * sL)],
            "head": [(X_AXIS, -14.0)],
            "hips": [(Y_AXIS, 6.0 * sL), (Z_AXIS, 12.0 * sL)],
            "thigh_L": [(X_AXIS, -48.0 * sL - 6)],
            "shin_L": [(X_AXIS, 22.0 + 52.0 * max(0.0, math.cos(ph + 0.5)))],
            "foot_L": [(X_AXIS, 12.0 * sL - 6)],
            "thigh_R": [(X_AXIS, 48.0 * sL - 6)],
            "shin_R": [(X_AXIS, 22.0 + 52.0 * max(0.0, math.cos(ph + math.pi + 0.5)))],
            "foot_R": [(X_AXIS, -12.0 * sL - 6)],
            "upper_arm_L": [(X_AXIS, 36.0 * sL - 24), (Z_AXIS, -6)],
            "forearm_L": [(X_AXIS, -88.0)],
            "upper_arm_R": [(X_AXIS, -36.0 * sL - 26), (Z_AXIS, 6)],
            "forearm_R": [(X_AXIS, -88.0)],
            "root": (0, 0, 0.04 * abs(cL)),
        }
    anims["Run"] = {"keys": run_keys, "loop": True, "floor_default": 0.0}

    # Meditate
    med_keys = {}
    for f in (1, 33):
        med_keys[f] = {
            "thigh_L": [(X_AXIS, -78), (Z_AXIS, 45)], "shin_L": [(X_AXIS, 95)],
            "thigh_R": [(X_AXIS, -78), (Z_AXIS, -45)], "shin_R": [(X_AXIS, 95)],
            "upper_arm_L": [(X_AXIS, -20), (Z_AXIS, 14)], "forearm_L": [(X_AXIS, -65)],
            "upper_arm_R": [(X_AXIS, -20), (Z_AXIS, -14)], "forearm_R": [(X_AXIS, -65)],
            "spine": [(X_AXIS, 5)], "head": [(X_AXIS, 8)],
        }
    anims["Meditate"] = {"keys": med_keys, "loop": True, "floor_default": 0.0, "floors": {1: 0.0, 33: 0.0}}

    # Hit reaction (0.36s)
    anims["Hit"] = {"keys": {
        1: {"chest": [(X_AXIS, 4)], "upper_arm_L": [(X_AXIS, -20)], "upper_arm_R": [(X_AXIS, -20)], "forearm_L": [(X_AXIS, -40)], "forearm_R": [(X_AXIS, -40)]},
        4: {"chest": [(X_AXIS, -22)], "spine": [(X_AXIS, -10)], "head": [(X_AXIS, -18)], "upper_arm_L": [(X_AXIS, -45), (Z_AXIS, 22)], "upper_arm_R": [(X_AXIS, -38), (Z_AXIS, -22)], "forearm_L": [(X_AXIS, -35)], "forearm_R": [(X_AXIS, -30)], "root": (0, 0.06, 0)},
        11: idle_keys[1],
    }, "loop": False, "floor_default": 0.0}

    # Death: stagger back then fall onto back/side flat on floor (total ~1.0s, root foff handles floor)
    anims["Death"] = {"keys": {
        1: idle_keys[1],
        6: {"chest": [(X_AXIS, -28)], "head": [(X_AXIS, -20)], "upper_arm_L": [(X_AXIS, -40), (Z_AXIS, 30)], "upper_arm_R": [(X_AXIS, -30), (Z_AXIS, -28)], "forearm_L": [(X_AXIS, -20)], "forearm_R": [(X_AXIS, -20)]},
        14: {"hips": [(X_AXIS, -20)], "chest": [(X_AXIS, -35)], "thigh_L": [(X_AXIS, -20)], "thigh_R": [(X_AXIS, -10)], "shin_L": [(X_AXIS, 35)], "shin_R": [(X_AXIS, 25)], "upper_arm_L": [(X_AXIS, -20), (Z_AXIS, 40)], "upper_arm_R": [(X_AXIS, -10), (Z_AXIS, -45)], "root": (0, 0.12, -0.18)},
        24: {"hips": [(X_AXIS, -86), (Z_AXIS, 12)], "spine": [(X_AXIS, -8)], "chest": [(X_AXIS, -12)], "thigh_L": [(Z_AXIS, 14)], "thigh_R": [(Z_AXIS, -12)], "upper_arm_L": [(Z_AXIS, 55)], "upper_arm_R": [(Z_AXIS, -55)], "root": (0, 0.3, -0.76)},
        30: {"hips": [(X_AXIS, -88), (Z_AXIS, 12)], "spine": [(X_AXIS, -6)], "thigh_L": [(Z_AXIS, 16)], "thigh_R": [(Z_AXIS, -14)], "upper_arm_L": [(Z_AXIS, 58)], "upper_arm_R": [(Z_AXIS, -52)], "root": (0, 0.32, -0.80)},
    }, "loop": False, "floor_default": 0.0, "floors": {1: 0.0, 6: 0.0, 14: 0.0, 24: 0.07, 30: 0.07}}

    # Dash / Roll
    anims["Dash"] = {"keys": {
        1: idle_keys[1],
        4: {"spine": [(X_AXIS, 24)], "chest": [(X_AXIS, 18)], "head": [(X_AXIS, -22)], "thigh_L": [(X_AXIS, -65)], "shin_L": [(X_AXIS, 75)], "thigh_R": [(X_AXIS, 30)], "shin_R": [(X_AXIS, 55)], "upper_arm_L": [(X_AXIS, 35)], "upper_arm_R": [(X_AXIS, -55)], "forearm_R": [(X_AXIS, -60)], "root": (0, -0.12, -0.22)},
        8: {"spine": [(X_AXIS, 24)], "chest": [(X_AXIS, 18)], "head": [(X_AXIS, -22)], "thigh_R": [(X_AXIS, -55)], "shin_R": [(X_AXIS, 65)], "thigh_L": [(X_AXIS, 28)], "shin_L": [(X_AXIS, 45)], "upper_arm_L": [(X_AXIS, -45)], "upper_arm_R": [(X_AXIS, 25)], "root": (0, -0.05, -0.15)},
        12: idle_keys[1],
    }, "loop": False, "floor_default": 0.0}

    if style in ("mage", "ferry"):
        # Staff/wand spellcaster basic attacks: right hand channel bolt with clear windup -> thrust -> recovery
        # Attack1: palm push bolt (0.90s, peak at ~0.46s)
        anims["Attack1"] = {"keys": {
            1: idle_keys[1],
            11: {"chest": [(Z_AXIS, -28), (X_AXIS, -6)], "head": [(Z_AXIS, 16)], "upper_arm_R": [(X_AXIS, -20), (Z_AXIS, 34)], "forearm_R": [(X_AXIS, -95)], "upper_arm_L": [(X_AXIS, -30), (Z_AXIS, -12)], "forearm_L": [(X_AXIS, -45)]},
            16: {"chest": [(Z_AXIS, 24), (X_AXIS, 8)], "head": [(Z_AXIS, -12)], "upper_arm_R": [(X_AXIS, -86)], "forearm_R": [(X_AXIS, -8)], "hand_R": [(X_AXIS, -12)], "upper_arm_L": [(X_AXIS, 10)], "forearm_L": [(X_AXIS, -20)], "thigh_L": [(X_AXIS, -20)], "shin_L": [(X_AXIS, 18)], "root": (0, -0.08, -0.05)},
            20: {"chest": [(Z_AXIS, 20), (X_AXIS, 8)], "upper_arm_R": [(X_AXIS, -82)], "forearm_R": [(X_AXIS, -12)], "upper_arm_L": [(X_AXIS, 8)], "thigh_L": [(X_AXIS, -18)], "shin_L": [(X_AXIS, 16)], "root": (0, -0.08, -0.05)},
            27: idle_keys[1],
        }, "loop": False, "floor_default": 0.0}
        anims["Attack2"] = {"keys": {
            1: idle_keys[1],
            11: {"chest": [(Z_AXIS, 26), (X_AXIS, 4)], "head": [(Z_AXIS, -14)], "upper_arm_R": [(X_AXIS, -55), (Z_AXIS, -35)], "forearm_R": [(X_AXIS, -60)], "upper_arm_L": [(X_AXIS, -40), (Z_AXIS, -20)], "forearm_L": [(X_AXIS, -40)]},
            17: {"chest": [(Z_AXIS, -28), (X_AXIS, 6)], "upper_arm_R": [(X_AXIS, -80), (Z_AXIS, 25)], "forearm_R": [(X_AXIS, -12)], "upper_arm_L": [(X_AXIS, 14)], "thigh_R": [(X_AXIS, -22)], "shin_R": [(X_AXIS, 20)], "root": (0, -0.1, -0.06)},
            22: {"chest": [(Z_AXIS, -22), (X_AXIS, 6)], "upper_arm_R": [(X_AXIS, -75), (Z_AXIS, 20)], "forearm_R": [(X_AXIS, -18)], "upper_arm_L": [(X_AXIS, 12)], "root": (0, -0.1, -0.06)},
            29: idle_keys[1],
        }, "loop": False, "floor_default": 0.0}
        anims["Attack3"] = {"keys": {
            1: idle_keys[1],
            14: {"hips": [(Z_AXIS, -30)], "chest": [(Z_AXIS, -35), (X_AXIS, -8)], "upper_arm_R": [(X_AXIS, -35), (Z_AXIS, 55)], "forearm_R": [(X_AXIS, -70)], "upper_arm_L": [(X_AXIS, -55), (Z_AXIS, -25)], "forearm_L": [(X_AXIS, -60)]},
            21: {"hips": [(Z_AXIS, 34)], "chest": [(Z_AXIS, 34), (X_AXIS, 10)], "upper_arm_R": [(X_AXIS, -85), (Z_AXIS, -12)], "forearm_R": [(X_AXIS, -10)], "upper_arm_L": [(X_AXIS, -50)], "forearm_L": [(X_AXIS, -30)], "thigh_L": [(X_AXIS, -30)], "shin_L": [(X_AXIS, 28)], "root": (0, -0.16, -0.12)},
            27: {"hips": [(Z_AXIS, 28)], "chest": [(Z_AXIS, 28), (X_AXIS, 8)], "upper_arm_R": [(X_AXIS, -78), (Z_AXIS, -8)], "forearm_R": [(X_AXIS, -16)], "root": (0, -0.14, -0.10)},
            37: idle_keys[1],
        }, "loop": False, "floor_default": 0.0}
    else:
        # Unarmed martial arts for sword / warrior: left jab (Punch1), right cross (Punch2), whip kick (Kick3)
        anims["Punch1"] = {"keys": {
            1: idle_keys[1],
            8: {"hips": [(Z_AXIS, -14)], "chest": [(Z_AXIS, -18)], "upper_arm_L": [(X_AXIS, -38), (Z_AXIS, 10)], "forearm_L": [(X_AXIS, -108)], "upper_arm_R": [(X_AXIS, -28)], "forearm_R": [(X_AXIS, -75)], "root": (0, 0.03, -0.04)},
            11: {"hips": [(Z_AXIS, 18)], "chest": [(Z_AXIS, 24), (X_AXIS, 6)], "upper_arm_L": [(X_AXIS, -92), (Z_AXIS, -10)], "forearm_L": [(X_AXIS, -6)], "upper_arm_R": [(X_AXIS, -10)], "forearm_R": [(X_AXIS, -90)], "thigh_L": [(X_AXIS, -24)], "shin_L": [(X_AXIS, 14)], "root": (0, -0.12, -0.06)},
            14: {"hips": [(Z_AXIS, 16)], "chest": [(Z_AXIS, 22), (X_AXIS, 6)], "upper_arm_L": [(X_AXIS, -88), (Z_AXIS, -8)], "forearm_L": [(X_AXIS, -10)], "thigh_L": [(X_AXIS, -22)], "shin_L": [(X_AXIS, 14)], "root": (0, -0.11, -0.05)},
            26: idle_keys[1],
        }, "loop": False, "floor_default": 0.0}
        anims["Punch2"] = {"keys": {
            1: idle_keys[1],
            12: {"hips": [(Z_AXIS, -26)], "chest": [(Z_AXIS, -30), (X_AXIS, -4)], "upper_arm_R": [(X_AXIS, -36), (Z_AXIS, -14)], "forearm_R": [(X_AXIS, -118)], "upper_arm_L": [(X_AXIS, -35)], "forearm_L": [(X_AXIS, -80)], "root": (0, 0.06, -0.07)},
            17: {"hips": [(Z_AXIS, 28)], "chest": [(Z_AXIS, 34), (X_AXIS, 10)], "upper_arm_R": [(X_AXIS, -96)], "forearm_R": [(X_AXIS, -4)], "upper_arm_L": [(X_AXIS, -5)], "forearm_L": [(X_AXIS, -95)], "thigh_R": [(X_AXIS, 16)], "thigh_L": [(X_AXIS, -30)], "shin_L": [(X_AXIS, 22)], "root": (0, -0.20, -0.10)},
            21: {"hips": [(Z_AXIS, 24)], "chest": [(Z_AXIS, 30), (X_AXIS, 8)], "upper_arm_R": [(X_AXIS, -90)], "forearm_R": [(X_AXIS, -10)], "thigh_L": [(X_AXIS, -26)], "shin_L": [(X_AXIS, 20)], "root": (0, -0.18, -0.09)},
            31: idle_keys[1],
        }, "loop": False, "floor_default": 0.0}
        anims["Kick3"] = {"keys": {
            1: idle_keys[1],
            14: {"hips": [(Z_AXIS, -32)], "chest": [(Z_AXIS, -18), (X_AXIS, -8)], "thigh_R": [(X_AXIS, -35), (Z_AXIS, -25)], "shin_R": [(X_AXIS, 95)], "upper_arm_R": [(X_AXIS, -35), (Z_AXIS, 20)], "upper_arm_L": [(X_AXIS, -60), (Z_AXIS, -20)], "root": (0, 0.05, -0.05)},
            20: {"hips": [(Z_AXIS, 38)], "chest": [(X_AXIS, -16), (Z_AXIS, 20)], "thigh_R": [(X_AXIS, -96), (Z_AXIS, -12)], "shin_R": [(X_AXIS, 8)], "foot_R": [(X_AXIS, 22)], "thigh_L": [(X_AXIS, -8)], "shin_L": [(X_AXIS, 14)], "upper_arm_R": [(Z_AXIS, -45)], "upper_arm_L": [(X_AXIS, -70), (Z_AXIS, 30)], "root": (0, -0.14, -0.04)},
            26: {"hips": [(Z_AXIS, 26)], "chest": [(X_AXIS, -10)], "thigh_R": [(X_AXIS, -68), (Z_AXIS, -8)], "shin_R": [(X_AXIS, 28)], "upper_arm_L": [(X_AXIS, -45)], "root": (0, -0.08, -0.04)},
            36: idle_keys[1],
        }, "loop": False, "floor_default": 0.0}

        # Sword Attack1..3 (broadsword diagonal slash, reverse slash, overhead spin cleave)
        anims["Attack1"] = {"keys": {
            1: idle_keys[1],
            13: {"hips": [(Z_AXIS, -32)], "chest": [(Z_AXIS, -34), (X_AXIS, -8)], "upper_arm_R": [(X_AXIS, -135), (Z_AXIS, -22)], "forearm_R": [(X_AXIS, -48)], "upper_arm_L": [(X_AXIS, -45), (Z_AXIS, -20)], "root": (0, 0.06, -0.06)},
            19: {"hips": [(Z_AXIS, 34)], "chest": [(Z_AXIS, 38), (X_AXIS, 14)], "upper_arm_R": [(X_AXIS, -78), (Z_AXIS, 38)], "forearm_R": [(X_AXIS, -10)], "upper_arm_L": [(X_AXIS, 18), (Z_AXIS, -25)], "thigh_L": [(X_AXIS, -36)], "shin_L": [(X_AXIS, 24)], "thigh_R": [(X_AXIS, 20)], "root": (0, -0.22, -0.14)},
            24: {"hips": [(Z_AXIS, 30)], "chest": [(Z_AXIS, 34), (X_AXIS, 12)], "upper_arm_R": [(X_AXIS, -74), (Z_AXIS, 32)], "forearm_R": [(X_AXIS, -14)], "thigh_L": [(X_AXIS, -32)], "shin_L": [(X_AXIS, 20)], "root": (0, -0.20, -0.12)},
            36: idle_keys[1],
        }, "loop": False, "floor_default": 0.0}
        anims["Attack2"] = {"keys": {
            1: idle_keys[1],
            12: {"hips": [(Z_AXIS, 28)], "chest": [(Z_AXIS, 26), (X_AXIS, 8)], "upper_arm_R": [(X_AXIS, -32), (Z_AXIS, 45)], "forearm_R": [(X_AXIS, -35)], "upper_arm_L": [(X_AXIS, -35), (Z_AXIS, -20)], "root": (0, -0.06, -0.10)},
            19: {"hips": [(Z_AXIS, -36)], "chest": [(Z_AXIS, -38), (X_AXIS, 12)], "upper_arm_R": [(X_AXIS, -135), (Z_AXIS, 28)], "forearm_R": [(X_AXIS, -24)], "upper_arm_L": [(X_AXIS, 12)], "thigh_R": [(X_AXIS, -34)], "shin_R": [(X_AXIS, 26)], "root": (0, -0.22, -0.14)},
            25: {"hips": [(Z_AXIS, -30)], "chest": [(Z_AXIS, -32), (X_AXIS, 10)], "upper_arm_R": [(X_AXIS, -126), (Z_AXIS, 24)], "forearm_R": [(X_AXIS, -28)], "thigh_R": [(X_AXIS, -30)], "root": (0, -0.20, -0.12)},
            35: idle_keys[1],
        }, "loop": False, "floor_default": 0.0}
        anims["Attack3"] = {"keys": {
            1: idle_keys[1],
            16: {"hips": [(Z_AXIS, -70)], "chest": [(Z_AXIS, -50), (X_AXIS, -10)], "upper_arm_R": [(X_AXIS, -155), (Z_AXIS, -10)], "forearm_R": [(X_AXIS, -35)], "upper_arm_L": [(X_AXIS, -100), (Z_AXIS, 10)], "forearm_L": [(X_AXIS, -40)], "root": (0, 0.10, -0.05)},
            23: {"hips": [(Z_AXIS, 45)], "chest": [(Z_AXIS, 42), (X_AXIS, 26)], "upper_arm_R": [(X_AXIS, -65), (Z_AXIS, 18)], "forearm_R": [(X_AXIS, -6)], "upper_arm_L": [(X_AXIS, -55)], "thigh_L": [(X_AXIS, -45)], "shin_L": [(X_AXIS, 42)], "thigh_R": [(X_AXIS, 25)], "shin_R": [(X_AXIS, 30)], "root": (0, -0.26, -0.24)},
            30: {"hips": [(Z_AXIS, 38)], "chest": [(Z_AXIS, 36), (X_AXIS, 22)], "upper_arm_R": [(X_AXIS, -60), (Z_AXIS, 16)], "thigh_L": [(X_AXIS, -40)], "shin_L": [(X_AXIS, 38)], "root": (0, -0.22, -0.20)},
            42: idle_keys[1],
        }, "loop": False, "floor_default": 0.0}

    # Heavy (overhead smash / power cast)
    anims["Heavy"] = {"keys": {
        1: idle_keys[1],
        16: {"spine": [(X_AXIS, -14)], "chest": [(X_AXIS, -16)], "head": [(X_AXIS, -16)], "upper_arm_R": [(X_AXIS, -165)], "forearm_R": [(X_AXIS, -28)], "upper_arm_L": [(X_AXIS, -155)], "forearm_L": [(X_AXIS, -32)], "thigh_L": [(X_AXIS, -14)], "shin_L": [(X_AXIS, 18)], "root": (0, 0.08, -0.06)},
        23: {"spine": [(X_AXIS, 28)], "chest": [(X_AXIS, 30)], "head": [(X_AXIS, -30)], "upper_arm_R": [(X_AXIS, -62)], "forearm_R": [(X_AXIS, -8)], "upper_arm_L": [(X_AXIS, -70)], "forearm_L": [(X_AXIS, -20)], "thigh_L": [(X_AXIS, -52)], "shin_L": [(X_AXIS, 58)], "thigh_R": [(X_AXIS, 28)], "shin_R": [(X_AXIS, 35)], "root": (0, -0.30, -0.32)},
        30: {"spine": [(X_AXIS, 24)], "chest": [(X_AXIS, 26)], "upper_arm_R": [(X_AXIS, -58)], "upper_arm_L": [(X_AXIS, -65)], "thigh_L": [(X_AXIS, -46)], "shin_L": [(X_AXIS, 50)], "root": (0, -0.28, -0.28)},
        44: idle_keys[1],
    }, "loop": False, "floor_default": 0.0}

    # Cast / Ultimate channel (1.45s): raise arms skyward, gather energy, thrust both hands forward
    anims["Cast"] = {"keys": {
        1: idle_keys[1],
        14: {"spine": [(X_AXIS, -8)], "chest": [(X_AXIS, -10)], "head": [(X_AXIS, -14)], "upper_arm_L": [(X_AXIS, -135), (Z_AXIS, 25)], "forearm_L": [(X_AXIS, -40)], "upper_arm_R": [(X_AXIS, -140), (Z_AXIS, -25)], "forearm_R": [(X_AXIS, -42)], "root": (0, 0.04, -0.04)},
        24: {"spine": [(X_AXIS, -10)], "chest": [(X_AXIS, -12)], "upper_arm_L": [(X_AXIS, -160), (Z_AXIS, 18)], "forearm_L": [(X_AXIS, -20)], "upper_arm_R": [(X_AXIS, -162), (Z_AXIS, -18)], "forearm_R": [(X_AXIS, -20)], "root": (0, 0.04, 0.02)},
        32: {"spine": [(X_AXIS, 14)], "chest": [(X_AXIS, 14)], "head": [(X_AXIS, -8)], "upper_arm_L": [(X_AXIS, -85), (Z_AXIS, -8)], "forearm_L": [(X_AXIS, -8)], "upper_arm_R": [(X_AXIS, -85), (Z_AXIS, 8)], "forearm_R": [(X_AXIS, -8)], "thigh_L": [(X_AXIS, -28)], "shin_L": [(X_AXIS, 26)], "root": (0, -0.14, -0.10)},
        38: {"spine": [(X_AXIS, 12)], "chest": [(X_AXIS, 12)], "upper_arm_L": [(X_AXIS, -82), (Z_AXIS, -6)], "forearm_L": [(X_AXIS, -10)], "upper_arm_R": [(X_AXIS, -82), (Z_AXIS, 6)], "forearm_R": [(X_AXIS, -10)], "thigh_L": [(X_AXIS, -26)], "root": (0, -0.12, -0.09)},
        46: idle_keys[1],
    }, "loop": False, "floor_default": 0.0}

    anims["DrawSword"] = anims["Attack1"]
    anims["Sheathe"] = {"keys": {1: idle_keys[1], 10: dict(idle_keys[1], upper_arm_R=[(X_AXIS, -25), (Z_AXIS, 22)]), 18: idle_keys[1]}, "loop": False, "floor_default": 0.0}

    # Compatibility extra clips referenced by hero.gd U_* skills
    anims["U_Throw"] = anims["Cast"]
    anims["U_Spell_Shoot"] = anims["Attack1"] if style in ("mage", "ferry") else anims["Punch2"]
    anims["U_Spell_Enter"] = anims["Cast"]
    anims["U_Roll"] = anims["Dash"]
    anims["Mocap_DodgeRoll"] = anims["Dash"]
    anims["U_Sword_Heavy"] = anims["Heavy"]
    anims["U_Sword_RegA"] = anims["Attack1"]
    anims["U_Sword_RegB"] = anims["Attack2"]
    anims["U_Sword_RegC"] = anims["Attack3"]
    anims["U_Melee_Hook"] = anims["Punch2"] if "Punch2" in anims else anims["Attack2"]
    anims["U_Sword_Block"] = {"keys": {1: idle_keys[1], 8: {"upper_arm_R": [(X_AXIS, -80), (Z_AXIS, 35)], "forearm_R": [(X_AXIS, -80)], "upper_arm_L": [(X_AXIS, -60), (Z_AXIS, -20)], "chest": [(Z_AXIS, -12)]}, 30: idle_keys[1]}, "loop": False, "floor_default": 0.0}
    anims["U_Sword_Dash"] = anims["Dash"]
    anims["U_IdleArms"] = anims["Idle"]
    anims["U_Spell_Idle"] = anims["Idle"]
    anims["U_Lantern_Idle"] = anims["Idle"]
    anims["U_Interact"] = anims["Cast"]
    anims["U_Consume"] = anims["Cast"]
    anims["U_ChestOpen"] = anims["Cast"]
    anims["Victory"] = {"keys": {1: idle_keys[1], 15: {"upper_arm_R": [(X_AXIS, -165)], "upper_arm_L": [(X_AXIS, -30), (Z_AXIS, 30)], "head": [(X_AXIS, -12)]}, 40: idle_keys[1]}, "loop": False, "floor_default": 0.0}
    anims["Mocap_SwordSlash"] = anims["Attack1"]
    # Kick3 also needed for mage/ferry fallback
    if "Punch1" not in anims:
        base_p = anims["Attack1"]
        anims["Punch1"] = base_p
        anims["Punch2"] = anims["Attack2"]
        anims["Kick3"] = anims["Attack3"]
    if "Punch1" in anims:
        anims["Attack1"] = anims["Attack1"]
    return anims


def bake_actions(arm, meshes, anims):
    if arm.animation_data is None:
        arm.animation_data_create()
    scene = bpy.context.scene
    scene.render.fps = FPS
    deform_bones = [b.name for b in arm.data.bones if b.name != "root"]
    all_bones = ["root"] + deform_bones
    for name, clip in anims.items():
        act = bpy.data.actions.new(name)
        arm.animation_data.action = act
        for pb in arm.pose.bones:
            pb.rotation_mode = "QUATERNION"
        prev_q = {}
        frames = sorted(clip["keys"].keys())
        for f in frames:
            scene.frame_set(f)
            entry = clip["keys"][f]
            root_off = Vector(entry.get("root", (0.0, 0.0, 0.0)))
            foff = entry.get("_foff", 0.0)
            for bname in all_bones:
                pb = arm.pose.bones[bname]
                r_rest = pb.bone.matrix_local.to_quaternion()
                r_inv = r_rest.inverted()
                q_loc = Quaternion((1, 0, 0, 0))
                if bname != "root" and bname in entry:
                    for axis, deg in entry[bname]:
                        qd = q_axis(Vector(axis), deg)
                        ql = r_inv @ qd @ r_rest
                        q_loc = q_loc @ ql
                if prev_q.get(bname) is not None and prev_q[bname].dot(q_loc) < 0:
                    q_loc.negate()
                prev_q[bname] = q_loc.copy()
                pb.rotation_quaternion = q_loc
                pb.location = r_inv @ Vector((root_off.x, root_off.y, root_off.z + foff)) if bname == "root" else Vector((0, 0, 0))
                pb.keyframe_insert("rotation_quaternion", frame=f)
                if bname == "root":
                    pb.keyframe_insert("location", frame=f)
        # Two-pass floor correction so root offset error converges
        for _pass in range(2):
            for f in frames:
                target_min = clip.get("floors", {}).get(f, clip.get("floor_default", 0.0))
                scene.frame_set(f)
                bpy.context.view_layer.update()
                min_z = compute_min_z(arm, meshes)
                delta = target_min - min_z
                if abs(delta) > 0.002:
                    entry = clip["keys"][f]
                    entry["_foff"] = entry.get("_foff", 0.0) + delta
                    pb = arm.pose.bones["root"]
                    r_inv = pb.bone.matrix_local.to_quaternion().inverted()
                    ro = entry.get("root", (0.0, 0.0, 0.0))
                    pb.location = r_inv @ Vector((ro[0], ro[1], ro[2] + entry["_foff"]))
                    pb.keyframe_insert("location", frame=f)
        # Force linear interpolation on root location keys to keep clean? default bezier fine.
        track = arm.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, int(min(frames)), act)
        track.mute = True
    arm.animation_data.action = None
    scene.frame_set(1)


def compute_min_z(arm, meshes):
    dg = bpy.context.evaluated_depsgraph_get()
    mn = 999.0
    for o in meshes:
        oe = o.evaluated_get(dg)
        me = oe.to_mesh()
        mw = oe.matrix_world
        for i in range(0, len(me.vertices), 2):
            z = (mw @ me.vertices[i].co).z
            if z < mn:
                mn = z
        oe.to_mesh_clear()
    return mn


def export_glb(arm, out_path):
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    for ch in arm.children_recursive:
        if ch.type == "MESH":
            ch.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        use_selection=True,
        export_format="GLB",
        export_animations=True,
        export_nla_strips=True,
        export_force_sampling=True,
        export_apply=False,
        export_skins=True,
        export_all_influences=False,
        export_yup=True,
    )

