# frozen_string_literal: true

module RuboCop
  module Cop
    module RSpec
      # Checks for instance variable usage in specs.
      #
      # Only code that runs on the example is checked: examples, hooks,
      # `let` and `subject` blocks, and methods defined in an example group.
      # Instance variables elsewhere, such as in an anonymous controller
      # defined with `controller do`, belong to another object.
      #
      # This cop can be configured with the option `AssignmentOnly` which
      # will configure the cop to only register offenses on instance
      # variable usage if the instance variable is also assigned within
      # the spec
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

        # @!method custom_matcher?(node)
        def_node_matcher :custom_matcher?, <<~PATTERN
          (block {
            (send nil? :matcher sym)
            (send (const (const nil? :RSpec) :Matchers) :define sym)
          } ...)
        PATTERN

        # @!method example_context?(node)
        def_node_matcher :example_context?, <<~PATTERN
          (any_block
            (send nil? {#Examples.all #Hooks.all #Helpers.all #Subjects.all}
              ...)
            ...)
        PATTERN

        # @!method group_block?(node)
        def_node_matcher :group_block?, <<~PATTERN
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
            next unless in_example_context?(ivar)
            next if valid_usage?(ivar)
            next if assignment_only? && !ivar_assigned?(node, name)

            add_offense(ivar)
          end
        end

        private

        # Examples, hooks, `let`, `subject` and methods defined in an example
        # group all run on the example, which is where instance variables
        # leak state that `let` should hold instead.
        def in_example_context?(node)
          node.each_ancestor(:def, :any_block).any? do |ancestor|
            if ancestor.def_type?
              group_method?(ancestor)
            else
              example_context?(ancestor)
            end
          end
        end

        def group_method?(node)
          parent = node.parent
          parent = parent.parent if parent&.begin_type?
          group_block?(parent)
        end

        def valid_usage?(node)
          node.each_ancestor(:block).any? do |block|
            dynamic_class?(block) || reopened_class?(block) ||
              custom_matcher?(block)
          end
        end

        def assignment_only?
          cop_config['AssignmentOnly']
        end
      end
    end
  end
end
