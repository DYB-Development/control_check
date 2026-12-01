# frozen_string_literal: true

require "test_helper"
require "json"
require "stringio"
require "control_check/cli"
require "control_check/summary"

class TestCLI < Minitest::Test
  include GitRepo

  def codebase(attributes = "    - ssn\n    - phone\n")
    build_repo(
      ".control_check.yml" => "encryption:\n  User:\n#{attributes}",
      "app/models/user.rb" => "class User < ApplicationRecord\n  encrypts :ssn\nend\n"
    )
  end

  def run_check(root)
    out = Dir.mktmpdir("control_check_out")
    (@repos ||= []) << out
    status = ControlCheck::CLI.new(root: root, stdout: StringIO.new).run(["check", "--out", out])
    [status, out]
  end

  def test_writes_the_report
    root = codebase
    _, out = run_check(root)

    assert_equal ControlCheck::Check.new(root).report.to_json, File.read(File.join(out, "control_check_report.json"))
  end

  def test_writes_the_summary
    root = codebase
    _, out = run_check(root)

    expected = ControlCheck::Summary.new(ControlCheck::Check.new(root).report).to_json
    assert_equal expected, File.read(File.join(out, "control_check_summary.json"))
  end

  def test_exits_non_zero_when_a_control_has_a_finding
    status, = run_check(codebase)

    assert_equal 1, status
  end
end
