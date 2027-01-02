# frozen_string_literal: true

module RuboCop
  module Cop
    module RSpec
      # Checks for consecutive `include` expectations on the same object.
      #
      # The `include` matcher accepts multiple arguments, so the expectations
      # can be combined into one. Negated expectations are ignored, and so are
      # expectations that cannot be combined, e.g. because of a count
      # constraint, a custom failure message, a repeated hash key, or an
      # object that advances on each call, such as `enumerator.next`.
      #
      # @safety
      #   The autocorrection is marked as unsafe, because the argument of
      #   `expect` is evaluated only once after the correction. Also, keyword
      #   arguments are merged into one hash, so the expectation fails when
      #   the object is an array that contains them as separate hashes.
      #
      # @example
      #   # bad
      #   expect(foo).to include('a')
      #   expect(foo).to include('b')
      #
      #   # good
      #   expect(foo).to include('a', 'b')
      #
      #   # good - another statement in between
      #   expect(foo).to include('a')
      #   foo.update
      #   expect(foo).to include('b')
      #
      #   # good - negated expectations
      #   expect(foo).not_to include('a')
      #   expect(foo).not_to include('b')
      #
      class ConsecutiveIncludeMatchers < Base
        extend AutoCorrector

        MSG = 'Combine consecutive `include` expectations on the same object.'

        # Each call is expected to return the next value, not the same object.
        ADVANCING_METHODS = %i[gets next pop readline shift].to_set.freeze

        # @!method include_expectation(node)
        def_node_matcher :include_expectation, <<~PATTERN
          (send
            $(send nil? :expect !{#contains_heredoc? #advances?}) :to
            (send nil? :include !#uncombinable?+))
        PATTERN

        def on_begin(node)
          node.children
            .chunk { |child| include_expectation(child) }
            .each { |_, expectations| check(expectations) }
        end
        alias on_kwbegin on_begin

        private

        def check(expectations)
          return if expectations.one?

          arguments = combined_arguments(expectations)
          return unless arguments

          range = expectations.first.source_range
            .join(expectations.last.source_range)

          add_offense(range) do |corrector|
            next if processed_source.contains_comment?(range)
            next if part_of_ignored_node?(expectations.first)

            autocorrect(corrector, expectations, arguments)
            expectations.each { |expectation| ignore_node(expectation) }
          end
        end

        def autocorrect(corrector, expectations, arguments)
          first, *others = expectations

          corrector.replace(
            first.first_argument,
            "include(#{arguments.map(&:source).join(', ')})"
          )
          corrector.remove(
            first.source_range.end.join(others.last.source_range)
          )
        end

        def combined_arguments(expectations)
          keywords, values = expectations
            .flat_map { |expectation| expectation.first_argument.arguments }
            .partition { |argument| argument.hash_type? && !argument.braces? }
          return unless mergeable?(keywords)

          values + keywords.flat_map(&:children)
        end

        # A repeated key would silently drop one of the expected values.
        def mergeable?(hashes)
          return true if hashes.size < 2

          keys = hashes.flat_map(&:children).map(&:key)
          keys.all?(&:basic_literal?) && keys.uniq.size == keys.size
        end

        def uncombinable?(node)
          node.type?(:block_pass, :forwarded_args) || splat?(node) ||
            contains_heredoc?(node) || command_call?(node)
        end

        # An empty splat raises an error, unless there are other arguments.
        def splat?(node)
          node.type?(:splat, :forwarded_restarg) ||
            (node.hash_type? && !node.children.all?(&:pair_type?))
        end

        def advances?(node)
          node.each_node(:call).any? do |call|
            ADVANCING_METHODS.include?(call.method_name)
          end
        end

        def contains_heredoc?(node)
          node.each_node(:any_str).any?(&:heredoc?)
        end

        # Without parentheses, e.g. `include(foo 'a')`, the following arguments
        # would be passed to the inner call, or result in a syntax error.
        def command_call?(node)
          node = node.send_node if node.any_block_type?

          node.type?(:call, :super, :yield) && node.arguments? &&
            !node.parenthesized? && !node.operator_method?
        end
      end
    end
  end
end
