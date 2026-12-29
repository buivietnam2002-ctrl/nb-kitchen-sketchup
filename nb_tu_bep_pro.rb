# ==============================================================================
# SketchUp Extension Loader: NB Tu Bep Pro V48.0 (Pure Ruby + Auto-Update GitHub)
# Install via: Extensions > Extension Manager > Install Extension...
# ==============================================================================
require 'sketchup.rb'
require 'extensions.rb'

module NB_TuBep_Pro
  unless file_loaded?(__FILE__)
    ext = SketchupExtension.new('NB Tu Bep Pro (V48.1)', 'nb_tu_bep_pro/main')
    ext.description = 'He module Tu Bep NB All-In-One V48.1 (Chiếu thực 3D->2D & Chụp Camera SketchUp giữ nguyên kết cấu thùng/cánh + Nét đứt chiều mở cánh + Đăng nhập & Đồng bộ 2 chiều Google Sheet qua Ruby + Chromium TLS fallback).'
    ext.version     = '48.1'
    ext.copyright   = 'NB Cabinet System'
    ext.creator     = 'Nam Bui - NB CAD'
    Sketchup.register_extension(ext, true)
    file_loaded(__FILE__)
  end
end
