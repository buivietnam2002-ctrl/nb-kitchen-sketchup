# frozen_string_literal: true
# ==============================================================================
# NB TỦ BẾP ALL-IN-ONE V8 — MAIN MODULE (MENU, TOOLBAR, CONTEXT MENU)
# ==============================================================================

require 'sketchup.rb'
require_relative 'config'
require_relative 'cutout_engine'
require_relative 'geometry_helpers'
require_relative 'cabinet_builder'
require_relative 'bom_calculator'
require_relative 'drawing_2d_svg'
require_relative 'drawing_2d_dxf'
require_relative 'github_updater'
require_relative 'ui/dialog'

module NBKitchenV8
  module Main
    def self.quick_create(loai_tu, preset = {})
      model = Sketchup.active_model
      cfg = Config.default_config(loai_tu).merge(preset)
      offset_x = UIPanel.compute_next_placement_x(model)
      tr = Geom::Transformation.translation([offset_x.mm, 0, 0])
      inst = CabinetBuilder.create_cabinet(model, cfg, tr)
      model.selection.clear
      model.selection.add(inst)
      inst
    end

    def self.toggle_selected_open!
      model = Sketchup.active_model
      sel = UIPanel.find_selected_nb_cabinet(model)
      unless sel
        UI.messagebox('Hãy chọn 1 module Tủ Bếp NB để đóng/mở cánh xem trước!')
        return
      end
      cfg = CabinetBuilder.read_config(sel)
      cfg['d11_goc_mo_canh'] = (cfg['d11_goc_mo_canh'].to_f > 10.0) ? 0.0 : 80.0
      CabinetBuilder.update_cabinet(model, sel, cfg)
    end

    def self.rebuild_selected_from_dc!
      model = Sketchup.active_model
      sel = UIPanel.find_selected_nb_cabinet(model)
      unless sel
        UI.messagebox('Hãy chọn 1 module Tủ Bếp NB để làm mới hình học 3D!')
        return
      end
      cfg = CabinetBuilder.read_config(sel)
      CabinetBuilder.update_cabinet(model, sel, cfg)
    end

    def self.setup_ui
      menu = UI.menu('Extensions').add_submenu("NB Tủ Bếp V#{Config::VERSION}")

      cmd_panel = UI::Command.new('Mở Bảng Cấu Hình NB V8') { UIPanel.show }
      cmd_panel.tooltip = 'Mở bảng thiết kế, khấu tủ đa hạng mục, cánh & xuất bản vẽ 2D NB V8'

      cmd_base = UI::Command.new('Tạo Nhanh Tủ Dưới (2 Cánh)') { quick_create(1, 'b02_so_canh' => 3) }
      cmd_base.tooltip = 'Tạo nhanh Tủ Dưới 800×580×790 (2 cánh mở đôi)'

      cmd_base_drw1 = UI::Command.new('Tạo Nhanh Tủ Dưới (Ngăn Kéo Mở Đơn)') do
        quick_create(1, 'code' => 'TD-NK1', 'name' => 'Tủ dưới ngăn kéo mở đơn', 'b02_so_canh' => 4)
      end
      cmd_base_drw1.tooltip = 'Tạo nhanh Tủ Dưới cánh ngăn kéo mở đơn (1 ngăn)'

      cmd_upper_flip1 = UI::Command.new('Tạo Nhanh Tủ Treo (Cánh Lật Mở Đơn)') do
        quick_create(2, 'code' => 'TT-LD1', 'name' => 'Tủ treo cánh lật mở đơn', 'b02_so_canh' => 7)
      end
      cmd_upper_flip1.tooltip = 'Tạo nhanh Tủ Treo 1 cánh lật mở đơn (Piston/HK-S)'

      cmd_upper_blum = UI::Command.new('Tạo Nhanh Tủ Treo (Lật Đôi Blum HF)') do
        quick_create(2, 'code' => 'TT-HF2', 'name' => 'Tủ treo cánh lật đôi Blum HF', 'b02_so_canh' => 8)
      end
      cmd_upper_blum.tooltip = 'Tạo nhanh Tủ Treo cánh lật mở đôi tay nâng Blum Aventos HF'

      cmd_upper_2door = UI::Command.new('Tạo Nhanh Tủ Treo (Mở Đôi Cánh)') do
        quick_create(2, 'code' => 'TT-2C', 'name' => 'Tủ treo 2 cánh mở đôi', 'b02_so_canh' => 3)
      end
      cmd_upper_2door.tooltip = 'Tạo nhanh Tủ Treo 2 cánh mở đôi đối xứng'

      cmd_tall = UI::Command.new('Tạo Nhanh Tủ Đứng') { quick_create(3) }
      cmd_tall.tooltip = 'Tạo nhanh Tủ Đứng 600×580×2200'

      cmd_2d = UI::Command.new('Xuất Bản Vẽ Kỹ Thuật 2D (CAD 2D NB)') { UIPanel.export_2d_html_flow('scope' => 'all') }
      cmd_2d.tooltip = 'Xuất BVKT 2D 4 khung + Phân rã tấm hồi CNC + BOM chuẩn CAD 2D NB'

      cmd_dxf = UI::Command.new('Xuất File AutoCAD DXF 2D (1:1 mm)') { UIPanel.export_dxf_flow('scope' => 'all') }
      cmd_dxf.tooltip = 'Xuất bản vẽ 2D & lỗ khoan CNC định dạng AutoCAD DXF'

      cmd_csv = UI::Command.new('Xuất Bảng Bóc Ván & Bóc Cánh (CSV)') { UIPanel.export_csv_flow('scope' => 'all') }
      cmd_csv.tooltip = 'Xuất bảng cắt ván & phụ kiện mở trực tiếp bằng Excel'

      cmd_open = UI::Command.new('Đóng / Mở Cánh Xem Trước 3D') { toggle_selected_open! }
      cmd_rebuild = UI::Command.new('Làm Mới 3D Từ Component Options') { rebuild_selected_from_dc! }
      cmd_sync = UI::Command.new('Đồng Bộ Cập Nhật Từ GitHub') { GitHubUpdater.interactive_sync! }

      menu.add_item(cmd_panel)
      menu.add_separator
      menu.add_item(cmd_base)
      menu.add_item(cmd_base_drw1)
      menu.add_item(cmd_upper_2door)
      menu.add_item(cmd_upper_flip1)
      menu.add_item(cmd_upper_blum)
      menu.add_item(cmd_tall)
      menu.add_separator
      menu.add_item(cmd_2d)
      menu.add_item(cmd_dxf)
      menu.add_item(cmd_csv)
      menu.add_separator
      menu.add_item(cmd_open)
      menu.add_item(cmd_rebuild)
      menu.add_separator
      menu.add_item(cmd_sync)

      # Thanh công cụ nổi (Toolbar)
      tb = UI::Toolbar.new("NB Tủ Bếp V#{Config::VERSION}")
      tb.add_item(cmd_panel)
      tb.add_separator
      tb.add_item(cmd_base_drw1)
      tb.add_item(cmd_upper_flip1)
      tb.add_item(cmd_upper_blum)
      tb.add_separator
      tb.add_item(cmd_2d)
      tb.add_item(cmd_dxf)
      tb.add_item(cmd_sync)
      tb.restore

      # Menu chuột phải trên tủ bếp NB
      UI.add_context_menu_handler do |context_menu|
        sel = UIPanel.find_selected_nb_cabinet(Sketchup.active_model)
        if sel
          sub = context_menu.add_submenu("NB Tủ Bếp V#{Config::VERSION}")
          sub.add_item('Chỉnh Sửa Thông Số & Khấu Tủ...') { UIPanel.show }
          sub.add_item('Đóng / Mở Cánh Xem Trước 3D') { toggle_selected_open! }
          sub.add_item('Làm Mới Hình Học Từ Component Options') { rebuild_selected_from_dc! }
          sub.add_separator
          sub.add_item('Xuất Bản Vẽ Kỹ Thuật 2D (Tủ Này)...') { UIPanel.export_2d_html_flow('scope' => 'selected') }
          sub.add_item('Xuất AutoCAD DXF 2D (Tủ Này)...') { UIPanel.export_dxf_flow('scope' => 'selected') }
          sub.add_item('Xuất Bóc Ván Excel CSV (Tủ Này)...') { UIPanel.export_csv_flow('scope' => 'selected') }
        end
      end
    end

    unless file_loaded?(__FILE__)
      setup_ui
      file_loaded(__FILE__)
    end
  end
end
