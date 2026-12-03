class Guide < ApplicationRecord
  include Lineage::Versioned

  versioned drafts: :one, holds: :changes

  def version_document = { "title" => title }

  def write_back(document) = update!(title: document.fetch("title"))
end
