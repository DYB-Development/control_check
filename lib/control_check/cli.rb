# frozen_string_literal: true

require "optparse"
require "fileutils"
require "json"
require_relative "check"
require_relative "summary"
require_relative "verify"

module ControlCheck
  class CLI
    REPORT_FILE = "control_check_report.json"
    SUMMARY_FILE = "control_check_summary.json"
    USAGE = "Usage: control_check check [--out DIR]\n       control_check verify SUMMARY_FILE"

    def initialize(root:, stdout:, stderr: $stderr)
      @root = root
      @stdout = stdout
      @stderr = stderr
    end

    def run(argv)
      command, *rest = argv
      case command
      when "check" then check(rest)
      when "verify" then verify(rest)
      else usage
      end
    end

    private

    def usage
      @stderr.puts(USAGE)
      64
    end

    def check(argv)
      out = options(argv).fetch(:out, @root)
      report = Check.new(@root).report
      write(out, report)
      report.passed? ? 0 : 1
    rescue Error => e
      refused(e)
    end

    def refused(error)
      @stderr.puts(error.message)
      2
    end

    def verify(argv)
      return usage unless argv.one?

      verify = Verify.new(@root, read_summary(argv.first))
      return matched if verify.matches?

      mismatched(verify.differing_controls)
    rescue Error => e
      refused(e)
    end

    def read_summary(path)
      raise Error, "No summary file at #{path}." unless File.file?(path)

      JSON.parse(File.read(path))
    end

    def matched
      @stdout.puts("The rebuilt report's digest matches the summary's digest.")
      0
    end

    def mismatched(controls)
      @stdout.puts("The rebuilt report's digest does not match the summary's digest.")
      controls.each { |name| @stdout.puts("The rerun gives a different result for #{name}.") }
      1
    end

    def write(out, report)
      FileUtils.mkdir_p(out)
      File.write(File.join(out, REPORT_FILE), report.to_json)
      summary = Summary.new(report).to_json
      File.write(File.join(out, SUMMARY_FILE), summary)
      @stdout.write(summary)
    end

    def options(argv)
      parsed = {}
      OptionParser.new { |parser| parser.on("--out DIR") { |dir| parsed[:out] = dir } }.parse(argv)
      parsed
    end
  end
end
