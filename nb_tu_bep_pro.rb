# ==============================================================================
# SketchUp Extension Loader: NB Tu Bep Pro V51.0 (Pure Ruby + Auto-Update GitHub)
# Install via: Extensions > Extension Manager > Install Extension...
# ==============================================================================
require 'sketchup.rb'
require 'extensions.rb'

module NB_TuBep_Pro
  unless file_loaded?(__FILE__)
    ext = SketchupExtension.new('NB Tu Bep Pro (V51.0)', 'nb_tu_bep_pro/main')
    ext.description = 'He module Tu Bep NB All-In-One V51.0 (He thong 7 loai ray truot Blum TANDEM 560H, MOVENTO 760H/766H, LEGRABOX 750/753, TANDEMBOX & Hafele Matrix + Phu kien day hop 3D chi tiet: khoa cam T51.1700.04/T51.7601, thanh on dinh ZS7M, TIP-ON BLUMOTION + Tu dong tich hop to ban ve ky thuat Blum 2D & BOM ma phu kien).'
    ext.version     = '51.0'
    ext.copyright   = 'NB Cabinet System'
    ext.creator     = 'Nam Bui - NB CAD'
    Sketchup.register_extension(ext, true)
    file_loaded(__FILE__)
  end
end
