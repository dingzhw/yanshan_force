"""Build v0.10.0_dev2 Giant Female Mecha Boss '天空圣斗士 · Sky Saintess' (Scheme M1 First Draft).

Heroic 4.8m tall fully-armored celestial Valkyrie female mecha warrior embodied by Miss Han
during Jingtang Primary School's grand English Word Party Boss Raid:
  - Sleek pearl-silver titanium & champagne-gold celestial filigree feminine armor proportions
  - Winged Valkyrie crown helmet with recessed sapphire visor & twin downward-cascading energy ribbons
  - Glowing azure Star Core on chest & sleek flared Valkyrie waist tasset armor (100% armored & wholesome)
  - 6 independently articulated glowing sapphire-gold celestial energy wings (Wing_L1..3 / Wing_R1..3, ~10m span!)
  - Orbiting golden rune Halo Ring (Halo_Ring) behind the shoulders
  - Radiant 3.8m Celestial Star-Lance (Weapon_Lance) in right hand
  - 7 custom NLA skeletal animations:
      Hover_Idle, Glide_Strafe, Lance_Sweep,
      Ult_FeatherRain, Ult_AstralGrid, Ult_DawnStarfall, Party_Cheer

Outputs:
  - game/assets/slice/v010_boss_sky_saintess.glb
  - game/assets/portraits/sky_saintess.png (optional 512x640 1:1 Cycles studio portrait)
  - Optional full-body proof (--preview)
"""
from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Euler, Vector

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_OUT = ROOT / "game" / "assets" / "slice" / "v010_boss_sky_saintess.glb"


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(
    name: str,
    rgba: tuple[float, float, float, float],
    rough: float = 0.28,
    metal: float = 0.15,
    emit: tuple[float, float, float, float] | None = None,
    emit_s: float = 0.0,
    alpha: float = 1.0,
):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit and emit_s > 0.0:
        bsdf.inputs["Emission Color"].default_value = emit
        bsdf.inputs["Emission Strength"].default_value = emit_s
    if alpha < 0.99:
        bsdf.inputs["Alpha"].default_value = alpha
        m.blend_method = "BLEND"
    return m


class RigPartBuilder:
    def __init__(self, arm: bpy.types.Object, mats: list[bpy.types.Material]):
        self.arm = arm
        self.mats = mats
        self.parts: list[bpy.types.Object] = []

    def _finish(self, obj: bpy.types.Object, bone_name: str, mat_idx: int):
        obj.data.materials.clear()
        obj.data.materials.append(self.mats[mat_idx])
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        for p in obj.data.polygons:
            p.use_smooth = True
        vg = obj.vertex_groups.new(name=bone_name)
        vg.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")
        self.parts.append(obj)
        return obj

    def box(self, bone: str, loc, size, mat_idx: int, rot=(0.0, 0.0, 0.0), bevel: float = 0.015):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
        o = bpy.context.active_object
        o.scale = size
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        if bevel > 0.0:
            bm = bmesh.new()
            bm.from_mesh(o.data)
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
            bm.to_mesh(o.data)
            bm.free()
        return self._finish(o, bone, mat_idx)

    def cone(self, bone: str, loc, r1: float, r2: float, depth: float, mat_idx: int,
             rot=(0.0, 0.0, 0.0), segs: int = 16, scale=(1.0, 1.0, 1.0)):
        bpy.ops.mesh.primitive_cone_add(
            vertices=segs, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot
        )
        o = bpy.context.active_object
        o.scale = scale
        return self._finish(o, bone, mat_idx)

    def sphere(self, bone: str, loc, radius: float, mat_idx: int, scale=(1.0, 1.0, 1.0), segs: int = 16):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=10, radius=radius, location=loc)
        o = bpy.context.active_object
        o.scale = scale
        return self._finish(o, bone, mat_idx)

    def torus(self, bone: str, loc, maj_r: float, min_r: float, mat_idx: int,
              rot=(0.0, 0.0, 0.0), maj_seg: int = 32, min_seg: int = 10):
        bpy.ops.mesh.primitive_torus_add(
            major_radius=maj_r, minor_radius=min_r,
            major_segments=maj_seg, minor_segments=min_seg,
            location=loc, rotation=rot,
        )
        o = bpy.context.active_object
        return self._finish(o, bone, mat_idx)

    def feather_blade(self, bone: str, origin: Vector, length: float, width: float, thick: float,
                      yaw_deg: float, pitch_deg: float, roll_deg: float, mat_idx: int):
        me = bpy.data.meshes.new("Blade")
        o = bpy.data.objects.new("Blade", me)
        bpy.context.collection.objects.link(o)
        bm = bmesh.new()
        stations = [
            (0.00, width * 0.22, thick * 0.65, 0.00),
            (0.24, width * 0.56, thick * 0.90, width * 0.08),
            (0.62, width * 0.44, thick * 0.60, width * 0.14),
            (0.88, width * 0.20, thick * 0.30, width * 0.06),
            (1.00, 0.014, 0.012, -width * 0.04),
        ]
        rings = []
        for t, hw, ht, zoff in stations:
            x = t * length
            ring = [
                bm.verts.new((x, 0.0, zoff + hw)),
                bm.verts.new((x, +ht, zoff)),
                bm.verts.new((x, 0.0, zoff - hw * 0.85)),
                bm.verts.new((x, -ht, zoff)),
            ]
            rings.append(ring)
        for i in range(len(rings) - 1):
            r0, r1 = rings[i], rings[i + 1]
            for j in range(4):
                jn = (j + 1) % 4
                bm.faces.new((r0[j], r0[jn], r1[jn], r1[j]))
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
        o.location = origin
        o.rotation_euler = (math.radians(pitch_deg), math.radians(roll_deg), math.radians(yaw_deg))
        return self._finish(o, bone, mat_idx)

    def join_to_armature(self, mesh_name: str = "SkySaintess_Body") -> bpy.types.Object:
        bpy.ops.object.select_all(action="DESELECT")
        for p in self.parts:
            p.select_set(True)
        bpy.context.view_layer.objects.active = self.parts[0]
        bpy.ops.object.join()
        body = bpy.context.active_object
        body.name = mesh_name
        mod = body.modifiers.new("Armature", "ARMATURE")
        mod.object = self.arm
        body.parent = self.arm
        return body


def build_armature() -> bpy.types.Object:
    arm_data = bpy.data.armatures.new("SkySaintess_Rig")
    arm = bpy.data.objects.new("SkySaintess_Armature", arm_data)
    bpy.context.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones

    def add_bone(name: str, head, tail, parent: str | None = None):
        b = eb.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        if parent:
            b.parent = eb[parent]
        return b

    add_bone("Root", (0, 0, 0.0), (0, 0, 0.6))
    add_bone("Hips", (0, 0, 2.35), (0, 0, 2.72), "Root")
    add_bone("Spine", (0, 0, 2.72), (0, 0, 3.12), "Hips")
    add_bone("Chest", (0, 0, 3.12), (0, 0, 3.82), "Spine")
    add_bone("Neck", (0, 0, 3.82), (0, 0, 4.02), "Chest")
    add_bone("Head", (0, 0, 4.02), (0, 0, 4.62), "Neck")
    # Point Halo_Ring bone along +Y so local Y rotation spins the halo flat in the X-Z plane behind her!
    add_bone("Halo_Ring", (0, 0.56, 4.32), (0, 1.16, 4.32), "Chest")

    for side, sx in (("L", +1.0), ("R", -1.0)):
        add_bone(f"Wing_{side}1", (sx * 0.28, 0.44, 3.72), (sx * 1.45, 0.72, 4.45), "Chest")
        add_bone(f"Wing_{side}2", (sx * 0.26, 0.46, 3.44), (sx * 1.35, 0.78, 3.65), "Chest")
        add_bone(f"Wing_{side}3", (sx * 0.22, 0.44, 3.16), (sx * 1.15, 0.76, 2.75), "Chest")

    for side, sx in (("L", +1.0), ("R", -1.0)):
        add_bone(f"Shoulder.{side}", (sx * 0.24, 0.0, 3.68), (sx * 0.58, 0.0, 3.68), "Chest")
        add_bone(f"UpperArm.{side}", (sx * 0.58, 0.0, 3.68), (sx * 0.84, 0.0, 2.98), f"Shoulder.{side}")
        add_bone(f"LowerArm.{side}", (sx * 0.84, 0.0, 2.98), (sx * 1.00, -0.14, 2.34), f"UpperArm.{side}")
        add_bone(f"Hand.{side}", (sx * 1.00, -0.14, 2.34), (sx * 1.06, -0.20, 2.08), f"LowerArm.{side}")

    add_bone("Weapon_Lance", (-1.04, -0.22, 2.22), (-1.04, -1.35, 2.22), "Hand.R")

    for side, sx in (("L", +1.0), ("R", -1.0)):
        add_bone(f"UpperLeg.{side}", (sx * 0.26, 0.0, 2.32), (sx * 0.30, -0.02, 1.32), "Hips")
        add_bone(f"LowerLeg.{side}", (sx * 0.30, -0.02, 1.32), (sx * 0.32, 0.04, 0.26), f"UpperLeg.{side}")
        add_bone(f"Foot.{side}", (sx * 0.32, 0.04, 0.26), (sx * 0.32, -0.26, 0.04), f"LowerLeg.{side}")

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def build_sky_saintess(out_glb: Path, portrait_png: Path | None, preview_png: Path | None):
    clear_scene()
    arm = build_armature()

    # Calibrated non-clipping heroic palette: soft pearl-silver, rich champagne gold, deep sapphire frame, vivid cyan & warm gold energy!
    M_PEARL = 0
    M_GOLD = 1
    M_NAVY = 2
    M_AZURE_EMIT = 3
    M_WING_GLOW = 4
    M_GOLD_EMIT = 5
    M_SKY_ARMOR = 6
    mats = [
        make_mat("SS_PearlArmor", (0.85, 0.89, 0.96, 1.0), rough=0.28, metal=0.18),
        make_mat("SS_ChampagneGold", (0.90, 0.68, 0.24, 1.0), rough=0.24, metal=0.90),
        make_mat("SS_SapphireFrame", (0.10, 0.16, 0.32, 1.0), rough=0.40, metal=0.65),
        make_mat("SS_AzureCore", (0.10, 0.72, 1.00, 1.0), rough=0.18, metal=0.10, emit=(0.08, 0.66, 1.0, 1.0), emit_s=1.8),
        make_mat("SS_WingEnergy", (0.16, 0.74, 1.00, 1.0), rough=0.16, metal=0.05, emit=(0.12, 0.68, 1.0, 1.0), emit_s=1.35, alpha=0.84),
        make_mat("SS_GoldEnergy", (1.00, 0.78, 0.22, 1.0), rough=0.20, metal=0.35, emit=(1.00, 0.72, 0.18, 1.0), emit_s=1.55),
        make_mat("SS_SkyTrim", (0.16, 0.48, 0.88, 1.0), rough=0.30, metal=0.32),
    ]

    pb = RigPartBuilder(arm, mats)

    # --- 1) Feminine Valkyrie Torso, Slender Waist & Flared Tapered Skirt Armor ---
    pb.cone("Hips", (0, 0.0, 2.42), 0.32, 0.23, 0.44, M_NAVY, scale=(1.12, 0.84, 1.0))
    pb.box("Hips", (0, -0.22, 2.42), (0.34, 0.14, 0.34), M_PEARL, bevel=0.03)
    pb.box("Hips", (0, -0.28, 2.44), (0.14, 0.07, 0.22), M_GOLD, bevel=0.02)
    # Sleek tapered Valkyrie armored waist-skirt pleats (flared out gracefully, sapphire trim!)
    for ang_deg, w_scale, h_len in [
        (-30, 0.36, 0.92), (30, 0.36, 0.92),
        (-78, 0.42, 1.08), (78, 0.42, 1.08),
        (-136, 0.46, 1.24), (136, 0.46, 1.24),
    ]:
        rad = math.radians(ang_deg)
        rad_dist = 0.42
        px = math.sin(rad) * rad_dist
        py = -math.cos(rad) * rad_dist * 0.82
        tilt_x = math.radians(20.0) * math.cos(rad)
        tilt_y = math.radians(20.0) * math.sin(rad)
        pb.box("Hips", (px, py, 2.02 - (h_len - 1.0) * 0.32), (w_scale, 0.055, h_len),
               M_PEARL, rot=(tilt_x, tilt_y, -rad), bevel=0.018)
        pb.box("Hips", (px * 1.03, py * 1.03, 2.02 - (h_len - 1.0) * 0.32), (w_scale * 0.45, 0.062, h_len * 0.80),
               M_SKY_ARMOR, rot=(tilt_x, tilt_y, -rad), bevel=0.014)
        pb.box("Hips", (px * 1.06, py * 1.06, 1.58 - (h_len - 1.0) * 0.50), (w_scale * 0.88, 0.068, 0.075),
               M_GOLD, rot=(tilt_x, tilt_y, -rad), bevel=0.014)

    pb.cone("Spine", (0, 0.0, 2.90), 0.21, 0.25, 0.46, M_NAVY, scale=(1.10, 0.80, 1.0))
    for wz in (2.78, 2.94):
        pb.box("Spine", (0, -0.17, wz), (0.32, 0.09, 0.10), M_PEARL, bevel=0.02)
        pb.box("Spine", (0, -0.21, wz), (0.14, 0.05, 0.05), M_GOLD, bevel=0.01)

    # Contoured Heroic Chest Cuirass + Sapphire Collar + Glowing Azure Star Core!
    pb.cone("Chest", (0, 0.0, 3.46), 0.28, 0.43, 0.68, M_PEARL, scale=(1.22, 0.88, 1.0))
    pb.box("Chest", (0, -0.33, 3.48), (0.62, 0.22, 0.40), M_PEARL, rot=(math.radians(-10.0), 0.0, 0.0), bevel=0.05)
    pb.box("Chest", (0, -0.26, 3.74), (0.56, 0.38, 0.11), M_SKY_ARMOR, bevel=0.02)
    pb.box("Chest", (0, -0.24, 3.82), (0.52, 0.36, 0.08), M_GOLD, bevel=0.02)
    pb.box("Chest", (0, -0.44, 3.46), (0.28, 0.09, 0.28), M_GOLD, rot=(0.0, math.radians(45.0), 0.0), bevel=0.02)
    pb.sphere("Chest", (0, -0.49, 3.46), 0.105, M_AZURE_EMIT, scale=(1.0, 0.55, 1.15))
    pb.box("Chest", (0, 0.36, 3.48), (0.64, 0.30, 0.62), M_PEARL, bevel=0.04)
    pb.box("Chest", (0, 0.52, 3.48), (0.40, 0.13, 0.42), M_SKY_ARMOR, bevel=0.03)
    pb.sphere("Chest", (0, 0.58, 3.48), 0.11, M_AZURE_EMIT, scale=(1.0, 0.5, 1.0))

    # --- 2) Noble Winged Valkyrie Helmet, Dark Sapphire Face Mask + Glowing Azure Visor & Twin Flowing Tails ---
    pb.cone("Neck", (0, 0.0, 3.92), 0.125, 0.105, 0.24, M_NAVY)
    pb.sphere("Head", (0, 0.0, 4.30), 0.27, M_PEARL, scale=(0.92, 1.04, 1.10))
    # Dark recessed visor frame + crisp glowing cyan heroic eyes strip!
    pb.box("Head", (0, -0.21, 4.26), (0.34, 0.12, 0.17), M_NAVY, bevel=0.02)
    pb.box("Head", (0, -0.26, 4.28), (0.30, 0.08, 0.085), M_AZURE_EMIT, bevel=0.015)
    pb.box("Head", (0, -0.23, 4.13), (0.22, 0.12, 0.11), M_PEARL, bevel=0.025)
    # Golden Valkyrie V-Crest Tiara & Ear-Wings
    for sx in (-1.0, 1.0):
        pb.box("Head", (sx * 0.20, -0.26, 4.54), (0.44, 0.055, 0.08), M_GOLD,
               rot=(math.radians(8.0), math.radians(-sx * 34.0), math.radians(sx * 14.0)), bevel=0.012)
        pb.feather_blade("Head", Vector((sx * 0.24, -0.02, 4.32)), 0.46, 0.13, 0.03,
                         yaw_deg=(58.0 if sx > 0 else 122.0), pitch_deg=0.0, roll_deg=(sx * 22.0), mat_idx=M_GOLD)
        # Twin graceful translucent energy ribbon tails cascading DOWN & BACK behind her shoulders (both pointing -Z!)
        pb.feather_blade("Head", Vector((sx * 0.14, 0.22, 4.24)), 1.25, 0.18, 0.03,
                         yaw_deg=(76.0 if sx > 0 else 104.0), pitch_deg=0.0, roll_deg=56.0, mat_idx=M_WING_GLOW)
    pb.sphere("Head", (0, -0.29, 4.43), 0.052, M_GOLD_EMIT, scale=(0.8, 0.6, 1.3))

    # --- 3) Orbiting Golden Halo Ring with 8 Radiant Azure Star Runes ---
    pb.torus("Halo_Ring", (0.0, 0.56, 4.32), 0.94, 0.032, M_GOLD, rot=(math.radians(90.0), 0.0, 0.0))
    pb.torus("Halo_Ring", (0.0, 0.56, 4.32), 0.79, 0.018, M_GOLD_EMIT, rot=(math.radians(90.0), 0.0, 0.0))
    for i in range(8):
        a = i * (2.0 * math.pi / 8.0)
        hx = math.cos(a) * 0.94
        hz = 4.32 + math.sin(a) * 0.94
        pb.box("Halo_Ring", (hx, 0.56, hz), (0.11, 0.05, 0.11), M_AZURE_EMIT, rot=(0.0, math.radians(45.0), 0.0), bevel=0.01)

    # --- 4) Signature 6 Articulated Glowing Energy Wings (10m Heroic Celestial Span!) ---
    wing_specs = [
        (1, 3.72, 3.55, 0.62, 24.0, 18.0, 4),
        (2, 3.44, 2.85, 0.52,  6.0, 24.0, 3),
        (3, 3.16, 2.15, 0.44, -18.0, 26.0, 3),
    ]
    for side, sx in (("L", +1.0), ("R", -1.0)):
        for tier, zr, slen, sw, pup, swp, nblades in wing_specs:
            bname = f"Wing_{side}{tier}"
            root_p = Vector((sx * 0.30, 0.44, zr))
            yaw_base = (swp if sx > 0 else 180.0 - swp)
            roll_base = (-pup if sx > 0 else pup)
            pb.feather_blade(bname, root_p, slen * 0.72, sw * 0.42, 0.065, yaw_base, 0.0, roll_base, M_PEARL)
            pb.feather_blade(bname, root_p + Vector((0.0, -0.02, 0.05)), slen * 0.58, sw * 0.22, 0.04,
                             yaw_base, 0.0, roll_base, M_GOLD)
            for bi in range(nblades):
                frac = bi / max(1, nblades - 1)
                blen = slen * (1.02 - frac * 0.26)
                bw = sw * (0.72 - frac * 0.14)
                extra_drop = frac * 16.0
                roll_b = (-(pup - extra_drop) if sx > 0 else (pup - extra_drop))
                off = Vector((sx * (0.14 + frac * 0.26), 0.04 + frac * 0.05, -frac * 0.16))
                mat_b = M_WING_GLOW if bi % 2 == 0 else M_GOLD_EMIT
                pb.feather_blade(bname, root_p + off, blen, bw, 0.028, yaw_base + sx * frac * 5.0, 0.0, roll_b, mat_b)

    # --- 5) Sculpted Valkyrie Pauldrons, Slim Arms & Forearm Wing-Shields ---
    for side, sx in (("L", +1.0), ("R", -1.0)):
        pb.box(f"Shoulder.{side}", (sx * 0.56, 0.0, 3.74), (0.46, 0.46, 0.26), M_PEARL,
               rot=(0.0, math.radians(-sx * 22.0), 0.0), bevel=0.04)
        pb.box(f"Shoulder.{side}", (sx * 0.68, 0.0, 3.86), (0.34, 0.36, 0.08), M_GOLD,
               rot=(0.0, math.radians(-sx * 28.0), 0.0), bevel=0.015)
        pb.box(f"Shoulder.{side}", (sx * 0.54, -0.22, 3.74), (0.26, 0.08, 0.14), M_SKY_ARMOR, bevel=0.015)
        pb.cone(f"UpperArm.{side}", (sx * 0.71, 0.0, 3.32), 0.125, 0.145, 0.68, M_NAVY,
                rot=(0.0, math.radians(sx * 18.0), 0.0))
        pb.box(f"UpperArm.{side}", (sx * 0.73, 0.0, 3.34), (0.20, 0.22, 0.44), M_PEARL,
               rot=(0.0, math.radians(sx * 18.0), 0.0), bevel=0.03)
        pb.sphere(f"LowerArm.{side}", (sx * 0.84, 0.0, 2.98), 0.105, M_GOLD)
        pb.cone(f"LowerArm.{side}", (sx * 0.92, -0.07, 2.66), 0.115, 0.155, 0.64, M_PEARL,
                rot=(math.radians(-12.0), math.radians(sx * 14.0), 0.0))
        pb.box(f"LowerArm.{side}", (sx * 1.02, -0.04, 2.66), (0.08, 0.22, 0.48), M_SKY_ARMOR,
               rot=(math.radians(-12.0), math.radians(sx * 14.0), 0.0), bevel=0.02)
        pb.box(f"LowerArm.{side}", (sx * 1.05, -0.04, 2.66), (0.04, 0.08, 0.34), M_AZURE_EMIT,
               rot=(math.radians(-12.0), math.radians(sx * 14.0), 0.0), bevel=0.01)
        pb.box(f"Hand.{side}", (sx * 1.03, -0.17, 2.22), (0.14, 0.16, 0.22), M_NAVY, bevel=0.025)

    # --- 6) Radiant Celestial Star-Lance ('Weapon_Lance', 3.85m long held heroically upward-forward!) ---
    lx, ly, lz = -1.04, -0.22, 2.22
    pb.cone("Weapon_Lance", (lx, ly - 0.55, lz), 0.042, 0.038, 2.80, M_GOLD, rot=(math.radians(90.0), 0.0, 0.0), segs=12)
    pb.box("Weapon_Lance", (lx, ly - 1.30, lz), (0.24, 0.34, 0.24), M_PEARL, bevel=0.03)
    for sz in (-1.0, 1.0):
        pb.box("Weapon_Lance", (lx, ly - 1.42, lz + sz * 0.30), (0.08, 0.32, 0.46), M_GOLD,
               rot=(math.radians(sz * 26.0), 0.0, 0.0), bevel=0.018)
    pb.cone("Weapon_Lance", (lx, ly - 2.22, lz), 0.16, 0.01, 1.55, M_AZURE_EMIT,
            rot=(math.radians(90.0), 0.0, 0.0), segs=4, scale=(0.55, 1.0, 1.35))
    pb.sphere("Weapon_Lance", (lx, ly - 1.38, lz), 0.11, M_GOLD_EMIT)
    pb.cone("Weapon_Lance", (lx, ly + 0.98, lz), 0.09, 0.01, 0.38, M_AZURE_EMIT, rot=(math.radians(-90.0), 0.0, 0.0), segs=6)

    # --- 7) Long Graceful Valkyrie Legs, Knee Crests & Winged Thruster Boots ---
    for side, sx in (("L", +1.0), ("R", -1.0)):
        pb.cone(f"UpperLeg.{side}", (sx * 0.28, -0.01, 1.82), 0.155, 0.205, 0.98, M_PEARL, scale=(0.94, 1.06, 1.0))
        pb.box(f"UpperLeg.{side}", (sx * 0.36, -0.01, 1.84), (0.10, 0.20, 0.62), M_SKY_ARMOR, bevel=0.02)
        pb.box(f"LowerLeg.{side}", (sx * 0.30, -0.18, 1.36), (0.20, 0.14, 0.34), M_GOLD,
               rot=(math.radians(-14.0), 0.0, 0.0), bevel=0.025)
        pb.cone(f"LowerLeg.{side}", (sx * 0.31, 0.01, 0.78), 0.125, 0.195, 1.06, M_PEARL, scale=(0.92, 1.08, 1.0))
        pb.box(f"LowerLeg.{side}", (sx * 0.31, -0.15, 0.80), (0.14, 0.10, 0.68), M_SKY_ARMOR, bevel=0.02)
        pb.box(f"LowerLeg.{side}", (sx * 0.31, 0.18, 0.74), (0.14, 0.12, 0.34), M_NAVY, bevel=0.02)
        pb.box(f"LowerLeg.{side}", (sx * 0.31, 0.24, 0.62), (0.10, 0.06, 0.14), M_AZURE_EMIT, bevel=0.01)
        pb.feather_blade(f"Foot.{side}", Vector((sx * 0.42, 0.04, 0.26)), 0.36, 0.12, 0.025,
                         yaw_deg=(58.0 if sx > 0 else 122.0), pitch_deg=0.0, roll_deg=(sx * 24.0), mat_idx=M_GOLD)
        pb.box(f"Foot.{side}", (sx * 0.32, -0.10, 0.11), (0.22, 0.48, 0.22), M_PEARL, bevel=0.03)
        pb.box(f"Foot.{side}", (sx * 0.32, -0.26, 0.08), (0.18, 0.22, 0.14), M_GOLD, bevel=0.02)
        pb.box(f"Foot.{side}", (sx * 0.32, 0.14, 0.09), (0.14, 0.14, 0.18), M_NAVY, bevel=0.02)

    body = pb.join_to_armature("SkySaintess_Body")

    # =========================================================================
    # Bake 7 Clean Heroic Mecha Animations (arms stay gracefully open, NEVER crossing chest!)
    # =========================================================================
    bpy.context.view_layer.objects.active = arm
    arm.animation_data_create()
    all_bones = [b.name for b in arm.pose.bones]

    def reset_pose():
        for b in arm.pose.bones:
            b.rotation_mode = "XYZ"
            b.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
            b.location = Vector((0.0, 0.0, 0.0))

    def set_rot(bname: str, rx: float = 0.0, ry: float = 0.0, rz: float = 0.0):
        arm.pose.bones[bname].rotation_euler = Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ")

    def set_wings(spread_deg: float, flutter_deg: float, phase: float):
        for tier, mult in ((1, 1.0), (2, 0.85), (3, 0.72)):
            f = flutter_deg * math.sin(phase - tier * 0.55)
            set_rot(f"Wing_L{tier}", rx=f * 0.4, ry=(spread_deg * 0.35 + f) * mult, rz=-(spread_deg + f) * mult)
            set_rot(f"Wing_R{tier}", rx=f * 0.4, ry=-(spread_deg * 0.35 + f) * mult, rz=(spread_deg + f) * mult)

    def kf_all(frame: int):
        for bn in all_bones:
            p = arm.pose.bones[bn]
            p.keyframe_insert(data_path="rotation_euler", frame=frame)
            if bn in ("Root", "Hips"):
                p.keyframe_insert(data_path="location", frame=frame)

    actions = []

    # 1) Hover_Idle (60f): Majestic Valkyrie hover — lance held proudly out at right side, wings open!
    act = bpy.data.actions.new("Hover_Idle")
    arm.animation_data.action = act
    for f in range(0, 61, 6):
        ph = 2.0 * math.pi * (f / 60.0)
        reset_pose()
        arm.pose.bones["Root"].location = Vector((0.0, 0.0, 0.42 + 0.16 * math.sin(ph)))
        set_rot("Chest", rx=2.5 * math.sin(ph))
        set_rot("Head", rx=-2.0 * math.sin(ph), rz=4.0 * math.sin(ph * 0.5))
        set_rot("Halo_Ring", ry=360.0 * (f / 60.0))
        # Open heroic stance: Left arm gently poised outward, Right arm holds Celestial Lance diagonally skyward-forward
        set_rot("UpperArm.L", rx=-6.0, rz=-16.0)
        set_rot("LowerArm.L", rx=-12.0, rz=-8.0)
        set_rot("UpperArm.R", rx=-10.0, rz=24.0)
        set_rot("LowerArm.R", rx=-16.0, rz=12.0)
        set_rot("Weapon_Lance", rx=62.0, rz=-18.0)
        set_rot("UpperLeg.L", rx=8.0)
        set_rot("LowerLeg.L", rx=-14.0)
        set_rot("UpperLeg.R", rx=-4.0)
        set_rot("LowerLeg.R", rx=-8.0)
        set_wings(spread_deg=14.0, flutter_deg=7.0, phase=ph)
        kf_all(f)
    actions.append(act)

    # 2) Glide_Strafe (40f)
    act = bpy.data.actions.new("Glide_Strafe")
    arm.animation_data.action = act
    for f in range(0, 41, 5):
        ph = 2.0 * math.pi * (f / 40.0)
        reset_pose()
        arm.pose.bones["Root"].location = Vector((0.0, 0.0, 0.62 + 0.12 * math.sin(ph)))
        set_rot("Hips", rx=-14.0, ry=8.0 * math.sin(ph))
        set_rot("Chest", rx=10.0)
        set_rot("Halo_Ring", ry=360.0 * (f / 40.0))
        set_rot("UpperArm.L", rx=12.0, rz=-24.0)
        set_rot("UpperArm.R", rx=-18.0, rz=22.0)
        set_rot("Weapon_Lance", rx=-16.0)
        set_rot("UpperLeg.L", rx=20.0)
        set_rot("LowerLeg.L", rx=-26.0)
        set_rot("UpperLeg.R", rx=10.0)
        set_rot("LowerLeg.R", rx=-16.0)
        set_wings(spread_deg=-10.0, flutter_deg=9.0, phase=ph)
        kf_all(f)
    actions.append(act)

    # 3) Lance_Sweep (36f)
    act = bpy.data.actions.new("Lance_Sweep")
    arm.animation_data.action = act
    for f in range(0, 37, 4):
        t = f / 36.0
        swing = math.sin(t * math.pi)
        reset_pose()
        arm.pose.bones["Root"].location = Vector((0.0, 0.0, 0.55 + 0.25 * swing))
        set_rot("Spine", rz=-22.0 + 48.0 * swing)
        set_rot("UpperArm.R", rx=-28.0 * swing - 10.0, rz=34.0 * swing + 14.0)
        set_rot("LowerArm.R", rx=-18.0 * swing)
        set_rot("Weapon_Lance", rx=-24.0 * swing, rz=14.0 * swing)
        set_rot("UpperArm.L", rx=-12.0, rz=-26.0 * swing - 10.0)
        set_rot("Halo_Ring", ry=360.0 * t)
        set_wings(spread_deg=18.0 + 18.0 * swing, flutter_deg=6.0, phase=t * 6.28)
        kf_all(f)
    actions.append(act)

    # 4) Ult_FeatherRain (60f): Majestic wide-open angelic ascent — arms spread heroically outward, lance pointing skyward!
    act = bpy.data.actions.new("Ult_FeatherRain")
    arm.animation_data.action = act
    for f in range(0, 61, 5):
        t = f / 60.0
        rise = math.sin(min(1.0, t * 1.4) * math.pi * 0.5)
        burst = max(0.0, (t - 0.35) / 0.65)
        reset_pose()
        arm.pose.bones["Root"].location = Vector((0.0, 0.0, 0.55 + 1.35 * rise))
        set_rot("Chest", rx=12.0 * rise)
        set_rot("Head", rx=8.0 * rise)
        set_rot("UpperArm.R", rx=-18.0 * rise, rz=62.0 * rise)
        set_rot("LowerArm.R", rx=-22.0 * rise, rz=16.0 * rise)
        set_rot("Weapon_Lance", rx=-64.0 * rise)
        set_rot("UpperArm.L", rx=-16.0 * rise, rz=-56.0 * rise)
        set_rot("LowerArm.L", rx=-18.0 * rise)
        set_rot("Halo_Ring", ry=720.0 * t)
        set_wings(spread_deg=36.0 * rise + 16.0 * burst, flutter_deg=9.0, phase=t * 12.56)
        kf_all(f)
    actions.append(act)

    # 5) Ult_AstralGrid (60f)
    act = bpy.data.actions.new("Ult_AstralGrid")
    arm.animation_data.action = act
    for f in range(0, 61, 5):
        t = f / 60.0
        open_p = 0.0 if t < 0.35 else min(1.0, (t - 0.35) / 0.30)
        reset_pose()
        arm.pose.bones["Root"].location = Vector((0.0, 0.0, 0.85 + 0.35 * math.sin(t * math.pi)))
        set_rot("UpperArm.L", rx=-24.0 + 16.0 * open_p, rz=10.0 - 72.0 * open_p)
        set_rot("UpperArm.R", rx=-24.0 + 16.0 * open_p, rz=-10.0 + 72.0 * open_p)
        set_rot("Weapon_Lance", rx=-45.0 * open_p)
        set_rot("Chest", rx=-8.0 + 18.0 * open_p)
        set_rot("Halo_Ring", ry=1080.0 * t)
        set_wings(spread_deg=-12.0 + 58.0 * open_p, flutter_deg=8.0, phase=t * 12.56)
        kf_all(f)
    actions.append(act)

    # 6) Ult_DawnStarfall (72f): Ultimate #3 Full Angelic Overdrive!
    act = bpy.data.actions.new("Ult_DawnStarfall")
    arm.animation_data.action = act
    for f in range(0, 73, 6):
        t = f / 72.0
        charge = min(1.0, t / 0.55)
        release = max(0.0, (t - 0.55) / 0.45)
        reset_pose()
        arm.pose.bones["Root"].location = Vector((0.0, 0.0, 0.70 + 1.65 * charge - 0.35 * release))
        set_rot("Chest", rx=18.0 * charge - 26.0 * release)
        set_rot("Head", rx=12.0 * charge - 16.0 * release)
        set_rot("UpperArm.R", rx=-24.0 * charge, rz=74.0 * charge - 36.0 * release)
        set_rot("Weapon_Lance", rx=-72.0 * charge + 56.0 * release)
        set_rot("UpperArm.L", rx=-22.0 * charge, rz=-66.0 * charge)
        set_rot("Halo_Ring", ry=1440.0 * t)
        set_wings(spread_deg=46.0 * charge + 14.0 * release, flutter_deg=11.0, phase=t * 18.84)
        kf_all(f)
    actions.append(act)

    # 7) Party_Cheer (48f)
    act = bpy.data.actions.new("Party_Cheer")
    arm.animation_data.action = act
    for f in range(0, 49, 4):
        ph = 2.0 * math.pi * (f / 48.0)
        reset_pose()
        arm.pose.bones["Root"].location = Vector((0.0, 0.0, 0.20 + 0.14 * abs(math.sin(ph))))
        set_rot("UpperArm.L", rx=-20.0, rz=-56.0 + 14.0 * math.sin(ph * 2.0))
        set_rot("LowerArm.L", rx=-16.0 + 12.0 * math.sin(ph * 2.0))
        set_rot("UpperArm.R", rx=-12.0, rz=24.0)
        set_rot("Weapon_Lance", rx=-38.0)
        set_rot("Head", ry=6.0 * math.sin(ph))
        set_rot("Halo_Ring", ry=360.0 * (f / 48.0))
        set_wings(spread_deg=24.0, flutter_deg=12.0, phase=ph * 2.0)
        kf_all(f)
    actions.append(act)

    arm.animation_data.action = None
    for a in actions:
        a.use_fake_user = True
        tr = arm.animation_data.nla_tracks.new()
        tr.name = a.name
        st = tr.strips.new(a.name, int(round(a.frame_range[0])), a)
        st.name = a.name
        tr.mute = False

    # Export GLB
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = arm
    out_glb.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(out_glb.resolve()),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_materials="EXPORT",
        export_skins=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_nla_strips=True,
        export_nla_strips_merged_animation_name="",
        export_optimize_animation_size=True,
        export_force_sampling=True,
    )
    print(f"[EXPORT] {out_glb.resolve()} ({out_glb.stat().st_size/1024:.1f} KB, polys={len(body.data.polygons)}, anims={len(actions)})")

    if preview_png or portrait_png:
        # Majestic Hover_Idle pose with balanced studio lighting so pearl armor, gold trim & azure visor shine cleanly!
        for tr in arm.animation_data.nla_tracks:
            tr.mute = (tr.name != "Hover_Idle")
        bpy.context.scene.frame_set(15)
        bpy.context.view_layer.update()

        scene = bpy.context.scene
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = 24
        scene.view_settings.view_transform = "AgX"
        scene.world = bpy.data.worlds.new("SkySaintessStudio")
        scene.world.use_nodes = True
        bg = scene.world.node_tree.nodes.get("Background")
        bg.inputs[0].default_value = (0.04, 0.10, 0.22, 1.0)
        bg.inputs[1].default_value = 0.70

        for lname, col, energy, pos in [
            ("KeyGold", (1.0, 0.94, 0.84), 320.0, (-4.2, -7.2, 6.0)),
            ("FillCyan", (0.45, 0.80, 1.0), 190.0, (5.0, -5.8, 3.8)),
            ("RimStar", (0.72, 0.90, 1.0), 280.0, (0.0, 5.5, 6.2)),
        ]:
            ld = bpy.data.lights.new(lname, type="AREA")
            ld.color = col
            ld.energy = energy
            ld.size = 4.2
            lo = bpy.data.objects.new(lname, ld)
            lo.location = Vector(pos)
            lo.rotation_euler = (Vector((0.0, 0.0, 3.0)) - lo.location).to_track_quat("-Z", "Y").to_euler()
            scene.collection.objects.link(lo)

        cd = bpy.data.cameras.new("Cam")
        co = bpy.data.objects.new("Cam", cd)
        scene.collection.objects.link(co)
        scene.camera = co

        if preview_png:
            scene.render.resolution_x = 1080
            scene.render.resolution_y = 720
            cd.lens = 35.0
            co.location = Vector((-1.8, -11.4, 3.2))
            co.rotation_euler = (Vector((0.0, 0.0, 2.9)) - co.location).to_track_quat("-Z", "Y").to_euler()
            preview_png.parent.mkdir(parents=True, exist_ok=True)
            scene.render.filepath = str(preview_png.resolve())
            bpy.ops.render.render(write_still=True)
            print(f"[PREVIEW] {preview_png.resolve()}")

        if portrait_png:
            scene.render.resolution_x = 512
            scene.render.resolution_y = 640
            cd.lens = 44.0
            co.location = Vector((-0.8, -6.8, 4.1))
            co.rotation_euler = (Vector((0.0, 0.0, 3.85)) - co.location).to_track_quat("-Z", "Y").to_euler()
            portrait_png.parent.mkdir(parents=True, exist_ok=True)
            scene.render.filepath = str(portrait_png.resolve())
            bpy.ops.render.render(write_still=True)
            print(f"[PORTRAIT] {portrait_png.resolve()}")


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(DEFAULT_OUT))
    ap.add_argument("--portrait", default="")
    ap.add_argument("--preview", default="")
    args = ap.parse_args(argv)
    build_sky_saintess(
        Path(args.out).resolve(),
        Path(args.portrait).resolve() if args.portrait else None,
        Path(args.preview).resolve() if args.preview else None,
    )


if __name__ == "__main__":
    main()
