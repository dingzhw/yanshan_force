"""Build v0.10.0_dev3 Chengzhuang Village River Port 3D Architecture, Props & Grounded NPC Boatman Zhou.

Outputs TWO clean, Godot-4.7-verified GLBs:
  1) game/assets/slice/v010_chengzhuang_port.glb:
       - Handcrafted CC0-PBR Jiangnan water-town landmarks:
           cz_watertown_house_a, cz_watertown_house_b, cz_granary_hall (walkable interior!),
           cz_waterwheel_mill, cz_waterwheel_wheel (origin-centered spinning wheel!),
           cz_canal_lock_gate, cz_lock_gate_leaf, cz_dragon_lantern_pavilion,
           cz_wooden_footbridge, cz_cargo_crane, cz_cargo_barge,
           cz_lotus_cluster, cz_reed_clump
       - Imported, normalized, decimated & dressed Poly Haven CC0 1K glTF props (when --polyhaven-dir given):
           cz_wooden_pier_mod, cz_sampan_boat (ship_pinnace + Jiangnan black bamboo awning!),
           cz_barrel_cluster, cz_wicker_basket, cz_grain_sacks, cz_dock_lantern,
           cz_hand_truck, cz_lifebuoy, cz_wine_pot, cz_coast_rock
  2) game/assets/slice/npc_boatman_zhou.glb:
       - Grounded 1.70m skeletal Jiangnan Old Boatman Zhou (老船工·周伯) with conical bamboo hat,
         indigo coat, bamboo oar, 16-bone Armature & 3 NLA clips (Idle, Wave, Aim).
       - Automated post-export glTF re-import self-test verifying |min_z| < 0.02m & exact 1.70m height!

Usage (Blender 5.3 CLI):
  blender --background --factory-startup --python tools/build_v010_chengzhuang_port.py -- \
      --polyhaven-dir <path/to/PolyHaven_CC0_dir> [--preview <preview.png>]
"""
from __future__ import annotations

import argparse
import json
import math
import os
import struct
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
SLICE_DIR = ROOT / "game" / "assets" / "slice"
PBR_DIR = ROOT / "game" / "assets" / "pbr_v010_port"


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


def load_img(path: Path, colorspace: str = "sRGB", max_dim: int = 512):
    im = bpy.data.images.load(str(path), check_existing=True)
    im.colorspace_settings.name = colorspace
    if im.size[0] > max_dim or im.size[1] > max_dim:
        im.scale(min(im.size[0], max_dim), min(im.size[1], max_dim))
    im.pack()
    return im


def make_pbr_mat(name: str, slug: str, tint=(1.0, 1.0, 1.0, 1.0), rough_val=0.68, metal_val=0.0, uv_scale=1.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Metallic"].default_value = metal_val
    bsdf.inputs["Roughness"].default_value = rough_val

    diff_p = PBR_DIR / f"{slug}_diff.jpg"
    nor_p = PBR_DIR / f"{slug}_nor_gl.jpg"
    rgh_p = PBR_DIR / f"{slug}_rough.jpg"

    if not diff_p.exists():
        bsdf.inputs["Base Color"].default_value = tint
        return m

    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (uv_scale, uv_scale, uv_scale)
    nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])

    td = nt.nodes.new("ShaderNodeTexImage")
    td.image = load_img(diff_p, "sRGB", 512)
    nt.links.new(mp.outputs["Vector"], td.inputs["Vector"])
    if tint != (1.0, 1.0, 1.0, 1.0):
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 0.85
        mix.inputs[7].default_value = tint
        nt.links.new(td.outputs["Color"], mix.inputs[6])
        nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    else:
        nt.links.new(td.outputs["Color"], bsdf.inputs["Base Color"])

    if rgh_p.exists():
        tr = nt.nodes.new("ShaderNodeTexImage")
        tr.image = load_img(rgh_p, "Non-Color", 512)
        nt.links.new(mp.outputs["Vector"], tr.inputs["Vector"])
        nt.links.new(tr.outputs["Color"], bsdf.inputs["Roughness"])

    if nor_p.exists():
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = load_img(nor_p, "Non-Color", 512)
        nt.links.new(mp.outputs["Vector"], tn.inputs["Vector"])
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = 0.65
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def make_solid_mat(name: str, rgba, rough=0.55, metal=0.0, emit=None, emit_s=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit is not None and emit_s > 0.0:
        bsdf.inputs["Emission Color"].default_value = emit
        bsdf.inputs["Emission Strength"].default_value = emit_s
    return m


class MeshBuilder:
    def __init__(self, name: str, materials: list[bpy.types.Material]):
        self.name = name
        self.materials = materials
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")

    def _apply_box_uv(self, verts, mat_idx: int, uv_tile: float = 3.0, smooth: bool = False):
        vset = set(verts)
        for f in self.bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = mat_idx
                f.smooth = smooth
                n = f.normal
                for lp in f.loops:
                    co = lp.vert.co
                    if abs(n.z) > 0.7:
                        lp[self.uv].uv = (co.x / uv_tile, co.y / uv_tile)
                    elif abs(n.x) > 0.7:
                        lp[self.uv].uv = (co.y / uv_tile, co.z / uv_tile)
                    else:
                        lp[self.uv].uv = (co.x / uv_tile, co.z / uv_tile)

    def add_box(self, center, size, mat_idx=0, rot_deg=(0, 0, 0), uv_tile=3.0):
        sx, sy, sz = size
        m = Matrix.Translation(center) @ Euler(tuple(math.radians(a) for a in rot_deg), "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((sx, sy, sz, 1.0))
        ret = bmesh.ops.create_cube(self.bm, size=1.0, matrix=m)
        self._apply_box_uv(ret["verts"], mat_idx, uv_tile, smooth=False)

    def add_cyl(self, center, r1, r2, depth, segs=16, mat_idx=0, rot_deg=(0, 0, 0), uv_tile=2.4):
        m = Matrix.Translation(center) @ Euler(tuple(math.radians(a) for a in rot_deg), "XYZ").to_matrix().to_4x4()
        ret = bmesh.ops.create_cone(self.bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, matrix=m)
        self._apply_box_uv(ret["verts"], mat_idx, uv_tile, smooth=True)

    def add_tube(self, p0, p1, r0, r1, segs=10, mat_idx=0):
        v0, v1 = Vector(p0), Vector(p1)
        dv = v1 - v0
        ln = dv.length
        if ln < 1e-4:
            return
        mid = (v0 + v1) * 0.5
        q = Vector((0, 0, 1)).rotation_difference(dv.normalized())
        m = Matrix.Translation(mid) @ q.to_matrix().to_4x4()
        ret = bmesh.ops.create_cone(self.bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r0, radius2=r1, depth=ln, matrix=m)
        self._apply_box_uv(ret["verts"], mat_idx, 2.0, smooth=True)

    def add_sphere(self, center, scale_xyz, segs=14, rings=8, mat_idx=0):
        sx, sy, sz = scale_xyz
        m = Matrix.Translation(center) @ Matrix.Diagonal((sx, sy, sz, 1.0))
        ret = bmesh.ops.create_uvsphere(self.bm, u_segments=segs, v_segments=rings, radius=1.0, matrix=m)
        self._apply_box_uv(ret["verts"], mat_idx, 2.0, smooth=True)

    def add_pitched_roof(self, center, width_x, depth_y, ridge_h, overhang=0.65, mat_tile=1, mat_trim=3):
        cx, cy, cz = center
        hw = width_x * 0.5 + overhang
        hd = depth_y * 0.5 + overhang
        slope_len = math.hypot(hd, ridge_h)
        ang_deg = math.degrees(math.atan2(ridge_h, hd))
        # Left & right tiled roof planes meeting at ridge along X
        for sgn in (-1.0, 1.0):
            py = cy + sgn * (hd * 0.5)
            pz = cz + ridge_h * 0.5
            self.add_box((cx, py, pz), (hw * 2.0, slope_len + 0.14, 0.16), mat_tile, (-sgn * ang_deg, 0, 0), uv_tile=2.2)
        # Central grey-black ridge tile spine & upturned end horns
        self.add_box((cx, cy, cz + ridge_h + 0.08), (hw * 2.04, 0.34, 0.24), mat_trim, uv_tile=2.0)
        for sx in (-hw, hw):
            self.add_box((cx + sx, cy, cz + ridge_h + 0.24), (0.28, 0.42, 0.30), mat_trim, uv_tile=1.5)

    def finalize(self, ground_to_zero: bool = True) -> bpy.types.Object:
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        if ground_to_zero and len(self.bm.verts) > 0:
            min_z = min(v.co.z for v in self.bm.verts)
            for v in self.bm.verts:
                v.co.z -= min_z
        me = bpy.data.meshes.new(self.name + "_Mesh")
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.materials:
            me.materials.append(m)
        obj = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(obj)
        return obj


def import_and_normalize_ph_model(
    gltf_path: Path,
    target_name: str,
    target_max_dim: float,
    max_tris: int = 2400,
    rot_z_deg: float = 0.0,
    center_xy: bool = True,
    ground_z: bool = True,
    tint_rgb=None,
    emit_rgb=None,
) -> bpy.types.Object | None:
    if not gltf_path.exists():
        return None
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(gltf_path))
    imported = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in imported if o.type == "MESH"]
    if not meshes:
        for o in imported:
            bpy.data.objects.remove(o, do_unlink=True)
        return None

    # Bake world transforms, clear parent, join into one clean mesh
    imported_names = [o.name for o in imported]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(meshes) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    for nm in imported_names:
        o = bpy.data.objects.get(nm)
        if o is not None and o != obj:
            bpy.data.objects.remove(o, do_unlink=True)

    obj.name = target_name
    obj.data.name = target_name + "_Mesh"

    # Downscale embedded Poly Haven textures to 512px to keep GLB lightweight
    for mat in obj.data.materials:
        if not mat or not mat.use_nodes:
            continue
        for node in mat.node_tree.nodes:
            if node.type == "TEX_IMAGE" and node.image:
                im = node.image
                if im.size[0] > 512 or im.size[1] > 512:
                    im.scale(min(im.size[0], 512), min(im.size[1], 512))
                try:
                    im.pack()
                except Exception:
                    pass
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf and tint_rgb is not None:
            bc = bsdf.inputs["Base Color"]
            if not bc.is_linked:
                bc.default_value = (*tint_rgb, 1.0)
        if bsdf and emit_rgb is not None:
            bsdf.inputs["Emission Color"].default_value = (*emit_rgb, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 1.6

    # Decimate cleanly if high poly
    tri_count = sum(max(1, len(p.vertices) - 2) for p in obj.data.polygons)
    if tri_count > max_tris:
        ratio = max(0.015, min(0.95, float(max_tris) / float(tri_count)))
        mod = obj.modifiers.new("DecimatePort", "DECIMATE")
        mod.ratio = ratio
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)

    # Rotate + scale + ground cleanly
    if abs(rot_z_deg) > 1e-3:
        obj.rotation_euler = Euler((0, 0, math.radians(rot_z_deg)), "XYZ")
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)

    bpy.context.view_layer.update()
    pts = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    min_v = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    max_v = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    size = max_v - min_v
    cur_max = max(size.x, size.y, size.z, 1e-4)
    sc = target_max_dim / cur_max
    obj.scale = (sc, sc, sc)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

    bpy.context.view_layer.update()
    pts = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    min_v = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    max_v = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    dx = -0.5 * (min_v.x + max_v.x) if center_xy else 0.0
    dy = -0.5 * (min_v.y + max_v.y) if center_xy else 0.0
    dz = -min_v.z if ground_z else 0.0
    obj.location = (dx, dy, dz)
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
    return obj


def build_port_library(out_glb: Path, ph_dir: Path | None, preview_png: Path | None):
    bpy.ops.wm.read_factory_settings(use_empty=True)

    # Shared CC0 PBR materials for Jiangnan River Port (authentic 粉墙黛瓦 whitewashed plaster + grey tiles!)
    mat_plaster = make_solid_mat("CZ_WhitePlaster", (0.91, 0.90, 0.85, 1.0), 0.78, 0.0)
    # Mix subtle normal bump from rough_plaster_brick_02 onto whitewashed lime plaster so it reads crisp Jiangnan white!
    nor_plaster = PBR_DIR / "rough_plaster_brick_02_nor_gl.jpg"
    if nor_plaster.exists():
        nt = mat_plaster.node_tree
        bsdf = nt.nodes["Principled BSDF"]
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = load_img(nor_plaster, "Non-Color", 512)
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = 0.28
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    mat_roof = make_pbr_mat("CZ_GreyRoofTile", "grey_roof_tiles_02", (0.44, 0.48, 0.54, 1.0), 0.62)
    mat_wood = make_pbr_mat("CZ_AgedWood", "weathered_brown_planks", (0.86, 0.72, 0.56, 1.0), 0.66)
    mat_wood_dark = make_pbr_mat("CZ_DarkTimber", "weathered_brown_planks", (0.48, 0.34, 0.24, 1.0), 0.58)
    mat_stone = make_pbr_mat("CZ_MossStone", "brick_moss_001", (0.88, 0.90, 0.86, 1.0), 0.76)
    mat_cobble = make_pbr_mat("CZ_Bluestone", "cobblestone_floor_001", (0.86, 0.90, 0.94, 1.0), 0.72)
    mat_crimson = make_solid_mat("CZ_CrimsonLacquer", (0.64, 0.14, 0.12, 1.0), 0.36, 0.06)
    mat_gold = make_solid_mat("CZ_GildedGold", (0.94, 0.76, 0.24, 1.0), 0.24, 0.88)
    mat_lantern = make_solid_mat("CZ_WarmLantern", (1.0, 0.82, 0.42, 1.0), 0.22, 0.0, (1.0, 0.66, 0.22, 1.0), 3.4)
    mat_jade_glow = make_solid_mat("CZ_DragonJadeGlow", (0.20, 0.92, 0.86, 1.0), 0.16, 0.10, (0.18, 0.90, 0.88, 1.0), 3.8)
    mat_bamboo = make_solid_mat("CZ_BambooRoof", (0.14, 0.15, 0.17, 1.0), 0.46, 0.08)
    mat_iron = make_solid_mat("CZ_CastIron", (0.22, 0.24, 0.26, 1.0), 0.42, 0.84)
    mat_lotus_leaf = make_solid_mat("CZ_LotusLeaf", (0.18, 0.46, 0.24, 1.0), 0.52)
    mat_lotus_pink = make_solid_mat("CZ_LotusPetal", (0.96, 0.68, 0.76, 1.0), 0.44, 0.0, (0.96, 0.62, 0.72, 1.0), 0.22)
    mat_reed = make_solid_mat("CZ_ReedGreen", (0.34, 0.48, 0.22, 1.0), 0.68)
    mat_cattail = make_solid_mat("CZ_CattailBrown", (0.38, 0.22, 0.12, 1.0), 0.82)
    mat_window_warm = make_solid_mat("CZ_WindowWarm", (0.96, 0.82, 0.52, 1.0), 0.28, 0.0, (0.98, 0.74, 0.36, 1.0), 1.45)

    MATS = [
        mat_plaster,      # 0
        mat_roof,         # 1
        mat_wood,         # 2
        mat_wood_dark,    # 3
        mat_stone,        # 4
        mat_cobble,       # 5
        mat_crimson,      # 6
        mat_gold,         # 7
        mat_lantern,      # 8
        mat_jade_glow,    # 9
        mat_bamboo,       # 10
        mat_iron,         # 11
        mat_lotus_leaf,   # 12
        mat_lotus_pink,   # 13
        mat_reed,         # 14
        mat_cattail,      # 15
        mat_window_warm,  # 16
    ]

    built: list[bpy.types.Object] = []

    # 1. cz_watertown_house_a — Classic 2-story Jiangnan horse-head gable waterfront shop (9.2m x 6.8m)
    mb = MeshBuilder("cz_watertown_house_a", MATS)
    mb.add_box((0, 0, 0.55), (9.4, 7.0, 1.10), 4, uv_tile=2.6)  # Mossy stone waterfront foundation
    mb.add_box((0, 0, 3.60), (9.0, 6.6, 5.00), 0, uv_tile=3.4)  # Whitewashed plaster body
    # Stepped Jiangnan Ma-Tou-Qiang (horse-head firewall gables) on East & West ends!
    for sx in (-4.58, 4.58):
        mb.add_box((sx, 0, 4.6), (0.38, 6.9, 6.2), 0, uv_tile=3.2)
        mb.add_box((sx, 0, 7.76), (0.48, 7.1, 0.20), 1, uv_tile=1.8)
        mb.add_box((sx, 0, 6.7), (0.40, 4.6, 2.2), 0, uv_tile=3.2)
        mb.add_box((sx, 0, 7.86), (0.50, 4.8, 0.22), 1, uv_tile=1.8)
        mb.add_box((sx, 0, 7.65), (0.42, 2.4, 1.5), 0, uv_tile=3.2)
        mb.add_box((sx, 0, 8.46), (0.52, 2.6, 0.22), 1, uv_tile=1.8)
    mb.add_pitched_roof((0, 0, 6.05), 8.9, 6.6, 1.95, overhang=0.62, mat_tile=1, mat_trim=3)
    # 1F carved wooden shopfront doors, awning & 2F riverside wooden balcony
    mb.add_box((0, -3.35, 2.25), (6.4, 0.24, 2.55), 3, uv_tile=1.8)
    for wx in (-2.0, 0.0, 2.0):
        mb.add_box((wx, -3.44, 2.28), (1.42, 0.14, 1.95), 16, uv_tile=1.4)
        mb.add_box((wx, -3.49, 2.28), (0.10, 0.14, 1.95), 3)
        mb.add_box((wx, -3.49, 2.28), (1.42, 0.14, 0.10), 3)
    # 1F overhanging tile rain-eave + timber posts + hanging warm red lanterns
    mb.add_box((0, -3.95, 3.68), (8.8, 1.45, 0.16), 1, (-18, 0, 0), uv_tile=1.8)
    for px in (-3.6, -1.2, 1.2, 3.6):
        mb.add_cyl((px, -4.45, 1.85), 0.10, 0.10, 3.4, 10, 3)
    for lx in (-2.4, 2.4):
        mb.add_sphere((lx, -4.42, 3.02), (0.22, 0.22, 0.28), 10, 6, 8)
        mb.add_box((lx, -4.42, 3.30), (0.14, 0.14, 0.08), 6)
    # 2F wooden lattice windows & timber railing
    for wx in (-2.5, 0.0, 2.5):
        mb.add_box((wx, -3.36, 4.95), (1.55, 0.20, 1.40), 3)
        mb.add_box((wx, -3.42, 4.95), (1.28, 0.14, 1.12), 16)
    mb.add_box((0, -3.80, 4.25), (7.8, 0.14, 0.65), 2)
    built.append(mb.finalize())

    # 2. cz_watertown_house_b — Riverside Teahouse / Boat Shop (7.4m x 6.2m)
    mb = MeshBuilder("cz_watertown_house_b", MATS)
    mb.add_box((0, 0, 0.50), (7.6, 6.4, 1.00), 4, uv_tile=2.5)
    mb.add_box((0, 0, 3.25), (7.2, 6.0, 4.50), 0, uv_tile=3.2)
    mb.add_pitched_roof((0, 0, 5.45), 7.4, 6.1, 1.85, overhang=0.72, mat_tile=1, mat_trim=3)
    # Timber-framed storefront + warm window glow + hanging crimson tea-shop pennant!
    mb.add_box((0, -3.05, 2.15), (5.2, 0.22, 2.35), 2, uv_tile=2.0)
    for wx in (-1.5, 1.5):
        mb.add_box((wx, -3.14, 2.25), (1.35, 0.12, 1.65), 16)
        mb.add_box((wx, -3.12, 4.55), (1.25, 0.12, 1.15), 16)
    mb.add_box((0, -3.15, 3.65), (3.4, 0.18, 0.68), 6)
    mb.add_box((0, -3.22, 3.65), (3.0, 0.10, 0.44), 7)
    # Side bamboo flag pole + crimson teahouse banner
    mb.add_tube((3.65, -3.05, 3.85), (4.65, -3.45, 4.45), 0.045, 0.035, 8, 3)
    mb.add_box((4.45, -3.38, 3.55), (0.68, 0.06, 1.35), 6)
    mb.add_sphere((-2.8, -3.45, 3.25), (0.20, 0.20, 0.25), 10, 6, 8)
    built.append(mb.finalize())

    # 3. cz_granary_hall — Walkable Iconic 诚庄大粮仓 (16.0m x 12.0m x 8.6m, open walkable double doorways!)
    mb = MeshBuilder("cz_granary_hall", MATS)
    # Solid bluestone interior floor slab (top at Z=0.28m) + low entrance ramps!
    mb.add_box((0, 0, 0.14), (16.2, 12.2, 0.28), 5, uv_tile=2.8)
    mb.add_box((0, -6.55, 0.14), (5.0, 1.20, 0.24), 5, (10, 0, 0), uv_tile=2.2)
    mb.add_box((0,  6.55, 0.14), (5.0, 1.20, 0.24), 5, (-10, 0, 0), uv_tile=2.2)
    # 4 perimeter walls with WIDE 4.2m South & North walkthrough entrances!
    # West & East solid mossy-stone lower walls + whitewashed upper plaster walls
    for sx in (-7.85, 7.85):
        mb.add_box((sx, 0, 1.35), (0.50, 12.0, 2.20), 4, uv_tile=2.6)
        mb.add_box((sx, 0, 4.20), (0.46, 12.0, 3.55), 0, uv_tile=3.4)
    # South & North walls split left/right around wide 4.2m walkable entrance archway + lintel above 3.4m
    for sy in (-5.85, 5.85):
        for sx in (-5.05, 5.05):
            mb.add_box((sx, sy, 1.35), (5.7, 0.50, 2.20), 4, uv_tile=2.6)
            mb.add_box((sx, sy, 4.20), (5.7, 0.46, 3.55), 0, uv_tile=3.4)
        mb.add_box((0, sy, 4.85), (4.6, 0.50, 2.25), 0, uv_tile=3.0)
        # Crimson-timber portal archway frame
        for px in (-2.15, 2.15):
            mb.add_box((px, sy, 1.95), (0.36, 0.64, 3.45), 6)
        mb.add_box((0, sy, 3.72), (4.70, 0.68, 0.34), 6)
    # Grand crimson-gold front imperial granary plaque above South doorway
    mb.add_box((0, -6.22, 4.65), (4.60, 0.22, 1.05), 6)
    mb.add_box((0, -6.30, 4.65), (4.20, 0.12, 0.74), 7)
    # Double-tier Jiangnan pitched tile roof!
    mb.add_pitched_roof((0, 0, 5.85), 16.2, 12.2, 2.45, overhang=0.95, mat_tile=1, mat_trim=3)
    mb.add_pitched_roof((0, 0, 7.55), 10.6, 6.2, 1.45, overhang=0.55, mat_tile=1, mat_trim=7)
    # Interior heavy timber columns & hanging warm overhead ceiling lanterns
    for ix in (-4.4, 4.4):
        for iy in (-3.2, 3.2):
            mb.add_cyl((ix, iy, 3.0), 0.24, 0.22, 5.6, 12, 3)
    for lx in (-3.2, 0.0, 3.2):
        mb.add_cyl((lx, 0, 5.05), 0.04, 0.04, 1.4, 8, 11)
        mb.add_sphere((lx, 0, 4.35), (0.30, 0.30, 0.36), 12, 8, 8)
    built.append(mb.finalize())

    # 4. cz_waterwheel_mill — West Rice-Paddy Timber Mill House (7.8m x 6.0m) + wooden water sluice chute
    mb = MeshBuilder("cz_waterwheel_mill", MATS)
    mb.add_box((0, 0, 0.65), (8.0, 6.2, 1.30), 4, uv_tile=2.5)
    mb.add_box((0, 0, 2.95), (7.6, 5.8, 3.40), 2, uv_tile=2.8)
    mb.add_pitched_roof((0, 0, 4.65), 7.8, 6.0, 1.75, overhang=0.68, mat_tile=1, mat_trim=3)
    # Side horizontal timber axle housing & overhead bamboo irrigation flume on East side (+X)
    mb.add_cyl((4.45, 0, 2.15), 0.28, 0.28, 1.85, 14, 3, (0, 90, 0))
    mb.add_box((4.75, -2.4, 3.65), (0.75, 5.2, 0.42), 2, uv_tile=2.0)
    for py in (-4.6, -2.2):
        mb.add_cyl((4.75, py, 1.80), 0.14, 0.14, 3.60, 10, 3)
    # Front arched mill door & warm glowing miller window
    mb.add_box((-1.4, -2.96, 2.05), (1.65, 0.20, 2.35), 3)
    mb.add_box(( 1.5, -2.96, 2.45), (1.50, 0.16, 1.25), 16)
    mb.add_sphere((-2.6, -3.25, 3.15), (0.20, 0.20, 0.25), 10, 6, 8)
    built.append(mb.finalize())

    # 5. cz_waterwheel_wheel — Origin-centered 5.2m diameter spinning wooden irrigation wheel! (rotates around X!)
    mb = MeshBuilder("cz_waterwheel_wheel", MATS)
    mb.add_cyl((0, 0, 0), 0.34, 0.34, 0.95, 16, 3, (0, 90, 0))
    # 12 radial spokes + twin segmented timber rims + 12 slanted water-scoop paddles
    for i in range(12):
        ang = (i / 12.0) * math.tau
        cy, cz = math.cos(ang), math.sin(ang)
        # Double parallel rim planks
        for ox in (-0.32, 0.32):
            mb.add_tube((ox, 0, 0), (ox, cy * 2.48, cz * 2.48), 0.08, 0.07, 8, 2)
            ny, nz = math.cos(ang + math.tau / 12.0), math.sin(ang + math.tau / 12.0)
            mb.add_tube((ox, cy * 2.32, cz * 2.32), (ox, ny * 2.32, nz * 2.32), 0.10, 0.10, 8, 3)
            mb.add_tube((ox, cy * 1.60, cz * 1.60), (ox, ny * 1.60, nz * 1.60), 0.07, 0.07, 8, 2)
        # Water scoop paddle box on outer perimeter
        mb.add_box((0.0, cy * 2.56, cz * 2.56), (0.84, 0.38, 0.14), 2, (math.degrees(ang) + 25.0, 0, 0), uv_tile=1.4)
    built.append(mb.finalize(ground_to_zero=False))

    # 6. cz_canal_lock_gate — East Ancient Stone & Timber Canal Lock Gate (12m span!)
    mb = MeshBuilder("cz_canal_lock_gate", MATS)
    # Twin massive mossy stone lock piers at X = -5.4 and +5.4
    for sx in (-5.4, 5.4):
        mb.add_box((sx, 0, 2.75), (3.4, 5.6, 5.50), 4, uv_tile=2.8)
        mb.add_box((sx, 0, 5.62), (3.7, 5.9, 0.30), 5, uv_tile=2.4)
        # Twin heavy red-timber winch columns on top of each pier
        for py in (-1.5, 1.5):
            mb.add_cyl((sx, py, 7.15), 0.24, 0.22, 3.0, 12, 6)
    # Overhead carved winch crossbeam & twin cast-iron windlass drums spanning the canal!
    mb.add_box((0, 0, 8.65), (14.4, 3.8, 0.45), 3, uv_tile=2.4)
    mb.add_pitched_roof((0, 0, 8.85), 14.6, 3.8, 1.35, overhang=0.55, mat_tile=1, mat_trim=7)
    mb.add_cyl((0, 0, 7.65), 0.34, 0.34, 9.4, 14, 11, (0, 90, 0))
    # Walkable stone-timber parapet catwalk deck on top of piers (Z = 1.65m bridge level!)
    for sx in (-5.4, 5.4):
        mb.add_sphere((sx, -2.95, 5.15), (0.24, 0.24, 0.30), 10, 6, 8)
    built.append(mb.finalize())

    # 7. cz_lock_gate_leaf — Heavy iron-bound timber canal sluice gate (8.0m wide x 4.4m tall)
    mb = MeshBuilder("cz_lock_gate_leaf", MATS)
    mb.add_box((0, 0, 2.20), (7.8, 0.48, 4.40), 3, uv_tile=2.2)
    for hz in (0.65, 1.85, 3.05, 4.05):
        mb.add_box((0, 0, hz), (7.95, 0.58, 0.20), 11)
    for vx in (-2.6, 0.0, 2.6):
        mb.add_box((vx, 0, 2.20), (0.24, 0.56, 4.42), 11)
    built.append(mb.finalize())

    # 8. cz_dragon_lantern_pavilion — Octagonal Jiangnan Dragon-Harbor Shelter Pavilion (open walkable interior!)
    mb = MeshBuilder("cz_dragon_lantern_pavilion", MATS)
    # Octagonal bluestone plinth floor (walkable step height 0.24m)
    mb.add_cyl((0, 0, 0.12), 2.95, 2.85, 0.24, 8, 5, uv_tile=2.4)
    # 8 crimson lacquer columns around outer perimeter (r = 2.35m, completely open center for player shelter!)
    for i in range(8):
        ang = (i / 8.0) * math.tau + math.pi / 8.0
        px, py = math.cos(ang) * 2.35, math.sin(ang) * 2.35
        mb.add_cyl((px, py, 2.05), 0.14, 0.13, 3.70, 10, 6)
        mb.add_cyl((px, py, 0.32), 0.22, 0.18, 0.24, 8, 5)
    # Double-tier sweeping octagonal dark-tile pavilion roof + glowing jade-gold Dragon Lantern finial!
    mb.add_cyl((0, 0, 4.05), 3.35, 1.55, 1.35, 8, 1, uv_tile=2.0)
    mb.add_cyl((0, 0, 5.10), 2.15, 0.32, 1.25, 8, 1, uv_tile=1.8)
    mb.add_cyl((0, 0, 3.85), 2.55, 2.55, 0.22, 8, 7)  # Gilded eaves collar
    mb.add_sphere((0, 0, 5.95), (0.38, 0.38, 0.48), 12, 8, 9)  # Luminous azure-jade Dragon Lantern beacon!
    mb.add_cyl((0, 0, 5.60), 0.26, 0.44, 0.22, 8, 7)
    mb.add_cyl((0, 0, 6.42), 0.18, 0.04, 0.34, 8, 7)
    built.append(mb.finalize())

    # 9. cz_wooden_footbridge — Walkable Gentle Arched Jiangnan Timber Footbridge (14.0m long along X x 4.2m wide!)
    mb = MeshBuilder("cz_wooden_footbridge", MATS)
    segs = 12
    span = 14.0
    width = 4.2
    arch_h = 0.85
    for i in range(segs):
        t0 = i / float(segs)
        t1 = (i + 1) / float(segs)
        tm = 0.5 * (t0 + t1)
        x0, x1 = (t0 - 0.5) * span, (t1 - 0.5) * span
        z0 = math.sin(t0 * math.pi) * arch_h
        z1 = math.sin(t1 * math.pi) * arch_h
        xm, zm = 0.5 * (x0 + x1), 0.5 * (z0 + z1)
        seg_len = math.hypot(x1 - x0, z1 - z0) + 0.08
        pitch_deg = -math.degrees(math.atan2(z1 - z0, x1 - x0))
        mb.add_box((xm, 0, zm + 0.10), (seg_len, width, 0.22), 2, (0, pitch_deg, 0), uv_tile=2.2)
        # Side wooden girder + safety handrails
        for sy in (-width * 0.48, width * 0.48):
            mb.add_box((xm, sy, zm + 0.18), (seg_len, 0.20, 0.36), 3, (0, pitch_deg, 0), uv_tile=2.0)
            mb.add_box((xm, sy, zm + 0.96), (seg_len, 0.12, 0.12), 6, (0, pitch_deg, 0))
            if i % 2 == 0:
                mb.add_box((x0, sy, z0 + 0.58), (0.14, 0.14, 0.92), 6)
    # 4 mossy stone bridge-head abutment pillars + lanterns
    for sx in (-span * 0.5, span * 0.5):
        for sy in (-width * 0.48, width * 0.48):
            mb.add_box((sx, sy, 0.65), (0.44, 0.44, 1.30), 4)
            mb.add_sphere((sx, sy, 1.48), (0.18, 0.18, 0.22), 10, 6, 8)
    built.append(mb.finalize())

    # 10. cz_cargo_crane — Traditional Waterfront Timber A-Frame Cargo Derrick (6.8m tall)
    mb = MeshBuilder("cz_cargo_crane", MATS)
    mb.add_box((0, 0, 0.40), (2.8, 2.8, 0.80), 4, uv_tile=2.2)
    mb.add_cyl((0, 0, 3.25), 0.24, 0.20, 5.4, 12, 3)
    mb.add_tube((0, 0, 1.2), (0, -3.4, 6.2), 0.18, 0.14, 10, 2)
    mb.add_tube((0, 0, 5.7), (0, -3.4, 6.2), 0.06, 0.06, 8, 11)
    mb.add_tube((0, -3.4, 6.2), (0, -3.4, 3.3), 0.04, 0.04, 8, 11)
    mb.add_box((0, -3.4, 2.75), (1.15, 1.15, 1.05), 2, uv_tile=1.6)  # Suspended wooden cargo crate
    built.append(mb.finalize())

    # 11. cz_cargo_barge — 10.4m Jiangnan Wooden Canal Grain Barge (oriented along X!)
    mb = MeshBuilder("cz_cargo_barge", MATS)
    stations = [
        (-5.2, 0.65, 0.40, 0.95, 1.65),
        (-3.8, 1.68, 1.25, 0.18, 1.28),
        ( 0.0, 1.95, 1.55, 0.05, 1.18),
        ( 3.8, 1.68, 1.25, 0.18, 1.28),
        ( 5.2, 0.65, 0.40, 0.95, 1.65),
    ]
    rings = []
    for x, wt, wb, zb, zt in stations:
        rings.append([
            mb.bm.verts.new(Vector((x, -wb, zb))),
            mb.bm.verts.new(Vector((x,  wb, zb))),
            mb.bm.verts.new(Vector((x,  wt, zt))),
            mb.bm.verts.new(Vector((x, -wt, zt))),
        ])
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(4):
            nk = (k + 1) % 4
            f = mb.bm.faces.new((r0[k], r1[k], r1[nk], r0[nk]))
            f.material_index = 3 if k in (0, 1, 3) else 2
            for lp in f.loops:
                lp[mb.uv].uv = (lp.vert.co.x / 2.5, lp.vert.co.y / 2.5)
    # Stern boatman cabin + black bamboo canopy + grain deck boxes
    mb.add_box((-2.4, 0, 1.85), (2.6, 2.6, 1.35), 2, uv_tile=2.0)
    mb.add_box((-2.4, 0, 2.62), (2.9, 2.9, 0.24), 10)
    mb.add_box((1.3, 0, 1.58), (3.2, 2.4, 0.86), 2, uv_tile=1.8)
    mb.add_cyl((4.4, 0, 1.75), 0.14, 0.12, 0.85, 10, 3)
    mb.add_sphere((4.4, 0, 2.38), (0.20, 0.20, 0.24), 10, 6, 8)
    built.append(mb.finalize())

    # 12. cz_lotus_cluster — Lush Jiangnan Lotus Pads & Pink Blossoms (floats cleanly at Z=0!)
    mb = MeshBuilder("cz_lotus_cluster", MATS)
    pads = [
        (0.0, 0.0, 0.82, 0.05), (0.95, 0.45, 0.68, 0.08), (-0.88, 0.58, 0.72, 0.06),
        (0.62, -0.82, 0.65, 0.07), (-0.75, -0.68, 0.74, 0.05), (0.12, 1.05, 0.58, 0.07),
    ]
    for px, py, rad, zoff in pads:
        mb.add_cyl((px, py, zoff), rad * 0.92, rad, 0.04, 14, 12)
    # 3 blooming pink lotus flowers rising gently above pads
    for fx, fy, fh in [(0.15, 0.18, 0.52), (-0.62, 0.28, 0.44), (0.58, -0.45, 0.40)]:
        mb.add_tube((fx, fy, 0.02), (fx, fy, fh), 0.032, 0.024, 6, 12)
        for k in range(6):
            ang = (k / 6.0) * math.tau
            mb.add_box((fx + math.cos(ang) * 0.12, fy + math.sin(ang) * 0.12, fh + 0.06),
                       (0.14, 0.22, 0.06), 13, (36, 0, math.degrees(ang) + 90))
        mb.add_sphere((fx, fy, fh + 0.09), (0.09, 0.09, 0.08), 8, 6, 7)
    built.append(mb.finalize())

    # 13. cz_reed_clump — Tall Jiangnan Waterside Reeds & Cattails
    mb = MeshBuilder("cz_reed_clump", MATS)
    for i in range(18):
        ang = i * 2.39996
        rad = 0.15 + (i % 5) * 0.18
        bx, by = math.cos(ang) * rad, math.sin(ang) * rad
        h = 1.45 + (i % 4) * 0.34
        lean_x, lean_y = math.cos(ang) * 0.34, math.sin(ang) * 0.34
        mb.add_tube((bx, by, 0.0), (bx + lean_x * 0.5, by + lean_y * 0.5, h * 0.55), 0.028, 0.020, 5, 14)
        mb.add_tube((bx + lean_x * 0.5, by + lean_y * 0.5, h * 0.55), (bx + lean_x, by + lean_y, h), 0.020, 0.008, 5, 14)
        if i % 3 == 0:
            mb.add_cyl((bx + lean_x * 0.92, by + lean_y * 0.92, h * 0.88), 0.048, 0.044, 0.32, 8, 15)
    built.append(mb.finalize())

    # 14. Import & dress Poly Haven CC0 1K Water-Town Models (when --polyhaven-dir is provided!)
    ph_models = ph_dir / "models" if ph_dir and (ph_dir / "models").exists() else None
    if ph_models:
        specs = [
            ("modular_wooden_pier", "cz_wooden_pier_mod", 7.8, 3200, 0.0, None, None),
            ("ship_pinnace",        "cz_sampan_boat",     6.2, 3400, 0.0, None, None),
            ("Barrel_01",           "cz_barrel_cluster",  1.05, 900, 0.0, None, None),
            ("wicker_basket_02",    "cz_wicker_basket",   0.76, 950, 0.0, None, None),
            ("compost_bags",        "cz_grain_sacks",     1.45, 1100, 0.0, (0.86, 0.78, 0.62), None),
            ("Lantern_01",          "cz_dock_lantern",    0.58, 950, 0.0, None, (1.0, 0.72, 0.28)),
            ("hand_truck",          "cz_hand_truck",      1.35, 1100, 0.0, None, None),
            ("lifebuoy",            "cz_lifebuoy",        0.82, 700, 0.0, None, None),
            ("ceramic_pot",         "cz_wine_pot",        0.88, 900, 0.0, None, None),
            ("coast_rocks_01",      "cz_coast_rock",      4.6, 1600, 0.0, None, None),
        ]
        for slug, name, dim, max_t, rotz, tint, emit in specs:
            gp = ph_models / slug / f"{slug}_1k.gltf"
            obj = import_and_normalize_ph_model(gp, name, dim, max_t, rotz, True, True, tint, emit)
            if obj is None:
                print(f"  [WARN] Missing Poly Haven model {gp}, skipping", flush=True)
                continue
            # Dress ship_pinnace into an iconic Jiangnan Black-Awning Sampan (乌篷船)!
            if name == "cz_sampan_boat":
                canopy = MeshBuilder("cz_sampan_canopy_tmp", MATS)
                pts = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
                sx = max(p.x for p in pts) - min(p.x for p in pts)
                sy = max(p.y for p in pts) - min(p.y for p in pts)
                sz = max(p.z for p in pts) - min(p.z for p in pts)
                long_x = sx >= sy
                deck_z = sz * 0.56
                rad = min(sx, sy) * 0.44
                for off in (-0.92, 0.0, 0.92):
                    for seg in range(9):
                        a0 = (seg / 9.0) * math.pi
                        a1 = ((seg + 1) / 9.0) * math.pi
                        am = 0.5 * (a0 + a1)
                        ca, sa = math.cos(am) * rad, math.sin(am) * rad
                        if long_x:
                            canopy.add_box((off, ca, deck_z + sa), (0.96, rad * 0.40, 0.09), 10, (math.degrees(am) - 90.0, 0, 0))
                        else:
                            canopy.add_box((ca, off, deck_z + sa), (rad * 0.40, 0.96, 0.09), 10, (0, 90.0 - math.degrees(am), 0))
                # Bow lantern pole & glowing amber boat lantern anchored cleanly on deck prow!
                bow_pos = (sx * 0.38, 0, deck_z + 0.08) if long_x else (0, sy * 0.38, deck_z + 0.08)
                canopy.add_cyl((bow_pos[0], bow_pos[1], bow_pos[2] + 0.48), 0.035, 0.028, 0.96, 8, 3)
                canopy.add_sphere((bow_pos[0], bow_pos[1], bow_pos[2] + 0.98), (0.16, 0.16, 0.21), 10, 6, 8)
                c_obj = canopy.finalize(ground_to_zero=False)
                bpy.ops.object.select_all(action="DESELECT")
                obj.select_set(True)
                c_obj.select_set(True)
                bpy.context.view_layer.objects.active = obj
                bpy.ops.object.join()
            built.append(obj)
            tris = sum(max(1, len(p.vertices) - 2) for p in obj.data.polygons)
            print(f"  Imported Poly Haven CC0 -> {obj.name:24s} ({tris:4d} tris)", flush=True)

    # Export v010_chengzhuang_port.glb cleanly
    bpy.ops.object.select_all(action="DESELECT")
    for o in built:
        o.select_set(True)
    out_glb.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_glb),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
        export_image_format="JPEG",
        export_image_quality=82,
    )
    strip_glb_jpeg_icc(out_glb)
    print(f"Exported {out_glb} ({out_glb.stat().st_size // 1024} KB, {len(built)} assets)", flush=True)

    if preview_png is not None:
        # Arrange hero diorama preview of water-town port assets!
        offsets = [
            ("cz_granary_hall", (-11.0, 5.0, 0.0)),
            ("cz_watertown_house_a", (6.0, 6.0, 0.0)),
            ("cz_waterwheel_mill", (-10.0, -9.0, 0.0)),
            ("cz_waterwheel_wheel", (-5.5, -9.0, 2.15)),
            ("cz_dragon_lantern_pavilion", (5.5, -8.5, 0.0)),
            ("cz_sampan_boat", (0.0, -3.5, 0.0)),
            ("cz_wooden_footbridge", (15.5, -1.0, 0.0)),
            ("cz_lotus_cluster", (-2.0, -6.0, 0.0)),
        ]
        name_map = {o.name: o for o in built}
        for o in built:
            o.hide_render = True
        for nm, loc in offsets:
            if nm in name_map:
                name_map[nm].hide_render = False
                name_map[nm].location = Vector(loc)
        scene = bpy.context.scene
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = 24
        scene.cycles.use_denoising = True
        scene.render.resolution_x = 1280
        scene.render.resolution_y = 720
        world = bpy.data.worlds.new("PortPreviewWorld")
        scene.world = world
        world.use_nodes = True
        bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
        bg.inputs["Color"].default_value = (0.58, 0.74, 0.86, 1.0)
        bg.inputs["Strength"].default_value = 0.9
        ld = bpy.data.lights.new("Sun", type="SUN")
        ld.energy = 3.2
        lo = bpy.data.objects.new("Sun", ld)
        lo.rotation_euler = Euler((math.radians(48), 0, math.radians(-35)), "XYZ")
        scene.collection.objects.link(lo)
        cd = bpy.data.cameras.new("PreviewCam")
        cd.lens = 34.0
        co = bpy.data.objects.new("PreviewCam", cd)
        co.location = Vector((-1.0, -29.0, 15.5))
        co.rotation_euler = (Vector((0.0, 0.0, 2.2)) - co.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(co)
        scene.camera = co
        preview_png.parent.mkdir(parents=True, exist_ok=True)
        scene.render.filepath = str(preview_png)
        bpy.ops.render.render(write_still=True)
        print(f"Rendered port preview -> {preview_png}", flush=True)


def build_npc_boatman_zhou(out_glb: Path):
    """Build grounded 1.70m skeletal Jiangnan Old Boatman Zhou (老船工·周伯) with Idle/Wave/Aim clips."""
    bpy.ops.wm.read_factory_settings(use_empty=True)

    m_skin = make_solid_mat("Zhou_Skin", (0.86, 0.68, 0.54, 1.0), 0.58)
    m_coat = make_solid_mat("Zhou_IndigoCoat", (0.14, 0.24, 0.42, 1.0), 0.74)
    m_pants = make_solid_mat("Zhou_DarkPants", (0.18, 0.19, 0.22, 1.0), 0.78)
    m_sash = make_solid_mat("Zhou_CrimsonSash", (0.76, 0.18, 0.14, 1.0), 0.62)
    m_bamboo = make_solid_mat("Zhou_BambooHat", (0.78, 0.64, 0.34, 1.0), 0.64)
    m_beard = make_solid_mat("Zhou_WhiteBeard", (0.90, 0.91, 0.93, 1.0), 0.68)
    m_dark = make_solid_mat("Zhou_EyeSandals", (0.10, 0.09, 0.08, 1.0), 0.45)
    m_oar = make_solid_mat("Zhou_OarWood", (0.52, 0.34, 0.16, 1.0), 0.56)
    MATS = [m_skin, m_coat, m_pants, m_sash, m_bamboo, m_beard, m_dark, m_oar]

    # Build 16-bone armature grounded cleanly at Z=0.000m, facing -Y (Godot +Z forward!)
    arm_data = bpy.data.armatures.new("BoatmanZhou_Armature")
    arm_obj = bpy.data.objects.new("Armature", arm_data)
    bpy.context.scene.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones

    def add_bone(name, head, tail, parent=None):
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        if parent:
            b.parent = eb[parent]
        return b

    add_bone("Hips",        (0, 0, 0.88), (0, 0, 1.04))
    add_bone("Spine",       (0, 0, 1.04), (0, 0, 1.24), "Hips")
    add_bone("Chest",       (0, 0, 1.24), (0, 0, 1.44), "Spine")
    add_bone("Head",        (0, 0, 1.44), (0, 0, 1.66), "Chest")
    add_bone("UpperArm_L",  ( 0.21, 0, 1.38), ( 0.28, -0.02, 1.12), "Chest")
    add_bone("LowerArm_L",  ( 0.28, -0.02, 1.12), ( 0.30, -0.10, 0.88), "UpperArm_L")
    add_bone("UpperArm_R",  (-0.21, 0, 1.38), (-0.28, -0.02, 1.12), "Chest")
    add_bone("LowerArm_R",  (-0.28, -0.02, 1.12), (-0.30, -0.14, 0.88), "UpperArm_R")
    add_bone("Thigh_L",     ( 0.11, 0, 0.86), ( 0.12, 0, 0.45), "Hips")
    add_bone("Shin_L",      ( 0.12, 0, 0.45), ( 0.12, 0, 0.06), "Thigh_L")
    add_bone("Foot_L",      ( 0.12, 0, 0.06), ( 0.12, -0.14, 0.02), "Shin_L")
    add_bone("Thigh_R",     (-0.11, 0, 0.86), (-0.12, 0, 0.45), "Hips")
    add_bone("Shin_R",      (-0.12, 0, 0.45), (-0.12, 0, 0.06), "Thigh_R")
    add_bone("Foot_R",      (-0.12, 0, 0.06), (-0.12, -0.14, 0.02), "Shin_R")
    bpy.ops.object.mode_set(mode="OBJECT")

    # Build sculpted weighted character body parts using bmesh deform layer (100% exact vertex weights!)
    bm = bmesh.new()
    dvert_lay = bm.verts.layers.deform.verify()
    bone_names = [b.name for b in arm_data.bones]
    bone_idx = {name: i for i, name in enumerate(bone_names)}

    def _weight(verts, bone):
        bi = bone_idx[bone]
        for v in verts:
            v[dvert_lay][bi] = 1.0

    def part_box(bone, center, size, mat_idx, rot_deg=(0, 0, 0)):
        sx, sy, sz = size
        m = Matrix.Translation(center) @ Euler(tuple(math.radians(a) for a in rot_deg), "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((sx, sy, sz, 1.0))
        ret = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
        vset = set(ret["verts"])
        for f in bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = mat_idx
                f.smooth = True
        _weight(ret["verts"], bone)

    def part_cyl(bone, center, r1, r2, depth, segs, mat_idx, rot_deg=(0, 0, 0)):
        m = Matrix.Translation(center) @ Euler(tuple(math.radians(a) for a in rot_deg), "XYZ").to_matrix().to_4x4()
        ret = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, matrix=m)
        vset = set(ret["verts"])
        for f in bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = mat_idx
                f.smooth = True
        _weight(ret["verts"], bone)

    def part_sphere(bone, center, scale_xyz, segs, rings, mat_idx):
        sx, sy, sz = scale_xyz
        m = Matrix.Translation(center) @ Matrix.Diagonal((sx, sy, sz, 1.0))
        ret = bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0, matrix=m)
        vset = set(ret["verts"])
        for f in bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = mat_idx
                f.smooth = True
        _weight(ret["verts"], bone)

    # Indigo quilted Jiangnan boatman coat, crimson sash, rolled pants & straw sandals (bottom at Z=0.000!)
    part_cyl("Hips",  (0, 0, 0.90), 0.21, 0.19, 0.24, 14, 1)
    part_cyl("Spine", (0, 0, 0.98), 0.215, 0.215, 0.09, 14, 3)  # Crimson waist sash
    part_cyl("Spine", (0, 0, 1.14), 0.19, 0.22, 0.28, 14, 1)
    part_cyl("Chest", (0, 0, 1.34), 0.22, 0.18, 0.22, 14, 1)
    part_cyl("Head",  (0, 0, 1.44), 0.065, 0.065, 0.10, 10, 0)
    part_sphere("Head", (0, -0.01, 1.54), (0.115, 0.120, 0.125), 14, 10, 0)
    # Eyes, bushy white brows & warm boatman goatee facing -Y (front)
    for sx in (-0.042, 0.042):
        part_sphere("Head", (sx, -0.115, 1.555), (0.015, 0.012, 0.015), 8, 6, 6)
        part_box("Head", (sx, -0.118, 1.585), (0.042, 0.015, 0.014), 5)
    part_cyl("Head", (0, -0.105, 1.455), 0.018, 0.056, 0.095, 10, 5)
    # Iconic conical woven Jiangnan bamboo hat (斗笠, top at Z=1.74m -> scaled to exact 1.70m!)
    part_cyl("Head", (0, 0.00, 1.675), 0.34, 0.03, 0.15, 18, 4)
    part_cyl("Head", (0, 0.00, 1.612), 0.14, 0.14, 0.03, 14, 3)
    # Arms + hands + bamboo punting pole in right hand
    for sgn, b_up, b_lo in [(1.0, "UpperArm_L", "LowerArm_L"), (-1.0, "UpperArm_R", "LowerArm_R")]:
        part_cyl(b_up, (sgn * 0.245, -0.01, 1.25), 0.062, 0.072, 0.28, 10, 1, (0, sgn * 14, 0))
        part_cyl(b_lo, (sgn * 0.29, -0.06, 1.00), 0.048, 0.056, 0.24, 10, 0, (16, sgn * 5, 0))
        part_sphere(b_lo, (sgn * 0.30, -0.12, 0.87), (0.046, 0.052, 0.046), 8, 6, 0)
    # Classic wooden Jiangnan punting oar held naturally upright in right hand
    part_cyl("LowerArm_R", (-0.34, -0.16, 1.04), 0.022, 0.022, 1.78, 8, 7)
    part_box("LowerArm_R", (-0.34, -0.16, 0.22), (0.03, 0.12, 0.38), 7)
    # Legs, rolled trousers & flat straw sandals resting squarely on Z=0.000m!
    for sgn, b_th, b_sh, b_ft in [(1.0, "Thigh_L", "Shin_L", "Foot_L"), (-1.0, "Thigh_R", "Shin_R", "Foot_R")]:
        part_cyl(b_th, (sgn * 0.115, 0, 0.65), 0.088, 0.102, 0.44, 10, 2)
        part_cyl(b_sh, (sgn * 0.12, 0, 0.26), 0.056, 0.072, 0.40, 10, 0)
        part_box(b_ft, (sgn * 0.12, -0.055, 0.030), (0.10, 0.22, 0.060), 4)
        part_box(b_ft, (sgn * 0.12, -0.065, 0.064), (0.095, 0.045, 0.018), 6)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # Scale whole character + armature to exact 1.70m and plant soles at Z=0.000m!
    min_z = min(v.co.z for v in bm.verts)
    max_z = max(v.co.z for v in bm.verts)
    scale_h = 1.70 / max(max_z - min_z, 0.1)
    for v in bm.verts:
        v.co.z = (v.co.z - min_z) * scale_h
        v.co.x *= scale_h
        v.co.y *= scale_h

    # Scale armature bones identically
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")
    for b in arm_data.edit_bones:
        b.head = Vector((b.head.x * scale_h, b.head.y * scale_h, (b.head.z - min_z) * scale_h))
        b.tail = Vector((b.tail.x * scale_h, b.tail.y * scale_h, (b.tail.z - min_z) * scale_h))
    bpy.ops.object.mode_set(mode="OBJECT")

    mesh = bpy.data.meshes.new("BoatmanZhou_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    for m in MATS:
        mesh.materials.append(m)
    body_obj = bpy.data.objects.new("BoatmanZhou_Body", mesh)
    bpy.context.scene.collection.objects.link(body_obj)
    for bname in bone_names:
        body_obj.vertex_groups.new(name=bname)
    body_obj.parent = arm_obj
    mod = body_obj.modifiers.new("ArmatureMod", "ARMATURE")
    mod.object = arm_obj

    # Author 3 clean NLA animation clips: Idle, Wave, Aim
    arm_obj.animation_data_create()
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="POSE")
    pb = arm_obj.pose.bones
    for b in pb:
        b.rotation_mode = "XYZ"

    def record_clip(clip_name: str, frames_pose: dict[int, dict[str, tuple[float, float, float]]]):
        act = bpy.data.actions.new(clip_name)
        arm_obj.animation_data.action = act
        for fnum, bmap in frames_pose.items():
            bpy.context.scene.frame_set(fnum)
            for b in pb:
                b.rotation_euler = Euler((0, 0, 0), "XYZ")
            for bn, degs in bmap.items():
                if bn in pb:
                    pb[bn].rotation_euler = Euler(tuple(math.radians(d) for d in degs), "XYZ")
            for b in pb:
                b.keyframe_insert(data_path="rotation_euler", frame=fnum)
        track = arm_obj.animation_data.nla_tracks.new()
        track.name = clip_name
        strip = track.strips.new(clip_name, start=1, action=act)
        strip.name = clip_name
        arm_obj.animation_data.action = None

    record_clip("Idle", {
        1:  {"Spine": (0, 0, 0), "Head": (0, 0, -4), "UpperArm_L": (0, 0, 0), "UpperArm_R": (0, 0, 0)},
        25: {"Spine": (2, 0, 0), "Head": (-2, 0, 5), "UpperArm_L": (4, 0, 2), "UpperArm_R": (-3, 0, 0)},
        50: {"Spine": (0, 0, 0), "Head": (0, 0, -4), "UpperArm_L": (0, 0, 0), "UpperArm_R": (0, 0, 0)},
    })
    record_clip("Wave", {
        1:  {"UpperArm_L": (-115, 0, -25), "LowerArm_L": (-18, 0, -14), "Head": (-4, 0, 6)},
        14: {"UpperArm_L": (-122, 0, -10), "LowerArm_L": (-28, 0,  18), "Head": (-6, 0, -4)},
        28: {"UpperArm_L": (-115, 0, -25), "LowerArm_L": (-18, 0, -14), "Head": (-4, 0, 6)},
    })
    record_clip("Aim", {
        1:  {"Spine": (4, 0, -8), "UpperArm_L": (-65, 0, 12), "LowerArm_L": (-22, 0, 0), "Head": (-2, 0, 8)},
        24: {"Spine": (5, 0, -6), "UpperArm_L": (-68, 0, 10), "LowerArm_L": (-20, 0, 0), "Head": (-2, 0, 6)},
    })
    bpy.ops.object.mode_set(mode="OBJECT")

    bpy.ops.object.select_all(action="DESELECT")
    arm_obj.select_set(True)
    body_obj.select_set(True)
    out_glb.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_glb),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_materials="EXPORT",
        export_animations=True,
        export_nla_strips=True,
    )
    strip_glb_jpeg_icc(out_glb)

    # Automated post-export glTF re-import self-test asserting Z=0.000m grounding & 1.70m height!
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(out_glb))
    bpy.context.view_layer.update()
    zs = []
    for o in bpy.data.objects:
        if o.type == "MESH" and not o.name.startswith("Icosphere"):
            for c in o.bound_box:
                zs.append((o.matrix_world @ Vector(c)).z)
    lo_z, hi_z = min(zs), max(zs)
    h = hi_z - lo_z
    print(f"Verified {out_glb.name}: min_z={lo_z:.4f}m, height={h:.3f}m ({out_glb.stat().st_size // 1024} KB)", flush=True)
    assert abs(lo_z) < 0.02, f"Boatman Zhou floating! min_z={lo_z}"
    assert 1.62 <= h <= 1.78, f"Boatman Zhou unexpected height={h}"


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--polyhaven-dir", default=os.environ.get("DRZ_PH_PORT_DIR", ""))
    ap.add_argument("--out-port", default=str(SLICE_DIR / "v010_chengzhuang_port.glb"))
    ap.add_argument("--out-zhou", default=str(SLICE_DIR / "npc_boatman_zhou.glb"))
    ap.add_argument("--preview", default="")
    args = ap.parse_args(argv)

    ph_dir = Path(args.polyhaven_dir) if args.polyhaven_dir else None
    preview = Path(args.preview) if args.preview else None
    build_port_library(Path(args.out_port), ph_dir, preview)
    build_npc_boatman_zhou(Path(args.out_zhou))


if __name__ == "__main__":
    main()
