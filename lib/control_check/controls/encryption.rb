# frozen_string_literal: true

require_relative "../error"
require_relative "../schema"

module ControlCheck
  module Controls
    class Encryption
      SENSITIVE_LOOKING = /token|secret|password|credential|key/i

      def initialize(sensitive, index, schema, not_sensitive: {})
        @sensitive = sensitive
        @index = index
        @schema = schema
        @not_sensitive = not_sensitive
      end

      def result
        found = findings
        { "passed" => found.empty?, "attributes" => attributes, "findings" => found,
          "items_checked" => attributes.size }
      end

      private

      def findings
        unencrypted + unnamed_columns
      end

      def unencrypted
        attributes.reject { |attribute| attribute["encrypted"] }.map do |attribute|
          file, line = @index.location(attribute["class"])
          { "class" => attribute["class"], "attribute" => attribute["attribute"], "file" => file, "line" => line }
        end
      end

      def unnamed_columns
        named = named_columns
        @schema.all_columns.select { |column| column.name.match?(SENSITIVE_LOOKING) }
               .reject { |column| named.include?([column.table, column.name]) }
               .map { |column| unnamed_column(column) }
      end

      def named_columns
        sensitive = @sensitive.flat_map { |class_name, names| names.map { |name| [table(class_name), name] } }
        sensitive + not_sensitive_columns
      end

      def not_sensitive_columns
        @not_sensitive.flat_map do |table, names|
          names.map do |name|
            raise NotInCode, "attribute #{table}.#{name}" unless @schema.columns(table).include?(name)

            [table, name]
          end
        end
      end

      def unnamed_column(column)
        { "finding" => "looks sensitive and is named neither sensitive nor not sensitive",
          "table" => column.table, "column" => column.name, "file" => Schema::PATH, "line" => column.line }
      end

      def table(class_name)
        @index.table_name(class_name) || @schema.table_for(class_name)
      end

      def attributes
        @sensitive.flat_map do |class_name, names|
          refuse_missing(class_name)
          names.map do |name|
            encrypted = @index.encrypted_attributes(class_name).include?(name)
            refuse_missing_attribute(class_name, name) unless encrypted
            { "class" => class_name, "attribute" => name, "encrypted" => encrypted }
          end
        end
      end

      def refuse_missing(class_name)
        return if @index.location(class_name)

        raise NotInCode, "class #{class_name}"
      end

      def refuse_missing_attribute(class_name, name)
        return if @schema.columns(table(class_name)).include?(name)

        raise NotInCode, "attribute #{class_name}.#{name}"
      end
    end
  end
end
