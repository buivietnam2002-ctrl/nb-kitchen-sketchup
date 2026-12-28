#!/usr/bin/env python3
"""
Đóng gói plugin SketchUp NB Tủ Bếp All-in-One V8:
- Tạo version.json (ở thư mục gốc & src/nb_kitchen_v8/version.json) cho GitHub Auto-Sync
- Đóng gói dist/nb_kitchen_v8.rbz (chuẩn SketchUp Extension Manager)
- Tạo standalone/install_from_github.rb (chạy 1 dòng trong Ruby Console để tự tải từ GitHub)
"""

import datetime
import hashlib
import json
import os
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_DIR = os.path.join(ROOT, "src")
DIST_RBZ = os.path.join(ROOT, "dist", "nb_kitchen_v8.rbz")

VERSION = "8.0.0"
BUILD = 1
GITHUB_OWNER = "buivietnam2002-ctrl"
GITHUB_REPO = "nb-kitchen-sketchup"
GITHUB_BRANCH = "main"

CHANGELOG = [
    "Đồng bộ và nâng cấp từ hệ NB All-in-One V7 sang Extension hoàn chỉnh V8 có giao diện HtmlDialog & Toolbar.",
    "Tinh chỉnh động cơ Khấu Tủ Đa Hạng Mục: xử lý đồng thời nhiều khấu cột, khấu dầm, khấu góc dưới, khấu hồi ốp gỗ xà, khấu xà giữa ngăn kéo, khấu chữ U mép tấm, khoét vuông & lỗ tròn Ø + hộp bịt khấu 18mm tự động.",
    "Bổ sung cho Tủ Dưới: Cánh ngăn kéo mở đơn (1 ngăn, tùy chỉnh chiều cao & đợt trên), 1 cánh mở phải, Combo 1 ngăn kéo + 2 cánh mở, cánh mở ngửa MRB.",
    "Bổ sung cho Tủ Treo: Mở đôi cánh đối xứng, Cánh lật mở đơn (Piston/HK-S), Cánh lật mở đôi Tay nâng Blum Aventos HF & Piston 2 tầng độc lập + ke treo tường.",
    "Bổ sung bộ Xuất Bản Vẽ Kỹ Thuật 2D chuẩn CAD 2D NB: Trang tổng thể, BVKT 4 khung (Mặt đứng, Mặt cắt B-B, Phối cảnh 3D, Mặt đáy), Phân rã tấm hồi & lỗ khoan CNC, AutoCAD DXF 1:1 mm & Bóc ván Excel CSV.",
    "Tích hợp tính năng Đồng Bộ Cập Nhật trực tiếp từ GitHub ngay trong SketchUp."
]


def sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def collect_src_files():
    entries = []
    for dirpath, dirnames, filenames in os.walk(SRC_DIR):
        dirnames.sort()
        for fn in sorted(filenames):
            if fn == "version.json" or fn.endswith(".nb_tmp"):
                continue
            full = os.path.join(dirpath, fn)
            rel_src = os.path.relpath(full, ROOT).replace("\\", "/")
            rel_dst = os.path.relpath(full, SRC_DIR).replace("\\", "/")
            entries.append({
                "src": rel_src,
                "dst": rel_dst,
                "sha256": sha256_file(full),
                "size": os.path.getsize(full),
            })
    return entries


def main():
    files = collect_src_files()
    manifest = {
        "name": "NB Tủ Bếp All-in-One V8",
        "version": VERSION,
        "build": BUILD,
        "updated": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "repo": f"{GITHUB_OWNER}/{GITHUB_REPO}",
        "branch": GITHUB_BRANCH,
        "changelog": CHANGELOG,
        "files": files,
    }

    manifest_json = json.dumps(manifest, ensure_ascii=False, indent=2) + "\n"
    root_manifest = os.path.join(ROOT, "version.json")
    pkg_manifest = os.path.join(SRC_DIR, "nb_kitchen_v8", "version.json")
    with open(root_manifest, "w", encoding="utf-8") as f:
        f.write(manifest_json)
    with open(pkg_manifest, "w", encoding="utf-8") as f:
        f.write(manifest_json)

    os.makedirs(os.path.dirname(DIST_RBZ), exist_ok=True)
    with zipfile.ZipFile(DIST_RBZ, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for dirpath, dirnames, filenames in os.walk(SRC_DIR):
            dirnames.sort()
            for fn in sorted(filenames):
                if fn.endswith(".nb_tmp"):
                    continue
                full = os.path.join(dirpath, fn)
                arcname = os.path.relpath(full, SRC_DIR).replace("\\", "/")
                zf.write(full, arcname)

    installer_rb = f"""# frozen_string_literal: true
# ==============================================================================
# CÀI ĐẶT / ĐỒNG BỘ NHANH NB TỦ BẾP V8 TỪ GITHUB TRONG SKETCHUP RUBY CONSOLE
# Dán toàn bộ đoạn mã này vào Window -> Ruby Console rồi nhấn Enter.
# ==============================================================================
require 'net/http'
require 'openssl'
require 'uri'
require 'json'
require 'fileutils'

owner  = '{GITHUB_OWNER}'
repo   = '{GITHUB_REPO}'
branch = '{GITHUB_BRANCH}'
base   = "https://raw.githubusercontent.com/#{{owner}}/#{{repo}}/#{{branch}}"

fetch = lambda do |url, limit = 5|
  raise 'Too many redirects' if limit <= 0
  uri = URI.parse(url)
  http = Net::HTTP.new(uri.host, uri.port)
  http.use_ssl = (uri.scheme == 'https')
  http.verify_mode = OpenSSL::SSL::VERIFY_PEER
  res = http.get(uri.request_uri, {{ 'User-Agent' => 'NBKitchenV8-Installer' }})
  res.is_a?(Net::HTTPRedirection) ? fetch.call(res['location'], limit - 1) : res.body.force_encoding('UTF-8')
end

plugins_dir = Sketchup.find_support_file('Plugins')
manifest = JSON.parse(fetch.call("#{{base}}/version.json?t=#{{Time.now.to_i}}"))

manifest['files'].each do |entry|
  dst_rel = entry['dst'].to_s
  raise "Invalid path: #{{dst_rel}}" if dst_rel.include?('..') || dst_rel.start_with?('/')
  target = File.join(plugins_dir, dst_rel)
  FileUtils.mkdir_p(File.dirname(target))
  File.open(target, 'wb') {{ |f| f.write(fetch.call("#{{base}}/#{{entry['src']}}?t=#{{Time.now.to_i}}")) }}
end

File.open(File.join(plugins_dir, 'nb_kitchen_v8', 'version.json'), 'wb') {{ |f| f.write(JSON.pretty_generate(manifest)) }}
load File.join(plugins_dir, 'nb_kitchen_v8.rb')
load File.join(plugins_dir, 'nb_kitchen_v8', 'main.rb')
UI.messagebox("Da cai dat & dong bo NB Tu Bep V#{{manifest['version']}} (build #{{manifest['build']}}) tu GitHub!\\nMo Extensions -> NB Tu Bep V8 de su dung.")
"""
    os.makedirs(os.path.join(ROOT, "standalone"), exist_ok=True)
    with open(os.path.join(ROOT, "standalone", "install_from_github.rb"), "w", encoding="utf-8") as f:
        f.write(installer_rb)

    print(f"Built {DIST_RBZ} ({os.path.getsize(DIST_RBZ)} bytes) with {len(files)} source files.")


if __name__ == "__main__":
    main()
