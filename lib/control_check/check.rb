# frozen_string_literal: true

require "yaml"
require_relative "committed_files"
require_relative "model_index"
require_relative "report"
require_relative "controls/encryption"

module ControlCheck
  class Check
    def initialize(root)
      @files = CommittedFiles.new(root)
    end

    def report
      control_file = @files.read(Report::CONTROL_FILE_PATH)
      sensitive = YAML.safe_load(control_file).fetch("encryption", {})
      Report.new(
        commit: @files.commit,
        control_file: control_file,
        controls: { "encryption" => Controls::Encryption.new(sensitive, model_index).result }
      )
    end

    private

    def model_index
      paths = @files.paths.select { |path| ModelIndex.model_path?(path) }
      ModelIndex.new(paths.to_h { |path| [path, @files.read(path)] })
    end
  end
end
