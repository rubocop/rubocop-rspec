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
          calls.select! do |call|
            call.arguments.all?(&:recursive_literal_or_const?)
          end
          find_repeated_groups(calls, key_proc: method(:signature))
        end

        def signature(call)
          [call.arguments, call.block_node&.children&.drop(1)]
        end

        def message(item, repeats)
          format(MSG, name: item.first_argument.source, repeat: repeats)
        end
      end
    end
  end
end
