module Lineage
  class Version < ActiveRecord::Base
    self.table_name = "lineage_versions"

    has_public_code

    def self.find_by_public_code!(code) = in_current_account.find_by!(public_code: code)

    def self.in_current_account = where(account: Lineage.current_account.call)

    belongs_to :record, polymorphic: true
    belongs_to :account, polymorphic: true, optional: true

    enum :status, { draft: "draft", live: "live", superseded: "superseded", retired: "retired", withdrawn: "withdrawn" }

    FIXED = %w[number record_type record_id started_from_number].freeze

    before_update { raise ActiveRecord::ReadOnlyRecord, "A version's number and record cannot change" if changed.intersect?(FIXED) }
    before_update { raise ActiveRecord::ReadOnlyRecord, "Version #{number} is #{status_in_database}, so its contents cannot change" if document_changed? && !draft_in_database? }

    def out_of_service? = retired? || withdrawn?

    def current_document = (shape...record.lineage_shape).reduce(document) { |upgraded, older| record.upgrade_document(upgraded, from: older) }

    private

    def draft_in_database? = status_in_database == "draft"
  end
end
