# frozen_string_literal: true

require "prism"

module ControlCheck
  class Routes
    Route = Struct.new(:text, :file, :line)
    ROUTE_CALLS = %i[get post put patch delete match root resources resource].freeze

    def self.routes_path?(path)
      path == "config/routes.rb" || (path.start_with?("config/routes/") && path.end_with?(".rb"))
    end

    attr_reader :routes

    def initialize(sources)
      @routes = []
      sources.sort.each { |path, source| Prism.parse(source).value.accept(Collector.new(@routes, path)) }
    end

    class Collector < Prism::Visitor
      def initialize(routes, path)
        super()
        @routes = routes
        @path = path
      end

      def visit_call_node(node)
        if node.receiver.nil? && ROUTE_CALLS.include?(node.name)
          @routes << Route.new(node.slice.lines.first.strip, @path, node.location.start_line)
        end
        super
      end
    end
  end
end
