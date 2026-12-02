# frozen_string_literal: true

require_relative "class_reader"

module ControlCheck
  class ModelIndex
    def self.model_path?(path)
      path.end_with?(".rb") && (path.start_with?("app/") || path.match?(%r{\Ahubs/[^/]+/app/}))
    end

    def initialize(sources)
      @encrypted = Hash.new { |hash, name| hash[name] = [] }
      @includes = Hash.new { |hash, name| hash[name] = [] }
      @locations = {}
      @table_names = {}
      ClassReader.read(sources.select { |path, _| self.class.model_path?(path) }) { |path| Collector.new(self, path) }
    end

    def encrypted_attributes(class_name)
      included = @includes[class_name].flat_map { |nesting, name| @encrypted[resolve(nesting, name)] }
      (@encrypted[class_name] + included).uniq
    end

    def location(class_name)
      @locations[class_name]
    end

    def table_name(class_name)
      @table_names[class_name]
    end

    def add_table_name(class_name, table)
      @table_names[class_name] = table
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

    def resolve(nesting, name)
      candidates = nesting.size.downto(0).map { |depth| (nesting.first(depth) + [name]).join("::") }
      candidates.find { |candidate| @encrypted.key?(candidate) } || name
    end

    class Collector < ClassReader
      def initialize(index, path)
        super()
        @index = index
        @path = path
      end

      private

      def read_namespace(node)
        @index.add_location(namespace, @path, node.location.start_line) if in_class?
      end

      def read_call(node)
        record_table_name(node) if node.receiver.is_a?(Prism::SelfNode) && node.name == :table_name=
        return unless node.receiver.nil? && in_namespace?

        case node.name
        when :encrypts then @index.add_encrypted(namespace, symbol_arguments(node))
        when :include then record_include(node)
        end
      end

      def record_table_name(node)
        table = node.arguments&.arguments&.first
        @index.add_table_name(namespace, table.unescaped) if in_class? && table.is_a?(Prism::StringNode)
      end

      def record_include(node)
        return unless in_class?

        constant_arguments(node).each { |name| @index.add_include(namespace, nesting, name) }
      end
    end
  end
end
