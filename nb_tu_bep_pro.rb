# ==============================================================================
# SketchUp Extension Loader: NB Tu Bep Pro V48.0 (Pure Ruby + Auto-Update GitHub)
# Install via: Extensions > Extension Manager > Install Extension...
# ==============================================================================
require 'sketchup.rb'
require 'extensions.rb'

module NB_TuBep_Pro
  unless file_loaded?(__FILE__)
    ext = SketchupExtension.new('NB Tu Bep Pro (V48.2)', 'nb_tu_bep_pro/main')
    ext.description = 'He module Tu Bep NB All-In-One V48.2 (Sua thong bao loi ngan gon khi Apps Script tra ve HTML cu thay vi JSON + Chiếu thực 3D->2D & Nét đứt cánh + Đồng bộ Google Sheet).'
    ext.version     = '48.2'
    ext.copyright   = 'NB Cabinet System'
    ext.creator     = 'Nam Bui - NB CAD'
    Sketchup.register_extension(ext, true)
    file_loaded(__FILE__)
  end
end
