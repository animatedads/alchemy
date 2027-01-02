/* As400Database.cls - files are the database: a physical file is a table of its library's schema.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The database is the estate's own: NoSQLServer with its Db2 personality (ChatGPT's packages), used as it is.
 * One library, one schema, one database root.  The same rows are seen by SQL and by a program's CHAIN and READ. */
::requires "As400Core.cls"
::requires "As400Characters.cls"
::requires "As400Objects.cls"
::requires "As400Dds.cls"
::requires "NoSQLServerDB2Personality.cls"
::requires "As400Text.cls"
::requires "As400Columns.cls"
::requires "As400Query.cls"
::requires "AsmMachines.cls"
::options digits 40

/* What the database refuses, under the number that Db2 for i has for it (SQL messages and codes); the words are the database's own.
 * SQL9010 is ours: a refusal that has no number here yet. */
::routine as400SqlRefused public
  use strict arg r
  kind = r~error~string; m = r~message~string; u = m~upper; id = "SQL9010"
  select
    when u~pos("COLUMN/VALUE COUNT MISMATCH") > 0 then id = "SQL0117"
    when kind == "CONSTRAINT" & u~abbrev("INVALID ") then id = "SQL0408"
    when kind == "TYPEERROR" then id = "SQL0408"
    when kind == "NOTFOUND" & u~pos("TABLE NOT FOUND") > 0 then id = "SQL0204"
    when kind == "ALREADYEXISTS" & u~pos("TABLE") > 0 then id = "SQL0601"
    when u~pos("UNKNOWN") + u~pos("AMBIGUOUS") > 0 & u~pos("COLUMN") > 0 then id = "SQL0206"
    when u~pos("VALUE TOO LONG FOR COLUMN") > 0 then id = "SQL0404"       /* nosqlserver from v0.94-dev15 measures a text itself */
    when u~pos("VALUE OUT OF RANGE FOR COLUMN") > 0 then id = "SQL0406"   /* nosqlserver from v0.94-dev17 knows DECIMAL(p,s) */
    when u~pos("DUPLICATE") + u~pos("UNIQUE") + u~pos("PRIMARY KEY") > 0 then id = "SQL0803"
    when kind == "CONSTRAINT" & u~pos("NOT NULL") > 0 then id = "SQL0407"
    otherwise nop
  end
  p = m~pos("SQL0"); if p > 0 then if m~substr(p + 3, 4)~datatype("W") & m~substr(p + 7, 1) == ":" then call as400Escape m~substr(p, 7), m~substr(p + 8)~strip~strip("T", ".")"."       /* said by a function of ours */
  if id == "SQL9010" then call as400Escape id, kind":" m; call as400Escape id, m
::class As400LibraryDatabase public inherit As400Module
::attribute root get
::attribute schema get
::attribute keeper                         /* .nil, or (system, library): the objects of the library are written to the disk before a table is made, so that a loss of power leaves no table without its file */
::method has                               /* is the table on the disk? */
  expose root
  use strict arg name
  return SysIsFile(root"/tables/"name"/table.yaml")
::attribute changes get                    /* counts whatever may have changed a record: who keeps records looks here */
::method init
  expose root schema db2 server changes each other
  use strict arg root, schema, server
  changes = 0; each = .directory~new; other = 0; self~keeper = .nil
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
    db2 = .As400Db2~new(.FileDatabaseEngine~new(root), "QSYS", schema, server)
  end
  return db2
::method counts private                    /* which table a statement changes; one that is not understood may have changed all of them */
  expose changes each other
  use strict arg sql
  changes += 1; parse upper value sql~space with verb w2 w3 .; n = ""
  select; when verb == "INSERT" & w2 == "INTO" | verb == "DELETE" & w2 == "FROM" then n = w3; when verb == "UPDATE" then n = w2; otherwise nop; end
  if n~pos("(") > 0 then n = n~left(n~pos("(") - 1); n = n~substr(max(n~lastPos("."), n~lastPos("/")) + 1); if n == "" | n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@") > 0 then do; other += 1; return; end
  if each[n] == .nil then each[n] = 1; else each[n] += 1
::method changesOf                         /* the same number as before: nobody changed a record of this table */
  expose each other
  use strict arg name
  n = each[name~upper]; if n == .nil then n = 0; return other"."n
::method run                               /* a statement; SQL that is refused is SQL9010 with the database's own words */
  use strict arg sql, user = .nil           /* user: who USER and CURRENT USER are in this statement */
  if sql~word(1)~upper \== "SELECT" then self~counts(sql)
  if sql~word(1)~upper == "CREATE" then do; k = self~keeper; if k \== .nil then k[1]~keep(k[2]); end
  if user \== .nil then self~db2~currentUser = user
  r = self~db2~execute(sql)
  if r~status \== .Error~SUCCESS then call as400SqlRefused r
  return r
::method commit                            /* several statements, all or none */
  use strict arg statements
  if statements~items = 0 then return; do s over statements; self~counts(s); end
  t = self~db2~transaction
  do s over statements
    r = t~execute(s)
    if r~status \== .Error~SUCCESS & r~message \== "QUEUED" then do; t~rollback; call as400SqlRefused r; end
  end
  r = t~commit
  if r~status \== "COMMITTED" then call as400Escape "SQL9010", "The changes were taken back:" r~error r~message
::routine makeFolder
  use strict arg p
  if SysMkDir(p) \= 0 & \SysIsFileDirectory(p) then call as400Escape "ALC0002", "The folder" p "cannot be made."

/* The Db2 personality takes ~space over the whole statement, quoted values too: 'A  B' was stored as 'A B', a tab as a blank.
 * Here only what stands outside the quotes is tidied.  This class can go when the package does it itself. */
::class As400Db2 subclass NoSQLServerDB2Personality
::method normalize private
  use strict arg sql
  sql = sql~string~strip; if sql~right(1) == ";" then sql = sql~left(sql~length - 1)~strip
  if sql~space == sql then return sql
  out = .MutableBuffer~new; rest = sql
  do while rest \== ""
    single = rest~pos("'"); double = rest~pos('"'); at = single; if at = 0 | (double > 0 & double < at) then at = double
    if at = 0 then do; out~append(tidy(rest)); leave; end
    close = rest~pos(rest~subChar(at), at + 1); if close = 0 then close = rest~length
    out~append(tidy(rest~left(at - 1)), rest~substr(at, close - at + 1)); rest = rest~substr(close + 1)
  end
  return out~string
/* FETCH FIRST, OFFSET and OPTIMIZE FOR end a statement.  The package finds them in a quoted value, too; so it gets only what stands behind the last quote */
::method translateDb2RowLimit private
  use strict arg sql
  q = max(sql~lastPos("'"), sql~lastPos('"')); if q = 0 then return self~translateDb2RowLimit:super(sql)
  r = self~translateDb2RowLimit:super("Q"sql~substr(q + 1)); if r == .nil then return r; return sql~left(q) || r~substr(2)
::method stripDb2AdvisoryClauses private
  use strict arg sql
  q = max(sql~lastPos("'"), sql~lastPos('"')); if q = 0 then return self~stripDb2AdvisoryClauses:super(sql)
  return sql~left(q) || self~stripDb2AdvisoryClauses:super("Q"sql~substr(q + 1))~substr(2)
::routine tidy                             /* one blank between words; a blank at an edge stays one blank */
  use strict arg s
  s = ("x"s"x")~space; return s~substr(2, s~length - 2)

/* *FILE: what all have */
::class As400File public subclass As400Object
::constant TYPE "*FILE"
::attribute dds                            /* .Array of lines, as they were given or as they follow from the table */
::attribute journal                        /* LIB/NAME of its journal, or "" */
::attribute levelCheck                     /* LVLCHK(*YES): a program compiled for another format does not open it */
::method init
  use strict arg name, text = ""
  self~init:super(name, text); self~dds = .array~new; self~levelCheck = .true; self~journal = ""
::method isView                            /* a logical file: it has no records of its own */
  return .false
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
  expose members notes
  use strict arg name, text = ""
  self~init:super(name, text); self~attribute = "PF-SRC"; members = .directory~new; notes = .directory~new
::method about                             /* .Array of its type (RPGLE, CLP ..; "" when nobody said it), its text, and when it was changed */
  expose notes
  use strict arg name
  n = notes[name~upper]; if n == .nil then return .array~of("", "", ""); return n
::method note
  expose notes
  use strict arg name, type, text
  a = self~about(name); notes[name~upper] = .array~of(type~upper, text~translate(" ", xrange("00"x, "1F"x)), a[3]); self~touched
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
  members~remove(name~upper); self~remember(name~upper); self~touched
::method remember private                  /* what is said about it goes with it */
  expose notes
  notes~remove(arg(1))
::method put                               /* what is not said about it stays as it was */
  expose members notes
  use strict arg name, lines, type = "", text = ""
  n = as400Name(name); a = self~about(n); if type == "" then type = a[1]; if text == "" then text = a[2]
  members[n] = lines; notes[n] = .array~of(type~upper, text~translate(" ", xrange("00"x, "1F"x)), date("U") time("N")); self~touched
::method state
  expose members notes
  d = self~state:super; do m over members~allIndexes; d["M."m] = members[m]~makeString("L", "0A"x); end; do m over notes~allIndexes; d["N."m] = notes[m]~makeString("L", "0A"x); end
  return d
::method restore
  expose members notes
  use strict arg d
  do k over d~allIndexes; if k~left(2) == "N." then do; parse value d[k] with t "0A"x x "0A"x c; notes[k~substr(3)] = .array~of(t, x, c); end; if k~left(2) == "M." then members[k~substr(3)] = d[k]~makeArray("0A"x); end
  self~restore:super(d)

::class As400PhysicalFile public subclass As400File
::attribute definition get                 /* DdsFile of the emulator's package: format, fields, keys, record length */
::attribute textColumns                    /* a line for each: "COLUMN HANDLE INDEXTYPE UPDATEFREQ" (As400Text.cls) */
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
  out = .array~new; do w over .array~of("UNIQUE", "LIFO"); if r~file~keyword(w) \== .nil then out~append("     A" || copies(" ", 38) || w); end
  out~append(ddsLine("R", r~formats[1]~name, "", "", "")); x = r~formats[1]~keyword("FORMAT")
  if x \== .nil then do                                                        /* the fields of another file */
    if finder == .nil then call as400Escape "CPF7302", "File" name "not created: FORMAT cannot be looked up here."
    g = finder~fileNamed(x~upper); if \g~isA(.As400PhysicalFile) then call as400Escape "CPF7302", "File" name "not created:" g~qualified "in FORMAT is no database file."
    if g~definition~format \== r~formats[1]~name then call as400Escape "CPF7302", "File" name "not created: line" r~formats[1]~line", the format of" g~qualified "is" g~definition~format", and with FORMAT the name is the same."
    if g~isView then if g~isJoin then call as400Escape "CPF7302", "File" name "not created: FORMAT does not take the join logical file" g~qualified"."
    if g~isView then do f over g~definition~fields; out~append(ddsLine(" ", f~name, f~digits, f~type, f~decimals)); end
    else do; g = .As400DdsReferee~new("P", g~full); do f over g~fields; out~appendAll(ddsOf(f)); end; end
  end
  do f over r~fields
    if f~refers then self~refer(name, r, f, finder)
    l = ddsLine(" ", f~name, f~length, f~type, f~decimals); x = f~keyword("DFT"); w = ""; if x \== .nil then w = "DFT(" || x || ")"; if f~keyword("ALWNULL") \== .nil then w = (w "ALWNULL")~strip; if f~keyword("VARLEN") \== .nil then w = (w "VARLEN")~strip; out~appendAll(ddsLines(l, w))
  end
  do k over r~formats[1]~keys; x = ""; do w over k~keywords; x = x w[1]; end; out~appendAll(ddsLines(ddsLine("K", k~name, "", "", ""), x~strip)); end
  return out
::method refer class               /* R in position 29: REFFLD(FIELD FILE) or REFFLD(FIELD *SRC), else REF(FILE) and the same name */
  use strict arg name, r, f, finder
  other = f~name; file = r~file~keyword("REF"); x = f~keyword("REFFLD")
  if x \== .nil then do; other = x~word(1)~upper; if x~words > 1 then file = x~word(2); end
  if other~pos("/") > 0 then other = other~substr(other~pos("/") + 1)                    /* FORMAT/FIELD */
  if file == .nil | file == "" | file~upper == "*SRC" then do                             /* a field before it in the same source */
    t = .nil; do y over r~fields; if y == f then leave; if y~name == other then t = y; end
    if t == .nil then call as400Escape "CPF7302", "File" name "not created: line" f~line", the field" f~name "refers to" other", and there is no REF and no such field before it."
    base = .array~of(t~length, t~type, t~decimals); f~origin = .array~of(.nil, t)
  end
  else do
    file = file~word(1)~upper; if finder == .nil then call as400Escape "CPF7302", "File" name "not created: a reference to" file "cannot be looked up here."
    g = finder~fileNamed(file); if \g~isA(.As400PhysicalFile) then call as400Escape "CPF7302", "File" name "not created:" g~qualified "in REF is no physical file."
    base = .nil; do y over g~definition~fields; if y~name == other then do; base = .array~of(y~digits, y~type, y~decimals); if g~moments~hasIndex(other) then base = .array~of(y~digits, g~moments[other], ""); end; end; f~origin = .array~of(g, other)
    if base == .nil then call as400Escape "CPF7302", "File" name "not created: line" f~line", the field" f~name "refers to" other", which" g~qualified "does not have."
  end
  n = f~length; if n == "" then n = base[1]; else if "+-"~pos(n~left(1)) > 0 then n = base[1] + n
  if n < 1 then call as400Escape "CPF7302", "File" name "not created: line" f~line", the length of" f~name "becomes" n"."
  y = f~type; if y == "" then y = base[2]; d = f~decimals; if d == "" then d = base[3]; else if "+-"~pos(d~left(1)) > 0 then d = base[3] + d
  f~length = n; f~type = y; f~decimals = d; if "ALTZ"~pos(y) > 0 then f~decimals = ""
::method fromLength class                  /* CRTPF RCDLEN */
  use strict arg name, length, text = ""
  f = self~new(name, text); f~dds = .array~of(ddsLine("R", name, "", "", ""), ddsLine(" ", name, length, "A", "")); f~define(f~dds); f~flat = .true
  return f
::method fromTable class                   /* CREATE TABLE: the columns -> fields */
  use strict arg name, columns, keys, text = ""
  lines = .array~new
  if keys~items > 0 then lines~append("     A" || copies(" ", 38) || "UNIQUE")
  lines~append(ddsLine("R", name, "", "", ""))
  do c over columns; l = ddsLine(" ", c["NAME"], c["DIGITS"], c["TYPE"], c["DECIMALS"]); w = ""; if c["VARLEN"] == .true then w = "VARLEN"; if c["ALWNULL"] == .true & \keys~hasItem(c["NAME"]) then w = (w "ALWNULL")~strip; if c["DEFAULT"] \== .nil then w = ("DFT("c["DEFAULT"]")" w)~strip; lines~appendAll(ddsLines(l, w)); end      /* VARCHAR is a field with VARLEN, as in DDS */
  do k over keys; lines~append(ddsLine("K", k, "", "", "")); end
  f = self~new(name, text); f~dds = lines; f~define(lines); f~flat = .false
  return f
::method init
  expose definition flat full odd rule
  use strict arg name, text = ""
  self~init:super(name, text); self~attribute = "PF"; definition = .nil; flat = .false; full = .array~new; odd = ""; rule = .nil; self~textColumns = ""
::method "flat="
  expose flat
  use strict arg flat
/* What the emulator reads.  Its programs know keys by value that go up or down, and equal ones as they came.  Another key is not handed to them:
 * a program that wants to read by it is refused there, and does not get another order than it asked for. */
::method source
  expose full odd
  out = .array~new; before = .true; strange = self~strange(odd)
  do l over full
    if l~substr(17, 1) == "R" then before = .false; if l~substr(17, 1) == "K" then do; if strange == "" then out~append(l~strip("T")); iterate; end
    if before then do; if strange == "" & l~substr(45) == "UNIQUE" then out~append(l); iterate; end
    if l~substr(17, 12) = "" then iterate                                     /* a keyword that goes on */
    out~append(plainDds(l))
  end
  return out
::method odd                               /* the keywords of its key that a program here cannot have, or "" */
  expose odd
  return self~strange(odd)
::method strange private                   /* without what they do have: down, and numbers by their value */
  t = ""; do w over arg(1)~makeArray(" "); if w \== "" & wordPos(w, "DESCEND SIGNED") = 0 then t = t w; end; return t~strip
::method full                              /* the DDS with everything looked up: one format, lengths and types, DFT, the keys with their keywords */
  expose full
  return full
::method levels
  expose definition
  return definition~format"="as400LevelOf(definition~format, definition~length, definition~fields)
::method moments                           /* name -> L, T or Z, of the fields that are a date, a time or a timestamp (v0.1-dev96).  A program sees 10, 8 or 26 characters */
  expose full dates
  if \var("DATES") then do; dates = .directory~new; do l over full; if l~substr(17, 1) == " " & l~substr(19, 10) \= "" & "LTZ"~pos(l~substr(35, 1)) > 0 then dates[l~substr(19, 10)~strip~upper] = l~substr(35, 1); end; end
  return dates
::method define                            /* the plain lines */
  expose definition full odd rule nulls vary dates
  use strict arg lines
  drop nulls vary dates; full = lines; odd = ""; rule = .nil; if lines~items = 0 then return
  plain = .array~new; before = .true
  do l over lines
    if l~substr(17, 1) == "R" then before = .false
    if before then do; if l~substr(45) == "UNIQUE" then plain~append(l); else odd = odd l~substr(45)~strip; iterate; end
    if l~substr(17, 12) = "" then iterate
    if l~substr(17, 1) == "K" then odd = odd l~substr(45)~strip
    plain~append(plainDds(l))
  end
  odd = odd~space(1); definition = .DdsFile~new(self~name, plain); i = 0; do f over definition~fields; i += 1; f~level = i; end; if odd \== "" | self~withDefaults then ignore = self~rule
::method withDefaults private
  expose full
  do l over full; if l~substr(45, 4) == "DFT(" then return .true; end
  return .false
/* What DDS says beyond fields and key names, read when it is needed: KEYS, .Array of .Array(field, keywords, name); LIFO; DEFAULTS, the first
 * values of a record.  What does not go together with the type of a field is said here */
::method rule
  expose rule full definition
  if rule \== .nil then return rule
  r = .As400DdsReferee~new("P", full); if \r~ok then call as400Escape "CPF7302", "File" self~name "not created:" r~errors
  d = .directory~new; d["LIFO"] = r~file~keyword("LIFO") \== .nil; d["KEYS"] = .array~new; d["DEFAULTS"] = .array~new
  if r~formats~items > 0 then do k over r~formats[1]~keys; do f over definition~fields; if f~name == k~name then d["KEYS"]~append(.array~of(f, self~sequence(k, f), f~name)); end; end
  i = 0
  do f over definition~fields
    i += 1; v = 0~trunc(f~decimals); if f~type == "A" then v = ""; if self~moments~hasIndex(f~name) then v = word("0001-01-01 00:00:00 0001-01-01-00.00.00.000000", "LTZ"~pos(self~moments[f~name])); x = .nil; if i <= r~fields~items then x = r~fields[i]~keyword("DFT"); if x \== .nil then v = self~defaultOf(f, x); d["DEFAULTS"]~append(v)
  end
  rule = d; return d
::method defaultOf private                 /* DFT */
  use strict arg f, x
  bad = "File" self~name "not created: DFT(" || x || ") of" f~name; t = .nil
  if x~upper == "*CURRENT" & self~moments~hasIndex(f~name) then return "*CURRENT"      /* the moment when the record is written (v0.1-dev97) */
  if x~upper == "*NULL" then do; if \self~takesNull(f~name) then call as400Escape "CPF7302", bad" needs ALWNULL."; return as400Null(f); end
  if x~left(1) == "'" & x~right(1) == "'" & x~length > 1 then t = x~substr(2, x~length - 2)~changeStr("''", "'")
  else if x~left(2)~upper == "X'" & x~right(1) == "'" then do
    h = x~substr(3, x~length - 3); if \h~datatype("X") | h~length \= 2 * f~digits then call as400Escape "CPF7302", bad "needs" 2 * f~digits "hexadecimal digits."
    if f~type == "A" then return self~fromBytes(f, h~x2c)
  end
  if f~type == "A" then do; if t == .nil then call as400Escape "CPF7302", bad": characters stand in quotes."; if t~length > f~digits then call as400Escape "CPF7302", bad "is longer than the field."; return t; end
  if \x~datatype("N") then call as400Escape "CPF7302", bad": a number stands without quotes."
  signal on syntax name refused; ignore = self~toBytes(f, x); return x~trunc(f~decimals)
refused: call as400Escape "CPF7302", bad "does not fit the field."
::method sqlDefaults                       /* name -> the value of DFT, of those fields that have it */
  d = .directory~new; if \self~withDefaults then return d; n = self~having("DFT"); v = self~defaults; i = 0; do f over self~definition~fields; i += 1; if n~hasIndex(f~name~upper) then d[f~name] = v[i]; end; return d
::method defaults                          /* a record of the first values */
  d = self~rule["DEFAULTS"]~section(1); if self~moments~items = 0 then return d; i = 0
  do f over self~definition~fields; i += 1; if d[i] \== "*CURRENT" then iterate; k = self~moments[f~name]; if k == .nil then iterate; select case k; when "L" then d[i] = date("I"); when "T" then d[i] = time(); otherwise d[i] = date("I")"-"time()~translate(".", ":")"."time("L")~substr(10); end; end; return d
/* ---- the order of records: a key as bytes, so that the bytes go up as the keys do ---- */
::method sequence private                  /* the keywords of a key field, or a refusal */
  use strict arg k, f
  t = ""; do w over k~keywords; t = t w[1]; end; t = t~strip
  if f~type == "A" & (wordPos("ABSVAL", t) > 0 | wordPos("SIGNED", t) > 0) then call as400Escape "CPF7302", "File" self~name "not created:" f~name "is characters, and" t "is for numbers."
  if "PB"~pos(f~type) > 0 & (wordPos("DIGIT", t) > 0 | wordPos("ZONE", t) > 0) then call as400Escape "CPF7302", "File" self~name "not created:" f~name "is type" f~type", and" t "is for characters and zoned numbers."
  return t
::method keyBytes private
  use strict arg f, words, v
  select
    when wordPos("DIGIT", words) > 0 then b = self~toBytes(f, v)~bitAnd("0F"x, "0F"x)
    when wordPos("ZONE", words) > 0 then b = self~toBytes(f, v)~bitAnd("F0"x, "F0"x)
    when f~type == "A" | wordPos("UNSIGNED", words) > 0 then b = self~toBytes(f, v)
    otherwise do; n = (v * 10 ** f~decimals)~trunc; if wordPos("ABSVAL", words) > 0 then n = n~abs; b = (n + 10 ** 35)~right(36); end
  end
  if wordPos("DESCEND", words) > 0 then b = b~bitXor(copies("FF"x, b~length)); return b
::method inOrder                           /* the records as the key has them; without a key as they came */
  r = self~rows; d = self~rule; if d["KEYS"]~items = 0 then return r
  list = .array~new; n = 0
  do v over r
    n += 1; b = ""; do k over d["KEYS"]; b = b || self~keyBytes(k[1], k[2], v[k[1]~level]); end; m = n; if d["LIFO"] then m = 999999999 - n; list~append(b || m~right(9, "0") || n~right(9, "0"))
  end
  list~sortWith(.As400ByteOrder~new); out = .array~new; do x over list; out~append(r[x~right(9)]); end
  return out
/* ---- UNIQUE of the logical files over it, and of a key with keywords ---- */
::method tooLong                           /* the first text among these records that is longer than its field, or "" */
  expose definition
  use strict arg rows
  n = 0; do f over definition~fields; n += 1; k = self~moments[f~name]
    if f~type == "B" then do; most = word("32767 2147483647 9223372036854775807", 1 + (f~digits > 4) + (f~digits > 9)); do r over rows; v = r[n]; if v == .nil then iterate; if v~datatype("W") then if v <= most then if v >= -most - 1 then iterate; if as400IsNull(v) then iterate; t = as400Assigned(v, word("S I J", 1 + (f~digits > 4) + (f~digits > 9)), f~name, .true); if t \== "" then return t; end; end
    if k \== .nil then do r over rows; v = r[n]; if v == .nil then iterate; if as400IsNull(v) then iterate; t = as400Assigned(v, k, f~name, .true); if t \== "" then return t; end
    if f~type \== "A" then iterate
    do r over rows; v = r[n]; if v == .nil then iterate; if v~string~strip("T")~length > f~digits then return "The value for column" f~name "is too long:" v~string~strip("T")~length "characters, and the column has" f~digits"."; end
  end
  return ""
::method guarded                           /* does somebody else than the table look for double keys? */
  expose definition odd
  if definition~unique & odd \== "" then return .true
  do d over self~dependents; if d~isUnique then return .true; end
  return .false
::method double                            /* what would be double with these records, or "" */
  expose definition odd
  use strict arg records
  if definition~unique & odd \== "" then do
    seen = .set~new; do v over records; b = ""; t = ""; do k over self~rule["KEYS"]; b = b || self~keyBytes(k[1], k[2], v[k[1]~level]); t = t v[k[1]~level]; end; if seen~hasIndex(b) then return self~qualified":"t; seen~put(b); end
  end
  do d over self~dependents; if d~isUnique then do; t = d~doubleWith(self, records); if t \== "" then return d~qualified":"t; end; end
  return ""
::method mustBeSingle private
  use strict arg records
  t = self~double(records); if t \== "" then call as400Escape "CPF5009", "Duplicate record key in" t"."
::method describe
  expose definition flat odd rule
  out = self~describe:super
  keys = ""; do k over definition~keys; keys = keys k~name; end; if odd \== "" then do; keys = ""; do k over self~rule["KEYS"]; keys = keys k[3]; if k[2] \== "" then keys = keys"("k[2]")"; end; if rule["LIFO"] then keys = keys", equal ones last in first out"; end; if keys == "" then keys = " none: records stand as they came"
  out~append("Record . . . :" definition~format"," definition~length "bytes," definition~fields~items "fields")
  out~append("Key  . . . . :"keys copies("(unique)", definition~unique))
  return out
::method state
  expose flat full
  d = self~state:super; d["FLAT"] = flat; d["PLAIN"] = full~makeString("L", "0A"x); if self~textColumns \== "" then d["TEXTCOLS"] = self~textColumns
  return d
::method restore
  expose flat
  use strict arg d
  self~restore:super(d); flat = d["FLAT"]; if d["TEXTCOLS"] \== .nil then self~textColumns = d["TEXTCOLS"]
  if d["PLAIN"] == .nil then self~define(self~dds); else self~define(d["PLAIN"]~makeArray("0A"x))      /* 0.1-dev1 kept only the DDS */
/* ---- the table ---- */
::method takesNull                         /* may this field have no value?  ALWNULL in DDS, or a column of SQL without NOT NULL */
  expose nulls
  use strict arg name
  if \var("NULLS") then nulls = self~having("ALWNULL")
  return nulls~hasIndex(name~upper)
::method having private                    /* the fields with a keyword */
  use strict arg word
  out = .set~new; at = ""; do l over self~full
    if l~substr(17, 12) \= "" then at = ""; if l~substr(17, 1) == " " & l~substr(19, 10) \= "" then at = l~substr(19, 10)~strip~upper
    if at \== "" & l~substr(45)~upper~translate("  ", "()")~wordPos(word) > 0 then out~put(at)
  end
  return out
::method createTable
  expose definition
  use strict arg adopt = .false            /* a file of the system itself: when its table is there already, with its records, that is the one */
  if adopt then if self~library~database~has(self~name) then return
  sql = ""
  do f over definition~fields
    /* since v0.1-dev60 an A field is CHAR(n) in the database (nosqlserver from v0.94-dev15): n characters, filled with blanks,
       as on a real machine.  A field with VARLEN is VARCHAR(n).  A file made before stays as it was made. */
    if f~type == "A" then do; if self~varying(f~name) then t = "VARCHAR("f~digits")"; else t = "CHAR("f~digits")"; end
    else t = "DECIMAL("max(f~digits, 1)","f~decimals")"
    if f~type == "B" & f~decimals = 0 then t = "DECIMAL("word("5 10 19", 1 + (f~digits > 4) + (f~digits > 9))",0)"      /* an INTEGER goes to 2147483647, a SMALLINT to 32767; as400Assigned looks after the limits (v0.1-dev96) */
    sql = sql"," f~name t || copies(" NOT NULL", \self~takesNull(f~name))
  end
  if definition~unique then do
    k = ""; do f over definition~keys; k = k","f~name; end
    sql = sql", PRIMARY KEY("k~substr(2)")"
  end
  self~library~database~run("CREATE TABLE" self~name "("sql~substr(3)")")
::method dependents                        /* logical files over it */
  out = .array~new; if self~library == .nil then return out; if self~library~library == .nil then return out      /* QTEMP */
  do l over self~library~library~objects("*LIB"); do f over l~objects("*FILE"); if f~isView then if f~isOver(self~qualified) then out~append(f); end; end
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
::method varying                           /* has this field VARLEN in its DDS?  Then it is VARCHAR in the database, else CHAR */
  expose vary
  use strict arg name
  if \var("VARY") then vary = self~having("VARLEN")
  return vary~hasIndex(name~upper)
::method clean private                     /* no value: a program sees the first value of its type, and it is still known that there is none */
  use strict arg f, v
  if v == .nil then return as400Null(f)
  if f~type \== "A" then if v~datatype("N") then return v~trunc(f~decimals)     /* 1 and 1.00 are the same number: with the decimals of the field, whoever wrote it */
  if f~type == "A" then if \self~varying(f~name) then return v~strip("T")      /* the blanks that fill a CHAR are the database's; a program gets its field filled by its own length */
  return v
::method insertion private
  expose definition
  use strict arg values
  t = ""; i = 0
  do f over definition~fields
    i += 1
    if as400IsNull(values[i]) then t = t", NULL"
    else if f~type == "A" then t = t"," as400Quoted(values[i]~strip("T")); else t = t"," values[i]~trunc(f~decimals)
  end
  return "INSERT INTO" self~name "VALUES ("t~substr(3)")"
/* ---- a program's changes ---- */
::method physical                          /* where the rows are; a logical file answers another */
  return self
::method physicals                         /* all of them */
  return .array~of(self)
::method entries                           /* .Array of .Array(values as the program sees them, values of the table, place in the table) */
  out = .array~new; n = 0
  do r over self~rows; n += 1; out~append(.array~of(r, r, n)); end
  return out
/* entries: what the program got; changes: place in it -> "D" or the new values; added: new records -> the statements.
 * Between then and now another job can have been here.  So each record is looked for as it was; when it is not there any
 * more, nothing is changed and the program's job is told. */
::method apply
  use strict arg entries, changes, added
  if changes~items = 0 then do; if self~guarded then do; all = self~rows; all~appendAll(added); self~mustBeSingle(all); end; return self~difference(.array~new, added, .true); end
  now = self~rows; texts = .array~new; do r over now; texts~append(self~insertion(r)); end
  new = now~section(1)
  do i over changes~allIndexes
    was = self~insertion(entries[i][2]); at = entries[i][3]
    if texts[at] \== was then do; at = texts~index(was); if at == .nil then call as400Escape "ALC0011", "Record" entries[i][3] "of" self~qualified "was changed or deleted by another job while the program ran; nothing is written."; end
    texts[at] = .nil; if changes[i]~isA(.String) then new[at] = "D"; else new[at] = changes[i]
  end
  out = .array~new; do r over new; if \r~isA(.String) then out~append(r); end; out~appendAll(added); if self~guarded then self~mustBeSingle(out)
  return self~difference(now, out, .false)
::method dated private                     /* what a program writes into a date, a time or a timestamp is one, and gets its one form */
  expose definition
  use strict arg records
  m = self~moments; if m~items = 0 then return; i = 0
  do f over definition~fields; i += 1; k = m[f~name]; if k == .nil then iterate
    do r over records; v = r[i]; if v == .nil then iterate; if as400IsNull(v) then iterate; r[i] = as400Assigned(v, k, f~name); end; end
::method difference                        /* what makes the table hold these records */
  use strict arg old, new, onlyNew
  out = .array~new; self~dated(new)
  if \onlyNew then do; out~append("DELETE FROM" self~name); end
  do r over new; out~append(self~insertion(r)); end
  return out
::method add
  use strict arg records
  if self~guarded then do; all = self~rows; all~appendAll(records); self~mustBeSingle(all); end
  self~dated(records); s = .array~new; do r over records; s~append(self~insertion(r)); end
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
  use strict arg hex, before = .nil, values = .nil           /* before: the record as the program got it, and its values.  A field that it did not touch keeps its value, whatever that is */
  d = hex~x2c; out = .array~new; b = ""; if before \== .nil then b = before~strip("L", "-")~x2c; i = 0
  do f over definition~fields; i += 1; x = d~substr(f~from, f~bytes); if b \== "" then if b~substr(f~from, f~bytes) == x then do; out~append(values[i]); iterate; end; out~append(self~fromBytes(f, x)); end
  return out
::method isUnicode private                 /* CCSID(1208) */
  use strict arg name
  do l over self~dds; if l~substr(19, 10)~strip~upper == name~upper & l~upper~pos("CCSID(1208)") > 0 then return .true; end; return .false
::method toBytes private
  use strict arg f, v
  if f~type == "A" then do
    b = as400CharBytes(v, f~digits); if b == .nil then call as400Escape "CPF5035", "'"as400Left(v, 20)"' has" as400To037(v)~length "characters, and" f~name "of" self~qualified "takes" f~digits"."
    return b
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
    t = as400CharText(d)
    if t == .nil then call as400Escape "CPF5035", "The bytes X'"d~left(20)~strip("T")~c2x"' in" f~name "of" self~qualified "are no text, and the database holds text."
    if t~length > f~digits then if self~isUnicode(f~name) then call as400Escape "CPF5035", "'"as400Left(t, 20)"' has" t~length "bytes in UTF-8, and" f~name "of" self~qualified "takes" f~digits"."
    return t
  end
  if f~type == "B" then return c2d(d, f~bytes)
  h = d~c2x
  if f~type == "P" then do; s = h~right(1); n = h~left(h~length - 1); end
  else do; s = h~substr(h~length - 1, 1); n = ""; do k = 2 to h~length by 2; n = n || h~substr(k, 1); end; end
  if \n~datatype("W") | \s~datatype("X") | s~datatype("W") then call as400Escape "CPF5035", "The bytes X'"h"' in" f~name "of" self~qualified "are no number."
  if s == "D" | s == "B" then n = -n
  return (n / 10 ** f~decimals)~trunc(f~decimals)

/* ---- no value (NULL) in a record: it counts as the first value of its field wherever a program or a key looks at it, and SQL gets NULL.
 * A program that leaves the field as it is keeps the NULL; one that writes to it gives it a value.  Since v0.1-dev85 ---- */
::class As400NoValue public subclass String
::routine as400Null public
  use strict arg f
  if f~type == "A" then return .As400NoValue~new(""); return .As400NoValue~new(0~trunc(f~decimals))
::routine as400IsNull public
  use strict arg v
  return v~isA(.As400NoValue)
/* bytes as they are: one string stands before another when its first different byte is smaller */
::class As400ByteOrder public subclass Comparator
::method compare
  use strict arg a, b
  if a == b then return 0; if a << b then return -1; return 1

::routine plainDds                         /* a line without its keywords; a date, a time and a timestamp are characters for the emulator */
  use strict arg l
  if l~length > 34 & l~substr(17, 1) == " " then do; k = "LTZ"~pos(l~substr(35, 1)); if k > 0 then l = l~overlay(word("10 8 26", k)~right(5)"A  ", 30); end; return l~left(44)~strip("T")
::routine ddsLine public
  use strict arg kind, name, length, type, decimals
  l = "     A" || copies(" ", 10) || kind || " " || name~left(10) || " "
  if "LTZ"~pos(type) > 0 & type \== "" then return l || copies(" ", 5) || type      /* a date, a time, a timestamp: the length stays blank */
  if length == "" then return l~strip("T")
  if type == "A" then return l || length~right(5) || "A"
  return l || length~right(5) || type || decimals~right(2)
/* the same with its keywords, on as many lines as they need: - at the end of a line keeps the blanks before the rest */
::routine ddsLines public
  use strict arg line, words
  out = .array~new; line = line~left(44)
  do while words~length > 36; out~append(line || words~left(35)"-"); words = words~substr(36); line = "     A"~left(44); end
  out~append((line || words)~strip("T")); return out
/* an entry of the referee as DDS again */
::routine ddsOf public
  use strict arg e, skip = ""
  t = ""; do k over e~keywords; if wordPos(k[1], skip) > 0 then iterate; t = t k[1]; if k[2] \== "" then t = t"("k[2]")"; end; t = t~strip
  kind = e~kind; if wordPos(kind, "FIELD AND FILE") > 0 then kind = " "
  l = "     A" || copies(" ", 10) || kind || " " || e~name~left(10) || word("_ R", 1 + e~refers)~translate(" ", "_") || e~length~right(5) || e~type~left(1) || e~decimals~right(2) || e~usage~left(1)
  return ddsLines(l, t)

/* CREATE VIEW: a query with a name.  It has no records; a SELECT that reads it asks the query first.  Since v0.1-dev89 */
::class As400SqlView public subclass As400File
::attribute sql                            /* with every file as LIB/NAME */
::attribute names                          /* .Array of the names of its columns */
::attribute baseNames
::method init
  use strict arg name, text = ""
  self~init:super(name, text); self~attribute = "LF"; self~sql = ""; self~names = .array~new; self~baseNames = .array~new
::method isView
  return .true
::method isOver
  use strict arg qualified
  return self~baseNames~hasItem(qualified)
::method isJoin
  return .true
::method isUnique
  return .false
::method physicals
  return .array~new
::method dependents
  out = .array~new; if self~library == .nil then return out; if self~library~library == .nil then return out
  do l over self~library~library~objects("*LIB"); do f over l~objects("*FILE"); if f~isView then if f~isOver(self~qualified) then out~append(f); end; end; return out
::method alone
  use strict arg what
  d = self~dependents; if d~items > 0 then call as400Escape "ALC0010", self~qualified "cannot be" what": the view" d[1]~qualified "is over it."
::method destroyed
  self~alone("deleted")
::method levels
  return ""
::method state
  d = self~state:super; d["SQL"] = self~sql; d["COLS"] = self~names~makeString("L", " "); d["BASE"] = self~baseNames~makeString("L", " "); return d
::method restore
  use strict arg d
  self~restore:super(d); self~sql = d["SQL"]; self~names = d["COLS"]~makeArray(" "); self~baseNames = d["BASE"]~makeArray(" ")
::method describe
  out = self~describe:super; out~append("SQL view . . :" self~names~makeString("L", ", ")); out~append("Over . . . . :" self~baseNames~makeString("L", " ")); out~append("Query  . . . :" self~sql); return out

/* An SQL statement of a person: names as LIB/FILE or LIB.FILE or FILE, found by the library list.  The database under it
 * knows one schema at a time, so a statement stays in one library. */
::class As400SqlStatement public inherit As400Module
::attribute verb get
::attribute library                        /* As400Library, .nil when no file is named */
::attribute files get                      /* .Array of qualified names */
::attribute text get
::method init
  expose verb files text created texts user
  use strict arg job, sql
  user = job~userName
  text = as400SqlScalarNames(as400Folded(sql~strip~strip("T", ";"))); verb = text~word(1)~upper; if wordPos(verb, "SELECT UPDATE DELETE INSERT WITH") > 0 then text = as400SqlNotIn(text); .As400SqlFunctions~install; .As400SqlScalars~install; files = .array~new; self~library = .nil; created = ""
  out = ""; expects = .false; previous = ""; inFrom = .false; levels = .array~new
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
    else if t == "(" then do; expects = .false; levels~append(inFrom); inFrom = .false; end
    else if t == ")" then do; if levels~items > 0 then do; inFrom = levels~lastItem; levels~delete(levels~last); end; end
    else if name then do
      expects = wordPos(u, "FROM JOIN INTO TABLE") > 0 | u == "UPDATE" & verb == "UPDATE" | u == "INDEX" | u == "ON" & text~word(2)~upper == "INDEX" & verb == "CREATE"
      if wordPos(u, "WHERE GROUP ORDER HAVING SET VALUES ON FETCH SELECT") > 0 then inFrom = .false
    end
    if t \== "(" | \expects then previous = u
  end
  if verb == "CREATE" then text = self~columnsOf(out); else text = out
  if verb \== "CREATE" then do; if text~pos("DIGITS") + text~pos("LENGTH") + text~pos("HEX") + text~pos("ZQ9_CAST") > 0 then text = as400SqlScalarTypes(text, self~known); if text~pos("/") > 0 then text = as400WholeDivision(text, self~known); end
  texts = .nil; if verb \== "CREATE" then if .As400TextServices~concerns(text) then do; texts = job~system~textServices; self~withHandles(texts~handlesOf(files)); end
/* Does every text fit its column?  "" yes; a text: no, and that is why; .nil: the statement computes a text, so only the result can tell.
 * Blanks at the end do not count (SQL0404). */
::method fits
  expose verb text
  use strict arg file
  fields = .directory~new; order = .array~new; do f over file~definition~fields; fields[f~name] = f; order~append(f~name); end
  t = .array~new; do x over self~pieces(text); if x~strip \== "" then t~append(x); end
  if verb == "INSERT" then do
    i = 4; names = order
    if t[i] == "(" then do; names = .array~new; i += 1; do while i <= t~items & t[i] \== ")"; if t[i] \== "," then names~append(t[i]~upper~substr(t[i]~lastPos(".") + 1)); i += 1; end; i += 1; end
    if t[i] == .nil then return .nil; if t[i]~upper \== "VALUES" then return .nil; i += 1; unknown = .false
    do while i <= t~items
      if t[i] \== "(" then return .nil; i += 1; depth = 0; n = 1; value = .array~new
      do while i <= t~items
        x = t[i]; i += 1
        if x == "(" then depth += 1; if x == ")" then do; if depth = 0 then leave; depth -= 1; end
        if x == "," & depth = 0 then do; r = self~fitsOne(fields[names[n]], value); if r == .nil then unknown = .true; else if r \== "" then return r; n += 1; value = .array~new; iterate; end
        value~append(x)
      end
      r = self~fitsOne(fields[names[n]], value); if r == .nil then unknown = .true; else if r \== "" then return r
      if i <= t~items then do; if t[i] \== "," then return .nil; i += 1; end
    end
    if unknown then return .nil; return ""
  end
  if verb \== "UPDATE" then return ""
  i = 0; do k = 1 to t~items; if t[k]~upper == "SET" then do; i = k + 1; leave; end; end; if i = 0 then return .nil; unknown = .false
  do while i <= t~items
    name = t[i]~upper; name = name~substr(name~lastPos(".") + 1); if t[i + 1] \== "=" then return .nil; i += 2; depth = 0; value = .array~new
    do while i <= t~items
      x = t[i]; if depth = 0 & (x == "," | x~upper == "WHERE") then leave
      if x == "(" then depth += 1; if x == ")" then depth -= 1; value~append(x); i += 1
    end
    r = self~fitsOne(fields[name], value); if r == .nil then unknown = .true; else if r \== "" then return r
    if i > t~items then leave; if t[i]~upper == "WHERE" then leave; i += 1
  end
  if unknown then return .nil; return ""
::method fitsOne private
  use strict arg field, value
  if field == .nil then return ""          /* no such column: the database says so */
  if field~type \== "A" then return ""     /* a number: the database checks it */
  if value~items \= 1 then return .nil; v = value[1]; if v~upper == "NULL" | v~upper == "DEFAULT" then return ""
  if v~left(1) \== "'" then return .nil
  v = v~substr(2, v~length - 2)~changeStr("''", "'")~strip("T")
  if v~length > field~digits then return "The value for column" field~name "is too long:" v~length "characters, and the column has" field~digits"."
  return ""
::method known                             /* the columns of its files, typed */
  expose files
  out = .array~new; do f over files; do x over f~definition~fields; c = .As400SqlColumn~forField(x, f); c~table = f~name; out~append(c); end; end; return out
::method withHandles private               /* a handle as the first argument of a text function stands for its text column */
  expose text
  use strict arg handles
  out = ""; state = 0
  do t over self~pieces(text)
    u = t~upper; if u~strip \== "" then do
      if state = 2 then do; n = u~substr(u~lastPos(".") + 1); if handles[n] \== .nil then t = t~left(u~lastPos("."))handles[n]; state = 0; end
      else if state = 1 & t == "(" then state = 2
      else do; if u~left(6) == "DB2TX." then u = u~substr(7); state = .As400TextServices~FUNCTIONS~wordPos(u) > 0; end
    end
    out = out || t
  end
  text = out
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
    if f~isView then call as400Escape "SQL7001", f~qualified "is a logical file; SQL over logical files is not modelled. Its records are in" f~baseNames~toString("L", " ")"."
    l = f~library; files~append(f)
  end
  if self~library \== .nil & self~library \== l then call as400Escape "SQL7010", "The statement uses files of" self~library~name "and of" l~name"; the database here takes one library for each statement."
  self~library = l
::method columnsOf private                 /* the types: what a program can hold.  CHAR and VARCHAR both are characters of a fixed length for a program */
  expose columns keys
  use strict arg sql
  columns = .array~new; keys = .array~new
  if sql~word(2)~upper \== "TABLE" then return sql
  r = as400ColumnsOf(sql); columns = r[1]; keys = r[2]; return sql          /* the table itself is made from the file's definition, see As400Commands */
::routine as400ColumnsOf public            /* CREATE TABLE T (...) -> .Array(the columns, the names of the key) */
  use strict arg sql
  columns = .array~new; keys = .array~new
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
      when wordPos(base, "CHAR CHARACTER VARCHAR") > 0 then do; if digits == "" then digits = 1; k = "A"; d["VARLEN"] = base == "VARCHAR"; end
      when wordPos(base, "DECIMAL DEC") > 0 then do; if digits == "" then digits = 5; k = "P"; end
      when base == "NUMERIC" then do; if digits == "" then digits = 5; k = "S"; end
      when wordPos(base, "INTEGER INT") > 0 then do; digits = 9; k = "B"; end
      when base == "SMALLINT" then do; digits = 4; k = "B"; end
      when wordPos(base, "DATE TIME TIMESTAMP") > 0 then do; k = word("L T Z", wordPos(base, "DATE TIME TIMESTAMP")); digits = word("10 8 26", "LTZ"~pos(k)); decimals = 0; end      /* since v0.1-dev96 */
      otherwise call as400Escape "SQL0204", "The type" base "of" name "is not modelled: CHAR VARCHAR DECIMAL NUMERIC INTEGER SMALLINT DATE TIME TIMESTAMP."
    end
    d["ALWNULL"] = u~pos("NOT NULL") = 0 & u~pos("PRIMARY KEY") = 0; d["TYPE"] = k; d["DIGITS"] = digits; d["DECIMALS"] = decimals; columns~append(d)
    if u~pos("PRIMARY KEY") > 0 then keys~append(name)
    m = as400SqlMasked(item); q = as400SqlWordAt(m, "DEFAULT")
    if q > 0 then do                       /* since v0.1-dev89; before, it was passed over without a word */
      v = item~substr(q + 7)~strip; now = v~upper~translate(" ", "_")~word(1) v~upper~translate(" ", "_")~word(2); if "LTZ"~pos(k) > 0 & wordPos(now~word(2)~strip("T", ","), "DATE TIME TIMESTAMP") > 0 & now~word(1) == "CURRENT" then do; if now~word(2) \== word("DATE TIME TIMESTAMP", "LTZ"~pos(k)) then call as400Escape "SQL0574", "DEFAULT" now "does not fit column" name"."; d["DEFAULT"] = "*CURRENT"; iterate; end; if v~left(1) == "'" then do; e = 2; do while e <= v~length; if v~subChar(e) == "'" then do; if v~substr(e + 1, 1) \== "'" then leave; e += 1; end; e += 1; end; v = v~left(e); end; else v = v~word(1)
      if v == "" | wordPos(v~upper, "NOT PRIMARY CONSTRAINT CHECK REFERENCES UNIQUE") > 0 then do; if \d["ALWNULL"] & "LTZ"~pos(k) > 0 then call as400Escape "SQL0084", "DEFAULT without a value for" name", a date or a time, is not modelled."; if \d["ALWNULL"] then d["DEFAULT"] = word("0 ' '", 1 + (k == "A")) || copies(" '", k == "A"); end
      else if v~upper \== "NULL" then do; if v~left(1) \== "'" & \v~datatype("N") then call as400Escape "SQL0084", "DEFAULT" v "of" name "is not modelled: a number, a text in quotes or NULL."; if "LTZ"~pos(k) > 0 & v~left(1) == "'" then v = as400Quoted(as400Assigned(v~substr(2, v~length - 2), k, name)); if (v~left(1) == "'") \== ("ALTZ"~pos(k) > 0) then call as400Escape "SQL0574", "DEFAULT" v "does not fit column" name"."; d["DEFAULT"] = v; end
    end
  end
  return .array~of(columns, keys)
::method query                            /* a SELECT as the database takes it -> its columns with their keys, or .nil: as before */
  expose text verb files shaped
  shaped = .nil; if verb \== "SELECT" then return .nil
  q = .As400Query~new(text, files); shaped = q~text; return q~columns
::method execute
  expose text texts files user shaped
  l = self~library; if texts \== .nil then texts~during(files)
  t = text; if var("shaped") then if shaped \== .nil then t = shaped; return l~database~run(as400InLists(as400WhereFunctions(as400CaseAtoms(as400InnerQueries(self~notTheLibrary(t, l~name))))), user)
::method notTheLibrary private             /* FROM ITEM SHOP ... SHOP.ID in library SHOP: the database takes SHOP. for the library (v0.1-dev87) */
  expose files
  use strict arg text, lib
  if text~upper~pos(lib".") = 0 then return text; names = .set~new; do f over files; names~put(f~name); end; if names~hasIndex(lib) then return text
  p = self~pieces(text); alias = .false; last = ""; do i = 1 to p~items; u = p[i]~upper; if u~strip == "" then iterate; if u == lib & names~hasIndex(last) then do; alias = .true; p[i] = "ZQ9LIB"; end; if u \== "AS" then last = u~substr(max(u~lastPos("."), u~lastPos("/")) + 1); end
  if \alias then return text; do i = 1 to p~items; if p[i]~upper~abbrev(lib".") then p[i] = "ZQ9LIB"p[i]~substr(lib~length + 1); end; return p~toString("L", "")
::routine as400InLists public              /* X IN ('A', 'B') -> (X = 'A' OR X = 'B'): the database has only the form with a SELECT */
  use strict arg text
  if text~upper~pos("IN") = 0 then return text; pieces = .array~new; rest = text; letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_$#@./"
  do while rest \== ""
    c = rest~subChar(1)
    select; when c == "'" | c == '"' then do; e = rest~pos(c, 2); if e = 0 then e = rest~length; end; when letters~pos(c) > 0 then do; e = rest~verify(letters) - 1; if e < 1 then e = rest~length; end; otherwise e = 1; end
    pieces~append(rest~left(e)); rest = rest~substr(e + 1)
  end
  i = 1
  do while i <= pieces~items
    if pieces[i]~upper \== "IN" then do; i += 1; iterate; end
    k = i + 1; do while k <= pieces~items; if pieces[k] \== " " then leave; k += 1; end; if k > pieces~items then leave; if pieces[k] \== "(" then do; i += 1; iterate; end
    m = k + 1; do while m <= pieces~items; if pieces[m] \== " " then leave; m += 1; end; if m <= pieces~items then if pieces[m]~upper == "SELECT" then do                     /* NOT X IN (SELECT is X NOT IN (SELECT.  The database reads "NOT X" as the name and finds every record: a DELETE took all of them */
      n = i - 1; do while n > 1 & pieces[n] == " "; n -= 1; end; negated = .false; if n > 0 then if pieces[n]~upper == "NOT" then do; negated = .true; own = n; n -= 1; do while n > 1 & pieces[n] == " "; n -= 1; end; end
      b = n - 1; do while b > 1 & pieces[b] == " "; b -= 1; end; if b > 0 then if pieces[b]~upper == "NOT" then do; pieces[b] = ""; if negated then pieces[own] = ""; else pieces[i] = "NOT IN"; end
      i += 1; iterate
    end
    v = .array~new; item = ""; good = .false; do m = k + 1 to pieces~items; if pieces[m] == ")" then do; v~append(item~strip); good = .true; leave; end; if pieces[m] == "(" then leave; if pieces[m] == "," then do; v~append(item~strip); item = ""; end; else item = item || pieces[m]; end
    if \good then do; i += 1; iterate; end
    n = i - 1; do while n > 1 & pieces[n] == " "; n -= 1; end; is = "="; by = " OR "; own = 0; if pieces[n]~upper == "NOT" then do; is = "<>"; by = " AND "; own = n; n -= 1; do while n > 1 & pieces[n] == " "; n -= 1; end; end
    x = pieces[n]; if x~verify(letters) > 0 then do; i += 1; iterate; end; if own > 0 then pieces[own] = ""; new = "";     /* NOT goes only when the list goes: before v0.1-dev90 UPPER(T) NOT IN (...) gave the opposite */ do w over v; if w~upper == "NULL" then call as400Escape "SQL0084", "NULL in a list of IN is not modelled: under a NOT the database would find too much."; new = new || by || x is w; end; pieces[n] = "("new~substr(by~length + 1)")"; do z = n + 1 to m; pieces[z] = ""; end; i = m + 1
  end
  return pieces~makeString("L", "")
