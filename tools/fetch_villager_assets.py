"""Download Quaternius CC0 1.0 Universal Base Characters (Male/Female + Hairstyles + Beard + Eyebrows)
& Universal Animation Library into the user's open-asset staging directory.

Author: Tomas Laulhe (Quaternius), https://quaternius.com
License: CC0 1.0 Universal (Public Domain Dedication)
"""
from __future__ import annotations

import argparse
import sys
import urllib.parse
import urllib.request
from pathlib import Path

RAW_BASE = "https://raw.githubusercontent.com/NafisRayan/Animate-Rigged-Humanoid-No-Blender/main"

ASSETS = [
    ("Universal Base Characters[Standard]/Universal Base Characters[Standard]/Base Characters/Unity/Superhero_Male_FullBody.fbx", "Superhero_Male_FullBody.fbx"),
    ("Universal Base Characters[Standard]/Universal Base Characters[Standard]/Base Characters/Unity/Superhero_Female_FullBody.fbx", "Superhero_Female_FullBody.fbx"),
    ("Universal Base Characters[Standard]/Universal Base Characters[Standard]/Hairstyles/Rigged to Head Bone/FBX (Unity)/Hair_Beard.fbx", "Hair_Beard.fbx"),
    ("Universal Base Characters[Standard]/Universal Base Characters[Standard]/Hairstyles/Rigged to Head Bone/FBX (Unity)/Hair_Buns.fbx", "Hair_Buns.fbx"),
    ("Universal Base Characters[Standard]/Universal Base Characters[Standard]/Hairstyles/Rigged to Head Bone/FBX (Unity)/Hair_Long.fbx", "Hair_Long.fbx"),
    ("Universal Base Characters[Standard]/Universal Base Characters[Standard]/Hairstyles/Rigged to Head Bone/FBX (Unity)/Hair_SimpleParted.fbx", "Hair_SimpleParted.fbx"),
    ("Universal Base Characters[Standard]/Universal Base Characters[Standard]/Hairstyles/Rigged to Head Bone/FBX (Unity)/Hair_Buzzed.fbx", "Hair_Buzzed.fbx"),
    ("Universal Base Characters[Standard]/Universal Base Characters[Standard]/Hairstyles/Rigged to Head Bone/FBX (Unity)/Eyebrows_Regular.fbx", "Eyebrows_Regular.fbx"),
    ("Universal Base Characters[Standard]/Universal Base Characters[Standard]/Hairstyles/Rigged to Head Bone/FBX (Unity)/Eyebrows_Female.fbx", "Eyebrows_Female.fbx"),
    ("Universal Animation Library[Standard]/Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb", "UAL1_Standard.glb"),
]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out-dir", required=True)
    args = ap.parse_args()
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    for rel, name in ASSETS:
        dst = out_dir / name
        if dst.exists() and dst.stat().st_size > 20_000:
            print(f"[SKIP] {name} ({dst.stat().st_size // 1024} KB)")
            continue
        url = RAW_BASE + "/" + urllib.parse.quote(rel, safe="/")
        req = urllib.request.Request(url, headers={"User-Agent": "YanshanForceAssetFetcher/1.0"})
        with urllib.request.urlopen(req, timeout=45) as r:
            data = r.read()
        dst.write_bytes(data)
        print(f"[OK]   {name} ({len(data) // 1024} KB)")
    (out_dir / "LICENSE_CC0_QUATERNIUS.txt").write_text(
        "Quaternius - Universal Base Characters & Universal Animation Library\n"
        "Author: Tomas Laulhe (Quaternius), https://quaternius.com\n"
        "License: CC0 1.0 Universal (Public Domain Dedication)\n",
        encoding="utf-8",
    )
    print(f"Downloaded {len(ASSETS)} Quaternius Universal CC0 files to {out_dir}")


if __name__ == "__main__":
    sys.exit(main() or 0)
