# frozen_string_literal: true

require "test_helper"
require "control_check/source_index"
require "control_check/controls/support_session"

class TestSupportSession < Minitest::Test
  CONFIG = {
    "sign_in_method" => "current_user",
    "support_session_method" => "effective_person",
    "sign_in_files" => ["app/controllers/support_sign_ins_controller.rb"]
  }.freeze

  SWITCH = "app/controllers/concerns/support_switch.rb"
  SWITCH_SOURCE = "module SupportSwitch\n  def current_user\n    effective_person\n  end\nend\n"

  def result(sources = { SWITCH => SWITCH_SOURCE })
    ControlCheck::Controls::SupportSession.new(CONFIG, index: ControlCheck::SourceIndex.new(sources)).result
  end

  def test_passes_when_the_sign_in_method_is_defined_once_and_answers_through_the_support_session
    assert result["passed"]
  end

  def test_raises_a_finding_when_the_sign_in_method_does_not_answer_through_the_support_session
    found = result(SWITCH => "module SupportSwitch\n  def current_user\n    warden.user\n  end\nend\n")["findings"]

    expected = [{ "finding" => "does not answer through the support session method",
                  "method" => "current_user", "file" => SWITCH, "line" => 2 }]
    assert_equal expected, found
  end

  def test_raises_a_finding_when_the_sign_in_method_is_not_defined
    found = result(SWITCH => "module SupportSwitch\nend\n")["findings"]

    assert_equal [{ "finding" => "is not defined", "method" => "current_user" }], found
  end

  def test_raises_a_finding_naming_the_file_and_line_of_a_second_definition
    found = result(SWITCH => SWITCH_SOURCE,
                   "lib/legacy_auth.rb" => "module LegacyAuth\n\n  def current_user\n    effective_person\n  end\nend\n")["findings"]

    expected = [{ "finding" => "is defined again", "method" => "current_user", "file" => "lib/legacy_auth.rb", "line" => 3 }]
    assert_equal expected, found
  end
end
