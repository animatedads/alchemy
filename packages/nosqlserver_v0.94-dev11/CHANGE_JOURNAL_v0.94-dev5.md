# Change journal v0.94-dev5

Architecture: Tom Dyer. Code: Muse, 28 Dec 2026, following Claude
REQ-00016149 / REQ-00016167.

## Problem

An index (or any derived structure) over a SQLite table needs to know
which rowids changed since it was built, including changes made by
writers outside NoSQLServer (raw sqlite3). A generation counter kept
outside the database file cannot be atomic with the rows.

## Design

Inside the database file:

- `__nosql_gen(table_name PRIMARY KEY, generation, trimmed_through)`
- `__nosql_journal(generation, table_name, rowid_value, op)` with an
  index on `(table_name, generation)`
- Per user table, `AFTER INSERT/UPDATE/DELETE` triggers
  (`__nosql_ai_/au_/ad_<hex of table name>`) that, in the writer's own
  transaction, bump the generation by one per changed row and append
  the journal row. An UPDATE that changes rowid journals both the old
  and new rowid at the same generation. The trigger body first
  `INSERT OR IGNORE`s the generation row, so a deleted generation row
  self-heals on the next write.

Because journal and rows commit or roll back together, rollback and
`kill -9` leave them atomic: there is no window where a row changed
but the journal did not, or vice versa.

Installation is lazy and never happens on open/read (fixtures stay
byte-identical):

- in the same native batch as the first engine write to a table, and
  re-installed idempotently (drop/recreate triggers) on every engine
  write, which also repairs triggers lost to an outside
  DROP/recreate;
- in the same batch as `createTable`;
- explicitly via `ensureChangeTracking(table)`;
- via `changedSince` on an untracked table, which installs and then
  reports `SCAN` (no history exists yet).

`__nosql_*` tables are hidden from `tableNames`/`readCatalog`, and the
engine refuses to create/write/drop `__nosql_*` names. Engine
`dropTable` removes the table's journal rows in the same batch, raises
its generation by one and sets `trimmed_through` to it (dev9; until
dev8 the generation went back to 0). So a recreated table goes on
counting, and every baseline of the old one reports `JOURNAL_TRIMMED`.

Native note: SQLite reports a no-op idempotent DDL statement
(`DROP TRIGGER IF EXISTS` on a missing trigger, `CREATE TRIGGER IF
NOT EXISTS` on an existing one) as read-only, and the native write
port refuses read-only statements. The port now allows those exact
DDL forms (the engine's own install batch, never application SQL);
`SELECT` and other read-only statements are still refused.

## API (`SQLiteWritableDatabaseEngine`)

- `generation(table)` → current generation, or `.nil` if untracked or
  unknown. Refreshes the snapshot first, so outside writers are seen.
- `changedSince(table, N)` → directory with `status` `OK` or `SCAN`,
  `generation`, `trimmedThrough`, distinct `rowids`, `entries`
  (generation/rowid/op), and `reason` when `SCAN`. `SCAN` when: no
  baseline (`NO_BASELINE`), newly tracked by this call
  (`NEWLY_TRACKED`), baseline ahead of current (`BASELINE_AHEAD`),
  journal pruned past the baseline (`JOURNAL_TRIMMED`), table missing
  (`TABLE_NOT_FOUND`), or WITHOUT ROWID (`WITHOUT_ROWID`). After a
  `SCAN` (full rebuild) or after applying the rowids, record the
  reply's `generation` as the next baseline.
- `ensureChangeTracking(table)` → `DatabaseResult`; installs/repairs
  tracking now.
- `pruneChangeJournal(table, keepGenerations)` → `DatabaseResult`;
  deletes journal entries at or below
  `generation - keepGenerations` and sets `trimmed_through` in the
  same batch.

## Limits

- WITHOUT ROWID tables cannot be tracked (no rowid to journal);
  `ensureChangeTracking` refuses, `changedSince` reports `SCAN`.
- An outside `DROP TABLE` or `ALTER TABLE RENAME` is not journalled
  (triggers go with / follow the table under the old name). The next
  engine write to a recreated table reinstalls tracking, but changes
  made between the drop and that write are not in the journal; a
  caller that suspects this must `SCAN`. Engine `dropTable` is clean.
- `REPLACE` that changes rowid with `recursive_triggers` off journals
  the new rowid (insert trigger) but not the replaced old rowid.
- A column literally named `rowid` shadows the rowid in trigger
  bodies; such a table journals that column's value.
- Generation advances per changed row, not per transaction.
- `affectedRows` is corrected for bookkeeping rows (generation row,
  journal cleanup on drop/prune); under a concurrent outside install
  the correction can be off by one. Journal correctness does not
  depend on it.

## Tests

`tests/v094_change_journal.rex` (main / restart / fixture modes, wired
in `integration.json` as `change-journal`), with raw-sqlite3 outside
writes via `tests/v094_change_journal_outside.py`: create/insert,
generation advance, exact `changedSince` rowids for
insert/update/delete, outside commit caught, outside rollback leaves
no journal, queued commit/rollback/halfway-failure (state `FAILED`,
REQ-00016167), prune → `SCAN` for trimmed baseline and exact for kept
baseline, newly tracked existing table → `SCAN` then exact,
drop/recreate resets, reserved names refused, restart persistence,
and fixture bytes unchanged by open/read.
