require "test_helper"

class Lineage::VersionedTest < ActiveSupport::TestCase
  test "a record of a versioned type keeps the versions saved of it" do
    article = Article.create!(title: "Spring lawn care")

    version = article.save_version

    assert_equal [ version ], article.versions.to_a
  end

  test "each version saved of a record takes the next number" do
    article = Article.create!(title: "Spring lawn care")

    article.save_version
    second = article.save_version

    assert_equal 2, second.number
  end

  test "a version records the version it started from" do
    article = Article.create!(title: "Spring lawn care")
    first = article.save_version

    second = article.save_version(started_from: first)

    assert_equal 1, second.started_from_number
  end

  test "a version keeps the record's contents as they were when it was saved" do
    article = Article.create!(title: "Spring lawn care")
    version = article.save_version

    article.update!(title: "Fall lawn care")

    assert_equal({ "title" => "Spring lawn care" }, version.reload.document)
  end

  test "a version starts as a draft" do
    article = Article.create!(title: "Spring lawn care")

    assert_predicate article.save_version, :draft?
  end

  test "publishing a version makes it live" do
    article = Article.create!(title: "Spring lawn care")
    version = article.save_version

    article.publish(version)

    assert_predicate version.reload, :live?
  end

  test "publishing a version makes the version that was live superseded" do
    article = Article.create!(title: "Spring lawn care")
    first = article.save_version
    article.publish(first)

    article.publish(article.save_version(started_from: first))

    assert_predicate first.reload, :superseded?
  end

  test "publishing a version writes it back into the record through the record type's write-back" do
    article = Article.create!(title: "Spring lawn care")
    version = article.save_version
    article.update!(title: "Fall lawn care")

    article.publish(version)

    assert_equal "Spring lawn care", article.reload.title
  end

  test "a write-back that fails leaves the version that was live still live" do
    article = Article.create!(title: "Spring lawn care")
    first = article.save_version
    article.publish(first)
    article.update!(title: "")
    blank = article.save_version(started_from: first)
    article.update!(title: "Spring lawn care")

    assert_raises(ActiveRecord::RecordInvalid) { article.publish(blank) }

    assert_equal [ "live", "draft" ], [ first.reload.status, blank.reload.status ]
  end

  test "a retired version cannot be published" do
    article = Article.create!(title: "Spring lawn care")
    version = article.save_version
    version.retired!

    assert_raises(Lineage::OutOfService) { article.publish(version) }
  end

  test "a withdrawn version cannot be published" do
    article = Article.create!(title: "Spring lawn care")
    version = article.save_version
    version.withdrawn!

    assert_raises(Lineage::OutOfService) { article.publish(version) }
  end

  test "a published version refuses a change to its contents" do
    article = Article.create!(title: "Spring lawn care")
    version = article.save_version
    article.publish(version)

    assert_raises(ActiveRecord::ReadOnlyRecord) { version.reload.update!(document: { "title" => "Fall lawn care" }) }
  end

  test "a draft's contents can change until it is published" do
    article = Article.create!(title: "Spring lawn care")
    draft = article.save_version

    draft.update!(document: { "title" => "Fall lawn care" })

    assert_equal({ "title" => "Fall lawn care" }, draft.reload.document)
  end

  test "a version refuses a change to its number" do
    article = Article.create!(title: "Spring lawn care")
    draft = article.save_version

    assert_raises(ActiveRecord::ReadOnlyRecord) { draft.update!(number: 7) }
  end

  test "a record type that allows one draft at a time refuses a second open draft" do
    guide = Guide.create!(title: "Mowing")
    guide.save_version

    assert_raises(Lineage::DraftOpen) { guide.save_version }
  end

  test "a record type that allows several drafts keeps them open side by side" do
    article = Article.create!(title: "Spring lawn care")

    2.times { article.save_version }

    assert_equal [ "draft", "draft" ], article.versions.map(&:status)
  end

  test "an earlier version holding a full copy is loaded back as a new draft started from the live version" do
    article = Article.create!(title: "Spring lawn care")
    first = article.save_version
    article.publish(first)
    article.update!(title: "Fall lawn care")
    article.publish(article.save_version(started_from: first))

    draft = article.draft_from(first)

    assert_equal [ "draft", { "title" => "Spring lawn care" }, 2 ], [ draft.status, draft.document, draft.started_from_number ]
  end

  test "a record type whose versions hold only changes refuses to load one back as a draft" do
    guide = Guide.create!(title: "Mowing")
    first = guide.save_version
    guide.publish(first)

    assert_raises(Lineage::NotAFullCopy) { guide.draft_from(first) }
  end

  test "a version belongs to the account that is current when it is saved" do
    account = Account.create!(name: "Green Acres")
    Lineage.current_account = -> { account }
    article = Article.create!(title: "Spring lawn care")

    assert_equal account, article.save_version.account
  ensure
    Lineage.current_account = -> { nil }
  end

  test "a version is found by its public code" do
    version = Article.create!(title: "Spring lawn care").save_version

    assert_equal version, Lineage::Version.find_by_public_code!(version.to_param)
  end

  test "a version of another account is not found by its public code" do
    other = Account.create!(name: "Blue Ridge")
    Lineage.current_account = -> { other }
    version = Article.create!(title: "Spring lawn care").save_version
    mine = Account.create!(name: "Green Acres")
    Lineage.current_account = -> { mine }

    assert_raises(ActiveRecord::RecordNotFound) { Lineage::Version.find_by_public_code!(version.to_param) }
  ensure
    Lineage.current_account = -> { nil }
  end

  test "a record's versions leave out versions saved under another account" do
    article = Article.create!(title: "Spring lawn care")
    other = Account.create!(name: "Blue Ridge")
    Lineage.current_account = -> { other }
    article.save_version
    Lineage.current_account = -> { Account.create!(name: "Green Acres") }

    assert_empty article.versions.reload
  ensure
    Lineage.current_account = -> { nil }
  end

  test "a record type that keeps no accounts lists every version saved of a record, whatever account is current" do
    leaflet = Leaflet.create!(title: "Spring lawn care")
    Lineage.current_account = -> { Account.create!(name: "Blue Ridge") }
    version = leaflet.save_version
    Lineage.current_account = -> { Account.create!(name: "Green Acres") }

    assert_equal [ version ], leaflet.versions.reload.to_a
  ensure
    Lineage.current_account = -> { nil }
  end

  test "a version of a record type that keeps no accounts is saved with no account" do
    Lineage.current_account = -> { Account.create!(name: "Blue Ridge") }

    assert_nil Leaflet.create!(title: "Spring lawn care").save_version.account
  ensure
    Lineage.current_account = -> { nil }
  end

  test "publishing a draft that started from an older version than the live one is refused, naming both" do
    article = Article.create!(title: "Spring lawn care")
    first = article.save_version
    article.publish(first)
    stale = article.save_version(started_from: first)
    article.publish(article.save_version(started_from: first))

    error = assert_raises(Lineage::StaleDraft) { article.publish(stale) }

    assert_equal "Version 2 started from version 1, but version 3 is live, so load version 3 into a new draft first", error.message
  end

  test "publishing a draft that started from no version while another is live is refused, saying it started from no version" do
    article = Article.create!(title: "Spring lawn care")
    unstarted = article.save_version
    article.publish(article.save_version)

    error = assert_raises(Lineage::StaleDraft) { article.publish(unstarted) }

    assert_equal "Version 1 started from no version, but version 2 is live, so load version 2 into a new draft first", error.message
  end

  test "every lineage refusal can be rescued as a Lineage::Refused" do
    refusals = [ Lineage::OutOfService, Lineage::DraftOpen, Lineage::NotAFullCopy, Lineage::StaleDraft, Lineage::MissingReferences ]

    assert_equal refusals, refusals.select { |refusal| refusal <= Lineage::Refused }
  end

  test "publishing the version that is already live leaves it live" do
    article = Article.create!(title: "Spring lawn care")
    live = article.save_version.tap { |version| article.publish(version) }

    article.publish(live)

    assert_equal live, article.live_version
  end

  test "a record type that allows stale drafts publishes one that started from an older version than the live one" do
    recipe = Recipe.create!(title: "Lemon bars")
    first = recipe.save_version
    recipe.publish(first)
    stale = recipe.save_version(started_from: first)
    recipe.publish(recipe.save_version(started_from: first))

    recipe.publish(stale)

    assert_equal stale, recipe.live_version
  end

  test "a version lists each record it points at that no longer exists" do
    author = Author.create!(name: "Dana")
    article = Article.create!(title: "Spring lawn care", author_id: author.id)
    version = article.save_version
    author.destroy!

    assert_equal [ "Author #{author.id}" ], article.missing_references(version)
  end

  test "publishing is refused while a record the version points at is missing, naming it" do
    author = Author.create!(name: "Dana")
    article = Article.create!(title: "Spring lawn care", author_id: author.id)
    version = article.save_version
    author.destroy!

    error = assert_raises(Lineage::MissingReferences) { article.publish(version) }

    assert_equal "Version 1 points at Author #{author.id}, which no longer exists, so remove it from the draft first", error.message
  end

  test "a version stores the shape its record type's documents have when it is saved" do
    article = Article.create!(title: "Spring lawn care")

    assert_equal 2, article.save_version.shape
  end

  test "a version saved in an older shape is read in the current shape through the record type's upgrade step" do
    article = Article.create!(title: "Spring lawn care")
    version = article.save_version
    version.update_columns(shape: 1, document: { "headline" => "Spring lawn care" })

    assert_equal({ "title" => "Spring lawn care" }, Lineage::Version.find(version.id).current_document)
  end

  test "publishing hands the write-back only what differs from the record" do
    author = Author.create!(name: "Dana")
    article = Article.create!(title: "Spring lawn care")
    draft = article.save_version
    draft.update!(document: draft.document.merge("author_id" => author.id))

    article.publish(draft)

    assert_equal({ "author_id" => author.id }, article.written_back)
  end

  test "publishing a version that matches the record changes nothing in the record" do
    article = Article.create!(title: "Spring lawn care")
    article.update_columns(updated_at: 1.day.ago)
    unchanged = article.reload.updated_at

    article.publish(article.save_version)

    assert_equal [ unchanged, nil ], [ article.reload.updated_at, article.written_back ]
  end
end
