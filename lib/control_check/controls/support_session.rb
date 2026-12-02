# frozen_string_literal: true

require_relative "../error"

module ControlCheck
  module Controls
    class SupportSession
      SIGN_IN_CALLS = %w[sign_in bypass_sign_in start_support_session impersonate_user].freeze
      ACTING_AS_GEMS = %w[pretender devise_masquerade switch_user].freeze
      IMPERSONATING = /impersonat|masquerad/i

      def initialize(config, index:, paths:, locked_gems: [], routes: [])
        @config = config
        @index = index
        @paths = paths
        @locked_gems = locked_gems
        @routes = routes
      end

      def result
        found = findings
        { "passed" => found.empty?, "findings" => found }
      end

      private

      def findings
        refuse_names_not_in_code
        not_answering_through + defined_again + stray_sign_ins + acting_as_gems + impersonating_routes
      end

      def impersonating_routes
        @routes.select { |route| route.text.match?(IMPERSONATING) }.map do |route|
          { "finding" => "leads to an action that impersonates", "route" => route.text,
            "file" => route.file, "line" => route.line }
        end
      end

      def acting_as_gems
        (@locked_gems & ACTING_AS_GEMS).map { |name| { "finding" => "acts as another user", "gem" => name } }
      end

      def stray_sign_ins
        @index.calls(SIGN_IN_CALLS).reject { |call| sign_in_files.include?(call.file) }.map do |call|
          { "finding" => "signs in outside the sign-in files", "call" => call.name,
            "file" => call.file, "line" => call.line }
        end
      end

      def defined_again
        definitions.drop(1).map do |definition|
          { "finding" => "is defined again", "method" => sign_in_method,
            "file" => definition.file, "line" => definition.line }
        end
      end

      def refuse_names_not_in_code
        refuse_missing("method #{sign_in_method}") if definitions.empty?
        refuse_missing("method #{support_session_method}") unless support_session_method_in_code?
        (sign_in_files - @paths).each { |path| refuse_missing("file #{path}") }
      end

      def sign_in_files
        @config.fetch("sign_in_files", [])
      end

      def support_session_method_in_code?
        @index.definitions(support_session_method).any? || @index.calls([support_session_method]).any?
      end

      def refuse_missing(name)
        raise Error, ".control_check.yml names #{name}, which is not in the code."
      end

      def not_answering_through
        unanswered = definitions.first(1).reject { |definition| definition.calls.include?(support_session_method) }
        unanswered.map do |definition|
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
