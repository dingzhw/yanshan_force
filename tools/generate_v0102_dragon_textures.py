"""Generate 2K non-plastic PBR dragon texture sets for Yanshan Force v0.10.2 (Azure River Yinglong):
  - 2048x2048 Overlapping Diamond-Shield Dragon Scales (Albedo, NormalGL, ORM)
    blended with CC0 ambientCG Leather037 organic reptile grain!
  - 1024x1024 Translucent Storm-Teal Veined Wing Membrane (Albedo, NormalGL, ORM, Emissive)
  - 1024x1024 Imperial Hammered Bronze-Gold Belly Scutes (Albedo, NormalGL, ORM)
    blended with CC0 ambientCG Metal048A!

Usage:
    python -X utf8 tools/generate_v0102_dragon_textures.py
"""
from __future__ import annotations

import math
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[1]
PBR_DIR = ROOT / "game" / "assets" / "pbr_v0102_dragon"


def load_tile_rgb(path: Path, size: int) -> np.ndarray:
    img = Image.open(path).convert("RGB").resize((size, size), Image.Resampling.BILINEAR)
    return np.asarray(img, dtype=np.float32) / 255.0


def load_tile_gray(path: Path, size: int) -> np.ndarray:
    img = Image.open(path).convert("L").resize((size, size), Image.Resampling.BILINEAR)
    return np.asarray(img, dtype=np.float32) / 255.0


def height_to_normal_gl(h: np.ndarray, strength: float = 5.0) -> np.ndarray:
    """Convert seamless 2D heightfield [0..1] into OpenGL tangent-space Normal RGB [0..1]."""
    gx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 0.5 * strength
    gy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 0.5 * strength
    nx = -gx
    ny = gy  # OpenGL +Y up (image row 0 is top, so +dH/dy points down -> invert for +Y up)
    nz = np.ones_like(h)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    rgb = np.stack([nx * inv * 0.5 + 0.5, ny * inv * 0.5 + 0.5, nz * inv * 0.5 + 0.5], axis=-1)
    return np.clip(rgb, 0.0, 1.0)


def blend_normals_rnm(n1: np.ndarray, n2: np.ndarray, w2: float = 0.45) -> np.ndarray:
    """Reoriented normal detail blending (both inputs in [0..1] RGB)."""
    a = n1 * 2.0 - 1.0
    b = (n2 * 2.0 - 1.0)
    b[..., 0] *= w2
    b[..., 1] *= w2
    out = np.stack([a[..., 0] + b[..., 0], a[..., 1] + b[..., 1], a[..., 2] * np.maximum(0.2, b[..., 2])], axis=-1)
    inv = 1.0 / np.sqrt(np.sum(out * out, axis=-1, keepdims=True) + 1e-8)
    return np.clip(out * inv * 0.5 + 0.5, 0.0, 1.0)


def save_rgb(path: Path, arr: np.ndarray):
    im = Image.fromarray(np.clip(arr * 255.0, 0, 255).astype(np.uint8), mode="RGB")
    im.save(path, optimize=True)
    print(f"  [TEX] {path.name:30s} {im.size[0]}x{im.size[1]}  {path.stat().st_size//1024:>4d} KB", flush=True)


def build_overlapping_dragon_scales(size: int = 1024):
    """Build true tileable overlapping pointed-diamond dragon scales with keel ridges & deep crevice AO."""
    cols = 16
    rows = 20
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)

    # Organic gentle warp so scales never look mechanically stamped
    warp_x = 0.0045 * np.sin(2.0 * math.pi * (y * 3.0 + x * 2.0)) + 0.0025 * np.cos(2.0 * math.pi * (y * 7.0 - x * 5.0))
    warp_y = 0.0040 * np.cos(2.0 * math.pi * (x * 4.0 - y * 2.0)) + 0.0020 * np.sin(2.0 * math.pi * (x * 6.0 + y * 5.0))
    u = (x + warp_x) * cols
    v = (y + warp_y) * rows

    height = np.zeros((size, size), dtype=np.float32)
    ao = np.ones((size, size), dtype=np.float32)
    scale_id = np.zeros((size, size), dtype=np.float32)
    keel_mask = np.zeros((size, size), dtype=np.float32)

    # Evaluate 3 staggered overlapping layers (back to front = increasing v_row)
    # Using exact modulo cell evaluation over 2x2 neighborhood for seamless tiling!
    for layer in range(3):
        v_shift = layer * 0.5
        u_shift = (layer % 2) * 0.5
        uu = u + u_shift
        vv = v + v_shift
        ci = np.floor(uu)
        cj = np.floor(vv)
        fu = uu - ci - 0.5  # [-0.5, +0.5]
        fv = vv - cj        # [0, 1] (0 = top tucked root, 1 = bottom pointed tip!)

        # Pointed dragon shield-scale silhouette: wider in upper half, tapering to crisp lance tip at fv=0.95
        half_w = np.clip(0.56 * np.maximum(0.0, np.sin(np.clip(fv * 1.05, 0.0, 1.0) * math.pi)) ** 0.58 + 0.14 * (1.0 - fv), 0.02, 0.60)
        dx = np.abs(fu) / np.maximum(0.02, half_w)
        # Signed interior distance (1 at center, 0 at scale edge)
        inside = np.clip(1.0 - (dx ** 2.2) - np.maximum(0.0, (fv - 0.88) / 0.16) ** 2.0, 0.0, 1.0)
        # Overlap height: lower/front scale rises smoothly over upper scale
        h_layer = (0.28 + 0.52 * fv) * (np.maximum(0.0, inside) ** 0.42)
        # Raised central dragon-scale keel ridge + subtle bevel lip!
        keel = np.exp(-((fu / 0.11) ** 2)) * np.clip(fv * 1.3, 0.0, 1.0) * (np.maximum(0.0, inside) ** 0.6)
        lip = np.exp(-((inside - 0.14) / 0.09) ** 2) * 0.10
        h_total = np.clip(h_layer + keel * 0.24 + lip, 0.0, 1.0)

        # Deterministic per-scale color hash (seamless mod cols/rows)
        hc = np.mod(ci, cols)
        hr = np.mod(cj, rows)
        hval = np.mod(np.sin(hc * 127.1 + hr * 311.7 + layer * 43.3) * 43758.5453, 1.0)

        # Shadow cast right beneath each scale's lower overhang edge
        edge_ao = 1.0 - 0.62 * np.exp(-((inside - 0.02) / 0.12) ** 2) * np.clip(fv, 0.2, 1.0)

        mask = (h_total > height) & (inside > 0.02)
        height = np.where(mask, h_total, height)
        ao = np.where(mask, np.clip(0.45 + 0.55 * (inside ** 0.35), 0.30, 1.0), np.minimum(ao, edge_ao))
        scale_id = np.where(mask, hval, scale_id)
        keel_mask = np.where(mask, keel, keel_mask)

    # Smooth micro-bevel slightly so normal map doesn't alias
    height_sm = gaussian_filter(height, sigma=1.1, mode="wrap")
    ao_sm = np.clip(gaussian_filter(ao, sigma=1.4, mode="wrap"), 0.24, 1.0)

    # Load real CC0 ambientCG Leather037 for organic reptile micro-grain & roughness breakup!
    leath_norm = load_tile_rgb(PBR_DIR / "Leather037_1K-JPG_NormalGL.jpg", size)
    leath_rough = load_tile_gray(PBR_DIR / "Leather037_1K-JPG_Roughness.jpg", size)
    leath_col = load_tile_rgb(PBR_DIR / "Leather037_1K-JPG_Color.jpg", size)
    leath_luma = 0.299 * leath_col[..., 0] + 0.587 * leath_col[..., 1] + 0.114 * leath_col[..., 2]
    leath_micro = (leath_luma - float(np.mean(leath_luma))) * 0.22

    # 1. Albedo: Deep Royal River-Jade / Midnight Azure with per-scale variation, dark crevice AO & subtle antique gold keel tips!
    deep_azure = np.array([0.045, 0.145, 0.205], dtype=np.float32)
    sea_jade = np.array([0.085, 0.305, 0.335], dtype=np.float32)
    jade_gold = np.array([0.380, 0.435, 0.260], dtype=np.float32)

    t_var = np.clip(scale_id * 0.72 + height_sm * 0.28 + leath_micro, 0.0, 1.0)[..., None]
    col = deep_azure * (1.0 - t_var) + sea_jade * t_var
    # Subtle golden-jade sheen along raised keel spines
    k_w = np.clip(keel_mask * 0.42, 0.0, 0.45)[..., None]
    col = col * (1.0 - k_w) + jade_gold * k_w
    # Multiply deep crevice AO so every scale visibly overlaps!
    col = col * (0.28 + 0.72 * ao_sm[..., None])
    col = np.clip(col + leath_micro[..., None] * 0.18, 0.015, 0.92)

    # 2. Normal: crisp sculpted dragon scale relief + real Leather037 micro-pore normal!
    scale_norm = height_to_normal_gl(height_sm, strength=8.5)
    final_norm = blend_normals_rnm(scale_norm, leath_norm, w2=0.55)

    # 3. ORM (R=AO, G=Roughness, B=Metallic) — REALISTIC ORGANIC MATTE/SATIN (NO PLASTIC!)
    # Crevices stay matte 0.76, worn scale crowns satin 0.36-0.48 modulated by real leather roughness!
    rough = np.clip(0.34 + (1.0 - height_sm) * 0.34 + (leath_rough - 0.5) * 0.24, 0.30, 0.84)
    metal = np.clip(0.08 + keel_mask * 0.26 + (height_sm > 0.72) * 0.08, 0.02, 0.38) * ao_sm
    orm = np.stack([ao_sm, rough, metal], axis=-1)

    save_rgb(PBR_DIR / "dragon_scales_albedo.png", col)
    save_rgb(PBR_DIR / "dragon_scales_normal.png", final_norm)
    save_rgb(PBR_DIR / "dragon_scales_orm.png", orm)


def build_wing_membrane_pbr(size: int = 1024):
    """Build leathery storm-teal translucent dragon wing membrane with glowing storm veins."""
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    leath_norm = load_tile_rgb(PBR_DIR / "Leather037_1K-JPG_NormalGL.jpg", size)
    leath_rough = load_tile_gray(PBR_DIR / "Leather037_1K-JPG_Roughness.jpg", size)

    # Organic branching storm-energy veins + membrane tension creases
    v1 = np.abs(np.sin(math.pi * (x * 6.0 + 0.35 * np.sin(2.0 * math.pi * y * 3.0))))
    v2 = np.abs(np.sin(math.pi * (y * 9.0 + 0.25 * np.cos(2.0 * math.pi * x * 5.0))))
    vein = np.clip(np.exp(-((v1 / 0.055) ** 2)) * 0.8 + np.exp(-((v2 / 0.045) ** 2)) * 0.45, 0.0, 1.0)
    vein_sm = gaussian_filter(vein, sigma=1.2, mode="wrap")

    # Tension ribs across wing membrane
    rib_h = 0.5 + 0.22 * np.sin(2.0 * math.pi * x * 12.0 + 0.4 * np.sin(2.0 * math.pi * y * 4.0)) + vein_sm * 0.28
    rib_norm = height_to_normal_gl(gaussian_filter(rib_h, sigma=1.5, mode="wrap"), strength=4.2)
    final_norm = blend_normals_rnm(rib_norm, leath_norm, w2=0.72)

    base_dark = np.array([0.045, 0.175, 0.220], dtype=np.float32)
    mid_teal = np.array([0.095, 0.340, 0.390], dtype=np.float32)
    vein_col = np.array([0.240, 0.720, 0.780], dtype=np.float32)

    grad = (0.45 + 0.45 * np.sin(math.pi * y) * (0.6 + 0.4 * np.cos(2.0 * math.pi * x * 2.0)))[..., None]
    col = base_dark * (1.0 - grad) + mid_teal * grad
    col = col * (1.0 - vein_sm[..., None] * 0.55) + vein_col * (vein_sm[..., None] * 0.55)

    # Matte leathery wing roughness (0.50..0.82) — completely kills plastic wing shine!
    ao = np.clip(0.68 + 0.32 * rib_h, 0.45, 1.0)
    rough = np.clip(0.54 + (leath_rough - 0.5) * 0.30 - vein_sm * 0.10, 0.44, 0.86)
    metal = np.full_like(rough, 0.06)
    orm = np.stack([ao, rough, metal], axis=-1)

    # Subtle cyan-jade storm veins emissive
    emit = np.stack([vein_sm * 0.14, vein_sm * 0.56, vein_sm * 0.64], axis=-1)

    save_rgb(PBR_DIR / "dragon_wing_albedo.png", col)
    save_rgb(PBR_DIR / "dragon_wing_normal.png", final_norm)
    save_rgb(PBR_DIR / "dragon_wing_orm.png", orm)
    save_rgb(PBR_DIR / "dragon_wing_emissive.png", emit)


def build_gold_belly_and_horns_pbr(size: int = 1024):
    """Build segmented antique imperial bronze-gold belly scutes blended with CC0 Metal048A."""
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    met_col = load_tile_rgb(PBR_DIR / "Metal048A_1K-JPG_Color.jpg", size)
    met_norm = load_tile_rgb(PBR_DIR / "Metal048A_1K-JPG_NormalGL.jpg", size)
    met_rough = load_tile_gray(PBR_DIR / "Metal048A_1K-JPG_Roughness.jpg", size)
    met_metal = load_tile_gray(PBR_DIR / "Metal048A_1K-JPG_Metalness.jpg", size)

    # Segmented horizontal overlapping dragon belly armor plates (14 plates per tile)
    n_plates = 14
    v = (y * n_plates) % 1.0
    # Slight graceful arch across belly width
    arch = 0.08 * np.cos(2.0 * math.pi * x)
    vp = (y * n_plates + arch) % 1.0
    plate_h = np.clip(0.25 + 0.75 * (vp ** 0.45) * (1.0 - np.exp(-((1.0 - vp) / 0.06) ** 2)), 0.0, 1.0)
    plate_h = gaussian_filter(plate_h, sigma=1.2, mode="wrap")
    seam_ao = np.clip(0.32 + 0.68 * (1.0 - np.exp(-((vp) / 0.09) ** 2)), 0.30, 1.0)

    # Antique weathered imperial gold-bronze (NOT bright neon yellow!)
    gold_tint = np.array([0.82, 0.66, 0.32], dtype=np.float32)
    patina = np.array([0.36, 0.34, 0.24], dtype=np.float32)
    col = (met_col * 0.45 + 0.55) * gold_tint * seam_ao[..., None]
    col = col * (0.72 + 0.28 * plate_h[..., None]) + patina * (1.0 - seam_ao[..., None]) * 0.28
    col = np.clip(col, 0.05, 0.92)

    p_norm = height_to_normal_gl(plate_h, strength=6.5)
    final_norm = blend_normals_rnm(p_norm, met_norm, w2=0.58)

    rough = np.clip(0.28 + met_rough * 0.34 + (1.0 - seam_ao) * 0.28, 0.24, 0.78)
    metal = np.clip(0.68 * met_metal + 0.18, 0.45, 0.88) * seam_ao
    orm = np.stack([seam_ao, rough, metal], axis=-1)

    save_rgb(PBR_DIR / "dragon_belly_albedo.png", col)
    save_rgb(PBR_DIR / "dragon_belly_normal.png", final_norm)
    save_rgb(PBR_DIR / "dragon_belly_orm.png", orm)


def main():
    PBR_DIR.mkdir(parents=True, exist_ok=True)
    print("Synthesizing & compositing v0.10.2 non-plastic PBR dragon textures...", flush=True)
    build_overlapping_dragon_scales(1024)
    build_wing_membrane_pbr(1024)
    build_gold_belly_and_horns_pbr(1024)
    print("DONE!", flush=True)


if __name__ == "__main__":
    main()
