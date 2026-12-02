# frozen_string_literal: true

require "yaml"
require "prism"

module ControlCheck
  class Schedule
    PATH = "config/recurring.yml"

    def initialize(source)
      tasks = ((YAML.safe_load(source, aliases: true) || {})["production"] || {}).values
      @names = tasks.flat_map { |task| [task["class"], *command_calls(task["command"])] }.compact
    end

    def scheduled?(job)
      @names.include?(job)
    end

    private

    def command_calls(command)
      return [] unless command

      collector = Collector.new
      Prism.parse(command).value.accept(collector)
      collector.names
    end

    class Collector < Prism::Visitor
      attr_reader :names

      def initialize
        super
        @names = []
      end

      def visit_call_node(node)
        receiver = node.receiver
        @names.push(receiver.full_name, "#{receiver.full_name}.#{node.name}") if constant?(receiver)
        super
      end

      private

      def constant?(node)
        node.is_a?(Prism::ConstantReadNode) ||
          (node.is_a?(Prism::ConstantPathNode) && (node.parent.nil? || constant?(node.parent)))
      end
    end
  end
end
