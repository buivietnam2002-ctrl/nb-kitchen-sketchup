# frozen_string_literal: true
# ==============================================================================
# NB TỦ BẾP ALL-IN-ONE V8 — SKETCHUP EXTENSION LOADER
# - Tương thích SketchUp 2020 - 2026 (Windows & macOS)
# - Tự động đồng bộ & cập nhật trực tiếp từ GitHub
# ==============================================================================

require 'sketchup.rb'
require 'extensions.rb'

module NBKitchenV8
  EXTENSION_ID      = 'nb_kitchen_v8'
  EXTENSION_NAME    = 'NB Tủ Bếp All-in-One V8'
  EXTENSION_VERSION = '8.0.0'
  EXTENSION_CREATOR = 'NB / KITPRO'

  unless file_loaded?(__FILE__)
    loader_path = File.join(__dir__, 'nb_kitchen_v8', 'main.rb')
    ex = SketchupExtension.new(EXTENSION_NAME, loader_path)
    ex.description = 'Hệ thiết kế tủ bếp 3D (Tủ dưới, Tủ treo, Tủ đứng), khấu tủ đa hạng mục, ' \
                     'cánh ngăn kéo mở đơn, cánh lật mở đơn/đôi (Blum HF & Piston), ' \
                     'bản vẽ kỹ thuật 2D chuẩn CAD 2D NB (SVG/PDF, DXF, BOM) và đồng bộ GitHub.'
    ex.version     = EXTENSION_VERSION
    ex.copyright   = '2026 NB / KITPRO'
    ex.creator     = EXTENSION_CREATOR
    Sketchup.register_extension(ex, true)
    file_loaded(__FILE__)
  end
end
