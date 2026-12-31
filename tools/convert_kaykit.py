"""Convert KayKit Dungeon (CC0) + KayKit Halloween Bits (CC0) assets into clean,
self-contained GLBs (textures embedded) under assets/models/kaykit/, and measure AABB.
Run: blender.exe --background --factory-startup --python tools/convert_kaykit.py
"""
import os
import json
import math
import bpy
from mathutils import Vector

PROJ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(PROJ, "assets", "models", "kaykit")
os.makedirs(OUT_DIR, exist_ok=True)

SRC = r"E:\GODOT\downloads\gh_assets\src"
DUN_DIR = os.path.join(SRC, r"dungeon\KayKit-Game-Assets-KayKit-Dungeon-Remastered-1.0-b0ca9bd\addons\kaykit_dungeon_remastered\Assets\gltf")
HAL_DIR = os.path.join(SRC, r"halloween\KayKit-Game-Assets-KayKit-Halloween-Bits-1.0-6dc69bf\addons\kaykit_halloween_bits\Assets\gltf")
if not os.path.isdir(HAL_DIR):
    # locate dynamically
    for root, dirs, files in os.walk(SRC):
        if "crypt.gltf" in files:
            HAL_DIR = root
            break

DUN_MAP = {
    "pillar.gltf.glb": "kk_pillar.glb",
    "pillar_decorated.gltf.glb": "kk_pillar_dec.glb",
    "column.gltf.glb": "kk_column.glb",
    "torch_lit.gltf.glb": "kk_torch_lit.glb",
    "candle_triple.gltf.glb": "kk_candle_triple.glb",
    "candle_thin_lit.gltf.glb": "kk_candle_lit.glb",
    "chest_gold.glb": "kk_chest_gold.glb",
    "chest.glb": "kk_chest.glb",
    "barrel_large.gltf.glb": "kk_barrel.glb",
    "barrel_large_decorated.gltf.glb": "kk_barrel_dec.glb",
    "keg.gltf.glb": "kk_keg.glb",
    "box_stacked.gltf.glb": "kk_boxes.glb",
    "crates_stacked.gltf.glb": "kk_crates.glb",
    "trunk_large_A.gltf.glb": "kk_trunk.glb",
    "rubble_large.gltf.glb": "kk_rubble_l.glb",
    "rubble_half.gltf.glb": "kk_rubble_s.glb",
    "sword_shield.gltf.glb": "kk_sword_shield.glb",
    "sword_shield_broken.gltf.glb": "kk_sword_broken.glb",
    "sword_shield_gold.gltf.glb": "kk_sword_gold.glb",
    "table_long_decorated_A.gltf.glb": "kk_table_long.glb",
    "table_medium_decorated_A.gltf.glb": "kk_table_med.glb",
    "table_long_broken.gltf.glb": "kk_table_broken.glb",
    "coin_stack_large.gltf.glb": "kk_coins_l.glb",
    "coin_stack_medium.gltf.glb": "kk_coins_m.glb",
    "banner_patternA_red.gltf.glb": "kk_banner_red.glb",
    "banner_patternB_blue.gltf.glb": "kk_banner_blue.glb",
    "keyring_hanging.gltf.glb": "kk_keyring.glb",
    "shelves.gltf.glb": "kk_shelves.glb",
}

HAL_MAP = {
    "crypt.gltf": "kk_crypt.glb",
    "shrine.gltf": "kk_shrine.glb",
    "shrine_candles.gltf": "kk_shrine_candles.glb",
    "coffin.gltf": "kk_coffin.glb",
    "coffin_decorated.gltf": "kk_coffin_dec.glb",
    "grave_A.gltf": "kk_grave_a.glb",
    "grave_B.gltf": "kk_grave_b.glb",
    "gravestone.gltf": "kk_gravestone.glb",
    "arch_gate.gltf": "kk_arch_gate.glb",
    "fence.gltf": "kk_fence.glb",
    "fence_pillar.gltf": "kk_fence_pillar.glb",
    "skull_candle.gltf": "kk_skull_candle.glb",
    "post_skull.gltf": "kk_post_skull.glb",
    "lantern_standing.gltf": "kk_lantern.glb",
    "tree_dead_large.gltf": "kk_tree_dead_l.glb",
    "tree_dead_medium.gltf": "kk_tree_dead_m.glb",
    "bone_A.gltf": "kk_bones_a.glb",
    "ribcage.gltf": "kk_ribcage.glb",
}

manifest = {}
for folder, mapping in ((DUN_DIR, DUN_MAP), (HAL_DIR, HAL_MAP)):
    for src_name, out_name in mapping.items():
        p = os.path.join(folder, src_name)
        if not os.path.exists(p):
            print("MISSING", p, flush=True)
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=p)
        # Ground-snap objects to y=0 in glTF space (Blender z=0), centred in XY,
        # by parenting all root objects to one empty root and shifting that root.
        meshes = [o for o in bpy.data.objects if o.type == "MESH"]
        roots = [o for o in bpy.data.objects if o.parent is None]
        bpy.context.view_layer.update()
        min_v = Vector((1e9, 1e9, 1e9))
        max_v = Vector((-1e9, -1e9, -1e9))
        for m in meshes:
            for c in m.bound_box:
                w = m.matrix_world @ Vector(c)
                min_v.x = min(min_v.x, w.x)
                min_v.y = min(min_v.y, w.y)
                min_v.z = min(min_v.z, w.z)
                max_v.x = max(max_v.x, w.x)
                max_v.y = max(max_v.y, w.y)
                max_v.z = max(max_v.z, w.z)
        # centre x/y, floor min z to 0
        root = bpy.data.objects.new(out_name.replace(".glb", ""), None)
        bpy.context.scene.collection.objects.link(root)
        dx = -0.5 * (min_v.x + max_v.x)
        dy = -0.5 * (min_v.y + max_v.y)
        dz = -min_v.z
        for r in roots:
            r.parent = root
        root.location = Vector((dx, dy, dz))
        bpy.context.view_layer.update()
        sx = max_v.x - min_v.x
        sy = max_v.y - min_v.y
        sz = max_v.z - min_v.z
        out_path = os.path.join(OUT_DIR, out_name)
        bpy.ops.export_scene.gltf(
            filepath=out_path.replace("\\", "/"),
            export_format="GLB",
            export_yup=True,
            export_apply=False,
            export_animations=False,
            export_skins=False,
        )
        manifest[out_name] = {
            "size": [round(sx, 3), round(sy, 3), round(sz, 3)],
            "bytes": os.path.getsize(out_path),
        }
        print("KAYKIT_OK %s size=(%.2f, %.2f, %.2f) KB=%d" % (out_name, sx, sy, sz, os.path.getsize(out_path) // 1024), flush=True)

with open(os.path.join(OUT_DIR, "manifest.json"), "w", encoding="utf-8") as f:
    json.dump(manifest, f, ensure_ascii=False, indent=2)
print("KAYKIT_DONE", len(manifest), flush=True)
