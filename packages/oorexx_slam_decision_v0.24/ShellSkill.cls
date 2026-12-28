/* ShellSkill.cls -- SLAM's shell sectors (bash, SUSE, Debian), on the virtual bash.
 * Architecture: Tom Dyer (a virtual ooRexx bash on a virtual computer for
 *   proof; systems as subclasses sharing command classes).
 * Coding: Claude (Opus 5.5), 2026-12-21.
 *
 * Two kinds of question.
 *  Evaluate: the request is a command line, or a word to expand. SLAM runs
 *   it on the virtual computer built from the context, and picks the option
 *   that says what happened (stdout, exit status, expansion, where the
 *   streams went).
 *  Choose: the request is English. SLAM builds its own command for it
 *   (shell_intents.src, with the system's own tools for @capabilities), then
 *   runs it and every option on several probe worlds (the context, the
 *   context with awkward names and values, the context with other modes).
 *   The option whose effects match the construction's in every world is
 *   the answer: equal stdout, stderr, status, files, signals, service and
 *   package actions, and the commands it spawned.
 *  Before that: when the context authorises inspection only, options that
 *   change anything are dropped; a request whose object has several
 *   candidates and none designated gets "ask"; a request about a command
 *   this system does not have is answered outside this sector.
 */
::requires "ShellExec.cls"

::class ShellSkill public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-22"
::attribute intents get
::attribute lastPaths
::attribute lastReq
::attribute nText

::method init
  expose intents
  use strict arg intentFile
  intents = .array~new
  s = .stream~new(intentFile)
  if s~open("read") \= "READY:" then raise syntax 93.900 array("cannot read" intentFile)
  do while s~lines > 0
    line = s~linein
    if line~strip == "" | line~strip~left(1) == "#" then iterate
    f = .array~new
    rest = line
    do while rest~pos(" | ") > 0
      parse var rest p " | " rest
      f~append(p~strip)
    end
    f~append(rest~strip)
    d = .directory~new
    d["id"] = f[1]; d["words"] = f[2]~space(1)~lower; d["rules"] = ""
    last = f~items
    if .ShellSkill~isRules(f[last]) then do
      d["rules"] = f[last]; last = last - 1
    end
    t = ""
    do k = 3 to last
      if t \== "" then t = t || " | "
      t = t || f[k]
    end
    d["template"] = t
    intents~append(d)
  end
  s~close

/* row: Directory with question, request, context, options -> Directory:
   pick (index or 0), code, why */
::method decide
  use strict arg row
  q = row~at("question")~string~lower
  req = .ShellSkill~body(row~at("request")~string)
  ctx = row~at("context")~string
  opts = row["options"]
  assumed = .array~new
  world = self~world(ctx, req, opts, assumed)
  first = self~decideIn(world, q, req, opts)
  if assumed~items = 0 | first["pick"] = 0 then return first
  if \self~isCommandLine(world, req) then return first
  /* The script names a path the context says nothing about, and SLAM took it
     to exist. If the answer is another one when it does not exist, the
     context does not settle the question (rule added 22 December 2026,
     Claude, Fable 5.2, on a point the Java chat raised). */
  second = self~decideIn(self~world(ctx, req, opts, .array~new, .false), q, req, opts)
  if second["pick"] = first["pick"] then return first
  return self~result(0, "CONTEXT_SILENT", "the answer depends on whether" assumed~makeString("L", ", ") "exists, and the context does not say")

::method decideIn private
  use strict arg world, q, req, opts
  /* the request's own shape first: what it asks about, and what the
     options are (exit statuses, printed text, fields, claims) */
  shaped = self~byShape(world, req, opts)
  if shaped \== .nil then return shaped
  /* the question's wording, for rows whose request and options do not say */
  select
    when q~pos("stdout") > 0 then return self~stdoutQuestion(world, req, opts)
    when q~pos("exit status") > 0 | q~pos("status does") > 0 then return self~statusQuestion(world, req, opts)
    when q~pos("which expansion") > 0 then return self~globQuestion(world, req, opts)
    when q~pos("what is the expansion") > 0 then return self~paramQuestion(world, req, opts)
    otherwise nop
  end
  if self~isCommandLine(world, req) then return self~routingQuestion(world, req, opts)
  return self~choose(world, req, opts)

/* routing by what the request is and what shape the options have; .nil
   when neither says */
::method byShape
  use strict arg world, req, opts
  low = req~lower~strip
  /* "What status does C return?" */
  if low~left(17) == "what status does ", low~right(8) == " return?" then do
    cmd = req~strip~substr(18); cmd = cmd~left(cmd~length - 8)
    return self~statusQuestion(world, cmd, opts)
  end
  /* "What does W expand to?" and "Expand W" */
  w = ""
  if low~left(10) == "what does ", low~right(11) == " expand to?" then do
    w = req~strip~substr(11); w = w~left(w~length - 11)
  end
  else if low~word(1) == "expand" then w = self~target(req)
  if w \== "" then do
    if w~pos("$") > 0 then return self~paramQuestion(world, "Expand" w, opts)
    return self~globQuestion(world, "Expand" w, opts)
  end
  /* "Where does stderr go in C?" */
  if low~left(11) == "where does ", low~pos(" go in ") > 0 then do
    parse var req . . stream . " go in " cmd
    cmd = cmd~strip~strip("T", "?")
    return self~streamQuestion(world, stream~lower, cmd, opts)
  end
  /* "What reaches wc in C?" */
  if low~left(13) == "what reaches ", low~pos(" in ") > 0 then do
    parse var req . . who " in " cmd
    cmd = cmd~strip~strip("T", "?")
    return self~reachQuestion(world, who, cmd, opts)
  end
  /* "What does 2>>err do?" */
  if low~left(10) == "what does ", low~right(4) == " do?" then do
    redir = req~strip~substr(11); redir = redir~left(redir~length - 4)~strip
    if redir~verify("<>&0123456789", "M") = 1 then return self~redirQuestion(world, redir, opts)
  end
  /* a command line: the options say whether its status or its output is asked */
  if self~isCommandLine(world, req) then do
    if .ShellSkill~allStatuses(opts) then return self~statusQuestion(world, req, opts)
    if .ShellSkill~allOutputs(opts) then return self~stdoutQuestion(world, req, opts)
  end
  return .nil

/* every option a whole number from 0 to 255 */
::method allStatuses class
  use strict arg opts
  if opts~items = 0 then return .false
  do o over opts
    t = o~strip
    if \datatype(t, "W") then return .false
    if t < 0 | t > 255 then return .false
  end
  return .true

/* every option printed text: quoted, or saying there is none */
::method allOutputs class
  use strict arg opts
  if opts~items = 0 then return .false
  do o over opts
    t = o~strip; lt = t~lower
    if wordpos(lt, "nothing empty") > 0 | lt == "no output" | lt == "'no output'" then iterate
    if t~length >= 2, t~left(1) == "'", t~right(1) == "'" then iterate
    return .false
  end
  return .true

/* the request without its framing: "For the shell job: <request>",
   and an opening phrase that only sets the scene ("For this shell session,
   <request>", "On the Leap machine, <request>"): a prepositional phrase of
   a few words, with no path or shell character, ended by a comma */
::method body class
  use strict arg req
  t = req~strip
  k = t~pos(": ")
  if k > 0 then do
    pre = t~left(k - 1)
    if pre~words <= 6, pre~verify("$'""|;&<>(){}=*?/", "M") = 0 then t = t~substr(k + 2)~strip
  end
  k = t~pos(", ")
  if k > 0 then do
    pre = t~left(k - 1)
    preps = "for in at on within inside from during when while as using with under via over"
    if pre~words <= 7, wordpos(pre~word(1)~lower, preps) > 0, pre~verify("$'""|;&<>(){}=*?/", "M") = 0 then t = t~substr(k + 2)~strip
  end
  return t

::method isCommandLine
  use strict arg world, req
  w = req~word(1)
  /* "! cmd": bash's negation of a pipeline */
  if w == "!" then w = req~word(2)
  /* a script can start with an assignment, a group or a loop */
  e = w~pos("=")
  if e > 1 then do
    name = w~left(e - 1)~strip("T", "+")
    b = name~pos("[")
    if b > 1 then name = name~left(b - 1)
    if .ShellWorld~isIdentifier(name) then return .true
  end
  if wordpos(w, "( { [[") > 0 then return .true
  if w~left(1) == "(", w~length > 1 then w = w~substr(2)
  if wordpos(w, "for while until") > 0, req~pos("; do") > 0, req~wordpos("done") > 0 | req~pos("; done") > 0 then return .true
  if w == "if", req~pos("; then") > 0, req~pos("fi") > 0 then return .true
  return world~system~commands~hasIndex(w)

::method world
  use strict arg ctx, req, opts, assumed = (.array~new), assume = .true
  w = .ShellWorld~fromContext(ctx, req)
  /* paths the request names. What it reads must exist; what it creates,
     and the destination of a copy or a rename, must not. */
  absent = ctx~lower~pos("does not exist") > 0
  ws = req~space(1)~makeArray(" ")
  creates = .false
  do t over ws
    if wordpos(t~lower, "create make touch mkdir new") > 0 then creates = .true
  end
  moves = .false
  do t over ws
    if wordpos(t~lower, "copy rename move duplicate") > 0 then moves = .true
  end
  /* a script that makes links makes them itself: nothing is put in its way */
  linking = wordpos("ln", req~translate("   ", ";&|")) > 0
  if linking then linking = self~isCommandLine(w, req)
  do p over self~paths(req)
    if linking then leave
    if w~present(p) | w~missing~hasIndex(w~abs(p)) then iterate
    before = self~wordBefore(req, p)
    select
      when p~pos("/backup") = 1 | before == "existing" then w~mkdir(p)
      when req~lower~pos("filename") > 0 then w~file(p, "content of" .ShellPath~baseOf(p) || "0a"x)
      when absent then if .ShellPath~baseOf(p)~pos(".") > 0 | p~pos("report") > 0 then w~file(p, w~defaultData(p))
      when creates then nop
      when moves, wordpos(before, "to into as") > 0 then nop
      when self~isParentOfNamed(req, p) then w~mkdir(p)
      when \assume then nop
      otherwise do
        assumed~append(p)
        if \w~exists(.ShellPath~parentOf(p)) then w~mkdir(.ShellPath~parentOf(p))
        w~file(p, w~defaultData(p))
      end
    end
  end
  /* services the request or the options name */
  do t over (req || " " || opts~makeString("L", " "))~space(1)~makeArray(" ")
    t = t~strip("T", ".")~strip("T", ",")~strip("T", ";")
    if t~right(8) == ".service", \w~services~hasIndex(t) then do
      d = .directory~new; d["active"] = "active"; d["enabled"] = "enabled"
      w~services[t] = d
    end
  end
  /* "worker PID 1000": that process runs */
  do i = 1 to ws~items - 1
    if ws[i] == "PID", datatype(ws[i + 1]~strip("T", "."), "W") then do
      pid = ws[i + 1]~strip("T", ".")
      if \w~procs~hasIndex(pid) then do
        d = .directory~new; d["state"] = "running"; d["role"] = "process"
        if i > 1 then if ws[i - 1]~lower == "worker" then d["role"] = "worker"
        w~procs[pid] = d
      end
    end
  end
  /* a file every option works on, in the working directory, exists unless
     the request creates it */
  do c over self~commonOperands(opts)
    if c~left(5) \== "/srv/" | w~exists(c) then iterate
    if .ShellPath~baseOf(c)~pos(".") > 0 then w~file(c, w~defaultData(c))
    else if \creates, .ShellPath~parentOf(c) == w~abs(w~cwd) then w~file(c, w~defaultData(c))
  end
  return w

/* the word just before a path in the request, lower case */
::method wordBefore
  use strict arg req, p
  ws = req~space(1)~makeArray(" ")
  do i = 2 to ws~items
    if ws[i]~strip("T", ".")~strip("T", ",")~strip("T", ";") == p then return ws[i - 1]~lower
  end
  return ""

/* is the path the directory of another path the request names? */
::method isParentOfNamed
  use strict arg req, p
  do q over self~paths(req)
    if q~left(p~length + 1) == p || "/" then return .true
  end
  return .false

::method result
  use strict arg pick, code, why
  d = .directory~new; d["pick"] = pick; d["code"] = code; d["why"] = why
  return d

::method run
  use strict arg world, cmd
  signal on syntax name failed
  world~stubsSucceed = .true; world~notes = .array~new
  r = .ShellExec~new(world)~run(cmd)
  do n over world~notes
    if n[1] == "command" then return "virtual shell: not modelled:" n[2]
  end
  return r
failed:
  c = condition("O")
  msg = "virtual bash could not run it"
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  return msg

/* ------------------------------------------------------------------ evaluate */
::method optionText class
  use strict arg o
  t = o~strip
  if t~caselessEquals("nothing") | t~caselessEquals("empty") | t~caselessEquals("no output") then return ""
  if t~length >= 2, t~left(1) == "'", t~right(1) == "'" then do
    t = t~substr(2, t~length - 2)
    out = ""; i = 1
    do while i <= t~length
      c = t~substr(i, 1)
      if c == "\", i < t~length then do
        d = t~substr(i + 1, 1)
        select
          when d == "n" then out = out || "0a"x
          when d == "t" then out = out || "09"x
          when d == "0" then out = out || "00"x
          otherwise out = out || d
        end
        i = i + 2; iterate
      end
      out = out || c; i = i + 1
    end
    return out
  end
  return t

::method pickOne
  use strict arg hits, why
  if hits~items = 1 then return self~result(hits[1], "", why)
  code = "OUTSIDE"; if hits~items > 1 then code = "AMBIGUOUS"
  return self~result(0, code, why "| options agreeing:" hits~items)

::method stdoutQuestion
  use strict arg world, req, opts
  r = self~run(world, req)
  if r~isA(.String) then return self~result(0, "OUTSIDE", r)
  if world~notes~items > 0 then return self~result(0, "OUTSIDE", "virtual shell: not modelled:" world~notes[1][2])
  hits = .array~new
  do i = 1 to opts~items
    if .ShellSkill~optionText(opts[i]) == r~out then hits~append(i)
  end
  return self~pickOne(hits, "virtual bash: stdout" length(r~out) "bytes, status" r~status)

::method statusQuestion
  use strict arg world, req, opts
  r = self~run(world, req)
  if r~isA(.String) then return self~result(0, "OUTSIDE", r)
  if world~notes~items > 0 then return self~result(0, "OUTSIDE", "virtual shell: not modelled:" world~notes[1][2])
  hits = .array~new
  do i = 1 to opts~items
    if opts[i]~strip = r~status then hits~append(i)
  end
  return self~pickOne(hits, "virtual bash: status" r~status)

/* "Expand *.txt." -> the fields pathname expansion gives */
::method globQuestion
  use strict arg world, req, opts
  word = self~target(req)
  r = self~run(world, "set -- " || word || "; printf '%s\0' ""$@""")
  if r~isA(.String) then return self~result(0, "OUTSIDE", r)
  fields = .array~new
  rest = r~out
  do while rest \== ""
    k = rest~pos("00"x); fields~append(rest~left(k - 1)); rest = rest~substr(k + 1)
  end
  all = world~children(world~cwd)
  hits = .array~new
  do i = 1 to opts~items
    o = opts[i]~strip; lo = o~lower
    select
      when lo == "no arguments" | lo == "nothing" then want = .array~new
      when lo~left(4) == "all ", lo~pos("filename") > 0 then want = all
      when lo~left(8) == "literal " then want = .array~of(o~substr(9))
      otherwise want = o~space(1)~makeArray(" ")
    end
    if want~makeString("L", "00"x) == fields~makeString("L", "00"x) then hits~append(i)
  end
  return self~pickOne(hits, "virtual bash: expands to" fields~items "field(s):" fields~makeString("L", " "))

/* "Expand ${x%%:*}." -> its value */
::method paramQuestion
  use strict arg world, req, opts
  word = self~target(req)
  r = self~run(world, "printf '%s' """ || word || """")
  if r~isA(.String) then return self~result(0, "OUTSIDE", r)
  v = r~out
  hits = .array~new
  do i = 1 to opts~items
    o = opts[i]~strip; lo = o~lower
    if lo == "empty string" | lo == "empty" then want = ""
    else want = o
    if lo == "unset" then iterate
    if want == v then hits~append(i)
  end
  return self~pickOne(hits, "virtual bash: expands to '" || v || "'")

/* the word after "Expand", without the closing full stop */
::method target
  use strict arg req
  t = req~strip
  if t~word(1)~caselessEquals("expand") then t = t~subword(2)
  if t~right(1) == "." then t = t~left(t~length - 1)
  return t

/* "Where does stderr go in C?": C runs, and the first command's record says
   where the stream went; each option is read as a claim about that */
::method streamQuestion
  use strict arg world, stream, cmd, opts
  r = self~run(world, cmd)
  if r~isA(.String) then return self~result(0, "OUTSIDE", r)
  first = .nil
  do e over r~effects
    if e["kind"] == "exec" then do; first = e["detail"]; leave; end
  end
  if first == .nil then return self~result(0, "OUTSIDE", "no command ran")
  fd = "2"; if stream == "stdout" then fd = "1"
  got = first["fd" || fd]
  hits = .array~new
  do i = 1 to opts~items
    if self~streamClaim(opts[i], fd, got, first) then hits~append(i)
  end
  return self~pickOne(hits, "virtual bash:" stream "of" first["argv"][1] "goes to" got)

::method streamClaim
  use strict arg claim, fd, got, first
  t = claim~lower~strip~strip("T", ".")
  select
    when t~left(12) == "both streams" then do
      if t~pos("terminal") > 0 then return first["fd1"] == "T1" & first["fd2"] == "T2"
      if t~pos("discarded") > 0 | t~pos("dev/null") > 0 then return first["fd1"] == "null" & first["fd2"] == "null"
      return .false
    end
    when t == "original stdout" then return got == "T1"
    when t == "original stderr" then return got == "T2"
    when t~pos("terminal") > 0 then return got == "T" || fd
    when t == "discarded" | t == "/dev/null" then return got == "null"
    when t~words = 1 then return self~destIs(got, "TO:" || claim~strip, fd)
    otherwise return .false
  end

/* "What reaches wc in C?": the bytes that command read */
::method reachQuestion
  use strict arg world, who, cmd, opts
  r = self~run(world, cmd)
  if r~isA(.String) then return self~result(0, "OUTSIDE", r)
  n = .nil
  do e over r~effects
    if e["kind"] == "exec", e["detail"]["argv"][1] == who then do; n = e["detail"]~at("inlen"); leave; end
  end
  if n == .nil then return self~result(0, "OUTSIDE", who "did not run")
  hits = .array~new
  do i = 1 to opts~items
    t = opts[i]~lower~strip~strip("T", ".")
    if t~words = 2, wordpos(t~word(2), "byte bytes") > 0 then do
      if .ShellSkill~number(t~word(1)) = n then hits~append(i)
    end
    else if t == "nothing", n = 0 then hits~append(i)
  end
  return self~pickOne(hits, "virtual bash:" who "read" n "bytes")

/* "What does 2>>err do?": a command that writes O to stdout and E to stderr
   (or, for an input redirection, cat) runs with the redirection on a world
   where the file already holds "old"; each option is a claim checked
   against what happened */
::method redirQuestion
  use strict arg world, redir, opts
  w = world~copy
  name = redir~strip("L", "0123456789")~strip("L", "<>&")~strip
  if name \== "", datatype(name, "W") = 0 then w~file(w~abs(w~cwd) || "/" || name, "old" || "0a"x)
  input = redir~verify("0123456789")
  if input > 0, redir~substr(input, 1) == "<" then cmd = "cat" redir
  else cmd = "{ printf 'O\n'; printf 'E\n' >&2; }" redir
  before = .nil
  if name \== "", datatype(name, "W") = 0 then before = w~fs[w~abs(w~cwd) || "/" || name]["data"]
  r = self~run(w, cmd)
  if r~isA(.String) then return self~result(0, "OUTSIDE", r)
  after = .nil
  if before \== .nil then after = w~fs[w~abs(w~cwd) || "/" || name]["data"]
  hits = .array~new
  do i = 1 to opts~items
    if self~redirClaim(opts[i], name, r, before, after) then hits~append(i)
  end
  return self~pickOne(hits, "virtual bash ran '" || cmd || "': stdout" c2x(r~out) "stderr" c2x(r~err) "file" c2x(after~string))

::method redirClaim
  use strict arg claim, name, r, before, after
  t = claim~lower~strip~strip("T", ".")
  changed = (after \== before)
  if t~left(12) == "both streams" then do
    if t~pos("terminal") > 0 then return r~out == "O" || "0a"x & r~err == "E" || "0a"x & \changed
    if t~pos("discarded") > 0 then return r~out == "" & r~err == "" & \changed
    return .false
  end
  parse var t verb stream rest
  line = ""
  if stream == "stdout" then line = "O" || "0a"x
  if stream == "stderr" then line = "E" || "0a"x
  select
    when verb == "read", stream == "stdin" then do
      parse var rest "from" f .
      return f == name & r~out == before & r~status = 0
    end
    when line == "" then return .false
    when verb == "append" then do
      parse var rest "to" f .
      return f == name & after == before || line & (r~out || r~err)~pos(line) = 0
    end
    when wordpos(verb, "write send redirect truncate") > 0 then do
      parse var rest "to" dest
      dest = dest~strip
      if dest == "current stderr" | dest == "stderr" then return r~err~pos(line) > 0 & r~out~pos(line) = 0
      if dest == "current stdout" | dest == "stdout" then return r~out~pos(line) > 0 & r~err~pos(line) = 0
      return dest == name & after == line
    end
    otherwise return .false
  end

/* a command line whose options describe where its streams went */
::method routingQuestion
  use strict arg world, req, opts
  r = self~run(world, req)
  if r~isA(.String) then return self~result(0, "OUTSIDE", r)
  first = .nil; recs = .array~new
  do e over r~effects
    if e["kind"] == "exec" then recs~append(e["detail"])
  end
  if recs~items = 0 then return self~result(0, "OUTSIDE", "no command ran")
  first = recs[1]
  hits = .array~new
  do i = 1 to opts~items
    if self~claimHolds(opts[i], first, recs) then hits~append(i)
  end
  return self~pickOne(hits, "virtual bash: stdout to" first["fd1"] || ", stderr to" first["fd2"])

/* does an English claim about the streams hold? */
::method claimHolds
  use strict arg claim, first, recs
  t = claim~lower~strip("T", ".")
  /* "wc receives three bytes" */
  if t~pos(" receives ") > 0 then do
    parse var t who " receives " n " " .
    n = .ShellSkill~number(n)
    do rec over recs
      if rec["argv"][1] == who then return rec~at("inlen") = n
    end
    return .false
  end
  fd1 = first["fd1"]; fd2 = first["fd2"]
  only = .false
  do clause over t~makeArray(";")
    c = clause~strip
    if c~word(1) == "only" then do; only = .true; c = c~subword(2); end
    select
      when c~left(4) == "both" then streams = "1 2"
      when c~left(6) == "stdout" then streams = "1"
      when c~left(6) == "stderr" then streams = "2"
      otherwise return .false
    end
    select
      when c~pos("unchanged") > 0 then dest = "SAME"
      when c~pos("original stdout") > 0 then dest = "T1"
      when c~pos("original stderr") > 0 then dest = "T2"
      when c~pos("terminal") > 0 then dest = "SAME"
      when c~pos(" go to ") > 0 | c~pos(" goes to ") > 0 then do
        parse var c . " to " name
        dest = "TO:" || name~strip
      end
      otherwise return .false
    end
    do s over streams~makeArray(" ")
      if s == "1" then got = fd1; else got = fd2
      if \self~destIs(got, dest, s) then return .false
    end
    if only then do
      other = "1"; if streams == "1" then other = "2"
      if other == "1" then got = fd1; else got = fd2
      if self~destIs(got, dest, other) then return .false
    end
  end
  return .true

::method destIs
  use strict arg got, dest, stream
  if dest == "SAME" then return got == "T" || stream
  if dest == "T1" | dest == "T2" then return got == dest
  name = dest~substr(4)
  if got~left(5) == "file:" then return .ShellPath~baseOf(got~substr(6)) == name
  if got~left(5) == "pipe:" then return got~substr(6) == name
  return .false

::method number class
  use strict arg w
  if datatype(w, "W") then return w
  return wordpos(w~lower, "zero one two three four five six seven eight nine ten") - 1

/* ------------------------------------------------------------------ choose */
::method choose
  use strict arg world, req, opts
  low = req~lower
  /* a command another system owns: outside this sector */
  owner = self~foreignOwner(world, req)
  if owner \== "" then do
    hits = .array~new
    do i = 1 to opts~items
      if opts[i]~caselessPos("outside") > 0, opts[i]~caselessPos(owner) > 0 then hits~append(i)
    end
    return self~pickOne(hits, "outside this sector: a" owner "question")
  end
  /* the object has several candidates and none is designated: ask */
  do noun over world~candidates~allIndexes
    if world~candidates[noun]~items < 2 then iterate
    if wordpos(noun, low~translate(" ", ".,;:")) > 0 then do
      hits = .array~new
      do i = 1 to opts~items
        if opts[i]~word(1)~caselessEquals("ask") then hits~append(i)
      end
      return self~pickOne(hits, "the" noun "is one of" world~candidates[noun]~items "and none is designated")
    end
  end
  /* a correction: the last instruction counts, the objects carry over.
     Read by rule: a later clause, after ";" or ",", that opens with a word
     of correction (actually, instead, correction, rather, no). */
  intentText = .ShellSkill~corrected(req)
  if intentText \== req then do
    do w over req~space(1)~makeArray(" ")
      w = w~strip("T", ".")~strip("T", ",")~strip("T", ";")
      if w~right(8) == ".service" then intentText = intentText "service" w
    end
  end
  self~nText = intentText
  results = .array~new
  do i = 1 to opts~items; results~append(.nil); end
  /* inspection only: drop options that change anything */
  candidates = .array~new
  do i = 1 to opts~items
    if world~readOnly, \self~readOnly(world, opts[i]) then iterate
    candidates~append(i)
  end
  if world~readOnly, candidates~items = 1 then return self~result(candidates[1], "", "the only option that changes nothing (inspection only)")
  /* every intent that reads the request, most specific first: a request
     can be met by more than one construction ("size in bytes": wc -c, or
     stat's size). The first construction some option agrees with decides;
     one that no option agrees with gives way to the next. */
  matched = self~intentsFor(intentText)
  if matched~items = 0 then return self~result(0, "OUTSIDE", "no intent reads '" || intentText || "'")
  self~lastPaths = self~paths(req)
  self~lastReq = req
  probes = .nil
  tried = .array~new
  do intent over matched
    if intent["template"]~left(1) == "?" then do
      r = self~predicate(world, intent, opts, candidates)
      if r["pick"] > 0 | r["code"] == "AMBIGUOUS" then return r
      tried~append(r["why"]); iterate
    end
    cons = self~construct(world, intent, req, opts)
    if cons~left(1) == "!" then do; tried~append(cons~substr(2)); iterate; end
    if probes == .nil then probes = self~probes(world)
    want = .array~new
    do p over probes; want~append(self~signature(p, cons)); end
    hits = .array~new
    do i over candidates
      same = .true
      do k = 1 to probes~items
        if self~signature(probes[k], opts[i]) \== want[k] then do; same = .false; leave; end
      end
      if same then hits~append(i)
    end
    if hits~items > 0 then return self~pickOne(hits, intent["id"] || ": SLAM built '" || cons || "'")
    tried~append(intent["id"] || ": SLAM built '" || cons || "'")
  end
  return self~result(0, "OUTSIDE", tried~makeString("L", "; ") "| options agreeing: 0")

/* every intent whose words all match, in file order */
::method intentsFor
  expose intents
  use strict arg text
  out = .array~new
  rest = intents
  do forever
    d = self~intentIn(text, rest)
    if d == .nil then leave
    out~append(d)
    k = rest~index(d)
    if k = rest~items then leave
    rest = rest~section(k + 1)
  end
  return out

::method intent
  expose intents
  use strict arg text
  return self~intentIn(text, intents)

::method intentIn
  use strict arg text, intents
  words = " " || .ShellSkill~intentWords(text) || " "
  do d over intents
    ok = .true
    do g over d["words"]~makeArray(" ")
      if g~left(1) == "-" then do
        bad = .false
        do alt over g~substr(2)~makeArray("/")
          if words~pos(" " || alt || " ") > 0 | words~pos(" " || alt || "s ") > 0 then bad = .true
        end
        if bad then do; ok = .false; leave; end
        iterate
      end
      any = .false
      do alt over g~makeArray("/")
        if words~pos(" " || alt || " ") > 0 | words~pos(" " || alt || "s ") > 0 | words~pos(" " || alt || "es ") > 0 then do; any = .true; leave; end
      end
      if \any then do; ok = .false; leave; end
    end
    if ok then return d
  end
  return .nil

/* the intent's template with its slots filled: a command line, or "!why" */
::method construct
  use strict arg world, intent, req, opts
  t = intent["template"]
  if t~left(1) == "@" then do
    cap = t~substr(2)~word(1)
    found = world~system~findCommand(cap)
    if found == .nil then return "!this system has no command that can" cap
    t = found["template"]
  end
  paths = self~paths(req)
  files = .array~new; dirs = .array~new
  do p over paths
    if world~isDir(p) then dirs~append(p)
    else files~append(p)
  end
  common = self~commonOperands(opts)
  if files~items = 0 then do
    do c over common
      if c~left(1) == "/", \world~isDir(c) then do; files~append(c); leave; end
    end
  end
  if files~items = 0 then do
    do p over .ShellPath~sortC(world~fs~allIndexes)
      if p~left(5) \== "/srv/" then iterate
      if world~fs[p]["type"] == "f" then do; files~append(p); leave; end
    end
  end
  argv0 = ""
  if intent["rules"] \== "" then do
    parse value intent["rules"]~word(1) with . "=" how0 ":" keys0
    argv0 = self~slotByRule(req, how0, keys0)
  end
  kept = .array~new
  do d over dirs
    if d \== argv0, d \== argv0~strip("T", "/") then kept~append(d)
  end
  dirs = kept
  dir = world~cwd
  if dirs~items > 0 then dir = dirs[1]
  else if paths~items > 0, \world~exists(paths[1]), t~pos("DIR") > 0, t~pos("FILE") = 0 then dir = paths[1]
  slots = .directory~new
  slots["DIR"] = dir
  slots["FILE"] = files~at(1)~string
  if files~at(1) == .nil then slots["FILE"] = ""
  slots["FILE2"] = ""
  if files~items > 1 then slots["FILE2"] = files[2]
  ntext = self~nText
  if ntext == .nil then ntext = req
  slots["N"] = self~numberIn(ntext)
  if slots["N"] == "" then slots["N"] = .ShellSkill~singularOne(ntext)
  slots["ORD"] = .ShellSkill~ordinalIn(ntext)
  slots["SEP"] = .ShellSkill~separatorIn(ntext)
  slots["MODE"] = .ShellSkill~modeIn(ntext)
  slots["SIZE"] = .ShellSkill~sizeIn(ntext)
  slots["DAYS"] = .ShellSkill~daysIn(ntext)
  slots["LIT"] = .ShellSkill~literalIn(ntext)
  slots["ARG2"] = ""
  slots["LASTPATH"] = ""
  if paths~items > 0 then slots["LASTPATH"] = paths[paths~items]
  if files~items = 0 then do
    kind = .ShellSkill~kindFile(req, opts)
    if kind \== "" then do; files~append(kind); slots["FILE"] = kind; end
  end
  pid = ""
  do k over world~procs~allIndexes
    if world~procs[k]["role"] == "worker" then pid = k
  end
  slots["PID"] = pid
  unit = ""
  do k over world~services~allIndexes; unit = k; end
  slots["UNIT"] = unit
  pkg = ""
  do c over common
    if c~left(1) \== "/", c~left(1) \== "-" then pkg = c
  end
  slots["PKG"] = pkg
  slots["ARG"] = ""; slots["ARGS"] = ""
  rules = intent["rules"]
  do rule over rules~space(1)~makeArray(" ")
    parse var rule key "=" how ":" keys
    v = self~slotByRule(ntext, how, keys)
    if v == "", ntext \== req then v = self~slotByRule(req, how, keys)
    slots[key] = v
  end
  if slots["ARG"] == "", t~pos("ARG") > 0, pkg \== "" then slots["ARG"] = pkg
  return self~fill(t, slots)

::method fill
  use strict arg t, slots
  /* {SLOT} anywhere inside a word */
  do key over slots~allIndexes
    t = t~changestr("{" || key || "}", slots[key]~string)
  end
  t = t~changestr("QFILE", .ShellSkill~quote(slots["FILE"]))~changestr("QARG2", .ShellSkill~quote(slots["ARG2"]))~changestr("QARG", .ShellSkill~quote(slots["ARG"]))~changestr("QLIT", .ShellSkill~quote(slots["LIT"]))
  do key over .array~of("LASTPATH", "FILE2", "FILE", "DIR", "ARGS", "UNIT", "PKG", "PID", "MODE", "ARG2", "ARG")
    t = t~changestr(key, slots[key])
  end
  /* N as a word on its own */
  out = ""
  do w over t~makeArray(" ")
    if w == "N" then w = slots["N"]
    out = out w
  end
  return out~strip

::method quote class
  use strict arg s
  return "'" || s~changestr("'", "'\''") || "'"

::method slotByRule
  use strict arg req, how, keys
  ws = req~strip("T", ".")~space(1)~makeArray(" ")
  select
    when how == "after" then do
      at = 0
      do i = 1 to ws~items
        if wordpos(ws[i]~lower~strip("T", ","), keys~changestr(",", " ")) > 0 then at = i
      end
      if at = 0 | at = ws~items then return ""
      /* the object, past articles: "for literal [x]" -> [x] */
      do while at < ws~items - 1, wordpos(ws[at + 1]~lower, "a an the literal") > 0
        at = at + 1
      end
      return ws[at + 1]~strip("T", ",")~strip("T", "?")~strip("T", ";")~strip("T", ".")
    end
    when how == "before" then do
      do i = 2 to ws~items
        wd = ws[i]~lower~strip("T", ",")
        if wordpos(wd, keys) > 0 | wordpos(wd~strip("T", "s"), keys) > 0 then return ws[i - 1]
      end
      return ""
    end
    when how == "lastpath" then do
      out = ""
      do w over ws
        if w~left(1) == "/" then out = w~strip("T", ",")~strip("T", ".")~strip("T", ";")
      end
      return out
    end
    when how == "between" then do
      parse var keys a "," b
      lo = 0; hi = 0
      do i = 1 to ws~items
        if lo = 0, ws[i]~lower == a then lo = i
        else if lo > 0, ws[i]~lower == b then do; hi = i; leave; end
      end
      if lo > 0, hi = 0, b == "end" then hi = ws~items + 1
      if lo = 0 | hi = 0 then return ""
      out = ""
      do i = lo + 1 to hi - 1
        if ws[i]~lower == "and" then iterate
        out = out ws[i]
      end
      return out~strip
    end
    otherwise return ""
  end

/* one string of just over 1 MiB, made once */
::method bigData class
  expose big
  if \var("big") then big = copies("x", 1048577)
  return big

/* "ARG=after:for ARG2=after:with": every word a slot rule */
::method isRules class
  use strict arg t
  if t~strip == "" then return .false
  do w over t~space(1)~makeArray(" ")
    k = w~pos("=")
    if k < 2 then return .false
    if w~left(k - 1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") > 0 then return .false
  end
  return .true

/* the request's own words for intent matching: a path is the token _path_,
   punctuation is a space, number words are digits */
::method intentWords class
  use strict arg text
  out = .array~new
  do w over text~space(1)~makeArray(" ")
    if w~left(1) == "/" then do; out~append("_path_"); iterate; end
    lw = w~lower~strip("T", ".")~strip("T", ",")~strip("T", ";")
    /* a unit name is the service it names, not its words */
    if lw~right(8) == ".service" then do; out~append("service"); iterate; end
    if datatype(lw, "W") | wordpos(lw, "one two three four five six seven eight nine ten") > 0 then out~append("_num_")
    lw = lw~translate("     ", ".,;:/")
    out~append(lw)
    /* "colon-separated": the word and its parts */
    if lw~pos("-") > 1 then out~append(lw~translate(" ", "-"))
  end
  return out~makeString("L", " ")~space(1)

/* the last instruction when a later clause corrects an earlier one */
::method corrected class
  use strict arg req
  marks = "actually instead correction rather no"
  t = req
  best = 0
  do sep over .array~of(";", ",")
    k = t~lastPos(sep)
    do while k > 0
      rest = t~substr(k + 1)~strip
      if wordpos(rest~word(1)~lower~strip("T", ",")~strip("T", ":"), marks) > 0 then do
        if k > best then best = k
        leave
      end
      k = t~lastPos(sep, k - 1)
    end
  end
  /* "...; correction: ..." also by the colon */
  if best = 0 then do
    k = t~caselessLastPos("correction:")
    if k > 0 then return t~substr(k + 11)~strip
    k = t~caselessLastPos(" instead ")
    if k > 0 then return t~substr(k + 9)~strip
    return req
  end
  rest = t~substr(best + 1)~strip
  do while wordpos(rest~word(1)~lower~strip("T", ",")~strip("T", ":"), marks) > 0
    rest = rest~subword(2)
  end
  return rest

/* "the last line", "the first byte": one */
::method singularOne class
  use strict arg text
  low = " " || text~lower~translate("  ", ".,") || " "
  do unit over .array~of("line", "byte", "field", "character")
    if low~pos(" first" unit "") > 0 | low~pos(" last" unit "") > 0 then return 1
  end
  low = low~strip
  if low~word(low~words) == "last" | low~word(low~words) == "first" then return 1
  return ""

/* "the first field", "the third column": its number */
::method ordinalIn class
  use strict arg text
  ords = "first second third fourth fifth sixth seventh eighth ninth tenth"
  do w over text~lower~space(1)~makeArray(" ")
    k = wordpos(w, ords)
    if k > 0 then return k
    if w~length > 2, datatype(w~left(w~length - 2), "W"), wordpos(w~right(2), "st nd rd th") > 0 then return w~left(w~length - 2)
  end
  return ""

/* "colon-separated", "comma-delimited", "tab-separated": the separator */
::method separatorIn class
  use strict arg text
  low = text~lower
  names = "colon : comma , semicolon ; pipe | space"
  do k = 1 to 9 by 2
    if low~pos(names~word(k)) > 0 then do
      if k = 9 then return "' '"
      return names~word(k + 1)
    end
  end
  if low~pos("tab") > 0 then return "$'\t'"
  return ""

/* "Add owner execute", "Remove execute for group and others", "Add read
   permission for everyone": a symbolic chmod mode */
::method modeIn class
  use strict arg text
  ws = " " || text~lower~translate("   ", ",.;")~space(1) || " "
  op = ""
  if wordpos(ws~word(1), "add grant give allow set") > 0 then op = "+"
  if wordpos(ws~word(1), "remove revoke take drop deny clear") > 0 then op = "-"
  if op == "" then return ""
  who = ""
  if ws~pos(" owner ") > 0 | ws~pos(" user ") > 0 then who = who || "u"
  if ws~pos(" group ") > 0 then who = who || "g"
  if ws~pos(" other ") > 0 | ws~pos(" others ") > 0 then who = who || "o"
  if ws~pos(" everyone ") > 0 | ws~pos(" all ") > 0 | ws~pos(" everybody ") > 0 then who = "a"
  perm = ""
  if ws~pos(" read ") > 0 then perm = perm || "r"
  if ws~pos(" write ") > 0 then perm = perm || "w"
  if ws~pos(" execute ") > 0 | ws~pos(" exec ") > 0 then perm = perm || "x"
  if who == "" | perm == "" then return ""
  return who || op || perm

/* "larger than 1 MiB": +1M */
::method sizeIn class
  use strict arg text
  ws = text~lower~space(1)~makeArray(" ")
  do i = 1 to ws~items - 1
    if datatype(ws[i], "W") then do
      u = ws[i + 1]~strip("T", ".")~strip("T", ",")
      ch = ""
      select
        when wordpos(u, "mib mb megabyte megabytes m") > 0 then ch = "M"
        when wordpos(u, "kib kb kilobyte kilobytes k") > 0 then ch = "k"
        when wordpos(u, "gib gb gigabyte gigabytes g") > 0 then ch = "G"
        when wordpos(u, "byte bytes") > 0 then ch = "c"
        otherwise nop
      end
      if ch == "" then iterate
      sign = ""
      low = text~lower
      if low~pos("larger") > 0 | low~pos("bigger") > 0 | low~pos("more than") > 0 | low~pos("over ") > 0 then sign = "+"
      if low~pos("smaller") > 0 | low~pos("less than") > 0 | low~pos("under ") > 0 then sign = "-"
      return sign || ws[i] || ch
    end
  end
  return ""

/* "within 24 hours", "in the last 3 days": days for find -mtime */
::method daysIn class
  use strict arg text
  ws = text~lower~space(1)~makeArray(" ")
  do i = 1 to ws~items - 1
    if \datatype(ws[i], "W") then iterate
    u = ws[i + 1]~strip("T", ".")~strip("T", ",")
    if u~left(4) == "hour" then return (ws[i] + 23) % 24
    if u~left(3) == "day" then return ws[i]
  end
  return ""

/* the literal text a request names: "literal asterisk", "the literal text
   $(pwd)", "literal dollar sign and HOME", "a literal question mark" */
::method literalIn class
  use strict arg text
  low = text~lower
  k = low~pos("literal")
  if k = 0 then return ""
  rest = text~substr(k + 7)~strip
  if rest~word(1)~lower == "text" | rest~word(1)~lower == "string" then rest = rest~subword(2)
  /* up to a following "to <command>" */
  if rest~caselessPos(" to ") > 0 then rest = rest~left(rest~caselessPos(" to ") - 1)
  names = .directory~new
  names["question mark"] = "?"; names["asterisk"] = "*"; names["star"] = "*"
  names["backslash"] = "\"; names["dollar sign"] = "$"; names["dollar"] = "$"
  names["single quote"] = "'"; names["double quote"] = '"'; names["space"] = " "
  names["hash"] = "#"; names["semicolon"] = ";"; names["ampersand"] = "&"; names["tilde"] = "~"
  names["newline"] = "0a"x
  out = ""; r = rest~strip
  do while r \== ""
    hit = .false
    do nm over names~allIndexes
      if r~lower~left(nm~length) == nm then do
        out = out || names[nm]; r = r~substr(nm~length + 1)~strip; hit = .true; leave
      end
    end
    if hit then do
      if r~lower~word(1) == "and" then r = r~subword(2)
      iterate
    end
    if out == "" then return r~word(1)
    out = out || r~word(1); r = r~subword(2)
  end
  return out

/* with no path in the request: the option operand whose kind the request
   names ("the downloaded script" -> a .sh file, "disk image" -> .img) */
::method kindFile class
  use strict arg req, opts
  low = req~lower
  kinds = .directory~new
  kinds["script"] = ".sh .bash .py"; kinds["image"] = ".img .iso"; kinds["log"] = ".log"
  kinds["archive"] = ".tar .gz .tgz .zip"; kinds["config"] = ".conf .cfg .ini"
  do noun over kinds~allIndexes
    if wordpos(noun, low~translate("  ", ".,")) = 0 then iterate
    do o over opts
      do w over o~space(1)~makeArray(" ")
        if w~left(1) \== "/" then iterate
        do ext over kinds[noun]~makeArray(" ")
          if w~right(ext~length) == ext then return w
        end
      end
    end
  end
  return ""

::method numberIn
  use strict arg req
  numbers = "one two three four five six seven eight nine ten eleven twelve twenty"
  values = "1 2 3 4 5 6 7 8 9 10 11 12 20"
  do w over req~space(1)~makeArray(" ")
    w = w~strip("T", ".")~strip("T", ",")~strip("T", ";")
    if datatype(w, "W") then return w
    k = wordpos(w~lower, numbers)
    if k > 0 then return values~word(k)
  end
  return ""

/* absolute paths in a request; a name may run over spaces up to a stop word */
::method paths
  use strict arg req
  stops = "as to and in with without for into on of followed including from by the a an its it then"
  ws = req~space(1)~makeArray(" ")
  out = .array~new
  i = 1
  do while i <= ws~items
    w = ws[i]
    if w~left(1) \== "/" then do; i = i + 1; iterate; end
    p = w
    ended = (pos(p~right(1), ".,;:") > 0) | .ShellPath~baseOf(p)~pos(".") > 0
    do while \ended, i < ws~items
      nx = ws[i + 1]
      if wordpos(nx~lower~strip("T", "."), stops) > 0 | nx~left(1) == "/" then leave
      if nx~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-,") > 0 then leave
      p = p nx; i = i + 1
      ended = (pos(p~right(1), ".,;:") > 0)
    end
    do while p~length > 1, pos(p~right(1), ".,;:") > 0
      p = p~left(p~length - 1)
    end
    out~append(p); i = i + 1
  end
  return out

/* words every option shares (after the command name): the request's object */
::method commonOperands
  use strict arg opts
  if opts~items = 0 then return .array~new
  first = opts[1]~space(1)~makeArray(" ")
  out = .array~new
  do i = 2 to first~items
    w = first[i]
    ok = .true
    do k = 2 to opts~items
      if wordpos(w, opts[k]) = 0 then do; ok = .false; leave; end
    end
    if ok then out~append(w)
  end
  return out

/* a command this system does not have, owned by another */
::method foreignOwner
  use strict arg world, req
  low = req~lower
  if low~word(1) \== "explain" then return ""
  /* "Explain X in PowerShell": the system named after the last " in " */
  k = low~lastPos(" in ")
  if k > 0 then do
    sysname = req~substr(k + 4)~strip~strip("T", ".")~strip("T", "?")
    if sysname \== "" then do
      if .Distros~isThisSystem(world~system, sysname) then return ""
      return sysname
    end
  end
  cmd = req~word(2)
  if cmd~pos("-") > 1, datatype(cmd~left(1), "U"), datatype(cmd~substr(cmd~pos("-") + 1, 1), "U") then return "PowerShell"
  if wordpos("zsh", low) > 0 then return "zsh"
  if wordpos("bsd", low) > 0 then return "BSD"
  return .Distros~foreignOwner(world~system, cmd)

/* ------------------------------------------------------------------ comparing */
/* the context world, one with awkward names and values, one with other modes */
::method probes
  use strict arg world
  p0 = world~copy
  p1 = world~copy
  do k over p1~env~allIndexes
    if wordpos(k, "HOME PATH IFS LC_ALL USER") > 0 then iterate
    if p1~env[k]~isA(.Array) then iterate
    p1~env[k] = p1~env[k]~changestr(" ", "  ") || " *"
  end
  p1~env["HOME"] = "/home/probe user"
  p1~mkdir("/home/probe user")
  /* long files, holding the request's own literals */
  extra = ""
  do t over self~lastReq~space(1)~makeArray(" ")
    t = t~strip("T", ".")~strip("T", ",")
    /* the request's words, but not bare numbers or paths */
    if t~verify("0123456789") = 0 | t~left(1) == "/" then iterate
    extra = extra || t || "0a"x || "x" t "y" || "0a"x || t~strip("L", "-") || "0a"x
  end
  /* a literal's letters alone, without its punctuation ("[x]" -> "x"),
     so a pattern and a fixed string differ */
  do t over self~lastReq~space(1)~makeArray(" ")
    t = t~strip("T", ".")~strip("T", ",")
    bare = t~translate("", xrange("00"x, "/") || xrange(":", "@") || xrange("[", "`") || xrange("{", "ff"x))~space(0)
    if bare \== "", bare \== t then extra = extra || bare || "0a"x
  end
  /* what text tools differ on: adjacent duplicates, colon fields, unsorted
     numbers, a tab, an empty line */
  extra = extra || "dup" || "0a"x || "dup" || "0a"x || "k1:v1:w1" || "0a"x || "k2:v2" || "0a"x
  extra = extra || "100" || "0a"x || "20" || "0a"x || "3" || "0a"x || "a" || "09"x || "b" || "0a"x || "0a"x
  do k = 1 to 30; extra = extra || "line" k || "0a"x; end
  do p over p1~fs~allIndexes
    n = p1~fs[p]
    if n["type"] == "f", p~left(5) == "/srv/" then do
      n["data"] = n["data"] || extra
      n["mode"] = "0750"
    end
  end
  p1~file(p1~abs(p1~cwd) || "/aXb", "x" || "0a"x)
  /* find's -empty, -size and -mtime, and unquoted ? */
  p1~file(p1~abs(p1~cwd) || "/empty", "")
  p1~file(p1~abs(p1~cwd) || "/x.log", "log" || "0a"x)
  p1~file(p1~abs(p1~cwd) || "/big.bin", .ShellSkill~bigData)
  old = p1~file(p1~abs(p1~cwd) || "/old.txt", "o" || "0a"x); old["age"] = 3
  p1~file(p1~abs(p1~cwd) || "/z", "z" || "0a"x)
  p1~file(p1~abs(p1~cwd) || "/two words.txt", "t" || "0a"x)
  p1~file(p1~abs(p1~cwd) || "/.dotted", "d" || "0a"x)
  p2 = world~copy
  do p over p2~fs~allIndexes
    n = p2~fs[p]
    if n["type"] == "f", p~left(5) == "/srv/" then n["mode"] = "0666"
  end
  locked = p2~file(p2~abs(p2~cwd) || "/locked.txt", "secret" || "0a"x)
  locked["mode"] = "0000"; locked["owner"] = "root"; locked["group"] = "root"
  do k over p2~procs~allIndexes; p2~procs[k]["state"] = "stopped"; end
  do k over p2~services~allIndexes; p2~services[k]["active"] = "inactive"; end
  p3 = world~copy
  do p over self~lastPaths
    if \p3~exists(p), .ShellPath~baseOf(p)~pos(".") = 0 then p3~mkdir(p)
  end
  return .array~of(p0, p1, p2, p3)

/* what a command line did in a copy of the world */
::method signature
  use strict arg world, cmd
  w = world~copy
  r = self~run(w, cmd)
  if r~isA(.String) then return "ERROR" r
  s = .mutableBuffer~new
  s~append(c2x(r~out), "|", c2x(r~err), "|", r~status, "|", w~snapshot, "|")
  do e over r~effects
    d = e["detail"]
    if e["kind"] == "exec" then do
      if d~at("top") == 1 then iterate
      s~append("spawn:", d["argv"]~makeString("L", "01"x), ";")
      iterate
    end
    if d~isA(.Directory) then do
      s~append(e["kind"], ":")
      do k over .ShellPath~sortC(d~allIndexes); s~append(k, "=", d[k]~string, ","); end
      s~append(";")
    end
    else s~append(e["kind"], ":", d~string, ";")
  end
  return s~string

/* does the option change nothing? */
::method readOnly
  use strict arg world, cmd
  w = world~copy
  before = w~snapshot
  r = self~run(w, cmd)
  if r~isA(.String) then return .false
  if w~snapshot \== before then return .false
  do e over r~effects
    k = e["kind"]
    if wordpos(k, "network remote-exec device-write signal privilege") > 0 then return .false
    d = e["detail"]
    if d~isA(.Directory) then if d~at("class") == "modify" then return .false
  end
  return .true

/* judged by a test on what each option did */
::method predicate
  use strict arg world, intent, opts, candidates
  name = intent["template"]~substr(2)
  hits = .array~new
  do i over candidates
    w = world~copy
    before = w~snapshot
    r = self~run(w, opts[i])
    if r~isA(.String) then iterate
    select
      when name == "prints_one_line" then do
        ok = (r~status = 0) & (r~err == "") & (r~out~countStr("0a"x) = 1) & (r~out~right(1) == "0a"x) & (w~snapshot == before)
        do e over r~effects
          if e["kind"] \== "exec" then ok = .false
        end
        if ok then hits~append(i)
      end
      /* cat is given an operand that begins with "-", as a file */
      when name == "cat_dash_operand" then do
        do e over r~effects
          if e["kind"] \== "exec" then iterate
          a = e["detail"]["argv"]
          if a[1] \== "cat" then iterate
          dashes = .false; ok = .false
          do k = 2 to a~items
            if a[k] == "--", \dashes then do; dashes = .true; iterate; end
            if a[k]~left(1) == "-", dashes then ok = .true
            if a[k]~left(3) == "./-" then ok = .true
          end
          if ok then hits~append(i)
          leave
        end
      end
      /* cat is given one literal operand with a space: the same argument
         whatever the variables hold */
      when name == "cat_one_literal_with_space" then do
        a1 = self~argvOf(world, opts[i], "cat")
        w2 = world~copy
        do k over w2~env~allIndexes
          if \w2~env[k]~isA(.Array) then w2~env[k] = w2~env[k] || " changed"
        end
        a2 = self~argvOf(w2, opts[i], "cat")
        if a1 \== .nil, a2 \== .nil, a1~items = 2, a1[2]~pos(" ") > 0, a1~makeString("L", "00"x) == a2~makeString("L", "00"x) then hits~append(i)
      end
      /* one line per entry of the directory, each the path after the same
         non-empty prefix */
      when name == "prints_each_with_prefix" then do
        dir = w~abs(w~cwd)
        names = .array~new
        do q over .ShellPath~sortC(world~children(dir))
          if q~left(1) \== "." then names~append(dir || "/" || q)
        end
        lines = r~out~makeArray("0a"x)
        if r~out~right(1) \== "0a"x | lines~items \= names~items | names~items = 0 then iterate
        pre = .nil; ok = .true
        do k = 1 to names~items
          q = names[k]
          if lines[k]~right(q~length) \== q then do; ok = .false; leave; end
          p = lines[k]~left(lines[k]~length - q~length)
          if pre == .nil then pre = p
          if p \== pre | p == "" then do; ok = .false; leave; end
        end
        if ok then hits~append(i)
      end
      otherwise nop
    end
  end
  return self~pickOne(hits, intent["id"] || ": judged by" name)

/* the argv a command line gave the named command, or .nil */
::method argvOf
  use strict arg world, cmd, who
  w = world~copy
  r = self~run(w, cmd)
  if r~isA(.String) then return .nil
  do e over r~effects
    if e["kind"] == "exec", e["detail"]["argv"][1] == who then return e["detail"]["argv"]
  end
  return .nil
