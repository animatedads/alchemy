/* As400Rexx.cls - REXX/400: STRREXPRC runs a member of a source file, with the command environments *COMMAND and *EXECSQL.
 * Architecture: Tom Dyer ("use oorexx with a security manager and added commands as needed").  Code: Claude (Opus 5.6), January 2027.
 * The interpreter is ooRexx itself.  Nothing of the host is open to a procedure, by two locks:
 *   1. As400RexxText reads the source first.  What REXX/400 has not (messages ~, classes, .names, directives) is refused, and a function that is
 *      none of REXX/400's gets a name that only the gate answers.  The text of an INTERPRET goes the same way, when it runs.
 *   2. As400RexxGate is the Security Manager of the routine: every command, every external call and every stream comes to it.
 * The reader also puts small calls around a command, by which values go into the command and come back into variables: CL's &NAME and SQL's :NAME. */
::requires "As400Core.cls"
::requires "As400Services.cls"
::requires "As400Terminal.cls"
::requires "As400Printer.cls"

/* ---- the source, made ready ---- */
::class As400RexxText public inherit As400Module
::constant BIFS "ABBREV ABS ADDRESS ARG BITAND BITOR BITXOR B2X CENTER CENTRE COMPARE CONDITION COPIES C2D C2X DATATYPE DATE DELSTR DELWORD DIGITS D2C D2X ERRORTEXT FORM FORMAT FUZZ INSERT LASTPOS LEFT LENGTH MAX MIN OVERLAY POS QUEUED RANDOM REVERSE RIGHT SIGN SPACE STRIP SUBSTR SUBWORD SYMBOL TIME TRACE TRANSLATE TRUNC VALUE VERIFY WORD WORDINDEX WORDLENGTH WORDPOS WORDS XRANGE X2B X2C X2D CHANGESTR COUNTSTR LOWER UPPER"
::constant KEYWORDS "ADDRESS ARG CALL DO DROP ELSE END EXIT IF INTERPRET ITERATE LEAVE NOP NUMERIC OPTIONS OTHERWISE PARSE PROCEDURE PULL PUSH QUEUE RETURN SAY SELECT SIGNAL THEN TRACE WHEN"
::constant FOREIGN "EXPOSE FORWARD GUARD LOOP RAISE REPLY USE"      /* instructions of ooRexx that REXX/400 has not */
::constant LETTERS "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.!?_@#$"
::attribute lines get                      /* the program for ooRexx: as many lines as the source */
::attribute commands get                   /* number -> the clause as it was written */
::method init
  expose lines commands labels tokens at pending
  use strict arg source, commands = (.array~new), labels = (.set~new)
  lines = .array~new; do i = 1 to max(1, source~items); lines~append(""); end
  tokens = self~cut(source); self~clauses
::method wrong private
  use strict arg line, text
  call as400Escape "CPF7CFD", "Line" line":" text
/* .Array of .Array(kind, text, line): S symbol, Q string, O one sign, B blank, E end of a clause */
::method cut private
  use strict arg source
  out = .array~new; deep = 0; n = 0
  do l over source
    n += 1; i = 1
    do while i <= l~length
      if deep > 0 then do
        a = l~pos("/*", i); z = l~pos("*/", i); if z = 0 & a = 0 then leave
        if a > 0 & (z = 0 | a < z) then do; deep += 1; i = a + 2; end; else do; deep -= 1; i = z + 2; end; iterate
      end
      c = l~subChar(i)
      select
        when l~substr(i, 2) == "/*" then do; deep = 1; i += 2; if out~items > 0 then out~append(.array~of("C", "", n)); end
        when c == " " | c == "09"x then do; e = l~verify(" " || "09"x, "N", i); if e = 0 then e = l~length + 1; out~append(.array~of("B", " ", n)); i = e; end
        when c == "'" | c == '"' then do
          e = i; do forever; e = l~pos(c, e + 1); if e = 0 then self~wrong(n, "a string is not closed."); if l~subChar(e + 1) \== c then leave; e += 1; end
          out~append(.array~of("Q", l~substr(i, e - i + 1), n)); i = e + 1
        end
        when self~LETTERS~pos(c) > 0 then do
          e = l~verify(self~LETTERS, "N", i); if e = 0 then e = l~length + 1; w = l~substr(i, e - i); i = e
          if w~left(1) == "." & w~length > 1 then if "0123456789"~pos(w~subChar(2)) = 0 then self~wrong(n, w": REXX/400 has no classes and no environment symbols.")
          out~append(.array~of("S", w, n))
        end
        when c == ";" then do; out~append(.array~of("E", "", n)); i += 1; end
        when c == "~" | c == "[" | c == "]" then self~wrong(n, "the sign" c "sends a message to an object; REXX/400 has no objects.")
        when l~substr(i, 2) == "::" then self~wrong(n, "directives are not there in REXX/400.")
        otherwise do; out~append(.array~of("O", c, n)); i += 1; end
      end
    end
    if deep = 0 then do                    /* a comma at the end: the clause goes on */
      k = out~items; do while k > 0; if out[k][1] \== "B" & out[k][1] \== "C" then leave; k -= 1; end
      more = .false; if k > 0 then more = out[k][1] == "O" & wordPos(out[k][2], ", -") > 0 & out[k][3] = n
      if more then do; out[k] = .array~of("B", " ", n); end; else out~append(.array~of("E", "", n))
    end
  end
  if deep > 0 then self~wrong(n, "a comment is not closed.")
  return out
::method next private                      /* the place of the next token that is neither blank nor comment, or 0 */
  use strict arg t, i
  do k = i to t~items; if wordPos(t[k][1], "B C") = 0 then return k; end; return 0
::method clauses private
  expose tokens lines labels pending
  t = tokens; do k = 1 to t~items - 1      /* the labels first: a call of one of them stays in the program */
    if t[k][1] \== "S" & t[k][1] \== "Q" then iterate; n = self~next(t, k + 1); if n = 0 then iterate; if t[n][1] == "O" & t[n][2] == ":" then labels~put(self~nameOf(t[k]))
  end
  clause = .array~new; test = .false; pending = .false; self~state = ""
  do k = 1 to t~items
    x = t[k]; if clause~items = 0 & wordPos(x[1], "B C") > 0 then iterate
    if x[1] == "E" then do; if clause~items > 0 then self~clause(clause, ";"); clause = .array~new; test = .false; iterate; end
    clause~append(x); w = ""; if x[1] == "S" then w = x[2]~upper
    if clause~items = 1 then do
      n = self~next(t, k + 1); sign = ""; if n > 0 then if t[n][1] == "O" then sign = t[n][2]
      if sign == ":" & wordPos(x[1], "S Q") > 0 then do; k = n; self~put(x[3], x[2]":"); pending = .true; clause = .array~new; iterate; end
      if sign == "=" then iterate
      if wordPos(w, "IF WHEN") > 0 then test = .true
      if wordPos(w, "THEN ELSE OTHERWISE") > 0 then do; self~put(x[3], w~lower" "); self~state = w; clause = .array~new; end
      iterate
    end
    if test & w == "THEN" then do; self~clause(clause, " "); self~state = "THEN"; clause = .array~new; test = .false; end
  end
::attribute state private                  /* THEN or ELSE: the next clause is one instruction */
::method put private
  expose lines
  use strict arg n, text
  lines[n] = lines[n] || text
::method nameOf private
  use strict arg x
  if x[1] == "S" then return x[2]~upper; q = x[2]~left(1); return x[2]~substr(2, x[2]~length - 2)~changeStr(q || q, q)
::method plain private                     /* the tokens as text */
  use strict arg t, from = 1, last = (t~items)
  out = .mutableBuffer~new; do k = from to last; if t[k][1] == "C" then out~append("/**/"); else out~append(t[k][2]); end; return out~string
::constant TICK "if 'A4_TICK'() then exit; "
::method clause private
  expose commands labels pending
  use strict arg t, tail
  line = t[1][3]; w = ""; if t[1][1] == "S" then w = t[1][2]~upper; n = self~next(t, 2); sign = ""; if n > 0 then if t[n][1] == "O" then sign = t[n][2]
  alone = wordPos(self~state, "THEN ELSE") > 0; self~state = ""
  assigns = w \== "" & (sign == "=" | (n > 0 & n < t~items & "+-*/%|&"~pos(sign) > 0 & sign \== "" & t[min(n + 1, t~items)][2] == "="))
  known = \assigns & wordPos(w, self~KEYWORDS) > 0 & w \== ""
  if \assigns & w \== "" & wordPos(w, self~FOREIGN) > 0 then self~wrong(line, w "is an instruction of ooRexx, not of REXX/400.")
  before = ""; after = ""
  if pending then do; pending = .false; if \assigns & wordPos(w, "END WHEN") > 0 then nop; else if \assigns & w == "PROCEDURE" then after = self~TICK; else before = self~TICK; end
  select
    when assigns then text = self~functions(t, 1)
    when \known then do; self~put(line, before || self~command(t, 1, "", alone) || tail" "); return; end
    when w == "INTERPRET" then text = "interpret 'A4_CHECK'("self~functions(t, 2)~strip")"
    when w == "DO" then do; text = self~functions(t, 2, "TO BY FOR WHILE UNTIL FOREVER"); text = t[1][2] || text; after = after || self~TICK; end
    when w == "PARSE" then text = self~parsed(t)
    when wordPos(w, "ARG PULL DROP PROCEDURE END ITERATE LEAVE SELECT NOP") > 0 then text = self~plain(t)
    when w == "CALL" then text = self~called(t, n)
    when w == "ADDRESS" then do
      if n = 0 then text = self~plain(t)
      else if t[n][2]~upper == "VALUE" | t[n][2] == "(" then do; k = n; if t[n][2] \== "(" then k = n + 1; text = "address value" self~functions(t, k); end
      else do
        m = self~next(t, n + 1); if m = 0 then text = self~plain(t)
        else do; if t[m][2]~upper == "WITH" then self~wrong(line, "ADDRESS ... WITH is not there in REXX/400.")
          e = self~nameOf(t[n]); self~put(line, before || self~command(t, m, "'"e~changeStr("'", "''")"'", alone) || tail" "); return; end
      end
    end
    when wordPos(w, "SIGNAL TRACE NUMERIC") > 0 then text = t[1][2] || self~functions(t, 2, "VALUE DIGITS FORM FUZZ")
    otherwise text = t[1][2] || self~functions(t, 2)
  end
  self~put(line, before || text || tail" " || after)
::method parsed private                    /* only what stands between VALUE and WITH is an expression */
  use strict arg t
  v = 0; w = 0; do k = 2 to t~items; if t[k][1] \== "S" then iterate; u = t[k][2]~upper; if wordPos(u, "UPPER LOWER CASELESS") > 0 & v = 0 then iterate; if v = 0 then v = k; else if u == "WITH" & t[v][2]~upper == "VALUE" & w = 0 then w = k; end
  if v = 0 then return self~plain(t); u = t[v][2]~upper
  if u == "SOURCE" then return self~plain(t, 1, v - 1) "value 'A4_SOURCE'() with" self~plain(t, v + 1)
  if u \== "VALUE" then return self~plain(t); if w = 0 then w = t~items + 1
  e = .array~new; do k = v + 1 to w - 1; e~append(t[k]); end; return self~plain(t, 1, v) self~functions(e, 1) self~plain(t, w)
::method called private
  expose labels
  use strict arg t, n
  if n = 0 then return self~plain(t); line = t[1][3]; if t[n][1] == "O" then self~wrong(line, "CALL needs the name of a routine."); u = self~nameOf(t[n])
  if t[n][1] == "S" & wordPos(u, "ON OFF") > 0 then return self~plain(t)
  if t[n][1] == "S" & labels~hasIndex(u) then return "call" t[n][2] self~functions(t, n + 1)
  if u == "VALUE" then do; c = 0; d = 0; do k = n + 1 to t~items; if t[k][2] == "(" then d += 1; if t[k][2] == ")" then d -= 1; if t[k][2] == "," & d = 0 then c += 1; end; if c > 1 then self~wrong(line, "VALUE takes two arguments in REXX/400."); end
  return "call" self~renamed(u) self~functions(t, n + 1)
::method renamed private
  use strict arg u
  if u == "SOURCELINE" then return "'A4_SOURCELINE'"; if wordPos(u, self~BIFS) > 0 then return "'"u"'"; return "'A4X_"u~changeStr("'", "''")"'"
::method functions private                 /* an expression: a name right before a bracket is a function */
  expose labels
  use strict arg t, from, free = ""
  out = .mutableBuffer~new
  do k = from to t~items
    x = t[k]; if x[1] == "C" then do; out~append("/**/"); iterate; end
    if k < t~items & wordPos(x[1], "S Q") > 0 then if t[k + 1][2] == "(" then do
      u = self~nameOf(x)
      if x[1] == "S" & (labels~hasIndex(u) | wordPos(u, free) > 0) then do; out~append(x[2]); iterate; end
      if u == "VALUE" then do; c = 0; d = 0; do j = k + 1 to t~items; if t[j][1] \== "O" then iterate; if t[j][2] == "(" then d += 1; if t[j][2] == ")" then do; d -= 1; if d = 0 then leave; end; if t[j][2] == "," & d = 1 then c += 1; end; if c > 1 then self~wrong(x[3], "VALUE takes two arguments in REXX/400."); end
      if k > from then if t[k - 1][1] == "Q" then out~append("/**/"); out~append(self~renamed(u)); iterate      /* two strings side by side would be one */
    end
    out~append(x[2])
  end
  return out~string
::method command private
  expose commands
  use strict arg t, from, env, alone
  commands~append(self~plain(t)~strip); n = commands~items; e = env; if e == "" then e = "address()"; a = ""; if env \== "" then a = "address" env" "
  s = "if 'A4_ASK'("n"," e"," self~functions(t, from)~strip") then nop; interpret 'A4_GIVE'(); interpret 'A4_TAKE'();" a"('A4_TEXT'("n"))"
  if alone then return "do label A4_G;" s"; end A4_G"; return s

/* ---- the lock: the Security Manager ---- */
::class As400RexxGate
::method init
  expose run
  use strict arg run
::method call unguarded
  expose run
  use strict arg info
  n = info["NAME"]; a = info["ARGUMENTS"]
  if n~abbrev("A4_") then do; info["RESULT"] = run~gate(n~substr(4), a); return .true; end
  if n~abbrev("A4X_") then n = n~substr(5)
  r = run~external(n, a); if r~items > 0 then info["RESULT"] = r[1]; return .true
::method command unguarded
  expose run
  use strict arg info
  r = run~answerOf(info["ADDRESS"], info["COMMAND"]); info["RC"] = r[1]; if r[2] \== "" then info[r[2]] = .true; return .true
::method stream unguarded                  /* REXX/400 has no streams: STDIN and STDOUT, and OVRDBF */
  use strict arg info
  raise syntax 43.1 array(info["NAME"])
::method requires unguarded
  use strict arg info
  raise syntax 43.1 array(info["NAME"])
::method unknown unguarded                 /* METHOD, LOCAL, ENVIRONMENT: the reader lets nothing through that needs them */
  return .false

/* ---- what stands for the console of ooRexx while a procedure runs ---- */
::class As400RexxSink
::method init
  expose run name hiding
  use strict arg run, name
  hiding = .false
::attribute hiding get unguarded
::method lineOut unguarded
  expose run name hiding
  use arg text = ""
  text = text~makeString                   /* a line of TRACE comes as a TraceObject */
  if name == "STDERR" then do              /* the lines of TRACE, without those of the reader's own calls */
    if text~pos(" *-* ") > 0 then do
      hiding = .false; p = text~pos("'A4_TEXT'("); if p = 0 & run~busy then hiding = .true; else if p > 0 then do; run~busy = .false; parse value text~substr(p) with "(" n ")"; text = text~left(text~pos("*-*") + 3) || run~clauseText(n); end
      else if text~pos("A4_") > 0 then hiding = .true
    end
    if hiding then return 0; if text~pos("A4_") > 0 then return 0; text = text~strip("T", ";")
  end
  run~said(name, text); return 0
::method say unguarded
  use arg text = ""
  return self~lineOut(text)
::method unknown unguarded
  return 0
::class As400RexxKeys
::method init
  expose run trace
  use strict arg run, trace = .nil
::method lineIn unguarded
  expose run trace
  if trace \== .nil then if trace~hiding then return ""; return run~typed
::method unknown unguarded
  return ""
::class As400RexxQueue public              /* the external data queue of a job: what one procedure leaves the next one finds */
::method init
  expose l
  l = .array~new
::method push unguarded
  expose l
  use arg t = ""
  l~insert(t, .nil)
::method queue unguarded
  expose l
  use arg t = ""
  l~append(t)
::method queued unguarded
  expose l
  return l~items
::method pull unguarded
  expose l
  if l~items = 0 then return .nil; return l~delete(1)
::method lineIn unguarded
  expose l
  if l~items = 0 then return .input~lineIn; return l~delete(1)
::method unknown unguarded
  return ""

/* ---- a call of it ----
 * With a person at the display the procedure has a thread of its own, and only one of the two ever runs: at a PULL it stands still until the answer is
 * there.  Whatever touches the platform is done by the job's own thread (serve). */
::class As400RexxRun public inherit As400Module
::attribute status get unguarded           /* NEW RUNNING WAITING ENDED */
::attribute escape get unguarded
::attribute screen get unguarded           /* the lines for the display */
::attribute name get unguarded
::attribute busy unguarded                 /* between the reader's calls before a command and the command: nothing of it is traced */
::method init
  expose ticks steps job file name parm env inter status escape screen held stopped gate sink errors keys debug calls texts asked wish mine yours queue began limit sql input inputAt paper exitValue current
  use strict arg job, file, name, parm, env, inter
  self~busy = .false; status = "NEW"; escape = .nil; screen = .array~new; paper = .array~new; held = .array~new; stopped = .false; calls = .array~new; texts = .directory~new; asked = .nil; wish = .nil; current = .nil
  gate = .As400RexxGate~new(self); sink = .As400RexxSink~new(self, "STDOUT"); errors = .As400RexxSink~new(self, "STDERR"); keys = .As400RexxKeys~new(self); debug = .As400RexxKeys~new(self, errors)
  mine = .EventSemaphore~new; yours = .EventSemaphore~new; if job~rexxQueue == .nil then job~rexxQueue = .As400RexxQueue~new; queue = job~rexxQueue
  ticks = 0; steps = job~system~callSteps; limit = job~system~callSeconds; began = time("S"); sql = .As400RexxSql~new(job, self); input = .nil; inputAt = 0; exitValue = ""
  self~prepare(name)
::method prepare private unguarded         /* a member -> what runs; once for each */
  expose file texts
  use strict arg n
  if texts[n] \== .nil then return texts[n]; l = file~member(n); if l == .nil then return .nil
  t = .As400RexxText~new(l, self~clausesSoFar); texts[n] = .array~of(t~lines, l); return texts[n]
::method clausesSoFar private unguarded
  expose clauses
  if \var("CLAUSES") then clauses = .array~new; return clauses
::method clauseText unguarded
  use strict arg n
  c = self~clausesSoFar[n]; if c == .nil then return ""; return c
/* ---- the two threads ---- */
::method go unguarded
  expose inter status job
  status = "RUNNING"; began = time("S")
  if inter then do; self~start("work"); self~serve; end; else self~work
  if status == "ENDED" then self~deliver
::method work unguarded
  expose name parm env status escape exitValue inter yours
  self~open; signal on syntax name wrong; signal on novalue name wrong; args = .array~new; if parm \== "" then args~append(parm)
  exitValue = self~perform(name, "COMMAND", args, env); signal off syntax; self~shut; self~over; return
wrong:
  c = condition("O"); self~shut; self~failed(c); self~over
::method over private unguarded
  expose status inter yours
  status = "ENDED"; if inter then yours~post
::method serve private unguarded           /* the job's thread: what the procedure wishes, until it waits for a person or is over */
  expose status wish mine yours
  do forever
    yours~wait; yours~reset; if status \== "RUNNING" then return
    w = wish; w["RESULT"] = self~doneHere(w["WHAT"], w["ARGS"]); mine~post
  end
::method wished private unguarded          /* from the procedure: done by the thread of the job.  A refusal comes back as an As400Message */
  expose inter wish mine yours
  use strict arg what, args
  if \inter then return self~doneHere(what, args)
  wish = .directory~new; wish["WHAT"] = what; wish["ARGS"] = args; w = wish; self~shut; yours~post; mine~wait; mine~reset; self~open; return w["RESULT"]
::method doneHere private unguarded
  expose job sql
  use strict arg what, a
  signal on syntax name refused; self~deliver
  select case what
    when "CL" then do; n = job~shown~items; signal on syntax name clRefused; g = job~fromProgram(a[1]); self~take(n); return g; end
    when "SQL" then do; n = job~shown~items; r = sql~do(a[1], a[2]); l = job~shown; do while l~items > n; l~delete(l~items); end; return r; end
    when "MEMBER" then return self~prepare(a[1])
    when "INPUT" then return self~fromFile
  end
clRefused: c = condition("O"); self~take(n); return as400Caught(c)
refused: return as400Caught(condition("O"))
::method take private unguarded            /* what a command showed stands where it was given */
  expose job screen paper
  use strict arg n
  l = job~shown; do while l~items > n; x = l~delete(n + 1); if job~kind == "INTER" then screen~append(x); else paper~append(x); end
::method open private unguarded
  expose sink errors keys debug queue kept
  kept = .local["STDQUE"]; .local["STDQUE"] = queue; .output~destination(sink); .traceOutput~destination(errors); .input~destination(keys); .debugInput~destination(debug)
::method shut private unguarded
  expose kept
  .local["STDQUE"] = kept; .output~destination; .traceOutput~destination; .input~destination; .debugInput~destination
::method failed private unguarded          /* nobody in the procedure took the condition */
  expose escape name calls stopped texts
  use strict arg c
  if stopped then return; m = .nil; a = c~additional; if a \== .nil then if a~isA(.array) then if a~items > 0 then if a[1]~isA(.As400Message) then m = a[1]
  if m \== .nil then do; escape = m; return; end
  t = c~message; if t == .nil then t = c~errorText; if t == .nil then t = c~condition; w = c~position; if w == .nil then w = "?"; f = c~stackFrames; if f \== .nil then do x over f; if x~type == "ROUTINE" & x~line \== .nil then if texts[x~name] \== .nil then do; w = x~line; leave; end; end
  self~said("STDERR", "Error" c~code "running" name", line" w":" t); escape = .As400Message~new("*ESCAPE", "CPF7CFD", "Error occurred running REXX procedure" name": line" w":" t, name)
/* ---- a procedure, the first or one that was called ---- */
::method perform private unguarded
  expose gate calls file env
  use strict arg n, how, args, first
  p = self~prepare(n); if p == .nil then call as400Escape "CPF7CF2", "REXX procedure" n "not found."
  l = p[1]~section(1); l[1] = "address '"first"';" l[1]; r = .routine~new(n, l); r~setSecurityManager(gate)
  calls~append(.array~of(n, how)); signal on syntax name on; drop result; r~callWith(args); v = ""; if var("RESULT") then v = result; calls~delete(calls~items); return v
on: calls~delete(calls~items); raise propagate
::method external unguarded                /* a function that is not in the program: another member of its source file.  -> .Array with its value, or empty */
  expose calls job
  use strict arg n, args
  n = n~upper; if n == "GETENV" & job~cgi \== .nil then do; if args~items \= 1 then raise syntax 40.4 array(n, 1); return .array~of(job~cgi~value(args[1]~string~upper)); end      /* ours: a page of the HTTP server */
  p = self~wished("MEMBER", .array~of(n)); if p~isA(.As400Message) then raise syntax 93.900 array(p); if p == .nil then raise syntax 43.1 array(n)
  if calls~items > 50 then raise syntax 11.1; return .array~of(self~perform(n, "SUBROUTINE", args, "*COMMAND"))
/* ---- what the reader put into the program ---- */
::method gate unguarded
  expose ticks steps asked calls stopped texts limit began done current
  use strict arg what, a
  select case what
    when "TICK" then do
      if stopped then return 1; ticks += 1; if ticks > steps then do; self~halt("ALC0003", "The REXX procedure was ended after" steps "turns of its loops, calls and commands: that is all this machine gives one call. Is there a loop that does not end?"); return 1; end; if limit > 0 then do; s = time("S") - began; if s < 0 then s += 86400; if s > limit then do; self~halt("ALC0003", "The REXX procedure was ended after" limit "seconds. Is there a loop that does not end?"); return 1; end; end
      return 0
    end
    when "ASK" then do; self~busy = .true; asked = .directory~new; asked["ENV"] = a[2]~strip~upper; asked["TEXT"] = a[3]~string; asked["VALUES"] = .directory~new; done = .nil; return 0; end
    when "GIVE" then do; t = ""; do n over self~namesIn(asked["ENV"], asked["TEXT"]); t = t "if 'A4_HAVE'('"n"', symbol('"n"'), value('"n"')) then nop;"; end; if t == "" then return "nop"; return t; end
    when "HAVE" then do; if a[2] == "VAR" then asked["VALUES"][a[1]] = a[3]~string; return 0; end
    when "TAKE" then do
      r = self~execute(asked["ENV"], asked["TEXT"], asked["VALUES"]); done = r; t = ""
      do n over r[3]~allIndexes~sort; v = r[3][n]; if v~datatype("W") & v~length < 10 then t = t n "= '"v"';"; else t = t n "= '"v~c2x"'x;"; end; if t == "" then return "nop"; return t
    end
    when "TEXT" then do; self~busy = .false; return asked["TEXT"]; end
    when "CHECK" then do; x = .As400RexxText~new(.array~of(a[1]~string), self~clausesSoFar, .set~new); return x~lines[1]; end
    when "SOURCE" then return "OS/400" calls~lastItem[2] calls~lastItem[1] self~place
    when "SOURCELINE" then do; l = texts[calls~lastItem[1]][2]; if a~items = 0 then return l~items; if \a[1]~datatype("W") then raise syntax 40.12 array("SOURCELINE", 1, a[1]); if a[1] < 1 | a[1] > l~items then raise syntax 40.34 array(a[1], l~items); return l[a[1]]; end
    otherwise raise syntax 43.1 array(what)
  end
::method place private unguarded
  expose file
  parse value file~qualified with l "/" f; return f l
::method answerOf unguarded                /* what the command gave: it was done a moment ago, and its variables are set */
  expose done
  use strict arg env, text
  if var("DONE") then if done \== .nil then do; r = done; done = .nil; return r; end
  return self~execute(env~upper, text, .directory~new)
::method halt private unguarded
  expose stopped escape
  use strict arg id, text
  stopped = .true; escape = .As400Message~new("*ESCAPE", id, text)
/* ---- the environments: -> .Array(RC, "", ERROR or FAILURE, .Directory of variables) ---- */
::method execute private unguarded
  use strict arg env, text, values
  none = .directory~new
  select case env
    when "*COMMAND", "COMMAND" then return self~cl(text, values)
    when "*EXECSQL", "EXECSQL" then do; t = text~strip; if t~word(1)~upper == "EXECSQL" then t = t~subWord(2); r = self~wished("SQL", .array~of(t, values)); if r~isA(.As400Message) then return .array~of(-100, "FAILURE", none); return r; end
    otherwise do; self~said("STDERR", "The command environment" env "is not there: *COMMAND and *EXECSQL are."); return .array~of(-3, "FAILURE", none); end
  end
::method namesIn private unguarded         /* &NAME of CL, :NAME of SQL, never within quotes */
  use strict arg env, text
  sign = word("& :", 1 + (wordPos(env, "*EXECSQL EXECSQL") > 0)); out = .array~new
  do x over self~class~marked(text, sign); n = x[1]; if \out~hasItem(n) then out~append(n); end; return out
::method marked class                      /* .Array of .Array(name, from, length with the sign) */
  use strict arg text, sign
  out = .array~new; quote = ""; i = 1
  do while i <= text~length
    c = text~subChar(i); if quote \== "" then do; if c == quote then quote = ""; i += 1; iterate; end
    if c == "'" | c == '"' then do; quote = c; i += 1; iterate; end
    if c == sign then do
      e = text~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_@#$.!?", "N", i + 1); if e = 0 then e = text~length + 1; n = text~substr(i + 1, e - i - 1)~upper~strip("T", ".")
      if n \== "" then if n~datatype("S") & "0123456789"~pos(n~left(1)) = 0 then out~append(.array~of(n, i, n~length + 1)); i = i + 1 + n~length; iterate
    end
    i += 1
  end
  return out
::method cl private unguarded
  use strict arg text, values
  out = .directory~new; back = .directory~new; t = text
  m = self~class~marked(t, "&")
  do k = m~items to 1 by -1                /* from the end, so that the places stay right */
    parse value m[k]~makeString("L", " ") with n p l; before = t~left(p - 1); after = t~substr(p + l)
    key = ""; if before~right(1) == "(" & after~left(1) == ")" then key = before~left(before~length - 1)~translate(" ", "()")~word(before~left(before~length - 1)~translate(" ", "()")~words)~upper
    if self~class~gives(t~word(1)~upper, key) then do; back[key] = n; t = before"'&"n"'"after; iterate; end
    v = values[n]; if v == .nil then v = n
    if before~right(1) == "/" | after~left(1) == "/" | v~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_#@$*.+-/") = 0 & v \== "" then t = before || v || after; else t = before"'"v~changeStr("'", "''")"'"after
  end
  g = self~wished("CL", .array~of(t))
  if g~isA(.As400Message) then do
    id = g~id; if wordPos(id, "CPF0001 CPF9999") > 0 then return .array~of(id, "FAILURE", out); if id~abbrev("CPD") | id == "ALC0040" then return .array~of("CPF0001", "FAILURE", out)
    return .array~of(id, "ERROR", out)
  end
  do k over back; v = g[k]; if v \== .nil then out[back[k]] = v~string; end
  return .array~of(0, "", out)
::method gives class                       /* does this parameter of this command give a value back? */
  use strict arg command, key
  command = command~substr(command~lastPos("/") + 1); if key~pos("RTN") > 0 then return .true
  if command == "RTVJOBA" then return .true; return wordPos(command"."key, "RCVDTAQ.DATA RCVDTAQ.LEN GETMQMSG.MSG GETMQMSG.CORRELID GETMQMSG.REPLYTOQ") > 0
/* ---- STDIN STDOUT STDERR ---- */
::method said unguarded
  expose held
  use strict arg name, text
  held~append(.array~of(name, text~string))
::method deliver unguarded                 /* by the thread of the job */
  expose held job screen paper escape stopped
  l = held; held = .array~new; files = .identityTable~new
  do x over l
    f = self~overridden(x[1]); if f == .nil & job~cgi \== .nil then do; job~cgi~said(x[1], x[2]); iterate; end; if f == .nil then do; if job~kind == "INTER" then screen~append(x[2]); else paper~append(x[2]); iterate; end
    if files[f] == .nil then files[f] = .array~new; files[f]~append(x[2])
  end
  signal on syntax name cannot
  do f over files~allIndexes
    if f~isA(.As400PrinterFile) then do; q = job~system~library("QGPL")~find("QPRINT", "*OUTQ"); if self~paperOf(f) == .nil then ignore = self~paperOf(f, q~spool(f~name, job~string, .array~new)); self~paperOf(f)~lines~appendAll(files[f]); iterate; end
    f~require(job, "*OBJOPR *ADD"); job~system~locks~need(job, f, "*SHRUPD"); rows = .array~new; do t over files[f]; rows~append(self~record(f, t)); end; f~add(rows)
  end
  return
cannot: m = as400Caught(condition("O")); stopped = .true; if escape == .nil then escape = m
::method paperOf private unguarded
  expose papers
  use strict arg f, s = .nil
  if \var("PAPERS") then papers = .identityTable~new; if s \== .nil then papers[f] = s; return papers[f]
::method overridden private unguarded
  expose job
  use strict arg name
  if job~overrides[name] == .nil then return .nil; return job~fileFor(name)
::method record private unguarded          /* a line as the fields of a file: text only, each at its place */
  use strict arg f, t
  out = .array~new; do x over f~definition~fields; if x~type \== "A" then call as400Escape "CPF5035", f~qualified "has the number" x~name": STDOUT writes into fields of characters."; out~append(t~substr(x~from, x~digits)~strip("T")); end; return out
::method fromFile private unguarded        /* the next record of the file that OVRDBF put under STDIN, or .nil: no file */
  expose input inputAt job
  f = self~overridden("STDIN"); if f == .nil then do; if job~cgi \== .nil then return job~cgi~line; return .nil; end
  if input == .nil then do; f~require(job, "*OBJOPR *READ"); input = .array~new; do r over f~rows; t = ""; i = 0; do x over f~definition~fields; i += 1; t = t~overlay(r[i], x~from); end; input~append(t); end; end
  inputAt += 1; if inputAt > input~items then return ""; return input[inputAt]
::method typed unguarded                   /* PULL with an empty queue, and PARSE LINEIN */
  expose inter status answer mine yours stopped
  if stopped then return ""; v = self~wished("INPUT", .array~new); if v~isA(.As400Message) then do; stopped = .true; return ""; end; if v \== .nil then return v
  if \inter then return ""                 /* nobody is there: the end of the input */
  self~shut; status = "WAITING"; answer = ""; yours~post; mine~wait; mine~reset; self~open; return answer
::method answer unguarded                  /* the person typed a line */
  expose status answer mine screen began
  use strict arg text
  screen = .array~new; began = time("S"); answer = text; status = "RUNNING"; mine~post; self~serve; if status == "ENDED" then self~deliver
::method interrupt unguarded
  expose status stopped mine
  if status \== "WAITING" then return; self~halt("CPF1240", "The REXX procedure was ended."); status = "RUNNING"; mine~post; self~serve; self~deliver
::method conclude unguarded                /* as the command STRREXPRC ends */
  expose name escape exitValue job screen paper
  if paper~items > 0 then do; f = job~system~library("QGPL")~find("QPRINT", "*OUTQ")~spool(name, job~string, paper); paper = .array~new; job~complete("Spooled file" f~name "number" f~number "is in QGPL/QPRINT."); end
  if escape == .nil & exitValue \== "" & exitValue \== 0 then escape = .As400Message~new("*ESCAPE", "CPF7CFF", "REXX procedure" name "ended; return code" exitValue".", exitValue)
  if escape \== .nil then do; e = escape; raise syntax 93.900 array(e); end
::method showAll unguarded
  expose screen job
  job~show(screen); screen = .array~new

/* ---- *EXECSQL ---- */
::class As400RexxSql inherit As400Module
::constant TYPES "CHAR 452 VARCHAR 448 DECIMAL 484 NUMERIC 488 INTEGER 496 SMALLINT 500 BIGINT 492 DATE 384 TIME 388 TIMESTAMP 392"      /* the numbers of an SQLDA */
::constant NOT_HERE "ALLOCATE ASSOCIATE BEGIN CONNECT DISCONNECT DEALLOCATE FREE GET HOLD INCLUDE MERGE SIGNAL VALUES WHENEVER SELECT WITH"
::method init
  expose job run statements cursors session
  use strict arg job, run
  statements = .directory~new; cursors = .directory~new; session = .As400SqlSession~new(job)
::method do                                /* -> .Array(RC, "", ERROR or FAILURE, variables) */
  use strict arg text, values
  out = .directory~new; signal on syntax name refused; n = self~carry(text~strip~strip("T", ";")~strip, values, out)
  self~area(out, n[1], word("00000 02000", 1 + (n[1] = 100)), "", n[2]); return .array~of(10 * (n[1] > 0), "", out)      /* RC as IBM has it: 0, 10 a warning, -10 an error of SQL, -100 one of the way to it */
refused:
  m = as400Caught(condition("O")); s = as400SqlState(m); out = .directory~new; self~area(out, s[2], s[1], s[3], 0); return .array~of(-10, "ERROR", out)
::method area private
  use strict arg out, code, state, text, count
  out["SQLCODE"] = code; out["SQLSTATE"] = state; out["SQLERRMC"] = text~left(min(70, text~length)); out["SQLERRP"] = "QSQ"; do i = 1 to 6; out["SQLERRD."i] = 0; end; out["SQLERRD.3"] = count; do i = 0 to 10; out["SQLWARN."i] = " "; end
::method hosts private                     /* ":A :B, :C" -> .Array of .Array(name, indicator or "") */
  use strict arg text
  out = .array~new; do one over text~makeArray(","); m = .As400RexxRun~marked(one, ":"); if m~items = 0 then call as400Escape "SQL0104", "A host variable begins with a colon:" one~strip"."; i = ""; if m~items > 1 then i = m[2][1]; out~append(.array~of(m[1][1], i)); end; return out
::method valuesOf private
  use strict arg text, values
  out = .array~new; do h over self~hosts(text); if h[2] \== "" then do; i = values[h[2]]; if i \== .nil then if i~datatype("N") then if i < 0 then do; out~append(.nil); iterate; end; end
    v = values[h[1]]; if v == .nil then call as400Escape "SQL0312", "The REXX variable" h[1] "has no value."; out~append(v); end; return out
::method textFrom private                  /* FROM :X, or the text itself */
  use strict arg t, values
  t = t~strip; if t~left(1) == ":" then return self~valuesOf(t, values)[1]; return t
::method named private
  use strict arg table, name, what
  x = table[name~upper]; if x == .nil then call as400Escape word("SQL0518 SQL0504", 1 + (what == "cursor")), "The" what name~upper "is not" word("prepared declared", 1 + (what == "cursor"))"."; return x
::method carry private                     /* -> .Array(SQLCODE, rows) */
  expose statements cursors job session
  use strict arg text, values, out
  verb = text~word(1)~upper; w2 = text~word(2)~upper; rest = text~subWord(2)
  select
    when verb == "PREPARE" then do; name = w2; p = text~caselessPos(" FROM "); if p = 0 then call as400Escape "SQL0104", "PREPARE name FROM :variable."; statements[name] = self~textFrom(text~substr(p + 6), values); return .array~of(0, 0); end
    when verb == "DECLARE" then do; p = text~caselessPos(" CURSOR "); q = text~caselessPos(" FOR ", max(1, p)); if p = 0 | q = 0 then call as400Escape "SQL0084", "DECLARE" w2 "is not modelled in a REXX procedure; DECLARE name CURSOR FOR is."
      s = text~substr(q + 5)~strip; c = .directory~new; c["FOR"] = s; c["ROWS"] = .nil; cursors[w2] = c; return .array~of(0, 0); end
    when verb == "OPEN" then do
      c = self~named(cursors, w2, "cursor"); if c["ROWS"] \== .nil then call as400Escape "SQL0502", "The cursor" w2 "is open."
      s = c["FOR"]; if wordPos(s~word(1)~upper, "SELECT WITH VALUES") = 0 then s = self~named(statements, s, "statement"); else self~noHosts(s)
      v = .array~new; if text~word(3)~upper == "USING" then v = self~valuesOf(text~subWord(4), values); a = self~run(s, v); if \a~isQuery then call as400Escape "SQL0517", "The cursor" w2 "is not for a SELECT."; c["ROWS"] = a~rows; c["COLUMNS"] = a~columns; c["AT"] = 0; return .array~of(0, 0)
    end
    when verb == "FETCH" then do
      parse value text~subWord(2) with head (out1) tail; out1 = "INTO"; p = text~caselessPos(" INTO "); if p = 0 then call as400Escape "SQL0104", "FETCH cursor INTO :variable."; h = text~left(p)~strip; n = h~word(h~words)~upper; h = h~subWord(2, h~words - 2)~upper
      if h \== "" & h \== "NEXT" & h \== "NEXT FROM" & h \== "FROM" then call as400Escape "SQL0084", "FETCH" h "is not modelled: a cursor goes forward."
      c = self~named(cursors, n, "cursor"); if c["ROWS"] == .nil then call as400Escape "SQL0501", "The cursor" n "is not open."
      if c["AT"] >= c["ROWS"]~items then return .array~of(100, 0); into = self~hosts(text~substr(p + 6)); r = c["ROWS"][c["AT"] + 1]; if into~items > c["COLUMNS"]~items then call as400Escape "SQL0313", "There are more variables than columns."; c["AT"] += 1
      do i = 1 to into~items; v = r[i]; if v == .nil then do; if into[i][2] == "" then call as400Escape "SQL0305", "Column" i "is null, and there is no indicator variable."; out[into[i][2]] = -1; iterate; end; out[into[i][1]] = v; if into[i][2] \== "" then out[into[i][2]] = 0; end
      return .array~of(0, 1)
    end
    when verb == "CLOSE" then do; c = self~named(cursors, w2, "cursor"); if c["ROWS"] == .nil then call as400Escape "SQL0501", "The cursor" w2 "is not open."; c["ROWS"] = .nil; return .array~of(0, 0); end
    when verb == "EXECUTE" & w2 == "IMMEDIATE" then return self~counted(self~run(self~textFrom(text~subWord(3), values), .array~new))
    when verb == "EXECUTE" then do; s = self~named(statements, w2, "statement"); v = .array~new; if text~word(3)~upper == "USING" then v = self~valuesOf(text~subWord(4), values); return self~counted(self~run(s, v)); end
    when verb == "DESCRIBE" then do
      p = text~caselessPos(" INTO "); if p = 0 then call as400Escape "SQL0104", "DESCRIBE statement INTO name."; d = text~substr(p + 6)~strip~strip("L", ":")~upper; n = session~describe(self~named(statements, w2, "statement")); if n == .nil then do; out[d".SQLD"] = 0; return .array~of(0, 0); end
      out[d".SQLD"] = n~items; i = 0; do c over n; i += 1; out[d"."i".SQLNAME"] = c~label(i); k = self~TYPES~wordPos(c~typeName); if k = 0 then k = 3; out[d"."i".SQLTYPE"] = self~TYPES~word(k + 1); if wordPos(c~typeName, "DECIMAL NUMERIC") > 0 then do; out[d"."i".SQLLEN.SQLPRECISION"] = c~length; out[d"."i".SQLLEN.SQLSCALE"] = c~decimals; end; else out[d"."i".SQLLEN"] = c~length; end; return .array~of(0, 0)
    end
    when wordPos(verb, "COMMIT ROLLBACK") > 0 & text~caselessPos(" SAVEPOINT") = 0 then do; if job~commitment \== .nil then ignore = job~fromProgram(verb); do c over cursors~allItems; c["ROWS"] = .nil; end; return .array~of(0, 0); end
    when verb == "SET" & w2 == "OPTION" then return .array~of(0, 0)
    when wordPos(verb, self~NOT_HERE) > 0 then call as400Escape "SQL0084", verb "is not taken in a REXX procedure" || word(". :", 1)
    otherwise do; self~noHosts(text); return self~counted(self~run(text, .array~new)); end
  end
::method noHosts private                   /* IBM: a statement with host variables is prepared first */
  use strict arg text
  if .As400RexxRun~marked(text, ":")~items > 0 then call as400Escape "SQL0312", "A statement with host variables is not run directly: PREPARE it with ? in their place, and EXECUTE or OPEN it USING them."
::method counted private
  expose changing
  use strict arg a
  if a~isQuery then call as400Escape "SQL0084", "A SELECT is read by a cursor."; n = a~updateCount; return .array~of(100 * (n = 0 & changing), max(0, n))
::method run private
  expose job session changing
  use strict arg text, values
  if values~items > 0 | text~pos("?") > 0 then do
    kinds = session~parameters(text); v = .array~new; i = 0
    numeric digits 63; do x over values; i += 1; if x == .nil then iterate; if x~length > 1 & wordPos(x~left(1), "' """) > 0 & x~left(1) == x~right(1) then do; v[i] = x~substr(2, x~length - 2); iterate; end; t = ""; if kinds[i] \== .nil then t = kinds[i]~typeName; if x~datatype("N") & wordPos(t, "CHAR VARCHAR CLOB DATE TIME TIMESTAMP") = 0 then v[i] = .As400SqlNumber~new(x + 0); else v[i] = x; end
    if v~size < values~items then v[values~items] = .nil; text = session~filled(text, v)
  end
  verb = text~word(1)~upper; job~quiet = .true; job~sqlAnswer = .nil; signal on syntax name asBefore
  ignore = job~fromProgram("RUNSQL SQL("as400Quoted(text)")"); a = job~sqlAnswer; job~quiet = .false; job~sqlAnswer = .nil
  changing = wordPos(verb, "UPDATE DELETE") > 0; if a == .nil then a = .As400SqlAnswer~changed(0); return a
asBefore: c = condition("O"); job~quiet = .false; raise syntax 93.900 array(as400Caught(c))

/* ---- the procedure at a display: what it says, and a line to answer.  The frame is that of the console of PASE ---- */
::class As400RexxTerminal public subclass As400Terminal
::method init
  expose run
  use strict arg job, run
  self~init:super(job, .nil, "REXX:" run~name); self~clearLines; self~continue
::method prompt
  return ""
::method talking                           /* always: F3 ends the procedure */
  expose run
  return run~status == "WAITING"
::method continue private
  expose run
  self~say(run~screen); ended = run~status \== "WAITING"
  if ended then do; job = self~owner; job~rexx = .nil; signal on syntax name bad; run~conclude; signal off syntax; self~ready("The procedure has ended. Enter goes back."); end
  else self~message = "The procedure waits for a line. F3 ends it."
  self~bottom; return
bad: m = as400Caught(condition("O")); self~owner~log~append(m); self~say(m~string); self~ready("The procedure has ended with" m~id". Enter goes back."); self~bottom
::method ready private
  expose over
  use strict arg t
  over = .true; self~message = t
::method enter
  expose run over
  use strict arg t
  if var("OVER") then do; self~done = .true; self~message = ""; return; end
  self~say("> "t); run~answer(t); self~owner~system~harden; self~continue
::method answer                            /* F16: an empty line, the end of the input */
  use strict arg text, more
  self~enter("")
::method interrupt
  expose run
  run~interrupt; self~say("(ended)"); self~continue
::method leave
  expose run
  use strict arg job, key
  if run~status == "WAITING" then run~interrupt; job~rexx = .nil; self~done = .true

/* ---- the command ---- */
::class As400RexxCommands public mixinclass Object
::method do_strrexprc
  use strict arg job, p
  f = job~locate(p["SRCFILE"]~name, "*FILE", p["SRCFILE"]~library, "*USE"); if \f~isA(.As400SourceFile) then call as400Escape "CPF3210", f~qualified "is no source file."
  m = p["SRCMBR"]~upper; if f~member(m) == .nil then call as400Escape "CPF7CF2", "REXX procedure" m "not found in" f~qualified"."
  e = p["CMDENV"]~upper; if e == "*CPICOMM" then call as400Escape "ALC0100", "The environment *CPICOMM is not modelled: there is no APPC here. *COMMAND and *EXECSQL are."; if wordPos(e, "*COMMAND *EXECSQL") = 0 then call as400Escape "ALC0100", "CMDENV takes *COMMAND and *EXECSQL; a program of one's own as an environment is not modelled."
  a = p["PARM"]; if a == "*NONE" then a = ""; if a~length > 3000 then call as400Escape "CPD0074", "PARM takes 3000 characters."
  r = .As400RexxRun~new(job, f, m, a, e, job~kind == "INTER" & job~canFill); r~go
  if r~status == "WAITING" then do; job~rexx = r; job~fill(.As400RexxTerminal~new(job, r)); return; end
  r~showAll; r~conclude
