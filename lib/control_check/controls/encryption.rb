# frozen_string_literal: true

require_relative "../error"

module ControlCheck
  module Controls
    class Encryption
      def initialize(sensitive, index, schema)
        @sensitive = sensitive
        @index = index
        @schema = schema
      end

      def result
        found = findings
        { "passed" => found.empty?, "attributes" => attributes, "findings" => found }
      end

      private

      def findings
        attributes.reject { |attribute| attribute["encrypted"] }.map do |attribute|
          file, line = @index.location(attribute["class"])
          { "class" => attribute["class"], "attribute" => attribute["attribute"], "file" => file, "line" => line }
        end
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

        raise Error, ".control_check.yml names class #{class_name}, which is not in the code."
      end

      def refuse_missing_attribute(class_name, name)
        table = @index.table_name(class_name) || @schema.table_for(class_name)
        return if @schema.columns(table).include?(name)

        raise Error, ".control_check.yml names attribute #{class_name}.#{name}, which is not in the code."
      end
    end
  end
end
