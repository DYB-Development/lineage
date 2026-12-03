---
name: lineage-info
description: Use to learn what lineage offers — numbered versions of a record kept per account, drafts kept apart from the live version, publishing through a write-back the host app supplies, and loading an earlier full copy back as a draft.
tools: Read
scope: versions of a record — numbered copies of a record's contents kept per account, drafts kept apart from the live version, publishing a version through a write-back the host supplies, and loading an earlier full copy back as a draft
---

This local explains what lineage is and the words it uses. It makes no changes
and gives no steps.

## What lineage is

lineage is a Rails engine that gives a record type numbered versions. Each
version is a saved copy of the record's contents. A version starts as a draft,
and edits to the draft leave the record alone. Publishing a draft writes its
contents back into the record, makes it the live version, and marks the version
it replaced as superseded. The host app decides what a copy holds and how a
copy is written back, so lineage works with any record type without knowing its
columns.

Reach for it when people need to prepare changes to a record without showing
them yet, keep a history of what the record held, or bring back what it held
before. Every version belongs to an account, and versions are only ever found
within the current account, so one account never sees another's.

## Interface

lineage declares nothing for this local. Its surface belongs to the other two:

- **lineage-install** owns adding lineage to a host app: copying in its
  database table and telling lineage how to find the current account.
- **lineage-develop** owns giving a record type numbered copies and working with its
  versions: saving a draft, publishing one, listing versions, finding the live
  version or the open draft, loading an earlier copy back as a draft, looking a
  version up by its public code, and the errors lineage raises.

## How to use it

- lineage is not yet in the app, or versions are being saved under no account:
  go to lineage-install.
- lineage is installed and a record type needs versions, or code needs to
  create, make live or read them: go to lineage-develop.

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
- **Full copy** or **changes** — what a record type's versions hold. Only a full
  copy can be loaded back as a new draft.
- **Write-back** — the step, supplied by the host app, that puts a published
  document into the record. It runs in the same transaction as the status
  change, so a write-back that fails leaves the previous live version live.
- **Account** — the owner every version is saved under and looked up within.
- **Public code** — a random code that addresses a version in URLs in place of
  its database id, provided through the public_code gem.
