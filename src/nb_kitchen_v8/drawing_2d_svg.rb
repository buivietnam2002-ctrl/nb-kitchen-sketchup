# frozen_string_literal: true
# ==============================================================================
# NB TỦ BẾP V8 — BỘ XUẤT BẢN VẼ KỸ THUẬT 2D CHUẨN CAD 2D NB (VECTOR SVG / PDF)
# - Khung tên chuẩn CAD 2D NB (workshop_spec / classic_bottom / cad_right_iso / modern_banner)
# - Trang Tổng thể (Mặt đứng + Mặt bằng bố trí) khi xuất nhiều tủ
# - Trang BVKT 4 Khung mỗi module: MẶT ĐỨNG | MẶT CẮT B–B | PHỐI CẢNH 3D | MẶT ĐÁY
# - Trang Phân rã Tấm Hồi & Lỗ Khoan CNC: Hồi Trái | Hồi Phải | Chi Tiết Phóng To
# - Trang Bảng Thống Kê Ván Cắt (BOM), Bóc Cánh & Phụ Kiện
# ==============================================================================

require 'date'
require 'json'
require_relative 'config'
require_relative 'cutout_engine'
require_relative 'bom_calculator'

module NBKitchenV8
  module Drawing2DSvg
    def self.esc(s)
      s.to_s.gsub('&', '&amp;').gsub('<', '&lt;').gsub('>', '&gt;').gsub('"', '&quot;')
    end

    def self.f(n)
      format('%.2f', n.to_f)
    end

    def self.paper_dims(paper_size)
      (paper_size.to_s.upcase == 'A4') ? [297.0, 210.0] : [420.0, 297.0]
    end

    # Tạo tài liệu HTML + Vector SVG đầy đủ (In trực tiếp ra PDF A3/A4 Landscape sắc nét tuyệt đối)
    def self.generate_document(cabinets, raw_opts = {})
      opts = normalize_opts(raw_opts)
      pw, ph = paper_dims(opts[:paper_size])
      bom = BomCalculator.calculate(cabinets)

      pages = []
      if cabinets.length >= 2
        pages << { type: :overview, title: "MẶT BẰNG & MẶT ĐỨNG TỔNG THỂ (#{cabinets.length} MODULE)" }
      end
      cabinets.each_with_index do |cab, idx|
        cfg = Config.normalize(cab[:cfg] || cab['cfg'] || {})
        code = cab[:code] || cfg['code']
        name = cab[:name] || cfg['name']
        dims = "#{cfg['c01_rong'].round}×#{cfg['c03_sau'].round}×#{cfg['c02_cao'].round}"
        pages << { type: :carcass, cab: cab, cfg: cfg, idx: idx + 1, title: "BVKT THÙNG TỦ ##{idx + 1}: #{code} - #{name} (#{dims})" }
        pages << { type: :gable,   cab: cab, cfg: cfg, idx: idx + 1, title: "PHÂN RÃ TẤM HỒI & LỖ KHOAN CNC ##{idx + 1}: #{code} - #{name}" }
      end
      pages << { type: :bom, title: "BẢNG THỐNG KÊ VÁN CẮT (BOM) & BÓC CÁNH CNC" }

      total_pages = pages.length
      sheet_htmls = pages.each_with_index.map do |pg, p_idx|
        case pg[:type]
        when :overview
          svg = render_overview_sheet(cabinets, pg[:title], p_idx + 1, total_pages, opts, pw, ph)
          %(<section class="sheet" id="page-#{p_idx + 1}">#{svg}</section>)
        when :carcass
          svg = render_carcass_sheet(pg[:cfg], pg[:title], p_idx + 1, total_pages, opts, pw, ph)
          %(<section class="sheet" id="page-#{p_idx + 1}">#{svg}</section>)
        when :gable
          svg = render_gable_sheet(pg[:cfg], pg[:title], p_idx + 1, total_pages, opts, pw, ph)
          %(<section class="sheet" id="page-#{p_idx + 1}">#{svg}</section>)
        when :bom
          render_bom_sheet(bom, pg[:title], p_idx + 1, total_pages, opts, pw, ph)
        end
      end

      csv_data = BomCalculator.to_csv(bom, opts[:project])
      nav_items = pages.each_with_index.map do |pg, i|
        %(<a href="#page-#{i + 1}">Tr.#{i + 1}: #{esc(pg[:title][0, 34])}</a>)
      end.join

      <<~HTML
        <!DOCTYPE html>
        <html lang="vi">
        <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>BVKT 2D NB — #{esc(opts[:project])}</title>
        <style>
          @page { size: #{opts[:paper_size]} landscape; margin: 0; }
          * { box-sizing: border-box; }
          body {
            margin: 0; padding: 0;
            background: #1e293b;
            font-family: Arial, "Helvetica Neue", sans-serif;
            color: #0f172a;
          }
          .toolbar {
            position: sticky; top: 0; z-index: 100;
            background: #0f172a; color: #f8fafc;
            border-bottom: 1px solid #334155;
            padding: 10px 16px;
            display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 10px;
          }
          .toolbar h1 { margin: 0; font-size: 15px; }
          .toolbar small { color: #94a3b8; font-size: 11.5px; display: block; }
          .tb-actions { display: flex; gap: 8px; flex-wrap: wrap; }
          .tb-btn {
            border: none; border-radius: 6px; padding: 8px 13px;
            font-size: 12.5px; font-weight: 700; cursor: pointer;
          }
          .tb-print { background: #0284c7; color: #fff; }
          .tb-csv   { background: #059669; color: #fff; }
          .tb-nav {
            background: #111827; padding: 6px 16px;
            display: flex; gap: 8px; overflow-x: auto; border-bottom: 1px solid #334155;
          }
          .tb-nav a {
            color: #cbd5e1; text-decoration: none; font-size: 11.5px;
            background: #1e293b; border: 1px solid #334155; border-radius: 999px;
            padding: 4px 10px; white-space: nowrap;
          }
          .tb-nav a:hover { border-color: #38bdf8; color: #fff; }
          .pages {
            padding: 18px;
            display: flex; flex-direction: column; align-items: center; gap: 20px;
          }
          .sheet {
            width: #{pw}mm;
            min-height: #{ph}mm;
            background: #ffffff;
            box-shadow: 0 12px 36px rgba(0, 0, 0, 0.45);
            page-break-after: always;
            break-after: page;
            position: relative;
            overflow: hidden;
          }
          .sheet svg { width: 100%; height: auto; display: block; }
          .bom-sheet {
            padding: 10mm;
            display: flex; flex-direction: column; justify-content: space-between;
            height: #{ph}mm;
          }
          .bom-frame {
            border: 0.6mm solid #000;
            height: 100%;
            display: flex; flex-direction: column;
          }
          .bom-body { flex: 1; padding: 4mm; overflow: hidden; }
          .bom-title {
            font-size: 13px; font-weight: 700; margin: 0 0 3mm 0;
            padding-bottom: 1.5mm; border-bottom: 0.4mm solid #0f172a;
            display: flex; justify-content: space-between;
          }
          .bom-grid { display: grid; grid-template-columns: 1.5fr 1fr; gap: 4mm; }
          .table-wrap { overflow-x: auto; }
          table.bom {
            width: 100%; border-collapse: collapse; font-size: 9.2px; margin-bottom: 3mm;
          }
          table.bom th, table.bom td {
            border: 0.25mm solid #334155; padding: 1.1mm 1.5mm; text-align: left;
          }
          table.bom th { background: #e2e8f0; font-weight: 700; color: #0f172a; }
          table.bom td.num, table.bom th.num { text-align: right; font-variant-numeric: tabular-nums; }
          .bom-sub { font-size: 10.5px; font-weight: 700; color: #0f172a; margin: 2mm 0 1mm; }
          .bom-footer {
            border-top: 0.5mm solid #000;
            display: grid; grid-template-columns: repeat(4, 1fr);
            font-size: 9px;
          }
          .bom-footer > div { padding: 2mm 3mm; border-right: 0.35mm solid #000; }
          .bom-footer > div:last-child { border-right: none; }
          .bom-footer strong { display: block; font-size: 9.5px; margin-bottom: 0.8mm; }
          @media print {
            body { background: #fff; }
            .toolbar, .tb-nav { display: none !important; }
            .pages { padding: 0; gap: 0; }
            .sheet { box-shadow: none; margin: 0; }
          }
        </style>
        </head>
        <body>
          <div class="toolbar">
            <div>
              <h1>BẢN VẼ KỸ THUẬT 2D — #{esc(opts[:project])}</h1>
              <small>#{esc(opts[:company])} • CĐT: #{esc(opts[:investor])} • #{cabinets.length} module • #{total_pages} trang (#{opts[:paper_size]} Ngang) • Chuẩn CAD 2D NB</small>
            </div>
            <div class="tb-actions">
              <button type="button" class="tb-btn tb-print" onclick="window.print()">🖨️ In / Lưu PDF (#{opts[:paper_size]} Ngang)</button>
              <button type="button" class="tb-btn tb-csv" onclick="downloadCsv()">📊 Tải Bảng Bóc Ván Excel (CSV)</button>
            </div>
          </div>
          <nav class="tb-nav" aria-label="Danh sách trang bản vẽ">#{nav_items}</nav>
          <div class="pages">
            #{sheet_htmls.join("\n")}
          </div>
          <script>
            const NB_CSV_CONTENT = #{JSON.generate(csv_data)};
            function downloadCsv() {
              const blob = new Blob([NB_CSV_CONTENT], { type: 'text/csv;charset=utf-8;' });
              const url = URL.createObjectURL(blob);
              const a = document.createElement('a');
              a.href = url;
              a.download = 'Boc_Van_Canh_NB.csv';
              a.click();
              setTimeout(() => URL.revokeObjectURL(url), 1000);
            }
          </script>
        </body>
        </html>
      HTML
    end

    def self.normalize_opts(raw)
      h = raw.is_a?(Hash) ? raw.transform_keys(&:to_s) : {}
      {
        company:        (h['company'] && !h['company'].empty?) ? h['company'] : 'KITPRO / NB DESIGN',
        project:        (h['project'] && !h['project'].empty?) ? h['project'] : 'Tủ Bếp NB All-in-One V8',
        investor:       (h['investor'] && !h['investor'].empty?) ? h['investor'] : 'Khách hàng',
        address:        (h['address'] && !h['address'].empty?) ? h['address'] : '',
        designer:       (h['designer'] && !h['designer'].empty?) ? h['designer'] : 'NB',
        sales:          (h['sales'] && !h['sales'].empty?) ? h['sales'] : 'KITPRO',
        template_style: (h['templateStyle'] || h['template_style'] || 'workshop_spec').to_s,
        paper_size:     (h['paperSize'] || h['paper_size'] || 'A3').to_s.upcase,
        date_str:       Date.today.strftime('%d/%m/%Y')
      }
    end

    # --------------------------------------------------------------------------
    # Khung tên CAD 2D NB (4 kiểu: workshop_spec, classic_bottom, cad_right_iso, modern_banner)
    # --------------------------------------------------------------------------
    def self.template_layout(pw, ph, style)
      m = 10.0
      iw = pw - 2 * m
      ih = ph - 2 * m
      case style
      when 'cad_right_iso'
        sb = 48.0
        { m: m, iw: iw, ih: ih, dx: m, dy: m, dw: iw - sb, dh: ih, sb: sb }
      when 'modern_banner'
        hdr = 14.0
        ftr = 10.0
        { m: m, iw: iw, ih: ih, dx: m, dy: m + hdr, dw: iw, dh: ih - hdr - ftr, hdr: hdr, ftr: ftr }
      else
        tb = (style == 'workshop_spec') ? 30.0 : 28.0
        { m: m, iw: iw, ih: ih, dx: m, dy: m, dw: iw, dh: ih - tb, tb: tb, tby: ph - m - tb }
      end
    end

    def self.svg_title_block(pw, ph, pg_title, pg_num, total_pages, opts, scale_lbl, note_txt = '')
      style = opts[:template_style]
      lay = template_layout(pw, ph, style)
      m = lay[:m]; iw = lay[:iw]; ih = lay[:ih]
      out = []
      out << %(<rect x="0" y="0" width="#{f(pw)}" height="#{f(ph)}" fill="#ffffff"/>)
      out << %(<rect x="#{f(m)}" y="#{f(m)}" width="#{f(iw)}" height="#{f(ih)}" fill="none" stroke="#000000" stroke-width="0.6"/>)

      if style == 'cad_right_iso'
        sb = lay[:sb]
        sx = m + iw - sb
        out << %(<rect x="#{f(sx)}" y="#{f(m)}" width="#{f(sb)}" height="#{f(ih)}" fill="#ffffff" stroke="#000000" stroke-width="0.5"/>)
        rows = [
          [28.0, 'ĐƠN VỊ THIẾT KẾ', opts[:company], "Ngày: #{opts[:date_str]}"],
          [34.0, 'CHỦ ĐẦU TƯ', opts[:investor], opts[:address]],
          [46.0, 'TÊN DỰ ÁN & BẢN VẼ', opts[:project], pg_title],
          [28.0, 'PHỤ TRÁCH', "TK: #{opts[:designer]}", "Sales: #{opts[:sales]}"],
          [34.0, 'QUY CÁCH & GHI CHÚ', note_txt.empty? ? 'Chuẩn CNC NB V8' : note_txt, 'Khe cánh: 2mm'],
          [0.0,  'TỶ LỆ & TRANG', "Tỷ lệ: #{scale_lbl}", "Trang #{pg_num} / #{total_pages}"]
        ]
        cy = m
        rows.each_with_index do |(rh, t, v1, v2), r_idx|
          h_row = rh > 0 ? rh : (m + ih - cy)
          out << %(<line x1="#{f(sx)}" y1="#{f(cy)}" x2="#{f(sx + sb)}" y2="#{f(cy)}" stroke="#000" stroke-width="0.4"/>) if r_idx > 0
          out << %(<text x="#{f(sx + 2.5)}" y="#{f(cy + 5.2)}" font-size="2.5" font-weight="bold" fill="#0f172a">#{esc(t)}</text>)
          out << %(<text x="#{f(sx + 2.5)}" y="#{f(cy + 10.5)}" font-size="2.9" font-weight="bold" fill="#000">#{esc(v1[0, 26])}</text>)
          out << %(<text x="#{f(sx + 2.5)}" y="#{f(cy + 16.0)}" font-size="2.4" fill="#334155">#{esc(v2[0, 32])}</text>)
          cy += h_row
        end
      elsif style == 'modern_banner'
        hdr = lay[:hdr]; ftr = lay[:ftr]
        out << %(<rect x="#{f(m)}" y="#{f(m)}" width="#{f(iw)}" height="#{f(hdr)}" fill="#0f172a"/>)
        out << %(<text x="#{f(m + 4)}" y="#{f(m + 6.2)}" font-size="4.0" font-weight="bold" fill="#ffffff">#{esc(opts[:company])}</text>)
        out << %(<text x="#{f(m + 4)}" y="#{f(m + 11.4)}" font-size="2.7" fill="#cbd5e1">#{esc("#{opts[:project]} • #{pg_title}")}</text>)
        out << %(<text x="#{f(m + iw - 4)}" y="#{f(m + 6.2)}" text-anchor="end" font-size="3.0" font-weight="bold" fill="#ffffff">CĐT: #{esc(opts[:investor])}</text>)
        out << %(<text x="#{f(m + iw - 4)}" y="#{f(m + 11.4)}" text-anchor="end" font-size="2.4" fill="#cbd5e1">#{esc(opts[:address])}</text>)

        fy = m + ih - ftr
        out << %(<rect x="#{f(m)}" y="#{f(fy)}" width="#{f(iw)}" height="#{f(ftr)}" fill="#f8fafc" stroke="#000" stroke-width="0.4"/>)
        out << %(<text x="#{f(m + 4)}" y="#{f(fy + 6.3)}" font-size="2.7" font-weight="bold" fill="#0f172a">TK: #{esc(opts[:designer])} | Sales: #{esc(opts[:sales])} | #{esc(note_txt)}</text>)
        out << %(<text x="#{f(m + iw - 4)}" y="#{f(fy + 6.3)}" text-anchor="end" font-size="2.7" font-weight="bold" fill="#0f172a">Tỷ lệ: #{esc(scale_lbl)} • Ngày: #{opts[:date_str]} • Trang #{pg_num}/#{total_pages}</text>)
      else
        tb = lay[:tb]; tby = lay[:tby]
        cols = (style == 'workshop_spec') ? 5 : 4
        cw = iw / cols.to_f
        out << %(<rect x="#{f(m)}" y="#{f(tby)}" width="#{f(iw)}" height="#{f(tb)}" fill="#ffffff" stroke="#000000" stroke-width="0.5"/>)
        (1...cols).each do |i|
          x = m + cw * i
          out << %(<line x1="#{f(x)}" y1="#{f(tby)}" x2="#{f(x)}" y2="#{f(tby + tb)}" stroke="#000000" stroke-width="0.4"/>)
        end
        cells = [
          ['ĐƠN VỊ THIẾT KẾ', opts[:company], "Tỷ lệ: #{scale_lbl} • Tr.#{pg_num}/#{total_pages}"],
          ['CHỦ ĐẦU TƯ & HẠNG MỤC', opts[:investor], "#{opts[:project]} — #{pg_title}"],
          ['PHỤ TRÁCH', "TK: #{opts[:designer]}", "Sales: #{opts[:sales]}"]
        ]
        if style == 'workshop_spec'
          cells << ['QUY CÁCH XƯỞNG CNC', note_txt.empty? ? 'Chuẩn NB V8' : note_txt, 'Đơn vị: mm • Khe cánh 2mm']
          cells << ['ĐỊA CHỈ & NGÀY XUẤT', opts[:address].empty? ? '-' : opts[:address], opts[:date_str]]
        else
          cells << ['ĐỊA CHỈ & NGÀY XUẤT', opts[:address].empty? ? '-' : opts[:address], opts[:date_str]]
        end
        cells.each_with_index do |(t, l1, l2), idx|
          cx = m + idx * cw + 3.0
          out << %(<text x="#{f(cx)}" y="#{f(tby + 6.0)}" font-size="2.6" font-weight="bold" fill="#0f172a">#{esc(t)}</text>)
          out << %(<text x="#{f(cx)}" y="#{f(tby + 13.0)}" font-size="3.0" font-weight="bold" fill="#000000">#{esc(l1.to_s[0, 38])}</text>)
          out << %(<text x="#{f(cx)}" y="#{f(tby + 20.5)}" font-size="2.45" fill="#334155">#{esc(l2.to_s[0, 56])}</text>)
        end
      end

      [out.join("\n"), lay]
    end

    # Đường kích thước chuẩn kiến trúc CAD (gạch chéo 45° + đường gióng + chữ đậm)
    def self.svg_arch_dim(x1, y1, x2, y2, text, vert: false, ext1: nil, ext2: nil, color: '#111827')
      out = []
      ov = 1.6; gap = 0.8; tk = 1.3; dov = 0.9
      if ext1
        out << svg_ext_line(x1, y1, ext1[0], ext1[1], gap, ov)
      end
      if ext2
        out << svg_ext_line(x2, y2, ext2[0], ext2[1], gap, ov)
      end
      dx = x2 - x1; dy = y2 - y1
      len = Math.hypot(dx, dy)
      return '' if len < 0.5
      ux = dx / len; uy = dy / len
      out << %(<line x1="#{f(x1 - ux * dov)}" y1="#{f(y1 - uy * dov)}" x2="#{f(x2 + ux * dov)}" y2="#{f(y2 + uy * dov)}" stroke="#{color}" stroke-width="0.24"/>)
      out << %(<line x1="#{f(x1 - tk)}" y1="#{f(y1 + tk)}" x2="#{f(x1 + tk)}" y2="#{f(y1 - tk)}" stroke="#{color}" stroke-width="0.38"/>)
      out << %(<line x1="#{f(x2 - tk)}" y1="#{f(y2 + tk)}" x2="#{f(x2 + tk)}" y2="#{f(y2 - tk)}" stroke="#{color}" stroke-width="0.38"/>)

      mx = (x1 + x2) * 0.5; my = (y1 + y2) * 0.5
      if vert
        out << %(<text x="#{f(mx - 2.2)}" y="#{f(my)}" font-size="2.5" font-weight="bold" fill="#000" text-anchor="middle" dominant-baseline="middle" transform="rotate(-90 #{f(mx - 2.2)} #{f(my)})">#{esc(text)}</text>)
      else
        out << %(<text x="#{f(mx)}" y="#{f(my - 1.7)}" font-size="2.5" font-weight="bold" fill="#000" text-anchor="middle">#{esc(text)}</text>)
      end
      out.join("\n")
    end

    def self.svg_ext_line(px, py, ex, ey, gap, ov)
      dx = px - ex; dy = py - ey
      len = Math.hypot(dx, dy)
      return '' if len < 0.5
      ux = dx / len; uy = dy / len
      g = [gap, len * 0.25].min
      %(<line x1="#{f(ex + ux * g)}" y1="#{f(ey + uy * g)}" x2="#{f(px + ux * ov)}" y2="#{f(py + uy * ov)}" stroke="#64748b" stroke-width="0.18"/>)
    end

    def self.svg_defs
      <<~SVG
        <defs>
          <pattern id="hatch-red" width="3" height="3" patternTransform="rotate(45)" patternUnits="userSpaceOnUse">
            <line x1="0" y1="0" x2="0" y2="3" stroke="#dc2626" stroke-width="0.35"/>
          </pattern>
          <pattern id="hatch-wood" width="2.4" height="2.4" patternTransform="rotate(45)" patternUnits="userSpaceOnUse">
            <line x1="0" y1="0" x2="0" y2="2.4" stroke="#94a3b8" stroke-width="0.22"/>
          </pattern>
        </defs>
      SVG
    end

    # ==========================================================================
    # TRANG 0: MẶT ĐỨNG & MẶT BẰNG TỔNG THỂ (KHI XUẤT TỪ 2 MODULE TRỞ LÊN)
    # ==========================================================================
    def self.render_overview_sheet(cabinets, title, pg_num, total_pages, opts, pw, ph)
      frame_svg, lay = svg_title_block(pw, ph, title, pg_num, total_pages, opts, 'Tự động', "#{cabinets.length} module NB")
      pad = 5.0
      gx = lay[:dx] + pad; gy = lay[:dy] + pad
      gw = lay[:dw] - pad * 2; gh = lay[:dh] - pad * 2
      half_h = gh * 0.5

      min_x = cabinets.map { |c| c[:world_x] }.min || 0.0
      max_x = cabinets.map { |c| c[:world_x] + c[:cfg]['c01_rong'].to_f }.max || 1000.0
      min_y = cabinets.map { |c| c[:world_y] }.min || 0.0
      max_y = cabinets.map { |c| c[:world_y] + c[:cfg]['c03_sau'].to_f }.max || 600.0
      max_z = cabinets.map { |c| c[:world_z] + c[:cfg]['c02_cao'].to_f }.max || 2200.0
      span_x = [max_x - min_x, 400.0].max
      span_y = [max_y - min_y, 400.0].max
      span_z = [max_z, 800.0].max

      parts = [svg_defs, frame_svg]
      parts << %(<line x1="#{f(gx)}" y1="#{f(gy + half_h)}" x2="#{f(gx + gw)}" y2="#{f(gy + half_h)}" stroke="#94a3b8" stroke-width="0.3" stroke-dasharray="3,2"/>)

      # 1. MẶT ĐỨNG TỔNG THỂ (Nửa trên)
      sc_e = [(gw - 26.0) / span_x, (half_h - 22.0) / span_z].min
      sc_e = [sc_e, 0.15].min
      ex0 = gx + (gw - span_x * sc_e) * 0.5
      ey_floor = gy + half_h - 10.0
      parts << %(<text x="#{f(gx + 2)}" y="#{f(gy + 4)}" font-size="3.2" font-weight="bold" fill="#0f172a">1. MẶT ĐỨNG TỔNG THỂ HỆ TỦ BẾP (TL 1:#{(1.0 / sc_e).round})</text>)
      parts << %(<line x1="#{f(ex0 - 6)}" y1="#{f(ey_floor)}" x2="#{f(ex0 + span_x * sc_e + 6)}" y2="#{f(ey_floor)}" stroke="#0f172a" stroke-width="0.4"/>)

      cabinets.each do |c|
        cfg = c[:cfg]
        g = Config.carcass_geometry(cfg)
        leaves = Config.door_leaves(cfg)
        cx = ex0 + (c[:world_x] - min_x) * sc_e
        cw = g[:w] * sc_e
        ch = g[:h] * sc_e
        cz_bot = ey_floor - c[:world_z] * sc_e
        cy_top = cz_bot - ch
        leg_px = g[:h_chan] * sc_e
        parts << %(<rect x="#{f(cx)}" y="#{f(cy_top)}" width="#{f(cw)}" height="#{f(ch - leg_px)}" fill="#f8fafc" stroke="#0f172a" stroke-width="0.35"/>)
        if leg_px > 0.5
          parts << %(<rect x="#{f(cx)}" y="#{f(cz_bot - leg_px)}" width="#{f(cw)}" height="#{f(leg_px)}" fill="#e2e8f0" stroke="#475569" stroke-width="0.25"/>)
        end
        leaves.each do |lf|
          lx = cx + lf[:x] * sc_e
          ly = cz_bot - (lf[:z] + lf[:h]) * sc_e
          lw = lf[:w] * sc_e
          lh = lf[:h] * sc_e
          parts << svg_door_symbol(lx, ly, lw, lh, lf[:kind], compact: true)
        end
        parts << %(<text x="#{f(cx + cw / 2.0)}" y="#{f(cy_top + (ch - leg_px) * 0.5 + 1)}" font-size="2.2" font-weight="bold" fill="#0369a1" text-anchor="middle">#{esc(c[:code])}</text>)
        parts << svg_arch_dim(cx, ey_floor + 5.5, cx + cw, ey_floor + 5.5, g[:w].round.to_s, ext1: [cx, ey_floor], ext2: [cx + cw, ey_floor]) if c[:world_z] < 300
      end
      parts << svg_arch_dim(ex0, gy + 8.5, ex0 + span_x * sc_e, gy + 8.5, "TỔNG #{span_x.round}", ext1: [ex0, ey_floor - span_z * sc_e], ext2: [ex0 + span_x * sc_e, ey_floor - span_z * sc_e])

      # 2. MẶT BẰNG BỐ TRÍ (Nửa dưới)
      sc_p = [(gw - 26.0) / span_x, (half_h - 24.0) / span_y].min
      sc_p = [sc_p, 0.15].min
      px0 = gx + (gw - span_x * sc_p) * 0.5
      py0 = gy + half_h + 12.0 + (half_h - 22.0 - span_y * sc_p) * 0.5
      parts << %(<text x="#{f(gx + 2)}" y="#{f(gy + half_h + 5.5)}" font-size="3.2" font-weight="bold" fill="#0f172a">2. MẶT BẰNG BỐ TRÍ TỦ BẾP (TL 1:#{(1.0 / sc_p).round})</text>)

      cabinets.each do |c|
        cfg = c[:cfg]
        g = Config.carcass_geometry(cfg)
        is_upper = (g[:loai] == 2)
        bx = px0 + (c[:world_x] - min_x) * sc_p
        by = py0 + (max_y - (c[:world_y] + g[:d])) * sc_p
        bw = g[:w] * sc_p
        bd = g[:d] * sc_p
        dash = is_upper ? ' stroke-dasharray="2.2,1.4"' : ''
        fill = is_upper ? 'rgba(56,189,248,0.08)' : '#f8fafc'
        parts << %(<rect x="#{f(bx)}" y="#{f(by)}" width="#{f(bw)}" height="#{f(bd)}" fill="#{fill}" stroke="#{is_upper ? '#0284c7' : '#0f172a'}" stroke-width="0.35"#{dash}/>)
        parts << %(<text x="#{f(bx + bw / 2.0)}" y="#{f(by + bd / 2.0 + 0.8)}" font-size="2.3" font-weight="bold" fill="#0f172a" text-anchor="middle">#{esc(c[:code])} (#{g[:w].round}×#{g[:d].round})</text>)
      end

      %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 #{f(pw)} #{f(ph)}">#{parts.join("\n")}</svg>)
    end

    # ==========================================================================
    # TRANG A: BVKT THÙNG TỦ 4 KHUNG (MẶT ĐỨNG | MẶT CẮT B–B | PHỐI CẢNH | MẶT ĐÁY)
    # ==========================================================================
    def self.render_carcass_sheet(cfg, title, pg_num, total_pages, opts, pw, ph)
      g       = Config.carcass_geometry(cfg)
      cu      = CutoutEngine.compute(cfg)
      leaves  = Config.door_leaves(cfg)
      shelves = Config.shelf_z_positions(cfg)
      legs    = Config.leg_positions(cfg, Config.effective_cutouts(cfg))

      note = "#{Config::CABINET_TYPES[g[:loai]][:label]} • #{Config::JOINERY_TYPES[g[:kc]][:label]}"
      frame_svg, lay = svg_title_block(pw, ph, title, pg_num, total_pages, opts, 'Theo hình chiếu', note)

      pad = 4.0
      gx = lay[:dx] + pad; gy = lay[:dy] + pad
      gw = lay[:dw] - pad * 2; gh = lay[:dh] - pad * 2
      hw = gw * 0.5; hh = gh * 0.5

      parts = [svg_defs, frame_svg]
      # Đường chia 4 khung chuẩn CAD 2D NB
      parts << %(<line x1="#{f(gx + hw)}" y1="#{f(gy)}" x2="#{f(gx + hw)}" y2="#{f(gy + gh)}" stroke="#cbd5e1" stroke-width="0.25" stroke-dasharray="2.5,2"/>)
      parts << %(<line x1="#{f(gx)}" y1="#{f(gy + hh)}" x2="#{f(gx + gw)}" y2="#{f(gy + hh)}" stroke="#cbd5e1" stroke-width="0.25" stroke-dasharray="2.5,2"/>)

      # [1] TRÊN-TRÁI: MẶT ĐỨNG
      parts << render_quad_elevation(gx, gy, hw, hh, cfg, g, cu, leaves, shelves, legs)
      # [2] TRÊN-PHẢI: MẶT CẮT B–B
      parts << render_quad_section(gx + hw, gy, hw, hh, cfg, g, cu, leaves, shelves)
      # [3] DƯỚI-TRÁI: PHỐI CẢNH 3D (ISOMETRIC NTS)
      parts << render_quad_iso3d(gx, gy + hh, hw, hh, cfg, g, cu, shelves, legs)
      # [4] DƯỚI-PHẢI: MẶT ĐÁY
      parts << render_quad_bottom(gx + hw, gy + hh, hw, hh, cfg, g, cu, legs)

      %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 #{f(pw)} #{f(ph)}">#{parts.join("\n")}</svg>)
    end

    def self.render_quad_elevation(bx, by, bw, bh, cfg, g, cu, leaves, shelves, legs)
      w = g[:w]; h = g[:h]; bt = g[:bt]; leg = g[:h_chan]
      avail_w = bw - 28.0; avail_h = bh - 24.0
      sc = [avail_w / w, avail_h / h].min * 0.85
      denom = [1, (1.0 / sc).round].max
      ox = bx + (bw - w * sc) * 0.5 + 3.0
      oy_bot = by + bh - 12.0
      to_x = ->(mm_x) { ox + mm_x * sc }
      to_y = ->(mm_z) { oy_bot - mm_z * sc }

      out = []
      # Thùng tủ & ván 18mm
      out << %(<rect x="#{f(to_x.call(0))}" y="#{f(to_y.call(h))}" width="#{f(w * sc)}" height="#{f((h - leg) * sc)}" fill="#f8fafc" stroke="#0f172a" stroke-width="0.4"/>)
      # Nét đứt hồi & đáy bên trong
      out << %(<rect x="#{f(to_x.call(bt))}" y="#{f(to_y.call(h - (g[:noc_kin] ? bt : g[:top_h])))}" width="#{f(g[:inner_w] * sc)}" height="#{f((h - leg - bt - (g[:noc_kin] ? bt : g[:top_h])) * sc)}" fill="none" stroke="#94a3b8" stroke-width="0.2" stroke-dasharray="1.8,1.2"/>)

      # Đợt ngang (nét đứt)
      shelves.each do |sh|
        out << %(<rect x="#{f(to_x.call(bt))}" y="#{f(to_y.call(sh[:z] + bt))}" width="#{f(g[:inner_w] * sc)}" height="#{f(bt * sc)}" fill="#e2e8f0" fill-opacity="0.45" stroke="#64748b" stroke-width="0.2" stroke-dasharray="2,1.2"/>)
      end

      # Chân tủ & len chân
      if leg > 0.0
        out << %(<line x1="#{f(to_x.call(0))}" y1="#{f(to_y.call(0))}" x2="#{f(to_x.call(w))}" y2="#{f(to_y.call(0))}" stroke="#475569" stroke-width="0.25" stroke-dasharray="2,1.5"/>)
        legs.map { |lg| lg[:x] }.uniq.each do |lx|
          out << %(<rect x="#{f(to_x.call(lx - 18))}" y="#{f(to_y.call(leg))}" width="#{f(36 * sc)}" height="#{f(leg * sc)}" fill="#cbd5e1" stroke="#334155" stroke-width="0.25"/>)
        end
      end

      # Cánh tủ + ký hiệu hướng mở chuẩn CAD 2D NB
      leaves.each do |lf|
        lx = to_x.call(lf[:x])
        ly = to_y.call(lf[:z] + lf[:h])
        lw = lf[:w] * sc
        lh = lf[:h] * sc
        out << svg_door_symbol(lx, ly, lw, lh, lf[:kind], compact: false)
        out << %(<text x="#{f(lx + lw * 0.5)}" y="#{f(ly + lh * 0.5 + 1.0)}" font-size="2.1" font-weight="bold" fill="#0369a1" text-anchor="middle">#{lf[:w].round}×#{lf[:h].round}</text>)
      end

      # Các vùng khấu chiếu lên Mặt đứng
      cu[:items].each do |it|
        if it[:x0] && it[:z0]
          kx = to_x.call(it[:x0]); ky = to_y.call(it[:z1])
          kw = (it[:x1] - it[:x0]) * sc; kh = (it[:z1] - it[:z0]) * sc
          out << %(<rect x="#{f(kx)}" y="#{f(ky)}" width="#{f(kw)}" height="#{f(kh)}" fill="url(#hatch-red)" stroke="#dc2626" stroke-width="0.35" stroke-dasharray="2,1"/>)
          out << %(<text x="#{f(kx + kw * 0.5)}" y="#{f(ky + kh * 0.5)}" font-size="2.1" font-weight="bold" fill="#b91c1c" text-anchor="middle">KHẤU #{it[:cu_w].round}×#{it[:cu_h].round}</text>)
        elsif it[:kind] == 'round_hole' && it[:panel] == 'hau'
          hx = to_x.call(g[:back_x0] + it[:cx]); hy = to_y.call(g[:back_z0] + it[:cy])
          out << %(<circle cx="#{f(hx)}" cy="#{f(hy)}" r="#{f(it[:dia] * 0.5 * sc)}" fill="none" stroke="#dc2626" stroke-width="0.3" stroke-dasharray="1.5,1"/>)
          out << %(<text x="#{f(hx)}" y="#{f(hy - it[:dia] * 0.5 * sc - 1.2)}" font-size="1.9" fill="#b91c1c" text-anchor="middle">#{esc(it[:label])}</text>)
        end
      end

      # Đường kích thước chuẩn kiến trúc
      out << svg_arch_dim(to_x.call(0), to_y.call(h) - 5.5, to_x.call(w), to_y.call(h) - 5.5, w.round.to_s,
                          ext1: [to_x.call(0), to_y.call(h)], ext2: [to_x.call(w), to_y.call(h)])
      out << svg_arch_dim(to_x.call(0) - 7.5, to_y.call(0), to_x.call(0) - 7.5, to_y.call(h), h.round.to_s, vert: true,
                          ext1: [to_x.call(0), to_y.call(0)], ext2: [to_x.call(0), to_y.call(h)])
      if leg > 0.0
        out << svg_arch_dim(to_x.call(w) + 5.5, to_y.call(0), to_x.call(w) + 5.5, to_y.call(leg), leg.round.to_s, vert: true,
                            ext1: [to_x.call(w), to_y.call(0)], ext2: [to_x.call(w), to_y.call(leg)])
        out << svg_arch_dim(to_x.call(w) + 5.5, to_y.call(leg), to_x.call(w) + 5.5, to_y.call(h), (h - leg).round.to_s, vert: true,
                            ext1: [to_x.call(w), to_y.call(leg)], ext2: [to_x.call(w), to_y.call(h)])
      end

      # Tiêu đề khung hình
      out << %(<text x="#{f(bx + bw * 0.5)}" y="#{f(by + bh - 3.8)}" font-size="2.8" font-weight="bold" fill="#0f172a" text-anchor="middle">MẶT ĐỨNG • TL 1:#{denom}</text>)
      out.join("\n")
    end

    def self.render_quad_section(bx, by, bw, bh, cfg, g, cu, leaves, shelves)
      d = g[:d]; h = g[:h]; bt = g[:bt]; leg = g[:h_chan]
      door_t = (cfg['b01_loai_canh'].to_i >= 3) ? 18.0 : cfg['d03_day_canh'].to_f
      total_d = d + door_t + 2.0
      avail_w = bw - 28.0; avail_h = bh - 24.0
      sc = [avail_w / total_d, avail_h / h].min * 0.85
      denom = [1, (1.0 / sc).round].max
      # Mặt cắt B-B: bên trái là mặt SAU (y = D), bên phải là mặt TRƯỚC (y = 0) & cánh tủ! (giống hệt CAD 2D NB!)
      ox_back = bx + (bw - total_d * sc) * 0.5 + 3.0
      oy_bot  = by + bh - 12.0
      to_x = ->(mm_y) { ox_back + (d - mm_y) * sc } # y=D -> ox_back, y=0 -> ox_back + d*sc
      to_y = ->(mm_z) { oy_bot - mm_z * sc }

      out = []
      # Vẽ hình chiếu biên dạng Hồi Trái (đã khấu từ CutoutEngine)
      gable = cu[:panels][:hoi_trai]
      (gable[:outer_loops] || []).each do |lp|
        pts = lp.map { |u, v| "#{f(to_x.call(u))},#{f(to_y.call(g[:side_z0] + v))}" }.join(' ')
        out << %(<polygon points="#{pts}" fill="#f8fafc" stroke="#0f172a" stroke-width="0.4"/>)
      end

      # Đáy tủ
      out << %(<rect x="#{f(to_x.call(g[:bot_d]))}" y="#{f(to_y.call(g[:bot_z0] + bt))}" width="#{f(g[:bot_d] * sc)}" height="#{f(bt * sc)}" fill="url(#hatch-wood)" stroke="#0f172a" stroke-width="0.3"/>)
      # Nóc / Xà trước / Xà sau
      if g[:noc_kin]
        out << %(<rect x="#{f(to_x.call(g[:top_d]))}" y="#{f(to_y.call(h))}" width="#{f(g[:top_d] * sc)}" height="#{f(bt * sc)}" fill="url(#hatch-wood)" stroke="#0f172a" stroke-width="0.3"/>)
      else
        if g[:so_xa] >= 1
          out << %(<rect x="#{f(to_x.call(g[:top_y0] + g[:top_d]))}" y="#{f(to_y.call(g[:top_z0] + g[:top_h]))}" width="#{f(g[:top_d] * sc)}" height="#{f(g[:top_h] * sc)}" fill="#e2e8f0" stroke="#0f172a" stroke-width="0.3"/>)
        end
        if g[:so_xa] == 2
          out << %(<rect x="#{f(to_x.call(g[:sau_hoi]))}" y="#{f(to_y.call(h))}" width="#{f(g[:rong_xa] * sc)}" height="#{f(bt * sc)}" fill="#e2e8f0" stroke="#0f172a" stroke-width="0.3"/>)
        end
      end
      # Hậu tủ
      unless g[:back_two_rails]
        out << %(<rect x="#{f(to_x.call(g[:back_y0] + g[:back_t]))}" y="#{f(to_y.call(g[:back_z0] + g[:back_h]))}" width="#{f(g[:back_t] * sc)}" height="#{f(g[:back_h] * sc)}" fill="#cbd5e1" stroke="#0f172a" stroke-width="0.3"/>)
      end

      # Đợt ngang
      shelves.each do |sh|
        out << %(<rect x="#{f(to_x.call(g[:shelf_y0] + g[:shelf_d]))}" y="#{f(to_y.call(sh[:z] + bt))}" width="#{f(g[:shelf_d] * sc)}" height="#{f(bt * sc)}" fill="url(#hatch-wood)" stroke="#0f172a" stroke-width="0.3"/>)
      end

      # Cánh tủ (ở phía trước y = -(door_t + 2) .. -2)
      leaves.each do |lf|
        out << %(<rect x="#{f(to_x.call(-2.0))}" y="#{f(to_y.call(lf[:z] + lf[:h]))}" width="#{f(door_t * sc)}" height="#{f(lf[:h] * sc)}" fill="#e0f2fe" stroke="#0369a1" stroke-width="0.32"/>)
      end

      # Hộp bịt khấu & Ốp gỗ xà
      cu[:closure_panels].each do |cp|
        out << %(<rect x="#{f(to_x.call(cp[:y] + cp[:d]))}" y="#{f(to_y.call(cp[:z] + cp[:h]))}" width="#{f(cp[:d] * sc)}" height="#{f(cp[:h] * sc)}" fill="#fef3c7" stroke="#b45309" stroke-width="0.3"/>)
      end
      cu[:rail_claddings].each do |rc|
        out << %(<rect x="#{f(to_x.call(rc[:y] + rc[:d]))}" y="#{f(to_y.call(rc[:z] + rc[:h]))}" width="#{f(rc[:d] * sc)}" height="#{f(rc[:h] * sc)}" fill="rgba(245,158,11,0.35)" stroke="#92400e" stroke-width="0.35"/>)
      end

      # Len chân & Chân nhựa
      if leg > 0.0
        lc = cfg['c12_lui_chan'].to_f
        out << %(<rect x="#{f(to_x.call(lc + bt))}" y="#{f(to_y.call(leg))}" width="#{f(bt * sc)}" height="#{f(leg * sc)}" fill="#64748b" stroke="#0f172a" stroke-width="0.28"/>)
      end

      # Khấu chiếu lên Mặt cắt
      cu[:items].each do |it|
        if it[:y0] && it[:z0]
          kx = to_x.call(it[:y1]); ky = to_y.call(it[:z1])
          kw = (it[:y1] - it[:y0]) * sc; kh = (it[:z1] - it[:z0]) * sc
          out << %(<rect x="#{f(kx)}" y="#{f(ky)}" width="#{f(kw)}" height="#{f(kh)}" fill="url(#hatch-red)" stroke="#dc2626" stroke-width="0.32" stroke-dasharray="1.8,1"/>)
          out << %(<text x="#{f(kx + kw * 0.5)}" y="#{f(ky + kh * 0.5)}" font-size="2.0" font-weight="bold" fill="#b91c1c" text-anchor="middle">KHẤU #{it[:cu_d].round}×#{it[:cu_h].round}</text>)
        end
      end

      # Kích thước Sâu D & Cao H
      out << svg_arch_dim(to_x.call(d), to_y.call(h) - 5.5, to_x.call(0), to_y.call(h) - 5.5, "D=#{d.round}",
                          ext1: [to_x.call(d), to_y.call(h)], ext2: [to_x.call(0), to_y.call(h)])
      out << svg_arch_dim(to_x.call(d) - 7.0, to_y.call(0), to_x.call(d) - 7.0, to_y.call(h), h.round.to_s, vert: true,
                          ext1: [to_x.call(d), to_y.call(0)], ext2: [to_x.call(d), to_y.call(h)])

      out << %(<text x="#{f(bx + bw * 0.5)}" y="#{f(by + bh - 3.8)}" font-size="2.8" font-weight="bold" fill="#0f172a" text-anchor="middle">MẶT CẮT B–B • TL 1:#{denom}</text>)
      out.join("\n")
    end

    def self.render_quad_iso3d(bx, by, bw, bh, cfg, g, cu, shelves, legs)
      w = g[:w]; d = g[:d]; h = g[:h]; bt = g[:bt]; leg = g[:h_chan]
      span_x = w * 0.80 + d * 0.56
      span_y = w * 0.30 + d * 0.34 + h * 0.96
      sc = [(bw - 24.0) / span_x, (bh - 22.0) / span_y].min * 0.90
      cx = bx + bw * 0.50
      cy = by + bh * 0.48
      ox = w * 0.5; oy = d * 0.5; oz = h * 0.5

      iso = lambda do |x, y, z|
        dx = x - ox; dy = y - oy; dz = z - oz
        [cx + (dx * 0.80 + dy * 0.56) * sc, cy + (dx * 0.30 - dy * 0.34 - dz * 0.96) * sc]
      end

      out = []
      draw_prism = lambda do |x, y, z, pw, pd, ph, ft, ff, fs, stroke = '#0f172a'|
        return if pw <= 0.5 || pd <= 0.5 || ph <= 0.5
        p000 = iso.call(x, y, z);        p100 = iso.call(x + pw, y, z)
        p110 = iso.call(x + pw, y + pd, z)
        p001 = iso.call(x, y, z + ph);   p101 = iso.call(x + pw, y, z + ph)
        p111 = iso.call(x + pw, y + pd, z + ph); p011 = iso.call(x, y + pd, z + ph)
        pts_s = ->(arr) { arr.map { |pt| "#{f(pt[0])},#{f(pt[1])}" }.join(' ') }
        out << %(<polygon points="#{pts_s.call([p000, p100, p101, p001])}" fill="#{ff}" stroke="#{stroke}" stroke-width="0.25"/>)
        out << %(<polygon points="#{pts_s.call([p100, p110, p111, p101])}" fill="#{fs}" stroke="#{stroke}" stroke-width="0.25"/>)
        out << %(<polygon points="#{pts_s.call([p001, p101, p111, p011])}" fill="#{ft}" stroke="#{stroke}" stroke-width="0.25"/>)
      end

      # Vẽ từ sau ra trước: Hậu -> Đáy -> Hồi Trái -> Đợt -> Hộp bịt khấu -> Nóc/Xà -> Hồi Phải
      unless g[:back_two_rails]
        draw_prism.call(g[:back_x0], g[:back_y0], g[:back_z0], g[:back_w], g[:back_t], g[:back_h], '#e2e8f0', '#f1f5f9', '#cbd5e1')
      end
      draw_prism.call(g[:bot_x0], 0.0, g[:bot_z0], g[:bot_w], g[:bot_d], bt, '#f8fafc', '#e2e8f0', '#cbd5e1')
      draw_prism.call(0.0, 0.0, g[:side_z0], bt, g[:sau_hoi], g[:side_h], '#f8fafc', '#e2e8f0', '#cbd5e1')
      shelves.each do |sh|
        draw_prism.call(bt, g[:shelf_y0], sh[:z], g[:inner_w], g[:shelf_d], bt, '#f1f5f9', '#cbd5e1', '#94a3b8')
      end
      cu[:closure_panels].each do |cp|
        draw_prism.call(cp[:x], cp[:y], cp[:z], cp[:w], cp[:d], cp[:h], '#fef3c7', '#fde68a', '#fcd34d', '#b45309')
      end
      if g[:noc_kin]
        draw_prism.call(g[:top_x0], 0.0, g[:top_z0], g[:top_w], g[:top_d], bt, '#f8fafc', '#e2e8f0', '#cbd5e1')
      elsif g[:so_xa] >= 1
        draw_prism.call(g[:top_x0], g[:top_y0], g[:top_z0], g[:top_w], g[:top_d], g[:top_h], '#f8fafc', '#e2e8f0', '#cbd5e1')
      end
      draw_prism.call(w - bt, 0.0, g[:side_z0], bt, g[:sau_hoi], g[:side_h], '#f8fafc', '#e2e8f0', '#cbd5e1')

      # Chân nhựa
      legs.each do |lg|
        draw_prism.call(lg[:x] - 18, lg[:y] - 18, 0.0, 36.0, 36.0, leg, '#475569', '#334155', '#1e293b')
      end

      # Ghi kích thước phủ bì trên phối cảnh
      p_bl = iso.call(0, 0, 0); p_br = iso.call(w, 0, 0); p_tr = iso.call(w, d, 0)
      out << %(<text x="#{f((p_bl[0] + p_br[0]) * 0.5)}" y="#{f((p_bl[1] + p_br[1]) * 0.5 + 4.5)}" font-size="2.3" font-weight="bold" fill="#0f172a" text-anchor="middle">W=#{w.round}</text>)
      out << %(<text x="#{f((p_br[0] + p_tr[0]) * 0.5 + 5.5)}" y="#{f((p_br[1] + p_tr[1]) * 0.5 + 3.0)}" font-size="2.3" font-weight="bold" fill="#0f172a" text-anchor="middle">D=#{d.round}</text>)
      out << %(<text x="#{f(bx + bw * 0.5)}" y="#{f(by + bh - 3.8)}" font-size="2.8" font-weight="bold" fill="#0f172a" text-anchor="middle">PHỐI CẢNH 3D THÙNG TỦ • NTS</text>)
      out.join("\n")
    end

    def self.render_quad_bottom(bx, by, bw, bh, cfg, g, cu, legs)
      w = g[:bot_w]; d = g[:bot_d]
      avail_w = bw - 28.0; avail_h = bh - 24.0
      sc = [avail_w / w, avail_h / d].min * 0.84
      denom = [1, (1.0 / sc).round].max
      ox = bx + (bw - w * sc) * 0.5 + 2.0
      oy = by + (bh - d * sc) * 0.5 - 2.0
      # Mặt đáy: phía trên là MÉP SAU (y = d), phía dưới là MÉP TRƯỚC (y = 0)
      to_x = ->(u) { ox + u * sc }
      to_y = ->(v) { oy + (d - v) * sc }

      out = []
      day = cu[:panels][:day]
      (day[:outer_loops] || []).each do |lp|
        pts = lp.map { |u, v| "#{f(to_x.call(u))},#{f(to_y.call(v))}" }.join(' ')
        out << %(<polygon points="#{pts}" fill="#f8fafc" stroke="#0f172a" stroke-width="0.4"/>)
      end
      (day[:hole_loops] || []).each do |hlp|
        pts = hlp.map { |u, v| "#{f(to_x.call(u))},#{f(to_y.call(v))}" }.join(' ')
        out << %(<polygon points="#{pts}" fill="#ffffff" stroke="#dc2626" stroke-width="0.32"/>)
      end
      (day[:round_holes] || []).each do |rh|
        out << %(<circle cx="#{f(to_x.call(rh[:cx]))}" cy="#{f(to_y.call(rh[:cy]))}" r="#{f(rh[:r] * sc)}" fill="#ffffff" stroke="#dc2626" stroke-width="0.32"/>)
        out << %(<text x="#{f(to_x.call(rh[:cx]))}" y="#{f(to_y.call(rh[:cy]) + 0.8)}" font-size="1.9" fill="#b91c1c" text-anchor="middle">#{esc(rh[:label])}</text>)
      end

      # Vùng khấu trên mặt đáy
      day[:rects].each do |r|
        rx = to_x.call(r[0]); ry = to_y.call(r[3])
        rw = (r[2] - r[0]) * sc; rh = (r[3] - r[1]) * sc
        out << %(<rect x="#{f(rx)}" y="#{f(ry)}" width="#{f(rw)}" height="#{f(rh)}" fill="url(#hatch-red)" stroke="#dc2626" stroke-width="0.3" stroke-dasharray="1.8,1"/>)
        out << %(<text x="#{f(rx + rw * 0.5)}" y="#{f(ry + rh * 0.5 + 0.8)}" font-size="2.0" font-weight="bold" fill="#b91c1c" text-anchor="middle">KHẤU #{(r[2] - r[0]).round}×#{(r[3] - r[1]).round}</text>)
      end

      # Lỗ bắt đế chân nhựa (4 lỗ Ø3 quanh mỗi tâm chân, bước 42.4mm — chuẩn CAD 2D NB!)
      legs.each do |lg|
        cx = to_x.call(lg[:x] - g[:bot_x0])
        cy = to_y.call(lg[:y])
        out << %(<circle cx="#{f(cx)}" cy="#{f(cy)}" r="#{f([16.0 * sc, 2.2].max)}" fill="none" stroke="#94a3b8" stroke-width="0.2" stroke-dasharray="1.2,0.8"/>)
        [[-21.2, -21.2], [21.2, -21.2], [-21.2, 21.2], [21.2, 21.2]].each do |dx, dy|
          out << %(<circle cx="#{f(to_x.call(lg[:x] - g[:bot_x0] + dx))}" cy="#{f(to_y.call(lg[:y] + dy))}" r="0.55" fill="#dc2626"/>)
        end
      end

      out << %(<text x="#{f(ox + w * sc * 0.5)}" y="#{f(oy + d * sc + 3.2)}" font-size="2.0" font-weight="bold" fill="#0284c7" text-anchor="middle">MÉP TRƯỚC (CÁNH TỦ)</text>)
      out << svg_arch_dim(ox, oy - 4.8, ox + w * sc, oy - 4.8, w.round.to_s, ext1: [ox, oy], ext2: [ox + w * sc, oy])
      out << svg_arch_dim(ox - 6.5, oy, ox - 6.5, oy + d * sc, d.round.to_s, vert: true, ext1: [ox, oy], ext2: [ox, oy + d * sc])
      out << %(<text x="#{f(bx + bw * 0.5)}" y="#{f(by + bh - 3.8)}" font-size="2.8" font-weight="bold" fill="#0f172a" text-anchor="middle">MẶT ĐÁY (#{legs.length} CHÂN) • TL 1:#{denom}</text>)
      out.join("\n")
    end

    # ==========================================================================
    # TRANG B: PHÂN RÃ TẤM HỒI & LỖ KHOAN CNC (HỒI TRÁI | HỒI PHẢI | PHÓNG TO)
    # ==========================================================================
    def self.render_gable_sheet(cfg, title, pg_num, total_pages, opts, pw, ph)
      g          = Config.carcass_geometry(cfg)
      cu         = CutoutEngine.compute(cfg)
      leaves     = Config.door_leaves(cfg)
      hinge_spec = Config::HINGE_SPECS[cfg['d10_he_ban_le'].to_i] || Config::HINGE_SPECS[2]
      dt         = cfg['b02_so_canh'].to_i

      frame_svg, lay = svg_title_block(pw, ph, title, pg_num, total_pages, opts, 'CNC Chi tiết', hinge_spec[:label])

      pad = 4.0
      gx = lay[:dx] + pad; gy = lay[:dy] + pad
      gw = lay[:dw] - pad * 2; gh = lay[:dh] - pad * 2
      usable_w = gw - pad * 2
      col_w1 = usable_w * 0.38
      col_w2 = usable_w * 0.38
      col_w3 = usable_w - col_w1 - col_w2
      hdr_h  = 6.8

      cols = [
        [gx,                       col_w1, "1. TẤM HỒI TRÁI (#{g[:sau_hoi].round}×#{g[:side_h].round}×#{g[:bt].round}mm)"],
        [gx + col_w1 + pad,        col_w2, "2. TẤM HỒI PHẢI (#{g[:sau_hoi].round}×#{g[:side_h].round}×#{g[:bt].round}mm)"],
        [gx + col_w1 + col_w2 + pad * 2, col_w3, "3. CHI TIẾT PHÓNG TO & CNC"]
      ]

      parts = [svg_defs, frame_svg]
      cols.each do |cx, cw, ctitle|
        parts << %(<rect x="#{f(cx)}" y="#{f(gy)}" width="#{f(cw)}" height="#{f(gh)}" fill="none" stroke="#334155" stroke-width="0.35"/>)
        parts << %(<rect x="#{f(cx)}" y="#{f(gy)}" width="#{f(cw)}" height="#{f(hdr_h)}" fill="#f1f5f9" stroke="#334155" stroke-width="0.35"/>)
        parts << %(<text x="#{f(cx + 2.5)}" y="#{f(gy + 4.5)}" font-size="2.6" font-weight="bold" fill="#0f172a">#{esc(ctitle)}</text>)
      end

      parts << render_gable_column(cols[0][0], gy + hdr_h, col_w1, gh - hdr_h, :hoi_trai, cfg, g, cu, leaves, hinge_spec)
      parts << render_gable_column(cols[1][0], gy + hdr_h, col_w2, gh - hdr_h, :hoi_phai, cfg, g, cu, leaves, hinge_spec)
      parts << render_zoom_column(cols[2][0], gy + hdr_h, col_w3, gh - hdr_h, cfg, g, cu, leaves, hinge_spec)

      %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 #{f(pw)} #{f(ph)}">#{parts.join("\n")}</svg>)
    end

    def self.render_gable_column(bx, by, bw, bh, sym, cfg, g, cu, leaves, hinge_spec)
      side_d = g[:sau_hoi]; side_h = g[:side_h]
      pgeo = cu[:panels][sym]
      is_right = (sym == :hoi_phai)
      dt = cfg['b02_so_canh'].to_i
      kc_mep = cfg['d06_kc_bl_mep'].to_f

      matching_hinge_leaves = leaves.select { |lf| is_right ? lf[:kind] == :swing_right : lf[:kind] == :swing_left }
      drawer_leaves = leaves.select { |lf| lf[:kind] == :drawer }
      is_blum = (dt == 8)
      is_piston = (dt == 7 || dt == 9)

      tags = []
      tags << "ĐẾ BẢN LỀ (#{hinge_spec[:holes]}×Ø#{hinge_spec[:dia].round})" unless matching_hinge_leaves.empty?
      tags << "RAY NGĂN KÉO (#{drawer_leaves.length} tầng)" unless drawer_leaves.empty?
      tags << "TAY NÂNG BLUM HF" if is_blum
      tags << "PISTON CÁNH LẬT" if is_piston
      tags << "KHẤU CNC (#{pgeo[:rects].length} vùng)" unless pgeo[:rects].empty?
      tags << "KHOÉT TRÒN (#{pgeo[:round_holes].length})" unless pgeo[:round_holes].empty?
      tags << 'TẤM HỒI PHẲNG TIÊU CHUẨN' if tags.empty?

      out = []
      out << %(<text x="#{f(bx + bw * 0.5)}" y="#{f(by + 4.8)}" font-size="2.2" font-weight="bold" fill="#0369a1" text-anchor="middle">#{esc(tags.join(' • '))}</text>)

      avail_w = bw - 26.0; avail_h = bh - 26.0
      sc = [avail_w / side_d, avail_h / side_h].min * 0.85
      ox = bx + (bw - side_d * sc) * 0.5 + 2.0
      oy_bot = by + bh - 12.0
      # u=0 (MÉP TRƯỚC) nằm bên TRÁI tấm hồi để đo kích thước 19/32/37mm thuận mắt xưởng CNC!
      to_x = ->(u) { ox + u * sc }
      to_y = ->(v) { oy_bot - v * sc }

      # Biên dạng tấm hồi đã khấu
      (pgeo[:outer_loops] || []).each do |lp|
        pts = lp.map { |u, v| "#{f(to_x.call(u))},#{f(to_y.call(v))}" }.join(' ')
        out << %(<polygon points="#{pts}" fill="#f8fafc" stroke="#0f172a" stroke-width="0.4"/>)
      end
      (pgeo[:hole_loops] || []).each do |hlp|
        pts = hlp.map { |u, v| "#{f(to_x.call(u))},#{f(to_y.call(v))}" }.join(' ')
        out << %(<polygon points="#{pts}" fill="#ffffff" stroke="#dc2626" stroke-width="0.32"/>)
      end
      pgeo[:rects].each do |r|
        rx = to_x.call(r[0]); ry = to_y.call(r[3])
        rw = (r[2] - r[0]) * sc; rh = (r[3] - r[1]) * sc
        out << %(<rect x="#{f(rx)}" y="#{f(ry)}" width="#{f(rw)}" height="#{f(rh)}" fill="url(#hatch-red)" stroke="#dc2626" stroke-width="0.28" stroke-dasharray="1.6,1"/>)
        out << %(<text x="#{f(rx + rw * 0.5)}" y="#{f(ry + rh * 0.5 + 0.7)}" font-size="1.9" font-weight="bold" fill="#b91c1c" text-anchor="middle">#{(r[2] - r[0]).round}×#{(r[3] - r[1]).round}</text>)
      end
      (pgeo[:round_holes] || []).each do |rh|
        out << %(<circle cx="#{f(to_x.call(rh[:cx]))}" cy="#{f(to_y.call(rh[:cy]))}" r="#{f(rh[:r] * sc)}" fill="#fff" stroke="#dc2626" stroke-width="0.32"/>)
        out << %(<text x="#{f(to_x.call(rh[:cx]))}" y="#{f(to_y.call(rh[:cy]) + 0.7)}" font-size="1.8" fill="#b91c1c" text-anchor="middle">#{esc(rh[:label])}</text>)
      end

      # Lỗ khoan đế bản lề CNC
      matching_hinge_leaves.each do |lf|
        Config.hinge_positions_for_span(lf[:h], kc_mep).each do |dz|
          v_mm = lf[:z] + dz - g[:side_z0]
          next if v_mm < 15.0 || v_mm > side_h - 15.0
          sb = hinge_spec[:setback]; ptch = hinge_spec[:pitch]
          pts = case hinge_spec[:layout]
                when :horiz then [[sb, v_mm], [sb + ptch, v_mm]]
                when :quad  then [[sb, v_mm - ptch / 2.0], [sb, v_mm + ptch / 2.0], [sb + 13.0, v_mm - ptch / 2.0], [sb + 13.0, v_mm + ptch / 2.0]]
                else             [[sb, v_mm - ptch / 2.0], [sb, v_mm + ptch / 2.0]]
                end
          pts.each do |hu, hv|
            out << %(<circle cx="#{f(to_x.call(hu))}" cy="#{f(to_y.call(hv))}" r="0.7" fill="#dc2626"/>)
          end
          out << %(<line x1="#{f(to_x.call(0))}" y1="#{f(to_y.call(v_mm))}" x2="#{f(to_x.call(sb + 24))}" y2="#{f(to_y.call(v_mm))}" stroke="#dc2626" stroke-width="0.18" stroke-dasharray="1.2,0.8"/>)
          out << %(<text x="#{f(to_x.call(sb + 26))}" y="#{f(to_y.call(v_mm) + 0.7)}" font-size="1.9" font-weight="bold" fill="#b91c1c">Z=#{v_mm.round}</text>)
        end
      end

      # Đường tâm ray ngăn kéo (cách mép trước 37mm, bước 32mm)
      drawer_leaves.each_with_index do |lf, i|
        v_ray = (lf[:z] + g[:bt] + 35.0) - g[:side_z0]
        next if v_ray < 15.0 || v_ray > side_h - 15.0
        ray_len = [cfg['d09_chieu_sau_ray'].to_f, side_d - 45.0].min
        ray_len = [ray_len, 220.0].max
        out << %(<line x1="#{f(to_x.call(37.0))}" y1="#{f(to_y.call(v_ray))}" x2="#{f(to_x.call(37.0 + ray_len))}" y2="#{f(to_y.call(v_ray))}" stroke="#0284c7" stroke-width="0.35" stroke-dasharray="3,1.2"/>)
        [37.0, 37.0 + 32.0, 37.0 + 160.0, 37.0 + ray_len - 32.0].select { |u| u < side_d - 10 }.each do |hu|
          out << %(<circle cx="#{f(to_x.call(hu))}" cy="#{f(to_y.call(v_ray))}" r="0.65" fill="#0284c7"/>)
        end
        out << %(<text x="#{f(to_x.call(37.0 + ray_len * 0.5))}" y="#{f(to_y.call(v_ray) - 1.5)}" font-size="1.9" font-weight="bold" fill="#0369a1" text-anchor="middle">RAY NK T#{i + 1} (Z=#{v_ray.round} • L=#{ray_len.round})</text>)
      end

      # Vị trí bắt tay nâng Blum HF / Piston
      if is_blum
        v_blum = side_h - 110.0
        out << %(<rect x="#{f(to_x.call(37.0))}" y="#{f(to_y.call(side_h - 32.0))}" width="#{f(128.0 * sc)}" height="#{f(180.0 * sc)}" fill="rgba(14,165,233,0.12)" stroke="#0284c7" stroke-width="0.3" stroke-dasharray="2,1"/>)
        [37.0, 69.0].each { |hu| [side_h - 52.0, side_h - 180.0].each { |hv| out << %(<circle cx="#{f(to_x.call(hu))}" cy="#{f(to_y.call(hv))}" r="0.7" fill="#0284c7"/>) } }
        out << %(<text x="#{f(to_x.call(100.0))}" y="#{f(to_y.call(v_blum))}" font-size="2.0" font-weight="bold" fill="#0369a1" text-anchor="middle">BLUM HF</text>)
      elsif is_piston
        v_pis = side_h - 85.0
        out << %(<circle cx="#{f(to_x.call(55.0))}" cy="#{f(to_y.call(v_pis))}" r="0.8" fill="#059669"/>)
        out << %(<text x="#{f(to_x.call(70.0))}" y="#{f(to_y.call(v_pis) + 0.7)}" font-size="1.9" font-weight="bold" fill="#047857">PISTON (X=55, Z=#{v_pis.round})</text>)
      end

      # Nhãn mép trước / sau & kích thước
      out << %(<text x="#{f(ox - 2.0)}" y="#{f(oy_bot - side_h * sc * 0.5)}" font-size="2.0" font-weight="bold" fill="#0284c7" text-anchor="middle" transform="rotate(-90 #{f(ox - 2.0)} #{f(oy_bot - side_h * sc * 0.5)})">MÉP TRƯỚC</text>)
      out << svg_arch_dim(ox, oy_bot + 5.2, ox + side_d * sc, oy_bot + 5.2, side_d.round.to_s, ext1: [ox, oy_bot], ext2: [ox + side_d * sc, oy_bot])
      out << svg_arch_dim(ox + side_d * sc + 6.0, oy_bot, ox + side_d * sc + 6.0, oy_bot - side_h * sc, side_h.round.to_s, vert: true,
                          ext1: [ox + side_d * sc, oy_bot], ext2: [ox + side_d * sc, oy_bot - side_h * sc])
      out.join("\n")
    end

    def self.render_zoom_column(bx, by, bw, bh, cfg, g, cu, leaves, hinge_spec)
      out = []
      # Chi tiết phóng to A: Đế bản lề CNC
      r = [bw * 0.34, 22.0].min
      cx = bx + bw * 0.5
      cy1 = by + r + 8.0
      out << %(<text x="#{f(cx)}" y="#{f(by + 5.0)}" font-size="2.3" font-weight="bold" fill="#0f172a" text-anchor="middle">CT A: ĐẾ BẢN LỀ CNC</text>)
      out << %(<circle cx="#{f(cx)}" cy="#{f(cy1)}" r="#{f(r)}" fill="#f8fafc" stroke="#0284c7" stroke-width="0.45"/>)
      out << %(<line x1="#{f(cx - r * 0.55)}" y1="#{f(cy1 - r * 0.7)}" x2="#{f(cx - r * 0.55)}" y2="#{f(cy1 + r * 0.7)}" stroke="#0f172a" stroke-width="0.45"/>)
      if hinge_spec[:layout] == :horiz
        out << %(<circle cx="#{f(cx - 2)}" cy="#{f(cy1)}" r="1.4" fill="#dc2626"/>)
        out << %(<circle cx="#{f(cx + 8)}" cy="#{f(cy1)}" r="1.4" fill="#dc2626"/>)
        out << %(<text x="#{f(cx)}" y="#{f(cy1 + 8.5)}" font-size="2.0" fill="#0f172a" text-anchor="middle">19 + 32mm • 2×Ø3</text>)
      elsif hinge_spec[:layout] == :quad
        [[-2, -4.5], [-2, 4.5], [6, -4.5], [6, 4.5]].each { |dx, dy| out << %(<circle cx="#{f(cx + dx)}" cy="#{f(cy1 + dy)}" r="1.2" fill="#dc2626"/>) }
        out << %(<text x="#{f(cx)}" y="#{f(cy1 + 11.0)}" font-size="2.0" fill="#0f172a" text-anchor="middle">24/13 × 32mm • 4×Ø3</text>)
      else
        out << %(<circle cx="#{f(cx + 2)}" cy="#{f(cy1 - 5)}" r="1.4" fill="#dc2626"/>)
        out << %(<circle cx="#{f(cx + 2)}" cy="#{f(cy1 + 5)}" r="1.4" fill="#dc2626"/>)
        out << %(<text x="#{f(cx)}" y="#{f(cy1 + 11.5)}" font-size="2.0" fill="#0f172a" text-anchor="middle">37mm • Bước 32 • 2×Ø3</text>)
      end

      # Chi tiết phóng to B: Chén bản lề Ø35mm trên cánh
      cy2 = cy1 + r * 2.0 + 11.0
      out << %(<text x="#{f(cx)}" y="#{f(cy2 - r - 2.5)}" font-size="2.3" font-weight="bold" fill="#0f172a" text-anchor="middle">CT B: CHÉN BẢN LỀ Ø35</text>)
      out << %(<circle cx="#{f(cx)}" cy="#{f(cy2)}" r="#{f(r)}" fill="#f8fafc" stroke="#dc2626" stroke-width="0.45"/>)
      out << %(<line x1="#{f(cx - r * 0.55)}" y1="#{f(cy2 - r * 0.7)}" x2="#{f(cx - r * 0.55)}" y2="#{f(cy2 + r * 0.7)}" stroke="#0f172a" stroke-width="0.45"/>)
      out << %(<circle cx="#{f(cx + 1.5)}" cy="#{f(cy2)}" r="6.2" fill="rgba(220,38,38,0.12)" stroke="#dc2626" stroke-width="0.4"/>)
      out << %(<circle cx="#{f(cx + 5.2)}" cy="#{f(cy2 - 7.5)}" r="1.0" fill="#dc2626"/>)
      out << %(<circle cx="#{f(cx + 5.2)}" cy="#{f(cy2 + 7.5)}" r="1.0" fill="#dc2626"/>)
      out << %(<text x="#{f(cx)}" y="#{f(cy2 + 12.5)}" font-size="2.0" fill="#0f172a" text-anchor="middle">Tâm 21.5 • Vít 9.5/45</text>)

      # Bảng tóm tắt thông số kỹ thuật module & danh sách khấu đa hạng mục
      ty = cy2 + r + 8.0
      lines = [
        "Mã / Tên: #{cfg['code']} — #{cfg['name']}",
        "Kích thước: #{g[:w].round} × #{g[:d].round} × #{g[:h].round} mm",
        "Ván thùng / hậu: #{g[:bt].round} / #{g[:back_t].round} mm",
        "Kết cấu: #{Config::JOINERY_TYPES[g[:kc]][:label]}",
        "Kiểu mở: #{(Config::DOOR_TYPES[cfg['b02_so_canh'].to_i] || {})[:label]}",
        "Hệ cánh: #{(Config::DOOR_MATERIALS[cfg['b01_loai_canh'].to_i] || {})[:label]}",
        "Khe hở cánh: #{g[:khe_canh]} mm",
        "--- HẠNG MỤC KHẤU (#{cu[:items].length}) ---"
      ]
      if cu[:items].empty?
        lines << '• Không có khấu tủ'
      else
        cu[:items].first(8).each_with_index { |it, i| lines << "• #{i + 1}. #{it[:label]}" }
      end

      lines.each_with_index do |ln, idx|
        y_ln = ty + idx * 4.2
        break if y_ln > by + bh - 3.0
        bold = ln.start_with?('---') ? ' font-weight="bold" fill="#b91c1c"' : ' fill="#0f172a"'
        out << %(<text x="#{f(bx + 3.0)}" y="#{f(y_ln)}" font-size="2.2"#{bold}>#{esc(ln[0, 44])}</text>)
      end

      out.join("\n")
    end

    # ==========================================================================
    # TRANG CUỐI: BẢNG THỐNG KÊ VÁN CẮT (BOM), BÓC CÁNH & PHỤ KIỆN
    # ==========================================================================
    def self.render_bom_sheet(bom, title, pg_num, total_pages, opts, pw, ph)
      panel_rows = bom[:panels].first(38).each_with_index.map do |p, i|
        "<tr><td class='num'>#{i + 1}</td><td>#{esc(p[:mod_code])}</td><td>#{esc(p[:part_name])}</td>" \
        "<td class='num'>#{p[:length]}</td><td class='num'>#{p[:width]}</td><td class='num'>#{p[:thick]}</td>" \
        "<td class='num'>#{p[:qty]}</td><td class='num'>#{p[:area_m2]}</td><td>#{esc(p[:edge_band])}</td><td>#{esc(p[:note])}</td></tr>"
      end.join("\n")

      door_rows = bom[:doors].first(22).each_with_index.map do |d, i|
        "<tr><td class='num'>#{i + 1}</td><td>#{esc(d[:mod_code])}</td><td>#{esc(d[:swing])}</td>" \
        "<td class='num'>#{d[:w]}×#{d[:h]}</td><td class='num'>#{d[:hinges]}</td><td>#{esc(d[:note])}</td></tr>"
      end.join("\n")

      hw_rows = bom[:hardware].each_with_index.map do |(k, v), i|
        "<tr><td class='num'>#{i + 1}</td><td>#{esc(k)}</td><td class='num'><strong>#{v}</strong></td></tr>"
      end.join("\n")

      <<~HTML
        <section class="sheet bom-sheet" id="page-#{pg_num}">
          <div class="bom-frame">
            <div class="bom-body">
              <div class="bom-title">
                <span>#{esc(title)}</span>
                <span>Tổng ván thùng: #{bom[:total_carcass_m2]} m² • Tổng cánh: #{bom[:total_door_m2]} m²</span>
              </div>
              <div class="bom-grid">
                <div class="table-wrap">
                  <div class="bom-sub">1. BẢNG CẮT VÁN THÙNG, HỘP KHẤU &amp; NGĂN KÉO (mm)</div>
                  <table class="bom">
                    <thead><tr><th class="num">#</th><th>Mã</th><th>Chi tiết</th><th class="num">Dài</th><th class="num">Rộng</th><th class="num">Dày</th><th class="num">SL</th><th class="num">m²</th><th>Cạnh</th><th>Ghi chú CNC</th></tr></thead>
                    <tbody>#{panel_rows}</tbody>
                  </table>
                </div>
                <div class="table-wrap">
                  <div class="bom-sub">2. BẢNG BÓC CÁNH TỦ</div>
                  <table class="bom">
                    <thead><tr><th class="num">#</th><th>Mã</th><th>Kiểu mở</th><th class="num">Rộng×Cao</th><th class="num">BL</th><th>Quy cách</th></tr></thead>
                    <tbody>#{door_rows.empty? ? '<tr><td colspan="6">Không có cánh tủ</td></tr>' : door_rows}</tbody>
                  </table>
                  <div class="bom-sub">3. TỔNG HỢP PHỤ KIỆN KIM KHÍ</div>
                  <table class="bom">
                    <thead><tr><th class="num">#</th><th>Tên phụ kiện</th><th class="num">Số lượng</th></tr></thead>
                    <tbody>#{hw_rows.empty? ? '<tr><td colspan="3">Không có phụ kiện</td></tr>' : hw_rows}</tbody>
                  </table>
                </div>
              </div>
            </div>
            <div class="bom-footer">
              <div><strong>ĐƠN VỊ THIẾT KẾ</strong>#{esc(opts[:company])}<br>Trang #{pg_num} / #{total_pages}</div>
              <div><strong>CHỦ ĐẦU TƯ &amp; DỰ ÁN</strong>#{esc(opts[:investor])}<br>#{esc(opts[:project])}</div>
              <div><strong>PHỤ TRÁCH</strong>TK: #{esc(opts[:designer])}<br>Sales: #{esc(opts[:sales])}</div>
              <div><strong>ĐỊA CHỈ &amp; NGÀY XUẤT</strong>#{esc(opts[:address])}<br>#{opts[:date_str]}</div>
            </div>
          </div>
        </section>
      HTML
    end

    # Ký hiệu hướng mở cánh trên Mặt Đứng (chuẩn CAD 2D NB)
    def self.svg_door_symbol(x, y, w, h, kind, compact: false)
      out = []
      out << %(<rect x="#{f(x)}" y="#{f(y)}" width="#{f(w)}" height="#{f(h)}" fill="rgba(224,242,254,0.38)" stroke="#0f172a" stroke-width="0.32"/>)
      case kind
      when :swing_left
        out << %(<polyline points="#{f(x + w)},#{f(y)} #{f(x)},#{f(y + h * 0.5)} #{f(x + w)},#{f(y + h)}" fill="none" stroke="#0284c7" stroke-width="0.24" stroke-dasharray="2,1.2"/>)
      when :swing_right
        out << %(<polyline points="#{f(x)},#{f(y)} #{f(x + w)},#{f(y + h * 0.5)} #{f(x)},#{f(y + h)}" fill="none" stroke="#0284c7" stroke-width="0.24" stroke-dasharray="2,1.2"/>)
      when :drawer
        out << %(<line x1="#{f(x + w * 0.32)}" y1="#{f(y + h * 0.25)}" x2="#{f(x + w * 0.68)}" y2="#{f(y + h * 0.25)}" stroke="#b45309" stroke-width="0.55" stroke-linecap="round"/>)
        unless compact
          out << %(<text x="#{f(x + w * 0.5)}" y="#{f(y + h * 0.25 - 1.4)}" font-size="1.8" font-weight="bold" fill="#92400e" text-anchor="middle">NGĂN KÉO</text>)
        end
      when :flip_single, :flip_piston_top, :flip_piston_bot
        out << %(<polyline points="#{f(x)},#{f(y + h)} #{f(x + w * 0.5)},#{f(y)} #{f(x + w)},#{f(y + h)}" fill="none" stroke="#059669" stroke-width="0.26" stroke-dasharray="2,1.2"/>)
        unless compact
          lbl = (kind == :flip_single) ? 'LẬT ĐƠN' : 'LẬT PISTON'
          out << %(<text x="#{f(x + w * 0.5)}" y="#{f(y + h - 2.2)}" font-size="1.8" font-weight="bold" fill="#047857" text-anchor="middle">#{lbl}</text>)
        end
      when :flip_blum_top, :flip_blum_bot
        out << %(<polyline points="#{f(x)},#{f(y + h)} #{f(x + w * 0.5)},#{f(y)} #{f(x + w)},#{f(y + h)}" fill="none" stroke="#059669" stroke-width="0.28" stroke-dasharray="2,1.2"/>)
        if !compact && kind == :flip_blum_top
          out << %(<text x="#{f(x + w * 0.5)}" y="#{f(y + h - 1.8)}" font-size="1.85" font-weight="bold" fill="#047857" text-anchor="middle">BLUM HF (LẬT ĐÔI)</text>)
        end
      when :drop_down
        out << %(<polyline points="#{f(x)},#{f(y)} #{f(x + w * 0.5)},#{f(y + h)} #{f(x + w)},#{f(y)}" fill="none" stroke="#b45309" stroke-width="0.26" stroke-dasharray="2,1.2"/>)
      end
      out.join("\n")
    end
  end
end
