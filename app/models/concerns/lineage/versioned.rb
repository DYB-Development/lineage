module Lineage
  module Versioned
    extend ActiveSupport::Concern

    included do
      has_many :versions, -> { order(:id) }, class_name: "Lineage::Version", as: :record, dependent: :destroy
    end

    def save_version = versions.create!
  end
end
