"""Build v0.10.2 Monumental Carved Dragon Pillars (盘龙神柱) + Summit Resonance Crystal (镇龙灵晶)
using real CC0 ambientCG Rock058 (weathered temple granite) + Metal048A (antique hammered bronze).

Outputs:
  game/assets/slice/v0102_dragon_pillar.glb containing 4 modular clean nodes:
    1) cz_dragon_pillar_base    — Stepped octagonal carved granite altar pedestal (R=2.45m, H=1.80m)
    2) cz_dragon_pillar_shaft   — 10.0m unit fluted octagonal stone shaft wrapped with a 3D sculpted
                                  coiling bronze-jade dragon relief (scales Y cleanly to 11.5m..17.5m!)
    3) cz_dragon_pillar_capital — Broad carved lotus-cloud summit perch capital (R=2.80m, flat perch pad at Y=0)
    4) cz_pillar_crystal        — Floating faceted jade-gold Resonance Crystal + twin gilded bronze halo rings!

Usage (Blender 5.3 CLI):
    blender --background --factory-startup --python tools/build_v0102_dragon_pillars.py -- [--preview <pillar.png>]
"""
from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
PBR_DIR = ROOT / "game" / "assets" / "pbr_v0102_dragon"
GLB_OUT = ROOT / "game" / "assets" / "slice" / "v0102_dragon_pillar.glb"


def load_img(path: Path, colorspace: str = "sRGB"):
    img = bpy.data.images.load(str(path), check_existing=True)
    img.colorspace_settings.name = colorspace
    try:
        img.pack()
    except Exception:
        pass
    return img


def make_pbr_mat(name, col_path, nor_path, rough_path, metal_path=None, tint=(1, 1, 1, 1), metal_val=0.0, nor_str=1.1):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Metallic"].default_value = metal_val
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    t_c = nt.nodes.new("ShaderNodeTexImage")
    t_c.image = load_img(col_path, "sRGB")
    if tint != (1, 1, 1, 1):
        mix = nt.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        mix.inputs[7].default_value = tint
        nt.links.new(t_c.outputs["Color"], mix.inputs[6])
        nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    else:
        nt.links.new(t_c.outputs["Color"], bsdf.inputs["Base Color"])

    t_n = nt.nodes.new("ShaderNodeTexImage")
    t_n.image = load_img(nor_path, "Non-Color")
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.inputs["Strength"].default_value = nor_str
    nt.links.new(t_n.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])

    t_r = nt.nodes.new("ShaderNodeTexImage")
    t_r.image = load_img(rough_path, "Non-Color")
    nt.links.new(t_r.outputs["Color"], bsdf.inputs["Roughness"])

    if metal_path is not None and metal_path.exists():
        t_m = nt.nodes.new("ShaderNodeTexImage")
        t_m.image = load_img(metal_path, "Non-Color")
        nt.links.new(t_m.outputs["Color"], bsdf.inputs["Metallic"])
    return m


def make_emissive_mat(name, rgba, emit, strength=2.6, roughness=0.14):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = 0.12
    bsdf.inputs["Emission Color"].default_value = emit
    bsdf.inputs["Emission Strength"].default_value = strength
    return m


def box_uv_bm(bm: bmesh.types.BMesh, scale: float = 0.45):
    uv_lay = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                loop[uv_lay].uv = (co.x * scale, co.y * scale)
            elif ax >= ay:
                loop[uv_lay].uv = (co.y * scale, co.z * scale)
            else:
                loop[uv_lay].uv = (co.x * scale, co.z * scale)


def add_prism(bm, z0, z1, r0, r1, segs, mat_idx, smooth=False, twist_deg=0.0):
    m = Matrix.Translation((0, 0, 0.5 * (z0 + z1))) @ Euler((0, 0, math.radians(twist_deg)), "XYZ").to_matrix().to_4x4()
    ret = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r0, radius2=r1, depth=(z1 - z0), matrix=m)
    vset = set(ret["verts"])
    for f in bm.faces:
        if all(v in vset for v in f.verts):
            f.material_index = mat_idx
            f.smooth = smooth


def add_chain(bm, pts, radii, mat_idx, segs=8):
    rings = []
    for i, (pt, rad) in enumerate(zip(pts, radii)):
        tang = (pts[1] - pt).normalized() if i == 0 else ((pt - pts[i - 1]).normalized() if i == len(pts) - 1 else (pts[i + 1] - pts[i - 1]).normalized())
        ref = Vector((0, 0, 1)) if abs(tang.z) < 0.92 else Vector((1, 0, 0))
        right = tang.cross(ref).normalized()
        up = right.cross(tang).normalized()
        rv = [bm.verts.new(pt + (right * math.cos(k / segs * math.tau) + up * math.sin(k / segs * math.tau)) * rad) for k in range(segs)]
        rings.append(rv)
    for i in range(len(rings) - 1):
        r0, r1 = rings[i], rings[i + 1]
        for k in range(segs):
            nk = (k + 1) % segs
            f = bm.faces.new((r0[k], r0[nk], r1[nk], r1[k]))
            f.material_index = mat_idx
            f.smooth = True
    # Cap both ends
    for end_r, flip in [(rings[0], True), (rings[-1], False)]:
        try:
            f = bm.faces.new(list(reversed(end_r)) if flip else end_r)
            f.material_index = mat_idx
            f.smooth = True
        except ValueError:
            pass


def create_obj(name: str, bm: bmesh.types.BMesh, mats: list, uv_scale: float = 0.42):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    box_uv_bm(bm, uv_scale)
    me = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def build_pillars(out_glb: Path, preview_png: Path | None):
    bpy.ops.wm.read_factory_settings(use_empty=True)

    m_stone = make_pbr_mat(
        "Pillar_CarvedBluestone",
        PBR_DIR / "Rock058_1K-JPG_Color.jpg",
        PBR_DIR / "Rock058_1K-JPG_NormalGL.jpg",
        PBR_DIR / "Rock058_1K-JPG_Roughness.jpg",
        tint=(0.64, 0.72, 0.76, 1.0),
        nor_str=1.25,
    )
    m_dark_stone = make_pbr_mat(
        "Pillar_DarkGranite",
        PBR_DIR / "Rock058_1K-JPG_Color.jpg",
        PBR_DIR / "Rock058_1K-JPG_NormalGL.jpg",
        PBR_DIR / "Rock058_1K-JPG_Roughness.jpg",
        tint=(0.38, 0.44, 0.48, 1.0),
        nor_str=1.35,
    )
    m_bronze = make_pbr_mat(
        "Pillar_AntiqueBronzeDragon",
        PBR_DIR / "dragon_belly_albedo.png",
        PBR_DIR / "Metal048A_1K-JPG_NormalGL.jpg",
        PBR_DIR / "Metal048A_1K-JPG_Roughness.jpg",
        PBR_DIR / "Metal048A_1K-JPG_Metalness.jpg",
        tint=(0.86, 0.72, 0.44, 1.0),
        metal_val=0.80,
        nor_str=1.15,
    )
    m_jade_rune = make_emissive_mat("Pillar_JadeRune", (0.14, 0.84, 0.92, 1.0), (0.18, 0.88, 0.98, 1.0), 1.85, 0.18)
    m_crystal = make_emissive_mat("Pillar_CrystalCore", (0.28, 0.95, 1.0, 1.0), (0.26, 0.92, 1.0, 1.0), 3.4, 0.08)
    MATS = [m_stone, m_dark_stone, m_bronze, m_jade_rune, m_crystal]

    # 1) cz_dragon_pillar_base (Z = 0.0 .. 1.85m, R = 2.45m octagonal Sumeru carved altar pedestal!)
    bm_b = bmesh.new()
    add_prism(bm_b, -0.35, 0.45, 2.45, 2.38, 8, 1, smooth=False, twist_deg=22.5)
    add_prism(bm_b,  0.45, 0.95, 2.18, 1.92, 8, 0, smooth=False, twist_deg=22.5)
    add_prism(bm_b,  0.95, 1.48, 1.84, 1.98, 8, 1, smooth=False, twist_deg=22.5)
    add_prism(bm_b,  1.48, 1.85, 1.96, 1.56, 8, 0, smooth=False, twist_deg=22.5)
    # 8 bronze lotus corner moldings + glowing jade rune bands on pedestal waist
    add_prism(bm_b,  1.12, 1.24, 1.90, 1.90, 8, 3, smooth=False, twist_deg=22.5)
    for k in range(8):
        a = (k / 8.0) * math.tau + math.pi / 8.0
        p0 = Vector((math.cos(a) * 2.08, math.sin(a) * 2.08, 0.42))
        p1 = Vector((math.cos(a) * 1.92, math.sin(a) * 1.92, 1.58))
        add_chain(bm_b, [p0, p0.lerp(p1, 0.5) + Vector((math.cos(a) * 0.18, math.sin(a) * 0.18, 0)), p1], [0.16, 0.12, 0.08], 2, 6)
    obj_base = create_obj("cz_dragon_pillar_base", bm_b, MATS, 0.42)

    # 2) cz_dragon_pillar_shaft (Z = 0.0 .. 10.0m, R = 1.24m fluted stone column + 3D COILING BRONZE DRAGON RELIEF!)
    bm_s = bmesh.new()
    add_prism(bm_s, 0.0, 10.0, 1.28, 1.16, 12, 0, smooth=True)
    # Recessed decorative bronze collar rings at 0.2m, 5.0m, 9.8m
    for zr in (0.18, 5.0, 9.82):
        r_c = 1.32 - 0.01 * zr
        add_prism(bm_s, zr - 0.14, zr + 0.14, r_c, r_c, 12, 2, smooth=True)
    # Glowing vertical incised dragon-water rune strips (4 cardinal channels)
    for k in range(4):
        a = k * math.pi * 0.5
        c_pts = [Vector((math.cos(a) * (1.26 - 0.01 * z), math.sin(a) * (1.26 - 0.01 * z), z)) for z in (0.5, 3.5, 6.5, 9.5)]
        add_chain(bm_s, c_pts, [0.055, 0.055, 0.055, 0.055], 3, 5)
    # 3D Sculpted Coiling Relief Dragon wrapping 2.35 full turns up the pillar shaft (Z=0.6 -> Z=9.2)!
    n_coil = 56
    coil_pts = []
    coil_rads = []
    for i in range(n_coil):
        t = i / float(n_coil - 1)
        z = 0.55 + t * 8.65
        ang = t * math.tau * 2.35
        r_wrap = (1.36 - 0.11 * t) + 0.06 * math.sin(t * math.pi * 6.0)
        coil_pts.append(Vector((math.cos(ang) * r_wrap, math.sin(ang) * r_wrap, z)))
        # Taper from coiled tail at bottom -> thick muscular body -> sculpted neck/head at top!
        rad = 0.10 + 0.20 * math.sin(t * math.pi) ** 0.65 + (0.11 if t > 0.86 else 0.0)
        coil_rads.append(rad)
    add_chain(bm_s, coil_pts, coil_rads, 2, segs=9)
    # Sculpted relief dragon head jutting proudly outward near summit (t = 1.0)!
    h_base = coil_pts[-1]
    h_out = Vector((h_base.x, h_base.y, 0.0)).normalized()
    h_side = Vector((-h_out.y, h_out.x, 0.0))
    add_chain(bm_s, [h_base, h_base + h_out * 0.55 + Vector((0, 0, 0.14)), h_base + h_out * 0.98 + Vector((0, 0, -0.02))], [0.34, 0.28, 0.16], 2, 8)
    for sgn in (-1.0, 1.0):
        # Relief horns + glowing jade eyes on pillar dragon!
        add_chain(bm_s, [h_base + h_side * (sgn * 0.16) + Vector((0, 0, 0.24)), h_base + h_side * (sgn * 0.36) - h_out * 0.18 + Vector((0, 0, 0.68))], [0.065, 0.018], 2, 6)
        m_eye = Matrix.Translation(h_base + h_out * 0.48 + h_side * (sgn * 0.20) + Vector((0, 0, 0.14))) @ Matrix.Diagonal((0.06, 0.06, 0.06, 1.0))
        ret = bmesh.ops.create_uvsphere(bm_s, u_segments=8, v_segments=6, radius=1.0, matrix=m_eye)
        vset = set(ret["verts"])
        for f in bm_s.faces:
            if all(v in vset for v in f.verts):
                f.material_index = 4
                f.smooth = True
    # Dorsal bronze ridge spikes along the coiling relief dragon!
    for i in range(4, n_coil - 3, 3):
        p = coil_pts[i]
        out_v = Vector((p.x, p.y, 0.0)).normalized()
        add_chain(bm_s, [p + out_v * (coil_rads[i] * 0.8), p + out_v * (coil_rads[i] + 0.24) + Vector((0, 0, 0.12))], [0.075, 0.015], 2, 5)
    obj_shaft = create_obj("cz_dragon_pillar_shaft", bm_s, MATS, 0.38)

    # 3) cz_dragon_pillar_capital (Broad carved lotus-cloud summit perch platform, flat top right at Z = 0.0!)
    bm_c = bmesh.new()
    add_prism(bm_c, -1.65, -1.05, 1.24, 1.92, 8, 1, smooth=False, twist_deg=22.5)
    add_prism(bm_c, -1.05, -0.45, 2.02, 2.68, 8, 0, smooth=False, twist_deg=22.5)
    add_prism(bm_c, -0.45,  0.00, 2.82, 2.74, 8, 1, smooth=False, twist_deg=22.5)
    # Glowing circular jade resonance inlay on the perch pad top surface
    add_prism(bm_c, -0.02,  0.02, 1.95, 1.95, 16, 3, smooth=True)
    add_prism(bm_c, -0.01,  0.03, 1.58, 1.58, 16, 1, smooth=True)
    # 8 upturned bronze cloud-scroll corner finials around the perch capital rim
    for k in range(8):
        a = (k / 8.0) * math.tau + math.pi / 8.0
        p0 = Vector((math.cos(a) * 2.10, math.sin(a) * 2.10, -0.95))
        p1 = Vector((math.cos(a) * 2.75, math.sin(a) * 2.75, -0.35))
        p2 = Vector((math.cos(a) * 2.92, math.sin(a) * 2.92,  0.32))
        add_chain(bm_c, [p0, p1, p2], [0.16, 0.13, 0.055], 2, 6)
    obj_cap = create_obj("cz_dragon_pillar_capital", bm_c, MATS, 0.42)

    # 4) cz_pillar_crystal (Floating faceted jade-gold Resonance Crystal + twin gilded bronze celestial rings!)
    bm_k = bmesh.new()
    # Elongated octagonal diamond bipyramid (1.6m tall, 0.62m radius)
    v_top = bm_k.verts.new(Vector((0, 0,  0.95)))
    v_bot = bm_k.verts.new(Vector((0, 0, -0.95)))
    mid_ring = [bm_k.verts.new(Vector((math.cos(k / 8.0 * math.tau) * 0.52, math.sin(k / 8.0 * math.tau) * 0.52, 0.0))) for k in range(8)]
    for k in range(8):
        nk = (k + 1) % 8
        f1 = bm_k.faces.new((mid_ring[k], mid_ring[nk], v_top))
        f2 = bm_k.faces.new((mid_ring[nk], mid_ring[k], v_bot))
        f1.material_index = 4
        f2.material_index = 4
        f1.smooth = False
        f2.smooth = False
    # Twin canted bronze celestial rings orbiting the crystal!
    for rx_d, ry_d, rad in [(32.0, 18.0, 0.92), (-32.0, 62.0, 1.08)]:
        rm = Euler((math.radians(rx_d), math.radians(ry_d), 0.0), "XYZ").to_matrix()
        rpts = [rm @ Vector((math.cos(s / 20.0 * math.tau) * rad, math.sin(s / 20.0 * math.tau) * rad, 0.0)) for s in range(21)]
        add_chain(bm_k, rpts, [0.048] * len(rpts), 2, 6)
    obj_crys = create_obj("cz_pillar_crystal", bm_k, MATS, 1.0)

    # Keep all 4 modular pieces centered at origin for clean extraction in Godot!
    for o in (obj_base, obj_shaft, obj_cap, obj_crys):
        o.location = Vector((0, 0, 0))
        o.select_set(True)

    out_glb.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_glb),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_materials="EXPORT",
        export_image_format="AUTO",
    )
    print(f"Exported Dragon Pillar kit -> {out_glb} ({out_glb.stat().st_size // 1024} KB)", flush=True)

    if preview_png is not None:
        # Assemble a full 15m sample pillar for visual studio check!
        obj_base.location = Vector((0, 0, 0))
        obj_shaft.location = Vector((0, 0, 1.80))
        obj_shaft.scale = Vector((1.0, 1.0, 1.15))
        obj_cap.location = Vector((0, 0, 13.30))
        obj_crys.location = Vector((0, 0, 15.10))
        scene = bpy.context.scene
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = 24
        scene.cycles.use_denoising = True
        world = bpy.data.worlds.new("PillarWorld")
        scene.world = world
        world.use_nodes = True
        bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
        bg.inputs["Color"].default_value = (0.05, 0.14, 0.22, 1.0)
        bg.inputs["Strength"].default_value = 0.8
        for name, pos, energy, col in [
            ("SunKey", (-12, -16, 18), 8500.0, (1.0, 0.92, 0.78)),
            ("CyanRim", (14, 8, 16), 6500.0, (0.24, 0.88, 1.0)),
        ]:
            ld = bpy.data.lights.new(name, type="AREA")
            ld.energy = energy
            ld.size = 6.0
            ld.color = col
            lo = bpy.data.objects.new(name, ld)
            lo.location = Vector(pos)
            lo.rotation_euler = (Vector((0, 0, 8.5)) - lo.location).to_track_quat("-Z", "Y").to_euler()
            scene.collection.objects.link(lo)
        cd = bpy.data.cameras.new("Cam")
        cd.lens = 35.0
        co = bpy.data.objects.new("Cam", cd)
        co.location = Vector((-12.0, -18.0, 9.5))
        co.rotation_euler = (Vector((0, 0, 8.2)) - co.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(co)
        scene.camera = co
        scene.render.resolution_x = 640
        scene.render.resolution_y = 840
        scene.render.filepath = str(preview_png)
        bpy.ops.render.render(write_still=True)
        print(f"Rendered Pillar Preview -> {preview_png}", flush=True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", default="")
    args = ap.parse_args(argv)
    build_pillars(GLB_OUT, Path(args.preview) if args.preview else None)


if __name__ == "__main__":
    main()
