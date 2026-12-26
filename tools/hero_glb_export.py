"""InkImmortal 2.5D hero export: 云逸 (normal-proportion, ~7.6 heads, 1.80 m) ->
assets/models/hero.glb with a skinned 20-bone armature and 7 baked actions
(Idle 48f / Run 16f / Attack 12f / Cast 22f / Dash 10f / Hit 8f / Death 24f @ 24 fps).

Reuses the rig & pose vocabulary from tools/hero2d_build.py (the 2D-sprite builder);
the GLB feeds the real-time 3D (Hades-style 2.5D) renderer in Godot.
Concept art: docs/design/concept/hero_turnaround_v2.png
Run:
  blender.exe --background --factory-startup --python E:/GODOT/InkImmortal/tools/hero_glb_export.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy
from mathutils import Quaternion, Vector

import ink_lib as L
import hero2d_build as H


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


def main():
    arm, hero = H.build_hero()
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    sc = bpy.context.scene
    sc.render.fps = 24
    sc.frame_start = 1
    sc.frame_end = 60

    for an, frames, loop, fn in H.ACTIONS:
        pose_map = H.bake_action(arm, an, fn, frames, loop)
        act = new_action(arm, an)
        for f in sorted(pose_map.keys()):
            H.apply_pose(arm, pose_map[f])
            for pb in arm.pose.bones:
                pb.keyframe_insert("rotation_quaternion", frame=f)
            arm.pose.bones["hips"].keyframe_insert("location", frame=f)
        print("ACTION", an, "frames", act.frame_range[0], act.frame_range[1], "keys", len(pose_map), flush=True)

    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.rotation_quaternion = Quaternion((1.0, 0.0, 0.0, 0.0))
        pb.location = Vector((0.0, 0.0, 0.0))
    bpy.context.view_layer.update()

    print("HERO_GLB_POLYGONS", len(hero.data.polygons), "VERTS", len(hero.data.vertices),
          "MATS", len(hero.data.materials), "BONES", len(arm.data.bones), flush=True)
    L.select_only(arm)
    hero.select_set(True)
    L.export_glb("hero.glb", animations=True)
    print("HERO_GLB_EXPORT_DONE", flush=True)


if __name__ == "__main__":
    main()