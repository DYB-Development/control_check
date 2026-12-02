# frozen_string_literal: true

require "test_helper"
require "control_check/controls/retention"
require "control_check/schedule"
require "control_check/definition_index"

class TestRetention < Minitest::Test
  CONFIG = {
    "Integrations::Call" => { "period" => "90 days", "job" => "Integrations::DeleteOldCallsJob" }
  }.freeze

  RECURRING = "production:\n  delete_calls:\n    class: Integrations::DeleteOldCallsJob\n"
  JOB = { "app/jobs/delete_old_calls_job.rb" => "class Integrations::DeleteOldCallsJob < ApplicationJob\nend\n" }.freeze

  def result(config: CONFIG, recurring: RECURRING, sources: JOB, locked_gems: [])
    ControlCheck::Controls::Retention.new(
      config, schedule: ControlCheck::Schedule.new(recurring), definitions: ControlCheck::DefinitionIndex.new(sources),
              locked_gems: locked_gems
    ).result
  end

  def test_lists_each_named_record_with_its_retention_period_and_deletion_job
    expected = [{ "record" => "Integrations::Call", "period" => "90 days", "job" => "Integrations::DeleteOldCallsJob" }]
    assert_equal expected, result["records"]
  end

  def test_passes_when_each_deletion_job_exists_and_is_scheduled
    assert result["passed"]
  end

  def test_raises_a_finding_naming_the_record_and_the_job_when_the_job_is_not_scheduled
    expected = [{ "finding" => "has no scheduled deletion job", "record" => "Integrations::Call",
                  "job" => "Integrations::DeleteOldCallsJob" }]
    assert_equal expected, result(recurring: "production: {}\n")["findings"]
  end

  def test_raises_a_finding_naming_the_record_and_the_job_when_the_job_does_not_exist_in_the_code
    expected = [{ "finding" => "has a deletion job that does not exist in the code", "record" => "Integrations::Call",
                  "job" => "Integrations::DeleteOldCallsJob" }]
    assert_equal expected, result(sources: {})["findings"]
  end

  def test_a_job_from_a_locked_gem_the_control_file_names_exists
    config = { "AccessTrail::Entry" => { "period" => "1 year", "job" => "AccessTrail.prune", "gem" => "access_trail" } }
    recurring = "production:\n  prune_access_trail:\n    command: \"AccessTrail.prune\"\n"

    assert result(config: config, recurring: recurring, sources: {}, locked_gems: ["access_trail"])["passed"]
  end

  def test_says_it_checks_that_a_deletion_job_exists_and_is_scheduled_and_not_what_it_deletes
    assert_equal "that each record's deletion job exists in the code and is scheduled, not what the job deletes",
                 result["checks"]
  end
end
