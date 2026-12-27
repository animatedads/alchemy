# MVS DB2 via NoSQLServer DB2 flavour over SQLite

Architecture: Tom Dyer. NoSQLServer: ChatGPT, Claude increments.
AlchemyOS4 database use: Claude. MVS DB2 gateway/guest: Muse.
Fix and rewiring: Muse, 27 Dec 2026, Tom's direction.

AlchemyOS4 (oorexx_as400_platform) uses
.NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(root),
"QSYS", schema, server), execute(sql), transaction queue/commit.

Pointing the same personality at .SQLiteWritableDatabaseEngine
(nosqlserver v0.94-dev1) failed on the first statement:
Error 97, engine does not understand ROOT. The personality was
written against FileDatabaseEngine (root, transaction, and the
catalog overlay forwards events/runtime/indexSnapshot/
startIndexBuild); the SQLite engine answered none of these.

Fix is in nosqlserver-fixed/ (v0.94-dev2, ready to submit, not
submitted): SQLiteWritableDatabaseEngine gains root (directory
of the SQLite file), events, runtime, indexSnapshot,
startIndexBuild, and transaction (queued statements; commit
executes in order, rollback discards, savepoints refused by
name). Test tests/v094_db2_personality_sqlite.rex in that tree.

Witnesses 27 Dec 2026:
- Host: CREATE/INSERT x3/SELECT WHERE exact 2|PEARS|7;3|PLUMS|7/
  UPDATE/DELETE/transaction commit/rollback discarded/unknown
  table NOTFOUND/SYSCAT.TABLES, restart persistence exact
  2|PEARS|8;3|PLUMS|7;4|FIGS|3. ALL PASS create and reopen.
- Gateway host client (db2/tests/db2_client.py) against
  Db2NoSqlGateway: all PASS including MQCONN on same gateway,
  unknown table -204/42704.
- Live TK5/Hercules DBTEST ALL PASS (evidence-dbtest.txt),
  DB2CMD370 normal completion, persistence after gateway restart
  2|PEARS|7;3|PLUMS|7;4|FIGS|3.

Semantics vs direct Rexx/SQL SQLite: DB2 flavour adds FETCH
FIRST, SYSCAT, special registers, schema qualification, type
spelling translation; NoSQLServer parses SQL itself and SQLite
is storage (native prepared batches), not the SQL interpreter.
Errors arrive as NoSQLServer error names mapped to SQLCODE in
the gateway. Transaction commit is queued-sequential, not one
SQLite transaction; a failing statement mid-commit leaves
earlier ones applied (named limit). Direct Db2Gateway remains
fallback.
