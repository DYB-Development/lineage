class Article < ApplicationRecord
  include Lineage::Versioned
end
