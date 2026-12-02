"""Build 6 sculpted v0.10.0_dev3 Chengzhuang River Port museum-grade collectibles + Cycles 256x256 studio icons.

Outputs:
  1) game/assets/slice/v010_chengzhuang_collectibles.glb
       - loot_cz_fish_basket        (T3: 水乡竹编鱼篓)
       - loot_cz_ship_bell          (T4: 漕运黄铜船铃)
       - loot_cz_wine_jar           (T5: 江南青花酒坛)
       - loot_cz_grain_box          (T5: 诚庄贡米玉匣)
       - loot_cz_sampan_model       (T6: 乌篷雕花船模)
       - loot_cz_dragon_pearl_seal  (T7: 沧澜龙珠·镇水御印)
  2) game/assets/icons/loot/cz_*.png (6 x 256x256 transparent Cycles studio renders)

Usage (Blender 5.3 CLI):
  blender --background --factory-startup --python tools/build_v010_chengzhuang_collectibles.py
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
GLB_OUT = ROOT / "game" / "assets" / "slice" / "v010_chengzhuang_collectibles.glb"
ICON_DIR = ROOT / "game" / "assets" / "icons" / "loot"
ICON_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, metallic=0.0, roughness=0.42, emission=None, emit_strength=0.0, coat=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if coat > 0.0 and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat
    if emission is not None and emit_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_strength
    return m


def mats():
    return {
        "bamboo": make_mat("CZ_Bamboo", (0.76, 0.59, 0.30), 0.02, 0.52),
        "bamboo_dark": make_mat("CZ_BambooDark", (0.48, 0.34, 0.16), 0.04, 0.58),
        "rope": make_mat("CZ_HempRope", (0.68, 0.57, 0.38), 0.0, 0.78),
        "brass": make_mat("CZ_Brass", (0.94, 0.74, 0.28), 0.94, 0.22, coat=0.25),
        "brass_dark": make_mat("CZ_BrassDark", (0.58, 0.42, 0.14), 0.88, 0.36),
        "teak": make_mat("CZ_Teak", (0.24, 0.13, 0.07), 0.04, 0.36, coat=0.35),
        "rosewood": make_mat("CZ_Rosewood", (0.30, 0.09, 0.06), 0.05, 0.30, coat=0.45),
        "porcelain": make_mat("CZ_Porcelain", (0.95, 0.96, 0.98), 0.02, 0.14, coat=0.65),
        "cobalt": make_mat("CZ_CobaltBlue", (0.12, 0.28, 0.68), 0.05, 0.16, coat=0.60),
        "cloth_red": make_mat("CZ_ClothRed", (0.78, 0.12, 0.11), 0.0, 0.68),
        "gold": make_mat("CZ_Gold24K", (0.98, 0.79, 0.24), 0.96, 0.18, coat=0.30),
        "jade": make_mat("CZ_CeladonJade", (0.26, 0.76, 0.60), 0.06, 0.16, emission=(0.14, 0.55, 0.44), emit_strength=0.35, coat=0.70),
        "lacquer_black": make_mat("CZ_LacquerBlack", (0.08, 0.09, 0.11), 0.12, 0.20, coat=0.65),
        "lantern_glow": make_mat("CZ_LanternGlow", (1.0, 0.78, 0.34), 0.0, 0.20, emission=(1.0, 0.68, 0.20), emit_strength=2.6),
        "pearl_azure": make_mat("CZ_DragonPearlAzure", (0.16, 0.86, 0.98), 0.12, 0.06, emission=(0.18, 0.82, 1.0), emit_strength=2.2, coat=0.90),
        "pearl_core": make_mat("CZ_DragonPearlRed", (1.0, 0.22, 0.26), 0.10, 0.08, emission=(1.0, 0.20, 0.22), emit_strength=2.4, coat=0.85),
        "obsidian_jade": make_mat("CZ_ObsidianJade", (0.08, 0.18, 0.20), 0.18, 0.22, coat=0.55),
    }


def _tag_faces(bm, verts, mat_idx):
    vset = set(verts)
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx


def add_box(bm, center, size, mat_idx=0, rot_deg=(0, 0, 0)):
    sx, sy, sz = size
    m = Matrix.Translation(center) @ Euler(tuple(math.radians(a) for a in rot_deg), "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((sx, sy, sz, 1.0))
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    _tag_faces(bm, ret["verts"], mat_idx)


def add_cyl(bm, center, r1, r2, depth, segs=16, mat_idx=0, rot_deg=(0, 0, 0)):
    m = Matrix.Translation(center) @ Euler(tuple(math.radians(a) for a in rot_deg), "XYZ").to_matrix().to_4x4()
    ret = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, matrix=m)
    _tag_faces(bm, ret["verts"], mat_idx)


def add_sphere(bm, center, scale_xyz, segs=16, rings=10, mat_idx=0):
    sx, sy, sz = scale_xyz
    m = Matrix.Translation(center) @ Matrix.Diagonal((sx, sy, sz, 1.0))
    ret = bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0, matrix=m)
    _tag_faces(bm, ret["verts"], mat_idx)


def add_tube(bm, p0, p1, r0, r1, segs=12, mat_idx=0):
    v0 = Vector(p0)
    v1 = Vector(p1)
    dv = v1 - v0
    length = dv.length
    if length < 1e-5:
        return
    mid = (v0 + v1) * 0.5
    q = Vector((0, 0, 1)).rotation_difference(dv.normalized())
    m = Matrix.Translation(mid) @ q.to_matrix().to_4x4()
    ret = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r0, radius2=r1, depth=length, matrix=m)
    _tag_faces(bm, ret["verts"], mat_idx)


def add_ring(bm, center, major_r, minor_r, segs=24, tube_segs=8, mat_idx=0, rot_deg=(0, 0, 0)):
    rot_m = Euler(tuple(math.radians(a) for a in rot_deg), "XYZ").to_matrix().to_4x4()
    c_vec = Vector(center)
    rings = []
    for i in range(segs):
        theta = (i / segs) * math.tau
        ct, st = math.cos(theta), math.sin(theta)
        ring_v = []
        for j in range(tube_segs):
            phi = (j / tube_segs) * math.tau
            cp, sp = math.cos(phi), math.sin(phi)
            local = Vector(((major_r + minor_r * cp) * ct, (major_r + minor_r * cp) * st, minor_r * sp))
            world = c_vec + (rot_m @ local)
            ring_v.append(bm.verts.new(world))
        rings.append(ring_v)
    for i in range(segs):
        ni = (i + 1) % segs
        for j in range(tube_segs):
            nj = (j + 1) % tube_segs
            f = bm.faces.new((rings[i][j], rings[ni][j], rings[ni][nj], rings[i][nj]))
            f.material_index = mat_idx


def finish_item(art_id: str, bm: bmesh.types.BMesh, mat_list, smooth=True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    min_z = min(v.co.z for v in bm.verts)
    for v in bm.verts:
        v.co.z -= min_z
    mesh = bpy.data.meshes.new(f"loot_{art_id}_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    for m in mat_list:
        mesh.materials.append(m)
    for p in mesh.polygons:
        p.use_smooth = smooth
    obj = bpy.data.objects.new(f"loot_{art_id}", mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def build_fish_basket(M):
    """T3 水乡竹编鱼篓 — Hand-woven Jiangnan golden bamboo creel basket with lid & hemp loops."""
    bm = bmesh.new()
    ml = [M["bamboo"], M["bamboo_dark"], M["rope"]]
    # Tapered belly profile (flat woven base -> swelling belly -> narrow neck -> flared mouth)
    add_cyl(bm, (0, 0, 0.018), 0.088, 0.112, 0.036, 18, 1)
    add_cyl(bm, (0, 0, 0.068), 0.112, 0.128, 0.064, 18, 0)
    add_cyl(bm, (0, 0, 0.126), 0.128, 0.094, 0.056, 18, 0)
    add_cyl(bm, (0, 0, 0.174), 0.094, 0.068, 0.044, 18, 1)
    add_cyl(bm, (0, 0, 0.208), 0.068, 0.084, 0.026, 18, 0)
    # Horizontal bamboo binding hoops
    for hz, hr in [(0.036, 0.113), (0.098, 0.129), (0.154, 0.096), (0.196, 0.072), (0.220, 0.085)]:
        add_ring(bm, (0, 0, hz), hr, 0.0085, 22, 6, 1)
    # 12 vertical woven bamboo splints cradling the belly
    for i in range(12):
        ang = (i / 12.0) * math.tau
        ca, sa = math.cos(ang), math.sin(ang)
        add_tube(bm, (ca * 0.092, sa * 0.092, 0.015), (ca * 0.130, sa * 0.130, 0.098), 0.0055, 0.0055, 6, 1)
        add_tube(bm, (ca * 0.130, sa * 0.130, 0.098), (ca * 0.072, sa * 0.072, 0.194), 0.0055, 0.0050, 6, 1)
    # Conical woven lid cap perched slightly tilted
    add_cyl(bm, (0, 0, 0.232), 0.082, 0.032, 0.028, 16, 0)
    add_sphere(bm, (0, 0, 0.252), (0.016, 0.016, 0.014), 10, 6, 1)
    # Braided hemp shoulder cord arching over the basket
    for sgn in (-1.0, 1.0):
        add_ring(bm, (sgn * 0.094, 0, 0.162), 0.016, 0.006, 12, 6, 2, (0, 90, 0))
    pts = [(-0.095, 0, 0.165), (-0.120, 0.04, 0.225), (0.0, 0.065, 0.278), (0.120, 0.04, 0.225), (0.095, 0, 0.165)]
    for i in range(len(pts) - 1):
        add_tube(bm, pts[i], pts[i + 1], 0.0065, 0.0065, 8, 2)
    return finish_item("cz_fish_basket", bm, ml, smooth=True)


def build_ship_bell(M):
    """T4 漕运黄铜船铃 — Polished canal freighter brass bell in arched teak yoke with crimson pull-cord."""
    bm = bmesh.new()
    ml = [M["brass"], M["brass_dark"], M["teak"], M["cloth_red"]]
    # Stepped teak nautical stand base + arched support yoke
    add_box(bm, (0, 0, 0.015), (0.24, 0.12, 0.030), 2)
    add_box(bm, (0, 0, 0.036), (0.20, 0.095, 0.014), 1)
    for sgn in (-1.0, 1.0):
        add_box(bm, (sgn * 0.096, 0, 0.135), (0.022, 0.034, 0.195), 2)
        add_box(bm, (sgn * 0.096, 0, 0.236), (0.028, 0.040, 0.016), 1)
    add_box(bm, (0, 0, 0.242), (0.224, 0.036, 0.022), 2)
    add_cyl(bm, (0, 0, 0.258), 0.016, 0.012, 0.022, 12, 0)
    # Sculpted flared brass ship bell suspended from top crossbeam
    add_cyl(bm, (0, 0, 0.214), 0.024, 0.018, 0.034, 18, 1)
    add_sphere(bm, (0, 0, 0.188), (0.046, 0.046, 0.030), 20, 10, 0)
    add_cyl(bm, (0, 0, 0.145), 0.062, 0.046, 0.072, 22, 0)
    add_cyl(bm, (0, 0, 0.096), 0.088, 0.062, 0.036, 22, 0)
    add_ring(bm, (0, 0, 0.079), 0.088, 0.0085, 24, 8, 1)
    add_ring(bm, (0, 0, 0.116), 0.062, 0.0055, 22, 6, 1)
    # Brass clapper + braided crimson silk pull-tassel
    add_sphere(bm, (0, 0, 0.076), (0.016, 0.016, 0.016), 12, 8, 1)
    add_tube(bm, (0, 0, 0.066), (0.018, -0.025, 0.038), 0.006, 0.006, 8, 3)
    add_cyl(bm, (0.022, -0.030, 0.032), 0.014, 0.008, 0.022, 10, 3)
    return finish_item("cz_ship_bell", bm, ml, smooth=True)


def build_wine_jar(M):
    """T5 江南青花酒坛 — Cobalt-banded Jiangnan porcelain wine jar with red-cloth seal & golden label."""
    bm = bmesh.new()
    ml = [M["porcelain"], M["cobalt"], M["cloth_red"], M["rope"], M["gold"]]
    # Classic bulbous Shaoxing jar silhouette
    add_cyl(bm, (0, 0, 0.016), 0.070, 0.082, 0.032, 24, 0)
    add_cyl(bm, (0, 0, 0.060), 0.082, 0.114, 0.058, 24, 0)
    add_cyl(bm, (0, 0, 0.118), 0.114, 0.118, 0.060, 24, 1)  # Cobalt blue-and-white decorative belly band
    add_cyl(bm, (0, 0, 0.172), 0.118, 0.084, 0.052, 24, 0)
    add_cyl(bm, (0, 0, 0.210), 0.084, 0.054, 0.028, 24, 1)  # Cobalt shoulder collar
    add_cyl(bm, (0, 0, 0.236), 0.054, 0.060, 0.026, 22, 0)
    # Red lotus cloth cap draped tightly over jar mouth & bound with hemp cord
    add_cyl(bm, (0, 0, 0.256), 0.066, 0.058, 0.032, 22, 2)
    add_sphere(bm, (0, 0, 0.270), (0.056, 0.056, 0.018), 18, 8, 2)
    # Scalloped red cloth flare skirt below neck tie
    add_cyl(bm, (0, 0, 0.228), 0.074, 0.058, 0.024, 16, 2)
    add_ring(bm, (0, 0, 0.240), 0.060, 0.008, 20, 8, 3)
    # Diamond gilded imperial cellar seal plaque on front belly
    add_box(bm, (0, -0.117, 0.122), (0.062, 0.008, 0.062), 2, (0, 45, 0))
    add_box(bm, (0, -0.121, 0.122), (0.044, 0.006, 0.044), 4, (0, 45, 0))
    # Two glazed cobalt porcelain ear handles on jar shoulders
    for sgn in (-1.0, 1.0):
        add_ring(bm, (sgn * 0.098, 0, 0.184), 0.020, 0.008, 14, 6, 1, (90, 0, 0))
    return finish_item("cz_wine_jar", bm, ml, smooth=True)


def build_grain_box(M):
    """T5 诚庄贡米玉匣 — Imperial rosewood & celadon jade tribute rice casket with golden grain glow."""
    bm = bmesh.new()
    ml = [M["rosewood"], M["gold"], M["jade"], M["lantern_glow"]]
    # Carved stepped feet & rosewood casket body
    for sx in (-0.095, 0.095):
        for sy in (-0.065, 0.065):
            add_box(bm, (sx, sy, 0.014), (0.034, 0.034, 0.028), 1)
    add_box(bm, (0, 0, 0.072), (0.23, 0.165, 0.096), 0)
    # Gilded brass corner brackets & front cloud-lock escutcheon
    for sx in (-0.114, 0.114):
        for sy in (-0.082, 0.082):
            add_box(bm, (sx, sy, 0.072), (0.024, 0.024, 0.104), 1)
    add_box(bm, (0, -0.086, 0.094), (0.056, 0.012, 0.042), 1)
    add_cyl(bm, (0, -0.094, 0.088), 0.012, 0.012, 0.008, 12, 2, (90, 0, 0))
    # Gleaming golden tribute rice mound peeking out under slightly propped lid!
    add_sphere(bm, (0, 0, 0.118), (0.096, 0.064, 0.028), 16, 8, 3)
    # Slightly opened hinged rosewood lid tilted back 18 deg with inlaid celadon jade tablet!
    add_box(bm, (0, 0.016, 0.158), (0.238, 0.172, 0.034), 0, (18, 0, 0))
    add_box(bm, (0, 0.010, 0.178), (0.140, 0.096, 0.014), 1, (18, 0, 0))
    add_box(bm, (0, 0.008, 0.184), (0.116, 0.076, 0.012), 2, (18, 0, 0))
    return finish_item("cz_grain_box", bm, ml, smooth=False)


def build_sampan_model(M):
    """T6 乌篷雕花船模 — Ornate tabletop Jiangnan black-awning sampan ship model on rosewood display cradle."""
    bm = bmesh.new()
    ml = [M["rosewood"], M["gold"], M["lacquer_black"], M["bamboo"], M["lantern_glow"]]
    # Museum rosewood display plinth & two U-cradle supports
    add_box(bm, (0, 0, 0.014), (0.24, 0.095, 0.028), 0)
    add_box(bm, (0, 0, 0.028), (0.21, 0.078, 0.008), 1)
    for sx in (-0.068, 0.068):
        add_box(bm, (sx, 0, 0.052), (0.016, 0.056, 0.044), 0)
    # Sleek upturned Jiangnan wooden sampan hull (7 lofted rib stations along X)
    stations = [
        (-0.155, 0.004, 0.004, 0.126),
        (-0.120, 0.028, 0.020, 0.088),
        (-0.068, 0.048, 0.036, 0.066),
        ( 0.000, 0.054, 0.042, 0.062),
        ( 0.068, 0.048, 0.036, 0.066),
        ( 0.118, 0.028, 0.020, 0.090),
        ( 0.152, 0.005, 0.005, 0.132),
    ]
    rings = []
    for x, w_top, w_bot, z_bot in stations:
        z_top = z_bot + 0.046
        v = [
            bm.verts.new(Vector((x, -w_bot, z_bot))),
            bm.verts.new(Vector((x,  w_bot, z_bot))),
            bm.verts.new(Vector((x,  w_top, z_top))),
            bm.verts.new(Vector((x, -w_top, z_top))),
        ]
        rings.append(v)
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(4):
            nk = (k + 1) % 4
            f = bm.faces.new((r0[k], r1[k], r1[nk], r0[nk]))
            f.material_index = 0 if k != 2 else 3
    # Gilded gunwale trim rails
    add_tube(bm, (-0.145, -0.012, 0.146), (0.142, -0.012, 0.150), 0.005, 0.005, 6, 1)
    add_tube(bm, (-0.145,  0.012, 0.146), (0.142,  0.012, 0.150), 0.005, 0.005, 6, 1)
    # Iconic 3-section arched black-lacquer bamboo canopy (乌篷!)
    for cx_off in (-0.044, 0.000, 0.044):
        for seg in range(10):
            a0 = (seg / 10.0) * math.pi
            a1 = ((seg + 1) / 10.0) * math.pi
            am = 0.5 * (a0 + a1)
            r = 0.054
            py = math.cos(am) * r
            pz = 0.106 + math.sin(am) * r
            add_box(bm, (cx_off, py, pz), (0.046, 0.018, 0.008), 2, (math.degrees(am) - 90.0, 0, 0))
        add_ring(bm, (cx_off, 0, 0.106), 0.056, 0.0035, 16, 6, 1, (0, 90, 0))
    # Tiny glowing bow lantern hanging from curved gold prow pole + miniature wooden oar
    add_tube(bm, (0.128, 0, 0.130), (0.156, 0, 0.184), 0.0035, 0.0025, 6, 1)
    add_sphere(bm, (0.156, 0, 0.168), (0.013, 0.013, 0.017), 10, 6, 4)
    add_tube(bm, (-0.118, 0.032, 0.118), (-0.168, 0.055, 0.054), 0.0035, 0.0055, 6, 3)
    return finish_item("cz_sampan_model", bm, ml, smooth=True)


def build_dragon_pearl_seal(M):
    """T7 旷世·大红 沧澜龙珠·镇水御印 — Supreme legendary Azure-Crimson Dragon Pearl cradled by gold claws."""
    bm = bmesh.new()
    ml = [M["obsidian_jade"], M["gold"], M["pearl_azure"], M["pearl_core"], M["jade"]]
    # Stepped octagonal imperial river-seal base with inlaid jade border
    add_cyl(bm, (0, 0, 0.018), 0.138, 0.128, 0.036, 8, 0)
    add_cyl(bm, (0, 0, 0.044), 0.124, 0.112, 0.016, 8, 1)
    add_cyl(bm, (0, 0, 0.068), 0.104, 0.092, 0.032, 8, 4)
    add_cyl(bm, (0, 0, 0.090), 0.088, 0.072, 0.014, 8, 1)
    # 4 swirling carved 24K gold dragon-crest claws spiraling upward to embrace the Dragon Pearl
    for i in range(4):
        base_a = i * (math.tau / 4.0) + math.pi * 0.25
        pts = []
        for s in range(7):
            t = s / 6.0
            ang = base_a + t * 0.95
            rad = 0.086 + 0.026 * math.sin(t * math.pi) - 0.022 * t
            z = 0.092 + t * 0.145
            pts.append((math.cos(ang) * rad, math.sin(ang) * rad, z))
        for s in range(len(pts) - 1):
            r0 = 0.0125 * (1.0 - 0.55 * (s / 6.0))
            r1 = 0.0125 * (1.0 - 0.55 * ((s + 1) / 6.0))
            add_tube(bm, pts[s], pts[s + 1], r0, r1, 8, 1)
        add_sphere(bm, pts[-1], (0.010, 0.010, 0.010), 8, 6, 3)
    # Floating tilted gilded astronomical wave halo rings encircling the Dragon Pearl!
    add_ring(bm, (0, 0, 0.182), 0.118, 0.0055, 28, 8, 1, (34, 22, 0))
    add_ring(bm, (0, 0, 0.182), 0.104, 0.0045, 28, 8, 4, (-28, 36, 15))
    # Luminous swirling Azure-Cyan Dragon Pearl with blazing crimson imperial core facets!
    add_sphere(bm, (0, 0, 0.182), (0.068, 0.068, 0.068), 24, 16, 2)
    # 6 floating crimson-gold imperial seal rune gems orbiting right on the pearl equator
    for i in range(6):
        ang = (i / 6.0) * math.tau
        add_sphere(bm, (math.cos(ang) * 0.070, math.sin(ang) * 0.070, 0.182 + math.sin(ang * 2.0) * 0.012),
                   (0.014, 0.014, 0.018), 10, 6, 3)
    # Crown jewel spire on top
    add_sphere(bm, (0, 0, 0.264), (0.016, 0.016, 0.022), 12, 8, 3)
    return finish_item("cz_dragon_pearl_seal", bm, ml, smooth=True)


COLLECTIBLES = [
    ("cz_fish_basket", 3, "水乡竹编鱼篓", build_fish_basket, (0, 0, 18)),
    ("cz_ship_bell", 4, "漕运黄铜船铃", build_ship_bell, (0, 0, -18)),
    ("cz_wine_jar", 5, "江南青花酒坛", build_wine_jar, (0, 0, 14)),
    ("cz_grain_box", 5, "诚庄贡米玉匣", build_grain_box, (0, 0, -24)),
    ("cz_sampan_model", 6, "乌篷雕花船模", build_sampan_model, (0, 0, 26)),
    ("cz_dragon_pearl_seal", 7, "沧澜龙珠·镇水御印", build_dragon_pearl_seal, (0, 0, 16)),
]

RARITY_RIM_COLORS = {
    3: (0.44, 0.78, 1.00),
    4: (0.82, 0.56, 1.00),
    5: (0.96, 0.82, 0.50),
    6: (1.00, 0.80, 0.24),
    7: (1.00, 0.30, 0.36),
}


def setup_studio_render():
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 4
    scene.cycles.diffuse_bounces = 2
    scene.cycles.glossy_bounces = 2
    scene.render.resolution_x = 256
    scene.render.resolution_y = 256
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "AgX" if "AgX" in [e.identifier for e in scene.view_settings.bl_rna.properties["view_transform"].enum_items] else "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = -0.08

    world = bpy.data.worlds.new("CZStudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = next((n for n in world.node_tree.nodes if n.type == "BACKGROUND"), None)
    if bg:
        bg.inputs["Color"].default_value = (0.30, 0.35, 0.38, 1.0)
        bg.inputs["Strength"].default_value = 0.80

    cam_data = bpy.data.cameras.new("StudioCam")
    cam_data.lens = 58.0
    cam_obj = bpy.data.objects.new("StudioCam", cam_data)
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj

    def add_area(name, pos, look_at, energy, size, col):
        ld = bpy.data.lights.new(name, type="AREA")
        ld.energy = energy
        ld.size = size
        ld.color = col
        lo = bpy.data.objects.new(name, ld)
        lo.location = Vector(pos)
        lo.rotation_euler = (Vector(look_at) - lo.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lo)
        return lo, ld

    add_area("KeyLight", (-0.65, -0.95, 0.85), (0, 0, 0.14), 38.0, 1.05, (1.0, 0.96, 0.90))
    add_area("FillLight", (0.85, -0.65, 0.45), (0, 0, 0.14), 18.0, 1.15, (0.78, 0.94, 1.0))
    _, rim_data = add_area("RimLight", (0.35, 0.95, 0.65), (0, 0, 0.14), 42.0, 0.80, (1.0, 0.86, 0.56))
    return cam_obj, rim_data


def frame_camera_for_object(cam_obj, obj):
    bpy.context.view_layer.update()
    corners = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    min_v = Vector((min(c.x for c in corners), min(c.y for c in corners), min(c.z for c in corners)))
    max_v = Vector((max(c.x for c in corners), max(c.y for c in corners), max(c.z for c in corners)))
    center = (min_v + max_v) * 0.5
    radius = max((max_v - min_v).length * 0.5, 0.08)
    dist = radius * 3.05
    elev = math.radians(22.0)
    azim = math.radians(-16.0)
    cam_pos = center + Vector((
        dist * math.cos(elev) * math.sin(azim),
        -dist * math.cos(elev) * math.cos(azim),
        dist * math.sin(elev),
    ))
    cam_obj.location = cam_pos
    cam_obj.rotation_euler = (center - cam_pos).to_track_quat("-Z", "Y").to_euler()


def main():
    clear_scene()
    M = mats()
    built = []
    for art_id, rarity, zh, fn, hero_rot in COLLECTIBLES:
        obj = fn(M)
        built.append((art_id, rarity, zh, obj, hero_rot))
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        print(f"  Built {obj.name:28s}: {tris:4d} tris, {len(obj.data.materials)} mats", flush=True)

    bpy.ops.object.select_all(action="DESELECT")
    for _aid, _r, _zh, obj, _rot in built:
        obj.hide_viewport = False
        obj.hide_render = False
        obj.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(GLB_OUT),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
    )
    print(f"Exported {GLB_OUT} ({GLB_OUT.stat().st_size // 1024} KB)", flush=True)

    if "--skip-icons" not in sys.argv:
        cam_obj, rim_data = setup_studio_render()
        for _aid, _r, _zh, obj, _rot in built:
            obj.hide_render = True
        scene = bpy.context.scene
        for art_id, rarity, zh, obj, hero_rot in built:
            out_icon = ICON_DIR / f"{art_id}.png"
            obj.hide_render = False
            obj.rotation_euler = Euler(tuple(math.radians(a) for a in hero_rot), "XYZ")
            rim_data.color = RARITY_RIM_COLORS[rarity]
            frame_camera_for_object(cam_obj, obj)
            scene.render.filepath = str(out_icon)
            bpy.ops.render.render(write_still=True)
            obj.rotation_euler = Euler((0, 0, 0), "XYZ")
            obj.hide_render = True
            print(f"  Rendered studio icon -> {out_icon.name} ({out_icon.stat().st_size // 1024} KB)", flush=True)


if __name__ == "__main__":
    main()
