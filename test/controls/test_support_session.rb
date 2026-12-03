# frozen_string_literal: true

require "test_helper"
require "control_check/source_index"
require "control_check/routes"
require "control_check/controls/support_session"

class TestSupportSession < Minitest::Test
  CONFIG = {
    "sign_in_method" => "current_user",
    "support_session_method" => "effective_person",
    "sign_in_files" => ["app/controllers/support_sign_ins_controller.rb"]
  }.freeze

  SWITCH = "app/controllers/concerns/support_switch.rb"
  SWITCH_SOURCE = "module SupportSwitch\n  def current_user\n    effective_person\n  end\nend\n"

  def result(sources = { SWITCH => SWITCH_SOURCE }, locked_gems: [], routes: {}, paths: CONFIG["sign_in_files"])
    ControlCheck::Controls::SupportSession.new(CONFIG, index: ControlCheck::SourceIndex.new(sources),
                                                       locked_gems: locked_gems, paths: paths,
                                                       routes: ControlCheck::Routes.new(routes).routes).result
  end

  def test_passes_when_the_sign_in_method_is_defined_once_and_answers_through_the_support_session
    assert result["passed"]
  end

  def test_counts_each_source_file_it_searched
    sources = { SWITCH => SWITCH_SOURCE, "lib/support.rb" => "module Support\nend\n" }

    assert_equal 2, result(sources)["items_checked"]
  end

  def test_raises_a_finding_when_the_sign_in_method_does_not_answer_through_the_support_session
    sources = { SWITCH => "module SupportSwitch\n  def current_user\n    warden.user\n  end\nend\n",
                "lib/support.rb" => "def effective_person = nil\n" }
    found = result(sources)["findings"]

    expected = [{ "finding" => "does not answer through the support session method",
                  "method" => "current_user", "file" => SWITCH, "line" => 2 }]
    assert_equal expected, found
  end

  def test_stops_the_run_naming_a_sign_in_method_that_is_not_defined
    error = assert_raises(ControlCheck::Error) { result({ SWITCH => "module SupportSwitch\nend\n" }) }

    assert_includes error.message, "method current_user"
  end

  def test_raises_a_finding_naming_the_file_and_line_of_a_second_definition
    legacy = "module LegacyAuth\n\n  def current_user\n    effective_person\n  end\nend\n"
    found = result({ SWITCH => SWITCH_SOURCE, "lib/legacy_auth.rb" => legacy })["findings"]

    expected = [{ "finding" => "is defined again", "method" => "current_user",
                  "file" => "lib/legacy_auth.rb", "line" => 3 }]
    assert_equal expected, found
  end

  def test_raises_a_finding_for_each_sign_in_or_switch_call_outside_the_sign_in_files
    found = result({ SWITCH => SWITCH_SOURCE,
                     "app/controllers/support_sign_ins_controller.rb" => <<~RUBY,
                       class SupportSignInsController
                         def create
                           start_support_session(acted_as: member)
                         end
                       end
                     RUBY
                     "app/controllers/admin/users_controller.rb" => <<~RUBY })["findings"]
                       class Admin::UsersController
                         def act
                           impersonate_user(user)
                           bypass_sign_in(user)
                         end
                       end
                     RUBY

    expected = [
      { "finding" => "signs in outside the sign-in files", "call" => "impersonate_user",
        "file" => "app/controllers/admin/users_controller.rb", "line" => 3 },
      { "finding" => "signs in outside the sign-in files", "call" => "bypass_sign_in",
        "file" => "app/controllers/admin/users_controller.rb", "line" => 4 }
    ]
    assert_equal expected, found
  end

  def test_raises_a_finding_naming_a_locked_gem_whose_purpose_is_acting_as_another_user
    found = result(locked_gems: %w[pretender rails])["findings"]

    assert_equal [{ "finding" => "acts as another user", "gem" => "pretender" }], found
  end

  def test_raises_a_finding_naming_a_route_to_an_action_that_mentions_impersonating
    routes = { "config/routes.rb" => <<~RUBY }
      Rails.application.routes.draw do
        get :settings
        post "users/:id/act", to: "users#impersonate"
      end
    RUBY

    expected = [{ "finding" => "leads to an action that impersonates",
                  "route" => 'post "users/:id/act", to: "users#impersonate"',
                  "file" => "config/routes.rb", "line" => 3 }]
    assert_equal expected, result(routes: routes)["findings"]
  end

  def test_stops_the_run_naming_a_support_session_method_that_is_neither_defined_nor_called
    source = "module SupportSwitch\n  def current_user\n    warden.user\n  end\nend\n"
    error = assert_raises(ControlCheck::Error) { result({ SWITCH => source }) }

    assert_includes error.message, "method effective_person"
  end

  def test_stops_the_run_naming_a_sign_in_file_that_is_not_committed
    error = assert_raises(ControlCheck::Error) { result(paths: [SWITCH]) }

    assert_includes error.message, "file app/controllers/support_sign_ins_controller.rb"
  end
end
