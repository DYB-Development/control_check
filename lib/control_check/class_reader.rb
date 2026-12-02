# frozen_string_literal: true

require "prism"
require_relative "error"

module ControlCheck
  class ClassReader < Prism::Visitor
    def self.read(sources)
      sources.sort.each do |path, source|
        result = Prism.parse(source)
        raise Error, "#{path} does not parse as Ruby." unless result.success?

        result.value.accept(yield(path))
      end
    end

    def initialize
      super
      @namespaces = []
      @methods = []
      @singleton = false
    end

    def visit_class_node(node)
      within_namespace(node, class_node: true) { super }
    end

    def visit_module_node(node)
      within_namespace(node, class_node: false) { super }
    end

    def visit_singleton_class_node(node)
      outer = @singleton
      @singleton = node.expression.is_a?(Prism::SelfNode)
      super
      @singleton = outer
    end

    def visit_def_node(node)
      @methods.push(node)
      read_method(node)
      super
      @methods.pop
    end

    def visit_call_node(node)
      read_call(node)
      super
    end

    private

    def read_namespace(node); end

    def read_method(node); end

    def read_call(node); end

    def within_namespace(node, class_node:)
      @namespaces.push([node.constant_path.full_name, class_node])
      read_namespace(node)
      yield
      @namespaces.pop
    end

    def namespace
      nesting.join("::")
    end

    def nesting
      @namespaces.map(&:first)
    end

    def in_namespace?
      @namespaces.any?
    end

    def in_class?
      @namespaces.any? && @namespaces.last.last
    end

    def singleton_method?(node)
      @singleton || node.receiver.is_a?(Prism::SelfNode)
    end

    def open_methods
      @methods
    end

    def current_method
      @methods.last&.name&.to_s
    end

    def call_name(node)
      receiver = node.receiver
      return node.name.to_s unless constant?(receiver)

      "#{receiver.full_name}.#{node.name}"
    end

    def symbol_arguments(node)
      node.arguments&.arguments.to_a.grep(Prism::SymbolNode).map(&:unescaped)
    end

    def constant_arguments(node)
      node.arguments&.arguments.to_a.select { |argument| constant?(argument) }.map(&:full_name)
    end

    def constant?(node)
      node.is_a?(Prism::ConstantReadNode) ||
        (node.is_a?(Prism::ConstantPathNode) && (node.parent.nil? || constant?(node.parent)))
    end
  end
end
