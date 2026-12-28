# frozen_string_literal: true
# ==============================================================================
# NB TỦ BẾP V8 — BỘ TÍNH BÓC VÁN (CUTLIST), BÓC CÁNH & PHỤ KIỆN CNC (BOM)
# Đồng bộ tiêu chuẩn CAD 2D NB — Xuất bảng HTML & CSV UTF-8 BOM cho Excel
# ==============================================================================

require_relative 'config'
require_relative 'cutout_engine'

module NBKitchenV8
  module BomCalculator
    # Tính BOM cho danh sách module [{ code:, name:, cfg: }, ...]
    def self.calculate(cabinets)
      panels   = []
      doors    = []
      hardware = Hash.new(0)

      cabinets.each_with_index do |cab, idx|
        cfg     = Config.normalize(cab[:cfg] || cab['cfg'] || {})
        mod_id  = cab[:code] || cfg['code'] || "M#{idx + 1}"
        mod_nm  = cab[:name] || cfg['name'] || 'Module NB'
        g       = Config.carcass_geometry(cfg)
        cu      = CutoutEngine.compute(cfg)
        leaves  = Config.door_leaves(cfg)
        shelves = Config.shelf_z_positions(cfg)
        legs    = Config.leg_positions(cfg, Config.effective_cutouts(cfg))

        bt      = g[:bt]
        back_t  = g[:back_t]
        carc_m  = cfg['carcass_mat_label']
        door_m  = cfg['door_mat_label']
        dt      = cfg['b02_so_canh'].to_i
        mat_id  = cfg['b01_loai_canh'].to_i

        # 1. TẤM THÙNG TỦ
        hl_note = panel_cnc_note(:hoi_trai, cu, cfg, leaves)
        hr_note = panel_cnc_note(:hoi_phai, cu, cfg, leaves)
        add_panel(panels, mod_id, mod_nm, 'Hồi Trái', g[:side_h], g[:sau_hoi], bt, 1, carc_m, '1D-1R', hl_note)
        add_panel(panels, mod_id, mod_nm, 'Hồi Phải', g[:side_h], g[:sau_hoi], bt, 1, carc_m, '1D-1R', hr_note)
        add_panel(panels, mod_id, mod_nm, 'Đáy Tủ',   g[:bot_w],  g[:bot_d],   bt, 1, carc_m, '1D',    panel_cnc_note(:day, cu, cfg, leaves))

        if g[:noc_kin]
          add_panel(panels, mod_id, mod_nm, 'Nóc Tủ', g[:top_w], g[:top_d], bt, 1, carc_m, '1D', panel_cnc_note(:noc, cu, cfg, leaves))
        else
          add_panel(panels, mod_id, mod_nm, 'Thanh Xà Trước', g[:top_w], g[:rong_xa], bt, 1, carc_m, '2D', g[:huong_xa] == 2 ? 'Xoay đứng' : 'Nằm ngang') if g[:so_xa] >= 1
          add_panel(panels, mod_id, mod_nm, 'Thanh Xà Sau',   g[:inner_w], g[:rong_xa], bt, 1, carc_m, '1D', '') if g[:so_xa] == 2
        end

        if g[:back_two_rails]
          add_panel(panels, mod_id, mod_nm, 'Hậu Xà (Trên + Dưới)', g[:inner_w], g[:rong_xa], back_t, 2, carc_m, '1D', 'Tủ chậu rửa')
        else
          add_panel(panels, mod_id, mod_nm, 'Hậu Tủ Kín', g[:back_w], g[:back_h], back_t, 1, carc_m, '', panel_cnc_note(:hau, cu, cfg, leaves))
        end

        shelves.each_with_index do |sh, s_idx|
          add_panel(panels, mod_id, mod_nm, sh[:label], g[:inner_w], g[:shelf_d], bt, 1, carc_m, '1D', panel_cnc_note(:dot, cu, cfg, leaves, s_idx))
        end

        if g[:h_chan] > 0.0
          add_panel(panels, mod_id, mod_nm, 'Len Chân Tủ', g[:w], g[:h_chan], bt, 1, 'Len chân chống ẩm', '2D', "Lùi #{cfg['c12_lui_chan'].round}mm")
        end

        # 2. HỘP BỊT KHẤU & ỐP GỖ XÀ
        cu[:closure_panels].each do |cp|
          dims = [cp[:w], cp[:d], cp[:h]].sort.reverse
          add_panel(panels, mod_id, mod_nm, cp[:role], dims[0], dims[1], dims[2], 1, carc_m, '1D', cp[:note])
        end
        cu[:rail_claddings].each do |rc|
          add_panel(panels, mod_id, mod_nm, 'Ốp Gỗ Thanh Xà Trước', rc[:w], rc[:h], rc[:d], 1, door_m, '2D', rc[:label])
        end
        cu[:mid_rails].each do |mr|
          add_panel(panels, mod_id, mod_nm, mr[:label], mr[:w], mr[:h], mr[:d], 1, door_m, '2D', 'Xà giữa ngăn kéo cánh vát 45°')
        end

        # 3. HỘP NGĂN KÉO
        leaves.select { |lf| lf[:kind] == :drawer }.each_with_index do |lf, d_idx|
          box_w = [g[:inner_w] - 26.0, 80.0].max
          ray_d = cfg['d09_chieu_sau_ray'].to_f
          max_d = [g[:d] - bt - 45.0, 200.0].max
          box_d = (ray_d > 150.0) ? [ray_d, max_d].min : max_d
          box_h = lf[:single_drawer] ? [[lf[:h] - 45.0, 140.0].max, 240.0].min : [[lf[:h] - 40.0, 100.0].max, 180.0].min
          side_t = [bt, 16.0].min
          add_panel(panels, mod_id, mod_nm, "Thành bên NK ##{d_idx + 1}", box_d, box_h, side_t, 2, carc_m, '1D', "Ray #{box_d.round}mm")
          add_panel(panels, mod_id, mod_nm, "Trước/Sau NK ##{d_idx + 1}", [box_w - 2 * side_t, 20.0].max, box_h - 9.0, side_t, 2, carc_m, '1D', '')
          add_panel(panels, mod_id, mod_nm, "Đáy NK ##{d_idx + 1} (9mm)", [box_w - 2 * side_t, 20.0].max, box_d, 9.0, 1, 'Ván đáy 9mm', '', '')
        end

        # 4. BÓC CÁNH & PHỤ KIỆN
        d_canh = (mat_id >= 3) ? 18.0 : cfg['d03_day_canh'].to_f
        leaves.each do |lf|
          hinge_cnt = 0
          case lf[:kind]
          when :swing_left, :swing_right
            hinge_cnt = Config.hinge_positions_for_span(lf[:h], cfg['d06_kc_bl_mep']).length
            hardware['Bản lề giảm chấn (cánh mở)'] += hinge_cnt
          when :flip_single
            hinge_cnt = Config.hinge_positions_for_span(lf[:w], cfg['d06_kc_bl_mep']).length
            hardware['Bản lề giảm chấn (cánh lật)'] += hinge_cnt
            hardware['Piston thủy lực / Tay nâng HK-S (bộ 2 cây)'] += 1
          when :flip_blum_top
            hinge_cnt = Config.hinge_positions_for_span(lf[:w], cfg['d06_kc_bl_mep']).length
            hardware['Bản lề trên Blum HF'] += hinge_cnt
            hardware['Bản lề nối giữa Blum HF'] += hinge_cnt
            hardware['Bộ tay nâng Blum Aventos HF (bộ)'] += 1
          when :flip_piston_top, :flip_piston_bot
            hinge_cnt = Config.hinge_positions_for_span(lf[:w], cfg['d06_kc_bl_mep']).length
            hardware['Bản lề giảm chấn (cánh lật)'] += hinge_cnt
            hardware['Piston thủy lực (bộ 2 cây)'] += 1
          when :drawer
            hardware['Bộ ray trượt ngăn kéo giảm chấn (cặp)'] += 1
          when :drop_down
            hardware['Bản lề mở ngửa / Liên kết MRB (bộ)'] += 1
          end

          glass_note = if mat_id >= 3
                         alu_sys = (mat_id == 3) ? 'Nhôm 20mm' : 'Nhôm 53mm'
                         k_type  = (cfg['d01_loai_kinh'].to_i == 1) ? 'Kính sơn kín' : 'Kính xám khói'
                         "#{alu_sys} • #{k_type} #{cfg['d02_day_kinh'].round}mm cắt #{(lf[:w] - 4.0).round}×#{(lf[:h] - 4.0).round}mm"
                       elsif mat_id == 2
                         'Vát cạnh 45°'
                       else
                         'Cánh gỗ phẳng'
                       end

          doors << {
            mod_code:  mod_id,
            mod_name:  mod_nm,
            leaf_name: lf[:name],
            door_type: (Config::DOOR_TYPES[dt] || {})[:label] || dt.to_s,
            swing:     leaf_swing_label(lf[:kind]),
            w:         lf[:w].round(1),
            h:         lf[:h].round(1),
            thick:     d_canh.round(1),
            area_m2:   ((lf[:w] * lf[:h]) / 1_000_000.0).round(3),
            hinges:    hinge_cnt,
            material:  door_m,
            note:      glass_note
          }
        end

        hardware['Chân nhựa tăng chỉnh (cái)'] += legs.length if legs.length > 0
        if g[:loai] == 2
          hardware['Ke / Bas treo tủ tường (cái)'] += (g[:h] >= 900.0 ? 4 : 2)
        end
      end

      total_carcass_m2 = panels.sum { |p| p[:area_m2] }.round(3)
      total_door_m2    = doors.sum { |d| d[:area_m2] }.round(3)

      {
        panels:           panels,
        doors:            doors,
        hardware:         hardware,
        total_carcass_m2: total_carcass_m2,
        total_door_m2:    total_door_m2
      }
    end

    def self.add_panel(list, mod_id, mod_nm, part_name, len_mm, wid_mm, thick_mm, qty, mat, edge_band, note)
      l = len_mm.to_f.round(1)
      w = wid_mm.to_f.round(1)
      t = thick_mm.to_f.round(1)
      return if l <= 1.0 || w <= 1.0
      area = ((l * w * qty) / 1_000_000.0).round(3)
      list << {
        mod_code:  mod_id,
        mod_name:  mod_nm,
        part_name: part_name,
        length:    l,
        width:     w,
        thick:     t,
        qty:       qty,
        area_m2:   area,
        material:  mat,
        edge_band: edge_band,
        note:      note
      }
    end

    def self.panel_cnc_note(sym, cu, cfg, leaves, shelf_idx = nil)
      notes = []
      pgeo = (sym == :dot && shelf_idx) ? cu[:panels][:dot][shelf_idx] : cu[:panels][sym]
      if pgeo
        notes << "Khấu CNC (#{pgeo[:rects].length} vùng)" unless pgeo[:rects].empty?
        unless pgeo[:round_holes].empty?
          h_txt = pgeo[:round_holes].map { |rh| rh[:label] }.join(', ')
          notes << "Khoét lỗ tròn: #{h_txt}"
        end
      end
      if sym == :hoi_trai && leaves.any? { |l| l[:kind] == :swing_left }
        notes << 'Khoan đế bản lề'
      elsif sym == :hoi_phai && leaves.any? { |l| l[:kind] == :swing_right }
        notes << 'Khoan đế bản lề'
      end
      if (sym == :hoi_trai || sym == :hoi_phai) && leaves.any? { |l| l[:kind] == :drawer }
        notes << 'Khoan ray ngăn kéo 37mm'
      end
      if (sym == :hoi_trai || sym == :hoi_phai) && cfg['b02_so_canh'].to_i == 8
        notes << 'Khoan tay nâng Blum HF'
      end
      notes.join(' • ')
    end

    def self.leaf_swing_label(kind)
      {
        swing_left:      'Mở Trái',
        swing_right:     'Mở Phải',
        drawer:          'Ngăn kéo trượt',
        flip_single:     'Lật mở đơn',
        flip_blum_top:   'Lật đôi Blum HF (Cánh trên)',
        flip_blum_bot:   'Lật đôi Blum HF (Cánh dưới)',
        flip_piston_top: 'Lật Piston (Tầng trên)',
        flip_piston_bot: 'Lật Piston (Tầng dưới)',
        drop_down:       'Mở ngửa (MRB)'
      }[kind] || kind.to_s
    end

    # Xuất CSV UTF-8 BOM mở trực tiếp bằng Excel tiếng Việt
    def self.to_csv(bom, project_title = 'Dự án Tủ Bếp NB')
      lines = []
      lines << "BẢNG BÓC VÁN & BÓC CÁNH CNC — #{csv_esc(project_title)}"
      lines << ''
      lines << '=== 1. BẢNG THỐNG KÊ VÁN THÙNG & HỘP KHẤU ==='
      lines << 'STT,Mã tủ,Tên module,Tên chi tiết,Dài (mm),Rộng (mm),Dày (mm),SL,Diện tích (m²),Vật liệu,Dán cạnh,Ghi chú CNC'
      bom[:panels].each_with_index do |p, i|
        lines << [
          i + 1, p[:mod_code], p[:mod_name], p[:part_name],
          p[:length], p[:width], p[:thick], p[:qty], p[:area_m2],
          p[:material], p[:edge_band], p[:note]
        ].map { |v| csv_esc(v) }.join(',')
      end
      lines << ",,,,,,,,#{bom[:total_carcass_m2]},TỔNG DIỆN TÍCH VÁN THÙNG (m²),,"
      lines << ''
      lines << '=== 2. BẢNG BÓC CÁNH TỦ ==='
      lines << 'STT,Mã tủ,Tên module,Tên cánh,Kiểu mở,Rộng (mm),Cao (mm),Dày (mm),Diện tích (m²),SL Bản lề,Vật liệu,Quy cách kính/cánh'
      bom[:doors].each_with_index do |d, i|
        lines << [
          i + 1, d[:mod_code], d[:mod_name], d[:leaf_name], d[:swing],
          d[:w], d[:h], d[:thick], d[:area_m2], d[:hinges], d[:material], d[:note]
        ].map { |v| csv_esc(v) }.join(',')
      end
      lines << ",,,,,,,,#{bom[:total_door_m2]},TỔNG DIỆN TÍCH CÁNH (m²),,"
      lines << ''
      lines << '=== 3. TỔNG HỢP PHỤ KIỆN ==='
      lines << 'STT,Tên phụ kiện,Số lượng'
      bom[:hardware].each_with_index do |(k, v), i|
        lines << [i + 1, k, v].map { |x| csv_esc(x) }.join(',')
      end

      "\uFEFF" + lines.join("\r\n")
    end

    def self.csv_esc(val)
      s = val.to_s
      s.include?(',') || s.include?('"') || s.include?("\n") ? "\"#{s.gsub('"', '""')}\"" : s
    end
  end
end
