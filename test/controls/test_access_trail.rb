# frozen_string_literal: true

require "test_helper"
require "control_check/controller_index"
require "control_check/controls/access_trail"

class TestAccessTrail < Minitest::Test
  CONFIG = {
    "recording_call" => "Integrations::Hub.record_access",
    "actions" => { "Integrations::CallsController" => %w[show] }
  }.freeze

  CALLS = "hubs/integrations/app/controllers/integrations/calls_controller.rb"
  CALLS_SOURCE = <<~RUBY
    class Integrations::CallsController < Integrations::BaseController
      def index; end

      def show
        Integrations::Hub.record_access(person: current_user)
      end
    end
  RUBY

  def result(sources = { CALLS => CALLS_SOURCE }, config: CONFIG)
    ControlCheck::Controls::AccessTrail.new(config, ControlCheck::ControllerIndex.new(sources)).result
  end

  def test_passes_when_each_named_action_makes_the_recording_call
    assert result["passed"]
  end

  def test_counts_each_named_action_it_checked
    config = CONFIG.merge("actions" => { "Integrations::CallsController" => %w[index show] })

    assert_equal 2, result(config: config)["items_checked"]
  end

  def test_raises_a_finding_naming_the_controller_and_each_named_action_that_makes_no_recording_call
    config = CONFIG.merge("actions" => { "Integrations::CallsController" => %w[index show] })

    expected = [
      { "finding" => "makes no recording call", "controller" => "Integrations::CallsController", "action" => "index" }
    ]
    assert_equal expected, result(config: config)["findings"]
  end

  def test_stops_the_run_naming_a_recording_call_that_appears_nowhere_in_the_code
    config = CONFIG.merge("recording_call" => "AccessTrail.record!", "actions" => {})
    error = assert_raises(ControlCheck::Error) { result(config: config) }

    assert_includes error.message, "call AccessTrail.record!"
  end

  def test_lists_each_named_action_and_whether_it_records_access
    config = CONFIG.merge("actions" => { "Integrations::CallsController" => %w[show index] })

    expected = [
      { "controller" => "Integrations::CallsController", "action" => "show", "recorded" => true },
      { "controller" => "Integrations::CallsController", "action" => "index", "recorded" => false }
    ]
    assert_equal expected, result(config: config)["actions"]
  end

  def test_stops_the_run_naming_a_controller_that_is_not_in_the_code
    config = CONFIG.merge("actions" => { "Integrations::VisitsController" => %w[show] })
    error = assert_raises(ControlCheck::Error) { result(config: config) }

    assert_includes error.message, "class Integrations::VisitsController"
  end

  def test_stops_the_run_naming_an_action_its_controller_does_not_define
    config = CONFIG.merge("actions" => { "Integrations::CallsController" => %w[show edit] })
    error = assert_raises(ControlCheck::Error) { result(config: config) }

    assert_includes error.message, "method Integrations::CallsController#edit"
  end
end
