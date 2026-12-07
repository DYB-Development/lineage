class Leaflet < ApplicationRecord
  include Lineage::Versioned

  versioned accounts: false

  def version_document = { "title" => title }
end
