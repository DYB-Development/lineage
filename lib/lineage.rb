require "public_code"
require "lineage/version"
require "lineage/engine"

module Lineage
  mattr_accessor :current_account, default: -> { nil }

  class OutOfService < StandardError; end
  class DraftOpen < StandardError; end
  class NotAFullCopy < StandardError; end
  class StaleDraft < StandardError; end
  class MissingReferences < StandardError; end
end
