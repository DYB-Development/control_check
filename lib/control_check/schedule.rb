# frozen_string_literal: true

require "yaml"

module ControlCheck
  class Schedule
    PATH = "config/recurring.yml"

    def initialize(source)
      @tasks = YAML.safe_load(source, aliases: true).fetch("production", {}).values
    end

    def scheduled?(job)
      @tasks.any? { |task| task["class"] == job }
    end
  end
end
