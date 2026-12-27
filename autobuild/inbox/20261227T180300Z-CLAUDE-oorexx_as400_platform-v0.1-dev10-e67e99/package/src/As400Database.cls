/* As400Database.cls - files are the database: a physical file is a table of its library's schema.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The database is the estate's own: NoSQLServer with its Db2 personality (ChatGPT's packages), used as it is.
 * One library, one schema, one database root.  The same rows are seen by SQL and by a program's CHAIN and READ. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Dds.cls"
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
::attribute journal                        /* LIB/NAME of its journal, or "" */
::attribute levelCheck                     /* LVLCHK(*YES): a program compiled for another format does not open it */
::method init
  use strict arg name, text = ""
  self~init:super(name, text); self~dds = .array~new; self~levelCheck = .true; self~journal = ""
::method state
  d = self~state:super; d["DDS"] = self~dds~makeString("L", "0A"x); d["LVLCHK"] = self~levelCheck; if self~journal \== "" then d["JOURNAL"] = self~journal
  return d
::method restore
  use strict arg d
  self~dds = d["DDS"]~makeArray("0A"x); if d["LVLCHK"] \== .nil then self~levelCheck = d["LVLCHK"]; if d["JOURNAL"] \== .nil then self~journal = d["JOURNAL"]
  self~restore:super(d)
::method source                            /* the DDS that the emulator reads */
  return self~dds
::method levels                            /* "FORMAT=identifier" for each format, blanks between */
  return ""
/* the referee reads a source before anything else does; all that is wrong comes in one message */
::method judge class
  use strict arg kind, name, lines
  r = .As400DdsReferee~new(kind, lines)
  if \r~ok then call as400Escape "CPF7302", "File" name "not created;" r~errors~makeArray("0A"x)~items "errors in its DDS." || "0A"x || r~errors
  return r

::class As400DisplayFile public subclass As400File
::method init
  expose definition
  use strict arg name, text = "", dds = (.array~new)
  self~init:super(name, text); self~attribute = "DSPF"; self~dds = dds; definition = .nil
  if dds~items > 0 then do; ignore = self~class~judge("D", name, dds); definition = .DdsDisplay~new(name, self~source); end      /* the emulator's reader refuses what its programs cannot use */
::method source                            /* a blank form type is right in DDS, and the reader wants the A */
  out = .array~new
  do l over self~dds; if l~length > 6 & l~substr(6, 1) == " " then l = l~overlay("A", 6); out~append(l); end
  return out
::method restore
  expose definition
  use strict arg d
  self~restore:super(d); definition = .DdsDisplay~new(self~name, self~source)
::method levels
  expose definition
  t = ""; do f over definition~formats; k = ""; do x over definition~keys; k = k x~toString("L", "."); end; do x over f~keys; k = k x~toString("L", "."); end; t = t f~name"="as400LevelOf(f~name || k, f~length, f~fields); end
  return t~strip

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
::method drop                              /* a member */
  expose members
  use strict arg name
  members~remove(name~upper); self~touched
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
::method fromDds class                     /* finder: an object with fileNamed(LIB/NAME or NAME), for REF and PFILE; .nil when there is none */
  use strict arg name, lines, text = "", finder = .nil
  r = .As400File~judge("P", name, lines)
  f = self~new(name, text); f~dds = lines; f~define(self~plain(name, r, finder)); f~flat = .false
  return f
/* what the emulator reads: every field with its own length and type, references looked up, the texts left out */
::method plain class
  use strict arg name, r, finder
  out = .array~new; if r~file~keyword("UNIQUE") \== .nil then out~append("     A" || copies(" ", 38) || "UNIQUE")
  out~append(ddsLine("R", r~formats[1]~name, "", "", ""))
  do f over r~fields
    if f~refers then self~refer(name, r, f, finder)
    out~append(ddsLine(" ", f~name, f~length, f~type, f~decimals))
  end
  do k over r~keys; out~append(ddsLine("K", k~name, "", "", "")); end
  return out
::method refer class private               /* R in position 29: REFFLD(FIELD FILE) or REFFLD(FIELD *SRC), else REF(FILE) and the same name */
  use strict arg name, r, f, finder
  other = f~name; file = r~file~keyword("REF"); x = f~keyword("REFFLD")
  if x \== .nil then do; other = x~word(1)~upper; if x~words > 1 then file = x~word(2); end
  if other~pos("/") > 0 then other = other~substr(other~pos("/") + 1)                    /* FORMAT/FIELD */
  if file == .nil | file == "" | file~upper == "*SRC" then do                             /* a field before it in the same source */
    t = .nil; do y over r~fields; if y == f then leave; if y~name == other then t = y; end
    if t == .nil then call as400Escape "CPF7302", "File" name "not created: line" f~line", the field" f~name "refers to" other", and there is no REF and no such field before it."
    base = .array~of(t~length, t~type, t~decimals)
  end
  else do
    file = file~word(1)~upper; if finder == .nil then call as400Escape "CPF7302", "File" name "not created: a reference to" file "cannot be looked up here."
    g = finder~fileNamed(file); if \g~isA(.As400PhysicalFile) then call as400Escape "CPF7302", "File" name "not created:" g~qualified "in REF is no physical file."
    base = .nil; do y over g~definition~fields; if y~name == other then base = .array~of(y~digits, y~type, y~decimals); end
    if base == .nil then call as400Escape "CPF7302", "File" name "not created: line" f~line", the field" f~name "refers to" other", which" g~qualified "does not have."
  end
  n = f~length; if n == "" then n = base[1]; else if "+-"~pos(n~left(1)) > 0 then n = base[1] + n
  if n < 1 then call as400Escape "CPF7302", "File" name "not created: line" f~line", the length of" f~name "becomes" n"."
  y = f~type; if y == "" then y = base[2]; d = f~decimals; if d == "" then d = base[3]; else if "+-"~pos(d~left(1)) > 0 then d = base[3] + d
  f~length = n; f~type = y; f~decimals = d; if y == "A" then f~decimals = ""
::method fromLength class                  /* CRTPF RCDLEN */
  use strict arg name, length, text = ""
  f = self~new(name, text); f~dds = .array~of(ddsLine("R", name, "", "", ""), ddsLine(" ", name, length, "A", "")); f~define(f~dds); f~flat = .true
  return f
::method fromTable class                   /* CREATE TABLE: the columns -> fields */
  use strict arg name, columns, keys, text = ""
  lines = .array~new
  if keys~items > 0 then lines~append("     A" || copies(" ", 38) || "UNIQUE")
  lines~append(ddsLine("R", name, "", "", ""))
  do c over columns; lines~append(ddsLine(" ", c["NAME"], c["DIGITS"], c["TYPE"], c["DECIMALS"])); end
  do k over keys; lines~append(ddsLine("K", k, "", "", "")); end
  f = self~new(name, text); f~dds = lines; f~define(lines); f~flat = .false
  return f
::method init
  expose definition flat source
  use strict arg name, text = ""
  self~init:super(name, text); self~attribute = "PF"; definition = .nil; flat = .false; source = .array~new
::method "flat="
  expose flat
  use strict arg flat
::method source
  expose source
  return source
::method levels
  expose definition
  return definition~format"="as400LevelOf(definition~format, definition~length, definition~fields)
::method define                            /* the plain lines */
  expose definition source
  use strict arg lines
  source = lines
  if lines~items > 0 then definition = .DdsFile~new(self~name, lines)
::method describe
  expose definition flat
  out = self~describe:super
  keys = ""; do k over definition~keys; keys = keys k~name; end; if keys == "" then keys = " none: records stand as they came"
  out~append("Record . . . :" definition~format"," definition~length "bytes," definition~fields~items "fields")
  out~append("Key  . . . . :"keys copies("(unique)", definition~unique))
  return out
::method state
  expose flat source
  d = self~state:super; d["FLAT"] = flat; d["PLAIN"] = source~makeString("L", "0A"x)
  return d
::method restore
  expose flat
  use strict arg d
  self~restore:super(d); flat = d["FLAT"]
  if d["PLAIN"] == .nil then self~define(self~dds); else self~define(d["PLAIN"]~makeArray("0A"x))      /* 0.1-dev1 kept only the DDS */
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
::method dependents                        /* logical files over it */
  out = .array~new; if self~library == .nil then return out; if self~library~library == .nil then return out      /* QTEMP */
  do l over self~library~library~objects("*LIB"); do f over l~objects("*FILE"); if f~isA(.As400LogicalFile) then if f~baseName == self~qualified then out~append(f); end; end
  return out
::method alone                             /* or a refusal: it cannot go, or get another name */
  use strict arg what
  d = self~dependents; if d~items > 0 then call as400Escape "ALC0010", self~qualified "cannot be" what": the logical file" d[1]~qualified "is over it" || copies(", and" d~items - 1 "more", d~items > 1)"."
::method destroyed
  self~alone("deleted")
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
  if v == .nil then do; if f~type == "A" then return ""; v = 0; end
  if f~type \== "A" then if v~datatype("N") then return v~trunc(f~decimals)     /* 1 and 1.00 are the same number: with the decimals of the field, whoever wrote it */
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
/* ---- a program's changes ---- */
::method physical                          /* where the rows are; a logical file answers another */
  return self
::method entries                           /* .Array of .Array(values as the program sees them, values of the table, place in the table) */
  out = .array~new; n = 0
  do r over self~rows; n += 1; out~append(.array~of(r, r, n)); end
  return out
/* entries: what the program got; changes: place in it -> "D" or the new values; added: new records -> the statements.
 * Between then and now another job can have been here.  So each record is looked for as it was; when it is not there any
 * more, nothing is changed and the program's job is told. */
::method apply
  use strict arg entries, changes, added
  if changes~items = 0 then return self~difference(.array~new, added, .true)
  now = self~rows; texts = .array~new; do r over now; texts~append(self~insertion(r)); end
  new = now~section(1)
  do i over changes~allIndexes
    was = self~insertion(entries[i][2]); at = entries[i][3]
    if texts[at] \== was then do; at = texts~index(was); if at == .nil then call as400Escape "ALC0011", "Record" entries[i][3] "of" self~qualified "was changed or deleted by another job while the program ran; nothing is written."; end
    texts[at] = .nil; if changes[i]~isA(.String) then new[at] = "D"; else new[at] = changes[i]
  end
  out = .array~new; do r over new; if \r~isA(.String) then out~append(r); end; out~appendAll(added)
  return self~difference(now, out, .false)
::method difference                        /* what makes the table hold these records */
  use strict arg old, new, onlyNew
  out = .array~new
  if \onlyNew then do; out~append("DELETE FROM" self~name); end
  do r over new; out~append(self~insertion(r)); end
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

/* A logical file: another way to the records of a physical file - other keys, fewer fields, some of the records.  It has no
 * records of its own: what is written through it is written into the physical file. */
::class As400LogicalFile public subclass As400PhysicalFile
::attribute baseName get                   /* LIB/NAME of the physical file */
::method fromDds class
  use strict arg name, lines, text = "", finder = .nil
  r = .As400File~judge("L", name, lines)
  if finder == .nil then call as400Escape "CPF7302", "File" name "not created: PFILE cannot be looked up here."
  g = finder~fileNamed(r~formats[1]~keyword("PFILE")~upper)
  if \g~isA(.As400PhysicalFile) | g~isA(.As400LogicalFile) then call as400Escape "CPF7302", "File" name "not created:" g~qualified "in PFILE is no physical file."
  if g~library~library == .nil then call as400Escape "CPF7302", "File" name "not created: a logical file over a file in QTEMP is not modelled."
  out = .array~of(ddsLine("R", r~formats[1]~name, "", "", "")); names = .array~new
  if r~fields~items = 0 then do x over g~definition~fields; names~append(x~name); out~append(ddsLine(" ", x~name, x~digits, x~type, x~decimals)); end
  do f over r~fields
    x = .nil; do y over g~definition~fields; if y~name == f~name then x = y; end
    if x == .nil then call as400Escape "CPF7302", "File" name "not created: line" f~line"," g~qualified "has no field" f~name"."
    if f~length \== "" then if f~length \= x~digits | f~type \== x~type | f~decimals~string~strip("L", "0") \== x~decimals~string~strip("L", "0") & x~type \== "A" then call as400Escape "CPF7302", "File" name "not created: line" f~line", another length or type for" f~name "than in" g~qualified "is not modelled."
    names~append(f~name); out~append(ddsLine(" ", x~name, x~digits, x~type, x~decimals))
  end
  do k over r~keys; if \names~hasItem(k~name) then call as400Escape "CPF7302", "File" name "not created: line" k~line", the key" k~name "is no field of this format."; out~append(ddsLine("K", k~name, "", "", "")); end
  l = self~new(name, text); l~dds = lines; l~define(out); l~flat = .false; l~over(g~qualified, r~selects); l~checkSelection(g)
  return l
::method init
  expose baseName selects
  use strict arg name, text = ""
  self~init:super(name, text); self~attribute = "LF"; baseName = ""; selects = .array~new
::method over
  expose baseName selects
  use strict arg baseName, selects
::method physical
  expose baseName
  parse var baseName l "/" n; l = self~library~library~find(l, "*LIB"); f = .nil; if l \== .nil then f = l~find(n, "*FILE")
  if f == .nil then call as400Escape "CPF9801", "The physical file" baseName "of" self~qualified "is not there."
  return f
::method createTable
  return
::method destroyed
  return
::method alone
  use strict arg what
::method state
  expose baseName
  d = self~state:super; d["BASE"] = baseName
  return d
::method restore
  expose baseName selects
  use strict arg d
  self~restore:super(d); baseName = d["BASE"]; selects = .As400DdsReferee~new("L", self~dds)~selects
::method describe
  expose baseName selects
  out = self~describe:super
  out~append("Over . . . . :" baseName || copies(", with select and omit", selects~items > 0))
  return out
/* ---- select and omit: the first group that is met decides; when none is, the opposite of the last one, or what ALL says ---- */
::method checkSelection                    /* its fields are those of the physical file */
  expose selects
  use strict arg g
  names = .directory~new; do x over g~definition~fields; names[x~name] = x; end
  do s over selects
    if s~name == "" then iterate
    if names[s~name] == .nil then call as400Escape "CPF7302", "File" self~name "not created: line" s~line"," g~qualified "has no field" s~name"."
    ignore = self~meets(s, names, .nil)
  end
::method taken private                     /* values of the table, by name */
  expose selects
  use strict arg row, fields
  if selects~items = 0 then return .true
  i = 1
  do while i <= selects~items
    s = selects[i]
    if s~keyword("ALL") \== .nil then return s~kind == "S"
    met = .true; last = s~kind
    do forever; if met then met = self~meets(selects[i], fields, row); i += 1; if i > selects~items then leave; if selects[i]~kind \== "AND" then leave; end
    if met then return s~kind == "S"
  end
  return last == "O"
::method meets private                     /* one comparison.  Without a row: only whether it can be made */
  use strict arg s, fields, row
  x = fields[s~name]; text = x~type == "A"; k = s~keywords[1]; w = self~operands(k[2])
  if row \== .nil then v = row[s~name]
  if k[1] == "VALUES" | k[1] == "RANGE" then do; from = 1; op = "" ; end; else do; from = 2; op = w[1]~upper; end
  if k[1] == "RANGE" & w~items \= 2 | wordPos(k[1], "COMP CMP") > 0 & (w~items \= 2 | wordPos(op, "EQ NE LT NL GT NG LE GE") = 0) | w~items = 0 then call as400Escape "CPF7302", "Line" s~line":" k[1]"("k[2]") is not understood: COMP(EQ value), RANGE(low high), VALUES(value ..)."
  list = .array~new
  do i = from to w~items
    y = w[i]
    if y~left(1) == "'" then do; if \text then call as400Escape "CPF7302", "Line" s~line":" s~name "is a number, and" y "is in quotes."; y = y~substr(2, y~length - 2)~changeStr("''", "'"); end
    else if y~datatype("N") then do; if text then call as400Escape "CPF7302", "Line" s~line":" s~name "is characters, and" y "is not in quotes."; end
    else if fields[y~upper] \== .nil & from = 2 then do; if (fields[y~upper]~type == "A") \= text then call as400Escape "CPF7302", "Line" s~line":" s~name "and" y~upper "are not both characters or both numbers."; if row \== .nil then y = row[y~upper]; end
    else call as400Escape "CPF7302", "Line" s~line": '"y"' in" k[1] "is no value and no field."
    if text then y = toEbcdic(y~left(x~digits)); list~append(y)
  end
  if row == .nil then return .false
  if text then v = toEbcdic(v~left(x~digits))
  if k[1] == "VALUES" then do; do y over list; if text then do; if v == y then return .true; end; else if v = y then return .true; end; return .false; end
  if text then c = (v >> list[1]) - (v << list[1]); else c = (v > list[1]) - (v < list[1])
  if k[1] == "RANGE" then do; if c < 0 then return .false; if text then return v <<= list[2]; return v <= list[2]; end
  select case op
    when "EQ" then return c = 0
    when "NE" then return c \= 0
    when "LT" then return c < 0
    when "NL", "GE" then return c >= 0
    when "GT" then return c > 0
    otherwise return c <= 0
  end
::method operands private                  /* at blanks outside of quotes */
  use strict arg t
  out = .array~new; x = ""; quote = .false
  do c over (t" ")~makeArray(""); if c == "'" then quote = \quote; if c == " " & \quote then do; if x \== "" then out~append(x); x = ""; end; else x = x || c; end
  return out
/* ---- the records ---- */
::method entries
  p = self~physical; fields = .directory~new; do x over p~definition~fields; fields[x~name] = x; end
  out = .array~new; n = 0
  do r over p~rows
    n += 1; row = .directory~new; i = 0; do x over p~definition~fields; i += 1; row[x~name] = r[i]; end
    if \self~taken(row, fields) then iterate
    v = .array~new; do x over self~definition~fields; v~append(row[x~name]); end
    out~append(.array~of(v, r, n))
  end
  return out
::method rows
  out = .array~new; do e over self~entries; out~append(e[1]); end
  return out
::method widened private                   /* the values of this format laid over those of the physical file */
  use strict arg p, base, values
  out = base~section(1); i = 0
  do x over self~definition~fields; i += 1; k = 0; do y over p~definition~fields; k += 1; if y~name == x~name then out[k] = values[i]; end; end
  return out
::method apply
  use strict arg entries, changes, added
  p = self~physical; blank = .array~new; do x over p~definition~fields; if x~type == "A" then blank~append(""); else blank~append(0); end
  c = .array~new; do i over changes~allIndexes; if changes[i]~isA(.String) then c[i] = "D"; else c[i] = self~widened(p, entries[i][2], changes[i]); end
  a = .array~new; do v over added; a~append(self~widened(p, blank, v)); end
  return p~apply(entries, c, a)
::method add
  use strict arg records
  p = self~physical; s = self~apply(.array~new, .array~new, records); p~library~database~commit(s); p~touched
::method clear
  call as400Escape "CPF3203", self~qualified "is a logical file; its records are cleared in" self~baseName"."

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
    if f~isA(.As400LogicalFile) then call as400Escape "SQL7001", f~qualified "is a logical file; SQL over logical files is not modelled. Its records are in" f~baseName"."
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
