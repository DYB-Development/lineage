module Lineage
  class Version < ActiveRecord::Base
    self.table_name = "lineage_versions"

    belongs_to :record, polymorphic: true
  end
end
