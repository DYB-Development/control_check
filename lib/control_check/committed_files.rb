# frozen_string_literal: true

require "open3"
require_relative "error"

module ControlCheck
  class CommittedFiles
    def initialize(root)
      @root = root
    end

    def commit
      git("rev-parse", "HEAD").strip
    end

    def paths
      git("ls-tree", "-r", "-z", "--name-only", "HEAD").split("\0")
    end

    def read(path)
      git("cat-file", "blob", "HEAD:#{path}")
    end

    private

    def git(*args)
      output, status = Open3.capture2("git", "-C", @root, *args)
      raise Error, "git #{args.first} failed in #{@root}" unless status.success?

      output
    end
  end
end
