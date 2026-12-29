# ==============================================================================
# SketchUp Extension Loader: NB Tu Bep Pro V50.0 (Pure Ruby + Auto-Update GitHub)
# Install via: Extensions > Extension Manager > Install Extension...
# ==============================================================================
require 'sketchup.rb'
require 'extensions.rb'

module NB_TuBep_Pro
  unless file_loaded?(__FILE__)
    ext = SketchupExtension.new('NB Tu Bep Pro (V50.0)', 'nb_tu_bep_pro/main')
    ext.description = 'He module Tu Bep NB All-In-One V50.0 (Dung Mat bang & Mat dung Hatch/Cua -> Tu dung 3D + He Ray Bi/Am/Hop CNC + Tao moi Phu kien tuy chinh + Xuat 2 loai ban ve + Google Sheet).'
    ext.version     = '50.0'
    ext.copyright   = 'NB Cabinet System'
    ext.creator     = 'Nam Bui - NB CAD'
    Sketchup.register_extension(ext, true)
    file_loaded(__FILE__)
  end
end
