class Article < ApplicationRecord
  include Lineage::Versioned

  def version_document = { "title" => title }
end
