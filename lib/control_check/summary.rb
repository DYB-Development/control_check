# frozen_string_literal: true

require "json"
require "digest"

module ControlCheck
  class Summary
    def initialize(report)
      @report = report
    end

    def to_h
      report = @report.to_h
      {
        "checker_version" => report["checker_version"],
        "commit" => report["commit"],
        "control_file_sha256" => report["control_file"]["sha256"],
        "files_read" => report["files_read"],
        "report_sha256" => Digest::SHA256.hexdigest(@report.to_json)
      }.merge(per_control(report)).sort.to_h
    end

    def to_json(*)
      "#{JSON.pretty_generate(to_h)}\n"
    end

    private

    def per_control(report)
      {
        "controls" => each_control(report) { |result| result["passed"] ? "passed" : "failed" },
        "criteria" => report["criteria"].sort.to_h,
        "items_checked" => each_control(report) { |result| result["items_checked"] }
      }
    end

    def each_control(report)
      report["controls"].sort.to_h { |name, result| [name, yield(result)] }
    end
  end
end
