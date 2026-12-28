# NB Tủ Bếp Pro — SketchUp Extension (V47.0)

Hệ module Tủ Bếp tham số **Pure Ruby** cho SketchUp Desktop, giữ trọn 100% dữ liệu cánh **V46.5** (An Cường / LIVAS / ALD, 22 biên dạng CNC, 9 tay âm C/J/LL 1D, Cánh kính CK53 / CK20 / Bo viền mở rộng, Gỗ tự nhiên Pano/Phẳng/Vát 45°), 7 kiểu kết cấu thùng, 6 icon 64×64 chuyên biệt và **tự động đồng bộ cập nhật từ GitHub** ngay trong SketchUp.

## Cài đặt & Tự động đồng bộ GitHub

1. Tải gói cài đặt [dist/NB_TuBep_Pro_V47_0.rbz](dist/NB_TuBep_Pro_V47_0.rbz).
2. Trong SketchUp: mở **Extensions → Extension Manager → Install Extension...** và chọn `NB_TuBep_Pro_V47_0.rbz`.
3. Từ các bản cập nhật sau, chỉ cần bấm nút **↻ GitHub** trên Bảng điều khiển (hoặc **Extensions → NB Tủ Bếp Pro → Kiểm tra cập nhật Online (GitHub)**) — plugin đã cấu hình sẵn repo `buivietnam2002-ctrl/nb-kitchen-sketchup` (`main`), tự tải file mới từ `version.json` và hot-reload không cần khởi động lại SketchUp.

## Thanh công cụ 6 Icon chuẩn 64×64

| Icon | Tên công cụ | Chức năng |
|---|---|---|
| `icon_new.png` | Tạo Tủ Bếp NB Mới | Thêm module tủ mới kế bên tủ đang chọn |
| `icon_panel.png` | Bảng Điều Khiển Tủ Bếp NB | Toàn bộ thông số thùng, cánh, khe, mở, phụ kiện, phào/ốp |
| `icon_cutout.png` | Khoét Tủ & Định Vị Lỗ NB | Studio 2D/3D kéo thả & khấu đa hạng mục |
| `icon_extra.png` | Vẽ Tấm Ốp / Hồi / Phào Rời | Vẽ tấm ốp kính, hồi rời, phào độc lập |
| `icon_dim.png` | Dim Tủ & Dim Tổng NB Pro | Tự động ghi kích thước chi tiết & Dim tổng hệ bếp |
| `icon_drawing2d.png` | **Xuất Bản Vẽ Kỹ Thuật 2D (CAD NB)** | Xuất hồ sơ 2D chuẩn CAD 2D NB (HTML/PDF, AutoCAD DXF, Excel CSV) |

---

## Cập nhật nổi bật V47.0

### 1. Sửa triệt để kết cấu thùng tủ & Kiểm thử 7 kiểu kết cấu (`m03_ket_cau = 1..7`)
- **Sửa lỗi `ket_cau == 7` (Đáy & Nóc phủ Hậu):** `Noc_Tu` phủ đủ tới `saupb` (trùm kín đỉnh `Hau_Tu`, xóa hoàn toàn khe hở 18×18mm trên đỉnh sau) cho tủ tiêu chuẩn, tủ góc mù, tủ thiết bị, `cutout_studio` và `NB Dim Tu Pro`.
- **Tự động dời / loại chân nhựa khi khấu đáy/cột (`filter_legs_for_notches`)** — không còn chân nhựa lòi vào hộp kỹ thuật / cột bê tông.
- **Tự động tách xà hậu khi khấu** trên `ket_cau == 6` (`Hau_Xa_Tren`/`Hau_Xa_Duoi`), tủ treo bỏ đáy (`bo_day_treo == 2`), và tủ góc mù.
- **Tự dựng ván bịt khấu & cắt đợt né khấu** cho cả **Tủ thiết bị** (lò nướng, vi sóng, tủ lạnh) và **Tủ rượu**.

### 2. Nâng cấp Khấu Tủ Đa Hạng Mục (`cutout_studio.html` & Engine 3D)
- Hỗ trợ **nhiều cụm khấu đồng thời độc lập** trên cùng 1 tủ nhờ phân vùng theo `sync_id` (VD: cột góc trái + né dầm trên phải + gờ dưới cùng lúc).
- Mở rộng hộp công cụ **7 chế độ tạo cụm đồng bộ:** Cột/Hộp KT suốt cao, Né dầm ngang trên, Dầm suốt ngang trên, Khấu góc dưới/Gờ BT, Gờ chân/Ống suốt dưới, Ống xuyên 2 Hồi đối xứng, và Combo MEP (Chậu rửa / Hút mùi).
- Nút **✕ Xóa cả cụm**, kéo thả đồng bộ 2 mặt `hoi_trai ↔ hoi_phai`, và bảo vệ chống `pushpull` nhầm toàn bộ tấm chính khi có nhiều lỗ khoét.

### 3. Bổ sung kiểu mở cánh cho Tủ Dưới & Tủ Treo
- **Tủ dưới & Tủ đứng:**
  - **Cánh ngăn kéo mở đơn (`n06 = 12`):** Full chiều cao (`n10_nk_t1 = 0`) hoặc tùy chỉnh chiều cao ngăn kéo dưới + tự động thêm đợt ngăn trên (`Dot_Tren_NK1`) & giữ nguyên đợt khoang trên (`m05_so_dot`), dựng hộp ngăn kéo 5 chi tiết 3D + 2 thanh ray trượt.
  - **1 cánh mở phải (`n06 = 13`):** Cánh đơn bản lề bên phải (`w_don`, đầy đủ chén CNC & đế bản lề hồi phải).
  - **Sửa Phụ kiện cánh kéo (`n06 = 7`):** Khi chọn Giá dao thớt (`3`), Thùng gạo (`4`), hoặc Thùng rác (`5`) sẽ dựng đúng **1 mặt cánh kéo đơn** thay vì chia 2 tầng.
- **Tủ treo:**
  - Đầy đủ **Mở đôi cánh (`n06 = 2`)**, **1 cánh mở trái/phải (`n06 = 1, 13`)**, **Cánh lật mở đơn (`n06 = 8`, Blum HK/HL/HS/HK-S/Piston)**, **Blum Aventos HF gập đôi (`n06 = 9`)**, và **Cánh lật mở đôi Piston 2 tầng độc lập có đợt ngăn giữa (`n06 = 14`)**.
  - Bổ sung khoét chén bản lề CNC mặt sau cánh lật, đế bản lề ngang mặt dưới nóc/đợt (`37/32mm`), và cụm Piston thủy lực 3D (đế + ống xi-lanh + ty inox).

### 4. Xuất Bản Vẽ Kỹ Thuật 2D chuẩn CAD 2D NB (`drawing_2d_nb.rb` & `drawing_studio.html`)
- **4 mẫu khung tên chuẩn CAD 2D NB:** Cổ điển 4 ô (`classic_bottom`), AutoCAD ISO cột phải (`cad_right_iso`), Hiện đại Banner (`modern_banner`), và Xưởng sản xuất kèm ghi chú CNC (`workshop_spec`).
- **Bộ tờ bản vẽ Vector SVG in PDF A3/A4 ngang:**
  1. **Mặt bằng & Mặt đứng tổng thể hệ bếp** (ký hiệu mở cánh đầy đủ cho cánh mở, ngăn kéo đơn/đa tầng, cánh lật đơn/HF/Piston 2 tầng).
  2. **BVKT Thùng tủ 4 ô** (Mặt đứng, Mặt cắt B–B, Phối cảnh 3D kỹ thuật NTS, Mặt đáy & lỗ chân nhựa `4×Ø3mm` + vòng Zoom).
  3. **Phân rã Tấm Hồi & Lỗ khoan CNC 3 cột** (Hồi Trái, Hồi Phải, Hậu/Đáy/Nóc, lỗ đế 37/32mm, đường ray, đế tay nâng/piston, lỗ liên kết `4×Ø5.5mm`).
  4. **Bảng Bóc Ván, Bóc Cánh, Kích thước cắt Kính & Phụ kiện BOM** (đồng bộ trực tiếp mã màu gỗ An Cường/LIVAS/ALD & công thức trừ kính CK53/CK20/Bo viền V46.5).
- **Xuất AutoCAD 2D DXF (`AC1009`, tỷ lệ `1:1 mm`)** theo layer chuẩn (`CARCASS`, `DOORS`, `CUTOUTS`, `CNC_HOLES`, `DIMS`, `TEXT`).
- **Xuất Excel CSV (UTF-8 BOM)** mở thẳng tiếng Việt không lỗi font.

---

## Kiểm thử tự động (CI)
```bash
ruby -c nb_tu_bep_pro.rb nb_tu_bep_pro/*.rb tests/*.rb
ruby tests/test_nb_tubep_pro.rb -v
python3 scripts/build_rbz.py
```
