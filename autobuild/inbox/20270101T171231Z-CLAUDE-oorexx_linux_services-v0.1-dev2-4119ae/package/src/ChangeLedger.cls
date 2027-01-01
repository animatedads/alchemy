/* ChangeLedger.cls -- who changed what on a virtual Linux: each step of each script, each file before and after, each line with
 * the step that put it there.
 * Architecture: Tom Dyer ("not just provide the fault criteria but the inspectable route as to what has happened").
 * Coding: Claude (Opus 5.6), 1 January 2027.
 *
 * RecordingExec is the shell of oorexx_steel_cage_machines with a recorder. The shell starts a script with exec~class~new, so
 * the recorder follows a script into the scripts that it calls. A script is taken command by command, as bash takes it: what
 * stands before a syntax error has run.
 */
::requires "ShellExec.cls"
::requires "SvcTools.cls"
::requires "ShellMore.cls"

::class LedgerStep public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute seq
::attribute frames      /* Array of (script, line), the outermost first; a line typed at the prompt is ("", 0) */
::attribute text        /* the source line */
::attribute argv        /* the words as run */
::attribute user
::attribute status
::attribute err
::attribute changes     /* Array of LedgerChange */
::attribute note        /* words of a command of this package: what it did that no file shows */
::method init
  expose changes note err argv
  changes = .array~new; note = ""; err = ""; argv = .array~new
::method where
  expose frames
  f = frames[frames~items]
  if f[1] == "" then return "typed at the prompt"
  return f[1] "line" f[2]
::method callers
  expose frames
  out = .array~new
  do i = frames~items - 1 to 1 by -1
    if frames[i][1] == "" then out~append("started at the prompt")
    else out~append("called from" frames[i][1] "line" frames[i][2])
  end
  return out
::method string
  expose seq text
  return "step" seq || "," self~where || ":" text

::class LedgerChange public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute path
::attribute kind        /* created changed removed mode owner unit */
::attribute before
::attribute after
::attribute step
::attribute gone        /* Array of (line number before, text) that the change took out */
::attribute came        /* Array of (line number after, text) */
::method init
  expose path kind before after step gone came
  use strict arg step, path, kind, before, after
  gone = .array~new; came = .array~new
::method string
  expose path kind before after
  if kind == "mode" | kind == "owner" | kind == "unit" then return kind path || ":" before "->" after
  return kind path

::class ChangeLedger public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::attribute steps
::attribute frames
::attribute current
::attribute server

::method of class
  expose table
  use strict arg world, ledger = .nil
  if \var("TABLE") then table = .identityTable~new
  if ledger \== .nil then table[world] = ledger
  return table~at(world)

::method init
  expose world steps frames shadow units prov server current on
  use strict arg server
  world = server~world; steps = .array~new; frames = .array~of(.array~of("", 0)); current = .nil; on = .false
  prov = .directory~new; shadow = .directory~new; units = .directory~new
  .ChangeLedger~of(world, self)

/* from now on everything counts as a change */
::method begin
  expose world shadow units prov on
  shadow = .directory~new; units = .directory~new; prov = .directory~new
  do p over world~fs~allIndexes; n = world~fs[p]; shadow[p] = .array~of(n["data"], n["mode"], n["owner"] || ":" || n["group"], n["type"]); end
  do u over world~services~allIndexes; units[u] = world~services[u]["active"] || "/" || world~services[u]["enabled"]; end
  on = .true

/* a file that was put there by the test bench itself is not news */
::method shadowOf
  expose world shadow prov
  use strict arg path
  n = world~node(path); shadow[path] = .array~of(n["data"], n["mode"], n["owner"] || ":" || n["group"], n["type"]); prov[path] = .array~new

::method enter; expose frames; use strict arg script; frames~append(.array~of(script, 0))
::method leave; expose frames; if frames~items > 1 then frames~delete(frames~items)
::method atLine; expose frames; use strict arg n; frames[frames~items] = .array~of(frames[frames~items][1], n)

::method open
  expose steps frames world current on
  use strict arg text
  s = .LedgerStep~new; f = .array~new
  do x over frames; f~append(.array~of(x[1], x[2])); end
  s~frames = f; s~text = text~strip; s~user = world~user; s~seq = steps~items + 1; s~status = 0
  if on then steps~append(s)
  before = current; current = s
  return .array~of(s, before)

/* the command is over: what is different now is its doing. What a script inside did was settled by its own steps. */
::method close
  expose world shadow units current on prov
  use strict arg pair, status, err, argv
  s = pair[1]; s~status = status; s~err = err; if argv \== .nil then s~argv = argv
  current = pair[2]
  if \on then return
  fs = world~fs
  do p over fs~allIndexes
    n = fs[p]; o = shadow~at(p); who = n["owner"] || ":" || n["group"]
    if o == .nil then do
      /* the shell makes a file as "user"; it belongs to whoever ran the command */
      if who == "user:user" then do; n["owner"] = s~user; n["group"] = s~user; who = s~user || ":" || s~user; end
      c = .LedgerChange~new(s, p, "created", "", n["data"]); self~lines(c, self~source(s, p, n), n["data"]); c~gone = .array~new; s~changes~append(c)
      if n["type"] == "d" then s~changes~delete(s~changes~items)          /* a folder alone is no news */
      if self~server~subsystems~hasIndex("selinux") then self~server~subsystems["selinux"]~born(p)
      shadow[p] = .array~of(n["data"], n["mode"], who, n["type"]); iterate
    end
    if o[4] == "l", n["type"] == "f" then do
      /* a link became a file (sed -i does that): the lines keep the history of the file that it pointed to */
      to = o[1]; if to~left(1) \== "/" then to = world~abs(.ShellPath~parentOf(p) || "/" || to)
      c = .LedgerChange~new(s, p, "changed", o[1], n["data"]); prov~remove(p); old = ""
      if shadow~hasIndex(to) then do; old = shadow[to][1]; if prov~hasIndex(to) then prov[p] = prov[to]~copy; end
      self~lines(c, old, n["data"]); s~changes~append(c)
      s~note = p "was a link to" to || "; it is a file of its own now"
    end
    else if o[1] \== n["data"] then do
      c = .LedgerChange~new(s, p, "changed", o[1], n["data"]); self~lines(c, o[1], n["data"]); s~changes~append(c)
    end
    if o[2] \== n["mode"] then s~changes~append(.LedgerChange~new(s, p, "mode", o[2], n["mode"]))
    if o[3] \== who then s~changes~append(.LedgerChange~new(s, p, "owner", o[3], who))
    if o[1] \== n["data"] | o[2] \== n["mode"] | o[3] \== who then shadow[p] = .array~of(n["data"], n["mode"], who, n["type"])
  end
  if shadow~items > fs~items then do p over shadow~allIndexes
    if fs~hasIndex(p) then iterate
    o = shadow[p]; shadow~remove(p)
    if o[4] == "d" then iterate
    c = .LedgerChange~new(s, p, "removed", o[1], ""); self~lines(c, o[1], ""); s~changes~append(c)
  end
  do u over world~services~allIndexes
    v = world~services[u]["active"] || "/" || world~services[u]["enabled"]; o = units~at(u)
    if o == .nil then o = "unknown"
    if o \== v then s~changes~append(.LedgerChange~new(s, u, "unit", o, v))
    units[u] = v
  end

/* a file that cp, mv or install made out of another one: its lines keep the history of that one. Returns the old text */
::method source
  expose shadow prov world
  use strict arg s, p, n
  if n["type"] \== "f" | s~argv~items < 3 then return ""
  k = 1; if s~argv[1] == "sudo" then k = 2
  if wordPos(s~argv[k], "cp mv install") = 0 then return ""
  do i = k + 1 to s~argv~items - 1
    if s~argv[i]~left(1) == "-" then iterate
    f = world~abs(s~argv[i]); d = shadow~at(f); if d == .nil then iterate
    if d[4] == "l" then do; f = world~real(f, .true); d = shadow~at(f); if d == .nil then iterate; end
    if d[1] \== n["data"] then iterate
    if prov~hasIndex(f) then prov[p] = prov[f]~copy
    return d[1]
  end
  return ""

/* which lines are new, which are gone: the longest common part is kept, and its lines keep their step */
::method lines
  expose prov
  use strict arg c, old, new
  a = old~makeArray("0a"x); b = new~makeArray("0a"x)
  p = prov~at(c~path); if p == .nil then p = .array~new
  q = .array~new
  top = 0
  do while top < a~items & top < b~items
    if a[top + 1] \== b[top + 1] then leave
    top = top + 1; q[top] = p~at(top)
  end
  tail = 0
  do while tail < a~items - top & tail < b~items - top
    if a[a~items - tail] \== b[b~items - tail] then leave
    q[b~items - tail] = p~at(a~items - tail); tail = tail + 1
  end
  n = a~items - top - tail; m = b~items - top - tail
  keepA = .set~new; keepB = .set~new
  if n * m > 0 & n * m <= 250000 then do
    t. = 0
    do i = n to 1 by -1
      i1 = i + 1
      do j = m to 1 by -1
        j1 = j + 1
        if a[top + i] == b[top + j] then t.i.j = t.i1.j1 + 1
        else t.i.j = max(t.i1.j, t.i.j1)
      end
    end
    i = 1; j = 1
    do while i <= n & j <= m
      i1 = i + 1; j1 = j + 1
      if a[top + i] == b[top + j] then do; keepA~put(top + i); keepB~put(top + j); q[top + j] = p~at(top + i); i = i + 1; j = j + 1; end
      else if t.i1.j >= t.i.j1 then i = i + 1
      else j = j + 1
    end
  end
  do i = top + 1 to top + n; if \keepA~hasIndex(i) then c~gone~append(.array~of(i, a[i])); end
  do j = top + 1 to top + m; if \keepB~hasIndex(j) then do; c~came~append(.array~of(j, b[j])); q[j] = c~step; end; end
  prov[c~path] = q

/* ---- questions */
/* the step that put line n of a file there; .nil: it was there from the start */
::method stepOf
  expose prov
  use strict arg path, n
  p = prov~at(path); if p == .nil then return .nil
  return p~at(n)

/* every change of a file or unit, in order */
::method changesOf
  expose steps
  use strict arg path
  out = .array~new
  do s over steps; do c over s~changes; if c~path == path then out~append(c); end; end
  return out

/* the last change that took out a line with this text (caseless), or removed the file */
::method lost
  expose steps
  use strict arg path, needle
  do i = steps~items to 1 by -1
    do c over steps[i]~changes
      if c~path \== path then iterate
      if c~kind == "removed" then return c
      if needle \== "" then do g over c~gone; if g[2]~caselessPos(needle) > 0 then return c; end
    end
  end
  return .nil

::method lastChange
  use strict arg path, kind = ""
  found = .nil
  do c over self~changesOf(path); if kind == "" | c~kind == kind then found = c; end
  return found

/* ------------------------------------------------------------------ the shell */
::class RecordingExec subclass ShellExec public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"

::method ledger
  return .ChangeLedger~of(self~world)

/* a line typed: its commands are steps too */
::method run
  use strict arg text, stdin = ""
  self~ledger~atLine(0)
  return self~run:super(.ShellRewrite~apply(text), stdin)

::method runScript
  use strict arg script, io
  led = self~ledger; w = self~world
  name = "a script"
  rec = .nil; if w~effects~items > 0 then rec = w~effects~lastItem
  if rec \== .nil then if rec["kind"] == "exec" then do
    av = rec["detail"]["argv"]
    k = 1; if av[1] == "sudo", av~items > 1 then k = 2
    if av[k]~pos("/") > 0 then name = w~abs(av[k])
    else if av~items > k then do
      if av[k + 1] == "-c" then name = av[k] "-c"
      else if av[k + 1]~left(1) \== "-" then name = w~abs(av[k + 1])
    end
    else name = "the script piped to" av[k]
  end
  led~enter(name)
  signal on syntax name over
  tree = .ScriptLines~tree(script, name)
  st = self~shellList(tree, io)
  led~leave
  return st
over:
  led~leave
  raise propagate

::method execCommand
  use strict arg node, io
  if node["kind"] == "badsyntax" then do
    self~ledger~atLine(node["line"])
    pair = self~ledger~open(node["text"])
    self~ledger~close(pair, 2, node["message"], .nil)
    raise syntax 93.900 array("EXIT:2:" || node["message"])
  end
  if node["kind"] == "for" | node["kind"] == "while" then return self~loop(node, io)
  if node["kind"] \== "simple" then return self~execCommand:super(node, io)
  led = self~ledger; w = self~world
  if node~hasIndex("line") then led~atLine(node["line"])
  here = led~frames[led~frames~items][2]
  text = ""; if node~hasIndex("text") then text = node["text"]
  if text == "" then text = self~wordsOf(node)
  effects = w~effects~items; errAt = io[2]~buf~length
  pair = led~open(text)
  signal on syntax name over
  denied = ""
  first = self~literal(node)
  if first == "break" | first == "continue" then do
    signal off syntax
    argv = self~expandWords(node["words"]); n = 1; if argv~items > 1 then if argv[2]~datatype("W") then n = argv[2]
    w~status = 0; led~atLine(here); led~close(pair, 0, "", argv)
    if self~loops = 0 then do; io[2]~write("bash:" first || ": only meaningful in a `for', `while', or `until' loop" || "0a"x); return 0; end
    raise syntax 93.900 array("LOOP:" || first || ":" || min(n, self~loops))
  end
  if (first == "source" | first == "." | first == "eval"), node["words"]~items > 1 then do
    signal off syntax
    st = self~inThisShell(first, self~expandWords(node["words"]), io); w~status = st
    led~atLine(here); led~close(pair, st, self~errOf(io, errAt), self~argvOf(effects)); return st
  end
  if first == "sudo" then do
    server = led~server; if server \== .nil then denied = server~sudoRefused(w~user)
  end
  if denied \== "" then do; io[2]~write(denied || "0a"x); st = 1; w~status = 1; end
  else st = self~execCommand:super(node, io)
  signal off syntax
  led~atLine(here)
  led~close(pair, st, self~errOf(io, errAt), self~argvOf(effects))
  return st
over:
  co = condition("O"); msg = ""
  if co~hasIndex("ADDITIONAL") then if co["ADDITIONAL"]~items > 0 then msg = co["ADDITIONAL"][1]~string
  /* what the shell does not model it says; at a prompt or in a script the next command still gets its turn */
  if msg~pos("is not modelled") > 0 then do
    io[2]~write(msg || "; nothing was done" || "0a"x); w~status = 126
    led~atLine(here); led~close(pair, 126, self~errOf(io, errAt), self~argvOf(effects))
    return 126
  end
  led~atLine(here)
  led~close(pair, 1, self~errOf(io, errAt), self~argvOf(effects))
  raise propagate

/* for, while and until, with break and continue */
::attribute loops
::method init
  use strict arg world
  self~init:super(world); self~loops = 0
::method loop
  use strict arg node, io
  w = self~world; rio = self~redirect(node["redirs"], io)
  if rio~isA(.String) then return self~fail(io, rio)
  st = 0; self~loops = self~loops + 1
  if node["kind"] == "for" then do
    if node["words"] == .nil then items = w~args; else items = self~expandWords(node["words"])
    do v over items~copy
      w~env[node["name"]] = v
      r = self~once(node["body"], rio); if r[2] == "break" then do; st = 0; leave; end; st = r[1]
    end
  end
  else do turn = 1
    if turn > 100000 then do; self~loops = self~loops - 1; raise syntax 93.900 array("virtual bash: a loop of more than 100000 turns is not modelled"); end
    c = self~ask(node["cond"], rio)
    if node["until"] then do; if c = 0 then leave; end
    else if c \= 0 then leave
    r = self~once(node["body"], rio); if r[2] == "break" then do; st = 0; leave; end; st = r[1]
  end
  self~loops = self~loops - 1
  return st
/* one turn: Array of (status, "" or "break") */
::method once
  use strict arg body, io
  depth = self~loops
  signal on syntax name out
  return .array~of(self~execList(body, io), "")
out:
  c = condition("O"); msg = ""
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  self~loops = depth
  if msg~left(5) \== "LOOP:" then do; self~loops = depth - 1; raise propagate; end
  parse var msg "LOOP:" what ":" n
  if n > 1 then do; self~loops = depth - 1; raise syntax 93.900 array("LOOP:" || what || ":" || n - 1); end
  if what == "break" then return .array~of(0, "break")
  return .array~of(0, "")

/* source FILE and eval WORDS: the commands run here, and what they set stays */
::method inThisShell
  use strict arg what, argv, io
  w = self~world; led = self~ledger
  if what == "eval" then do
    words = .array~new; do i = 2 to argv~items; words~append(argv[i]); end
    return self~execList(.ShellParser~new~parse(.ShellRewrite~apply(words~makeString("L", " "))), io)
  end
  n = w~node(argv[2]); if n == .nil then do; io[2]~write("bash:" argv[2] || ": No such file or directory" || "0a"x); return 1; end
  if n["type"] == "d" then do; io[2]~write("bash:" what || ":" argv[2] || ": is a directory" || "0a"x); return 1; end
  saved = w~args; if argv~items > 2 then do; mine = .array~new; do i = 3 to argv~items; mine~append(argv[i]); end; w~args = mine; end
  led~enter(w~abs(argv[2]))
  signal on syntax name over
  st = self~execList(.ScriptLines~tree(n["data"], w~abs(argv[2])), io)
  led~leave; w~args = saved
  return st
over:
  led~leave; w~args = saved
  raise propagate

/* a redirection writes as the user of the shell */
::method openFile
  use strict arg target, append
  w = self~world
  if target \== "/dev/null", w~isDir(.ShellPath~parentOf(w~abs(target))), \.FileRights~may(w, target) then return target || ": Permission denied"
  return self~openFile:super(target, append)

::method errOf
  use strict arg io, at
  return io[2]~buf~string~substr(at + 1)
::method argvOf
  use strict arg from
  e = self~world~effects
  do i = from + 1 to e~items
    if e[i]["kind"] == "exec" then return e[i]["detail"]["argv"]
  end
  return .nil
::method literal
  use strict arg node
  if node["words"]~items = 0 then return ""
  s = ""; do p over node["words"][1]; if p[2]~isA(.String) then s = s || p[2]; end
  return s
::method wordsOf
  use strict arg node
  out = ""
  do a over node["assigns"]; out = out a["text"]; end
  do w over node["words"]
    s = ""; do p over w; if p[2]~isA(.String) then s = s || p[2]; else s = s || "..."; end
    out = out s
  end
  do r over node["redirs"]
    s = ""; if r~hasIndex("target") then do p over r["target"]; if p[2]~isA(.String) then s = s || p[2]; end
    if r["op"]~left(2) == "<<" then s = "(text)"
    out = out r["fd"] || r["op"] s
  end
  return out~strip

/* ------------------------------------------------------------------ line numbers */
/* The parser keeps no line numbers. A script is cut where a command is complete: lines are added until the parser takes them.
   In a command of several lines each simple command is looked for, in order, by its first word. */
::class ScriptLines public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"

::method tree class
  use strict arg script, name
  shown = script~makeArray("0a"x); lines = .ShellRewrite~apply(script)~makeArray("0a"x); items = .array~new
  if lines~items \= shown~items then lines = shown
  i = 1
  do while i <= lines~items
    l = lines[i]
    if l~strip == "" | l~strip~left(1) == "#" then do; i = i + 1; iterate; end
    from = i; chunk = ""; got = .nil
    do while i <= lines~items
      chunk = chunk || lines[i] || "0a"x; open = .ShellRewrite~waiting(lines[i])
      i = i + 1
      do h over open                                /* the text of a here-document belongs to its command */
        do while i <= lines~items
          t = lines[i]; chunk = chunk || t || "0a"x; i = i + 1
          if h[2] then t = t~strip("L", "09"x)
          if t == h[1] then leave
        end
      end
      if lines[i - 1]~right(1) == "\", open~items = 0 then iterate
      got = self~try(chunk)
      if got \== .nil then leave
    end
    if got == .nil then do
      bad = .directory~new; bad["kind"] = "badsyntax"; bad["line"] = lines~items + 1; bad["text"] = shown[from]
      bad["message"] = name || ": line" lines~items + 1 || ": syntax error: unexpected end of file (the command that is not complete starts on line" from || ")"
      pipe = .directory~new; pipe["kind"] = "pipe"; pipe["bang"] = .false; pipe["cmds"] = .array~of(bad)
      node = .directory~new; node["kind"] = "andor"; node["items"] = .array~of(pipe); node["ops"] = .array~new
      items~append(node); leave
    end
    at = .directory~new; at["line"] = from
    do it over got["items"]; self~number(it, lines, at, i - 1, shown); items~append(it); end
  end
  tree = .directory~new; tree["kind"] = "list"; tree["items"] = items
  return tree

::method try class
  use strict arg text
  signal on syntax name no
  return .ShellParser~new~parse(text)
no:
  return .nil

/* give the simple commands of a tree their lines */
::method number class
  use strict arg node, lines, at, last, shown
  if \node~isA(.Directory) then return
  if node~at("kind") == "simple" then do
    w = ""
    if node["words"]~items > 0 then do p over node["words"][1]; if p[2]~isA(.String) then w = w || p[2]; end
    else if node["assigns"]~items > 0 then w = node["assigns"][1]["text"]~makeArray("=")[1]
    if w \== "" then do n = at["line"] to last
      if lines[n]~pos(w) > 0 then do; at["line"] = n; leave; end
    end
    node["line"] = at["line"]; node["text"] = shown[at["line"]]~strip
    /* a line with several commands: the words of this one */
    t = lines[at["line"]]
    if t~pos(";") > 0 | t~pos("&&") > 0 | t~pos("||") > 0 then node["text"] = ""
    return
  end
  do k over .array~of("items", "cmds", "conds", "cond", "bodies", "body", "else")
    v = node~at(k); if v == .nil then iterate
    if k == "conds" then do                         /* if a; then b; elif c; then d: in the order of the text */
      do i = 1 to v~items; self~number(v[i], lines, at, last, shown); self~number(node["bodies"][i], lines, at, last, shown); end
      iterate
    end
    if k == "bodies" then iterate
    if v~isA(.Array) then do x over v; self~number(x, lines, at, last, shown); end
    else self~number(v, lines, at, last, shown)
  end
