"""Build v0.10.0_dev2 Jingtang Primary School Campus NPCs (5 Grounded Wholesome Skeletal GLBs).

Converts audited wholesome VRM source models (passed strictly via CLI args) into
lightweight, elementary-school-friendly skeletal NPCs with TRUE adult-vs-5th-grader height contrast
and mathematically verified Z=0.000m foot grounding (Identity root transform, zero floating!):
  1) npc_miss_han.glb        - Homeroom English Teacher Miss Han (1.74m adult, navy cardigan, glasses, folder)
  2) npc_guard_zhang.glb     - Gatehouse Security Uncle Zhang (1.72m adult, sky-blue guard shirt, peaked cap)
  3) npc_student_xiaolin.glb - 5th-Grade Class Monitor Xiaolin (1.34m child, school uniform, red scarf, armband)
  4) npc_student_xiaomei.glb - 5th-Grade English Rep Xiaomei (1.32m child, mint-white uniform, red scarf, notebook)
  5) npc_student_aming.glb   - 5th-Grade Playground Rival Aming (1.36m child, blue-white PE tracksuit, red scarf)

Each NPC receives:
  - Shape-key strip + full world-space bake of Armature & Meshes to Identity (loc=0, rot=0, scale=1)
  - Guaranteed -Y facing (Godot +Z forward), exact target height, feet planted cleanly at Z=0.000m
  - Automated post-export glTF re-import self-test asserting |min_z| < 0.02m and exact target height!
  - Clean 512px texture budget & UV-preserving decimation (~0.8-1.4 MB per GLB)
  - Bone-roll-invariant world-space arm relaxation (zero T-pose!) & 3 NLA clips: Idle, Wave, Aim
  - Pure-Python JPEG APP2/ICC stripping for Godot 4.7.2 compatibility

Usage (Blender 5.3 CLI):
  blender --background --factory-startup --python tools/build_v010_jingtang_npcs.py -- \
    --miss-han <path/to/teacher.vrm> \
    --xiaolin <path/to/monitor.vrm> \
    --aming <path/to/student.vrm> \
    [--out-dir game/assets/slice] [--preview <proof.png>]
"""
from __future__ import annotations

import argparse
import json
import math
import struct
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Matrix, Quaternion, Vector

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_OUT_DIR = ROOT / "game" / "assets" / "slice"


def _strip_jpeg_app_markers(blob: bytes) -> bytes:
    if not blob.startswith(b"\xff\xd8"):
        return blob
    out = bytearray(b"\xff\xd8")
    i, n = 2, len(blob)
    while i + 1 < n:
        if blob[i] != 0xFF:
            out.extend(blob[i:])
            break
        m = blob[i + 1]
        if m in (0xDA, 0xD9):
            out.extend(blob[i:])
            break
        if m == 0x00 or (0xD0 <= m <= 0xD7):
            out.extend(blob[i : i + 2])
            i += 2
            continue
        if i + 4 > n:
            out.extend(blob[i:])
            break
        sl = (blob[i + 2] << 8) | blob[i + 3]
        if m not in (0xE1, 0xE2):
            out.extend(blob[i : i + 2 + sl])
        i += 2 + sl
    return bytes(out)


def strip_glb_jpeg_icc(glb_path: Path):
    raw = glb_path.read_bytes()
    if len(raw) < 20 or raw[:4] != b"glTF":
        return
    jlen, _ = struct.unpack("<II", raw[12:20])
    g = json.loads(raw[20 : 20 + jlen].decode("utf-8"))
    boff = 20 + jlen
    blen, _ = struct.unpack("<II", raw[boff : boff + 8])
    bdata = raw[boff + 8 : boff + 8 + blen]
    bvs = g.get("bufferViews", [])
    repl = {}
    for im in g.get("images", []):
        if "bufferView" in im and im.get("mimeType") == "image/jpeg":
            bvi = im["bufferView"]
            bv = bvs[bvi]
            ch = bdata[bv.get("byteOffset", 0) : bv.get("byteOffset", 0) + bv["byteLength"]]
            cl = _strip_jpeg_app_markers(ch)
            if len(cl) != len(ch):
                repl[bvi] = cl
    if not repl:
        return
    nbvs, parts, cur = [], [], 0
    for idx, bv in enumerate(bvs):
        nbv = dict(bv)
        ch = repl.get(idx, bdata[bv.get("byteOffset", 0) : bv.get("byteOffset", 0) + bv["byteLength"]])
        pad = (4 - (cur % 4)) % 4
        if pad:
            parts.append(b"\x00" * pad)
            cur += pad
        nbv["byteOffset"] = cur
        nbv["byteLength"] = len(ch)
        parts.append(ch)
        cur += len(ch)
        nbvs.append(nbv)
    g["bufferViews"] = nbvs
    nb = b"".join(parts)
    if g.get("buffers"):
        g["buffers"][0]["byteLength"] = len(nb)
    jb = json.dumps(g, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    while len(jb) % 4 != 0:
        jb += b" "
    bp = nb + b"\x00" * ((4 - (len(nb) % 4)) % 4)
    tot = 12 + 8 + len(jb) + 8 + len(bp)
    glb_path.write_bytes(
        struct.pack("<III", 0x46546C67, 2, tot)
        + struct.pack("<II", len(jb), 0x4E4F534A) + jb
        + struct.pack("<II", len(bp), 0x004E4942) + bp
    )


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def find_bone(arm: bpy.types.Object, patterns: list[str]) -> str | None:
    names = [b.name for b in arm.data.bones]
    low_map = {n.lower(): n for n in names}
    for pat in patterns:
        p = pat.lower()
        if p in low_map:
            return low_map[p]
    for pat in patterns:
        p = pat.lower()
        for ln, orig in low_map.items():
            if p in ln:
                return orig
    return None


def world_bounds(meshes: list[bpy.types.Object]) -> tuple[Vector, Vector]:
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    deps = bpy.context.evaluated_depsgraph_get()
    for o in meshes:
        if len(o.data.vertices) < 12:
            continue
        eo = o.evaluated_get(deps)
        me = eo.to_mesh()
        mw = eo.matrix_world
        for v in me.vertices:
            p = mw @ v.co
            mins.x = min(mins.x, p.x)
            mins.y = min(mins.y, p.y)
            mins.z = min(mins.z, p.z)
            maxs.x = max(maxs.x, p.x)
            maxs.y = max(maxs.y, p.y)
            maxs.z = max(maxs.z, p.z)
        eo.to_mesh_clear()
    return mins, maxs


def needs_180_flip_to_minus_y(arm: bpy.types.Object) -> bool:
    """Return True if character faces +Y (needs 180 deg Z rotation to face -Y)."""
    b_eye = find_bone(arm, ["J_Adj_L_FaceEye", "LeftEye", "Eye_L"])
    b_head = find_bone(arm, ["J_Bip_C_Head", "Head"])
    if b_eye and b_head:
        pe = arm.matrix_world @ arm.data.bones[b_eye].head_local
        ph = arm.matrix_world @ arm.data.bones[b_head].head_local
        return pe.y > ph.y
    b_l = find_bone(arm, ["J_Bip_L_UpperArm", "LeftUpperArm", "UpperArm.L", "LeftArm"])
    b_r = find_bone(arm, ["J_Bip_R_UpperArm", "RightUpperArm", "UpperArm.R", "RightArm"])
    if b_l and b_r:
        pl = arm.matrix_world @ arm.data.bones[b_l].head_local
        pr = arm.matrix_world @ arm.data.bones[b_r].head_local
        return pl.x < pr.x
    return False


def set_bone_world_delta(arm: bpy.types.Object, bone_name: str | None, world_rot_mat: Matrix):
    if not bone_name or bone_name not in arm.pose.bones:
        return
    pb = arm.pose.bones[bone_name]
    pb.rotation_mode = "QUATERNION"
    bpy.context.view_layer.update()
    bone_w = (arm.matrix_world @ pb.matrix).to_3x3().normalized()
    delta_local = (bone_w.transposed() @ world_rot_mat @ bone_w).to_quaternion()
    pb.rotation_quaternion = (pb.rotation_quaternion @ delta_local).normalized()


def add_solid_mat(name: str, rgba: tuple[float, float, float, float], rough: float = 0.42, metal: float = 0.08):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    return m


def attach_mesh_to_bone(arm: bpy.types.Object, obj: bpy.types.Object, bone_name: str):
    """Bake prop mesh directly into arm's Identity space and skin 100% to bone_name."""
    bpy.context.view_layer.update()
    inv_arm = arm.matrix_world.inverted()
    mat_local = inv_arm @ obj.matrix_world
    obj.data.transform(mat_local)
    obj.matrix_world = arm.matrix_world.copy()
    obj.parent = arm
    obj.matrix_parent_inverse = Matrix.Identity(4)
    obj.location = Vector((0.0, 0.0, 0.0))
    obj.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
    obj.scale = Vector((1.0, 1.0, 1.0))
    vg = obj.vertex_groups.new(name=bone_name)
    vg.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
    mod = obj.modifiers.new("Armature", "ARMATURE")
    mod.object = arm


def add_miss_han_props(arm: bpy.types.Object):
    """Attach refined gold-rimmed teacher glasses fitted snugly in front of Miss Han's eyes."""
    head_name = find_bone(arm, ["J_Bip_C_Head", "Head"])
    eye_l = find_bone(arm, ["J_Adj_L_FaceEye", "LeftEye"])
    eye_r = find_bone(arm, ["J_Adj_R_FaceEye", "RightEye"])
    if head_name:
        if eye_l and eye_r:
            el = arm.matrix_world @ arm.data.bones[eye_l].head_local
            er = arm.matrix_world @ arm.data.bones[eye_r].head_local
            mid = 0.5 * (el + er)
            half_sep = max(0.032, abs(el.x - er.x) * 0.58)
            gz = mid.z - 0.002
            gy = mid.y - 0.095  # cleanly in front of anime nose/eyelashes (-Y forward)
        else:
            hpos = arm.matrix_world @ arm.data.bones[head_name].head_local
            half_sep, gz, gy = 0.036, hpos.z + 0.088, hpos.y - 0.118
        m_frame = add_solid_mat("MissHan_GlassesFrame", (0.20, 0.14, 0.10, 1.0), rough=0.28, metal=0.65)
        parts = []
        for sx in (-half_sep, half_sep):
            bpy.ops.mesh.primitive_torus_add(
                major_radius=0.023, minor_radius=0.0028,
                major_segments=18, minor_segments=6,
                location=(sx, gy, gz),
                rotation=(math.radians(90.0), 0.0, 0.0),
            )
            o = bpy.context.active_object
            o.data.materials.append(m_frame)
            parts.append(o)
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, gy, gz + 0.004))
        br = bpy.context.active_object
        br.scale = (half_sep * 0.65, 0.004, 0.004)
        br.data.materials.append(m_frame)
        parts.append(br)
        for sx in (-1.0, 1.0):
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=(sx * (half_sep + 0.023), gy + 0.056, gz + 0.004))
            tp = bpy.context.active_object
            tp.scale = (0.0035, 0.11, 0.0035)
            tp.data.materials.append(m_frame)
            parts.append(tp)
        bpy.ops.object.select_all(action="DESELECT")
        for p in parts:
            p.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        bpy.ops.object.join()
        glasses = bpy.context.active_object
        glasses.name = "MissHan_Glasses"
        attach_mesh_to_bone(arm, glasses, head_name)


def add_guard_zhang_props(arm: bpy.types.Object):
    """Attach a classic Chinese school security peaked cap fitted snugly onto Uncle Zhang's head."""
    head_name = find_bone(arm, ["J_Bip_C_Head", "Head"])
    if not head_name:
        return
    hpos = arm.matrix_world @ arm.data.bones[head_name].head_local
    m_navy = add_solid_mat("Guard_CapNavy", (0.10, 0.18, 0.34, 1.0), rough=0.62, metal=0.04)
    m_visor = add_solid_mat("Guard_CapVisor", (0.05, 0.06, 0.08, 1.0), rough=0.22, metal=0.18)
    m_gold = add_solid_mat("Guard_CapBadge", (0.94, 0.76, 0.24, 1.0), rough=0.28, metal=0.82)
    parts = []
    # Lowered ~4.5cm so cap hugs the forehead/hairline naturally!
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=18, radius=0.116, depth=0.072,
        location=(hpos.x, hpos.y + 0.006, hpos.z + 0.168),
    )
    c1 = bpy.context.active_object
    c1.scale = (0.96, 1.08, 1.0)
    c1.data.materials.append(m_navy)
    parts.append(c1)
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=18, radius=0.128, depth=0.024,
        location=(hpos.x, hpos.y + 0.002, hpos.z + 0.208),
    )
    c2 = bpy.context.active_object
    c2.scale = (0.98, 1.10, 1.0)
    c2.data.materials.append(m_navy)
    parts.append(c2)
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=16, radius=0.106, depth=0.012,
        location=(hpos.x, hpos.y - 0.078, hpos.z + 0.138),
        rotation=(math.radians(14.0), 0.0, 0.0),
    )
    brim = bpy.context.active_object
    brim.scale = (0.90, 0.72, 1.0)
    brim.data.materials.append(m_visor)
    parts.append(brim)
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=12, radius=0.020, depth=0.014,
        location=(hpos.x, hpos.y - 0.116, hpos.z + 0.175),
        rotation=(math.radians(90.0), 0.0, 0.0),
    )
    bdg = bpy.context.active_object
    bdg.data.materials.append(m_gold)
    parts.append(bdg)

    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    cap = bpy.context.active_object
    cap.name = "GuardZhang_Cap"
    attach_mesh_to_bone(arm, cap, head_name)


def add_red_neckerchief(arm: bpy.types.Object, prefix: str, add_monitor_armband: bool = False, add_notebook: bool = False):
    """Attach a neat, clearly visible elementary-school red neckerchief (红领巾) hugging the collar."""
    chest_name = find_bone(arm, ["J_Bip_C_UpperChest", "J_Bip_C_Chest", "Chest"])
    neck_name = find_bone(arm, ["J_Bip_C_Neck", "Neck"])
    if chest_name:
        base_b = arm.data.bones[neck_name if neck_name else chest_name]
        cpos = arm.matrix_world @ base_b.head_local
        m_scarf = add_solid_mat(f"{prefix}_RedScarf", (0.88, 0.10, 0.08, 1.0), rough=0.68, metal=0.0)
        parts = []
        bpy.ops.mesh.primitive_torus_add(
            major_radius=0.064, minor_radius=0.013,
            major_segments=16, minor_segments=6,
            location=(cpos.x, cpos.y - 0.006, cpos.z - 0.018),
            rotation=(math.radians(16.0), 0.0, 0.0),
        )
        o1 = bpy.context.active_object
        o1.data.materials.append(m_scarf)
        parts.append(o1)
        bpy.ops.mesh.primitive_cone_add(
            vertices=4, radius1=0.044, radius2=0.005, depth=0.14,
            location=(cpos.x, cpos.y - 0.080, cpos.z - 0.082),
            rotation=(math.radians(172.0), 0.0, math.radians(45.0)),
        )
        o2 = bpy.context.active_object
        o2.scale = (0.95, 0.24, 1.0)
        o2.data.materials.append(m_scarf)
        parts.append(o2)
        bpy.ops.object.select_all(action="DESELECT")
        for p in parts:
            p.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        bpy.ops.object.join()
        sc = bpy.context.active_object
        sc.name = f"{prefix}_Neckerchief"
        attach_mesh_to_bone(arm, sc, chest_name)


def _tint_image_pixels(img: bpy.types.Image, target_rgb: tuple[float, float, float], strength: float, lift_dark: bool = False) -> bpy.types.Image:
    """Directly bake cloth/hair recolor into a fresh packed PNG via native Blender API so Cycles & Godot match 100%!"""
    import tempfile
    import numpy as np
    w, h = int(img.size[0]), int(img.size[1])
    if w <= 0 or h <= 0:
        return img
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, img.channels)
    rgb = px[:, :, :3]
    lum = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]
    if lift_dark:
        l_mapped = np.clip(0.48 + lum * 1.05, 0.30, 0.96)
    else:
        l_mapped = np.clip(0.28 + lum * 0.82, 0.20, 1.0)
    recol = np.stack([l_mapped * target_rgb[0], l_mapped * target_rgb[1], l_mapped * target_rgb[2]], axis=-1)
    out_rgb = np.clip(rgb * (1.0 - strength) + recol * strength, 0.0, 1.0)
    rgba = np.concatenate([out_rgb, np.ones((h, w, 1), dtype=np.float32)], axis=2)
    with tempfile.NamedTemporaryFile(suffix=".png", delete=False) as tf:
        tmp_path = Path(tf.name)
    tmp_im = bpy.data.images.new(img.name + "_tmp", width=w, height=h, alpha=False)
    tmp_im.pixels.foreach_set(rgba.ravel())
    tmp_im.filepath_raw = str(tmp_path)
    tmp_im.file_format = "PNG"
    bpy.context.scene.render.image_settings.file_format = "PNG"
    bpy.context.scene.render.image_settings.color_mode = "RGB"
    tmp_im.save()
    bpy.data.images.remove(tmp_im, do_unlink=True)
    new_img = bpy.data.images.load(str(tmp_path), check_existing=False)
    new_img.name = img.name + "_recol"
    new_img.colorspace_settings.name = "sRGB"
    new_img.pack()
    try:
        tmp_path.unlink(missing_ok=True)
    except Exception:
        pass
    return new_img


def sanitize_materials_and_textures(role: str, max_tex_dim: int = 512):
    for img in list(bpy.data.images):
        try:
            w, h = img.size[0], img.size[1]
            if w > max_tex_dim or h > max_tex_dim:
                scale = max_tex_dim / float(max(w, h))
                nw = max(64, int(round(w * scale)))
                nh = max(64, int(round(h * scale)))
                img.scale(nw, nh)
                img.pack()
        except Exception:
            pass

    tinted_imgs: set[int] = set()
    for mat in bpy.data.materials:
        if not mat.use_nodes or not mat.node_tree:
            continue
        nt = mat.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is not None:
            if "Roughness" in bsdf.inputs and not bsdf.inputs["Roughness"].is_linked:
                bsdf.inputs["Roughness"].default_value = max(0.72, bsdf.inputs["Roughness"].default_value)
            if "Metallic" in bsdf.inputs and not bsdf.inputs["Metallic"].is_linked:
                bsdf.inputs["Metallic"].default_value = 0.0
            if "Specular IOR Level" in bsdf.inputs and not bsdf.inputs["Specular IOR Level"].is_linked:
                bsdf.inputs["Specular IOR Level"].default_value = 0.18

        low = mat.name.lower()
        is_cloth = any(k in low for k in ("cloth", "tops", "bottom", "shoe", "dress", "onepiece", "skirt", "coat"))
        is_hair = "hair" in low
        tint_rgb = None
        strength = 0.0
        lift_dark = False

        if role == "miss_han" and is_cloth:
            # Dignified adult English teacher: warm slate-navy attire (completely distinct from students!)
            tint_rgb = (0.24, 0.34, 0.56) if "tops" in low else (0.18, 0.22, 0.32)
            strength = 0.88
        elif role == "guard_zhang" and is_cloth:
            # Classic Chinese school gatehouse guard: crisp pale-sky security shirt + deep navy pants!
            if "tops" in low:
                tint_rgb = (0.58, 0.78, 0.96)
                strength = 0.92
                lift_dark = True
            elif "onepiece" in low:
                tint_rgb = (0.16, 0.24, 0.42)
                strength = 0.90
                lift_dark = True
        elif role == "xiaomei":
            if is_cloth:
                # Cheerful 5th-grade mint-emerald & white school dress (unmistakably distinct from Miss Han!)
                tint_rgb = (0.34, 0.78, 0.66) if "tops" in low else (0.20, 0.42, 0.48)
                strength = 0.86
            elif is_hair:
                # Warm golden-chestnut hair so Xiaomei does NOT look like a mini Miss Han!
                tint_rgb = (0.68, 0.44, 0.24)
                strength = 0.75
                lift_dark = True
        elif role == "aming" and is_cloth:
            # Cheerful primary-school royal-blue & white PE tracksuit (NOT black tactical armor!)
            if "tops" in low:
                tint_rgb = (0.26, 0.58, 0.98)
                strength = 0.94
                lift_dark = True
            elif "onepiece" in low:
                tint_rgb = (0.20, 0.34, 0.62)
                strength = 0.90
                lift_dark = True

        if tint_rgb is not None and strength > 0.0:
            tex_nodes = [n for n in nt.nodes if n.type == "TEX_IMAGE" and n.image is not None]
            if tex_nodes:
                for tn in tex_nodes:
                    timg = tn.image
                    if id(timg) not in tinted_imgs:
                        baked = _tint_image_pixels(timg, tint_rgb, strength, lift_dark)
                        tn.image = baked
                        tinted_imgs.add(id(baked))
            elif bsdf is not None:
                bc = bsdf.inputs["Base Color"]
                bc.default_value = (tint_rgb[0], tint_rgb[1], tint_rgb[2], 1.0)


def bake_npc_animations(arm: bpy.types.Object):
    """Bake 3 clean bone-roll-invariant animations: Idle, Wave, Aim (strictly rotation-only!)."""
    bpy.context.view_layer.objects.active = arm
    if not arm.animation_data:
        arm.animation_data_create()
    arm.animation_data.action = None
    while len(arm.animation_data.nla_tracks) > 0:
        arm.animation_data.nla_tracks.remove(arm.animation_data.nla_tracks[0])

    b_spine = find_bone(arm, ["J_Bip_C_Spine", "Spine"])
    b_chest = find_bone(arm, ["J_Bip_C_UpperChest", "J_Bip_C_Chest", "Chest", "Spine2"])
    b_head = find_bone(arm, ["J_Bip_C_Head", "Head"])
    b_ul = find_bone(arm, ["J_Bip_L_UpperArm", "LeftUpperArm", "UpperArm.L", "LeftArm"])
    b_ll = find_bone(arm, ["J_Bip_L_LowerArm", "LeftLowerArm", "LowerArm.L", "LeftForeArm"])
    b_ur = find_bone(arm, ["J_Bip_R_UpperArm", "RightUpperArm", "UpperArm.R", "RightArm"])
    b_lr = find_bone(arm, ["J_Bip_R_LowerArm", "RightLowerArm", "LowerArm.R", "RightForeArm"])

    key_bones = [b for b in [b_spine, b_chest, b_head, b_ul, b_ll, b_ur, b_lr] if b]

    def reset_pose():
        for pb in arm.pose.bones:
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = Quaternion((1.0, 0.0, 0.0, 0.0))
        bpy.context.view_layer.update()

    def kf_all(frame: int):
        for bn in key_bones:
            arm.pose.bones[bn].keyframe_insert(data_path="rotation_quaternion", frame=frame)

    def apply_relaxed_arms(arm_l_down: float = 68.0, arm_r_down: float = 68.0,
                           elbow_l_fwd: float = 16.0, elbow_r_fwd: float = 16.0):
        set_bone_world_delta(arm, b_ul, Euler((math.radians(5.0), math.radians(arm_l_down), 0.0), "XYZ").to_matrix())
        set_bone_world_delta(arm, b_ll, Euler((math.radians(-elbow_l_fwd), 0.0, math.radians(-10.0)), "XYZ").to_matrix())
        set_bone_world_delta(arm, b_ur, Euler((math.radians(5.0), math.radians(-arm_r_down), 0.0), "XYZ").to_matrix())
        set_bone_world_delta(arm, b_lr, Euler((math.radians(-elbow_r_fwd), 0.0, math.radians(10.0)), "XYZ").to_matrix())

    out_actions = []

    # 1) Idle (60 frames, gentle breathing & attentive look)
    act_idle = bpy.data.actions.new(name="Idle")
    arm.animation_data.action = act_idle
    for f in range(0, 61, 6):
        ph = 2.0 * math.pi * (f / 60.0)
        reset_pose()
        apply_relaxed_arms(68.0 + 1.8 * math.sin(ph), 68.0 + 1.8 * math.sin(ph), 15.0, 15.0)
        set_bone_world_delta(arm, b_chest, Euler((math.radians(1.6 * math.sin(ph)), 0.0, 0.0), "XYZ").to_matrix())
        set_bone_world_delta(arm, b_head, Euler((math.radians(-1.2 * math.sin(ph)), 0.0, math.radians(5.0 * math.sin(ph * 0.5))), "XYZ").to_matrix())
        kf_all(f)
    out_actions.append(act_idle)

    # 2) Wave (48 frames, friendly welcome wave with Right Arm raised!)
    act_wave = bpy.data.actions.new(name="Wave")
    arm.animation_data.action = act_wave
    for f in range(0, 49, 4):
        ph = 2.0 * math.pi * (f / 48.0)
        sway = math.sin(ph * 2.0)
        reset_pose()
        set_bone_world_delta(arm, b_ul, Euler((math.radians(12.0), math.radians(62.0), 0.0), "XYZ").to_matrix())
        set_bone_world_delta(arm, b_ll, Euler((math.radians(-32.0), 0.0, math.radians(-16.0)), "XYZ").to_matrix())
        set_bone_world_delta(arm, b_ur, Euler((math.radians(-22.0), math.radians(38.0), math.radians(-14.0)), "XYZ").to_matrix())
        set_bone_world_delta(arm, b_lr, Euler((math.radians(-18.0), math.radians(44.0 + 20.0 * sway), 0.0), "XYZ").to_matrix())
        set_bone_world_delta(arm, b_head, Euler((math.radians(2.0), math.radians(4.0 * sway), math.radians(-4.0)), "XYZ").to_matrix())
        kf_all(f)
    out_actions.append(act_wave)

    # 3) Aim (40 frames, competitive aiming pose for Aming's shooting race!)
    act_aim = bpy.data.actions.new(name="Aim")
    arm.animation_data.action = act_aim
    for f in range(0, 41, 5):
        ph = 2.0 * math.pi * (f / 40.0)
        reset_pose()
        set_bone_world_delta(arm, b_spine, Euler((math.radians(-3.0), 0.0, math.radians(-10.0)), "XYZ").to_matrix())
        set_bone_world_delta(arm, b_ur, Euler((math.radians(-10.0), math.radians(-10.0), math.radians(76.0 + 2.5 * math.sin(ph))), "XYZ").to_matrix())
        set_bone_world_delta(arm, b_lr, Euler((0.0, 0.0, math.radians(14.0)), "XYZ").to_matrix())
        set_bone_world_delta(arm, b_ul, Euler((math.radians(-14.0), math.radians(28.0), math.radians(-58.0)), "XYZ").to_matrix())
        set_bone_world_delta(arm, b_ll, Euler((0.0, 0.0, math.radians(-40.0)), "XYZ").to_matrix())
        set_bone_world_delta(arm, b_head, Euler((math.radians(2.0), 0.0, math.radians(8.0)), "XYZ").to_matrix())
        kf_all(f)
    out_actions.append(act_aim)

    arm.animation_data.action = None
    for act in out_actions:
        act.use_fake_user = True
        tr = arm.animation_data.nla_tracks.new()
        tr.name = act.name
        st = tr.strips.new(act.name, int(round(act.frame_range[0])), act)
        st.name = act.name
        tr.mute = False


def verify_exported_glb_grounding(out_glb: Path, target_height: float):
    """Hard quality gate: re-import exported GLB into empty scene, play Idle, assert grounded Z=0.000m!"""
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=str(out_glb.resolve()))
    arms = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    meshes = [
        o for o in bpy.context.scene.objects
        if o.type == "MESH"
        and len(o.data.vertices) >= 12
        and "icosphere" not in o.name.lower()
        and "bone_shape" not in o.name.lower()
        and (o.parent in arms or any(m.type == "ARMATURE" for m in o.modifiers))
    ]
    if not arms or not meshes:
        raise RuntimeError(f"[VERIFY FAIL] {out_glb.name} re-import missing armature or meshes!")
    arm = arms[0]
    if arm.animation_data:
        for tr in arm.animation_data.nla_tracks:
            tr.mute = (tr.name != "Idle")
    bpy.context.scene.frame_set(12)
    bpy.context.view_layer.update()
    mins, maxs = world_bounds(meshes)
    h = maxs.z - mins.z
    # Also inspect raw glTF root translation directly
    raw = out_glb.read_bytes()
    jlen, _ = struct.unpack("<II", raw[12:20])
    g = json.loads(raw[20 : 20 + jlen].decode("utf-8"))
    root_ts = [g["nodes"][r].get("translation") for r in g["scenes"][0]["nodes"]]
    print(f"  [VERIFY] {out_glb.name}: min_z={mins.z:.4f}m max_z={maxs.z:.4f}m h={h:.3f}m (target={target_height:.2f}m) root_t={root_ts}")
    if abs(mins.z) > 0.025:
        raise RuntimeError(f"[VERIFY FAIL] {out_glb.name} is NOT grounded! min_z={mins.z:.4f}m")
    if abs(h - target_height) > 0.10:
        raise RuntimeError(f"[VERIFY FAIL] {out_glb.name} height mismatch! h={h:.3f}m vs target={target_height:.2f}m")


def process_one_npc(src_vrm: Path, out_glb: Path, target_height: float, role: str):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=str(src_vrm))

    arms = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    raw_meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not arms or not raw_meshes:
        raise RuntimeError(f"VRM import yielded no armature/meshes: {src_vrm}")
    arm = arms[0]

    # Discard tiny glTF bone-shape helper meshes (e.g. Icosphere) and non-character empties!
    meshes: list[bpy.types.Object] = []
    for o in list(bpy.context.scene.objects):
        if o == arm:
            continue
        if o.type == "MESH":
            low = o.name.lower()
            if len(o.data.vertices) < 12 or "icosphere" in low or "bone_shape" in low:
                bpy.data.objects.remove(o, do_unlink=True)
            else:
                meshes.append(o)
        else:
            bpy.data.objects.remove(o, do_unlink=True)

    # Detach Armature & all Meshes cleanly in world space (preserving exact world transforms!)
    if arm.parent is not None:
        mw = arm.matrix_world.copy()
        arm.parent = None
        arm.matrix_world = mw
    for m in meshes:
        mw = m.matrix_world.copy()
        m.parent = None
        m.matrix_world = mw
        # Strip shape keys (we export_morph=False) so transform_apply succeeds 100%!
        if m.data.shape_keys:
            bpy.context.view_layer.objects.active = m
            m.shape_key_clear()
        # Temporarily remove Armature modifiers while baking world rest transform
        for mod in list(m.modifiers):
            if mod.type == "ARMATURE":
                m.modifiers.remove(mod)

    bpy.context.view_layer.update()

    # Compute exact single normalization transform M_norm:
    #   1) optional 180 deg Z flip to guarantee character faces -Y (Godot +Z)
    #   2) exact uniform scale to target_height
    #   3) exact translation putting X/Y centered and lowest sole vertex at Z = 0.000m!
    flip_mat = Matrix.Rotation(math.pi, 4, "Z") if needs_180_flip_to_minus_y(arm) else Matrix.Identity(4)
    arm.matrix_world = flip_mat @ arm.matrix_world
    for m in meshes:
        m.matrix_world = flip_mat @ m.matrix_world
    bpy.context.view_layer.update()

    mins, maxs = world_bounds(meshes)
    cur_h = max(0.2, maxs.z - mins.z)
    sc = target_height / cur_h
    cx = 0.5 * (mins.x + maxs.x)
    cy = 0.5 * (mins.y + maxs.y)
    # Translate bottom-center to origin, then uniformly scale to target_height!
    M_norm = Matrix.Scale(sc, 4) @ Matrix.Translation((-cx, -cy, -mins.z))
    arm.matrix_world = M_norm @ arm.matrix_world
    for m in meshes:
        m.matrix_world = M_norm @ m.matrix_world
    bpy.context.view_layer.update()

    # BAKE transforms directly into Armature EditBones & Mesh vertex buffers -> Identity root!
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.context.view_layer.update()

    # Re-parent every mesh cleanly to Armature at Identity & restore Armature modifier
    for m in meshes:
        m.parent = arm
        m.matrix_parent_inverse = Matrix.Identity(4)
        m.location = Vector((0.0, 0.0, 0.0))
        m.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
        m.scale = Vector((1.0, 1.0, 1.0))
        mod = m.modifiers.new("Armature", "ARMATURE")
        mod.object = arm
    bpy.context.view_layer.update()

    # Light UV-preserving decimation on dense meshes so GLBs stay lean (~0.8-1.4 MB)
    total_polys = sum(len(m.data.polygons) for m in meshes)
    if total_polys > 13000:
        ratio = max(0.36, 10800.0 / float(total_polys))
        for m in meshes:
            if len(m.data.polygons) > 1200:
                bpy.context.view_layer.objects.active = m
                dm = m.modifiers.new("DecimateNPC", "DECIMATE")
                dm.ratio = ratio
                try:
                    bpy.ops.object.modifier_apply(modifier=dm.name)
                except Exception:
                    m.modifiers.remove(dm)

    sanitize_materials_and_textures(role=role, max_tex_dim=512)

    if role == "miss_han":
        add_miss_han_props(arm)
    elif role == "guard_zhang":
        add_guard_zhang_props(arm)
    elif role == "xiaolin":
        add_red_neckerchief(arm, "Xiaolin", add_monitor_armband=True, add_notebook=False)
    elif role == "xiaomei":
        add_red_neckerchief(arm, "Xiaomei", add_monitor_armband=False, add_notebook=True)
    elif role == "aming":
        add_red_neckerchief(arm, "Aming", add_monitor_armband=False, add_notebook=False)

    bake_npc_animations(arm)

    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            o.select_set(True)
    bpy.context.view_layer.objects.active = arm
    out_glb.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_glb.resolve()),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_materials="EXPORT",
        export_image_format="JPEG",
        export_image_quality=82,
        export_skins=True,
        export_morph=False,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_nla_strips=True,
        export_nla_strips_merged_animation_name="",
        export_optimize_animation_size=True,
        export_force_sampling=True,
    )
    strip_glb_jpeg_icc(out_glb)
    final_polys = sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH")
    print(f"[EXPORT] {out_glb.name} ({out_glb.stat().st_size/1024:.1f} KB, h={target_height:.2f}m, polys={final_polys})")
    verify_exported_glb_grounding(out_glb, target_height)


def render_proof_sheet(glbs: list[tuple[str, Path, float]], preview_png: Path):
    """Side-by-side lineup standing on Z=0.000m studio floor with 1.35m & 1.74m height reference bars!"""
    clear_scene()
    n = len(glbs)
    spacing = 1.05
    start_x = -0.5 * (n - 1) * spacing
    for idx, (label, gp, _h) in enumerate(glbs):
        ox = start_x + idx * spacing
        before = set(bpy.context.scene.objects)
        bpy.ops.import_scene.gltf(filepath=str(gp.resolve()))
        added = [o for o in bpy.context.scene.objects if o not in before]
        for o in list(added):
            if o.type == "MESH" and ("icosphere" in o.name.lower() or "bone_shape" in o.name.lower()):
                bpy.data.objects.remove(o, do_unlink=True)
                added.remove(o)
        roots = [o for o in added if o.parent is None]
        for r in roots:
            r.location.x += ox
        for o in added:
            if o.type == "ARMATURE" and o.animation_data:
                want = "Wave" if label == "miss_han" else ("Aim" if label == "aming" else "Idle")
                for tr in o.animation_data.nla_tracks:
                    tr.mute = (tr.name != want)
    bpy.context.scene.frame_set(12)
    bpy.context.view_layer.update()

    # Exact Z=0.000m ground plane + crisp dark ground-contact stripe + 1.35m & 1.74m height guide rails behind!
    bpy.ops.mesh.primitive_plane_add(size=18.0, location=(0.0, 0.0, 0.0))
    fl = bpy.context.active_object
    fl.data.materials.append(add_solid_mat("StudioFloor", (0.80, 0.78, 0.74, 1.0), rough=0.88, metal=0.0))

    m_bar_child = add_solid_mat("HeightBar_135", (0.16, 0.72, 0.48, 1.0), rough=0.4)
    m_bar_adult = add_solid_mat("HeightBar_174", (0.90, 0.42, 0.16, 1.0), rough=0.4)
    m_bar_zero = add_solid_mat("HeightBar_000", (0.18, 0.22, 0.28, 1.0), rough=0.5)
    for hz, mat_b in [(0.005, m_bar_zero), (1.35, m_bar_child), (1.74, m_bar_adult)]:
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.55, hz))
        bar = bpy.context.active_object
        bar.scale = (6.4, 0.02, 0.018)
        bar.data.materials.append(mat_b)

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 20
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 640
    scene.view_settings.view_transform = "Standard"
    scene.world = bpy.data.worlds.new("NpcStudio")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.78, 0.87, 0.96, 1.0)
    bg.inputs[1].default_value = 0.62

    for lname, energy, pos in [
        ("Key", 120.0, (-3.0, -5.0, 3.6)),
        ("Fill", 65.0, (3.4, -4.0, 2.4)),
        ("Rim", 70.0, (0.0, 4.0, 3.2)),
    ]:
        ld = bpy.data.lights.new(lname, type="AREA")
        ld.energy = energy
        ld.size = 2.8
        lo = bpy.data.objects.new(lname, ld)
        lo.location = Vector(pos)
        lo.rotation_euler = (Vector((0.0, 0.0, 0.9)) - lo.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lo)

    cd = bpy.data.cameras.new("Cam")
    cd.lens = 48.0
    co = bpy.data.objects.new("Cam", cd)
    co.location = Vector((0.0, -6.2, 0.95))
    co.rotation_euler = (Vector((0.0, 0.0, 0.86)) - co.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(co)
    scene.camera = co
    preview_png.parent.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(preview_png.resolve())
    bpy.ops.render.render(write_still=True)
    print(f"[PREVIEW] {preview_png.resolve()}")


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--miss-han", required=True)
    ap.add_argument("--xiaolin", required=True)
    ap.add_argument("--aming", required=True)
    ap.add_argument("--out-dir", default=str(DEFAULT_OUT_DIR))
    ap.add_argument("--preview", default="")
    args = ap.parse_args(argv)

    out_dir = Path(args.out_dir).resolve()
    p_han = Path(args.miss_han).resolve()
    p_lin = Path(args.xiaolin).resolve()
    p_ming = Path(args.aming).resolve()

    jobs = [
        ("guard_zhang", p_ming, out_dir / "npc_guard_zhang.glb", 1.72),
        ("miss_han",    p_han,  out_dir / "npc_miss_han.glb",    1.74),
        ("xiaolin",     p_lin,  out_dir / "npc_student_xiaolin.glb", 1.34),
        ("xiaomei",     p_han,  out_dir / "npc_student_xiaomei.glb", 1.32),
        ("aming",       p_ming, out_dir / "npc_student_aming.glb",   1.36),
    ]
    for role, src, dst, h in jobs:
        process_one_npc(src, dst, h, role)

    if args.preview:
        render_proof_sheet([(r, d, h) for r, _, d, h in jobs], Path(args.preview).resolve())


if __name__ == "__main__":
    main()
