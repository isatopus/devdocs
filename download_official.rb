#!/usr/bin/env ruby
# Downloads official DevDocs documentation archives into Docs.store_path
# using `bsdtar --no-xattrs` so macOS-packed tarballs with extended attributes
# extract cleanly inside Linux containers.
#
# Usage:
#   bundle exec ruby download_official.rb [--force] [--only=slug1,slug2,...] [--skip=slug1,slug2,...]

require 'fileutils'
require 'open-uri'
require 'set'
require 'thread'
require 'tmpdir'

$LOAD_PATH.unshift(File.expand_path('lib', __dir__))
require 'docs'

force = ARGV.include?('--force')
only_arg = ARGV.find { |a| a.start_with?('--only=') }
skip_arg = ARGV.find { |a| a.start_with?('--skip=') }
only = only_arg ? only_arg.delete_prefix('--only=').split(',').to_set : nil
skip = skip_arg ? skip_arg.delete_prefix('--skip=').split(',').to_set : Set.new

# Avoid buffering large tarballs in memory as StringIO
OpenURI::Buffer.send(:remove_const, 'StringMax') if OpenURI::Buffer.const_defined?('StringMax')
OpenURI::Buffer.const_set('StringMax', 0)

docs = Docs.all_versions.select do |doc|
  base = doc.slug.split('~').first
  next false if skip.include?(base) || skip.include?(doc.slug)
  only.nil? || only.include?(doc.slug) || only.include?(base)
end

total = docs.length
done = 0
skipped = 0
failed = []
mutex = Mutex.new
threads = (ENV['DEVDOCS_THREADS'] || 6).to_i

puts "Downloading #{total} official docs (#{threads} threads, force=#{force})..."

(1..threads).map do
  Thread.new do
    while (doc = mutex.synchronize { docs.shift })
      dest = File.join(Docs.store_path, doc.path)
      if !force && File.exist?(File.join(dest, 'meta.json'))
        mutex.synchronize do
          done += 1
          skipped += 1
        end
        next
      end

      status = nil
      2.times do |attempt|
        tag = "#{doc.path.tr('/', '_')}-#{Process.pid}-#{Thread.current.object_id}"
        tmp_tar = File.join(Dir.tmpdir, "devdocs-#{tag}.tar.gz")
        tmp_dir = File.join(Docs.store_path, ".tmp-#{tag}")
        begin
          FileUtils.rm_rf([tmp_tar, tmp_dir])
          FileUtils.mkdir_p(tmp_dir)
          URI.open("https://downloads.devdocs.io/#{doc.path}.tar.gz", open_timeout: 30, read_timeout: 120) do |res|
            IO.copy_stream(res, tmp_tar)
          end
          ok = system('bsdtar', '--no-xattrs', '-xf', tmp_tar, '-C', tmp_dir, out: File::NULL, err: File::NULL)
          raise "bsdtar --no-xattrs failed for #{doc.path}" unless ok
          FileUtils.rm_rf(dest)
          FileUtils.mkdir_p(File.dirname(dest))
          FileUtils.mv(tmp_dir, dest)
          status = 'OK'
          break
        rescue => e
          FileUtils.rm_rf([tmp_tar, tmp_dir])
          status = "FAILED (#{e.class}: #{e.message})"
          sleep(2) if attempt == 0
        ensure
          FileUtils.rm_rf(tmp_tar) if File.exist?(tmp_tar)
        end
      end

      mutex.synchronize do
        done += 1
        failed << "#{doc.slug}: #{status}" unless status == 'OK'
        if status != 'OK' || total <= 50 || (done % 25).zero? || done == total
          puts "[#{done}/#{total}] #{doc.name}#{" #{doc.version}" if doc.version} -> #{status}"
          $stdout.flush
        end
      end
    end
  end
end.each(&:join)

puts "Summary: #{total - failed.size - skipped} downloaded, #{skipped} already present, #{failed.size} failed."
if failed.any?
  puts 'Failed docs:'
  failed.each { |line| puts "  - #{line}" }
  exit 1
end
