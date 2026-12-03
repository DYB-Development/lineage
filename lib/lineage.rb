require "lineage/version"
require "lineage/engine"

module Lineage
  class OutOfService < StandardError; end
  class DraftOpen < StandardError; end
  class NotAFullCopy < StandardError; end
end
