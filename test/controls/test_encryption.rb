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

  def test_raises_a_finding_for_an_attribute_left_unencrypted
    result = ControlCheck::Controls::Encryption.new({ "User" => %w[ssn phone] }, index).result

    expected = [{ "class" => "User", "attribute" => "phone", "file" => "app/models/user.rb", "line" => 1 }]
    assert_equal expected, result["findings"]
  end
end
