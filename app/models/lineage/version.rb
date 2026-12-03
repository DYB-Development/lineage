module Lineage
  class Version < ActiveRecord::Base
    self.table_name = "lineage_versions"

    belongs_to :record, polymorphic: true

    enum :status, { draft: "draft", live: "live", superseded: "superseded", retired: "retired", withdrawn: "withdrawn" }

    def out_of_service? = retired? || withdrawn?
  end
end
