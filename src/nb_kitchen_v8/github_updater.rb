# frozen_string_literal: true
# ==============================================================================
# NB TỦ BẾP V8 — BỘ ĐỒNG BỘ & CẬP NHẬT TỰ ĐỘNG TỪ GITHUB
# - Đọc version.json trực tiếp từ GitHub (raw.githubusercontent.com)
# - Tải các file mã nguồn mới về thư mục Plugins của SketchUp và reload nóng
# ==============================================================================

require 'json'
require 'net/http'
require 'openssl'
require 'uri'
require 'fileutils'
require_relative 'config'

module NBKitchenV8
  module GitHubUpdater
    MANIFEST_PATH = 'version.json'
    TIMEOUT_SEC   = 15

    def self.plugin_dir
      File.expand_path(__dir__)
    end

    def self.plugins_root_dir
      File.expand_path('..', plugin_dir)
    end

    def self.local_manifest_path
      File.join(plugin_dir, MANIFEST_PATH)
    end

    def self.local_version_info
      if File.exist?(local_manifest_path)
        data = JSON.parse(File.read(local_manifest_path, encoding: 'UTF-8')) rescue {}
        return {
          'version'   => data['version'] || Config::VERSION,
          'build'     => (data['build'] || 1).to_i,
          'updated'   => data['updated'] || '',
          'changelog' => data['changelog'] || []
        }
      end
      { 'version' => Config::VERSION, 'build' => 1, 'updated' => '', 'changelog' => [] }
    end

    def self.repo_settings(model = nil)
      owner  = Sketchup.read_default('NBKitchenV8', 'github_owner', Config::GITHUB_OWNER) rescue Config::GITHUB_OWNER
      repo   = Sketchup.read_default('NBKitchenV8', 'github_repo',  Config::GITHUB_REPO)  rescue Config::GITHUB_REPO
      branch = Sketchup.read_default('NBKitchenV8', 'github_branch', Config::GITHUB_BRANCH) rescue Config::GITHUB_BRANCH
      {
        owner:  owner.to_s.strip.empty?  ? Config::GITHUB_OWNER  : owner.to_s.strip,
        repo:   repo.to_s.strip.empty?   ? Config::GITHUB_REPO   : repo.to_s.strip,
        branch: branch.to_s.strip.empty? ? Config::GITHUB_BRANCH : branch.to_s.strip
      }
    end

    def self.save_repo_settings(owner:, repo:, branch: 'main')
      return unless defined?(Sketchup) && Sketchup.respond_to?(:write_default)
      Sketchup.write_default('NBKitchenV8', 'github_owner', owner.to_s.strip)
      Sketchup.write_default('NBKitchenV8', 'github_repo', repo.to_s.strip)
      Sketchup.write_default('NBKitchenV8', 'github_branch', branch.to_s.strip)
    end

    def self.raw_url(rel_path, settings = nil)
      s = settings || repo_settings
      clean = rel_path.to_s.sub(%r{\A/+}, '')
      "https://raw.githubusercontent.com/#{s[:owner]}/#{s[:repo]}/#{s[:branch]}/#{clean}?t=#{Time.now.to_i}"
    end

    def self.http_get(url_str, limit = 5)
      raise 'Quá số lần chuyển hướng HTTP' if limit <= 0
      uri = URI.parse(url_str)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = (uri.scheme == 'https')
      http.open_timeout = TIMEOUT_SEC
      http.read_timeout = TIMEOUT_SEC
      http.verify_mode = OpenSSL::SSL::VERIFY_PEER

      req = Net::HTTP::Get.new(uri.request_uri)
      req['User-Agent'] = "NBKitchenV8/#{Config::VERSION}"
      req['Cache-Control'] = 'no-cache'

      res = http.request(req)
      case res
      when Net::HTTPSuccess
        res.body.force_encoding('UTF-8')
      when Net::HTTPRedirection
        http_get(res['location'], limit - 1)
      else
        raise "HTTP #{res.code}: #{res.message} (#{uri.path})"
      end
    end

    # Kiểm tra phiên bản mới trên GitHub
    def self.check_for_updates(settings = nil)
      s = settings || repo_settings
      local = local_version_info
      body = http_get(raw_url(MANIFEST_PATH, s))
      remote = JSON.parse(body)

      has_update = compare_versions(remote['version'].to_s, local['version'].to_s) > 0 ||
                   remote['build'].to_i > local['build'].to_i

      {
        ok:         true,
        has_update: has_update,
        local:      local,
        remote:     remote,
        repo_url:   "https://github.com/#{s[:owner]}/#{s[:repo]}"
      }
    rescue StandardError => e
      {
        ok:         false,
        has_update: false,
        local:      local_version_info,
        error:      e.message
      }
    end

    # Tải toàn bộ file từ GitHub, sao lưu bản cũ, ghi đè an toàn và hot-reload
    def self.sync_now(settings = nil, force: false)
      s = settings || repo_settings
      check = check_for_updates(s)
      return check unless check[:ok]

      remote = check[:remote]
      files = remote['files']
      unless files.is_a?(Array) && !files.empty?
        return { ok: false, error: 'Manifest version.json trên GitHub không có danh sách file hợp lệ.' }
      end

      if !force && !check[:has_update]
        return {
          ok:      true,
          updated: false,
          message: "Bạn đang dùng phiên bản mới nhất (v#{remote['version']} - build #{remote['build']}).",
          remote:  remote
        }
      end

      # 1. Tải toàn bộ file vào bộ nhớ trước để đảm bảo không bị nửa chừng nếu rớt mạng
      downloaded = {}
      files.each do |entry|
        src_path = entry.is_a?(Hash) ? entry['src'].to_s : entry.to_s
        dst_rel  = entry.is_a?(Hash) ? entry['dst'].to_s : entry.to_s.sub(%r{\Asrc/}, '')
        validate_safe_rel_path!(dst_rel)
        content = http_get(raw_url(src_path, s))
        downloaded[dst_rel] = content
      end

      # 2. Ghi file vào thư mục Plugins của SketchUp
      root = plugins_root_dir
      written = []
      downloaded.each do |dst_rel, content|
        target = File.expand_path(dst_rel, root)
        unless target.start_with?(root + File::SEPARATOR) || target == root
          raise "Đường dẫn không an toàn: #{dst_rel}"
        end
        FileUtils.mkdir_p(File.dirname(target))
        tmp = "#{target}.nb_tmp"
        File.open(tmp, 'wb') { |f| f.write(content) }
        FileUtils.mv(tmp, target)
        written << dst_rel
      end

      # 3. Lưu lại version.json cục bộ
      File.open(local_manifest_path, 'wb') { |f| f.write(JSON.pretty_generate(remote)) }

      # 4. Reload nóng các module Ruby
      reload_modules!

      {
        ok:      true,
        updated: true,
        count:   written.length,
        version: remote['version'],
        build:   remote['build'],
        message: "Đã đồng bộ thành công #{written.length} tệp từ GitHub (v#{remote['version']} build #{remote['build']})!",
        remote:  remote
      }
    rescue StandardError => e
      { ok: false, error: "Lỗi đồng bộ GitHub: #{e.message}" }
    end

    def self.validate_safe_rel_path!(rel)
      if rel.nil? || rel.empty? || rel.start_with?('/') || rel.include?('..') || rel.include?('\\')
        raise "Đường dẫn đích không hợp lệ trong manifest: #{rel.inspect}"
      end
      unless rel == 'nb_kitchen_v8.rb' || rel.start_with?('nb_kitchen_v8/')
        raise "Chỉ cho phép ghi vào nb_kitchen_v8.rb hoặc nb_kitchen_v8/* (nhận được: #{rel})"
      end
    end

    def self.compare_versions(v1, v2)
      a = v1.to_s.split('.').map(&:to_i)
      b = v2.to_s.split('.').map(&:to_i)
      len = [a.length, b.length].max
      len.times do |i|
        diff = (a[i] || 0) <=> (b[i] || 0)
        return diff unless diff == 0
      end
      0
    end

    def self.reload_modules!
      dir = plugin_dir
      %w[
        config.rb
        cutout_engine.rb
        geometry_helpers.rb
        cabinet_builder.rb
        bom_calculator.rb
        drawing_2d_svg.rb
        drawing_2d_dxf.rb
        github_updater.rb
        ui/dialog.rb
      ].each do |rel|
        path = File.join(dir, rel)
        load(path) if File.exist?(path)
      end
    end

    # Tiện ích chạy trực tiếp từ menu SketchUp
    def self.interactive_sync!
      res = check_for_updates
      unless res[:ok]
        UI.messagebox("Không thể kết nối GitHub:\n#{res[:error]}\n\nKiểm tra kết nối mạng hoặc tên repo trong Cài đặt.")
        return
      end

      remote = res[:remote]
      local  = res[:local]
      notes  = Array(remote['changelog']).map { |n| "• #{n}" }.join("\n")

      msg = if res[:has_update]
              "Có bản cập nhật mới trên GitHub!\n\n" \
              "• Hiện tại: v#{local['version']} (build #{local['build']})\n" \
              "• Mới nhất: v#{remote['version']} (build #{remote['build']})\n\n" \
              "Thay đổi mới:\n#{notes}\n\nBạn có muốn tải và đồng bộ ngay không?"
            else
              "Plugin đã ở bản mới nhất (v#{local['version']} - build #{local['build']}).\n" \
              "Repo: #{res[:repo_url]}\n\nBạn vẫn muốn đồng bộ lại toàn bộ mã nguồn từ GitHub không?"
            end

      ans = UI.messagebox(msg, MB_YESNO)
      return unless ans == IDYES

      sync_res = sync_now(nil, force: true)
      if sync_res[:ok]
        UI.messagebox("#{sync_res[:message]}\n\nCác module đã được tải lại. Bạn có thể dùng ngay!")
      else
        UI.messagebox(sync_res[:error])
      end
    end
  end
end
