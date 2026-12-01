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
end
