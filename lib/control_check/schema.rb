# frozen_string_literal: true

require "prism"
require_relative "error"

module ControlCheck
  class Schema
    PATH = "db/schema.rb"
    Column = Struct.new(:table, :name, :line)

    attr_reader :all_columns

    def initialize(source)
      @all_columns = []
      result = Prism.parse(source)
      raise Error, "#{PATH} does not parse as Ruby." unless result.success?

      result.value.accept(Collector.new(@all_columns))
    end

    def columns(table)
      @all_columns.select { |column| column.table == table }.map(&:name)
    end

    def table_for(class_name)
      words = class_name.split("::").map { |part| underscore(part) }
      candidates = [pluralize(words.join("_")), pluralize(words.last)]
      candidates.find { |table| tables.include?(table) }
    end

    def tables
      @all_columns.map(&:table).uniq
    end

    private

    def pluralize(word)
      case word
      when /[^aeiou]y\z/ then word.sub(/y\z/, "ies")
      when /(?:s|x|z|ch|sh)\z/ then "#{word}es"
      else "#{word}s"
      end
    end

    def underscore(name)
      name.gsub(/([A-Z\d]+)([A-Z][a-z])/, '\1_\2').gsub(/([a-z\d])([A-Z])/, '\1_\2').downcase
    end

    class Collector < Prism::Visitor
      NOT_COLUMNS = %i[index check_constraint exclusion_constraint unique_constraint].freeze

      def initialize(columns)
        super()
        @columns = columns
        @table = nil
      end

      def visit_call_node(node)
        return within_table(node) { super } if node.receiver.nil? && node.name == :create_table

        add_column(node) if @table && node.receiver.is_a?(Prism::LocalVariableReadNode)
        super
      end

      private

      def within_table(node)
        @table = first_string(node)
        yield
        @table = nil
      end

      def add_column(node)
        name = first_string(node)
        @columns << Column.new(@table, name, node.location.start_line) if name && !NOT_COLUMNS.include?(node.name)
      end

      def first_string(node)
        first = node.arguments&.arguments&.first
        first.unescaped if first.is_a?(Prism::StringNode)
      end
    end
  end
end
