# frozen_string_literal: true

require "test_helper"
require "control_check/check"

class TestCheck < Minitest::Test
  include GitRepo

  def codebase
    build_repo(
      ".control_check.yml" => "encryption:\n  User:\n    - ssn\n    - phone\n",
      "app/models/user.rb" => "class User < ApplicationRecord\n  encrypts :ssn\nend\n"
    )
  end

  def test_reports_for_each_sensitive_attribute_whether_it_is_encrypted
    attributes = ControlCheck::Check.new(codebase).report.to_h["controls"]["encryption"]["attributes"]

    assert_equal [
      { "class" => "User", "attribute" => "ssn", "encrypted" => true },
      { "class" => "User", "attribute" => "phone", "encrypted" => false }
    ], attributes
  end
end
