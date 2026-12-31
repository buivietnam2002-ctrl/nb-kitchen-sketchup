# ==============================================================================
# SketchUp Extension Loader: NB Tu Bep Pro V51.1 (Pure Ruby + Auto-Update GitHub)
# Install via: Extensions > Extension Manager > Install Extension...
# ==============================================================================
require 'sketchup.rb'
require 'extensions.rb'

module NB_TuBep_Pro
  unless file_loaded?(__FILE__)
    ext = SketchupExtension.new('NB Tu Bep Pro (V51.1)', 'nb_tu_bep_pro/main')
    ext.description = 'He module Tu Bep NB All-In-One V51.1 (Chan nhua tu thu 2 ben 20mm + Chuan hoa ray Blum 500/300mm + LEGRABOX khau day 38x8mm x 2 ben & Z=38mm + MOVENTO/TANDEM van day & hau 16mm phu xuong 13mm + Lo moc hau O6 chuan catalog Blum + Ban ve 2D & BOM).'
    ext.version     = '51.1'
    ext.copyright   = 'NB Cabinet System'
    ext.creator     = 'Nam Bui - NB CAD'
    Sketchup.register_extension(ext, true)
    file_loaded(__FILE__)
  end
end
