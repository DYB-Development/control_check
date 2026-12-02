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
      "app/models/user.rb" => "class User < ApplicationRecord\n  encrypts :ssn\nend\n",
      "db/schema.rb" => "create_table \"users\" do |t|\n  t.string \"ssn\"\n  t.string \"phone\"\nend\n"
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

  def test_writes_byte_identical_reports_on_two_runs_of_one_commit
    root = codebase
    _, first = run_check(root)
    _, second = run_check(root)

    assert_equal File.binread(File.join(first, "control_check_report.json")),
                 File.binread(File.join(second, "control_check_report.json"))
  end

  def test_an_ignored_or_uncommitted_file_changes_nothing_in_the_report
    root = codebase
    _, before = run_check(root)
    write_files(root, ".gitignore" => "app/models/ignored.rb\n",
                      "app/models/ignored.rb" => "class User\n  encrypts :phone\nend\n",
                      "app/models/user.rb" => "class User\n  encrypts :ssn, :phone\nend\n")
    _, after = run_check(root)

    assert_equal File.binread(File.join(before, "control_check_report.json")),
                 File.binread(File.join(after, "control_check_report.json"))
  end

  def test_says_the_control_file_is_missing_and_exits_two_when_none_is_committed
    root = build_repo("app/models/user.rb" => "class User; end\n")
    stderr = StringIO.new

    status = ControlCheck::CLI.new(root: root, stdout: StringIO.new, stderr: stderr).run(["check", "--out", root])

    assert_equal [2, "No .control_check.yml is committed at HEAD.\n"], [status, stderr.string]
  end

  def test_refuses_a_command_it_does_not_know
    stderr = StringIO.new

    status = ControlCheck::CLI.new(root: codebase, stdout: StringIO.new, stderr: stderr).run(["audit"])

    usage = "Usage: control_check check [--out DIR]\n       control_check verify SUMMARY_FILE\n"
    assert_equal [64, usage], [status, stderr.string]
  end

  def test_prints_the_summary
    root = codebase
    stdout = StringIO.new
    out = Dir.mktmpdir("control_check_out")
    (@repos ||= []) << out

    ControlCheck::CLI.new(root: root, stdout: stdout).run(["check", "--out", out])

    assert_equal File.read(File.join(out, "control_check_summary.json")), stdout.string
  end

  def run_verify(root, summary_path)
    stdout = StringIO.new
    stderr = StringIO.new
    status = ControlCheck::CLI.new(root: root, stdout: stdout, stderr: stderr).run(["verify", summary_path])
    [status, stdout.string, stderr.string]
  end

  def test_verify_says_the_digest_matches_and_exits_zero
    root = codebase
    _, out = run_check(root)

    status, stdout, = run_verify(root, File.join(out, "control_check_summary.json"))

    assert_equal [0, "The rebuilt report's digest matches the summary's digest.\n"], [status, stdout]
  end

  def test_verify_names_each_control_that_differs_and_exits_one_when_the_digest_does_not_match
    root = codebase
    summary = ControlCheck::Summary.new(ControlCheck::Check.new(root).report).to_h
    summary["controls"]["encryption"] = "passed"
    summary["report_sha256"] = "0" * 64
    path = File.join(root, "published_summary.json")
    File.write(path, JSON.generate(summary))

    status, stdout, = run_verify(root, path)

    expected = "The rebuilt report's digest does not match the summary's digest.\n" \
               "The rerun gives a different result for encryption.\n"
    assert_equal [1, expected], [status, stdout]
  end

  def test_verify_refuses_naming_the_summary_commit_and_exits_two_when_the_checkout_is_at_another
    root = codebase
    _, out = run_check(root)
    write_files(root, "README.md" => "Later\n")
    git(root, "add", "-A")
    git(root, "commit", "-q", "-m", "Later")
    summary_path = File.join(out, "control_check_summary.json")
    commit = JSON.parse(File.read(summary_path))["commit"]

    status, _, stderr = run_verify(root, summary_path)

    assert_equal [2, "The summary names commit #{commit}, and the checkout is not at it. " \
                     "Check out #{commit} and run verify again.\n"], [status, stderr]
  end

  def test_verify_says_the_summary_file_is_missing_and_exits_two_when_none_is_there
    root = codebase
    path = File.join(root, "missing_summary.json")

    status, _, stderr = run_verify(root, path)

    assert_equal [2, "No summary file at #{path}.\n"], [status, stderr]
  end

  def test_verify_prints_the_usage_and_exits_64_when_given_no_summary_file
    stderr = StringIO.new

    status = ControlCheck::CLI.new(root: codebase, stdout: StringIO.new, stderr: stderr).run(["verify"])

    assert_equal [64, "#{ControlCheck::CLI::USAGE}\n"], [status, stderr.string]
  end
end
