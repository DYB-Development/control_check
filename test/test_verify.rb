# frozen_string_literal: true

require "test_helper"
require "control_check/check"
require "control_check/summary"
require "control_check/verify"

class TestVerify < Minitest::Test
  include GitRepo

  def codebase
    build_repo(
      ".control_check.yml" => "encryption:\n  User:\n    - ssn\n",
      "app/models/user.rb" => "class User < ApplicationRecord\n  encrypts :ssn\nend\n"
    )
  end

  def summary_of(root)
    ControlCheck::Summary.new(ControlCheck::Check.new(root).report).to_h
  end

  def test_refuses_to_run_naming_the_summary_commit_when_the_checkout_is_at_another
    root = codebase
    summary = summary_of(root).merge("commit" => "0123456789abcdef0123456789abcdef01234567")

    error = assert_raises(ControlCheck::Error) { ControlCheck::Verify.new(root, summary).matches? }
    assert_includes error.message, "0123456789abcdef0123456789abcdef01234567"
  end

  def test_refuses_to_run_naming_the_version_to_install_when_the_summary_names_another
    root = codebase
    summary = summary_of(root).merge("checker_version" => "9.9.9")

    error = assert_raises(ControlCheck::Error) { ControlCheck::Verify.new(root, summary).matches? }
    assert_includes error.message, "Install control_check 9.9.9"
  end

  def test_says_the_digest_matches_when_a_rerun_gives_the_same_report
    root = codebase

    assert ControlCheck::Verify.new(root, summary_of(root)).matches?
  end

  def test_says_the_digest_does_not_match_when_the_summary_names_another_report
    root = codebase
    summary = summary_of(root).merge("report_sha256" => "0" * 64)

    refute ControlCheck::Verify.new(root, summary).matches?
  end

  def test_names_each_control_whose_result_differs_from_the_summary
    root = codebase
    controls = summary_of(root)["controls"].merge("encryption" => "failed", "retention" => "passed")
    summary = summary_of(root).merge("controls" => controls)

    assert_equal %w[encryption retention], ControlCheck::Verify.new(root, summary).differing_controls
  end
end
