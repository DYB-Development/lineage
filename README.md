# lineage

Shared versioning for Rails records. A record keeps numbered versions, each a
copy of its contents. A version starts as a draft, and publishing one writes it
back into the record, makes it live, and makes the version it replaced
superseded. A version that is retired or withdrawn cannot be published.

## Installing

```ruby
gem "lineage", github: "DYB-Development/lineage"
```

```
bin/rails lineage:install:migrations
bin/rails db:migrate
```

Tell lineage which account is current, so every version is saved under it and
looked up only within it:

```ruby
Lineage.current_account = -> { Current.account }
```

## Versioning a record type

```ruby
class Article < ApplicationRecord
  include Lineage::Versioned

  versioned drafts: :many, holds: :full_copy

  def version_document = { "title" => title }

  def write_back(document)
    update!(title: document.fetch("title"))
  end
end
```

- `version_document` is the copy of the record a version keeps.
- `write_back` writes a published version into the record. It runs inside the
  same transaction as the status change, so a write-back that raises leaves the
  live version live.
- `drafts:` is `:many` to keep several drafts open side by side, or `:one` to
  refuse a second draft while one is open.
- `holds:` is `:full_copy` when a version holds the whole record, so it can be
  loaded back as a draft, or `:changes` when it holds only a set of changes.

## Using versions

```ruby
draft = article.save_version(started_from: article.live_version)
draft.update!(document: { "title" => "Fall lawn care" })
article.publish(draft)

article.versions                    # this account's versions, oldest first
article.draft_from(earlier_version) # a new draft holding an earlier full copy
Lineage::Version.find_by_public_code!(code)
```

A version's number, record and starting version never change. A draft's
contents can change until it is published, and any other version refuses a
change to its contents.

## License

MIT.
