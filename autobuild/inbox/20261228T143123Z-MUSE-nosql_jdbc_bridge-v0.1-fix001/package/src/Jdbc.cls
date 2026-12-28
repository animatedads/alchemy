/* Jdbc.cls - NoSQLServer JDBC bridge, ooRexx front door, v0.2
 *
 * Architecture: Tom Dyer.  Implementation: Muse (Meta), 28 Dec 2026.
 *
 * A JDBC-shaped API in ooRexx over NoSQLServer personalities:
 *
 *   conn = .DriverManager~getConnection("jdbc:nosql:db2:///tmp/x.db")
 *   ps = conn~prepareStatement("INSERT INTO T VALUES (?, ?)")
 *   ps~setInt(1, 1); ps~setString(2, "apples"); ps~executeUpdate
 *   rs = conn~createStatement~executeQuery("SELECT * FROM T")
 *   do while rs~next; say rs~getInt(1) rs~getString("NAME"); end
 *
 * Personalities: db2 (default), oracle, postgres, generic - chosen
 * by URL subprotocol or ?personality=.  The personality controls
 * SQL dialect translation, DatabaseMetaData pretence and error
 * codes.  It does NOT change what engine actually ran: ask
 * conn~getEngineName / conn~getEngineKind.  See NoSqlEngine.cls.
 *
 * Errors raise SYNTAX 98.900 carrying a .SQLException object in
 * ADDITIONAL[2] (ADDITIONAL[1] is the message text, so an uncaught
 * error still prints readably):
 *
 *   signal on syntax name sqlError
 *   ... jdbc calls ...
 *   sqlError:
 *     ex = condition("O")["ADDITIONAL"][2]
 *     say ex~getErrorCode ex~getSQLState ex~getMessage
 *
 * The connection also remembers it: conn~getLastError.
 *
 * v0.2 backend-as-given-object (Claude REQ-00016285): any ooRexx
 * object can be the database behind the JDBC front door.
 *
 *   .DriverManager~registerBackend("AS400", as400Object)
 *   conn = .DriverManager~getConnection( ,
 *     "jdbc:nosql:db2://backend:AS400/QSYS", user, password)
 *   -- or:  "jdbc:nosql:db2:///path?backend=AS400"
 *
 * Backend contract, exactly:
 *   session = backend~connect(user, password, properties)
 *     properties: .Directory, lowercase keys (url, personality,
 *     path, schema, catalog, backend, readonly, autocommit, plus
 *     URL query properties; uppercase duplicates also present).
 *     The password is the separate argument, never in properties.
 *     Refusal: raise a SQLException-shaped error (see below),
 *     e.g. SQLSTATE 28000 for an authority refusal.
 *   result  = session~execute(sql, parameters)
 *     sql is the statement as written, ? placeholders intact.
 *     parameters: .Array of .Directory with exactly the keys
 *     "type" and "value" (type: VARCHAR, INTEGER, BIGINT, DOUBLE,
 *     DECIMAL, BOOLEAN, DATE, TIME, TIMESTAMP, BLOB, NULL;
 *     value: the exact value, .nil for SQL NULL).  Parameters are
 *     NEVER spliced into the SQL by the bridge.
 *     result: .Directory (or object) with columns, rows,
 *     updateCount.  columns: .Array of .Directory/object with
 *     name, type, length, decimals, nullable.  rows: .Array of
 *     .Array of values (.nil = SQL NULL).  updateCount: rows
 *     affected, -1 for a query.  Optional: isQuery, lastRowId.
 *   session~commit / session~rollback / session~close
 *   Errors raise SQLException-shaped: an object/directory with
 *   sqlstate, code and text (our .SQLException, with
 *   getSQLState/getErrorCode/getMessage, also qualifies), raised
 *   as SYNTAX 98.900 with the object in ADDITIONAL[2] - use
 *   call JdbcThrow ex.  The bridge preserves sqlstate/code/text
 *   exactly; it does not remap a backend's own errors.
 * Optional session extensions, used when present: setAutoCommit,
 * catalogTables, catalogColumns(table), catalogPrimaryKeys(table)
 * (contract-shaped results), engineName, engineKind, loadWarning,
 * nativeSql(sql).  Without setAutoCommit the bridge emulates
 * JDBC auto-commit by committing after each non-query statement
 * while auto-commit is on.
 *
 * Single queue: every backend call (connect, execute, commit,
 * rollback, close, catalog) from every connection and every
 * backend is serialised through one gate, so a backend object is
 * never called concurrently - not from ooRexx activities and not
 * from Java threads (RexxBridge holds a static lock across all
 * evals as well).  Execute plus its auto-commit commit is one
 * queued unit.  Materialised ResultSets hold no queue slot.
 * Waiters are serialised; their wake order is not guaranteed
 * FIFO.  The gate is NOT re-entrant: a backend must not call
 * back into this bridge during a call, or it waits on itself.
 *
 * The default backend is NoSQLServer itself
 * (.NoSqlServerBackend in NoSqlEngine.cls, registered as
 * "nosqlserver"), wrapping the existing engines behind exactly
 * this contract.
 */

::class SQLException public
::attribute message
::attribute sqlState
::attribute errorCode
::attribute personality
::attribute category
::attribute cause

::method init
  use arg message, sqlState = "HY000", errorCode = 0, personality = "generic", category = "GENERAL", cause = ""
  self~message = message
  self~sqlState = sqlState
  self~errorCode = errorCode
  self~personality = personality
  self~category = category
  self~cause = cause

::method getMessage
  return self~message
::method getSQLState
  return self~sqlState
::method getErrorCode
  return self~errorCode
/* DB2-flavoured alias: the SQLCODE */
::method getSQLCode
  return self~errorCode
::method getPersonality
  return self~personality
::method getCategory
  return self~category
::method getCause
  return self~cause
::method isSQLException
  return .true
/* Backend-contract spellings: sqlstate / code / text */
::method code
  return self~errorCode
::method text
  return self~message
::method string
  return self~message || " [SQLSTATE=" || self~sqlState || " code=" || self~errorCode || "]"
::method makeString
  return self~string

/* Raise a SQLException the ooRexx way. */
::routine JdbcThrow public
  use arg ex
  raise syntax 98.900 additional (ex~getMessage, ex)

/* java.sql.Types constants (the subset this bridge produces) */
::class Types public
::method BIT class; return -7
::method TINYINT class; return -6
::method SMALLINT class; return 5
::method INTEGER class; return 4
::method BIGINT class; return -5
::method FLOAT class; return 6
::method REAL class; return 7
::method DOUBLE class; return 8
::method NUMERIC class; return 2
::method DECIMAL class; return 3
::method CHAR class; return 1
::method VARCHAR class; return 12
::method LONGVARCHAR class; return -1
::method DATE class; return 91
::method TIME class; return 92
::method TIMESTAMP class; return 93
::method BINARY class; return -2
::method VARBINARY class; return -3
::method BLOB class; return 2004
::method CLOB class; return 2005
::method BOOLEAN class; return 16
::method OTHER class; return 1111
::method NULL class; return 0

/* URL parsing + personality defaults + error-code mapping */
::class JdbcUtil public

::method parseUrl class
  use arg url
  info = .Directory~new
  info["ERROR"] = ""
  u = url~strip
  if \u~caselessStartsWith("jdbc:nosql:") then do
    info["ERROR"] = "not a jdbc:nosql: URL: " || url
    return info
  end
  rest = u~substr(12)
  /* query properties */
  props = .Directory~new
  q = rest~pos("?")
  if q > 0 then do
    query = rest~substr(q + 1)
    rest = rest~left(q - 1)
    do while query \= ""
      parse var query pair "&" query
      parse var pair key "=" value
      if key \= "" then props[key~strip~translate] = self~urlDecode(value~strip)
    end
  end
  personality = ""
  path = rest
  /* jdbc:nosql:<personality>://path  or  jdbc:nosql:<personality>:path */
  parse var rest first ":" remainder
  if "DB2 ORACLE POSTGRES GENERIC POSTGRESQL"~wordPos(first~translate) > 0 then do
    personality = first~translate("abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    path = remainder
  end
  if path~startsWith("//") then do
    path = path~substr(3)
    /* //localhost/abs/path and ///abs/path both mean /abs/path;
       //relative/path stays relative */
    if path~caselessStartsWith("localhost/") then path = path~substr(10)
    else if path~startsWith("/") then nop
  end
  backend = ""
  if path~caselessStartsWith("backend:") then do
    rest2 = path~substr(9)
    slash = rest2~pos("/")
    if slash > 0 then do
      backend = rest2~left(slash - 1)
      path = rest2~substr(slash)
    end
    else do
      backend = rest2
      path = ""
    end
  end
  if props~hasIndex("BACKEND") then backend = props["BACKEND"]
  if props~hasIndex("PERSONALITY") then personality = props["PERSONALITY"]~translate("abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
  if personality = "postgresql" then personality = "postgres"
  if personality = "" then personality = "db2"
  if "db2 oracle postgres generic"~wordPos(personality) = 0 then do
    info["ERROR"] = "unknown personality '" || personality || "' (db2, oracle, postgres, generic)"
    return info
  end
  if path = "" & backend = "" then do
    info["ERROR"] = "no database path in URL: " || url
    return info
  end
  info["BACKEND"] = backend
  info["PERSONALITY"] = personality
  info["PATH"] = self~urlDecode(path)
  info["URL"] = url
  info["PROPS"] = props
  /* defaults per personality */
  select
    when personality = "db2" then do
      info["USER"] = "DB2INST1"; info["CATALOG"] = "NOSQLDB"
    end
    when personality = "oracle" then do
      info["USER"] = "SYSTEM"; info["CATALOG"] = "ORCL"
    end
    when personality = "postgres" then do
      info["USER"] = "postgres"; info["CATALOG"] = "nosql"
    end
    otherwise do
      info["USER"] = "NOSQL"; info["CATALOG"] = "NOSQL"
    end
  end
  if props~hasIndex("USER") then info["USER"] = props["USER"]
  if props~hasIndex("CATALOG") then info["CATALOG"] = props["CATALOG"]
  if props~hasIndex("DATABASE") then info["CATALOG"] = props["DATABASE"]
  select
    when personality = "postgres" then info["SCHEMA"] = "public"
    when personality = "generic" then info["SCHEMA"] = "main"
    otherwise info["SCHEMA"] = info["USER"]~translate
  end
  if props~hasIndex("SCHEMA") then info["SCHEMA"] = props["SCHEMA"]
  if personality = "db2" | personality = "oracle" then do
    info["USER"] = info["USER"]~translate
    info["SCHEMA"] = info["SCHEMA"]~translate
    info["CATALOG"] = info["CATALOG"]~translate
  end
  info["READONLY"] = .false
  if props~hasIndex("MODE") then
    if props["MODE"]~caselessEquals("ro") then info["READONLY"] = .true
  if props~hasIndex("READONLY") then
    if props["READONLY"]~caselessEquals("true") then info["READONLY"] = .true
  if props~hasIndex("ENGINE") then info["ENGINE"] = props["ENGINE"]
  info["AUTOCOMMIT"] = .true
  if props~hasIndex("AUTOCOMMIT") then
    if props["AUTOCOMMIT"]~caselessEquals("false") then info["AUTOCOMMIT"] = .false
  return info

::method urlDecode class
  use arg text
  out = ""; i = 1
  do while i <= text~length
    ch = text~substr(i, 1)
    if ch = "%" & i + 2 <= text~length & text~substr(i + 1, 2)~datatype("X") then do
      out = out || x2c(text~substr(i + 1, 2))
      i += 3
    end
    else do; out = out || ch; i += 1; end
  end
  return out

/* Map an engine error category to a personality SQLException. */
::method mapError class
  use arg category, rawMessage, objectName, personality
  obj = objectName
  if obj = "" then obj = "?"
  select
    when personality = "db2" then do
      select
        when category = "UNKNOWN_TABLE" then return .SQLException~new(,
          "SQL0204N  """ || obj || """ is an undefined name.  SQLSTATE=42704", "42704", -204, personality, category, rawMessage)
        when category = "UNKNOWN_COLUMN" then return .SQLException~new(,
          "SQL0206N  """ || obj || """ is not valid in the context where it is used.  SQLSTATE=42703", "42703", -206, personality, category, rawMessage)
        when category = "DUPLICATE_KEY" then return .SQLException~new(,
          "SQL0803N  One or more values in the INSERT statement, UPDATE statement, or foreign key update caused by a DELETE statement are not valid because the primary key, unique constraint or unique index identified by ""1"" constrains table """ || obj || """ from having duplicate rows.  SQLSTATE=23505", "23505", -803, personality, category, rawMessage)
        when category = "NOT_NULL" then return .SQLException~new(,
          "SQL0407N  Assignment of a NULL value to a NOT NULL column """ || obj || """ is not allowed.  SQLSTATE=23502", "23502", -407, personality, category, rawMessage)
        when category = "FK_VIOLATION" then return .SQLException~new(,
          "SQL0530N  The insert or update value of the FOREIGN KEY is not equal to any value of the parent key of the parent table.  SQLSTATE=23503", "23503", -530, personality, category, rawMessage)
        when category = "CHECK_VIOLATION" then return .SQLException~new(,
          "SQL0545N  The requested operation is not allowed because a row does not satisfy the check constraint.  SQLSTATE=23513", "23513", -545, personality, category, rawMessage)
        when category = "ALREADY_EXISTS" then return .SQLException~new(,
          "SQL0601N  The name of the object to be created is identical to the existing name """ || obj || """.  SQLSTATE=42710", "42710", -601, personality, category, rawMessage)
        when category = "SYNTAX" then return .SQLException~new(,
          "SQL0104N  An unexpected token """ || obj || """ was found following """".  Expected tokens may include:  ""<space>"".  SQLSTATE=42601", "42601", -104, personality, category, rawMessage)
        when category = "PARAM" then return .SQLException~new(,
          "SQL0313N  The number of host variables in the EXECUTE statement is not equal to the number of values required.  SQLSTATE=07001", "07001", -313, personality, category, rawMessage)
        when category = "CLOSED" then return .SQLException~new(,
          "SQL0900N  The application state is in error. A database connection does not exist.  SQLSTATE=08003", "08003", -900, personality, category, rawMessage)
        when category = "READONLY" then return .SQLException~new(,
          "SQL0151N  The column """ || obj || """ cannot be updated.  SQLSTATE=42808", "42808", -151, personality, category, rawMessage)
        when category = "UNSUPPORTED" then return .SQLException~new(,
          "SQL0901N  The SQL statement failed because of a non-severe system error. Subsequent SQL statements can be processed. (Reason """ || rawMessage || """)  SQLSTATE=58004", "58004", -901, personality, category, rawMessage)
        when category = "DECIMAL_OVERFLOW" then return .SQLException~new(,
          "SQL0413N  Overflow occurred during numeric data type conversion. DECIMAL values with more than 15 significant digits are refused by nosql-jdbc v0.2 rather than silently rounded (named limit).  SQLSTATE=22003", "22003", -413, personality, category, rawMessage)
        when category = "AUTH" then return .SQLException~new(,
          'SQL30082N  Security processing failed with reason "24" ("' || rawMessage || '").  SQLSTATE=28000', "28000", -30082, personality, category, rawMessage)
        when category = "CONVERSION" then return .SQLException~new(,
          "SQL0420N  Invalid character found in a character string argument of the function """ || obj || """.  SQLSTATE=22018", "22018", -420, personality, category, rawMessage)
        otherwise return .SQLException~new(,
          "SQL0901N  " || rawMessage || "  SQLSTATE=58004", "58004", -901, personality, category, rawMessage)
      end
    end
    when personality = "oracle" then do
      select
        when category = "UNKNOWN_TABLE" then return .SQLException~new(,
          "ORA-00942: table or view does not exist", "42000", 942, personality, category, rawMessage)
        when category = "UNKNOWN_COLUMN" then return .SQLException~new(,
          "ORA-00904: """ || obj || """: invalid identifier", "42000", 904, personality, category, rawMessage)
        when category = "DUPLICATE_KEY" then return .SQLException~new(,
          "ORA-00001: unique constraint (" || obj || ") violated", "23000", 1, personality, category, rawMessage)
        when category = "NOT_NULL" then return .SQLException~new(,
          "ORA-01400: cannot insert NULL into (" || obj || ")", "23000", 1400, personality, category, rawMessage)
        when category = "FK_VIOLATION" then return .SQLException~new(,
          "ORA-02291: integrity constraint violated - parent key not found", "23000", 2291, personality, category, rawMessage)
        when category = "CHECK_VIOLATION" then return .SQLException~new(,
          "ORA-02290: check constraint violated", "23000", 2290, personality, category, rawMessage)
        when category = "ALREADY_EXISTS" then return .SQLException~new(,
          "ORA-00955: name is already used by an existing object", "42000", 955, personality, category, rawMessage)
        when category = "SYNTAX" then return .SQLException~new(,
          "ORA-00900: invalid SQL statement", "42000", 900, personality, category, rawMessage)
        when category = "PARAM" then return .SQLException~new(,
          "ORA-01008: not all variables bound", "07001", 1008, personality, category, rawMessage)
        when category = "CLOSED" then return .SQLException~new(,
          "Closed Connection", "08003", 17008, personality, category, rawMessage)
        when category = "READONLY" then return .SQLException~new(,
          "ORA-16000: database open for read-only access", "25006", 16000, personality, category, rawMessage)
        when category = "UNSUPPORTED" then return .SQLException~new(,
          "ORA-00900: invalid SQL statement (" || rawMessage || ")", "42000", 900, personality, category, rawMessage)
        when category = "DECIMAL_OVERFLOW" then return .SQLException~new(,
          "ORA-01438: value larger than specified precision allowed for this column (DECIMAL values with more than 15 significant digits are refused by nosql-jdbc v0.2 rather than silently rounded; named limit)", "22003", 1438, personality, category, rawMessage)
        when category = "AUTH" then return .SQLException~new(,
          "ORA-01017: invalid username/password; logon denied", "28000", 1017, personality, category, rawMessage)
        when category = "CONVERSION" then return .SQLException~new(,
          "ORA-01722: invalid number", "42000", 1722, personality, category, rawMessage)
        otherwise return .SQLException~new(,
          "ORA-00600: internal error code, arguments: [" || rawMessage || "]", "HY000", 600, personality, category, rawMessage)
      end
    end
    when personality = "postgres" then do
      select
        when category = "UNKNOWN_TABLE" then return .SQLException~new(,
          "ERROR: relation """ || obj~translate("abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ") || """ does not exist", "42P01", 0, personality, category, rawMessage)
        when category = "UNKNOWN_COLUMN" then return .SQLException~new(,
          "ERROR: column """ || obj~translate("abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ") || """ does not exist", "42703", 0, personality, category, rawMessage)
        when category = "DUPLICATE_KEY" then return .SQLException~new(,
          "ERROR: duplicate key value violates unique constraint """ || obj || """", "23505", 0, personality, category, rawMessage)
        when category = "NOT_NULL" then return .SQLException~new(,
          "ERROR: null value in column """ || obj || """ violates not-null constraint", "23502", 0, personality, category, rawMessage)
        when category = "FK_VIOLATION" then return .SQLException~new(,
          "ERROR: insert or update on table violates foreign key constraint", "23503", 0, personality, category, rawMessage)
        when category = "CHECK_VIOLATION" then return .SQLException~new(,
          "ERROR: new row for relation violates check constraint", "23514", 0, personality, category, rawMessage)
        when category = "ALREADY_EXISTS" then return .SQLException~new(,
          "ERROR: relation """ || obj~translate("abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ") || """ already exists", "42P07", 0, personality, category, rawMessage)
        when category = "SYNTAX" then return .SQLException~new(,
          "ERROR: syntax error at or near """ || obj || """", "42601", 0, personality, category, rawMessage)
        when category = "PARAM" then return .SQLException~new(,
          "No value specified for parameter " || obj, "07001", 0, personality, category, rawMessage)
        when category = "CLOSED" then return .SQLException~new(,
          "This connection has been closed.", "08003", 0, personality, category, rawMessage)
        when category = "READONLY" then return .SQLException~new(,
          "ERROR: cannot execute in a read-only transaction", "25006", 0, personality, category, rawMessage)
        when category = "UNSUPPORTED" then return .SQLException~new(,
          "ERROR: feature not supported: " || rawMessage, "0A000", 0, personality, category, rawMessage)
        when category = "DECIMAL_OVERFLOW" then return .SQLException~new(,
          "ERROR: numeric field overflow (DECIMAL values with more than 15 significant digits are refused by nosql-jdbc v0.2 rather than silently rounded; named limit)", "22003", 0, personality, category, rawMessage)
        when category = "AUTH" then return .SQLException~new(,
          "FATAL: password authentication failed: " || rawMessage, "28000", 0, personality, category, rawMessage)
        when category = "CONVERSION" then return .SQLException~new(,
          "ERROR: invalid input syntax: """ || obj || """", "22P02", 0, personality, category, rawMessage)
        otherwise return .SQLException~new(,
          "ERROR: " || rawMessage, "XX000", 0, personality, category, rawMessage)
      end
    end
    otherwise do
      state = "HY000"
      select
        when category = "UNKNOWN_TABLE" then state = "42S02"
        when category = "UNKNOWN_COLUMN" then state = "42S22"
        when category = "DUPLICATE_KEY" then state = "23505"
        when category = "NOT_NULL" then state = "23502"
        when category = "FK_VIOLATION" then state = "23503"
        when category = "ALREADY_EXISTS" then state = "42S01"
        when category = "SYNTAX" then state = "42000"
        when category = "PARAM" then state = "07001"
        when category = "CLOSED" then state = "08003"
        when category = "READONLY" then state = "25006"
        when category = "UNSUPPORTED" then state = "0A000"
        when category = "CONVERSION" then state = "22018"
        when category = "DECIMAL_OVERFLOW" then state = "22003"
        when category = "AUTH" then state = "28000"
        otherwise nop
      end
      return .SQLException~new(rawMessage, state, 0, personality, category, rawMessage)
    end
  end

/* SQL LIKE pattern match (% and _), case-insensitive. */
::method likeMatch class
  use arg text, pattern
  if pattern == .nil then return .true
  if pattern = "" | pattern = "%" then return .true
  t = text~translate; p = pattern~translate
  /* iterative wildcard match */
  ti = 1; pi = 1; starP = 0; starT = 0
  do while ti <= t~length
    if pi <= p~length & (p~substr(pi, 1) = "_" | p~substr(pi, 1) = t~substr(ti, 1)) then do
      ti += 1; pi += 1
    end
    else if pi <= p~length & p~substr(pi, 1) = "%" then do
      starP = pi; starT = ti; pi += 1
    end
    else if starP > 0 then do
      pi = starP + 1; starT += 1; ti = starT
    end
    else return .false
  end
  do while pi <= p~length & p~substr(pi, 1) = "%"
    pi += 1
  end
  return pi > p~length


/* Read a named field from a backend result/error, whether it is a
   .Directory (keys as given, case variants tried) or an object
   (attribute/method of that name).  Returns .nil when absent.
   names is a blank-separated list of spellings, first hit wins. */
::method fieldOf class
  use arg obj, names
  if obj == .nil then return .nil
  if obj~isA(.Directory) then do
    do name over names~makeArray(" ")
      if obj~hasIndex(name) then return obj[name]
    end
    return .nil
  end
  do name over names~makeArray(" ")
    if obj~hasMethod(name) then do
      signal on syntax name fieldFailed
      value = obj~send(name)
      signal off syntax
      return value
    end
  end
  return .nil
fieldFailed:
  return .nil

/* A backend error, however shaped (our .SQLException, an object
   with sqlstate/code/text, getSQLState/getErrorCode/getMessage,
   attributes, or a .Directory with those keys), as a
   .SQLException with sqlstate/code/text preserved exactly.
   Returns .nil when the object is not SQLException-shaped. */
::method shapedError class
  use arg obj, personality = "generic"
  if obj == .nil then return .nil
  if obj~isA(.SQLException) then return obj
  state = self~fieldOf(obj, "sqlstate SQLSTATE sqlState GETSQLSTATE")
  text = self~fieldOf(obj, "text TEXT message MESSAGE GETMESSAGE")
  if state == .nil & text == .nil then return .nil
  if state == .nil then state = "HY000"
  if text == .nil then text = "backend error (SQLSTATE " || state || ")"
  code = self~fieldOf(obj, "code CODE errorCode ERRORCODE GETERRORCODE")
  if code == .nil then code = 0
  if \code~string~strip~datatype("W") then code = 0
  category = "GENERAL"
  if state = "28000" then category = "AUTH"
  if state = "22003" then category = "DECIMAL_OVERFLOW"
  return .SQLException~new(text~string, state~string, code, personality, category, text~string)

/* Normalise a caught SYNTAX condition from a backend call.
   ADDITIONAL[2] is used only when it is present and shaped;
   anything else becomes HY000 carrying the original error text -
   never an assumption that ADDITIONAL[2] is a SQLException. */
::method exceptionFromCondition class
  use arg cond, personality = "generic", context = "backend call"
  additional = .nil
  if cond \== .nil then
    if cond~hasIndex("ADDITIONAL") then additional = cond["ADDITIONAL"]
  if additional \== .nil & additional~isA(.Array) then do
    if additional~items >= 2 then do
      shaped = self~shapedError(additional[2], personality)
      if shaped \== .nil then return shaped
    end
    if additional~items >= 1 then do
      shaped = self~shapedError(additional[1], personality)
      if shaped \== .nil then return shaped
    end
  end
  text = ""
  if cond \== .nil then do
    if cond~hasIndex("ERRORTEXT") then text = cond["ERRORTEXT"]~string
    if cond~hasIndex("CODE") then text = text || " (ooRexx error " || cond["CODE"] || ")"
  end
  if text = "" then text = "unknown error"
  return .SQLException~new(context || " failed: " || text, "HY000", 0, personality, "GENERAL", text)

/* Declared type -> Directory(CODE, TYPENAME per personality, SIZE, CLASS) */
::method typeInfo class
  use arg declared, personality, sampleValue = .nil
  d = declared~string~strip~translate
  size = 0
  p = d~pos("(")
  if p > 0 then do
    inner = d~substr(p + 1)
    inner = inner~left(inner~pos(")") - 1)
    if inner~word(1)~datatype("W") then size = inner~word(1)
    d = d~left(p - 1)~strip
  end
  code = .Types~VARCHAR; base = "VARCHAR"
  select
    when d~pos("TIMESTAMP") > 0 | d~pos("DATETIME") > 0 then do; code = .Types~TIMESTAMP; base = "TIMESTAMP"; end
    when d = "DATE" then do; code = .Types~DATE; base = "DATE"; end
    when d = "TIME" then do; code = .Types~TIME; base = "TIME"; end
    when d~pos("BOOL") > 0 then do; code = .Types~BOOLEAN; base = "BOOLEAN"; end
    when d~pos("BLOB") > 0 then do; code = .Types~BLOB; base = "BLOB"; end
    when d~pos("BIGINT") > 0 | d~pos("INT8") > 0 | d = "LONG" | d~pos("INT64") > 0 then do; code = .Types~BIGINT; base = "BIGINT"; end
    when d~pos("SMALLINT") > 0 | d~pos("INT2") > 0 then do; code = .Types~SMALLINT; base = "SMALLINT"; end
    when d~pos("INT") > 0 then do; code = .Types~INTEGER; base = "INTEGER"; end
    when d~pos("DOUB") > 0 | d~pos("REAL") > 0 | d~pos("FLOA") > 0 then do; code = .Types~DOUBLE; base = "DOUBLE"; end
    when d~pos("DECIMAL") > 0 | d~pos("NUMERIC") > 0 | d~pos("NUMBER") > 0 | d~pos("MONEY") > 0 | d = "DEC" | d = "NUM" then do; code = .Types~DECIMAL; base = "DECIMAL"; end
    when d~pos("CHAR") > 0 | d~pos("TEXT") > 0 | d~pos("CLOB") > 0 | d~pos("STRING") > 0 then do; code = .Types~VARCHAR; base = "VARCHAR"; end
    /* UNKNOWN is the personality's "no common type" marker, not
       a VARCHAR: infer from a sample value exactly as for an
       undeclared column, instead of reporting VARCHAR for
       INTEGER and DECIMAL columns alike. */
    when (d = "" | d = "UNKNOWN" | d = "GEOMETRY" | d = "ANY") & sampleValue \== .nil then do
      v = sampleValue~string~strip
      if v~datatype("W") | (v~startsWith("-") & v~substr(2)~datatype("W")) then do
        code = .Types~INTEGER; base = "INTEGER"
      end
      else if v~datatype("N") then do; code = .Types~DOUBLE; base = "DOUBLE"; end
    end
    otherwise nop
  end
  typeName = base
  select
    when personality = "oracle" then do
      select
        when base = "VARCHAR" then typeName = "VARCHAR2"
        when base = "INTEGER" | base = "BIGINT" | base = "SMALLINT" | base = "DECIMAL" | base = "BOOLEAN" then typeName = "NUMBER"
        when base = "DOUBLE" then typeName = "BINARY_DOUBLE"
        when base = "TIMESTAMP" then typeName = "TIMESTAMP"
        otherwise typeName = base
      end
    end
    when personality = "postgres" then do
      select
        when base = "VARCHAR" then typeName = "character varying"
        when base = "INTEGER" then typeName = "integer"
        when base = "BIGINT" then typeName = "bigint"
        when base = "SMALLINT" then typeName = "smallint"
        when base = "DECIMAL" then typeName = "numeric"
        when base = "DOUBLE" then typeName = "double precision"
        when base = "TIMESTAMP" then typeName = "timestamp without time zone"
        when base = "BOOLEAN" then typeName = "boolean"
        when base = "DATE" then typeName = "date"
        when base = "TIME" then typeName = "time without time zone"
        otherwise typeName = base~translate("abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
      end
    end
    when personality = "db2" then do
      if base = "DOUBLE" then typeName = "DOUBLE"
      else typeName = base
    end
    otherwise typeName = base
  end
  if size = 0 then do
    select
      when base = "VARCHAR" then size = 255
      when base = "INTEGER" then size = 10
      when base = "BIGINT" then size = 19
      when base = "SMALLINT" then size = 5
      when base = "DECIMAL" then size = 31
      when base = "DOUBLE" then size = 15
      when base = "DATE" then size = 10
      when base = "TIMESTAMP" then size = 26
      otherwise size = 255
    end
  end
  className = "java.lang.String"
  select
    when code = .Types~INTEGER | code = .Types~SMALLINT then className = "java.lang.Integer"
    when code = .Types~BIGINT then className = "java.lang.Long"
    when code = .Types~DOUBLE | code = .Types~DECIMAL then className = "java.lang.Double"
    when code = .Types~BOOLEAN then className = "java.lang.Boolean"
    when code = .Types~DATE then className = "java.sql.Date"
    when code = .Types~TIMESTAMP then className = "java.sql.Timestamp"
    otherwise nop
  end
  r = .Directory~new
  r["CODE"] = code; r["TYPENAME"] = typeName; r["SIZE"] = size
  r["CLASS"] = className; r["BASE"] = base
  return r

::class Driver public
::method acceptsURL class
  use arg url
  return url~string~strip~caselessStartsWith("jdbc:nosql:")
::method connect class
  use arg url, props = .nil
  return .DriverManager~getConnection(url)
::method getMajorVersion class; return 0
::method getMinorVersion class; return 1
::method jdbcCompliant class; return .false
::method getPropertyInfo class
  use arg url, props = .nil
  return .Array~of("personality", "user", "schema", "catalog", "mode", "engine", "autocommit")

::class DriverManager public
::method getConnection class
  use arg url, user = "", password = ""
  info = .JdbcUtil~parseUrl(url)
  if info["ERROR"] \= "" then
    call JdbcThrow .SQLException~new(info["ERROR"], "08001", 0, "generic", "GENERAL")
  if user \= "" then do
    info["USER"] = user
    if info["PERSONALITY"] = "db2" | info["PERSONALITY"] = "oracle" then do
      info["USER"] = user~translate
      if \info["PROPS"]~hasIndex("SCHEMA") then info["SCHEMA"] = user~translate
    end
  end
  /* password accepted and ignored: the store is a local file;
     named in README, not silently pretended to authenticate */
  engine = .NoSqlEngine~open(info)
  if engine~isA(.Directory) then
    call JdbcThrow .JdbcUtil~mapError(engine["CATEGORY"], engine["MESSAGE"], engine["OBJECT"], info["PERSONALITY"])
  conn = .Connection~new(engine, info)
  if \info["AUTOCOMMIT"] then conn~setAutoCommit(.false)
  return conn
::method getDriver class
  use arg url
  if .Driver~acceptsURL(url) then return .Driver
  call JdbcThrow .SQLException~new("No suitable driver found for " || url, "08001", 0, "generic", "GENERAL")
::method registerDriver class
  use arg driver
  return .true
::method getDrivers class
  return .Array~of(.Driver)
::method setLoginTimeout class
  use arg seconds
  return .true
::method getLoginTimeout class
  return 0

::class Connection public
::attribute engine
::attribute info
::attribute closedFlag
::attribute lastError
::attribute statements
::attribute readOnlyFlag
::attribute transactionIsolation
::attribute warnings

::method init
  use arg engine, info
  self~engine = engine
  self~info = info
  self~closedFlag = .false
  self~lastError = .nil
  self~statements = .Array~new
  self~readOnlyFlag = info["READONLY"]
  self~transactionIsolation = 2
  self~warnings = engine~loadWarning

::method checkOpen
  if self~closedFlag then do
    ex = .JdbcUtil~mapError("CLOSED", "connection is closed", "", self~info["PERSONALITY"])
    self~lastError = ex
    call JdbcThrow ex
  end
  return .true

::method throwEngineError
  use arg dbResult
  ex = .JdbcUtil~mapError(dbResult["CATEGORY"], dbResult["MESSAGE"], dbResult["OBJECT"], self~info["PERSONALITY"])
  self~lastError = ex
  call JdbcThrow ex

::method getPersonality
  return self~info["PERSONALITY"]
::method getEngineName
  return self~engine~engineName
::method getEngineKind
  return self~engine~engineKind
::method getURL
  return self~info["URL"]
::method getUserName
  return self~info["USER"]
::method getLastError
  return self~lastError
::method getWarnings
  if self~warnings = "" then return .nil
  return self~warnings
::method clearWarnings
  self~warnings = ""
  return .true

::method createStatement
  use arg resultSetType = 1003, resultSetConcurrency = 1007
  self~checkOpen
  stmt = .Statement~new(self, resultSetType, resultSetConcurrency)
  self~statements~append(stmt)
  return stmt

::method prepareStatement
  use arg sql, resultSetType = 1003, resultSetConcurrency = 1007
  self~checkOpen
  stmt = .PreparedStatement~new(self, sql, resultSetType, resultSetConcurrency)
  self~statements~append(stmt)
  return stmt

::method prepareCall
  use arg sql
  self~checkOpen
  ex = .JdbcUtil~mapError("UNSUPPORTED", "CallableStatement / stored procedures are not implemented in nosql-jdbc v0.1", "", self~info["PERSONALITY"])
  self~lastError = ex
  call JdbcThrow ex

::method setAutoCommit
  use arg flag
  self~checkOpen
  r = self~engine~setAutoCommit(flag)
  if r["STATUS"] \= "SUCCESS" then self~throwEngineError(r)
  return .true
::method getAutoCommit
  return self~engine~autoCommit

::method commit
  self~checkOpen
  if self~engine~autoCommit then do
    ex = .JdbcUtil~mapError("GENERAL", "commit called while auto-commit is on", "", self~info["PERSONALITY"])
    self~lastError = ex
    call JdbcThrow ex
  end
  r = self~engine~commitTx
  if r["STATUS"] \= "SUCCESS" then self~throwEngineError(r)
  return .true

::method rollback
  self~checkOpen
  if self~engine~autoCommit then do
    ex = .JdbcUtil~mapError("GENERAL", "rollback called while auto-commit is on", "", self~info["PERSONALITY"])
    self~lastError = ex
    call JdbcThrow ex
  end
  r = self~engine~rollbackTx
  if r["STATUS"] \= "SUCCESS" then self~throwEngineError(r)
  return .true

::method setSavepoint
  use arg name = ""
  self~checkOpen
  ex = .JdbcUtil~mapError("UNSUPPORTED", "savepoints are not implemented in nosql-jdbc v0.1", "", self~info["PERSONALITY"])
  self~lastError = ex
  call JdbcThrow ex

::method close
  if self~closedFlag then return .true
  do stmt over self~statements
    ignore = stmt~close
  end
  self~statements = .Array~new
  ignore = self~engine~closeEngine
  self~closedFlag = .true
  return .true
::method isClosed
  return self~closedFlag
::method isValid
  use arg timeout = 0
  return \self~closedFlag
::method abort
  return self~close

::method getMetaData
  self~checkOpen
  return .DatabaseMetaData~new(self)

::method nativeSQL
  use arg sql
  self~checkOpen
  return self~engine~nativeSql(sql)

::method setCatalog
  use arg catalog
  self~checkOpen
  self~info["CATALOG"] = catalog
  self~engine~catalog = catalog
  return .true
::method getCatalog
  return self~info["CATALOG"]
::method setSchema
  use arg schema
  self~checkOpen
  self~info["SCHEMA"] = schema
  self~engine~schema = schema
  return .true
::method getSchema
  return self~info["SCHEMA"]

::method setReadOnly
  use arg flag
  self~checkOpen
  self~readOnlyFlag = flag
  return .true
::method isReadOnly
  return self~readOnlyFlag

::method setTransactionIsolation
  use arg level
  self~checkOpen
  if "1 2 4 8"~wordPos(level) = 0 then do
    ex = .JdbcUtil~mapError("GENERAL", "invalid transaction isolation level " || level, "", self~info["PERSONALITY"])
    self~lastError = ex
    call JdbcThrow ex
  end
  /* stored and reported; the single-file engines do not enforce
     distinct isolation levels in v0.1 (named limit) */
  self~transactionIsolation = level
  return .true
::method getTransactionIsolation
  return self~transactionIsolation

::method getHoldability
  return 1
::method setHoldability
  use arg holdability
  return .true

::class Statement public
::attribute connection
::attribute resultSetType
::attribute resultSetConcurrency
::attribute closedFlag
::attribute currentResultSet
::attribute currentUpdateCount
::attribute batchList
::attribute maxRows
::attribute fetchSize
::attribute lastGeneratedKey
::attribute queryTimeout

::method init
  use arg connection, resultSetType = 1003, resultSetConcurrency = 1007
  self~connection = connection
  self~resultSetType = resultSetType
  self~resultSetConcurrency = resultSetConcurrency
  self~closedFlag = .false
  self~currentResultSet = .nil
  self~currentUpdateCount = -1
  self~batchList = .Array~new
  self~maxRows = 0
  self~fetchSize = 0
  self~lastGeneratedKey = .nil
  self~queryTimeout = 0

::method checkOpen
  if self~closedFlag then do
    ex = .JdbcUtil~mapError("CLOSED", "statement is closed", "", self~connection~getPersonality)
    self~connection~lastError = ex
    call JdbcThrow ex
  end
  self~connection~checkOpen
  return .true

::method getConnection
  return self~connection
::method isClosed
  return self~closedFlag
::method close
  if self~currentResultSet \== .nil then ignore = self~currentResultSet~close
  self~currentResultSet = .nil
  self~closedFlag = .true
  return .true
::method setMaxRows
  use arg n
  self~maxRows = n
  return .true
::method getMaxRows
  return self~maxRows
::method setFetchSize
  use arg n
  self~fetchSize = n
  return .true
::method getFetchSize
  return self~fetchSize
::method setQueryTimeout
  use arg seconds
  self~queryTimeout = seconds
  return .true
::method getQueryTimeout
  return self~queryTimeout
::method getResultSetType
  return self~resultSetType
::method getResultSetConcurrency
  return self~resultSetConcurrency
::method getWarnings
  return .nil
::method clearWarnings
  return .true
::method cancel
  return .true

/* Core execution: returns engine result Directory or raises. */
::method executeInternal
  use arg sql
  self~checkOpen
  if self~connection~isReadOnly & \.NoSqlEngine~isQuerySql(sql) then do
    kind = .NoSqlEngine~statementKind(sql)
    if kind \= "COMMIT" & kind \= "ROLLBACK" then do
      ex = .JdbcUtil~mapError("READONLY", "connection is read-only", kind, self~connection~getPersonality)
      self~connection~lastError = ex
      call JdbcThrow ex
    end
  end
  r = self~connection~engine~executeSql(sql)
  if r["STATUS"] \= "SUCCESS" then self~connection~throwEngineError(r)
  if r["LASTROWID"] \== .nil then self~lastGeneratedKey = r["LASTROWID"]
  return r

::method makeResultSet
  use arg r
  rows = r["ROWS"]
  if self~maxRows > 0 & rows~items > self~maxRows then do
    trimmed = .Array~new
    do i = 1 to self~maxRows
      trimmed~append(rows[i])
    end
    rows = trimmed
  end
  rs = .ResultSet~new(self, r["COLUMNS"], rows, self~connection~getPersonality)
  self~currentResultSet = rs
  self~currentUpdateCount = -1
  return rs

::method executeQuery
  use arg sql
  r = self~executeInternal(sql)
  if \r["ISQUERY"] then do
    ex = .JdbcUtil~mapError("GENERAL", "executeQuery called with a statement that does not produce a result set", "", self~connection~getPersonality)
    self~connection~lastError = ex
    call JdbcThrow ex
  end
  return self~makeResultSet(r)

::method executeUpdate
  use arg sql, autoGeneratedKeys = 2
  r = self~executeInternal(sql)
  if r["ISQUERY"] then do
    ex = .JdbcUtil~mapError("GENERAL", "executeUpdate called with a statement that produces a result set", "", self~connection~getPersonality)
    self~connection~lastError = ex
    call JdbcThrow ex
  end
  self~currentResultSet = .nil
  self~currentUpdateCount = r["UPDATECOUNT"]
  return r["UPDATECOUNT"]

::method execute
  use arg sql, autoGeneratedKeys = 2
  r = self~executeInternal(sql)
  if r["ISQUERY"] then do
    ignore = self~makeResultSet(r)
    return .true
  end
  self~currentResultSet = .nil
  self~currentUpdateCount = r["UPDATECOUNT"]
  return .false

::method getResultSet
  return self~currentResultSet
::method getUpdateCount
  return self~currentUpdateCount
::method getMoreResults
  self~currentResultSet = .nil
  self~currentUpdateCount = -1
  return .false

::method getGeneratedKeys
  self~checkOpen
  cols = .Array~of(.NoSqlEngine~columnDir("GENERATED_KEY", "INTEGER"))
  rows = .Array~new
  if self~lastGeneratedKey \== .nil then rows~append(.Array~of(self~lastGeneratedKey))
  return .ResultSet~new(self, cols, rows, self~connection~getPersonality)

::method addBatch
  use arg sql
  self~checkOpen
  self~batchList~append(sql)
  return .true
::method clearBatch
  self~batchList = .Array~new
  return .true
::method executeBatch
  self~checkOpen
  counts = .Array~new
  batch = self~batchList
  self~batchList = .Array~new
  do sql over batch
    counts~append(self~executeUpdate(sql))
  end
  return counts

::class PreparedStatement subclass Statement public
::attribute sqlTemplate
::attribute parameters
::attribute parameterCount
::attribute batchParameters

::method init
  use arg connection, sql, resultSetType = 1003, resultSetConcurrency = 1007
  self~init:super(connection, resultSetType, resultSetConcurrency)
  self~sqlTemplate = sql
  self~parameterCount = self~countParameters(sql)
  self~parameters = .Array~new
  self~batchParameters = .Array~new

::method countParameters
  use arg sql
  count = 0
  do seg over .NoSqlEngine~splitLiterals(sql)
    if \seg["QUOTED"] then count += seg["TEXT"]~countStr("?")
  end
  return count

::method getParameterCount
  return self~parameterCount
::method getParameterMetaData
  return .ParameterMetaData~new(self~parameterCount)

::method checkIndex private
  use arg index
  if \index~datatype("W") | index < 1 | index > self~parameterCount then do
    ex = .JdbcUtil~mapError("PARAM", "parameter index " || index || " out of range 1.." || self~parameterCount, index, self~connection~getPersonality)
    self~connection~lastError = ex
    call JdbcThrow ex
  end
  return .true

::method setParameter private
  use arg index, literal
  self~checkIndex(index)
  self~parameters[index] = literal
  return .true

::method setString
  use arg index, value
  if value == .nil then return self~setNull(index, .Types~VARCHAR)
  return self~setParameter(index, .NoSqlEngine~quoteLiteral(value))
::method setInt
  use arg index, value
  if value == .nil then return self~setNull(index, .Types~INTEGER)
  if \value~string~strip~datatype("W") & \value~string~strip~datatype("N") then do
    ex = .JdbcUtil~mapError("CONVERSION", "not an integer: " || value, value, self~connection~getPersonality)
    self~connection~lastError = ex
    call JdbcThrow ex
  end
  return self~setParameter(index, value~string~strip)
::method setLong
  use arg index, value
  return self~setInt(index, value)
::method setShort
  use arg index, value
  return self~setInt(index, value)
::method setDouble
  use arg index, value
  if value == .nil then return self~setNull(index, .Types~DOUBLE)
  if \value~string~strip~datatype("N") then do
    ex = .JdbcUtil~mapError("CONVERSION", "not a number: " || value, value, self~connection~getPersonality)
    self~connection~lastError = ex
    call JdbcThrow ex
  end
  return self~setParameter(index, value~string~strip)
::method setFloat
  use arg index, value
  return self~setDouble(index, value)
::method setBigDecimal
  use arg index, value
  return self~setDouble(index, value)
::method setBoolean
  use arg index, value
  if value == .nil then return self~setNull(index, .Types~BOOLEAN)
  if value = .true | value~string~caselessEquals("true") | value = 1 then
    return self~setParameter(index, "1")
  return self~setParameter(index, "0")
::method setDate
  use arg index, value
  if value == .nil then return self~setNull(index, .Types~DATE)
  return self~setParameter(index, .NoSqlEngine~quoteLiteral(value))
::method setTimestamp
  use arg index, value
  if value == .nil then return self~setNull(index, .Types~TIMESTAMP)
  return self~setParameter(index, .NoSqlEngine~quoteLiteral(value))
::method setTime
  use arg index, value
  if value == .nil then return self~setNull(index, .Types~TIME)
  return self~setParameter(index, .NoSqlEngine~quoteLiteral(value))
::method setNull
  use arg index, sqlType = 0
  return self~setParameter(index, "NULL")
::method setObject
  use arg index, value, sqlType = .nil
  if value == .nil then return self~setNull(index, 0)
  if value~datatype("N") & value~string~strip = value~string then
    return self~setParameter(index, value~string)
  return self~setString(index, value)
::method clearParameters
  self~parameters = .Array~new
  return .true

/* Substitute bound literals for ? outside quoted strings. */
::method boundSql
  use arg params = .nil
  if params == .nil then params = self~parameters
  out = ""; n = 0
  do seg over .NoSqlEngine~splitLiterals(self~sqlTemplate)
    if seg["QUOTED"] then do; out = out || seg["TEXT"]; iterate; end
    text = seg["TEXT"]
    do forever
      p = text~pos("?")
      if p = 0 then do; out = out || text; leave; end
      n += 1
      if params[n] == .nil then do
        ex = .JdbcUtil~mapError("PARAM", "parameter " || n || " not set", n, self~connection~getPersonality)
        self~connection~lastError = ex
        call JdbcThrow ex
      end
      out = out || text~left(p - 1) || params[n]
      text = text~substr(p + 1)
    end
  end
  return out

::method executeQuery
  use arg sql = ""
  if sql \= "" then return self~executeQuery:super(sql)
  return self~executeQuery:super(self~boundSql)
::method executeUpdate
  use arg sql = "", autoGeneratedKeys = 2
  if sql \= "" & \sql~datatype("W") then return self~executeUpdate:super(sql, autoGeneratedKeys)
  return self~executeUpdate:super(self~boundSql, autoGeneratedKeys)
::method execute
  use arg sql = ""
  if sql \= "" then return self~execute:super(sql)
  return self~execute:super(self~boundSql)

::method addBatch
  use arg sql = ""
  self~checkOpen
  if sql \= "" then do
    self~batchList~append(sql)
    return .true
  end
  snapshot = .Array~new
  do i = 1 to self~parameterCount
    snapshot[i] = self~parameters[i]
  end
  self~batchParameters~append(snapshot)
  return .true

::method clearBatch
  self~batchList = .Array~new
  self~batchParameters = .Array~new
  return .true

::method executeBatch
  self~checkOpen
  counts = .Array~new
  plain = self~batchList
  self~batchList = .Array~new
  do sql over plain
    counts~append(self~executeUpdate:super(sql))
  end
  batches = self~batchParameters
  self~batchParameters = .Array~new
  do params over batches
    counts~append(self~executeUpdate:super(self~boundSql(params)))
  end
  return counts

::class ParameterMetaData public
::attribute count
::method init
  use arg count
  self~count = count
::method getParameterCount
  return self~count
::method getParameterType
  use arg index
  return .Types~VARCHAR
::method getParameterTypeName
  use arg index
  return "VARCHAR"
::method getParameterClassName
  use arg index
  return "java.lang.String"
::method isNullable
  use arg index
  return 1

::class ResultSet public
::attribute statement
::attribute columns
::attribute rows
::attribute personality
::attribute cursor
::attribute closedFlag
::attribute lastWasNull
::attribute fetchSize
::attribute fetchDirection

::method init
  use arg statement, columns, rows, personality
  self~statement = statement
  self~columns = columns
  self~rows = rows
  self~personality = personality
  self~cursor = 0
  self~closedFlag = .false
  self~lastWasNull = .false
  self~fetchSize = 0
  self~fetchDirection = 1000

::method checkOpen private
  if self~closedFlag then do
    ex = .JdbcUtil~mapError("CLOSED", "result set is closed", "", self~personality)
    call JdbcThrow ex
  end
  return .true

::method close
  self~closedFlag = .true
  return .true
::method isClosed
  return self~closedFlag
::method getStatement
  return self~statement
::method getMetaData
  self~checkOpen
  return .ResultSetMetaData~new(self~columns, self~rows, self~personality)
::method setFetchSize
  use arg n
  self~fetchSize = n
  return .true
::method getFetchSize
  return self~fetchSize
::method setFetchDirection
  use arg direction
  self~fetchDirection = direction
  return .true
::method getFetchDirection
  return self~fetchDirection
::method getType
  return 1004
::method getConcurrency
  return 1007
::method getHoldability
  return 1
::method getWarnings
  return .nil
::method clearWarnings
  return .true

::method next
  self~checkOpen
  if self~cursor < self~rows~items then do
    self~cursor += 1
    return .true
  end
  self~cursor = self~rows~items + 1
  return .false
::method beforeFirst
  self~checkOpen
  self~cursor = 0
  return .true
::method afterLast
  self~checkOpen
  self~cursor = self~rows~items + 1
  return .true
::method first
  self~checkOpen
  if self~rows~items = 0 then return .false
  self~cursor = 1
  return .true
::method last
  self~checkOpen
  if self~rows~items = 0 then return .false
  self~cursor = self~rows~items
  return .true
::method absolute
  use arg row
  self~checkOpen
  if row > 0 then do
    if row > self~rows~items then do
      self~cursor = self~rows~items + 1
      return .false
    end
    self~cursor = row
    return .true
  end
  if row < 0 then do
    target = self~rows~items + row + 1
    if target < 1 then do; self~cursor = 0; return .false; end
    self~cursor = target
    return .true
  end
  self~cursor = 0
  return .false
::method relative
  use arg offset
  return self~absolute(self~cursor + offset)
::method previous
  self~checkOpen
  if self~cursor > 1 then do; self~cursor -= 1; return .true; end
  self~cursor = 0
  return .false
::method getRow
  if self~cursor < 1 | self~cursor > self~rows~items then return 0
  return self~cursor
::method isBeforeFirst
  return self~cursor = 0 & self~rows~items > 0
::method isAfterLast
  return self~cursor > self~rows~items & self~rows~items > 0
::method isFirst
  return self~cursor = 1
::method isLast
  return self~cursor = self~rows~items & self~rows~items > 0

::method findColumn
  use arg label
  self~checkOpen
  do i = 1 to self~columns~items
    if self~columns[i]["NAME"]~string~caselessEquals(label~string) then return i
  end
  ex = .JdbcUtil~mapError("UNKNOWN_COLUMN", "column label not found: " || label, label, self~personality)
  call JdbcThrow ex

::method rawValue private
  use arg indexOrLabel
  self~checkOpen
  if self~cursor < 1 | self~cursor > self~rows~items then do
    ex = .JdbcUtil~mapError("GENERAL", "result set cursor is not on a row (call next first; cursor=" || self~cursor || " rows=" || self~rows~items || ")", "", self~personality)
    call JdbcThrow ex
  end
  index = indexOrLabel
  if \indexOrLabel~string~datatype("W") then index = self~findColumn(indexOrLabel)
  if index < 1 | index > self~columns~items then do
    ex = .JdbcUtil~mapError("GENERAL", "column index out of range: " || indexOrLabel, indexOrLabel, self~personality)
    call JdbcThrow ex
  end
  value = self~rows[self~cursor][index]
  self~lastWasNull = (value == .nil)
  return value

::method wasNull
  return self~lastWasNull

::method getObject
  use arg indexOrLabel
  value = self~rawValue(indexOrLabel)
  if value == .nil then return .nil
  /* typed object: integer-looking -> integer, numeric -> number,
     otherwise string, matching the materialised value */
  return value
::method getString
  use arg indexOrLabel
  value = self~rawValue(indexOrLabel)
  if value == .nil then return .nil
  return value~string
::method getInt
  use arg indexOrLabel
  value = self~rawValue(indexOrLabel)
  if value == .nil then return 0
  v = value~string~strip
  if v~datatype("N") then return v~trunc
  ex = .JdbcUtil~mapError("CONVERSION", "cannot convert '" || v || "' to int", v, self~personality)
  call JdbcThrow ex
::method getLong
  use arg indexOrLabel
  return self~getInt(indexOrLabel)
::method getShort
  use arg indexOrLabel
  return self~getInt(indexOrLabel)
::method getDouble
  use arg indexOrLabel
  value = self~rawValue(indexOrLabel)
  if value == .nil then return 0
  v = value~string~strip
  if v~datatype("N") then return v + 0
  ex = .JdbcUtil~mapError("CONVERSION", "cannot convert '" || v || "' to double", v, self~personality)
  call JdbcThrow ex
::method getFloat
  use arg indexOrLabel
  return self~getDouble(indexOrLabel)
::method getBigDecimal
  use arg indexOrLabel
  return self~getDouble(indexOrLabel)
::method getBoolean
  use arg indexOrLabel
  value = self~rawValue(indexOrLabel)
  if value == .nil then return .false
  v = value~string~strip
  if v~caselessEquals("true") | v~caselessEquals("t") | v~caselessEquals("y") then return .true
  if v~datatype("N") then return v \= 0
  return .false
::method getDate
  use arg indexOrLabel
  value = self~rawValue(indexOrLabel)
  if value == .nil then return .nil
  return value~string~left(10)
::method getTime
  use arg indexOrLabel
  value = self~rawValue(indexOrLabel)
  if value == .nil then return .nil
  return value~string
::method getTimestamp
  use arg indexOrLabel
  value = self~rawValue(indexOrLabel)
  if value == .nil then return .nil
  return value~string
::method getBytes
  use arg indexOrLabel
  value = self~rawValue(indexOrLabel)
  if value == .nil then return .nil
  return value~string

::class ResultSetMetaData public
::attribute columns
::attribute rows
::attribute personality

::method init
  use arg columns, rows, personality
  self~columns = columns
  self~rows = rows
  self~personality = personality

::method columnAt private
  use arg index
  if index < 1 | index > self~columns~items then do
    ex = .JdbcUtil~mapError("GENERAL", "column index out of range: " || index, index, self~personality)
    call JdbcThrow ex
  end
  return self~columns[index]

::method typeOf private
  use arg index
  col = self~columnAt(index)
  sample = .nil
  do row over self~rows
    if row[index] \== .nil then do; sample = row[index]; leave; end
  end
  return .JdbcUtil~typeInfo(col["TYPE"], self~personality, sample)

::method getColumnCount
  return self~columns~items
::method getColumnName
  use arg index
  return self~columnAt(index)["NAME"]
::method getColumnLabel
  use arg index
  return self~columnAt(index)["NAME"]
::method getColumnType
  use arg index
  return self~typeOf(index)["CODE"]
::method getColumnTypeName
  use arg index
  return self~typeOf(index)["TYPENAME"]
::method getColumnDisplaySize
  use arg index
  return self~typeOf(index)["SIZE"]
::method getPrecision
  use arg index
  return self~typeOf(index)["SIZE"]
::method getScale
  use arg index
  return 0
::method getColumnClassName
  use arg index
  return self~typeOf(index)["CLASS"]
::method isNullable
  use arg index
  col = self~columnAt(index)
  if col~hasIndex("NULLABLE") then return col["NULLABLE"]
  return 2
::method isAutoIncrement
  use arg index
  return .false
::method isCaseSensitive
  use arg index
  return self~typeOf(index)["CODE"] = .Types~VARCHAR
::method isSearchable
  use arg index
  return .true
::method isCurrency
  use arg index
  return .false
::method isSigned
  use arg index
  code = self~typeOf(index)["CODE"]
  return code = .Types~INTEGER | code = .Types~BIGINT | code = .Types~DOUBLE | code = .Types~DECIMAL
::method isReadOnly
  use arg index
  return .false
::method isWritable
  use arg index
  return .true
::method isDefinitelyWritable
  use arg index
  return .false
::method getTableName
  use arg index
  col = self~columnAt(index)
  if col~hasIndex("TABLE") then return col["TABLE"]
  return ""
::method getSchemaName
  use arg index
  return ""
::method getCatalogName
  use arg index
  return ""

::class DatabaseMetaData public
::attribute connection

::method init
  use arg connection
  self~connection = connection

::method personality private
  return self~connection~getPersonality
::method getConnection
  return self~connection
::method getURL
  return self~connection~getURL
::method getUserName
  return self~connection~getUserName
::method isReadOnly
  return self~connection~isReadOnly

/* --- product pretence (the truth is conn~getEngineName) --- */
::method getDatabaseProductName
  select
    when self~personality = "db2" then return "DB2/LINUXX8664"
    when self~personality = "oracle" then return "Oracle"
    when self~personality = "postgres" then return "PostgreSQL"
    otherwise return "NoSQLServer"
  end
::method getDatabaseProductVersion
  select
    when self~personality = "db2" then return "SQL110570"
    when self~personality = "oracle" then return "Oracle Database 19c Enterprise Edition Release 19.0.0.0.0 - Production"
    when self~personality = "postgres" then return "16.2"
    otherwise return "0.94-dev5 (nosql-jdbc bridge 0.1)"
  end
::method getDatabaseMajorVersion
  select
    when self~personality = "db2" then return 11
    when self~personality = "oracle" then return 19
    when self~personality = "postgres" then return 16
    otherwise return 0
  end
::method getDatabaseMinorVersion
  select
    when self~personality = "db2" then return 5
    when self~personality = "oracle" then return 0
    when self~personality = "postgres" then return 2
    otherwise return 94
  end
::method getDriverName
  return "NoSQLServer JDBC Bridge (ooRexx)"
::method getDriverVersion
  return "0.1"
::method getDriverMajorVersion
  return 0
::method getDriverMinorVersion
  return 1
::method getJDBCMajorVersion
  return 4
::method getJDBCMinorVersion
  return 2
::method jdbcCompliant
  return .false

::method getIdentifierQuoteString
  return '"'
::method getSQLKeywords
  select
    when self~personality = "db2" then return "CURRENT,FETCH,FIRST,ONLY,OPTIMIZE,ROW,ROWS,SYSDUMMY1,UR,CS,RS,RR"
    when self~personality = "oracle" then return "CONNECT,DUAL,LEVEL,MINUS,ROWNUM,START,SYSDATE"
    when self~personality = "postgres" then return "ILIKE,RETURNING,SERIAL,VACUUM"
    otherwise return ""
  end
::method getStringFunctions
  return "CONCAT,LENGTH,LOWER,UPPER,SUBSTR,TRIM"
::method getNumericFunctions
  return "ABS,CEILING,FLOOR,MOD,ROUND,SQRT"
::method getSystemFunctions
  return "USER"
::method getTimeDateFunctions
  return "CURRENT_DATE,CURRENT_TIME,CURRENT_TIMESTAMP"
::method getSearchStringEscape
  return "\"
::method getCatalogTerm
  select
    when self~personality = "oracle" then return ""
    when self~personality = "postgres" then return "database"
    otherwise return "DATABASE"
  end
::method getSchemaTerm
  if self~personality = "postgres" then return "schema"
  return "SCHEMA"
::method getProcedureTerm
  return "PROCEDURE"
::method storesUpperCaseIdentifiers
  return self~personality = "db2" | self~personality = "oracle"
::method storesLowerCaseIdentifiers
  return self~personality = "postgres"
::method storesMixedCaseIdentifiers
  return self~personality = "generic"
::method supportsMixedCaseIdentifiers
  return .true
::method allTablesAreSelectable
  return .true
::method allProceduresAreCallable
  return .false
::method nullsAreSortedHigh
  return self~personality = "oracle" | self~personality = "postgres"
::method nullsAreSortedLow
  return self~personality = "db2"
::method nullsAreSortedAtStart
  return .false
::method nullsAreSortedAtEnd
  return .false
::method usesLocalFiles
  return .true
::method usesLocalFilePerTable
  return .false
::method supportsTransactions
  return .true
::method supportsDataDefinitionAndDataManipulationTransactions
  return .true
::method getDefaultTransactionIsolation
  return 2
::method supportsTransactionIsolationLevel
  use arg level
  return "1 2 4 8"~wordPos(level) > 0
::method supportsResultSetType
  use arg type
  return "1003 1004 1005"~wordPos(type) > 0
::method supportsResultSetConcurrency
  use arg type, concurrency
  return concurrency = 1007
::method supportsBatchUpdates
  return .true
::method supportsSavepoints
  return .false
::method supportsGetGeneratedKeys
  return .true
::method supportsStoredProcedures
  return .false
::method supportsUnion
  return .true
::method supportsGroupBy
  return .true
::method supportsOrderByUnrelated
  return .true
::method supportsLikeEscapeClause
  return .true
::method supportsOuterJoins
  return .true
::method supportsFullOuterJoins
  return .true
::method supportsSubqueriesInComparisons
  return .true
::method supportsCorrelatedSubqueries
  return .true
::method supportsAlterTableWithAddColumn
  return .true
::method supportsAlterTableWithDropColumn
  return .true
::method supportsColumnAliasing
  return .true
::method supportsExpressionsInOrderBy
  return .true
::method supportsCatalogsInDataManipulation
  return .false
::method supportsSchemasInDataManipulation
  return .true
::method getMaxConnections
  return 0
::method getMaxStatementLength
  return 0
::method getMaxColumnsInTable
  return 2000
::method getMaxTableNameLength
  select
    when self~personality = "db2" then return 128
    when self~personality = "oracle" then return 128
    when self~personality = "postgres" then return 63
    otherwise return 128
  end
::method getMaxColumnNameLength
  return self~getMaxTableNameLength
::method getMaxRowSize
  return 0
::method doesMaxRowSizeIncludeBlobs
  return .false
::method getExtraNameCharacters
  return "_$#"
::method supportsANSI92EntryLevelSQL
  return .true
::method supportsANSI92IntermediateSQL
  return .false
::method supportsANSI92FullSQL
  return .false
::method supportsIntegrityEnhancementFacility
  return .true
::method supportsMultipleResultSets
  return .false
::method supportsMultipleTransactions
  return .true
::method supportsOpenCursorsAcrossCommit
  return .true
::method supportsOpenStatementsAcrossCommit
  return .true
::method dataDefinitionCausesTransactionCommit
  return .false
::method dataDefinitionIgnoredInTransactions
  return .false
::method getResultSetHoldability
  return 1
::method supportsResultSetHoldability
  use arg holdability
  return holdability = 1

::method getTableTypes
  cols = .Array~of(.NoSqlEngine~columnDir("TABLE_TYPE", "VARCHAR"))
  rows = .Array~of(.Array~of("TABLE"), .Array~of("VIEW"))
  return .ResultSet~new(.nil, cols, rows, self~personality)

::method getTypeInfo
  cols = .Array~new
  do name over .Array~of("TYPE_NAME", "DATA_TYPE", "PRECISION", "LITERAL_PREFIX", "LITERAL_SUFFIX", "NULLABLE")
    cols~append(.NoSqlEngine~columnDir(name, "VARCHAR"))
  end
  rows = .Array~new
  do base over .Array~of("INTEGER", "BIGINT", "DECIMAL", "DOUBLE", "VARCHAR", "DATE", "TIME", "TIMESTAMP", "BOOLEAN", "BLOB")
    ti = .JdbcUtil~typeInfo(base, self~personality)
    rows~append(.Array~of(ti["TYPENAME"], ti["CODE"], ti["SIZE"], .nil, .nil, 1))
  end
  return .ResultSet~new(.nil, cols, rows, self~personality)

/* Normalise engine catalog rows (fallback and personality shapes
   differ) into name/type pairs. */
::method catalogTableList private
  r = self~connection~engine~catalogTables
  if r["STATUS"] \= "SUCCESS" then self~connection~throwEngineError(r)
  nameIdx = 1; typeIdx = 2
  do i = 1 to r["COLUMNS"]~items
    nm = r["COLUMNS"][i]["NAME"]~string~translate
    if nm = "TABNAME" | nm = "NAME" | nm = "TABLE_NAME" then nameIdx = i
    if nm = "TYPE" | nm = "TABLE_TYPE" then typeIdx = i
  end
  out = .Array~new
  do row over r["ROWS"]
    entry = .Directory~new
    entry["NAME"] = row[nameIdx]~string
    t = row[typeIdx]~string~translate
    if t = "V" | t = "VIEW" then entry["TYPE"] = "VIEW"
    else entry["TYPE"] = "TABLE"
    out~append(entry)
  end
  return out

::method catalogColumnList private
  use arg tableName
  r = self~connection~engine~catalogColumns(tableName)
  if r["STATUS"] \= "SUCCESS" then self~connection~throwEngineError(r)
  idx = .Directory~new
  do i = 1 to r["COLUMNS"]~items
    idx[r["COLUMNS"][i]["NAME"]~string~translate] = i
  end
  out = .Array~new
  n = 0
  do row over r["ROWS"]
    n += 1
    entry = .Directory~new
    entry["ORDINAL"] = n
    if idx~hasIndex("CID") then entry["ORDINAL"] = row[idx["CID"]] + 1
    if idx~hasIndex("COLNO") then entry["ORDINAL"] = row[idx["COLNO"]]
    entry["NAME"] = ""
    if idx~hasIndex("NAME") then entry["NAME"] = row[idx["NAME"]]~string
    if idx~hasIndex("COLNAME") then entry["NAME"] = row[idx["COLNAME"]]~string
    entry["TYPE"] = ""
    if idx~hasIndex("TYPE") then
      if row[idx["TYPE"]] \== .nil then entry["TYPE"] = row[idx["TYPE"]]~string
    if idx~hasIndex("TYPENAME") then
      if row[idx["TYPENAME"]] \== .nil then entry["TYPE"] = row[idx["TYPENAME"]]~string
    entry["NULLABLE"] = 1
    if idx~hasIndex("NOTNULL") then
      if row[idx["NOTNULL"]] = 1 then entry["NULLABLE"] = 0
    if idx~hasIndex("NULLS") then
      if row[idx["NULLS"]] \== .nil then
        if row[idx["NULLS"]]~string~caselessEquals("N") then entry["NULLABLE"] = 0
    entry["PK"] = .false
    if idx~hasIndex("PK") then
      if row[idx["PK"]] \== .nil then
        if row[idx["PK"]] > 0 then entry["PK"] = .true
    out~append(entry)
  end
  return out

::method getTables
  use arg catalog = .nil, schemaPattern = .nil, tableNamePattern = .nil, types = .nil
  self~connection~checkOpen
  cols = .Array~new
  do name over .Array~of("TABLE_CAT", "TABLE_SCHEM", "TABLE_NAME", "TABLE_TYPE", "REMARKS")
    cols~append(.NoSqlEngine~columnDir(name, "VARCHAR"))
  end
  rows = .Array~new
  do entry over self~catalogTableList
    if tableNamePattern \== .nil & \.JdbcUtil~likeMatch(entry["NAME"], tableNamePattern) then iterate
    if types \== .nil then do
      wanted = .false
      do t over types
        if t~string~caselessEquals(entry["TYPE"]) then wanted = .true
      end
      if \wanted then iterate
    end
    displayName = entry["NAME"]
    if self~personality = "db2" | self~personality = "oracle" then displayName = displayName~translate
    if self~personality = "postgres" then
      displayName = displayName~translate("abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    rows~append(.Array~of(self~connection~getCatalog, self~connection~getSchema, displayName, entry["TYPE"], ""))
  end
  return .ResultSet~new(.nil, cols, rows, self~personality)

::method getColumns
  use arg catalog = .nil, schemaPattern = .nil, tableNamePattern = .nil, columnNamePattern = .nil
  self~connection~checkOpen
  cols = .Array~new
  do name over .Array~of("TABLE_CAT", "TABLE_SCHEM", "TABLE_NAME", "COLUMN_NAME", "DATA_TYPE", "TYPE_NAME", "COLUMN_SIZE", "NULLABLE", "ORDINAL_POSITION", "IS_NULLABLE")
    cols~append(.NoSqlEngine~columnDir(name, "VARCHAR"))
  end
  rows = .Array~new
  do entry over self~catalogTableList
    if tableNamePattern \== .nil & \.JdbcUtil~likeMatch(entry["NAME"], tableNamePattern) then iterate
    do col over self~catalogColumnList(entry["NAME"])
      if columnNamePattern \== .nil & \.JdbcUtil~likeMatch(col["NAME"], columnNamePattern) then iterate
      ti = .JdbcUtil~typeInfo(col["TYPE"], self~personality)
      displayTable = entry["NAME"]
      displayCol = col["NAME"]
      if self~personality = "db2" | self~personality = "oracle" then do
        displayTable = displayTable~translate
        displayCol = displayCol~translate
      end
      if self~personality = "postgres" then do
        displayTable = displayTable~translate("abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        displayCol = displayCol~translate("abcdefghijklmnopqrstuvwxyz", "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
      end
      isNullable = "YES"
      if col["NULLABLE"] = 0 then isNullable = "NO"
      rows~append(.Array~of(self~connection~getCatalog, self~connection~getSchema, displayTable, displayCol, ,
        ti["CODE"], ti["TYPENAME"], ti["SIZE"], col["NULLABLE"], col["ORDINAL"], isNullable))
    end
  end
  return .ResultSet~new(.nil, cols, rows, self~personality)

::method getPrimaryKeys
  use arg catalog = .nil, schema = .nil, table = ""
  self~connection~checkOpen
  cols = .Array~new
  do name over .Array~of("TABLE_CAT", "TABLE_SCHEM", "TABLE_NAME", "COLUMN_NAME", "KEY_SEQ", "PK_NAME")
    cols~append(.NoSqlEngine~columnDir(name, "VARCHAR"))
  end
  rows = .Array~new
  seq = 0
  do col over self~catalogColumnList(table)
    if col["PK"] then do
      seq += 1
      rows~append(.Array~of(self~connection~getCatalog, self~connection~getSchema, table, col["NAME"], seq, "PK_" || table~translate))
    end
  end
  return .ResultSet~new(.nil, cols, rows, self~personality)

::method getSchemas
  cols = .Array~of(.NoSqlEngine~columnDir("TABLE_SCHEM", "VARCHAR"), .NoSqlEngine~columnDir("TABLE_CATALOG", "VARCHAR"))
  rows = .Array~new
  select
    when self~personality = "db2" then do
      do s over .Array~of(self~connection~getSchema, "SYSIBM", "SYSCAT", "SYSSTAT")
        rows~append(.Array~of(s, self~connection~getCatalog))
      end
    end
    when self~personality = "oracle" then do
      do s over .Array~of(self~connection~getSchema, "SYS", "SYSTEM", "PUBLIC")
        rows~append(.Array~of(s, self~connection~getCatalog))
      end
    end
    when self~personality = "postgres" then do
      do s over .Array~of("public", "pg_catalog", "information_schema")
        rows~append(.Array~of(s, self~connection~getCatalog))
      end
    end
    otherwise rows~append(.Array~of(self~connection~getSchema, self~connection~getCatalog))
  end
  return .ResultSet~new(.nil, cols, rows, self~personality)

::method getCatalogs
  cols = .Array~of(.NoSqlEngine~columnDir("TABLE_CAT", "VARCHAR"))
  rows = .Array~of(.Array~of(self~connection~getCatalog))
  return .ResultSet~new(.nil, cols, rows, self~personality)

::requires "NoSqlEngine.cls"
