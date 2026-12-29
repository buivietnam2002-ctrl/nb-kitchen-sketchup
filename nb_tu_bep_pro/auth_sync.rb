# encoding: UTF-8
# ==============================================================================
# NB TU BEP PRO — MODULE DANG NHAP & DONG BO 2 CHIEU GOOGLE SHEET (V48.0)
# - Dong bo truc tiep voi Google Sheet "CAD 2D NB — Quan ly Tai khoan & Ban quyen"
#   (tab TaiKhoan & tab MaTran_PhanQuyen) qua Google Apps Script Web App (.../exec).
# - Ho tro:
#   + Dang nhap Tai khoan (SDT / Email) + Mat khau, kiem tra Trang thai (Active /
#     Locked / Pending) & Ngay het han (YYYY-MM-DD, mui gio Viet Nam UTC+7).
#   + Chong dang nhap dong thoi 2 thiet bi (sessionToken + deviceId -> kicked).
#   + Dong bo Ma tran Phan quyen 4 cap (LV1..LV4) tu tab MaTran_PhanQuyen:
#       * cad_draw     -> Tao & dieu chinh thung tu co ban (LV1+)
#       * export_files -> Xuat Ban Ve Ky Thuat 2D (PDF/DXF/CSV) & Dim Tu Pro (LV2+)
#       * quote_module -> Khau Tu Da Hang Muc & Ve Tam Op/Phao Roi (LV3+)
#       * custom_bg    -> Tuy chinh Khung ten & Giao dien nang cao (LV3+)
#       * ai_assistant -> Toan quyen PRO & Admin Quan ly Tai khoan (LV4/Admin)
#   + Tab Admin (khi isAdmin == true): Them / Sua / Khoa / Xoa tai khoan tren
#     tab TaiKhoan & chinh sua Ma tran Phan quyen luu nguoc len Google Sheet!
# ==============================================================================

require "json"
require "net/http"
require "uri"
require "openssl"
require "securerandom"

module NB_TuBep_Pro
  extend self

  PREF_AUTH = "NB_TuBep_Pro_Auth".freeze
  DEFAULT_SHEET_SYNC_URL = "".freeze

  AUTH_FEATURE_KEYS = %w[cad_draw export_files quote_module custom_bg ai_assistant].freeze

  AUTH_FEATURE_META = {
    "cad_draw"     => { label: "Thiết kế Tủ bếp 3D & Bảng điều khiển", min_tier: "LV1" },
    "export_files" => { label: "Xuất Bản vẽ 2D (PDF/DXF/CSV) & NB Dim Pro", min_tier: "LV2" },
    "quote_module" => { label: "Khấu tủ Đa hạng mục & Vẽ Tấm Ốp / Phào rời", min_tier: "LV3" },
    "custom_bg"    => { label: "Tùy chỉnh Khung tên & Giao diện nâng cao", min_tier: "LV3" },
    "ai_assistant" => { label: "Toàn quyền PRO & Quản trị Tài khoản Sheet", min_tier: "LV4" }
  }.freeze

  DEFAULT_LV_MATRIX = {
    "lv1" => { "cad_draw" => true, "export_files" => false, "quote_module" => false, "custom_bg" => false, "ai_assistant" => false },
    "lv2" => { "cad_draw" => true, "export_files" => true,  "quote_module" => false, "custom_bg" => false, "ai_assistant" => false },
    "lv3" => { "cad_draw" => true, "export_files" => true,  "quote_module" => true,  "custom_bg" => true,  "ai_assistant" => false },
    "lv4" => { "cad_draw" => true, "export_files" => true,  "quote_module" => true,  "custom_bg" => true,  "ai_assistant" => true  }
  }.freeze

  TIER_META = {
    "lv1" => { code: "LV1", label: "LV1 — Dùng thử / Cơ bản", badge: "#64748b" },
    "lv2" => { code: "LV2", label: "LV2 — Xuất Bản vẽ 2D & Dim", badge: "#0284c7" },
    "lv3" => { code: "LV3", label: "LV3 — Chuyên nghiệp (Khấu + Ốp)", badge: "#7c3aed" },
    "lv4" => { code: "LV4", label: "LV4 — Toàn quyền PRO", badge: "#d97706" }
  }.freeze

  # Cho phep unit test tiem transport HTTP gia lap
  def auth_http_transport=(fn)
    @auth_http_transport = fn
  end

  def auth_http_transport
    @auth_http_transport
  end

  # ---------------- 1. CHUAN HOA TAI KHOAN, NGAY & CAP DO (DONG BO 100% APPS SCRIPT v174) ----------------
  def normalize_auth_account(raw)
    s = raw.to_s.strip
    return "" if s.empty?
    return s.downcase if s.include?("@")
    compact = s.gsub(/[\s.\-()]/, "")
    if compact =~ /\A\+84(\d{8,10})\z/
      return "0#{$1}"
    elsif compact =~ /\A84(\d{8,10})\z/
      return "0#{$1}"
    elsif compact =~ /\A(\d{9})\z/ && !compact.start_with?("0")
      return "0#{compact}"
    end
    compact.downcase
  end

  def resolve_tier_key(plan_or_tier)
    p = plan_or_tier.to_s.strip.downcase
    return "lv1" if p == "lv1" || p.include?("trial") || p.include?("dùng thử") || p.include?("dung thu") || p == "free"
    return "lv2" if p == "lv2" || p.include?("export") || p.include?("xuất") || p.include?("xuat")
    return "lv3" if p == "lv3" || p.include?("quote") || p.include?("báo giá") || p.include?("bao gia")
    return "lv4" if p == "lv4" || p == "ai" || p.include?("vip") || p.include?("pro") || p.include?("vĩnh viễn") || p.include?("vinh vien") || p.include?("admin") || p.include?("1 năm") || p.include?("1 nam")
    "lv2"
  end

  def vietnam_today_ymd
    (Time.now.utc + 7 * 3600).strftime("%Y-%m-%d")
  end

  def normalize_ymd_date(val)
    s = val.to_s.strip
    return "" if s.empty?
    return $1 if s =~ /\A(\d{4}-\d{2}-\d{2})/
    if s =~ /\A(\d{1,2})\/(\d{1,2})\/(\d{4})\z/
      return format("%04d-%02d-%02d", $3.to_i, $2.to_i, $1.to_i)
    end
    ""
  end

  def sanitize_lv_matrix(raw)
    out = {}
    %w[lv1 lv2 lv3 lv4].each do |tk|
      base = DEFAULT_LV_MATRIX[tk].dup
      src  = (raw.is_a?(Hash) && (raw[tk] || raw[tk.upcase])) || {}
      AUTH_FEATURE_KEYS.each do |fk|
        if src.is_a?(Hash) && src.key?(fk)
          base[fk] = !!src[fk]
        end
      end
      out[tk] = base
    end
    out
  end

  # ---------------- 2. LUU TRU CAU HINH & PHIEN DANG NHAP TRONG SKETCHUP ----------------
  def auth_sync_url
    saved = Sketchup.read_default(PREF_AUTH, "sync_url", "").to_s.strip
    saved.empty? ? DEFAULT_SHEET_SYNC_URL : saved
  rescue
    DEFAULT_SHEET_SYNC_URL
  end

  def save_auth_sync_url(url)
    u = url.to_s.strip
    Sketchup.write_default(PREF_AUTH, "sync_url", u)
    u
  end

  def auth_device_id
    @auth_device_id ||= begin
      saved = Sketchup.read_default(PREF_AUTH, "device_id", "").to_s.strip
      if saved.empty?
        saved = "SU_#{SecureRandom.hex(8)}"
        Sketchup.write_default(PREF_AUTH, "device_id", saved) rescue nil
      end
      saved
    end
  end

  def auth_lv_matrix
    return @auth_lv_matrix if @auth_lv_matrix
    raw = Sketchup.read_default(PREF_AUTH, "lv_matrix", "").to_s
    parsed = raw.empty? ? nil : (JSON.parse(raw) rescue nil)
    @auth_lv_matrix = sanitize_lv_matrix(parsed)
  end

  def save_auth_lv_matrix(mat)
    @auth_lv_matrix = sanitize_lv_matrix(mat)
    Sketchup.write_default(PREF_AUTH, "lv_matrix", JSON.generate(@auth_lv_matrix)) rescue nil
    @auth_lv_matrix
  end

  def auth_current_session
    return @auth_session if defined?(@auth_session) && !@auth_session.nil?
    raw = Sketchup.read_default(PREF_AUTH, "session_json", "").to_s
    return nil if raw.empty?
    @auth_session = JSON.parse(raw) rescue nil
  end

  def save_auth_session(sess, persist: true)
    @auth_session = sess
    if persist && sess
      Sketchup.write_default(PREF_AUTH, "session_json", JSON.generate(sess)) rescue nil
    elsif sess.nil?
      Sketchup.write_default(PREF_AUTH, "session_json", "") rescue nil
    end
    notify_auth_changed
    sess
  end

  def auth_clear_session!
    @auth_session = nil
    @auth_last_verified_at = nil
    Sketchup.write_default(PREF_AUTH, "session_json", "") rescue nil
    notify_auth_changed
  end

  # ---------------- 3. KIEM TRA QUYEN TINH NANG THEO MA TRAN GOOGLE SHEET ----------------
  def auth_effective_tier(sess = auth_current_session)
    return nil unless sess.is_a?(Hash)
    return "lv4" if sess["isAdmin"]
    return "lv1" if sess["trialMode"] || sess["account"].to_s == "trial_guest"
    st = sess["status"].to_s.downcase
    return nil unless st.empty? || st == "active"
    exp = normalize_ymd_date(sess["expiresAt"])
    if !exp.empty? && exp < "2099-01-01" && exp < vietnam_today_ymd
      return "lv1" # Het han -> tu dong ha ve LV1 Dung thu nhu CAD 2D NB
    end
    resolve_tier_key(sess["tier"] || sess["plan"] || "lv1")
  end

  def auth_is_expired?(sess = auth_current_session)
    return false unless sess.is_a?(Hash)
    return false if sess["isAdmin"] || sess["trialMode"]
    exp = normalize_ymd_date(sess["expiresAt"])
    !exp.empty? && exp < "2099-01-01" && exp < vietnam_today_ymd
  end

  def feature_allowed?(feature_key, sess = auth_current_session)
    fk = feature_key.to_s
    return false unless sess.is_a?(Hash)
    return true if sess["isAdmin"]
    tier = auth_effective_tier(sess)
    return false unless tier
    mat = auth_lv_matrix
    row = mat[tier] || DEFAULT_LV_MATRIX["lv1"]
    !!row[fk]
  end

  def auth_badge_summary(sess = auth_current_session)
    unless sess.is_a?(Hash)
      return {
        logged_in: false,
        label: "Chưa đăng nhập",
        tier: "",
        is_admin: false,
        account: "",
        display_name: ""
      }
    end
    tier = auth_effective_tier(sess) || "lv1"
    meta = TIER_META[tier] || TIER_META["lv1"]
    lbl = if sess["isAdmin"]
            "ADMIN • #{sess['displayName'] || sess['account']}"
          elsif sess["trialMode"]
            "Dùng thử (LV1)"
          elsif auth_is_expired?(sess)
            "Hết hạn → LV1 (#{sess['account']})"
          else
            "#{meta[:code]} • #{sess['displayName'] || sess['account']}"
          end
    {
      logged_in: true,
      label: lbl,
      tier: tier,
      tier_code: meta[:code],
      is_admin: !!sess["isAdmin"],
      trial_mode: !!sess["trialMode"],
      expired: auth_is_expired?(sess),
      account: sess["account"].to_s,
      display_name: sess["displayName"].to_s,
      expires_at: normalize_ymd_date(sess["expiresAt"]),
      status: sess["status"].to_s,
      features: AUTH_FEATURE_KEYS.each_with_object({}) { |k, h| h[k] = feature_allowed?(k, sess) }
    }
  end

  # Cong kiem tra quyen khi mo cac chuc nang UI (tu dong mo khung Dang nhap neu bi khoa)
  def ensure_feature_access!(feature_key, feature_label = nil, &on_granted)
    sess = auth_current_session
    # Neu da dang nhap tai khoan that & co link Sheet & qua 120s -> dong bo nhanh trang thai
    if sess && !sess["trialMode"] && !auth_sync_url.empty?
      now_t = Time.now.to_i
      if @auth_last_verified_at.nil? || (now_t - @auth_last_verified_at) > 120
        v_res = auth_verify_session
        sess = auth_current_session
        if v_res && !v_res["ok"] && %w[kicked locked pending expired].include?(v_res["reason"].to_s)
          @auth_pending_action = on_granted
          @auth_pending_feature = feature_key.to_s
          show_login_dialog(v_res["message"] || "Phiên đăng nhập không còn hợp lệ. Vui lòng đăng nhập lại.")
          return false
        end
      end
    end

    return true if feature_allowed?(feature_key, sess)

    @auth_pending_action = on_granted
    @auth_pending_feature = feature_key.to_s
    meta = AUTH_FEATURE_META[feature_key.to_s] || { label: feature_label || feature_key, min_tier: "LV2" }
    notice = if sess.nil?
               "Vui lòng đăng nhập tài khoản (đồng bộ Google Sheet) hoặc chọn Dùng thử (LV1) để mở: #{feature_label || meta[:label]}."
             elsif auth_is_expired?(sess)
               "Tài khoản #{sess['account']} đã hết hạn ngày #{sess['expiresAt']} nên bị giới hạn về LV1. Vui lòng gia hạn để mở: #{feature_label || meta[:label]}."
             else
               "Tính năng \"#{feature_label || meta[:label]}\" yêu cầu gói #{meta[:min_tier]}+ theo Ma trận Phân quyền trên Google Sheet."
             end
    show_login_dialog(notice)
    false
  end

  # ---------------- 4. GIAO THUC HTTPS + THEO DOI REDIRECT 302 GOOGLE APPS SCRIPT ----------------
  def auth_http_json(method, url, payload = nil, max_redirects = 6)
    if @auth_http_transport
      return @auth_http_transport.call(method, url, payload)
    end
    cur_url = url.to_s.strip
    cur_method = method.to_s.upcase
    hops = 0

    loop do
      raise "Quá số lần chuyển hướng HTTP (#{max_redirects})" if hops > max_redirects
      uri = URI.parse(cur_url)
      raise "URL đồng bộ không hợp lệ (cần https://...)" unless uri.is_a?(URI::HTTP) || uri.is_a?(URI::HTTPS)

      http = Net::HTTP.new(uri.host, uri.port)
      http.open_timeout = 12
      http.read_timeout = 22
      if uri.scheme == "https"
        http.use_ssl = true
        store = OpenSSL::X509::Store.new
        store.set_default_paths
        http.cert_store = store
        http.verify_mode = OpenSSL::SSL::VERIFY_PEER
      end

      req = if cur_method == "POST"
              r = Net::HTTP::Post.new(uri.request_uri)
              r["Content-Type"] = "text/plain;charset=utf-8"
              r.body = payload.is_a?(String) ? payload : JSON.generate(payload || {})
              r
            else
              Net::HTTP::Get.new(uri.request_uri)
            end
      req["Accept"] = "application/json"
      req["User-Agent"] = "NB-TuBep-Pro/#{VERSION}"

      res = http.request(req)
      code = res.code.to_i
      if [301, 302, 303, 307, 308].include?(code) && res["location"]
        loc = res["location"].to_s
        cur_url = URI.join(cur_url, loc).to_s
        # Google Apps Script doPost tra ve 302 den script.googleusercontent.com -> doc bang GET
        cur_method = "GET" if [301, 302, 303].include?(code)
        hops += 1
        next
      end

      body_str = res.body.to_s.force_encoding("UTF-8")
      unless code >= 200 && code < 300
        return { "ok" => false, "reason" => "http_error", "status" => code, "message" => "Máy chủ Google Sheet trả về mã HTTP #{code}. Kiểm tra lại quyền triển khai Apps Script Web App = 'Mọi người' (Anyone)." }
      end
      begin
        return JSON.parse(body_str)
      rescue JSON::ParserError
        if body_str.include?("accounts.google.com") || body_str.include?("ServiceLogin") || body_str.include?("Sign in")
          return { "ok" => false, "reason" => "auth_required", "message" => "Apps Script đang chặn quyền truy cập! Hãy vào Apps Script → Triển khai → Quản lý triển khai → chỉnh 'Ai có quyền truy cập' = 'Mọi người' (Anyone)." }
        end
        if body_str =~ /<!DOCTYPE\s+html|<html\b|script\.googleusercontent\.com|NB CAD 2D KITCHEN|renderAdminLvMatrix/i
          return { "ok" => false, "reason" => "html_instead_of_json", "message" => "Kết nối được Apps Script nhưng bản triển khai đang trả về giao diện Web HTML thay vì JSON! Hãy mở Apps Script → dán mã v174 mới nhất (có doGet action=ping) → bấm Triển khai → Quản lý triển khai → biểu tượng bút chì ✎ → chọn 'Phiên bản mới' → Triển khai." }
        end
        return { "ok" => false, "reason" => "parse_error", "message" => "Google Apps Script không trả về JSON hợp lệ. Kiểm tra đúng URL kết thúc bằng /exec và đã triển khai Phiên bản mới." }
      end
    end
  rescue OpenSSL::SSL::SSLError => e
    { "ok" => false, "reason" => "ssl_error", "message" => "Lỗi chứng chỉ SSL trên Ruby SketchUp (#{e.message}). Đang tự chuyển sang chế độ kết nối trình duyệt Chromium tích hợp..." }
  rescue => e
    { "ok" => false, "reason" => "network_error", "message" => "Không thể kết nối Google Sheet: #{e.message}" }
  end

  def validate_auth_sync_url(raw_url)
    u = raw_url.to_s.strip
    if u.empty?
      return [false, "no_url", "Chưa nhập Link Web App Google Apps Script (.../exec). Mở mục Cấu hình Google Sheet để dán link."]
    end
    if u =~ %r{docs\.google\.com/spreadsheets}i
      return [false, "wrong_url_sheet", "Bạn đang dán nhầm link Google Sheet! Hãy mở Sheet → Tiện ích mở rộng → Apps Script → Triển khai → Sao chép URL Web App có dạng: https://script.google.com/macros/s/.../exec"]
    end
    if u =~ %r{drive\.google\.com}i
      return [false, "wrong_url_drive", "Đây là link Google Drive, không phải URL Web App Apps Script (https://script.google.com/macros/s/.../exec)."]
    end
    if u =~ %r{script\.google\.com/macros/s/.+/dev(\?|$)}i
      return [false, "dev_url", "Link /dev chỉ chạy cho chủ tài khoản khi đang mở trình duyệt. Hãy đổi sang URL triển khai chính thức kết thúc bằng /exec!"]
    end
    unless u.start_with?("https://")
      return [false, "invalid_scheme", "Link đồng bộ phải bắt đầu bằng https:// (dạng https://script.google.com/macros/s/.../exec)."]
    end
    [true, "", u]
  end

  def build_sync_query_url(base_url, params)
    u = base_url.to_s.strip
    sep = u.include?("?") ? "&" : "?"
    qs = params.map { |k, v| "#{URI.encode_www_form_component(k.to_s)}=#{URI.encode_www_form_component(v.to_s)}" }.join("&")
    "#{u}#{sep}#{qs}"
  end

  # ---------------- 5. CAC HAM NGHIEP VU DONG BO 2 CHIEU GOOGLE SHEET ----------------
  def auth_ping_sheet(url = nil)
    target = (url && !url.to_s.strip.empty?) ? url.to_s.strip : auth_sync_url
    ok, reason, msg = validate_auth_sync_url(target)
    return { "ok" => false, "reason" => reason, "message" => msg } unless ok
    res = auth_http_json("GET", build_sync_query_url(target, { action: "ping", t: Time.now.to_i }))
    if res["ok"] && res["lvMatrix"]
      save_auth_lv_matrix(res["lvMatrix"])
    end
    res
  end

  def auth_login(account, password, remember: true, sync_url: nil)
    target = (sync_url && !sync_url.to_s.strip.empty?) ? save_auth_sync_url(sync_url) : auth_sync_url
    acc_raw = account.to_s.strip
    pwd_raw = password.to_s.strip
    return { "ok" => false, "reason" => "empty", "message" => "Vui lòng nhập đầy đủ Tài khoản (SĐT/Email) và Mật khẩu." } if acc_raw.empty? || pwd_raw.empty?
    return { "ok" => false, "reason" => "no_url", "message" => "Chưa cấu hình Link đồng bộ Google Sheet (Apps Script .../exec). Hãy mở mục Cấu hình Google Sheet bên dưới để dán link." } if target.empty?

    acc_norm = normalize_auth_account(acc_raw)
    sess_tok = "su_#{Time.now.to_i}_#{SecureRandom.hex(6)}"
    url = build_sync_query_url(target, {
      action: "checkAccount",
      account: acc_norm,
      password: pwd_raw,
      deviceId: auth_device_id,
      sessionToken: sess_tok,
      t: Time.now.to_i
    })
    res = auth_http_json("GET", url)
    save_auth_lv_matrix(res["lvMatrix"]) if res["lvMatrix"]

    if res["ok"] && res["user"].is_a?(Hash)
      u = res["user"]
      sess = {
        "account"      => u["account"].to_s.empty? ? acc_norm : u["account"].to_s,
        "displayName"  => u["displayName"].to_s.empty? ? acc_norm : u["displayName"].to_s,
        "isAdmin"      => !!u["isAdmin"],
        "plan"         => u["plan"].to_s,
        "tier"         => u["isAdmin"] ? "lv4" : resolve_tier_key(u["tier"] || u["plan"]),
        "status"       => u["status"].to_s.empty? ? "Active" : u["status"].to_s,
        "expiresAt"    => normalize_ymd_date(u["expiresAt"]),
        "sessionToken" => res["sessionToken"].to_s.empty? ? sess_tok : res["sessionToken"].to_s,
        "deviceId"     => auth_device_id,
        "trialMode"    => false,
        "syncedAt"     => Time.now.utc.iso8601
      }
      @auth_last_verified_at = Time.now.to_i
      save_auth_session(sess, persist: !!remember)
      return { "ok" => true, "user" => sess, "lvMatrix" => auth_lv_matrix, "message" => "Đăng nhập thành công! Đã đồng bộ phân quyền từ Google Sheet." }
    end

    # Truong hop het han tren Sheet: cho phep vao che do LV1 co canh bao ro rang
    if res["reason"].to_s == "expired" && res["user"].is_a?(Hash)
      u = res["user"]
      sess = {
        "account"      => u["account"].to_s,
        "displayName"  => u["displayName"].to_s,
        "isAdmin"      => false,
        "plan"         => "LV1",
        "tier"         => "lv1",
        "status"       => "Active",
        "expiresAt"    => normalize_ymd_date(u["expiresAt"]),
        "sessionToken" => "",
        "deviceId"     => auth_device_id,
        "trialMode"    => false,
        "syncedAt"     => Time.now.utc.iso8601
      }
      save_auth_session(sess, persist: false)
    end

    res
  end

  def auth_enter_trial
    sess = {
      "account"      => "trial_guest",
      "displayName"  => "Khách dùng thử (LV1)",
      "isAdmin"      => false,
      "plan"         => "LV1",
      "tier"         => "lv1",
      "status"       => "Active",
      "expiresAt"    => "",
      "sessionToken" => "",
      "deviceId"     => auth_device_id,
      "trialMode"    => true,
      "syncedAt"     => Time.now.utc.iso8601
    }
    save_auth_session(sess, persist: true)
    { "ok" => true, "user" => sess, "lvMatrix" => auth_lv_matrix, "message" => "Đang sử dụng chế độ Dùng thử (LV1)." }
  end

  def auth_verify_session
    sess = auth_current_session
    return { "ok" => false, "reason" => "no_session" } unless sess.is_a?(Hash)
    return { "ok" => true, "user" => sess, "lvMatrix" => auth_lv_matrix } if sess["trialMode"]
    target = auth_sync_url
    return { "ok" => true, "offline" => true, "user" => sess, "lvMatrix" => auth_lv_matrix } if target.empty?

    url = build_sync_query_url(target, {
      action: "checkSession",
      account: normalize_auth_account(sess["account"]),
      sessionToken: sess["sessionToken"].to_s,
      t: Time.now.to_i
    })
    res = auth_http_json("GET", url)
    @auth_last_verified_at = Time.now.to_i
    save_auth_lv_matrix(res["lvMatrix"]) if res["lvMatrix"]

    if res["ok"]
      if res["user"].is_a?(Hash)
        u = res["user"]
        updated = sess.merge(
          "displayName" => u["displayName"].to_s.empty? ? sess["displayName"] : u["displayName"].to_s,
          "isAdmin"     => !!u["isAdmin"],
          "plan"        => u["plan"].to_s,
          "tier"        => u["isAdmin"] ? "lv4" : resolve_tier_key(u["tier"] || u["plan"]),
          "status"      => u["status"].to_s,
          "expiresAt"   => normalize_ymd_date(u["expiresAt"]),
          "syncedAt"    => Time.now.utc.iso8601
        )
        save_auth_session(updated, persist: true)
      end
      return { "ok" => true, "user" => auth_current_session, "lvMatrix" => auth_lv_matrix }
    end

    if %w[kicked locked pending].include?(res["reason"].to_s)
      auth_clear_session!
    elsif res["reason"].to_s == "expired"
      save_auth_session(sess.merge("tier" => "lv1", "plan" => "LV1"), persist: true)
    end
    res
  end

  def auth_logout
    auth_clear_session!
    { "ok" => true, "message" => "Đã đăng xuất tài khoản." }
  end

  # ---------------- 6. QUAN TRI TAI KHOAN & MA TRAN PHAN QUYEN (ADMIN -> GOOGLE SHEET) ----------------
  def auth_require_admin!
    sess = auth_current_session
    return { "ok" => false, "reason" => "forbidden", "message" => "Chỉ tài khoản Admin mới có quyền quản trị Google Sheet." } unless sess && sess["isAdmin"]
    return { "ok" => false, "reason" => "no_url", "message" => "Chưa cấu hình Link đồng bộ Google Sheet." } if auth_sync_url.empty?
    nil
  end

  def auth_admin_list_accounts
    err = auth_require_admin!
    return err if err
    res = auth_http_json("GET", build_sync_query_url(auth_sync_url, { action: "listAccounts", t: Time.now.to_i }))
    save_auth_lv_matrix(res["lvMatrix"]) if res["ok"] && res["lvMatrix"]
    res
  end

  def auth_admin_upsert_account(acc_data)
    err = auth_require_admin!
    return err if err
    clean = {
      "account"     => normalize_auth_account(acc_data["account"]),
      "password"    => acc_data["password"].to_s.strip,
      "displayName" => acc_data["displayName"].to_s.strip,
      "tier"        => resolve_tier_key(acc_data["tier"] || acc_data["plan"] || "lv2"),
      "plan"        => resolve_tier_key(acc_data["tier"] || acc_data["plan"] || "lv2").upcase,
      "status"      => acc_data["status"].to_s.strip.empty? ? "Active" : acc_data["status"].to_s.strip,
      "expiresAt"   => normalize_ymd_date(acc_data["expiresAt"]),
      "paidAmount"  => acc_data["paidAmount"].to_s.strip,
      "note"        => acc_data["note"].to_s.strip
    }
    return { "ok" => false, "reason" => "invalid", "message" => "Thiếu số tài khoản (SĐT/Email)." } if clean["account"].empty?
    auth_http_json("POST", auth_sync_url, { "action" => "upsertAccount", "accountData" => clean })
  end

  def auth_admin_delete_account(account)
    err = auth_require_admin!
    return err if err
    acc = normalize_auth_account(account)
    return { "ok" => false, "reason" => "invalid", "message" => "Thiếu tài khoản cần xóa." } if acc.empty?
    auth_http_json("POST", auth_sync_url, { "action" => "deleteAccount", "account" => acc })
  end

  def auth_admin_save_matrix(matrix)
    err = auth_require_admin!
    return err if err
    clean_mat = sanitize_lv_matrix(matrix)
    res = auth_http_json("POST", auth_sync_url, { "action" => "saveMatrix", "lvMatrix" => clean_mat })
    save_auth_lv_matrix(res["lvMatrix"] || clean_mat) if res["ok"]
    res
  end

  # ---------------- 7. DONG BO TRANG THAI LEN CAC DIALOG SKETCHUP ----------------
  def notify_auth_changed
    badge = auth_badge_summary
    js_badge = JSON.generate(badge)
    if defined?(@dialog) && @dialog && @dialog.visible?
      @dialog.execute_script("if(typeof onAuthBadgeUpdate==='function'){onAuthBadgeUpdate(#{js_badge});}") rescue nil
    end
    if defined?(@drawing_dialog) && @drawing_dialog && @drawing_dialog.visible?
      @drawing_dialog.execute_script("if(document.getElementById('btnAuthChip')){document.getElementById('btnAuthChip').textContent='🔐 ' + #{JSON.generate(badge[:label])};}") rescue nil
    end
  end

  def auth_dialog_state(notice = nil)
    {
      version: VERSION,
      sync_url: auth_sync_url,
      device_id: auth_device_id,
      session: auth_current_session,
      badge: auth_badge_summary,
      lvMatrix: auth_lv_matrix,
      featureMeta: AUTH_FEATURE_META,
      notice: notice.to_s
    }
  end

  def push_auth_state(notice = nil)
    return unless @login_dialog && @login_dialog.visible?
    @login_dialog.execute_script("loadAuthState(#{JSON.generate(auth_dialog_state(notice))});")
  rescue => e
    puts "[NB Auth] push_auth_state error: #{e.message}"
  end

  def run_pending_auth_action_if_allowed
    return unless @auth_pending_action
    fk = @auth_pending_feature
    if fk.nil? || fk.empty? || feature_allowed?(fk)
      act = @auth_pending_action
      @auth_pending_action = nil
      @auth_pending_feature = nil
      UI.start_timer(0.15, false) { act.call }
    end
  end

  def show_login_dialog(notice = nil)
    @auth_last_notice = notice.to_s
    if @login_dialog && @login_dialog.visible?
      @login_dialog.bring_to_front
      push_auth_state(@auth_last_notice)
      return
    end
    html_path = File.join(plugin_dir, "login_dialog.html")
    unless File.exist?(html_path)
      UI.messagebox("Không tìm thấy tệp login_dialog.html tại:\n#{html_path}")
      return
    end

    @login_dialog = UI::HtmlDialog.new(
      dialog_title: "NB Tủ Bếp Pro — Đăng nhập & Đồng bộ Google Sheet (V#{VERSION})",
      preferences_key: "NB_TuBep_Pro_Login_V48",
      scrollable: false,
      resizable: true,
      width: 720,
      height: 680,
      min_width: 520,
      min_height: 540,
      left: 140,
      top: 60,
      style: UI::HtmlDialog::STYLE_DIALOG
    )
    @login_dialog.set_file(html_path)

    @login_dialog.add_action_callback("init_auth") do |_d|
      push_auth_state(@auth_last_notice)
    end

    @login_dialog.add_action_callback("save_sync_url") do |_d, url_str|
      save_auth_sync_url(url_str.to_s)
      res = auth_ping_sheet
      @login_dialog.execute_script("onAuthActionResult('ping', #{JSON.generate(res)});")
      push_auth_state
    end

    @login_dialog.add_action_callback("ping_sheet") do |_d, url_str|
      u = url_str.to_s.strip
      save_auth_sync_url(u) unless u.empty?
      res = auth_ping_sheet(u)
      @login_dialog.execute_script("onAuthActionResult('ping', #{JSON.generate(res)});")
      push_auth_state
    end

    @login_dialog.add_action_callback("do_login") do |_d, json_str|
      req = JSON.parse(json_str.to_s) rescue {}
      res = auth_login(req["account"], req["password"], remember: req["remember"] != false, sync_url: req["sync_url"])
      @login_dialog.execute_script("onAuthActionResult('login', #{JSON.generate(res)});")
      push_auth_state(res["ok"] ? "" : res["message"])
      if res["ok"]
        run_pending_auth_action_if_allowed
      end
    end

    @login_dialog.add_action_callback("do_trial") do |_d|
      res = auth_enter_trial
      @login_dialog.execute_script("onAuthActionResult('trial', #{JSON.generate(res)});")
      push_auth_state("")
      run_pending_auth_action_if_allowed
    end

    @login_dialog.add_action_callback("do_resync") do |_d|
      res = auth_verify_session
      @login_dialog.execute_script("onAuthActionResult('resync', #{JSON.generate(res)});")
      push_auth_state(res["ok"] ? "" : res["message"])
    end

    @login_dialog.add_action_callback("do_logout") do |_d|
      res = auth_logout
      @login_dialog.execute_script("onAuthActionResult('logout', #{JSON.generate(res)});")
      push_auth_state("")
    end

    @login_dialog.add_action_callback("admin_list") do |_d|
      res = auth_admin_list_accounts
      @login_dialog.execute_script("onAdminAccountsLoaded(#{JSON.generate(res)});")
    end

    @login_dialog.add_action_callback("admin_upsert") do |_d, json_str|
      req = JSON.parse(json_str.to_s) rescue {}
      res = auth_admin_upsert_account(req)
      @login_dialog.execute_script("onAuthActionResult('admin_upsert', #{JSON.generate(res)});")
      if res["ok"]
        list_res = auth_admin_list_accounts
        @login_dialog.execute_script("onAdminAccountsLoaded(#{JSON.generate(list_res)});")
      end
    end

    @login_dialog.add_action_callback("admin_delete") do |_d, acc_str|
      res = auth_admin_delete_account(acc_str.to_s)
      @login_dialog.execute_script("onAuthActionResult('admin_delete', #{JSON.generate(res)});")
      if res["ok"]
        list_res = auth_admin_list_accounts
        @login_dialog.execute_script("onAdminAccountsLoaded(#{JSON.generate(list_res)});")
      end
    end

    @login_dialog.add_action_callback("admin_save_matrix") do |_d, json_str|
      mat = JSON.parse(json_str.to_s) rescue {}
      res = auth_admin_save_matrix(mat)
      @login_dialog.execute_script("onAuthActionResult('admin_matrix', #{JSON.generate(res)});")
      push_auth_state
    end

    @login_dialog.show
  end
end
