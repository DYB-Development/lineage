---
name: lineage-develop
description: Use PROACTIVELY for giving a record type versions, saving a draft of a record, publishing a draft into the record, refusing a stale draft or one that points at deleted records, rescuing any lineage refusal with one class, allowing stale drafts for a record type, saving a record type's versions with no account, changing the fields a version keeps without breaking older versions, loading an earlier version back as a draft, listing a record's versions, finding the live version or the open draft, retiring or withdrawing a version, and finding a version from a public code in a URL — MUST BE USED instead of hand-rolling a versions table, a `status` column with draft/published states, copying a record's attributes into a history table, a check that a draft is based on the latest version, or `find_by!` on a version id.
tools: Bash, Read, Write, Edit, Grep
scope: versions of a record — numbered copies of a record's contents kept per account unless the record type opts out of accounts, drafts kept apart from the live version, publishing a version through a write-back the host supplies that is handed only what differs, refusing stale drafts and versions that point at deleted records, reading older document shapes in the current shape, and loading an earlier full copy back as a draft
---

This local follows the steps below exactly, in order, and invents none. Where a
step names a decision, it asks the developer and does not pick.

## What lineage is

A Rails engine that keeps numbered versions of a record, each a copy of the
record's contents saved under the current account, or under no account for a
record type that opts out of accounts. A version starts as a draft.
Publishing it writes what differs into the record, makes it live and makes the
version it replaced superseded. Publishing is refused when the draft started
from a version other than the live one, unless the record type allows stale
drafts, or when a record it points at has been deleted. Use this local when a
record type needs drafts, publishing, a history, or a way to go back to an
earlier version. It assumes lineage is installed and told which account is
current; if not, that is lineage-install's work.

## Interface

- `Lineage::Versioned` — the concern a record type includes to get versions.
- `versioned` — class method that sets how many drafts may be open (`drafts:`),
  what a version holds (`holds:`), the current shape of a version's document
  (`shape:`), whether a stale draft may be published (`stale_drafts:`) and
  whether versions are saved under and listed within the current account
  (`accounts:`).
- `version_document` — instance method the host writes, returning the hash a
  new version keeps as its contents, in the current shape.
- `write_back` — instance method the host writes, taking a hash of only the
  keys whose values differ from `version_document` and writing them into the
  record when a version is published.
- `version_references` — instance method the host may write, taking a
  document and returning the records it points at as `{ Model => [ids] }`;
  it returns `{}` when not written.
- `missing_references` — takes a version and returns the records its document
  points at that no longer exist, as strings such as `"Author 7"`.
- `upgrade_document` — instance method the host writes once `shape:` is above
  1, taking a document and `from:` an older shape number and returning the
  document in shape `from + 1`.
- `current_document` — on a `Lineage::Version`, its document upgraded to the
  record type's current shape.
- `save_version` — creates a new draft holding the record's current
  `version_document`, optionally naming the version it started from.
- `draft_from` — creates a new draft holding an earlier version's contents,
  started from the live version.
- `publish` — refuses an out-of-service version, a stale draft where the
  record type refuses them, and a version pointing at deleted records, then
  writes
  what differs into the record, makes the version live and makes the previous
  live version superseded, all in one transaction. Passed the version that is
  already live, it returns `nil` and changes nothing.
- `versions` — the record's versions in the current account, oldest first;
  with `accounts: false`, every version of the record, whatever account is
  current.
- `live_version` — the record's live version among `versions`, or `nil`.
- `open_draft` — the record's draft among `versions`, or `nil`; with several
  drafts open it returns the oldest.
- `Lineage::Version` — the version model: `number`, `document`, `shape`,
  `status`, `started_from_number`, `public_code`, `record`, `account`.
- `find_by_public_code!` — finds a version by its public code within the
  current account, raising `ActiveRecord::RecordNotFound` otherwise. It
  ignores `accounts:`, so a version saved with no account is found only while
  the current account is `nil`.
- `Lineage::Refused` — the class every lineage refusal below inherits from, so
  rescuing it catches any of them.
- `Lineage::OutOfService` — raised by `publish` when the version is retired or
  withdrawn.
- `Lineage::DraftOpen` — raised by `save_version` and `draft_from` when the
  record type allows one draft and one is already open.
- `Lineage::NotAFullCopy` — raised by `draft_from` when the record type's
  versions hold only changes.
- `Lineage::StaleDraft` — raised by `publish` when the record type refuses
  stale drafts, a version is live, and the version being published is not the
  live version and did not start from it.
- `Lineage::MissingReferences` — raised by `publish` when
  `missing_references` for the version is not empty.

## How to use it

1. Ask the developer four questions about the record type, and do not pick
   for them:
   - **Drafts:** may several drafts be open at once (`drafts: :many`, the
     default), or must a second draft be refused while one is open
     (`drafts: :one`)?
   - **What a version holds:** does a version hold the whole record
     (`holds: :full_copy`, the default), so it can be loaded back as a draft,
     or only a set of changes (`holds: :changes`), so it cannot?
   - **Stale drafts:** must a draft that started from a version other than the
     live one be refused at publish (`stale_drafts: :refused`, the default),
     or published like any other draft (`stale_drafts: :allowed`)? Tell the
     developer what allowing costs: publishing a stale draft writes every kept
     field whose value differs from the record, so a field changed by a version
     published after the draft started is set back to the draft's value.
   - **Accounts:** is each version saved under the current account and listed
     only within it (`accounts: true`, the default), or saved with no account
     and listed whatever account is current (`accounts: false`)? Tell the
     developer `accounts: false` is for a record type whose records already
     limit who sees them, such as records that belong to no account, since
     every version of a record is then listed to anyone who can reach the
     record.

2. Ask the developer which of the record's fields a version keeps, and which
   of those fields hold the id of another record. Only the kept fields are
   versioned; anything else on the record is not touched by publishing.

3. In the model, include the concern, declare the answers from step 1, and
   write `version_document`, `write_back` and, when any kept field holds an
   id, `version_references`:

   ```ruby
   class Article < ApplicationRecord
     include Lineage::Versioned

     versioned drafts: :many, holds: :full_copy, stale_drafts: :refused, accounts: true

     def version_document = { "title" => title, "author_id" => author_id }

     def version_references(document) = { Author => [ document["author_id"] ].compact }

     def write_back(changes)
       update!(changes)
     end
   end
   ```

   - Use string keys in `version_document`. `document` is stored as JSON, so a
     version read back from the database always has string keys.
   - `write_back` receives only the keys of the published document whose
     values differ from `version_document`, so it must not assume any key is
     present. A key the record holds and the document lacks is not passed, so
     it is left as it is. `write_back` is not called when nothing differs.
   - `write_back` must raise on failure (use `update!`, not `update`). It runs
     inside the publish transaction, so a raise leaves the live version live
     and the draft a draft.
   - `version_references` is handed the document already in the current
     shape. Leave `nil` ids out of the lists.

4. Save a draft where the user starts editing, usually a controller action:

   ```ruby
   draft = article.save_version(started_from: article.live_version)
   ```

   - Always pass `started_from: article.live_version`, whichever
     `stale_drafts:` the record type declares. With `stale_drafts: :refused`, a
     draft started from anything other than the live version, including `nil`
     while a version is live, is refused by `publish` with
     `Lineage::StaleDraft`. With `stale_drafts: :allowed` it is published.
   - The new version's `number` is one more than the record's highest number,
     and its `shape` is the record type's current `shape:`.
   - The new version's `account` is the current account, or `nil` with
     `accounts: false`.
   - With `drafts: :one`, rescue `Lineage::DraftOpen` and send the user to
     `article.open_draft` instead.

5. Edit a draft by updating its `document`:

   ```ruby
   draft.update!(document: { "title" => "Fall lawn care", "author_id" => author.id })
   ```

   Only a draft's `document` can change. Changing the `document` of a live,
   superseded, retired or withdrawn version, or the `number`, `record` or
   `started_from_number` of any version, raises
   `ActiveRecord::ReadOnlyRecord`.

6. Before showing a publish button, show `article.missing_references(draft)`
   when it is not empty, so the user can remove those records from the draft.

7. Publish a version of the same record, and rescue each refusal where the
   user can trigger it:

   ```ruby
   article.publish(draft)
   ```

   - `Lineage::OutOfService` — the version is retired or withdrawn.
   - `Lineage::StaleDraft` — another version was published after this draft
     started. Raised only with `stale_drafts: :refused`. Ask the developer
     what the user should be offered: load the live version into a new draft
     and redo the edit, or discard this draft.
   - `Lineage::MissingReferences` — a record the draft points at was deleted.
     The message names each one.
   - Each exception's message is written for the user and can be shown as is.
     The checks run in this order, and the record is not touched when any of
     them raises.
   - To handle every refusal the same way, rescue `Lineage::Refused` instead
     of naming each class. It also catches `Lineage::DraftOpen` and
     `Lineage::NotAFullCopy` from `save_version` and `draft_from`.
   - Publishing the version that is already live is not refused. It returns
     `nil` and leaves the record and every version as they were.

8. Load an earlier version back as a new draft, when `holds: :full_copy`:

   ```ruby
   draft = article.draft_from(earlier_version)
   ```

   The draft holds `earlier_version.current_document` and starts from the live
   version, so it can be published. Use this to go back to a superseded
   version rather than publishing the superseded version itself. With
   `stale_drafts: :refused`, publishing the superseded version is refused as
   stale once another version is live. With `holds: :changes` this
   raises `Lineage::NotAFullCopy`.

9. When the fields a version keeps change, raise `shape:` by one and write
   `upgrade_document`, so versions saved before the change still publish and
   load:

   ```ruby
   versioned shape: 2

   def upgrade_document(document, from:)
     from == 1 ? document.except("headline").merge("title" => document["headline"]) : document
   end
   ```

   - `upgrade_document` is called once for each shape between the version's
     shape and the current one, oldest first, each time a version is read with
     `current_document`. Handle every older shape, never only the last one.
   - Update `version_document`, `write_back` and `version_references` to the
     new shape in the same change.
   - Read a version's contents with `version.current_document`, never
     `version.document`, wherever the contents are shown or compared. The
     stored `document` stays in the shape it was saved in.

10. Retire or withdraw a version with the status methods on
    `Lineage::Version`:

    ```ruby
    version.retired!
    version.withdrawn!
    ```

    Statuses are `draft`, `live`, `superseded`, `retired` and `withdrawn`,
    each with a `?` predicate and a `!` setter; `out_of_service?` is true for
    retired and withdrawn.

11. Address a version in URLs by its public code, never its id. Put
    `version.public_code` in the link and look it up with:

    ```ruby
    Lineage::Version.find_by_public_code!(params[:id])
    ```

    A code from another account raises `ActiveRecord::RecordNotFound`. With
    `accounts: false`, versions are saved with no account, so this finds them
    only while the current account is `nil`; look the version up through the
    record instead, with `article.versions.find_by!(public_code: params[:id])`.

12. List and show versions with `article.versions`, `article.live_version` and
    `article.open_draft`. Each reads only the current account's versions, or
    every version of the record with `accounts: false`.

13. Write tests for the host's `version_document`, `write_back`,
    `version_references` and each step of `upgrade_document`, and one test
    that publishing a draft changes the record. In the test, make the current
    account the account the test uses, the same way lineage-install set it up
    for the app.

## Conventions

- Every read and every save goes through the current account. A version saved
  under one account is invisible to `versions`, `live_version`, `open_draft`
  and `find_by_public_code!` under another. A record type declaring
  `accounts: false` saves its versions with no account and lists them under
  every account, and declares it only after the developer has chosen it in
  step 1.
- Never write a version's `status` with `update`; use `publish`, `retired!` or
  `withdrawn!`, so the checks run, the previous live version is superseded and
  the write-back runs.
- Never create `Lineage::Version` records directly; use `save_version` or
  `draft_from`, which number the version, record its shape and enforce
  `drafts: :one`.
- Never catch `Lineage::StaleDraft`, `Lineage::MissingReferences` or
  `Lineage::Refused` to publish anyway; the refusal is what keeps a later edit from being overwritten and the
  record from pointing at a deleted record. A record type whose stale drafts
  should publish declares `stale_drafts: :allowed`, and only after the
  developer has chosen it in step 1.
- Never lower `shape:`, and never raise it without an `upgrade_document` that
  handles the shape it leaves.
- Pass `publish`, `draft_from` and `missing_references` only versions of the
  same record.
- Installing lineage and setting the current account are out of scope here.
  That belongs to lineage-install.
