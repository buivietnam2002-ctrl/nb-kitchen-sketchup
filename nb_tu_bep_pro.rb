# ==============================================================================
# SketchUp Extension Loader: NB Tu Bep Pro V51.2 (Pure Ruby + Auto-Update GitHub)
# Install via: Extensions > Extension Manager > Install Extension...
# ==============================================================================
require 'sketchup.rb'
require 'extensions.rb'

module NB_TuBep_Pro
  unless file_loaded?(__FILE__)
    ext = SketchupExtension.new('NB Tu Bep Pro (V51.2)', 'nb_tu_bep_pro/main')
    ext.description = 'He module Tu Bep NB All-In-One V51.2 (Tuy chinh cao do tim lo ray tu day n42_nk_cao_tim_lo [LEGRABOX/MOVENTO min 38mm, TANDEM min 37mm, TANDEMBOX min 33mm] + Ray 3D LEGRABOX dang chu L chuan catalog Blum + Chan nhua thu 20mm + Ray Blum 500/300mm + Ban ve 2D & BOM).'
    ext.version     = '51.2'
    ext.copyright   = 'NB Cabinet System'
    ext.creator     = 'Nam Bui - NB CAD'
    Sketchup.register_extension(ext, true)
    file_loaded(__FILE__)
  end
end
