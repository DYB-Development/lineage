class Article < ApplicationRecord
  include Lineage::Versioned

  versioned shape: 2

  validates :title, presence: true, on: :write_back

  def version_document = { "title" => title, "author_id" => author_id }.compact

  def version_references(document) = { Author => [ document["author_id"] ].compact }

  def upgrade_document(document, from:)
    from == 1 ? document.except("headline").merge("title" => document["headline"]) : document
  end

  attr_reader :written_back

  def write_back(changes)
    @written_back = changes
    assign_attributes(changes)
    save!(context: :write_back)
  end
end
