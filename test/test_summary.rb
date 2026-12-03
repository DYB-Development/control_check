# frozen_string_literal: true

require "test_helper"
require "json"
require "digest"
require "control_check/check"
require "control_check/report"
require "control_check/summary"

class TestSummary < Minitest::Test
  include GitRepo

  CONTROL_FILE = "encryption:\n  User:\n    - ssn\n"

  def codebase(model)
    build_repo(".control_check.yml" => CONTROL_FILE, "app/models/user.rb" => model)
  end

  def control_file_digest(root)
    ControlCheck::Summary.new(ControlCheck::Check.new(root).report).to_h.fetch("control_file_sha256")
  end

  def test_names_the_commit_version_control_file_digest_each_control_files_read_items_checked_and_report_digest
    report = ControlCheck::Report.new(
      commit: "abc123", control_file: "encryption: {}\n",
      controls: { "encryption" => { "passed" => false, "items_checked" => 2 },
                  "secrets" => { "passed" => true, "items_checked" => 6 } }, files_read: 5
    )

    expected = {
      "checker_version" => ControlCheck::VERSION,
      "commit" => "abc123",
      "control_file_sha256" => Digest::SHA256.hexdigest("encryption: {}\n"),
      "controls" => { "encryption" => "failed", "secrets" => "passed" },
      "criteria" => {},
      "files_read" => 5,
      "items_checked" => { "encryption" => 2, "secrets" => 6 },
      "report_sha256" => Digest::SHA256.hexdigest(report.to_json)
    }

    assert_equal expected, JSON.parse(ControlCheck::Summary.new(report).to_json)
  end

  def test_names_the_standard_criteria_listed_for_each_control
    criteria = { "secrets" => [], "encryption" => [{ "standard" => "SOC 2", "reference" => "CC6.1" }] }
    report = ControlCheck::Report.new(
      commit: "abc123", control_file: "encryption: {}\n", files_read: 4, criteria: criteria,
      controls: { "secrets" => { "passed" => true, "items_checked" => 4 },
                  "encryption" => { "passed" => true, "items_checked" => 0 } }
    )

    assert_equal criteria.sort.to_h, ControlCheck::Summary.new(report).to_h["criteria"]
  end

  def test_names_how_many_items_each_control_checked_including_none
    report = ControlCheck::Report.new(
      commit: "abc123", control_file: "encryption: {}\n", files_read: 4,
      controls: { "secrets" => { "passed" => true, "items_checked" => 4 },
                  "encryption" => { "passed" => true, "items_checked" => 0 } }
    )

    assert_equal({ "encryption" => 0, "secrets" => 4 }, ControlCheck::Summary.new(report).to_h["items_checked"])
  end

  def test_names_how_many_committed_files_the_run_read
    root = codebase("class User\n  encrypts :ssn\nend\n")

    assert_equal 2, ControlCheck::Summary.new(ControlCheck::Check.new(root).report).to_h["files_read"]
  end

  def test_gives_the_same_control_file_digest_at_two_commits_that_hold_the_same_control_file
    root = codebase("class User\n  encrypts :ssn\nend\n")
    first = control_file_digest(root)
    write_files(root, "app/models/user.rb" => "class User < ApplicationRecord\n  encrypts :ssn\nend\n")
    git(root, "commit", "-q", "-am", "Change the model")

    assert_equal first, control_file_digest(root)
  end

  def test_gives_another_control_file_digest_when_the_control_file_changes
    root = codebase("class User\n  encrypts :ssn, :dob\nend\n")
    first = control_file_digest(root)
    write_files(root, ".control_check.yml" => "#{CONTROL_FILE}    - dob\n")
    git(root, "commit", "-q", "-am", "Name another attribute")

    refute_equal first, control_file_digest(root)
  end
end
