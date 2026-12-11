# frozen_string_literal: true

module RuboCop
  module Cop
    module RSpec
      # Check for expectations where `be` is used without argument.
      #
      # The `be` matcher is too generic, as it pass on everything that is not
      # nil or false. If that is the exact intend, use `be_truthy`. In all other
      # cases it's better to specify what exactly is the expected value.
      #
      # @example
      #   # bad
      #   expect(foo).to be
      #   expect(values).to all be(&:positive?)
      #
      #   # good
      #   expect(foo).to be_truthy
      #   expect(foo).to be 1.0
      #   expect(foo).to be(true)
      #   expect(values).to all satisfy(&:positive?)
      #
      class Be < Base
        MSG = "Don't use `be` without an argument."

        MSG_BLOCK = '`be` ignores this block. Use `satisfy` instead.'

        RESTRICT_ON_SEND = Runners.all

        # @!method be_without_args(node)
        def_node_matcher :be_without_args, <<~PATTERN
          (send _ #Runners.all $(send nil? :be))
        PATTERN

        # @!method be_with_block(node)
        def_node_matcher :be_with_block, <<~PATTERN
          {$(send nil? :be block_pass) (any_block $(send nil? :be) ...)}
        PATTERN

        # @!method composed_matcher?(node)
        def_node_matcher :composed_matcher?, <<~PATTERN
          {(send nil? :all _) (send !nil? {:and :or :& :|} _)}
        PATTERN

        def on_send(node)
          be_without_args(node) do |matcher|
            add_offense(matcher.loc.selector)
          end
          check_block(node.first_argument) if node.first_argument
        end

        private

        def check_block(matcher)
          if (call = be_with_block(matcher))
            add_offense(call.loc.selector, message: MSG_BLOCK)
          elsif composed_matcher?(matcher)
            matcher.each_child_node { |part| check_block(part) }
          end
        end
      end
    end
  end
end
