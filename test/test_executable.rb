# frozen_string_literal: true

require "test_helper"

class TestExecutable < Minitest::Test
  include GitRepo

  EXECUTABLE = File.expand_path("../exe/control_check", __dir__)
  LIB = File.expand_path("../lib", __dir__)

  def test_check_command_writes_the_report_in_the_codebase_it_runs_in
    root = build_repo(
      ".control_check.yml" => "encryption:\n  User:\n    - ssn\n",
      "app/models/user.rb" => "class User < ApplicationRecord\n  encrypts :ssn\nend\n"
    )

    _, status = Open3.capture2e("ruby", "-I", LIB, EXECUTABLE, "check", chdir: root)

    assert status.success? && File.exist?(File.join(root, "control_check_report.json"))
  end
end
