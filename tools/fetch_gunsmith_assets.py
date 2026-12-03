"""Download verified open-access (CC0 / MIT) firearm models, modular attachments,
PBR weapon textures, and real-recorded firearm SFX into an external archive folder.

Usage:
    python tools/fetch_gunsmith_assets.py --out-dir <external_archive_dir>
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import ssl
import time
import urllib.parse
import urllib.request
import zipfile
from pathlib import Path

USER_AGENT = "YanshanForce-GunsmithFetcher/1.0"

TOUHID_RAW = "https://raw.githubusercontent.com/Touhid-HZ/shooter-asset-library/main/assets/weapons"
FATAL_RAW = "https://raw.githubusercontent.com/zees-games/game-fatal-contact/main/assets"
FPSKIT_RAW = "https://raw.githubusercontent.com/petroulacl/fps-asset-kit/main"

TOUHID_GLBS = [
    # Rifles / Carbines
    "q-guns50-assaultrifle-1.glb",
    "q-guns50-assaultrifle-2.glb",
    "q-guns50-assaultrifle-3.glb",
    "q-guns50-assaultrifle2-1.glb",
    "q-guns50-bullpup-1.glb",
    # SMGs
    "q-guns50-submachinegun-1.glb",
    "q-guns50-submachinegun-2.glb",
    "q-guns50-submachinegun-3.glb",
    # Marksman / Sniper
    "q-guns50-sniperrifle-1.glb",
    "q-guns50-sniperrifle-2.glb",
    "q-guns50-sniperrifle-4.glb",
    # Shotguns
    "q-guns50-shotgun-1.glb",
    "q-guns50-shotgun-2.glb",
    "q-guns50-shotgun-4.glb",
    # Pistols
    "q-guns50-pistol-1.glb",
    "q-guns50-pistol-2.glb",
    "q-guns50-pistol-3.glb",
    # Modular attachments
    "q-guns50-scope-1.glb",
    "q-guns50-scope-2.glb",
    "q-guns50-scope-3.glb",
    "q-guns50-silencer-1.glb",
    "q-guns50-silencer-2.glb",
    "q-guns50-silencer-long.glb",
    "q-guns50-silencer-short.glb",
    "q-guns50-grip.glb",
    "q-guns50-bipod.glb",
    "q-guns50-flashlight.glb",
    "q-guns50-stock.glb",
]

FATAL_FILES = [
    "low-poly-guns/carbine.glb",
    "low-poly-guns/carbine_magazine.glb",
    "low-poly-guns/battle_rifle.glb",
    "low-poly-guns/battle_rifle_magazine.glb",
    "low-poly-guns/smg.glb",
    "low-poly-guns/smg_magazine.glb",
    "low-poly-guns/marksman.glb",
    "low-poly-guns/shotgun.glb",
    "low-poly-guns/drum_shotgun.glb",
    "low-poly-guns/sniper.glb",
    "low-poly-guns/pistol.glb",
    "low-poly-guns/pistol_magazine.glb",
    "audio/headshot.ogg",
]

REAL_GUNSHOT_WAVS = [
    ("carbine_ar15_1.wav", "sfx/firearm_sfx/Prepared SFX Library/AR-15/D_24P.wav"),
    ("carbine_ar15_2.wav", "sfx/firearm_sfx/Prepared SFX Library/AR-15/D_32P.wav"),
    ("rifle_ak47_1.wav", "sfx/firearm_sfx/Prepared SFX Library/AK-47/C_27P.wav"),
    ("rifle_ak47_2.wav", "sfx/firearm_sfx/Prepared SFX Library/AK-47/C_31P.wav"),
    ("smg_m45_1.wav", "sfx/firearm_sfx/Prepared SFX Library/Carl Gustav M45/G_20P.wav"),
    ("smg_m45_2.wav", "sfx/firearm_sfx/Prepared SFX Library/Carl Gustav M45/G_22P.wav"),
    ("smg_ppsh_1.wav", "sfx/firearm_sfx/Prepared SFX Library/PPSh/P_16P.wav"),
    ("smg_ppsh_2.wav", "sfx/firearm_sfx/Prepared SFX Library/PPSh/P_18P.wav"),
    ("dmr_sks_1.wav", "sfx/firearm_sfx/Prepared SFX Library/SKS/U_14P.wav"),
    ("dmr_sks_2.wav", "sfx/firearm_sfx/Prepared SFX Library/SKS/U_19P.wav"),
    ("dmr_tikka_1.wav", "sfx/firearm_sfx/Prepared SFX Library/Tikka/W_24P.wav"),
    ("dmr_mosin_1.wav", "sfx/firearm_sfx/Prepared SFX Library/Mosin Nagant/M_21P.wav"),
    ("shotgun_mossberg_1.wav", "sfx/firearm_sfx/Prepared SFX Library/Mossberg/N_26P.wav"),
    ("shotgun_mossberg_2.wav", "sfx/firearm_sfx/Prepared SFX Library/Mossberg/N_30P.wav"),
    ("shotgun_model12_1.wav", "sfx/firearm_sfx/Prepared SFX Library/Model 12/K_17P.wav"),
    ("pistol_1911_1.wav", "sfx/firearm_sfx/Prepared SFX Library/1911/A_34P.wav"),
    ("pistol_1911_2.wav", "sfx/firearm_sfx/Prepared SFX Library/1911/A_42P.wav"),
    ("pistol_ppq_1.wav", "sfx/firearm_sfx/Prepared SFX Library/Walther PPQ/X_31P.wav"),
    ("pistol_ppq_2.wav", "sfx/firearm_sfx/Prepared SFX Library/Walther PPQ/X_39P.wav"),
    ("subsonic_300blk_1.wav", "sfx/firearm_sfx/Prepared SFX Library/Savage 10 .300 Blackout/T_17P.wav"),
    ("subsonic_300blk_2.wav", "sfx/firearm_sfx/Prepared SFX Library/Savage 10 .300 Blackout/T_27P.wav"),
]

POLYHAVEN_TEXTURES = [
    "metal_plate",
    "blue_metal_plate",
    "black_walnut_veneer_01",
    "fabric_leather_01",
]


def _sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def _download(url: str, dest: Path, retries: int = 3) -> bool:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists() and dest.stat().st_size > 256:
        return True
    encoded = urllib.parse.quote(url, safe=":/?&=%")
    ctx = ssl.create_default_context()
    for attempt in range(1, retries + 1):
        try:
            req = urllib.request.Request(encoded, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=25, context=ctx) as resp:
                data = resp.read()
            if len(data) < 128:
                raise ValueError(f"Unexpected tiny payload ({len(data)} B)")
            dest.write_bytes(data)
            return True
        except Exception as exc:
            print(f"  [retry {attempt}/{retries}] {dest.name}: {exc}")
            time.sleep(1.0 * attempt)
    return False


def fetch_polyhaven_1k(tex_id: str, out_root: Path, manifest: list[dict]) -> None:
    api_url = f"https://api.polyhaven.com/files/{tex_id}"
    req = urllib.request.Request(api_url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=20) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    for ch_name, out_suffix in [("Diffuse", "diff"), ("nor_gl", "nor_gl"), ("Rough", "rough")]:
        ch_obj = data.get(ch_name) or {}
        res_obj = ch_obj.get("1k") or ch_obj.get("2k") or {}
        fmt_obj = res_obj.get("jpg") or res_obj.get("png") or {}
        url = fmt_obj.get("url")
        if not url:
            continue
        ext = ".png" if url.lower().endswith(".png") else ".jpg"
        dest = out_root / "pbr_textures" / tex_id / f"{tex_id}_{out_suffix}{ext}"
        ok = _download(url, dest)
        if ok:
            manifest.append({
                "file": str(dest.relative_to(out_root)),
                "source": f"Poly Haven ({tex_id})",
                "license": "CC0-1.0",
                "url": url,
                "bytes": dest.stat().st_size,
                "sha256": _sha256(dest),
            })


def fetch_oga_reload_pack(out_root: Path, manifest: list[dict]) -> None:
    page_url = "https://opengameart.org/content/gun-reload-sounds"
    try:
        req = urllib.request.Request(page_url, headers={"User-Agent": USER_AGENT})
        with urllib.request.urlopen(req, timeout=20) as resp:
            html = resp.read().decode("utf-8", errors="replace")
        links = sorted(set(re.findall(r'https://opengameart\.org/sites/default/files/[^"\'\s<>]+\.(?:zip|wav|ogg)', html)))
        for idx, link in enumerate(links[:6]):
            fname = urllib.parse.unquote(link.split("/")[-1])
            dest = out_root / "sfx_reload_oga" / fname
            if _download(link, dest):
                manifest.append({
                    "file": str(dest.relative_to(out_root)),
                    "source": "OpenGameArt gun-reload-sounds",
                    "license": "CC0-1.0",
                    "url": link,
                    "bytes": dest.stat().st_size,
                    "sha256": _sha256(dest),
                })
                if dest.suffix.lower() == ".zip":
                    try:
                        with zipfile.ZipFile(dest, "r") as zf:
                            zf.extractall(out_root / "sfx_reload_oga" / dest.stem)
                        print(f"  [extracted] {fname}")
                    except Exception as zerr:
                        print(f"  [zip warn] {fname}: {zerr}")
    except Exception as exc:
        print(f"  [OGA reload warn] {exc}")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "--out-dir",
        default=os.environ.get("GUNSMITH_ASSET_DIR", "_external_assets/gunsmith_raw"),
        help="Destination archive folder for downloaded CC0/MIT raw assets",
    )
    args = ap.parse_args()
    out_root = Path(args.out_dir).resolve()
    out_root.mkdir(parents=True, exist_ok=True)
    manifest: list[dict] = []

    print(f"[1/5] Downloading Quaternius 50+ Guns CC0 GLBs ({len(TOUHID_GLBS)} files)...")
    ok_t = 0
    for name in TOUHID_GLBS:
        url = f"{TOUHID_RAW}/{name}"
        dest = out_root / "models_quaternius_cc0" / name
        if _download(url, dest):
            ok_t += 1
            manifest.append({
                "file": str(dest.relative_to(out_root)),
                "source": "Quaternius 50 Guns via Touhid-HZ/shooter-asset-library",
                "license": "CC0-1.0",
                "url": url,
                "bytes": dest.stat().st_size,
                "sha256": _sha256(dest),
            })
    print(f"  -> {ok_t}/{len(TOUHID_GLBS)} ready")

    print(f"[2/5] Downloading Fatal Contact MIT detachable-mag GLBs ({len(FATAL_FILES)} files)...")
    ok_f = 0
    for rel in FATAL_FILES:
        url = f"{FATAL_RAW}/{rel}"
        dest = out_root / "models_fatal_contact_mit" / Path(rel).name
        if _download(url, dest):
            ok_f += 1
            manifest.append({
                "file": str(dest.relative_to(out_root)),
                "source": "zees-games/game-fatal-contact",
                "license": "MIT",
                "url": url,
                "bytes": dest.stat().st_size,
                "sha256": _sha256(dest),
            })
    print(f"  -> {ok_f}/{len(FATAL_FILES)} ready")

    print(f"[3/5] Downloading Poly Haven CC0 1K PBR gunmetal/walnut/leather sets ({len(POLYHAVEN_TEXTURES)} sets)...")
    for tid in POLYHAVEN_TEXTURES:
        try:
            fetch_polyhaven_1k(tid, out_root, manifest)
            print(f"  -> {tid} OK")
        except Exception as exc:
            print(f"  -> {tid} WARN: {exc}")

    print(f"[4/5] Downloading real-recorded CC0 firearm gunshot WAVs ({len(REAL_GUNSHOT_WAVS)} files)...")
    ok_s = 0
    for local_name, rel_path in REAL_GUNSHOT_WAVS:
        url = f"{FPSKIT_RAW}/{rel_path}"
        dest = out_root / "sfx_firearm_real_cc0" / local_name
        if _download(url, dest):
            ok_s += 1
            manifest.append({
                "file": str(dest.relative_to(out_root)),
                "source": "The Free Firearm Sound Library via petroulacl/fps-asset-kit",
                "license": "CC0-1.0",
                "url": url,
                "bytes": dest.stat().st_size,
                "sha256": _sha256(dest),
            })
    print(f"  -> {ok_s}/{len(REAL_GUNSHOT_WAVS)} ready")

    print("[5/5] Downloading OpenGameArt CC0 gun-reload mechanical SFX...")
    fetch_oga_reload_pack(out_root, manifest)

    manifest_path = out_root / "MANIFEST.json"
    manifest_path.write_text(json.dumps({
        "generated_at": time.strftime("%Y-%m-%d %H:%M:%S"),
        "count": len(manifest),
        "items": manifest,
    }, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"DONE: {len(manifest)} verified open-access files archived -> {manifest_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
