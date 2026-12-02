# frozen_string_literal: true

module ControlCheck
  class Error < StandardError; end

  class NotInCode < Error
    def initialize(name)
      super(".control_check.yml names #{name}, which is not in the code.")
    end
  end
end
