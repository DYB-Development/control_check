# frozen_string_literal: true

require "yaml"
require_relative "committed_files"
require_relative "model_index"
require_relative "source_index"
require_relative "lockfile"
require_relative "routes"
require_relative "report"
require_relative "controls/encryption"
require_relative "controls/support_session"
require_relative "controls/secrets"

module ControlCheck
  class Check
    SOURCE_FOLDERS = %w[app/ hubs/ lib/ config/].freeze

    def initialize(root)
      @files = CommittedFiles.new(root)
    end

    def report
      control_file = read_control_file
      Report.new(commit: @files.commit, control_file: control_file, controls: controls(YAML.safe_load(control_file)))
    end

    private

    def controls(declared)
      results = { "encryption" => Controls::Encryption.new(declared.fetch("encryption", {}), model_index).result }
      results["support_session"] = support_session(declared["support_session"]) if declared.key?("support_session")
      results["secrets"] = Controls::Secrets.new(declared["secrets"] || {}, read_all(@files.paths)).result
      results
    end

    def read_control_file
      path = Report::CONTROL_FILE_PATH
      raise Error, "No #{path} is committed at HEAD." unless @files.paths.include?(path)

      @files.read(path)
    end

    def model_index
      paths = @files.paths.select { |path| ModelIndex.model_path?(path) }
      ModelIndex.new(read_all(paths))
    end

    def support_session(config)
      Controls::SupportSession.new(config, index: source_index, locked_gems: locked_gems, routes: routes).result
    end

    def source_index
      paths = @files.paths.select { |path| path.end_with?(".rb") && path.start_with?(*SOURCE_FOLDERS) }
      SourceIndex.new(read_all(paths))
    end

    def locked_gems
      return [] unless @files.paths.include?(Lockfile::PATH)

      Lockfile.new(@files.read(Lockfile::PATH)).gems
    end

    def routes
      Routes.new(read_all(@files.paths.select { |path| Routes.routes_path?(path) })).routes
    end

    def read_all(paths)
      paths.to_h { |path| [path, @files.read(path)] }
    end
  end
end
