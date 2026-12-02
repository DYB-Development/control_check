# frozen_string_literal: true

require_relative "check"
require_relative "committed_files"
require_relative "error"
require_relative "summary"
require_relative "version"

module ControlCheck
  class Verify
    def initialize(root, summary)
      @root = root
      @summary = summary
    end

    def matches?
      rebuilt["report_sha256"] == @summary["report_sha256"]
    end

    def differing_controls
      published = @summary.fetch("controls", {})
      names = (rebuilt["controls"].keys | published.keys).sort
      names.reject { |name| rebuilt["controls"][name] == published[name] }
    end

    private

    def rebuilt
      @rebuilt ||= begin
        refuse_another_commit
        refuse_another_version
        Summary.new(Check.new(@root).report).to_h
      end
    end

    def refuse_another_commit
      commit = @summary["commit"]
      return if CommittedFiles.new(@root).commit == commit

      raise Error, "The summary names commit #{commit}, and the checkout is not at it. " \
                   "Check out #{commit} and run verify again."
    end

    def refuse_another_version
      version = @summary["checker_version"]
      return if version == VERSION

      raise Error, "The summary was written by control_check #{version}, and this is #{VERSION}. " \
                   "Install control_check #{version} and run verify again."
    end
  end
end
