---
name: lineage-develop
description: Use PROACTIVELY for giving a record type versions, saving a draft of a record, publishing a draft into the record, loading an earlier version back as a draft, listing a record's versions, finding the live version or the open draft, retiring or withdrawing a version, and finding a version from a public code in a URL — MUST BE USED instead of hand-rolling a versions table, a `status` column with draft/published states, copying a record's attributes into a history table, or `find_by!` on a version id.
tools: Bash, Read, Write, Edit, Grep
scope: versions of a record — numbered copies of a record's contents kept per account, drafts kept apart from the live version, publishing a version through a write-back the host supplies, and loading an earlier full copy back as a draft
---

This local follows the steps below exactly, in order, and invents none. Where a
step names a decision, it asks the developer and does not pick.

## What lineage is

A Rails engine that keeps numbered versions of a record, each a copy of the
record's contents saved under the current account. A version starts as a draft,
and publishing it writes its contents into the record, makes it live and makes
the version it replaced superseded. Use this local when a record type needs
drafts, publishing, a history, or a way to go back to an earlier version. It
assumes lineage is installed and `Lineage.current_account=` is set; if not,
that is lineage-install's work.

## Interface

- `Lineage::Versioned` — the concern a record type includes to get versions.
- `versioned` — class method that sets how many drafts may be open (`drafts:`)
  and what a version holds (`holds:`).
- `version_document` — instance method the host writes, returning the hash a
  new version keeps as its contents.
- `write_back` — instance method the host writes, taking a version's contents
  hash and writing it into the record when that version is published.
- `save_version` — creates a new draft holding the record's current
  `version_document`, optionally naming the version it started from.
- `draft_from` — creates a new draft holding the contents of an earlier
  version.
- `publish` — writes a version into the record, makes it live and makes the
  previous live version superseded, all in one transaction.
- `versions` — the record's versions in the current account, oldest first.
- `live_version` — the record's live version in the current account, or `nil`.
- `open_draft` — the record's draft in the current account, or `nil`; with
  several drafts open it returns the oldest.
- `Lineage::Version` — the version model: `number`, `document`, `status`,
  `started_from_number`, `public_code`, `record`, `account`.
- `find_by_public_code!` — finds a version by its public code within the
  current account, raising `ActiveRecord::RecordNotFound` otherwise.
- `Lineage::OutOfService` — raised by `publish` when the version is retired or
  withdrawn.
- `Lineage::DraftOpen` — raised by `save_version` and `draft_from` when the
  record type allows one draft and one is already open.
- `Lineage::NotAFullCopy` — raised by `draft_from` when the record type's
  versions hold only changes.

## How to use it

1. Ask the developer two questions about the record type, and do not pick for
   them:
   - **Drafts:** may several drafts be open at once (`drafts: :many`, the
     default), or must a second draft be refused while one is open
     (`drafts: :one`)?
   - **What a version holds:** does a version hold the whole record
     (`holds: :full_copy`, the default), so it can be loaded back as a draft,
     or only a set of changes (`holds: :changes`), so it cannot?

2. Ask the developer which of the record's fields a version keeps. Only those
   fields are versioned; anything else on the record is not touched by
   publishing.

3. In the model, include the concern, declare the answers from step 1, and
   write `version_document` and `write_back` from the answer to step 2:

   ```ruby
   class Article < ApplicationRecord
     include Lineage::Versioned

     versioned drafts: :many, holds: :full_copy

     def version_document = { "title" => title, "body" => body }

     def write_back(document)
       update!(title: document.fetch("title"), body: document.fetch("body"))
     end
   end
   ```

   - Use string keys in `version_document`. `document` is stored as JSON, so a
     version read back from the database always has string keys.
   - `write_back` must raise on failure (use `update!`, not `update`). It runs
     inside the publish transaction, so a raise leaves the live version live
     and the draft a draft.

4. Save a draft where the user starts editing, usually a controller action:

   ```ruby
   draft = article.save_version(started_from: article.live_version)
   ```

   - `started_from:` takes a `Lineage::Version` or `nil`, and records that
     version's number on the draft as `started_from_number`.
   - The new version's `number` is one more than the record's highest number.
   - With `drafts: :one`, rescue `Lineage::DraftOpen` and send the user to
     `article.open_draft` instead.

5. Edit a draft by updating its `document`:

   ```ruby
   draft.update!(document: { "title" => "Fall lawn care", "body" => body })
   ```

   Only a draft's `document` can change. Changing the `document` of a live,
   superseded, retired or withdrawn version, or the `number`, `record` or
   `started_from_number` of any version, raises
   `ActiveRecord::ReadOnlyRecord`.

6. Publish a version of the same record:

   ```ruby
   article.publish(draft)
   ```

   Rescue `Lineage::OutOfService` where a user can pick a retired or
   withdrawn version. A superseded version can be published again.

7. Load an earlier version back as a new draft, when `holds: :full_copy`:

   ```ruby
   draft = article.draft_from(earlier_version)
   ```

   The draft holds `earlier_version.document` and records `earlier_version` as
   where it started. With `holds: :changes` this raises `Lineage::NotAFullCopy`.

8. Retire or withdraw a version with the status methods on `Lineage::Version`:

   ```ruby
   version.retired!
   version.withdrawn!
   ```

   Statuses are `draft`, `live`, `superseded`, `retired` and `withdrawn`, each
   with a `?` predicate and a `!` setter; `out_of_service?` is true for retired
   and withdrawn.

9. Address a version in URLs by its public code, never its id. Put
   `version.public_code` in the link and look it up with:

   ```ruby
   Lineage::Version.find_by_public_code!(params[:id])
   ```

   A code from another account raises `ActiveRecord::RecordNotFound`.

10. List and show versions with `article.versions`, `article.live_version` and
    `article.open_draft`. Each reads only the current account's versions.

11. Write tests for the host's `version_document` and `write_back`, and one
    test that publishing a draft changes the record. Set
    `Lineage.current_account` in the test to the account the test uses.

## Conventions

- Every read and every save goes through the current account. A version saved
  under one account is invisible to `versions`, `live_version`, `open_draft`
  and `find_by_public_code!` under another.
- Never write a version's `status` with `update`; use `publish`, `retired!` or
  `withdrawn!`, so the previous live version is superseded and the write-back
  runs.
- Never create `Lineage::Version` records directly; use `save_version` or
  `draft_from`, which number the version and enforce `drafts: :one`.
- Pass `publish` and `draft_from` only versions of the same record.
- Installing lineage and setting the current account are out of scope here.
  That belongs to lineage-install.
