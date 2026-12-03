# frozen_string_literal: true

require "open3"
require "set"
require "stringio"
require_relative "error"

module ControlCheck
  class CommittedFiles
    def initialize(root)
      @root = root
      @read = Set.new
    end

    def commit
      git("rev-parse", "HEAD").strip
    end

    def paths
      git("ls-tree", "-r", "-z", "--name-only", "HEAD").split("\0")
    end

    def files_read
      @read.size
    end

    def read(path)
      @read << path
      git("cat-file", "blob", "HEAD:#{path}")
    end

    def read_all(paths)
      @read.merge(paths)
      requests = paths.map { |path| "HEAD:#{path}\n" }.join
      output = StringIO.new(git("cat-file", "--batch", stdin_data: requests, binmode: true))
      paths.to_h { |path| [path, next_blob(output)] }
    end

    private

    def next_blob(output)
      _, type, size = output.gets.split
      return +"" unless type == "blob"

      blob = output.read(size.to_i)
      output.read(1)
      blob.force_encoding(Encoding::UTF_8)
    end

    def git(*args, **options)
      output, status = Open3.capture2("git", "-C", @root, *args, **options)
      raise Error, "git #{args.first} failed in #{@root}" unless status.success?

      output
    end
  end
end
