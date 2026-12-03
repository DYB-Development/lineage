module Lineage
  module Versioned
    extend ActiveSupport::Concern

    included do
      has_many :versions, -> { order(:id) }, class_name: "Lineage::Version", as: :record, dependent: :destroy
    end

    def save_version = versions.create!(number: versions.maximum(:number).to_i + 1)
  end
end
