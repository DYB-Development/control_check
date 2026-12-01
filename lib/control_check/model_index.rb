# frozen_string_literal: true

require "prism"

module ControlCheck
  class ModelIndex
    def self.model_path?(path)
      path.start_with?("app/") || path.match?(%r{\Ahubs/[^/]+/app/})
    end

    def initialize(sources)
      @encrypted = Hash.new { |hash, name| hash[name] = [] }
      @includes = Hash.new { |hash, name| hash[name] = [] }
      @locations = {}
      sources.select { |path, _| self.class.model_path?(path) }.sort.each { |path, source| read(path, source) }
    end

    def encrypted_attributes(class_name)
      included = @includes[class_name].flat_map { |nesting, name| @encrypted[resolve(nesting, name)] }
      (@encrypted[class_name] + included).uniq
    end

    def location(class_name)
      @locations[class_name]
    end

    def add_encrypted(name, attributes)
      @encrypted[name].concat(attributes)
    end

    def add_include(class_name, nesting, module_name)
      @includes[class_name] << [nesting, module_name]
    end

    def add_location(class_name, path, line)
      @locations[class_name] ||= [path, line]
    end

    private

    def read(path, source)
      Prism.parse(source).value.accept(Collector.new(self, path))
    end

    def resolve(nesting, name)
      candidates = nesting.size.downto(0).map { |depth| (nesting.first(depth) + [name]).join("::") }
      candidates.find { |candidate| @encrypted.key?(candidate) } || name
    end

    class Collector < Prism::Visitor
      def initialize(index, path)
        super()
        @index = index
        @path = path
        @nesting = []
        @classes = []
      end

      def visit_class_node(node)
        @nesting.push(node.constant_path.full_name)
        @classes.push(current_name)
        @index.add_location(current_name, @path, node.location.start_line)
        super
        @classes.pop
        @nesting.pop
      end

      def visit_module_node(node)
        @nesting.push(node.constant_path.full_name)
        super
        @nesting.pop
      end

      def visit_call_node(node)
        record_call(node) if node.receiver.nil? && @nesting.any?
        super
      end

      private

      def record_call(node)
        case node.name
        when :encrypts then @index.add_encrypted(current_name, symbol_arguments(node))
        when :include then record_include(node)
        end
      end

      def record_include(node)
        return unless @classes.last == current_name

        constant_arguments(node).each { |name| @index.add_include(current_name, @nesting.dup, name) }
      end

      def current_name
        @nesting.join("::")
      end

      def symbol_arguments(node)
        node.arguments&.arguments.to_a.grep(Prism::SymbolNode).map(&:unescaped)
      end

      def constant_arguments(node)
        node.arguments&.arguments.to_a.select { |argument| constant?(argument) }.map(&:full_name)
      end

      def constant?(argument)
        argument.is_a?(Prism::ConstantReadNode) || argument.is_a?(Prism::ConstantPathNode)
      end
    end
  end
end
