# encoding: UTF-8
# ==============================================================================
# NB TU BEP PRO — MODULE XUAT BAN VE 2 LOAI CHUAN CAD 2D NB (V49.0)
# - LOAI 1 (assembly): BAN KET CAU THUNG TU LAP RAP (Shop Drawing 4 o khong
#   canh: Mat dung / Mat cat B-B / Phoi canh 3D / Mat day & CT de chan 4xØ3mm)
#   + Phan ra tam hoi CNC 3 cot + Bang boc van BOM.
# - LOAI 2 (technical): BAN VE KY THUAT (Mat bang tu bep toan trang + Mat dung
#   tu bep co canh toan trang kem net dut chieu mo canh + BVKT chi tiet).
# - CHIEU TRUC TIEP HINH HOC 3D THAT TU SKETCHUP (KHONG VE LAI THUNG / CANH).
# ==============================================================================

require "json"
require "fileutils"
require "time"
require "base64"
require "tmpdir"

module NB_TuBep_Pro
  extend self

  DRAWING_DEFAULTS = {
    "drawing_type"     => "both",           # "assembly" | "technical" | "both"
    "scope"            => "all",            # "selected" | "all"
    "paper"            => "A3",             # "A3" | "A4"
    "template_style"   => "classic_bottom", # "classic_bottom" | "cad_right_iso" | "modern_banner" | "workshop_spec"
    "capture_mode"     => "vector_3d",      # "vector_3d" | "sketchup_snapshot"
    "show_door_swing"  => true,             # Hien net dut the hien chieu mo canh
    "show_shaded"      => true,             # Giu mau vat lieu SketchUp (false = net den trang CAD)
    "project_name"     => "HỆ TỦ BẾP NB PRO",
    "customer_name"    => "Chủ đầu tư",
    "company_name"     => "NỘI THẤT NB — CAD 2D NB",
    "designer_name"    => "KTS. NB",
    "drawing_code"     => "KT-TB-01",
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
    3  => "Giá dao thớt đa năng",
    4  => "Thùng gạo âm tủ",
    5  => "Thùng rác âm tủ (Đơn/Đôi)",
    6  => "Giá góc liên hoàn / Mâm xoay",
    7  => "Giá bát cố định",
    8  => "Giá bát nâng hạ",
    9  => "Giá gia vị nâng hạ",
    10 => "Tủ kho 6 tầng",
    11 => "Khoang lò nướng / Vi sóng",
    12 => "Giá gia vị chai lọ (150–400mm)",
    13 => "Kệ chai lọ tẩy rửa dưới chậu",
    99 => "Phụ kiện tùy chỉnh (Tự tạo)"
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

  CATEGORY_DEFAULT_HEX = {
    carcass:     "#f1f5f9",
    door:        "#f5ead6",
    door_glass:  "#dbeafe",
    door_handle: "#475569",
    door_cnc:    "#fca5a5",
    molding:     "#e2e8f0",
    drawer_box:  "#e8eef5",
    hardware:    "#cbd5e1",
    cnc:         "#fca5a5",
    leg:         "#334155"
  }.freeze

  CATEGORY_DEPTH_BIAS = {
    carcass:     0.0,
    drawer_box:  0.1,
    molding:     0.15,
    hardware:    0.2,
    leg:         0.2,
    door:        0.35,
    door_glass:  0.4,
    door_handle: 0.55,
    door_cnc:    0.6,
    cnc:         0.65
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

  # ==============================================================================
  # 1. TRICH XUAT HINH HOC 3D THAT TU SKETCHUP (FACES, EDGES, REAL DOORS)
  # ==============================================================================

  def face_outer_points(face)
    if face.respond_to?(:outer_loop) && face.outer_loop
      lp = face.outer_loop
      if lp.respond_to?(:vertices) && lp.vertices && !lp.vertices.empty?
        return lp.vertices.map(&:position)
      elsif lp.respond_to?(:edges) && lp.edges && !lp.edges.empty?
        pts = []
        lp.edges.each do |e|
          p1 = e.start.position
          p2 = e.end.position
          if pts.empty?
            pts << p1 << p2
          elsif pts.last.distance(p1) < 1e-4
            pts << p2
          elsif pts.last.distance(p2) < 1e-4
            pts << p1
          else
            pts << p1
          end
        end
        pts.pop if pts.size > 2 && pts.first.distance(pts.last) < 1e-4
        return pts if pts.size >= 3
      end
    end
    return face.vertices.map(&:position) if face.respond_to?(:vertices) && face.vertices && !face.vertices.empty?
    return face.pts if face.respond_to?(:pts) && face.pts && !face.pts.empty?
    []
  rescue
    []
  end

  def material_to_hex_alpha(mat, fallback_hex = "#e2e8f0")
    return [fallback_hex, 1.0] unless mat
    col = mat.respond_to?(:color) ? mat.color : nil
    hex = if col && col.respond_to?(:red)
            format("#%02x%02x%02x",
                   [[col.red.to_i, 0].max, 255].min,
                   [[col.green.to_i, 0].max, 255].min,
                   [[col.blue.to_i, 0].max, 255].min)
          else
            fallback_hex
          end
    alpha = mat.respond_to?(:alpha) ? [[mat.alpha.to_f, 0.12].max, 1.0].min : 1.0
    [hex, alpha]
  rescue
    [fallback_hex, 1.0]
  end

  def shade_hex_color(hex, factor)
    s = hex.to_s.sub("#", "")
    return hex unless s.length == 6
    r = [[(s[0..1].to_i(16) * factor).round, 0].max, 255].min
    g = [[(s[2..3].to_i(16) * factor).round, 0].max, 255].min
    b = [[(s[4..5].to_i(16) * factor).round, 0].max, 255].min
    format("#%02x%02x%02x", r, g, b)
  end

  def is_door_panel_group?(gname)
    n = gname.to_s
    n.start_with?("Canh_") && !(n =~ /Lo_CNC_|Hop_Blum|Can_Tay_Nang|Piston|De_Piston|Ban_Le|De_BL|Chen_BL/i)
  end

  def classify_sketchup_entity(top_grp, leaf_grp, layer_name, alpha)
    tn = top_grp.to_s
    ln = leaf_grp.to_s
    ly = layer_name.to_s

    return :cnc        if tn =~ /Lo_CNC_|De_BL|De_Canh|Ban_Le|Chen_BL/i || ly == "06_Ban_Le_CNC"
    return :hardware   if tn =~ /PK_|Piston|De_Piston|Hop_Blum|Can_Tay_Nang|Bas_Treo|Truc_Xoay|Khay_|Gia_Treo_Ly|Dia_Thuy_Tinh|Lo_Nuong|Vi_Song|May_Rua_Bat|Tu_Lanh/i || ln =~ /Ray_Truot|Khoa_Cam|Khoa_Gai|De_Khoa|Can_Bop|BanhXe_Chinh|Chinh_Sau|Chot_Nang|Ray_Am|Ray_Movento|Ray_Hop|Thanh_Bat_Hoi|GiamChan_BLUMOTION|Chot_Moc_Hau|Chinh_Nghieng|Thanh_OnDinh|ThanhRang_OnDinh|BanhRang_OnDinh|Truc_DongBo|Bo_TIPON|Cum_TIPON|Chot_Kich|Bas_MatCanh|Bas_Hau|Bas_Chinh|LanCan_/i || ly == "07_Phu_Kien_3D"
    if is_door_panel_group?(tn) || ly.start_with?("04_Canh")
      return :door_cnc    if ln.include?("Chen_BL") || ly == "06_Ban_Le_CNC"
      return :door_handle if ln =~ /Tay_|BienDang_TayAm/i
      return :door        if ln == "Vien_Son_Kinh"
      return :door_glass  if ln =~ /Kinh/i || alpha < 0.85
      return :door
    end
    return :leg        if tn.start_with?("Chan_")
    return :molding    if tn =~ /\A(Phao_|Op_|Khung_Nhom_Phao)/i || ly =~ /Phao|Op_Hoi/i
    return :drawer_box if tn.start_with?("Hop_NK") || ly == "05_Ngan_Keo"
    :carcass
  end

  def infer_door_swing_direction(door_name, local_bb_x0, local_bb_x1, cfg = {})
    n = door_name.to_s
    return :lift_up if n =~ /Lat|BlumHF|Flip/i
    return :drawer  if n =~ /NK\d*|LienHoan/i
    return :left    if n =~ /Trai\z|_Trai_/i
    return :right   if n =~ /Phai\z|_Phai_/i
    if n =~ /Goc_Mu/i
      return (local_bb_x0.abs > local_bb_x1.abs) ? :right : :left if (local_bb_x0.abs - local_bb_x1.abs).abs > 5.0
      return (cfg["g02_huong_goc"].to_i == 1) ? :right : :left
    end
    # Neu nhom canh duoc dung quanh truc ban le ben phai (local x am) -> mo phai
    if local_bb_x0 < -10.0 && local_bb_x1.abs < 15.0
      return :right
    end
    kieu = cfg["n06_kieu_mo"].to_i
    return :right   if kieu == 13
    return :lift_up if [8, 9, 10, 11, 14].include?(kieu)
    return :drawer  if [3, 4, 7, 12].include?(kieu)
    :left
  end

  def collect_local_bounds_mm(ents, tr_acc = Geom::Transformation.new, out = nil)
    out ||= { x0: Float::INFINITY, x1: -Float::INFINITY, y0: Float::INFINITY, y1: -Float::INFINITY, z0: Float::INFINITY, z1: -Float::INFINITY }
    ents.each do |e|
      next unless e.valid?
      if e.is_a?(Sketchup::Group)
        next if e.name.to_s == "KyHieu_ChieuMo_Canh" || (e.layer && e.layer.name.to_s == "04_Ky_Hieu_Chieu_Canh")
        collect_local_bounds_mm(e.entities, tr_acc * e.transformation, out)
      elsif e.is_a?(Sketchup::ComponentInstance)
        collect_local_bounds_mm(e.definition.entities, tr_acc * e.transformation, out)
      elsif e.is_a?(Sketchup::Face)
        face_outer_points(e).each do |pt|
          p = pt.transform(tr_acc)
          x = p.x.to_mm; y = p.y.to_mm; z = p.z.to_mm
          out[:x0] = x if x < out[:x0]; out[:x1] = x if x > out[:x1]
          out[:y0] = y if y < out[:y0]; out[:y1] = y if y > out[:y1]
          out[:z0] = z if z < out[:z0]; out[:z1] = z if z > out[:z1]
        end
      end
    end
    out
  end

  def compute_poly_normal(pts_mm)
    return [0.0, 0.0, 1.0] if pts_mm.size < 3
    p0 = pts_mm[0]
    (1...(pts_mm.size - 1)).each do |i|
      p1 = pts_mm[i]
      p2 = pts_mm[i + 1]
      v1x = p1[0] - p0[0]; v1y = p1[1] - p0[1]; v1z = p1[2] - p0[2]
      v2x = p2[0] - p0[0]; v2y = p2[1] - p0[1]; v2z = p2[2] - p0[2]
      nx = v1y * v2z - v1z * v2y
      ny = v1z * v2x - v1x * v2z
      nz = v1x * v2y - v1y * v2x
      len = Math.sqrt(nx * nx + ny * ny + nz * nz)
      return [nx / len, ny / len, nz / len] if len > 1e-6
    end
    [0.0, 0.0, 1.0]
  end

  # Trich xuat toan bo Face & Edge & Door 3D that cua 1 khoang tu SketchUp
  def extract_cabinet_3d_geometry(inst, cfg = {}, opts = {})
    return { faces: [], edges: [], doors: [], bbox: nil } unless inst && inst.valid?
    use_world = !!opts[:world]
    tr_root   = use_world ? inst.transformation : Geom::Transformation.new
    if opts[:offset_mm]
      ox, oy, oz = opts[:offset_mm]
      tr_root = Geom::Transformation.translation([ox.to_f.mm, oy.to_f.mm, oz.to_f.mm]) * tr_root
    end

    faces = []
    edges = []
    doors = []
    min_x = Float::INFINITY; max_x = -Float::INFINITY
    min_y = Float::INFINITY; max_y = -Float::INFINITY
    min_z = Float::INFINITY; max_z = -Float::INFINITY

    walk = lambda do |ents, tr_acc, top_grp, leaf_grp, inherited_mat, inherited_layer|
      ents.each do |e|
        next unless e.valid?
        next if e.respond_to?(:hidden?) && e.hidden?
        e_layer = (e.respond_to?(:layer) && e.layer) ? e.layer.name.to_s : inherited_layer
        next if e_layer == "04_Ky_Hieu_Chieu_Canh"
        e_mat   = (e.respond_to?(:material) && e.material) ? e.material : inherited_mat

        if e.is_a?(Sketchup::Group)
          gname = e.name.to_s
          next if gname == "KyHieu_ChieuMo_Canh"
          cur_top = top_grp.nil? ? gname : top_grp
          next_tr = tr_acc * e.transformation

          # Ghi nhan quad 3D mat truoc cua tung nhom canh that de chong net dut chieu mo
          if top_grp.nil? && is_door_panel_group?(gname)
            lbb = collect_local_bounds_mm(e.entities)
            if lbb[:x0].finite? && (lbb[:x1] - lbb[:x0]).abs > 15.0 && (lbb[:z1] - lbb[:z0]).abs > 15.0
              # 4 goc mat truoc cua canh (ly0 = mat truoc huong -Y)
              y_front = lbb[:y0]
              quad_3d = [
                Geom::Point3d.new(lbb[:x0].mm, y_front.mm, lbb[:z0].mm), # bottom-left
                Geom::Point3d.new(lbb[:x1].mm, y_front.mm, lbb[:z0].mm), # bottom-right
                Geom::Point3d.new(lbb[:x1].mm, y_front.mm, lbb[:z1].mm), # top-right
                Geom::Point3d.new(lbb[:x0].mm, y_front.mm, lbb[:z1].mm)  # top-left
              ].map do |pt|
                wpt = pt.transform(next_tr)
                [wpt.x.to_mm, wpt.y.to_mm, wpt.z.to_mm]
              end
              swing = infer_door_swing_direction(gname, lbb[:x0], lbb[:x1], cfg)
              doors << {
                name: gname,
                swing: swing,
                quad: quad_3d,
                w_mm: (lbb[:x1] - lbb[:x0]).abs,
                h_mm: (lbb[:z1] - lbb[:z0]).abs
              }
            end
          end

          walk.call(e.entities, next_tr, cur_top, gname, e_mat, e_layer)
        elsif e.is_a?(Sketchup::ComponentInstance)
          cname = e.name.to_s
          cname = e.definition.name.to_s if cname.empty? && e.definition
          cur_top = top_grp.nil? ? cname : top_grp
          walk.call(e.definition.entities, tr_acc * e.transformation, cur_top, cname, e_mat, e_layer)
        elsif e.is_a?(Sketchup::Face)
          raw_pts = face_outer_points(e)
          next if raw_pts.size < 3
          pts_mm = raw_pts.map do |pt|
            wpt = pt.transform(tr_acc)
            x = wpt.x.to_mm; y = wpt.y.to_mm; z = wpt.z.to_mm
            min_x = x if x < min_x; max_x = x if x > max_x
            min_y = y if y < min_y; max_y = y if y > max_y
            min_z = z if z < min_z; max_z = z if z > max_z
            [x, y, z]
          end
          f_mat = e.material || (e.respond_to?(:back_material) ? e.back_material : nil) || e_mat
          raw_hex, alpha = material_to_hex_alpha(f_mat, nil)
          cat = classify_sketchup_entity(top_grp, leaf_grp, e_layer, alpha)
          hex = raw_hex || CATEGORY_DEFAULT_HEX[cat] || "#e2e8f0"
          alpha = [alpha, 0.38].min if cat == :door_glass && alpha > 0.8
          normal = compute_poly_normal(pts_mm)
          faces << {
            pts: pts_mm,
            normal: normal,
            color: hex,
            alpha: alpha,
            cat: cat,
            mat_name: (f_mat && f_mat.respond_to?(:name)) ? f_mat.name.to_s : "",
            top_grp: top_grp.to_s,
            leaf_grp: leaf_grp.to_s
          }
        elsif e.is_a?(Sketchup::Edge)
          next if (e.respond_to?(:soft?) && e.soft?) || (e.respond_to?(:smooth?) && e.smooth?)
          p1 = e.start.position.transform(tr_acc)
          p2 = e.end.position.transform(tr_acc)
          a = [p1.x.to_mm, p1.y.to_mm, p1.z.to_mm]
          b = [p2.x.to_mm, p2.y.to_mm, p2.z.to_mm]
          next if ((a[0] - b[0])**2 + (a[1] - b[1])**2 + (a[2] - b[2])**2) < 0.04
          cat = classify_sketchup_entity(top_grp, leaf_grp, e_layer, 1.0)
          edges << {
            p1: a, p2: b,
            cat: cat,
            top_grp: top_grp.to_s,
            leaf_grp: leaf_grp.to_s
          }
        end
      end
    end

    walk.call(inst.definition.entities, tr_root, nil, "", inst.material, "")
    bbox = min_x.finite? ? { x0: min_x, x1: max_x, y0: min_y, y1: max_y, z0: min_z, z1: max_z } : nil
    { faces: faces, edges: edges, doors: doors, bbox: bbox }
  end

  def filter_geometry(geom, include_re: nil, exclude_re: nil, include_cats: nil, exclude_cats: nil)
    keep = lambda do |item|
      tn = item[:top_grp].to_s
      return false if include_re && !(tn =~ include_re)
      return false if exclude_re && (tn =~ exclude_re)
      return false if include_cats && !include_cats.include?(item[:cat])
      return false if exclude_cats && exclude_cats.include?(item[:cat])
      true
    end
    {
      faces: geom[:faces].select(&keep),
      edges: geom[:edges].select(&keep),
      doors: geom[:doors].select do |d|
        ok = true
        ok &&= !!(d[:name] =~ include_re) if include_re
        ok &&= !(d[:name] =~ exclude_re) if exclude_re
        ok
      end
    }
  end

  # ==============================================================================
  # 2. BO CHIEU 3D -> 2D TRUC GIAO & PHOI CANH (PAINTER'S HSR + REAL DOOR SWINGS)
  # ==============================================================================

  # Tra ve lambda [u, v, depth] (mm) va huong nhin view_dir (huong tu vat ve camera)
  def projection_basis(view_type)
    case view_type
    when :front
      # Nhin tu -Y ve +Y: u=X (trai->phai), v=Z (duoi->tren), depth=-Y (gan camera lon hon)
      { view_dir: [0.0, -1.0, 0.0], light_dir: [-0.35, -0.85, 0.40], fn: ->(x, y, z) { [x, z, -y] } }
    when :back, :gable_back
      # Nhin tam Hau: u=X, v=Z, depth=+Y (hoac nhin tu trong tu ra sau)
      { view_dir: [0.0, -1.0, 0.0], light_dir: [0.25, -0.88, 0.40], fn: ->(x, y, z) { [x, z, -y] } }
    when :section_right, :gable_right
      # Nhin tu trai (-X) sang phai (+X) (an Hoi_Trai de thay ket cau ben trong)
      # u=Y (truoc ben trai -> sau ben phai), v=Z, depth=-X
      { view_dir: [-1.0, 0.0, 0.0], light_dir: [-0.85, -0.32, 0.42], fn: ->(x, y, z) { [y, z, -x] } }
    when :gable_left
      # Mat trong Hoi_Trai nhin tu +X ve -X: u=Y (mep truoc ben trai -> mep sau ben phai), v=Z, depth=+X
      { view_dir: [1.0, 0.0, 0.0], light_dir: [0.85, -0.32, 0.42], fn: ->(x, y, z) { [y, z, x] } }
    when :top
      # Mat bang nhin tu +Z xuong -Z: u=X, v=-Y (mat truoc canh o duoi, tuong o tren), depth=+Z
      { view_dir: [0.0, 0.0, 1.0], light_dir: [-0.30, -0.35, 0.89], fn: ->(x, y, z) { [x, -y, z] } }
    when :bottom
      # Mat day nhin tu -Z len +Z: u=X, v=Y (mat truoc canh o duoi, sau o tren), depth=-Z
      { view_dir: [0.0, 0.0, -1.0], light_dir: [-0.25, -0.30, -0.92], fn: ->(x, y, z) { [x, y, -z] } }
    when :iso
      # Phoi canh 3D truc giao goc truoc-trai-tren (thay Mat truoc, Hoi trai, Noc)
      # V = normalize(-0.52, -0.76, 0.39)
      # R = [0.8253, -0.5647, 0.0]
      # U = [0.2202,  0.3219, 0.9209]
      {
        view_dir: [-0.520, -0.760, 0.390],
        light_dir: [-0.45, -0.68, 0.58],
        fn: ->(x, y, z) {
          u = 0.8253 * x - 0.5647 * y
          v = 0.2202 * x + 0.3219 * y + 0.9209 * z
          d = -0.520 * x - 0.760 * y + 0.390 * z
          [u, v, d]
        }
      }
    else
      { view_dir: [0.0, -1.0, 0.0], light_dir: [-0.35, -0.85, 0.40], fn: ->(x, y, z) { [x, z, -y] } }
    end
  end

  def project_geometry_to_svg(geom, view_type, box_x, box_y, box_w, box_h, opts = {})
    basis    = projection_basis(view_type)
    proj_fn  = basis[:fn]
    vx, vy, vz = basis[:view_dir]
    lx, ly, lz = basis[:light_dir]
    shaded   = (opts[:shaded].nil? ? true : !!opts[:shaded])
    pad_l    = (opts[:pad_l] || 36.0).to_f
    pad_r    = (opts[:pad_r] || 28.0).to_f
    pad_t    = (opts[:pad_t] || 26.0).to_f
    pad_b    = (opts[:pad_b] || 26.0).to_f
    show_sw  = (opts[:show_door_swing].nil? ? true : !!opts[:show_door_swing])
    sw_col   = opts[:swing_color] || "#1d4ed8"

    # 1. Chieu tat ca Face hop le (bo qua mat nam ngang vuong goc tia nhin |N.V| < 0.05)
    proj_faces = []
    umin = Float::INFINITY; umax = -Float::INFINITY
    vmin = Float::INFINITY; vmax = -Float::INFINITY

    geom[:faces].each do |f|
      nx, ny, nz = f[:normal]
      ndotv = nx * vx + ny * vy + nz * vz
      next if ndotv.abs < 0.05

      pts_2d = []
      sum_d = 0.0
      fu0 = Float::INFINITY; fu1 = -Float::INFINITY
      fv0 = Float::INFINITY; fv1 = -Float::INFINITY
      f[:pts].each do |px, py, pz|
        u, v, d = proj_fn.call(px, py, pz)
        umin = u if u < umin; umax = u if u > umax
        vmin = v if v < vmin; vmax = v if v > vmax
        fu0 = u if u < fu0; fu1 = u if u > fu1
        fv0 = v if v < fv0; fv1 = v if v > fv1
        pts_2d << [u, v]
        sum_d += d
      end
      next if pts_2d.size < 3

      # Bo qua da giac co dien tich chieu gan bang 0
      area2 = 0.0
      n_pts = pts_2d.size
      i = 0
      while i < n_pts
        p1 = pts_2d[i]
        p2 = pts_2d[(i + 1) % n_pts]
        area2 += (p1[0] * p2[1] - p2[0] * p1[1])
        i += 1
      end
      next if area2.abs < 0.5

      avg_d = sum_d / n_pts.to_f
      bias  = CATEGORY_DEPTH_BIAS[f[:cat]] || 0.0
      sign  = ndotv >= 0.0 ? 1.0 : -1.0
      ndotl = (nx * sign) * lx + (ny * sign) * ly + (nz * sign) * lz
      shade_f = 0.80 + 0.20 * [[ndotl, 0.0].max, 1.0].min
      fill_hex = shaded ? shade_hex_color(f[:color], shade_f) : "#ffffff"

      proj_faces << {
        pts: pts_2d,
        du: fu1 - fu0,
        dv: fv1 - fv0,
        area_mm: area2.abs * 0.5,
        depth: avg_d + bias,
        fill: fill_hex,
        alpha: shaded ? f[:alpha] : (f[:cat] == :door_glass ? 0.25 : 1.0),
        cat: f[:cat],
        mat_name: f[:mat_name].to_s
      }
    end

    # Neu khong co mat nao (VD nhom chi co canh), dung edges de tinh bounds
    if !umin.finite? && geom[:edges].any?
      geom[:edges].each do |ed|
        [ed[:p1], ed[:p2]].each do |px, py, pz|
          u, v, _ = proj_fn.call(px, py, pz)
          umin = u if u < umin; umax = u if u > umax
          vmin = v if v < vmin; vmax = v if v > vmax
        end
      end
    end

    return { svg: "", empty: true } unless umin.finite? && vmax.finite?

    if opts[:fixed_bounds]
      fb = opts[:fixed_bounds]
      umin = fb[:umin]; umax = fb[:umax]; vmin = fb[:vmin]; vmax = fb[:vmax]
    end

    span_u = [umax - umin, 10.0].max
    span_v = [vmax - vmin, 10.0].max
    avail_w = [box_w - pad_l - pad_r, 40.0].max
    avail_h = [box_h - pad_t - pad_b, 40.0].max
    sc = [avail_w / span_u, avail_h / span_v].min
    off_x = box_x + pad_l + (avail_w - span_u * sc) * 0.5
    off_y = box_y + pad_t + (avail_h - span_v * sc) * 0.5
    sc2 = sc * sc

    to_px = lambda do |u, v|
      [off_x + (u - umin) * sc, off_y + (vmax - v) * sc]
    end

    # Loc bo mat vi mo (< 0.85px hoac dien tich < 0.7px^2) & khu trung mat truoc/sau cung vien 2D (giu mat gan camera nhat!)
    dedup = {}
    proj_faces.each do |pf|
      next if pf[:area_mm] * sc2 < 0.7 && (pf[:du] * sc < 1.2 || pf[:dv] * sc < 1.2)
      key = pf[:pts].map { |u, v| [(u * 2.0).round, (v * 2.0).round] }.sort
      prev = dedup[key]
      if prev.nil? || pf[:depth] > prev[:depth]
        dedup[key] = pf
      end
    end
    visible_faces = dedup.values
    visible_faces.sort_by! { |pf| pf[:depth] }

    has_inox_caro = visible_faces.any? { |pf| pf[:cat] == :carcass && pf[:mat_name].include?("InoxCaro") }
    pat_id = "nb-inox-caro-#{view_type}-#{(box_x.to_i.abs * 31 + box_y.to_i.abs)}"

    out = [%(<g class="proj-3d proj-#{view_type}">)]
    if has_inox_caro
      out << %(<defs><pattern id="#{pat_id}" class="nb-inox-caro-pat" width="7" height="7" patternUnits="userSpaceOnUse"><path d="M0 3.5 L3.5 0 L7 3.5 L3.5 7 Z" fill="none" stroke="#475569" stroke-opacity="0.30" stroke-width="0.65"/></pattern></defs>)
    end

    visible_faces.each do |pf|
      pstr = pf[:pts].map { |u, v|
        sx = (off_x + (u - umin) * sc).round(1)
        sy = (off_y + (vmax - v) * sc).round(1)
        "#{sx},#{sy}"
      }.join(" ")
      sw = case pf[:cat]
           when :door, :carcass, :molding then "0.75"
           when :door_glass               then "0.65"
           when :cnc, :door_cnc           then "0.85"
           else                                "0.55"
           end
      scol = case pf[:cat]
             when :cnc, :door_cnc then "#dc2626"
             when :door_glass     then "#0284c7"
             when :hardware       then "#475569"
             else                      "#0f172a"
             end
      op_attr = (pf[:alpha] < 0.96) ? %( fill-opacity="#{pf[:alpha].round(2)}") : ""
      out << %(<polygon points="#{pstr}" fill="#{pf[:fill]}"#{op_attr} stroke="#{scol}" stroke-width="#{sw}" stroke-linejoin="round"/>)
      if has_inox_caro && pf[:cat] == :carcass && pf[:mat_name].include?("InoxCaro")
        out << %(<polygon points="#{pstr}" fill="url(##{pat_id})" stroke="none"/>)
      end
    end

    # 2. Chong NET DUT CHIEU MO CANH len dung toa do 3D that cua tung nhom canh
    if show_sw && [:front, :iso].include?(view_type) && geom[:doors] && !geom[:doors].empty?
      out << render_door_swings_svg(geom[:doors], proj_fn, to_px, view_type, sw_col)
    end

    out << "</g>"
    {
      svg: out.join("\n"),
      empty: false,
      scale: sc,
      umin: umin, umax: umax, vmin: vmin, vmax: vmax,
      x0: off_x, y0: off_y,
      x1: off_x + span_u * sc, y1: off_y + span_v * sc,
      to_px: to_px,
      proj_fn: proj_fn
    }
  end

  # Ve ky hieu NET DUT CHIEU MO CANH chuan quy uoc NB Tu Bep (V51.3):
  # - :left    (Mo trai, ban le trai) -> Mui ten "<" huong SANG TRAI (p_tr -> mid_l -> p_br)
  # - :right   (Mo phai, ban le phai) -> Mui ten ">" huong SANG PHAI (p_tl -> mid_r -> p_bl)
  # - :lift_up (Canh lat, ban le tren)-> Mui ten "^" huong LEN TREN (p_bl -> mid_t -> p_br)
  # - :drawer  (Ngan keo)             -> Dau "X" 2 duong cheo net dut (p_bl<->p_tr & p_tl<->p_br)
  def render_door_swings_svg(doors, proj_fn, to_px, view_type, col = "#1d4ed8")
    out = [%(<g class="door-swing-overlays" fill="none" stroke="#{col}" stroke-linecap="round" stroke-linejoin="round">)]
    lerp = ->(a, b, t) { [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t] }
    pt_s = ->(p) { "#{format('%.1f', p[0])},#{format('%.1f', p[1])}" }

    doors.each do |d|
      quad = d[:quad]
      next unless quad && quad.size == 4
      # Chieu 4 goc [BL, BR, TR, TL] sang pixel 2D
      q = quad.map do |px, py, pz|
        u, v, _ = proj_fn.call(px, py, pz)
        to_px.call(u, v)
      end
      bl, br, tr, tl = q[0], q[1], q[2], q[3]
      w_px = Math.hypot(br[0] - bl[0], br[1] - bl[1])
      h_px = Math.hypot(tl[0] - bl[0], tl[1] - bl[1])
      # Bo qua canh bi chieu nghieng gan thanh 1 duong thang (VD canh nhanh vuong goc o goc L tren mat dung)
      next if w_px < 10.0 || h_px < 10.0

      # Thut le nhe 3% vao trong vien canh cho gon dep, khong de len net khung canh
      p_bl = lerp.call(lerp.call(bl, br, 0.03), lerp.call(tl, tr, 0.03), 0.03)
      p_br = lerp.call(lerp.call(bl, br, 0.97), lerp.call(tl, tr, 0.97), 0.03)
      p_tr = lerp.call(lerp.call(bl, br, 0.97), lerp.call(tl, tr, 0.97), 0.97)
      p_tl = lerp.call(lerp.call(bl, br, 0.03), lerp.call(tl, tr, 0.97), 0.97)

      sw_w = (view_type == :iso) ? "0.95" : "1.2"
      dash = (view_type == :iso) ? "5 3.5" : "6 3.5"

      case d[:swing]
      when :left
        # Mo trai (ban le trai) -> mui ten huong SANG TRAI (<): dinh nhon tai mep trai (mid_l)
        mid_l = lerp.call(p_bl, p_tl, 0.5)
        out << %(<polyline data-door="#{xml_esc(d[:name])}" data-swing="left" points="#{pt_s.call(p_tr)} #{pt_s.call(mid_l)} #{pt_s.call(p_br)}" stroke-width="#{sw_w}" stroke-dasharray="#{dash}"/>)
      when :right
        # Mo phai (ban le phai) -> mui ten huong SANG PHAI (>): dinh nhon tai mep phai (mid_r)
        mid_r = lerp.call(p_br, p_tr, 0.5)
        out << %(<polyline data-door="#{xml_esc(d[:name])}" data-swing="right" points="#{pt_s.call(p_tl)} #{pt_s.call(mid_r)} #{pt_s.call(p_bl)}" stroke-width="#{sw_w}" stroke-dasharray="#{dash}"/>)
      when :lift_up
        # Canh lat (ban le tren) -> mui ten huong LEN TREN (^): dinh nhon tai mep tren (mid_t)
        mid_t = lerp.call(p_tl, p_tr, 0.5)
        out << %(<polyline data-door="#{xml_esc(d[:name])}" data-swing="lift_up" points="#{pt_s.call(p_bl)} #{pt_s.call(mid_t)} #{pt_s.call(p_br)}" stroke-width="#{sw_w}" stroke-dasharray="#{dash}"/>)
      when :drawer
        # Ngan keo -> Dau X (2 duong cheo net dut)
        out << %(<line data-door="#{xml_esc(d[:name])}" data-swing="drawer" x1="#{format('%.1f', p_bl[0])}" y1="#{format('%.1f', p_bl[1])}" x2="#{format('%.1f', p_tr[0])}" y2="#{format('%.1f', p_tr[1])}" stroke-width="#{sw_w}" stroke-dasharray="#{dash}"/>)
        out << %(<line data-door="#{xml_esc(d[:name])}" data-swing="drawer" x1="#{format('%.1f', p_tl[0])}" y1="#{format('%.1f', p_tl[1])}" x2="#{format('%.1f', p_br[0])}" y2="#{format('%.1f', p_br[1])}" stroke-width="#{sw_w}" stroke-dasharray="#{dash}"/>)
      end
    end

    out << "</g>"
    out.join("\n")
  end

  # ==============================================================================
  # 2b. CHE DO CHUP ANH CAMERA TRUC TIEP TU SKETCHUP (PARALLEL PROJECTION SNAPSHOT)
  # ==============================================================================

  def sketchup_snapshot_available?
    model = Sketchup.active_model
    return false unless model && model.respond_to?(:active_view) && model.active_view
    view = model.active_view
    view.respond_to?(:write_image) && defined?(Sketchup::Camera) && view.respond_to?(:camera)
  rescue
    false
  end

  def capture_sketchup_view_png(inst, view_type, opts = {})
    return nil unless sketchup_snapshot_available? && inst && inst.valid?
    model = Sketchup.active_model
    view  = model.active_view
    orig_cam = view.camera
    saved_cam = Sketchup::Camera.new(orig_cam.eye, orig_cam.target, orig_cam.up, orig_cam.perspective?, orig_cam.fov)
    saved_cam.height = orig_cam.height if !orig_cam.perspective? && orig_cam.respond_to?(:height)

    hidden_others = []
    hidden_children = []
    ro = model.rendering_options
    orig_bg = ro["BackgroundColor"] rescue nil
    orig_sky = ro["DrawHorizon"] rescue nil
    orig_gnd = ro["DrawGround"] rescue nil

    begin
      # 1. Tam an cac doi tuong khac de chup sach rieng khoang tu nay
      model.active_entities.each do |ent|
        next if ent == inst || !ent.valid?
        if ent.respond_to?(:visible?) && ent.visible?
          ent.visible = false
          hidden_others << ent
        end
      end

      # 2. Loc chi tiet theo tung goc chieu (VD an Hoi_Trai khi chup Mat cat B-B)
      exclude_re = opts[:exclude_re]
      include_re = opts[:include_re]
      if exclude_re || include_re
        inst.definition.entities.grep(Sketchup::Group).each do |g|
          next unless g.valid? && g.visible?
          hide_it = false
          hide_it = true if exclude_re && (g.name.to_s =~ exclude_re)
          hide_it = true if include_re && !(g.name.to_s =~ include_re)
          if hide_it
            g.visible = false
            hidden_children << g
          end
        end
      end

      # 3. Nen trang ky thuat
      ro["BackgroundColor"] = Sketchup::Color.new(255, 255, 255) rescue nil
      ro["DrawHorizon"] = false rescue nil
      ro["DrawGround"]  = false rescue nil

      # 4. Dat Camera truc giao chinh xac theo he toa do thuc cua tu
      bb = inst.bounds
      ctr = bb.center
      dist = [bb.width, bb.height, bb.depth].max * 3.0 + 40.0
      tr = inst.transformation
      ax = tr.xaxis.normalize
      ay = tr.yaxis.normalize
      az = tr.zaxis.normalize

      eye_vec, up_vec = case view_type
                        when :front
                          [Geom::Vector3d.new(-ay.x, -ay.y, -ay.z), az]
                        when :section_right, :gable_right
                          [Geom::Vector3d.new(-ax.x, -ax.y, -ax.z), az]
                        when :gable_left
                          [ax, az]
                        when :gable_back, :back
                          [Geom::Vector3d.new(-ay.x, -ay.y, -ay.z), az]
                        when :top
                          [az, ay]
                        when :bottom
                          [Geom::Vector3d.new(-az.x, -az.y, -az.z), ay]
                        when :iso
                          v = Geom::Vector3d.new(-0.52 * ax.x - 0.76 * ay.x + 0.39 * az.x,
                                                 -0.52 * ax.y - 0.76 * ay.y + 0.39 * az.y,
                                                 -0.52 * ax.z - 0.76 * ay.z + 0.39 * az.z).normalize
                          [v, az]
                        else
                          [Geom::Vector3d.new(-ay.x, -ay.y, -ay.z), az]
                        end

      eye = Geom::Point3d.new(ctr.x + eye_vec.x * dist, ctr.y + eye_vec.y * dist, ctr.z + eye_vec.z * dist)
      cam = Sketchup::Camera.new(eye, ctr, up_vec, false)
      view.camera = cam
      view.zoom(inst)
      view.refresh

      w_img = (opts[:width] || 760).to_i
      h_img = (opts[:height] || 520).to_i
      tmp_file = File.join(Dir.tmpdir, "nb_snap_#{Process.pid}_#{Time.now.to_i}_#{rand(9999)}.png")
      ok = view.write_image(filename: tmp_file, width: w_img, height: h_img, antialias: true, transparent: false)
      if ok && File.exist?(tmp_file)
        b64 = Base64.strict_encode64(File.binread(tmp_file))
        File.delete(tmp_file) rescue nil
        return "data:image/png;base64,#{b64}"
      end
      nil
    rescue => e
      puts "[NB CAD 2D] Snapshot fallback to vector_3d (#{view_type}): #{e.message}"
      nil
    ensure
      hidden_children.each { |g| g.visible = true if g.valid? }
      hidden_others.each   { |e| e.visible = true if e.valid? }
      ro["BackgroundColor"] = orig_bg if orig_bg rescue nil
      ro["DrawHorizon"] = orig_sky unless orig_sky.nil? rescue nil
      ro["DrawGround"]  = orig_gnd unless orig_gnd.nil? rescue nil
      view.camera = saved_cam rescue nil
      view.refresh rescue nil
    end
  end

  # ==============================================================================
  # 3. TRICH XUAT DU LIEU KY THUAT & BOM CHUAN TU MO HINH SKETCHUP
  # ==============================================================================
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

    legs = []
    if he_tu != 2 && cao_chan > 0.5
      lui_pc = cfg["q02_lui_pchan"].to_f
      loai_pc = cfg["q01_loai_pchan"].to_i
      day_pc = [cfg["q03_day_pchan"].to_f, 5.0].max
      day_pc_eff = (is_kinh && (loai_pc == 1 || loai_pc == 4)) ? 19.0 : day_pc
      ly_f, ly_b = respond_to?(:compute_leg_y_positions) ? compute_leg_y_positions(cfg, y0_thung, saupb, lui_pc, day_pc_eff) : [y0_thung + lui_pc + day_pc_eff + 8.0, [saupb - 84.0, y0_thung + 60.0].max]
      lx_l, lx_r = respond_to?(:compute_leg_x_positions) ? compute_leg_x_positions(cfg, rong) : [20.0, rong - 106.0]
      raw_legs = [
        ["Chan_Truoc_Trai", lx_l, ly_f, 0.0],
        ["Chan_Truoc_Phai", lx_r, ly_f, 180.0],
        ["Chan_Sau_Trai",   lx_l, ly_b, 0.0],
        ["Chan_Sau_Phai",   lx_r, ly_b, 180.0]
      ]
      if rong >= 1000.0
        raw_legs << ["Chan_Giua_Truoc", rong / 2.0 - 52.0, ly_f, 0.0]
        raw_legs << ["Chan_Giua_Sau",   rong / 2.0 - 52.0, ly_b, 0.0]
      end
      filtered = notch_regs.empty? ? raw_legs : filter_legs_for_notches(raw_legs, cao_chan, ly_f + 56.0, notch_regs)
      legs = filtered.map { |_ln, lx, ly, _lr| [lx + 43.0, ly + 26.0] }
    end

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

    if (is_kinh || (is_go_cn && cfg["w05_bien_dang"].to_s == "glass_wood")) && cfg["n45_kinh_son_vien"].to_i == 1
      sv_w   = [cfg["n46_rong_son_vien"].to_f, 5.0].max
      sv_hex = respond_to?(:normalize_hex) ? normalize_hex(cfg["c10_mau_son_vien"], "#1C1F24") : (cfg["c10_mau_son_vien"] || "#1C1F24")
      door_mat_label = "#{door_mat_label} • Kính sơn viền #{fmt_mm(sv_w)}mm (#{sv_hex})"
    end

    vl_thung = cfg["m15_vl_thung"].to_i
    vl_thung = 1 unless [1, 2, 3].include?(vl_thung)
    fb_thung = (vl_thung == 2) ? "#D4DCE4" : (vl_thung == 3 ? "#D7C3AA" : "#F2F0EB")
    mau_thung = respond_to?(:normalize_hex) ? normalize_hex(cfg["c09_mau_thung_tu"], fb_thung) : (cfg["c09_mau_thung_tu"] || fb_thung)
    hinge_spec = respond_to?(:resolve_hinge_brand_spec) ? resolve_hinge_brand_spec(cfg) : {
      id: 1, brand: "Blum", series: "CLIP top BLUMOTION 110°", code: "71B3550", plate_code: "173L6100",
      cup_depth: 13.0, cup_k: 21.5, pattern_label: "45 / 9.5"
    }

    rim_k = [cfg["n22_vien_kinh"].to_f, 0.0].max
    tru20_in = [cfg["n25_tru_kinh_20"].to_f, 0.0].max
    tru20_auto = (rim_k >= 5.0) ? (2.0 * ([rim_k - 3.0, 2.0].max + 1.0)) : (2.0 * ([rim_k * 0.45, 1.0].max + (rim_k - [rim_k * 0.45, 1.0].max) * 0.35))
    tru_kinh = is_ck53 ? (2.0 * rim_k) : (tru20_in > 0.01 ? tru20_in : tru20_auto)

    # Trich xuat hinh hoc 3D THAT tu ComponentInstance trong SketchUp
    geom_local = extract_cabinet_3d_geometry(inst, cfg, world: false)

    spec = {
      index: idx,
      inst: inst,
      geom_local: geom_local,
      name: (cfg["a01_ten_module"].to_s.strip.empty? ? "Module_#{idx}" : cfg["a01_ten_module"].to_s.strip),
      cfg: cfg,
      he_tu: he_tu,
      he_tu_label: ({ 1 => "Tủ dưới", 2 => "Tủ treo", 3 => "Tủ đứng" }[he_tu] || "Tủ bếp"),
      loai_mod: loai_mod,
      loai_mod_label: ({ 1 => "Tiêu chuẩn", 2 => "Góc dưới", 3 => "Góc treo", 4 => "Thiết bị", 5 => "Tủ rượu" }[loai_mod] || "Tiêu chuẩn"),
      rong: rong, saupb: saupb, cao: cao,
      cao_chan: cao_chan, day_van: day_van, ket_cau: ket_cau,
      ket_cau_label: KET_CAU_LABELS[ket_cau] || "KC #{ket_cau}",
      vl_thung: vl_thung, mau_thung: mau_thung, hinge_spec: hinge_spec,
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

  # ---------------- 4. TINH TOAN BOC VAN, BOC CANH, KINH & PHU KIEN (BOM) ----------------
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

    vl_t   = s[:vl_thung].to_i
    mau_t  = s[:mau_thung].to_s
    carc_mat = case vl_t
               when 2 then "Inox 304 vân caro (#{mau_t}) #{fmt_mm(dv)}mm"
               when 3 then "Ván thùng gỗ vân (#{mau_t}) #{fmt_mm(dv)}mm"
               else        (mau_t.empty? || mau_t == "#F2F0EB") ? "Ván thùng #{fmt_mm(dv)}mm" : "Ván thùng #{fmt_mm(dv)}mm (#{mau_t})"
               end
    hau_mat_for = lambda do |thk_h|
      case vl_t
      when 2 then "Hậu Inox 304 vân caro (#{mau_t}) #{fmt_mm(thk_h)}mm"
      when 3 then "Ván hậu gỗ vân (#{mau_t}) #{fmt_mm(thk_h)}mm"
      else        "Ván hậu #{fmt_mm(thk_h)}mm"
      end
    end

    panels << { part: "Hồi trái",  w: sh, h: h_hoi, t: dv, qty: 1, mat: carc_mat, note: s[:holes].any? { |h| h["vt"] == "hoi_trai" } ? "Có khoét/khấu CNC" : (vl_t == 2 ? "Inox 304 gấp hộp" : "Dán 1 cạnh trước") }
    panels << { part: "Hồi phải",  w: sh, h: h_hoi, t: dv, qty: 1, mat: carc_mat, note: s[:holes].any? { |h| h["vt"] == "hoi_phai" } ? "Có khoét/khấu CNC" : (vl_t == 2 ? "Inox 304 gấp hộp" : "Dán 1 cạnh trước") }

    if s[:bo_day_t] == 0
      w_day = dtrum ? rw : (rw - 2.0 * dv)
      d_day = (kc == 7) ? st : sh
      panels << { part: "Đáy tủ", w: w_day, h: d_day, t: dv, qty: 1, mat: carc_mat, note: dtrum ? "Đáy trùm" : "Đáy lọt lòng" }
    elsif s[:bo_day_t] == 1 || s[:bo_day_t] == 2
      cnt_xd = (s[:bo_day_t] == 2) ? 2 : 1
      panels << { part: "Xà đáy tủ treo", w: rw - 2.0 * dv, h: [cfg["m10_cao_xa_day"].to_f, 20.0].max, t: dv, qty: cnt_xd, mat: carc_mat, note: "Bỏ đáy hút mùi/giá bát" }
    end

    if s[:nockin]
      w_noc = dtrum ? rw : (rw - 2.0 * dv)
      panels << { part: "Nóc tủ", w: w_noc, h: s[:noc_ly], t: dv, qty: 1, mat: carc_mat, note: (kc == 7) ? "Trùm kín Hậu (KC 7)" : "Nóc kín" }
    elsif s[:so_xa] > 0
      panels << { part: "Xà giằng trên", w: rw - 2.0 * dv, h: s[:rong_xa], t: dv, qty: s[:so_xa], mat: carc_mat, note: (s[:huong_xa] == 2) ? "Xoay đứng" : "Nằm ngang" }
    end

    if kc == 6
      panels << { part: "Hậu chèn giữa (9mm)", w: rw - 2.0 * dv, h: [ct - 2.0 * dv - 160.0, 100.0].max, t: 9.0, qty: 1, mat: hau_mat_for.call(9.0), note: "Chèn giữa 2 xà sau" }
      panels << { part: "Xà hậu trên/dưới", w: rw - 2.0 * dv, h: 80.0, t: dv, qty: 2, mat: carc_mat, note: "KC 6" }
    else
      t_hau = [2, 5, 7].include?(kc) ? dv : 9.0
      w_hau = [2, 5, 7].include?(kc) ? rw : (rw - 2.0 * dv + ([1, 4].include?(kc) ? 14.0 : 0.0))
      h_hau = (kc == 7) ? (ct - 2.0 * dv) : ([2, 5].include?(kc) ? ct : (ct - 2.0 * dv + ([1, 4].include?(kc) ? 14.0 : 0.0)))
      panels << { part: "Hậu tủ", w: w_hau, h: h_hau, t: t_hau, qty: 1, mat: hau_mat_for.call(t_hau), note: s[:ket_cau_label] }
    end

    dot_ly = [st - 20.0 - dv - (kc == 3 ? 15.0 : 0.0), 80.0].max
    if s[:is_piston2]
      panels << { part: "Đợt ngăn giữa (Lật đôi 2T)", w: rw - 2.0 * dv, h: dot_ly + 10.0, t: dv, qty: 1, mat: carc_mat, note: "Bắt đế bản lề tầng dưới" }
    elsif s[:nk1_partial]
      panels << { part: "Đợt ngăn trên NK đơn", w: rw - 2.0 * dv, h: dot_ly + 8.0, t: dv, qty: 1, mat: carc_mat, note: "Ngăn khoang trên ngăn kéo" }
      if s[:so_dot] > 0
        panels << { part: "Đợt khoang trên", w: rw - 2.0 * dv, h: dot_ly, t: dv, qty: s[:so_dot], mat: carc_mat, note: "Chia tầng khoang trên" }
      end
    elsif s[:so_dot] > 0 && s[:nk_cnt] == 0 && !s[:has_pk]
      panels << { part: "Đợt ngang di động", w: rw - 2.0 * dv, h: dot_ly, t: dv, qty: s[:so_dot], mat: carc_mat, note: vl_t == 2 ? "Inox 304 vân caro" : "Dán 1 cạnh trước" }
    end

    if s[:nk_cnt] >= 1 && !s[:has_pk]
      chw_nk = respond_to?(:resolve_custom_hw_for_cabinet) ? resolve_custom_hw_for_cabinet(cfg) : nil
      dspec  = respond_to?(:resolve_drawer_slide_spec) ? resolve_drawer_slide_spec(cfg, st, dv, chw_nk) : nil
      fam    = dspec ? dspec[:family] : :ball
      w_lot  = [rw - 2.0 * dv, 80.0].max
      d_nk   = dspec ? dspec[:d_box] : [st - 60.0 - dv, 120.0].max
      dv_nk  = dspec ? dspec[:box_thk] : dv
      db_nk  = dspec ? dspec[:bot_thk] : 9.0
      s[:nk_heights].each_with_index do |ht, idx|
        bh = (s[:nk_cnt] == 1 && ht > 360.0) ? [[ht * 0.36, 160.0].max, 220.0].min : (ht > 180.0 ? 140.0 : [ht - 35.0, 45.0].max)
        case fam
        when :legrabox
          lg_p = respond_to?(:resolve_legrabox_profile) ? resolve_legrabox_profile(cfg, bh) : { code: "M", side_h: 90.5, back_h: 63.0 }
          panels << { part: "Đáy hộp NK#{idx + 1} (Ray hộp LEGRABOX #{fmt_mm(db_nk)}mm · Khấu đáy 38×8)", w: [w_lot - 35.0, 60.0].max, h: [d_nk, 80.0].max, t: db_nk, qty: 1, mat: "Ván #{fmt_mm(db_nk)}mm", note: "Blum LEGRABOX #{lg_p[:code]}: Đáy 16mm LW−35 × NL−10 • Khấu đáy 38×8mm × 2 bên" }
          panels << { part: "Thành sau NK#{idx + 1} (Ray hộp LEGRABOX #{lg_p[:code]} · #{fmt_mm(dv_nk)}mm)", w: [w_lot - 38.0, 50.0].max, h: lg_p[:back_h], t: dv_nk, qty: 1, mat: "Ván #{fmt_mm(dv_nk)}mm", note: "Blum LEGRABOX #{lg_p[:code]}: Hậu 16mm LW−38 × #{fmt_mm(lg_p[:back_h])}mm" }
        when :tandembox
          panels << { part: "Đáy hộp NK#{idx + 1} (Ray hộp TANDEMBOX #{fmt_mm(db_nk)}mm)", w: [w_lot - 75.0, 60.0].max, h: [d_nk, 80.0].max, t: db_nk, qty: 1, mat: "Ván #{fmt_mm(db_nk)}mm", note: "Blum TANDEMBOX Antaro: Đáy 16mm LW−75 × NL−24" }
          panels << { part: "Thành sau NK#{idx + 1} (Ray hộp TANDEMBOX)", w: [w_lot - 87.0, 50.0].max, h: [bh - db_nk, 40.0].max, t: dv_nk, qty: 1, mat: "Ván #{fmt_mm(dv_nk)}mm", note: "Blum TANDEMBOX Antaro: Hậu 16mm LW−87" }
        when :hafele_slim
          panels << { part: "Đáy hộp NK#{idx + 1} (Ray hộp Matrix Slim #{fmt_mm(db_nk)}mm)", w: [w_lot - 31.0, 60.0].max, h: [d_nk, 80.0].max, t: db_nk, qty: 1, mat: "Ván #{fmt_mm(db_nk)}mm", note: "Häfele Matrix Box Slim A30: Đáy LW−31 × NL−10" }
          panels << { part: "Thành sau NK#{idx + 1} (Ray hộp Matrix Slim)", w: [w_lot - 42.0, 50.0].max, h: [bh - db_nk, 40.0].max, t: dv_nk, qty: 1, mat: "Ván #{fmt_mm(dv_nk)}mm", note: "Häfele Matrix Box Slim: Hậu LW−42" }
        when :tandem, :movento, :hafele_um
          gap_s   = dspec[:side_gap]
          w_nk_in = [w_lot - 2.0 * gap_s, 80.0].max
          skw     = [w_nk_in - 2.0 * dv_nk, 40.0].max
          deduct  = fmt_mm(2.0 * (gap_s + dv_nk))
          nw_lbl  = fmt_mm(dspec[:back_notch_w])
          nh_lbl  = fmt_mm(dspec[:back_notch_h])
          sys_tag = (fam == :movento) ? "Blum MOVENTO" : (fam == :tandem ? "Blum TANDEM" : "Häfele Matrix UM")
          panels << { part: "Thành hộp NK#{idx + 1} (Trái/Phải)", w: d_nk, h: bh, t: dv_nk, qty: 2, mat: "Ván #{fmt_mm(dv_nk)}mm", note: "#{sys_tag}: SKL=NL−10 • Phủ xuống 13mm dưới đáy" }
          panels << { part: "Thành hộp NK#{idx + 1} (Trước/Sau)", w: skw, h: bh, t: dv_nk, qty: 2, mat: "Ván #{fmt_mm(dv_nk)}mm", note: "SKW=LW−#{deduct} • Hậu #{fmt_mm(dv_nk)}mm phủ xuống 13mm • Khấu #{nw_lbl}×#{nh_lbl} + Ø6×10 (cách khấu 11mm)" }
          panels << { part: "Đáy hộp NK#{idx + 1} (#{fmt_mm(db_nk)}mm)", w: skw, h: [d_nk - 2.0 * dv_nk, 40.0].max, t: db_nk, qty: 1, mat: "Ván #{fmt_mm(db_nk)}mm", note: "Đáy #{fmt_mm(db_nk)}mm thụt lên 13mm chứa ray & khóa #{dspec[:lock_code]}" }
        else
          gap_s   = dspec ? dspec[:side_gap] : 12.7
          w_nk_in = [w_lot - 2.0 * gap_s, 80.0].max
          panels << { part: "Thành hộp NK#{idx + 1} (Trái/Phải)", w: d_nk, h: bh, t: dv_nk, qty: 2, mat: "Ván thùng #{fmt_mm(dv_nk)}mm", note: "Ray bi 3 tầng (Khe #{fmt_mm(gap_s)}mm/bên)" }
          panels << { part: "Thành hộp NK#{idx + 1} (Trước/Sau)", w: [w_nk_in - 2.0 * dv_nk, 40.0].max, h: bh, t: dv_nk, qty: 2, mat: "Ván thùng #{fmt_mm(dv_nk)}mm", note: "Hộp ngăn kéo" }
          panels << { part: "Đáy hộp NK#{idx + 1} (#{fmt_mm(db_nk)}mm)", w: [w_nk_in - 2.0 * dv_nk, 40.0].max, h: [d_nk - 2.0 * dv_nk, 40.0].max, t: db_nk, qty: 1, mat: "Ván đáy #{fmt_mm(db_nk)}mm", note: "Đáy ngăn kéo" }
        end
      end
    end

    s[:notch_regs].each_with_index do |reg, ridx|
      next unless reg[:infill]
      nw = [reg[:x1] - reg[:x0], 20.0].max
      nd = [reg[:y1] - reg[:y0], 20.0].max
      nh = [reg[:z1] - reg[:z0], 20.0].max
      panels << { part: "Ván bịt hốc khấu ##{ridx + 1}", w: nw, h: nh, t: dv, qty: 1, mat: carc_mat, note: "Sâu #{fmt_mm(nd)}mm (#{reg[:vpos]})" }
    end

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

    # Uu tien doc chinh xac danh sach canh that tu 3D SketchUp neu la module dac biet
    real_doors = s[:geom_local] ? s[:geom_local][:doors] : []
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
    elsif s[:loai_canh] > 0 && real_doors.any?
      real_doors.each do |rd|
        sw_lbl = { left: "Mở trái", right: "Mở phải", lift_up: "Lật lên", drawer: "Ngăn kéo" }[rd[:swing]] || ""
        add_door_bom.call(rd[:name].tr("_", " "), rd[:w_mm], rd[:h_mm], 1, sw_lbl)
      end
    elsif s[:loai_canh] > 0
      add_door_bom.call("Hệ cánh #{s[:loai_mod_label]}", s[:w_don], s[:h_canh], (s[:loai_mod] == 2 || s[:loai_mod] == 3) ? 2 : 1, "Theo kích thước module")
    end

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
      op_z0  = (cfg["t04_op_phu_chan"].to_i == 1) ? 0.0 : s[:cao_chan]
      h_op_b = (cfg["t13_op_cao"].to_f >= 30.0) ? cfg["t13_op_cao"].to_f : [s[:cao] - op_z0, 30.0].max
      moldings << { part: "Ốp hồi ngoài", w: s[:saupb], h: h_op_b, qty: (op_hoi == 3 ? 2 : 1), mat: op_mat }
    end

    hspec = s[:hinge_spec] || { brand: "Blum", series: "CLIP top BLUMOTION 110°", code: "71B3550", plate_code: "173L6100", cup_depth: 13.0, pattern_label: "45 / 9.5" }
    bl_per_door = (s[:h_canh] < 900.0) ? 2 : (s[:h_canh] < 1500.0 ? 3 : 4)
    if s[:has_l] || s[:has_r]
      cnt_d = (s[:has_l] ? 1 : 0) + (s[:has_r] ? 1 : 0)
      cup_lbl = (s[:is_go] || s[:is_ck53]) ? "Ø35×#{fmt_mm(hspec[:cup_depth])} • Vít #{hspec[:pattern_label]}" : "Ø15 khung 20×20"
      hardware << { item: "Bản lề giảm chấn #{hspec[:brand]} #{hspec[:series]} (#{hspec[:code]} + Đế #{hspec[:plate_code]} • Chén #{cup_lbl})", qty: cnt_d * bl_per_door, unit: "Chiếc", note: "#{bl_per_door}/cánh • Đế 37/32mm" }
    end
    if s[:is_piston2]
      bl_top = (s[:w_don] >= 900.0) ? 3 : 2
      hardware << { item: "Piston thủy lực cánh lật (2 tầng độc lập)", qty: 4, unit: "Chiếc", note: "2 cặp trên/dưới • Định vị lỗ CNC" }
      hardware << { item: "Bản lề bật nóc/đợt #{hspec[:brand]} #{hspec[:code]} (Lật đôi 2T)", qty: bl_top * 2, unit: "Chiếc", note: "#{bl_top}/tầng • Vít #{hspec[:pattern_label]}" }
    elsif s[:is_hf]
      bl_top = (s[:w_don] >= 900.0) ? 3 : 2
      hardware << { item: "Bộ tay nâng Blum Aventos HF (Gập đôi)", qty: 1, unit: "Bộ", note: "Kèm 2 bản lề giữa • Định vị lỗ CNC" }
      hardware << { item: "Bản lề bật nóc #{hspec[:brand]} #{hspec[:code]} (HF)", qty: bl_top, unit: "Chiếc", note: "Đế #{hspec[:plate_code]} 37/32mm" }
    elsif s[:has_lift]
      bl_top = (s[:w_don] >= 900.0) ? 3 : 2
      hardware << { item: "Bộ tay nâng #{TAY_NANG_LABELS[s[:tn_type]] || 'Blum'} (Lật đơn)", qty: 1, unit: "Bộ", note: "Định vị lỗ CNC 2 hồi" }
      hardware << { item: "Bản lề bật nóc #{hspec[:brand]} #{hspec[:code]} (Lật đơn)", qty: bl_top, unit: "Chiếc", note: "Đế #{hspec[:plate_code]} • Vít #{hspec[:pattern_label]}" } if [2, 5, 6].include?(s[:tn_type])
    end
    if s[:nk_cnt] >= 1 && !s[:has_pk]
      chw_nk = respond_to?(:resolve_custom_hw_for_cabinet) ? resolve_custom_hw_for_cabinet(cfg) : nil
      dspec  = respond_to?(:resolve_drawer_slide_spec) ? resolve_drawer_slide_spec(cfg, st, dv, chw_nk) : nil
      fam    = dspec ? dspec[:family] : :ball
      w_lot  = [rw - 2.0 * dv, 80.0].max
      ray_nm = dspec ? dspec[:slide_label] : "Bộ ray trượt giảm chấn"
      ray_ln = dspec ? fmt_mm(dspec[:slide_len]) : fmt_mm([st - 60.0 - dv, 300.0].max)
      rc_tag = (dspec && !dspec[:runner_code].to_s.empty?) ? " [#{dspec[:runner_code]}]" : ""
      ld_tag = (dspec && !dspec[:load_kg].to_s.empty?) ? " • Tải #{dspec[:load_kg]}" : ""
      n_h    = (dspec && dspec[:holes].is_a?(Array)) ? dspec[:holes].size : 0
      z_tag  = dspec ? " • Tim lỗ Z=#{fmt_mm(dspec[:rail_z_screw])}mm (min #{fmt_mm(dspec[:rail_z_min])})" : ""
      hardware << { item: "#{ray_nm}#{rc_tag} (L=#{ray_ln}mm)", qty: s[:nk_cnt], unit: "Bộ", note: (s[:nk_cnt] == 1 ? "Ngăn kéo mở đơn#{ld_tag}#{z_tag} • #{n_h} lỗ CNC" : "#{s[:nk_cnt]} tầng#{ld_tag}#{z_tag} • CNC 32mm") }

      if dspec && dspec[:is_blum]
        tp_code  = dspec[:tipon_code] || "T60L7540"
        tp_sync  = [w_lot - (w_lot >= 314.0 ? 267.0 : 241.0), 60.0].max
        case fam
        when :tandem
          hardware << { item: "Khóa ray đáy hộp Blum TANDEM T51.1700.04 (Trái + Phải)", qty: s[:nk_cnt], unit: "Cặp", note: "Bắt dưới đáy 16mm thụt 13mm • Chỉnh cao +3mm" }
          hardware << { item: "Bas chỉnh mặt cánh ngăn kéo Blum 295.1000", qty: s[:nk_cnt], unit: "Cặp", note: "Chỉnh khe mặt cánh 2D (±2mm)" }
          if dspec[:stab_mode] == 1 && w_lot >= 360.0
            shaft_c = [w_lot - 254.0, 80.0].max
            st_cd   = dspec[:stab_code] || "ZST.600TV"
            hardware << { item: "Thanh ổn định ngang đáy hộp Blum #{st_cd} (Trục cắt #{fmt_mm(shaft_c)}mm)", qty: s[:nk_cnt], unit: "Bộ", note: "Bắt dưới đáy hộp • Công thức TANDEM: LW−254mm" }
          end
          if dspec[:tipon_on]
            hardware << { item: "Bộ nhấn mở TIP-ON BLUMOTION #{tp_code} + Thanh đồng bộ T60.1125W (#{fmt_mm(tp_sync)}mm)", qty: s[:nk_cnt], unit: "Bộ", note: "Lắp dưới đáy hộp • Cắt thanh LW−267mm" }
          end
        when :movento
          hardware << { item: "Khóa ray đáy hộp 4D Blum MOVENTO T51.7601 + Chỉnh sâu 298.7601", qty: s[:nk_cnt], unit: "Cặp", note: "Bắt dưới đáy 16mm thụt 13mm • Chỉnh 4D (Cao/Ngang/Nghiêng/Sâu)" }
          hardware << { item: "Bas chỉnh mặt cánh ngăn kéo Blum 295.1000", qty: s[:nk_cnt], unit: "Cặp", note: "Chỉnh khe mặt cánh 2D (±2mm)" }
          use_stab = (dspec[:stab_mode] == 1) || (dspec[:stab_mode] == 0 && w_lot >= 560.0)
          if use_stab && w_lot >= 360.0
            shaft_c = [w_lot - 315.0, 80.0].max
            st_cd   = dspec[:stab_code] || "ZS7M600MU"
            hardware << { item: "Thanh ổn định ngang đáy hộp Blum MOVENTO #{st_cd} (Trục cắt #{fmt_mm(shaft_c)}mm)", qty: s[:nk_cnt], unit: "Bộ", note: "Khuyên dùng tủ ≥600mm • Cắt trục LW−315mm" }
          end
          if dspec[:tipon_on]
            hardware << { item: "Bộ nhấn mở TIP-ON BLUMOTION MOVENTO #{tp_code} + Thanh đồng bộ T60.1125W (#{fmt_mm(tp_sync)}mm)", qty: s[:nk_cnt], unit: "Bộ", note: "Lắp dưới đáy hộp • Cắt thanh LW−267mm" }
          end
        when :legrabox
          lg_p = respond_to?(:resolve_legrabox_profile) ? resolve_legrabox_profile(cfg, 140.0) : { code: "K", side_h: 128.5, back_h: 101.0 }
          hardware << { item: "Thành thép siêu mảnh Blum LEGRABOX 12.8mm (770#{lg_p[:code]}#{ray_ln}2S • Orion Grey)", qty: s[:nk_cnt], unit: "Cặp", note: "Cao #{fmt_mm(lg_p[:side_h])}mm • Đáy 16mm khấu 38×8mm • Z=#{fmt_mm(dspec[:rail_z_screw])}mm (min 38)" }
          hardware << { item: "Bas bắt mặt cánh Blum ZF7#{lg_p[:code]}70E2 (ZSF.35A2) + Bas hậu gỗ ZB7#{lg_p[:code]}000S", qty: s[:nk_cnt], unit: "Bộ", note: "Khoan mặt cánh 14+FA (Ø10×12) • Bắt hậu 16mm LW−38" }
          if dspec[:tipon_on]
            hardware << { item: "Bộ nhấn mở TIP-ON BLUMOTION LEGRABOX #{tp_code} + Thanh đồng bộ T60.1125W (#{fmt_mm(tp_sync)}mm)", qty: s[:nk_cnt], unit: "Bộ", note: "Lắp dưới đáy hộp LEGRABOX • Cắt thanh LW−267mm" }
          end
        when :tandembox
          hardware << { item: "Thành kim loại Blum TANDEMBOX Antaro + Bas cánh ZSF.35A2 + Bas hậu Z30B", qty: s[:nk_cnt], unit: "Bộ", note: "Đáy 16mm LW−75×NL−24 • Hậu 16mm LW−87 • Z=#{fmt_mm(dspec[:rail_z_screw])}mm (min 33)" }
        end
      end
    end
    if s[:has_pk]
      chw_pk = respond_to?(:resolve_custom_hw_for_cabinet) ? resolve_custom_hw_for_cabinet(cfg) : nil
      ten_u  = cfg["n37_pk_ten"].to_s.strip
      kt_u   = cfg["n38_pk_kt"].to_s.strip
      if !ten_u.empty?
        n_holes = (chw_pk && chw_pk["holes"].is_a?(Array)) ? chw_pk["holes"].size : 0
        note_u  = [kt_u.empty? ? nil : "KT #{kt_u}", (n_holes > 0 ? "#{n_holes} lỗ CNC" : "Định vị lỗ CNC")].compact.join(" • ")
        hardware << { item: "#{PK_HANG_LABELS[s[:pk_hang]] || 'Tự chọn'} — #{ten_u}", qty: 1, unit: "Bộ", note: note_u }
      elsif chw_pk
        hardware << { item: "#{chw_pk['brand']} — #{chw_pk['name']} (Tự thiết lập)", qty: 1, unit: "Bộ", note: "#{chw_pk['tiers']} tầng • #{(chw_pk['holes'] || []).size} lỗ CNC" }
      else
        hardware << { item: "#{PK_HANG_LABELS[s[:pk_hang]] || 'Eurogold'} — #{PK_LOAI_LABELS[s[:pk_loai]] || 'Phụ kiện khoang'}", qty: 1, unit: "Bộ", note: (kt_u.empty? ? "Định vị lỗ CNC" : "KT #{kt_u} • CNC") }
      end
    end
    if s[:legs].any?
      l_in  = cfg["m12_chan_lui_truoc"].to_f
      l_bk  = cfg["m13_chan_cach_tuong"].to_f
      l_sd  = cfg.key?("m14_chan_lui_ben") ? [cfg["m14_chan_lui_ben"].to_f, 0.0].max : 20.0
      l_note = "4 lỗ vít Ø3mm/chân • Thu 2 bên #{fmt_mm(l_sd)}mm/bên"
      l_note += " • Thu trước #{fmt_mm(l_in)}" if l_in > 0.1
      l_note += " • Cách tường #{fmt_mm(l_bk)}" if l_bk >= 0.0
      hardware << { item: "Chân nhựa tăng chỉnh H=#{fmt_mm(s[:cao_chan])}mm", qty: s[:legs].size, unit: "Chiếc", note: l_note }
    end
    if s[:he_tu] == 2 && cfg["u30_treo_kieu"].to_i > 0
      hardware << { item: (cfg["u30_treo_kieu"].to_i == 1 ? "Bas treo tủ âm 3D + Thanh ray" : "Ke treo / Bắt nở tường"), qty: 2, unit: "Chiếc", note: "Trái & Phải" }
    end
    c_cnt = ((s[:conn_cache]["left"] ? 4 : 0) + (s[:conn_cache]["right"] ? 4 : 0))
    hardware << { item: "Ốc liên kết thùng Ø5.5mm", qty: c_cnt, unit: "Bộ", note: "Khoan CNC 2 hồi" } if c_cnt > 0

    { panels: panels, doors: doors, moldings: moldings, hardware: hardware }
  end

  # ==============================================================================
  # 5. KICH THUOC DO & KHUNG TEN 4 MAU CHUAN CAD 2D NB
  # ==============================================================================
  def svg_dim_h(x1, x2, y, label, tick = 5.0, col = "#dc2626", font_sz = 9.5)
    return "" if (x2 - x1).abs < 2.0
    mx = (x1 + x2) * 0.5
    bw = [label.to_s.length * font_sz * 0.62 + 8.0, 32.0].max
    <<~SVG
      <g class="dim-h">
        <line x1="#{format('%.1f', x1)}" y1="#{format('%.1f', y)}" x2="#{format('%.1f', x2)}" y2="#{format('%.1f', y)}" stroke="#{col}" stroke-width="0.9"/>
        <line x1="#{format('%.1f', x1 - tick * 0.7)}" y1="#{format('%.1f', y + tick * 0.7)}" x2="#{format('%.1f', x1 + tick * 0.7)}" y2="#{format('%.1f', y - tick * 0.7)}" stroke="#{col}" stroke-width="1.3"/>
        <line x1="#{format('%.1f', x2 - tick * 0.7)}" y1="#{format('%.1f', y + tick * 0.7)}" x2="#{format('%.1f', x2 + tick * 0.7)}" y2="#{format('%.1f', y - tick * 0.7)}" stroke="#{col}" stroke-width="1.3"/>
        <rect x="#{format('%.1f', mx - bw * 0.5)}" y="#{format('%.1f', y - font_sz - 2)}" width="#{format('%.1f', bw)}" height="#{format('%.1f', font_sz + 2)}" fill="#ffffff" fill-opacity="0.90"/>
        <text x="#{format('%.1f', mx)}" y="#{format('%.1f', y - 3)}" text-anchor="middle" font-size="#{font_sz}" font-weight="700" fill="#{col}">#{xml_esc(label)}</text>
      </g>
    SVG
  end

  def svg_dim_v(x, y1, y2, label, tick = 5.0, col = "#dc2626", font_sz = 9.5)
    return "" if (y2 - y1).abs < 2.0
    my = (y1 + y2) * 0.5
    bw = [label.to_s.length * font_sz * 0.62 + 8.0, 32.0].max
    <<~SVG
      <g class="dim-v">
        <line x1="#{format('%.1f', x)}" y1="#{format('%.1f', y1)}" x2="#{format('%.1f', x)}" y2="#{format('%.1f', y2)}" stroke="#{col}" stroke-width="0.9"/>
        <line x1="#{format('%.1f', x - tick * 0.7)}" y1="#{format('%.1f', y1 + tick * 0.7)}" x2="#{format('%.1f', x + tick * 0.7)}" y2="#{format('%.1f', y1 - tick * 0.7)}" stroke="#{col}" stroke-width="1.3"/>
        <line x1="#{format('%.1f', x - tick * 0.7)}" y1="#{format('%.1f', y2 + tick * 0.7)}" x2="#{format('%.1f', x + tick * 0.7)}" y2="#{format('%.1f', y2 - tick * 0.7)}" stroke="#{col}" stroke-width="1.3"/>
        <g transform="translate(#{format('%.1f', x - 4)},#{format('%.1f', my)}) rotate(-90)">
          <rect x="#{format('%.1f', -bw * 0.5)}" y="#{-font_sz}" width="#{format('%.1f', bw)}" height="#{font_sz + 2}" fill="#ffffff" fill-opacity="0.90"/>
          <text x="0" y="-2" text-anchor="middle" font-size="#{font_sz}" font-weight="700" fill="#{col}">#{xml_esc(label)}</text>
        </g>
      </g>
    SVG
  end

  def svg_dim_ext_h(x1, x2, y, ext_from_y, label, col = "#0f172a", font_sz = 9.0, tick = 4.2)
    return "" if (x2 - x1).abs < 2.0
    dir = (y >= ext_from_y) ? 1.0 : -1.0
    ey1 = ext_from_y + dir * 2.5
    ey2 = y + dir * 4.5
    <<~SVG
      <g class="dim-ext-h">
        <line x1="#{format('%.1f', x1)}" y1="#{format('%.1f', ey1)}" x2="#{format('%.1f', x1)}" y2="#{format('%.1f', ey2)}" stroke="#64748b" stroke-width="0.65"/>
        <line x1="#{format('%.1f', x2)}" y1="#{format('%.1f', ey1)}" x2="#{format('%.1f', x2)}" y2="#{format('%.1f', ey2)}" stroke="#64748b" stroke-width="0.65"/>
        #{svg_dim_h(x1, x2, y, label, tick, col, font_sz)}
      </g>
    SVG
  end

  def svg_dim_ext_v(x, y1, y2, ext_from_x, label, col = "#0f172a", font_sz = 9.0, tick = 4.2)
    return "" if (y2 - y1).abs < 2.0
    dir = (x >= ext_from_x) ? 1.0 : -1.0
    ex1 = ext_from_x + dir * 2.5
    ex2 = x + dir * 4.5
    <<~SVG
      <g class="dim-ext-v">
        <line x1="#{format('%.1f', ex1)}" y1="#{format('%.1f', y1)}" x2="#{format('%.1f', ex2)}" y2="#{format('%.1f', y1)}" stroke="#64748b" stroke-width="0.65"/>
        <line x1="#{format('%.1f', ex1)}" y1="#{format('%.1f', y2)}" x2="#{format('%.1f', ex2)}" y2="#{format('%.1f', y2)}" stroke="#64748b" stroke-width="0.65"/>
        #{svg_dim_v(x, y1, y2, label, tick, col, font_sz)}
      </g>
    SVG
  end

  def svg_dim_chain_h(segments, y, ext_from_y, col = "#0f172a", font_sz = 8.6, tick = 3.8)
    out = []
    segments.each do |x1, x2, lbl|
      next if (x2 - x1).abs < 3.0
      out << svg_dim_ext_h(x1, x2, y, ext_from_y, lbl, col, font_sz, tick)
    end
    out.join("\n")
  end

  def svg_dim_chain_v(segments, x, ext_from_x, col = "#0f172a", font_sz = 8.2, tick = 3.6)
    out = []
    segments.each do |y1, y2, lbl|
      next if (y2 - y1).abs < 3.0
      out << svg_dim_ext_v(x, y1, y2, ext_from_x, lbl, col, font_sz, tick)
    end
    out.join("\n")
  end

  def svg_leader_note(x_dot, y_dot, x_txt, y_txt, label, align = "start", col = "#0f172a", font_sz = 7.6)
    tx_pad = (align == "end") ? -3.0 : 3.0
    <<~SVG
      <g class="leader-note">
        <circle cx="#{format('%.1f', x_dot)}" cy="#{format('%.1f', y_dot)}" r="2.0" fill="#{col}"/>
        <polyline points="#{format('%.1f', x_dot)},#{format('%.1f', y_dot)} #{format('%.1f', x_txt)},#{format('%.1f', y_txt)}" fill="none" stroke="#475569" stroke-width="0.75"/>
        <text x="#{format('%.1f', x_txt + tx_pad)}" y="#{format('%.1f', y_txt + 2.5)}" text-anchor="#{align}" font-size="#{font_sz}" font-weight="600" fill="#{col}">#{xml_esc(label)}</text>
      </g>
    SVG
  end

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
        <text x="#{w - m - tb_w + 8}" y="#{m + 305}" font-size="8" font-weight="700" fill="#64748b">GHI CHÚ KỸ THUẬT</text>
        <text x="#{w - m - tb_w + 8}" y="#{m + 324}" font-size="8.5" fill="#334155">• Chiếu trực tiếp 3D SketchUp</text>
        <text x="#{w - m - tb_w + 8}" y="#{m + 340}" font-size="8.5" fill="#1d4ed8">• Nét đứt xanh: Chiều mở cánh</text>
        <text x="#{w - m - tb_w + 8}" y="#{m + 356}" font-size="8.5" fill="#334155">• Đế bản lề: 37 / 32mm</text>
        <text x="#{w - m - tb_w + 8}" y="#{m + 372}" font-size="8.5" fill="#334155">• Đơn vị kích thước: mm</text>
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
        <text x="#{w * 0.5}" y="#{h - m - 10}" text-anchor="middle" font-size="8.5" fill="#475569">Chiếu trực tiếp 3D SketchUp • Nét đứt: Chiều mở cánh • NB Tủ Bếp Pro V#{VERSION}</text>
        <text x="#{w - m - 12}" y="#{h - m - 10}" text-anchor="end" font-size="9" fill="#334155">KTS: #{xml_esc(des)} • #{date_str}</text>
      SVG
    else
      tb_h = (style == "workshop_spec") ? 86.0 : 62.0
      cx, cy, cw, ch = m + 8, m + 8, (w - 2 * m - 16), (h - 2 * m - tb_h - 12)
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
                     <text x="#{m + 10}" y="#{tb_y + 74}" font-size="8" fill="#64748b">NB Tủ Bếp Pro V#{VERSION} — CAD 2D NB</text>
                     <text x="#{c1 + 10}" y="#{tb_y + 18}" font-size="8" font-weight="700" fill="#64748b">GHI CHÚ CHIẾU 3D &amp; SẢN XUẤT CNC</text>
                     <text x="#{c1 + 10}" y="#{tb_y + 34}" font-size="8.3" fill="#0f172a">• Giữ nguyên 100% kết cấu thùng &amp; cánh SketchUp</text>
                     <text x="#{c1 + 10}" y="#{tb_y + 49}" font-size="8.3" fill="#1d4ed8">• Nét đứt xanh (&gt; &lt; ^ v): Chiều mở từng cánh</text>
                     <text x="#{c1 + 10}" y="#{tb_y + 64}" font-size="8.3" fill="#0f172a">• Đế bản lề 37/32mm • Chân nhựa 4×Ø3mm</text>
                     <text x="#{c1 + 10}" y="#{tb_y + 78}" font-size="8.3" fill="#0f172a">• Liên kết hồi 4×Ø5.5mm • Đơn vị: mm</text>
                     <text x="#{c2 + 10}" y="#{tb_y + 18}" font-size="8" font-weight="700" fill="#64748b">NỘI DUNG BẢN VẼ</text>
                     <text x="#{c2 + 10}" y="#{tb_y + 39}" font-size="11.2" font-weight="800" fill="#1e3a8a">#{xml_esc(sheet_title[0, 38])}</text>
                     <text x="#{c2 + 10}" y="#{tb_y + 58}" font-size="8.6" fill="#334155">#{xml_esc(sheet_sub[0, 46])}</text>
                     <text x="#{c2 + 10}" y="#{tb_y + 76}" font-size="8" fill="#64748b">Khổ giấy: #{xml_esc(opts['paper'])} Ngang • Chiếu thực từ 3D</text>
                     <text x="#{c3 + 10}" y="#{tb_y + 22}" font-size="8.5" fill="#334155">Thiết kế: <tspan font-weight="700" fill="#0f172a">#{xml_esc(des)}</tspan></text>
                     <text x="#{c3 + 10}" y="#{tb_y + 44}" font-size="8.5" fill="#334155">Ngày xuất: <tspan font-weight="700">#{date_str}</tspan></text>
                     <text x="#{c3 + 10}" y="#{tb_y + 66}" font-size="8.5" fill="#334155">Kiểm duyệt: <tspan font-weight="700">____________</tspan></text>
                     <text x="#{c4 + (w - m - c4) * 0.5}" y="#{tb_y + 24}" text-anchor="middle" font-size="8.5" font-weight="700" fill="#64748b">KÝ HIỆU BẢN VẼ</text>
                     <text x="#{c4 + (w - m - c4) * 0.5}" y="#{tb_y + 49}" text-anchor="middle" font-size="13.5" font-weight="800" fill="#dc2626">#{xml_esc(code)}</text>
                     <text x="#{c4 + (w - m - c4) * 0.5}" y="#{tb_y + 73}" text-anchor="middle" font-size="11" font-weight="800" fill="#0f172a">TỜ #{sheet_no} / #{total_sheets}</text>
                   COLS
                 else
                   c1 = m + tb_w * 0.23
                   c2 = m + tb_w * 0.56
                   c3 = m + tb_w * 0.78
                   <<~COLS
                     <line x1="#{c1}" y1="#{tb_y}" x2="#{c1}" y2="#{h - m}" stroke="#334155" stroke-width="0.9"/>
                     <line x1="#{c2}" y1="#{tb_y}" x2="#{c2}" y2="#{h - m}" stroke="#334155" stroke-width="0.9"/>
                     <line x1="#{c3}" y1="#{tb_y}" x2="#{c3}" y2="#{h - m}" stroke="#334155" stroke-width="0.9"/>
                     <text x="#{m + 12}" y="#{tb_y + 15}" font-size="7.2" font-weight="700" fill="#64748b">ĐƠN VỊ THIẾT KẾ</text>
                     <text x="#{m + 12}" y="#{tb_y + 33}" font-size="11.0" font-weight="800" fill="#0f172a">#{xml_esc(comp[0, 28])}</text>
                     <text x="#{m + 12}" y="#{tb_y + 50}" font-size="8.0" fill="#64748b">Tỷ lệ: Auto • #{xml_esc(code)} • Tr. #{sheet_no}/#{total_sheets}</text>
                     <text x="#{c1 + 12}" y="#{tb_y + 15}" font-size="7.2" font-weight="700" fill="#64748b">CHỦ ĐẦU TƯ &amp; HẠNG MỤC</text>
                     <text x="#{c1 + 12}" y="#{tb_y + 33}" font-size="10.2" font-weight="800" fill="#0f172a">#{xml_esc(cust[0, 36])}</text>
                     <text x="#{c1 + 12}" y="#{tb_y + 50}" font-size="8.2" fill="#334155">#{xml_esc(sheet_sub[0, 56])}</text>
                     <text x="#{c2 + 12}" y="#{tb_y + 15}" font-size="7.2" font-weight="700" fill="#64748b">PHỤ TRÁCH</text>
                     <text x="#{c2 + 12}" y="#{tb_y + 33}" font-size="8.8" font-weight="700" fill="#0f172a">TK: #{xml_esc(des[0, 26])}</text>
                     <text x="#{c2 + 12}" y="#{tb_y + 50}" font-size="8.0" fill="#475569">Sales: Phòng Kinh Doanh</text>
                     <text x="#{c3 + 12}" y="#{tb_y + 15}" font-size="7.2" font-weight="700" fill="#64748b">ĐỊA CHỈ &amp; NGÀY XUẤT</text>
                     <text x="#{c3 + 12}" y="#{tb_y + 33}" font-size="8.6" font-weight="700" fill="#0f172a">#{xml_esc(proj[0, 28])}</text>
                     <text x="#{c3 + 12}" y="#{tb_y + 50}" font-size="8.2" fill="#475569">#{date_str}</text>
                   COLS
                 end
      frame_svg = <<~SVG
        <rect x="#{m}" y="#{m}" width="#{tb_w}" height="#{h - 2*m}" fill="#ffffff" stroke="#0f172a" stroke-width="#{style == 'workshop_spec' ? '2.0' : '1.4'}"/>
        <rect x="#{m}" y="#{tb_y}" width="#{tb_w}" height="#{tb_h}" fill="#{style == 'workshop_spec' ? '#f8fafc' : '#ffffff'}" stroke="#0f172a" stroke-width="#{style == 'workshop_spec' ? '1.4' : '1.0'}"/>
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

  # ==============================================================================
  # 6A. HELPER GOP HINH HOC 3D TOAN HE TU BEP (DUNG CHO MAT BANG & MAT DUNG)
  # ==============================================================================
  def collect_combined_kitchen_geometry(specs)
    unique_pos = specs.map { |s| [s[:world_x].round, s[:world_y].round] }.uniq
    use_world = (unique_pos.size > 1 || specs.size == 1)

    combined_faces = []
    combined_edges = []
    combined_doors = []
    cab_boxes = []

    cur_xb = 0.0; cur_xw = 0.0
    specs.each do |s|
      g_world = if use_world && s[:inst] && s[:inst].valid?
                  extract_cabinet_3d_geometry(s[:inst], s[:cfg], world: true)
                else
                  ox = (s[:he_tu] == 2) ? cur_xw : cur_xb
                  oz = (s[:he_tu] == 2) ? 1450.0 : 0.0
                  if s[:he_tu] == 2
                    cur_xw += s[:rong] + 20.0
                  else
                    cur_xb += s[:rong] + 20.0
                  end
                  extract_cabinet_3d_geometry(s[:inst], s[:cfg], world: false, offset_mm: [ox, 0.0, oz])
                end
      combined_faces.concat(g_world[:faces])
      combined_edges.concat(g_world[:edges])
      combined_doors.concat(g_world[:doors])
      cab_boxes << { spec: s, bbox: g_world[:bbox] } if g_world[:bbox]
    end
    [{ faces: combined_faces, edges: combined_edges, doors: combined_doors }, cab_boxes]
  end

  # ==============================================================================
  # 6B. LOAI 2 - TO 1: MAT BANG TU BEP (DUOI & DUNG) — CHIEU TRUC TIEP +Z
  # ==============================================================================
  def render_tech_plan_sheet(specs, opts, sheet_no, total_sheets)
    title = "MẶT BẰNG TỦ BẾP (DƯỚI & ĐỨNG)"
    sub   = "Tủ bếp 2D — #{title}"
    combined, cab_boxes = collect_combined_kitchen_geometry(specs)
    shaded = (opts["show_shaded"] != false)

    wrap_cad_sheet(opts, sheet_no, total_sheets, title, sub, lambda do |cx, cy, cw, ch|
      out = []
      # Tieu de lon gon gang o goc tren trai theo phong cach CAD 2D NB
      out << %(<text x="#{cx + 12}" y="#{cy + 20}" font-size="13.5" font-weight="800" fill="#0f172a">#{xml_esc(title)}</text>)
      out << %(<text x="#{cx + 12}" y="#{cy + 34}" font-size="8.0" fill="#64748b">Chiếu trực giao từ đỉnh (+Z) mô hình SketchUp 3D • #{specs.size} module • Đơn vị: mm</text>)
      out << %(<line x1="#{cx + 12}" y1="#{cy + 41}" x2="#{cx + 220}" y2="#{cy + 41}" stroke="#0f172a" stroke-width="1.2"/>)

      res_plan = project_geometry_to_svg(combined, :top, cx, cy + 50.0, cw, ch - 68.0,
                                         pad_l: 60, pad_r: 72, pad_t: 64, pad_b: 38,
                                         shaded: shaded, show_door_swing: false)
      unless res_plan[:empty]
        out << res_plan[:svg]
        tot_w = res_plan[:umax] - res_plan[:umin]
        tot_d = res_plan[:vmax] - res_plan[:vmin]

        # Kich thuoc tong chieu rong ben tren cung (mau den 45° tick)
        out << svg_dim_ext_h(res_plan[:x0], res_plan[:x1], res_plan[:y0] - 42.0, res_plan[:y0], fmt_mm(tot_w), "#0f172a", 9.6, 4.5)
        # Kich thuoc sau tong ben phai
        out << svg_dim_ext_v(res_plan[:x1] + 28.0, res_plan[:y0], res_plan[:y1], res_plan[:x1], fmt_mm(tot_d), "#0f172a", 9.2, 4.4)

        # Sap xep box de tao chuoi dim tung khoang khong bi chong lap
        base_boxes = cab_boxes.select { |cb| cb[:spec][:he_tu] != 2 }.sort_by { |cb| cb[:bbox][:x0] }
        dim_boxes = base_boxes.any? ? base_boxes : cab_boxes.sort_by { |cb| cb[:bbox][:x0] }

        segs = dim_boxes.map do |cb|
          bb = cb[:bbox]
          p_tl = res_plan[:to_px].call(bb[:x0], -bb[:y1])
          p_br = res_plan[:to_px].call(bb[:x1], -bb[:y0])
          [p_tl[0], p_br[0], fmt_mm(bb[:x1] - bb[:x0])]
        end
        out << svg_dim_chain_h(segs, res_plan[:y0] - 20.0, res_plan[:y0], "#0f172a", 8.6, 3.8)

        # Nhan ten module can giua tung khoang
        cab_boxes.each do |cb|
          bb = cb[:bbox]; s = cb[:spec]
          p_tl = res_plan[:to_px].call(bb[:x0], -bb[:y1])
          p_br = res_plan[:to_px].call(bb[:x1], -bb[:y0])
          mx = (p_tl[0] + p_br[0]) * 0.5
          my = (p_tl[1] + p_br[1]) * 0.5
          lbl = s[:name].to_s[0, 14]
          lw = [lbl.length * 4.8 + 10.0, 42.0].max
          out << %(<rect x="#{format('%.1f', mx - lw * 0.5)}" y="#{format('%.1f', my - 8)}" width="#{format('%.1f', lw)}" height="16" rx="2" fill="#ffffff" fill-opacity="0.88" stroke="#cbd5e1" stroke-width="0.6"/>)
          out << %(<text x="#{format('%.1f', mx)}" y="#{format('%.1f', my + 3)}" text-anchor="middle" font-size="8.0" font-weight="700" fill="#{s[:he_tu] == 2 ? '#1d4ed8' : '#0f172a'}">#{xml_esc(lbl)}</text>)
        end
      end

      out.join("\n")
    end)
  end

  # ==============================================================================
  # 6C. LOAI 2 - TO 2: MAT DUNG TU BEP (CO CANH) — CHIEU TRUC TIEP -Y + NET DUT
  # ==============================================================================
  def render_tech_elevation_sheet(specs, opts, sheet_no, total_sheets)
    title = "MẶT ĐỨNG TỦ BẾP (CÓ CÁNH)"
    sub   = "Tủ bếp 2D — #{title}"
    combined, cab_boxes = collect_combined_kitchen_geometry(specs)
    shaded  = (opts["show_shaded"] != false)
    show_sw = (opts["show_door_swing"] != false)

    wrap_cad_sheet(opts, sheet_no, total_sheets, title, sub, lambda do |cx, cy, cw, ch|
      out = []
      out << %(<text x="#{cx + 12}" y="#{cy + 20}" font-size="13.5" font-weight="800" fill="#0f172a">#{xml_esc(title)}</text>)
      out << %(<text x="#{cx + 12}" y="#{cy + 34}" font-size="8.0" fill="#64748b">Chiếu trực giao mặt trước (−Y) từ SketchUp 3D • Giữ nguyên cánh thật &amp; nét đứt chiều mở (&lt; Mở trái · &gt; Mở phải · ^ Lật · X Ngăn kéo) • Đơn vị: mm</text>)
      out << %(<line x1="#{cx + 12}" y1="#{cy + 41}" x2="#{cx + 220}" y2="#{cy + 41}" stroke="#0f172a" stroke-width="1.2"/>)

      res_elev = project_geometry_to_svg(combined, :front, cx, cy + 50.0, cw, ch - 68.0,
                                         pad_l: 78, pad_r: 78, pad_t: 38, pad_b: 76,
                                         shaded: shaded, show_door_swing: show_sw)
      unless res_elev[:empty]
        out << res_elev[:svg]
        tot_w = res_elev[:umax] - res_elev[:umin]
        tot_h = res_elev[:vmax] - res_elev[:vmin]

        # Duong san nha (COS 0.000)
        fl_y = res_elev[:y1]
        out << %(<line x1="#{format('%.1f', res_elev[:x0] - 28)}" y1="#{format('%.1f', fl_y)}" x2="#{format('%.1f', res_elev[:x1] + 28)}" y2="#{format('%.1f', fl_y)}" stroke="#0f172a" stroke-width="1.3"/>)

        # Chuoi dim chieu rong phia duoi (khoang + tong)
        base_boxes = cab_boxes.select { |cb| cb[:spec][:he_tu] != 2 }.sort_by { |cb| cb[:bbox][:x0] }
        dim_boxes = base_boxes.any? ? base_boxes : cab_boxes.sort_by { |cb| cb[:bbox][:x0] }
        segs_h = dim_boxes.map do |cb|
          bb = cb[:bbox]
          p_tl = res_elev[:to_px].call(bb[:x0], bb[:z1])
          p_br = res_elev[:to_px].call(bb[:x1], bb[:z0])
          [p_tl[0], p_br[0], fmt_mm(bb[:x1] - bb[:x0])]
        end
        out << svg_dim_chain_h(segs_h, res_elev[:y1] + 26.0, res_elev[:y1], "#0f172a", 8.6, 3.8)
        out << svg_dim_ext_h(res_elev[:x0], res_elev[:x1], res_elev[:y1] + 48.0, res_elev[:y1], fmt_mm(tot_w), "#0f172a", 9.6, 4.5)

        # Dim chieu cao nhieu tang ben trai & ben phai (Chan / Than-Canh / Phao-Khe / Tong)
        ref_s = specs.find { |s| s[:he_tu] != 2 } || specs[0]
        if ref_s && ref_s[:cao_chan] > 0 && ref_s[:he_tu] != 2
          y_bot  = res_elev[:to_px].call(res_elev[:umin], 0.0)[1]
          y_chan = res_elev[:to_px].call(res_elev[:umin], ref_s[:cao_chan])[1]
          y_top  = res_elev[:to_px].call(res_elev[:umin], ref_s[:cao])[1]
          y_door_top = res_elev[:to_px].call(res_elev[:umin], [ref_s[:cao] - 25.0, ref_s[:cao_chan] + 50.0].max)[1]
          segs_v = [
            [y_chan, y_bot, fmt_mm(ref_s[:cao_chan])],
            [y_door_top, y_chan, fmt_mm([ref_s[:cao] - ref_s[:cao_chan] - 25.0, 0.0].max)]
          ]
          segs_v << [y_top, y_door_top, fmt_mm(25.0)] if (ref_s[:cao] - ref_s[:cao_chan]) > 100.0
          out << svg_dim_chain_v(segs_v, res_elev[:x0] - 24.0, res_elev[:x0], "#0f172a", 8.0, 3.5)
        end
        out << svg_dim_ext_v(res_elev[:x0] - 50.0, res_elev[:y0], res_elev[:y1], res_elev[:x0], fmt_mm(tot_h), "#0f172a", 9.4, 4.4)
        out << svg_dim_ext_v(res_elev[:x1] + 28.0, res_elev[:y0], res_elev[:y1], res_elev[:x1], fmt_mm(tot_h), "#0f172a", 9.2, 4.4)

        # Ky hieu ten module nho gon phia tren moi khoang
        cab_boxes.each do |cb|
          bb = cb[:bbox]; s = cb[:spec]
          p_tl = res_elev[:to_px].call(bb[:x0], bb[:z1])
          p_br = res_elev[:to_px].call(bb[:x1], bb[:z0])
          mx = (p_tl[0] + p_br[0]) * 0.5
          lbl = "##{s[:index]} #{s[:name].to_s[0, 10]}"
          out << %(<text x="#{format('%.1f', mx)}" y="#{format('%.1f', p_tl[1] - 7)}" text-anchor="middle" font-size="7.4" font-weight="700" fill="#475569">#{xml_esc(lbl)}</text>)
        end
      end

      out.join("\n")
    end)
  end

  # ==============================================================================
  # 6D. LOAI 1: BAN KET CAU THUNG TU LAP RAP (SHOP DRAWING 4 O — KHONG CANH)
  # ==============================================================================
  def render_assembly_4quad_sheet(s, opts, sheet_no, total_sheets)
    mod_hdr = "MODULE #{s[:he_tu_label].to_s.upcase}  |  SHOP DRAWING  |  #{fmt_mm(s[:rong])} × #{fmt_mm(s[:sauthung])} × #{fmt_mm(s[:cao])}"
    sub     = "Bản kết cấu thùng tủ lắp ráp (Không cánh) — ##{s[:index]} #{s[:name]} • #{s[:ket_cau_label]}"
    geom_all  = s[:geom_local] || extract_cabinet_3d_geometry(s[:inst], s[:cfg], world: false)
    # Loai 1: AN TOAN BO CANH (Canh_*) de thay ro 100% ket cau thung lap rap!
    geom_carc = filter_geometry(geom_all, exclude_re: /\ACanh_/i)
    geom_carc = geom_all if geom_carc[:faces].empty?
    geom_sec  = filter_geometry(geom_all, exclude_re: /\A(Canh_|Hoi_Trai|Op_Hoi_Trai)/i)
    geom_sec  = geom_carc if geom_sec[:faces].empty?
    shaded    = (opts["show_shaded"] != false)

    wrap_cad_sheet(opts, sheet_no, total_sheets, mod_hdr, sub, lambda do |cx, cy, cw, ch|
      out = []
      # Tieu de kieu Shop Drawing voi duong gach chan mau vang cam (#f59e0b)
      hd_h = 34.0
      out << %(<text x="#{cx + 10}" y="#{cy + 20}" font-size="13.0" font-weight="800" fill="#0f172a">#{xml_esc(mod_hdr)}</text>)
      out << %(<text x="#{cx + cw - 10}" y="#{cy + 20}" text-anchor="end" font-size="8.0" font-weight="600" fill="#64748b">##{s[:index]} #{xml_esc(s[:name])} • KHÔNG CÁNH • ĐƠN VỊ: mm</text>)
      out << %(<line x1="#{cx + 8}" y1="#{cy + 28}" x2="#{cx + cw - 8}" y2="#{cy + 28}" stroke="#f59e0b" stroke-width="2.0"/>)

      by = cy + hd_h
      bh = ch - hd_h
      mid_x = cx + cw * 0.5
      mid_y = by + bh * 0.5
      qw = cw * 0.5
      qh = bh * 0.5

      # Duong chia chu thap net dut mong 4 goc phan tu
      out << %(<line x1="#{format('%.1f', mid_x)}" y1="#{format('%.1f', by + 4)}" x2="#{format('%.1f', mid_x)}" y2="#{format('%.1f', by + bh - 4)}" stroke="#cbd5e1" stroke-width="0.9" stroke-dasharray="5 4"/>)
      out << %(<line x1="#{format('%.1f', cx + 8)}" y1="#{format('%.1f', mid_y)}" x2="#{format('%.1f', cx + cw - 8)}" y2="#{format('%.1f', mid_y)}" stroke="#cbd5e1" stroke-width="0.9" stroke-dasharray="5 4"/>)

      # --- O 1 (TREN TRAI): MAT DUNG (KHONG CANH) ---
      res_a = project_geometry_to_svg(geom_carc, :front, cx, by + 6, qw, qh - 32,
                                      pad_l: 54, pad_r: 36, pad_t: 18, pad_b: 34,
                                      shaded: false, show_door_swing: false)
      unless res_a[:empty]
        out << res_a[:svg]
        out << svg_dim_ext_h(res_a[:x0], res_a[:x1], res_a[:y1] + 20.0, res_a[:y1], fmt_mm(s[:rong]), "#0f172a", 8.8, 4.0)
        out << svg_dim_ext_v(res_a[:x0] - 20.0, res_a[:y0], res_a[:y1], res_a[:x0], fmt_mm(s[:cao]), "#0f172a", 8.8, 4.0)
        sc_a = [(s[:rong] / [res_a[:x1] - res_a[:x0], 1.0].max).round, 1].max
        out << %(<text x="#{format('%.1f', (res_a[:x0] + res_a[:x1]) * 0.5)}" y="#{format('%.1f', by + qh - 14)}" text-anchor="middle" font-size="9.0" font-weight="800" fill="#0f172a">MẶT ĐỨNG</text>)
        out << %(<text x="#{format('%.1f', (res_a[:x0] + res_a[:x1]) * 0.5)}" y="#{format('%.1f', by + qh - 4)}" text-anchor="middle" font-size="7.4" fill="#64748b">TL 1:#{sc_a} (Không cánh)</text>)
      end

      # --- O 2 (TREN PHAI): MAT CAT B-B (AN HOI TRAI & CANH) ---
      res_b = project_geometry_to_svg(geom_sec, :section_right, mid_x, by + 6, qw, qh - 32,
                                      pad_l: 54, pad_r: 96, pad_t: 18, pad_b: 34,
                                      shaded: false, show_door_swing: false)
      unless res_b[:empty]
        out << res_b[:svg]
        out << svg_dim_ext_h(res_b[:x0], res_b[:x1], res_b[:y1] + 20.0, res_b[:y1], fmt_mm(s[:sauthung]), "#0f172a", 8.8, 4.0)
        out << svg_dim_ext_v(res_b[:x0] - 20.0, res_b[:y0], res_b[:y1], res_b[:x0], fmt_mm(s[:cao]), "#0f172a", 8.8, 4.0)
        # Leader callouts gon gang ben phai Mat cat B-B
        lx = res_b[:x1] + 18.0
        out << svg_leader_note(res_b[:x0] + 6.0, res_b[:y0] + 26.0, lx, res_b[:y0] + 20.0, "Hậu #{fmt_mm(s[:d_hau] || 18)}", "start", "#0f172a", 7.4)
        out << svg_leader_note(res_b[:x1] - 10.0, res_b[:y0] + 12.0, lx, res_b[:y0] + 44.0, "Xà 74×18 (khuất)", "start", "#0f172a", 7.4)
        if s[:hien_bl] && opts["show_cnc"]
          out << svg_leader_note(res_b[:x1] - 14.0, res_b[:y0] + (res_b[:y1] - res_b[:y0]) * 0.48, lx, res_b[:y0] + (res_b[:y1] - res_b[:y0]) * 0.48, "BL Ø3 (19/32)", "start", "#0f172a", 7.4)
        end
        y_day_dot = res_b[:to_px].call(s[:y0_thung] + s[:sauthung] * 0.5, s[:cao_chan] + 9.0)[1]
        out << svg_leader_note(res_b[:x1] - 12.0, y_day_dot, lx, y_day_dot + 8.0, "Đáy #{fmt_mm(s[:d_van] || 18)}", "start", "#0f172a", 7.4)

        sc_b = [(s[:sauthung] / [res_b[:x1] - res_b[:x0], 1.0].max).round, 1].max
        out << %(<text x="#{format('%.1f', (res_b[:x0] + res_b[:x1]) * 0.5)}" y="#{format('%.1f', by + qh - 14)}" text-anchor="middle" font-size="9.0" font-weight="800" fill="#0f172a">MẶT CẮT B–B</text>)
        out << %(<text x="#{format('%.1f', (res_b[:x0] + res_b[:x1]) * 0.5)}" y="#{format('%.1f', by + qh - 4)}" text-anchor="middle" font-size="7.4" fill="#64748b">TL 1:#{sc_b} (Ẩn hồi trái &amp; cánh)</text>)
      end

      # --- O 3 (DUOI TRAI): PHOI CANH 3D (THUNG TU KHONG CANH) ---
      res_c = project_geometry_to_svg(geom_carc, :iso, cx, mid_y + 8, qw, qh - 34,
                                      pad_l: 48, pad_r: 44, pad_t: 14, pad_b: 14,
                                      shaded: shaded, show_door_swing: false)
      unless res_c[:empty]
        out << res_c[:svg]
        out << %(<text x="#{format('%.1f', cx + 16)}" y="#{format('%.1f', mid_y + 26)}" font-size="7.4" font-weight="700" fill="#475569">H = #{fmt_mm(s[:cao])}</text>)
        out << %(<text x="#{format('%.1f', cx + qw - 18)}" y="#{format('%.1f', mid_y + 26)}" text-anchor="end" font-size="7.4" font-weight="700" fill="#475569">W = #{fmt_mm(s[:rong])} • D = #{fmt_mm(s[:sauthung])}</text>)
        out << %(<text x="#{format('%.1f', cx + 16)}" y="#{format('%.1f', mid_y + qh - 24)}" font-size="7.4" font-weight="600" fill="#64748b">Chân = #{fmt_mm(s[:cao_chan])}mm</text>) if s[:cao_chan] > 0 && s[:he_tu] != 2
      end
      out << %(<text x="#{format('%.1f', cx + qw * 0.5)}" y="#{format('%.1f', by + bh - 14)}" text-anchor="middle" font-size="9.0" font-weight="800" fill="#0f172a">PHỐI CẢNH</text>)
      out << %(<text x="#{format('%.1f', cx + qw * 0.5)}" y="#{format('%.1f', by + bh - 4)}" text-anchor="middle" font-size="7.4" fill="#64748b">NTS (Thùng tủ lắp ráp)</text>)

      # --- O 4 (DUOI PHAI): MAT DAY & CHI TIET DE CHAN (4xØ3mm) ---
      geom_bot = filter_geometry(geom_carc, include_re: /\A(Day_|Chan_|Phao_Chan|Vach_Bit|Xa_Day)/i)
      geom_bot = geom_carc if geom_bot[:faces].empty?
      bot_w = qw - 122.0
      res_d = project_geometry_to_svg(geom_bot, :bottom, mid_x, mid_y + 8, bot_w, qh - 36,
                                      pad_l: 48, pad_r: 20, pad_t: 22, pad_b: 28,
                                      shaded: false, show_door_swing: false)
      unless res_d[:empty]
        out << res_d[:svg]
        out << svg_dim_ext_h(res_d[:x0], res_d[:x1], res_d[:y0] - 11.0, res_d[:y0], fmt_mm(res_d[:umax] - res_d[:umin]), "#0f172a", 8.0, 3.6)
        out << svg_dim_ext_v(res_d[:x0] - 18.0, res_d[:y0], res_d[:y1], res_d[:x0], fmt_mm(res_d[:vmax] - res_d[:vmin]), "#0f172a", 8.0, 3.6)

        # Ve 4 cham do Ø3mm tren moi chan nhua thuc te
        if s[:legs].any?
          s[:legs].each do |leg|
            if leg.is_a?(Array)
              lx_mm, ly_mm = leg[0], leg[1]
            elsif leg.is_a?(Hash)
              lx_mm = leg[:x] || leg["x"]
              ly_mm = leg[:y] || leg["y"]
            else
              next
            end
            next unless lx_mm && ly_mm
            lp = res_d[:to_px].call(lx_mm.to_f, -ly_mm.to_f)
            [[-3.0, -3.0], [3.0, -3.0], [-3.0, 3.0], [3.0, 3.0]].each do |dx, dy|
              out << %(<circle cx="#{format('%.1f', lp[0] + dx)}" cy="#{format('%.1f', lp[1] + dy)}" r="1.4" fill="#dc2626"/>)
            end
          end
          cx_d = (res_d[:x0] + res_d[:x1]) * 0.5
          cy_d = (res_d[:y0] + res_d[:y1]) * 0.5
          out << %(<text x="#{format('%.1f', cx_d)}" y="#{format('%.1f', cy_d + 2)}" text-anchor="middle" font-size="7.2" font-weight="700" fill="#dc2626">#{s[:legs].size} chân × (4×Ø3 • bước 42.4×42.4mm)</text>)
        end
        sc_d = [((res_d[:umax] - res_d[:umin]) / [res_d[:x1] - res_d[:x0], 1.0].max).round, 1].max
        out << %(<text x="#{format('%.1f', (res_d[:x0] + res_d[:x1]) * 0.5)}" y="#{format('%.1f', by + bh - 14)}" text-anchor="middle" font-size="9.0" font-weight="800" fill="#0f172a">MẶT ĐÁY</text>)
        out << %(<text x="#{format('%.1f', (res_d[:x0] + res_d[:x1]) * 0.5)}" y="#{format('%.1f', by + bh - 4)}" text-anchor="middle" font-size="7.4" fill="#64748b">TL 1:#{sc_d}</text>)
      end

      # Vong Zoom CT DE CHAN ben phai O 4
      zx = mid_x + qw - 60.0
      zy = mid_y + qh * 0.44
      if s[:legs].any?
        out << %(<circle cx="#{format('%.1f', zx)}" cy="#{format('%.1f', zy)}" r="36" fill="#f8fafc" stroke="#334155" stroke-width="1.2" stroke-dasharray="4 2"/>)
        out << %(<rect x="#{format('%.1f', zx - 21)}" y="#{format('%.1f', zy - 21)}" width="42" height="42" rx="4" fill="#ffffff" stroke="#0f172a" stroke-width="1.0"/>)
        out << %(<circle cx="#{format('%.1f', zx)}" cy="#{format('%.1f', zy)}" r="10" fill="none" stroke="#64748b" stroke-width="0.9"/>)
        [[-13, -13], [13, -13], [-13, 13], [13, 13]].each do |dx, dy|
          out << %(<circle cx="#{format('%.1f', zx + dx)}" cy="#{format('%.1f', zy + dy)}" r="2.8" fill="#dc2626"/>)
        end
        out << %(<text x="#{format('%.1f', zx)}" y="#{format('%.1f', zy + 48)}" text-anchor="middle" font-size="8.0" font-weight="800" fill="#0f172a">CT ĐẾ CHÂN</text>)
        out << %(<text x="#{format('%.1f', zx)}" y="#{format('%.1f', zy + 59)}" text-anchor="middle" font-size="7.2" fill="#dc2626">4×Ø3mm • #{s[:legs].size} chân</text>)
      else
        out << %(<text x="#{format('%.1f', zx)}" y="#{format('%.1f', zy)}" text-anchor="middle" font-size="8.4" font-weight="800" fill="#1d4ed8">TỦ TREO</text>)
        out << %(<text x="#{format('%.1f', zx)}" y="#{format('%.1f', zy + 12)}" text-anchor="middle" font-size="7.4" fill="#64748b">(Không chân nhựa)</text>)
      end

      out.join("\n")
    end)
  end

  # ==============================================================================
  # 6. TO 1: MAT BANG & MAT DUNG TONG THE — CHIEU TRUC TIEP TU 3D SKETCHUP
  # ==============================================================================
  def render_overview_sheet(specs, opts, sheet_no, total_sheets)
    mode_lbl = (opts["capture_mode"].to_s == "sketchup_snapshot" && sketchup_snapshot_available?) ? "Chụp Camera SketchUp" : "Chiếu thực 3D→2D SketchUp"
    wrap_cad_sheet(opts, sheet_no, total_sheets, "MẶT BẰNG & MẶT ĐỨNG TỔNG THỂ HỆ BẾP", "#{specs.size} khoang tủ • #{mode_lbl} • Nét đứt chiều mở cánh", lambda do |cx, cy, cw, ch|
      plan_h = ch * 0.36
      elev_y = cy + plan_h + 14
      elev_h = ch - plan_h - 14

      out = []
      out << %(<rect x="#{cx}" y="#{cy}" width="#{cw}" height="#{plan_h}" fill="#ffffff" stroke="#cbd5e1" stroke-width="1"/>)
      out << %(<text x="#{cx + 10}" y="#{cy + 16}" font-size="10.2" font-weight="800" fill="#0f172a">1. MẶT BẰNG BỐ TRÍ HỆ TỦ (CHIẾU TỪ ĐỈNH +Z SKETCHUP)</text>)
      out << %(<rect x="#{cx}" y="#{elev_y}" width="#{cw}" height="#{elev_h}" fill="#ffffff" stroke="#cbd5e1" stroke-width="1"/>)
      out << %(<text x="#{cx + 10}" y="#{elev_y + 16}" font-size="10.2" font-weight="800" fill="#0f172a">2. MẶT ĐỨNG TỔNG THỂ HỆ TỦ (CHIẾU MẶT TRƯỚC −Y + NÉT ĐỨT CHIỀU MỞ CÁNH)</text>)

      # Gom hinh hoc 3D THAT cua tat ca cac tu vao chung 1 he toa do tong
      unique_pos = specs.map { |s| [s[:world_x].round, s[:world_y].round] }.uniq
      use_world = (unique_pos.size > 1 || specs.size == 1)

      combined_faces = []
      combined_edges = []
      combined_doors = []
      cab_boxes = []

      cur_xb = 0.0; cur_xw = 0.0
      specs.each do |s|
        g_world = if use_world && s[:inst] && s[:inst].valid?
                    extract_cabinet_3d_geometry(s[:inst], s[:cfg], world: true)
                  else
                    ox = (s[:he_tu] == 2) ? cur_xw : cur_xb
                    oz = (s[:he_tu] == 2) ? 1450.0 : 0.0
                    if s[:he_tu] == 2
                      cur_xw += s[:rong] + 20.0
                    else
                      cur_xb += s[:rong] + 20.0
                    end
                    extract_cabinet_3d_geometry(s[:inst], s[:cfg], world: false, offset_mm: [ox, 0.0, oz])
                  end
        combined_faces.concat(g_world[:faces])
        combined_edges.concat(g_world[:edges])
        combined_doors.concat(g_world[:doors])
        if g_world[:bbox]
          cab_boxes << { spec: s, bbox: g_world[:bbox] }
        end
      end

      combined = { faces: combined_faces, edges: combined_edges, doors: combined_doors }
      shaded   = (opts["show_shaded"] != false)
      show_sw  = (opts["show_door_swing"] != false)

      # --- 1. MAT BANG (+Z) ---
      res_plan = project_geometry_to_svg(combined, :top, cx, cy + 20, cw, plan_h - 22,
                                         pad_l: 48, pad_r: 36, pad_t: 28, pad_b: 30,
                                         shaded: shaded, show_door_swing: false)
      unless res_plan[:empty]
        out << res_plan[:svg]
        tot_w_p = res_plan[:umax] - res_plan[:umin]
        tot_d_p = res_plan[:vmax] - res_plan[:vmin]
        out << svg_dim_h(res_plan[:x0], res_plan[:x1], res_plan[:y1] + 18, "TỔNG RỘNG: #{fmt_mm(tot_w_p)}", 4.5, "#0f172a", 9.0)
        out << svg_dim_v(res_plan[:x0] - 16, res_plan[:y0], res_plan[:y1], fmt_mm(tot_d_p), 4.0, "#dc2626", 8.5)
        cab_boxes.each do |cb|
          bb = cb[:bbox]; s = cb[:spec]
          p_tl = res_plan[:to_px].call(bb[:x0], -bb[:y1])
          p_br = res_plan[:to_px].call(bb[:x1], -bb[:y0])
          mx = (p_tl[0] + p_br[0]) * 0.5
          my = (p_tl[1] + p_br[1]) * 0.5
          out << %(<rect x="#{format('%.1f', mx - 34)}" y="#{format('%.1f', my - 7)}" width="68" height="14" rx="3" fill="#ffffff" fill-opacity="0.88" stroke="#cbd5e1" stroke-width="0.6"/>)
          out << %(<text x="#{format('%.1f', mx)}" y="#{format('%.1f', my + 3)}" text-anchor="middle" font-size="7.5" font-weight="800" fill="#{s[:he_tu] == 2 ? '#1d4ed8' : '#0f172a'}">##{s[:index]} #{xml_esc(s[:name][0, 10])}</text>)
          unless s[:he_tu] == 2 && cab_boxes.any? { |o| o[:spec][:he_tu] != 2 && (o[:bbox][:x0] - bb[:x0]).abs < 35.0 }
            out << svg_dim_h(p_tl[0], p_br[0], res_plan[:y0] - 10, fmt_mm(bb[:x1] - bb[:x0]), 3.5, "#dc2626", 8.0)
          end
        end
      end

      # --- 2. MAT DUNG (-Y) ---
      res_elev = project_geometry_to_svg(combined, :front, cx, elev_y + 20, cw, elev_h - 22,
                                         pad_l: 52, pad_r: 36, pad_t: 30, pad_b: 34,
                                         shaded: shaded, show_door_swing: show_sw)
      unless res_elev[:empty]
        out << res_elev[:svg]
        # Duong san nha (COS 0.000)
        fl_y = res_elev[:to_px].call(res_elev[:umin], 0.0)[1]
        fl_y = [fl_y, elev_y + elev_h - 14.0].min
        out << %(<line x1="#{cx + 18}" y1="#{format('%.1f', fl_y)}" x2="#{cx + cw - 18}" y2="#{format('%.1f', fl_y)}" stroke="#0f172a" stroke-width="1.5"/>)
        out << %(<text x="#{cx + 22}" y="#{format('%.1f', fl_y + 11)}" font-size="7.8" font-weight="700" fill="#475569">COS SÀN ±0.000</text>)
        tot_h_e = res_elev[:vmax] - res_elev[:vmin]
        out << svg_dim_v(res_elev[:x0] - 18, res_elev[:y0], res_elev[:y1], fmt_mm(tot_h_e), 4.5, "#dc2626", 9.0)
        cab_boxes.each do |cb|
          bb = cb[:bbox]; s = cb[:spec]
          p_tl = res_elev[:to_px].call(bb[:x0], bb[:z1])
          p_br = res_elev[:to_px].call(bb[:x1], bb[:z0])
          out << %(<circle cx="#{format('%.1f', p_tl[0] + 10)}" cy="#{format('%.1f', p_tl[1] + 10)}" r="7.5" fill="#0f172a"/>)
          out << %(<text x="#{format('%.1f', p_tl[0] + 10)}" y="#{format('%.1f', p_tl[1] + 13)}" text-anchor="middle" font-size="7.8" font-weight="800" fill="#ffffff">#{s[:index]}</text>)
          out << svg_dim_h(p_tl[0], p_br[0], p_tl[1] - 10, fmt_mm(bb[:x1] - bb[:x0]), 3.5, "#dc2626", 8.2)
        end
      end

      out.join("\n")
    end)
  end

  # ==============================================================================
  # 7. TO BVKT THUNG TU 4 O — CHIEU / CHUP TRUC TIEP TU 3D SKETCHUP
  # ==============================================================================
  def render_carcass_4quad_sheet(s, opts, sheet_no, total_sheets)
    use_snap = (opts["capture_mode"].to_s == "sketchup_snapshot" && sketchup_snapshot_available?)
    mode_tag = use_snap ? "Chụp Camera SketchUp" : "Chiếu 3D→2D SketchUp"
    title = "BVKT TỦ ##{s[:index]}: #{s[:name]} (#{fmt_mm(s[:rong])}×#{fmt_mm(s[:saupb])}×#{fmt_mm(s[:cao])})"
    sub   = "#{s[:he_tu_label]} • #{s[:ket_cau_label]} • #{s[:kieu_mo_label]} • #{mode_tag}"

    geom_all = s[:geom_local] || extract_cabinet_3d_geometry(s[:inst], s[:cfg], world: false)
    shaded   = (opts["show_shaded"] != false)
    show_sw  = (opts["show_door_swing"] != false)

    wrap_cad_sheet(opts, sheet_no, total_sheets, title, sub, lambda do |cx, cy, cw, ch|
      gap = 10.0
      qw = (cw - gap) * 0.5
      qh = (ch - gap) * 0.5
      q = [
        [cx,            cy,            "A. MẶT ĐỨNG — CHIẾU THẬT TỪ SKETCHUP (+ NÉT ĐỨT CHIỀU MỞ CÁNH)"],
        [cx + qw + gap, cy,            "B. MẶT CẮT B–B — GIỮ NGUYÊN KẾT CẤU THÙNG SKETCHUP (ẨN HỒI TRÁI)"],
        [cx,            cy + qh + gap, "C. PHỐI CẢNH 3D — CHIẾU THẬT TỪ SKETCHUP"],
        [cx + qw + gap, cy + qh + gap, "D. MẶT ĐÁY & CHÂN NHỰA Ø3mm (CHIẾU TỪ DƯỚI −Z)"]
      ]
      out = []
      q.each do |qx, qy, lbl|
        out << %(<rect x="#{format('%.1f', qx)}" y="#{format('%.1f', qy)}" width="#{format('%.1f', qw)}" height="#{format('%.1f', qh)}" fill="#ffffff" stroke="#94a3b8" stroke-width="1"/>)
        out << %(<rect x="#{format('%.1f', qx)}" y="#{format('%.1f', qy)}" width="#{format('%.1f', qw)}" height="20" fill="#f1f5f9" stroke="#94a3b8" stroke-width="0.8"/>)
        out << %(<text x="#{format('%.1f', qx + 8)}" y="#{format('%.1f', qy + 13.5)}" font-size="9.0" font-weight="800" fill="#0f172a">#{xml_esc(lbl)}</text>)
      end

      ah = qh - 22.0

      # --- O A: MAT DUNG (CHIEU THUC / CHUP CAMERA + NET DUT MO CANH) ---
      qx, qy = q[0][0], q[0][1] + 21.0
      snap_a = use_snap ? capture_sketchup_view_png(s[:inst], :front, width: 760, height: 520) : nil
      res_a  = project_geometry_to_svg(geom_all, :front, qx, qy, qw, ah,
                                       pad_l: 48, pad_r: 44, pad_t: 28, pad_b: 24,
                                       shaded: shaded, show_door_swing: show_sw)
      if snap_a && !res_a[:empty]
        out << %(<image href="#{snap_a}" x="#{format('%.1f', res_a[:x0])}" y="#{format('%.1f', res_a[:y0])}" width="#{format('%.1f', res_a[:x1] - res_a[:x0])}" height="#{format('%.1f', res_a[:y1] - res_a[:y0])}" preserveAspectRatio="xMidYMid meet"/>)
        if show_sw && geom_all[:doors].any?
          out << render_door_swings_svg(geom_all[:doors], res_a[:proj_fn], res_a[:to_px], :front, "#1d4ed8")
        end
      elsif !res_a[:empty]
        out << res_a[:svg]
      end
      unless res_a[:empty]
        out << svg_dim_h(res_a[:x0], res_a[:x1], res_a[:y0] - 11, "R = #{fmt_mm(s[:rong])}", 4.2, "#dc2626", 8.8)
        out << svg_dim_v(res_a[:x0] - 16, res_a[:y0], res_a[:y1], "C = #{fmt_mm(s[:cao])}", 4.2, "#dc2626", 8.8)
        if s[:cao_chan] > 0 && s[:he_tu] != 2
          y_ch_top = res_a[:to_px].call(res_a[:umax], s[:cao_chan])[1]
          out << svg_dim_v(res_a[:x1] + 16, y_ch_top, res_a[:y1], "Chân #{fmt_mm(s[:cao_chan])}", 3.8, "#475569", 8.0)
        end
      end

      # --- O B: MAT CAT B-B (AN HOI_TRAI & OP_HOI_TRAI DE THAY NGUYEN KET CAU BEN TRONG) ---
      qx, qy = q[1][0], q[1][1] + 21.0
      geom_sec = filter_geometry(geom_all, exclude_re: /\A(Hoi_Trai|Op_Hoi_Trai)\z/i)
      snap_b = use_snap ? capture_sketchup_view_png(s[:inst], :section_right, exclude_re: /\A(Hoi_Trai|Op_Hoi_Trai)\z/i, width: 760, height: 520) : nil
      res_b  = project_geometry_to_svg(geom_sec, :section_right, qx, qy, qw, ah,
                                       pad_l: 46, pad_r: 52, pad_t: 28, pad_b: 30,
                                       shaded: shaded, show_door_swing: false)
      if snap_b && !res_b[:empty]
        out << %(<image href="#{snap_b}" x="#{format('%.1f', res_b[:x0])}" y="#{format('%.1f', res_b[:y0])}" width="#{format('%.1f', res_b[:x1] - res_b[:x0])}" height="#{format('%.1f', res_b[:y1] - res_b[:y0])}" preserveAspectRatio="xMidYMid meet"/>)
      elsif !res_b[:empty]
        out << res_b[:svg]
      end
      unless res_b[:empty]
        out << svg_dim_h(res_b[:x0], res_b[:x1], res_b[:y0] - 11, "S.PB = #{fmt_mm(s[:saupb])}", 4.2, "#dc2626", 8.6)
        x_th0 = res_b[:to_px].call(s[:y0_thung], 0.0)[0]
        x_th1 = res_b[:to_px].call(s[:y0_thung] + s[:sauthung], 0.0)[0]
        out << svg_dim_h(x_th0, x_th1, res_b[:y1] + 15, "S.Thùng = #{fmt_mm(s[:sauthung])}", 3.8, "#2563eb", 8.2)
        y_t0 = res_b[:to_px].call(0.0, s[:z_top])[1]
        y_t1 = res_b[:to_px].call(0.0, s[:cao_chan])[1]
        out << svg_dim_v(res_b[:x1] + 18, y_t0, y_t1, "Thùng #{fmt_mm(s[:cao_thung])}", 3.8, "#dc2626", 8.2)
      end

      # --- O C: PHOI CANH 3D THAT TU SKETCHUP ---
      qx, qy = q[2][0], q[2][1] + 21.0
      snap_c = use_snap ? capture_sketchup_view_png(s[:inst], :iso, width: 760, height: 520) : nil
      res_c  = project_geometry_to_svg(geom_all, :iso, qx, qy, qw, ah - 22,
                                       pad_l: 22, pad_r: 22, pad_t: 14, pad_b: 12,
                                       shaded: shaded, show_door_swing: show_sw)
      if snap_c && !res_c[:empty]
        out << %(<image href="#{snap_c}" x="#{format('%.1f', res_c[:x0])}" y="#{format('%.1f', res_c[:y0])}" width="#{format('%.1f', res_c[:x1] - res_c[:x0])}" height="#{format('%.1f', res_c[:y1] - res_c[:y0])}" preserveAspectRatio="xMidYMid meet"/>)
        if show_sw && geom_all[:doors].any?
          out << render_door_swings_svg(geom_all[:doors], res_c[:proj_fn], res_c[:to_px], :iso, "#1d4ed8")
        end
      elsif !res_c[:empty]
        out << res_c[:svg]
      end
      out << %(<text x="#{format('%.1f', qx + 10)}" y="#{format('%.1f', qy + ah - 15)}" font-size="8.0" font-weight="700" fill="#1e293b">#{xml_esc(s[:kieu_mo_label])} • #{geom_all[:doors].size} cánh • #{s[:holes].size} lỗ khoét/khấu</text>)
      out << %(<text x="#{format('%.1f', qx + 10)}" y="#{format('%.1f', qy + ah - 4)}" font-size="7.6" fill="#475569">#{xml_esc(s[:door_mat_label][0, 62])}</text>)

      # --- O D: MAT DAY & CHAN NHUA (CHIEU THUC DAY_* + CHAN_* TU DUOI -Z) ---
      qx, qy = q[3][0], q[3][1] + 21.0
      geom_bot = filter_geometry(geom_all, include_re: /\A(Day_|Chan_|Phao_Chan|Vach_Bit|Xa_Day)/i)
      geom_bot = geom_all if geom_bot[:faces].empty?
      res_d = project_geometry_to_svg(geom_bot, :bottom, qx, qy, qw - 102.0, ah,
                                      pad_l: 38, pad_r: 14, pad_t: 26, pad_b: 24,
                                      shaded: shaded, show_door_swing: false)
      unless res_d[:empty]
        out << res_d[:svg]
        out << svg_dim_h(res_d[:x0], res_d[:x1], res_d[:y0] - 11, fmt_mm(res_d[:umax] - res_d[:umin]), 3.8, "#dc2626", 8.2)
        out << svg_dim_v(res_d[:x0] - 14, res_d[:y0], res_d[:y1], fmt_mm(res_d[:vmax] - res_d[:vmin]), 3.8, "#dc2626", 8.2)
        out << %(<text x="#{format('%.1f', (res_d[:x0] + res_d[:x1]) * 0.5)}" y="#{format('%.1f', res_d[:y1] + 13)}" text-anchor="middle" font-size="7.6" fill="#475569">▲ MẶT TRƯỚC (CÁNH)</text>)
      end

      # Vong Zoom chi tiet de chan nhua 4xØ3mm ben phai O D
      zx = qx + qw - 52.0; zy = qy + ah * 0.45
      if s[:legs].any?
        out << %(<circle cx="#{format('%.1f', zx)}" cy="#{format('%.1f', zy)}" r="34" fill="#fffbeb" stroke="#ca8a04" stroke-width="1.3" stroke-dasharray="4 2"/>)
        out << %(<rect x="#{format('%.1f', zx - 20)}" y="#{format('%.1f', zy - 20)}" width="40" height="40" rx="4" fill="#fef3c7" stroke="#b45309" stroke-width="1.0"/>)
        [[-12, -12], [12, -12], [-12, 12], [12, 12]].each do |dx, dy|
          out << %(<circle cx="#{format('%.1f', zx + dx)}" cy="#{format('%.1f', zy + dy)}" r="3.0" fill="#dc2626"/>)
        end
        out << %(<text x="#{format('%.1f', zx)}" y="#{format('%.1f', zy + 46)}" text-anchor="middle" font-size="7.8" font-weight="700" fill="#92400e">ZOOM ĐẾ CHÂN</text>)
        out << %(<text x="#{format('%.1f', zx)}" y="#{format('%.1f', zy + 57)}" text-anchor="middle" font-size="7.4" fill="#dc2626">4×Ø3mm • #{s[:legs].size} chân</text>)
      else
        out << %(<text x="#{format('%.1f', zx)}" y="#{format('%.1f', zy)}" text-anchor="middle" font-size="8.2" font-weight="700" fill="#2563eb">TỦ TREO</text>)
        out << %(<text x="#{format('%.1f', zx)}" y="#{format('%.1f', zy + 13)}" text-anchor="middle" font-size="7.5" fill="#475569">(Không chân)</text>)
      end

      out.join("\n")
    end)
  end

  # ==============================================================================
  # 8. TO PHAN RA TAM HOI & LO KHOAN CNC 3 COT — CHIEU TRUC TIEP HOI / HAU THAT
  # ==============================================================================
  def render_gable_cnc_sheet(s, opts, sheet_no, total_sheets)
    title = "PHÂN RÃ TẤM HỒI & LỖ KHOAN CNC ##{s[:index]}: #{s[:name]}"
    sub   = "Chiếu thật Hồi Trái / Hồi Phải / Hậu từ 3D SketchUp • Đế bản lề 37/32mm • Ray trượt • Khoét lỗ CNC"
    geom_all = s[:geom_local] || extract_cabinet_3d_geometry(s[:inst], s[:cfg], world: false)
    shaded   = (opts["show_shaded"] != false)

    wrap_cad_sheet(opts, sheet_no, total_sheets, title, sub, lambda do |cx, cy, cw, ch|
      gap = 10.0
      col_w = (cw - 2 * gap) / 3.0
      cols = [
        [cx,                   "1. HỒI TRÁI (CHIẾU THẬT SKETCHUP)", :gable_left,  /\A(Hoi_Trai|Hoi_Truoc_Trai|De_BL_Trai|.*Lo_CNC_Blum_Trai|.*Lo_CNC_Piston_Trai|.*Piston_Trai|.*Hop_Blum_Trai|Bas_Treo_Trai)/i, "hoi_trai", s[:has_l], s[:conn_cache]["left"]],
        [cx + col_w + gap,     "2. HỒI PHẢI (CHIẾU THẬT SKETCHUP)", :gable_right, /\A(Hoi_Phai|Hoi_Truoc_Phai|De_BL_Phai|.*Lo_CNC_Blum_Phai|.*Lo_CNC_Piston_Phai|.*Piston_Phai|.*Hop_Blum_Phai|Bas_Treo_Phai)/i, "hoi_phai", s[:has_r], s[:conn_cache]["right"]],
        [cx + 2*(col_w + gap), "3. TẤM HẬU THẬT & DANH SÁCH CNC",   :gable_back,  /\A(Hau_|Xa_Hau)/i, "hau", false, false]
      ]
      out = []
      cols.each do |kx, klbl, _, _, _, _, _|
        out << %(<rect x="#{format('%.1f', kx)}" y="#{format('%.1f', cy)}" width="#{format('%.1f', col_w)}" height="#{format('%.1f', ch)}" fill="#ffffff" stroke="#94a3b8" stroke-width="1"/>)
        out << %(<rect x="#{format('%.1f', kx)}" y="#{format('%.1f', cy)}" width="#{format('%.1f', col_w)}" height="22" fill="#0f172a"/>)
        out << %(<text x="#{format('%.1f', kx + 8)}" y="#{format('%.1f', cy + 14.5)}" font-size="9.0" font-weight="800" fill="#38bdf8">#{xml_esc(klbl)}</text>)
      end

      # Cot 1 (Hoi Trai) & Cot 2 (Hoi Phai): chieu THUC tu group SketchUp!
      cols[0..1].each do |kx, _, vtype, re_inc, vt_key, has_hinge_side, has_conn|
        g_part = filter_geometry(geom_all, include_re: re_inc)
        res_g = project_geometry_to_svg(g_part, vtype, kx, cy + 24.0, col_w, ch - 82.0,
                                        pad_l: 40, pad_r: 22, pad_t: 30, pad_b: 28,
                                        shaded: shaded, show_door_swing: false)
        if res_g[:empty]
          out << %(<text x="#{format('%.1f', kx + col_w * 0.5)}" y="#{format('%.1f', cy + ch * 0.4)}" text-anchor="middle" font-size="9" fill="#64748b">(Module không có tấm hồi chuẩn bên này)</text>)
          next
        end
        out << res_g[:svg]
        w_mm = res_g[:umax] - res_g[:umin]
        h_mm = res_g[:vmax] - res_g[:vmin]
        out << svg_dim_h(res_g[:x0], res_g[:x1], res_g[:y0] - 11, fmt_mm(w_mm), 3.8, "#dc2626", 8.4)
        out << svg_dim_v(res_g[:x0] - 14, res_g[:y0], res_g[:y1], fmt_mm(h_mm), 3.8, "#dc2626", 8.4)
        out << %(<text x="#{format('%.1f', res_g[:x0] + 2)}" y="#{format('%.1f', res_g[:y1] + 14)}" font-size="7.4" font-weight="700" fill="#2563eb">← MÉP TRƯỚC (CÁNH)</text>)
        out << %(<text x="#{format('%.1f', res_g[:x1] - 2)}" y="#{format('%.1f', res_g[:y1] + 14)}" text-anchor="end" font-size="7.4" fill="#64748b">MÉP SAU →</text>)

        # Overlay chu thich CNC (ray truot, 4xØ5.5mm, lo khoet) tren dung toa do chieu thuc
        if s[:nk_cnt] >= 1 && !s[:has_pk]
          zc = s[:cao_chan] + 25.0
          s[:nk_heights].each_with_index do |ht, idx|
            p1 = res_g[:to_px].call(res_g[:umin] + 37.0, zc + 28.0)
            p2 = res_g[:to_px].call(res_g[:umax] - 35.0, zc + 28.0)
            out << %(<line x1="#{format('%.1f', p1[0])}" y1="#{format('%.1f', p1[1])}" x2="#{format('%.1f', p2[0])}" y2="#{format('%.1f', p2[1])}" stroke="#0f766e" stroke-width="1.3" stroke-dasharray="5 3"/>)
            out << %(<text x="#{format('%.1f', (p1[0] + p2[0]) * 0.5)}" y="#{format('%.1f', p1[1] - 3)}" text-anchor="middle" font-size="7.2" font-weight="700" fill="#0f766e">Ray NK#{idx + 1}</text>)
            zc += ht + s[:khe_nk_eff]
          end
        end

        # Overlay lo dinh vi CNC Ray ngan keo (Bi / Am / Hop) & Phu kien (Tieu chuan + Tu tao)
        cnc_slide_holes = (opts["show_cnc"] && respond_to?(:collect_drawer_and_hw_cnc_holes)) ? collect_drawer_and_hw_cnc_holes(s) : []
        side_key = (vt_key == "hoi_trai") ? "left" : "right"
        side_cnc = cnc_slide_holes.select { |h| h[:panel] == "both_sides" || h[:panel] == side_key }
        side_cnc.each do |ch_h|
          hp = res_g[:to_px].call(res_g[:umin] + ch_h[:y], ch_h[:z])
          out << %(<circle cx="#{format('%.1f', hp[0])}" cy="#{format('%.1f', hp[1])}" r="2.6" fill="#f97316" fill-opacity="0.30" stroke="#ea580c" stroke-width="1.2"/>)
        end

        if has_conn && opts["show_cnc"]
          [[80.0, 80.0], [w_mm - 80.0, 80.0], [80.0, h_mm - 80.0], [w_mm - 80.0, h_mm - 80.0]].each do |du, dv|
            cp = res_g[:to_px].call(res_g[:umin] + du, res_g[:vmin] + dv)
            out << %(<circle cx="#{format('%.1f', cp[0])}" cy="#{format('%.1f', cp[1])}" r="3.0" fill="none" stroke="#ea580c" stroke-width="1.3"/>)
          end
        end

        # Chu thich chan trang cot
        notes = []
        notes << "Đế BL 37/32mm" if s[:hien_bl] && has_hinge_side && opts["show_cnc"]
        notes << "#{side_cnc.size} lỗ CNC Ray/PK" if side_cnc.any?
        notes << "4×Ø5.5mm liên kết" if has_conn && opts["show_cnc"]
        h_cnt = s[:holes].count { |h| h["vt"] == vt_key }
        notes << "#{h_cnt} lỗ khoét/khấu" if h_cnt > 0
        out << %(<text x="#{format('%.1f', kx + 10)}" y="#{format('%.1f', cy + ch - 12)}" font-size="7.6" font-weight="700" fill="#334155">#{xml_esc(notes.empty? ? 'Hồi chuẩn SketchUp (không khoét thêm)' : notes.join(' • '))}</text>)
      end

      # Cot 3: Tam Hau CHIEU THUC + Bang thong so khoet lo & chuan CNC
      kx3 = cols[2][0]
      g_hau = filter_geometry(geom_all, include_re: /\A(Hau_|Xa_Hau)/i)
      res_h = project_geometry_to_svg(g_hau, :gable_back, kx3, cy + 24.0, col_w, ch * 0.44,
                                      pad_l: 36, pad_r: 20, pad_t: 26, pad_b: 18,
                                      shaded: shaded, show_door_swing: false)
      unless res_h[:empty]
        out << res_h[:svg]
        out << svg_dim_h(res_h[:x0], res_h[:x1], res_h[:y0] - 9, fmt_mm(res_h[:umax] - res_h[:umin]), 3.5, "#dc2626", 8.0)
        out << svg_dim_v(res_h[:x0] - 13, res_h[:y0], res_h[:y1], fmt_mm(res_h[:vmax] - res_h[:vmin]), 3.5, "#dc2626", 8.0)
      end

      ly = cy + ch * 0.48
      out << %(<line x1="#{format('%.1f', kx3 + 8)}" y1="#{format('%.1f', ly)}" x2="#{format('%.1f', kx3 + col_w - 8)}" y2="#{format('%.1f', ly)}" stroke="#cbd5e1" stroke-width="1"/>)
      out << %(<text x="#{format('%.1f', kx3 + 10)}" y="#{format('%.1f', ly + 16)}" font-size="9" font-weight="800" fill="#0f172a">DANH SÁCH KHOÉT LỖ / KHẤU CNC (#{s[:holes].size})</text>)
      if s[:holes].empty?
        out << %(<text x="#{format('%.1f', kx3 + 10)}" y="#{format('%.1f', ly + 34)}" font-size="8.4" fill="#64748b">• Không có lỗ khoét / khấu kỹ thuật trên module này.</text>)
      else
        s[:holes].first(10).each_with_index do |h, idx|
          dim_s = (h["hinh"] == "circle") ? "Ø#{fmt_mm(h['d'])}" : "#{fmt_mm(h['w'])}×#{fmt_mm(h['h'])}"
          txt = "#{idx + 1}. [#{h['vt']}] #{h['ten'].to_s.empty? ? h['hinh'] : h['ten']}: #{dim_s} @ (#{fmt_mm(h['x'])},#{fmt_mm(h['y'])})"
          out << %(<text x="#{format('%.1f', kx3 + 10)}" y="#{format('%.1f', ly + 33 + idx * 14)}" font-size="8" fill="#1e293b">#{xml_esc(txt[0, 52])}</text>)
        end
      end

      chw_g  = respond_to?(:resolve_custom_hw_for_cabinet) ? resolve_custom_hw_for_cabinet(s[:cfg] || {}) : nil
      dspec_g = (s[:nk_cnt].to_i >= 1 && !s[:has_pk] && respond_to?(:resolve_drawer_slide_spec)) ? resolve_drawer_slide_spec(s[:cfg] || {}, s[:sauthung], s[:day_van], chw_g) : nil
      is_blum_g = dspec_g && respond_to?(:blum_drawer_slide?) && blum_drawer_slide?(dspec_g)
      box_h = is_blum_g ? 82.0 : 68.0
      zy = cy + ch - (box_h + 10.0)
      hspec_g = s[:hinge_spec] || { brand: "Blum", code: "71B3550", plate_code: "173L6100", cup_depth: 13.0, pattern_label: "45 / 9.5" }
      out << %(<rect x="#{format('%.1f', kx3 + 10)}" y="#{format('%.1f', zy)}" width="#{format('%.1f', col_w - 20)}" height="#{format('%.1f', box_h)}" rx="5" fill="#f1f5f9" stroke="#94a3b8" stroke-width="1"/>)
      out << %(<text x="#{format('%.1f', kx3 + 18)}" y="#{format('%.1f', zy + 16)}" font-size="8.5" font-weight="800" fill="#0f172a">CHUẨN KHOAN BẢN LỀ (#{xml_esc(hspec_g[:brand])}) &amp; KẾT CẤU</text>)
      out << %(<text x="#{format('%.1f', kx3 + 18)}" y="#{format('%.1f', zy + 31)}" font-size="8" fill="#334155">• Đế #{xml_esc(hspec_g[:plate_code])}: Lùi 37mm • 2 vít 32mm (Ø5×10)</text>)
      out << %(<text x="#{format('%.1f', kx3 + 18)}" y="#{format('%.1f', zy + 45)}" font-size="8" fill="#334155">• Chén (#{xml_esc(hspec_g[:code])}): #{s[:is_go] || s[:is_ck53] ? "Ø35×#{fmt_mm(hspec_g[:cup_depth])} • Vít #{hspec_g[:pattern_label]}mm" : 'Ø15mm khung 20×20'}</text>)
      out << %(<text x="#{format('%.1f', kx3 + 18)}" y="#{format('%.1f', zy + 59)}" font-size="8" fill="#334155">• Kết cấu: #{xml_esc(s[:ket_cau_label])}</text>)
      if is_blum_g
        ys_str = (dspec_g[:holes] || []).select { |h| h["panel"] == "both_sides" }.map { |h| fmt_mm(h["y"]) }.join(",")
        z_str  = (dspec_g[:holes] || []).find { |h| h["panel"] == "both_sides" }
        z_val  = z_str ? fmt_mm(z_str["z"]) : "37"
        z_min_s = dspec_g[:rail_z_min] ? " (min #{fmt_mm(dspec_g[:rail_z_min])})" : ""
        out << %(<text x="#{format('%.1f', kx3 + 18)}" y="#{format('%.1f', zy + 73)}" font-size="7.7" font-weight="700" fill="#c2410c">• Blum #{xml_esc(dspec_g[:runner_code])}: Z=#{z_val}#{z_min_s} • Y=#{xml_esc(ys_str[0, 28])}</text>)
      end
      out.join("\n")
    end)
  end

  def render_blum_drawer_detail_sheet(s, opts, sheet_no, total_sheets)
    cfg    = s[:cfg] || {}
    dv     = s[:day_van].to_f
    rw     = s[:rong].to_f
    st     = s[:sauthung].to_f
    w_lot  = [rw - 2.0 * dv, 80.0].max
    chw    = respond_to?(:resolve_custom_hw_for_cabinet) ? resolve_custom_hw_for_cabinet(cfg) : nil
    dspec  = resolve_drawer_slide_spec(cfg, st, dv, chw)
    fam    = dspec[:family]
    nl     = dspec[:slide_len].to_f
    nl_i   = nl.round
    d_box  = dspec[:d_box].to_f
    dv_nk  = dspec[:box_thk].to_f
    db_nk  = dspec[:bot_thk].to_f
    gap    = dspec[:side_gap].to_f
    recess = dspec[:bot_recess].to_f
    ht0    = (s[:nk_heights] && s[:nk_heights].first) ? s[:nk_heights].first.to_f : 180.0
    bh     = (s[:nk_cnt].to_i == 1 && ht0 > 360.0) ? [[ht0 * 0.36, 160.0].max, 220.0].min : (ht0 > 180.0 ? 140.0 : [ht0 - 35.0, 45.0].max)
    lg_p   = respond_to?(:resolve_legrabox_profile) ? resolve_legrabox_profile(cfg, bh) : { code: "K", side_h: 128.5, back_h: 101.0 }

    is_movento   = (fam == :movento)
    is_tandem    = (fam == :tandem)
    is_legrabox  = (fam == :legrabox)
    is_tandembox = (fam == :tandembox)
    is_concealed = dspec[:is_concealed]
    use_stab     = (is_movento && ((dspec[:stab_mode] == 1) || (dspec[:stab_mode] == 0 && w_lot >= 560.0))) || (is_tandem && dspec[:stab_mode] == 1)
    use_stab     = false if w_lot < 360.0
    stab_code    = dspec[:stab_code] || (is_tandem ? (nl_i <= 410 ? "ZST.410TV" : "ZST.600TV") : (nl_i <= 400 ? "ZS7M400MU" : "ZS7M600MU"))
    stab_ded     = dspec[:stab_cut_deduct].to_f > 0 ? dspec[:stab_cut_deduct].to_f : (is_tandem ? 254.0 : 315.0)
    shaft_cut    = [w_lot - stab_ded, 80.0].max
    tp_code      = dspec[:tipon_code] || (nl_i <= 320 ? "T60L7140" : "T60L7540")
    tp_sync_cut  = [w_lot - (dspec[:tipon_sync_cut] || 267.0).to_f, 80.0].max
    nw_mm        = dspec[:back_notch_w].to_f > 0 ? dspec[:back_notch_w].to_f : (is_movento ? (dspec[:tipon_on] ? 109.0 : 50.0) : 33.0)
    nh_mm        = dspec[:back_notch_h].to_f > 0 ? dspec[:back_notch_h].to_f : recess
    pin_z_notch  = dspec[:back_pin_z_notch].to_f > 0 ? dspec[:back_pin_z_notch].to_f : 11.0
    pin_z_bot    = dspec[:back_pin_z].to_f > 0 ? dspec[:back_pin_z].to_f : (nh_mm + pin_z_notch)
    reb_w_mm     = dspec[:bot_rebate_w].to_f
    reb_h_mm     = dspec[:bot_rebate_h].to_f
    lt_min       = nl + ((is_movento && use_stab) ? 15.0 : 3.0)
    z_rail_spec  = dspec[:rail_z_screw].to_f > 0 ? dspec[:rail_z_screw].to_f : (is_legrabox || is_movento ? 38.0 : 37.0)
    z_rail_min   = dspec[:rail_z_min].to_f > 0 ? dspec[:rail_z_min].to_f : (is_legrabox || is_movento ? 38.0 : (is_tandembox ? 33.0 : 37.0))
    skw_mm       = [w_lot - 2.0 * (gap + dv_nk), 40.0].max

    fam_title = case fam
                when :movento   then "BLUM MOVENTO #{dspec[:runner_code]} (#{dspec[:load_kg]} • 4D • VÁN 16mm)"
                when :tandem    then "BLUM TANDEM #{dspec[:runner_code]} (30kg • RAY ÂM • VÁN #{fmt_mm(dv_nk)}/#{fmt_mm(db_nk)}mm)"
                when :legrabox  then "BLUM LEGRABOX #{dspec[:runner_code]} (THÀNH 12.8mm • HỆ #{lg_p[:code]} • KHẤU ĐÁY 38×8)"
                else                 "BLUM TANDEMBOX ANTARO #{dspec[:runner_code]}"
                end

    title = "NGĂN KÉO & PHỤ KIỆN ĐÁY HỘP BLUM [#{s[:code]}]"
    sub   = "#{s[:name]} • #{fam_title} • LW=#{fmt_mm(w_lot)}mm • NL=#{nl_i}mm • Tim lỗ Z=#{fmt_mm(z_rail_spec)}mm (min #{fmt_mm(z_rail_min)})"

    wrap_cad_sheet(opts, sheet_no, total_sheets, title, sub, lambda do |cx, cy, cw, ch|
      out = []
      gap_q = 10.0
      qw = (cw - gap_q) * 0.5
      qh = (ch - gap_q) * 0.5
      q1x, q1y = cx, cy
      q2x, q2y = cx + qw + gap_q, cy
      q3x, q3y = cx, cy + qh + gap_q
      q4x, q4y = cx + qw + gap_q, cy + qh + gap_q

      q2_title = is_legrabox ? "2. MẶT ĐÁY 16mm NHÌN TỪ DƯỚI (KHẤU ĐÁY 38×8mm × 2 BÊN · KHÓA · TIP-ON)" : "2. MẶT ĐÁY #{fmt_mm(db_nk)}mm NHÌN TỪ DƯỚI LÊN (KHÓA RAY · ỔN ĐỊNH · TIP-ON)"
      q3_title = if is_concealed
                   "3. HẬU #{fmt_mm(dv_nk)}mm PHỦ XUỐNG 13mm (KHẤU #{fmt_mm(nw_mm)}×#{fmt_mm(nh_mm)} + Ø6) & HỆ LỖ SYSTEM 32"
                 elsif is_legrabox
                   "3. KHẤU ĐÁY 38×8mm (M35.7200) · KHOAN CÁNH ZF7/ZSF & HỆ LỖ SYSTEM 32"
                 else
                   "3. KHOAN MẶT CÁNH ZSF.35A2 & LỖ BẮT RAY SYSTEM 32"
                 end

      q_boxes = [
        [q1x, q1y, "1. MẶT CẮT NGANG A-A (HỘP #{fmt_mm(dv_nk)}/#{fmt_mm(db_nk)}mm & PHỤ KIỆN ĐÁY HỘP)", "#ea580c"],
        [q2x, q2y, q2_title, "#0284c7"],
        [q3x, q3y, q3_title, "#1e3a8a"],
        [q4x, q4y, "4. BẢNG CẮT VÁN 16mm & MÃ PHỤ KIỆN BLUM CHÍNH HÃNG (NL=#{nl_i}mm)", "#0f766e"]
      ]
      q_boxes.each do |bx, by, lbl, accent|
        out << %(<rect x="#{format('%.1f', bx)}" y="#{format('%.1f', by)}" width="#{format('%.1f', qw)}" height="#{format('%.1f', qh)}" fill="#ffffff" stroke="#64748b" stroke-width="1"/>)
        out << %(<rect x="#{format('%.1f', bx)}" y="#{format('%.1f', by)}" width="#{format('%.1f', qw)}" height="21" fill="#f8fafc" stroke="#cbd5e1" stroke-width="0.8"/>)
        out << %(<rect x="#{format('%.1f', bx)}" y="#{format('%.1f', by)}" width="4" height="21" fill="#{accent}"/>)
        out << %(<text x="#{format('%.1f', bx + 10)}" y="#{format('%.1f', by + 14)}" font-size="8.4" font-weight="800" fill="#0f172a">#{xml_esc(lbl)}</text>)
      end

      # ===================== QUAD 1: MAT CAT NGANG A-A =====================
      inner_w1 = qw - 86.0
      inner_h1 = qh - 76.0
      draw_w_mm = rw
      draw_h_mm = [is_legrabox ? (lg_p[:side_h] + 72.0) : (bh + 72.0), 185.0].max
      sc1 = [inner_w1 / draw_w_mm, inner_h1 / draw_h_mm].min
      ox1 = q1x + (qw - draw_w_mm * sc1) * 0.5
      oy1_bot = q1y + qh - 32.0

      # 2 tam hoi tu trai / phai
      wall_h_px = draw_h_mm * sc1
      dv_px     = [dv * sc1, 4.0].max
      out << %(<rect x="#{format('%.1f', ox1)}" y="#{format('%.1f', oy1_bot - wall_h_px)}" width="#{format('%.1f', dv_px)}" height="#{format('%.1f', wall_h_px)}" fill="#e2e8f0" stroke="#334155" stroke-width="1"/>)
      out << %(<rect x="#{format('%.1f', ox1 + rw * sc1 - dv_px)}" y="#{format('%.1f', oy1_bot - wall_h_px)}" width="#{format('%.1f', dv_px)}" height="#{format('%.1f', wall_h_px)}" fill="#e2e8f0" stroke="#334155" stroke-width="1"/>)
      x_lw0 = ox1 + dv_px
      x_lw1 = ox1 + rw * sc1 - dv_px
      out << svg_dim_ext_h(x_lw0, x_lw1, oy1_bot - wall_h_px - 10.0, oy1_bot - wall_h_px, "LW = #{fmt_mm(w_lot)}", "#0f172a", 8.5)

      z_base_px = oy1_bot - 28.0 * sc1
      if is_concealed
        gap_px = [gap * sc1, 3.0].max
        sd_px  = [dv_nk * sc1, 5.5].max
        bh_px  = [bh * sc1, 40.0].max
        rec_px = [recess * sc1, 7.5].max
        db_px  = [db_nk * sc1, 6.0].max
        x_bl0  = x_lw0 + gap_px
        x_br1  = x_lw1 - gap_px
        x_in0  = x_bl0 + sd_px
        x_in1  = x_br1 - sd_px

        # Phan hau 16mm phu xuong 13mm (ve net dut phia sau cho thay ro tam hau phu xuong ngang mep duoi thanh hong!)
        y_bot_under = z_base_px - rec_px
        nw1_px = [[nw_mm * sc1, (x_in1 - x_in0) * 0.28].min, 8.0].max
        out << %(<rect x="#{format('%.1f', x_in0 + nw1_px)}" y="#{format('%.1f', y_bot_under)}" width="#{format('%.1f', [x_in1 - x_in0 - 2.0 * nw1_px, 12.0].max)}" height="#{format('%.1f', rec_px)}" fill="#fef9c3" fill-opacity="0.55" stroke="#b45309" stroke-width="0.8" stroke-dasharray="3,2"/>)
        # Thanh go trai & phai 16mm
        out << %(<rect x="#{format('%.1f', x_bl0)}" y="#{format('%.1f', z_base_px - bh_px)}" width="#{format('%.1f', sd_px)}" height="#{format('%.1f', bh_px)}" fill="#fef3c7" stroke="#78350f" stroke-width="1.1"/>)
        out << %(<rect x="#{format('%.1f', x_br1 - sd_px)}" y="#{format('%.1f', z_base_px - bh_px)}" width="#{format('%.1f', sd_px)}" height="#{format('%.1f', bh_px)}" fill="#fef3c7" stroke="#78350f" stroke-width="1.1"/>)
        # Day hop 16mm thut len 13mm
        out << %(<rect x="#{format('%.1f', x_in0)}" y="#{format('%.1f', y_bot_under - db_px)}" width="#{format('%.1f', [x_in1 - x_in0, 8.0].max)}" height="#{format('%.1f', db_px)}" fill="#fde68a" stroke="#78350f" stroke-width="1.1"/>)
        # 2 ray am Blum chu L + giam chan BLUMOTION
        r_fl_w = [3.5 * sc1, 2.5].max
        r_fl_h = [35.0 * sc1, 16.0].max
        r_tr_w = [22.0 * sc1, 12.0].max
        r_tr_h = [11.0 * sc1, 5.0].max
        out << %(<rect x="#{format('%.1f', x_lw0)}" y="#{format('%.1f', z_base_px - r_fl_h * 0.45)}" width="#{format('%.1f', r_fl_w)}" height="#{format('%.1f', r_fl_h)}" fill="#cbd5e1" stroke="#334155" stroke-width="0.9"/>)
        out << %(<rect x="#{format('%.1f', x_lw0 + r_fl_w)}" y="#{format('%.1f', z_base_px - r_tr_h)}" width="#{format('%.1f', r_tr_w)}" height="#{format('%.1f', r_tr_h)}" fill="#94a3b8" stroke="#1e293b" stroke-width="0.9"/>)
        out << %(<rect x="#{format('%.1f', x_lw1 - r_fl_w)}" y="#{format('%.1f', z_base_px - r_fl_h * 0.45)}" width="#{format('%.1f', r_fl_w)}" height="#{format('%.1f', r_fl_h)}" fill="#cbd5e1" stroke="#334155" stroke-width="0.9"/>)
        out << %(<rect x="#{format('%.1f', x_lw1 - r_fl_w - r_tr_w)}" y="#{format('%.1f', z_base_px - r_tr_h)}" width="#{format('%.1f', r_tr_w)}" height="#{format('%.1f', r_tr_h)}" fill="#94a3b8" stroke="#1e293b" stroke-width="0.9"/>)
        # Khoa cam mau cam Blum duoi day hop (T51.1700.04 / T51.7601)
        lk_w = [(is_movento ? 34.0 : 28.0) * sc1, 14.0].max
        lk_h = [11.0 * sc1, 6.0].max
        out << %(<rect x="#{format('%.1f', x_in0 + 1.0)}" y="#{format('%.1f', y_bot_under)}" width="#{format('%.1f', lk_w)}" height="#{format('%.1f', lk_h)}" rx="1.5" fill="#f97316" stroke="#9a3412" stroke-width="0.9"/>)
        out << %(<rect x="#{format('%.1f', x_in1 - 1.0 - lk_w)}" y="#{format('%.1f', y_bot_under)}" width="#{format('%.1f', lk_w)}" height="#{format('%.1f', lk_h)}" rx="1.5" fill="#f97316" stroke="#9a3412" stroke-width="0.9"/>)

        if use_stab
          st_y = y_bot_under + lk_h + 2.0
          out << %(<rect x="#{format('%.1f', x_in0 + lk_w + 4.0)}" y="#{format('%.1f', st_y)}" width="#{format('%.1f', [x_in1 - x_in0 - 2.0 * lk_w - 8.0, 14.0].max)}" height="4.0" fill="#475569" stroke="#0f172a" stroke-width="0.7"/>)
        end
        if dspec[:tipon_on]
          tp_y = y_bot_under + 3.0
          out << %(<line x1="#{format('%.1f', x_in0 + lk_w + 2.0)}" y1="#{format('%.1f', tp_y)}" x2="#{format('%.1f', x_in1 - lk_w - 2.0)}" y2="#{format('%.1f', tp_y)}" stroke="#ea580c" stroke-width="2.0" stroke-dasharray="5,2"/>)
        end

        out << svg_dim_h(x_in0, x_in1, y_bot_under - db_px - 10.0, "SKW = #{fmt_mm(skw_mm)} • Đáy & Hậu #{fmt_mm(db_nk)}mm", 3.5, "#1d4ed8", 7.8)
        out << svg_dim_v(x_br1 + 14.0, z_base_px - bh_px, z_base_px, "H=#{fmt_mm(bh)}", 3.2, "#0f172a", 7.8)
        out << svg_leader_note(x_in0 + lk_w * 0.5, y_bot_under + lk_h * 0.5, q1x + 14.0, oy1_bot - 6.0, "Khóa #{dspec[:lock_code]}#{is_movento ? '+298.7601' : ''}", "start", "#c2410c", 7.4)
        out << svg_leader_note(x_in1 - 8.0, y_bot_under + rec_px * 0.5, q1x + qw - 12.0, oy1_bot - 6.0, "Đáy 16 thụt 13 · Hậu phủ xuống 13", "end", "#dc2626", 7.4)
        if use_stab
          out << %(<text x="#{format('%.1f', (x_in0 + x_in1) * 0.5)}" y="#{format('%.1f', oy1_bot + 9.0)}" text-anchor="middle" font-size="7.3" font-weight="700" fill="#334155">#{xml_esc(stab_code)} (Trục LW−#{fmt_mm(stab_ded)} = #{fmt_mm(shaft_cut)}mm)#{dspec[:tipon_on] ? " + #{tp_code}" : ''}</text>)
        elsif dspec[:tipon_on]
          out << %(<text x="#{format('%.1f', (x_in0 + x_in1) * 0.5)}" y="#{format('%.1f', oy1_bot + 9.0)}" text-anchor="middle" font-size="7.3" font-weight="700" fill="#c2410c">TIP-ON BLUMOTION #{xml_esc(tp_code)} + T60.1125W (Cắt #{fmt_mm(tp_sync_cut)}mm)</text>)
        end
      elsif is_legrabox
        # LEGRABOX (12.8mm Orion Grey) + DAY 16mm CO KHAU DAY 38x8mm x 2 BEN!
        s_thk    = 12.8
        s_h_mm   = lg_p[:side_h]
        w_bot_m  = [w_lot - 35.0, 60.0].max
        s_px     = [s_thk * sc1, 5.0].max
        sh_px    = [s_h_mm * sc1, 38.0].max
        db_px    = [db_nk * sc1, 10.0].max
        reb_h_px = [db_px * (reb_h_mm / [db_nk, 1.0].max), 4.5].max
        off_px   = [6.2 * sc1, 3.2].max # 6.2 + 12.8 = 19mm/ben -> LW - 38mm lot long!
        x_sl0    = x_lw0 + off_px
        x_sr1    = x_lw1 - off_px
        w_b_px   = [w_bot_m * sc1, 36.0].max
        x_b0     = (x_lw0 + x_lw1 - w_b_px) * 0.5
        x_b1     = x_b0 + w_b_px
        reb_w_px = [[reb_w_mm * sc1, w_b_px * 0.30].min, 12.0].max
        y_b_top  = z_base_px - db_px
        y_b_step = z_base_px - reb_h_px
        y_b_bot  = z_base_px

        # Thanh thep manh 12.8mm trai & phai
        out << %(<rect x="#{format('%.1f', x_sl0)}" y="#{format('%.1f', y_b_step - sh_px)}" width="#{format('%.1f', s_px)}" height="#{format('%.1f', sh_px)}" fill="#4b5563" stroke="#111827" stroke-width="1.1"/>)
        out << %(<rect x="#{format('%.1f', x_sr1 - s_px)}" y="#{format('%.1f', y_b_step - sh_px)}" width="#{format('%.1f', s_px)}" height="#{format('%.1f', sh_px)}" fill="#4b5563" stroke="#111827" stroke-width="1.1"/>)

        # Da giac chu T nguoc cua TAM DAY 16mm KHAU DAY 38x8mm x 2 BEN!
        pts_lg_bot = [
          [x_b0, y_b_top], [x_b1, y_b_top],
          [x_b1, y_b_step], [x_b1 - reb_w_px, y_b_step],
          [x_b1 - reb_w_px, y_b_bot], [x_b0 + reb_w_px, y_b_bot],
          [x_b0 + reb_w_px, y_b_step], [x_b0, y_b_step]
        ].map { |px, py| "#{format('%.1f', px)},#{format('%.1f', py)}" }.join(" ")
        out << %(<polygon points="#{pts_lg_bot}" fill="#fde68a" stroke="#78350f" stroke-width="1.2"/>)
        # To vung khau 38x8mm mau do nhat de tho thay ro!
        out << %(<rect x="#{format('%.1f', x_b0)}" y="#{format('%.1f', y_b_step)}" width="#{format('%.1f', reb_w_px)}" height="#{format('%.1f', reb_h_px)}" fill="#fee2e2" fill-opacity="0.72" stroke="#dc2626" stroke-width="0.9" stroke-dasharray="2.5,1.5"/>)
        out << %(<rect x="#{format('%.1f', x_b1 - reb_w_px)}" y="#{format('%.1f', y_b_step)}" width="#{format('%.1f', reb_w_px)}" height="#{format('%.1f', reb_h_px)}" fill="#fee2e2" fill-opacity="0.72" stroke="#dc2626" stroke-width="0.9" stroke-dasharray="2.5,1.5"/>)

        # Ray tu chu L 750/753: ban ma dung vuon len toi tim lo bat vit Z (co dinh +8mm tren mat day go; khi chinh Z lon hon min 38, ca hop + ray cung nang len so voi mat Day tu!)
        run_w_px = [24.0 * sc1, 12.0].max
        fl_w_px  = [3.2 * sc1, 2.5].max
        y_scr_px = y_b_top - [8.0 * sc1, 5.5].max
        fl_h_px  = [(y_b_bot + 3.0) - (y_scr_px - 4.0), 18.0].max
        # Ve duong mat tren Day tu (moc Z=0) de the hien ro khoang cach Z tu Day tu len tim lo vit!
        out << %(<line x1="#{format('%.1f', x_lw0)}" y1="#{format('%.1f', oy1_bot - 12.0)}" x2="#{format('%.1f', x_lw1)}" y2="#{format('%.1f', oy1_bot - 12.0)}" stroke="#64748b" stroke-width="1.0" stroke-dasharray="4,2"/>)
        out << %(<rect x="#{format('%.1f', x_lw0)}" y="#{format('%.1f', y_scr_px - 4.0)}" width="#{format('%.1f', fl_w_px)}" height="#{format('%.1f', fl_h_px)}" fill="#cbd5e1" stroke="#334155" stroke-width="0.9"/>)
        out << %(<rect x="#{format('%.1f', x_lw1 - fl_w_px)}" y="#{format('%.1f', y_scr_px - 4.0)}" width="#{format('%.1f', fl_w_px)}" height="#{format('%.1f', fl_h_px)}" fill="#cbd5e1" stroke="#334155" stroke-width="0.9"/>)
        out << %(<line x1="#{format('%.1f', ox1 - 8.0)}" y1="#{format('%.1f', y_scr_px)}" x2="#{format('%.1f', x_lw0 + fl_w_px + 4.0)}" y2="#{format('%.1f', y_scr_px)}" stroke="#dc2626" stroke-width="0.7" stroke-dasharray="2.5,1.5"/>)
        out << %(<circle cx="#{format('%.1f', x_lw0 + fl_w_px * 0.5)}" cy="#{format('%.1f', y_scr_px)}" r="2.2" fill="#dc2626"/>)
        out << %(<circle cx="#{format('%.1f', x_lw1 - fl_w_px * 0.5)}" cy="#{format('%.1f', y_scr_px)}" r="2.2" fill="#dc2626"/>)
        out << svg_dim_v(ox1 - 12.0, y_scr_px, oy1_bot - 12.0, "Z=#{fmt_mm(z_rail_spec)}", 2.8, "#dc2626", 7.3)
        out << %(<rect x="#{format('%.1f', x_lw0 + fl_w_px)}" y="#{format('%.1f', y_b_step + 1.0)}" width="#{format('%.1f', [run_w_px - fl_w_px, 9.0].max)}" height="#{format('%.1f', [reb_h_px + 2.5, 7.5].max)}" fill="#94a3b8" stroke="#1e293b" stroke-width="0.9"/>)
        out << %(<rect x="#{format('%.1f', x_lw1 - run_w_px)}" y="#{format('%.1f', y_b_step + 1.0)}" width="#{format('%.1f', [run_w_px - fl_w_px, 9.0].max)}" height="#{format('%.1f', [reb_h_px + 2.5, 7.5].max)}" fill="#94a3b8" stroke="#1e293b" stroke-width="0.9"/>)
        out << %(<rect x="#{format('%.1f', x_b0 + reb_w_px + 2.0)}" y="#{format('%.1f', y_b_bot)}" width="11.0" height="5.5" fill="#f97316" stroke="#9a3412" stroke-width="0.8"/>)
        out << %(<rect x="#{format('%.1f', x_b1 - reb_w_px - 13.0)}" y="#{format('%.1f', y_b_bot)}" width="11.0" height="5.5" fill="#f97316" stroke="#9a3412" stroke-width="0.8"/>)
        if dspec[:tipon_on]
          out << %(<line x1="#{format('%.1f', x_b0 + reb_w_px + 14.0)}" y1="#{format('%.1f', y_b_bot + 3.0)}" x2="#{format('%.1f', x_b1 - reb_w_px - 14.0)}" y2="#{format('%.1f', y_b_bot + 3.0)}" stroke="#ea580c" stroke-width="2.0" stroke-dasharray="5,2"/>)
        end
        out << svg_dim_h(x_b0, x_b1, y_b_top - 12.0, "Đáy 16mm = #{fmt_mm(w_bot_m)} (LW−35)", 3.5, "#1d4ed8", 8.0)
        out << svg_dim_v(x_sr1 + 14.0, y_b_step - sh_px, y_b_step, "H=#{fmt_mm(s_h_mm)}", 3.2, "#0f172a", 7.8)
        out << svg_leader_note(x_sl0 + s_px * 0.5, y_b_step - sh_px * 0.55, q1x + 14.0, oy1_bot - 5.0, "Thành thép 12.8mm (Hở 6.2 · Hệ #{lg_p[:code]})", "start", "#1e293b", 7.4)
        out << svg_leader_note(x_b1 - reb_w_px * 0.5, y_b_step + reb_h_px * 0.5, q1x + qw - 12.0, oy1_bot - 5.0, "Khấu đáy 38×8 · Tim lỗ Z=#{fmt_mm(z_rail_spec)} (min #{fmt_mm(z_rail_min)})", "end", "#dc2626", 7.3)
      else
        # TANDEMBOX Antaro
        s_thk   = 16.0
        s_h_mm  = [bh, 92.0].min
        w_bot_m = [w_lot - 75.0, 60.0].max
        s_px    = [s_thk * sc1, 5.5].max
        sh_px   = [s_h_mm * sc1, 36.0].max
        db_px   = [db_nk * sc1, 6.0].max
        off_px  = [14.0 * sc1, 4.0].max
        x_sl0   = x_lw0 + off_px
        x_sr1   = x_lw1 - off_px
        w_b_px  = [w_bot_m * sc1, 20.0].max
        x_b0    = (x_lw0 + x_lw1 - w_b_px) * 0.5

        out << %(<rect x="#{format('%.1f', x_sl0)}" y="#{format('%.1f', z_base_px - sh_px)}" width="#{format('%.1f', s_px)}" height="#{format('%.1f', sh_px)}" fill="#4b5563" stroke="#111827" stroke-width="1.1"/>)
        out << %(<rect x="#{format('%.1f', x_sr1 - s_px)}" y="#{format('%.1f', z_base_px - sh_px)}" width="#{format('%.1f', s_px)}" height="#{format('%.1f', sh_px)}" fill="#4b5563" stroke="#111827" stroke-width="1.1"/>)
        out << %(<rect x="#{format('%.1f', x_b0)}" y="#{format('%.1f', z_base_px - db_px - 3.0)}" width="#{format('%.1f', w_b_px)}" height="#{format('%.1f', db_px)}" fill="#fde68a" stroke="#78350f" stroke-width="1.0"/>)
        out << %(<rect x="#{format('%.1f', x_lw0)}" y="#{format('%.1f', z_base_px - 3.0)}" width="#{format('%.1f', [24.0 * sc1, 12.0].max)}" height="7.5" fill="#94a3b8" stroke="#1e293b" stroke-width="0.9"/>)
        out << %(<rect x="#{format('%.1f', x_lw1 - [24.0 * sc1, 12.0].max)}" y="#{format('%.1f', z_base_px - 3.0)}" width="#{format('%.1f', [24.0 * sc1, 12.0].max)}" height="7.5" fill="#94a3b8" stroke="#1e293b" stroke-width="0.9"/>)
        out << svg_dim_h(x_b0, x_b0 + w_b_px, z_base_px - db_px - 14.0, "Đáy 16mm = #{fmt_mm(w_bot_m)} (LW−75)", 3.5, "#1d4ed8", 8.0)
        out << svg_dim_v(x_sr1 + 14.0, z_base_px - sh_px, z_base_px, "H=#{fmt_mm(s_h_mm)}", 3.2, "#0f172a", 7.8)
        out << svg_leader_note(x_sl0 + s_px * 0.5, z_base_px - sh_px * 0.5, q1x + 16.0, oy1_bot - 4.0, "Thành TANDEMBOX Antaro", "start", "#1e293b", 7.5)
        out << svg_leader_note(x_b0 + w_b_px - 9.0, z_base_px + 1.0, q1x + qw - 14.0, oy1_bot - 4.0, "Ray #{dspec[:runner_code]} (Z=#{fmt_mm(z_rail_spec)} · min #{fmt_mm(z_rail_min)})", "end", "#c2410c", 7.4)
      end

      # ===================== QUAD 2: MAT DAY HOP NHIN TU DUOI LEN =====================
      inner_w2 = qw - 104.0
      inner_h2 = qh - 76.0
      w_plan_m = is_concealed ? [w_lot - 2.0 * gap, 80.0].max : (is_legrabox ? [w_lot - 35.0, 60.0].max : [w_lot - 75.0, 60.0].max)
      d_plan_m = d_box
      sc2 = [inner_w2 / w_plan_m, inner_h2 / d_plan_m].min
      pw2 = w_plan_m * sc2
      ph2 = d_plan_m * sc2
      ox2 = q2x + (qw - pw2) * 0.5
      oy2 = q2y + 34.0 + (inner_h2 - ph2) * 0.5

      # Khung day hop (Bottom-Up View: Tren = MAT HAU, Duoi = MAT TRUOC)
      out << %(<rect x="#{format('%.1f', ox2)}" y="#{format('%.1f', oy2)}" width="#{format('%.1f', pw2)}" height="#{format('%.1f', ph2)}" fill="#fffbeb" stroke="#78350f" stroke-width="1.2"/>)
      sd2 = [(is_concealed ? dv_nk : (is_legrabox ? 12.8 : 14.0)) * sc2, 4.0].max
      if is_legrabox
        # 2 dai khau day 38x8mm doc tron chieu dai NL-10 hai ben trai & phai
        reb2_w = [[reb_w_mm * sc2, pw2 * 0.28].min, 12.0].max
        out << %(<rect x="#{format('%.1f', ox2)}" y="#{format('%.1f', oy2)}" width="#{format('%.1f', reb2_w)}" height="#{format('%.1f', ph2)}" fill="#fecaca" fill-opacity="0.72" stroke="#dc2626" stroke-width="1.0" stroke-dasharray="4,2"/>)
        out << %(<rect x="#{format('%.1f', ox2 + pw2 - reb2_w)}" y="#{format('%.1f', oy2)}" width="#{format('%.1f', reb2_w)}" height="#{format('%.1f', ph2)}" fill="#fecaca" fill-opacity="0.72" stroke="#dc2626" stroke-width="1.0" stroke-dasharray="4,2"/>)
        out << %(<text x="#{format('%.1f', ox2 + reb2_w * 0.5)}" y="#{format('%.1f', oy2 + ph2 * 0.52)}" text-anchor="middle" font-size="6.8" font-weight="800" fill="#991b1b" transform="rotate(-90 #{format('%.1f', ox2 + reb2_w * 0.5)} #{format('%.1f', oy2 + ph2 * 0.52)})">KHẤU 38×8</text>)
        out << %(<text x="#{format('%.1f', ox2 + pw2 - reb2_w * 0.5)}" y="#{format('%.1f', oy2 + ph2 * 0.52)}" text-anchor="middle" font-size="6.8" font-weight="800" fill="#991b1b" transform="rotate(90 #{format('%.1f', ox2 + pw2 - reb2_w * 0.5)} #{format('%.1f', oy2 + ph2 * 0.52)})">KHẤU 38×8</text>)
        out << %(<text x="#{format('%.1f', ox2 + pw2 * 0.5)}" y="#{format('%.1f', oy2 + ph2 * 0.45)}" text-anchor="middle" font-size="7.4" font-weight="800" fill="#dc2626">ĐÁY 16mm · KHẤU ĐÁY 38×8mm × 2 BÊN</text>)
        out << %(<text x="#{format('%.1f', ox2 + pw2 * 0.5)}" y="#{format('%.1f', oy2 + ph2 * 0.57)}" text-anchor="middle" font-size="6.9" fill="#78350f">(Mũi phay đáy Blum M35.7200 — Dài #{fmt_mm(d_box)}mm)</text>)
      else
        out << %(<rect x="#{format('%.1f', ox2)}" y="#{format('%.1f', oy2)}" width="#{format('%.1f', sd2)}" height="#{format('%.1f', ph2)}" fill="#{is_concealed ? '#fde68a' : '#64748b'}" stroke="#334155" stroke-width="0.8"/>)
        out << %(<rect x="#{format('%.1f', ox2 + pw2 - sd2)}" y="#{format('%.1f', oy2)}" width="#{format('%.1f', sd2)}" height="#{format('%.1f', ph2)}" fill="#{is_concealed ? '#fde68a' : '#64748b'}" stroke="#334155" stroke-width="0.8"/>)
        tr2 = [20.0 * sc2, 8.0].max
        out << %(<rect x="#{format('%.1f', ox2 + sd2 * 0.3)}" y="#{format('%.1f', oy2 + 4.0)}" width="#{format('%.1f', tr2)}" height="#{format('%.1f', [ph2 - 8.0, 14.0].max)}" fill="#cbd5e1" fill-opacity="0.72" stroke="#475569" stroke-width="0.8" stroke-dasharray="3,2"/>)
        out << %(<rect x="#{format('%.1f', ox2 + pw2 - sd2 * 0.3 - tr2)}" y="#{format('%.1f', oy2 + 4.0)}" width="#{format('%.1f', tr2)}" height="#{format('%.1f', [ph2 - 8.0, 14.0].max)}" fill="#cbd5e1" fill-opacity="0.72" stroke="#475569" stroke-width="0.8" stroke-dasharray="3,2"/>)
      end

      # Khoa cam mau cam goc truoc (phia duoi oy2 + ph2)
      lk2_w = [(is_movento ? 34.0 : 28.0) * sc2, 14.0].max
      lk2_h = [(is_movento ? 56.0 : 46.0) * sc2, 16.0].max
      lk_off = is_legrabox ? [[reb_w_mm * sc2, pw2 * 0.28].min, 12.0].max : sd2
      out << %(<rect x="#{format('%.1f', ox2 + lk_off + 1.0)}" y="#{format('%.1f', oy2 + ph2 - sd2 - lk2_h)}" width="#{format('%.1f', lk2_w)}" height="#{format('%.1f', lk2_h)}" rx="2" fill="#f97316" stroke="#9a3412" stroke-width="1"/>)
      out << %(<rect x="#{format('%.1f', ox2 + pw2 - lk_off - 1.0 - lk2_w)}" y="#{format('%.1f', oy2 + ph2 - sd2 - lk2_h)}" width="#{format('%.1f', lk2_w)}" height="#{format('%.1f', lk2_h)}" rx="2" fill="#f97316" stroke="#9a3412" stroke-width="1"/>)
      lk_lbl = if is_concealed
                 "Khóa #{dspec[:lock_code]} (T/P)"
               elsif is_legrabox
                 "Khóa gài đáy + Bas ZF7#{lg_p[:code]}70E2"
               else
                 "Khóa gài đáy + Bas ZSF.35A2"
               end
      out << %(<text x="#{format('%.1f', ox2 + pw2 * 0.5)}" y="#{format('%.1f', oy2 + ph2 - sd2 - lk2_h * 0.45)}" text-anchor="middle" font-size="7.1" font-weight="800" fill="#c2410c">#{xml_esc(lk_lbl)}</text>)

      if is_concealed
        nw2 = [[nw_mm * sc2, (pw2 - 2.0 * sd2) * 0.30].min, 10.0].max
        out << %(<rect x="#{format('%.1f', ox2 + sd2)}" y="#{format('%.1f', oy2)}" width="#{format('%.1f', nw2)}" height="#{format('%.1f', [sd2 + 4.0, 9.0].max)}" fill="#fecaca" stroke="#dc2626" stroke-width="0.9"/>)
        out << %(<rect x="#{format('%.1f', ox2 + pw2 - sd2 - nw2)}" y="#{format('%.1f', oy2)}" width="#{format('%.1f', nw2)}" height="#{format('%.1f', [sd2 + 4.0, 9.0].max)}" fill="#fecaca" stroke="#dc2626" stroke-width="0.9"/>)
        out << %(<circle cx="#{format('%.1f', ox2 + sd2 + 7.0 * sc2)}" cy="#{format('%.1f', oy2 + 3.0)}" r="2.2" fill="#dc2626"/>)
        out << %(<circle cx="#{format('%.1f', ox2 + pw2 - sd2 - 7.0 * sc2)}" cy="#{format('%.1f', oy2 + 3.0)}" r="2.2" fill="#dc2626"/>)
        out << %(<text x="#{format('%.1f', ox2 + pw2 * 0.5)}" y="#{format('%.1f', oy2 + 12.0)}" text-anchor="middle" font-size="7.0" font-weight="700" fill="#dc2626">HẬU 16mm PHỦ 13 • Khấu #{fmt_mm(nw_mm)}×#{fmt_mm(nh_mm)} + Chốt Ø6</text>)
      else
        back_lbl = is_legrabox ? "HẬU 16mm (Bas ZB7#{lg_p[:code]}000S • LW−38 = #{fmt_mm(w_lot - 38.0)})" : "HẬU 16mm (Bas Z30B • LW−87 = #{fmt_mm(w_lot - 87.0)})"
        out << %(<text x="#{format('%.1f', ox2 + pw2 * 0.5)}" y="#{format('%.1f', oy2 + 12.0)}" text-anchor="middle" font-size="7.0" font-weight="700" fill="#334155">#{xml_esc(back_lbl)}</text>)
      end

      if use_stab
        sy2 = oy2 + ph2 * 0.28
        out << %(<rect x="#{format('%.1f', ox2 + sd2 + 4.0)}" y="#{format('%.1f', oy2 + 16.0)}" width="5.5" height="#{format('%.1f', [ph2 - lk2_h - 30.0, 20.0].max)}" fill="#475569"/>)
        out << %(<rect x="#{format('%.1f', ox2 + pw2 - sd2 - 9.5)}" y="#{format('%.1f', oy2 + 16.0)}" width="5.5" height="#{format('%.1f', [ph2 - lk2_h - 30.0, 20.0].max)}" fill="#475569"/>)
        out << %(<rect x="#{format('%.1f', ox2 + sd2 + 10.0)}" y="#{format('%.1f', sy2 - 5.0)}" width="12.0" height="10.0" rx="1.5" fill="#1e293b"/>)
        out << %(<rect x="#{format('%.1f', ox2 + pw2 - sd2 - 22.0)}" y="#{format('%.1f', sy2 - 5.0)}" width="12.0" height="10.0" rx="1.5" fill="#1e293b"/>)
        out << %(<line x1="#{format('%.1f', ox2 + sd2 + 22.0)}" y1="#{format('%.1f', sy2)}" x2="#{format('%.1f', ox2 + pw2 - sd2 - 22.0)}" y2="#{format('%.1f', sy2)}" stroke="#0f172a" stroke-width="3.2"/>)
        out << %(<text x="#{format('%.1f', ox2 + pw2 * 0.5)}" y="#{format('%.1f', sy2 - 6.0)}" text-anchor="middle" font-size="7.1" font-weight="800" fill="#0f172a">#{xml_esc(stab_code)} • Trục cắt LW−#{fmt_mm(stab_ded)} = #{fmt_mm(shaft_cut)}mm</text>)
      end

      if dspec[:tipon_on]
        ty2 = oy2 + ph2 - sd2 - lk2_h - 15.0
        out << %(<rect x="#{format('%.1f', ox2 + lk_off + 4.0)}" y="#{format('%.1f', ty2 - 6.0)}" width="16.0" height="12.0" rx="1.5" fill="#334155" stroke="#ea580c" stroke-width="0.9"/>)
        out << %(<rect x="#{format('%.1f', ox2 + pw2 - lk_off - 20.0)}" y="#{format('%.1f', ty2 - 6.0)}" width="16.0" height="12.0" rx="1.5" fill="#334155" stroke="#ea580c" stroke-width="0.9"/>)
        out << %(<line x1="#{format('%.1f', ox2 + lk_off + 20.0)}" y1="#{format('%.1f', ty2)}" x2="#{format('%.1f', ox2 + pw2 - lk_off - 20.0)}" y2="#{format('%.1f', ty2)}" stroke="#ea580c" stroke-width="2.4"/>)
        out << %(<text x="#{format('%.1f', ox2 + pw2 * 0.5)}" y="#{format('%.1f', ty2 - 6.0)}" text-anchor="middle" font-size="7.0" font-weight="800" fill="#c2410c">TIP-ON #{xml_esc(tp_code)} + T60.1125W (Cắt #{fmt_mm(tp_sync_cut)}mm)</text>)
      end

      skl_formula = is_tandembox ? "NL−24" : "NL−10"
      out << svg_dim_ext_v(ox2 - 14.0, oy2, oy2 + ph2, ox2, "Dài = #{fmt_mm(d_box)} (#{skl_formula})", "#dc2626", 8.0)
      out << svg_dim_ext_h(ox2, ox2 + pw2, oy2 + ph2 + 13.0, oy2 + ph2, "MẶT TRƯỚC • Rộng #{fmt_mm(w_plan_m)}mm", "#0f172a", 8.0)

      # ===================== QUAD 3: GIA CONG HAU / KHAU DAY + HE LO SYSTEM 32 =====================
      top3_y = q3y + 26.0
      top3_h = (qh - 30.0) * 0.50
      if is_concealed
        # Chi tiet tam hau 16mm phu xuong 13mm + khau 2 goc duoi + lo O6 o Z=11mm TREN MEP KHAU (24mm tu day!)
        bw3 = qw - 92.0
        bh3 = top3_h - 36.0
        bx3 = q3x + 46.0
        by3 = top3_y + 18.0
        nw_px = [bw3 * (nw_mm >= 90.0 ? 0.22 : (nw_mm >= 45.0 ? 0.16 : 0.13)), 24.0].max
        nh_px = [bh3 * 0.32, 16.0].max
        pts_back = [
          [bx3, by3], [bx3 + bw3, by3], [bx3 + bw3, by3 + bh3 - nh_px],
          [bx3 + bw3 - nw_px, by3 + bh3 - nh_px], [bx3 + bw3 - nw_px, by3 + bh3],
          [bx3 + nw_px, by3 + bh3], [bx3 + nw_px, by3 + bh3 - nh_px], [bx3, by3 + bh3 - nh_px]
        ].map { |px, py| "#{format('%.1f', px)},#{format('%.1f', py)}" }.join(" ")
        out << %(<polygon points="#{pts_back}" fill="#fef3c7" stroke="#78350f" stroke-width="1.2"/>)
        # Duong net dut mat duoi tam day 16mm (ngang dung dinh mep khau 13mm!)
        out << %(<line x1="#{format('%.1f', bx3 + nw_px)}" y1="#{format('%.1f', by3 + bh3 - nh_px)}" x2="#{format('%.1f', bx3 + bw3 - nw_px)}" y2="#{format('%.1f', by3 + bh3 - nh_px)}" stroke="#b45309" stroke-width="0.9" stroke-dasharray="4,2"/>)
        # 2 lo khoan O6 x 10mm NAM TREN MEP KHAU 11mm (= 24mm tu day -> 100% trong go dac 16mm!)
        px_l6 = bx3 + [nw_px * 0.28, 9.0].max
        px_r6 = bx3 + bw3 - [nw_px * 0.28, 9.0].max
        py_6  = by3 + bh3 - nh_px - 10.0
        out << %(<circle cx="#{format('%.1f', px_l6)}" cy="#{format('%.1f', py_6)}" r="3.6" fill="#ffffff" stroke="#dc2626" stroke-width="1.3"/>)
        out << %(<circle cx="#{format('%.1f', px_r6)}" cy="#{format('%.1f', py_6)}" r="3.6" fill="#ffffff" stroke="#dc2626" stroke-width="1.3"/>)
        out << %(<text x="#{format('%.1f', bx3 + bw3 * 0.5)}" y="#{format('%.1f', by3 + bh3 * 0.30)}" text-anchor="middle" font-size="8.0" font-weight="800" fill="#78350f">TẤM HẬU #{fmt_mm(dv_nk)}mm PHỦ XUỐNG 13mm (SKW = #{fmt_mm(skw_mm)}mm)</text>)
        out << %(<text x="#{format('%.1f', bx3 + bw3 * 0.5)}" y="#{format('%.1f', by3 + bh3 * 0.54)}" text-anchor="middle" font-size="7.3" fill="#dc2626">Khấu 2 góc dưới: #{fmt_mm(nw_mm)}×#{fmt_mm(nh_mm)}mm • Lỗ móc Ø6×10 (Z=+11 trên khấu = #{fmt_mm(pin_z_bot)}mm, X=7)</text>)
        out << svg_dim_h(bx3, bx3 + nw_px, by3 + bh3 + 9.0, fmt_mm(nw_mm), 2.8, "#dc2626", 7.6)
        out << svg_dim_v(bx3 - 10.0, by3 + bh3 - nh_px, by3 + bh3, fmt_mm(nh_mm), 2.8, "#dc2626", 7.6)
        out << svg_leader_note(px_r6, py_6, bx3 + bw3 - 4.0, by3 + 8.0, "Ø6×10 (Z=#{fmt_mm(pin_z_bot)} từ đáy)", "end", "#dc2626", 7.2)
      elsif is_legrabox
        # Chia doi nua tren Q3: Trai = Chi tiet KHAU DAY 38x8mm (M35.7200), Phai = Khoan canh ZF7/ZSF
        half_w = (qw - 34.0) * 0.5
        lx3 = q3x + 12.0
        rx3 = lx3 + half_w + 10.0
        by3 = top3_y + 8.0
        bh3 = top3_h - 16.0

        # Trai: Mat cat chi tiet khau day 16mm -> 38x8mm
        out << %(<rect x="#{format('%.1f', lx3)}" y="#{format('%.1f', by3)}" width="#{format('%.1f', half_w)}" height="#{format('%.1f', bh3)}" fill="#fffbeb" stroke="#d97706" stroke-width="0.9"/>)
        out << %(<text x="#{format('%.1f', lx3 + half_w * 0.5)}" y="#{format('%.1f', by3 + 12.0)}" text-anchor="middle" font-size="7.6" font-weight="800" fill="#9a3412">CHI TIẾT KHẤU ĐÁY LEGRABOX 16mm</text>)
        pb_x0 = lx3 + 18.0
        pb_w  = half_w - 36.0
        pb_y0 = by3 + 22.0
        pb_h  = 24.0
        pb_rw = pb_w * 0.24
        pb_rh = pb_h * 0.5
        pts_d3 = [
          [pb_x0, pb_y0], [pb_x0 + pb_w, pb_y0],
          [pb_x0 + pb_w, pb_y0 + pb_rh], [pb_x0 + pb_w - pb_rw, pb_y0 + pb_rh],
          [pb_x0 + pb_w - pb_rw, pb_y0 + pb_h], [pb_x0 + pb_rw, pb_y0 + pb_h],
          [pb_x0 + pb_rw, pb_y0 + pb_rh], [pb_x0, pb_y0 + pb_rh]
        ].map { |px, py| "#{format('%.1f', px)},#{format('%.1f', py)}" }.join(" ")
        out << %(<polygon points="#{pts_d3}" fill="#fde68a" stroke="#78350f" stroke-width="1.2"/>)
        out << %(<rect x="#{format('%.1f', pb_x0)}" y="#{format('%.1f', pb_y0 + pb_rh)}" width="#{format('%.1f', pb_rw)}" height="#{format('%.1f', pb_rh)}" fill="#fecaca" stroke="#dc2626" stroke-width="0.9" stroke-dasharray="2,1.5"/>)
        out << %(<rect x="#{format('%.1f', pb_x0 + pb_w - pb_rw)}" y="#{format('%.1f', pb_y0 + pb_rh)}" width="#{format('%.1f', pb_rw)}" height="#{format('%.1f', pb_rh)}" fill="#fecaca" stroke="#dc2626" stroke-width="0.9" stroke-dasharray="2,1.5"/>)
        out << %(<text x="#{format('%.1f', lx3 + half_w * 0.5)}" y="#{format('%.1f', pb_y0 + pb_h + 13.0)}" text-anchor="middle" font-size="7.2" font-weight="700" fill="#dc2626">Phay mặt dưới 2 bên: Rộng 38 × Sâu 8mm</text>)
        out << %(<text x="#{format('%.1f', lx3 + half_w * 0.5)}" y="#{format('%.1f', pb_y0 + pb_h + 25.0)}" text-anchor="middle" font-size="6.9" fill="#334155">Đáy 16mm còn dày 8mm tại mép • Dài NL−10=#{fmt_mm(d_box)}</text>)

        # Phai: Khoan mat sau canh ZF7 / ZSF
        out << %(<rect x="#{format('%.1f', rx3)}" y="#{format('%.1f', by3)}" width="#{format('%.1f', half_w)}" height="#{format('%.1f', bh3)}" fill="#f8fafc" stroke="#334155" stroke-width="0.9"/>)
        [rx3 + 18.0, rx3 + half_w - 18.0].each do |hx3|
          out << %(<circle cx="#{format('%.1f', hx3)}" cy="#{format('%.1f', by3 + bh3 * 0.38)}" r="3.4" fill="#fee2e2" stroke="#dc2626" stroke-width="1.1"/>)
          out << %(<circle cx="#{format('%.1f', hx3)}" cy="#{format('%.1f', by3 + bh3 * 0.68)}" r="3.4" fill="#fee2e2" stroke="#dc2626" stroke-width="1.1"/>)
        end
        out << %(<text x="#{format('%.1f', rx3 + half_w * 0.5)}" y="#{format('%.1f', by3 + 13.0)}" text-anchor="middle" font-size="7.6" font-weight="800" fill="#0f172a">KHOAN CÁNH ZF7#{lg_p[:code]}70E2 / ZSF</text>)
        out << %(<text x="#{format('%.1f', rx3 + half_w * 0.5)}" y="#{format('%.1f', by3 + bh3 * 0.45)}" text-anchor="middle" font-size="7.1" fill="#dc2626">Tâm ngang: 14+FA • Pitch 32mm</text>)
        out << %(<text x="#{format('%.1f', rx3 + half_w * 0.5)}" y="#{format('%.1f', by3 + bh3 * 0.66)}" text-anchor="middle" font-size="7.1" fill="#dc2626">Mũi Ø10×12mm • Y=51+trùm dưới</text>)
        out << %(<text x="#{format('%.1f', rx3 + half_w * 0.5)}" y="#{format('%.1f', by3 + bh3 - 6.0)}" text-anchor="middle" font-size="6.9" fill="#334155">Hậu 16mm hệ #{lg_p[:code]}: Cao #{fmt_mm(lg_p[:back_h])}mm</text>)
      else
        bx3 = q3x + 30.0
        by3 = top3_y + 12.0
        bw3 = qw - 60.0
        bh3 = top3_h - 24.0
        out << %(<rect x="#{format('%.1f', bx3)}" y="#{format('%.1f', by3)}" width="#{format('%.1f', bw3)}" height="#{format('%.1f', bh3)}" fill="#f8fafc" stroke="#334155" stroke-width="1.1"/>)
        [bx3 + 28.0, bx3 + bw3 - 28.0].each do |hx3|
          out << %(<circle cx="#{format('%.1f', hx3)}" cy="#{format('%.1f', by3 + bh3 * 0.35)}" r="3.8" fill="#fee2e2" stroke="#dc2626" stroke-width="1.2"/>)
          out << %(<circle cx="#{format('%.1f', hx3)}" cy="#{format('%.1f', by3 + bh3 * 0.68)}" r="3.8" fill="#fee2e2" stroke="#dc2626" stroke-width="1.2"/>)
        end
        out << %(<text x="#{format('%.1f', bx3 + bw3 * 0.5)}" y="#{format('%.1f', by3 + bh3 * 0.34)}" text-anchor="middle" font-size="8.2" font-weight="800" fill="#0f172a">KHOAN MẶT SAU CÁNH — BAS BLUM ZSF.35A2</text>)
        out << %(<text x="#{format('%.1f', bx3 + bw3 * 0.5)}" y="#{format('%.1f', by3 + bh3 * 0.56)}" text-anchor="middle" font-size="7.6" fill="#dc2626">Tâm ngang: 14 + FA (trùm cạnh) • Pitch đứng: 32mm • Mũi Ø10 × sâu 12mm</text>)
        out << %(<text x="#{format('%.1f', bx3 + bw3 * 0.5)}" y="#{format('%.1f', by3 + bh3 * 0.78)}" text-anchor="middle" font-size="7.5" fill="#334155">Đáy 16mm = LW−75 × NL−24 • Hậu 16mm = LW−87 × (H−16mm)</text>)
      end

      # Nua duoi Q3: So do lo bat ray System 32 tren mat trong Hoi tu (NL 500 vs NL 300!)
      bot3_y = q3y + 24.0 + top3_h + 6.0
      bot3_h = qh - 32.0 - top3_h - 6.0
      out << %(<line x1="#{format('%.1f', q3x + 8.0)}" y1="#{format('%.1f', bot3_y - 3.0)}" x2="#{format('%.1f', q3x + qw - 8.0)}" y2="#{format('%.1f', bot3_y - 3.0)}" stroke="#cbd5e1" stroke-width="0.9"/>)
      side_holes = (dspec[:holes] || []).select { |h| h["panel"] == "both_sides" }
      z_rail_mm  = side_holes.first ? side_holes.first["z"].to_f : z_rail_spec
      out << %(<text x="#{format('%.1f', q3x + 12.0)}" y="#{format('%.1f', bot3_y + 11.0)}" font-size="7.8" font-weight="800" fill="#1e3a8a">KHOAN HỒI SYSTEM 32 (NL=#{nl_i}mm • Ø5×12 • Z=#{fmt_mm(z_rail_mm)}mm [min #{fmt_mm(z_rail_min)}] • LT min=#{fmt_mm(lt_min)}mm)</text>)

      rx0 = q3x + 28.0
      rx1 = q3x + qw - 24.0
      ry_rail = bot3_y + bot3_h * 0.54
      max_y_mm = [st, nl + 40.0].max
      out << %(<rect x="#{format('%.1f', rx0)}" y="#{format('%.1f', ry_rail - 12.0)}" width="#{format('%.1f', rx1 - rx0)}" height="24.0" rx="2" fill="#f1f5f9" stroke="#475569" stroke-width="1"/>)
      out << %(<line x1="#{format('%.1f', rx0)}" y1="#{format('%.1f', ry_rail - 18.0)}" x2="#{format('%.1f', rx0)}" y2="#{format('%.1f', ry_rail + 18.0)}" stroke="#dc2626" stroke-width="1.4"/>)
      out << %(<text x="#{format('%.1f', rx0)}" y="#{format('%.1f', ry_rail + 28.0)}" font-size="7.0" font-weight="700" fill="#dc2626">Y=0 (Mép trước)</text>)
      side_holes.each_with_index do |h, hi|
        hy_mm = h["y"].to_f
        hx_px = rx0 + (hy_mm / max_y_mm) * (rx1 - rx0)
        out << %(<circle cx="#{format('%.1f', hx_px)}" cy="#{format('%.1f', ry_rail)}" r="3.2" fill="#ffffff" stroke="#1d4ed8" stroke-width="1.4"/>)
        lbl_y = hi.even? ? (ry_rail - 16.0) : (ry_rail + 22.0)
        out << %(<text x="#{format('%.1f', hx_px)}" y="#{format('%.1f', lbl_y)}" text-anchor="middle" font-size="7.1" font-weight="700" fill="#1e3a8a">#{fmt_mm(hy_mm)}</text>)
      end

      # ===================== QUAD 4: BANG CAT VAN & MA PHU KIEN BLUM =====================
      ty4 = q4y + 28.0
      tx4 = q4x + 10.0
      tw4 = qw - 20.0
      out << %(<rect x="#{format('%.1f', tx4)}" y="#{format('%.1f', ty4)}" width="#{format('%.1f', tw4)}" height="22" rx="3" fill="#fff7ed" stroke="#fdba74" stroke-width="0.9"/>)
      out << %(<text x="#{format('%.1f', tx4 + 8.0)}" y="#{format('%.1f', ty4 + 14.0)}" font-size="7.8" font-weight="800" fill="#9a3412">#{xml_esc(fam_title)}  •  SL: #{s[:nk_cnt]} ngăn  •  NL=#{nl_i}mm</text>)

      rows4 = []
      if is_concealed
        rows4 << ["Thành Trái / Phải (#{fmt_mm(dv_nk)}mm)", "#{fmt_mm(d_box)} × #{fmt_mm(bh)} mm", "SL: #{s[:nk_cnt] * 2} • SKL = NL−10 (Ván chuẩn 16mm)"]
        rows4 << ["Thành Trước / Hậu (#{fmt_mm(dv_nk)}mm)", "#{fmt_mm(skw_mm)} × #{fmt_mm(bh)} mm", "Hậu phủ xuống 13mm • Khấu #{fmt_mm(nw_mm)}×#{fmt_mm(nh_mm)} + Ø6@Z=#{fmt_mm(pin_z_bot)}"]
        rows4 << ["Đáy hộp gỗ #{fmt_mm(db_nk)}mm (Thụt 13)", "#{fmt_mm(skw_mm)} × #{fmt_mm([d_box - 2.0 * dv_nk, 40.0].max)} mm", "Ván chuẩn #{fmt_mm(db_nk)}mm • Thụt lên #{fmt_mm(recess)}mm chứa ray"]
        rows4 << ["Ray âm Blum (Chuẩn 500/300)", dspec[:runner_code], "NL=#{nl_i}mm • Z=#{fmt_mm(z_rail_mm)}mm (min #{fmt_mm(z_rail_min)}) • LT min=#{fmt_mm(lt_min)}mm"]
        rows4 << ["Khóa đáy hộp Blum (Cam)", is_movento ? "T51.7601 + 298.7601" : "T51.1700.04", is_movento ? "Chỉnh 4D (Cao/Ngang/Nghiêng/Sâu)" : "Chỉnh cao +3mm (Trái+Phải)"]
        rows4 << ["Bas chỉnh mặt cánh", "295.1000", "Căn khe mặt cánh 2D (±2mm)"]
        rows4 << ["Thanh ổn định ngang đáy", use_stab ? "#{stab_code} (#{fmt_mm(shaft_cut)}mm)" : "Không kích hoạt", use_stab ? "Trục cắt LW−#{fmt_mm(stab_ded)}mm • Chống lắc tủ rộng" : "Khuyên bật khi rộng ≥600mm (#{stab_code})"]
        rows4 << ["Nhấn mở TIP-ON BLUMOTION", dspec[:tipon_on] ? "#{tp_code} + T60.1125W" : "BLUMOTION tiêu chuẩn", dspec[:tipon_on] ? "Thanh đồng bộ LW−267 = #{fmt_mm(tp_sync_cut)}mm" : "Giảm chấn tích hợp sẵn trong ray"]
      elsif is_legrabox
        rows4 << ["Đáy hộp gỗ 16mm (KHẤU ĐÁY)", "#{fmt_mm([w_lot - 35.0, 60.0].max)} × #{fmt_mm(d_box)} mm", "LW−35 × NL−10 • Khấu đáy 38×8mm × 2 bên"]
        rows4 << ["Thành hậu gỗ 16mm", "#{fmt_mm([w_lot - 38.0, 50.0].max)} × #{fmt_mm(lg_p[:back_h])} mm", "Hệ #{lg_p[:code]} (LW−38 × #{fmt_mm(lg_p[:back_h])}mm)"]
        rows4 << ["Ray tủ Blum LEGRABOX", dspec[:runner_code], "NL=#{nl_i}mm (Chuẩn 500/300) • Z=#{fmt_mm(z_rail_mm)}mm (min 38) • #{dspec[:load_kg]}"]
        rows4 << ["Thành thép mảnh 12.8mm", "770#{lg_p[:code]}#{nl_i}2S (Orion Grey)", "Cao #{fmt_mm(lg_p[:side_h])}mm • Hở ngoài 6.2mm"]
        rows4 << ["Bas bắt mặt cánh", "ZF7#{lg_p[:code]}70E2 / ZSF.35A2", "Khoan cánh 14+FA • Y=51+trùm dưới • Ø10×12"]
        rows4 << ["Bas bắt hậu gỗ", "ZB7#{lg_p[:code]}000S (Trái + Phải)", "Liên kết hậu gỗ 16mm & thành thép 12.8mm"]
        rows4 << ["Nhấn mở TIP-ON BLUMOTION", dspec[:tipon_on] ? "#{tp_code} + T60.1125W" : "BLUMOTION S tiêu chuẩn", dspec[:tipon_on] ? "Thanh đồng bộ LW−267 = #{fmt_mm(tp_sync_cut)}mm" : "Giảm chấn đồng bộ tích hợp"]
      else
        rows4 << ["Đáy hộp gỗ 16mm", "#{fmt_mm([w_lot - 75.0, 60.0].max)} × #{fmt_mm(d_box)} mm", "Công thức chuẩn Blum: LW−75 × NL−24"]
        rows4 << ["Thành hậu gỗ 16mm", "#{fmt_mm([w_lot - 87.0, 50.0].max)} × #{fmt_mm([bh - db_nk, 40.0].max)} mm", "Công thức chuẩn Blum: LW−87"]
        rows4 << ["Ray TANDEMBOX Antaro", dspec[:runner_code], "NL=#{nl_i}mm (Chuẩn 500/300) • Z=#{fmt_mm(z_rail_mm)}mm (min 33) • #{dspec[:load_kg]}"]
        rows4 << ["Bas cánh + Bas hậu", "ZSF.35A2 + Z30B", "Kèm thành kim loại & lan can tròn"]
      end

      ry4 = ty4 + 28.0
      row_h4 = 24.0
      c1_w = tw4 * 0.34
      c2_w = tw4 * 0.30
      out << %(<rect x="#{format('%.1f', tx4)}" y="#{format('%.1f', ry4)}" width="#{format('%.1f', tw4)}" height="19" fill="#0f172a"/>)
      out << %(<text x="#{format('%.1f', tx4 + 6)}" y="#{format('%.1f', ry4 + 13)}" font-size="7.6" font-weight="800" fill="#ffffff">HẠNG MỤC / PHỤ KIỆN</text>)
      out << %(<text x="#{format('%.1f', tx4 + c1_w + 6)}" y="#{format('%.1f', ry4 + 13)}" font-size="7.6" font-weight="800" fill="#ffffff">KÍCH THƯỚC / MÃ BLUM</text>)
      out << %(<text x="#{format('%.1f', tx4 + c1_w + c2_w + 6)}" y="#{format('%.1f', ry4 + 13)}" font-size="7.6" font-weight="800" fill="#ffffff">GHI CHÚ LẮP ĐẶT &amp; GIA CÔNG</text>)
      ry4 += 19.0

      rows4.each_with_index do |(col1, col2, col3), ridx|
        bg = ridx.even? ? "#ffffff" : "#f8fafc"
        out << %(<rect x="#{format('%.1f', tx4)}" y="#{format('%.1f', ry4)}" width="#{format('%.1f', tw4)}" height="#{format('%.1f', row_h4)}" fill="#{bg}" stroke="#e2e8f0" stroke-width="0.7"/>)
        out << %(<line x1="#{format('%.1f', tx4 + c1_w)}" y1="#{format('%.1f', ry4)}" x2="#{format('%.1f', tx4 + c1_w)}" y2="#{format('%.1f', ry4 + row_h4)}" stroke="#e2e8f0" stroke-width="0.7"/>)
        out << %(<line x1="#{format('%.1f', tx4 + c1_w + c2_w)}" y1="#{format('%.1f', ry4)}" x2="#{format('%.1f', tx4 + c1_w + c2_w)}" y2="#{format('%.1f', ry4 + row_h4)}" stroke="#e2e8f0" stroke-width="0.7"/>)
        out << %(<text x="#{format('%.1f', tx4 + 6)}" y="#{format('%.1f', ry4 + 15)}" font-size="7.5" font-weight="700" fill="#0f172a">#{xml_esc(col1)}</text>)
        out << %(<text x="#{format('%.1f', tx4 + c1_w + 6)}" y="#{format('%.1f', ry4 + 15)}" font-size="7.5" font-weight="800" fill="#c2410c">#{xml_esc(col2)}</text>)
        out << %(<text x="#{format('%.1f', tx4 + c1_w + c2_w + 6)}" y="#{format('%.1f', ry4 + 15)}" font-size="7.2" fill="#334155">#{xml_esc(col3)}</text>)
        ry4 += row_h4
      end

      out.join("\n")
    end)
  end

  def render_arch_plan_cad_sheet(plan_cfg, opts, sheet_no, total_sheets)
    title = "MẶT BẰNG KIẾN TRÚC BẾP (HATCH VẬT LIỆU & CỬA ĐI / CỬA SỔ)"
    sub   = "Dựng từ NB Plan Builder V#{VERSION} — Tường #{plan_cfg['wall_hatch']} • Sàn #{plan_cfg['floor_hatch']} • #{(plan_cfg['openings'] || []).size} chi tiết cửa/cột"
    wrap_cad_sheet(opts, sheet_no, total_sheets, title, sub, lambda do |cx, cy, cw, ch|
      inner_svg = render_plan_builder_plan_svg(plan_cfg, cw, ch)
      # Nhung truc tiep <svg> con vao vung ve cua khung ten CAD 2D NB
      inner_svg.sub(%r{<svg\b}, %(<svg x="#{format('%.1f', cx)}" y="#{format('%.1f', cy)}" width="#{format('%.1f', cw)}" height="#{format('%.1f', ch)}"))
    end)
  end

  # ==============================================================================
  # 9. XUAT HTML + VECTOR SVG (IN PDF A3/A4 NGANG)
  # ==============================================================================
  def generate_drawing_html(specs, opts = {})
    cfg = DRAWING_DEFAULTS.merge(opts || {})
    dtype = cfg["drawing_type"].to_s
    dtype = "both" unless %w[assembly technical both].include?(dtype)
    sheets_html = []

    saved_plan = nil
    if defined?(Sketchup) && Sketchup.active_model && Sketchup.active_model.respond_to?(:get_attribute) && defined?(DICT_PLAN)
      raw_p = Sketchup.active_model.get_attribute(DICT_PLAN, "plan_json", "").to_s
      if !raw_p.empty?
        parsed_p = JSON.parse(raw_p) rescue nil
        saved_plan = parsed_p if parsed_p.is_a?(Hash) && respond_to?(:render_plan_builder_plan_svg)
      end
    end

    has_blum_drawer_fn = lambda do |s|
      next false unless s && s[:nk_cnt].to_i >= 1 && !s[:has_pk]
      cfg_s   = s[:cfg] || {}
      chw_s   = respond_to?(:resolve_custom_hw_for_cabinet) ? resolve_custom_hw_for_cabinet(cfg_s) : nil
      dspec_s = respond_to?(:resolve_drawer_slide_spec) ? resolve_drawer_slide_spec(cfg_s, s[:sauthung], s[:day_van], chw_s) : nil
      dspec_s && respond_to?(:blum_drawer_slide?) && blum_drawer_slide?(dspec_s)
    end

    sheet_jobs = []
    if dtype == "assembly"
      specs.each do |s|
        sheet_jobs << [:assembly_4quad, s] if cfg["include_carcass"]
        sheet_jobs << [:gable, s]          if cfg["include_gable"]
        sheet_jobs << [:blum_drawer, s]    if cfg["include_carcass"] && has_blum_drawer_fn.call(s)
      end
      sheet_jobs << [:bom, nil] if cfg["include_bom"]
    elsif dtype == "technical"
      if cfg["include_overview"]
        sheet_jobs << [:arch_plan, saved_plan] if saved_plan
        sheet_jobs << [:tech_plan, nil]
        sheet_jobs << [:tech_elev, nil]
      end
      if cfg["include_carcass"]
        specs.each do |s|
          sheet_jobs << [:carcass, s]
          sheet_jobs << [:blum_drawer, s] if has_blum_drawer_fn.call(s)
        end
      end
      sheet_jobs << [:bom, nil] if cfg["include_bom"]
    else
      if cfg["include_overview"]
        sheet_jobs << [:arch_plan, saved_plan] if saved_plan
        sheet_jobs << [:tech_plan, nil]
        sheet_jobs << [:tech_elev, nil]
      end
      specs.each do |s|
        sheet_jobs << [:assembly_4quad, s] if cfg["include_carcass"]
        sheet_jobs << [:gable, s]          if cfg["include_gable"]
        sheet_jobs << [:carcass, s]        if cfg["include_carcass"]
        sheet_jobs << [:blum_drawer, s]    if cfg["include_carcass"] && has_blum_drawer_fn.call(s)
      end
      sheet_jobs << [:bom, nil] if cfg["include_bom"]
    end
    total = sheet_jobs.size

    sheet_jobs.each_with_index do |(kind, s), idx|
      sno = idx + 1
      case kind
      when :arch_plan
        sheets_html << %(<section class="print-page" data-sheet="#{sno}">#{render_arch_plan_cad_sheet(s, cfg, sno, total)}</section>)
      when :tech_plan
        sheets_html << %(<section class="print-page" data-sheet="#{sno}">#{render_tech_plan_sheet(specs, cfg, sno, total)}</section>)
      when :tech_elev
        sheets_html << %(<section class="print-page" data-sheet="#{sno}">#{render_tech_elevation_sheet(specs, cfg, sno, total)}</section>)
      when :assembly_4quad
        sheets_html << %(<section class="print-page" data-sheet="#{sno}">#{render_assembly_4quad_sheet(s, cfg, sno, total)}</section>)
      when :overview
        sheets_html << %(<section class="print-page" data-sheet="#{sno}">#{render_overview_sheet(specs, cfg, sno, total)}</section>)
      when :carcass
        sheets_html << %(<section class="print-page" data-sheet="#{sno}">#{render_carcass_4quad_sheet(s, cfg, sno, total)}</section>)
      when :gable
        sheets_html << %(<section class="print-page" data-sheet="#{sno}">#{render_gable_cnc_sheet(s, cfg, sno, total)}</section>)
      when :blum_drawer
        sheets_html << %(<section class="print-page" data-sheet="#{sno}">#{render_blum_drawer_detail_sheet(s, cfg, sno, total)}</section>)
      when :bom
        sheets_html << render_bom_html_page(specs, cfg, sno, total)
      end
    end

    type_title = case dtype
                 when "assembly"  then "BẢN KẾT CẤU THÙNG TỦ LẮP RÁP (KHÔNG CÁNH)"
                 when "technical" then "BẢN VẼ KỸ THUẬT (CÓ CÁNH)"
                 else                  "HỒ SƠ ĐẦY ĐỦ 2 LOẠI (KẾT CẤU LẮP RÁP & BẢN VẼ KỸ THUẬT)"
                 end
    type_meta = case dtype
                when "assembly"  then "Loại 1: Shop Drawing 4 ô không cánh + Phân rã Hồi CNC + BOM"
                when "technical" then "Loại 2: Mặt bằng + Mặt đứng (có cánh & nét đứt chiều mở) + BVKT"
                else                  "Gồm Loại 1 (Kết cấu lắp ráp) + Loại 2 (Bản vẽ kỹ thuật có cánh)"
                end

    paper_css = (cfg["paper"].to_s.upcase == "A4") ? "A4 landscape" : "A3 landscape"
    <<~HTML
      <!DOCTYPE html>
      <html lang="vi">
      <head>
      <meta charset="UTF-8">
      <title>#{xml_esc(cfg['project_name'])} — #{type_title}</title>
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
            <h1>📐 #{xml_esc(cfg['project_name'])} — #{type_title} (#{total} TỜ)</h1>
            <div class="meta">#{type_meta} • Khổ #{xml_esc(cfg['paper'])} Ngang • #{specs.size} khoang tủ • NB Tủ Bếp Pro V#{VERSION}</div>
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

  # ==============================================================================
  # 10. XUAT AUTOCAD DXF 2D (AC1009, 1:1 mm) — CHIEU CANH 3D THAT + LAYER DOOR_SWING (DASHED)
  # ==============================================================================
  def generate_dxf_2d(specs, opts = {})
    cfg = DRAWING_DEFAULTS.merge(opts || {})
    show_sw = (cfg["show_door_swing"] != false)
    lines = [
      "0", "SECTION", "2", "HEADER",
      "9", "$ACADVER", "1", "AC1009",
      "9", "$INSUNITS", "70", "4",
      "0", "ENDSEC",
      "0", "SECTION", "2", "TABLES",
      # Bang kieu net LTYPE (CONTINUOUS + DASHED cho chieu mo canh)
      "0", "TABLE", "2", "LTYPE", "70", "2",
      "0", "LTYPE", "2", "CONTINUOUS", "70", "0", "3", "Solid line", "72", "65", "73", "0", "40", "0.0",
      "0", "LTYPE", "2", "DASHED", "70", "0", "3", "Dashed __ __ __", "72", "65", "73", "2", "40", "24.0", "49", "16.0", "49", "-8.0",
      "0", "ENDTAB",
      # Bang Layer chuan CAD 2D NB
      "0", "TABLE", "2", "LAYER", "70", "8"
    ]
    [
      ["CARCASS",    7, "CONTINUOUS"],
      ["DOORS",      3, "CONTINUOUS"],
      ["DOOR_SWING", 5, "DASHED"],
      ["MOLDINGS",   6, "CONTINUOUS"],
      ["HARDWARE",   8, "CONTINUOUS"],
      ["CUTOUTS",    1, "CONTINUOUS"],
      ["CNC_HOLES",  1, "CONTINUOUS"],
      ["TEXT",       7, "CONTINUOUS"]
    ].each do |lname, col, lt|
      lines.concat(["0", "LAYER", "2", lname, "70", "0", "62", col.to_s, "6", lt])
    end
    lines.concat(["0", "ENDTAB", "0", "ENDSEC", "0", "SECTION", "2", "ENTITIES"])

    add_line = lambda do |layer, x1, y1, x2, y2, ltype = nil|
      lines.concat(["0", "LINE", "8", layer])
      lines.concat(["6", ltype]) if ltype
      lines.concat(["10", x1.round(2).to_s, "20", y1.round(2).to_s, "30", "0.0",
                    "11", x2.round(2).to_s, "21", y2.round(2).to_s, "31", "0.0"])
    end
    add_text = lambda do |layer, x, y, h, txt|
      safe = txt.to_s.gsub(/[\r\n]+/, " ")
      lines.concat(["0", "TEXT", "8", layer, "10", x.round(2).to_s, "20", y.round(2).to_s, "30", "0.0", "40", h.round(2).to_s, "1", safe])
    end

    cat_to_layer = lambda do |cat|
      case cat
      when :door, :door_glass, :door_handle then "DOORS"
      when :cnc, :door_cnc                  then "CNC_HOLES"
      when :molding                         then "MOLDINGS"
      when :hardware, :leg                  then "HARDWARE"
      else                                       "CARCASS"
      end
    end

    emit_projected_edges = lambda do |geom, view_type, ox, oy|
      basis = projection_basis(view_type)
      fn = basis[:fn]
      seen = {}
      src_edges = geom[:edges]
      if src_edges.empty? && geom[:faces].any?
        src_edges = []
        geom[:faces].each do |f|
          n = f[:pts].size
          n.times { |i| src_edges << { p1: f[:pts][i], p2: f[:pts][(i + 1) % n], cat: f[:cat] } }
        end
      end
      min_u = Float::INFINITY; min_v = Float::INFINITY
      proj = src_edges.map do |ed|
        u1, v1, _ = fn.call(*ed[:p1])
        u2, v2, _ = fn.call(*ed[:p2])
        min_u = u1 if u1 < min_u; min_u = u2 if u2 < min_u
        min_v = v1 if v1 < min_v; min_v = v2 if v2 < min_v
        [u1, v1, u2, v2, ed[:cat]]
      end
      return [0.0, 0.0, fn] unless min_u.finite?
      max_u = min_u; max_v = min_v
      proj.each do |u1, v1, u2, v2, cat|
        max_u = u1 if u1 > max_u; max_u = u2 if u2 > max_u
        max_v = v1 if v1 > max_v; max_v = v2 if v2 > max_v
        next if ((u1 - u2)**2 + (v1 - v2)**2) < 0.25
        a = [(u1 * 2.0).round, (v1 * 2.0).round]
        b = [(u2 * 2.0).round, (v2 * 2.0).round]
        key = (a <=> b) <= 0 ? [a, b] : [b, a]
        next if seen[key]
        seen[key] = true
        add_line.call(cat_to_layer.call(cat), ox + (u1 - min_u), oy + (v1 - min_v), ox + (u2 - min_u), oy + (v2 - min_v))
      end
      [min_u, min_v, fn, max_u - min_u, max_v - min_v]
    end

    dtype = cfg["drawing_type"].to_s
    hide_doors_dxf = (dtype == "assembly")
    cursor_y = 0.0
    specs.each do |s|
      geom_all = s[:geom_local] || extract_cabinet_3d_geometry(s[:inst], s[:cfg], world: false)
      geom_front = hide_doors_dxf ? filter_geometry(geom_all, exclude_re: /\ACanh_/i) : geom_all
      geom_front = geom_all if geom_front[:faces].empty?
      rw = s[:rong]; ch = s[:cao]; sp = s[:saupb]

      # 1. Mat dung (chieu that 3D -> 2D) + net dut chieu mo canh tren layer DOOR_SWING (DASHED)
      mu, mv, fn_f, span_w, span_h = emit_projected_edges.call(geom_front, :front, 0.0, cursor_y)
      tag_dxf = hide_doors_dxf ? "KET CAU THUNG (KHONG CANH)" : s[:kieu_mo_label]
      add_text.call("TEXT", 0.0, cursor_y + [span_h.to_f, ch].max + 45.0, 26.0,
                    "##{s[:index]} #{s[:name]} (#{fmt_mm(rw)}x#{fmt_mm(sp)}x#{fmt_mm(ch)}) - #{tag_dxf}")

      if !hide_doors_dxf && show_sw && geom_all[:doors].any?
        geom_all[:doors].each do |d|
          q = d[:quad].map { |pt| u, v, _ = fn_f.call(*pt); [u - mu, cursor_y + (v - mv)] }
          bl, br, tr, tl = q[0], q[1], q[2], q[3]
          next if Math.hypot(br[0] - bl[0], br[1] - bl[1]) < 20.0 || Math.hypot(tl[0] - bl[0], tl[1] - bl[1]) < 20.0
          case d[:swing]
          when :left
            # Mo trai (ban le trai) -> mui ten huong SANG TRAI (<)
            ml = [(bl[0] + tl[0]) * 0.5, (bl[1] + tl[1]) * 0.5]
            add_line.call("DOOR_SWING", tr[0], tr[1], ml[0], ml[1], "DASHED")
            add_line.call("DOOR_SWING", ml[0], ml[1], br[0], br[1], "DASHED")
          when :right
            # Mo phai (ban le phai) -> mui ten huong SANG PHAI (>)
            mr = [(br[0] + tr[0]) * 0.5, (br[1] + tr[1]) * 0.5]
            add_line.call("DOOR_SWING", tl[0], tl[1], mr[0], mr[1], "DASHED")
            add_line.call("DOOR_SWING", mr[0], mr[1], bl[0], bl[1], "DASHED")
          when :lift_up
            # Canh lat -> mui ten huong LEN TREN (^)
            mt = [(tl[0] + tr[0]) * 0.5, (tl[1] + tr[1]) * 0.5]
            add_line.call("DOOR_SWING", bl[0], bl[1], mt[0], mt[1], "DASHED")
            add_line.call("DOOR_SWING", mt[0], mt[1], br[0], br[1], "DASHED")
          when :drawer
            # Ngan keo -> Dau X (2 duong cheo net dut)
            add_line.call("DOOR_SWING", bl[0], bl[1], tr[0], tr[1], "DASHED")
            add_line.call("DOOR_SWING", tl[0], tl[1], br[0], br[1], "DASHED")
          end
        end
      end

      # 2. Mat cat B-B (an Hoi_Trai de thay nguyen ket cau thung SketchUp)
      sec_x = [span_w.to_f, rw].max + 300.0
      geom_sec = filter_geometry(geom_all, exclude_re: /\A(Hoi_Trai|Op_Hoi_Trai)\z/i)
      _, _, _, sec_w, _ = emit_projected_edges.call(geom_sec, :section_right, sec_x, cursor_y)
      add_text.call("TEXT", sec_x, cursor_y + [span_h.to_f, ch].max + 45.0, 24.0, "MAT CAT B-B (KET CAU THUC SKETCHUP)")

      # 3. Hoi Trai CNC (chieu that Hoi_Trai)
      gx = sec_x + [sec_w.to_f, sp].max + 300.0
      geom_hl = filter_geometry(geom_all, include_re: /\A(Hoi_Trai|Hoi_Truoc_Trai|De_BL_Trai|.*Lo_CNC_Blum_Trai|.*Lo_CNC_Piston_Trai|.*Piston_Trai|.*Hop_Blum_Trai)/i)
      _, _, _, hl_w, _ = emit_projected_edges.call(geom_hl, :gable_left, gx, cursor_y)
      add_text.call("TEXT", gx, cursor_y + [span_h.to_f, ch].max + 45.0, 24.0, "HOI TRAI CNC (CHIEU THUC)")

      # 4. Mat Day & Chan nhua (chieu that Day_* + Chan_*)
      bx = gx + [hl_w.to_f, s[:sauhoi]].max + 300.0
      geom_bot = filter_geometry(geom_all, include_re: /\A(Day_|Chan_|Phao_Chan|Vach_Bit)/i)
      emit_projected_edges.call(geom_bot, :bottom, bx, cursor_y)
      add_text.call("TEXT", bx, cursor_y + [s[:sauthung], sp].max + 45.0, 24.0, "MAT DAY & CHAN NHUA (CHIEU THUC)")

      cursor_y -= ([ch, sp].max + 450.0)
    end

    lines.concat(["0", "ENDSEC", "0", "EOF"])
    lines.join("\r\n") + "\r\n"
  end

  # ==============================================================================
  # 11. XUAT EXCEL CSV (UTF-8 BOM)
  # ==============================================================================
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

  # ==============================================================================
  # 12. DIALOG CAD 2D NB STUDIO TRONG SKETCHUP
  # ==============================================================================
  def drawing_studio_payload(opts = {})
    cfg = DRAWING_DEFAULTS.merge(opts || {})
    # Xem truoc luon dung vector_3d nhanh, muot (khong lam nhay khung nhin SketchUp)
    prev_cfg = cfg.merge("capture_mode" => "vector_3d")
    specs = collect_drawing_cabinets(cfg["scope"])
    sel_cnt = selected_nb_cabinets.size
    all_cnt = all_nb_cabinets.size
    preview_svg = ""
    if specs.any?
      dtype = cfg["drawing_type"].to_s
      preview_svg = if dtype == "assembly"
                      render_assembly_4quad_sheet(specs[0], prev_cfg, 1, 1)
                    elsif specs.size > 1 && cfg["include_overview"]
                      render_tech_elevation_sheet(specs, prev_cfg, 1, 1)
                    else
                      render_carcass_4quad_sheet(specs[0], prev_cfg, 1, 1)
                    end
    end
    auth_badge = respond_to?(:auth_badge_summary) ? auth_badge_summary : nil
    {
      version: VERSION,
      sel_count: sel_cnt,
      all_count: all_cnt,
      snapshot_supported: sketchup_snapshot_available?,
      auth: auth_badge,
      cabinets: specs.map do |s|
        {
          index: s[:index], name: s[:name], he_tu: s[:he_tu_label],
          dims: "#{fmt_mm(s[:rong])}×#{fmt_mm(s[:saupb])}×#{fmt_mm(s[:cao])}",
          ket_cau: s[:ket_cau_label], kieu_mo: s[:kieu_mo_label],
          door_mat: s[:door_mat_label], holes: s[:holes].size,
          panels_cnt: s[:bom][:panels].inject(0) { |sum, p| sum + p[:qty].to_i },
          doors_cnt:  s[:bom][:doors].inject(0)  { |sum, d| sum + d[:qty].to_i },
          faces_3d:   s[:geom_local] ? s[:geom_local][:faces].size : 0,
          doors_3d:   s[:geom_local] ? s[:geom_local][:doors].size : 0
        }
      end,
      preview_svg: preview_svg
    }
  end

  def show_drawing_studio
    if respond_to?(:ensure_feature_access!)
      return unless ensure_feature_access!("export_files", "Xuất Bản Vẽ Kỹ Thuật 2D (CAD 2D NB)") { show_drawing_studio }
    end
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
      dialog_title: "NB CAD 2D — Kết Cấu Lắp Ráp & Bản Vẽ Kỹ Thuật (V#{VERSION})",
      preferences_key: "NB_TuBep_Pro_Drawing2D_V49",
      scrollable: false,
      resizable: true,
      width: 1080,
      height: 780,
      left: 70,
      top: 45,
      style: UI::HtmlDialog::STYLE_DIALOG
    )
    @drawing_dialog.set_file(html_path)
    @drawing_dialog.add_action_callback("refresh_preview") do |_d, json_str|
      opts = JSON.parse(json_str.to_s) rescue {}
      push_drawing_payload(opts)
    end
    @drawing_dialog.add_action_callback("open_login") do |_d|
      show_login_dialog if respond_to?(:show_login_dialog)
    end
    @drawing_dialog.add_action_callback("export_drawing") do |_d, json_str|
      if respond_to?(:ensure_feature_access!)
        next unless ensure_feature_access!("export_files", "Xuất file Bản Vẽ 2D / DXF / BOM")
      end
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
      type_suffix = case opts["drawing_type"].to_s
                    when "assembly"  then "KET_CAU_LAP_RAP"
                    when "technical" then "BAN_VE_KY_THUAT"
                    else                  "HO_SO_DAY_DU_2_LOAI"
                    end
      ext_map = {
        "html" => ["HTML Vector Print-to-PDF|*.html||", "#{base}_#{type_suffix}.html"],
        "dxf"  => ["AutoCAD 2D DXF (1:1 mm)|*.dxf||", "#{base}_#{type_suffix}.dxf"],
        "csv"  => ["Excel BOM Cutlist CSV|*.csv||", "#{base}_BOM_NB.csv"]
      }
      _filter, def_name = ext_map[fmt] || ext_map["html"]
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
