# DB2 for MVS 3.8 — the database it never had, via Rexx/SQL SQLite

Architecture: Tom Dyer. Code: Muse. MAS origin: ChatGPT
(mvs_alchemy_services, the crossing and the reserved DB2 opcode
range). Clean room: DB2 call shapes, SQLCA layout and SQLCODEs from
public documentation generally; no IBM code.

MVS 3.8 never had DB2. This does not manufacture a database engine.
SQL executes host-side in SQLite through Rexx/SQL, bound via the
estate backend `oorexx_rexxsql_backend_v0.1.1`
(`RexxSqlSqliteSession` over `librexxsql.so` — Mark Hessling's
Rexx/SQL 2.6B3 plus Alchemy patches, native library loaded the
estate Foreign Runtime way; engine settled by Tom/Claude). Tables
persist in a SQLite file (WAL) across gateway restarts and are
reachable from any ooRexx program on the host — the same tables
MVS sees. Build: `deps/rexxsql/tools/build_rexxsql.sh` (needs
sqlite3.h; witness built against system libsqlite3 3.45.1 with a
minimal declarations header, noted in deps).

## Pieces

- `host/Db2Gateway.cls` — DB2 personality on the MAS wire,
  subclassing the MQ gateway: MQ ops 4112–4121 and legacy queue ops
  4096–4100 inherited unchanged, DB2 ops 4368–4376 in the reserved
  1100–11FF range (offset so ChatGPT's generic DB ops 4352–4357
  stay free; those generic ops are not implemented here).
  `host/db2-gateway.rex PORT MQSTORE QMGR DBROOT LOCATION`.
- `mvs/DB370.asm` — guest library: `DBCONN(LOC48,SQLCA)` CONNECT TO,
  `DSNHLI(FUNC,SQLCA,SQL,SQLLEN,HANDLE,ROWBUF,ROWLEN)` with FUNC
  1 EXEC, 2 PREPARE, 3 OPEN, 4 FETCH, 5 CLOSE, 6 COMMIT,
  7 ROLLBACK; `DBDISC(SQLCA)`. SQLCA is the 136-byte DB2 layout
  (SQLCODE +12, SQLERRM +16/+18, SQLERRD(3) affected +104,
  SQLSTATE +131).
- `mvs/DB2CMD370.asm` — SPUFI-shaped batch: one SQL statement per
  SYSIN card, SQLCODE/SQLSTATE/affected/rows on SYSPRINT.
- `mvs/DBTEST.asm` — live test; `run_db2.py` assembles/links/runs
  on TK5 under Hercules (own DASD copy in `tk5/`, ports 3271/3506),
  then restarts the gateway and reads the table back host-side.
- `tests/db2_client.py` — host reference client/test.
- `deps/rexxsql/` — oorexx_rexxsql_backend_v0.1.1 src/tools/upstream
  as fetched from alchemy (estate code, not Muse's), plus built
  `build/librexxsql.so` for this host.

## SQLCODE mapping

0 success; +100 (02000) FETCH exhausted; −204 (42704) unknown
table; −104 (42601) parse error; −4743 (56038) unsupported;
−501 (24501) cursor not open; −514 (26501) cursor not prepared;
−30061 (08004) unknown location; −30081 (08001) transport broken;
−99999 (08003) no connection; −601 (42710) already exists; −803 (23505) constraint;
−206 (42703) unknown column; −901 (58004) other engine errors.
Message text rides in SQLERRM.

## Limits, named

- Literals only, no host variables or parameter markers yet.
- SQL text ≤1000 bytes; guest buffers ~2K; EXEC of SELECT returns
  all rows packed (`|` between values, `;` between rows, `~` NULL)
  so cursors are the row-at-a-time path.
- FETCH returns one packed row, not typed host fields.
- Statements are durable immediately (SQLite WAL) unless
  `EXEC 'BEGIN'` opens a SQLite transaction; COMMIT/ROLLBACK end it.
  DB2 isolation levels are not modelled.
- Loopback only, no wire authentication. One connection per
  address space. Gateway serves clients sequentially.
- Column types/DDL are SQLite's (INTEGER, VARCHAR affinity etc.);
  DB2-only syntax (FETCH FIRST, SYSCAT, special registers) is not
  translated. Result column order in packed rows is alphabetical
  by column name (Rexx/SQL row is a directory).
