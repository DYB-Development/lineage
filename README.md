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
bin/rails lineage_engine:install:migrations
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

  versioned drafts: :many, holds: :full_copy, shape: 2

  def version_document = { "title" => title, "author_id" => author_id }

  def version_references(document) = { Author => [ document["author_id"] ].compact }

  def upgrade_document(document, from:)
    from == 1 ? document.except("headline").merge("title" => document["headline"]) : document
  end

  def write_back(changes)
    update!(changes)
  end
end
```

- `version_document` is the copy of the record a version keeps.
- `write_back` writes a published version into the record. It is handed only
  the keys whose values differ from `version_document`, and it is not called
  at all when nothing differs. It runs inside the same transaction as the
  status change, so a write-back that raises leaves the live version live.
- `version_references` names the records a version points at, by model and
  id. Publishing is refused while any of them no longer exists, and
  `missing_references(version)` lists them so the draft can be fixed.
- `shape:` is the shape of the record type's documents. Raise it when the
  document's fields change, and supply `upgrade_document`, which is called once
  for each older shape when a version saved in it is read.
- `drafts:` is `:many` to keep several drafts open side by side, or `:one` to
  refuse a second draft while one is open.
- `holds:` is `:full_copy` when a version holds the whole record, so it can be
  loaded back as a draft, or `:changes` when it holds only a set of changes.
- `stale_drafts:` is `:refused` to refuse publishing a draft that started from
  an older version than the live one, or `:allowed` to publish it anyway.
- `accounts:` is `true` to save each version under the current account and list
  only that account's versions, or `false` for a record type whose records
  already limit who sees them, so its versions are saved with no account and
  listed whatever account is current.

## Using versions

```ruby
draft = article.save_version(started_from: article.live_version)
draft.update!(document: { "title" => "Fall lawn care" })
article.publish(draft)

article.versions                    # this account's versions, oldest first
article.draft_from(earlier_version) # a new draft holding an earlier full copy
Lineage::Version.find_by_public_code!(code)
```

Unless the record type allows stale drafts, publishing is refused with
`Lineage::StaleDraft` when the draft started from an older version than the
live one. Publishing is refused with `Lineage::MissingReferences` when
a record it points at is gone. `draft_from` starts the new draft from the live
version, so a reverted draft can be published.

Every refusal is a `Lineage::Refused`, so a host app can rescue that one class
to catch any of them. Publishing the version that is already live leaves it
live and changes nothing.

A version's number, record and starting version never change. A draft's
contents can change until it is published, and any other version refuses a
change to its contents.

## License

MIT.
