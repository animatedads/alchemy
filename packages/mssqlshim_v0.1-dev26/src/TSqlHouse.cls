/* TSqlHouse.cls - the databases of one server, their tables as SQL Server describes them, and the one transaction.
 * Part of mssqlshim.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 31 December 2026.
 *
 * A database is a folder of NoSQLServer's file engine under the root, read through its Db2 personality (that one
 * keeps lengths, CHAR, DECIMAL(p,s), and compares texts without the blanks at their end, as SQL Server does).
 * Beside the tables lies mssql.catalog: for each table its name as it was written, and for each column its
 * SQL Server type, IDENTITY and DEFAULT.  The engine has no such things. */
::requires "NoSQLServer.cls"
::requires "NoSQLServerDB2Personality.cls"
::requires "TSqlText.cls"

::class TSqlColumn public
::attribute name            /* as written */
::attribute type            /* INT BIGINT SMALLINT TINYINT BIT DECIMAL MONEY FLOAT CHAR VARCHAR NCHAR NVARCHAR DATETIME DATETIME2 DATE TIME UNIQUEIDENTIFIER */
::attribute length          /* characters; -1 is MAX */
::attribute precision
::attribute scale
::attribute nullable
::attribute identity        /* .true when IDENTITY */
::attribute default         /* the expression as written, or "" */
::method init
  expose name type length precision scale nullable identity default
  use arg name, type
  length = 0; precision = 0; scale = 0; nullable = .true; identity = .false; default = ""
::method isText
  expose type
  return wordPos(type, "CHAR VARCHAR NCHAR NVARCHAR") > 0
::method isNumber
  expose type
  return wordPos(type, "INT BIGINT SMALLINT TINYINT BIT DECIMAL MONEY FLOAT") > 0

::class TSqlTable public
::attribute name
::attribute columns
::attribute nextIdentity
::attribute increment
::attribute system
::attribute keys            /* PRIMARY KEY and UNIQUE: arrays of "P" or "U" and then the names of the columns, in capitals (v0.1-dev8) */
::method init
  expose name columns nextIdentity increment system keys
  use arg name
  columns = .array~new; nextIdentity = 1; increment = 1; system = .false; keys = .array~new
::method column
  expose columns
  use arg name
  name = name~upper
  do c over columns
    if c~name~upper == name then return c
  end
  return .nil
::method identityColumn
  expose columns
  do c over columns
    if c~identity then return c
  end
  return .nil

::class TSqlHouse public
::attribute root get
::attribute clock            /* an object with now, in place of the computer's clock; .nil for the computer's */
::attribute lockSeconds
::method init
  expose root open catalogs owner serial clock lockSeconds
  use arg root
  root = root~strip("T", "/")
  open = .directory~new; catalogs = .directory~new; owner = .nil; serial = 0; clock = .nil; lockSeconds = 5
  call SysMkDir root
  if \self~exists("master") then self~create("master")
  self~sweep

/* Copies that a kill left behind are of transactions that never committed. */
::method sweep
  expose root
  call SysFileTree root || "/*.tx-*", "F.", "DO"
  do i = 1 to F.0; call tsqlRemoveTree F.i; end
  call SysFileTree root || "/*.old-*", "F.", "DO"
  do i = 1 to F.0; call tsqlRemoveTree F.i; end

::method folder
  expose root
  use arg database
  return root || "/" || database~upper

::method exists
  use arg database
  if verify(database~upper, "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_") > 0 | database = "" then return .false
  return SysIsFileDirectory(self~folder(database))

::method create
  use arg database
  call SysMkDir self~folder(database)
  s = .stream~new(self~folder(database) || "/mssql.name"); s~open("WRITE REPLACE"); s~lineout(database); s~close

::method drop
  expose open catalogs
  use arg database
  open~remove(database~upper); catalogs~remove(database~upper)
  call tsqlRemoveTree self~folder(database)

::method nameOf
  use arg database
  f = self~folder(database) || "/mssql.name"
  if \SysFileExists(f) then return database
  s = .stream~new(f); name = s~linein; s~close
  return name

::method names
  expose root
  list = .array~new
  call SysFileTree root || "/*", "F.", "DO"
  do i = 1 to F.0
    n = filespec("N", F.i)
    if n~pos(".") = 0 then list~append(self~nameOf(n))
  end
  return list~sort

/* The database as the engine sees it.  One object for each folder; it is made again after a commit. */
::method engineOf
  expose open
  use arg folder, user
  db = open[folder]
  if db == .nil then do
    db = .NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(folder), user~upper, "DBO", "MSSQL")
    /* a and A are the same, as in SQL Server's usual collation.  NoSQLServer has this from v0.94-dev19; an older one
       found first on REXX_PATH is said in plain words (asked by lane steel-cage-machines, REQ-00017559). */
    if \self~caseless(db) then do
      found = "an older one"
      build = .context~package~findClass("NoSQLServerBuild")
      if build \== .nil then found = "v" || build~release
      raise syntax 93.900 array(.TSqlFault~new(50000, 16, "Ganger needs NoSQLServer v0.94-dev19 or newer; found" found || ". Put the folder of the newer NoSQLServer before any other on REXX_PATH."))
    end
    open[folder] = db
  end
  return db

::method caseless
  use arg db
  signal on syntax
  db~caselessTexts = .true
  return .true
syntax:
  return .false

::method forget
  expose open catalogs
  use arg folder
  open~remove(folder); catalogs~remove(folder)

/* ---- the catalogue: one line for each table and each column, fields parted by a tab ---- */
::method catalog
  expose catalogs
  use arg folder
  c = catalogs[folder]
  if c \== .nil then return c
  c = .directory~new
  f = folder || "/mssql.catalog"
  if SysFileExists(f) then do
    s = .stream~new(f); s~open("READ")
    tab = "09"~x2c
    t = .nil
    do while s~lines > 0
      line = s~linein
      parse var line kind (tab) rest
      if kind == "T" then do
        parse var rest name (tab) next (tab) step (tab) system
        t = .TSqlTable~new(name); t~nextIdentity = next; t~increment = step; t~system = (system == 1)
        c[name~upper] = t
      end
      else if kind == "C" & t \== .nil then do
        parse var rest name (tab) type (tab) length (tab) precision (tab) scale (tab) nullable (tab) identity (tab) default
        col = .TSqlColumn~new(name, type)
        col~length = length; col~precision = precision; col~scale = scale; col~nullable = (nullable == 1); col~identity = (identity == 1); col~default = default
        t~columns~append(col)
      end
      else if kind == "K" & t \== .nil then t~keys~append(rest~makeArray(tab))
    end
    s~close
  end
  catalogs[folder] = c
  return c

::method saveCatalog
  use arg folder
  c = self~catalog(folder)
  tab = "09"~x2c
  s = .stream~new(folder || "/mssql.catalog.new"); s~open("WRITE REPLACE")
  do key over c~allIndexes~sort
    t = c[key]
    s~lineout("T" || tab || t~name || tab || t~nextIdentity || tab || t~increment || tab || t~system)
    do col over t~columns
      s~lineout("C" || tab || col~name || tab || col~type || tab || col~length || tab || col~precision || tab || col~scale || tab || col~nullable || tab || col~identity || tab || col~default)
    end
    do k over t~keys
      s~lineout("K" || tab || k~makeString("L", tab))
    end
  end
  s~close
  call SysFileDelete folder || "/mssql.catalog"
  call SysFileMove folder || "/mssql.catalog.new", folder || "/mssql.catalog"

/* The views of a database: name in capitals -> .Array(name, text, .Array of the names of its columns).  Read from the folder each time */
::method views
  use arg folder
  d = .directory~new; f = folder || "/mssql.views"; if \SysFileExists(f) then return d
  s = .stream~new(f); s~open("READ"); do l over s~arrayIn; if l~words < 2 then iterate; n = .array~new; do i = 3 to l~words; n~append(l~word(i)~x2c); end; d[l~word(1)~x2c~upper] = .array~of(l~word(1)~x2c, l~word(2)~x2c, n); end; s~close; return d
::method setView
  use arg folder, key, view
  d = self~views(folder); if view == .nil then d~remove(key); else d[key] = view; f = folder || "/mssql.views"; s = .stream~new(f || ".new"); s~open("WRITE REPLACE")
  do k over d~allIndexes~sort; v = d[k]; l = v[1]~c2x v[2]~c2x; do n over v[3]; l = l n~c2x; end; s~lineout(l); end; s~close; call SysFileDelete f; call SysFileMove f || ".new", f

/* ---- one writer at a time.  A session with an open transaction keeps the house until it ends. ---- */
::method take
  expose owner lockSeconds
  use arg session, seconds = (lockSeconds)
  if seconds == .nil then seconds = lockSeconds
  waited = 0
  do forever
    if self~tryTake(session) then return .true
    if waited >= seconds then return .false
    call SysSleep 0.05
    waited += 0.05
  end

::method tryTake
  expose owner
  use arg session
  if owner == .nil | owner == session then do; owner = session; return .true; end
  return .false

::method free
  expose owner
  use arg session
  if owner == session then owner = .nil

::method owner
  expose owner
  return owner

/* A transaction works in a copy of the database; others see nothing of it. */
::method copyFor
  expose serial
  use arg database
  serial += 1
  from = self~folder(database)
  to = from || ".tx-" || serial
  call tsqlCopyTree from, to
  return to

::method publish
  expose serial
  use arg database, copy
  home = self~folder(database)
  serial += 1
  old = home || ".old-" || serial
  self~forget(home); self~forget(copy)
  call SysFileMove home, old
  call SysFileMove copy, home
  call tsqlRemoveTree old

::method discard
  use arg copy
  self~forget(copy)
  call tsqlRemoveTree copy

::method now
  expose clock
  if clock \== .nil then return clock~now
  t = .DateTime~new
  return t~isoDate~left(10) t~isoDate~substr(12, 8) || "." || t~microseconds~right(6, 0) || "0"

::routine tsqlCopyTree public
  use arg from, to
  call SysMkDir to
  call SysFileTree from || "/*", "D.", "DO"
  do i = 1 to D.0
    call tsqlCopyTree D.i, to || "/" || filespec("N", D.i)
  end
  call SysFileTree from || "/*", "F.", "FO"
  do i = 1 to F.0
    call SysFileCopy F.i, to || "/" || filespec("N", F.i)
  end
  return

::routine tsqlRemoveTree public
  use arg folder
  if \SysIsFileDirectory(folder) then return
  call SysFileTree folder || "/*", "D.", "DO"
  do i = 1 to D.0
    call tsqlRemoveTree D.i
  end
  call SysFileTree folder || "/*", "F.", "FO"
  do i = 1 to F.0
    call SysFileDelete F.i
  end
  call SysRmDir folder
  return
