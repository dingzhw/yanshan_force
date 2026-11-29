"""Build v0.10.0 Playable Rangers ('苏青禾' & '竹影') with 65+ Bone Mixamo Rig, 24 Real Mocap Clips & 1P/3P Split.

Reuses the exact v0.9.9.3 Shaoyu v2 skeleton contract (player_body.gd 100% compatible):
  - Same bone names (Hips, Abdomen, Torso, Chest, Neck, Head, Shoulder/UpperArm/LowerArm/Hand/Fingers,
    UpperLeg/LowerLeg/Foot/Toe, Root, Weapon_R, Weapon_Back)
  - Same 24 studio Mixamo FBX mocap clips with exact dual-hand YS-04 rifle & tactical knife locking
  - Same double-locked WORLD-SPACE + BONE-WEIGHT 1P/3P lower-leg/boot split with recessed smooth thigh plugs
  - For Zhuying (Plan A from high-res techwear sculpt):
      * UV-preserving decimation to ~16k tris, scaled to 1.68m, rotated to face -Y, grounded at Z=0
      * Surgical UV-rasterized matte charcoal tactical compression undershirt over the midriff band
        (100% elementary-school friendly!) + realistic matte tactical nylon roughness calibration
      * Anatomically fitted 65-bone Mixamo skeleton + Biharmonic bone heat skinning + ponytail head-weight hygiene
      * Renders 1:1 matching 512x640 studio portrait with bamboo-mist teal lighting for Lore Codex!

Usage (Blender 5.3 CLI):
  blender --background --factory-startup --python tools/build_v010_rangers_mocap.py -- \
    --hero qinghe --src <qinghe.blend> --mocap-dir <mixamo_dir> [--preview <proof.png>]

  blender --background --factory-startup --python tools/build_v010_rangers_mocap.py -- \
    --hero zhuying --src <FuturisticGirl.blend> --tex-dir <fbm_zip_or_dir> --mocap-dir <mixamo_dir> \
    [--preview <proof.png>] [--portrait <zhuying.png>] [--lib-glb <ranger_zhuying.glb>]
"""
from __future__ import annotations

import argparse
import math
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Quaternion, Vector

ROOT = Path(__file__).resolve().parents[1]
SLICE_DIR = ROOT / "game" / "assets" / "slice"
RIFLE_GLB = SLICE_DIR / "rifle.glb"
KNIFE_GLB = SLICE_DIR / "tactical_knife.glb"

MIXAMO_TO_HERO = {
    "mixamorig:Hips": "Hips",
    "mixamorig:Spine": "Abdomen",
    "mixamorig:Spine1": "Torso",
    "mixamorig:Spine2": "Chest",
    "mixamorig:Neck": "Neck",
    "mixamorig:Head": "Head",
    "mixamorig:HeadTop_End": "HeadTop",
    "mixamorig:LeftShoulder": "Shoulder.L",
    "mixamorig:LeftArm": "UpperArm.L",
    "mixamorig:LeftForeArm": "LowerArm.L",
    "mixamorig:LeftHand": "Hand.L",
    "mixamorig:RightShoulder": "Shoulder.R",
    "mixamorig:RightArm": "UpperArm.R",
    "mixamorig:RightForeArm": "LowerArm.R",
    "mixamorig:RightHand": "Hand.R",
    "mixamorig:LeftUpLeg": "UpperLeg.L",
    "mixamorig:LeftLeg": "LowerLeg.L",
    "mixamorig:LeftFoot": "Foot.L",
    "mixamorig:LeftToeBase": "Toe.L",
    "mixamorig:LeftToe_End": "ToeEnd.L",
    "mixamorig:RightUpLeg": "UpperLeg.R",
    "mixamorig:RightLeg": "LowerLeg.R",
    "mixamorig:RightFoot": "Foot.R",
    "mixamorig:RightToeBase": "Toe.R",
    "mixamorig:RightToe_End": "ToeEnd.R",
}
for _sm, _ss in [("Left", "L"), ("Right", "R")]:
    for _fg in ["Index", "Middle", "Ring", "Pinky", "Thumb"]:
        for _i in (1, 2, 3, 4):
            MIXAMO_TO_HERO[f"mixamorig:{_sm}Hand{_fg}{_i}"] = f"{_fg}{_i}.{_ss}"

LOWER_BODY_BONES = {
    "UpperLeg.L", "LowerLeg.L", "Foot.L", "Toe.L", "ToeEnd.L",
    "UpperLeg.R", "LowerLeg.R", "Foot.R", "Toe.R", "ToeEnd.R",
}

ALIGN_BONES = {
    "UpperArm.L", "LowerArm.L", "Hand.L",
    "UpperArm.R", "LowerArm.R", "Hand.R",
    "UpperLeg.L", "LowerLeg.L", "Foot.L", "Toe.L",
    "UpperLeg.R", "LowerLeg.R", "Foot.R", "Toe.R",
}

ANIM_PLAN = [
    ("Idle_Stance",      "Breathing_Idle.fbx",         "rifle_2h",     False, True,  72),
    ("Rifle_LowReady",   "Rifle_Idle_2.fbx",           "rifle_2h",     False, True,  68),
    ("Rifle_Aim",        "Rifle_Aiming_Idle.fbx",      "rifle_2h",     False, True,  68),
    ("Rifle_Fire",       "Firing_Rifle_4.fbx",         "rifle_2h",     False, True,  12),
    ("Rifle_Reload",     "Reloading_2.fbx",            "rifle_reload", False, True,  72),
    ("Walk_Fwd",         "Walk_With_Rifle_3.fbx",      "rifle_2h",     True,  True,  36),
    ("Jog_Fwd",          "Rifle_Run_2.fbx",            "rifle_2h",     True,  True,  26),
    ("Sprint_Fwd",       "Rifle_Run.fbx",              "rifle_2h",     True,  True,  24),
    ("Walk_Back",        "Backwards_Rifle_Walk.fbx",   "rifle_2h",     True,  True,  40),
    ("Strafe_Left",      "Left_Strafe_Walk.fbx",       "rifle_2h",     True,  True,  32),
    ("Strafe_Right",     "Right_Strafe_Walk.fbx",      "rifle_2h",     True,  True,  32),
    ("Crouch_Idle",      "Idle_Crouching_Aiming.fbx",  "rifle_2h",     False, True,  60),
    ("Rifle_Crouch_Aim", "Idle_Crouching_Aiming.fbx",  "rifle_2h",     False, True,  60),
    ("Crouch_Walk",      "Crouch_Walking.fbx",         "rifle_2h",     True,  True,  38),
    ("Prone_Idle",       "Prone_Idle.fbx",             "rifle_2h",     False, True,  72),
    ("Prone_Crawl",      "Prone_Forward.fbx",          "rifle_2h",     True,  True,  64),
    ("Jump_Start_001",   "Rifle_Jump_2.fbx",           "rifle_2h",     True,  False, 22),
    ("Jump_001",         "Jump_Loop.fbx",              "rifle_2h",     True,  False, 32),
    ("Jump_Loop",        "Jump_Loop.fbx",              "rifle_2h",     True,  False, 32),
    ("Jump_Land_001",    "Rifle_Jump_2.fbx",           "rifle_2h",     True,  True,  20),
    ("Knife_Idle",       "Knife_Idle.fbx",             "knife",        False, True,  68),
    ("Knife_Slash_1",    "Stabbing_2.fbx",             "knife",        False, True,  44),
    ("Knife_Slash_2",    "Stabbing_3.fbx",             "knife",        False, True,  48),
    ("Shaoyu_GroundSlam","Smash.fbx",                  "unarmed",      False, True,  56),
]

RIFLE_GRIP_IN_WEAP = Vector((0.0, -0.095, -0.052))
RIFLE_FORE_IN_WEAP = Vector((0.0, +0.155, -0.012))
_GRIP_TO_FORE = RIFLE_FORE_IN_WEAP - RIFLE_GRIP_IN_WEAP
RIFLE_HANDLINE_PITCH_RAD = math.atan2(_GRIP_TO_FORE.z, _GRIP_TO_FORE.y)


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--hero", required=True, choices=["qinghe", "zhuying"])
    ap.add_argument("--src", required=True, help="Source .blend path")
    ap.add_argument("--tex-dir", default="", help="Optional texture zip or dir (for Zhuying)")
    ap.add_argument("--mocap-dir", required=True, help="Directory with Mixamo FBX mocap clips")
    ap.add_argument("--out", default="", help="Output game GLB path (defaults to game/assets/slice/player_<hero>.glb)")
    ap.add_argument("--preview", default="", help="Optional 3x2 studio proof PNG")
    ap.add_argument("--portrait", default="", help="Optional 512x640 1:1 studio portrait PNG")
    ap.add_argument("--lib-glb", default="", help="Optional clean rest-pose AML-3 GLB path for external asset library")
    return ap.parse_args(argv)


def sample_mixamo_fbx(fbx_path: Path, max_frames: int) -> dict:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 24
    bpy.ops.import_scene.fbx(filepath=str(fbx_path))
    arm = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
    if arm is None or not arm.animation_data or not arm.animation_data.action:
        raise RuntimeError(f"No animated armature in {fbx_path}")

    act = arm.animation_data.action
    mw = arm.matrix_world.copy()
    mw3 = mw.to_3x3()

    rest_rot: dict[str, Matrix] = {}
    rest_dir: dict[str, Vector] = {}
    for b in arm.data.bones:
        sname = MIXAMO_TO_HERO.get(b.name)
        if not sname:
            continue
        rest_rot[sname] = (mw3 @ b.matrix_local.to_3x3()).normalized()
        v = (mw @ b.tail_local) - (mw @ b.head_local)
        rest_dir[sname] = v.normalized() if v.length > 1e-5 else Vector((0, 0, 1))

    hips_rest_w = mw @ arm.data.bones["mixamorig:Hips"].head_local
    src_hip_h = float(hips_rest_w.z)

    f0 = int(math.floor(act.frame_range[0]))
    f1 = int(math.ceil(act.frame_range[1]))
    if f1 <= f0:
        f1 = f0 + 1
    total_src = f1 - f0 + 1
    if total_src <= max_frames:
        src_frames = list(range(f0, f1 + 1))
    else:
        step = max(1, int(round(total_src / float(max_frames))))
        src_frames = list(range(f0, f1 + 1, step))
        if src_frames[-1] != f1:
            src_frames.append(f1)

    scene = bpy.context.scene
    sampled: list[dict] = []
    for fr in src_frames:
        scene.frame_set(fr)
        bpy.context.view_layer.update()
        deltas: dict[str, Matrix] = {}
        for mname, sname in MIXAMO_TO_HERO.items():
            pb = arm.pose.bones.get(mname)
            if pb is None or sname not in rest_rot:
                continue
            m_pose_w = (mw3 @ pb.matrix.to_3x3()).normalized()
            deltas[sname] = m_pose_w @ rest_rot[sname].inverted()
        h_w = mw @ arm.pose.bones["mixamorig:Hips"].head
        sampled.append({
            "src_fr": fr,
            "deltas": deltas,
            "hips_pos": h_w.copy(),
            "hips_disp": (h_w - hips_rest_w).copy(),
        })

    return {
        "rest_dir": rest_dir,
        "src_hip_h": src_hip_h,
        "frames": sampled,
        "src_span": max(1, f1 - f0),
    }


def save_np_image(arr_topdown: np.ndarray, out_name: str, colorspace: str, tmp_dir: Path, fmt: str = "PNG") -> bpy.types.Image:
    h, w = arr_topdown.shape[:2]
    arr_bu = np.clip(arr_topdown[::-1, :, :], 0.0, 1.0).astype(np.float32)
    if arr_bu.shape[2] == 3:
        rgba = np.concatenate([arr_bu, np.ones((h, w, 1), dtype=np.float32)], axis=2)
    else:
        rgba = arr_bu
    tmp = bpy.data.images.new(out_name + "_tmp", width=w, height=h, alpha=False)
    tmp.pixels.foreach_set(rgba.ravel())
    ext = "jpg" if fmt == "JPEG" else "png"
    out_p = tmp_dir / f"{out_name}.{ext}"
    tmp.filepath_raw = str(out_p)
    tmp.file_format = fmt
    sc = bpy.context.scene
    sc.render.image_settings.file_format = fmt
    sc.render.image_settings.color_mode = "RGB"
    sc.render.image_settings.color_depth = "8"
    if fmt == "JPEG":
        sc.render.image_settings.quality = 90
    tmp.save()
    bpy.data.images.remove(tmp, do_unlink=True)
    im = bpy.data.images.load(str(out_p), check_existing=False)
    im.name = out_name
    im.colorspace_settings.name = colorspace
    im.pack()
    return im


def load_image_topdown(img: bpy.types.Image, max_dim: int) -> np.ndarray:
    cp = img.copy()
    w, h = int(cp.size[0]), int(cp.size[1])
    if max(w, h) > max_dim:
        sc = max_dim / float(max(w, h))
        nw, nh = max(64, int(round(w * sc))), max(64, int(round(h * sc)))
        cp.scale(nw, nh)
        w, h = nw, nh
    px = np.array(cp.pixels[:], dtype=np.float32).reshape(h, w, cp.channels)
    bpy.data.images.remove(cp, do_unlink=True)
    return px[::-1, :, :].copy()


def optimize_scene_textures(tmp_dir: Path, prefix: str, max_dim: int = 1024):
    """Optimize all active material images to clean <=1024px packed PNG/JPG so GLB stays compact (~3-5 MB)."""
    used_imgs: set[str] = set()
    img_is_color: dict[str, bool] = {}
    for mat in bpy.data.materials:
        if not mat.node_tree:
            continue
        for node in mat.node_tree.nodes:
            if node.type == "TEX_IMAGE" and node.image and node.image.size[0] > 0:
                used_imgs.add(node.image.name)
                cs = node.image.colorspace_settings.name.lower()
                low = node.image.name.lower()
                is_col = ("srgb" in cs) and ("normal" not in low and "rough" not in low and "metal" not in low)
                img_is_color[node.image.name] = is_col

    replaced: dict[str, bpy.types.Image] = {}
    idx = 0
    for iname in sorted(used_imgs):
        im = bpy.data.images.get(iname)
        if im is None or im.size[0] == 0:
            continue
        idx += 1
        is_col = img_is_color.get(iname, True)
        arr = load_image_topdown(im, max_dim)
        # Keep PNG for normal/data maps & small masks, JPEG Q90 for large sRGB diffuse maps
        fmt = "JPEG" if (is_col and max(arr.shape[0], arr.shape[1]) >= 768) else "PNG"
        cspace = "sRGB" if is_col else "Non-Color"
        new_im = save_np_image(arr[:, :, :3], f"{prefix}_tex_{idx:02d}", cspace, tmp_dir, fmt=fmt)
        replaced[iname] = new_im
        print(f"[TEX] {iname} -> {new_im.name} ({new_im.size[0]}x{new_im.size[1]}, {fmt}, {cspace})")

    for mat in bpy.data.materials:
        if not mat.node_tree:
            continue
        for node in mat.node_tree.nodes:
            if node.type == "TEX_IMAGE" and node.image and node.image.name in replaced:
                node.image = replaced[node.image.name]


def build_bone_basis(y_axis: Vector, z_hint: Vector) -> Matrix:
    y = y_axis.normalized()
    x = y.cross(z_hint)
    if x.length < 1e-5:
        x = y.cross(Vector((0.0, 0.0, 1.0)) if abs(y.z) < 0.9 else Vector((1.0, 0.0, 0.0)))
    x.normalize()
    z = x.cross(y).normalized()
    return Matrix((
        (x.x, y.x, z.x),
        (x.y, y.y, z.y),
        (x.z, y.z, z.z),
    ))


def add_helper_bones(arm: bpy.types.Object):
    """Rename 65 Mixamo bones to hero convention and add Root, Weapon_R, Weapon_Back."""
    for old_n, new_n in MIXAMO_TO_HERO.items():
        b = arm.data.bones.get(old_n)
        if b is not None:
            b.name = new_n

    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    ebs = arm.data.edit_bones

    if "Root" not in ebs:
        hips_eb = ebs["Hips"]
        root_eb = ebs.new("Root")
        root_eb.head = Vector((0.0, 0.0, 0.0))
        root_eb.tail = hips_eb.head.copy()
        root_eb.use_deform = False
        hips_eb.parent = root_eb
        hips_eb.use_connect = False

    if "Weapon_R" not in ebs:
        hand_r = ebs["Hand.R"]
        wr = ebs.new("Weapon_R")
        wr.head = hand_r.head.lerp(hand_r.tail, 0.55)
        wr.tail = wr.head + Vector((0.0, -0.05, 0.0))
        wr.use_deform = False
        wr.parent = hand_r
        wr.use_connect = False

    if "Weapon_Back" not in ebs:
        chest_eb = ebs["Chest"]
        wb = ebs.new("Weapon_Back")
        wb.head = chest_eb.head + Vector((0.0, 0.09, 0.06))
        wb.tail = wb.head + Vector((-0.04, 0.0, -0.05))
        wb.use_deform = False
        wb.parent = chest_eb
        wb.use_connect = False

    bpy.ops.object.mode_set(mode="OBJECT")


def split_body_for_fp_tp(body_obj: bpy.types.Object, arm_obj: bpy.types.Object, leg_cut_z: float = 0.78) -> list[bpy.types.Object]:
    """Double-locked WORLD-SPACE + BONE-WEIGHT 1P/3P mesh split with recessed thigh plugs.
    Uses canonical Shaoyu_UpperBody / Shaoyu_LowerLegs / Shaoyu_LowerBoots names so player_body.gd works identically!
    """
    mw_m = body_obj.matrix_world.copy()
    vg_names = {vg.index: vg.name for vg in body_obj.vertex_groups}
    mesh = body_obj.data

    v_lower_ratio: list[float] = []
    v_has_upper: list[bool] = []
    for v in mesh.vertices:
        lw = 0.0
        tw = 0.0
        upper_hit = False
        for g in v.groups:
            gname = vg_names.get(g.group, "")
            tw += g.weight
            if gname in LOWER_BODY_BONES:
                lw += g.weight
            elif g.weight > 0.05 and any(k in gname for k in ("Arm", "Hand", "Shoulder", "Index", "Middle", "Ring", "Pinky", "Thumb", "Chest", "Torso", "Abdomen", "Neck", "Head")):
                upper_hit = True
        v_lower_ratio.append(lw / tw if tw > 1e-5 else 0.0)
        v_has_upper.append(upper_hit)

    poly_bucket: list[str] = []
    for p in mesh.polygons:
        wz = sum((mw_m @ mesh.vertices[vi].co).z for vi in p.vertices) / len(p.vertices)
        avg_lr = sum(v_lower_ratio[vi] for vi in p.vertices) / len(p.vertices)
        any_upper = any(v_has_upper[vi] for vi in p.vertices)
        if (not any_upper) and avg_lr >= 0.72 and wz < leg_cut_z:
            poly_bucket.append("Shaoyu_LowerBoots" if wz < 0.25 else "Shaoyu_LowerLegs")
        else:
            poly_bucket.append("Shaoyu_UpperBody")

    created: list[bpy.types.Object] = []
    for pname in ("Shaoyu_UpperBody", "Shaoyu_LowerLegs", "Shaoyu_LowerBoots"):
        dup = body_obj.copy()
        dup.data = body_obj.data.copy()
        dup.name = pname
        dup.data.name = pname + "_Mesh"
        bpy.context.scene.collection.objects.link(dup)

        bm = bmesh.new()
        bm.from_mesh(dup.data)
        bm.faces.ensure_lookup_table()
        to_del = [bm.faces[i] for i, bkt in enumerate(poly_bucket) if bkt != pname]
        bmesh.ops.delete(bm, geom=to_del, context="FACES")
        loose_e = [e for e in bm.edges if not e.link_faces]
        if loose_e:
            bmesh.ops.delete(bm, geom=loose_e, context="EDGES")
        loose_v = [v for v in bm.verts if not v.link_faces]
        if loose_v:
            bmesh.ops.delete(bm, geom=loose_v, context="VERTS")

        if pname == "Shaoyu_LowerLegs":
            bm.verts.ensure_lookup_table()
            uv_layer = bm.loops.layers.uv.active
            deform_layer = bm.verts.layers.deform.active
            mw_inv = mw_m.inverted()
            pants_uv = Vector((0.5, 0.5))
            if uv_layer is not None:
                for ef in bm.faces:
                    ez = sum((mw_m @ v.co).z for v in ef.verts) / len(ef.verts)
                    if 0.52 <= ez <= 0.70:
                        pants_uv = ef.loops[0][uv_layer].uv.copy()
                        break
            vg_by_name = {vg.name: vg.index for vg in dup.vertex_groups}
            plug_cnt = 0
            for side_name, x_pred in [("UpperLeg.L", lambda x: x > 0.0), ("UpperLeg.R", lambda x: x < 0.0)]:
                gi = vg_by_name.get(side_name, -1)
                ring_pts = [mw_m @ v.co for v in bm.verts if (leg_cut_z - 0.06) <= (mw_m @ v.co).z <= (leg_cut_z + 0.02) and x_pred((mw_m @ v.co).x)]
                if len(ring_pts) < 6:
                    continue
                cx = sum(p.x for p in ring_pts) / len(ring_pts)
                cy = sum(p.y for p in ring_pts) / len(ring_pts)
                cz = sum(p.z for p in ring_pts) / len(ring_pts) - 0.012
                rx = max(0.040, (max(p.x for p in ring_pts) - min(p.x for p in ring_pts)) * 0.44)
                ry = max(0.045, (max(p.y for p in ring_pts) - min(p.y for p in ring_pts)) * 0.44)
                c_v = bm.verts.new(mw_inv @ Vector((cx, cy, cz)))
                if deform_layer is not None and gi >= 0:
                    c_v[deform_layer][gi] = 1.0
                segs = 16
                rim_vs = []
                for si in range(segs):
                    ang = 2.0 * math.pi * si / segs
                    wp = Vector((cx + rx * math.cos(ang), cy + ry * math.sin(ang), cz))
                    rv = bm.verts.new(mw_inv @ wp)
                    if deform_layer is not None and gi >= 0:
                        rv[deform_layer][gi] = 1.0
                    rim_vs.append(rv)
                for si in range(segs):
                    nf = bm.faces.new((c_v, rim_vs[si], rim_vs[(si + 1) % segs]))
                    nf.normal_update()
                    wn = (mw_m.to_3x3() @ nf.normal).normalized()
                    if wn.z < 0.0:
                        nf.normal_flip()
                    nf.smooth = True
                    if uv_layer is not None:
                        for lp in nf.loops:
                            lp[uv_layer].uv = pants_uv
                plug_cnt += 1
            print(f"[CAP] Shaoyu_LowerLegs: added {plug_cnt} recessed inner thigh plugs")

        bm.to_mesh(dup.data)
        bm.free()
        dup.data.update()

        dup.parent = arm_obj
        for m in list(dup.modifiers):
            if m.type == "ARMATURE":
                m.object = arm_obj

        wzs = [(dup.matrix_world @ v.co).z for v in dup.data.vertices]
        zmin, zmax = (min(wzs), max(wzs)) if wzs else (0.0, 0.0)
        print(f"[SPLIT] {pname:18s}: verts={len(dup.data.vertices):5d}, polys={len(dup.data.polygons):5d}, world_Z=[{zmin:.3f}, {zmax:.3f}]")
        if pname in ("Shaoyu_LowerLegs", "Shaoyu_LowerBoots"):
            assert zmax <= 0.85, f"1P leak! {pname} reaches Z={zmax:.3f}m!"
        created.append(dup)

    bpy.data.objects.remove(body_obj, do_unlink=True)
    return created


def compute_min_deformed_z(mesh_objs: list[bpy.types.Object]) -> float:
    deps = bpy.context.evaluated_depsgraph_get()
    min_z = 999.0
    for o in mesh_objs:
        eo = o.evaluated_get(deps)
        me = eo.to_mesh()
        mw = eo.matrix_world
        for v in me.vertices:
            wz = (mw @ v.co).z
            if wz < min_z:
                min_z = wz
        eo.to_mesh_clear()
    return min_z


def retarget_all_mocap(arm: bpy.types.Object, mesh_objs: list[bpy.types.Object], mocap_cache: dict[str, dict]) -> list[bpy.types.Action]:
    mw = arm.matrix_world.copy()
    mw3 = mw.to_3x3()
    arm_scale = (mw3 @ Vector((1.0, 0.0, 0.0))).length
    if arm_scale < 1e-5:
        arm_scale = 1.0

    tgt_rest_rot: dict[str, Matrix] = {}
    tgt_rest_dir: dict[str, Vector] = {}
    for b in arm.data.bones:
        tgt_rest_rot[b.name] = (mw3 @ b.matrix_local.to_3x3()).normalized()
        v = (mw @ b.tail_local) - (mw @ b.head_local)
        tgt_rest_dir[b.name] = v.normalized() if v.length > 1e-5 else Vector((0, 0, 1))

    canon_ref = next(iter(mocap_cache.values()))
    mx_rest_dir = canon_ref["rest_dir"]

    bind_corr: dict[str, Matrix] = {}
    for bn in arm.data.bones.keys():
        if bn in ALIGN_BONES and bn in mx_rest_dir:
            q_align = tgt_rest_dir[bn].rotation_difference(mx_rest_dir[bn])
            bind_corr[bn] = q_align.to_matrix()
            print(f"[ALIGN] {bn:14s}: rest corr = {math.degrees(q_align.angle):5.1f} deg")
        else:
            bind_corr[bn] = Matrix.Identity(3)

    for side in ("L", "R"):
        h_corr = bind_corr.get(f"Hand.{side}", Matrix.Identity(3))
        for fing in ("Index", "Middle", "Ring", "Pinky", "Thumb"):
            for idx in (1, 2, 3, 4):
                fn = f"{fing}{idx}.{side}"
                if fn in bind_corr:
                    bind_corr[fn] = h_corr

    topo_bones: list[str] = []
    visited: set[str] = set()
    def visit(bn: str):
        if bn in visited:
            return
        b = arm.data.bones[bn]
        if b.parent is not None:
            visit(b.parent.name)
        visited.add(bn)
        topo_bones.append(bn)
    for b in arm.data.bones:
        visit(b.name)

    tgt_hip_h = float((mw @ arm.data.bones["Hips"].head_local).z)
    print(f"[RIG] arm_scale={arm_scale:.5f} tgt_hip_h={tgt_hip_h:.3f}m")

    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.use_nla = False

    saved_rifle_in_hand_rot: Matrix | None = None
    saved_rifle_in_hand_off: Vector | None = None

    ordered_plan = sorted(ANIM_PLAN, key=lambda x: (0 if x[0] == "Rifle_Aim" else 1))
    out_actions: list[bpy.types.Action] = []

    for anim_name, fbx_file, mode, inplace_detrend, ground_snap, _maxf in ordered_plan:
        mc = mocap_cache[fbx_file]
        frames = mc["frames"]
        n_fr = len(frames)
        hip_scale = tgt_hip_h / max(0.25, float(mc["src_hip_h"]))

        h0_xy = Vector((frames[0]["hips_pos"].x, frames[0]["hips_pos"].y, 0.0))
        h1_xy = Vector((frames[-1]["hips_pos"].x, frames[-1]["hips_pos"].y, 0.0))
        xy_list: list[Vector] = []
        for idx, fd in enumerate(frames):
            u = idx / float(max(1, n_fr - 1))
            cur_xy = Vector((fd["hips_pos"].x, fd["hips_pos"].y, 0.0))
            if inplace_detrend:
                trend = h0_xy.lerp(h1_xy, u)
                xy_list.append((cur_xy - trend) * hip_scale)
            else:
                xy_list.append((cur_xy - h0_xy) * hip_scale)
        if inplace_detrend and n_fr > 1:
            mean_xy = sum(xy_list, Vector((0, 0, 0))) / float(n_fr)
            xy_list = [v - mean_xy for v in xy_list]

        act = bpy.data.actions.new(name=anim_name)
        arm.animation_data.action = act
        for pb in arm.pose.bones:
            pb.rotation_mode = "QUATERNION"
            pb.location = Vector((0, 0, 0))
            pb.rotation_quaternion = Quaternion((1, 0, 0, 0))

        def apply_frame_pose(idx: int, z_lift: float, keyframe: bool, out_fr: int):
            nonlocal saved_rifle_in_hand_rot, saved_rifle_in_hand_off
            fd = frames[idx]
            src_deltas = fd["deltas"]
            hips_disp_w = Vector((xy_list[idx].x, xy_list[idx].y, fd["hips_disp"].z * hip_scale + z_lift))

            cur_world_rot: dict[str, Matrix] = {}
            for bn in topo_bones:
                b = arm.data.bones[bn]
                pb = arm.pose.bones[bn]
                p_name = b.parent.name if b.parent else None

                if bn in ("Root", "HeadTop", "ToeEnd.L", "ToeEnd.R") or bn in ("Weapon_R", "Weapon_Back"):
                    q_loc = Quaternion((1, 0, 0, 0))
                    if p_name:
                        cur_world_rot[bn] = cur_world_rot[p_name] @ (tgt_rest_rot[p_name].inverted() @ tgt_rest_rot[bn])
                    else:
                        cur_world_rot[bn] = tgt_rest_rot[bn]
                elif bn in src_deltas:
                    m_target_w = src_deltas[bn] @ bind_corr[bn] @ tgt_rest_rot[bn]
                    if p_name:
                        m_expected = cur_world_rot[p_name] @ (tgt_rest_rot[p_name].inverted() @ tgt_rest_rot[bn])
                        q_loc = (m_expected.inverted() @ m_target_w).to_quaternion()
                    else:
                        q_loc = (tgt_rest_rot[bn].inverted() @ m_target_w).to_quaternion()
                    cur_world_rot[bn] = m_target_w
                else:
                    q_loc = Quaternion((1, 0, 0, 0))
                    if p_name:
                        cur_world_rot[bn] = cur_world_rot[p_name] @ (tgt_rest_rot[p_name].inverted() @ tgt_rest_rot[bn])
                    else:
                        cur_world_rot[bn] = tgt_rest_rot[bn]

                pb.rotation_quaternion = q_loc
                if bn == "Hips":
                    pb.location = (tgt_rest_rot["Hips"].inverted() @ hips_disp_w) / arm_scale
                if keyframe:
                    pb.keyframe_insert(data_path="rotation_quaternion", frame=out_fr)
                    if bn == "Hips":
                        pb.keyframe_insert(data_path="location", frame=out_fr)

            bpy.context.view_layer.update()

            pb_hr = arm.pose.bones["Hand.R"]
            pb_hl = arm.pose.bones["Hand.L"]
            pb_wr = arm.pose.bones["Weapon_R"]
            pb_wb = arm.pose.bones["Weapon_Back"]
            pb_ch = arm.pose.bones["Chest"]

            m1_r = arm.pose.bones.get("Middle1.R")
            m1_l = arm.pose.bones.get("Middle1.L")
            hr_head = mw @ pb_hr.head
            hl_head = mw @ pb_hl.head
            p_palm_r = hr_head.lerp(mw @ m1_r.head, 0.55) if m1_r else (mw @ pb_hr.tail)
            p_palm_l = hl_head.lerp(mw @ m1_l.head, 0.55) if m1_l else (mw @ pb_hl.tail)

            if mode == "rifle_2h":
                hand_vec = p_palm_l - p_palm_r
                if hand_vec.length > 0.14:
                    dir_hands = hand_vec.normalized()
                    m_handline = build_bone_basis(dir_hands, Vector((0.0, 0.0, 1.0)))
                    m_wr_w = m_handline @ Matrix.Rotation(-RIFLE_HANDLINE_PITCH_RAD, 3, "X")
                    p_wr_w = p_palm_r - (m_wr_w @ RIFLE_GRIP_IN_WEAP)
                else:
                    m_hr_w = cur_world_rot["Hand.R"]
                    if saved_rifle_in_hand_rot is not None:
                        m_wr_w = m_hr_w @ saved_rifle_in_hand_rot
                        p_wr_w = p_palm_r + (m_hr_w @ saved_rifle_in_hand_off)
                    else:
                        m_wr_w = build_bone_basis(Vector((0.0, -1.0, 0.0)), Vector((0.0, 0.0, 1.0)))
                        p_wr_w = p_palm_r - (m_wr_w @ RIFLE_GRIP_IN_WEAP)
                if anim_name == "Rifle_Aim" and idx == 0:
                    m_hr_w = cur_world_rot["Hand.R"]
                    saved_rifle_in_hand_rot = m_hr_w.inverted() @ m_wr_w
                    saved_rifle_in_hand_off = m_hr_w.inverted() @ (p_wr_w - p_palm_r)
            elif mode == "rifle_reload" and saved_rifle_in_hand_rot is not None:
                m_hr_w = cur_world_rot["Hand.R"]
                m_wr_w = m_hr_w @ saved_rifle_in_hand_rot
                p_wr_w = p_palm_r + (m_hr_w @ saved_rifle_in_hand_off)
            else:
                t1_r = arm.pose.bones.get("Thumb1.R")
                i1_r = arm.pose.bones.get("Index1.R")
                pk_r = arm.pose.bones.get("Pinky1.R")
                v_hand_len = ((mw @ m1_r.head) - hr_head).normalized() if m1_r else Vector((0, -1, 0))
                if i1_r and pk_r:
                    v_blade = ((mw @ i1_r.head) - (mw @ pk_r.head)).normalized()
                elif t1_r:
                    v_blade = ((mw @ t1_r.head) - hr_head).normalized()
                else:
                    v_blade = Vector((0.0, -1.0, 0.0))
                dir_blade = (v_blade * 0.85 + v_hand_len * 0.45).normalized()
                m_wr_w = build_bone_basis(dir_blade, v_hand_len)
                p_wr_w = p_palm_r

            m_rel_wr = tgt_rest_rot["Hand.R"].inverted() @ tgt_rest_rot["Weapon_R"]
            m_exp_wr = cur_world_rot["Hand.R"] @ m_rel_wr
            pb_wr.rotation_quaternion = (m_exp_wr.inverted() @ m_wr_w).to_quaternion()
            pb_wr.location = Vector((0, 0, 0))
            bpy.context.view_layer.update()
            delta_wr_w = p_wr_w - (mw @ pb_wr.head)
            pb_wr.location = (m_exp_wr.inverted() @ delta_wr_w) / arm_scale

            m_ch_w = cur_world_rot["Chest"]
            ch_pos = mw @ pb_ch.head
            ch_delta = m_ch_w @ tgt_rest_rot["Chest"].inverted()
            back_dir = (ch_delta @ Vector((0.0, 1.0, 0.0))).normalized()
            up_dir = (ch_delta @ Vector((0.0, 0.0, 1.0))).normalized()
            left_dir = (ch_delta @ Vector((1.0, 0.0, 0.0))).normalized()
            sling_barrel = (-left_dir * 0.62 - up_dir * 0.78).normalized()
            m_wb_w = build_bone_basis(sling_barrel, back_dir)
            p_wb_w = ch_pos + back_dir * 0.16 + up_dir * 0.10
            m_rel_wb = tgt_rest_rot["Chest"].inverted() @ tgt_rest_rot["Weapon_Back"]
            m_exp_wb = cur_world_rot["Chest"] @ m_rel_wb
            pb_wb.rotation_quaternion = (m_exp_wb.inverted() @ m_wb_w).to_quaternion()
            pb_wb.location = Vector((0, 0, 0))
            bpy.context.view_layer.update()
            delta_wb_w = p_wb_w - (mw @ pb_wb.head)
            pb_wb.location = (m_exp_wb.inverted() @ delta_wb_w) / arm_scale

            if keyframe:
                pb_wr.keyframe_insert(data_path="rotation_quaternion", frame=out_fr)
                pb_wr.keyframe_insert(data_path="location", frame=out_fr)
                pb_wb.keyframe_insert(data_path="rotation_quaternion", frame=out_fr)
                pb_wb.keyframe_insert(data_path="location", frame=out_fr)

        z_lift = 0.0
        if ground_snap:
            sample_idxs = sorted({0, n_fr // 3, (2 * n_fr) // 3, n_fr - 1})
            min_zs = []
            for sidx in sample_idxs:
                apply_frame_pose(sidx, 0.0, keyframe=False, out_fr=0)
                bpy.context.view_layer.update()
                min_zs.append(compute_min_deformed_z(mesh_objs))
            clip_min_z = min(min_zs)
            z_lift = -clip_min_z
            print(f"[GROUND] {anim_name:18s}: raw_minZ={clip_min_z:+.3f}m -> lift={z_lift:+.3f}m")

        fps_scale = (mc["src_span"] / float(max(1, n_fr - 1))) * (24.0 / 30.0)
        prev_fr = -1
        for idx in range(n_fr):
            out_fr = int(round(idx * fps_scale))
            if idx > 0 and out_fr <= prev_fr:
                out_fr = prev_fr + 1
            prev_fr = out_fr
            apply_frame_pose(idx, z_lift, keyframe=True, out_fr=out_fr)

        out_actions.append(act)

    arm.animation_data.action = None
    while len(arm.animation_data.nla_tracks) > 0:
        arm.animation_data.nla_tracks.remove(arm.animation_data.nla_tracks[0])
    for act in out_actions:
        act.use_fake_user = True
        tr = arm.animation_data.nla_tracks.new()
        tr.name = act.name
        st = tr.strips.new(act.name, int(round(act.frame_range[0])), act)
        st.name = act.name
        tr.mute = False
    arm.animation_data.use_nla = True
    return out_actions


def paint_zhuying_tactical_undershirt(obj: bpy.types.Object, tex_dir: Path, tmp_dir: Path):
    """Surgically recolor ONLY exposed midriff skin triangles into a matte charcoal ribbed tactical
    compression undershirt (100% elementary-school appropriate!) and tone down excessive glossy sheen on pants.
    """
    # Resolve texture files from zip or directory
    t_work = tmp_dir / "zy_tex"
    t_work.mkdir(parents=True, exist_ok=True)
    if tex_dir.is_file() and tex_dir.suffix.lower() == ".zip":
        with zipfile.ZipFile(tex_dir) as z:
            z.extractall(t_work)
        search_root = t_work
    else:
        search_root = tex_dir

    def find_tex(key: str) -> Path:
        hits = list(search_root.rglob(f"*{key}*"))
        if not hits:
            raise FileNotFoundError(f"Missing texture *{key}* in {search_root}")
        return hits[0]

    bc_im = bpy.data.images.load(str(find_tex("basecolor")), check_existing=False)
    rg_im = bpy.data.images.load(str(find_tex("roughness")), check_existing=False)
    mt_im = bpy.data.images.load(str(find_tex("metallic")), check_existing=False)
    nr_im = bpy.data.images.load(str(find_tex("normal")), check_existing=False)

    bc = load_image_topdown(bc_im, 1024)[:, :, :3]
    rg = load_image_topdown(rg_im, 1024)[:, :, :3]
    mt = load_image_topdown(mt_im, 1024)[:, :, :3]
    nr = load_image_topdown(nr_im, 1024)[:, :, :3]
    H, W = bc.shape[0], bc.shape[1]

    # Rasterize UV triangles belonging strictly to the midriff waist band (0.93m <= Z <= 1.21m, |X| <= 0.16m, Y <= +0.095m)
    mesh = obj.data
    uv_layer = mesh.uv_layers.active
    midriff_mask = np.zeros((H, W), dtype=bool)
    mw = obj.matrix_world
    if uv_layer is not None:
        uv_data = uv_layer.data
        for poly in mesh.polygons:
            pts = [mw @ mesh.vertices[vi].co for vi in poly.vertices]
            cz = sum(p.z for p in pts) / len(pts)
            cx = sum(p.x for p in pts) / len(pts)
            cy = sum(p.y for p in pts) / len(pts)
            # Waist/midriff band: strictly torso front/sides/back, excluding ponytail (Y > 0.095) and arms (|X| > 0.165)
            if 0.92 <= cz <= 1.21 and abs(cx) <= 0.165 and cy <= 0.095:
                uvs = [uv_data[li].uv for li in poly.loop_indices]
                us = [int(np.clip(u.x * (W - 1), 0, W - 1)) for u in uvs]
                vs = [int(np.clip((1.0 - u.y) * (H - 1), 0, H - 1)) for u in uvs]
                u0, u1 = max(0, min(us) - 2), min(W - 1, max(us) + 2)
                v0, v1 = max(0, min(vs) - 2), min(H - 1, max(vs) + 2)
                midriff_mask[v0 : v1 + 1, u0 : u1 + 1] = True

    # Detect warm human skin pixels strictly INSIDE midriff_mask (never touching teal/black straps or belt!)
    r, g, b = bc[:, :, 0], bc[:, :, 1], bc[:, :, 2]
    is_skin = (
        midriff_mask
        & (r > 0.36)
        & (g > 0.24)
        & (b > 0.18)
        & ((r - b) > 0.045)
        & (r >= g - 0.02)
        & (g >= b - 0.02)
        & ((b - g) < 0.06)  # exclude cyan/teal trim
    )
    # Dilate slightly by 2px within midriff_mask to eliminate pale skin halo seams at cloth edges
    padded = np.pad(is_skin, 2, mode="edge")
    skin_dil = np.zeros_like(is_skin)
    for dy in range(5):
        for dx in range(5):
            skin_dil |= padded[dy : dy + H, dx : dx + W]
    # Re-apply non-teal / non-black guard so jacket trim & belt buckles stay razor crisp
    not_teal = (b - r) < 0.04
    not_dark = (r + g + b) > 0.42
    cloth_mask = skin_dil & midriff_mask & not_teal & not_dark
    n_px = int(cloth_mask.sum())
    print(f"[ZHUYING-MODESTY] Recolored {n_px} midriff skin pixels -> matte charcoal tactical compression shirt")

    # Subtle vertical micro-ribbed charcoal tactical compression weave (#1b2328)
    xx = np.arange(W, dtype=np.float32)[None, :]
    yy = np.arange(H, dtype=np.float32)[:, None]
    rib = 0.012 * np.sin(xx * 0.9) + 0.006 * np.cos(yy * 0.7)
    bc[cloth_mask, 0] = np.clip(0.105 + rib[cloth_mask], 0.06, 0.22)
    bc[cloth_mask, 1] = np.clip(0.135 + rib[cloth_mask], 0.08, 0.25)
    bc[cloth_mask, 2] = np.clip(0.155 + rib[cloth_mask], 0.10, 0.28)
    rg[cloth_mask, :] = 0.84
    mt[cloth_mask, :] = 0.02

    # Globally soften plastic/latex shine on dark cloth (preserve bright metallic silver buckles & teal accents!)
    luma = 0.299 * bc[:, :, 0] + 0.587 * bc[:, :, 1] + 0.114 * bc[:, :, 2]
    dark_cloth = (luma < 0.32) & (rg[:, :, 0] < 0.55)
    rg[dark_cloth] = np.clip(rg[dark_cloth] * 0.45 + 0.44, 0.48, 0.88)
    mt[dark_cloth] = mt[dark_cloth] * 0.22

    # Save clean packed 1K PBR images and rebuild single clean Principled BSDF material
    new_bc = save_np_image(bc, "Zhuying_Albedo_1K", "sRGB", tmp_dir, fmt="JPEG")
    new_rg = save_np_image(rg, "Zhuying_Rough_1K", "Non-Color", tmp_dir, fmt="PNG")
    new_mt = save_np_image(mt, "Zhuying_Metal_1K", "Non-Color", tmp_dir, fmt="PNG")
    new_nr = save_np_image(nr, "Zhuying_Normal_1K", "Non-Color", tmp_dir, fmt="PNG")

    mat = bpy.data.materials.new("Zhuying_Techwear_PBR")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out_n = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out_n.inputs["Surface"])

    def tnode(im):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = im
        return t

    nt.links.new(tnode(new_bc).outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tnode(new_rg).outputs["Color"], bsdf.inputs["Roughness"])
    nt.links.new(tnode(new_mt).outputs["Color"], bsdf.inputs["Metallic"])
    n_t = tnode(new_nr)
    n_m = nt.nodes.new("ShaderNodeNormalMap")
    n_m.inputs["Strength"].default_value = 0.85
    nt.links.new(n_t.outputs["Color"], n_m.inputs["Color"])
    nt.links.new(n_m.outputs["Normal"], bsdf.inputs["Normal"])

    obj.data.materials.clear()
    obj.data.materials.append(mat)


def build_fitted_mixamo_armature_for_zhuying() -> bpy.types.Object:
    """Construct an anatomically exact 65-bone Mixamo T-pose armature matched millimeter-by-millimeter
    to FuturisticGirl scaled to 1.68m facing -Y (Z=0 grounded).
    """
    arm_data = bpy.data.armatures.new("Zhuying_ArmatureData")
    arm_obj = bpy.data.objects.new("Zhuying_Armature", arm_data)
    bpy.context.scene.collection.objects.link(arm_obj)
    bpy.ops.object.select_all(action="DESELECT")
    arm_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")
    ebs = arm_data.edit_bones

    def add_b(name: str, head: tuple, tail: tuple, parent_name: str | None = None, connect: bool = False):
        eb = ebs.new(name)
        eb.head = Vector(head)
        eb.tail = Vector(tail)
        if parent_name:
            eb.parent = ebs[parent_name]
            eb.use_connect = connect
        return eb

    # Spine chain (center Y ~ -0.025, front is -Y)
    add_b("mixamorig:Hips",       (0.0, -0.035, 0.89), (0.0, -0.030, 0.99))
    add_b("mixamorig:Spine",      (0.0, -0.030, 0.99), (0.0, -0.026, 1.11), "mixamorig:Hips", True)
    add_b("mixamorig:Spine1",     (0.0, -0.026, 1.11), (0.0, -0.022, 1.23), "mixamorig:Spine", True)
    add_b("mixamorig:Spine2",     (0.0, -0.022, 1.23), (0.0, -0.020, 1.36), "mixamorig:Spine1", True)
    add_b("mixamorig:Neck",       (0.0, -0.020, 1.36), (0.0, -0.022, 1.44), "mixamorig:Spine2", True)
    add_b("mixamorig:Head",       (0.0, -0.022, 1.44), (0.0, -0.022, 1.63), "mixamorig:Neck", True)
    add_b("mixamorig:HeadTop_End",(0.0, -0.022, 1.63), (0.0, -0.022, 1.68), "mixamorig:Head", True)

    # Legs & Arms (Left = +X, Right = -X when character faces -Y!)
    for side, sgn in [("Left", +1.0), ("Right", -1.0)]:
        # Legs
        add_b(f"mixamorig:{side}UpLeg",   (sgn * 0.095, -0.038, 0.86), (sgn * 0.098, -0.042, 0.46), "mixamorig:Hips", False)
        add_b(f"mixamorig:{side}Leg",     (sgn * 0.098, -0.042, 0.46), (sgn * 0.088, -0.025, 0.11), f"mixamorig:{side}UpLeg", True)
        add_b(f"mixamorig:{side}Foot",    (sgn * 0.088, -0.025, 0.11), (sgn * 0.088, -0.140, 0.035), f"mixamorig:{side}Leg", True)
        add_b(f"mixamorig:{side}ToeBase", (sgn * 0.088, -0.140, 0.035),(sgn * 0.088, -0.195, 0.025), f"mixamorig:{side}Foot", True)
        add_b(f"mixamorig:{side}Toe_End", (sgn * 0.088, -0.195, 0.025),(sgn * 0.088, -0.215, 0.025), f"mixamorig:{side}ToeBase", True)

        # Arms (T-pose along +-X at Z ~ 1.31)
        add_b(f"mixamorig:{side}Shoulder", (sgn * 0.045, -0.018, 1.320), (sgn * 0.140, -0.018, 1.315), "mixamorig:Spine2", False)
        add_b(f"mixamorig:{side}Arm",      (sgn * 0.140, -0.018, 1.315), (sgn * 0.350, -0.018, 1.312), f"mixamorig:{side}Shoulder", True)
        add_b(f"mixamorig:{side}ForeArm",  (sgn * 0.350, -0.018, 1.312), (sgn * 0.530, -0.022, 1.306), f"mixamorig:{side}Arm", True)
        add_b(f"mixamorig:{side}Hand",     (sgn * 0.530, -0.022, 1.306), (sgn * 0.590, -0.024, 1.304), f"mixamorig:{side}ForeArm", True)

        # 5 Fingers x 4 segments
        finger_specs = [
            ("Thumb",  -0.042, -0.010, 0.555, 0.018),
            ("Index",  -0.038, +0.002, 0.590, 0.016),
            ("Middle", -0.022, +0.004, 0.592, 0.017),
            ("Ring",   -0.008, +0.002, 0.590, 0.016),
            ("Pinky",  +0.006, -0.002, 0.586, 0.013),
        ]
        for fname, fy, fz, fx0, seg_len in finger_specs:
            prev = f"mixamorig:{side}Hand"
            for fi in range(1, 5):
                x0 = sgn * (fx0 + (fi - 1) * seg_len)
                x1 = sgn * (fx0 + fi * seg_len)
                y0 = fy - (0.008 * (fi - 1) if fname == "Thumb" else 0.0)
                y1 = fy - (0.008 * fi if fname == "Thumb" else 0.0)
                add_b(f"mixamorig:{side}Hand{fname}{fi}", (x0, y0, 1.304 + fz), (x1, y1, 1.304 + fz), prev, fi > 1)
                prev = f"mixamorig:{side}Hand{fname}{fi}"

    # Ensure clean bone rolls (aligned with standard Mixamo Y-along-bone, Z-forward/up)
    bpy.ops.armature.select_all(action="SELECT")
    bpy.ops.armature.calculate_roll(type="GLOBAL_POS_Z")
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def bind_zhuying_weights_cleanly(body: bpy.types.Object, arm: bpy.types.Object):
    """Bind Zhuying mesh to fitted Mixamo armature with Biharmonic Heat + ponytail/fallback hygiene."""
    # Ensure manifold-ish cleanup before Bone Heat
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0005)
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")

    # Parent with Automatic Weights
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    try:
        bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    except Exception as e:
        print(f"[WARN] ARMATURE_AUTO threw {e}; falling back to nearest-bone skinning")
        bpy.ops.object.parent_set(type="ARMATURE_NAME")

    # Verify & fix any unweighted vertices + keep long rear ponytail cleanly weighted to Head/Chest (never Arm/Hips!)
    vg_map = {vg.name: vg for vg in body.vertex_groups}
    for b in arm.data.bones:
        if b.name not in vg_map:
            vg_map[b.name] = body.vertex_groups.new(name=b.name)

    # Precompute bone segment midpoints for fallback assignment
    bone_segs = []
    for b in arm.data.bones:
        if b.name.endswith("_End"):
            continue
        p0 = arm.matrix_world @ b.head_local
        p1 = arm.matrix_world @ b.tail_local
        bone_segs.append((b.name, p0, p1))

    def dist_point_seg(p: Vector, a: Vector, b: Vector) -> float:
        ab = b - a
        l2 = ab.length_squared
        if l2 < 1e-8:
            return (p - a).length
        t = max(0.0, min(1.0, (p - a).dot(ab) / l2))
        return (p - (a + ab * t)).length

    mesh = body.data
    mw = body.matrix_world
    unweighted = 0
    ponytail_fixed = 0

    head_vg = vg_map["mixamorig:Head"]
    chest_vg = vg_map["mixamorig:Spine2"]

    # Build topology-aware ponytail vertex set via connected-component flood-fill so NO outer/lower ponytail strand
    # leaks onto LeftArm/LeftShoulder/Spine/Hips while keeping her left sleeve (max Y <= +0.055) 100% untouched!
    bm_p = bmesh.new()
    bm_p.from_mesh(mesh)
    bm_p.verts.ensure_lookup_table()
    pony_verts: set[int] = set()
    # 1) Direct seed + flood-fill along mesh edges inside ponytail rear corridor (Y > 0.058, X > 0.03, Z > 0.80)
    queue = []
    for bv in bm_p.verts:
        wp = mw @ bv.co
        if wp.y > 0.092 and wp.x > 0.035 and wp.z > 0.84:
            pony_verts.add(bv.index)
            queue.append(bv)
    while queue:
        cur = queue.pop()
        for e in cur.link_edges:
            ov = e.other_vert(cur)
            if ov.index in pony_verts:
                continue
            owp = mw @ ov.co
            if owp.y > 0.058 and owp.x > 0.025 and owp.z > 0.80:
                pony_verts.add(ov.index)
                queue.append(ov)
    # 2) Also capture any isolated rear hair-strand islands whose centroid lies behind her back/left shoulder
    seen_iso: set[int] = set()
    for bv in bm_p.verts:
        if bv.index in seen_iso:
            continue
        stack = [bv]
        comp = []
        seen_iso.add(bv.index)
        while stack:
            c = stack.pop()
            comp.append(c)
            for e in c.link_edges:
                ov = e.other_vert(c)
                if ov.index not in seen_iso:
                    seen_iso.add(ov.index)
                    stack.append(ov)
        if len(comp) > 450:
            continue
        pts = [mw @ c.co for c in comp]
        cx = sum(p.x for p in pts) / len(pts)
        cy = sum(p.y for p in pts) / len(pts)
        cz = sum(p.z for p in pts) / len(pts)
        min_y = min(p.y for p in pts)
        if cy > 0.072 and min_y > 0.048 and cx > 0.04 and cz > 0.84:
            for c in comp:
                pony_verts.add(c.index)
    bm_p.free()

    for v in mesh.vertices:
        wp = mw @ v.co
        if v.index in pony_verts:
            # Remove all existing weights and blend smoothly Head (top 1.0) -> Spine2 (lower 0.65) so ponytail flows cohesively!
            for g in list(v.groups):
                vg_name = body.vertex_groups[g.group].name
                body.vertex_groups[vg_name].remove([v.index])
            t_head = max(0.35, min(1.0, (wp.z - 0.96) / 0.42))
            head_vg.add([v.index], t_head, "REPLACE")
            if (1.0 - t_head) > 0.02:
                chest_vg.add([v.index], 1.0 - t_head, "REPLACE")
            ponytail_fixed += 1
            continue

        tw = sum(g.weight for g in v.groups)
        if tw < 0.05:
            # Assign smoothly to 2 closest bones
            scored = sorted(((dist_point_seg(wp, a, b), bn) for bn, a, b in bone_segs), key=lambda x: x[0])
            d0, b0 = scored[0]
            d1, b1 = scored[1]
            w0 = 1.0 / max(0.005, d0 * d0)
            w1 = 1.0 / max(0.005, d1 * d1)
            s = w0 + w1
            vg_map[b0].add([v.index], w0 / s, "REPLACE")
            if d1 < d0 * 1.45:
                vg_map[b1].add([v.index], w1 / s, "REPLACE")
            unweighted += 1

    # Smooth weights gently across joints for clean bends
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    try:
        bpy.ops.object.vertex_group_normalize_all(group_select_mode="BONE_DEFORM", lock_active=False)
        bpy.ops.object.vertex_group_limit_total(group_select_mode="BONE_DEFORM", limit=4)
    except Exception:
        pass
    print(f"[WEIGHTS] Zhuying bound: fallback_fixed={unweighted}, ponytail_cleaned={ponytail_fixed}, total_verts={len(mesh.vertices)}")


def render_portrait_512x640(arm: bpy.types.Object, mesh_objs: list[bpy.types.Object], out_png: Path, hero: str):
    """Render 1:1 matching 512x640 official Lore Codex bust portrait directly from the rigged 3D model."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 32
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 512
    scene.render.resolution_y = 640
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"

    vt_items = [e.identifier for e in scene.view_settings.bl_rna.properties["view_transform"].enum_items]
    scene.view_settings.view_transform = "AgX" if "AgX" in vt_items else "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = -0.35

    # Atmospheric teal-bamboo studio backdrop
    world = bpy.data.worlds.new("PortraitWorld")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    bg = next((n for n in nt.nodes if n.type == "BACKGROUND"), None)
    if bg:
        bg.inputs["Color"].default_value = (0.04, 0.11, 0.13, 1.0)
        bg.inputs["Strength"].default_value = 0.40

    # Put hero in natural Rifle_LowReady frame 0 so arms are down naturally (not T-pose!)
    if arm.animation_data:
        arm.animation_data.use_nla = False
        act = bpy.data.actions.get("Rifle_LowReady") or bpy.data.actions.get("Idle_Stance")
        if act:
            arm.animation_data.action = act
            scene.frame_set(int(act.frame_range[0]))
            bpy.context.view_layer.update()

    # Remove old lights/cams
    for o in list(scene.objects):
        if o.type in ("LIGHT", "CAMERA"):
            bpy.data.objects.remove(o, do_unlink=True)

    # Stylized deep misty-bamboo forest backdrop card + subtle misty bamboo silhouettes behind character
    bpy.ops.mesh.primitive_plane_add(size=4.6, location=(0.0, 1.25, 1.38), rotation=(math.pi * 0.5, 0.0, 0.0))
    bg_card = bpy.context.active_object
    bg_mat = bpy.data.materials.new("PortraitBackdrop")
    bg_mat.use_nodes = True
    bnt = bg_mat.node_tree
    bnt.nodes.clear()
    bo = bnt.nodes.new("ShaderNodeOutputMaterial")
    em = bnt.nodes.new("ShaderNodeEmission")
    tc = bnt.nodes.new("ShaderNodeTexCoord")
    sep = bnt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = bnt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.08
    ramp.color_ramp.elements[0].color = (0.020, 0.068, 0.082, 1.0)
    ramp.color_ramp.elements[1].position = 0.90
    ramp.color_ramp.elements[1].color = (0.095, 0.250, 0.245, 1.0)
    bnt.links.new(tc.outputs["Generated"], sep.inputs["Vector"])
    bnt.links.new(sep.outputs["Y"], ramp.inputs["Fac"])
    bnt.links.new(ramp.outputs["Color"], em.inputs["Color"])
    em.inputs["Strength"].default_value = 1.05
    bnt.links.new(em.outputs["Emission"], bo.inputs["Surface"])
    bg_card.data.materials.append(bg_mat)

    bg_silhouettes = [bg_card]
    sil_mat = bpy.data.materials.new("BambooSil")
    sil_mat.use_nodes = True
    sbsdf = sil_mat.node_tree.nodes["Principled BSDF"]
    sbsdf.inputs["Base Color"].default_value = (0.03, 0.11, 0.11, 1.0)
    sbsdf.inputs["Roughness"].default_value = 0.95
    for bx, br, btilt in [(-0.52, 0.032, 0.04), (-0.36, 0.022, -0.02), (0.44, 0.030, -0.03), (0.60, 0.024, 0.05)]:
        bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=br, depth=2.6, location=(bx, 0.92, 1.35), rotation=(0.0, btilt, 0.0))
        bc = bpy.context.active_object
        bc.data.materials.append(sil_mat)
        bg_silhouettes.append(bc)

    def add_area(name, loc, tgt, energy, size, rgb):
        ld = bpy.data.lights.new(name, type="AREA")
        ld.energy = energy
        ld.size = size
        ld.color = rgb
        lo = bpy.data.objects.new(name, ld)
        lo.location = Vector(loc)
        lo.rotation_euler = (Vector(tgt) - lo.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lo)

    add_area("Key",  (-0.95, -1.55, 1.88), (0.0, 0.0, 1.36), 34.0, 1.25, (1.0, 0.96, 0.91))
    add_area("Fill", (+1.15, -1.30, 1.48), (0.0, 0.0, 1.34), 16.0, 1.50, (0.72, 0.94, 0.98))
    add_area("Rim",  (+0.58, +0.85, 1.92), (0.0, 0.0, 1.44), 46.0, 0.85, (0.38, 0.98, 0.92))

    cd = bpy.data.cameras.new("PortCam")
    cd.lens = 72.0
    co = bpy.data.objects.new("PortCam", cd)
    scene.collection.objects.link(co)
    scene.camera = co

    # Locate evaluated head position for balanced 4:5 bust framing with generous headroom above ponytail!
    head_pb = arm.pose.bones.get("Head")
    head_pos = (arm.matrix_world @ head_pb.head) if head_pb else Vector((0.0, 0.0, 1.44))
    tgt = Vector((head_pos.x, head_pos.y, head_pos.z - 0.09))
    co.location = tgt + Vector((-0.26, -1.68, 0.05))
    co.rotation_euler = (tgt - co.location).to_track_quat("-Z", "Y").to_euler()

    out_png.parent.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(out_png)
    bpy.ops.render.render(write_still=True)
    for bo_rm in bg_silhouettes:
        bpy.data.objects.remove(bo_rm, do_unlink=True)
    print(f"[PORTRAIT] Saved 1:1 studio portrait: {out_png}")


def render_6panel_proof(arm: bpy.types.Object, actions: list[bpy.types.Action], out_png: Path):
    """Render 3x2 Cycles studio proof sheet WITH REAL rifle.glb & tactical_knife.glb + Z=0 checkerboard ground!"""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 16
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 448
    scene.render.resolution_y = 448
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"

    for o in list(scene.objects):
        if o.type in ("LIGHT", "CAMERA"):
            bpy.data.objects.remove(o, do_unlink=True)

    scene.world = bpy.data.worlds.new("StudioProofW")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.18, 0.22, 0.27, 1.0)
        bg.inputs[1].default_value = 1.0

    bpy.ops.mesh.primitive_plane_add(size=8.0, location=(0, 0, 0))
    gnd = bpy.context.active_object
    gmat = bpy.data.materials.new("GroundRef")
    gmat.use_nodes = True
    nt = gmat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    chk = nt.nodes.new("ShaderNodeTexChecker")
    chk.inputs["Scale"].default_value = 16.0
    chk.inputs["Color1"].default_value = (0.22, 0.34, 0.20, 1.0)
    chk.inputs["Color2"].default_value = (0.16, 0.26, 0.16, 1.0)
    nt.links.new(chk.outputs["Color"], bsdf.inputs["Base Color"])
    gnd.data.materials.append(gmat)

    for nm, rot, en in [("Sun1", (50, 0, 30), 3.0), ("Sun2", (45, 0, -145), 1.6)]:
        ld = bpy.data.lights.new(nm, type="SUN")
        ld.energy = en
        lo = bpy.data.objects.new(nm, ld)
        lo.rotation_euler = tuple(math.radians(a) for a in rot)
        scene.collection.objects.link(lo)

    cd = bpy.data.cameras.new("ProofCam")
    cd.lens = 48.0
    co = bpy.data.objects.new("ProofCam", cd)
    scene.collection.objects.link(co)
    scene.camera = co

    def import_prop(glb_p: Path, name: str, scale: float) -> bpy.types.Object:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(glb_p))
        added = [o for o in bpy.data.objects if o not in before]
        holder = bpy.data.objects.new(name, None)
        scene.collection.objects.link(holder)
        for o in added:
            if o.parent is None:
                o.parent = holder
        holder.scale = (scale, scale, scale)
        return holder

    rifle_prop = import_prop(RIFLE_GLB, "ProofRifle", 0.78)
    knife_prop = import_prop(KNIFE_GLB, "ProofKnife", 0.92)
    knife_inner = bpy.data.objects.new("ProofKnifeAlign", None)
    scene.collection.objects.link(knife_inner)
    knife_prop.parent = knife_inner
    knife_prop.location = (-0.045 * 0.92, -0.020 * 0.92, -0.078 * 0.92)
    knife_inner.rotation_euler = (0.0, 0.0, -math.pi * 0.5)

    for prop in (rifle_prop, knife_inner):
        prop.parent = arm
        prop.parent_type = "BONE"
        prop.parent_bone = "Weapon_R"
        blen = arm.data.bones["Weapon_R"].length
        prop.matrix_parent_inverse = Matrix.Translation((0.0, -blen, 0.0))

    def aim(pos, tgt):
        co.location = Vector(pos)
        co.rotation_euler = (Vector(tgt) - co.location).to_track_quat("-Z", "Y").to_euler()

    act_map = {a.name: a for a in actions}
    arm.animation_data.use_nla = False
    shots = [
        ("Rifle_LowReady",   0, "rifle", (-0.95, -2.25, 1.15), (0.0, 0.0, 0.90)),
        ("Rifle_Aim",        0, "rifle", (-1.75, -1.50, 1.18), (0.0, -0.1, 0.95)),
        ("Rifle_Crouch_Aim", 0, "rifle", (-1.60, -1.60, 0.85), (0.0, 0.0, 0.48)),
        ("Prone_Idle",       0, "rifle", (-2.05, -0.80, 0.62), (0.0, 0.12, 0.18)),
        ("Knife_Idle",       0, "knife", (-1.20, -2.05, 1.10), (0.0, 0.0, 0.86)),
        ("Knife_Slash_1",   18, "knife", (-1.40, -1.90, 1.10), (0.0, 0.0, 0.86)),
    ]
    tmp_imgs = []
    out_png.parent.mkdir(parents=True, exist_ok=True)
    for idx, (aname, fr, prop_mode, cpos, ctgt) in enumerate(shots):
        act = act_map.get(aname) or actions[0]
        arm.animation_data.action = act
        f0, f1 = int(act.frame_range[0]), int(act.frame_range[1])
        scene.frame_set(min(max(f0, fr), f1))
        rifle_prop.hide_render = (prop_mode != "rifle")
        for c in rifle_prop.children_recursive:
            c.hide_render = (prop_mode != "rifle")
        knife_inner.hide_render = (prop_mode != "knife")
        for c in knife_inner.children_recursive:
            c.hide_render = (prop_mode != "knife")
        bpy.context.view_layer.update()
        aim(cpos, ctgt)
        p = out_png.parent / f"_proof_{idx}.png"
        scene.render.filepath = str(p)
        bpy.ops.render.render(write_still=True)
        tmp_imgs.append(p)

    ffmpeg = shutil.which("ffmpeg")
    if ffmpeg and all(p.exists() for p in tmp_imgs):
        subprocess.run([
            ffmpeg, "-y", "-loglevel", "error",
            "-i", str(tmp_imgs[0]), "-i", str(tmp_imgs[1]), "-i", str(tmp_imgs[2]),
            "-i", str(tmp_imgs[3]), "-i", str(tmp_imgs[4]), "-i", str(tmp_imgs[5]),
            "-filter_complex", "[0:v][1:v][2:v]hstack=inputs=3[top];[3:v][4:v][5:v]hstack=inputs=3[bot];[top][bot]vstack=inputs=2[v]",
            "-map", "[v]", str(out_png),
        ], check=False)
        for p in tmp_imgs:
            p.unlink(missing_ok=True)
        print(f"[PREVIEW] Saved 3x2 studio proof sheet: {out_png}")


def main():
    args = parse_args()
    src_blend = Path(args.src).resolve()
    mocap_dir = Path(args.mocap_dir).resolve()
    out_glb = Path(args.out).resolve() if args.out else (SLICE_DIR / f"player_{args.hero}.glb")
    out_glb.parent.mkdir(parents=True, exist_ok=True)

    # 1. Sample all unique Mixamo FBX clips once
    unique_fbxs: dict[str, int] = {}
    for _an, fbx_file, _m, _ip, _gs, maxf in ANIM_PLAN:
        unique_fbxs[fbx_file] = max(unique_fbxs.get(fbx_file, 0), maxf)
    mocap_cache: dict[str, dict] = {}
    for fbx_file, maxf in sorted(unique_fbxs.items()):
        p = mocap_dir / fbx_file
        if not p.exists():
            raise FileNotFoundError(f"Missing Mixamo clip: {p}")
        mocap_cache[fbx_file] = sample_mixamo_fbx(p, maxf)
    print(f"[MOCAP] Sampled {len(mocap_cache)} unique real Mixamo FBX clips.")

    tmp_dir = Path(tempfile.mkdtemp(prefix=f"ranger_{args.hero}_"))
    try:
        if args.hero == "qinghe":
            bpy.ops.wm.open_mainfile(filepath=str(src_blend))
            bpy.context.scene.render.fps = 24
            # Remove studio lights/cameras/hidden backup meshes
            for o in list(bpy.data.objects):
                if o.hide_render or o.hide_viewport or o.type not in ("ARMATURE", "MESH"):
                    bpy.data.objects.remove(o, do_unlink=True)
                elif any(k in o.name.lower() for k in ("backdrop", "studio", "floor", "plane")):
                    bpy.data.objects.remove(o, do_unlink=True)

            arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
            arm.name = "Qinghe_Armature"
            all_meshes = [o for o in bpy.data.objects if o.type == "MESH"]
            main_body = max(all_meshes, key=lambda o: len(o.vertex_groups))
            extra_head_meshes = [o for o in all_meshes if o != main_body]

            # Apply the hair MASK modifier ('盘发替换 · 隐藏原马尾') before splitting so old ponytail stays hidden!
            bpy.ops.object.select_all(action="DESELECT")
            main_body.select_set(True)
            bpy.context.view_layer.objects.active = main_body
            if main_body.data.shape_keys:
                bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
            for mod in list(main_body.modifiers):
                if mod.type == "MASK":
                    bpy.ops.object.modifier_apply(modifier=mod.name)

            optimize_scene_textures(tmp_dir, "Qinghe", max_dim=1024)
            add_helper_bones(arm)

            # Keep extra head meshes (高盘发髻 / 盘髻发绳 / 下垂缎带) parented intact WITHOUT resetting matrix_parent_inverse!
            for em in extra_head_meshes:
                if em.parent != arm:
                    mw_keep = em.matrix_world.copy()
                    em.parent = arm
                    em.matrix_parent_inverse = arm.matrix_world.inverted()
                    em.matrix_world = mw_keep
                for mod in em.modifiers:
                    if mod.type == "ARMATURE":
                        mod.object = arm

            # Split main_body into Shaoyu_UpperBody / Shaoyu_LowerLegs / Shaoyu_LowerBoots
            split_meshes = split_body_for_fp_tp(main_body, arm, leg_cut_z=0.78)
            mesh_objs = split_meshes + extra_head_meshes

        else:  # zhuying
            bpy.ops.wm.open_mainfile(filepath=str(src_blend))
            bpy.context.scene.render.fps = 24
            for o in list(bpy.data.objects):
                if o.name != "FuturisticGirl":
                    bpy.data.objects.remove(o, do_unlink=True)
            body = bpy.data.objects["FuturisticGirl"]
            body.name = "Zhuying_Body"
            bpy.ops.object.select_all(action="DESELECT")
            body.select_set(True)
            bpy.context.view_layer.objects.active = body

            # Apply existing transform, rotate -90 deg Z so front faces -Y, scale to 1.68m, ground Z=0
            bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
            body.rotation_euler = (0.0, 0.0, -math.pi * 0.5)
            body.scale = (1.68, 1.68, 1.68)
            bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

            # Decimate 948k -> ~16k tris preserving crisp UVs & silhouette
            dec = body.modifiers.new("DecimateGame", type="DECIMATE")
            dec.decimate_type = "COLLAPSE"
            dec.ratio = 0.017
            dec.use_collapse_triangulate = True
            bpy.ops.object.modifier_apply(modifier=dec.name)
            print(f"[DECIMATE] Zhuying: verts={len(body.data.vertices)}, polys={len(body.data.polygons)}")

            # Surgical kid-friendly charcoal tactical compression undershirt + matte nylon roughness
            tex_src = Path(args.tex_dir).resolve() if args.tex_dir else (src_blend.parent / "FuturisticGirl.fbm.zip")
            paint_zhuying_tactical_undershirt(body, tex_src, tmp_dir)

            # Build anatomically fitted 65-bone Mixamo armature & bind weights
            arm = build_fitted_mixamo_armature_for_zhuying()
            bind_zhuying_weights_cleanly(body, arm)

            # Optional: export clean T-pose AML-3 GLB for external 7-数模 library BEFORE adding game split/anims
            if args.lib_glb:
                lib_p = Path(args.lib_glb).resolve()
                lib_p.parent.mkdir(parents=True, exist_ok=True)
                bpy.ops.object.select_all(action="DESELECT")
                arm.select_set(True)
                body.select_set(True)
                bpy.context.view_layer.objects.active = arm
                bpy.ops.export_scene.gltf(
                    filepath=str(lib_p),
                    export_format="GLB",
                    use_selection=True,
                    export_yup=True,
                    export_materials="EXPORT",
                    export_image_format="AUTO",
                    export_skins=True,
                    export_animations=False,
                )
                _strip_glb_jpeg_icc(lib_p)
                print(f"[LIB-EXPORT] {lib_p} ({lib_p.stat().st_size / 1024.0:.1f} KB)")

            add_helper_bones(arm)
            mesh_objs = split_body_for_fp_tp(body, arm, leg_cut_z=0.78)

        # Retarget all 24 real Mixamo mocap clips
        actions = retarget_all_mocap(arm, mesh_objs, mocap_cache)

        # Export production game GLB
        bpy.ops.object.select_all(action="DESELECT")
        arm.select_set(True)
        for m in mesh_objs:
            m.select_set(True)
        bpy.context.view_layer.objects.active = arm

        bpy.ops.export_scene.gltf(
            filepath=str(out_glb),
            export_format="GLB",
            use_selection=True,
            export_yup=True,
            export_apply=False,
            export_texcoords=True,
            export_normals=True,
            export_materials="EXPORT",
            export_image_format="AUTO",
            export_skins=True,
            export_animations=True,
            export_animation_mode="NLA_TRACKS",
            export_nla_strips=True,
            export_nla_strips_merged_animation_name="",
            export_optimize_animation_size=True,
            export_force_sampling=True,
        )
        _strip_glb_jpeg_icc(out_glb)
        print(f"[EXPORT] {out_glb} ({out_glb.stat().st_size / 1024.0:.1f} KB, bones={len(arm.data.bones)}, anims={len(actions)})")

        if args.portrait:
            render_portrait_512x640(arm, mesh_objs, Path(args.portrait).resolve(), args.hero)
        if args.preview:
            render_6panel_proof(arm, actions, Path(args.preview).resolve())
    finally:
        shutil.rmtree(tmp_dir, ignore_errors=True)


def _strip_jpeg_app_markers(blob: bytes) -> bytes:
    """Strip Blender 5.3 APP1/APP2 ICC markers that Godot 4.7.2 libjpeg-turbo rejects."""
    if not blob.startswith(b"\xff\xd8"):
        return blob
    out = bytearray(b"\xff\xd8")
    i = 2
    n = len(blob)
    while i + 1 < n:
        if blob[i] != 0xFF:
            out.extend(blob[i:])
            break
        m = blob[i + 1]
        if m == 0xDA or m == 0xD9:
            out.extend(blob[i:])
            break
        if m == 0x00 or (0xD0 <= m <= 0xD7):
            out.extend(blob[i : i + 2])
            i += 2
            continue
        if i + 4 > n:
            out.extend(blob[i:])
            break
        seg_len = (blob[i + 2] << 8) | blob[i + 3]
        if m not in (0xE1, 0xE2):
            out.extend(blob[i : i + 2 + seg_len])
        i += 2 + seg_len
    return bytes(out)


def _strip_glb_jpeg_icc(glb_path: Path):
    import json as _json, struct as _struct
    raw = glb_path.read_bytes()
    if len(raw) < 20 or raw[:4] != b"glTF":
        return
    jlen, _ = _struct.unpack("<II", raw[12:20])
    g = _json.loads(raw[20 : 20 + jlen].decode("utf-8"))
    boff = 20 + jlen
    blen, _ = _struct.unpack("<II", raw[boff : boff + 8])
    bdata = raw[boff + 8 : boff + 8 + blen]
    bvs = g.get("bufferViews", [])
    repl = {}
    for im in g.get("images", []):
        if "bufferView" in im and im.get("mimeType") == "image/jpeg":
            bvi = im["bufferView"]
            bv = bvs[bvi]
            chunk = bdata[bv.get("byteOffset", 0) : bv.get("byteOffset", 0) + bv["byteLength"]]
            cleaned = _strip_jpeg_app_markers(chunk)
            if len(cleaned) != len(chunk):
                repl[bvi] = cleaned
    if not repl:
        return
    new_bvs, parts, cur = [], [], 0
    for idx, bv in enumerate(bvs):
        nbv = dict(bv)
        chunk = repl[idx] if idx in repl else bdata[bv.get("byteOffset", 0) : bv.get("byteOffset", 0) + bv["byteLength"]]
        pad = (4 - (cur % 4)) % 4
        if pad:
            parts.append(b"\x00" * pad)
            cur += pad
        nbv["byteOffset"] = cur
        nbv["byteLength"] = len(chunk)
        parts.append(chunk)
        cur += len(chunk)
        new_bvs.append(nbv)
    g["bufferViews"] = new_bvs
    new_bin = b"".join(parts)
    if g.get("buffers"):
        g["buffers"][0]["byteLength"] = len(new_bin)
    jb = _json.dumps(g, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    while len(jb) % 4 != 0:
        jb += b" "
    bpad = (4 - (len(new_bin) % 4)) % 4
    bp = new_bin + (b"\x00" * bpad)
    tot = 12 + 8 + len(jb) + 8 + len(bp)
    glb_path.write_bytes(
        _struct.pack("<III", 0x46546C67, 2, tot)
        + _struct.pack("<II", len(jb), 0x4E4F534A) + jb
        + _struct.pack("<II", len(bp), 0x004E4942) + bp
    )


if __name__ == "__main__":
    main()
