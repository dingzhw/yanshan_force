"""Build v0.10.0_dev2 Jingtang Primary School 3D Campus + Township Street Shops + Standalone 2F Classroom GLBs.

Outputs TWO clean, Z-fighting-free GLBs:
  1) game/assets/slice/v010_jingtang_campus.glb:
       - jt_school_gate          : Modern non-Jiangnan gate + security guardhouse + crimson-gold plaque
       - jt_main_building        : Tall 4-story orange-small-tile Main Teaching Building with realistic 1F LOBBY
                                   (ZERO coplanar Z-fighting floor!), Honor Wall, and Left/Right ascending STAIRWELLS!
       - jt_annex_2f             : Low 2-story Science/Lab Annex behind Main Building
       - jt_annex_1f_hall        : Low 1-story Honor/Activity Hall behind Main Building
       - jt_annex_1f_sports      : Low 1-story Sports Equipment Annex
       - jt_flagpole_plaza       : Flag-raising dais & red flag
       - jt_basketball_hoop      : Outdoor basketball stanchion
       - jt_campus_noticeboard   : Campus bulletin board
       - jt_word_target_stand    : Playground shooting race target stand
       - jt_township_shops_row   : Authentic 74m-wide row of 8 SIDE-BY-SIDE 2-story Chinese county-town shops
                                   (Bookstore, Mini-Mart, Hardware, Courier, Breakfast, Pharmacy, Barbershop, E-Bike Repair)
                                   complete with awnings, rolling shutters, AC units, courier parcel stacks & barber pole!
       - jt_township_block_bg    : Low county-town residential buildings framing East/West/North beyond campus walls
       - jt_street_lamp          : Chinese roadside streetlamp + traffic sign ('前方学校 减速慢行')
       - jt_commuter_ebike       : Parked county-town e-bike / student bicycle
  2) game/assets/slice/v010_jingtang_classroom.glb:
       - jt_standalone_classroom : Bright, spacious, Z-fighting-free separately loaded 2F Grade-5(1) Classroom interior
                                   with terrazzo tile floor, 4x4 wooden student desks & chairs, teacher podium,
                                   East-wall 3D Green Chalkboard, West-wall Rear English Corner Blackboard Newspaper,
                                   4 tall sunlit south windows, ceiling fans & fluorescent lamps, bookshelves & front/rear doors!
"""
from __future__ import annotations

import argparse
import json
import math
import struct
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
SLICE_DIR = ROOT / "game" / "assets" / "slice"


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


def load_img(path: Path, colorspace: str = "sRGB"):
    im = bpy.data.images.load(str(path), check_existing=True)
    im.colorspace_settings.name = colorspace
    im.pack()
    return im


def make_pbr_mat(name: str, diff_path: Path, norm_path: Path | None = None, rough_path: Path | None = None,
                 rough_val: float = 0.52, metal_val: float = 0.0, uv_scale: float = 1.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Metallic"].default_value = metal_val
    bsdf.inputs["Roughness"].default_value = rough_val

    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (uv_scale, uv_scale, uv_scale)
    nt.links.new(tc.outputs["UV"], mp.inputs["Vector"])

    td = nt.nodes.new("ShaderNodeTexImage")
    td.image = load_img(diff_path, "sRGB")
    nt.links.new(mp.outputs["Vector"], td.inputs["Vector"])
    nt.links.new(td.outputs["Color"], bsdf.inputs["Base Color"])

    if rough_path and rough_path.exists():
        tr = nt.nodes.new("ShaderNodeTexImage")
        tr.image = load_img(rough_path, "Non-Color")
        nt.links.new(mp.outputs["Vector"], tr.inputs["Vector"])
        nt.links.new(tr.outputs["Color"], bsdf.inputs["Roughness"])

    if norm_path and norm_path.exists():
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = load_img(norm_path, "Non-Color")
        nt.links.new(mp.outputs["Vector"], tn.inputs["Vector"])
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = 0.72
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def make_solid_mat(name: str, rgba, rough: float = 0.55, metal: float = 0.0, emit=None, emit_s: float = 0.0):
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
        self.uv_layer = self.bm.loops.layers.uv.new("UVMap")

    def add_box(self, center, size, mat_idx: int = 0, uv_tile_m: float = 3.2, exact_uv_face: str | None = None):
        cx, cy, cz = center
        sx, sy, sz = size
        ret = bmesh.ops.create_cube(self.bm, size=1.0)
        verts = ret["verts"]
        mat_s = Matrix.Translation((cx, cy, cz)) @ Matrix.Diagonal((sx, sy, sz, 1.0))
        bmesh.ops.transform(self.bm, matrix=mat_s, verts=verts)
        vset = set(verts)
        for f in self.bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = mat_idx
                f.smooth = False
                n = f.normal
                for lp in f.loops:
                    co = lp.vert.co
                    if exact_uv_face == "south" and n.y < -0.5:
                        u = (co.x - (cx - sx * 0.5)) / max(1e-4, sx)
                        v = (co.z - (cz - sz * 0.5)) / max(1e-4, sz)
                    elif exact_uv_face == "north" and n.y > 0.5:
                        u = ((cx + sx * 0.5) - co.x) / max(1e-4, sx)
                        v = (co.z - (cz - sz * 0.5)) / max(1e-4, sz)
                    elif exact_uv_face == "west" and n.x < -0.5:
                        u = ((cy + sy * 0.5) - co.y) / max(1e-4, sy)
                        v = (co.z - (cz - sz * 0.5)) / max(1e-4, sz)
                    elif exact_uv_face == "east" and n.x > 0.5:
                        u = (co.y - (cy - sy * 0.5)) / max(1e-4, sy)
                        v = (co.z - (cz - sz * 0.5)) / max(1e-4, sz)
                    elif abs(n.z) > 0.7:
                        u = co.x / uv_tile_m
                        v = co.y / uv_tile_m
                    elif abs(n.x) > 0.7:
                        u = co.y / uv_tile_m
                        v = co.z / uv_tile_m
                    else:
                        u = co.x / uv_tile_m
                        v = co.z / uv_tile_m
                    lp[self.uv_layer].uv = (u, v)

    def add_cylinder(self, center, radius_bottom, radius_top, height, segs: int = 16, mat_idx: int = 0):
        ret = bmesh.ops.create_cone(
            self.bm, cap_ends=True, cap_tris=False, segments=segs,
            radius1=radius_bottom, radius2=radius_top, depth=height,
            matrix=Matrix.Translation(center),
        )
        vset = set(ret["verts"])
        for f in self.bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = mat_idx
                f.smooth = True
                for lp in f.loops:
                    co = lp.vert.co
                    lp[self.uv_layer].uv = (co.x * 0.5, co.z * 0.5)

    def finalize(self) -> bpy.types.Object:
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        me = bpy.data.meshes.new(self.name + "_Mesh")
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.materials:
            me.materials.append(m)
        obj = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(obj)
        return obj


def build_campus_assets(out_glb: Path, classroom_glb: Path, preview_png: Path | None):
    bpy.ops.wm.read_factory_settings(use_empty=True)

    M_ORANGE_TILE = 0
    M_CREAM_TILE = 1
    M_CONCRETE = 2
    M_GLASS = 3
    M_ALU_WHITE = 4
    M_STEEL = 5
    M_WOOD = 6
    M_INT_WALL = 7
    M_TERRAZZO = 8
    M_RED_ACCENT = 9
    M_SIGN_GATE = 10
    M_CHALKBOARD = 11
    M_BULLETIN = 12
    M_ROOF_TERRA = 13
    M_SKY_ACCENT = 14
    M_GOLD_CLOCK = 15
    M_HONOR_WALL = 16
    M_ROAD_SIGN = 17
    M_REAR_BOARD = 18
    M_STAIR_GRAY = 19
    M_AWNING_BLUE = 20
    M_AWNING_RED = 21
    M_AWNING_GREEN = 22
    M_PARCEL_BROWN = 23
    M_DARK_TIRE = 24
    M_PLANT_GREEN = 25
    # Shop signboards 26..33
    M_SHOP_BASE = 26

    mats = [
        make_pbr_mat("JT_OrangeSmallTile", SLICE_DIR / "jingtang_orange_tile_albedo.jpg",
                     SLICE_DIR / "jingtang_orange_tile_normal.jpg", SLICE_DIR / "jingtang_orange_tile_rough.jpg",
                     rough_val=0.44, metal_val=0.02),
        make_pbr_mat("JT_CreamSmallTile", SLICE_DIR / "jingtang_cream_tile_albedo.jpg", rough_val=0.48),
        make_solid_mat("JT_ConcreteBase", (0.58, 0.57, 0.55, 1.0), rough=0.86),
        make_solid_mat("JT_WindowGlass", (0.28, 0.54, 0.72, 1.0), rough=0.14, metal=0.22),
        make_solid_mat("JT_AluWhite", (0.92, 0.93, 0.94, 1.0), rough=0.36, metal=0.18),
        make_solid_mat("JT_StainlessSteel", (0.74, 0.77, 0.80, 1.0), rough=0.28, metal=0.82),
        make_solid_mat("JT_ClassroomWood", (0.68, 0.48, 0.28, 1.0), rough=0.58),
        make_solid_mat("JT_InteriorWall", (0.94, 0.92, 0.86, 1.0), rough=0.84),
        make_pbr_mat("JT_TerrazzoFloor", SLICE_DIR / "jingtang_terrazzo_floor.jpg", rough_val=0.68),
        make_solid_mat("JT_CampusRed", (0.76, 0.16, 0.14, 1.0), rough=0.45, metal=0.05),
        make_pbr_mat("JT_GateSign", SLICE_DIR / "jingtang_gate_sign.png", rough_val=0.38),
        make_pbr_mat("JT_Chalkboard", SLICE_DIR / "jingtang_chalkboard.png", rough_val=0.78),
        make_pbr_mat("JT_Bulletin", SLICE_DIR / "jingtang_bulletin.png", rough_val=0.45),
        make_solid_mat("JT_TerracottaRoof", (0.72, 0.32, 0.18, 1.0), rough=0.62, metal=0.08),
        make_solid_mat("JT_SkyBluePaint", (0.20, 0.60, 0.86, 1.0), rough=0.40, metal=0.10),
        make_solid_mat("JT_ClockFace", (0.98, 0.94, 0.80, 1.0), rough=0.32, emit=(1.0, 0.92, 0.70, 1.0), emit_s=0.45),
        make_pbr_mat("JT_HonorWall", SLICE_DIR / "jingtang_honor_wall.png", rough_val=0.42),
        make_pbr_mat("JT_RoadSign", SLICE_DIR / "jingtang_road_sign.png", rough_val=0.38),
        make_pbr_mat("JT_RearBoard", SLICE_DIR / "jingtang_rear_board.png", rough_val=0.78),
        make_solid_mat("JT_StairConcrete", (0.68, 0.68, 0.66, 1.0), rough=0.84),
        make_solid_mat("JT_AwningBlue", (0.16, 0.44, 0.76, 1.0), rough=0.66),
        make_solid_mat("JT_AwningRed", (0.78, 0.22, 0.18, 1.0), rough=0.66),
        make_solid_mat("JT_AwningGreen", (0.14, 0.56, 0.34, 1.0), rough=0.66),
        make_solid_mat("JT_ParcelCardboard", (0.68, 0.52, 0.32, 1.0), rough=0.86),
        make_solid_mat("JT_DarkRubber", (0.12, 0.13, 0.15, 1.0), rough=0.76),
        make_solid_mat("JT_IndoorPlant", (0.22, 0.56, 0.26, 1.0), rough=0.78),
    ]
    for si in range(8):
        mats.append(make_pbr_mat(f"JT_ShopSign_{si}", SLICE_DIR / f"jingtang_shop_{si}.png", rough_val=0.40))

    exported: list[bpy.types.Object] = []

    # =========================================================================
    # 1) Modern Non-Jiangnan School Gate ('jt_school_gate')
    # =========================================================================
    gb = MeshBuilder("jt_school_gate", mats)
    for sx in (-1.0, 1.0):
        px = sx * 5.2
        gb.add_box((px, 0.0, 0.30), (1.75, 1.75, 0.60), M_CONCRETE)
        gb.add_box((px, 0.0, 2.75), (1.55, 1.55, 4.30), M_ORANGE_TILE, uv_tile_m=2.6)
        gb.add_box((px, 0.0, 5.05), (1.80, 1.80, 0.34), M_CREAM_TILE, uv_tile_m=2.6)
        gb.add_box((px, -0.80, 2.75), (0.22, 0.08, 3.80), M_STEEL)
    gb.add_box((0.0, 0.0, 5.55), (12.8, 1.45, 0.86), M_CREAM_TILE, uv_tile_m=3.0)
    gb.add_box((0.0, 0.0, 6.08), (13.2, 1.65, 0.24), M_ORANGE_TILE, uv_tile_m=2.6)
    gb.add_box((0.0, -0.78, 5.55), (8.4, 0.12, 1.55), M_SIGN_GATE, exact_uv_face="south")
    gb.add_box((0.0, +0.78, 5.55), (8.4, 0.12, 1.55), M_SIGN_GATE, exact_uv_face="north")
    # Guardhouse ('传达室') on right side
    gb.add_box((9.6, 0.6, 0.22), (4.6, 4.0, 0.44), M_CONCRETE)
    gb.add_box((9.6, 0.6, 1.85), (4.4, 3.8, 2.86), M_ORANGE_TILE, uv_tile_m=2.6)
    gb.add_box((9.6, 0.6, 3.42), (4.9, 4.3, 0.30), M_CREAM_TILE, uv_tile_m=2.6)
    gb.add_box((9.6, -1.32, 2.05), (2.8, 0.10, 1.35), M_GLASS)
    gb.add_box((9.6, -1.35, 2.05), (2.96, 0.08, 0.10), M_ALU_WHITE)
    gb.add_box((7.38, 0.6, 1.90), (0.10, 2.2, 1.35), M_GLASS)
    # Left wall wing + stainless bars
    gb.add_box((-9.4, 0.0, 0.65), (6.8, 0.50, 1.30), M_ORANGE_TILE, uv_tile_m=2.6)
    gb.add_box((-9.4, 0.0, 1.36), (7.0, 0.60, 0.14), M_CREAM_TILE, uv_tile_m=2.6)
    for bi in range(11):
        gb.add_cylinder((-6.4 - bi * 0.58, 0.0, 2.05), 0.032, 0.032, 1.28, 8, M_STEEL)
    gb.add_box((-9.4, 0.0, 2.66), (6.6, 0.08, 0.08), M_STEEL)
    gb.add_box((-3.85, 0.0, 0.85), (0.85, 0.42, 1.68), M_STEEL)
    exported.append(gb.finalize())

    # =========================================================================
    # 2) Signature Tall 4-Story Central Main Building ('jt_main_building')
    #    1F Center is a REALISTIC 1F TEACHING BUILDING LOBBY (NOT a classroom!)
    #    with ZERO Z-fighting floor, Central Honor Wall & Left/Right Ascending Stairwells!
    # =========================================================================
    mb = MeshBuilder("jt_main_building", mats)
    # Non-overlapping concrete foundation ONLY under Left & Right solid wings (NEVER overlapping lobby floor!)
    mb.add_box((-11.95, 0.0, 0.08), (8.9, 12.6, 0.16), M_CONCRETE)
    mb.add_box((+11.95, 0.0, 0.08), (8.9, 12.6, 0.16), M_CONCRETE)
    # Single clean 1F Lobby terrazzo tile floor (top at exact Z=0.16m, ZERO coplanar box below!)
    mb.add_box((0.0, 0.0, 0.08), (15.0, 12.2, 0.16), M_TERRAZZO, uv_tile_m=2.4)
    # Gentle low concrete entrance ramp step outside front doorway (Z=0..0.14m, strictly outside Y=-6.1)
    mb.add_box((0.0, -6.55, 0.06), (6.0, 0.90, 0.12), M_CONCRETE)

    # Ground Floor Left & Right solid office wings
    for sx in (-1.0, 1.0):
        wx = sx * 11.75
        mb.add_box((wx, 0.0, 2.00), (8.5, 12.0, 3.68), M_ORANGE_TILE, uv_tile_m=3.0)
        for wy in (-6.02, 6.02):
            for woff in (-2.2, 2.2):
                mb.add_box((wx + woff, wy, 2.15), (2.7, 0.14, 1.75), M_GLASS)
                mb.add_box((wx + woff, wy * 1.005, 1.24), (2.9, 0.18, 0.12), M_ALU_WHITE)
                mb.add_box((wx + woff, wy * 1.005, 3.04), (2.9, 0.18, 0.12), M_ALU_WHITE)

    # 1F Lobby Interior Walls (North back wall, East/West wing interior faces, South open entrance!)
    mb.add_box((0.0, 5.75, 2.00), (15.2, 0.45, 3.68), M_ORANGE_TILE, uv_tile_m=3.0)
    mb.add_box((0.0, 5.44, 2.00), (14.8, 0.12, 3.60), M_INT_WALL)
    mb.add_box((-7.42, 0.0, 2.00), (0.14, 11.2, 3.60), M_INT_WALL)
    mb.add_box((+7.42, 0.0, 2.00), (0.14, 11.2, 3.60), M_INT_WALL)
    # Wide open South entrance (X in [-2.6..+2.6] open!)
    for sx in (-1.0, 1.0):
        mb.add_box((sx * 5.05, -5.75, 2.00), (4.9, 0.45, 3.68), M_ORANGE_TILE, uv_tile_m=3.0)
        mb.add_box((sx * 5.05, -5.44, 2.00), (4.7, 0.12, 3.60), M_INT_WALL)
        mb.add_box((sx * 5.05, -5.82, 2.15), (2.6, 0.34, 1.65), M_GLASS)
    mb.add_box((0.0, -5.75, 3.48), (5.2, 0.48, 0.74), M_ORANGE_TILE, uv_tile_m=3.0)
    mb.add_box((0.0, -6.95, 3.55), (7.0, 2.20, 0.28), M_CREAM_TILE, uv_tile_m=2.6)
    mb.add_box((0.0, -6.95, 3.74), (7.2, 2.30, 0.14), M_ORANGE_TILE, uv_tile_m=2.6)
    for sx in (-3.1, 3.1):
        mb.add_cylinder((sx, -7.85, 1.82), 0.16, 0.16, 3.48, 12, M_CREAM_TILE)

    # 1F Lobby Centerpiece: Large Framed School Honor Wall facing South (-Y) toward entering student!
    mb.add_box((0.0, 5.26, 2.05), (5.6, 0.14, 2.75), M_WOOD)
    mb.add_box((0.0, 5.14, 2.05), (5.25, 0.08, 2.50), M_HONOR_WALL, exact_uv_face="south")
    # Decorative potted campus palms flanking the Honor Wall
    for sx in (-3.25, 3.25):
        mb.add_cylinder((sx, 4.75, 0.48), 0.24, 0.32, 0.62, 12, M_ORANGE_TILE)
        mb.add_cylinder((sx, 4.75, 1.15), 0.42, 0.18, 0.85, 10, M_PLANT_GREEN)

    # Authentic Left (West, X=-5.6) & Right (East, X=+5.6) Ascending Concrete Stairwells to 2F Classroom!
    for sx in (-1.0, 1.0):
        st_x = sx * 5.65
        # 10 rising concrete stair treads heading North (+Y) from Y=-1.6 to Y=+3.4 (Z=0.26..2.26m)
        for step_i in range(10):
            sy = -1.4 + step_i * 0.46
            sz_h = 0.20 + step_i * 0.20
            mb.add_box((st_x, sy, 0.16 + sz_h * 0.5), (2.4, 0.48, sz_h), M_STAIR_GRAY)
        # Upper landing platform connecting toward 2F
        mb.add_box((st_x, 3.95, 2.18), (2.5, 1.9, 0.26), M_STAIR_GRAY)
        # Inner balustrade parapet + stainless steel handrail along stairs
        rail_x = sx * 4.35
        mb.add_box((rail_x, 0.9, 1.15), (0.14, 5.4, 1.95), M_CREAM_TILE, uv_tile_m=2.0)
        mb.add_cylinder((rail_x, 0.9, 2.20), 0.04, 0.04, 0.22, 8, M_STEEL)
        # Stainless door header framing the stairwell entry at Y=-1.75
        mb.add_box((st_x, -1.85, 3.05), (2.6, 0.18, 0.48), M_SKY_ACCENT)

    # Floors 2, 3, and 4 (Tall 4-Story Orange-Tile Facade: Z=3.85..15.20m)
    mb.add_box((0.0, 0.0, 3.88), (32.4, 12.2, 0.32), M_CREAM_TILE, uv_tile_m=3.0)
    for fl in range(3):
        z0 = 4.04 + fl * 3.68
        zc = z0 + 1.72
        mb.add_box((0.0, 0.45, zc), (32.0, 11.1, 3.44), M_ORANGE_TILE, uv_tile_m=3.0)
        mb.add_box((0.0, 0.0, z0 + 3.56), (32.5, 12.4, 0.28), M_CREAM_TILE, uv_tile_m=3.0)
        mb.add_box((0.0, -5.95, z0 + 0.52), (31.8, 0.22, 1.02), M_ORANGE_TILE, uv_tile_m=2.6)
        mb.add_box((0.0, -5.95, z0 + 1.08), (32.0, 0.28, 0.12), M_ALU_WHITE)
        for px in (-15.6, -9.2, -2.8, 2.8, 9.2, 15.6):
            mb.add_box((px, -5.90, zc), (0.48, 0.48, 3.44), M_CREAM_TILE, uv_tile_m=2.6)
        for bx in (-12.4, -7.8, -4.4, 0.0, 4.4, 7.8, 12.4):
            mb.add_box((bx, -5.12, z0 + 1.92), (2.8, 0.14, 1.85), M_GLASS)
            mb.add_box((bx, -5.15, z0 + 1.92), (0.08, 0.16, 1.85), M_ALU_WHITE)
            mb.add_box((bx, -5.15, z0 + 2.38), (2.85, 0.16, 0.08), M_ALU_WHITE)
            mb.add_box((bx, +6.02, z0 + 1.92), (2.8, 0.14, 1.85), M_GLASS)
            mb.add_box((bx, +6.05, z0 + 1.92), (0.08, 0.16, 1.85), M_ALU_WHITE)
        for sx in (-16.02, 16.02):
            mb.add_box((sx, 0.5, z0 + 1.92), (0.14, 4.2, 1.85), M_GLASS)

    # Rooftop parapet + Central Modern Clock Tower Crown
    mb.add_box((0.0, 0.0, 15.62), (32.6, 12.5, 0.72), M_ORANGE_TILE, uv_tile_m=3.0)
    mb.add_box((0.0, 0.0, 16.04), (32.9, 12.8, 0.18), M_CREAM_TILE, uv_tile_m=3.0)
    mb.add_box((0.0, -3.4, 17.05), (7.6, 4.2, 2.20), M_ORANGE_TILE, uv_tile_m=2.8)
    mb.add_box((0.0, -3.4, 18.25), (8.2, 4.6, 0.28), M_CREAM_TILE, uv_tile_m=2.8)
    mb.add_box((0.0, -5.55, 17.05), (1.55, 0.16, 1.55), M_ALU_WHITE)
    mb.add_box((0.0, -5.62, 17.05), (1.32, 0.10, 1.32), M_GOLD_CLOCK)
    mb.add_box((0.0, -5.68, 17.24), (0.08, 0.06, 0.44), M_RED_ACCENT)
    mb.add_box((0.20, -5.68, 17.05), (0.42, 0.06, 0.08), M_RED_ACCENT)
    mb.add_box((0.0, -6.22, 15.62), (7.4, 0.12, 1.28), M_SIGN_GATE, exact_uv_face="south")
    exported.append(mb.finalize())

    # =========================================================================
    # 3) Distributed Low 2-Story Annex ('jt_annex_2f')
    # =========================================================================
    a2 = MeshBuilder("jt_annex_2f", mats)
    a2.add_box((0.0, 0.0, 0.16), (18.4, 9.9, 0.32), M_CONCRETE)
    for fl in range(2):
        z0 = 0.32 + fl * 3.50
        zc = z0 + 1.65
        a2.add_box((0.0, 0.0, zc), (18.0, 9.5, 3.30), M_ORANGE_TILE, uv_tile_m=2.8)
        a2.add_box((0.0, 0.0, z0 + 3.40), (18.4, 9.9, 0.24), M_CREAM_TILE, uv_tile_m=2.8)
        for bx in (-6.2, -2.1, 2.1, 6.2):
            for wy in (-4.78, 4.78):
                a2.add_box((bx, wy, z0 + 1.80), (2.6, 0.14, 1.68), M_GLASS)
                a2.add_box((bx, wy * 1.006, z0 + 1.80), (0.08, 0.16, 1.68), M_ALU_WHITE)
    a2.add_box((0.0, 0.0, 7.66), (18.4, 9.9, 0.56), M_ORANGE_TILE, uv_tile_m=2.8)
    a2.add_box((0.0, 0.0, 8.00), (18.7, 10.2, 0.16), M_CREAM_TILE, uv_tile_m=2.8)
    a2.add_box((0.0, -4.82, 1.45), (2.4, 0.18, 2.30), M_ALU_WHITE)
    a2.add_box((0.0, -4.86, 1.45), (2.1, 0.14, 2.08), M_GLASS)
    a2.add_box((0.0, -5.45, 2.76), (3.4, 1.35, 0.20), M_CREAM_TILE, uv_tile_m=2.4)
    exported.append(a2.finalize())

    # =========================================================================
    # 4) Low 1-Story Activity Hall ('jt_annex_1f_hall')
    # =========================================================================
    a1 = MeshBuilder("jt_annex_1f_hall", mats)
    a1.add_box((0.0, 0.0, 0.16), (16.4, 9.4, 0.32), M_CONCRETE)
    a1.add_box((0.0, 0.0, 2.12), (16.0, 9.0, 3.60), M_ORANGE_TILE, uv_tile_m=2.6)
    a1.add_box((0.0, 0.0, 4.04), (16.6, 9.6, 0.28), M_CREAM_TILE, uv_tile_m=2.6)
    a1.add_box((0.0, 0.0, 4.46), (15.6, 8.6, 0.62), M_ROOF_TERRA, uv_tile_m=3.0)
    for bx in (-5.2, -1.8, 1.8, 5.2):
        for wy in (-4.53, 4.53):
            a1.add_box((bx, wy, 2.15), (2.4, 0.14, 1.75), M_GLASS)
            a1.add_box((bx, wy * 1.006, 2.15), (0.08, 0.16, 1.75), M_ALU_WHITE)
    a1.add_box((0.0, -5.05, 3.15), (4.0, 1.25, 0.22), M_CREAM_TILE, uv_tile_m=2.4)
    exported.append(a1.finalize())

    # =========================================================================
    # 5) Low 1-Story Sports Annex ('jt_annex_1f_sports')
    # =========================================================================
    as1 = MeshBuilder("jt_annex_1f_sports", mats)
    as1.add_box((0.0, 0.0, 0.14), (12.4, 7.9, 0.28), M_CONCRETE)
    as1.add_box((0.0, 0.0, 1.98), (12.0, 7.5, 3.40), M_ORANGE_TILE, uv_tile_m=2.6)
    as1.add_box((0.0, 0.0, 3.80), (12.5, 8.0, 0.26), M_CREAM_TILE, uv_tile_m=2.6)
    as1.add_box((0.0, 0.0, 4.10), (12.2, 7.7, 0.36), M_ORANGE_TILE, uv_tile_m=2.6)
    for dx in (-2.6, 2.6):
        as1.add_box((dx, -3.78, 1.48), (2.8, 0.14, 2.40), M_STEEL)
        for ry in (0.7, 1.2, 1.7, 2.2):
            as1.add_box((dx, -3.86, ry), (2.76, 0.04, 0.04), M_ALU_WHITE)
    exported.append(as1.finalize())

    # =========================================================================
    # 6) Flagpole Plaza, Basketball Hoop, Noticeboard, Shooting Target Stand
    # =========================================================================
    fp = MeshBuilder("jt_flagpole_plaza", mats)
    fp.add_box((0.0, 0.0, 0.14), (4.6, 4.6, 0.28), M_CREAM_TILE, uv_tile_m=2.2)
    fp.add_box((0.0, 0.0, 0.40), (3.4, 3.4, 0.26), M_CREAM_TILE, uv_tile_m=2.2)
    fp.add_box((0.0, 0.0, 0.68), (1.3, 1.3, 0.32), M_ORANGE_TILE, uv_tile_m=2.0)
    fp.add_cylinder((0.0, 0.0, 6.20), 0.11, 0.06, 11.2, 14, M_STEEL)
    fp.add_cylinder((0.0, 0.0, 11.88), 0.14, 0.02, 0.22, 12, M_GOLD_CLOCK)
    fp.add_box((1.05, 0.0, 10.95), (1.95, 0.05, 1.28), M_RED_ACCENT)
    fp.add_box((0.46, -0.04, 11.28), (0.28, 0.04, 0.28), M_GOLD_CLOCK)
    exported.append(fp.finalize())

    bh = MeshBuilder("jt_basketball_hoop", mats)
    bh.add_box((0.0, 0.65, 0.26), (1.20, 1.40, 0.52), M_SKY_ACCENT)
    bh.add_box((0.0, 0.35, 1.75), (0.22, 0.22, 2.95), M_SKY_ACCENT)
    bh.add_box((0.0, -0.30, 3.12), (0.18, 1.35, 0.18), M_SKY_ACCENT)
    bh.add_box((0.0, -0.96, 3.35), (1.80, 0.06, 1.05), M_ALU_WHITE)
    bh.add_box((0.0, -1.00, 3.35), (1.68, 0.04, 0.94), M_GLASS)
    bh.add_box((0.0, -1.03, 3.18), (0.58, 0.04, 0.44), M_RED_ACCENT)
    bh.add_cylinder((0.0, -1.28, 3.04), 0.24, 0.24, 0.05, 16, M_ORANGE_TILE)
    bh.add_cylinder((0.0, -1.28, 2.82), 0.16, 0.23, 0.40, 12, M_ALU_WHITE)
    exported.append(bh.finalize())

    nb = MeshBuilder("jt_campus_noticeboard", mats)
    for sx in (-1.95, 1.95):
        nb.add_box((sx, 0.0, 1.18), (0.28, 0.28, 2.36), M_ORANGE_TILE, uv_tile_m=2.0)
    nb.add_box((0.0, 0.0, 2.48), (4.65, 0.85, 0.18), M_CREAM_TILE, uv_tile_m=2.2)
    nb.add_box((0.0, 0.0, 1.48), (3.80, 0.18, 1.78), M_ALU_WHITE)
    nb.add_box((0.0, -0.10, 1.48), (3.62, 0.06, 1.62), M_BULLETIN, exact_uv_face="south")
    nb.add_box((0.0, +0.10, 1.48), (3.62, 0.06, 1.62), M_BULLETIN, exact_uv_face="north")
    exported.append(nb.finalize())

    ts = MeshBuilder("jt_word_target_stand", mats)
    ts.add_box((0.0, 0.0, 0.08), (1.90, 0.72, 0.16), M_CONCRETE)
    for sx in (-0.82, 0.82):
        ts.add_cylinder((sx, 0.0, 1.15), 0.05, 0.05, 2.15, 10, M_SKY_ACCENT)
    ts.add_box((0.0, 0.0, 2.18), (1.85, 0.12, 0.16), M_ORANGE_TILE, uv_tile_m=1.6)
    ts.add_box((0.0, 0.0, 1.42), (1.62, 0.08, 1.12), M_ALU_WHITE)
    exported.append(ts.finalize())

    # =========================================================================
    # 7) Authentic Row of 8 Side-by-Side Chinese County-Town Shopfronts ('jt_township_shops_row')
    #    Placed across the front street (Godot Z=+74.5), facing NORTH (+Y in Blender = Godot -Z toward school gate!)
    #    Total width: 8 * 9.0m = 72.0m (X = -36..+36), seamlessly side-by-side ('一间挨一间')!
    # =========================================================================
    sh = MeshBuilder("jt_township_shops_row", mats)
    shop_w = 9.0
    shop_d = 9.4
    awning_mats = [M_AWNING_RED, M_ORANGE_TILE, M_AWNING_BLUE, M_AWNING_BLUE, M_AWNING_RED, M_AWNING_GREEN, M_AWNING_BLUE, M_SKY_ACCENT]
    wall_2f_mats = [M_CREAM_TILE, M_INT_WALL, M_CREAM_TILE, M_ORANGE_TILE, M_INT_WALL, M_CREAM_TILE, M_INT_WALL, M_CREAM_TILE]
    heights_2f = [7.4, 7.6, 7.2, 7.8, 7.3, 7.5, 7.7, 7.2]

    for i in range(8):
        # Place from +X (East = Viewer's Left looking South) to -X (West = Viewer's Right looking South)
        cx = 31.5 - i * shop_w
        h_tot = heights_2f[i]
        # Sidewalk curb apron directly in front of shop (+Y side facing street)
        sh.add_box((cx, +5.4, 0.08), (shop_w, 2.2, 0.16), M_CONCRETE)
        # Main 2-story attached shop structure (front wall at Y = +4.70)
        sh.add_box((cx, 0.0, 1.85), (shop_w - 0.06, shop_d, 3.70), M_CREAM_TILE, uv_tile_m=2.6)
        sh.add_box((cx, 0.0, 3.70 + (h_tot - 3.70) * 0.5), (shop_w - 0.04, shop_d, h_tot - 3.70), wall_2f_mats[i], uv_tile_m=2.8)
        # Rooftop parapet trim
        sh.add_box((cx, 0.0, h_tot + 0.14), (shop_w + 0.08, shop_d + 0.20, 0.28), M_CONCRETE)

        # Ground-floor shopfront piers + recessed display glass + rolling metal shutter top box!
        for px in (-shop_w * 0.45, shop_w * 0.45):
            sh.add_box((cx + px, +4.74, 1.65), (0.65, 0.24, 3.30), M_CONCRETE)
        # Rolling shutter box + upper slats
        sh.add_box((cx, +4.72, 2.75), (7.6, 0.16, 0.72), M_STEEL)
        # Bright wide glass shopfront & central doorway
        sh.add_box((cx, +4.68, 1.25), (7.5, 0.12, 2.30), M_GLASS)
        for mx in (-2.4, -0.8, 0.8, 2.4):
            sh.add_box((cx + mx, +4.74, 1.25), (0.09, 0.10, 2.30), M_ALU_WHITE)
        sh.add_box((cx, +4.74, 0.12), (7.6, 0.14, 0.22), M_ALU_WHITE)

        # Crisp custom Chinese signboard fascia (8.6m x 1.55m) facing NORTH (+Y -> Godot -Z toward School Gate!)
        sh.add_box((cx, +4.86, 3.72), (8.65, 0.20, 1.60), M_ALU_WHITE)
        sh.add_box((cx, +4.98, 3.72), (8.45, 0.08, 1.46), M_SHOP_BASE + i, exact_uv_face="north")

        # Colorful projecting shop awning over sidewalk
        sh.add_box((cx, +5.45, 2.84), (8.2, 1.35, 0.10), awning_mats[i])

        # 2nd-floor residential sliding windows + iron security guardrails + AC outdoor condenser box!
        for wx in (-2.1, 2.1):
            sh.add_box((cx + wx, +4.74, 5.55), (2.4, 0.14, 1.55), M_GLASS)
            sh.add_box((cx + wx, +4.78, 5.55), (0.08, 0.14, 1.55), M_ALU_WHITE)
            sh.add_box((cx + wx, +4.78, 4.74), (2.55, 0.22, 0.10), M_ALU_WHITE)
            # Thin stainless burglary grille bars
            for bx in (-0.8, 0.0, 0.8):
                sh.add_cylinder((cx + wx + bx, +4.86, 5.30), 0.02, 0.02, 1.05, 6, M_STEEL)
        # White outdoor AC unit box mounted beside 2F window
        sh.add_box((cx + 3.6, +4.92, 5.05), (0.78, 0.34, 0.56), M_ALU_WHITE)
        sh.add_cylinder((cx + 3.45, +5.10, 5.05), 0.18, 0.18, 0.04, 10, M_DARK_TIRE)

        # Signature Shop-Specific Sidewalk Details (authentic Chinese township street life!)
        if i == 3:
            # 菜鸟驿站: Stacked cardboard express delivery parcels outside door!
            for px, py, pz, sz in [
                (-2.5, 5.35, 0.36, (0.62, 0.48, 0.40)),
                (-1.8, 5.32, 0.32, (0.52, 0.42, 0.32)),
                (-2.2, 5.34, 0.72, (0.48, 0.38, 0.32)),
                (2.4, 5.36, 0.34, (0.58, 0.46, 0.36)),
            ]:
                sh.add_box((cx + px, py, pz), sz, M_PARCEL_BROWN)
        elif i == 4:
            # 阿香早餐包子铺: Warm stainless steamer counter outside!
            sh.add_box((cx - 2.3, 5.28, 0.58), (1.35, 0.65, 0.84), M_STEEL)
            sh.add_cylinder((cx - 2.3, 5.28, 1.24), 0.28, 0.28, 0.46, 12, M_ALU_WHITE)
        elif i == 5:
            # 康泰大药房: Vertical glowing green pharmacy cross sign on pillar!
            sh.add_box((cx - 3.9, 5.25, 2.35), (0.14, 0.68, 0.24), M_AWNING_GREEN)
            sh.add_box((cx - 3.9, 5.25, 2.35), (0.14, 0.24, 0.68), M_AWNING_GREEN)
        elif i == 6:
            # 新时尚理发店: Classic red-white-blue barber pole!
            sh.add_cylinder((cx - 3.85, 5.10, 1.75), 0.11, 0.11, 0.96, 12, M_ALU_WHITE)
            sh.add_cylinder((cx - 3.85, 5.10, 1.50), 0.115, 0.115, 0.18, 12, M_RED_ACCENT)
            sh.add_cylinder((cx - 3.85, 5.10, 2.00), 0.115, 0.115, 0.18, 12, M_AWNING_BLUE)
        elif i == 7:
            # 诚心修车: Spare black tires leaning outside!
            for tx in (-2.5, -2.0):
                sh.add_cylinder((cx + tx, 5.22, 0.48), 0.32, 0.32, 0.14, 14, M_DARK_TIRE)

    exported.append(sh.finalize())

    # =========================================================================
    # 8) Surrounding Township Residential Block ('jt_township_block_bg')
    #    3-story Chinese county-town apartment block placed around perimeter so ZERO empty green prairie!
    # =========================================================================
    tb = MeshBuilder("jt_township_block_bg", mats)
    tb.add_box((0.0, 0.0, 5.2), (24.0, 10.5, 10.4), M_CREAM_TILE, uv_tile_m=3.2)
    tb.add_box((0.0, 0.0, 1.6), (24.2, 10.7, 3.2), M_ORANGE_TILE, uv_tile_m=3.0)
    tb.add_box((0.0, 0.0, 10.6), (24.5, 11.0, 0.45), M_ROOF_TERRA, uv_tile_m=3.0)
    for fl in range(3):
        zc = 2.0 + fl * 3.1
        for bx in (-8.4, -4.2, 0.0, 4.2, 8.4):
            for wy in (-5.32, 5.32):
                tb.add_box((bx, wy, zc), (2.2, 0.14, 1.5), M_GLASS)
                tb.add_box((bx, wy * 1.008, zc - 0.78), (2.35, 0.20, 0.10), M_ALU_WHITE)
    exported.append(tb.finalize())

    # =========================================================================
    # 9) Roadside Streetlamp + Traffic Sign ('jt_street_lamp', 'jt_school_road_sign', 'jt_commuter_ebike')
    # =========================================================================
    sl = MeshBuilder("jt_street_lamp", mats)
    sl.add_box((0.0, 0.0, 0.14), (0.48, 0.48, 0.28), M_CONCRETE)
    sl.add_cylinder((0.0, 0.0, 3.10), 0.10, 0.06, 5.8, 10, M_STEEL)
    sl.add_box((0.0, -0.65, 5.88), (0.12, 1.35, 0.10), M_STEEL)
    sl.add_box((0.0, -1.20, 5.80), (0.36, 0.56, 0.14), M_GOLD_CLOCK)
    exported.append(sl.finalize())

    rs = MeshBuilder("jt_school_road_sign", mats)
    rs.add_cylinder((0.0, 0.0, 1.50), 0.055, 0.055, 3.0, 10, M_STEEL)
    rs.add_box((0.0, 0.0, 2.75), (1.18, 0.08, 1.18), M_ALU_WHITE)
    rs.add_box((0.0, -0.05, 2.75), (1.10, 0.04, 1.10), M_ROAD_SIGN, exact_uv_face="south")
    rs.add_box((0.0, +0.05, 2.75), (1.10, 0.04, 1.10), M_ROAD_SIGN, exact_uv_face="north")
    exported.append(rs.finalize())

    eb = MeshBuilder("jt_commuter_ebike", mats)
    eb.add_cylinder((0.0, -0.58, 0.28), 0.28, 0.28, 0.10, 14, M_DARK_TIRE)
    eb.add_cylinder((0.0, +0.58, 0.28), 0.28, 0.28, 0.10, 14, M_DARK_TIRE)
    eb.add_box((0.0, 0.0, 0.42), (0.34, 1.10, 0.18), M_SKY_ACCENT)
    eb.add_box((0.0, -0.46, 0.72), (0.32, 0.24, 0.58), M_SKY_ACCENT)
    eb.add_box((0.0, -0.46, 1.02), (0.64, 0.08, 0.06), M_STEEL)
    eb.add_box((0.0, +0.22, 0.78), (0.34, 0.44, 0.12), M_DARK_TIRE)
    eb.add_box((0.0, -0.66, 0.80), (0.28, 0.26, 0.24), M_STEEL)  # front basket
    exported.append(eb.finalize())

    # Export Campus GLB
    bpy.ops.object.select_all(action="DESELECT")
    for o in exported:
        o.location = (0.0, 0.0, 0.0)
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
    strip_glb_jpeg_icc(out_glb)
    total_polys = sum(len(o.data.polygons) for o in exported)
    print(f"[EXPORT] {out_glb.name} ({out_glb.stat().st_size/1024:.1f} KB, meshes={len(exported)}, polys={total_polys})")

    # =========================================================================
    # 10) SEPARATELY LOADED Standalone 2F Grade-5(1) Classroom Interior GLB
    #     15.0m x 10.6m x 3.85m, ZERO Z-fighting single floor slab at Z=0.000m!
    # =========================================================================
    cr = MeshBuilder("jt_standalone_classroom", mats)
    # Single clean terrazzo tile floor slab (top at exact Z=0.000m — ZERO overlapping boxes!)
    cr.add_box((0.0, 0.0, -0.10), (15.4, 11.0, 0.20), M_TERRAZZO, uv_tile_m=2.4)
    # Ceiling slab (bottom at Z=3.85m)
    cr.add_box((0.0, 0.0, 3.96), (15.4, 11.0, 0.22), M_INT_WALL)
    # East wall (Chalkboard wall at X=+7.50) & West wall (Rear Blackboard Newspaper wall at X=-7.50)
    cr.add_box((+7.60, 0.0, 1.92), (0.22, 11.0, 3.85), M_INT_WALL)
    cr.add_box((-7.60, 0.0, 1.92), (0.22, 11.0, 3.85), M_INT_WALL)
    # Subtle pale-green lower wainscoting band along walls (classic Chinese classroom!)
    cr.add_box((+7.44, 0.0, 0.56), (0.06, 10.6, 1.12), M_CREAM_TILE, uv_tile_m=2.0)
    cr.add_box((-7.44, 0.0, 0.56), (0.06, 10.6, 1.12), M_CREAM_TILE, uv_tile_m=2.0)

    # South wall (Y=-5.40): 4 tall sunlit windows overlooking blue campus sky!
    cr.add_box((0.0, -5.45, 0.55), (15.2, 0.24, 1.10), M_INT_WALL)  # below-window wall
    cr.add_box((0.0, -5.45, 3.45), (15.2, 0.24, 0.80), M_INT_WALL)  # above-window lintel
    for px in (-7.2, -3.6, 0.0, 3.6, 7.2):
        cr.add_box((px, -5.45, 2.10), (0.55, 0.28, 2.10), M_INT_WALL)
    for wx in (-5.4, -1.8, 1.8, 5.4):
        cr.add_box((wx, -5.45, 2.08), (3.0, 0.08, 1.92), M_GLASS)
        cr.add_box((wx, -5.40, 2.08), (0.08, 0.14, 1.92), M_ALU_WHITE)
        cr.add_box((wx, -5.40, 1.12), (3.1, 0.24, 0.08), M_ALU_WHITE)

    # North wall (Y=+5.40): Classroom front door (X=+5.4) & rear door (X=-5.4) + high corridor windows
    cr.add_box((0.0, +5.45, 1.92), (8.2, 0.24, 3.85), M_INT_WALL)
    cr.add_box((+6.85, +5.45, 1.92), (1.3, 0.24, 3.85), M_INT_WALL)
    cr.add_box((-6.85, +5.45, 1.92), (1.3, 0.24, 3.85), M_INT_WALL)
    # Front & Rear closed wooden classroom doors with glass vision pane (player presses [F] at front door to exit!)
    for dx in (+5.15, -5.15):
        cr.add_box((dx, +5.45, 3.15), (2.15, 0.24, 1.40), M_INT_WALL)
        cr.add_box((dx, +5.38, 1.22), (1.45, 0.12, 2.40), M_WOOD)
        cr.add_box((dx, +5.32, 1.65), (0.72, 0.06, 0.78), M_GLASS)
        cr.add_box((dx - 0.55, +5.30, 1.12), (0.14, 0.08, 0.06), M_STEEL)
    for wx in (-2.2, 0.0, 2.2):
        cr.add_box((wx, +5.34, 2.38), (1.85, 0.08, 1.25), M_GLASS)

    # East Wall: Signature 3D Green Chalkboard (X=+7.34, facing West into classroom!) + Wooden Frame + Podium!
    cr.add_box((7.38, 0.0, 1.96), (0.10, 4.90, 2.08), M_WOOD)
    cr.add_box((7.28, 0.0, 1.96), (0.06, 4.65, 1.88), M_CHALKBOARD, exact_uv_face="west")
    cr.add_box((7.20, 0.0, 0.96), (0.20, 4.75, 0.08), M_ALU_WHITE)
    # Raised Wooden Teacher Podium (top at Z=0.16m) + Teacher Lectern Desk
    cr.add_box((5.95, 0.0, 0.08), (2.25, 5.40, 0.16), M_WOOD)
    cr.add_box((5.35, -0.65, 0.62), (0.76, 1.35, 0.92), M_WOOD)
    cr.add_box((5.35, -0.65, 1.10), (0.82, 1.42, 0.06), M_ALU_WHITE)

    # West Wall: Rear Class English Corner Blackboard Newspaper (X=-7.34, facing East!)
    cr.add_box((-7.38, 0.0, 1.88), (0.10, 4.60, 1.78), M_WOOD)
    cr.add_box((-7.28, 0.0, 1.88), (0.06, 4.35, 1.60), M_REAR_BOARD, exact_uv_face="east")
    # Classroom Bookshelf in Rear-South Corner
    cr.add_box((-6.75, -3.95, 0.82), (0.65, 1.85, 1.64), M_WOOD)

    # 4 rows x 3 columns of neat Elementary Student Desks & Chairs (leaving wide front, center & door aisles!)
    for dx in (2.9, 0.7, -1.5, -3.7):
        for dy in (-3.25, 0.0, 3.25):
            cr.add_box((dx, dy, 0.74), (0.62, 1.24, 0.05), M_WOOD)
            cr.add_box((dx, dy, 0.60), (0.52, 1.12, 0.16), M_ALU_WHITE)
            for lx in (-0.25, 0.25):
                for ly in (-0.52, 0.52):
                    cr.add_box((dx + lx, dy + ly, 0.36), (0.04, 0.04, 0.72), M_STEEL)
            cr.add_box((dx - 0.56, dy, 0.42), (0.30, 1.10, 0.05), M_WOOD)
            cr.add_box((dx - 0.68, dy, 0.64), (0.05, 1.10, 0.34), M_WOOD)
            for ly in (-0.46, 0.46):
                cr.add_box((dx - 0.56, dy + ly, 0.21), (0.24, 0.04, 0.42), M_STEEL)

    # Ceiling Fluorescent Light Fixtures + 3 Classic Classroom Ceiling Fans
    for fx in (-3.2, 0.5, 4.2):
        for fy in (-2.4, 2.4):
            cr.add_box((fx, fy, 3.74), (1.45, 0.24, 0.08), M_GOLD_CLOCK)
        # Ceiling fan downrod & blades down center aisle
        cr.add_cylinder((fx, 0.0, 3.48), 0.04, 0.04, 0.62, 8, M_ALU_WHITE)
        cr.add_cylinder((fx, 0.0, 3.16), 0.16, 0.16, 0.10, 12, M_ALU_WHITE)
        cr.add_box((fx, 0.0, 3.16), (1.30, 0.14, 0.03), M_ALU_WHITE)
        cr.add_box((fx, 0.0, 3.16), (0.14, 1.30, 0.03), M_ALU_WHITE)

    cr_obj = cr.finalize()
    bpy.ops.object.select_all(action="DESELECT")
    cr_obj.select_set(True)
    bpy.context.view_layer.objects.active = cr_obj
    classroom_glb.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(classroom_glb),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_materials="EXPORT",
        export_image_format="AUTO",
    )
    strip_glb_jpeg_icc(classroom_glb)
    print(f"[EXPORT] {classroom_glb.name} ({classroom_glb.stat().st_size/1024:.1f} KB, polys={len(cr_obj.data.polygons)})")

    if preview_png:
        # Hide standalone classroom and arrange Campus + Front Street 8 Township Shops diorama!
        cr_obj.hide_render = True
        pos_map = {
            "jt_township_shops_row": (0.0, -54.0, 0.0),
            "jt_school_gate": (0.0, -34.0, 0.0),
            "jt_school_road_sign": (14.5, -39.0, 0.0),
            "jt_street_lamp": (-14.0, -38.0, 0.0),
            "jt_commuter_ebike": (-8.0, -39.5, 0.0),
            "jt_flagpole_plaza": (0.0, -19.0, 0.0),
            "jt_campus_noticeboard": (9.5, -22.0, 0.0),
            "jt_main_building": (0.0, 0.0, 0.0),
            "jt_annex_2f": (-14.0, 22.0, 0.0),
            "jt_annex_1f_hall": (5.0, 23.0, 0.0),
            "jt_annex_1f_sports": (22.0, 20.0, 0.0),
            "jt_township_block_bg": (38.0, -14.0, 0.0),
            "jt_basketball_hoop": (-24.0, -8.0, 0.0),
            "jt_word_target_stand": (-22.0, -18.0, 0.0),
        }
        for o in exported:
            if o.name in pos_map:
                o.location = pos_map[o.name]
        bpy.ops.mesh.primitive_plane_add(size=160.0, location=(0.0, -10.0, -0.02))
        gnd = bpy.context.active_object
        gnd.data.materials.append(make_solid_mat("GroundPrev", (0.58, 0.58, 0.56, 1.0), rough=0.9))
        scene = bpy.context.scene
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = 16
        scene.render.resolution_x = 1280
        scene.render.resolution_y = 680
        scene.view_settings.view_transform = "Standard"
        scene.world = bpy.data.worlds.new("PrevW")
        scene.world.use_nodes = True
        bg = scene.world.node_tree.nodes.get("Background")
        bg.inputs[0].default_value = (0.56, 0.78, 0.96, 1.0)
        bg.inputs[1].default_value = 0.85
        ld = bpy.data.lights.new("Sun", type="SUN")
        ld.energy = 3.2
        lo = bpy.data.objects.new("Sun", ld)
        lo.rotation_euler = (math.radians(48), 0.0, math.radians(-32))
        scene.collection.objects.link(lo)
        cd = bpy.data.cameras.new("Cam")
        cd.lens = 34.0
        co = bpy.data.objects.new("Cam", cd)
        # Camera positioned right by the School Gate looking South-West across the Street & 8 Shops!
        co.location = Vector((-18.0, -24.0, 12.0))
        co.rotation_euler = (Vector((4.0, -54.0, 3.2)) - co.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(co)
        scene.camera = co
        preview_png.parent.mkdir(parents=True, exist_ok=True)
        scene.render.filepath = str(preview_png)
        bpy.ops.render.render(write_still=True)
        print(f"[PREVIEW] {preview_png}")


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(SLICE_DIR / "v010_jingtang_campus.glb"))
    ap.add_argument("--classroom-out", default=str(SLICE_DIR / "v010_jingtang_classroom.glb"))
    ap.add_argument("--preview", default="")
    args = ap.parse_args(argv)
    build_campus_assets(
        Path(args.out).resolve(),
        Path(args.classroom_out).resolve(),
        Path(args.preview).resolve() if args.preview else None,
    )


if __name__ == "__main__":
    main()
