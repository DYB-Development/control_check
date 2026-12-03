# frozen_string_literal: true

require "test_helper"
require "control_check/model_index"
require "control_check/schema"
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

  def schema
    ControlCheck::Schema.new("create_table \"users\" do |t|\n  t.string \"ssn\"\n  t.string \"phone\"\nend\n")
  end

  def test_reports_an_encrypted_attribute_as_encrypted
    result = ControlCheck::Controls::Encryption.new({ "User" => ["ssn"] }, index, schema).result

    assert_equal [{ "class" => "User", "attribute" => "ssn", "encrypted" => true }], result["attributes"]
  end

  def test_counts_each_attribute_it_checked
    result = ControlCheck::Controls::Encryption.new({ "User" => %w[ssn phone] }, index, schema).result

    assert_equal 2, result["items_checked"]
  end

  def test_raises_a_finding_for_an_attribute_left_unencrypted
    result = ControlCheck::Controls::Encryption.new({ "User" => %w[ssn phone] }, index, schema).result

    expected = [{ "class" => "User", "attribute" => "phone", "file" => "app/models/user.rb", "line" => 1 }]
    assert_equal expected, result["findings"]
  end

  def test_fails_when_any_attribute_is_unencrypted
    result = ControlCheck::Controls::Encryption.new({ "User" => %w[ssn phone] }, index, schema).result

    refute result["passed"]
  end

  def test_passes_when_every_attribute_is_encrypted
    result = ControlCheck::Controls::Encryption.new({ "User" => %w[ssn] }, index, schema).result

    assert result["passed"]
  end

  def test_stops_the_run_naming_a_class_that_is_not_in_the_code
    encryption = ControlCheck::Controls::Encryption.new({ "Billing::Invoice" => ["number"] }, index, schema)
    error = assert_raises(ControlCheck::Error) { encryption.result }

    assert_includes error.message, "class Billing::Invoice"
  end

  def test_stops_the_run_naming_an_attribute_that_is_neither_encrypted_nor_a_column_of_its_table
    encryption = ControlCheck::Controls::Encryption.new({ "User" => %w[ssn phnoe] }, index, schema)
    error = assert_raises(ControlCheck::Error) { encryption.result }

    assert_includes error.message, "attribute User.phnoe"
  end

  def test_raises_a_finding_for_a_column_that_looks_sensitive_and_the_control_file_does_not_name
    schema = ControlCheck::Schema.new(<<~RUBY)
      create_table "users" do |t|
        t.string "ssn"
        t.string "phone"
        t.string "api_token"
      end
    RUBY
    result = ControlCheck::Controls::Encryption.new({ "User" => %w[ssn] }, index, schema).result

    expected = [{ "finding" => "looks sensitive and is named neither sensitive nor not sensitive",
                  "table" => "users", "column" => "api_token", "file" => "db/schema.rb", "line" => 4 }]
    assert_equal expected, result["findings"]
  end

  def test_raises_no_finding_for_a_column_that_looks_sensitive_and_the_control_file_names_sensitive
    schema = ControlCheck::Schema.new("create_table \"users\" do |t|\n  t.string \"api_key\"\nend\n")
    source = "class User < ApplicationRecord\n  encrypts :api_key\nend\n"
    index = ControlCheck::ModelIndex.new("app/models/user.rb" => source)

    assert ControlCheck::Controls::Encryption.new({ "User" => %w[api_key] }, index, schema).result["passed"]
  end

  def test_raises_no_finding_for_a_column_that_looks_sensitive_and_the_control_file_names_not_sensitive
    schema = ControlCheck::Schema.new("create_table \"users\" do |t|\n  t.string \"step_key\"\nend\n")
    encryption = ControlCheck::Controls::Encryption.new({}, index, schema,
                                                        not_sensitive: { "users" => %w[step_key] })

    assert encryption.result["passed"]
  end

  def test_stops_the_run_naming_a_column_named_not_sensitive_that_is_not_in_the_schema
    encryption = ControlCheck::Controls::Encryption.new({}, index, schema, not_sensitive: { "users" => %w[stp_key] })
    error = assert_raises(ControlCheck::Error) { encryption.result }

    assert_includes error.message, "attribute users.stp_key"
  end
end
