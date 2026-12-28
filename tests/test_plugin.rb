# frozen_string_literal: true
# ==============================================================================
# BỘ KIỂM THỬ TOÀN DIỆN PLUGIN NB TỦ BẾP V8 (CHẠY TRÊN RUBY 3.2 VỚI MOCK SKETCHUP)
# Kiểm tra:
# 1. Cú pháp tất cả file Ruby
# 2. Động cơ khấu tủ đa hạng mục (Grid CSG, chồng lấn, hộp bịt khấu, lỗ tròn, loại chân)
# 3. Tủ dưới: Cánh ngăn kéo mở đơn (full & chiều cao riêng), 2/3 tầng, combo, MRB
# 4. Tủ treo: Mở đôi cánh, Cánh lật mở đơn, Cánh lật mở đôi Blum HF & Piston 2 tầng
# 5. Dựng 3D trên Mock SketchUp API + Đọc/Cập nhật thuộc tính DC & JSON
# 6. Xuất Bản vẽ kỹ thuật 2D (HTML/SVG chuẩn CAD 2D NB), AutoCAD DXF 2D & BOM CSV
# 7. Kiểm tra an toàn GitHub Updater (so sánh phiên bản & chống path traversal)
# ==============================================================================

require 'minitest/autorun'
require 'fileutils'
require 'json'
require 'rexml/document'

# --- Mock tối thiểu SketchUp Ruby API để chạy kiểm thử dựng 3D thật ---
class Numeric
  def mm
    self.to_f / 25.4
  end

  def to_mm
    self.to_f * 25.4
  end
end

module Geom
  class Point3d
    attr_reader :x, :y, :z
    def initialize(x = 0.0, y = 0.0, z = 0.0)
      @x = x.to_f; @y = y.to_f; @z = z.to_f
    end
  end

  class Vector3d
    attr_reader :x, :y, :z
    def initialize(x = 0.0, y = 0.0, z = 1.0)
      @x = x.to_f; @y = y.to_f; @z = z.to_f
    end
  end

  class Transformation
    attr_reader :origin, :xaxis
    def initialize(origin = Point3d.new, xaxis = Vector3d.new(1, 0, 0))
      @origin = origin
      @xaxis  = xaxis
    end

    def self.translation(vec)
      new(Point3d.new(vec[0], vec[1], vec[2]))
    end

    def self.rotation(_pt, _axis, _angle)
      new
    end

    def *(_other)
      self
    end
  end
end

module Sketchup
  class Layer
    attr_reader :name
    def initialize(name); @name = name; end
  end

  class Layers
    def initialize; @map = {}; end
    def [](name); @map[name]; end
    def add(name); @map[name] ||= Layer.new(name); end
  end

  class Material
    attr_reader :name
    attr_accessor :color, :alpha
    def initialize(name); @name = name; @alpha = 1.0; end
  end

  class Materials
    def initialize; @map = {}; end
    def [](name); @map[name]; end
    def add(name); @map[name] ||= Material.new(name); end
  end

  class Edge
    attr_accessor :hidden
    def initialize; @hidden = false; end
    def valid?; true; end
  end

  class Face
    attr_accessor :material, :back_material, :normal
    attr_reader :edges, :points
    def initialize(pts, edges = [])
      @points = pts
      @edges  = edges
      @normal = Geom::Vector3d.new(0, 0, 1)
      @valid  = true
    end
    def valid?; @valid; end
    def reverse!; @normal = Geom::Vector3d.new(-@normal.x, -@normal.y, -@normal.z); end
    def pushpull(_dist); true; end
    def erase!; @valid = false; end
  end

  class Entities
    include Enumerable
    def initialize; @items = []; end
    def each(&b); @items.each(&b); end
    def clear!; @items.clear; end
    def length; @items.length; end
    def add_group
      g = Group.new
      @items << g
      g
    end
    def add_instance(defn, tr)
      ci = ComponentInstance.new(defn, tr)
      @items << ci
      ci
    end
    def add_face(*args)
      pts = args.length == 1 && args.first.is_a?(Array) ? args.first : args
      return nil if pts.nil? || pts.length < 3
      edges = pts.first.is_a?(Edge) ? pts : Array.new(pts.length) { Edge.new }
      f = Face.new(pts, edges)
      @items << f
      f
    end
    def add_circle(_center, _normal, _radius, segs = 24)
      edges = Array.new(segs) { Edge.new }
      @items.concat(edges)
      edges
    end
  end

  module AttrHolder
    def set_attribute(dict, key, val)
      @attrs ||= {}
      @attrs[dict] ||= {}
      @attrs[dict][key] = val
    end
    def get_attribute(dict, key, default = nil)
      (@attrs && @attrs[dict] && @attrs[dict].key?(key)) ? @attrs[dict][key] : default
    end
  end

  class Group
    include AttrHolder
    attr_accessor :name, :layer
    attr_reader :entities, :transforms
    def initialize
      @name = ''; @entities = Entities.new; @transforms = []
    end
    def transform!(tr); @transforms << tr; end
  end

  class ComponentDefinition
    include AttrHolder
    attr_reader :name, :entities, :instances
    def initialize(name)
      @name = name; @entities = Entities.new; @instances = []
    end
  end

  class ComponentInstance
    include AttrHolder
    attr_accessor :name, :layer, :transformation
    attr_reader :definition
    def initialize(defn, tr)
      @definition = defn; @transformation = tr; @name = defn.name
      defn.instances << self
    end
    def make_unique; self; end
  end

  class Definitions
    def initialize; @map = {}; end
    def [](name); @map[name]; end
    def add(name); @map[name] = ComponentDefinition.new(name); end
  end

  class Selection
    include Enumerable
    def initialize; @items = []; end
    def each(&b); @items.each(&b); end
    def clear; @items.clear; end
    def add(x); @items << x; end
    def to_a; @items.dup; end
  end

  class Model
    attr_reader :layers, :materials, :definitions, :active_entities, :selection
    def initialize
      @layers = Layers.new; @materials = Materials.new; @definitions = Definitions.new
      @active_entities = Entities.new; @selection = Selection.new
    end
    def start_operation(_name, _disable_ui = true); true; end
    def commit_operation; true; end
    def abort_operation; true; end
  end
end

# Load plugin core modules
PLUGIN_SRC = File.expand_path('../src/nb_kitchen_v8', __dir__)
require File.join(PLUGIN_SRC, 'config')
require File.join(PLUGIN_SRC, 'cutout_engine')
require File.join(PLUGIN_SRC, 'geometry_helpers')
require File.join(PLUGIN_SRC, 'cabinet_builder')
require File.join(PLUGIN_SRC, 'bom_calculator')
require File.join(PLUGIN_SRC, 'drawing_2d_svg')
require File.join(PLUGIN_SRC, 'drawing_2d_dxf')
require File.join(PLUGIN_SRC, 'github_updater')

class TestNBKitchenV8 < Minitest::Test
  def test_cutout_engine_multi_items_and_closure_box
    cfg = NBKitchenV8::Config.normalize(
      'code' => 'TD-KHAU',
      'name' => 'Tủ dưới đa khấu & ngăn kéo mở đơn',
      'a00_loai_tu' => 1,
      'b02_so_canh' => 4, # Cánh ngăn kéo mở đơn
      'c01_rong' => 900, 'c02_cao' => 790, 'c03_sau' => 580,
      'c11_cao_chan' => 100,
      'c14_khau_op_go_xa' => 1, 'c15_day_op_xa' => 18, 'c16_cao_op_xa' => 74,
      'k01_vi_tri_khau' => 1, # Sau Trái suốt cao
      'k02_rong_khau' => 180, 'k03_sau_khau' => 180, 'k05_hop_bit_khau' => 1,
      'cutouts' => [
        { 'kind' => 'top_right',     'label' => 'Khấu dầm Trên Phải', 'w' => 160, 'd' => 150, 'h' => 200, 'closure_box' => true },
        { 'kind' => 'round_hole',    'label' => 'Ống nước Ø60',       'panel' => 'hau', 'x' => 450, 'y' => 250, 'dia' => 60 },
        { 'kind' => 'rect_opening',  'label' => 'Ổ cắm điện',         'panel' => 'hau', 'x' => 260, 'y' => 300, 'w' => 120, 'h' => 80 },
        { 'kind' => 'u_notch_panel', 'label' => 'Khấu U ống hồi phải','panel' => 'hoi_phai', 'edge' => 'back', 'x' => 120, 'w' => 100, 'd' => 70 }
      ]
    )

    cu = NBKitchenV8::CutoutEngine.compute(cfg)
    assert_operator cu[:items].length, :>=, 6, 'Phải xử lý đồng thời >= 6 hạng mục khấu'
    assert_equal 1, cu[:panels][:hoi_trai][:outer_loops].length
    assert_operator cu[:panels][:hoi_trai][:outer_loops].first.length, :>=, 6, 'Hồi trái phải có biên dạng đa giác bị khấu (cột + ốp xà)'
    assert_operator cu[:panels][:hoi_phai][:outer_loops].first.length, :>=, 8, 'Hồi phải phải có biên dạng đa giác bị khấu (dầm + ốp xà + khấu U)'
    assert_equal 1, cu[:panels][:hau][:hole_loops].length, 'Hậu phải có 1 lỗ khoét chữ nhật nội bộ'
    assert_equal 1, cu[:panels][:hau][:round_holes].length, 'Hậu phải có 1 lỗ khoét tròn Ø60'
    assert_operator cu[:closure_panels].length, :>=, 5, 'Phải tạo đủ tấm hộp bịt khấu 18mm cho cả 2 vị trí khấu cột & dầm'
    assert_equal 1, cu[:rail_claddings].length, 'Phải có tấm ốp gỗ thanh xà trước'

    # Chân nhựa rơi vào vùng khấu Sau Trái phải tự bị loại bỏ!
    legs = NBKitchenV8::Config.leg_positions(cfg)
    refute legs.any? { |lg| lg[:name] == 'Chan_Sau_Trai' }, 'Chân Sau Trái rơi vào vùng khấu cột phải được tự bỏ'
    assert_equal 3, legs.length
  end

  def test_base_single_drawer_and_upper_flip_doors
    # 1. Tủ dưới ngăn kéo mở đơn (full chiều cao)
    cfg_drw1 = NBKitchenV8::Config.normalize('a00_loai_tu' => 1, 'b02_so_canh' => 4, 'c01_rong' => 600, 'c02_cao' => 790)
    leaves_drw1 = NBKitchenV8::Config.door_leaves(cfg_drw1)
    assert_equal 1, leaves_drw1.length
    assert_equal :drawer, leaves_drw1.first[:kind]
    assert leaves_drw1.first[:single_drawer]
    assert_in_delta 598.0, leaves_drw1.first[:w], 0.1
    assert_in_delta 686.0, leaves_drw1.first[:h], 0.1

    # 2. Tủ dưới ngăn kéo mở đơn có chiều cao riêng + đợt phía trên
    cfg_drw1_half = NBKitchenV8::Config.normalize('a00_loai_tu' => 1, 'b02_so_canh' => 4, 'd07_cao_nk_don' => 280, 'c13_so_dot' => 1)
    leaves_h = NBKitchenV8::Config.door_leaves(cfg_drw1_half)
    shelves_h = NBKitchenV8::Config.shelf_z_positions(cfg_drw1_half)
    assert_in_delta 280.0, leaves_h.first[:h], 0.1
    assert_equal 2, shelves_h.length, 'Ngăn kéo đơn chiều cao riêng phải có đợt ngăn + đợt phía trên'

    # 3. Tủ treo — Cánh lật mở đơn (flip_1)
    cfg_flip1 = NBKitchenV8::Config.normalize('a00_loai_tu' => 2, 'b02_so_canh' => 7, 'c01_rong' => 800, 'c02_cao' => 400, 'c03_sau' => 350)
    leaves_f1 = NBKitchenV8::Config.door_leaves(cfg_flip1)
    assert_equal 1, leaves_f1.length
    assert_equal :flip_single, leaves_f1.first[:kind]

    # 4. Tủ treo — Cánh lật mở đôi Blum Aventos HF (flip_2_blum)
    cfg_blum = NBKitchenV8::Config.normalize('a00_loai_tu' => 2, 'b02_so_canh' => 8, 'c01_rong' => 900, 'c02_cao' => 700, 'c03_sau' => 350)
    leaves_bl = NBKitchenV8::Config.door_leaves(cfg_blum)
    assert_equal 2, leaves_bl.length
    assert_equal [:flip_blum_bot, :flip_blum_top], leaves_bl.map { |l| l[:kind] }

    # 5. Tủ treo — Cánh lật mở đôi Piston 2 tầng (flip_2_piston)
    cfg_pis = NBKitchenV8::Config.normalize('a00_loai_tu' => 2, 'b02_so_canh' => 9, 'c01_rong' => 800, 'c02_cao' => 700, 'c03_sau' => 350)
    leaves_pi = NBKitchenV8::Config.door_leaves(cfg_pis)
    shelves_pi = NBKitchenV8::Config.shelf_z_positions(cfg_pis)
    assert_equal 2, leaves_pi.length
    assert_equal [:flip_piston_bot, :flip_piston_top], leaves_pi.map { |l| l[:kind] }
    assert_equal 1, shelves_pi.length, 'Cánh lật Piston 2 tầng phải tự tạo đợt ngăn tầng ở giữa'

    # 6. Tủ treo — Mở đôi cánh đối xứng (2_door)
    cfg_u2 = NBKitchenV8::Config.normalize('a00_loai_tu' => 2, 'b02_so_canh' => 3, 'c01_rong' => 800, 'c02_cao' => 700)
    leaves_u2 = NBKitchenV8::Config.door_leaves(cfg_u2)
    assert_equal [:swing_left, :swing_right], leaves_u2.map { |l| l[:kind] }
  end

  def test_full_3d_build_and_2d_exports
    model = Sketchup::Model.new

    # Tạo bộ 4 tủ thực tế (Tủ dưới NK mở đơn đa khấu + Tủ treo Blum HF + Tủ treo lật mở đơn + Tủ treo mở đôi cánh)
    i1 = NBKitchenV8::CabinetBuilder.create_cabinet(model, {
      'code' => 'TD-01', 'name' => 'Tủ dưới NK mở đơn (Đa khấu)',
      'a00_loai_tu' => 1, 'b01_loai_canh' => 4, 'b02_so_canh' => 4,
      'c01_rong' => 800, 'c02_cao' => 790, 'c03_sau' => 580,
      'c14_khau_op_go_xa' => 1, 'k01_vi_tri_khau' => 1, 'k02_rong_khau' => 160, 'k03_sau_khau' => 160,
      'd11_goc_mo_canh' => 40,
      'cutouts' => [{ 'kind' => 'round_hole', 'label' => 'Ống nước Ø60', 'panel' => 'hau', 'x' => 450, 'y' => 240, 'dia' => 60 }]
    }, Geom::Transformation.translation([0.mm, 0, 0]))

    i2 = NBKitchenV8::CabinetBuilder.create_cabinet(model, {
      'code' => 'TT-01', 'name' => 'Tủ treo Blum HF (Khấu dầm + Hút mùi)',
      'a00_loai_tu' => 2, 'b01_loai_canh' => 4, 'b02_so_canh' => 8,
      'c01_rong' => 900, 'c02_cao' => 700, 'c03_sau' => 350,
      'k01_vi_tri_khau' => 7, 'k03_sau_khau' => 120, 'k04_cao_khau' => 160,
      'd11_goc_mo_canh' => 35,
      'cutouts' => [{ 'kind' => 'round_hole', 'label' => 'Ống hút mùi Ø150', 'panel' => 'noc', 'x' => 450, 'y' => 140, 'dia' => 150 }]
    }, Geom::Transformation.translation([0.mm, 0, 1450.mm]))

    i3 = NBKitchenV8::CabinetBuilder.create_cabinet(model, {
      'code' => 'TT-02', 'name' => 'Tủ treo cánh lật mở đơn',
      'a00_loai_tu' => 2, 'b01_loai_canh' => 2, 'b02_so_canh' => 7,
      'c01_rong' => 800, 'c02_cao' => 420, 'c03_sau' => 350
    }, Geom::Transformation.translation([900.mm, 0, 1730.mm]))

    i4 = NBKitchenV8::CabinetBuilder.create_cabinet(model, {
      'code' => 'TT-03', 'name' => 'Tủ treo mở đôi cánh',
      'a00_loai_tu' => 2, 'b01_loai_canh' => 1, 'b02_so_canh' => 3,
      'c01_rong' => 800, 'c02_cao' => 700, 'c03_sau' => 350, 'd10_he_ban_le' => 1
    }, Geom::Transformation.translation([1700.mm, 0, 1450.mm]))

    assert NBKitchenV8::CabinetBuilder.nb_cabinet?(i1)
    assert NBKitchenV8::CabinetBuilder.nb_cabinet?(i2)
    assert_operator i1.definition.entities.length, :>, 10
    assert_operator i2.definition.entities.length, :>, 10

    # Cập nhật tại chỗ
    cfg_upd = NBKitchenV8::CabinetBuilder.read_config(i3)
    cfg_upd['c01_rong'] = 850.0
    NBKitchenV8::CabinetBuilder.update_cabinet(model, i3, cfg_upd)
    assert_in_delta 850.0, NBKitchenV8::CabinetBuilder.read_config(i3)['c01_rong'], 0.1

    # Thu thập và xuất Bản vẽ kỹ thuật 2D chuẩn CAD 2D NB
    cabs = NBKitchenV8::CabinetBuilder.collect_cabinets(model)
    assert_equal 4, cabs.length

    html = NBKitchenV8::Drawing2DSvg.generate_document(cabs, {
      'company' => 'KITPRO / NB DESIGN',
      'project' => 'Bếp mẫu NB All-in-One V8',
      'investor' => 'Anh Nam Bùi',
      'templateStyle' => 'workshop_spec',
      'paperSize' => 'A3'
    })
    assert_includes html, 'MẶT BẰNG &amp; MẶT ĐỨNG TỔNG THỂ'
    assert_includes html, 'BVKT THÙNG TỦ #1'
    assert_includes html, 'PHÂN RÃ TẤM HỒI &amp; LỖ KHOAN CNC #1'
    assert_includes html, 'BLUM HF (LẬT ĐÔI)'
    assert_includes html, 'LẬT ĐƠN'
    assert_includes html, 'NGĂN KÉO'
    assert_includes html, 'BẢNG THỐNG KÊ VÁN CẮT (BOM)'

    # Kiểm tra từng thẻ <svg> hợp lệ chuẩn XML!
    svgs = html.scan(/<svg[\s\S]*?<\/svg>/)
    assert_equal 9, svgs.length, 'Phải có 1 trang tổng thể + 4*2 trang chi tiết = 9 trang SVG'
    svgs.each_with_index do |svg_str, idx|
      doc = REXML::Document.new(svg_str)
      assert_equal 'svg', doc.root.name, "SVG trang #{idx + 1} phải hợp lệ XML"
    end

    # Xuất AutoCAD DXF 2D
    dxf = NBKitchenV8::Drawing2DDxf.generate(cabs)
    assert_includes dxf, "AC1009"
    assert_includes dxf, "NB_LO_KHOAN_CNC"
    assert_includes dxf, "NB_KHAU_TU"
    assert_includes dxf, "\r\nCIRCLE\r\n"
    assert_includes dxf, "MAT DUNG (1:1)"
    assert_includes dxf, "HOI TRAI CNC"
    assert dxf.end_with?("EOF\r\n")

    # Xuất BOM CSV
    bom = NBKitchenV8::BomCalculator.calculate(cabs)
    assert_operator bom[:panels].length, :>=, 25
    assert_operator bom[:doors].length, :>=, 6
    assert_operator bom[:hardware]['Bộ tay nâng Blum Aventos HF (bộ)'], :>=, 1
    assert_operator bom[:hardware]['Bộ ray trượt ngăn kéo giảm chấn (cặp)'], :>=, 1
    csv = NBKitchenV8::BomCalculator.to_csv(bom, 'Bếp mẫu NB')
    assert csv.start_with?("\uFEFF"), 'CSV phải có UTF-8 BOM cho Excel tiếng Việt'
    assert_includes csv, 'BẢNG BÓC CÁNH TỦ'
  end

  def test_github_updater_security_and_versioning
    assert_equal 1,  NBKitchenV8::GitHubUpdater.compare_versions('8.1.0', '8.0.0')
    assert_equal 0,  NBKitchenV8::GitHubUpdater.compare_versions('8.0.0', '8.0.0')
    assert_equal -1, NBKitchenV8::GitHubUpdater.compare_versions('7.9.9', '8.0.0')

    assert_raises(RuntimeError) { NBKitchenV8::GitHubUpdater.validate_safe_rel_path!('../evil.rb') }
    assert_raises(RuntimeError) { NBKitchenV8::GitHubUpdater.validate_safe_rel_path!('/etc/passwd') }
    assert_raises(RuntimeError) { NBKitchenV8::GitHubUpdater.validate_safe_rel_path!('other_plugin/x.rb') }
    NBKitchenV8::GitHubUpdater.validate_safe_rel_path!('nb_kitchen_v8.rb')
    NBKitchenV8::GitHubUpdater.validate_safe_rel_path!('nb_kitchen_v8/ui/panel.html')
  end
end
