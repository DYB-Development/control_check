# frozen_string_literal: true

module ControlCheck
  module Controls
    class Encryption
      def initialize(sensitive, index)
        @sensitive = sensitive
        @index = index
      end

      def result
        { "attributes" => attributes }
      end

      private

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
