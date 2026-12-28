# frozen_string_literal: true
# ==============================================================================
# CÀI ĐẶT / ĐỒNG BỘ NHANH NB TỦ BẾP V8 TỪ GITHUB TRONG SKETCHUP RUBY CONSOLE
# Dán toàn bộ đoạn mã này vào Window -> Ruby Console rồi nhấn Enter.
# ==============================================================================
require 'net/http'
require 'openssl'
require 'uri'
require 'json'
require 'fileutils'

owner  = 'buivietnam2002-ctrl'
repo   = 'nb-kitchen-sketchup'
branch = 'main'
base   = "https://raw.githubusercontent.com/#{owner}/#{repo}/#{branch}"

fetch = lambda do |url, limit = 5|
  raise 'Too many redirects' if limit <= 0
  uri = URI.parse(url)
  http = Net::HTTP.new(uri.host, uri.port)
  http.use_ssl = (uri.scheme == 'https')
  http.verify_mode = OpenSSL::SSL::VERIFY_PEER
  res = http.get(uri.request_uri, { 'User-Agent' => 'NBKitchenV8-Installer' })
  res.is_a?(Net::HTTPRedirection) ? fetch.call(res['location'], limit - 1) : res.body.force_encoding('UTF-8')
end

plugins_dir = Sketchup.find_support_file('Plugins')
manifest = JSON.parse(fetch.call("#{base}/version.json?t=#{Time.now.to_i}"))

manifest['files'].each do |entry|
  dst_rel = entry['dst'].to_s
  raise "Invalid path: #{dst_rel}" if dst_rel.include?('..') || dst_rel.start_with?('/')
  target = File.join(plugins_dir, dst_rel)
  FileUtils.mkdir_p(File.dirname(target))
  File.open(target, 'wb') { |f| f.write(fetch.call("#{base}/#{entry['src']}?t=#{Time.now.to_i}")) }
end

File.open(File.join(plugins_dir, 'nb_kitchen_v8', 'version.json'), 'wb') { |f| f.write(JSON.pretty_generate(manifest)) }
load File.join(plugins_dir, 'nb_kitchen_v8.rb')
load File.join(plugins_dir, 'nb_kitchen_v8', 'main.rb')
UI.messagebox("Da cai dat & dong bo NB Tu Bep V#{manifest['version']} (build #{manifest['build']}) tu GitHub!\nMo Extensions -> NB Tu Bep V8 de su dung.")
