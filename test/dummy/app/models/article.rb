class Article < ApplicationRecord
  include Lineage::Versioned

  def version_document = { "title" => title }

  def write_back(document) = update!(title: document.fetch("title"))
end
