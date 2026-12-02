# frozen_string_literal: true

module ControlCheck
  module Controls
    class Retention
      def initialize(config, schedule:, definitions:)
        @config = config
        @schedule = schedule
        @definitions = definitions
      end

      def result
        found = findings
        { "passed" => found.empty?, "records" => records, "findings" => found }
      end

      private

      def findings
        []
      end

      def records
        @config.map do |record, entry|
          { "record" => record, "period" => entry.fetch("period"), "job" => entry.fetch("job") }
        end
      end
    end
  end
end
