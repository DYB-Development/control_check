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

  def test_fails_when_any_attribute_is_unencrypted
    result = ControlCheck::Controls::Encryption.new({ "User" => %w[ssn phone] }, index).result

    refute result["passed"]
  end

  def test_passes_when_every_attribute_is_encrypted
    result = ControlCheck::Controls::Encryption.new({ "User" => %w[ssn] }, index).result

    assert result["passed"]
  end

  def test_stops_the_run_naming_a_class_that_is_not_in_the_code
    encryption = ControlCheck::Controls::Encryption.new({ "Billing::Invoice" => ["number"] }, index)
    error = assert_raises(ControlCheck::Error) { encryption.result }

    assert_includes error.message, "class Billing::Invoice"
  end
end
