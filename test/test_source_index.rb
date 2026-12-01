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
end
