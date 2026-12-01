# frozen_string_literal: true

require "test_helper"
require "control_check/routes"

class TestRoutes < Minitest::Test
  def test_names_the_text_file_and_line_of_each_route
    routes = ControlCheck::Routes.new(
      "config/routes.rb" => <<~RUBY,
        Rails.application.routes.draw do
          resources :users do
            member do
              post :impersonate
            end
          end
          draw :accounts
        end
      RUBY
      "config/routes/accounts.rb" => "get \"/switch\", to: \"accounts#switch\"\n"
    )

    found = routes.routes.map { |route| [route.text, route.file, route.line] }

    assert_equal [["get \"/switch\", to: \"accounts#switch\"", "config/routes/accounts.rb", 1],
                  ["resources :users do", "config/routes.rb", 2],
                  ["post :impersonate", "config/routes.rb", 4]], found
  end
end
