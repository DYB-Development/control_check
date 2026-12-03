# frozen_string_literal: true

require "test_helper"
require "json"
require "digest"
require "control_check/report"

class TestReport < Minitest::Test
  CONTROL_FILE = "encryption:\n  User:\n    - ssn\n"

  def report(controls = { "encryption" => { "passed" => true } })
    ControlCheck::Report.new(commit: "abc123", control_file: CONTROL_FILE, controls: controls, files_read: 4)
  end

  def test_names_the_commit_checker_version_control_file_digest_criteria_and_files_read_and_no_time
    expected = {
      "checker_version" => ControlCheck::VERSION,
      "commit" => "abc123",
      "control_file" => { "path" => ".control_check.yml", "sha256" => Digest::SHA256.hexdigest(CONTROL_FILE) },
      "controls" => { "encryption" => { "passed" => true } },
      "criteria" => {},
      "files_read" => 4
    }

    assert_equal expected, JSON.parse(report.to_json)
  end

  def test_writes_every_key_in_sorted_order
    controls = { "encryption" => { "passed" => true, "findings" => [{ "line" => 1, "class" => "User" }] } }

    finding = JSON.parse(report(controls).to_json)["controls"]["encryption"]["findings"].first

    assert_equal %w[class line], finding.keys
  end

  def test_holds_the_standard_criteria_listed_for_each_control
    criteria = { "encryption" => [{ "standard" => "SOC 2", "reference" => "CC6.1" }] }
    report = ControlCheck::Report.new(commit: "abc123", control_file: CONTROL_FILE, files_read: 4,
                                      controls: { "encryption" => { "passed" => true } }, criteria: criteria)

    assert_equal criteria, JSON.parse(report.to_json)["criteria"]
  end
end
