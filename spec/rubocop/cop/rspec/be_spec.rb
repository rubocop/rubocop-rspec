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
      it { expect([42]).to all be(42) }
    RUBY
  end

  it 'registers an offense when the `be` matcher ignores a block' do
    expect_offense(<<~RUBY)
      expect(value).to be(&:positive?)
                       ^^ `be` ignores this block. Use `satisfy` instead.
      expect(value).not_to be { |item| item.positive? }
                           ^^ `be` ignores this block. Use `satisfy` instead.
    RUBY
  end

  it 'reports an ignored block on an identity check' do
    expect_offense(<<~RUBY)
      expect(value).to be(1) { |item| item.positive? }
                       ^^ `be` ignores this block. Use `satisfy` instead.
      expect(value).not_to be(1, &:positive?)
                           ^^ `be` ignores this block. Use `satisfy` instead.
      expect(value).to be(1, 2, &:positive?)
                       ^^ `be` ignores this block. Use `satisfy` instead.
      expect(value).to be(1, 2) { false }
                       ^^ `be` ignores this block. Use `satisfy` instead.
    RUBY
  end

  it 'finds ignored blocks in include arguments' do
    expect_offense(<<~RUBY)
      expect([-1]).to include(be(&:positive?))
                              ^^ `be` ignores this block. Use `satisfy` instead.
      expect(values).to include(1, be { |item| item.positive? })
                                   ^^ `be` ignores this block. Use `satisfy` instead.
    RUBY
  end

  it 'finds ignored blocks in matcher arguments' do
    expect_offense(<<~RUBY)
      expect(values).to contain_exactly(1, be(&:positive?))
                                           ^^ `be` ignores this block. Use `satisfy` instead.
      expect(value).to have_attributes(count: be { |n| n.positive? })
                                              ^^ `be` ignores this block. Use `satisfy` instead.
      expect(values).to match([be(&:positive?)])
                               ^^ `be` ignores this block. Use `satisfy` instead.
      expect(api).to receive(:store).with(be(&:positive?))
                                          ^^ `be` ignores this block. Use `satisfy` instead.
    RUBY
  end

  it 'only checks ignored blocks on the matcher side of an expectation' do
    expect_no_offenses(<<~RUBY)
      expect(values).to include(be(1), satisfy(&:positive?))
      expect(be(&:positive?).matches?(value)).to be_truthy
      expect(values).to contain_exactly(self.be(&:positive?))
      expect(values).to match([be])
      be(&:positive?)
    RUBY
  end

  it 'finds ignored blocks inside `all`' do
    expect_offense(<<~RUBY)
      expect(values).to all be(&:positive?)
                            ^^ `be` ignores this block. Use `satisfy` instead.
      expect(values).to all(be { |value| value.positive? })
                            ^^ `be` ignores this block. Use `satisfy` instead.
    RUBY
  end

  it 'finds ignored blocks in compound expectations' do
    expect_offense(<<~RUBY)
      expect(value).to be(&:positive?).and(
                       ^^ `be` ignores this block. Use `satisfy` instead.
        be { |item| item.positive? }
        ^^ `be` ignores this block. Use `satisfy` instead.
      )
      expect(value).to be_a(Integer).or(be(&:positive?))
                                        ^^ `be` ignores this block. Use `satisfy` instead.
      expect(values).to all(be(&:positive?)) & be_a(Array)
                            ^^ `be` ignores this block. Use `satisfy` instead.
      expect(value).to be { |item| item.positive? } | be_a(Integer)
                       ^^ `be` ignores this block. Use `satisfy` instead.
    RUBY
  end

  it 'leaves blocks on other matchers and inside matcher bodies alone' do
    expect_no_offenses(<<~RUBY)
      expect(values).to all satisfy(&:positive?)
      expect(values).to all(satisfy do |value|
        be(&:positive?).matches?(value)
      end)
    RUBY
  end

  it 'allows `be` with an explicit receiver' do
    expect_no_offenses(<<~RUBY)
      it { expect(-1).to self.be(&:positive?) }
    RUBY
  end

  it 'allows specific `be_` matchers' do
    expect_no_offenses(<<~RUBY)
      it { expect(foo).to be_truthy }
      it { expect(foo).not_to be_falsy }
    RUBY
  end
end
