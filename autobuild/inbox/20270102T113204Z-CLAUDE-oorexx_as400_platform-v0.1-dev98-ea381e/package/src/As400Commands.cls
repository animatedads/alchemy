/* As400Commands.cls - a command's text into its parameters, and what each command does.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The parameters are data (commands.txt); what a command does is the method DO_ and its name.  A command is short because
 * the objects do the work: it finds them, asks for authority, and sends them one message. */
::requires "As400Core.cls"
::requires "As400Schedule.cls"
::requires "As400Shell.cls"
::requires "As400Objects.cls"
::requires "As400Logical.cls"
::requires "As400SqlWork.cls"
::requires "As400Emulator.cls"
::requires "As400Job.cls"
::requires "As400WorkList.cls"
::requires "As400Save.cls"
::requires "As400NetworkCommands.cls"
::requires "As400Snmp.cls"
::requires "As400Mq.cls"
::requires "As400Locks.cls"
::requires "As400Types.cls"
::requires "As400Journal.cls"
::requires "As400Everyday.cls"
::requires "As400JobStream.cls"
::requires "As400Office.cls"
::requires "As400Crypto.cls"
::requires "As400Hardware.cls"
::requires "As400Source.cls"
::requires "As400Services.cls"
::requires "As400S36.cls"
::requires "As400Modules.cls"
::requires "As400PowerHa.cls"
::requires "As400Cics.cls"
::requires "As400Pli.cls"
::requires "As400Terminal.cls"
::requires "As400Rexx.cls"
::requires "As400Ifs.cls"

/* LIB/NAME of a command */
::class As400Qualified public inherit As400Module
::attribute library get                    /* a name, *LIBL when none was given */
::attribute name get
::attribute given get
::method init
  expose library name given
  use strict arg text, required = .true
  u = text~strip~upper; given = u~pos("/") > 0
  if given then parse var u library "/" name; else do; library = "*LIBL"; name = u; end
  if name~left(1) \== "*" & name~right(1) \== "*" & (required | name \== "") then name = as400Name(name)
  if given & library~left(1) \== "*" then library = as400Name(library, "library")
::method string
  expose library name
  return library"/"name

::class As400CommandCall public inherit As400Module
::attribute command get
::attribute values get
::method init
  expose command values
  use strict arg command, values

/* ---- reading ---- */
::class As400CommandReader public inherit As400Module
::method parts class                       /* at blanks outside of brackets and quotes */
  use strict arg text
  out = .array~new; x = ""; depth = 0; quote = .false
  do c over text~makeArray("")
    if c == "'" then quote = \quote
    if \quote then do
      if c == "(" then depth += 1
      if c == ")" then do; depth -= 1; if depth < 0 then call as400Escape "CPD0014", "There is a ) too many."; end
    end
    if c == " " & depth = 0 & \quote then do; if x \== "" then out~append(x); x = ""; iterate; end
    x = x || c
  end
  if quote then call as400Escape "CPD0014", "A quote is not closed."
  if depth > 0 then call as400Escape "CPD0014", "A ( is not closed."
  if x \== "" then out~append(x)
  return out
::method raw class                         /* -> the command, and what is given for each keyword, as it was typed */
  use strict arg job, text
  a = self~parts(text)
  q = .As400Qualified~new(a[1]); a~delete(1)
  o = .nil; if q~given then o = job~libraryNamed(q~library)~find(q~name, "*CMD"); else o = job~search(q~name, "*CMD")
  if o == .nil then do; w = .As400Types~other(q~name); if w \== .nil then call as400Escape "ALC0040", q~name "is a command of the machine that is not here:" w"."; call as400Escape "CPD0030", "There is no command" q~name "in" q~library"."; end
  raw = .directory~new; place = 0; named = .false
  do x over a
    p = x~pos("("); key = ""
    if p > 1 & x~right(1) == ")" & x~left(1) \== "'" then key = x~left(p - 1)~upper
    if key \== "" then do
      named = .true; d = o~parameter(key); v = x~substr(p + 1, x~length - p - 1)~strip
      if d == .nil then call as400Escape "CPD0043", o~name "has no parameter" key"."
    end
    else do
      if named then call as400Escape "CPD0044", "'" || x"' stands behind a parameter with a keyword, and has none."
      place += 1; v = x; if place > o~parameters~items then call as400Escape "CPD0044", o~name "does not take '" || x"' in place" place"."
      d = o~parameters[place]
    end
    if raw[d~keyword] \== .nil then call as400Escape "CPD0044", d~keyword "is given twice."
    raw[d~keyword] = v
  end
  return .array~of(o, raw)
::method read class
  use strict arg job, text
  r = self~raw(job, text); o = r[1]; raw = r[2]
  out = .directory~new
  do d over o~parameters
    v = raw[d~keyword]
    if v == .nil then do
      if d~required then call as400Escape "CPD0071", o~name "needs" d~keyword":" d~help"."
      v = d~default; out["GIVEN."d~keyword] = .false
    end
    else out["GIVEN."d~keyword] = .true
    out[d~keyword] = self~value(d, v)
  end
  return .As400CommandCall~new(o, out)
::method value class
  use strict arg d, v
  select case d~kind
    when "X" then return v
    when "C" then return self~plain(v)
    when "N" then do; if v == "" then return ""; u = self~plain(v)~upper; if u~left(1) == "*" | \d~required & u == "" then return u; return as400Name(u, d~keyword); end
    when "Q" then do; if v == "" then return .nil; return .As400Qualified~new(self~plain(v)); end
    when "D" then do; if v == "" then return ""; if \v~datatype("N") then call as400Escape "CPD0074", d~keyword "is a number, not '"v"'."; return v; end
    when "E" then do; u = v~upper; if d~words~wordPos(u) = 0 then call as400Escape "CPD0084", d~keyword "is one of" d~words", not" u"."; return u; end
    otherwise do
      list = .array~new
      a = self~parts(v); if a~items = 1 then if a[1]~left(1) == "(" then a = self~parts(a[1]~substr(2, a[1]~length - 2))
      do e over a; list~append(.As400Argument~new(self~plain(e), e~left(1) == "'" | \e~datatype("N"))); end
      return list
    end
  end
::method plain class                       /* without its quotes; without quotes, large letters */
  use strict arg v
  if v~left(1) == "'" & v~right(1) == "'" & v~length > 1 then return v~substr(2, v~length - 2)~changeStr("''", "'")
  return v~upper

/* ---- doing ---- */
::class As400Commands public inherit As400Module As400SourceCommands As400NetworkCommands As400SnmpCommands As400MqCommands As400LockCommands As400JournalCommands As400EverydayCommands As400StreamCommands As400HardwareCommands As400OfficeCommands As400CryptoCommands As400S36Commands As400ModuleCommands As400PowerHaCommands As400CicsCommands As400PliCommands As400IfsCommands As400RexxCommands As400ScheduleCommands As400ShellCommands
::attribute system get
::method init
  expose system
  use strict arg system
::method carryOut
  use strict arg job, call
  m = "DO_"call~command~name
  if \self~hasMethod(m) then call as400Escape "ALC0005", "What" call~command~name "does is not modelled."
  self~sendWith(m, .array~of(job, call~values))
/* helpers */
::method partsOf private                   /* for the commands that are in other files */
  use strict arg text
  return .As400CommandReader~parts(text)
::method callOf private                    /* a command's text -> As400CommandCall */
  use strict arg job, text
  return .As400CommandReader~read(job, text)
::method qualifiedOf private
  use strict arg text
  return .As400Qualified~new(text)
::method target private                    /* the library a new object goes to */
  use strict arg job, q
  if q~given then l = job~libraryNamed(q~library); else l = job~currentLibrary
  l~require(job, "*EXECUTE *ADD")
  return l
::method place private                     /* the new object into it */
  use strict arg job, q, object, text = ""
  object~owner = job~user~ownerOfNew; if text \== "" then object~text = text
  self~target(job, q)~add(object)
  job~complete("Object" object~qualified "type" object~type "is created.")
  return object
::method find private
  use strict arg job, q, type, level = "*USE"
  return job~locate(q~name, type, q~library, level)
::method delete private
  use strict arg job, q, type
  o = self~find(job, q, type, "*OBJEXIST"); t = o~qualified
  if o~isA(.As400SystemProgram) then call as400Escape "CPF2105", t "belongs to the system."
  self~system~locks~need(job, o, "*EXCL"); o~library~remove(o); job~complete("Object" t "type" type "is deleted.")
::method table private                     /* a physical file, not another kind of *FILE */
  use strict arg job, q, level = "*USE"
  f = self~find(job, q, "*FILE", level)
  if \f~isA(.As400PhysicalFile) then call as400Escape "CPF3210", f~qualified "is no physical file; it is" f~attribute"."
  return f
::method special private                   /* a special authority */
  use strict arg job, what, word = "*ALLOBJ"
  if \job~has(word) then call as400Escape "CPF2292", what "needs the special authority" word", and" job~userName "has not."
/* libraries */
::method do_crtlib
  expose system
  use strict arg job, p
  asp = p["ASPDEV"]; if asp == "*ASP" then asp = ""; else do; d = system~cluster~device(system, asp); if d == .nil then call as400Escape "CPF2702", "There is no ASP device" asp"."; if d~status \== "AVAILABLE" then call as400Escape "ALC0376", "ASP" asp "is varied off."; end
  l = system~createLibrary(p["LIB"], p["TEXT"], asp); l~owner = job~user~ownerOfNew; l~grant("*PUBLIC", p["AUT"])
  job~complete("Library" l~name "is created.")
::method do_dltlib
  expose system
  use strict arg job, p
  if wordPos(p["LIB"], "QSYS QGPL QUSRSYS QDOC QTEMP") > 0 then call as400Escape "CPF2110", p["LIB"] "belongs to the system."
  l = job~libraryNamed(p["LIB"]); l~require(job, "*OBJEXIST")
  do f over l~objects("*FILE"); if \f~isA(.As400PhysicalFile) then iterate; do x over f~dependents; if x~library \== l then f~alone("deleted"); end; end
  do j over system~jobs; if j~status == "ACTIVE" then if j~libraryList~hasItem(l) then call as400Escape "CPF2113", "Library" l~name "is on the library list of job" j"."; end
  do o over l~objects; system~locks~need(job, o, "*EXCL"); end
  system~deleteLibrary(l); job~complete("Library" l~name "is deleted.")
::method do_dsplib
  use strict arg job, p
  l = job~libraryNamed(p["LIB"]); l~require(job, "*USE")
  job~show("Library" l~name l~text); self~list(job, l~objects)
::method list private
  use strict arg job, objects
  if objects~items = 0 then do; job~show("(no objects)"); return; end
  job~show("Object     Type      Attribute  Text")
  do o over objects; job~show(o~name~left(10) o~type~left(9) o~attribute~left(10) o~text~left(45)); end
::method do_addlible
  use strict arg job, p
  l = job~libraryNamed(p["LIB"]); l~require(job, "*USE")
  if job~userList~hasItem(l) then call as400Escape "CPF2103", "Library" l~name "is on the library list already."
  if p["POSITION"] == "*FIRST" then job~userList~insert(l, .nil); else job~userList~append(l)
  job~complete("Library" l~name "is on the library list.")
::method do_rmvlible
  use strict arg job, p
  l = job~libraryNamed(p["LIB"])
  if \job~userList~hasItem(l) then call as400Escape "CPF2104", "Library" l~name "is not on the user part of the library list."
  job~userList~removeItem(l); job~complete("Library" l~name "is off the library list.")
::method do_chgcurlib
  use strict arg job, p
  l = job~libraryNamed(p["CURLIB"]); l~require(job, "*USE"); job~currentLibrary = l
  job~complete("The current library is" l~name".")
::method do_dsplibl
  use strict arg job, p
  first = .true
  do l over job~libraryList
    part = "USR"; if first then part = "SYS"; else if l == job~currentLibrary then part = "CUR"
    job~show(l~name~left(10) part "" l~text); first = .false
  end
/* files */
::method sourceOf private                  /* -> .Array of lines */
  use strict arg job, q, member, name
  f = self~find(job, q, "*FILE"); if \f~isA(.As400SourceFile) then call as400Escape "CPF3210", f~qualified "is no source file."
  if member~left(1) == "*" then member = name
  l = f~member(member); if l == .nil then call as400Escape "CPF9815", "There is no member" member "in" f~qualified"."
  return l
::method do_crtpf
  use strict arg job, p
  if (p["RCDLEN"] == "") = (p["SRCFILE"] == .nil) then call as400Escape "CPF7302", "A file is described by SRCFILE or by RCDLEN: one of them."
  if p["RCDLEN"] == "" then f = .As400PhysicalFile~fromDds(p["FILE"]~name, self~sourceOf(job, p["SRCFILE"], p["SRCMBR"], p["FILE"]~name), "", job)
  else f = .As400PhysicalFile~fromLength(p["FILE"]~name, p["RCDLEN"])
  f~levelCheck = p["LVLCHK"] == "*YES"; self~newTable(job, p["FILE"], f, p["TEXT"])
::method do_crtlf
  use strict arg job, p
  f = .As400LogicalFile~fromDds(p["FILE"]~name, self~sourceOf(job, p["SRCFILE"], p["SRCMBR"], p["FILE"]~name), "", job)
  f~levelCheck = p["LVLCHK"] == "*YES"; self~newLogical(job, p["FILE"], f, p["TEXT"])
::method newLogical                        /* over a file whose owner lets one do that, and not in QTEMP */
  use strict arg job, q, f, text = ""
  if self~target(job, q) == job~temporary then call as400Escape "CPF7302", "A logical file in QTEMP is not modelled."
  do n over f~baseNames; job~fileNamed(n)~require(job, "*OBJMGT"); end; return self~place(job, q, f, text)
::method do_chgpf
  use strict arg job, p
  f = self~find(job, p["FILE"], "*FILE", "*OBJMGT"); self~system~locks~need(job, f, "*EXCL"); f~levelCheck = p["LVLCHK"] == "*YES"; job~complete("File" f~qualified "has LVLCHK("p["LVLCHK"]").")
::method do_dspfd
  use strict arg job, p
  f = self~find(job, p["FILE"], "*FILE", "*OBJOPR"); job~show(f~describe); if f~isA(.As400SourceFile) then return
  job~show("Level check  :" word("*NO *YES", 1 + f~levelCheck)); job~show("Format     Level identifier")
  do e over f~levels~makeArray(" "); parse var e n "=" i; job~show(n~left(10) i); end
  if f~isA(.As400PhysicalFile) then if \f~isA(.As400LogicalFile) then do x over f~dependents; job~show("Logical file :" x~qualified); end
::method do_dsppgmref
  use strict arg job, p
  o = self~find(job, p["PGM"], "*PGM", "*OBJOPR"); if o~isA(.As400SystemProgram) then do; job~show("(no files)"); return; end
  if o~levels == "" then job~show("(no files)"); else job~show("File       Format=identifier when it was compiled")
  do e over o~levels~makeArray("0A"x); parse var e n t; job~show(n~left(10) t); end
::method newTable
  use strict arg job, q, f, text = ""
  o = self~place(job, q, f, text); signal on syntax name undo
  o~createTable; return
undo:
  c = condition("O"); o~library~release(o); raise syntax 93.900 array(as400Caught(c))
::method do_crtdspf
  use strict arg job, p
  self~place(job, p["FILE"], .As400DisplayFile~new(p["FILE"]~name, "", self~sourceOf(job, p["SRCFILE"], p["SRCMBR"], p["FILE"]~name)), p["TEXT"])
::method do_crtprtf
  use strict arg job, p
  f = .As400PrinterFile~fromDds(p["FILE"]~name, self~sourceOf(job, p["SRCFILE"], p["SRCMBR"], p["FILE"]~name), "", job); self~paperOf(job, f, p); f~wrapAt = f~pageWidth; self~place(job, p["FILE"], f, p["TEXT"])
::method do_chgprtf
  use strict arg job, p
  f = self~find(job, p["FILE"], "*FILE", "*OBJOPR *OBJMGT"); if \f~isA(.As400PrinterFile) then call as400Escape "CPF7304", f~qualified "is no printer file."
  self~system~locks~need(job, f, "*EXCL"); self~paperOf(job, f, p); f~touched; job~complete("File" f~qualified "is changed.")
::method paperOf private                   /* all is looked at before anything is changed */
  use strict arg job, f, p
  l = f~pageLength; w = f~pageWidth; if given(p["PAGESIZE"]) then do; if p["PAGESIZE"]~words \= 2 then call as400Escape "CPF7302", "PAGESIZE has two numbers: lines, and characters in a line."; parse value p["PAGESIZE"] with l w .; end
  o = f~overflow; if given(p["OVRFLW"]) then o = p["OVRFLW"]; c = f~copies; if given(p["COPIES"]) then c = p["COPIES"]
  if \l~datatype("W") | \w~datatype("W") then call as400Escape "CPF7302", "PAGESIZE has two whole numbers."
  if l < 1 | l > 255 | w < 1 | w > 378 then call as400Escape "CPF7302", "A page has 1 to 255 lines of 1 to 378 characters."
  if o < 1 | o > l then call as400Escape "CPF7302", "The overflow line" o "is not on a page of" l "lines."; if c < 1 | c > 255 then call as400Escape "CPF7302", "COPIES is 1 to 255."
  if given(p["OUTQ"]) then f~queue = self~find(job, p["OUTQ"], "*OUTQ")~qualified
  f~pageLength = l; f~pageWidth = w; f~overflow = o; f~copies = c; if given(p["LPI"]) then f~lpi = p["LPI"]; if given(p["CPI"]) then f~cpi = p["CPI"]; if given(p["HOLD"]) then f~held = p["HOLD"] == "*YES"
  if given(p["FORMTYPE"]) then f~formType = p["FORMTYPE"]; if given(p["SPOOLNAME"]) then f~spoolName = p["SPOOLNAME"]~changeStr("*FILE", ""); return
given: if arg(1) == .nil then return .false; return arg(1) \== "" & arg(1) \== "*SAME"
::method do_ovrprtf
  use strict arg job, p
  f = self~find(job, p["TOFILE"], "*FILE", "*OBJOPR"); if \f~isA(.As400PrinterFile) then call as400Escape "CPF7304", f~qualified "is no printer file."
  job~override(p["FILE"], f, .true); job~complete("Programs of this job find" f~qualified "under the name" p["FILE"]".")
::method do_crtsrcpf
  use strict arg job, p
  self~place(job, p["FILE"], .As400SourceFile~new(p["FILE"]~name), p["TEXT"])
::method do_dltf
  use strict arg job, p
  self~delete(job, p["FILE"], "*FILE")
::method do_clrpfm
  use strict arg job, p
  f = self~table(job, p["FILE"], "*CHANGE"); self~system~locks~need(job, f, "*EXCLRD"); self~recorded(job, f, .array~new, .true); job~complete("File" f~qualified "is empty.")
::method recorded private                  /* records into a file, with its journal; clear: instead of those that are there */
  use strict arg job, f, rows, clear
  journals = self~system~journals; if clear & f~isA(.As400LogicalFile) then f~clear
  if clear then do r over f~physical~rows; self~system~locks~touches(job, f~physical, r); end
  token = journals~begin(job, .array~of(f)); if token \== .nil & clear then token["GONE"][f~physical] = f~physical~rows
  signal on syntax name undone; if clear then f~clear; if rows~items > 0 then f~add(rows); signal off syntax; journals~finish(token); return
undone:
  c = condition("O"); journals~abandon(token); raise syntax 93.900 array(as400Caught(c))
::method do_cpyf                           /* field by field, by name: the same names, as MAP(*NOCHK) never does */
  use strict arg job, p
  if p["TOFILE"]~name == "*PRINT" then do; self~printed(job, p); return; end
  from = self~table(job, p["FROMFILE"]); if p["FROMMBR"] \== "*FIRST" & p["FROMMBR"] \== from~name then call as400Escape "CPF9815", "There is no member" p["FROMMBR"] "in" from~qualified": a data file has one, of its own name."
  if p["CRTFILE"] == "*YES" then if job~libraryNamed(word(p["TOFILE"]~library "*CURLIB", 1 + (p["TOFILE"]~library == "*LIBL")))~find(p["TOFILE"]~name, "*FILE") == .nil then do
    if from~isView then l = from~lines; else l = from~full; new = .As400PhysicalFile~fromDds(p["TOFILE"]~name, l); new~flat = from~flat; self~newTable(job, p["TOFILE"], new, from~text)
  end
  to = self~table(job, p["TOFILE"], "*CHANGE")
  how = ""; do x over p["FMTOPT"]; how = how x~text~upper; end; how = how~strip; if how == "" then how = "*NONE"
  do x over how~makeArray(" "); if wordPos(x, "*NONE *MAP *DROP *NOCHK") = 0 then call as400Escape "CPD0084", "FMTOPT takes *NONE, *MAP and *DROP, not" x"."; end; if wordPos("*NOCHK", how) > 0 then call as400Escape "CPF2817", "FMTOPT(*NOCHK) copies by position; that is not modelled."
  if from~isView then if from~several then call as400Escape "CPF2817", from~qualified "has several record formats or files; copying them is not modelled."
  if how == "*NONE" & self~shape(from) \== self~shape(to) then call as400Escape "CPF2817", from~qualified "and" to~qualified "have not the same fields: FMTOPT(*MAP), *DROP or both."
  self~system~locks~need(job, from, "*SHRRD"); self~system~locks~need(job, to, word("*SHRUPD *EXCLRD", 1 + (p["MBROPT"] == "*REPLACE")))
  rows = self~portion(p, from, self~arranged(p, from)); if how \== "*NONE" then rows = self~mapped(from, to, rows, how); self~recorded(job, to, rows, p["MBROPT"] == "*REPLACE"); job~complete(rows~items "records are copied from" from~qualified "to" to~qualified".")
::method arranged private                  /* with FROMRCD or TORCD the records have their numbers: as they came.  Else as the key has them */
  use strict arg p, f
  if p["FROMRCD"] == "*START" & p["TORCD"] == "*END" then return f~inOrder; return f~rows
::method portion private                   /* FROMRCD, TORCD, NBRRCDS */
  use strict arg p, f, all
  a = p["FROMRCD"]~upper; b = p["TORCD"]~upper; n = p["NBRRCDS"]~upper
  if a \== "*START" then if \a~datatype("W") then a = 0; if a \== "*START" then if a < 1 then call as400Escape "CPD0084", "FROMRCD takes *START or a number from 1."
  if b \== "*END" then if \b~datatype("W") then b = 0; if b \== "*END" then if b < 1 then call as400Escape "CPD0084", "TORCD takes *END or a number from 1."
  if n \== "*END" then if \n~datatype("W") then n = 0; if n \== "*END" then if n < 1 then call as400Escape "CPD0084", "NBRRCDS takes *END or a number from 1."
  if b \== "*END" & n \== "*END" then call as400Escape "CPD0084", "TORCD and NBRRCDS do not go together."
  if a == "*START" then a = 1; else if a > all~items then call as400Escape "CPF2817", "FROMRCD("a"):" f~qualified "has" all~items "records."
  if b == "*END" then b = all~items; if b < a & all~items > 0 then call as400Escape "CPF2817", "TORCD stands before FROMRCD:" b "and" a"."; b = min(b, all~items)
  if n \== "*END" then b = min(b, a + n - 1); if a > b then return .array~new; return all~section(a, b - a + 1)
/* TOFILE(*PRINT): the records with their numbers into QSYSPRT; OUTFMT(*HEX) with the two halves of each byte below it */
::method printed private
  use strict arg job, p
  if p["CRTFILE"] == "*YES" then call as400Escape "CPD0084", "CRTFILE(*YES) does not go with TOFILE(*PRINT)."
  f = self~find(job, p["FROMFILE"], "*FILE"); m = p["FROMMBR"]~upper; lines = .array~new
  if f~isA(.As400SourceFile) then do
    if m == "*FIRST" then do; a = f~members; if a~items = 0 then call as400Escape "CPF9815", "There is no member in" f~qualified"."; m = a[1]; end
    l = f~member(m); if l == .nil then call as400Escape "CPF9815", "There is no member" m "in" f~qualified"."
    all = .array~new; do x over l; all~append(toEbcdic(x)); end
  end
  else do
    f = self~table(job, p["FROMFILE"]); if m \== "*FIRST" & m \== f~name then call as400Escape "CPF9815", "There is no member" m "in" f~qualified": a data file has one, of its own name."; m = f~name
    if f~isView then if f~several then call as400Escape "CPF2817", f~qualified "has several record formats or files; copying them is not modelled."
    self~system~locks~need(job, f, "*SHRRD"); all = .array~new; seen = .relation~new; do e over f~entries; seen[e[2]~makeString("L", "00"x)] = f~encode(e[1])~x2c; if p["FROMRCD"] \== "*START" | p["TORCD"] \== "*END" then all~append(f~encode(e[1])~x2c); end; if p["FROMRCD"] == "*START" & p["TORCD"] == "*END" then do r over f~inOrder; all~append(seen[r~makeString("L", "00"x)]); end
  end
  first = p["FROMRCD"]; if first~upper == "*START" then first = 1; rows = self~portion(p, f, all); wide = 0; do r over rows; wide = max(wide, r~length); end; wide = min(100, max(10, wide))
  rule = ""; do i = 1 to (wide + 9) % 10; rule = rule || "*...+...." || (i // 10); end; lines~append("Copy file" copies(" ", 20) "From file" f~qualified "Member" m); lines~append("RCDNBR   " || rule~substr(1, wide)); n = first - 1
  do r over rows
    n += 1; h = n~right(6); at = 1
    do until at > r~length
      b = r~substr(at, min(wide, max(0, r~length - at + 1))); lines~append((h || "   " || self~visible(b))~strip("T"))
      if p["OUTFMT"] == "*HEX" then do; x = b~c2x; u = ""; v = ""; do i = 1 to x~length by 2; u = u || x~subChar(i); v = v || x~subChar(i + 1); end; lines~append(copies(" ", 9) || u); lines~append(copies(" ", 9) || v); end
      h = copies(" ", 6); at += wide
    end
  end
  lines~append(rows~items "records copied"); s = self~system~library("QGPL")~find("QPRINT", "*OUTQ")~spool("QSYSPRT", job~string, lines); job~complete(rows~items "records are copied from" f~qualified "to the printer: spooled file QSYSPRT number" s~number".")
::method visible private                   /* a byte that is no letter is a blank */
  use strict arg bytes
  out = ""; do c over bytes~makeArray(""); if c << "40"x | c == "FF"x then out = out" "; else out = out || fromEbcdic(c); end; return out
::method mapped private                    /* the fields by their names; *MAP: the others of the new file get their first values; *DROP: those that it has not are left */
  numeric digits 63                        /* until v0.1-dev95 a number lost what stood behind its ninth digit */
  use strict arg from, to, rows, how
  if to~isView then call as400Escape "CPF2817", "FMTOPT to a logical file is not modelled."
  a = from~definition~fields; b = to~definition~fields; ways = .array~new; used = .set~new
  do y over b
    k = 0; i = 0; do x over a; i += 1; if x~name == y~name then k = i; end; ways~append(k); if k > 0 then used~put(y~name)
    if k = 0 & wordPos("*MAP", how) = 0 then call as400Escape "CPF2817", from~qualified "has no field" y~name": FMTOPT(*MAP) gives it its first value."
    if k > 0 then if (a[k]~type == "A") \= (y~type == "A") then call as400Escape "CPF2817", y~name "is characters in one file and a number in the other."
    if k > 0 then if (a[k]~digits a[k]~decimals \== y~digits y~decimals) & wordPos("*MAP", how) = 0 then call as400Escape "CPF2817", y~name "has another length: FMTOPT(*MAP)."
  end
  do x over a; if \used~hasIndex(x~name) & wordPos("*DROP", how) = 0 then call as400Escape "CPF2817", to~qualified "has no field" x~name": FMTOPT(*DROP) leaves it out."; end
  out = .array~new
  do r over rows
    v = to~defaults; i = 0
    do y over b; i += 1; k = ways[i]; if k = 0 then iterate; w = r[k]; if w~isA(.As400NoValue) then v[i] = as400Null(y); else if y~type == "A" then v[i] = w~left(y~digits)~strip("T")
      else do; w = w~trunc(y~decimals); most = 10 ** (y~digits - y~decimals); if y~type == "B" & y~decimals = 0 then most = word("32768 2147483648 9223372036854775808", 1 + (y~digits > 4) + (y~digits > 9)) + (w < 0); if w~trunc~abs >= most then call as400Escape "CPF5035", w "does not fit" y~name "of" to~qualified"."; v[i] = w; end; end
    out~append(v)
  end
  return out
::method do_inzpfm                         /* records of the first values, until there are so many */
  use strict arg job, p
  f = self~table(job, p["FILE"], "*CHANGE"); if f~isView then call as400Escape "CPF3210", f~qualified "is a logical file."
  self~system~locks~need(job, f, "*EXCLRD"); n = p["TOTRCDS"] - f~rows~items; a = .array~new; do max(0, n); a~append(f~defaults); end
  if n > 0 then self~recorded(job, f, a, .false); job~complete(max(0, n) "records are added to" f~qualified".")
::method do_chglf
  use strict arg job, p
  self~do_chgpf(job, p)
::method shape private
  use strict arg f
  t = ""; do x over f~definition~fields; t = t x~name x~type x~digits x~decimals; end
  return t
::method do_dsppfm
  use strict arg job, p
  f = self~find(job, p["FILE"], "*FILE")
  if f~isA(.As400SourceFile) then do
    m = p["MBR"]; if m~left(1) == "*" then do; do x over f~members; job~show(x); end; return; end
    l = f~member(m); if l == .nil then call as400Escape "CPF9815", "There is no member" m "in" f~qualified"."
    job~show(l); return
  end
  f = self~table(job, p["FILE"]); self~system~locks~need(job, f, "*SHRRD")
  if f~isView then if f~several then do                                        /* each record under the name of its format */
    n = 0; was = ""; do r over f~mixed; n += 1; t = ""; i = 0; do c over r[1]~seen; i += 1; t = t c~field~name"="r[2][i]; end; job~show(r[1]~name~left(10) t~strip); end; job~show(n "records"); return
  end
  names = .array~new; do x over f~definition~fields; names~append(x~name); end
  self~grid(job, names, f~rows, f~definition~fields)
::method grid private                      /* columns as wide as they need */
  use strict arg job, names, rows, fields = .nil
  widths = .array~new; i = 0
  do n over names; i += 1; w = n~length; do r over rows; v = r[i]; if v == .nil then v = "-"; w = max(w, v~length); end; widths~append(w); end
  t = ""; i = 0; do n over names; i += 1; t = t || n~left(widths[i] + 2); end; job~show(t~strip("T"))
  do r over rows
    t = ""; i = 0
    do n over names; i += 1; v = r[i]; if v == .nil then v = "-"; number = v~datatype("N"); if fields \== .nil then number = fields[i]~type \== "A"
      if number then t = t || v~right(widths[i])"  "; else t = t || v~left(widths[i] + 2); end
    job~show(t~strip("T"))
  end
  job~show(rows~items "records")
::method do_dspffd
  use strict arg job, p
  f = self~find(job, p["FILE"], "*FILE")
  if \f~isA(.As400PhysicalFile) then do; job~show(f~dds); return; end
  job~show("Field      Type  Digits  Dec  Bytes  From  Null")
  do x over f~definition~fields; job~show(x~name~left(10) x~type~left(5) x~digits~right(6) x~decimals~right(4) x~bytes~right(6) x~from~right(5) || copies("  yes", f~takesNull(x~name))); end
/* COMMIT(*NONE) or (*NC): final at once, also under commitment control.  Another level asks for journaled files, as SQL7008 does.  *JOB is ours: what STRCMTCTL said */
::method do_strsql                         /* SQL at a display, statement after statement */
  use strict arg job, p
  job~fill(.As400SqlTerminal~new(job))
::method do_runsql
  use strict arg job, p
  level = p["COMMIT"]; def = job~commitment; if self~transaction(job, p["SQL"]) then return
  select
    when level == .nil | level == "*JOB" | wordPos(p["SQL"]~word(1)~upper, "INSERT UPDATE DELETE") = 0 then nop
    when level == "*NONE" | level == "*NC" then do; signal on syntax name asBefore; job~commitment = .nil; self~oneStatement(job, p); job~commitment = def; return; end
    otherwise
      do f over .As400SqlStatement~new(job, p["SQL"])~files; if f~journal == "" then call as400Escape "SQL7008", f~qualified "is not journaled: COMMIT("level") is not possible."; end
      if def == .nil then do; signal on syntax name takeBack; job~system~commands~startCommitment(job); self~oneStatement(job, p); job~system~journals~commit(job); job~commitment = .nil; return; end
  end
  self~oneStatement(job, p); return
asBefore: c = condition("O"); job~commitment = def; raise syntax 93.900 array(as400Caught(c))
takeBack: c = condition("O"); if job~commitment \== .nil then do; job~system~journals~rollback(job); job~commitment = .nil; end; raise syntax 93.900 array(as400Caught(c))
/* COMMIT, ROLLBACK, SAVEPOINT and RELEASE SAVEPOINT as statements of SQL.  .false: another statement */
::method transaction private
  use strict arg job, sql
  text = sql~strip~strip("T", ";")~strip; verb = text~word(1)~upper; if wordPos(verb, "COMMIT ROLLBACK SAVEPOINT RELEASE") = 0 then return .false
  journals = job~system~journals; rest = text~subWord(2)~space; u = rest~upper; n = 0
  if verb \== "SAVEPOINT" & verb \== "RELEASE" then if u~word(1) == "WORK" then do; rest = rest~subWord(2); u = rest~upper; end
  select
    when verb == "COMMIT" & u == "" then do; n = journals~commit(job); told = n "changes are committed."; end
    when verb == "ROLLBACK" & u == "" then do; n = journals~rollback(job); told = n "changes are rolled back."; end
    when verb == "ROLLBACK" & u~subWord(1, 2) == "TO SAVEPOINT" & u~words <= 3 then do; n = journals~toSavepoint(job, self~savepointNamed(rest~word(3))); told = n "changes are rolled back to the savepoint."; end
    when verb == "RELEASE" & (u~word(1) == "SAVEPOINT" & u~words = 2 | u~subWord(1, 2) == "TO SAVEPOINT" & u~words = 3) then do; journals~release(job, self~savepointNamed(rest~word(rest~words))); told = "The savepoint is released."; end
    when verb == "SAVEPOINT" & u \== "" then do
      name = self~savepointNamed(rest~word(1)); more = u~subWord(2); unique = more~word(1) == "UNIQUE"; if unique then more = more~subWord(2)
      if more~pos("ON ROLLBACK RETAIN CURSORS") = 0 then call as400Escape "SQL0104", "SAVEPOINT needs ON ROLLBACK RETAIN CURSORS."
      if more~changeStr("ON ROLLBACK RETAIN CURSORS", "", 1)~changeStr("ON ROLLBACK RETAIN LOCKS", "", 1)~strip \== "" then call as400Escape "SQL0104", "'"more"' is not valid in SAVEPOINT."
      if name~left(3) == "SYS" then call as400Escape "SQL0707", "The name" name "is not valid: names that begin with SYS belong to the system."
      journals~savepoint(job, name, unique); told = "Savepoint" name "is set."
    end
    otherwise call as400Escape "SQL0104", "'"text"' is not valid, or not modelled."
  end
  job~sqlAnswer = .As400SqlAnswer~changed(0); if \job~quiet then job~complete(told); return .true
::method savepointNamed private
  use strict arg name
  if name~left(1) == '"' & name~right(1) == '"' & name~length > 2 then return name~substr(2, name~length - 2)
  if name~upper~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#$@") > 0 | name~left(1)~datatype("W") then call as400Escape "SQL0104", "'"name"' is no name of a savepoint."
  return name~upper
::method oneStatement private
  use strict arg job, p
  if self~sqlOfSystem(job, p["SQL"]) then return
  if p["NEAT"] == .nil then do; p["NEAT"] = .true; signal on syntax name unclear; p["SQL"] = as400SqlScalarNames(as400Folded(p["SQL"]~strip~strip("T", ";")~strip)); signal off syntax; end
  if self~ofTables(job, p) then return
  if self~setQuery(job, p) then return
  if self~inSteps(job, p) then return
  s = .As400SqlStatement~new(job, p["SQL"])
  if s~library == .nil & s~verb \== "VALUES" then call as400Escape "SQL0104", "The statement names no file."
  if s~library == .nil then s~library = job~currentLibrary
  s~library~require(job, "*USE")
  select case s~verb
    when "SELECT", "WITH" then need = "*OBJOPR *READ"
    when "INSERT" then need = "*OBJOPR *ADD"
    when "UPDATE" then need = "*OBJOPR *UPD"
    when "DELETE" then need = "*OBJOPR *DLT"
    when "DROP" then need = "*OBJEXIST"
    otherwise need = "*OBJOPR *OBJMGT"
  end
  first = .true
  state = "*SHRUPD"; if wordPos(s~verb, "SELECT WITH") > 0 then state = "*SHRRD"; if s~verb == "ALTER" then state = "*EXCL"
  do f over s~files                        /* the first is the one that is changed; the others are read */
    f~require(job, need); self~system~locks~need(job, f, state); state = "*SHRRD"; if first & s~verb \== "DROP" then need = "*OBJOPR *READ"; first = .false
  end
  select
    when s~verb == "CREATE" & s~text~word(2)~upper == "TABLE" then do
      parse value s~text~subWord(3) with n "(" .
      self~newTable(job, .As400Qualified~new(s~library~name"/"n~strip), .As400PhysicalFile~fromTable(n~strip~upper, s~columns, s~keys))
    end
    when s~verb == "DROP" & s~text~word(2)~upper == "TABLE" then do; f = s~files[1]; self~system~locks~need(job, f, "*EXCL"); self~viewsOver(job, f); f~library~remove(f); job~complete("File" s~library~name"/"f~name "is deleted."); end
    when wordPos(s~verb, "ALTER GRANT REVOKE CALL") > 0 then call as400Escape "SQL0084", s~verb "is not modelled as SQL here."
    otherwise do
      held = .array~new; if wordPos(s~verb, "UPDATE DELETE") > 0 & s~files~items > 0 then do; f = s~files[1]; held = self~system~locks~recordsOf(f~physical, job); if held~items > 0 then was = f~rows; end
      guarded = .false; if wordPos(s~verb, "INSERT UPDATE") > 0 & s~files~items > 0 then do; f = s~files[1]; guarded = f~guarded; if guarded then was = f~rows; end
      /* a text that is longer than its column is refused (SQL0404): before the statement where it is written out, and behind it where it is computed
         (computed by the database since nosqlserver v0.94-dev14; until v0.1-dev57 such a statement was refused here) */
      measured = .false
      if wordPos(s~verb, "INSERT UPDATE") > 0 & s~files~items > 0 then do; f = s~files[1]; if f~isA(.As400PhysicalFile) then do; fit = s~fits(f); if p["CHANGES"] \== .nil then fit = .nil; if fit == .nil then do; measured = .true; if \guarded then was = f~rows; end; else if fit \== "" then call as400Escape "SQL0404", fit; end; end
      changing = .array~new; if wordPos(s~verb, "INSERT UPDATE DELETE") > 0 & s~files~items > 0 then changing~append(s~files[1])
      journals = self~system~journals; token = journals~begin(job, changing); signal on syntax name undone; shape = s~query
      if p["CHANGES"] == .nil then r = s~execute; else do; x = s~files[1]; if x~isA(.As400LogicalFile) then call as400Escape "SQL0084", "This statement over a logical file is not modelled: name the physical one."; added = .array~new; if p["CHANGES"]~items > 2 then added = p["CHANGES"][3]; n = p["CHANGES"][2]~items + added~items; if n > 0 then x~library~database~commit(x~apply(p["CHANGES"][1], p["CHANGES"][2], added)); r = .As400ChangedRows~new(n); end
      signal off syntax
      do x over held                       /* a record that another job has must be as it was, and as often; else all of it is taken back */
        n = 0; do y over was; n += as400Same(y, x[3]); end; do y over f~rows; n -= as400Same(y, x[3]); end; if n = 0 then iterate
        e = f~entries; c = .array~new; do i over e~allIndexes; c[i] = "D"; end; f~library~database~commit(f~apply(e, c, was)); journals~abandon(token); self~system~locks~refuse(x)
      end
      if guarded then do; twice = f~double(f~rows); if twice \== "" then do; e = f~entries; c = .array~new; do i over e~allIndexes; c[i] = "D"; end; f~library~database~commit(f~apply(e, c, was)); journals~abandon(token); call as400Escape "CPF5009", "Duplicate record key in" twice"."; end; end
      if measured then do; long = f~tooLong(f~rows); if long \== "" then do; e = f~entries; c = .array~new; do i over e~allIndexes; c[i] = "D"; end; f~library~database~commit(f~apply(e, c, was)); journals~abandon(token); f~touched; do; id = "SQL0404"; if long~left(4) == "SQL0" then parse var long id ": " long; call as400Escape id, long; end; end; end
      journals~finish(token)
      if r~rows~items = 0 & wordPos(s~verb, "SELECT WITH VALUES") = 0 then do; do f over s~files; f~touched; end; job~sqlAnswer = .As400SqlAnswer~changed(r~affectedRows); verb = s~verb; if p["VERB"] \== .nil then verb = p["VERB"]; job~complete(r~affectedRows "rows are changed by" verb"."); return; end
      if shape \== .nil then do             /* each column has its key */
        a = .As400SqlAnswer~query(shape, r~rows, .true); if job~quiet then do; job~sqlAnswer = a; return; end
        names = .array~new; i = 0; do c over shape; i += 1; names~append(c~label(i)); end; self~grid(job, names, a~rows); return; end
      names = self~namesOf(s, r); if job~quiet then do; job~sqlAnswer = self~answerOf(s, names, r); return; end; rows = .array~new
      do x over r~rows; v = .array~new; i = 0; do n over names; i += 1; v[i] = x[n]; end; rows~append(v); end
      self~grid(job, names, rows)
    end
  end
  return
undone:
  c = condition("O"); journals~abandon(token); raise syntax 93.900 array(as400Caught(c))
unclear: raise syntax 93.900 array(as400Caught(condition("O")))
::method viewsOver private                 /* DROP TABLE takes the views over it with it */
  use strict arg job, f
  do v over f~dependents; if \v~isA(.As400SqlView) then iterate; self~viewsOver(job, v); q = v~qualified; v~library~remove(v); job~complete("View" q "is deleted."); end
::method ofTables private                  /* CREATE VIEW, DROP VIEW, ALTER TABLE, TRUNCATE, MERGE, since v0.1-dev89.  .false: another statement */
  use strict arg job, p
  if p["CHANGES"] \== .nil then return .false; text = as400Folded(p["SQL"]~strip~strip("T", ";")~strip); u = text~subWord(1, 2)
  select
    when u == "CREATE VIEW" | text~subWord(1, 4) == "CREATE OR REPLACE VIEW" then do
      again = text~word(2) == "OR"; a = as400SqlWordAt(as400SqlMasked(text), "AS"); if a = 0 then call as400Escape "SQL0104", "CREATE VIEW name AS SELECT ..."; at = text~wordIndex(3 + 2 * again); head = text~substr(at, a - at)~strip; query = text~substr(a + 2)~strip
      names = .array~new; b = head~pos("("); if b > 0 then do; do n over as400PartsOf(head~substr(b + 1, head~lastPos(")") - b - 1)); names~append(n~strip); end; head = head~left(b - 1)~strip; end
      w = as400SqlWordAt(as400SqlMasked(query), "WITH"); if w > 1 then query = query~left(w - 1)~strip                /* WITH CHECK OPTION: nothing is changed through a view here */
      n = head~translate("/", "."); if n~pos("/") > 0 then do; parse var n lib "/" n; l = job~libraryNamed(lib); end; else l = job~currentLibrary; if l == job~temporary then call as400Escape "SQL0084", "A view in QTEMP is not modelled."; n = as400Name(n, "file"); old = l~find(n, "*FILE")
      if old \== .nil then if \again | \old~isA(.As400SqlView) then call as400Escape "SQL0601", l~name"/"n "is there already."
      if query~word(1) \== "SELECT" then call as400Escape "SQL0104", "A view is a SELECT."; work = .As400SqlWork~new(job, self); signal on syntax name over; r = work~viewOf(query, names, l~name"/"n); work~done; signal off syntax
      o = .As400SqlView~new(n); o~sql = r[1]; o~names = r[2]; o~baseNames = r[3]; if old \== .nil then do; old~require(job, "*OBJEXIST"); if old~isOver(old~qualified) then nop; old~sql = r[1]; old~names = r[2]; old~baseNames = r[3]; old~touched; job~complete("View" old~qualified "is replaced."); return .true; end
      self~place(job, .As400Qualified~new(l~name"/"n), o); return .true
    end
    when u == "DROP VIEW" then do
      n = text~word(3)~translate("/", "."); lib = "*LIBL"; if n~pos("/") > 0 then parse var n lib "/" n; f = job~locate(n, "*FILE", lib); if \f~isA(.As400SqlView) then call as400Escape "SQL0204", f~qualified "is no view."
      f~require(job, "*OBJEXIST"); self~system~locks~need(job, f, "*EXCL"); self~viewsOver(job, f); q = f~qualified; f~library~remove(f); job~complete("View" q "is deleted."); return .true
    end
    when u == "ALTER TABLE" then do; self~alterTable(job, text); return .true; end
    when u == "TRUNCATE TABLE" | text~word(1) == "TRUNCATE" then do; d = .directory~new; d["SQL"] = "DELETE FROM" text~word(2 + (text~word(2) == "TABLE")); d["VERB"] = "TRUNCATE"; self~oneStatement(job, d); return .true; end
    when u == "MERGE INTO" then do
      work = .As400SqlWork~new(job, self); signal on syntax name over; c = work~merge(text); d = .directory~new; d["SQL"] = "UPDATE" c[4] "SET" c[5] "=" c[5]; d["CHANGES"] = c; d["VERB"] = "MERGE"; self~oneStatement(job, d); signal off syntax; work~done; return .true
    end
    otherwise return .false
  end
over: c = condition("O"); work~done; raise syntax 93.900 array(as400Caught(c))
::method alterTable private                /* ADD [COLUMN] C type, DROP [COLUMN] C, ALTER [COLUMN] C SET DATA TYPE type: the DDS of the file is changed, and its records go into the new table */
  use strict arg job, text
  n = text~word(3)~translate("/", "."); lib = "*LIBL"; if n~pos("/") > 0 then parse var n lib "/" n; f = job~locate(n, "*FILE", lib); if \f~isA(.As400PhysicalFile) then call as400Escape "SQL7001", f~qualified "is no table; it is" f~attribute"."; if f~isView then call as400Escape "SQL7001", f~qualified "is a logical file."
  f~require(job, "*OBJOPR *OBJMGT"); self~system~locks~need(job, f, "*EXCL"); if f~journal \== "" then call as400Escape "SQL0084", f~qualified "is journaled to" f~journal": ALTER TABLE of a journaled file is not modelled.  ENDJRNPF first."
  do d over f~dependents; if d~isA(.As400LogicalFile) then f~alone("altered"); end; lines = f~full~section(1); rest = text~subWord(4); was = f~rows; old = f~definition~fields; oldNames = .array~new; do x over old; oldNames~append(x~name); end; fresh = .directory~new
  do while rest \== ""
    verb = rest~word(1); rest = rest~subWord(2); if rest~word(1) == "COLUMN" then rest = rest~subWord(2); c = rest~word(1); at = 0; stop = 0
    do i = 1 to lines~items; if at > 0 & stop = 0 then if lines[i]~substr(17, 12) \= "" then stop = i; if lines[i]~substr(17, 1) == " " & lines[i]~substr(19, 10)~strip~upper == c then at = i; end; if at > 0 & stop = 0 then stop = lines~items + 1
    if verb == "DROP" | verb == "ALTER" then do; if at = 0 then call as400Escape "SQL0205", "Column" c "is not in" f~qualified"."; do k over f~definition~keys; if k~name~upper == c then call as400Escape "SQL0196", "Column" c "of" f~qualified "is part of its key."; end; end
    if verb == "DROP" then do
      if f~definition~fields~items = 1 then call as400Escape "SQL0195", "The last column of" f~qualified "cannot be dropped."; do i = stop - 1 to at by -1; lines~delete(i); end
      rest = rest~subWord(2); if wordPos(rest~word(1), "CASCADE RESTRICT") > 0 then rest = rest~subWord(2); iterate
    end
    /* the definition of the column goes to the next clause */
    m = as400SqlMasked(rest); stop2 = m~length + 1; do w over .array~of("ADD", "DROP", "ALTER"); q = as400SqlWordAt(m, w, c~length + 2); if q > 0 & q < stop2 then stop2 = q; end; item = rest~left(stop2 - 1)~strip; rest = rest~substr(stop2)~strip
    if verb == "ADD" then do
      if at > 0 then call as400Escape "SQL0612", "Column" c "is in" f~qualified "already."; if wordPos(c, "CONSTRAINT PRIMARY UNIQUE FOREIGN CHECK") > 0 then call as400Escape "SQL0084", "ALTER TABLE ADD" c "is not modelled."; d = as400ColumnsOf("CREATE TABLE X ("item")"); if d[2]~items > 0 then call as400Escape "SQL0084", "A new column as the key is not modelled."
      if was~items > 0 & \d[1][1]["ALWNULL"] & d[1][1]["DEFAULT"] == .nil then call as400Escape "SQL0193", "Column" c "is NOT NULL and has no DEFAULT, and" f~qualified "has records."; g = .As400PhysicalFile~fromTable("X", d[1], .array~new)~full; i = lines~items + 1; do k = lines~items to 1 by -1; if lines[k]~substr(17, 1) == "K" then i = k; end
      do k = 2 to g~items; if i > lines~items then lines~append(g[k]); else lines~insert(g[k], i - 1); i += 1; end; fresh[c] = .true
    end
    else if verb == "ALTER" then do
      if item~subWord(2, 3) \== "SET DATA TYPE" then call as400Escape "SQL0084", "ALTER COLUMN: SET DATA TYPE is modelled only."; d = as400ColumnsOf("CREATE TABLE X ("c item~subWord(5)")"); if f~takesNull(c) then nop; else d[1][1]["ALWNULL"] = .false; dft = f~sqlDefaults[c]; if dft \== .nil then if \as400IsNull(dft) then do; if d[1][1]["TYPE"] == "A" then d[1][1]["DEFAULT"] = as400Quoted(dft); else if dft~datatype("N") then d[1][1]["DEFAULT"] = dft; end
      g = .As400PhysicalFile~fromTable("X", d[1], .array~new)~full; do i = stop - 1 to at by -1; lines~delete(i); end; i = at; do k = 2 to g~items; if i > lines~items then lines~append(g[k]); else lines~insert(g[k], i - 1); i += 1; end
    end
    else call as400Escape "SQL0104", "'"verb"' is not valid in ALTER TABLE."
  end
  before = f~full~section(1); dds = f~dds; f~define(lines); rows = .array~new; defaults = f~defaults; signal on syntax name back
  do r over was; l = .array~new; i = 0
    do x over f~definition~fields; i += 1; k = oldNames~index(x~name); if fresh~hasIndex(x~name) | k == .nil then do; v = defaults[i]; if f~takesNull(x~name) & \f~sqlDefaults~hasIndex(x~name) then v = as400Null(x); end; else v = r[k]
      if as400IsNull(v) then v = as400Null(x); else if x~type \== "A" & \v~datatype("N") then call as400Escape "SQL0190", "The value '"v~strip("T")"' of column" x~name "is no number."; else if f~moments~hasIndex(x~name) then v = as400Assigned(v, f~moments[x~name], x~name); l~append(v); end; rows~append(l); end
  long = f~tooLong(rows); if long \== "" then do; id = "SQL0404"; if long~left(4) == "SQL0" then parse var long id ": " long; call as400Escape id, long; end; f~library~database~run("DROP TABLE" f~name); f~createTable; if rows~items > 0 then f~add(rows); signal off syntax; f~dds = lines; f~touched; job~complete("File" f~qualified "is altered."); return
back:
  c = condition("O"); f~define(before); f~dds = dds; if f~library~database~has(f~name) then f~library~database~run("DROP TABLE" f~name); f~createTable; if was~items > 0 then f~add(was); raise syntax 93.900 array(as400Caught(c))
::method inSteps private                   /* a query that needs files of QTEMP between (As400SqlWork.cls).  .false: none */
  use strict arg job, p
  text = as400Folded(p["SQL"]~strip~strip("T", ";")~strip); if wordPos(text~word(1), "SELECT WITH INSERT UPDATE DELETE") = 0 | p["CHANGES"] \== .nil | p["PLAIN"] \== .nil then return .false
  work = .As400SqlWork~new(job, self); signal on syntax name over; new = work~assigned(text); if new \== text then do; text = new; p["SQL"] = new; end; hard = self~isHard(text)
  if text~word(1) == "INSERT" then do      /* since v0.1-dev87: the answer of the query goes in as VALUES */
    new = work~insertion(text, .false, work~intoDates(text)); if new == .nil then do; if \hard then return .false; if self~plainly(job, text, p) then return .true; new = work~insertion(text, .true); if new == .nil then raise syntax 93.900 array(p["REFUSED"]); end; if new == "" then do; job~sqlAnswer = .As400SqlAnswer~changed(0); job~complete("0 rows are changed by INSERT."); end; else do; d = .directory~new; d["SQL"] = new; self~oneStatement(job, d); end; signal off syntax; work~done; return .true
  end
  if wordPos(text~word(1), "UPDATE DELETE") > 0 then do
    c = work~changes(text); if c == .nil then do; if \hard then do; work~done; return .false; end; if self~plainly(job, text, p) then do; work~done; return .true; end; c = work~changes(text, .true); if c == .nil then raise syntax 93.900 array(p["REFUSED"]); end; d = .directory~new; d["SQL"] = "DELETE FROM" c[4]; if text~word(1) == "UPDATE" then d["SQL"] = "UPDATE" c[4] "SET" c[5] "=" c[5]; d["CHANGES"] = c; self~oneStatement(job, d); signal off syntax; work~done; return .true
  end
  new = work~steps(text); if new == text then do; if \hard then return .false; if self~plainly(job, text, p) then do; work~done; return .true; end; new = work~related(text); if new == text then raise syntax 93.900 array(p["REFUSED"]); end; depth = 1; if p["DEPTH"] \== .nil then depth = p["DEPTH"] + 1; if depth > 60 then call as400Escape "SQL0101", "The statement is too complex: it did not come to an end in" depth "steps."
  d = .directory~new; d["SQL"] = new; d["DEPTH"] = depth; self~oneStatement(job, d); signal off syntax; work~done; return .true
over: c = condition("O"); work~done; raise syntax 93.900 array(as400Caught(c))
::method isHard private                    /* may the database refuse it where As400SqlWork~related helps? */
  use strict arg text
  m = as400SqlMasked(text); if m~pos("(SELECT ") > 0 then return .true; p = as400SqlWordAt(m, "CASE"); if p = 0 then p = m~pos("(CASE "); if p = 0 then return .false; return m~pos("CASE ", p + 5) > 0
::method plainly private                   /* the statement as it is.  .false: the database refuses it, and p["REFUSED"] says why */
  use strict arg job, text, p
  quiet = job~quiet; keep = job~sqlAnswer; signal on syntax; d = .directory~new; d["SQL"] = text; d["PLAIN"] = .true; self~oneStatement(job, d); return .true
syntax: p["REFUSED"] = as400Caught(condition("O")); job~quiet = quiet; job~sqlAnswer = keep; return .false
::method answer                            /* a query of a statement -> As400SqlAnswer */
  use strict arg job, query
  quiet = job~quiet; keep = job~sqlAnswer; job~quiet = .true; job~sqlAnswer = .nil; signal on syntax name over; d = .directory~new; d["SQL"] = query; self~oneStatement(job, d); signal off syntax
  a = job~sqlAnswer; job~quiet = quiet; job~sqlAnswer = keep; return a
over: c = condition("O"); job~quiet = quiet; job~sqlAnswer = keep; raise syntax 93.900 array(as400Caught(c))
::method setQuery private                  /* a UNION, EXCEPT or INTERSECT of queries.  .false: none */
  use strict arg job, p
  text = as400Folded(p["SQL"]~strip~strip("T", ";")~strip); if text~word(1) \== "SELECT" & text~left(1) \== "(" then return .false
  if text~pos(".*") > 0 then if as400SqlWordAt(as400SqlMasked(text), "ORDER") > 0 then text = .As400SqlWork~new(job, self)~stars(text)
  q = .As400SetQuery~new(text); if q~parts~items = 0 then return .false; quiet = job~quiet; answers = .array~new; signal on syntax name asBefore
  do t over q~parts; d = .directory~new; d["SQL"] = t; job~quiet = .true; job~sqlAnswer = .nil; self~oneStatement(job, d); a = job~sqlAnswer; answers~append(.array~of(a~columns, a~rows)); end
  signal off syntax; job~quiet = quiet; r = q~together(answers); job~sqlAnswer = .As400SqlAnswer~new(.true, r[1], r[2], -1); if quiet then return .true
  names = .array~new; i = 0; do c over r[1]; i += 1; names~append(c~label(i)); end; self~grid(job, names, r[2]); return .true
asBefore: c = condition("O"); job~quiet = quiet; raise syntax 93.900 array(as400Caught(c))
::method answerOf private                  /* the same as objects: what a program outside wants */
  use strict arg s, names, r
  c = as400Columns(s~text, s~known); if c == .nil then do; c = .array~new; do n over names; c~append(.As400SqlColumn~new(n, "VARCHAR", 256)); end; end
  return .As400SqlAnswer~query(c, r~rows, .false, r~columnNames)
::method sqlOfSystem private               /* CALL QSYS2.QCMDEXC('...') and the services of QSYS2.  .false: a statement about files */
  expose services
  use strict arg job, sql
  text = sql~strip~strip("T", ";")~strip; u = text~upper
  if u~word(1) == "CALL" then do
    parse var text . name "(" rest; name = name~upper~strip~translate(".", "/"); parse var name schema "." inner
    if schema == "QSYS2" & wordPos(inner, .As400Services~procedures) > 0 then do; rest = rest~strip; if rest~right(1) \== ")" then call as400Escape "SQL0104", "A bracket has no end."; if services~isA(.String) then services = .As400Services~new(self~system); services~procedure(job, inner, rest~left(rest~length - 1)); job~sqlAnswer = .As400SqlAnswer~changed(0); return .true; end
    if wordPos(name, "QSYS2.QCMDEXC QSYS.QCMDEXC QCMDEXC") = 0 then return .false
    rest = rest~strip; if rest~right(1) \== ")" then call as400Escape "SQL0104", "CALL QSYS2.QCMDEXC('command')."; rest = rest~left(rest~length - 1)~strip
    q = rest~lastPos("'"); if rest~left(1) \== "'" | q < 2 then call as400Escape "SQL0104", "The command stands in quotes."; after = rest~substr(q + 1)~strip; if after \== "" then if after~left(1) \== "," | \after~substr(2)~strip~datatype("N") then call as400Escape "SQL0104", "The command stands in quotes, and its length may follow."
    c = rest~substr(2, q - 2)~changeStr("''", "'"); if after \== "" then c = c~left(trunc(after~substr(2)))
    job~perform(c, job~user~limited); job~workList = .nil; job~sqlAnswer = .As400SqlAnswer~changed(0); return .true
  end
  if \.As400Services~concerns(text) then return .false
  if services~isA(.String) then services = .As400Services~new(self~system); a = services~answer(job, text)
  if job~quiet then do; job~sqlAnswer = a; return .true; end
  names = .array~new; do c over a~columns; names~append(c~name); end; self~grid(job, names, a~rows); return .true
::method namesOf private                   /* the columns as the statement has them; the database gives them without an order */
  use strict arg s, r
  if r~rows~items = 0 then do; c = as400Columns(s~text, s~known); if c \== .nil then do; out = .array~new; i = 0; do x over c; i += 1; out~append(x~label(i)); end; return out; end; if s~files~items = 0 then return .array~new; out = .array~new; do f over s~files[1]~definition~fields; out~append(f~name); end; return out; end
  if r~columnNames \== .nil then return r~columnNames~copy      /* the database says the order since nosqlserver v0.94-dev22 (v0.1-dev98) */
  all = r~rows[1]~values~allIndexes; text = s~text~upper; order = .array~new
  if text~word(2) == "*" & s~files~items > 0 then do f over s~files; do x over f~definition~fields; order~append(x~name); end; end
  out = .array~new
  do o over order; do n over all; if n~upper == o & \out~hasItem(n) then out~append(n); end; end
  rest = .array~new
  do n over all; if \out~hasItem(n) then do; at = text~pos(n~upper); if at = 0 then at = 99999; rest~append(at~right(6, "0") || n); end; end
  do x over rest~sort; out~append(x~substr(7)); end
  return out
/* programs */
::method compile
  use strict arg job, q, language, lines, text = "", replace = .false
  if language == "ibm-pli" then return self~compilePli(job, q, lines, text)
  signal on syntax name listing; x = .As400CicsTranslator~translate(language, lines, .As400CicsCopies~new(job)); pgm = .As400Program~new(q~name, text, language, lines); if x \== .nil then do; pgm = .As400Program~new(q~name, text, language, x[1]); pgm~cics = x[2]; pgm~cicsLines = x[3]; end
  unit = .As400CallUnit~new(job, pgm); ignore = unit~build                -- refused here: no object is made
  signal off syntax
  t = ""; d = unit~levelsOf(pgm); do n over d~allIndexes~sort; t = t || "0A"x || n d[n]; end; pgm~levels = t~substr(2)
  if replace then do; old = self~target(job, q)~find(q~name, "*PGM"); if old \== .nil then do; old~require(job, "*OBJEXIST"); self~system~locks~need(job, old, "*EXCL"); old~library~remove(old); end; end
  return self~place(job, q, pgm, text)
listing:                                                     -- the source with its numbers, and what is wrong with it
  c = condition("O"); m = as400Caught(c); l = .array~of("Compiler" language "for" q~string, ""); n = 0
  do x over lines; n += 1; l~append(n~right(6) x); end; l~append(""); l~append(m~string)
  f = self~system~library("QGPL")~find("QPRINT", "*OUTQ")~spool(q~name, job~string, l)
  raise syntax 93.900 array(.As400Message~new("*ESCAPE", m~id, m~text "The listing is spooled file" f~number"."))
::method do_crtclpgm
  use strict arg job, p
  self~compile(job, p["PGM"], "ibm-cl", self~sourceOf(job, p["SRCFILE"], p["SRCMBR"], p["PGM"]~name), p["TEXT"], .true)
::method do_crtcblpgm
  use strict arg job, p
  self~compile(job, p["PGM"], "ibm-cobol", self~sourceOf(job, p["SRCFILE"], p["SRCMBR"], p["PGM"]~name), p["TEXT"], .true)
::method do_crtbndcbl                      /* ILE COBOL: the same compiler, its own source file */
  use strict arg job, p
  self~do_crtcblpgm(job, p)
::method do_crtcicscbl
  use strict arg job, p
  self~do_crtcblpgm(job, p)
::method do_crtrpgpgm
  use strict arg job, p
  self~compile(job, p["PGM"], "ibm-rpg", self~sourceOf(job, p["SRCFILE"], p["SRCMBR"], p["PGM"]~name), p["TEXT"], .true)
::method do_crtbndrpg
  use strict arg job, p
  self~compile(job, p["PGM"], "ibm-rpgle", self~sourceOf(job, p["SRCFILE"], p["SRCMBR"], p["PGM"]~name), p["TEXT"], .true)
::method do_dltpgm
  use strict arg job, p
  self~delete(job, p["PGM"], "*PGM")
::method do_call
  use strict arg job, p
  o = self~find(job, p["PGM"], "*PGM")
  if o~isA(.As400Program) then do; if o~language == "ibm-cobol" then job~forget(o); job~call(o, p["PARM"]); return; end      /* COBOL: a CALL by command begins a run unit, with the storage as the program was made */
  a = p["PARM"]; if o~library~name == "QDB2TX" then do; o~require(job, "*OBJOPR *EXECUTE"); t = ""; do x over a; t = t x~text; end; self~system~textServices~program(job, o~name, t~strip); return; end
  if wordPos(o~name, "QWCRDTAA QMHQRDQD QMHRDQM") > 0 then call as400Escape "ALC0080", o~name "takes binary numbers: it is for programs. For a person:" word("DSPDTAARA QSYS2.DATA_QUEUE_INFO QSYS2.DATA_QUEUE_ENTRIES", wordPos(o~name, "QWCRDTAA QMHQRDQD QMHRDQM"))"."
  if o~name~abbrev("QUS") then call as400Escape "ALC0080", o~name "takes binary numbers: it is for programs. For a person: DSPOBJD, DMPOBJ, DLTUSRSPC, WRKOBJ."
  if o~name~abbrev("QP2") then do; self~pase(job, o~name, a); return; end
  n = word("1 3 2 2 2 1 1", max(1, wordPos(o~name, "QCMDEXC QSNDDTAQ QRCVDTAQ QCLRDTAQ AMQSPUT4 AMQSGET4 AMQSBCG4")))
  if a~items < n then call as400Escape "MCH0802", o~name "needs" n "parameters at least."
  select case o~name
    when "QCMDEXC" then job~perform(a[1]~text)
    when "QSNDDTAQ" then do; key = ""; if a[4] \== .nil then key = a[4]~text; job~locate(a[1]~text~strip, "*DTAQ", a[2]~text~strip, "*OBJOPR *ADD")~send(a[3]~text, key, job); end
    when "AMQSPUT4", "AMQSGET4", "AMQSBCG4" then do; t = ""; if a[2] \== .nil then t = a[2]~text; call as400MqSample job, o~name, a[1]~text~strip, t; end
    when "QCLRDTAQ" then job~locate(a[1]~text~strip, "*DTAQ", a[2]~text~strip, "*OBJOPR *READ")~clear
    otherwise do
      order = ""; key = ""; if a[4] \== .nil then do; order = a[3]~text; key = a[4]~text; end
      e = job~locate(a[1]~text~strip, "*DTAQ", a[2]~text~strip, "*OBJOPR *READ")~receive(order, key)
      if e == .nil then job~show("(no entry)"); else job~show(e~data)
    end
  end
/* ---- PASE (As400Pase.cls) ---- */
::method pase private                      /* CALL QP2SHELL PARM('/QOpenSys/usr/bin/sh' '-c' 'command'), or the path of a program and its arguments */
  expose system
  use strict arg job, name, a
  if name == "QP2TERM" then do
    if a~items > 0 then do; w = a[1]~text~strip; if a~items > 1 | wordPos(w~substr(w~lastPos("/") + 1), "sh ksh -sh") = 0 then call as400Escape "ALC0397", "QP2TERM runs the Korn shell here, and no other program: CALL QP2TERM."; end
    t = job~console; if t == .nil then t = .As400Terminal~new(job, system~pase); job~fill(t); job~console = t; t~again; return
  end
  if a~items = 0 then call as400Escape "MCH0802", name "needs the path of a program."
  q = "'"; line = ""; do x over a; line = line q || x~text~strip("T")~changeStr(q, q"\"q || q) || q; end
  r = system~pase~shell(job, line~strip); job~show(r[1])
  if r[2] \= 0 then call as400Escape "CPFB9C0", "The program of PASE ended with exit status" r[2]"."
/* data areas and queues */
::method do_crtdtaara
  use strict arg job, p
  n = p["LEN"]; length = word("32 15 1", wordPos(p["TYPE"], "*CHAR *DEC *LGL")); decimals = 0; if p["TYPE"] == "*DEC" then decimals = 5
  if n~items > 0 then do; length = n[1]~text; decimals = 0; end; if n~items > 1 then decimals = n[2]~text
  self~place(job, p["DTAARA"], .As400DataArea~new(p["DTAARA"]~name, "", p["TYPE"], length, decimals, p["VALUE"]), p["TEXT"])
::method do_chgdtaara
  use strict arg job, p
  a = p["DTAARA"]; if a[1]~text == "*LDA" then o = job~localData; else o = self~find(job, .As400Qualified~new(a[1]~text), "*DTAARA", "*OBJOPR *READ *UPD")
  self~system~locks~need(job, o, "*SHRUPD")
  if a~items = 1 then o~value = p["VALUE"]
  else do; s = .As400CommandReader~parts(a[2]~text~strip~strip("L", "(")~strip("T", ")")); if s~items \= 2 then call as400Escape "CPD0084", "A part of a data area is (NAME (FROM LENGTH))."; o~change(s[1], s[2], p["VALUE"]); end
  job~complete("Data area" o~qualified "is changed.")
::method do_dspdtaara
  use strict arg job, p
  if p["DTAARA"]~name == "*LDA" then job~show("*LDA '"job~localData~value~strip("T")"'"); else do; o = self~find(job, p["DTAARA"], "*DTAARA"); self~system~locks~need(job, o, "*SHRRD"); job~show(o~describe); end
::method do_dltdtaara
  use strict arg job, p
  self~delete(job, p["DTAARA"], "*DTAARA")
::method do_crtdtaq
  use strict arg job, p
  self~place(job, p["DTAQ"], .As400DataQueue~new(p["DTAQ"]~name, "", p["MAXLEN"], p["SEQ"], p["KEYLEN"], p["SENDERID"] == "*YES"), p["TEXT"])
::method do_dltusrspc
  use strict arg job, p
  self~delete(job, p["USRSPC"], "*USRSPC")
::method do_dmpobj                         /* 32 bytes in a line; lines that are the same as the one before are left out */
  use strict arg job, p
  s = self~find(job, p["OBJ"], "*USRSPC", "*USE"); l = .array~of("Dump of" s~qualified "*USRSPC," s~size "bytes"); was = ""; same = .false
  do i = 1 to s~size by 32; b = s~read(i, min(32, s~size - i + 1)); if b == was then do; if \same then l~append("          the same"); same = .true; iterate; end; was = b; same = .false; l~append((i - 1)~d2x(6)"  " || b~c2x~left(64) " *"fromEbcdic(b)~translate(copies(".", 32) || xrange("20"x, "7E"x) || copies(".", 129))"*"); end
  f = self~system~library("QGPL")~find("QPRINT", "*OUTQ")~spool("QPSRVDMP", job~string, l); job~complete("The dump is spooled file" f~number"."); 
::method do_dltdtaq
  use strict arg job, p
  self~delete(job, p["DTAQ"], "*DTAQ")
/* save files */
::method do_crtsavf
  use strict arg job, p
  self~place(job, p["FILE"], .As400SaveFile~new(p["FILE"]~name), p["TEXT"])
::method savf private
  use strict arg job, q, need
  f = self~find(job, q, "*FILE", need); if \f~isA(.As400SaveFile) then call as400Escape "CPF3782", f~qualified "is no save file; it is" f~attribute"."
  return f
::method do_clrsavf
  use strict arg job, p
  f = self~savf(job, p["FILE"], "*OBJOPR *DLT"); f~content = .array~new; job~complete("Save file" f~qualified "is empty.")
::method do_savlib
  use strict arg job, p
  self~saving(job, job~libraryNamed(p["LIB"]), "*ALL", "*ALL", p)
::method do_savobj
  use strict arg job, p
  q = p["OBJ"]; l = q~library; if l == "*LIBL" then l = p["LIB"]; if l == "" then call as400Escape "CPD0071", "SAVOBJ needs the library: LIB(NAME), or OBJ(LIB/NAME)."
  self~saving(job, job~libraryNamed(l), q~name, p["OBJTYPE"]~upper, p)
::method saving private                    /* *SAVSYS saves what one may not read; what is saved cannot be read either */
  expose system
  use strict arg job, l, name, type, p
  if l~name == "QSYS" | l == job~temporary then call as400Escape "CPF3785", "Library" l~name "is not saved."
  f = self~savf(job, p["SAVF"], "*OBJOPR *ADD"); if f~content~items > 0 & p["CLEAR"] == "*NONE" then call as400Escape "CPF3782", f~qualified "has something in it: CLRSAVF, or CLEAR(*ALL)."
  if f~content~items > 0 then f~require(job, "*DLT")
  if \job~has("*SAVSYS") then l~require(job, "*USE")
  a = .array~new; generic = name~right(1) == "*" & name~left(1) \== "*"; no = 0
  do o over l~objects(type)
    if o == f then iterate                                    /* not the save file itself */
    if \(name == "*ALL" | name == o~name | generic & o~name~abbrev(name~strip("T", "*"))) then iterate
    if system~locks~against(job, o, "*SHRNUP") \== .nil then do; no += 1; job~show(o~string "is not saved: job" system~locks~against(job, o, "*SHRNUP")[1] "has it in use."); iterate; end
    if \job~has("*SAVSYS") then if \job~rightsTo(o)~hasIndex("*OBJEXIST") then do; no += 1; job~show(o~string "is not saved: it needs *OBJEXIST or *SAVSYS."); iterate; end
    a~append(o)
  end
  if a~items = 0 then call as400Escape "CPF3770", "No object of" l~name "was saved" || copies(";" no "in use, or not yours to save", no > 0)"."
  f~save(l, a, system, job); job~complete(a~items "objects of" l~name "are saved in" f~qualified || copies("," no "are not", no > 0)".")
::method do_rstlib
  use strict arg job, p
  self~restoring(job, p, "*ALL", "*ALL")
::method do_rstobj
  use strict arg job, p
  self~restoring(job, p, p["OBJ"]~name, p["OBJTYPE"]~upper)
::method restoring private
  expose system
  use strict arg job, p, name, type
  f = self~savf(job, p["SAVF"], "*USE"); from = f~savedLibrary
  if p["SAVLIB"] \== from then call as400Escape "CPF3780", "In" f~qualified "is library" from", not" p["SAVLIB"]"."
  to = p["RSTLIB"]; if to == "*SAVLIB" then to = from
  if wordPos(to, "QSYS QTEMP") > 0 then call as400Escape "CPF3785", "Nothing is restored into" to"."
  l = system~library(to)
  if l == .nil then do; l = system~createLibrary(to, "Restored from" from); l~owner = job~user~ownerOfNew; job~show("Library" to "is created."); end
  if \job~has("*SAVSYS") then l~require(job, "*EXECUTE *ADD")
  a = .array~new; generic = name~right(1) == "*" & name~left(1) \== "*"
  do o over f~objects; if (name == "*ALL" | name == o[3] | generic & o[3]~abbrev(name~strip("T", "*"))) & (type == "*ALL" | type == o[2]) then a~append(o); end
  if a~items = 0 then call as400Escape "CPF3770", "No such object is in" f~qualified"."
  r = .As400Restore~new(job, l, from)~run(a)
  job~show(r~notes); do x over r~failed; job~show("NOT restored:" x); end
  t = r~done "objects are restored to" l~name || copies("," r~failed~items "are not", r~failed~items > 0)"."
  if r~failed~items > 0 then call as400Escape "CPF3773", t
  job~complete(t)
::method do_dspsavf
  use strict arg job, p
  f = self~savf(job, p["FILE"], "*USE"); job~show(f~describe); if f~content~items = 0 then return
  job~show("Object     Type      Attribute  Owner      Records")
  do o over f~objects; n = ""; if o[1]~upper == "AS400PHYSICALFILE" then n = o[5]~items; job~show(o[3]~left(10) o[2]~left(9) o[4]["ATTRIBUTE"]~left(10) o[4]["OWNER"]~left(10) n~right(7)); end
/* messages */
::method do_crtmsgq
  use strict arg job, p
  self~place(job, p["MSGQ"], .As400MessageQueue~new(p["MSGQ"]~name), p["TEXT"])
::method do_dltmsgq
  use strict arg job, p
  self~delete(job, p["MSGQ"], "*MSGQ")
::method do_clrmsgq
  use strict arg job, p
  self~find(job, p["MSGQ"], "*MSGQ", "*OBJOPR *READ *DLT")~clear; job~complete("The message queue is empty.")
::method do_sndmsg
  expose system
  use strict arg job, p
  if (p["TOUSR"] == "") = (p["TOMSGQ"] == .nil) then call as400Escape "CPF2469", "A message goes to TOUSR or to TOMSGQ: one of them."
  if p["TOUSR"] == "" then q = self~find(job, p["TOMSGQ"], "*MSGQ", "*ADD")
  else do; q = system~queueOf(p["TOUSR"]); q~require(job, "*ADD"); end
  m = .As400Message~new("*INFO", "", p["MSG"]); m~from = job~string; q~send(m)
::method do_dspmsg
  use strict arg job, p
  self~messageList(job, p)
::method messageList private               /* an inquiry is answered with option 2 and RPY(C) on the command line */
  expose system
  use strict arg job, p
  if p["MSGQ"] == .nil then do; q = system~queueOf(job~userName); q~require(job, "*OBJOPR *READ"); end; else q = self~find(job, p["MSGQ"], "*MSGQ", "*OBJOPR *READ")
  w = .As400WorkList~new("Messages of" q~qualified, "Nbr From and text", "(no messages)"); w~option(2, "Reply, with RPY(C) or RPY(D) below", "SNDRPY MSGNBR(&NBR) MSGQ(&MSGQ)")~option(5, "Display", "DSPMSGTXT MSGNBR(&NBR) MSGQ(&MSGQ)")
  n = 0
  do m over q~messages
    n += 1; t = ""; if m~job \== .nil then t = "(waits for a reply) "; if m~answer \== "" then t = "(replied" m~answer") "
    w~row(n~right(3) t || "From" m~from":" m~string, "NBR", n, "MSGQ", q~qualified)
  end
  job~work(w)
::method do_dspmsgtxt
  expose system
  use strict arg job, p
  if p["MSGQ"] == .nil then do; q = system~queueOf(job~userName); q~require(job, "*OBJOPR *READ"); end; else q = self~find(job, p["MSGQ"], "*MSGQ", "*OBJOPR *READ")
  m = q~messages[p["MSGNBR"]]; if m == .nil then call as400Escape "CPF2422", "There is no message" p["MSGNBR"] "in" q~qualified"."
  job~show("From:" m~from "  " m~at); job~show(m~type m~string); if m~answer \== "" then job~show("Reply:" m~answer)
/* output and jobs */
::method do_crtoutq
  use strict arg job, p
  self~place(job, p["OUTQ"], .As400OutputQueue~new(p["OUTQ"]~name), p["TEXT"])
::method do_dltoutq
  use strict arg job, p
  self~delete(job, p["OUTQ"], "*OUTQ")
::method do_wrkoutq
  expose system
  use strict arg job, p
  if p["OUTQ"]~name == "*ALL" then do                                           /* the queues themselves */
    w = .As400WorkList~new("Work with Output Queues", "Queue      Library    Files  Held  Pages  Writer", "(no queue that you may see)"); w~option(4, "Delete", "DLTOUTQ OUTQ(&Q)")~option(5, "Spooled files", "WRKOUTQ OUTQ(&Q)")~option(8, "Description", "DSPOBJD OBJ(&Q) OBJTYPE(*OUTQ)")
    do l over system~libraries; if \job~rightsTo(l)~hasIndex("*EXECUTE") then iterate; do q over l~objects("*OUTQ"); if \job~rightsTo(q)~hasIndex("*READ") then iterate
      h = 0; g = 0; do f over q~files; h += f~status == "HLD"; g += f~pages; end; w~row(q~name~left(10) l~name~left(10) q~files~items~right(5) h~right(5) g~right(6) " none: files stay here", "Q", q~qualified); end; end
    job~work(w); return
  end
  q = self~find(job, p["OUTQ"], "*OUTQ"); self~spoolList(job, "Work with Output Queue" q~qualified, .array~of(q), "*ALL", "*ALL")
::method do_wrksplf
  expose system
  use strict arg job, p
  u = p["USER"]; if u == "*CURRENT" then u = job~userName
  a = .array~new; do l over system~libraries; do q over l~objects("*OUTQ"); if job~rightsTo(l)~hasIndex("*EXECUTE") & job~rightsTo(q)~hasIndex("*READ") then a~append(q); end; end
  self~spoolList(job, "Work with Spooled Files", a, u, p["JOB"]~upper)
::method spoolList private
  use strict arg job, title, queues, user, whose
  w = .As400WorkList~new(title, "File       Number Pages  Status  Job", "(no spooled files)")
  w~option(3, "Hold", "HLDSPLF SPLNBR(&NBR) OUTQ(&OUTQ)")~option(4, "Delete", "DLTSPLF SPLNBR(&NBR) OUTQ(&OUTQ)")~option(5, "Display", "DSPSPLF SPLNBR(&NBR) OUTQ(&OUTQ)")~option(6, "Release", "RLSSPLF SPLNBR(&NBR) OUTQ(&OUTQ)")
  do q over queues
    do f over q~files
      parse value f~job with . "/" u "/" . ; if user \== "*ALL" & u \== user | whose \== "*ALL" & f~job \== whose then iterate
      w~row(f~name~left(10) f~number~right(6) f~pages~right(5) "" f~status~left(6) f~job, "NBR", f~number, "OUTQ", q~qualified)
    end
  end
  job~work(w)
::method spooledFile private               /* a person's own, or with *SPLCTL, or the owner of the queue */
  use strict arg job, q, n
  f = q~spooled(n); if f == .nil then call as400Escape "CPF3303", "There is no spooled file" n "in" q~qualified"."
  parse value f~job with "/" u "/"
  if u \== job~userName & q~owner \== job~userName then self~special(job, "The spooled file of" u, "*SPLCTL")
  return f
::method do_dspsplf
  use strict arg job, p
  do l over self~spooledFile(job, self~find(job, p["OUTQ"], "*OUTQ"), p["SPLNBR"])~lines; job~show(l~changeStr("0C"x, "")); end
::method do_dltsplf
  use strict arg job, p
  q = self~find(job, p["OUTQ"], "*OUTQ", "*CHANGE"); q~drop(self~spooledFile(job, q, p["SPLNBR"])); job~complete("The spooled file is deleted.")
::method do_hldsplf
  use strict arg job, p
  self~spooledFile(job, self~find(job, p["OUTQ"], "*OUTQ"), p["SPLNBR"])~status = "HLD"; job~complete("The spooled file is held.")
::method do_rlssplf
  use strict arg job, p
  self~spooledFile(job, self~find(job, p["OUTQ"], "*OUTQ"), p["SPLNBR"])~status = "RDY"; job~complete("The spooled file is ready.")
::method do_sbmjob
  expose system
  use strict arg job, p
  q = self~find(job, p["JOBQ"], "*JOBQ", "*OBJOPR *ADD"); name = p["JOB"]; if name == "*FIRST" then name = p["CMD"]~translate(" ", "()/'")~word(1)~upper~left(10)~strip
  ignore = .As400CommandReader~read(job, p["CMD"])            /* a command that is wrong is refused here, not in the night */
  at = ""; d = p["SCDDATE"]~upper; t = p["SCDTIME"]~upper
  if d \== "*CURRENT" | t \== "*CURRENT" then do; day = ""; if .As400Timing~DAYNAMES~wordPos(d) > 0 then do; day = d; d = "*NONE"; end; now = as400Now(); at = .As400Timing~given("*ONCE", d, day, t, "1", "*NONE", system~value("QDATFMT"), now)~after(now); if at == "" then call as400Escape "ALC0113", "Job not submitted: the date and time have passed already."; end
  jd = .nil; if p["JOBD"]~upper \== "*USRPRF" then jd = self~find(job, .As400Qualified~new(p["JOBD"]), "*JOBD")
  u = job~user; if p["USER"]~upper \== "*CURRENT" then do; u = system~user(p["USER"]); if u \== job~user then u~require(job, "*USE"); end
  b = system~newJob(name, u, "BATCH"); b~submitter = job~user; b~status = "JOBQ"; b~commandText = p["CMD"]; b~date = job~date; own = p["CURLIB"]~upper; if own == "*CURRENT" then b~currentLibrary = job~currentLibrary; else if own \== "*USRPRF" then b~currentLibrary = job~libraryNamed(own)
  b~localData~value = job~localData~value; b~switches = job~switches; if p["INLLIBL"] == "*CURRENT" then do; b~userList~empty; b~userList~appendAll(job~userList); end
  else if jd \== .nil then do; b~userList~empty; do n over jd~libraries~makeArray(" "); l = system~library(n); if l \== .nil then b~userList~append(l); end; end
  do l over b~userList~section(1)~~append(b~currentLibrary); if u \== job~user then if \u~rightsTo(l)~hasIndex("*EXECUTE") then do; b~end; b~status = "OUTQ"; call as400Escape "ALC0086", "Job not submitted:" u~name "has no authority to library" l~name "of this job's list. GRTOBJAUT, or INLLIBL(*JOBD) CURLIB(*USRPRF) for the list of" u~name"."; end; end
  if p["JOBPTY"] < 1 | p["JOBPTY"] > 9 then call as400Escape "CPD0084", "JOBPTY is 1 to 9."
  if at \== "" then b~startAt = at; if p["CPYENVVAR"] == "*YES" then do n over job~environment~allIndexes; b~environment[n] = job~environment[n]; end
  b~priority = p["JOBPTY"]; b~held = p["HOLD"] == "*YES"; b~asks = p["INQMSGRPY"] == "*RQD"
  q~put(b); job~complete("Job" b "is submitted to" q~qualified".")
::method do_wrkactjob
  expose system
  use strict arg job, p
  w = self~jobOptions(.As400WorkList~new("Work with Active Jobs", "Subsystem  Job        User       Number Type  Steps Status Program", "(no jobs)")); w~key("F11", "What they wait for", "WRKUSRJOB USER(*ALL) STATUS(*ACTIVE)"); in = .identityTable~new; do s over system~subsystems; do j over s~jobs; in[j] = s~name; end; end
  a = .array~new; do j over system~jobs; if wordPos(j~status, "ACTIVE MSGW") = 0 then iterate; s = in[j]; if s == .nil then s = ""; if j~kind == "INTER" & j~sitter \== .nil then s = "QINTER"; a~append(.array~of(s~left(10) || j~number, j, s)); end
  a~sortWith(.As400FirstItem~new)
  do x over a; j = x[2]; g = ""; if j~run \== .nil then g = "PGM-"j~run~program~name
    select; when j~inquiry \== .nil then t = "MSGW"; when j~held then t = "HLD"; when j~queueWait \== .nil then t = "DEQW"; when j == job then t = "RUN"; when j~kind == "INTER" then t = "DSPW"; otherwise t = "RUN"; end
    w~row(x[3]~left(10) j~name~left(10) j~userName~left(10) j~number~right(6, "0") word("INT BCH", 1 + (j~kind == "BATCH")) self~short(j~instructions)~right(6) t~left(6) g, "JOB", j~string); end
  job~work(w)
::method short private                     /* six places for a count */
  n = arg(1); if n < 1000000 then return n; if n < 1000000000 then return n % 1000"K"; return n % 1000000"M"
::method do_wrkmsgq
  expose system
  use strict arg job, p
  w = .As400WorkList~new("Work with Message Queues", "Queue      Library    Messages  Waiting  Text", "(no queue that you may see)"); w~option(4, "Delete", "DLTMSGQ MSGQ(&Q)")~option(5, "Messages", "DSPMSG MSGQ(&Q)")~option(8, "Description", "DSPOBJD OBJ(&Q) OBJTYPE(*MSGQ)")~option(9, "Clear", "CLRMSGQ MSGQ(&Q)")
  g = p["MSGQ"]; o = .directory~new; o["OBJ"] = g; o["OBJTYPE"] = "*MSGQ"
  do q over self~matching(job, o); if \job~rightsTo(q)~hasIndex("*READ") then iterate; h = 0; do m over q~messages; h += m~job \== .nil; end; w~row(q~name~left(10) q~library~name~left(10) q~messages~items~right(8) h~right(8) "" q~text~left(34), "Q", q~qualified); end
  job~work(w)
::method do_wrkusrjob
  use strict arg job, p
  u = p["USER"]; if u == "*" then u = job~userName
  self~jobList(job, "Work with User Jobs:" u p["STATUS"], u, p["STATUS"])
::method jobList private
  expose system
  use strict arg job, title, user, status, kind = "*ALL"
  w = self~jobOptions(.As400WorkList~new(title, "Job                          Type   Status  Program", "(no jobs)"))
  do j over system~jobs
    if kind \== "*ALL" & kind \== j~kind then iterate
    if user \== "*ALL" & j~userName \== user | status \== "*ALL" & status \== "*"j~status & \(status == "*ACTIVE" & j~status == "MSGW") then iterate
    t = ""; if j~held then t = "held"; if j~inquiry \== .nil then t = "asks the operator"; else if j~queueWait \== .nil then t = j~run~program~name "waits: *DTAQ" j~queueWait~queue~name; else if j~run \== .nil then t = j~run~program~name "waits at its screen"
    w~row(j~string~left(28) j~kind~left(6) j~status~left(7) t, "JOB", j~string)
  end
  job~work(w)
::method jobOptions private
  use strict arg w
  return w~option(3, "Hold", "HLDJOB JOB(&JOB)")~option(4, "End", "ENDJOB JOB(&JOB)")~option(5, "Display log", "DSPJOBLOG JOB(&JOB)")~option(6, "Release", "RLSJOB JOB(&JOB)")~option(8, "Spooled files", "WRKSPLF USER(*ALL) JOB(&JOB)")
::method controlled private                /* a job of one's own, or with *JOBCTL */
  expose system
  use strict arg job, n
  j = system~jobNamed(n); if j~userName \== job~userName then self~special(job, "Job" j, "*JOBCTL")
  return j
::method do_hldjob
  use strict arg job, p
  j = self~controlled(job, p["JOB"]); if j~status \== "JOBQ" then call as400Escape "CPF1317", "Job" j "is not in a job queue; it is" j~status"."
  j~held = .true; job~complete("Job" j "is held.")
::method do_rlsjob
  use strict arg job, p
  j = self~controlled(job, p["JOB"]); j~held = .false; job~complete("Job" j "is released.")
::method do_endjob
  expose system
  use strict arg job, p
  j = self~controlled(job, p["JOB"])
  select case j~status
    when "JOBQ" then do; do l over system~libraries; do q over l~objects("*JOBQ"); q~drop(j); end; end; j~end; end
    when "MSGW" then system~reply(j~inquiry, "C")
    when "ACTIVE" then do
      if j == job | j~run == .nil then call as400Escape "CPF1317", "Job" j "runs no program that could be ended."
      system~endedAtScreen(j)
    end
    otherwise call as400Escape "CPF1317", "Job" j "is" j~status"; ended are jobs in a job queue and jobs that wait for a reply."
  end
  job~complete("Job" j "is ended.")
::method do_hldjobq
  use strict arg job, p
  self~queueSwitch(job, p, .true, "held")
::method do_rlsjobq
  use strict arg job, p
  self~queueSwitch(job, p, .false, "released")
::method queueSwitch private
  use strict arg job, p, state, word
  q = job~locate(p["JOBQ"]~name, "*JOBQ", p["JOBQ"]~library, "*NONE"); if q~owner \== job~userName then self~special(job, "Job queue" q~qualified, "*JOBCTL")
  q~held = state; job~complete("Job queue" q~qualified "is" word".")
::method do_wrkjobq
  use strict arg job, p
  q = job~locate(p["JOBQ"]~name, "*JOBQ", p["JOBQ"]~library); t = ""; if q~held then t = "(held)"
  w = self~jobOptions(.As400WorkList~new("Work with Job Queue" q~qualified t, "Job                          Pty  Held  Command", strip("(no jobs)" t)))
  do j over q~jobs; w~row(j~string~left(28) j~priority~right(3) "" word("no yes", 1 + j~held)~left(5) j~commandText~left(34), "JOB", j~string); end
  job~work(w)
::method do_crtjobq
  use strict arg job, p
  self~place(job, p["JOBQ"], .As400JobQueue~new(p["JOBQ"]~name), p["TEXT"])
::method do_crtsbsd
  use strict arg job, p
  t = ""; do x over p["JOBQ"]; q = self~find(job, .As400Qualified~new(x~text), "*JOBQ"); t = t q~qualified; end
  if \p["MAXJOBS"]~datatype("W") | p["MAXJOBS"] < 1 then call as400Escape "CPD0084", "MAXJOBS is 1 or more."
  s = .As400Subsystem~new(p["SBSD"]~name, "", t~strip, p["MAXJOBS"]); s~active = .false; self~place(job, p["SBSD"], s, p["TEXT"])
::method do_strsbs
  use strict arg job, p
  self~subsystemSwitch(job, p["SBSD"], .true, "active")
::method do_endsbs
  use strict arg job, p
  self~subsystemSwitch(job, p["SBSD"], .false, "ended; jobs stay in its queues")
::method subsystemSwitch private
  use strict arg job, q, state, word
  self~special(job, "A subsystem", "*JOBCTL"); s = job~locate(q~name, "*SBSD", q~library, "*NONE"); s~active = state; job~complete("Subsystem" s~name "is" word".")
::method do_sndrpy                         /* the number is that of DSPMSG */
  expose system
  use strict arg job, p
  if p["MSGQ"] == .nil then q = system~operatorQueue; else q = self~find(job, p["MSGQ"], "*MSGQ", "*NONE")
  q~require(job, "*OBJOPR *READ *ADD"); m = q~messages[p["MSGNBR"]]; if m == .nil then call as400Escape "CPF2422", "There is no message" p["MSGNBR"] "in" q~qualified"."
  system~reply(m, p["RPY"]); job~complete("The reply is sent.")
/* overrides: the DD card of this platform */
::method do_ovrdbf
  use strict arg job, p
  f = self~table(job, p["TOFILE"]); job~override(p["FILE"], f, p["LVLCHK"] == "*YES"); job~complete("Programs of this job find" f~qualified "under the name" p["FILE"]".")
::method do_dltovr
  use strict arg job, p
  if p["FILE"] == "*ALL" then job~overrides~empty; else do; if job~overrides[p["FILE"]] == .nil then call as400Escape "CPF9841", "There is no override of" p["FILE"]"."; job~override(p["FILE"]); end
  job~complete("The override is deleted.")
::method do_dspovr
  use strict arg job, p
  if job~overrides~items = 0 then job~show("(no overrides)"); do n over job~overrides~allIndexes~sort; job~show(n "->" job~overrides[n]~qualified); end
::method do_dspjoblog
  expose system
  use strict arg job, p
  j = job; if p["JOB"] \== "*" then j = system~jobNamed(p["JOB"])
  if j \== job & j~user \== job~user then self~special(job, "The log of another user's job", "*JOBCTL")
  do m over j~log; if m~type == "*CMD" then job~show(">" m~text); else job~show("  " m~type~left(8) m~string); end
::method do_chgjob
  use strict arg job, p
  d = p["DATE"]; c = p["CCSID"]; if d == "" & c == "" then call as400Escape "CPD0071", "CHGJOB needs DATE or CCSID."
  if wordPos(c, "1200 1208 13488") > 0 then call as400Escape "ALC0093", "CCSID("c"): the code page of a job is always EBCDIC, never Unicode. A field of a file can have CCSID(1208)."
  if wordPos(c, "37 *HEX *USRPRF *SYSVAL") = 0 & c \== "" then call as400Escape "ALC0093", "CCSID("c"): the jobs here have code page 37."
  if d == "" then do; job~complete("The job has code page 37."); return; end
  if d~length \= 6 | \d~datatype("W") then call as400Escape "CPF1619", "DATE has six digits: month, day, year."
  job~date = d~right(2) || d~left(4); job~complete("The job date is changed.")
/* users and authority */
::method do_crtusrprf
  expose system
  use strict arg job, p
  self~special(job, "CRTUSRPRF", "*SECADM"); if p["CURLIB"] \== "" then ignore = job~libraryNamed(p["CURLIB"])
  self~noPassword(p); s = p["SPCAUT"]~upper; if s == "*NONE" then s = ""; if s == "*USRCLS" then s = .As400UserProfile~specialsOf(p["USRCLS"])
  do w over s~makeArray(" "); if w \== "" then self~special(job, "To give" w, w); end        /* nobody gives what he has not */
  if p["GRPPRF"] \== "*NONE" then system~user(p["GRPPRF"])~require(job, "*OBJMGT *OBJOPR *READ")
  if p["OWNER"] == "*GRPPRF" & p["GRPPRF"] == "*NONE" then call as400Escape "CPD0084", "OWNER(*GRPPRF) needs a group profile."
  i = ""; if p["INLPGM"] \== .nil then if p["INLPGM"]~name \== "*NONE" then i = p["INLPGM"]~string
  d = self~find(job, p["JOBD"], "*JOBD")
  u = system~createUser(p["USRPRF"], p["TEXT"], s, p["CURLIB"], i); u~owner = job~user~ownerOfNew
  if p["GRPPRF"] \== "*NONE" then u~group = p["GRPPRF"]
  u~ownerIsGroup = p["OWNER"] == "*GRPPRF"; u~limited = p["LMTCPB"] == "*YES"; u~initialMenu = p["INLMNU"]; u~jobDescription = d~qualified
  u~signsOn = p["PASSWORD"]~upper \== "*NONE"; u~userClass = p["USRCLS"]; u~enabled = p["STATUS"] == "*ENABLED"; job~complete("User profile" u~name "is created.")
::method do_chgusrprf
  expose system
  use strict arg job, p
  self~special(job, "CHGUSRPRF", "*SECADM"); u = system~user(p["USRPRF"]); u~require(job, "*OBJMGT")
  if p["STATUS"] == "*DISABLED" & u~name == "QSECOFR" then call as400Escape "CPF2215", "QSECOFR stays enabled here: somebody has to be able to come in."
  self~noPassword(p); w = p["PASSWORD"]~upper; if w == "*NONE" & u~name == "QSECOFR" then call as400Escape "CPF2215", "QSECOFR keeps its password here: somebody has to be able to come in."
  s = p["SPCAUT"]~upper; if s == "*USRCLS" then do; c = p["USRCLS"]; if c == "*SAME" then c = u~userClass; s = .As400UserProfile~specialsOf(c); end; if s == "*NONE" then s = ""
  if s \== "*SAME" then do
    do x over s~makeArray(" "); if x \== "" then do; if wordPos(x, u~SPECIALS) = 0 then call as400Escape "CPD0084", x "is no special authority:" u~SPECIALS"."; if u~special~wordPos(x) = 0 then self~special(job, "To give" x, x); end; end
    if u~name == "QSECOFR" & s~space \== u~special then call as400Escape "CPF2215", "QSECOFR keeps its special authorities here."; end
  l = p["CURLIB"]~upper; if l \== "*SAME" then ignore = job~libraryNamed(l); g = p["GRPPRF"]~upper; if wordPos(g, "*SAME *NONE") = 0 then system~user(g)~require(job, "*OBJMGT *OBJOPR *READ"); if g == u~name then call as400Escape "CPD0084", "A profile is not its own group."
  d = p["JOBD"]~upper; if d \== "*SAME" then d = self~find(job, .As400Qualified~new(d), "*JOBD")~qualified; n = p["INLPGM"]~upper; if n \== "*SAME" then if n == "*NONE" then n = ""; else n = .As400Qualified~new(n)~string
  if w \== "*SAME" then u~signsOn = w \== "*NONE"; if s \== "*SAME" then u~special = s~space; if p["USRCLS"] \== "*SAME" then u~userClass = p["USRCLS"]; if l \== "*SAME" then u~currentLibrary = l; if n \== "*SAME" then u~initialProgram = n
  if p["INLMNU"]~upper \== "*SAME" then u~initialMenu = p["INLMNU"]~upper; if g == "*NONE" then do; u~group = ""; u~ownerIsGroup = .false; end; else if g \== "*SAME" then u~group = g; if d \== "*SAME" then u~jobDescription = d; if p["TEXT"] \== "" then u~text = p["TEXT"]
  if p["STATUS"] \== "*SAME" then u~enabled = p["STATUS"] == "*ENABLED"
  if p["LMTCPB"] \== "*SAME" then u~limited = p["LMTCPB"] == "*YES"; u~touched
  job~complete("User profile" u~name "is changed.")
::method noPassword private                 /* none is taken, and none is repeated in the message */
  use strict arg p
  if wordPos(p["PASSWORD"]~upper, "*NONE *HOST *SAME") = 0 then call as400Escape "ALC0083", "This platform keeps no passwords, and what was typed is kept nowhere: the host has them, in its directory. PASSWORD(*NONE) is for a profile that nobody signs on with, PASSWORD(*HOST) for the others."
  if wordPos(p["PWDEXPITV"]~upper, "*SYSVAL *SAME") = 0 | p["PWDEXP"] == "*YES" then call as400Escape "ALC0083", "When a password expires is said where it is kept: in the directory of the host, not here."
::method do_prtusrprf                      /* who may do what, and what is worth a look */
  expose system
  use strict arg job, p
  if \job~has("*SECADM") then self~special(job, "PRTUSRPRF", "*AUDIT"); out = .array~of("User profiles:" system~name "  " date("I") time("N"), "", "Profile    Group      Class    Signs on  Limited  Special authorities")
  do u over system~qsys~objects("*USRPRF")
    s = u~special; g = u~groupProfile; if g \== .nil then do w over g~special~makeArray(" "); if w \== "" & s~wordPos(w) = 0 then s = s w; end; s = s~strip; t = s; if t == "" then t = "*NONE"
    out~append(u~name~left(10) word(u~group "*NONE", 1)~left(10) u~userClass~left(8) word("disabled no yes", 1 + u~enabled + (u~enabled & u~signsOn))~left(9) word("no yes", 1 + u~limited)~left(8) t)
    if u~name \== "QSECOFR" then do; h = ""; do w over .array~of("*ALLOBJ", "*SECADM", "*SERVICE"); if s~wordPos(w) > 0 then h = h w; end
      if h \== "" then do; t = "holds" h~strip "at all times"; if \u~signsOn | \u~enabled then t = t", and jobs can run under it without anybody signing on"; out~append("  LOOK:" t"."); end; end
    if u~public \== "*EXCLUDE" then out~append("  LOOK: *PUBLIC has" u~public "to this profile: everybody may submit jobs as" u~name".")
  end
  f = system~library("QGPL")~find("QPRINT", "*OUTQ")~spool("QPSECUSR", job~string, out); job~complete("Spooled file QPSECUSR number" f~number "is made.")
::method do_dltusrprf
  expose system
  use strict arg job, p
  self~special(job, "DLTUSRPRF", "*SECADM"); if wordPos(p["USRPRF"], "QSECOFR" job~userName) > 0 then call as400Escape "CPF2215", p["USRPRF"] "cannot be deleted here."
  u = system~user(p["USRPRF"]); u~require(job, "*OBJEXIST"); q = system~queueOf(u~name)
  do l over system~libraries; do o over l~objects; if o~owner == u~name & o \== q then call as400Escape "CPF2215", u~name "owns" o~string", and more perhaps."; end; end
  do o over system~qsys~objects("*USRPRF"); if o~group == u~name then call as400Escape "CPF2215", u~name "is the group of" o~name"."; end
  do l over system~libraries; do o over l~objects; o~authorities~remove(u~name); end; end    /* its name may come again */
  q~library~remove(q); u~library~remove(u); job~complete("User profile" u~name "is deleted.")
::method managed private                   /* *OBJMGT, or more */
  use strict arg job, p, need = "*OBJMGT"
  return self~find(job, p["OBJ"], .As400Types~must(p["OBJTYPE"]), need)
::method giving private                    /* nobody gives a right that he has not himself */
  use strict arg job, o, words
  have = job~rightsTo(o)
  do r over as400RightsOf(words); if \have~hasIndex(r) then call as400Escape "CPF2292", job~userName "has not" r "to" o~qualified "and cannot give it."; end
::method do_grtobjaut
  expose system
  use strict arg job, p
  o = self~managed(job, p); if o~type == "*AUTL" then call as400Escape "CPF2292", "Entries of an authorization list are made with ADDAUTLE."
  if p["AUTL"] \== "" then do                                            /* the object is secured by a list from now on */
    if \p["GIVEN.USER"] & \p["GIVEN.AUT"] then do; if o~owner \== job~userName then self~special(job, "GRTOBJAUT AUTL"); l = job~locate(p["AUTL"], "*AUTL", "QSYS"); o~list = l~name; job~complete(o~qualified "is secured by" l~name"."); return; end
    call as400Escape "CPD0084", "GRTOBJAUT takes AUTL, or USER and AUT."
  end
  if p["USER"] == "" then call as400Escape "CPD0071", "GRTOBJAUT needs USER, or AUTL."
  if p["USER"] \== "*PUBLIC" then ignore = system~user(p["USER"])
  if p["AUT"]~upper == "*AUTL" then do; if p["USER"] \== "*PUBLIC" | o~list == "" then call as400Escape "CPD0084", "AUT(*AUTL) is for *PUBLIC of an object that an authorization list secures."; end
  else self~giving(job, o, p["AUT"])
  o~grant(p["USER"], p["AUT"]); job~complete(p["USER"] "has" as400Rights(p["AUT"]) "to" o~qualified".")
::method do_rvkobjaut
  use strict arg job, p
  o = self~managed(job, p); o~revoke(p["USER"]); job~complete(p["USER"] "has no authority of its own to" o~qualified".")
::method do_crtautl
  expose system
  use strict arg job, p
  l = .As400AuthorizationList~new(p["AUTL"], p["TEXT"]); l~owner = job~user~ownerOfNew; l~grant("*PUBLIC", p["AUT"]); system~qsys~add(l)
  job~complete("Authorization list" l~name "is created.")
::method do_addautle
  expose system
  use strict arg job, p
  l = job~locate(p["AUTL"], "*AUTL", "QSYS", "*OBJMGT"); if p["USER"] \== "*PUBLIC" then ignore = system~user(p["USER"])
  self~giving(job, l, p["AUT"]); l~grant(p["USER"], p["AUT"]); job~complete(p["USER"] "has" as400Rights(p["AUT"]) "by" l~name".")
::method do_rmvautle
  use strict arg job, p
  l = job~locate(p["AUTL"], "*AUTL", "QSYS", "*OBJMGT"); l~revoke(p["USER"]); job~complete(p["USER"] "is off the list" l~name".")
::method do_dspautl
  use strict arg job, p
  l = job~locate(p["AUTL"], "*AUTL", "QSYS"); job~show(l~describe)
  do u over l~authorities~allIndexes~sort; job~show("  " u~left(10) l~authorities[u]); end
::method do_dltautl
  expose system
  use strict arg job, p
  l = job~locate(p["AUTL"], "*AUTL", "QSYS", "*OBJEXIST")
  do x over system~libraries; do o over x~objects; if o~list == l~name then call as400Escape "CPF2289", l~name "secures" o~string", and more perhaps."; end; end
  system~qsys~remove(l); job~complete("Authorization list" l~name "is deleted.")
::method do_dspobjaut
  use strict arg job, p
  o = self~managed(job, p); job~show(o~string); job~show("  " o~owner~left(10) "*ALL (owner)")
  do u over o~authorities~allIndexes~sort; job~show("  " u~left(10) o~authorities[u]); end
  if o~list \== "" then job~show("  " "*AUTL"~left(10) o~list)
  job~show("  " "*PUBLIC"~left(10) o~public)
::method do_chgobjown                      /* a new owner has to be one that this user may give things to */
  expose system
  use strict arg job, p
  o = self~managed(job, p, "*OBJEXIST"); u = system~user(p["NEWOWN"])
  if u~rightsTo(u)~items > 0 & u~name \== job~userName then u~require(job, "*ADD")
  if o~isA(.As400Program) then if o~adopts then do; self~special(job, "A new owner for a program that adopts"); self~special(job, "A new owner for a program that adopts", "*SECADM"); end
  o~owner = u~name; job~complete(o~qualified "belongs to" o~owner".")
::method do_chgpgm                         /* only the owner decides that his authority is lent */
  use strict arg job, p
  o = self~find(job, p["PGM"], "*PGM", "*OBJMGT"); if o~isA(.As400SystemProgram) then call as400Escape "CPF2292", o~qualified "belongs to the system."
  if o~owner \== job~userName then do; self~special(job, "CHGPGM USRPRF for" o~owner); self~special(job, "CHGPGM USRPRF for" o~owner, "*SECADM"); end
  o~adopts = p["USRPRF"] == "*OWNER"; job~complete(o~qualified "runs with the authority of" word("its_user its_user_and_its_owner", 1 + o~adopts)~translate(" ", "_")".")
/* job descriptions, message files */
::method do_crtjobd
  use strict arg job, p
  t = ""; do x over p["INLLIBL"]; ignore = job~libraryNamed(x~text); t = t x~text; end
  self~place(job, p["JOBD"], .As400JobDescription~new(p["JOBD"]~name, "", t~strip), p["TEXT"])
::method do_dltjobd
  use strict arg job, p
  self~delete(job, p["JOBD"], "*JOBD")
::method do_crtmsgf
  use strict arg job, p
  self~place(job, p["MSGF"], .As400MessageFile~new(p["MSGF"]~name), p["TEXT"])
::method do_dltmsgf
  use strict arg job, p
  self~delete(job, p["MSGF"], "*MSGF")
::method do_addmsgd
  use strict arg job, p
  t = ""; do x over p["FMT"]; t = t x~text; end
  self~find(job, p["MSGF"], "*MSGF", "*OBJOPR *ADD")~put(p["MSGID"], p["MSG"], t~strip); job~complete("Message" p["MSGID"]~upper "is added.")
::method do_dspmsgd
  use strict arg job, p
  f = self~find(job, p["MSGF"], "*MSGF")
  do i over f~identifiers; if p["RANGE"]~upper == "*ALL" | p["RANGE"]~upper == i then job~show(i f~message(i)); end
::method do_sndusrmsg
  expose system
  use strict arg job, p
  t = self~find(job, p["MSGF"], "*MSGF")~message(p["MSGID"], p["MSGDTA"])
  m = .As400Message~new("*INFO", p["MSGID"]~upper, t, p["MSGDTA"]); m~from = job~string; system~queueOf(p["TOUSR"])~send(m)
/* objects */
::method do_dspobjd
  use strict arg job, p
  do o over self~matching(job, p); job~show(o~describe); job~show("MI type  . . :" .As400Types~code(o~type)); end
::method do_wrkobj
  use strict arg job, p
  w = .As400WorkList~new("Work with Objects" p["OBJ"], "Object     Type      Library    Attribute  Text")
  w~option(4, "Delete", "&DELETE")~option(5, "Display", "&DISPLAY")~option(7, "Rename", "RNMOBJ OBJ(&OBJ) OBJTYPE(&TYPE)")~option(8, "Description", "DSPOBJD OBJ(&OBJ) OBJTYPE(&TYPE)")~option(9, "Save, SAVF() below", "SAVOBJ OBJ(&OBJ) OBJTYPE(&TYPE)")~option(11, "Move", "MOVOBJ OBJ(&OBJ) OBJTYPE(&TYPE)")~option(13, "Authority", "DSPOBJAUT OBJ(&OBJ) OBJTYPE(&TYPE)")~option(16, "Call", "CALL PGM(&OBJ)")
  do o over self~matching(job, p)
    n = o~qualified; if o~library~library == .nil then n = "QTEMP/"o~name
    w~row(o~name~left(10) o~type~left(9) o~library~name~left(10) o~attribute~left(10) o~text~left(30), "OBJ", n, "TYPE", o~type, "DELETE", self~verbFor(o, n, "D"), "DISPLAY", self~verbFor(o, n, "S"))
  end
  job~work(w)
::constant VERBS "*LIB:DLTLIB:DSPLIB:LIB *FILE:DLTF:DSPPFM:FILE *PGM:DLTPGM:DSPPGMREF:PGM *DTAARA:DLTDTAARA:DSPDTAARA:DTAARA *DTAQ:DLTDTAQ::DTAQ *MSGQ:DLTMSGQ:DSPMSG:MSGQ *MSGF:DLTMSGF:DSPMSGD RANGE(*ALL):MSGF *OUTQ:DLTOUTQ:WRKOUTQ:OUTQ *JOBQ::WRKJOBQ:JOBQ *JOBD:DLTJOBD::JOBD *USRPRF:DLTUSRPRF::USRPRF *AUTL:DLTAUTL:DSPAUTL:AUTL *MENU:DLTMNU:GO:MENU *CMD::DSPCMD:CMD *LIND:DLTLIND::LIND *JRN:DLTJRN:DSPJRN:JRN *JRNRCV:DLTJRNRCV::JRNRCV *SBSD:::SBSD"
::method verbFor private                   /* each type has its own command to delete and to display */
  use strict arg o, n, which
  parse value " "self~VERBS with (" "o~type":") d ":" s ":" k " " .
  if o~type == "*MSGF" then do; s = "DSPMSGD RANGE(*ALL)"; k = "MSGF"; end
  if wordPos(o~type, "*LIB *USRPRF *AUTL *LIND") > 0 then n = o~name
  if o~type == "*FILE" then if o~attribute == "DSPF" then s = "DSPFFD"; if o~type == "*FILE" & o~attribute == "SAVF" then s = "DSPSAVF"
  v = d; if which == "S" then v = s
  if v == "" then if which == "S" then return "DSPOBJD OBJ("n") OBJTYPE("o~type")"; else return ""
  return v k"("n")"
::method do_wrklib
  expose system
  use strict arg job, p
  w = .As400WorkList~new("Work with Libraries", "Library    Type       Text")
  w~option(4, "Delete", "DLTLIB LIB(&LIB)")~option(5, "Display", "DSPLIB LIB(&LIB)")~option(8, "Description", "DSPOBJD OBJ(QSYS/&LIB) OBJTYPE(*LIB)")~option(9, "Save, SAVF() below", "SAVLIB LIB(&LIB)")~option(10, "Restore, SAVF() below", "RSTLIB SAVLIB(&LIB)")~option(12, "Work with objects", "WRKOBJ OBJ(&LIB/*ALL)")~option(13, "Authority", "DSPOBJAUT OBJ(QSYS/&LIB) OBJTYPE(*LIB)")
  n = p["LIB"]~upper; do l over system~libraries
    if n \== "*ALL" & n \== l~name & \(n~right(1) == "*" & l~name~abbrev(n~strip("T", "*"))) then iterate
    if job~rightsTo(l)~items > 0 then w~row(l~name~left(10) l~attribute~left(10) l~text~left(50), "LIB", l~name)
  end
  job~work(w)
::method matching private                  /* NAME, NAM* or *ALL, in a library, on the list, or everywhere */
  use strict arg job, p
  q = p["OBJ"]; type = .As400Types~must(p["OBJTYPE"]); libs = job~libraryList
  if q~library == "*ALL" then libs = self~system~libraries; else if q~library \== "*LIBL" then libs = .array~of(job~libraryNamed(q~library))
  out = .array~new; n = q~name; generic = n~right(1) == "*" & n~left(1) \== "*"
  do l over libs
    if \job~rightsTo(l)~hasIndex("*EXECUTE") then iterate
    do o over l~objects(type)
      if n == "*ALL" | n == o~name | generic & o~name~left(n~length - 1) == n~left(n~length - 1) then if job~rightsTo(o)~items > 0 then out~append(o)
    end
  end
  if out~items = 0 then call as400Escape "CPF9801", "There is no" q~name "type" type "in" q~library"."
  return out
::method do_chkobj
  use strict arg job, p
  o = self~find(job, p["OBJ"], .As400Types~must(p["OBJTYPE"]), p["AUT"]~upper); m = p["MBR"]~upper; if m == "*NONE" then return
  if \o~isA(.As400SourceFile) & \o~isA(.As400PhysicalFile) then call as400Escape "CPD0084", "MBR is for a database file, and" o~qualified "is" o~type"."
  if o~isA(.As400SourceFile) then do; if m == "*FIRST" then there = o~members~items > 0; else there = o~member(m) \== .nil; end; else there = m == "*FIRST" | m == o~name
  if \there then call as400Escape "CPF9815", "Member" m "of" o~qualified "is not there."
::method stays private
  use strict arg o
  if wordPos(o~type, "*JRN *JRNRCV *FLR *DOC") > 0 then call as400Escape "CPF2193", o "stays where it is, with its name."
::method do_movobj
  use strict arg job, p
  o = self~managed(job, p); l = job~libraryNamed(p["TOLIB"]); l~require(job, "*EXECUTE *ADD")
  if o~isA(.As400Library) | o~isA(.As400UserProfile) then call as400Escape "CPF2193", o~type "cannot be moved."
  self~stays(o); if l~find(o~name, o~type) \== .nil then call as400Escape "CPF2112", "There is" o~name o~type "in" l~name "already."
  self~system~locks~need(job, o, "*EXCL"); t = o~qualified; self~shift(o, l, o~name); job~complete(t "is now" o~qualified".")
::method do_rnmobj
  use strict arg job, p
  o = self~managed(job, p); if o~isA(.As400Library) | o~isA(.As400UserProfile) then call as400Escape "CPF2132", o~type "cannot be renamed here."
  self~stays(o); if o~library~find(p["NEWOBJ"], o~type) \== .nil then call as400Escape "CPF2112", "There is" p["NEWOBJ"] o~type "in" o~library~name "already."
  self~system~locks~need(job, o, "*EXCL"); t = o~qualified; self~shift(o, o~library, p["NEWOBJ"]); job~complete(t "is now" o~qualified".")
::method shift private                     /* a file takes its table along: new table, rows, then the old one goes */
  use strict arg o, l, name
  if o~isA(.As400PhysicalFile) then o~alone("moved or renamed")
  if o~isA(.As400PhysicalFile) & \o~isA(.As400LogicalFile) then do
    if o~flat & name \== o~name then call as400Escape "CPF2132", o~qualified "has its name as its field; it cannot be renamed here."
    new = .As400PhysicalFile~new(name); d = o~state; new~restore(d); new~journal = ""; rows = o~rows; l~add(new); new~createTable
    new~add(rows); d = o~state; new~restore(d); o~library~remove(o); o~library = l; o~name = name; return
  end
  o~library~release(o); o~name = name; l~add(o)
::method do_dspcmd
  use strict arg job, p
  job~show(self~find(job, p["CMD"], "*CMD")~describe)
/* the system */
::method do_dspsysval
  expose system
  use strict arg job, p
  job~show(p["SYSVAL"] "=" system~value(p["SYSVAL"]))
/* for programs: a value into a variable */
::method do_rtvdtaara
  use strict arg job, p
  a = p["DTAARA"]; if a[1]~text == "*LDA" then o = job~localData; else do; o = self~find(job, .As400Qualified~new(a[1]~text), "*DTAARA"); self~system~locks~need(job, o, "*SHRRD"); end
  v = o~value; if a~items > 1 then do; s = self~partsOf(a[2]~text~strip~strip("L", "(")~strip("T", ")")); if s~items \= 2 then call as400Escape "CPD0084", "A part of a data area is (NAME (FROM LENGTH))."; if \s[1]~datatype("W") | \s[2]~datatype("W") then call as400Escape "CPD0084", "A part of a data area has numbers."; if s[1] < 1 | s[2] < 1 then call as400Escape "CPD0084", "A part of a data area begins at 1."; v = v~string~substr(s[1], s[2]); end
  job~giveBack("RTNVAR", v)
::method do_rtvsysval
  use strict arg job, p
  job~giveBack("RTNVAR", self~system~value(p["SYSVAL"]))
::method do_rtvjoba
  use strict arg job, p
  job~giveBack("JOB", job~name); job~giveBack("USER", job~userName); job~giveBack("CURUSER", job~userName); job~giveBack("NBR", job~number); job~giveBack("CURLIB", job~currentLibrary~name); job~giveBack("TYPE", job~kind == "INTER")
::method do_rcvdtaq                        /* the text of the first entry; nothing when it is empty */
  use strict arg job, p
  e = self~find(job, p["DTAQ"], "*DTAQ", "*OBJOPR *READ")~receive("", ""); n = 0; if e \== .nil then do; job~giveBack("DATA", e~data); n = e~data~length; end; job~giveBack("LEN", n)
::method do_snddtaq
  use strict arg job, p
  self~find(job, p["DTAQ"], "*DTAQ", "*OBJOPR *ADD")~send(p["DATA"], "", job)
::method do_chgsysval
  expose system
  use strict arg job, p
  self~special(job, "CHGSYSVAL"); self~special(job, "CHGSYSVAL", "*SECADM"); system~setValue(p["SYSVAL"], p["VALUE"], job); job~complete("System value" p["SYSVAL"] "is changed.")
::method do_go
  use strict arg job, p
  job~goTo = self~find(job, p["MENU"], "*MENU")
::method do_dltmnu
  use strict arg job, p
  if job~locate(p["MENU"]~name, "*MENU", p["MENU"]~library)~attribute == "SYS" then call as400Escape "CPF2105", p["MENU"]~name "belongs to the system."
  self~delete(job, p["MENU"], "*MENU")
::method do_dsphlp
  use strict arg job, p
  s = .stream~new(filespec("location", .context~package~name)"help.txt"); job~show(s~arrayIn); s~close
::method readCommand private               /* a command that is wrong is refused when it is given, not in the night */
  use strict arg job, text
  return .As400CommandReader~read(job, text)
::method do_signoff
  use strict arg job, p
  job~signedOff = .true; job~show("Signed off.")
::method do_dsplog
  expose system
  use strict arg job, p
  period = self~textsIn(p["PERIOD"]); if period~items > 0 then if period[1]~left(1) \== "(" then period = .array~of(period~makeString("L", " "));      /* one pair of brackets is gone when it stands alone */ if period~items > 2 then call as400Escape "CPD0084", "PERIOD is ((TIME DATE) (TIME DATE))."
  from = date("I") "00:00:00"; to = "9999-12-31 23:59:59"; form = system~value("QDATFMT")
  do i = 1 to period~items; t = period[i]; if t~left(1) == "(" then t = t~strip("L", "(")~strip("T", ")"); w = moment(self, t~strip, i, form); if i = 1 then from = w; else to = w; end
  jobs = self~textsIn(p["JOB"]); if jobs~items = 1 then if jobs[1]~upper == "*NONE" then jobs = .array~new; ids = self~textsIn(p["MSGID"]); if ids~items = 1 then if ids[1]~upper == "*ALL" then ids = .array~new; lines = .array~new
  do e over system~qhst~entries
    if e~at < from | e~at > to then iterate
    if jobs~items > 0 then do; yes = .false; do x over jobs; if e~concerns(x) then yes = .true; end; if \yes then iterate; end
    if ids~items > 0 then do; yes = .false; do x over ids; if e~hasId(x) then yes = .true; end; if yes == (p["MSGIDSLT"] == "*OMIT") then iterate; end
    lines~append(e~at e~id~left(7) e~from~left(28) e~text)
  end
  if lines~items = 0 then call as400Escape "CPF2447", "The history log has no messages for that."
  if p["OUTPUT"] == "*PRINT" then do; f = system~library("QGPL")~find("QPRINT", "*OUTQ")~spool("QPDSPLOG", job~string, lines); job~complete("The history log is spooled file" f~number"."); return; end
  job~show(lines)
::method textsIn private                   /* the texts of a list, which may be missing */
  use strict arg l
  o = .array~new; if l == .nil then return o; if l~isA(.String) then do; if l \== "" then o~append(l); return o; end; do x over l; o~append(x~text~strip); end; return o
::routine moment                           /* (TIME DATE) of PERIOD, the first or the second of them */
  use strict arg commands, t, which, form
  parse upper var t time day rest; if rest \== "" | time == "" then call as400Escape "CPD0084", "PERIOD is ((TIME DATE) (TIME DATE)), not" t"."; if day == "" | day == "*N" then day = "*CURRENT"
  select case day; when "*CURRENT" then day = date("I"); when "*BEGIN" then day = "0000-00-00"; when "*END" then day = "9999-12-31"; otherwise do; day = as400DateGiven(day, form); day = day~left(4)"-"day~substr(5, 2)"-"day~right(2); end; end
  if time == "*AVAIL" | time == "*N" then return day word("00:00:00 23:59:59", which); time = time~changeStr(":", ""); if time~length = 4 then time = time"00"
  if time~length \= 6 | time~verify("0123456789") > 0 then call as400Escape "CPD0084", "'"time"' is no time: HHMM or HHMMSS."; if time~left(2) > 23 | time~substr(3, 2) > 59 | time~right(2) > 59 then call as400Escape "CPD0084", "'"time"' is no time: HHMM or HHMMSS."
  return day time~left(2)":"time~substr(3, 2)":"time~right(2)

::class As400FirstItem inherit Comparator
::method compare
  use strict arg a, b
  return a[1]~compareTo(b[1])
