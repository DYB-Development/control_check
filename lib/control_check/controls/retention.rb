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
        missing + unscheduled
      end

      def missing
        records.reject { |record| @definitions.defined?(record["job"]) }.map do |record|
          finding("has a deletion job that does not exist in the code", record)
        end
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
