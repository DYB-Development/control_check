# frozen_string_literal: true

require_relative "committed_files"
require_relative "control_file"
require_relative "model_index"
require_relative "schema"
require_relative "source_index"
require_relative "controller_index"
require_relative "definition_index"
require_relative "schedule"
require_relative "lockfile"
require_relative "routes"
require_relative "report"
require_relative "controls/encryption"
require_relative "controls/support_session"
require_relative "controls/secrets"
require_relative "controls/access_trail"
require_relative "controls/retention"

module ControlCheck
  class Check
    SOURCE_FOLDERS = %w[app/ hubs/ lib/ config/].freeze
    DECLARED_CONTROLS = %w[support_session access_trail retention].freeze

    def initialize(root)
      @files = CommittedFiles.new(root)
    end

    def report
      control_file = read_control_file
      declared = ControlFile.new(control_file).declared
      results = controls(declared)
      Report.new(commit: @files.commit, control_file: control_file, controls: results, files_read: @files.files_read,
                 criteria: criteria(declared, results.keys))
    end

    private

    def controls(declared)
      encryption = Controls::Encryption.new(declared.fetch("encryption", {}), model_index, schema,
                                            not_sensitive: declared.fetch("not_sensitive", {}))
      results = { "encryption" => encryption.result }
      results["secrets"] = Controls::Secrets.new(declared["secrets"] || {}, read_all(@files.paths)).result
      results.merge(declared_controls(declared))
    end

    def criteria(declared, names)
      listed = declared.fetch("criteria", {})
      names.to_h { |name| [name, listed.fetch(name, [])] }
    end

    def declared_controls(declared)
      DECLARED_CONTROLS.select { |name| declared.key?(name) }.to_h { |name| [name, send(name, declared[name])] }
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
      Controls::SupportSession.new(config, index: source_index, paths: @files.paths, locked_gems: locked_gems,
                                           routes: routes).result
    end

    def access_trail(config)
      Controls::AccessTrail.new(config, ControllerIndex.new(sources)).result
    end

    def retention(config)
      Controls::Retention.new(config, schedule: schedule, definitions: DefinitionIndex.new(sources),
                                      locked_gems: locked_gems).result
    end

    def schema
      Schema.new(@files.paths.include?(Schema::PATH) ? @files.read(Schema::PATH) : "")
    end

    def schedule
      Schedule.new(@files.paths.include?(Schedule::PATH) ? @files.read(Schedule::PATH) : "")
    end

    def source_index
      SourceIndex.new(sources)
    end

    def sources
      @sources ||= read_all(@files.paths.select { |path| path.end_with?(".rb") && path.start_with?(*SOURCE_FOLDERS) })
    end

    def locked_gems
      return [] unless @files.paths.include?(Lockfile::PATH)

      Lockfile.new(@files.read(Lockfile::PATH)).gems
    end

    def routes
      Routes.new(read_all(@files.paths.select { |path| Routes.routes_path?(path) })).routes
    end

    def read_all(paths)
      @files.read_all(paths)
    end
  end
end
