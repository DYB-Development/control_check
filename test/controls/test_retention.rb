# frozen_string_literal: true

require "test_helper"
require "control_check/controls/retention"

class TestRetention < Minitest::Test
  CONFIG = {
    "Integrations::Call" => { "period" => "90 days", "job" => "Integrations::DeleteOldCallsJob" }
  }.freeze

  def result(config: CONFIG)
    ControlCheck::Controls::Retention.new(config).result
  end

  def test_lists_each_named_record_with_its_retention_period_and_deletion_job
    expected = [{ "record" => "Integrations::Call", "period" => "90 days", "job" => "Integrations::DeleteOldCallsJob" }]
    assert_equal expected, result["records"]
  end
end
