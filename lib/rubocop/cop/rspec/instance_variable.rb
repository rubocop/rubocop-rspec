# frozen_string_literal: true

module RuboCop
  module Cop
    module RSpec
      # Checks for instance variable usage in specs.
      #
      # Only code that runs on the example is checked: examples, hooks,
      # `let` and `subject` blocks, and instance methods defined in an example
      # group.
      # Instance variables elsewhere, such as in an anonymous controller
      # defined with `controller do`, belong to another object.
      #
      # This cop can be configured with the option `AssignmentOnly` which
      # will configure the cop to only register offenses on instance
      # variable usage if the instance variable is also assigned within
      # the spec.
      #
      # @example
      #   # bad
      #   describe MyClass do
      #     before { @foo = [] }
      #     it { expect(@foo).to be_empty }
      #   end
      #
      #   # good
      #   describe MyClass do
      #     let(:foo) { [] }
      #     it { expect(foo).to be_empty }
      #   end
      #
      #   # good
      #   describe MyController do
      #     controller do
      #       def index
      #         render json: @resource
      #       end
      #     end
      #   end
      #
      # @example with AssignmentOnly configuration
      #   # rubocop.yml
      #   # RSpec/InstanceVariable:
      #   #   AssignmentOnly: true
      #
      #   # bad
      #   describe MyClass do
      #     before { @foo = [] }
      #     it { expect(@foo).to be_empty }
      #   end
      #
      #   # allowed
      #   describe MyClass do
      #     it { expect(@foo).to be_empty }
      #   end
      #
      #   # good
      #   describe MyClass do
      #     let(:foo) { [] }
      #     it { expect(foo).to be_empty }
      #   end
      #
      class InstanceVariable < Base
        include TopLevelGroup

        MSG = 'Avoid instance variables - use let, ' \
              'a method call, or a local variable (if possible).'

        # @!method dynamic_class?(node)
        def_node_matcher :dynamic_class?, <<~PATTERN
          (block (send (const nil? {:Class :Module}) :new ...) ...)
        PATTERN

        # @!method reopened_class?(node)
        def_node_matcher :reopened_class?, <<~PATTERN
          (block (send _ {:class_eval :module_eval} ...) ...)
        PATTERN

        # @!method example_context?(node)
        def_node_matcher :example_context?, <<~PATTERN
          (any_block
            (send nil? {#Examples.all #Hooks.all #Helpers.all #Subjects.all}
              ...)
            ...)
        PATTERN

        # @!method example_group_block?(node)
        def_node_matcher :example_group_block?, <<~PATTERN
          (any_block
            (send #rspec? {#SharedGroups.all #ExampleGroups.all #Includes.all}
              ...)
            ...)
        PATTERN

        # @!method ivar_usage(node)
        def_node_search :ivar_usage, '$(ivar $_)'

        # @!method ivar_assigned?(node)
        def_node_search :ivar_assigned?, '(ivasgn % ...)'

        def on_top_level_group(node)
          ivar_usage(node) do |ivar, name|
            next unless in_example_scope?(ivar)
            next if assignment_only? && !ivar_assigned?(node, name)

            add_offense(ivar)
          end
        end

        private

        # Whether the ivar is in code that runs in the scope of an example:
        # examples, hooks, `let` and `subject` blocks, and methods defined in an
        # example group.
        def in_example_scope?(ivar)
          ivar.each_ancestor(:any_def, :any_block).each do |ancestor|
            return false if ancestor.defs_type?
            return example_group_method?(ancestor) if ancestor.def_type?
            return true if example_context?(ancestor)
            return false if class_scope?(ancestor)
          end
          false
        end

        def class_scope?(node)
          dynamic_class?(node) || reopened_class?(node)
        end

        # Only methods defined directly in an example group run on the
        # example. Methods in `controller do`, `Class.new do`, `class Dummy`
        # etc. belong to another object.
        def example_group_method?(def_node)
          block = enclosing_block(def_node.parent)
          example_group_block?(block)
        end

        # A block with one statement has that statement as its body. With
        # several statements, its body is a `begin` node whose parent is the
        # block.
        def enclosing_block(node)
          node.begin_type? ? node.parent : node
        end

        def assignment_only?
          cop_config['AssignmentOnly']
        end
      end
    end
  end
end
