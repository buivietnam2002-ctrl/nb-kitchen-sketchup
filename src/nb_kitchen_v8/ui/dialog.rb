# frozen_string_literal: true
# ==============================================================================
# NB TỦ BẾP V8 — ĐIỀU KHIỂN GIAO DIỆN HTMLDIALOG TRONG SKETCHUP
# ==============================================================================

require 'json'
require_relative '../config'
require_relative '../cabinet_builder'
require_relative '../bom_calculator'
require_relative '../drawing_2d_svg'
require_relative '../drawing_2d_dxf'
require_relative '../github_updater'

module NBKitchenV8
  module UIPanel
    @dialog = nil

    def self.show(initial_loai = nil)
      if @dialog && @dialog.visible?
        @dialog.bring_to_front
        push_initial_state(initial_loai)
        return
      end

      @dialog = UI::HtmlDialog.new(
        dialog_title:    "NB Tủ Bếp All-in-One V#{Config::VERSION} — CAD 2D NB & GitHub Sync",
        preferences_key: 'NBKitchenV8_MainPanel',
        scrollable:      true,
        resizable:       true,
        width:           560,
        height:          820,
        left:            80,
        top:             60,
        min_width:       440,
        min_height:      580,
        style:           UI::HtmlDialog::STYLE_DIALOG
      )

      html_path = File.join(__dir__, 'panel.html')
      @dialog.set_file(html_path)
      register_callbacks(@dialog, initial_loai)
      @dialog.show
    end

    def self.register_callbacks(dlg, initial_loai = nil)
      dlg.add_action_callback('ready') do |_|
        push_initial_state(initial_loai)
      end

      dlg.add_action_callback('loadSelected') do |_|
        push_selected_cabinet
      end

      dlg.add_action_callback('createCabinet') do |_, json_str|
        begin
          cfg = JSON.parse(json_str.to_s)
          model = Sketchup.active_model
          # Đặt cách tủ cuối cùng nếu đã có tủ để không chồng lên nhau
          offset_x = compute_next_placement_x(model)
          tr = Geom::Transformation.translation([offset_x.mm, 0, 0])
          inst = CabinetBuilder.create_cabinet(model, cfg, tr)
          model.selection.clear
          model.selection.add(inst)
          notify_ui('ok', "Đã tạo mới #{inst.name}!")
          push_selected_cabinet
        rescue StandardError => e
          notify_ui('err', "Lỗi tạo tủ: #{e.message}")
        end
      end

      dlg.add_action_callback('updateSelected') do |_, json_str|
        begin
          cfg = JSON.parse(json_str.to_s)
          model = Sketchup.active_model
          sel = find_selected_nb_cabinet(model)
          if sel
            inst = CabinetBuilder.update_cabinet(model, sel, cfg)
            model.selection.clear
            model.selection.add(inst)
            notify_ui('ok', "Đã cập nhật #{inst.name}!")
          else
            inst = CabinetBuilder.create_cabinet(model, cfg)
            model.selection.clear
            model.selection.add(inst)
            notify_ui('ok', "Không có tủ đang chọn — đã tạo mới #{inst.name}!")
          end
          push_selected_cabinet
        rescue StandardError => e
          notify_ui('err', "Lỗi cập nhật: #{e.message}")
        end
      end

      dlg.add_action_callback('exportDrawing2D') do |_, json_str|
        begin
          opts = JSON.parse(json_str.to_s)
          export_2d_html_flow(opts)
        rescue StandardError => e
          notify_ui('err', "Lỗi xuất BVKT 2D: #{e.message}")
        end
      end

      dlg.add_action_callback('exportDxf') do |_, json_str|
        begin
          opts = JSON.parse(json_str.to_s)
          export_dxf_flow(opts)
        rescue StandardError => e
          notify_ui('err', "Lỗi xuất DXF: #{e.message}")
        end
      end

      dlg.add_action_callback('exportCsv') do |_, json_str|
        begin
          opts = JSON.parse(json_str.to_s)
          export_csv_flow(opts)
        rescue StandardError => e
          notify_ui('err', "Lỗi xuất Bóc ván CSV: #{e.message}")
        end
      end

      dlg.add_action_callback('checkGithub') do |_, json_str|
        begin
          s = parse_repo_opts(json_str)
          GitHubUpdater.save_repo_settings(**s) if s
          res = GitHubUpdater.check_for_updates(s)
          @dialog.execute_script("window.onGithubCheck(#{JSON.generate(res)});")
        rescue StandardError => e
          @dialog.execute_script("window.onGithubCheck(#{JSON.generate({ ok: false, error: e.message })});")
        end
      end

      dlg.add_action_callback('syncGithub') do |_, json_str|
        begin
          s = parse_repo_opts(json_str)
          GitHubUpdater.save_repo_settings(**s) if s
          res = GitHubUpdater.sync_now(s, force: true)
          @dialog.execute_script("window.onGithubSync(#{JSON.generate(res)});")
        rescue StandardError => e
          @dialog.execute_script("window.onGithubSync(#{JSON.generate({ ok: false, error: e.message })});")
        end
      end
    end

    def self.push_initial_state(initial_loai = nil)
      return unless @dialog
      model = Sketchup.active_model
      sel = initial_loai ? nil : find_selected_nb_cabinet(model)
      cfg = sel ? CabinetBuilder.read_config(sel) : Config.default_config(initial_loai || 1)
      payload = {
        version:       Config::VERSION,
        hasSelection:  !sel.nil?,
        selectedName:  sel ? sel.name : '',
        config:        cfg,
        github:        GitHubUpdater.repo_settings,
        localManifest: GitHubUpdater.local_version_info,
        cabinetCount:  CabinetBuilder.collect_cabinets(model, selected_only: false).length
      }
      @dialog.execute_script("window.initNBPanel(#{JSON.generate(payload)});")
    end

    def self.push_selected_cabinet
      return unless @dialog
      model = Sketchup.active_model
      sel = find_selected_nb_cabinet(model)
      if sel
        cfg = CabinetBuilder.read_config(sel)
        payload = {
          hasSelection: true,
          selectedName: sel.name,
          config:       cfg,
          cabinetCount: CabinetBuilder.collect_cabinets(model, selected_only: false).length
        }
        @dialog.execute_script("window.loadConfigToUI(#{JSON.generate(payload)});")
      else
        notify_ui('info', 'Hãy chọn 1 module Tủ Bếp NB trong SketchUp rồi bấm "Đọc Tủ Đang Chọn".')
      end
    end

    def self.find_selected_nb_cabinet(model)
      return nil unless model
      model.selection.find { |e| CabinetBuilder.nb_cabinet?(e) }
    end

    def self.compute_next_placement_x(model)
      cabs = CabinetBuilder.collect_cabinets(model, selected_only: false)
      return 0.0 if cabs.empty?
      max_right = cabs.map { |c| c[:world_x] + c[:cfg]['c01_rong'].to_f }.max || 0.0
      max_right
    end

    def self.export_2d_html_flow(opts = {})
      model = Sketchup.active_model
      sel_only = (opts['scope'].to_s == 'selected')
      cabs = CabinetBuilder.collect_cabinets(model, selected_only: sel_only)
      if cabs.empty?
        notify_ui('err', 'Chưa có module Tủ Bếp NB nào trong bản vẽ để xuất!')
        return
      end

      default_name = "BVKT_2D_NB_#{Time.now.strftime('%Y%m%d_%H%M')}.html"
      path = UI.savepanel('Lưu Bản Vẽ Kỹ Thuật 2D (Chuẩn CAD 2D NB)', '', default_name)
      return unless path
      path += '.html' unless path.downcase.end_with?('.html')

      html = Drawing2DSvg.generate_document(cabs, opts)
      File.open(path, 'wb') { |f| f.write(html) }

      notify_ui('ok', "Đã xuất BVKT 2D (#{cabs.length} tủ): #{File.basename(path)} — Đang mở trình duyệt...")
      UI.openURL("file:///#{path.gsub('\\', '/')}")
    end

    def self.export_dxf_flow(opts = {})
      model = Sketchup.active_model
      sel_only = (opts['scope'].to_s == 'selected')
      cabs = CabinetBuilder.collect_cabinets(model, selected_only: sel_only)
      if cabs.empty?
        notify_ui('err', 'Chưa có module Tủ Bếp NB nào trong bản vẽ để xuất DXF!')
        return
      end

      default_name = "BVKT_2D_NB_#{Time.now.strftime('%Y%m%d_%H%M')}.dxf"
      path = UI.savepanel('Lưu File AutoCAD DXF 2D (1:1 mm)', '', default_name)
      return unless path
      path += '.dxf' unless path.downcase.end_with?('.dxf')

      dxf = Drawing2DDxf.generate(cabs, opts)
      File.open(path, 'wb') { |f| f.write(dxf) }
      notify_ui('ok', "Đã xuất file DXF 2D chuẩn AutoCAD (#{cabs.length} tủ): #{File.basename(path)}")
    end

    def self.export_csv_flow(opts = {})
      model = Sketchup.active_model
      sel_only = (opts['scope'].to_s == 'selected')
      cabs = CabinetBuilder.collect_cabinets(model, selected_only: sel_only)
      if cabs.empty?
        notify_ui('err', 'Chưa có module Tủ Bếp NB nào trong bản vẽ để xuất Bóc ván!')
        return
      end

      default_name = "Boc_Van_Canh_NB_#{Time.now.strftime('%Y%m%d_%H%M')}.csv"
      path = UI.savepanel('Lưu Bảng Bóc Ván & Bóc Cánh (Excel CSV)', '', default_name)
      return unless path
      path += '.csv' unless path.downcase.end_with?('.csv')

      bom = BomCalculator.calculate(cabs)
      csv = BomCalculator.to_csv(bom, opts['project'] || 'Dự án Tủ Bếp NB')
      File.open(path, 'wb') { |f| f.write(csv) }
      notify_ui('ok', "Đã xuất bảng Bóc ván & Bóc cánh (#{bom[:panels].length} tấm, #{bom[:doors].length} cánh): #{File.basename(path)}")
    end

    def self.parse_repo_opts(json_str)
      return nil if json_str.nil? || json_str.to_s.strip.empty?
      h = JSON.parse(json_str.to_s)
      {
        owner:  h['owner'].to_s,
        repo:   h['repo'].to_s,
        branch: (h['branch'] || 'main').to_s
      }
    rescue StandardError
      nil
    end

    def self.notify_ui(level, message)
      return unless @dialog
      @dialog.execute_script("window.showNBToast(#{JSON.generate(level)}, #{JSON.generate(message)});")
    end
  end
end
