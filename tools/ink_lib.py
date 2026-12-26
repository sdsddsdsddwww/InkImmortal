"""Shared Blender helpers for InkImmortal (墨仙途) procedural asset pipeline.

Conventions
-----------
Blender scene: +Z up, characters face -Y, character-left is +X.
glTF export (Y-up) -> Godot: forward becomes +Z, up +Y, left +X.
All models are stylized hand-drawn look: flat bright palette + inverted-hull
ink outline (Solidify with flipped normals + backface-culled ink material),
which survives glTF export and shows up in Godot's Compatibility renderer.
"""
import math
import os

import bpy
from mathutils import Euler, Quaternion, Vector

ROOT = "E:/GODOT/InkImmortal"
OUT = os.path.join(ROOT, "assets", "models")
os.makedirs(OUT, exist_ok=True)

PALETTE = {
    # hero
    "robe": "f2ecdd", "robe_shade": "dcd3bf", "ink": "1e1e26", "ink_soft": "34343f",
    "hair": "17171d", "skin": "f0cfb4", "skin_dark": "d6a688", "straw": "c9a25c",
    "straw_dark": "93703a", "red": "bf3a2e", "red_dark": "8e2620", "jade": "3f9c86",
    "jade_dark": "2b7563", "gold": "d6a544", "steel": "c9d3da", "wood": "5d4632",
    "wood_dark": "3c2d22", "boot": "24242c", "pants": "3a3a46",
    # paper puppet
    "paper": "e6cf92", "paper_dark": "c4a766", "seal": "c53a2c",
    # nature / architecture
    "stone": "b7b1a2", "stone_dark": "8a8577", "stone_blue": "8e9aa3", "tile": "3c4a55",
    "tile_dark": "28323b", "bamboo": "5d9b62", "bamboo_dark": "44774c", "leaf": "4c8f55",
    "leaf_light": "7dbb6f", "maple": "c23e2f", "maple_dark": "99291f", "maple_light": "de6540",
    "pine": "3e6b53", "pine_light": "55856a", "bronze": "7d6b3e", "patina": "4e8a78",
    "cloud": "f4efe2", "moss": "648f5c",
    # enemies
    "inkwolf": "20202a", "iron": "3b404c", "iron_dark": "262a33", "bone": "e8e0cc",
    # emissive
    "glow_warm": "ffd889", "amber": "ffb24d", "ember": "ff8a3c", "cyan": "55dbe8",
    "cyan_light": "a8f6ff", "core_white": "eaffff", "red_glow": "ff3b2f",
    "sword_glow": "8fe9ff", "jade_glow": "58e0c0",
}

EMISSIVE = {
    "glow_warm": 2.4, "amber": 2.6, "ember": 2.8, "cyan": 2.4, "cyan_light": 4.0,
    "core_white": 6.0, "red_glow": 3.2, "sword_glow": 2.6, "jade_glow": 2.2,
}
METALLIC = {"gold": 0.65, "steel": 0.7, "bronze": 0.6, "iron": 0.45, "iron_dark": 0.4}

_MAT_CACHE = {}
OUTLINE_MAT = None


def srgb(hexstr):
    h = hexstr.lstrip("#")
    vals = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    out = []
    for c in vals:
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (out[0], out[1], out[2], 1.0)


def reset():
    """Empty the scene and clear material caches (call at the start of every asset)."""
    global OUTLINE_MAT
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _MAT_CACHE.clear()
    OUTLINE_MAT = None
    sc = bpy.context.scene
    sc.render.fps = 24
    sc.render.engine = "BLENDER_EEVEE_NEXT"


def mat(key):
    if key in _MAT_CACHE:
        return _MAT_CACHE[key]
    hexcol = PALETTE[key]
    m = bpy.data.materials.new("M_" + key)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = srgb(hexcol)
    bsdf.inputs["Roughness"].default_value = 0.82
    bsdf.inputs["Metallic"].default_value = METALLIC.get(key, 0.0)
    if key in EMISSIVE:
        ec = bsdf.inputs.get("Emission Color") or bsdf.inputs.get("Emission")
        if ec is not None:
            ec.default_value = srgb(hexcol)
        es = bsdf.inputs.get("Emission Strength")
        if es is not None:
            es.default_value = EMISSIVE[key]
    m.use_backface_culling = False
    _MAT_CACHE[key] = m
    return m


def outline_mat():
    global OUTLINE_MAT
    if OUTLINE_MAT is None:
        m = bpy.data.materials.new("M_InkOutline")
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = srgb("12312a") if False else (0.02, 0.02, 0.03, 1.0)
        bsdf.inputs["Roughness"].default_value = 1.0
        ec = bsdf.inputs.get("Emission Color") or bsdf.inputs.get("Emission")
        if ec is not None:
            ec.default_value = (0.02, 0.02, 0.03, 1.0)
        es = bsdf.inputs.get("Emission Strength")
        if es is not None:
            es.default_value = 1.0
        m.use_backface_culling = True
        OUTLINE_MAT = m
    return OUTLINE_MAT


# ----------------------------------------------------------------------------
# selection / transform helpers
# ----------------------------------------------------------------------------
def select_only(ob):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)


def apply_transform(ob):
    select_only(ob)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def apply_mods(ob):
    select_only(ob)
    for m in list(ob.modifiers):
        try:
            bpy.ops.object.modifier_apply(modifier=m.name)
        except Exception as e:  # pragma: no cover - defensive
            print("MODIFIER_APPLY_FAIL", ob.name, m.name, e)


def _finish(ob, name, key, smooth_flag):
    ob.name = name
    if key is not None:
        ob.data.materials.clear()
        ob.data.materials.append(mat(key))
    if smooth_flag and ob.type == "MESH" and len(ob.data.polygons) > 0:
        ob.data.polygons.foreach_set("use_smooth", [True] * len(ob.data.polygons))
        ob.data.update()
    return ob


# ----------------------------------------------------------------------------
# primitives
# ----------------------------------------------------------------------------
def add_sphere(name, loc, scale, key, rot=(0, 0, 0), segs=14, rings=9, smooth=True):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=1.0, location=loc)
    ob = bpy.context.active_object
    ob.scale = Vector(scale)
    ob.rotation_euler = Euler([math.radians(a) for a in rot], "XYZ")
    return _finish(ob, name, key, smooth)


def add_ico(name, loc, scale, key, rot=(0, 0, 0), subdiv=1, smooth_flag=False):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=1.0, location=loc)
    ob = bpy.context.active_object
    ob.scale = Vector(scale)
    ob.rotation_euler = Euler([math.radians(a) for a in rot], "XYZ")
    return _finish(ob, name, key, smooth_flag)


def add_cyl(name, p1, p2, r1, r2, key, verts=10, smooth=True):
    p1 = Vector(p1)
    p2 = Vector(p2)
    d = p2 - p1
    length = max(d.length, 1e-5)
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=length,
                                    location=(p1 + p2) * 0.5)
    ob = bpy.context.active_object
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = d.to_track_quat("Z", "Y")
    return _finish(ob, name, key, smooth)


def add_cone(name, base, tip, r, key, verts=10):
    return add_cyl(name, base, tip, r, 0.0, key, verts=verts)


def add_box(name, loc, size, key, rot=(0, 0, 0), bevel=0.0, smooth_flag=False):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    ob = bpy.context.active_object
    ob.scale = Vector(size)
    ob.rotation_euler = Euler([math.radians(a) for a in rot], "XYZ")
    _finish(ob, name, key, smooth_flag)
    if bevel > 0.0:
        select_only(ob)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        m = ob.modifiers.new("Bevel", "BEVEL")
        m.width = bevel
        m.segments = 2
        bpy.ops.object.modifier_apply(modifier=m.name)
    return ob


def add_torus(name, loc, major, minor, key, rot=(0, 0, 0), maj_seg=20, min_seg=7, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=maj_seg,
                                     minor_segments=min_seg, location=loc,
                                     rotation=[math.radians(a) for a in rot])
    ob = bpy.context.active_object
    ob.scale = Vector(scale)
    return _finish(ob, name, key, True)


def add_strip(name, p1, p2, width, thick, key, bevel=0.0):
    """A flat ribbon (box) whose long axis runs p1 -> p2, width across, thick along normal."""
    p1 = Vector(p1)
    p2 = Vector(p2)
    d = p2 - p1
    length = max(d.length, 1e-5)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(p1 + p2) * 0.5)
    ob = bpy.context.active_object
    ob.scale = Vector((width, thick, length))
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = d.to_track_quat("Z", "Y")
    _finish(ob, name, key, False)
    if bevel > 0.0:
        select_only(ob)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        m = ob.modifiers.new("Bevel", "BEVEL")
        m.width = bevel
        m.segments = 2
        bpy.ops.object.modifier_apply(modifier=m.name)
    return ob


def add_mesh_obj(name, verts, faces, key, smooth_flag=False):
    me = bpy.data.meshes.new(name)
    me.from_pydata([Vector(v) for v in verts], [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return _finish(ob, name, key, smooth_flag)


def join_objs(objs, name):
    objs = [o for o in objs if o is not None]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    return ob


def all_meshes():
    return [o for o in bpy.context.scene.objects if o.type == "MESH"]


def add_ink_outline(ob, thickness=0.016):
    """Append ink material and an inverted-hull Solidify shell to ob (apply modifiers first)."""
    apply_transform(ob)
    om = outline_mat()
    n = len(ob.data.materials)
    ob.data.materials.append(om)
    mod = ob.modifiers.new("InkOutline", "SOLIDIFY")
    mod.thickness = thickness
    mod.offset = 1.0
    mod.use_flip_normals = True
    mod.use_rim = False
    mod.material_offset = n
    apply_mods(ob)
    return ob


def export_glb(filename, animations=False):
    path = os.path.join(OUT, filename).replace("\\", "/")
    kwargs = dict(
        filepath=path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_animations=animations,
    )
    if animations:
        kwargs.update(dict(
            export_animation_mode="ACTIONS",
            export_force_sampling=True,
            export_frame_range=False,
            export_optimize_animation_size=False,
            export_anim_single_armature=True,
            export_skins=True,
            export_def_bones=False,
        ))
    bpy.ops.export_scene.gltf(**kwargs)
    print("EXPORTED", filename, os.path.getsize(path))


def finish_static(filename, name, outline=0.016, join=True):
    """Join every mesh in the scene, add ink outline and export as GLB."""
    meshes = all_meshes()
    ob = join_objs(meshes, name) if join else meshes[0]
    if outline > 0.0:
        add_ink_outline(ob, outline)
    select_only(ob)
    export_glb(filename, animations=False)
    return ob
