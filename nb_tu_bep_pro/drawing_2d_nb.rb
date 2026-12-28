# encoding: UTF-8
# ==============================================================================
# NB TU BEP PRO — MODULE XUAT BAN VE KY THUAT 2D CHUAN CAD 2D NB (V47.0)
# - Tuong thich 100% du lieu thung tu, 7 kieu ket cau, khau tu da hang muc,
#   he canh go An Cuong / LIVAS / ALD & canh kinh CK53 / CK20 / Bo vien MR.
# - Xuat: HTML/SVG (In PDF A3/A4 ngang, 4 mau khung ten CAD 2D NB),
#         AutoCAD DXF 2D (AC1009, ty le 1:1 mm), Excel CSV (UTF-8 BOM).
# ==============================================================================

require "json"
require "fileutils"
require "time"

module NB_TuBep_Pro
  extend self

  DRAWING_DEFAULTS = {
    "scope"          => "all",            # "selected" | "all"
    "paper"          => "A3",             # "A3" | "A4"
    "template_style" => "workshop_spec",  # "classic_bottom" | "cad_right_iso" | "modern_banner" | "workshop_spec"
    "project_name"   => "HỆ TỦ BẾP NB PRO",
    "customer_name"  => "Chủ đầu tư",
    "company_name"   => "NỘI THẤT NB — CAD 2D NB",
    "designer_name"  => "KTS. NB",
    "drawing_code"   => "KT-TB-01",
    "include_overview" => true,
    "include_carcass"  => true,
    "include_gable"    => true,
    "include_bom"      => true,
    "show_cnc"         => true,
    "show_cutouts"     => true
  }.freeze

  KET_CAU_LABELS = {
    1 => "1. Đáy lọt lòng — Hậu âm rãnh",
    2 => "2. Đáy lọt lòng — Hậu phủ bì",
    3 => "3. Đáy lọt lòng — Hậu lọt lòng",
    4 => "4. Đáy trùm — Hậu âm rãnh (Chuẩn)",
    5 => "5. Đáy trùm — Hậu phủ bì",
    6 => "6. Đáy trùm — Hậu chèn giữa 2 xà",
    7 => "7. Đáy trùm — Hậu lọt Đáy/Nóc, phủ Hồi"
  }.freeze

  KIEU_MO_LABELS = {
    1  => "1 cánh mở trái",
    2  => "2 cánh mở đôi",
    3  => "Ngăn kéo 2 tầng",
    4  => "Ngăn kéo 3 tầng",
    5  => "Phụ kiện — 1 cánh mở",
    6  => "Phụ kiện — 2 cánh mở đôi",
    7  => "Phụ kiện — Cánh kéo",
    8  => "Cánh lật mở đơn (Tay nâng)",
    9  => "Cánh lật mở đôi — Blum HF",
    10 => "Phụ kiện — Blum HF (Giá bát)",
    11 => "Phụ kiện — Lật đơn (Giá bát)",
    12 => "Ngăn kéo 1 tầng mở đơn",
    13 => "1 cánh mở phải",
    14 => "Cánh lật mở đôi — Piston 2 tầng"
  }.freeze

  WOOD_BRAND_LABELS = {
    "ancuong" => "An Cường",
    "livas"   => "LIVAS",
    "ald"     => "ALD"
  }.freeze

  WOOD_SURF_LABELS = {
    "acrylic"     => "Acrylic",
    "melamine"    => "Melamine",
    "laminate"    => "Laminate",
    "laminate_ll" => "Lacquered Laminate (LL)",
    "petg"        => "PETG",
    "veneer"      => "Veneer"
  }.freeze

  WOOD_CORE_LABELS = {
    "mdf_xanh"  => "MDF lõi xanh chống ẩm",
    "mdf_thuong"=> "MDF tiêu chuẩn",
    "hdf"       => "HDF siêu chống ẩm",
    "plywood"   => "Plywood chịu nước",
    "wpc"       => "Nhựa WPC chống nước"
  }.freeze

  PK_LOAI_LABELS = {
    1  => "Giá xoong nồi + Bát đĩa (2 tầng)",
    2  => "Xoong nồi + Bát đĩa + Khay thìa dĩa (3 tầng)",
    3  => "Giá dao thớt / Gia vị chai lọ",
    4  => "Thùng gạo âm tủ",
    5  => "Thùng rác âm tủ",
    6  => "Giá góc liên hoàn / Mâm xoay",
    7  => "Giá bát cố định",
    8  => "Giá bát nâng hạ",
    9  => "Giá gia vị nâng hạ",
    10 => "Tủ kho 6 tầng",
    11 => "Khoang lò nướng / Vi sóng"
  }.freeze

  PK_HANG_LABELS = {
    1 => "Eurogold", 2 => "Higold", 3 => "Duraval", 4 => "Hafele", 5 => "Blum"
  }.freeze

  TAY_NANG_LABELS = {
    1 => "Blum Aventos HF",
    2 => "Blum Aventos HK top",
    3 => "Blum Aventos HL",
    4 => "Blum Aventos HS",
    5 => "Blum Aventos HK-S",
    6 => "Piston thủy lực"
  }.freeze

  def xml_esc(str)
    str.to_s.gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;").gsub('"', "&quot;").gsub("'", "&apos;")
  end

  unless method_defined?(:fmt_mm)
    def fmt_mm(v)
      f = v.to_f
      (f - f.round).abs < 0.06 ? f.round.to_s : format("%.1f", f)
    end
  end

  # ---------------- 1. TRICH XUAT DU LIEU KY THUAT CHUAN TU MO HINH SKETCHUP ----------------
  def collect_drawing_cabinets(scope = "all")
    insts = (scope.to_s == "selected") ? selected_nb_cabinets : all_nb_cabinets
    insts = all_nb_cabinets if insts.empty? && scope.to_s == "selected"
    return [] if insts.empty?

    specs = insts.map.with_index do |inst, idx|
      extract_cabinet_spec(inst, idx + 1)
    end
    specs.sort_by! { |s| [s[:he_tu], s[:world_x].round, s[:world_y].round, s[:world_z].round] }
    specs.each_with_index { |s, i| s[:index] = i + 1 }
    specs
  end

  def extract_cabinet_spec(inst, idx = 1)
    cfg = read_params(inst)
    inf = analyze_cabinet_for_dim(inst)
    tr  = inst.transformation
    orig = tr.origin

    rong     = inf[:rong].to_f
    saupb    = inf[:saupb].to_f
    cao      = inf[:cao].to_f
    he_tu    = inf[:he_tu].to_i
    loai_mod = inf[:loai_mod].to_i
    cao_chan = inf[:cao_chan].to_f
    day_van  = inf[:day_van].to_f
    ket_cau  = inf[:ket_cau].to_i
    sauthung = inf[:sauthung].to_f
    y0_thung = inf[:y0_thung].to_f
    z_top    = inf[:z_top].to_f
    loai_canh = inf[:loai_canh].to_i
    cao_pt   = inf[:cao_pt].to_f
    dtrum    = (ket_cau >= 4)
    nockin   = (he_tu == 2 || he_tu == 3 || cfg["m04_so_xa"].to_i == 3)
    sauhoi   = [2, 5, 7].include?(ket_cau) ? (sauthung - day_van) : sauthung
    noc_ly   = (ket_cau == 7) ? sauthung : sauhoi

    kieu_mo  = cfg["n06_kieu_mo"].to_i
    if he_tu == 2
      kieu_mo = 2 if [3, 4, 7, 12].include?(kieu_mo)
    else
      kieu_mo = 2 if [8, 9, 10, 11, 14].include?(kieu_mo)
      kieu_mo = 6 if he_tu == 3 && kieu_mo == 7
    end

    khe_tren = cfg["p01_khe_tren"].to_f
    khe_trai = cfg["p02_khe_trai"].to_f
    khe_phai = cfg["p03_khe_phai"].to_f
    khe_duoi = cfg["p04_khe_duoi"].to_f
    khe_giua = cfg["p05_khe_giua"].to_f
    z_canh   = cao_chan + khe_duoi
    h_canh   = [z_top - cao_chan - khe_tren - khe_duoi, 50.0].max
    so_dot   = [cfg["m05_so_dot"].to_i, 0].max
    so_xa    = cfg["m04_so_xa"].to_i
    rong_xa  = [cfg["m06_rong_xa"].to_f, 20.0].max
    huong_xa = cfg["m07_huong_xa"].to_i
    bo_day_t = (he_tu == 2 && loai_mod == 1) ? cfg["m08_bo_day_treo"].to_i : 0
    pk_loai  = cfg["n14_pk_loai"].to_i
    pk_hang  = cfg["n13_pk_hang"].to_i
    tn_type  = [[cfg["n26_tay_nang"].to_i, 1].max, 6].min
    ty_le_hf = [[cfg["n28_ty_le_hf"].to_f, 30.0].max, 70.0].min
    hien_bl  = (cfg["n08_bl_hien"].to_i == 1)
    bl_mep   = cfg["n09_bl_mep"].to_f

    is_go_cn = (loai_canh == 1 || loai_canh == 2)
    is_go_tn = (loai_canh == 5 || loai_canh == 6 || loai_canh == 7)
    is_go    = (is_go_cn || is_go_tn)
    is_kinh  = (loai_canh == 3 || loai_canh == 4 || loai_canh == 8)
    is_ck53  = (loai_canh == 4)
    w_bd     = cfg["w05_bien_dang"].to_s
    w_tay    = cfg["w07_tay_go"].to_s
    is_ll1d  = is_go_cn && %w[j_direct u_direct z_direct uj_direct uju_direct].include?(w_tay)
    is_go_bev = (is_go_cn && w_tay == "bevel_k") || (loai_canh == 7)

    d_canh = if is_go_tn
               20.0
             elsif is_go_cn && w_bd == "shaker_skd_o"
               23.0
             elsif is_ll1d
               21.0
             elsif is_go
               18.0
             elsif is_ck53
               18.0 + [cfg["n05_day_kinh"].to_f - 2.0, 0.0].max
             elsif loai_canh == 8
               [[cfg["n24_day_khung_bv"].to_f, 16.0].max, 28.0].min
             else
               20.0
             end

    w_don = [rong - khe_trai - khe_phai, 50.0].max
    w_doi = [(rong - khe_trai - khe_phai - khe_giua) / 2.0, 40.0].max

    has_lift   = (loai_canh > 0) && he_tu == 2 && [8, 9, 10, 11, 14].include?(kieu_mo)
    is_hf      = (loai_canh > 0) && he_tu == 2 && [9, 10].include?(kieu_mo)
    is_piston2 = (loai_canh > 0) && he_tu == 2 && (kieu_mo == 14)
    has_l      = (loai_canh > 0) && [1, 2, 5, 6].include?(kieu_mo)
    has_r      = (loai_canh > 0) && [2, 6, 13].include?(kieu_mo)
    has_pk     = [5, 6, 7, 10, 11].include?(kieu_mo)
    nk_cnt     = if loai_canh == 0 || he_tu == 2
                   0
                 elsif kieu_mo == 12
                   1
                 elsif kieu_mo == 4
                   3
                 elsif kieu_mo == 3 || kieu_mo == 7
                   if kieu_mo == 7 && [3, 4, 5].include?(pk_loai)
                     1
                   elsif kieu_mo == 7 && pk_loai == 2
                     3
                   else
                     2
                   end
                 else
                   0
                 end

    khe_nk_eff = ((is_go_bev || is_ll1d) && nk_cnt >= 2) ? [cfg["o06_khe_nk_vat"].to_f, 0.0].max : khe_giua
    nk_t1 = cfg["n10_nk_t1"].to_f
    nk_t2 = cfg["n11_nk_t2"].to_f
    nk_t3 = cfg["n12_nk_t3"].to_f
    nk_heights = []
    nk1_partial = false
    if nk_cnt == 1
      h1 = (nk_t1 > 20.0 && nk_t1 < h_canh - 80.0) ? nk_t1 : h_canh
      nk1_partial = (!has_pk && h1 < h_canh - 80.0)
      nk_heights = [h1]
    elsif nk_cnt == 2
      h1 = (nk_t1 > 20.0) ? nk_t1 : ((h_canh - khe_nk_eff) / 2.0)
      h2 = [h_canh - khe_nk_eff - h1, 40.0].max
      nk_heights = [h1, h2]
    elsif nk_cnt == 3
      h1 = (nk_t1 > 20.0) ? nk_t1 : ((h_canh - 2.0 * khe_nk_eff) / 3.0)
      h2 = (nk_t2 > 20.0) ? nk_t2 : ((h_canh - 2.0 * khe_nk_eff - h1) / 2.0)
      h3 = (nk_t3 > 20.0) ? nk_t3 : [h_canh - 2.0 * khe_nk_eff - h1 - h2, 40.0].max
      nk_heights = [h1, h2, h3]
    end

    holes = parse_cutouts(cfg["k01_khoet_lo"])
    notch_meta = {
      rong: rong, day_van: day_van, y0_thung: y0_thung, y_back_carc: y0_thung + sauthung,
      z_in0: cao_chan + day_van, z_in1: z_top - (nockin ? day_van : 0.0),
      cao_chan: cao_chan, z_top: z_top,
      day_x0: dtrum ? 0.0 : day_van, day_x1: dtrum ? rong : (rong - day_van),
      day_y0: y0_thung, day_y1: y0_thung + ((ket_cau == 7) ? sauthung : sauhoi),
      noc_x0: dtrum ? 0.0 : day_van, noc_x1: dtrum ? rong : (rong - day_van),
      noc_y0: y0_thung, noc_y1: y0_thung + noc_ly,
      hoi_y0: y0_thung, hoi_y1: y0_thung + sauhoi,
      hoi_z0: dtrum ? (cao_chan + day_van) : cao_chan,
      hoi_z1: dtrum ? (z_top - (nockin ? day_van : 0.0)) : z_top,
      hau_x0: [2, 5, 7].include?(ket_cau) ? 0.0 : day_van,
      hau_x1: [2, 5, 7].include?(ket_cau) ? rong : (rong - day_van),
      hau_z0: cao_chan + day_van, hau_z1: z_top - day_van
    }
    notch_regs = infer_notch_regions(holes, notch_meta)
    conn_l = read_conn_cache(inst, "_conn_l")
    conn_r = read_conn_cache(inst, "_conn_r")
    conn_cache = { "left" => !conn_l.empty?, "right" => !conn_r.empty? }

    # Tinh vi tri chan nhua thuc te (dong bo 100% voi rebuild_cabinet & filter_legs_for_notches)
    legs = []
    if he_tu != 2 && cao_chan > 0.5
      lui_pc = cfg["q02_lui_pchan"].to_f
      loai_pc = cfg["q01_loai_pchan"].to_i
      day_pc = [cfg["q03_day_pchan"].to_f, 5.0].max
      day_pc_eff = (is_kinh && (loai_pc == 1 || loai_pc == 4)) ? 19.0 : day_pc
      ly_f = y0_thung + lui_pc + day_pc_eff + 8.0
      ly_b = [saupb - 84.0, ly_f + 60.0].max
      ly_b = saupb - 54.0 if ly_b + 52.0 > saupb
      raw_legs = [
        ["Chan_Truoc_Trai", 0.0,         ly_f, 0.0],
        ["Chan_Truoc_Phai", rong - 86.0, ly_f, 180.0],
        ["Chan_Sau_Trai",   0.0,         ly_b, 0.0],
        ["Chan_Sau_Phai",   rong - 86.0, ly_b, 180.0]
      ]
      if rong >= 1000.0
        raw_legs << ["Chan_Giua_Truoc", rong / 2.0 - 52.0, ly_f, 0.0]
        raw_legs << ["Chan_Giua_Sau",   rong / 2.0 - 52.0, ly_b, 0.0]
      end
      filtered = notch_regs.empty? ? raw_legs : filter_legs_for_notches(raw_legs, cao_chan, ly_f + 56.0, notch_regs)
      legs = filtered.map { |_ln, lx, ly, _lr| [lx + 43.0, ly + 26.0] }
    end

    # Mo ta vat lieu canh chuan V46.5
    door_mat_label = if loai_canh == 0
                       "Không cánh (Khoang hở)"
                     elsif is_go_cn
                       b = WOOD_BRAND_LABELS[cfg["w01_hang_go"].to_s] || cfg["w01_hang_go"].to_s
                       s = WOOD_SURF_LABELS[cfg["w02_be_mat_go"].to_s] || cfg["w02_be_mat_go"].to_s
                       c = WOOD_CORE_LABELS[cfg["w03_cot_van"].to_s] || cfg["w03_cot_van"].to_s
                       code = cfg["w04_ma_mau_go"].to_s.strip
                       "Gỗ CN #{b} #{s}#{code.empty? ? '' : ' ' + code} (#{c}, #{fmt_mm(d_canh)}mm)"
                     elsif is_go_tn
                       st_n = { 5 => "Pano/Huỳnh soi", 6 => "Phẳng", 7 => "Vát 45°" }[loai_canh] || "Gỗ TN"
                       "Gỗ tự nhiên #{st_n} (20mm)"
                     elsif is_ck53
                       "Cánh kính khung nhôm CK53 (Kính #{fmt_mm(cfg['n05_day_kinh'])}mm)"
                     elsif loai_canh == 8
                       "Cánh kính Bo viền MR #{fmt_mm(cfg['n23_rong_khung_bv'])}×#{fmt_mm(cfg['n24_day_khung_bv'])}"
                     else
                       "Cánh kính khung nhôm CK20×20 (Kính #{fmt_mm(cfg['n05_day_kinh'])}mm)"
                     end

    # Tru kinh chuan V46.5
    rim_k = [cfg["n22_vien_kinh"].to_f, 0.0].max
    tru20_in = [cfg["n25_tru_kinh_20"].to_f, 0.0].max
    tru20_auto = (rim_k >= 5.0) ? (2.0 * ([rim_k - 3.0, 2.0].max + 1.0)) : (2.0 * ([rim_k * 0.45, 1.0].max + (rim_k - [rim_k * 0.45, 1.0].max) * 0.35))
    tru_kinh = is_ck53 ? (2.0 * rim_k) : (tru20_in > 0.01 ? tru20_in : tru20_auto)

    # Tinh danh sach chi tiet go, canh, phao/op, phu kien cho module nay
    spec = {
      index: idx,
      name: (cfg["a01_ten_module"].to_s.strip.empty? ? "Module_#{idx}" : cfg["a01_ten_module"].to_s.strip),
      cfg: cfg,
      he_tu: he_tu,
      he_tu_label: ({ 1 => "Tủ dưới", 2 => "Tủ treo", 3 => "Tủ đứng" }[he_tu] || "Tủ bếp"),
      loai_mod: loai_mod,
      loai_mod_label: ({ 1 => "Tiêu chuẩn", 2 => "Góc dưới", 3 => "Góc treo", 4 => "Thiết bị", 5 => "Tủ rượu" }[loai_mod] || "Tiêu chuẩn"),
      rong: rong, saupb: saupb, cao: cao,
      cao_chan: cao_chan, day_van: day_van, ket_cau: ket_cau,
      ket_cau_label: KET_CAU_LABELS[ket_cau] || "KC #{ket_cau}",
      sauthung: sauthung, sauhoi: sauhoi, noc_ly: noc_ly,
      y0_thung: y0_thung, z_top: z_top, cao_thung: z_top - cao_chan,
      z_canh: z_canh, h_canh: h_canh, cao_pt: cao_pt,
      dtrum: dtrum, nockin: nockin, so_dot: so_dot, so_xa: so_xa,
      rong_xa: rong_xa, huong_xa: huong_xa, bo_day_t: bo_day_t,
      loai_canh: loai_canh, is_go: is_go, is_go_cn: is_go_cn, is_go_tn: is_go_tn,
      is_kinh: is_kinh, is_ck53: is_ck53, d_canh: d_canh,
      door_mat_label: door_mat_label, tru_kinh: tru_kinh,
      kieu_mo: kieu_mo, kieu_mo_label: KIEU_MO_LABELS[kieu_mo] || "Kiểu #{kieu_mo}",
      w_don: w_don, w_doi: w_doi,
      khe_tren: khe_tren, khe_duoi: khe_duoi, khe_trai: khe_trai, khe_phai: khe_phai, khe_giua: khe_giua,
      has_lift: has_lift, is_hf: is_hf, is_piston2: is_piston2,
      has_l: has_l, has_r: has_r, has_pk: has_pk,
      nk_cnt: nk_cnt, nk_heights: nk_heights, nk1_partial: nk1_partial, khe_nk_eff: khe_nk_eff,
      pk_loai: pk_loai, pk_hang: pk_hang, tn_type: tn_type, ty_le_hf: ty_le_hf,
      hien_bl: hien_bl, bl_mep: bl_mep,
      holes: holes, notch_regs: notch_regs, conn_cache: conn_cache, legs: legs,
      world_x: orig.x.to_mm, world_y: orig.y.to_mm, world_z: orig.z.to_mm
    }
    spec[:bom] = compute_cabinet_bom(spec)
    spec
  end

  # ---------------- 2. TINH TOAN BOC VAN, BOC CANH, KINH & PHU KIEN (BOM) ----------------
  def compute_cabinet_bom(s)
    panels   = []
    doors    = []
    moldings = []
    hardware = []
    cfg = s[:cfg]
    dv  = s[:day_van]
    rw  = s[:rong]
    st  = s[:sauthung]
    sh  = s[:sauhoi]
    ct  = s[:cao_thung]
    kc  = s[:ket_cau]
    dtrum = s[:dtrum]
    h_hoi = dtrum ? (ct - dv - (s[:nockin] ? dv : 0.0)) : ct
    h_hoi = ct - dv if dtrum && !s[:nockin]
    # Hồi Trái & Hồi Phải
    panels << { part: "Hồi trái",  w: sh, h: h_hoi, t: dv, qty: 1, mat: "Ván thùng #{fmt_mm(dv)}mm", note: s[:holes].any? { |h| h["vt"] == "hoi_trai" } ? "Có khoét/khấu CNC" : "Dán 1 cạnh trước" }
    panels << { part: "Hồi phải",  w: sh, h: h_hoi, t: dv, qty: 1, mat: "Ván thùng #{fmt_mm(dv)}mm", note: s[:holes].any? { |h| h["vt"] == "hoi_phai" } ? "Có khoét/khấu CNC" : "Dán 1 cạnh trước" }

    # Đáy tủ
    if s[:bo_day_t] == 0
      w_day = dtrum ? rw : (rw - 2.0 * dv)
      d_day = (kc == 7) ? st : sh
      panels << { part: "Đáy tủ", w: w_day, h: d_day, t: dv, qty: 1, mat: "Ván thùng #{fmt_mm(dv)}mm", note: dtrum ? "Đáy trùm" : "Đáy lọt lòng" }
    elsif s[:bo_day_t] == 1 || s[:bo_day_t] == 2
      cnt_xd = (s[:bo_day_t] == 2) ? 2 : 1
      panels << { part: "Xà đáy tủ treo", w: rw - 2.0 * dv, h: [cfg["m10_cao_xa_day"].to_f, 20.0].max, t: dv, qty: cnt_xd, mat: "Ván thùng #{fmt_mm(dv)}mm", note: "Bỏ đáy hút mùi/giá bát" }
    end

    # Nóc hoặc Xà trên
    if s[:nockin]
      w_noc = dtrum ? rw : (rw - 2.0 * dv)
      panels << { part: "Nóc tủ", w: w_noc, h: s[:noc_ly], t: dv, qty: 1, mat: "Ván thùng #{fmt_mm(dv)}mm", note: (kc == 7) ? "Trùm kín Hậu (KC 7)" : "Nóc kín" }
    elsif s[:so_xa] > 0
      panels << { part: "Xà giằng trên", w: rw - 2.0 * dv, h: s[:rong_xa], t: dv, qty: s[:so_xa], mat: "Ván thùng #{fmt_mm(dv)}mm", note: (s[:huong_xa] == 2) ? "Xoay đứng" : "Nằm ngang" }
    end

    # Hậu tủ
    if kc == 6
      panels << { part: "Hậu chèn giữa (9mm)", w: rw - 2.0 * dv, h: [ct - 2.0 * dv - 160.0, 100.0].max, t: 9.0, qty: 1, mat: "Ván hậu 9mm", note: "Chèn giữa 2 xà sau" }
      panels << { part: "Xà hậu trên/dưới", w: rw - 2.0 * dv, h: 80.0, t: dv, qty: 2, mat: "Ván thùng #{fmt_mm(dv)}mm", note: "KC 6" }
    else
      t_hau = [2, 5, 7].include?(kc) ? dv : 9.0
      w_hau = [2, 5, 7].include?(kc) ? rw : (rw - 2.0 * dv + ([1, 4].include?(kc) ? 14.0 : 0.0))
      h_hau = (kc == 7) ? (ct - 2.0 * dv) : ([2, 5].include?(kc) ? ct : (ct - 2.0 * dv + ([1, 4].include?(kc) ? 14.0 : 0.0)))
      panels << { part: "Hậu tủ", w: w_hau, h: h_hau, t: t_hau, qty: 1, mat: "Ván hậu #{fmt_mm(t_hau)}mm", note: s[:ket_cau_label] }
    end

    # Đợt ngang & Đợt ngăn đặc biệt
    dot_ly = [st - 20.0 - dv - (kc == 3 ? 15.0 : 0.0), 80.0].max
    if s[:is_piston2]
      panels << { part: "Đợt ngăn giữa (Lật đôi 2T)", w: rw - 2.0 * dv, h: dot_ly + 10.0, t: dv, qty: 1, mat: "Ván thùng #{fmt_mm(dv)}mm", note: "Bắt đế bản lề tầng dưới" }
    elsif s[:nk1_partial]
      panels << { part: "Đợt ngăn trên NK đơn", w: rw - 2.0 * dv, h: dot_ly + 8.0, t: dv, qty: 1, mat: "Ván thùng #{fmt_mm(dv)}mm", note: "Ngăn khoang trên ngăn kéo" }
      if s[:so_dot] > 0
        panels << { part: "Đợt khoang trên", w: rw - 2.0 * dv, h: dot_ly, t: dv, qty: s[:so_dot], mat: "Ván thùng #{fmt_mm(dv)}mm", note: "Chia tầng khoang trên" }
      end
    elsif s[:so_dot] > 0 && s[:nk_cnt] == 0 && !s[:has_pk]
      panels << { part: "Đợt ngang di động", w: rw - 2.0 * dv, h: dot_ly, t: dv, qty: s[:so_dot], mat: "Ván thùng #{fmt_mm(dv)}mm", note: "Dán 1 cạnh trước" }
    end

    # Hộp ngăn kéo (5 chi tiết / 1 ngăn kéo)
    if s[:nk_cnt] >= 1 && !s[:has_pk]
      d_nk = [st - 60.0 - dv, 120.0].max
      w_nk_in = [rw - 2.0 * dv - 26.0, 80.0].max
      s[:nk_heights].each_with_index do |ht, idx|
        bh = (s[:nk_cnt] == 1 && ht > 360.0) ? [[ht * 0.36, 160.0].max, 220.0].min : (ht > 180.0 ? 140.0 : [ht - 35.0, 45.0].max)
        panels << { part: "Thành hộp NK#{idx + 1} (Trái/Phải)", w: d_nk, h: bh, t: dv, qty: 2, mat: "Ván thùng #{fmt_mm(dv)}mm", note: "Hộp ngăn kéo" }
        panels << { part: "Thành hộp NK#{idx + 1} (Trước/Sau)", w: [w_nk_in - 2.0 * dv, 40.0].max, h: bh, t: dv, qty: 2, mat: "Ván thùng #{fmt_mm(dv)}mm", note: "Hộp ngăn kéo" }
        panels << { part: "Đáy hộp NK#{idx + 1} (9mm)", w: [w_nk_in - 2.0 * dv, 40.0].max, h: [d_nk - 2.0 * dv, 40.0].max, t: 9.0, qty: 1, mat: "Ván hậu 9mm", note: "Đáy ngăn kéo" }
      end
    end

    # Ván bịt hốc khấu kỹ thuật
    s[:notch_regs].each_with_index do |reg, ridx|
      next unless reg[:infill]
      nw = [reg[:x1] - reg[:x0], 20.0].max
      nd = [reg[:y1] - reg[:y0], 20.0].max
      nh = [reg[:z1] - reg[:z0], 20.0].max
      panels << { part: "Ván bịt hốc khấu ##{ridx + 1}", w: nw, h: nh, t: dv, qty: 1, mat: "Ván thùng #{fmt_mm(dv)}mm", note: "Sâu #{fmt_mm(nd)}mm (#{reg[:vpos]})" }
    end

    # ---- BÓC CÁNH & KÍNH ----
    add_door_bom = lambda do |label, dw, dh, qty, note|
      gw = s[:is_kinh] ? [dw - s[:tru_kinh], 20.0].max : 0.0
      gh = s[:is_kinh] ? [dh - s[:tru_kinh], 20.0].max : 0.0
      doors << {
        part: label, w: dw, h: dh, t: s[:d_canh], qty: qty,
        mat: s[:door_mat_label],
        glass_w: gw, glass_h: gh,
        note: note
      }
    end

    if s[:loai_canh] > 0 && s[:loai_mod] == 1
      if s[:is_hf] || s[:is_piston2]
        h_bot = [(s[:h_canh] - s[:khe_giua]) * (s[:ty_le_hf] / 100.0), 80.0].max
        h_top = [s[:h_canh] - s[:khe_giua] - h_bot, 80.0].max
        tag_m = s[:is_piston2] ? "Lật đôi Piston 2T" : "Blum Aventos HF"
        add_door_bom.call("Cánh lật dưới (#{tag_m})", s[:w_don], h_bot, 1, "Bắt tay nắm dưới")
        add_door_bom.call("Cánh lật trên (#{tag_m})", s[:w_don], h_top, 1, s[:is_piston2] ? "Độc lập tầng trên" : "Gập đôi tầng trên")
      elsif s[:has_lift]
        add_door_bom.call("Cánh lật mở đơn", s[:w_don], s[:h_canh], 1, TAY_NANG_LABELS[s[:tn_type]] || "Tay nâng")
      elsif s[:nk_cnt] >= 1
        s[:nk_heights].each_with_index do |ht, idx|
          lbl = (s[:nk_cnt] == 1) ? "Mặt cánh ngăn kéo mở đơn" : "Mặt cánh ngăn kéo T#{idx + 1}"
          add_door_bom.call(lbl, s[:w_don], ht, 1, s[:has_pk] ? (PK_LOAI_LABELS[s[:pk_loai]] || "Phụ kiện kéo") : "Ray trượt ngăn kéo")
        end
      elsif s[:has_l] && s[:has_r]
        add_door_bom.call("Cánh mở đôi (Trái & Phải)", s[:w_doi], s[:h_canh], 2, "Mở đôi cánh")
      elsif s[:has_l]
        add_door_bom.call("Cánh mở trái", s[:w_don], s[:h_canh], 1, "Bản lề bên trái")
      elsif s[:has_r]
        add_door_bom.call("Cánh mở phải", s[:w_don], s[:h_canh], 1, "Bản lề bên phải")
      end
    elsif s[:loai_canh] > 0
      # Module đặc biệt (Góc / Thiết bị / Rượu)
      add_door_bom.call("Hệ cánh #{s[:loai_mod_label]}", s[:w_don], s[:h_canh], (s[:loai_mod] == 2 || s[:loai_mod] == 3) ? 2 : 1, "Theo kích thước module")
    end

    # ---- PHÀO & ỐP ----
    ptc_vt = cfg["s01_ptc_vi_tri"].to_i
    phao_mat = s[:is_kinh] ? "Phào nhôm kính 19×19" : "Phào gỗ đồng màu"
    if s[:loai_canh] > 0 && (ptc_vt == 1 || ptc_vt == 3) && cfg["s02_ptc_rong_trai"].to_f > 0
      h_ptl = cfg["s03_ptc_cao_trai"].to_f > 0 ? cfg["s03_ptc_cao_trai"].to_f : s[:h_canh]
      moldings << { part: "Phào thoát cánh trái", w: cfg["s02_ptc_rong_trai"].to_f, h: h_ptl, qty: 1, mat: phao_mat }
    end
    if s[:loai_canh] > 0 && (ptc_vt == 2 || ptc_vt == 3) && cfg["s04_ptc_rong_phai"].to_f > 0
      h_ptr = cfg["s05_ptc_cao_phai"].to_f > 0 ? cfg["s05_ptc_cao_phai"].to_f : s[:h_canh]
      moldings << { part: "Phào thoát cánh phải", w: cfg["s04_ptc_rong_phai"].to_f, h: h_ptr, qty: 1, mat: phao_mat }
    end
    if s[:he_tu] != 1 && cfg["r01_loai_pthoat"].to_i > 0 && s[:cao_pt] > 0
      moldings << { part: "Phào nóc tủ", w: rw, h: s[:cao_pt], qty: 1, mat: phao_mat }
    end
    if s[:he_tu] != 2 && cfg["q01_loai_pchan"].to_i > 0 && s[:cao_chan] > 0
      h_pc = cfg["q04_cao_pchan"].to_f > 0 ? cfg["q04_cao_pchan"].to_f : s[:cao_chan]
      moldings << { part: "Phào chân tủ", w: rw, h: h_pc, qty: 1, mat: phao_mat }
    end
    op_hoi = cfg["t01_op_hoi"].to_i
    if op_hoi > 0
      op_mat = { 1 => "Ốp kính #{fmt_mm(cfg['t06_op_day_kinh'])}mm", 2 => "Ốp khung nhôm 53", 3 => "Ốp khung nhôm 20×20", 4 => "Ốp ván gỗ đồng màu" }[cfg["t03_op_loai"].to_i] || "Ốp hồi"
      moldings << { part: "Ốp hồi ngoài", w: s[:saupb], h: s[:cao], qty: (op_hoi == 3 ? 2 : 1), mat: op_mat }
    end

    # ---- PHỤ KIỆN & LIÊN KẾT ----
    bl_per_door = (s[:h_canh] < 900.0) ? 2 : (s[:h_canh] < 1500.0 ? 3 : 4)
    if s[:has_l] || s[:has_r]
      cnt_d = (s[:has_l] ? 1 : 0) + (s[:has_r] ? 1 : 0)
      hardware << { item: "Bản lề giảm chấn (Chén #{s[:is_go] || s[:is_ck53] ? 'Ø35' : 'Ø15'})", qty: cnt_d * bl_per_door, unit: "Chiếc", note: "#{bl_per_door}/cánh" }
    end
    if s[:is_piston2]
      bl_top = (s[:w_don] >= 900.0) ? 3 : 2
      hardware << { item: "Piston thủy lực cánh lật (2 tầng độc lập)", qty: 4, unit: "Chiếc", note: "2 cặp trên/dưới" }
      hardware << { item: "Bản lề bật nóc/đợt (Lật đôi 2T)", qty: bl_top * 2, unit: "Chiếc", note: "#{bl_top}/tầng" }
    elsif s[:is_hf]
      bl_top = (s[:w_don] >= 900.0) ? 3 : 2
      hardware << { item: "Bộ tay nâng Blum Aventos HF (Gập đôi)", qty: 1, unit: "Bộ", note: "Kèm 2 bản lề giữa" }
      hardware << { item: "Bản lề bật nóc Blum HF", qty: bl_top, unit: "Chiếc", note: "Đế bắt nóc 37/32mm" }
    elsif s[:has_lift]
      bl_top = (s[:w_don] >= 900.0) ? 3 : 2
      hardware << { item: "Bộ tay nâng #{TAY_NANG_LABELS[s[:tn_type]] || 'Blum'} (Lật đơn)", qty: 1, unit: "Bộ", note: "2 bên trái/phải" }
      hardware << { item: "Bản lề bật nóc (Lật đơn)", qty: bl_top, unit: "Chiếc", note: "Đế bắt nóc" } if [2, 5, 6].include?(s[:tn_type])
    end
    if s[:nk_cnt] >= 1 && !s[:has_pk]
      hardware << { item: "Bộ ray trượt giảm chấn (#{fmt_mm([st - 60.0 - dv, 300.0].max)}mm)", qty: s[:nk_cnt], unit: "Bộ", note: (s[:nk_cnt] == 1 ? "Ngăn kéo mở đơn" : "#{s[:nk_cnt]} tầng") }
    end
    if s[:has_pk]
      hardware << { item: "#{PK_HANG_LABELS[s[:pk_hang]] || 'Eurogold'} — #{PK_LOAI_LABELS[s[:pk_loai]] || 'Phụ kiện khoang'}", qty: 1, unit: "Bộ", note: (cfg["n15_pk_dong"].to_i == 1 ? "Inox 304" : "Hộp nhôm") }
    end
    if s[:legs].any?
      hardware << { item: "Chân nhựa tăng chỉnh H=#{fmt_mm(s[:cao_chan])}mm", qty: s[:legs].size, unit: "Chiếc", note: "4 lỗ vít Ø3mm/chân" }
    end
    if s[:he_tu] == 2 && cfg["u30_treo_kieu"].to_i > 0
      hardware << { item: (cfg["u30_treo_kieu"].to_i == 1 ? "Bas treo tủ âm 3D + Thanh ray" : "Ke treo / Bắt nở tường"), qty: 2, unit: "Chiếc", note: "Trái & Phải" }
    end
    c_cnt = ((s[:conn_cache]["left"] ? 4 : 0) + (s[:conn_cache]["right"] ? 4 : 0))
    hardware << { item: "Ốc liên kết thùng Ø5.5mm", qty: c_cnt, unit: "Bộ", note: "Khoan CNC 2 hồi" } if c_cnt > 0

    { panels: panels, doors: doors, moldings: moldings, hardware: hardware }
  end

  # ---------------- 3. RENDER KHUNG TEN 4 MAU CHUAN CAD 2D NB ----------------
  def svg_dim_h(x1, x2, y, label, tick = 5.0, col = "#dc2626", font_sz = 9.5)
    return "" if (x2 - x1).abs < 2.0
    mx = (x1 + x2) * 0.5
    <<~SVG
      <g class="dim-h">
        <line x1="#{format('%.1f', x1)}" y1="#{format('%.1f', y)}" x2="#{format('%.1f', x2)}" y2="#{format('%.1f', y)}" stroke="#{col}" stroke-width="0.9"/>
        <line x1="#{format('%.1f', x1 - tick * 0.7)}" y1="#{format('%.1f', y + tick * 0.7)}" x2="#{format('%.1f', x1 + tick * 0.7)}" y2="#{format('%.1f', y - tick * 0.7)}" stroke="#{col}" stroke-width="1.3"/>
        <line x1="#{format('%.1f', x2 - tick * 0.7)}" y1="#{format('%.1f', y + tick * 0.7)}" x2="#{format('%.1f', x2 + tick * 0.7)}" y2="#{format('%.1f', y - tick * 0.7)}" stroke="#{col}" stroke-width="1.3"/>
        <rect x="#{format('%.1f', mx - 18)}" y="#{format('%.1f', y - font_sz - 2)}" width="36" height="#{format('%.1f', font_sz + 2)}" fill="#ffffff" fill-opacity="0.88"/>
        <text x="#{format('%.1f', mx)}" y="#{format('%.1f', y - 3)}" text-anchor="middle" font-size="#{font_sz}" font-weight="700" fill="#{col}">#{xml_esc(label)}</text>
      </g>
    SVG
  end

  def svg_dim_v(x, y1, y2, label, tick = 5.0, col = "#dc2626", font_sz = 9.5)
    return "" if (y2 - y1).abs < 2.0
    my = (y1 + y2) * 0.5
    <<~SVG
      <g class="dim-v">
        <line x1="#{format('%.1f', x)}" y1="#{format('%.1f', y1)}" x2="#{format('%.1f', x)}" y2="#{format('%.1f', y2)}" stroke="#{col}" stroke-width="0.9"/>
        <line x1="#{format('%.1f', x - tick * 0.7)}" y1="#{format('%.1f', y1 + tick * 0.7)}" x2="#{format('%.1f', x + tick * 0.7)}" y2="#{format('%.1f', y1 - tick * 0.7)}" stroke="#{col}" stroke-width="1.3"/>
        <line x1="#{format('%.1f', x - tick * 0.7)}" y1="#{format('%.1f', y2 + tick * 0.7)}" x2="#{format('%.1f', x + tick * 0.7)}" y2="#{format('%.1f', y2 - tick * 0.7)}" stroke="#{col}" stroke-width="1.3"/>
        <g transform="translate(#{format('%.1f', x - 4)},#{format('%.1f', my)}) rotate(-90)">
          <rect x="-18" y="#{-font_sz}" width="36" height="#{font_sz + 2}" fill="#ffffff" fill-opacity="0.88"/>
          <text x="0" y="-2" text-anchor="middle" font-size="#{font_sz}" font-weight="700" fill="#{col}">#{xml_esc(label)}</text>
        </g>
      </g>
    SVG
  end

  # Ve ky hieu mo canh tren mat dung SVG (mo trai, mo phai, mo doi, NK 1/2/3 tang, lat don, Blum HF, Piston 2 tang)
  def svg_door_front_symbols(s, x0, y0, w_px, h_px, scale)
    out = []
    # Khung canh
    if s[:loai_canh] == 0
      # Khoang ho + dot
      out << %(<rect x="#{format('%.1f', x0 + 3)}" y="#{format('%.1f', y0 + 3)}" width="#{format('%.1f', [w_px - 6, 2].max)}" height="#{format('%.1f', [h_px - 6, 2].max)}" fill="#f8fafc" stroke="#94a3b8" stroke-dasharray="4 3" stroke-width="0.8"/>)
      if s[:so_dot] > 0
        s[:so_dot].times do |i|
          sy = y0 + h_px * ((i + 1).to_f / (s[:so_dot] + 1.0))
          out << %(<line x1="#{format('%.1f', x0 + 3)}" y1="#{format('%.1f', sy)}" x2="#{format('%.1f', x0 + w_px - 3)}" y2="#{format('%.1f', sy)}" stroke="#475569" stroke-width="1.4"/>)
        end
      end
      return out.join("\n")
    end

    fill_d = s[:is_kinh] ? "#e0f2fe" : "#fef3c7"
    stroke_d = "#0f172a"
    sw_sym = "#2563eb"

    if s[:is_hf] || s[:is_piston2]
      tl = s[:ty_le_hf] / 100.0
      h_bot = h_px * tl
      h_top = h_px - h_bot
      # Canh tren
      out << %(<rect x="#{format('%.1f', x0)}" y="#{format('%.1f', y0)}" width="#{format('%.1f', w_px)}" height="#{format('%.1f', h_top - 1)}" fill="#{fill_d}" stroke="#{stroke_d}" stroke-width="1.1"/>)
      # Canh duoi
      out << %(<rect x="#{format('%.1f', x0)}" y="#{format('%.1f', y0 + h_top + 1)}" width="#{format('%.1f', w_px)}" height="#{format('%.1f', h_bot - 1)}" fill="#{fill_d}" stroke="#{stroke_d}" stroke-width="1.1"/>)
      # Ky hieu lat len (mui ten V nguoc huong dinh)
      out << %(<polyline points="#{format('%.1f', x0 + 3)},#{format('%.1f', y0 + h_top - 2)} #{format('%.1f', x0 + w_px * 0.5)},#{format('%.1f', y0 + 3)} #{format('%.1f', x0 + w_px - 3)},#{format('%.1f', y0 + h_top - 2)}" fill="none" stroke="#{sw_sym}" stroke-dasharray="4 3" stroke-width="0.9"/>)
      out << %(<polyline points="#{format('%.1f', x0 + 3)},#{format('%.1f', y0 + h_px - 2)} #{format('%.1f', x0 + w_px * 0.5)},#{format('%.1f', y0 + h_top + 3)} #{format('%.1f', x0 + w_px - 3)},#{format('%.1f', y0 + h_px - 2)}" fill="none" stroke="#{sw_sym}" stroke-dasharray="4 3" stroke-width="0.9"/>)
      # Neu Piston 2 tang thi ve them net dot ngan giua dam
      if s[:is_piston2]
        out << %(<line x1="#{format('%.1f', x0)}" y1="#{format('%.1f', y0 + h_top)}" x2="#{format('%.1f', x0 + w_px)}" y2="#{format('%.1f', y0 + h_top)}" stroke="#0f172a" stroke-width="2.0"/>)
      end
      tag_txt = s[:is_piston2] ? "LẬT ĐÔI PISTON 2T" : "BLUM AVENTOS HF"
      out << %(<text x="#{format('%.1f', x0 + w_px * 0.5)}" y="#{format('%.1f', y0 + h_top * 0.5 + 3)}" text-anchor="middle" font-size="7.5" font-weight="700" fill="#1d4ed8">#{tag_txt}</text>)
    elsif s[:has_lift]
      out << %(<rect x="#{format('%.1f', x0)}" y="#{format('%.1f', y0)}" width="#{format('%.1f', w_px)}" height="#{format('%.1f', h_px)}" fill="#{fill_d}" stroke="#{stroke_d}" stroke-width="1.1"/>)
      out << %(<polyline points="#{format('%.1f', x0 + 3)},#{format('%.1f', y0 + h_px - 3)} #{format('%.1f', x0 + w_px * 0.5)},#{format('%.1f', y0 + 3)} #{format('%.1f', x0 + w_px - 3)},#{format('%.1f', y0 + h_px - 3)}" fill="none" stroke="#{sw_sym}" stroke-dasharray="4 3" stroke-width="1.0"/>)
      out << %(<text x="#{format('%.1f', x0 + w_px * 0.5)}" y="#{format('%.1f', y0 + h_px * 0.55)}" text-anchor="middle" font-size="8" font-weight="700" fill="#1d4ed8">LẬT ĐƠN</text>)
    elsif s[:nk_cnt] >= 1
      tot_h_mm = [s[:h_canh], 50.0].max
      y_cur_bot = y0 + h_px
      s[:nk_heights].each_with_index do |ht, idx|
        th_px = h_px * (ht / tot_h_mm)
        ty = y_cur_bot - th_px
        out << %(<rect x="#{format('%.1f', x0)}" y="#{format('%.1f', ty)}" width="#{format('%.1f', w_px)}" height="#{format('%.1f', [th_px - 1.5, 4].max)}" fill="#{fill_d}" stroke="#{stroke_d}" stroke-width="1.1"/>)
        # Tay nam ngan keo ngang o mep tren
        hw = [w_px * 0.35, 16.0].max
        out << %(<line x1="#{format('%.1f', x0 + (w_px - hw) * 0.5)}" y1="#{format('%.1f', ty + 5)}" x2="#{format('%.1f', x0 + (w_px + hw) * 0.5)}" y2="#{format('%.1f', ty + 5)}" stroke="#334155" stroke-width="2.0" stroke-linecap="round"/>)
        lbl = (s[:nk_cnt] == 1) ? "NK ĐƠN (#{fmt_mm(ht)})" : "NK#{idx + 1} (#{fmt_mm(ht)})"
        out << %(<text x="#{format('%.1f', x0 + w_px * 0.5)}" y="#{format('%.1f', ty + th_px * 0.55)}" text-anchor="middle" font-size="7.5" font-weight="700" fill="#0f766e">#{lbl}</text>)
        y_cur_bot = ty
      end
      if s[:nk1_partial] && y_cur_bot > y0 + 8
        out << %(<rect x="#{format('%.1f', x0 + 2)}" y="#{format('%.1f', y0 + 2)}" width="#{format('%.1f', w_px - 4)}" height="#{format('%.1f', y_cur_bot - y0 - 4)}" fill="#f8fafc" stroke="#64748b" stroke-dasharray="3 3" stroke-width="0.9"/>)
        out << %(<text x="#{format('%.1f', x0 + w_px * 0.5)}" y="#{format('%.1f', y0 + (y_cur_bot - y0) * 0.54)}" text-anchor="middle" font-size="7.5" fill="#475569">KHOANG HỞ / ĐỢT</text>)
      end
    elsif s[:has_l] && s[:has_r]
      hw = w_px * 0.5
      out << %(<rect x="#{format('%.1f', x0)}" y="#{format('%.1f', y0)}" width="#{format('%.1f', hw - 0.8)}" height="#{format('%.1f', h_px)}" fill="#{fill_d}" stroke="#{stroke_d}" stroke-width="1.1"/>)
      out << %(<rect x="#{format('%.1f', x0 + hw + 0.8)}" y="#{format('%.1f', y0)}" width="#{format('%.1f', hw - 0.8)}" height="#{format('%.1f', h_px)}" fill="#{fill_d}" stroke="#{stroke_d}" stroke-width="1.1"/>)
      # Ky hieu mo doi canh (< >)
      out << %(<polyline points="#{format('%.1f', x0 + 2)},#{format('%.1f', y0 + 2)} #{format('%.1f', x0 + hw - 2)},#{format('%.1f', y0 + h_px * 0.5)} #{format('%.1f', x0 + 2)},#{format('%.1f', y0 + h_px - 2)}" fill="none" stroke="#{sw_sym}" stroke-dasharray="4 3" stroke-width="0.9"/>)
      out << %(<polyline points="#{format('%.1f', x0 + w_px - 2)},#{format('%.1f', y0 + 2)} #{format('%.1f', x0 + hw + 2)},#{format('%.1f', y0 + h_px * 0.5)} #{format('%.1f', x0 + w_px - 2)},#{format('%.1f', y0 + h_px - 2)}" fill="none" stroke="#{sw_sym}" stroke-dasharray="4 3" stroke-width="0.9"/>)
    elsif s[:has_l]
      out << %(<rect x="#{format('%.1f', x0)}" y="#{format('%.1f', y0)}" width="#{format('%.1f', w_px)}" height="#{format('%.1f', h_px)}" fill="#{fill_d}" stroke="#{stroke_d}" stroke-width="1.1"/>)
      out << %(<polyline points="#{format('%.1f', x0 + 2)},#{format('%.1f', y0 + 2)} #{format('%.1f', x0 + w_px - 2)},#{format('%.1f', y0 + h_px * 0.5)} #{format('%.1f', x0 + 2)},#{format('%.1f', y0 + h_px - 2)}" fill="none" stroke="#{sw_sym}" stroke-dasharray="4 3" stroke-width="0.9"/>)
    elsif s[:has_r]
      out << %(<rect x="#{format('%.1f', x0)}" y="#{format('%.1f', y0)}" width="#{format('%.1f', w_px)}" height="#{format('%.1f', h_px)}" fill="#{fill_d}" stroke="#{stroke_d}" stroke-width="1.1"/>)
      out << %(<polyline points="#{format('%.1f', x0 + w_px - 2)},#{format('%.1f', y0 + 2)} #{format('%.1f', x0 + 2)},#{format('%.1f', y0 + h_px * 0.5)} #{format('%.1f', x0 + w_px - 2)},#{format('%.1f', y0 + h_px - 2)}" fill="none" stroke="#{sw_sym}" stroke-dasharray="4 3" stroke-width="0.9"/>)
    end
    out.join("\n")
  end

  # Khung ban ve 1122 x 793 (Ty le A3/A4 ngang chuan CAD 2D NB) voi 4 mau khung ten
  def wrap_cad_sheet(opts, sheet_no, total_sheets, sheet_title, sheet_sub, body_svg_proc)
    w = 1122.0
    h = 793.0
    m = 18.0
    style = opts["template_style"].to_s
    date_str = Time.now.strftime("%d/%m/%Y")
    proj  = opts["project_name"].to_s
    cust  = opts["customer_name"].to_s
    comp  = opts["company_name"].to_s
    des   = opts["designer_name"].to_s
    code  = "#{opts['drawing_code']}-#{format('%02d', sheet_no)}"

    # Tinh vung ve (content box) theo tung mau khung ten
    if style == "cad_right_iso"
      tb_w = 178.0
      cx, cy, cw, ch = m + 8, m + 8, (w - 2 * m - tb_w - 16), (h - 2 * m - 16)
      frame_svg = <<~SVG
        <title>#{xml_esc(sheet_title)}</title>
        <rect x="#{m}" y="#{m}" width="#{w - 2*m}" height="#{h - 2*m}" fill="#ffffff" stroke="#0f172a" stroke-width="2.0"/>
        <rect x="#{w - m - tb_w}" y="#{m}" width="#{tb_w}" height="#{h - 2*m}" fill="#f8fafc" stroke="#0f172a" stroke-width="1.4"/>
        <rect x="#{w - m - tb_w}" y="#{m}" width="#{tb_w}" height="64" fill="#0f172a"/>
        <text x="#{w - m - tb_w/2}" y="#{m + 27}" text-anchor="middle" font-size="11.5" font-weight="800" fill="#38bdf8">#{xml_esc(comp)}</text>
        <text x="#{w - m - tb_w/2}" y="#{m + 47}" text-anchor="middle" font-size="9" fill="#cbd5e1">ISO TECHNICAL SHEET</text>
        <line x1="#{w - m - tb_w}" y1="#{m + 145}" x2="#{w - m}" y2="#{m + 145}" stroke="#0f172a" stroke-width="1"/>
        <text x="#{w - m - tb_w + 8}" y="#{m + 82}" font-size="8" font-weight="700" fill="#64748b">CÔNG TRÌNH / DỰ ÁN</text>
        <text x="#{w - m - tb_w + 8}" y="#{m + 100}" font-size="10" font-weight="800" fill="#0f172a">#{xml_esc(proj[0, 24])}</text>
        <text x="#{w - m - tb_w + 8}" y="#{m + 122}" font-size="8.5" fill="#334155">CĐT: #{xml_esc(cust[0, 24])}</text>
        <line x1="#{w - m - tb_w}" y1="#{m + 280}" x2="#{w - m}" y2="#{m + 280}" stroke="#0f172a" stroke-width="1"/>
        <text x="#{w - m - tb_w + 8}" y="#{m + 164}" font-size="8" font-weight="700" fill="#64748b">TÊN BẢN VẼ</text>
        <text x="#{w - m - tb_w + 8}" y="#{m + 183}" font-size="9.5" font-weight="800" fill="#1e3a8a">#{xml_esc(sheet_title[0, 22])}</text>
        <text x="#{w - m - tb_w + 8}" y="#{m + 198}" font-size="9.5" font-weight="800" fill="#1e3a8a">#{xml_esc(sheet_title[22, 24].to_s)}</text>
        <text x="#{w - m - tb_w + 8}" y="#{m + 218}" font-size="8" fill="#475569">#{xml_esc(sheet_sub[0, 28])}</text>
        <text x="#{w - m - tb_w + 8}" y="#{m + 305}" font-size="8" font-weight="700" fill="#64748b">GHI CHÚ XƯỞNG CNC</text>
        <text x="#{w - m - tb_w + 8}" y="#{m + 324}" font-size="8.5" fill="#334155">• Đơn vị kích thước: mm</text>
        <text x="#{w - m - tb_w + 8}" y="#{m + 340}" font-size="8.5" fill="#334155">• Đế bản lề: 37 / 32mm</text>
        <text x="#{w - m - tb_w + 8}" y="#{m + 356}" font-size="8.5" fill="#334155">• Lỗ chân nhựa: 4×Ø3mm</text>
        <text x="#{w - m - tb_w + 8}" y="#{m + 372}" font-size="8.5" fill="#334155">• Liên kết hồi: 4×Ø5.5mm</text>
        <line x1="#{w - m - tb_w}" y1="#{h - m - 110}" x2="#{w - m}" y2="#{h - m - 110}" stroke="#0f172a" stroke-width="1"/>
        <text x="#{w - m - tb_w + 8}" y="#{h - m - 90}" font-size="8.5" fill="#334155">Thiết kế: <tspan font-weight="700">#{xml_esc(des)}</tspan></text>
        <text x="#{w - m - tb_w + 8}" y="#{h - m - 70}" font-size="8.5" fill="#334155">Ngày lập: <tspan font-weight="700">#{date_str}</tspan></text>
        <text x="#{w - m - tb_w + 8}" y="#{h - m - 50}" font-size="8.5" fill="#334155">Ký hiệu: <tspan font-weight="700" fill="#dc2626">#{xml_esc(code)}</tspan></text>
        <text x="#{w - m - tb_w + 8}" y="#{h - m - 24}" font-size="13" font-weight="800" fill="#0f172a">TỜ #{sheet_no} / #{total_sheets}</text>
      SVG
    elsif style == "modern_banner"
      hd_h = 46.0
      ft_h = 28.0
      cx, cy, cw, ch = m + 8, m + hd_h + 8, (w - 2 * m - 16), (h - 2 * m - hd_h - ft_h - 16)
      frame_svg = <<~SVG
        <rect x="#{m}" y="#{m}" width="#{w - 2*m}" height="#{h - 2*m}" fill="#ffffff" stroke="#0f172a" stroke-width="1.8"/>
        <rect x="#{m}" y="#{m}" width="#{w - 2*m}" height="#{hd_h}" fill="#0f172a"/>
        <text x="#{m + 14}" y="#{m + 20}" font-size="12.5" font-weight="800" fill="#ffffff">#{xml_esc(sheet_title)}</text>
        <text x="#{m + 14}" y="#{m + 36}" font-size="9" fill="#94a3b8">#{xml_esc(sheet_sub)}  •  #{xml_esc(proj)} (#{xml_esc(cust)})</text>
        <rect x="#{w - m - 155}" y="#{m + 8}" width="145" height="30" rx="4" fill="#10b981"/>
        <text x="#{w - m - 82}" y="#{m + 27}" text-anchor="middle" font-size="10.5" font-weight="800" fill="#062019">#{xml_esc(code)}  |  #{sheet_no}/#{total_sheets}</text>
        <rect x="#{m}" y="#{h - m - ft_h}" width="#{w - 2*m}" height="#{ft_h}" fill="#f1f5f9" stroke="#0f172a" stroke-width="1.0"/>
        <text x="#{m + 12}" y="#{h - m - 10}" font-size="9" font-weight="700" fill="#0f172a">#{xml_esc(comp)}</text>
        <text x="#{w * 0.5}" y="#{h - m - 10}" text-anchor="middle" font-size="8.5" fill="#475569">Đơn vị: mm • NB Tủ Bếp Pro V47.0 (Chuẩn CAD 2D NB)</text>
        <text x="#{w - m - 12}" y="#{h - m - 10}" text-anchor="end" font-size="9" fill="#334155">KTS: #{xml_esc(des)} • #{date_str}</text>
      SVG
    else
      # classic_bottom (4 cols) & workshop_spec (5 cols with workshop CNC spec box)
      tb_h = (style == "workshop_spec") ? 86.0 : 76.0
      cx, cy, cw, ch = m + 8, m + 8, (w - 2 * m - 16), (h - 2 * m - tb_h - 16)
      tb_y = h - m - tb_h
      tb_w = w - 2 * m
      cols_svg = if style == "workshop_spec"
                   c1 = m + 225; c2 = m + 465; c3 = m + 755; c4 = m + 940
                   <<~COLS
                     <line x1="#{c1}" y1="#{tb_y}" x2="#{c1}" y2="#{h - m}" stroke="#0f172a" stroke-width="1.2"/>
                     <line x1="#{c2}" y1="#{tb_y}" x2="#{c2}" y2="#{h - m}" stroke="#0f172a" stroke-width="1.2"/>
                     <line x1="#{c3}" y1="#{tb_y}" x2="#{c3}" y2="#{h - m}" stroke="#0f172a" stroke-width="1.2"/>
                     <line x1="#{c4}" y1="#{tb_y}" x2="#{c4}" y2="#{h - m}" stroke="#0f172a" stroke-width="1.2"/>
                     <rect x="#{m}" y="#{tb_y}" width="#{c1 - m}" height="24" fill="#0f172a"/>
                     <text x="#{m + 10}" y="#{tb_y + 16}" font-size="10.5" font-weight="800" fill="#38bdf8">#{xml_esc(comp)}</text>
                     <text x="#{m + 10}" y="#{tb_y + 42}" font-size="8.5" fill="#334155">Dự án: <tspan font-weight="700" fill="#0f172a">#{xml_esc(proj[0, 28])}</tspan></text>
                     <text x="#{m + 10}" y="#{tb_y + 58}" font-size="8.5" fill="#334155">Chủ ĐT: <tspan font-weight="700">#{xml_esc(cust[0, 26])}</tspan></text>
                     <text x="#{m + 10}" y="#{tb_y + 74}" font-size="8" fill="#64748b">NB Tủ Bếp Pro V47.0 — CAD 2D NB</text>
                     <text x="#{c1 + 10}" y="#{tb_y + 18}" font-size="8" font-weight="700" fill="#64748b">GHI CHÚ SẢN XUẤT XƯỞNG / CNC</text>
                     <text x="#{c1 + 10}" y="#{tb_y + 34}" font-size="8.3" fill="#0f172a">• Kích thước đơn vị: mm (Dung sai ±0.5mm)</text>
                     <text x="#{c1 + 10}" y="#{tb_y + 49}" font-size="8.3" fill="#0f172a">• Bản lề: đế 37/32mm • Chén Ø35 (gỗ/CK53)</text>
                     <text x="#{c1 + 10}" y="#{tb_y + 64}" font-size="8.3" fill="#0f172a">• Chân nhựa 4×Ø3mm • Liên kết 4×Ø5.5mm</text>
                     <text x="#{c1 + 10}" y="#{tb_y + 78}" font-size="8.3" fill="#0f172a">• Kiểm tra hướng vân &amp; dán cạnh trước khi lắp</text>
                     <text x="#{c2 + 10}" y="#{tb_y + 18}" font-size="8" font-weight="700" fill="#64748b">NỘI DUNG BẢN VẼ</text>
                     <text x="#{c2 + 10}" y="#{tb_y + 39}" font-size="11.5" font-weight="800" fill="#1e3a8a">#{xml_esc(sheet_title[0, 38])}</text>
                     <text x="#{c2 + 10}" y="#{tb_y + 58}" font-size="8.8" fill="#334155">#{xml_esc(sheet_sub[0, 44])}</text>
                     <text x="#{c2 + 10}" y="#{tb_y + 76}" font-size="8" fill="#64748b">Khổ giấy: #{xml_esc(opts['paper'])} Ngang • Tỷ lệ: NTS / Auto-fit</text>
                     <text x="#{c3 + 10}" y="#{tb_y + 22}" font-size="8.5" fill="#334155">Thiết kế: <tspan font-weight="700" fill="#0f172a">#{xml_esc(des)}</tspan></text>
                     <text x="#{c3 + 10}" y="#{tb_y + 44}" font-size="8.5" fill="#334155">Ngày xuất: <tspan font-weight="700">#{date_str}</tspan></text>
                     <text x="#{c3 + 10}" y="#{tb_y + 66}" font-size="8.5" fill="#334155">Kiểm duyệt: <tspan font-weight="700">____________</tspan></text>
                     <text x="#{c4 + (w - m - c4) * 0.5}" y="#{tb_y + 24}" text-anchor="middle" font-size="8.5" font-weight="700" fill="#64748b">KÝ HIỆU BẢN VẼ</text>
                     <text x="#{c4 + (w - m - c4) * 0.5}" y="#{tb_y + 49}" text-anchor="middle" font-size="13.5" font-weight="800" fill="#dc2626">#{xml_esc(code)}</text>
                     <text x="#{c4 + (w - m - c4) * 0.5}" y="#{tb_y + 73}" text-anchor="middle" font-size="11" font-weight="800" fill="#0f172a">TỜ #{sheet_no} / #{total_sheets}</text>
                   COLS
                 else
                   c1 = m + 280; c2 = m + 730; c3 = m + 925
                   <<~COLS
                     <line x1="#{c1}" y1="#{tb_y}" x2="#{c1}" y2="#{h - m}" stroke="#0f172a" stroke-width="1.2"/>
                     <line x1="#{c2}" y1="#{tb_y}" x2="#{c2}" y2="#{h - m}" stroke="#0f172a" stroke-width="1.2"/>
                     <line x1="#{c3}" y1="#{tb_y}" x2="#{c3}" y2="#{h - m}" stroke="#0f172a" stroke-width="1.2"/>
                     <text x="#{m + 12}" y="#{tb_y + 20}" font-size="11" font-weight="800" fill="#0f172a">#{xml_esc(comp)}</text>
                     <text x="#{m + 12}" y="#{tb_y + 40}" font-size="9" fill="#334155">Dự án: <tspan font-weight="700">#{xml_esc(proj[0, 32])}</tspan></text>
                     <text x="#{m + 12}" y="#{tb_y + 58}" font-size="9" fill="#334155">CĐT: <tspan font-weight="700">#{xml_esc(cust[0, 32])}</tspan></text>
                     <text x="#{c1 + 14}" y="#{tb_y + 24}" font-size="12" font-weight="800" fill="#1e3a8a">#{xml_esc(sheet_title)}</text>
                     <text x="#{c1 + 14}" y="#{tb_y + 46}" font-size="9.2" fill="#334155">#{xml_esc(sheet_sub)}</text>
                     <text x="#{c1 + 14}" y="#{tb_y + 64}" font-size="8.2" fill="#64748b">Đơn vị: mm • Khổ #{xml_esc(opts['paper'])} Ngang • NB Tủ Bếp Pro V47.0</text>
                     <text x="#{c2 + 12}" y="#{tb_y + 24}" font-size="8.8" fill="#334155">Thiết kế: <tspan font-weight="700">#{xml_esc(des)}</tspan></text>
                     <text x="#{c2 + 12}" y="#{tb_y + 46}" font-size="8.8" fill="#334155">Ngày: <tspan font-weight="700">#{date_str}</tspan></text>
                     <text x="#{c2 + 12}" y="#{tb_y + 64}" font-size="8.5" fill="#64748b">Tỷ lệ: Auto / NTS</text>
                     <text x="#{c3 + (w - m - c3) * 0.5}" y="#{tb_y + 28}" text-anchor="middle" font-size="13" font-weight="800" fill="#dc2626">#{xml_esc(code)}</text>
                     <text x="#{c3 + (w - m - c3) * 0.5}" y="#{tb_y + 56}" text-anchor="middle" font-size="11.5" font-weight="800" fill="#0f172a">TỜ #{sheet_no} / #{total_sheets}</text>
                   COLS
                 end
      frame_svg = <<~SVG
        <rect x="#{m}" y="#{m}" width="#{tb_w}" height="#{h - 2*m}" fill="#ffffff" stroke="#0f172a" stroke-width="2.0"/>
        <rect x="#{m}" y="#{tb_y}" width="#{tb_w}" height="#{tb_h}" fill="#f8fafc" stroke="#0f172a" stroke-width="1.4"/>
        #{cols_svg}
      SVG
    end

    inner = body_svg_proc.call(cx, cy, cw, ch)
    <<~SVG
      <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 #{w.to_i} #{h.to_i}" class="cad-sheet-svg">
        <defs>
          <pattern id="hatch_#{sheet_no}" width="6" height="6" patternTransform="rotate(45)" patternUnits="userSpaceOnUse">
            <line x1="0" y1="0" x2="0" y2="6" stroke="#94a3b8" stroke-width="0.8"/>
          </pattern>
        </defs>
        <rect x="0" y="0" width="#{w.to_i}" height="#{h.to_i}" fill="#ffffff"/>
        #{frame_svg}
        #{inner}
      </svg>
    SVG
  end

  # ---------------- 4. TO 1: MAT BANG & MAT DUNG TONG THE HE BEP ----------------
  def render_overview_sheet(specs, opts, sheet_no, total_sheets)
    wrap_cad_sheet(opts, sheet_no, total_sheets, "MẶT BẰNG & MẶT ĐỨNG TỔNG THỂ HỆ BẾP", "Tổng số #{specs.size} khoang tủ — Đồng bộ trực tiếp từ SketchUp V47.0", lambda do |cx, cy, cw, ch|
      # Chia 2 vung: Tren = Mat bang bo tri (40%), Duoi = Mat dung tong the (60%)
      plan_h = ch * 0.36
      elev_y = cy + plan_h + 14
      elev_h = ch - plan_h - 14

      out = []
      out << %(<rect x="#{cx}" y="#{cy}" width="#{cw}" height="#{plan_h}" fill="#ffffff" stroke="#cbd5e1" stroke-width="1"/>)
      out << %(<text x="#{cx + 10}" y="#{cy + 16}" font-size="10.5" font-weight="800" fill="#0f172a">1. MẶT BẰNG BỐ TRÍ CÁC KHOANG TỦ (PLAN VIEW)</text>)
      out << %(<rect x="#{cx}" y="#{elev_y}" width="#{cw}" height="#{elev_h}" fill="#ffffff" stroke="#cbd5e1" stroke-width="1"/>)
      out << %(<text x="#{cx + 10}" y="#{elev_y + 16}" font-size="10.5" font-weight="800" fill="#0f172a">2. MẶT ĐỨNG TỔNG THỂ HỆ TỦ BẾP (FRONT ELEVATION)</text>)

      # Tinh bounds theo X & Z thuc te (hoac xep ngang neu trung goc 0)
      xs_all = specs.map { |s| [s[:world_x], s[:world_x] + s[:rong]] }.flatten
      unique_x = specs.map { |s| s[:world_x].round }.uniq
      use_world = (unique_x.size > 1 || specs.size == 1)

      placed = []
      if use_world
        min_x = xs_all.min || 0.0
        specs.each { |s| placed << s.merge(px_mm: s[:world_x] - min_x, pz_mm: s[:world_z]) }
      else
        cur_x_b = 0.0; cur_x_w = 0.0
        specs.each do |s|
          if s[:he_tu] == 2
            placed << s.merge(px_mm: cur_x_w, pz_mm: 1450.0)
            cur_x_w += s[:rong] + 20.0
          else
            placed << s.merge(px_mm: cur_x_b, pz_mm: 0.0)
            cur_x_b += s[:rong] + 20.0
          end
        end
      end

      tot_w = [placed.map { |p| p[:px_mm] + p[:rong] }.max || 800.0, 400.0].max
      max_d = [placed.map { |p| p[:saupb] }.max || 600.0, 350.0].max
      max_z = [placed.map { |p| p[:pz_mm] + p[:cao] }.max || 2200.0, 840.0].max

      # -- VE MAT BANG (PLAN) --
      pad_x = 52.0; pad_y = 38.0
      sc_p = [(cw - 2 * pad_x) / tot_w, (plan_h - 2 * pad_y - 16) / max_d].min
      ox_p = cx + (cw - tot_w * sc_p) * 0.5
      oy_p = cy + 28 + ((plan_h - 46) - max_d * sc_p) * 0.5

      placed.each do |p|
        rx = ox_p + p[:px_mm] * sc_p
        rw = p[:rong] * sc_p
        rd = p[:saupb] * sc_p
        # Tu treo ve net dut phia sau, tu duoi/dung ve net lien
        is_w = (p[:he_tu] == 2)
        ry = oy_p
        out << %(<rect x="#{format('%.1f', rx)}" y="#{format('%.1f', ry)}" width="#{format('%.1f', rw)}" height="#{format('%.1f', rd)}" fill="#{is_w ? 'none' : '#f1f5f9'}" stroke="#{is_w ? '#2563eb' : '#0f172a'}" stroke-width="#{is_w ? '1.0' : '1.3'}" #{is_w ? 'stroke-dasharray="5 3"' : ''}/>)
        out << %(<text x="#{format('%.1f', rx + rw * 0.5)}" y="#{format('%.1f', ry + rd * (is_w ? 0.35 : 0.65))}" text-anchor="middle" font-size="8" font-weight="700" fill="#{is_w ? '#1d4ed8' : '#0f172a'}">##{p[:index]} #{xml_esc(p[:name][0, 14])}</text>)
        out << svg_dim_h(rx, rx + rw, oy_p - 10, fmt_mm(p[:rong]), 4.0, "#dc2626", 8.5) unless is_w && placed.any? { |q| q[:he_tu] != 2 && (q[:px_mm] - p[:px_mm]).abs < 30 }
      end
      out << svg_dim_h(ox_p, ox_p + tot_w * sc_p, oy_p + max_d * sc_p + 18, "TỔNG RỘNG: #{fmt_mm(tot_w)}", 5.0, "#0f172a", 9.5)
      out << svg_dim_v(ox_p - 16, oy_p, oy_p + max_d * sc_p, fmt_mm(max_d), 4.5, "#dc2626", 8.5)

      # -- VE MAT DUNG (ELEVATION) --
      pad_ey = 46.0
      sc_e = [(cw - 2 * pad_x) / tot_w, (elev_h - 2 * pad_ey) / max_z].min
      ox_e = cx + (cw - tot_w * sc_e) * 0.5
      oy_floor = elev_y + elev_h - 34.0
      # Duong san nha (FFL 0.000)
      out << %(<line x1="#{cx + 18}" y1="#{format('%.1f', oy_floor)}" x2="#{cx + cw - 18}" y2="#{format('%.1f', oy_floor)}" stroke="#0f172a" stroke-width="1.6"/>)
      out << %(<text x="#{cx + 22}" y="#{format('%.1f', oy_floor + 12)}" font-size="8" font-weight="700" fill="#475569">COS SÀN ±0.000</text>)

      placed.each do |p|
        rx = ox_e + p[:px_mm] * sc_e
        rw = p[:rong] * sc_e
        rh = p[:cao] * sc_e
        ry = oy_floor - (p[:pz_mm] + p[:cao]) * sc_e
        # Khung thung tong
        out << %(<rect x="#{format('%.1f', rx)}" y="#{format('%.1f', ry)}" width="#{format('%.1f', rw)}" height="#{format('%.1f', rh)}" fill="#ffffff" stroke="#0f172a" stroke-width="1.3"/>)
        # Chan tu
        if p[:cao_chan] > 0 && p[:he_tu] != 2
          ch_px = p[:cao_chan] * sc_e
          out << %(<rect x="#{format('%.1f', rx)}" y="#{format('%.1f', ry + rh - ch_px)}" width="#{format('%.1f', rw)}" height="#{format('%.1f', ch_px)}" fill="#e2e8f0" stroke="#475569" stroke-width="0.9"/>)
        end
        # Canh & ky hieu mo
        d_y0 = oy_floor - (p[:pz_mm] + p[:z_canh] + p[:h_canh]) * sc_e
        d_h  = p[:h_canh] * sc_e
        d_x0 = rx + p[:khe_trai] * sc_e
        d_w  = [rw - (p[:khe_trai] + p[:khe_phai]) * sc_e, 4].max
        out << svg_door_front_symbols(p, d_x0, d_y0, d_w, d_h, sc_e)
        # Tag so thu tu
        out << %(<circle cx="#{format('%.1f', rx + 11)}" cy="#{format('%.1f', ry + 11)}" r="8" fill="#0f172a"/>)
        out << %(<text x="#{format('%.1f', rx + 11)}" y="#{format('%.1f', ry + 14)}" text-anchor="middle" font-size="8" font-weight="800" fill="#ffffff">#{p[:index]}</text>)
        out << svg_dim_h(rx, rx + rw, ry - 9, fmt_mm(p[:rong]), 4.0, "#dc2626", 8.5)
      end
      out << svg_dim_v(ox_e - 18, oy_floor - max_z * sc_e, oy_floor, fmt_mm(max_z), 5.0, "#dc2626", 9.0)
      out.join("\n")
    end)
  end

  # ---------------- 5. TO BVKT THUNG TU 4 O (CHUAN CAD 2D NB) ----------------
  def render_carcass_4quad_sheet(s, opts, sheet_no, total_sheets)
    title = "BVKT THÙNG TỦ ##{s[:index]}: #{s[:name]} (#{fmt_mm(s[:rong])}×#{fmt_mm(s[:saupb])}×#{fmt_mm(s[:cao])})"
    sub   = "#{s[:he_tu_label]} • #{s[:ket_cau_label]} • #{s[:kieu_mo_label]} • #{s[:door_mat_label]}"
    wrap_cad_sheet(opts, sheet_no, total_sheets, title, sub, lambda do |cx, cy, cw, ch|
      gap = 10.0
      qw = (cw - gap) * 0.5
      qh = (ch - gap) * 0.5
      q = [
        [cx,            cy,            "A. MẶT ĐỨNG (FRONT ELEVATION)"],
        [cx + qw + gap, cy,            "B. MẶT CẮT B–B (SECTION)"],
        [cx,            cy + qh + gap, "C. PHỐI CẢNH 3D KỸ THUẬT (NTS)"],
        [cx + qw + gap, cy + qh + gap, "D. MẶT ĐÁY & VỊ TRÍ CHÂN NHỰA Ø3mm"]
      ]
      out = []
      q.each do |qx, qy, lbl|
        out << %(<rect x="#{format('%.1f', qx)}" y="#{format('%.1f', qy)}" width="#{format('%.1f', qw)}" height="#{format('%.1f', qh)}" fill="#ffffff" stroke="#94a3b8" stroke-width="1"/>)
        out << %(<rect x="#{format('%.1f', qx)}" y="#{format('%.1f', qy)}" width="#{format('%.1f', qw)}" height="20" fill="#f1f5f9" stroke="#94a3b8" stroke-width="0.8"/>)
        out << %(<text x="#{format('%.1f', qx + 8)}" y="#{format('%.1f', qy + 13.5)}" font-size="9.5" font-weight="800" fill="#0f172a">#{xml_esc(lbl)}</text>)
      end

      # --- O 1: MAT DUNG ---
      qx, qy = q[0][0], q[0][1] + 22
      ah = qh - 24
      sc = [(qw - 96) / [s[:rong], 200.0].max, (ah - 66) / [s[:cao], 200.0].max].min
      bw = s[:rong] * sc; bh = s[:cao] * sc
      ox = qx + (qw - bw) * 0.5; oy = qy + (ah - bh) * 0.5 + 4
      out << %(<rect x="#{format('%.1f', ox)}" y="#{format('%.1f', oy)}" width="#{format('%.1f', bw)}" height="#{format('%.1f', bh)}" fill="#ffffff" stroke="#0f172a" stroke-width="1.4"/>)
      if s[:cao_chan] > 0 && s[:he_tu] != 2
        ch_p = s[:cao_chan] * sc
        out << %(<rect x="#{format('%.1f', ox)}" y="#{format('%.1f', oy + bh - ch_p)}" width="#{format('%.1f', bw)}" height="#{format('%.1f', ch_p)}" fill="#e2e8f0" stroke="#475569" stroke-width="0.9"/>)
        out << svg_dim_v(ox + bw + 14, oy + bh - ch_p, oy + bh, fmt_mm(s[:cao_chan]), 4.0, "#475569", 8.5)
      end
      if s[:cao_pt] > 0
        pt_p = s[:cao_pt] * sc
        out << %(<rect x="#{format('%.1f', ox)}" y="#{format('%.1f', oy)}" width="#{format('%.1f', bw)}" height="#{format('%.1f', pt_p)}" fill="#fef9c3" stroke="#ca8a04" stroke-width="0.9"/>)
      end
      d_x0 = ox + s[:khe_trai] * sc
      d_w  = [bw - (s[:khe_trai] + s[:khe_phai]) * sc, 4].max
      d_y0 = oy + (s[:cao] - s[:z_canh] - s[:h_canh]) * sc
      d_h  = s[:h_canh] * sc
      out << svg_door_front_symbols(s, d_x0, d_y0, d_w, d_h, sc)
      out << svg_dim_h(ox, ox + bw, oy - 12, "R = #{fmt_mm(s[:rong])}", 4.5, "#dc2626", 9.0)
      out << svg_dim_v(ox - 16, oy, oy + bh, "C = #{fmt_mm(s[:cao])}", 4.5, "#dc2626", 9.0)

      # --- O 2: MAT CAT B-B (SECTION) ---
      qx, qy = q[1][0], q[1][1] + 22
      sc_s = [(qw - 110) / [s[:saupb], 200.0].max, (ah - 66) / [s[:cao], 200.0].max].min
      sd_w = s[:saupb] * sc_s; sd_h = s[:cao] * sc_s
      sx0 = qx + (qw - sd_w) * 0.5; sy0 = qy + (ah - sd_h) * 0.5 + 4
      dv_p = [s[:day_van] * sc_s, 3.0].max
      y0_p = s[:y0_thung] * sc_s
      ct_p = s[:cao_thung] * sc_s
      ch_p = (s[:he_tu] == 2 ? 0.0 : s[:cao_chan] * sc_s)
      top_y = sy0 + s[:cao_pt] * sc_s
      bot_y = sy0 + sd_h - ch_p
      # Hồi (nét mảnh nền)
      out << %(<rect x="#{format('%.1f', sx0 + y0_p)}" y="#{format('%.1f', top_y)}" width="#{format('%.1f', s[:sauhoi] * sc_s)}" height="#{format('%.1f', ct_p)}" fill="#f8fafc" stroke="#64748b" stroke-width="0.9"/>)
      # Đáy tủ (hatch mặt cắt)
      if s[:bo_day_t] == 0
        d_day_p = ((s[:ket_cau] == 7) ? s[:sauthung] : s[:sauhoi]) * sc_s
        out << %(<rect x="#{format('%.1f', sx0 + y0_p)}" y="#{format('%.1f', bot_y - dv_p)}" width="#{format('%.1f', d_day_p)}" height="#{format('%.1f', dv_p)}" fill="url(#hatch_#{sheet_no})" stroke="#0f172a" stroke-width="1.2"/>)
      end
      # Nóc hoặc Xà trên
      if s[:nockin]
        out << %(<rect x="#{format('%.1f', sx0 + y0_p)}" y="#{format('%.1f', top_y)}" width="#{format('%.1f', s[:noc_ly] * sc_s)}" height="#{format('%.1f', dv_p)}" fill="url(#hatch_#{sheet_no})" stroke="#0f172a" stroke-width="1.2"/>)
      elsif s[:so_xa] > 0
        xa_w = [s[:rong_xa] * sc_s, 10.0].max
        xa_h = (s[:huong_xa] == 2) ? xa_w : dv_p
        xa_d = (s[:huong_xa] == 2) ? dv_p : xa_w
        out << %(<rect x="#{format('%.1f', sx0 + y0_p)}" y="#{format('%.1f', top_y)}" width="#{format('%.1f', xa_d)}" height="#{format('%.1f', xa_h)}" fill="url(#hatch_#{sheet_no})" stroke="#0f172a" stroke-width="1.2"/>)
        if s[:so_xa] >= 2
          out << %(<rect x="#{format('%.1f', sx0 + sd_w - dv_p - xa_d)}" y="#{format('%.1f', top_y)}" width="#{format('%.1f', xa_d)}" height="#{format('%.1f', xa_h)}" fill="url(#hatch_#{sheet_no})" stroke="#0f172a" stroke-width="1.2"/>)
        end
      end
      # Hậu tủ
      t_hau_p = [([2, 5, 7].include?(s[:ket_cau]) ? s[:day_van] : 9.0) * sc_s, 2.2].max
      hau_x = ([1, 4].include?(s[:ket_cau])) ? (sx0 + sd_w - 15.0 * sc_s - t_hau_p) : (sx0 + sd_w - t_hau_p)
      hau_y = (s[:ket_cau] == 7) ? (top_y + dv_p) : top_y
      hau_h = (s[:ket_cau] == 7) ? (ct_p - 2 * dv_p) : ct_p
      out << %(<rect x="#{format('%.1f', hau_x)}" y="#{format('%.1f', hau_y)}" width="#{format('%.1f', t_hau_p)}" height="#{format('%.1f', [hau_h, 6].max)}" fill="#cbd5e1" stroke="#0f172a" stroke-width="1.1"/>)
      # Mặt cắt cánh phía trước
      if s[:loai_canh] > 0
        dc_p = [s[:d_canh] * sc_s, 3.0].max
        out << %(<rect x="#{format('%.1f', sx0)}" y="#{format('%.1f', sy0 + (s[:cao] - s[:z_canh] - s[:h_canh]) * sc_s)}" width="#{format('%.1f', dc_p)}" height="#{format('%.1f', s[:h_canh] * sc_s)}" fill="#fef3c7" stroke="#0f172a" stroke-width="1.1"/>)
      end
      # Đợt giữa nếu Piston 2 tầng hoặc NK 1 tầng tùy cao
      if s[:is_piston2]
        z_div_p = bot_y - (s[:h_canh] * (s[:ty_le_hf] / 100.0)) * sc_s
        out << %(<rect x="#{format('%.1f', sx0 + y0_p + 4)}" y="#{format('%.1f', z_div_p)}" width="#{format('%.1f', s[:sauthung] * sc_s - 8)}" height="#{format('%.1f', dv_p)}" fill="url(#hatch_#{sheet_no})" stroke="#0f172a" stroke-width="1.0"/>)
      elsif s[:nk1_partial]
        z_div_p = bot_y - s[:nk_heights][0] * sc_s
        out << %(<rect x="#{format('%.1f', sx0 + y0_p + 4)}" y="#{format('%.1f', z_div_p)}" width="#{format('%.1f', s[:sauthung] * sc_s - 8)}" height="#{format('%.1f', dv_p)}" fill="url(#hatch_#{sheet_no})" stroke="#0f172a" stroke-width="1.0"/>)
      elsif s[:so_dot] > 0 && s[:nk_cnt] == 0 && !s[:has_pk]
        s[:so_dot].times do |i|
          dy_p = top_y + dv_p + ((ct_p - 2 * dv_p) / (s[:so_dot] + 1.0)) * (i + 1)
          out << %(<rect x="#{format('%.1f', sx0 + y0_p + 5)}" y="#{format('%.1f', dy_p)}" width="#{format('%.1f', [s[:sauthung] * sc_s - 12, 10].max)}" height="#{format('%.1f', dv_p)}" fill="url(#hatch_#{sheet_no})" stroke="#0f172a" stroke-width="0.9"/>)
        end
      end
      # Chân nhựa trên mặt cắt
      if ch_p > 3
        [sx0 + y0_p + 60 * sc_s, sx0 + sd_w - 60 * sc_s].each do |lx_p|
          out << %(<rect x="#{format('%.1f', lx_p - 3.5)}" y="#{format('%.1f', bot_y)}" width="7" height="#{format('%.1f', ch_p)}" fill="#334155"/>)
        end
      end
      out << svg_dim_h(sx0, sx0 + sd_w, sy0 - 12, "S.PB = #{fmt_mm(s[:saupb])}", 4.5, "#dc2626", 8.8)
      out << svg_dim_h(sx0 + y0_p, sx0 + sd_w, sy0 + sd_h + 16, "S.Thùng = #{fmt_mm(s[:sauthung])}", 4.0, "#2563eb", 8.5)
      out << svg_dim_v(sx0 + sd_w + 18, top_y, bot_y, "Thùng #{fmt_mm(s[:cao_thung])}", 4.0, "#dc2626", 8.5)

      # --- O 3: PHOI CANH 3D KY THUAT (ISOMETRIC NTS) ---
      qx, qy = q[2][0], q[2][1] + 22
      iso = lambda do |mx, my, mz, sc3, ix0, iy0|
        px = ix0 + (mx - my * 0.55) * sc3
        py = iy0 - (mz + my * 0.35) * sc3
        [px, py]
      end
      span_ix = s[:rong] + s[:saupb] * 0.55
      span_iy = s[:cao]  + s[:saupb] * 0.35
      sc3 = [(qw - 70) / [span_ix, 200.0].max, (ah - 55) / [span_iy, 200.0].max].min
      ix0 = qx + (qw - span_ix * sc3) * 0.5 + s[:saupb] * 0.55 * sc3
      iy0 = qy + ah - 24
      # 8 dinh hop phu bi
      c000 = iso.call(0, 0, s[:cao_chan], sc3, ix0, iy0)
      c100 = iso.call(s[:rong], 0, s[:cao_chan], sc3, ix0, iy0)
      c110 = iso.call(s[:rong], s[:saupb], s[:cao_chan], sc3, ix0, iy0)
      c010 = iso.call(0, s[:saupb], s[:cao_chan], sc3, ix0, iy0)
      c001 = iso.call(0, 0, s[:z_top], sc3, ix0, iy0)
      c101 = iso.call(s[:rong], 0, s[:z_top], sc3, ix0, iy0)
      c111 = iso.call(s[:rong], s[:saupb], s[:z_top], sc3, ix0, iy0)
      c011 = iso.call(0, s[:saupb], s[:z_top], sc3, ix0, iy0)
      poly = ->(pts) { pts.map { |a, b| "#{format('%.1f', a)},#{format('%.1f', b)}" }.join(" ") }
      # Mat ben trai (nhin thay) + Mat noc + Mat truoc
      out << %(<polygon points="#{poly.call([c000, c010, c011, c001])}" fill="#e2e8f0" stroke="#0f172a" stroke-width="1.1"/>)
      out << %(<polygon points="#{poly.call([c001, c101, c111, c011])}" fill="#f8fafc" stroke="#0f172a" stroke-width="1.1"/>)
      out << %(<polygon points="#{poly.call([c000, c100, c101, c001])}" fill="#{s[:is_kinh] ? '#e0f2fe' : '#fef3c7'}" stroke="#0f172a" stroke-width="1.3"/>)
      # Ve net chia canh tren phoi canh 3D
      if s[:has_l] && s[:has_r]
        m_b = iso.call(s[:rong] * 0.5, 0, s[:cao_chan], sc3, ix0, iy0)
        m_t = iso.call(s[:rong] * 0.5, 0, s[:z_top], sc3, ix0, iy0)
        out << %(<line x1="#{format('%.1f', m_b[0])}" y1="#{format('%.1f', m_b[1])}" x2="#{format('%.1f', m_t[0])}" y2="#{format('%.1f', m_t[1])}" stroke="#0f172a" stroke-width="1.0"/>)
      elsif s[:is_hf] || s[:is_piston2]
        zm = s[:cao_chan] + s[:cao_thung] * (s[:ty_le_hf] / 100.0)
        p_l = iso.call(0, 0, zm, sc3, ix0, iy0)
        p_r = iso.call(s[:rong], 0, zm, sc3, ix0, iy0)
        out << %(<line x1="#{format('%.1f', p_l[0])}" y1="#{format('%.1f', p_l[1])}" x2="#{format('%.1f', p_r[0])}" y2="#{format('%.1f', p_r[1])}" stroke="#0f172a" stroke-width="1.0"/>)
      elsif s[:nk_cnt] >= 2
        zc_nk = s[:z_canh]
        s[:nk_heights][0...-1].each do |ht|
          zc_nk += ht + s[:khe_nk_eff]
          p_l = iso.call(0, 0, zc_nk, sc3, ix0, iy0)
          p_r = iso.call(s[:rong], 0, zc_nk, sc3, ix0, iy0)
          out << %(<line x1="#{format('%.1f', p_l[0])}" y1="#{format('%.1f', p_l[1])}" x2="#{format('%.1f', p_r[0])}" y2="#{format('%.1f', p_r[1])}" stroke="#0f172a" stroke-width="1.0"/>)
        end
      end
      # Chan nhua 3D
      if s[:cao_chan] > 0 && s[:he_tu] != 2
        [[60, 60], [s[:rong] - 60, 60], [60, s[:saupb] - 60]].each do |lx, ly|
          pt_t = iso.call(lx, ly, s[:cao_chan], sc3, ix0, iy0)
          pt_b = iso.call(lx, ly, 0, sc3, ix0, iy0)
          out << %(<line x1="#{format('%.1f', pt_t[0])}" y1="#{format('%.1f', pt_t[1])}" x2="#{format('%.1f', pt_b[0])}" y2="#{format('%.1f', pt_b[1])}" stroke="#334155" stroke-width="3.2" stroke-linecap="round"/>)
        end
      end
      # Ghi chu thong so goc duoi trai O 3
      out << %(<text x="#{format('%.1f', qx + 10)}" y="#{format('%.1f', qy + ah - 18)}" font-size="8.2" font-weight="700" fill="#1e293b">#{xml_esc(s[:kieu_mo_label])} • #{s[:holes].size} lỗ khoét/khấu</text>)
      out << %(<text x="#{format('%.1f', qx + 10)}" y="#{format('%.1f', qy + ah - 6)}" font-size="7.8" fill="#475569">#{xml_esc(s[:door_mat_label][0, 56])}</text>)

      # --- O 4: MAT DAY & VI TRI LO CHAN NHUA 4xØ3mm + ZOOM DETAIL ---
      qx, qy = q[3][0], q[3][1] + 22
      sc_b = [(qw - 155) / [s[:rong], 200.0].max, (ah - 66) / [s[:sauthung], 200.0].max].min
      bw_p = s[:rong] * sc_b; bd_p = s[:sauthung] * sc_b
      bx0 = qx + 36.0; by0 = qy + (ah - bd_p) * 0.5 + 4
      out << %(<rect x="#{format('%.1f', bx0)}" y="#{format('%.1f', by0)}" width="#{format('%.1f', bw_p)}" height="#{format('%.1f', bd_p)}" fill="#f8fafc" stroke="#0f172a" stroke-width="1.3"/>)
      out << %(<text x="#{format('%.1f', bx0 + bw_p * 0.5)}" y="#{format('%.1f', by0 + bd_p + 12)}" text-anchor="middle" font-size="7.8" fill="#475569">MẶT TRƯỚC (CÁNH)</text>)
      # Ve lo khoet / khau tren tam day
      s[:holes].select { |h| h["vt"] == "day" }.each do |h|
        hx = bx0 + h["x"].to_f * sc_b
        hy = by0 + bd_p - h["y"].to_f * sc_b
        if h["hinh"] == "circle"
          rr = [h["d"].to_f * 0.5 * sc_b, 3.5].max
          out << %(<circle cx="#{format('%.1f', hx)}" cy="#{format('%.1f', hy)}" r="#{format('%.1f', rr)}" fill="#fee2e2" stroke="#dc2626" stroke-width="1.1"/>)
        else
          rw_h = h["w"].to_f * sc_b; rh_h = h["h"].to_f * sc_b
          out << %(<rect x="#{format('%.1f', hx)}" y="#{format('%.1f', hy - rh_h)}" width="#{format('%.1f', rw_h)}" height="#{format('%.1f', rh_h)}" fill="#fee2e2" stroke="#dc2626" stroke-width="1.1"/>)
        end
      end
      # Ve chan nhua (4 hoac 6 chan, moi chan 4 lo vit Ø3mm)
      if s[:legs].any?
        s[:legs].each do |lx, ly|
          px = bx0 + lx * sc_b
          py = by0 + bd_p - (ly - s[:y0_thung]) * sc_b
          out << %(<circle cx="#{format('%.1f', px)}" cy="#{format('%.1f', py)}" r="8.5" fill="#fef08a" fill-opacity="0.55" stroke="#ca8a04" stroke-width="1.0"/>)
          [[-3.2, -3.2], [3.2, -3.2], [-3.2, 3.2], [3.2, 3.2]].each do |dx, dy|
            out << %(<circle cx="#{format('%.1f', px + dx)}" cy="#{format('%.1f', py + dy)}" r="1.2" fill="#dc2626"/>)
          end
        end
        # Vong Zoom chi tiet de chan nhua 4xØ3mm ben phai
        zx = qx + qw - 54.0; zy = qy + ah * 0.48
        out << %(<circle cx="#{format('%.1f', zx)}" cy="#{format('%.1f', zy)}" r="36" fill="#fffbeb" stroke="#ca8a04" stroke-width="1.3" stroke-dasharray="4 2"/>)
        out << %(<rect x="#{format('%.1f', zx - 22)}" y="#{format('%.1f', zy - 22)}" width="44" height="44" rx="4" fill="#fef3c7" stroke="#b45309" stroke-width="1.0"/>)
        [[-13, -13], [13, -13], [-13, 13], [13, 13]].each do |dx, dy|
          out << %(<circle cx="#{format('%.1f', zx + dx)}" cy="#{format('%.1f', zy + dy)}" r="3.2" fill="#dc2626"/>)
        end
        out << %(<text x="#{format('%.1f', zx)}" y="#{format('%.1f', zy + 48)}" text-anchor="middle" font-size="8" font-weight="700" fill="#92400e">ZOOM ĐẾ CHÂN</text>)
        out << %(<text x="#{format('%.1f', zx)}" y="#{format('%.1f', zy + 59)}" text-anchor="middle" font-size="7.5" fill="#dc2626">4×Ø3mm • #{s[:legs].size} chân</text>)
      else
        out << %(<text x="#{format('%.1f', qx + qw - 58)}" y="#{format('%.1f', qy + ah * 0.5)}" text-anchor="middle" font-size="8.5" font-weight="700" fill="#2563eb">TỦ TREO TƯỜNG</text>)
        out << %(<text x="#{format('%.1f', qx + qw - 58)}" y="#{format('%.1f', qy + ah * 0.5 + 14)}" text-anchor="middle" font-size="7.8" fill="#475569">(Không dùng chân)</text>)
      end
      out << svg_dim_h(bx0, bx0 + bw_p, by0 - 12, fmt_mm(s[:rong]), 4.0, "#dc2626", 8.5)
      out << svg_dim_v(bx0 - 14, by0, by0 + bd_p, fmt_mm(s[:sauthung]), 4.0, "#dc2626", 8.5)
      out.join("\n")
    end)
  end

  # ---------------- 6. TO PHAN RA TAM HOI & LO KHOAN CNC 3 COT (CHUAN CAD 2D NB) ----------------
  def render_gable_cnc_sheet(s, opts, sheet_no, total_sheets)
    title = "PHÂN RÃ TẤM HỒI & LỖ KHOAN CNC ##{s[:index]}: #{s[:name]}"
    sub   = "Hồi Trái / Hồi Phải (Mặt trong) • Lỗ đế bản lề 37/32mm • Ray trượt • Bas treo • Liên kết Ø5.5 • Hậu/Đáy/Nóc"
    wrap_cad_sheet(opts, sheet_no, total_sheets, title, sub, lambda do |cx, cy, cw, ch|
      gap = 10.0
      col_w = (cw - 2 * gap) / 3.0
      cols = [
        [cx,                   "1. HỒI TRÁI (MẶT TRONG CNC)", "hoi_trai", s[:has_l], s[:conn_cache]["left"]],
        [cx + col_w + gap,     "2. HỒI PHẢI (MẶT TRONG CNC)", "hoi_phai", s[:has_r], s[:conn_cache]["right"]],
        [cx + 2*(col_w + gap), "3. HẬU / ĐÁY / NÓC & CHI TIẾT CNC", nil, false, false]
      ]
      out = []
      cols.each do |kx, klbl, _, _, _|
        out << %(<rect x="#{format('%.1f', kx)}" y="#{format('%.1f', cy)}" width="#{format('%.1f', col_w)}" height="#{format('%.1f', ch)}" fill="#ffffff" stroke="#94a3b8" stroke-width="1"/>)
        out << %(<rect x="#{format('%.1f', kx)}" y="#{format('%.1f', cy)}" width="#{format('%.1f', col_w)}" height="22" fill="#0f172a"/>)
        out << %(<text x="#{format('%.1f', kx + 8)}" y="#{format('%.1f', cy + 14.5)}" font-size="9.5" font-weight="800" fill="#38bdf8">#{xml_esc(klbl)}</text>)
      end

      h_hoi = s[:dtrum] ? (s[:cao_thung] - s[:day_van] - (s[:nockin] ? s[:day_van] : 0.0)) : s[:cao_thung]
      h_hoi = [h_hoi, 120.0].max
      w_hoi = [s[:sauhoi], 120.0].max
      sc_g = [(col_w - 86) / w_hoi, (ch - 135) / h_hoi].min

      # Ve Cot 1 (Hoi Trai) & Cot 2 (Hoi Phai)
      cols[0..1].each do |kx, _, vt_key, has_hinge_side, has_conn|
        pw = w_hoi * sc_g; ph = h_hoi * sc_g
        px0 = kx + (col_w - pw) * 0.5
        py0 = cy + 48.0
        out << %(<rect x="#{format('%.1f', px0)}" y="#{format('%.1f', py0)}" width="#{format('%.1f', pw)}" height="#{format('%.1f', ph)}" fill="#f8fafc" stroke="#0f172a" stroke-width="1.3"/>)
        # Ghi chu mep truoc / sau
        out << %(<text x="#{format('%.1f', px0 + 4)}" y="#{format('%.1f', py0 + ph + 13)}" font-size="7.5" font-weight="700" fill="#2563eb">← MÉP TRƯỚC (CÁNH)</text>)
        out << %(<text x="#{format('%.1f', px0 + pw - 4)}" y="#{format('%.1f', py0 + ph + 13)}" text-anchor="end" font-size="7.5" fill="#64748b">MÉP SAU (TƯỜNG) →</text>)

        # Lo khoet / Khau tren hoi
        s[:holes].select { |h| h["vt"] == vt_key }.each do |h|
          hx = px0 + h["x"].to_f * sc_g
          hy = py0 + ph - h["y"].to_f * sc_g
          if h["hinh"] == "circle"
            rr = [h["d"].to_f * 0.5 * sc_g, 3.5].max
            out << %(<circle cx="#{format('%.1f', hx)}" cy="#{format('%.1f', hy)}" r="#{format('%.1f', rr)}" fill="#fee2e2" stroke="#dc2626" stroke-width="1.1"/>)
            out << %(<text x="#{format('%.1f', hx)}" y="#{format('%.1f', hy + 3)}" text-anchor="middle" font-size="7.2" font-weight="700" fill="#b91c1c">Ø#{fmt_mm(h['d'])}</text>)
          else
            hw = h["w"].to_f * sc_g; hh = h["h"].to_f * sc_g
            out << %(<rect x="#{format('%.1f', hx)}" y="#{format('%.1f', hy - hh)}" width="#{format('%.1f', hw)}" height="#{format('%.1f', hh)}" fill="#fee2e2" stroke="#dc2626" stroke-width="1.1"/>)
            out << %(<text x="#{format('%.1f', hx + hw * 0.5)}" y="#{format('%.1f', hy - hh * 0.5 + 3)}" text-anchor="middle" font-size="7" font-weight="700" fill="#b91c1c">#{fmt_mm(h['w'])}×#{fmt_mm(h['h'])}</text>)
          end
        end

        # Lo de ban le 37/32mm
        if s[:hien_bl] && has_hinge_side && opts["show_cnc"]
          bl_cnt = (s[:h_canh] < 900.0) ? 2 : (s[:h_canh] < 1500.0 ? 3 : 4)
          kc = [s[:bl_mep], 80.0].max
          hx_p = px0 + 37.0 * sc_g
          bl_cnt.times do |i|
            z_rel = kc + i * ((s[:h_canh] - 2 * kc) / [bl_cnt - 1, 1].max)
            hy_p = py0 + ph - z_rel * sc_g
            [-16.0, 16.0].each do |dz|
              out << %(<circle cx="#{format('%.1f', hx_p)}" cy="#{format('%.1f', hy_p + dz * sc_g)}" r="2.2" fill="#dc2626"/>)
            end
          end
          out << %(<text x="#{format('%.1f', hx_p + 6)}" y="#{format('%.1f', py0 + 18)}" font-size="7.2" font-weight="700" fill="#dc2626">Đế BL 37/32mm</text>)
        end

        # Duong ray ngan keo
        if s[:nk_cnt] >= 1 && !s[:has_pk]
          zc = 25.0
          s[:nk_heights].each_with_index do |ht, idx|
            ry_p = py0 + ph - (zc + 28.0) * sc_g
            out << %(<line x1="#{format('%.1f', px0 + 37.0 * sc_g)}" y1="#{format('%.1f', ry_p)}" x2="#{format('%.1f', px0 + pw - 35.0 * sc_g)}" y2="#{format('%.1f', ry_p)}" stroke="#0f766e" stroke-width="1.4" stroke-dasharray="5 3"/>)
            out << %(<text x="#{format('%.1f', px0 + pw * 0.5)}" y="#{format('%.1f', ry_p - 3)}" text-anchor="middle" font-size="7.2" font-weight="700" fill="#0f766e">Ray NK#{idx + 1} (Z=#{fmt_mm(zc + 28)})</text>)
            zc += ht + s[:khe_nk_eff]
          end
        end

        # Hop tay nang Blum / De Piston tren hoi tu treo
        if s[:has_lift]
          if s[:is_piston2]
            [0.25, 0.75].each_with_index do |frac, pi|
              py_p = py0 + ph * (1.0 - frac)
              px_p = px0 + 85.0 * sc_g
              out << %(<circle cx="#{format('%.1f', px_p)}" cy="#{format('%.1f', py_p)}" r="4.0" fill="#dbeafe" stroke="#2563eb" stroke-width="1.2"/>)
              out << %(<text x="#{format('%.1f', px_p + 7)}" y="#{format('%.1f', py_p + 3)}" font-size="7.2" font-weight="700" fill="#1d4ed8">Đế Piston T#{pi + 1}</text>)
            end
          else
            out << %(<rect x="#{format('%.1f', px0 + 22 * sc_g)}" y="#{format('%.1f', py0 + 18 * sc_g)}" width="#{format('%.1f', 120 * sc_g)}" height="#{format('%.1f', 75 * sc_g)}" fill="#dbeafe" fill-opacity="0.6" stroke="#2563eb" stroke-width="1.0" stroke-dasharray="3 2"/>)
            out << %(<text x="#{format('%.1f', px0 + 28 * sc_g)}" y="#{format('%.1f', py0 + 54 * sc_g)}" font-size="7.2" font-weight="700" fill="#1d4ed8">#{xml_esc(s[:is_hf] ? 'Blum HF' : (TAY_NANG_LABELS[s[:tn_type]] || 'Tay nâng'))}</text>)
          end
        end

        # 4 lo lien ket Ø5.5mm (neu sat tu ke ben)
        if has_conn && opts["show_cnc"]
          [[80.0, 80.0], [w_hoi - 80.0, 80.0], [80.0, h_hoi - 80.0], [w_hoi - 80.0, h_hoi - 80.0]].each do |cx_m, cz_m|
            out << %(<circle cx="#{format('%.1f', px0 + cx_m * sc_g)}" cy="#{format('%.1f', py0 + ph - cz_m * sc_g)}" r="3.0" fill="none" stroke="#ea580c" stroke-width="1.3"/>)
          end
          out << %(<text x="#{format('%.1f', px0 + pw * 0.5)}" y="#{format('%.1f', py0 + ph - 8)}" text-anchor="middle" font-size="7.2" font-weight="700" fill="#ea580c">4×Ø5.5mm Liên kết</text>)
        end

        out << svg_dim_h(px0, px0 + pw, py0 - 12, fmt_mm(w_hoi), 4.0, "#dc2626", 8.5)
        out << svg_dim_v(px0 - 14, py0, py0 + ph, fmt_mm(h_hoi), 4.0, "#dc2626", 8.5)
      end

      # Cot 3: Hau + Noc + Bang thong so khoet lo & CNC
      kx3 = cols[2][0]
      # Ve Hậu thu nho o nua tren cot 3
      sc_h = [(col_w - 74) / [s[:rong], 200.0].max, (ch * 0.36 - 45) / [s[:cao_thung], 200.0].max].min
      hw_p = s[:rong] * sc_h; hh_p = s[:cao_thung] * sc_h
      hx0 = kx3 + (col_w - hw_p) * 0.5; hy0 = cy + 48.0
      out << %(<rect x="#{format('%.1f', hx0)}" y="#{format('%.1f', hy0)}" width="#{format('%.1f', hw_p)}" height="#{format('%.1f', hh_p)}" fill="#f8fafc" stroke="#0f172a" stroke-width="1.2"/>)
      out << %(<text x="#{format('%.1f', hx0 + hw_p * 0.5)}" y="#{format('%.1f', hy0 + 13)}" text-anchor="middle" font-size="8" font-weight="700" fill="#475569">TẤM HẬU (#{fmt_mm(s[:rong])}×#{fmt_mm(s[:cao_thung])})</text>)
      s[:holes].select { |h| h["vt"] == "hau" }.each do |h|
        px = hx0 + h["x"].to_f * sc_h
        py = hy0 + hh_p - h["y"].to_f * sc_h
        if h["hinh"] == "circle"
          rr = [h["d"].to_f * 0.5 * sc_h, 3.0].max
          out << %(<circle cx="#{format('%.1f', px)}" cy="#{format('%.1f', py)}" r="#{format('%.1f', rr)}" fill="#fee2e2" stroke="#dc2626" stroke-width="1.0"/>)
        else
          rw_h = h["w"].to_f * sc_h; rh_h = h["h"].to_f * sc_h
          out << %(<rect x="#{format('%.1f', px)}" y="#{format('%.1f', py - rh_h)}" width="#{format('%.1f', rw_h)}" height="#{format('%.1f', rh_h)}" fill="#fee2e2" stroke="#dc2626" stroke-width="1.0"/>)
        end
      end
      out << svg_dim_h(hx0, hx0 + hw_p, hy0 - 10, fmt_mm(s[:rong]), 3.5, "#dc2626", 8.0)

      # Danh sach lo khoet / khau + chi dan CNC o nua duoi cot 3
      ly = cy + ch * 0.48
      out << %(<line x1="#{format('%.1f', kx3 + 8)}" y1="#{format('%.1f', ly)}" x2="#{format('%.1f', kx3 + col_w - 8)}" y2="#{format('%.1f', ly)}" stroke="#cbd5e1" stroke-width="1"/>)
      out << %(<text x="#{format('%.1f', kx3 + 10)}" y="#{format('%.1f', ly + 16)}" font-size="9" font-weight="800" fill="#0f172a">DANH SÁCH KHOÉT LỖ / KHẤU CNC (#{s[:holes].size})</text>)
      if s[:holes].empty?
        out << %(<text x="#{format('%.1f', kx3 + 10)}" y="#{format('%.1f', ly + 34)}" font-size="8.5" fill="#64748b">• Không có lỗ khoét / khấu kỹ thuật trên module này.</text>)
      else
        s[:holes].first(10).each_with_index do |h, idx|
          dim_s = (h["hinh"] == "circle") ? "Ø#{fmt_mm(h['d'])}" : "#{fmt_mm(h['w'])}×#{fmt_mm(h['h'])}"
          txt = "#{idx + 1}. [#{h['vt']}] #{h['ten'].to_s.empty? ? h['hinh'] : h['ten']}: #{dim_s} @ (#{fmt_mm(h['x'])},#{fmt_mm(h['y'])})"
          out << %(<text x="#{format('%.1f', kx3 + 10)}" y="#{format('%.1f', ly + 33 + idx * 14)}" font-size="8" fill="#1e293b">#{xml_esc(txt[0, 52])}</text>)
        end
      end

      # Zoom chi tiet lo de ban le 37/32mm o cuoi cot 3
      zy = cy + ch - 78.0
      out << %(<rect x="#{format('%.1f', kx3 + 10)}" y="#{format('%.1f', zy)}" width="#{format('%.1f', col_w - 20)}" height="68" rx="5" fill="#f1f5f9" stroke="#94a3b8" stroke-width="1"/>)
      out << %(<text x="#{format('%.1f', kx3 + 18)}" y="#{format('%.1f', zy + 16)}" font-size="8.5" font-weight="800" fill="#0f172a">CHUẨN KHOAN BẢN LỀ &amp; KẾT CẤU</text>)
      out << %(<text x="#{format('%.1f', kx3 + 18)}" y="#{format('%.1f', zy + 31)}" font-size="8" fill="#334155">• Đế bản lề: Lùi 37mm • Tâm 2 vít cách 32mm (Ø5×10)</text>)
      out << %(<text x="#{format('%.1f', kx3 + 18)}" y="#{format('%.1f', zy + 45)}" font-size="8" fill="#334155">• Chén cánh: #{s[:is_go] || s[:is_ck53] ? 'Ø35mm sâu 12mm (tâm 21.5mm)' : 'Ø15mm khung 20×20'}</text>)
      out << %(<text x="#{format('%.1f', kx3 + 18)}" y="#{format('%.1f', zy + 59)}" font-size="8" fill="#334155">• Kết cấu: #{xml_esc(s[:ket_cau_label])}</text>)
      out.join("\n")
    end)
  end

  # ---------------- 7. XUAT HTML + VECTOR SVG (IN PDF A3/A4 NGANG) ----------------
  def generate_drawing_html(specs, opts = {})
    cfg = DRAWING_DEFAULTS.merge(opts || {})
    sheets_html = []

    sheet_jobs = []
    sheet_jobs << [:overview, nil] if cfg["include_overview"]
    specs.each do |s|
      sheet_jobs << [:carcass, s] if cfg["include_carcass"]
      sheet_jobs << [:gable, s]   if cfg["include_gable"]
    end
    sheet_jobs << [:bom, nil] if cfg["include_bom"]
    total = sheet_jobs.size

    sheet_jobs.each_with_index do |(kind, s), idx|
      sno = idx + 1
      if kind == :overview
        sheets_html << %(<section class="print-page" data-sheet="#{sno}">#{render_overview_sheet(specs, cfg, sno, total)}</section>)
      elsif kind == :carcass
        sheets_html << %(<section class="print-page" data-sheet="#{sno}">#{render_carcass_4quad_sheet(s, cfg, sno, total)}</section>)
      elsif kind == :gable
        sheets_html << %(<section class="print-page" data-sheet="#{sno}">#{render_gable_cnc_sheet(s, cfg, sno, total)}</section>)
      elsif kind == :bom
        sheets_html << render_bom_html_page(specs, cfg, sno, total)
      end
    end

    paper_css = (cfg["paper"].to_s.upcase == "A4") ? "A4 landscape" : "A3 landscape"
    <<~HTML
      <!DOCTYPE html>
      <html lang="vi">
      <head>
      <meta charset="UTF-8">
      <title>#{xml_esc(cfg['project_name'])} — Bản vẽ kỹ thuật CAD 2D NB</title>
      <style>
        @page { size: #{paper_css}; margin: 6mm; }
        * { box-sizing: border-box; }
        body { margin: 0; padding: 14px; background: #1e293b; font-family: "Segoe UI", Arial, sans-serif; color: #0f172a; }
        .top-bar { max-width: 1122px; margin: 0 auto 14px; background: #0f172a; color: #f8fafc; padding: 10px 16px; border-radius: 8px; display: flex; justify-content: space-between; align-items: center; gap: 12px; }
        .top-bar h1 { margin: 0; font-size: 14px; color: #38bdf8; }
        .top-bar .meta { font-size: 11.5px; color: #cbd5e1; }
        .btn-print { background: #10b981; color: #052e16; border: none; border-radius: 6px; padding: 8px 16px; font-weight: 800; font-size: 12px; cursor: pointer; }
        .btn-print:hover { background: #34d399; }
        .print-page { width: 1122px; min-height: 793px; margin: 0 auto 18px; background: #ffffff; box-shadow: 0 12px 32px rgba(0,0,0,0.45); page-break-after: always; break-after: page; overflow: hidden; }
        .print-page:last-child { page-break-after: auto; break-after: auto; }
        .cad-sheet-svg { display: block; width: 1122px; height: 793px; }
        .bom-sheet { padding: 22px 26px; }
        .bom-head { display: flex; justify-content: space-between; align-items: flex-end; border-bottom: 2.5px solid #0f172a; padding-bottom: 8px; margin-bottom: 12px; }
        .bom-head h2 { margin: 0; font-size: 16px; color: #0f172a; }
        .bom-head .sub { font-size: 11px; color: #475569; }
        .bom-sec { font-size: 12px; font-weight: 800; color: #1e3a8a; margin: 12px 0 5px; text-transform: uppercase; }
        table.bom { width: 100%; border-collapse: collapse; font-size: 10.5px; margin-bottom: 8px; }
        table.bom th { background: #0f172a; color: #ffffff; padding: 5px 7px; text-align: left; border: 1px solid #334155; }
        table.bom td { padding: 4px 7px; border: 1px solid #cbd5e1; }
        table.bom tbody tr:nth-child(even) { background: #f8fafc; }
        .num { text-align: right; font-variant-numeric: tabular-nums; font-weight: 600; }
        @media print {
          body { background: #ffffff; padding: 0; }
          .top-bar { display: none !important; }
          .print-page { width: 100%; min-height: auto; margin: 0; box-shadow: none; }
          .cad-sheet-svg { width: 100%; height: auto; }
        }
      </style>
      </head>
      <body>
        <div class="top-bar">
          <div>
            <h1>📐 #{xml_esc(cfg['project_name'])} — BỘ BẢN VẼ KỸ THUẬT CAD 2D NB (#{total} TỜ)</h1>
            <div class="meta">Khổ #{xml_esc(cfg['paper'])} Ngang • Mẫu khung tên: #{xml_esc(cfg['template_style'])} • #{specs.size} khoang tủ • NB Tủ Bếp Pro V47.0</div>
          </div>
          <button class="btn-print" onclick="window.print()">🖨 In / Lưu PDF (#{xml_esc(cfg['paper'])} Ngang)</button>
        </div>
        #{sheets_html.join("\n")}
      </body>
      </html>
    HTML
  end

  def render_bom_html_page(specs, cfg, sheet_no, total_sheets)
    panel_rows = []
    door_rows  = []
    hw_map     = Hash.new { |h, k| h[k] = { qty: 0, unit: "", notes: [] } }

    specs.each do |s|
      s[:bom][:panels].each do |p|
        panel_rows << "<tr><td>##{s[:index]} #{xml_esc(s[:name])}</td><td>#{xml_esc(p[:part])}</td><td class=\"num\">#{fmt_mm(p[:w])}</td><td class=\"num\">#{fmt_mm(p[:h])}</td><td class=\"num\">#{fmt_mm(p[:t])}</td><td class=\"num\">#{p[:qty]}</td><td>#{xml_esc(p[:mat])}</td><td>#{xml_esc(p[:note])}</td></tr>"
      end
      s[:bom][:doors].each do |d|
        g_txt = (d[:glass_w] > 0) ? "#{fmt_mm(d[:glass_w])} × #{fmt_mm(d[:glass_h])}" : "—"
        door_rows << "<tr><td>##{s[:index]} #{xml_esc(s[:name])}</td><td>#{xml_esc(d[:part])}</td><td class=\"num\">#{fmt_mm(d[:w])}</td><td class=\"num\">#{fmt_mm(d[:h])}</td><td class=\"num\">#{fmt_mm(d[:t])}</td><td class=\"num\">#{d[:qty]}</td><td>#{xml_esc(g_txt)}</td><td>#{xml_esc(d[:mat])}</td><td>#{xml_esc(d[:note])}</td></tr>"
      end
      s[:bom][:moldings].each do |m|
        door_rows << "<tr><td>##{s[:index]} #{xml_esc(s[:name])}</td><td>#{xml_esc(m[:part])}</td><td class=\"num\">#{fmt_mm(m[:w])}</td><td class=\"num\">#{fmt_mm(m[:h])}</td><td class=\"num\">—</td><td class=\"num\">#{m[:qty]}</td><td>—</td><td>#{xml_esc(m[:mat])}</td><td>Phào / Ốp</td></tr>"
      end
      s[:bom][:hardware].each do |hw|
        entry = hw_map[hw[:item]]
        entry[:qty] += hw[:qty].to_i
        entry[:unit] = hw[:unit]
        entry[:notes] << hw[:note] unless hw[:note].to_s.empty? || entry[:notes].include?(hw[:note])
      end
    end

    hw_rows = hw_map.map.with_index do |(item, info), idx|
      "<tr><td class=\"num\">#{idx + 1}</td><td>#{xml_esc(item)}</td><td class=\"num\">#{info[:qty]}</td><td>#{xml_esc(info[:unit])}</td><td>#{xml_esc(info[:notes].join('; '))}</td></tr>"
    end

    <<~HTML
      <section class="print-page bom-sheet" data-sheet="#{sheet_no}">
        <div class="bom-head">
          <div>
            <h2>BẢNG BÓC TÁCH VÁN THÙNG, BÓC CÁNH, KÍNH &amp; PHỤ KIỆN (BOM)</h2>
            <div class="sub">#{xml_esc(cfg['project_name'])} • CĐT: #{xml_esc(cfg['customer_name'])} • #{xml_esc(cfg['company_name'])}</div>
          </div>
          <div class="sub" style="text-align:right;font-weight:700;color:#dc2626;">#{xml_esc(cfg['drawing_code'])}-#{format('%02d', sheet_no)} • TỜ #{sheet_no}/#{total_sheets}</div>
        </div>
        <div class="bom-sec">1. Bóc tách Ván Thùng Tủ &amp; Ngăn Kéo (mm)</div>
        <table class="bom">
          <thead><tr><th>Module</th><th>Chi tiết</th><th>Rộng</th><th>Cao/Dài</th><th>Dày</th><th>SL</th><th>Vật liệu</th><th>Ghi chú CNC</th></tr></thead>
          <tbody>#{panel_rows.join("\n")}</tbody>
        </table>
        <div class="bom-sec">2. Bóc tách Cánh Tủ, Kích thước cắt Kính &amp; Phào / Ốp (mm)</div>
        <table class="bom">
          <thead><tr><th>Module</th><th>Hạng mục</th><th>Rộng</th><th>Cao</th><th>Dày</th><th>SL</th><th>KT cắt Kính</th><th>Vật liệu / Mã màu</th><th>Ghi chú</th></tr></thead>
          <tbody>#{door_rows.empty? ? '<tr><td colspan="9">Không có cánh / phào</td></tr>' : door_rows.join("\n")}</tbody>
        </table>
        <div class="bom-sec">3. Tổng hợp Phụ Kiện &amp; Liên Kết</div>
        <table class="bom">
          <thead><tr><th>STT</th><th>Tên phụ kiện / Vật tư</th><th>Số lượng</th><th>ĐVT</th><th>Quy cách</th></tr></thead>
          <tbody>#{hw_rows.empty? ? '<tr><td colspan="5">Chưa có phụ kiện</td></tr>' : hw_rows.join("\n")}</tbody>
        </table>
      </section>
    HTML
  end

  # ---------------- 8. XUAT AUTOCAD DXF 2D (AC1009, TY LE 1:1 mm) ----------------
  def generate_dxf_2d(specs, opts = {})
    lines = [
      "0", "SECTION", "2", "HEADER",
      "9", "$ACADVER", "1", "AC1009",
      "9", "$INSUNITS", "70", "4",
      "0", "ENDSEC",
      "0", "SECTION", "2", "TABLES",
      "0", "TABLE", "2", "LAYER", "70", "6"
    ]
    [
      ["CARCASS", 7], ["DOORS", 3], ["CUTOUTS", 1], ["CNC_HOLES", 5], ["DIMS", 2], ["TEXT", 7]
    ].each do |lname, col|
      lines += ["0", "LAYER", "2", lname, "70", "0", "62", col.to_s, "6", "CONTINUOUS"]
    end
    lines += ["0", "ENDTAB", "0", "ENDSEC", "0", "SECTION", "2", "ENTITIES"]

    add_line = lambda do |layer, x1, y1, x2, y2|
      lines += ["0", "LINE", "8", layer, "10", format("%.2f", x1), "20", format("%.2f", y1), "30", "0.0", "11", format("%.2f", x2), "21", format("%.2f", y2), "31", "0.0"]
    end
    add_rect = lambda do |layer, x, y, w, h|
      add_line.call(layer, x, y, x + w, y)
      add_line.call(layer, x + w, y, x + w, y + h)
      add_line.call(layer, x + w, y + h, x, y + h)
      add_line.call(layer, x, y + h, x, y)
    end
    add_circle = lambda do |layer, cx, cy, r|
      lines += ["0", "CIRCLE", "8", layer, "10", format("%.2f", cx), "20", format("%.2f", cy), "30", "0.0", "40", format("%.2f", r)]
    end
    add_text = lambda do |layer, x, y, h, txt|
      safe = txt.to_s.gsub(/[\r\n]+/, " ")
      lines += ["0", "TEXT", "8", layer, "10", format("%.2f", x), "20", format("%.2f", y), "30", "0.0", "40", format("%.2f", h), "1", safe]
    end

    # Xep tung module theo hang ngang (moi module: Mat dung + Mat cat + Hoi Trai CNC + Mat day chan nhua)
    cursor_y = 0.0
    specs.each do |s|
      rw = s[:rong]; ch = s[:cao]; sp = s[:saupb]; st = s[:sauthung]
      # 1. Mat dung (0..rw, cursor_y..cursor_y+ch)
      add_rect.call("CARCASS", 0, cursor_y, rw, ch)
      add_text.call("TEXT", 0, cursor_y + ch + 45, 28, "##{s[:index]} #{s[:name]} (#{fmt_mm(rw)}x#{fmt_mm(sp)}x#{fmt_mm(ch)}) - #{s[:kieu_mo_label]}")
      if s[:loai_canh] > 0
        dx0 = s[:khe_trai]; dy0 = cursor_y + s[:z_canh]; dw = s[:w_don]; dh = s[:h_canh]
        if s[:has_l] && s[:has_r]
          add_rect.call("DOORS", dx0, dy0, s[:w_doi], dh)
          add_rect.call("DOORS", dx0 + s[:w_doi] + s[:khe_giua], dy0, s[:w_doi], dh)
        elsif s[:is_hf] || s[:is_piston2]
          hb = (dh - s[:khe_giua]) * (s[:ty_le_hf] / 100.0)
          add_rect.call("DOORS", dx0, dy0, dw, hb)
          add_rect.call("DOORS", dx0, dy0 + hb + s[:khe_giua], dw, dh - hb - s[:khe_giua])
        elsif s[:nk_cnt] >= 1
          zc = dy0
          s[:nk_heights].each do |ht|
            add_rect.call("DOORS", dx0, zc, dw, ht)
            zc += ht + s[:khe_nk_eff]
          end
        else
          add_rect.call("DOORS", dx0, dy0, dw, dh)
        end
      end

      # 2. Mat cat B-B (offset X = rw + 300)
      sec_x = rw + 300.0
      add_rect.call("CARCASS", sec_x, cursor_y, sp, ch)
      add_rect.call("CARCASS", sec_x + s[:y0_thung], cursor_y + s[:cao_chan], st, s[:cao_thung])
      add_text.call("TEXT", sec_x, cursor_y + ch + 45, 24, "MAT CAT B-B (S.PB=#{fmt_mm(sp)} / S.THUNG=#{fmt_mm(st)})")

      # 3. Hoi Trai CNC (offset X = sec_x + sp + 300)
      gx = sec_x + sp + 300.0
      add_rect.call("CARCASS", gx, cursor_y + s[:cao_chan], s[:sauhoi], s[:cao_thung])
      add_text.call("TEXT", gx, cursor_y + ch + 45, 24, "HOI TRAI CNC (#{fmt_mm(s[:sauhoi])}x#{fmt_mm(s[:cao_thung])})")
      s[:holes].select { |h| h["vt"] == "hoi_trai" }.each do |h|
        if h["hinh"] == "circle"
          add_circle.call("CUTOUTS", gx + h["x"].to_f, cursor_y + s[:cao_chan] + h["y"].to_f, h["d"].to_f * 0.5)
        else
          add_rect.call("CUTOUTS", gx + h["x"].to_f, cursor_y + s[:cao_chan] + h["y"].to_f, h["w"].to_f, h["h"].to_f)
        end
      end
      if s[:hien_bl] && s[:has_l]
        bl_cnt = (s[:h_canh] < 900.0) ? 2 : (s[:h_canh] < 1500.0 ? 3 : 4)
        kc = [s[:bl_mep], 80.0].max
        bl_cnt.times do |i|
          z_rel = kc + i * ((s[:h_canh] - 2 * kc) / [bl_cnt - 1, 1].max)
          add_circle.call("CNC_HOLES", gx + 37.0, cursor_y + s[:z_canh] + z_rel - 16.0, 2.5)
          add_circle.call("CNC_HOLES", gx + 37.0, cursor_y + s[:z_canh] + z_rel + 16.0, 2.5)
        end
      end

      # 4. Mat Day & Lo chan nhua (offset X = gx + st + 300)
      bx = gx + s[:sauhoi] + 300.0
      add_rect.call("CARCASS", bx, cursor_y, rw, st)
      add_text.call("TEXT", bx, cursor_y + st + 45, 24, "MAT DAY & CHAN NHUA (#{s[:legs].size} chan)")
      s[:legs].each do |lx, ly|
        ly_rel = ly - s[:y0_thung]
        [[-16.0, -16.0], [16.0, -16.0], [-16.0, 16.0], [16.0, 16.0]].each do |dx, dy|
          add_circle.call("CNC_HOLES", bx + lx + dx, cursor_y + ly_rel + dy, 1.5)
        end
      end
      s[:holes].select { |h| h["vt"] == "day" }.each do |h|
        if h["hinh"] == "circle"
          add_circle.call("CUTOUTS", bx + h["x"].to_f, cursor_y + h["y"].to_f, h["d"].to_f * 0.5)
        else
          add_rect.call("CUTOUTS", bx + h["x"].to_f, cursor_y + h["y"].to_f, h["w"].to_f, h["h"].to_f)
        end
      end

      cursor_y -= ([ch, st].max + 450.0)
    end

    lines += ["0", "ENDSEC", "0", "EOF"]
    lines.join("\r\n") + "\r\n"
  end

  # ---------------- 9. XUAT EXCEL CSV (UTF-8 BOM) ----------------
  def generate_bom_csv(specs)
    esc = ->(v) { '"' + v.to_s.gsub('"', '""') + '"' }
    rows = []
    rows << ["Nhóm", "Module", "Chi tiết / Hạng mục", "Rộng (mm)", "Cao/Dài (mm)", "Dày (mm)", "Số lượng", "KT cắt Kính (mm)", "Vật liệu / Quy cách", "Ghi chú"].map(&esc).join(",")
    specs.each do |s|
      mod_lbl = "##{s[:index]} #{s[:name]}"
      s[:bom][:panels].each do |p|
        rows << ["Ván thùng", mod_lbl, p[:part], fmt_mm(p[:w]), fmt_mm(p[:h]), fmt_mm(p[:t]), p[:qty], "", p[:mat], p[:note]].map(&esc).join(",")
      end
      s[:bom][:doors].each do |d|
        g = (d[:glass_w] > 0) ? "#{fmt_mm(d[:glass_w])}x#{fmt_mm(d[:glass_h])}" : ""
        rows << ["Cánh tủ", mod_lbl, d[:part], fmt_mm(d[:w]), fmt_mm(d[:h]), fmt_mm(d[:t]), d[:qty], g, d[:mat], d[:note]].map(&esc).join(",")
      end
      s[:bom][:moldings].each do |m|
        rows << ["Phào & Ốp", mod_lbl, m[:part], fmt_mm(m[:w]), fmt_mm(m[:h]), "", m[:qty], "", m[:mat], ""].map(&esc).join(",")
      end
      s[:bom][:hardware].each do |hw|
        rows << ["Phụ kiện", mod_lbl, hw[:item], "", "", "", hw[:qty], "", hw[:unit], hw[:note]].map(&esc).join(",")
      end
    end
    "\uFEFF" + rows.join("\r\n") + "\r\n"
  end

  # ---------------- 10. DIALOG CAD 2D NB STUDIO TRONG SKETCHUP ----------------
  def drawing_studio_payload(opts = {})
    cfg = DRAWING_DEFAULTS.merge(opts || {})
    specs = collect_drawing_cabinets(cfg["scope"])
    sel_cnt = selected_nb_cabinets.size
    all_cnt = all_nb_cabinets.size
    preview_svg = ""
    if specs.any?
      preview_svg = if cfg["include_overview"] && specs.size > 1
                      render_overview_sheet(specs, cfg, 1, 1)
                    else
                      render_carcass_4quad_sheet(specs[0], cfg, 1, 1)
                    end
    end
    {
      version: VERSION,
      sel_count: sel_cnt,
      all_count: all_cnt,
      cabinets: specs.map do |s|
        {
          index: s[:index], name: s[:name], he_tu: s[:he_tu_label],
          dims: "#{fmt_mm(s[:rong])}×#{fmt_mm(s[:saupb])}×#{fmt_mm(s[:cao])}",
          ket_cau: s[:ket_cau_label], kieu_mo: s[:kieu_mo_label],
          door_mat: s[:door_mat_label], holes: s[:holes].size,
          panels_cnt: s[:bom][:panels].inject(0) { |sum, p| sum + p[:qty].to_i },
          doors_cnt:  s[:bom][:doors].inject(0)  { |sum, d| sum + d[:qty].to_i }
        }
      end,
      preview_svg: preview_svg
    }
  end

  def show_drawing_studio
    if @drawing_dialog && @drawing_dialog.visible?
      @drawing_dialog.bring_to_front
      push_drawing_payload(DRAWING_DEFAULTS)
      return
    end
    html_path = File.join(plugin_dir, "drawing_studio.html")
    unless File.exist?(html_path)
      UI.messagebox("Không tìm thấy tệp drawing_studio.html tại:\n#{html_path}")
      return
    end
    @drawing_dialog = UI::HtmlDialog.new(
      dialog_title: "NB CAD 2D — Xuất Bản Vẽ Kỹ Thuật & BOM (V#{VERSION})",
      preferences_key: "NB_TuBep_Pro_Drawing2D_V47",
      scrollable: false,
      resizable: true,
      width: 1060,
      height: 760,
      left: 70,
      top: 50,
      style: UI::HtmlDialog::STYLE_DIALOG
    )
    @drawing_dialog.set_file(html_path)
    @drawing_dialog.add_action_callback("refresh_preview") do |_d, json_str|
      opts = JSON.parse(json_str.to_s) rescue {}
      push_drawing_payload(opts)
    end
    @drawing_dialog.add_action_callback("export_drawing") do |_d, json_str|
      req = JSON.parse(json_str.to_s) rescue {}
      fmt = req["format"].to_s
      opts = DRAWING_DEFAULTS.merge(req["options"] || {})
      specs = collect_drawing_cabinets(opts["scope"])
      if specs.empty?
        UI.messagebox("Chưa có khoang tủ NB nào trong mô hình để xuất bản vẽ!")
        next
      end
      base = opts["drawing_code"].to_s.gsub(/[^A-Za-z0-9_\-]/, "_")
      base = "NB_CAD2D" if base.empty?
      ext_map = {
        "html" => ["HTML Vector Print-to-PDF|*.html||", "#{base}_CAD2D_NB.html"],
        "dxf"  => ["AutoCAD 2D DXF (1:1 mm)|*.dxf||", "#{base}_CAD2D_NB.dxf"],
        "csv"  => ["Excel BOM Cutlist CSV|*.csv||", "#{base}_BOM_NB.csv"]
      }
      filter, def_name = ext_map[fmt] || ext_map["html"]
      save_path = UI.savepanel("Lưu bản vẽ NB CAD 2D", "", def_name)
      next unless save_path && !save_path.empty?
      content = case fmt
                when "dxf" then generate_dxf_2d(specs, opts)
                when "csv" then generate_bom_csv(specs)
                else            generate_drawing_html(specs, opts)
                end
      File.open(save_path, "wb") { |f| f.write(content) }
      if fmt == "html" && UI.respond_to?(:openURL)
        UI.openURL("file:///" + save_path.tr("\\", "/"))
      end
      @drawing_dialog.execute_script("onExportDone(#{JSON.generate({ ok: true, path: save_path, format: fmt })});")
    end
    @drawing_dialog.show
    UI.start_timer(0.18, false) { push_drawing_payload(DRAWING_DEFAULTS) }
  end

  def push_drawing_payload(opts = {})
    return unless @drawing_dialog && @drawing_dialog.visible?
    payload = drawing_studio_payload(opts)
    @drawing_dialog.execute_script("loadDrawingData(#{JSON.generate(payload)});")
  rescue => e
    puts "[NB CAD 2D] push_drawing_payload error: #{e.message}"
  end
end
