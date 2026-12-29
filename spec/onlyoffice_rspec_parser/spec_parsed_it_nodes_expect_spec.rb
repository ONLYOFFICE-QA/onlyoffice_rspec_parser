# frozen_string_literal: true

require 'spec_helper'
require 'tempfile'

RSpec.describe OnlyofficeRspecParser::SpecParsed,
               '#it_nodes' do
  it 'ItParsed#include_expect? correctly false for empty it' do
    file = "#{examples_path}/rspec_parsed/single_it_spec.rb"
    expect(described_class.new(file).it_nodes.first).not_to be_include_expect
  end

  it 'ItParsed#include_expect? correctly false for it without expect' do
    file = "#{examples_path}/rspec_parsed/double_it_spec.rb"
    expect(described_class.new(file).it_nodes.first).not_to be_include_expect
  end

  it 'ItParsed#include_expect? correctly true for it with expect' do
    file = "#{examples_path}/rspec_parsed/double_it_spec.rb"
    expect(described_class.new(file).it_nodes.last).to be_include_expect
  end

  it 'ItParsed#include_expect? correctly true for expect with block' do
    file = "#{examples_path}/rspec_parsed/expect_types_spec.rb"
    expect(described_class.new(file).it_nodes.last).to be_include_expect
  end

  it 'ItParsed#include_expect? correctly true for expect in after each' do
    file = "#{examples_path}/rspec_parsed/expect_after_it_spec.rb"
    expect(described_class.new(file).it_nodes.last).to be_include_expect
  end

  context 'with after hooks' do
    def expectations_in(source)
      Tempfile.create(['example', '.rb']) do |file|
        file.write(source)
        file.flush
        described_class.new(file.path).it_nodes.map(&:include_expect?)
      end
    end

    let(:parent_hook) do
      <<~RUBY
        describe 'parent' do
          after(:each) { expect { cleanup }.not_to raise_error }
          it('first') { work }
          context('nested') { it('second') { work } }
        end
      RUBY
    end

    let(:nested_hook) do
      <<~RUBY
        describe 'parent' do
          it('parent') { work }
          context 'child' do
            after(:example) { expect(result).to be_valid }
            it('child') { work }
          end
          context('sibling') { it('sibling') { work } }
        end
      RUBY
    end

    let(:unrelated_hooks) do
      <<~RUBY
        describe 'parent' do
          after(:each) { cleanup }
          after(:all) { expect(result).to be_valid }
          after(:each, :tagged) { expect(result).to be_valid }
          helper.after { expect(result).to be_valid }
          it('first') { work }
        end
      RUBY
    end

    it 'applies an after(:each) expectation to the group and its descendants' do
      expect(expectations_in(parent_hook)).to eq([true, true])
    end

    it 'keeps a nested after(:example) expectation local to that group' do
      expect(expectations_in(nested_hook)).to eq([false, true, false])
    end

    it 'does not count unrelated or conditional hooks for every example' do
      expect(expectations_in(unrelated_hooks)).to eq([false])
    end
  end
end
