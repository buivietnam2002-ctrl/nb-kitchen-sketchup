# ==============================================================================
# SketchUp Extension Loader: NB Tu Bep Pro V51.3 (Pure Ruby + Auto-Update GitHub)
# Install via: Extensions > Extension Manager > Install Extension...
# ==============================================================================
require 'sketchup.rb'
require 'extensions.rb'

module NB_TuBep_Pro
  unless file_loaded?(__FILE__)
    ext = SketchupExtension.new('NB Tu Bep Pro (V51.3)', 'nb_tu_bep_pro/main')
    ext.description = 'He module Tu Bep NB All-In-One V51.3 (Chuan hoa ray Blum/Hafele neo ban ma co dinh + Tuy chon ban le Blum 45/9.5 & Hafele 48/6.0 + Vat lieu thung Inox 304 van caro / Go van & mau thung + Net dut chieu canh 3D/2D < > ^ X + Kinh son vien tuy chinh mm + Ban ve 2D & BOM).'
    ext.version     = '51.3'
    ext.copyright   = 'NB Cabinet System'
    ext.creator     = 'Nam Bui - NB CAD'
    Sketchup.register_extension(ext, true)
    file_loaded(__FILE__)
  end
end
