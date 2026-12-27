/* As400Database.cls - files are the database: a physical file is a table of its library's schema.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The database is the estate's own: NoSQLServer with its Db2 personality (ChatGPT's packages), used as it is.
 * One library, one schema, one database root.  The same rows are seen by SQL and by a program's CHAIN and READ. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "NoSQLServerDB2Personality.cls"
::requires "AsmMachines.cls"
::options digits 40

::class As400LibraryDatabase public inherit As400Module
::attribute root get
::attribute schema get
::method init
  expose root schema db2 server
  use strict arg root, schema, server
  db2 = .nil
::method db2                               /* opened when it is first used */
  expose root schema db2 server
  if db2 == .nil then do
    if \SysIsFileDirectory(root) then call makeFolder root
    if \SysIsFileDirectory(root"/tables") then call makeFolder root"/tables"
    if \SysIsFile(root"/database.yaml") then do
      s = .stream~new(root"/database.yaml"); s~open("write replace")
      s~lineOut("name:" schema); s~lineOut("formatVersion: 1"); s~lineOut("tables: []"); s~close
    end
    db2 = .NoSQLServerDB2Personality~new(.FileDatabaseEngine~new(root), "QSYS", schema, server)
  end
  return db2
::method run                               /* a statement; SQL that is refused is SQL9010 with the database's own words */
  use strict arg sql
  r = self~db2~execute(sql)
  if r~status \== .Error~SUCCESS then call as400Escape "SQL9010", r~error":" r~message
  return r
::method commit                            /* several statements, all or none */
  use strict arg statements
  if statements~items = 0 then return
  t = self~db2~transaction
  do s over statements
    r = t~execute(s)
    if r~status \== .Error~SUCCESS & r~message \== "QUEUED" then do; t~rollback; call as400Escape "SQL9010", r~error":" r~message; end
  end
  r = t~commit
  if r~status \== "COMMITTED" then call as400Escape "SQL9010", "The changes were taken back:" r~error r~message
::routine makeFolder
  use strict arg p
  if SysMkDir(p) \= 0 & \SysIsFileDirectory(p) then call as400Escape "ALC0002", "The folder" p "cannot be made."

/* *FILE: what all have */
::class As400File public subclass As400Object
::constant TYPE "*FILE"
::attribute dds                            /* .Array of lines, as they were given or as they follow from the table */
::method init
  use strict arg name, text = ""
  self~init:super(name, text); self~dds = .array~new
::method state
  d = self~state:super; d["DDS"] = self~dds~makeString("L", "0A"x)
  return d
::method restore
  use strict arg d
  self~dds = d["DDS"]~makeArray("0A"x); self~restore:super(d)

::class As400DisplayFile public subclass As400File
::method init
  use strict arg name, text = "", dds = (.array~new)
  self~init:super(name, text); self~attribute = "DSPF"; self~dds = dds
  if dds~items > 0 then ignore = .DdsDisplay~new(name, dds)      /* the emulator's reader refuses what its programs cannot use */

/* Source members.  A record on the machine has number, date and data; here a member is its lines. */
::class As400SourceFile public subclass As400File
::method init
  expose members
  use strict arg name, text = ""
  self~init:super(name, text); self~attribute = "PF-SRC"; members = .directory~new
::method member                            /* .Array of lines, or .nil */
  expose members
  use strict arg name
  return members[name~upper]
::method members
  expose members
  return members~allIndexes~sort
::method put
  expose members
  use strict arg name, lines
  members[as400Name(name)] = lines; self~touched
::method state
  expose members
  d = self~state:super; do m over members~allIndexes; d["M."m] = members[m]~makeString("L", "0A"x); end
  return d
::method restore
  expose members
  use strict arg d
  do k over d~allIndexes; if k~left(2) == "M." then members[k~substr(3)] = d[k]~makeArray("0A"x); end
  self~restore:super(d)

::class As400PhysicalFile public subclass As400File
::attribute definition get                 /* DdsFile of the emulator's package: format, fields, keys, record length */
::attribute flat get                       /* made with a record length: one field that has the name of the file */
/* the ways a file begins */
::method fromDds class
  use strict arg name, lines, text = ""
  f = self~new(name, text); f~define(lines); f~flat = .false
  return f
::method fromLength class                  /* CRTPF RCDLEN */
  use strict arg name, length, text = ""
  f = self~new(name, text); f~define(.array~of(ddsLine("R", name, "", "", ""), ddsLine(" ", name, length, "A", ""))); f~flat = .true
  return f
::method fromTable class                   /* CREATE TABLE: the columns -> fields */
  use strict arg name, columns, keys, text = ""
  lines = .array~new
  if keys~items > 0 then lines~append("     A" || copies(" ", 38) || "UNIQUE")
  lines~append(ddsLine("R", name, "", "", ""))
  do c over columns; lines~append(ddsLine(" ", c["NAME"], c["DIGITS"], c["TYPE"], c["DECIMALS"])); end
  do k over keys; lines~append(ddsLine("K", k, "", "", "")); end
  f = self~new(name, text); f~define(lines); f~flat = .false
  return f
::method init
  expose definition flat
  use strict arg name, text = ""
  self~init:super(name, text); self~attribute = "PF"; definition = .nil; flat = .false
::method "flat="
  expose flat
  use strict arg flat
::method define
  expose definition
  use strict arg lines
  self~dds = lines
  if lines~items > 0 then definition = .DdsFile~new(self~name, lines)
::method describe
  expose definition flat
  out = self~describe:super
  keys = ""; do k over definition~keys; keys = keys k~name; end; if keys == "" then keys = " none: records stand as they came"
  out~append("Record . . . :" definition~format"," definition~length "bytes," definition~fields~items "fields")
  out~append("Key  . . . . :"keys copies("(unique)", definition~unique))
  return out
::method state
  expose flat
  d = self~state:super; d["FLAT"] = flat
  return d
::method restore
  expose flat
  use strict arg d
  self~restore:super(d); self~define(self~dds); flat = d["FLAT"]
/* ---- the table ---- */
::method createTable
  expose definition
  sql = ""
  do f over definition~fields
    if f~type == "A" then t = "VARCHAR("f~digits")"
    else t = "DECIMAL("max(f~digits, 1)","f~decimals")"
    sql = sql"," f~name t "NOT NULL"
  end
  if definition~unique then do
    k = ""; do f over definition~keys; k = k","f~name; end
    sql = sql", PRIMARY KEY("k~substr(2)")"
  end
  self~library~database~run("CREATE TABLE" self~name "("sql~substr(3)")")
::method destroyed
  if self~library~database \== .nil then self~library~database~run("DROP TABLE" self~name)
::method rows                              /* .Array of .Array: the values of the fields, record after record */
  expose definition
  out = .array~new
  do r over self~library~database~run("SELECT * FROM" self~name)~rows
    v = .array~new; do f over definition~fields; v~append(self~clean(f, r[f~name])); end
    out~append(v)
  end
  return out
::method clean private                     /* .nil of a table that SQL made is the field's first value, as a program sees it */
  use strict arg f, v
  if v == .nil then do; if f~type == "A" then return ""; return 0; end
  return v
::method insertion private
  expose definition
  use strict arg values
  t = ""; i = 0
  do f over definition~fields
    i += 1
    if f~type == "A" then t = t"," as400Quoted(values[i]~strip("T")); else t = t"," values[i]~trunc(f~decimals)
  end
  return "INSERT INTO" self~name "VALUES ("t~substr(3)")"
::method statements                        /* what makes the table hold these records; "" when it does already */
  use strict arg old, new
  out = .array~new; same = 0
  do i = 1 to min(old~items, new~items); if self~insertion(old[i]) \== self~insertion(new[i]) then leave; same = i; end
  if same = old~items then do i = same + 1 to new~items; out~append(self~insertion(new[i])); end      /* only new ones, at the end */
  else do; out~append("DELETE FROM" self~name); do r over new; out~append(self~insertion(r)); end; end
  return out
::method add
  use strict arg records
  s = .array~new; do r over records; s~append(self~insertion(r)); end
  self~library~database~commit(s); self~touched
::method clear
  self~library~database~run("DELETE FROM" self~name); self~touched
/* ---- a record as the bytes a program sees, in hexadecimal: EBCDIC, zoned, packed, binary ---- */
::method encode
  expose definition
  use strict arg values
  t = ""; i = 0
  do f over definition~fields; i += 1; t = t || self~toBytes(f, values[i]); end
  return t~c2x
::method decode                            /* what is no text or number is refused: a table cannot hold it */
  expose definition
  use strict arg hex
  d = hex~x2c; out = .array~new
  do f over definition~fields; out~append(self~fromBytes(f, d~substr(f~from, f~bytes))); end
  return out
::method toBytes private
  use strict arg f, v
  if f~type == "A" then do
    if v~length > f~digits then call as400Escape "CPF5035", "'"v~left(20)"' has" v~length "characters, and" f~name "of" self~qualified "takes" f~digits"."
    return toEbcdic(v~left(f~digits))
  end
  n = v * 10 ** f~decimals
  if n \= n~trunc then call as400Escape "CPF5035", v "has more decimals than" f~name "of" self~qualified"."
  n = n~trunc; m = n~abs
  if f~type == "B" then do
    if n >= 256 ** f~bytes % 2 | n < -(256 ** f~bytes) % 2 then call as400Escape "CPF5035", v "does not fit" f~name "of" self~qualified"."
    return d2c(n, f~bytes)
  end
  if m >= 10 ** f~digits then call as400Escape "CPF5035", v "does not fit" f~name "of" self~qualified"."
  sign = word("F D", 1 + (n < 0))
  if f~type == "P" then return x2c(m~right(f~bytes * 2 - 1, "0") || sign)
  h = ""; do c over m~right(f~digits, "0")~makeArray(""); h = h"F"c; end
  return x2c(h~overlay(sign, h~length - 1))
::method fromBytes private
  use strict arg f, d
  if f~type == "A" then do
    t = fromEbcdic(d)
    if toEbcdic(t) \== d then call as400Escape "CPF5035", "The bytes X'"d~left(20)~strip("T")~c2x"' in" f~name "of" self~qualified "are no text, and the database holds text."
    return t~strip("T")
  end
  if f~type == "B" then return c2d(d, f~bytes)
  h = d~c2x
  if f~type == "P" then do; s = h~right(1); n = h~left(h~length - 1); end
  else do; s = h~substr(h~length - 1, 1); n = ""; do k = 2 to h~length by 2; n = n || h~substr(k, 1); end; end
  if \n~datatype("W") | \s~datatype("X") | s~datatype("W") then call as400Escape "CPF5035", "The bytes X'"h"' in" f~name "of" self~qualified "are no number."
  if s == "D" | s == "B" then n = -n
  return (n / 10 ** f~decimals)~trunc(f~decimals)

::routine ddsLine public
  use strict arg kind, name, length, type, decimals
  l = "     A" || copies(" ", 10) || kind || " " || name~left(10) || " "
  if length == "" then return l~strip("T")
  if type == "A" then return l || length~right(5) || "A"
  return l || length~right(5) || type || decimals~right(2)

/* An SQL statement of a person: names as LIB/FILE or LIB.FILE or FILE, found by the library list.  The database under it
 * knows one schema at a time, so a statement stays in one library. */
::class As400SqlStatement public inherit As400Module
::attribute verb get
::attribute library                        /* As400Library, .nil when no file is named */
::attribute files get                      /* .Array of qualified names */
::attribute text get
::method init
  expose verb files text created
  use strict arg job, sql
  text = sql~strip~strip("T", ";"); verb = text~word(1)~upper; files = .array~new; self~library = .nil; created = ""
  out = ""; expects = .false; previous = ""; inFrom = .false
  do t over self~pieces(text)
    u = t~upper
    name = u~verify('ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@./') = 0
    if expects & name & wordPos(u, "SELECT TABLE INTO IF LATERAL") = 0 then do
      parse var u lib "/" file; if file == "" then parse var u lib "." file; if file == "" then do; file = lib; lib = ""; end
      if previous == "INDEX" then out = out || file                 /* the index itself: in the library of its table */
      else do
        self~belongs(job, lib, file, previous == "TABLE" & verb == "CREATE")
        out = out || word(file u, 1 + (wordPos(lib, "SYSCAT SYSIBM") > 0))
      end
      expects = .false; inFrom = previous == "FROM" | previous == "JOIN"; previous = "NAME"; iterate
    end
    out = out || t
    if t~strip == "" then iterate
    if t == "," then expects = inFrom & previous \== "("
    else if t == "(" then do; expects = .false; end
    else if name then do
      expects = wordPos(u, "FROM JOIN INTO TABLE") > 0 | u == "UPDATE" & verb == "UPDATE" | u == "INDEX" | u == "ON" & text~word(2)~upper == "INDEX" & verb == "CREATE"
      if wordPos(u, "WHERE GROUP ORDER HAVING SET VALUES ON FETCH SELECT") > 0 then inFrom = .false
    end
    if t \== "(" | \expects then previous = u
  end
  if verb == "CREATE" then text = self~columnsOf(out); else text = out
::method columns                           /* of CREATE TABLE: .Array of .Directory */
  expose columns
  return columns
::method keys
  expose keys
  return keys
::method pieces private                    /* words, quoted text, blanks and signs, nothing lost */
  use strict arg s
  letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_$#@./'
  out = .array~new; i = 1
  do while i <= s~length
    c = s~substr(i, 1)
    select
      when c == "'" | c == '"' then do
        e = i
        do forever
          e = s~pos(c, e + 1); if e = 0 then call as400Escape "SQL0010", "The quoted text that begins with" s~substr(i, 20) "has no end."
          if s~substr(e + 1, 1) \== c then leave; e += 1
        end
      end
      when letters~pos(c) > 0 then do; e = s~verify(letters, "N", i) - 1; if e < i then e = s~length; end
      when c == " " then do; e = s~verify(" ", "N", i) - 1; if e < i then e = s~length; end
      otherwise e = i
    end
    out~append(s~substr(i, e - i + 1)); i = e + 1
  end
  return out
::method belongs private
  expose files
  use strict arg job, lib, file, isNew
  if wordPos(lib, "SYSCAT SYSIBM") > 0 then do; if self~library == .nil then self~library = job~currentLibrary; return; end
  if isNew then do; if lib == "" then l = job~currentLibrary; else l = job~libraryNamed(lib); end
  else do
    f = job~locate(file, "*FILE", word(lib "*LIBL", 1))
    if \f~isA(.As400PhysicalFile) then call as400Escape "SQL7001", f~qualified "is no table; it is" f~attribute"."
    l = f~library; files~append(f)
  end
  if self~library \== .nil & self~library \== l then call as400Escape "SQL7010", "The statement uses files of" self~library~name "and of" l~name"; the database here takes one library for each statement."
  self~library = l
::method columnsOf private                 /* the types: what a program can hold.  CHAR and VARCHAR both are characters of a fixed length for a program */
  expose columns keys
  use strict arg sql
  columns = .array~new; keys = .array~new
  if sql~word(2)~upper \== "TABLE" then return sql
  parse var sql head "(" body; body = body~strip~strip("T"); body = body~left(max(0, body~length - 1))
  if body == "" then call as400Escape "SQL0104", "CREATE TABLE needs its columns in brackets."
  depth = 0; item = ""; items = .array~new
  do c over (body",")~makeArray("")
    if c == "(" then depth += 1; if c == ")" then depth -= 1
    if c == "," & depth = 0 then do; items~append(item~strip); item = ""; end; else item = item || c
  end
  do item over items
    u = item~upper
    if u~word(1) == "CONSTRAINT" then u = u~subWord(3)
    if u~word(1) == "PRIMARY" then do; parse var u "(" k ")"; do n over k~translate(" ", ",")~makeArray(" "); if n \== "" then keys~append(n); end; iterate; end
    if wordPos(u~word(1), "UNIQUE FOREIGN CHECK") > 0 then iterate
    parse var u name type; type = type~strip; parse var type base "(" size ")" .; base = base~word(1)
    if size == "" | type~word(1) == base & type~pos("(") = 0 then size = ""
    parse var size digits "," decimals; digits = digits~strip; decimals = decimals~strip; if decimals == "" then decimals = 0
    d = .directory~new; d["NAME"] = as400Name(name, "column a program can use")
    select
      when wordPos(base, "CHAR CHARACTER VARCHAR") > 0 then do; if digits == "" then digits = 1; k = "A"; end
      when wordPos(base, "DECIMAL DEC") > 0 then do; if digits == "" then digits = 5; k = "P"; end
      when base == "NUMERIC" then do; if digits == "" then digits = 5; k = "S"; end
      when wordPos(base, "INTEGER INT") > 0 then do; digits = 9; k = "B"; end
      when base == "SMALLINT" then do; digits = 4; k = "B"; end
      otherwise call as400Escape "SQL0204", "The type" base "of" name "is not modelled: CHAR VARCHAR DECIMAL NUMERIC INTEGER SMALLINT."
    end
    d["TYPE"] = k; d["DIGITS"] = digits; d["DECIMALS"] = decimals; columns~append(d)
    if u~pos("PRIMARY KEY") > 0 then keys~append(name)
  end
  return sql                               /* the table itself is made from the file's definition, see As400Commands */
::method execute
  expose text
  l = self~library
  return l~database~run(text)
