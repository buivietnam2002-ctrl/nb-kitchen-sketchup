# frozen_string_literal: true
# ==============================================================================
# NB TỦ BẾP V8 — TRÌNH DỰNG MODULE TỦ BẾP 3D + ĐỒNG BỘ DYNAMIC ATTRIBUTES
# - Tủ dưới: 1/2 cánh mở, cánh ngăn kéo mở đơn, NK 2-3 tầng, combo NK+2 cánh, MRB
# - Tủ treo: Mở đơn/đôi cánh, cánh lật mở đơn, cánh lật mở đôi Blum HF / Piston 2 tầng
# - Tủ đứng: Đầy đủ thùng + đợt + chân + cánh
# - Khấu tủ đa hạng mục 3D chuẩn solid + Hộp bịt khấu tự động
# ==============================================================================

require 'json'
require_relative 'config'
require_relative 'cutout_engine'
require_relative 'geometry_helpers'

module NBKitchenV8
  module CabinetBuilder
    # Tạo mới 1 module tủ bếp NB V8 trong SketchUp
    def self.create_cabinet(model, raw_cfg = {}, transform = nil)
      cfg = Config.normalize(raw_cfg)
      model.start_operation("NB Tủ Bếp V8: #{cfg['name']}", true)

      tags = GeometryHelpers.ensure_tags(model)
      mats = GeometryHelpers.ensure_materials(model)

      def_name = unique_def_name(model, "Tu_Bep_NB_V8_#{cfg['code']}")
      defn = model.definitions.add(def_name)

      build_definition_contents(model, defn, cfg, tags, mats)
      write_attributes(defn, cfg)

      tr = transform || Geom::Transformation.new
      inst = model.active_entities.add_instance(defn, tr)
      inst.name = "#{cfg['code']} - #{cfg['name']}"
      write_instance_attributes(inst, cfg)

      model.commit_operation
      inst
    rescue StandardError
      model.abort_operation
      raise
    end

    # Cập nhật tủ bếp đang chọn tại chỗ (giữ nguyên vị trí & góc xoay 3D)
    def self.update_cabinet(model, inst, raw_cfg)
      return create_cabinet(model, raw_cfg) unless nb_cabinet?(inst)

      cfg = Config.normalize(raw_cfg)
      model.start_operation("Cập nhật NB Tủ Bếp V8: #{cfg['name']}", true)

      tags = GeometryHelpers.ensure_tags(model)
      mats = GeometryHelpers.ensure_materials(model)

      # Đảm bảo không ghi đè các bản sao khác của cùng definition
      inst.make_unique if inst.definition.instances.length > 1
      defn = inst.definition
      defn.entities.clear!

      build_definition_contents(model, defn, cfg, tags, mats)
      write_attributes(defn, cfg)
      inst.name = "#{cfg['code']} - #{cfg['name']}"
      write_instance_attributes(inst, cfg)

      model.commit_operation
      inst
    rescue StandardError
      model.abort_operation
      raise
    end

    # Kiểm tra entity có phải module NB Tủ Bếp V8 (hoặc V7) không
    def self.nb_cabinet?(entity)
      return false unless entity.is_a?(Sketchup::ComponentInstance)
      return true if entity.get_attribute(Config::DICT_NAME, 'config_json')
      return true if entity.definition.get_attribute(Config::DICT_NAME, 'config_json')
      return true if entity.definition.get_attribute(Config::DC_DICT, 'a00_loai_tu')
      false
    end

    # Đọc cấu hình từ 1 instance (ưu tiên giá trị mới nhất nếu người dùng chỉnh qua Component Options!)
    def self.read_config(entity)
      return Config.default_config(1) unless entity.is_a?(Sketchup::ComponentInstance)

      raw_json = entity.get_attribute(Config::DICT_NAME, 'config_json') ||
                 entity.definition.get_attribute(Config::DICT_NAME, 'config_json')
      cfg = if raw_json && !raw_json.empty?
              (JSON.parse(raw_json) rescue {})
            else
              {}
            end

      # Đồng bộ lại từ dynamic_attributes phòng trường hợp người dùng đổi trực tiếp trong Component Options
      dc_keys = %w[
        a00_loai_tu b01_loai_canh b02_so_canh b03_tay_nam
        c01_rong c02_cao c03_sau c04_day_van c04b_day_hau c05_ket_cau
        c06_so_xa c07_huong_xa c08_rong_xa c09_khau_tu c10_lui_hau
        c11_cao_chan c12_lui_chan c13_so_dot
        c14_khau_op_go_xa c15_day_op_xa c16_cao_op_xa c17_cao_xa_giua_nk
        d01_loai_kinh d02_day_kinh d03_day_canh d04_khe_canh
        d05_hien_bl d06_kc_bl_mep d07_cao_nk_don d09_chieu_sau_ray
        d10_he_ban_le d11_goc_mo_canh d12_cao_nk_combo
        k01_vi_tri_khau k02_rong_khau k03_sau_khau k04_cao_khau k05_hop_bit_khau
      ]
      dc_keys.each do |k|
        v = entity.get_attribute(Config::DC_DICT, k)
        v = entity.definition.get_attribute(Config::DC_DICT, k) if v.nil?
        cfg[k] = v unless v.nil?
      end

      Config.normalize(cfg)
    end

    # Thu thập toàn bộ tủ NB trong model (hoặc chỉ tủ đang chọn) kèm tọa độ 3D thực tế để xuất bản vẽ 2D
    def self.collect_cabinets(model, selected_only: false)
      source = selected_only ? model.selection.to_a : model.active_entities.to_a
      cabs = source.select { |e| nb_cabinet?(e) }
      cabs = model.active_entities.select { |e| nb_cabinet?(e) } if cabs.empty? && selected_only

      cabs.each_with_index.map do |inst, idx|
        cfg = read_config(inst)
        tr  = inst.transformation
        orig = tr.origin
        xaxis = tr.xaxis
        angle_deg = Math.atan2(xaxis.y, xaxis.x) * 180.0 / Math::PI
        {
          index:     idx + 1,
          instance:  inst,
          name:      cfg['name'],
          code:      cfg['code'],
          cfg:       cfg,
          world_x:   (orig.x.to_mm rescue orig.x * 25.4).round(1),
          world_y:   (orig.y.to_mm rescue orig.y * 25.4).round(1),
          world_z:   (orig.z.to_mm rescue orig.z * 25.4).round(1),
          angle_deg: angle_deg.round(1)
        }
      end
    end

    # --------------------------------------------------------------------------
    # Dựng toàn bộ chi tiết 3D vào ComponentDefinition
    # --------------------------------------------------------------------------
    def self.build_definition_contents(model, defn, cfg, tags, mats)
      ents    = defn.entities
      g       = Config.carcass_geometry(cfg)
      cu      = CutoutEngine.compute(cfg)
      leaves  = Config.door_leaves(cfg)
      shelves = Config.shelf_z_positions(cfg)
      legs    = Config.leg_positions(cfg, Config.effective_cutouts(cfg))

      w   = g[:w]
      h   = g[:h]
      d   = g[:d]
      bt  = g[:bt]
      dt  = cfg['b02_so_canh'].to_i
      hinge_spec = Config::HINGE_SPECS[cfg['d10_he_ban_le'].to_i] || Config::HINGE_SPECS[2]

      # ==================== 1. THÙNG TỦ (CÓ KHẤU ĐA HẠNG MỤC) ====================
      # Hồi Trái & Hồi Phải
      GeometryHelpers.add_extruded_panel(
        ents, cu[:panels][:hoi_trai], :yz, [0.0, 0.0, g[:side_z0]], bt,
        mats[:thung], tags['01_Thung_Tu'], 'Hoi_Trai'
      )
      GeometryHelpers.add_extruded_panel(
        ents, cu[:panels][:hoi_phai], :yz, [w - bt, 0.0, g[:side_z0]], bt,
        mats[:thung], tags['01_Thung_Tu'], 'Hoi_Phai'
      )

      # Đáy tủ
      GeometryHelpers.add_extruded_panel(
        ents, cu[:panels][:day], :xy, [g[:bot_x0], 0.0, g[:bot_z0]], bt,
        mats[:thung], tags['01_Thung_Tu'], 'Day_Tu'
      )

      # Nóc tủ / Thanh xà trước & Thanh xà sau
      if g[:noc_kin]
        GeometryHelpers.add_extruded_panel(
          ents, cu[:panels][:noc], :xy, [g[:top_x0], 0.0, g[:top_z0]], bt,
          mats[:thung], tags['01_Thung_Tu'], 'Noc_Tu'
        )
      else
        if g[:so_xa] >= 1
          GeometryHelpers.add_box(
            ents, g[:top_x0], g[:top_y0], g[:top_z0], g[:top_w], g[:top_d], g[:top_h],
            mats[:thung], tags['01_Thung_Tu'], 'Xa_Truoc'
          )
        end
        if g[:so_xa] == 2
          # Rút ngắn xà sau nếu có khấu cột / dầm trên
          xa_sau_panel = CutoutEngine.solve_panel(g[:inner_w], g[:rong_xa],
            cu[:items].filter_map do |it|
              next unless %w[back_left back_right top_left top_right top_back_full].include?(it[:kind])
              [it[:x0] - bt, 0.0, it[:x1] - bt, g[:rong_xa]]
            end, [])
          GeometryHelpers.add_extruded_panel(
            ents, xa_sau_panel, :xy, [bt, g[:sau_hoi] - g[:rong_xa], h - bt], bt,
            mats[:thung], tags['01_Thung_Tu'], 'Xa_Sau'
          )
        end
      end

      # Hậu tủ (Kín hoặc 2 thanh xà tủ chậu rửa)
      if g[:back_two_rails]
        top_off = (g[:noc_kin] || g[:so_xa] == 2) ? bt : 0.0
        GeometryHelpers.add_box(
          ents, bt, d - g[:back_t], h - g[:rong_xa] - top_off, g[:inner_w], g[:back_t], g[:rong_xa],
          mats[:hau], tags['02_Hau_Tu'], 'Hau_Xa_Tren'
        )
        GeometryHelpers.add_box(
          ents, bt, d - g[:back_t], g[:h_chan] + bt, g[:inner_w], g[:back_t], g[:rong_xa],
          mats[:hau], tags['02_Hau_Tu'], 'Hau_Xa_Duoi'
        )
      else
        GeometryHelpers.add_extruded_panel(
          ents, cu[:panels][:hau], :xz, [g[:back_x0], g[:back_y0], g[:back_z0]], g[:back_t],
          mats[:hau], tags['02_Hau_Tu'], 'Hau_Tu_Kin'
        )
      end

      # Đợt ngang (tự khấu theo vùng khấu cột/dầm & lỗ tròn ống hút mùi)
      shelves.each_with_index do |sh, s_idx|
        GeometryHelpers.add_extruded_panel(
          ents, cu[:panels][:dot][s_idx], :xy, [bt, g[:shelf_y0], sh[:z]], bt,
          mats[:thung], tags['01_Thung_Tu'], "Dot_Ngang_#{s_idx + 1}"
        )
      end

      # ==================== 2. HỘP BỊT KHẤU & ỐP GỖ XÀ ====================
      cu[:closure_panels].each do |cp|
        GeometryHelpers.add_box(
          ents, cp[:x], cp[:y], cp[:z], cp[:w], cp[:d], cp[:h],
          mats[:khau_box], tags['07_Khau_Tu'], cp[:name]
        )
      end
      cu[:rail_claddings].each do |rc|
        GeometryHelpers.add_box(
          ents, rc[:x], rc[:y], rc[:z], rc[:w], rc[:d], rc[:h],
          mats[:canh_go], tags['07_Khau_Tu'], rc[:name]
        )
      end
      cu[:mid_rails].each do |mr|
        GeometryHelpers.add_box(
          ents, mr[:x], mr[:y], mr[:z], mr[:w], mr[:d], mr[:h],
          mats[:canh_go], tags['07_Khau_Tu'], mr[:name]
        )
      end

      # ==================== 3. LEN CHÂN & CHÂN NHỰA TĂNG CHỈNH ====================
      if g[:h_chan] > 0.0
        GeometryHelpers.add_box(
          ents, 0.0, cfg['c12_lui_chan'].to_f, 0.0, w, bt, g[:h_chan],
          mats[:chan], tags['03_Len_Chan'], 'Len_Chan'
        )
        legs.each do |lg|
          GeometryHelpers.add_plastic_leg(
            ents, lg[:x], lg[:y], g[:h_chan],
            mats[:chan_nhua], tags['03_Chan_Nhua'], lg[:name]
          )
        end
      end

      # ==================== 4. KE TREO TƯỜNG (TỦ TREO) ====================
      if g[:loai] == 2
        GeometryHelpers.add_wall_mount_brackets(ents, g, mats[:kim_khi], tags['08_Phu_Kien_Tre'])
      end

      # ==================== 5. CÁNH TỦ, NGĂN KÉO & PHỤ KIỆN CNC ====================
      build_doors_and_hardware(ents, cfg, g, leaves, hinge_spec, mats, tags)
    end

    # Dựng toàn bộ cánh (4 chất liệu × 12 kiểu mở), hộp ngăn kéo, tay nâng, piston & lỗ bản lề CNC
    def self.build_doors_and_hardware(ents, cfg, g, leaves, hinge_spec, mats, tags)
      mat_type  = cfg['b01_loai_canh'].to_i
      d_canh    = (mat_type >= 3) ? 18.0 : cfg['d03_day_canh'].to_f
      y_canh    = -(d_canh + 2.0)
      glass_t   = cfg['d02_day_kinh'].to_f
      glass_mat = (cfg['d01_loai_kinh'].to_i == 1) ? mats[:kinh_kin] : mats[:kinh_trong]
      show_cnc  = cfg['d05_hien_bl'].to_i == 1
      kc_mep    = cfg['d06_kc_bl_mep'].to_f
      open_pct  = cfg['d11_goc_mo_canh'].to_f / 100.0
      dt        = cfg['b02_so_canh'].to_i
      bt        = g[:bt]

      # Nếu là cánh lật Blum HF (dt=8): dựng bộ tay nâng 3D 2 bên hồi
      if dt == 8
        GeometryHelpers.add_blum_hf_hardware(ents, g, mats[:blum_body], mats[:kim_khi], tags['08_Phu_Kien_Tre'])
      elsif dt == 7
        GeometryHelpers.add_piston_pair(ents, g, g[:h] - bt, g[:door_h], mats[:kim_khi], tags['08_Phu_Kien_Tre'], 'Piston_Canh_Lat_Don')
      elsif dt == 9
        mid_z = g[:door_z0] + g[:door_h] / 2.0
        GeometryHelpers.add_piston_pair(ents, g, mid_z - bt / 2.0, g[:door_h] / 2.0, mats[:kim_khi], tags['08_Phu_Kien_Tre'], 'Piston_Tang_Duoi')
        GeometryHelpers.add_piston_pair(ents, g, g[:h] - bt,       g[:door_h] / 2.0, mats[:kim_khi], tags['08_Phu_Kien_Tre'], 'Piston_Tang_Tren')
      end

      leaves.each do |lf|
        bevel_edge = if mat_type == 2
                       (g[:loai] == 2 || lf[:kind].to_s.start_with?('flip_')) ? :bottom : :top
                     else
                       :none
                     end

        door_grp = case mat_type
                   when 1, 2
                     GeometryHelpers.add_wood_door(
                       ents, lf[:x], y_canh, lf[:z], lf[:w], d_canh, lf[:h],
                       bevel_edge, mats[:canh_go], tags['04_Canh_Go'], lf[:name]
                     )
                   when 3
                     GeometryHelpers.add_alu_glass_door(
                       ents, lf[:x], y_canh, lf[:z], lf[:w], lf[:h],
                       Config::PROFILE_20, 20.0, glass_t, glass_mat, mats[:nhom], tags, lf[:name]
                     )
                   else
                     GeometryHelpers.add_alu_glass_door(
                       ents, lf[:x], y_canh, lf[:z], lf[:w], lf[:h],
                       Config::PROFILE_53, 53.0, glass_t, glass_mat, mats[:nhom], tags, lf[:name]
                     )
                   end

        # Hộp ngăn kéo 3D (5 chi tiết + 2 thanh ray) cho cánh ngăn kéo mở đơn / 2 tầng / 3 tầng / combo
        drawer_grp = nil
        if lf[:kind] == :drawer
          box_w = [g[:inner_w] - 26.0, 80.0].max
          ray_d = cfg['d09_chieu_sau_ray'].to_f
          max_d = [g[:d] - bt - 45.0, 200.0].max
          box_d = (ray_d > 150.0) ? [ray_d, max_d].min : max_d
          box_h = if lf[:single_drawer]
                    [[lf[:h] - 45.0, 140.0].max, 240.0].min
                  else
                    [[lf[:h] - 40.0, 100.0].max, 180.0].min
                  end
          box_z = [lf[:z] + bt + 12.0, g[:h_chan] + bt + 10.0].max
          drawer_grp = GeometryHelpers.add_drawer_box(
            ents, bt + 13.0, 12.0, box_z, box_w, box_d, box_h,
            bt, mats[:ngan_keo], mats[:kim_khi], tags, "Hop_#{lf[:name]}"
          )
        end

        # Bản lề CNC (Lỗ chén Ø35 trên cánh & Lỗ đế trên hồi/nóc)
        if show_cnc
          add_cnc_hinges_for_leaf(ents, door_grp, g, lf, hinge_spec, kc_mep, mats[:cnc], tags['06_Ban_Le_CNC'])
        end

        # Hiệu ứng mở cánh xem trước 3D (open_pct: 0.0 -> 1.0)
        if open_pct > 0.01 && door_grp
          apply_open_preview_transform(door_grp, drawer_grp, lf, g, y_canh, open_pct)
        end
      end
    end

    def self.add_cnc_hinges_for_leaf(ents, door_grp, g, lf, hinge_spec, kc_mep, mat_cnc, layer)
      case lf[:kind]
      when :swing_left
        zs = Config.hinge_positions_for_span(lf[:h], kc_mep)
        zs.each_with_index do |dz, i|
          hz = lf[:z] + dz
          GeometryHelpers.add_hinge_cup(door_grp.entities, lf[:x] + 21.5, -2.0, hz, :left, mat_cnc, layer, "Chen_BL_L_#{i + 1}")
          GeometryHelpers.add_hinge_plate_holes(ents, g[:bt], hz, :left_gable, hinge_spec, mat_cnc, layer, "De_BL_HoiTrai_#{i + 1}")
        end
      when :swing_right
        zs = Config.hinge_positions_for_span(lf[:h], kc_mep)
        zs.each_with_index do |dz, i|
          hz = lf[:z] + dz
          GeometryHelpers.add_hinge_cup(door_grp.entities, lf[:x] + lf[:w] - 21.5, -2.0, hz, :right, mat_cnc, layer, "Chen_BL_R_#{i + 1}")
          GeometryHelpers.add_hinge_plate_holes(ents, g[:w] - g[:bt], hz, :right_gable, hinge_spec, mat_cnc, layer, "De_BL_HoiPhai_#{i + 1}")
        end
      when :flip_single, :flip_blum_top, :flip_piston_top, :flip_piston_bot
        xs = Config.hinge_positions_for_span(lf[:w], kc_mep)
        top_plate_z = (lf[:kind] == :flip_piston_bot) ? (lf[:z] + lf[:h] - g[:bt] * 0.5) : (g[:h] - g[:bt])
        xs.each_with_index do |dx, i|
          hx = lf[:x] + dx
          GeometryHelpers.add_hinge_cup(door_grp.entities, hx, -2.0, lf[:z] + lf[:h] - 21.5, :top, mat_cnc, layer, "Chen_BL_Lat_#{i + 1}")
          GeometryHelpers.add_hinge_plate_holes(ents, hx, top_plate_z, :underside, hinge_spec, mat_cnc, layer, "De_BL_Noc_#{lf[:name]}_#{i + 1}")
        end
        # Với Blum HF cánh trên: thêm lỗ chén bản lề nối giữa mép dưới cánh trên
        if lf[:kind] == :flip_blum_top
          xs.each_with_index do |dx, i|
            GeometryHelpers.add_hinge_cup(door_grp.entities, lf[:x] + dx, -2.0, lf[:z] + 21.5, :bottom, mat_cnc, layer, "Chen_NoiGiua_Tren_#{i + 1}")
          end
        end
      when :flip_blum_bot
        # Bản lề nối giữa gắn mép trên cánh dưới (Blum Aventos HF)
        xs = Config.hinge_positions_for_span(lf[:w], kc_mep)
        xs.each_with_index do |dx, i|
          GeometryHelpers.add_hinge_cup(door_grp.entities, lf[:x] + dx, -2.0, lf[:z] + lf[:h] - 21.5, :top, mat_cnc, layer, "Chen_NoiGiua_Duoi_#{i + 1}")
        end
      end
    end

    def self.apply_open_preview_transform(door_grp, drawer_grp, lf, g, y_canh, pct)
      case lf[:kind]
      when :swing_left
        ang = -(90.0 * pct) * Math::PI / 180.0
        pivot = Geom::Point3d.new(lf[:x].mm, -2.mm, lf[:z].mm)
        door_grp.transform!(Geom::Transformation.rotation(pivot, [0, 0, 1], ang))
      when :swing_right
        ang = (90.0 * pct) * Math::PI / 180.0
        pivot = Geom::Point3d.new((lf[:x] + lf[:w]).mm, -2.mm, lf[:z].mm)
        door_grp.transform!(Geom::Transformation.rotation(pivot, [0, 0, 1], ang))
      when :drawer
        slide = [g[:d] * 0.62, 360.0].min * pct
        tr = Geom::Transformation.translation([0, -slide.mm, 0])
        door_grp.transform!(tr)
        drawer_grp.transform!(tr) if drawer_grp
      when :flip_single, :flip_piston_top, :flip_piston_bot
        ang = -(85.0 * pct) * Math::PI / 180.0
        pivot = Geom::Point3d.new(lf[:x].mm, -2.mm, (lf[:z] + lf[:h]).mm)
        door_grp.transform!(Geom::Transformation.rotation(pivot, [1, 0, 0], ang))
      when :flip_blum_top
        ang = -(75.0 * pct) * Math::PI / 180.0
        pivot = Geom::Point3d.new(lf[:x].mm, -2.mm, (lf[:z] + lf[:h]).mm)
        door_grp.transform!(Geom::Transformation.rotation(pivot, [1, 0, 0], ang))
      when :flip_blum_bot
        # Gập đôi Blum Aventos HF: mép trên cánh dưới nâng lên theo mép dưới cánh trên và xoay mở về phía trước
        theta = (75.0 * pct) * Math::PI / 180.0
        top_h = lf[:h]
        top_hinge_z = lf[:z] + lf[:h] + g[:khe_canh] + top_h
        # Vị trí mới của khớp nối giữa 2 cánh sau khi cánh trên xoay lên góc theta
        dy = -top_h * Math.sin(theta)
        dz = top_h * (1.0 - Math.cos(theta))
        pivot_joint = Geom::Point3d.new(lf[:x].mm, -2.mm, (lf[:z] + lf[:h]).mm)
        rot = Geom::Transformation.rotation(pivot_joint, [1, 0, 0], theta * 0.45)
        mov = Geom::Transformation.translation([0, dy.mm, dz.mm])
        door_grp.transform!(mov * rot)
      when :drop_down
        ang = (75.0 * pct) * Math::PI / 180.0
        pivot = Geom::Point3d.new(lf[:x].mm, -2.mm, lf[:z].mm)
        door_grp.transform!(Geom::Transformation.rotation(pivot, [1, 0, 0], ang))
      end
    end

    # --------------------------------------------------------------------------
    # Ghi thuộc tính Dynamic Component (Component Options) & JSON đầy đủ
    # --------------------------------------------------------------------------
    def self.write_attributes(defn, cfg)
      defn.set_attribute(Config::DICT_NAME, 'version', Config::VERSION)
      defn.set_attribute(Config::DICT_NAME, 'config_json', JSON.generate(cfg))

      dict = Config::DC_DICT
      defn.set_attribute(dict, '_lengthunits', 'CENTIMETERS')
      defn.set_attribute(dict, '_name', "Tu_Bep_NB_V8_#{cfg['code']}")

      add_dc_param(defn, 'a00_loai_tu', cfg['a00_loai_tu'], '01. [HE TU] Loai tu', 'LIST',
                   '&1. He tu duoi=1&2. He tu treo=2&3. He tu dung=3&')
      add_dc_param(defn, 'b01_loai_canh', cfg['b01_loai_canh'], '02. [CANH] Chat lieu canh', 'LIST',
                   '&1. Canh go phang=1&2. Canh go vat 45=2&3. Canh kinh nhom 20mm=3&4. Canh kinh nhom 53mm=4&')
      add_dc_param(defn, 'b02_so_canh', cfg['b02_so_canh'], '03. [CANH] Kieu mo & so canh', 'LIST',
                   '&0. Khong canh=0&1. 1 canh mo trai=1&2. 1 canh mo phai=2&3. 2 canh mo doi=3&4. Canh ngan keo mo don=4&5. Ngan keo 2 tang=5&6. Ngan keo 3 tang=6&7. Canh lat mo don=7&8. Canh lat doi Blum HF=8&9. Canh lat doi Piston=9&10. 1 NK + 2 canh mo=10&11. Canh mo ngua MRB=11&')
      add_dc_param(defn, 'b03_tay_nam', cfg['b03_tay_nam'], '04. [TAY NAM] Kieu tay nam', 'LIST',
                   '&1. Tay nam noi=1&2. Vat canh 45 - Khau tu=2&3. Tay nam am C/J (Khe 25)=3&4. Nhan mo Push=4&')
      add_dc_param(defn, 'c01_rong', cfg['c01_rong'], '05. [THUNG] Rong phu bi (mm)')
      add_dc_param(defn, 'c02_cao',  cfg['c02_cao'],  '06. [THUNG] Cao tong (mm)')
      add_dc_param(defn, 'c03_sau',  cfg['c03_sau'],  '07. [THUNG] Sau thung tu (mm)')
      add_dc_param(defn, 'c04_day_van', cfg['c04_day_van'], '08. [THUNG] Do day van thung (mm)')
      add_dc_param(defn, 'c04b_day_hau', cfg['c04b_day_hau'], '08b. [THUNG] Do day van hau (mm)')
      add_dc_param(defn, 'c05_ket_cau', cfg['c05_ket_cau'], '09. [THUNG] 6 truong hop ket cau', 'LIST',
                   '&1. Hoi trum - Hau lot=1&2. Hoi trum - Hau phu=2&3. Hoi trum - Hau am ranh=3&4. Day trum - Hau lot=4&5. Day trum - Hau phu=5&6. Tu chau - Hau 2 xa=6&')
      add_dc_param(defn, 'c06_so_xa', cfg['c06_so_xa'], '10. [THUNG] Thanh xa tren', 'LIST',
                   '&0. Khong xa=0&1. 1 xa truoc=1&2. 2 xa truoc sau=2&3. Noc kin=3&')
      add_dc_param(defn, 'c07_huong_xa', cfg['c07_huong_xa'], '11. [THUNG] Huong xa truoc', 'LIST',
                   '&1. Nam ngang=1&2. Xoay doc (Dung)=2&')
      add_dc_param(defn, 'c08_rong_xa', cfg['c08_rong_xa'], '12. [THUNG] Ban rong xa (mm)')
      add_dc_param(defn, 'c09_khau_tu', cfg['c09_khau_tu'], '13. [KHAU] Khau lui xa truoc (mm)')
      add_dc_param(defn, 'c10_lui_hau', cfg['c10_lui_hau'], '14. [THUNG] Do lui hau am ranh (mm)')
      add_dc_param(defn, 'c11_cao_chan', cfg['c11_cao_chan'], '15. [CHAN] Cao chan tu (mm)')
      add_dc_param(defn, 'c12_lui_chan', cfg['c12_lui_chan'], '16. [CHAN] Do lui len chan (mm)')
      add_dc_param(defn, 'c13_so_dot', cfg['c13_so_dot'], '17. [NOI THAT] So dot ngang')
      add_dc_param(defn, 'c14_khau_op_go_xa', cfg['c14_khau_op_go_xa'], '18. [KHAU] Khau hoi op go xa', 'LIST',
                   '&0. Khong khau=0&1. Co khau + Op go xa=1&')
      add_dc_param(defn, 'k01_vi_tri_khau', cfg['k01_vi_tri_khau'], '19. [KHAU] Khau cot/dam chinh', 'LIST',
                   '&0. Khong khau=0&1. Sau Trai (Cot)=1&2. Sau Phai (Cot)=2&3. Tren Trai (Dam)=3&4. Tren Phai (Dam)=4&5. Duoi Trai=5&6. Duoi Phai=6&7. Sau Tren suot rong=7&8. Sau Duoi suot rong=8&')
      add_dc_param(defn, 'k02_rong_khau', cfg['k02_rong_khau'], '20. [KHAU] Rong khau W (mm)')
      add_dc_param(defn, 'k03_sau_khau',  cfg['k03_sau_khau'],  '21. [KHAU] Sau khau D (mm)')
      add_dc_param(defn, 'k04_cao_khau',  cfg['k04_cao_khau'],  '22. [KHAU] Cao khau H (mm)')
      add_dc_param(defn, 'k05_hop_bit_khau', cfg['k05_hop_bit_khau'], '23. [KHAU] Tu dong hop bit khau', 'LIST',
                   '&1. Co hop bit khau 18mm=1&0. Khong hop bit=0&')
      add_dc_param(defn, 'd01_loai_kinh', cfg['d01_loai_kinh'], '24. [KINH] Mau kinh', 'LIST',
                   '&1. Kinh son kin=1&2. Kinh trong khoi=2&')
      add_dc_param(defn, 'd02_day_kinh', cfg['d02_day_kinh'], '25. [KINH] Do day kinh (mm)')
      add_dc_param(defn, 'd03_day_canh', cfg['d03_day_canh'], '26. [CANH] Do day canh (mm)')
      add_dc_param(defn, 'd04_khe_canh', cfg['d04_khe_canh'], '27. [CANH] Khe ho canh (mm)')
      add_dc_param(defn, 'd05_hien_bl', cfg['d05_hien_bl'], '28. [CNC] Hien lo khoan ban le', 'LIST',
                   '&1. Hien lo CNC=1&0. An lo CNC=0&')
      add_dc_param(defn, 'd06_kc_bl_mep', cfg['d06_kc_bl_mep'], '29. [CNC] KC tam ban le den mep (mm)')
      add_dc_param(defn, 'd07_cao_nk_don', cfg['d07_cao_nk_don'], '30. [NK DON] Cao mat NK don (0=full)')
      add_dc_param(defn, 'd10_he_ban_le', cfg['d10_he_ban_le'], '31. [CNC] He de ban le', 'LIST',
                   '&1. Blum 2 lo ngang 19/32=1&2. Blum 2 lo doc 37/32=2&3. Hafele/Eurogold 4 lo=3&')
      add_dc_param(defn, 'd11_goc_mo_canh', cfg['d11_goc_mo_canh'], '32. [XEM 3D] Do mo canh (%)')
    end

    def self.write_instance_attributes(inst, cfg)
      inst.set_attribute(Config::DICT_NAME, 'version', Config::VERSION)
      inst.set_attribute(Config::DICT_NAME, 'config_json', JSON.generate(cfg))
    end

    def self.add_dc_param(defn, key, default_val, label, access = 'TEXTBOX', options = nil)
      dict = Config::DC_DICT
      defn.set_attribute(dict, key, default_val)
      defn.set_attribute(dict, "_#{key}_label", key)
      defn.set_attribute(dict, "_#{key}_formlabel", label)
      defn.set_attribute(dict, "_#{key}_access", access)
      defn.set_attribute(dict, "_#{key}_units", 'FLOAT')
      defn.set_attribute(dict, "_#{key}_options", options) if options
    end

    def self.unique_def_name(model, base)
      clean = base.to_s.gsub(/[^a-zA-Z0-9_\-]/, '_')
      name = clean
      idx = 1
      while model.definitions[name]
        idx += 1
        name = "#{clean}_#{idx}"
      end
      name
    end
  end
end
