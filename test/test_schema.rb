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

  def test_finds_the_table_of_a_class_inside_a_namespace_by_its_full_name
    schema = ControlCheck::Schema.new(<<~RUBY)
      create_table "billing_line_items" do |t|
        t.string "account_number"
      end
    RUBY

    assert_equal "billing_line_items", schema.table_for("Billing::LineItem")
  end

  def test_finds_the_table_of_a_class_inside_a_module_with_no_table_prefix_by_its_own_name
    schema = ControlCheck::Schema.new(<<~RUBY)
      create_table "invoices" do |t|
        t.string "account_number"
      end
    RUBY

    assert_equal "invoices", schema.table_for("Billing::Invoice")
  end

  def test_finds_the_table_of_a_class_whose_name_ends_in_a_consonant_and_y
    schema = ControlCheck::Schema.new("create_table \"companies\" do |t|\n  t.string \"tax_id\"\nend\n")

    assert_equal "companies", schema.table_for("Company")
  end
end
