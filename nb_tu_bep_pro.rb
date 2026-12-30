# ==============================================================================
# SketchUp Extension Loader: NB Tu Bep Pro V50.1 (Pure Ruby + Auto-Update GitHub)
# Install via: Extensions > Extension Manager > Install Extension...
# ==============================================================================
require 'sketchup.rb'
require 'extensions.rb'

module NB_TuBep_Pro
  unless file_loaded?(__FILE__)
    ext = SketchupExtension.new('NB Tu Bep Pro (V50.1)', 'nb_tu_bep_pro/main')
    ext.description = 'He module Tu Bep NB All-In-One V50.1 (Fix modal tao ray & lag + Plan Builder 3D goc L chuan + Tuy chon dung tu + MRB & Tu lanh + Tay nang Blum chi lo CNC).'
    ext.version     = '50.1'
    ext.copyright   = 'NB Cabinet System'
    ext.creator     = 'Nam Bui - NB CAD'
    Sketchup.register_extension(ext, true)
    file_loaded(__FILE__)
  end
end
