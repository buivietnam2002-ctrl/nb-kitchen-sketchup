# frozen_string_literal: true
# ==============================================================================
# Comprehensive Headless Mock-SketchUp Test Suite for NB_TuBep_Pro (V46.5 -> V47.0)
# Tests:
#   - All 7 carcass joinery cases (m03_ket_cau = 1..7) across Base / Wall / Tall
#   - Exact 3D panel adjacency / gap detection (catching ket_cau==7 Noc_Tu gap, etc.)
#   - All 8 door systems (n01_loai_canh = 0..8), Wood Shaker/3D/LL1D/Alu C/J,
#     Glass CK53 / CK20 / BoVien / CNC53 / Square20, Moldings & Cladding
#   - All 5 module types (Standard, Corner L/45/Blind, Appliance, Wine)
#   - Cutout Engine (multi-cutout, corner/mid/beam/bottom/full-width, infills, legs, rails)
#   - New V47.0 doors: Base single drawer (n06=12), 1-door right (n06=13),
#     Pull-out accessories single front (n06=7 pk_loai=3,4,5),
#     Upper double/single flip/Blum HF/2-tier Piston (n06=2,8,9,14) + CNC hinge cups
#   - NB Dim Tu Pro & CAD 2D NB Drawing Exporter (HTML/SVG, DXF, CSV)
# ==============================================================================

require 'minitest/autorun'
require 'json'
require 'rexml/document'

# ---------------- 1. HEADLESS SKETCHUP RUBY API MOCK ----------------
class Numeric
  def mm; self.to_f / 25.4; end
  def to_mm; self.to_f * 25.4; end
  def degrees; self.to_f * Math::PI / 180.0; end
  def radians; self.to_f * 180.0 / Math::PI; end
end

module Geom
  class Vector3d
    attr_accessor :x, :y, :z
    def initialize(x = 0.0, y = 0.0, z = 0.0)
      if x.is_a?(Array)
        @x, @y, @z = x[0].to_f, x[1].to_f, x[2].to_f
      elsif x.is_a?(Vector3d)
        @x, @y, @z = x.x, x.y, x.z
      else
        @x, @y, @z = x.to_f, y.to_f, z.to_f
      end
    end
    def length; Math.sqrt(@x*@x + @y*@y + @z*@z); end
    def normalize
      l = length
      l > 1e-12 ? Vector3d.new(@x / l, @y / l, @z / l) : Vector3d.new(0, 0, 1)
    end
    def dot(o); @x * o.x + @y * o.y + @z * o.z; end
    def cross(o); Vector3d.new(@y*o.z - @z*o.y, @z*o.x - @x*o.z, @x*o.y - @y*o.x); end
    def angle_between(o)
      l1 = length; l2 = o.length
      return 0.0 if l1 < 1e-12 || l2 < 1e-12
      c = [[dot(o) / (l1 * l2), -1.0].max, 1.0].min
      Math.acos(c)
    end
    def transform(tr)
      m = tr.to_a
      Vector3d.new(
        m[0]*@x + m[4]*@y + m[8]*@z,
        m[1]*@x + m[5]*@y + m[9]*@z,
        m[2]*@x + m[6]*@y + m[10]*@z
      )
    end
    def to_a; [@x, @y, @z]; end
  end

  class Point3d
    attr_accessor :x, :y, :z
    def initialize(x = 0.0, y = 0.0, z = 0.0)
      if x.is_a?(Array)
        @x, @y, @z = x[0].to_f, x[1].to_f, x[2].to_f
      elsif x.is_a?(Point3d)
        @x, @y, @z = x.x, x.y, x.z
      else
        @x, @y, @z = x.to_f, y.to_f, z.to_f
      end
    end
    def -(o); Vector3d.new(@x - o.x, @y - o.y, @z - o.z); end
    def +(v); Point3d.new(@x + v.x, @y + v.y, @z + v.z); end
    def distance(o); Math.sqrt((@x - o.x)**2 + (@y - o.y)**2 + (@z - o.z)**2); end
    def transform(tr)
      m = tr.to_a
      Point3d.new(
        m[0]*@x + m[4]*@y + m[8]*@z  + m[12],
        m[1]*@x + m[5]*@y + m[9]*@z  + m[13],
        m[2]*@x + m[6]*@y + m[10]*@z + m[14]
      )
    end
    def to_a; [@x, @y, @z]; end
  end

  class BoundingBox
    attr_reader :min, :max
    def initialize
      @empty = true
      @min = Point3d.new(0, 0, 0)
      @max = Point3d.new(0, 0, 0)
    end
    def empty?; @empty; end
    def add(pt_or_bb)
      if pt_or_bb.is_a?(BoundingBox)
        return self if pt_or_bb.empty?
        add(pt_or_bb.min); add(pt_or_bb.max)
      elsif pt_or_bb.is_a?(Array) && pt_or_bb.first.is_a?(Point3d)
        pt_or_bb.each { |p| add(p) }
      else
        p = pt_or_bb.is_a?(Point3d) ? pt_or_bb : Point3d.new(pt_or_bb)
        if @empty
          @min = Point3d.new(p.x, p.y, p.z)
          @max = Point3d.new(p.x, p.y, p.z)
          @empty = false
        else
          @min.x = p.x if p.x < @min.x; @min.y = p.y if p.y < @min.y; @min.z = p.z if p.z < @min.z
          @max.x = p.x if p.x > @max.x; @max.y = p.y if p.y > @max.y; @max.z = p.z if p.z > @max.z
        end
      end
      self
    end
    def center
      Point3d.new((@min.x + @max.x) * 0.5, (@min.y + @max.y) * 0.5, (@min.z + @max.z) * 0.5)
    end
    def width; @max.x - @min.x; end
    def height; @max.y - @min.y; end
    def depth; @max.z - @min.z; end
  end

  class Transformation
    attr_reader :m
    def initialize(mat = nil)
      @m = mat ? mat.map(&:to_f) : [1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1].map(&:to_f)
    end
    def to_a; @m; end
    def origin; Point3d.new(@m[12], @m[13], @m[14]); end
    def xaxis; Vector3d.new(@m[0], @m[1], @m[2]); end
    def yaxis; Vector3d.new(@m[4], @m[5], @m[6]); end
    def zaxis; Vector3d.new(@m[8], @m[9], @m[10]); end
    def self.new(*args)
      return super(args[0]) if args.size == 1 && args[0].is_a?(Array) && args[0].size == 16
      return translation(args[0]) if args.size == 1
      super()
    end
    def self.translation(v)
      v = v.is_a?(Array) ? v : [v.x, v.y, v.z]
      allocate.tap { |t| t.send(:initialize, [1,0,0,0, 0,1,0,0, 0,0,1,0, v[0],v[1],v[2],1]) }
    end
    def self.axes(org, xv, yv, zv)
      allocate.tap do |t|
        t.send(:initialize, [
          xv.x, xv.y, xv.z, 0,
          yv.x, yv.y, yv.z, 0,
          zv.x, zv.y, zv.z, 0,
          org.x, org.y, org.z, 1
        ])
      end
    end
    def self.rotation(pt, axis, angle)
      p0 = Point3d.new(pt)
      u  = Vector3d.new(axis).normalize
      c  = Math.cos(angle); s = Math.sin(angle); t = 1.0 - c
      x, y, z = u.x, u.y, u.z
      r = allocate.tap do |tr|
        tr.send(:initialize, [
          t*x*x + c,   t*x*y + s*z, t*x*z - s*y, 0,
          t*x*y - s*z, t*y*y + c,   t*y*z + s*x, 0,
          t*x*z + s*y, t*y*z - s*x, t*z*z + c,   0,
          0,           0,           0,           1
        ])
      end
      translation([p0.x, p0.y, p0.z]) * r * translation([-p0.x, -p0.y, -p0.z])
    end
    def *(other)
      a = @m; b = other.m
      out = Array.new(16, 0.0)
      4.times do |col|
        4.times do |row|
          sum = 0.0
          4.times { |k| sum += a[k*4 + row] * b[col*4 + k] }
          out[col*4 + row] = sum
        end
      end
      self.class.allocate.tap { |t| t.send(:initialize, out) }
    end
  end

  class PolygonMesh
    attr_reader :points, :polygons
    def initialize(_np = 0, _nf = 0)
      @points = []
      @polygons = []
    end
    def add_point(pt)
      @points << Point3d.new(pt)
      @points.size
    end
    def add_polygon(*idxs)
      @polygons << idxs.flatten
      @polygons.size
    end
  end
end

module Sketchup
  module Http
    GET = "GET"
    class Request
      attr_accessor :headers
      def initialize(url, method = GET); @url = url; @method = method; end
      def start; end
    end
  end

  class SelectionObserver; end
  class ModelObserver; end
  class ToolsObserver; end
  class AppObserver; end

  class Color
    attr_reader :red, :green, :blue, :alpha
    def initialize(*args)
      if args.size == 1 && args[0].is_a?(String)
        s = args[0].sub("#", "")
        @red   = s[0..1].to_i(16)
        @green = s[2..3].to_i(16)
        @blue  = s[4..5].to_i(16)
        @alpha = 255
      else
        @red, @green, @blue = args[0].to_i, args[1].to_i, args[2].to_i
        @alpha = (args[3] || 255).to_i
      end
    end
  end

  class Layer
    attr_accessor :name, :visible
    def initialize(n); @name = n; @visible = true; end
    def visible?; @visible; end
  end

  class Layers
    include Enumerable
    def initialize; @map = {}; end
    def [](n); @map[n]; end
    def add(n); @map[n] ||= Layer.new(n); end
    def each(&b); @map.values.each(&b); end
  end

  class Material
    attr_accessor :name, :color, :alpha
    def initialize(n); @name = n; @color = Color.new(200, 200, 200); @alpha = 1.0; end
  end

  class Materials
    include Enumerable
    def initialize; @map = {}; end
    def [](n); @map[n]; end
    def add(n); @map[n] ||= Material.new(n); end
    def each(&b); @map.values.each(&b); end
  end

  class Entity
    attr_accessor :layer, :material, :back_material
    def initialize; @attrs = {}; @valid = true; end
    def valid?; @valid; end
    def erase!; @valid = false; end
    def persistent_id; object_id; end
    def get_attribute(dict, key, default = nil)
      (@attrs[dict] && @attrs[dict].key?(key)) ? @attrs[dict][key] : default
    end
    def set_attribute(dict, key, val)
      (@attrs[dict] ||= {})[key] = val
    end
  end

  class Vertex
    attr_reader :position
    def initialize(pt); @position = Geom::Point3d.new(pt); end
  end

  class Edge < Entity
    attr_accessor :soft, :smooth, :hidden
    attr_reader :start, :end, :faces
    def initialize(p1, p2)
      super()
      @start = Vertex.new(p1); @end = Vertex.new(p2)
      @faces = []
    end
    def vertices; [@start, @end]; end
  end

  class Loop
    attr_reader :edges
    def initialize(edges); @edges = edges; end
  end

  class Face < Entity
    PointInside = 1
    PointOutside = 16
    attr_reader :pts, :edges, :loops
    def initialize(pts, edges, parent_ents)
      super()
      @pts = pts.map { |p| Geom::Point3d.new(p) }
      @edges = edges
      @loops = [Loop.new(edges)]
      @parent_ents = parent_ents
      @reversed = false
      edges.each { |e| e.faces << self }
    end
    def outer_loop; @loops.first; end
    def normal
      return Geom::Vector3d.new(0, 0, 1) if @pts.size < 3
      v1 = @pts[1] - @pts[0]
      v2 = @pts[2] - @pts[0]
      n = v1.cross(v2).normalize
      @reversed ? Geom::Vector3d.new(-n.x, -n.y, -n.z) : n
    end
    def reverse!; @reversed = !@reversed; self; end
    def bounds
      bb = Geom::BoundingBox.new
      @pts.each { |p| bb.add(p) }
      bb
    end
    def classify_point(pt)
      p = Geom::Point3d.new(pt)
      bb = bounds
      eps = 1e-4
      in_x = (bb.width < eps) ? (p.x - bb.min.x).abs < 0.05 : (p.x > bb.min.x - eps && p.x < bb.max.x + eps)
      in_y = (bb.height < eps) ? (p.y - bb.min.y).abs < 0.05 : (p.y > bb.min.y - eps && p.y < bb.max.y + eps)
      in_z = (bb.depth < eps) ? (p.z - bb.min.z).abs < 0.05 : (p.z > bb.min.z - eps && p.z < bb.max.z + eps)
      (in_x && in_y && in_z) ? PointInside : PointOutside
    end
    def pushpull(dist)
      return if dist.to_f.abs < 1e-9
      n = normal
      vec = Geom::Vector3d.new(n.x * dist, n.y * dist, n.z * dist)
      pts2 = @pts.map { |p| p + vec }
      @parent_ents.add_face(pts2)
      @pts.size.times do |i|
        j = (i + 1) % @pts.size
        @parent_ents.add_face([@pts[i], @pts[j], pts2[j], pts2[i]])
      end
    end
  end

  class Dimension < Entity
    ARROW_SLASH = 1; ARROW_CLOSED = 2; ARROW_DOT = 3
    attr_accessor :arrow_type, :aligned_text_position, :text
    attr_reader :p1, :p2, :offset
    def initialize(p1, p2, off); super(); @p1 = p1; @p2 = p2; @offset = off; end
  end
  class DimensionLinear < Dimension
    TEXT_ABOVE = 1
  end
  class Text < Entity
    attr_accessor :text, :point, :vector
    def initialize(t, pt, v); super(); @text = t; @point = pt; @vector = v; end
  end

  class Entities
    include Enumerable
    def initialize; @list = []; end
    def each(&b); @list.each(&b); end
    def clear!; @list.clear; end
    def size; @list.size; end
    def add_group
      g = Group.new
      @list << g
      g
    end
    def add_instance(defn, tr)
      inst = ComponentInstance.new(defn, tr)
      @list << inst
      inst
    end
    def add_line(p1, p2)
      e = Edge.new(p1, p2)
      @list << e
      e
    end
    def add_circle(center, normal_v, radius, segs = 24)
      c = Geom::Point3d.new(center)
      n = Geom::Vector3d.new(normal_v).normalize
      ref = (n.z.abs < 0.9) ? Geom::Vector3d.new(0, 0, 1) : Geom::Vector3d.new(1, 0, 0)
      u = n.cross(ref).normalize
      v = n.cross(u).normalize
      pts = (0...segs).map do |i|
        a = 2.0 * Math::PI * i / segs.to_f
        Geom::Point3d.new(
          c.x + radius * (Math.cos(a) * u.x + Math.sin(a) * v.x),
          c.y + radius * (Math.cos(a) * u.y + Math.sin(a) * v.y),
          c.z + radius * (Math.cos(a) * u.z + Math.sin(a) * v.z)
        )
      end
      edges = segs.times.map { |i| add_line(pts[i], pts[(i + 1) % segs]) }
      @list << Face.new(pts, edges, self)
      edges
    end
    def add_face(*args)
      arr = (args.size == 1 && args[0].is_a?(Array)) ? args[0] : args
      return nil if arr.nil? || arr.size < 3
      if arr.first.is_a?(Edge)
        pts = arr.map { |e| e.start.position }
        f = Face.new(pts, arr, self)
        @list << f
        return f
      end
      pts = arr.map { |p| Geom::Point3d.new(p) }
      edges = pts.size.times.map { |i| add_line(pts[i], pts[(i + 1) % pts.size]) }
      f = Face.new(pts, edges, self)
      @list << f
      f
    end
    def fill_from_mesh(pm, _smooth = true, _flags = 0)
      pm.polygons.each do |idxs|
        pts = idxs.map { |idx| pm.points[idx.abs - 1] }.compact
        add_face(pts) if pts.size >= 3
      end
    end
    def add_dimension_linear(p1, p2, off)
      d = DimensionLinear.new(p1, p2, off)
      @list << d
      d
    end
    def add_text(txt, pt, vec)
      t = Text.new(txt, pt, vec)
      @list << t
      t
    end
    def bounds
      bb = Geom::BoundingBox.new
      @list.each do |e|
        next unless e.valid?
        if e.is_a?(Face)
          bb.add(e.bounds)
        elsif e.is_a?(Edge)
          bb.add(e.start.position); bb.add(e.end.position)
        elsif e.is_a?(Group) || e.is_a?(ComponentInstance)
          bb.add(e.bounds)
        end
      end
      bb
    end
  end

  class Group < Entity
    attr_accessor :name, :transformation
    attr_reader :entities
    def initialize
      super()
      @name = ""
      @entities = Entities.new
      @transformation = Geom::Transformation.new
    end
    def bounds
      lb = @entities.bounds
      return lb if lb.empty?
      bb = Geom::BoundingBox.new
      [lb.min.x, lb.max.x].each do |x|
        [lb.min.y, lb.max.y].each do |y|
          [lb.min.z, lb.max.z].each do |z|
            bb.add(Geom::Point3d.new(x, y, z).transform(@transformation))
          end
        end
      end
      bb
    end
  end

  class ComponentDefinition < Entity
    attr_accessor :name
    attr_reader :entities, :instances
    def initialize(name); super(); @name = name; @entities = Entities.new; @instances = []; end
    def count_instances; @instances.size; end
  end

  class ComponentInstance < Entity
    attr_accessor :name, :transformation, :definition
    def initialize(defn, tr)
      super()
      @definition = defn
      @transformation = tr || Geom::Transformation.new
      @name = ""
      defn.instances << self
    end
    def make_unique; self; end
    def bounds
      lb = @definition.entities.bounds
      return lb if lb.empty?
      bb = Geom::BoundingBox.new
      [lb.min.x, lb.max.x].each do |x|
        [lb.min.y, lb.max.y].each do |y|
          [lb.min.z, lb.max.z].each do |z|
            bb.add(Geom::Point3d.new(x, y, z).transform(@transformation))
          end
        end
      end
      bb
    end
  end

  class DefinitionList
    include Enumerable
    def initialize; @list = []; end
    def add(name); d = ComponentDefinition.new(name); @list << d; d; end
    def each(&b); @list.each(&b); end
  end

  class Selection
    include Enumerable
    def initialize; @items = []; end
    def clear; @items.clear; end
    def add(x); @items << x unless @items.include?(x); end
    def each(&b); @items.each(&b); end
    def add_observer(_o); end
    def remove_observer(_o); end
  end

  class Tools
    def add_observer(_o); end
    def remove_observer(_o); end
  end

  class Model
    attr_reader :layers, :materials, :definitions, :active_entities, :selection, :tools
    attr_accessor :path
    def initialize
      @layers = Layers.new
      @materials = Materials.new
      @definitions = DefinitionList.new
      @active_entities = Entities.new
      @selection = Selection.new
      @tools = Tools.new
      @path = ""
    end
    def start_operation(*_args); true; end
    def commit_operation; true; end
    def abort_operation; true; end
    def add_observer(_o); end
    def remove_observer(_o); end
  end

  @prefs = {}
  @model = Model.new
  class << self
    def active_model; @model; end
    def reset_model!; @model = Model.new; end
    def read_default(sec, key, default = nil)
      (@prefs[sec] && @prefs[sec].key?(key)) ? @prefs[sec][key] : default
    end
    def write_default(sec, key, val)
      (@prefs[sec] ||= {})[key] = val
    end
    def add_observer(_o); end
    def remove_observer(_o); end
  end
end

module UI
  class Command
    attr_accessor :tooltip, :status_bar_text, :small_icon, :large_icon
    def initialize(name, &b); @name = name; @blk = b; end
  end
  class Toolbar
    attr_reader :items
    def initialize(name); @name = name; @items = []; end
    def add_item(cmd); @items << cmd; end
    def restore; end
  end
  class Menu
    def initialize(name); @name = name; end
    def add_submenu(name); Menu.new(name); end
    def add_item(_cmd); end
    def add_separator; end
  end
  class HtmlDialog
    STYLE_DIALOG = 1
    def initialize(_opts = {}); @visible = false; @cbs = {}; end
    def set_file(_p); end
    def add_action_callback(n, &b); @cbs[n] = b; end
    def show; @visible = true; end
    def visible?; @visible; end
    def close; @visible = false; end
    def bring_to_front; end
    def execute_script(_js); end
  end
  class << self
    def menu(name); Menu.new(name); end
    def add_context_menu_handler(&b); end
    def start_timer(_sec, _rep, &b); end
    def messagebox(_msg); end
    def savepanel(*_args); nil; end
    def openURL(_url); true; end
  end
end

$loaded_files = {}
def file_loaded?(f); !!$loaded_files[f]; end
def file_loaded(f); $loaded_files[f] = true; end

# Load the actual plugin!
REPO_ROOT = File.expand_path("..", __dir__)
require File.join(REPO_ROOT, "nb_tu_bep_pro", "main.rb")

class TestNBTuBepPro < Minitest::Test
  def setup
    Sketchup.reset_model!
  end

  def build_cab(overrides = {})
    model = Sketchup.active_model
    defn  = model.definitions.add("TestCab")
    inst  = model.active_entities.add_instance(defn, Geom::Transformation.new)
    cfg   = NB_TuBep_Pro::DEFAULTS.merge(overrides)
    NB_TuBep_Pro.rebuild_cabinet(inst, cfg)
    [inst, cfg]
  end

  def find_part(inst, name)
    inst.definition.entities.grep(Sketchup::Group).find { |g| g.valid? && g.name == name }
  end

  def find_parts(inst, prefix)
    inst.definition.entities.grep(Sketchup::Group).select { |g| g.valid? && g.name.start_with?(prefix) }
  end

  def bbox_mm(grp)
    b = grp.bounds
    {
      x0: b.min.x.to_mm.round(2), x1: b.max.x.to_mm.round(2),
      y0: b.min.y.to_mm.round(2), y1: b.max.y.to_mm.round(2),
      z0: b.min.z.to_mm.round(2), z1: b.max.z.to_mm.round(2)
    }
  end

  # ---------------- CARCASS JOINERY CASES 1..7 ----------------
  def test_all_7_carcass_joinery_cases_base_and_wall
    (1..7).each do |kc|
      # Base cabinet with top enclosed (m04_so_xa = 3)
      inst, _cfg = build_cab("a02_he_tu" => 1, "m03_ket_cau" => kc, "m04_so_xa" => 3, "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0)
      ht = find_part(inst, "Hoi_Trai")
      hp = find_part(inst, "Hoi_Phai")
      dy = find_part(inst, "Day_Tu")
      nc = find_part(inst, "Noc_Tu")
      refute_nil ht, "kc=#{kc} missing Hoi_Trai"
      refute_nil hp, "kc=#{kc} missing Hoi_Phai"
      refute_nil dy, "kc=#{kc} missing Day_Tu"
      refute_nil nc, "kc=#{kc} missing Noc_Tu"

      b_dy = bbox_mm(dy)
      b_nc = bbox_mm(nc)
      b_ht = bbox_mm(ht)

      # Verify ket_cau == 7 (Day phu het: Day AND Noc MUST reach back saupb=600 so there's NO 18x18 gap above Hau_Tu!)
      if kc == 7
        ha = find_part(inst, "Hau_Tu")
        b_ha = bbox_mm(ha)
        assert_in_delta 600.0, b_dy[:y1], 0.2, "kc=7 Day_Tu must cover Hau_Tu to saupb=600"
        assert_in_delta 600.0, b_nc[:y1], 0.2, "kc=7 Noc_Tu must cover Hau_Tu to saupb=600 (no top-rear gap!)"
        assert_in_delta b_dy[:z1], b_ha[:z0], 0.2, "kc=7 Hau_Tu bottom meets Day_Tu top"
        assert_in_delta b_nc[:z0], b_ha[:z1], 0.2, "kc=7 Hau_Tu top meets Noc_Tu bottom"
      elsif [2, 5].include?(kc)
        ha = find_part(inst, "Hau_Tu")
        b_ha = bbox_mm(ha)
        assert_in_delta 0.0, b_ha[:x0], 0.2, "kc=#{kc} Hau_Tu covers Hoi_Trai"
        assert_in_delta 800.0, b_ha[:x1], 0.2, "kc=#{kc} Hau_Tu covers Hoi_Phai"
        assert_in_delta b_ha[:y0], b_ht[:y1], 0.2, "kc=#{kc} Hoi meets Hau front face"
      elsif kc == 6
        assert find_part(inst, "Hau_Xa_Tren"), "kc=6 must have Hau_Xa_Tren"
        assert find_part(inst, "Hau_Xa_Duoi"), "kc=6 must have Hau_Xa_Duoi"
      end
    end
  end

  def test_wall_cabinet_bottom_removal_modes
    (0..3).each do |bd|
      inst, _cfg = build_cab("a02_he_tu" => 2, "leny" => 350.0, "lenz" => 700.0, "m08_bo_day_treo" => bd)
      if bd == 0
        assert find_part(inst, "Day_Tu"), "bd=0 must have Day_Tu"
      else
        assert_nil find_part(inst, "Day_Tu"), "bd=#{bd} must remove Day_Tu"
      end
      assert find_part(inst, "Noc_Tu"), "Wall cabinet always has Noc_Tu"
    end
  end

  # ---------------- ALL 8 V46.5 DOOR SYSTEMS & PROFILES ----------------
  def test_all_v46_5_door_systems_and_wood_profiles
    # Test all n01_loai_canh 0..8
    (0..8).each do |lc|
      inst, _cfg = build_cab("n01_loai_canh" => lc, "n06_kieu_mo" => 2)
      if lc == 0
        assert_nil find_part(inst, "Canh_Trai")
      else
        assert find_part(inst, "Canh_Trai"), "lc=#{lc} missing Canh_Trai"
        assert find_part(inst, "Canh_Phai"), "lc=#{lc} missing Canh_Phai"
      end
    end

    # Test An Cuong Shaker, 3D Fluted, Diamond, Luxform, and LL 1D handles
    %w[solid glass_wood shaker_skd_s shaker_skd_c shaker_skd_o shaker_skd_d 3d_3d01 3d_3d03 3d_3d07 3d_3d13 3d_3d18 3d_3d19].each do |bd|
      %w[bevel_k j_direct u_direct z_direct uj_direct uju_direct alu_c alu_j standard].each do |tay|
        inst, _cfg = build_cab("n01_loai_canh" => 1, "w05_bien_dang" => bd, "w07_tay_go" => tay, "n06_kieu_mo" => 2)
        assert find_part(inst, "Canh_Trai"), "Wood door bd=#{bd} tay=#{tay} failed"
      end
    end

    # Test Glass handles: CK53 (C, J, Push, CNC53), CK20 (Square20, Bevel20, Push), BoVien
    [3, 4, 5, 6].each do |tn|
      inst, _cfg = build_cab("n01_loai_canh" => 4, "n02_tay_nam" => tn, "n06_kieu_mo" => 2)
      assert find_part(inst, "Canh_Trai"), "CK53 tn=#{tn} failed"
    end
    [0, 1, 2].each do |t20|
      inst, _cfg = build_cab("n01_loai_canh" => 3, "n18_tay_ck20" => t20, "n06_kieu_mo" => 2)
      assert find_part(inst, "Canh_Trai"), "CK20 t20=#{t20} failed"
    end
  end

  # ---------------- ALL 5 MODULE TYPES ----------------
  def test_all_5_module_types
    # Corner L, 45, Blind (Base & Wall)
    [2, 3].each do |lm|
      [1, 2, 3].each do |gk|
        [1, 2].each do |gh|
          inst, _cfg = build_cab("u01_loai_mod" => lm, "a02_he_tu" => (lm == 3 ? 2 : 1), "u02_goc_kieu" => gk, "u05_goc_huong" => gh, "lenx" => 1000.0, "leny" => (gk == 3 ? 600.0 : 900.0), "lenz" => (lm == 3 ? 700.0 : 840.0), "m03_ket_cau" => 7)
          assert inst.definition.entities.size > 0, "Corner lm=#{lm} gk=#{gk} gh=#{gh} empty"
        end
      end
    end

    # Appliance (1=Oven, 2=Oven+MW, 3=Fridge, 4=Dishwasher)
    (1..4).each do |tb|
      inst, _cfg = build_cab("u01_loai_mod" => 4, "a02_he_tu" => (tb == 4 ? 1 : 3), "u06_tb_kieu" => tb, "lenx" => (tb == 3 ? 950.0 : 600.0), "lenz" => (tb == 4 ? 840.0 : 2160.0), "m03_ket_cau" => 7)
      assert inst.definition.entities.size > 0, "Appliance tb=#{tb} empty"
      if tb == 1 || tb == 2
        nc = find_part(inst, "Noc_Tu")
        assert_in_delta 600.0, bbox_mm(nc)[:y1], 0.2, "Appliance tb=#{tb} kc=7 Noc_Tu must cover Hau_Tu to 600"
      end
    end

    # Wine cabinet (1..3)
    (1..3).each do |rk|
      inst, _cfg = build_cab("u01_loai_mod" => 5, "a02_he_tu" => 3, "u11_ruou_kieu" => rk, "lenx" => 800.0, "lenz" => 2160.0)
      assert inst.definition.entities.size > 0, "Wine rk=#{rk} empty"
    end
  end

  # ---------------- MULTI-CUTOUT ENGINE (V47.0) ----------------
  def test_multi_cutout_simultaneous_clusters_legs_rails_and_shelves
    # Simultaneous: Left column (sync_id="c1") + Top-right beam (sync_id="b1") + Bottom-right plinth (sync_id="p1")
    holes = [
      { "vt" => "day",      "hinh" => "notch", "goc" => "tl", "w" => 150, "h" => 150, "sync_id" => "c1", "infill" => 1 },
      { "vt" => "noc",      "hinh" => "notch", "goc" => "tl", "w" => 150, "h" => 150, "sync_id" => "c1", "infill" => 1 },
      { "vt" => "hau",      "hinh" => "notch", "goc" => "tl", "w" => 150, "h" => 740, "sync_id" => "c1", "infill" => 1 },
      { "vt" => "hoi_trai", "hinh" => "notch", "goc" => "tr", "w" => 150, "h" => 740, "sync_id" => "c1", "infill" => 1 },
      { "vt" => "noc",      "hinh" => "notch", "goc" => "tr", "w" => 140, "h" => 120, "sync_id" => "b1", "infill" => 1 },
      { "vt" => "hau",      "hinh" => "notch", "goc" => "tr", "w" => 140, "h" => 120, "sync_id" => "b1", "infill" => 1 },
      { "vt" => "hoi_phai", "hinh" => "notch", "goc" => "tr", "w" => 120, "h" => 120, "sync_id" => "b1", "infill" => 1 },
      { "vt" => "day",      "hinh" => "notch", "goc" => "tr", "w" => 130, "h" => 110, "sync_id" => "p1", "infill" => 1 },
      { "vt" => "hau",      "hinh" => "notch", "goc" => "br", "w" => 130, "h" => 110, "sync_id" => "p1", "infill" => 1 },
      { "vt" => "hoi_phai", "hinh" => "notch", "goc" => "br", "w" => 110, "h" => 110, "sync_id" => "p1", "infill" => 1 }
    ]
    inst, _cfg = build_cab(
      "a02_he_tu" => 1, "m03_ket_cau" => 4, "m04_so_xa" => 3, "m05_so_dot" => 1,
      "lenx" => 900.0, "leny" => 600.0, "lenz" => 840.0, "m01_cao_chan" => 100.0,
      "k01_khoet_lo" => JSON.generate(holes)
    )
    # Must infer 3 distinct cutout regions and generate infill panels for all 3!
    infills = inst.definition.entities.grep(Sketchup::Group).select { |g| g.name.include?("Khau") }
    assert infills.size >= 6, "Expected multi-cluster infill panels for column + beam + plinth, got #{infills.map(&:name)}"

    # Plastic legs must NOT sit inside rear cutout zones!
    legs = find_parts(inst, "Chan_")
    assert legs.size >= 2, "Expected surviving/relocated plastic legs"
    legs.each do |lg|
      b = bbox_mm(lg)
      cy = (b[:y0] + b[:y1]) * 0.5
      cx = (b[:x0] + b[:x1]) * 0.5
      in_left_col = (cx < 150.0 && cy > 450.0)
      in_right_plinth = (cx > 770.0 && cy > 490.0)
      refute in_left_col, "Plastic leg collided with left column cutout at (#{cx}, #{cy})"
      refute in_right_plinth, "Plastic leg collided with right bottom plinth cutout at (#{cx}, #{cy})"
    end

    # Full-width top beam on kc=6 (must trim Hau_Xa_Tren)
    full_beam = [
      { "vt" => "noc",      "hinh" => "notch", "goc" => "tl", "w" => 800, "h" => 120, "sync_id" => "bf1", "infill" => 1 },
      { "vt" => "hau",      "hinh" => "notch", "goc" => "tl", "w" => 764, "h" => 120, "sync_id" => "bf1", "infill" => 1 },
      { "vt" => "hoi_trai", "hinh" => "notch", "goc" => "tr", "w" => 120, "h" => 120, "sync_id" => "bf1", "infill" => 1 },
      { "vt" => "hoi_phai", "hinh" => "notch", "goc" => "tr", "w" => 120, "h" => 120, "sync_id" => "bf1", "infill" => 1 }
    ]
    inst_kc6, _ = build_cab("a02_he_tu" => 1, "m03_ket_cau" => 6, "m05_so_dot" => 1, "k01_khoet_lo" => JSON.generate(full_beam))
    refute_empty find_parts(inst_kc6, "Noc_Khau_Dam_"), "Full-width beam infill Noc_Khau_Dam_* missing"
    refute_empty find_parts(inst_kc6, "Hau_Khau_Dam_"), "Full-width beam infill Hau_Khau_Dam_* missing"
    assert_nil find_part(inst_kc6, "Hau_Xa_Tren"), "kc=6 Hau_Xa_Tren must be trimmed away by full-width top beam"
    refute_nil find_part(inst_kc6, "Hau_Xa_Duoi"), "kc=6 Hau_Xa_Duoi must remain intact"

    # Wall cabinet bo_day_treo == 2 with bottom notch (must trim rear bottom rail)
    inst_wall_bd, _ = build_cab("a02_he_tu" => 2, "leny" => 350.0, "lenz" => 700.0, "m08_bo_day_treo" => 2, "k01_khoet_lo" => JSON.generate([
      { "vt" => "hau", "hinh" => "notch", "goc" => "bl", "w" => 160, "h" => 140, "sync_id" => "wb1", "infill" => 1 },
      { "vt" => "hoi_trai", "hinh" => "notch", "goc" => "br", "w" => 100, "h" => 140, "sync_id" => "wb1", "infill" => 1 }
    ]))
    assert inst_wall_bd.definition.entities.size > 0
  end

  # ---------------- BASE SINGLE DRAWER, 1-DOOR RIGHT & PULL-OUT PK (V47.0) ----------------
  def test_base_single_drawer_full_and_partial_plus_right_door_and_pullout_pk
    # 1. Full-height single pull-out drawer (n06 = 12, n10_nk_t1 = 0)
    inst_full, _ = build_cab("a02_he_tu" => 1, "n01_loai_canh" => 1, "n06_kieu_mo" => 12, "n10_nk_t1" => 0.0, "lenx" => 600.0, "lenz" => 840.0)
    c1 = find_part(inst_full, "Canh_NK1")
    h1 = find_part(inst_full, "Hop_NK1")
    refute_nil c1, "n06=12 full height missing Canh_NK1"
    refute_nil h1, "n06=12 full height missing Hop_NK1"
    assert_nil find_part(inst_full, "Canh_NK2"), "n06=12 must only have 1 drawer door"
    assert_nil find_part(inst_full, "Dot_Tren_NK1"), "Full-height single drawer should not add divider shelf"
    # Verify 5-piece drawer box + slide rails inside Hop_NK1
    sub_names = h1.entities.grep(Sketchup::Group).map(&:name)
    %w[Thanh_Trai Thanh_Phai Thanh_Truoc Thanh_Sau Day_NK_9mm Ray_Truot_T Ray_Truot_P].each do |nm|
      assert_includes sub_names, nm, "Hop_NK1 missing 3D part #{nm}"
    end

    # 2. Custom bottom height single pull-out drawer (n06 = 12, n10_nk_t1 = 260, m05_so_dot = 1)
    inst_part, _ = build_cab("a02_he_tu" => 1, "n01_loai_canh" => 4, "n06_kieu_mo" => 12, "n10_nk_t1" => 260.0, "m05_so_dot" => 1, "lenx" => 600.0, "lenz" => 840.0)
    c_p = find_part(inst_part, "Canh_NK1")
    refute_nil c_p
    assert_in_delta 260.0, bbox_mm(c_p)[:z1] - bbox_mm(c_p)[:z0], 1.5, "Partial single drawer height must be ~260mm"
    refute_nil find_part(inst_part, "Dot_Tren_NK1"), "Partial single drawer must create Dot_Tren_NK1 divider"
    refute_nil find_part(inst_part, "Dot_Ngang_1"), "Partial single drawer with m05_so_dot=1 must create upper shelf Dot_Ngang_1"

    # 3. 1-door right hinged (n06 = 13)
    inst_r, _ = build_cab("a02_he_tu" => 1, "n01_loai_canh" => 1, "n06_kieu_mo" => 13, "n08_bl_hien" => 1, "lenx" => 500.0)
    assert_nil find_part(inst_r, "Canh_Trai"), "n06=13 must not create Canh_Trai"
    cr = find_part(inst_r, "Canh_Phai")
    refute_nil cr, "n06=13 missing Canh_Phai"
    assert_in_delta 498.0, bbox_mm(cr)[:x1] - bbox_mm(cr)[:x0], 1.5, "n06=13 Canh_Phai width must equal w_don (500 - 1 - 1 = 498mm)"
    assert find_parts(inst_r, "De_BL_Phai_").size >= 2, "n06=13 missing right hinge plates"

    # 4. Pull-out accessories pk_loai = 3, 4, 5 (Dao thot / Thung gao / Thung rac) -> single front (nk_cnt == 1)
    [3, 4, 5].each do |pkl|
      inst_pk, _ = build_cab("a02_he_tu" => 1, "n01_loai_canh" => 1, "n06_kieu_mo" => 7, "n14_pk_loai" => pkl, "lenx" => 350.0)
      refute_nil find_part(inst_pk, "Canh_NK1"), "n06=7 pk_loai=#{pkl} missing Canh_NK1"
      assert_nil find_part(inst_pk, "Canh_NK2"), "n06=7 pk_loai=#{pkl} should have 1 single front, not 2!"
    end
  end

  # ---------------- WALL CABINET: DOUBLE DOOR, SINGLE FLIP, BLUM HF, 2-TIER PISTON (V47.0) ----------------
  def test_wall_double_single_flip_blum_hf_and_piston_2tier_plus_cnc
    # 1. Double hinged doors (n06 = 2)
    inst_2d, _ = build_cab("a02_he_tu" => 2, "lenx" => 800.0, "leny" => 350.0, "lenz" => 700.0, "n01_loai_canh" => 4, "n06_kieu_mo" => 2, "n08_bl_hien" => 1)
    refute_nil find_part(inst_2d, "Canh_Trai")
    refute_nil find_part(inst_2d, "Canh_Phai")

    # 2. Single flip-up door (n06 = 8) with Blum HK top (tn=2) & Piston (tn=6) + CNC top hinge plates
    [2, 6].each do |tn|
      inst_fl, _ = build_cab("a02_he_tu" => 2, "lenx" => 800.0, "leny" => 350.0, "lenz" => 450.0, "n01_loai_canh" => 1, "n06_kieu_mo" => 8, "n26_tay_nang" => tn, "n08_bl_hien" => 1, "n07_mo_cua" => 50.0)
      refute_nil find_part(inst_fl, "Canh_Lat_Blum"), "Wall n06=8 tn=#{tn} missing Canh_Lat_Blum"
      assert find_parts(inst_fl, "Canh_De_BL_Lat_").size >= 2, "Wall n06=8 tn=#{tn} missing top CNC hinge plates"
      if tn == 6
        assert find_part(inst_fl, "Canh_Piston_Trai"), "tn=6 missing 3D Canh_Piston_Trai"
        assert find_part(inst_fl, "Canh_Piston_Phai"), "tn=6 missing 3D Canh_Piston_Phai"
      end
    end

    # 3. Blum Aventos HF bifold double-flip (n06 = 9)
    inst_hf, _ = build_cab("a02_he_tu" => 2, "lenx" => 900.0, "leny" => 350.0, "lenz" => 700.0, "n01_loai_canh" => 4, "n06_kieu_mo" => 9, "n08_bl_hien" => 1, "n07_mo_cua" => 60.0)
    refute_nil find_part(inst_hf, "Canh_BlumHF_Tren")
    refute_nil find_part(inst_hf, "Canh_BlumHF_Duoi")
    assert find_parts(inst_hf, "Canh_Ban_Le_Giua_HF_").size == 2, "Blum HF missing 2 middle hinges"
    assert find_parts(inst_hf, "Canh_De_BL_Tren_HF_").size >= 2, "Blum HF missing CNC top hinge plates"

    # 4. 2-tier independent Piston double-flip with divider shelf (n06 = 14)
    inst_p2, _ = build_cab("a02_he_tu" => 2, "lenx" => 800.0, "leny" => 350.0, "lenz" => 720.0, "n01_loai_canh" => 1, "n06_kieu_mo" => 14, "n28_ty_le_hf" => 50.0, "n08_bl_hien" => 1, "n07_mo_cua" => 45.0)
    refute_nil find_part(inst_p2, "Dot_Ngan_Lat_2Tang"), "n06=14 missing Dot_Ngan_Lat_2Tang divider shelf"
    refute_nil find_part(inst_p2, "Canh_LatDoi_Duoi"), "n06=14 missing Canh_LatDoi_Duoi"
    refute_nil find_part(inst_p2, "Canh_LatDoi_Tren"), "n06=14 missing Canh_LatDoi_Tren"
    assert find_part(inst_p2, "Canh_T1_Piston_Trai"), "n06=14 missing tier-1 piston"
    assert find_part(inst_p2, "Canh_T2_Piston_Phai"), "n06=14 missing tier-2 piston"
    assert find_parts(inst_p2, "De_BL_Lat_T1_").size >= 2, "n06=14 missing tier-1 top hinge plates"
    assert find_parts(inst_p2, "De_BL_Lat_T2_").size >= 2, "n06=14 missing tier-2 top hinge plates"
  end

  # ---------------- NB DIM TU PRO & CAD 2D NB EXPORTER (HTML/SVG, DXF, CSV) ----------------
  def test_nb_dim_tu_pro_and_cad_2d_nb_exports
    # Build a realistic 5-cabinet kitchen run in active model
    model = Sketchup.active_model
    defs = [
      { "a01_ten_module" => "B1_NK_Don",     "a02_he_tu" => 1, "lenx" => 600.0, "leny" => 600.0, "lenz" => 840.0, "m03_ket_cau" => 7, "n01_loai_canh" => 1, "w01_hang_go" => "ancuong", "w02_be_mat_go" => "laminate_ll", "w04_ma_mau_go" => "LL 05", "w07_tay_go" => "j_direct", "n06_kieu_mo" => 12, "n10_nk_t1" => 280.0, "m05_so_dot" => 1, "k01_khoet_lo" => JSON.generate([{ "vt" => "day", "hinh" => "circle", "x" => 300, "y" => 360, "d" => 110, "ten" => "Ong thoat" }]) },
      { "a01_ten_module" => "B2_Mo_Doi_CK53", "a02_he_tu" => 1, "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0, "m03_ket_cau" => 4, "n01_loai_canh" => 4, "n06_kieu_mo" => 2, "n08_bl_hien" => 1 },
      { "a01_ten_module" => "B3_Mo_Phai",    "a02_he_tu" => 1, "lenx" => 450.0, "leny" => 600.0, "lenz" => 840.0, "m03_ket_cau" => 5, "n01_loai_canh" => 1, "n06_kieu_mo" => 13, "n08_bl_hien" => 1 },
      { "a01_ten_module" => "W1_Blum_HF",    "a02_he_tu" => 2, "lenx" => 800.0, "leny" => 350.0, "lenz" => 700.0, "m03_ket_cau" => 4, "n01_loai_canh" => 4, "n06_kieu_mo" => 9, "n08_bl_hien" => 1 },
      { "a01_ten_module" => "W2_Piston_2T",  "a02_he_tu" => 2, "lenx" => 600.0, "leny" => 350.0, "lenz" => 700.0, "m03_ket_cau" => 7, "n01_loai_canh" => 1, "n06_kieu_mo" => 14, "n08_bl_hien" => 1 }
    ]
    x_b = 0.0; x_w = 0.0
    defs.each_with_index do |ov, idx|
      is_w = (ov["a02_he_tu"] == 2)
      x_pos = is_w ? x_w : x_b
      z_pos = is_w ? 1450.0 : 0.0
      defn  = model.definitions.add("KitchenCab_#{idx}")
      inst  = model.active_entities.add_instance(defn, Geom::Transformation.translation([x_pos.mm, 0, z_pos.mm]))
      NB_TuBep_Pro.rebuild_cabinet(inst, NB_TuBep_Pro::DEFAULTS.merge(ov))
      if is_w; x_w += ov["lenx"]; else; x_b += ov["lenx"]; end
    end

    # 1. Verify NB Dim Tu Pro runs across all 5 V47.0 cabinets without errors
    NB_TuBep_Pro.run_dim_command("all")
    dim_grps = model.active_entities.grep(Sketchup::Group).select { |g| g.name.start_with?("NB_Dim") }
    assert dim_grps.size >= 5, "Expected >= 5 NB_Dim groups for 5 cabinets, got #{dim_grps.size}"

    # 2. Verify CAD 2D NB spec extraction & payload
    specs = NB_TuBep_Pro.collect_drawing_cabinets("all")
    assert_equal 5, specs.size
    payload = NB_TuBep_Pro.drawing_studio_payload({ "scope" => "all" })
    assert_equal "47.0", payload[:version]
    assert_equal 5, payload[:all_count]
    refute_empty payload[:preview_svg]

    # 3. Verify HTML + Vector SVG across ALL 4 CAD 2D NB title-block templates & parse EVERY <svg> with REXML!
    %w[classic_bottom cad_right_iso modern_banner workshop_spec].each do |tpl|
      html = NB_TuBep_Pro.generate_drawing_html(specs, { "template_style" => tpl, "paper" => "A3", "project_name" => "Bếp Nhà Chú Nam & Cô Lan <Test>" })
      assert_includes html, "BẢNG BÓC TÁCH VÁN THÙNG"
      assert_includes html, "MẶT BẰNG &amp; MẶT ĐỨNG TỔNG THỂ"
      svgs = html.scan(%r{<svg\b.*?</svg>}m)
      assert_equal 1 + 2 * 5, svgs.size, "Expected 1 overview + 5*2 cabinet sheets = 11 SVGs for template #{tpl}"
      svgs.each_with_index do |svg_str, si|
        doc = REXML::Document.new(svg_str)
        assert_equal "svg", doc.root.name, "Template #{tpl} SVG ##{si + 1} invalid XML root"
        refute_match(/height="-\d/, svg_str, "Template #{tpl} SVG ##{si + 1} has negative rect height!")
      end
      assert_includes html, "NK ĐƠN (280)", "Overview/BVKT must render real single-drawer height 280mm"
    end

    # 4. Verify AutoCAD DXF 2D (AC1009, 1:1 mm)
    dxf = NB_TuBep_Pro.generate_dxf_2d(specs)
    assert_includes dxf, "AC1009"
    assert_includes dxf, "$INSUNITS"
    assert_includes dxf, "CARCASS"
    assert_includes dxf, "CNC_HOLES"
    assert_includes dxf, "CIRCLE"
    assert_includes dxf, "LINE"
    assert_includes dxf, "EOF"

    # 5. Verify Excel CSV (UTF-8 BOM + real V46.5 wood/glass BOM)
    csv = NB_TuBep_Pro.generate_bom_csv(specs)
    assert csv.start_with?("\uFEFF"), "CSV must start with UTF-8 BOM for Vietnamese Excel"
    assert_includes csv, "Mặt cánh ngăn kéo mở đơn"
    assert_includes csv, "An Cường"
    assert_includes csv, "CK53"
    assert_includes csv, "Piston thủy lực cánh lật"

    # 6. Verify V47.0 version & default GitHub Auto-Updater config
    assert_equal "47.0", NB_TuBep_Pro::VERSION
    assert_equal "buivietnam2002-ctrl/nb-kitchen-sketchup", NB_TuBep_Pro.updater_config["repo"]
  end
end
