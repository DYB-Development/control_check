# frozen_string_literal: true

require "yaml"
require_relative "error"

module ControlCheck
  class ControlFile
    PATH = ".control_check.yml"
    ANY_NAME = "*"
    CRITERIA = [{ "standard" => nil, "reference" => nil }].freeze
    CONTROLS = %w[encryption secrets support_session access_trail retention].freeze
    KEYS = {
      "encryption" => nil,
      "not_sensitive" => nil,
      "secrets" => { "sample_values" => [{ "file" => nil, "line" => nil }] },
      "support_session" => { "sign_in_method" => nil, "support_session_method" => nil, "sign_in_files" => nil },
      "access_trail" => { "recording_call" => nil, "actions" => nil },
      "retention" => { ANY_NAME => { "period" => nil, "job" => nil, "gem" => nil } },
      "criteria" => CONTROLS.to_h { |name| [name, CRITERIA] }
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
      case [keys, value]
      in [Array, Array] then value.each { |entry| refuse_unknown(entry, keys.first, path) }
      in [Hash, Hash] then value.each { |key, inner| refuse_unknown_entry(inner, keys, path + [key]) }
      else nil
      end
    end

    def refuse_unknown_entry(value, keys, path)
      known = keys.fetch(path.last) { keys.fetch(ANY_NAME) { raise unknown_key(path) } }
      refuse_unknown(value, known, path)
    end

    def unknown_key(path)
      Error.new("#{PATH} holds a key the checker does not know: #{path.join(".")}")
    end
  end
end
