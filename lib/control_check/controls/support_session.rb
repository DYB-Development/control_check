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
        not_defined + not_answering_through + defined_again
      end

      def defined_again
        definitions.drop(1).map do |definition|
          { "finding" => "is defined again", "method" => sign_in_method,
            "file" => definition.file, "line" => definition.line }
        end
      end

      def not_defined
        return [] if definitions.any?

        [{ "finding" => "is not defined", "method" => sign_in_method }]
      end

      def not_answering_through
        definitions.first(1).reject { |definition| definition.calls.include?(support_session_method) }.map do |definition|
          { "finding" => "does not answer through the support session method",
            "method" => sign_in_method, "file" => definition.file, "line" => definition.line }
        end
      end

      def definitions
        @index.definitions(sign_in_method)
      end

      def sign_in_method
        @config.fetch("sign_in_method")
      end

      def support_session_method
        @config.fetch("support_session_method")
      end
    end
  end
end
