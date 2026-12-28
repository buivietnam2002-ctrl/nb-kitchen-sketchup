# frozen_string_literal: true
# ==============================================================================
# NB TỦ BẾP V8 — ĐỘNG CƠ KHẤU TỦ ĐA HẠNG MỤC (MULTI-CUTOUT ENGINE)
# - Xử lý đồng thời nhiều hạng mục khấu trên 1 module tủ:
#   * Khấu cột suốt cao (Sau Trái / Sau Phải)
#   * Khấu dầm góc trên (Trên Trái / Trên Phải / Suốt rộng Sau Trên)
#   * Khấu góc dưới & gờ chân/ống nước (Dưới Trái / Dưới Phải / Suốt rộng Sau Dưới)
#   * Khấu hồi ốp gỗ xà trước & Khấu chữ U xà giữa ngăn kéo (vát 45°)
#   * Khấu chữ U bám mép tấm tùy chọn, Khoét lỗ chữ nhật & Lỗ tròn Ø (ống hút mùi, ống nước)
# - Một nguồn chân lý duy nhất cho dựng 3D SketchUp, xuất 2D SVG/PDF, DXF & Bóc ván BOM
# ==============================================================================

require_relative 'config'

module NBKitchenV8
  module CutoutEngine
    EPS = 0.05

    # --------------------------------------------------------------------------
    # Thuật toán trừ đa hình chữ nhật 2D (Grid CSG) -> trả về đường bao ngoài (CCW)
    # và các lỗ khoét bên trong (CW), xử lý mọi trường hợp chồng lấn / đa khấu!
    # --------------------------------------------------------------------------
    def self.subtract_rects(u_max, v_max, raw_rects)
      u_max = u_max.to_f
      v_max = v_max.to_f
      return { outer_loops: [], hole_loops: [], rects: [] } if u_max <= 1.0 || v_max <= 1.0

      rects = []
      (raw_rects || []).each do |r|
        u0 = [[r[0].to_f, 0.0].max, u_max].min
        v0 = [[r[1].to_f, 0.0].max, v_max].min
        u1 = [[r[2].to_f, 0.0].max, u_max].min
        v1 = [[r[3].to_f, 0.0].max, v_max].min
        next if (u1 - u0) < 0.5 || (v1 - v0) < 0.5
        rects << [u0, v0, u1, v1]
      end

      if rects.empty?
        return {
          outer_loops: [[[0.0, 0.0], [u_max, 0.0], [u_max, v_max], [0.0, v_max]]],
          hole_loops: [],
          rects: []
        }
      end

      xs = merge_sorted([0.0, u_max] + rects.flat_map { |r| [r[0], r[2]] })
      ys = merge_sorted([0.0, v_max] + rects.flat_map { |r| [r[1], r[3]] })
      nx = xs.length - 1
      ny = ys.length - 1
      return { outer_loops: [], hole_loops: [], rects: rects } if nx <= 0 || ny <= 0

      filled = Array.new(ny) { Array.new(nx, true) }
      ny.times do |iy|
        cy = (ys[iy] + ys[iy + 1]) * 0.5
        nx.times do |ix|
          cx = (xs[ix] + xs[ix + 1]) * 0.5
          if rects.any? { |r| cx > r[0] + EPS && cx < r[2] - EPS && cy > r[1] + EPS && cy < r[3] - EPS }
            filled[iy][ix] = false
          end
        end
      end

      # Trích xuất các cạnh biên có hướng (giữ vùng đặc nằm bên trái cạnh)
      adj = Hash.new { |h, k| h[k] = [] }
      ny.times do |iy|
        nx.times do |ix|
          next unless filled[iy][ix]
          # Dưới -> phải
          if iy == 0 || !filled[iy - 1][ix]
            adj[[ix, iy]] << [ix + 1, iy]
          end
          # Phải -> lên
          if ix == nx - 1 || !filled[iy][ix + 1]
            adj[[ix + 1, iy]] << [ix + 1, iy + 1]
          end
          # Trên -> trái
          if iy == ny - 1 || !filled[iy + 1][ix]
            adj[[ix + 1, iy + 1]] << [ix, iy + 1]
          end
          # Trái -> xuống
          if ix == 0 || !filled[iy][ix - 1]
            adj[[ix, iy + 1]] << [ix, iy]
          end
        end
      end

      loops = trace_loops(adj, xs, ys)
      outer_loops = []
      hole_loops  = []
      loops.each do |lp|
        simp = simplify_collinear(lp)
        next if simp.length < 3
        area = polygon_signed_area(simp)
        next if area.abs < 1.0
        if area > 0
          outer_loops << simp
        else
          hole_loops << simp
        end
      end

      { outer_loops: outer_loops, hole_loops: hole_loops, rects: rects }
    end

    def self.merge_sorted(vals)
      sorted = vals.sort
      out = []
      sorted.each do |v|
        out << v if out.empty? || (v - out.last).abs > EPS
      end
      out
    end

    def self.trace_loops(adj, xs, ys)
      used = {}
      loops = []

      adj.keys.sort.each do |start_node|
        adj[start_node].each do |first_next|
          edge_key = [start_node, first_next]
          next if used[edge_key]

          loop_nodes = [start_node]
          prev = start_node
          curr = first_next
          used[edge_key] = true
          guard = 0

          while curr != start_node && guard < 10_000
            guard += 1
            loop_nodes << curr
            candidates = (adj[curr] || []).reject { |nxt| used[[curr, nxt]] }
            break if candidates.empty?

            nxt = if candidates.length == 1
                    candidates.first
                  else
                    pick_rightmost_turn(prev, curr, candidates)
                  end
            used[[curr, nxt]] = true
            prev = curr
            curr = nxt
          end

          if curr == start_node && loop_nodes.length >= 3
            loops << loop_nodes.map { |ix, iy| [xs[ix], ys[iy]] }
          end
        end
      end
      loops
    end

    def self.pick_rightmost_turn(prev, curr, candidates)
      dx0 = curr[0] - prev[0]
      dy0 = curr[1] - prev[1]
      a0 = Math.atan2(dy0, dx0)
      candidates.min_by do |cand|
        dx1 = cand[0] - curr[0]
        dy1 = cand[1] - curr[1]
        a1 = Math.atan2(dy1, dx1)
        diff = a1 - a0
        diff += 2.0 * Math::PI while diff <= -Math::PI
        diff -= 2.0 * Math::PI while diff > Math::PI
        diff
      end
    end

    def self.simplify_collinear(pts)
      return pts if pts.length < 3
      out = pts.dup
      changed = true
      while changed && out.length >= 3
        changed = false
        n = out.length
        n.times do |i|
          a = out[(i - 1) % n]
          b = out[i]
          c = out[(i + 1) % n]
          cross = (b[0] - a[0]) * (c[1] - b[1]) - (b[1] - a[1]) * (c[0] - b[0])
          if cross.abs < 1e-4
            out.delete_at(i)
            changed = true
            break
          end
        end
      end
      out
    end

    def self.polygon_signed_area(pts)
      s = 0.0
      n = pts.length
      n.times do |i|
        j = (i + 1) % n
        s += pts[i][0] * pts[j][1] - pts[j][0] * pts[i][1]
      end
      s * 0.5
    end

    # --------------------------------------------------------------------------
    # Tính toàn bộ kết quả khấu cho từng tấm ván + danh sách hộp bịt khấu 3D
    # --------------------------------------------------------------------------
    def self.compute(cfg)
      g = Config.carcass_geometry(cfg)
      items = Config.effective_cutouts(cfg)
      leaves = Config.door_leaves(cfg)
      shelves = Config.shelf_z_positions(cfg)

      panel_rects = {
        hoi_trai: [],
        hoi_phai: [],
        day:      [],
        noc:      [],
        hau:      [],
        dot:      {} # keyed by shelf index
      }
      panel_holes = {
        hoi_trai: [],
        hoi_phai: [],
        day:      [],
        noc:      [],
        hau:      [],
        dot:      {}
      }
      shelves.each_with_index do |_, idx|
        panel_rects[:dot][idx] = []
        panel_holes[:dot][idx] = []
      end

      closure_panels = []
      rail_claddings = []
      mid_rails      = []
      normalized_items = []

      w  = g[:w]
      h  = g[:h]
      d  = g[:d]
      bt = g[:bt]
      h_chan = g[:h_chan]
      box_h  = g[:box_h]
      side_z0 = g[:side_z0]
      side_h  = g[:side_h]
      sau_hoi = g[:sau_hoi]

      items.each_with_index do |raw, idx|
        kind = raw['kind'].to_s
        case kind
        when 'back_left', 'back_right', 'top_left', 'top_right', 'bot_left', 'bot_right', 'top_back_full', 'bot_back_full'
          is_full_w = (kind == 'top_back_full' || kind == 'bot_back_full')
          is_full_h = (kind == 'back_left' || kind == 'back_right')
          is_right  = kind.end_with?('right')
          is_top    = kind.start_with?('top_')
          is_bot    = kind.start_with?('bot_')

          cu_w = is_full_w ? w : [[raw['w'].to_f, 20.0].max, w - bt * 2.0].min
          cu_d = [[raw['d'].to_f, 20.0].max, d - bt * 2.0].min
          cu_h = is_full_h ? box_h : [[raw['h'].to_f, 20.0].max, box_h - bt].min

          x0 = is_full_w ? 0.0 : (is_right ? (w - cu_w) : 0.0)
          x1 = x0 + cu_w
          y0 = d - cu_d
          y1 = d
          z0 = is_full_h ? h_chan : (is_top ? (h - cu_h) : h_chan)
          z1 = is_full_h ? h : (is_top ? h : (h_chan + cu_h))

          spec = {
            id: raw['id'] || "cu_#{idx + 1}",
            kind: kind,
            label: (raw['label'] && !raw['label'].empty?) ? raw['label'] : default_cutout_label(kind),
            x0: x0, x1: x1, y0: y0, y1: y1, z0: z0, z1: z1,
            cu_w: cu_w, cu_d: cu_d, cu_h: cu_h,
            is_full_w: is_full_w, is_full_h: is_full_h,
            is_right: is_right, is_top: is_top, is_bot: is_bot,
            closure_box: raw['closure_box'] != false
          }
          normalized_items << spec

          # 1. Cắt vào Hồi Trái / Hồi Phải
          g_v0 = z0 - side_z0
          g_v1 = z1 - side_z0
          g_u0 = y0
          g_u1 = sau_hoi
          if g_u1 > g_u0 + 0.5 && g_v1 > g_v0 + 0.5
            panel_rects[:hoi_trai] << [g_u0, g_v0, g_u1, g_v1] if is_full_w || !is_right
            panel_rects[:hoi_phai] << [g_u0, g_v0, g_u1, g_v1] if is_full_w || is_right
          end

          # 2. Cắt vào Đáy tủ (khi khấu chạm đáy: back_*, bot_*)
          if is_full_h || is_bot
            panel_rects[:day] << [x0 - g[:bot_x0], y0, x1 - g[:bot_x0], g[:bot_d]]
          end

          # 3. Cắt vào Nóc tủ (khi nóc kín và khấu chạm nóc: back_*, top_*)
          if g[:noc_kin] && (is_full_h || is_top)
            panel_rects[:noc] << [x0 - g[:top_x0], y0, x1 - g[:top_x0], g[:top_d]]
          end

          # 4. Cắt vào Hậu tủ
          unless g[:back_two_rails]
            panel_rects[:hau] << [x0 - g[:back_x0], z0 - g[:back_z0], x1 - g[:back_x0], z1 - g[:back_z0]]
          end

          # 5. Cắt vào Đợt ngang nếu đợt rơi trong khoảng Z của khấu
          shelves.each_with_index do |sh, s_idx|
            sz0 = sh[:z]
            sz1 = sh[:z] + bt
            if sz1 > z0 + 0.5 && sz0 < z1 - 0.5
              panel_rects[:dot][s_idx] << [x0 - bt, y0 - g[:shelf_y0], x1 - bt, g[:shelf_d]]
            end
          end

          # 6. Tạo Hộp bịt khấu 18mm tự động (Closure Box — giống CAD 2D NB)
          if spec[:closure_box]
            build_closure_box_panels(spec, g, closure_panels)
          end

        when 'front_rail_notch'
          # Khấu hồi góc trên-trước để ốp gỗ thanh xà chạy suốt
          n_d = [[raw['d'].to_f, 5.0].max, sau_hoi * 0.45].min
          n_h = [[raw['h'].to_f, 12.0].max, side_h * 0.45].min
          panel_rects[:hoi_trai] << [0.0, side_h - n_h, n_d, side_h]
          panel_rects[:hoi_phai] << [0.0, side_h - n_h, n_d, side_h]
          rail_claddings << {
            name: 'Op_Go_Xa_Truoc',
            x: 0.0, y: 0.0, z: side_z0 + side_h - n_h,
            w: w, d: n_d, h: n_h,
            label: "Ốp gỗ xà trước (#{n_d.round}×#{n_h.round}mm)"
          }
          normalized_items << {
            id: raw['id'] || "cu_#{idx + 1}",
            kind: kind, label: "Khấu hồi ốp gỗ xà #{n_d.round}×#{n_h.round}",
            cu_d: n_d, cu_h: n_h
          }

        when 'drawer_mid_rail'
          # Khấu chữ U ở mặt trước hồi cho thanh xà giữa các ngăn kéo (cánh vát 45°)
          drawer_leaves = leaves.select { |lf| lf[:kind] == :drawer }.sort_by { |lf| lf[:z] }
          if drawer_leaves.length >= 2
            r_d = [[raw['d'].to_f, 5.0].max, sau_hoi * 0.45].min
            r_h = [[raw['h'].to_f, 50.0].max, 140.0].min
            (0...(drawer_leaves.length - 1)).each do |ti|
              upper_leaf = drawer_leaves[ti + 1]
              rail_top = upper_leaf[:z]
              rail_bot = rail_top - r_h
              loc_bot = rail_bot - side_z0
              loc_top = rail_top - side_z0
              if loc_top > 10.0 && loc_bot < side_h - 10.0
                panel_rects[:hoi_trai] << [0.0, loc_bot, r_d, loc_top]
                panel_rects[:hoi_phai] << [0.0, loc_bot, r_d, loc_top]
                mid_rails << {
                  name: "Xa_Giua_NK_#{ti + 1}",
                  x: 0.0, y: 0.0, z: rail_bot,
                  w: w, d: r_d, h: r_h,
                  y_from_side_bot: loc_bot.round(1),
                  label: "Xà giữa ngăn kéo #{ti + 1} (#{r_d.round}×#{r_h.round}mm)"
                }
              end
            end
            normalized_items << {
              id: raw['id'] || "cu_#{idx + 1}",
              kind: kind, label: "Khấu U xà giữa NK #{r_d.round}×#{r_h.round}",
              cu_d: r_d, cu_h: r_h, count: mid_rails.length
            }
          end

        when 'u_notch_panel'
          # Khấu chữ U bám mép bất kỳ trên tấm chỉ định (Hồi / Hậu / Đáy / Nóc / Đợt)
          target = raw['panel'].to_s.to_sym
          edge   = raw['edge'].to_s
          pos    = raw['x'].to_f
          nw     = [raw['w'].to_f, 10.0].max
          nd     = [raw['d'].to_f, 10.0].max
          umax, vmax = panel_extents(target, g)
          if umax > 0 && vmax > 0
            rect = case edge
                   when 'front', 'left'   then [0.0, pos, nd, pos + nw]
                   when 'back', 'right'   then [umax - nd, pos, umax, pos + nw]
                   when 'top'             then [pos, vmax - nd, pos + nw, vmax]
                   else                        [pos, 0.0, pos + nw, nd] # bottom
                   end
            apply_rect_to_target(panel_rects, target, rect)
            normalized_items << {
              id: raw['id'] || "cu_#{idx + 1}",
              kind: kind, panel: target.to_s, edge: edge,
              label: (raw['label'] && !raw['label'].empty?) ? raw['label'] : "Khấu U #{panel_label(target)} (#{nw.round}×#{nd.round})",
              rect: rect, cu_w: nw, cu_d: nd
            }
          end

        when 'rect_opening'
          # Khoét ô chữ nhật xuyên tấm (ổ cắm, hộp gen, thoát nhiệt, ống vuông)
          target = raw['panel'].to_s.to_sym
          rx = raw['x'].to_f
          ry = raw['y'].to_f
          rw = [raw['w'].to_f, 15.0].max
          rh = [raw['h'].to_f, 15.0].max
          rect = [rx, ry, rx + rw, ry + rh]
          apply_rect_to_target(panel_rects, target, rect)
          normalized_items << {
            id: raw['id'] || "cu_#{idx + 1}",
            kind: kind, panel: target.to_s,
            label: (raw['label'] && !raw['label'].empty?) ? raw['label'] : "Khoét vuông #{panel_label(target)} #{rw.round}×#{rh.round}",
            rect: rect, cu_w: rw, cu_h: rh
          }

        when 'round_hole'
          # Khoét lỗ tròn Ø xuyên tấm (ống hút mùi Ø150, ống thoát nước Ø48/60/110, lỗ dây điện)
          target = raw['panel'].to_s.to_sym
          cx = raw['x'].to_f
          cy = raw['y'].to_f
          dia = [raw['dia'].to_f, 10.0].max
          hole = {
            cx: cx, cy: cy, r: dia * 0.5, dia: dia,
            label: (raw['label'] && !raw['label'].empty?) ? raw['label'] : "Ø#{dia.round}"
          }
          apply_hole_to_target(panel_holes, target, hole)
          normalized_items << {
            id: raw['id'] || "cu_#{idx + 1}",
            kind: kind, panel: target.to_s,
            label: "Khoét #{hole[:label]} trên #{panel_label(target)} (#{cx.round},#{cy.round})",
            cx: cx, cy: cy, dia: dia
          }
        end
      end

      # Giải hình học 2D cuối cùng cho từng tấm
      panels = {
        hoi_trai: solve_panel(sau_hoi, side_h, panel_rects[:hoi_trai], panel_holes[:hoi_trai]),
        hoi_phai: solve_panel(sau_hoi, side_h, panel_rects[:hoi_phai], panel_holes[:hoi_phai]),
        day:      solve_panel(g[:bot_w], g[:bot_d], panel_rects[:day], panel_holes[:day]),
        noc:      solve_panel(g[:top_w], g[:top_d], panel_rects[:noc], panel_holes[:noc]),
        hau:      solve_panel(g[:back_w], g[:back_h], panel_rects[:hau], panel_holes[:hau]),
        dot:      {}
      }
      shelves.each_with_index do |_, idx|
        panels[:dot][idx] = solve_panel(g[:inner_w], g[:shelf_d], panel_rects[:dot][idx], panel_holes[:dot][idx])
      end

      {
        items:          normalized_items,
        panels:         panels,
        closure_panels: closure_panels,
        rail_claddings: rail_claddings,
        mid_rails:      mid_rails
      }
    end

    def self.solve_panel(u_max, v_max, rects, holes)
      res = subtract_rects(u_max, v_max, rects)
      valid_holes = (holes || []).select do |hl|
        cx = hl[:cx]
        cy = hl[:cy]
        r  = hl[:r]
        inside_bounds = (cx - r >= 2.0 && cx + r <= u_max - 2.0 && cy - r >= 2.0 && cy + r <= v_max - 2.0)
        cut_away = res[:rects].any? { |rc| cx > rc[0] && cx < rc[2] && cy > rc[1] && cy < rc[3] }
        inside_bounds && !cut_away
      end
      res.merge(u_max: u_max, v_max: v_max, round_holes: valid_holes, has_ops: (!res[:rects].empty? || !valid_holes.empty?))
    end

    def self.build_closure_box_panels(spec, g, out)
      bt = g[:bt]
      w  = g[:w]
      d  = g[:d]
      h  = g[:h]
      h_chan = g[:h_chan]
      cu_w = spec[:cu_w]
      cu_d = spec[:cu_d]
      cu_h = spec[:cu_h]
      z0   = spec[:z0]
      z1   = spec[:z1]
      tag  = spec[:id]

      # Phạm vi Z lọt lòng cho các tấm bịt đứng
      vz0 = (spec[:is_full_h] || spec[:is_bot]) ? (h_chan + bt) : z0
      vz1 = (spec[:is_full_h] || spec[:is_top]) ? (g[:noc_kin] ? h - bt : h) : z1
      vh  = [vz1 - vz0, 20.0].max

      if spec[:is_full_w]
        # Khấu suốt chiều rộng (dầm ngang hoặc gờ chân sau)
        out << {
          name: "Hau_Bit_Khau_#{tag}",
          role: 'Hậu bịt khấu ngang',
          x: bt, y: d - cu_d - bt, z: vz0,
          w: g[:inner_w], d: bt, h: vh,
          note: "#{spec[:label]} #{cu_w.round}×#{cu_d.round}×#{cu_h.round}mm"
        }
        hz = spec[:is_top] ? (z0 - bt) : z1
        out << {
          name: "Dot_Bit_Khau_#{tag}",
          role: 'Đợt bịt khấu ngang',
          x: bt, y: d - cu_d - bt, z: hz,
          w: g[:inner_w], d: cu_d + bt, h: bt,
          note: "Bịt ngang #{spec[:label]}"
        }
      else
        # Khấu góc (Sau Trái / Sau Phải / Trên Trái / Trên Phải / Dưới Trái / Dưới Phải)
        side_lbl = spec[:is_right] ? 'Phải' : 'Trái'
        vx = spec[:is_right] ? (w - cu_w - bt) : cu_w
        hx = spec[:is_right] ? (w - cu_w) : 0.0

        # 1. Vách bịt đứng theo chiều sâu cu_d
        out << {
          name: "Vach_Bit_Khau_#{tag}",
          role: "Vách bịt khấu đứng (#{side_lbl})",
          x: vx, y: d - cu_d, z: vz0,
          w: bt, d: cu_d, h: vh,
          note: "#{spec[:label]} #{cu_w.round}×#{cu_d.round}×#{cu_h.round}mm"
        }
        # 2. Hậu bịt mặt trước khoang khấu (lọt lòng hồi, phủ đầu vách bịt đứng)
        hx = spec[:is_right] ? (w - cu_w - bt) : bt
        hw = [cu_w, 20.0].max
        out << {
          name: "Hau_Bit_Khau_#{tag}",
          role: "Hậu bịt khấu (#{side_lbl})",
          x: hx,
          y: d - cu_d - bt,
          z: vz0,
          w: hw, d: bt, h: vh,
          note: "Bịt mặt trước hộp khấu (#{side_lbl})"
        }
        # 3. Đợt bịt ngang (chỉ cho khấu góc trên / góc dưới không suốt cao)
        unless spec[:is_full_h]
          hz = spec[:is_top] ? (z0 - bt) : z1
          out << {
            name: "Dot_Bit_Khau_#{tag}",
            role: "Đợt bịt khấu ngang (#{side_lbl})",
            x: hx,
            y: d - cu_d - bt,
            z: hz,
            w: hw, d: cu_d + bt, h: bt,
            note: "Tấm bịt ngang hộp khấu (#{side_lbl})"
          }
        end
      end
    end

    def self.panel_extents(target, g)
      case target
      when :hoi_trai, :hoi_phai then [g[:sau_hoi], g[:side_h]]
      when :day                 then [g[:bot_w], g[:bot_d]]
      when :noc                 then [g[:top_w], g[:top_d]]
      when :hau                 then [g[:back_w], g[:back_h]]
      when :dot                 then [g[:inner_w], g[:shelf_d]]
      else                           [0.0, 0.0]
      end
    end

    def self.apply_rect_to_target(panel_rects, target, rect)
      if target == :dot
        panel_rects[:dot].each_key { |k| panel_rects[:dot][k] << rect }
      elsif panel_rects.key?(target)
        panel_rects[target] << rect
      end
    end

    def self.apply_hole_to_target(panel_holes, target, hole)
      if target == :dot
        panel_holes[:dot].each_key { |k| panel_holes[:dot][k] << hole }
      elsif panel_holes.key?(target)
        panel_holes[target] << hole
      end
    end

    def self.panel_label(sym)
      {
        hoi_trai: 'Hồi Trái',
        hoi_phai: 'Hồi Phải',
        day:      'Đáy Tủ',
        noc:      'Nóc Tủ',
        hau:      'Hậu Tủ',
        dot:      'Đợt Ngang'
      }[sym.to_sym] || sym.to_s
    end

    def self.default_cutout_label(kind)
      {
        'back_left'     => 'Khấu cột Sau Trái',
        'back_right'    => 'Khấu cột Sau Phải',
        'top_left'      => 'Khấu dầm Trên Trái',
        'top_right'     => 'Khấu dầm Trên Phải',
        'bot_left'      => 'Khấu góc Dưới Trái',
        'bot_right'     => 'Khấu góc Dưới Phải',
        'top_back_full' => 'Khấu dầm ngang Sau Trên',
        'bot_back_full' => 'Khấu gờ chân/ống Sau Dưới'
      }[kind] || kind
    end
  end
end
