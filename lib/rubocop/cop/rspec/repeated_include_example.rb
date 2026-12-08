# frozen_string_literal: true

module RuboCop
  module Cop
    module RSpec
      # Check for repeated include of shared examples.
      #
      # Shared examples with the same arguments are also compared when they
      # customize the examples with identical blocks.
      #
      # @example
      #   # bad
      #   describe 'foo' do
      #     include_examples 'cool stuff'
      #     include_examples 'cool stuff'
      #   end
      #
      #   # bad
      #   describe 'foo' do
      #     it_behaves_like 'a cool', 'thing'
      #     it_behaves_like 'a cool', 'thing'
      #   end
      #
      #   # bad
      #   context 'foo' do
      #     it_should_behave_like 'a duck'
      #     it_should_behave_like 'a duck'
      #   end
      #
      #   # bad
      #   describe 'foo' do
      #     it_behaves_like('a duck') { let(:color) { :green } }
      #     it_behaves_like('a duck') { let(:color) { :green } }
      #   end
      #
      #   # good
      #   describe 'foo' do
      #     include_examples 'cool stuff'
      #   end
      #
      #   describe 'bar' do
      #     include_examples 'cool stuff'
      #   end
      #
      #   # good
      #   describe 'foo' do
      #     it_behaves_like 'a cool', 'thing'
      #     it_behaves_like 'a cool', 'person'
      #   end
      #
      #   # good
      #   context 'foo' do
      #     it_should_behave_like 'a duck'
      #     it_should_behave_like 'a goose'
      #   end
      #
      class RepeatedIncludeExample < Base
        include RepeatedItems

        MSG = 'Repeated include of shared_examples %<name>s ' \
              'on line(s) %<repeat>s'

        # @!method include_call(node)
        def_node_matcher :include_call, <<~PATTERN
          {$(send nil? #Includes.examples _ ...) (any_block $(send nil? #Includes.examples _ ...) ...)}
        PATTERN

        # @!method reusable_block_pass?(node)
        def_node_matcher :reusable_block_pass?, '(block_pass {lvar sym})'

        # @!method local_block_name(node)
        def_node_matcher :local_block_name, '(block_pass (lvar $_))'

        def on_begin(node)
          repeated_groups(node).each do |group|
            add_repeated_lines(group).each do |call, repeats|
              add_offense(call, message: message(call, repeats))
            end
          end
        end

        private

        def repeated_groups(node)
          calls = node.child_nodes.filter_map { |child| include_call(child) }
          return [] if calls.size < 2

          calls.select! { |call| comparable_arguments?(call) }
          writes = block_assignments(node)
          key = ->(call) { signature(call, writes) }
          find_repeated_groups(calls, key_proc: key)
        end

        def comparable_arguments?(call)
          return false if call.first_argument.block_pass_type?

          call.arguments.all? do |arg|
            arg.recursive_literal_or_const? || reusable_block_pass?(arg)
          end
        end

        def signature(call, writes)
          name = local_block_name(call.last_argument)
          if name
            version = writes[name].count do |pos|
              pos < call.source_range.begin_pos
            end
          end
          [call.arguments, call.block_node&.children&.drop(1), version]
        end

        # An intervening reassignment means the same local can refer to
        # different procs. Only look for writes when a local block is passed.
        def block_assignments(node)
          Hash.new do |writes, name|
            writes[name] = node.each_descendant(:lvasgn).filter_map do |assign|
              next unless assign.children.first == name

              assign.source_range.begin_pos
            end
          end
        end

        def message(item, repeats)
          format(MSG, name: item.first_argument.source, repeat: repeats)
        end
      end
    end
  end
end
