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
      return other.transform(self) if other.is_a?(Point3d)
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

  class Texture
    attr_accessor :filename, :width, :height
    def initialize(fn); @filename = fn; @width = 1.0; @height = 1.0; end
    def size=(val)
      if val.is_a?(Array)
        @width = val[0].to_f
        @height = (val[1] || val[0]).to_f
      else
        @width = @height = val.to_f
      end
    end
  end

  class Material
    attr_accessor :name, :color, :alpha
    attr_reader :texture
    def initialize(n); @name = n; @color = Color.new(200, 200, 200); @alpha = 1.0; @texture = nil; end
    def texture=(path)
      @texture = (path.nil? || path.to_s.empty?) ? nil : Texture.new(path.to_s)
    end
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
      @soft = false; @smooth = false; @hidden = false
    end
    def soft?; !!@soft; end
    def smooth?; !!@smooth; end
    def hidden?; !!@hidden; end
    def vertices; [@start, @end]; end
  end

  class Loop
    attr_reader :edges, :vertices
    def initialize(edges, pts = nil)
      @edges = edges
      @vertices = pts ? pts.map { |p| Vertex.new(p) } : edges.map(&:start)
    end
  end

  class Face < Entity
    PointInside = 1
    PointOutside = 16
    attr_reader :pts, :edges, :loops
    def initialize(pts, edges, parent_ents)
      super()
      @pts = pts.map { |p| Geom::Point3d.new(p) }
      @edges = edges
      @loops = [Loop.new(edges, @pts)]
      @parent_ents = parent_ents
      @reversed = false
      edges.each { |e| e.faces << self }
    end
    def outer_loop; @loops.first; end
    def vertices; @loops.first.vertices; end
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
    def each(&b); @list.select(&:valid?).each(&b); end
    def clear!; @list.clear; end
    def size; @list.count(&:valid?); end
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
      @attrs = {}
    end
    def get_attribute(dict, key, default = nil)
      (@attrs[dict] && @attrs[dict].key?(key)) ? @attrs[dict][key] : default
    end
    def set_attribute(dict, key, val)
      (@attrs[dict] ||= {})[key] = val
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

    # 2. Single flip-up door (n06 = 8) with Blum HK top (tn=2) & Piston (tn=6) -> CNC positioning holes ONLY (no 3D lift body!)
    [2, 6].each do |tn|
      inst_fl, _ = build_cab("a02_he_tu" => 2, "lenx" => 800.0, "leny" => 350.0, "lenz" => 450.0, "n01_loai_canh" => 1, "n06_kieu_mo" => 8, "n26_tay_nang" => tn, "n08_bl_hien" => 1, "n07_mo_cua" => 50.0)
      refute_nil find_part(inst_fl, "Canh_Lat_Blum"), "Wall n06=8 tn=#{tn} missing Canh_Lat_Blum"
      assert find_parts(inst_fl, "Canh_De_BL_Lat_").size >= 2, "Wall n06=8 tn=#{tn} missing top CNC hinge plates"
      all_names = inst_fl.definition.entities.grep(Sketchup::Group).map(&:name)
      refute all_names.any? { |n| n =~ /Hop_Blum|Can_Tay_Nang|De_Piston/i }, "V50.1 must NOT draw 3D Blum/Piston hardware bodies (got #{all_names})"
      if tn == 6
        assert find_part(inst_fl, "Canh_Lo_CNC_Piston_Trai"), "tn=6 missing Canh_Lo_CNC_Piston_Trai CNC holes"
        assert find_part(inst_fl, "Canh_Lo_CNC_Piston_Phai"), "tn=6 missing Canh_Lo_CNC_Piston_Phai CNC holes"
      else
        assert find_part(inst_fl, "Canh_Lo_CNC_Blum_Trai"), "tn=#{tn} missing Canh_Lo_CNC_Blum_Trai CNC holes"
        assert find_part(inst_fl, "Canh_Lo_CNC_Blum_Phai"), "tn=#{tn} missing Canh_Lo_CNC_Blum_Phai CNC holes"
      end
    end

    # 3. Blum Aventos HF bifold double-flip (n06 = 9) -> CNC holes only, no 3D Blum box/arm
    inst_hf, _ = build_cab("a02_he_tu" => 2, "lenx" => 900.0, "leny" => 350.0, "lenz" => 700.0, "n01_loai_canh" => 4, "n06_kieu_mo" => 9, "n08_bl_hien" => 1, "n07_mo_cua" => 60.0)
    refute_nil find_part(inst_hf, "Canh_BlumHF_Tren")
    refute_nil find_part(inst_hf, "Canh_BlumHF_Duoi")
    assert find_parts(inst_hf, "Canh_Ban_Le_Giua_HF_").size == 2, "Blum HF missing 2 middle hinges"
    assert find_parts(inst_hf, "Canh_De_BL_Tren_HF_").size >= 2, "Blum HF missing CNC top hinge plates"
    assert find_part(inst_hf, "Canh_Lo_CNC_Blum_Trai"), "Blum HF missing Canh_Lo_CNC_Blum_Trai CNC holes"
    assert find_part(inst_hf, "Canh_Lo_CNC_Blum_Phai"), "Blum HF missing Canh_Lo_CNC_Blum_Phai CNC holes"
    assert_nil find_part(inst_hf, "Canh_Hop_Blum_Trai"), "Blum HF must NOT draw 3D Hop_Blum body"
    assert_nil find_part(inst_hf, "Canh_Can_Tay_Nang_Trai"), "Blum HF must NOT draw 3D Can_Tay_Nang arm"

    # 4. 2-tier independent Piston double-flip with divider shelf (n06 = 14) -> CNC holes only
    inst_p2, _ = build_cab("a02_he_tu" => 2, "lenx" => 800.0, "leny" => 350.0, "lenz" => 720.0, "n01_loai_canh" => 1, "n06_kieu_mo" => 14, "n28_ty_le_hf" => 50.0, "n08_bl_hien" => 1, "n07_mo_cua" => 45.0)
    refute_nil find_part(inst_p2, "Dot_Ngan_Lat_2Tang"), "n06=14 missing Dot_Ngan_Lat_2Tang divider shelf"
    refute_nil find_part(inst_p2, "Canh_LatDoi_Duoi"), "n06=14 missing Canh_LatDoi_Duoi"
    refute_nil find_part(inst_p2, "Canh_LatDoi_Tren"), "n06=14 missing Canh_LatDoi_Tren"
    assert find_part(inst_p2, "Canh_T1_Lo_CNC_Piston_Trai"), "n06=14 missing tier-1 piston CNC holes"
    assert find_part(inst_p2, "Canh_T2_Lo_CNC_Piston_Phai"), "n06=14 missing tier-2 piston CNC holes"
    assert_nil find_part(inst_p2, "Canh_T1_Piston_Trai"), "n06=14 must NOT draw 3D piston cylinder"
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

    # 2. Verify CAD 2D NB spec extraction & payload (real 3D geometry extracted!)
    specs = NB_TuBep_Pro.collect_drawing_cabinets("all")
    assert_equal 5, specs.size
    specs.each do |sp|
      assert sp[:geom_local][:faces].size >= 20, "Cabinet #{sp[:name]} must extract real 3D faces"
      assert sp[:geom_local][:doors].size >= 1, "Cabinet #{sp[:name]} must detect real 3D door quads"
    end
    w1_spec = specs.find { |sp| sp[:name] == "W1_Blum_HF" }
    assert_equal %w[Canh_BlumHF_Duoi Canh_BlumHF_Tren], w1_spec[:geom_local][:doors].map { |d| d[:name] }.sort, "Blum HF must detect only its 2 real doors, never hardware boxes"
    payload = NB_TuBep_Pro.drawing_studio_payload({ "scope" => "all" })
    assert_equal "51.3", payload[:version]
    assert_equal 5, payload[:all_count]
    refute_empty payload[:preview_svg]

    # 3. Verify HTML + Vector SVG across ALL 4 CAD 2D NB title-block templates & parse EVERY <svg> with REXML!
    %w[classic_bottom cad_right_iso modern_banner workshop_spec].each do |tpl|
      html = NB_TuBep_Pro.generate_drawing_html(specs, { "template_style" => tpl, "paper" => "A3", "project_name" => "Bếp Nhà Chú Nam & Cô Lan <Test>" })
      assert_includes html, "BẢNG BÓC TÁCH VÁN THÙNG"
      assert_includes html, "MẶT BẰNG TỦ BẾP (DƯỚI &amp; ĐỨNG)"
      assert_includes html, "MẶT ĐỨNG TỦ BẾP (CÓ CÁNH)"
      assert_includes html, "SHOP DRAWING"
      svgs = html.scan(%r{<svg\b.*?</svg>}m)
      assert_equal 2 + 3 * 5, svgs.size, "Expected 2 full-page tech sheets + 5*3 cabinet sheets = 17 SVGs for template #{tpl}"
      svgs.each_with_index do |svg_str, si|
        doc = REXML::Document.new(svg_str)
        assert_equal "svg", doc.root.name, "Template #{tpl} SVG ##{si + 1} invalid XML root"
        refute_match(/height="-\d/, svg_str, "Template #{tpl} SVG ##{si + 1} has negative rect height!")
      end
      # Must contain REAL projected 3D faces (<polygon>) & dashed door-swing overlays!
      assert_includes html, "<polygon points="
      assert_includes html, 'class="door-swing-overlays"'
      assert_includes html, 'data-swing="drawer"'
      assert_includes html, 'data-swing="left"'
      assert_includes html, 'data-swing="right"'
      assert_includes html, 'data-swing="lift_up"'
      assert_includes html, 'stroke-dasharray="6 3.5"'
    end

    # 4. Verify AutoCAD DXF 2D (AC1009, 1:1 mm) projects real 3D edges + dashed DOOR_SWING layer
    dxf = NB_TuBep_Pro.generate_dxf_2d(specs)
    assert_includes dxf, "AC1009"
    assert_includes dxf, "$INSUNITS"
    assert_includes dxf, "LTYPE"
    assert_includes dxf, "DASHED"
    assert_includes dxf, "CARCASS"
    assert_includes dxf, "DOORS"
    assert_includes dxf, "DOOR_SWING"
    assert_includes dxf, "CNC_HOLES"
    assert_includes dxf, "LINE"
    assert_includes dxf, "EOF"

    # 5. Verify Excel CSV (UTF-8 BOM + real V46.5 wood/glass BOM)
    csv = NB_TuBep_Pro.generate_bom_csv(specs)
    assert csv.start_with?("\uFEFF"), "CSV must start with UTF-8 BOM for Vietnamese Excel"
    assert_includes csv, "Mặt cánh ngăn kéo mở đơn"
    assert_includes csv, "An Cường"
    assert_includes csv, "CK53"
    assert_includes csv, "Piston thủy lực cánh lật"

    # 6. Verify V51.3 version & default GitHub Auto-Updater config
    assert_equal "51.3", NB_TuBep_Pro::VERSION
    assert_equal "buivietnam2002-ctrl/nb-kitchen-sketchup", NB_TuBep_Pro.updater_config["repo"]
  end

  # ---------------- V48.0 REAL 3D PROJECTION ACROSS COMPLEX MODULES & SNAPSHOT FALLBACK ----------------
  def test_real_3d_projection_complex_modules_and_snapshot_fallback
    model = Sketchup.active_model
    complex_defs = [
      # Corner L cabinet with Shaker wood doors
      { "a01_ten_module" => "Goc_L_Shaker", "a02_he_tu" => 1, "u01_loai_mod" => 2, "g01_kieu_goc" => 1, "lenx" => 950.0, "leny" => 950.0, "lenz" => 840.0, "n01_loai_canh" => 1, "w05_bien_dang" => "shaker_skd_o" },
      # Appliance Oven + Microwave cabinet
      { "a01_ten_module" => "Thiet_Bi_LoNuong", "a02_he_tu" => 3, "u01_loai_mod" => 4, "u20_tb_kieu" => 1, "lenx" => 600.0, "leny" => 600.0, "lenz" => 2100.0, "n01_loai_canh" => 1 },
      # Wine cabinet with diamond rack & glass door
      { "a01_ten_module" => "Tu_Ruou_CK20", "a02_he_tu" => 3, "u01_loai_mod" => 5, "lenx" => 800.0, "leny" => 400.0, "lenz" => 2100.0, "n01_loai_canh" => 3 },
      # Standard cabinet with multi-cutout + 3D fluted door
      { "a01_ten_module" => "Tu_Khau_3D05", "a02_he_tu" => 1, "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0, "n01_loai_canh" => 1, "w05_bien_dang" => "s05", "n06_kieu_mo" => 2,
        "k01_khoet_lo" => JSON.generate([
          { "vt" => "day", "hinh" => "notch", "goc" => "tl", "w" => 150, "h" => 150, "sync_id" => "p1", "infill" => 1 },
          { "vt" => "hoi_trai", "hinh" => "notch", "goc" => "br", "w" => 150, "h" => 740, "sync_id" => "p1", "infill" => 1 },
          { "vt" => "hau", "hinh" => "notch", "goc" => "bl", "w" => 150, "h" => 740, "sync_id" => "p1", "infill" => 1 }
        ]) }
    ]
    x_cur = 0.0
    complex_defs.each_with_index do |ov, i|
      defn = model.definitions.add("ComplexCab_#{i}")
      inst = model.active_entities.add_instance(defn, Geom::Transformation.translation([x_cur.mm, 0, 0]))
      NB_TuBep_Pro.rebuild_cabinet(inst, NB_TuBep_Pro::DEFAULTS.merge(ov))
      x_cur += ov["lenx"] + 50.0
    end

    specs = NB_TuBep_Pro.collect_drawing_cabinets("all")
    assert_equal 4, specs.size

    # Even when capture_mode == "sketchup_snapshot" in headless mode, must gracefully render real 3D vector SVG
    html_snap = NB_TuBep_Pro.generate_drawing_html(specs, { "capture_mode" => "sketchup_snapshot", "show_door_swing" => true, "show_shaded" => false })
    svgs = html_snap.scan(%r{<svg\b.*?</svg>}m)
    assert_equal 2 + 3 * 4, svgs.size
    svgs.each do |svg_str|
      doc = REXML::Document.new(svg_str)
      assert_equal "svg", doc.root.name
    end
    assert_includes html_snap, "<polygon points="
    assert_includes html_snap, 'class="door-swing-overlays"'

    # Disabling show_door_swing must suppress door-swing overlays
    html_nosw = NB_TuBep_Pro.generate_drawing_html([specs.last], { "include_overview" => false, "include_gable" => false, "include_bom" => false, "show_door_swing" => false })
    refute_includes html_nosw, 'class="door-swing-overlays"'
    assert_includes html_nosw, "<polygon points="
  end

  # ---------------- V48.0 LOGIN UI & 2-WAY GOOGLE SHEET SYNC TESTS ----------------
  def test_login_and_google_sheet_two_way_sync
    # Clean slate
    NB_TuBep_Pro.auth_clear_session!
    NB_TuBep_Pro.save_auth_sync_url("https://script.google.com/macros/s/TEST_FAKE_DEPLOYMENT/exec")

    # 1. Phone & email normalization matches Google Apps Script v174
    assert_equal "0912345678", NB_TuBep_Pro.normalize_auth_account("+84 912.345-678")
    assert_equal "0912345678", NB_TuBep_Pro.normalize_auth_account("84912345678")
    assert_equal "0912345678", NB_TuBep_Pro.normalize_auth_account("912345678")
    assert_equal "user@example.com", NB_TuBep_Pro.normalize_auth_account("  User@Example.COM ")

    # 1b. Smart URL validator catches wrong Google Sheet / Drive / /dev URLs
    ok_s, r_s, _ = NB_TuBep_Pro.validate_auth_sync_url("https://docs.google.com/spreadsheets/d/1_7tfTEOThnG470iIqdlSTFLBmNgmuZV3_y9UubCKasU/edit")
    refute ok_s; assert_equal "wrong_url_sheet", r_s
    ok_d, r_d, _ = NB_TuBep_Pro.validate_auth_sync_url("https://script.google.com/macros/s/ABC123/dev")
    refute ok_d; assert_equal "dev_url", r_d
    ok_g, _, _ = NB_TuBep_Pro.validate_auth_sync_url("https://script.google.com/macros/s/ABC123/exec")
    assert ok_g

    # 2. Mock Google Apps Script v174 backend (TaiKhoan + MaTran_PhanQuyen)
    requests_log = []
    sheet_matrix = {
      "lv1" => { "cad_draw" => true, "export_files" => false, "quote_module" => false, "custom_bg" => false, "ai_assistant" => false },
      "lv2" => { "cad_draw" => true, "export_files" => true,  "quote_module" => false, "custom_bg" => false, "ai_assistant" => false },
      "lv3" => { "cad_draw" => true, "export_files" => true,  "quote_module" => true,  "custom_bg" => true,  "ai_assistant" => false },
      "lv4" => { "cad_draw" => true, "export_files" => true,  "quote_module" => true,  "custom_bg" => true,  "ai_assistant" => true  }
    }
    sheet_accounts = {
      "0900000000" => { "account" => "0900000000", "password" => "admin_test_pwd", "displayName" => "Admin NB", "tier" => "lv4", "plan" => "LV4", "status" => "Active", "expiresAt" => "", "isAdmin" => true },
      "0912345678" => { "account" => "0912345678", "password" => "pass123", "displayName" => "Khach LV2", "tier" => "lv2", "plan" => "LV2", "status" => "Active", "expiresAt" => "2099-12-31", "isAdmin" => false },
      "0988777666" => { "account" => "0988777666", "password" => "exp123", "displayName" => "Khach Het Han", "tier" => "lv3", "plan" => "LV3", "status" => "Active", "expiresAt" => "2020-01-01", "isAdmin" => false },
      "0900000111" => { "account" => "0900000111", "password" => "lock123", "displayName" => "Khach Khoa", "tier" => "lv2", "plan" => "LV2", "status" => "Locked", "expiresAt" => "", "isAdmin" => false }
    }
    active_sessions = {}

    NB_TuBep_Pro.auth_http_transport = lambda do |method, url, payload|
      requests_log << [method, url, payload]
      if method == "GET"
        q = URI.decode_www_form(URI.parse(url).query.to_s).to_h
        case q["action"]
        when "ping"
          { "ok" => true, "sheetSynced" => true, "version" => "v174", "sheetName" => "CAD 2D NB — Quản lý Tài khoản & Bản quyền", "accountCount" => sheet_accounts.size, "lvMatrix" => sheet_matrix }
        when "checkAccount"
          rec = sheet_accounts[q["account"]]
          if !rec || rec["password"] != q["password"]
            { "ok" => false, "reason" => "invalid", "message" => "Mật khẩu hoặc tài khoản không đúng." }
          elsif rec["status"] != "Active"
            { "ok" => false, "reason" => rec["status"].downcase, "message" => "Tài khoản đang bị khóa." }
          elsif !rec["expiresAt"].empty? && rec["expiresAt"] < NB_TuBep_Pro.vietnam_today_ymd
            { "ok" => false, "reason" => "expired", "user" => rec, "lvMatrix" => sheet_matrix, "message" => "Tài khoản đã hết hạn." }
          else
            active_sessions[rec["account"]] = q["sessionToken"]
            { "ok" => true, "sheetSynced" => true, "sessionToken" => q["sessionToken"], "user" => rec, "lvMatrix" => sheet_matrix }
          end
        when "checkSession"
          rec = sheet_accounts[q["account"]]
          if !rec
            { "ok" => false, "reason" => "locked", "message" => "Không tồn tại." }
          elsif !rec["isAdmin"] && active_sessions[rec["account"]] && active_sessions[rec["account"]] != q["sessionToken"]
            { "ok" => false, "reason" => "kicked", "message" => "Tài khoản đã đăng nhập trên thiết bị khác." }
          else
            { "ok" => true, "user" => rec, "lvMatrix" => sheet_matrix }
          end
        when "listAccounts"
          { "ok" => true, "accounts" => sheet_accounts.values, "lvMatrix" => sheet_matrix }
        end
      else
        case payload["action"]
        when "upsertAccount"
          ad = payload["accountData"]
          sheet_accounts[ad["account"]] = ad
          { "ok" => true, "action" => "updated", "message" => "Đã lưu lên Google Sheet." }
        when "deleteAccount"
          sheet_accounts.delete(payload["account"])
          { "ok" => true, "deleted" => true, "message" => "Đã xóa tài khoản." }
        when "saveMatrix"
          sheet_matrix = payload["lvMatrix"]
          { "ok" => true, "lvMatrix" => sheet_matrix, "message" => "Đã lưu MaTran_PhanQuyen." }
        end
      end
    end

    begin
      # Test ping
      ping = NB_TuBep_Pro.auth_ping_sheet
      assert ping["ok"]
      assert_equal "v174", ping["version"]

      # Test trial mode (LV1)
      tr = NB_TuBep_Pro.auth_enter_trial
      assert tr["ok"]
      assert NB_TuBep_Pro.feature_allowed?("cad_draw")
      refute NB_TuBep_Pro.feature_allowed?("export_files")
      refute NB_TuBep_Pro.feature_allowed?("quote_module")

      # Test wrong password & locked account
      bad = NB_TuBep_Pro.auth_login("0912345678", "wrong")
      refute bad["ok"]
      assert_equal "invalid", bad["reason"]

      lck = NB_TuBep_Pro.auth_login("0900000111", "lock123")
      refute lck["ok"]
      assert_equal "locked", lck["reason"]

      # Test expired account downgrades to LV1
      exp = NB_TuBep_Pro.auth_login("0988777666", "exp123")
      refute exp["ok"]
      assert_equal "expired", exp["reason"]
      assert NB_TuBep_Pro.feature_allowed?("cad_draw")
      refute NB_TuBep_Pro.feature_allowed?("export_files")

      # Test valid LV2 login (with +84 phone formatting!)
      ok2 = NB_TuBep_Pro.auth_login("+84 912 345 678", "pass123")
      assert ok2["ok"]
      assert NB_TuBep_Pro.feature_allowed?("cad_draw")
      assert NB_TuBep_Pro.feature_allowed?("export_files")
      refute NB_TuBep_Pro.feature_allowed?("quote_module")
      refute NB_TuBep_Pro.feature_allowed?("ai_assistant")

      # Non-admin cannot call admin APIs
      forb = NB_TuBep_Pro.auth_admin_list_accounts
      refute forb["ok"]
      assert_equal "forbidden", forb["reason"]

      # Single-device kick detection via checkSession
      active_sessions["0912345678"] = "another_device_token"
      kick_res = NB_TuBep_Pro.auth_verify_session
      refute kick_res["ok"]
      assert_equal "kicked", kick_res["reason"]
      assert_nil NB_TuBep_Pro.auth_current_session, "Kicked session must be cleared"

      # Admin login + 2-way Sheet CRUD (upsert account, save matrix, delete account)
      adm = NB_TuBep_Pro.auth_login("0900000000", "admin_test_pwd")
      assert adm["ok"]
      assert NB_TuBep_Pro.feature_allowed?("ai_assistant")
      assert NB_TuBep_Pro.feature_allowed?("quote_module")

      lst = NB_TuBep_Pro.auth_admin_list_accounts
      assert lst["ok"]
      assert_equal 4, lst["accounts"].size

      ups = NB_TuBep_Pro.auth_admin_upsert_account({
        "account" => "+84 977 111 222", "password" => "newpwd", "displayName" => "Khach Moi LV3",
        "tier" => "lv3", "status" => "Active", "expiresAt" => "2027-12-31", "note" => "SketchUp V48"
      })
      assert ups["ok"]
      assert sheet_accounts.key?("0977111222")
      assert_equal "LV3", sheet_accounts["0977111222"]["plan"]

      # Update MaTran_PhanQuyen so LV2 gets quote_module, then verify LV2 user gets it!
      new_mat = sheet_matrix.merge("lv2" => sheet_matrix["lv2"].merge("quote_module" => true))
      ms = NB_TuBep_Pro.auth_admin_save_matrix(new_mat)
      assert ms["ok"]

      del = NB_TuBep_Pro.auth_admin_delete_account("0977111222")
      assert del["ok"]
      refute sheet_accounts.key?("0977111222")

      # Re-login as LV2 and confirm updated MaTran_PhanQuyen took effect
      ok2b = NB_TuBep_Pro.auth_login("0912345678", "pass123")
      assert ok2b["ok"]
      assert NB_TuBep_Pro.feature_allowed?("quote_module"), "Updated MaTran_PhanQuyen on Sheet must immediately unlock quote_module for LV2"

      NB_TuBep_Pro.auth_logout
      assert_nil NB_TuBep_Pro.auth_current_session
    ensure
      NB_TuBep_Pro.auth_http_transport = nil
      NB_TuBep_Pro.auth_clear_session!
    end
  end

  # ---------------- V49.0 TWO DRAWING TYPES: ASSEMBLY (NO DOORS) & TECHNICAL (WITH DOORS) ----------------
  def test_v49_two_drawing_types_assembly_and_technical
    model = Sketchup.active_model
    model.active_entities.to_a.each { |e| e.erase! if e.respond_to?(:erase!) }
    model.active_entities.instance_variable_get(:@list)&.clear
    model.selection.clear

    d1 = model.definitions.add("V49_B1")
    b1 = model.active_entities.add_instance(d1, Geom::Transformation.translation([0, 0, 0]))
    NB_TuBep_Pro.rebuild_cabinet(b1, NB_TuBep_Pro::DEFAULTS.merge(
      "a01_ten_module" => "B1_DoubleDoor", "a02_he_tu" => 1, "lenx" => 800, "leny" => 600, "lenz" => 840, "n06_kieu_mo" => 2
    ))
    d2 = model.definitions.add("V49_B2")
    b2 = model.active_entities.add_instance(d2, Geom::Transformation.translation([800.0.mm, 0, 0]))
    NB_TuBep_Pro.rebuild_cabinet(b2, NB_TuBep_Pro::DEFAULTS.merge(
      "a01_ten_module" => "B2_Drawer", "a02_he_tu" => 1, "lenx" => 800, "leny" => 600, "lenz" => 840, "n06_kieu_mo" => 12
    ))
    assert b1 && b2

    specs = NB_TuBep_Pro.collect_drawing_cabinets("all")
    assert_equal 2, specs.size

    # Type 1: assembly (Shop Drawing without doors + Gable CNC + BOM)
    html_asm = NB_TuBep_Pro.generate_drawing_html(specs, { "drawing_type" => "assembly", "template_style" => "classic_bottom" })
    assert_includes html_asm, "SHOP DRAWING"
    assert_includes html_asm, "MẶT ĐÁY"
    assert_includes html_asm, "CT ĐẾ CHÂN"
    assert_includes html_asm, "ĐƠN VỊ THIẾT KẾ"
    assert_includes html_asm, "CHỦ ĐẦU TƯ &amp; HẠNG MỤC"
    assert_includes html_asm, "PHỤ TRÁCH"
    assert_includes html_asm, "ĐỊA CHỈ &amp; NGÀY XUẤT"
    refute_includes html_asm, "door-swing-overlays", "Type 1 assembly drawing must NOT include door-swing overlays"
    refute_includes html_asm, "MẶT BẰNG TỦ BẾP (DƯỚI &amp; ĐỨNG)", "Type 1 assembly drawing must NOT include Type 2 plan sheet"

    dxf_asm = NB_TuBep_Pro.generate_dxf_2d(specs, { "drawing_type" => "assembly" })
    refute_includes dxf_asm, "\r\n8\r\nDOOR_SWING\r\n", "Type 1 assembly DXF must NOT emit DOOR_SWING entities"

    # Type 2: technical (Full-page Plan + Full-page Elevation WITH real doors & dashed swings + BVKT + BOM)
    html_tech = NB_TuBep_Pro.generate_drawing_html(specs, { "drawing_type" => "technical", "template_style" => "classic_bottom" })
    assert_includes html_tech, "MẶT BẰNG TỦ BẾP (DƯỚI &amp; ĐỨNG)"
    assert_includes html_tech, "MẶT ĐỨNG TỦ BẾP (CÓ CÁNH)"
    assert_includes html_tech, "door-swing-overlays", "Type 2 technical drawing MUST include door-swing overlays"
    refute_includes html_tech, "SHOP DRAWING", "Type 2 technical drawing must NOT include Type 1 Shop Drawing"

    dxf_tech = NB_TuBep_Pro.generate_dxf_2d(specs, { "drawing_type" => "technical" })
    assert_includes dxf_tech, "\r\n8\r\nDOOR_SWING\r\n", "Type 2 technical DXF MUST emit DOOR_SWING entities"

    # Both: includes ALL sheets
    html_both = NB_TuBep_Pro.generate_drawing_html(specs, { "drawing_type" => "both", "template_style" => "classic_bottom" })
    assert_includes html_both, "SHOP DRAWING"
    assert_includes html_both, "MẶT BẰNG TỦ BẾP (DƯỚI &amp; ĐỨNG)"
    assert_includes html_both, "MẶT ĐỨNG TỦ BẾP (CÓ CÁNH)"
    assert_includes html_both, "CT ĐẾ CHÂN"
    assert_includes html_both, "door-swing-overlays"

    # Every SVG sheet in both outputs must parse as valid XML
    require "rexml/document"
    svgs = html_both.scan(%r{<svg\b.*?</svg>}m)
    assert svgs.size >= 8, "Expected at least 8 SVG sheets in combined 2-cabinet package, got #{svgs.size}"
    svgs.each_with_index do |svg, i|
      doc = REXML::Document.new(svg)
      assert_equal "svg", doc.root.name, "Sheet SVG ##{i + 1} invalid XML"
    end

    # Live preview switches between assembly and technical
    prev_asm = NB_TuBep_Pro.drawing_studio_payload({ "drawing_type" => "assembly", "scope" => "all" })
    assert_includes prev_asm[:preview_svg], "SHOP DRAWING"
    refute_includes prev_asm[:preview_svg], "door-swing-overlays"

    prev_tech = NB_TuBep_Pro.drawing_studio_payload({ "drawing_type" => "technical", "scope" => "all" })
    assert_includes prev_tech[:preview_svg], "MẶT ĐỨNG TỦ BẾP (CÓ CÁNH)"
    assert_includes prev_tech[:preview_svg], "door-swing-overlays"
  end

  # ---------------- V50.0 DRAWER SLIDES (BI / AM / HOP), CUSTOM HARDWARE CNC & PLAN -> 3D BUILDER ----------------
  def test_v50_drawer_slides_custom_hardware_and_plan_to_3d_builder
    require "rexml/document"
    model = Sketchup.active_model
    begin
      # 1. Test 3 Drawer Slide Types: Ray Bi (1), Ray Am (2), Ray Hop Metal Box (3) + CNC hole drilling
      d_bi = model.definitions.add("V50_RayBi")
      c_bi = model.active_entities.add_instance(d_bi, Geom::Transformation.translation([0, 0, 0]))
      NB_TuBep_Pro.rebuild_cabinet(c_bi, NB_TuBep_Pro::DEFAULTS.merge(
        "a01_ten_module" => "NK_RayBi", "n06_kieu_mo" => 3, "n30_nk_ray_loai" => 1, "n08_bl_hien" => 1
      ))
      bi_names = c_bi.definition.entities.grep(Sketchup::Group).map(&:name)
      assert_includes bi_names, "Hop_NK1"
      assert_includes bi_names, "Lo_CNC_Hop_NK1", "Ray Bi must drill CNC mounting holes group"

      d_am = model.definitions.add("V50_RayAm")
      c_am = model.active_entities.add_instance(d_am, Geom::Transformation.translation([800.0.mm, 0, 0]))
      NB_TuBep_Pro.rebuild_cabinet(c_am, NB_TuBep_Pro::DEFAULTS.merge(
        "a01_ten_module" => "NK_RayAm", "n06_kieu_mo" => 3, "n30_nk_ray_loai" => 2, "n08_bl_hien" => 1
      ))
      am_hop = c_am.definition.entities.grep(Sketchup::Group).find { |g| g.name == "Hop_NK1" }
      assert am_hop
      am_parts = am_hop.entities.grep(Sketchup::Group).map(&:name)
      assert_includes am_parts, "Day_NK_RayAm_Thut13", "Ray Am must recess bottom 13mm"
      assert_includes am_parts, "Thanh_Sau_Giua_Khau", "Ray Am must notch rear panel for concealed slide"
      assert_includes am_parts, "Khoa_Cam_RayAm_T", "Ray Am must include front locking cam"
      assert_includes c_am.definition.entities.grep(Sketchup::Group).map(&:name), "Lo_CNC_Hop_NK1"

      d_hop = model.definitions.add("V50_RayHop")
      c_hop = model.active_entities.add_instance(d_hop, Geom::Transformation.translation([1600.0.mm, 0, 0]))
      NB_TuBep_Pro.rebuild_cabinet(c_hop, NB_TuBep_Pro::DEFAULTS.merge(
        "a01_ten_module" => "NK_RayHop", "n06_kieu_mo" => 12, "n30_nk_ray_loai" => 3, "n08_bl_hien" => 1
      ))
      hop_grp = c_hop.definition.entities.grep(Sketchup::Group).find { |g| g.name == "Hop_NK1" }
      hop_parts = hop_grp.entities.grep(Sketchup::Group).map(&:name)
      assert_includes hop_parts, "ThanhKimLoai_Trai", "Ray Hop must build metal sides"
      assert_includes hop_parts, "Day_NK_RayHop"
      refute_includes hop_parts, "Thanh_Trai", "Ray Hop must NOT build wooden side panels"

      sp_hop = NB_TuBep_Pro.extract_cabinet_spec(c_hop, 1)
      hop_bom_parts = sp_hop[:bom][:panels].map { |p| p[:part] }
      assert hop_bom_parts.any? { |n| n.include?("Ray hộp") }, "Ray Hop BOM must specify metal-box bottom/back cuts"
      refute hop_bom_parts.any? { |n| n.include?("Trái/Phải") }, "Ray Hop BOM must omit wooden left/right drawer sides"

      # 2. Test Custom Hardware Creation (Name + Drawer/Accessory Structure + Custom CNC Mounting Holes)
      saved_res = NB_TuBep_Pro.upsert_custom_hardware_item({
        "name" => "Giá Dao Thớt Garis GD02.35", "kind" => "accessory", "brand" => "Garis",
        "sys" => "base", "tiers" => 2, "depth" => 475, "height" => 480,
        "holes" => [
          { "panel" => "both_sides", "y" => 37, "z" => 48, "d" => 5, "depth" => 12, "note" => "Vít Garis trước" },
          { "panel" => "both_sides", "y" => 261, "z" => 48, "d" => 5, "depth" => 12, "note" => "Vít Garis giữa" },
          { "panel" => "both_sides", "y" => 421, "z" => 360, "d" => 5, "depth" => 12, "note" => "Dẫn hướng trên" }
        ]
      })
      assert saved_res["ok"]
      chw = saved_res["item"]
      assert_equal "Giá Dao Thớt Garis GD02.35", chw["name"]

      d_pk = model.definitions.add("V50_CustomPK")
      c_pk = model.active_entities.add_instance(d_pk, Geom::Transformation.translation([2400.0.mm, 0, 0]))
      NB_TuBep_Pro.rebuild_cabinet(c_pk, NB_TuBep_Pro::DEFAULTS.merge(
        "a01_ten_module" => "Khoang_Garis_Custom", "lenx" => 350, "n06_kieu_mo" => 7,
        "n14_pk_loai" => 99, "n35_pk_custom_id" => chw["id"], "n36_pk_custom_json" => JSON.generate(chw), "n08_bl_hien" => 1
      ))
      pk_names = c_pk.definition.entities.grep(Sketchup::Group).map(&:name)
      refute_includes pk_names, "PK_Custom_T1", "V50.2 must NOT build 3D accessory wire baskets"
      refute_includes pk_names, "PK_Custom_T2", "V50.2 must NOT build 3D accessory wire baskets"
      assert_includes pk_names, "Lo_CNC_PK_Custom", "Custom accessory must drill 3D CNC mounting holes"
      sp_pk = NB_TuBep_Pro.extract_cabinet_spec(c_pk, 1)
      assert sp_pk[:bom][:hardware].any? { |h| h[:item].include?("Giá Dao Thớt Garis GD02.35") }
      gable_svg = NB_TuBep_Pro.render_gable_cnc_sheet(sp_pk, NB_TuBep_Pro::DRAWING_DEFAULTS, 1, 1)
      assert_includes gable_svg, "3 lỗ CNC Ray/PK", "Gable CNC sheet must render custom CNC mounting holes"
      NB_TuBep_Pro.delete_custom_hardware_item(chw["id"])

      # 3. Test Plan & Elevation -> Auto 3D Model Builder (Hatches + Doors/Windows/Columns + Smart Layout + 3D Generation)
      plan_cfg = NB_TuBep_Pro.default_plan_config.merge(
        "layout" => "L_left", "wall_a" => 3600.0, "wall_b" => 2400.0,
        "wall_hatch" => "brick", "floor_hatch" => "tile_600", "replace_old" => true
      )
      plan_cfg["modules"] = NB_TuBep_Pro.auto_generate_plan_modules(plan_cfg)
      assert plan_cfg["modules"].size >= 6, "Auto-layout must generate complete base + wall + top kitchen modules"

      plan_svg = NB_TuBep_Pro.render_plan_builder_plan_svg(plan_cfg)
      assert_includes plan_svg, "pb_h_brick", "Plan SVG must contain brick wall hatch"
      assert_includes plan_svg, "pb_f_tile600", "Plan SVG must contain 600x600 floor tile hatch"
      assert_includes plan_svg, "pb_h_concrete", "Plan SVG must contain concrete hatch for technical column"
      assert_includes plan_svg, "<path d=\"M ", "Plan SVG must draw 90-degree door swing arc"
      assert_equal "svg", REXML::Document.new(plan_svg).root.name

      elev_svg = NB_TuBep_Pro.render_plan_builder_elev_svg(plan_cfg, "A")
      assert_includes elev_svg, "MẶT ĐỨNG TỦ BẾP — TƯỜNG A"
      assert_includes elev_svg, "Ray Âm"
      assert_equal "svg", REXML::Document.new(elev_svg).root.name

      # Execute One-Click 3D Model Builder!
      res3d = NB_TuBep_Pro.build_kitchen_3d_from_plan(plan_cfg)
      assert res3d["ok"], "build_kitchen_3d_from_plan failed: #{res3d['message']}"
      assert res3d["cabinets_count"] >= 6

      arch_grp = model.active_entities.grep(Sketchup::Group).find { |g| g.name == "NB_KienTruc_Bep" }
      assert arch_grp, "3D model must contain NB_KienTruc_Bep architecture group"
      arch_children = arch_grp.entities.grep(Sketchup::Group).map(&:name)
      assert_includes arch_children, "San_Bep"
      assert_includes arch_children, "Tuong_A"
      assert_includes arch_children, "Tuong_B"
      assert_includes arch_children, "Mat_Da_Bep_A"
      assert_includes arch_children, "Kinh_Op_Bep_A"

      # Verify pierced window & door 3D entities exist inside Tuong_A and Tuong_B
      wall_a_grp = arch_grp.entities.grep(Sketchup::Group).find { |g| g.name == "Tuong_A" }
      wall_a_parts = wall_a_grp.entities.grep(Sketchup::Group).map(&:name)
      assert wall_a_parts.any? { |n| n.include?("Glass_") }, "Wall A must build real 3D window glass"
      assert wall_a_parts.any? { |n| n.include?("Column_") }, "Wall A must build real 3D column box"
      wall_b_grp = arch_grp.entities.grep(Sketchup::Group).find { |g| g.name == "Tuong_B" }
      assert wall_b_grp.entities.grep(Sketchup::Group).map(&:name).any? { |n| n.include?("DoorLeaf_") }, "Wall B must build real 3D door leaf"

      # Verify Type 2 Technical Drawing automatically embeds Architectural Floor Plan with Hatches & Doors!
      specs_3d = NB_TuBep_Pro.collect_drawing_cabinets("all")
      html_t2 = NB_TuBep_Pro.generate_drawing_html(specs_3d.first(2), { "drawing_type" => "technical" })
      assert_includes html_t2, "MẶT BẰNG KIẾN TRÚC &amp; BỐ TRÍ TỦ BẾP"
      assert_includes html_t2, "NB Plan Builder"
      assert_includes html_t2, "pb_h_brick"
    ensure
      model.set_attribute(NB_TuBep_Pro::DICT_PLAN, "plan_json", "")
      File.delete(NB_TuBep_Pro.custom_hw_store_path) if File.exist?(NB_TuBep_Pro.custom_hw_store_path)
    end
  end

  # ---------------- V50.1 REGRESSION SUITE: MODAL HIDDEN FIX, L-CORNER ALIGNMENT, AUTO-BUILD TOGGLE, MRB, FRIDGE & BLUM CNC-ONLY ----------------
  def test_v50_1_modal_fix_l_corner_alignment_toggle_mrb_fridge_and_blum_cnc_only
    model = Sketchup.active_model
    begin
      # 1. Verify panel.html hides #customHwModal by default and toggles .hidden (never unstyled .show!)
      panel_html = File.read(File.expand_path("../nb_tu_bep_pro/panel.html", __dir__), encoding: "UTF-8")
      assert_match(/<div[^>]+id="customHwModal"[^>]+class="modal-bg hidden"/, panel_html, "#customHwModal MUST have class='modal-bg hidden' so it stays hidden on panel open")
      assert_includes panel_html, 'el("customHwModal").classList.remove("hidden")'
      assert_includes panel_html, 'el("customHwModal").classList.add("hidden")'
      refute_includes panel_html, 'el("customHwModal").classList.add("show")'

      # 2. Verify auto_build_cabinets = false builds ONLY architecture (NB_KienTruc_Bep) and 0 cabinets!
      cfg_arch = NB_TuBep_Pro.default_plan_config.merge(
        "layout" => "L_left", "wall_a" => 3600.0, "wall_b" => 2400.0,
        "auto_build_cabinets" => false, "replace_old" => true
      )
      res_arch = NB_TuBep_Pro.build_kitchen_3d_from_plan(cfg_arch)
      assert res_arch["ok"], "Arch-only build failed: #{res_arch['message']}"
      assert_equal 0, res_arch["cabinets_count"], "auto_build_cabinets=false must build 0 cabinets"
      assert_equal true, res_arch["arch_only"]
      assert model.active_entities.grep(Sketchup::Group).any? { |g| g.name == "NB_KienTruc_Bep" }
      plan_svg_arch = NB_TuBep_Pro.render_plan_builder_plan_svg(cfg_arch)
      assert_includes plan_svg_arch, "CHẾ ĐỘ CHỈ DỰNG MẶT BẰNG KIẾN TRÚC"
      assert_equal "svg", REXML::Document.new(plan_svg_arch).root.name

      # 3. Verify L_left, L_right, AND U layouts: EVERY Wall B & Wall C cabinet is mathematically FLUSH on its wall
      #    and its door front faces STRICTLY INTO THE ROOM (never backward into the wall or detached)!
      [
        ["L_left",  3600.0, 2400.0, 2000.0],
        ["L_right", 3600.0, 2400.0, 2000.0],
        ["U",       3800.0, 2400.0, 2400.0]
      ].each do |lay, wa, wb, wc|
        cfg_l = NB_TuBep_Pro.default_plan_config.merge(
          "layout" => lay, "wall_a" => wa, "wall_b" => wb, "wall_c" => wc,
          "auto_build_cabinets" => true, "include_dishwasher" => true, "include_fridge" => true,
          "replace_old" => true, "openings" => []
        )
        cfg_l["modules"] = NB_TuBep_Pro.auto_generate_plan_modules(cfg_l)
        res_l = NB_TuBep_Pro.build_kitchen_3d_from_plan(cfg_l)
        assert res_l["ok"], "#{lay} build failed: #{res_l['message']}"
        assert res_l["cabinets_count"] >= 6, "#{lay} expected >= 6 cabinets"

        cabs = model.active_entities.grep(Sketchup::ComponentInstance).select { |c| c.get_attribute(NB_TuBep_Pro::DICT_PLAN, "from_plan") == 1 }
        base_d = cfg_l["base_d"].to_f

        # Verify Wall A cabinets back flush at Y = base_d & doors face -Y
        cabs_a = cabs.select { |c| c.get_attribute(NB_TuBep_Pro::DICT_PLAN, "plan_wall") == "A" }
        assert cabs_a.any?, "#{lay} must have Wall A cabinets"
        cabs_a.each do |c|
          p = NB_TuBep_Pro.read_params(c)
          tr = c.transformation
          back_pt = tr * Geom::Point3d.new(0, p["leny"].mm, 0)
          front_pt = tr * Geom::Point3d.new(0, 0, 0)
          assert_in_delta base_d, back_pt.y.to_mm, 0.5, "#{lay} Wall A #{p['a01_ten_module']} back must touch Y=#{base_d}"
          assert front_pt.y.to_mm < back_pt.y.to_mm, "#{lay} Wall A #{p['a01_ten_module']} doors must face -Y into room"
        end

        # Verify Wall B Left cabinets back flush at X = 0.0 & doors face +X INTO ROOM!
        if lay == "L_left" || lay == "U"
          cabs_bl = cabs.select { |c| c.get_attribute(NB_TuBep_Pro::DICT_PLAN, "plan_wall") == "B" }
          assert cabs_bl.any?, "#{lay} must have Wall B Left cabinets"
          cabs_bl.each do |c|
            p = NB_TuBep_Pro.read_params(c)
            tr = c.transformation
            back_l  = tr * Geom::Point3d.new(0, p["leny"].mm, 0)
            back_r  = tr * Geom::Point3d.new(p["lenx"].mm, p["leny"].mm, 0)
            front_l = tr * Geom::Point3d.new(0, 0, 0)
            assert_in_delta 0.0, back_l.x.to_mm, 0.5, "#{lay} Wall B Left #{p['a01_ten_module']} back-left must be flush on X=0 (was #{back_l.x.to_mm})"
            assert_in_delta 0.0, back_r.x.to_mm, 0.5, "#{lay} Wall B Left #{p['a01_ten_module']} back-right must be flush on X=0 (was #{back_r.x.to_mm})"
            assert_in_delta p["leny"], front_l.x.to_mm, 0.5, "#{lay} Wall B Left #{p['a01_ten_module']} front doors must be at X=+depth facing INTO room (+X)!"
          end
        end

        # Verify Wall B Right (L_right) / Wall C Right (U) cabinets back flush at X = wa & doors face -X INTO ROOM!
        if lay == "L_right" || lay == "U"
          rw_id = (lay == "U") ? "C" : "B"
          cabs_r = cabs.select { |c| c.get_attribute(NB_TuBep_Pro::DICT_PLAN, "plan_wall") == rw_id }
          assert cabs_r.any?, "#{lay} must have right-wall (#{rw_id}) cabinets"
          cabs_r.each do |c|
            p = NB_TuBep_Pro.read_params(c)
            tr = c.transformation
            back_l  = tr * Geom::Point3d.new(0, p["leny"].mm, 0)
            back_r  = tr * Geom::Point3d.new(p["lenx"].mm, p["leny"].mm, 0)
            front_l = tr * Geom::Point3d.new(0, 0, 0)
            assert_in_delta wa, back_l.x.to_mm, 0.5, "#{lay} Wall #{rw_id} Right #{p['a01_ten_module']} back-left must be flush on X=#{wa} (was #{back_l.x.to_mm})"
            assert_in_delta wa, back_r.x.to_mm, 0.5, "#{lay} Wall #{rw_id} Right #{p['a01_ten_module']} back-right must be flush on X=#{wa} (was #{back_r.x.to_mm})"
            assert_in_delta(wa - p["leny"], front_l.x.to_mm, 0.5, "#{lay} Wall #{rw_id} Right #{p['a01_ten_module']} front doors must face INTO room (-X)!")
          end
        end

        # Verify genuine 90-degree L-corner cabinet is built flush in the corner!
        corner_cabs = cabs.select { |c| c.get_attribute(NB_TuBep_Pro::DICT_PLAN, "plan_role") == "corner_l" }
        assert corner_cabs.any?, "#{lay} must generate true 90-deg L-corner base cabinet"
        assert find_part(corner_cabs.first, "Day_Goc_L"), "#{lay} corner cabinet must build Day_Goc_L"
      end

      # 4. Verify Dishwasher (MRB) & Refrigerator (Tu lanh) in BOTH 2D Plan/Elevation SVGs AND 3D SketchUp model!
      cfg_app = NB_TuBep_Pro.default_plan_config.merge(
        "layout" => "L_left", "wall_a" => 3600.0, "wall_b" => 2400.0,
        "include_dishwasher" => true, "include_fridge" => true, "auto_build_cabinets" => true, "replace_old" => true
      )
      cfg_app["modules"] = NB_TuBep_Pro.auto_generate_plan_modules(cfg_app)
      assert cfg_app["modules"].any? { |m| m["role"] == "dishwasher" }, "Auto-layout must include Dishwasher (MRB)"
      assert cfg_app["modules"].any? { |m| m["role"] == "fridge" }, "Auto-layout must include Refrigerator (Tu lanh)"

      svg_p = NB_TuBep_Pro.render_plan_builder_plan_svg(cfg_app)
      svg_e = NB_TuBep_Pro.render_plan_builder_elev_svg(cfg_app, "A")
      assert_includes svg_p, "MRB", "Plan SVG must show MRB symbol"
      assert_includes svg_p, "TỦ LẠNH", "Plan SVG must show TỦ LẠNH symbol"
      assert_includes svg_p, "GÓC L", "Plan SVG must show L-corner polygon"
      assert_includes svg_e, "MÁY RỬA BÁT", "Elevation SVG must show MÁY RỬA BÁT symbol"
      assert_includes svg_e, "TỦ LẠNH", "Elevation SVG must show TỦ LẠNH symbol"
      assert_equal "svg", REXML::Document.new(svg_p).root.name
      assert_equal "svg", REXML::Document.new(svg_e).root.name

      res_app = NB_TuBep_Pro.build_kitchen_3d_from_plan(cfg_app)
      assert res_app["ok"]
      all_cabs = model.active_entities.grep(Sketchup::ComponentInstance).select { |c| c.get_attribute(NB_TuBep_Pro::DICT_PLAN, "from_plan") == 1 }
      mrb_inst = all_cabs.find { |c| c.get_attribute(NB_TuBep_Pro::DICT_PLAN, "plan_role") == "dishwasher" }
      frg_inst = all_cabs.find { |c| c.get_attribute(NB_TuBep_Pro::DICT_PLAN, "plan_role") == "fridge" }
      refute_nil mrb_inst, "3D model must create Dishwasher component"
      refute_nil frg_inst, "3D model must create Fridge component"
      refute_nil find_part(mrb_inst, "May_Rua_Bat_3D"), "Dishwasher 3D cabinet must contain May_Rua_Bat_3D"
      refute_nil(find_part(mrb_inst, "Canh_MRB_Trai") || find_part(mrb_inst, "Canh_MRB"), "Dishwasher 3D cabinet must contain Canh_MRB door")
      refute_nil find_part(frg_inst, "Tu_Lanh_3D"), "Fridge 3D cabinet must contain Tu_Lanh_3D"
      refute_nil(find_part(frg_inst, "Canh_Tren_TL_Trai") || find_part(frg_inst, "Canh_Tren_TL"), "Fridge 3D cabinet must contain upper cabinet door(s)")

      # Verify Wall B Left slab outer face is at X = -wall_t and inner face is at X = 0.0 (never protruding into room!)
      arch_app = model.active_entities.grep(Sketchup::Group).find { |g| g.name == "NB_KienTruc_Bep" }
      tuong_b  = arch_app.entities.grep(Sketchup::Group).find { |g| g.name == "Tuong_B" }
      refute_nil tuong_b
      wt = cfg_app["wall_t"].to_f
      wb_inner = tuong_b.transformation * Geom::Point3d.new(0, 0, 0)
      wb_outer = tuong_b.transformation * Geom::Point3d.new(0, wt.mm, 0)
      assert_in_delta 0.0, wb_inner.x.to_mm, 0.5, "Wall B Left inner face must sit at X=0.0"
      assert_in_delta(-wt, wb_outer.x.to_mm, 0.5, "Wall B Left thickness must extend OUTWARD to X=-#{wt}")

      # 5. Verify Blum Aventos HF gable CNC drawing includes CNC hole coordinates & zero 3D Blum boxes!
      inst_blum, _ = build_cab("a02_he_tu" => 2, "lenx" => 800.0, "leny" => 350.0, "lenz" => 700.0, "n01_loai_canh" => 1, "n06_kieu_mo" => 9, "n08_bl_hien" => 1)
      sp_blum = NB_TuBep_Pro.extract_cabinet_spec(inst_blum, 1)
      cnc_holes_blum = NB_TuBep_Pro.collect_drawer_and_hw_cnc_holes(sp_blum)
      assert cnc_holes_blum.any? { |h| h[:label].include?("Blum") }, "Gable CNC holes list must include Blum mounting holes"
      gable_blum_svg = NB_TuBep_Pro.render_gable_cnc_sheet(sp_blum, NB_TuBep_Pro::DRAWING_DEFAULTS, 1, 1)
      assert_equal "svg", REXML::Document.new(gable_blum_svg).root.name
    ensure
      model.set_attribute(NB_TuBep_Pro::DICT_PLAN, "plan_json", "")
    end
  end

  # ---------------- V50.2 REGRESSION SUITE: LEG SETBACK/WALL CLEARANCE, CLADDING HEIGHT, NO 3D ACCESSORIES + USER-SETUP CNC, CREAM GLASS ----------------
  def test_v50_2_leg_setback_cladding_height_no_3d_pk_and_cream_glass
    model = Sketchup.active_model

    # 1. Default glass color MUST be Cream (#EFECE4), NEVER Red (#AF1C1C)!
    assert_equal "#EFECE4", NB_TuBep_Pro::DEFAULTS["c04_mau_kinh_canh"]
    assert_equal "#EFECE4", NB_TuBep_Pro::DEFAULTS["c05_mau_kinh_phao"]
    assert_equal "#EFECE4", NB_TuBep_Pro::DEFAULTS["t10_op_mau_kinh"]
    assert_equal "#EFECE4", NB_TuBep_Pro::EXTRA_DEFAULTS["e17_mau_kinh"]

    inst_glass, _ = build_cab("a01_ten_module" => "CanhKinh_Kem_V50_2", "n01_loai_canh" => 4)
    glass_mat = model.materials["NB_Kinh_EFECE4"]
    refute_nil glass_mat, "Default glass door must create Cream material NB_Kinh_EFECE4"
    rgb = glass_mat.color.is_a?(Array) ? glass_mat.color[0, 3] : [glass_mat.color.red, glass_mat.color.green, glass_mat.color.blue]
    assert_equal [239, 236, 228], rgb

    panel_html = File.read(File.expand_path("../nb_tu_bep_pro/panel.html", __dir__), encoding: "UTF-8")
    extra_html = File.read(File.expand_path("../nb_tu_bep_pro/extra_studio.html", __dir__), encoding: "UTF-8")
    assert_includes panel_html, 'id="c04_mau_kinh_canh" class="color-pick" type="color" value="#EFECE4"'
    assert_includes panel_html, 'id="c05_mau_kinh_phao" class="color-pick" type="color" value="#EFECE4"'
    assert_includes panel_html, 'id="t10_op_mau_kinh" class="color-pick" type="color" value="#EFECE4"'
    assert_includes extra_html, 'id="e17_mau_kinh" class="color-pick" type="color" value="#EFECE4"'

    # 2. Customizable plastic leg setback (m12_chan_lui_truoc), rear wall clearance (m13_chan_cach_tuong), and V51.1 20mm side inset (m14_chan_lui_ben)
    # 2a. Default behavior (m12 = 0 -> Auto behind plinth + 8mm, m13 = 32 -> saupb - 84, m14 = 20 -> 20mm inset from BOTH left & right outer edges!)
    inst_leg_def, _ = build_cab("lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0, "n01_loai_canh" => 1, "m01_cao_chan" => 100.0, "q02_lui_pchan" => 50.0, "q03_day_pchan" => 18.0)
    y0_def = 20.0 # Wood door 18mm + 2mm gap
    leg_ft_def = find_part(inst_leg_def, "Chan_Truoc_Trai")
    leg_fp_def = find_part(inst_leg_def, "Chan_Truoc_Phai")
    leg_st_def = find_part(inst_leg_def, "Chan_Sau_Trai")
    leg_sp_def = find_part(inst_leg_def, "Chan_Sau_Phai")
    refute_nil leg_ft_def
    refute_nil leg_fp_def
    refute_nil leg_st_def
    refute_nil leg_sp_def
    assert_in_delta 20.0, leg_ft_def.bounds.min.x.to_mm, 0.5, "V51.1 default left front leg must be inset 20mm from left outer edge"
    assert_in_delta 780.0, leg_fp_def.bounds.max.x.to_mm, 0.5, "V51.1 default right front leg must be inset 20mm from right outer edge"
    assert_in_delta 20.0, leg_st_def.bounds.min.x.to_mm, 0.5, "V51.1 default left rear leg must be inset 20mm from left outer edge"
    assert_in_delta 780.0, leg_sp_def.bounds.max.x.to_mm, 0.5, "V51.1 default right rear leg must be inset 20mm from right outer edge"
    assert_in_delta y0_def + 50.0 + 18.0 + 8.0, leg_ft_def.bounds.min.y.to_mm, 1.0, "Default front leg must sit behind plinth + 8mm"
    assert_in_delta 600.0 - 84.0, leg_st_def.bounds.min.y.to_mm, 1.0, "Default rear leg must match legacy saupb - 84mm (32mm wall clearance)"

    # 2b. Custom setback 120mm from front carcass edge, 80mm from back wall, and 35mm from left/right sides!
    inst_leg_cus, _ = build_cab(
      "a01_ten_module" => "Chan_TuyChinh_V50_2", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "n01_loai_canh" => 1, "m01_cao_chan" => 100.0,
      "m12_chan_lui_truoc" => 120.0, "m13_chan_cach_tuong" => 80.0, "m14_chan_lui_ben" => 35.0
    )
    leg_ft_cus = find_part(inst_leg_cus, "Chan_Truoc_Trai")
    leg_fp_cus = find_part(inst_leg_cus, "Chan_Truoc_Phai")
    leg_st_cus = find_part(inst_leg_cus, "Chan_Sau_Trai")
    refute_nil leg_ft_cus
    refute_nil leg_fp_cus
    refute_nil leg_st_cus
    assert_in_delta 35.0, leg_ft_cus.bounds.min.x.to_mm, 0.5, "Custom left leg must honor m14_chan_lui_ben = 35mm"
    assert_in_delta 765.0, leg_fp_cus.bounds.max.x.to_mm, 0.5, "Custom right leg must honor m14_chan_lui_ben = 35mm"
    assert_in_delta y0_def + 120.0, leg_ft_cus.bounds.min.y.to_mm, 1.0, "Custom front leg must be recessed 120mm behind front carcass edge"
    assert_in_delta 600.0 - 52.0 - 80.0, leg_st_cus.bounds.min.y.to_mm, 1.0, "Custom rear leg Y_min must be saupb - 52 - 80"
    assert_in_delta 600.0 - 80.0, leg_st_cus.bounds.max.y.to_mm, 1.0, "Custom rear leg back face must be exactly 80mm from rear wall"
    sp_leg = NB_TuBep_Pro.extract_cabinet_spec(inst_leg_cus, 1)
    leg_bom = sp_leg[:bom][:hardware].find { |h| h[:item].include?("Chân nhựa") }
    refute_nil leg_bom
    assert_includes leg_bom[:note], "Thu trước 120"
    assert_includes leg_bom[:note], "Cách tường 80"
    assert_includes leg_bom[:note], "Thu 2 bên 35mm/bên"

    # 3. Customizable integrated cladding height (t13_op_cao) — standard cabinet AND special module
    inst_op_auto, _ = build_cab("lenz" => 840.0, "t01_op_hoi" => 1, "t03_op_loai" => 4, "t04_op_phu_chan" => 1, "t13_op_cao" => 0.0)
    op_l_auto = find_part(inst_op_auto, "Op_Hoi_Trai")
    refute_nil op_l_auto
    assert_in_delta 840.0, (op_l_auto.bounds.max.z - op_l_auto.bounds.min.z).to_mm, 1.0, "t13_op_cao=0 must auto-fit full cabinet height"

    inst_op_cus, _ = build_cab("lenz" => 840.0, "t01_op_hoi" => 3, "t03_op_loai" => 4, "t04_op_phu_chan" => 1, "t13_op_cao" => 920.0)
    op_l_cus = find_part(inst_op_cus, "Op_Hoi_Trai")
    op_r_cus = find_part(inst_op_cus, "Op_Hoi_Phai")
    refute_nil op_l_cus
    refute_nil op_r_cus
    assert_in_delta 920.0, (op_l_cus.bounds.max.z - op_l_cus.bounds.min.z).to_mm, 1.0, "Op_Hoi_Trai must use custom height 920mm"
    assert_in_delta 920.0, (op_r_cus.bounds.max.z - op_r_cus.bounds.min.z).to_mm, 1.0, "Op_Hoi_Phai must use custom height 920mm"
    sp_op = NB_TuBep_Pro.extract_cabinet_spec(inst_op_cus, 1)
    op_bom = sp_op[:bom][:moldings].find { |m| m[:part].include?("Ốp hồi ngoài") }
    refute_nil op_bom
    assert_in_delta 920.0, op_bom[:h], 0.5, "BOM must report custom cladding height 920mm"

    inst_wine_op, _ = build_cab("a02_he_tu" => 3, "u01_loai_mod" => 5, "lenx" => 800.0, "leny" => 400.0, "lenz" => 2100.0, "t01_op_hoi" => 1, "t03_op_loai" => 4, "t04_op_phu_chan" => 1, "t13_op_cao" => 1850.0)
    wine_op_l = find_part(inst_wine_op, "Op_Hoi_Trai")
    refute_nil wine_op_l
    assert_in_delta 1850.0, (wine_op_l.bounds.max.z - wine_op_l.bounds.min.z).to_mm, 1.0, "Special module cladding must honor t13_op_cao=1850mm"

    # 4. Zero 3D accessory wire baskets — replaced with user-setup specs (n37_pk_ten, n38_pk_kt) + CNC mounting holes!
    [
      { "a01_ten_module" => "PK_XoongNoi_Setup", "a02_he_tu" => 1, "lenx" => 800.0, "n06_kieu_mo" => 7, "n14_pk_loai" => 1,  "n08_bl_hien" => 1, "n37_pk_ten" => "Giá xoong nồi Garis 800 tự đặt", "n38_pk_kt" => "764×475×180" },
      { "a01_ten_module" => "PK_GiaVi_Setup",    "a02_he_tu" => 1, "lenx" => 350.0, "n06_kieu_mo" => 7, "n14_pk_loai" => 3,  "n08_bl_hien" => 1, "n37_pk_ten" => "Giá dao thớt 350",               "n38_pk_kt" => "314×475×480" },
      { "a01_ten_module" => "PK_GiaBat_Setup",   "a02_he_tu" => 2, "lenx" => 800.0, "leny" => 350.0, "lenz" => 700.0, "n06_kieu_mo" => 10, "n14_pk_loai" => 8, "n08_bl_hien" => 1, "n37_pk_ten" => "Giá bát nâng hạ 800", "n38_pk_kt" => "764×280×560" },
      { "a01_ten_module" => "PK_TuKho_Setup",    "a02_he_tu" => 3, "lenx" => 600.0, "leny" => 600.0, "lenz" => 2100.0, "n06_kieu_mo" => 6, "n14_pk_loai" => 10, "n08_bl_hien" => 1, "n37_pk_ten" => "Tủ kho 6 tầng Eurogold", "n38_pk_kt" => "564×500×1850" }
    ].each do |ov|
      inst_p, _ = build_cab(ov)
      g_names = inst_p.definition.entities.grep(Sketchup::Group).map(&:name)
      refute g_names.any? { |n| n =~ /^PK_|MagicCorner|LeMans/i }, "#{ov['a01_ten_module']} must NOT build any 3D wire-basket accessories (got #{g_names})"
      assert g_names.any? { |n| n.start_with?("Lo_CNC_PK_") }, "#{ov['a01_ten_module']} must drill CNC mounting holes Lo_CNC_PK_*"
      sp_p = NB_TuBep_Pro.extract_cabinet_spec(inst_p, 1)
      hw_hit = sp_p[:bom][:hardware].find { |h| h[:item].include?(ov["n37_pk_ten"]) }
      refute_nil hw_hit, "BOM must include user-setup hardware name '#{ov['n37_pk_ten']}'"
      assert_includes hw_hit[:note], ov["n38_pk_kt"], "BOM note must include user-setup dimensions '#{ov['n38_pk_kt']}'"
    end

    # Corner MagicCorner (u21_goc_canh_pk = 3) & LeMans (u21_goc_canh_pk = 4): zero 3D baskets, CNC holes drilled!
    inst_mc, _ = build_cab("u01_loai_mod" => 2, "u02_goc_kieu" => 3, "lenx" => 1050.0, "leny" => 600.0, "lenz" => 840.0, "u21_goc_canh_pk" => 3, "n08_bl_hien" => 1)
    mc_names = inst_mc.definition.entities.grep(Sketchup::Group).map(&:name)
    refute mc_names.any? { |n| n =~ /MagicCorner|Ro_Truoc|Ro_Sau/i }, "Blind corner MagicCorner must NOT draw 3D wire baskets"
    assert_includes mc_names, "Lo_CNC_PK_GocLienHoan", "Blind corner MagicCorner must drill CNC floor holes"

    inst_lm, _ = build_cab("u01_loai_mod" => 2, "u02_goc_kieu" => 3, "lenx" => 1050.0, "leny" => 600.0, "lenz" => 840.0, "u21_goc_canh_pk" => 4, "n08_bl_hien" => 1)
    lm_names = inst_lm.definition.entities.grep(Sketchup::Group).map(&:name)
    refute lm_names.any? { |n| n =~ /LeMans_3D|Khay_LeMans/i }, "Blind corner LeMans must NOT draw 3D trays"
    assert_includes lm_names, "Lo_CNC_PK_LeMans", "Blind corner LeMans must drill CNC floor/top pivot holes"
  end

  # ---------------- V51.0 / V51.1 BLUM (TANDEM / MOVENTO / LEGRABOX / TANDEMBOX) & HAFELE MATRIX 3D + 2D INTEGRATION ----------------
  def test_v51_blum_tandem_movento_legrabox_hafele_3d_and_2d_integration
    model = Sketchup.active_model

    # Helper to recursively collect all group names inside a container
    collect_names = lambda do |container, acc = []|
      ents = container.respond_to?(:definition) ? container.definition.entities : container.entities
      ents.grep(Sketchup::Group).each do |g|
        acc << g.name
        collect_names.call(g, acc)
      end
      acc
    end

    # 1. BLUM TANDEM 560H (n30=2, 30kg, standard NL=500 auto on 600mm cabinet, 16mm sides/back/bottom, recessed 13mm, locking T51.1700.04)
    inst_td, _ = build_cab(
      "a01_ten_module" => "NK_Blum_TANDEM_560H", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "m02_day_van" => 18.0, "n06_kieu_mo" => 3, "n30_nk_ray_loai" => 2, "n33_nk_dai_ray" => 0.0, "n08_bl_hien" => 1
    )
    nk1_td = find_part(inst_td, "Hop_NK1")
    refute_nil nk1_td
    td_names = collect_names.call(nk1_td)
    %w[
      Thanh_Trai Thanh_Phai Thanh_Truoc Thanh_Sau_Tren Thanh_Sau_Giua_Khau Day_NK_RayAm_Thut13
      Lo_Moc_Hau_O6 Khoa_Cam_RayAm_T Khoa_Cam_RayAm_P De_Khoa_T51_1700
      Ray_Am_Trai Ray_Am_Phai GiamChan_BLUMOTION Chot_Moc_Hau_O6 Bas_Chinh_Canh_Blum_T Bas_Chinh_Canh_Blum_P
    ].each do |part|
      assert_includes td_names, part, "Blum TANDEM 560H 3D box must include #{part}"
    end
    refute_nil model.materials["NB_Blum_Cam"], "Blum Orange material must be created"
    refute_nil model.materials["NB_Blum_OrionGrey"], "Blum Orion Grey material must be created"
    refute_nil model.materials["NB_Blum_ThepKem"], "Blum Zinc Steel material must be created"

    sp_td = NB_TuBep_Pro.extract_cabinet_spec(inst_td, 1)
    # LW = 800 - 36 = 764 -> SKW = 764 - 42 = 722mm, auto NL = 500 -> SKL = 500 - 10 = 490mm
    td_front_bom = sp_td[:bom][:panels].find { |p| p[:part].include?("Thành hộp NK1 (Trước/Sau)") }
    td_side_bom  = sp_td[:bom][:panels].find { |p| p[:part].include?("Thành hộp NK1 (Trái/Phải)") }
    td_bot_bom   = sp_td[:bom][:panels].find { |p| p[:part].include?("Đáy hộp NK1") }
    assert_in_delta 722.0, td_front_bom[:w], 0.5, "Blum TANDEM 560H SKW must equal LW - 42 = 722mm"
    assert_in_delta 490.0, td_side_bom[:w],  0.5, "Blum TANDEM 560H auto NL=500 -> SKL must equal 490mm"
    assert_in_delta 16.0,  td_bot_bom[:t],   0.1, "Blum TANDEM 560H bottom panel must be 16mm"
    td_hw_txt = sp_td[:bom][:hardware].map { |h| "#{h[:item]} #{h[:note]}" }.join(" | ")
    assert_includes td_hw_txt, "560H5000B"
    assert_includes td_hw_txt, "T51.1700.04"
    assert_includes td_hw_txt, "295.1000"

    # 2. BLUM MOVENTO 760H (n30=4, W=800mm -> auto NL=500, ZS7M600MU LW-315=449mm + TIP-ON T60L7540 + T60.1125W LW-267=497mm + 298.7601)
    inst_mv, _ = build_cab(
      "a01_ten_module" => "NK_Blum_MOVENTO_760H", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "m02_day_van" => 18.0, "n06_kieu_mo" => 3, "n30_nk_ray_loai" => 4, "n33_nk_dai_ray" => 500.0,
      "n39_nk_blum_tipon" => 1, "n40_nk_blum_stab" => 0, "n08_bl_hien" => 1
    )
    nk1_mv = find_part(inst_mv, "Hop_NK1")
    refute_nil nk1_mv
    mv_names = collect_names.call(nk1_mv)
    %w[
      Khoa_Cam_Movento_4D_T Khoa_Cam_Movento_4D_P De_Khoa_T51_7601 BanhXe_ChinhNgang_4D Chinh_Sau_298_7601
      Ray_Movento_Trai Ray_Movento_Phai GiamChan_BLUMOTION_S Chinh_Nghieng_Movento
      Thanh_OnDinh_Ngang_Movento Truc_DongBo_ZS7M Bo_TIPON_Blumotion Truc_DongBo_TIPON Lo_Moc_Hau_O6
    ].each do |part|
      assert_includes mv_names, part, "Blum MOVENTO 760H 3D box must include #{part}"
    end
    sp_mv = NB_TuBep_Pro.extract_cabinet_spec(inst_mv, 2)
    mv_hw_txt = sp_mv[:bom][:hardware].map { |h| "#{h[:item]} #{h[:note]}" }.join(" | ")
    assert_includes mv_hw_txt, "760H5000S"
    assert_includes mv_hw_txt, "T51.7601"
    assert_includes mv_hw_txt, "298.7601"
    assert_includes mv_hw_txt, "ZS7M600MU"
    assert_includes mv_hw_txt, "449mm" # LW(764) - 315 = 449mm
    assert_includes mv_hw_txt, "T60L7540"
    assert_includes mv_hw_txt, "T60.1125W"
    assert_includes mv_hw_txt, "497mm" # LW(764) - 267 = 497mm

    # 3. BLUM LEGRABOX 750 (n30=3, auto NL=500, 12.8mm steel side @ 6.2mm outer gap, System C: side=177, back=148, 16mm rebated bottom LW-35=729 with 38x8 rebate!)
    inst_lg, _ = build_cab(
      "a01_ten_module" => "NK_Blum_LEGRABOX_C", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "m02_day_van" => 18.0, "n06_kieu_mo" => 3, "n30_nk_ray_loai" => 3, "n33_nk_dai_ray" => 0.0,
      "n41_nk_legrabox_h" => 4, "n08_bl_hien" => 1
    )
    nk1_lg = find_part(inst_lg, "Hop_NK1")
    refute_nil nk1_lg
    lg_names = collect_names.call(nk1_lg)
    %w[
      ThanhKimLoai_Trai ThanhKimLoai_Phai Day_NK_RayHop Thanh_Sau_RayHop
      Bas_MatCanh_ZSF_T Bas_MatCanh_ZSF_P Bas_Hau_ZB7_T Bas_Hau_ZB7_P
      Khoa_Gai_Day_Legrabox_T Khoa_Gai_Day_Legrabox_P Ray_Hop_Trai Ray_Hop_Phai
    ].each do |part|
      assert_includes lg_names, part, "Blum LEGRABOX 3D box must include #{part}"
    end
    lg_side_l = nk1_lg.entities.grep(Sketchup::Group).find { |g| g.name == "ThanhKimLoai_Trai" }
    lg_bot_g  = nk1_lg.entities.grep(Sketchup::Group).find { |g| g.name == "Day_NK_RayHop" }
    lg_bk_g   = nk1_lg.entities.grep(Sketchup::Group).find { |g| g.name == "Thanh_Sau_RayHop" }
    assert_in_delta 12.8,  (lg_side_l.bounds.max.x - lg_side_l.bounds.min.x).to_mm, 0.3, "LEGRABOX metal side must be 12.8mm thick"
    assert_in_delta 24.2,  lg_side_l.bounds.min.x.to_mm,                            0.3, "LEGRABOX left steel side must sit at X = day_van(18) + 6.2 = 24.2mm"
    assert_in_delta 729.0, (lg_bot_g.bounds.max.x  - lg_bot_g.bounds.min.x).to_mm,  0.5, "LEGRABOX bottom width must be LW - 35 = 729mm"
    assert_in_delta 16.0,  (lg_bot_g.bounds.max.z  - lg_bot_g.bounds.min.z).to_mm,  0.2, "LEGRABOX bottom thickness must be 16mm"
    assert_equal "38x8mm x 2 ben", lg_bot_g.get_attribute("nb_tu_bep_v46", "khau_day_legrabox"), "LEGRABOX bottom must carry 38x8mm rebate attribute"
    assert_in_delta 726.0, (lg_bk_g.bounds.max.x   - lg_bk_g.bounds.min.x).to_mm,   0.5, "LEGRABOX back width must be LW - 38 = 726mm"
    sp_lg = NB_TuBep_Pro.extract_cabinet_spec(inst_lg, 3)
    lg_hw_txt = sp_lg[:bom][:hardware].map { |h| "#{h[:item]} #{h[:note]}" }.join(" | ")
    assert_includes lg_hw_txt, "750.5001S"
    assert_includes lg_hw_txt, "770C5002S"
    assert_includes lg_hw_txt, "ZF7C70E2"
    assert_includes lg_hw_txt, "ZB7C000S"
    assert_includes lg_hw_txt, "Z=38"

    # 4. HAFELE MATRIX RUNNER UM (n30=6) & MATRIX BOX SLIM A30 (n30=7)
    inst_hum, _ = build_cab("a01_ten_module" => "NK_Hafele_UM", "lenx" => 800.0, "leny" => 600.0, "m02_day_van" => 18.0, "n06_kieu_mo" => 3, "n30_nk_ray_loai" => 6, "n33_nk_dai_ray" => 450.0)
    sp_hum = NB_TuBep_Pro.extract_cabinet_spec(inst_hum, 4)
    assert_includes sp_hum[:bom][:hardware].map { |h| h[:item] }.join(" "), "433.09.504"

    inst_hslim, _ = build_cab("a01_ten_module" => "NK_Hafele_Slim", "lenx" => 800.0, "leny" => 600.0, "m02_day_van" => 18.0, "n06_kieu_mo" => 3, "n30_nk_ray_loai" => 7, "n33_nk_dai_ray" => 450.0)
    sp_hslim = NB_TuBep_Pro.extract_cabinet_spec(inst_hslim, 5)
    hslim_bot = sp_hslim[:bom][:panels].find { |p| p[:part].include?("Matrix Slim") && p[:part].include?("Đáy") }
    hslim_bk  = sp_hslim[:bom][:panels].find { |p| p[:part].include?("Matrix Slim") && p[:part].include?("Thành sau") }
    assert_in_delta 733.0, hslim_bot[:w], 0.5, "Hafele Matrix Box Slim bottom must be LW - 31 = 733mm"
    assert_in_delta 722.0, hslim_bk[:w],  0.5, "Hafele Matrix Box Slim back must be LW - 42 = 722mm"

    # 5. 2D DRAWING INTEGRATION: Blum cabinets auto-append 4-quadrant Blum Technical Sheet in ALL 3 drawing modes & 4 templates!
    blum_specs = [sp_td, sp_mv, sp_lg]
    %w[assembly technical both].each do |dtype|
      html_b = NB_TuBep_Pro.generate_drawing_html(blum_specs, { "drawing_type" => dtype, "template_style" => "workshop_spec" })
      assert_includes html_b, "NGĂN KÉO &amp; PHỤ KIỆN ĐÁY HỘP BLUM", "Drawing type #{dtype} must auto-include Blum detail sheet"
      assert_includes html_b, "T51.1700.04"
      assert_includes html_b, "T51.7601"
      assert_includes html_b, "298.7601"
      assert_includes html_b, "ZS7M600MU"
      assert_includes html_b, "ZF7C70E2"
      assert_includes html_b, "33×13"
      assert_includes html_b, "109×13"
      assert_includes html_b, "38×8"
      assert_includes html_b, "Ø6×10"
      svgs_b = html_b.scan(%r{<svg\b.*?</svg>}m)
      expected_cnt = case dtype
                     when "assembly"  then 3 * 3 # assembly_4quad + gable + blum_drawer
                     when "technical" then 2 + 3 * 2 # tech_plan + tech_elev + (carcass + blum_drawer)*3
                     else                  2 + 3 * 4 # tech_plan + tech_elev + (assembly_4quad + gable + carcass + blum_drawer)*3
                     end
      assert_equal expected_cnt, svgs_b.size, "Unexpected SVG count for Blum drawing_type=#{dtype}"
      svgs_b.each_with_index do |svg_str, si|
        doc = REXML::Document.new(svg_str)
        assert_equal "svg", doc.root.name, "Blum #{dtype} SVG ##{si + 1} invalid XML"
        refute_match(/height="-\d/, svg_str, "Blum #{dtype} SVG ##{si + 1} negative rect height")
        refute_match(/width="-\d/,  svg_str, "Blum #{dtype} SVG ##{si + 1} negative rect width")
      end
    end

    # Gable CNC sheet for Blum MOVENTO must include Blum runner code & System 32 coords
    gable_mv_svg = NB_TuBep_Pro.render_gable_cnc_sheet(sp_mv, NB_TuBep_Pro::DRAWING_DEFAULTS, 1, 1)
    assert_includes gable_mv_svg, "Blum 760H5000S"
    assert_includes gable_mv_svg, "Z=38"
    assert_equal "svg", REXML::Document.new(gable_mv_svg).root.name

    # Non-Blum cabinets (Hafele UM & Matrix Slim) must NOT inject the Blum-specific detail sheet
    html_hf = NB_TuBep_Pro.generate_drawing_html([sp_hum, sp_hslim], { "drawing_type" => "both" })
    refute_includes html_hf, "NGĂN KÉO &amp; PHỤ KIỆN ĐÁY HỘP BLUM", "Non-Blum drawers must not emit Blum-only sheet"
  end

  # ---------------- V51.1 VERIFIED GEOMETRY: 20MM LEG SIDE INSET + BLUM 500/300MM + LEGRABOX 38x8 REBATE + MOVENTO/TANDEM 16MM BOX & OVERHANGING BACK ----------------
  def test_v51_1_leg_side_inset_blum_500_300_legrabox_rebate_and_16mm_box
    # 1. Plastic legs auto-inset 20mm on standard, narrow (clamped safely), tall appliance, and blind corner cabinets
    inst_narrow, _ = build_cab("lenx" => 210.0, "leny" => 600.0, "lenz" => 840.0, "m01_cao_chan" => 100.0)
    nl_l = find_part(inst_narrow, "Chan_Truoc_Trai")
    nl_r = find_part(inst_narrow, "Chan_Truoc_Phai")
    refute_nil nl_l
    refute_nil nl_r
    assert nl_l.bounds.max.x.to_mm <= nl_r.bounds.min.x.to_mm + 0.5, "Ultra-narrow cabinet legs must safely clamp side inset without colliding"

    inst_tall, _ = build_cab("a02_he_tu" => 3, "u01_loai_mod" => 4, "lenx" => 600.0, "leny" => 600.0, "lenz" => 2100.0, "m01_cao_chan" => 100.0)
    tl_l = find_part(inst_tall, "Chan_TT")
    tl_r = find_part(inst_tall, "Chan_TP")
    refute_nil tl_l
    refute_nil tl_r
    assert_in_delta 20.0,  tl_l.bounds.min.x.to_mm, 0.5, "Tall appliance cabinet left leg must be inset 20mm"
    assert_in_delta 580.0, tl_r.bounds.max.x.to_mm, 0.5, "Tall appliance cabinet right leg must be inset 20mm"

    # 2. Blum standard lengths 500mm (deep 600mm cabinet) vs 300mm (shallow 420mm cabinet) with exact NL-specific System 32 hole coordinates!
    [
      [2, "560H5000B", "560H3000B", 37.0, [37.0, 69.0, 165.0, 261.0, 293.0, 357.0, 453.0], [37.0, 69.0, 165.0, 261.0]],
      [4, "760H5000S", "760H3000S", 38.0, [37.0, 69.0, 165.0, 261.0, 293.0, 357.0, 453.0], [37.0, 69.0, 165.0, 261.0]],
      [3, "750.5001S", "750.3001S", 38.0, [37.0, 69.0, 261.0, 293.0, 357.0, 453.0],        [37.0, 69.0, 197.0, 261.0]],
      [5, "578.5001M", "578.3001M", 33.0, [37.0, 69.0, 165.0, 261.0, 357.0, 453.0],        [37.0, 69.0, 165.0, 261.0]]
    ].each do |stype, code500, code300, z_exp, ys500, ys300|
      d500 = NB_TuBep_Pro.resolve_drawer_slide_spec({ "n30_nk_ray_loai" => stype, "n33_nk_dai_ray" => 0.0, "lenx" => 800.0 }, 580.0, 18.0)
      assert_in_delta 500.0, d500[:slide_len], 0.1, "Blum type #{stype} on 580mm carcass must auto-select 500mm"
      assert_equal code500, d500[:runner_code]
      assert_in_delta z_exp, d500[:rail_z_screw], 0.1
      assert_equal ys500, d500[:holes].select { |h| h["panel"] == "both_sides" }.map { |h| h["y"] }

      d300 = NB_TuBep_Pro.resolve_drawer_slide_spec({ "n30_nk_ray_loai" => stype, "n33_nk_dai_ray" => 0.0, "lenx" => 800.0 }, 400.0, 18.0)
      assert_in_delta 300.0, d300[:slide_len], 0.1, "Blum type #{stype} on 400mm shallow carcass must auto-select 300mm"
      assert_equal code300, d300[:runner_code]
      assert_equal ys300, d300[:holes].select { |h| h["panel"] == "both_sides" }.map { |h| h["y"] }
    end

    # TANDEMBOX Antaro bottom depth = NL - 24mm (500 -> 476mm, 300 -> 276mm)
    d_tb500 = NB_TuBep_Pro.resolve_drawer_slide_spec({ "n30_nk_ray_loai" => 5, "n33_nk_dai_ray" => 500.0 }, 580.0, 18.0)
    assert_in_delta 476.0, d_tb500[:d_box], 0.1, "TANDEMBOX NL=500 bottom length must be NL - 24 = 476mm"
    d_tb300 = NB_TuBep_Pro.resolve_drawer_slide_spec({ "n30_nk_ray_loai" => 5, "n33_nk_dai_ray" => 300.0 }, 400.0, 18.0)
    assert_in_delta 276.0, d_tb300[:d_box], 0.1, "TANDEMBOX NL=300 bottom length must be NL - 24 = 276mm"

    # 3. BLUM MOVENTO 500mm 3D geometry check:
    #    - ALL 5 wooden panels (sides, front, back, AND bottom) = 16.0mm thick!
    #    - Bottom recessed 13.0mm up from box bottom edge
    #    - Back panel overhangs 13.0mm down flush with bottom of sides ("phu xuong")
    #    - Rear hook bore Lo_Moc_Hau_O6 sits at Z = z_bot + 11.0 (= z_box + 24.0mm), strictly INSIDE solid 16mm wood of Thanh_Sau_Tren!
    #    - Tier 1 runner sits cleanly ABOVE inner cabinet floor (cao_chan + day_van = 118mm) and CNC holes sit at 118 + 38 = 156mm!
    inst_mv, _ = build_cab(
      "a01_ten_module" => "V51_1_Movento_16mm", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "m01_cao_chan" => 100.0, "m02_day_van" => 18.0, "n06_kieu_mo" => 3, "n30_nk_ray_loai" => 4, "n33_nk_dai_ray" => 0.0, "n08_bl_hien" => 1
    )
    nk1_mv = find_part(inst_mv, "Hop_NK1")
    side_l = nk1_mv.entities.grep(Sketchup::Group).find { |g| g.name == "Thanh_Trai" }
    front  = nk1_mv.entities.grep(Sketchup::Group).find { |g| g.name == "Thanh_Truoc" }
    back_t = nk1_mv.entities.grep(Sketchup::Group).find { |g| g.name == "Thanh_Sau_Tren" }
    back_b = nk1_mv.entities.grep(Sketchup::Group).find { |g| g.name == "Thanh_Sau_Giua_Khau" }
    bot_mv = nk1_mv.entities.grep(Sketchup::Group).find { |g| g.name == "Day_NK_RayAm_Thut13" }
    pin_o6 = nk1_mv.entities.grep(Sketchup::Group).find { |g| g.name == "Lo_Moc_Hau_O6" }
    run_l  = nk1_mv.entities.grep(Sketchup::Group).find { |g| g.name == "Ray_Movento_Trai" }

    assert_in_delta 16.0, (side_l.bounds.max.x - side_l.bounds.min.x).to_mm, 0.2, "MOVENTO side must be 16mm"
    assert_in_delta 16.0, (front.bounds.max.y  - front.bounds.min.y).to_mm,  0.2, "MOVENTO front must be 16mm"
    assert_in_delta 16.0, (back_t.bounds.max.y - back_t.bounds.min.y).to_mm, 0.2, "MOVENTO back must be 16mm"
    assert_in_delta 16.0, (bot_mv.bounds.max.z - bot_mv.bounds.min.z).to_mm, 0.2, "MOVENTO bottom must be 16mm (NOT 9mm!)"
    assert_in_delta 13.0, (bot_mv.bounds.min.z - side_l.bounds.min.z).to_mm, 0.2, "MOVENTO bottom must be recessed 13mm upward"
    assert_in_delta side_l.bounds.min.z.to_mm, back_b.bounds.min.z.to_mm,    0.2, "MOVENTO back must overhang 13mm flush with bottom of sides"
    # Notch width without TIP-ON = 50mm per side -> Thanh_Sau_Giua_Khau width = SKW(722) - 2*50 = 622mm
    assert_in_delta 622.0, (back_b.bounds.max.x - back_b.bounds.min.x).to_mm, 0.5, "MOVENTO back notch without TIP-ON must be 50mm/side (middle width 622mm)"
    # Lo_Moc_Hau_O6 center Z must be z_bot + 11mm (= z_box + 24mm), strictly inside Thanh_Sau_Tren!
    pin_cz = ((pin_o6.bounds.min.z + pin_o6.bounds.max.z) * 0.5).to_mm
    assert_in_delta bot_mv.bounds.min.z.to_mm + 11.0, pin_cz, 0.4, "Lo_Moc_Hau_O6 must sit 11mm ABOVE the 13mm notch (inside solid 16mm back!)"
    assert pin_o6.bounds.min.z.to_mm >= back_t.bounds.min.z.to_mm - 0.1, "Lo_Moc_Hau_O6 must NOT float in air inside rear notch"
    # Tier 1 runner must NOT clip into Day_Tu (inner floor Z = 100 + 18 = 118mm)!
    assert run_l.bounds.min.z.to_mm >= 117.5, "Tier 1 MOVENTO runner must sit cleanly above cabinet inner floor (118mm)"
    # Tier 1 CNC holes on gable must sit at Z = 118 + 38 = 156mm!
    cnc_t1 = find_part(inst_mv, "Lo_CNC_Hop_NK1")
    refute_nil cnc_t1
    cnc_cz = ((cnc_t1.bounds.min.z + cnc_t1.bounds.max.z) * 0.5).to_mm
    assert_in_delta 156.0, cnc_cz, 0.5, "Tier 1 MOVENTO System 32 holes must sit at inner_floor(118) + 38 = 156mm"

    # 4. BLUM LEGRABOX 300mm shallow cabinet: inverted-T 16mm bottom with 38x8mm rebate along BOTH edges + Z=38mm CNC holes!
    inst_lg300, _ = build_cab(
      "a01_ten_module" => "V51_1_Legrabox_300", "lenx" => 700.0, "leny" => 420.0, "lenz" => 840.0,
      "m01_cao_chan" => 100.0, "m02_day_van" => 18.0, "n06_kieu_mo" => 3, "n30_nk_ray_loai" => 3, "n33_nk_dai_ray" => 0.0, "n41_nk_legrabox_h" => 3, "n08_bl_hien" => 1
    )
    nk1_lg3 = find_part(inst_lg300, "Hop_NK1")
    lg3_bot = nk1_lg3.entities.grep(Sketchup::Group).find { |g| g.name == "Day_NK_RayHop" }
    refute_nil lg3_bot
    assert_in_delta 290.0, (lg3_bot.bounds.max.y - lg3_bot.bounds.min.y).to_mm, 0.5, "LEGRABOX 300mm bottom depth must be NL - 10 = 290mm"
    assert_in_delta 629.0, (lg3_bot.bounds.max.x - lg3_bot.bounds.min.x).to_mm, 0.5, "LEGRABOX 700mm (LW=664) bottom width must be LW - 35 = 629mm"
    assert_in_delta 16.0,  (lg3_bot.bounds.max.z - lg3_bot.bounds.min.z).to_mm, 0.2, "LEGRABOX bottom total thickness must be 16mm"
    # Verify actual 8-vertex inverted-T profile geometry (outer rebate wings sit 8mm HIGHER than center bottom!)
    z_min_b = lg3_bot.bounds.min.z.to_mm
    x_min_b = lg3_bot.bounds.min.x.to_mm
    x_max_b = lg3_bot.bounds.max.x.to_mm
    outer_pts = lg3_bot.entities.grep(Sketchup::Face).flat_map { |f| f.vertices.map(&:position) }.select { |p| p.x.to_mm < x_min_b + 37.5 || p.x.to_mm > x_max_b - 37.5 }
    refute_empty outer_pts, "Rebated LEGRABOX bottom must have vertices along outer 38mm wings"
    assert_in_delta z_min_b + 8.0, outer_pts.map { |p| p.z.to_mm }.min, 0.3, "LEGRABOX outer 38mm rebate wings must be raised exactly 8mm above center underside!"
    # Tier 1 LEGRABOX System 32 holes must sit at Z = 118 + 38 = 156mm!
    cnc_lg1 = find_part(inst_lg300, "Lo_CNC_Hop_NK1")
    refute_nil cnc_lg1
    assert_in_delta 156.0, ((cnc_lg1.bounds.min.z + cnc_lg1.bounds.max.z) * 0.5).to_mm, 0.5, "LEGRABOX System 32 holes must sit at inner_floor(118) + 38 = 156mm"
    sp_lg3 = NB_TuBep_Pro.extract_cabinet_spec(inst_lg300, 1)
    lg3_txt = sp_lg3[:bom][:hardware].map { |h| "#{h[:item]} #{h[:note]}" }.join(" | ")
    assert_includes lg3_txt, "750.3001S"
    assert_includes lg3_txt, "770K3002S"
    assert_includes lg3_txt, "Z=38"
    lg3_bot_bom = sp_lg3[:bom][:panels].find { |p| p[:part].include?("LEGRABOX") && p[:part].include?("Đáy") }
    assert_includes lg3_bot_bom[:note], "Khấu đáy 38×8mm"
  end

  # ---------------- V51.2: VERIFIED BLUM LEGRABOX MIN 38MM + L-RUNNER 3D + ADJUSTABLE n42_nk_cao_tim_lo ----------------
  def test_v51_2_adjustable_rail_z_screw_and_legrabox_l_runner
    # 1. LEGRABOX default (0 = Auto Min 38mm): 3D L-runner vertical flange MUST strictly enclose CNC hole Z = 156mm!
    inst_lg0, _ = build_cab(
      "a01_ten_module" => "V51_2_LG_Min38", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "m01_cao_chan" => 100.0, "m02_day_van" => 18.0, "n06_kieu_mo" => 3, "n30_nk_ray_loai" => 3,
      "n33_nk_dai_ray" => 500.0, "n41_nk_legrabox_h" => 3, "n42_nk_cao_tim_lo" => 0.0, "n08_bl_hien" => 1
    )
    nk1_0  = find_part(inst_lg0, "Hop_NK1")
    run_l0 = nk1_0.entities.grep(Sketchup::Group).find { |g| g.name == "Ray_Hop_Trai" }
    fl_l0  = run_l0.entities.grep(Sketchup::Group).find { |g| g.name == "BanMa_BatHoi_RayHop" }
    bot_0  = nk1_0.entities.grep(Sketchup::Group).find { |g| g.name == "Day_NK_RayHop" }
    cnc_0  = find_part(inst_lg0, "Lo_CNC_Hop_NK1")
    refute_nil fl_l0, "LEGRABOX 3D runner must include vertical L-flange BanMa_BatHoi_RayHop"
    cnc_z0 = ((cnc_0.bounds.min.z + cnc_0.bounds.max.z) * 0.5).to_mm
    assert_in_delta 156.0, cnc_z0, 0.4, "LEGRABOX min Z screw centerline must be inner_floor(118) + 38 = 156mm"
    assert fl_l0.bounds.min.z.to_mm <= cnc_z0 - 4.0 && fl_l0.bounds.max.z.to_mm >= cnc_z0 + 4.0,
           "LEGRABOX 3D L-flange (#{fl_l0.bounds.min.z.to_mm.round(1)}..#{fl_l0.bounds.max.z.to_mm.round(1)}mm) MUST enclose CNC screw hole Z=#{cnc_z0.round(1)}mm"

    # 2. LEGRABOX below-min input (30mm) MUST clamp safely to Blum official minimum 38mm!
    d_clamp = NB_TuBep_Pro.resolve_drawer_slide_spec({ "n30_nk_ray_loai" => 3, "n42_nk_cao_tim_lo" => 30.0 }, 580.0, 18.0)
    assert_in_delta 38.0, d_clamp[:rail_z_min],   0.1
    assert_in_delta 38.0, d_clamp[:rail_z_screw], 0.1, "LEGRABOX n42=30mm must clamp to official Blum min 38mm"
    assert_in_delta  0.0, d_clamp[:rail_z_shift], 0.1

    # 3. LEGRABOX custom adjustable height (n42_nk_cao_tim_lo = 50mm -> +12mm shift across 3D box, L-runner, CNC holes, 2D & BOM!)
    inst_lg50, _ = build_cab(
      "a01_ten_module" => "V51_2_LG_Z50", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "m01_cao_chan" => 100.0, "m02_day_van" => 18.0, "n06_kieu_mo" => 3, "n30_nk_ray_loai" => 3,
      "n33_nk_dai_ray" => 500.0, "n41_nk_legrabox_h" => 3, "n42_nk_cao_tim_lo" => 50.0, "n08_bl_hien" => 1
    )
    d_lg50 = NB_TuBep_Pro.resolve_drawer_slide_spec({ "n30_nk_ray_loai" => 3, "n33_nk_dai_ray" => 500.0, "n42_nk_cao_tim_lo" => 50.0 }, 580.0, 18.0)
    assert_in_delta 50.0, d_lg50[:rail_z_screw], 0.1
    assert_in_delta 12.0, d_lg50[:rail_z_shift], 0.1
    zf7_hole = d_lg50[:holes].find { |h| h["panel"] == "door_back" }
    assert_in_delta 63.0, zf7_hole["z"], 0.1, "LEGRABOX door_back ZF7 Z must shift +12mm from 51 to 63mm"

    nk1_50  = find_part(inst_lg50, "Hop_NK1")
    run_l50 = nk1_50.entities.grep(Sketchup::Group).find { |g| g.name == "Ray_Hop_Trai" }
    fl_l50  = run_l50.entities.grep(Sketchup::Group).find { |g| g.name == "BanMa_BatHoi_RayHop" }
    bot_50  = nk1_50.entities.grep(Sketchup::Group).find { |g| g.name == "Day_NK_RayHop" }
    cnc_50  = find_part(inst_lg50, "Lo_CNC_Hop_NK1")
    cnc_z50 = ((cnc_50.bounds.min.z + cnc_50.bounds.max.z) * 0.5).to_mm
    assert_in_delta 168.0, cnc_z50, 0.4, "LEGRABOX n42=50mm CNC screw centerline must move to 118 + 50 = 168mm"
    assert_in_delta 12.0, (bot_50.bounds.min.z - bot_0.bounds.min.z).to_mm, 0.3, "LEGRABOX 3D bottom must lift +12mm in lockstep with rail Z"
    assert fl_l50.bounds.min.z.to_mm <= cnc_z50 - 4.0 && fl_l50.bounds.max.z.to_mm >= cnc_z50 + 4.0,
           "LEGRABOX 3D L-flange must lift with drawer to enclose Z=#{cnc_z50.round(1)}mm"

    sp_lg50  = NB_TuBep_Pro.extract_cabinet_spec(inst_lg50, 1)
    bom_txt  = sp_lg50[:bom][:hardware].map { |h| "#{h[:item]} #{h[:note]}" }.join(" | ")
    assert_includes bom_txt, "Z=50mm"
    assert_includes bom_txt, "min 38"
    html_lg50 = NB_TuBep_Pro.generate_drawing_html([sp_lg50], { "drawing_type" => "both", "paper" => "A3" })
    assert_includes html_lg50, "Z=50"
    assert_includes html_lg50, "min 38"
    svgs_lg50 = html_lg50.scan(%r{<svg\b.*?</svg>}m)
    refute_empty svgs_lg50
    svgs_lg50.each_with_index do |svg_s, idx|
      doc = REXML::Document.new(svg_s)
      assert_equal "svg", doc.root.name, "V51.2 LEGRABOX Z=50 SVG ##{idx + 1} invalid XML"
      refute_match(/height="-\d/, svg_s, "V51.2 LEGRABOX Z=50 SVG ##{idx + 1} has negative rect height")
    end

    # 4. MOVENTO adjustable (n42=48 -> +10mm shift) & clamp (32 -> 38mm): 3D box, runner, rear O6 pin & CNC holes all lift +10mm together!
    d_mv_c = NB_TuBep_Pro.resolve_drawer_slide_spec({ "n30_nk_ray_loai" => 4, "n42_nk_cao_tim_lo" => 32.0 }, 580.0, 18.0)
    assert_in_delta 38.0, d_mv_c[:rail_z_screw], 0.1, "MOVENTO n42=32mm must clamp to min 38mm"

    inst_mv0, _ = build_cab(
      "a01_ten_module" => "V51_2_MV_Z38", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "m01_cao_chan" => 100.0, "m02_day_van" => 18.0, "n06_kieu_mo" => 3, "n30_nk_ray_loai" => 4,
      "n42_nk_cao_tim_lo" => 0.0, "n08_bl_hien" => 1
    )
    inst_mv48, _ = build_cab(
      "a01_ten_module" => "V51_2_MV_Z48", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "m01_cao_chan" => 100.0, "m02_day_van" => 18.0, "n06_kieu_mo" => 3, "n30_nk_ray_loai" => 4,
      "n42_nk_cao_tim_lo" => 48.0, "n08_bl_hien" => 1
    )
    mv0_bot  = find_part(inst_mv0, "Hop_NK1").entities.grep(Sketchup::Group).find { |g| g.name == "Day_NK_RayAm_Thut13" }
    mv48_bot = find_part(inst_mv48, "Hop_NK1").entities.grep(Sketchup::Group).find { |g| g.name == "Day_NK_RayAm_Thut13" }
    mv0_pin  = find_part(inst_mv0, "Hop_NK1").entities.grep(Sketchup::Group).find { |g| g.name == "Lo_Moc_Hau_O6" }
    mv48_pin = find_part(inst_mv48, "Hop_NK1").entities.grep(Sketchup::Group).find { |g| g.name == "Lo_Moc_Hau_O6" }
    mv48_run = find_part(inst_mv48, "Hop_NK1").entities.grep(Sketchup::Group).find { |g| g.name == "Ray_Movento_Trai" }
    mv48_cnc = find_part(inst_mv48, "Lo_CNC_Hop_NK1")
    mv48_cz  = ((mv48_cnc.bounds.min.z + mv48_cnc.bounds.max.z) * 0.5).to_mm
    assert_in_delta 166.0, mv48_cz, 0.4, "MOVENTO n42=48mm CNC holes must move to 118 + 48 = 166mm"
    assert_in_delta 10.0, (mv48_bot.bounds.min.z - mv0_bot.bounds.min.z).to_mm, 0.3, "MOVENTO 3D bottom must lift +10mm"
    assert_in_delta 10.0, (mv48_pin.bounds.min.z - mv0_pin.bounds.min.z).to_mm, 0.3, "MOVENTO rear O6 pin must lift +10mm"
    assert mv48_run.bounds.min.z.to_mm <= mv48_cz - 3.0 && mv48_run.bounds.max.z.to_mm >= mv48_cz + 3.0,
           "MOVENTO 3D runner flange must lift to enclose CNC screw Z=#{mv48_cz.round(1)}mm"

    # 5. TANDEM (min 37), TANDEMBOX (min 33), and Ray bi (min 20, custom 28 allowed)
    assert_in_delta 37.0, NB_TuBep_Pro.resolve_drawer_slide_spec({ "n30_nk_ray_loai" => 2, "n42_nk_cao_tim_lo" => 30.0 }, 580.0, 18.0)[:rail_z_screw], 0.1
    assert_in_delta 45.0, NB_TuBep_Pro.resolve_drawer_slide_spec({ "n30_nk_ray_loai" => 2, "n42_nk_cao_tim_lo" => 45.0 }, 580.0, 18.0)[:rail_z_screw], 0.1
    assert_in_delta 33.0, NB_TuBep_Pro.resolve_drawer_slide_spec({ "n30_nk_ray_loai" => 5, "n42_nk_cao_tim_lo" => 25.0 }, 580.0, 18.0)[:rail_z_screw], 0.1
    assert_in_delta 40.0, NB_TuBep_Pro.resolve_drawer_slide_spec({ "n30_nk_ray_loai" => 5, "n42_nk_cao_tim_lo" => 40.0 }, 580.0, 18.0)[:rail_z_screw], 0.1
    assert_in_delta 28.0, NB_TuBep_Pro.resolve_drawer_slide_spec({ "n30_nk_ray_loai" => 1, "n42_nk_cao_tim_lo" => 28.0 }, 580.0, 18.0)[:rail_z_screw], 0.1
    assert_in_delta 20.0, NB_TuBep_Pro.resolve_drawer_slide_spec({ "n30_nk_ray_loai" => 1, "n42_nk_cao_tim_lo" => 10.0 }, 580.0, 18.0)[:rail_z_screw], 0.1
  end

  # ---------------- V51.3: SLIDE AUDIT, BLUM/HAFELE HINGES, INOX CARO/WOOD CARCASS, 3D/2D SWINGS (< > ^ X), PAINTED GLASS BORDER ----------------
  def test_v51_3_hinge_brands_inox_caro_carcass_dashed_swings_and_painted_glass_border
    # 1. Slide Audit: Drawer front attaches cleanly behind Canh_NK (y0_thung + 1mm), stationary cabinet wall runner flange stays anchored at y0_thung + 3mm when pulled open!
    inst_lg_closed, _ = build_cab(
      "a01_ten_module" => "V51_3_LG_Closed", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "n01_loai_canh" => 1, "n06_kieu_mo" => 3, "n07_mo_cua" => 0, "n30_nk_ray_loai" => 3, "n33_nk_dai_ray" => 500.0, "n08_bl_hien" => 1
    )
    inst_lg_open, _ = build_cab(
      "a01_ten_module" => "V51_3_LG_Open", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "n01_loai_canh" => 1, "n06_kieu_mo" => 3, "n07_mo_cua" => 100, "n30_nk_ray_loai" => 3, "n33_nk_dai_ray" => 500.0, "n08_bl_hien" => 1
    )
    nk_cl   = find_part(inst_lg_closed, "Hop_NK1")
    nk_op   = find_part(inst_lg_open,   "Hop_NK1")
    side_cl = nk_cl.entities.grep(Sketchup::Group).find { |g| g.name == "ThanhKimLoai_Trai" }
    side_op = nk_op.entities.grep(Sketchup::Group).find { |g| g.name == "ThanhKimLoai_Trai" }
    fl_cl   = nk_cl.entities.grep(Sketchup::Group).find { |g| g.name == "Ray_Hop_Trai" }.entities.grep(Sketchup::Group).find { |g| g.name == "BanMa_BatHoi_RayHop" }
    fl_op   = nk_op.entities.grep(Sketchup::Group).find { |g| g.name == "Ray_Hop_Trai" }.entities.grep(Sketchup::Group).find { |g| g.name == "BanMa_BatHoi_RayHop" }
    # For n01=1 (wood 18mm + 2mm gap): y0_thung = 20.0 -> drawer front = 21.0mm, stationary cabinet flange = 23.0mm!
    assert_in_delta 21.0, side_cl.bounds.min.y.to_mm, 0.2, "Closed LEGRABOX front must align at y0_thung + 1.0 = 21mm (no air gap behind Canh_NK)"
    assert side_op.bounds.min.y.to_mm < -100.0, "Pulled-open LEGRABOX side must slide forward (-Y)"
    assert_in_delta 23.0, fl_cl.bounds.min.y.to_mm, 0.2, "Closed LEGRABOX cabinet flange must start at y0_thung + 3.0 = 23mm (34mm before Y=37 hole)"
    assert_in_delta 23.0, fl_op.bounds.min.y.to_mm, 0.2, "Pulled-open LEGRABOX stationary cabinet flange MUST remain anchored at y0_thung + 3.0 = 23mm!"

    # Also verify MOVENTO concealed runner flange stays anchored when pulled open & Hafele Matrix UM uses 16mm bottom + 18mm LT margin
    inst_mv_open, _ = build_cab(
      "a01_ten_module" => "V51_3_MV_Open", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "n01_loai_canh" => 1, "n06_kieu_mo" => 3, "n07_mo_cua" => 100, "n30_nk_ray_loai" => 4, "n33_nk_dai_ray" => 500.0
    )
    mv_run = find_part(inst_mv_open, "Hop_NK1").entities.grep(Sketchup::Group).find { |g| g.name == "Ray_Movento_Trai" }
    mv_fl  = mv_run.entities.grep(Sketchup::Group).find { |g| g.name == "Thanh_Bat_Hoi" }
    mv_trk = mv_run.entities.grep(Sketchup::Group).find { |g| g.name == "Ray_Truot_Day" }
    assert_in_delta 23.0, mv_fl.bounds.min.y.to_mm, 0.2, "MOVENTO stationary cabinet flange must stay anchored at y0_thung + 3.0"
    assert mv_trk.bounds.min.y.to_mm < -100.0, "MOVENTO moving bottom track must slide forward with drawer"

    d_hum = NB_TuBep_Pro.resolve_drawer_slide_spec({ "n30_nk_ray_loai" => 6 }, 536.0, 18.0)
    assert_in_delta 16.0,  d_hum[:bot_thk],      0.1, "Hafele Matrix UM bottom thickness must be 16mm"
    assert_in_delta 13.0,  d_hum[:back_notch_h], 0.1, "Hafele Matrix UM rear notch height must be 13mm"
    assert_in_delta 500.0, d_hum[:slide_len],    0.1, "Hafele Matrix UM with LT=518 (536-18) must allow NL=500mm (LT min = NL+18)"

    # 2. Hinge Brand Selection: Blum 71B3550 (45 / 9.5, depth 13mm) vs Hafele 311.04.500 (48 / 6.0, depth 12mm)
    inst_bl_blum, _ = build_cab(
      "a01_ten_module" => "V51_3_BlumHinge", "lenx" => 500.0, "leny" => 600.0, "lenz" => 840.0,
      "n01_loai_canh" => 1, "n06_kieu_mo" => 1, "n08_bl_hien" => 1, "n43_bl_hang" => 1
    )
    inst_bl_haf, _ = build_cab(
      "a01_ten_module" => "V51_3_HafeleHinge", "lenx" => 500.0, "leny" => 600.0, "lenz" => 840.0,
      "n01_loai_canh" => 1, "n06_kieu_mo" => 1, "n08_bl_hien" => 1, "n43_bl_hang" => 2
    )
    cnc_faces_of = lambda do |inst|
      canh = find_part(inst, "Canh_Trai")
      pan  = canh.entities.grep(Sketchup::Group).find { |g| g.name == "Tam_Go" }
      pan.entities.grep(Sketchup::Face).select { |f| f.material && f.material.name == "NB_Long_Chen_CNC" }
    end
    bf_blum = cnc_faces_of.call(inst_bl_blum)
    bf_haf  = cnc_faces_of.call(inst_bl_haf)
    refute_empty bf_blum
    refute_empty bf_haf
    # Blum cup depth = 13.0mm -> min Y on 18mm door = 5.0mm; Hafele cup depth = 12.0mm -> min Y = 6.0mm
    min_y_blum = bf_blum.map { |f| f.bounds.min.y.to_mm }.min
    min_y_haf  = bf_haf.map  { |f| f.bounds.min.y.to_mm }.min
    assert_in_delta 5.0, min_y_blum, 0.2, "Blum 71B3550 cup must bore 13mm deep (min_y=5.0 on 18mm door)"
    assert_in_delta 6.0, min_y_haf,  0.2, "Hafele 311.04.500 cup must bore 12mm deep (min_y=6.0 on 18mm door)"
    # Screw hole X center: Blum = 21.5 + 9.5 = 31.0mm (max x ~ 33.2), Hafele = 21.5 + 6.0 = 27.5mm (max x of small screw ~ 29.7; cup max x is 21.5 + 17.5 = 39.0)
    small_x_centers = lambda do |faces|
      faces.select { |f| f.bounds.width.to_mm < 6.0 && f.bounds.width.to_mm > 2.0 && f.bounds.height.to_mm < 0.5 }
           .map { |f| ((f.bounds.min.x + f.bounds.max.x) * 0.5).to_mm }.uniq { |v| v.round(1) }
    end
    assert_in_delta 31.0, small_x_centers.call(bf_blum).first, 0.3, "Blum screw offset must be 21.5 + 9.5 = 31.0mm"
    assert_in_delta 27.5, small_x_centers.call(bf_haf).first,  0.3, "Hafele screw offset must be 21.5 + 6.0 = 27.5mm"

    sp_blum = NB_TuBep_Pro.extract_cabinet_spec(inst_bl_blum, 1)
    sp_haf  = NB_TuBep_Pro.extract_cabinet_spec(inst_bl_haf, 2)
    hw_blum = sp_blum[:bom][:hardware].map { |h| "#{h[:item]} #{h[:note]}" }.join(" ")
    hw_haf  = sp_haf[:bom][:hardware].map  { |h| "#{h[:item]} #{h[:note]}" }.join(" ")
    assert_includes hw_blum, "Blum"
    assert_includes hw_blum, "71B3550"
    assert_includes hw_blum, "45 / 9.5"
    assert_includes hw_haf,  "Häfele"
    assert_includes hw_haf,  "311.04.500"
    assert_includes hw_haf,  "48 / 6.0"
    html_haf = NB_TuBep_Pro.generate_drawing_html([sp_haf], { "drawing_type" => "both", "paper" => "A3" })
    assert_includes html_haf, "Häfele"
    assert_includes html_haf, "311.04.500"
    assert_includes html_haf, "48 / 6.0"

    # 3. Carcass Material & Color Selection: Inox 304 van caro + Go van + Go tron custom color
    inst_inox, _ = build_cab(
      "a01_ten_module" => "V51_3_InoxCaro", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "m15_vl_thung" => 2, "c09_mau_thung_tu" => "#6E757C", "n01_loai_canh" => 1, "n06_kieu_mo" => 2
    )
    hoi_inox = find_part(inst_inox, "Hoi_Trai")
    mat_inox = hoi_inox.entities.grep(Sketchup::Face).first.material
    assert_equal "NB_Thung_InoxCaro_6E757C", mat_inox.name
    refute_nil mat_inox.texture, "Inox 304 caro carcass MUST assign tex_inox_caro.png texture"
    assert mat_inox.texture.filename.end_with?("tex_inox_caro.png")
    assert_in_delta 64.0, mat_inox.texture.width.to_mm, 0.2

    sp_inox = NB_TuBep_Pro.extract_cabinet_spec(inst_inox, 1)
    assert sp_inox[:bom][:panels].any? { |p| p[:mat].include?("Inox 304 vân caro (#6E757C)") }, "BOM must list Inox 304 van caro + hex color"
    html_inox = NB_TuBep_Pro.generate_drawing_html([sp_inox], { "drawing_type" => "both", "paper" => "A3" })
    assert_includes html_inox, 'class="nb-inox-caro-pat"'
    assert_includes html_inox, 'fill="url(#nb-inox-caro-'
    html_inox.scan(%r{<svg\b.*?</svg>}m).each_with_index do |svg_s, si|
      assert_equal "svg", REXML::Document.new(svg_s).root.name, "Inox caro SVG ##{si + 1} invalid XML"
    end

    inst_govan, _ = build_cab(
      "a01_ten_module" => "V51_3_GoVan", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "m15_vl_thung" => 3, "c09_mau_thung_tu" => "#7A5840", "n01_loai_canh" => 1, "n06_kieu_mo" => 1
    )
    mat_govan = find_part(inst_govan, "Hoi_Trai").entities.grep(Sketchup::Face).first.material
    assert_equal "NB_Thung_GoVan_7A5840", mat_govan.name
    refute_nil mat_govan.texture
    assert mat_govan.texture.filename.end_with?("tex_go_thung.png")
    assert_in_delta 280.0, mat_govan.texture.width.to_mm, 0.2
    sp_govan = NB_TuBep_Pro.extract_cabinet_spec(inst_govan, 1)
    assert sp_govan[:bom][:panels].any? { |p| p[:mat].include?("Ván thùng gỗ vân (#7A5840)") }

    inst_gotron, _ = build_cab(
      "a01_ten_module" => "V51_3_GoTronCustom", "lenx" => 600.0, "leny" => 600.0, "lenz" => 840.0,
      "m15_vl_thung" => 1, "c09_mau_thung_tu" => "#DCDAD5", "n01_loai_canh" => 1, "n06_kieu_mo" => 1
    )
    mat_gotron = find_part(inst_gotron, "Hoi_Trai").entities.grep(Sketchup::Face).first.material
    assert_equal "NB_Thung_Go_DCDAD5", mat_gotron.name
    assert_nil mat_gotron.texture

    # 4. Optional 3D Dashed Door Swings (Tag 04_Ky_Hieu_Chieu_Canh) + Exact Convention (< left, > right, ^ lift, X drawer) in 3D, 2D SVG & DXF
    inst_sw_lr, _ = build_cab(
      "a01_ten_module" => "V51_3_SwingLR", "lenx" => 800.0, "leny" => 600.0, "lenz" => 840.0,
      "n01_loai_canh" => 1, "n06_kieu_mo" => 2, "n44_hien_net_dut_canh" => 1
    )
    inst_sw_dr, _ = build_cab(
      "a01_ten_module" => "V51_3_SwingDrawer", "lenx" => 600.0, "leny" => 600.0, "lenz" => 840.0,
      "n01_loai_canh" => 1, "n06_kieu_mo" => 3, "n44_hien_net_dut_canh" => 1
    )
    inst_sw_lf, _ = build_cab(
      "a01_ten_module" => "V51_3_SwingLift", "a02_he_tu" => 2, "lenx" => 800.0, "leny" => 350.0, "lenz" => 700.0, "m01_cao_chan" => 0.0,
      "n01_loai_canh" => 1, "n06_kieu_mo" => 8, "n44_hien_net_dut_canh" => 1
    )
    inst_sw_off, _ = build_cab(
      "a01_ten_module" => "V51_3_SwingOff", "lenx" => 600.0, "leny" => 600.0, "lenz" => 840.0,
      "n01_loai_canh" => 1, "n06_kieu_mo" => 1, "n44_hien_net_dut_canh" => 0
    )
    sym_l  = find_part(inst_sw_lr, "Canh_Trai").entities.grep(Sketchup::Group).find { |g| g.name == "KyHieu_ChieuMo_Canh" }
    sym_r  = find_part(inst_sw_lr, "Canh_Phai").entities.grep(Sketchup::Group).find { |g| g.name == "KyHieu_ChieuMo_Canh" }
    sym_dr = find_part(inst_sw_dr, "Canh_NK1").entities.grep(Sketchup::Group).find  { |g| g.name == "KyHieu_ChieuMo_Canh" }
    sym_lf = find_part(inst_sw_lf, "Canh_Lat_Blum").entities.grep(Sketchup::Group).find { |g| g.name == "KyHieu_ChieuMo_Canh" }
    sym_no = find_part(inst_sw_off, "Canh_Trai").entities.grep(Sketchup::Group).find { |g| g.name == "KyHieu_ChieuMo_Canh" }
    refute_nil sym_l
    refute_nil sym_r
    refute_nil sym_dr
    refute_nil sym_lf
    assert_nil sym_no, "n44_hien_net_dut_canh=0 must NOT generate 3D KyHieu_ChieuMo_Canh"
    assert_equal "04_Ky_Hieu_Chieu_Canh", sym_l.layer.name

    # Verify 3D dashed edge geometry matches user's exact direction rule:
    # - Left door (<): vertices near x_min all sit near mid-Z, while vertices near x_max span top & bottom Z!
    l_pts = sym_l.entities.grep(Sketchup::Edge).flat_map { |e| [e.start.position, e.end.position] }
    lx0 = l_pts.map { |p| p.x.to_mm }.min; lx1 = l_pts.map { |p| p.x.to_mm }.max
    lz_near_left  = l_pts.select { |p| (p.x.to_mm - lx0).abs < 20.0 }.map { |p| p.z.to_mm }
    lz_near_right = l_pts.select { |p| (p.x.to_mm - lx1).abs < 20.0 }.map { |p| p.z.to_mm }
    assert (lz_near_left.max - lz_near_left.min) < 80.0,  "3D :left arrow tip MUST point LEFT (<) at mid-Z"
    assert (lz_near_right.max - lz_near_right.min) > 400.0, "3D :left arrow base MUST open on RIGHT"

    # - Right door (>): vertices near x_max converge at mid-Z, while vertices near x_min span top & bottom Z!
    r_pts = sym_r.entities.grep(Sketchup::Edge).flat_map { |e| [e.start.position, e.end.position] }
    rx0 = r_pts.map { |p| p.x.to_mm }.min; rx1 = r_pts.map { |p| p.x.to_mm }.max
    rz_near_right = r_pts.select { |p| (p.x.to_mm - rx1).abs < 20.0 }.map { |p| p.z.to_mm }
    rz_near_left  = r_pts.select { |p| (p.x.to_mm - rx0).abs < 20.0 }.map { |p| p.z.to_mm }
    assert (rz_near_right.max - rz_near_right.min) < 80.0,  "3D :right arrow tip MUST point RIGHT (>)"
    assert (rz_near_left.max - rz_near_left.min) > 400.0,   "3D :right arrow base MUST open on LEFT"

    # - Drawer (X): corners exist near ALL 4 corners (BL, BR, TL, TR)!
    d_pts = sym_dr.entities.grep(Sketchup::Edge).flat_map { |e| [e.start.position, e.end.position] }
    dx0 = d_pts.map { |p| p.x.to_mm }.min; dx1 = d_pts.map { |p| p.x.to_mm }.max
    dz0 = d_pts.map { |p| p.z.to_mm }.min; dz1 = d_pts.map { |p| p.z.to_mm }.max
    [[dx0, dz0], [dx1, dz0], [dx0, dz1], [dx1, dz1]].each do |cx_c, cz_c|
      assert d_pts.any? { |p| (p.x.to_mm - cx_c).abs < 15.0 && (p.z.to_mm - cz_c).abs < 15.0 },
             "3D :drawer X symbol must reach corner (#{cx_c.round(1)}, #{cz_c.round(1)})"
    end

    # Verify 2D SVG exact coordinates & symmetry: :left tip on left edge (<), :right tip on right edge (>), :drawer has 2 full-width crossing diagonals (X)!
    sp_sw_lr = NB_TuBep_Pro.extract_cabinet_spec(inst_sw_lr, 1)
    sp_sw_dr = NB_TuBep_Pro.extract_cabinet_spec(inst_sw_dr, 2)
    sp_sw_lf = NB_TuBep_Pro.extract_cabinet_spec(inst_sw_lf, 3)
    html_sw  = NB_TuBep_Pro.generate_drawing_html([sp_sw_lr, sp_sw_dr, sp_sw_lf], { "drawing_type" => "technical", "paper" => "A3" })
    left_poly  = html_sw[/<polyline data-door="Canh_Trai" data-swing="left" points="([^"]+)"/, 1]
    right_poly = html_sw[/<polyline data-door="Canh_Phai" data-swing="right" points="([^"]+)"/, 1]
    lift_poly  = html_sw[/<polyline data-door="Canh_Lat_Blum" data-swing="lift_up" points="([^"]+)"/, 1]
    refute_nil left_poly
    refute_nil right_poly
    refute_nil lift_poly
    lp = left_poly.split.map  { |s| s.split(",").map(&:to_f) }
    rp = right_poly.split.map { |s| s.split(",").map(&:to_f) }
    fp = lift_poly.split.map  { |s| s.split(",").map(&:to_f) }
    assert lp[1][0] < lp[0][0] - 20.0 && (lp[0][0] - lp[2][0]).abs < 1.0, "2D SVG :left arrow (<) must be vertically symmetric & point LEFT, got #{left_poly}"
    assert rp[1][0] > rp[0][0] + 20.0 && (rp[0][0] - rp[2][0]).abs < 1.0, "2D SVG :right arrow (>) must be vertically symmetric & point RIGHT, got #{right_poly}"
    assert_in_delta((fp[0][0] + fp[2][0]) * 0.5, fp[1][0], 1.5, "2D SVG :lift_up arrow (^) tip must be dead-center horizontally, got #{lift_poly}")
    drawer_lines = html_sw.scan(/<line data-door="Canh_NK1" data-swing="drawer" x1="([\d.]+)" y1="([\d.]+)" x2="([\d.]+)" y2="([\d.]+)"/)
    assert drawer_lines.size >= 2, "2D SVG :drawer MUST render X using 2 diagonal <line> elements"
    d1 = drawer_lines[0].map(&:to_f); d2 = drawer_lines[1].map(&:to_f)
    assert_in_delta d1[0], d2[0], 1.0, "2D SVG :drawer X both diagonals must start at exact same left X (p_bl.x == p_tl.x)"
    assert_in_delta d1[2], d2[2], 1.0, "2D SVG :drawer X both diagonals must end at exact same right X (p_tr.x == p_br.x)"
    assert (d1[2] - d1[0]).abs > 40.0 && (d2[2] - d2[0]).abs > 40.0, "2D SVG :drawer X diagonals must span full drawer width"

    # Verify DXF emits DOOR_SWING for all swing types without errors
    dxf_sw = NB_TuBep_Pro.generate_dxf_2d([sp_sw_lr, sp_sw_dr])
    assert_includes dxf_sw, "DOOR_SWING"

    # 5. Painted Glass Border for Transparent/Open Glass Doors (CK53, CK20 & glass_wood)
    inst_sv53, _ = build_cab(
      "a01_ten_module" => "V51_3_KinhSonVien53", "lenx" => 800.0, "leny" => 350.0, "lenz" => 700.0, "a02_he_tu" => 2, "m01_cao_chan" => 0.0,
      "n01_loai_canh" => 4, "n20_kieu_kinh" => 2, "n21_kinh_alpha" => 30.0, "n06_kieu_mo" => 2,
      "n45_kinh_son_vien" => 1, "n46_rong_son_vien" => 55.0, "c10_mau_son_vien" => "#1C1F24"
    )
    inst_sv20, _ = build_cab(
      "a01_ten_module" => "V51_3_KinhSonVien20", "lenx" => 450.0, "leny" => 350.0, "lenz" => 700.0, "a02_he_tu" => 2, "m01_cao_chan" => 0.0,
      "n01_loai_canh" => 3, "n20_kieu_kinh" => 2, "n21_kinh_alpha" => 30.0, "n06_kieu_mo" => 1,
      "n45_kinh_son_vien" => 1, "n46_rong_son_vien" => 28.0, "c10_mau_son_vien" => "#3F444C"
    )
    inst_sv_off, _ = build_cab(
      "a01_ten_module" => "V51_3_KinhKhongSonVien", "lenx" => 450.0, "leny" => 350.0, "lenz" => 700.0, "a02_he_tu" => 2, "m01_cao_chan" => 0.0,
      "n01_loai_canh" => 4, "n20_kieu_kinh" => 2, "n06_kieu_mo" => 1, "n45_kinh_son_vien" => 0
    )
    sv53_grp = find_part(inst_sv53, "Canh_Trai").entities.grep(Sketchup::Group).find { |g| g.name == "Vien_Son_Kinh" }
    sv20_grp = find_part(inst_sv20, "Canh_Trai").entities.grep(Sketchup::Group).find { |g| g.name == "Vien_Son_Kinh" }
    sv0_grp  = find_part(inst_sv_off, "Canh_Trai").entities.grep(Sketchup::Group).find { |g| g.name == "Vien_Son_Kinh" }
    refute_nil sv53_grp, "CK53 with n45=1 must create Vien_Son_Kinh"
    refute_nil sv20_grp, "CK20 with n45=1 must create Vien_Son_Kinh"
    assert_nil sv0_grp,  "CK53 with n45=0 must NOT create Vien_Son_Kinh"

    sv53_mat = sv53_grp.entities.grep(Sketchup::Face).first.material
    assert_equal "NB_KinhSonVien_1C1F24", sv53_mat.name
    assert_in_delta 1.0, sv53_mat.alpha, 0.01, "Painted glass border must be 100% opaque"

    # Verify exact border width 55mm on CK53 by inspecting unique X vertices of the 4 mitered strips
    xs53 = sv53_grp.entities.grep(Sketchup::Face).flat_map { |f| f.pts.map { |p| p.x.to_mm.round(1) } }.uniq.sort
    assert_in_delta 55.0, (xs53[1] - xs53[0]), 0.3, "CK53 painted border width must equal n46_rong_son_vien = 55mm"
    xs20 = sv20_grp.entities.grep(Sketchup::Face).flat_map { |f| f.pts.map { |p| p.x.to_mm.round(1) } }.uniq.sort
    assert_in_delta 28.0, (xs20[1] - xs20[0]), 0.3, "CK20 painted border width must equal n46_rong_son_vien = 28mm"

    # Verify 2D classification keeps Vien_Son_Kinh opaque (:door) & BOM mentions Kính sơn viền 55mm (#1C1F24)
    sp_sv53 = NB_TuBep_Pro.extract_cabinet_spec(inst_sv53, 1)
    assert sp_sv53[:geom_local][:faces].any? { |f| f[:leaf_grp] == "Vien_Son_Kinh" && f[:cat] == :door && f[:alpha] >= 0.99 },
           "Vien_Son_Kinh must be classified as opaque :door in 2D projection"
    assert_includes sp_sv53[:door_mat_label], "Kính sơn viền 55mm (#1C1F24)"
    assert sp_sv53[:bom][:doors].any? { |d| d[:mat].include?("Kính sơn viền 55mm") }
  end
end
