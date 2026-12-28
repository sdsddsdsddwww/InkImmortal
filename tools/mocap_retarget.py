"""Mocap retarget: Cosindra / Mixamo(FBX→GLB) clips -> 云逸 hero rig (20 bones).

Strategy (world-space delta retarget, in-place):
  For each mapped bone b:
    D      = R_pose_src_world @ R_rest_src_world^-1          (how much the source bone rotated from its rest)
    C_b    = shortest-arc rotation that aligns hero rest bone direction -> source rest bone direction
    R_hero = D @ C_b @ R_rest_hero_world
  hips: follows source pelvis vertical delta only (in-place locomotion; game moves the actor).

Reads  assets/models/hero.glb  (keeps all 18 existing actions + meshes)
Writes assets/models/hero_ml.glb  (existing actions + Mocap_* actions)

Run:
  blender.exe --background --factory-startup --python tools/mocap_retarget.py -- [--preview]
"""
import os
import sys
import math

import bpy
from mathutils import Vector, Matrix, Quaternion

HERE = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.dirname(HERE)
# 可用环境变量换底稿/输出（如 WorkBuddy 设定图新主角皮肤：MOCAP_SRC=hero_yz.glb MOCAP_OUT=hero_ml_yz.glb）
HERO_GLB = os.path.join(PROJ, "assets", "models", os.environ.get("MOCAP_SRC", "hero.glb"))
OUT_NAME = os.environ.get("MOCAP_OUT", "hero_ml.glb")
MOCAP_DIR = "E:/GODOT/downloads/mocap/cosindra"
PREVIEW_DIR = "E:/GODOT/temp/mocap_preview"

# hero bone -> source bone
BONE_MAP = {
    "hips": "pelvis",
    "spine": "spine_02",
    "chest": "spine_04",
    "neck": "neck_01",
    "head": "head",
    "upper_arm_L": "upperarm_l",
    "forearm_L": "lowerarm_l",
    "hand_L": "hand_l",
    "upper_arm_R": "upperarm_r",
    "forearm_R": "lowerarm_r",
    "hand_R": "hand_r",
    "thigh_L": "thigh_l",
    "shin_L": "calf_l",
    "foot_L": "foot_l",
    "thigh_R": "thigh_r",
    "shin_R": "calf_r",
    "foot_R": "foot_r",
}
# source bone -> its child whose head defines the bone's rest direction
SRC_CHILD = {
    "pelvis": "spine_01", "spine_02": "spine_03", "spine_04": "spine_05",
    "neck_01": "head", "head": None,
    "upperarm_l": "lowerarm_l", "lowerarm_l": "hand_l", "hand_l": "middle_01_l",
    "upperarm_r": "lowerarm_r", "lowerarm_r": "hand_r", "hand_r": "middle_01_r",
    "thigh_l": "calf_l", "calf_l": "foot_l", "foot_l": "ball_l",
    "thigh_r": "calf_r", "calf_r": "foot_r", "foot_r": "ball_r",
}

# (action name, file, loop, in_place, src_start, src_end)  src_start/end = source frame index (None = whole clip)
# 切片依据（tools 目录下 analyze 脚本实测的脚速/手速峰值）：
#   Walk   f94..f124 (30f = 1.25s 一个双步循环, 实测 1.22 m/s)
#   Run    f65..f86  (21f = 0.875s 一个双步循环, 实测 2.68 m/s)
#   Punch1 f8..f18   (左刺拳：f14 完全伸展 = 0.25s 命中帧)
#   Punch2 f16..f30  (右重拳：f22 完全伸展 = 0.25s 命中帧)
#   Attack1 f10..f32 (动捕挥剑斜劈：f21 挥速峰值 = 0.458s 命中帧, 切片长 0.92s)
# 同名覆盖 hero.glb 里旧的脚本硬摆 Walk / Run / Punch1 / Punch2
CLIPS = [
    ("Walk", "walk_forward_take0.glb", True, True, 94, 124),
    ("Run", "jog_forward_take1.glb", True, True, 65, 86),
    ("Punch1", "punch_combo_take9.glb", False, True, 8, 18),
    ("Punch2", "punch_combo_take9.glb", False, True, 16, 30),
    ("Attack1", "sword_slash_take3.glb", False, True, 10, 32),
    ("Mocap_SwordSlash", "sword_slash_take3.glb", False, True, None, None),
    ("Mocap_DodgeRoll", "dodge_roll_take0.glb", False, True, None, None),
]


def new_action(arm, name):
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    ad = arm.animation_data
    ad.action = act
    if hasattr(act, "slots"):
        slot = act.slots[0] if len(act.slots) else act.slots.new(id_type="OBJECT", name=arm.name)
        try:
            ad.action_slot = slot
        except Exception as e:
            print("SLOT_ASSIGN_FAIL", e)
    return act


def import_glb(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    return [o for o in bpy.data.objects if o not in before]


def bone_rest_world_mat(arm, bone_name):
    return arm.matrix_world @ arm.data.bones[bone_name].matrix_local


def world_head(arm, bone_name):
    return arm.matrix_world @ arm.data.bones[bone_name].head_local


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    do_preview = "--preview" in argv
    only = None
    for a in argv:
        if a.startswith("--only="):
            only = set(a.split("=", 1)[1].split(","))

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = 24
    bpy.ops.import_scene.gltf(filepath=HERO_GLB)
    hero_arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    hero_meshes = [o for o in bpy.data.objects if o.type == "MESH" and o.parent == hero_arm]
    print("HERO_RIG", hero_arm.name, "bones", len(hero_arm.data.bones), "meshes", [m.name for m in hero_meshes], flush=True)

    # hero rest data (armature world assumed identity; still use matrix_world)
    H_REST = {b.name: (hero_arm.matrix_world @ b.matrix_local).to_3x3().normalized() for b in hero_arm.data.bones}
    H_REST_MAT = {b.name: (hero_arm.matrix_world @ b.matrix_local) for b in hero_arm.data.bones}
    # rest direction per hero bone (head -> child head / tail)
    h_parent = {b.name: (b.parent.name if b.parent else None) for b in hero_arm.data.bones}
    H_DIR = {}
    for b in hero_arm.data.bones:
        if b.name == "root":
            continue
        H_DIR[b.name] = (hero_arm.matrix_world @ b.tail_local - hero_arm.matrix_world @ b.head_local).normalized()
    # hero local rest relative to parent (4x4, armature space)
    H_RLP = {}
    for b in hero_arm.data.bones:
        m = hero_arm.matrix_world @ b.matrix_local
        if b.parent:
            pm = hero_arm.matrix_world @ b.parent.matrix_local
            H_RLP[b.name] = pm.inverted() @ m
        else:
            H_RLP[b.name] = m

    order = []
    def walk(b):
        order.append(b.name)
        for c in b.children:
            walk(c)
    for b in hero_arm.data.bones:
        if b.parent is None:
            walk(b)

    for pb in hero_arm.pose.bones:
        pb.rotation_mode = "QUATERNION"

    for clip_spec in CLIPS:
        clip_name, fname, loop, in_place, src_a, src_b = clip_spec
        if only and clip_name not in only:
            continue
        path = os.path.join(MOCAP_DIR, fname)
        if not os.path.exists(path):
            print("MISSING", path, flush=True)
            continue
        new_objs = import_glb(path)
        src_arm = next(o for o in new_objs if o.type == "ARMATURE")
        src_mesh = [o for o in new_objs if o.type == "MESH"]
        src_act = src_arm.animation_data.action if src_arm.animation_data else None
        # scene fps was 24 before import; sample by frame range
        f0, f1 = src_act.frame_range
        n_src = int(round(f1 - f0))
        s0 = 0 if src_a is None else int(src_a)
        s1 = n_src if src_b is None else int(src_b)
        n_frames = s1 - s0
        print("SRC", clip_name, fname, "frames", f0, f1, "n", n_src, "slice", s0, s1, "len", n_frames, flush=True)

        # source rest data
        S_REST = {b.name: (src_arm.matrix_world @ b.matrix_local).to_3x3().normalized() for b in src_arm.data.bones}
        S_REST_POS = {b.name: world_head(src_arm, b.name) for b in src_arm.data.bones}
        S_DIR = {}
        for sb in SRC_CHILD:
            if sb in S_REST_POS:
                ch = SRC_CHILD[sb]
                if ch is not None and ch in S_REST_POS and (S_REST_POS[ch] - S_REST_POS[sb]).length > 1e-4:
                    S_DIR[sb] = (S_REST_POS[ch] - S_REST_POS[sb]).normalized()
        # align rotation C_b
        C = {}
        for hb, sb in BONE_MAP.items():
            if sb in S_DIR and hb in H_DIR:
                a = H_DIR[hb]
                bdir = S_DIR[sb]
                q = a.rotation_difference(bdir)
                C[hb] = q.to_matrix()
            else:
                C[hb] = Matrix.Identity(3)
        # fallback for head: use neck dir
        if "head" in BONE_MAP and BONE_MAP["head"] not in S_DIR:
            pass

        hips_world_rest = S_REST_POS["pelvis"]
        scale = (world_head(hero_arm, "hips").z - world_head(hero_arm, "root").z) / max(1e-4, hips_world_rest.z - S_REST_POS["root"].z)
        print("  scale %.3f" % scale, flush=True)

        old_act = bpy.data.actions.get(clip_name)
        if old_act is not None:
            # 同名旧动作（hero.glb 里脚本硬摆的 Walk/Run/Punch1/Punch2）由动捕切片替换
            if hero_arm.animation_data and hero_arm.animation_data.action == old_act:
                hero_arm.animation_data.action = None
            bpy.data.actions.remove(old_act)
        act = new_action(hero_arm, clip_name)
        for k in range(n_frames + 1):
            f_src = f0 + s0 + k  # both 24 fps
            scene.frame_set(int(math.floor(f_src)), subframe=f_src - math.floor(f_src))
            deps = bpy.context.evaluated_depsgraph_get()
            src_eval = src_arm.evaluated_get(deps)
            pose_rot = {}
            for hb, sb in BONE_MAP.items():
                if sb not in src_eval.pose.bones:
                    continue
                m = src_arm.matrix_world @ src_eval.pose.bones[sb].matrix
                pose_rot[hb] = m.to_3x3().normalized()
            pel = src_arm.matrix_world @ src_eval.pose.bones["pelvis"].matrix
            pel_pos = pel.translation.copy()
            dz = (pel_pos.z - hips_world_rest.z) * scale
            if not in_place:
                dxy = Vector((pel_pos.x - hips_world_rest.x, pel_pos.y - hips_world_rest.y, 0.0)) * scale
            else:
                dxy = Vector((0, 0, 0))

            # compute world rotations for all hero bones (unmapped -> follow parent rest)
            w_rot = {}
            w_mat = {}
            for bname in order:
                pb = hero_arm.pose.bones[bname]
                parent = h_parent[bname]
                P = w_mat[parent] if parent else Matrix.Identity(4)
                base = P @ H_RLP[bname]
                if bname in BONE_MAP and bname in pose_rot:
                    R_rest_src = S_REST[BONE_MAP[bname]]
                    D = pose_rot[bname] @ R_rest_src.inverted()
                    R_w = D @ (C[bname] @ H_REST[bname]) if False else (D @ C[bname] @ H_REST[bname])
                elif bname == "root":
                    R_w = H_REST[bname]
                else:
                    # unmapped (ponytail/cape): stay with parent pose rotation * rest local rot
                    R_w = (P.to_3x3().normalized() @ H_RLP[bname].to_3x3().normalized())
                pos = base.translation.copy()
                if bname == "hips":
                    pos = base.translation + dxy + Vector((0, 0, dz))
                desired = Matrix.Translation(pos) @ R_w.to_4x4()
                basis = base.inverted() @ desired
                loc, rot, scl = basis.decompose()
                pb.location = loc
                pb.rotation_quaternion = rot
                w_mat[bname] = desired
                w_rot[bname] = R_w

            for pb in hero_arm.pose.bones:
                pb.keyframe_insert("rotation_quaternion", frame=k)
                if pb.name == "hips":
                    pb.keyframe_insert("location", frame=k)
        # clean up imported source objects
        for o in new_objs:
            bpy.data.objects.remove(o, do_unlink=True)
        if src_act and src_act.users == 0:
            bpy.data.actions.remove(src_act)
        print("RETARGETED", clip_name, "frames", 1, n_frames + 1, flush=True)

    # reset pose
    hero_arm.animation_data.action = None
    for pb in hero_arm.pose.bones:
        pb.location = Vector((0, 0, 0))
        pb.rotation_quaternion = Quaternion((1, 0, 0, 0))

    # export
    out_dir = os.path.join(PROJ, "assets", "models")
    for o in bpy.data.objects:
        o.select_set(False)
    hero_arm.select_set(True)
    for m in hero_meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = hero_arm
    out_path = os.path.join(out_dir, OUT_NAME)
    bpy.ops.export_scene.gltf(
        filepath=out_path.replace("\\", "/"),
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_yup=True,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_force_sampling=True,
        export_frame_range=False,
        export_optimize_animation_size=False,
        export_anim_single_armature=True,
        export_skins=True,
    )
    print("EXPORTED", out_path, os.path.getsize(out_path), flush=True)
    print("ACTIONS", sorted(a.name for a in bpy.data.actions), flush=True)


if __name__ == "__main__":
    main()


