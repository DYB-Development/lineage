class Recipe < ApplicationRecord
  include Lineage::Versioned

  versioned stale_drafts: :allowed

  def version_document = { "title" => title }

  def write_back(changes) = update!(changes)
end
