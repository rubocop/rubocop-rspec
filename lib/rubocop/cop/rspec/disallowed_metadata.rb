# frozen_string_literal: true

module RuboCop
  module Cop
    module RSpec
      # Checks for disallowed metadata keys on examples and example groups.
      #
      # Use `DisallowedKeys` to keep debugging tags out of committed specs.
      # A key is flagged regardless of its value. Hook filters can still use it.
      #
      # @example DisallowedKeys: [debug, headless]
      #   # bad
      #   it 'opens the browser', headless: false do; end
      #   describe 'checkout', :debug do; end
      #
      #   # good
      #   it 'opens the browser', type: :system do; end
      #   describe 'checkout' do; end
      class DisallowedMetadata < Base
        MSG = 'Do not use `%<key>s` metadata.'

        # @!method metadata_arguments(node)
        def_node_matcher :metadata_arguments, <<~PATTERN
          (send #rspec? {#Examples.all #ExampleGroups.all #SharedGroups.all} _ $...)
        PATTERN

        # @!method example_call?(node)
        def_node_matcher :example_call?, '(send #rspec? #Examples.all ...)'

        def on_send(node)
          return if cop_config['DisallowedKeys'].empty?

          metadata_arguments(node) do |arguments|
            next unless declaration_scope?(node)

            arguments.pop if arguments.last&.block_pass_type?
            check_metadata(arguments)
          end
        end

        private

        def declaration_scope?(node)
          declaration = node.block_node || node
          declaration.each_ancestor(:any_block, :any_def).none? do |ancestor|
            ancestor.any_def_type? || example_call?(ancestor.send_node)
          end
        end

        def check_metadata(arguments)
          if arguments.last&.hash_type?
            arguments.pop.pairs.each { |pair| check_key(pair.key) }
          end

          arguments.reverse_each do |argument|
            break unless argument.sym_type?

            check_key(argument)
          end
        end

        def check_key(node)
          return unless node.type?(:sym, :str)
          return unless cop_config['DisallowedKeys'].include?(node.value.to_s)

          add_offense(node, message: format(MSG, key: node.value))
        end
      end
    end
  end
end
