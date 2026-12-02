# frozen_string_literal: true

module ControlCheck
  module Controls
    class AccessTrail
      def initialize(config, index)
        @config = config
        @index = index
      end

      def result
        found = findings
        { "passed" => found.empty?, "findings" => found }
      end

      private

      def findings
        actions.reject { |action| action["recorded"] }.map do |action|
          { "finding" => "makes no recording call", "controller" => action["controller"], "action" => action["action"] }
        end
      end

      def actions
        @config.fetch("actions", {}).flat_map do |controller, names|
          names.map do |name|
            { "controller" => controller, "action" => name,
              "recorded" => @index.records?(controller, name, recording_call) }
          end
        end
      end

      def recording_call
        @config.fetch("recording_call")
      end
    end
  end
end
