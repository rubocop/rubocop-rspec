# frozen_string_literal: true

module RuboCop
  module Cop
    module RSpec
      # Checks that chains of messages contain more than one element.
      #
      # @example
      #   # bad
      #   allow(foo).to receive_message_chain(:bar).and_return(42)
      #
      #   # good
      #   allow(foo).to receive(:bar).and_return(42)
      #
      #   # also good
      #   allow(foo).to receive(:bar, :baz)
      #   allow(foo).to receive("bar.baz")
      #
      class SingleArgumentMessageChain < Base
        extend AutoCorrector

        MSG = 'Use `%<recommended>s` instead of calling ' \
              '`%<called>s` with a single argument.'
        ARRAY_MSG = 'Pass the messages as separate arguments to `%<called>s` ' \
                    'instead of wrapping them in an array.'
        RESTRICT_ON_SEND = %i[receive_message_chain stub_chain].freeze

        # @!method message_chain(node)
        def_node_matcher :message_chain, <<~PATTERN
          (send _ {:receive_message_chain :stub_chain} $_)
        PATTERN

        # @!method single_key_hash?(node)
        def_node_matcher :single_key_hash?, '(hash pair)'

        def on_send(node)
          message_chain(node) do |arg|
            return if valid_usage?(arg)

            method = node.method_name

            if arg.array_type?
              msg = format(ARRAY_MSG, called: method)
              add_offense(node.loc.selector, message: msg)
            else
              msg = format(
                MSG, recommended: replacement(method), called: method
              )
              add_offense(node.loc.selector, message: msg) do |corrector|
                autocorrect(corrector, node, method, arg)
              end
            end
          end
        end

        private

        def autocorrect(corrector, node, method, arg)
          corrector.replace(node.loc.selector, replacement(method))
          autocorrect_hash_arg(corrector, node, arg) if single_key_hash?(arg)
        end

        def valid_usage?(node)
          case node.type
          when :array
            false
          when :hash
            !single_key_hash?(node) || chain?(node.pairs.first.key)
          else
            chain?(node)
          end
        end

        # A message that is not a literal may be a chain, too.
        def chain?(message)
          !message.literal? || message.to_s.include?('.')
        end

        def autocorrect_hash_arg(corrector, node, arg)
          pair = arg.pairs.first
          corrector.replace(
            node.loc.selector.end.join(node.source_range.end),
            "(#{key_to_arg(pair.key)}).and_return(#{pair.value.source})"
          )
        end

        def key_to_arg(node)
          node.sym_type? ? node.value.inspect : node.source
        end

        def replacement(method)
          method.equal?(:receive_message_chain) ? 'receive' : 'stub'
        end
      end
    end
  end
end
