# frozen_string_literal: true

require "yaml"
require_relative "error"

module ControlCheck
  class ControlFile
    PATH = ".control_check.yml"
    SECTIONS = %w[encryption secrets support_session access_trail retention].freeze

    def initialize(source)
      @source = source
    end

    def declared
      declared = YAML.safe_load(@source) || {}
      unknown = declared.keys - SECTIONS
      raise Error, "#{PATH} holds a key the checker does not know: #{unknown.first}" if unknown.any?

      declared
    end
  end
end
