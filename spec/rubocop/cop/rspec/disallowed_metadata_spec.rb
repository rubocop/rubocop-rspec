# frozen_string_literal: true

RSpec.describe RuboCop::Cop::RSpec::DisallowedMetadata do
  it 'allows all metadata by default' do
    expect_no_offenses(<<~RUBY)
      it 'runs', :debug, headless: false
    RUBY
  end

  context 'with disallowed keys' do
    let(:cop_config) { { 'DisallowedKeys' => %w[debug headless] } }

    it 'flags each disallowed key regardless of its value' do
      expect_offense(<<~RUBY)
        RSpec.describe Widget, headless: true do
                               ^^^^^^^^ Do not use `headless` metadata.
          it 'works', :debug, :slow, headless: false do; end
                      ^^^^^^ Do not use `debug` metadata.
                                     ^^^^^^^^ Do not use `headless` metadata.
        end
        ::RSpec.shared_context 'tracing', 'debug' => level do; end
                                          ^^^^^^^ Do not use `debug` metadata.
      RUBY
    end

    it 'checks examples without a block and with a block argument' do
      expect_offense(<<~RUBY)
        xit 'works', :debug
                     ^^^^^^ Do not use `debug` metadata.
        fit 'works', :debug, &implementation
                     ^^^^^^ Do not use `debug` metadata.
      RUBY
    end

    it 'ignores descriptions, dynamic keys, and nested hash values' do
      expect_no_offenses(<<~RUBY)
        describe :debug do; end
        describe Widget, :debug, 'with a description' do; end
        it 'works', :slow, key => :debug, data: { debug: true }, **options
        it 'works'
      RUBY
    end

    it 'ignores hook filters, include arguments, and other receivers' do
      expect_no_offenses(<<~RUBY)
        RSpec.configure do |config|
          config.before(:each, headless: false) { open_browser }
        end
        before(:each, :debug) { enable_logging }
        include_examples 'with tracing', :debug
        helper.describe 'works', :debug
      RUBY
    end

    it 'ignores calls inside examples and method definitions' do
      expect_no_offenses(<<~RUBY)
        it 'renders the example' do
          example 'preview', :debug
        end

        it 'renders the numbered argument' do
          render(_1)
          example 'preview', :debug
        end

        def preview
          example 'preview', :debug
        end
      RUBY
    end

    context 'with a custom example alias' do
      let(:other_cops) do
        super().tap do |config|
          config['RSpec']['Language']['Examples']['Regular'] << 'my_example'
        end
      end

      it 'checks configured example aliases' do
        expect_offense(<<~RUBY)
          my_example 'works', :headless
                              ^^^^^^^^^ Do not use `headless` metadata.
        RUBY
      end
    end
  end
end
