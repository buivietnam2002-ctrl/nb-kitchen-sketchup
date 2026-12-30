# encoding: UTF-8
# ==============================================================================
# NB TU BEP PRO V51.0 — HE THONG RAY NGAN KEO BLUM (TANDEM / MOVENTO / LEGRABOX /
# TANDEMBOX) & HAFELE (MATRIX UM / SLIM / RAY BI) + PHU KIEN DAY HOP 3D CHI TIET
# + DINH VI LO CNC SYSTEM 32 + THU VIEN PHU KIEN TU SETUP
# ==============================================================================
require "json"
require "fileutils"

module NB_TuBep_Pro
  extend self

  PREF_HW_SEC = "NB_TuBep_Pro_CustomHW_V50".freeze

  BLUM_SLIDE_TYPES = [2, 3, 4, 5].freeze

  DRAWER_SLIDE_LABELS = {
    1 => "Ray bi 3 tầng Häfele 494.02 (Hông 12.7mm/bên)",
    2 => "Blum TANDEM 560H — Ray âm giảm chấn (30kg • Khóa T51.1700.04 • Thụt đáy 13mm)",
    3 => "Blum LEGRABOX 750/753 — Thành thép siêu mảnh 12.8mm (40/70kg • Đáy LW−35)",
    4 => "Blum MOVENTO 760H/766H — Ray âm đồng bộ 4D (40/70kg • Khóa T51.7601 • Ổn định ngang)",
    5 => "Blum TANDEMBOX Antaro — Ray hộp thành kim loại (Đáy LW−75 • Lan can tròn)",
    6 => "Häfele Matrix Runner UM A/S — Ray âm giảm chấn (30–60kg • 433.09.50x)",
    7 => "Häfele Matrix Box Slim A30 — Thành thép mảnh 13mm (552.21.xxx • Đáy LW−31)"
  }.freeze

  DRAWER_BOT_LABELS = {
    1 => "Đáy âm rãnh 9mm (cách đáy 10mm)",
    2 => "Đáy thụt 13mm chuẩn Ray âm + Khấu hậu 33×15 + Lỗ móc Ø6",
    3 => "Đáy lọt lòng ván 16/18mm (bắt vít ngang / Ray hộp)",
    4 => "Đáy trùm phủ dưới 9mm"
  }.freeze

  # Bang chieu cao chuan Blum LEGRABOX (Catalog KA-150 trang 195–211)
  LEGRABOX_HEIGHTS = {
    1 => { code: "N", side_h: 66.5,  back_h: 39.0,  min_space: 82.0,  label: "N (66.5mm · Hậu 39)" },
    2 => { code: "M", side_h: 90.5,  back_h: 63.0,  min_space: 106.0, label: "M (90.5mm · Hậu 63)" },
    3 => { code: "K", side_h: 128.5, back_h: 101.0, min_space: 144.0, label: "K (128.5mm · Hậu 101)" },
    4 => { code: "C", side_h: 177.0, back_h: 148.0, min_space: 193.0, label: "C (177mm · Hậu 148)" },
    5 => { code: "F", side_h: 241.0, back_h: 212.0, min_space: 257.0, label: "F (241mm · Hậu 212)" }
  }.freeze

  PK_LOAI_LABELS_V50 = {
    1  => "Giá xoong nồi + Bát đĩa (2 tầng)",
    2  => "Xoong nồi + Bát đĩa + Khay thìa dĩa (3 tầng)",
    3  => "Giá dao thớt đa năng",
    4  => "Thùng gạo âm tủ",
    5  => "Thùng rác âm tủ (Đơn/Đôi)",
    6  => "Giá góc liên hoàn / Mâm xoay",
    7  => "Giá bát cố định (Tủ trên)",
    8  => "Giá bát nâng hạ di động (Tủ trên)",
    9  => "Giá gia vị nâng hạ (Tủ trên)",
    10 => "Tủ kho 6 tầng (Tủ đứng)",
    11 => "Khoang Lò nướng / Lò vi sóng (Tủ đứng)",
    12 => "Giá gia vị chai lọ (150–400mm)",
    13 => "Kệ chai lọ tẩy rửa dưới chậu rửa",
    99 => "Phụ kiện tùy chỉnh (Tự tạo)"
  }.freeze

  # Mau dinh vi lo khoan CNC tieu chuan System 32 cho cac he Ray Blum / Hafele & Phu kien
  CNC_HOLE_PRESETS = {
    "ray_bi_450" => {
      "name" => "Ray Bi 3 tầng Häfele 494.02 (450mm)",
      "kind" => "drawer_slide",
      "brand" => "Häfele",
      "slide_type" => 1,
      "side_gap" => 12.7,
      "box_thk" => 18.0,
      "bot_thk" => 9.0,
      "bot_mode" => 1,
      "slide_len" => 450.0,
      "holes" => [
        { "panel" => "both_sides", "y" => 37.0,  "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít đầu ray bi (37)" },
        { "panel" => "both_sides", "y" => 133.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít giữa 1 (+96)" },
        { "panel" => "both_sides", "y" => 229.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít giữa 2 (+192)" },
        { "panel" => "both_sides", "y" => 325.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít sau 1 (+288)" },
        { "panel" => "both_sides", "y" => 421.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít đuôi ray bi (+384)" }
      ]
    },
    "ray_am_blum_450" => {
      "name" => "Blum TANDEM 560H (450mm • 30kg • Khóa T51.1700.04)",
      "kind" => "drawer_slide",
      "brand" => "Blum",
      "slide_type" => 2,
      "side_gap" => 5.0,
      "box_thk" => 16.0,
      "bot_thk" => 9.0,
      "bot_mode" => 2,
      "slide_len" => 450.0,
      "back_notch_w" => 33.0,
      "back_notch_h" => 15.0,
      "back_pin_d" => 6.0,
      "holes" => [
        { "panel" => "both_sides", "y" => 37.0,  "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Blum 560H #1 (37)" },
        { "panel" => "both_sides", "y" => 69.0,  "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Blum 560H #2 (+32)" },
        { "panel" => "both_sides", "y" => 165.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Blum 560H #3 (+128)" },
        { "panel" => "both_sides", "y" => 261.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Blum 560H #4 (+224)" },
        { "panel" => "both_sides", "y" => 293.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Blum 560H #5 (+256)" },
        { "panel" => "both_sides", "y" => 357.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Blum 560H #6 (+320)" },
        { "panel" => "both_sides", "y" => 421.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Blum 560H #7 (+384)" }
      ]
    },
    "ray_am_movento_450" => {
      "name" => "Blum MOVENTO 760H/766H (450mm • 40/70kg • Khóa 4D T51.7601)",
      "kind" => "drawer_slide",
      "brand" => "Blum",
      "slide_type" => 4,
      "side_gap" => 5.0,
      "box_thk" => 16.0,
      "bot_thk" => 9.0,
      "bot_mode" => 2,
      "slide_len" => 450.0,
      "back_notch_w" => 33.0,
      "back_notch_h" => 15.0,
      "back_pin_d" => 6.0,
      "holes" => [
        { "panel" => "both_sides", "y" => 37.0,  "z" => 38.0, "d" => 5.0, "depth" => 12.0, "note" => "MOVENTO 760H #1 (37)" },
        { "panel" => "both_sides", "y" => 69.0,  "z" => 38.0, "d" => 5.0, "depth" => 12.0, "note" => "MOVENTO 760H #2 (+32)" },
        { "panel" => "both_sides", "y" => 165.0, "z" => 38.0, "d" => 5.0, "depth" => 12.0, "note" => "MOVENTO 760H #3 (+128)" },
        { "panel" => "both_sides", "y" => 261.0, "z" => 38.0, "d" => 5.0, "depth" => 12.0, "note" => "MOVENTO 760H #4 (+224)" },
        { "panel" => "both_sides", "y" => 293.0, "z" => 38.0, "d" => 5.0, "depth" => 12.0, "note" => "MOVENTO 760H #5 (+256)" },
        { "panel" => "both_sides", "y" => 357.0, "z" => 38.0, "d" => 5.0, "depth" => 12.0, "note" => "MOVENTO 760H #6 (+320)" },
        { "panel" => "both_sides", "y" => 453.0, "z" => 38.0, "d" => 5.0, "depth" => 12.0, "note" => "MOVENTO 766H #7 (+416)" }
      ]
    },
    "ray_hop_legrabox_450" => {
      "name" => "Blum LEGRABOX 750/753 (Thành mảnh 12.8mm • Đáy LW−35 • Hậu LW−38)",
      "kind" => "drawer_slide",
      "brand" => "Blum",
      "slide_type" => 3,
      "side_gap" => 17.5,
      "box_thk" => 16.0,
      "bot_thk" => 16.0,
      "bot_mode" => 3,
      "slide_len" => 450.0,
      "holes" => [
        { "panel" => "both_sides", "y" => 37.0,  "z" => 33.0, "d" => 5.0,  "depth" => 12.0, "note" => "LEGRABOX 750 #1 (37)" },
        { "panel" => "both_sides", "y" => 69.0,  "z" => 33.0, "d" => 5.0,  "depth" => 12.0, "note" => "LEGRABOX 750 #2 (+32)" },
        { "panel" => "both_sides", "y" => 261.0, "z" => 33.0, "d" => 5.0,  "depth" => 12.0, "note" => "LEGRABOX 750 #3 (+224)" },
        { "panel" => "both_sides", "y" => 293.0, "z" => 33.0, "d" => 5.0,  "depth" => 12.0, "note" => "LEGRABOX 753 #4 (+256)" },
        { "panel" => "both_sides", "y" => 357.0, "z" => 33.0, "d" => 5.0,  "depth" => 12.0, "note" => "LEGRABOX 750 #5 (+320)" },
        { "panel" => "both_sides", "y" => 453.0, "z" => 33.0, "d" => 5.0,  "depth" => 12.0, "note" => "LEGRABOX 753 #6 (+416)" },
        { "panel" => "door_back",  "y" => 32.0,  "z" => 45.5, "d" => 10.0, "depth" => 12.0, "note" => "Bas ZSF.35A2 (14+FA)" }
      ]
    },
    "ray_hop_tandembox" => {
      "name" => "Blum TANDEMBOX Antaro (450mm • Đáy LW−75 • Hậu LW−87)",
      "kind" => "drawer_slide",
      "brand" => "Blum",
      "slide_type" => 5,
      "side_gap" => 37.5,
      "box_thk" => 16.0,
      "bot_thk" => 16.0,
      "bot_mode" => 3,
      "slide_len" => 450.0,
      "holes" => [
        { "panel" => "both_sides", "y" => 37.0,  "z" => 33.0, "d" => 5.0,  "depth" => 12.0, "note" => "TANDEMBOX #1 (37)" },
        { "panel" => "both_sides", "y" => 69.0,  "z" => 33.0, "d" => 5.0,  "depth" => 12.0, "note" => "TANDEMBOX #2 (+32)" },
        { "panel" => "both_sides", "y" => 165.0, "z" => 33.0, "d" => 5.0,  "depth" => 12.0, "note" => "TANDEMBOX #3 (+128)" },
        { "panel" => "both_sides", "y" => 261.0, "z" => 33.0, "d" => 5.0,  "depth" => 12.0, "note" => "TANDEMBOX #4 (+224)" },
        { "panel" => "both_sides", "y" => 357.0, "z" => 33.0, "d" => 5.0,  "depth" => 12.0, "note" => "TANDEMBOX #5 (+320)" },
        { "panel" => "door_back",  "y" => 32.0,  "z" => 47.5, "d" => 10.0, "depth" => 12.0, "note" => "Bas bắt mặt cánh ZSF" }
      ]
    },
    "ray_am_hafele_um" => {
      "name" => "Häfele Matrix Runner UM A/S (450mm • 433.09.504 • 40kg)",
      "kind" => "drawer_slide",
      "brand" => "Häfele",
      "slide_type" => 6,
      "side_gap" => 5.0,
      "box_thk" => 16.0,
      "bot_thk" => 9.0,
      "bot_mode" => 2,
      "slide_len" => 450.0,
      "back_notch_w" => 33.0,
      "back_notch_h" => 15.0,
      "back_pin_d" => 6.0,
      "holes" => [
        { "panel" => "both_sides", "y" => 37.0,  "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Häfele UM #1 (37)" },
        { "panel" => "both_sides", "y" => 69.0,  "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Häfele UM #2 (+32)" },
        { "panel" => "both_sides", "y" => 165.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Häfele UM #3 (+128)" },
        { "panel" => "both_sides", "y" => 261.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Häfele UM #4 (+224)" },
        { "panel" => "both_sides", "y" => 325.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Häfele UM #5 (+288)" }
      ]
    },
    "ray_hop_hafele_slim" => {
      "name" => "Häfele Matrix Box Slim A30 (Thành 13mm • Đáy LW−31 • Hậu LW−42)",
      "kind" => "drawer_slide",
      "brand" => "Häfele",
      "slide_type" => 7,
      "side_gap" => 15.5,
      "box_thk" => 16.0,
      "bot_thk" => 16.0,
      "bot_mode" => 3,
      "slide_len" => 450.0,
      "holes" => [
        { "panel" => "both_sides", "y" => 37.0,  "z" => 36.5, "d" => 5.0,  "depth" => 12.0, "note" => "Matrix Slim #1 (37)" },
        { "panel" => "both_sides", "y" => 69.0,  "z" => 36.5, "d" => 5.0,  "depth" => 12.0, "note" => "Matrix Slim #2 (+32)" },
        { "panel" => "both_sides", "y" => 165.0, "z" => 36.5, "d" => 5.0,  "depth" => 12.0, "note" => "Matrix Slim #3 (+128)" },
        { "panel" => "both_sides", "y" => 261.0, "z" => 36.5, "d" => 5.0,  "depth" => 12.0, "note" => "Matrix Slim #4 (+224)" },
        { "panel" => "both_sides", "y" => 325.0, "z" => 36.5, "d" => 5.0,  "depth" => 12.0, "note" => "Matrix Slim #5 (+288)" },
        { "panel" => "door_back",  "y" => 32.0,  "z" => 58.0, "d" => 10.0, "depth" => 12.5, "note" => "Bas cánh Matrix Slim" }
      ]
    },
    "pk_gia_dao_thot" => {
      "name" => "Giá dao thớt / Gia vị (Ray âm giảm chấn)",
      "kind" => "accessory",
      "brand" => "Eurogold",
      "sys" => "base",
      "tiers" => 2,
      "w_min" => 200.0, "w_max" => 450.0, "depth" => 475.0, "height" => 480.0,
      "mount" => "pull_door",
      "holes" => [
        { "panel" => "both_sides", "y" => 37.0,  "z" => 45.0,  "d" => 5.0, "depth" => 12.0, "note" => "Ray dưới trước" },
        { "panel" => "both_sides", "y" => 261.0, "z" => 45.0,  "d" => 5.0, "depth" => 12.0, "note" => "Ray dưới giữa" },
        { "panel" => "both_sides", "y" => 421.0, "z" => 45.0,  "d" => 5.0, "depth" => 12.0, "note" => "Ray dưới sau" },
        { "panel" => "both_sides", "y" => 37.0,  "z" => 365.0, "d" => 5.0, "depth" => 12.0, "note" => "Ray dẫn hướng trên" },
        { "panel" => "door_back",  "y" => 40.0,  "z" => 110.0, "d" => 4.0, "depth" => 11.0, "note" => "Bas bắt cánh dưới" },
        { "panel" => "door_back",  "y" => 40.0,  "z" => 410.0, "d" => 4.0, "depth" => 11.0, "note" => "Bas bắt cánh trên" }
      ]
    },
    "pk_gia_xoong_noi" => {
      "name" => "Giá xoong nồi + Bát đĩa 2 tầng (Ray âm)",
      "kind" => "accessory",
      "brand" => "Eurogold",
      "sys" => "base",
      "tiers" => 2,
      "w_min" => 600.0, "w_max" => 900.0, "depth" => 475.0, "height" => 180.0,
      "mount" => "pull_door",
      "holes" => [
        { "panel" => "both_sides", "y" => 37.0,  "z" => 42.0,  "d" => 5.0, "depth" => 12.0, "note" => "Ray tầng 1 trước" },
        { "panel" => "both_sides", "y" => 261.0, "z" => 42.0,  "d" => 5.0, "depth" => 12.0, "note" => "Ray tầng 1 giữa" },
        { "panel" => "both_sides", "y" => 421.0, "z" => 42.0,  "d" => 5.0, "depth" => 12.0, "note" => "Ray tầng 1 sau" },
        { "panel" => "both_sides", "y" => 37.0,  "z" => 372.0, "d" => 5.0, "depth" => 12.0, "note" => "Ray tầng 2 trước" },
        { "panel" => "both_sides", "y" => 261.0, "z" => 372.0, "d" => 5.0, "depth" => 12.0, "note" => "Ray tầng 2 giữa" },
        { "panel" => "both_sides", "y" => 421.0, "z" => 372.0, "d" => 5.0, "depth" => 12.0, "note" => "Ray tầng 2 sau" }
      ]
    },
    "pk_gia_bat_nang_ha" => {
      "name" => "Giá bát nâng hạ tủ trên (Chuẩn 700/800/900)",
      "kind" => "accessory",
      "brand" => "Eurogold",
      "sys" => "wall",
      "tiers" => 2,
      "w_min" => 600.0, "w_max" => 900.0, "depth" => 280.0, "height" => 560.0,
      "mount" => "hinged_or_lift",
      "holes" => [
        { "panel" => "both_sides", "y" => 65.0,  "z" => 140.0, "d" => 5.0, "depth" => 12.0, "note" => "Hộp trợ lực dưới trước" },
        { "panel" => "both_sides", "y" => 225.0, "z" => 140.0, "d" => 5.0, "depth" => 12.0, "note" => "Hộp trợ lực dưới sau" },
        { "panel" => "both_sides", "y" => 65.0,  "z" => 420.0, "d" => 5.0, "depth" => 12.0, "note" => "Hộp trợ lực trên trước" },
        { "panel" => "both_sides", "y" => 225.0, "z" => 420.0, "d" => 5.0, "depth" => 12.0, "note" => "Hộp trợ lực trên sau" }
      ]
    },
    "pk_thung_rac_day" => {
      "name" => "Thùng rác / Thùng gạo âm tủ (Bắt đáy)",
      "kind" => "accessory",
      "brand" => "Eurogold",
      "sys" => "base",
      "tiers" => 1,
      "w_min" => 300.0, "w_max" => 450.0, "depth" => 460.0, "height" => 420.0,
      "mount" => "pull_door",
      "holes" => [
        { "panel" => "bottom", "y" => 55.0,  "x_off" => 45.0, "d" => 4.0, "depth" => 12.0, "note" => "Vít ray đáy trước trái/phải" },
        { "panel" => "bottom", "y" => 395.0, "x_off" => 45.0, "d" => 4.0, "depth" => 12.0, "note" => "Vít ray đáy sau trái/phải" }
      ]
    }
  }.freeze

  def blum_drawer_slide?(spec_or_type)
    st = spec_or_type.is_a?(Hash) ? spec_or_type[:slide_type].to_i : spec_or_type.to_i
    BLUM_SLIDE_TYPES.include?(st)
  end

  def resolve_legrabox_profile(cfg, h_box)
    sel = cfg["n41_nk_legrabox_h"].to_i
    return LEGRABOX_HEIGHTS[sel] if LEGRABOX_HEIGHTS.key?(sel)
    if h_box >= 230.0
      LEGRABOX_HEIGHTS[5] # F = 241mm
    elsif h_box >= 165.0
      LEGRABOX_HEIGHTS[4] # C = 177mm
    elsif h_box >= 120.0
      LEGRABOX_HEIGHTS[3] # K = 128.5mm
    elsif h_box >= 84.0
      LEGRABOX_HEIGHTS[2] # M = 90.5mm
    else
      LEGRABOX_HEIGHTS[1] # N = 66.5mm
    end
  end

  # ---------------- 1. QUAN LY THU VIEN PHU KIEN & RAY TUY CHINH ----------------
  def custom_hw_store_path
    File.join(plugin_dir, "custom_hardware_lib.json")
  end

  def load_custom_hardware_library
    raw = nil
    begin
      p = custom_hw_store_path
      raw = File.read(p, encoding: "UTF-8") if File.exist?(p)
    rescue
      raw = nil
    end
    if (raw.nil? || raw.strip.empty?) && defined?(Sketchup) && Sketchup.respond_to?(:read_default)
      raw = Sketchup.read_default(PREF_HW_SEC, "library_json", "").to_s
    end
    arr = JSON.parse(raw.to_s) rescue []
    arr = [] unless arr.is_a?(Array)
    arr
  end

  def save_custom_hardware_library(list)
    clean = (list.is_a?(Array) ? list : []).map { |item| sanitize_custom_hw_item(item) }.compact
    json_str = JSON.pretty_generate(clean)
    begin
      File.write(custom_hw_store_path, json_str, encoding: "UTF-8")
    rescue
    end
    if defined?(Sketchup) && Sketchup.respond_to?(:write_default)
      begin
        Sketchup.write_default(PREF_HW_SEC, "library_json", JSON.generate(clean))
      rescue
      end
    end
    clean
  end

  def sanitize_custom_hw_item(raw)
    return nil unless raw.is_a?(Hash)
    name = raw["name"].to_s.strip
    return nil if name.empty?
    id = raw["id"].to_s.strip
    id = "chw_#{Time.now.to_i}_#{rand(1000..9999)}" if id.empty?
    kind = %w[accessory drawer_slide].include?(raw["kind"].to_s) ? raw["kind"].to_s : "accessory"
    holes = (raw["holes"].is_a?(Array) ? raw["holes"] : []).map do |h|
      next unless h.is_a?(Hash)
      pnl = %w[both_sides left right bottom top door_back].include?(h["panel"].to_s) ? h["panel"].to_s : "both_sides"
      {
        "panel" => pnl,
        "y"     => [h["y"].to_f, 0.0].max.round(1),
        "z"     => [h["z"].to_f, 0.0].max.round(1),
        "x_off" => [h["x_off"].to_f, 0.0].max.round(1),
        "d"     => [[h["d"].to_f, 2.0].max, 35.0].min.round(1),
        "depth" => [[h["depth"].to_f, 3.0].max, 30.0].min.round(1),
        "note"  => h["note"].to_s.strip[0, 60]
      }
    end.compact

    {
      "id"           => id,
      "name"         => name[0, 80],
      "kind"         => kind,
      "brand"        => (raw["brand"].to_s.strip.empty? ? "Tùy chỉnh NB" : raw["brand"].to_s.strip[0, 40]),
      "sys"          => %w[base wall tall all].include?(raw["sys"].to_s) ? raw["sys"].to_s : "base",
      "tiers"        => [[raw["tiers"].to_i, 1].max, 6].min,
      "w_min"        => [raw["w_min"].to_f, 150.0].max,
      "w_max"        => [raw["w_max"].to_f, 1200.0].min,
      "depth"        => [[raw["depth"].to_f, 180.0].max, 650.0].min,
      "height"       => [[raw["height"].to_f, 60.0].max, 1800.0].min,
      "slide_type"   => [[raw["slide_type"].to_i, 1].max, 7].min,
      "side_gap"     => [[raw["side_gap"].to_f, 0.0].max, 60.0].min.round(1),
      "box_thk"      => [[raw["box_thk"].to_f, 12.0].max, 22.0].min.round(1),
      "bot_thk"      => [[raw["bot_thk"].to_f, 5.0].max, 18.0].min.round(1),
      "bot_mode"     => [[raw["bot_mode"].to_i, 1].max, 4].min,
      "slide_len"    => [[raw["slide_len"].to_f, 250.0].max, 650.0].min.round(0),
      "back_notch_w" => [raw["back_notch_w"].to_f, 0.0].max.round(1),
      "back_notch_h" => [raw["back_notch_h"].to_f, 0.0].max.round(1),
      "holes"        => holes
    }
  end

  def upsert_custom_hardware_item(item_hash)
    item = sanitize_custom_hw_item(item_hash)
    return { "ok" => false, "message" => "Tên phụ kiện không được để trống!" } unless item
    lib = load_custom_hardware_library
    idx = lib.index { |x| x["id"] == item["id"] }
    if idx
      lib[idx] = item
    else
      lib << item
    end
    saved = save_custom_hardware_library(lib)
    { "ok" => true, "item" => item, "library" => saved }
  end

  def delete_custom_hardware_item(item_id)
    lib = load_custom_hardware_library.reject { |x| x["id"].to_s == item_id.to_s }
    saved = save_custom_hardware_library(lib)
    { "ok" => true, "library" => saved }
  end

  def find_custom_hardware(item_id)
    return nil if item_id.to_s.strip.empty?
    load_custom_hardware_library.find { |x| x["id"].to_s == item_id.to_s }
  end

  def resolve_custom_hw_for_cabinet(cfg)
    raw_json = cfg["n36_pk_custom_json"].to_s.strip
    if !raw_json.empty? && raw_json != "{}"
      parsed = JSON.parse(raw_json) rescue nil
      return parsed if parsed.is_a?(Hash) && !parsed["name"].to_s.strip.empty?
    end
    cid = cfg["n35_pk_custom_id"].to_s.strip
    return find_custom_hardware(cid) unless cid.empty?
    nil
  end

  # ---------------- 2. TINH TOAN THONG SO KET CAU NGAN KEO & MA PHU KIEN BLUM / HAFELE ----------------
  def resolve_drawer_slide_spec(cfg, sauthung, day_van, custom_hw = nil)
    slide_type   = cfg["n30_nk_ray_loai"].to_i
    slide_type   = 1 unless (1..7).include?(slide_type)
    side_gap_in  = cfg["n31_nk_khe_ray"].to_f
    bot_mode_in  = cfg["n32_nk_ket_cau_day"].to_i
    slide_len_in = cfg["n33_nk_dai_ray"].to_f
    box_thk_in   = cfg["n34_nk_day_thanh"].to_f
    tipon_on     = (cfg["n39_nk_blum_tipon"].to_i == 1)
    stab_mode    = cfg["n40_nk_blum_stab"].to_i # 0=Auto (Movento >=600mm), 1=Force ON, 2=OFF

    if custom_hw && custom_hw["kind"] == "drawer_slide"
      slide_type   = custom_hw["slide_type"].to_i if (1..7).include?(custom_hw["slide_type"].to_i)
      side_gap_in  = custom_hw["side_gap"].to_f if custom_hw["side_gap"].to_f > 0
      bot_mode_in  = custom_hw["bot_mode"].to_i if (1..4).include?(custom_hw["bot_mode"].to_i)
      slide_len_in = custom_hw["slide_len"].to_f if custom_hw["slide_len"].to_f > 0
      box_thk_in   = custom_hw["box_thk"].to_f if custom_hw["box_thk"].to_f > 0
    end

    is_concealed = [2, 4, 6].include?(slide_type) # Blum TANDEM, Blum MOVENTO, Hafele Matrix UM
    is_metal_box = [3, 5, 7].include?(slide_type) # Blum LEGRABOX, Blum TANDEMBOX, Hafele Matrix Slim
    is_blum      = BLUM_SLIDE_TYPES.include?(slide_type)

    family = case slide_type
             when 2 then :tandem
             when 3 then :legrabox
             when 4 then :movento
             when 5 then :tandembox
             when 6 then :hafele_um
             when 7 then :hafele_slim
             else        :ball
             end

    box_thk = if box_thk_in >= 12.0
                box_thk_in
              elsif is_concealed || is_metal_box
                16.0
              else
                day_van
              end

    # Chuan hoa khe hong (per side) theo catalog chinh hang Blum & Hafele:
    # - Blum TANDEM 560H (16mm): SKW = LW - 42 -> SKB = LW - 10 -> 5.0mm/ben (560F 19mm: SKW = LW - 49 -> 5.5mm/ben)
    # - Blum MOVENTO 760H/766H (16mm): SKW = LW - 42 -> SKB = LW - 10 -> 5.0mm/ben
    # - Blum LEGRABOX 750/753: Day = LW - 35, Hau = LW - 38, Thanh thep 12.8mm
    # - Blum TANDEMBOX Antaro: Day = LW - 75, Hau = LW - 87
    # - Hafele Matrix UM (16mm): SKW = LW - 42 -> 5.0mm/ben
    # - Hafele Matrix Box Slim: Day = LW - 31, Hau = LW - 42, Thanh thep 13.0mm
    side_gap = if side_gap_in > 0.1
                 side_gap_in
               else
                 case family
                 when :tandem      then (box_thk >= 17.5 ? 5.5 : 5.0)
                 when :movento     then 5.0
                 when :hafele_um   then (box_thk >= 17.5 ? 5.5 : 5.0)
                 when :legrabox    then 17.5
                 when :tandembox   then 37.5
                 when :hafele_slim then 15.5
                 else                   12.7
                 end
               end

    bot_mode = if (1..4).include?(bot_mode_in) && bot_mode_in > 0
                 bot_mode_in
               elsif is_concealed
                 2
               elsif is_metal_box
                 3
               else
                 1
               end

    bot_thk    = (bot_mode == 3) ? (is_metal_box ? 16.0 : day_van) : 9.0
    bot_recess = (bot_mode == 2 || is_concealed) ? 13.0 : (bot_mode == 1 ? 10.0 : 0.0)

    # Chieu dai danh dinh NL theo chieu sau thung (LT min = NL + 3 cho Blum, NL + 18 cho Hafele UM)
    lt_margin = (family == :hafele_um) ? 20.0 : 10.0
    avail_nl  = [sauthung - day_van - lt_margin, 250.0].max
    std_lens  = case family
                when :legrabox then [270.0, 300.0, 350.0, 400.0, 450.0, 500.0, 550.0, 600.0, 650.0]
                when :movento  then [250.0, 270.0, 300.0, 350.0, 400.0, 450.0, 500.0, 550.0, 600.0]
                else                [250.0, 300.0, 350.0, 400.0, 450.0, 500.0, 550.0, 600.0]
                end
    slide_len = if slide_len_in >= 250.0
                  [slide_len_in, avail_nl + 15.0].min
                else
                  std_lens.select { |l| l <= avail_nl + 2.0 }.last || std_lens.first
                end

    # Chieu dai hop ngan keo SKL = NL - 10mm (Blum TANDEM / MOVENTO / LEGRABOX / Hafele UM & Slim!)
    d_box = [slide_len - 10.0, [sauthung - day_van - 25.0, 180.0].max].min
    nl_i  = slide_len.round

    # Ma hang chinh thuc theo catalog Blum KA-150 & Hafele
    runner_code, lock_code, load_kg, metal_side_thk, bot_w_deduct, back_w_deduct =
      case family
      when :tandem
        rc = (box_thk >= 17.5) ? "560F#{nl_i}0B" : "560H#{nl_i}0B"
        [rc, "T51.1700.04", "30 kg", 0.0, 2.0 * (side_gap + box_thk), 2.0 * (side_gap + box_thk)]
      when :movento
        rc = (nl_i >= 500 && cfg["lenx"].to_f >= 900.0) ? "766H#{nl_i}0S" : "760H#{nl_i}0S"
        ld = rc.start_with?("766H") ? "70 kg" : "40 kg"
        [rc, "T51.7601", ld, 0.0, 2.0 * (side_gap + box_thk), 2.0 * (side_gap + box_thk)]
      when :legrabox
        rc = (nl_i >= 500 && cfg["lenx"].to_f >= 900.0) ? "753.#{nl_i}1S" : "750.#{nl_i}1S"
        ld = rc.start_with?("753.") ? "70 kg" : "40 kg"
        [rc, "ZSF.35A2 + ZB7", ld, 12.8, 35.0, 38.0]
      when :tandembox
        ["578.#{nl_i}1M", "ZSF.35A2 + Z30B", "30/65 kg", 16.0, 75.0, 87.0]
      when :hafele_um
        hm_map = { 300 => "433.09.501", 350 => "433.09.502", 400 => "433.09.503", 450 => "433.09.504", 500 => "433.09.505", 550 => "433.09.506", 600 => "433.09.507" }
        [hm_map[nl_i] || "433.09.504", "Khóa cam 3D Häfele", "40 kg", 0.0, 2.0 * (side_gap + box_thk), 2.0 * (side_gap + box_thk)]
      when :hafele_slim
        ["552.21.#{nl_i}", "Bas Matrix Box Slim", "30/40 kg", 13.0, 31.0, 42.0]
      else
        ["494.02.#{nl_i}", "Bắt vít hông", "35 kg", 0.0, 2.0 * (side_gap + box_thk), 2.0 * (side_gap + box_thk)]
      end

    # Toa do lo khoan CNC tren 2 tam Hoi tu theo dung catalog System 32
    custom_holes = (custom_hw && custom_hw["kind"] == "drawer_slide" && custom_hw["holes"].is_a?(Array) && !custom_hw["holes"].empty?) ? custom_hw["holes"] : nil
    holes_tmpl = if custom_holes
                   custom_holes
                 else
                   base_key = case family
                              when :tandem      then "ray_am_blum_450"
                              when :movento     then "ray_am_movento_450"
                              when :legrabox    then "ray_hop_legrabox_450"
                              when :tandembox   then "ray_hop_tandembox"
                              when :hafele_um   then "ray_am_hafele_um"
                              when :hafele_slim then "ray_hop_hafele_slim"
                              else                   "ray_bi_450"
                              end
                   CNC_HOLE_PRESETS[base_key]["holes"].select { |h| h["panel"] != "both_sides" || h["y"].to_f <= slide_len - 12.0 }
                 end

    {
      slide_type:     slide_type,
      family:         family,
      is_blum:        is_blum,
      is_concealed:   is_concealed,
      is_metal_box:   is_metal_box,
      brand:          is_blum ? "Blum" : "Häfele",
      slide_label:    (custom_hw && custom_hw["kind"] == "drawer_slide") ? custom_hw["name"] : (DRAWER_SLIDE_LABELS[slide_type] || "Ray bi"),
      runner_code:    runner_code,
      lock_code:      lock_code,
      load_kg:        load_kg,
      side_gap:       side_gap,
      box_thk:        box_thk,
      bot_thk:        bot_thk,
      bot_mode:       bot_mode,
      bot_recess:     bot_recess,
      slide_len:      slide_len,
      d_box:          d_box,
      metal_side_thk: metal_side_thk,
      bot_w_deduct:   bot_w_deduct,
      back_w_deduct:  back_w_deduct,
      back_notch_w:   is_concealed ? 33.0 : 0.0,
      back_notch_h:   is_concealed ? 15.0 : 0.0,
      back_pin_d:     is_concealed ? 6.0 : 0.0,
      back_pin_z:     is_concealed ? 11.0 : 0.0,
      back_pin_x:     is_concealed ? 7.0 : 0.0,
      tipon_on:       is_blum && tipon_on,
      stab_mode:      stab_mode,
      legrabox_h_opt: cfg["n41_nk_legrabox_h"].to_i,
      holes:          holes_tmpl
    }
  end

  # ---------------- 3. HELPERS VE 3D PHU KIEN DAY HOP BLUM (TANDEM / MOVENTO / LEGRABOX) ----------------
  def add_blum_locking_device_3d(ents, name, tag, mat_cam, mat_steel, x_corner, y_front_in, z_bot_under, side_sym, is_movento = false)
    grp = ents.add_group
    grp.name  = name
    grp.layer = tag
    ge = grp.entities

    if is_movento
      # Blum MOVENTO 4D Locking Device T51.7601 (mau cam Blum, rong 34 x dai 56 x cao 13mm)
      bw = 34.0; bd = 56.0
      x0 = (side_sym == :left) ? x_corner : (x_corner - bw)
      # De bat vit vao mat duoi day hop
      add_box(ge, "De_Khoa_T51_7601", tag, mat_cam, x0, y_front_in + 2.0, z_bot_under - 3.5, bw, bd, 3.5)
      # Can bop nha khoa mau cam (nghieng vao trong de tay de bop)
      lx = (side_sym == :left) ? (x0 + 8.0) : (x0 + 4.0)
      add_box(ge, "Can_Bop_Cam_4D", tag, mat_cam, lx, y_front_in + 4.0, z_bot_under - 12.5, 22.0, 42.0, 9.0)
      # Banh xe chinh ngang +-1.5mm (4D adjustment dial) & thanh truot chinh cao +3mm
      wx = (side_sym == :left) ? (x0 + 24.0) : (x0 + 2.0)
      add_box(ge, "BanhXe_ChinhNgang_4D", tag, mat_steel, wx, y_front_in + 10.0, z_bot_under - 11.5, 8.0, 14.0, 8.0)
      # Cum chinh sau 298.7600 gan sat thanh truoc
      add_box(ge, "Chinh_Sau_298_7600", tag, mat_cam, x0 + 4.0, y_front_in + 46.0, z_bot_under - 10.0, bw - 8.0, 10.0, 6.5)
    else
      # Blum TANDEM Locking Device T51.1700.04 (mau cam Blum, rong 28 x dai 46 x cao 12mm)
      bw = 28.0; bd = 46.0
      x0 = (side_sym == :left) ? x_corner : (x_corner - bw)
      add_box(ge, "De_Khoa_T51_1700", tag, mat_cam, x0, y_front_in + 2.0, z_bot_under - 3.0, bw, bd, 3.0)
      lx = (side_sym == :left) ? (x0 + 6.0) : (x0 + 4.0)
      add_box(ge, "Can_Bop_Cam", tag, mat_cam, lx, y_front_in + 4.0, z_bot_under - 11.5, 18.0, 34.0, 8.5)
      cx = (side_sym == :left) ? (x0 + 2.0) : (x0 + bw - 8.0)
      add_box(ge, "Chot_Nang_Cao_3mm", tag, mat_steel, cx, y_front_in + 12.0, z_bot_under - 10.5, 6.0, 12.0, 7.5)
    end
    grp
  end

  def add_blum_concealed_runner_3d(ents, name, tag, mat_steel, mat_orion, mat_cam, x_side_wall, yf, z_box, slide_len, d_box, side_sym, is_movento = false)
    grp = ents.add_group
    grp.name  = name
    grp.layer = tag
    ge = grp.entities

    flange_h = is_movento ? 38.0 : 34.0
    track_w  = is_movento ? 23.0 : 21.0
    track_h  = is_movento ? 13.0 : 12.0
    z_rail0  = z_box - 12.0

    # 1. Ban ma thep bat vao thanh hoi tu (System 32)
    fx = (side_sym == :left) ? (x_side_wall + 0.4) : (x_side_wall - 3.4)
    add_box(ge, "Thanh_Bat_Hoi", tag, mat_steel, fx, yf + 6.0, z_rail0, 3.0, slide_len, flange_h)

    # 2. Ray truot ngang am duoi day hop ngan keo (profile chu L)
    tx = (side_sym == :left) ? (x_side_wall + 3.0) : (x_side_wall - 3.0 - track_w)
    add_box(ge, "Ray_Truot_Day", tag, mat_steel, tx, yf + 8.0, z_box - 1.5, track_w, [slide_len - 10.0, 160.0].max, track_h)

    # 3. Xi-lanh giam chan BLUMOTION / BLUMOTION S nam doc than ray
    dx = (side_sym == :left) ? (x_side_wall + 6.0) : (x_side_wall - 14.0)
    damper_l = is_movento ? 115.0 : 95.0
    add_box(ge, is_movento ? "GiamChan_BLUMOTION_S" : "GiamChan_BLUMOTION", tag, mat_orion, dx, yf + 48.0, z_rail0 + 6.0, 8.0, damper_l, 11.0)

    # 4. Chot moc dinh vi hau O6mm (an khop lo khoan tren Thanh_Sau)
    hx = (side_sym == :left) ? (x_side_wall + 14.0) : (x_side_wall - 20.0)
    add_box(ge, "Chot_Moc_Hau_O6", tag, mat_steel, hx, yf + d_box - 18.0, z_box + 4.0, 6.0, 12.0, 14.0)

    # 5. Rieng MOVENTO: Bo chinh nghieng duoi ray (+5mm) mau cam/orion
    if is_movento
      add_box(ge, "Chinh_Nghieng_Movento", tag, mat_cam, tx + 2.0, yf + [slide_len - 46.0, 120.0].max, z_box + 2.0, track_w - 4.0, 28.0, 10.0)
    end
    grp
  end

  def add_blum_side_stabiliser_3d(ents, name, tag, mat_orion, mat_steel, x_in_l, x_in_r, yf, z_bot_under, d_box, w_lot)
    w_span = x_in_r - x_in_l
    return nil if w_span < 260.0
    grp = ents.add_group
    grp.name  = name
    grp.layer = tag
    ge = grp.entities

    # Thanh rang dan huong trai/phai gan duoi day hop (Blum ZS7M)
    rack_l = [d_box - 80.0, 160.0].max
    add_box(ge, "ThanhRang_OnDinh_T", tag, mat_orion, x_in_l + 6.0,  yf + 58.0, z_bot_under - 11.0, 12.0, rack_l, 10.0)
    add_box(ge, "ThanhRang_OnDinh_P", tag, mat_orion, x_in_r - 18.0, yf + 58.0, z_bot_under - 11.0, 12.0, rack_l, 10.0)
    # 2 hop banh rang ket noi truc (duoi day hop, gan phia sau)
    y_shaft = yf + [d_box - 65.0, 140.0].max
    add_box(ge, "BanhRang_OnDinh_T", tag, mat_orion, x_in_l + 18.0, y_shaft - 12.0, z_bot_under - 12.0, 28.0, 26.0, 11.0)
    add_box(ge, "BanhRang_OnDinh_P", tag, mat_orion, x_in_r - 46.0, y_shaft - 12.0, z_bot_under - 12.0, 28.0, 26.0, 11.0)
    # Truc dong bo ngang cat theo cong thuc Blum: LW - 315mm (hoac khit giua 2 hop banh rang)
    shaft_l = [x_in_r - x_in_l - 92.0, 80.0].max
    add_box(ge, "Truc_DongBo_ZS7M", tag, mat_steel, x_in_l + 46.0, y_shaft - 4.0, z_bot_under - 10.0, shaft_l, 8.0, 8.0)
    grp
  end

  def add_blum_tipon_unit_3d(ents, name, tag, mat_orion, mat_cam, mat_steel, x_in_l, x_in_r, yf, z_bot_under)
    w_span = x_in_r - x_in_l
    return nil if w_span < 160.0
    grp = ents.add_group
    grp.name  = name
    grp.layer = tag
    ge = grp.entities

    # 2 cum nha nhan TIP-ON BLUMOTION (T60L7xx0) gan sat duoi day hop phia truoc
    add_box(ge, "Cum_TIPON_Trai", tag, mat_orion, x_in_l + 4.0,  yf + 68.0, z_bot_under - 13.0, 24.0, 88.0, 12.0)
    add_box(ge, "Cum_TIPON_Phai", tag, mat_orion, x_in_r - 28.0, yf + 68.0, z_bot_under - 13.0, 24.0, 88.0, 12.0)
    add_box(ge, "Chot_Kich_TIPON_T", tag, mat_cam, x_in_l + 10.0, yf + 54.0, z_bot_under - 11.0, 12.0, 14.0, 9.0)
    add_box(ge, "Chot_Kich_TIPON_P", tag, mat_cam, x_in_r - 22.0, yf + 54.0, z_bot_under - 11.0, 12.0, 14.0, 9.0)
    # Thanh dong bo TIP-ON T60.1125W noi giua 2 cum nha nhan
    rod_l = [w_span - 56.0, 60.0].max
    add_box(ge, "Truc_DongBo_TIPON", tag, mat_steel, x_in_l + 28.0, yf + 104.0, z_bot_under - 10.0, rod_l, 8.0, 8.0)
    grp
  end

  # ---------------- 4. DUNG 3D HOP NGAN KEO & PHU KIEN DAY HOP (BLUM / HAFELE) + LO CNC ----------------
  def add_drawer_box_v50_3d(parent_ents, name, tag_nk, tag_cnc, mats, x_lot0, y_front, z_tier, w_lot, h_box, spec, pull_mm = 0.0, show_cnc = true, y0_thung = 20.0)
    return nil if w_lot < 100.0 || h_box < 45.0
    st      = spec[:slide_type]
    fam     = spec[:family] || (st == 3 ? :legrabox : (st == 2 ? :tandem : :ball))
    gap     = spec[:side_gap]
    dv      = spec[:box_thk]
    d_bot   = spec[:bot_thk]
    d_box   = spec[:d_box]
    recess  = spec[:bot_recess]
    yf      = y_front - pull_mm
    z_box   = z_tier + (spec[:is_concealed] ? 24.0 : 16.0)

    grp = parent_ents.add_group
    grp.name  = name
    grp.layer = tag_nk
    ents = grp.entities

    mat_box   = mats[:keo] || mats[:thung]
    mat_rail  = mats[:blum_steel] || mats[:pk_inox]
    mat_metal = mats[:blum_orion] || mats[:pk_nhom] || mats[:pk_inox]
    mat_cam   = mats[:blum_cam]   || mats[:cup_cnc] || mat_rail
    mat_cnc   = mats[:cup_cnc]

    if fam == :legrabox
      # === BLUM LEGRABOX 750/753 (THANH THEP SIEU MANH 12.8mm • DAY LW-35 • HAU LW-38) ===
      lg_prof = LEGRABOX_HEIGHTS[spec[:legrabox_h_opt].to_i] ||
                (h_box >= 230.0 ? LEGRABOX_HEIGHTS[5] : (h_box >= 165.0 ? LEGRABOX_HEIGHTS[4] : (h_box >= 120.0 ? LEGRABOX_HEIGHTS[3] : (h_box >= 84.0 ? LEGRABOX_HEIGHTS[2] : LEGRABOX_HEIGHTS[1]))))
      side_h  = [lg_prof[:side_h], [h_box + 8.0, 66.5].max].min
      back_h  = [lg_prof[:back_h], [side_h - 24.0, 39.0].max].min
      w_bot   = [w_lot - 35.0, 60.0].max
      w_bk    = [w_lot - 38.0, 56.0].max
      x_bot   = x_lot0 + (w_lot - w_bot) * 0.5
      x_bk    = x_lot0 + (w_lot - w_bk) * 0.5
      sthk    = 12.8
      # 2 thanh thep hop sieu manh 12.8mm (Blum 770N/M/K/C/F Orion Grey)
      add_box(ents, "ThanhKimLoai_Trai", tag_nk, mat_metal, x_lot0 + 7.2, yf, z_box, sthk, d_box, side_h)
      add_box(ents, "ThanhKimLoai_Phai", tag_nk, mat_metal, x_lot0 + w_lot - 7.2 - sthk, yf, z_box, sthk, d_box, side_h)
      # Day go 16mm (LW - 35 x NL - 10) & Thanh hau go 16mm (LW - 38 x H_back)
      add_box(ents, "Day_NK_RayHop",     tag_nk, mat_box, x_bot, yf + 2.0, z_box + 4.0, w_bot, d_box, d_bot)
      add_box(ents, "Thanh_Sau_RayHop",  tag_nk, mat_box, x_bk,  yf + d_box - dv, z_box + 4.0 + d_bot, w_bk, dv, back_h)
      # Bas bat mat canh Blum ZSF.35A2 (Trai & Phai)
      add_box(ents, "Bas_MatCanh_ZSF_T", tag_nk, mat_rail, x_lot0 + 8.0, yf - 2.0, z_box + 12.0, 11.0, 16.0, [side_h - 22.0, 44.0].min)
      add_box(ents, "Bas_MatCanh_ZSF_P", tag_nk, mat_rail, x_lot0 + w_lot - 19.0, yf - 2.0, z_box + 12.0, 11.0, 16.0, [side_h - 22.0, 44.0].min)
      # Bas bat hau go Blum ZB7 (Trai & Phai)
      add_box(ents, "Bas_Hau_ZB7_T",     tag_nk, mat_metal, x_lot0 + 18.0, yf + d_box - dv - 2.0, z_box + 4.0 + d_bot, 14.0, dv + 2.0, back_h)
      add_box(ents, "Bas_Hau_ZB7_P",     tag_nk, mat_metal, x_lot0 + w_lot - 32.0, yf + d_box - dv - 2.0, z_box + 4.0 + d_bot, 14.0, dv + 2.0, back_h)
      # Khoa gai day hop LEGRABOX (duoi day hop)
      add_box(ents, "Khoa_Gai_Day_Legrabox_T", tag_nk, mat_cam, x_bot + 4.0, yf + 12.0, z_box - 5.0, 22.0, 38.0, 9.0)
      add_box(ents, "Khoa_Gai_Day_Legrabox_P", tag_nk, mat_cam, x_bot + w_bot - 26.0, yf + 12.0, z_box - 5.0, 22.0, 38.0, 9.0)
      # 2 ray tu Blum LEGRABOX 750.xxx1S / 753.xxx1S (40/70kg)
      add_box(ents, "Ray_Hop_Trai", tag_nk, mat_rail, x_lot0 + 0.4, yf + 4.0, z_box - 10.0, 24.0, spec[:slide_len], 15.0)
      add_box(ents, "Ray_Hop_Phai", tag_nk, mat_rail, x_lot0 + w_lot - 24.4, yf + 4.0, z_box - 10.0, 24.0, spec[:slide_len], 15.0)
      if spec[:tipon_on]
        add_blum_tipon_unit_3d(ents, "Bo_TIPON_Blumotion", tag_nk, mat_metal, mat_cam, mat_rail, x_bot, x_bot + w_bot, yf, z_box + 4.0)
      end

    elsif fam == :tandembox || fam == :hafele_slim
      # === BLUM TANDEMBOX ANTARO (LW-75 / LW-87) HOAC HAFELE MATRIX BOX SLIM (13mm, LW-31 / LW-42) ===
      is_slim = (fam == :hafele_slim)
      w_bot   = [w_lot - (is_slim ? 31.0 : 75.0), 60.0].max
      w_bk    = [w_lot - (is_slim ? 42.0 : 87.0), 50.0].max
      x_bot   = x_lot0 + (w_lot - w_bot) * 0.5
      x_bk    = x_lot0 + (w_lot - w_bk) * 0.5
      sthk    = is_slim ? 13.0 : 14.0
      side_h  = is_slim ? [[h_box, 175.0].min, 89.0].max : [h_box, 92.0].min
      add_box(ents, "ThanhKimLoai_Trai", tag_nk, mat_metal, x_lot0 + (is_slim ? 8.0 : 14.0), yf, z_box, sthk, d_box, side_h)
      add_box(ents, "ThanhKimLoai_Phai", tag_nk, mat_metal, x_lot0 + w_lot - (is_slim ? 8.0 : 14.0) - sthk, yf, z_box, sthk, d_box, side_h)
      if !is_slim && h_box > 115.0
        add_box(ents, "LanCan_Trai", tag_nk, mat_rail, x_lot0 + 18.0, yf + 8.0, z_box + h_box - 14.0, 6.0, d_box - 16.0, 6.0)
        add_box(ents, "LanCan_Phai", tag_nk, mat_rail, x_lot0 + w_lot - 24.0, yf + 8.0, z_box + h_box - 14.0, 6.0, d_box - 16.0, 6.0)
      end
      add_box(ents, "Day_NK_RayHop",    tag_nk, mat_box, x_bot, yf + 2.0, z_box + 4.0, w_bot, d_box - (is_slim ? 0.0 : 10.0), d_bot)
      add_box(ents, "Thanh_Sau_RayHop", tag_nk, mat_box, x_bk,  yf + d_box - dv, z_box + 4.0 + d_bot, w_bk, dv, [h_box - d_bot - 4.0, 40.0].max)
      add_box(ents, "Bas_MatCanh_ZSF_T", tag_nk, mat_rail, x_lot0 + 14.0, yf - 2.0, z_box + 10.0, 12.0, 14.0, 42.0)
      add_box(ents, "Bas_MatCanh_ZSF_P", tag_nk, mat_rail, x_lot0 + w_lot - 26.0, yf - 2.0, z_box + 10.0, 12.0, 14.0, 42.0)
      add_box(ents, "Ray_Hop_Trai", tag_nk, mat_rail, x_lot0 + 0.5, yf + 4.0, z_box - 8.0, 26.0, spec[:slide_len], 14.0)
      add_box(ents, "Ray_Hop_Phai", tag_nk, mat_rail, x_lot0 + w_lot - 26.5, yf + 4.0, z_box - 8.0, 26.0, spec[:slide_len], 14.0)

    elsif spec[:is_concealed]
      # === RAY AM GIAM CHAN CHO HOP GO: BLUM TANDEM 560H / BLUM MOVENTO 760H-766H / HAFELE MATRIX UM ===
      is_movento = (fam == :movento)
      is_tandem  = (fam == :tandem)
      w_box = [w_lot - 2.0 * gap, 80.0].max
      x_in  = x_lot0 + gap
      w_mid = [w_box - 2.0 * dv, 24.0].max
      z_bot = z_box + recess

      # 1. Hop go ngan keo chuan Blum/Hafele (Thanh 16mm, SKW = LW - 42, SKL = NL - 10)
      add_box(ents, "Thanh_Trai",  tag_nk, mat_box, x_in,              yf, z_box, dv, d_box, h_box)
      add_box(ents, "Thanh_Phai",  tag_nk, mat_box, x_in + w_box - dv, yf, z_box, dv, d_box, h_box)
      add_box(ents, "Thanh_Truoc", tag_nk, mat_box, x_in + dv,         yf, z_box, w_mid, dv, h_box)
      # Thanh hau khau 2 goc duoi 33 x 15mm (chuan catalog Blum 560H / 760H!)
      nw = [spec[:back_notch_w], w_mid * 0.28].min
      nh = [spec[:back_notch_h], recess + 2.0].max
      add_box(ents, "Thanh_Sau_Tren", tag_nk, mat_box, x_in + dv, yf + d_box - dv, z_box + nh, w_mid, dv, [h_box - nh, 30.0].max)
      if w_mid > 2.0 * nw + 20.0
        add_box(ents, "Thanh_Sau_Giua_Khau", tag_nk, mat_box, x_in + dv + nw, yf + d_box - dv, z_box, w_mid - 2.0 * nw, dv, nh)
      end
      # Day hop thut len 13mm (12-15mm) chua ray am & khoa cam ben duoi!
      add_box(ents, "Day_NK_RayAm_Thut13", tag_nk, mat_box, x_in + dv, yf + dv, z_bot, w_mid, [d_box - 2.0 * dv, 20.0].max, d_bot)

      # 2. Lo khoan moc dinh vi hau O6 x 10mm (tam cach day 11mm, cach thanh trong 7mm)
      if show_cnc
        g_pin = ents.add_group
        g_pin.name  = "Lo_Moc_Hau_O6"
        g_pin.layer = tag_cnc
        pe = g_pin.entities
        [x_in + dv + 7.0, x_in + w_box - dv - 7.0].each do |px_h|
          fh = pe.add_face(pe.add_circle([px_h.mm, (yf + d_box).mm, (z_box + 11.0).mm], [0, -1, 0], 3.0.mm, 8))
          if fh
            fh.reverse! if fh.normal.y > 0
            fh.pushpull(10.0.mm)
          end
        end
        paint_ents(pe, mat_cnc) if mat_cnc
      end

      # 3. Phu kien DAY HOP & NGAN KEO (Blum TANDEM / MOVENTO / Hafele UM)
      if is_movento
        # Khoa cam 4D MOVENTO T51.7601 (Trai & Phai — mau cam Blum) + Chinh sau 298.7600
        add_blum_locking_device_3d(ents, "Khoa_Cam_Movento_4D_T", tag_nk, mat_cam, mat_rail, x_in + dv + 1.0, yf + dv, z_bot, :left, true)
        add_blum_locking_device_3d(ents, "Khoa_Cam_Movento_4D_P", tag_nk, mat_cam, mat_rail, x_in + w_box - dv - 1.0, yf + dv, z_bot, :right, true)
        # Cap ray am dong bo Blum MOVENTO 760H/766H + BLUMOTION S + Chinh nghieng duoi ray
        add_blum_concealed_runner_3d(ents, "Ray_Movento_Trai", tag_nk, mat_rail, mat_metal, mat_cam, x_lot0, yf, z_box, spec[:slide_len], d_box, :left, true)
        add_blum_concealed_runner_3d(ents, "Ray_Movento_Phai", tag_nk, mat_rail, mat_metal, mat_cam, x_lot0 + w_lot, yf, z_box, spec[:slide_len], d_box, :right, true)
        # Bas chinh mat canh Blum 295.1000
        add_box(ents, "Bas_Chinh_Canh_Blum_T", tag_nk, mat_rail, x_in + dv + 12.0, yf - 1.5, z_box + h_box * 0.45, 22.0, 5.0, 34.0)
        add_box(ents, "Bas_Chinh_Canh_Blum_P", tag_nk, mat_rail, x_in + w_box - dv - 34.0, yf - 1.5, z_box + h_box * 0.45, 22.0, 5.0, 34.0)
        # Thanh on dinh ngang day hop ZS7M (tu dong khi rong >= 600mm hoac ep bat)
        use_stab = (spec[:stab_mode] == 1) || (spec[:stab_mode] == 0 && w_lot >= 560.0)
        if use_stab
          add_blum_side_stabiliser_3d(ents, "Thanh_OnDinh_Ngang_Movento", tag_nk, mat_metal, mat_rail, x_in + dv, x_in + w_box - dv, yf, z_bot, d_box, w_lot)
        end
        if spec[:tipon_on]
          add_blum_tipon_unit_3d(ents, "Bo_TIPON_Blumotion", tag_nk, mat_metal, mat_cam, mat_rail, x_in + dv, x_in + w_box - dv, yf, z_bot)
        end
      elsif is_tandem
        # Khoa cam Blum TANDEM T51.1700.04 (giu ten Khoa_Cam_RayAm_T/P tuong thich 100%!)
        add_blum_locking_device_3d(ents, "Khoa_Cam_RayAm_T", tag_nk, mat_cam, mat_rail, x_in + dv + 1.0, yf + dv, z_bot, :left, false)
        add_blum_locking_device_3d(ents, "Khoa_Cam_RayAm_P", tag_nk, mat_cam, mat_rail, x_in + w_box - dv - 1.0, yf + dv, z_bot, :right, false)
        # Cap ray am Blum TANDEM 560H/560F + BLUMOTION + Chot moc hau O6
        add_blum_concealed_runner_3d(ents, "Ray_Am_Trai", tag_nk, mat_rail, mat_metal, mat_cam, x_lot0, yf, z_box, spec[:slide_len], d_box, :left, false)
        add_blum_concealed_runner_3d(ents, "Ray_Am_Phai", tag_nk, mat_rail, mat_metal, mat_cam, x_lot0 + w_lot, yf, z_box, spec[:slide_len], d_box, :right, false)
        # Bas chinh mat canh Blum 295.1000
        add_box(ents, "Bas_Chinh_Canh_Blum_T", tag_nk, mat_rail, x_in + dv + 12.0, yf - 1.5, z_box + h_box * 0.45, 22.0, 5.0, 34.0)
        add_box(ents, "Bas_Chinh_Canh_Blum_P", tag_nk, mat_rail, x_in + w_box - dv - 34.0, yf - 1.5, z_box + h_box * 0.45, 22.0, 5.0, 34.0)
        # Tuy chon Thanh on dinh ngang / TIP-ON duoi day hop TANDEM
        if spec[:stab_mode] == 1
          add_blum_side_stabiliser_3d(ents, "Thanh_OnDinh_Ngang_Day", tag_nk, mat_metal, mat_rail, x_in + dv, x_in + w_box - dv, yf, z_bot, d_box, w_lot)
        end
        if spec[:tipon_on]
          add_blum_tipon_unit_3d(ents, "Bo_TIPON_Blumotion", tag_nk, mat_metal, mat_cam, mat_rail, x_in + dv, x_in + w_box - dv, yf, z_bot)
        end
      else
        # Hafele Matrix Runner UM A/S (433.09.50x)
        add_blum_locking_device_3d(ents, "Khoa_Cam_RayAm_T", tag_nk, mat_metal, mat_rail, x_in + dv + 1.0, yf + dv, z_bot, :left, false)
        add_blum_locking_device_3d(ents, "Khoa_Cam_RayAm_P", tag_nk, mat_metal, mat_rail, x_in + w_box - dv - 1.0, yf + dv, z_bot, :right, false)
        add_blum_concealed_runner_3d(ents, "Ray_Am_Trai", tag_nk, mat_rail, mat_metal, mat_metal, x_lot0, yf, z_box, spec[:slide_len], d_box, :left, false)
        add_blum_concealed_runner_3d(ents, "Ray_Am_Phai", tag_nk, mat_rail, mat_metal, mat_metal, x_lot0 + w_lot, yf, z_box, spec[:slide_len], d_box, :right, false)
      end

    else
      # === RAY BI 3 TANG HAFELE 494.02 (SIDE-MOUNT BALL BEARING) ===
      w_box = [w_lot - 2.0 * gap, 80.0].max
      x_in  = x_lot0 + gap
      w_mid = [w_box - 2.0 * dv, 24.0].max
      add_box(ents, "Thanh_Trai",  tag_nk, mat_box, x_in,              yf, z_box, dv, d_box, h_box)
      add_box(ents, "Thanh_Phai",  tag_nk, mat_box, x_in + w_box - dv, yf, z_box, dv, d_box, h_box)
      add_box(ents, "Thanh_Truoc", tag_nk, mat_box, x_in + dv,         yf, z_box, w_mid, dv, h_box)
      add_box(ents, "Thanh_Sau",   tag_nk, mat_box, x_in + dv,         yf + d_box - dv, z_box, w_mid, dv, h_box)
      if spec[:bot_mode] == 4
        add_box(ents, "Day_NK_Trum", tag_nk, mat_box, x_in, yf, z_box - d_bot, w_box, d_box, d_bot)
      else
        add_box(ents, "Day_NK_#{d_bot.to_i}mm", tag_nk, mat_box, x_in + dv, yf + dv, z_box + recess, w_mid, [d_box - 2.0 * dv, 20.0].max, d_bot)
      end
      rail_h = [h_box * 0.36, 45.0].min
      rail_z = z_box + (h_box - rail_h) * 0.5
      add_box(ents, "Ray_Truot_T", tag_nk, mat_rail, x_lot0 + 0.5, yf + 4.0, rail_z, [gap - 1.0, 10.0].max, spec[:slide_len], rail_h)
      add_box(ents, "Ray_Truot_P", tag_nk, mat_rail, x_in + w_box + 0.5, yf + 4.0, rail_z, [gap - 1.0, 10.0].max, spec[:slide_len], rail_h)
    end

    # Gan tru lo dinh vi CNC tren 2 tam Hoi tu (De CNC & Ban ve Phan ra Hoi hien ro tung lo!)
    if show_cnc && spec[:holes].is_a?(Array) && !spec[:holes].empty?
      add_cnc_mounting_holes_3d(parent_ents, "Lo_CNC_#{name}", tag_cnc, mats[:cup_cnc], x_lot0, x_lot0 + w_lot, y0_thung, z_tier, spec[:holes])
    end

    grp
  end

  # ---------------- 5. DUNG LO DINH VI CNC 3D CHO RAY NGAN KEO & PHU KIEN TUY CHINH ----------------
  def add_cnc_mounting_holes_3d(parent_ents, name, tag_cnc, mat_cnc, x_left_inner, x_right_inner, y0_thung, z_base, holes_list)
    return nil if holes_list.nil? || holes_list.empty?
    grp = parent_ents.add_group
    grp.name  = name
    grp.layer = tag_cnc
    ents = grp.entities
    holes_list.each do |h|
      pnl = h["panel"].to_s
      hy  = y0_thung + h["y"].to_f
      hz  = z_base + h["z"].to_f
      rad = [h["d"].to_f * 0.5, 1.5].max
      dep = [h["depth"].to_f, 4.0].max

      if pnl == "both_sides" || pnl == "left"
        fh = ents.add_face(ents.add_circle([(x_left_inner + 0.2).mm, hy.mm, hz.mm], [-1, 0, 0], rad.mm, 8))
        if fh
          fh.reverse! if fh.normal.x > 0
          fh.pushpull(dep.mm)
        end
      end
      if pnl == "both_sides" || pnl == "right"
        fh = ents.add_face(ents.add_circle([(x_right_inner - 0.2).mm, hy.mm, hz.mm], [1, 0, 0], rad.mm, 8))
        if fh
          fh.reverse! if fh.normal.x < 0
          fh.pushpull(dep.mm)
        end
      end
      if pnl == "bottom"
        xoff = [h["x_off"].to_f, 35.0].max
        [x_left_inner + xoff, x_right_inner - xoff].uniq.each do |hx|
          next if hx < x_left_inner || hx > x_right_inner
          fh = ents.add_face(ents.add_circle([hx.mm, hy.mm, (z_base + 0.2).mm], [0, 0, -1], rad.mm, 8))
          if fh
            fh.reverse! if fh.normal.z > 0
            fh.pushpull(dep.mm)
          end
        end
      end
      if pnl == "top"
        xoff = [h["x_off"].to_f, 35.0].max
        [x_left_inner + xoff, x_right_inner - xoff].uniq.each do |hx|
          next if hx < x_left_inner || hx > x_right_inner
          fh = ents.add_face(ents.add_circle([hx.mm, hy.mm, hz.mm], [0, 0, 1], rad.mm, 8))
          if fh
            fh.reverse! if fh.normal.z < 0
            fh.pushpull(dep.mm)
          end
        end
      end
    end
    paint_ents(ents, mat_cnc) if mat_cnc
    grp
  end

  # ---------------- 6. V50.2+: BO PHU KIEN 3D -> CHI DINH VI LO CNC THEO THONG SO TU SETUP ----------------
  def add_accessory_v50_3d(parent_ents, tags, mats, cfg, rong, sauthung, y0_thung, cao_chan, z_top, day_van, pk_loai, pk_dong, pull_mm, show_cnc)
    tag_cnc   = tags["06_Ban_Le_CNC"]
    custom_hw = resolve_custom_hw_for_cabinet(cfg)
    z_in0     = cao_chan + day_van

    if custom_hw && custom_hw["holes"].is_a?(Array) && !custom_hw["holes"].empty?
      add_cnc_mounting_holes_3d(parent_ents, "Lo_CNC_PK_Custom", tag_cnc, mats[:cup_cnc], day_van, rong - day_van, y0_thung, z_in0, custom_hw["holes"]) if show_cnc
      return custom_hw
    end

    return nil unless show_cnc

    case pk_loai
    when 3, 12, 13
      add_cnc_mounting_holes_3d(parent_ents, "Lo_CNC_PK_GiaVi", tag_cnc, mats[:cup_cnc], day_van, rong - day_van, y0_thung, z_in0, CNC_HOLE_PRESETS["pk_gia_dao_thot"]["holes"])
    when 4, 5
      add_cnc_mounting_holes_3d(parent_ents, "Lo_CNC_PK_Day", tag_cnc, mats[:cup_cnc], day_van, rong - day_van, y0_thung, z_in0, CNC_HOLE_PRESETS["pk_thung_rac_day"]["holes"])
    when 7, 8, 9
      add_cnc_mounting_holes_3d(parent_ents, "Lo_CNC_PK_GiaBat", tag_cnc, mats[:cup_cnc], day_van, rong - day_van, y0_thung, z_in0, CNC_HOLE_PRESETS["pk_gia_bat_nang_ha"]["holes"])
    when 10
      add_cnc_mounting_holes_3d(parent_ents, "Lo_CNC_PK_TuKho", tag_cnc, mats[:cup_cnc], day_van, rong - day_van, y0_thung, z_in0, CNC_HOLE_PRESETS["pk_thung_rac_day"]["holes"])
    else
      add_cnc_mounting_holes_3d(parent_ents, "Lo_CNC_PK_XoongNoi", tag_cnc, mats[:cup_cnc], day_van, rong - day_van, y0_thung, z_in0, CNC_HOLE_PRESETS["pk_gia_xoong_noi"]["holes"])
    end
    nil
  end

  # Lay danh sach toa do lo khoan CNC cua ray / phu kien / tay nang Blum de ve len ban ve Phan ra Hoi CNC
  def collect_drawer_and_hw_cnc_holes(spec)
    cfg = spec[:cfg] || {}
    custom_hw = resolve_custom_hw_for_cabinet(cfg)
    list = []
    if spec[:nk_cnt].to_i >= 1 && !spec[:has_pk]
      dspec = resolve_drawer_slide_spec(cfg, spec[:sauthung], spec[:day_van], custom_hw)
      zc = spec[:z_canh].to_f
      (spec[:nk_heights] || []).each_with_index do |ht, idx|
        (dspec[:holes] || []).each do |h|
          next unless %w[both_sides left right].include?(h["panel"].to_s)
          list << {
            panel: h["panel"].to_s,
            y: h["y"].to_f,
            z: zc + h["z"].to_f,
            d: h["d"].to_f,
            label: "NK#{idx + 1} #{h['note']}"
          }
        end
        zc += ht.to_f + spec[:khe_nk_eff].to_f
      end
    elsif spec[:has_pk]
      z_in0 = spec[:cao_chan].to_f + spec[:day_van].to_f
      pk_holes = if custom_hw && custom_hw["holes"].is_a?(Array) && !custom_hw["holes"].empty?
                   custom_hw["holes"]
                 else
                   key = case spec[:pk_loai].to_i
                         when 3, 12, 13 then "pk_gia_dao_thot"
                         when 7, 8, 9   then "pk_gia_bat_nang_ha"
                         when 4, 5, 10  then "pk_thung_rac_day"
                         else                "pk_gia_xoong_noi"
                         end
                   CNC_HOLE_PRESETS[key]["holes"]
                 end
      pk_holes.each do |h|
        next unless %w[both_sides left right].include?(h["panel"].to_s)
        list << {
          panel: h["panel"].to_s,
          y: h["y"].to_f,
          z: z_in0 + h["z"].to_f,
          d: h["d"].to_f,
          label: "PK #{h['note']}"
        }
      end
    end

    if spec[:has_lift]
      z_top = spec[:z_top].to_f
      dv    = spec[:day_van].to_f
      z_in_top = z_top - dv
      zc_min = spec[:z_canh].to_f + 24.0
      if spec[:is_piston2] || cfg["n26_tay_nang"].to_i == 6
        pz = [z_in_top - [spec[:h_canh].to_f * 0.45, 165.0].min, zc_min + 20.0].max
        py = [spec[:h_canh].to_f * 0.34, 105.0].min
        [[py, pz], [py, pz - 32.0]].each_with_index do |(hy, hz), hi|
          list << { panel: "both_sides", y: hy.round(1), z: hz.round(1), d: 5.0, label: "Piston Ø5 ##{hi + 1}" }
        end
      else
        z1 = [z_in_top - 38.5, zc_min + 36.0].max
        z2 = [z1 - 32.0, zc_min].max
        y2 = (cfg["n26_tay_nang"].to_i == 5) ? 133.0 : 165.0
        pts = [[37.0, z1, "Blum #1 (37)"], [37.0, z2, "Blum #2 (-32)"], [y2, z1, "Blum #3 (#{y2.to_i})"]]
        if z1 - 192.0 >= zc_min
          pts << [37.0, z1 - 192.0, "Blum #4 (-192)"]
        end
        pts.each do |hy, hz, lbl|
          list << { panel: "both_sides", y: hy.round(1), z: hz.round(1), d: 5.0, label: lbl }
        end
      end
    end
    list
  end
end
