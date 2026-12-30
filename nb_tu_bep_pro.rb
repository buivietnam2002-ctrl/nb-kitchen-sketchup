# ==============================================================================
# SketchUp Extension Loader: NB Tu Bep Pro V50.2 (Pure Ruby + Auto-Update GitHub)
# Install via: Extensions > Extension Manager > Install Extension...
# ==============================================================================
require 'sketchup.rb'
require 'extensions.rb'

module NB_TuBep_Pro
  unless file_loaded?(__FILE__)
    ext = SketchupExtension.new('NB Tu Bep Pro (V50.2)', 'nb_tu_bep_pro/main')
    ext.description = 'He module Tu Bep NB All-In-One V50.2 (Chan nhua chinh thu truoc & cach tuong sau + Op hoi tuy chinh chieu cao + Bo phu kien 3D chuyen sang tu setup thong so & dinh vi lo CNC + Kinh canh mac dinh mau kem).'
    ext.version     = '50.2'
    ext.copyright   = 'NB Cabinet System'
    ext.creator     = 'Nam Bui - NB CAD'
    Sketchup.register_extension(ext, true)
    file_loaded(__FILE__)
  end
end
