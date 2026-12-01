# frozen_string_literal: true

require "test_helper"
require "control_check/model_index"
require "control_check/controls/encryption"

class TestEncryption < Minitest::Test
  def index
    ControlCheck::ModelIndex.new(
      "app/models/user.rb" => <<~RUBY
        class User < ApplicationRecord
          encrypts :ssn
        end
      RUBY
    )
  end

  def test_reports_an_encrypted_attribute_as_encrypted
    result = ControlCheck::Controls::Encryption.new({ "User" => ["ssn"] }, index).result

    assert_equal [{ "class" => "User", "attribute" => "ssn", "encrypted" => true }], result["attributes"]
  end
end
