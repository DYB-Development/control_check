# frozen_string_literal: true

require "test_helper"
require "json"
require "digest"
require "control_check/report"
require "control_check/summary"

class TestSummary < Minitest::Test
  def test_names_the_commit_version_control_file_digest_each_control_and_the_report_digest
    report = ControlCheck::Report.new(
      commit: "abc123", control_file: "encryption: {}\n",
      controls: { "encryption" => { "passed" => false }, "secrets" => { "passed" => true } }
    )

    expected = {
      "checker_version" => ControlCheck::VERSION,
      "commit" => "abc123",
      "control_file_sha256" => Digest::SHA256.hexdigest("encryption: {}\n"),
      "controls" => { "encryption" => "failed", "secrets" => "passed" },
      "report_sha256" => Digest::SHA256.hexdigest(report.to_json)
    }

    assert_equal expected, JSON.parse(ControlCheck::Summary.new(report).to_json)
  end
end
