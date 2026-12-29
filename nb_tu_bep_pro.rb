# ==============================================================================
# SketchUp Extension Loader: NB Tu Bep Pro V49.0 (Pure Ruby + Auto-Update GitHub)
# Install via: Extensions > Extension Manager > Install Extension...
# ==============================================================================
require 'sketchup.rb'
require 'extensions.rb'

module NB_TuBep_Pro
  unless file_loaded?(__FILE__)
    ext = SketchupExtension.new('NB Tu Bep Pro (V49.0)', 'nb_tu_bep_pro/main')
    ext.description = 'He module Tu Bep NB All-In-One V49.0 (Xuat 2 loai ban ve: Ket cau thung tu lap rap khong canh + Ban ve ky thuat co canh & net dut chieu mo + Dong bo Google Sheet).'
    ext.version     = '49.0'
    ext.copyright   = 'NB Cabinet System'
    ext.creator     = 'Nam Bui - NB CAD'
    Sketchup.register_extension(ext, true)
    file_loaded(__FILE__)
  end
end
