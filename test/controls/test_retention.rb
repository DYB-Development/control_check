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

  def result(config: CONFIG, recurring: RECURRING, sources: JOB)
    ControlCheck::Controls::Retention.new(
      config, schedule: ControlCheck::Schedule.new(recurring), definitions: ControlCheck::DefinitionIndex.new(sources)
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
end
