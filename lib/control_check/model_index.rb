# frozen_string_literal: true

require "prism"

module ControlCheck
  class ModelIndex
    def initialize(sources)
      @encrypted = Hash.new { |hash, name| hash[name] = [] }
      @locations = {}
      sources.sort.each { |path, source| Prism.parse(source).value.accept(Collector.new(self, path)) }
    end

    def location(class_name)
      @locations[class_name]
    end

    def add_location(class_name, path, line)
      @locations[class_name] ||= [path, line]
    end

    def encrypted_attributes(class_name)
      @encrypted[class_name]
    end

    def add_encrypted(class_name, attributes)
      @encrypted[class_name].concat(attributes)
    end

    class Collector < Prism::Visitor
      def initialize(index, path)
        super()
        @index = index
        @path = path
        @nesting = []
      end

      def visit_class_node(node)
        @nesting.push(node.constant_path.full_name)
        @index.add_location(@nesting.join("::"), @path, node.location.start_line)
        super
        @nesting.pop
      end

      def visit_call_node(node)
        if node.name == :encrypts && node.receiver.nil? && @nesting.any?
          @index.add_encrypted(@nesting.join("::"), symbol_arguments(node))
        end
        super
      end

      private

      def symbol_arguments(node)
        node.arguments&.arguments.to_a.grep(Prism::SymbolNode).map(&:unescaped)
      end
    end
  end
end
