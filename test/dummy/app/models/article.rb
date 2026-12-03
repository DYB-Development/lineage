class Article < ApplicationRecord
  include Lineage::Versioned

  validates :title, presence: true, on: :write_back

  def version_document = { "title" => title }

  def write_back(document)
    self.title = document.fetch("title")
    save!(context: :write_back)
  end
end
