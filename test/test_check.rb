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

  def test_checks_the_sign_in_method_and_files_the_control_file_names
    root = build_repo(
      ".control_check.yml" => <<~YAML,
        support_session:
          sign_in_method: current_user
          support_session_method: effective_person
          sign_in_files:
            - app/controllers/support_sign_ins_controller.rb
      YAML
      "app/controllers/concerns/support_switch.rb" => "module SupportSwitch\n  def current_user\n    effective_person\n  end\nend\n",
      "app/controllers/support_sign_ins_controller.rb" => "class SupportSignInsController\n  def create\n    start_support_session\n  end\nend\n",
      "lib/backdoor.rb" => "module Backdoor\n  def enter = sign_in(user)\nend\n",
      "test/controllers/sessions_test.rb" => "sign_in(users(:one))\n",
      "Gemfile.lock" => "GEM\n  specs:\n    pretender (0.5.0)\n",
      "config/routes.rb" => "Rails.application.routes.draw do\n  post :impersonate\nend\n"
    )

    expected = [
      { "finding" => "signs in outside the sign-in files", "call" => "sign_in", "file" => "lib/backdoor.rb", "line" => 2 },
      { "finding" => "acts as another user", "gem" => "pretender" },
      { "finding" => "leads to an action that impersonates", "route" => "post :impersonate",
        "file" => "config/routes.rb", "line" => 2 }
    ]
    assert_equal expected, ControlCheck::Check.new(root).report.to_h["controls"]["support_session"]["findings"]
  end

  def test_leaves_out_the_support_session_control_when_the_control_file_does_not_name_it
    assert_equal %w[encryption], ControlCheck::Check.new(codebase).report.to_h["controls"].keys
  end
end
