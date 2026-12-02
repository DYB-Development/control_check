# frozen_string_literal: true

module ControlCheck
  module Controls
    class Retention
      def initialize(config)
        @config = config
      end

      def result
        { "records" => records }
      end

      private

      def records
        @config.map do |record, entry|
          { "record" => record, "period" => entry.fetch("period"), "job" => entry.fetch("job") }
        end
      end
    end
  end
end
