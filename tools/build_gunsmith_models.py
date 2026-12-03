"""Build standardized PBR Modular Firearms (5 weapons) + Modular Attachments (24 GLBs)
from verified open-access CC0 / MIT source meshes and Poly Haven CC0 PBR maps in Blender 5.3.

Usage:
    blender --factory-startup --background --python tools/build_gunsmith_models.py -- \
        --src-dir <raw_assets_dir> [--preview-dir <preview_png_dir>]
"""
from __future__ import annotations

import argparse
import math
import os
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
WEAPONS_OUT = ROOT / "game" / "assets" / "weapons"
ATT_OUT = WEAPONS_OUT / "attachments"
TEX_OUT = ROOT / "game" / "assets" / "textures" / "weapons"


def parse_args() -> argparse.Namespace:
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = []
    ap = argparse.ArgumentParser()
    ap.add_argument("--src-dir", default=os.environ.get("GUNSMITH_ASSET_DIR", "_external_assets/gunsmith_raw"))
    ap.add_argument("--preview-dir", default="")
    return ap.parse_args(argv)


def gd_to_bl(x: float, y: float, z: float) -> Vector:
    """Godot (X right, Y up, -Z forward) -> Blender (X right, +Y forward, Z up)."""
    return Vector((x, -z, y))


def srgb_to_lin(c: tuple[float, float, float]) -> tuple[float, float, float, float]:
    return (c[0] ** 2.2, c[1] ** 2.2, c[2] ** 2.2, 1.0)


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def prepare_pbr_textures(src_root: Path) -> dict[str, Path]:
    """Copy verified Poly Haven CC0 PBR textures into game/assets/textures/weapons (512px JPG).
    Uses smooth brushed blue_metal_plate (NOT diamond tread), dark walnut, and tactile leather micro-grain.
    """
    TEX_OUT.mkdir(parents=True, exist_ok=True)
    mapping = {
        "blue_diff": src_root / "pbr_textures" / "blue_metal_plate" / "blue_metal_plate_diff.jpg",
        "blue_nor": src_root / "pbr_textures" / "blue_metal_plate" / "blue_metal_plate_nor_gl.jpg",
        "blue_rough": src_root / "pbr_textures" / "blue_metal_plate" / "blue_metal_plate_rough.jpg",
        "walnut_diff": src_root / "pbr_textures" / "black_walnut_veneer_01" / "black_walnut_veneer_01_diff.jpg",
        "walnut_nor": src_root / "pbr_textures" / "black_walnut_veneer_01" / "black_walnut_veneer_01_nor_gl.jpg",
        "walnut_rough": src_root / "pbr_textures" / "black_walnut_veneer_01" / "black_walnut_veneer_01_rough.jpg",
        "grip_nor": src_root / "pbr_textures" / "fabric_leather_01" / "fabric_leather_01_nor_gl.jpg",
        "grip_rough": src_root / "pbr_textures" / "fabric_leather_01" / "fabric_leather_01_rough.jpg",
    }
    out_paths: dict[str, Path] = {}
    for key, sp in mapping.items():
        if not sp.exists():
            continue
        dp = TEX_OUT / f"{key}.jpg"
        if not dp.exists() or key == "walnut_diff":
            img = bpy.data.images.load(str(sp), check_existing=False)
            img.scale(512, 512)
            if key == "walnut_diff":
                # Bake rich dark oiled military walnut directly into texture pixels so glTF/Godot stays 100% faithful!
                px = list(img.pixels[:])
                for i in range(0, len(px), 4):
                    px[i] = min(1.0, (px[i] ** 1.35) * 0.42)
                    px[i + 1] = min(1.0, (px[i + 1] ** 1.45) * 0.24)
                    px[i + 2] = min(1.0, (px[i + 2] ** 1.55) * 0.14)
                img.pixels[:] = px
                img.update()
            img.filepath_raw = str(dp)
            img.file_format = "JPEG"
            bpy.context.scene.render.image_settings.quality = 86
            img.save()
            bpy.data.images.remove(img)
        out_paths[key] = dp
    return out_paths


def make_pbr_mat(
    name: str,
    srgb: tuple[float, float, float],
    metallic: float,
    roughness: float,
    tex_map: dict[str, Path],
    tex_prefix: str = "",
    diff_mul: float = 0.0,
    normal_strength: float = 0.25,
    emission_srgb: tuple[float, float, float] | None = None,
    emission_strength: float = 0.0,
    alpha: float = 1.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    base_col = srgb_to_lin(srgb)
    bsdf.inputs["Base Color"].default_value = base_col
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.48 if metallic > 0.5 else 0.26
    if alpha < 0.99:
        bsdf.inputs["Alpha"].default_value = alpha
        if hasattr(mat, "blend_method"):
            mat.blend_method = "BLEND"

    if tex_prefix:
        diff_p = tex_map.get(f"{tex_prefix}_diff")
        nor_p = tex_map.get(f"{tex_prefix}_nor")
        rough_p = tex_map.get(f"{tex_prefix}_rough")

        # Direct Image -> Base Color (glTF 2.0 native!) when diff_mul > 0.5, else solid PBR tint + real Normal/Roughness!
        if diff_p and diff_p.exists() and diff_mul > 0.01:
            t_img = nt.nodes.new("ShaderNodeTexImage")
            t_img.image = bpy.data.images.load(str(diff_p), check_existing=True)
            if diff_mul >= 0.50:
                nt.links.new(t_img.outputs["Color"], bsdf.inputs["Base Color"])
            else:
                mix = nt.nodes.new("ShaderNodeMix")
                mix.data_type = "RGBA"
                mix.blend_type = "MULTIPLY"
                mix.inputs["Factor"].default_value = diff_mul
                mix.inputs["A"].default_value = base_col
                nt.links.new(t_img.outputs["Color"], mix.inputs["B"])
                nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])

        if rough_p and rough_p.exists():
            r_img = nt.nodes.new("ShaderNodeTexImage")
            r_img.image = bpy.data.images.load(str(rough_p), check_existing=True)
            r_img.image.colorspace_settings.name = "Non-Color"
            mr = nt.nodes.new("ShaderNodeMapRange")
            mr.inputs["From Min"].default_value = 0.0
            mr.inputs["From Max"].default_value = 1.0
            mr.inputs["To Min"].default_value = max(0.10, roughness - 0.12)
            mr.inputs["To Max"].default_value = min(0.92, roughness + 0.14)
            nt.links.new(r_img.outputs["Color"], mr.inputs["Value"])
            nt.links.new(mr.outputs["Result"], bsdf.inputs["Roughness"])

        if nor_p and nor_p.exists() and normal_strength > 0.01:
            n_img = nt.nodes.new("ShaderNodeTexImage")
            n_img.image = bpy.data.images.load(str(nor_p), check_existing=True)
            n_img.image.colorspace_settings.name = "Non-Color"
            nmap = nt.nodes.new("ShaderNodeNormalMap")
            nmap.inputs["Strength"].default_value = normal_strength
            nt.links.new(n_img.outputs["Color"], nmap.inputs["Color"])
            nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

    if emission_srgb is not None and emission_strength > 0.0 and "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = srgb_to_lin(emission_srgb)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def make_weapon_palette(tex_map: dict[str, Path], use_walnut: bool = False) -> dict[str, bpy.types.Material]:
    return {
        "receiver": make_pbr_mat("Mat_Wep_Receiver", (0.17, 0.21, 0.24), 0.86, 0.28, tex_map, "blue", 0.35, 0.22),
        "polymer": make_pbr_mat("Mat_Wep_Polymer", (0.10, 0.115, 0.13), 0.06, 0.72, tex_map, "grip", 0.0, 0.32),
        "grip_rubber": make_pbr_mat("Mat_Wep_Grip", (0.08, 0.09, 0.10), 0.04, 0.86, tex_map, "grip", 0.0, 0.48),
        "barrel": make_pbr_mat("Mat_Wep_BarrelSteel", (0.11, 0.13, 0.155), 0.90, 0.24, tex_map, "blue", 0.28, 0.16),
        "accent": make_pbr_mat("Mat_Wep_Accent", (0.76, 0.60, 0.31), 0.90, 0.24, tex_map, "blue", 0.12, 0.12),
        "chrome": make_pbr_mat("Mat_Wep_ChromeBolt", (0.72, 0.76, 0.80), 0.94, 0.18, tex_map, "blue", 0.10, 0.10),
        "mag": make_pbr_mat("Mat_Wep_Magazine", (0.13, 0.15, 0.17), 0.25, 0.58, tex_map, "grip", 0.0, 0.26),
        "wood": make_pbr_mat("Mat_Wep_Wood", (0.28, 0.15, 0.08), 0.04, 0.44, tex_map, "walnut", 0.62, 0.32) if use_walnut else make_pbr_mat("Mat_Wep_Polymer", (0.10, 0.115, 0.13), 0.06, 0.72, tex_map, "grip", 0.0, 0.32),
        "glass": make_pbr_mat("Mat_OpticGlass", (0.14, 0.78, 0.72), 0.05, 0.06, tex_map, "", 0.0, 0.0, (0.18, 0.85, 0.76), 0.18, alpha=0.14),
        "lens_dark": make_pbr_mat("Mat_OpticLens", (0.08, 0.26, 0.38), 0.15, 0.05, tex_map, "", 0.0, 0.0, (0.14, 0.48, 0.62), 0.32, alpha=0.35),
        "emitter_red": make_pbr_mat("Mat_LaserRed", (1.0, 0.18, 0.22), 0.0, 0.15, tex_map, "", 0.0, 0.0, (1.0, 0.22, 0.26), 4.0),
        "emitter_green": make_pbr_mat("Mat_LaserGreen", (0.22, 1.0, 0.56), 0.0, 0.15, tex_map, "", 0.0, 0.0, (0.24, 1.0, 0.58), 4.0),
        "lamp_lens": make_pbr_mat("Mat_LampLens", (0.96, 0.94, 0.84), 0.0, 0.08, tex_map, "", 0.0, 0.0, (1.0, 0.96, 0.82), 2.5),
    }


def apply_box_uv(mesh: bpy.types.Mesh, scale: float = 5.5) -> None:
    if not mesh.uv_layers:
        mesh.uv_layers.new(name="UVMap")
    uv_layer = mesh.uv_layers.active.data
    verts = mesh.vertices
    for poly in mesh.polygons:
        n = poly.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop_idx in poly.loop_indices:
            co = verts[mesh.loops[loop_idx].vertex_index].co
            if ax >= ay and ax >= az:
                u, v = co.y * scale, co.z * scale
            elif ay >= ax and ay >= az:
                u, v = co.x * scale, co.z * scale
            else:
                u, v = co.x * scale, co.y * scale
            uv_layer[loop_idx].uv = (u, v)


def bake_ao_vcol(mesh: bpy.types.Mesh, min_ao: float = 0.64) -> None:
    if len(mesh.vertices) == 0:
        return
    ca = mesh.color_attributes.get("Color") or mesh.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="POINT")
    zs = [v.co.z for v in mesh.vertices]
    z0, z1 = min(zs), max(zs)
    span = max(0.01, z1 - z0)
    for i, v in enumerate(mesh.vertices):
        ht = (v.co.z - z0) / span
        up = 0.88 + 0.12 * max(0.0, v.normal.z)
        ao = max(min_ao, min(1.02, (0.76 + 0.24 * ht) * up))
        ca.data[i].color = (ao, ao, ao, 1.0)


def import_and_join_glb(path: Path, name: str) -> bpy.types.Object:
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    added = [o for o in bpy.context.scene.objects if o not in before]
    meshes = [o for o in added if o.type == "MESH"]
    empties = [o for o in added if o.type != "MESH"]
    if not meshes:
        raise RuntimeError(f"No mesh found in {path}")
    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        mat_w = m.matrix_world.copy()
        m.parent = None
        m.matrix_world = Matrix.Identity(4)
        for v in m.data.vertices:
            v.co = mat_w @ v.co
        m.data.update()
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    for e in empties:
        bpy.data.objects.remove(e, do_unlink=True)
    return obj


def compute_orient_rot(obj: bpy.types.Object, force_flip_y: bool = False) -> Matrix:
    """Return 4x4 rotation matrix orienting longest axis to +Y with slim barrel pointing to +Y."""
    verts = [v.co.copy() for v in obj.data.vertices]
    mn = Vector((min(v.x for v in verts), min(v.y for v in verts), min(v.z for v in verts)))
    mx = Vector((max(v.x for v in verts), max(v.y for v in verts), max(v.z for v in verts)))
    sz = mx - mn
    rot = Matrix.Identity(4)
    if sz.x > sz.y * 1.15:
        rot = Matrix.Rotation(math.pi * 0.5, 4, "Z")
        verts = [rot @ v for v in verts]
        mn = Vector((min(v.x for v in verts), min(v.y for v in verts), min(v.z for v in verts)))
        mx = Vector((max(v.x for v in verts), max(v.y for v in verts), max(v.z for v in verts)))

    length = max(1e-4, mx.y - mn.y)
    band_lo = [v.z for v in verts if v.y <= mn.y + length * 0.14]
    band_hi = [v.z for v in verts if v.y >= mx.y - length * 0.14]
    span_lo = (max(band_lo) - min(band_lo)) if band_lo else 1.0
    span_hi = (max(band_hi) - min(band_hi)) if band_hi else 1.0
    flip = (span_lo < span_hi * 0.92)
    if force_flip_y:
        flip = not flip
    if flip:
        rot = Matrix.Rotation(math.pi, 4, "Z") @ rot
    return rot


def apply_xform(obj: bpy.types.Object, rot: Matrix, cx: float, scale: float, dy: float, dz: float) -> tuple[Vector, Vector]:
    for v in obj.data.vertices:
        p = rot @ v.co
        v.co = Vector(((p.x - cx) * scale, p.y * scale + dy, p.z * scale + dz))
    obj.data.update()
    verts = [v.co for v in obj.data.vertices]
    mn = Vector((min(v.x for v in verts), min(v.y for v in verts), min(v.z for v in verts)))
    mx = Vector((max(v.x for v in verts), max(v.y for v in verts), max(v.z for v in verts)))
    return mn, mx


def assign_weapon_pbr_zones(obj: bpy.types.Object, pal: dict[str, bpy.types.Material], use_walnut: bool = False, is_pistol: bool = False) -> None:
    mesh = obj.data
    verts = [v.co for v in mesh.vertices]
    mn = Vector((min(v.x for v in verts), min(v.y for v in verts), min(v.z for v in verts)))
    mx = Vector((max(v.x for v in verts), max(v.y for v in verts), max(v.z for v in verts)))
    yspan = max(1e-4, mx.y - mn.y)
    zspan = max(1e-4, mx.z - mn.z)

    mat_list = [pal["receiver"], pal["polymer"], pal["barrel"], pal["accent"], pal["wood"] if use_walnut else pal["grip_rubber"]]
    mesh.materials.clear()
    for m in mat_list:
        mesh.materials.append(m)

    for poly in mesh.polygons:
        pts = [verts[i] for i in poly.vertices]
        cy = sum(p.y for p in pts) / len(pts)
        cz = sum(p.z for p in pts) / len(pts)
        cx = sum(abs(p.x) for p in pts) / len(pts)
        ny = (cy - mn.y) / yspan
        nz = (cz - mn.z) / zspan

        if is_pistol:
            if nz > 0.66:
                poly.material_index = 0  # Anodized blued slide
            elif ny > 0.88 and nz > 0.56:
                poly.material_index = 2  # Barrel crown
            else:
                poly.material_index = 4  # Dark stippled rubberized grip frame
            continue

        if ny > 0.78 or (ny > 0.60 and cx < 0.014 and 0.48 < nz < 0.84):
            poly.material_index = 2  # Dark blued barrel steel
        elif ny < 0.28 and nz < 0.84:
            poly.material_index = 4 if use_walnut else 1  # Stock (Walnut on DMR/Shotgun or Polymer)
        elif 0.22 <= ny <= 0.48 and nz < 0.46:
            poly.material_index = 4 if not use_walnut else 1  # Rubberized pistol grip (5th distinct PBR surface!)
        elif 0.54 <= ny <= 0.78 and nz < 0.78:
            poly.material_index = 4 if use_walnut else 1  # Handguard / Pump forend
        elif nz > 0.90 and 0.30 < ny < 0.74 and int(ny * 44) % 2 == 0:
            poly.material_index = 3  # Bronze tactical accents
        else:
            poly.material_index = 0  # Anodized gunmetal receiver

    apply_box_uv(mesh, scale=5.2)
    bake_ao_vcol(mesh, min_ao=0.64)
    for p in mesh.polygons:
        p.use_smooth = False


def add_bmesh_box(bm: bmesh.types.BMesh, center: Vector, size: Vector, rot_xyz: tuple[float, float, float] = (0, 0, 0)) -> None:
    m = Matrix.Translation(center) @ Euler(rot_xyz, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((size.x, size.y, size.z, 1.0))
    bmesh.ops.create_cube(bm, size=1.0, matrix=m)


def add_bmesh_cyl(
    bm: bmesh.types.BMesh,
    center: Vector,
    radius_top: float,
    radius_bot: float,
    length: float,
    axis: str = "Y",
    segs: int = 18,
) -> None:
    if axis == "Y":
        rot = Matrix.Rotation(math.pi * 0.5, 4, "X")
    elif axis == "X":
        rot = Matrix.Rotation(math.pi * 0.5, 4, "Y")
    else:
        rot = Matrix.Identity(4)
    m = Matrix.Translation(center) @ rot
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segs,
        radius1=radius_bot,
        radius2=radius_top,
        depth=length,
        matrix=m,
    )


def create_bm_obj(name: str, bm: bmesh.types.BMesh, mat: bpy.types.Material, smooth: bool = False, bevel_w: float = 0.001) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    if bevel_w > 0.0 and len(mesh.edges) < 600:
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bev = obj.modifiers.new("Bevel", "BEVEL")
        bev.width = bevel_w
        bev.segments = 2
        bev.limit_method = "ANGLE"
        bev.angle_limit = math.radians(32.0)
        bpy.ops.object.modifier_apply(modifier=bev.name)
    apply_box_uv(obj.data, scale=6.5)
    bake_ao_vcol(obj.data, min_ao=0.64)
    for p in obj.data.polygons:
        p.use_smooth = smooth
    return obj


def add_socket(name: str, gd_pos: tuple[float, float, float]) -> bpy.types.Object:
    emp = bpy.data.objects.new(name, None)
    emp.empty_display_type = "PLAIN_AXES"
    emp.empty_display_size = 0.02
    emp.location = gd_to_bl(*gd_pos)
    bpy.context.scene.collection.objects.link(emp)
    return emp


def add_picatinny_rail(y0: float, y1: float, z_top: float, pal: dict[str, bpy.types.Material], width: float = 0.020) -> bpy.types.Object:
    bm = bmesh.new()
    length = max(0.03, y1 - y0)
    yc = (y0 + y1) * 0.5
    add_bmesh_box(bm, Vector((0.0, yc, z_top - 0.0035)), Vector((width, length, 0.0055)))
    n_teeth = max(3, int(length / 0.011))
    for i in range(n_teeth):
        yt = y0 + (i + 0.5) * (length / n_teeth)
        add_bmesh_box(bm, Vector((0.0, yt, z_top - 0.0004)), Vector((width * 0.94, 0.0052, 0.0026)))
    return create_bm_obj("TopPicatinnyRail", bm, pal["barrel"], smooth=False, bevel_w=0.0)


def export_scene_glb(out_path: Path) -> int:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(out_path),
        export_format="GLB",
        use_selection=True,
        export_animations=False,
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
        export_vertex_color="ACTIVE",
        export_all_vertex_colors=True,
        export_attributes=True,
    )
    return out_path.stat().st_size


# =============================================================================
# 1. BUILD 5 CLEAN, HIGH-DETAIL PBR MODULAR FIREARMS
# =============================================================================

WEAPON_SPECS = [
    {
        "id": "ys04_carbine",
        "src_body": ("models_fatal_contact_mit", "carbine.glb"),
        "src_mag": ("models_fatal_contact_mit", "carbine_magazine.glb"),
        "paired_mag": True,
        "length": 0.72,
        "muzzle_y": 0.375,
        "rail_z": 0.210,
        "rail_span": (-0.11, 0.19),
        "walnut": False,
        "is_pistol": False,
        "bolt_pos": (0.018, 0.020, 0.168),
        "bolt_size": (0.007, 0.048, 0.015),
        "sockets": {
            "Socket_Optic": (0.0, 0.212, 0.020),
            "Socket_Muzzle": (0.0, 0.158, -0.375),
            "Socket_Barrel": (0.0, 0.158, -0.235),
            "Socket_Grip": (0.0, 0.126, -0.155),
            "Socket_Magazine": (0.0, 0.090, -0.042),
            "Socket_Stock": (0.0, 0.152, 0.195),
            "Socket_Tactical": (0.024, 0.158, -0.235),
            "Socket_Charm": (-0.022, 0.194, 0.088),
            "Socket_Eject": (0.022, 0.165, -0.020),
            "Socket_ForegripIK": (-0.020, 0.130, -0.155),
        },
    },
    {
        "id": "qx9_smg",
        "src_body": ("models_fatal_contact_mit", "smg.glb"),
        "src_mag": ("models_fatal_contact_mit", "smg_magazine.glb"),
        "paired_mag": True,
        "length": 0.56,
        "muzzle_y": 0.305,
        "rail_z": 0.210,
        "rail_span": (-0.10, 0.14),
        "walnut": False,
        "is_pistol": False,
        "bolt_pos": (0.016, 0.015, 0.168),
        "bolt_size": (0.007, 0.038, 0.014),
        "sockets": {
            "Socket_Optic": (0.0, 0.212, 0.030),
            "Socket_Muzzle": (0.0, 0.158, -0.305),
            "Socket_Barrel": (0.0, 0.158, -0.195),
            "Socket_Grip": (0.0, 0.128, -0.125),
            "Socket_Magazine": (0.0, 0.086, -0.048),
            "Socket_Stock": (0.0, 0.152, 0.185),
            "Socket_Tactical": (0.022, 0.158, -0.195),
            "Socket_Charm": (-0.021, 0.194, 0.088),
            "Socket_Eject": (0.020, 0.165, -0.015),
            "Socket_ForegripIK": (-0.018, 0.130, -0.125),
        },
    },
    {
        # Clean flat-top 7.62 Battle/Marksman Rifle with paired magazine (NO baked scope/silencer!)
        "id": "ls12_dmr",
        "src_body": ("models_fatal_contact_mit", "battle_rifle.glb"),
        "src_mag": ("models_fatal_contact_mit", "battle_rifle_magazine.glb"),
        "paired_mag": True,
        "length": 0.84,
        "muzzle_y": 0.455,
        "rail_z": 0.210,
        "rail_span": (-0.11, 0.24),
        "walnut": True,
        "is_pistol": False,
        "bolt_pos": (0.019, 0.022, 0.168),
        "bolt_size": (0.008, 0.056, 0.015),
        "sockets": {
            "Socket_Optic": (0.0, 0.212, 0.015),
            "Socket_Muzzle": (0.0, 0.158, -0.455),
            "Socket_Barrel": (0.0, 0.158, -0.285),
            "Socket_Grip": (0.0, 0.126, -0.175),
            "Socket_Magazine": (0.0, 0.090, -0.042),
            "Socket_Stock": (0.0, 0.150, 0.210),
            "Socket_Tactical": (0.024, 0.158, -0.260),
            "Socket_Charm": (-0.022, 0.194, 0.092),
            "Socket_Eject": (0.023, 0.166, -0.020),
            "Socket_ForegripIK": (-0.020, 0.130, -0.175),
        },
    },
    {
        # Full-stock Tactical Pump Shotgun (clean shoulder stock + pump forend!)
        "id": "th87_shotgun",
        "src_body": ("models_quaternius_cc0", "q-guns50-shotgun-1.glb"),
        "src_mag": None,
        "paired_mag": False,
        "length": 0.80,
        "muzzle_y": 0.430,
        "rail_z": 0.210,
        "rail_span": (-0.09, 0.08),
        "walnut": True,
        "is_pistol": False,
        "bolt_pos": (0.019, 0.012, 0.175),
        "bolt_size": (0.008, 0.052, 0.015),
        "mag_pos": (0.0, 0.200, 0.145),
        "mag_size": (0.020, 0.240, 0.020),
        "sockets": {
            "Socket_Optic": (0.0, 0.212, 0.025),
            "Socket_Muzzle": (0.0, 0.158, -0.430),
            "Socket_Barrel": (0.0, 0.158, -0.265),
            "Socket_Grip": (0.0, 0.124, -0.155),
            "Socket_Magazine": (0.0, 0.130, -0.180),
            "Socket_Stock": (0.0, 0.148, 0.205),
            "Socket_Tactical": (0.024, 0.152, -0.265),
            "Socket_Charm": (-0.022, 0.190, 0.090),
            "Socket_Eject": (0.023, 0.165, -0.015),
            "Socket_ForegripIK": (-0.020, 0.128, -0.155),
        },
    },
    {
        # Sleek 9mm Tactical Pistol with dark anodized slide & stippled charcoal polymer frame
        "id": "qsz92_pistol",
        "src_body": ("models_quaternius_cc0", "q-guns50-pistol-1.glb"),
        "src_mag": None,
        "paired_mag": False,
        "length": 0.25,
        "muzzle_y": 0.145,
        "rail_z": 0.208,
        "rail_span": (-0.075, 0.035),
        "walnut": False,
        "is_pistol": True,
        "bolt_pos": (0.0, -0.005, 0.192),
        "bolt_size": (0.022, 0.140, 0.020),
        "mag_pos": (0.0, -0.068, 0.105),
        "mag_size": (0.017, 0.030, 0.072),
        "sockets": {
            "Socket_Optic": (0.0, 0.212, 0.055),
            "Socket_Muzzle": (0.0, 0.168, -0.145),
            "Socket_Barrel": (0.0, 0.168, -0.095),
            "Socket_Grip": (0.0, 0.138, -0.075),
            "Socket_Magazine": (0.0, 0.078, 0.068),
            "Socket_Stock": (0.0, 0.150, 0.160),
            "Socket_Tactical": (0.0, 0.136, -0.095),
            "Socket_Charm": (-0.018, 0.188, 0.095),
            "Socket_Eject": (0.016, 0.175, 0.030),
            "Socket_ForegripIK": (-0.015, 0.115, 0.080),
        },
    },
]


def build_all_weapons(src_root: Path, tex_map: dict[str, Path]) -> list[dict]:
    results = []
    for spec in WEAPON_SPECS:
        reset_scene()
        pal = make_weapon_palette(tex_map, use_walnut=spec["walnut"])
        src_p = src_root / spec["src_body"][0] / spec["src_body"][1]
        body = import_and_join_glb(src_p, f"{spec['id']}_Receiver")
        rot = compute_orient_rot(body)
        # Compute exact transform params from oriented body
        rverts = [rot @ v.co for v in body.data.vertices]
        mn0 = Vector((min(v.x for v in rverts), min(v.y for v in rverts), min(v.z for v in rverts)))
        mx0 = Vector((max(v.x for v in rverts), max(v.y for v in rverts), max(v.z for v in rverts)))
        scale = spec["length"] / max(1e-4, mx0.y - mn0.y)
        cx = (mn0.x + mx0.x) * 0.5
        dy = spec["muzzle_y"] - mx0.y * scale
        mid_zs = sorted(v.z * scale for v in rverts if (mn0.y + (mx0.y - mn0.y) * 0.30) <= v.y <= (mn0.y + (mx0.y - mn0.y) * 0.70))
        rail_cur = mid_zs[int(len(mid_zs) * 0.94)] if mid_zs else mx0.z * scale
        dz = spec["rail_z"] - rail_cur

        mn, mx = apply_xform(body, rot, cx, scale, dy, dz)
        assign_weapon_pbr_zones(body, pal, use_walnut=spec["walnut"], is_pistol=spec["is_pistol"])

        # Precision Top Picatinny rail flush with receiver top
        add_picatinny_rail(spec["rail_span"][0], spec["rail_span"][1], spec["rail_z"] + 0.002, pal, width=0.020 if not spec["is_pistol"] else 0.016)

        # Articulated Machined Chrome Bolt Carrier
        bm_bolt = bmesh.new()
        add_bmesh_box(bm_bolt, Vector(spec["bolt_pos"]), Vector(spec["bolt_size"]))
        if not spec["is_pistol"]:
            add_bmesh_cyl(bm_bolt, Vector((spec["bolt_pos"][0] + 0.009, spec["bolt_pos"][1] + 0.012, spec["bolt_pos"][2])), 0.004, 0.004, 0.014, axis="X", segs=12)
        create_bm_obj("BoltCarrier", bm_bolt, pal["chrome"], smooth=True, bevel_w=0.0006)

        # Detachable Magazine node ("WeaponMagazine")
        if spec["src_mag"] is not None and spec["paired_mag"]:
            mag_p = src_root / spec["src_mag"][0] / spec["src_mag"][1]
            mag_obj = import_and_join_glb(mag_p, "WeaponMagazine")
            # Apply EXACT same transform as body, then seat into receiver magwell cleanly!
            m_mn, m_mx = apply_xform(mag_obj, rot, cx, scale, dy, dz)
            # If source mag was exported at origin rather than in-place, seat cleanly at Socket_Magazine!
            mc = (m_mn + m_mx) * 0.5
            sock_m = gd_to_bl(*spec["sockets"]["Socket_Magazine"])
            if (mc - sock_m).length > 0.08:
                shift = Vector((0.0 - mc.x, sock_m.y - mc.y, (sock_m.z - 0.015) - mc.z))
                for v in mag_obj.data.vertices:
                    v.co += shift
                mag_obj.data.update()
            mag_obj.data.materials.clear()
            mag_obj.data.materials.append(pal["mag"])
            apply_box_uv(mag_obj.data, scale=6.0)
            bake_ao_vcol(mag_obj.data, min_ao=0.62)
        else:
            bm_mag = bmesh.new()
            if spec["id"] == "th87_shotgun":
                add_bmesh_cyl(bm_mag, Vector(spec["mag_pos"]), 0.010, 0.010, spec["mag_size"][1], axis="Y", segs=16)
            else:
                add_bmesh_box(bm_mag, Vector(spec["mag_pos"]), Vector(spec["mag_size"]), rot_xyz=(-0.18, 0.0, 0.0))
                add_bmesh_box(bm_mag, Vector((spec["mag_pos"][0], spec["mag_pos"][1] - 0.006, spec["mag_pos"][2] - spec["mag_size"][2] * 0.50)), Vector((spec["mag_size"][0] * 1.12, spec["mag_size"][1] * 1.08, 0.010)))
            create_bm_obj("WeaponMagazine", bm_mag, pal["mag"], smooth=False, bevel_w=0.0008)

        # Measure EXACT geometric bore center, handguard underside, handguard side X, and top rail directly from mesh vertices!
        bverts = [v.co for v in body.data.vertices]
        tip_verts = [v for v in bverts if v.y >= mx.y - 0.055]
        bore_z = (min(v.z for v in tip_verts) + max(v.z for v in tip_verts)) * 0.5 if tip_verts else (spec["rail_z"] - 0.030)
        # Handguard band (55%..76% along length from rear)
        hg_y0 = mn.y + (mx.y - mn.y) * 0.58
        hg_y1 = mn.y + (mx.y - mn.y) * 0.78
        hg_verts = [v for v in bverts if hg_y0 <= v.y <= hg_y1 and v.z > mn.z + (mx.z - mn.z) * 0.35]
        hg_bot_z = min(v.z for v in hg_verts) if hg_verts else (bore_z - 0.024)
        hg_max_x = max(abs(v.x) for v in hg_verts) if hg_verts else 0.019
        hg_mid_y = (hg_y0 + hg_y1) * 0.5
        if spec["is_pistol"]:
            hg_mid_y = mx.y - 0.042
            hg_bot_z = bore_z - 0.022
            hg_max_x = 0.014

        auto_sockets = dict(spec["sockets"])
        # Overwrite with exact geometry-measured positions (in Godot coords: x, z_bl, -y_bl)
        auto_sockets["Socket_Optic"] = (0.0, spec["rail_z"] + 0.002, -((spec["rail_span"][0] + spec["rail_span"][1]) * 0.42))
        auto_sockets["Socket_Muzzle"] = (0.0, bore_z, -mx.y)
        auto_sockets["Socket_Barrel"] = (0.0, bore_z, -hg_mid_y)
        auto_sockets["Socket_Grip"] = (0.0, hg_bot_z + 0.003, -hg_mid_y)
        auto_sockets["Socket_ForegripIK"] = (-0.018, hg_bot_z, -hg_mid_y)
        auto_sockets["Socket_Tactical"] = (hg_max_x - 0.002, bore_z - (0.018 if spec["is_pistol"] else 0.004), -(hg_mid_y + (0.010 if not spec["is_pistol"] else 0.0)))
        auto_sockets["Socket_Eject"] = (0.020, bore_z + 0.004, -0.020)

        for sname, spos in auto_sockets.items():
            add_socket(sname, spos)

        out_p = WEAPONS_OUT / f"{spec['id']}.glb"
        fsize = export_scene_glb(out_p)
        results.append({
            "id": spec["id"],
            "bytes": fsize,
            "polys": len(body.data.polygons),
        })
        print(f"  [weapon] {spec['id']}.glb ({fsize // 1024} KB, {len(body.data.polygons)} polys)")
    return results


# =============================================================================
# 2. BUILD 24 MODULAR PBR ATTACHMENTS
# =============================================================================

def _import_cc0_att(path: Path, name: str, target_len: float, pal: dict[str, bpy.types.Material], mat_key: str, z_offset: float = 0.0, y_shift: float = 0.0, axis: str = "Y") -> bpy.types.Object:
    obj = import_and_join_glb(path, name)
    verts = [v.co for v in obj.data.vertices]
    mn = Vector((min(v.x for v in verts), min(v.y for v in verts), min(v.z for v in verts)))
    mx = Vector((max(v.x for v in verts), max(v.y for v in verts), max(v.z for v in verts)))
    sz = mx - mn
    if axis == "Y" and sz.x > sz.y * 1.15:
        rot = Matrix.Rotation(math.pi * 0.5, 4, "Z")
        for v in obj.data.vertices:
            v.co = rot @ v.co
        verts = [v.co for v in obj.data.vertices]
        mn = Vector((min(v.x for v in verts), min(v.y for v in verts), min(v.z for v in verts)))
        mx = Vector((max(v.x for v in verts), max(v.y for v in verts), max(v.z for v in verts)))
        sz = mx - mn
    dim = max(1e-4, sz.y if axis == "Y" else sz.z)
    sc = target_len / dim
    c = (mn + mx) * 0.5
    for v in obj.data.vertices:
        v.co = Vector(((v.co.x - c.x) * sc, (v.co.y - c.y) * sc + y_shift, (v.co.z - mn.z) * sc + z_offset))
    obj.data.update()
    obj.data.materials.clear()
    obj.data.materials.append(pal[mat_key])
    apply_box_uv(obj.data, scale=7.5)
    bake_ao_vcol(obj.data, min_ao=0.64)
    return obj


def build_all_attachments(src_root: Path, tex_map: dict[str, Path]) -> list[str]:
    qdir = src_root / "models_quaternius_cc0"
    built: list[str] = []

    def save_att(fname: str) -> None:
        sz = export_scene_glb(ATT_OUT / fname)
        built.append(fname)
        print(f"  [att] {fname} ({sz // 1024} KB)")

    # 1. Red Dot
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, 0, 0.005)), Vector((0.030, 0.058, 0.010)))
    add_bmesh_box(bm, Vector((-0.015, 0.004, 0.022)), Vector((0.0045, 0.032, 0.028)))
    add_bmesh_box(bm, Vector((0.015, 0.004, 0.022)), Vector((0.0045, 0.032, 0.028)))
    add_bmesh_box(bm, Vector((0, 0.004, 0.036)), Vector((0.034, 0.032, 0.0045)))
    create_bm_obj("OpticRedDotBody", bm, pal["receiver"], bevel_w=0.0008)
    bm_g = bmesh.new()
    add_bmesh_box(bm_g, Vector((0, 0.010, 0.022)), Vector((0.025, 0.002, 0.024)))
    create_bm_obj("OpticRedDotGlass", bm_g, pal["glass"], bevel_w=0.0)
    save_att("att_optic_red_dot.glb")

    # 2. Holographic Sight
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, -0.002, 0.006)), Vector((0.036, 0.082, 0.012)))
    add_bmesh_box(bm, Vector((0, 0.026, 0.016)), Vector((0.034, 0.024, 0.020)))
    add_bmesh_box(bm, Vector((-0.018, -0.008, 0.025)), Vector((0.005, 0.044, 0.032)))
    add_bmesh_box(bm, Vector((0.018, -0.008, 0.025)), Vector((0.005, 0.044, 0.032)))
    add_bmesh_box(bm, Vector((0, -0.008, 0.041)), Vector((0.040, 0.044, 0.005)))
    create_bm_obj("OpticHoloBody", bm, pal["receiver"], bevel_w=0.001)
    bm_a = bmesh.new()
    add_bmesh_cyl(bm_a, Vector((0.020, 0.024, 0.016)), 0.005, 0.005, 0.006, axis="X", segs=12)
    create_bm_obj("OpticHoloKnob", bm_a, pal["accent"], smooth=True, bevel_w=0.0)
    bm_g = bmesh.new()
    add_bmesh_box(bm_g, Vector((0, 0.002, 0.024)), Vector((0.031, 0.002, 0.027)))
    create_bm_obj("OpticHoloGlass", bm_g, pal["glass"], bevel_w=0.0)
    save_att("att_optic_holo.glb")

    # 3. 2x Tactical Prism Scope
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, 0, 0.007)), Vector((0.026, 0.078, 0.014)))
    add_bmesh_cyl(bm, Vector((0, 0.0, 0.025)), 0.016, 0.014, 0.112, axis="Y", segs=20)
    add_bmesh_cyl(bm, Vector((0, 0.048, 0.025)), 0.020, 0.017, 0.032, axis="Y", segs=20)
    add_bmesh_cyl(bm, Vector((0, 0.0, 0.042)), 0.006, 0.006, 0.009, axis="Z", segs=12)
    add_bmesh_cyl(bm, Vector((0.017, 0.0, 0.025)), 0.006, 0.006, 0.009, axis="X", segs=12)
    create_bm_obj("OpticPrismBody", bm, pal["receiver"], smooth=True, bevel_w=0.0)
    bm_g = bmesh.new()
    add_bmesh_cyl(bm_g, Vector((0, 0.062, 0.025)), 0.016, 0.016, 0.003, axis="Y", segs=18)
    add_bmesh_cyl(bm_g, Vector((0, -0.055, 0.025)), 0.012, 0.012, 0.003, axis="Y", segs=18)
    create_bm_obj("OpticPrismLens", bm_g, pal["lens_dark"], smooth=True, bevel_w=0.0)
    save_att("att_optic_prism_2x.glb")

    # 4. 1-4x LPVO Scope
    reset_scene(); pal = make_weapon_palette(tex_map)
    if (qdir / "q-guns50-scope-1.glb").exists():
        _import_cc0_att(qdir / "q-guns50-scope-1.glb", "OpticLPVO_Base", 0.195, pal, "receiver", z_offset=0.004, y_shift=0.015)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, 0.010, 0.006)), Vector((0.024, 0.105, 0.012)))
    add_bmesh_cyl(bm, Vector((0, -0.048, 0.028)), 0.016, 0.016, 0.012, axis="Y", segs=16)
    add_bmesh_box(bm, Vector((0.017, -0.048, 0.036)), Vector((0.005, 0.006, 0.016)), rot_xyz=(0, 0, -0.45))
    create_bm_obj("OpticLPVO_Mount", bm, pal["accent"], smooth=False, bevel_w=0.0006)
    save_att("att_optic_lpvo_4x.glb")

    # 5. 3-6x Sniper Scope
    reset_scene(); pal = make_weapon_palette(tex_map)
    if (qdir / "q-guns50-scope-2.glb").exists():
        _import_cc0_att(qdir / "q-guns50-scope-2.glb", "OpticSniper_Base", 0.255, pal, "receiver", z_offset=0.004, y_shift=0.030)
    bm = bmesh.new()
    add_bmesh_cyl(bm, Vector((0, 0.145, 0.028)), 0.024, 0.021, 0.055, axis="Y", segs=22)
    add_bmesh_cyl(bm, Vector((0, 0.010, 0.052)), 0.0085, 0.0085, 0.018, axis="Z", segs=14)
    add_bmesh_cyl(bm, Vector((0.022, 0.010, 0.028)), 0.008, 0.008, 0.015, axis="X", segs=14)
    create_bm_obj("OpticSniper_Turrets", bm, pal["accent"], smooth=True, bevel_w=0.0)
    bm_g = bmesh.new()
    add_bmesh_cyl(bm_g, Vector((0, 0.172, 0.028)), 0.021, 0.021, 0.003, axis="Y", segs=20)
    create_bm_obj("OpticSniper_Lens", bm_g, pal["lens_dark"], smooth=True, bevel_w=0.0)
    save_att("att_optic_sniper_6x.glb")

    # 6. Dual-Chamber Muzzle Brake
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_cyl(bm, Vector((0, 0.008, 0)), 0.0105, 0.0105, 0.018, axis="Y", segs=16)
    add_bmesh_box(bm, Vector((0, 0.032, 0)), Vector((0.022, 0.044, 0.018)))
    add_bmesh_box(bm, Vector((0, 0.022, 0)), Vector((0.026, 0.009, 0.010)))
    add_bmesh_box(bm, Vector((0, 0.040, 0)), Vector((0.026, 0.009, 0.010)))
    create_bm_obj("MuzzleBrake", bm, pal["barrel"], bevel_w=0.001)
    save_att("att_muzzle_brake.glb")

    # 7. Multi-Slot Compensator
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_cyl(bm, Vector((0, 0.026, 0)), 0.0115, 0.0115, 0.052, axis="Y", segs=18)
    for ky in [0.016, 0.028, 0.040]:
        add_bmesh_box(bm, Vector((0, ky, 0.009)), Vector((0.014, 0.005, 0.006)))
    create_bm_obj("MuzzleComp", bm, pal["receiver"], smooth=True, bevel_w=0.0)
    bm_a = bmesh.new()
    add_bmesh_cyl(bm_a, Vector((0, 0.005, 0)), 0.0125, 0.0125, 0.008, axis="Y", segs=16)
    create_bm_obj("MuzzleCompCollar", bm_a, pal["accent"], smooth=True, bevel_w=0.0)
    save_att("att_muzzle_comp.glb")

    # 8. Titanium Suppressor (Strictly coaxial Z=0 with barrel bore!)
    reset_scene(); pal = make_weapon_palette(tex_map)
    if (qdir / "q-guns50-silencer-1.glb").exists():
        sup_o = _import_cc0_att(qdir / "q-guns50-silencer-1.glb", "MuzzleSuppressor_Base", 0.145, pal, "barrel", z_offset=0.0, y_shift=0.072)
        sverts = [v.co for v in sup_o.data.vertices]
        cz_sup = (min(v.z for v in sverts) + max(v.z for v in sverts)) * 0.5
        for v in sup_o.data.vertices:
            v.co.z -= cz_sup
        sup_o.data.update()
    bm = bmesh.new()
    add_bmesh_cyl(bm, Vector((0, 0.012, 0)), 0.016, 0.014, 0.022, axis="Y", segs=20)
    create_bm_obj("MuzzleSuppressor_QD", bm, pal["accent"], smooth=True, bevel_w=0.0)
    save_att("att_muzzle_suppressor.glb")

    # 9. 12G Choke
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_cyl(bm, Vector((0, 0.024, 0)), 0.0135, 0.0125, 0.048, axis="Y", segs=20)
    add_bmesh_cyl(bm, Vector((0, 0.044, 0)), 0.0145, 0.0145, 0.010, axis="Y", segs=12)
    create_bm_obj("MuzzleChoke", bm, pal["barrel"], smooth=True, bevel_w=0.0)
    save_att("att_muzzle_choke.glb")

    # 10. CQB Shroud
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, -0.015, 0)), Vector((0.038, 0.115, 0.044)))
    create_bm_obj("BarrelCQB", bm, pal["polymer"], bevel_w=0.0025)
    bm_a = bmesh.new()
    add_bmesh_box(bm_a, Vector((0, -0.015, 0.023)), Vector((0.022, 0.108, 0.005)))
    create_bm_obj("BarrelCQB_Rail", bm_a, pal["accent"], bevel_w=0.0006)
    save_att("att_barrel_cqb.glb")

    # 11. Heavy Fluted Match Barrel
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, 0.025, 0)), Vector((0.036, 0.145, 0.040)))
    create_bm_obj("BarrelMatch_Shroud", bm, pal["receiver"], bevel_w=0.002)
    bm_b = bmesh.new()
    add_bmesh_cyl(bm_b, Vector((0, 0.145, 0)), 0.0095, 0.0110, 0.185, axis="Y", segs=20)
    create_bm_obj("BarrelMatch_Tube", bm_b, pal["chrome"], smooth=True, bevel_w=0.0)
    save_att("att_barrel_match.glb")

    # 12. 12G Rifled Slug Barrel
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_cyl(bm, Vector((0, 0.110, 0.004)), 0.0125, 0.0138, 0.240, axis="Y", segs=20)
    add_bmesh_box(bm, Vector((0, 0.085, 0.016)), Vector((0.014, 0.190, 0.006)))
    create_bm_obj("BarrelSlug", bm, pal["barrel"], smooth=True, bevel_w=0.0)
    save_att("att_barrel_slug.glb")

    # 13. Angled Foregrip
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, 0, -0.005)), Vector((0.026, 0.098, 0.010)))
    add_bmesh_box(bm, Vector((0, 0.006, -0.024)), Vector((0.024, 0.072, 0.020)), rot_xyz=(-0.38, 0, 0))
    add_bmesh_box(bm, Vector((0, -0.034, -0.018)), Vector((0.025, 0.016, 0.022)))
    create_bm_obj("GripAngled", bm, pal["polymer"], bevel_w=0.002)
    save_att("att_grip_angled.glb")

    # 14. Vertical Grip
    reset_scene(); pal = make_weapon_palette(tex_map)
    if (qdir / "q-guns50-grip.glb").exists():
        _import_cc0_att(qdir / "q-guns50-grip.glb", "GripVert_CC0", 0.096, pal, "polymer", z_offset=-0.098, axis="Z")
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, 0, -0.005)), Vector((0.026, 0.044, 0.012)))
    create_bm_obj("GripVert_Clamp", bm, pal["receiver"], bevel_w=0.001)
    save_att("att_grip_vertical.glb")

    # 15. Heavy Bipod
    reset_scene(); pal = make_weapon_palette(tex_map)
    if (qdir / "q-guns50-bipod.glb").exists():
        _import_cc0_att(qdir / "q-guns50-bipod.glb", "GripBipod_CC0", 0.135, pal, "barrel", z_offset=-0.135, axis="Z")
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, 0, -0.006)), Vector((0.032, 0.048, 0.014)))
    create_bm_obj("GripBipod_Mount", bm, pal["receiver"], bevel_w=0.001)
    save_att("att_grip_bipod.glb")

    # 16. Fast-Pull Mag
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, 0.004, -0.046)), Vector((0.024, 0.052, 0.098)), rot_xyz=(0.10, 0, 0))
    create_bm_obj("MagFast_Body", bm, pal["polymer"], bevel_w=0.0015)
    bm_a = bmesh.new()
    add_bmesh_box(bm_a, Vector((0, 0.010, -0.096)), Vector((0.027, 0.056, 0.014)))
    add_bmesh_box(bm_a, Vector((0, 0.010, -0.114)), Vector((0.018, 0.008, 0.024)))
    create_bm_obj("MagFast_Loop", bm_a, pal["accent"], bevel_w=0.001)
    save_att("att_mag_fast.glb")

    # 17. Extended Mag
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, 0.006, -0.068)), Vector((0.025, 0.056, 0.142)), rot_xyz=(0.14, 0, 0))
    add_bmesh_box(bm, Vector((0, 0.016, -0.138)), Vector((0.029, 0.060, 0.016)))
    create_bm_obj("MagExt", bm, pal["mag"], bevel_w=0.0015)
    save_att("att_mag_ext.glb")

    # 18. Dual Drum Mag
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, 0, -0.030)), Vector((0.026, 0.054, 0.060)))
    add_bmesh_cyl(bm, Vector((-0.042, 0.004, -0.072)), 0.044, 0.044, 0.052, axis="Y", segs=22)
    add_bmesh_cyl(bm, Vector((0.042, 0.004, -0.072)), 0.044, 0.044, 0.052, axis="Y", segs=22)
    create_bm_obj("MagDrum", bm, pal["polymer"], smooth=True, bevel_w=0.0)
    bm_a = bmesh.new()
    add_bmesh_cyl(bm_a, Vector((-0.042, 0.031, -0.072)), 0.016, 0.016, 0.005, axis="Y", segs=16)
    add_bmesh_cyl(bm_a, Vector((0.042, 0.031, -0.072)), 0.016, 0.016, 0.005, axis="Y", segs=16)
    create_bm_obj("MagDrum_Caps", bm_a, pal["accent"], smooth=True, bevel_w=0.0)
    save_att("att_mag_drum.glb")

    # 19. Skeleton Stock
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, -0.078, 0.014)), Vector((0.018, 0.155, 0.014)))
    add_bmesh_box(bm, Vector((0, -0.082, -0.036)), Vector((0.014, 0.158, 0.012)), rot_xyz=(-0.22, 0, 0))
    add_bmesh_box(bm, Vector((0, -0.152, -0.024)), Vector((0.024, 0.016, 0.098)))
    create_bm_obj("StockSkeleton", bm, pal["receiver"], bevel_w=0.0015)
    save_att("att_stock_skeleton.glb")

    # 20. Ergonomic Stock
    reset_scene(); pal = make_weapon_palette(tex_map)
    if (qdir / "q-guns50-stock.glb").exists():
        _import_cc0_att(qdir / "q-guns50-stock.glb", "StockErgo_CC0", 0.168, pal, "polymer", z_offset=-0.068, y_shift=-0.082)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, -0.076, 0.024)), Vector((0.030, 0.088, 0.014)))
    create_bm_obj("StockErgo_Cheek", bm, pal["accent"], bevel_w=0.002)
    save_att("att_stock_ergo.glb")

    # 21. Precision Stock
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0, -0.095, 0.004)), Vector((0.030, 0.185, 0.044)))
    add_bmesh_box(bm, Vector((0, -0.182, -0.022)), Vector((0.034, 0.022, 0.112)))
    add_bmesh_box(bm, Vector((0, -0.095, 0.030)), Vector((0.034, 0.096, 0.016)))
    create_bm_obj("StockPrecision", bm, pal["receiver"], bevel_w=0.002)
    bm_a = bmesh.new()
    add_bmesh_cyl(bm_a, Vector((0, -0.145, -0.042)), 0.009, 0.009, 0.050, axis="Z", segs=14)
    create_bm_obj("StockPrecision_Knob", bm_a, pal["accent"], smooth=True, bevel_w=0.0)
    save_att("att_stock_precision.glb")

    # 22. Red Laser Box
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0.012, 0.0, 0.0)), Vector((0.026, 0.072, 0.022)))
    create_bm_obj("TacLaserRed_Box", bm, pal["receiver"], bevel_w=0.0012)
    bm_e = bmesh.new()
    add_bmesh_cyl(bm_e, Vector((0.014, 0.037, 0.002)), 0.0045, 0.0045, 0.004, axis="Y", segs=14)
    create_bm_obj("TacLaserRed_Emitter", bm_e, pal["emitter_red"], smooth=True, bevel_w=0.0)
    save_att("att_tac_laser_red.glb")

    # 23. Green Laser Box
    reset_scene(); pal = make_weapon_palette(tex_map)
    bm = bmesh.new()
    add_bmesh_box(bm, Vector((0.012, 0.0, 0.0)), Vector((0.028, 0.078, 0.024)))
    create_bm_obj("TacLaserGreen_Box", bm, pal["polymer"], bevel_w=0.0012)
    bm_e = bmesh.new()
    add_bmesh_cyl(bm_e, Vector((0.014, 0.040, 0.002)), 0.005, 0.005, 0.004, axis="Y", segs=14)
    create_bm_obj("TacLaserGreen_Emitter", bm_e, pal["emitter_green"], smooth=True, bevel_w=0.0)
    save_att("att_tac_laser_green.glb")

    # 24. Tactical Flashlight
    reset_scene(); pal = make_weapon_palette(tex_map)
    if (qdir / "q-guns50-flashlight.glb").exists():
        _import_cc0_att(qdir / "q-guns50-flashlight.glb", "TacFlashlight_CC0", 0.088, pal, "receiver", z_offset=-0.012, y_shift=0.004)
        bpy.data.objects["TacFlashlight_CC0"].location.x = 0.014
    bm_l = bmesh.new()
    add_bmesh_cyl(bm_l, Vector((0.014, 0.048, 0.0)), 0.010, 0.010, 0.004, axis="Y", segs=16)
    create_bm_obj("TacFlashlight_Lens", bm_l, pal["lamp_lens"], smooth=True, bevel_w=0.0)
    save_att("att_tac_flashlight.glb")

    return built


def render_preview_sheet(preview_dir: Path) -> None:
    """Render full-frame studio showcase of all 5 firearms (left: stock, right: kitted with scope+suppressor+grip+laser!)."""
    preview_dir.mkdir(parents=True, exist_ok=True)
    reset_scene()
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 920
    scene.render.filepath = str(preview_dir / "gunsmith_weapons_sheet.png")

    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.045, 0.065, 0.088, 1.0)
        bg.inputs["Strength"].default_value = 1.0

    for lname, loc, energy, col in [
        ("KeyLight", (3.2, 0.1, 2.2), 260.0, (0.95, 0.98, 1.0)),
        ("RimLight", (-2.4, -0.4, 2.0), 190.0, (0.48, 0.88, 1.0)),
        ("FillLight", (2.4, 0.0, -1.0), 95.0, (1.0, 0.88, 0.70)),
    ]:
        ld = bpy.data.lights.new(lname, type="AREA")
        ld.energy = energy
        ld.size = 2.2
        ld.color = col
        lo = bpy.data.objects.new(lname, ld)
        lo.location = loc
        lo.rotation_euler = (Vector((0.0, 0.0, 0.42)) - lo.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lo)

    layout = [
        ("ys04_carbine", (0.0, -0.52, 0.72), [("Socket_Optic", "att_optic_holo.glb"), ("Socket_Muzzle", "att_muzzle_suppressor.glb"), ("Socket_Grip", "att_grip_angled.glb"), ("Socket_Tactical", "att_tac_laser_green.glb")]),
        ("qx9_smg", (0.0, 0.50, 0.72), [("Socket_Optic", "att_optic_red_dot.glb"), ("Socket_Muzzle", "att_muzzle_comp.glb"), ("Socket_Grip", "att_grip_vertical.glb")]),
        ("ls12_dmr", (0.0, -0.52, 0.36), [("Socket_Optic", "att_optic_sniper_6x.glb"), ("Socket_Muzzle", "att_muzzle_brake.glb"), ("Socket_Grip", "att_grip_bipod.glb")]),
        ("th87_shotgun", (0.0, 0.50, 0.36), [("Socket_Optic", "att_optic_prism_2x.glb"), ("Socket_Muzzle", "att_muzzle_choke.glb"), ("Socket_Tactical", "att_tac_flashlight.glb")]),
        ("qsz92_pistol", (0.0, 0.0, 0.02), [("Socket_Optic", "att_optic_red_dot.glb"), ("Socket_Muzzle", "att_muzzle_suppressor.glb"), ("Socket_Tactical", "att_tac_laser_red.glb")]),
    ]
    for wid, loc, atts in layout:
        gp = WEAPONS_OUT / f"{wid}.glb"
        if not gp.exists():
            continue
        before = set(scene.objects)
        bpy.ops.import_scene.gltf(filepath=str(gp))
        added = [o for o in scene.objects if o not in before]
        holder = bpy.data.objects.new(f"Holder_{wid}", None)
        holder.location = loc
        scene.collection.objects.link(holder)
        sock_map = {}
        for o in added:
            if o.parent is None:
                o.parent = holder
            base_n = o.name.split(".")[0]
            if base_n.startswith("Socket_"):
                sock_map[base_n] = o
        for sname, att_file in atts:
            ap = ATT_OUT / att_file
            if ap.exists() and sname in sock_map:
                b2 = set(scene.objects)
                bpy.ops.import_scene.gltf(filepath=str(ap))
                for ao in [o for o in scene.objects if o not in b2]:
                    if ao.parent is None:
                        ao.parent = sock_map[sname]

    cam_d = bpy.data.cameras.new("PreviewCam")
    cam_d.lens = 50.0
    cam_o = bpy.data.objects.new("PreviewCam", cam_d)
    cam_o.location = Vector((2.65, 0.0, 0.48))
    cam_o.rotation_euler = (Vector((0.0, 0.0, 0.48)) - cam_o.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam_o)
    scene.camera = cam_o
    bpy.ops.render.render(write_still=True)
    print(f"  [preview] rendered -> {scene.render.filepath}")


def main() -> int:
    args = parse_args()
    src_root = Path(args.src_dir).resolve()
    print(f"[1/3] Preparing 512px CC0 PBR weapon textures from {src_root}...")
    tex_map = prepare_pbr_textures(src_root)
    print(f"  -> {len(tex_map)} PBR maps ready in {TEX_OUT}")

    print("[2/3] Building 5 standardized PBR modular firearms...")
    build_all_weapons(src_root, tex_map)

    print("[3/3] Building 24 modular PBR attachments...")
    build_all_attachments(src_root, tex_map)

    if args.preview_dir:
        render_preview_sheet(Path(args.preview_dir).resolve())
    print("DONE: Gunsmith 3D asset build complete!")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
