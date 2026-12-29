# frozen_string_literal: true

module OnlyofficeRspecParser
  # Class for storing data of `it`
  class ItParsed
    def initialize(node, file, after_expect: false)
      @node = node
      @file = file
      @after_expect = after_expect
    end

    # @return [String] it node to string
    def to_s
      "#{@file}:#{@node.loc.expression.to_s.split(':')[1]}"
    end

    # @return [Boolean] whether the example or an applicable after hook has an expectation
    def include_expect?
      @after_expect || self.class.expect_in_block?(@node)
    end

    # @return [Boolean] whether a block contains an expectation
    def self.expect_in_block?(node)
      node.children.last.to_s.match?(/:expect\)?\n/)
    end
  end
end
