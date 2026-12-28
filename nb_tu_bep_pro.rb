# ==============================================================================
# SketchUp Extension Loader: NB Tu Bep Pro V47.0 (Pure Ruby + Auto-Update GitHub)
# Install via: Extensions > Extension Manager > Install Extension...
# ==============================================================================
require 'sketchup.rb'
require 'extensions.rb'

module NB_TuBep_Pro
  unless file_loaded?(__FILE__)
    ext = SketchupExtension.new('NB Tu Bep Pro (V47.0)', 'nb_tu_bep_pro/main')
    ext.description = 'He module Tu Bep NB All-In-One V47.0 (7 ket cau thung + Khau tu da hang muc + Canh ngan keo mo don + Canh lat don/doi Blum HF & Piston 2 tang + Xuat Ban Ve Ky Thuat 2D chuan CAD 2D NB + NB Dim Tu Pro + Auto-Update GitHub).'
    ext.version     = '47.0'
    ext.copyright   = 'NB Cabinet System'
    ext.creator     = 'Nam Bui - NB CAD'
    Sketchup.register_extension(ext, true)
    file_loaded(__FILE__)
  end
end
