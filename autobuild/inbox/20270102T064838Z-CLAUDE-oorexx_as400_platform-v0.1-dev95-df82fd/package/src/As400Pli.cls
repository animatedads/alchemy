/* As400Pli.cls - PL/I: CRTPLIPGM, and a program of PL/I as a job runs it.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  The language itself is oorexx_pl1_interpreter by Claude (Fable 5.2), used unchanged: a second
 * engine beside the CPU emulator.  This file gives it what a system gives a program: files, other programs, a printer, a clock, parameters.
 * The flavour *AS400 is written there from IBM's manual SC09-1156-00; *ZOS and *F are for old programs of the mainframe, and ours.
 * A program of PL/I is one step of the machine: nothing waits inside of it, so it has no display file and no wait at a data queue. */
::requires "As400Http.cls"
::requires "As400Core.cls"
::requires "As400Ifs.cls"
::requires "As400Objects.cls"
::requires "As400Database.cls"
::requires "As400Emulator.cls"
::requires "PlEngine.cls"

/* *PGM of the attribute PLI: its source as it was compiled, with what %INCLUDE brought in it */
::class As400PliProgram public subclass As400Program
::attribute flavour get
::attribute origin get                     /* for each line of it: member and line, "MEMBER 12" */
::method init
  expose flavour origin
  use strict arg name, text = "", lines = (.array~new), flavour = "*AS400", origin = (.array~new)
  self~init:super(name, text, "ibm-pli", lines)
::method lineOf
  expose origin
  use strict arg n
  if n~datatype("W") then if n > 0 & n <= origin~items then return origin[n]; return "line" n
::method describe
  expose flavour
  out = self~describe:super; out~append("Flavour  . . :" flavour); return out
::method state
  expose flavour origin
  d = self~state:super; d["FLAVOUR"] = flavour; d["ORIGIN"] = origin~makeString("L", "0A"x); return d
::method restore
  expose flavour origin
  use strict arg d
  self~restore:super(d); flavour = d["FLAVOUR"]; origin = d["ORIGIN"]~makeArray("0A"x)
::method engine                            /* made anew for each call */
  expose flavour
  e = .PlEngine~new; select case flavour; when "*ZOS" then e~dialect = .PlDialectEnterpriseZos~new; when "*F" then e~dialect = .PlDialectF~new; otherwise e~dialect = .PlDialectAs400~new; end
  e~dialect~ebcdicRecords = .true; return e
::method parameters                        /* of its main procedure -> .Array of .Array(name, C P B, digits or length, scale); * for CHAR(*) */
  expose types
  if var("TYPES") then return types; types = .array~new; e = self~engine
  prog = .PlParser~new(self~lines~makeString("L", "0A"x), .directory~new, e~dialect)~program; m = .nil; do p over prog~procs; if p~main = 1 & m == .nil then m = p; end; if m == .nil then m = prog~procs[1]
  do n over m~params; t = .array~of(n, "C", "*", 0); do s over m~body; if s~kind \== "DCL" then iterate; do d over s~decls; if d~name == n then t = self~typeOf(n, d); end; end; types~append(t); end; return types
::method typeOf private
  use strict arg n, d
  if d~kids \== .nil then return .array~of(n, "?", 0, 0)
  if d~pic \== .nil then return .array~of(n, "C", .PlPic~new(d~pic)~length, 0)
  if d~str \== .nil then do; if d~str \== "CHAR" | d~varying == 1 then return .array~of(n, "?", 0, 0); return .array~of(n, "C", "*", 0); end
  if d~ptr == 1 | d~lbl == 1 | d~isEntry == 1 | d~file == 1 | d~scale == "FLOAT" then return .array~of(n, "?", 0, 0)
  p = d~prec; q = d~scaleQ; if q == .nil then q = 0; if d~base == "DEC" then do; if p == .nil then p = 5; return .array~of(n, "P", p, q); end
  if p == .nil then p = 15; return .array~of(n, "B", p, q)

/* ---- the source, made ready ---- */
::class As400PliSource public inherit As400Module
::attribute lines get
::attribute origin get
::method init
  expose lines origin copies depth
  use strict arg name, text, copies          /* copies: an object with copied(file or "", member) -> lines */
  lines = .array~new; origin = .array~new; depth = 0; self~take(name, text)
::method take private
  expose lines origin copies depth
  use strict arg name, text
  if depth > 10 then call as400Escape "ALC0095", "%INCLUDE goes round in a circle at member" name"."; depth += 1
  cards = self~cards(text); n = 0
  do l over text
    n += 1; if cards then l = " "l~substr(2, 71)
    u = l~upper; p = u~pos("%INCLUDE"); if p > 0 then if u~left(p - 1)~strip \== "" then p = 0
    if p = 0 then do; lines~append(l); origin~append(name n); iterate; end
    e = u~pos(";", p); if e = 0 then call as400Escape "ALC0095", name n": %INCLUDE stands in one line, up to its semicolon."
    w = l~substr(p + 8, e - p - 8)~strip; if w == "" then call as400Escape "ALC0095", name n": %INCLUDE names nothing."
    do one over self~parted(w)
      f = ""; m = one~upper; if m~pos("(") > 0 then parse var m f "(" m ")"; f = f~strip; m = m~strip
      if m~pos(",") > 0 then do; do x over copies~described(f, one~substr(one~pos("(") + 1)~strip("T")~strip("T", ")"), name n); lines~append(x); origin~append(name n); end; iterate; end
      if f == "SYSLIB" then f = ""; more = copies~copied(f, m); self~take(m, more)
    end
    if l~substr(e + 1)~strip \== "" then do; lines~append(l~substr(e + 1)); origin~append(name n); end
  end
  depth -= 1
::method parted private                    /* A, B(C, D), E -> three */
  use strict arg w
  out = .array~new; deep = 0; b = 1; do i = 1 to w~length; c = w~substr(i, 1); if c == "(" then deep += 1; if c == ")" then deep -= 1; if c == "," & deep = 0 then do; out~append(w~substr(b, i - b)~strip); b = i + 1; end; end; out~append(w~substr(b)~strip); return out
::method cards private                     /* sequence numbers in columns 73 to 80 of more than half of the lines: a card image, and columns 2 to 72 count.  *PROCESS says so itself */
  use strict arg text
  if text~items = 0 then return .false; if text[1]~upper~left(8) == "*PROCESS" then return .false; k = 0; do l over text; if l~length >= 80 & l~substr(73, 8)~datatype("W") & l~substr(73, 1) \== " " then k += 1; end; return k * 2 > text~items

/* ---- a call of it: to the job what As400Run is for a program of the CPU emulator ---- */
::class As400PliRun public inherit As400Module
::attribute status get
::attribute program get
::attribute escape get
::attribute output get
::attribute results get
::attribute prints get
::attribute printing get                   /* no printer file of its own stays open */
::attribute printer get
::attribute steps get
::attribute values get                     /* the parameters afterwards, as text */
::method init
  expose job program status escape output results prints printing printer steps arguments values
  use strict arg job, program, arguments
  status = "NEW"; escape = .nil; output = .array~new; results = .array~new; prints = .false; printing = .nil; printer = .nil; steps = 0; values = .array~new
  program~require(job, "*OBJOPR *EXECUTE"); t = program~parameters; if arguments~items \= t~items then call as400Escape "MCH0802", "The call has" arguments~items "parameters, and the program takes" t~items"."
  do i = 1 to t~items
    if t[i][2] == "?" then call as400Escape "ALC0096", "Parameter" t[i][1] "of" program~name "is a structure, a VARYING string, floating point or a pointer: from outside a program of PL/I takes characters, decimal and binary numbers here."
    a = arguments[i]; v = a~text; if a~bytes \== .nil then v = self~class~textOf(a~bytes, t[i]); if t[i][2] \== "C" then if \v~datatype("N") then call as400Escape "MCH1202", "Parameter" i "is '"v"', and the program takes a number there."; values~append(v)
  end
/* bytes of another program's variable <-> text */
::method textOf class
  use strict arg b, type
  numeric digits 31; select case type[2]
    when "P" then do; x = b~c2x; s = x~right(1); x = x~left(x~length - 1); if \x~datatype("W") | "ABCDEF"~pos(s) = 0 then call as400Escape "MCH1202", "Parameter" type[1] "takes a packed number, and X'" || b~c2x || "' is none."; if "BD"~pos(s) > 0 then x = 0 - x; return x / 10 ** type[4]; end
    when "B" then return b~c2d(b~length)
    otherwise return fromEbcdic(b)
  end
::method bytesOf class                     /* as long as the caller's variable is */
  use strict arg v, type, size
  numeric digits 31; select case type[2]
    when "P" then do; n = (v * 10 ** type[4]) % 1; t = abs(n)~string; if t~length > size * 2 - 1 then call as400Escape "MCH1210", "Parameter" type[1] "gives" v", and the variable of the caller is too short for it."; return (t~right(size * 2 - 1, "0") || word("F D", 1 + (n < 0)))~x2c; end
    when "B" then return (v % 1)~d2c(size)
    otherwise return toEbcdic(v)~left(size, "40"x)
  end
::method go
  expose job program status escape output results prints steps values
  e = program~engine; host = .As400PliHost~new(job, program, e); e~commander = host; e~fileHost = host; e~maxSteps = job~system~callSteps; e~clock = date("S") || time("L")~changeStr(":", "")~changeStr(".", "")~left(9)
  seconds = job~system~callSeconds; if seconds > 0 then e~listener = .As400PliWatch~new(seconds)
  signal on syntax name wrong; host~holdProgram; r = e~run(program~lines~makeString("L", "0A"x), host~input, values)
  signal off syntax; steps = r["steps"]; job~instructions += steps; values = r["args"]; t = program~parameters
  do n over r["notes"]; job~log~append(.As400Message~new("*DIAG", "ALC0099", program~name":" self~noted(n))); end
  if r["output"] \== .nil then do l over r["output"]~changeStr("0C"x, "")~makeArray("0A"x); output~append(l); end; prints = output~items > 0
  what = r["what"]; if what == .nil then what = ""; at = ""; if r["line"] \== .nil then if r["line"] \= 0 then at = program~lineOf(r["line"])":"
  select
    when host~fault \== .nil then escape = host~fault
    when r["outcome"] == "RETURN" then do; do i = 1 to t~items; results~append(t[i][1] "=" values[i]); end; if r["retcode"] \= 0 then results~append("Return code" r["retcode"]); end
    when r["code"] == "STEP_LIMIT" then escape = .As400Message~new("*ESCAPE", "ALC0003", "The program" program~name "was ended after" job~system~callSteps "statements: that is all this machine gives one call. Is there a loop that does not end?")
    when r["outcome"] == "CONDITION" & r["oncode"] == 9000 & host~escaped \== .nil then escape = host~escaped
    when r["outcome"] == "CONDITION" then escape = .As400Message~new("*ESCAPE", "ALC0097", (at "condition" r["name"]", ONCODE" r["oncode"]":" what)~strip, r["name"])
    when r["outcome"] == "REFUSE" then escape = .As400Message~new("*ESCAPE", "ALC0098", (at r["code"]":" what)~strip, r["code"])
    otherwise escape = .As400Message~new("*ESCAPE", "ALC9999", "The PL/I engine failed at" at what)
  end
  status = "ENDED"; return self
wrong:
  c = condition("O"); host~closeAll; raise syntax 93.900 array(as400Caught(c))
::method noted private
  expose program
  use strict arg n
  if n~isA(.String) then return n; if n~isA(.Directory) then return program~lineOf(n["line"]) n["code"]":" n["what"]; return n~string
/* what a job asks of a run that waits: this one never does */
::method refresh
  use strict arg taking
::method holdOpened
::method flush
::method hasRecords
  return .array~new
::method sources
  return .array~new
::method dump
  expose program
  return .array~of("PL/I program" program~name": its variables are gone with its end.")
::method refuse
  expose status escape
  use strict arg message
  status = "ENDED"; escape = message

/* the clock of the host's limit */
::class As400PliWatch inherit As400Module
::method init
  expose seconds n
  use strict arg seconds
  n = 0; call time "R"
::method statement
  expose seconds n since
  use arg engine, line, kind, frame
  n += 1; if n = 1 then since = time("F"); if n // 1000 \= 0 then return; numeric digits 20; if time("F") - since > seconds * 1000000 then engine~refuse("STEP_LIMIT", "the time is over")

/* ---- what the engine asks: files, programs ---- */
::class As400PliHost public inherit As400Module
::attribute fault get                      /* the message of the system that ended it, or .nil */
::attribute escaped get                    /* the last escape message of a program that it called, or .nil */
::constant EQUAL "EQL EQUAL"
::constant AFTER "AFT AFTER"
::constant ATORAFTER "EQLAFT"
::constant BEFORE "BFR BEFORE"
::constant ATORBEFORE "EQLBFR"
::method init
  expose job program engine fault opened escaped told
  use strict arg job, program, engine
  fault = .nil; escaped = .nil; told = .directory~new; opened = .directory~new
::method failed private                    /* a message of the system ends the program; the engine has a way out for that */
  expose engine fault
  use strict arg c
  if fault == .nil then fault = as400Caught(c); engine~refuse("HOST", fault~text)
::method holdProgram                       /* its locks, also again after a program that it called */
  expose job program opened
  locks = job~system~locks; locks~take(job, program, "*SHRRD", program~name); do o over opened~allItems; if o~file \== .nil then do; locks~take(job, o~file, o~state, program~name); end; end
::method closeAll
  expose opened
  opened~empty
::method input                             /* SYSIN: a file of that name or of an override, else nothing */
  expose job
  f = job~fileFor("SYSIN"); if \f~isA(.As400PhysicalFile) then return ""; f~require(job, "*OBJOPR *READ"); return self~textLines(f)~makeString("L", "0A"x)
::method textLines private
  use strict arg f
  out = .array~new; do e over f~entries; out~append(fromEbcdic(f~encode(e[1])~x2c)~strip("T")); end; return out
/* files */
::method describe                          /* before open: the ENVIRONMENT option says in which order the records come (page 7-2) */
  expose told
  use arg name, title, attributes, environment
  told[name] = environment
::method byKey private                     /* INDEXED, and any keyed file for the flavours of the mainframe */
  expose program told
  use strict arg name
  if program~flavour \== "*AS400" then return .true; e = told[name]; if e == .nil then return .false; return wordPos("INDEXED", e~upper~translate("   ", "(),")) > 0
::method open
  expose job program opened
  use arg name, title, mode, kind
  signal on syntax name wrong; n = title~string~strip~upper; if n == "" then n = name; f = job~fileFor(n); if f == .nil & n \== name then f = job~fileFor(name)
  if f == .nil then do; if kind \== "STREAM" | mode \== "OUTPUT" then return .nil; opened[name] = .As400PliFile~new(name, .nil, mode, ""); return .array~new; end
  if f~isA(.As400DisplayFile) then call as400Escape "ALC0096", f~qualified "is a display file: a program of PL/I does not wait here, so it has no screens."
  if f~isA(.As400PrinterFile) then do; if kind \== "STREAM" then call as400Escape "ALC0096", f~qualified "is a printer file: PL/I prints with PUT FILE("name") here, not with WRITE and formats."; opened[name] = .As400PliFile~new(name, .nil, mode, ""); return .array~new; end
  if \f~isA(.As400PhysicalFile) then call as400Escape "ALC0096", f~qualified "is no database file."
  need = word("*READ *ADD *READ", wordPos(mode, "INPUT OUTPUT UPDATE")); f~require(job, "*OBJOPR" need); p = f~physical; if p \== f then p~require(job, need)
  if mode \== "INPUT" & f~isA(.As400LogicalFile) then if f~readOnly then call as400Escape "ALC0062", program~name "writes to" f~qualified", a join logical file, which is only for reading."
  s = "*SHRUPD"; if mode == "INPUT" then s = "*SHRRD"; o = .As400PliFile~new(name, f, mode, s, self~byKey(name)); job~system~locks~take(job, f, s, program~name); opened[name] = o
  if kind == "RECORD" then return "RECORD-AT-A-TIME"; if mode == "INPUT" then return self~textLines(f); return .array~new
wrong:
  self~failed(condition("O"))
::method close
  expose job program opened fault
  use arg name, title, mode, kind, data, ended
  o = opened~remove(name); if o == .nil then return; signal on syntax name wrong
  if o~file == .nil then do; l = .array~new; if data \== .nil then do; if data~isA(.String) then data = data~changeStr("0C"x, "")~makeArray("0A"x); l = data; end; if l~items > 0 then do; q = job~system~library("QGPL")~find("QPRINT", "*OUTQ"); f = q~spool(name, job~string, l); job~complete("Spooled file" name "number" f~number "is in QGPL/QPRINT."); end; return; end
  if kind == "STREAM" & mode \== "INPUT" & data \== .nil then do; if data~isA(.String) then data = data~makeArray("0A"x); w = o~file~definition~length; do l over data; if l~length > w then call as400Escape "ALC0096", "A line of" l~length "characters goes to" o~file~qualified", whose records have" w"."; self~change(o, .nil, toEbcdic(l)~left(w, "40"x)); end; end
  ignore = job~system~locks~give(job, o~file, o~state, program~name); return
wrong:
  if ended == "" then self~failed(condition("O")); if fault == .nil then fault = as400Caught(condition("O"))
::method file private
  expose opened
  use strict arg name
  return opened[name]
/* The records: read again only when somebody, this program too, changed the file.  With an ascending key they come by key, else as they were written */
::method recordsOf private                 /* -> .Array of .Array(key, bytes, entry, its number) */
  use strict arg o
  f = o~file; v = ""; do g over f~physicals; v = v g~library~database~changesOf(g~name); end; if v == o~version then return o~records
  out = .array~new; i = 0; do e over f~entries; i += 1; b = f~encode(e[1])~x2c; k = ""; if o~width > 0 then k = o~keyOf(b); out~append(.array~of(k, b, e, i)); end
  if o~width > 0 then out = out~stableSortWith(.As400PliOrder~new); o~records = out; o~version = v; if o~last \== .nil then do; o~place = self~placeOf(o, out); end; return out
::method placeOf private                   /* where the record stands now that was read last; when it is gone, the place before the next one */
  use strict arg o, all
  if o~place > 0 & o~place <= all~items then if all[o~place][2] == o~last then return o~place; do i = 1 to all~items; if all[i][2] == o~last then return i; end
  if o~width > 0 then do; k = o~keyOf(o~last); do i = 1 to all~items; if all[i][1] >> k then return i - 1; end; return all~items; end; return min(o~place, all~items)
/* What is looked for, as long as it is compared: NBRKEYFLDS says how many fields; else a KEY that is shorter than the key is a generic one (page 7-18) */
::method keyed private
  use strict arg o, key, fields = .nil
  if \o~byKey then call as400Escape "ALC0096", "FILE("o~name") is CONSECUTIVE: only with ENVIRONMENT(INDEXED) a program reads" o~file~qualified "by its key."
  if o~width = 0 then call as400Escape "ALC0096", o~file~qualified "has no key that goes up in all its fields, so it is not read by KEY here."; n = o~width
  if fields \== .nil then do; e = o~file~definition~keys; if \fields~datatype("W") then ok = .false; else ok = fields > 0 & fields <= e~items; if \ok then call as400Escape "ALC0096", "NBRKEYFLDS("fields"):" o~file~qualified "has" e~items "key fields."; n = 0; do i = 1 to fields; n += e[i]~bytes; end; end
  else if key~length < n & key~length > 0 then return key
  if key~length > n then if key~substr(n + 1)~strip("T", "40"x) \== "" then call as400Escape "ALC0096", "The key has" key~length "bytes, and that of" o~file~qualified "has" n"."; return key~left(n, "40"x)
/* OPTIONS of READ, WRITE, REWRITE, DELETE: SC09-1156-00, pages 7-14 to 7-20.  -> .Directory, word -> what stands in the brackets; what is not modelled is refused by name */
::method option private
  use strict arg o, options, allowed
  d = .directory~new; if options == .nil then return d; w = options~upper~translate("   ", "(),")~changestr("'", "")~space~makeArray(" ")
  do i = 1 to w~items by 2
    if wordPos(w[i], "KEYSEARCH POSITION RECORD NBRKEYFLDS") = 0 then call as400Escape "ALC0096", "OPTIONS("w[i]") is not modelled: KEYSEARCH, POSITION, NBRKEYFLDS and RECORD are."
    if wordPos(w[i], allowed) = 0 then call as400Escape "ALC0096", "OPTIONS("w[i]") does not go with this statement: here it takes" allowed~changestr(" ", ", ")"."
    if \w~hasIndex(i + 1) then call as400Escape "ALC0096", "OPTIONS("w[i]") has nothing in its brackets."; d[w[i]] = w[i + 1]
  end
  if d["RECORD"] \== .nil & o~file \== .nil then if d["RECORD"] \== o~file~definition~format~upper then call as400Escape "ALC0096", o~file~qualified "has no record format" d["RECORD"]": its format is" o~file~definition~format"."
  return d
::method readKey
  use arg name, key, options
  signal on syntax name wrong; o = self~file(name); all = self~recordsOf(o); d = self~option(o, options, "KEYSEARCH NBRKEYFLDS RECORD"); how = d["KEYSEARCH"]; if how == .nil then how = "EQL"; i = 0
  k = self~keyed(o, key, d["NBRKEYFLDS"]); c = k~length
  select
    when self~EQUAL~wordPos(how) > 0 then do n = 1 to all~items; if all[n][1]~left(c) == k then do; i = n; leave; end; end
    when self~ATORAFTER~wordPos(how) > 0 then do n = 1 to all~items; if all[n][1]~left(c) >>= k then do; i = n; leave; end; end
    when self~AFTER~wordPos(how) > 0 then do n = 1 to all~items; if all[n][1]~left(c) >> k then do; i = n; leave; end; end
    when self~BEFORE~wordPos(how) > 0 then do n = all~items to 1 by -1; if all[n][1]~left(c) << k then do; i = n; leave; end; end
    when self~ATORBEFORE~wordPos(how) > 0 then do n = all~items to 1 by -1; if all[n][1]~left(c) <<= k then do; i = n; leave; end; end
    otherwise call as400Escape "ALC0096", "KEYSEARCH("how") is not modelled."
  end
  if i = 0 then return .nil; return self~at(o, all, i)
wrong:
  self~failed(condition("O"))
::method at private
  use strict arg o, all, i
  o~place = i; o~last = all[i][2]; o~gone = .false; return all[i][2]
::method readNext
  use arg name, options
  signal on syntax name wrong; o = self~file(name); all = self~recordsOf(o); how = self~option(o, options, "POSITION RECORD")["POSITION"]; if how == .nil then how = "NEXT"
  select case how
    when "NEXT" then i = o~place + 1
    when "PREVIOUS" then do; i = o~place - 1; if o~gone then i = o~place; end
    when "FIRST" then i = 1
    when "LAST" then i = all~items
    when "NXTUNQ", "PRVUNQ", "NXTEQL", "PRVEQL" then do
      if o~width = 0 then call as400Escape "ALC0096", "POSITION("how"):" o~file~qualified "has no key that can be used here."
      s = 1; if how~left(3) == "PRV" then s = -1; k = ""; if o~last \== .nil then k = o~keyOf(o~last); i = o~place + s; if s < 0 & o~gone then i = o~place
      if how~right(3) == "UNQ" then do while i >= 1 & i <= all~items; if o~last == .nil | all[i][1] \== k then leave; i += s; end
      else do; same = .false; if i >= 1 & i <= all~items & o~last \== .nil then same = all[i][1] == k; if \same then return "KEY"; end
    end
    otherwise call as400Escape "ALC0096", "POSITION("how") is not modelled."
  end
  if i < 1 | i > all~items then return .nil; return self~at(o, all, i)
wrong:
  self~failed(condition("O"))
::method write
  use arg name, record, key, options
  signal on syntax name wrong; o = self~file(name); ignore = self~option(o, options, "RECORD"); if o~file~definition~length \= record~length then call as400Escape "ALC0096", "A record of" record~length "bytes is written to" o~file~qualified", whose records have" o~file~definition~length"."
  if o~width > 0 & o~file~definition~unique then do; k = o~keyOf(record); do r over self~recordsOf(o); if r[1] == k then return .false; end; end
  self~change(o, .nil, record); return .true
wrong:
  self~failed(condition("O"))
::method target private                    /* the record of a REWRITE or DELETE, or .nil */
  use strict arg o, key, what
  all = self~recordsOf(o); if key == .nil then do; if o~last == .nil | o~gone then call as400Escape "ALC0096", what "without KEY, and no record of" o~file~qualified "was read before it."; r = .nil; if o~place > 0 & o~place <= all~items then r = all[o~place]; if r \== .nil then if r[2] == o~last then return r; call as400Escape "ALC0011", "The record of" o~file~qualified "that was read is not there any more."; end
  k = self~keyed(o, key); do r over all; if r[1] == k then return r; end; return .nil
::method rewrite
  use arg name, record, key, options
  signal on syntax name wrong; o = self~file(name); ignore = self~option(o, options, "RECORD"); r = self~target(o, key, "REWRITE"); if r == .nil then return .false; if o~file~definition~length \= record~length then call as400Escape "ALC0096", "A record of" record~length "bytes is written to" o~file~qualified", whose records have" o~file~definition~length"."
  if o~width > 0 & o~file~definition~unique then do; k = o~keyOf(record); if k \== r[1] then do x over self~recordsOf(o); if x[1] == k then return .false; end; end
  self~change(o, r, record); if key == .nil then o~last = record; return .true
wrong:
  self~failed(condition("O"))
::method delete
  use arg name, key, options
  signal on syntax name wrong; o = self~file(name); ignore = self~option(o, options, "RECORD"); r = self~target(o, key, "DELETE"); if r == .nil then return .false; mine = o~last \== .nil; if mine then mine = o~place > 0 & r[2] == o~last
  self~change(o, r, "D"); if mine then do; o~place -= 1; o~last = .nil; o~gone = .true; end; return .true
wrong:
  self~failed(condition("O"))
/* one record changed, taken away ("D") or added, with the authority, the locks and the journal that every change has */
::method change private
  expose job program
  use strict arg o, r, how
  f = o~file; p = f~physical; need = "*ADD"; if r \== .nil then need = word("*UPD *DLT", 1 + (how == "D")); f~require(job, "*OBJOPR" need); if p \== f then p~require(job, need); changes = .array~new; added = .array~new; all = f~entries
  if r == .nil then added~append(f~decode(how~c2x)); else do; job~system~locks~touches(job, p, r[3][2]); if how == "D" then changes[r[4]] = "D"; else changes[r[4]] = f~decode(how~c2x, r[2]~c2x, r[3][1]); end
  s = f~apply(all, changes, added); journals = job~system~journals; token = journals~begin(job, .array~of(p), program~name); if token \== .nil & how == "D" then do; g = .identityTable~new; g[p] = .array~of(r[3][2]); token["GONE"] = g; end
  signal on syntax name undone; p~library~database~commit(s); p~touched; signal off syntax; journals~finish(token); return
undone:
  c = condition("O"); journals~abandon(token); raise syntax 93.900 array(as400Caught(c))
/* CALL of a program that is not in the source: another one of the system.  a: text, changed in place */
::method callProgram
  expose job program escaped
  use arg name, a
  signal on syntax name wrong
  if name == "PLICOMMIT" | name == "PLIROLLBACK" then do; ignore = job~fromProgram(word("COMMIT ROLLBACK", 1 + (name == "PLIROLLBACK"))); return .true; end
  p = job~search(name, "*PGM"); if p == .nil then return .false
  if p~isA(.As400SystemProgram) then do; if name \== "QCMDEXC" | a~items \= 2 then call as400Escape "ALC0096", "PL/I calls QCMDEXC with a command and its length here, and programs of users; not" name"."; ignore = job~fromProgram(a[1]~left(max(0, a[2] % 1))); return .true; end
  if \p~isA(.As400Program) then return .false
  args = .array~new; do v over a; args~append(.As400Argument~new(v)); end; back = as400NestedCall(job, p, args); self~holdProgram; do i = 1 to back~items; if back[i] \== .nil then a[i] = back[i]; end; return .true
wrong:                                     /* an escape message that nobody monitors: a function check, ERROR with ONCODE 9000.  What this machine cannot do, and the limit of steps, end the program */
  c = condition("O"); m = as400Caught(c); if m~id == "ALC0096" | m~id == "ALC0003" | m~id == "ALC9999" then self~failed(c); escaped = m; self~holdProgram; return "ESCAPE" m

/* a program that another one calls, outside of the CPU emulator -> its parameters afterwards, as text */
::routine as400NestedCall public
  use strict arg job, program, args
  if program~isA(.As400PliProgram) then x = .As400PliRun~new(job, program, args); else x = .As400Run~new(job, program, args)
  x~go; if x~status == "WAITING" then do; x~refuse(.As400Message~new("*ESCAPE", "ALC0096", program~name "waits for a person or for an entry, and it was called from PL/I, which cannot wait here.")); end
  job~printed(x); if x~escape \== .nil then raise syntax 93.900 array(x~escape); return x~values

::class As400PliFile inherit As400Module   /* open */
::attribute name get
::attribute file get                       /* or .nil: what is written is printed */
::attribute mode get
::attribute state get                      /* of its lock */
::attribute width get                      /* the length of its key, all fields together; 0: none that can be used */
::attribute place                          /* of the record that was read last */
::attribute last                           /* its bytes, or .nil */
::attribute byKey                          /* INDEXED: else the records come as they were written */
::attribute gone                           /* it was deleted: place is the one before */
::attribute records
::attribute version
::method init
  expose name file mode state width parts
  use strict arg name, file, mode, state, byKey = .true
  self~byKey = byKey; self~place = 0; self~last = .nil; self~gone = .false; self~records = .nil; self~version = ""; width = 0; parts = .array~new; if file == .nil | \byKey then return
  if file~isA(.As400LogicalFile) then if file~odd \== "" then return; keys = file~definition~keys; if keys~items = 0 then return
  do l over file~dds; if l~length > 17 then if l~substr(17, 1) == "K" & l~upper~pos("DESCEND") > 0 then return; end
  do k over keys; parts~append(.array~of(k~from, k~bytes)); width += k~bytes; end
::method keyOf                             /* the key fields of a record, one behind the other: they need not be neighbours */
  expose parts
  use strict arg bytes
  k = ""; do x over parts; k = k || bytes~substr(x[1], x[2]); end; return k
::class As400PliOrder inherit Comparator
::method compare
  use strict arg a, b
  if a[1] << b[1] then return -1; if a[1] >> b[1] then return 1; return 0

/* ---- the other way: a program of the CPU emulator calls one of PL/I.  Its CALL finds no source and asks here ---- */
::class As400HostPrograms public inherit As400Module
::method init
  expose job run
  use strict arg job, run
::method knows
  expose job
  use arg name
  return job~search(name~strip, "*PGM")~isA(.As400PliProgram)
::method knowsProcedure                    /* a procedure of the system: the file APIs (As400Ifs.cls) */
  use arg name
  return .As400Descriptors~knows(name) | .As400CgiApis~knows(name)
::method callProcedure
  expose job
  use arg name, parts
  if .As400CgiApis~knows(name) then return .As400CgiApis~call(job, name, parts); return job~descriptors~call(name, parts)
::method call
  expose job run
  use arg name, parts
  answer = .directory~new; signal on syntax name wrong; p = job~search(name~strip, "*PGM"); args = .array~new; do b over parts; a = .As400Argument~new(""); a~bytes = b; args~append(a); end
  run~flush; back = as400NestedCall(job, p, args); run~refresh(.false); t = p~parameters; out = .array~new; do i = 1 to back~items; out~append(.As400PliRun~bytesOf(back[i], t[i], parts[i]~length)); end; answer["PARAMETERS"] = out; return answer
wrong:
  m = as400Caught(condition("O")); run~refresh(.false); answer["ID"] = m~id; answer["TEXT"] = m~text; answer["DATA"] = m~data; if m~id~length \= 7 then do; answer["ID"] = "CPF0001"; answer["TEXT"] = m~string; end; return answer

/* ---- the command ---- */
::class As400PliCommands public mixinclass Object
::method do_crtplipgm
  use strict arg job, p
  self~compilePli(job, p["PGM"], self~sourceOf(job, p["SRCFILE"], p["SRCMBR"], p["PGM"]~name), p["TEXT"], p["FLAVOUR"], p["SRCFILE"])
::method compilePli
  use strict arg job, q, lines, text = "", flavour = "*AS400", from = .nil
  signal on syntax name listing; x = .As400PliSource~new(q~name, lines, .As400PliCopies~new(job, from)); pgm = .As400PliProgram~new(q~name, text, x~lines, flavour, x~origin)
  r = pgm~engine~check(x~lines); if r["outcome"] \== "CHECKED" then call as400Escape "ALC0095", pgm~lineOf(r["line"])":" r["code"]":" r["what"]"."; ignore = pgm~parameters; signal off syntax
  old = self~target(job, q)~find(q~name, "*PGM"); if old \== .nil then do; old~require(job, "*OBJEXIST"); self~system~locks~need(job, old, "*EXCL"); old~library~remove(old); end
  return self~place(job, q, pgm, text)
listing:
  c = condition("O"); m = as400Caught(c); l = .array~of("Compiler ibm-pli, flavour" flavour", for" q~string, ""); n = 0; do t over lines; n += 1; l~append(n~right(6) t); end; l~append(""); l~append(m~string)
  f = self~system~library("QGPL")~find("QPRINT", "*OUTQ")~spool(q~name, job~string, l); raise syntax 93.900 array(.As400Message~new("*ESCAPE", m~id, m~text "The listing is spooled file" f~number"."))
::class As400PliCopies inherit As400Module /* members for %INCLUDE: from the file that is named, else from the one of the source */
::method init
  expose job from
  use strict arg job, from
/* FILE(FORMAT, INPUT|OUTPUT|KEY|RECORD, PREFIX, COMMA): the fields of a file as elements of level 15 (pages 8-73 to 8-82) */
::method described
  expose job
  use strict arg file, words, where
  w = words~makeArray(","); do i = 1 to w~items; if w~hasIndex(i) then w[i] = w[i]~strip; end; do i = 1 to 4; if \w~hasIndex(i) then w[i] = ""; end; what = where": %INCLUDE" file"("words")"
  if w~items > 4 | (w[4]~upper \== "COMMA" & w[4] \== "") then call as400Escape "ALC0095", what": in the brackets stand the format, the element type, a prefix and COMMA."
  kind = w[2]~upper; if kind == "INDICATORS" then call as400Escape "ALC0095", what": INDICATORS belongs to display and printer files, which PL/I does not have here."
  if wordPos(kind, "INPUT OUTPUT KEY RECORD") = 0 then call as400Escape "ALC0095", what": the element type is INPUT, OUTPUT, KEY or RECORD, and not '"kind"'."
  f = job~locate(file, "*FILE", "*LIBL"); if \f~isA(.As400PhysicalFile) then call as400Escape "ALC0095", what":" f~qualified "is no database file."; d = f~definition
  if d == .nil then call as400Escape "ALC0095", what":" f~qualified "has no record format."; if d~format~upper \== w[1]~upper then call as400Escape "ALC0095", what": the format of" f~qualified "is" d~format"."
  list = d~fields; if kind == "KEY" then list = d~keys; if list~items = 0 then return .array~of("    15 DUMMYDCL CHAR(0)" || word("; ,", 1 + (w[4] \== "")))
  keys = .set~new; do k over d~keys; keys~put(k~name); end; out = .array~new; n = 0
  do x over list
    n += 1; name = w[3]~upper || x~name; if name~length > 31 then call as400Escape "ALC0095", what": the name" name "is longer than 31."
    q = x~decimals; if \q~datatype("W") then q = 0
    select
      when x~type == "A" then a = "CHAR(" || x~digits")"
      when x~type == "B" & q = 0 then a = "BINARY FIXED("word("15 31", 1 + (x~digits > 4))") UNALIGNED"
      when x~type == "P" & x~digits <= 15 then a = "DECIMAL FIXED(" || x~digits","q")"
      when x~type == "S" & x~digits <= 15 then do; a = "PICTURE '"; n9 = x~digits - q; if q = 0 then n9 -= 1; if n9 > 0 then a = a || "("n9")9"; if q > 0 then a = a || "V"; if q > 1 then a = a || "(" || q - 1")9"; a = a || "R'"; end
      when x~type == "S" then a = "CHAR(" || x~digits")"
      when x~type == "F" then a = "DECIMAL FLOAT("word("7 16", 1 + (x~digits > 7))") UNALIGNED"
      otherwise call as400Escape "ALC0095", what": the field" x~name "is" x~type x~digits","q", and PL/I has no such field."
    end
    end = ","; if n = list~items & w[4] == "" then end = ";"; c = ""; if keys~hasIndex(x~name) then c = "  /* KEY FIELD */"; out~append("    15" name a || end || c)
  end
  return out
::method copied
  expose job from
  use strict arg file, member
  l = "*LIBL"; n = file; if file == "" then do; n = "QPLISRC"; if from \== .nil then do; n = from~name; l = from~library; end; end; f = job~locate(n, "*FILE", l); if \f~isA(.As400SourceFile) then call as400Escape "ALC0095", f~qualified "is no source file."
  m = f~member(member); if m == .nil then call as400Escape "ALC0095", "%INCLUDE" member": there is no such member in" f~qualified"."; return m
