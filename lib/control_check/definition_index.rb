# frozen_string_literal: true

require_relative "class_reader"

module ControlCheck
  class DefinitionIndex
    def initialize(sources)
      @names = []
      ClassReader.read(sources) { Collector.new(@names) }
    end

    def defined?(name)
      @names.include?(name)
    end

    class Collector < ClassReader
      def initialize(names)
        super()
        @names = names
      end

      private

      def read_namespace(_node)
        @names << namespace
      end

      def read_method(node)
        @names << "#{namespace}.#{node.name}" if singleton_method?(node)
      end
    end
  end
end
