# frozen_string_literal: true

require "prism"

module ControlCheck
  class SourceIndex
    Definition = Struct.new(:name, :file, :line)

    def initialize(sources)
      @definitions = []
      sources.sort.each { |path, source| Prism.parse(source).value.accept(Collector.new(self, path)) }
    end

    def definitions(name)
      @definitions.select { |definition| definition.name == name }
    end

    def add_definition(definition)
      @definitions << definition
    end

    class Collector < Prism::Visitor
      def initialize(index, path)
        super()
        @index = index
        @path = path
      end

      def visit_def_node(node)
        @index.add_definition(Definition.new(node.name.to_s, @path, node.location.start_line))
        super
      end
    end
  end
end
