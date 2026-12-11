# frozen_string_literal: true

module RuboCop
  module Cop
    module RSpec
      # Checks for setup scattered across multiple hooks in an example group.
      #
      # Unify `before` and `after` hooks when possible.
      # However, `around` hooks are allowed to be defined multiple times,
      # as unifying them would typically make the code harder to read.
      # Hooks defined in class methods are also ignored.
      #
      # Autocorrection does not merge a hook into an earlier one when a `let!`
      # or `subject!` is defined between them, because they run as `before`
      # hooks and the merge would change the order in which the setup runs.
      #
      # @example
      #   # bad
      #   describe Foo do
      #     before { setup1 }
      #     before { setup2 }
      #   end
      #
      #   # good
      #   describe Foo do
      #     before do
      #       setup1
      #       setup2
      #     end
      #   end
      #
      #   # good
      #   describe Foo do
      #     around { |example| before1; example.call; after1 }
      #     around { |example| before2; example.call; after2 }
      #   end
      #
      #   # good
      #   describe Foo do
      #     before { setup1 }
      #     def self.setup
      #       before { setup2 }
      #     end
      #   end
      #
      class ScatteredSetup < Base
        include FinalEndLocation
        include RangeHelp
        include RepeatedItems
        extend AutoCorrector

        MSG = 'Do not define multiple `%<hook_name>s` hooks in the same ' \
              'example group (also defined on %<lines>s).'

        def on_block(node) # rubocop:disable InternalAffairs/NumblockHandler, InternalAffairs/ItblockHandler
          return unless example_group?(node)

          repeated_hooks(node).each do |occurrences|
            add_repeated_lines(occurrences).each do |occurrence, lines|
              message = format(MSG, hook_name: occurrence.method_name,
                                    lines: lines_msg(lines))
              add_offense(occurrence, message: message) do |corrector|
                autocorrect(corrector, occurrences.first, occurrence)
              end
            end
          end
        end

        private

        def repeated_hooks(node) # rubocop:disable Metrics/CyclomaticComplexity
          hooks = RuboCop::RSpec::ExampleGroup.new(node).hooks
            .reject(&:inside_class_method?)
            .select { |hook| hook.knowable_scope? && hook.name != :around }

          find_repeated_groups(
            hooks,
            key_proc: ->(hook) { [hook.name, hook.scope, hook.metadata] }
          ).map { |hook_group| hook_group.map(&:to_node) }
        end

        def lines_msg(numbers)
          if numbers.size == 1
            "line #{numbers.first}"
          else
            "lines #{numbers.join(', ')}"
          end
        end

        def autocorrect(corrector, first_occurrence, occurrence)
          return if first_occurrence == occurrence || !first_occurrence.body
          return if let_bang_between?(first_occurrence, occurrence)

          # Take heredocs into account
          body = occurrence.body&.source_range&.with(
            end_pos: final_end_location(occurrence).begin_pos
          )

          corrector.insert_after(first_occurrence.body,
                                 "\n#{body&.source}")
          corrector.remove(range_by_whole_lines(occurrence.source_range,
                                                include_final_newline: true))
        end

        def let_bang_between?(first_occurrence, occurrence)
          first_occurrence.right_siblings
            .take_while { |sibling| !sibling.equal?(occurrence) }
            .any? { |sibling| let_bang?(sibling) }
        end

        def let_bang?(node)
          (let?(node) || subject?(node)) &&
            %i[let! subject!].include?(node.method_name)
        end
      end
    end
  end
end
