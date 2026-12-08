module Lineage
  module Versioned
    extend ActiveSupport::Concern

    included do
      has_many :versions, -> { in_current_account.order(:id) }, class_name: "Lineage::Version", as: :record, dependent: :destroy
      class_attribute :lineage_drafts, default: :many
      class_attribute :lineage_holds, default: :full_copy
      class_attribute :lineage_shape, default: 1
      class_attribute :lineage_stale_drafts, default: :refused
      class_attribute :lineage_accounts, default: true
    end

    class_methods do
      def versioned(drafts: :many, holds: :full_copy, shape: 1, stale_drafts: :refused, accounts: true)
        self.lineage_drafts = drafts
        self.lineage_holds = holds
        self.lineage_shape = shape
        self.lineage_stale_drafts = stale_drafts
        self.lineage_accounts = accounts
        has_many :versions, -> { order(:id) }, class_name: "Lineage::Version", as: :record, dependent: :destroy unless accounts
      end
    end

    def save_version(started_from: nil) = new_draft(version_document, started_from)

    def draft_from(version)
      raise Lineage::NotAFullCopy, "Version #{version.number} holds only changes, so it cannot be loaded back as a draft" unless lineage_holds == :full_copy

      new_draft(version.current_document, live_version)
    end

    def missing_references(version)
      version_references(version.current_document).flat_map do |model, ids|
        (ids.uniq - model.where(id: ids).pluck(:id)).map { |id| "#{model.model_name.human} #{id}" }
      end
    end

    def version_references(_document) = {}

    def open_draft = versions.find_by(status: :draft)

    def live_version = versions.find_by(status: :live)

    def publish(version)
      return if version.live?

      raise Lineage::OutOfService, "Version #{version.number} is #{version.status}, so it cannot be published" if version.out_of_service?
      refuse_stale(version)
      refuse_missing(version)

      transaction do
        changes = differences(version.current_document)
        write_back(changes) if changes.any?
        live_version&.superseded!
        version.live!
      end
    end

    private

    def differences(document)
      current = version_document
      document.reject { |key, value| current[key] == value }
    end

    def refuse_missing(version)
      missing = missing_references(version)
      return if missing.empty?

      raise Lineage::MissingReferences, "Version #{version.number} points at #{missing.to_sentence}, which no longer #{missing.one? ? "exists" : "exist"}, so remove #{missing.one? ? "it" : "them"} from the draft first"
    end

    def refuse_stale(version)
      live = live_version
      return if lineage_stale_drafts == :allowed || live.nil? || live == version || version.started_from_number == live.number

      started_from = version.started_from_number ? "version #{version.started_from_number}" : "no version"
      raise Lineage::StaleDraft, "Version #{version.number} started from #{started_from}, but version #{live.number} is live, so load version #{live.number} into a new draft first"
    end

    def new_draft(document, started_from)
      raise Lineage::DraftOpen, "Version #{open_draft.number} is still a draft, so publish or remove it first" if lineage_drafts == :one && open_draft

      versions.create!(account: (Lineage.current_account.call if lineage_accounts), number: Lineage::Version.where(record: self).maximum(:number).to_i + 1, started_from_number: started_from&.number, document: document, shape: lineage_shape)
    end
  end
end
