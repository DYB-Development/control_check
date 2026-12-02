# frozen_string_literal: true

require "yaml"
require_relative "error"

module ControlCheck
  class ControlFile
    PATH = ".control_check.yml"
    ANY_NAME = "*"
    KEYS = {
      "encryption" => nil,
      "secrets" => { "sample_values" => nil },
      "support_session" => { "sign_in_method" => nil, "support_session_method" => nil, "sign_in_files" => nil },
      "access_trail" => { "recording_call" => nil, "actions" => nil },
      "retention" => { ANY_NAME => { "period" => nil, "job" => nil, "gem" => nil } }
    }.freeze

    def initialize(source)
      @source = source
    end

    def declared
      declared = YAML.safe_load(@source) || {}
      refuse_unknown(declared, KEYS, [])
      declared
    end

    private

    def refuse_unknown(value, keys, path)
      return unless keys && value.is_a?(Hash)

      value.each do |key, inner|
        known = keys.fetch(key) { keys.fetch(ANY_NAME) { raise unknown_key(path + [key]) } }
        refuse_unknown(inner, known, path + [key])
      end
    end

    def unknown_key(path)
      Error.new("#{PATH} holds a key the checker does not know: #{path.join(".")}")
    end
  end
end
