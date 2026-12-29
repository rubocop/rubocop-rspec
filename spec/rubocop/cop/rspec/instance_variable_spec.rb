# frozen_string_literal: true

RSpec.describe RuboCop::Cop::RSpec::InstanceVariable do
  it 'flags an instance variable inside a describe' do
    expect_offense(<<~RUBY)
      describe MyClass do
        before { @foo = [] }
        it { expect(@foo).to be_empty }
                    ^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
      end
    RUBY
  end

  it 'ignores non-spec blocks' do
    expect_no_offenses(<<~RUBY)
      not_rspec do
        before { @foo = [] }
        it { expect(@foo).to be_empty }
      end
    RUBY
  end

  it 'flags an instance variable inside a shared example' do
    expect_offense(<<~RUBY)
      shared_examples 'shared example' do
        it { expect(@foo).to be_empty }
                    ^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
      end
    RUBY
  end

  it 'flags several instance variables inside a describe' do
    expect_offense(<<~RUBY)
      describe MyClass do
        before { @foo = [] }
        it { expect(@foo).to be_empty }
                    ^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
        it { expect(@bar).to be_empty }
                    ^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
      end
    RUBY
  end

  it 'ignores an instance variable without describe' do
    expect_no_offenses(<<~RUBY)
      @foo = []
      @foo.empty?
    RUBY
  end

  it 'ignores an instance variable inside a dynamic class' do
    expect_no_offenses(<<~RUBY)
      describe MyClass do
        let(:object) do
          Class.new(OtherClass) do
            def initialize(resource)
              @resource = resource
            end

            def serialize
              @resource.to_json
            end
          end
        end
      end
    RUBY
  end

  it 'ignores an instance variable inside a class_eval block' do
    expect_no_offenses(<<~RUBY)
      describe MyMailer do
        let(:mailer_class) { Class.new(ApplicationMailer) }

        before do
          mailer_class.class_eval do
            def welcome
              mail(from: @signature)
            end
          end
        end
      end
    RUBY
  end

  it 'ignores an instance variable inside a module_eval block' do
    expect_no_offenses(<<~RUBY)
      describe MyConcern do
        let(:concern) { Module.new }

        before do
          concern.module_eval do
            def call
              @context.fetch(:value)
            end
          end
        end
      end
    RUBY
  end

  it 'ignores an instance variable inside a `Module.new` block' do
    expect_no_offenses(<<~RUBY)
      describe "Webserver plugin" do
        let(:context) { Module.new { attr_reader @name } }
      end
    RUBY
  end

  it 'flags an instance variable inside a hook' do
    expect_offense(<<~RUBY)
      describe MyClass do
        before { @foo << 1 }
                 ^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
      end
    RUBY
  end

  it 'flags an instance variable inside `let` and `subject`' do
    expect_offense(<<~RUBY)
      describe MyClass do
        let(:name) { @user.name }
                     ^^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
        subject { @user }
                  ^^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
      end
    RUBY
  end

  it 'flags an instance variable inside an example with numbered ' \
     'parameters' do
    expect_offense(<<~RUBY)
      describe MyClass do
        it { expect(@foo).to eq(_1) }
                    ^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
      end
    RUBY
  end

  it 'flags instance variables in a method defined in an example group' do
    expect_offense(<<~RUBY)
      describe MyClass do
        def helper
          @user
          ^^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
        end
      end
    RUBY
  end

  it 'ignores instance variables in a class method defined in an example ' \
     'group' do
    expect_no_offenses(<<~RUBY)
      describe MyClass do
        def self.helper
          @user
        end
      end
    RUBY
  end

  it 'ignores instance variables in a singleton method defined in an ' \
     'example' do
    expect_no_offenses(<<~RUBY)
      describe MyClass do
        it do
          object = Object.new
          def object.name
            @name
          end
        end
      end
    RUBY
  end

  it 'flags instance variables in a method defined among other statements ' \
     'in an example group' do
    expect_offense(<<~RUBY)
      describe MyClass do
        let(:user) { create(:user) }

        def helper
          @user
          ^^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
        end
      end
    RUBY
  end

  it 'flags instance variables in a method defined in an included context' do
    expect_offense(<<~RUBY)
      describe MyClass do
        include_context 'with a user' do
          def current_user
            @user
            ^^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
          end
        end
      end
    RUBY
  end

  it 'ignores instance variables in a block that defines methods' do
    expect_no_offenses(<<~RUBY)
      describe MyController do
        controller do
          before_action { head :forbidden unless @resource }

          def index
            head :ok
          end
        end
      end
    RUBY
  end

  it 'ignores instance variables in a block of any DSL that defines methods' do
    expect_no_offenses(<<~RUBY)
      describe MyMailer do
        mailer do
          def welcome
            mail(from: @signature)
          end
        end
      end
    RUBY
  end

  it 'ignores instance variables in a class defined in an example group' do
    expect_no_offenses(<<~RUBY)
      describe MyClass do
        class Dummy
          def name
            @name
          end
        end
      end
    RUBY
  end

  it 'ignores instance variables in non-RSpec blocks in an example group' do
    expect_no_offenses(<<~RUBY)
      describe MyClass do
        %i[a b].each do |name|
          @names << name
        end
      end
    RUBY
  end

  it 'flags instance variables in an example inside a block that defines ' \
     'methods' do
    expect_offense(<<~RUBY)
      describe MyClass do
        [1, 2].each do
          def helper
            :ok
          end

          it { expect(@foo).to be_empty }
                      ^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
        end
      end
    RUBY
  end

  it 'flags an instance variable that receives a block that defines methods' do
    expect_offense(<<~RUBY)
      describe MyClass do
        before do
          @controller.instance_eval do
          ^^^^^^^^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
            def index
              super
            end
          end
        end
      end
    RUBY
  end

  it 'flags instance variables in a block inside an example' do
    expect_offense(<<~RUBY)
      describe User do
        it do
          expect { @user.destroy }.to change(User, :count).by(-1)
                   ^^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
        end
      end
    RUBY
  end

  it 'ignores an instance variable in the body of a dynamic class' do
    expect_no_offenses(<<~RUBY)
      describe MyClass do
        let(:klass) { Class.new(Base) { self.table_name = @table } }
      end
    RUBY
  end

  it 'ignores an instance variable in the body of a dynamic class with ' \
     'numbered parameters' do
    expect_no_offenses(<<~RUBY)
      describe MyClass do
        let(:klass) { Class.new(Base) { _1.table_name = @table } }
      end
    RUBY
  end

  it 'ignores an instance variable in the body of a dynamic class with ' \
     'an `it` parameter', :ruby34 do
    expect_no_offenses(<<~RUBY)
      describe MyClass do
        let(:klass) { Class.new(Base) { it.table_name = @table } }
      end
    RUBY
  end

  # Regression test for nevir/rubocop-rspec#115
  it 'ignores instance variables outside of specs' do
    expect_no_offenses(<<~RUBY, 'lib/source_code.rb')
      feature do
        @foo = bar

        @foo
      end
    RUBY
  end

  context 'when used in a custom matcher' do
    it 'ignores instance variables inside `matcher`' do
      expect_no_offenses(<<~RUBY)
        describe MyClass do
          matcher :have_color do
            match do |object|
              @matcher = have_attributes(color: anything)
              @matcher.matches?(object)
            end

            failure_message do
              @matcher.failure_message
            end
          end
        end
      RUBY
    end

    it 'flags instance variables outside `matcher`' do
      expect_offense(<<~RUBY)
        describe MyClass do
          matcher :have_color do
            match do |object|
              @matcher = have_attributes(color: anything)
              @matcher.matches?(object)
            end
          end

          it { expect(color: 1).to @matcher }
                                   ^^^^^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
        end
      RUBY
    end

    it 'ignores instance variables inside `RSpec::Matchers.define`' do
      expect_no_offenses(<<~RUBY)
        describe MyClass do
          RSpec::Matchers.define :be_bigger_than do |first|
            match do |actual|
              (actual > first) && (actual < @second)
            end

            chain :and_smaller_than do |second|
              @second = second
            end
          end
        end
      RUBY
    end
  end

  context 'when configured with AssignmentOnly' do
    let(:cop_config) do
      { 'AssignmentOnly' => true }
    end

    it 'flags an instance variable when it is also assigned' do
      expect_offense(<<~RUBY)
        describe MyClass do
          before { @foo = [] }
          it { expect(@foo).to be_empty }
                      ^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
        end
      RUBY
    end

    it 'ignores an instance variable when it is not assigned' do
      expect_no_offenses(<<~RUBY)
        describe MyClass do
          it { expect(@foo).to be_empty }
        end
      RUBY
    end

    it 'flags an instance variable when it is also assigned ' \
       'in a sibling example group' do
      expect_offense(<<~RUBY)
        describe MyClass do
          context 'foo' do
            before { @foo = [] }
          end

          it { expect(@foo).to be_empty }
                      ^^^^ Avoid instance variables - use let, a method call, or a local variable (if possible).
        end
      RUBY
    end
  end
end
