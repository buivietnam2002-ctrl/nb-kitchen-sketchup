# ==============================================================================
# SketchUp Extension Loader: NB Tu Bep Pro V48.0 (Pure Ruby + Auto-Update GitHub)
# Install via: Extensions > Extension Manager > Install Extension...
# ==============================================================================
require 'sketchup.rb'
require 'extensions.rb'

module NB_TuBep_Pro
  unless file_loaded?(__FILE__)
    ext = SketchupExtension.new('NB Tu Bep Pro (V48.0)', 'nb_tu_bep_pro/main')
    ext.description = 'He module Tu Bep NB All-In-One V48.0 (Chiếu thực 3D->2D & Chụp Camera SketchUp giữ nguyên kết cấu thùng/cánh + Nét đứt chiều mở cánh + Đăng nhập & Đồng bộ 2 chiều Google Sheet TaiKhoan/MaTran_PhanQuyen + 7 kết cấu thùng + Khấu đa hạng mục + Cánh ngăn kéo đơn + Cánh lật đơn/đôi Blum HF & Piston 2T + NB Dim Pro + Auto-Update GitHub).'
    ext.version     = '48.0'
    ext.copyright   = 'NB Cabinet System'
    ext.creator     = 'Nam Bui - NB CAD'
    Sketchup.register_extension(ext, true)
    file_loaded(__FILE__)
  end
end
