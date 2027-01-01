/* As400QshTools.cls - utilities of Qshell: db2, liblist, getjobid, Rfile, datarea, dataq, sysval, catsplf, logger, gencat, dspmsg.  (system is in As400Pase.cls.)
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), January 2027.
 * db2 after IBM's page "Qshell db2 utility" (7.1): statements from the command line, a file or the standard input; -- a comment, ! a line for the shell,
 * @ a CL command, echo, exit, quit; a backslash at the end of a line goes on in the next.  The look of a result is ours as far as its widths go. */
::requires "As400Core.cls"
::requires "As400Services.cls"
::requires "As400Source.cls"
::requires "As400Bytes.cls"

::class As400QshTools public
::method init
  expose pase door
  use strict arg pase, door
::method getjobid
  expose pase
  use strict arg exec, argv, io
  j = pase~job; io[1]~write("Process identifier is" j~number + 0", and qualified job name is" j"."||"0A"x); return 0
/* liblist [-acdfl] [library ...] */
::method liblist
  expose pase door
  use strict arg exec, argv, io
  j = pase~job; o = ""; i = 2; do while i <= argv~items; if argv[i]~left(1) \== "-" then leave; o = o || argv[i]~substr(2); i += 1; end
  if o~verify("acdfl") > 0 | (o~pos("a") > 0 & o~pos("d") > 0) then do; io[2]~write("liblist: usage: liblist [-acdfl] [library ...]"||"0A"x); return 1; end
  if i > argv~items then do; n = 0; do l over j~libraryList; n += 1; t = "USR"; if n = 1 then t = "SYS"; if n = 2 then t = "CUR"; io[1]~write(l~name~left(11) t"0A"x); end; return 0; end
  bad = 0
  do k = i to argv~items
    w = argv[k]; if o~pos("c") > 0 then c = "CHGCURLIB" w; else if o~pos("d") > 0 then c = "RMVLIBLE" w; else c = "ADDLIBLE" w word("*FIRST *LAST", 1 + (o~pos("l") > 0))
    if w~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789$#@_*") > 0 then do; io[2]~write("liblist:" w": no library"||"0A"x); bad = 1; iterate; end
    a = .array~of("system", "-q", c); if door~cl(exec, a, io) \= 0 then bad = 1
  end
  return bad
/* db2 [-v] [-S] [-i] [-t | -d | -T c] [-f file [library] | statement] */
::method db2
  expose pase door echo thin failed
  use strict arg exec, argv, io
  echo = .false; thin = .false; failed = 0; stop = ""; file = .nil; i = 2; sql = ""
  do while i <= argv~items
    w = argv[i]; if w~left(1) \== "-" | w~left(2) == "--" then leave; i += 1
    select case w
      when "-v" then echo = .true
      when "-S" then thin = .true
      when "-i" then nop
      when "-t" then stop = ";"
      when "-d" then stop = "!"
      when "-T" then do; if i > argv~items then return self~usage(io, "-T needs a character"); stop = argv[i]; i += 1; if stop~length \= 1 then return self~usage(io, "-T takes one character"); end
      when "-f" then do; if i > argv~items then return self~usage(io, "-f needs the name of a file"); file = argv[i]; i += 1; end
      when "-r", "-u", "-p" then return self~usage(io, w "is for a remote database, and there is none here")
      otherwise return self~usage(io, w "is no option")
    end
  end
  rest = .array~new; do k = i to argv~items; rest~append(argv[k]); end
  if file \== .nil then do
    n = exec~world~node(file); if n == .nil then return self~usage(io, file "is not there"); if n["type"] == "d" then return self~usage(io, file "is a directory")
    if rest~items > 1 then return self~usage(io, "behind the file stands one library at most"); if rest~items = 1 then do; a = .array~of("system", "-q", "CHGCURLIB" rest[1]); if rest[1]~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789$#@_") > 0 then return self~usage(io, rest[1] "is no library"); was = pase~job~currentLibrary; if door~cl(exec, a, io) \= 0 then return 1; self~lines(exec, io, n["data"]~string, stop); pase~job~currentLibrary = was; return failed; end
    self~lines(exec, io, n["data"]~string, stop); return failed
  end
  if rest~items > 0 then do; sql = rest~makeString("L", " ")~strip; if stop \== "" & sql~right(1) == stop then sql = sql~left(sql~length - 1); self~statement(io, sql); return failed; end
  if io["in"] == "" then return self~usage(io, "a statement behind it, -f FILE, or statements from a pipe are needed: db2 does not ask for them at a terminal here")
  self~lines(exec, io, io["in"], stop); return failed
::method usage private
  use strict arg io, why
  io[2]~write("db2:" why"."||"0A"x"usage: db2 [-v] [-S] [-t | -d | -T c] [-f file [library] | 'statement']"||"0A"x); return 2
::method lines private
  expose door
  use strict arg exec, io, text, stop
  open = ""
  do l over text~changeStr("0D"x, "")~makeArray("0A"x)
    s = l~strip
    if open == "" then do
      if s == "" | s~left(2) == "--" then iterate; u = s~upper; v = u~word(1)
      if s~left(1) == "@" then do; if door~cl(exec, .array~of("system", s~substr(2)~strip), io) \= 0 then self~bad; iterate; end
      if s~left(1) == "!" & stop \== "!" then do; r = exec~class~new(exec~world)~run(s~substr(2), ""); io[1]~write(r~out); io[2]~write(r~err); iterate; end
      if v == "ECHO" then do; io[1]~write(s~subWord(2)"0A"x); iterate; end
      v = v~strip("T", ";"); if wordPos(v, "EXIT QUIT") > 0 & u~words = 1 then return; if wordPos(v, "CONNECT TERMINATE") > 0 then iterate
      if v == "HELP" | v == "?" then do; io[1]~write("An SQL statement, or: -- comment, !shell command, @CL command, echo text, exit, quit"||"0A"x); iterate; end
    end
    if l~strip("T")~right(1) == "\" then do; l = l~strip("T"); open = open || l~left(l~length - 1); iterate; end
    if stop == "" then do; self~statement(io, (open || l)~strip); open = ""; iterate; end
    open = open || l
    do forever                             /* each statement to its terminator, outside of quotes */
      q = ""; at = 0; do k = 1 to open~length; c = open~subChar(k); if q \== "" then do; if c == q then q = ""; iterate; end; if c == "'" | c == '"' then q = c; else if c == stop then do; at = k; leave; end; end
      if at = 0 then leave; self~statement(io, open~left(at - 1)~strip); open = open~substr(at + 1)~strip
    end
    if open \== "" then open = open" "
  end
  if open~strip \== "" then self~statement(io, open~strip)
/* Rfile -r | -w [-abKlqQs] [-c command] [-C command] file ...: records of a file as lines, and lines as records.  After IBM's page of V7R4 */
::method rfile
  expose pase door
  use strict arg exec, argv, io
  letters = ""; before = .array~new; after = .array~new; i = 2; job = pase~job
  do while i <= argv~items
    w = argv[i]; if w~left(1) \== "-" | w == "-" then leave; i += 1; if w == "--" then leave; w = w~substr(2)
    do while w \== ""; c = w~left(1); w = w~substr(2); if c == "c" | c == "C" then do; v = w; w = ""; if v == "" then do; if i > argv~items then return self~rfileUse(io, "-"c "needs a CL command"); v = argv[i]; i += 1; end; if c == "c" then before~append(v); else after~append(v); iterate; end; if "rwhabKlqQs"~pos(c) = 0 then return self~rfileUse(io, "-"c "is no option"); letters = letters || c; end
  end
  if letters~pos("h") > 0 then do; ignore = self~rfileUse(io, "reads and writes record files"); return 0; end
  reading = letters~pos("r") > 0; writing = letters~pos("w") > 0; if reading = writing then return self~rfileUse(io, "one of -r and -w"); add = letters~pos("a") > 0; if add & reading then return self~rfileUse(io, "-a goes with -w"); if i > argv~items then return self~rfileUse(io, "a file is missing")
  do c over before; if door~cl(exec, .array~of("system", "-q", c), io) \= 0 then return 1; end
  bad = 0; do k = i to argv~items; if \self~rfileOne(job, argv[k], letters, io) then bad = 1; end
  do c over after; if door~cl(exec, .array~of("system", "-q", c), io) \= 0 then bad = 1; end; return bad
::method rfileUse private
  use strict arg io, why
  io[2]~write("Rfile:" why"."||"0A"x"usage: Rfile -r | -w [-ablqQs] [-c CL-command] [-C CL-command] file ..."||"0A"x); return 2
::method rfileOne private
  expose pase
  use strict arg job, name, letters, io
  signal on syntax name wrong; library = "*LIBL"; member = "*FIRST"
  if letters~pos("Q") > 0 then do; n = name~upper; p = n~pos("("); if p > 0 then do; member = n~substr(p + 1)~strip("T", ")"); n = n~left(p - 1); end; if n~pos("/") > 0 then parse var n library "/" n; end
  else do
    parse upper value name~translate("/", "\") with "/QSYS.LIB/" a "/" b "/" c "/" more; if more \== "" | a == "" then call as400Escape "CPF9801", name "is no path of a file in /QSYS.LIB (-Q takes LIBRARY/FILE(MEMBER))."
    if a~right(4) \== ".LIB" then do; c = b; b = a; a = "QSYS.LIB"; end; if b~right(5) \== ".FILE" then call as400Escape "CPF9801", name "is no path of a file in /QSYS.LIB."; library = a~left(a~length - 4); n = b~left(b~length - 5); if c \== "" then do; if c~right(4) \== ".MBR" then call as400Escape "CPF9801", name "is no path of a member."; member = c~left(c~length - 4); end
  end
  reading = letters~pos("r") > 0; if reading then need = "*OBJOPR *READ"; else need = "*OBJOPR *ADD *DLT"; f = job~locate(n, "*FILE", library, need); source = f~isA(.As400SourceFile)
  if \source & \f~isA(.As400PhysicalFile) then call as400Escape "ALC0116", f~qualified "is no source file and no physical file: Rfile does nothing else here."
  binary = letters~pos("b") > 0; long = letters~pos("l") > 0
  if source then do
    all = f~members; if member == "*FIRST" then do; if all~items = 0 then call as400Escape "CPF5815", f~qualified "has no member."; names = .array~of(all[1]); end; else if member == "*LAST" then do; if all~items = 0 then call as400Escape "CPF5815", f~qualified "has no member."; names = .array~of(all~lastItem); end; else if member == "*ALL" & reading then names = all; else names = .array~of(member)
    do m over names; if f~member(m) == .nil then call as400Escape "CPF5815", "There is no member" m "in" f~qualified"."; end; width = 80; if f~hasMethod("RECORDLENGTH") then width = f~recordLength - 12
    if reading then do; do m over names; k = 0; do l over f~member(m); k += 1; if letters~pos("s") > 0 then l = (k * 100)~right(6, "0")"000000"l; io[1]~write(self~rfileLine(l, binary, long)); end; end; return .true; end
    lines = self~rfileIn(io["in"], binary, width + 12 * (letters~pos("s") > 0), long, letters~pos("q") > 0, io, name); if letters~pos("s") > 0 then do k = 1 to lines~items; lines[k] = lines[k]~substr(13); end
    if letters~pos("a") > 0 then lines = f~member(names[1])~section(1)~~appendAll(lines); f~put(names[1], lines); return .true
  end
  fields = f~definition~fields; width = 0; do x over fields; if wordPos(x~type, "A S") = 0 then call as400Escape "ALC0116", f~qualified "has the field" x~name "of type" x~type", which is no text. db2 reads it."; width += x~digits; end
  q = f~library~name"."f~name; s = .As400SqlSession~new(job)
  if reading then do
    do r over s~execute("SELECT * FROM" q, .array~new)~rows; t = ""; k = 0; do x over fields; k += 1; v = r[k]; if x~type == "A" then t = t || v~left(x~digits); else t = t || as400From037(as400NumberBytes(v, "S", x~digits, x~decimals)); end; io[1]~write(self~rfileLine(t, binary, long)); end; return .true
  end
  lines = self~rfileIn(io["in"], binary, width, long, letters~pos("q") > 0, io, name); if letters~pos("a") = 0 then ignore = s~execute("DELETE FROM" q, .array~new)
  marks = copies(", ?", fields~items)~substr(3)
  do l over lines; at = 1; p = .array~new; do x over fields; v = l~substr(at, x~digits); at += x~digits; if x~type \== "A" then do; if v~strip == "" then v = copies("0", x~digits); v = .As400SqlNumber~new(as400BytesNumber(as400To037(v), "S", x~decimals)); end; p~append(v); end; ignore = s~execute("INSERT INTO" q "VALUES("marks")", p); end
  return .true
wrong: io[2]~write("Rfile:" name":" as400Caught(condition("O"))~string"0A"x); return .false
::method rfileLine private
  use strict arg l, binary, long
  if \long & \binary then l = l~strip("T"); if binary then return l; return l"0A"x
::method rfileIn private                   /* the standard input as records */
  use strict arg t, binary, width, long, quiet, io, name
  out = .array~new; if binary then do; do i = 1 to t~length by width; out~append(t~substr(i, width)); end; return out; end
  cut = 0; do l over t~makeArray("0A"x); if l~length <= width then do; out~append(l); iterate; end; cut += 1; if long then do i = 1 to l~length by width; out~append(l~substr(i, width)); end; else out~append(l~left(width)); end
  if cut > 0 & \quiet then io[2]~write("Rfile:" name":" cut "lines are longer than" width "and were" word("cut. folded.", 1 + long)"0A"x); return out
/* datarea -r [-l] [-s first-last] data-area      datarea -w [-l] [-s first-last] data-area [data ...]
   dataq -c [-l] queue      dataq -r [-lp] [-n number] [-t seconds] queue      dataq -w [-l] [-n number] queue [data ...]
   After IBM's "iSeries: Qshell", V5R4 */
::method datarea
  expose pase
  use strict arg exec, argv, io
  use_ = "datarea -r | -w [-l] [-s first-last] data-area [data ...]"; o = self~flags(argv, "rwl", "s"); if o~isA(.String) then return self~wrongUse(io, "datarea", o, use_); reading = o["r"] \== .nil; if reading = (o["w"] \== .nil) then return self~wrongUse(io, "datarea", "one of -r and -w", use_)
  rest = o["REST"]; if rest~items = 0 then return self~wrongUse(io, "datarea", "a data area is missing", use_); if reading & rest~items > 1 then return self~wrongUse(io, "datarea", "-r takes one data area", use_)
  from = 1; last = ""; s = o["s"]; if s \== .nil then do; if s~countStr("-") \= 1 then return self~wrongUse(io, "datarea", "-s takes first-last", use_); parse var s from "-" last; if from == "" then from = 1; if \from~datatype("W") | (last \== "" & \last~datatype("W")) then return self~wrongUse(io, "datarea", "-s takes first-last", use_); end
  signal on syntax name wrong; if reading then need = "*OBJOPR *READ"; else need = "*OBJOPR *READ *UPD"; a = self~objectAt(exec, rest[1], "DTAARA", o["l"] \== .nil, need)
  if s \== .nil then do; if a~kind \== "*CHAR" then call as400Escape "CPF1089", "-s is for a data area of characters, and" a~qualified "is" a~kind"."; if last == "" then last = a~length; if from < 1 | last > a~length | last < from then call as400Escape "CPF1089", "The places" s "are not within" a~qualified", which has" a~length"."; end
  pase~system~locks~need(pase~job, a, word("*SHRUPD *SHRRD", 1 + reading))
  if reading then do; if s == .nil then v = a~value; else v = a~value(from, last - from + 1); io[1]~write(v~string~strip("T")"0A"x); return 0; end
  if rest~items > 1 then do; rest~delete(1); v = rest~makeString("L", " "); end; else v = io["in"]~makeArray("0A"x)[1]; if v == .nil then return self~wrongUse(io, "datarea", "there is no data, and no line at the standard input", use_)
  if s == .nil then a~value = v; else a~change(from, last - from + 1, v); a~touched; return 0
wrong: io[2]~write("datarea:" as400Caught(condition("O"))~string"0A"x); return 1
::method dataq
  expose pase
  use strict arg exec, argv, io
  use_ = "dataq -c | -r | -w [-lp] [-n number] [-t seconds] queue [data ...]"; o = self~flags(argv, "crwlp", "nt"); if o~isA(.String) then return self~wrongUse(io, "dataq", o, use_); how = ""; do x over .array~of("c", "r", "w"); if o[x] \== .nil then how = how || x; end; if how~length \= 1 then return self~wrongUse(io, "dataq", "one of -c, -r and -w", use_)
  if how \== "r" & (o["p"] \== .nil | o["t"] \== .nil) then return self~wrongUse(io, "dataq", "-p and -t go with -r", use_); if how == "c" & o["n"] \== .nil then return self~wrongUse(io, "dataq", "-n goes with -r and -w", use_)
  many = o["n"]; if many \== .nil then do; if \many~datatype("W") then many = 0; if many < 1 then return self~wrongUse(io, "dataq", "-n takes a number from 1", use_); end; if o["t"] \== .nil then do; if \o["t"]~datatype("W") then return self~wrongUse(io, "dataq", "-t takes seconds", use_); if o["t"] < 0 then return self~wrongUse(io, "dataq", "-t takes seconds", use_); end
  rest = o["REST"]; if rest~items = 0 then return self~wrongUse(io, "dataq", "a queue is missing", use_); if how \== "w" & rest~items > 1 then return self~wrongUse(io, "dataq", "-"how "takes one queue", use_)
  signal on syntax name wrong; if how == "w" then need = "*OBJOPR *ADD"; else need = "*OBJOPR *READ"; q = self~objectAt(exec, rest[1], "DTAQ", o["l"] \== .nil, need)
  if how == "c" then do; q~clear; return 0; end; if q~keyLength > 0 then call as400Escape "CPF9506", q~qualified "has keys, and dataq knows none."
  if how == "r" then do
    if many == .nil then many = 1
    if o["p"] \== .nil then do; all = q~entries; if q~sequence == "*LIFO" then all = all~reverse; do i = 1 to min(many, all~items); io[1]~write(all[i]~data"0A"x); end; got = all~items; end
    else do got = 0 while got < many; e = q~receive; if e == .nil then leave; io[1]~write(e~data"0A"x); end
    if got < many then do; io[2]~write("dataq:" q~qualified "has no more messages. The shell here does not wait for one."||"0A"x); return 1; end; return 0
  end
  if rest~items > 1 then do; rest~delete(1); lines = .array~of(rest~makeString("L", " ")); if many \== .nil then do many - 1; lines~append(lines[1]); end; end; else do; lines = io["in"]~makeArray("0A"x); if many \== .nil then if lines~items > many then lines = lines~section(1, many); end
  do l over lines; q~send(l, "", pase~job); end; return 0
wrong: io[2]~write("dataq:" as400Caught(condition("O"))~string"0A"x); return 1
/* sysval [-p] name ...: after IBM's "Qshell" (V5R4) */
::method sysval
  expose pase
  use strict arg exec, argv, io
  use_ = "sysval [-p] systemValue ... | -n [-p] SYSNAME"; o = self~flags(argv, "pn", ""); if o~isA(.String) then return self~wrongUse(io, "sysval", o, use_); if o["REST"]~items = 0 then return self~wrongUse(io, "sysval", "a name is missing", use_)
  if o["n"] \== .nil then do; bad = 0; do n over o["REST"]; if n~upper \== "SYSNAME" then do; io[2]~write("sysval:" n": the network attribute that is here is SYSNAME."||"0A"x); bad = 1; iterate; end; v = pase~system~name; if o["p"] \== .nil then v = "SYSNAME="v; io[1]~write(v"0A"x); end; return bad; end
  bad = 0; do n over o["REST"]; if \self~oneValue(io, n, o["p"] \== .nil) then bad = 1; end; return bad
::method oneValue private
  expose pase
  use strict arg io, n, named
  signal on syntax name wrong; v = pase~system~value(n)~string~strip("T"); if named then v = n~upper"="v; io[1]~write(v"0A"x); return .true
wrong: io[2]~write("sysval:" as400Caught(condition("O"))~string"0A"x); return .false
/* logger [-is] [-f file] [-t tag] [message ...]: to the history log QHST */
::method logger
  expose pase
  use strict arg exec, argv, io
  use_ = "logger [-is] [-f file] [-t tag] [message ...]"; o = self~flags(argv, "is", "ft"); if o~isA(.String) then return self~wrongUse(io, "logger", o, use_); rest = o["REST"]
  if rest~items > 0 & o["f"] \== .nil then return self~wrongUse(io, "logger", "a message or -f, one of them", use_)
  if rest~items > 0 then lines = .array~of(rest~makeString("L", " ")); else if o["f"] == .nil then lines = io["in"]~makeArray("0A"x)
  else do; n = exec~world~node(o["f"]); if n == .nil then do; io[2]~write("logger:" o["f"] "is not there."||"0A"x); return 1; end; if n["type"] == "d" then do; io[2]~write("logger:" o["f"] "is a directory."||"0A"x); return 1; end; lines = n["data"]~string~makeArray("0A"x); end
  head = ""; if o["t"] \== .nil then head = o["t"]; if o["i"] \== .nil then head = head"["pase~job~number + 0"]"; if head \== "" then head = head": "; signal on syntax name wrong; q = pase~job~locate("QHST", "*MSGQ", "QSYS", "*OBJOPR *ADD")
  do l over lines; if l = "" then iterate; l = (head || l)~left(min(2000, length(head || l))); m = .As400Message~new("*INFO", "", l); m~from = pase~job~string; q~send(m); if o["s"] \== .nil then io[2]~write(l"0A"x); end; return 0
wrong: io[2]~write("logger:" as400Caught(condition("O"))~string"0A"x); return 1
/* gencat [-C ccsid] [-m mode] [-t text] catfile msgfile ...: the source as X/Open has it.  The catalog is a text of ours: a head, then SET NUMBER TEXT with the text in hexadecimal */
::method gencat
  expose pase
  use strict arg exec, argv, io
  use_ = "gencat [-m mode] catfile msgfile ..."; o = self~flags(argv, "", "Cmt"); if o~isA(.String) then return self~wrongUse(io, "gencat", o, use_); rest = o["REST"]; if rest~items < 2 then return self~wrongUse(io, "gencat", "a catalog and a source are needed", use_); if rest~items > 301 then return self~wrongUse(io, "gencat", "300 sources at most", use_)
  if o["C"] \== .nil then if wordPos(o["C"], "1208 819") = 0 then do; io[2]~write("gencat: -C" o["C"]": every stream file here is UTF-8 (1208)."||"0A"x); return 1; end
  mode = o["m"]; if mode \== .nil then if mode~length > 4 | mode~length < 3 | mode~verify("01234567") > 0 then return self~wrongUse(io, "gencat", "-m takes an octal mode here, as 644", use_)
  path = exec~world~abs(rest[1]); n = exec~world~node(path); all = .directory~new; if n \== .nil then do; if n["type"] == "d" then do; io[2]~write("gencat:" rest[1] "is a directory."||"0A"x); return 1; end; all = catalogOf(n["data"]~string); if all == .nil then do; io[2]~write("gencat:" rest[1] "is no message catalog, and is left as it is."||"0A"x); return 1; end; end
  if \exec~world~isDir(path~left(max(1, path~lastPos("/") - 1))) then do; io[2]~write("gencat:" rest[1]": there is no such directory."||"0A"x); return 1; end
  do i = 2 to rest~items
    n = exec~world~node(rest[i]); if n == .nil then do; io[2]~write("gencat:" rest[i] "is not there."||"0A"x); return 1; end; if n["type"] == "d" then do; io[2]~write("gencat:" rest[i] "is a directory."||"0A"x); return 1; end
    why = catalogRead(all, n["data"]~string); if why \== "" then do; io[2]~write("gencat:" rest[i]":" why"0A"x); return 1; end
  end
  keys = all~allIndexes~sort; t = catalogHead() || "0A"x; do k over keys; t = t || k~word(1) + 0 k~word(2) + 0 all[k]~c2x || "0A"x; end; if mode == .nil then n = exec~world~file(path, t); else do; n = exec~world~file(path, t, mode~right(4, "0")); n["mode"] = mode~right(4, "0"); end; return 0
/* dspmsg [-n] [-s set] catalog msgid [defaultMsg [arguments ...]] */
::method dspmsg
  expose pase
  use strict arg exec, argv, io
  use_ = "dspmsg [-n] [-s set] catalog msgid [defaultMsg [arguments ...]]"; o = self~flags(argv, "n", "s"); if o~isA(.String) then return self~wrongUse(io, "dspmsg", o, use_); rest = o["REST"]; if rest~items < 2 then return self~wrongUse(io, "dspmsg", "a catalog and a number are needed", use_)
  set = o["s"]; if set == .nil then set = 1; if \set~datatype("W") | \rest[2]~datatype("W") then return self~wrongUse(io, "dspmsg", "the set and the message are numbers", use_)
  text = .nil; n = .nil; paths = .array~of(rest[1]); if rest[1]~pos("/") = 0 then do; l = exec~world~env["NLSPATH"]; if l \== .nil then do p over l~makeArray(":"); paths~append(p~changeStr("%N", rest[1])); end; end
  do p over paths; n = exec~world~node(p); if n \== .nil then if n["type"] \== "d" then leave; n = .nil; end
  if n \== .nil then do; all = catalogOf(n["data"]~string); if all \== .nil then text = all[(set + 0)~right(5, "0") (rest[2] + 0)~right(5, "0")]; end
  if text == .nil then do; if rest~items < 3 then do; io[2]~write("dspmsg: message" rest[2] "of set" set "is not in catalog" rest[1]"."||"0A"x); return 1; end; text = catalogText(rest[3]); end
  if o["n"] == .nil then text = filledIn(text, rest~section(4)); io[1]~write(text); return 0
/* catsplf -j job | -p pid [-aen] [name number] */
::method catsplf
  expose pase
  use strict arg exec, argv, io
  use_ = "catsplf -j number/user/name | -p pid [-aen] [splfname splfnum]"; o = self~flags(argv, "aen", "jp"); if o~isA(.String) then return self~wrongUse(io, "catsplf", o, use_); rest = o["REST"]; all = o["a"] \== .nil
  if (o["j"] == .nil) = (o["p"] == .nil) then return self~wrongUse(io, "catsplf", "one of -j and -p", use_); if \all & rest~items \= 2 | all & rest~items > 0 then return self~wrongUse(io, "catsplf", "a name and a number, or -a", use_)
  j = pase~job; if o["j"] \== .nil then do; of = o["j"]~upper; parse var of a "/" b "/" c; if a~length \= 6 | \a~datatype("W") | b == "" | c == "" then return self~wrongUse(io, "catsplf", "-j takes number/user/name", use_); end
  else do; if \o["p"]~datatype("W") then return self~wrongUse(io, "catsplf", "-p takes a number", use_); of = (o["p"] + 0)~right(6, "0")"/"; end
  found = .array~new; refused = 0
  do l over pase~system~libraries; do q over l~objects("*OUTQ"); do f over q~files
    if \(f~job~string == of | of~right(1) == "/" & f~job~string~abbrev(of)) then iterate; if \all then if f~name \== rest[1]~upper | f~number \= rest[2] then iterate
    parse value f~job with "/" u "/"; if u \== j~userName & q~owner \== j~userName & \j~has("*SPLCTL") then do; refused += 1; iterate; end; found~append(f)
  end; end; end
  if refused > 0 then io[2]~write("catsplf: CPF3303:" refused "spooled file(s) of another user need *SPLCTL."||"0A"x); if found~items = 0 then do; if refused = 0 then io[2]~write("catsplf: CPF3303: There is no such spooled file of" of"."||"0A"x); return 1; end
  n = 0; do f over found; do x over f~lines; n += 1; x = x~changeStr("0C"x, ""); if o["e"] \== .nil then x = x"$"; if o["e"] \== .nil | o["n"] \== .nil then x = n~right(6)"09"x || x; io[1]~write(x"0A"x); end; end; return refused > 0
::method wrongUse private
  use strict arg io, name, why, how
  io[2]~write(name":" why"."||"0A"x"usage:" how"0A"x); return 2
::method flags private                     /* single letters, and letters with a value behind them -> .Directory, REST is what follows; or what is wrong */
  use strict arg argv, single, valued
  o = .directory~new; i = 2
  do while i <= argv~items
    w = argv[i]; if w~left(1) \== "-" | w == "-" then leave; i += 1; if w == "--" then leave; w = w~substr(2)
    do while w \== ""; c = w~left(1); w = w~substr(2); if valued~pos(c) > 0 then do; v = w; w = ""; if v == "" then do; if i > argv~items then return "-"c "needs a value"; v = argv[i]; i += 1; end; o[c] = v; end; else if single~pos(c) > 0 then o[c] = .true; else return "-"c "is no option"; end
  end
  r = .array~new; do k = i to argv~items; r~append(argv[k]); end; o["REST"] = r; return o
::method objectAt private                  /* a path in /QSYS.LIB, from the directory of the shell; or with -l a name for the library list */
  expose pase
  use strict arg exec, path, type, list, need
  p = path~upper; if list & p~left(1) \== "/" then do; if p~right(type~length + 1) == "."type then p = p~left(p~length - type~length - 1); if p~pos("/") > 0 | p == "" then call as400Escape "CPF9801", "With -l a data area or queue is a name alone, not" path"."; return pase~job~locate(p, "*"type, "*LIBL", need); end
  p = exec~world~abs(path)~upper; parse var p "/QSYS.LIB/" a "/" b "/" more; if b == "" & a~right(type~length + 1) == "."type then do; b = a; a = "QSYS.LIB"; end
  if a~right(4) \== ".LIB" | b~right(type~length + 1) \== "."type | more \== "" then call as400Escape "CPF9801", path "is no path as /QSYS.LIB/MYLIB.LIB/NAME."type"."
  return pase~job~locate(b~left(b~length - type~length - 1), "*"type, a~left(a~length - 4), need)
::method bad private
  expose failed
  failed = 1
::method statement private
  expose pase echo thin
  use strict arg io, sql
  if sql == "" then return; if echo then io[1]~write(sql"0A"x); signal on syntax name wrong; a = .As400SqlSession~new(pase~job)~execute(sql, .array~new); signal off syntax
  if \a~isQuery then do; io[1]~write("DB20000I  THE SQL COMMAND COMPLETED SUCCESSFULLY."||"0A"x); return; end
  heads = .array~new; widths = .array~new; right = .array~new; n = 0
  do c over a~columns; n += 1; h = c~alias; if h == "" then h = c~label(n); h = h~string~upper; if c~alias == "" & h == "" then h = right(n, 5, "0"); heads~append(h); w = h~length; do r over a~rows; v = r[n]; if v == .nil then v = "-"; w = max(w, v~strip("T")~length); end; widths~append(w); right~append(wordPos(c~typeName, "DECIMAL NUMERIC SMALLINT INTEGER BIGINT") > 0); end
  all = .array~new; if \thin then all~append(""); all~append(self~row(heads, widths, right, thin)); if \thin then do; d = .array~new; do w over widths; d~append(copies("-", w)); end; all~append(self~row(d, widths, right, .false)); end
  do r over a~rows; v = .array~new; do k = 1 to n; x = r[k]; if x == .nil then x = "-"; v~append(x~strip("T")); end; all~append(self~row(v, widths, right, thin)); end
  all~append(""); all~append(" " a~rows~items "RECORD(S) SELECTED."); all~append(""); io[1]~write(all~makeString("L", "0A"x)"0A"x); return
wrong:
  m = as400Caught(condition("O")); s = as400SqlState(m); self~bad
  io[2]~write(" **** CLI ERROR *****"||"0A"x"        SQLSTATE:" s[1]"0A"x"NATIVE ERROR CODE:" s[2]"0A"x || s[3]"0A"x)
::method row private
  use strict arg v, widths, right, thin
  t = ""; do k = 1 to v~items; x = v[k]; if \thin then if right[k] then x = x~right(widths[k]); else x = x~left(widths[k]); t = t x; end; return t~substr(2)~strip("T")
::routine catalogHead
  return "ALCHEMYOS4 MESSAGE CATALOG 1"
::routine catalogOf                        /* -> .Directory "00001 00005" -> text, or .nil */
  use strict arg data
  l = data~makeArray("0A"x); if l~items = 0 then return .directory~new; if l[1] \== catalogHead() then return .nil; d = .directory~new
  do i = 2 to l~items; parse value l[i] with s m x; if \s~datatype("W") | \m~datatype("W") | \x~datatype("X") then return .nil; d[s~right(5, "0") m~right(5, "0")] = x~x2c; end; return d
::routine catalogRead                      /* a source into it -> "" or what is wrong */
  use strict arg d, data
  set = 1; quote = ""; lines = data~makeArray("0A"x); i = 0
  do while i < lines~items
    i += 1; at = i; l = lines[i]; do while continues(l) & i < lines~items; i += 1; l = l~left(l~length - 1) || lines[i]; end
    if l = "" then iterate
    if l~left(1) == "$" then do; parse var l word rest
      select case word
        when "$set", "$delset" then do; n = rest~word(1); if \number(n) then return "line" at":" word "needs a number from 1 to 32767."; if word == "$set" then set = n + 0; else do k over d~allIndexes; if k~word(1) = n then d~remove(k); end; end
        when "$quote" then quote = rest~strip~left(min(1, rest~strip~length))
        when "$" then nop
        otherwise return "line" at":" word "is not known."
      end
      iterate
    end
    e = l~verify("0123456789"); if e = 0 then e = l~length + 1; n = l~left(e - 1); if \number(n) then return "line" at": a message begins with its number, from 1 to 32767."; k = set~right(5, "0") (n + 0)~right(5, "0")
    if e > l~length then do; d~remove(k); iterate; end; t = l~substr(e + 1)      /* the number alone takes the message away; with one blank behind it the message is empty */
    if quote \== "" then if t~left(1) == quote then do; t = t~substr(2); if t~strip("T")~right(1) == quote then do; t = t~strip("T"); t = t~left(t~length - 1); end; end
    d[k] = catalogText(t)
  end
  return ""
::routine continues                        /* an odd number of backslashes at its end */
  use strict arg l
  n = 0; do while n < l~length; if l~subChar(l~length - n) \== "\" then leave; n += 1; end; return n // 2 = 1
::routine number
  use strict arg n
  if \n~datatype("W") then return .false; return n >= 1 & n <= 32767
::routine catalogText                      /* \n \t \v \b \r \f \\ and \ddd */
  use strict arg t
  o = ""; i = 1
  do while i <= t~length
    c = t~subChar(i); i += 1; if c \== "\" | i > t~length then do; o = o || c; iterate; end; c = t~subChar(i); i += 1
    p = pos(c, "ntvbrf"); if p > 0 then do; o = o || "0A090B080D0C"x~subChar(p); iterate; end
    if c~datatype("W") & c < 8 then do; do while i <= t~length & c~length < 3; if "01234567"~pos(t~subChar(i)) = 0 then leave; c = c || t~subChar(i); i += 1; end; v = 0; do k = 1 to c~length; v = v * 8 + c~subChar(k); end; o = o || d2c(v // 256); iterate; end
    o = o || c
  end
  return o
::routine filledIn                         /* %s %n$s %ld %n$ld %d and %% */
  use strict arg t, args
  o = ""; next = 0
  do forever
    p = t~pos("%"); if p = 0 | p = t~length then return o || t; o = o || t~left(p - 1); t = t~substr(p + 1); if t~left(1) == "%" then do; o = o"%"; t = t~substr(2); iterate; end
    e = t~verify("0123456789"); k = ""; r = t; if e > 1 then if t~subChar(e) == "$" then do; k = t~left(e - 1); r = t~substr(e + 1); end
    form = ""; if r~left(1) == "s" then form = "s"; if r~left(1) == "d" then form = "d"; if r~left(2) == "ld" then form = "ld"; if form == "" then do; o = o"%"; iterate; end
    if k == "" then do; next += 1; k = next; end; v = ""; if k > 0 & k <= args~items then v = args[k]; if form \== "s" then if v~datatype("W") then v = v + 0; else v = 0; o = o || v; t = r~substr(form~length + 1)
  end
