# frozen_string_literal: true

module ControlCheck
  class Lockfile
    PATH = "Gemfile.lock"
    SPEC = /\A {4}([^\s(]+) \(/

    def initialize(source)
      @source = source
    end

    def gems
      @source.each_line.filter_map { |line| line[SPEC, 1] }.uniq.sort
    end
  end
end
