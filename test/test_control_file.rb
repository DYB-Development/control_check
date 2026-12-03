# frozen_string_literal: true

require "test_helper"
require "control_check/control_file"

class TestControlFile < Minitest::Test
  def test_stops_the_run_naming_a_section_the_checker_does_not_know
    error = assert_raises(ControlCheck::Error) { ControlCheck::ControlFile.new("encryptoin:\n  User:\n    - ssn\n").declared }

    assert_includes error.message, "encryptoin"
  end

  def test_stops_the_run_naming_a_key_inside_a_section_the_checker_does_not_know
    source = "support_session:\n  sign_in_metod: current_user\n"
    error = assert_raises(ControlCheck::Error) { ControlCheck::ControlFile.new(source).declared }

    assert_includes error.message, "support_session.sign_in_metod"
  end

  def test_stops_the_run_naming_a_key_on_a_retention_record_the_checker_does_not_know
    source = "retention:\n  Integrations::Call:\n    perod: 90 days\n    job: DeleteJob\n"
    error = assert_raises(ControlCheck::Error) { ControlCheck::ControlFile.new(source).declared }

    assert_includes error.message, "retention.Integrations::Call.perod"
  end

  def test_stops_the_run_naming_a_key_on_a_sample_value_the_checker_does_not_know
    source = "secrets:\n  sample_values:\n    - path: test/fixtures/aws.yml\n      line: 1\n"
    error = assert_raises(ControlCheck::Error) { ControlCheck::ControlFile.new(source).declared }

    assert_includes error.message, "secrets.sample_values.path"
  end

  def test_reads_the_standard_criteria_listed_for_a_control
    source = "criteria:\n  encryption:\n    - standard: SOC 2\n      reference: CC6.1\n"

    criteria = ControlCheck::ControlFile.new(source).declared["criteria"]

    assert_equal({ "encryption" => [{ "standard" => "SOC 2", "reference" => "CC6.1" }] }, criteria)
  end

  def test_stops_the_run_naming_the_control_whose_criterion_has_no_standard
    source = "criteria:\n  encryption:\n    - reference: CC6.1\n"
    error = assert_raises(ControlCheck::Error) { ControlCheck::ControlFile.new(source).declared }

    assert_includes error.message, "criteria.encryption"
  end

  def test_stops_the_run_naming_the_control_whose_criterion_has_no_reference
    source = "criteria:\n  retention:\n    - standard: GDPR\n"
    error = assert_raises(ControlCheck::Error) { ControlCheck::ControlFile.new(source).declared }

    assert_includes error.message, "criteria.retention"
  end

  def test_stops_the_run_naming_the_control_whose_criterion_is_not_a_standard_and_reference
    source = "criteria:\n  secrets:\n    - SOC 2 CC6.1\n"
    error = assert_raises(ControlCheck::Error) { ControlCheck::ControlFile.new(source).declared }

    assert_includes error.message, "criteria.secrets"
  end
end
