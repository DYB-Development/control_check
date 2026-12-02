# frozen_string_literal: true

require "prism"

module ControlCheck
  class ControllerIndex
    Callback = Struct.new(:names, :only, :except) do
      def runs_for?(action)
        (only.nil? || only.include?(action)) && !except.to_a.include?(action)
      end
    end

    def initialize(sources)
      @methods = Hash.new { |hash, name| hash[name] = {} }
      @callbacks = Hash.new { |hash, name| hash[name] = [] }
      @calls = Set.new
      sources.sort.each { |_, source| Prism.parse(source).value.accept(Collector.new(self)) }
    end

    def records?(controller, action, call)
      entry_points(controller, action).any? { |name| reaches?(@methods[controller], name, call, []) }
    end

    def called?(call)
      @calls.include?(call)
    end

    def add_callback(controller, callback)
      @callbacks[controller] << callback
    end

    def add_call(controller, method, call)
      @calls << call
      (@methods[controller][method] ||= []) << call if method
    end

    private

    def reaches?(methods, name, call, seen)
      return false if seen.include?(name)

      calls = methods.fetch(name, [])
      calls.include?(call) || calls.any? { |inner| reaches?(methods, inner, call, seen + [name]) }
    end

    def entry_points(controller, action)
      @callbacks[controller].select { |callback| callback.runs_for?(action) }.flat_map(&:names) + [action]
    end

    class Collector < Prism::Visitor
      def initialize(index)
        super()
        @index = index
        @nesting = []
        @method = nil
      end

      def visit_class_node(node)
        @nesting.push(node.constant_path.full_name)
        super
        @nesting.pop
      end

      def visit_module_node(node)
        @nesting.push(node.constant_path.full_name)
        super
        @nesting.pop
      end

      def visit_def_node(node)
        outer = @method
        @method = node.name.to_s
        super
        @method = outer
      end

      def visit_call_node(node)
        @index.add_call(current_name, @method, call_name(node))
        add_callback(node) if node.receiver.nil? && node.name == :before_action && @method.nil?
        super
      end

      private

      def current_name
        @nesting.join("::")
      end

      def add_callback(node)
        arguments = node.arguments&.arguments.to_a
        options = arguments.grep(Prism::KeywordHashNode).flat_map(&:elements)
        callback = Callback.new(names(arguments), option(options, "only"), option(options, "except"))
        @index.add_callback(current_name, callback)
      end

      def option(options, key)
        found = options.find { |element| element.key.is_a?(Prism::SymbolNode) && element.key.unescaped == key }
        found && names(found.value.is_a?(Prism::ArrayNode) ? found.value.elements : [found.value])
      end

      def names(nodes)
        nodes.select { |node| node.is_a?(Prism::SymbolNode) || node.is_a?(Prism::StringNode) }.map(&:unescaped)
      end

      def call_name(node)
        receiver = node.receiver
        return node.name.to_s unless receiver.is_a?(Prism::ConstantReadNode) || receiver.is_a?(Prism::ConstantPathNode)

        "#{receiver.full_name}.#{node.name}"
      end
    end
  end
end
