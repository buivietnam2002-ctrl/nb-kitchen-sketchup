# frozen_string_literal: true
# ==============================================================================
# NB TỦ BẾP V8 — BỘ DỰNG HÌNH HỌC 3D CHUẨN SOLID CNC
# - Tấm ván đa giác khấu & khoét lỗ (L-shape, chữ U, lỗ chữ nhật, lỗ tròn Ø)
# - Cánh gỗ phẳng, cánh gỗ vát 45° (trên cho tủ dưới / dưới cho tủ treo)
# - Cánh kính khung nhôm 20mm & 53mm (bo cong 20 điểm) cắt vát 45° + kính vát 2mm
# - Hộp ngăn kéo 5 chi tiết + ray trượt bi/âm
# - Bản lề CNC (Blum 19/32 ngang, Blum 37/32 dọc, Häfele 4 lỗ), Tay nâng Blum HF,
#   Piston thủy lực, Chân nhựa tăng chỉnh & Ke treo tường
# ==============================================================================

require_relative 'config'

module NBKitchenV8
  module GeometryHelpers
    def self.ensure_tags(model)
      tags = {}
      Config::TAGS.each do |name|
        tags[name] = model.layers[name] || model.layers.add(name)
      end
      tags
    end

    def self.ensure_materials(model)
      mats = {}
      Config::MATERIALS.each do |key, (name, rgb, alpha)|
        mat = model.materials[name] || model.materials.add(name)
        mat.color = rgb
        mat.alpha = alpha
        mats[key] = mat
      end
      mats
    end

    def self.paint_all(ents, mat)
      return unless mat
      ents.grep(Sketchup::Face).each do |f|
        f.material = mat
        f.back_material = mat
      end
    end

    # Tạo hộp chữ nhật 3D chuẩn solid
    def self.add_box(parent_ents, x, y, z, w, d, h, mat, layer, name)
      return nil if w <= 0.5 || d <= 0.5 || h <= 0.5
      grp = parent_ents.add_group
      grp.name = name
      grp.layer = layer if layer
      ents = grp.entities
      pts = [
        [x.mm,       y.mm,       z.mm],
        [(x + w).mm, y.mm,       z.mm],
        [(x + w).mm, (y + d).mm, z.mm],
        [x.mm,       (y + d).mm, z.mm]
      ]
      face = ents.add_face(pts)
      if face
        face.reverse! if face.normal.z < 0
        face.pushpull(h.mm)
      end
      paint_all(ents, mat)
      grp
    end

    # Dựng tấm ván từ hình học 2D đã khấu/khoét của CutoutEngine
    # plane:
    #   :yz -> (u=Y, v=Z) đặt tại X = origin_mm[0], extrude theo +X
    #   :xy -> (u=X, v=Y) đặt tại Z = origin_mm[2], extrude theo +Z
    #   :xz -> (u=X, v=Z) đặt tại Y = origin_mm[1], extrude theo +Y
    def self.add_extruded_panel(parent_ents, panel_geo, plane, origin_mm, thickness_mm, mat, layer, name)
      return nil if thickness_mm <= 0.5
      outer_loops = panel_geo[:outer_loops] || []
      return nil if outer_loops.empty?

      grp = parent_ents.add_group
      grp.name = name
      grp.layer = layer if layer
      ents = grp.entities

      ox, oy, oz = origin_mm.map(&:to_f)
      to_3d = lambda do |u, v|
        case plane
        when :yz then [ox.mm, (oy + u).mm, (oz + v).mm]
        when :xy then [(ox + u).mm, (oy + v).mm, oz.mm]
        when :xz then [(ox + u).mm, oy.mm, (oz + v).mm]
        end
      end

      normal_axis = case plane
                    when :yz then [1, 0, 0]
                    when :xy then [0, 0, 1]
                    when :xz then [0, 1, 0]
                    end

      # 1. Vẽ các vòng bao ngoài
      outer_faces = []
      outer_loops.each do |lp|
        pts3 = lp.map { |u, v| to_3d.call(u, v) }
        f = (ents.add_face(pts3) rescue nil)
        outer_faces << f if f
      end

      # 2. Cắt bỏ lỗ chữ nhật nội bộ (hole_loops)
      (panel_geo[:hole_loops] || []).each do |hlp|
        pts3 = hlp.map { |u, v| to_3d.call(u, v) }
        hf = (ents.add_face(pts3) rescue nil)
        hf.erase! if hf && hf.valid?
      end

      # 3. Cắt bỏ lỗ tròn Ø xuyên tấm (round_holes)
      (panel_geo[:round_holes] || []).each do |rh|
        center = to_3d.call(rh[:cx], rh[:cy])
        edges = ents.add_circle(center, normal_axis, rh[:r].mm, 24)
        next unless edges && !edges.empty?
        # Tìm mặt tròn nằm bên trong vòng tròn và xóa
        inner_face = ents.grep(Sketchup::Face).find do |fc|
          fc.valid? && (fc.edges - edges).empty?
        end
        inner_face.erase! if inner_face && inner_face.valid?
      end

      # 4. Đẩy khối theo đúng pháp tuyến dương
      ents.grep(Sketchup::Face).to_a.each do |fc|
        next unless fc.valid?
        dot = fc.normal.x * normal_axis[0] + fc.normal.y * normal_axis[1] + fc.normal.z * normal_axis[2]
        fc.reverse! if dot < 0
        fc.pushpull(thickness_mm.mm)
      end

      paint_all(ents, mat)
      grp
    end

    # Dựng khối loft giữa 2 vòng điểm 3D (dùng cho thanh nhôm 45° & kính vát 2mm)
    def self.add_loft_solid(ents, loop1, loop2, mat, hide_cap1 = false, hide_cap2 = false)
      n = loop1.length
      n.times do |i|
        j = (i + 1) % n
        ents.add_face([loop1[i], loop1[j], loop2[j], loop2[i]]) rescue nil
      end
      f1 = (ents.add_face(loop1) rescue nil)
      f2 = (ents.add_face(loop2) rescue nil)
      if hide_cap1 && f1 && f1.valid?
        f1.edges.each { |e| e.hidden = true }
        f1.erase!
      end
      if hide_cap2 && f2 && f2.valid?
        f2.edges.each { |e| e.hidden = true }
        f2.erase!
      end
      paint_all(ents, mat)
    end

    # Dựng cánh gỗ phẳng hoặc cánh gỗ vát 45° (vát mép trên cho tủ dưới, vát mép dưới cho tủ treo)
    def self.add_wood_door(parent_ents, x, y, z, w, d, h, bevel_edge, mat, layer, name)
      return add_box(parent_ents, x, y, z, w, d, h, mat, layer, name) if bevel_edge == :none

      grp = parent_ents.add_group
      grp.name = name
      grp.layer = layer if layer
      ents = grp.entities

      bev = [d, h * 0.25].min
      prof = if bevel_edge == :bottom
               # Vát cạnh dưới cho tủ treo (mặt trước tụt lên ở mép dưới)
               [[0.0, bev], [d, 0.0], [d, h], [0.0, h]]
             else
               # Vát cạnh trên cho tủ dưới & ngăn kéo
               [[0.0, 0.0], [d, 0.0], [d, h - bev], [0.0, h]]
             end

      l1 = prof.map { |py, pz| [x.mm,       (y + py).mm, (z + pz).mm] }
      l2 = prof.map { |py, pz| [(x + w).mm, (y + py).mm, (z + pz).mm] }
      add_loft_solid(ents, l1, l2, mat)
      grp
    end

    # Dựng cánh kính khung nhôm 20mm hoặc 53mm (cắt vát 45° chính xác theo kích thước W × H, không méo profile!)
    def self.add_alu_glass_door(parent_ents, x, y, z, w, h, profile, p_w, glass_t, glass_mat, alu_mat, tags, name)
      grp = parent_ents.add_group
      grp.name = name
      grp.layer = tags['04_Canh_Nhom'] if tags['04_Canh_Nhom']
      ents = grp.entities

      pw = [p_w.to_f, (w * 0.45), (h * 0.45)].min
      scale_u = p_w.to_f > 0 ? (pw / p_w.to_f) : 1.0
      d_max = 18.0

      # 4 thanh khung nhôm vát góc 45° chuẩn thực tế (Trái, Phải, Dưới, Trên)
      # Hệ tọa độ local trong group cánh: X=0..w, Y=0..18 (0 là mặt trước kính), Z=0..h
      ty = ->(v) { (y + d_max - v).mm }
      su = ->(u) { u * scale_u }

      # Thanh Trái (chạy từ Z=0 -> h, vát 45° hai đầu)
      l_bl = profile.map { |u, v| [(x + su.call(u)).mm, ty.call(v), (z + su.call(u)).mm] }
      l_tl = profile.map { |u, v| [(x + su.call(u)).mm, ty.call(v), (z + h - su.call(u)).mm] }
      g_l = ents.add_group; g_l.name = 'Thanh_Nhom_Trai'; g_l.layer = tags['04_Canh_Nhom']
      add_loft_solid(g_l.entities, l_bl, l_tl, alu_mat)

      # Thanh Phải
      l_br = profile.map { |u, v| [(x + w - su.call(u)).mm, ty.call(v), (z + su.call(u)).mm] }
      l_tr = profile.map { |u, v| [(x + w - su.call(u)).mm, ty.call(v), (z + h - su.call(u)).mm] }
      g_r = ents.add_group; g_r.name = 'Thanh_Nhom_Phai'; g_r.layer = tags['04_Canh_Nhom']
      add_loft_solid(g_r.entities, l_br, l_tr, alu_mat)

      # Thanh Dưới
      g_b = ents.add_group; g_b.name = 'Thanh_Nhom_Duoi'; g_b.layer = tags['04_Canh_Nhom']
      add_loft_solid(g_b.entities, l_bl, l_br, alu_mat)

      # Thanh Trên
      g_t = ents.add_group; g_t.name = 'Thanh_Nhom_Tren'; g_t.layer = tags['04_Canh_Nhom']
      add_loft_solid(g_t.entities, l_tl, l_tr, alu_mat)

      # Tấm kính vát cạnh 2mm (trừ 4mm mỗi chiều theo rãnh nhôm 2mm)
      g_kinh = ents.add_group
      g_kinh.name = 'Kinh_Vat_2mm'
      g_kinh.layer = tags['04_Canh_Kinh'] if tags['04_Canh_Kinh']
      gx = x + 2.0
      gz = z + 2.0
      gw = [w - 4.0, 20.0].max
      gh = [h - 4.0, 20.0].max
      gy = y - (glass_t - 3.0)
      gd = [glass_t.to_f, 3.0].max
      bv = [2.0, gd * 0.45].min

      l_back  = [[gx.mm, (gy + gd).mm, gz.mm], [(gx + gw).mm, (gy + gd).mm, gz.mm], [(gx + gw).mm, (gy + gd).mm, (gz + gh).mm], [gx.mm, (gy + gd).mm, (gz + gh).mm]]
      l_mid   = [[gx.mm, (gy + bv).mm, gz.mm], [(gx + gw).mm, (gy + bv).mm, gz.mm], [(gx + gw).mm, (gy + bv).mm, (gz + gh).mm], [gx.mm, (gy + bv).mm, (gz + gh).mm]]
      l_front = [[(gx + bv).mm, gy.mm, (gz + bv).mm], [(gx + gw - bv).mm, gy.mm, (gz + bv).mm], [(gx + gw - bv).mm, gy.mm, (gz + gh - bv).mm], [(gx + bv).mm, gy.mm, (gz + gh - bv).mm]]

      add_loft_solid(g_kinh.entities, l_back, l_mid, glass_mat, false, true)
      add_loft_solid(g_kinh.entities, l_mid, l_front, glass_mat, true, false)

      grp
    end

    # Dựng chân nhựa tăng chỉnh 3D (đế vuông 58×58, thân Ø32, đế chân Ø44)
    def self.add_plastic_leg(parent_ents, cx, cy, h_chan, mat, layer, name)
      return nil if h_chan <= 15.0
      grp = parent_ents.add_group
      grp.name = name
      grp.layer = layer if layer
      ents = grp.entities

      top_t = [5.0, h_chan * 0.15].min
      foot_t = [14.0, h_chan * 0.3].min
      body_h = [h_chan - top_t - foot_t, 5.0].max

      # Đế bắt vít vuông trên cùng
      f_top = ents.add_face([
        [(cx - 29.0).mm, (cy - 29.0).mm, (h_chan - top_t).mm],
        [(cx + 29.0).mm, (cy - 29.0).mm, (h_chan - top_t).mm],
        [(cx + 29.0).mm, (cy + 29.0).mm, (h_chan - top_t).mm],
        [(cx - 29.0).mm, (cy + 29.0).mm, (h_chan - top_t).mm]
      ])
      if f_top
        f_top.reverse! if f_top.normal.z < 0
        f_top.pushpull(top_t.mm)
      end

      # Thân trụ Ø32
      c_body = ents.add_circle([cx.mm, cy.mm, foot_t.mm], [0, 0, 1], 16.mm, 20)
      f_body = ents.add_face(c_body)
      if f_body
        f_body.reverse! if f_body.normal.z < 0
        f_body.pushpull(body_h.mm)
      end

      # Chân đế tăng chỉnh Ø44
      c_foot = ents.add_circle([cx.mm, cy.mm, 0.mm], [0, 0, 1], 22.mm, 20)
      f_foot = ents.add_face(c_foot)
      if f_foot
        f_foot.reverse! if f_foot.normal.z < 0
        f_foot.pushpull(foot_t.mm)
      end

      paint_all(ents, mat)
      grp
    end

    # Dựng lỗ chén bản lề Ø35mm + 2 lỗ vít Ø4 trên mặt sau cánh
    # orientation: :left, :right, :top, :bottom
    def self.add_hinge_cup(parent_ents, cx, cy, cz, orientation, mat, layer, name)
      grp = parent_ents.add_group
      grp.name = name
      grp.layer = layer if layer
      ents = grp.entities

      # Chén Ø35mm khoan từ mặt sau cánh (Y = cy) vào sâu 12mm hướng -Y
      f_cup = ents.add_face(ents.add_circle([cx.mm, cy.mm, cz.mm], [0, -1, 0], 17.5.mm, 24))
      if f_cup
        f_cup.reverse! if f_cup.normal.y > 0
        f_cup.pushpull(12.mm)
      end

      screw_offsets = case orientation
                      when :left   then [[9.5, -22.5],  [9.5, 22.5]]
                      when :right  then [[-9.5, -22.5], [-9.5, 22.5]]
                      when :top    then [[-22.5, -9.5], [22.5, -9.5]]
                      when :bottom then [[-22.5, 9.5],  [22.5, 9.5]]
                      else              [[9.5, -22.5],  [9.5, 22.5]]
                      end

      screw_offsets.each do |dx, dz|
        fv = ents.add_face(ents.add_circle([(cx + dx).mm, cy.mm, (cz + dz).mm], [0, -1, 0], 2.0.mm, 12))
        if fv
          fv.reverse! if fv.normal.y > 0
          fv.pushpull(10.mm)
        end
      end

      paint_all(ents, mat)
      grp
    end

    # Dựng lỗ định vị đế bản lề trên mặt trong Hồi (hoặc mặt dưới Nóc/Đợt cho cánh lật)
    # surface: :left_gable (+X vào gỗ -X), :right_gable (-X vào gỗ +X), :underside (từ dưới lên +Z)
    def self.add_hinge_plate_holes(parent_ents, x, z, surface, hinge_spec, mat, layer, name)
      grp = parent_ents.add_group
      grp.name = name
      grp.layer = layer if layer
      ents = grp.entities

      sb    = hinge_spec[:setback]
      pitch = hinge_spec[:pitch]
      r     = (hinge_spec[:dia] || 3.0) * 0.5
      lay   = hinge_spec[:layout]

      if surface == :underside
        # Đế bản lề bắt trên mặt dưới nóc/đợt (cho cánh lật)
        pts = case lay
              when :horiz then [[x, sb], [x, sb + pitch]]
              when :quad  then [[x - pitch / 2.0, sb], [x + pitch / 2.0, sb], [x - pitch / 2.0, sb + 13.0], [x + pitch / 2.0, sb + 13.0]]
              else             [[x - pitch / 2.0, sb], [x + pitch / 2.0, sb]]
              end
        pts.each do |px, py|
          fh = ents.add_face(ents.add_circle([px.mm, py.mm, z.mm], [0, 0, 1], r.mm, 14))
          if fh
            fh.reverse! if fh.normal.z < 0
            fh.pushpull(10.mm)
          end
        end
      else
        dir_x = (surface == :left_gable) ? -1 : 1
        pts = case lay
              when :horiz then [[sb, z], [sb + pitch, z]]
              when :quad  then [[sb, z - pitch / 2.0], [sb, z + pitch / 2.0], [sb + 13.0, z - pitch / 2.0], [sb + 13.0, z + pitch / 2.0]]
              else             [[sb, z - pitch / 2.0], [sb, z + pitch / 2.0]]
              end
        pts.each do |py, pz|
          fh = ents.add_face(ents.add_circle([x.mm, py.mm, pz.mm], [dir_x, 0, 0], r.mm, 14))
          if fh
            fh.reverse! if (fh.normal.x * dir_x) < 0
            fh.pushpull(10.mm)
          end
        end
      end

      paint_all(ents, mat)
      grp
    end

    # Dựng hộp ngăn kéo 5 chi tiết thực tế (2 thành bên, trước trong, sau, đáy 9mm) + 2 ray trượt
    def self.add_drawer_box(parent_ents, x, y, z, w, d, h, bt, mat_box, mat_slide, tags, name)
      return nil if w < 60.0 || d < 100.0 || h < 50.0
      grp = parent_ents.add_group
      grp.name = name
      grp.layer = tags['05_Ngan_Keo'] if tags['05_Ngan_Keo']
      ents = grp.entities

      side_t = [bt, 16.0].min
      bot_t  = 9.0
      inner_w = [w - 2.0 * side_t, 20.0].max

      # Thành trái & Thành phải
      add_box(ents, x,              y, z, side_t, d, h, mat_box, tags['05_Ngan_Keo'], 'Thanh_NK_Trai')
      add_box(ents, x + w - side_t, y, z, side_t, d, h, mat_box, tags['05_Ngan_Keo'], 'Thanh_NK_Phai')
      # Thành trước trong & Thành sau
      add_box(ents, x + side_t, y,          z + bot_t, inner_w, side_t, h - bot_t, mat_box, tags['05_Ngan_Keo'], 'Thanh_NK_Truoc')
      add_box(ents, x + side_t, y + d - side_t, z + bot_t, inner_w, side_t, h - bot_t, mat_box, tags['05_Ngan_Keo'], 'Thanh_NK_Sau')
      # Đáy ngăn kéo 9mm
      add_box(ents, x + side_t, y, z, inner_w, d, bot_t, mat_box, tags['05_Ngan_Keo'], 'Day_NK_9mm')

      # 2 thanh ray trượt bi / ray âm 2 bên (rộng 12.7mm, cao 45mm)
      slide_h = [45.0, h * 0.5].min
      add_box(ents, x - 12.7, y + 5.0, z + 15.0, 12.0, [d - 10.0, 200.0].max, slide_h, mat_slide, tags['06_Ban_Le_CNC'], 'Ray_Truot_Trai')
      add_box(ents, x + w + 0.7, y + 5.0, z + 15.0, 12.0, [d - 10.0, 200.0].max, slide_h, mat_slide, tags['06_Ban_Le_CNC'], 'Ray_Truot_Phai')

      grp
    end

    # Dựng bộ tay nâng Blum Aventos HF (hộp lực + tay đòn 2 bên hồi tủ treo)
    def self.add_blum_hf_hardware(parent_ents, g, mat_body, mat_arm, layer)
      grp = parent_ents.add_group
      grp.name = 'Bo_Tay_Nang_Blum_HF'
      grp.layer = layer if layer
      ents = grp.entities

      bt = g[:bt]
      top_z = g[:h] - bt
      box_d = 128.0
      box_h = 190.0
      box_t = 22.0
      z0 = [top_z - box_h - 32.0, g[:h_chan] + bt + 20.0].max
      y0 = 37.0

      # Hộp cơ cấu lực Trái & Phải
      add_box(ents, bt,                   y0, z0, box_t, box_d, box_h, mat_body, layer, 'Hop_Luc_Blum_Trai')
      add_box(ents, g[:w] - bt - box_t,   y0, z0, box_t, box_d, box_h, mat_body, layer, 'Hop_Luc_Blum_Phai')

      # Thanh đòn tay nâng hướng về cánh
      arm_len = [g[:door_h] * 0.42, 220.0].min
      add_box(ents, bt + 6.0,               10.0, z0 + 25.0, 10.0, 40.0, arm_len, mat_arm, layer, 'Tay_Don_Blum_Trai')
      add_box(ents, g[:w] - bt - 16.0,      10.0, z0 + 25.0, 10.0, 40.0, arm_len, mat_arm, layer, 'Tay_Don_Blum_Phai')

      grp
    end

    # Dựng cặp Piston thủy lực cho cánh lật mở đơn / 2 tầng
    def self.add_piston_pair(parent_ents, g, z_top_compartment, h_compartment, mat_arm, layer, name)
      grp = parent_ents.add_group
      grp.name = name
      grp.layer = layer if layer
      ents = grp.entities

      bt = g[:bt]
      p_len = [[h_compartment * 0.55, 160.0].max, 240.0].min
      pz = z_top_compartment - p_len - 25.0
      py = 55.0

      # 2 xi-lanh Piston trái & phải
      add_box(ents, bt + 2.0,           py, pz, 16.0, 16.0, p_len, mat_arm, layer, "#{name}_Trai")
      add_box(ents, g[:w] - bt - 18.0,  py, pz, 16.0, 16.0, p_len, mat_arm, layer, "#{name}_Phai")
      grp
    end

    # Dựng ke treo tường cho tủ treo (2 góc trên, +2 góc dưới nếu H >= 900mm)
    def self.add_wall_mount_brackets(parent_ents, g, mat_metal, layer)
      grp = parent_ents.add_group
      grp.name = 'Ke_Treo_Tuong'
      grp.layer = layer if layer
      ents = grp.entities

      bt = g[:bt]
      top_z = g[:h] - bt - 55.0
      y_back = g[:back_y0] - 18.0

      coords = [
        [bt + 5.0,           top_z, 'Ke_Treo_Tren_Trai'],
        [g[:w] - bt - 45.0,  top_z, 'Ke_Treo_Tren_Phai']
      ]
      if g[:h] >= 900.0
        bot_z = g[:h_chan] + bt + 20.0
        coords << [bt + 5.0,          bot_z, 'Ke_Treo_Duoi_Trai']
        coords << [g[:w] - bt - 45.0, bot_z, 'Ke_Treo_Duoi_Phai']
      end

      coords.each do |kx, kz, kname|
        add_box(ents, kx, y_back, kz, 40.0, 16.0, 48.0, mat_metal, layer, kname)
      end
      grp
    end
  end
end
