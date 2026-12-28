# NoSQLServer JDBC bridge v0.1

Architecture: **Tom Dyer**. Implementation: Muse (Meta), 28 Dec 2026.

A JDBC-shaped front door over NoSQLServer personalities, in ooRexx
first, with a thin Java `java.sql` driver delegating to it through
BSF4ooRexx (Rene Flatscher's ooRexx–Java bridge — see "Java side").

```rexx
conn = .DriverManager~getConnection("jdbc:nosql:db2:///tmp/shop.db")
ps = conn~prepareStatement("INSERT INTO SHOP VALUES (?, ?, ?)")
ps~setInt(1, 1); ps~setString(2, "APPLES"); ps~setInt(3, 10)
ps~executeUpdate
rs = conn~createStatement~executeQuery("SELECT * FROM SHOP ORDER BY ID")
do while rs~next
  say rs~getInt("ID") rs~getString("NAME") rs~getInt("QTY")
end
conn~close
```

## Personalities

Chosen by URL subprotocol or `?personality=` (property wins):

| URL | Personality | Pretends to be |
| --- | --- | --- |
| `jdbc:nosql:db2:///path/file.db` | db2 (default) | DB2/LINUXX8664, SQL110570 (11.5), SYSIBM/SYSCAT |
| `jdbc:nosql:oracle:///path/file.db` | oracle | Oracle Database 19c, DUAL, ORA- errors |
| `jdbc:nosql:postgres:///path/file.db` | postgres | PostgreSQL 16.2, pg_catalog, public schema |
| `jdbc:nosql:///path/file.db?personality=generic` | generic | NoSQLServer (no pretence) |

Other URL properties: `user`, `schema`, `catalog`, `mode=ro`
(read-only), `autocommit=false`, `engine=fallback|personality`.
`:memory:` works (backed by a private temp file, named in
`getWarnings()` — separate sqlite3 CLI processes cannot share an
in-memory database). Passwords are accepted and ignored: the store
is a local file and nothing authenticates. That is a limit, stated
here rather than pretended away.

The personality controls three things: SQL dialect translation,
`DatabaseMetaData` pretence, and error codes. It does **not**
control which engine actually ran — ask `conn~getEngineName()` /
`conn~getEngineKind()`, which always tell the truth.

## Engines (the seam, `src/NoSqlEngine.cls`)

1. **DB2 personality engine** (`db2-personality-sqlite`): the real
   `.NoSQLServerDB2Personality` over `.SQLiteWritableDatabaseEngine`
   from nosqlserver v0.94-dev5, loaded dynamically. Only serves the
   db2 personality — the DB2 personality must not be asked to
   pretend to be Oracle. Discovery: `NOSQLSERVER_SRC` (directory
   holding `NoSQLServer*.cls`), else `NOSQLSERVER_HOME/src`, else a
   `REXX_PATH` entry holding the personality. Its dependency
   packages (alchemy_objects, oorexx_crypto, runtime_reference,
   oorexx_foreign_runtime) must resolve via `REXX_PATH`, and the
   native `libnosqlsqlitewriter` must be on `LD_LIBRARY_PATH`
   before the interpreter starts.
2. **sqlite3 CLI fallback** (`fallback-sqlite3-cli`): durable
   SQLite file driven through the `sqlite3` command-line tool, with
   the personality translation layer in `NoSqlEngine.cls`. This is
   what runs standalone. If personality loading was attempted and
   failed, the connection's `getWarnings()` says why; the fallback
   never claims the personality ran. `NOSQL_JDBC_ENGINE=fallback`
   forces it; `=personality` makes failure an error instead.

Fallback transactions are buffered and replayed: mutations inside a
transaction are validated (real errors, real update counts) by
replaying queue + statement under `BEGIN..ROLLBACK`, commit replays
under `BEGIN..COMMIT`, queries replay the queue first so
read-your-writes holds. On the personality engine, queued mutations
report update count 0 until commit and queries do not see
uncommitted rows (the personality's own transaction semantics) —
named difference, not hidden.

## ooRexx API (`src/Jdbc.cls`)

`.DriverManager~getConnection(url[, user[, password]])`, `.Driver`,
`.Connection` (`prepareStatement`, `createStatement`,
`setAutoCommit`/`commit`/`rollback`, `getMetaData`, `nativeSQL`,
catalog/schema, read-only, isolation level stored-not-enforced,
`close`/`isClosed`/`isValid`), `.Statement` and
`.PreparedStatement` (`?` parameters, `setString`/`setInt`/
`setLong`/`setDouble`/`setBoolean`/`setDate`/`setTimestamp`/
`setNull`/`setObject`, `executeQuery`/`executeUpdate`/`execute`,
batch, `getGeneratedKeys`, `setMaxRows`), `.ResultSet` (materialised,
scrollable: `next`/`first`/`last`/`absolute`/`previous`,
`getString`/`getInt`/`getLong`/`getDouble`/`getBoolean`/
`getObject` by index or label, `wasNull`, `findColumn`),
`.ResultSetMetaData` (names, personality type names and
`java.sql.Types` codes), `.DatabaseMetaData` (product pretence,
`getTables`/`getColumns`/`getPrimaryKeys`/`getSchemas`/
`getCatalogs`/`getTableTypes`/`getTypeInfo`, capability answers),
`.SQLException`, `.Types`.

SQL NULL comes back as `.nil` (`getString` on NULL returns `.nil`;
`getInt` returns 0 with `wasNull` true, as JDBC specifies).

### Errors

Errors raise `SYNTAX 98.900` carrying a `.SQLException` in
`ADDITIONAL[2]` (message text in `ADDITIONAL[1]`, so uncaught
errors still print readably). The connection also remembers it as
`conn~getLastError()`.

```rexx
signal on syntax name sqlError
  ... jdbc calls ...
sqlError:
  ex = condition("O")["ADDITIONAL"][2]
  say ex~getErrorCode ex~getSQLState ex~getMessage
```

Vendor mapping, by personality (examples):

| Condition | DB2 | Oracle | Postgres |
| --- | --- | --- | --- |
| unknown table | -204 / 42704 | ORA-00942 (942) | 42P01 |
| unknown column | -206 / 42703 | ORA-00904 (904) | 42703 |
| duplicate key | -803 / 23505 | ORA-00001 (1) | 23505 |
| NOT NULL | -407 / 23502 | ORA-01400 (1400) | 23502 |
| already exists | -601 / 42710 | ORA-00955 (955) | 42P07 |
| syntax | -104 / 42601 | ORA-00900 (900) | 42601 |
| unbound parameter | -313 / 07001 | ORA-01008 (1008) | 07001 |
| closed | -900 / 08003 | 17008 / 08003 | 08003 |

### Dialect translation (fallback engine)

DB2: `SYSIBM.SYSDUMMY1`, `CURRENT DATE/TIME/TIMESTAMP/USER/SERVER/
SCHEMA`, `SYSCAT.TABLES`, `SYSCAT.COLUMNS`, `FETCH FIRST n ROWS
ONLY`, `OFFSET .. FETCH NEXT ..`, schema-qualified names, trailing
`WITH UR/CS/RS/RR`. Oracle: `FROM DUAL`, `SYSDATE`, `SYSTIMESTAMP`,
`USER`, `NVL`, `VARCHAR2`, `NUMBER`, `ROWNUM <= n`. Postgres:
`pg_catalog.pg_tables`, `information_schema.tables/columns`,
`SERIAL`, `ILIKE`, `::type` casts, `NOW()`, `CURRENT_USER`.
Anything else passes through to SQLite, whose SQL is the floor:
this is a personality layer, not a reimplementation of DB2, Oracle
or Postgres. Sequences, PL/SQL, stored procedures
(`prepareCall` raises UNSUPPORTED), savepoints (likewise), and
vendor functions beyond the list above are **not** implemented.

## Java side (`java/`)

Thin `java.sql` driver (`NoSqlDriver`, `NoSqlConnection`,
`NoSqlStatement`, `NoSqlPreparedStatement`, `NoSqlResultSet`,
`NoSqlResultSetMetaData`, `NoSqlDatabaseMetaData`) delegating to
the ooRexx front door through the `RexxBridge` seam.
`META-INF/services/java.sql.Driver` registers it for
`DriverManager` auto-loading.

Transport is **BSF4ooRexx, Rene Flatscher's ooRexx–Java bridge**
(estate witness packages `jdorfx_bsf_estate_witness_v0.1-dev2` and
`jdorfx_bsf_qualification_v0.1` record its standing; no usable
bridge jar was in the estate when this was written). `RexxBridge`
reaches Apache BSF by reflection only, so the Java sources compile
without the BSF4ooRexx jar; at runtime without it, `connect` fails
with a named `SQLException` (SQLSTATE 08001) instead of pretending.

**Named limit: the Java side was written on a box with no JDK. It
has never been compiled or executed.** It was syntax-checked by eye
and by brace/paren/string balance only. The Rexx snippets inside
`RexxBridge` are a specification to witness against a real
BSF4ooRexx, not proven code.

Compile (with a JDK; BSF4ooRexx jar only needed at runtime):

```sh
cd java
mkdir -p build
javac -d build $(find src/main/java -name '*.java')
cp -r src/main/resources/* build/
jar --create --file nosql-jdbc-0.1.jar -C build .
# run with BSF4ooRexx + ooRexx on the classpath/library path and
# this package's src/ on REXX_PATH so Jdbc.cls resolves:
REXX_PATH=/path/to/nosql-jdbc/src:$REXX_PATH \
  java -cp nosql-jdbc-0.1.jar:/path/to/bsf4oorexx.jar YourApp
```

```java
Connection c = DriverManager.getConnection("jdbc:nosql:db2:///tmp/shop.db");
PreparedStatement ps = c.prepareStatement("INSERT INTO SHOP VALUES (?, ?, ?)");
ps.setInt(1, 1); ps.setString(2, "APPLES"); ps.setInt(3, 10);
ps.executeUpdate();
```

## Tests and demo

```sh
tests/run_tests.sh     # 121 checks: every personality, DDL/DML,
                       # prepared params, metadata, transactions,
                       # error codes, batch, close semantics
REXX_PATH=src:$REXX_PATH rexx demo.rex
```

`run_tests.sh` finds ooRexx via `$REXX`, an estate-local build, or
PATH, and preserves a caller `REXX_PATH` (estate dependency
packages for the personality engine). To witness the personality
engine: set `NOSQLSERVER_SRC` (or `NOSQLSERVER_HOME`), put the
dependency packages on `REXX_PATH`, put `libnosqlsqlitewriter` on
`LD_LIBRARY_PATH`, and rerun — the suite prints which engine ran
and adjusts the few checks whose semantics legitimately differ.

Witnessed 28 Dec 2026: fallback 121/121; DB2 personality engine
117/117 (4 fallback-only checks skipped: WITH UR, read-your-writes
in transaction, getPrimaryKeys, generated keys) against
nosqlserver v0.94-dev5 sources with alchemy_objects v0.8 and
oorexx_crypto v0.8.3 on REXX_PATH — the exact estate dependency
set in nosqlserver's integration.json (crypto v0.8.6,
runtime_reference, foreign runtime) was not re-witnessed here.

## Limits, named

- Java side uncompiled/unrun (no JDK where written); BSF4ooRexx
  transport unwitnessed.
- Fallback dialect layer is a translation subset over SQLite, not
  DB2/Oracle/Postgres. `USER` as a column name breaks under the
  Oracle personality (it is translated to the user literal).
- One CLI process per statement on the fallback: no server, no
  concurrent-connection locking story beyond SQLite's file locks,
  no streaming result sets (materialised), query timeout and fetch
  size accepted but not enforced, isolation levels stored not
  enforced, passwords ignored.
- Personality engine: queued-transaction update counts and
  read-your-writes differ (above); catalog column metadata comes
  from SYSCAT projections.
- `getGeneratedKeys` returns the SQLite rowid; on the personality
  engine it may be empty.
- No CallableStatement, savepoints, LOB streaming, Array/Struct,
  or updatable result sets; unsupported calls raise named errors
  rather than silently doing nothing.

## Layout

```
src/Jdbc.cls          ooRexx front door
src/NoSqlEngine.cls   engine seam, fallback, personality adapter
tests/run_tests.rex   test suite (121 checks)
tests/run_tests.sh    runner
demo.rex              one-page demo, three personalities
java/                 java.sql driver + RexxBridge seam
integration.json      autobuild integration, publish tree
                      packages/nosql_jdbc_bridge_v0.1
```
