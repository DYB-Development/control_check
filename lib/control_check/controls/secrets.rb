# frozen_string_literal: true

module ControlCheck
  module Controls
    class Secrets
      SHAPES = {
        "private key" => /-----BEGIN (?:[A-Z]+ )*PRIVATE KEY-----/,
        "AWS access key" => /\b(?:AKIA|ASIA)[0-9A-Z]{16}\b/
      }.freeze

      def initialize(config, sources)
        @config = config
        @sources = sources
      end

      def result
        found = findings
        { "passed" => found.empty?, "findings" => found }
      end

      private

      def findings
        @sources.sort.flat_map { |path, source| shaped_values(path, source) }
      end

      def shaped_values(path, source)
        source.each_line.with_index(1).flat_map do |text, line|
          SHAPES.select { |_, shape| text.match?(shape) }.map do |kind, _|
            { "finding" => "holds a secret", "kind" => kind, "file" => path, "line" => line }
          end
        end
      end
    end
  end
end
