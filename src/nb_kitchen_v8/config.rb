# frozen_string_literal: true
# ==============================================================================
# NB TỦ BẾP V8 — CẤU HÌNH TRUNG TÂM, PROFILE NHÔM, DANH MỤC CÁNH & KHẤU TỦ
# ==============================================================================

require 'json'

module NBKitchenV8
  module Config
    VERSION       = '8.0.0'
    GITHUB_OWNER  = 'buivietnam2002-ctrl'
    GITHUB_REPO   = 'nb-kitchen-sketchup'
    GITHUB_BRANCH = 'main'
    RAW_BASE_URL  = "https://raw.githubusercontent.com/#{GITHUB_OWNER}/#{GITHUB_REPO}/#{GITHUB_BRANCH}"

    DICT_NAME     = 'NB_Kitchen_V8'
    DC_DICT       = 'dynamic_attributes'

    # --------------------------------------------------------------------------
    # Hệ thống Layer (Tag) chuẩn CNC
    # --------------------------------------------------------------------------
    TAGS = [
      '01_Thung_Tu',
      '02_Hau_Tu',
      '03_Len_Chan',
      '03_Chan_Nhua',
      '04_Canh_Go',
      '04_Canh_Nhom',
      '04_Canh_Kinh',
      '05_Ngan_Keo',
      '06_Ban_Le_CNC',
      '07_Khau_Tu',
      '08_Phu_Kien_Tre'
    ].freeze

    # --------------------------------------------------------------------------
    # Bảng màu vật liệu mặc định
    # --------------------------------------------------------------------------
    MATERIALS = {
      thung:      ['NB_Thung_Tu',        [242, 240, 235], 1.0],
      hau:        ['NB_Hau_Tu',          [228, 226, 220], 1.0],
      chan:       ['NB_Len_Chan',        [85,  85,  90],  1.0],
      chan_nhua:  ['NB_Chan_Nhua_Den',   [28,  28,  30],  1.0],
      canh_go:    ['NB_Canh_Go',         [215, 195, 170], 1.0],
      nhom:       ['NB_Khung_Nhom',      [35,  37,  40],  1.0],
      kinh_kin:   ['NB_Kinh_Son_Kin',    [212, 206, 196], 1.0],
      kinh_trong: ['NB_Kinh_Trong_Khoi', [65,  85,  95],  0.45],
      ngan_keo:   ['NB_Ngan_Keo',        [230, 225, 215], 1.0],
      cnc:        ['NB_Lo_Ban_Le_CNC',   [210, 45,  45],  1.0],
      khau_box:   ['NB_Hop_Bit_Khau',    [235, 220, 200], 1.0],
      kim_khi:    ['NB_Phu_Kien_Inox',   [175, 182, 190], 1.0],
      blum_body:  ['NB_Tay_Nang_Blum',   [215, 220, 226], 1.0]
    }.freeze

    # --------------------------------------------------------------------------
    # Biên dạng mặt cắt thanh nhôm (dày 18mm) — đồng bộ chuẩn V7
    # --------------------------------------------------------------------------
    PROFILE_53 = [
      [0.0, 0.0], [0.0, 18.0], [2.0, 18.0], [2.0, 15.0], [53.0, 15.0], [53.0, 11.0],
      [51.90, 10.63], [51.72, 10.57], [50.48, 10.03], [49.29, 9.39], [48.15, 8.66],
      [47.08, 7.83], [46.09, 6.91], [45.17, 5.92], [44.34, 4.85], [43.61, 3.71],
      [42.97, 2.52], [42.43, 1.28], [42.37, 1.10], [42.0, 0.0]
    ].freeze

    PROFILE_20 = [
      [0.0, 0.0], [0.0, 18.0], [2.0, 18.0], [2.0, 15.0], [20.0, 15.0], [20.0, 0.0]
    ].freeze

    # --------------------------------------------------------------------------
    # Danh mục Loại tủ
    # --------------------------------------------------------------------------
    CABINET_TYPES = {
      1 => { code: 'base',  label: 'Tủ dưới (Base)',   default_w: 800, default_h: 790,  default_d: 580, default_leg: 100, default_xa: 1, default_door: 3 },
      2 => { code: 'upper', label: 'Tủ treo (Upper)',  default_w: 800, default_h: 700,  default_d: 350, default_leg: 0,   default_xa: 3, default_door: 8 },
      3 => { code: 'tall',  label: 'Tủ đứng (Tall)',   default_w: 600, default_h: 2200, default_d: 580, default_leg: 100, default_xa: 3, default_door: 1 }
    }.freeze

    # --------------------------------------------------------------------------
    # Danh mục Kiểu mở & Số cánh — Đồng bộ CAD 2D NB + Yêu cầu V8
    # --------------------------------------------------------------------------
    DOOR_TYPES = {
      0  => { code: 'no_door',          mech: 'none',   label: 'Không cánh (Khoang hở)',                 swing: 'Không cánh',             count: 0, split: :none, systems: [1, 2, 3] },
      1  => { code: '1_left',           mech: 'swing',  label: '1 cánh mở trái',                         swing: 'Mở Trái',                count: 1, split: :w,    systems: [1, 2, 3] },
      2  => { code: '1_right',          mech: 'swing',  label: '1 cánh mở phải',                         swing: 'Mở Phải',                count: 1, split: :w,    systems: [1, 2, 3] },
      3  => { code: '2_door',           mech: 'swing',  label: '2 cánh mở đôi (Đối xứng)',               swing: '1 Trái + 1 Phải',        count: 2, split: :w,    systems: [1, 2, 3] },
      4  => { code: 'drawer_1',         mech: 'drawer', label: 'Cánh ngăn kéo mở đơn (1 ngăn)',          swing: 'Trượt ray ngăn kéo đơn', count: 1, split: :h,    systems: [1, 3] },
      5  => { code: 'drawer_2',         mech: 'drawer', label: 'Ngăn kéo 2 tầng',                        swing: 'Trượt ray (2 tầng)',     count: 2, split: :h,    systems: [1, 3] },
      6  => { code: 'drawer_3',         mech: 'drawer', label: 'Ngăn kéo 3 tầng',                        swing: 'Trượt ray (3 tầng)',     count: 3, split: :h,    systems: [1, 3] },
      7  => { code: 'flip_1',           mech: 'lift',   label: 'Cánh lật mở đơn (1 cánh lật lên)',       swing: 'Lật lên (Piston/HK-S)',  count: 1, split: :h,    systems: [2, 3] },
      8  => { code: 'flip_2_blum',      mech: 'lift',   label: 'Cánh lật mở đôi — Tay nâng Blum HF',     swing: 'Lật đôi (Blum HF)',      count: 2, split: :h,    systems: [2] },
      9  => { code: 'flip_2_piston',    mech: 'lift',   label: 'Cánh lật mở đôi — Piston 2 tầng',        swing: 'Lật đôi (Piston 2 tầng)', count: 2, split: :h,   systems: [2] },
      10 => { code: 'combo_1drw_2door', mech: 'combo',  label: '1 ngăn kéo trên + 2 cánh mở dưới',       swing: '1 NK + 2 Cánh mở',       count: 3, split: :mix,  systems: [1] },
      11 => { code: 'drop_down',        mech: 'drop',   label: 'Cánh mở ngửa (Máy rửa bát âm tủ)',       swing: 'Mở ngửa xuống',          count: 1, split: :w,    systems: [1] }
    }.freeze

    DOOR_MATERIALS = {
      1 => { code: 'flat_wood',  label: 'Cánh gỗ phẳng (Melamine/Acrylic)' },
      2 => { code: 'bevel_45',   label: 'Cánh gỗ vát cạnh 45°' },
      3 => { code: 'alu_20',     label: 'Cánh kính khung nhôm 20mm' },
      4 => { code: 'alu_53',     label: 'Cánh kính khung nhôm bản 53mm' }
    }.freeze

    HANDLE_TYPES = {
      1 => { code: 'surface',    label: 'Tay nắm nổi (Khe đỉnh 0mm)',           top_gap: 0.0 },
      2 => { code: 'bevel_wood', label: 'Vát cạnh 45° — Khấu xà trước',         top_gap: 0.0 },
      3 => { code: 'profile_cj', label: 'Tay nắm âm chữ C / J (Khe đỉnh 25mm)', top_gap: 25.0 },
      4 => { code: 'push',       label: 'Nhấn mở Push-to-Open',                 top_gap: 0.0 }
    }.freeze

    JOINERY_TYPES = {
      1 => { label: 'Hồi trùm đáy — Hậu lọt lòng',  day_trum: false, back_mode: :inset },
      2 => { label: 'Hồi trùm đáy — Hậu phủ sau',   day_trum: false, back_mode: :cover_all },
      3 => { label: 'Hồi trùm đáy — Hậu âm rãnh',   day_trum: false, back_mode: :groove },
      4 => { label: 'Đáy trùm hồi — Hậu lọt lòng',  day_trum: true,  back_mode: :inset },
      5 => { label: 'Đáy trùm hồi — Hậu phủ sau',   day_trum: true,  back_mode: :cover_all },
      6 => { label: 'Tủ chậu rửa — Hậu 2 thanh xà', day_trum: true,  back_mode: :two_rails }
    }.freeze

    # --------------------------------------------------------------------------
    # Chuẩn Đế Bản Lề CNC — Đồng bộ 100% CAD 2D NB
    # --------------------------------------------------------------------------
    HINGE_SPECS = {
      1 => { code: 'blum_2_horiz', label: 'Blum đế âm 2 lỗ ngang (19/32 • Ø3)',  holes: 2, layout: :horiz, setback: 19.0, pitch: 32.0, dia: 3.0 },
      2 => { code: 'blum_2_vert',  label: 'Blum đế thẳng 2 lỗ dọc (37/32 • Ø3)', holes: 2, layout: :vert,  setback: 37.0, pitch: 32.0, dia: 3.0 },
      3 => { code: 'hafele_4',     label: 'Häfele / Eurogold 4 lỗ (24/13/32)',   holes: 4, layout: :quad,  setback: 24.0, pitch: 32.0, row_gap: 13.0, dia: 3.0 }
    }.freeze

    # --------------------------------------------------------------------------
    # Danh mục Vị trí Khấu Chính (DC + Multi-Cutout)
    # --------------------------------------------------------------------------
    PRIMARY_CUTOUT_POS = {
      0 => { code: 'none',          label: 'Không khấu chính' },
      1 => { code: 'back_left',     label: 'Sau Trái — Khấu cột suốt cao' },
      2 => { code: 'back_right',    label: 'Sau Phải — Khấu cột suốt cao' },
      3 => { code: 'top_left',      label: 'Trên Trái — Khấu dầm góc trên' },
      4 => { code: 'top_right',     label: 'Trên Phải — Khấu dầm góc trên' },
      5 => { code: 'bot_left',      label: 'Dưới Trái — Khấu góc dưới' },
      6 => { code: 'bot_right',     label: 'Dưới Phải — Khấu góc dưới' },
      7 => { code: 'top_back_full', label: 'Sau Trên suốt rộng — Khấu dầm ngang' },
      8 => { code: 'bot_back_full', label: 'Sau Dưới suốt rộng — Khấu gờ tường / ống nước' }
    }.freeze

    CUTOUT_KINDS = %w[
      back_left back_right
      top_left top_right top_back_full
      bot_left bot_right bot_back_full
      front_rail_notch drawer_mid_rail
      u_notch_panel rect_opening round_hole
    ].freeze

    # --------------------------------------------------------------------------
    # Cấu hình mặc định cho từng hệ tủ
    # --------------------------------------------------------------------------
    def self.default_config(loai_tu = 1)
      loai = loai_tu.to_i
      loai = 1 unless CABINET_TYPES.key?(loai)
      meta = CABINET_TYPES[loai]

      {
        'name'              => default_module_name(loai),
        'code'              => default_module_code(loai),
        'a00_loai_tu'       => loai,
        'b01_loai_canh'     => 4,
        'b02_so_canh'       => meta[:default_door],
        'b03_tay_nam'       => 1,
        'c01_rong'          => meta[:default_w].to_f,
        'c02_cao'           => meta[:default_h].to_f,
        'c03_sau'           => meta[:default_d].to_f,
        'c04_day_van'       => 18.0,
        'c04b_day_hau'      => 18.0,
        'c05_ket_cau'       => 4,
        'c06_so_xa'         => meta[:default_xa],
        'c07_huong_xa'      => 1,
        'c08_rong_xa'       => 100.0,
        'c09_khau_tu'       => 0.0,
        'c10_lui_hau'       => 15.0,
        'c11_cao_chan'      => meta[:default_leg].to_f,
        'c12_lui_chan'      => 50.0,
        'c13_so_dot'        => (loai == 3 ? 4 : 1),
        'c14_khau_op_go_xa' => 0,
        'c15_day_op_xa'     => 18.0,
        'c16_cao_op_xa'     => 74.0,
        'c17_cao_xa_giua_nk'=> 60.0,
        'd01_loai_kinh'     => 1,
        'd02_day_kinh'      => 5.0,
        'd03_day_canh'      => 18.0,
        'd04_khe_canh'      => 2.0,
        'd05_hien_bl'       => 1,
        'd06_kc_bl_mep'     => 100.0,
        'd07_cao_nk_don'    => 0.0,
        'd08_cao_cac_tang_nk'=> '',
        'd09_chieu_sau_ray' => (loai == 2 ? 0.0 : 450.0),
        'd10_he_ban_le'     => 2,
        'd11_goc_mo_canh'   => 0.0,
        'd12_cao_nk_combo'  => 180.0,
        'k01_vi_tri_khau'   => 0,
        'k02_rong_khau'     => 200.0,
        'k03_sau_khau'      => 200.0,
        'k04_cao_khau'      => 250.0,
        'k05_hop_bit_khau'  => 1,
        'carcass_mat_label' => 'MDF chống ẩm Melamine 18mm',
        'door_mat_label'    => 'Cánh kính khung nhôm 53mm',
        'cutouts'           => []
      }
    end

    def self.default_module_name(loai)
      case loai.to_i
      when 2 then 'Tủ treo NB'
      when 3 then 'Tủ đứng NB'
      else        'Tủ dưới NB'
      end
    end

    def self.default_module_code(loai)
      case loai.to_i
      when 2 then 'TT-01'
      when 3 then 'TC-01'
      else        'TD-01'
      end
    end

    # --------------------------------------------------------------------------
    # Chuẩn hóa & kiểm tra giới hạn an toàn cho cấu hình
    # --------------------------------------------------------------------------
    def self.normalize(raw = {})
      h = raw.is_a?(Hash) ? raw.transform_keys(&:to_s) : {}
      loai = (h['a00_loai_tu'] || 1).to_i
      loai = 1 unless CABINET_TYPES.key?(loai)
      cfg = default_config(loai)

      h.each do |k, v|
        next unless cfg.key?(k)
        cfg[k] = case cfg[k]
                 when Integer then v.to_i
                 when Float   then v.to_f
                 when Array   then v.is_a?(Array) ? v : []
                 else              v.to_s
                 end
      end

      cfg['a00_loai_tu'] = loai
      cfg['c01_rong']    = [[cfg['c01_rong'], 150.0].max, 2400.0].min
      cfg['c02_cao']     = [[cfg['c02_cao'], 200.0].max, 3000.0].min
      cfg['c03_sau']     = [[cfg['c03_sau'], 150.0].max, 1200.0].min
      cfg['c04_day_van'] = [[cfg['c04_day_van'], 9.0].max, 36.0].min
      cfg['c04b_day_hau']= [[cfg['c04b_day_hau'], 5.0].max, cfg['c04_day_van']].min
      cfg['c05_ket_cau'] = 4 unless JOINERY_TYPES.key?(cfg['c05_ket_cau'])
      cfg['b01_loai_canh'] = 4 unless DOOR_MATERIALS.key?(cfg['b01_loai_canh'])
      cfg['b02_so_canh']   = 3 unless DOOR_TYPES.key?(cfg['b02_so_canh'])
      cfg['b03_tay_nam']   = 1 unless HANDLE_TYPES.key?(cfg['b03_tay_nam'])
      cfg['d10_he_ban_le'] = 2 unless HINGE_SPECS.key?(cfg['d10_he_ban_le'])
      cfg['c11_cao_chan']  = 0.0 if loai == 2
      cfg['c11_cao_chan']  = [[cfg['c11_cao_chan'], 0.0].max, 300.0].min
      cfg['c13_so_dot']    = [[cfg['c13_so_dot'], 0].max, 10].min
      cfg['c17_cao_xa_giua_nk'] = [cfg['c17_cao_xa_giua_nk'], 50.0].max
      cfg['d03_day_canh']  = [[cfg['d03_day_canh'], 12.0].max, 30.0].min
      cfg['d04_khe_canh']  = [[cfg['d04_khe_canh'], 0.0].max, 10.0].min
      cfg['d06_kc_bl_mep'] = [[cfg['d06_kc_bl_mep'], 50.0].max, 250.0].min
      cfg['d11_goc_mo_canh'] = [[cfg['d11_goc_mo_canh'], 0.0].max, 100.0].min
      cfg['k01_vi_tri_khau'] = 0 unless PRIMARY_CUTOUT_POS.key?(cfg['k01_vi_tri_khau'])

      # Chuẩn hóa danh sách khấu đa hạng mục
      cfg['cutouts'] = normalize_cutouts(cfg['cutouts'])

      # Đồng bộ nhãn cánh tự động nếu chưa đổi tay
      if h['door_mat_label'].nil? || h['door_mat_label'].to_s.strip.empty?
        cfg['door_mat_label'] = DOOR_MATERIALS[cfg['b01_loai_canh']][:label]
      end
      cfg
    end

    def self.normalize_cutouts(list)
      return [] unless list.is_a?(Array)
      list.each_with_index.filter_map do |item, idx|
        next unless item.is_a?(Hash)
        c = item.transform_keys(&:to_s)
        kind = c['kind'].to_s
        next unless CUTOUT_KINDS.include?(kind)

        {
          'id'           => (c['id'] && !c['id'].to_s.empty?) ? c['id'].to_s : "cu_#{idx + 1}",
          'kind'         => kind,
          'label'        => c['label'].to_s,
          'panel'        => (c['panel'] || 'hoi_trai').to_s,
          'edge'         => (c['edge'] || 'back').to_s,
          'w'            => [c['w'].to_f, 10.0].max,
          'd'            => [c['d'].to_f, 10.0].max,
          'h'            => [c['h'].to_f, 10.0].max,
          'x'            => c['x'].to_f,
          'y'            => c['y'].to_f,
          'dia'          => [c['dia'].to_f, 10.0].max,
          'closure_box'  => c.key?('closure_box') ? !!c['closure_box'] : true
        }
      end
    end

    # Hợp nhất khấu chính (k01..k05) + khấu hồi ốp gỗ xà (c14..c16) + khấu xà giữa NK + danh sách cutouts[]
    def self.effective_cutouts(cfg)
      items = []

      # 1. Khấu chính từ thuộc tính DC / form
      k_pos = cfg['k01_vi_tri_khau'].to_i
      if k_pos > 0 && PRIMARY_CUTOUT_POS.key?(k_pos)
        kind = PRIMARY_CUTOUT_POS[k_pos][:code]
        items << {
          'id'          => 'primary_cutout',
          'kind'        => kind,
          'label'       => PRIMARY_CUTOUT_POS[k_pos][:label],
          'w'           => [cfg['k02_rong_khau'].to_f, 20.0].max,
          'd'           => [cfg['k03_sau_khau'].to_f, 20.0].max,
          'h'           => [cfg['k04_cao_khau'].to_f, 20.0].max,
          'closure_box' => cfg['k05_hop_bit_khau'].to_i == 1
        }
      end

      # 2. Khấu hồi ốp gỗ xà trước (Tủ dưới)
      if cfg['a00_loai_tu'].to_i == 1 && cfg['c14_khau_op_go_xa'].to_i == 1
        rail_h = cfg['c16_cao_op_xa'].to_f > 0 ? cfg['c16_cao_op_xa'].to_f :
                 (cfg['c07_huong_xa'].to_i == 2 ? cfg['c08_rong_xa'].to_f : cfg['c04_day_van'].to_f)
        items << {
          'id'    => 'front_rail_notch',
          'kind'  => 'front_rail_notch',
          'label' => 'Khấu hồi ốp gỗ xà trước',
          'd'     => [cfg['c15_day_op_xa'].to_f, 5.0].max,
          'h'     => [rail_h, 12.0].max
        }
      end

      # 3. Khấu chữ U xà giữa ngăn kéo (cánh gỗ vát 45° + ngăn kéo 2/3 tầng)
      if cfg['a00_loai_tu'].to_i == 1 &&
         cfg['b01_loai_canh'].to_i == 2 &&
         cfg['b03_tay_nam'].to_i == 2 &&
         [5, 6].include?(cfg['b02_so_canh'].to_i)
        items << {
          'id'    => 'drawer_mid_rail',
          'kind'  => 'drawer_mid_rail',
          'label' => 'Khấu U xà giữa ngăn kéo',
          'd'     => (cfg['c14_khau_op_go_xa'].to_i == 1 ? cfg['c15_day_op_xa'].to_f : cfg['c04_day_van'].to_f),
          'h'     => [cfg['c17_cao_xa_giua_nk'].to_f, 50.0].max
        }
      end

      # 4. Danh sách các hạng mục khấu bổ sung (multi-cutout list)
      (cfg['cutouts'] || []).each { |c| items << c }

      items
    end

    # Tính thông số kết cấu thùng tủ (single source of truth cho 3D, 2D SVG, DXF & BOM)
    def self.carcass_geometry(cfg)
      w        = cfg['c01_rong'].to_f
      h        = cfg['c02_cao'].to_f
      d        = cfg['c03_sau'].to_f
      bt       = cfg['c04_day_van'].to_f
      back_t   = cfg['c04b_day_hau'].to_f
      loai     = cfg['a00_loai_tu'].to_i
      kc       = cfg['c05_ket_cau'].to_i
      so_xa    = cfg['c06_so_xa'].to_i
      huong_xa = cfg['c07_huong_xa'].to_i
      rong_xa  = cfg['c08_rong_xa'].to_f
      lui_hau  = cfg['c10_lui_hau'].to_f
      h_chan   = (loai == 2) ? 0.0 : cfg['c11_cao_chan'].to_f

      day_trum = kc >= 4
      noc_kin  = (loai == 2 || loai == 3 || so_xa == 3)
      back_cover = (kc == 2 || kc == 5)
      back_groove = (kc == 3)
      back_two_rails = (kc == 6)

      sau_hoi = back_cover ? (d - back_t) : d
      inner_w = [w - 2.0 * bt, 20.0].max
      box_h   = [h - h_chan, 60.0].max

      side_z0 = h_chan + (day_trum ? bt : 0.0)
      side_h  = [h - h_chan - (day_trum ? bt : 0.0) - ((day_trum && noc_kin) ? bt : 0.0), 40.0].max

      bot_x0  = day_trum ? 0.0 : bt
      bot_w   = day_trum ? w : inner_w
      bot_d   = sau_hoi
      bot_z0  = h_chan

      top_x0  = (noc_kin && day_trum) ? 0.0 : bt
      top_w   = (noc_kin && day_trum) ? w : inner_w
      top_d   = noc_kin ? sau_hoi : (huong_xa == 2 ? bt : rong_xa)
      top_h   = (!noc_kin && huong_xa == 2) ? rong_xa : bt
      top_z0  = h - top_h

      khau_xa = (cfg['b03_tay_nam'].to_i == 2 && cfg['c09_khau_tu'].to_f <= 0.0) ? 30.0 : cfg['c09_khau_tu'].to_f
      top_y0  = noc_kin ? 0.0 : khau_xa

      back_x0 = back_cover ? 0.0 : bt
      back_w  = back_cover ? w : inner_w
      back_y0 = if back_cover
                  d - back_t
                elsif back_groove
                  d - lui_hau - back_t
                else
                  d - back_t
                end
      back_z0 = back_cover ? h_chan : (h_chan + bt)
      back_h  = if back_cover
                  box_h
                else
                  top_deduct = (noc_kin || so_xa == 2) ? bt : 0.0
                  [box_h - bt - top_deduct, 40.0].max
                end

      khe_dinh = (cfg['b03_tay_nam'].to_i == 3) ? 25.0 : 0.0
      khe_canh = cfg['d04_khe_canh'].to_f
      door_z0  = h_chan + khe_canh
      door_h   = [h - h_chan - 2.0 * khe_canh - khe_dinh, 60.0].max

      # Độ sâu đợt ngang
      shelf_y0 = 20.0
      shelf_d  = [d - shelf_y0 - back_t - (back_groove ? lui_hau : 0.0), 60.0].max

      {
        w: w, h: h, d: d, bt: bt, back_t: back_t, loai: loai, kc: kc,
        h_chan: h_chan, box_h: box_h, inner_w: inner_w,
        day_trum: day_trum, noc_kin: noc_kin,
        back_cover: back_cover, back_groove: back_groove, back_two_rails: back_two_rails,
        sau_hoi: sau_hoi, side_z0: side_z0, side_h: side_h,
        bot_x0: bot_x0, bot_w: bot_w, bot_d: bot_d, bot_z0: bot_z0,
        top_x0: top_x0, top_w: top_w, top_d: top_d, top_h: top_h, top_y0: top_y0, top_z0: top_z0,
        khau_xa: khau_xa, so_xa: so_xa, huong_xa: huong_xa, rong_xa: rong_xa,
        back_x0: back_x0, back_w: back_w, back_y0: back_y0, back_z0: back_z0, back_h: back_h,
        khe_dinh: khe_dinh, khe_canh: khe_canh, door_z0: door_z0, door_h: door_h,
        shelf_y0: shelf_y0, shelf_d: shelf_d
      }
    end

    # Tính danh sách các tấm cánh (tọa độ mm trong hệ trục tủ) — đồng bộ 3D, 2D SVG, DXF & BOM
    def self.door_leaves(cfg)
      g        = carcass_geometry(cfg)
      dt       = cfg['b02_so_canh'].to_i
      khe      = g[:khe_canh]
      w        = g[:w]
      z0       = g[:door_z0]
      dh       = g[:door_h]
      leaves   = []

      case dt
      when 0
        # Không cánh
      when 1 # 1 cánh mở trái
        leaves << { name: 'Canh_Mo_Trai', kind: :swing_left, x: khe / 2.0, z: z0, w: w - khe, h: dh, tier: 0 }
      when 2 # 1 cánh mở phải
        leaves << { name: 'Canh_Mo_Phai', kind: :swing_right, x: khe / 2.0, z: z0, w: w - khe, h: dh, tier: 0 }
      when 3 # 2 cánh mở đôi đối xứng
        lw = (w - 2.0 * khe) / 2.0
        leaves << { name: 'Canh_Trai', kind: :swing_left,  x: khe / 2.0,           z: z0, w: lw, h: dh, tier: 0 }
        leaves << { name: 'Canh_Phai', kind: :swing_right, x: w / 2.0 + khe / 2.0, z: z0, w: lw, h: dh, tier: 0 }
      when 4 # Cánh ngăn kéo mở đơn (1 ngăn — Tủ dưới)
        custom_h = cfg['d07_cao_nk_don'].to_f
        fh = (custom_h > 60.0 && custom_h < dh - 20.0) ? custom_h : dh
        leaves << { name: 'Canh_Ngan_Keo_Don', kind: :drawer, x: khe / 2.0, z: z0, w: w - khe, h: fh, tier: 0, single_drawer: true }
      when 5, 6 # Ngăn kéo 2 tầng / 3 tầng
        cnt = (dt == 6) ? 3 : 2
        tier_gap = (cfg['b01_loai_canh'].to_i == 2 && cfg['b03_tay_nam'].to_i == 2) ? [25.0, khe].max : khe
        heights = parse_drawer_heights(cfg['d08_cao_cac_tang_nk'], cnt, dh, tier_gap)
        cur_z = z0
        heights.each_with_index do |th, idx|
          leaves << { name: "Canh_Ngan_Keo_T#{idx + 1}", kind: :drawer, x: khe / 2.0, z: cur_z, w: w - khe, h: th, tier: idx }
          cur_z += th + tier_gap
        end
      when 7 # Cánh lật mở đơn (1 cánh lật lên — Tủ treo)
        leaves << { name: 'Canh_Lat_Don', kind: :flip_single, x: khe / 2.0, z: z0, w: w - khe, h: dh, tier: 0 }
      when 8 # Cánh lật mở đôi — Tay nâng Blum Aventos HF (Tủ treo)
        lh = (dh - khe) / 2.0
        leaves << { name: 'Canh_Lat_Blum_Duoi', kind: :flip_blum_bot, x: khe / 2.0, z: z0,            w: w - khe, h: lh, tier: 0 }
        leaves << { name: 'Canh_Lat_Blum_Tren', kind: :flip_blum_top, x: khe / 2.0, z: z0 + lh + khe, w: w - khe, h: lh, tier: 1 }
      when 9 # Cánh lật mở đôi — Piston 2 tầng độc lập (Tủ treo)
        lh = (dh - khe) / 2.0
        leaves << { name: 'Canh_Lat_Piston_Duoi', kind: :flip_piston_bot, x: khe / 2.0, z: z0,            w: w - khe, h: lh, tier: 0 }
        leaves << { name: 'Canh_Lat_Piston_Tren', kind: :flip_piston_top, x: khe / 2.0, z: z0 + lh + khe, w: w - khe, h: lh, tier: 1 }
      when 10 # 1 ngăn kéo trên + 2 cánh mở dưới
        drw_h = [[cfg['d12_cao_nk_combo'].to_f, 120.0].max, dh - 200.0].min
        bot_door_h = dh - drw_h - khe
        lw = (w - 2.0 * khe) / 2.0
        leaves << { name: 'Canh_Trai_Duoi',   kind: :swing_left,  x: khe / 2.0,           z: z0,                  w: lw,      h: bot_door_h, tier: 0 }
        leaves << { name: 'Canh_Phai_Duoi',   kind: :swing_right, x: w / 2.0 + khe / 2.0, z: z0,                  w: lw,      h: bot_door_h, tier: 0 }
        leaves << { name: 'Canh_NK_Tren',     kind: :drawer,      x: khe / 2.0,           z: z0 + bot_door_h + khe, w: w - khe, h: drw_h,    tier: 1 }
      when 11 # Cánh mở ngửa (Máy rửa bát âm tủ)
        leaves << { name: 'Canh_Mo_Ngua_MRB', kind: :drop_down, x: khe / 2.0, z: z0, w: w - khe, h: dh, tier: 0 }
      end

      leaves
    end

    def self.parse_drawer_heights(raw_str, count, total_h, gap)
      even = [(total_h - gap * (count - 1)) / count.to_f, 40.0].max
      str = raw_str.to_s.strip
      return Array.new(count, even) if str.empty?

      parts = str.split(/[,;\s]+/).map(&:to_f).select { |v| v > 30.0 }
      return Array.new(count, even) if parts.empty?

      out = []
      used = 0.0
      (0...count).each do |i|
        if i == count - 1
          rem = total_h - gap * (count - 1) - used
          out << (rem >= 40.0 ? rem : (parts[i] || even))
        else
          v = parts[i] || even
          out << v
          used += v
        end
      end
      out
    end

    # Tính vị trí Z các đợt ngang (mm)
    def self.shelf_z_positions(cfg)
      g  = carcass_geometry(cfg)
      dt = cfg['b02_so_canh'].to_i
      # Ngăn kéo nhiều tầng (2/3 tầng) không đặt đợt ngang thường; ngăn kéo đơn VẪN cho phép đặt đợt phía trên!
      return [] if [5, 6].include?(dt)

      inner_bot = g[:h_chan] + g[:bt]
      inner_top = g[:h] - (g[:noc_kin] ? g[:bt] : (g[:huong_xa] == 2 ? g[:rong_xa] : g[:bt]))

      # Nếu là cánh lật Piston 2 tầng (dt=9): luôn có 1 đợt ngăn tầng cố định ở giữa!
      if dt == 9
        mid_z = g[:door_z0] + g[:door_h] / 2.0 - g[:bt] / 2.0
        return [{ z: mid_z, role: :divider, label: 'Đợt ngăn tầng Piston' }]
      end

      # Nếu là combo 1 NK trên + 2 cánh dưới (dt=10): có 1 đợt ngăn giữa ngăn kéo & cánh mở
      out = []
      if dt == 10
        drw_h = [[cfg['d12_cao_nk_combo'].to_f, 120.0].max, g[:door_h] - 200.0].min
        div_z = g[:door_z0] + (g[:door_h] - drw_h - g[:khe_canh]) - g[:bt] / 2.0
        out << { z: div_z, role: :divider, label: 'Đợt ngăn NK / Cánh mở' }
        inner_top = div_z
      end

      # Nếu là ngăn kéo mở đơn có chiều cao riêng (d07_cao_nk_don > 0): đợt chỉ nằm phía trên ngăn kéo!
      if dt == 4
        custom_h = cfg['d07_cao_nk_don'].to_f
        if custom_h > 60.0 && custom_h < g[:door_h] - 80.0
          div_z = g[:door_z0] + custom_h
          out << { z: div_z, role: :divider, label: 'Đợt trên ngăn kéo đơn' }
          inner_bot = div_z + g[:bt]
        else
          return [] # Ngăn kéo đơn full cao không có đợt ngang bên trong
        end
      end

      so_dot = cfg['c13_so_dot'].to_i
      if so_dot > 0 && inner_top - inner_bot > 100.0
        span = inner_top - inner_bot
        (1..so_dot).each do |i|
          z = inner_bot + (span / (so_dot + 1.0)) * i - g[:bt] / 2.0
          out << { z: z, role: :shelf, label: "Đợt ngang #{i}" }
        end
      end
      out
    end

    # Tính các vị trí bản lề (Z với cánh mở đứng, hoặc X với cánh lật ngang)
    def self.hinge_positions_for_span(span_mm, edge_dist = 100.0)
      count = if span_mm < 900.0
                2
              elsif span_mm < 1500.0
                3
              elsif span_mm < 2000.0
                4
              else
                5
              end
      ed = [[edge_dist.to_f, 50.0].max, span_mm * 0.35].min
      return [span_mm / 2.0] if span_mm < 160.0

      step = (span_mm - 2.0 * ed) / (count - 1).to_f
      (0...count).map { |i| (ed + i * step).round(1) }
    end

    # Tính tọa độ X, Y các chân nhựa tăng chỉnh (tự bỏ chân rơi vào vùng khấu đáy)
    def self.leg_positions(cfg, cutouts = nil)
      g = carcass_geometry(cfg)
      return [] if g[:h_chan] <= 0.0

      cutouts ||= effective_cutouts(cfg)
      w = g[:w]
      d = g[:d]
      bt = g[:bt]
      lui_chan = cfg['c12_lui_chan'].to_f

      front_y = lui_chan + bt + 35.0
      back_y  = [d - 60.0, front_y + 80.0].max

      pts = [
        { name: 'Chan_Truoc_Trai', x: 60.0,     y: front_y },
        { name: 'Chan_Truoc_Phai', x: w - 60.0, y: front_y },
        { name: 'Chan_Sau_Trai',   x: 60.0,     y: back_y  },
        { name: 'Chan_Sau_Phai',   x: w - 60.0, y: back_y  }
      ]
      if w >= 1000.0
        pts << { name: 'Chan_Giua_Truoc', x: w / 2.0, y: front_y }
        pts << { name: 'Chan_Giua_Sau',   x: w / 2.0, y: back_y  }
      end

      # Loại bỏ hoặc dịch chân rơi vào vùng khấu chạm đáy
      pts.reject do |pt|
        cutouts.any? do |cu|
          case cu['kind']
          when 'back_left', 'bot_left'
            pt[:x] <= cu['w'].to_f + 35.0 && pt[:y] >= (d - cu['d'].to_f - 35.0)
          when 'back_right', 'bot_right'
            pt[:x] >= (w - cu['w'].to_f - 35.0) && pt[:y] >= (d - cu['d'].to_f - 35.0)
          when 'bot_back_full'
            pt[:y] >= (d - cu['d'].to_f - 35.0)
          else
            false
          end
        end
      end
    end
  end
end
