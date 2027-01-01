# frozen_string_literal: true

module RuboCop
  module Cop
    module RSpec
      # Checks for `be` without an argument or with an ignored block.
      #
      # Without an argument, `be` passes for any value except `nil` or `false`.
      # Use `be_truthy` if that is the intended check. With an argument, `be`
      # checks object identity. In both cases, it ignores any block.
      #
      # @example
      #   # bad
      #   expect(foo).to be
      #   expect(values).to all be(&:positive?)
      #   expect(values).to include(be(&:positive?))
      #   expect(foo).to be(1) { |value| value.positive? }
      #
      #   # good
      #   expect(foo).to be_truthy
      #   expect(foo).to be 1.0
      #   expect(foo).to be(true)
      #   expect(values).to all satisfy(&:positive?)
      #   expect(values).to include(satisfy(&:positive?))
      #   expect(foo).to be(1)
      #
      class Be < Base
        MSG = "Don't use `be` without an argument."

        MSG_BLOCK = '`be` ignores this block. Use `satisfy` instead.'

        RESTRICT_ON_SEND = %i[be].freeze

        # @!method bare_be?(node)
        def_node_matcher :bare_be?, <<~PATTERN
          [(send nil? :be) ^(send _ #Runners.all %0)]
        PATTERN

        # @!method expectation_matcher?(node)
        def_node_matcher :expectation_matcher?, <<~PATTERN
          ^(send _ #Runners.all %0 ...)
        PATTERN

        def on_send(node)
          return if node.receiver

          if node.block_literal? || node.block_argument?
            check_block(node)
          elsif bare_be?(node)
            add_offense(node.loc.selector)
          end
        end

        private

        def check_block(node)
          matcher = node.block_node || node
          until expectation_matcher?(matcher)
            matcher = matcher.parent
            return unless matcher&.type?(:send, :array, :hash, :pair)
          end

          add_offense(node.loc.selector, message: MSG_BLOCK)
        end
      end
    end
  end
end
