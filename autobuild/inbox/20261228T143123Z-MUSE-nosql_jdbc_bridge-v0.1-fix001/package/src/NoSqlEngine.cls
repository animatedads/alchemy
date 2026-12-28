/* NoSqlEngine.cls - engine seam for the NoSQLServer JDBC bridge v0.1
 *
 * Architecture: Tom Dyer.  Implementation: Muse (Meta), 28 Dec 2026.
 *
 * Two engines sit behind one seam (.NoSqlEngine):
 *
 *   1. Db2PersonalityEngine - the real NoSQLServer DB2 personality
 *      (.NoSQLServerDB2Personality) over .SQLiteWritableDatabaseEngine,
 *      loaded dynamically when its sources and dependency packages are
 *      discoverable (NOSQLSERVER_SRC / NOSQLSERVER_HOME / REXX_PATH).
 *      Only used for the db2 personality: the personality is a DB2
 *      personality and must not be asked to pretend to be Oracle.
 *
 *   2. SqliteCliEngine - fallback durable engine driving the sqlite3
 *      CLI, with a personality translation layer (DB2 / Oracle /
 *      Postgres / generic spellings) in this file.  This is what runs
 *      standalone, with no estate packages present.
 *
 * The engine in use is always named (engineName / engineKind).  The
 * fallback never claims the DB2 personality ran; if personality
 * loading was attempted and failed, loadWarning says why.
 *
 * Result contract (a .Directory):
 *   STATUS      "SUCCESS" | "ERROR"
 *   CATEGORY    error category (UNKNOWN_TABLE, DUPLICATE_KEY, ...)
 *   MESSAGE     raw engine message
 *   OBJECT      offending object name if known, else ""
 *   COLUMNS     .Array of .Directory(NAME, TYPE)   (queries)
 *   ROWS        .Array of .Array of values (.nil = SQL NULL)
 *   UPDATECOUNT affected rows (updates; 0 for DDL)
 *   ISQUERY     .true if a result set was produced
 *   LASTROWID   last insert rowid if known, else .nil
 */

::class NoSqlEngine public
::attribute personality
::attribute dbPath
::attribute user
::attribute schema
::attribute catalog
::attribute engineName
::attribute engineKind
::attribute loadWarning
::attribute autoCommit
::attribute closed
::attribute readOnly

::method init
  use arg info
  self~personality = info["PERSONALITY"]
  self~dbPath = info["PATH"]
  self~user = info["USER"]
  self~schema = info["SCHEMA"]
  self~catalog = info["CATALOG"]
  self~readOnly = info["READONLY"]
  self~autoCommit = .true
  self~closed = .false
  self~loadWarning = ""
  self~engineName = "abstract NoSqlEngine"
  self~engineKind = "abstract"

/* ---- factory ---------------------------------------------------- */
::method open class
  use arg info
  forced = value("NOSQL_JDBC_ENGINE", , "ENVIRONMENT")~strip~translate
  if info~hasIndex("ENGINE") then forced = info["ENGINE"]~string~strip~translate
  if forced = "FALLBACK" | forced = "SQLITE3-CLI" then ,
    return .SqliteCliEngine~new(info)
  if info["PERSONALITY"] = "db2" then do
    attempt = .Db2PersonalityEngine~tryOpen(info)
    if attempt["ENGINE"] \== .nil then return attempt["ENGINE"]
    if forced = "PERSONALITY" then do
      err = .Directory~new
      err["STATUS"] = "ERROR"; err["CATEGORY"] = "UNSUPPORTED"
      err["MESSAGE"] = "NOSQL_JDBC_ENGINE=personality but DB2 personality not loadable: " || attempt["WARNING"]
      err["OBJECT"] = ""
      return err
    end
    engine = .SqliteCliEngine~new(info)
    if attempt["WARNING"] \= "" then engine~loadWarning = attempt["WARNING"]
    return engine
  end
  if forced = "PERSONALITY" then do
    err = .Directory~new
    err["STATUS"] = "ERROR"; err["CATEGORY"] = "UNSUPPORTED"
    err["MESSAGE"] = "DB2 personality engine only serves the db2 personality, not " || info["PERSONALITY"]
    err["OBJECT"] = ""
    return err
  end
  return .SqliteCliEngine~new(info)

/* ---- result helpers --------------------------------------------- */
::method okResult class
  use arg columns, rows, updateCount, isQuery, lastRowId = .nil
  r = .Directory~new
  r["STATUS"] = "SUCCESS"; r["CATEGORY"] = ""; r["MESSAGE"] = ""
  r["OBJECT"] = ""; r["COLUMNS"] = columns; r["ROWS"] = rows
  r["UPDATECOUNT"] = updateCount; r["ISQUERY"] = isQuery
  r["LASTROWID"] = lastRowId
  return r

::method errorResult class
  use arg category, message, objectName = ""
  r = .Directory~new
  r["STATUS"] = "ERROR"; r["CATEGORY"] = category
  r["MESSAGE"] = message; r["OBJECT"] = objectName
  r["COLUMNS"] = .Array~new; r["ROWS"] = .Array~new
  r["UPDATECOUNT"] = -1; r["ISQUERY"] = .false; r["LASTROWID"] = .nil
  return r

::method columnDir class
  use arg name, typeName = ""
  c = .Directory~new
  c["NAME"] = name; c["TYPE"] = typeName
  return c

/* Classify a raw SQLite / NoSQLServer message into a category and
   pull out the offending object name where the message carries one. */
::method classify class
  use arg raw
  msg = raw~string
  low = msg~translate("abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
  out = .Directory~new
  out["CATEGORY"] = "GENERAL"; out["OBJECT"] = ""
  select
    when low~pos("no such table:") > 0 then do
      out["CATEGORY"] = "UNKNOWN_TABLE"
      out["OBJECT"] = msg~substr(low~pos("no such table:") + 14)~strip~word(1)
    end
    when low~pos("table not found") > 0 then do
      out["CATEGORY"] = "UNKNOWN_TABLE"
      p = msg~pos(":")
      if p > 0 then out["OBJECT"] = msg~substr(p + 1)~strip~word(1)
    end
    when low~pos("no such column:") > 0 then do
      out["CATEGORY"] = "UNKNOWN_COLUMN"
      out["OBJECT"] = msg~substr(low~pos("no such column:") + 15)~strip~word(1)
    end
    when low~pos("unknown") > 0 & low~pos("column") > 0 then do
      out["CATEGORY"] = "UNKNOWN_COLUMN"
      p = msg~lastPos(":")
      if p > 0 then out["OBJECT"] = msg~substr(p + 1)~strip~word(1)
    end
    when low~pos("unique constraint failed") > 0 then do
      out["CATEGORY"] = "DUPLICATE_KEY"
      p = msg~pos(":")
      if p > 0 then out["OBJECT"] = msg~substr(p + 1)~strip~word(1)
    end
    when low~pos("primary key") > 0 & (low~pos("unique") > 0 | low~pos("duplicate") > 0) then
      out["CATEGORY"] = "DUPLICATE_KEY"
    when low~pos("not null constraint failed") > 0 then do
      out["CATEGORY"] = "NOT_NULL"
      p = msg~pos(":")
      if p > 0 then out["OBJECT"] = msg~substr(p + 1)~strip
    end
    when low~pos("foreign key constraint failed") > 0 then
      out["CATEGORY"] = "FK_VIOLATION"
    when low~pos("check constraint failed") > 0 then
      out["CATEGORY"] = "CHECK_VIOLATION"
    when low~pos("already exists") > 0 then do
      out["CATEGORY"] = "ALREADY_EXISTS"
      /* sqlite: "table X already exists" */
      w = msg~words
      do i = 1 to w - 2
        if msg~word(i + 1)~caselessEquals("already") then out["OBJECT"] = msg~word(i)
      end
    end
    when low~pos("syntax error") > 0 | low~pos("parse error") > 0 | ,
         low~pos("unrecognized token") > 0 | low~pos("incomplete input") > 0 then do
      out["CATEGORY"] = "SYNTAX"
      p = low~pos("near ")
      if p > 0 then out["OBJECT"] = msg~substr(p + 5)~strip~word(1)~strip( , '":;,')
    end
    when low~pos("readonly") > 0 | low~pos("read-only") > 0 | low~pos("read only") > 0 then
      out["CATEGORY"] = "READONLY"
    when low~pos("unable to open") > 0 | low~pos("no such file") > 0 | ,
         low~pos("not a database") > 0 | low~pos("disk") > 0 then
      out["CATEGORY"] = "IO"
    when low~pos("not implemented") > 0 | low~pos("not supported") > 0 | ,
         low~pos("unsupported") > 0 then
      out["CATEGORY"] = "UNSUPPORTED"
    when low~pos("constraint") > 0 then
      out["CATEGORY"] = "CONSTRAINT"
    otherwise nop
  end
  return out

/* First keyword of a statement, uppercased. */
::method statementKind class
  use arg sql
  s = sql~strip
  do while s~startsWith("(")
    s = s~substr(2)~strip
  end
  return s~word(1)~translate~strip( , ";")

::method isQuerySql class
  use arg sql
  kind = self~statementKind(sql)
  return "SELECT WITH VALUES PRAGMA EXPLAIN"~wordPos(kind) > 0

/* Column names guessed from a SELECT list.  Only a fallback for
   empty results / engines that do not report column metadata;
   the sqlite3 engine normally gets real names from PRAGMA. */
::method parseSelectColumns class
  use arg sql
  cols = .Array~new
  up = sql~translate
  p = up~pos("SELECT ")
  if p = 0 then return cols
  rest = sql~substr(p + 7)~strip
  if rest~translate~startsWith("DISTINCT ") then rest = rest~substr(10)~strip
  /* cut at top-level FROM */
  depth = 0; cut = rest~length + 1; inQ = .false; i = 1
  do while i <= rest~length
    ch = rest~substr(i, 1)
    if ch = "'" then inQ = \inQ
    else if \inQ then do
      if ch = "(" then depth += 1
      else if ch = ")" then depth -= 1
      else if depth = 0 & rest~substr(i, 6)~caselessEquals(" FROM ") then do
        cut = i; leave
      end
    end
    i += 1
  end
  list = rest~left(cut - 1)
  items = self~splitTopLevel(list)
  n = 0
  do item over items
    n += 1
    name = self~selectItemName(item, n)
    cols~append(self~columnDir(name, ""))
  end
  return cols

::method selectItemName class
  use arg item, n
  s = item~strip
  up = s~translate
  p = up~lastPos(" AS ")
  if p > 0 then return s~substr(p + 4)~strip~strip( , '"[]`')
  /* trailing alias without AS: "expr alias" (only if expr is one word) */
  if s~words = 2 & s~pos("(") = 0 then return s~word(2)~strip( , '"[]`')
  if s~pos(".") > 0 & s~pos("(") = 0 & s~words = 1 then
    return s~substr(s~lastPos(".") + 1)~strip( , '"[]`')
  if s = "*" | s~endsWith(".*") then return "COLUMN" || n
  return s~strip( , '"[]`')

::method splitTopLevel class
  use arg text
  out = .Array~new
  depth = 0; inQ = .false; start = 1; i = 1
  do while i <= text~length
    ch = text~substr(i, 1)
    if ch = "'" then do
      if inQ & text~substr(i + 1, 1) = "'" then i += 1
      else inQ = \inQ
    end
    else if \inQ then do
      if ch = "(" then depth += 1
      else if ch = ")" then depth -= 1
      else if ch = "," & depth = 0 then do
        out~append(text~substr(start, i - start))
        start = i + 1
      end
    end
    i += 1
  end
  tail = text~substr(start)
  if tail~strip \= "" then out~append(tail)
  return out

/* ---- personality SQL translation (fallback engine) -------------- */
/* Split SQL into literal / non-literal segments so replacements
   never touch the inside of a quoted string. */
::method splitLiterals class
  use arg sql
  segs = .Array~new
  buf = ""; i = 1
  do while i <= sql~length
    ch = sql~substr(i, 1)
    if ch = "'" then do
      if buf \= "" then do
        d = .Directory~new; d["TEXT"] = buf; d["QUOTED"] = .false
        segs~append(d); buf = ""
      end
      lit = "'"; i += 1
      do while i <= sql~length
        c2 = sql~substr(i, 1)
        lit = lit || c2; i += 1
        if c2 = "'" then do
          if sql~substr(i, 1) = "'" then do; lit = lit || "'"; i += 1; end
          else leave
        end
      end
      d = .Directory~new; d["TEXT"] = lit; d["QUOTED"] = .true
      segs~append(d)
    end
    else do; buf = buf || ch; i += 1; end
  end
  if buf \= "" then do
    d = .Directory~new; d["TEXT"] = buf; d["QUOTED"] = .false
    segs~append(d)
  end
  return segs

::method replaceWordCI class
  use arg text, from, to
  out = ""; rest = text
  do forever
    p = rest~caselessPos(from)
    if p = 0 then do; out = out || rest; leave; end
    before = ""
    if p > 1 then before = rest~substr(p - 1, 1)
    afterPos = p + from~length
    after = ""
    if afterPos <= rest~length then after = rest~substr(afterPos, 1)
    wordChars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_$"
    if (before = "" | wordChars~pos(before) = 0) & ,
       (after = "" | wordChars~pos(after) = 0) then do
      out = out || rest~left(p - 1) || to
      rest = rest~substr(afterPos)
    end
    else do
      out = out || rest~left(p)
      rest = rest~substr(p + 1)
    end
  end
  return out

::method replaceAllCI class
  use arg text, from, to
  out = ""; rest = text
  do forever
    p = rest~caselessPos(from)
    if p = 0 then do; out = out || rest; leave; end
    out = out || rest~left(p - 1) || to
    rest = rest~substr(p + from~length)
  end
  return out

::method quoteLiteral class
  use arg value
  return "'" || changestr("'", value~string, "''") || "'"

/* Translate one statement from the personality dialect to SQLite.
   Returns a Directory: SQL, or ERROR category/message. */
::method translate class
  use arg sql, personality, user, schema, catalog
  r = .Directory~new
  r["ERROR"] = ""; r["SQL"] = ""
  s = sql~strip
  do while s~endsWith(";")
    s = s~left(s~length - 1)~strip
  end
  if s = "" then do
    r["ERROR"] = "SYNTAX"; r["MESSAGE"] = "empty SQL statement"
    return r
  end
  userLit = self~quoteLiteral(user)
  schemaLit = self~quoteLiteral(schema)
  catalogLit = self~quoteLiteral(catalog)

  /* whole-statement tail clauses, handled on the joined text first
     because they sit outside literals in any sane statement */
  s = self~translateRowLimit(s, personality)

  segs = self~splitLiterals(s)
  out = ""
  do seg over segs
    t = seg["TEXT"]
    if seg["QUOTED"] then do; out = out || t; iterate; end
    select
      when personality = "db2" then t = self~translateDb2(t, userLit, schemaLit, catalogLit, schema, user)
      when personality = "oracle" then t = self~translateOracle(t, userLit, schema)
      when personality = "postgres" then t = self~translatePostgres(t, userLit, schemaLit, catalogLit, schema, user)
      otherwise t = self~translateGeneric(t, userLit)
    end
    out = out || t
  end
  r["SQL"] = out~strip
  return r

::method translateRowLimit class
  use arg s, personality
  up = s~translate
  /* OFFSET n ROWS FETCH NEXT m ROWS ONLY */
  p = up~pos(" OFFSET ")
  if p > 0 then do
    tail = s~substr(p + 8)~strip
    if tail~word(1)~datatype("W") & tail~translate~pos("FETCH") > 0 then do
      off = tail~word(1)
      fp = tail~translate~pos("FETCH")
      ftail = tail~substr(fp)
      lim = ""
      do i = 1 to ftail~words
        if ftail~word(i)~datatype("W") then do; lim = ftail~word(i); leave; end
      end
      if lim \= "" then return s~left(p - 1)~strip || " LIMIT " || lim || " OFFSET " || off
    end
  end
  /* FETCH FIRST|NEXT n ROWS ONLY */
  p = up~pos(" FETCH ")
  if p > 0 then do
    tail = s~substr(p + 7)~strip
    lim = ""
    do i = 1 to tail~words
      if tail~word(i)~datatype("W") then do; lim = tail~word(i); leave; end
    end
    if lim \= "" then return s~left(p - 1)~strip || " LIMIT " || lim
  end
  /* Oracle ROWNUM <= n / ROWNUM < n as sole/trailing condition */
  if personality = "oracle" then do
    p = up~pos("ROWNUM")
    if p > 0 then do
      tail = s~substr(p + 6)~strip
      op = ""; num = ""
      if tail~startsWith("<=") then do; op = "<="; num = tail~substr(3)~strip~word(1); end
      else if tail~startsWith("<") then do; op = "<"; num = tail~substr(2)~strip~word(1); end
      else if tail~startsWith("=") then do; op = "="; num = tail~substr(2)~strip~word(1); end
      if num~datatype("W") then do
        lim = num
        if op = "<" then lim = num - 1
        head = s~left(p - 1)~strip
        /* drop dangling WHERE / AND */
        hu = head~translate
        if hu~endsWith(" WHERE") then head = head~left(head~length - 6)~strip
        else if hu~endsWith(" AND") then head = head~left(head~length - 4)~strip
        return head || " LIMIT " || lim
      end
    end
  end
  return s

::method stripSchemaQualifier class
  use arg t, schema, user
  /* SCHEMA.TABLE -> TABLE when SCHEMA is the current schema/user.
     Other qualifiers (t.col aliases, decimals) are left alone. */
  do qual over .Array~of(schema, user)
    if qual = "" then iterate
    t = self~replaceAllCI(t, qual || ".", "")
    t = self~replaceAllCI(t, '"' || qual || '".', "")
  end
  return t

::method translateDb2 class
  use arg t, userLit, schemaLit, catalogLit, schema, user
  t = self~replaceAllCI(t, "SYSCAT.TABLES", ,
    "(SELECT name AS TABNAME, " || schemaLit || " AS TABSCHEMA, " || ,
    "CASE type WHEN 'view' THEN 'V' ELSE 'T' END AS TYPE, name AS NAME " || ,
    "FROM sqlite_master WHERE type IN ('table','view') AND name NOT LIKE 'sqlite_%')")
  t = self~replaceAllCI(t, "SYSCAT.COLUMNS", ,
    "(SELECT m.name AS TABNAME, " || schemaLit || " AS TABSCHEMA, p.name AS COLNAME, " || ,
    "p.type AS TYPENAME, p.cid + 1 AS COLNO, CASE p.""notnull"" WHEN 1 THEN 'N' ELSE 'Y' END AS NULLS " || ,
    "FROM sqlite_master m, pragma_table_info(m.name) p " || ,
    "WHERE m.type IN ('table','view') AND m.name NOT LIKE 'sqlite_%')")
  t = self~replaceAllCI(t, "SYSIBM.SYSDUMMY1", "(SELECT 1 AS IBMREQD)")
  t = self~replaceWordCI(t, "SYSDUMMY1", "(SELECT 1 AS IBMREQD)")
  t = self~replaceAllCI(t, "CURRENT TIMESTAMP", "datetime('now')")
  t = self~replaceAllCI(t, "CURRENT DATE", "date('now')")
  t = self~replaceAllCI(t, "CURRENT TIME", "time('now')")
  t = self~replaceAllCI(t, "CURRENT USER", userLit)
  t = self~replaceWordCI(t, "CURRENT_USER", userLit)
  t = self~replaceAllCI(t, "CURRENT SERVER", catalogLit)
  t = self~replaceAllCI(t, "CURRENT SCHEMA", schemaLit)
  t = self~stripSchemaQualifier(t, schema, user)
  /* trailing isolation clause */
  up = t~translate~strip
  do iso over .Array~of("UR", "CS", "RS", "RR")
    if up~endsWith(" WITH " || iso) then
      t = t~strip~left(t~strip~length - (6 + iso~length))
  end
  return t

::method translateOracle class
  use arg t, userLit, schema
  t = self~replaceWordCI(t, "SYSDATE", "datetime('now')")
  t = self~replaceWordCI(t, "SYSTIMESTAMP", "datetime('now')")
  t = self~replaceWordCI(t, "NVL", "IFNULL")
  t = self~replaceWordCI(t, "VARCHAR2", "VARCHAR")
  t = self~replaceWordCI(t, "NVARCHAR2", "VARCHAR")
  t = self~replaceWordCI(t, "NUMBER", "NUMERIC")
  t = self~replaceWordCI(t, "USER", userLit)
  /* FROM DUAL -> nothing; a bare DUAL table reference likewise */
  t = self~replaceAllCI(t, "FROM DUAL", "")
  t = self~replaceWordCI(t, "DUAL", "(SELECT 1 AS DUMMY)")
  t = self~stripSchemaQualifier(t, schema, "")
  return t

::method translatePostgres class
  use arg t, userLit, schemaLit, catalogLit, schema, user
  t = self~replaceAllCI(t, "PG_CATALOG.PG_TABLES", ,
    "(SELECT " || schemaLit || " AS schemaname, name AS tablename, " || userLit || " AS tableowner " || ,
    "FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%')")
  t = self~replaceWordCI(t, "PG_TABLES", ,
    "(SELECT " || schemaLit || " AS schemaname, name AS tablename, " || userLit || " AS tableowner " || ,
    "FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%')")
  t = self~replaceAllCI(t, "INFORMATION_SCHEMA.TABLES", ,
    "(SELECT " || catalogLit || " AS table_catalog, " || schemaLit || " AS table_schema, " || ,
    "name AS table_name, CASE type WHEN 'view' THEN 'VIEW' ELSE 'BASE TABLE' END AS table_type " || ,
    "FROM sqlite_master WHERE type IN ('table','view') AND name NOT LIKE 'sqlite_%')")
  t = self~replaceAllCI(t, "INFORMATION_SCHEMA.COLUMNS", ,
    "(SELECT " || catalogLit || " AS table_catalog, " || schemaLit || " AS table_schema, " || ,
    "m.name AS table_name, p.name AS column_name, p.cid + 1 AS ordinal_position, " || ,
    "p.type AS data_type, CASE p.""notnull"" WHEN 1 THEN 'NO' ELSE 'YES' END AS is_nullable " || ,
    "FROM sqlite_master m, pragma_table_info(m.name) p " || ,
    "WHERE m.type IN ('table','view') AND m.name NOT LIKE 'sqlite_%')")
  t = self~replaceWordCI(t, "BIGSERIAL", "INTEGER")
  t = self~replaceWordCI(t, "SERIAL", "INTEGER")
  t = self~replaceWordCI(t, "ILIKE", "LIKE")
  t = self~replaceWordCI(t, "NOW", "datetime('now')")
  /* NOW() became datetime('now')() - fix the empty parens */
  t = self~replaceAllCI(t, "datetime('now')()", "datetime('now')")
  t = self~replaceWordCI(t, "CURRENT_USER", userLit)
  t = self~replaceWordCI(t, "SESSION_USER", userLit)
  /* strip ::type casts */
  do forever
    p = t~pos("::")
    if p = 0 then leave
    rest = t~substr(p + 2)
    /* cast type: known multiword spellings first, else one word
       with optional (n) or [] */
    i = 0
    do phrase over .Array~of("timestamp without time zone", "timestamp with time zone", "double precision", "character varying", "bit varying")
      if rest~caselessStartsWith(phrase) then do; i = phrase~length + 1; leave; end
    end
    if i = 0 then do
      i = 1
      do while i <= rest~length
        ch = rest~substr(i, 1)
        if "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_"~pos(ch) = 0 then leave
        i += 1
      end
      if rest~substr(i, 2) = "[]" then i += 2
      if rest~substr(i, 1) = "(" then do
        depth = 1; i += 1
        do while i <= rest~length & depth > 0
          if rest~substr(i, 1) = "(" then depth += 1
          if rest~substr(i, 1) = ")" then depth -= 1
          i += 1
        end
      end
    end
    t = t~left(p - 1) || rest~substr(i)
  end
  t = self~stripSchemaQualifier(t, schema, user)
  return t

::method translateGeneric class
  use arg t, userLit
  t = self~replaceWordCI(t, "CURRENT_USER", userLit)
  return t

/* ================================================================== */
/* SqliteCliEngine - fallback durable engine via the sqlite3 CLI.     */
/*                                                                    */
/* One CLI process per statement.  Transactions are buffered: while  */
/* autoCommit is off, mutations are validated by replaying the queue */
/* plus the new statement inside BEGIN..ROLLBACK (so errors and      */
/* update counts are real), then queued; commit replays the queue   */
/* inside BEGIN..COMMIT; rollback discards it.  Queries inside a     */
/* transaction replay the queue first, so read-your-writes holds.    */
/* ================================================================== */
::class SqliteCliEngine subclass NoSqlEngine public
::attribute txQueue
::attribute sqlite3Path
::attribute tempDbPath

::method init
  use arg info
  self~init:super(info)
  self~engineKind = "fallback-sqlite3-cli"
  self~txQueue = .Array~new
  self~tempDbPath = ""
  exe = value("SQLITE3", , "ENVIRONMENT")~strip
  if exe = "" then exe = "sqlite3"
  self~sqlite3Path = exe
  if self~dbPath = ":memory:" then do
    /* a fresh CLI process per statement cannot share :memory:, so
       back it with a private temp file removed on close - named */
    tmp = value("TMPDIR", , "ENVIRONMENT")~strip
    if tmp = "" then tmp = "/tmp"
    self~tempDbPath = tmp || "/nosql-jdbc-memory-" || random(100000, 999999) || "-" || time("S") || ".db"
    self~dbPath = self~tempDbPath
    self~loadWarning = ":memory: backed by temp file " || self~tempDbPath || " (sqlite3 CLI processes cannot share an in-memory database)"
  end
  self~engineName = "sqlite3 CLI fallback engine (" || exe || ") over " || self~dbPath || ,
    " - DB2 personality NOT running"

::method shellQuote private
  use arg text
  return "'" || changestr("'", text~string, "'\''") || "'"

::method tempFile private
  use arg suffix
  tmp = value("TMPDIR", , "ENVIRONMENT")~strip
  if tmp = "" then tmp = "/tmp"
  return tmp || "/nosql-jdbc-" || random(100000, 999999) || "-" || time("S") || suffix

/* Run a sqlite3 script; returns Directory(RC, OUT, ERR). */
::method runScript private
  use arg script
  scriptFile = self~tempFile(".sql")
  outFile = self~tempFile(".out")
  errFile = self~tempFile(".err")
  st = .Stream~new(scriptFile)
  st~open("WRITE REPLACE")
  st~lineOut(script)
  st~close
  target = self~dbPath
  if self~readOnly then target = "file:" || self~dbPath || "?mode=ro"
  cmd = self~shellQuote(self~sqlite3Path) || " -batch -bail " || ,
        self~shellQuote(target) || " < " || self~shellQuote(scriptFile) || ,
        " > " || self~shellQuote(outFile) || " 2> " || self~shellQuote(errFile)
  address system cmd
  rc = RC
  out = self~readWholeFile(outFile)
  err = self~readWholeFile(errFile)
  call SysFileDelete scriptFile
  call SysFileDelete outFile
  call SysFileDelete errFile
  r = .Directory~new
  r["RC"] = rc; r["OUT"] = out; r["ERR"] = err
  return r

::method readWholeFile private
  use arg path
  if stream(path, "c", "query exists") = "" then return ""
  st = .Stream~new(path)
  st~open("READ")
  data = st~charIn(, st~query("SIZE"))
  st~close
  return data

/* Parse sqlite3 .mode quote output into rows of values.
   Quoted field -> string, bare NULL -> .nil, bare token -> string
   form of the number/blob.  Handles commas, quotes and newlines
   inside quoted fields. */
::method parseQuoteOutput class
  use arg text
  rows = .Array~new
  row = .Array~new
  i = 1; n = text~length
  field = ""; inQuotes = .false; fieldQuoted = .false; haveField = .false
  do while i <= n
    ch = text~substr(i, 1)
    if inQuotes then do
      if ch = "'" then do
        if text~substr(i + 1, 1) = "'" then do; field = field || "'"; i += 2; end
        else do; inQuotes = .false; i += 1; end
      end
      else do; field = field || ch; i += 1; end
    end
    else select
      when ch = "'" & field = "" & \haveField then do
        inQuotes = .true; fieldQuoted = .true; haveField = .true; i += 1
      end
      when ch = "," then do
        row~append(self~quoteFieldValue(field, fieldQuoted))
        field = ""; fieldQuoted = .false; haveField = .false; i += 1
      end
      when ch = "0a"x then do
        if haveField | field \= "" | row~items > 0 then do
          row~append(self~quoteFieldValue(field, fieldQuoted))
          rows~append(row)
          row = .Array~new
        end
        field = ""; fieldQuoted = .false; haveField = .false; i += 1
      end
      when ch = "0d"x then i += 1
      otherwise do; field = field || ch; haveField = .true; i += 1; end
    end
  end
  if haveField | field \= "" | row~items > 0 then do
    row~append(self~quoteFieldValue(field, fieldQuoted))
    rows~append(row)
  end
  return rows

::method quoteFieldValue class
  use arg field, wasQuoted
  if \wasQuoted & field~strip~caselessEquals("NULL") then return .nil
  if wasQuoted then return field
  return field~strip

::method cleanSqliteError private
  use arg errText, rc
  msg = errText~strip
  /* "Error: in prepare, no such table: X" / "Parse error near ..." */
  firstLine = msg~substr(1, msg~pos("0a"x) - 1)
  if msg~pos("0a"x) = 0 then firstLine = msg
  p = firstLine~caselessPos("error:")
  if p > 0 then firstLine = firstLine~substr(p + 6)~strip
  p = firstLine~pos(", ")
  if p > 0 & p < 30 then firstLine = firstLine~substr(p + 2)~strip
  /* script input adds "[Parse error] near line N: " before the
     real message */
  p = firstLine~caselessPos("near line ")
  if p > 0 then do
    q = firstLine~pos(": ", p)
    if q > 0 then firstLine = firstLine~substr(q + 2)~strip
  end
  /* trailing sqlite result code " (19)" */
  if firstLine~endsWith(")") then do
    p = firstLine~lastPos(" (")
    if p > 0 & firstLine~substr(p + 2, firstLine~length - p - 2)~datatype("W") then
      firstLine = firstLine~left(p - 1)
  end
  if firstLine = "" then firstLine = "sqlite3 exited with code " || rc
  return firstLine

::method executeSql
  use arg sql
  if self~closed then return .NoSqlEngine~errorResult("CLOSED", "connection is closed")
  tr = .NoSqlEngine~translate(sql, self~personality, self~user, self~schema, self~catalog)
  if tr["ERROR"] \= "" then return .NoSqlEngine~errorResult(tr["ERROR"], tr["MESSAGE"])
  tsql = tr["SQL"]
  kind = .NoSqlEngine~statementKind(tsql)
  if kind = "COMMIT" then return self~commitTx
  if kind = "ROLLBACK" then return self~rollbackTx
  if kind = "BEGIN" then do
    self~autoCommit = .false
    return .NoSqlEngine~okResult(.Array~new, .Array~new, 0, .false)
  end
  isQuery = .NoSqlEngine~isQuerySql(tsql)
  if isQuery then return self~runQuery(tsql, sql)
  return self~runUpdate(tsql)

::method queueScript private
  script = ""
  do stmt over self~txQueue
    script = script || stmt || ";" || "0a"x
  end
  return script

::method runQuery private
  use arg tsql, originalSql
  kind = .NoSqlEngine~statementKind(tsql)
  useMetaView = (kind = "SELECT" | kind = "WITH")
  rs = "1e"x
  script = ".mode quote" || "0a"x
  inTx = \self~autoCommit
  if inTx then script = script || "BEGIN;" || "0a"x || self~queueScript
  if useMetaView then do
    script = script || "CREATE TEMP VIEW _jdbc_meta AS " || tsql || ";" || "0a"x
    script = script || "SELECT '" || rs || "META" || rs || "';" || "0a"x
    script = script || "PRAGMA table_info(_jdbc_meta);" || "0a"x
    script = script || "SELECT '" || rs || "DATA" || rs || "';" || "0a"x
  end
  script = script || tsql || ";" || "0a"x
  if useMetaView then script = script || "DROP VIEW _jdbc_meta;" || "0a"x
  if inTx then script = script || "ROLLBACK;" || "0a"x
  run = self~runScript(script)
  if run["RC"] \= 0 then do
    msg = self~cleanSqliteError(run["ERR"], run["RC"])
    cls = .NoSqlEngine~classify(msg)
    return .NoSqlEngine~errorResult(cls["CATEGORY"], msg, cls["OBJECT"])
  end
  rows = .SqliteCliEngine~parseQuoteOutput(run["OUT"])
  columns = .Array~new
  dataRows = .Array~new
  if useMetaView then do
    section = ""
    do row over rows
      if row~items = 1 & row[1] \== .nil & row[1]~string~pos(rs) > 0 then do
        if row[1]~pos("META") > 0 then section = "META"
        else if row[1]~pos("DATA") > 0 then section = "DATA"
        iterate
      end
      if section = "META" then do
        /* cid, name, type, notnull, dflt, pk */
        if row~items >= 3 then columns~append(.NoSqlEngine~columnDir(row[2], row[3]))
      end
      else if section = "DATA" then dataRows~append(row)
    end
    if columns~items = 0 then columns = .NoSqlEngine~parseSelectColumns(originalSql)
  end
  else do
    dataRows = rows
    width = 0
    if dataRows~items > 0 then width = dataRows[1]~items
    do i = 1 to width
      columns~append(.NoSqlEngine~columnDir("COLUMN" || i, ""))
    end
  end
  return .NoSqlEngine~okResult(columns, dataRows, -1, .true)

::method runUpdate private
  use arg tsql
  rs = "1e"x
  kind = .NoSqlEngine~statementKind(tsql)
  noTx = (kind = "VACUUM" | kind = "ATTACH" | kind = "DETACH" | kind = "PRAGMA")
  script = ".mode quote" || "0a"x
  if \noTx then script = script || "BEGIN;" || "0a"x
  if \self~autoCommit & \noTx then script = script || self~queueScript
  script = script || tsql || ";" || "0a"x
  script = script || "SELECT '" || rs || "CHANGES" || rs || "', changes(), last_insert_rowid();" || "0a"x
  if \noTx then do
    if self~autoCommit then script = script || "COMMIT;" || "0a"x
    else script = script || "ROLLBACK;" || "0a"x
  end
  run = self~runScript(script)
  if run["RC"] \= 0 then do
    msg = self~cleanSqliteError(run["ERR"], run["RC"])
    cls = .NoSqlEngine~classify(msg)
    return .NoSqlEngine~errorResult(cls["CATEGORY"], msg, cls["OBJECT"])
  end
  rows = .SqliteCliEngine~parseQuoteOutput(run["OUT"])
  updateCount = 0; lastRowId = .nil
  do row over rows
    if row~items >= 3 & row[1] \== .nil & row[1]~string~pos("CHANGES") > 0 then do
      updateCount = row[2]
      lastRowId = row[3]
    end
  end
  if kind = "CREATE" | kind = "DROP" | kind = "ALTER" then updateCount = 0
  if \self~autoCommit & \noTx then self~txQueue~append(tsql)
  return .NoSqlEngine~okResult(.Array~new, .Array~new, updateCount, .false, lastRowId)

::method commitTx
  if self~closed then return .NoSqlEngine~errorResult("CLOSED", "connection is closed")
  if self~txQueue~items = 0 then
    return .NoSqlEngine~okResult(.Array~new, .Array~new, 0, .false)
  script = ".mode quote" || "0a"x || "BEGIN;" || "0a"x || self~queueScript || "COMMIT;" || "0a"x
  run = self~runScript(script)
  if run["RC"] \= 0 then do
    msg = self~cleanSqliteError(run["ERR"], run["RC"])
    cls = .NoSqlEngine~classify(msg)
    return .NoSqlEngine~errorResult(cls["CATEGORY"], "commit failed: " || msg, cls["OBJECT"])
  end
  self~txQueue = .Array~new
  return .NoSqlEngine~okResult(.Array~new, .Array~new, 0, .false)

::method rollbackTx
  self~txQueue = .Array~new
  return .NoSqlEngine~okResult(.Array~new, .Array~new, 0, .false)

::method setAutoCommit
  use arg flag
  if flag & \self~autoCommit then do
    /* JDBC: switching to auto-commit commits the open transaction */
    r = self~commitTx
    if r["STATUS"] \= "SUCCESS" then return r
  end
  self~autoCommit = flag
  return .NoSqlEngine~okResult(.Array~new, .Array~new, 0, .false)

::method closeEngine
  self~closed = .true
  self~txQueue = .Array~new
  if self~tempDbPath \= "" then do
    call SysFileDelete self~tempDbPath
    call SysFileDelete self~tempDbPath || "-journal"
    call SysFileDelete self~tempDbPath || "-wal"
    call SysFileDelete self~tempDbPath || "-shm"
  end
  return .true

::method catalogTables
  sql = "SELECT name, type FROM sqlite_master WHERE type IN ('table','view') " || ,
        "AND name NOT LIKE 'sqlite_%' ORDER BY name"
  savedAuto = self~autoCommit
  r = self~runQuery(sql, sql)
  return r

::method catalogColumns
  use arg tableName
  sql = "SELECT p.cid, p.name, p.type, p.""notnull"", p.pk FROM pragma_table_info(" || ,
        .NoSqlEngine~quoteLiteral(tableName) || ") p ORDER BY p.cid"
  return self~runQuery(sql, sql)

::method nativeSql
  use arg sql
  tr = .NoSqlEngine~translate(sql, self~personality, self~user, self~schema, self~catalog)
  if tr["ERROR"] \= "" then return sql
  return tr["SQL"]

/* ================================================================== */
/* Db2PersonalityEngine - real NoSQLServer DB2 personality over      */
/* SQLiteWritableDatabaseEngine, loaded dynamically.                  */
/*                                                                    */
/* Discovery: NOSQLSERVER_SRC (dir holding NoSQLServer*.cls), else   */
/* NOSQLSERVER_HOME/src, else any REXX_PATH entry holding            */
/* NoSQLServerDB2Personality.cls.  Its own ::requires chain (         */
/* NoSQLServer.cls, alchemy_objects, crypto, runtime_reference,      */
/* foreign runtime) must resolve via REXX_PATH, and the native       */
/* libnosqlsqlitewriter must be on LD_LIBRARY_PATH before the        */
/* interpreter starts.  Any failure is reported, never hidden: the   */
/* caller falls back to the sqlite3 CLI engine with loadWarning set. */
/* ================================================================== */
::class Db2PersonalityEngine subclass NoSqlEngine public
::attribute personalityObject
::attribute sqliteEngine
::attribute txObject
::attribute srcDir

/* An explicitly named source tree wins.  Otherwise every
   REXX_PATH entry holding both personality files is a candidate
   and the highest nosqlserver version wins: an estate-wide
   REXX_PATH holds many nosqlserver packages side by side
   (v0.91, v0.92-dev1, v0.94-dev3, v0.94-dev5, ...), and taking
   the first match silently loads an old personality whose
   result shape this bridge does not speak (Autobuild FAIL,
   28 Dec 2026: type metadata UNKNOWN/empty, rows not
   materialised, cursor never on a row). */
::method findSrcDir class
  explicit = .Array~new
  v = value("NOSQLSERVER_SRC", , "ENVIRONMENT")~strip
  if v \= "" then explicit~append(v)
  v = value("NOSQLSERVER_HOME", , "ENVIRONMENT")~strip
  if v \= "" then do
    explicit~append(v || "/src")
    explicit~append(v)
  end
  do dir over explicit
    if self~isPersonalityDir(dir) then return dir
  end
  best = ""; bestScore = -1
  rp = value("REXX_PATH", , "ENVIRONMENT")
  do while rp \= ""
    parse var rp entry ":" rp
    if entry = "" then iterate
    if \self~isPersonalityDir(entry) then iterate
    score = self~versionScore(entry)
    if score > bestScore then do; best = entry; bestScore = score; end
  end
  return best

::method isPersonalityDir class
  use arg dir
  return stream(dir || "/NoSQLServerDB2Personality.cls", "c", "query exists") \= "" & ,
         stream(dir || "/NoSQLServerSQLiteWritable.cls", "c", "query exists") \= ""

/* Version score from a package path: nosqlserver_v0.94-dev5
   outranks nosqlserver_v0.92-dev1; a bare nosqlserver-dev5
   working tree is the current 0.94 line.  Unversioned paths
   score 0 and keep REXX_PATH order among themselves. */
::method versionScore class
  use arg dir
  low = dir~translate("abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
  p = low~lastPos("nosqlserver")
  if p = 0 then return 0
  tail = low~substr(p + 11)
  nums = .Array~new
  i = 1
  do while i <= tail~length & nums~items < 3
    ch = tail~substr(i, 1)
    if ch~datatype("W") then do
      n = ""
      do while i <= tail~length & tail~substr(i, 1)~datatype("W")
        n = n || tail~substr(i, 1); i += 1
      end
      nums~append(n)
    end
    else i += 1
    /* stop at the next path component that is not src */
    if tail~substr(i, 1) = "/" & tail~substr(i + 1, 3) \= "src" then leave
  end
  if nums~items = 0 then return 0
  if tail~startsWith("_v") then do
    major = nums[1]; minor = 0; dev = 0
    if nums~items >= 2 then minor = nums[2]
    if nums~items >= 3 then dev = nums[3]
    return major * 1000000 + minor * 1000 + dev
  end
  if tail~startsWith("-dev") then return 94 * 1000 + nums[1]
  return 0

::method tryOpen class
  use arg info
  out = .Directory~new
  out["ENGINE"] = .nil; out["WARNING"] = ""
  srcDir = self~findSrcDir
  if srcDir = "" then do
    out["WARNING"] = "DB2 personality sources not found (set NOSQLSERVER_SRC or NOSQLSERVER_HOME, " || ,
      "with estate dependency packages on REXX_PATH); using sqlite3 CLI fallback"
    return out
  end
  signal on syntax name loadFailed
  pkg = .Context~package
  writablePkg = pkg~loadPackage(srcDir || "/NoSQLServerSQLiteWritable.cls")
  personalityPkg = pkg~loadPackage(srcDir || "/NoSQLServerDB2Personality.cls")
  signal off syntax
  engine = .Db2PersonalityEngine~new(info, srcDir, writablePkg, personalityPkg)
  out["ENGINE"] = engine
  return out
loadFailed:
  cond = condition("O")
  out["WARNING"] = "DB2 personality load failed from " || srcDir || ": " || ,
    cond["ERRORTEXT"] || " (code " || cond["CODE"] || "); using sqlite3 CLI fallback"
  return out

::method init
  use arg info, srcDir, writablePkg, personalityPkg
  self~init:super(info)
  self~srcDir = srcDir
  self~engineKind = "db2-personality-sqlite"
  self~txObject = .nil
  if self~dbPath = ":memory:" then do
    tmp = value("TMPDIR", , "ENVIRONMENT")~strip
    if tmp = "" then tmp = "/tmp"
    self~dbPath = tmp || "/nosql-jdbc-memory-" || random(100000, 999999) || ".db"
    self~loadWarning = ":memory: backed by temp file " || self~dbPath
  end
  engineClass = writablePkg~findClass("SQLiteWritableDatabaseEngine")
  personalityClass = personalityPkg~findClass("NoSQLServerDB2Personality")
  if stream(self~dbPath, "c", "query exists") = "" then
    self~sqliteEngine = engineClass~create(self~dbPath)
  else
    self~sqliteEngine = engineClass~new(self~dbPath)
  /* init(engine, currentUser, currentSchema, currentServer) */
  self~personalityObject = personalityClass~new(self~sqliteEngine, self~user, self~schema, self~catalog)
  self~engineName = "NoSQLServer DB2 personality over SQLiteWritableDatabaseEngine (" || srcDir || ")"

::method convertResult private
  use arg dbResult, originalSql, enrichTypes = .true
  if dbResult == .nil then
    return .NoSqlEngine~errorResult("GENERAL", "DB2 personality returned no result")
  status = ""
  if dbResult~hasMethod("STATUS") then status = dbResult~status~string
  /* Queued transaction mutations report NOTEXECUTED/QUEUED.
     Nothing else NOTEXECUTED is a success: a DEFERRED query
     (error SUCCESS, message DEFERRED) must not be read as an
     empty result set - that is how a cursor ends up never on
     a row while the caller was told all was well. */
  if status = "NOTEXECUTED" then do
    queuedMsg = ""
    if dbResult~hasMethod("MESSAGE") then queuedMsg = dbResult~message~string
    if queuedMsg = "QUEUED" then
      return .NoSqlEngine~okResult(.Array~new, .Array~new, 0, .false)
  end
  if status \= "SUCCESS" & status \= "COMMITTED" & status \= "ROLLED BACK" then do
    errName = ""
    if dbResult~hasMethod("ERROR") then errName = dbResult~error~string
    msg = ""
    if dbResult~hasMethod("MESSAGE") then msg = dbResult~message~string
    if msg = "" then msg = errName
    cls = .NoSqlEngine~classify(msg)
    category = cls["CATEGORY"]
    /* A classified message wins over the coarse error name:
       witnessed STORAGEERROR carrying "UNIQUE constraint failed"
       and SQLPARSEERROR carrying "Unknown or ambiguous
       projection column".  The error name only fills in when
       the message itself did not classify. */
    if category = "GENERAL" then do
      select
        when errName = "NOTFOUND" then category = "UNKNOWN_TABLE"
        when errName = "ALREADYEXISTS" then category = "ALREADY_EXISTS"
        when errName = "SCHEMAERROR" then category = "UNKNOWN_COLUMN"
        when errName = "SQLPARSEERROR" then category = "SYNTAX"
        when errName = "SQLUNSUPPORTED" then category = "UNSUPPORTED"
        when errName = "STORAGEERROR" then category = "IO"
        when errName = "CONSTRAINT" then category = "CONSTRAINT"
        when errName = "TYPEERROR" then category = "CONVERSION"
        otherwise nop
      end
    end
    return .NoSqlEngine~errorResult(category, msg, cls["OBJECT"])
  end
  isQuery = .NoSqlEngine~isQuerySql(originalSql)
  columns = .Array~new
  rows = .Array~new
  if isQuery then do
    /* Column names/types: result metadata, else first row, else
       SQL text.  Metadata commonType is UNKNOWN whenever the
       declared type is not an exact DatabaseType spelling
       (INTEGER NOT NULL, DECIMAL(8,2), VARCHAR(20) all miss),
       so prefer a known common/database type, then the native
       declared type, and never let UNKNOWN through as a type:
       JdbcUtil would map it to VARCHAR for every column. */
    if dbResult~hasMethod("METADATA") & dbResult~metadata \== .nil then do
      md = dbResult~metadata
      if md~hasMethod("COLUMNS") then do
        do col over md~columns
          if col~hasMethod("NAME") then do
            typeName = ""
            do getter over .Array~of("COMMONTYPE", "DATABASETYPE", "NATIVETYPE", "ENGINETYPE", "TYPE")
              if typeName \= "" then leave
              if col~hasMethod(getter) then do
                candidate = col~send(getter)~string~strip
                if candidate \= "" & \candidate~caselessEquals("UNKNOWN") then
                  typeName = candidate
              end
            end
            columns~append(.NoSqlEngine~columnDir(col~name~string, typeName))
          end
        end
      end
    end
    /* Rows: asDirectories is the typed projection, but an empty
       projection over a non-empty raw result is a materialiser
       failure, not an empty table - fall back to the raw rows
       (DatabaseRow objects) rather than handing the caller a
       result set whose cursor can never land on a row. */
    rawRows = .Array~new
    if dbResult~hasMethod("ASDIRECTORIES") then rawRows = dbResult~asDirectories
    if rawRows == .nil then rawRows = .Array~new
    if rawRows~items = 0 & dbResult~hasMethod("ROWS") then do
      if dbResult~rows \== .nil & dbResult~rows~items > 0 then
        rawRows = dbResult~rows
    end
    if columns~items = 0 & rawRows~items > 0 then do
      first = rawRows[1]
      if first~hasMethod("COLUMNNAMES") then do
        do name over first~columnNames
          columns~append(.NoSqlEngine~columnDir(name~string, ""))
        end
      end
    end
    if columns~items = 0 then columns = .NoSqlEngine~parseSelectColumns(originalSql)
    /* per-column type names carried on raw DatabaseRows */
    if rawRows~items > 0 & rawRows[1]~hasMethod("TYPENAMES") then do
      typeNames = rawRows[1]~typeNames
      if typeNames \== .nil & typeNames~hasMethod("HASINDEX") then do
        do col over columns
          if col["TYPE"] = "" then do
            if typeNames~hasIndex(col["NAME"]) then
              col["TYPE"] = typeNames[col["NAME"]]~string
            else if typeNames~hasIndex(col["NAME"]~translate) then
              col["TYPE"] = typeNames[col["NAME"]~translate]~string
            if col["TYPE"]~caselessEquals("UNKNOWN") then col["TYPE"] = ""
          end
        end
      end
    end
    do rawRow over rawRows
      row = .Array~new
      colIndex = 0
      do col over columns
        colIndex += 1
        row~append(self~rowValue(rawRow, col["NAME"], colIndex))
      end
      rows~append(row)
    end
    if enrichTypes then self~enrichColumnTypes(columns, originalSql)
  end
  updateCount = 0
  if dbResult~hasMethod("AFFECTEDROWS") then updateCount = dbResult~affectedRows
  kind = .NoSqlEngine~statementKind(originalSql)
  if kind = "CREATE" | kind = "DROP" | kind = "ALTER" then updateCount = 0
  if isQuery then updateCount = -1
  return .NoSqlEngine~okResult(columns, rows, updateCount, isQuery)

/* One value from one raw row, by column name.  Shapes seen from
   the personality: Directory/Table (asDirectories), DatabaseRow
   (values Table + [] by name), plain Array (positional).  A
   missing key in a keyed row is SQL NULL, never a positional
   guess: DatabaseRow values is an unordered Table, so supplier
   order is not column order and guessing corrupts NULLs. */
::method rowValue private
  use arg rawRow, name, colIndex
  value = .nil
  found = .false
  if rawRow~hasMethod("VALUES") & rawRow~values \== .nil & ,
     rawRow~values~hasMethod("HASINDEX") then do
    vals = rawRow~values
    if vals~hasIndex(name) then do; value = vals[name]; found = .true; end
    else if vals~hasIndex(name~translate) then do
      value = vals[name~translate]; found = .true
    end
    else found = .true /* keyed row, absent key = NULL */
  end
  else if rawRow~hasMethod("HASINDEX") then do
    if rawRow~hasIndex(name) then do; value = rawRow[name]; found = .true; end
    else if rawRow~hasIndex(name~translate) then do
      value = rawRow[name~translate]; found = .true
    end
    else found = .true
  end
  else if rawRow~isA(.Array) then do
    if colIndex <= rawRow~items then value = rawRow[colIndex]
    found = .true
  end
  else if rawRow~hasMethod("[]") then do
    value = rawRow[name]
    if value == .nil then value = rawRow[name~translate]
    found = .true
  end
  /* unwrap a typed DatabaseValue to its plain value */
  if found & value \== .nil & value~hasMethod("RAWVALUE") & value~hasMethod("VALUE") then
    value = value~value
  return value

/* Fill still-unknown column types from the personality's own
   SYSCAT.COLUMNS, so ResultSetMetaData does not depend on
   sample-value inference (which reports VARCHAR for every
   column of an empty or all-NULL result).  Best effort: any
   failure leaves the type unknown for JdbcUtil to infer. */
::method enrichColumnTypes private
  use arg columns, originalSql
  need = .false
  do col over columns
    if col["TYPE"] = "" then need = .true
  end
  if \need then return .true
  up = originalSql~translate
  if up~pos("SYSCAT.") > 0 | up~pos("SYSIBM.") > 0 then return .true
  tableName = self~parseFromTable(originalSql)
  signal on syntax name enrichFailed
  if tableName \= "" then
    sql = "SELECT COLNAME, TYPENAME FROM SYSCAT.COLUMNS WHERE TABNAME = " || ,
          .NoSqlEngine~quoteLiteral(tableName~translate)
  else
    sql = "SELECT COLNAME, TYPENAME FROM SYSCAT.COLUMNS"
  dbResult = self~personalityObject~execute(sql)
  signal off syntax
  converted = self~convertResult(dbResult, sql, .false)
  if converted["STATUS"] \= "SUCCESS" then return .true
  do col over columns
    if col["TYPE"] \= "" then iterate
    do catRow over converted["ROWS"]
      if catRow~items >= 2 & catRow[1] \== .nil & catRow[2] \== .nil & ,
         catRow[1]~string~caselessEquals(col["NAME"]) then do
        col["TYPE"] = catRow[2]~string
        leave
      end
    end
  end
  return .true
enrichFailed:
  return .true

/* Table name after a top-level FROM, schema qualifier stripped,
   or "" when the projection is not a plain table select. */
::method parseFromTable private
  use arg sql
  up = sql~translate
  p = up~pos(" FROM ")
  if p = 0 then return ""
  rest = sql~substr(p + 6)~strip
  name = rest~word(1)~strip( , '"[]`;,()')
  if name = "" | name~pos("(") > 0 then return ""
  if name~pos(".") > 0 then name = name~substr(name~lastPos(".") + 1)
  if "SYSCAT SYSIBM DUAL"~wordPos(name~translate) > 0 then return ""
  return name

::method executeSql
  use arg sql
  if self~closed then return .NoSqlEngine~errorResult("CLOSED", "connection is closed")
  s = sql~strip
  do while s~endsWith(";")
    s = s~left(s~length - 1)~strip
  end
  kind = .NoSqlEngine~statementKind(s)
  if kind = "COMMIT" then return self~commitTx
  if kind = "ROLLBACK" then return self~rollbackTx
  /* The personality answers single special-register projections
     from SYSIBM.SYSDUMMY1; a multi-column projection is composed
     here from single-register personality queries, so the values
     still come from the personality. */
  dummyResult = self~sysdummyMulti(s)
  if dummyResult \== .nil then return dummyResult
  signal on syntax name execFailed
  if \self~autoCommit & \.NoSqlEngine~isQuerySql(s) then do
    if self~txObject == .nil then self~txObject = self~personalityObject~transaction
    dbResult = self~txObject~execute(s)
    signal off syntax
    converted = self~convertResult(dbResult, s)
    /* queued mutations report affectedRows only at commit on this
       engine; named limit, updateCount stays as reported */
    return converted
  end
  dbResult = self~personalityObject~execute(s)
  signal off syntax
  return self~convertResult(dbResult, s)
execFailed:
  cond = condition("O")
  return .NoSqlEngine~errorResult("GENERAL", "DB2 personality raised: " || cond["ERRORTEXT"])

::method sysdummyMulti private
  use arg s
  up = s~translate
  pos = up~pos(" FROM SYSIBM.SYSDUMMY1")
  if pos = 0 | \up~startsWith("SELECT ") then return .nil
  tail = up~substr(pos + 22)~strip
  if tail \= "" then return .nil
  projection = s~substr(8, pos - 8)~strip
  items = .NoSqlEngine~splitTopLevel(projection)
  if items~items < 2 then return .nil
  columns = .Array~new
  row = .Array~new
  do item over items
    single = "SELECT " || item~strip || " FROM SYSIBM.SYSDUMMY1"
    signal on syntax name sysdummyFailed
    dbResult = self~personalityObject~execute(single)
    signal off syntax
    converted = self~convertResult(dbResult, single)
    if converted["STATUS"] \= "SUCCESS" then return converted
    if converted["COLUMNS"]~items >= 1 then columns~append(converted["COLUMNS"][1])
    else columns~append(.NoSqlEngine~columnDir(item~strip, "VARCHAR"))
    value = .nil
    if converted["ROWS"]~items >= 1 then
      if converted["ROWS"][1]~items >= 1 then value = converted["ROWS"][1][1]
    row~append(value)
  end
  return .NoSqlEngine~okResult(columns, .Array~of(row), -1, .true)
sysdummyFailed:
  cond = condition("O")
  return .NoSqlEngine~errorResult("GENERAL", "DB2 personality raised: " || cond["ERRORTEXT"])

::method commitTx
  if self~closed then return .NoSqlEngine~errorResult("CLOSED", "connection is closed")
  if self~txObject == .nil then
    return .NoSqlEngine~okResult(.Array~new, .Array~new, 0, .false)
  signal on syntax name commitFailed
  dbResult = self~txObject~commit
  signal off syntax
  self~txObject = .nil
  converted = self~convertResult(dbResult, "COMMIT")
  if converted["STATUS"] = "SUCCESS" then converted["UPDATECOUNT"] = 0
  return converted
commitFailed:
  cond = condition("O")
  self~txObject = .nil
  return .NoSqlEngine~errorResult("GENERAL", "DB2 personality commit raised: " || cond["ERRORTEXT"])

::method rollbackTx
  if self~txObject \== .nil then do
    signal on syntax name rollbackFailed
    dbResult = self~txObject~rollback
    signal off syntax
    self~txObject = .nil
  end
  return .NoSqlEngine~okResult(.Array~new, .Array~new, 0, .false)
rollbackFailed:
  self~txObject = .nil
  return .NoSqlEngine~okResult(.Array~new, .Array~new, 0, .false)

::method setAutoCommit
  use arg flag
  if flag & \self~autoCommit then do
    r = self~commitTx
    if r["STATUS"] \= "SUCCESS" then return r
  end
  self~autoCommit = flag
  return .NoSqlEngine~okResult(.Array~new, .Array~new, 0, .false)

::method closeEngine
  if self~txObject \== .nil then ignore = self~rollbackTx
  self~closed = .true
  self~personalityObject = .nil
  self~sqliteEngine = .nil
  if self~loadWarning~pos(":memory:") > 0 then call SysFileDelete self~dbPath
  return .true

::method catalogTables
  return self~executeSql("SELECT TABNAME, TYPE FROM SYSCAT.TABLES ORDER BY TABNAME")

::method catalogColumns
  use arg tableName
  sql = "SELECT COLNO, COLNAME, TYPENAME, NULLS FROM SYSCAT.COLUMNS WHERE TABNAME = " || ,
        .NoSqlEngine~quoteLiteral(tableName~translate) || " ORDER BY COLNO"
  return self~executeSql(sql)

::method nativeSql
  use arg sql
  return sql
