---
name: lineage-info
description: Use to learn what lineage offers — numbered versions of a record kept per account unless the record type opts out of accounts, drafts kept apart from the live version, publishing through a write-back the host app supplies that is handed only what differs, refusing stale drafts and versions that point at deleted records, reading older document shapes in the current shape, and loading an earlier full copy back as a draft.
tools: Read
scope: versions of a record — numbered copies of a record's contents kept per account unless the record type opts out of accounts, drafts kept apart from the live version, publishing a version through a write-back the host supplies that is handed only what differs, refusing stale drafts and versions that point at deleted records, reading older document shapes in the current shape, and loading an earlier full copy back as a draft
---

This local explains what lineage is and the words it uses. It makes no changes
and gives no steps.

## What lineage is

lineage is a Rails engine that gives a record type numbered versions. Each
version is a saved copy of the record's contents. A version starts as a draft,
and edits to the draft leave the record alone. Publishing a draft writes into
the record only the fields that differ from what the record holds now, makes
the draft the live version, and marks the version it replaced as superseded.
The host app decides what a copy holds and how it is written back, so lineage
works with any record type without knowing its columns.

Publishing is refused in three cases: the version is retired or withdrawn, the
draft started from a version other than the one now live, or the draft points
at a record that has since been deleted. The second case applies only to a
record type that refuses stale drafts, which is the default, and a record type
can allow them instead. Publishing the version that is already live is not
refused: it leaves that version live and changes nothing. When a record type's fields change,
versions saved under the old fields are still read, converted to the current
fields by a step the host app supplies.

Reach for it when people need to prepare changes to a record without showing
them yet, keep a history of what the record held, or bring back what it held
before. By default every version belongs to an account, and versions are only
ever found within the current account, so one account never sees another's. A
record type whose records already limit who sees them, such as records that
belong to no account, can opt out of accounts instead: its versions are saved
with no account, and a record's versions are listed whatever account is
current.

## Interface

lineage declares nothing for this local. Its surface belongs to the other two:

- **lineage-install** owns adding lineage to a host app: copying in its
  database table and telling lineage how to find the current account.
- **lineage-develop** owns giving a record type versions and working with
  them: declaring what a copy holds, how it is written back, which records it
  points at and how older shapes convert, then saving drafts, publishing,
  listing versions, finding the live version or the open draft, loading an
  earlier copy back as a draft, looking a version up by its public code, and
  the errors lineage raises.

## How to use it

- lineage is not yet in the app, or versions are being saved under no account:
  go to lineage-install.
- lineage is installed and a record type needs versions, or code needs to
  create, publish or read them, or handle a refused publish: go to
  lineage-develop.

## Conventions

- **Version** — one saved copy of a record's contents, numbered 1, 2, 3 per
  record. A version's number, its record and the version it started from never
  change once saved.
- **Document** — the copy a version holds. The host app builds it from the
  record and writes it back on publishing.
- **Draft** — a version whose document can still be edited. A record type
  allows either many open drafts at once or only one.
- **Live** — the version currently written into the record. A record has at most
  one.
- **Superseded** — a version that was live and was replaced by a newer one.
- **Retired** and **withdrawn** — versions taken out of service. Neither can be
  published. Only a draft's document can change, so a live, superseded, retired
  or withdrawn version keeps the document it had.
- **Started from** — the version a draft was made from, recorded by number.
- **Stale draft** — a draft that started from a version other than the one now
  live, including a draft that started from no version once some version is
  live. A record type either refuses stale drafts, the default, or allows them.
  Where they are refused, a stale draft cannot be published until the live
  version is loaded into a new draft. Where they are allowed, it is published
  like any other draft.
- **References** — the records a document points at, named by model and id.
  A version whose references include a deleted record cannot be published, and
  lineage can list which ones are missing.
- **Shape** — the numbered layout of a record type's documents. Each version
  stores the shape it was saved in, and a version saved in an older shape is
  converted one shape at a time when it is read.
- **Full copy** or **changes** — what a record type's versions hold. Only a full
  copy can be loaded back as a new draft, and that draft starts from the live
  version, so it can be published.
- **Refusal** — an error lineage raises instead of making a change: publishing
  a retired or withdrawn version, publishing a stale draft, publishing a version
  with missing references, opening a second draft where only one is allowed, or
  loading a version that holds only changes back as a draft. Every refusal is
  a `Lineage::Refused`, so a host app can catch all of them in one place, and each
  message says what to do before trying again.
- **Write-back** — the step, supplied by the host app, that puts a published
  document into the record. It receives only the fields that differ from the
  record and is skipped when nothing differs. It runs in the same transaction
  as the status change, so a write-back that fails leaves the previous live
  version live.
- **Account** — the owner a version is saved under and looked up within. A
  record type either keeps its versions per account, the default, or opts out
  of accounts. Where it opts out, its versions are saved with no account and a
  record's versions are listed under every account.
- **Public code** — a random code that addresses a version in URLs in place of
  its database id, provided through the public_code gem.
