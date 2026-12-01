# frozen_string_literal: true

module ControlCheck
  module Controls
    class SupportSession
      def initialize(config, index:)
        @config = config
        @index = index
      end

      def result
        found = findings
        { "passed" => found.empty?, "findings" => found }
      end

      private

      def findings
        []
      end
    end
  end
end
