/* MySQLDialect.cls - what one connection says in MySQL's language, done with the engine.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). msqlshim v0.22-dev5.
   run() gives an answer: a MySQLAnswer, or .nil when the wire server answers this statement itself. */
::requires "NoSQLServer.cls"
::requires "MySQLText.cls"
::requires "MySQLHouse.cls"
::options digits 40

::class MySQLAnswer public
::attribute kind
::attribute rows
::attribute affected
::attribute insertId
::attribute info
::method init
  self~kind = "OK"; self~rows = .nil; self~affected = 0; self~insertId = 0; self~info = ""
::method done class
  use strict arg affected = 0, insertId = 0, info = ""
  a = self~new; a~affected = affected; a~insertId = insertId; a~info = info; return a
::method result class
  use strict arg found
  a = self~new; a~kind = "ROWS"; a~rows = found; return a
/* names, types and rows of plain values */
::method table class
  use strict arg names, types, rows
  out = .array~new; keys = .array~new
  do i = 1 to names~items
    k = names[i]; if keys~hasItem(k) then k = names[i]" ("i")"
    keys~append(k)
  end
  do r over rows
    v = .table~new; do i = 1 to keys~items; v[keys[i]] = .nil; if r[i] \== .nil then v[keys[i]] = .MySQLText~pack(r[i]~string); end
    out~append(.NoSQLDatabaseCoreRow~new(.DatabaseRow~new(v), keys))
  end
  return self~result(.NoSQLDatabaseCoreQueryResult~new(.Error~SUCCESS, .Error~SUCCESS, keys, out, types))

/* numbers of a DECIMAL column, compared exactly. The engine compares nine digits, and an UPDATE or DELETE
   would then reach rows that it must not reach. */
::class MySQLExact subclass SQLPredicate
::method init
  expose column operator value
  use strict arg column, operator, value
::method evaluate
  expose column operator value
  use arg row, definition
  numeric digits 80
  old = row[definition~column(column)~name]
  if old == .nil | value == .nil then return .nil
  select case operator
    when "=" then return old = value
    when "<>", "!=" then return old \= value
    when "<" then return old < value
    when "<=" then return old <= value
    when ">" then return old > value
    otherwise return old >= value
  end

/* true for a row that an assignment would change */
::class MySQLDiffers subclass SQLPredicate
::method init
  expose column value
  use strict arg column, value
::method evaluate
  expose column value
  use arg row, definition
  old = row[definition~column(column)~name]
  if old == .nil | value == .nil then return \(old == value)
  return old~string \== value~string

::class MySQLSession public
::attribute database
::attribute autocommit get
::attribute warnings get
::attribute foundRows
::attribute killed get
::attribute multi
::method init
  expose house server id database autocommit engine stage signature place savepoints lastId rowCount warnings wait foundRows began locked multi killed interrupted
  use strict arg house, server, id
  killed = .false; interrupted = .false
  database = house~HOME; lastId = 0; rowCount = -1; foundRows = .false; multi = .false
  self~defaults
::method defaults private
  expose autocommit engine stage signature place savepoints warnings wait began locked
  autocommit = .true; engine = .nil; stage = ""; signature = ""; place = ""; savepoints = .array~new; warnings = .array~new
  wait = 50; began = .false; locked = .false
::method reset
  expose lastId rowCount
  self~rollback; self~defaults; lastId = 0; rowCount = -1
/* KILL, by another connection that holds the gate: no statement of this one is at work now, at most it waits for the lock */
::method kill unguarded
  expose killed interrupted
  use strict arg whole
  interrupted = .true
  if whole then do; killed = .true; self~rollback; end
::method stopped unguarded
  expose interrupted
  return interrupted
/* the status word of an OK packet */
::method status
  expose autocommit began
  return 2 * autocommit + began
::method useDatabase
  expose house database
  use strict arg name
  house~check(name); self~commitForDdl; database = name

::method live
  expose house database
  return house~engine(database)
/* the engine that this connection reads: its working copy, or the database */
::method reading
  expose stage engine place
  if stage \== "" then if place == self~live~root then return engine
  return self~live

::method lockOne private
  expose house place locked wait id
  live = self~live
  if locked then do
    if place == live~root then return
    .MySQLFault~unsupported("one transaction in two databases")
  end
  house~lock(live~root, id, wait, self); place = live~root; locked = .true
/* the engine to write with. Inside a transaction this is a copy of the database, which nobody else sees. */
::method writing private
  expose house stage engine signature began autocommit place
  self~lockOne
  if autocommit, \began then return self~live
  began = .true
  if stage == "" then do
    signature = .DatabaseFileSystem~signature(place)
    stage = house~copy(place); engine = .FileDatabaseEngine~new(stage)
  end
  return engine
::method release private
  expose house stage engine signature began place locked savepoints id tables
  do s over savepoints; if s[2] \== "" then house~discard(s[2]); end
  savepoints = .array~new; stage = ""; engine = .nil; signature = ""; began = .false
  if locked then house~unlock(place, id)
  locked = .false; place = ""; tables = .false
::method commit
  expose house stage signature
  signal on syntax name failed
  if stage \== "" then house~publish(self~live2, stage, signature)
  self~release; return
failed:
  self~release; raise propagate
::method live2 private
  expose place
  return .FileDatabaseEngine~new(place)
::method rollback
  expose house stage
  if stage \== "" then house~discard(stage)
  self~release
::method commitForDdl private
  expose began
  if began then self~commit

/* ---------- one statement ---------- */
::method run
  expose house warnings rowCount began multi killed interrupted
  use strict arg sql, parameters = .nil
  t = .MySQLText~tokens(sql)
  do while t~items > 0, t~lastItem~is(";"); t~delete(t~items); end
  if t~items = 0 then do
    if sql~pos("/*!") > 0 | sql~strip~right(1) == ";" then return .MySQLAnswer~done
    .MySQLFault~raise(1065, "42000", "Query was empty")
  end
  do i = 1 to t~items
    if t[i]~is(";") then do
      if multi then .MySQLFault~unsupported("several statements in one query")
      .MySQLFault~syntax(t[min(i + 1, t~items)]~raw)
    end
  end
  if parameters \== .nil then self~bind(t, parameters)
  home = self~elsewhere(t)
  if \(t[1]~is("SHOW") & t~items > 1) then warnings = .array~new
  gate = house~gate; ticket = .nil; interrupted = .false
  signal on syntax name broken
  self~before(t)
  if killed then .MySQLFault~raise(1317, "70100", "Query execution was interrupted")
  if \self~quiet(t) then ticket = gate~enter
  answer = self~perform(t)
  if ticket \== .nil then gate~leave(ticket)
  ticket = .nil
  if answer \== .nil then do
    rowCount = answer~affected; if answer~kind == "ROWS" then rowCount = -1
  end
  self~after; self~comeHome(home)
  return answer
broken:
  o = condition("O")
  if ticket \== .nil then gate~leave(ticket)
  self~after; self~comeHome(home)
  f = .MySQLFault~of(o)
  if f \== .nil then .MySQLFault~raise(f~code, f~state, f~text)
  raise propagate
/* shop.stock while the connection is in another database: the whole statement is done in shop. Gives the database to
   go back to, or "". Tables of two databases in one statement are refused. */
::method elsewhere private
  expose house database
  use strict arg t
  if \t[1]~is("SELECT WITH INSERT UPDATE DELETE CREATE DROP TRUNCATE SHOW DESCRIBE DESC LOCK") then return ""
  if t~items > 1 then if t[2]~is("DATABASE SCHEMA") then return ""
  there = ""; plain = .false; listed = .false
  do i = 2 to t~items - 1
    /* the places where a table is named; after a comma only in FROM a, b */
    if t[i]~is("WHERE ON SET VALUES GROUP ORDER HAVING LIMIT (") then listed = .false
    first = t[i - 1]~is("FROM JOIN INTO UPDATE TABLE TABLES DESCRIBE DESC EXISTS TRUNCATE REFERENCES")
    if t[i - 1]~is("FROM") then listed = .true
    if \first, \(listed & t[i - 1]~is(",")) then iterate
    if \t[i]~isName | t[i]~is("IF TABLE SELECT") then iterate
    if \t[i + 1]~is(".") then do; plain = .true; iterate; end
    db = t[i]~text
    if there \== "", there \== db then .MySQLFault~unsupported("tables of two databases in one statement")
    there = db
  end
  if there == "" | there == database then return ""
  if there~translate == "INFORMATION_SCHEMA" | there~translate == "PERFORMANCE_SCHEMA" | there~translate == "MYSQL" then .MySQLFault~unsupported("the tables of "there)
  if \house~made~hasItem(there), there \== house~HOME then .MySQLFault~raise(1049, "42000", "Unknown database '"there"'")
  if plain then .MySQLFault~unsupported("tables of two databases in one statement")
  was = database; database = there; return was
::method comeHome private
  expose database
  use strict arg home
  if home \== "" then database = home

/* what touches no table does not queue behind those who do: a client that connects sends three of these */
::method quiet private
  expose began locked
  use strict arg t
  if began | locked then return .false
  if t[1]~is("COMMIT ROLLBACK BEGIN START") then return .true
  if t[1]~is("SET") then return .MySQLText~find(t, "AUTOCOMMIT @@AUTOCOMMIT @@SESSION.AUTOCOMMIT") = 0 | \began
  if t[1]~is("SHOW"), t~items > 1 then return t[2]~is("WARNINGS VARIABLES STATUS SESSION GLOBAL PROCESSLIST ERRORS")
  return t[1]~is("SELECT") & .MySQLText~find(t, "FROM") = 0
/* outside the gate: only waiting for the one writer */
::method before private
  expose began autocommit
  use strict arg t
  if t[1]~is("LOCK INSERT UPDATE DELETE REPLACE CREATE DROP TRUNCATE") | (t[1]~is("SELECT") & self~locking(t)) then do
    if t[1]~is("CREATE DROP"), t~items > 1, t[2]~is("DATABASE SCHEMA") then return
    if t[1]~is("LOCK CREATE DROP TRUNCATE") then self~commitGated
    self~lockOne
  end
::method commitGated private
  expose house
  g = house~gate~enter
  signal on syntax name failed
  self~commitForDdl; house~gate~leave(g); return
failed:
  house~gate~leave(g); raise propagate
::method after private
  expose began locked house place id tables
  if locked, \began, tables \== .true then do; house~unlock(place, id); locked = .false; place = ""; end
::method locking private
  use strict arg t
  n = t~items
  if n > 2, t[n]~is("UPDATE SHARE"), t[n - 1]~is("FOR") then return .true
  return n > 4 & t[n]~is("MODE") & t[max(1, n - 1)]~is("SHARE") & t[max(1, n - 3)]~is("LOCK")

::method bind private
  use strict arg t, parameters
  k = 0
  do i = 1 to t~items
    if t[i]~kind == "P" then do
      k += 1; v = parameters[k]
      if v == .nil then t[i] = .MySQLToken~new("U", "NULL")
      else if v~value == .nil then t[i] = .MySQLToken~new("U", "NULL")
      else if "INTEGER DECIMAL"~wordPos(v~typeName) > 0 then t[i] = .MySQLToken~new("N", v~value~string)
      else t[i] = .MySQLToken~new("S", v~value~string, "X")
    end
  end

::method warn private
  expose warnings
  use strict arg code, text, level = "Warning"
  warnings~append(.array~of(level, code, text))

::method perform private
  expose house began autocommit savepoints stage engine database tables
  use strict arg t
  verb = t[1]~text~translate; second = ""; if t~items > 1 then second = t[2]~text~translate
  if t[1]~kind == "O", verb == "(" then .MySQLFault~unsupported("a statement in brackets")
  if t[1]~kind \== "W" then .MySQLFault~syntax(t[1]~raw)
  select
    when verb == "START" | verb == "BEGIN" then do
      if verb == "START", second \== "TRANSACTION" then .MySQLFault~syntax(second)
      if verb == "BEGIN", t~items > 1, second \== "WORK" then .MySQLFault~syntax(second)
      do x over t; if x~is("ONLY") then self~warn(1235, "READ ONLY is not kept: the transaction may write"); end
      self~commitForDdl; began = .true; return .MySQLAnswer~done
    end
    when verb == "COMMIT" then do; self~commit; return .MySQLAnswer~done; end
    when verb == "ROLLBACK" then do
      at = .MySQLText~find(t, "TO")
      if at = 0 then do; self~rollback; return .MySQLAnswer~done; end
      n = t~lastItem~text; k = self~savepoint(n)
      if k = 0 then .MySQLFault~raise(1305, "42000", "SAVEPOINT "n" does not exist")
      do while savepoints~items > k; if savepoints~lastItem[2] \== "" then house~discard(savepoints~lastItem[2]); savepoints~delete(savepoints~items); end
      if stage \== "" then do
        house~discard(stage); stage = ""; engine = .nil
        if savepoints[k][2] \== "" then do; stage = house~copy(savepoints[k][2]); engine = .FileDatabaseEngine~new(stage); end
      end
      return .MySQLAnswer~done
    end
    when verb == "SAVEPOINT" then do
      n = .MySQLText~name(t[2])
      if autocommit, \began then return .MySQLAnswer~done
      k = self~savepoint(n); if k > 0 then do; if savepoints[k][2] \== "" then house~discard(savepoints[k][2]); savepoints~delete(k); end
      copy = ""; if stage \== "" then copy = house~copy(stage)
      began = .true; savepoints~append(.array~of(n, copy)); return .MySQLAnswer~done
    end
    when verb == "RELEASE" then do
      n = t~lastItem~text; k = self~savepoint(n)
      if k = 0 then .MySQLFault~raise(1305, "42000", "SAVEPOINT "n" does not exist")
      do while savepoints~items >= k; if savepoints~lastItem[2] \== "" then house~discard(savepoints~lastItem[2]); savepoints~delete(savepoints~items); end
      return .MySQLAnswer~done
    end
    when verb == "SET" then return self~set(t)
    when verb == "USE" then do; self~useDatabase(.MySQLText~name(t[2])); return .MySQLAnswer~done; end
    when verb == "CREATE", "DATABASE SCHEMA"~wordPos(second) > 0 then return self~createDatabase(t)
    when verb == "DROP", "DATABASE SCHEMA"~wordPos(second) > 0 then return self~dropDatabase(t)
    when verb == "CREATE", second == "TABLE" then return self~createTable(t)
    when verb == "DROP", second == "TABLE" then return self~dropTable(t)
    /* a file of mysqldump holds its table with these. Here one lock holds the whole database, for writers. */
    when verb == "LOCK", "TABLES TABLE"~wordPos(second) > 0 then do
      self~commitForDdl; self~lockOne; tables = .true; return .MySQLAnswer~done
    end
    when verb == "UNLOCK", "TABLES TABLE"~wordPos(second) > 0 then do; tables = .false; return .MySQLAnswer~done; end
    when verb == "ALTER", t~items = 5, t[4]~is("DISABLE ENABLE"), t[5]~is("KEYS") then return .MySQLAnswer~done
    when verb == "KILL" then do
      whole = second \== "QUERY"; k = t~lastItem~text
      if t~items = 1 | \k~datatype("W") then .MySQLFault~syntax(verb)
      who = house~session(k); if who == .nil then .MySQLFault~raise(1094, "HY000", "Unknown thread id: "k)
      if who == self then .MySQLFault~raise(1317, "70100", "Query execution was interrupted")
      who~kill(whole); return .MySQLAnswer~done
    end
    when verb == "TRUNCATE" then return self~truncate(t)
    when verb == "INSERT" then return self~insert(t)
    when verb == "UPDATE" then return self~update(t)
    when verb == "DELETE" then return self~deleteRows(t)
    when verb == "SELECT" | verb == "WITH" then return self~select(t)
    when verb == "SHOW" | verb == "DESCRIBE" | verb == "DESC" then return self~show(t, second)
    otherwise do
      if "ALTER REPLACE CALL LOCK UNLOCK GRANT REVOKE EXPLAIN ANALYZE OPTIMIZE LOAD DO HANDLER MERGE CREATE DROP PREPARE EXECUTE DEALLOCATE FLUSH RENAME XA CHECK"~wordPos(verb) > 0 then .MySQLFault~unsupported(verb second)
      .MySQLFault~syntax(t[1]~raw)
    end
  end
::method savepoint private
  expose savepoints
  use strict arg name
  do i = 1 to savepoints~items; if savepoints[i][1]~caselessEquals(name) then return i; end
  return 0

::method set private
  expose autocommit wait lastId
  use strict arg t
  t~delete(1)
  do part over .MySQLText~list(t)
    if part~items = 0 then .MySQLFault~syntax(",")
    if part[1]~is("SESSION GLOBAL LOCAL") then part~delete(1)
    if part[1]~is("NAMES CHARACTER CHARSET TRANSACTION") then iterate
    n = part[1]~text~lower; n = n~changeStr("@@", ""); if n~pos(".") > 0 then n = n~substr(n~pos(".") + 1)
    if part~items < 3 then .MySQLFault~syntax(part[1]~raw)
    if part[1]~text~left(1) == "@", part[1]~text~left(2) \== "@@", part[1]~text~translate~left(5) \== "@OLD_", part[1]~text~translate~left(7) \== "@SAVED_" then .MySQLFault~unsupported("variables of a user")
    v = part[3]~text~translate
    select
      when n == "autocommit" then do
        on = "1 ON TRUE"~wordPos(v) > 0
        if \on, "0 OFF FALSE"~wordPos(v) = 0 then .MySQLFault~raise(1231, "42000", "Variable 'autocommit' can't be set to the value of '"v"'")
        if on, \autocommit then self~commit
        autocommit = on
      end
      when n == "innodb_lock_wait_timeout" then do; if \v~datatype("W") then .MySQLFault~raise(1232, "42000", "Incorrect argument type to variable '"n"'"); wait = max(1, v); end
      otherwise nop
    end
  end
  return .MySQLAnswer~done

::method createDatabase private
  expose house
  use strict arg t
  i = 3; may = .false
  if t~items > 5, t[3]~is("IF") then do; may = .true; i = 6; end
  if i > t~items then .MySQLFault~syntax("")
  n = .MySQLText~name(t[i]); self~commitForDdl
  if \house~create(n) then do
    if \may then .MySQLFault~raise(1007, "HY000", "Can't create database '"n"'; database exists")
    self~warn(1007, "Can't create database '"n"'; database exists", "Note")
  end
  return .MySQLAnswer~done(1)
::method dropDatabase private
  expose house database id wait
  use strict arg t
  may = t~items > 4 & t[3]~is("IF"); n = .MySQLText~name(t~lastItem); self~commitForDdl
  if n == house~HOME then .MySQLFault~unsupported("dropping the database of the server's own folder")
  if \house~made~hasItem(n) then do
    if \may then .MySQLFault~raise(1008, "HY000", "Can't drop database '"n"'; database doesn't exist")
    self~warn(1008, "Can't drop database '"n"'; database doesn't exist", "Note"); return .MySQLAnswer~done
  end
  place = house~engine(n)~root
  if \house~take(place, id) then .MySQLFault~raise(1205, "HY000", "Lock wait timeout exceeded; try restarting transaction")
  c = house~drop(n); house~unlock(place, id)
  if database == n then database = ""
  return .MySQLAnswer~done(c)

/* the name of a table at place i, with or without its database; returns the name and the next place */
::method tableAt private
  expose database house
  use strict arg t, i
  if i > t~items then .MySQLFault~syntax("")
  house~check(database)
  if i + 2 <= t~items, t[i + 1]~is(".") then do
    if t[i]~text \== database then .MySQLFault~unsupported("a table of another database: "t[i]~text"."t[i + 2]~text)
    i += 2
  end
  return .array~of(.MySQLText~name(t[i]), i + 1)
::method noTable private
  expose database
  use strict arg n
  .MySQLFault~raise(1146, "42S02", "Table '"database"."n"' doesn't exist")

/* ---------- tables ---------- */
::method createTable private
  expose house database
  use strict arg t
  i = 3; may = .false
  if t~items > 5, t[3]~is("IF") then do; may = .true; i = 6; end
  n = self~tableAt(t, i); name = n[1]; i = n[2]
  if i > t~items then .MySQLFault~syntax("")
  if \t[i]~is("(") then .MySQLFault~unsupported("CREATE TABLE ... "t[i]~text)
  e = self~live
  if e~table(name) \== .nil then do
    if \may then .MySQLFault~raise(1050, "42S01", "Table '"name"' already exists")
    self~warn(1050, "Table '"name"' already exists", "Note"); return .MySQLAnswer~done
  end
  close = .MySQLText~closing(t, i)
  cards = .array~new; primary = .array~new; uniques = .array~new; foreign = .array~new; auto = ""
  do p over .MySQLText~list(t, i + 1, close - 1)
    if p~items = 0 then .MySQLFault~syntax(",")
    if p[1]~is("CONSTRAINT") then do; p~delete(1); if \p[1]~is("PRIMARY UNIQUE FOREIGN CHECK") then p~delete(1); end
    select
      when p[1]~is("PRIMARY") then primary = self~columnList(p, primary)
      when p[1]~is("UNIQUE") then uniques~append(self~columnList(p, .array~new))
      when p[1]~is("KEY INDEX") then do
        ignore = self~columnList(p, .array~new)
        self~warn(1235, "The key on "ignore~toString("L", ",")" is not kept: it makes nothing wrong, only slower", "Note")
      end
      when p[1]~is("FOREIGN") then foreign~append(self~foreignKey(p))
      when p[1]~is("CHECK FULLTEXT SPATIAL"), p~items > 1, \(p[1]~is("CHECK") & \p[2]~is("(")) then .MySQLFault~unsupported(p[1]~text~translate)
      otherwise do
        c = self~columnCard(p); cards~append(c)
        if c["primary"] == .true then primary~append(c["name"])
        if c["single"] == .true then uniques~append(.array~of(c["name"]))
        if c["automatic"] == .true then do
          if auto \== "" then .MySQLFault~raise(1075, "42000", "Incorrect table definition; there can be only one auto column and it must be defined as a key")
          auto = c["name"]
        end
      end
    end
  end
  if cards~items = 0 then .MySQLFault~raise(1113, "42000", "A table must have at least 1 column")
  next = self~tableOptions(t, close + 1)
  /* names as the columns have them */
  seen = .directory~new
  do c over cards
    if seen~hasIndex(c["name"]~translate) then .MySQLFault~raise(1060, "42S21", "Duplicate column name '"c["name"]"'")
    seen[c["name"]~translate] = c
  end
  if primary~items > 0 then do k = 1 to primary~items; primary[k] = self~keyName(seen, primary[k]); seen[primary[k]~translate]["nullable"] = .false; end
  do u over uniques; do k = 1 to u~items; u[k] = self~keyName(seen, u[k]); end; end
  if auto \== "" then do
    ok = .false; if primary~items > 0 then ok = primary[1] == auto
    do u over uniques; if u[1] == auto then ok = .true; end
    if \ok then .MySQLFault~raise(1075, "42000", "Incorrect table definition; there can be only one auto column and it must be defined as a key")
    seen[auto~translate]["nullable"] = .false
  end
  columns = .array~new
  do c over cards
    if c["hasDefault"] == .true, c["default"] == .nil, \c["nullable"] then .MySQLFault~raise(1067, "42000", "Invalid default value for '"c["name"]"'")
    if c["hasDefault"] == .true, c["default"] \== .nil, c["default"] \== "\now" then c["default"] = self~defaultOf(c)
    columns~append(.DatabaseColumn~new(c["name"], c["engine"], c["nullable"], .false, .false))
    do k over "primary single automatic"~subWords; c~remove(k); end
  end
  r = e~createTable(name, columns, primary, uniques, ",", "\N", foreign, "FD", 65536)
  if r~status \= .Error~SUCCESS then self~engineFault(r, name)
  raw = .table~new; raw["auto"] = auto; raw["columns"] = cards
  .MySQLCard~write(e, name, raw)
  house~setCounter(e~root, e, name, next)
  return .MySQLAnswer~done
::method defaultOf private
  use strict arg c
  signal on syntax name bad
  return self~fit(c, c["default"])
bad:
  .MySQLFault~raise(1067, "42000", "Invalid default value for '"c["name"]"'")
::method keyName private
  use strict arg seen, n
  if \seen~hasIndex(n~translate) then .MySQLFault~raise(1072, "42000", "Key column '"n"' doesn't exist in table")
  return seen[n~translate]["name"]
::method columnList private
  use strict arg p, out
  do i = 1 to p~items while \p[i]~is("("); end
  if i > p~items then .MySQLFault~syntax(p[1]~raw)
  close = .MySQLText~closing(p, i)
  do x over .MySQLText~list(p, i + 1, close - 1)
    if x~items > 1, x[2]~is("("), p[1]~is("PRIMARY UNIQUE") then .MySQLFault~unsupported("a key on a part of a column")
    out~append(.MySQLText~name(x[1]))
  end
  return out
::method foreignKey private
  use strict arg p
  cols = self~columnList(p, .array~new); at = .MySQLText~find(p, "REFERENCES")
  if at = 0 then .MySQLFault~syntax(p[1]~raw)
  parent = self~tableAt(p, at + 1); rest = p~section(parent[2]); to = self~columnList(rest, .array~new)
  if cols~items \= 1 | to~items \= 1 then .MySQLFault~unsupported("a foreign key of several columns")
  rules = .directory~new; rules["DELETE"] = "RESTRICT"; rules["UPDATE"] = "RESTRICT"
  do i = 1 to rest~items - 2
    if rest[i]~is("ON"), rest[i + 1]~is("DELETE UPDATE") then do
      w = rest[i + 2]~text~translate
      if w == "SET" | w == "NO" then w = w rest[min(i + 3, rest~items)]~text~translate
      rules[rest[i + 1]~text~translate] = w
    end
  end
  return .DatabaseForeignKeyDefinition~new(cols[1], parent[1], to[1], rules["DELETE"], rules["UPDATE"])
::method tableOptions private
  use strict arg t, i
  next = 1
  do while i <= t~items
    o = t[i]~text~translate; i += 1
    if o == "," then iterate
    if "PARTITION AS SELECT LIKE IGNORE REPLACE"~wordPos(o) > 0 then .MySQLFault~unsupported("CREATE TABLE ... "o)
    if o == "WITH" then .MySQLFault~unsupported("the engine's own WITH(...) through MySQL")
    if "DEFAULT CHARACTER DATA INDEX"~wordPos(o) > 0 then iterate
    if "ENGINE AUTO_INCREMENT CHARSET SET COLLATE COMMENT ROW_FORMAT KEY_BLOCK_SIZE MAX_ROWS MIN_ROWS AVG_ROW_LENGTH CHECKSUM STATS_PERSISTENT STATS_AUTO_RECALC STATS_SAMPLE_PAGES PACK_KEYS DELAY_KEY_WRITE COMPRESSION ENCRYPTION TABLESPACE DIRECTORY"~wordPos(o) = 0 then .MySQLFault~syntax(t[i - 1]~raw)
    if i <= t~items, t[i]~is("=") then i += 1
    if i > t~items then .MySQLFault~syntax(o)
    v = t[i]~text; i += 1
    if o == "AUTO_INCREMENT" then do; if \v~datatype("W") then .MySQLFault~syntax(v); next = max(1, v); end
    if o == "ENGINE", v~translate \== "INNODB" then self~warn(1266, "The engine "v" is not here: the table is kept as the others")
    if o == "COLLATE", \v~lower~endsWith("_bin") then self~warn(3778, "The collation "v" is not kept: texts are compared byte for byte")
  end
  return next

::method columnCard private
  use strict arg p
  c = .table~new; c["name"] = .MySQLText~name(p[1]); c["nullable"] = .true; c["size"] = 0; c["scale"] = 0
  if p~items < 2 then .MySQLFault~syntax(p[1]~raw)
  type = p[2]~text~translate; i = 3; args = .array~new
  if type == "DOUBLE", p~items > 2, p[3]~is("PRECISION") then i = 4
  if i <= p~items, p[i]~is("(") then do
    k = .MySQLText~closing(p, i)
    do x over .MySQLText~list(p, i + 1, k - 1); args~append(x[1]~text); end
    i = k + 1
  end
  shown = type~lower; if args~items > 0, type \== "ENUM" then shown = shown"("args~toString("L", ",")")"
  unsigned = .false
  select
    when "TINYINT SMALLINT MEDIUMINT INT INTEGER BIGINT BOOL BOOLEAN YEAR"~wordPos(type) > 0 then do
      c["engine"] = "INTEGER"; c["kind"] = "INT"
      select case type
        when "TINYINT", "BOOL", "BOOLEAN" then bits = 8
        when "SMALLINT" then bits = 16
        when "MEDIUMINT" then bits = 24
        when "BIGINT" then bits = 64
        otherwise bits = 32
      end
      c["size"] = bits
      if type~left(4) == "BOOL" then shown = "tinyint(1)"
      else if type \== "TINYINT" | args~items = 0 then shown = type~lower
      if type == "INTEGER" then shown = "int"
    end
    when "DECIMAL NUMERIC DEC FIXED"~wordPos(type) > 0 then do
      c["engine"] = "DECIMAL"; c["kind"] = "DECIMAL"; c["size"] = 10
      if args~items > 0 then c["size"] = args[1]
      if args~items > 1 then c["scale"] = args[2]
      shown = "decimal("c["size"]","c["scale"]")"
    end
    when "FLOAT DOUBLE REAL"~wordPos(type) > 0 then do; c["engine"] = "DECIMAL"; c["kind"] = "FLOAT"; if type == "REAL" then shown = "double"; end
    when "CHAR VARCHAR CHARACTER"~wordPos(type) > 0 then do
      c["engine"] = "VARCHAR"; c["kind"] = "CHARS"; c["size"] = 1
      if type == "VARCHAR", args~items = 0 then .MySQLFault~syntax(p[1]~raw)
      if args~items > 0 then c["size"] = args[1]
      if type \== "VARCHAR" then do; shown = "char("c["size"]")"; c["kind"] = "FIXED"; end
    end
    when "TINYTEXT TEXT MEDIUMTEXT LONGTEXT JSON"~wordPos(type) > 0 then do
      c["engine"] = "VARCHAR"; c["kind"] = "BYTES"; c["size"] = 4294967295
      if type == "TINYTEXT" then c["size"] = 255
      if type == "TEXT" then c["size"] = 65535
      if type == "MEDIUMTEXT" then c["size"] = 16777215
      if type == "JSON" then self~warn(1235, "JSON is kept as text and not checked")
    end
    when "TINYBLOB BLOB MEDIUMBLOB LONGBLOB BINARY VARBINARY"~wordPos(type) > 0 then do
      c["engine"] = "BLOB"; c["kind"] = "BYTES"; c["size"] = 4294967295
      if type == "TINYBLOB" then c["size"] = 255
      if type == "BLOB" then c["size"] = 65535
      if type == "MEDIUMBLOB" then c["size"] = 16777215
      if args~items > 0 then c["size"] = args[1]
    end
    when type == "DATE" then do; c["engine"] = "DATE"; c["kind"] = "DATE"; end
    when type == "DATETIME" | type == "TIMESTAMP" then do; c["engine"] = "DATETIME"; c["kind"] = "DATETIME"; end
    when type == "TIME" then do; c["engine"] = "VARCHAR"; c["kind"] = "CHARS"; c["size"] = 17; end
    when type == "ENUM" then do
      c["engine"] = "VARCHAR"; c["kind"] = "ENUM"; c["values"] = args
      shown = "enum("; do x over args; shown = shown || .MySQLText~literal(x)","; end; shown = shown~left(shown~length - 1)")"
    end
    otherwise .MySQLFault~unsupported("the type "type)
  end
  do while i <= p~items
    w = p[i]~text~translate; i += 1; after = ""; if i <= p~items then after = p[i]~text~translate
    select
      when w == "UNSIGNED" then do; unsigned = .true; shown = shown "unsigned"; end
      when w == "SIGNED" | w == "ZEROFILL" | w == "KEY" | w == "BINARY" then if w == "KEY" then c["single"] = c["single"]; else nop
      when w == "NOT" then do; c["nullable"] = .false; i += 1; end
      when w == "NULL" then c["nullable"] = .true
      when w == "PRIMARY" then do; c["primary"] = .true; if after == "KEY" then i += 1; end
      when w == "UNIQUE" then do; c["single"] = .true; if after == "KEY" then i += 1; end
      when w == "AUTO_INCREMENT" then c["automatic"] = .true
      when w == "COMMENT" | w == "COLLATE" | w == "CHARSET" then i += 1
      when w == "CHARACTER" then i += 2
      when w == "DEFAULT" then do
        c["hasDefault"] = .true; x = p[min(i, p~items)]; i += 1
        select
          when x~is("CURRENT_TIMESTAMP NOW LOCALTIMESTAMP LOCALTIME") then do
            if c["kind"] \== "DATETIME" then .MySQLFault~raise(1067, "42000", "Invalid default value for '"c["name"]"'")
            c["default"] = "\now"; i = self~brackets(p, i)
          end
          when x~is("+ -"), i <= p~items, p[i]~kind == "N" then do; c["default"] = p[i]~text; if x~is("-") then c["default"] = "-"p[i]~text; i += 1; end
          when x~isValue then c["default"] = x~value
          otherwise .MySQLFault~unsupported("a default that is worked out")
        end
      end
      when w == "ON", after == "UPDATE" then do; c["touch"] = .true; i = self~brackets(p, i + 2); end
      when w == "REFERENCES" then do; self~warn(1235, "REFERENCES beside a column is read and not kept, as in MySQL 8"); leave; end
      otherwise .MySQLFault~unsupported("the word "w" for a column")
    end
  end
  if c["kind"] == "INT" then do
    c["unsigned"] = unsigned
  end
  c["type"] = shown
  return c
::method brackets private
  use strict arg p, i
  if i <= p~items, p[i]~is("(") then return .MySQLText~closing(p, i) + 1
  return i

::method dropTable private
  expose house
  use strict arg t
  i = 3; may = .false
  if t~items > 4, t[3]~is("IF") then do; may = .true; i = 5; end
  e = self~live; names = .array~new
  do p over .MySQLText~list(t, i)
    if p~items > 1, p~lastItem~is("CASCADE RESTRICT") then p~delete(p~items)
    n = self~tableAt(p, 1)[1]
    if e~table(n) == .nil then do
      if \may then .MySQLFault~raise(1051, "42S02", "Unknown table '"self~database"."n"'")
      self~warn(1051, "Unknown table '"self~database"."n"'", "Note")
    end
    else names~append(n)
  end
  do n over names
    do other over e~readCatalog["tables"]
      if other == n then iterate
      do fk over e~table(other)~definition~foreignKeys
        if fk~referencesTable == n, \names~hasItem(other) then .MySQLFault~raise(3730, "HY000", "Cannot drop table '"n"' referenced by a foreign key constraint on table '"other"'.")
      end
    end
  end
  do n over names
    r = e~dropTable(n)
    if r~status \= .Error~SUCCESS then self~engineFault(r, n)
    .MySQLCard~remove(e, n); house~forget(e~root, n)
  end
  return .MySQLAnswer~done
::method truncate private
  expose house
  use strict arg t
  i = 2; if t~items > 2, t[2]~is("TABLE") then i = 3
  n = self~tableAt(t, i)[1]; e = self~live
  if e~table(n) == .nil then self~noTable(n)
  r = e~deleteWhere(n, .nil); if r~status \= .Error~SUCCESS then self~engineFault(r, n)
  house~setCounter(e~root, e, n, 1)
  return .MySQLAnswer~done

/* ---------- values ---------- */
/* worked out each time: a file of the engine keeps nine digits of a number, and BIGINT has twenty */
::method limits private
  use strict arg c
  if c["kind"] \== "INT" then return .array~of(-(2 ** 63), 2 ** 63 - 1)
  if c["unsigned"] == .true then return .array~of(0, 2 ** c["size"] - 1)
  return .array~of(-(2 ** (c["size"] - 1)), 2 ** (c["size"] - 1) - 1)
::method now private
  expose server
  /* a sealed network gives its own clock, so that the same lines make the same rows */
  if server~clock \== .nil then return server~clock~now
  return .DateTime~new~isoDate~translate(" ", "T")~left(19)
::method fit private
  use strict arg c, v
  v = self~fitted(c, v)
  if v \== .nil then if "CHARS FIXED BYTES"~wordPos(c["kind"]) > 0 then return .MySQLText~pack(v)
  return v
::method fitted private
  use strict arg c, v
  if v == .nil then return .nil
  n = c["name"]
  select case c["kind"]
    when "INT" then do
      x = v~strip
      if \x~datatype("N") then .MySQLFault~raise(1366, "HY000", "Incorrect integer value: '"v"' for column '"n"' at row 1")
      if \x~datatype("W") | x~verify("0123456789", "N", 1 + ("+-"~pos(x~left(1)) > 0)) > 0 then x = (x + 0.5 * sign(x))~trunc
      numeric digits 40
      span = self~limits(c)
      if x < span[1] | x > span[2] then .MySQLFault~raise(1264, "22003", "Out of range value for column '"n"' at row 1")
      return x + 0
    end
    when "DECIMAL" then do
      x = v~strip
      if \x~datatype("N") then .MySQLFault~raise(1366, "HY000", "Incorrect decimal value: '"v"' for column '"n"' at row 1")
      numeric digits 80
      x = format(x, , c["scale"], 0)~strip
      if x~abs >= 10 ** (c["size"] - c["scale"]) then .MySQLFault~raise(1264, "22003", "Out of range value for column '"n"' at row 1")
      return x
    end
    when "FLOAT" then do
      if \v~datatype("N") then .MySQLFault~raise(1265, "01000", "Data truncated for column '"n"' at row 1")
      return v~strip
    end
    when "CHARS", "FIXED" then do
      if c["kind"] == "FIXED" then v = v~strip("T", " ")
      if .MySQLText~characters(v) > c["size"] then do
        cut = v~strip("T", " ")
        if .MySQLText~characters(cut) > c["size"] then .MySQLFault~raise(1406, "22001", "Data too long for column '"n"' at row 1")
        v = v~left(v~length - (.MySQLText~characters(v) - c["size"]))
      end
      return v
    end
    when "BYTES" then do
      if v~length > c["size"] then .MySQLFault~raise(1406, "22001", "Data too long for column '"n"' at row 1")
      return v
    end
    when "ENUM" then do
      do x over c["values"]; if x~caselessEquals(v) then return x; end
      .MySQLFault~raise(1265, "01000", "Data truncated for column '"n"' at row 1")
    end
    when "DATE", "DATETIME" then do
      x = v~strip~translate(" ", "T"); parse var x d h
      parse var d y "-" m "-" dd; h = h~strip
      ok = y~datatype("W") & m~datatype("W") & dd~datatype("W") & y~length = 4 & (y || m || dd)~verify("0123456789") = 0
      if ok then ok = m >= 1 & m <= 12 & dd >= 1
      if ok then ok = dd <= word("31" (28 + ((y // 4 = 0 & y // 100 \= 0) | y // 400 = 0)) "31 30 31 30 31 31 30 31 30 31", m)
      hh = 0; mi = 0; ss = 0
      if ok, h \== "" then do
        parse var h hh ":" mi ":" ss; if ss == "" then ss = 0
        ok = hh~datatype("W") & mi~datatype("W") & ss~datatype("N")
        if ok then ok = hh >= 0 & hh < 24 & mi >= 0 & mi < 60 & ss >= 0 & ss < 60
      end
      if \ok then .MySQLFault~raise(1292, "22007", "Incorrect "c["kind"]~lower" value: '"v"' for column '"n"' at row 1")
      d = right(y, 4, 0)"-"right(m, 2, 0)"-"right(dd, 2, 0)
      if c["kind"] == "DATE" then return d
      return d right(hh, 2, 0)":"right(mi, 2, 0)":"right(ss~trunc, 2, 0)
    end
    otherwise return v
  end
::method cardOf private
  use strict arg raw, token
  do c over raw["columns"]; if c["name"]~caselessEquals(token~text) then return c; end
  .MySQLFault~raise(1054, "42S22", "Unknown column '"token~text"' in 'field list'")
/* one value of INSERT or UPDATE: an array with the value, or .nil when it is not a plain value */
::method plainValue private
  expose lastId
  use strict arg p
  if p~items = 0 then .MySQLFault~syntax(",")
  p = self~functions(p)
  if p~items = 1, p[1]~isValue then return .array~of(p[1]~value, p[1]~kind)
  if p~items = 2, p[1]~is("+ -"), p[2]~kind == "N" then do
    if p[1]~is("+") then return .array~of(p[2]~text, "N")
    return .array~of("-"p[2]~text, "N")
  end
  return .nil

::method insert private
  expose house lastId place
  use strict arg t
  i = 2
  do while t[min(i, t~items)]~is("LOW_PRIORITY DELAYED HIGH_PRIORITY"); i += 1; end
  if t[min(i, t~items)]~is("IGNORE") then .MySQLFault~unsupported("INSERT IGNORE")
  if t[min(i, t~items)]~is("INTO") then i += 1
  n = self~tableAt(t, i); table = n[1]; i = n[2]
  if self~reading~table(table) == .nil then self~noTable(table)
  if .MySQLText~find(t, "ON", i) > 0 then .MySQLFault~unsupported("INSERT ... ON DUPLICATE KEY UPDATE")
  if .MySQLText~find(t, "SELECT", i) > 0 then .MySQLFault~unsupported("INSERT ... SELECT")
  raw = .MySQLCard~read(self~reading, table); cols = .array~new; tuples = .array~new
  if t[min(i, t~items)]~is("SET") then do
    tuple = .array~new
    do p over .MySQLText~list(t, i + 1)
      if p~items < 3 then .MySQLFault~syntax(t[i]~raw)
      cols~append(self~cardOf(raw, p[1])); tuple~append(p~section(3))
    end
    tuples~append(tuple)
  end
  else do
    if t[min(i, t~items)]~is("(") then do
      k = .MySQLText~closing(t, i)
      do p over .MySQLText~list(t, i + 1, k - 1); cols~append(self~cardOf(raw, p~lastItem)); end
      i = k + 1
    end
    else do c over raw["columns"]; cols~append(c); end
    if \t[min(i, t~items)]~is("VALUES VALUE") then .MySQLFault~syntax(t[min(i, t~items)]~raw)
    i += 1
    do p over .MySQLText~list(t, i)
      if p~items = 0 then .MySQLFault~syntax(",")
      if \p[1]~is("(") | .MySQLText~closing(p, 1) \= p~items then .MySQLFault~syntax(p[1]~raw)
      tuples~append(.MySQLText~list(p, 2, p~items - 1))
    end
  end
  if tuples~items = 0 then .MySQLFault~syntax("")
  do a = 1 to cols~items; do b = a + 1 to cols~items; if cols[a] == cols[b] then .MySQLFault~raise(1110, "42000", "Column '"cols[a]["name"]"' specified twice"); end; end
  e = self~writing; home = place; auto = raw["auto"]; next = 0; first = 0; given = 0; rows = .array~new
  if auto \== "" then next = house~counter(home, e, table, auto)
  start = next
  do r = 1 to tuples~items
    tuple = tuples[r]
    if tuple~items \= cols~items, \(tuple~items = 0 & cols~items = raw["columns"]~items) then .MySQLFault~raise(1136, "21S01", "Column count doesn't match value count at row "r)
    row = .table~new; have = .directory~new
    do k = 1 to tuple~items
      c = cols[k]; p = tuple[k]
      if p~items = 1, p[1]~is("DEFAULT") then iterate
      v = self~plainValue(p)
      if v == .nil then .MySQLFault~unsupported("INSERT with a value that is worked out: "p[1]~raw)
      have[c["name"]] = .true
      if v[1] == .nil, c["name"] \== auto, \c["nullable"] then .MySQLFault~raise(1048, "23000", "Column '"c["name"]"' cannot be null")
      row[c["name"]] = self~fitRow(c, v[1], r)
    end
    do c over raw["columns"]
      name = c["name"]
      if name == auto then do
        v = row[name]
        if v == .nil then v = 0
        if v = 0 then do
          if next >= self~limits(c)[2] then .MySQLFault~raise(1467, "HY000", "Failed to read auto-increment value from storage engine")
          v = next; next += 1; if first = 0 then first = v; end
        else do; given = v; if v >= next then next = v + 1; end
        row[name] = self~fit(c, v); iterate
      end
      if have[name] == .true then iterate
      if c["hasDefault"] == .true then do
        if c["default"] == "\now" then row[name] = self~now; else row[name] = c["default"]
      end
      else if c["nullable"] then row[name] = .nil
      else .MySQLFault~raise(1364, "HY000", "Field '"name"' doesn't have a default value")
    end
    do c over raw["columns"]; if row[c["name"]] == .nil then row~remove(c["name"]); end
    rows~append(row)
  end
  /* the numbers are spent before the rows are written: a kill in between leaves a gap and no double */
  if next > start then house~moveCounter(home, e, table, next)
  if rows~items = 1 then r = e~insert(table, rows[1]); else r = e~insertMany(table, rows)
  if r~status \= .Error~SUCCESS then self~duplicate(r, table, rows, e)
  shown = given; if first > 0 then do; lastId = first; shown = first; end
  info = ""; if rows~items > 1 then info = "Records: "rows~items"  Duplicates: 0  Warnings: 0"
  return .MySQLAnswer~done(rows~items, shown, info)
::method fitRow private
  use strict arg c, v, r
  signal on syntax name bad
  return self~fit(c, v)
bad:
  f = .MySQLFault~of(condition("O")); if f == .nil then raise propagate
  .MySQLFault~raise(f~code, f~state, f~text~changeStr("at row 1", "at row "r))
/* names the double key as MySQL does */
::method duplicate private
  use strict arg r, table, rows, e
  m = r~message~translate
  if m~pos("PRIMARY KEY CONSTRAINT") = 0, m~pos("UNIQUE CONSTRAINT") = 0 then self~engineFault(r, table)
  d = e~table(table)~definition; keys = .array~new
  if d~primaryKey~items > 0 then keys~append(.array~of("PRIMARY", d~primaryKey))
  do u over d~uniqueConstraints; keys~append(.array~of(u[1], u)); end
  old = .array~new; do x over e~table(table)~readRows; old~append(x); end
  do row over rows
    do k over keys
      do x over old
        same = .true; shown = ""
        do c over k[2]
          if row[c] == .nil then do; same = .false; leave; end
          if x[c] \== row[c] then do; same = .false; leave; end
          shown = shown"-"row[c]
        end
        if same then .MySQLFault~raise(1062, "23000", "Duplicate entry '".MySQLText~unpack(shown~substr(2))"' for key '"table"."k[1]"'")
      end
    end
    old~append(row)
  end
  .MySQLFault~raise(1062, "23000", "Duplicate entry for key '"table"'")

/* WHERE as the engine's own objects, with the texts put in as values */
::method predicate private
  use strict arg t, first, final, raw, table
  if final < first then .MySQLFault~syntax("WHERE")
  marks = .array~new; part = t~section(first, final - first + 1)
  do x over part; if x~is("SELECT EXISTS") then .MySQLFault~unsupported("a SELECT inside UPDATE or DELETE"); end
  part = self~bare(part, table)
  text = .MySQLText~write(part, , , marks)
  signal on syntax name bad
  p = .SQLPredicateParser~new~parse(text)
  left = .set~new; do i = 1 to marks~items; left~put(i); end
  p = self~walk(p, raw, marks, left)
  signal off syntax
  if left~items > 0 then do
    do i over left; if .MySQLText~risky(.array~of(.MySQLToken~new("S", marks[i]))) then .MySQLFault~unsupported("this text in this place of a WHERE"); end
    p = .SQLPredicateParser~new~parse(.MySQLText~write(part))
    p = self~walk(p, raw, .array~new, .set~new)
  end
  return p
bad:
  o = condition("O"); f = .MySQLFault~of(o); if f \== .nil then .MySQLFault~raise(f~code, f~state, f~text)
  .MySQLFault~syntax(t[first]~raw o~message)
/* t.name of the one table becomes name */
::method bare private
  use strict arg part, table
  out = .array~new; i = 1
  do while i <= part~items
    if i + 2 <= part~items, part[i]~isName, part[i + 1]~is("."), part[i]~text == table then i += 2
    out~append(part[i]); i += 1
  end
  return out
::method walk private
  use strict arg p, raw, marks, left
  if p~isA(.SQLLogicalPredicate) then do; p~left = self~walk(p~left, raw, marks, left); p~right = self~walk(p~right, raw, marks, left); return p; end
  if p~isA(.SQLNotPredicate) then do; p~child = self~walk(p~child, raw, marks, left); return p; end
  if p~isA(.SQLNullPredicate) then do; self~known(raw, p~column); return p; end
  if p~isA(.SQLComparisonPredicate) then do
    c = self~known(raw, p~column); v = p~value
    if v == .nil then return p
    k = self~markOf(v, marks)
    if k > 0 then do; left~remove(k); v = marks[k]; end
    /* a word against a number: MySQL reads the number at its start */
    if c["engine"] == "INTEGER" | c["engine"] == "DECIMAL", \v~datatype("N") then v = self~leading(v)
    if c["engine"] == "INTEGER", \v~datatype("W") then .MySQLFault~unsupported("a broken number against a whole one")
    if c["engine"] == "DECIMAL" then return .MySQLExact~new(c["name"], p~operator, v)
    p~value = v; return p
  end
  if p~isA(.SQLInPredicate) then do x over p~items
    if x~isA(.SQLLiteralValueExpression) then do
      k = 0; if x~value \== .nil then k = self~markOf(x~value, marks)
      if k > 0 then do; left~remove(k); x~value = marks[k]; end
    end
  end
  return p
::method markOf private
  use strict arg v, marks
  v = v~string
  if v~left(4) \== "~~MQ" | v~right(2) \== "~~" then return 0
  k = v~substr(5, v~length - 6); if \k~datatype("W") then return 0
  if k < 1 | k > marks~items then return 0
  return k
::method known private
  use strict arg raw, name
  n = name~string; if n~pos(".") > 0 then n = n~substr(n~lastPos(".") + 1)
  do c over raw["columns"]; if c["name"]~caselessEquals(n) then return c; end
  .MySQLFault~raise(1054, "42S22", "Unknown column '"n"' in 'where clause'")

::method update private
  expose foundRows
  use strict arg t
  i = 2; do while t[min(i, t~items)]~is("LOW_PRIORITY"); i += 1; end
  n = self~tableAt(t, i); table = n[1]; i = n[2]
  if \t[min(i, t~items)]~is("SET") then .MySQLFault~unsupported("UPDATE of several tables, or with another name")
  if self~reading~table(table) == .nil then self~noTable(table)
  if .MySQLText~find(t, "LIMIT ORDER", i) > 0 then .MySQLFault~unsupported("UPDATE ... ORDER BY or LIMIT")
  w = .MySQLText~find(t, "WHERE", i); final = t~items; if w > 0 then final = w - 1
  raw = .MySQLCard~read(self~reading, table); values = .table~new; worked = .false; set = .array~new
  do p over .MySQLText~list(t, i + 1, final)
    p = self~bare(p, table)
    if p~items < 3 | \p[min(2, p~items)]~is("=") then .MySQLFault~syntax(t[i]~raw)
    c = self~cardOf(raw, p[1]); set~append(c["name"])
    if p[3]~is("DEFAULT") then do
      v = .array~of(c["default"]); if c["default"] == "\now" then v = .array~of(self~now)
    end
    else v = self~plainValue(p~section(3))
    if v == .nil then do
      worked = .true
      if "INT FLOAT DECIMAL"~wordPos(c["kind"]) = 0 then .MySQLFault~unsupported("a text that is worked out in UPDATE")
      iterate
    end
    if v[1] == .nil, \c["nullable"] then .MySQLFault~raise(1048, "23000", "Column '"c["name"]"' cannot be null")
    values[c["name"]] = self~fit(c, v[1])
  end
  where = .nil; if w > 0 then where = self~predicate(t, w + 1, t~items, raw, table)
  e = self~writing
  matched = e~selectWhere(table, where); if matched~status \= .Error~SUCCESS then self~engineFault(matched, table)
  count = matched~rows~items
  if worked then return self~workedUpdate(t, i, final, table, raw, e, matched~rows)
  if count = 0 then return .MySQLAnswer~done(0, 0, "Rows matched: 0  Changed: 0  Warnings: 0")
  change = .nil
  do name over values~allIndexes
    x = .MySQLDiffers~new(name, values[name])
    if change == .nil then change = x; else change = .SQLLogicalPredicate~new("OR", change, x)
  end
  if where \== .nil then change = .SQLLogicalPredicate~new("AND", where, change)
  do c over raw["columns"]; if c["touch"] == .true, \set~hasItem(c["name"]) then values[c["name"]] = self~now; end
  r = e~updateWhere(table, change, values)
  if r~status \= .Error~SUCCESS then self~updateFault(r, table, values)
  changed = r~affectedRows; affected = changed; if foundRows then affected = count
  return .MySQLAnswer~done(affected, 0, "Rows matched: "count"  Changed: "changed"  Warnings: 0")
::method updateFault private
  use strict arg r, table, values
  m = r~message~translate
  if m~pos("PRIMARY KEY CONSTRAINT") > 0 | m~pos("UNIQUE CONSTRAINT") > 0 then do
    v = ""; do k over values~allIndexes; v = values[k]; end
    .MySQLFault~raise(1062, "23000", "Duplicate entry '"v"' for key '"table"'")
  end
  self~engineFault(r, table)
/* SET n = n + 1 and the like: numbers, one row after the other, all of them checked before the first is written */
::method workedUpdate private
  expose foundRows
  use strict arg t, i, final, table, raw, e, rows
  d = e~table(table)~definition
  if d~primaryKey~items = 0 then .MySQLFault~unsupported("a worked out UPDATE of a table without a primary key")
  todo = .array~new
  do row over rows
    fresh = .table~new; now = .table~new; do c over raw["columns"]; now[c["name"]~translate] = row[c["name"]]; end
    do p over .MySQLText~list(t, i + 1, final)
      p = self~bare(p, table); c = self~cardOf(raw, p[1])
      v = self~plainValue(p~section(3))
      if v == .nil then v = .array~of(.MySQLSum~work(self~functions(p~section(3)), now))
      if v[1] == .nil, \c["nullable"] then .MySQLFault~raise(1048, "23000", "Column '"c["name"]"' cannot be null")
      v = self~fit(c, v[1])
      now[c["name"]~translate] = v                       /* MySQL works from left to right */
      if d~primaryKey~hasItem(c["name"]) then .MySQLFault~unsupported("a worked out primary key")
      if \(v == row[c["name"]]) then fresh[c["name"]] = v
    end
    if fresh~items = 0 then iterate
    do c over raw["columns"]; if c["touch"] == .true then fresh[c["name"]] = self~now; end
    where = .nil
    do k over d~primaryKey
      x = .SQLComparisonPredicate~new(k, "=", row[k]); if where == .nil then where = x; else where = .SQLLogicalPredicate~new("AND", where, x)
    end
    todo~append(.array~of(where, fresh))
  end
  if todo~items > 1, e == self~live then do
    /* all or nothing, also when the server is killed: the rows go through a transaction of their own */
    self~begin; e = self~writing
    signal on syntax name undo
    do x over todo; r = e~updateWhere(table, x[1], x[2]); if r~status \= .Error~SUCCESS then self~updateFault(r, table, x[2]); end
    self~commit
    signal off syntax
  end
  else do x over todo; r = e~updateWhere(table, x[1], x[2]); if r~status \= .Error~SUCCESS then self~updateFault(r, table, x[2]); end
  affected = todo~items; if foundRows then affected = rows~items
  return .MySQLAnswer~done(affected, 0, "Rows matched: "rows~items"  Changed: "todo~items"  Warnings: 0")
undo:
  f = .MySQLFault~of(condition("O")); self~rollback
  if f == .nil then raise propagate
  .MySQLFault~raise(f~code, f~state, f~text)
::method begin private
  expose began
  began = .true

::method deleteRows private
  use strict arg t
  if \t[min(2, t~items)]~is("FROM") then .MySQLFault~unsupported("DELETE of several tables")
  n = self~tableAt(t, 3); table = n[1]; i = n[2]
  if self~reading~table(table) == .nil then self~noTable(table)
  where = .nil
  if i <= t~items then do
    if t[i]~is("ORDER LIMIT USING AS") then .MySQLFault~unsupported("DELETE ... "t[i]~text)
    if \t[i]~is("WHERE") then .MySQLFault~syntax(t[i]~raw)
    if .MySQLText~find(t, "LIMIT ORDER", i) > 0 then .MySQLFault~unsupported("DELETE ... ORDER BY or LIMIT")
    where = self~predicate(t, i + 1, t~items, .MySQLCard~read(self~reading, table), table)
  end
  r = self~writing~deleteWhere(table, where)
  if r~status \= .Error~SUCCESS then self~engineFault(r, table, "DELETE")
  return .MySQLAnswer~done(r~affectedRows)

/* ---------- questions ---------- */
/* functions whose answer does not hang on a row become values */
::method functions private
  expose lastId rowCount database id server
  use strict arg t
  out = .array~new; i = 1
  do while i <= t~items
    x = t[i]; call = i + 2 <= t~items; if call then call = t[i + 1]~is("(") & t[i + 2]~is(")")
    dot = .false; if i > 1 then dot = t[i - 1]~is(".")
    v = .nil; kind = "S"; w = x~text~translate; bare = .false
    if x~kind == "W", \dot then select
      when "NOW SYSDATE LOCALTIME LOCALTIMESTAMP CURRENT_TIMESTAMP"~wordPos(w) > 0, call | w == "CURRENT_TIMESTAMP" then do; v = self~now; bare = \call; end
      when w == "UTC_TIMESTAMP", call then v = .DateTime~new~toUtcTime~isoDate~translate(" ", "T")~left(19)
      when w == "CURDATE", call then v = self~now~left(10)
      when w == "CURRENT_DATE" then do; v = self~now~left(10); bare = \call; end
      when w == "CURTIME", call then v = self~now~substr(12)
      when w == "UNIX_TIMESTAMP", call then do; v = .DateTime~new~utcIsoDate; v = (.DateTime~new~toUtcTime - .DateTime~new(1970, 1, 1, 0, 0, 0, 0, 0))~totalSeconds~trunc; kind = "N"; end
      when w == "LAST_INSERT_ID", call then do; v = lastId; kind = "N"; end
      when w == "ROW_COUNT", call then do; v = rowCount; kind = "N"; end
      when w == "CONNECTION_ID", call then do; v = id; kind = "N"; end
      when "DATABASE SCHEMA"~wordPos(w) > 0, call then do; v = database; if v == "" then kind = "U"; end
      when w == "VERSION", call then v = server~variable("version")
      when "USER CURRENT_USER SESSION_USER SYSTEM_USER"~wordPos(w) > 0, call then v = "cats@localhost"~changeStr("cats", server~userOf(id))
      when x~text~left(2) == "@@" then do
        n = x~text~substr(3)~lower; if n~pos(".") > 0 then n = n~substr(n~pos(".") + 1)
        v = self~variable(n); bare = .true
        if v == .nil then .MySQLFault~raise(1193, "HY000", "Unknown system variable '"n"'")
        if v~datatype("W") then kind = "N"
      end
      otherwise nop
    end
    if v == .nil then do; out~append(x); i += 1; iterate; end
    raw = x~raw; if \bare then raw = raw"()"
    out~append(.MySQLToken~new(kind, v~string, raw, x~spaced)); i += 1; if \bare then i += 2
  end
  return out
::method variable private
  expose autocommit wait server
  use strict arg n
  select case n
    when "autocommit" then return autocommit~string
    when "innodb_lock_wait_timeout" then return wait
    when "transaction_isolation", "tx_isolation" then return "READ-COMMITTED"
    when "transaction_read_only", "tx_read_only" then return 0
    when "time_zone", "system_time_zone" then return "SYSTEM"
    when "auto_increment_increment", "auto_increment_offset" then return 1
    when "lower_case_table_names" then return 0
    when "sql_mode" then return "STRICT_TRANS_TABLES"
    otherwise return server~variable(n)
  end

::method select private
  expose server database autocommit began
  use strict arg t
  if self~locking(t) then do
    n = t~items; k = 2; if t[n]~is("MODE") then k = 4
    e = self~writing; t = t~section(1, n - k)
  end
  if t~items = 2, t[2]~text~left(2) == "@@", "AUTOCOMMIT TRANSACTION_ISOLATION TX_ISOLATION SQL_MODE"~wordPos(t[2]~text~translate~substr(t[2]~text~translate~lastPos(".") + 1)~changeStr("@@", "")) = 0 then return .nil
  labels = self~labels(t)
  t = self~functions(t)
  out = .array~new; i = 1
  do while i <= t~items
    if t[i]~is("SQL_NO_CACHE SQL_CACHE STRAIGHT_JOIN HIGH_PRIORITY SQL_CALC_FOUND_ROWS") then do; i += 1; iterate; end
    /* LIMIT a, b */
    if t[i]~is("LIMIT"), i + 3 <= t~items, t[i + 2]~is(",") then do
      out~append(t[i]); out~append(t[i + 3]); out~append(.MySQLToken~new("W", "OFFSET")); out~append(t[i + 1]); i += 4; iterate
    end
    /* database.table */
    if i + 2 <= t~items, t[i]~isName, t[i + 1]~is("."), t[i]~text == database, i > 1, t[i - 1]~is("FROM JOIN ,") then i += 2
    out~append(t[i]); i += 1
  end
  t = self~numbers(out)
  if .MySQLText~find(t, "FROM") = 0 then return self~selectValues(t)
  .MySQLText~name(.MySQLToken~new("Q", "x"))
  do k = 1 to t~items
    if t[k]~is("FROM JOIN"), k < t~items, t[k + 1]~isName then do
      n = .MySQLText~name(t[k + 1])
      if self~reading~table(n) == .nil, \t[1]~is("WITH") then self~noTable(n)
    end
  end
  if .MySQLText~risky(t) then return self~oneTable(t, labels)
  r = server~readRows(self~reading, .MySQLText~write(t))
  if r~success = .false then self~engineFault(r, "")
  return .MySQLAnswer~result(self~typed(r, labels, t))
/* a word against a column of numbers: MySQL reads the number at its start, the engine refuses it */
::method numbers private
  use strict arg t
  kinds = .directory~new
  do k = 1 to t~items - 1
    if t[k]~is("FROM JOIN ,"), t[k + 1]~isName then do
      if self~reading~table(t[k + 1]~text) == .nil then iterate
      do c over .MySQLCard~read(self~reading, t[k + 1]~text)["columns"]; kinds[c["name"]~translate] = c["engine"]; end
    end
  end
  do k = 3 to t~items
    if t[k]~kind == "N" | t[k]~kind == "S", t[k - 1]~is("= <> < > <= >="), t[k - 2]~isName then do
      if kinds[t[k - 2]~text~translate] == "DECIMAL", self~digits(t[k]~text) > 9 then .MySQLFault~unsupported("comparing a DECIMAL with more than nine digits in a SELECT: the engine rounds it")
    end
    if t[k]~kind == "S", t[k - 1]~is("= <> < > <= >="), t[k - 2]~isName then do
      kind = kinds[t[k - 2]~text~translate]
      /* dev5 (P3, P4): no kind: the table or the column is not there, and what comes next says so */
      if kind == .nil then iterate
      if "INTEGER DECIMAL"~wordPos(kind) > 0, \t[k]~text~datatype("N") then t[k] = .MySQLToken~new("N", self~leading(t[k]~text))
    end
  end
  return t
::method digits private
  use strict arg v
  return v~translate(" ", ".-+")~space(0)~strip("L", "0")~length
::method leading private
  use strict arg v
  v = v~strip; e = v~verify("0123456789", "N", 1 + (v~left(1) == "-"))
  if e = 0 then e = v~length + 1
  v = v~left(e - 1); if \v~datatype("N") then v = 0
  return v
/* A text with SQL words in it is not given to the engine as SQL. For one table the engine gets the condition as objects. */
::method oneTable private
  expose server
  use strict arg t, labels
  w = .MySQLText~find(t, "WHERE"); f = .MySQLText~find(t, "FROM")
  if w = 0 | .MySQLText~find(t, "JOIN GROUP HAVING UNION DISTINCT LIMIT ORDER") > 0 | w \= f + 2 then .MySQLFault~unsupported("a text with SQL words in it, in a SELECT of this shape")
  table = .MySQLText~name(t[f + 1]); raw = .MySQLCard~read(self~reading, table)
  r = self~reading~selectWhere(table, self~predicate(t, w + 1, t~items, raw, table))
  if r~status \= .Error~SUCCESS then self~engineFault(r, table)
  names = .array~new; types = .array~new; from = .array~new
  do p over .MySQLText~list(t, 2, f - 1)
    p = self~bare(p, table)
    select
      when p~items = 1, p[1]~is("*") then do c over raw["columns"]; names~append(c["name"]); from~append(c["name"]); types~append(self~wire(c["engine"])); end
      when p~items = 4, p[1]~is("COUNT"), p[3]~is("*") then return .MySQLAnswer~table(.array~of("COUNT(*)"), .array~of("INTEGER"), .array~of(.array~of(r~rows~items)))
      when p~items = 1 | (p~items = 3 & p[min(2, p~items)]~is("AS")) then do; c = self~known(raw, p[1]~text); names~append(p~lastItem~text); from~append(c["name"]); types~append(self~wire(c["engine"])); end
      otherwise .MySQLFault~unsupported("a text with SQL words in it, in a SELECT of this shape")
    end
  end
  rows = .array~new; do x over r~rows; row = .array~new; do n over from; w = x[n]; if w \== .nil then w = .MySQLText~unpack(w~string); row~append(w); end; rows~append(row); end
  return .MySQLAnswer~table(names, types, rows)
::method wire private
  use strict arg engineType
  if "INTEGER DECIMAL DATE DATETIME BLOB BOOLEAN"~wordPos(engineType) > 0 then return engineType
  return "VARCHAR"
/* what the projection says of itself: for each item the word of its function, if it has one, and its name */
::method labels private
  use strict arg t
  out = .array~new; f = .MySQLText~find(t, "FROM"); if f = 0 then f = t~items + 1
  do p over .MySQLText~list(t, 2, f - 1)
    kind = ""; if p~items > 1, p[2]~is("(") then kind = p[1]~text~translate
    column = ""
    if kind == "", p[1]~isName then select
      when p~items = 1 then column = p[1]~text
      when p[2]~is("AS") | p~items = 2 then column = p[1]~text
      when p[2]~is("."), p~items = 3 | p~items > 3 then if p[3]~isName then if p~items < 6 then column = p[1]~text"."p[3]~text
      otherwise nop
    end
    out~append(.array~of(kind, column))
  end
  return out
/* what the engine knows of every column of the tables in FROM: name and alias.name; two that differ are not known */
::method columnTypes private
  use strict arg t
  known = .directory~new
  do k = 1 to t~items - 1
    if \t[k]~is("FROM JOIN ,") | \t[k + 1]~isName then iterate
    d = self~reading~table(t[k + 1]~text); if d == .nil then iterate
    alias = t[k + 1]~text; a = k + 2
    if a < t~items, t[a]~is("AS") then a += 1
    if a <= t~items, t[a]~isName, .MySQLText~WORDS~wordPos(t[a]~text~translate) = 0 then alias = t[a]~text
    do c over d~definition~columns
      do n over .array~of(c~name, alias"."c~name)
        n = n~translate; type = self~wire(c~type)
        if known~hasIndex(n) then if known[n] \== type then type = "UNKNOWN"
        known[n] = type
      end
    end
  end
  return known
::method typed private
  use strict arg r, labels, t
  types = r~columnTypes; known = .nil
  if labels~items = r~columns~items then do i = 1 to labels~items
    if types[i] == "UNKNOWN", labels[i][2] \== "" then do
      if known == .nil then known = self~columnTypes(t)
      if known~hasIndex(labels[i][2]~translate) then types[i] = known[labels[i][2]~translate]
    end
    if labels[i][1] == "COUNT" then types[i] = "INTEGER"
    /* the engine adds with nine digits: from there on its sum may be rounded, and a wrong sum of money is worse than none */
    if labels[i][1] == "SUM" | labels[i][1] == "AVG" then do x over r~rows
      v = x~valueAt(r~columns[i]); if v == .nil then iterate
      if v~datatype("N") then if self~digits(v) >= 9 | v~string~pos("E") > 0 then if labels[i][1] == "SUM" | v >= 1000000 then .MySQLFault~unsupported(labels[i][1]" of nine digits and more: the engine may round it")
    end
    if labels[i][1] == "SUM" | labels[i][1] == "AVG", types[i] == "UNKNOWN" then types[i] = "DECIMAL"
    if labels[i][1] == "MIN" | labels[i][1] == "MAX", types[i] == "UNKNOWN" then do
      whole = r~rows~items > 0; do x over r~rows; v = x~valueAt(r~columns[i]); if v == .nil then iterate; if \v~datatype("W") then whole = .false; end
      if whole then types[i] = "INTEGER"
    end
  end
  return r
::method selectValues private
  use strict arg t
  names = .array~new; types = .array~new; row = .array~new
  if t~items = 1 then .MySQLFault~syntax("")
  if .MySQLText~find(t, "WHERE GROUP ORDER UNION HAVING") > 0 then .MySQLFault~unsupported("SELECT without FROM and with more")
  k = .MySQLText~find(t, "LIMIT"); if k > 0 then t = t~section(1, k - 1)
  do p over .MySQLText~list(t, 2)
    if p~items = 0 then .MySQLFault~syntax(",")
    name = ""; do x over p; if x~spaced, name \== "" then name = name" "; name = name || x~raw; end
    if p~items > 2, p[p~items - 1]~is("AS") then do; name = p~lastItem~text; p = p~section(1, p~items - 2); end
    else if p~items > 1, p~lastItem~kind \== "N", p~lastItem~isName | p~lastItem~kind == "S", p[p~items - 1]~isValue then do; name = p~lastItem~text; p = p~section(1, p~items - 1); end
    v = self~plainValue(p)
    if v == .nil then v = .array~of(.MySQLSum~work(p, .table~new), "N")
    names~append(name); row~append(v[1])
    select
      when v[2] \== "N" then types~append("VARCHAR")
      when v[1] == .nil then types~append("VARCHAR")
      when v[1]~datatype("W") then types~append("INTEGER")
      otherwise types~append("DECIMAL")
    end
  end
  return .MySQLAnswer~table(names, types, .array~of(row))

::method show private
  expose house warnings database
  use strict arg t, second
  verb = t[1]~text~translate
  if verb == "SHOW" then select
    when second == "WARNINGS" | second == "ERRORS" then do
      list = warnings; if second == "ERRORS" then list = .array~new
      return .MySQLAnswer~table(.array~of("Level", "Code", "Message"), .array~of("VARCHAR", "INTEGER", "VARCHAR"), list)
    end
    when second == "DATABASES" | second == "SCHEMAS" then do
      rows = .array~new; do n over house~names(database); rows~append(.array~of(n)); end
      return .MySQLAnswer~table(.array~of("Database"), .array~of("VARCHAR"), rows)
    end
    when second == "CREATE", t~items > 3, t[3]~is("TABLE") then do
      n = self~tableAt(t, 4)[1]
      if self~reading~table(n) == .nil then self~noTable(n)
      return .MySQLAnswer~table(.array~of("Table", "Create Table"), .array~of("VARCHAR", "VARCHAR"), .array~of(.array~of(n, self~written(n))))
    end
    when second == "COLUMNS" | second == "FIELDS" then at = 4
    when second == "FULL", t~items > 4, t[3]~is("COLUMNS FIELDS") then at = 5
    when second == "FULL" | "TABLES PROCESSLIST VARIABLES STATUS SESSION GLOBAL"~wordPos(second) > 0 then return .nil
    otherwise .MySQLFault~unsupported("SHOW "second)
  end
  else at = 2
  n = self~tableAt(t, at)[1]
  if self~reading~table(n) == .nil then self~noTable(n)
  raw = .MySQLCard~read(self~reading, n); d = self~reading~table(n)~definition; rows = .array~new
  do c over raw["columns"]
    key = ""; extra = ""; null = "NO"; if c["nullable"] then null = "YES"
    do u over d~uniqueConstraints; if u[1] == c["name"] then key = "MUL"; if u~items = 1, u[1] == c["name"] then key = "UNI"; end
    if d~primaryKey~hasItem(c["name"]) then key = "PRI"
    if raw["auto"] == c["name"] then extra = "auto_increment"
    v = c["default"]; if v \== .nil then v = .MySQLText~unpack(v); if v == "\now" then do; v = "CURRENT_TIMESTAMP"; extra = "DEFAULT_GENERATED"; end
    if c["touch"] == .true then extra = (extra "on update CURRENT_TIMESTAMP")~strip
    rows~append(.array~of(c["name"], c["type"], null, key, v, extra))
  end
  return .MySQLAnswer~table(.array~of("Field", "Type", "Null", "Key", "Default", "Extra"), .array~of("VARCHAR", "VARCHAR", "VARCHAR", "VARCHAR", "VARCHAR", "VARCHAR"), rows)
::method written private
  expose house place
  use strict arg n
  e = self~reading; raw = .MySQLCard~read(e, n); d = e~table(n)~definition; nl = "0a"x; lines = .array~new
  do c over raw["columns"]
    s = "  `"c["name"]"` "c["type"]
    if \c["nullable"] then s = s "NOT NULL"
    select
      when raw["auto"] == c["name"] then s = s "AUTO_INCREMENT"
      when c["hasDefault"] \== .true then if c["nullable"] then s = s "DEFAULT NULL"; else nop
      when c["default"] == .nil then s = s "DEFAULT NULL"
      when c["default"] == "\now" then s = s "DEFAULT CURRENT_TIMESTAMP"
      otherwise s = s "DEFAULT" .MySQLText~literal(.MySQLText~unpack(c["default"]))
    end
    if c["touch"] == .true then s = s "ON UPDATE CURRENT_TIMESTAMP"
    lines~append(s)
  end
  if d~primaryKey~items > 0 then lines~append("  PRIMARY KEY (`"d~primaryKey~toString("L", "`,`")"`)")
  do u over d~uniqueConstraints; lines~append("  UNIQUE KEY `"u[1]"` (`"u~toString("L", "`,`")"`)"); end
  k = 0
  do fk over d~foreignKeys
    k += 1; s = "  CONSTRAINT `"n"_ibfk_"k"` FOREIGN KEY (`"fk~column"`) REFERENCES `"fk~referencesTable"` (`"fk~referencesColumn"`)"
    if fk~onDelete \== "RESTRICT" then s = s "ON DELETE" fk~onDelete
    if fk~onUpdate \== "RESTRICT" then s = s "ON UPDATE" fk~onUpdate
    lines~append(s)
  end
  tail = ") ENGINE=InnoDB"
  if raw["auto"] \== "" then do
    home = place; if home == "" then home = e~root
    next = house~counter(home, e, n, raw["auto"]); if next > 1 then tail = tail "AUTO_INCREMENT="next
  end
  return "CREATE TABLE `"n"` ("nl || lines~toString("L", ","nl) || nl || tail "DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin"

/* the engine's refusal with MySQL's number */
::method engineFault private
  expose database
  use strict arg r, table, verb = ""
  m = r~message~string; u = m~translate; e = r~error~string~translate
  last = m~word(m~words)
  select
    when u~pos("TABLE NOT FOUND") > 0 then self~noTable(last)
    when u~pos("UNKNOWN COLUMN") > 0 | u~pos("UNKNOWN OR AMBIGUOUS") > 0 then .MySQLFault~raise(1054, "42S22", "Unknown column '"last"' in 'field list'")
    when u~pos("NOT NULL CONSTRAINT") > 0 then .MySQLFault~raise(1048, "23000", "Column '"last"' cannot be null")
    when u~pos("ALREADY EXISTS") > 0 then .MySQLFault~raise(1050, "42S01", "Table '"last"' already exists")
    when u~pos("FOREIGN KEY PARENT TABLE") > 0 then .MySQLFault~raise(1824, "HY000", "Failed to open the referenced table '"last"'")
    when u~pos("FOREIGN KEY") > 0, table \== "", u~pos("TARGET") > 0 | u~pos("TYPES") > 0 | u~pos("UNSUPPORTED") > 0 | u~pos("COLUMN NOT") > 0 then .MySQLFault~raise(1215, "HY000", "Cannot add foreign key constraint: "m)
    when u~pos("FOREIGN KEY") > 0 | u~pos("REFERENC") > 0 then do
      if verb == "DELETE" | u~pos("RESTRICT") > 0 | u~pos("PARENT.DELETE") > 0 then .MySQLFault~raise(1451, "23000", "Cannot delete or update a parent row: a foreign key constraint fails ("m")")
      .MySQLFault~raise(1452, "23000", "Cannot add or update a child row: a foreign key constraint fails ("m")")
    end
    when u~pos("PRIMARY KEY CONSTRAINT") > 0 | u~pos("UNIQUE CONSTRAINT") > 0 then .MySQLFault~raise(1062, "23000", "Duplicate entry for key '"table"'")
    when e == .Error~SQLPARSEERROR then .MySQLFault~raise(1064, "42000", "You have an error in your SQL syntax; "m)
    when e == .Error~SQLUNSUPPORTED then .MySQLFault~unsupported(m)
    otherwise .MySQLFault~raise(1105, "HY000", m)
  end

/* + - * / and brackets over numbers and the columns of one row; NULL makes NULL */
::class MySQLSum public
::method work class
  use strict arg tokens, row
  s = self~new(tokens, row); v = s~sum; s~finish; return v
::method init
  expose t i row
  use strict arg t, row
  i = 1
::method finish
  expose t i
  if i <= t~items then .MySQLFault~unsupported("this expression: "t[i]~raw)
::method peek private
  expose t i
  use strict arg words
  if i > t~items then return .false
  return t[i]~is(words)
::method sum
  expose t i
  v = self~product
  do while self~peek("+ -")
    o = t[i]~text; i += 1; w = self~product
    if v == .nil | w == .nil then v = .nil; else if o == "+" then v = v + w; else v = v - w
  end
  return v
::method product private
  expose t i
  v = self~one
  do while self~peek("* /")
    o = t[i]~text; i += 1; w = self~one
    select
      when v == .nil | w == .nil then v = .nil
      when o == "*" then v = v * w
      when w = 0 then v = .nil
      otherwise do   /* MySQL: four places more than the first number has */
        places = 0; if v~pos(".") > 0 then places = v~length - v~pos(".")
        v = format(v / w, , min(30, places + 4), 0)~strip
      end
    end
  end
  return v
::method one private
  expose t i row
  if i > t~items then .MySQLFault~syntax("")
  x = t[i]; i += 1
  select
    when x~is("-") then do; v = self~one; if v == .nil then return .nil; return -v; end
    when x~is("+") then return self~one
    when x~is("(") then do; v = self~sum; if \self~peek(")") then .MySQLFault~syntax(x~raw); i += 1; return v; end
    when x~kind == "U" then return .nil
    when x~kind == "N" then return x~text
    when x~isName, row~hasIndex(x~text~translate) then do
      v = row[x~text~translate]; if v \== .nil then if \v~datatype("N") then .MySQLFault~unsupported("reckoning with a text")
      return v
    end
    when x~isName, \self~peek("(") then .MySQLFault~raise(1054, "42S22", "Unknown column '" || x~text"' in 'field list'")
    otherwise .MySQLFault~unsupported("this expression: " || x~raw)
  end
