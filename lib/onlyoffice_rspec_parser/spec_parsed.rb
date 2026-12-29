# frozen_string_literal: true

require 'parser/current'
require 'onlyoffice_file_helper'
require_relative 'spec_parsed/it_parsed'
module OnlyofficeRspecParser
  # Class for storing data of parsed spec
  class SpecParsed
    attr_reader :file

    def initialize(path)
      @file = path
      @parsed_data = Parser::CurrentRuby.parse(File.read(file))
    end

    # @return [Array<ItParsed>] list of it nodes in spec
    def it_nodes
      @it_nodes ||= search_node_for_it(@parsed_data)
    end

    # Search node for it
    # @param [Parser::AST:Node] node for find
    # @param [Boolean] after_expect whether a parent group checks each example
    # @return [Array<Object>] nodes
    def search_node_for_it(node, after_expect: false)
      children = node.children.grep(Parser::AST::Node)
      # A hook applies even to examples declared before it in the same group.
      after_expect ||= node.type == :begin && children.any? { |child| after_expect?(child) }
      children.flat_map do |child|
        if child.to_s.start_with?("(send nil :it\n")
          ItParsed.new(node, file, after_expect: after_expect)
        else
          search_node_for_it(child, after_expect: after_expect)
        end
      end
    end

    # @return [Nothing] find specs without expect
    def self.find_spec_without_expect(folder)
      files = OnlyofficeFileHelper::FileHelper.list_file_in_directory(folder)
      files.each do |file|
        next unless file.end_with?('_spec.rb')

        parsed_spec = SpecParsed.new(file)
        parsed_spec.it_nodes.each do |current_it|
          next if current_it.include_expect?

          OnlyofficeLoggerHelper.log("There is no expect in #{current_it}")
        end
      end
    end

    private

    def after_expect?(node)
      return false unless node.type == :block

      call = node.children.first
      return false unless call.type == :send && call.children.first(2) == [nil, :after]

      args = call.children.drop(2)
      return false unless args.empty? || (args.one? && example_scope?(args.first))

      ItParsed.expect_in_block?(node)
    end

    def example_scope?(argument)
      argument.type == :sym && %i[each example].include?(argument.children.first)
    end
  end
end
