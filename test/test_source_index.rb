# frozen_string_literal: true

require "test_helper"
require "control_check/source_index"

class TestSourceIndex < Minitest::Test
  def test_names_the_file_and_line_of_each_definition_of_a_method
    index = ControlCheck::SourceIndex.new(
      "app/controllers/concerns/switch.rb" => "module Switch\n  def current_user\n    effective_person\n  end\nend\n",
      "lib/legacy.rb" => "class Legacy\n\n  def current_user; end\nend\n"
    )

    locations = index.definitions("current_user").map { |definition| [definition.file, definition.line] }

    assert_equal [["app/controllers/concerns/switch.rb", 2], ["lib/legacy.rb", 3]], locations
  end

  def test_lists_the_methods_a_definition_calls
    index = ControlCheck::SourceIndex.new(
      "app/controllers/concerns/switch.rb" => <<~RUBY
        module Switch
          def current_user
            effective_person
          rescue StandardError
            end_support_session
          end
        end
      RUBY
    )

    assert_equal %w[effective_person end_support_session], index.definitions("current_user").first.calls
  end

  def test_names_the_file_and_line_of_each_call_to_the_named_methods
    index = ControlCheck::SourceIndex.new(
      "app/controllers/sessions_controller.rb" => "class SessionsController\n  def create\n    sign_in(user)\n  end\nend\n",
      "config/initializers/auth.rb" => "HOOK = ->(controller, user) { controller.sign_in(:user, user) }\nlog(user)\n"
    )

    calls = index.calls(%w[sign_in]).map { |call| [call.name, call.file, call.line] }

    assert_equal [%w[sign_in app/controllers/sessions_controller.rb] + [3],
                  %w[sign_in config/initializers/auth.rb] + [1]], calls
  end
end
