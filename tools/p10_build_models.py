# -*- coding: utf-8 -*-
# P10 角色/敌人/Boss 专业建模与动捕重定向管线 (Blender 4.5)
# 用法: blender -b --python p10_build_models.py -- <group: heroes|enemies|bosses|props>
import bpy, os, sys, math
from mathutils import Vector, Matrix, Quaternion
import numpy as np

ROOT = r"E:\GODOT\InkImmortal"
CAND = r"E:\GODOT\dl_p10\cand"
PROPS = r"E:\GODOT\dl_p10\props"
TEXOUT = r"E:\GODOT\dl_p10\tex_out"
PREV = r"E:\GODOT\dl_p10\preview"
SRC_HERO = os.path.join(ROOT, "assets", "models", "hero_ml.glb")
KK_GLTF = r"E:\GODOT\dl_p10\kk_adv\KayKit-Character-Pack-Adventures-1.0-main\addons\kaykit_character_pack_adventures\Assets\gltf"
OUT_DIR = os.path.join(ROOT, "assets", "models", "p10")
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(PREV, exist_ok=True)

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["none"]
GROUP = argv[0]

# hero_ml 源骨 -> 目标骨映射 (target_bone -> source_bone)
MAP_T2S = {
    "hips": "hips", "spine": "spine", "chest": "chest",
    "neck": "neck", "head": "head",
    "upper_arm_L": "upper_arm_L", "forearm_L": "forearm_L", "hand_L": "hand_L",
    "thigh_L": "thigh_L", "shin_L": "shin_L", "foot_L": "foot_L",
    "upper_arm_R": "upper_arm_R", "forearm_R": "forearm_R", "hand_R": "hand_R",
    "thigh_R": "thigh_R", "shin_R": "shin_R", "foot_R": "foot_R",
}
BONE_RENAME = {
    "Root": "root", "Hip": "hips", "Spine01": "spine", "Spine02": "chest",
    "NeckTwist01": "neck", "Head": "head",
    "L_Upperarm": "upper_arm_L", "L_Forearm": "forearm_L", "L_Hand": "hand_R_unused".replace("_unused", "") if False else "hand_L",
    "L_Thigh": "thigh_L", "L_Calf": "shin_L", "L_Foot": "foot_L",
    "R_Upperarm": "upper_arm_R", "R_Forearm": "forearm_R", "R_Hand": "hand_R",
    "R_Thigh": "thigh_R", "R_Calf": "shin_R", "R_Foot": "foot_R",
}
LOOP_ANIMS = {"Idle", "Walk", "Run", "Meditate", "U_IdleArms", "U_Lantern_Idle", "U_Spell_Idle", "U_Sword_RegA", "U_Sword_RegB", "U_Sword_RegC"}


def clean_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def import_glb(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path.replace("\\", "/"))
    new_objs = [o for o in bpy.data.objects if o not in before]
    arms = [o for o in new_objs if o.type == "ARMATURE"]
    meshes = [o for o in new_objs if o.type == "MESH"]
    return arms, meshes, new_objs


def normalize_model(arm, meshes, target_h=1.80):
    arm.animation_data_clear() if arm.animation_data else None
    for o in meshes:
        if o.animation_data:
            o.animation_data_clear()
    arm.data.pose_position = "REST"
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for m in meshes:
        ev = m.evaluated_get(dg)
        me = ev.to_mesh()
        for v in me.vertices:
            pts.append(m.matrix_world @ v.co)
        ev.to_mesh_clear()
    xs = [p.x for p in pts]; ys = [p.y for p in pts]; zs = [p.z for p in pts]
    h = max(zs) - min(zs)
    cx = (max(xs) + min(xs)) * 0.5
    cy = (max(ys) + min(ys)) * 0.5
    s = target_h / max(h, 1e-5)
    M = Matrix.Translation(Vector((-cx * s, -cy * s, -min(zs) * s))) @ Matrix.Scale(s, 4)
    # 解除网格与骨架父子，统一变换后 apply
    all_objs = list({arm, *meshes})
    for o in all_objs:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
    for o in all_objs:
        o.matrix_world = M @ o.matrix_world
    bpy.ops.object.select_all(action="DESELECT")
    for o in all_objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # 重新把网格挂回骨架对象（SkinnedMesh 保持原 bind 数据；非 SkinnedMesh 不用挂）
    bpy.context.view_layer.update()


def world_head(arm, bname):
    return arm.matrix_world @ arm.data.bones[bname].head_local


def bone_dir_from_child(arm, bname, child_hint=None):
    bb = arm.data.bones[bname]
    cname = None
    if child_hint and child_hint in arm.data.bones:
        cname = child_hint
    else:
        for c in bb.children:
            if "Twist" not in c.name and c.name != "Pelvis":
                cname = c.name
                break
        if cname is None and len(bb.children) > 0:
            cname = bb.children[0].name
    h = world_head(arm, bname)
    if cname:
        return (world_head(arm, cname) - h).normalized()
    t = arm.matrix_world @ bb.tail_local
    return (t - h).normalized()


def make_action(arm, name):
    # 绝不删除同名旧 Action（可能是正在采样的源动作！），用独立引用记录
    act = bpy.data.actions.new(name)
    ad = arm.animation_data if arm.animation_data else arm.animation_data_create()
    ad.action = act
    if hasattr(act, "slots") and len(act.slots) == 0:
        slot = act.slots.new(id_type="OBJECT", name=name)
    else:
        slot = act.slots[0] if hasattr(act, "slots") and len(act.slots) > 0 else None
    if slot is not None and hasattr(ad, "action_slot"):
        ad.action_slot = slot
    act["p10_target"] = True
    act["p10_clean"] = name
    return act


def retarget_all(tgt_arm, target_h=1.80):
    # 在导入源模型前记录当前 actions，避免混淆
    pre_actions = set(bpy.data.actions)
    s_arms, s_meshes, _ = import_glb(SRC_HERO)
    s_arm = s_arms[0]
    src_actions = {a.name: a for a in bpy.data.actions if a not in pre_actions}
    # 规范化目标静息骨架高度与脚底对齐
    tgt_meshes = [o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() == tgt_arm]
    normalize_model(tgt_arm, tgt_meshes, target_h)
    tgt_arm.data.pose_position = "REST"
    s_arm.data.pose_position = "REST"
    if s_arm.animation_data:
        s_arm.animation_data.action = None
    for pb in s_arm.pose.bones:
        pb.location = Vector((0, 0, 0))
        pb.rotation_quaternion = Quaternion((1, 0, 0, 0))
    bpy.context.view_layer.update()
    # 参考测量完成后必须切回 POSE 姿态模式，否则采样到的全是绑定静止帧！
    s_arm.data.pose_position = "POSE"
    tgt_arm.data.pose_position = "POSE"
    bpy.context.view_layer.update()

    # 源参考（自然站静息，hip 位移按髋高缩放）
    s_rest_hip = world_head(s_arm, "hips")
    for old_bn, new_bn in BONE_RENAME.items():
        if old_bn in tgt_arm.data.bones and new_bn not in tgt_arm.data.bones:
            tgt_arm.data.bones[old_bn].name = new_bn
    t_rest_hip = world_head(tgt_arm, "hips")
    hip_ratio = t_rest_hip.z / max(0.1, s_rest_hip.z)

    S_REST_R = {}; S_DIR = {}
    for tb, sb in MAP_T2S.items():
        sb_b = s_arm.data.bones[sb]
        S_REST_R[sb] = (s_arm.matrix_world @ sb_b.matrix_local).to_3x3().normalized()
        S_DIR[sb] = bone_dir_from_child(s_arm, sb)

    T_REST_R = {}; T_RLP = {}; T_DIR = {}; C = {}
    h_parent = {}; order = []
    def walk(b):
        order.append(b.name)
        h_parent[b.name] = b.parent.name if b.parent else None
        m = b.matrix_local
        T_RLP[b.name] = (b.parent.matrix_local.inverted() @ m) if b.parent else m.copy()
        T_REST_R[b.name] = m.to_3x3().normalized()
        for c in b.children:
            walk(c)
    for b in tgt_arm.data.bones:
        if b.parent is None:
            walk(b)
    child_hint = {
        "hips": "spine", "spine": "chest", "chest": "neck",
        "neck": "head", "upper_arm_L": "forearm_L", "forearm_L": "hand_L",
        "thigh_L": "shin_L", "shin_L": "foot_L", "foot_L": "L_ToeBase",
        "upper_arm_R": "forearm_R", "forearm_R": "hand_R",
        "thigh_R": "shin_R", "shin_R": "foot_R", "foot_R": "R_ToeBase",
    }
    for tb in MAP_T2S:
        T_DIR[tb] = bone_dir_from_child(tgt_arm, tb, child_hint.get(tb))
        C[tb] = T_DIR[tb].rotation_difference(S_DIR[MAP_T2S[tb]]).to_matrix()

    for pb in tgt_arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    ad_t = tgt_arm.animation_data if tgt_arm.animation_data else tgt_arm.animation_data_create()
    scene = bpy.context.scene
    done = []
    for name, act_src in sorted(src_actions.items(), key=lambda kv: kv[0]):
        sad = s_arm.animation_data if s_arm.animation_data else s_arm.animation_data_create()
        sad.action = act_src
        if hasattr(act_src, "slots") and len(act_src.slots) > 0 and hasattr(sad, "action_slot"):
            sad.action_slot = act_src.slots[0]
        f0, f1 = act_src.frame_range
        s0, s1 = int(math.floor(f0)), int(math.ceil(f1))
        # 30fps 原始采样，过长片段隔帧
        step = 2 if (s1 - s0) > 110 else 1
        src_frames = list(range(s0, s1 + 1, step))
        if src_frames[-1] != s1:
            src_frames.append(s1)

        act = make_action(tgt_arm, name)
        n_fr = len(src_frames)
        for k, fs in enumerate(src_frames):
            scene.frame_set(fs)
            deps = bpy.context.evaluated_depsgraph_get()
            s_ev = s_arm.evaluated_get(deps)
            pose_rot = {}; pose_head = {}
            for tb, sb in MAP_T2S.items():
                m = s_arm.matrix_world @ s_ev.pose.bones[sb].matrix
                pose_rot[tb] = m.to_3x3().normalized()
                pose_head[tb] = m.translation.copy()
            hip_dp = (pose_head["hips"] - s_rest_hip) * hip_ratio

            w_mat = {}
            for bname in order:
                P = w_mat[h_parent[bname]] if h_parent[bname] else Matrix.Identity(4)
                base = P @ T_RLP[bname]
                if bname in MAP_T2S:
                    D = pose_rot[bname] @ S_REST_R[MAP_T2S[bname]].inverted()
                    R_w = D @ C[bname] @ T_REST_R[bname]
                else:
                    R_w = P.to_3x3().normalized() @ T_RLP[bname].to_3x3().normalized()
                pos = base.translation.copy()
                if bname == "hips":
                    # 垂直重心沉降/起伏完整保留，水平重心平移乘以 0.8 防止漂移感
                    pos = pos + Vector((hip_dp.x * 0.8, hip_dp.y * 0.8, max(-0.42, min(0.28, hip_dp.z))))
                desired = Matrix.Translation(pos) @ R_w.to_4x4()
                basis = base.inverted() @ desired
                loc, rot, _ = basis.decompose()
                pb = tgt_arm.pose.bones[bname]
                pb.location = loc
                pb.rotation_quaternion = rot
                w_mat[bname] = desired

            frame_out = k
            for bname in order:
                pb = tgt_arm.pose.bones[bname]
                pb.keyframe_insert("rotation_quaternion", frame=frame_out)
                if bname == "hips":
                    pb.keyframe_insert("location", frame=frame_out)
        ad_t.action = None
        act.use_fake_user = True
        act["loop"] = name in LOOP_ANIMS
        done.append(act)
        print(f"RETARGET {name}: {n_fr}f ({n_fr/(30.0) if step==1 else n_fr*step/30.0:.2f}s)", flush=True)

    # 删除源对象与源动作，避免污染导出（按对象引用判断，不按名字）
    for o in list(s_meshes) + [s_arm]:
        try:
            bpy.data.objects.remove(o, do_unlink=True)
        except Exception:
            pass
    for a in list(bpy.data.actions):
        if a not in done:
            bpy.data.actions.remove(a)
    for a in done:
        a.use_fake_user = True
        # 源动作已删，此时恢复干净的动作名供 NLA Track 命名使用
        a.name = str(a.get("p10_clean", a.name))

    # 骨骼名已在烘焙前统一重命名


    # 复位姿态
    ad_t.action = None
    for pb in tgt_arm.pose.bones:
        pb.location = Vector((0, 0, 0))
        pb.rotation_quaternion = Quaternion((1, 0, 0, 0))
    tgt_arm.data.pose_position = "POSE"
    bpy.context.view_layer.update()
    return tgt_meshes, done


def replace_body_material(mesh_objs, base_img_path=None, metallic=0.04, rough=0.78, glow_trim=None):
    for m in mesh_objs:
        for mat in m.data.materials:
            if mat is None or not mat.use_nodes:
                continue
            nt = mat.node_tree
            bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if bsdf:
                bsdf.inputs["Metallic"].default_value = metallic
                bsdf.inputs["Roughness"].default_value = rough
                if "Specular IOR Level" in bsdf.inputs:
                    bsdf.inputs["Specular IOR Level"].default_value = 0.32
                if base_img_path:
                    tex = nt.nodes.new("ShaderNodeTexImage")
                    tex.image = bpy.data.images.load(base_img_path, check_existing=True)
                    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
            # 缩小超大贴图以减小 GLB 体积
            for n in nt.nodes:
                if n.type == "TEX_IMAGE" and n.image and (n.image.size[0] > 1024 or n.image.size[1] > 1024):
                    try:
                        n.image.scale(1024, 1024)
                    except Exception as e:
                        print("img scale err", e)


def make_glow_mat(name, color, strength=3.5):
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
    bsdf.inputs["Emission Strength"].default_value = strength
    bsdf.inputs["Roughness"].default_value = 0.25
    return mat


def make_solid_mat(name, color, metallic=0.5, rough=0.4):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough
    return mat


def normalize_weapon(path, target_len, grip_frac, is_scythe=False):
    arms, meshes, objs = import_glb(path)
    # 先记录本次导入的网格引用，再解绑父级、最后删除非网格节点
    w_meshes = [o for o in objs if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in w_meshes:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
    for o in list(objs):
        if o.type != "MESH":
            try:
                bpy.data.objects.remove(o, do_unlink=True)
            except Exception:
                pass
    meshes = w_meshes
    for o in meshes:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    w = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    w.rotation_euler = (0, 0, 0)
    w.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()

    me = w.data
    xs = [v.co.x for v in me.vertices]; ys = [v.co.y for v in me.vertices]; zs = [v.co.z for v in me.vertices]
    mn = Vector((min(xs), min(ys), min(zs)))
    mx = Vector((max(xs), max(ys), max(zs)))
    span_z = mx.z - mn.z
    grip_z = mn.z + span_z * grip_frac
    cx = (mx.x + mn.x) * 0.5 if not is_scythe else 0.0
    cy = (mx.y + mn.y) * 0.5
    s = target_len / max(span_z, 1e-5)
    M = Matrix.Translation(Vector((-cx * s, -cy * s, -grip_z * s))) @ Matrix.Scale(s, 4)
    me.transform(M)
    # 保证局部坐标干净
    bpy.context.view_layer.update()
    zs2 = [v.co.z for v in me.vertices]
    xs2 = [v.co.x for v in me.vertices]
    return w, (min(zs2), max(zs2), min(xs2), max(xs2))


def attach_to_bone(arm, child_obj, bone_name, desired_world):
    child_obj.parent = arm
    child_obj.parent_type = "BONE"
    child_obj.parent_bone = bone_name
    bpy.context.view_layer.update()
    pb = arm.pose.bones[bone_name]
    blen = arm.data.bones[bone_name].length
    basis = (arm.matrix_world @ pb.matrix @ Matrix.Translation((0, blen, 0))).inverted() @ desired_world
    child_obj.matrix_basis = basis
    bpy.context.view_layer.update()
    err = (child_obj.matrix_world.translation - desired_world.translation).length
    print(f"ATTACH {child_obj.name} -> {bone_name} pos_err={err:.5f}", flush=True)


def add_child_mesh(parent_obj, mesh, mat, name, local_pos=Vector((0, 0, 0))):
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(ob)
    if mat:
        ob.data.materials.append(mat)
    ob.parent = parent_obj
    ob.location = local_pos
    ob.matrix_parent_inverse = Matrix.Identity(4)
    # mesh transform identity, place at local_pos via ob.location
    ob.location = local_pos
    return ob


def make_cyl_mesh(r, z0, z1, segs=14):
    me = bpy.data.meshes.new("CylMesh")
    verts = []
    for z in (z0, z1):
        for i in range(segs):
            a = 2 * math.pi * i / segs
            verts.append((r * math.cos(a), r * math.sin(a), z))
    faces = []
    for i in range(segs):
        n = (i + 1) % segs
        faces.append((i, n, segs + n, segs + i))
    faces.append(tuple(range(segs - 1, -1, -1)))
    faces.append(tuple(range(segs, 2 * segs)))
    me.from_pydata(verts, [], faces)
    for poly in me.polygons:
        poly.use_smooth = True
    me.update()
    return me


def make_octa_mesh(r, h):
    me = bpy.data.meshes.new("OctaMesh")
    verts = [(0, 0, h), (r, 0, 0), (0, r, 0), (-r, 0, 0), (0, -r, 0), (0, 0, -h * 0.55)]
    faces = [(0,1,2),(0,2,3),(0,3,4),(0,4,1),(5,2,1),(5,3,2),(5,4,3),(5,1,4)]
    me.from_pydata(verts, [], faces)
    me.update()
    return me


def make_torus_mesh(R, r, segs=24, rsegs=8):
    me = bpy.data.meshes.new("TorusMesh")
    verts = []
    for i in range(segs):
        a = 2 * math.pi * i / segs
        for j in range(rsegs):
            b = 2 * math.pi * j / rsegs
            rr = R + r * math.cos(b)
            verts.append((rr * math.cos(a), rr * math.sin(a), r * math.sin(b)))
    faces = []
    for i in range(segs):
        ni = (i + 1) % segs
        for j in range(rsegs):
            nj = (j + 1) % rsegs
            faces.append((i*rsegs+j, ni*rsegs+j, ni*rsegs+nj, i*rsegs+nj))
    me.from_pydata(verts, [], faces)
    for poly in me.polygons:
        poly.use_smooth = True
    me.update()
    return me


def build_custom_staff(glow, glow_name, glow_strength, staff_name):
    w = bpy.data.objects.new(staff_name + "_tmp", None)
    bpy.context.scene.collection.objects.link(w)
    obsidian = make_solid_mat("ObsidianShaft_" + glow_name, (0.055, 0.052, 0.075), 0.65, 0.32)
    gold = make_solid_mat("ArcaneGold_" + glow_name, (0.52, 0.37, 0.15), 0.88, 0.28)
    gm = make_glow_mat(glow_name, glow, glow_strength)
    # 杖身从 -0.82 到 +0.86（原点为握柄）
    add_child_mesh(w, make_cyl_mesh(0.019, -0.82, 0.86), obsidian, "StaffShaft", Vector((0, 0, 0)))
    # 装饰金箍
    for i, zz in enumerate([-0.78, -0.12, 0.12, 0.76]):
        add_child_mesh(w, make_cyl_mesh(0.028, zz - 0.022, zz + 0.022), gold, f"StaffCollar{i}", Vector((0, 0, 0)))
    # 顶端金色光环（立环：torus 默认在 XY 平面，绕 X 旋转 90 度立起）
    halo = add_child_mesh(w, make_torus_mesh(0.135, 0.012), gold, "StaffHalo", Vector((0, 0, 1.02)))
    halo.rotation_euler = (math.radians(90), 0, 0)
    # 底部小金属尾锥
    add_child_mesh(w, make_octa_mesh(0.026, 0.05), gold, "StaffPommel", Vector((0, 0, -0.85)))
    # 中央主晶石（细长双锥八面体，悬浮在光环中心 z=1.02）+ 两颗伴生小晶石斜护
    add_child_mesh(w, make_octa_mesh(0.072, 0.19), gm, "MainCrystal", Vector((0, 0, 1.02)))
    c2 = add_child_mesh(w, make_octa_mesh(0.034, 0.09), gm, "SubCrystalL", Vector((-0.105, 0, 0.92)))
    c2.rotation_euler = (0, math.radians(-28), 0)
    c3 = add_child_mesh(w, make_octa_mesh(0.034, 0.09), gm, "SubCrystalR", Vector((0.105, 0, 0.92)))
    c3.rotation_euler = (0, math.radians(28), 0)
    # 把非合并的子对象合并为一个主 Mesh 对象，方便 game 里 HeroSword/HeroSheath 切换 visible
    bpy.ops.object.select_all(action="DESELECT")
    parts = [c for c in list(w.children) if c.type == "MESH"]
    # 先 bake 子对象的局部变换到世界，再统一 parent=None 按 origin=(0,0,0) join
    for c in parts:
        xf = c.matrix_basis.copy()
        c.data.transform(xf)
        c.matrix_basis = Matrix.Identity(4)
        c.parent = None
        c.select_set(True)
    bpy.data.objects.remove(w, do_unlink=True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    merged = bpy.context.view_layer.objects.active
    # join 后 merged 的 origin 在 parts[0] 的位置 (0,0,0)，完美对齐握点！
    merged.name = staff_name
    zmin = min(v.co.z for v in merged.data.vertices)
    zmax = max(v.co.z for v in merged.data.vertices)
    return merged, (zmin, zmax, -0.1, 0.1)
def make_box_mesh(sx, sy, sz):
    me = bpy.data.meshes.new("BoxMesh")
    x, y, z = sx * 0.5, sy * 0.5, sz * 0.5
    verts = [(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]
    faces = [(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(4,0,3,7)]
    me.from_pydata(verts, [], faces)
    me.update()
    return me


def make_uv_sphere_mesh(r, segs=16, rings=10):
    me = bpy.data.meshes.new("SphereMesh")
    verts = []
    for j in range(rings + 1):
        th = math.pi * j / rings
        for i in range(segs):
            ph = 2 * math.pi * i / segs
            verts.append((r * math.sin(th) * math.cos(ph), r * math.sin(th) * math.sin(ph), r * math.cos(th)))
    faces = []
    for j in range(rings):
        for i in range(segs):
            a = j * segs + i; b = j * segs + (i + 1) % segs
            c = (j + 1) * segs + (i + 1) % segs; d = (j + 1) * segs + i
            faces.append((a, b, c, d))
    me.from_pydata(verts, [], faces)
    for p in me.polygons:
        p.use_smooth = True
    me.update()
    return me


def forward_vec(arm):
    # 用脚尖方向确定角色正前方
    fn = "L_ToeBase" if "L_ToeBase" in arm.data.bones else ("L_Foot" if "L_Foot" in arm.data.bones else None)
    fb = "L_Foot" if "L_Foot" in arm.data.bones else None
    if fn and fb and fn != fb:
        v = world_head(arm, fn) - world_head(arm, fb)
        v.z = 0
        if v.length > 1e-4:
            return v.normalized()
    # 鼻子/重心前向兜底 (-Y)
    return Vector((0, -1, 0))


def attach_main_weapon(arm, kind_spec):
    for o in list(bpy.data.objects):
        if o.name.split(".")[0] in ("HeroSword", "HeroSheath", "SwordTip", "SwordHilt", "BladeCoreGlow", "ScytheSoulOrb"):
            bpy.data.objects.remove(o, do_unlink=True)
    hand = "hand_R"
    hb_head = world_head(arm, hand)
    hb_dir = (world_head(arm, "R_Hand") + (arm.matrix_world @ arm.data.bones[hand].tail_local - arm.matrix_world @ arm.data.bones[hand].head_local)).normalized() if False else ((arm.matrix_world @ arm.data.bones[hand].tail_local - arm.matrix_world @ arm.data.bones[hand].head_local).normalized())
    grip_pos = hb_head + hb_dir * 0.085
    f = forward_vec(arm)
    right = Vector((-f.y, f.x, 0)).normalized()  # 右手侧方向
    up = Vector((0, 0, 1))

    wtype = kind_spec.get("weapon", "jian")
    glow = kind_spec.get("glow", (0.35, 0.85, 1.0))
    glow_name = kind_spec.get("glow_name", "NeonCyan")
    if wtype == "jian":
        w, binfo = normalize_weapon(os.path.join(KK_GLTF, "sword_1handed.gltf"), kind_spec.get("wlen", 1.28), 0.13)
    elif wtype == "katana":
        w, binfo = normalize_weapon(os.path.join(PROPS, "single_knight_pack_Katana.gltf".replace(".gltf", ".glb")), kind_spec.get("wlen", 1.42), 0.11)
    elif wtype == "greatsword":
        w, binfo = normalize_weapon(os.path.join(PROPS, "medieval_weapons_pack_Claymore.glb"), kind_spec.get("wlen", 1.95), 0.11)
    elif wtype == "staff":
        # 法杖自建尺寸固定约 2.0m，wlen 忽略
        w, binfo = build_custom_staff(glow, glow_name, kind_spec.get("glow_strength", 4.0), kind_spec["name"])
    elif wtype == "scythe":
        w, binfo = normalize_weapon(os.path.join(PROPS, "medieval_weapons_pack_Scythe.glb"), kind_spec.get("wlen", 2.35), 0.42, is_scythe=True)
    else:
        w, binfo = normalize_weapon(os.path.join(KK_GLTF, "wand.gltf"), 0.85, 0.25)

    w.name = kind_spec["name"]
    if wtype == "staff":
        bz = (up * 0.80 + f * 0.50 + right * (-0.12)).normalized()
    elif wtype == "scythe":
        bz = (f * 0.88 + up * 0.42 + right * (-0.10)).normalized()
    else:
        bz = (f * 0.92 + up * 0.22 + right * (-0.10)).normalized()
    by = right.cross(bz).normalized()
    bx = by.cross(bz).normalized()
    M3 = Matrix((bx, by, bz)).transposed()
    desired_w = Matrix.Translation(grip_pos) @ M3.to_4x4()

    zmin, zmax, xmin, xmax = binfo
    gm = make_glow_mat(glow_name, glow, kind_spec.get("glow_strength", 3.2))

    if wtype in ("jian", "katana", "greatsword"):
        # 取刃部上段真实宽度（避开护手），沿刃口贴附霓虹灵能刃线
        if wtype == "jian":
            # 收窄剑身与护手，更像仙侠长剑
            w.data.transform(Matrix.Diagonal((0.62, 0.82, 1.0, 1.0)))
        # 剑刃面片替换为亮银高金属钢材质（KayKit knight_texture 刃部贴图发暗像铁块）
        steel = bpy.data.materials.new("BrightSteel_" + glow_name)
        steel.use_nodes = True
        bsdf = steel.node_tree.nodes.get("Principled BSDF")
        bsdf.inputs["Base Color"].default_value = (0.82, 0.86, 0.93, 1.0)
        bsdf.inputs["Metallic"].default_value = 0.85
        bsdf.inputs["Roughness"].default_value = 0.25
        w.data.materials.append(steel)
        sidx = len(w.data.materials) - 1
        zc_min = max(0.09, zmax * 0.17)
        for poly in w.data.polygons:
            zsum = sum(w.data.vertices[vi].co.z for vi in poly.vertices)
            if zsum / max(1, len(poly.vertices)) > zc_min:
                poly.material_index = sidx
        z_blade0 = max(0.08, zmax * 0.24)
        blen = max(0.3, zmax * 0.96 - z_blade0)
        # 极细正中血槽灵纹（窄而不宽，贴在亮银剑身上是点睛之笔）
        em = make_box_mesh(0.009 if wtype != "greatsword" else 0.014, 0.012, blen)
        add_child_mesh(w, em, gm, "BladeCoreGlow", Vector((0, 0, z_blade0 + blen * 0.5)))
        tip_local = Vector((0, 0, zmax * 0.98))
    elif wtype == "staff":
        tip_local = Vector((0, 0, zmax - 0.08))
    elif wtype == "scythe":
        # 只留镰刃根部一颗镶嵌冥灵宝珠，干净无悬空条
        add_child_mesh(w, make_uv_sphere_mesh(0.058, 14, 10), gm, "ScytheSoulOrb", Vector((0.07, 0, zmax * 0.86)))
        tip_local = Vector((xmax * 0.85, 0, zmax * 0.85))

    attach_to_bone(arm, w, hand, desired_w)

    # 刀光拖尾标记点（挂在武器局部，跟随骨骼实时变换）
    for mname, mpos in (("SwordTip", tip_local), ("SwordHilt", Vector((0, 0, 0)))):
        mk = bpy.data.objects.new(mname, None)
        bpy.context.scene.collection.objects.link(mk)
        mk.parent = w
        mk.location = mpos
        mk.matrix_parent_inverse = Matrix.Identity(4)
        mk.empty_display_size = 0.03

    # 左手灯笼（灵魂摆渡人专属）
    if kind_spec.get("lantern"):
        attach_lantern(arm, gm)

    # 角色已有的 HeroSheath / HeroSword 兼容空节点
    node_name = kind_spec.get("name", kind_spec.get("node_name", "HeroSword"))
    # 若名字需挂为 HeroSword 或 HeroSheath，给武器本体创建别名节点或改名
    other_name = "HeroSheath" if node_name == "HeroSword" else "HeroSword"
    # 创建一个不干扰挂载的别名空节点（极小占位，不显示）
    empty_o = bpy.data.objects.new(other_name, None)
    bpy.context.scene.collection.objects.link(empty_o)
    empty_o.parent = arm
    empty_o.parent_type = "BONE"
    empty_o.parent_bone = hand
    empty_o.location = (0, 0, 0)
    w.name = node_name
    return w


def attach_lantern(arm, gm):
    hand = "hand_L"
    hb_head = world_head(arm, hand)
    hdir = (arm.matrix_world @ arm.data.bones[hand].tail_local - arm.matrix_world @ arm.data.bones[hand].head_local).normalized()
    lpos = hb_head + hdir * 0.09
    root = bpy.data.objects.new("SoulLantern", None)
    bpy.context.scene.collection.objects.link(root)
    iron = make_solid_mat("LanternIron", (0.09, 0.10, 0.12), 0.8, 0.35)
    # 灯笼提梁与上下盖、发光灯芯
    add_child_mesh(root, make_box_mesh(0.16, 0.16, 0.018), iron, "LanternCapT", Vector((0, 0, -0.07)))
    add_child_mesh(root, make_box_mesh(0.17, 0.17, 0.022), iron, "LanternCapB", Vector((0, 0, -0.27)))
    add_child_mesh(root, make_box_mesh(0.018, 0.018, 0.09), iron, "LanternHook", Vector((0, 0, -0.02)))
    add_child_mesh(root, make_uv_sphere_mesh(0.066, 14, 10), gm, "LanternCore", Vector((0, 0, -0.17)))
    for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        add_child_mesh(root, make_box_mesh(0.012, 0.012, 0.19), iron, f"LanternBar{sx}{sy}", Vector((sx * 0.07, sy * 0.07, -0.17)))
    desired = Matrix.Translation(lpos)
    attach_to_bone(arm, root, hand, desired)


def export_model(arm, extra_objs, out_name):
    out_path = os.path.join(OUT_DIR, out_name + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    # 选中骨架所有子对象（网格、武器、标记、灯笼）与全部挂骨对象
    for o in bpy.data.objects:
        if o == arm:
            continue
        p = o.parent
        is_child = False
        while p:
            if p == arm:
                is_child = True
                break
            p = p.parent
        if is_child or o.type == "MESH":
            o.select_set(True)
    bpy.context.view_layer.objects.active = arm
    # Blender 4.5: 压入命名 NLA Track 并用 NLA_TRACKS 模式导出，彻底避免槽位 KeyError
    ad = arm.animation_data if arm.animation_data else arm.animation_data_create()
    ad.action = None
    for tr in list(ad.nla_tracks):
        ad.nla_tracks.remove(tr)
    baked = list(bpy.data.actions)
    for a in sorted(baked, key=lambda x: str(x.get("p10_clean", x.name))):
        cname = str(a.get("p10_clean", a.name))
        a.name = cname
        tr = ad.nla_tracks.new()
        tr.name = cname
        st = tr.strips.new(a.name, 0, a)
        if hasattr(st, "action_slot") and len(a.slots) > 0:
            st.action_slot = a.slots[0]
        tr.mute = True
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(
        filepath=out_path.replace("\\", "/"),
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_yup=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_force_sampling=True,
        export_frame_range=False,
        export_optimize_animation_size=False,
        export_anim_single_armature=True,
        export_def_bones=False,
        export_materials="EXPORT",
        export_image_format="AUTO",
        export_cameras=False,
        export_lights=False,
    )
    print("EXPORTED", out_path, flush=True)


# ---------- 白模自定义蒙皮 + UV 涂装绘制 ----------

def bind_clay_body(tgt_arm, clay_path, paint_fn, out_tex_png, target_h=1.80):
    arms, meshes, objs = import_glb(clay_path)
    # 删除除 target 外的所有骨架与网格，只留新导入的 clay 网格
    for o in list(objs):
        if o.type == "MESH":
            # 断开其原骨架 modifier 与父子
            mw = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = mw
            o.modifiers.clear()
    for o in list(objs):
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    clay_meshes = [o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() is None]
    # 合并成一个 clay 网格
    bpy.ops.object.select_all(action="DESELECT")
    for m in clay_meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = clay_meshes[0]
    if len(clay_meshes) > 1:
        bpy.ops.object.join()
    cm = bpy.context.view_layer.objects.active
    # 删除场景里其他不属于 tgt_arm 的网格
    for o in list(bpy.data.objects):
        if o.type == "MESH" and o != cm and o.find_armature() != tgt_arm:
            # 保留武器稍后新建，这里此时只有 clay 与 tgt 原始网格
            if cm != o and not o.name.startswith("Weapon"):
                # 如果它是 tgt 原网格稍后删，这里保留 tgt 原网格直到判断
                pass
    normalize_model_obj_only(cm, target_h)
    # 与 tgt_arm 绑定（父级=骨架对象，加 Armature modifier）
    cm.parent = tgt_arm
    mod = cm.modifiers.new("Armature", "ARMATURE")
    mod.object = tgt_arm
    cm.matrix_parent_inverse = Matrix.Identity(4)

    # 计算反距离骨段权重（只用 18 根主骨，排除 twist/root/pelvis）
    cand_bones = [b for b in MAP_T2S.values()]  # 源骨名占位
    target_weight_bones = [k for k in MAP_T2S.keys()]
    b_segments = []
    for bn in target_weight_bones:
        bb = tgt_arm.data.bones[bn]
        h = world_head(tgt_arm, bn)
        # 骨段终点用首个非 twist 子骨头位置，手/头用骨尾
        ch = None
        for c in bb.children:
            if "Twist" not in c.name and c.name in target_weight_bones:
                ch = c.name
                break
        t = world_head(tgt_arm, ch) if ch else (tgt_arm.matrix_world @ bb.tail_local)
        b_segments.append((bn, h, t))

    verts = [cm.matrix_world @ v.co for v in cm.data.vertices]
    vgroups = {}
    for bn in target_weight_bones:
        vgroups[bn] = cm.vertex_groups.new(name=bn)
    for vi, p in enumerate(verts):
        ws = []
        for bn, h, t in b_segments:
            seg = t - h
            L2 = max(seg.length_squared, 1e-6)
            u = max(0.0, min(1.0, (p - h).dot(seg) / L2))
            d = (p - (h + seg * u)).length
            w = 1.0 / ((d + 0.03) ** 3.2)
            ws.append((w, bn))
        ws.sort(reverse=True)
        top = ws[:3]
        tot = sum(w for w, _ in top)
        for w, bn in top:
            vgroups[bn].add([vi], w / tot, "REPLACE")

    # 清空并只保留涂装材质
    cm.data.materials.clear()
    mat = bpy.data.materials.new("ClayPaintedMat")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Metallic"].default_value = 0.28
    bsdf.inputs["Roughness"].default_value = 0.55
    cm.data.materials.append(mat)

    # Smart UV Project
    bpy.context.view_layer.objects.active = cm
    cm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.015)
    bpy.ops.object.mode_set(mode="OBJECT")

    # 用 numpy 按 UV 三角形光栅化顶点色到 1024 贴图
    size = 1024
    uv_layer = cm.data.uv_layers.active.data
    v_cols = np.zeros((len(cm.data.vertices), 3), dtype=np.float32)
    mw = cm.matrix_world
    for v in cm.data.vertices:
        p = mw @ v.co
        nrm = (mw.to_3x3() @ v.normal).normalized()
        v_cols[v.index] = paint_fn(p, nrm)
    img_np = np.zeros((size, size, 4), dtype=np.float32)
    img_np[:, :] = (0.10, 0.08, 0.09, 1.0)
    # Blender 图像像素数组行 0 对应 V=0（底部）
    for poly in cm.data.polygons:
        loops = list(poly.loop_indices)
        uvs = [uv_layer[li].uv.copy() for li in loops]
        # 拆分 fan 三角形
        for k in range(1, len(loops) - 1):
            idxs = (loops[0], loops[k], loops[k + 1])
            uv_t = [uv_layer[i].uv for i in idxs]
            uvs_a = np.array([[u.x * size, (1.0 - u.y) * size] for u in uv_t])
            minx = max(0, int(math.floor(uvs_a[:, 0].min()))); maxx = min(size - 1, int(math.ceil(uvs_a[:, 0].max())))
            miny = max(0, int(math.floor(uvs_a[:, 1].min()))); maxy = min(size - 1, int(math.ceil(uvs_a[:, 1].max())))
            if maxx < minx or maxy < miny:
                continue
            x0, y0 = uvs_a[0]; x1, y1 = uvs_a[1]; x2, y2 = uvs_a[2]
            denom = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
            if abs(denom) < 1e-6:
                continue
            yy, xx = np.mgrid[miny:maxy + 1, minx:maxx + 1]
            px = xx + 0.5; py = yy + 0.5
            w0 = ((y1 - y2) * (px - x2) + (x2 - x1) * (py - y2)) / denom
            w1 = ((y2 - y0) * (px - x2) + (x0 - x2) * (py - y2)) / denom
            w2 = 1.0 - w0 - w1
            mask = (w0 >= -0.02) & (w1 >= -0.02) & (w2 >= -0.02)
            if not np.any(mask):
                continue
            c0 = v_cols[cm.data.loops[idxs[0]].vertex_index]
            c1 = v_cols[cm.data.loops[idxs[1]].vertex_index]
            c2 = v_cols[cm.data.loops[idxs[2]].vertex_index]
            cols = (w0[..., None] * c0 + w1[..., None] * c1 + w2[..., None] * c2).astype(np.float32)
            # 转回 Blender 底部起始行序（前面 px 计算把 y 翻转了，行索引写回 (size-1-yy)）
            sub = img_np[miny:maxy + 1, minx:maxx + 1]
            sub[mask] = np.concatenate([cols, np.ones((len(cols), 1))], axis=1)[mask]
    # 注意：上面 y 使用了 (1-u.y)*size 作为行索引（对应 numpy 第 0 行=V1 顶部），Blender pixels 第 0 行=V0 底部，
    # 因此写入前上下翻转行数组使 V 与 UV 完全一致：
    img_np = np.flipud(img_np)
    # 背景空洞用均值色填补，避免边缘黑边
    avg_col = img_np[:, :, :3].mean(axis=(0, 1))
    m_bg = img_np[:, :, 3] < 0.5
    img_np[m_bg] = [avg_col[0], avg_col[1], avg_col[2], 1.0]
    img_np[:, :, 3] = 1.0

    img = bpy.data.images.new("ClayAlbedoTex", width=size, height=size, alpha=False)
    img.pixels = img_np.ravel().tolist()
    img.filepath_raw = out_tex_png.replace("\\", "/")
    img.file_format = "PNG"
    img.save()
    img.pack()
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = img
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return cm


def normalize_model_obj_only(obj, target_h):
    bpy.context.view_layer.update()
    mw = obj.matrix_world.copy()
    pts = [mw @ v.co for v in obj.data.vertices]
    xs = [p.x for p in pts]; ys = [p.y for p in pts]; zs = [p.z for p in pts]
    h = max(zs) - min(zs)
    cx = (max(xs) + min(xs)) * 0.5
    cy = (max(ys) + min(ys)) * 0.5
    s = target_h / max(h, 1e-5)
    M = Matrix.Translation(Vector((-cx * s, -cy * s, -min(zs) * s))) @ Matrix.Scale(s, 4)
    obj.data.transform(M @ mw)
    obj.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()


def warrior_paint(p, nrm):
    z = p.z
    import random
    noise = math.sin(p.x * 53.1 + p.y * 71.7 + z * 39.3) * 0.035
    # 武士朝前方向为 -Y（shanhe 导入通常面朝 -Y）
    if z < 0.16:
        c = (0.08, 0.07, 0.08)
    elif z < 0.52:
        # 小腿护甲深铁色，护膝金线
        c = (0.15, 0.16, 0.20) if abs(nrm.x) > 0.35 or z > 0.44 else (0.11, 0.10, 0.12)
        if 0.40 < z < 0.425:
            c = (0.62, 0.44, 0.16)
    elif z < 0.93:
        # 深红漆战袍下摆，褶皱明暗
        pleat = 0.82 + 0.18 * math.sin(math.atan2(p.y, p.x) * 14.0)
        c = (0.36 * pleat, 0.045 * pleat, 0.06 * pleat)
        if 0.86 < z < 0.93:
            c = (0.10, 0.08, 0.08) if abs(p.y) < 0.12 else (0.16, 0.08, 0.06)
            if abs(p.x) < 0.05 and p.y < -0.1:
                c = (0.78, 0.55, 0.2)  # 金色腰扣
    elif z < 1.44:
        # 胸甲：朱漆胸甲 + 玄铁肩甲 + 金色甲缘
        if abs(p.x) > 0.19 and z > 1.24:
            c = (0.16, 0.17, 0.21)
            if z > 1.40:
                c = (0.68, 0.48, 0.18)
        else:
            c = (0.44, 0.06, 0.07)
            if 1.00 < z < 1.035 or 1.22 < z < 1.245:
                c = (0.62, 0.44, 0.16)
    else:
        # 鬼面头盔 + 暗红发光目镜 + 金角
        if z > 1.70 and abs(p.x) > 0.08:
            c = (0.68, 0.50, 0.20)
        elif 1.50 < z < 1.565 and p.y < -0.04:
            c = (0.95, 0.24, 0.08)
        else:
            c = (0.15, 0.15, 0.19)
    return tuple(max(0.01, min(1.0, v + noise)) for v in c)


def golem_paint(p, nrm):
    z = p.z
    noise = math.sin(p.x * 61.3 + p.y * 43.7 + z * 57.1) * 0.03
    if z < 0.18:
        c = (0.10, 0.09, 0.09)
    elif z < 0.56:
        c = (0.19, 0.18, 0.19) if z < 0.46 else (0.42, 0.30, 0.14)
    elif z < 0.96:
        c = (0.24, 0.20, 0.17)
        if 0.88 < z < 0.96:
            c = (0.48, 0.34, 0.14)
    elif z < 1.45:
        c = (0.22, 0.21, 0.23)
        # 胸前青铜机关纹路发光琥珀条
        if abs(p.x) < 0.08 and p.y < -0.06 and 1.06 < z < 1.36:
            c = (0.95, 0.48, 0.10)
        elif 1.24 < z < 1.28 and abs(p.x) < 0.24:
            c = (0.58, 0.40, 0.14)
        elif abs(p.x) > 0.22 and z > 1.24:
            c = (0.34, 0.25, 0.13)
    else:
        if 1.50 < z < 1.56 and p.y < -0.02:
            c = (1.0, 0.55, 0.12)
        else:
            c = (0.16, 0.16, 0.19)
    return tuple(max(0.01, min(1.0, v + noise)) for v in c)


# ---------- 妖狼动画重命名与导出 ----------
def build_wolf():
    clean_scene()
    arms, meshes, _ = import_glb(os.path.join(CAND, "trixian_wolf.glb"))
    arm = arms[0]
    # 原贴图缩小到 1024
    replace_body_material(meshes, None, metallic=0.0, rough=0.85)
    for m in meshes:
        for mat in m.data.materials:
            if mat and mat.use_nodes:
                for n in mat.node_tree.nodes:
                    if n.type == "TEX_IMAGE" and n.image and n.image.size[0] > 1024:
                        n.image.scale(1024, 1024)
    # 归一化妖狼体型到肩高适中（整体最大边长 2.1m，脚底 z=0）
    arm.data.pose_position = "REST"
    if arm.animation_data:
        arm.animation_data.action = None
    bpy.context.view_layer.update()
    # 用首帧非 idle  pose 计算原始尺寸：直接按骨 Root 或网格 rest 顶点
    pts = []
    for m in meshes:
        mw = m.matrix_world
        for v in m.data.vertices:
            pts.append(mw @ v.co)
    zs = [p.z for p in pts]; xs = [p.x for p in pts]; ys = [p.y for p in pts]
    maxd = max(max(zs) - min(zs), (max(xs) - min(xs)) * 0.5, (max(ys) - min(ys)) * 0.85)
    s = 2.1 / max(max(ys) - min(ys), 1e-4)
    # 实测高度/长度比例未知，按高度归一到 1.35m
    h = max(zs) - min(zs)
    s = 1.32 / max(h, 1e-4)
    M = Matrix.Translation(Vector((0, -(max(ys) + min(ys)) * 0.5 * s, -min(zs) * s))) @ Matrix.Scale(s, 4)
    all_o = [arm] + meshes
    for o in all_o:
        mw = o.matrix_world.copy(); o.parent = None; o.matrix_world = mw
    for o in all_o:
        o.matrix_world = M @ o.matrix_world
    bpy.ops.object.select_all(action="DESELECT")
    for o in all_o:
        o.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # 重映射原动作名
    orig = {a.name: a for a in list(bpy.data.actions)}
    amap = {"idle": "Idle", "walk": "Walk", "run": "Run", "slash": "Attack", "hurt": "Hit", "greet": "Cast"}
    new_acts = []
    for src_n, dst_n in amap.items():
        if src_n in orig:
            a = orig[src_n].copy()
            a.name = dst_n
            a.use_fake_user = True
            new_acts.append(a)
    # Heavy / Charge / Cast / Death 复用合理动作
    def dup_act(src_name, new_name):
        for a in new_acts:
            if a.name == src_name:
                b = a.copy(); b.name = new_name; b.use_fake_user = True
                new_acts.append(b)
                return b
    dup_act("Attack", "Heavy")
    dup_act("Run", "Charge")
    dup_act("Attack", "Cast")
    # Death: 用 Hit 前两帧 + Root/Hip 侧倾压地简单生成 24 帧倒地
    death = bpy.data.actions.new("Death")
    death.use_fake_user = True
    death["p10_target"] = True
    ad = arm.animation_data if arm.animation_data else arm.animation_data_create()
    ad.action = death
    if hasattr(death, "slots") and len(death.slots) == 0:
        death.slots.new(id_type="OBJECT", name="Death")
    ad.action_slot = death.slots[0]
    # 对 Root/Hip 写侧倒位移旋转
    for bname in arm.data.bones.keys():
        pb = arm.pose.bones[bname]
        pb.rotation_mode = "QUATERNION"
        for f in (0, 10, 20):
            t = f / 20.0
            if bname == "hips":
                pb.rotation_quaternion = Quaternion(Vector((1, 0, 0)), t * 1.35)
                pb.location = Vector((0, 0, -0.35 * t))
                pb.keyframe_insert("rotation_quaternion", frame=f)
                pb.keyframe_insert("location", frame=f)
            else:
                pb.rotation_quaternion = Quaternion((1, 0, 0, 0))
                pb.keyframe_insert("rotation_quaternion", frame=f)
    ad.action = None
    new_acts.append(death)

    keep = {a.name for a in new_acts}
    for a in list(bpy.data.actions):
        if a.name not in keep:
            bpy.data.actions.remove(a)
    for tr in list(ad.nla_tracks):
        ad.nla_tracks.remove(tr)
    for pb in arm.pose.bones:
        pb.location = Vector((0, 0, 0)); pb.rotation_quaternion = Quaternion((1, 0, 0, 0))
    export_model(arm, meshes, "en_wolf")


# ---------- 总构建配置 ----------
HERO_SPECS = [
    dict(out="sword", base=os.path.join(CAND, "trixian_hero.glb"),
         tex=os.path.join(TEXOUT, "sword_clean.jpg"), weapon="jian", wlen=1.28, glow=(0.28, 0.88, 1.0), glow_name="SwordCyan", glow_strength=3.5,
         name="HeroSword"),
    dict(out="mage", base=os.path.join(CAND, "trixian_female.glb"),
         tex=os.path.join(TEXOUT, "mage_base_v2.jpg"), weapon="staff", wlen=1.92, glow=(0.62, 0.28, 1.0), glow_name="MageViolet", glow_strength=4.0,
         name="HeroSheath"),
    dict(out="ferry", base=os.path.join(CAND, "trixian_elder.glb"),
         tex=os.path.join(TEXOUT, "ferry_base_v2.jpg"), weapon="scythe", wlen=2.32, glow=(0.22, 1.0, 0.62), glow_name="SoulJade", glow_strength=3.8,
         lantern=True, name="HeroSheath"),
]

BOSS_SPECS = [
    dict(out="boss_jianmo", base=os.path.join(CAND, "trixian_hero.glb"),
         tex=os.path.join(TEXOUT, "jianmo_base_v2.jpg"), weapon="greatsword", wlen=2.05, glow=(1.0, 0.14, 0.12), glow_name="BossCrimson", glow_strength=4.5, name="HeroSword"),
    dict(out="boss_tianfa", base=os.path.join(CAND, "trixian_female.glb"),
         tex=os.path.join(TEXOUT, "tianfa_base_v2.jpg"), weapon="staff", wlen=2.15, glow=(0.82, 0.20, 1.0), glow_name="BossPurple", glow_strength=4.5, name="HeroSheath"),
    dict(out="boss_reaver", base=os.path.join(CAND, "trixian_hero.glb"),
         tex=os.path.join(TEXOUT, "reaver_base_v2.jpg"), weapon="greatsword", wlen=1.95, glow=(1.0, 0.42, 0.08), glow_name="BossEmber", glow_strength=4.5, name="HeroSword"),
    dict(out="boss_duzhu", base=os.path.join(CAND, "trixian_elder.glb"),
         tex=os.path.join(TEXOUT, "duzhu_base_v2.jpg"), weapon="scythe", wlen=2.55, glow=(0.42, 1.0, 0.38), glow_name="BossNecro", glow_strength=4.2, name="HeroSheath"),
]

ENEMY_SPECS = [
    dict(out="en_raider", base=os.path.join(CAND, "trixian_hero.glb"),
         tex=os.path.join(TEXOUT, "raider_base_v2.jpg"), weapon="jian", wlen=1.18, glow=(0.95, 0.25, 0.14), glow_name="EnemyRed", glow_strength=2.4, name="HeroSword"),
    dict(out="en_wisp", base=os.path.join(CAND, "trixian_female.glb"),
         tex=os.path.join(TEXOUT, "wisp_base_v2.jpg"), weapon="staff", wlen=1.80, glow=(0.55, 0.24, 1.0), glow_name="EnemyViolet", glow_strength=3.0, name="HeroSheath"),
]


def run_trixian_spec(spec, target_h=1.80):
    clean_scene()
    arms, meshes, _ = import_glb(spec["base"])
    arm = arms[0]
    # 先删掉 trixian 自带动作，后面统一烘焙 39 段动捕
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    replace_body_material(meshes, spec.get("tex"), metallic=0.04, rough=0.80)
    # 保留原网格皮肤绑定，重定向内部 normalize_model 使用 tgt_arm 下所有网格
    tgt_meshes, done = retarget_all(arm, target_h)
    # 重命名骨骼后 attach 用新骨名 —— MAP_T2S 重命名后 R_Hand 已变为 hand_R！
    # attach_main_weapon 在重命名后调用需要改用新名，因此这里临时映射
    attach_main_weapon(arm, spec)
    export_model(arm, tgt_meshes, spec["out"])
    return OUT_DIR


def run_clay_spec(out_name, clay_path, paint_fn, weapon_spec):
    clean_scene()
    # 取 trixian_hero 骨架作为统一骨架来源（复用其骨骼比例），烘焙好动作后再套 clay 身体
    # 简化：直接在 trixian_hero 完整模型上做重定向，再删掉其网格只留骨架，绑定 clay 网格！
    arms, meshes, _ = import_glb(os.path.join(CAND, "trixian_hero.glb"))
    arm = arms[0]
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    tgt_meshes, done = retarget_all(arm, 1.80)
    # 删除 trixian 身体网格与材质（保留骨架与烘焙动作）
    for m in list(tgt_meshes):
        try:
            bpy.data.objects.remove(m, do_unlink=True)
        except Exception:
            pass

    # 但 MAP_T2S 里引用的 R_Thigh 等已被重命名为 thigh_R —— bind_clay_body 的 target_weight_bones 用当前骨骼名筛选存在项
    clay_p = os.path.join(CAND, clay_path)
    cm = bind_clay_body_current(arm, clay_p, paint_fn, os.path.join(TEXOUT, out_name + "_albedo.png"))
    attach_main_weapon(arm, weapon_spec)
    export_model(arm, [cm], out_name)


def bind_clay_body_current(tgt_arm, clay_path, paint_fn, out_tex_png, target_h=1.80):
    arms, meshes, objs = import_glb(clay_path)
    for o in list(objs):
        if o.type == "MESH":
            mw = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = mw
            o.modifiers.clear()
    for o in list(objs):
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    clay_meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for m in clay_meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = clay_meshes[0]
    if len(clay_meshes) > 1:
        bpy.ops.object.join()
    cm = bpy.context.view_layer.objects.active
    normalize_model_obj_only(cm, target_h)
    cm.parent = tgt_arm
    mod = cm.modifiers.new("Armature", "ARMATURE")
    mod.object = tgt_arm
    cm.matrix_parent_inverse = Matrix.Identity(4)

    avail = [bn for bn in MAP_T2S.keys() if bn in tgt_arm.data.bones]
    b_segments = []
    for bn in avail:
        bb = tgt_arm.data.bones[bn]
        h = world_head(tgt_arm, bn)
        ch = None
        for c in bb.children:
            if "Twist" not in c.name and c.name in avail:
                ch = c.name
                break
        t = world_head(tgt_arm, ch) if ch else (tgt_arm.matrix_world @ bb.tail_local)
        b_segments.append((bn, h, t))

    verts = [cm.matrix_world @ v.co for v in cm.data.vertices]
    vgroups = {bn: cm.vertex_groups.new(name=bn) for bn in avail}
    for vi, p in enumerate(verts):
        ws = []
        for bn, h, t in b_segments:
            seg = t - h
            L2 = max(seg.length_squared, 1e-6)
            u = max(0.0, min(1.0, (p - h).dot(seg) / L2))
            d = (p - (h + seg * u)).length
            ws.append((1.0 / ((d + 0.03) ** 3.2), bn))
        ws.sort(reverse=True)
        top = ws[:3]
        tot = sum(w for w, _ in top)
        for w, bn in top:
            vgroups[bn].add([vi], w / tot, "REPLACE")

    cm.data.materials.clear()
    mat = bpy.data.materials.new("ClayPaintedMat")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Metallic"].default_value = 0.26
    bsdf.inputs["Roughness"].default_value = 0.56
    cm.data.materials.append(mat)
    bpy.context.view_layer.objects.active = cm
    cm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.015)
    bpy.ops.object.mode_set(mode="OBJECT")

    size = 1024
    uv_layer = cm.data.uv_layers.active.data
    mw = cm.matrix_world
    v_cols = np.zeros((len(cm.data.vertices), 3), dtype=np.float32)
    for v in cm.data.vertices:
        v_cols[v.index] = paint_fn(mw @ v.co, (mw.to_3x3() @ v.normal).normalized())
    img_np = np.zeros((size, size, 4), dtype=np.float32)
    img_np[:, :] = (0.12, 0.10, 0.10, 1.0)
    # Blender pixels 行 0 = V 0：直接用 uvs[0] 像素行 = (1-v)*size 计算后，写回 (size-1-y) 翻转行
    for poly in cm.data.polygons:
        loops = list(poly.loop_indices)
        for k in range(1, len(loops) - 1):
            idxs = (loops[0], loops[k], loops[k + 1])
            uvs_a = np.array([[uv_layer[i].uv.x * size, uv_layer[i].uv.y * size] for i in idxs])
            minx = max(0, int(math.floor(uvs_a[:, 0].min()))); maxx = min(size - 1, int(math.ceil(uvs_a[:, 0].max())))
            miny = max(0, int(math.floor(uvs_a[:, 1].min()))); maxy = min(size - 1, int(math.ceil(uvs_a[:, 1].max())))
            if maxx < minx or maxy < miny:
                continue
            x0, y0 = uvs_a[0]; x1, y1 = uvs_a[1]; x2, y2 = uvs_a[2]
            denom = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
            if abs(denom) < 1e-6:
                continue
            yy, xx = np.mgrid[miny:maxy + 1, minx:maxx + 1]
            px = xx + 0.5; py = yy + 0.5
            w0 = ((y1 - y2) * (px - x2) + (x2 - x1) * (py - y2)) / denom
            w1 = ((y2 - y0) * (px - x2) + (x0 - x2) * (py - y2)) / denom
            w2 = 1.0 - w0 - w1
            mask = (w0 >= -0.015) & (w1 >= -0.015) & (w2 >= -0.015)
            if not np.any(mask):
                continue
            c0 = v_cols[cm.data.loops[idxs[0]].vertex_index]
            c1 = v_cols[cm.data.loops[idxs[1]].vertex_index]
            c2 = v_cols[cm.data.loops[idxs[2]].vertex_index]
            cols = (w0[..., None] * c0 + w1[..., None] * c1 + w2[..., None] * c2)
            sub = img_np[miny:maxy + 1, minx:maxx + 1]
            rgba = np.empty((cols.shape[0], cols.shape[1], 4), dtype=np.float32)
            rgba[:, :, :3] = cols
            rgba[:, :, 3] = 1.0
            sub[mask] = rgba[mask]
    # 图像第 0 行对应 V=0（底部）：numpy 行索引 yy 就是 v*size 行（小值=底部=V0），无需翻转！
    img_np[:, :, 3] = 1.0
    img = bpy.data.images.new("ClayAlbedoTex_" + out_tex_png[-12:-4], width=size, height=size, alpha=False)
    img.pixels = img_np.ravel().tolist()
    img.filepath_raw = out_tex_png.replace("\\", "/")
    img.file_format = "PNG"
    img.save()
    img.pack()
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = img
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return cm


if GROUP == "heroes":
    for sp in HERO_SPECS:
        run_trixian_spec(sp, 1.80)
    run_clay_spec("warrior", "shanhe_hunter.glb", warrior_paint,
                  dict(weapon="katana", wlen=1.48, glow=(1.0, 0.42, 0.10), glow_name="WarriorEmber", glow_strength=3.6, name="HeroSword"))
elif GROUP == "remaining":
    # 按命令行第 2 个参数指定子集（heroes_a / heroes_b / enemies_a / enemies_b / bosses）
    sub = argv[1] if len(argv) > 1 else "heroes_a"
    if sub == "heroes_a":
        for sp in HERO_SPECS[:1]:
            run_trixian_spec(sp, 1.80)
        run_clay_spec("warrior", "shanhe_hunter.glb", warrior_paint,
                      dict(weapon="katana", wlen=1.48, glow=(1.0, 0.42, 0.10), glow_name="WarriorEmber", glow_strength=3.6, name="HeroSword"))
    elif sub == "heroes_b":
        for sp in HERO_SPECS[1:]:
            run_trixian_spec(sp, 1.80)
    elif sub == "enemies_a":
        build_wolf()
        for sp in ENEMY_SPECS:
            run_trixian_spec(sp, 1.80)
    elif sub == "enemies_b":
        run_clay_spec("en_golem", "wild_r2_mine_reaver.glb", golem_paint,
                      dict(weapon="katana", wlen=1.50, glow=(0.95, 0.52, 0.12), glow_name="GolemEdge", glow_strength=2.6, name="HeroSword"))
    elif sub == "bosses_a":
        for sp in BOSS_SPECS[:2]:
            run_trixian_spec(sp, 1.84)
    elif sub == "g1":
        for sp in HERO_SPECS[:3]:
            run_trixian_spec(sp, 1.80)
    elif sub == "g2":
        run_clay_spec("warrior", "shanhe_hunter.glb", warrior_paint,
                      dict(weapon="katana", wlen=1.48, glow=(1.0, 0.42, 0.10), glow_name="WarriorEmber", glow_strength=3.4, name="HeroSword"))
        run_clay_spec("en_golem", "wild_r2_mine_reaver.glb", golem_paint,
                      dict(weapon="katana", wlen=1.50, glow=(0.95, 0.52, 0.12), glow_name="GolemEdge", glow_strength=2.6, name="HeroSword"))
    elif sub == "g3":
        build_wolf()
        for sp in ENEMY_SPECS:
            run_trixian_spec(sp, 1.80)
    elif sub == "g4":
        for sp in BOSS_SPECS:
            run_trixian_spec(sp, 1.84)
    elif sub == "bosses_b":
        for sp in BOSS_SPECS[2:]:
            run_trixian_spec(sp, 1.84)
elif GROUP == "enemies":
    build_wolf()
    for sp in ENEMY_SPECS:
        run_trixian_spec(sp, 1.80)
    run_clay_spec("en_golem", "wild_r2_mine_reaver.glb", golem_paint,
                  dict(weapon="katana", wlen=1.50, glow=(0.95, 0.52, 0.12), glow_name="GolemEdge", glow_strength=2.6, name="HeroSword"))
elif GROUP == "bosses":
    for sp in BOSS_SPECS:
        run_trixian_spec(sp, 1.84)
elif GROUP == "props":
    clean_scene()
    w, binfo = normalize_weapon(os.path.join(KK_GLTF, "sword_1handed.gltf"), 1.32, 0.13)
    w.name = "BladeMesh"
    gm = make_glow_mat("PropCyanGlow", (0.35, 0.9, 1.0), 3.5)
    z_blade0 = max(0.06, -binfo[0] * 0.45)
    blen = max(0.4, binfo[1] - z_blade0)
    for sx in (-1, 1):
        add_child_mesh(w, make_box_mesh(0.014, 0.03, blen), gm, f"PBladeEdge{sx}", Vector((sx * (binfo[3] - binfo[2]) * 0.30, 0, z_blade0 + blen * 0.5)))
    bpy.ops.object.select_all(action="DESELECT")
    w.select_set(True)
    for c in w.children:
        c.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT_DIR, "prop_jian.glb").replace("\\", "/"),
                              export_format="GLB", use_selection=True, export_yup=True, export_materials="EXPORT")
    print("EXPORTED prop_jian.glb", flush=True)
print("GROUP_DONE " + GROUP, flush=True)







