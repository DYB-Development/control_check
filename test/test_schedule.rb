# frozen_string_literal: true

require "test_helper"
require "control_check/schedule"

class TestSchedule < Minitest::Test
  RECURRING = <<~YAML
    production:
      delete_old_integration_calls:
        class: Integrations::DeleteOldCallsJob
        schedule: "30 4 * * * America/New_York"
      prune_access_trail:
        command: "AccessTrail.prune"
        schedule: "45 4 * * * America/New_York"
  YAML

  def schedule(source = RECURRING)
    ControlCheck::Schedule.new(source)
  end

  def test_a_job_class_named_by_a_recurring_task_is_scheduled
    assert schedule.scheduled?("Integrations::DeleteOldCallsJob")
  end

  def test_a_method_called_by_a_recurring_command_is_scheduled
    assert schedule.scheduled?("AccessTrail.prune")
  end

  def test_a_job_class_a_recurring_command_enqueues_is_scheduled
    source = "production:\n  delete_calls:\n    command: \"Integrations::DeleteOldCallsJob.perform_later(1)\"\n"

    assert schedule(source).scheduled?("Integrations::DeleteOldCallsJob")
  end

  def test_a_job_class_named_only_outside_production_is_not_scheduled
    source = "development:\n  delete_calls:\n    class: Integrations::DeleteOldCallsJob\n"

    refute schedule(source).scheduled?("Integrations::DeleteOldCallsJob")
  end

  def test_a_command_calling_a_method_on_a_constant_path_with_a_dynamic_part_still_schedules_its_job
    source = "production:\n  delete_calls:\n    command: \"jobs::Delete.run; Integrations::DeleteOldCallsJob.perform_later\"\n"

    assert schedule(source).scheduled?("Integrations::DeleteOldCallsJob")
  end

  def test_an_empty_recurring_schedule_schedules_nothing
    refute schedule("").scheduled?("Integrations::DeleteOldCallsJob")
  end
end
