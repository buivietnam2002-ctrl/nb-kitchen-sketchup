# frozen_string_literal: true
# ==============================================================================
# NB TỦ BẾP V8 — BỘ XUẤT FILE AUTOCAD DXF 2D (AC1009 • TỶ LỆ 1:1 MM)
# - Đồng bộ hệ thống Layer & Linetype chuẩn CAD 2D NB
# - Xuất đầy đủ cho từng module: Mặt đứng, Mặt cắt B-B, Mặt đáy,
#   Phân rã Hồi Trái & Hồi Phải với biên dạng khấu thật & lỗ khoan CNC (CIRCLE)
# ==============================================================================

require_relative 'config'
require_relative 'cutout_engine'

module NBKitchenV8
  module Drawing2DDxf
    LAYERS = {
      'NB_KHUNG_TEN'    => 7, # Trắng/Đen
      'NB_THUNG_TU'     => 7, # Trắng/Đen
      'NB_CANH_TU'      => 3, # Xanh lá
      'NB_KY_HIEU_MO'   => 4, # Cyan (nét đứt)
      'NB_KHAU_TU'      => 1, # Đỏ
      'NB_LO_KHOAN_CNC' => 6, # Tím/Magenta
      'NB_KICH_THUOC'   => 2, # Vàng
      'NB_GHI_CHU'      => 8  # Xám
    }.freeze

    def self.generate(cabinets, opts = {})
      out = []
      emit_header(out)
      emit_tables(out)
      out.push('0', 'SECTION', '2', 'ENTITIES')

      cursor_y = 0.0
      cabinets.each_with_index do |cab, idx|
        cfg     = Config.normalize(cab[:cfg] || cab['cfg'] || {})
        g       = Config.carcass_geometry(cfg)
        cu      = CutoutEngine.compute(cfg)
        leaves  = Config.door_leaves(cfg)
        shelves = Config.shelf_z_positions(cfg)
        legs    = Config.leg_positions(cfg, Config.effective_cutouts(cfg))
        h_spec  = Config::HINGE_SPECS[cfg['d10_he_ban_le'].to_i] || Config::HINGE_SPECS[2]

        code = cab[:code] || cfg['code'] || "M#{idx + 1}"
        name = clean_dxf_text("#{code} - #{cab[:name] || cfg['name']} (#{g[:w].round}x#{g[:d].round}x#{g[:h].round}mm)")

        row_h = [g[:h], g[:d], g[:side_h]].max + 450.0
        base_y = cursor_y

        # Tiêu đề hàng module
        push_text(out, 'NB_KHUNG_TEN', 0.0, base_y + g[:h] + 220.0, "MODULE ##{idx + 1}: #{name}", 55.0)

        # 1. MẶT ĐỨNG (x = 0)
        x_elev = 0.0
        draw_elevation_dxf(out, x_elev, base_y, cfg, g, cu, leaves, shelves)

        # 2. MẶT CẮT B–B (bên phải Mặt đứng)
        x_sec = x_elev + g[:w] + 350.0
        draw_section_dxf(out, x_sec, base_y, cfg, g, cu, leaves, shelves)

        # 3. MẶT ĐÁY (bên phải Mặt cắt)
        x_bot = x_sec + g[:d] + 350.0
        draw_bottom_dxf(out, x_bot, base_y, g, cu, legs)

        # 4. PHÂN RÃ TẤM HỒI TRÁI & PHẢI + LỖ KHOAN CNC
        x_gl = x_bot + g[:bot_w] + 400.0
        draw_gable_dxf(out, x_gl, base_y, :hoi_trai, cfg, g, cu, leaves, h_spec)

        x_gr = x_gl + g[:sau_hoi] + 320.0
        draw_gable_dxf(out, x_gr, base_y, :hoi_phai, cfg, g, cu, leaves, h_spec)

        cursor_y -= row_h
      end

      out.push('0', 'ENDSEC', '0', 'EOF')
      out.join("\r\n") + "\r\n"
    end

    def self.emit_header(out)
      out.push(
        '0', 'SECTION', '2', 'HEADER',
        '9', '$ACADVER', '1', 'AC1009',
        '9', '$INSUNITS', '70', '4',
        '0', 'ENDSEC'
      )
    end

    def self.emit_tables(out)
      out.push(
        '0', 'SECTION', '2', 'TABLES',
        '0', 'TABLE', '2', 'LTYPE', '70', '2',
        '0', 'LTYPE', '2', 'CONTINUOUS', '70', '0', '3', 'Solid line', '72', '65', '73', '0', '40', '0.0',
        '0', 'LTYPE', '2', 'DASHED', '70', '0', '3', 'Dashed __ __', '72', '65', '73', '2', '40', '15.0', '49', '10.0', '49', '-5.0',
        '0', 'ENDTAB',
        '0', 'TABLE', '2', 'LAYER', '70', LAYERS.length.to_s
      )
      LAYERS.each do |lname, color|
        lt = (lname == 'NB_KY_HIEU_MO') ? 'DASHED' : 'CONTINUOUS'
        out.push('0', 'LAYER', '2', lname, '70', '0', '62', color.to_s, '6', lt)
      end
      out.push('0', 'ENDTAB', '0', 'ENDSEC')
    end

    def self.push_line(out, layer, x1, y1, x2, y2, dashed: false)
      return if Math.hypot(x2 - x1, y2 - y1) < 0.1
      out.push(
        '0', 'LINE', '8', layer,
        '6', dashed ? 'DASHED' : 'CONTINUOUS',
        '10', format('%.2f', x1), '20', format('%.2f', y1), '30', '0.00',
        '11', format('%.2f', x2), '21', format('%.2f', y2), '31', '0.00'
      )
    end

    def self.push_rect(out, layer, x, y, w, h, dashed: false)
      push_line(out, layer, x, y, x + w, y, dashed: dashed)
      push_line(out, layer, x + w, y, x + w, y + h, dashed: dashed)
      push_line(out, layer, x + w, y + h, x, y + h, dashed: dashed)
      push_line(out, layer, x, y + h, x, y, dashed: dashed)
    end

    def self.push_poly(out, layer, pts, ox, oy, dashed: false)
      return if pts.nil? || pts.length < 2
      n = pts.length
      n.times do |i|
        a = pts[i]; b = pts[(i + 1) % n]
        push_line(out, layer, ox + a[0], oy + a[1], ox + b[0], oy + b[1], dashed: dashed)
      end
    end

    def self.push_circle(out, layer, cx, cy, r)
      return if r <= 0.1
      out.push(
        '0', 'CIRCLE', '8', layer,
        '10', format('%.2f', cx), '20', format('%.2f', cy), '30', '0.00',
        '40', format('%.2f', r)
      )
    end

    def self.push_text(out, layer, x, y, txt, ht = 35.0, rot = 0.0)
      s = clean_dxf_text(txt)
      return if s.empty?
      out.push(
        '0', 'TEXT', '8', layer,
        '10', format('%.2f', x), '20', format('%.2f', y), '30', '0.00',
        '40', format('%.1f', ht), '50', format('%.1f', rot),
        '1', s
      )
    end

    def self.push_dim_h(out, x1, y_geom, x2, y_dim, label)
      push_line(out, 'NB_KICH_THUOC', x1, y_geom, x1, y_dim + 15.0)
      push_line(out, 'NB_KICH_THUOC', x2, y_geom, x2, y_dim + 15.0)
      push_line(out, 'NB_KICH_THUOC', x1 - 12.0, y_dim, x2 + 12.0, y_dim)
      push_line(out, 'NB_KICH_THUOC', x1 - 12.0, y_dim - 12.0, x1 + 12.0, y_dim + 12.0)
      push_line(out, 'NB_KICH_THUOC', x2 - 12.0, y_dim - 12.0, x2 + 12.0, y_dim + 12.0)
      push_text(out, 'NB_KICH_THUOC', (x1 + x2) * 0.5 - 35.0, y_dim + 18.0, label, 30.0)
    end

    def self.push_dim_v(out, x_geom, y1, y2, x_dim, label)
      push_line(out, 'NB_KICH_THUOC', x_geom, y1, x_dim - 15.0, y1)
      push_line(out, 'NB_KICH_THUOC', x_geom, y2, x_dim - 15.0, y2)
      push_line(out, 'NB_KICH_THUOC', x_dim, y1 - 12.0, x_dim, y2 + 12.0)
      push_line(out, 'NB_KICH_THUOC', x_dim - 12.0, y1 - 12.0, x_dim + 12.0, y1 + 12.0)
      push_line(out, 'NB_KICH_THUOC', x_dim - 12.0, y2 - 12.0, x_dim + 12.0, y2 + 12.0)
      push_text(out, 'NB_KICH_THUOC', x_dim - 24.0, (y1 + y2) * 0.5 - 30.0, label, 30.0, 90.0)
    end

    def self.draw_elevation_dxf(out, ox, oy, cfg, g, cu, leaves, shelves)
      push_text(out, 'NB_GHI_CHU', ox, oy - 90.0, 'MAT DUNG (1:1)', 35.0)
      push_rect(out, 'NB_THUNG_TU', ox, oy + g[:h_chan], g[:w], g[:h] - g[:h_chan])
      if g[:h_chan] > 0
        push_line(out, 'NB_GHI_CHU', ox, oy, ox + g[:w], oy, dashed: true)
      end
      shelves.each do |sh|
        push_rect(out, 'NB_GHI_CHU', ox + g[:bt], oy + sh[:z], g[:inner_w], g[:bt], dashed: true)
      end

      leaves.each do |lf|
        lx = ox + lf[:x]; ly = oy + lf[:z]; lw = lf[:w]; lh = lf[:h]
        push_rect(out, 'NB_CANH_TU', lx, ly, lw, lh)
        case lf[:kind]
        when :swing_left
          push_line(out, 'NB_KY_HIEU_MO', lx + lw, ly, lx, ly + lh * 0.5, dashed: true)
          push_line(out, 'NB_KY_HIEU_MO', lx, ly + lh * 0.5, lx + lw, ly + lh, dashed: true)
        when :swing_right
          push_line(out, 'NB_KY_HIEU_MO', lx, ly, lx + lw, ly + lh * 0.5, dashed: true)
          push_line(out, 'NB_KY_HIEU_MO', lx + lw, ly + lh * 0.5, lx, ly + lh, dashed: true)
        when :flip_single, :flip_blum_top, :flip_blum_bot, :flip_piston_top, :flip_piston_bot
          push_line(out, 'NB_KY_HIEU_MO', lx, ly, lx + lw * 0.5, ly + lh, dashed: true)
          push_line(out, 'NB_KY_HIEU_MO', lx + lw * 0.5, ly + lh, lx + lw, ly, dashed: true)
        when :drawer
          push_line(out, 'NB_KY_HIEU_MO', lx + lw * 0.3, ly + lh * 0.72, lx + lw * 0.7, ly + lh * 0.72)
        when :drop_down
          push_line(out, 'NB_KY_HIEU_MO', lx, ly + lh, lx + lw * 0.5, ly, dashed: true)
          push_line(out, 'NB_KY_HIEU_MO', lx + lw * 0.5, ly, lx + lw, ly + lh, dashed: true)
        end
      end

      cu[:items].each do |it|
        if it[:x0] && it[:z0]
          push_rect(out, 'NB_KHAU_TU', ox + it[:x0], oy + it[:z0], it[:x1] - it[:x0], it[:z1] - it[:z0], dashed: true)
          push_line(out, 'NB_KHAU_TU', ox + it[:x0], oy + it[:z0], ox + it[:x1], oy + it[:z1])
          push_text(out, 'NB_KHAU_TU', ox + it[:x0] + 10.0, oy + it[:z0] + 20.0, "KHAU #{it[:cu_w].round}x#{it[:cu_h].round}", 24.0)
        elsif it[:kind] == 'round_hole' && it[:panel] == 'hau'
          push_circle(out, 'NB_LO_KHOAN_CNC', ox + g[:back_x0] + it[:cx], oy + g[:back_z0] + it[:cy], it[:dia] * 0.5)
        end
      end

      push_dim_h(out, ox, oy + g[:h], ox + g[:w], oy + g[:h] + 90.0, g[:w].round.to_s)
      push_dim_v(out, ox, oy, oy + g[:h], ox - 90.0, g[:h].round.to_s)
    end

    def self.draw_section_dxf(out, ox, oy, cfg, g, cu, leaves, shelves)
      push_text(out, 'NB_GHI_CHU', ox, oy - 90.0, 'MAT CAT B-B (1:1)', 35.0)
      gable = cu[:panels][:hoi_trai]
      # lật trục U sao cho mặt sau (y=D) bên trái, mặt trước (y=0) bên phải
      (gable[:outer_loops] || []).each do |lp|
        flipped = lp.map { |u, v| [g[:d] - u, g[:side_z0] + v] }
        push_poly(out, 'NB_THUNG_TU', flipped, ox, oy)
      end
      push_rect(out, 'NB_THUNG_TU', ox + (g[:d] - g[:bot_d]), oy + g[:bot_z0], g[:bot_d], g[:bt])
      if g[:noc_kin]
        push_rect(out, 'NB_THUNG_TU', ox + (g[:d] - g[:top_d]), oy + g[:top_z0], g[:top_d], g[:bt])
      elsif g[:so_xa] >= 1
        push_rect(out, 'NB_THUNG_TU', ox + (g[:d] - g[:top_y0] - g[:top_d]), oy + g[:top_z0], g[:top_d], g[:top_h])
      end
      shelves.each do |sh|
        push_rect(out, 'NB_THUNG_TU', ox + (g[:d] - g[:shelf_y0] - g[:shelf_d]), oy + sh[:z], g[:shelf_d], g[:bt])
      end
      door_t = (cfg['b01_loai_canh'].to_i >= 3) ? 18.0 : cfg['d03_day_canh'].to_f
      leaves.each do |lf|
        push_rect(out, 'NB_CANH_TU', ox + g[:d] + 2.0, oy + lf[:z], door_t, lf[:h])
      end
      cu[:closure_panels].each do |cp|
        push_rect(out, 'NB_KHAU_TU', ox + (g[:d] - cp[:y] - cp[:d]), oy + cp[:z], cp[:d], cp[:h])
      end
      push_dim_h(out, ox, oy + g[:h], ox + g[:d], oy + g[:h] + 90.0, "D=#{g[:d].round}")
    end

    def self.draw_bottom_dxf(out, ox, oy, g, cu, legs)
      push_text(out, 'NB_GHI_CHU', ox, oy - 90.0, 'MAT DAY & LO CHAN (1:1)', 35.0)
      day = cu[:panels][:day]
      (day[:outer_loops] || []).each { |lp| push_poly(out, 'NB_THUNG_TU', lp, ox, oy) }
      (day[:hole_loops] || []).each  { |hl| push_poly(out, 'NB_KHAU_TU', hl, ox, oy) }
      (day[:round_holes] || []).each { |rh| push_circle(out, 'NB_LO_KHOAN_CNC', ox + rh[:cx], oy + rh[:cy], rh[:r]) }

      legs.each do |lg|
        cx = ox + (lg[:x] - g[:bot_x0]); cy = oy + lg[:y]
        push_circle(out, 'NB_GHI_CHU', cx, cy, 16.0)
        [[-21.2, -21.2], [21.2, -21.2], [-21.2, 21.2], [21.2, 21.2]].each do |dx, dy|
          push_circle(out, 'NB_LO_KHOAN_CNC', cx + dx, cy + dy, 1.5)
        end
      end
      push_dim_h(out, ox, oy + g[:bot_d], ox + g[:bot_w], oy + g[:bot_d] + 90.0, g[:bot_w].round.to_s)
    end

    def self.draw_gable_dxf(out, ox, oy, sym, cfg, g, cu, leaves, h_spec)
      is_right = (sym == :hoi_phai)
      lbl = is_right ? 'HOI PHAI CNC' : 'HOI TRAI CNC'
      push_text(out, 'NB_GHI_CHU', ox, oy - 90.0, "#{lbl} (#{g[:sau_hoi].round}x#{g[:side_h].round})", 32.0)

      pgeo = cu[:panels][sym]
      (pgeo[:outer_loops] || []).each { |lp| push_poly(out, 'NB_THUNG_TU', lp, ox, oy) }
      (pgeo[:hole_loops] || []).each  { |hl| push_poly(out, 'NB_KHAU_TU', hl, ox, oy) }
      (pgeo[:round_holes] || []).each { |rh| push_circle(out, 'NB_LO_KHOAN_CNC', ox + rh[:cx], oy + rh[:cy], rh[:r]) }

      # Lỗ khoan đế bản lề CNC chuẩn đường kính Ø3mm (r=1.5)
      kc_mep = cfg['d06_kc_bl_mep'].to_f
      leaves.select { |lf| is_right ? lf[:kind] == :swing_right : lf[:kind] == :swing_left }.each do |lf|
        Config.hinge_positions_for_span(lf[:h], kc_mep).each do |dz|
          v_mm = lf[:z] + dz - g[:side_z0]
          next if v_mm < 15.0 || v_mm > g[:side_h] - 15.0
          sb = h_spec[:setback]; ptch = h_spec[:pitch]; r = (h_spec[:dia] || 3.0) * 0.5
          pts = case h_spec[:layout]
                when :horiz then [[sb, v_mm], [sb + ptch, v_mm]]
                when :quad  then [[sb, v_mm - ptch / 2.0], [sb, v_mm + ptch / 2.0], [sb + 13.0, v_mm - ptch / 2.0], [sb + 13.0, v_mm + ptch / 2.0]]
                else             [[sb, v_mm - ptch / 2.0], [sb, v_mm + ptch / 2.0]]
                end
          pts.each { |hu, hv| push_circle(out, 'NB_LO_KHOAN_CNC', ox + hu, oy + hv, r) }
        end
      end

      # Lỗ khoan ray ngăn kéo (37mm bước 32mm)
      leaves.select { |lf| lf[:kind] == :drawer }.each do |lf|
        v_ray = (lf[:z] + g[:bt] + 35.0) - g[:side_z0]
        next if v_ray < 15.0 || v_ray > g[:side_h] - 15.0
        ray_len = [[cfg['d09_chieu_sau_ray'].to_f, g[:sau_hoi] - 45.0].min, 220.0].max
        push_line(out, 'NB_KY_HIEU_MO', ox + 37.0, oy + v_ray, ox + 37.0 + ray_len, oy + v_ray, dashed: true)
        [37.0, 69.0, 197.0, 37.0 + ray_len - 32.0].select { |u| u < g[:sau_hoi] - 10.0 }.each do |hu|
          push_circle(out, 'NB_LO_KHOAN_CNC', ox + hu, oy + v_ray, 2.5)
        end
      end

      push_dim_h(out, ox, oy + g[:side_h], ox + g[:sau_hoi], oy + g[:side_h] + 90.0, g[:sau_hoi].round.to_s)
      push_dim_v(out, ox + g[:sau_hoi], oy, oy + g[:side_h], ox + g[:sau_hoi] + 90.0, g[:side_h].round.to_s)
    end

    # Chuyển chuỗi tiếng Việt có dấu sang ASCII sạch cho DXF AC1009 (tránh lỗi font trên AutoCAD cũ)
    def self.clean_dxf_text(str)
      s = str.to_s
      map = {
        'à'=>'a','á'=>'a','ạ'=>'a','ả'=>'a','ã'=>'a','â'=>'a','ầ'=>'a','ấ'=>'a','ậ'=>'a','ẩ'=>'a','ẫ'=>'a','ă'=>'a','ằ'=>'a','ắ'=>'a','ặ'=>'a','ẳ'=>'a','ẵ'=>'a',
        'è'=>'e','é'=>'e','ẹ'=>'e','ẻ'=>'e','ẽ'=>'e','ê'=>'e','ề'=>'e','ế'=>'e','ệ'=>'e','ể'=>'e','ễ'=>'e',
        'ì'=>'i','í'=>'i','ị'=>'i','ỉ'=>'i','ĩ'=>'i',
        'ò'=>'o','ó'=>'o','ọ'=>'o','ỏ'=>'o','õ'=>'o','ô'=>'o','ồ'=>'o','ố'=>'o','ộ'=>'o','ổ'=>'o','ỗ'=>'o','ơ'=>'o','ờ'=>'o','ớ'=>'o','ợ'=>'o','ở'=>'o','ỡ'=>'o',
        'ù'=>'u','ú'=>'u','ụ'=>'u','ủ'=>'u','ũ'=>'u','ư'=>'u','ừ'=>'u','ứ'=>'u','ự'=>'u','ử'=>'u','ữ'=>'u',
        'ỳ'=>'y','ý'=>'y','ỵ'=>'y','ỷ'=>'y','ỹ'=>'y','đ'=>'d',
        'À'=>'A','Á'=>'A','Ạ'=>'A','Ả'=>'A','Ã'=>'A','Â'=>'A','Ầ'=>'A','Ấ'=>'A','Ậ'=>'A','Ẩ'=>'A','Ẫ'=>'A','Ă'=>'A','Ằ'=>'A','Ắ'=>'A','Ặ'=>'A','Ẳ'=>'A','Ẵ'=>'A',
        'È'=>'E','É'=>'E','Ẹ'=>'E','Ẻ'=>'E','Ẽ'=>'E','Ê'=>'E','Ề'=>'E','Ế'=>'E','Ệ'=>'E','Ể'=>'E','Ễ'=>'E',
        'Ì'=>'I','Í'=>'I','Ị'=>'I','Ỉ'=>'I','Ĩ'=>'I',
        'Ò'=>'O','Ó'=>'O','Ọ'=>'O','Ỏ'=>'O','Õ'=>'O','Ô'=>'O','Ồ'=>'O','Ố'=>'O','Ộ'=>'O','Ổ'=>'O','Ỗ'=>'O','Ơ'=>'O','Ờ'=>'O','Ớ'=>'O','Ợ'=>'O','Ở'=>'O','Ỡ'=>'O',
        'Ù'=>'U','Ú'=>'U','Ụ'=>'U','Ủ'=>'U','Ũ'=>'U','Ư'=>'U','Ừ'=>'U','Ứ'=>'U','Ự'=>'U','Ử'=>'U','Ữ'=>'U',
        'Ỳ'=>'Y','Ý'=>'Y','Ỵ'=>'Y','Ỷ'=>'Y','Ỹ'=>'Y','Đ'=>'D',
        '×'=>'x','Ø'=>'D','–'=>'-','—'=>'-','•'=>'|'
      }
      s.chars.map { |ch| map[ch] || ch }.join.gsub(/[^\x20-\x7E]/, '')
    end
  end
end
