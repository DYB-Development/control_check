# frozen_string_literal: true

require "test_helper"
require "control_check/definition_index"

class TestDefinitionIndex < Minitest::Test
  JOB = "hubs/integrations/app/jobs/integrations/delete_old_calls_job.rb"

  def index(source)
    ControlCheck::DefinitionIndex.new(JOB => source)
  end

  def test_a_class_defined_with_its_full_name_is_defined
    found = index("class Integrations::DeleteOldCallsJob < ApplicationJob\nend\n")

    assert found.defined?("Integrations::DeleteOldCallsJob")
  end

  def test_a_class_defined_inside_a_module_is_defined_by_its_full_name
    found = index("module Integrations\n  class DeleteOldCallsJob < ApplicationJob\n  end\nend\n")

    assert found.defined?("Integrations::DeleteOldCallsJob")
  end

  def test_a_method_defined_on_self_is_defined_as_receiver_and_method
    found = index("module AccessTrail\n  def self.prune\n  end\nend\n")

    assert found.defined?("AccessTrail.prune")
  end

  def test_a_method_defined_in_the_singleton_class_is_defined_as_receiver_and_method
    found = index("module AccessTrail\n  class << self\n    def prune\n    end\n  end\nend\n")

    assert found.defined?("AccessTrail.prune")
  end
end
