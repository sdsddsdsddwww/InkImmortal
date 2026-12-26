"""Quick Blender preview sheet for generated GLBs (check silhouettes before Godot import)."""
import math
import os
import sys

import bpy
from mathutils import Vector

MODELS = "E:/GODOT/InkImmortal/assets/models"
OUTD = "E:/GODOT/temp/preview"
os.makedirs(OUTD, exist_ok=True)

LAYOUT = [
    # (file, x, y, scale, rot_z_deg)
    ("wolf.glb", -3.2, 0.0, 1.0, 25),
    ("wisp.glb", -1.2, 0.0, 1.0, 0),
    ("puppet.glb", 0.4, 0.0, 1.0, 20),
    ("boss.glb", 2.6, 0.0, 1.0, 15),
    ("gate_paifang.glb", -2.2, 6.0, 1.0, 0),
    ("bamboo.glb", 3.2, 6.0, 1.0, 0),
    ("maple.glb", 5.5, 6.0, 1.0, 0),
    ("stone_lantern.glb", -5.2, 3.0, 1.0, 0),
    ("censer.glb", -4.0, 3.0, 1.0, 0),
    ("rock.glb", -2.6, 3.0, 1.0, 0),
    ("pine.glb", 7.6, 6.0, 1.0, 0),
    ("cloud.glb", 6.4, 2.6, 1.0, 0),
    ("sword.glb", 4.6, 2.6, 1.0, 0),
]


def srgb(h):
    h = h.lstrip("#")
    v = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple((c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in v) + (1.0,)


bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = "BLENDER_EEVEE_NEXT"
sc.render.resolution_x = 1400
sc.render.resolution_y = 620
try:
    sc.eevee.taa_render_samples = 16
except Exception:
    pass
sc.view_settings.view_transform = "Standard"
sc.render.film_transparent = False

world = bpy.data.worlds.new("W")
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs[0].default_value = srgb("e9e0c8")
bg.inputs[1].default_value = 0.8
sc.world = world

ld = bpy.data.lights.new("Key", "SUN")
ld.energy = 3.0
ld.color = (1.0, 0.94, 0.82)
lo = bpy.data.objects.new("Key", ld)
sc.collection.objects.link(lo)
lo.rotation_euler = (math.radians(55), 0, math.radians(-35))

for fn, x, y, s, rz in LAYOUT:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, fn))
    new = [o for o in bpy.data.objects if o not in before]
    roots = [o for o in new if o.parent is None]
    for r in roots:
        r.location.x += x
        r.location.y += y
        r.rotation_euler.z += math.radians(rz)
        r.scale = (s, s, s)

# ground
bpy.ops.mesh.primitive_plane_add(size=80, location=(2, 4, 0))
pl = bpy.context.active_object
m = bpy.data.materials.new("Ground")
m.use_nodes = True
m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = srgb("d9cfb2")
pl.data.materials.append(m)

cam_d = bpy.data.cameras.new("Cam")
cam_d.type = "ORTHO"
cam_d.ortho_scale = 17.5
cam = bpy.data.objects.new("Cam", cam_d)
sc.collection.objects.link(cam)
sc.camera = cam
cam.location = (1.2, -14.0, 6.2)
target = Vector((1.2, 2.6, 1.6))
cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()

sc.render.filepath = os.path.join(OUTD, "lineup.png")
bpy.ops.render.render(write_still=True)

# second: close-up of enemies
cam_d.ortho_scale = 9.0
cam.location = (0.0, -11.0, 2.6)
target = Vector((0.0, 0.0, 1.55))
cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
sc.render.resolution_x = 1280
sc.render.resolution_y = 560
sc.render.filepath = os.path.join(OUTD, "enemies.png")
bpy.ops.render.render(write_still=True)
print("PREVIEW_DONE")
