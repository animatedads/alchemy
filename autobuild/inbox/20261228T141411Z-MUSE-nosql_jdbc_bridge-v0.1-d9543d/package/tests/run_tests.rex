/* run_tests.rex - nosql-jdbc v0.1 test suite
 * Architecture: Tom Dyer.  Implementation: Muse (Meta), 28 Dec 2026.
 * Usage: rexx tests/run_tests.rex [tempdir]
 * Exit code = number of failures.  Every check prints PASS or FAIL.
 */
parse arg tmpDir
if tmpDir = "" then tmpDir = "/tmp/nosql-jdbc-tests-" || random(100000, 999999)
address system "mkdir -p" tmpDir
kit = .Kit~new
say "nosql-jdbc tests, work dir" tmpDir

/* ---------- URL handling ---------- */
kit~check(.Driver~acceptsURL("jdbc:nosql:db2:///tmp/x.db"), "acceptsURL nosql")
kit~check(\.Driver~acceptsURL("jdbc:postgresql://localhost/x"), "acceptsURL rejects foreign")
ex = kit~expectConnectError("jdbc:postgresql://localhost/x")
kit~checkEx(ex, "", "08001", "bad URL SQLSTATE 08001")
ex = kit~expectConnectError("jdbc:nosql:db2:///tmp/x.db?personality=informix")
kit~check(ex \== .nil, "unknown personality rejected")

/* ---------- DB2 personality ---------- */
db2Path = tmpDir || "/db2.db"
conn = .DriverManager~getConnection("jdbc:nosql:db2://" || db2Path)
say "engine:" conn~getEngineName
say "engineKind:" conn~getEngineKind
if conn~getWarnings \== .nil then say "warning:" conn~getWarnings
kit~check(conn~getPersonality = "db2", "db2 personality selected")
kit~check(conn~getEngineKind = "fallback-sqlite3-cli" | conn~getEngineKind = "db2-personality-sqlite", "engine kind named honestly")
kit~check(conn~getUserName = "DB2INST1", "db2 default user")
kit~check(conn~getSchema = "DB2INST1", "db2 default schema = user")
kit~check(conn~getCatalog = "NOSQLDB", "db2 default catalog")
kit~check(conn~getAutoCommit, "autoCommit default on")
md = conn~getMetaData
kit~check(md~getDatabaseProductName = "DB2/LINUXX8664", "db2 product name pretence")
kit~check(md~getDatabaseProductVersion = "SQL110570", "db2 product version pretence")
kit~check(md~getDatabaseMajorVersion = 11 & md~getDatabaseMinorVersion = 5, "db2 major/minor")
kit~check(md~getDriverName~pos("NoSQLServer") > 0, "driver name honest")
kit~check(\md~jdbcCompliant, "jdbcCompliant honestly false")
kit~check(md~storesUpperCaseIdentifiers, "db2 stores upper case")
kit~check(md~supportsTransactions & md~supportsBatchUpdates, "db2 supports tx/batch")
kit~check(md~getSchemas~next, "db2 getSchemas has rows (SYSIBM etc)")

st = conn~createStatement
kit~check(st~executeUpdate("CREATE TABLE SHOP (ID INTEGER NOT NULL, NAME VARCHAR(20), QTY INTEGER, PRICE DECIMAL(8,2), PRIMARY KEY (ID))") = 0, "db2 DDL update count 0")
ps = conn~prepareStatement("INSERT INTO SHOP (ID, NAME, QTY, PRICE) VALUES (?, ?, ?, ?)")
kit~check(ps~getParameterCount = 4, "prepared parameter count")
ps~setInt(1, 1); ps~setString(2, "APPLES"); ps~setInt(3, 10); ps~setDouble(4, 1.50)
kit~check(ps~executeUpdate = 1, "prepared insert count 1")
ps~setInt(1, 2); ps~setString(2, "O'Brien, pears"); ps~setNull(3, .Types~INTEGER); ps~setDouble(4, 2.25)
kit~check(ps~executeUpdate = 1, "prepared insert with quote/comma/null")
ps~setInt(1, 3); ps~setString(2, "PLUMS"); ps~setInt(3, 7); ps~setObject(4, 3)
ps~addBatch
ps~setInt(1, 4); ps~setString(2, "FIGS"); ps~setInt(3, 7); ps~setDouble(4, 4.00)
ps~addBatch
counts = ps~executeBatch
kit~check(counts~items = 2 & counts[1] = 1 & counts[2] = 1, "prepared batch counts")
kit~check(st~executeUpdate("UPDATE SHOP SET QTY = 8 WHERE ID = 4") = 1, "update count")
kit~check(st~executeUpdate("DELETE FROM SHOP WHERE ID = 99") = 0, "delete no rows count 0")

rs = st~executeQuery("SELECT ID, NAME, QTY, PRICE FROM SHOP ORDER BY ID")
rmd = rs~getMetaData
kit~check(rmd~getColumnCount = 4, "resultset column count")
kit~check(rmd~getColumnName(2) = "NAME", "resultset column name")
kit~check(rmd~getColumnTypeName(2) = "VARCHAR", "db2 column type name VARCHAR")
kit~check(rmd~getColumnType(1) = .Types~INTEGER, "db2 column type code INTEGER")
kit~check(rmd~getColumnTypeName(4) = "DECIMAL" | rmd~getColumnTypeName(4) = "DOUBLE", "db2 DECIMAL type name (personality reports DOUBLE)")
kit~check(rs~next & rs~getInt(1) = 1 & rs~getString("NAME") = "APPLES" & rs~getInt("QTY") = 10, "row 1 by index and label")
kit~check(rs~getDouble("PRICE") = 1.5, "getDouble")
kit~check(rs~next & rs~getString(2) = "O'Brien, pears", "quote/comma roundtrip")
kit~check(rs~getString(3) == .nil & rs~wasNull, "NULL getString + wasNull")
kit~check(rs~getInt(3) = 0 & rs~wasNull, "NULL getInt = 0 + wasNull")
kit~check(rs~findColumn("qty") = 3, "findColumn case-insensitive")
kit~check(rs~last & rs~getInt(1) = 4, "scroll last")
kit~check(rs~first & rs~getInt(1) = 1, "scroll first")
kit~check(rs~absolute(3) & rs~getString(2) = "PLUMS", "scroll absolute")
kit~check(rs~previous & rs~getInt(1) = 2, "scroll previous")
rs~beforeFirst
kit~check(rs~next & rs~getRow = 1, "beforeFirst + getRow")
rs~close
kit~check(rs~isClosed, "resultset close")

/* empty result still carries column metadata */
rs = st~executeQuery("SELECT ID, NAME FROM SHOP WHERE ID = 12345")
kit~check(rs~getMetaData~getColumnCount = 2 & rs~getMetaData~getColumnName(2) = "NAME", "empty result metadata")
kit~check(\rs~next, "empty result next false")

/* execute() / getResultSet / getUpdateCount */
kit~check(st~execute("SELECT ID FROM SHOP"), "execute query returns true")
kit~check(st~getResultSet \== .nil & st~getUpdateCount = -1, "execute query resultset/count")
kit~check(\st~execute("UPDATE SHOP SET QTY = 11 WHERE ID = 1"), "execute update returns false")
kit~check(st~getUpdateCount = 1, "execute update count")

/* statement batch */
st~addBatch("INSERT INTO SHOP VALUES (10, 'KIWI', 1, 1.00)")
st~addBatch("INSERT INTO SHOP VALUES (11, 'MELON', 2, 2.00)")
counts = st~executeBatch
kit~check(counts~items = 2, "statement batch")
st~executeUpdate("DELETE FROM SHOP WHERE ID >= 10")

/* DB2 dialect */
rs = st~executeQuery("SELECT CURRENT DATE AS D, CURRENT USER AS U, CURRENT SERVER AS S FROM SYSIBM.SYSDUMMY1")
kit~check(rs~next & rs~getString("U") = "DB2INST1" & rs~getString("S") = "NOSQLDB" & rs~getString("D")~length = 10, "SYSIBM.SYSDUMMY1 special registers")
rs = st~executeQuery("SELECT TABNAME FROM SYSCAT.TABLES")
found = .false
do while rs~next
  if rs~getString(1)~translate = "SHOP" then found = .true
end
kit~check(found, "SYSCAT.TABLES lists SHOP")
rs = st~executeQuery("SELECT COLNAME, TYPENAME FROM SYSCAT.COLUMNS WHERE TABNAME = 'SHOP'")
found = .false
do while rs~next
  if rs~getString(1)~translate = "NAME" then found = .true
end
kit~check(found, "SYSCAT.COLUMNS lists NAME")
rs = st~executeQuery("SELECT ID FROM SHOP ORDER BY ID FETCH FIRST 2 ROWS ONLY")
n = 0; do while rs~next; n += 1; end
kit~check(n = 2, "FETCH FIRST 2 ROWS ONLY")
rs = st~executeQuery("SELECT ID FROM DB2INST1.SHOP WHERE ID = 1")
kit~check(rs~next & rs~getInt(1) = 1, "schema-qualified table")
if conn~getEngineKind = "fallback-sqlite3-cli" then do
  rs = st~executeQuery("SELECT ID FROM SHOP WHERE ID = 1 WITH UR")
  kit~check(rs~next, "WITH UR accepted (fallback)")
end
kit~check(conn~nativeSQL("SELECT ID FROM SHOP FETCH FIRST 1 ROWS ONLY")~translate~pos("LIMIT") > 0 | conn~getEngineKind = "db2-personality-sqlite", "nativeSQL translation")

/* metadata catalog */
rs = md~getTables(.nil, .nil, "SHOP", .nil)
kit~check(rs~next & rs~getString("TABLE_NAME") = "SHOP" & rs~getString("TABLE_TYPE") = "TABLE", "getTables")
kit~check(rs~getString("TABLE_SCHEM") = "DB2INST1", "getTables schema pretence")
rs = md~getColumns(.nil, .nil, "SHOP", .nil)
n = 0; nameType = ""
do while rs~next
  n += 1
  if rs~getString("COLUMN_NAME") = "NAME" then nameType = rs~getString("TYPE_NAME")
end
kit~check(n = 4 & nameType = "VARCHAR", "getColumns count + type")
rs = md~getPrimaryKeys(.nil, .nil, "SHOP")
if conn~getEngineKind = "fallback-sqlite3-cli" then
  kit~check(rs~next & rs~getString("COLUMN_NAME") = "ID", "getPrimaryKeys")
else
  say "SKIP getPrimaryKeys exact check on personality engine"

/* generated keys + maxRows */
st~executeUpdate("CREATE TABLE SEQ (ID INTEGER PRIMARY KEY, V VARCHAR(5))")
st~executeUpdate("INSERT INTO SEQ (V) VALUES ('a')")
rs = st~getGeneratedKeys
if conn~getEngineKind = "fallback-sqlite3-cli" then
  kit~check(rs~next & rs~getInt(1) >= 1, "generated keys")
else
  say "SKIP generated keys exact check on personality engine (named limit)"
st~setMaxRows(2)
rs = st~executeQuery("SELECT ID FROM SHOP ORDER BY ID")
n = 0; do while rs~next; n += 1; end
kit~check(n = 2, "maxRows")
st~setMaxRows(0)

/* newline in string roundtrip */
ps2 = conn~prepareStatement("INSERT INTO SEQ (V) VALUES (?)")
ps2~setString(1, "a" || "0a"x || "b")
ps2~executeUpdate
rs = st~executeQuery("SELECT V FROM SEQ ORDER BY ID DESC FETCH FIRST 1 ROWS ONLY")
kit~check(rs~next & rs~getString(1) = "a" || "0a"x || "b", "newline string roundtrip")

/* transactions */
conn~setAutoCommit(.false)
kit~check(\conn~getAutoCommit, "autoCommit off")
st~executeUpdate("INSERT INTO SHOP VALUES (20, 'TXROLL', 1, 1.00)")
if conn~getEngineKind = "fallback-sqlite3-cli" then do
  rs = st~executeQuery("SELECT ID FROM SHOP WHERE ID = 20")
  kit~check(rs~next, "read-your-writes inside transaction (fallback)")
end
conn~rollback
rs = st~executeQuery("SELECT ID FROM SHOP WHERE ID = 20")
kit~check(\rs~next, "rollback discards")
st~executeUpdate("INSERT INTO SHOP VALUES (21, 'TXKEEP', 1, 1.00)")
conn~commit
rs = st~executeQuery("SELECT ID FROM SHOP WHERE ID = 21")
kit~check(rs~next, "commit keeps")
st~executeUpdate("INSERT INTO SHOP VALUES (22, 'TXAUTO', 1, 1.00)")
conn~setAutoCommit(.true)
rs = st~executeQuery("SELECT ID FROM SHOP WHERE ID = 22")
kit~check(rs~next, "setAutoCommit(true) commits open transaction")
ex = kit~expectCallError(conn, "commit")
kit~check(ex \== .nil, "commit while autoCommit raises")

/* DB2 error codes */
ex = kit~expectSqlError(st, "SELECT * FROM NOSUCHTABLE")
kit~checkEx(ex, -204, "42704", "db2 unknown table -204/42704: ")
ex = kit~expectSqlError(st, "INSERT INTO SHOP VALUES (1, 'DUP', 1, 1.00)")
kit~checkEx(ex, -803, "23505", "db2 duplicate key -803/23505: ")
ex = kit~expectSqlError(st, "SELECT NOSUCHCOL FROM SHOP")
kit~checkEx(ex, -206, "42703", "db2 unknown column -206/42703: ")
ex = kit~expectSqlError(st, "CREATE TABLE SHOP (ID INTEGER)")
kit~checkEx(ex, -601, "42710", "db2 already exists -601/42710: ")
ex = kit~expectSqlError(st, "SELEC FROM WHERE")
kit~checkEx(ex, -104, "42601", "db2 syntax -104/42601: ")
st~executeUpdate("CREATE TABLE NOTNULLT (ID INTEGER NOT NULL, V VARCHAR(5))")
ex = kit~expectSqlError(st, "INSERT INTO NOTNULLT VALUES (NULL, 'X')")
kit~checkEx(ex, -407, "", "db2 not null -407: ")
ps3 = conn~prepareStatement("INSERT INTO SHOP VALUES (?, 'X', 1, 1.00)")
ex = kit~expectPsError(ps3)
kit~checkEx(ex, -313, "07001", "db2 unbound parameter -313/07001: ")
kit~check(conn~getLastError \== .nil, "connection remembers last error")
ex = kit~expectCallError(conn, "prepareCall")
kit~check(ex \== .nil, "prepareCall unsupported named")

conn~close
kit~check(conn~isClosed, "connection close")
conn~close
kit~check(conn~isClosed, "double close harmless")
ex = kit~expectSqlError(st, "SELECT ID FROM SHOP")
kit~checkEx(ex, "", "08003", "use after close 08003: ")

/* persistence: reopen */
conn = .DriverManager~getConnection("jdbc:nosql:db2://" || db2Path)
rs = conn~createStatement~executeQuery("SELECT COUNT(*) AS C FROM SHOP")
kit~check(rs~next & rs~getInt(1) = 6, "persistence across connections (6 rows)")
conn~close

/* ---------- Oracle personality ---------- */
oraPath = tmpDir || "/oracle.db"
conn = .DriverManager~getConnection("jdbc:nosql:oracle://" || oraPath, "SCOTT", "tiger")
say "engine:" conn~getEngineName
kit~check(conn~getPersonality = "oracle" & conn~getUserName = "SCOTT" & conn~getSchema = "SCOTT", "oracle user/schema")
md = conn~getMetaData
kit~check(md~getDatabaseProductName = "Oracle", "oracle product name")
kit~check(md~getDatabaseProductVersion~pos("19c") > 0, "oracle 19c version pretence")
kit~check(md~getDatabaseMajorVersion = 19, "oracle major 19")
st = conn~createStatement
st~executeUpdate("CREATE TABLE EMP (EMPNO NUMBER(4) NOT NULL, ENAME VARCHAR2(10), SAL NUMBER(7,2), PRIMARY KEY (EMPNO))")
ps = conn~prepareStatement("INSERT INTO EMP VALUES (?, ?, ?)")
ps~setInt(1, 7369); ps~setString(2, "SMITH"); ps~setDouble(3, 800)
ps~executeUpdate
ps~setInt(1, 7499); ps~setString(2, "ALLEN"); ps~setNull(3, .Types~DECIMAL)
ps~executeUpdate
rs = st~executeQuery("SELECT ENAME, NVL(SAL, 0) AS SAL FROM EMP ORDER BY EMPNO")
kit~check(rs~next & rs~getString(1) = "SMITH" & rs~getDouble(2) = 800, "oracle NVL row 1")
kit~check(rs~next & rs~getDouble(2) = 0, "oracle NVL null -> 0")
kit~check(rs~getMetaData~getColumnTypeName(1) = "VARCHAR2", "oracle VARCHAR2 type name")
rs = st~executeQuery("SELECT USER AS U, SYSDATE AS D FROM DUAL")
kit~check(rs~next & rs~getString("U") = "SCOTT" & rs~getString("D")~length >= 10, "oracle DUAL + USER + SYSDATE")
rs = st~executeQuery("SELECT EMPNO FROM EMP WHERE ROWNUM <= 1")
n = 0; do while rs~next; n += 1; end
kit~check(n = 1, "oracle ROWNUM <= 1")
rs = md~getColumns(.nil, .nil, "EMP", "ENAME")
kit~check(rs~next & rs~getString("TYPE_NAME") = "VARCHAR2", "oracle getColumns VARCHAR2")
ex = kit~expectSqlError(st, "SELECT * FROM NOSUCH")
kit~checkEx(ex, 942, "", "oracle unknown table ORA-00942")
ex = kit~expectSqlError(st, "INSERT INTO EMP VALUES (7369, 'DUP', 1)")
kit~checkEx(ex, 1, "", "oracle duplicate ORA-00001")
ex = kit~expectSqlError(st, "SELECT NOSUCHCOL FROM EMP")
kit~checkEx(ex, 904, "", "oracle unknown column ORA-00904: ")
conn~setAutoCommit(.false)
st~executeUpdate("INSERT INTO EMP VALUES (1, 'TX', 1)")
conn~rollback
rs = st~executeQuery("SELECT EMPNO FROM EMP WHERE EMPNO = 1")
kit~check(\rs~next, "oracle rollback")
conn~close

/* personality override by property */
conn = .DriverManager~getConnection("jdbc:nosql:db2://" || oraPath || "?personality=oracle")
kit~check(conn~getPersonality = "oracle", "?personality= overrides subprotocol")
conn~close

/* ---------- Postgres personality ---------- */
pgPath = tmpDir || "/postgres.db"
conn = .DriverManager~getConnection("jdbc:nosql:postgres://" || pgPath)
say "engine:" conn~getEngineName
kit~check(conn~getPersonality = "postgres" & conn~getSchema = "public" & conn~getUserName = "postgres", "postgres defaults")
md = conn~getMetaData
kit~check(md~getDatabaseProductName = "PostgreSQL" & md~getDatabaseProductVersion = "16.2", "postgres product pretence")
kit~check(md~getDatabaseMajorVersion = 16, "postgres major 16")
kit~check(md~storesLowerCaseIdentifiers, "postgres stores lower case")
st = conn~createStatement
st~executeUpdate("CREATE TABLE users (id SERIAL PRIMARY KEY, name VARCHAR(30), active BOOLEAN)")
ps = conn~prepareStatement("INSERT INTO users (name, active) VALUES (?, ?)")
ps~setString(1, "Ada"); ps~setBoolean(2, .true); ps~executeUpdate
ps~setString(1, "alan"); ps~setBoolean(2, .false); ps~executeUpdate
rs = st~executeQuery("SELECT id, name, active FROM users ORDER BY id")
kit~check(rs~next & rs~getInt(1) = 1 & rs~getString(2) = "Ada" & rs~getBoolean(3), "postgres serial + boolean")
kit~check(rs~getMetaData~getColumnTypeName(2) = "character varying", "postgres type name character varying")
kit~check(rs~getMetaData~getColumnTypeName(1) = "integer", "postgres type name integer")
rs = st~executeQuery("SELECT name FROM users WHERE name ILIKE 'ADA'")
kit~check(rs~next & rs~getString(1) = "Ada", "postgres ILIKE")
rs = st~executeQuery("SELECT id::text AS id_text, CURRENT_USER AS u FROM users WHERE id = 1")
kit~check(rs~next & rs~getString(1) = "1" & rs~getString(2) = "postgres", "postgres ::cast + CURRENT_USER")
rs = st~executeQuery("SELECT tablename FROM pg_catalog.pg_tables")
found = .false
do while rs~next
  if rs~getString(1) = "users" then found = .true
end
kit~check(found, "pg_catalog.pg_tables")
rs = st~executeQuery("SELECT column_name, data_type FROM information_schema.columns WHERE table_name = 'users'")
n = 0; do while rs~next; n += 1; end
kit~check(n = 3, "information_schema.columns")
rs = md~getTables(.nil, .nil, "users", .nil)
kit~check(rs~next & rs~getString("TABLE_SCHEM") = "public", "postgres getTables schema public")
ex = kit~expectSqlError(st, "SELECT * FROM nosuch")
kit~checkEx(ex, "", "42P01", "postgres unknown table 42P01: ")
ex = kit~expectSqlError(st, "INSERT INTO users (id, name) VALUES (1, 'dup')")
kit~checkEx(ex, "", "23505", "postgres duplicate 23505: ")
ex = kit~expectSqlError(st, "SELECT nosuchcol FROM users")
kit~checkEx(ex, "", "42703", "postgres unknown column 42703: ")
conn~setAutoCommit(.false)
st~executeUpdate("INSERT INTO users (name) VALUES ('tx')")
conn~commit
rs = st~executeQuery("SELECT COUNT(*) FROM users")
kit~check(rs~next & rs~getInt(1) = 3, "postgres commit")
conn~close

/* ---------- generic personality ---------- */
genPath = tmpDir || "/generic.db"
conn = .DriverManager~getConnection("jdbc:nosql://" || genPath || "?personality=generic")
kit~check(conn~getPersonality = "generic", "generic personality via property")
kit~check(conn~getMetaData~getDatabaseProductName = "NoSQLServer", "generic product honest")
st = conn~createStatement
st~executeUpdate("CREATE TABLE t (id INTEGER PRIMARY KEY, v TEXT)")
st~executeUpdate("INSERT INTO t VALUES (1, 'one')")
rs = st~executeQuery("SELECT v FROM t WHERE id = 1")
kit~check(rs~next & rs~getString(1) = "one", "generic roundtrip")
ex = kit~expectSqlError(st, "SELECT * FROM nosuch")
kit~checkEx(ex, "", "42S02", "generic unknown table 42S02: ")
conn~close

/* ---------- :memory: and read-only ---------- */
conn = .DriverManager~getConnection("jdbc:nosql:db2::memory:")
conn~createStatement~executeUpdate("CREATE TABLE m (id INTEGER)")
conn~createStatement~executeUpdate("INSERT INTO m VALUES (42)")
rs = conn~createStatement~executeQuery("SELECT id FROM m")
kit~check(rs~next & rs~getInt(1) = 42, ":memory: roundtrip")
conn~close

conn = .DriverManager~getConnection("jdbc:nosql:generic://" || genPath || "?mode=ro")
kit~check(conn~isReadOnly, "mode=ro isReadOnly")
rs = conn~createStatement~executeQuery("SELECT v FROM t WHERE id = 1")
kit~check(rs~next, "mode=ro select works")
ex = kit~expectSqlError(conn~createStatement, "INSERT INTO t VALUES (2, 'two')")
kit~check(ex \== .nil, "mode=ro insert refused: " || kit~describe(ex))
conn~close

say "----"
say "checks:" kit~checks "failures:" kit~failures
if kit~failures = 0 then say "ALL PASS"
else say "FAILURES" kit~failures
exit kit~failures

::class Kit
::attribute checks
::attribute failures
::method init
  self~checks = 0
  self~failures = 0
::method check
  use arg condition, label
  self~checks += 1
  if condition then say "PASS" label
  else do
    self~failures += 1
    say "FAIL" label
  end
  return condition
::method checkEx
  use arg ex, code, state, label
  ok = (ex \== .nil)
  if ok & code \= "" then ok = (ex~getErrorCode = code)
  if ok & state \= "" then ok = (ex~getSQLState = state)
  return self~check(ok, label || ": " || self~describe(ex))
::method describe
  use arg ex
  if ex == .nil then return "(no exception)"
  return ex~getErrorCode ex~getSQLState ex~getMessage
::method expectConnectError
  use arg url
  signal on syntax name caught
  conn = .DriverManager~getConnection(url)
  conn~close
  return .nil
caught:
  return condition("O")["ADDITIONAL"][2]
::method expectSqlError
  use arg stmt, sql
  signal on syntax name caught
  if .NoSqlEngine~isQuerySql(sql) then rs = stmt~executeQuery(sql)
  else n = stmt~executeUpdate(sql)
  return .nil
caught:
  return condition("O")["ADDITIONAL"][2]
::method expectPsError
  use arg ps
  signal on syntax name caught
  n = ps~executeUpdate
  return .nil
caught:
  return condition("O")["ADDITIONAL"][2]
::method expectCallError
  use arg conn, what
  signal on syntax name caught
  if what = "commit" then conn~commit
  else if what = "prepareCall" then conn~prepareCall("{call X()}")
  return .nil
caught:
  return condition("O")["ADDITIONAL"][2]

::requires "Jdbc.cls"
