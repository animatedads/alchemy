/* TSqlProcedures.cls - the system procedures that tools and drivers call when they connect: sp_who, sp_tables,
 * sp_columns and sp_helpdb (v0.1-dev10).  Part of mssqlshim.  Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6),
 * 31 December 2026.
 *
 * The names and types of the columns are those of Microsoft's documentation of each procedure (learn.microsoft.com,
 * read 31 December 2026).  The type numbers in sp_columns are ODBC's.  Nothing here was compared with a run on a
 * SQL Server. */
::requires "TSqlHouse.cls"
::requires "TSqlAnswer.cls"

::class TSqlProcedures public

::method known class
  use arg name
  return wordPos(name~upper, "SP_WHO SP_TABLES SP_COLUMNS SP_HELPDB") > 0

/* The parameters of each, in their order. */
::method parameters class
  use arg name
  select
    when name~upper == "SP_WHO" then return "LOGINAME"
    when name~upper == "SP_TABLES" then return "TABLE_NAME TABLE_OWNER TABLE_QUALIFIER TABLE_TYPE FUSEPATTERN"
    when name~upper == "SP_COLUMNS" then return "TABLE_NAME TABLE_OWNER TABLE_QUALIFIER COLUMN_NAME ODBCVER"
    otherwise return "DBNAME"
  end

/* A column of an answer. */
::method label class private
  use arg name, type, length = 0
  return .TSqlLabel~new(name, type, length)

::method sysname class private
  use arg name
  return self~label(name, "NVARCHAR", 128)

/* Does a name fit a pattern of LIKE: %, _ and [x] for the character itself?  Without case. */
::method fits class
  use arg name, pattern, usePattern = .true
  if pattern == .nil then return .true
  if \usePattern then return name~caselessCompare(pattern) = 0
  return self~match(name~upper, 1, pattern~upper, 1)

::method match class private
  use arg name, n, pattern, p
  if p > pattern~length then return n > name~length
  c = pattern~subChar(p)
  if c == "%" then do
    do i = n to name~length + 1
      if self~match(name, i, pattern, p + 1) then return .true
    end
    return .false
  end
  if n > name~length then return .false
  if c == "[" & pattern~subChar(p + 2) == "]" then do
    if name~subChar(n) \== pattern~subChar(p + 1) then return .false
    return self~match(name, n + 1, pattern, p + 3)
  end
  if c \== "_" & c \== name~subChar(n) then return .false
  return self~match(name, n + 1, pattern, p + 1)

::method who class
  use arg session, filter
  labels = .array~of(self~label("spid", "SMALLINT"), self~label("ecid", "SMALLINT"), self~label("status", "NCHAR", 30), self~label("loginame", "NCHAR", 128), self~label("hostname", "NCHAR", 128), self~label("blk", "CHAR", 5), self~label("dbname", "NCHAR", 128), self~label("cmd", "NCHAR", 26), self~label("request_id", "INT"))
  rows = .array~new
  wanted = .true
  if filter \== .nil then do
    if datatype(filter, "W") then wanted = (filter = session~spid)
    else if filter~upper \== "ACTIVE" then wanted = (filter~caselessCompare(session~user) = 0)
  end
  if wanted then rows~append(.array~of(session~spid, 0, "runnable"~left(30), session~user~left(128), session~host~left(128), "0"~left(5), session~database~left(128), "SELECT"~left(26), 0))
  return .TSqlAnswer~table(labels, rows)

/* The tables of the database of the session, as TSqlHouse's catalogue has them.  Views of the server are not listed. */
::method tables class
  use arg database, catalog, name, owner, type, usePattern
  labels = .array~of(self~sysname("TABLE_QUALIFIER"), self~sysname("TABLE_OWNER"), self~sysname("TABLE_NAME"), self~label("TABLE_TYPE", "VARCHAR", 32), self~label("REMARKS", "VARCHAR", 254))
  rows = .array~new
  wanted = .true
  if type \== .nil then do
    wanted = .false
    do item over type~makeArray(",")
      if item~strip~strip("B", "'")~upper == "TABLE" then wanted = .true
    end
  end
  if wanted & self~fits("dbo", owner, usePattern) then do key over catalog~allIndexes~sort
    t = catalog[key]
    if \t~system then if self~fits(t~name, name, usePattern) then rows~append(.array~of(database, "dbo", t~name, "TABLE", .nil))
  end
  return .TSqlAnswer~table(labels, rows)

::method columns class
  use arg database, catalog, name, owner, column
  labels = .array~of(self~sysname("TABLE_QUALIFIER"), self~sysname("TABLE_OWNER"), self~sysname("TABLE_NAME"), self~sysname("COLUMN_NAME"), self~label("DATA_TYPE", "SMALLINT"), self~sysname("TYPE_NAME"), self~label("PRECISION", "INT"), self~label("LENGTH", "INT"), self~label("SCALE", "SMALLINT"), self~label("RADIX", "SMALLINT"), self~label("NULLABLE", "SMALLINT"), self~label("REMARKS", "VARCHAR", 254), self~label("COLUMN_DEF", "NVARCHAR", 4000), self~label("SQL_DATA_TYPE", "SMALLINT"), self~label("SQL_DATETIME_SUB", "SMALLINT"), self~label("CHAR_OCTET_LENGTH", "INT"), self~label("ORDINAL_POSITION", "INT"), self~label("IS_NULLABLE", "VARCHAR", 254), self~label("SS_DATA_TYPE", "TINYINT"))
  rows = .array~new
  if self~fits("dbo", owner) then do key over catalog~allIndexes~sort
    t = catalog[key]
    if t~system then iterate
    if \self~fits(t~name, name) then iterate
    n = 0
    do c over t~columns
      n += 1
      if \self~fits(c~name, column) then iterate
      rows~append(self~columnRow(database, t~name, c, n))
    end
  end
  return .TSqlAnswer~table(labels, rows)

::method columnRow class private
  use arg database, table, c, n
  type = c~type
  scale = .nil; radix = .nil; octets = .nil; sub = .nil
  select
    when type == "INT" then do; code = 4; precision = 10; length = 4; scale = 0; radix = 10; end
    when type == "BIGINT" then do; code = -5; precision = 19; length = 8; scale = 0; radix = 10; end
    when type == "SMALLINT" then do; code = 5; precision = 5; length = 2; scale = 0; radix = 10; end
    when type == "TINYINT" then do; code = -6; precision = 3; length = 1; scale = 0; radix = 10; end
    when type == "BIT" then do; code = -7; precision = 1; length = 1; end
    when type == "DECIMAL" then do; code = 3; precision = c~precision; length = c~precision + 2; scale = c~scale; radix = 10; end
    when type == "MONEY" then do; code = 3; precision = 19; length = 21; scale = 4; radix = 10; end
    when type == "FLOAT" then do; code = 6; precision = 15; length = 8; radix = 10; end
    when type == "CHAR" | type == "VARCHAR" then do
      code = 1; if type == "VARCHAR" then code = 12
      precision = c~length; if precision < 0 then precision = 2147483647
      length = precision; octets = precision
    end
    when type == "NCHAR" | type == "NVARCHAR" then do
      code = -8; if type == "NVARCHAR" then code = -9
      precision = c~length; if precision < 0 then precision = 1073741823
      length = precision * 2; octets = length
    end
    when type == "DATETIME" then do; code = 11; precision = 23; length = 16; scale = 3; end
    when type == "DATETIME2" then do; code = -9; precision = 27; length = 54; end
    when type == "DATE" then do; code = -9; precision = 10; length = 20; end
    when type == "TIME" then do; code = -9; precision = 16; length = 32; end
    when type == "UNIQUEIDENTIFIER" then do; code = -11; precision = 36; length = 16; end
    otherwise do; code = 12; precision = c~length; length = c~length; end
  end
  sqlType = code
  if type == "DATETIME" then do; sqlType = 9; sub = 3; end
  typeName = type~lower
  if c~identity then typeName = typeName "identity"
  def = .nil; if c~default \== "" then def = "(" || c~default || ")"
  nullable = 0; isNullable = "NO"
  if c~nullable then do; nullable = 1; isNullable = "YES"; end
  return .array~of(database, "dbo", table, c~name, code, typeName, precision, length, scale, radix, nullable, .nil, def, sqlType, sub, octets, n, isNullable, .nil)

/* The databases of the house; with a name, that one and where it lies. */
::method helpdb class
  use arg house, name
  labels = .array~of(self~sysname("name"), self~label("db_size", "NVARCHAR", 13), self~sysname("owner"), self~label("dbid", "SMALLINT"), self~label("created", "NVARCHAR", 11), self~label("status", "NVARCHAR", 600), self~label("compatibility_level", "TINYINT"))
  rows = .array~new
  n = 0
  one = .nil
  do d over house~names
    n += 1
    if name \== .nil then if d~caselessCompare(name) \= 0 then iterate
    one = d
    rows~append(.array~of(d, self~size(house~folder(d), "MB")~right(13), "sa", n, .nil, "Status=ONLINE", 150))
  end
  answers = .array~of(.TSqlAnswer~table(labels, rows))
  if name \== .nil then do
    labels = .array~of(self~label("name", "NCHAR", 128), self~label("fileid", "SMALLINT"), self~label("filename", "NCHAR", 260), self~label("filegroup", "NVARCHAR", 128), self~label("size", "NVARCHAR", 18), self~label("maxsize", "NVARCHAR", 18), self~label("growth", "NVARCHAR", 18), self~label("usage", "VARCHAR", 9))
    folder = house~folder(one)
    files = .array~of(.array~of(one~left(128), 1, folder~left(260), "PRIMARY", self~size(folder, "KB"), "Unlimited", "0 KB", "data only"))
    answers~append(.TSqlAnswer~table(labels, files))
  end
  return answers

::method size class private
  use arg folder, unit
  call SysFileTree folder || "/*", "F.", "FS"
  bytes = 0
  do i = 1 to F.0
    parse var F.i . . size .
    bytes += size
  end
  if unit == "KB" then return trunc((bytes + 1023) / 1024) "KB"
  return format(bytes / 1048576, , 2) "MB"
