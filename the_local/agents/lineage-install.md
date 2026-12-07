---
name: lineage-install
description: Use to hook lineage into a project — copying in its versions table with `bin/rails lineage_engine:install:migrations`, and telling lineage which account is current with `Lineage.current_account=`.
tools: Bash, Read, Edit
scope: versions of a record — numbered copies of a record's contents kept per account unless the record type opts out of accounts, drafts kept apart from the live version, publishing a version through a write-back the host supplies that is handed only what differs, refusing stale drafts and versions that point at deleted records, reading older document shapes in the current shape, and loading an earlier full copy back as a draft
---

This local follows the steps below exactly, in order, and invents none. Where a
step names a decision, it asks the developer and does not pick.

## What lineage is

A Rails engine that keeps numbered versions of a record per account; hook it in
when a Rails 8.1.3 or later app needs drafts, publishing and a history for a
record type.

## Interface

- `bin/rails lineage_engine:install:migrations` — copies lineage's migration,
  which creates the `lineage_versions` table, into the host's `db/migrate`.
- `Lineage.current_account=` — takes a callable that returns the current
  account, which every version is saved under and looked up within.

## How to use it

1. Add the gem to the host's `Gemfile`, then run `bundle install`:

   ```ruby
   gem "lineage", github: "DYB-Development/lineage"
   ```

   This also installs `public_code`, which lineage depends on. lineage's own
   table carries its public code column, so `public_code` needs no setup for
   lineage to work.

2. Run `bin/rails lineage_engine:install:migrations`. The task is named
   `lineage_engine`, not `lineage`. It writes one file,
   `db/migrate/<timestamp>_create_lineage_versions.lineage_engine.rb`, which
   creates the `lineage_versions` table with:
   - `record` — polymorphic, required: the record the version belongs to.
   - `account` — polymorphic, optional: the account the version is saved under.
   - `public_code` — string, required, unique.
   - `number` — integer, required, unique per record.
   - `started_from_number` — integer.
   - `document` — json, required, default `{}`.
   - `shape` — integer, required, default `1`: the shape the document was
     saved in.
   - `status` — string, required, default `"draft"`.
   - timestamps.

3. Run `bin/rails db:migrate`. It adds `lineage_versions` to `db/schema.rb`.

4. Ask the developer what the current account is, and where the app already
   holds it, for example `Current.account`, `Current.team` or
   `Current.user.account`. Any model can be the account. Do not pick one.

   If the app has no account at all, ask whether versions should be saved
   under no account. That is what happens when step 5 is skipped, and every
   version is then visible to every user. When the app has accounts and only
   some record types have none, still set the current account here; those
   record types opt out of accounts in lineage-develop.

5. Create `config/initializers/lineage.rb` with the answer from step 4,
   written as a lambda:

   ```ruby
   Lineage.current_account = -> { Current.account }
   ```

   The value must respond to `call`. Assigning the account object itself, or
   `nil`, raises a `NoMethodError` the first time a version is saved or looked
   up.

## Conventions

- After step 3, `db/schema.rb` has a `lineage_versions` table with a `shape`
  column, a unique index on `record_type`, `record_id` and `number`, and a
  unique index on `public_code`.
- The lambda is called each time a version is saved or looked up, so it must
  return the account for the current request or job at that moment, not one
  captured when the app boots.
- A version saved while the lambda returns `nil` belongs to no account, and is
  found only while the lambda returns `nil` again. Make sure the attribute the
  lambda reads is set in background jobs and the console as well as in
  requests.
- After updating the gem, run `bin/rails lineage_engine:install:migrations`
  again. It copies only migrations the host does not have yet. Then run
  `bin/rails db:migrate`.
- Giving a record type versions, publishing, allowing stale drafts, saving a
  record type's versions with no account whatever account is current, document
  shapes and upgrades, references to other records, and saving or finding
  versions are out of scope here. They belong to lineage-develop.
