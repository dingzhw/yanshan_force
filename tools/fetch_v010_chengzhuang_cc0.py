"""Download verified CC0 Poly Haven water-town port models & 1K PBR textures.

Usage:
    python -X utf8 tools/fetch_v010_chengzhuang_cc0.py --dest <local_input_dir>

All assets downloaded by this script are 100% CC0 (Public Domain) from Poly Haven
(https://polyhaven.com). Downloads are saved into <dest>/PolyHaven_诚庄河港_CC0/
with a complete machine-readable attribution manifest, and the 6 seamless 1K PBR
texture sets are also synced into game/assets/pbr_v010_port/ for direct Godot use.
"""
from pathlib import Path
import argparse
import json
import os
import shutil
import time
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
UA = {"User-Agent": "YanshanForceAssetFetcher/1.0 (+offline-edu-project)"}

MODELS = [
    ("modular_wooden_pier", "模块化老木码头栈桥"),
    ("ship_pinnace", "传统木船（用于改制江南乌篷船与河港货船）"),
    ("Barrel_01", "货栈老木桶"),
    ("wicker_basket_02", "水乡竹编鱼篓/菜篮"),
    ("compost_bags", "货栈麻布米粮袋母本"),
    ("Lantern_01", "码头风灯/船头提灯"),
    ("hand_truck", "码头搬运手推车"),
    ("lifebuoy", "河港救生圈"),
    ("ceramic_pot", "江南陶酒坛"),
    ("coast_rocks_01", "江畔自然驳岸礁石"),
]

TEXTURES = [
    ("grey_roof_tiles_02", "江南青灰黛瓦"),
    ("cobblestone_floor_001", "湿润水乡老街青石板"),
    ("brick_moss_001", "临水青苔砖石驳岸"),
    ("weathered_brown_planks", "风化老码头木栈板"),
    ("aerial_mud_1", "浅滩河床泥沙鹅卵石"),
    ("rough_plaster_brick_02", "斑驳江南粉墙底肌理"),
]


def fetch_json(url: str) -> dict:
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.loads(resp.read().decode("utf-8"))


def download_file(url: str, target: Path):
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists() and target.stat().st_size > 100:
        return False
    req = urllib.request.Request(url, headers=UA)
    tmp = target.with_suffix(target.suffix + ".part")
    with urllib.request.urlopen(req, timeout=60) as resp, tmp.open("wb") as f:
        shutil.copyfileobj(resp, f)
    tmp.replace(target)
    return True


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dest", default=os.environ.get("DRZ_ASSET_INPUT_DIR", ""), help="Local 3D asset library INPUT directory")
    ap.add_argument("--skip-game-sync", action="store_true", help="Only archive into local library without syncing 1K PBRs into game/assets/pbr_v010_port")
    args = ap.parse_args()
    if not args.dest:
        raise SystemExit("Please pass --dest <INPUT-待分类 path> or set DRZ_ASSET_INPUT_DIR.")

    out_root = Path(args.dest) / "PolyHaven_诚庄河港_CC0"
    models_root = out_root / "models"
    tex_root = out_root / "textures_1k"
    game_pbr = ROOT / "game" / "assets" / "pbr_v010_port"
    models_root.mkdir(parents=True, exist_ok=True)
    tex_root.mkdir(parents=True, exist_ok=True)
    if not args.skip_game_sync:
        game_pbr.mkdir(parents=True, exist_ok=True)

    manifest = {
        "source": "Poly Haven (https://polyhaven.com)",
        "license": "CC0 1.0 Universal (Public Domain)",
        "downloaded_at": time.strftime("%Y-%m-%d %H:%M:%S"),
        "purpose": "Yanshan Force v0.10.0_dev3 Chengzhuang Village River Port (SEC-01C)",
        "models": [],
        "textures": [],
    }

    print(f"[1/2] Downloading {len(MODELS)} Poly Haven CC0 glTF models -> {models_root}", flush=True)
    for slug, zh in MODELS:
        files_meta = fetch_json(f"https://api.polyhaven.com/files/{slug}")
        gltf_1k = files_meta["gltf"]["1k"]["gltf"]
        m_dir = models_root / slug
        main_gltf = m_dir / f"{slug}_1k.gltf"
        download_file(gltf_1k["url"], main_gltf)
        inc_count = 0
        for rel_path, inc_info in gltf_1k.get("include", {}).items():
            download_file(inc_info["url"], m_dir / rel_path)
            inc_count += 1
        manifest["models"].append({
            "slug": slug,
            "role": zh,
            "license": "CC0",
            "url": f"https://polyhaven.com/a/{slug}",
            "gltf": str(main_gltf.relative_to(out_root).as_posix()),
            "included_files": inc_count,
        })
        print(f"  [OK] model {slug} (+{inc_count} bin/tex files)", flush=True)

    print(f"[2/2] Downloading {len(TEXTURES)} Poly Haven CC0 1K PBR texture sets -> {tex_root}", flush=True)
    for slug, zh in TEXTURES:
        files_meta = fetch_json(f"https://api.polyhaven.com/files/{slug}")
        t_dir = tex_root / slug
        saved = {}
        for ch_key, out_suffix in [("Diffuse", "diff"), ("nor_gl", "nor_gl"), ("Rough", "rough")]:
            ch_dict = files_meta.get(ch_key, {}).get("1k", {})
            fmt = "jpg" if "jpg" in ch_dict else ("png" if "png" in ch_dict else "")
            if not fmt:
                continue
            dst = t_dir / f"{slug}_{out_suffix}.{fmt}"
            download_file(ch_dict[fmt]["url"], dst)
            saved[out_suffix] = dst.name
            if not args.skip_game_sync:
                shutil.copy2(dst, game_pbr / f"{slug}_{out_suffix}.{fmt}")
        manifest["textures"].append({
            "slug": slug,
            "role": zh,
            "license": "CC0",
            "url": f"https://polyhaven.com/a/{slug}",
            "maps": saved,
        })
        print(f"  [OK] tex   {slug} ({list(saved.keys())})", flush=True)

    (out_root / "来源与许可.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"\n[DONE] Saved {len(MODELS)} CC0 models + {len(TEXTURES)} CC0 1K PBR sets to {out_root}", flush=True)


if __name__ == "__main__":
    main()
