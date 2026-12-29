#!/usr/bin/env python3
"""
Đóng gói plugin SketchUp NB Tủ Bếp Pro V48.0 (chuẩn layout V46.5 -> V48.0):
- Đóng gói dist/NB_TuBep_Pro_V48_0.rbz (nb_tu_bep_pro.rb + nb_tu_bep_pro/* kèm đủ 7 icon 64x64 PNG)
- Kiểm tra tính toàn vẹn giữa version.json và các tệp nguồn trong nb_tu_bep_pro/
"""

import json
import os
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOADER_RB = os.path.join(ROOT, "nb_tu_bep_pro.rb")
PKG_DIR = os.path.join(ROOT, "nb_tu_bep_pro")
VERSION_JSON = os.path.join(ROOT, "version.json")


def main():
    with open(VERSION_JSON, "r", encoding="utf-8") as f:
        manifest = json.load(f)

    ver = manifest["version"].strip()
    ver_slug = ver.replace(".", "_")
    dist_dir = os.path.join(ROOT, "dist")
    os.makedirs(dist_dir, exist_ok=True)
    dist_rbz = os.path.join(dist_dir, f"NB_TuBep_Pro_V{ver_slug}.rbz")

    # Verify every file declared in version.json exists on disk
    for entry in manifest.get("files", []):
        remote_path = os.path.join(ROOT, entry["remote"])
        if not os.path.isfile(remote_path):
            raise FileNotFoundError(f"Missing file declared in version.json: {entry['remote']}")

    if not os.path.isfile(LOADER_RB):
        raise FileNotFoundError(f"Missing SketchUp extension loader: {LOADER_RB}")

    # Remove stale legacy RBZ if present
    for fn in os.listdir(dist_dir):
        if fn.endswith(".rbz") and os.path.join(dist_dir, fn) != dist_rbz:
            os.remove(os.path.join(dist_dir, fn))

    added = []
    with zipfile.ZipFile(dist_rbz, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.write(LOADER_RB, "nb_tu_bep_pro.rb")
        added.append("nb_tu_bep_pro.rb")
        for dirpath, dirnames, filenames in os.walk(PKG_DIR):
            dirnames[:] = sorted(d for d in dirnames if d != "backup")
            for fn in sorted(filenames):
                if fn.endswith((".bak", ".tmp", ".DS_Store")):
                    continue
                full = os.path.join(dirpath, fn)
                arc = os.path.relpath(full, ROOT).replace("\\", "/")
                zf.write(full, arc)
                added.append(arc)

    icons = [a for a in added if a.endswith(".png")]
    print(f"Built {dist_rbz} ({os.path.getsize(dist_rbz):,} bytes) | {len(added)} files | {len(icons)} PNG icons: {icons}")


if __name__ == "__main__":
    main()
