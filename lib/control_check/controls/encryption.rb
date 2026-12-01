# frozen_string_literal: true

module ControlCheck
  module Controls
    class Encryption
      def initialize(sensitive, index)
        @sensitive = sensitive
        @index = index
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
          names.map do |name|
            { "class" => class_name, "attribute" => name,
              "encrypted" => @index.encrypted_attributes(class_name).include?(name) }
          end
        end
      end
    end
  end
end
