module Lineage
  module Versioned
    extend ActiveSupport::Concern

    included do
      has_many :versions, -> { order(:id) }, class_name: "Lineage::Version", as: :record, dependent: :destroy
      class_attribute :lineage_drafts, default: :many
    end

    class_methods do
      def versioned(drafts: :many) = self.lineage_drafts = drafts
    end

    def save_version(started_from: nil) = new_draft(version_document, started_from)

    def draft_from(version) = new_draft(version.document, version)

    def open_draft = versions.find_by(status: :draft)

    def live_version = versions.find_by(status: :live)

    def publish(version)
      raise Lineage::OutOfService, "Version #{version.number} is #{version.status}, so it cannot be published" if version.out_of_service?

      transaction do
        write_back(version.document)
        live_version&.superseded!
        version.live!
      end
    end

    private

    def new_draft(document, started_from)
      raise Lineage::DraftOpen, "Version #{open_draft.number} is still a draft, so publish or remove it first" if lineage_drafts == :one && open_draft

      versions.create!(number: versions.maximum(:number).to_i + 1, started_from_number: started_from&.number, document: document)
    end
  end
end
