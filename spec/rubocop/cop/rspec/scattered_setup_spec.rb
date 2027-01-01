# frozen_string_literal: true

RSpec.describe RuboCop::Cop::RSpec::ScatteredSetup do
  it 'flags multiple hooks in the same example group' do
    expect_offense(<<~RUBY)
      describe Foo do
        before { bar }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 3).
        before { baz }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 2).
      end
    RUBY

    expect_correction(<<~RUBY)
      describe Foo do
        before { bar
      baz  }
      end
    RUBY
  end

  it 'flags multiple hooks of the same scope with different symbols' do
    expect_offense(<<~RUBY)
      describe Foo do
        after { bar }
        ^^^^^^^^^^^^^ Do not define multiple `after` hooks in the same example group (also defined on lines 3, 4).
        after(:each) { baz }
        ^^^^^^^^^^^^^^^^^^^^ Do not define multiple `after` hooks in the same example group (also defined on lines 2, 4).
        after(:example) { baz }
        ^^^^^^^^^^^^^^^^^^^^^^^ Do not define multiple `after` hooks in the same example group (also defined on lines 2, 3).
      end
    RUBY

    expect_correction(<<~RUBY)
      describe Foo do
        after { bar
      baz#{' '}
      baz  }
      end
    RUBY
  end

  it 'flags multiple before(:all) hooks in the same example group' do
    expect_offense(<<~RUBY)
      describe Foo do
        before(:all) { bar }
        ^^^^^^^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 3).
        before(:all) { baz }
        ^^^^^^^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 2).
      end
    RUBY

    expect_correction(<<~RUBY)
      describe Foo do
        before(:all) { bar
      baz  }
      end
    RUBY
  end

  it 'ignores around hooks' do
    expect_no_offenses(<<~RUBY)
      describe Foo do
        around { bar }
        around { baz }
      end
    RUBY
  end

  it 'ignores different hooks' do
    expect_no_offenses(<<~RUBY)
      describe Foo do
        before { bar }
        after { baz }
        around { qux }
      end
    RUBY
  end

  it 'ignores different hook types' do
    expect_no_offenses(<<~RUBY)
      describe Foo do
        before { bar }
        before(:all) { baz }
        before(:suite) { baz }
      end
    RUBY
  end

  it 'ignores hooks in different example groups' do
    expect_no_offenses(<<~RUBY)
      describe Foo do
        before { bar }

        describe '.baz' do
          before { baz }
        end
      end
    RUBY
  end

  it 'ignores hooks in different shared contexts' do
    expect_no_offenses(<<~RUBY)
      describe Foo do
        shared_context 'one' do
          before { bar }
        end

        shared_context 'two' do
          before { baz }
        end
      end
    RUBY
  end

  it 'ignores similar method names inside of examples' do
    expect_no_offenses(<<~RUBY)
      describe Foo do
        before { bar }

        it 'uses an instance method called before' do
          expect(before { tricky }).to_not confuse_rubocop_rspec
        end
      end
    RUBY
  end

  it 'ignores hooks with different metadata' do
    expect_no_offenses(<<~RUBY)
      describe Foo do
        before(:example) { foo }
        before(:example, :special_case) { bar }
      end
    RUBY
  end

  it 'flags hooks with similar metadata' do
    expect_offense(<<~RUBY)
      describe Foo do
        before(:each, :special_case) { foo }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on lines 3, 4, 5).
        before(:example, :special_case) { bar }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on lines 2, 4, 5).
        before(:example, special_case: true) { bar }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on lines 2, 3, 5).
        before(special_case: true) { bar }
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on lines 2, 3, 4).
        before(:example, special_case: false) { bar }
      end
    RUBY

    expect_correction(<<~RUBY)
      describe Foo do
        before(:each, :special_case) { foo
      bar#{' '}
      bar#{' '}
      bar  }
        before(:example, special_case: false) { bar }
      end
    RUBY
  end

  it 'flags hooks when one of the hooks is an empty block' do
    expect_offense(<<~RUBY)
      describe Foo do
        before { do_something }
        ^^^^^^^^^^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 3).
        before { }
        ^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 2).
      end
    RUBY

    expect_correction(<<~RUBY)
      describe Foo do
        before { do_something
       }
      end
    RUBY
  end

  it 'flags hooks that contain heredoc arguments and autocorrects correctly' do
    expect_offense(<<~RUBY)
      describe Foo do
        before { foo }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 3).
        before do
        ^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 2).
          bar(<<~'TEXT')
            Hello World!
          TEXT
        end
      end
    RUBY

    expect_correction(<<~RUBY)
      describe Foo do
        before { foo
      bar(<<~'TEXT')
            Hello World!
          TEXT
         }
      end
    RUBY
  end

  it 'moves the body below a heredoc at the end of the first hook' do
    expect_offense(<<~RUBY)
      describe Foo do
        before do
        ^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 7).
          foo <<~TEXT
            Hello World!
          TEXT
        end
        before { bar }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 2).
      end
    RUBY

    expect_correction(<<~RUBY)
      describe Foo do
        before do
          foo <<~TEXT
            Hello World!
          TEXT
      bar#{' '}
        end
      end
    RUBY
  end

  it 'flags but does not autocorrect when a heredoc ends after ' \
     'the first hook' do
    expect_offense(<<~RUBY)
      describe Foo do
        before { foo(<<~TEXT) }
        ^^^^^^^^^^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 5).
          Hello World!
        TEXT
        before { bar }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 2).
      end
    RUBY

    expect_no_corrections
  end

  it 'flags but does not autocorrect hooks with a `let!` between them' do
    expect_offense(<<~RUBY)
      describe Foo do
        before { foo }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 4).
        let!(:bar) { create(:bar) }
        before { baz }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 2).
      end
    RUBY

    expect_no_corrections
  end

  it 'flags but does not autocorrect hooks with a `subject!` between them' do
    expect_offense(<<~RUBY)
      describe Foo do
        before { foo }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 4).
        subject!(:bar) { create(:bar) }
        before { baz }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 2).
      end
    RUBY

    expect_no_corrections
  end

  it 'flags but does not autocorrect hooks with an `include_context` ' \
     'between them' do
    expect_offense(<<~RUBY)
      describe Foo do
        before { foo }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 4).
        include_context 'with bar'
        before { baz }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 2).
      end
    RUBY

    expect_no_corrections
  end

  it 'flags but does not autocorrect hooks with an `include_examples` ' \
     'between them' do
    expect_offense(<<~RUBY)
      describe Foo do
        before { foo }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 6).
        include_examples 'bar' do
          let(:bar) { create(:bar) }
        end
        before { baz }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 2).
      end
    RUBY

    expect_no_corrections
  end

  it 'flags and autocorrects hooks with only a `let` or `it_behaves_like` ' \
     'between them' do
    expect_offense(<<~RUBY)
      describe Foo do
        before { foo }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 5).
        let(:bar) { create(:bar) }
        it_behaves_like 'a bar'
        before { baz }
        ^^^^^^^^^^^^^^ Do not define multiple `before` hooks in the same example group (also defined on line 2).
        let!(:qux) { create(:qux) }
      end
    RUBY

    expect_correction(<<~RUBY)
      describe Foo do
        before { foo
      baz  }
        let(:bar) { create(:bar) }
        it_behaves_like 'a bar'
        let!(:qux) { create(:qux) }
      end
    RUBY
  end

  it 'ignores blocks defined inside class methods' do
    expect_no_offenses(<<~RUBY)
      describe Foo do
        before { bar }
        def self.setup
          before { baz }
        end
        setup
      end
    RUBY
  end

  it 'ignores blocks defined in class << self' do
    expect_no_offenses(<<~RUBY)
      describe Foo do
        before { bar }
        class << self
          def setup
            before { baz }
          end
        end
      end
    RUBY
  end

  it 'ignores hooks of another DSL nested in a let' do
    expect_no_offenses(<<~RUBY)
      describe Foo do
        let(:app) do
          Class.new(Sinatra::Base) do
            before { bar }
            before { baz }
          end
        end
      end
    RUBY
  end
end
