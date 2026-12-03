# frozen_string_literal: true

require "json"
require "digest"
require_relative "version"

module ControlCheck
  class Report
    CONTROL_FILE_PATH = ".control_check.yml"

    def initialize(commit:, control_file:, controls:, files_read:, criteria: {})
      @commit = commit
      @control_file = control_file
      @controls = controls
      @files_read = files_read
      @criteria = criteria
    end

    def to_h
      {
        "checker_version" => VERSION,
        "commit" => @commit,
        "control_file" => { "path" => CONTROL_FILE_PATH, "sha256" => Digest::SHA256.hexdigest(@control_file) },
        "controls" => @controls,
        "criteria" => @criteria,
        "files_read" => @files_read
      }
    end

    def passed?
      @controls.values.all? { |result| result["passed"] }
    end

    def to_json(*)
      "#{JSON.pretty_generate(sorted(to_h))}\n"
    end

    private

    def sorted(value)
      case value
      when Hash then value.sort.to_h { |key, inner| [key, sorted(inner)] }
      when Array then value.map { |inner| sorted(inner) }
      else value
      end
    end
  end
end
