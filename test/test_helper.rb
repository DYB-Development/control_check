# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "control_check"

require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "open3"

module GitRepo
  GIT = %w[git -c user.name=Test -c user.email=test@example.com -c commit.gpgsign=false
           -c core.hooksPath=/dev/null].freeze

  def build_repo(files)
    dir = Dir.mktmpdir("control_check")
    (@repos ||= []) << dir
    git(dir, "init", "-q")
    write_files(dir, files)
    git(dir, "add", "-A")
    git(dir, "commit", "-q", "-m", "Initial")
    dir
  end

  def write_files(dir, files)
    files.each do |path, content|
      full = File.join(dir, path)
      FileUtils.mkdir_p(File.dirname(full))
      File.write(full, content)
    end
  end

  def git(dir, *args)
    output, status = Open3.capture2e(*GIT, "-C", dir, *args)
    raise output unless status.success?

    output
  end

  def teardown
    @repos&.each { |dir| FileUtils.rm_rf(dir) }
    super
  end
end
