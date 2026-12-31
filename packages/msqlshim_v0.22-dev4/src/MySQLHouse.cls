/* MySQLHouse.cls - the databases of one server: their folders, the one writer of each, the ids that count up.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). msqlshim v0.22-dev4. */
::requires "NoSQLServer.cls"
::requires "MySQLText.cls"
::options digits 40

::class MySQLHouse public
::constant HOME "nosqlserver"
::attribute root get
::attribute gate get
::method init
  expose root engines gate counters locks sessions
  use strict arg engine, gate
  root = engine~root; engines = .directory~new; engines[self~HOME] = engine
  counters = .directory~new; locks = .directory~new; sessions = .directory~new
  self~sweep(root)
  /* A database that was killed between the two renames of a commit has no folder at this moment. Its journal says so,
     and the engine puts it right; before that, nobody may believe that there is no such database. */
  call SysFileTree self~folder"/*.txpublish.yaml", "j.", "FO"
  do i = 1 to j.0
    place = j.i~left(j.i~length - ".txpublish.yaml"~length)
    code = .DatabaseFileSystem~recoverPublication(place)
    say "msqlshim: an open commit of" place "was put right at the start, code" code
  end

/* Databases made with CREATE DATABASE live beside the root. As long as there is none, every name means the root,
   as in v0.21.2. After the first one, a name that was not made is error 1049, as in MySQL. */
::method folder private unguarded
  expose root
  return root".databases"
::method made unguarded
  expose root
  out = .array~new
  call SysFileTree self~folder"/*", "d.", "DO"
  do i = 1 to d.0
    n = d.i~substr(d.i~lastPos("/") + 1)
    if n~pos(".") = 0 then out~append(n)
  end
  return out~sort
::method names unguarded
  use strict arg current
  out = self~made
  if out~items = 0 then return .array~of(current)
  out~append(self~HOME); return out~sort
::method has unguarded
  use strict arg name
  if name == self~HOME then return .true
  made = self~made
  if made~items = 0 then return .true
  return made~hasItem(name)
::method check unguarded
  use strict arg name
  if name == "" then .MySQLFault~raise(1046, "3D000", "No database selected")
  if name~verify(.MySQLText~letters) > 0 | name~length > 64 | \self~has(name) then .MySQLFault~raise(1049, "42000", "Unknown database '"name"'")
  return name
::method engine
  expose engines
  use strict arg name
  if self~made~hasItem(name) then do
    if \engines~hasIndex(name) then do
      path = self~folder"/"name
      e = .FileDatabaseEngine~new(path); self~sweep(e~root); engines[name] = e
    end
    return engines[name]
  end
  return engines[self~HOME]
::method create
  use strict arg name
  if name == self~HOME | self~made~hasItem(name) then return .false
  call SysMkDir self~folder
  path = self~folder"/"name
  if SysMkDir(path) \= 0 then .MySQLFault~raise(1006, "HY000", "Can't create database '"name"'")
  e = .FileDatabaseEngine~new(path); e~writeCatalog(e~readCatalog)
  return .true
::method drop
  expose engines
  use strict arg name
  if \self~made~hasItem(name) then return .false
  e = self~engine(name); tables = 0
  names = e~readCatalog["tables"]; if names \== .nil then tables = names~items
  if names \== .nil then do n over names; self~forget(e~root, n); end
  engines~remove(name); self~close(e~root)
  .DatabaseFileSystem~removeTree(self~folder"/"name)
  return tables

/* copies of work that a server killed in the middle left behind. A finished commit was put right by the engine before this. */
::method sweep private
  use strict arg place
  call SysFileTree place".mytxn-*", "d.", "DO"
  do i = 1 to d.0; .DatabaseFileSystem~removeTree(d.i); end
  /* A kill while the engine clears the old copy after a commit leaves a part of it, and the engine then forgets it.
     It goes only when the engine has no commit open and the database itself stands. */
  if stream(.DatabaseFileSystem~publicationJournalPath(place), "c", "query exists") \== "" then return
  if stream(place"/database.yaml", "c", "query exists") == "" then return
  call SysFileTree place".backup-*", "d.", "DO"
  do i = 1 to d.0; .DatabaseFileSystem~removeTree(d.i); end

/* who is connected, for KILL */
::method enter; expose sessions; use strict arg id, session; sessions[id] = session
::method leave; expose sessions; use strict arg id; sessions~remove(id)
::method session; expose sessions; use strict arg id; return sessions[id]

/* the one writer of a database */
::method lock unguarded
  use strict arg place, who, seconds, session
  if self~take(place, who) then return .true
  end = time("F") + seconds * 1000000
  do while time("F") < end
    call SysSleep 0.02
    if session~stopped then .MySQLFault~raise(1317, "70100", "Query execution was interrupted")
    if self~take(place, who) then return .true
  end
  .MySQLFault~raise(1205, "HY000", "Lock wait timeout exceeded; try restarting transaction")
::method take
  expose locks
  use strict arg place, who
  if locks~hasIndex(place) then return locks[place] == who
  locks[place] = who; return .true
::method unlock
  expose locks
  use strict arg place, who
  if locks~hasIndex(place) then if locks[place] == who then locks~remove(place)

/* a copy of a database to work in */
::method copy unguarded
  use strict arg from
  target = SysTempFileName(from~left(self~base(from)~length)".mytxn-??????")
  if SysMkDir(target) \= 0 then .MySQLFault~raise(1030, "HY000", "No place for the working copy of a transaction")
  if .DatabaseFileSystem~copyTree(from, target) \= 0 then do
    .DatabaseFileSystem~removeTree(target)
    .MySQLFault~raise(1030, "HY000", "The working copy of a transaction could not be made")
  end
  return target
::method base private unguarded
  use strict arg place
  p = place~pos(".mytxn-"); if p = 0 then return place
  return place~left(p - 1)
::method close unguarded
  use strict arg place
  rt = .local["NOSQLSERVER.RUNTIME"]; if rt == .nil then return
  rt~logs~remove(place); rt~eventRegistries~remove(place)
  do k over rt~primaryKeyCaches~allIndexes
    if k~startsWith(place"::") then rt~primaryKeyCaches~remove(k)
  end
::method discard unguarded
  use strict arg place
  .DatabaseFileSystem~removeTree(place); self~close(place)
/* the copy takes the place of the database; the engine's own journal makes this safe against a kill */
::method publish unguarded
  use strict arg engine, stage, signature
  token = stage; rt = engine~runtime
  if \rt~beginTransactionPublish(engine~root, token) then .MySQLFault~raise(1205, "HY000", "Another transaction is being written")
  code = .DatabaseFileSystem~publishClone(engine~root, stage, signature)
  rt~endTransactionPublish(engine~root, token)
  self~close(stage); self~close(engine~root)
  if code \= 0 then do
    self~discard(stage)
    if code = 10 | code = 15 then .MySQLFault~raise(1213, "40001", "The database was changed by another program; try restarting transaction")
    .MySQLFault~raise(1180, "HY000", "Got error "code" during COMMIT")
  end

/* ids that count up. The highest number of the memory, the file and the table counts, so that a number is never given twice. */
::method counter
  expose counters
  use strict arg home, engine, table, column
  key = home"|"table
  if \counters~hasIndex(key) then do
    high = 0
    t = engine~table(table)
    if t \== .nil then do row over t~readRows
      v = row[column]; if v \== .nil then if v > high then high = v
    end
    counters[key] = high + 1
  end
  kept = self~readNext(engine~root, table)
  if kept > counters[key] then counters[key] = kept
  return counters[key]
::method moveCounter
  expose counters
  use strict arg home, engine, table, next
  key = home"|"table
  if counters~hasIndex(key) then if counters[key] >= next then next = counters[key]
  counters[key] = next
  self~writeNext(engine~root, table, next)
::method setCounter
  expose counters
  use strict arg home, engine, table, next
  counters[home"|"table] = next; self~writeNext(engine~root, table, next)
::method forget unguarded
  use strict arg home, table
  self~dropCounter(home"|"table)
  rt = .local["NOSQLSERVER.RUNTIME"]
  if rt \== .nil then rt~primaryKeyCaches~remove(home"::"table~translate)
::method dropCounter private
  expose counters
  use strict arg key
  counters~remove(key)
::method readNext private unguarded
  use strict arg place, table
  high = 1
  /* two files: a kill between writing and renaming loses neither */
  do f over .array~of(place"/mysql/"table".next", place"/mysql/"table".next.new")
    if stream(f, "c", "query exists") == "" then iterate
    v = linein(f); call stream f, "c", "close"
    if v~datatype("W") then if v > high then high = v
  end
  return high
::method writeNext private unguarded
  use strict arg place, table, next
  call SysMkDir place"/mysql"
  f = place"/mysql/"table".next"
  call SysFileDelete f".new"
  call lineout f".new", next; call stream f".new", "c", "close"
  call SysFileDelete f
  if SysFileMove(f".new", f) \= 0 then .MySQLFault~raise(1030, "HY000", "The next id of '"table"' could not be written")

/* what MySQL knows of a table and the engine does not */
::class MySQLCard public
::method read class
  use strict arg engine, table
  t = engine~table(table)
  if t == .nil then return .nil
  f = engine~root"/mysql/"table".yaml"; raw = .nil
  if stream(f, "c", "query exists") \== "" then do
    raw = .Yaml~new~parseFile(f); self~turn(raw, "X2C")
    /* a table that another program dropped and made again has other columns */
    if raw["columns"]~items \= t~definition~columns~items then raw = .nil
    else do i = 1 to raw["columns"]~items
      if raw["columns"][i]["name"] \== t~definition~columns[i]~name then do; raw = .nil; leave; end
    end
  end
  if raw == .nil then do
    raw = .table~new; raw["auto"] = ""; list = .array~new
    do c over t~definition~columns
      x = .table~new; x["name"] = c~name; x["engine"] = c~type; x["type"] = self~plain(c~type); x["nullable"] = c~nullable
      x["kind"] = "PLAIN"; x["size"] = 0; x["scale"] = 0; list~append(x)
    end
    raw["columns"] = list
  end
  return raw
::method plain class
  use strict arg type
  select case type~translate
    when "INTEGER" then return "int"
    when "BOOLEAN" then return "tinyint(1)"
    when "VARCHAR" then return "varchar(1024)"
    otherwise return type~lower
  end
::method write class
  use strict arg engine, table, raw
  call SysMkDir engine~root"/mysql"
  self~turn(raw, "C2X")
  .Yaml~toYamlFile(raw, engine~root"/mysql/"table".yaml")
/* Defaults and the words of an ENUM lie in the file as "x" and hex: as plain words, 0.00 came back as 0 and 007 as 7. */
::method turn class private
  use strict arg raw, way
  do c over raw["columns"]
    d = c["default"]
    if d \== .nil then if way == "C2X" then c["default"] = "x"d~string~c2x; else c["default"] = d~string~substr(2)~x2c
    if c["values"] \== .nil then do i = 1 to c["values"]~items
      v = c["values"][i]~string
      if way == "C2X" then c["values"][i] = "x"v~c2x; else c["values"][i] = v~substr(2)~x2c
    end
  end
::method remove class
  use strict arg engine, table
  call SysFileDelete engine~root"/mysql/"table".yaml"
  call SysFileDelete engine~root"/mysql/"table".next"
  call SysFileDelete engine~root"/mysql/"table".next.new"
