# frozen_string_literal: true

RSpec.describe RuboCop::Cop::RSpec::Eq do
  it 'registers an offense when using `be ==`' do
    expect_offense(<<~RUBY)
      it { expect(foo).to be == true }
                          ^^^^^ Use `eq` instead of `be ==` to compare objects.
      it { expect(bar).not_to be == 1 }
                              ^^^^^ Use `eq` instead of `be ==` to compare objects.
    RUBY

    expect_correction(<<~RUBY)
      it { expect(foo).to eq true }
      it { expect(bar).not_to eq 1 }
    RUBY
  end

  it 'keeps the argument separate when there is no space after ==' do
    expect_offense(<<~RUBY)
      it { expect(foo).to be ==42 }
                          ^^^^^ Use `eq` instead of `be ==` to compare objects.
    RUBY

    expect_correction(<<~RUBY)
      it { expect(foo).to eq(42) }
    RUBY
  end

  it 'keeps a comparison continued on the next line in the matcher' do
    expect_offense(<<~RUBY)
      it { expect(foo).to be == # expected value
                          ^^^^^ Use `eq` instead of `be ==` to compare objects.
        42 }
    RUBY

    expect_correction(<<~RUBY)
      it { expect(foo).to eq( # expected value
        42) }
    RUBY
  end

  it 'keeps braced hashes as arguments rather than blocks' do
    expect_offense(<<~RUBY)
      it { expect(foo).to be == { a: 1 } }
                          ^^^^^ Use `eq` instead of `be ==` to compare objects.
      it { expect(bar).to be == {} }
                          ^^^^^ Use `eq` instead of `be ==` to compare objects.
    RUBY

    expect_correction(<<~RUBY)
      it { expect(foo).to eq({ a: 1 }) }
      it { expect(bar).to eq({}) }
    RUBY
  end

  it 'does not register an offense when using `eq`' do
    expect_no_offenses(<<~RUBY)
      it { expect(foo).to eq true }
    RUBY
  end
end
