# frozen_string_literal: true

require_relative "../error"

module ControlCheck
  module Controls
    class AccessTrail
      def initialize(config, index)
        @config = config
        @index = index
      end

      def result
        found = findings
        { "passed" => found.empty?, "actions" => actions, "findings" => found }
      end

      private

      def findings
        refuse_missing("call #{recording_call}") unless @index.called?(recording_call)
        unrecorded_actions
      end

      def unrecorded_actions
        actions.reject { |action| action["recorded"] }.map do |action|
          { "finding" => "makes no recording call", "controller" => action["controller"], "action" => action["action"] }
        end
      end

      def actions
        @config.fetch("actions", {}).flat_map do |controller, names|
          refuse_missing("class #{controller}") unless @index.controller?(controller)
          names.map do |name|
            refuse_missing("method #{controller}##{name}") unless @index.defines?(controller, name)
            { "controller" => controller, "action" => name,
              "recorded" => @index.records?(controller, name, recording_call) }
          end
        end
      end

      def recording_call
        @config.fetch("recording_call")
      end

      def refuse_missing(name)
        raise Error, ".control_check.yml names #{name}, which is not in the code."
      end
    end
  end
end
