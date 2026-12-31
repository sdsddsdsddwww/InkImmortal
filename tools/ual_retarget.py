"""Retarget Quaternius UAL1 + UAL2 (CC0 1.0, via IAFahim/humanoid-clips FBX) onto
Ink Immortal's hero rig, preserving all existing actions in MOCAP_SRC.

Usage:
  set MOCAP_SRC=hero_ml.glb & set MOCAP_OUT=hero_ml.glb
  blender.exe --background --factory-startup --python tools/ual_retarget.py -- [--preview]
"""
import os
import sys
import math

import bpy
from mathutils import Vector, Matrix, Quaternion

HERE = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.dirname(HERE)
MODEL_DIR = os.path.join(PROJ, "assets", "models")
MOCAP_SRC = os.environ.get("MOCAP_SRC", "hero_ml.glb")
MOCAP_OUT = os.environ.get("MOCAP_OUT", "hero_ml.glb")
UAL_DIR = r"E:\GODOT\downloads\gh_assets\src\clips\IAFahim-humanoid-clips-da6b217\com.humanoid.clips\Models"
PREVIEW_DIR = r"E:\GODOT\temp\ual_preview"

BONE_MAP = {
    "hips": "pelvis",
    "spine": "spine_01",
    "chest": "spine_03",
    "neck": "neck_01",
    "head": "Head",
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
SRC_CHILD = {
    "pelvis": "spine_01", "spine_01": "spine_02", "spine_03": "neck_01",
    "neck_01": "Head", "Head": None,
    "upperarm_l": "lowerarm_l", "lowerarm_l": "hand_l", "hand_l": "middle_01_l",
    "upperarm_r": "lowerarm_r", "lowerarm_r": "hand_r", "hand_r": "middle_01_r",
    "thigh_l": "calf_l", "calf_l": "foot_l", "foot_l": "ball_l",
    "thigh_r": "calf_r", "calf_r": "foot_r", "foot_r": "ball_r",
}

# (out_name, fbx_index(1|2), src_action_name, loop, in_place, f_start, f_end)  f_start/f_end = 源 30fps 帧号(None=全段)
CLIPS = [
    ("U_Spell_Enter", 1, "Spell_Simple_Enter", False, True, None, None),
    ("U_Spell_Shoot", 1, "Spell_Simple_Shoot", False, True, None, None),
    ("U_Spell_Idle", 1, "Spell_Simple_Idle_Loop", True, True, None, None),
    ("U_Roll", 1, "Roll", False, True, 1, 34),
    ("U_Interact", 1, "Interact", False, True, None, None),
    ("U_Consume", 2, "Consume", False, True, None, None),
    ("U_Lantern_Idle", 2, "Idle_Lantern_Loop", True, True, None, None),
    ("U_Sword_RegA", 2, "Sword_Regular_A", False, True, None, None),
    ("U_Sword_RegB", 2, "Sword_Regular_B", False, True, None, None),
    ("U_Sword_RegC", 2, "Sword_Regular_C", False, True, 1, 38),
    ("U_Sword_Heavy", 2, "Sword_Heavy_Combo", False, True, 1, 46),
    ("U_Sword_Dash", 2, "Sword_Dash", False, True, None, None),
    ("U_Sword_Block", 2, "Sword_Block", False, True, None, None),
    ("U_Melee_Hook", 2, "Melee_Hook", False, True, None, None),
    ("U_Throw", 2, "OverhandThrow", False, True, None, None),
    ("U_Ninja_Start", 2, "NinjaJump_Start", False, True, None, None),
    ("U_Ninja_Land", 2, "NinjaJump_Land", False, True, None, None),
    ("U_ChestOpen", 2, "Chest_Open", False, True, None, None),
    ("U_IdleArms", 2, "Idle_FoldArms_Loop", True, True, None, None),
]


def new_action(arm, name):
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    ad = arm.animation_data
    if ad is None:
        ad = arm.animation_data_create()
    ad.action = act
    if hasattr(act, "slots") and len(act.slots) > 0:
        try:
            ad.action_slot = act.slots[0]
        except Exception as e:
            print("SLOT_ASSIGN_FAIL", name, e)
    return act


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
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODEL_DIR, MOCAP_SRC))
    hero_arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    hero_meshes = [o for o in hero_arm.children_recursive if o.type == "MESH"]
    if not hero_meshes:
        hero_meshes = [o for o in bpy.data.objects if o.type == "MESH" and o.parent == hero_arm]
    # ensure every imported action (existing 20) is retained on export
    for a in bpy.data.actions:
        a.use_fake_user = True
    existing_names = [a.name for a in bpy.data.actions]
    print("TARGET", MOCAP_SRC, "existing actions:", len(existing_names), sorted(existing_names), flush=True)

    # import both UAL FBX
    src_arms = {}
    src_actions = {1: {}, 2: {}}
    for idx, fn in ((1, "UAL1_Standard.fbx"), (2, "UAL2_Standard.fbx")):
        before_o = set(bpy.data.objects)
        before_a = set(bpy.data.actions)
        bpy.ops.import_scene.fbx(filepath=os.path.join(UAL_DIR, fn))
        new_o = [o for o in bpy.data.objects if o not in before_o]
        arm = next(o for o in new_o if o.type == "ARMATURE")
        # hide source meshes from view so they never interfere
        for o in new_o:
            if o.type == "MESH":
                o.hide_render = True
                o.hide_viewport = True
        src_arms[idx] = arm
        for a in bpy.data.actions:
            if a not in before_a:
                short = a.name.split("|")[-1]
                src_actions[idx][short] = a
        print("UAL%d loaded arm=%s actions=%d" % (idx, arm.name, len(src_actions[idx])), flush=True)

    # sampling fps = UAL native 30 fps
    scene.render.fps = 30

    H_REST = {b.name: (hero_arm.matrix_world @ b.matrix_local).to_3x3().normalized() for b in hero_arm.data.bones}
    H_RLP = {}
    for b in hero_arm.data.bones:
        m = hero_arm.matrix_world @ b.matrix_local
        if b.parent:
            pm = hero_arm.matrix_world @ b.parent.matrix_local
            H_RLP[b.name] = pm.inverted() @ m
        else:
            H_RLP[b.name] = m
    h_parent = {b.name: (b.parent.name if b.parent else None) for b in hero_arm.data.bones}
    H_DIR = {}
    for b in hero_arm.data.bones:
        if b.name == "root":
            continue
        H_DIR[b.name] = (hero_arm.matrix_world @ b.tail_local - hero_arm.matrix_world @ b.head_local).normalized()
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

    hero_hips_h = world_head(hero_arm, "hips").z
    if hero_arm.animation_data is None:
        hero_arm.animation_data_create()
    for tr in hero_arm.animation_data.nla_tracks:
        tr.mute = True

    # 参考姿态重定向：以 UAL1 `Idle_Loop` 第 20 帧（自然垂手站立）作为双方共同参考系。
    # 两套 UAL 骨骼静息矩阵一致（同 UAL Standard 骨架），参考系可对 arm1/arm2 共用。
    a1 = src_arms[1]
    idle_act = src_actions[1]["Idle_Loop"]
    a1.animation_data.action = idle_act
    if hasattr(idle_act, "slots") and len(idle_act.slots) > 0:
        a1.animation_data.action_slot = idle_act.slots[0]
    scene.frame_set(20)
    deps = bpy.context.evaluated_depsgraph_get()
    a1_eval = a1.evaluated_get(deps)
    REF_ROT = {}
    REF_HEAD = {}
    for b in a1.data.bones:
        pb = a1_eval.pose.bones[b.name]
        REF_ROT[b.name] = (a1.matrix_world @ pb.matrix).to_3x3().normalized()
        REF_HEAD[b.name] = a1.matrix_world @ pb.head
    pel_ref_z = REF_HEAD["pelvis"].z
    hero_hips_ref_z = world_head(hero_arm, "hips").z

    lower_bones_a2 = {b.name.lower(): b.name for b in src_arms[2].data.bones}
    MAP_REAL = {}
    for hb, sb_req in BONE_MAP.items():
        MAP_REAL[hb] = sb_req if sb_req in REF_ROT else lower_bones_a2.get(sb_req.lower(), sb_req)
    # C: align hero rest bone direction to source reference bone direction
    S_DIR_REF = {}
    for hb, sb in MAP_REAL.items():
        ch_req = SRC_CHILD.get(sb, None)
        # find real child name via case-insensitive
        ch_name = None
        if ch_req:
            for k in REF_HEAD:
                if k.lower() == ch_req.lower():
                    ch_name = k
                    break
        if ch_name and ch_name in REF_HEAD and (REF_HEAD[ch_name] - REF_HEAD[sb]).length > 1e-4:
            S_DIR_REF[hb] = (REF_HEAD[ch_name] - REF_HEAD[sb]).normalized()
        else:
            # fallback: source bone own tail-head direction in reference pose
            bb = a1.data.bones[sb]
            tail_w = a1.matrix_world @ (a1_eval.pose.bones[sb].tail)
            S_DIR_REF[hb] = (tail_w - REF_HEAD[sb]).normalized()
    C = {}
    for hb, sb in MAP_REAL.items():
        if hb in H_DIR and S_DIR_REF[hb].length > 1e-5:
            C[hb] = H_DIR[hb].rotation_difference(S_DIR_REF[hb]).to_matrix()
        else:
            C[hb] = Matrix.Identity(3)
    hips_scale = hero_hips_ref_z / max(1e-4, pel_ref_z)
    print("REF_FRAME hips_ref_z=%.3f hero_hips=%.3f hips_scale=%.3f" % (pel_ref_z, hero_hips_ref_z, hips_scale), flush=True)

    done_clips = []
    for out_name, fidx, src_name, loop, in_place, fs_req, fe_req in CLIPS:
        if only and out_name not in only:
            continue
        act_src = src_actions[fidx].get(src_name)
        if act_src is None:
            print("MISSING_CLIP", out_name, src_name, flush=True)
            continue
        s_arm = src_arms[fidx]
        ad = s_arm.animation_data
        ad.action = act_src
        if hasattr(act_src, "slots") and len(act_src.slots) > 0:
            ad.action_slot = act_src.slots[0]
        f0, f1 = act_src.frame_range
        s0 = max(int(round(f0)), fs_req) if fs_req is not None else int(round(f0))
        s1 = min(int(round(f1)), fe_req) if fe_req is not None else int(round(f1))
        step = 2 if (s1 - s0) > 95 else 1
        src_frames = list(range(s0, s1 + 1, step))
        if src_frames[-1] != s1:
            src_frames.append(s1)

        old_act = bpy.data.actions.get(out_name)
        if old_act is not None:
            if hero_arm.animation_data and hero_arm.animation_data.action == old_act:
                hero_arm.animation_data.action = None
            bpy.data.actions.remove(old_act)
        new_action(hero_arm, out_name)

        for k, fs in enumerate(src_frames):
            scene.frame_set(int(math.floor(fs)), subframe=fs - math.floor(fs))
            deps = bpy.context.evaluated_depsgraph_get()
            src_eval = s_arm.evaluated_get(deps)
            pose_rot = {}
            pose_head = {}
            for hb, sb in MAP_REAL.items():
                if sb in src_eval.pose.bones:
                    m = s_arm.matrix_world @ src_eval.pose.bones[sb].matrix
                    pose_rot[hb] = m.to_3x3().normalized()
                    pose_head[hb] = s_arm.matrix_world @ src_eval.pose.bones[sb].head
            pel_m = s_arm.matrix_world @ src_eval.pose.bones["pelvis"].matrix
            dz = (pel_m.translation.z - pel_ref_z) * hips_scale
            dxy = Vector((0, 0, 0))

            w_mat = {}
            for bname in order:
                pb = hero_arm.pose.bones[bname]
                parent = h_parent[bname]
                P = w_mat[parent] if parent else Matrix.Identity(4)
                base = P @ H_RLP[bname]
                if bname in MAP_REAL and bname in pose_rot:
                    sb = MAP_REAL[bname]
                    D = pose_rot[bname] @ REF_ROT[sb].inverted()
                    R_w = D @ C[bname] @ H_REST[bname]
                elif bname == "root":
                    R_w = H_REST[bname]
                else:
                    R_w = P.to_3x3().normalized() @ H_RLP[bname].to_3x3().normalized()
                pos = base.translation.copy()
                if bname == "hips":
                    pos = base.translation + Vector((0, 0, dz))
                desired = Matrix.Translation(pos) @ R_w.to_4x4()
                basis = base.inverted() @ desired
                loc, rot, _ = basis.decompose()
                pb.location = loc
                pb.rotation_quaternion = rot
                w_mat[bname] = desired

            for pb in hero_arm.pose.bones:
                pb.keyframe_insert("rotation_quaternion", frame=k)
                if pb.name == "hips":
                    pb.keyframe_insert("location", frame=k)
        hero_arm.animation_data.action = None
        print("RETARGETED %s <- %s src_frames=%d..%d baked=%d" % (out_name, src_name, s0, s1, len(src_frames)), flush=True)
        done_clips.append(out_name)

    # reset pose before export & preview
    hero_arm.animation_data.action = None
    for pb in hero_arm.pose.bones:
        pb.location = Vector((0, 0, 0))
        pb.rotation_quaternion = Quaternion((1, 0, 0, 0))

    # 清理所有非主角保留动作（原始 20 + 新烘焙的 U_*），防止 Blender ACTIONS 导出把 FBX 原始动作带进 GLB
    keep_names = set(existing_names) | set(done_clips)
    for a in list(bpy.data.actions):
        if a.name not in keep_names:
            bpy.data.actions.remove(a)
    # 同时把主角保留动作绑定到 NLA / fake_user，确保 glTF ACTIONS 模式全数导出
    for a in bpy.data.actions:
        a.use_fake_user = True

    out_path = os.path.join(MODEL_DIR, MOCAP_OUT)
    for o in bpy.data.objects:
        o.select_set(False)
    hero_arm.select_set(True)
    for m in hero_meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = hero_arm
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
    print("EXPORTED", out_path, os.path.getsize(out_path), "total_actions", len(bpy.data.actions), flush=True)

    if do_preview:
        os.makedirs(PREVIEW_DIR, exist_ok=True)
        # remove source meshes/armatures from render scene for clean hero previews
        for o in list(bpy.data.objects):
            if o != hero_arm and (o.type == "MESH" and o not in hero_meshes or o.type == "ARMATURE" and o != hero_arm):
                bpy.data.objects.remove(o, do_unlink=True)
        scene.render.fps = 30
        cam_data = bpy.data.cameras.new("cam")
        cam = bpy.data.objects.new("cam", cam_data)
        scene.collection.objects.link(cam)
        scene.camera = cam
        cam.location = (2.3, -3.5, 1.55)
        d = Vector((0, 0, 0.95)) - cam.location
        cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
        cam_data.lens = 42
        sun_data = bpy.data.lights.new("sun", "SUN")
        sun_data.energy = 4.0
        sun = bpy.data.objects.new("sun", sun_data)
        scene.collection.objects.link(sun)
        sun.rotation_euler = (math.radians(55), math.radians(10), math.radians(30))
        scene.world = bpy.data.worlds.new("w")
        scene.world.use_nodes = True
        scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.22, 0.24, 0.30, 1)
        scene.render.engine = "BLENDER_EEVEE_NEXT"
        scene.render.resolution_x = 320
        scene.render.resolution_y = 380
        scene.render.image_settings.file_format = "PNG"
        for cn in done_clips:
            act = bpy.data.actions.get(cn)
            if act is None:
                continue
            ad = hero_arm.animation_data
            ad.action = act
            if hasattr(act, "slots") and len(act.slots) > 0:
                ad.action_slot = act.slots[0]
            f0, f1 = act.frame_range
            for i in range(4):
                f = f0 + (f1 - f0) * (0.2 + 0.27 * i)
                scene.frame_set(int(round(f)))
                scene.render.filepath = os.path.join(PREVIEW_DIR, "%s_%d.png" % (cn, i))
                bpy.ops.render.render(write_still=True)
            print("PREVIEWED", cn, flush=True)


if __name__ == "__main__":
    main()
