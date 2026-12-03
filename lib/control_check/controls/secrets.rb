# frozen_string_literal: true

require_relative "../error"

module ControlCheck
  module Controls
    class Secrets
      SHAPES = {
        "private key" => /-----BEGIN (?:[A-Z]+ )*PRIVATE KEY-----/,
        "AWS access key" => /\b(?:AKIA|ASIA)[0-9A-Z]{16}\b/,
        "GitHub token" => /\b(?:gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{22,})/,
        "Stripe secret key" => /\b[sr]k_(?:live|test)_[0-9A-Za-z]{10,}/,
        "Slack token" => /\bxox[abposr]-[0-9A-Za-z-]{10,}/,
        "Google API key" => /\bAIza[0-9A-Za-z_-]{35}/
      }.freeze
      SECRETS_FILES = {
        "Rails master key" => %r{(?:\A|/)config/master\.key\z},
        "Rails credentials key" => %r{(?:\A|/)config/credentials/[^/]+\.key\z},
        "environment file" => %r{(?:\A|/)\.env(?:\.(?!(?:example|sample|template)\z)[^/]+)?\z}
      }.freeze
      ENCRYPTED_CREDENTIALS = %r{(?:\A|/)config/credentials(?:/[^/]+)?\.yml\.enc\z}

      def initialize(config, sources)
        @config = config
        @sources = sources
      end

      def result
        found = findings
        { "passed" => found.empty?, "findings" => found, "items_checked" => scanned.size }
      end

      private

      def findings
        refuse_missing_sample_files
        sorted = scanned.sort
        sorted.filter_map { |path, _| secrets_file(path) } +
          sorted.flat_map { |path, source| shaped_values(path, source) }
      end

      def scanned
        @sources.reject { |path, _| path.match?(ENCRYPTED_CREDENTIALS) }
      end

      def refuse_missing_sample_files
        missing = @config.fetch("sample_values", []).map { |sample| sample["file"] }.uniq - @sources.keys
        raise NotInCode, "file #{missing.first}" if missing.any?
      end

      def sample_value?(path, line)
        @config.fetch("sample_values", []).any? { |sample| sample["file"] == path && sample["line"] == line }
      end

      def secrets_file(path)
        kind, = SECRETS_FILES.find { |_, pattern| path.match?(pattern) }
        kind && { "finding" => "is a committed secrets file", "kind" => kind, "file" => path }
      end

      def shaped_values(path, source)
        source.scrub.each_line.with_index(1).flat_map do |text, line|
          next [] if sample_value?(path, line)

          SHAPES.select { |_, shape| text.match?(shape) }.map do |kind, _|
            { "finding" => "holds a secret", "kind" => kind, "file" => path, "line" => line }
          end
        end
      end
    end
  end
end
