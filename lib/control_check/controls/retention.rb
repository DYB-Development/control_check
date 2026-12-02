# frozen_string_literal: true

require_relative "../error"

module ControlCheck
  module Controls
    class Retention
      CHECKS = "that each record's deletion job exists in the code and is scheduled, not what the job deletes"

      def initialize(config, schedule:, definitions:, locked_gems: [])
        @config = config
        @schedule = schedule
        @definitions = definitions
        @locked_gems = locked_gems
      end

      def result
        found = findings
        { "passed" => found.empty?, "checks" => CHECKS, "records" => records, "findings" => found }
      end

      private

      def findings
        missing = records.reject { |record| exists?(record) }.map { |record| record["job"] }
        raise Error, ".control_check.yml names job #{missing.first}, which is not in the code." if missing.any?

        unscheduled
      end

      def exists?(record)
        @definitions.defined?(record["job"]) || @locked_gems.include?(@config.dig(record["record"], "gem"))
      end

      def unscheduled
        records.reject { |record| @schedule.scheduled?(record["job"]) }.map do |record|
          finding("has no scheduled deletion job", record)
        end
      end

      def finding(text, record)
        { "finding" => text, "record" => record["record"], "job" => record["job"] }
      end

      def records
        @config.map do |record, entry|
          { "record" => record, "period" => entry.fetch("period"), "job" => entry.fetch("job") }
        end
      end
    end
  end
end
