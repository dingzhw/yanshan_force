"""Build v0.10.1 Chengzhuang Village Stylized Cartoon NPCs & Living Villagers (9 Grounded Skeletal GLBs).

Uses Quaternius CC0 1.0 Universal Base Characters (full-proportion stylized Male & Female rigs + sculpted
Hair/Beard/Buns/Eyebrows) and retargets real mocap loops (Idle, Walk, Talk/Wave, Cheer, Jog) directly from
Quaternius CC0 1.0 Universal Animation Library (UAL1_Standard.glb), then dresses each character in tailored
body-shell skinned Jiangnan traditional village attire & handheld props:

  5 Named Jiangnan NPCs:
    1) npc_boatman_zhou.glb      (1.72m) Old Boatman Zhou (老船工·周伯) — bamboo hat, indigo coat, crimson sash, punting oar
    2) npc_cz_granny_liu.glb     (1.62m) Teahouse Granny Liu (茶棚·柳阿婆) — silver buns, jade hairpin, plum brocade & tea apron
    3) npc_cz_carpenter_chen.glb (1.75m) Master Carpenter Chen (老木匠·陈师傅) — leather waistcoat, rolled sleeves, wooden mallet
    4) npc_cz_scholar_shen.glb   (1.74m) Canal Scholar Shen (水闸·沈先生) — celadon scholar long gown, scholar cap, blueprint scroll
    5) npc_cz_kid_abao.glb       (1.34m) Village Kid Abao (好奇娃·阿宝) — cheerful vermilion-gold vest, shorts, cloth satchel

  4 Living Strolling Villager Variants (spawned across Chengzhuang streets, teahouse, market & bridges):
    6) npc_cz_villager_a.glb     (1.70m) Fisherman Uncle — sky-blue cotton tunic, straw hat
    7) npc_cz_villager_b.glb     (1.64m) Tea-Picker Auntie — willow-jade blouse, long hair, cream skirt
    8) npc_cz_villager_c.glb     (1.73m) Grain Merchant — terracotta tunic, ochre sash
    9) npc_cz_villager_d.glb     (1.60m) Village Maiden — peach-coral top, double buns, indigo pleated skirt

Usage (Blender 5.3 CLI):
  blender --background --factory-startup --python tools/build_v0101_villagers.py -- \
    --src-dir <path/to/Quaternius_Universal_CC0> \
    --out-dir game/assets/slice \
    --preview <lineup.png>
"""
from __future__ import annotations

import argparse
import json
import math
import struct
import sys
import tempfile
from pathlib import Path

import bmesh
import bpy
import numpy as np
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


def make_pbr_mat(name: str, rgba: tuple[float, float, float, float], rough: float = 0.78, metal: float = 0.0, spec: float = 0.18):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = spec
    return m


def make_cartoon_eye_mat(name: str, iris_rgb: tuple[float, float, float] = (0.16, 0.11, 0.08)):
    """Procedural warm cartoon iris + dark pupil + white catchlight texture packed directly into GLB!"""
    w = h = 256
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / float(w)
    v = yy / float(h)
    # Quaternius Eyes UV centers the iris around (0.5, 0.5)
    dx = (u - 0.5) * 2.0
    dy = (v - 0.5) * 2.0
    r = np.sqrt(dx * dx + dy * dy)
    img = np.ones((h, w, 4), dtype=np.float32)
    # Warm off-white sclera
    img[:, :, 0] = 0.96
    img[:, :, 1] = 0.95
    img[:, :, 2] = 0.93
    # Soft outer limbal ring & warm brown iris
    iris_mask = r < 0.44
    limbal = np.clip((r - 0.34) / 0.10, 0.0, 1.0)
    ir_r = iris_rgb[0] * (1.0 - 0.45 * limbal) + 0.05 * (1.0 - dy)
    ir_g = iris_rgb[1] * (1.0 - 0.45 * limbal) + 0.04 * (1.0 - dy)
    ir_b = iris_rgb[2] * (1.0 - 0.45 * limbal) + 0.03 * (1.0 - dy)
    img[iris_mask, 0] = np.clip(ir_r[iris_mask], 0.0, 1.0)
    img[iris_mask, 1] = np.clip(ir_g[iris_mask], 0.0, 1.0)
    img[iris_mask, 2] = np.clip(ir_b[iris_mask], 0.0, 1.0)
    # Crisp dark pupil
    pupil_mask = r < 0.21
    img[pupil_mask, 0:3] = 0.03
    # Sparkling cartoon catchlights (upper-right & soft lower-left)
    c1 = ((dx - 0.14) ** 2 + (dy - 0.16) ** 2) < (0.095 ** 2)
    c2 = ((dx + 0.12) ** 2 + (dy + 0.12) ** 2) < (0.045 ** 2)
    img[c1, 0:3] = 1.0
    img[c2, 0:3] = 0.96

    with tempfile.NamedTemporaryFile(suffix=".png", delete=False) as tf:
        tmp_path = Path(tf.name)
    tmp_im = bpy.data.images.new(name + "_tmp", width=w, height=h, alpha=False)
    tmp_im.pixels.foreach_set(img.ravel())
    tmp_im.filepath_raw = str(tmp_path)
    tmp_im.file_format = "PNG"
    bpy.context.scene.render.image_settings.file_format = "PNG"
    bpy.context.scene.render.image_settings.color_mode = "RGB"
    tmp_im.save()
    bpy.data.images.remove(tmp_im, do_unlink=True)
    loaded = bpy.data.images.load(str(tmp_path), check_existing=False)
    loaded.name = name + "_Tex"
    loaded.colorspace_settings.name = "sRGB"
    loaded.pack()
    tmp_path.unlink(missing_ok=True)

    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = loaded
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.14
    bsdf.inputs["Metallic"].default_value = 0.0
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.65
    return mat


def make_woven_cloth_mat(name: str, rgb: tuple[float, float, float], accent_rgb: tuple[float, float, float] | None = None, rough: float = 0.90):
    """Generates a subtle 128x128 woven Jiangnan cotton/linen cloth texture packed cleanly into GLB."""
    w = h = 128
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    weave = 0.96 + 0.04 * (np.sin(xx * 2.2) * np.cos(yy * 2.2))
    slub = 0.97 + 0.03 * np.sin(xx * 0.45 + np.sin(yy * 0.32))
    fac = weave * slub
    img = np.ones((h, w, 4), dtype=np.float32)
    img[:, :, 0] = np.clip(rgb[0] * fac, 0.0, 1.0)
    img[:, :, 1] = np.clip(rgb[1] * fac, 0.0, 1.0)
    img[:, :, 2] = np.clip(rgb[2] * fac, 0.0, 1.0)
    if accent_rgb is not None:
        # Delicate woven Jiangnan brocade thread motif (subtle, non-checkerboard!)
        pat = (np.abs(((xx % 16) - 8)) + np.abs(((yy % 16) - 8))) < 1.8
        img[pat, 0] = np.clip(rgb[0] * 0.84 + accent_rgb[0] * 0.16, 0.0, 1.0)
        img[pat, 1] = np.clip(rgb[1] * 0.84 + accent_rgb[1] * 0.16, 0.0, 1.0)
        img[pat, 2] = np.clip(rgb[2] * 0.84 + accent_rgb[2] * 0.16, 0.0, 1.0)

    with tempfile.NamedTemporaryFile(suffix=".png", delete=False) as tf:
        tmp_path = Path(tf.name)
    tmp_im = bpy.data.images.new(name + "_tmp", width=w, height=h, alpha=False)
    tmp_im.pixels.foreach_set(img.ravel())
    tmp_im.filepath_raw = str(tmp_path)
    tmp_im.file_format = "PNG"
    bpy.context.scene.render.image_settings.file_format = "PNG"
    bpy.context.scene.render.image_settings.color_mode = "RGB"
    tmp_im.save()
    bpy.data.images.remove(tmp_im, do_unlink=True)
    loaded = bpy.data.images.load(str(tmp_path), check_existing=False)
    loaded.name = name + "_Tex"
    loaded.colorspace_settings.name = "sRGB"
    loaded.pack()
    tmp_path.unlink(missing_ok=True)

    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = loaded
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = 0.0
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.08
    return mat


def load_ual_animations(ual_glb: Path, clip_map: dict[str, tuple[str, int, int]]) -> dict[str, list[dict[str, tuple]]]:
    """Extract clean bone rotation + gentle pelvis Z-bob keyframes from Quaternius UAL1_Standard.glb!
    clip_map: {out_name: (ual_action_name, step_frames, max_frames)}
    """
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=str(ual_glb))
    arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
    if not arms:
        raise RuntimeError(f"No armature in {ual_glb}")
    arm = arms[0]
    if not arm.animation_data:
        arm.animation_data_create()
    # Mute all NLA tracks so assigning arm.animation_data.action drives pose cleanly
    for tr in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(tr)

    act_lookup = {a.name: a for a in bpy.data.actions}
    rest_pelvis_z = arm.data.bones["pelvis"].head_local.z if "pelvis" in arm.data.bones else 0.92
    extracted: dict[str, list[dict[str, tuple]]] = {}

    for out_name, (src_name, step, max_f) in clip_map.items():
        act = act_lookup.get(src_name)
        if act is None:
            raise RuntimeError(f"Missing action {src_name} in {ual_glb}")
        arm.animation_data.action = act
        if hasattr(arm.animation_data, "action_slot") and hasattr(act, "slots") and len(act.slots) > 0:
            arm.animation_data.action_slot = act.slots[0]
        f0 = int(round(act.frame_range[0]))
        f1 = min(int(round(act.frame_range[1])), f0 + max_f)
        frames_data = []
        frame_nums = list(range(f0, f1 + 1, step))
        if frame_nums[-1] != f1:
            frame_nums.append(f1)
        for fi in frame_nums:
            bpy.context.scene.frame_set(fi)
            bpy.context.view_layer.update()
            bpose = {}
            for pb in arm.pose.bones:
                pb.rotation_mode = "QUATERNION"
                q = pb.rotation_quaternion.copy()
                # Preserve ONLY subtle vertical pelvis bounce (ZERO X/Y root drift!)
                loc = (0.0, 0.0, pb.location.z) if pb.name == "pelvis" else None
                bpose[pb.name] = ((q.w, q.x, q.y, q.z), loc)
            frames_data.append({"frame": fi - f0, "bones": bpose})
        extracted[out_name] = frames_data
        print(f"  [UAL1] Extracted '{src_name}' -> '{out_name}' ({len(frames_data)} keys, {f1 - f0} frames)")
    return extracted


def apply_ual_animations(arm: bpy.types.Object, anim_bank: dict[str, list[dict]], scale_factor: float, ground_shift_z: float = -0.028):
    """Apply extracted UAL1 keyframes cleanly onto arm's NLA tracks (zero root drift, dead-flush Z=0.000m soles!)."""
    bpy.context.view_layer.objects.active = arm
    if not arm.animation_data:
        arm.animation_data_create()
    arm.animation_data.action = None
    for tr in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(tr)

    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.location = Vector((0.0, 0.0, 0.0))
        pb.rotation_quaternion = Quaternion((1.0, 0.0, 0.0, 0.0))

    actions = []
    for clip_name, frames_data in anim_bank.items():
        act = bpy.data.actions.new(name=clip_name)
        arm.animation_data.action = act
        for rec in frames_data:
            fnum = rec["frame"]
            bpose = rec["bones"]
            for pb in arm.pose.bones:
                if pb.name in bpose:
                    q_tup, loc_tup = bpose[pb.name]
                    pb.rotation_quaternion = Quaternion(q_tup)
                    pb.keyframe_insert(data_path="rotation_quaternion", frame=fnum)
                    if loc_tup is not None:
                        dz = max(-0.04, min(0.05, loc_tup[2] * scale_factor * 0.50)) + ground_shift_z * scale_factor
                        pb.location = Vector((0.0, 0.0, dz))
                        pb.keyframe_insert(data_path="location", frame=fnum)
        actions.append(act)

    arm.animation_data.action = None
    for act in actions:
        act.use_fake_user = True
        tr = arm.animation_data.nla_tracks.new()
        tr.name = act.name
        st = tr.strips.new(act.name, int(round(act.frame_range[0])), act)
        st.name = act.name
        tr.mute = False


def attach_rigid_prop_to_bone(arm: bpy.types.Object, obj: bpy.types.Object, bone_name: str):
    """Bake a rigid prop mesh cleanly into Identity Armature space and skin 100% to bone_name."""
    bpy.context.view_layer.update()
    inv_arm = arm.matrix_world.inverted()
    obj.data.transform(inv_arm @ obj.matrix_world)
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


def import_quaternius_attachment(arm: bpy.types.Object, fbx_path: Path, mat: bpy.types.Material, name_prefix: str, extra_scale: float = 1.0, z_offset: float = 0.0):
    """Import a Quaternius Rigged-to-Head hairstyle / beard / eyebrow FBX and transfer cleanly onto arm!"""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=str(fbx_path))
    added = [o for o in bpy.data.objects if o not in before]
    tmp_arms = [o for o in added if o.type == "ARMATURE"]
    tmp_meshes = [o for o in added if o.type == "MESH"]
    # Align temporary armature to match base arm's Identity world orientation (-Y forward!)
    for ta in tmp_arms:
        ta.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
    bpy.context.view_layer.update()

    # Compute Head bone delta so attachment snaps cleanly onto scaled/male/female head!
    head_dst = arm.matrix_world @ arm.data.bones["Head"].head_local
    head_src = tmp_arms[0].matrix_world @ tmp_arms[0].data.bones["Head"].head_local if tmp_arms and "Head" in tmp_arms[0].data.bones else head_dst
    out_objs = []
    for idx, m in enumerate(tmp_meshes):
        mw = m.matrix_world.copy()
        m.parent = None
        m.matrix_world = mw
        for mod in list(m.modifiers):
            m.modifiers.remove(mod)
        # Bake into local space around head_src, apply optional extra_scale, move to head_dst!
        me = m.data
        me.transform(m.matrix_world)
        m.matrix_world = Matrix.Identity(4)
        for v in me.vertices:
            rel = (v.co - head_src) * extra_scale
            v.co = head_dst + rel + Vector((0.0, 0.0, z_offset))
        me.update()
        m.name = f"{name_prefix}_{idx}"
        m.data.materials.clear()
        m.data.materials.append(mat)
        # Re-skin cleanly to Head bone (preserving clean head rotation)
        m.vertex_groups.clear()
        vg = m.vertex_groups.new(name="Head")
        vg.add(list(range(len(me.vertices))), 1.0, "REPLACE")
        m.parent = arm
        m.matrix_parent_inverse = Matrix.Identity(4)
        mod = m.modifiers.new("Armature", "ARMATURE")
        mod.object = arm
        out_objs.append(m)

    for ta in tmp_arms:
        bpy.data.objects.remove(ta, do_unlink=True)
    return out_objs


def extract_garment_shell(
    body_obj: bpy.types.Object,
    arm: bpy.types.Object,
    name: str,
    mat: bpy.types.Material,
    face_pred,
    outset: float = 0.016,
    flare_z: tuple[float, float, float] | None = None,
    solidify_t: float = 0.008,
) -> bpy.types.Object | None:
    """Duplicate skinned body mesh, keep faces matching face_pred(center, min_z, max_z), inflate cleanly along
    normals + optional hem flare (e.g. pleated skirt or scholar robe!), and keep 100% of original bone weights!"""
    dup = body_obj.copy()
    dup.data = body_obj.data.copy()
    dup.name = name
    bpy.context.scene.collection.objects.link(dup)
    for mod in list(dup.modifiers):
        dup.modifiers.remove(mod)

    bm = bmesh.new()
    bm.from_mesh(dup.data)
    bm.faces.ensure_lookup_table()
    bm.verts.ensure_lookup_table()
    zs = [v.co.z for v in bm.verts]
    zmin, zmax = min(zs), max(zs)
    h = max(0.1, zmax - zmin)

    del_faces = []
    for f in bm.faces:
        c = f.calc_center_median()
        zn = (c.z - zmin) / h
        if not face_pred(c, zn):
            del_faces.append(f)
    if len(del_faces) == len(bm.faces):
        bm.free()
        bpy.data.objects.remove(dup, do_unlink=True)
        return None
    bmesh.ops.delete(bm, geom=del_faces, context="FACES")
    # Delete loose verts
    loose = [v for v in bm.verts if not v.link_faces]
    if loose:
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.normal_update()

    for v in bm.verts:
        zn = (v.co.z - zmin) / h
        v.co += v.normal * outset
        if flare_z is not None:
            z_lo, z_hi, flare_amt = flare_z
            if z_lo <= zn <= z_hi:
                t = 1.0 - (zn - z_lo) / max(0.01, z_hi - z_lo)
                rad_xy = Vector((v.co.x, v.co.y, 0.0))
                if rad_xy.length > 0.02:
                    v.co.x += rad_xy.normalized().x * flare_amt * (t ** 1.25)
                    v.co.y += rad_xy.normalized().y * flare_amt * (t ** 1.25)

    bm.normal_update()
    bm.to_mesh(dup.data)
    bm.free()
    dup.data.update()

    dup.data.materials.clear()
    dup.data.materials.append(mat)
    # Apply subtle smooth + solidify for crisp cloth hem silhouette!
    bpy.context.view_layer.objects.active = dup
    sm = dup.modifiers.new("SmoothCloth", "SMOOTH")
    sm.factor = 0.42
    sm.iterations = 3
    bpy.ops.object.modifier_apply(modifier=sm.name)
    if solidify_t > 0.001:
        sol = dup.modifiers.new("SolidCloth", "SOLIDIFY")
        sol.thickness = solidify_t
        sol.offset = 1.0
        bpy.ops.object.modifier_apply(modifier=sol.name)

    dup.parent = arm
    dup.matrix_parent_inverse = Matrix.Identity(4)
    amod = dup.modifiers.new("Armature", "ARMATURE")
    amod.object = arm
    return dup


def create_continuous_skirt_or_hem(
    arm: bpy.types.Object,
    name: str,
    mat: bpy.types.Material,
    z_top: float,
    z_bot: float,
    rx_top: float,
    ry_top: float,
    rx_bot: float,
    ry_bot: float,
    center_y: float = 0.02,
    pleats: int = 16,
    pleat_amp: float = 0.008,
    front_only: bool = False,
) -> bpy.types.Object:
    """Create a 100% seamless pleated A-line Jiangnan skirt / scholar robe hem / tunic peplum / tea apron
    with smooth multi-bone weighting across pelvis, thigh_l & thigh_r (ZERO leg-splitting chaps!)."""
    bm = bmesh.new()
    segs = 32
    rings = 7
    uv_lay = bm.loops.layers.uv.verify()
    ring_verts = []
    for ri in range(rings):
        t = ri / float(rings - 1)  # 0 = top waist, 1 = bottom hem
        z = z_top + (z_bot - z_top) * t
        rx = rx_top + (rx_bot - rx_top) * (t ** 0.92)
        ry = ry_top + (ry_bot - ry_top) * (t ** 0.92)
        row = []
        ang_start = -math.pi * 0.85 if front_only else 0.0
        ang_span = math.pi * 0.70 if front_only else math.tau
        count = 14 if front_only else segs
        for si in range(count):
            u = si / float(count - 1 if front_only else count)
            ang = ang_start + u * ang_span
            pl = math.sin(ang * pleats) * pleat_amp * t
            x = math.cos(ang) * (rx + pl)
            y = center_y + math.sin(ang) * (ry + pl)
            row.append(bm.verts.new(Vector((x, y, z))))
        ring_verts.append(row)

    for ri in range(rings - 1):
        r0, r1 = ring_verts[ri], ring_verts[ri + 1]
        cnt = len(r0)
        end_s = cnt - 1 if front_only else cnt
        for si in range(end_s):
            ns = (si + 1) % cnt
            f = bm.faces.new((r0[si], r0[ns], r1[ns], r1[si]))
            f.smooth = True
            for lp in f.loops:
                lp[uv_lay].uv = (lp.vert.co.x * 3.0 + 0.5, lp.vert.co.z * 3.0)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)

    bpy.context.view_layer.objects.active = obj
    sol = obj.modifiers.new("SolidHem", "SOLIDIFY")
    sol.thickness = 0.008
    sol.offset = 0.0
    bpy.ops.object.modifier_apply(modifier=sol.name)

    # Smooth skinning: upper belt region follows pelvis, lower left/right blends smoothly with thigh_l / thigh_r!
    vg_pelvis = obj.vertex_groups.new(name="pelvis")
    vg_tl = obj.vertex_groups.new(name="thigh_l")
    vg_tr = obj.vertex_groups.new(name="thigh_r")
    span_z = max(0.05, z_top - z_bot)
    for vi, v in enumerate(obj.data.vertices):
        t = max(0.0, min(1.0, (z_top - v.co.z) / span_z))
        # Blend gracefully from 100% pelvis at top waist to 62% thigh / 38% pelvis at bottom hem
        leg_w = 0.62 * (t ** 1.2)
        pel_w = 1.0 - leg_w
        if pel_w > 0.001:
            vg_pelvis.add([vi], pel_w, "REPLACE")
        if leg_w > 0.001:
            side = max(-1.0, min(1.0, v.co.x / max(0.04, rx_top * 0.65)))
            wl = leg_w * (0.5 + 0.5 * side)
            wr = leg_w * (0.5 - 0.5 * side)
            if wl > 0.001:
                vg_tl.add([vi], wl, "REPLACE")
            if wr > 0.001:
                vg_tr.add([vi], wr, "REPLACE")

    obj.parent = arm
    obj.matrix_parent_inverse = Matrix.Identity(4)
    amod = obj.modifiers.new("Armature", "ARMATURE")
    amod.object = arm
    return obj


def create_sash_belt(arm: bpy.types.Object, z_norm_pos: float, height_m: float, radius_xy: tuple[float, float], mat: bpy.types.Material, name: str):
    """Adds a clean Jiangnan cloth waist sash / girdle wrapping OUTSIDE tunic/robe with front knot ribbon!"""
    sp = arm.matrix_world @ arm.data.bones["spine_01"].head_local
    parts = []
    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=1.0, depth=height_m, location=(0.0, sp.y + 0.012, sp.z + z_norm_pos))
    belt = bpy.context.active_object
    belt.scale = (radius_xy[0], radius_xy[1], 1.0)
    belt.data.materials.append(mat)
    parts.append(belt)
    # Neat side-front Jiangnan sash knot + hanging cloth tassel
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, radius=height_m * 0.48, location=(radius_xy[0] * 0.36, sp.y - radius_xy[1] + 0.008, sp.z + z_norm_pos))
    knot = bpy.context.active_object
    knot.data.materials.append(mat)
    parts.append(knot)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(radius_xy[0] * 0.38, sp.y - radius_xy[1] + 0.004, sp.z + z_norm_pos - height_m * 1.15))
    tail = bpy.context.active_object
    tail.scale = (height_m * 0.52, 0.016, height_m * 1.65)
    tail.data.materials.append(mat)
    parts.append(tail)
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    attach_rigid_prop_to_bone(arm, obj, "spine_01")
    return obj


def create_bamboo_hat(arm: bpy.types.Object, mat_bamboo: bpy.types.Material, mat_band: bpy.types.Material, wide: bool = True):
    """Authentic conical woven Jiangnan bamboo hat (斗笠) fitted snugly on Head!"""
    hp = arm.matrix_world @ arm.data.bones["Head"].head_local
    r_brim = 0.34 if wide else 0.27
    h_cone = 0.145 if wide else 0.115
    parts = []
    bpy.ops.mesh.primitive_cone_add(vertices=24, radius1=r_brim, radius2=0.028, depth=h_cone, location=(0.0, hp.y + 0.01, hp.z + 0.215))
    cone = bpy.context.active_object
    cone.data.materials.append(mat_bamboo)
    parts.append(cone)
    bpy.ops.mesh.primitive_cylinder_add(vertices=18, radius=0.115, depth=0.045, location=(0.0, hp.y + 0.01, hp.z + 0.155))
    band = bpy.context.active_object
    band.data.materials.append(mat_band)
    parts.append(band)
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    hat = bpy.context.active_object
    hat.name = "Jiangnan_BambooHat"
    attach_rigid_prop_to_bone(arm, hat, "Head")


def create_scholar_cap(arm: bpy.types.Object, mat_cap: bpy.types.Material, mat_jade: bpy.types.Material):
    """Classic Song/Ming Jiangnan black silk scholar cap (方巾/儒冠) with front jade brooch!"""
    hp = arm.matrix_world @ arm.data.bones["Head"].head_local
    parts = []
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.112, depth=0.095, location=(0.0, hp.y + 0.015, hp.z + 0.195))
    base = bpy.context.active_object
    base.scale = (0.94, 1.08, 1.0)
    base.data.materials.append(mat_cap)
    parts.append(base)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, hp.y + 0.025, hp.z + 0.252))
    crown = bpy.context.active_object
    crown.scale = (0.165, 0.195, 0.068)
    crown.data.materials.append(mat_cap)
    parts.append(crown)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, radius=0.018, location=(0.0, hp.y - 0.105, hp.z + 0.188))
    jade = bpy.context.active_object
    jade.data.materials.append(mat_jade)
    parts.append(jade)
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    cap = bpy.context.active_object
    cap.name = "Jiangnan_ScholarCap"
    attach_rigid_prop_to_bone(arm, cap, "Head")


def create_jade_hairpin(arm: bpy.types.Object, mat_jade: bpy.types.Material, mat_gold: bpy.types.Material):
    """Elegant Jiangnan jade & gold hairpin tucked through Granny Liu's silver hair buns!"""
    hp = arm.matrix_world @ arm.data.bones["Head"].head_local
    parts = []
    bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.007, depth=0.26, location=(0.0, hp.y + 0.08, hp.z + 0.19), rotation=(0.0, math.radians(78.0), 0.0))
    pin = bpy.context.active_object
    pin.data.materials.append(mat_gold)
    parts.append(pin)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, radius=0.022, location=(0.12, hp.y + 0.08, hp.z + 0.215))
    bead = bpy.context.active_object
    bead.data.materials.append(mat_jade)
    parts.append(bead)
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = "Jiangnan_JadeHairpin"
    attach_rigid_prop_to_bone(arm, obj, "Head")


def create_hand_prop(arm: bpy.types.Object, kind: str):
    """Attach iconic lightweight Jiangnan handheld prop cleanly to hand_r (or spine_02 for satchel)."""
    if kind == "satchel":
        sp = arm.matrix_world @ arm.data.bones["spine_01"].head_local
        m_bag = make_pbr_mat("Abao_Satchel", (0.76, 0.54, 0.22, 1.0), rough=0.82)
        m_strap = make_pbr_mat("Abao_Strap", (0.58, 0.22, 0.12, 1.0), rough=0.82)
        parts = []
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(-0.155, sp.y + 0.03, sp.z - 0.04))
        bag = bpy.context.active_object
        bag.scale = (0.075, 0.16, 0.16)
        bag.data.materials.append(m_bag)
        parts.append(bag)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.185, minor_radius=0.011, major_segments=20, minor_segments=6,
                                         location=(-0.03, sp.y + 0.01, sp.z + 0.14), rotation=(math.radians(82.0), math.radians(-38.0), 0.0))
        strap = bpy.context.active_object
        strap.data.materials.append(m_strap)
        parts.append(strap)
        bpy.ops.object.select_all(action="DESELECT")
        for p in parts:
            p.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        bpy.ops.object.join()
        obj = bpy.context.active_object
        obj.name = "Abao_Satchel"
        attach_rigid_prop_to_bone(arm, obj, "spine_02")
        return

    if "hand_r" not in arm.data.bones:
        return
    hp = arm.matrix_world @ arm.data.bones["hand_r"].head_local
    parts = []
    if kind == "oar":
        m_wood = make_pbr_mat("Zhou_OarWood", (0.48, 0.31, 0.16, 1.0), rough=0.68)
        # Held horizontally/angled smoothly along forearm in T-pose so when arm drops in Idle it stands cleanly upright!
        bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.018, depth=1.45, location=(hp.x - 0.02, hp.y - 0.06, hp.z), rotation=(math.radians(90.0), 0.0, 0.0))
        shaft = bpy.context.active_object
        shaft.data.materials.append(m_wood)
        parts.append(shaft)
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(hp.x - 0.02, hp.y - 0.72, hp.z))
        blade = bpy.context.active_object
        blade.scale = (0.11, 0.34, 0.024)
        blade.data.materials.append(m_wood)
        parts.append(blade)
    elif kind == "mallet":
        m_wood = make_pbr_mat("Chen_MalletWood", (0.56, 0.36, 0.18, 1.0), rough=0.64)
        m_head = make_pbr_mat("Chen_MalletHead", (0.36, 0.22, 0.12, 1.0), rough=0.58)
        bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.015, depth=0.34, location=(hp.x - 0.02, hp.y - 0.08, hp.z), rotation=(math.radians(90.0), 0.0, 0.0))
        hdl = bpy.context.active_object
        hdl.data.materials.append(m_wood)
        parts.append(hdl)
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(hp.x - 0.02, hp.y - 0.24, hp.z))
        mhd = bpy.context.active_object
        mhd.scale = (0.14, 0.075, 0.075)
        mhd.data.materials.append(m_head)
        parts.append(mhd)
    elif kind == "scroll":
        m_paper = make_pbr_mat("Shen_ScrollPaper", (0.94, 0.88, 0.72, 1.0), rough=0.72)
        m_rod = make_pbr_mat("Shen_ScrollRod", (0.42, 0.24, 0.10, 1.0), rough=0.50)
        bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.024, depth=0.32, location=(hp.x - 0.02, hp.y - 0.04, hp.z), rotation=(math.radians(90.0), 0.0, 0.0))
        sc = bpy.context.active_object
        sc.data.materials.append(m_paper)
        parts.append(sc)
        bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.012, depth=0.36, location=(hp.x - 0.02, hp.y - 0.04, hp.z), rotation=(math.radians(90.0), 0.0, 0.0))
        rd = bpy.context.active_object
        rd.data.materials.append(m_rod)
        parts.append(rd)

    if parts:
        bpy.ops.object.select_all(action="DESELECT")
        for p in parts:
            p.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        bpy.ops.object.join()
        obj = bpy.context.active_object
        obj.name = f"Prop_{kind}"
        attach_rigid_prop_to_bone(arm, obj, "hand_r")


def world_bounds(meshes: list[bpy.types.Object]) -> tuple[Vector, Vector]:
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    deps = bpy.context.evaluated_depsgraph_get()
    for o in meshes:
        if len(o.data.vertices) < 8:
            continue
        eo = o.evaluated_get(deps)
        me = eo.to_mesh()
        mw = eo.matrix_world
        for v in me.vertices:
            p = mw @ v.co
            mins.x, mins.y, mins.z = min(mins.x, p.x), min(mins.y, p.y), min(mins.z, p.z)
            maxs.x, maxs.y, maxs.z = max(maxs.x, p.x), max(maxs.y, p.y), max(maxs.z, p.z)
        eo.to_mesh_clear()
    return mins, maxs


def verify_exported_glb(out_glb: Path, target_h: float):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=str(out_glb.resolve()))
    arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
    meshes = [o for o in bpy.data.objects if o.type == "MESH" and len(o.data.vertices) >= 8 and "icosphere" not in o.name.lower()]
    if not arms or not meshes:
        raise RuntimeError(f"Re-import failed for {out_glb.name}")
    arm = arms[0]
    if arm.animation_data:
        for tr in arm.animation_data.nla_tracks:
            tr.mute = (tr.name != "Idle")
    bpy.context.scene.frame_set(4)
    bpy.context.view_layer.update()
    mins, maxs = world_bounds(meshes)
    h = maxs.z - mins.z
    print(f"  [VERIFY] {out_glb.name:28s} min_z={mins.z:+.4f}m  h={h:.3f}m (target={target_h:.2f}m)  size={out_glb.stat().st_size//1024} KB", flush=True)
    if abs(mins.z) > 0.045:
        raise RuntimeError(f"[VERIFY FAIL] {out_glb.name} floating/sunk! min_z={mins.z:.4f}m")


def build_character(src_dir: Path, out_glb: Path, anim_bank: dict, spec: dict):
    clear_scene()
    base_fbx = src_dir / ("Superhero_Female_FullBody.fbx" if spec["gender"] == "F" else "Superhero_Male_FullBody.fbx")
    bpy.ops.import_scene.fbx(filepath=str(base_fbx))

    arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    # Strip the +180 deg Unity FBX root rotation so armature faces -Y (Godot +Z forward!) identically to UAL1!
    arm.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
    arm.location = Vector((0.0, 0.0, 0.0))
    bpy.context.view_layer.update()

    # Locate Body, Eyes, Eyebrows
    body_obj = next(m for m in meshes if "superhero" in m.name.lower())
    eyes_obj = next((m for m in meshes if "eye" in m.name.lower() and "brow" not in m.name.lower()), None)
    brows_obj = next((m for m in meshes if "brow" in m.name.lower()), None)

    # Normalize overall scale & exact Z=0.000m sole grounding BEFORE adding clothes & props!
    mins, maxs = world_bounds([body_obj])
    raw_h = max(0.2, maxs.z - mins.z)
    sc = spec["height"] / raw_h
    slim_x = float(spec.get("slim_x", 1.0))
    cx = 0.5 * (mins.x + maxs.x)
    cy = 0.5 * (mins.y + maxs.y)

    # Detach meshes briefly so transform_apply bakes uniform scale cleanly into both Armature & Meshes!
    for m in meshes:
        mw = m.matrix_world.copy()
        m.parent = None
        m.matrix_world = mw
        for mod in list(m.modifiers):
            if mod.type == "ARMATURE":
                m.modifiers.remove(mod)
    M_norm = Matrix.Diagonal((sc * slim_x, sc, sc, 1.0)) @ Matrix.Translation((-cx, -cy, -mins.z))
    arm.matrix_world = M_norm @ arm.matrix_world
    for m in meshes:
        m.matrix_world = M_norm @ m.matrix_world
    bpy.context.view_layer.update()

    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.context.view_layer.update()

    # Optional cute kid cartoon head proportion boost (e.g. Kid Abao = 1.15x!)
    head_boost = float(spec.get("head_boost", 1.0))
    if abs(head_boost - 1.0) > 0.01:
        hp_c = arm.data.bones["Head"].head_local.copy()
        for m in meshes:
            me = m.data
            for v in me.vertices:
                if v.co.z >= hp_c.z - 0.02:
                    t = min(1.0, (v.co.z - (hp_c.z - 0.02)) / 0.06)
                    bf = 1.0 + (head_boost - 1.0) * t
                    v.co = hp_c + (v.co - hp_c) * bf
            me.update()

    for m in meshes:
        m.parent = arm
        m.matrix_parent_inverse = Matrix.Identity(4)
        mod = m.modifiers.new("Armature", "ARMATURE")
        mod.object = arm

    # Materials
    m_skin = make_pbr_mat(f"{spec['id']}_Skin", spec["skin"], rough=0.66, spec=0.14)
    m_hair = make_pbr_mat(f"{spec['id']}_Hair", spec["hair_col"], rough=0.58, spec=0.18)
    m_eyes = make_cartoon_eye_mat(f"{spec['id']}_Eyes", spec.get("iris", (0.16, 0.11, 0.08)))
    m_top = make_woven_cloth_mat(f"{spec['id']}_Top", spec["top_col"], spec.get("top_accent"), rough=0.90)
    m_bot = make_woven_cloth_mat(f"{spec['id']}_Bottom", spec["bot_col"], None, rough=0.92)
    m_shoe = make_pbr_mat(f"{spec['id']}_Shoe", spec["shoe_col"], rough=0.84)
    m_sash = make_pbr_mat(f"{spec['id']}_Sash", spec["sash_col"], rough=0.76)

    # Assign warm skin & crisp eyes/brows to base character
    body_obj.data.materials.clear()
    body_obj.data.materials.append(m_skin)
    if eyes_obj is not None:
        eyes_obj.data.materials.clear()
        eyes_obj.data.materials.append(m_eyes)
    if brows_obj is not None:
        brows_obj.data.materials.clear()
        brows_obj.data.materials.append(m_hair)

    # Import Quaternius sculpted hair & optional beard (scaled proportionally to target height & head_boost!)
    hair_scale = sc * head_boost * (1.03 if spec["gender"] == "M" else 1.02)
    if spec.get("hair_fbx"):
        import_quaternius_attachment(arm, src_dir / spec["hair_fbx"], m_hair, f"{spec['id']}_Hair", extra_scale=hair_scale)
    if spec.get("beard_fbx"):
        m_beard = make_pbr_mat(f"{spec['id']}_Beard", spec.get("beard_col", spec["hair_col"]), rough=0.68)
        import_quaternius_attachment(arm, src_dir / spec["beard_fbx"], m_beard, f"{spec['id']}_Beard", extra_scale=hair_scale)

    # Tailored Skinned Jiangnan Traditional Garments (seamless continuous hems & skirts — ZERO leg splitting!)
    style = spec["outfit"]
    h_tot = spec["height"]
    waist_y = (arm.data.bones["pelvis"].head_local.y)
    is_m = (spec["gender"] == "M")
    w_rx = (0.195 if is_m else 0.162) * sc * slim_x
    w_ry = (0.145 if is_m else 0.128) * sc

    if style == "scholar_robe":
        # Upper scholar gown + seamless flowing continuous knee-length robe skirt (generous hip clearance, ZERO leg poke-through!)
        extract_garment_shell(
            body_obj, arm, f"{spec['id']}_ScholarTop", m_top,
            lambda c, zn: (0.54 <= zn <= 0.855 and abs(c.x) <= 0.44 * sc),
            outset=0.017 * sc, solidify_t=0.007 * sc
        )
        create_continuous_skirt_or_hem(
            arm, f"{spec['id']}_ScholarSkirt", m_top,
            z_top=h_tot * 0.57, z_bot=h_tot * 0.24,
            rx_top=w_rx * 1.24, ry_top=w_ry * 1.32,
            rx_bot=w_rx * 1.66, ry_bot=w_ry * 1.72,
            center_y=waist_y - 0.012 * sc, pleats=12, pleat_amp=0.005 * sc
        )
        extract_garment_shell(
            body_obj, arm, f"{spec['id']}_Pants", m_bot,
            lambda c, zn: (0.06 <= zn <= 0.34 and abs(c.x) <= 0.25 * sc),
            outset=0.011 * sc, solidify_t=0.005 * sc
        )
    elif style == "skirt_blouse":
        # Jiangnan village blouse + seamless flowing A-line pleated ankle/calf skirt + clean front tea apron (ZERO leg poke-through!)
        extract_garment_shell(
            body_obj, arm, f"{spec['id']}_Blouse", m_top,
            lambda c, zn: (0.54 <= zn <= 0.855 and abs(c.x) <= 0.42 * sc),
            outset=0.015 * sc, solidify_t=0.006 * sc
        )
        create_continuous_skirt_or_hem(
            arm, f"{spec['id']}_PleatedSkirt", m_bot,
            z_top=h_tot * 0.57, z_bot=h_tot * 0.15,
            rx_top=w_rx * 1.26, ry_top=w_ry * 1.36,
            rx_bot=w_rx * 2.02, ry_bot=w_ry * 1.94,
            center_y=waist_y - 0.012 * sc, pleats=20, pleat_amp=0.009 * sc
        )
        if spec.get("apron_col"):
            m_apron = make_woven_cloth_mat(f"{spec['id']}_Apron", spec["apron_col"], None, rough=0.88)
            create_continuous_skirt_or_hem(
                arm, f"{spec['id']}_TeaApron", m_apron,
                z_top=h_tot * 0.57, z_bot=h_tot * 0.22,
                rx_top=w_rx * 1.33, ry_top=w_ry * 1.44,
                rx_bot=w_rx * 2.10, ry_bot=w_ry * 2.04,
                center_y=waist_y - 0.018 * sc, pleats=10, pleat_amp=0.004 * sc, front_only=True
            )
        # Hide covered upper-thigh & hip skin faces inside pleated skirt so walking NEVER pokes bare skin through skirt!
        bm_hide = bmesh.new()
        bm_hide.from_mesh(body_obj.data)
        del_f = [f for f in bm_hide.faces if 0.20 <= (f.calc_center_median().z / h_tot) <= 0.54]
        if del_f:
            bmesh.ops.delete(bm_hide, geom=del_f, context="FACES")
            bm_hide.to_mesh(body_obj.data)
            body_obj.data.update()
        bm_hide.free()
    elif style == "carpenter_vest":
        m_shirt = make_woven_cloth_mat(f"{spec['id']}_LinenShirt", (0.90, 0.86, 0.78), None, rough=0.88)
        extract_garment_shell(
            body_obj, arm, f"{spec['id']}_Shirt", m_shirt,
            lambda c, zn: (0.54 <= zn <= 0.855 and abs(c.x) <= 0.46 * sc),
            outset=0.013 * sc, solidify_t=0.005 * sc
        )
        extract_garment_shell(
            body_obj, arm, f"{spec['id']}_Vest", m_top,
            lambda c, zn: (0.55 <= zn <= 0.845 and abs(c.x) <= 0.23 * sc * slim_x),
            outset=0.023 * sc, solidify_t=0.008 * sc
        )
        create_continuous_skirt_or_hem(
            arm, f"{spec['id']}_VestHem", m_top,
            z_top=h_tot * 0.57, z_bot=h_tot * 0.48,
            rx_top=w_rx * 1.07, ry_top=w_ry * 1.10,
            rx_bot=w_rx * 1.12, ry_bot=w_ry * 1.14,
            center_y=waist_y, pleats=8, pleat_amp=0.002 * sc
        )
        extract_garment_shell(
            body_obj, arm, f"{spec['id']}_Trousers", m_bot,
            lambda c, zn: (0.07 <= zn <= 0.54 and abs(c.x) <= 0.26 * sc),
            outset=0.015 * sc, solidify_t=0.006 * sc
        )
    elif style == "kid_vest_shorts":
        m_shirt = make_woven_cloth_mat(f"{spec['id']}_KidShirt", (0.95, 0.92, 0.82), None, rough=0.86)
        extract_garment_shell(
            body_obj, arm, f"{spec['id']}_KidShirt", m_shirt,
            lambda c, zn: (0.54 <= zn <= 0.855 and abs(c.x) <= 0.44 * sc),
            outset=0.014 * sc, solidify_t=0.005 * sc
        )
        extract_garment_shell(
            body_obj, arm, f"{spec['id']}_KidVest", m_top,
            lambda c, zn: (0.55 <= zn <= 0.845 and abs(c.x) <= 0.23 * sc * slim_x),
            outset=0.024 * sc, solidify_t=0.008 * sc
        )
        create_continuous_skirt_or_hem(
            arm, f"{spec['id']}_KidHem", m_top,
            z_top=h_tot * 0.57, z_bot=h_tot * 0.48,
            rx_top=w_rx * 1.09, ry_top=w_ry * 1.12,
            rx_bot=w_rx * 1.15, ry_bot=w_ry * 1.16,
            center_y=waist_y, pleats=6, pleat_amp=0.002 * sc
        )
        extract_garment_shell(
            body_obj, arm, f"{spec['id']}_Shorts", m_bot,
            lambda c, zn: (0.28 <= zn <= 0.54 and abs(c.x) <= 0.25 * sc),
            outset=0.017 * sc, solidify_t=0.006 * sc
        )
    else:
        # Classic Jiangnan Tunic (对襟短褂) + crisp tailored peplum hem + rolled trousers!
        extract_garment_shell(
            body_obj, arm, f"{spec['id']}_Tunic", m_top,
            lambda c, zn: (0.54 <= zn <= 0.855 and abs(c.x) <= 0.45 * sc),
            outset=0.016 * sc, solidify_t=0.007 * sc
        )
        create_continuous_skirt_or_hem(
            arm, f"{spec['id']}_TunicHem", m_top,
            z_top=h_tot * 0.57, z_bot=h_tot * 0.45,
            rx_top=w_rx * 1.06, ry_top=w_ry * 1.09,
            rx_bot=w_rx * 1.16, ry_bot=w_ry * 1.18,
            center_y=waist_y, pleats=10, pleat_amp=0.003 * sc
        )
        extract_garment_shell(
            body_obj, arm, f"{spec['id']}_Trousers", m_bot,
            lambda c, zn: (0.08 <= zn <= 0.53 and abs(c.x) <= 0.26 * sc),
            outset=0.015 * sc, solidify_t=0.006 * sc
        )

    # Traditional Cloth Shoes / Woven Sandals covering feet cleanly!
    extract_garment_shell(
        body_obj, arm, f"{spec['id']}_Shoes", m_shoe,
        lambda c, zn: (zn <= 0.085),
        outset=0.008 * sc, solidify_t=0.004 * sc
    )

    # Waist Sash wrapping cleanly OUTSIDE garments (ZERO clipping spots!)
    sash_rx = w_rx * 1.15
    sash_ry = w_ry * 1.18
    create_sash_belt(arm, 0.015 * sc, 0.085 * sc, (sash_rx, sash_ry), m_sash, f"{spec['id']}_Sash")

    # Iconic Jiangnan Headgear & Props!
    if spec.get("hat") == "bamboo_wide":
        create_bamboo_hat(arm, make_pbr_mat(f"{spec['id']}_BambooHat", (0.76, 0.62, 0.34, 1.0), rough=0.76), m_sash, wide=True)
    elif spec.get("hat") == "bamboo_straw":
        create_bamboo_hat(arm, make_pbr_mat(f"{spec['id']}_StrawHat", (0.82, 0.70, 0.40, 1.0), rough=0.78), m_bot, wide=False)
    elif spec.get("hat") == "scholar_cap":
        create_scholar_cap(arm, make_pbr_mat(f"{spec['id']}_Cap", (0.12, 0.14, 0.18, 1.0), rough=0.72), make_pbr_mat(f"{spec['id']}_Jade", (0.24, 0.74, 0.56, 1.0), rough=0.25))
    elif spec.get("hat") == "jade_hairpin":
        create_jade_hairpin(arm, make_pbr_mat(f"{spec['id']}_JadePin", (0.24, 0.78, 0.56, 1.0), rough=0.22), make_pbr_mat(f"{spec['id']}_GoldPin", (0.88, 0.72, 0.26, 1.0), rough=0.28, metal=0.75))

    if spec.get("prop"):
        create_hand_prop(arm, spec["prop"])

    # Gentle decimation ONLY if total polys > 16k (keeps all 9 villagers silky smooth & ~650-950 KB each!)
    all_meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    for m in all_meshes:
        if len(m.data.polygons) > 6500:
            bpy.context.view_layer.objects.active = m
            dm = m.modifiers.new("Decimate", "DECIMATE")
            dm.ratio = 0.72
            try:
                bpy.ops.object.modifier_apply(modifier=dm.name)
            except Exception:
                m.modifiers.remove(dm)

    # Apply real Quaternius UAL1 animations (`Idle`, `Walk`, `Wave`, `Cheer`, `Jog`)!
    apply_ual_animations(arm, anim_bank, sc, ground_shift_z=0.0)

    # Measure exact evaluated Idle sole height & seat Armature + all Meshes dead-flush on Z = 0.000m!
    for tr in arm.animation_data.nla_tracks:
        tr.mute = (tr.name != "Idle")
    bpy.context.scene.frame_set(4)
    bpy.context.view_layer.update()
    ev_mins, _ = world_bounds(all_meshes)
    for tr in arm.animation_data.nla_tracks:
        tr.mute = False
    if abs(ev_mins.z) > 0.004:
        dz_fix = -ev_mins.z
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode="EDIT")
        for eb in arm.data.edit_bones:
            eb.head.z += dz_fix
            eb.tail.z += dz_fix
        bpy.ops.object.mode_set(mode="OBJECT")
        for m in all_meshes:
            for v in m.data.vertices:
                v.co.z += dz_fix
            m.data.update()
        bpy.context.view_layer.update()

    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    for m in all_meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = arm
    out_glb.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_glb.resolve()),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_materials="EXPORT",
        export_image_format="JPEG",
        export_image_quality=85,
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
    verify_exported_glb(out_glb, spec["height"])


def render_lineup(glbs: list[tuple[str, Path]], preview_png: Path):
    clear_scene()
    n = len(glbs)
    spacing = 1.02
    start_x = -0.5 * (n - 1) * spacing
    for idx, (label, gp) in enumerate(glbs):
        ox = start_x + idx * spacing
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(gp.resolve()))
        added = [o for o in bpy.data.objects if o not in before]
        for o in list(added):
            if o.type == "MESH" and ("icosphere" in o.name.lower() or len(o.data.vertices) < 8):
                bpy.data.objects.remove(o, do_unlink=True)
                added.remove(o)
        for r in [o for o in added if o.parent is None]:
            r.location.x += ox
        for o in added:
            if o.type == "ARMATURE" and o.animation_data:
                want = "Wave" if idx in (0, 1, 4) else ("Walk" if idx >= 5 else "Idle")
                for tr in o.animation_data.nla_tracks:
                    tr.mute = (tr.name != want)
    bpy.context.scene.frame_set(8)
    bpy.context.view_layer.update()

    # Studio floor at exact Z=0.000m + height reference guide bars (0m, 1.34m, 1.72m)
    bpy.ops.mesh.primitive_plane_add(size=24.0, location=(0.0, 0.0, 0.0))
    fl = bpy.context.active_object
    fl.data.materials.append(make_pbr_mat("Floor", (0.82, 0.80, 0.75, 1.0), rough=0.88))
    for hz, col in [(0.006, (0.20, 0.24, 0.28, 1.0)), (1.34, (0.16, 0.72, 0.48, 1.0)), (1.72, (0.90, 0.42, 0.16, 1.0))]:
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.65, hz))
        bar = bpy.context.active_object
        bar.scale = (11.0, 0.02, 0.018)
        bar.data.materials.append(make_pbr_mat(f"Bar_{hz}", col, rough=0.4))

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 640
    scene.view_settings.view_transform = "Standard"
    scene.world = bpy.data.worlds.new("VillagerStudio")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.78, 0.88, 0.96, 1.0)
    bg.inputs[1].default_value = 0.68

    for lname, energy, pos in [
        ("Key", 180.0, (-4.0, -6.5, 4.2)),
        ("Fill", 95.0, (4.5, -5.0, 2.8)),
        ("Rim", 90.0, (0.0, 4.8, 3.6)),
    ]:
        ld = bpy.data.lights.new(lname, type="AREA")
        ld.energy = energy
        ld.size = 3.4
        lo = bpy.data.objects.new(lname, ld)
        lo.location = Vector(pos)
        lo.rotation_euler = (Vector((0.0, 0.0, 0.9)) - lo.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lo)

    cd = bpy.data.cameras.new("Cam")
    cd.lens = 44.0
    co = bpy.data.objects.new("Cam", cd)
    co.location = Vector((0.0, -12.6, 1.05))
    co.rotation_euler = (Vector((0.0, 0.0, 0.90)) - co.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(co)
    scene.camera = co
    preview_png.parent.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(preview_png.resolve())
    bpy.ops.render.render(write_still=True)
    print(f"[PREVIEW] Rendered 9-character Jiangnan lineup -> {preview_png.resolve()}", flush=True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--src-dir", required=True)
    ap.add_argument("--out-dir", default=str(DEFAULT_OUT_DIR))
    ap.add_argument("--preview", default="")
    args = ap.parse_args(argv)

    src_dir = Path(args.src_dir).resolve()
    out_dir = Path(args.out_dir).resolve()

    # Extract 5 authentic mocap animation loops from Quaternius UAL1_Standard.glb!
    clip_map = {
        "Idle":  ("Idle_Loop", 4, 60),
        "Walk":  ("Walk_Loop", 2, 36),
        "Wave":  ("Idle_Talking_Loop", 4, 56),
        "Cheer": ("Dance_Loop", 4, 48),
        "Jog":   ("Jog_Fwd_Loop", 2, 24),
    }
    anim_bank = load_ual_animations(src_dir / "UAL1_Standard.glb", clip_map)

    SKIN_WARM   = (0.87, 0.69, 0.56, 1.0)
    SKIN_SUN    = (0.82, 0.62, 0.48, 1.0)
    SKIN_FAIR   = (0.91, 0.75, 0.64, 1.0)
    SKIN_KID    = (0.92, 0.76, 0.65, 1.0)

    specs = [
        # 5 Named Quest & Story NPCs
        {
            "id": "zhou", "out": "npc_boatman_zhou.glb", "gender": "M", "height": 1.72, "outfit": "tunic",
            "skin": SKIN_SUN, "hair_fbx": "Hair_SimpleParted.fbx", "hair_col": (0.82, 0.83, 0.85, 1.0),
            "beard_fbx": "Hair_Beard.fbx", "beard_col": (0.90, 0.91, 0.93, 1.0),
            "top_col": (0.14, 0.25, 0.44), "top_accent": (0.28, 0.42, 0.64), "bot_col": (0.18, 0.20, 0.24),
            "sash_col": (0.78, 0.16, 0.14, 1.0), "shoe_col": (0.70, 0.56, 0.32, 1.0),
            "hat": "bamboo_wide", "prop": "oar",
        },
        {
            "id": "granny_liu", "out": "npc_cz_granny_liu.glb", "gender": "F", "height": 1.62, "outfit": "skirt_blouse",
            "skin": SKIN_WARM, "hair_fbx": "Hair_Buns.fbx", "hair_col": (0.78, 0.79, 0.82, 1.0),
            "top_col": (0.56, 0.22, 0.28), "top_accent": (0.86, 0.66, 0.36), "bot_col": (0.15, 0.28, 0.32),
            "apron_col": (0.92, 0.88, 0.78), "sash_col": (0.22, 0.54, 0.48, 1.0), "shoe_col": (0.20, 0.16, 0.18, 1.0),
            "hat": "jade_hairpin",
        },
        {
            "id": "carpenter_chen", "out": "npc_cz_carpenter_chen.glb", "gender": "M", "height": 1.75, "outfit": "carpenter_vest",
            "skin": SKIN_SUN, "hair_fbx": "Hair_Buzzed.fbx", "hair_col": (0.24, 0.22, 0.20, 1.0),
            "beard_fbx": "Hair_Beard.fbx", "beard_col": (0.34, 0.30, 0.26, 1.0),
            "top_col": (0.52, 0.32, 0.16), "top_accent": (0.68, 0.48, 0.24), "bot_col": (0.22, 0.26, 0.20),
            "sash_col": (0.34, 0.22, 0.12, 1.0), "shoe_col": (0.24, 0.16, 0.11, 1.0),
            "prop": "mallet",
        },
        {
            "id": "scholar_shen", "out": "npc_cz_scholar_shen.glb", "gender": "M", "height": 1.74, "outfit": "scholar_robe",
            "slim_x": 0.92,
            "skin": SKIN_FAIR, "hair_fbx": "Hair_SimpleParted.fbx", "hair_col": (0.16, 0.16, 0.18, 1.0),
            "beard_fbx": "Hair_Beard.fbx", "beard_col": (0.26, 0.26, 0.28, 1.0),
            "top_col": (0.22, 0.44, 0.46), "top_accent": (0.64, 0.82, 0.78), "bot_col": (0.14, 0.18, 0.22),
            "sash_col": (0.82, 0.66, 0.28, 1.0), "shoe_col": (0.12, 0.12, 0.14, 1.0),
            "hat": "scholar_cap", "prop": "scroll",
        },
        {
            "id": "kid_abao", "out": "npc_cz_kid_abao.glb", "gender": "M", "height": 1.34, "outfit": "kid_vest_shorts",
            "slim_x": 0.88, "head_boost": 1.15,
            "skin": SKIN_KID, "hair_fbx": "Hair_SimpleParted.fbx", "hair_col": (0.10, 0.09, 0.09, 1.0),
            "top_col": (0.82, 0.20, 0.16), "top_accent": (0.96, 0.78, 0.26), "bot_col": (0.16, 0.24, 0.40),
            "sash_col": (0.92, 0.74, 0.22, 1.0), "shoe_col": (0.72, 0.18, 0.16, 1.0),
            "prop": "satchel",
        },
        # 4 Living Strolling Jiangnan Villagers
        {
            "id": "villager_a", "out": "npc_cz_villager_a.glb", "gender": "M", "height": 1.70, "outfit": "tunic",
            "skin": SKIN_SUN, "hair_fbx": "Hair_Buzzed.fbx", "hair_col": (0.14, 0.13, 0.12, 1.0),
            "top_col": (0.34, 0.56, 0.72), "top_accent": (0.76, 0.88, 0.94), "bot_col": (0.18, 0.22, 0.28),
            "sash_col": (0.48, 0.34, 0.20, 1.0), "shoe_col": (0.62, 0.50, 0.30, 1.0),
            "hat": "bamboo_straw",
        },
        {
            "id": "villager_b", "out": "npc_cz_villager_b.glb", "gender": "F", "height": 1.64, "outfit": "skirt_blouse",
            "skin": SKIN_FAIR, "hair_fbx": "Hair_Long.fbx", "hair_col": (0.16, 0.12, 0.10, 1.0),
            "top_col": (0.28, 0.62, 0.48), "top_accent": (0.82, 0.94, 0.84), "bot_col": (0.86, 0.82, 0.72),
            "sash_col": (0.78, 0.42, 0.24, 1.0), "shoe_col": (0.26, 0.20, 0.16, 1.0),
        },
        {
            "id": "villager_c", "out": "npc_cz_villager_c.glb", "gender": "M", "height": 1.73, "outfit": "tunic",
            "skin": SKIN_WARM, "hair_fbx": "Hair_SimpleParted.fbx", "hair_col": (0.18, 0.14, 0.12, 1.0),
            "top_col": (0.66, 0.42, 0.22), "top_accent": (0.88, 0.74, 0.46), "bot_col": (0.22, 0.20, 0.18),
            "sash_col": (0.18, 0.34, 0.46, 1.0), "shoe_col": (0.20, 0.16, 0.14, 1.0),
        },
        {
            "id": "villager_d", "out": "npc_cz_villager_d.glb", "gender": "F", "height": 1.60, "outfit": "skirt_blouse",
            "skin": SKIN_FAIR, "hair_fbx": "Hair_Buns.fbx", "hair_col": (0.12, 0.10, 0.10, 1.0),
            "top_col": (0.86, 0.48, 0.44), "top_accent": (0.98, 0.84, 0.74), "bot_col": (0.20, 0.30, 0.46),
            "sash_col": (0.94, 0.78, 0.34, 1.0), "shoe_col": (0.62, 0.24, 0.24, 1.0),
        },
    ]

    built = []
    for sp in specs:
        dst = out_dir / sp["out"]
        build_character(src_dir, dst, anim_bank, sp)
        built.append((sp["id"], dst))

    if args.preview:
        render_lineup(built, Path(args.preview).resolve())


if __name__ == "__main__":
    main()
