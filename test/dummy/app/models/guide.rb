class Guide < ApplicationRecord
  include Lineage::Versioned

  versioned drafts: :one

  def version_document = { "title" => title }
end
