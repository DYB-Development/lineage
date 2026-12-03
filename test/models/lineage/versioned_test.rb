require "test_helper"

class Lineage::VersionedTest < ActiveSupport::TestCase
  test "a record of a versioned type keeps the versions saved of it" do
    article = Article.create!(title: "Spring lawn care")

    version = article.save_version

    assert_equal [ version ], article.versions.to_a
  end
end
