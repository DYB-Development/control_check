# frozen_string_literal: true

require "test_helper"
require "control_check/model_index"

class TestModelIndex < Minitest::Test
  def test_lists_attributes_a_class_encrypts
    index = ControlCheck::ModelIndex.new(
      "app/models/user.rb" => <<~RUBY
        class User < ApplicationRecord
          encrypts :ssn, :phone
        end
      RUBY
    )

    assert_equal %w[phone ssn], index.encrypted_attributes("User").sort
  end

  def test_names_the_file_and_line_where_a_class_is_defined
    index = ControlCheck::ModelIndex.new(
      "app/models/user.rb" => <<~RUBY
        # frozen_string_literal: true

        class User < ApplicationRecord
        end
      RUBY
    )

    assert_equal ["app/models/user.rb", 3], index.location("User")
  end
end
