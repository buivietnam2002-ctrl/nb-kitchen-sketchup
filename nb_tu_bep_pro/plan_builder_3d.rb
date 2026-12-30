# encoding: UTF-8
# ==============================================================================
# NB TU BEP PRO V50.0 — DUNG MAT BANG & MAT DUNG -> TU DONG DUNG MODEL 3D
# - Ho tro day du bo cuc: Chu I, Chu L (Trai/Phai), Chu U, Chu I/L + Ban Dao.
# - Hatch vat lieu kien truc chuan TCVN/ISO (Tuong gach ANSI31, Be tong AR-CONC,
#   Vach thach cao, Vach kinh, San gach 600x600, San go, San xuong ca).
# - 11 loai Cua & Chi tiet kien truc (Cua di 1 canh, 2 canh, Cua lua, Cua xep
#   truot, Cua am tuong, Cua so mo quay/hat, Cua so lua, Loi di thong phong,
#   Cot/Hop ky thuat, Dau cho Nuoc / Dien / Hut mui).
# - Tu dong sinh Model 3D SketchUp: Tuong duc lo cua that + Khung/Canh cua 3D +
#   Cot + San + Mat da + Kinh op bep + Day tu bep parametric NB (chinh sua tiep
#   duoc bang Bang Dieu Khien V50.0, du Ray bi/am/hop & Phu kien tuy chinh!).
# ==============================================================================
require "json"

module NB_TuBep_Pro
  extend self

  DICT_PLAN = "nb_plan_v50".freeze

  ARCH_WALL_HATCHES = {
    "brick"      => { label: "Tường gạch xây (Hatch chéo 45° đôi ANSI31)", fill3d: [232, 229, 223], hatch_id: "h_brick" },
    "concrete"   => { label: "Bê tông cốt thép (Hatch tam giác + chấm AR-CONC)", fill3d: [188, 194, 202], hatch_id: "h_concrete" },
    "drywall"    => { label: "Vách thạch cao / Khung xương (Hatch lưới + tâm)", fill3d: [242, 244, 247], hatch_id: "h_drywall" },
    "glass_wall" => { label: "Vách kính cường lực (Sọc phản quang 45°)", fill3d: [176, 220, 232], hatch_id: "h_glass" }
  }.freeze

  ARCH_FLOOR_HATCHES = {
    "tile_600"    => { label: "Sàn gạch lát 600×600 (Hatch caro)", fill3d: [240, 238, 232], hatch_id: "f_tile600" },
    "wood_plank"  => { label: "Sàn gỗ công nghiệp (Hatch nan dọc)", fill3d: [204, 174, 138], hatch_id: "f_wood" },
    "herringbone" => { label: "Sàn gỗ xương cá (Chevron)", fill3d: [194, 160, 122], hatch_id: "f_chevron" },
    "terrazzo"    => { label: "Sàn đá mài / Terrazzo", fill3d: [226, 228, 230], hatch_id: "f_terrazzo" }
  }.freeze

  ARCH_OPENING_TYPES = {
    "door_single"     => "Cửa đi 1 cánh mở quay",
    "door_double"     => "Cửa đi 2 cánh mở quay",
    "door_sliding"    => "Cửa đi lùa trượt 2 cánh",
    "door_folding"    => "Cửa xếp trượt 4 cánh",
    "door_pocket"     => "Cửa lùa âm tường",
    "window_casement" => "Cửa sổ mở quay / mở hất",
    "window_sliding"  => "Cửa sổ lùa 2 cánh",
    "arch_opening"    => "Lối đi thông phòng (Không cánh)",
    "column_box"      => "Cột bê tông / Hộp kỹ thuật",
    "me_water"        => "Điểm chờ Cấp/Thoát nước (Chậu rửa)",
    "me_power"        => "Điểm chờ Điện / Ổ cắm (Bếp/Lò)",
    "me_hood"         => "Lỗ thoát ống Hút mùi (Ø150)"
  }.freeze

  def default_plan_config
    cfg = {
      "layout"              => "L_left",       # "I" | "L_left" | "L_right" | "U" | "I_island" | "L_island"
      "wall_a"              => 3600.0,         # Tuong chinh (truc X)
      "wall_b"              => 2400.0,         # Tuong nhanh (truc -Y)
      "wall_c"              => 2000.0,         # Tuong nhanh 2 (chu U)
      "wall_t"              => 110.0,          # Day tuong (110 / 220mm)
      "ceil_h"              => 2750.0,         # Cao tran nha
      "wall_hatch"          => "brick",        # brick | concrete | drywall | glass_wall
      "floor_hatch"         => "tile_600",     # tile_600 | wood_plank | herringbone | terrazzo
      "island_w"            => 1800.0,
      "island_d"            => 800.0,
      "island_gap"          => 1100.0,
      "base_h"              => 840.0,
      "base_d"              => 600.0,
      "toe_h"               => 100.0,
      "stone_t"             => 20.0,
      "stone_curb_h"        => 100.0,
      "backsplash_h"        => 620.0,
      "wall_h"              => 720.0,
      "wall_d"              => 350.0,
      "has_top_cab"         => true,
      "top_h"               => 380.0,
      "top_d"               => 350.0,
      "ket_cau"             => 4,
      "loai_canh"           => 1,
      "day_van"             => 18.0,
      "replace_old"         => true,
      "auto_build_cabinets" => true,           # V50.1: Tuy chon tu dong dung he tu bep 3D hay chi dung Mat bang kien truc
      "include_dishwasher"  => true,           # V50.1: Tu bo tri khoang May rua bat am tu (600mm)
      "include_fridge"      => true,           # V50.1: Tu bo tri khoang Tu bao Tu lanh (850mm)
      "openings"            => [
        { "wall" => "A", "type" => "window_sliding", "offset" => 1250.0, "w" => 1100.0, "h" => 1050.0, "sill" => 1050.0, "swing_in" => true, "hinge" => "left", "depth" => 110.0, "label" => "Cửa sổ bếp" },
        { "wall" => "B", "type" => "door_single",    "offset" => 1550.0, "w" => 820.0,  "h" => 2200.0, "sill" => 0.0,    "swing_in" => true, "hinge" => "right", "depth" => 110.0, "label" => "Cửa ra sân phơi" },
        { "wall" => "A", "type" => "column_box",     "offset" => 3380.0, "w" => 220.0,  "h" => 2750.0, "sill" => 0.0,    "swing_in" => true, "hinge" => "left", "depth" => 220.0, "label" => "Hộp kỹ thuật" },
        { "wall" => "A", "type" => "me_water",       "offset" => 1650.0, "w" => 120.0,  "h" => 120.0,  "sill" => 520.0,  "swing_in" => true, "hinge" => "left", "depth" => 50.0,  "label" => "Cấp/Thoát nước" },
        { "wall" => "B", "type" => "me_hood",        "offset" => 1150.0, "w" => 150.0,  "h" => 150.0,  "sill" => 2350.0, "swing_in" => true, "hinge" => "left", "depth" => 50.0,  "label" => "Ống hút mùi Ø150" }
      ],
      "modules"             => []
    }
    cfg["modules"] = auto_generate_plan_modules(cfg)
    cfg
  end

  # ---------------- 1. TU DONG CHIA KHOANG TU THONG MINH THEO MAT BANG & MAT DUNG ----------------
  def auto_generate_plan_modules(raw_cfg)
    cfg      = raw_cfg || {}
    layout   = cfg["layout"].to_s
    wa       = [cfg["wall_a"].to_f, 1200.0].max
    wb       = [cfg["wall_b"].to_f, 1200.0].max
    wc       = [cfg["wall_c"].to_f, 1200.0].max
    base_d   = [cfg["base_d"].to_f, 500.0].max
    wall_d   = [cfg["wall_d"].to_f, 300.0].max
    base_h   = [cfg["base_h"].to_f, 700.0].max
    wall_h   = [cfg["wall_h"].to_f, 500.0].max
    bs_h     = [cfg["backsplash_h"].to_f, 450.0].max
    has_top  = !!cfg["has_top_cab"]
    top_h    = [cfg["top_h"].to_f, 250.0].max
    top_d    = [cfg["top_d"].to_f, wall_d].max
    inc_mrb  = (cfg["include_dishwasher"] != false)
    inc_frg  = (cfg["include_fridge"] != false)
    openings = cfg["openings"].is_a?(Array) ? cfg["openings"] : []
    tall_h   = base_h + bs_h + wall_h + (has_top ? top_h : 0.0)

    mods = []
    # Xac dinh khoang trong khong vuong cot / cua di tren tung tuong
    free_span_for = lambda do |wall_id, wall_len|
      x0 = 0.0
      x1 = wall_len
      openings.each do |op|
        next unless op["wall"].to_s.upcase == wall_id
        t  = op["type"].to_s
        o0 = op["offset"].to_f
        o1 = o0 + op["w"].to_f
        if %w[column_box door_single door_double door_sliding door_folding door_pocket arch_opening].include?(t)
          if o0 < wall_len * 0.35
            x0 = [x0, o1].max
          elsif o1 > wall_len * 0.65
            x1 = [x1, o0].min
          end
        end
      end
      [x0, [x1, x0 + 600.0].max]
    end

    window_overlaps = lambda do |wall_id, u0, u1|
      openings.any? do |op|
        next false unless op["wall"].to_s.upcase == wall_id
        next false unless %w[window_casement window_sliding].include?(op["type"].to_s)
        o0 = op["offset"].to_f
        o1 = o0 + op["w"].to_f
        (u0 < o1 - 40.0) && (u1 > o0 + 40.0)
      end
    end

    has_l_left  = %w[L_left U L_island].include?(layout)
    has_l_right = %w[L_right U].include?(layout)
    a0, a1      = free_span_for.call("A", wa)
    b0, b1      = (has_l_left || has_l_right) ? free_span_for.call("B", wb) : [0.0, wb]
    c0, c1      = (layout == "U") ? free_span_for.call("C", wc) : [0.0, wc]

    corner_sz = [base_d + 250.0, 850.0].max # 850mm (sâu 600 -> cánh góc 250mm, khớp chuẩn cả tủ dưới & tủ treo!)
    can_corner_l = has_l_left && a0 <= 1.0 && b0 <= 1.0 && (a1 >= corner_sz + 1100.0) && (b1 >= corner_sz + 400.0)
    b_right_0, b_right_1 = (layout == "U") ? [c0, c1] : [b0, b1]
    can_corner_r = has_l_right && (wa - a1) <= 1.0 && b_right_0 <= 1.0 &&
                   ((a1 - (can_corner_l ? corner_sz : a0)) >= corner_sz + 950.0) &&
                   (b_right_1 >= corner_sz + 400.0)

    # ---- GOC L TRAI (Dat sat 2 tuong A & B — X=0 va Y=base_d, 0mm ho tuong!) ----
    if can_corner_l
      mods << {
        "id" => "m_corner_l_b", "wall" => "A", "he_tu" => 1, "role" => "corner_l",
        "name" => "Tủ Góc L Trái (#{corner_sz.to_i}×#{corner_sz.to_i})",
        "offset" => 0.0, "w" => corner_sz, "d" => corner_sz, "h" => base_h,
        "kieu_mo" => 1, "ray_loai" => 1, "pk_loai" => 0, "pk_custom_id" => "",
        "loai_mod" => 2, "goc_kieu" => 1, "goc_huong" => 1, "goc_sau_x" => base_d, "goc_sau_y" => base_d
      }
      unless window_overlaps.call("A", 0.0, corner_sz) || window_overlaps.call("B", 0.0, corner_sz)
        mods << {
          "id" => "m_corner_l_w", "wall" => "A", "he_tu" => 2, "role" => "corner_l_wall",
          "name" => "Tủ Treo Góc L Trái",
          "offset" => 0.0, "w" => corner_sz, "d" => corner_sz, "h" => wall_h, "z_off" => (base_h + bs_h).round(1),
          "kieu_mo" => 1, "ray_loai" => 1, "pk_loai" => 0, "pk_custom_id" => "",
          "loai_mod" => 3, "goc_kieu" => 1, "goc_huong" => 1, "goc_sau_x" => wall_d, "goc_sau_y" => wall_d
        }
        if has_top
          mods << {
            "id" => "m_corner_l_t", "wall" => "A", "he_tu" => 2, "role" => "top",
            "name" => "Tủ Kịch Trần Góc L",
            "offset" => 0.0, "w" => corner_sz, "d" => corner_sz, "h" => top_h, "z_off" => (base_h + bs_h + wall_h).round(1),
            "kieu_mo" => 1, "ray_loai" => 1, "pk_loai" => 0, "pk_custom_id" => "",
            "loai_mod" => 3, "goc_kieu" => 1, "goc_huong" => 1, "goc_sau_x" => top_d, "goc_sau_y" => top_d
          }
        end
      end
    end

    # ---- GOC L PHAI (Cho L_right / Chu U — sat 2 tuong A & B/C phai!) ----
    if can_corner_r
      r_wall_chk = (layout == "U") ? "C" : "B"
      mods << {
        "id" => "m_corner_r_b", "wall" => "A", "he_tu" => 1, "role" => "corner_l",
        "name" => "Tủ Góc L Phải (#{corner_sz.to_i}×#{corner_sz.to_i})",
        "offset" => (wa - corner_sz).round(1), "w" => corner_sz, "d" => corner_sz, "h" => base_h,
        "kieu_mo" => 13, "ray_loai" => 1, "pk_loai" => 0, "pk_custom_id" => "",
        "loai_mod" => 2, "goc_kieu" => 1, "goc_huong" => 2, "goc_sau_x" => base_d, "goc_sau_y" => base_d
      }
      unless window_overlaps.call("A", wa - corner_sz, wa) || window_overlaps.call(r_wall_chk, 0.0, corner_sz)
        mods << {
          "id" => "m_corner_r_w", "wall" => "A", "he_tu" => 2, "role" => "corner_l_wall",
          "name" => "Tủ Treo Góc L Phải",
          "offset" => (wa - corner_sz).round(1), "w" => corner_sz, "d" => corner_sz, "h" => wall_h, "z_off" => (base_h + bs_h).round(1),
          "kieu_mo" => 13, "ray_loai" => 1, "pk_loai" => 0, "pk_custom_id" => "",
          "loai_mod" => 3, "goc_kieu" => 1, "goc_huong" => 2, "goc_sau_x" => wall_d, "goc_sau_y" => wall_d
        }
        if has_top
          mods << {
            "id" => "m_corner_r_t", "wall" => "A", "he_tu" => 2, "role" => "top",
            "name" => "Tủ Kịch Trần Góc Phải",
            "offset" => (wa - corner_sz).round(1), "w" => corner_sz, "d" => corner_sz, "h" => top_h, "z_off" => (base_h + bs_h + wall_h).round(1),
            "kieu_mo" => 13, "ray_loai" => 1, "pk_loai" => 0, "pk_custom_id" => "",
            "loai_mod" => 3, "goc_kieu" => 1, "goc_huong" => 2, "goc_sau_x" => top_d, "goc_sau_y" => top_d
          }
        end
      end
    end

    # ---- TUONG A (TUONG CHINH) ----
    start_a = can_corner_l ? corner_sz : (has_l_left ? [a0, base_d].max : a0)
    end_a   = can_corner_r ? (wa - corner_sz) : (has_l_right ? [a1, wa - base_d].min : a1)
    span_a  = [end_a - start_a, 600.0].max

    # Kiem tra nhanh B co du cho cho Bep tu hay khong (de khi chu L/U phan tach khu Bep - Chau hop ly)
    b_start_eff = can_corner_l ? corner_sz : ((has_l_right && can_corner_r && layout == "L_right") ? corner_sz : [b0, base_d].max)
    b_span_est  = (has_l_left || has_l_right) ? [b1 - b_start_eff, 0.0].max : 0.0
    hob_on_b    = (has_l_left || has_l_right) && b_span_est >= 650.0 && span_a < 2900.0 && inc_frg

    # Chia day tu duoi + Thiet bi (May rua bat, Tu lanh, Lo nuong) tren Tuong A
    plan_a = []
    fridge_placed = false
    mrb_placed    = false

    if hob_on_b
      # Chu L/U gon: Bep tu dat nhanh B -> Tuong A bo tri Ngan keo (Ray Am) + Chau rua + MRB + Tu lanh!
      w_frg = (inc_frg && span_a >= 2250.0) ? 850.0 : 0.0
      w_mrb = (inc_mrb && (span_a - w_frg) >= 1400.0) ? 600.0 : 0.0
      rem_core = span_a - w_frg - w_mrb
      if rem_core >= 1000.0
        w_drw = [[(rem_core * 0.34).round(0), 350.0].max, 500.0].min
        w_snk = (rem_core - w_drw).round(0)
        plan_a << { role: "drawer", name: "Ngăn kéo 2T (Ray Âm)", w: w_drw, km: 3, ray: 2, pk: 0, he: 1 }
        plan_a << { role: "sink",   name: "Khoang Chậu rửa (2 cánh)", w: w_snk, km: 2, ray: 1, pk: 0, he: 1 }
      else
        plan_a << { role: "sink", name: "Khoang Chậu rửa (2 cánh)", w: rem_core.round(0), km: 2, ray: 1, pk: 0, he: 1 }
      end
      if w_mrb > 0
        plan_a << { role: "dishwasher", name: "Máy rửa bát âm tủ", w: w_mrb, km: 1, ray: 1, pk: 0, he: 1, loai_mod: 4, tb_kieu: 4 }
        mrb_placed = true
      end
      if w_frg > 0
        plan_a << { role: "fridge", name: "Tủ bao Tủ lạnh (SBS)", w: w_frg, km: 2, ray: 1, pk: 0, he: 3, loai_mod: 4, tb_kieu: 3, fridge_h: 1800.0 }
        fridge_placed = true
      end
    else
      # Tuong A rong hoac Chu I: bo tri day du Bep tu + Gia vi + Chau rua + MRB + Tu lanh / Lo nuong
      rem = span_a
      w_frg = (inc_frg && rem >= 2850.0) ? 850.0 : 0.0
      rem -= w_frg
      w_mrb = (inc_mrb && rem >= 2050.0) ? 600.0 : 0.0
      rem -= w_mrb

      if rem >= 2400.0
        plan_a << { role: "hob",    name: "Khoang Bếp từ (NK 2T)", w: 800.0, km: 3, ray: 2, pk: 0, he: 1 }
        plan_a << { role: "spice",  name: "Giá gia vị / Dao thớt", w: 350.0, km: 7, ray: 2, pk: 3, he: 1 }
        plan_a << { role: "sink",   name: "Khoang Chậu rửa (2 cánh)", w: 800.0, km: 2, ray: 1, pk: 0, he: 1 }
        leftover = rem - 1950.0
        if leftover >= 600.0 && w_frg == 0
          plan_a << { role: "tall_oven", name: "Tủ cột Lò nướng / Vi sóng", w: 600.0, km: 2, ray: 2, pk: 11, he: 3, loai_mod: 4, tb_kieu: 2 }
          leftover -= 600.0
        end
        if leftover >= 300.0
          plan_a << { role: "drawer", name: "Ngăn kéo 3 tầng (Ray bi)", w: leftover.round(0), km: 4, ray: 1, pk: 0, he: 1 }
        elsif leftover > 10.0
          plan_a[0][:w] += leftover.round(0)
        end
      elsif rem >= 1550.0
        w_sp  = [350.0, (rem * 0.20).round(0)].max
        w_hob = ((rem - w_sp) * 0.5).round(0)
        w_snk = (rem - w_sp - w_hob).round(0)
        plan_a << { role: "hob",   name: "Khoang Bếp từ (NK 2T)", w: w_hob, km: 3, ray: 2, pk: 0, he: 1 }
        plan_a << { role: "spice", name: "Giá gia vị / Dao thớt", w: w_sp,  km: 7, ray: 2, pk: 3, he: 1 }
        plan_a << { role: "sink",  name: "Khoang Chậu rửa (2 cánh)", w: w_snk, km: 2, ray: 1, pk: 0, he: 1 }
      else
        w_hob = (rem * 0.5).round(0)
        plan_a << { role: "hob",  name: "Khoang Bếp từ (NK 2T)", w: w_hob, km: 3, ray: 2, pk: 0, he: 1 }
        plan_a << { role: "sink", name: "Khoang Chậu rửa", w: (rem - w_hob).round(0), km: 2, ray: 1, pk: 0, he: 1 }
      end

      if w_mrb > 0
        plan_a << { role: "dishwasher", name: "Máy rửa bát âm tủ", w: w_mrb, km: 1, ray: 1, pk: 0, he: 1, loai_mod: 4, tb_kieu: 4 }
        mrb_placed = true
      end
      if w_frg > 0
        plan_a << { role: "fridge", name: "Tủ bao Tủ lạnh (SBS)", w: w_frg, km: 2, ray: 1, pk: 0, he: 3, loai_mod: 4, tb_kieu: 3, fridge_h: 1800.0 }
        fridge_placed = true
      end
    end

    # Neu goc L phai thi dao Tu lanh ve phia trai (gan dau ho) de khong chan canh goc phai
    if has_l_right && !has_l_left && plan_a.last && plan_a.last[:role] == "fridge"
      fr = plan_a.pop
      plan_a.unshift(fr)
    end

    cur = start_a
    plan_a.each_with_index do |m, idx|
      he = m[:he] || 1
      mods << {
        "id" => "m_a_b_#{idx + 1}", "wall" => "A", "he_tu" => he, "role" => m[:role],
        "name" => m[:name], "offset" => cur.round(1), "w" => m[:w].round(1),
        "d" => base_d, "h" => (he == 3 ? tall_h : base_h),
        "kieu_mo" => m[:km], "ray_loai" => m[:ray], "pk_loai" => m[:pk], "pk_custom_id" => "",
        "loai_mod" => m[:loai_mod] || 1, "tb_kieu" => m[:tb_kieu] || 0, "fridge_h" => m[:fridge_h] || 1800.0
      }
      # Sinh Tu treo & Tu kich tran tuong ung phia tren (ne cua so va tu dung!)
      if he == 1 && !window_overlaps.call("A", cur, cur + m[:w])
        w_km = (m[:role] == "sink") ? 10 : ((m[:role] == "hob") ? 2 : 9)
        w_pk = (m[:role] == "sink") ? 8 : 0
        w_name = case m[:role]
                 when "sink"       then "Tủ trên Giá bát (Blum HF)"
                 when "hob"        then "Tủ trên Hút mùi"
                 when "dishwasher" then "Tủ trên MRB (Blum HF)"
                 else                   "Tủ treo cánh lật Blum HF"
                 end
        mods << {
          "id" => "m_a_w_#{idx + 1}", "wall" => "A", "he_tu" => 2, "role" => (m[:role] == "hob" ? "hood" : "wall"),
          "name" => w_name, "offset" => cur.round(1), "w" => m[:w].round(1),
          "d" => wall_d, "h" => wall_h, "z_off" => (base_h + bs_h).round(1),
          "kieu_mo" => w_km, "ray_loai" => 1, "pk_loai" => w_pk, "pk_custom_id" => "", "loai_mod" => 1
        }
        if has_top
          mods << {
            "id" => "m_a_t_#{idx + 1}", "wall" => "A", "he_tu" => 2, "role" => "top",
            "name" => "Tủ kịch trần A#{idx + 1}", "offset" => cur.round(1), "w" => m[:w].round(1),
            "d" => top_d, "h" => top_h, "z_off" => (base_h + bs_h + wall_h).round(1),
            "kieu_mo" => 8, "ray_loai" => 1, "pk_loai" => 0, "pk_custom_id" => "", "loai_mod" => 1
          }
        end
      end
      cur += m[:w]
    end

    # ---- TUONG B (NHANH TRAI CHO L_left/U/L_island HOAC NHANH PHAI CHO L_right) ----
    if has_l_left || has_l_right
      b_start = (has_l_left && can_corner_l) ? corner_sz : ((layout == "L_right" && can_corner_r) ? corner_sz : [b0, base_d].max)
      b_span  = [b1 - b_start, 0.0].max
      if b_span >= 350.0
        plan_b = []
        rem_b  = b_span
        if hob_on_b
          w_hob_b = (rem_b >= 1100.0) ? 750.0 : rem_b.round(0)
          plan_b << { role: "hob", name: "Khoang Bếp từ (NK 2T)", w: w_hob_b, km: 3, ray: 2, pk: 0, he: 1 }
          rem_b -= w_hob_b
          if rem_b >= 850.0 && inc_frg && !fridge_placed
            plan_b << { role: "fridge", name: "Tủ bao Tủ lạnh (SBS)", w: 850.0, km: 2, ray: 1, pk: 0, he: 3, loai_mod: 4, tb_kieu: 3, fridge_h: 1800.0 }
            fridge_placed = true
            rem_b -= 850.0
          end
          if rem_b >= 300.0
            plan_b << { role: "spice", name: "Giá gia vị / Dao thớt B", w: rem_b.round(0), km: 7, ray: 2, pk: 3, he: 1 }
          elsif rem_b > 5.0
            plan_b[0][:w] += rem_b.round(0)
          end
        else
          if inc_frg && !fridge_placed && rem_b >= 1350.0
            w_pots = (rem_b - 850.0).round(0)
            plan_b << { role: "pots",   name: "Giá xoong nồi B1 (2 tầng)", w: w_pots, km: 7, ray: 2, pk: 1, he: 1 }
            plan_b << { role: "fridge", name: "Tủ bao Tủ lạnh (SBS)", w: 850.0, km: 2, ray: 1, pk: 0, he: 3, loai_mod: 4, tb_kieu: 3, fridge_h: 1800.0 }
            fridge_placed = true
          elsif inc_mrb && !mrb_placed && rem_b >= 1000.0
            w_pots = (rem_b - 600.0).round(0)
            plan_b << { role: "dishwasher", name: "Máy rửa bát âm tủ", w: 600.0, km: 1, ray: 1, pk: 0, he: 1, loai_mod: 4, tb_kieu: 4 }
            plan_b << { role: "pots",       name: "Giá xoong nồi B2 (2 tầng)", w: w_pots, km: 7, ray: 2, pk: 1, he: 1 }
            mrb_placed = true
          else
            cnt_b   = [(rem_b / 700.0).round, 1].max
            wb_each = (rem_b / cnt_b.to_f).round(0)
            used_b  = 0.0
            cnt_b.times do |bi|
              w_cur = (bi == cnt_b - 1) ? (rem_b - used_b).round(0) : wb_each
              next if w_cur < 250.0
              plan_b << {
                role: (bi == 0 ? "pots" : "base"),
                name: (bi == 0 ? "Giá xoong nồi B1 (2 tầng)" : "Tủ dưới B#{bi + 1}"),
                w: w_cur, km: (bi == 0 ? 7 : 2), ray: 2, pk: (bi == 0 ? 1 : 0), he: 1
              }
              used_b += w_cur
            end
          end
        end

        cb = b_start
        plan_b.each_with_index do |mb, bi|
          he_b = mb[:he] || 1
          mods << {
            "id" => "m_b_b_#{bi + 1}", "wall" => "B", "he_tu" => he_b, "role" => mb[:role],
            "name" => mb[:name], "offset" => cb.round(1), "w" => mb[:w].round(1),
            "d" => base_d, "h" => (he_b == 3 ? tall_h : base_h),
            "kieu_mo" => mb[:km], "ray_loai" => mb[:ray], "pk_loai" => mb[:pk], "pk_custom_id" => "",
            "loai_mod" => mb[:loai_mod] || 1, "tb_kieu" => mb[:tb_kieu] || 0, "fridge_h" => mb[:fridge_h] || 1800.0
          }
          if he_b == 1 && !window_overlaps.call("B", cb, cb + mb[:w])
            mods << {
              "id" => "m_b_w_#{bi + 1}", "wall" => "B", "he_tu" => 2, "role" => (mb[:role] == "hob" ? "hood" : "wall"),
              "name" => (mb[:role] == "hob" ? "Tủ trên Hút mùi B" : "Tủ treo B#{bi + 1}"),
              "offset" => cb.round(1), "w" => mb[:w].round(1),
              "d" => wall_d, "h" => wall_h, "z_off" => (base_h + bs_h).round(1),
              "kieu_mo" => 2, "ray_loai" => 1, "pk_loai" => 0, "pk_custom_id" => "", "loai_mod" => 1
            }
            if has_top
              mods << {
                "id" => "m_b_t_#{bi + 1}", "wall" => "B", "he_tu" => 2, "role" => "top",
                "name" => "Tủ kịch trần B#{bi + 1}", "offset" => cb.round(1), "w" => mb[:w].round(1),
                "d" => top_d, "h" => top_h, "z_off" => (base_h + bs_h + wall_h).round(1),
                "kieu_mo" => 8, "ray_loai" => 1, "pk_loai" => 0, "pk_custom_id" => "", "loai_mod" => 1
              }
            end
          end
          cb += mb[:w]
        end
      end
    end

    # ---- TUONG C (NHANH PHAI CHO CHU U) ----
    if layout == "U"
      c_start = can_corner_r ? corner_sz : [c0, base_d].max
      c_span  = [c1 - c_start, 0.0].max
      if c_span >= 350.0
        cc = c_start
        rem_c = c_span
        ci = 0
        if inc_frg && !fridge_placed && rem_c >= 850.0
          w_pre = rem_c - 850.0
          if w_pre >= 350.0
            ci += 1
            mods << {
              "id" => "m_c_b_#{ci}", "wall" => "C", "he_tu" => 1, "role" => "base",
              "name" => "Tủ dưới C#{ci}", "offset" => cc.round(1), "w" => w_pre.round(0),
              "d" => base_d, "h" => base_h, "kieu_mo" => 12, "ray_loai" => 3, "pk_loai" => 0, "pk_custom_id" => "", "loai_mod" => 1
            }
            cc += w_pre.round(0)
            rem_c = 850.0
          end
          ci += 1
          mods << {
            "id" => "m_c_b_#{ci}", "wall" => "C", "he_tu" => 3, "role" => "fridge",
            "name" => "Tủ bao Tủ lạnh (SBS)", "offset" => cc.round(1), "w" => rem_c.round(0),
            "d" => base_d, "h" => tall_h, "kieu_mo" => 2, "ray_loai" => 1, "pk_loai" => 0, "pk_custom_id" => "",
            "loai_mod" => 4, "tb_kieu" => 3, "fridge_h" => 1800.0
          }
          fridge_placed = true
        else
          cnt_c   = [(rem_c / 700.0).round, 1].max
          wc_each = (rem_c / cnt_c.to_f).round(0)
          cnt_c.times do |idx_c|
            w_cur = (idx_c == cnt_c - 1) ? (c1 - cc).round(0) : wc_each
            next if w_cur < 250.0
            mods << {
              "id" => "m_c_b_#{idx_c + 1}", "wall" => "C", "he_tu" => 1, "role" => "base",
              "name" => "Tủ dưới C#{idx_c + 1}", "offset" => cc.round(1), "w" => w_cur, "d" => base_d, "h" => base_h,
              "kieu_mo" => 12, "ray_loai" => 3, "pk_loai" => 0, "pk_custom_id" => "", "loai_mod" => 1
            }
            cc += w_cur
          end
        end
      end
    end

    # ---- BAN DAO (I_island / L_island) ----
    if %w[I_island L_island].include?(layout)
      iw = [cfg["island_w"].to_f, 1000.0].max
      id = [cfg["island_d"].to_f, 600.0].max
      cnt_i = [(iw / 750.0).round, 2].max
      wi_e  = (iw / cnt_i.to_f).round(0)
      ci_off = 0.0
      cnt_i.times do |ii|
        w_cur = (ii == cnt_i - 1) ? (iw - ci_off).round(0) : wi_e
        mods << {
          "id" => "m_isl_#{ii + 1}", "wall" => "ISLAND", "he_tu" => 1, "role" => "island",
          "name" => "Bàn đảo ##{ii + 1} (Ray hộp)", "offset" => ci_off.round(1), "w" => w_cur,
          "d" => [id - 200.0, 500.0].max, "h" => base_h,
          "kieu_mo" => (ii == 0 ? 3 : 2), "ray_loai" => 3, "pk_loai" => 0, "pk_custom_id" => "", "loai_mod" => 1
        }
        ci_off += w_cur
      end
    end

    mods
  end

  # ---------------- 2. LUU / DOC CAU HINH MAT BANG TRONG MODEL SKETCHUP ----------------
  def save_plan_config_to_model(plan_cfg)
    return unless defined?(Sketchup) && Sketchup.active_model
    Sketchup.active_model.set_attribute(DICT_PLAN, "plan_json", JSON.generate(plan_cfg))
  rescue
  end

  def load_plan_config_from_model
    if defined?(Sketchup) && Sketchup.active_model
      raw = Sketchup.active_model.get_attribute(DICT_PLAN, "plan_json", "").to_s
      if !raw.empty?
        parsed = JSON.parse(raw) rescue nil
        return default_plan_config.merge(parsed) if parsed.is_a?(Hash)
      end
    end
    default_plan_config
  end

  # ---------------- 3. RENDER SVG MAT BANG KIEN TRUC (HATCH + CUA + TU BEP) ----------------
  def svg_arch_hatch_defs(prefix = "pb")
    <<~DEFS
      <defs>
        <pattern id="#{prefix}_h_brick" width="10" height="10" patternTransform="rotate(45)" patternUnits="userSpaceOnUse">
          <rect width="10" height="10" fill="#f1f5f9"/>
          <line x1="0" y1="0" x2="0" y2="10" stroke="#334155" stroke-width="0.9"/>
          <line x1="3" y1="0" x2="3" y2="10" stroke="#64748b" stroke-width="0.5"/>
        </pattern>
        <pattern id="#{prefix}_h_concrete" width="14" height="14" patternUnits="userSpaceOnUse">
          <rect width="14" height="14" fill="#cbd5e1"/>
          <polygon points="2,10 6,3 10,10" fill="none" stroke="#334155" stroke-width="0.7"/>
          <circle cx="11" cy="4" r="0.8" fill="#334155"/>
          <circle cx="3" cy="3" r="0.7" fill="#334155"/>
          <circle cx="12" cy="12" r="0.8" fill="#475569"/>
        </pattern>
        <pattern id="#{prefix}_h_drywall" width="10" height="10" patternUnits="userSpaceOnUse">
          <rect width="10" height="10" fill="#f8fafc"/>
          <line x1="0" y1="0" x2="10" y2="10" stroke="#94a3b8" stroke-width="0.55"/>
          <line x1="10" y1="0" x2="0" y2="10" stroke="#94a3b8" stroke-width="0.55"/>
        </pattern>
        <pattern id="#{prefix}_h_glass" width="8" height="8" patternTransform="rotate(45)" patternUnits="userSpaceOnUse">
          <rect width="8" height="8" fill="#e0f2fe"/>
          <line x1="0" y1="0" x2="0" y2="8" stroke="#0284c7" stroke-width="0.7" stroke-dasharray="2 2"/>
        </pattern>
        <pattern id="#{prefix}_f_tile600" width="24" height="24" patternUnits="userSpaceOnUse">
          <rect width="24" height="24" fill="#ffffff"/>
          <path d="M 24 0 L 0 0 0 24" fill="none" stroke="#e2e8f0" stroke-width="0.7"/>
        </pattern>
        <pattern id="#{prefix}_f_wood" width="36" height="10" patternUnits="userSpaceOnUse">
          <rect width="36" height="10" fill="#fef9f2"/>
          <line x1="0" y1="10" x2="36" y2="10" stroke="#e7d6be" stroke-width="0.7"/>
          <line x1="18" y1="0" x2="18" y2="10" stroke="#e7d6be" stroke-width="0.5"/>
        </pattern>
        <pattern id="#{prefix}_f_chevron" width="16" height="16" patternUnits="userSpaceOnUse">
          <rect width="16" height="16" fill="#fef9f2"/>
          <polyline points="0,8 8,0 16,8" fill="none" stroke="#e2ccb0" stroke-width="0.7"/>
          <polyline points="0,16 8,8 16,16" fill="none" stroke="#e2ccb0" stroke-width="0.7"/>
        </pattern>
        <pattern id="#{prefix}_f_terrazzo" width="18" height="18" patternUnits="userSpaceOnUse">
          <rect width="18" height="18" fill="#f8fafc"/>
          <circle cx="4" cy="5" r="0.9" fill="#cbd5e1"/>
          <circle cx="13" cy="11" r="1.1" fill="#cbd5e1"/>
          <circle cx="8" cy="15" r="0.7" fill="#94a3b8"/>
        </pattern>
      </defs>
    DEFS
  end

  def render_plan_builder_plan_svg(plan_cfg, width = 760.0, height = 520.0)
    cfg = default_plan_config.merge(plan_cfg || {})
    layout  = cfg["layout"].to_s
    wa      = [cfg["wall_a"].to_f, 1200.0].max
    wb      = [cfg["wall_b"].to_f, 1200.0].max
    wc      = [cfg["wall_c"].to_f, 1200.0].max
    wt      = [cfg["wall_t"].to_f, 80.0].max
    base_d  = [cfg["base_d"].to_f, 500.0].max
    has_l   = %w[L_left U L_island].include?(layout)
    has_r   = %w[L_right U].include?(layout)
    has_isl = %w[I_island L_island].include?(layout)
    isl_gap = [cfg["island_gap"].to_f, 900.0].max
    isl_d   = [cfg["island_d"].to_f, 600.0].max
    isl_w   = [cfg["island_w"].to_f, 1000.0].max

    room_d = [has_l ? wb : 1800.0, has_r ? (layout == "U" ? wc : wb) : 1800.0, has_isl ? (base_d + isl_gap + isl_d + 400.0) : 1800.0].max
    tot_w  = wa + 2.0 * wt
    tot_d  = room_d + wt

    pad_l = 66.0; pad_r = 66.0; pad_t = 68.0; pad_b = 54.0
    sc = [(width - pad_l - pad_r) / tot_w, (height - pad_t - pad_b) / tot_d].min
    ox = pad_l + ((width - pad_l - pad_r) - tot_w * sc) * 0.5 + wt * sc
    oy = pad_t + ((height - pad_t - pad_b) - tot_d * sc) * 0.5 + wt * sc

    px = ->(x_mm) { ox + x_mm * sc }
    py = ->(d_mm) { oy + d_mm * sc } # d_mm = 0 tai mat trong Tuong A, tang xuong duoi (+Y man hinh)

    wh = ARCH_WALL_HATCHES[cfg["wall_hatch"].to_s]  || ARCH_WALL_HATCHES["brick"]
    fh = ARCH_FLOOR_HATCHES[cfg["floor_hatch"].to_s] || ARCH_FLOOR_HATCHES["tile_600"]

    out = []
    out << %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 #{width.to_i} #{height.to_i}" class="plan-svg">)
    out << svg_arch_hatch_defs("pb")
    out << %(<rect width="#{width.to_i}" height="#{height.to_i}" fill="#ffffff"/>)

    # Tieu de & Chu thich vat lieu Hatch
    out << %(<text x="16" y="22" font-size="12.5" font-weight="800" fill="#0f172a">MẶT BẰNG KIẾN TRÚC &amp; BỐ TRÍ TỦ BẾP (#{xml_esc(layout)})</text>)
    out << %(<text x="16" y="36" font-size="8.2" fill="#475569">Tường: #{xml_esc(wh[:label])} • Sàn: #{xml_esc(fh[:label])}</text>)

    # 1. San phong voi Hatch vat lieu san
    out << %(<rect x="#{format('%.1f', px.call(0))}" y="#{format('%.1f', py.call(0))}" width="#{format('%.1f', wa * sc)}" height="#{format('%.1f', room_d * sc)}" fill="url(#pb_#{fh[:hatch_id]})" stroke="#cbd5e1" stroke-width="0.8"/>)

    # 2. Tuong A (tren), Tuong B (trai/phai), Tuong C (phai neu chu U) voi Hatch vat lieu tuong
    out << %(<rect x="#{format('%.1f', px.call(-wt))}" y="#{format('%.1f', py.call(-wt))}" width="#{format('%.1f', (wa + 2 * wt) * sc)}" height="#{format('%.1f', wt * sc)}" fill="url(#pb_#{wh[:hatch_id]})" stroke="#0f172a" stroke-width="1.6"/>)
    if has_l
      out << %(<rect x="#{format('%.1f', px.call(-wt))}" y="#{format('%.1f', py.call(0))}" width="#{format('%.1f', wt * sc)}" height="#{format('%.1f', wb * sc)}" fill="url(#pb_#{wh[:hatch_id]})" stroke="#0f172a" stroke-width="1.6"/>)
    end
    if has_r
      len_r = (layout == "U") ? wc : wb
      out << %(<rect x="#{format('%.1f', px.call(wa))}" y="#{format('%.1f', py.call(0))}" width="#{format('%.1f', wt * sc)}" height="#{format('%.1f', len_r * sc)}" fill="url(#pb_#{wh[:hatch_id]})" stroke="#0f172a" stroke-width="1.6"/>)
    end

    # 3. Ve cac loai Cua di, Cua so, Cot & M&E tren Tuong (dung ky hieu kien truc TCVN!)
    (cfg["openings"] || []).each do |op|
      w_id = op["wall"].to_s.upcase
      otype = op["type"].to_s
      off = op["offset"].to_f
      ow  = [op["w"].to_f, 80.0].max
      odep = [op["depth"].to_f, wt].max
      sw_in = (op["swing_in"] != false)
      hinge = op["hinge"].to_s

      # Tinh he toa do thanh cua tren man hinh (bat dau x0,y0, huong doc ux,uy, phap tuyen vao phong nx,ny)
      if w_id == "A"
        sx0, sy0 = px.call(off), py.call(0.0)
        ux, uy = 1.0, 0.0; nx, ny = 0.0, 1.0
        wx_box, wy_box, ww_box, wh_box = px.call(off), py.call(-wt), ow * sc, wt * sc
      elsif w_id == "B" && has_l
        sx0, sy0 = px.call(0.0), py.call(off)
        ux, uy = 0.0, 1.0; nx, ny = 1.0, 0.0
        wx_box, wy_box, ww_box, wh_box = px.call(-wt), py.call(off), wt * sc, ow * sc
      elsif (w_id == "B" && has_r) || (w_id == "C" && layout == "U")
        sx0, sy0 = px.call(wa), py.call(off)
        ux, uy = 0.0, 1.0; nx, ny = -1.0, 0.0
        wx_box, wy_box, ww_box, wh_box = px.call(wa), py.call(off), wt * sc, ow * sc
      else
        next
      end

      w_px = ow * sc
      case otype
      when "column_box"
        # Cot be tong / Hop ky thuat loi vao trong phong + Hatch be tong + Dau X
        cx0 = (w_id == "A") ? px.call(off) : (nx > 0 ? px.call(0.0) : px.call(wa - odep))
        cy0 = (w_id == "A") ? py.call(0.0) : py.call(off)
        cw_p = (w_id == "A") ? (ow * sc) : (odep * sc)
        ch_p = (w_id == "A") ? (odep * sc) : (ow * sc)
        out << %(<rect x="#{format('%.1f', cx0)}" y="#{format('%.1f', cy0)}" width="#{format('%.1f', cw_p)}" height="#{format('%.1f', ch_p)}" fill="url(#pb_h_concrete)" stroke="#0f172a" stroke-width="1.5"/>)
        out << %(<line x1="#{format('%.1f', cx0)}" y1="#{format('%.1f', cy0)}" x2="#{format('%.1f', cx0 + cw_p)}" y2="#{format('%.1f', cy0 + ch_p)}" stroke="#0f172a" stroke-width="0.9"/>)
        out << %(<line x1="#{format('%.1f', cx0 + cw_p)}" y1="#{format('%.1f', cy0)}" x2="#{format('%.1f', cx0)}" y2="#{format('%.1f', cy0 + ch_p)}" stroke="#0f172a" stroke-width="0.9"/>)
        out << %(<text x="#{format('%.1f', cx0 + cw_p * 0.5)}" y="#{format('%.1f', cy0 + ch_p + 10)}" text-anchor="middle" font-size="6.8" font-weight="700" fill="#dc2626">#{xml_esc(op['label'] || 'Cột/HKT')}</text>)
      when "door_single", "door_double"
        # Xoa mat tuong tai lo cua
        out << %(<rect x="#{format('%.1f', wx_box)}" y="#{format('%.1f', wy_box)}" width="#{format('%.1f', ww_box)}" height="#{format('%.1f', wh_box)}" fill="#ffffff" stroke="none"/>)
        dir = sw_in ? 1.0 : -1.0
        if otype == "door_single"
          hx, hy = (hinge == "right") ? [sx0 + ux * w_px, sy0 + uy * w_px] : [sx0, sy0]
          lx, ly = hx + nx * dir * w_px, hy + ny * dir * w_px
          ex, ey = (hinge == "right") ? [sx0, sy0] : [sx0 + ux * w_px, sy0 + uy * w_px]
          out << %(<line x1="#{format('%.1f', hx)}" y1="#{format('%.1f', hy)}" x2="#{format('%.1f', lx)}" y2="#{format('%.1f', ly)}" stroke="#b45309" stroke-width="2.2"/>)
          sweep = ((hinge == "right") ^ !sw_in) ? (w_id == "A" ? 0 : 1) : (w_id == "A" ? 1 : 0)
          out << %(<path d="M #{format('%.1f', lx)} #{format('%.1f', ly)} A #{format('%.1f', w_px)} #{format('%.1f', w_px)} 0 0 #{sweep} #{format('%.1f', ex)} #{format('%.1f', ey)}" fill="none" stroke="#b45309" stroke-width="0.9" stroke-dasharray="4 3"/>)
        else
          hw = w_px * 0.5
          mx, my = sx0 + ux * hw, sy0 + uy * hw
          [[sx0, sy0, 0], [sx0 + ux * w_px, sy0 + uy * w_px, 1]].each do |hx, hy, side_i|
            lx, ly = hx + nx * dir * hw, hy + ny * dir * hw
            out << %(<line x1="#{format('%.1f', hx)}" y1="#{format('%.1f', hy)}" x2="#{format('%.1f', lx)}" y2="#{format('%.1f', ly)}" stroke="#b45309" stroke-width="2.0"/>)
            out << %(<path d="M #{format('%.1f', lx)} #{format('%.1f', ly)} Q #{format('%.1f', (lx + mx) * 0.5 + nx * dir * hw * 0.25)} #{format('%.1f', (ly + my) * 0.5 + ny * dir * hw * 0.25)} #{format('%.1f', mx)} #{format('%.1f', my)}" fill="none" stroke="#b45309" stroke-width="0.9" stroke-dasharray="4 3"/>)
          end
        end
      when "door_sliding", "door_pocket"
        out << %(<rect x="#{format('%.1f', wx_box)}" y="#{format('%.1f', wy_box)}" width="#{format('%.1f', ww_box)}" height="#{format('%.1f', wh_box)}" fill="#ffffff" stroke="#334155" stroke-width="0.8"/>)
        cx_m = wx_box + ww_box * 0.5; cy_m = wy_box + wh_box * 0.5
        if w_id == "A"
          out << %(<line x1="#{format('%.1f', wx_box + 2)}" y1="#{format('%.1f', cy_m - 2)}" x2="#{format('%.1f', cx_m + 6)}" y2="#{format('%.1f', cy_m - 2)}" stroke="#0284c7" stroke-width="2.0"/>)
          out << %(<line x1="#{format('%.1f', cx_m - 6)}" y1="#{format('%.1f', cy_m + 2)}" x2="#{format('%.1f', wx_box + ww_box - 2)}" y2="#{format('%.1f', cy_m + 2)}" stroke="#0284c7" stroke-width="2.0"/>)
        else
          out << %(<line x1="#{format('%.1f', cx_m - 2)}" y1="#{format('%.1f', wy_box + 2)}" x2="#{format('%.1f', cx_m - 2)}" y2="#{format('%.1f', cy_m + 6)}" stroke="#0284c7" stroke-width="2.0"/>)
          out << %(<line x1="#{format('%.1f', cx_m + 2)}" y1="#{format('%.1f', cy_m - 6)}" x2="#{format('%.1f', cx_m + 2)}" y2="#{format('%.1f', wy_box + wh_box - 2)}" stroke="#0284c7" stroke-width="2.0"/>)
        end
      when "door_folding"
        out << %(<rect x="#{format('%.1f', wx_box)}" y="#{format('%.1f', wy_box)}" width="#{format('%.1f', ww_box)}" height="#{format('%.1f', wh_box)}" fill="#ffffff" stroke="none"/>)
        pts = (0..4).map do |k|
          fx = sx0 + ux * (w_px * k / 4.0) + nx * (k.odd? ? 10.0 : 0.0)
          fy = sy0 + uy * (w_px * k / 4.0) + ny * (k.odd? ? 10.0 : 0.0)
          "#{format('%.1f', fx)},#{format('%.1f', fy)}"
        end
        out << %(<polyline points="#{pts.join(' ')}" fill="none" stroke="#b45309" stroke-width="1.8"/>)
      when "window_casement", "window_sliding"
        # Ky hieu cua so chuan: khung trang + 3 duong kinh xanh song song
        out << %(<rect x="#{format('%.1f', wx_box)}" y="#{format('%.1f', wy_box)}" width="#{format('%.1f', ww_box)}" height="#{format('%.1f', wh_box)}" fill="#e0f2fe" stroke="#0284c7" stroke-width="1.2"/>)
        if w_id == "A"
          out << %(<line x1="#{format('%.1f', wx_box)}" y1="#{format('%.1f', wy_box + wh_box * 0.5)}" x2="#{format('%.1f', wx_box + ww_box)}" y2="#{format('%.1f', wy_box + wh_box * 0.5)}" stroke="#0369a1" stroke-width="1.4"/>)
        else
          out << %(<line x1="#{format('%.1f', wx_box + ww_box * 0.5)}" y1="#{format('%.1f', wy_box)}" x2="#{format('%.1f', wx_box + ww_box * 0.5)}" y2="#{format('%.1f', wy_box + wh_box)}" stroke="#0369a1" stroke-width="1.4"/>)
        end
        out << %(<text x="#{format('%.1f', wx_box + ww_box * 0.5)}" y="#{format('%.1f', wy_box - 4)}" text-anchor="middle" font-size="6.8" font-weight="700" fill="#0369a1">#{xml_esc(op['label'] || 'Cửa sổ')} (#{fmt_mm(ow)})</text>)
      when "arch_opening"
        out << %(<rect x="#{format('%.1f', wx_box)}" y="#{format('%.1f', wy_box)}" width="#{format('%.1f', ww_box)}" height="#{format('%.1f', wh_box)}" fill="#ffffff" stroke="#64748b" stroke-width="0.9" stroke-dasharray="4 3"/>)
      when "me_water", "me_power", "me_hood"
        mx = sx0 + nx * 10.0; my = sy0 + ny * 10.0
        col_me = (otype == "me_water") ? "#2563eb" : (otype == "me_power" ? "#dc2626" : "#0f766e")
        tag_me = (otype == "me_water") ? "W" : (otype == "me_power" ? "⚡" : "H")
        out << %(<circle cx="#{format('%.1f', mx)}" cy="#{format('%.1f', my)}" r="6" fill="#ffffff" stroke="#{col_me}" stroke-width="1.4"/>)
        out << %(<text x="#{format('%.1f', mx)}" y="#{format('%.1f', my + 2.5)}" text-anchor="middle" font-size="7" font-weight="800" fill="#{col_me}">#{tag_me}</text>)
      end
    end

    # 4. Ve cac Khoang tu bep tren Mat bang (chi ve khi auto_build_cabinets != false!)
    auto_cabs = (cfg["auto_build_cabinets"] != false)
    mods = auto_cabs && cfg["modules"].is_a?(Array) ? cfg["modules"] : []
    base_mods_a = []
    mods.each do |m|
      w_id = m["wall"].to_s.upcase
      he   = m["he_tu"].to_i
      off  = m["offset"].to_f
      mw   = [m["w"].to_f, 150.0].max
      md   = [m["d"].to_f, 250.0].max
      role = m["role"].to_s
      next if role == "top"

      # Ve hinh chu L that cho Tu Goc L tren Mat bang!
      if role == "corner_l" || role == "corner_l_wall" || m["loai_mod"].to_i == 2 || m["loai_mod"].to_i == 3
        gh = (m["goc_huong"].to_i == 2) ? 2 : 1
        sx = [m["goc_sau_x"].to_f, (he == 2 ? [cfg["wall_d"].to_f, 300.0].max : base_d)].max
        sy = [m["goc_sau_y"].to_f, (he == 2 ? [cfg["wall_d"].to_f, 300.0].max : base_d)].max
        pts_mm = if gh == 1
                   [[off, 0.0], [off + mw, 0.0], [off + mw, sy], [off + sx, sy], [off + sx, md], [off, md]]
                 else
                   [[off, 0.0], [off + mw, 0.0], [off + mw, md], [off + mw - sx, md], [off + mw - sx, sy], [off, sy]]
                 end
        poly_str = pts_mm.map { |x0, y0| "#{format('%.1f', px.call(x0))},#{format('%.1f', py.call(y0))}" }.join(" ")
        if he == 2
          out << %(<polygon points="#{poly_str}" fill="none" stroke="#2563eb" stroke-width="1.0" stroke-dasharray="4 3"/>)
        else
          out << %(<polygon points="#{poly_str}" fill="#ecfdf5" stroke="#0f172a" stroke-width="1.2"/>)
          lx_c = (gh == 1) ? px.call(off + sx * 0.5) : px.call(off + mw - sx * 0.5)
          out << %(<text x="#{format('%.1f', lx_c)}" y="#{format('%.1f', py.call(sy * 0.55))}" text-anchor="middle" font-size="6.5" font-weight="800" fill="#0f172a">GÓC L</text>)
          base_mods_a << [px.call(off), px.call(off + mw), fmt_mm(mw)]
        end
        next
      end

      if w_id == "A"
        rx, ry, rw_p, rh_p = px.call(off), py.call(0.0), mw * sc, md * sc
        base_mods_a << [rx, rx + rw_p, fmt_mm(mw)] if he != 2
      elsif w_id == "B" && has_l
        rx, ry, rw_p, rh_p = px.call(0.0), py.call(off), md * sc, mw * sc
      elsif (w_id == "B" && has_r) || (w_id == "C" && layout == "U")
        rx, ry, rw_p, rh_p = px.call(wa - md), py.call(off), md * sc, mw * sc
      elsif w_id == "ISLAND" && has_isl
        isl_x0 = (wa - isl_w) * 0.5
        isl_y0 = base_d + isl_gap
        rx, ry, rw_p, rh_p = px.call(isl_x0 + off), py.call(isl_y0), mw * sc, md * sc
      else
        next
      end

      if he == 2
        # Tu treo ve bang net dut xanh lam chong len tren mat bang
        out << %(<rect x="#{format('%.1f', rx)}" y="#{format('%.1f', ry)}" width="#{format('%.1f', rw_p)}" height="#{format('%.1f', rh_p)}" fill="none" stroke="#2563eb" stroke-width="1.0" stroke-dasharray="4 3"/>)
      else
        fill_c = case role
                 when "fridge"     then "#dbeafe"
                 when "dishwasher" then "#eef2ff"
                 else (he == 3 ? "#e2e8f0" : "#ecfdf5")
                 end
        out << %(<rect x="#{format('%.1f', rx)}" y="#{format('%.1f', ry)}" width="#{format('%.1f', rw_p)}" height="#{format('%.1f', rh_p)}" fill="#{fill_c}" stroke="#0f172a" stroke-width="1.2"/>)
        # Bieu tuong Chau rua / Bep tu / May rua bat / Tu lanh tren Mat bang
        if role == "sink"
          out << %(<rect x="#{format('%.1f', rx + rw_p * 0.14)}" y="#{format('%.1f', ry + rh_p * 0.16)}" width="#{format('%.1f', rw_p * 0.72)}" height="#{format('%.1f', rh_p * 0.66)}" rx="4" fill="#ffffff" stroke="#0284c7" stroke-width="1.1"/>)
          out << %(<circle cx="#{format('%.1f', rx + rw_p * 0.5)}" cy="#{format('%.1f', ry + rh_p * 0.45)}" r="3.2" fill="none" stroke="#0284c7" stroke-width="1.0"/>)
        elsif role == "hob"
          out << %(<rect x="#{format('%.1f', rx + rw_p * 0.14)}" y="#{format('%.1f', ry + rh_p * 0.18)}" width="#{format('%.1f', rw_p * 0.72)}" height="#{format('%.1f', rh_p * 0.62)}" rx="3" fill="#0f172a" fill-opacity="0.10" stroke="#0f172a" stroke-width="1.1"/>)
          r_burn = [[rw_p, rh_p].min * 0.16, 10.0].min
          if rw_p >= rh_p
            out << %(<circle cx="#{format('%.1f', rx + rw_p * 0.34)}" cy="#{format('%.1f', ry + rh_p * 0.49)}" r="#{format('%.1f', r_burn)}" fill="none" stroke="#dc2626" stroke-width="1.1"/>)
            out << %(<circle cx="#{format('%.1f', rx + rw_p * 0.66)}" cy="#{format('%.1f', ry + rh_p * 0.49)}" r="#{format('%.1f', r_burn)}" fill="none" stroke="#dc2626" stroke-width="1.1"/>)
          else
            out << %(<circle cx="#{format('%.1f', rx + rw_p * 0.49)}" cy="#{format('%.1f', ry + rh_p * 0.34)}" r="#{format('%.1f', r_burn)}" fill="none" stroke="#dc2626" stroke-width="1.1"/>)
            out << %(<circle cx="#{format('%.1f', rx + rw_p * 0.49)}" cy="#{format('%.1f', ry + rh_p * 0.66)}" r="#{format('%.1f', r_burn)}" fill="none" stroke="#dc2626" stroke-width="1.1"/>)
          end
        elsif role == "dishwasher"
          out << %(<rect x="#{format('%.1f', rx + 3)}" y="#{format('%.1f', ry + 3)}" width="#{format('%.1f', [rw_p - 6, 4].max)}" height="#{format('%.1f', [rh_p - 6, 4].max)}" fill="none" stroke="#4f46e5" stroke-width="0.9" stroke-dasharray="3 2"/>)
          out << %(<text x="#{format('%.1f', rx + rw_p * 0.5)}" y="#{format('%.1f', ry + rh_p * 0.44)}" text-anchor="middle" font-size="6.8" font-weight="800" fill="#3730a3">MRB</text>)
          out << %(<text x="#{format('%.1f', rx + rw_p * 0.5)}" y="#{format('%.1f', ry + rh_p * 0.64)}" text-anchor="middle" font-size="5.8" font-weight="700" fill="#4f46e5">#{fmt_mm(mw)}</text>)
          next
        elsif role == "fridge"
          out << %(<rect x="#{format('%.1f', rx + 2.5)}" y="#{format('%.1f', ry + 2.5)}" width="#{format('%.1f', [rw_p - 5, 4].max)}" height="#{format('%.1f', [rh_p - 5, 4].max)}" fill="#bfdbfe" fill-opacity="0.45" stroke="#1d4ed8" stroke-width="1.0"/>)
          if w_id == "A" || w_id == "ISLAND"
            out << %(<line x1="#{format('%.1f', rx + rw_p * 0.5)}" y1="#{format('%.1f', ry + rh_p - 6)}" x2="#{format('%.1f', rx + rw_p * 0.5)}" y2="#{format('%.1f', ry + rh_p)}" stroke="#1e3a8a" stroke-width="1.2"/>)
          else
            out << %(<line x1="#{format('%.1f', rx)}" y1="#{format('%.1f', ry + rh_p * 0.5)}" x2="#{format('%.1f', rx + rw_p)}" y2="#{format('%.1f', ry + rh_p * 0.5)}" stroke="#1e3a8a" stroke-width="0.9" stroke-dasharray="3 2"/>)
          end
          out << %(<text x="#{format('%.1f', rx + rw_p * 0.5)}" y="#{format('%.1f', ry + rh_p * 0.46)}" text-anchor="middle" font-size="6.8" font-weight="800" fill="#1e3a8a">TỦ LẠNH</text>)
          out << %(<text x="#{format('%.1f', rx + rw_p * 0.5)}" y="#{format('%.1f', ry + rh_p * 0.65)}" text-anchor="middle" font-size="5.8" font-weight="700" fill="#1d4ed8">#{fmt_mm(mw)}</text>)
          next
        end
        lbl = m["name"].to_s[0, 12]
        out << %(<text x="#{format('%.1f', rx + rw_p * 0.5)}" y="#{format('%.1f', ry + rh_p * 0.54)}" text-anchor="middle" font-size="6.8" font-weight="700" fill="#0f172a">#{xml_esc(lbl)}</text>)
      end
    end

    # 5. Duong kich thuoc tong & chuoi khoang tren Tuong A
    out << svg_dim_ext_h(px.call(0.0), px.call(wa), py.call(-wt) - 24.0, py.call(-wt), "TƯỜNG A = #{fmt_mm(wa)}", "#0f172a", 8.8, 4.0)
    if base_mods_a.any?
      base_mods_a.sort_by! { |seg| seg[0] }
      out << svg_dim_chain_h(base_mods_a, py.call(base_d) + 18.0, py.call(base_d), "#0f172a", 7.6, 3.2)
    end
    if has_l
      out << svg_dim_ext_v(px.call(-wt) - 22.0, py.call(0.0), py.call(wb), px.call(-wt), "TƯỜNG B = #{fmt_mm(wb)}", "#0f172a", 8.4, 3.8)
    end
    if has_r
      len_r = (layout == "U") ? wc : wb
      lbl_r = (layout == "U") ? "TƯỜNG C = #{fmt_mm(len_r)}" : "TƯỜNG B = #{fmt_mm(len_r)}"
      out << svg_dim_ext_v(px.call(wa + wt) + 22.0, py.call(0.0), py.call(len_r), px.call(wa + wt), lbl_r, "#0f172a", 8.4, 3.8)
    end

    # Chu thich ky hieu o chan trang
    foot_note = auto_cabs ?
      "■ Nét liền: Tủ dưới / MRB / Tủ lạnh • --- Nét đứt xanh: Tủ treo • ◯W: Nước • ⚡: Điện • ◯H: Hút mùi" :
      "ℹ CHẾ ĐỘ CHỈ DỰNG MẶT BẰNG KIẾN TRÚC (Chưa dựng tủ bếp) • ◯W: Nước • ⚡: Điện • ◯H: Hút mùi"
    out << %(<text x="16" y="#{height.to_i - 10}" font-size="7.5" fill="#475569">#{foot_note}</text>)
    out << "</svg>"
    out.join("\n")
  end

  # ---------------- 4. RENDER SVG MAT DUNG HE TU BEP (CO CUA SO + NET DUT MO CANH + MRB + TU LANH) ----------------
  def render_plan_builder_elev_svg(plan_cfg, wall_id = "A", width = 760.0, height = 520.0)
    cfg = default_plan_config.merge(plan_cfg || {})
    wid = wall_id.to_s.upcase
    wlen = case wid
           when "B" then [cfg["wall_b"].to_f, 1200.0].max
           when "C" then [cfg["wall_c"].to_f, 1200.0].max
           when "ISLAND" then [cfg["island_w"].to_f, 1000.0].max
           else [cfg["wall_a"].to_f, 1200.0].max
           end
    ch_room = [cfg["ceil_h"].to_f, 2400.0].max
    base_h  = [cfg["base_h"].to_f, 700.0].max
    bs_h    = [cfg["backsplash_h"].to_f, 450.0].max
    wall_h  = [cfg["wall_h"].to_f, 500.0].max
    stone_t = [cfg["stone_t"].to_f, 15.0].max
    toe_h   = [cfg["toe_h"].to_f, 0.0].max
    auto_cabs = (cfg["auto_build_cabinets"] != false)

    pad_l = 78.0; pad_r = 62.0; pad_t = 52.0; pad_b = 64.0
    sc = [(width - pad_l - pad_r) / wlen, (height - pad_t - pad_b) / ch_room].min
    ox = pad_l + ((width - pad_l - pad_r) - wlen * sc) * 0.5
    oy_bot = height - pad_b
    px = ->(x_mm) { ox + x_mm * sc }
    pz = ->(z_mm) { oy_bot - z_mm * sc }

    out = []
    out << %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 #{width.to_i} #{height.to_i}" class="elev-svg">)
    out << %(<rect width="#{width.to_i}" height="#{height.to_i}" fill="#ffffff"/>)
    out << %(<text x="16" y="22" font-size="12.5" font-weight="800" fill="#0f172a">MẶT ĐỨNG TỦ BẾP — TƯỜNG #{xml_esc(wid)} (#{fmt_mm(wlen)} × C#{fmt_mm(ch_room)})</text>)
    out << %(<text x="16" y="36" font-size="8.0" fill="#475569">#{auto_cabs ? 'Nét đứt xanh: Chiều mở cánh (&gt; &lt; ^ v) • Hiển thị Ray (Bi / Âm / Hộp), Máy rửa bát &amp; Tủ lạnh' : 'Chế độ chỉ dựng Mặt bằng Kiến trúc (Đang tắt tự động dựng tủ bếp)'}</text>)

    # Khung tuong & san nha
    out << %(<rect x="#{format('%.1f', px.call(0))}" y="#{format('%.1f', pz.call(ch_room))}" width="#{format('%.1f', wlen * sc)}" height="#{format('%.1f', ch_room * sc)}" fill="#f8fafc" stroke="#94a3b8" stroke-width="1.0"/>)
    out << %(<line x1="#{format('%.1f', px.call(0) - 24)}" y1="#{format('%.1f', oy_bot)}" x2="#{format('%.1f', px.call(wlen) + 24)}" y2="#{format('%.1f', oy_bot)}" stroke="#0f172a" stroke-width="1.8"/>)

    # Cua di / Cua so / Cot / M&E tren Mat dung
    (cfg["openings"] || []).each do |op|
      next unless op["wall"].to_s.upcase == wid
      ot = op["type"].to_s
      x0 = px.call(op["offset"].to_f); ow = op["w"].to_f * sc
      z0 = pz.call(op["sill"].to_f + op["h"].to_f); oh = op["h"].to_f * sc
      if ot.start_with?("window_")
        out << %(<rect x="#{format('%.1f', x0)}" y="#{format('%.1f', z0)}" width="#{format('%.1f', ow)}" height="#{format('%.1f', oh)}" fill="#e0f2fe" stroke="#0284c7" stroke-width="1.4"/>)
        out << %(<line x1="#{format('%.1f', x0 + ow * 0.5)}" y1="#{format('%.1f', z0)}" x2="#{format('%.1f', x0 + ow * 0.5)}" y2="#{format('%.1f', z0 + oh)}" stroke="#0284c7" stroke-width="1.0"/>)
        out << %(<polyline points="#{format('%.1f', x0)},#{format('%.1f', z0 + oh)} #{format('%.1f', x0 + ow * 0.5)},#{format('%.1f', z0)} #{format('%.1f', x0 + ow)},#{format('%.1f', z0 + oh)}" fill="none" stroke="#0369a1" stroke-width="0.9" stroke-dasharray="4 3"/>)
      elsif ot.start_with?("door_") || ot == "arch_opening"
        out << %(<rect x="#{format('%.1f', x0)}" y="#{format('%.1f', z0)}" width="#{format('%.1f', ow)}" height="#{format('%.1f', oh)}" fill="#fef3c7" stroke="#b45309" stroke-width="1.4"/>)
        out << %(<text x="#{format('%.1f', x0 + ow * 0.5)}" y="#{format('%.1f', z0 + oh * 0.5)}" text-anchor="middle" font-size="7.5" font-weight="700" fill="#92400e">#{xml_esc(op['label'] || 'Cửa đi')}</text>)
      elsif ot == "column_box"
        out << %(<rect x="#{format('%.1f', x0)}" y="#{format('%.1f', pz.call(ch_room))}" width="#{format('%.1f', ow)}" height="#{format('%.1f', ch_room * sc)}" fill="#cbd5e1" stroke="#334155" stroke-width="1.2"/>)
      elsif ot == "me_hood"
        out << %(<circle cx="#{format('%.1f', x0 + ow * 0.5)}" cy="#{format('%.1f', z0 + oh * 0.5)}" r="7" fill="#ffffff" stroke="#0f766e" stroke-width="1.3"/>)
      end
    end

    # Kinh op bep & Mat da tren day tu duoi
    mods = auto_cabs ? (cfg["modules"] || []).select { |m| m["wall"].to_s.upcase == wid } : []
    base_mods = mods.select { |m| m["he_tu"].to_i == 1 }
    if base_mods.any?
      bx0 = base_mods.map { |m| m["offset"].to_f }.min
      bx1 = base_mods.map { |m| m["offset"].to_f + m["w"].to_f }.max
      out << %(<rect x="#{format('%.1f', px.call(bx0))}" y="#{format('%.1f', pz.call(base_h + bs_h))}" width="#{format('%.1f', (bx1 - bx0) * sc)}" height="#{format('%.1f', bs_h * sc)}" fill="#ecfeff" fill-opacity="0.7" stroke="#67e8f9" stroke-width="0.8"/>)
      out << %(<rect x="#{format('%.1f', px.call(bx0))}" y="#{format('%.1f', pz.call(base_h + stone_t))}" width="#{format('%.1f', (bx1 - bx0) * sc)}" height="#{format('%.1f', stone_t * sc)}" fill="#334155" stroke="#0f172a" stroke-width="1.0"/>)
    end

    # Ve tung module tu kem net dut chieu mo canh + nhan Ray / Phu kien / MRB / Tu lanh
    ray_tags = {
      1 => "Ray Bi",
      2 => "Ray Âm Tandem",
      3 => "LEGRABOX",
      4 => "MOVENTO",
      5 => "TANDEMBOX",
      6 => "Häfele UM",
      7 => "Matrix Slim"
    }
    segs_w = []
    mods.each do |m|
      he = m["he_tu"].to_i
      role = m["role"].to_s
      x0 = px.call(m["offset"].to_f); mw = m["w"].to_f * sc
      zb_mm = (he == 2) ? m["z_off"].to_f : 0.0
      mh_mm = m["h"].to_f
      y0 = pz.call(zb_mm + mh_mm); mh = mh_mm * sc
      km = m["kieu_mo"].to_i

      segs_w << [x0, x0 + mw, fmt_mm(m["w"])] if he != 2

      # Ve rieng ky hieu kien truc cho TU LANH & MAY RUA BAT!
      if role == "fridge"
        fh_mm = [[(m["fridge_h"] || 1800.0).to_f, 1400.0].max, mh_mm - 200.0].min
        y_split = pz.call(fh_mm)
        h_top_p = y_split - y0
        h_frg_p = (y0 + mh) - y_split
        # Khoang tu tren tu lanh (2 canh mo doi)
        out << %(<rect x="#{format('%.1f', x0)}" y="#{format('%.1f', y0)}" width="#{format('%.1f', mw)}" height="#{format('%.1f', h_top_p)}" fill="#ffffff" stroke="#0f172a" stroke-width="1.2"/>)
        mx = x0 + mw * 0.5
        out << %(<line x1="#{format('%.1f', mx)}" y1="#{format('%.1f', y0)}" x2="#{format('%.1f', mx)}" y2="#{format('%.1f', y_split)}" stroke="#0f172a" stroke-width="0.9"/>)
        out << %(<polyline points="#{format('%.1f', x0)},#{format('%.1f', y0)} #{format('%.1f', mx)},#{format('%.1f', y0 + h_top_p * 0.5)} #{format('%.1f', x0)},#{format('%.1f', y_split)}" fill="none" stroke="#1d4ed8" stroke-width="0.9" stroke-dasharray="4 3"/>)
        out << %(<polyline points="#{format('%.1f', x0 + mw)},#{format('%.1f', y0)} #{format('%.1f', mx)},#{format('%.1f', y0 + h_top_p * 0.5)} #{format('%.1f', x0 + mw)},#{format('%.1f', y_split)}" fill="none" stroke="#1d4ed8" stroke-width="0.9" stroke-dasharray="4 3"/>)
        # Than Tu lanh Side-by-Side
        out << %(<rect x="#{format('%.1f', x0 + 3)}" y="#{format('%.1f', y_split + 2)}" width="#{format('%.1f', [mw - 6, 8].max)}" height="#{format('%.1f', [h_frg_p - 3, 20].max)}" fill="#dbeafe" stroke="#1e3a8a" stroke-width="1.3"/>)
        out << %(<line x1="#{format('%.1f', mx)}" y1="#{format('%.1f', y_split + 2)}" x2="#{format('%.1f', mx)}" y2="#{format('%.1f', y0 + mh - 1)}" stroke="#1e3a8a" stroke-width="1.1"/>)
        # 2 tay nam doc dac trung Tu lanh
        out << %(<line x1="#{format('%.1f', mx - 5)}" y1="#{format('%.1f', y_split + h_frg_p * 0.25)}" x2="#{format('%.1f', mx - 5)}" y2="#{format('%.1f', y_split + h_frg_p * 0.58)}" stroke="#334155" stroke-width="2.2" stroke-linecap="round"/>)
        out << %(<line x1="#{format('%.1f', mx + 5)}" y1="#{format('%.1f', y_split + h_frg_p * 0.25)}" x2="#{format('%.1f', mx + 5)}" y2="#{format('%.1f', y_split + h_frg_p * 0.58)}" stroke="#334155" stroke-width="2.2" stroke-linecap="round"/>)
        out << %(<text x="#{format('%.1f', mx)}" y="#{format('%.1f', y_split + h_frg_p * 0.78)}" text-anchor="middle" font-size="7.2" font-weight="800" fill="#1e3a8a">TỦ LẠNH</text>)
        out << %(<text x="#{format('%.1f', mx)}" y="#{format('%.1f', y_split + h_frg_p * 0.87)}" text-anchor="middle" font-size="6.2" font-weight="700" fill="#2563eb">#{fmt_mm(m['w'])}×#{fmt_mm(fh_mm)}</text>)
        next
      end

      if role == "dishwasher"
        out << %(<rect x="#{format('%.1f', x0)}" y="#{format('%.1f', y0)}" width="#{format('%.1f', mw)}" height="#{format('%.1f', mh)}" fill="#eef2ff" stroke="#0f172a" stroke-width="1.2"/>)
        ctrl_h = [mh * 0.14, 14.0].min
        out << %(<rect x="#{format('%.1f', x0 + 2)}" y="#{format('%.1f', y0 + 2)}" width="#{format('%.1f', [mw - 4, 6].max)}" height="#{format('%.1f', ctrl_h)}" fill="#334155" rx="1"/>)
        out << %(<rect x="#{format('%.1f', x0 + mw * 0.32)}" y="#{format('%.1f', y0 + 4)}" width="#{format('%.1f', mw * 0.36)}" height="#{format('%.1f', [ctrl_h - 4, 4].max)}" fill="#38bdf8" rx="1"/>)
        # Net dut canh lat xuong cua MRB
        out << %(<polyline points="#{format('%.1f', x0 + 3)},#{format('%.1f', y0 + ctrl_h + 4)} #{format('%.1f', x0 + mw * 0.5)},#{format('%.1f', y0 + mh - 6)} #{format('%.1f', x0 + mw - 3)},#{format('%.1f', y0 + ctrl_h + 4)}" fill="none" stroke="#4f46e5" stroke-width="0.9" stroke-dasharray="4 3"/>)
        out << %(<text x="#{format('%.1f', x0 + mw * 0.5)}" y="#{format('%.1f', y0 + mh * 0.52)}" text-anchor="middle" font-size="6.8" font-weight="800" fill="#3730a3">MÁY RỬA BÁT</text>)
        out << %(<text x="#{format('%.1f', x0 + mw * 0.5)}" y="#{format('%.1f', y0 + mh * 0.65)}" text-anchor="middle" font-size="6.0" font-weight="700" fill="#4f46e5">MRB #{fmt_mm(m['w'])}</text>)
        next
      end

      fill_m = (he == 2) ? "#ffffff" : (he == 3 ? "#f1f5f9" : "#fefce8")
      out << %(<rect x="#{format('%.1f', x0)}" y="#{format('%.1f', y0)}" width="#{format('%.1f', mw)}" height="#{format('%.1f', mh)}" fill="#{fill_m}" stroke="#0f172a" stroke-width="1.2"/>)

      # Chan tu
      zt_door = y0
      h_door  = mh
      if he != 2 && toe_h > 0
        th_p = toe_h * sc
        out << %(<rect x="#{format('%.1f', x0)}" y="#{format('%.1f', y0 + mh - th_p)}" width="#{format('%.1f', mw)}" height="#{format('%.1f', th_p)}" fill="#cbd5e1" stroke="#334155" stroke-width="0.9"/>)
        h_door = mh - th_p
      end

      # Net dut chieu mo canh (> < ^ v)
      case km
      when 1, 5
        out << %(<polyline points="#{format('%.1f', x0)},#{format('%.1f', zt_door)} #{format('%.1f', x0 + mw)},#{format('%.1f', zt_door + h_door * 0.5)} #{format('%.1f', x0)},#{format('%.1f', zt_door + h_door)}" fill="none" stroke="#1d4ed8" stroke-width="1.0" stroke-dasharray="5 3"/>)
      when 13
        out << %(<polyline points="#{format('%.1f', x0 + mw)},#{format('%.1f', zt_door)} #{format('%.1f', x0)},#{format('%.1f', zt_door + h_door * 0.5)} #{format('%.1f', x0 + mw)},#{format('%.1f', zt_door + h_door)}" fill="none" stroke="#1d4ed8" stroke-width="1.0" stroke-dasharray="5 3"/>)
      when 2, 6
        mx = x0 + mw * 0.5
        out << %(<line x1="#{format('%.1f', mx)}" y1="#{format('%.1f', zt_door)}" x2="#{format('%.1f', mx)}" y2="#{format('%.1f', zt_door + h_door)}" stroke="#0f172a" stroke-width="0.9"/>)
        out << %(<polyline points="#{format('%.1f', x0)},#{format('%.1f', zt_door)} #{format('%.1f', mx)},#{format('%.1f', zt_door + h_door * 0.5)} #{format('%.1f', x0)},#{format('%.1f', zt_door + h_door)}" fill="none" stroke="#1d4ed8" stroke-width="1.0" stroke-dasharray="5 3"/>)
        out << %(<polyline points="#{format('%.1f', x0 + mw)},#{format('%.1f', zt_door)} #{format('%.1f', mx)},#{format('%.1f', zt_door + h_door * 0.5)} #{format('%.1f', x0 + mw)},#{format('%.1f', zt_door + h_door)}" fill="none" stroke="#1d4ed8" stroke-width="1.0" stroke-dasharray="5 3"/>)
      when 8, 9, 10, 11, 14
        tiers_l = [9, 10, 14].include?(km) ? 2 : 1
        th_l = h_door / tiers_l.to_f
        tiers_l.times do |ti|
          yt = zt_door + ti * th_l
          out << %(<line x1="#{format('%.1f', x0)}" y1="#{format('%.1f', yt)}" x2="#{format('%.1f', x0 + mw)}" y2="#{format('%.1f', yt)}" stroke="#0f172a" stroke-width="0.8"/>) if ti > 0
          out << %(<polyline points="#{format('%.1f', x0)},#{format('%.1f', yt + th_l)} #{format('%.1f', x0 + mw * 0.5)},#{format('%.1f', yt)} #{format('%.1f', x0 + mw)},#{format('%.1f', yt + th_l)}" fill="none" stroke="#1d4ed8" stroke-width="1.0" stroke-dasharray="5 3"/>)
        end
      when 12, 3, 4, 7
        t_cnt = (km == 4) ? 3 : ((km == 3) ? 2 : ((km == 7 && ![3, 4, 5, 12, 13].include?(m["pk_loai"].to_i)) ? 2 : 1))
        th_d = h_door / t_cnt.to_f
        t_cnt.times do |ti|
          yt = zt_door + ti * th_d
          out << %(<line x1="#{format('%.1f', x0)}" y1="#{format('%.1f', yt)}" x2="#{format('%.1f', x0 + mw)}" y2="#{format('%.1f', yt)}" stroke="#0f172a" stroke-width="0.9"/>) if ti > 0
          out << %(<polyline points="#{format('%.1f', x0 + mw * 0.2)},#{format('%.1f', yt + th_d * 0.35)} #{format('%.1f', x0 + mw * 0.5)},#{format('%.1f', yt + th_d * 0.72)} #{format('%.1f', x0 + mw * 0.8)},#{format('%.1f', yt + th_d * 0.35)}" fill="none" stroke="#1d4ed8" stroke-width="1.0" stroke-dasharray="4 3"/>)
        end
      end

      # Nhan loai ray / phu kien nho gon trong module
      badge = if [12, 3, 4].include?(km)
                ray_tags[m["ray_loai"].to_i] || "Ray Bi"
              elsif [5, 6, 7, 10, 11].include?(km)
                m["pk_loai"].to_i == 99 ? "PK Tùy chỉnh" : (PK_LOAI_LABELS_V50[m["pk_loai"].to_i].to_s[0, 12])
              else
                ""
              end
      out << %(<text x="#{format('%.1f', x0 + mw * 0.5)}" y="#{format('%.1f', zt_door + h_door * 0.5 + 2)}" text-anchor="middle" font-size="6.6" font-weight="700" fill="#0f172a">#{xml_esc(m['name'].to_s[0, 11])}</text>)
      unless badge.empty?
        out << %(<text x="#{format('%.1f', x0 + mw * 0.5)}" y="#{format('%.1f', zt_door + h_door * 0.5 + 11)}" text-anchor="middle" font-size="6.2" font-weight="700" fill="#059669">#{xml_esc(badge)}</text>)
      end
    end

    # Chuoi Dim rong duoi & Dim cao 4 tang ben trai
    if segs_w.any?
      segs_w.sort_by! { |seg| seg[0] }
      out << svg_dim_chain_h(segs_w, oy_bot + 20.0, oy_bot, "#0f172a", 7.8, 3.4)
    end
    out << svg_dim_ext_h(px.call(0.0), px.call(wlen), oy_bot + 40.0, oy_bot, fmt_mm(wlen), "#0f172a", 9.0, 4.0)

    segs_z = [
      [pz.call(base_h), pz.call(0.0), fmt_mm(base_h)],
      [pz.call(base_h + bs_h), pz.call(base_h), fmt_mm(bs_h)],
      [pz.call(base_h + bs_h + wall_h), pz.call(base_h + bs_h), fmt_mm(wall_h)]
    ]
    if cfg["has_top_cab"]
      segs_z << [pz.call(base_h + bs_h + wall_h + cfg["top_h"].to_f), pz.call(base_h + bs_h + wall_h), fmt_mm(cfg["top_h"])]
    end
    out << svg_dim_chain_v(segs_z, px.call(0.0) - 22.0, px.call(0.0), "#0f172a", 7.6, 3.2)
    out << svg_dim_ext_v(px.call(0.0) - 48.0, pz.call(ch_room), pz.call(0.0), px.call(0.0), fmt_mm(ch_room), "#0f172a", 8.8, 4.0)
    out << "</svg>"
    out.join("\n")
  end

  # ---------------- 5. DUNG TUONG 3D CO DUC LO CUA DI / CUA SO THAT + CUA 3D ----------------
  def build_segmented_wall_3d(ents, name_prefix, tag_w, tag_d, mats, wall_len, wall_t, ceil_h, openings, tr_wall)
    grp = ents.add_group
    grp.name  = name_prefix
    grp.layer = tag_w
    ge = grp.entities

    # Loc các lo cua / cua so tren tuong nay (sap xep theo offset)
    cuts = openings.select { |o| %w[door_single door_double door_sliding door_folding door_pocket window_casement window_sliding arch_opening].include?(o["type"].to_s) }
                   .sort_by { |o| o["offset"].to_f }

    cur_x = 0.0
    cuts.each_with_index do |op, idx|
      o0 = [[op["offset"].to_f, cur_x].max, wall_len].min
      o1 = [[op["offset"].to_f + op["w"].to_f, o0].max, wall_len].min
      sill = [op["sill"].to_f, 0.0].max
      oh   = [op["h"].to_f, 200.0].max
      top_z = [sill + oh, ceil_h].min

      # Doan tuong dac truoc cua
      add_box(ge, "#{name_prefix}_Seg_#{idx}", tag_w, mats[:wall], cur_x, 0.0, 0.0, o0 - cur_x, wall_t, ceil_h) if o0 - cur_x > 10.0
      # Bau duoi (neu la cua so)
      add_box(ge, "#{name_prefix}_Sill_#{idx}", tag_w, mats[:wall], o0, 0.0, 0.0, o1 - o0, wall_t, sill) if sill > 10.0 && (o1 - o0) > 10.0
      # Lanh-to phia tren cua
      add_box(ge, "#{name_prefix}_Lint_#{idx}", tag_w, mats[:wall], o0, 0.0, top_z, o1 - o0, wall_t, ceil_h - top_z) if (ceil_h - top_z) > 10.0 && (o1 - o0) > 10.0

      # Dung khung bao & canh cua / kinh cua so 3D that
      ow = o1 - o0
      if ow > 100.0 && op["type"].to_s != "arch_opening"
        ft = 45.0
        add_box(ge, "#{name_prefix}_FrameL_#{idx}", tag_d, mats[:frame], o0, 0.0, sill, ft, wall_t, top_z - sill)
        add_box(ge, "#{name_prefix}_FrameR_#{idx}", tag_d, mats[:frame], o1 - ft, 0.0, sill, ft, wall_t, top_z - sill)
        add_box(ge, "#{name_prefix}_FrameT_#{idx}", tag_d, mats[:frame], o0 + ft, 0.0, top_z - ft, ow - 2 * ft, wall_t, ft)
        if op["type"].to_s.start_with?("window_")
          add_box(ge, "#{name_prefix}_FrameB_#{idx}", tag_d, mats[:frame], o0 + ft, 0.0, sill, ow - 2 * ft, wall_t, ft)
          add_box(ge, "#{name_prefix}_Glass_#{idx}", tag_d, mats[:glass], o0 + ft, wall_t * 0.45, sill + ft, ow - 2 * ft, 8.0, top_z - sill - 2 * ft)
          add_box(ge, "#{name_prefix}_Mull_#{idx}", tag_d, mats[:frame], o0 + ow * 0.5 - 15.0, wall_t * 0.35, sill + ft, 30.0, 28.0, top_z - sill - 2 * ft)
        else
          # Cua di 1 canh / 2 canh / lua / xep
          leaf_h = top_z - sill - ft
          add_box(ge, "#{name_prefix}_DoorLeaf_#{idx}", tag_d, mats[:door], o0 + ft, wall_t * 0.25, sill + 5.0, ow - 2 * ft, 40.0, leaf_h - 5.0)
        end
      end
      cur_x = o1
    end
    add_box(ge, "#{name_prefix}_SegEnd", tag_w, mats[:wall], cur_x, 0.0, 0.0, wall_len - cur_x, wall_t, ceil_h) if wall_len - cur_x > 10.0

    # Dung cot be tong / hop ky thuat loi vao trong phong (Y < 0 trong he toa do local cua tuong)
    openings.select { |o| o["type"].to_s == "column_box" }.each_with_index do |col, ci|
      odep = [col["depth"].to_f, 150.0].max
      add_box(ge, "#{name_prefix}_Column_#{ci + 1}", tag_w, mats[:concrete], col["offset"].to_f, -odep, 0.0, [col["w"].to_f, 100.0].max, odep, ceil_h)
    end

    grp.transformation = tr_wall if tr_wall
    grp
  end

  # ---------------- 6. TU DONG DUNG TOAN BO MODEL 3D (KIEN TRUC + TUY CHON HE TU BEP PARAMETRIC) ----------------
  def build_kitchen_3d_from_plan(raw_plan_cfg)
    model = Sketchup.active_model
    cfg   = default_plan_config.merge(raw_plan_cfg || {})
    auto_cabs = (cfg["auto_build_cabinets"] != false)
    if auto_cabs && (!cfg["modules"].is_a?(Array) || cfg["modules"].empty?)
      cfg["modules"] = auto_generate_plan_modules(cfg)
    end
    save_plan_config_to_model(cfg)

    layout   = cfg["layout"].to_s
    wa       = [cfg["wall_a"].to_f, 1200.0].max
    wb       = [cfg["wall_b"].to_f, 1200.0].max
    wc       = [cfg["wall_c"].to_f, 1200.0].max
    wt       = [cfg["wall_t"].to_f, 80.0].max
    ceil_h   = [cfg["ceil_h"].to_f, 2400.0].max
    base_h   = [cfg["base_h"].to_f, 700.0].max
    base_d   = [cfg["base_d"].to_f, 500.0].max
    wall_d   = [cfg["wall_d"].to_f, 300.0].max
    bs_h     = [cfg["backsplash_h"].to_f, 450.0].max
    stone_t  = [cfg["stone_t"].to_f, 15.0].max
    curb_h   = [cfg["stone_curb_h"].to_f, 0.0].max
    has_l    = %w[L_left U L_island].include?(layout)
    has_r    = %w[L_right U].include?(layout)
    has_isl  = %w[I_island L_island].include?(layout)
    isl_gap  = [cfg["island_gap"].to_f, 900.0].max
    isl_w    = [cfg["island_w"].to_f, 1000.0].max
    isl_d    = [cfg["island_d"].to_f, 600.0].max
    openings = cfg["openings"].is_a?(Array) ? cfg["openings"] : []

    op_name = auto_cabs ? "NB Plan Builder -> Dung 3D Kien Truc & Tu Bep" : "NB Plan Builder -> Chi Dung Mat Bang Kien Truc 3D"
    model.start_operation(op_name, true)
    begin
      # Xoa nhom kien truc & tu cu tu Plan Builder neu nguoi dung chon replace_old
      if cfg["replace_old"]
        model.active_entities.to_a.each do |e|
          next unless e.valid?
          if e.is_a?(Sketchup::Group) && e.name == "NB_KienTruc_Bep"
            e.erase!
          elsif e.is_a?(Sketchup::ComponentInstance) && e.get_attribute(DICT_PLAN, "from_plan") == 1
            e.erase!
          end
        end
      end

      # Tao tags & materials kien truc
      tag_w  = model.layers.add("10_KienTruc_Tuong")
      tag_d  = model.layers.add("10_KienTruc_Cua")
      tag_dk = model.layers.add("10_KienTruc_Da_Kinh")

      mk_mat = lambda do |mname, rgb, alpha = 1.0|
        m = model.materials[mname] || model.materials.add(mname)
        m.color = Sketchup::Color.new(*rgb)
        m.alpha = alpha if alpha < 0.99
        m
      end
      wh_info = ARCH_WALL_HATCHES[cfg["wall_hatch"].to_s]  || ARCH_WALL_HATCHES["brick"]
      fh_info = ARCH_FLOOR_HATCHES[cfg["floor_hatch"].to_s] || ARCH_FLOOR_HATCHES["tile_600"]
      arch_mats = {
        wall:     mk_mat.call("NB_KT_Tuong_#{cfg['wall_hatch']}", wh_info[:fill3d]),
        floor:    mk_mat.call("NB_KT_San_#{cfg['floor_hatch']}",  fh_info[:fill3d]),
        concrete: mk_mat.call("NB_KT_BeTong", [170, 176, 184]),
        frame:    mk_mat.call("NB_KT_KhungCua", [55, 62, 72]),
        door:     mk_mat.call("NB_KT_CanhCua", [185, 146, 108]),
        glass:    mk_mat.call("NB_KT_KinhCua", [145, 210, 232], 0.42),
        stone:    mk_mat.call("NB_KT_MatDaBep", [244, 244, 242]),
        bs_glass: mk_mat.call("NB_KT_KinhOpBep", [182, 234, 226], 0.72)
      }

      # 1. Dung Group Kien truc (San + Tuong A/B/C duc lo cua that + Noi goc tuong kin!)
      arch_grp = model.active_entities.add_group
      arch_grp.name  = "NB_KienTruc_Bep"
      arch_grp.layer = tag_w
      ae = arch_grp.entities

      # He toa do chuan NB Tu Bep Pro (da chuan hoa goc xoay 100% khit tuong & quay mat vao phong):
      # - Tuong A: mat trong tai Y = base_d, day tuong ra ngoai Y = base_d..(base_d + wt), noi that Y < base_d.
      # - Tuong B trai (has_l): mat trong tai X = 0, day tuong ra ngoai X = -wt..0, noi that X > 0.
      #   Xoay R(+90°): local +Y -> -X (ra ngoai tuong), local -Y -> +X (vao phong), local +X -> +Y!
      # - Tuong B/C phai (has_r): mat trong tai X = wa, day tuong ra ngoai X = wa..(wa + wt), noi that X < wa.
      #   Xoay R(-90°): local +Y -> +X (ra ngoai tuong), local -Y -> -X (vao phong), local +X -> -Y!
      room_d = [has_l ? wb : 1800.0, has_r ? (layout == "U" ? wc : wb) : 1800.0, has_isl ? (base_d + isl_gap + isl_d + 400.0) : 1800.0].max
      add_box(ae, "San_Bep", tag_w, arch_mats[:floor], -wt, base_d - room_d, -40.0, wa + 2.0 * wt, room_d + wt, 40.0)

      # Tuong A (mat trong tai Y = base_d)
      ops_a = openings.select { |o| o["wall"].to_s.upcase == "A" }
      tr_a  = Geom::Transformation.translation([0.0, base_d.mm, 0.0])
      build_segmented_wall_3d(ae, "Tuong_A", tag_w, tag_d, arch_mats, wa, wt, ceil_h, ops_a, tr_a)

      # Tuong B trai (mat trong tai X = 0, chay tu Y = base_d ve Y = base_d - wb, day tuong X = -wt..0!)
      if has_l
        # Remap offset tu he Mat Bang (tinh tu goc Y = base_d xuong -Y) sang local +X cua Tuong B (tinh tu Y = base_d - wb len +Y)
        ops_b = openings.select { |o| o["wall"].to_s.upcase == "B" }.map do |o|
          mapped = o.dup
          mapped["offset"] = [wb - (o["offset"].to_f + o["w"].to_f), 0.0].max
          mapped
        end
        tr_b = Geom::Transformation.translation([0.0, (base_d - wb).mm, 0.0]) *
               Geom::Transformation.rotation([0, 0, 0], [0, 0, 1], 90.degrees)
        build_segmented_wall_3d(ae, "Tuong_B", tag_w, tag_d, arch_mats, wb, wt, ceil_h, ops_b, tr_b)
        add_box(ae, "Goc_Tuong_AB_Trai", tag_w, arch_mats[:wall], -wt, base_d, 0.0, wt, wt, ceil_h)
      end

      # Tuong B phai (L_right) hoac Tuong C phai (chu U): mat trong tai X = wa, day tuong X = wa..(wa + wt)!
      if has_r
        len_r = (layout == "U") ? wc : wb
        ops_r = openings.select { |o| o["wall"].to_s.upcase == (layout == "U" ? "C" : "B") }
        tr_r  = Geom::Transformation.translation([wa.mm, base_d.mm, 0.0]) *
                Geom::Transformation.rotation([0, 0, 0], [0, 0, 1], -90.degrees)
        build_segmented_wall_3d(ae, (layout == "U" ? "Tuong_C" : "Tuong_B"), tag_w, tag_d, arch_mats, len_r, wt, ceil_h, ops_r, tr_r)
        add_box(ae, "Goc_Tuong_AC_Phai", tag_w, arch_mats[:wall], wa, base_d, 0.0, wt, wt, ceil_h)
      end

      # 2. Dung tung khoang Tu Bep 3D Parametric (CHI DUNG KHI auto_build_cabinets == true!)
      created_cabs = []
      base_a_mods  = []
      base_b_mods  = []
      base_r_mods  = []

      if auto_cabs
        (cfg["modules"] || []).each_with_index do |m, idx|
          w_id  = m["wall"].to_s.upcase
          he    = m["he_tu"].to_i
          off   = m["offset"].to_f
          mw    = [m["w"].to_f, 150.0].max
          md    = [m["d"].to_f, 250.0].max
          mh    = [m["h"].to_f, 250.0].max
          z_off = (he == 2) ? m["z_off"].to_f : 0.0
          role  = m["role"].to_s

          # Tinh Transformation dat tu KHIT MAT TRONG TUONG (0mm ho tuong) & MAT CANH QUAY VAO TRONG PHONG!
          tr_cab = if w_id == "A"
                     # Mat sau tu (local Y = md) ap vao Y = base_d -> Y_origin = base_d - md; canh quay -Y (vao phong!)
                     Geom::Transformation.translation([off.mm, (base_d - md).mm, z_off.mm])
                   elsif w_id == "B" && has_l
                     # Tuong B trai (X = 0): R(+90°) bien local +Y -> -X (lung ap sat X = 0), local -Y -> +X (canh quay vao phong!)
                     # Local x in [0, mw] -> Y in [base_d - off - mw, base_d - off]
                     Geom::Transformation.translation([md.mm, (base_d - off - mw).mm, z_off.mm]) *
                       Geom::Transformation.rotation([0, 0, 0], [0, 0, 1], 90.degrees)
                   elsif (w_id == "B" && has_r) || (w_id == "C" && layout == "U")
                     # Tuong B/C phai (X = wa): R(-90°) bien local +Y -> +X (lung ap sat X = wa), local -Y -> -X (canh quay vao phong!)
                     # Local x in [0, mw] -> Y in [base_d - off - mw, base_d - off]
                     Geom::Transformation.translation([(wa - md).mm, (base_d - off).mm, z_off.mm]) *
                       Geom::Transformation.rotation([0, 0, 0], [0, 0, 1], -90.degrees)
                   elsif w_id == "ISLAND" && has_isl
                     isl_x0 = (wa - isl_w) * 0.5
                     isl_y_front = -isl_gap
                     Geom::Transformation.translation([(isl_x0 + off + mw).mm, isl_y_front.mm, 0.0]) *
                       Geom::Transformation.rotation([0, 0, 0], [0, 0, 1], 180.degrees)
                   else
                     next
                   end

          base_a_mods << m if w_id == "A" && he == 1
          base_b_mods << m if w_id == "B" && has_l && he == 1
          base_r_mods << m if ((w_id == "B" && has_r) || (w_id == "C" && layout == "U")) && he == 1

          lm = [m["loai_mod"].to_i, 1].max
          tb_kieu = m["tb_kieu"].to_i
          if tb_kieu <= 0 && lm == 4
            tb_kieu = (role == "dishwasher" ? 4 : (role == "fridge" ? 3 : 2))
          end

          cab_cfg = DEFAULTS.merge(
            "a01_ten_module"  => m["name"].to_s.empty? ? "Module_#{idx + 1}" : m["name"].to_s,
            "a02_he_tu"       => he,
            "u01_loai_mod"    => lm,
            "lenx"            => mw,
            "leny"            => md,
            "lenz"            => mh,
            "m01_cao_chan"    => (he == 2 ? 0.0 : cfg["toe_h"].to_f),
            "m02_day_van"     => cfg["day_van"].to_f,
            "m03_ket_cau"     => cfg["ket_cau"].to_i,
            "n01_loai_canh"   => cfg["loai_canh"].to_i,
            "n06_kieu_mo"     => [m["kieu_mo"].to_i, 1].max,
            "n30_nk_ray_loai" => [m["ray_loai"].to_i, 1].max,
            "n14_pk_loai"     => [m["pk_loai"].to_i, 1].max,
            "n35_pk_custom_id"=> m["pk_custom_id"].to_s
          )

          # Thong so rieng cho Tu Goc L (u01_loai_mod == 2 hoac 3)
          if lm == 2 || lm == 3
            cab_cfg["u02_goc_kieu"]  = (m["goc_kieu"].to_i > 0) ? m["goc_kieu"].to_i : 1
            cab_cfg["u05_goc_huong"] = (m["goc_huong"].to_i == 2) ? 2 : 1
            cab_cfg["u03_goc_sau_x"] = (m["goc_sau_x"].to_f > 100.0) ? m["goc_sau_x"].to_f : (he == 2 ? wall_d : base_d)
            cab_cfg["u04_goc_sau_y"] = (m["goc_sau_y"].to_f > 100.0) ? m["goc_sau_y"].to_f : (he == 2 ? wall_d : base_d)
          end

          # Thong so rieng cho He Tu Thiet Bi: May rua bat (4), Tu lanh (3), Lo nuong/Vi song (2)
          if lm == 4 && tb_kieu > 0
            cab_cfg["u06_tb_kieu"] = tb_kieu
            if tb_kieu == 3
              cab_cfg["u07_tb_cao_duoi"] = (m["fridge_h"].to_f >= 1400.0) ? m["fridge_h"].to_f : 1800.0
              cab_cfg["u25_tb_mo_tren"]  = 3 # 2 canh mo doi tren tu lanh
            end
          end

          # Gan custom hardware JSON neu chon pk_loai == 99 hoac ray tuy chinh
          if !m["pk_custom_id"].to_s.empty? && respond_to?(:find_custom_hardware)
            chw = find_custom_hardware(m["pk_custom_id"])
            cab_cfg["n36_pk_custom_json"] = JSON.generate(chw) if chw
          end

          defn = model.definitions.add("NB_PlanCab_#{idx + 1}_#{m['id']}")
          inst = model.active_entities.add_instance(defn, tr_cab)
          inst.set_attribute(DICT_PLAN, "from_plan", 1)
          inst.set_attribute(DICT_PLAN, "plan_wall", w_id)
          inst.set_attribute(DICT_PLAN, "plan_role", role)
          rebuild_cabinet(inst, cab_cfg)
          created_cabs << inst
        end

        # 3. Mat da bep 3D + Len da + Kinh op bep 3D (chi phu tren tu duoi he_tu == 1, khong de len Tu lanh!)
        has_corner_l_a = base_a_mods.any? { |m| (m["role"].to_s == "corner_l" || m["loai_mod"].to_i == 2) && m["goc_huong"].to_i != 2 }
        has_corner_r_a = base_a_mods.any? { |m| (m["role"].to_s == "corner_l" || m["loai_mod"].to_i == 2) && m["goc_huong"].to_i == 2 }
        if base_a_mods.any?
          ax0 = base_a_mods.map { |m| m["offset"].to_f }.min
          ax1 = base_a_mods.map { |m| m["offset"].to_f + m["w"].to_f }.max
          add_box(ae, "Mat_Da_Bep_A", tag_dk, arch_mats[:stone], ax0, -15.0, base_h, ax1 - ax0, base_d + 15.0, stone_t)
          add_box(ae, "Len_Da_Bep_A", tag_dk, arch_mats[:stone], ax0, base_d - 18.0, base_h + stone_t, ax1 - ax0, 18.0, curb_h) if curb_h > 5.0
          add_box(ae, "Kinh_Op_Bep_A", tag_dk, arch_mats[:bs_glass], ax0, base_d - 8.0, base_h + stone_t, ax1 - ax0, 8.0, bs_h - stone_t)
        end
        if has_l && (base_b_mods.any? || has_corner_l_a)
          bx0 = has_corner_l_a ? (base_d + 15.0) : (base_b_mods.map { |m| m["offset"].to_f }.min)
          bx1 = base_b_mods.any? ? base_b_mods.map { |m| m["offset"].to_f + m["w"].to_f }.max : (base_d + 250.0)
          if bx1 > bx0 + 20.0
            add_box(ae, "Mat_Da_Bep_B", tag_dk, arch_mats[:stone], 0.0, base_d - bx1, base_h, base_d + 15.0, bx1 - bx0, stone_t)
            add_box(ae, "Len_Da_Bep_B", tag_dk, arch_mats[:stone], 0.0, base_d - bx1, base_h + stone_t, 18.0, bx1 - (has_corner_l_a ? 18.0 : bx0), curb_h) if curb_h > 5.0
            add_box(ae, "Kinh_Op_Bep_B", tag_dk, arch_mats[:bs_glass], 0.0, base_d - bx1, base_h + stone_t, 8.0, bx1 - (has_corner_l_a ? 8.0 : bx0), bs_h - stone_t)
          end
        end
        if has_r && (base_r_mods.any? || has_corner_r_a)
          rx0 = has_corner_r_a ? (base_d + 15.0) : (base_r_mods.map { |m| m["offset"].to_f }.min)
          rx1 = base_r_mods.any? ? base_r_mods.map { |m| m["offset"].to_f + m["w"].to_f }.max : (base_d + 250.0)
          if rx1 > rx0 + 20.0
            add_box(ae, "Mat_Da_Bep_Right", tag_dk, arch_mats[:stone], wa - base_d - 15.0, base_d - rx1, base_h, base_d + 15.0, rx1 - rx0, stone_t)
            add_box(ae, "Len_Da_Bep_Right", tag_dk, arch_mats[:stone], wa - 18.0, base_d - rx1, base_h + stone_t, 18.0, rx1 - (has_corner_r_a ? 18.0 : rx0), curb_h) if curb_h > 5.0
            add_box(ae, "Kinh_Op_Bep_Right", tag_dk, arch_mats[:bs_glass], wa - 8.0, base_d - rx1, base_h + stone_t, 8.0, rx1 - (has_corner_r_a ? 8.0 : rx0), bs_h - stone_t)
          end
        end
        if has_isl
          isl_x0 = (wa - isl_w) * 0.5
          add_box(ae, "Mat_Da_Ban_Dao", tag_dk, arch_mats[:stone], isl_x0 - 20.0, -isl_gap - isl_d, base_h, isl_w + 40.0, isl_d + 20.0, stone_t)
        end
      end

      model.commit_operation
      sync_neighbor_connector_holes(model, true) if auto_cabs && respond_to?(:sync_neighbor_connector_holes)
      { "ok" => true, "cabinets_count" => created_cabs.size, "arch_only" => !auto_cabs, "arch_group" => arch_grp.name }
    rescue => e
      model.abort_operation
      { "ok" => false, "message" => "Lỗi dựng 3D từ mặt bằng: #{e.message}" }
    end
  end

  # ---------------- 7. MO DIALOG STUDIO DUNG MAT BANG & MAT DUNG -> 3D ----------------
  def show_plan_builder_studio
    if @plan_dialog && @plan_dialog.visible?
      @plan_dialog.bring_to_front
      return
    end
    html_path = File.join(plugin_dir, "plan_builder_studio.html")
    unless File.exist?(html_path)
      UI.messagebox("Không tìm thấy tệp plan_builder_studio.html tại:\n#{html_path}")
      return
    end
    @plan_dialog = UI::HtmlDialog.new(
      dialog_title: "NB Plan Builder V#{VERSION} — Dựng Mặt Bằng & Mặt Đứng → Tự Dựng 3D",
      preferences_key: "NB_TuBep_Pro_PlanBuilder_V50",
      scrollable: false,
      resizable: true,
      width: 1180,
      height: 800,
      left: 55,
      top: 35,
      style: UI::HtmlDialog::STYLE_DIALOG
    )
    @plan_dialog.set_file(html_path)

    @plan_dialog.add_action_callback("load_initial_plan") do |_d|
      cfg = load_plan_config_from_model
      lib = respond_to?(:load_custom_hardware_library) ? load_custom_hardware_library : []
      payload = {
        "version"    => VERSION,
        "plan"       => cfg,
        "custom_hw"  => lib,
        "plan_svg"   => render_plan_builder_plan_svg(cfg),
        "elev_svg_a" => render_plan_builder_elev_svg(cfg, "A"),
        "elev_svg_b" => render_plan_builder_elev_svg(cfg, "B")
      }
      @plan_dialog.execute_script("loadPlanStudioData(#{JSON.generate(payload)});")
    end

    @plan_dialog.add_action_callback("auto_layout_modules") do |_d, json_str|
      cfg = JSON.parse(json_str.to_s) rescue default_plan_config
      cfg["modules"] = auto_generate_plan_modules(cfg)
      payload = {
        "plan"       => cfg,
        "plan_svg"   => render_plan_builder_plan_svg(cfg),
        "elev_svg_a" => render_plan_builder_elev_svg(cfg, "A"),
        "elev_svg_b" => render_plan_builder_elev_svg(cfg, "B")
      }
      @plan_dialog.execute_script("onPlanAutoModules(#{JSON.generate(payload)});")
    end

    @plan_dialog.add_action_callback("preview_plan") do |_d, json_str|
      req = JSON.parse(json_str.to_s) rescue {}
      cfg = req["plan"] || default_plan_config
      wall_view = req["elev_wall"].to_s.empty? ? "A" : req["elev_wall"].to_s
      payload = {
        "plan_svg" => render_plan_builder_plan_svg(cfg),
        "elev_svg" => render_plan_builder_elev_svg(cfg, wall_view)
      }
      @plan_dialog.execute_script("onPlanPreviewUpdated(#{JSON.generate(payload)});")
    end

    @plan_dialog.add_action_callback("build_3d_now") do |_d, json_str|
      cfg = JSON.parse(json_str.to_s) rescue default_plan_config
      res = build_kitchen_3d_from_plan(cfg)
      @plan_dialog.execute_script("onPlan3DBuilt(#{JSON.generate(res)});")
    end

    @plan_dialog.add_action_callback("open_drawing_studio") do |_d|
      show_drawing_studio if respond_to?(:show_drawing_studio)
    end

    @plan_dialog.show
  end
end
