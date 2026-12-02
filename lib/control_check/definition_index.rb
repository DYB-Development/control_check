# frozen_string_literal: true

require "prism"

module ControlCheck
  class DefinitionIndex
    def initialize(sources)
      @names = []
      sources.sort.each { |_, source| Prism.parse(source).value.accept(Collector.new(@names)) }
    end

    def defined?(name)
      @names.include?(name)
    end

    class Collector < Prism::Visitor
      def initialize(names)
        super()
        @names = names
        @nesting = []
        @singleton = false
      end

      def visit_class_node(node)
        define_namespace(node) { super }
      end

      def visit_module_node(node)
        define_namespace(node) { super }
      end

      def visit_singleton_class_node(node)
        outer = @singleton
        @singleton = node.expression.is_a?(Prism::SelfNode)
        super
        @singleton = outer
      end

      def visit_def_node(node)
        @names << "#{@nesting.join("::")}.#{node.name}" if @singleton || node.receiver.is_a?(Prism::SelfNode)
        super
      end

      private

      def define_namespace(node)
        @nesting.push(node.constant_path.full_name)
        @names << @nesting.join("::")
        yield
        @nesting.pop
      end
    end
  end
end
