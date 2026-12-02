"""Build v0.10.0_dev3 Flagship Boss: 26m 36-Bone Sculpted Jade-Gold Eastern River Dragon (沧澜镇水真龙)
+ 1:1 Cycles Studio Portrait (game/assets/portraits/river_dragon.png).

Outputs:
  1) game/assets/slice/v010_boss_river_dragon.glb
       - 36-bone skeletal Armature (Root, Spine_00..15, Neck_00..02, Head, Jaw, Whisker_L/R,
         4x Upper/Lower Legs, TailPlume, PearlSocket)
       - Sculpted Eastern Dragon anatomy: elongated horned head, branched golden deer antlers,
         blazing cyan-gold eyes, articulated fanged jaw, flowing whiskers, golden mane ruff,
         jade-turquoise scaled serpentine torso with golden belly plates & dorsal fin crests,
         4 five-clawed legs with flame elbow-tufts, luminous Chest Dragon Pearl & fan tail plume
       - 7 smooth skeletal NLA animation clips:
           Submerged_Lurk, Water_Erupt_Rise, Sky_Coil_Idle, Thunder_Roar,
           Tail_Tidal_Whip, Spiral_Dive, Victory_Ascend
  2) game/assets/portraits/river_dragon.png (512x640 dramatic Cycles portrait for Boss Cutscene & HUD)

Usage (Blender 5.3 CLI):
  blender --background --factory-startup --python tools/build_v010_river_dragon.py -- \
      [--preview <studio_full.png>]
"""
from __future__ import annotations

import argparse
import json
import math
import struct
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
GLB_OUT = ROOT / "game" / "assets" / "slice" / "v010_boss_river_dragon.glb"
PORTRAIT_OUT = ROOT / "game" / "assets" / "portraits" / "river_dragon.png"


def make_mat(name, rgba, metallic=0.0, roughness=0.38, emit=None, emit_s=0.0, coat=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if coat > 0.0 and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat
    if emit is not None and emit_s > 0.0:
        bsdf.inputs["Emission Color"].default_value = emit
        bsdf.inputs["Emission Strength"].default_value = emit_s
    return m


def spine_curve_point(t: float) -> Vector:
    """26m majestic Eastern River Dragon S-coil curve (t=0: chest/neck base, t=1: tail tip).
    Faces -Y in Blender (Godot +Z forward toward the player!).
    """
    # Arc extends along +Y (receding behind the head) with heroic horizontal S-coils & vertical undulation
    y = -2.2 + t * 18.8
    x = math.sin(t * math.pi * 2.35) * (3.6 * (0.35 + 0.65 * math.sin(t * math.pi)))
    z = 6.2 - 1.5 * t + math.sin(t * math.pi * 2.1 + 0.55) * 1.95
    return Vector((x, y, z))


def spine_radius(t: float) -> float:
    if t < 0.12:
        return 0.72 + (t / 0.12) * 0.34
    if t < 0.55:
        return 1.06 - ((t - 0.12) / 0.43) * 0.24
    return max(0.16, 0.82 * ((1.0 - (t - 0.55) / 0.45) ** 0.82))


def build_river_dragon(out_glb: Path, portrait_png: Path, preview_png: Path | None):
    bpy.ops.wm.read_factory_settings(use_empty=True)

    # Rich Imperial Jade-Gold Eastern River Dragon Material Palette (deep royal jewel tones, zero blowout!)
    M_JADE_SCALE = make_mat("Dragon_JadeScale", (0.03, 0.26, 0.30, 1.0), 0.44, 0.24, (0.01, 0.10, 0.14, 1.0), 0.10, coat=0.75)
    M_DEEP_AZURE = make_mat("Dragon_DeepAzure", (0.02, 0.12, 0.24, 1.0), 0.38, 0.28, coat=0.65)
    M_GOLD_BELLY = make_mat("Dragon_GoldBelly", (0.86, 0.64, 0.18, 1.0), 0.90, 0.24, coat=0.35)
    M_GOLD_ANTLER = make_mat("Dragon_GoldAntler", (0.94, 0.74, 0.22, 1.0), 0.94, 0.18, (0.88, 0.64, 0.16, 1.0), 0.16, coat=0.45)
    M_FIN_CYAN = make_mat("Dragon_FinCyan", (0.06, 0.62, 0.72, 1.0), 0.24, 0.20, (0.08, 0.74, 0.86, 1.0), 0.65, coat=0.60)
    M_MANE_CRIMSON = make_mat("Dragon_ManeGoldRed", (0.58, 0.10, 0.08, 1.0), 0.26, 0.34, (0.48, 0.10, 0.06, 1.0), 0.18)
    M_EYE_GLOW = make_mat("Dragon_EyeBlaze", (1.0, 0.80, 0.14, 1.0), 0.05, 0.08, (1.0, 0.74, 0.10, 1.0), 2.4)
    M_FANG_IVORY = make_mat("Dragon_FangIvory", (0.95, 0.92, 0.82, 1.0), 0.06, 0.22, coat=0.50)
    M_THROAT_GLOW = make_mat("Dragon_ThroatCyan", (0.08, 0.68, 0.92, 1.0), 0.0, 0.15, (0.10, 0.76, 1.0, 1.0), 1.8)
    M_PEARL = make_mat("Dragon_PearlCore", (0.10, 0.76, 0.96, 1.0), 0.14, 0.06, (0.14, 0.78, 0.98, 1.0), 1.55, coat=0.95)
    M_PUPIL = make_mat("Dragon_ObsidianPupil", (0.02, 0.03, 0.05, 1.0), 0.20, 0.06, coat=0.90)
    MATS = [
        M_JADE_SCALE,   # 0
        M_DEEP_AZURE,   # 1
        M_GOLD_BELLY,   # 2
        M_GOLD_ANTLER,  # 3
        M_FIN_CYAN,     # 4
        M_MANE_CRIMSON, # 5
        M_EYE_GLOW,     # 6
        M_FANG_IVORY,   # 7
        M_THROAT_GLOW,  # 8
        M_PEARL,        # 9
        M_PUPIL,        # 10
    ]

    # 1. Build 36-Bone Skeletal Dragon Armature
    arm_data = bpy.data.armatures.new("Dragon_Armature_Data")
    arm_obj = bpy.data.objects.new("Dragon_Armature", arm_data)
    bpy.context.scene.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")
    eb = arm_data.edit_bones

    def add_bone(name: str, head: Vector, tail: Vector, parent: str | None = None):
        b = eb.new(name)
        b.head = head
        if (tail - head).length < 0.05:
            tail = head + Vector((0, -0.35, 0))
        b.tail = tail
        if parent and parent in eb:
            b.parent = eb[parent]
        return b

    # Root bone centered at ground-origin (0, 0, 0) -> (0, 0, 1.5)
    add_bone("Root", Vector((0, 0, 0.0)), Vector((0, 0, 1.5)), None)

    # 16 serpentine Spine bones along the 26m S-coil (Spine_00 at chest -> Spine_15 at tail end)
    n_spine = 16
    spine_pts = [spine_curve_point(i / float(n_spine)) for i in range(n_spine + 1)]
    for i in range(n_spine):
        pname = "Root" if i == 0 else f"Spine_{i - 1:02d}"
        add_bone(f"Spine_{i:02d}", spine_pts[i], spine_pts[i + 1], pname)
    add_bone("TailPlume", spine_pts[-1], spine_pts[-1] + (spine_pts[-1] - spine_pts[-2]).normalized() * 2.2, f"Spine_{n_spine - 1:02d}")

    # Graceful S-arched Neck (3 bones rising forward from Spine_00 to hero Head!)
    p_chest = spine_pts[0]
    p_n1 = p_chest + Vector((0.0, -1.25, 0.92))
    p_n2 = p_n1 + Vector((0.0, -1.15, 0.78))
    p_head = p_n2 + Vector((0.0, -1.05, 0.25))
    add_bone("Neck_00", p_chest, p_n1, "Spine_00")
    add_bone("Neck_01", p_n1, p_n2, "Neck_00")
    add_bone("Neck_02", p_n2, p_head, "Neck_01")

    # Head, Articulated Jaw, Twin Antlers & Twin Whiskers
    head_tip = p_head + Vector((0.0, -2.55, -0.18))
    add_bone("Head", p_head, head_tip, "Neck_02")
    jaw_pivot = p_head + Vector((0.0, -0.52, -0.44))
    add_bone("Jaw", jaw_pivot, jaw_pivot + Vector((0.0, -1.95, -0.18)), "Head")
    add_bone("Antler_L", p_head + Vector(( 0.42,  0.10, 0.56)), p_head + Vector(( 1.35,  1.85, 2.05)), "Head")
    add_bone("Antler_R", p_head + Vector((-0.42,  0.10, 0.56)), p_head + Vector((-1.35,  1.85, 2.05)), "Head")
    add_bone("Whisker_L", p_head + Vector(( 0.58, -1.85, -0.12)), p_head + Vector(( 2.45, -1.45, -1.25)), "Head")
    add_bone("Whisker_R", p_head + Vector((-0.58, -1.85, -0.12)), p_head + Vector((-2.45, -1.45, -1.25)), "Head")

    # Glowing Chest Dragon Pearl Socket floating right in front of chest & claws!
    pearl_center = p_chest + Vector((0.0, -2.35, -0.45))
    add_bone("PearlSocket", pearl_center, pearl_center + Vector((0.0, -0.65, 0.0)), "Spine_00")

    # 4 Imperial 5-Clawed Dragon Limbs (Front Left/Right attached to Spine_01, Rear Left/Right attached to Spine_08)
    fl_base = spine_pts[1] + Vector(( 0.85, -0.25, -0.45))
    fr_base = spine_pts[1] + Vector((-0.85, -0.25, -0.45))
    bl_base = spine_pts[8] + Vector(( 0.72,  0.10, -0.40))
    br_base = spine_pts[8] + Vector((-0.72,  0.10, -0.40))

    add_bone("Leg_FL_Up", fl_base, fl_base + Vector(( 0.85, -1.05, -0.85)), "Spine_01")
    add_bone("Leg_FL_Lo", fl_base + Vector(( 0.85, -1.05, -0.85)), fl_base + Vector(( 0.15, -1.95, -0.65)), "Leg_FL_Up")
    add_bone("Leg_FR_Up", fr_base, fr_base + Vector((-0.85, -1.05, -0.85)), "Spine_01")
    add_bone("Leg_FR_Lo", fr_base + Vector((-0.85, -1.05, -0.85)), fr_base + Vector((-0.15, -1.95, -0.65)), "Leg_FR_Up")
    add_bone("Leg_BL_Up", bl_base, bl_base + Vector(( 0.75, -0.45, -1.05)), "Spine_08")
    add_bone("Leg_BL_Lo", bl_base + Vector(( 0.75, -0.45, -1.05)), bl_base + Vector(( 0.35, -1.45, -1.35)), "Leg_BL_Up")
    add_bone("Leg_BR_Up", br_base, br_base + Vector((-0.75, -0.45, -1.05)), "Spine_08")
    add_bone("Leg_BR_Lo", br_base + Vector((-0.75, -0.45, -1.05)), br_base + Vector((-0.35, -1.45, -1.35)), "Leg_BR_Up")

    print(f"  Created Dragon_Armature with {len(arm_data.edit_bones)} bones", flush=True)
    bpy.ops.object.mode_set(mode="OBJECT")

    # 2. Sculpt Dragon Mesh with exact bmesh deform-layer weights (never relies on unindexed v.index!)
    bm = bmesh.new()
    dvert_lay = bm.verts.layers.deform.verify()
    bone_names = [b.name for b in arm_data.bones]
    bone_idx = {name: i for i, name in enumerate(bone_names)}

    def assign_verts(verts, weights: dict[str, float]):
        for v in verts:
            dv = v[dvert_lay]
            for bname, wt in weights.items():
                bi = bone_idx.get(bname)
                if bi is not None and wt > 1e-4:
                    dv[bi] = wt

    def add_box(center, size, mat_idx, weights, rot_deg=(0, 0, 0), smooth=True):
        sx, sy, sz = size
        m = Matrix.Translation(center) @ Euler(tuple(math.radians(a) for a in rot_deg), "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((sx, sy, sz, 1.0))
        ret = bmesh.ops.create_cube(bm, size=1.0, matrix=m)
        vset = set(ret["verts"])
        for f in bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = mat_idx
                f.smooth = smooth
        assign_verts(ret["verts"], weights)

    def add_sphere(center, scale_xyz, mat_idx, weights, segs=14, rings=8):
        sx, sy, sz = scale_xyz
        m = Matrix.Translation(center) @ Matrix.Diagonal((sx, sy, sz, 1.0))
        ret = bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0, matrix=m)
        vset = set(ret["verts"])
        for f in bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = mat_idx
                f.smooth = True
        assign_verts(ret["verts"], weights)

    def add_tube(p0, p1, r0, r1, mat_idx, weights, segs=10):
        v0, v1 = Vector(p0), Vector(p1)
        dv = v1 - v0
        ln = dv.length
        if ln < 1e-4:
            return
        mid = (v0 + v1) * 0.5
        q = Vector((0, 0, 1)).rotation_difference(dv.normalized())
        m = Matrix.Translation(mid) @ q.to_matrix().to_4x4()
        ret = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r0, radius2=r1, depth=ln, matrix=m)
        vset = set(ret["verts"])
        for f in bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = mat_idx
                f.smooth = True
        assign_verts(ret["verts"], weights)

    # A) Smoothly lofted 26m Serpentine Body + Neck (48 rings, dual-bone blended weights!)
    # Combine Neck (3 stations backwards from head) + Spine (36 stations) = continuous sculpted torso!
    loft_stations: list[tuple[Vector, float, dict[str, float]]] = []
    neck_pts = [p_head, p_n2, p_n1, p_chest]
    neck_rads = [0.64, 0.72, 0.78, 0.86]
    neck_bones = ["Neck_02", "Neck_01", "Neck_00", "Spine_00"]
    for i in range(3):
        for sub in range(3):
            u = sub / 3.0
            pt = neck_pts[i].lerp(neck_pts[i + 1], u)
            rad = neck_rads[i] * (1.0 - u) + neck_rads[i + 1] * u
            w = {neck_bones[i]: 1.0 - u, neck_bones[i + 1]: u}
            loft_stations.append((pt, rad, w))

    n_body_samples = 42
    for s in range(n_body_samples + 1):
        t = s / float(n_body_samples)
        pt = spine_curve_point(t)
        rad = spine_radius(t)
        fb = t * (n_spine - 1)
        b0 = min(n_spine - 1, int(fb))
        b1 = min(n_spine - 1, b0 + 1)
        frac = fb - b0
        if b0 == b1:
            w = {f"Spine_{b0:02d}": 1.0}
        else:
            w = {f"Spine_{b0:02d}": 1.0 - frac, f"Spine_{b1:02d}": frac}
        loft_stations.append((pt, rad, w))

    # Loft 14-sided muscular cross-section (slightly flat golden belly underside + ridge dorsal crest!)
    ring_segs = 14
    rings_v: list[list[bmesh.types.BMVert]] = []
    ring_frames: list[tuple[Vector, Vector, Vector]] = []
    for idx, (pt, rad, w) in enumerate(loft_stations):
        if idx == 0:
            tang = (loft_stations[1][0] - pt).normalized()
        elif idx == len(loft_stations) - 1:
            tang = (pt - loft_stations[idx - 1][0]).normalized()
        else:
            tang = (loft_stations[idx + 1][0] - loft_stations[idx - 1][0]).normalized()
        up_ref = Vector((0, 0, 1))
        right = tang.cross(up_ref)
        if right.length < 1e-4:
            right = Vector((1, 0, 0))
        right.normalize()
        up = right.cross(tang).normalized()
        ring_frames.append((tang, right, up))

        rv = []
        for k in range(ring_segs):
            ang = (k / float(ring_segs)) * math.tau
            # ang=0 is top dorsal ridge, pi is bottom golden belly!
            rx = math.sin(ang) * rad * 1.04
            rz = math.cos(ang) * rad * (1.14 if math.cos(ang) > 0 else 0.84)
            v = bm.verts.new(pt + right * rx + up * rz)
            rv.append(v)
        bm.verts.ensure_lookup_table()
        assign_verts(rv, w)
        rings_v.append(rv)

    for i in range(len(rings_v) - 1):
        r0, r1 = rings_v[i], rings_v[i + 1]
        for k in range(ring_segs):
            nk = (k + 1) % ring_segs
            f = bm.faces.new((r0[k], r0[nk], r1[nk], r1[k]))
            # Bottom 4 quads = Imperial Gold Belly Plates; Mid flanks = Jade Scales; Upper ridge = Deep Azure!
            if 5 <= k <= 8:
                f.material_index = 2
            elif k in (0, 1, 13):
                f.material_index = 1 if i % 2 == 0 else 0
            else:
                f.material_index = 0
            f.smooth = True

    # Cap tail tip cleanly
    tip_v = bm.verts.new(loft_stations[-1][0] + ring_frames[-1][0] * 0.45)
    bm.verts.ensure_lookup_table()
    assign_verts([tip_v], {"TailPlume": 1.0})
    for k in range(ring_segs):
        nk = (k + 1) % ring_segs
        f = bm.faces.new((rings_v[-1][k], rings_v[-1][nk], tip_v))
        f.material_index = 0
        f.smooth = True

    # B) Layered Sweeping Turquoise-Gold Dorsal Fin Spines & Side Armor Scale Crests along full 26m body!
    for idx in range(2, len(loft_stations) - 1, 2):
        pt, rad, w = loft_stations[idx]
        tang, right, up = ring_frames[idx]
        fin_h = max(0.32, rad * 1.18)
        fin_base = pt + up * (rad * 1.04)
        fin_tip = fin_base + up * fin_h + tang * (fin_h * 0.65)
        add_tube(fin_base, fin_tip, rad * 0.16, 0.03, 4 if idx % 4 == 0 else 3, w, segs=6)
        # Side golden rib armor ridges for unmistakable sculpted silhouette
        if idx % 4 == 0 and rad > 0.45:
            for sgn in (-1.0, 1.0):
                sp0 = pt + right * (sgn * rad * 0.95) + up * (rad * 0.15)
                sp1 = sp0 + right * (sgn * rad * 0.25) + tang * (rad * 0.45)
                add_tube(sp0, sp1, rad * 0.10, 0.03, 2, w, segs=5)

    # C) Flowing Fan Tail Plume (`TailPlume`)
    t_end, _, _ = loft_stations[-1]
    t_tang, t_right, t_up = ring_frames[-1]
    for fan_i in range(-3, 4):
        spread = fan_i * 0.36
        p_tip = t_end + t_tang * 2.55 + t_right * (spread * 1.35) + t_up * (abs(spread) * 0.45 + 0.35)
        add_tube(t_end, p_tip, 0.22, 0.05, 4 if abs(fan_i) % 2 == 1 else 3, {"TailPlume": 1.0}, segs=6)
    add_sphere(t_end + t_tang * 0.65, (0.55, 0.72, 0.38), 5, {"TailPlume": 1.0}, 10, 6)

    # D) Majestic Sculpted Eastern Dragon Head (`Head`) & Articulated Fanged Jaw (`Jaw`)!
    hw = {"Head": 1.0}
    jw = {"Jaw": 1.0}
    # Angular sculpted cranium + tapered hexagonal imperial snout + central golden nasal crest!
    add_box(p_head + Vector((0, -0.35, 0.24)), (1.55, 1.72, 1.24), 0, hw, (8, 0, 0))
    add_box(p_head + Vector((0, -0.45, 0.72)), (1.10, 1.48, 0.42), 1, hw, (14, 0, 0))
    add_box(p_head + Vector((0, -1.52, 0.18)), (1.16, 1.85, 0.66), 0, hw, (6, 0, 0))
    add_box(p_head + Vector((0, -1.55, 0.50)), (0.48, 1.75, 0.26), 3, hw, (8, 0, 0))  # Gilded nasal spine!
    add_box(p_head + Vector((0, -2.42, 0.12)), (1.18, 0.72, 0.56), 1, hw, (-4, 0, 0))
    # Flared imperial nose scroll crests, fierce angled golden brows & blazing amber eyes with obsidian slit pupils!
    for sgn in (-1.0, 1.0):
        add_box(p_head + Vector((sgn * 0.48, -2.52, 0.34)), (0.34, 0.44, 0.28), 3, hw, (-18, sgn * 20, sgn * 14))
        add_sphere(p_head + Vector((sgn * 0.34, -2.74, 0.12)), (0.12, 0.10, 0.12), 10, hw, 8, 6)
        # Fierce swept golden eyebrow crest + glowing golden dragon eye + sharp vertical obsidian slit pupil!
        add_box(p_head + Vector((sgn * 0.68, -0.96, 0.64)), (0.52, 0.92, 0.22), 3, hw, (-18, sgn * 22, -sgn * 20))
        add_sphere(p_head + Vector((sgn * 0.68, -1.08, 0.34)), (0.21, 0.24, 0.20), 6, hw, 12, 8)
        add_box(p_head + Vector((sgn * 0.80, -1.22, 0.34)), (0.06, 0.08, 0.24), 10, hw, (0, 0, -sgn * 25), smooth=False)
        # Swept-back flowing imperial crimson-gold mane plumes framing cheek & neck!
        for mi in range(5):
            mp0 = p_head + Vector((sgn * 0.80, 0.05 + mi * 0.10, -0.18 + mi * 0.22))
            mp1 = mp0 + Vector((sgn * (0.48 + mi * 0.04), 1.48, 0.24 + mi * 0.08))
            add_tube(mp0, mp1, 0.18, 0.03, 5 if mi % 2 == 0 else 4, hw, segs=6)
    # Central crown mane spikes swept cleanly backward
    for ci in range(4):
        cp0 = p_head + Vector((0, 0.15 + ci * 0.36, 0.84 - ci * 0.06))
        add_tube(cp0, cp0 + Vector((0, 1.25, 0.58)), 0.18, 0.03, 5 if ci % 2 == 0 else 3, hw, segs=6)
    # Upper ivory fangs & luminous cyan dragon-breath throat core!
    add_sphere(p_head + Vector((0, -1.10, -0.22)), (0.44, 0.72, 0.30), 8, hw, 12, 8)
    for sgn in (-1.0, 1.0):
        add_tube(p_head + Vector((sgn * 0.46, -2.28, -0.12)), p_head + Vector((sgn * 0.44, -2.32, -0.68)), 0.10, 0.018, 7, hw, segs=6)
        for fi in range(3):
            fy = -1.25 - fi * 0.30
            add_tube(p_head + Vector((sgn * 0.48, fy, -0.14)), p_head + Vector((sgn * 0.48, fy, -0.44)), 0.070, 0.014, 7, hw, segs=5)

    # Articulated Lower Jaw (`Jaw`) + goatee tufts + lower fangs
    add_box(jaw_pivot + Vector((0, -0.98, -0.06)), (0.96, 1.85, 0.38), 2, jw, (-6, 0, 0))
    add_box(jaw_pivot + Vector((0, -1.86, -0.02)), (0.86, 0.52, 0.34), 0, jw, (4, 0, 0))
    for sgn in (-1.0, 1.0):
        add_tube(jaw_pivot + Vector((sgn * 0.34, -1.72, 0.08)), jaw_pivot + Vector((sgn * 0.32, -1.78, 0.48)), 0.085, 0.016, 7, jw, segs=6)
    # Swept golden beard cascade beneath chin
    for bi in (-1, 0, 1):
        bp0 = jaw_pivot + Vector((bi * 0.22, -1.48, -0.22))
        add_tube(bp0, bp0 + Vector((bi * 0.24, 0.72, -0.92)), 0.12, 0.025, 3 if bi == 0 else 5, jw, segs=6)

    # E) Branched Imperial Golden Deer Antlers (`Antler_L` / `Antler_R`)!
    for sgn, bname in [(1.0, "Antler_L"), (-1.0, "Antler_R")]:
        aw = {bname: 1.0}
        a0 = p_head + Vector((sgn * 0.42,  0.10, 0.56))
        a1 = p_head + Vector((sgn * 0.88,  0.95, 1.42))
        a2 = p_head + Vector((sgn * 1.38,  1.88, 2.10))
        a3 = p_head + Vector((sgn * 1.65,  2.65, 2.75))
        add_tube(a0, a1, 0.16, 0.12, 3, aw, segs=8)
        add_tube(a1, a2, 0.12, 0.085, 3, aw, segs=8)
        add_tube(a2, a3, 0.085, 0.025, 3, aw, segs=6)
        add_tube(a1, a1 + Vector((sgn * 0.58, -0.25, 0.92)), 0.085, 0.02, 3, aw, segs=6)
        add_tube(a2, a2 + Vector((sgn * 0.45, -0.15, 0.88)), 0.075, 0.02, 4, aw, segs=6)

    # F) Smooth Flowing 8-Segment Imperial Dragon Whiskers (`Whisker_L` / `Whisker_R`)!
    for sgn, bname in [(1.0, "Whisker_L"), (-1.0, "Whisker_R")]:
        ww = {bname: 1.0}
        wpts = []
        for wi in range(9):
            u = wi / 8.0
            wx = sgn * (0.56 + u * 2.55 + math.sin(u * math.pi * 1.6) * 0.35)
            wy = -2.18 - math.sin(u * math.pi * 0.75) * 0.45 + u * 1.45
            wz = -0.06 - u * 0.95 + math.sin(u * math.pi * 2.0) * 0.28
            wpts.append(p_head + Vector((wx, wy, wz)))
        for wi in range(len(wpts) - 1):
            r0 = 0.072 * (1.0 - 0.72 * (wi / 8.0))
            r1 = 0.072 * (1.0 - 0.72 * ((wi + 1) / 8.0))
            add_tube(wpts[wi], wpts[wi + 1], r0, r1, 3, ww, segs=6)

    # G) Four Muscular 5-Clawed Imperial Dragon Legs + Golden Elbow Flame Tufts!
    leg_defs = [
        ("Leg_FL_Up", "Leg_FL_Lo", fl_base, fl_base + Vector(( 0.85, -1.05, -0.85)), fl_base + Vector(( 0.15, -1.95, -0.65)),  1.0),
        ("Leg_FR_Up", "Leg_FR_Lo", fr_base, fr_base + Vector((-0.85, -1.05, -0.85)), fr_base + Vector((-0.15, -1.95, -0.65)), -1.0),
        ("Leg_BL_Up", "Leg_BL_Lo", bl_base, bl_base + Vector(( 0.75, -0.45, -1.05)), bl_base + Vector(( 0.35, -1.45, -1.35)),  1.0),
        ("Leg_BR_Up", "Leg_BR_Lo", br_base, br_base + Vector((-0.75, -0.45, -1.05)), br_base + Vector((-0.35, -1.45, -1.35)), -1.0),
    ]
    for bup, blo, p0, p1, p2, sgn in leg_defs:
        add_sphere(p0, (0.48, 0.52, 0.46), 0, {bup: 1.0}, 10, 6)
        add_tube(p0, p1, 0.40, 0.28, 0, {bup: 1.0}, segs=8)
        add_sphere(p1, (0.30, 0.30, 0.30), 2, {bup: 0.5, blo: 0.5}, 8, 6)
        # Golden-cyan flame elbow plume!
        add_tube(p1, p1 + Vector((sgn * 0.55, 0.72, 0.22)), 0.14, 0.025, 4, {bup: 1.0}, segs=6)
        add_tube(p1, p2, 0.27, 0.20, 0, {blo: 1.0}, segs=8)
        add_sphere(p2, (0.28, 0.32, 0.22), 2, {blo: 1.0}, 10, 6)
        # 5 Imperial Claws splayed dramatically!
        for ci in range(-2, 3):
            c_dir = Vector((ci * 0.24 - sgn * 0.12, -0.78, -0.25 + abs(ci) * 0.08)).normalized()
            c_mid = p2 + c_dir * 0.38
            c_tip = c_mid + (c_dir + Vector((0, 0, -0.55))).normalized() * 0.32
            add_tube(p2, c_mid, 0.075, 0.055, 2, {blo: 1.0}, segs=6)
            add_tube(c_mid, c_tip, 0.055, 0.012, 7, {blo: 1.0}, segs=6)

    # H) Luminous Chest Dragon Pearl (`PearlSocket`) — Glowing celestial Azure-Gold Orb weakpoint!
    add_sphere(pearl_center, (0.64, 0.64, 0.64), 9, {"PearlSocket": 1.0}, 18, 12)
    # Twin golden celestial dragon-pearl halo bands orbiting the chest pearl!
    for seg in range(16):
        a0 = (seg / 16.0) * math.tau
        a1 = ((seg + 1) / 16.0) * math.tau
        q0 = pearl_center + Vector((math.cos(a0) * 0.92, math.sin(a0) * 0.45, math.sin(a0) * 0.78))
        q1 = pearl_center + Vector((math.cos(a1) * 0.92, math.sin(a1) * 0.45, math.sin(a1) * 0.78))
        add_tube(q0, q1, 0.045, 0.045, 3, {"PearlSocket": 1.0}, segs=6)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new("AzureRiverDragon_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    for m in MATS:
        mesh.materials.append(m)
    dragon_obj = bpy.data.objects.new("AzureRiverDragon_Body", mesh)
    bpy.context.scene.collection.objects.link(dragon_obj)

    # Create matching vertex groups (exact index order as bone_names so deform layer maps 1:1!)
    for bname in bone_names:
        dragon_obj.vertex_groups.new(name=bname)

    dragon_obj.parent = arm_obj
    mod = dragon_obj.modifiers.new("DragonArmatureMod", "ARMATURE")
    mod.object = arm_obj

    tris = sum(max(1, len(p.vertices) - 2) for p in mesh.polygons)
    print(f"  Built AzureRiverDragon_Body: {tris} tris, {len(mesh.materials)} mats", flush=True)

    # 3. Author 7 Rich Skeletal NLA Animation Clips!
    arm_obj.animation_data_create()
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="POSE")
    pb = arm_obj.pose.bones
    for b in pb:
        b.rotation_mode = "XYZ"

    def bake_clip(name: str, frames: list[int], pose_fn):
        act = bpy.data.actions.new(name)
        arm_obj.animation_data.action = act
        for fnum in frames:
            bpy.context.scene.frame_set(fnum)
            for b in pb:
                b.location = Vector((0, 0, 0))
                b.rotation_euler = Euler((0, 0, 0), "XYZ")
            pose_fn(fnum)
            for b in pb:
                b.keyframe_insert(data_path="rotation_euler", frame=fnum)
                if b.name in ("Root", "PearlSocket"):
                    b.keyframe_insert(data_path="location", frame=fnum)
        track = arm_obj.animation_data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, start=1, action=act)
        strip.name = name
        arm_obj.animation_data.action = None

    # 1) Submerged_Lurk (coiled low in the harbor, dorsal ridges skimming surface)
    def pose_lurk(f):
        ph = (f - 1) / 60.0 * math.tau
        pb["Root"].location = Vector((0, 0, -5.6 + math.sin(ph) * 0.25))
        pb["Neck_00"].rotation_euler = Euler((math.radians(-18), 0, math.radians(math.sin(ph) * 8)), "XYZ")
        pb["Head"].rotation_euler = Euler((math.radians(14), 0, math.radians(math.cos(ph) * 6)), "XYZ")
        for i in range(n_spine):
            pb[f"Spine_{i:02d}"].rotation_euler = Euler((0, 0, math.radians(math.sin(ph - i * 0.45) * 9.0)), "XYZ")
    bake_clip("Submerged_Lurk", [1, 16, 31, 46, 61], pose_lurk)

    # 2) Water_Erupt_Rise (3.2s explosive upward water emergence -> dramatic roar pose!)
    def pose_erupt(f):
        t = min(1.0, max(0.0, (f - 1) / 76.0))
        ease = 1.0 - (1.0 - t) ** 3
        pb["Root"].location = Vector((0, 0, -9.8 * (1.0 - ease)))
        pb["Root"].rotation_euler = Euler((0, 0, math.radians((1.0 - ease) * 140.0)), "XYZ")
        roar = math.sin(max(0.0, (t - 0.55) / 0.45) * math.pi)
        pb["Neck_00"].rotation_euler = Euler((math.radians(-16 + 22 * roar), 0, 0), "XYZ")
        pb["Head"].rotation_euler = Euler((math.radians(18 * roar), 0, 0), "XYZ")
        pb["Jaw"].rotation_euler = Euler((math.radians(-42 * roar), 0, 0), "XYZ")
        pb["Leg_FL_Up"].rotation_euler = Euler((math.radians(22 * roar), 0, math.radians(24 * roar)), "XYZ")
        pb["Leg_FR_Up"].rotation_euler = Euler((math.radians(22 * roar), 0, math.radians(-24 * roar)), "XYZ")
        for i in range(n_spine):
            pb[f"Spine_{i:02d}"].rotation_euler = Euler((math.radians(math.sin(t * math.pi * 2.0 - i * 0.35) * 8.0), 0,
                                                         math.radians(math.cos(t * math.pi * 2.0 - i * 0.4) * 10.0)), "XYZ")
    bake_clip("Water_Erupt_Rise", [1, 12, 24, 38, 52, 64, 77], pose_erupt)

    # 3) Sky_Coil_Idle (majestic undulating aerial hover coil — primary battle idle!)
    def pose_idle(f):
        ph = (f - 1) / 72.0 * math.tau
        pb["Root"].location = Vector((math.sin(ph) * 0.55, 0, math.sin(ph * 2.0) * 0.42))
        pb["Neck_01"].rotation_euler = Euler((math.radians(math.sin(ph) * 6.0), 0, math.radians(math.cos(ph) * 7.0)), "XYZ")
        pb["Head"].rotation_euler = Euler((math.radians(math.cos(ph) * 5.0), 0, math.radians(-math.cos(ph) * 5.0)), "XYZ")
        pb["Jaw"].rotation_euler = Euler((math.radians(-8 - 5 * math.sin(ph)), 0, 0), "XYZ")
        pb["Whisker_L"].rotation_euler = Euler((0, math.radians(math.sin(ph * 2) * 14), math.radians(math.cos(ph) * 12)), "XYZ")
        pb["Whisker_R"].rotation_euler = Euler((0, math.radians(-math.sin(ph * 2) * 14), math.radians(-math.cos(ph) * 12)), "XYZ")
        pb["PearlSocket"].location = Vector((0, 0, math.sin(ph * 2.0) * 0.22))
        for i in range(n_spine):
            pb[f"Spine_{i:02d}"].rotation_euler = Euler((math.radians(math.sin(ph - i * 0.40) * 6.5),
                                                         math.radians(math.cos(ph - i * 0.35) * 4.5),
                                                         math.radians(math.sin(ph - i * 0.48) * 11.5)), "XYZ")
    bake_clip("Sky_Coil_Idle", [1, 13, 25, 37, 49, 61, 73], pose_idle)

    # 4) Thunder_Roar (rears back & opens jaws wide for ultimate / roar!)
    def pose_roar(f):
        t = (f - 1) / 48.0
        s = math.sin(t * math.pi)
        pb["Root"].location = Vector((0, 0, s * 1.15))
        pb["Neck_00"].rotation_euler = Euler((math.radians(22 * s), 0, 0), "XYZ")
        pb["Head"].rotation_euler = Euler((math.radians(20 * s), 0, 0), "XYZ")
        pb["Jaw"].rotation_euler = Euler((math.radians(-48 * s), 0, 0), "XYZ")
        pb["Leg_FL_Up"].rotation_euler = Euler((math.radians(26 * s), 0, math.radians(28 * s)), "XYZ")
        pb["Leg_FR_Up"].rotation_euler = Euler((math.radians(26 * s), 0, math.radians(-28 * s)), "XYZ")
        for i in range(n_spine):
            pb[f"Spine_{i:02d}"].rotation_euler = Euler((math.radians(-6 * s), 0, math.radians(math.sin(t * math.tau - i * 0.5) * 10.0)), "XYZ")
    bake_clip("Thunder_Roar", [1, 10, 20, 30, 40, 49], pose_roar)

    # 5) Tail_Tidal_Whip (sweeping dramatic tail lash!)
    def pose_whip(f):
        t = (f - 1) / 40.0
        swing = math.sin(t * math.tau)
        pb["Root"].rotation_euler = Euler((0, 0, math.radians(swing * 22.0)), "XYZ")
        for i in range(n_spine):
            amp = 5.0 + i * 1.45
            pb[f"Spine_{i:02d}"].rotation_euler = Euler((0, 0, math.radians(math.sin(t * math.tau - i * 0.25) * amp)), "XYZ")
        pb["TailPlume"].rotation_euler = Euler((0, 0, math.radians(swing * 28.0)), "XYZ")
    bake_clip("Tail_Tidal_Whip", [1, 9, 17, 25, 33, 41], pose_whip)

    # 6) Spiral_Dive (coiled high-energy storm rush!)
    def pose_dive(f):
        ph = (f - 1) / 48.0 * math.tau
        pb["Root"].location = Vector((math.cos(ph) * 1.2, math.sin(ph) * 0.8, -0.6 + math.sin(ph) * 0.8))
        pb["Head"].rotation_euler = Euler((math.radians(-16), 0, math.radians(math.sin(ph) * 14)), "XYZ")
        pb["Jaw"].rotation_euler = Euler((math.radians(-24), 0, 0), "XYZ")
        for i in range(n_spine):
            pb[f"Spine_{i:02d}"].rotation_euler = Euler((math.radians(math.cos(ph - i * 0.45) * 9.0),
                                                         math.radians(math.sin(ph - i * 0.35) * 12.0),
                                                         math.radians(math.sin(ph - i * 0.50) * 14.0)), "XYZ")
    bake_clip("Spiral_Dive", [1, 10, 19, 28, 37, 49], pose_dive)

    # 7) Victory_Ascend (wholesome respectful bow then radiant skyward ascension!)
    def pose_ascend(f):
        t = (f - 1) / 60.0
        pb["Root"].location = Vector((0, 0, t * 7.5))
        pb["Root"].rotation_euler = Euler((0, 0, math.radians(t * 180.0)), "XYZ")
        pb["Head"].rotation_euler = Euler((math.radians(-14 * math.sin(min(1.0, t * 2.0) * math.pi)), 0, 0), "XYZ")
        for i in range(n_spine):
            pb[f"Spine_{i:02d}"].rotation_euler = Euler((math.radians(math.sin(t * math.tau - i * 0.38) * 8.0), 0,
                                                         math.radians(math.cos(t * math.tau - i * 0.42) * 10.0)), "XYZ")
    bake_clip("Victory_Ascend", [1, 15, 30, 45, 61], pose_ascend)

    # Reset pose to majestic rest pose for clean GLB export + Cycles studio portrait!
    for b in pb:
        b.location = Vector((0, 0, 0))
        b.rotation_euler = Euler((0, 0, 0), "XYZ")
    pb["Jaw"].rotation_euler = Euler((math.radians(-18), 0, 0), "XYZ")  # Slight heroic snarl for portrait!
    bpy.ops.object.mode_set(mode="OBJECT")

    # Export GLB cleanly
    bpy.ops.object.select_all(action="DESELECT")
    arm_obj.select_set(True)
    dragon_obj.select_set(True)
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
    print(f"Exported {out_glb} ({out_glb.stat().st_size // 1024} KB)", flush=True)

    # 4. Render 1:1 Cycles Studio Boss Portrait (512x640) + Optional Full-Body Studio Hero Sheet!
    # Mute NLA strips while rendering hero rest pose so clips don't blend on top of the portrait pose!
    arm_obj.animation_data.use_nla = False
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="POSE")
    for b in arm_obj.pose.bones:
        b.location = Vector((0, 0, 0))
        b.rotation_euler = Euler((0, 0, 0), "XYZ")
    arm_obj.pose.bones["Jaw"].rotation_euler = Euler((math.radians(-22), 0, 0), "XYZ")
    arm_obj.pose.bones["Head"].rotation_euler = Euler((math.radians(6), 0, math.radians(-8)), "XYZ")
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.update()

    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 28
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 4
    scene.view_settings.view_transform = "AgX" if "AgX" in [e.identifier for e in scene.view_settings.bl_rna.properties["view_transform"].enum_items] else "Standard"
    scene.view_settings.exposure = 0.08

    world = bpy.data.worlds.new("DragonStudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.04, 0.14, 0.22, 1.0)
    bg.inputs["Strength"].default_value = 0.95

    def add_area(name, pos, look_at, energy, size, col):
        ld = bpy.data.lights.new(name, type="AREA")
        ld.energy = energy
        ld.size = size
        ld.color = col
        lo = bpy.data.objects.new(name, ld)
        lo.location = Vector(pos)
        lo.rotation_euler = (Vector(look_at) - lo.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lo)

    head_focus = p_head + Vector((0.0, -1.0, 0.35))
    add_area("KeyGold", (-5.5, -10.5, 11.5), head_focus, 980.0, 4.2, (1.0, 0.90, 0.72))
    add_area("RimCyan", ( 6.5, -2.5,  10.8), head_focus, 1350.0, 4.8, (0.20, 0.86, 1.0))
    add_area("FillWater", (0.0, -9.5,  2.5), head_focus, 460.0, 5.0, (0.28, 0.68, 0.92))

    cd = bpy.data.cameras.new("DragonPortraitCam")
    cd.lens = 42.0
    co = bpy.data.objects.new("DragonPortraitCam", cd)
    co.location = p_head + Vector((-4.2, -9.6, 0.65))
    co.rotation_euler = (p_head + Vector((0.0, -0.85, 0.15)) - co.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(co)
    scene.camera = co

    scene.render.resolution_x = 512
    scene.render.resolution_y = 640
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = "PNG"
    portrait_png.parent.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(portrait_png)
    bpy.ops.render.render(write_still=True)
    print(f"Rendered 1:1 Boss Portrait -> {portrait_png} ({portrait_png.stat().st_size // 1024} KB)", flush=True)

    if preview_png is not None:
        cd.lens = 32.0
        co.location = Vector((-18.5, -14.5, 11.2))
        co.rotation_euler = (Vector((0.0, 4.8, 5.8)) - co.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.resolution_x = 1280
        scene.render.resolution_y = 720
        preview_png.parent.mkdir(parents=True, exist_ok=True)
        scene.render.filepath = str(preview_png)
        bpy.ops.render.render(write_still=True)
        print(f"Rendered Full Dragon Studio Preview -> {preview_png}", flush=True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--out-glb", default=str(GLB_OUT))
    ap.add_argument("--portrait", default=str(PORTRAIT_OUT))
    ap.add_argument("--preview", default="")
    args = ap.parse_args(argv)
    build_river_dragon(Path(args.out_glb), Path(args.portrait), Path(args.preview) if args.preview else None)


if __name__ == "__main__":
    main()
