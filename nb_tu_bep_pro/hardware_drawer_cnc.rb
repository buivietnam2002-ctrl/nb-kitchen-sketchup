# encoding: UTF-8
# ==============================================================================
# NB TU BEP PRO V50.0 — HE THONG RAY NGAN KEO (RAY BI / RAY AM / RAY HOP)
# + KET CAU HOP NGAN KEO + DINH VI LO CNC + THU VIEN PHU KIEN TUY CHINH MOI
# ==============================================================================
require "json"
require "fileutils"

module NB_TuBep_Pro
  extend self

  PREF_HW_SEC = "NB_TuBep_Pro_CustomHW_V50".freeze

  DRAWER_SLIDE_LABELS = {
    1 => "Ray bi 3 tầng (Hông 12.7mm/bên)",
    2 => "Ray âm giảm chấn (Blum Tandem / Hettich — Thụt đáy 13mm + Khấu hậu)",
    3 => "Ray hộp thành kim loại (Blum Tandembox / Legrabox)"
  }.freeze

  DRAWER_BOT_LABELS = {
    1 => "Đáy âm rãnh 9mm (cách đáy 10mm)",
    2 => "Đáy thụt 13mm chuẩn Ray âm + Khấu hậu 33×15",
    3 => "Đáy lọt lòng ván 18mm (bắt vít ngang)",
    4 => "Đáy trùm phủ dưới 9mm"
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

  # Mau dinh vi lo khoan CNC tieu chuan 32mm cho cac loai Ray & Phu kien pho bien
  CNC_HOLE_PRESETS = {
    "ray_bi_450" => {
      "name" => "Chuẩn Ray bi 3 tầng (450mm)",
      "kind" => "drawer_slide",
      "slide_type" => 1,
      "side_gap" => 12.7,
      "box_thk" => 18.0,
      "bot_thk" => 9.0,
      "bot_mode" => 1,
      "slide_len" => 450.0,
      "holes" => [
        { "panel" => "both_sides", "y" => 37.0,  "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít đầu ray bi" },
        { "panel" => "both_sides", "y" => 133.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít giữa 1 (+96)" },
        { "panel" => "both_sides", "y" => 229.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít giữa 2 (+192)" },
        { "panel" => "both_sides", "y" => 325.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít sau 1 (+288)" },
        { "panel" => "both_sides", "y" => 421.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít đuôi ray bi (+384)" }
      ]
    },
    "ray_am_blum_450" => {
      "name" => "Chuẩn Ray âm giảm chấn Blum Tandem (450mm)",
      "kind" => "drawer_slide",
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
        { "panel" => "both_sides", "y" => 37.0,  "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít ray âm #1 (37mm)" },
        { "panel" => "both_sides", "y" => 165.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít ray âm #2 (+128)" },
        { "panel" => "both_sides", "y" => 261.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít ray âm #3 (+224)" },
        { "panel" => "both_sides", "y" => 357.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít ray âm #4 (+320)" },
        { "panel" => "both_sides", "y" => 453.0, "z" => 37.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít ray âm #5 (+416)" }
      ]
    },
    "ray_hop_tandembox" => {
      "name" => "Chuẩn Ray hộp thành kim loại (Tandembox 450mm)",
      "kind" => "drawer_slide",
      "slide_type" => 3,
      "side_gap" => 37.5,
      "box_thk" => 16.0,
      "bot_thk" => 16.0,
      "bot_mode" => 3,
      "slide_len" => 450.0,
      "holes" => [
        { "panel" => "both_sides", "y" => 37.0,  "z" => 33.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít đầu ray hộp" },
        { "panel" => "both_sides", "y" => 69.0,  "z" => 33.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít khóa đầu (+32)" },
        { "panel" => "both_sides", "y" => 165.0, "z" => 33.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít giữa ray hộp" },
        { "panel" => "both_sides", "y" => 261.0, "z" => 33.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít sau ray hộp" },
        { "panel" => "both_sides", "y" => 357.0, "z" => 33.0, "d" => 5.0, "depth" => 12.0, "note" => "Vít đuôi ray hộp" },
        { "panel" => "door_back",  "y" => 32.0,  "z" => 47.5, "d" => 10.0, "depth" => 12.0, "note" => "Bas bắt mặt cánh Tandembox" }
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
        { "panel" => "bottom", "y" => 55.0,  "x_off" => 45.0,  "d" => 4.0, "depth" => 12.0, "note" => "Vít ray đáy trước trái/phải" },
        { "panel" => "bottom", "y" => 395.0, "x_off" => 45.0,  "d" => 4.0, "depth" => 12.0, "note" => "Vít ray đáy sau trái/phải" }
      ]
    }
  }.freeze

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
        "y"     => [h["y"].to_f, 5.0].max.round(1),
        "z"     => [h["z"].to_f, 0.0].max.round(1),
        "x_off" => [h["x_off"].to_f, 0.0].max.round(1),
        "d"     => [[h["d"].to_f, 2.0].max, 40.0].min.round(1),
        "depth" => [[h["depth"].to_f, 3.0].max, 30.0].min.round(1),
        "note"  => h["note"].to_s.strip[0, 60]
      }
    end.compact
    {
      "id"           => id,
      "name"         => name[0, 80],
      "kind"         => kind,
      "brand"        => raw["brand"].to_s.strip.empty? ? "Tùy chỉnh NB" : raw["brand"].to_s.strip[0, 40],
      "sys"          => %w[base wall tall all].include?(raw["sys"].to_s) ? raw["sys"].to_s : "base",
      "tiers"        => [[raw["tiers"].to_i, 1].max, 6].min,
      "w_min"        => [raw["w_min"].to_f, 150.0].max,
      "w_max"        => [raw["w_max"].to_f, 1200.0].min,
      "depth"        => [[raw["depth"].to_f, 180.0].max, 650.0].min,
      "height"       => [[raw["height"].to_f, 60.0].max, 1800.0].min,
      "slide_type"   => [[raw["slide_type"].to_i, 1].max, 3].min,
      "side_gap"     => [[raw["side_gap"].to_f, 0.0].max, 60.0].min.round(1),
      "box_thk"      => [[raw["box_thk"].to_f, 12.0].max, 22.0].min.round(1),
      "bot_thk"      => [[raw["bot_thk"].to_f, 5.0].max, 18.0].min.round(1),
      "bot_mode"     => [[raw["bot_mode"].to_i, 1].max, 4].min,
      "slide_len"    => [[raw["slide_len"].to_f, 250.0].max, 600.0].min.round(0),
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

  # ---------------- 2. TINH TOAN THONG SO KET CAU NGAN KEO & LO KHOAN CNC ----------------
  def resolve_drawer_slide_spec(cfg, sauthung, day_van, custom_hw = nil)
    slide_type = cfg["n30_nk_ray_loai"].to_i
    slide_type = 1 unless [1, 2, 3].include?(slide_type)
    side_gap_in = cfg["n31_nk_khe_ray"].to_f
    bot_mode_in = cfg["n32_nk_ket_cau_day"].to_i
    slide_len_in = cfg["n33_nk_dai_ray"].to_f
    box_thk_in  = cfg["n34_nk_day_thanh"].to_f

    if custom_hw && custom_hw["kind"] == "drawer_slide"
      slide_type   = custom_hw["slide_type"].to_i if [1, 2, 3].include?(custom_hw["slide_type"].to_i)
      side_gap_in  = custom_hw["side_gap"].to_f if custom_hw["side_gap"].to_f > 0
      bot_mode_in  = custom_hw["bot_mode"].to_i if [1, 2, 3, 4].include?(custom_hw["bot_mode"].to_i)
      slide_len_in = custom_hw["slide_len"].to_f if custom_hw["slide_len"].to_f > 0
      box_thk_in   = custom_hw["box_thk"].to_f if custom_hw["box_thk"].to_f > 0
    end

    # Chuan hoa theo loai ray: 1 = Ray bi, 2 = Ray am, 3 = Ray hop kim loai
    side_gap = if side_gap_in > 0.1
                 side_gap_in
               else
                 case slide_type
                 when 2 then 5.0    # Ray am: khe hong 5mm/ben (phu bi hop = W_lot - 10mm)
                 when 3 then 37.5   # Ray hop kim loai: day cat W_lot - 75mm
                 else        12.7   # Ray bi 3 tang: 12.7mm/ben (tong tru 25.4mm)
                 end
               end
    box_thk = (box_thk_in >= 12.0) ? box_thk_in : (slide_type == 2 ? 16.0 : day_van)
    bot_mode = if [1, 2, 3, 4].include?(bot_mode_in) && bot_mode_in > 0
                 bot_mode_in
               else
                 (slide_type == 2 ? 2 : (slide_type == 3 ? 3 : 1))
               end
    bot_thk = (bot_mode == 3) ? (slide_type == 3 ? 16.0 : day_van) : 9.0
    bot_recess = (bot_mode == 2 || slide_type == 2) ? 13.0 : (bot_mode == 1 ? 10.0 : 0.0)

    avail_d = [sauthung - 55.0 - day_van, 250.0].max
    std_lens = [250.0, 300.0, 350.0, 400.0, 450.0, 500.0, 550.0]
    slide_len = if slide_len_in >= 250.0
                  [slide_len_in, avail_d + 25.0].min
                else
                  std_lens.select { |l| l <= avail_d + 5.0 }.last || 300.0
                end
    d_box = [slide_len - (slide_type == 2 ? 10.0 : 0.0), avail_d].min

    # Tinh toa do lo dinh vi CNC tren 2 tam Hoi tu
    custom_holes = (custom_hw && custom_hw["kind"] == "drawer_slide" && custom_hw["holes"].is_a?(Array) && !custom_hw["holes"].empty?) ? custom_hw["holes"] : nil
    holes_tmpl = if custom_holes
                   custom_holes
                 else
                   base_key = (slide_type == 2 ? "ray_am_blum_450" : (slide_type == 3 ? "ray_hop_tandembox" : "ray_bi_450"))
                   CNC_HOLE_PRESETS[base_key]["holes"].select { |h| h["panel"] != "both_sides" || h["y"].to_f <= slide_len + 15.0 }
                 end

    {
      slide_type: slide_type,
      slide_label: (custom_hw && custom_hw["kind"] == "drawer_slide") ? custom_hw["name"] : (DRAWER_SLIDE_LABELS[slide_type] || "Ray bi"),
      side_gap: side_gap,
      box_thk: box_thk,
      bot_thk: bot_thk,
      bot_mode: bot_mode,
      bot_recess: bot_recess,
      slide_len: slide_len,
      d_box: d_box,
      back_notch_w: (slide_type == 2) ? 33.0 : 0.0,
      back_notch_h: (slide_type == 2) ? 15.0 : 0.0,
      holes: holes_tmpl
    }
  end

  # ---------------- 3. DUNG 3D HOP NGAN KEO THEO DUNG LOAI RAY (BI / AM / HOP) + LO CNC ----------------
  def add_drawer_box_v50_3d(parent_ents, name, tag_nk, tag_cnc, mats, x_lot0, y_front, z_tier, w_lot, h_box, spec, pull_mm = 0.0, show_cnc = true, y0_thung = 20.0)
    return nil if w_lot < 100.0 || h_box < 45.0
    st      = spec[:slide_type]
    gap     = spec[:side_gap]
    dv      = spec[:box_thk]
    d_bot   = spec[:bot_thk]
    d_box   = spec[:d_box]
    recess  = spec[:bot_recess]
    yf      = y_front - pull_mm
    z_box   = z_tier + (st == 2 ? 22.0 : 16.0)

    grp = parent_ents.add_group
    grp.name  = name
    grp.layer = tag_nk
    ents = grp.entities

    mat_box   = mats[:keo] || mats[:thung]
    mat_rail  = mats[:pk_inox]
    mat_metal = mats[:pk_nhom] || mats[:pk_inox]

    if st == 3
      # === RAY HOP THANH KIM LOAI (BLUM TANDEMBOX / LEGRABOX) ===
      # Khong co 2 thanh hong go — chi co 2 thanh hop kim loai + day go + thanh sau go + lan can (neu cao)
      w_bot = [w_lot - 75.0, 60.0].max
      w_bk  = [w_lot - 87.0, 50.0].max
      x_bot = x_lot0 + (w_lot - w_bot) * 0.5
      x_bk  = x_lot0 + (w_lot - w_bk) * 0.5
      side_h = [h_box, 92.0].min
      # 2 thanh hop kim loai
      add_box(ents, "ThanhKimLoai_Trai", tag_nk, mat_metal, x_lot0 + 14.0, yf, z_box, 14.0, d_box, side_h)
      add_box(ents, "ThanhKimLoai_Phai", tag_nk, mat_metal, x_lot0 + w_lot - 28.0, yf, z_box, 14.0, d_box, side_h)
      # Lan can tron (Gallery rail) cho ngan keo cao
      if h_box > 115.0
        add_box(ents, "LanCan_Trai", tag_nk, mat_rail, x_lot0 + 18.0, yf + 8.0, z_box + h_box - 14.0, 6.0, d_box - 16.0, 6.0)
        add_box(ents, "LanCan_Phai", tag_nk, mat_rail, x_lot0 + w_lot - 24.0, yf + 8.0, z_box + h_box - 14.0, 6.0, d_box - 16.0, 6.0)
      end
      # Day go 16/18mm & Thanh sau go
      add_box(ents, "Day_NK_RayHop",     tag_nk, mat_box, x_bot, yf + 2.0, z_box + 4.0, w_bot, d_box - 10.0, d_bot)
      add_box(ents, "Thanh_Sau_RayHop",  tag_nk, mat_box, x_bk,  yf + d_box - dv, z_box + 4.0 + d_bot, w_bk, dv, [h_box - d_bot - 4.0, 40.0].max)
      # 2 thanh ray truot ben duoi thanh kim loai
      add_box(ents, "Ray_Hop_Trai", tag_nk, mat_rail, x_lot0 + 0.5, yf + 4.0, z_box - 8.0, 26.0, spec[:slide_len], 14.0)
      add_box(ents, "Ray_Hop_Phai", tag_nk, mat_rail, x_lot0 + w_lot - 26.5, yf + 4.0, z_box - 8.0, 26.0, spec[:slide_len], 14.0)
    elsif st == 2
      # === RAY AM GIAM CHAN (BLUM TANDEM / HETTICH QUADRO) ===
      w_box = [w_lot - 2.0 * gap, 80.0].max
      x_in  = x_lot0 + gap
      w_mid = [w_box - 2.0 * dv, 24.0].max
      add_box(ents, "Thanh_Trai",  tag_nk, mat_box, x_in,              yf, z_box, dv, d_box, h_box)
      add_box(ents, "Thanh_Phai",  tag_nk, mat_box, x_in + w_box - dv, yf, z_box, dv, d_box, h_box)
      add_box(ents, "Thanh_Truoc", tag_nk, mat_box, x_in + dv,         yf, z_box, w_mid, dv, h_box)
      # Thanh sau co khau goc 33x15mm de ray am chui qua (dung chuan xuong CNC!)
      nw = [spec[:back_notch_w], w_mid * 0.28].min
      nh = [spec[:back_notch_h], recess + 2.0].max
      add_box(ents, "Thanh_Sau_Tren", tag_nk, mat_box, x_in + dv, yf + d_box - dv, z_box + nh, w_mid, dv, [h_box - nh, 30.0].max)
      if w_mid > 2.0 * nw + 20.0
        add_box(ents, "Thanh_Sau_Giua_Khau", tag_nk, mat_box, x_in + dv + nw, yf + d_box - dv, z_box, w_mid - 2.0 * nw, dv, nh)
      end
      # Day ngan keo thut len 13mm de chua ray am phia duoi!
      add_box(ents, "Day_NK_RayAm_Thut13", tag_nk, mat_box, x_in + dv, yf + dv, z_box + recess, w_mid, [d_box - 2.0 * dv, 20.0].max, d_bot)
      # 2 khoa cam-lock ray am phia truoc duoi day
      add_box(ents, "Khoa_Cam_RayAm_T", tag_nk, mats[:cup_cnc] || mat_rail, x_in + dv + 2.0, yf + dv + 4.0, z_box, 26.0, 42.0, [recess, 12.0].max)
      add_box(ents, "Khoa_Cam_RayAm_P", tag_nk, mats[:cup_cnc] || mat_rail, x_in + w_box - dv - 28.0, yf + dv + 4.0, z_box, 26.0, 42.0, [recess, 12.0].max)
      # 2 thanh ray am chu L nam duoi day hop sat 2 hoi tu
      add_box(ents, "Ray_Am_Trai", tag_nk, mat_rail, x_lot0 + 0.5, yf + 6.0, z_box - 4.0, 22.0, spec[:slide_len], 15.0)
      add_box(ents, "Ray_Am_Phai", tag_nk, mat_rail, x_lot0 + w_lot - 22.5, yf + 6.0, z_box - 4.0, 22.0, spec[:slide_len], 15.0)
    else
      # === RAY BI 3 TANG (SIDE-MOUNT BALL BEARING) ===
      w_box = [w_lot - 2.0 * gap, 80.0].max
      x_in  = x_lot0 + gap
      w_mid = [w_box - 2.0 * dv, 24.0].max
      add_box(ents, "Thanh_Trai",  tag_nk, mat_box, x_in,              yf, z_box, dv, d_box, h_box)
      add_box(ents, "Thanh_Phai",  tag_nk, mat_box, x_in + w_box - dv, yf, z_box, dv, d_box, h_box)
      add_box(ents, "Thanh_Truoc", tag_nk, mat_box, x_in + dv,         yf, z_box, w_mid, dv, h_box)
      add_box(ents, "Thanh_Sau",   tag_nk, mat_box, x_in + dv,         yf + d_box - dv, z_box, w_mid, dv, h_box)
      if spec[:bot_mode] == 4
        # Day trum phu duoi 9mm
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

  # ---------------- 4. DUNG LO DINH VI CNC 3D CHO RAY NGAN KEO & PHU KIEN TUY CHINH ----------------
  def add_cnc_mounting_holes_3d(parent_ents, name, tag_cnc, mat_cnc, x_left_inner, x_right_inner, y0_thung, z_base, holes_list)
    return nil if holes_list.nil? || holes_list.empty?
    grp = parent_ents.add_group
    grp.name  = name
    grp.layer = tag_cnc
    ents = grp.entities
    w_in = x_right_inner - x_left_inner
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
    end
    paint_ents(ents, mat_cnc) if mat_cnc
    grp
  end

  # ---------------- 5. DUNG 3D PHU KIEN CHUYEN BIET + PHU KIEN TUY CHINH + LO DINH VI CNC ----------------
  def add_accessory_v50_3d(parent_ents, tags, mats, cfg, rong, sauthung, y0_thung, cao_chan, z_top, day_van, pk_loai, pk_dong, pull_mm, show_cnc)
    tag_pk  = tags["07_Phu_Kien_3D"]
    tag_cnc = tags["06_Ban_Le_CNC"]
    mat_pk  = (pk_dong == 1) ? mats[:pk_inox] : mats[:pk_nhom]
    custom_hw = resolve_custom_hw_for_cabinet(cfg)

    pk_w = [rong - 2.0 * day_van - 30.0, 80.0].max
    pk_d = [sauthung - 75.0 - day_van, 180.0].max
    z_in0 = cao_chan + day_van
    h_in  = [z_top - day_van - z_in0, 150.0].max
    pull_p = [7, 8, 9].include?(pk_loai) ? 0.0 : pull_mm

    if pk_loai == 99 && custom_hw
      # Phu kien TUY CHINH do nguoi dung tao moi!
      tiers = [[custom_hw["tiers"].to_i, 1].max, 6].min
      pk_d_c = [[custom_hw["depth"].to_f, pk_d].min, 160.0].max
      each_h = [[(h_in - 40.0) / tiers.to_f * 0.45, 160.0].min, 75.0].max
      tiers.times do |ti|
        zt = z_in0 + 25.0 + ti * ((h_in - 50.0) / tiers.to_f)
        add_basket(parent_ents, "PK_Custom_T#{ti + 1}", tag_pk, mat_pk, day_van + 15.0, y0_thung + 22.0 - pull_p, zt, pk_w, pk_d_c, each_h)
      end
      if show_cnc && custom_hw["holes"].is_a?(Array) && !custom_hw["holes"].empty?
        add_cnc_mounting_holes_3d(parent_ents, "Lo_CNC_PK_Custom", tag_cnc, mats[:cup_cnc], day_van, rong - day_van, y0_thung, z_in0, custom_hw["holes"])
      end
      return custom_hw
    end

    # Cac loai phu kien tieu chuan (1..13) kem lo dinh vi CNC tuong ung
    case pk_loai
    when 3, 12, 13
      # Gia dao thot / Gia vi chai lo / Ke duoi chau (2 tang nan inox + ray dan huong)
      add_basket(parent_ents, "PK_GiaVi_Duoi", tag_pk, mat_pk, day_van + 15.0, y0_thung + 22.0 - pull_p, z_in0 + 28.0, pk_w, pk_d, 175.0)
      add_basket(parent_ents, "PK_GiaVi_Tren", tag_pk, mat_pk, day_van + 15.0, y0_thung + 22.0 - pull_p, z_in0 + [h_in * 0.50, 290.0].min, pk_w, pk_d, 120.0)
      add_cnc_mounting_holes_3d(parent_ents, "Lo_CNC_PK_GiaVi", tag_cnc, mats[:cup_cnc], day_van, rong - day_van, y0_thung, z_in0, CNC_HOLE_PRESETS["pk_gia_dao_thot"]["holes"]) if show_cnc
    when 4, 5
      # Thung gao / Thung rac am tu + lo vit ray day
      add_basket(parent_ents, (pk_loai == 4 ? "PK_ThungGao" : "PK_ThungRac"), tag_pk, mat_pk, day_van + 15.0, y0_thung + 22.0 - pull_p, z_in0 + 24.0, pk_w, pk_d, [h_in * 0.65, 420.0].min)
      add_cnc_mounting_holes_3d(parent_ents, "Lo_CNC_PK_Day", tag_cnc, mats[:cup_cnc], day_van, rong - day_van, y0_thung, z_in0, CNC_HOLE_PRESETS["pk_thung_rac_day"]["holes"]) if show_cnc
    when 7, 8, 9
      # Gia bat co dinh / nang ha / gia vi tu tren + lo bat hop tro luc tren 2 hoi
      add_basket(parent_ents, "PK_GiaBat_T1", tag_pk, mat_pk, day_van + 15.0, y0_thung + 25.0, z_in0 + 40.0, pk_w, pk_d, 145.0)
      add_basket(parent_ents, "PK_GiaBat_T2", tag_pk, mat_pk, day_van + 15.0, y0_thung + 25.0, z_in0 + h_in * 0.50, pk_w, pk_d, 145.0)
      add_cnc_mounting_holes_3d(parent_ents, "Lo_CNC_PK_GiaBat", tag_cnc, mats[:cup_cnc], day_van, rong - day_van, y0_thung, z_in0, CNC_HOLE_PRESETS["pk_gia_bat_nang_ha"]["holes"]) if show_cnc
    when 10
      # Tu kho 6 tang
      6.times do |ti|
        zt = z_in0 + 35.0 + ti * ((h_in - 80.0) / 6.0)
        add_basket(parent_ents, "PK_TuKho_T#{ti + 1}", tag_pk, mat_pk, day_van + 15.0, y0_thung + 25.0 - pull_p * 0.5, zt, pk_w, pk_d, 110.0)
      end
    else
      # Gia xoong noi 2 tang (1) / 3 tang (2) / Goc lien hoan (6)
      add_basket(parent_ents, "PK_Tang1", tag_pk, mat_pk, day_van + 15.0, y0_thung + 25.0 - pull_p, z_in0 + 30.0, pk_w, pk_d, 165.0)
      if [1, 2, 6].include?(pk_loai)
        add_basket(parent_ents, "PK_Tang2", tag_pk, mat_pk, day_van + 15.0, y0_thung + 25.0 - pull_p, z_in0 + h_in * 0.48, pk_w, pk_d, 160.0)
      end
      if pk_loai == 2
        add_basket(parent_ents, "PK_Tang3", tag_pk, mat_pk, day_van + 15.0, y0_thung + 25.0 - pull_p, z_in0 + h_in * 0.78, pk_w, pk_d, 85.0)
      end
      add_cnc_mounting_holes_3d(parent_ents, "Lo_CNC_PK_XoongNoi", tag_cnc, mats[:cup_cnc], day_van, rong - day_van, y0_thung, z_in0, CNC_HOLE_PRESETS["pk_gia_xoong_noi"]["holes"]) if show_cnc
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
      pk_holes = if spec[:pk_loai].to_i == 99 && custom_hw
                   custom_hw["holes"] || []
                 else
                   key = case spec[:pk_loai].to_i
                         when 3, 12, 13 then "pk_gia_dao_thot"
                         when 7, 8, 9   then "pk_gia_bat_nang_ha"
                         when 4, 5      then "pk_thung_rac_day"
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

    # Lo dinh vi CNC tay nang Blum / Piston tren 2 hoi tu (chi khoan lo, khong ve hinh tay nang 3D!)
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
