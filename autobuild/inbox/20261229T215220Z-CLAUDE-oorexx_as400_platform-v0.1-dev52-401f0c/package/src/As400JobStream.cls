/* As400JobStream.cls - job streams: SBMDBJOB reads a member with //BCHJOB, commands, //DATA ... // and //ENDBCHJOB.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * Sources: IBM, CL reference: SBMDBJOB (V5R2, volume 21), BCHJOB (7.2), DATA (7.3); IBM, Spooled files: inline data files.
 * The jobs run as any batch job does (As400System~dispatch); the stream holds what is still to do, and the inline files. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Database.cls"

/* ---- an inline file of type *SRC: it has no members, so every name of a member finds its lines ---- */
::class As400InlineSource public subclass As400SourceFile
::method member
  use strict arg name
  return self~member:super("QINLINE")

/* ---- what a job of a stream still has to do ---- */
::class As400JobStream public
::attribute requests get
::attribute endSeverity
::method init
  expose requests at job unnamed used quiet lines compiling
  use strict arg job
  requests = .array~new; at = 1; unnamed = .array~new; used = .false; quiet = .false; compiling = .false; lines = .array~new; self~endSeverity = 30
  self~names = .set~new
::attribute names private
::method holdNamed                         /* an inline file with a name: it can be read as often as one likes */
  expose job
  use strict arg name, type, data
  if self~names~hasIndex(name) then call as400Escape "ALC0400", "Two inline files have the name" name"."
  self~names~put(name); self~put(name, type, data)
::method holdUnnamed                       /* QINLINE: each one time, in their order */
  expose unnamed
  use strict arg type, data
  unnamed~append(.array~of(type, data)); if unnamed~items = 1 then self~put("QINLINE", type, data)
::method put private                       /* into QTEMP of the job: there it goes when the job ends */
  expose job
  use strict arg name, type, data
  if type == "*SRC" then do; f = .As400InlineSource~new(name, "Inline file"); f~put("QINLINE", data); end
  else do; n = 80; do l over data; n = max(n, l~length); end; f = .As400PhysicalFile~fromLength(name, n, "Inline file"); end
  f~owner = job~user; job~temporary~add(f)
  if type \== "*SRC" then do; f~createTable; rows = .array~new; do l over data; rows~append(.array~of(l~strip("T"))); end; if rows~items > 0 then f~add(rows); end
::method inlineFile                        /* a name on the library list: the inline files are first.  -> the file, or .nil */
  expose job unnamed used quiet compiling
  use strict arg name
  n = name~upper
  if n == "QINLINE" then do; if unnamed~items = 0 then return .nil; if \quiet then if \compiling | unnamed[1][1] == "*SRC" then used = .true; return job~temporary~find(n, "*FILE"); end
  if \self~names~hasIndex(n) then return .nil
  return job~temporary~find(n, "*FILE")
::method opened                            /* a program opens a file under an override */
  expose used
  use strict arg f
  if f~name == "QINLINE" then used = .true
::method first                             /* the command that the job begins with */
  expose requests
  if requests~items = 0 then return ""
  self~look(requests[1]); return requests[1]
::method look private                      /* what only names the file does not use it up: OVRDBF, and a compiler that looks at the files of a program */
  expose quiet compiling
  use strict arg text
  v = text~strip~word(1)~upper; v = v~substr(v~lastPos("/") + 1); quiet = v == "OVRDBF"; compiling = v~abbrev("CRT")
::method keep                              /* what a command showed before it began to wait */
  expose lines
  use strict arg o
  lines~appendAll(o~lines)
::method goOn                              /* one command is over: the others, until one waits or the job has to end.  -> As400Outcome for all of them */
  expose requests at job unnamed used quiet lines
  use strict arg o
  do forever
    lines~appendAll(o~lines)
    if used then do                        /* an unnamed inline file is there once */
      f = job~temporary~find("QINLINE", "*FILE"); if f \== .nil then job~temporary~remove(f); unnamed~delete(1); used = .false
      if unnamed~items > 0 then self~put("QINLINE", unnamed[1][1], unnamed[1][2])
    end
    if \o~ok then if self~endSeverity <= 40 then do       /* an escape message has severity 40 */
      left = requests~items - at; if left > 0 then job~log~append(.As400Message~new("*INFO", "", "The job ends: severity 40 of" o~message~id "has reached ENDSEV("self~endSeverity"). Commands not done:" left"."))
      return o~class~new("ESCAPE", o~message, lines)
    end
    at += 1; if at > requests~items | job~signedOff == .true then return o~class~new("OK", .nil, lines)
    self~look(requests[at]); o = job~do(requests[at])
    if job~queueWait \== .nil then lines~appendAll(o~lines); if job~queueWait \== .nil | job~inquiry \== .nil then return o
  end

/* ---- the reader ---- */
::class As400StreamCommands public mixinclass Object
::method do_bchjob
  use strict arg job, p
  self~readerOnly("BCHJOB")
::method do_data
  use strict arg job, p
  self~readerOnly("DATA")
::method do_endbchjob
  use strict arg job, p
  self~readerOnly("ENDBCHJOB")
::method do_endinp
  use strict arg job, p
  self~readerOnly("ENDINP")
::method readerOnly private
  call as400Escape "ALC0401", arg(1) "stands in a job stream only, with // before it: SBMDBJOB reads that."
::method do_sbmdbjob
  use strict arg job, p
  f = self~streamFile(job, p["FILE"]); m = p["MBR"]
  if m == "*FIRST" then do; a = f~members; if a~items = 0 then call as400Escape "CPF9815", "There is no member in" f~qualified"."; m = a[1]; end
  lines = f~member(m); if lines == .nil then call as400Escape "CPF9815", "There is no member" m "in" f~qualified"."
  now = .nil; made = 0; bad = 0; stray = 0; i = 1
  do while i <= lines~items
    l = lines[i]~strip("T"); began = i; i += 1
    if l~strip == "" | l~strip == "/*" then iterate
    if l~left(2) == "//" then do
      t = l~substr(3)~strip; if t == "" then iterate                    /* an end of data where no data are */
      do while self~goesOn(t) & i <= lines~items; t = self~joined(t, lines[i]~strip("T")~strip("L", "/")); i += 1; end
      w = t~word(1)~upper
      select case w
        when "BCHJOB" then do; if now \== .nil then parse value self~enter(job, p, now) with a b; else do; a = 0; b = 0; end; made += a; bad += b; now = self~newDeck(t, began); end
        when "ENDBCHJOB" then do; if now == .nil then stray += 1; else do; parse value self~enter(job, p, now) with a b; made += a; bad += b; now = .nil; end; end
        when "ENDINP" then leave
        when "DATA" then do
          c = .nil; why = self~heard(job, t); if \why~isA(.String) then do; c = why~values; stop = c["ENDCHAR"]; end; else stop = "//"
          if stop~length > 25 | stop == "" then do; c = .nil; why = "ALC0402: ENDCHAR is 1 to 25 characters."; stop = "//"; end
          d = .array~new; closed = .false
          do while i <= lines~items; x = lines[i]; i += 1; if x~abbrev(stop) then do; closed = .true; if stop == "//" & x~strip \== "//" then i -= 1; leave; end; d~append(x); end
          if now == .nil then do; stray += 1; iterate; end
          if c == .nil then self~fault(now, began, why)
          else if \closed then self~fault(now, began, "The data have no end: no line begins with" stop)
          else do; n = c["FILE"]; do z over now["DATA"]; if z[1] == n & n \== "QINLINE" then self~fault(now, began, "Two inline files have the name" n); end; now["DATA"]~append(.array~of(n, c["FILETYPE"], d)); end
        end
        otherwise if now == .nil then stray += 1; else self~fault(now, began, "//"w "is no command of a job stream")
      end
      iterate
    end
    if now == .nil then do; stray += 1; iterate; end
    t = self~bare(l); do while t == .nil & i <= lines~items; l = l lines[i]~strip; i += 1; t = self~bare(l); end      /* a remark can have several lines */
    if t == .nil then do; self~fault(now, began, "A remark has no end"); iterate; end
    if t == "" then iterate; do while self~goesOn(t) & i <= lines~items; if lines[i]~left(2) == "//" then leave; t = self~joined(t, lines[i]~strip("T")); i += 1; end
    now["REQUESTS"]~append(.array~of(t, began))
  end
  if now \== .nil then do; parse value self~enter(job, p, now) with a b; made += a; bad += b; end
  if stray > 0 then job~send(.As400Message~new("*DIAG", "ALC0403", stray "lines stand outside of a job and are left out."))
  if made = 0 then call as400Escape "ALC0404", "No job is submitted from member" m "of" f~qualified"." bad "jobs of it have an error."
  t = made "jobs are submitted from member" m "of" f~qualified; if made = 1 then t = "One job is submitted from member" m "of" f~qualified; if bad > 0 then t = t", and" bad "with an error" word("are is", 1 + (bad = 1)) "not"; job~complete(t".")
/* A reader is a job of its own, with the user of who starts it: what it has to say goes to a message queue.  It is done at once, so nothing has to end it */
::method do_strdbrdr
  use strict arg job, p
  if p["FILE"]~library == "QTEMP" | p["JOBQ"]~library == "QTEMP" | p["MSGQ"]~library == "QTEMP" then call as400Escape "CPF3362", "QTEMP belongs to one job, and the reader is another."
  f = self~streamFile(job, p["FILE"]); if job~temporary~find(f~name, "*FILE") == f then call as400Escape "CPF3362", "QTEMP belongs to one job, and the reader is another."
  m = p["MBR"]; if m == "*FIRST" then do; if f~members~items = 0 then call as400Escape "CPF9815", "There is no member in" f~qualified"."; m = f~members[1]; end; else if f~member(m) == .nil then call as400Escape "CPF9815", "There is no member" m "in" f~qualified"."
  queue = job~locate(p["JOBQ"]~name, "*JOBQ", p["JOBQ"]~library, "*OBJOPR *ADD"); if p["MSGQ"]~name == "*REQUESTER" then to = self~system~queueOf(job~user~name); else to = job~locate(p["MSGQ"]~name, "*MSGQ", p["MSGQ"]~library, "*OBJOPR *ADD")
  name = p["RDR"]; if name == "*FILE" then name = f~name; r = self~system~newJob(name, job~user, "BATCH"); r~submitter = job~user; r~date = job~date; r~currentLibrary = job~currentLibrary; r~userList~empty; r~userList~appendAll(job~userList)
  job~complete("Reader" r "is started."); o = r~do("SBMDBJOB FILE("f~qualified") MBR("m") JOBQ("queue~qualified")")
  do x over r~log; if x~type == "*CMD" then iterate; y = .As400Message~new("*INFO", x~id, "Reader" name":" x~text); y~from = r~string; to~send(y); end; r~end
::method streamFile private
  use strict arg job, q
  f = job~locate(q~name, "*FILE", q~library, "*USE"); if \f~isA(.As400SourceFile) then call as400Escape "CPF3203", f~qualified "is no source file."; return f
::method goesOn private                    /* a command goes on in the next line, as in CL source */
  use strict arg t
  return wordPos(t~right(1), "+ -") > 0
::method bare private                      /* a command without its remarks; .nil: the last one is still open */
  use strict arg t
  out = ""; quote = .false; i = 1
  do while i <= t~length
    c = t~substr(i, 1); if c == "'" then quote = \quote
    if \quote & t~substr(i, 2) == "/*" then do; e = t~pos("*/", i + 2); if e = 0 then return .nil; i = e + 2; out = out" "; iterate; end
    out = out || c; i += 1
  end
  return out~strip
::method joined private                    /* + leaves the blanks at the beginning of the next line out, - does not */
  use strict arg t, next
  if t~right(1) == "+" then next = next~strip("L")
  return t~left(t~length - 1) || next
::method newDeck private
  use strict arg text, line
  d = .directory~new; d["HEAD"] = text; d["LINE"] = line; d["REQUESTS"] = .array~new; d["DATA"] = .array~new; d["FAULTS"] = .array~new; return d
::method fault private
  use strict arg deck, line, why
  deck["FAULTS"]~append("Line" line":" why"."~copies(why~right(1) \== "."))
::method heard private                     /* -> As400CommandCall, or why not */
  use strict arg job, t
  signal on syntax name wrong; return self~callOf(job, t)
wrong:
  return as400Caught(condition("O"))~string
::method enter private                     /* one job of the stream -> "1 0" it is submitted, "0 1" it is not, and a message says why */
  use strict arg job, p, deck
  if deck["FAULTS"]~items = 0 then do
    b = .nil; signal on syntax name wrong; b = self~batchJob(job, p, deck); return "1 0"
  end
  do f over deck["FAULTS"]; job~send(.As400Message~new("*DIAG", "ALC0405", "The job of line" deck["LINE"] "is not submitted." f)); end; return "0 1"
wrong:
  job~send(.As400Message~new("*DIAG", "ALC0405", "The job of line" deck["LINE"] "is not submitted." as400Caught(condition("O"))~string)); return "0 1"
::method batchJob private
  use strict arg job, p, deck
  v = self~callOf(job, deck["HEAD"])~values; system = self~system; reader = p["JOBQ"]
  jd = job~locate(v["JOBD"]~name, "*JOBD", v["JOBD"]~library, "*USE"); name = v["JOB"]; if name == "*JOBD" then name = jd~name
  q = v["JOBQ"]; if q~upper == "*RDR" | q~upper == "*JOBD" then q = reader; else q = self~qualifiedOf(q); queue = job~locate(q~name, "*JOBQ", q~library, "*OBJOPR *ADD")
  pri = v["JOBPTY"]; if pri == "*JOBD" then pri = 5; if \pri~datatype("W") then call as400Escape "CPD0084", "JOBPTY is 1 to 9."; if pri < 1 | pri > 9 then call as400Escape "CPD0084", "JOBPTY is 1 to 9."
  sev = v["ENDSEV"]; if sev == "*JOBD" then sev = 30; if \sev~datatype("W") then call as400Escape "CPD0084", "ENDSEV is 0 to 99."; if sev < 0 | sev > 99 then call as400Escape "CPD0084", "ENDSEV is 0 to 99."
  if v["SYNTAX"] \== "*NOCHK" & v["SYNTAX"] \== "*JOBD" then do r over deck["REQUESTS"]; c = self~heard(job, r[1]); if c~isA(.String) then call as400Escape "ALC0406", "SYNTAX: line" r[2]":" c; end
  u = job~user; lib = .nil; if v["CURLIB"] \== "*USRPRF" then lib = job~libraryNamed(v["CURLIB"])
  list = .nil; x = v["INLLIBL"]; if x~items > 0 then if x[1]~text~upper \== "*JOBD" then do; list = .array~new; do e over x; if e~text~upper == "*NONE" then iterate; list~append(job~libraryNamed(e~text)); end; end
  if list == .nil then do; list = .array~new; do n over jd~libraries~makeArray(" "); l = system~library(n); if l \== .nil then list~append(l); end; end
  do l over list; l~require(job, "*USE"); end; if lib \== .nil then lib~require(job, "*USE")
  b = system~newJob(name, u, "BATCH"); signal on syntax name undo
  b~submitter = u; b~status = "JOBQ"; b~date = job~date; b~priority = pri; b~held = v["HOLD"] == "*YES"; b~asks = v["INQMSGRPY"] == "*RQD"
  if lib \== .nil then b~currentLibrary = lib; b~userList~empty; b~userList~appendAll(list)
  s = .As400JobStream~new(b); s~endSeverity = sev; do r over deck["REQUESTS"]; s~requests~append(r[1]); end; b~stream = s
  do d over deck["DATA"]; if d[1] == "QINLINE" then s~holdUnnamed(d[2], d[3]); else s~holdNamed(d[1], d[2], d[3]); end
  b~commandText = s~first; queue~put(b); job~complete("Job" b "is submitted to" queue~qualified"."); return b
undo:
  m = as400Caught(condition("O")); b~end; raise syntax 93.900 array(m)
