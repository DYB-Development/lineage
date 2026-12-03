module Lineage
  module Versioned
    extend ActiveSupport::Concern

    included do
      has_many :versions, -> { order(:id) }, class_name: "Lineage::Version", as: :record, dependent: :destroy
    end

    def save_version(started_from: nil)
      versions.create!(number: versions.maximum(:number).to_i + 1, started_from_number: started_from&.number, document: version_document)
    end

    def publish(version) = version.live!
  end
end
