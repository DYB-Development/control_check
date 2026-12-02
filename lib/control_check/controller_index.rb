# frozen_string_literal: true

require "prism"

module ControlCheck
  class ControllerIndex
    def initialize(sources)
      @methods = Hash.new { |hash, name| hash[name] = {} }
      sources.sort.each { |_, source| Prism.parse(source).value.accept(Collector.new(self)) }
    end

    def records?(controller, action, call)
      @methods[controller].fetch(action, []).include?(call)
    end

    def add_call(controller, method, call)
      (@methods[controller][method] ||= []) << call
    end

    class Collector < Prism::Visitor
      def initialize(index)
        super()
        @index = index
        @nesting = []
        @method = nil
      end

      def visit_class_node(node)
        @nesting.push(node.constant_path.full_name)
        super
        @nesting.pop
      end

      def visit_module_node(node)
        @nesting.push(node.constant_path.full_name)
        super
        @nesting.pop
      end

      def visit_def_node(node)
        outer = @method
        @method = node.name.to_s
        super
        @method = outer
      end

      def visit_call_node(node)
        @index.add_call(@nesting.join("::"), @method, call_name(node)) if @method
        super
      end

      private

      def call_name(node)
        receiver = node.receiver
        return node.name.to_s unless receiver.is_a?(Prism::ConstantReadNode) || receiver.is_a?(Prism::ConstantPathNode)

        "#{receiver.full_name}.#{node.name}"
      end
    end
  end
end
