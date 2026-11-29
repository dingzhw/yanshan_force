"""Build v0.10.0 Yanshan Ecological & Cultural Scenery Upgrade Pack (game/assets/slice/v010_yanshan_props.glb).

Packages 5 lightweight, game-ready, Z=0 grounded PBR meshes reusing Yanshan's existing shared_pbr maps
(near-zero PCK bloat after dedup_glb_textures.py!):
  1. flora_angraecum_orchid  — Smithsonian CC0 Angraecum magdalenae decimated to ~3.6k tris + 512px PBR
  2. lantern_stone_tall      — Sculpted 1.50m East-Asian tall stone lantern (mossy granite PBR + warm glow)
  3. lantern_wood_post       — Sculpted 2.26m cantilevered eaves wooden lantern post (camphor bark + dark iron + warm paper)
  4. lantern_garden_low      — Sculpted 0.72m courtyard low stone lantern (mossy granite PBR + warm glow)
  5. blade_fish_knife        — Poly Haven CC0 wooden-handle steel knife (512px PBR) for camp/hearth prop detail

Usage (Blender 5.3 CLI):
  blender --background --factory-startup --python tools/build_v010_yanshan_props.py -- \
    --orchid <flora_angraecum_orchid.glb> --lanterns <lanterns_final.glb> --knife <blade_fish_knife.glb> \
    [--preview <props_proof.png>]
"""
from __future__ import annotations

import argparse
import math
import shutil
import tempfile
from pathlib import Path
import sys

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
SLICE_DIR = ROOT / "game" / "assets" / "slice"
SHARED_PBR = ROOT / "game" / "assets" / "shared_pbr"
PBR_V097 = ROOT / "game" / "assets" / "pbr_v097"
OUT_GLB = SLICE_DIR / "v010_yanshan_props.glb"


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--orchid", required=True)
    ap.add_argument("--lanterns", required=True)
    ap.add_argument("--knife", required=True)
    ap.add_argument("--out", default=str(OUT_GLB))
    ap.add_argument("--preview", default="")
    return ap.parse_args(argv)


def load_packed_img(path: Path, name: str, colorspace: str) -> bpy.types.Image:
    im = bpy.data.images.load(str(path), check_existing=False)
    im.name = name
    im.colorspace_settings.name = colorspace
    im.pack()
    return im


def make_pbr_tex_mat(name: str, diff_path: Path, norm_path: Path | None, rough_path: Path | None, tint=(1.0, 1.0, 1.0, 1.0), rough_val=0.80, metal_val=0.04) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out_n = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = rough_val
    bsdf.inputs["Metallic"].default_value = metal_val
    nt.links.new(bsdf.outputs["BSDF"], out_n.inputs["Surface"])

    # Box-projected or UV coordinates (lantern meshes may have partial UVs -> use UV if present, safe mapping)
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (1.6, 1.6, 1.6)
    nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])

    td = nt.nodes.new("ShaderNodeTexImage")
    td.image = load_packed_img(diff_path, f"{name}_diff", "sRGB")
    nt.links.new(mp.outputs["Vector"], td.inputs["Vector"])

    if tint != (1.0, 1.0, 1.0, 1.0):
        mx = nt.nodes.new("ShaderNodeMix")
        mx.data_type = "RGBA"
        mx.blend_type = "MULTIPLY"
        mx.inputs["Factor"].default_value = 1.0
        mx.inputs["B"].default_value = tint
        nt.links.new(td.outputs["Color"], mx.inputs["A"])
        nt.links.new(mx.outputs["Result"], bsdf.inputs["Base Color"])
    else:
        nt.links.new(td.outputs["Color"], bsdf.inputs["Base Color"])

    if norm_path and norm_path.exists():
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = load_packed_img(norm_path, f"{name}_norm", "Non-Color")
        nt.links.new(mp.outputs["Vector"], tn.inputs["Vector"])
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = 0.75
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])

    if rough_path and rough_path.exists():
        tr = nt.nodes.new("ShaderNodeTexImage")
        tr.image = load_packed_img(rough_path, f"{name}_rough", "Non-Color")
        nt.links.new(mp.outputs["Vector"], tr.inputs["Vector"])
        nt.links.new(tr.outputs["Color"], bsdf.inputs["Roughness"])

    return mat


def make_solid_mat(name: str, rgba, rough=0.5, metal=0.1, emit=None, emit_strength=0.0) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit is not None:
        bsdf.inputs["Emission Color"].default_value = emit
        bsdf.inputs["Emission Strength"].default_value = emit_strength
    return mat


def center_and_ground(obj: bpy.types.Object):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    pts = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    cx = (min(p.x for p in pts) + max(p.x for p in pts)) * 0.5
    cy = (min(p.y for p in pts) + max(p.y for p in pts)) * 0.5
    minz = min(p.z for p in pts)
    obj.location -= Vector((cx, cy, minz))
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def decimate_obj(obj: bpy.types.Object, ratio: float):
    if ratio >= 0.99:
        return
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    mod = obj.modifiers.new("DecimateProp", type="DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = ratio
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)


def main():
    args = parse_args()
    out_glb = Path(args.out).resolve()
    out_glb.parent.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    exported_objs: list[bpy.types.Object] = []

    # Shared seamless Yanshan PBR materials for lanterns (deduped cleanly into pbr_v097 / shared_pbr!)
    stone_mat = make_pbr_tex_mat(
        "Lantern_MossGranite",
        PBR_V097 / "mossy_rock_diff.jpg",
        PBR_V097 / "mossy_rock_nor.jpg",
        PBR_V097 / "mossy_rock_rough.jpg",
        tint=(0.86, 0.88, 0.84, 1.0),
        rough_val=0.88,
        metal_val=0.02,
    )
    wood_mat = make_pbr_tex_mat(
        "Lantern_CamphorWood",
        SHARED_PBR / "japanese_camphor_bark_diff_512.jpg",
        SHARED_PBR / "japanese_camphor_bark_norm_512.jpg",
        None,
        tint=(0.56, 0.40, 0.28, 1.0),
        rough_val=0.76,
        metal_val=0.04,
    )
    dark_wood_mat = make_pbr_tex_mat(
        "Lantern_DarkCedar",
        SHARED_PBR / "japanese_camphor_bark_diff_512.jpg",
        SHARED_PBR / "japanese_camphor_bark_norm_512.jpg",
        None,
        tint=(0.30, 0.22, 0.16, 1.0),
        rough_val=0.72,
        metal_val=0.05,
    )
    metal_mat = make_solid_mat("Lantern_WroughtIron", (0.12, 0.13, 0.15, 1.0), rough=0.42, metal=0.78)
    paper_mat = make_solid_mat("Lantern_WarmPaper", (0.98, 0.88, 0.65, 1.0), rough=0.55, metal=0.0, emit=(1.0, 0.78, 0.40, 1.0), emit_strength=1.85)
    core_emit_mat = make_solid_mat("Lantern_FlameCore", (1.0, 0.90, 0.58, 1.0), rough=0.35, metal=0.0, emit=(1.0, 0.82, 0.42, 1.0), emit_strength=3.2)

    # 1. Import 3 selected lanterns from lanterns_final.glb
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(Path(args.lanterns).resolve()))
    imported = [o for o in bpy.data.objects if o not in before]
    keep_lanterns = {
        "lantern_tall": ("lantern_stone_tall", 0.45),
        "lamp.002": ("lantern_wood_post", 0.48),
        "lantern_small": ("lantern_garden_low", 0.22),
    }
    for o in imported:
        if o.type == "MESH" and o.name in keep_lanterns:
            new_name, dec_r = keep_lanterns[o.name]
            o.parent = None
            o.name = new_name
            o.data.name = new_name + "_Mesh"
            # Reassign procedural/empty glTF material slots to rich Yanshan PBR!
            for si, sm in enumerate(o.data.materials):
                sname = sm.name.lower() if sm else ""
                if "emission" in sname:
                    o.data.materials[si] = core_emit_mat
                elif "translucent" in sname:
                    o.data.materials[si] = paper_mat
                elif "metal" in sname:
                    o.data.materials[si] = metal_mat
                elif "wood.dark" in sname:
                    o.data.materials[si] = dark_wood_mat
                elif "wood" in sname:
                    o.data.materials[si] = wood_mat
                else:
                    o.data.materials[si] = stone_mat
            center_and_ground(o)
            decimate_obj(o, dec_r)
            # Always rebuild clean uniform UV projection so seamless PBR maps wrap evenly with ZERO black atlas seams!
            bpy.ops.object.select_all(action="DESELECT")
            o.select_set(True)
            bpy.context.view_layer.objects.active = o
            if not o.data.uv_layers:
                o.data.uv_layers.new(name="UVMap")
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.01)
            bpy.ops.object.mode_set(mode="OBJECT")
            exported_objs.append(o)
            print(f"[PROP] {new_name:22s}: polys={len(o.data.polygons):5d}, dims={tuple(round(v,2) for v in o.dimensions)}")
        else:
            bpy.data.objects.remove(o, do_unlink=True)

    # 2. Import Smithsonian CC0 Angraecum orchid & decimate to ~3.6k tris + 512px PBR
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(Path(args.orchid).resolve()))
    orchid_objs = [o for o in bpy.data.objects if o not in before]
    orchid_m = next(o for o in orchid_objs if o.type == "MESH")
    for o in orchid_objs:
        if o != orchid_m:
            bpy.data.objects.remove(o, do_unlink=True)
    orchid_m.parent = None
    orchid_m.name = "flora_angraecum_orchid"
    orchid_m.data.name = "flora_angraecum_orchid_Mesh"
    decimate_obj(orchid_m, 0.35)
    center_and_ground(orchid_m)
    # Downscale orchid textures to 512px for lightweight full-map batching
    for mat in orchid_m.data.materials:
        if mat and mat.node_tree:
            for n in mat.node_tree.nodes:
                if n.type == "TEX_IMAGE" and n.image and max(n.image.size[0], n.image.size[1]) > 512:
                    n.image.scale(512, 512)
                    n.image.pack()
    exported_objs.append(orchid_m)
    print(f"[PROP] flora_angraecum_orchid: polys={len(orchid_m.data.polygons):5d}, dims={tuple(round(v,2) for v in orchid_m.dimensions)}")

    # 3. Import Poly Haven CC0 Fish Knife & join into single grounded prop (512px PBR)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(Path(args.knife).resolve()))
    knife_objs = [o for o in bpy.data.objects if o not in before]
    knife_meshes = [o for o in knife_objs if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for km in knife_meshes:
        km.select_set(True)
    bpy.context.view_layer.objects.active = knife_meshes[0]
    if len(knife_meshes) > 1:
        bpy.ops.object.join()
    knife_m = bpy.context.active_object
    for o in list(bpy.data.objects):
        if o not in exported_objs and o != knife_m:
            bpy.data.objects.remove(o, do_unlink=True)
    knife_m.parent = None
    knife_m.name = "blade_fish_knife"
    knife_m.data.name = "blade_fish_knife_Mesh"
    # Lay knife flat horizontally on table (rotate 90 deg X) and ground Z=0
    knife_m.rotation_euler = (math.pi * 0.5, 0.0, 0.0)
    center_and_ground(knife_m)
    for mat in knife_m.data.materials:
        if mat and mat.node_tree:
            for n in mat.node_tree.nodes:
                if n.type == "TEX_IMAGE" and n.image and max(n.image.size[0], n.image.size[1]) > 512:
                    n.image.scale(512, 512)
                    n.image.pack()
    exported_objs.append(knife_m)
    print(f"[PROP] blade_fish_knife      : polys={len(knife_m.data.polygons):5d}, dims={tuple(round(v,2) for v in knife_m.dimensions)}")

    # Export all 5 props cleanly at origin (0,0,0) in one multi-prop kit GLB
    bpy.ops.object.select_all(action="DESELECT")
    for o in exported_objs:
        o.location = Vector((0.0, 0.0, 0.0))
        o.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_glb),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_materials="EXPORT",
        export_image_format="JPEG",
        export_jpeg_quality=88,
    )
    _strip_glb_jpeg_icc(out_glb)
    print(f"[EXPORT] {out_glb} ({out_glb.stat().st_size / 1024.0:.1f} KB)")

    # Optional lineup studio proof render
    if args.preview:
        prev_p = Path(args.preview).resolve()
        prev_p.parent.mkdir(parents=True, exist_ok=True)
        xs = [-2.1, -0.95, 0.15, 1.15, 2.05]
        for o, x in zip(exported_objs, xs):
            o.location.x = x
            if o.name == "blade_fish_knife":
                o.scale = (2.8, 2.8, 2.8)
                o.location.z = 0.22
        scene = bpy.context.scene
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = 18
        scene.render.resolution_x = 960
        scene.render.resolution_y = 480
        scene.view_settings.view_transform = "Standard"
        scene.world = bpy.data.worlds.new("PropProofW")
        scene.world.use_nodes = True
        bg = scene.world.node_tree.nodes.get("Background")
        if bg:
            bg.inputs[0].default_value = (0.14, 0.18, 0.22, 1.0)
            bg.inputs[1].default_value = 0.9
        bpy.ops.mesh.primitive_plane_add(size=12.0, location=(0, 0, 0))
        gnd = bpy.context.active_object
        gnd.data.materials.append(make_solid_mat("Floor", (0.18, 0.24, 0.18, 1.0), rough=0.88, metal=0.0))
        ld = bpy.data.lights.new("Sun", type="SUN")
        ld.energy = 2.8
        lo = bpy.data.objects.new("Sun", ld)
        lo.rotation_euler = (math.radians(46), 0.0, math.radians(-28))
        scene.collection.objects.link(lo)
        cd = bpy.data.cameras.new("Cam")
        cd.lens = 45.0
        co = bpy.data.objects.new("Cam", cd)
        co.location = Vector((0.0, -6.9, 2.05))
        co.rotation_euler = (Vector((0.0, 0.0, 0.95)) - co.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(co)
        scene.camera = co
        scene.render.filepath = str(prev_p)
        bpy.ops.render.render(write_still=True)
        print(f"[PREVIEW] Saved props lineup proof: {prev_p}")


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
