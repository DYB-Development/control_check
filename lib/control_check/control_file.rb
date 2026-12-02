# frozen_string_literal: true

require "yaml"
require_relative "error"

module ControlCheck
  class ControlFile
    PATH = ".control_check.yml"
    SECTIONS = {
      "encryption" => nil,
      "secrets" => %w[sample_values],
      "support_session" => %w[sign_in_method support_session_method sign_in_files],
      "access_trail" => %w[recording_call actions],
      "retention" => nil
    }.freeze

    def initialize(source)
      @source = source
    end

    def declared
      declared = YAML.safe_load(@source) || {}
      refuse_unknown(declared.keys - SECTIONS.keys)
      SECTIONS.each do |section, keys|
        refuse_unknown((declared[section] || {}).keys - keys, "#{section}.") if keys
      end
      declared
    end

    private

    def refuse_unknown(unknown, prefix = "")
      return if unknown.empty?

      raise Error, "#{PATH} holds a key the checker does not know: #{prefix}#{unknown.first}"
    end
  end
end
