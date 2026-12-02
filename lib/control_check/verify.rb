# frozen_string_literal: true

require_relative "committed_files"
require_relative "error"

module ControlCheck
  class Verify
    def initialize(root, summary)
      @root = root
      @summary = summary
    end

    def matches?
      refuse_another_commit
    end

    private

    def refuse_another_commit
      commit = @summary["commit"]
      return if CommittedFiles.new(@root).commit == commit

      raise Error, "The summary names commit #{commit}, and the checkout is not at it. " \
                   "Check out #{commit} and run verify again."
    end
  end
end
