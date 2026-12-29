# NB Tủ Bếp Pro — SketchUp Extension (V48.0)

Hệ module Tủ Bếp tham số **Pure Ruby** cho SketchUp Desktop, giữ trọn 100% dữ liệu cánh **V46.5** (An Cường / LIVAS / ALD, 22 biên dạng CNC, 9 tay âm C/J/LL 1D, Cánh kính CK53 / CK20 / Bo viền mở rộng, Gỗ tự nhiên Pano/Phẳng/Vát 45°), 7 kiểu kết cấu thùng, **7 icon 64×64 chuyên biệt**, **Chiếu thật 3D→2D & Chụp Camera SketchUp giữ nguyên kết cấu thùng/cánh + Nét đứt chiều mở cánh**, **Đăng nhập & Đồng bộ 2 chiều Google Sheet Bản quyền**, và **tự động đồng bộ cập nhật từ GitHub** ngay trong SketchUp.

## Cài đặt & Tự động đồng bộ GitHub

1. Tải gói cài đặt [dist/NB_TuBep_Pro_V48_0.rbz](dist/NB_TuBep_Pro_V48_0.rbz).
2. Trong SketchUp: mở **Extensions → Extension Manager → Install Extension...** và chọn `NB_TuBep_Pro_V48_0.rbz`.
3. Từ các bản cập nhật sau, chỉ cần bấm nút **↻ GitHub** trên Bảng điều khiển (hoặc **Extensions → NB Tủ Bếp Pro → Kiểm tra cập nhật Online (GitHub)**) — plugin đã cấu hình sẵn repo `buivietnam2002-ctrl/nb-kitchen-sketchup` (`main`), tự tải 9 file mới từ `version.json` và hot-reload không cần khởi động lại SketchUp.

## Thanh công cụ 7 Icon chuẩn 64×64

| Icon | Tên công cụ | Chức năng |
|---|---|---|
| `icon_new.png` | Tạo Tủ Bếp NB Mới | Thêm module tủ mới kế bên tủ đang chọn |
| `icon_panel.png` | Bảng Điều Khiển Tủ Bếp NB | Toàn bộ thông số thùng, cánh, khe, mở, phụ kiện, phào/ốp |
| `icon_cutout.png` | Khoét Tủ & Định Vị Lỗ NB | Studio 2D/3D kéo thả & khấu đa hạng mục |
| `icon_extra.png` | Vẽ Tấm Ốp / Hồi / Phào Rời | Vẽ tấm ốp kính, hồi rời, phào độc lập |
| `icon_dim.png` | Dim Tủ & Dim Tổng NB Pro | Tự động ghi kích thước chi tiết & Dim tổng hệ bếp |
| `icon_drawing2d.png` | **Chiếu & Xuất Bản Vẽ Kỹ Thuật 2D (CAD NB)** | Chiếu trực tiếp 3D→2D / Chụp Camera SketchUp + Nét đứt mở cánh (PDF / DXF / CSV) |
| `icon_auth.png` | **Tài Khoản & Đồng Bộ Google Sheet NB** | Đăng nhập, đồng bộ 2 chiều tab `TaiKhoan` & `MaTran_PhanQuyen` (`LV1`–`LV4`) |

---

## Cập nhật nổi bật V48.0

### 1. Xuất Bản Vẽ Chiếu Trực Tiếp từ Mô Hình 3D SketchUp (KHÔNG vẽ lại thùng hay cánh)
- **Chiếu trực giao & phối cảnh 3D→2D thật (`vector_3d`):** Trích xuất trực tiếp toàn bộ mặt `Face` & cạnh `Edge` + màu vật liệu/độ trong suốt kính thật từ từng `Group` / `ComponentInstance` trong SketchUp (giữ nguyên 100% kết cấu thùng 7 kiểu, tủ góc L / vát 45° / góc mù, tủ thiết bị, tủ rượu ô trám, cánh Shaker / CNC 3D / LL 1D / nhôm kính CK53 / CK20 / Bo viền, tay nắm, phào/ốp, vết khấu, chén bản lề CNC, hộp ngăn kéo 5 chi tiết, tay nâng Blum / Piston 2 tầng, chân nhựa).
- **Chụp trực tiếp Camera SketchUp (`sketchup_snapshot`):** Cho phép chụp từng góc chiếu song song (`Parallel Projection`) trực tiếp từ viewport SketchUp (`view.write_image`), tự cô lập khoang tủ & ẩn `Hoi_Trai` ở Mặt cắt B–B, nhúng vào 4 mẫu khung tên CAD 2D NB và tự động khôi phục nguyên trạng camera/hiển thị sau khi chụp.
- **Nét đứt thể hiện chiều mở cánh (`stroke-dasharray` & DXF layer `DOOR_SWING` nét `DASHED`):** Tự đọc đúng tọa độ 4 góc mặt trước của từng nhóm cánh thật (`Canh_Trai`, `Canh_Phai`, `Canh_Lat_Blum`, `Canh_BlumHF_*`, `Canh_LatDoi_*`, `Canh_NK*`, `Canh_Goc_*`, cánh tủ thiết bị/rượu) và chồng nét đứt chuẩn kỹ thuật (`>` mở trái, `<` mở phải, `^` cánh lật lên, `v` ngăn kéo) lên cả Mặt đứng, Phối cảnh 3D và file AutoCAD DXF 1:1 mm.

### 2. Giao Diện Đăng Nhập & Đồng Bộ 2 Chiều với Google Sheet Bản Quyền (`auth_sync.rb` + `login_dialog.html`)
- Dùng chung trực tiếp bảng tính **CAD 2D NB — Quản lý Tài khoản & Bản quyền** (tab `TaiKhoan` và `MaTran_PhanQuyen`) thông qua URL Web App Google Apps Script (`.../exec`, cấu hình lưu cục bộ trên máy người dùng — không lưu mật khẩu hay link riêng tư trong mã nguồn).
- **Xác thực & phân quyền thời gian thực (`LV1`–`LV4`):** Chuẩn hóa SĐT (`+84`/`84` → `0...`) / Email, kiểm tra trạng thái (`Active` / `Locked` / `Pending`), kiểm tra hạn dùng theo múi giờ Việt Nam (`UTC+7`), chống đăng nhập đồng thời 2 thiết bị (`sessionToken` + `deviceId`), và hỗ trợ chế độ **Dùng thử (`LV1`)**.
- **Tab Quản trị Admin (2 chiều trực tiếp trên SketchUp):** Khi đăng nhập tài khoản Admin, cho phép xem danh sách, thêm/sửa/khóa/xóa tài khoản trên tab `TaiKhoan` và bật/tắt bảng ma trận `LV1`–`LV4` lưu thẳng về tab `MaTran_PhanQuyen`.

---

## Tính năng cốt lõi từ V46.5 → V47.0 được giữ nguyên 100%
- **7 kiểu kết cấu thùng (`m03_ket_cau = 1..7`)** đã chuẩn hóa KC 7 (`Noc_Tu` phủ kín `Hau_Tu`), tự dời/bỏ chân nhựa khi khấu đáy, tự tách xà hậu khi khấu.
- **Khấu tủ đa hạng mục (`cutout_studio.html`):** 7 chế độ cụm đồng bộ, nhiều cụm khấu độc lập cùng lúc trên cùng 1 tủ.
- **Đầy đủ kiểu mở cánh Tủ dưới & Tủ treo:** Cánh ngăn kéo mở đơn (`n06 = 12`), 1 cánh mở phải (`n06 = 13`), PK cánh kéo 1 mặt (`n06 = 7`), Mở đôi cánh (`n06 = 2`), Cánh lật mở đơn (`n06 = 8`), Blum Aventos HF (`n06 = 9`), Cánh lật mở đôi Piston 2 tầng độc lập có đợt ngăn giữa (`n06 = 14`).

---

## Kiểm thử tự động (CI)
```bash
ruby -c nb_tu_bep_pro.rb nb_tu_bep_pro/*.rb tests/*.rb
ruby tests/test_nb_tubep_pro.rb -v
python3 scripts/build_rbz.py
```
