# frozen_string_literal: true

require "optparse"
require "fileutils"
require_relative "check"

module ControlCheck
  class CLI
    REPORT_FILE = "control_check_report.json"

    def initialize(root:, stdout:)
      @root = root
      @stdout = stdout
    end

    def run(argv)
      out = options(argv).fetch(:out, @root)
      report = Check.new(@root).report
      FileUtils.mkdir_p(out)
      File.write(File.join(out, REPORT_FILE), report.to_json)
      0
    end

    private

    def options(argv)
      parsed = {}
      OptionParser.new { |parser| parser.on("--out DIR") { |dir| parsed[:out] = dir } }.parse(argv)
      parsed
    end
  end
end
