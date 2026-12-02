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

  def test_counts_attributes_encrypted_in_an_included_module
    index = ControlCheck::ModelIndex.new(
      "app/models/concerns/sensitive.rb" => <<~RUBY,
        module Sensitive
          extend ActiveSupport::Concern

          included do
            encrypts :ssn
          end
        end
      RUBY
      "app/models/user.rb" => <<~RUBY
        class User < ApplicationRecord
          include Sensitive
        end
      RUBY
    )

    assert_equal %w[ssn], index.encrypted_attributes("User")
  end

  def test_ignores_classes_outside_the_app_folder
    index = ControlCheck::ModelIndex.new(
      "test/support/user.rb" => <<~RUBY
        class User
          encrypts :ssn
        end
      RUBY
    )

    assert_empty index.encrypted_attributes("User")
  end

  def test_does_not_report_a_file_that_is_not_ruby_as_a_model
    index = ControlCheck::ModelIndex.new(
      "app/views/users/show.html.erb" => <<~ERB
        class User
        end
      ERB
    )

    assert_nil index.location("User")
  end

  def test_reads_models_in_hub_folders
    index = ControlCheck::ModelIndex.new(
      "hubs/billing/app/models/invoice.rb" => <<~RUBY
        class Invoice < ApplicationRecord
          encrypts :account_number
        end
      RUBY
    )

    assert_equal %w[account_number], index.encrypted_attributes("Invoice")
  end

  def test_names_the_table_a_class_sets_for_itself
    index = ControlCheck::ModelIndex.new(
      "app/models/console/medium.rb" => <<~RUBY
        class Console::Medium < ApplicationRecord
          self.table_name = "console_mediums"
        end
      RUBY
    )

    assert_equal "console_mediums", index.table_name("Console::Medium")
  end
end
