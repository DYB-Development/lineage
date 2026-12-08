require "public_code"
require "lineage/version"
require "lineage/engine"

module Lineage
  mattr_accessor :current_account, default: -> { nil }

  class Refused < StandardError; end
  class OutOfService < Refused; end
  class DraftOpen < Refused; end
  class NotAFullCopy < Refused; end
  class StaleDraft < Refused; end
  class MissingReferences < Refused; end
end
