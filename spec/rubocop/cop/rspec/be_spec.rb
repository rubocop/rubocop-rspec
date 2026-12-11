# frozen_string_literal: true

RSpec.describe RuboCop::Cop::RSpec::Be do
  it 'registers an offense for `be` without an argument' do
    expect_offense(<<~RUBY)
      it { expect(foo).to be }
                          ^^ Don't use `be` without an argument.
    RUBY
  end

  it 'registers an offense for not_to be' do
    expect_offense(<<~RUBY)
      it { expect(foo).not_to be }
                              ^^ Don't use `be` without an argument.
      it { expect(foo).to_not be }
                              ^^ Don't use `be` without an argument.
    RUBY
  end

  it 'allows `be` with an argument' do
    expect_no_offenses(<<~RUBY)
      it { expect(foo).to be(1) }
      it { expect(foo).not_to be(0) }
    RUBY
  end

  it 'registers an offense when the be matcher ignores a block' do
    expect_offense(<<~RUBY)
      expect(values).to all be(&:positive?)
                            ^^ `be` ignores this block. Use `satisfy` instead.
      expect(value).not_to be { |item| item.ready? }
                           ^^ `be` ignores this block. Use `satisfy` instead.
    RUBY
  end

  it 'finds an ignored block in a compound matcher' do
    expect_offense(<<~RUBY)
      expect(value).to be_a(Integer).and(be(&:positive?))
                                         ^^ `be` ignores this block. Use `satisfy` instead.
    RUBY
  end

  it 'leaves blocks on other matchers and inside matcher bodies alone' do
    expect_no_offenses(<<~RUBY)
      expect(values).to all satisfy(&:positive?)
      expect(value).to satisfy { helper.be(&:positive?) }
      expect(value).to satisfy { be(&:positive?) }
      expect(value).to matcher.be(&:positive?)
      expect(value).to all be(42)
    RUBY
  end

  it 'allows specific `be_` matchers' do
    expect_no_offenses(<<~RUBY)
      it { expect(foo).to be_truthy }
      it { expect(foo).not_to be_falsy }
    RUBY
  end
end
