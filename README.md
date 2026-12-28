# NB Tủ Bếp All-in-One V8 — Plugin SketchUp & Xuất Bản Vẽ Kỹ Thuật 2D (Chuẩn CAD 2D NB)

Plugin thiết kế tủ bếp 3D chuyên nghiệp cho **SketchUp (2020 – 2026)**, đồng bộ chuẩn kỹ thuật xưởng CNC từ **CAD 2D NB** và tích hợp **cập nhật tự động trực tiếp từ GitHub**.

## Tính năng chính trong V8

1. **3 Hệ tủ hoàn chỉnh (Tủ Dưới • Tủ Treo • Tủ Đứng)**
   - 6 trường hợp kết cấu Hồi / Đáy / Hậu chuẩn xưởng CNC (bao gồm tủ chậu rửa hậu 2 thanh xà).
   - 4 hệ cánh: Cánh gỗ phẳng, Cánh gỗ vát cạnh 45° (vát mép trên cho tủ dưới, vát mép dưới cho tủ treo), Cánh kính khung nhôm 20mm & 53mm (bo cong 20 điểm, vát góc 45°, kính vát cạnh 2mm).
   - 4 kiểu tay nắm, chân nhựa tăng chỉnh tự động (4/6 chân, tự bỏ chân rơi vào vùng khấu), ke treo tường tủ treo, mô phỏng mở cánh 3D (`0% – 100%`).

2. **Bổ sung đầy đủ kiểu cánh Tủ Dưới & Tủ Treo**
   - **Tủ dưới**:
     - **Cánh ngăn kéo mở đơn (1 ngăn)** — hỗ trợ full chiều cao hoặc tùy chỉnh chiều cao mặt ngăn kéo (tự giữ đợt phía trên), hộp ngăn kéo 5 chi tiết + ray trượt bi/âm + lỗ khoan ray 37mm.
     - Ngăn kéo 2 tầng, 3 tầng (tùy chỉnh chiều cao từng tầng), 1 cánh mở trái/phải, 2 cánh mở đôi, Combo 1 ngăn kéo + 2 cánh mở, Cánh mở ngửa (Máy rửa bát).
   - **Tủ treo**:
     - **Mở đôi cánh** đối xứng (và 1 cánh mở trái/phải).
     - **Cánh lật mở đơn** (1 cánh lật lên + Piston/HK-S + bản lề trên).
     - **Cánh lật mở đôi — Tay nâng Blum Aventos HF** (2 cánh gấp đôi + hộp lực & tay đòn 3D + bản lề trên & bản lề nối giữa).
     - **Cánh lật mở đôi — Piston 2 tầng độc lập** (có đợt ngăn tầng cố định ở giữa + 2 cặp Piston).

3. **Động cơ Khấu Tủ Đa Hạng Mục (Multi-Cutout Engine 3D & CNC)**
   - Hỗ trợ xử lý **đồng thời nhiều hạng mục khấu** trên cùng 1 module tủ:
     - Khấu cột suốt cao (`Sau Trái`, `Sau Phải`)
     - Khấu dầm góc trên & dầm ngang suốt rộng (`Trên Trái`, `Trên Phải`, `Sau Trên suốt rộng`)
     - Khấu góc dưới & gờ chân/ống nước (`Dưới Trái`, `Dưới Phải`, `Sau Dưới suốt rộng`)
     - Khấu hồi góc trên-trước **ốp gỗ thanh xà** & **khấu chữ U xà giữa ngăn kéo** (cánh vát 45°)
     - **Khấu chữ U bám mép bất kỳ**, **Khoét lỗ chữ nhật** (ổ cắm, hộp gen) & **Khoét lỗ tròn Ø** (ống hút mùi Ø150 trên nóc/đợt, ống nước Ø60 trên hậu/đáy)
   - Tự động dựng **Hộp bịt khấu 18mm** (`Vách bịt đứng`, `Hậu bịt khấu`, `Đợt bịt ngang`) và loại trừ chân nhựa rơi vào vùng khấu.

4. **Xuất Bản Vẽ Kỹ Thuật 2D Chuẩn CAD 2D NB**
   - **HTML / Vector SVG (In PDF A3 / A4 Ngang)**:
     - Trang tổng thể: Mặt đứng & Mặt bằng bố trí toàn bộ tủ NB trong model.
     - Trang BVKT 4 Khung từng module: **Mặt đứng**, **Mặt cắt B–B**, **Phối cảnh 3D (NTS)**, **Mặt đáy & lỗ chân**.
     - Trang **Phân rã Tấm Hồi & Lỗ Khoan CNC**: Hồi Trái, Hồi Phải, Chi tiết phóng to lỗ đế bản lề (Blum 19/32, Blum 37/32, Häfele 4 lỗ) & chén Ø35mm.
     - Trang **Bảng Thống Kê Ván Cắt (BOM), Bóc Cánh & Phụ Kiện**.
     - 4 kiểu khung tên chuẩn CAD 2D NB (`workshop_spec`, `classic_bottom`, `cad_right_iso`, `modern_banner`).
   - **Xuất AutoCAD DXF 2D (`AC1009`, tỷ lệ 1:1 mm)** với đầy đủ Layer & lỗ khoan `CIRCLE` chuẩn CNC.
   - **Xuất Bảng Bóc Ván & Bóc Cánh Excel CSV** (UTF-8 BOM, mở thẳng không lỗi font tiếng Việt).

5. **Tự Động Đồng Bộ & Cập Nhật Từ GitHub**
   - Trong SketchUp vào **Extensions → NB Tủ Bếp V8.0.0 → Đồng Bộ Cập Nhật Từ GitHub** (hoặc tab 4 trong bảng cấu hình).
   - Plugin tự đọc `version.json`, tải toàn bộ file mới nhất từ GitHub và reload nóng mà không cần cài lại `.rbz`.

---

## Cách cài đặt vào SketchUp

### Cách 1: Cài file `.rbz` (Khuyên dùng)
1. Tải file [`dist/nb_kitchen_v8.rbz`](dist/nb_kitchen_v8.rbz) từ repo này.
2. Mở SketchUp → **Extensions → Extension Manager → Install Extension…** → chọn `nb_kitchen_v8.rbz`.
3. Mở **Extensions → NB Tủ Bếp V8.0.0 → Mở Bảng Cấu Hình NB V8**.

### Cách 2: Cài nhanh 1 bước từ GitHub qua Ruby Console
1. Mở SketchUp → **Window → Ruby Console**.
2. Dán toàn bộ nội dung file [`standalone/install_from_github.rb`](standalone/install_from_github.rb) và nhấn **Enter**.
3. Từ các lần cập nhật sau, chỉ cần bấm nút **🔄 Đồng Bộ Ngay Từ GitHub** ngay trong plugin!

## Kiểm thử & Đóng gói (Dành cho phát triển)

```bash
# Kiểm tra cú pháp & chạy bộ test tự động
ruby tests/test_plugin.rb

# Đóng gói lại dist/nb_kitchen_v8.rbz & cập nhật version.json
python3 scripts/build_rbz.py
```
