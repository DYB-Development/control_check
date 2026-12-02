# frozen_string_literal: true

require "test_helper"
require "control_check/controller_index"

class TestControllerIndex < Minitest::Test
  CALLS = "hubs/integrations/app/controllers/integrations/calls_controller.rb"
  RECORDING_CALL = "Integrations::Hub.record_access"

  def index(source)
    ControlCheck::ControllerIndex.new(CALLS => source)
  end

  def test_an_action_that_makes_the_recording_call_itself_records_access
    found = index(<<~RUBY)
      class Integrations::CallsController < Integrations::BaseController
        def show
          Integrations::Hub.record_access(person: current_user)
        end
      end
    RUBY

    assert found.records?("Integrations::CallsController", "show", RECORDING_CALL)
  end

  def test_an_action_records_access_through_a_before_action_that_runs_for_it
    found = index(<<~RUBY)
      class Integrations::CallsController < Integrations::BaseController
        before_action :record_view, only: %i[show edit]

        def show; end

        private

        def record_view
          Integrations::Hub.record_access(person: current_user)
        end
      end
    RUBY

    assert found.records?("Integrations::CallsController", "show", RECORDING_CALL)
  end

  def test_a_before_action_that_skips_the_action_records_nothing_for_it
    found = index(<<~RUBY)
      class Integrations::CallsController < Integrations::BaseController
        before_action :record_view, except: :show

        def show; end

        def record_view
          Integrations::Hub.record_access(person: current_user)
        end
      end
    RUBY

    refute found.records?("Integrations::CallsController", "show", RECORDING_CALL)
  end

  def test_an_action_records_access_through_a_method_of_its_controller_that_it_calls
    found = index(<<~RUBY)
      class Integrations::CallsController < Integrations::BaseController
        def show
          @call = find_call
          record_view
        end

        private

        def record_view
          log_view
        end

        def log_view
          Integrations::Hub.record_access(person: current_user)
        end
      end
    RUBY

    assert found.records?("Integrations::CallsController", "show", RECORDING_CALL)
  end

  def test_names_a_controller_declared_inside_a_module_by_its_full_name
    found = index(<<~RUBY)
      module Integrations
        class CallsController < BaseController
          def show
            Integrations::Hub.record_access(person: current_user)
          end
        end
      end
    RUBY

    assert found.records?("Integrations::CallsController", "show", RECORDING_CALL)
  end

  def test_finds_the_recording_call_beside_a_call_on_a_constant_path_with_a_dynamic_part
    found = index(<<~RUBY)
      class Integrations::CallsController < Integrations::BaseController
        def show
          @aims = record_class::AIMS.keys
          Integrations::Hub.record_access(person: current_user)
        end
      end
    RUBY

    assert found.records?("Integrations::CallsController", "show", RECORDING_CALL)
  end

  def test_says_whether_a_call_appears_anywhere_in_the_code
    found = ControlCheck::ControllerIndex.new(
      "config/initializers/console.rb" => "Integrations::Hub.record_access(person: person)\n"
    )

    assert_equal [true, false], [found.called?(RECORDING_CALL), found.called?("AccessTrail.record!")]
  end

  def test_says_whether_a_controller_defines_a_method
    found = index(<<~RUBY)
      class Integrations::CallsController < Integrations::BaseController
        def show; end
      end
    RUBY

    assert_equal [true, false], [found.defines?("Integrations::CallsController", "show"),
                                 found.defines?("Integrations::CallsController", "edit")]
  end

  def test_says_whether_a_controller_class_is_defined
    found = index("class Integrations::CallsController < Integrations::BaseController\nend\n")

    assert_equal [true, false], [found.controller?("Integrations::CallsController"),
                                 found.controller?("Integrations::VisitsController")]
  end
end
