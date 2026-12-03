# frozen_string_literal: true

require_relative "class_reader"

module ControlCheck
  class SourceIndex
    Definition = Struct.new(:name, :file, :line, :calls)
    Call = Struct.new(:name, :file, :line)

    attr_reader :file_count

    def initialize(sources)
      @file_count = sources.size
      @definitions = []
      @calls = []
      ClassReader.read(sources) { |path| Collector.new(self, path) }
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

    class Collector < ClassReader
      def initialize(index, path)
        super()
        @index = index
        @path = path
        @definitions = {}.compare_by_identity
      end

      private

      def within_namespace(_node, **)
        yield
      end

      def read_method(node)
        definition = Definition.new(node.name.to_s, @path, node.location.start_line, [])
        @index.add_definition(definition)
        @definitions[node] = definition
      end

      def read_call(node)
        open_methods.each { |method| @definitions[method].calls << node.name.to_s }
        @index.add_call(Call.new(node.name.to_s, @path, node.location.start_line))
      end
    end
  end
end
