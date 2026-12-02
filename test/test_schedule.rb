# frozen_string_literal: true

require "test_helper"
require "control_check/schedule"

class TestSchedule < Minitest::Test
  RECURRING = <<~YAML
    production:
      delete_old_integration_calls:
        class: Integrations::DeleteOldCallsJob
        schedule: "30 4 * * * America/New_York"
  YAML

  def schedule(source = RECURRING)
    ControlCheck::Schedule.new(source)
  end

  def test_a_job_class_named_by_a_recurring_task_is_scheduled
    assert schedule.scheduled?("Integrations::DeleteOldCallsJob")
  end
end
