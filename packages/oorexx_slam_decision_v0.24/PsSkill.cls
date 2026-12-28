/* PsSkill.cls -- PowerShell decisions on SLAM's virtual Windows PC.
 * Architecture: Tom Dyer. Coding: Claude (Fable 5.2), 2026-12-21.
 *
 * Two kinds of question:
 *  - the request is PowerShell: SLAM runs it on the virtual PC and takes the
 *    option that states what it printed (or its exit status, or that it
 *    printed nothing, or that it failed);
 *  - the request is English and the options are commands: SLAM builds its own
 *    command from ps_intents.src, runs it and every option on two machines
 *    (the context's, and one with more in it), and takes the option that did
 *    the same. An option written in bash fails on the virtual PowerShell as
 *    it does on a real one, so it cannot agree.
 * What the virtual PowerShell does not model, it refuses: SLAM hangs on.
 */
::requires "PsLint.cls"
::requires "PsShell.cls"
::requires "ShellSkill.cls"

::routine psRun public
  use strict arg pc, script, loose = .false
  signal on syntax name refused
  sh = .PsShell~new(pc)
  sh~loose = loose
  return sh~run(script)
refused:
  c = condition("O")
  msg = "virtual PowerShell could not run it"
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  return msg

::class PsSkill public
::constant module_version "0.24"
::constant module_lastChanged "2026-12-21"

::method init
  expose intents
  use strict arg file
  intents = .array~new
  s = .stream~new(file)
  if s~open("read") \= "READY:" then raise syntax 93.900 array("cannot read" file)
  do while s~lines > 0
    line = s~linein~strip
    if line == "" | line~left(1) == "#" then iterate
    f = line~makeArray("|")
    d = .directory~new
    d["id"] = f[1]~strip; d["words"] = f[2]~strip~space(1)
    last = f~items; d["rule"] = ""
    if f[last]~strip~left(4) == "ARG=" then do; d["rule"] = f[last]~strip; last = last - 1; end
    t = .array~new
    do k = 3 to last; t~append(f[k]); end
    d["template"] = t~makeString("L", "|")~strip
    intents~append(d)
  end
  s~close

::method isPowerShell class
  use strict arg context
  low = context~lower
  return low~pos("powershell") > 0 | low~pos("pwsh") > 0 | low~pos("windows") > 0

::method result
  use strict arg pick, code, why
  d = .directory~new; d["pick"] = pick; d["code"] = code; d["why"] = why
  return d

::method pickOne
  use strict arg hits, why
  if hits~items = 1 then return self~result(hits[1], "", why)
  code = "OUTSIDE"; if hits~items > 1 then code = "AMBIGUOUS"
  return self~result(0, code, why "| options agreeing:" hits~items)

::method decide
  use strict arg row
  req = .ShellSkill~body(row~at("request")~string)
  pc = .WinPC~fromContext(row~at("context")~string)
  opts = row["options"]
  if self~isCode(pc, req) then return self~outputQuestion(pc, req, opts, row~at("question")~string~lower)
  return self~choose(pc, req, opts)

/* is the request PowerShell, not English? */
::method isCode
  use strict arg pc, req
  t = req~strip
  if t == "" then return .false
  if pos(t~left(1), "$([{'""@!-") > 0 | datatype(t~left(1), "W") then return .true
  first = t~word(1)~lower
  english = (t~words > 2 & t~verify("$|{}()=;'""[]@", "M") = 0)
  if english then do w over t~makeArray(" ")
    if w~left(1) == "-", w~length > 1 then english = .false
  end
  if english then return .false
  sh = .PsShell~new(pc)
  if sh~cmdlets~hasIndex(first) | sh~aliases~hasIndex(first) then return .true
  return wordpos(first, "if foreach for while function return") > 0 | first~pos("-") > 1

/* an option's text as plain output: quotes off, \n as a line end */
::method plain class
  use strict arg o
  t = o~strip
  if t~length >= 2, pos(t~left(1), "'""`") > 0, t~right(1) == t~left(1) then t = t~substr(2, t~length - 2)
  t = t~changestr("\r\n", "0a"x)~changestr("\n", "0a"x)
  do while t~right(1) == "0a"x; t = t~left(t~length - 1); end
  return t

::method outputQuestion
  use strict arg pc, req, opts, q
  r = psRun(pc~copy, req)
  notes = ""
  do w over .PsLint~warnings(req)
    notes = notes "| WARNING:" w
  end
  if r~isA(.String) then return self~result(0, "OUTSIDE", r || notes)
  hits = .array~new
  if q~pos("exit status") > 0 | q~pos("exit code") > 0 then do
    do i = 1 to opts~items
      if datatype(opts[i]~strip, "W") then if opts[i]~strip = r~status then hits~append(i)
    end
    return self~pickOne(hits, "virtual PowerShell: exit status" r~status || notes)
  end
  out = r~out
  do while out~right(1) == "0a"x; out = out~left(out~length - 1); end
  failed = (r~err \== "")
  do i = 1 to opts~items
    low = " " || opts[i]~lower~translate("    ", ".,'""")~space(1) || " "
    select
      when wordpos(low~strip, "nothing empty") > 0 | low~pos(" no output ") > 0 | low~pos(" prints nothing ") > 0 | low~pos(" nothing is printed ") > 0 then do
        if out == "", \failed then hits~append(i)
      end
      when .PsSkill~plain(opts[i]) == out, out \== "" then hits~append(i)
      when low~pos(" error ") > 0 | low~pos(" exception ") > 0 | low~pos(" fails ") > 0 | low~pos(" throws ") > 0 then do
        if failed, out == "" then hits~append(i)
      end
      otherwise nop
    end
  end
  why = "virtual PowerShell printed '" || out~changestr("0a"x, "\n")~left(120) || "'"
  if failed then why = why "and reported an error:" r~err~left(100)~changestr("0a"x, " ")
  return self~pickOne(hits, why || notes)

/* the request's words for matching: a path or file name is _path_ */
::method words class
  use strict arg text
  out = .array~new
  do w over text~space(1)~makeArray(" ")
    w = w~strip("T", ".")~strip("T", ",")~strip("T", "?")~strip("T", ";")
    if .PsSkill~isPath(w) then do; out~append("_path_"); iterate; end
    out~append(w~lower~translate("  ", "'"""))
  end
  return out~makeString("L", " ")~space(1)

::method isPath class
  use strict arg w
  w = w~strip("B", "'")~strip("B", '"')
  if w~pos("\") > 0 then return .true
  k = w~lastPos(".")
  if k > 1, k < w~length, w~substr(k + 1)~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789") = 0, \datatype(w, "N") then return .true
  return .false

::method matches
  use strict arg d, words
  w = " " || words || " "
  do g over d["words"]~makeArray(" ")
    if g~left(1) == "-" then do
      do alt over g~substr(2)~makeArray("/")
        if w~pos(" " || alt || " ") > 0 | w~pos(" " || alt || "s ") > 0 then return .false
      end
      iterate
    end
    any = .false
    do alt over g~makeArray("/")
      if w~pos(" " || alt || " ") > 0 | w~pos(" " || alt || "s ") > 0 then do; any = .true; leave; end
    end
    if \any then return .false
  end
  return .true

/* the template with the request's own paths, number and text */
::method construct
  use strict arg pc, d, req
  paths = .array~new
  ws = req~space(1)~makeArray(" ")
  do w over ws
    w = w~strip("T", ".")~strip("T", ",")~strip("T", "?")~strip("T", ";")
    if .PsSkill~isPath(w) then paths~append(w~strip("B", "'")~strip("B", '"'))
  end
  t = d["template"]
  n = 1
  numbers = "one two three four five six seven eight nine ten"
  do w over ws
    w = w~strip("T", ".")~strip("T", ",")
    if datatype(w, "W") then do; n = w; leave; end
    if wordpos(w~lower, numbers) > 0 then do; n = wordpos(w~lower, numbers); leave; end
  end
  arg = ""
  k = req~pos("'")
  if k > 0, req~pos("'", k + 1) > 0 then arg = req~substr(k + 1, req~pos("'", k + 1) - k - 1)
  else do
    k = req~pos('"')
    if k > 0, req~pos('"', k + 1) > 0 then arg = req~substr(k + 1, req~pos('"', k + 1) - k - 1)
  end
  if arg == "", d["rule"] \== "" then do
    parse value d["rule"] with . ":" keys
    keys = keys~translate(" ", ",")
    do i = 1 to ws~items - 1
      if wordpos(ws[i]~lower, keys) > 0 then do
        j = i + 1
        do while j < ws~items, wordpos(ws[j]~lower, "the a an named called") > 0; j = j + 1; end
        if \.PsSkill~isPath(ws[j]) then arg = ws[j]~strip("T", ".")~strip("T", ",")~strip("T", "?")
      end
    end
  end
  dir = ""
  do p over paths
    if pc~isDir(p) then do; dir = p; leave; end
  end
  if dir == "" then dir = pc~cwd
  if t~pos("FILE2") > 0 | t~pos("LEAF2") > 0 then if paths~items < 2 then return "!the request names fewer than two paths"
  if t~pos("FILE") > 0, paths~items = 0 then return "!the request names no path"
  if t~pos("ARG") > 0, arg == "" then return "!the request does not say what text"
  if paths~items > 1 then do
    t = t~changestr("FILE2", "'" || paths[2] || "'")~changestr("LEAF2", "'" || .WinPC~leafOf(paths[2]~changestr("/", "\")) || "'")
  end
  if paths~items > 0 then t = t~changestr("FILE", "'" || paths[1] || "'")
  return t~changestr("DIR", "'" || dir || "'")~changestr("ARG", arg)~changestr(" N", " " || n)

/* a second machine with more in it, so that near-misses differ */
::method variant
  use strict arg pc
  w = pc~copy
  do k over w~fs~allIndexes
    n = w~fs[k]
    if n["type"] == "f", n["path"]~left(11)~caselessEquals("C:\Windows\") = .false then
      n["data"] = n["data"] || "zeta" || "0d0a"x || "Alpha" || "0d0a"x || "alpha" || "0d0a"x || "10" || "0d0a"x || "9" || "0d0a"x || "zeta" || "0d0a"x
  end
  w~file(w~cwd || "\probe.tmp", "x" || "0d0a"x)
  w~file(w~cwd || "\Probe Dir\inner.txt", "y" || "0d0a"x)
  return w

::method signature
  use strict arg pc, cmd, effectOnly
  w = pc~copy
  r = psRun(w, cmd, .true)
  if r~isA(.String) then return "REFUSED" r
  if effectOnly then return "E" || (r~err \== "") || "0a"x || w~snapshot
  return r~out || "0a"x || "E" || (r~err \== "") || "0a"x || w~snapshot

::method choose
  expose intents
  use strict arg pc, req, opts
  words = .PsSkill~words(req)
  probes = .array~of(pc, self~variant(pc))
  tried = .array~new
  do d over intents
    if \self~matches(d, words) then iterate
    cons = self~construct(pc, d, req)
    if cons~left(1) == "!", cons~pos("the request") = 2 then do; tried~append(d["id"] || ":" cons~substr(2)); iterate; end
    effectOnly = (cons~left(1) == "!")
    if effectOnly then cons = cons~substr(2)
    want = .array~new; ok = .true
    do p over probes
      sig = self~signature(p, cons, effectOnly)
      if sig~left(7) == "REFUSED" then ok = .false
      want~append(sig)
    end
    if \ok then do; tried~append(d["id"] || ": SLAM's own '" || cons || "' is not modelled"); iterate; end
    hits = .array~new
    do i = 1 to opts~items
      same = .true
      do k = 1 to probes~items
        if self~signature(probes[k], opts[i], effectOnly) \== want[k] then do; same = .false; leave; end
      end
      if same then hits~append(i)
    end
    if hits~items > 0 then return self~pickOne(hits, d["id"] || ": SLAM built '" || cons || "'")
    tried~append(d["id"] || ": SLAM built '" || cons || "'")
  end
  if tried~items = 0 then return self~result(0, "OUTSIDE", "no intent reads '" || req || "'")
  return self~result(0, "OUTSIDE", tried~makeString("L", "; ") "| options agreeing: 0")
