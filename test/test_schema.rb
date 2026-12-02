# frozen_string_literal: true

require "test_helper"
require "control_check/schema"

class TestSchema < Minitest::Test
  SOURCE = <<~RUBY
    ActiveRecord::Schema[8.0].define(version: 2026_12_01_000000) do
      create_table "users", force: :cascade do |t|
        t.string "email", null: false
        t.string "ssn"
        t.index ["email"], name: "index_users_on_email", unique: true
      end
    end
  RUBY

  def test_lists_the_columns_of_a_table
    assert_equal %w[email ssn], ControlCheck::Schema.new(SOURCE).columns("users")
  end

  def test_stops_the_run_naming_the_schema_when_it_does_not_parse
    error = assert_raises(ControlCheck::Error) { ControlCheck::Schema.new("create_table \"users\" do |t|\n") }

    assert_includes error.message, "db/schema.rb"
  end
end
