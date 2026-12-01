# frozen_string_literal: true

require "json"
require "digest"
require_relative "version"

module ControlCheck
  class Report
    CONTROL_FILE_PATH = ".control_check.yml"

    def initialize(commit:, control_file:, controls:)
      @commit = commit
      @control_file = control_file
      @controls = controls
    end

    def to_h
      {
        "checker_version" => VERSION,
        "commit" => @commit,
        "control_file" => { "path" => CONTROL_FILE_PATH, "sha256" => Digest::SHA256.hexdigest(@control_file) },
        "controls" => @controls
      }
    end

    def to_json(*)
      JSON.generate(to_h)
    end
  end
end
