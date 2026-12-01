# frozen_string_literal: true

require "prism"

module ControlCheck
  class SourceIndex
    Definition = Struct.new(:name, :file, :line, :calls)
    Call = Struct.new(:name, :file, :line)

    def initialize(sources)
      @definitions = []
      @calls = []
      sources.sort.each { |path, source| Prism.parse(source).value.accept(Collector.new(self, path)) }
    end

    def definitions(name)
      @definitions.select { |definition| definition.name == name }
    end

    def calls(names)
      @calls.select { |call| names.include?(call.name) }
    end

    def add_definition(definition)
      @definitions << definition
    end

    def add_call(call)
      @calls << call
    end

    class Collector < Prism::Visitor
      def initialize(index, path)
        super()
        @index = index
        @path = path
        @open = []
      end

      def visit_def_node(node)
        definition = Definition.new(node.name.to_s, @path, node.location.start_line, [])
        @index.add_definition(definition)
        @open.push(definition)
        super
        @open.pop
      end

      def visit_call_node(node)
        @open.each { |definition| definition.calls << node.name.to_s }
        @index.add_call(Call.new(node.name.to_s, @path, node.location.start_line))
        super
      end
    end
  end
end
