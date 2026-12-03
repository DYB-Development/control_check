# frozen_string_literal: true

require "test_helper"
require "control_check/check"

class TestCheck < Minitest::Test
  include GitRepo

  def codebase
    build_repo(
      ".control_check.yml" => "encryption:\n  User:\n    - ssn\n    - phone\n",
      "app/models/user.rb" => "class User < ApplicationRecord\n  encrypts :ssn\nend\n",
      "db/schema.rb" => "create_table \"users\" do |t|\n  t.string \"ssn\"\n  t.string \"phone\"\nend\n"
    )
  end

  def test_reports_for_each_sensitive_attribute_whether_it_is_encrypted
    attributes = ControlCheck::Check.new(codebase).report.to_h["controls"]["encryption"]["attributes"]

    assert_equal [
      { "class" => "User", "attribute" => "ssn", "encrypted" => true },
      { "class" => "User", "attribute" => "phone", "encrypted" => false }
    ], attributes
  end

  def test_names_how_many_committed_files_the_run_read
    assert_equal 3, ControlCheck::Check.new(codebase).report.to_h["files_read"]
  end

  def test_reports_the_standard_criteria_the_control_file_lists_for_a_control
    root = build_repo(".control_check.yml" => "encryption: {}\ncriteria:\n  encryption:\n    - standard: SOC 2\n      " \
                                              "reference: CC6.1\n")

    criteria = ControlCheck::Check.new(root).report.to_h["criteria"]["encryption"]

    assert_equal [{ "standard" => "SOC 2", "reference" => "CC6.1" }], criteria
  end

  def test_reports_no_criteria_for_each_control_the_control_file_lists_none_for
    root = build_repo(".control_check.yml" => "encryption: {}\n")

    assert_equal({ "encryption" => [], "secrets" => [] }, ControlCheck::Check.new(root).report.to_h["criteria"])
  end

  def test_reports_that_a_control_checked_no_items_when_the_control_file_names_none
    root = build_repo(".control_check.yml" => "encryption: {}\n")

    assert_equal 0, ControlCheck::Check.new(root).report.to_h["controls"]["encryption"]["items_checked"]
  end

  def test_writes_a_report_when_the_app_folder_holds_files_that_are_not_ruby
    root = build_repo(
      ".control_check.yml" => "encryption:\n  User:\n    - ssn\n",
      "app/models/user.rb" => "class User < ApplicationRecord\n  encrypts :ssn\nend\n",
      "app/views/users/show.html.erb" => "<div class=\"card\"><%= @user.name %></div>\n",
      "app/assets/stylesheets/application.css" => ".card { display: block; }\n",
      "app/javascript/controllers/card_controller.js" => "export default class extends Controller {}\n"
    )

    attributes = ControlCheck::Check.new(root).report.to_h["controls"]["encryption"]["attributes"]

    assert_equal [{ "class" => "User", "attribute" => "ssn", "encrypted" => true }], attributes
  end

  def test_stops_the_run_naming_a_ruby_file_that_does_not_parse
    root = build_repo(
      ".control_check.yml" => "encryption:\n  User:\n    - ssn\n",
      "app/models/user.rb" => "class User < ApplicationRecord\n  encrypts :ssn\nend\n",
      "app/models/broken.rb" => "class Broken < ApplicationRecord\n  def\nend\n"
    )

    error = assert_raises(ControlCheck::Error) { ControlCheck::Check.new(root).report }
    assert_includes error.message, "app/models/broken.rb"
  end

  def test_stops_the_run_naming_a_key_the_control_file_holds_that_the_checker_does_not_know
    root = build_repo(".control_check.yml" => "retension: {}\n")

    error = assert_raises(ControlCheck::Error) { ControlCheck::Check.new(root).report }
    assert_includes error.message, "retension"
  end

  def test_reports_schema_columns_that_look_sensitive_and_the_control_file_names_neither_way
    root = build_repo(
      ".control_check.yml" => "encryption:\n  User:\n    - ssn\nnot_sensitive:\n  users:\n    - step_key\n",
      "app/models/user.rb" => "class User < ApplicationRecord\n  encrypts :ssn\nend\n",
      "db/schema.rb" => <<~RUBY
        ActiveRecord::Schema[8.0].define(version: 2026_12_01_000000) do
          create_table "users", force: :cascade do |t|
            t.string "ssn"
            t.string "step_key"
            t.string "reset_password_token"
          end
        end
      RUBY
    )

    expected = [{ "finding" => "looks sensitive and is named neither sensitive nor not sensitive", "table" => "users",
                  "column" => "reset_password_token", "file" => "db/schema.rb", "line" => 5 }]
    assert_equal expected, ControlCheck::Check.new(root).report.to_h["controls"]["encryption"]["findings"]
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
      "app/controllers/concerns/support_switch.rb" => "def current_user = effective_person\n",
      "app/controllers/support_sign_ins_controller.rb" => "def create = start_support_session\n",
      "lib/backdoor.rb" => "module Backdoor\n  def enter = sign_in(user)\nend\n",
      "test/controllers/sessions_test.rb" => "sign_in(users(:one))\n",
      "Gemfile.lock" => "GEM\n  specs:\n    pretender (0.5.0)\n",
      "config/routes.rb" => "Rails.application.routes.draw do\n  post :impersonate\nend\n"
    )

    expected = [
      { "finding" => "signs in outside the sign-in files", "call" => "sign_in",
        "file" => "lib/backdoor.rb", "line" => 2 },
      { "finding" => "acts as another user", "gem" => "pretender" },
      { "finding" => "leads to an action that impersonates", "route" => "post :impersonate",
        "file" => "config/routes.rb", "line" => 2 }
    ]
    assert_equal expected, ControlCheck::Check.new(root).report.to_h["controls"]["support_session"]["findings"]
  end

  def test_leaves_out_the_support_session_control_when_the_control_file_does_not_name_it
    refute_includes ControlCheck::Check.new(codebase).report.to_h["controls"].keys, "support_session"
  end

  def test_reports_secrets_in_committed_files_and_passes_the_sample_values_the_control_file_names
    key = "AKIA#{"Q" * 16}"
    root = build_repo(
      ".control_check.yml" => "secrets:\n  sample_values:\n    - file: test/fixtures/aws.yml\n      line: 1\n",
      "test/fixtures/aws.yml" => "key: #{key}\n",
      "config/storage.yml" => "amazon:\n  key: #{key}\n",
      "config/master.key" => "#{"0f" * 16}\n"
    )

    expected = [
      { "finding" => "is a committed secrets file", "kind" => "Rails master key", "file" => "config/master.key" },
      { "finding" => "holds a secret", "kind" => "AWS access key", "file" => "config/storage.yml", "line" => 2 }
    ]
    assert_equal expected, ControlCheck::Check.new(root).report.to_h["controls"]["secrets"]["findings"]
  end

  def test_checks_the_recording_call_and_actions_the_control_file_names
    root = build_repo(
      ".control_check.yml" => <<~YAML,
        access_trail:
          recording_call: Integrations::Hub.record_access
          actions:
            Integrations::CallsController:
              - show
              - index
      YAML
      "hubs/integrations/app/controllers/integrations/calls_controller.rb" => <<~RUBY
        class Integrations::CallsController < Integrations::BaseController
          def index; end

          def show = Integrations::Hub.record_access(person: current_user)
        end
      RUBY
    )

    expected = [{ "finding" => "makes no recording call", "controller" => "Integrations::CallsController",
                  "action" => "index" }]
    assert_equal expected, ControlCheck::Check.new(root).report.to_h["controls"]["access_trail"]["findings"]
  end

  def test_leaves_out_the_access_trail_control_when_the_control_file_does_not_name_it
    refute_includes ControlCheck::Check.new(codebase).report.to_h["controls"].keys, "access_trail"
  end

  def test_checks_the_deletion_jobs_the_control_file_names_against_the_recurring_schedule
    root = build_repo(
      ".control_check.yml" => <<~YAML,
        retention:
          Integrations::Call:
            period: 90 days
            job: Integrations::DeleteOldCallsJob
          AccessTrail::Entry:
            period: 1 year
            job: AccessTrail.prune
            gem: access_trail
          Console::Draft:
            period: 30 days
            job: Console::DeleteOldDraftsJob
      YAML
      "config/recurring.yml" => <<~YAML,
        production:
          delete_old_integration_calls:
            class: Integrations::DeleteOldCallsJob
          prune_access_trail:
            command: "AccessTrail.prune"
      YAML
      "hubs/integrations/app/jobs/integrations/delete_old_calls_job.rb" =>
        "class Integrations::DeleteOldCallsJob < ApplicationJob\nend\n",
      "app/jobs/console/delete_old_drafts_job.rb" => "class Console::DeleteOldDraftsJob < ApplicationJob\nend\n",
      "Gemfile.lock" => "GEM\n  specs:\n    access_trail (1.0.0)\n"
    )

    expected = [
      { "finding" => "has no scheduled deletion job", "record" => "Console::Draft", "job" => "Console::DeleteOldDraftsJob" }
    ]
    assert_equal expected, ControlCheck::Check.new(root).report.to_h["controls"]["retention"]["findings"]
  end

  def test_leaves_out_the_retention_control_when_the_control_file_does_not_name_it
    refute_includes ControlCheck::Check.new(codebase).report.to_h["controls"].keys, "retention"
  end
end
