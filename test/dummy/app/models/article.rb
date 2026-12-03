class Article < ApplicationRecord
  include Lineage::Versioned

  versioned shape: 2

  validates :title, presence: true, on: :write_back

  def version_document = { "title" => title, "author_id" => author_id }.compact

  def version_references(document) = { Author => [ document["author_id"] ].compact }

  def upgrade_document(document, from:)
    from == 1 ? document.except("headline").merge("title" => document["headline"]) : document
  end

  def write_back(document)
    self.title = document.fetch("title")
    save!(context: :write_back)
  end
end
