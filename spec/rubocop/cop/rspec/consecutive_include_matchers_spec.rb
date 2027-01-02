# frozen_string_literal: true

RSpec.describe RuboCop::Cop::RSpec::ConsecutiveIncludeMatchers do
  it 'registers an offense for consecutive `include` expectations' do
    expect_offense(<<~RUBY)
      it do
        expect(foo).to include('a')
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ Combine consecutive `include` expectations on the same object.
        expect(foo).to include('b')
        expect(foo).to include('c')
      end
    RUBY

    expect_correction(<<~RUBY)
      it do
        expect(foo).to include('a', 'b', 'c')
      end
    RUBY
  end

  it 'registers an offense when the expectations are on the same line' do
    expect_offense(<<~RUBY)
      it { expect(foo).to include('a'); expect(foo).to include('b') }
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Combine consecutive `include` expectations on the same object.
    RUBY

    expect_correction(<<~RUBY)
      it { expect(foo).to include('a', 'b') }
    RUBY
  end

  it 'registers an offense when only blank lines are in between' do
    expect_offense(<<~RUBY)
      it do
        expect(foo).to include('a')
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ Combine consecutive `include` expectations on the same object.

        expect(foo).to include('b')
        bar
      end
    RUBY

    expect_correction(<<~RUBY)
      it do
        expect(foo).to include('a', 'b')
        bar
      end
    RUBY
  end

  it 'registers an offense for each group of expectations' do
    expect_offense(<<~RUBY)
      it do
        expect(foo).to include('a')
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ Combine consecutive `include` expectations on the same object.
        expect(foo).to include('b')
        expect(bar).to include('a')
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ Combine consecutive `include` expectations on the same object.
        expect(bar).to include('b')
      end
    RUBY

    expect_correction(<<~RUBY)
      it do
        expect(foo).to include('a', 'b')
        expect(bar).to include('a', 'b')
      end
    RUBY
  end

  it 'registers an offense when `include` has multiple arguments' do
    expect_offense(<<~RUBY)
      it do
        expect(foo).to include('a', /b/)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Combine consecutive `include` expectations on the same object.
        expect(foo).to include(bar(1), baz[2], 3 + 4)
      end
    RUBY

    expect_correction(<<~RUBY)
      it do
        expect(foo).to include('a', /b/, bar(1), baz[2], 3 + 4)
      end
    RUBY
  end

  it 'registers an offense inside `begin`' do
    expect_offense(<<~RUBY)
      begin
        expect(foo).to include('a')
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ Combine consecutive `include` expectations on the same object.
        expect(foo).to include('b')
      end
    RUBY

    expect_correction(<<~RUBY)
      begin
        expect(foo).to include('a', 'b')
      end
    RUBY
  end

  it 'corrects nested expectations one level at a time' do
    expect_offense(<<~RUBY)
      it do
        expect(foo).to include(satisfy { |bar|
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Combine consecutive `include` expectations on the same object.
          expect(bar).to include('a')
          ^^^^^^^^^^^^^^^^^^^^^^^^^^^ Combine consecutive `include` expectations on the same object.
          expect(bar).to include('b')
        })
        expect(foo).to include('c')
      end
    RUBY

    expect_correction(<<~RUBY, loop: false)
      it do
        expect(foo).to include(satisfy { |bar|
          expect(bar).to include('a')
          expect(bar).to include('b')
        }, 'c')
      end
    RUBY
  end

  it 'registers an offense when parentheses differ' do
    expect_offense(<<~RUBY)
      it do
        expect(foo).to(include 'a')
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ Combine consecutive `include` expectations on the same object.
        expect(foo).to include 'b'
      end
    RUBY

    expect_correction(<<~RUBY)
      it do
        expect(foo).to(include('a', 'b'))
      end
    RUBY
  end

  it 'registers an offense when the hash keys are different' do
    expect_offense(<<~RUBY)
      it do
        expect(foo).to include(a: 1)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Combine consecutive `include` expectations on the same object.
        expect(foo).to include('a' => 2, b: 3)
      end
    RUBY

    expect_correction(<<~RUBY)
      it do
        expect(foo).to include(a: 1, 'a' => 2, b: 3)
      end
    RUBY
  end

  it 'moves keyword arguments after the other arguments' do
    expect_offense(<<~RUBY)
      it do
        expect(foo).to include(bar => 1)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Combine consecutive `include` expectations on the same object.
        expect(foo).to include(:b)
      end
    RUBY

    expect_correction(<<~RUBY)
      it do
        expect(foo).to include(:b, bar => 1)
      end
    RUBY
  end

  it 'keeps hashes with braces as separate arguments' do
    expect_offense(<<~RUBY)
      it do
        expect(foo).to include({ a: 1 })
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ Combine consecutive `include` expectations on the same object.
        expect(foo).to include({ a: 2 })
      end
    RUBY

    expect_correction(<<~RUBY)
      it do
        expect(foo).to include({ a: 1 }, { a: 2 })
      end
    RUBY
  end

  it 'registers an offense without correction when there are comments' do
    expect_offense(<<~RUBY)
      it do
        expect(foo).to include('a')
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^ Combine consecutive `include` expectations on the same object.
        # comment
        expect(foo).to include('b')
      end
    RUBY

    expect_no_corrections
  end

  it 'registers no offense for a single `include` expectation' do
    expect_no_offenses(<<~RUBY)
      it do
        expect(foo).to include('a', 'b')
        expect(foo).to eq(bar)
      end
    RUBY
  end

  it 'registers no offense for chained `include` matchers' do
    expect_no_offenses(<<~RUBY)
      it do
        expect(foo).to include('a').and include('b')
        expect(foo).to include('c')
      end
    RUBY
  end

  it 'registers no offense when the objects are different' do
    expect_no_offenses(<<~RUBY)
      it do
        expect(foo).to include('a')
        expect(bar).to include('b')
      end
    RUBY
  end

  it 'registers no offense for negated expectations' do
    expect_no_offenses(<<~RUBY)
      it do
        expect(foo).not_to include('a')
        expect(foo).not_to include('b')
        expect(foo).to_not include('c')
        expect(foo).to_not include('d')
        expect(foo).to include('e')
      end
    RUBY
  end

  it 'registers no offense when there is another statement in between' do
    expect_no_offenses(<<~RUBY)
      it do
        expect(foo).to include('a')
        foo.update
        expect(foo).to include('b')
      end
    RUBY
  end

  it 'registers no offense for count constraints' do
    expect_no_offenses(<<~RUBY)
      it do
        expect(foo).to include('a').twice
        expect(foo).to include('b').once
        expect(foo).to include('c')
      end
    RUBY
  end

  it 'registers no offense for custom failure messages' do
    expect_no_offenses(<<~RUBY)
      it do
        expect(foo).to include('a'), 'no a'
        expect(foo).to include('b'), 'no b'
        expect(foo).to include('c')
      end
    RUBY
  end

  it 'registers no offense when a hash key is repeated' do
    expect_no_offenses(<<~RUBY)
      it do
        expect(foo).to include(a: 1)
        expect(foo).to include(:a => 2)
      end
    RUBY
  end

  it 'registers no offense when hash keys may be equal at runtime' do
    expect_no_offenses(<<~RUBY)
      it do
        expect(foo).to include(a => 1)
        expect(foo).to include(b => 2)
      end
    RUBY
  end

  it 'registers no offense when the object advances on each call' do
    expect_no_offenses(<<~RUBY)
      it do
        expect(foo.next).to include('a')
        expect(foo.next).to include('b')
        expect(foo.next(bar).to_h).to include({ a: 1 })
        expect(foo.next(bar).to_h).to include({ a: 2 })
        expect(foo&.shift).to include('a')
        expect(foo&.shift).to include('b')
        expect(foo.pop).to include('a')
        expect(foo.pop).to include('b')
        expect(gets).to include('a')
        expect(gets).to include('b')
        expect(foo.readline).to include('a')
        expect(foo.readline).to include('b')
      end
    RUBY
  end

  it 'registers no offense when the object contains a heredoc' do
    expect_no_offenses(<<~RUBY)
      it do
        expect(foo(<<~TEXT)).to include('a')
          foo
        TEXT
        expect(foo(<<~TEXT)).to include('b')
          foo
        TEXT
      end
    RUBY
  end

  it 'registers no offense when an argument contains a heredoc' do
    expect_no_offenses(<<~RUBY)
      it do
        expect(foo).to include('a')
        expect(foo).to include(<<~TEXT.chomp)
          b
        TEXT
      end
    RUBY
  end

  it 'registers no offense for splat and block arguments' do
    expect_no_offenses(<<~RUBY)
      it do
        expect(foo).to include('a')
        expect(foo).to include(*bar)
        expect(foo).to include('b')
        expect(foo).to include(**bar)
        expect(foo).to include('c')
        expect(foo).to include(&bar)
        expect(foo).to include('d')
      end
    RUBY
  end

  it 'registers no offense for forwarded arguments' do
    expect_no_offenses(<<~RUBY)
      def expect_foo(...)
        expect(foo).to include('a')
        expect(foo).to include(...)
      end
    RUBY
  end

  it 'registers no offense for forwarded splat arguments', :ruby32 do
    expect_no_offenses(<<~RUBY)
      def expect_foo(*, **)
        expect(foo).to include('a')
        expect(foo).to include(*)
        expect(foo).to include('b')
        expect(foo).to include(**)
      end
    RUBY
  end

  it 'registers no offense for method calls without parentheses' do
    expect_no_offenses(<<~RUBY)
      def expect_foo
        expect(foo).to include('a')
        expect(foo).to include(a_hash_including 'a' => 1)
        expect(foo).to include('b')
        expect(foo).to include(satisfy ('b') { |bar| bar })
        expect(foo).to include('c')
        expect(foo).to include(yield 'd')
        expect(foo).to include('d')
        expect(foo).to include(super 'e')
      end
    RUBY
  end
end
