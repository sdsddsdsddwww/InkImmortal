import bpy, math
from mathutils import Vector, Matrix, Quaternion

SRC_DIR = r"E:\GODOT\InkImmortal\assets\models"
OUT_DIR = r"E:\GODOT\InkImmortal\assets\models"
FPS = 30
X_AXIS = Vector((1, 0, 0))
Y_AXIS = Vector((0, 1, 0))
Z_AXIS = Vector((0, 0, 1))


def seg_dist(p, a, b):
    ab = b - a
    l2 = ab.length_squared
    if l2 < 1e-8:
        return (p - a).length
    t = max(0.0, min(1.0, (p - a).dot(ab) / l2))
    return (p - (a + ab * t)).length


def smoothstep(e0, e1, x):
    if e1 == e0:
        return 1.0 if x >= e1 else 0.0
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def q_axis(axis, deg):
    return Quaternion(axis, math.radians(deg))


def make_bone(arm_data, name, head, tail, parent=None):
    b = arm_data.edit_bones.new(name)
    b.head = Vector(head)
    b.tail = Vector(tail)
    b.roll = 0.0
    b.use_deform = (name != "root")
    if parent is not None:
        b.parent = arm_data.edit_bones[parent]
        b.use_connect = False
    return b


def build_wolf():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    bpy.ops.import_scene.gltf(filepath=rf"{SRC_DIR}\wolf.glb")
    o = [x for x in bpy.context.scene.objects if x.type == "MESH"][0]
    o.data.transform(o.matrix_world)
    o.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()

    arm_data = bpy.data.armatures.new("WolfRig")
    arm = bpy.data.objects.new("WolfRig", arm_data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones
    make_bone(arm_data, "root", (0, 0, 0), (0, 0, 0.4))
    make_bone(arm_data, "pelvis", (0, 0.38, 0.84), (0, 0.02, 0.86), "root")
    make_bone(arm_data, "chest", (0, -0.04, 0.86), (0, -0.62, 0.94), "pelvis")
    make_bone(arm_data, "head", (0, -0.62, 0.96), (0, -1.30, 1.04), "chest")
    make_bone(arm_data, "tail", (0, 0.72, 0.98), (0, 1.26, 1.34), "pelvis")
    legs = [("FL", -0.27, -0.52, True), ("FR", 0.27, -0.52, True), ("BL", -0.27, 0.44, False), ("BR", 0.27, 0.44, False)]
    for tag, sx, cy, front in legs:
        par = "chest" if front else "pelvis"
        make_bone(arm_data, f"u{tag}", (sx, cy, 0.80), (sx, cy, 0.40), par)
        make_bone(arm_data, f"l{tag}", (sx, cy, 0.40), (sx, cy, 0.04), f"u{tag}")
    bpy.ops.object.mode_set(mode="OBJECT")

    segs = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm_data.bones}
    bone_order = [b.name for b in arm_data.bones if b.name != "root"]
    vgs = {}
    for name in bone_order:
        vgs[name] = o.vertex_groups.new(name=name)

    verts = o.data.vertices
    raw_list = []
    for v in verts:
        p = v.co
        x, y, z = p.x, p.y, p.z
        raw = {}
        # body baseline pelvis/chest
        pp = smoothstep(-0.35, 0.42, y)
        raw["pelvis"] = pp * 2.0
        raw["chest"] = (1.0 - pp) * 2.0
        # head & tail overrides blended
        if y < -0.52 and z > 0.62:
            h = smoothstep(-0.54, -0.90, y)
            raw["head"] = h * 60.0
            raw["chest"] *= (1.0 - h * 0.85)
            raw["pelvis"] *= (1.0 - h * 0.85)
        if y > 0.66 and z > 0.66:
            tw = smoothstep(0.68, 0.95, y)
            raw["tail"] = tw * 60.0
            raw["pelvis"] *= (1.0 - tw * 0.8)
        # legs: blend into torso as z rises above 0.50
        leg_w = 1.0 - 0.88 * smoothstep(0.48, 0.82, z)
        side_t = smoothstep(-0.06, 0.06, x)  # 0 -> L(-x), 1 -> R(+x)
        for tag, sx, cy, front in legs:
            # lateral gate keeps central belly on body bones
            lat = smoothstep(0.08, 0.22, abs(x))
            prox_s = (side_t if sx > 0 else (1.0 - side_t))
            prox_y = smoothstep(-0.14, 0.08, y) if not front else (1.0 - smoothstep(-0.14, 0.08, y))
            gate = lat * (0.72 + 0.28 * prox_y) * (0.35 + 0.65 * prox_s)
            du = seg_dist(p, *segs[f"u{tag}"])
            dl = seg_dist(p, *segs[f"l{tag}"])
            wu = (1.0 / (du ** 4 + 1e-4)) * leg_w * gate * 0.012
            wl = (1.0 / (dl ** 4 + 1e-4)) * leg_w * gate * 0.012
            raw[f"u{tag}"] = raw.get(f"u{tag}", 0.0) + wu
            raw[f"l{tag}"] = raw.get(f"l{tag}", 0.0) + wl
        raw_list.append(raw)

    apply_weights(o, vgs, raw_list)
    parent_mesh_arm(o, arm)

    spec = {
        "loop": {"Idle": 2.0, "Walk": 1.07, "Run": 0.67},
        "once": ["Attack", "Hit", "Death"],
        "anims": build_wolf_anims(),
    }
    bake_actions(arm, spec["anims"])
    out = rf"{OUT_DIR}\wolf_rig.glb"
    export_glb(arm, out)
    print("EXPORTED", out)


def build_humanoid(kind):
    is_boss = (kind == "boss")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    bpy.ops.import_scene.gltf(filepath=rf"{SRC_DIR}\{kind}.glb")
    o = [x for x in bpy.context.scene.objects if x.type == "MESH"][0]
    o.data.transform(o.matrix_world)
    o.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()

    hip_z = 1.08 if is_boss else 0.94
    chest_top = 2.02 if is_boss else 1.55
    neck_bot = 1.96 if is_boss else 1.50
    neck_top = 2.14 if is_boss else 1.68
    head_tail_z = 2.56 if is_boss else 2.02
    sh_x = 0.50 if is_boss else 0.25
    el = (0.70, 1.52) if is_boss else (0.34, 1.00)
    wr = (0.63, -0.06, 1.10) if is_boss else (0.35, -0.02, 0.74)
    arm_gate_z = (0.92, 1.12) if is_boss else (0.58, 0.76)
    hip_x = 0.27 if is_boss else 0.12
    knee_z = 0.58 if is_boss else 0.46

    arm_data = bpy.data.armatures.new("BossRig" if is_boss else "PuppetRig")
    arm = bpy.data.objects.new("Rig", arm_data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    make_bone(arm_data, "root", (0, 0, 0), (0, 0, 0.3))
    make_bone(arm_data, "hips", (0, 0, hip_z - 0.12), (0, 0, hip_z + 0.1), "root")
    make_bone(arm_data, "chest", (0, 0, hip_z + 0.06), (0, 0, chest_top), "hips")
    make_bone(arm_data, "head", (0, 0, (neck_bot + neck_top) * 0.5), (0, 0, head_tail_z), "chest")
    for tag, s in [("L", 1), ("R", -1)]:
        make_bone(arm_data, f"arm{tag}", (s * sh_x, 0, chest_top - 0.04), (s * el[0], 0, el[1]), "chest")
        make_bone(arm_data, f"fore{tag}", (s * el[0], 0, el[1]), (s * wr[0], wr[1], wr[2]), f"arm{tag}")
        make_bone(arm_data, f"thigh{tag}", (s * hip_x, 0, hip_z), (s * hip_x, 0, knee_z), "hips")
        make_bone(arm_data, f"shin{tag}", (s * hip_x, 0, knee_z), (s * hip_x, 0, 0.06), f"thigh{tag}")
    # weapon bone parented to right forearm (held on -X side)
    if is_boss:
        make_bone(arm_data, "weapon", (wr[0] * -1, wr[1], wr[2]), (-0.80, -0.22, 3.3), "foreR")
    else:
        make_bone(arm_data, "weapon", (-0.35, 0.0, 1.05), (-0.45, 0.0, 2.3), "foreR")
    bpy.ops.object.mode_set(mode="OBJECT")

    segs = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm_data.bones}
    bone_names = [b.name for b in arm_data.bones if b.name != "root"]
    vgs = {n: o.vertex_groups.new(name=n) for n in bone_names}

    verts = o.data.vertices
    raw_list = []
    for v in verts:
        p = v.co
        x, y, z = p.x, p.y, p.z
        ax = abs(x)
        raw = {}
        # --- weapon assignment (protect spear / greatsword) ---
        wp = 0.0
        if is_boss:
            if (z > 2.64 and x < -0.20) or (x < -0.80 and z > 0.5) or ax > 0.97:
                wp = 1.0
            elif x < -0.62 and z > 1.05:
                wp = smoothstep(-0.60, -0.74, x)
        else:
            if x < -0.43 or z > 2.12:
                wp = 1.0
            elif x < -0.34 and (z < 0.62 or z > 1.52):
                wp = smoothstep(-0.33, -0.43, x)
        if wp > 0.98:
            raw_list.append({"weapon": 1.0})
            continue
        if wp > 0.0:
            raw["weapon"] = wp * 40.0

        # head vs chest
        h = smoothstep(neck_bot, neck_top, z)
        head_w = h * 50.0
        chest_w = (1.0 - h) * 2.0
        hips_w = 1.0 - h

        # arms
        arm_zg = smoothstep(arm_gate_z[0], arm_gate_z[1], z) * (1.0 - h)
        arm_xg = smoothstep(sh_x - 0.08, sh_x + 0.08, ax)
        arm_g = arm_zg * arm_xg * (1.0 - wp)
        if arm_g > 0.001:
            tag = "L" if x > 0 else "R"
            da = seg_dist(p, *segs[f"arm{tag}"])
            df = seg_dist(p, *segs[f"fore{tag}"])
            raw[f"arm{tag}"] = arm_g * (1.0 / (da ** 4 + 1e-4)) * 0.004
            raw[f"fore{tag}"] = arm_g * (1.0 / (df ** 4 + 1e-4)) * 0.004

        # legs + hips/skirt for lower body
        leg_zg = (1.0 - smoothstep(hip_z - 0.06, hip_z + 0.22, z)) * (1.0 - h) * (1.0 - arm_g)
        if leg_zg > 0.001:
            tagL = "L" if x >= 0 else "R"
            tagR = "R" if x >= 0 else "L"
            wL = smoothstep(-0.07, 0.07, x) if x >= 0 else (1.0 - smoothstep(-0.07, 0.07, -x))
            wL = smoothstep(0.0, 0.10, x)
            for side, sw in [(tagL if x >= 0 else tagL, 1.0)]:
                pass
            # left(+x) and right(-x) legs blend across centerline for skirt
            for tag, sw in [("L", smoothstep(-0.09, 0.09, x)), ("R", 1.0 - smoothstep(-0.09, 0.09, x))]:
                dt = seg_dist(p, *segs[f"thigh{tag}"])
                ds = seg_dist(p, *segs[f"shin{tag}"])
                raw[f"thigh{tag}"] = raw.get(f"thigh{tag}", 0.0) + leg_zg * sw * (1.0 / (dt ** 3.5 + 1e-4)) * 0.006
                raw[f"shin{tag}"] = raw.get(f"shin{tag}", 0.0) + leg_zg * sw * (1.0 / (ds ** 3.5 + 1e-4)) * 0.006
        body_rest = 1.0 - arm_g * 0.85 - (leg_zg * 0.55)
        hips_z = smoothstep(hip_z - 0.35, hip_z + 0.1, z)
        raw["hips"] = raw.get("hips", 0.0) + body_rest * (1.0 - hips_z * 0.35) * 3.0
        raw["chest"] = raw.get("chest", 0.0) + body_rest * chest_w * (1.2 + hips_z)
        raw["head"] = raw.get("head", 0.0) + head_w
        # clean tiny weights
        clean = {k: val for k, val in raw.items() if val > 0.002}
        raw_list.append(clean)

    apply_weights(o, vgs, raw_list)
    parent_mesh_arm(o, arm)

    anims = build_boss_anims() if is_boss else build_puppet_anims()
    spec = {"anims": anims}
    bake_actions(arm, spec["anims"])
    out = rf"{OUT_DIR}\{kind}_rig.glb"
    export_glb(arm, out)
    print("EXPORTED", out)


def apply_weights(o, vgs, raw_list):
    names = list(vgs.keys())
    buckets = {n: {} for n in names}  # weight rounded -> list of indices
    for vi, raw in enumerate(raw_list):
        tot = sum(raw.values())
        if tot <= 0:
            buckets["hips" if "hips" in buckets else names[0]][1.0] = buckets["hips" if "hips" in buckets else names[0]].get(1.0, []) + [vi]
            continue
        norm = {k: val / tot for k, val in raw.items() if val / tot >= 0.03}
        s2 = sum(norm.values())
        for k, w in norm.items():
            if k not in buckets:
                continue
            wq = round(w / s2, 3)
            buckets[k].setdefault(wq, []).append(vi)
    for n in names:
        for wq, idxs in buckets[n].items():
            if wq > 0 and idxs:
                vgs[n].add(idxs, wq, "REPLACE")


def parent_mesh_arm(o, arm):
    o.parent = arm
    mod = o.modifiers.new("Armature", "ARMATURE")
    mod.object = arm


# ---------------------------------------------------------------------------
# Pose helpers: specs per bone = list of (axis_world, deg), plus root offset
# ---------------------------------------------------------------------------
def bake_actions(arm, anims):
    if arm.animation_data is None:
        arm.animation_data_create()
    scene = bpy.context.scene
    scene.render.fps = FPS
    deform_bones = [b.name for b in arm.data.bones if b.name != "root"]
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
            # optional floor correction offset applied via root bone location
            foff = entry.get("_foff", 0.0)
            for bname in ["root"] + deform_bones:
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
                if bname == "root":
                    off = Vector((root_off.x, root_off.y, root_off.z + foff))
                    pb.location = r_inv @ off
                else:
                    pb.location = Vector((0, 0, 0))
                pb.keyframe_insert("rotation_quaternion", frame=f)
                if bname == "root":
                    pb.keyframe_insert("location", frame=f)
        # floor correction: ensure posed mesh never sinks below ground_z
        floor_targets = clip.get("floors", {})
        for f in frames:
            target_min = floor_targets.get(f, clip.get("floor_default", 0.02))
            scene.frame_set(f)
            bpy.context.view_layer.update()
            min_z = compute_posed_min_z(arm, o=find_mesh_obj(arm))
            if min_z < -10:
                continue
            delta_z = target_min - min_z
            if abs(delta_z) > 0.003:
                entry = clip["keys"][f]
                entry["_foff"] = entry.get("_foff", 0.0) + delta_z
        # re-key root location after floor correction
        scene.frame_set(1)
        for f in frames:
            scene.frame_set(f)
            pb = arm.pose.bones["root"]
            r_inv = pb.bone.matrix_local.to_quaternion().inverted()
            ro = entry_root(clip, f)
            pb.location = r_inv @ Vector((ro[0], ro[1], ro[2] + entry_foff(clip, f)))
            pb.keyframe_insert("location", frame=f)
        # push to NLA track named after action
        track = arm.animation_data.nla_tracks.new()
        track.name = name
        start = int(min(frames))
        track.strips.new(name, start, act)
        track.mute = True
    arm.animation_data.action = None


def entry_root(clip, f):
    return clip["keys"][f].get("root", (0.0, 0.0, 0.0))


def entry_foff(clip, f):
    return clip["keys"][f].get("_foff", 0.0)


def find_mesh_obj(arm):
    for ch in arm.children:
        if ch.type == "MESH":
            return ch
    return None


def compute_posed_min_z(arm, o):
    # approximate fast min z using bone head/tail posed positions + body radius bounds via actual mesh sampling
    # For exactness use skinned vertex positions on a subsample of every 2nd vertex plus extremes
    mesh = o.data
    n = len(mesh.vertices)
    mins = 999.0
    # Build per-vertex group weights map once? Simpler: transform bone rest matrices of key points
    # Use deformed evaluated mesh via depsgraph for exact floor check (fast enough for ~12 keyframes per clip)
    dg = bpy.context.evaluated_depsgraph_get()
    oe = o.evaluated_get(dg)
    me = oe.to_mesh()
    if me is None:
        return 0.0
    mw = oe.matrix_world
    step = 1 if n < 9000 else 2
    for i in range(0, n, step):
        z = (mw @ me.vertices[i].co).z
        if z < mins:
            mins = z
    oe.to_mesh_clear()
    return mins


def export_glb(arm, path):
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    for ch in arm.children:
        ch.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=False,
        export_skins=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_force_sampling=True,
        export_frame_step=1,
        export_optimize_animation_size=False,
    )


# Keyframe interpolation helper: lerp pose dicts at explicit keys
def make_keys(key_list, fps=FPS):
    # key_list: sorted list of (frame, pose_dict). Values within pose: bone -> list of (axis, deg) or ("ROOT", x,y,z)
    out = {}
    for f, pose in key_list:
        out[int(f)] = pose
    return {"keys": out}


def blend_pose(p0, p1, t):
    res = {}
    keys = set(p0.keys()) | set(p1.keys())
    for k in keys:
        if k == "root":
            r0 = p0.get("root", (0.0, 0.0, 0.0))
            r1 = p1.get("root", (0.0, 0.0, 0.0))
            res["root"] = tuple(r0[i] * (1 - t) + r1[i] * t for i in range(3))
            continue
        l0 = p0.get(k, [])
        l1 = p1.get(k, [])
        # same-length axis lists only: sum angles along each matching axis if same axis, else concat scaled
        n = max(len(l0), len(l1))
        lst = []
        for i in range(n):
            a0 = l0[i] if i < len(l0) else (l1[i][0], 0.0)
            a1 = l1[i] if i < len(l1) else (l0[i][0], 0.0)
            if a0[0] == a1[0]:
                lst.append((a0[0], a0[1] * (1 - t) + a1[1] * t))
            else:
                lst.append((a0[0], a0[1] * (1 - t)))
                lst.append((a1[0], a1[1] * t))
        if lst:
            res[k] = lst
    return res


def loop_pose(pose_fn, period_frames, samples):
    # samples evenly over 0..1 excluding endpoint so looping wraps cleanly
    keys = []
    for i in range(samples + 1):
        u = i / samples
        keys.append((1 + u * period_frames, pose_fn(u)))
    # make first and last identical for clean loop
    keys[-1] = (keys[-1][0], pose_fn(0.0))
    return make_keys(keys)


def humanoid_idle_pose(breath=0.0):
    return {
        "root": (0.0, 0.0, -0.015 + breath * 0.012),
        "hips": [(X_AXIS, 2.0)],
        "chest": [(X_AXIS, 5.0 + breath * 2.0), (Z_AXIS, 4.0)],
        "head": [(X_AXIS, -4.0), (Z_AXIS, -4.0)],
        "armL": [(X_AXIS, -16.0 + breath * 2.0), (Z_AXIS, 9.0)],
        "foreL": [(X_AXIS, -32.0)],
        "armR": [(X_AXIS, -18.0 + breath * 2.0), (Z_AXIS, -9.0)],
        "foreR": [(X_AXIS, -38.0)],
        "thighL": [(X_AXIS, -7.0)],
        "shinL": [(X_AXIS, 10.0)],
        "thighR": [(X_AXIS, 6.0)],
        "shinR": [(X_AXIS, 8.0)],
    }


def humanoid_walk_pose(u, amp=1.0, run=False):
    p = u * 2.0 * math.pi
    leg_amp = (36.0 if run else 23.0) * amp
    aL = -leg_amp * math.cos(p)
    aR = -aL
    kneeL = (48.0 if run else 26.0) * max(0.0, math.sin(p + 0.5)) + (12.0 if run else 8.0)
    kneeR = (48.0 if run else 26.0) * max(0.0, math.sin(p + math.pi + 0.5)) + (12.0 if run else 8.0)
    bob = (-0.03 + 0.04 * abs(math.cos(p))) if not run else (-0.06 + 0.10 * max(0.0, math.sin(p)))
    lean = 14.0 if run else 4.0
    arm_amp = 40.0 if run else 22.0
    armL = aR * (arm_amp / leg_amp) - (8.0 if run else 4.0)
    armR = aL * (arm_amp / leg_amp) - (8.0 if run else 4.0)
    return {
        "root": (0.0, 0.0, bob),
        "hips": [(X_AXIS, lean * 0.4), (Z_AXIS, 5.0 * math.sin(p))],
        "chest": [(X_AXIS, lean), (Z_AXIS, -9.0 * math.sin(p))],
        "head": [(X_AXIS, -lean * 0.5), (Z_AXIS, 4.0 * math.sin(p))],
        "thighL": [(X_AXIS, aL)],
        "shinL": [(X_AXIS, kneeL)],
        "thighR": [(X_AXIS, aR)],
        "shinR": [(X_AXIS, kneeR)],
        "armL": [(X_AXIS, armL), (Z_AXIS, 6.0)],
        "foreL": [(X_AXIS, -55.0 if run else -22.0)],
        "armR": [(X_AXIS, armR), (Z_AXIS, -6.0)],
        "foreR": [(X_AXIS, -65.0 if run else -42.0)],
    }


def build_puppet_anims():
    idle0 = humanoid_idle_pose(0.0)
    atk_keys = [
        (1, idle0),
        (7, blend_pose(idle0, {
            "root": (0, 0.12, -0.06), "hips": [(Z_AXIS, 12)], "chest": [(X_AXIS, -8), (Z_AXIS, 22)],
            "head": [(Z_AXIS, -18)], "armR": [(X_AXIS, 12), (Z_AXIS, -14)], "foreR": [(X_AXIS, -20)],
            "armL": [(X_AXIS, -35)], "foreL": [(X_AXIS, -45)],
            "thighR": [(X_AXIS, 22)], "shinR": [(X_AXIS, 26)], "thighL": [(X_AXIS, -16)], "shinL": [(X_AXIS, 22)],
        }, 1.0)),
        (15, blend_pose(idle0, {
            "root": (0, 0.12, -0.06), "hips": [(Z_AXIS, 14)], "chest": [(X_AXIS, -8), (Z_AXIS, 26)],
            "head": [(Z_AXIS, -20)], "armR": [(X_AXIS, 16)], "foreR": [(X_AXIS, -16)],
            "armL": [(X_AXIS, -35)], "foreL": [(X_AXIS, -45)],
            "thighR": [(X_AXIS, 24)], "shinR": [(X_AXIS, 28)], "thighL": [(X_AXIS, -18)], "shinL": [(X_AXIS, 24)],
        }, 1.0)),
        # thrust peak: spear driven forward horizontally, deep forward stance
        (17, {
            "root": (0, -0.38, -0.10), "hips": [(X_AXIS, 14), (Z_AXIS, -14)], "chest": [(X_AXIS, 22), (Z_AXIS, -24)],
            "head": [(X_AXIS, -14), (Z_AXIS, 10)], "armR": [(X_AXIS, -62), (Z_AXIS, 14)], "foreR": [(X_AXIS, -18)],
            "weapon": [(X_AXIS, 28)], "armL": [(X_AXIS, 26), (Z_AXIS, 22)], "foreL": [(X_AXIS, -30)],
            "thighL": [(X_AXIS, -38)], "shinL": [(X_AXIS, 26)], "thighR": [(X_AXIS, 30)], "shinR": [(X_AXIS, 12)],
        }),
        (22, blend_pose(idle0, {
            "root": (0, -0.30, -0.08), "hips": [(X_AXIS, 10), (Z_AXIS, -10)], "chest": [(X_AXIS, 16), (Z_AXIS, -16)],
            "head": [(X_AXIS, -10)], "armR": [(X_AXIS, -52), (Z_AXIS, 10)], "foreR": [(X_AXIS, -20)],
            "weapon": [(X_AXIS, 24)], "thighL": [(X_AXIS, -30)], "shinL": [(X_AXIS, 22)], "thighR": [(X_AXIS, 24)], "shinR": [(X_AXIS, 10)],
        }, 1.0)),
        (30, idle0),
    ]
    hit_keys = [
        (1, idle0),
        (3, {
            "root": (0, 0.10, -0.04), "hips": [(X_AXIS, -12)], "chest": [(X_AXIS, -24), (Z_AXIS, -8)],
            "head": [(X_AXIS, -26)], "armL": [(X_AXIS, 8), (Z_AXIS, 28)], "foreL": [(X_AXIS, -30)],
            "armR": [(X_AXIS, -5), (Z_AXIS, -26)], "foreR": [(X_AXIS, -20)],
            "thighL": [(X_AXIS, -12)], "shinL": [(X_AXIS, 22)], "thighR": [(X_AXIS, 14)], "shinR": [(X_AXIS, 18)],
        }),
        (7, blend_pose(idle0, {
            "root": (0, 0.05, -0.02), "chest": [(X_AXIS, -10)], "head": [(X_AXIS, -10)],
        }, 1.0)),
        (10, idle0),
    ]
    death_keys = [
        (1, idle0),
        (7, {
            "root": (0, 0.05, -0.38), "hips": [(X_AXIS, 22)], "chest": [(X_AXIS, 28)], "head": [(X_AXIS, 20)],
            "armL": [(X_AXIS, 10), (Z_AXIS, 18)], "foreL": [(X_AXIS, -20)], "armR": [(X_AXIS, 10), (Z_AXIS, -18)], "foreR": [(X_AXIS, -20)],
            "thighL": [(X_AXIS, -52)], "shinL": [(X_AXIS, 68)], "thighR": [(X_AXIS, -48)], "shinR": [(X_AXIS, 62)],
        }),
        (14, {
            "root": (0, 0.30, -0.72), "hips": [(X_AXIS, -38)], "chest": [(X_AXIS, 8)], "head": [(X_AXIS, -10)],
            "armL": [(X_AXIS, -15), (Z_AXIS, 35)], "foreL": [(X_AXIS, -12)], "armR": [(X_AXIS, -15), (Z_AXIS, -35)], "foreR": [(X_AXIS, -12)],
            "thighL": [(X_AXIS, -20)], "shinL": [(X_AXIS, 24)], "thighR": [(X_AXIS, -18)], "shinR": [(X_AXIS, 20)],
        }),
        (22, {
            "root": (0, 0.42, -0.86), "hips": [(X_AXIS, -84)], "chest": [(X_AXIS, 4)], "head": [(X_AXIS, 6)],
            "armL": [(X_AXIS, -10), (Z_AXIS, 52)], "foreL": [(X_AXIS, -10)], "armR": [(X_AXIS, -10), (Z_AXIS, -52)], "foreR": [(X_AXIS, -10)],
            "thighL": [(X_AXIS, 6)], "shinL": [(X_AXIS, 12)], "thighR": [(X_AXIS, -8)], "shinR": [(X_AXIS, 10)],
        }),
        (26, {
            "root": (0, 0.42, -0.87), "hips": [(X_AXIS, -86)], "chest": [(X_AXIS, 4)], "head": [(X_AXIS, 8)],
            "armL": [(X_AXIS, -8), (Z_AXIS, 56)], "foreL": [(X_AXIS, -8)], "armR": [(X_AXIS, -8), (Z_AXIS, -56)], "foreR": [(X_AXIS, -8)],
            "thighL": [(X_AXIS, 8)], "shinL": [(X_AXIS, 14)], "thighR": [(X_AXIS, -6)], "shinR": [(X_AXIS, 12)],
        }),
    ]
    return {
        "Idle": loop_pose(lambda u: humanoid_idle_pose(math.sin(2 * math.pi * u)), 60, 6),
        "Walk": loop_pose(lambda u: humanoid_walk_pose(u, 1.0, False), 32, 8),
        "Run": loop_pose(lambda u: humanoid_walk_pose(u, 1.0, True), 22, 8),
        "Attack": make_keys(atk_keys),
        "Hit": make_keys(hit_keys),
        "Death": dict(make_keys(death_keys), floor_default=0.03, floors={7: 0.02}),
    }


def build_boss_anims():
    idle0 = humanoid_idle_pose(0.0)
    atk_keys = [
        (1, idle0),
        (10, {
            "root": (0, 0.10, 0.04), "hips": [(Z_AXIS, 18)], "chest": [(X_AXIS, -12), (Z_AXIS, 26)],
            "head": [(Z_AXIS, -20)], "armR": [(X_AXIS, -140), (Z_AXIS, -25)], "foreR": [(X_AXIS, -25)],
            "weapon": [(Z_AXIS, 10)], "armL": [(X_AXIS, -55), (Z_AXIS, 18)], "foreL": [(X_AXIS, -40)],
            "thighL": [(X_AXIS, -14)], "shinL": [(X_AXIS, 22)], "thighR": [(X_AXIS, 20)], "shinR": [(X_AXIS, 22)],
        }),
        (15, {
            "root": (0, 0.10, 0.04), "hips": [(Z_AXIS, 20)], "chest": [(X_AXIS, -14), (Z_AXIS, 28)],
            "head": [(Z_AXIS, -22)], "armR": [(X_AXIS, -152), (Z_AXIS, -30)], "foreR": [(X_AXIS, -20)],
            "armL": [(X_AXIS, -60), (Z_AXIS, 20)], "foreL": [(X_AXIS, -42)],
            "thighL": [(X_AXIS, -15)], "shinL": [(X_AXIS, 24)], "thighR": [(X_AXIS, 22)], "shinR": [(X_AXIS, 24)],
        }),
        (17, {
            "root": (0, -0.44, -0.15), "hips": [(X_AXIS, 18), (Z_AXIS, -16)], "chest": [(X_AXIS, 34), (Z_AXIS, -28)],
            "head": [(X_AXIS, -20), (Z_AXIS, 14)], "armR": [(X_AXIS, -38), (Z_AXIS, 8)], "foreR": [(X_AXIS, -8)],
            "armL": [(X_AXIS, 22), (Z_AXIS, 30)], "foreL": [(X_AXIS, -20)],
            "thighL": [(X_AXIS, -42)], "shinL": [(X_AXIS, 30)], "thighR": [(X_AXIS, 34)], "shinR": [(X_AXIS, 16)],
        }),
        (23, blend_pose(idle0, {
            "root": (0, -0.30, -0.10), "chest": [(X_AXIS, 22), (Z_AXIS, -18)], "armR": [(X_AXIS, -48)],
        }, 1.0)),
        (30, idle0),
    ]
    heavy_keys = [
        (1, idle0),
        (12, {
            "root": (0, 0.14, 0.08), "hips": [(X_AXIS, -8)], "chest": [(X_AXIS, -20)], "head": [(X_AXIS, -12)],
            "armR": [(X_AXIS, -165), (Z_AXIS, -18)], "foreR": [(X_AXIS, -18)], "armL": [(X_AXIS, -165), (Z_AXIS, 18)], "foreL": [(X_AXIS, -18)],
            "thighL": [(X_AXIS, -12)], "shinL": [(X_AXIS, 18)], "thighR": [(X_AXIS, -10)], "shinR": [(X_AXIS, 16)],
        }),
        (21, {
            "root": (0, 0.14, 0.12), "hips": [(X_AXIS, -10)], "chest": [(X_AXIS, -24)], "head": [(X_AXIS, -14)],
            "armR": [(X_AXIS, -172), (Z_AXIS, -20)], "foreR": [(X_AXIS, -14)], "armL": [(X_AXIS, -172), (Z_AXIS, 20)], "foreL": [(X_AXIS, -14)],
            "thighL": [(X_AXIS, -14)], "shinL": [(X_AXIS, 20)], "thighR": [(X_AXIS, -12)], "shinR": [(X_AXIS, 18)],
        }),
        (23, {
            "root": (0, -0.48, -0.26), "hips": [(X_AXIS, 26)], "chest": [(X_AXIS, 42)], "head": [(X_AXIS, -12)],
            "armR": [(X_AXIS, -72), (Z_AXIS, -10)], "foreR": [(X_AXIS, -6)], "armL": [(X_AXIS, -72), (Z_AXIS, 10)], "foreL": [(X_AXIS, -6)],
            "thighL": [(X_AXIS, -56)], "shinL": [(X_AXIS, 66)], "thighR": [(X_AXIS, -46)], "shinR": [(X_AXIS, 58)],
        }),
        (31, {
            "root": (0, -0.44, -0.22), "hips": [(X_AXIS, 22)], "chest": [(X_AXIS, 34)], "head": [(X_AXIS, -10)],
            "armR": [(X_AXIS, -66), (Z_AXIS, -12)], "foreR": [(X_AXIS, -10)], "armL": [(X_AXIS, -66), (Z_AXIS, 12)], "foreL": [(X_AXIS, -10)],
            "thighL": [(X_AXIS, -48)], "shinL": [(X_AXIS, 56)], "thighR": [(X_AXIS, -40)], "shinR": [(X_AXIS, 50)],
        }),
        (48, idle0),
    ]
    charge_keys = [
        (1 + int(u * 22), {
            "root": (0, -0.1, -0.05 + 0.06 * abs(math.sin(2 * math.pi * u))),
            "hips": [(X_AXIS, 18), (Z_AXIS, 6 * math.sin(2 * math.pi * u))],
            "chest": [(X_AXIS, 32), (Z_AXIS, -10 * math.sin(2 * math.pi * u))], "head": [(X_AXIS, -26)],
            "armR": [(X_AXIS, -85)], "foreR": [(X_AXIS, -10)], "armL": [(X_AXIS, -20 + 30 * math.sin(2 * math.pi * u)), (Z_AXIS, 14)], "foreL": [(X_AXIS, -40)],
            "thighL": [(X_AXIS, -40 * math.cos(2 * math.pi * u))], "shinL": [(X_AXIS, 30 + 24 * max(0.0, math.sin(2 * math.pi * u)))],
            "thighR": [(X_AXIS, 40 * math.cos(2 * math.pi * u))], "shinR": [(X_AXIS, 30 + 24 * max(0.0, -math.sin(2 * math.pi * u)))],
        }) for u in [0.0, 0.25, 0.5, 0.75, 1.0]
    ]
    cast_keys = [
        (1, idle0),
        (12, {
            "root": (0, 0.0, 0.10), "chest": [(X_AXIS, -16)], "head": [(X_AXIS, -18)],
            "armL": [(X_AXIS, -95), (Z_AXIS, 65)], "foreL": [(X_AXIS, -15)], "armR": [(X_AXIS, -95), (Z_AXIS, -65)], "foreR": [(X_AXIS, -15)],
            "thighL": [(X_AXIS, -10)], "shinL": [(X_AXIS, 14)], "thighR": [(X_AXIS, -10)], "shinR": [(X_AXIS, 14)],
        }),
        (20, {
            "root": (0, 0.0, 0.14), "chest": [(X_AXIS, -22)], "head": [(X_AXIS, -24)],
            "armL": [(X_AXIS, -172), (Z_AXIS, 22)], "foreL": [(X_AXIS, -12)], "armR": [(X_AXIS, -172), (Z_AXIS, -22)], "foreR": [(X_AXIS, -12)],
            "thighL": [(X_AXIS, -8)], "shinL": [(X_AXIS, 12)], "thighR": [(X_AXIS, -8)], "shinR": [(X_AXIS, 12)],
        }),
        (30, idle0),
    ]
    hit_keys = [
        (1, idle0),
        (3, {"root": (0, 0.05, -0.03), "chest": [(X_AXIS, -12)], "head": [(X_AXIS, -14)], "armR": [(X_AXIS, -8)]}),
        (8, idle0),
    ]
    death_keys = [
        (1, idle0),
        (8, {
            "root": (0, 0.05, -0.42), "hips": [(X_AXIS, 24)], "chest": [(X_AXIS, 30)], "head": [(X_AXIS, 22)],
            "armL": [(X_AXIS, 10), (Z_AXIS, 20)], "foreL": [(X_AXIS, -18)], "armR": [(X_AXIS, 10), (Z_AXIS, -20)], "foreR": [(X_AXIS, -18)],
            "thighL": [(X_AXIS, -54)], "shinL": [(X_AXIS, 70)], "thighR": [(X_AXIS, -50)], "shinR": [(X_AXIS, 64)],
        }),
        (16, {
            "root": (0, 0.32, -0.75), "hips": [(X_AXIS, -40)], "chest": [(X_AXIS, 10)], "head": [(X_AXIS, -10)],
            "armL": [(X_AXIS, -15), (Z_AXIS, 38)], "foreL": [(X_AXIS, -10)], "armR": [(X_AXIS, -15), (Z_AXIS, -38)], "foreR": [(X_AXIS, -10)],
            "thighL": [(X_AXIS, -22)], "shinL": [(X_AXIS, 26)], "thighR": [(X_AXIS, -18)], "shinR": [(X_AXIS, 22)],
        }),
        (25, {
            "root": (0, 0.45, -0.92), "hips": [(X_AXIS, -86)], "chest": [(X_AXIS, 4)], "head": [(X_AXIS, 8)],
            "armL": [(X_AXIS, -8), (Z_AXIS, 58)], "foreL": [(X_AXIS, -8)], "armR": [(X_AXIS, -8), (Z_AXIS, -58)], "foreR": [(X_AXIS, -8)],
            "thighL": [(X_AXIS, 8)], "shinL": [(X_AXIS, 14)], "thighR": [(X_AXIS, -6)], "shinR": [(X_AXIS, 12)],
        }),
        (28, {
            "root": (0, 0.45, -0.93), "hips": [(X_AXIS, -87)], "chest": [(X_AXIS, 4)], "head": [(X_AXIS, 8)],
            "armL": [(X_AXIS, -8), (Z_AXIS, 60)], "foreL": [(X_AXIS, -8)], "armR": [(X_AXIS, -8), (Z_AXIS, -60)], "foreR": [(X_AXIS, -8)],
            "thighL": [(X_AXIS, 10)], "shinL": [(X_AXIS, 14)], "thighR": [(X_AXIS, -6)], "shinR": [(X_AXIS, 12)],
        }),
    ]
    return {
        "Idle": loop_pose(lambda u: humanoid_idle_pose(math.sin(2 * math.pi * u)), 60, 6),
        "Walk": loop_pose(lambda u: humanoid_walk_pose(u, 1.05, False), 32, 8),
        "Run": loop_pose(lambda u: humanoid_walk_pose(u, 1.0, True), 24, 8),
        "Attack": make_keys(atk_keys),
        "Heavy": make_keys(heavy_keys),
        "Charge": make_keys(charge_keys),
        "Cast": make_keys(cast_keys),
        "Hit": make_keys(hit_keys),
        "Death": dict(make_keys(death_keys), floor_default=0.03),
    }


def build_wolf_anims():
    def idle(u):
        b = math.sin(2 * math.pi * u)
        return {
            "root": (0, 0, 0.015 * b), "pelvis": [(X_AXIS, 2.0 * b)], "chest": [(X_AXIS, -2.5 * b)],
            "head": [(X_AXIS, 3.0 * b), (Z_AXIS, 9.0 * math.sin(4 * math.pi * u))],
            "tail": [(Z_AXIS, 16.0 * math.sin(2 * math.pi * u))],
            "uFL": [(X_AXIS, -2.0)], "lFL": [(X_AXIS, 3.0)], "uFR": [(X_AXIS, 2.0)], "lFR": [(X_AXIS, 3.0)],
            "uBL": [(X_AXIS, 2.0)], "lBL": [(X_AXIS, 4.0)], "uBR": [(X_AXIS, -2.0)], "lBR": [(X_AXIS, 4.0)],
        }

    def gait(u, gallop=False):
        p = 2 * math.pi * u
        legs = {}
        if not gallop:
            phases = [("FL", 0.0), ("BR", 0.25), ("FR", 0.5), ("BL", 0.75)]
            for tag, ph in phases:
                a = -21.0 * math.cos(2 * math.pi * (u + ph))
                k = 22.0 * max(0.0, math.sin(2 * math.pi * (u + ph) + 0.6)) + 4.0
                legs[f"u{tag}"] = [(X_AXIS, a)]
                legs[f"l{tag}"] = [(X_AXIS, k)]
            return dict({
                "root": (0, 0, 0.02 * math.cos(4 * p)), "pelvis": [(X_AXIS, 2.0 * math.sin(p)), (Z_AXIS, 3.0 * math.sin(p))],
                "chest": [(X_AXIS, 2.0 * math.sin(p + 0.6))], "head": [(X_AXIS, -3.0 * math.sin(p))],
                "tail": [(Z_AXIS, 10.0 * math.sin(p))],
            }, **legs)
        # gallop bounds: front pair & rear pair, spine flex + suspension bounce
        for tag, ph in [("FL", 0.0), ("FR", 0.12), ("BL", 0.45), ("BR", 0.57)]:
            q = u - ph
            a = -36.0 * math.cos(2 * math.pi * q)
            k = (42.0 if tag[0] == "F" else 32.0) * max(0.0, math.sin(2 * math.pi * q + 0.9)) + 6.0
            legs[f"u{tag}"] = [(X_AXIS, a)]
            legs[f"l{tag}"] = [(X_AXIS, k)]
        b = math.sin(2 * math.pi * u)
        return dict({
            "root": (0, 0, 0.11 * math.sin(p - 0.5)), "pelvis": [(X_AXIS, -11.0 * b)], "chest": [(X_AXIS, 10.0 * b)],
            "head": [(X_AXIS, -7.0 * b)], "tail": [(X_AXIS, -10.0 * b), (Z_AXIS, 8.0 * math.sin(p))],
        }, **legs)

    atk_keys = [
        (1, idle(0.0)),
        (12, {
            "root": (0, 0.10, -0.17), "pelvis": [(X_AXIS, 12)], "chest": [(X_AXIS, 10)], "head": [(X_AXIS, -24)],
            "tail": [(X_AXIS, -20)], "uFL": [(X_AXIS, -24)], "lFL": [(X_AXIS, 32)], "uFR": [(X_AXIS, -24)], "lFR": [(X_AXIS, 32)],
            "uBL": [(X_AXIS, 22)], "lBL": [(X_AXIS, 30)], "uBR": [(X_AXIS, 22)], "lBR": [(X_AXIS, 30)],
        }),
        (17, {
            "root": (0, -0.62, 0.08), "pelvis": [(X_AXIS, -14)], "chest": [(X_AXIS, 14)], "head": [(X_AXIS, 20)],
            "tail": [(X_AXIS, -26)], "uFL": [(X_AXIS, -58)], "lFL": [(X_AXIS, 8)], "uFR": [(X_AXIS, -52)], "lFR": [(X_AXIS, 8)],
            "uBL": [(X_AXIS, 38)], "lBL": [(X_AXIS, 12)], "uBR": [(X_AXIS, 38)], "lBR": [(X_AXIS, 12)],
        }),
        (23, {
            "root": (0, -0.34, -0.06), "pelvis": [(X_AXIS, 4)], "chest": [(X_AXIS, 8)], "head": [(X_AXIS, 4)],
            "uFL": [(X_AXIS, -24)], "lFL": [(X_AXIS, 18)], "uFR": [(X_AXIS, -24)], "lFR": [(X_AXIS, 18)],
            "uBL": [(X_AXIS, 14)], "lBL": [(X_AXIS, 18)], "uBR": [(X_AXIS, 14)], "lBR": [(X_AXIS, 18)],
        }),
        (30, idle(0.0)),
    ]
    hit_keys = [
        (1, idle(0.0)),
        (3, {
            "root": (0, 0.12, -0.06), "pelvis": [(X_AXIS, 10), (Z_AXIS, -10)], "chest": [(X_AXIS, 12), (Z_AXIS, -12)],
            "head": [(X_AXIS, 16), (Z_AXIS, -20)], "uFL": [(X_AXIS, -18)], "uFR": [(X_AXIS, -10)], "lFR": [(X_AXIS, 25)],
        }),
        (10, idle(0.0)),
    ]
    death_keys = [
        (1, idle(0.0)),
        (8, {
            "root": (0, 0.08, -0.26), "pelvis": [(X_AXIS, 8), (Y_AXIS, -28)], "chest": [(X_AXIS, 8), (Y_AXIS, -24)], "head": [(Z_AXIS, -16), (X_AXIS, 8)],
            "uFL": [(Z_AXIS, -18)], "uFR": [(Z_AXIS, 18), (X_AXIS, -14)], "uBL": [(Z_AXIS, -14)], "uBR": [(Z_AXIS, 14)],
            "lFL": [(X_AXIS, 24)], "lFR": [(X_AXIS, 24)],
        }),
        (20, {
            "root": (0, 0.16, -0.56), "pelvis": [(Y_AXIS, -74)], "chest": [(Y_AXIS, -66)], "head": [(Z_AXIS, -22), (X_AXIS, 12)], "tail": [(X_AXIS, 18)],
            "uFL": [(Z_AXIS, -28)], "uFR": [(Z_AXIS, 34), (X_AXIS, -10)], "uBL": [(Z_AXIS, -24)], "uBR": [(Z_AXIS, 28)],
            "lFL": [(X_AXIS, 28)], "lFR": [(X_AXIS, 20)], "lBL": [(X_AXIS, 26)], "lBR": [(X_AXIS, 22)],
        }),
        (26, {
            "root": (0, 0.16, -0.57), "pelvis": [(Y_AXIS, -76)], "chest": [(Y_AXIS, -68)], "head": [(Z_AXIS, -24), (X_AXIS, 14)], "tail": [(X_AXIS, 20)],
            "uFL": [(Z_AXIS, -28)], "uFR": [(Z_AXIS, 36), (X_AXIS, -10)], "uBL": [(Z_AXIS, -24)], "uBR": [(Z_AXIS, 28)],
            "lFL": [(X_AXIS, 30)], "lFR": [(X_AXIS, 20)], "lBL": [(X_AXIS, 26)], "lBR": [(X_AXIS, 22)],
        }),
    ]
    return {
        "Idle": loop_pose(idle, 60, 6),
        "Walk": loop_pose(lambda u: gait(u, False), 32, 8),
        "Run": loop_pose(lambda u: gait(u, True), 20, 10),
        "Attack": make_keys(atk_keys),
        "Hit": make_keys(hit_keys),
        "Death": dict(make_keys(death_keys), floor_default=0.03),
    }


if __name__ == "__main__":
    build_wolf()
    build_humanoid("puppet")
    build_humanoid("boss")
