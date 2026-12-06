"""Fetch verified CC0-1.0 open-license assets for Yanshan Force v0.10.2 Dragon Boss Overhaul:
  1) Mesh2Motion Dragon 100-bone CC0 rig + 12 animation GLBs (GitHub CC0-1.0)
  2) ambientCG 1K PBR sets: Leather037 (organic reptile grain), Metal048A (antique bronze/gold), Rock058 (carved temple stone)
  3) OpenGameArt CC0 real-recorded sound effect stems (dragon wing flap, monster roar, thunder, ocean waves, water splash, glass/crystal shatter, rock/stone crumble, breath whoosh)

All raw downloads are archived cleanly into:
    <dest>/V0102_巨龙大修_CC0/
with a machine-readable LICENSE_MANIFEST.json. Compact 1K PBR maps are synced to
game/assets/pbr_v0102_dragon/ for direct Blender/Godot use.

Usage:
    python -X utf8 tools/fetch_v0102_dragon_cc0.py --dest "E:/03_资源/7-数模/INPUT-待分类"
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import time
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
UA = {"User-Agent": "YanshanForceAssetFetcher/1.0 (+offline-edu-project)"}

M2M_BASE = "https://raw.githubusercontent.com/Mesh2Motion/mesh2motion-app/main/static/assets/dragon"
M2M_ASSETS_BASE = "https://raw.githubusercontent.com/Mesh2Motion/mesh2motion-assets/main"
M2M_FILES = [
    ("model.glb", f"{M2M_BASE}/model.glb"),
    ("skeleton.glb", f"{M2M_BASE}/skeleton.glb"),
    ("LICENSE_Mesh2Motion_CC0.txt", f"{M2M_ASSETS_BASE}/LICENSE"),
    ("blend_anims/rig-dragon.blend", f"{M2M_ASSETS_BASE}/rigs/rig-dragon.blend"),
    ("blend_anims/animation-dragon-attack.blend", f"{M2M_ASSETS_BASE}/rigs/dragon/animation-dragon-attack.blend"),
    ("blend_anims/animation-dragon-death.blend", f"{M2M_ASSETS_BASE}/rigs/dragon/animation-dragon-death.blend"),
    ("blend_anims/animation-dragon-fire-breath.blend", f"{M2M_ASSETS_BASE}/rigs/dragon/animation-dragon-fire-breath.blend"),
    ("blend_anims/animation-dragon-fly-flap.blend", f"{M2M_ASSETS_BASE}/rigs/dragon/animation-dragon-fly-flap.blend"),
    ("blend_anims/animation-dragon-fly-glide.blend", f"{M2M_ASSETS_BASE}/rigs/dragon/animation-dragon-fly-glide.blend"),
    ("blend_anims/animation-dragon-hurt.blend", f"{M2M_ASSETS_BASE}/rigs/dragon/animation-dragon-hurt.blend"),
    ("blend_anims/animation-dragon-idle.blend", f"{M2M_ASSETS_BASE}/rigs/dragon/animation-dragon-idle.blend"),
    ("blend_anims/animation-dragon-land.blend", f"{M2M_ASSETS_BASE}/rigs/dragon/animation-dragon-land.blend"),
    ("blend_anims/animation-dragon-rest-pose.blend", f"{M2M_ASSETS_BASE}/rigs/dragon/animation-dragon-rest-pose.blend"),
    ("blend_anims/animation-dragon-roar.blend", f"{M2M_ASSETS_BASE}/rigs/dragon/animation-dragon-roar.blend"),
    ("blend_anims/animation-dragon-take-off.blend", f"{M2M_ASSETS_BASE}/rigs/dragon/animation-dragon-take-off.blend"),
    ("blend_anims/animation-dragon-walk.blend", f"{M2M_ASSETS_BASE}/rigs/dragon/animation-dragon-walk.blend"),
]

AMBIENTCG_SETS = [
    ("Leather037", "爬行动物有机鳞皮微法线与粗糙度"),
    ("Metal048A", "古铜鎏金锤纹金属法线与质感"),
    ("Rock058", "古建青石盘龙神柱风化岩面"),
]

OGA_CC0_SFX = [
    ("dragonflap.wav", "https://opengameart.org/sites/default/files/dragonflap.wav", "https://opengameart.org/content/dragon-flap-0", "巨龙双翼拍风"),
    ("monster_roar.wav", "https://opengameart.org/sites/default/files/monster_roar.wav", "https://opengameart.org/content/cc0-deep-monster-roar", "深沉巨兽龙啸"),
    ("rain_thunder.ogg", "https://opengameart.org/sites/default/files/rain-thunder.ogg", "https://opengameart.org/content/rain-long-thunder", "真实霹雳惊雷与风暴"),
    ("wave_01.flac", "https://opengameart.org/sites/default/files/wave_01_cc0-11505__transitking__wavesound.flac", "https://opengameart.org/content/water-waves", "真实海啸巨浪拍岸1"),
    ("wave_02.flac", "https://opengameart.org/sites/default/files/wave_02_cc0-11505__transitking__wavesound.flac", "https://opengameart.org/content/water-waves", "真实海啸巨浪拍岸2"),
    ("water_splash_pack.zip", "https://opengameart.org/sites/default/files/water-splash-slime-sfx.zip", "https://opengameart.org/content/40-cc0-water-splash-slime-sfx", "40条水花激溅音效包"),
    ("glass_breaking.wav", "https://opengameart.org/sites/default/files/glass_breaking.wav", "https://opengameart.org/content/glass-break", "镇龙灵晶脆裂破碎"),
    ("rock_break.ogg", "https://opengameart.org/sites/default/files/rock_break.ogg", "https://opengameart.org/content/breaking-rock", "神柱落爪石屑碎裂"),
    ("cave_in.ogg", "https://opengameart.org/sites/default/files/cave_in_-_starninjas.ogg", "https://opengameart.org/content/cave-in", "重击震地回响"),
    ("fire_breath_raw.mp3", "https://opengameart.org/sites/default/files/00_-_legit_audio_-_legit_fir_fire_staff_20-audio.mp3", "https://opengameart.org/content/fire-staff-sound-effects", "高压吐息呼啸喷射"),
]


def download_file(url: str, target: Path, timeout: int = 45) -> bool:
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists() and target.stat().st_size > 200:
        return False
    req = urllib.request.Request(url, headers=UA)
    tmp = target.with_suffix(target.suffix + ".part")
    with urllib.request.urlopen(req, timeout=timeout) as resp, tmp.open("wb") as f:
        shutil.copyfileobj(resp, f)
    tmp.replace(target)
    return True


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dest", default=os.environ.get("DRZ_ASSET_INPUT_DIR", ""), help="Local 3D asset library INPUT directory")
    ap.add_argument("--skip-game-sync", action="store_true", help="Only archive to local INPUT dir without syncing game PBRs")
    args = ap.parse_args()
    if not args.dest:
        raise SystemExit("Please pass --dest <INPUT-待分类 path>")

    out_root = Path(args.dest) / "V0102_巨龙大修_CC0"
    m2m_root = out_root / "mesh2motion_dragon_cc0"
    pbr_root = out_root / "ambientcg_pbr_1k_cc0"
    sfx_root = out_root / "sfx_raw_cc0"
    game_pbr = ROOT / "game" / "assets" / "pbr_v0102_dragon"
    for d in (m2m_root, pbr_root, sfx_root):
        d.mkdir(parents=True, exist_ok=True)
    if not args.skip_game_sync:
        game_pbr.mkdir(parents=True, exist_ok=True)

    manifest = {
        "purpose": "Yanshan Force v0.10.2 Dragon Boss & 9 Dragon Pillars Overhaul",
        "license": "CC0 1.0 Universal (Public Domain)",
        "downloaded_at": time.strftime("%Y-%m-%d %H:%M:%S"),
        "mesh2motion_dragon": [],
        "ambientcg_pbr": [],
        "opengameart_sfx": [],
    }

    print(f"[1/3] Fetching Mesh2Motion CC0 Dragon Rig + 12 Animations -> {m2m_root}", flush=True)
    for rel, url in M2M_FILES:
        dst = m2m_root / rel
        dl = download_file(url, dst)
        manifest["mesh2motion_dragon"].append({
            "file": rel, "url": url, "license": "CC0-1.0", "bytes": dst.stat().st_size,
        })
        print(f"  [{'DL' if dl else 'OK'}] {rel} ({dst.stat().st_size // 1024} KB)", flush=True)

    print(f"[2/3] Fetching ambientCG 1K PBR sets -> {pbr_root}", flush=True)
    for asset_id, role in AMBIENTCG_SETS:
        zpath = pbr_root / f"{asset_id}_1K-JPG.zip"
        url = f"https://ambientcg.com/get?file={asset_id}_1K-JPG.zip"
        dl = download_file(url, zpath, timeout=60)
        ex_dir = pbr_root / asset_id
        ex_dir.mkdir(parents=True, exist_ok=True)
        extracted = []
        with zipfile.ZipFile(zpath, "r") as zf:
            for member in zf.namelist():
                lower = member.lower()
                if lower.endswith((".jpg", ".png", ".txt")):
                    out_f = ex_dir / Path(member).name
                    if not out_f.exists():
                        with zf.open(member) as src, out_f.open("wb") as dst:
                            shutil.copyfileobj(src, dst)
                    extracted.append(out_f.name)
                    if not args.skip_game_sync and lower.endswith(".jpg"):
                        if any(k in lower for k in ("color", "normalgl", "roughness", "ambientocclusion", "metalness")):
                            shutil.copy2(out_f, game_pbr / out_f.name)
        manifest["ambientcg_pbr"].append({
            "asset_id": asset_id, "role": role, "license": "CC0-1.0",
            "source_url": f"https://ambientcg.com/view?id={asset_id}",
            "files": sorted(extracted),
        })
        print(f"  [{'DL' if dl else 'OK'}] {asset_id} ({len(extracted)} files)", flush=True)

    print(f"[3/3] Fetching OpenGameArt CC0 real-recorded SFX stems -> {sfx_root}", flush=True)
    for fname, url, page_url, role in OGA_CC0_SFX:
        dst = sfx_root / fname
        try:
            dl = download_file(url, dst, timeout=60)
            if fname.endswith(".zip"):
                unpacked = sfx_root / dst.stem
                unpacked.mkdir(parents=True, exist_ok=True)
                with zipfile.ZipFile(dst, "r") as zf:
                    zf.extractall(unpacked)
            manifest["opengameart_sfx"].append({
                "file": fname, "role": role, "license": "CC0-1.0",
                "url": url, "page": page_url, "bytes": dst.stat().st_size,
            })
            print(f"  [{'DL' if dl else 'OK'}] {fname} ({dst.stat().st_size // 1024} KB)", flush=True)
        except Exception as e:
            print(f"  [WARN] failed {fname}: {e}", flush=True)

    mpath = out_root / "LICENSE_MANIFEST.json"
    mpath.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"\nDONE! Saved manifest -> {mpath}", flush=True)


if __name__ == "__main__":
    main()
