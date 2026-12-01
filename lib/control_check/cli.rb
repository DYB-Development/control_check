# frozen_string_literal: true

require "optparse"
require "fileutils"
require_relative "check"
require_relative "summary"

module ControlCheck
  class CLI
    REPORT_FILE = "control_check_report.json"
    SUMMARY_FILE = "control_check_summary.json"

    def initialize(root:, stdout:, stderr: $stderr)
      @root = root
      @stdout = stdout
      @stderr = stderr
    end

    def run(argv)
      out = options(argv).fetch(:out, @root)
      report = Check.new(@root).report
      write(out, report)
      report.passed? ? 0 : 1
    rescue Error => e
      @stderr.puts(e.message)
      2
    end

    private

    def write(out, report)
      FileUtils.mkdir_p(out)
      File.write(File.join(out, REPORT_FILE), report.to_json)
      File.write(File.join(out, SUMMARY_FILE), Summary.new(report).to_json)
    end

    def options(argv)
      parsed = {}
      OptionParser.new { |parser| parser.on("--out DIR") { |dir| parsed[:out] = dir } }.parse(argv)
      parsed
    end
  end
end
