/* ShellExec.cls -- SLAM's virtual bash: runs a command line on a ShellWorld.
 * Architecture: Tom Dyer (a virtual ooRexx bash on a virtual computer:
 *   behaves like bash, shows bash's oddities, touches no real machine).
 * Coding: Claude (Opus 5.5), 2026-12-21.
 * Changes of 22 December 2026 (symbolic links, set -e -u -f and pipefail, exit,
 * PIPESTATUS, UTF-8 counts): architecture Tom Dyer; code Claude (Opus 5.6);
 * found with Gemini's question set.
 *
 * Bash semantics kept: expansion order (parameter, arithmetic, command
 * substitution, then field splitting of unquoted results on IFS, then
 * pathname expansion, then quote removal); a glob that matches nothing stays
 * literal (nullglob off); dotfiles match only a pattern starting with a dot
 * (dotglob off); redirections apply left to right, so 2>&1 >file and
 * >file 2>&1 differ; pipeline commands get the previous stdout as stdin;
 * && and || short-circuit; unknown commands give 127.
 * Every simple command is logged (world~effects) with its argv and where its
 * stdout and stderr went, so options can be compared by what they did.
 */
::requires "ShellParse.cls"
::requires "ShellBase.cls"
::requires "ShellWorld.cls"
::requires "ShellCommands.cls"
::requires "ShellScript.cls"
::options digits 30       /* the integers of a shell have 64 bits */

/* where a stream goes */
::class ShellSink public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2026-12-21"
::attribute kind      /* T1 T2 file pipe null */
::attribute name
::attribute buf
::attribute world
::method init
  expose kind name buf world
  use strict arg kind, name = "", world = .nil
  buf = .mutableBuffer~new
::method write
  expose kind name buf world
  use strict arg data
  if data == "" then return
  select
    when kind == "file" then do
      n = world~node(name)
      if n == .nil then n = world~file(name, "")
      n["data"] = n["data"] || data
    end
    when kind == "null" then nop
    otherwise buf~append(data)
  end
::method label
  expose kind name
  if kind == "file" then return "file:" || name
  if kind == "pipe" then return "pipe:" || name
  return kind

/* the terminal of a job: while its command line runs, the terminal itself; after that, what is shown before the next command */
::class ShellLateSink
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-01"
::attribute now
::attribute buf
::method init
  expose sink world
  use strict arg sink, world
  self~now = .true; self~buf = sink~buf
::method label
  expose sink
  return sink~label
::method write
  expose sink world
  use strict arg data
  if self~now then sink~write(data); else world~late = world~late || data

/* the result of running a command line */
/* how far the input has been read: shared by every command that reads the same input, so that a
   second read gets the second line (while read line; do ...; done < file) */
::class ShellCursor public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-01"
::attribute used
::attribute file        /* the input is a file, so a program can put its place back */
::method init
  self~used = 0; self~file = .false

::class ShellResult public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2026-12-21"
::attribute out
::attribute err
::attribute status
::attribute effects
::attribute world
::attribute left        /* .true: an exit in the line ended the shell of the person */

::class ShellExec public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-01"
::attribute world
::attribute steps

::method init
  expose world steps nomatch asking spared substituted zero leaving loops stays
  use strict arg world
  leaving = ""; loops = 0; self~sourcing = 0; self~traps = .directory~new; self~optAt = .nil; self~within = .false; self~fds = .array~new; self~aliasOff = .false; stays = .nil; self~atPrompt = .false
  zero = ""         /* $0, where it is not the name of the shell */
  substituted = 0; steps = 0; nomatch = ""
  asking = 0        /* inside a condition: set -e does not act there */
  spared = .false   /* the last status came from a place set -e forgives */

/* run a command line; stdout and stderr are the two terminals */
::method run
  expose world
  use strict arg text, stdin = ""
  t1 = .ShellSink~new("T1", "", world); t2 = .ShellSink~new("T2", "", world)
  io = .directory~new; io["in"] = stdin; io[1] = t1; io[2] = t2; io["cursor"] = .ShellCursor~new
  self~atPrompt = .true; self~gone = .false
  if world~late \== "" then do; t2~write(world~late); world~late = ""; end
  bad = .ShellExec~oldSyntax(world~shell, text)
  if bad \== "" then do
    t2~write(.ShellExec~shellName(world~shell) || ": -c: line 0: syntax error near unexpected token `" || bad || "'" || "0a"x)
    st = 2
  end
  else do
    tree = .ShellParser~new~parse(text)
    signal on syntax name aborted
    st = self~shellList(tree, io)
    signal off syntax
  end
  done:
  r = .ShellResult~new
  r~out = t1~buf~string; r~err = t2~buf~string; r~status = st
  r~effects = world~effects; r~world = world; r~left = self~gone
  return r
/* an error that ends the whole command line, as the shell does (zsh's
   "= not found", bash's "bad substitution"); anything else propagates */
aborted:
  c = condition("O")
  msg = ""
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  if msg~left(6) \== "ABORT:" then raise propagate
  t2~write(msg~substr(7) || "0a"x)
  st = 1; world~status = 1
  signal done

/* the shell's name for messages and $0 */
::method shellName class
  use strict arg dialect
  select
    when dialect == "zsh" then return "zsh"
    when dialect == "sh32" then return "sh"
    when dialect == "ksh" then return "ksh"
    otherwise return "bash"
  end

/* bash 3.2 (macOS /bin/bash and /bin/sh) does not know |&, &>>, ;& or ;;&:
   the first one outside quotes, or "" */
::method oldSyntax class
  use strict arg dialect, text
  if dialect \== "bash32", dialect \== "sh32", dialect \== "ksh" then return ""        /* in the Korn shell |& starts a coprocess, which is not modelled: refused as well */
  q = ""; i = 1
  do while i <= text~length
    c = text~substr(i, 1)
    select
      when q == "'" then do; if c == "'" then q = ""; end
      when q == '"' then do
        if c == "\" then i = i + 1
        else if c == '"' then q = ""
      end
      when c == "\" then i = i + 1
      when c == "'" | c == '"' then q = c
      when text~substr(i, 3) == ";;&" then return "&"
      when text~substr(i, 2) == "|&" then return "&"
      when text~substr(i, 3) == "&>>" then return ">"
      when text~substr(i, 2) == ";&" then return "&"
      otherwise nop
    end
    i = i + 1
  end
  return ""

::attribute zero
::attribute gone private
::attribute stays       /* who starts this command line as a job or as a unit, and keeps the server in it; .nil: nobody */
::attribute atPrompt        /* the line was typed, and is not in a script: jobs are announced */
::attribute traps           /* EXIT, ERR ... -> Array(the text, the depth of functions where it was set) */
::attribute optAt           /* where getopts stands: OPTIND and the letter */
::attribute sourcing        /* inside how many files read by source */

/* a command line in a shell of its own, with this input -> Array(what it wrote, its status) */
::method capture
  expose world
  use strict arg text, input, io
  sink = .ShellSink~new("pipe", "", world); cio = io~copy; cio["in"] = input; cio["cursor"] = .ShellCursor~new; cio[1] = sink
  saved = world~env~copy; savedCwd = world~cwd; savedOpts = world~opts~copy; was = world~status
  st = self~class~new(world)~runScript(text, cio)
  world~env = saved; world~cwd = savedCwd; world~opts = savedOpts; world~status = was
  return .array~of(sink~buf~string, st)

/* text run here and now, in this shell: eval, source */
::method runText
  use strict arg text, io
  return self~execList(.ShellParser~new~parse(text), io)

/* run a script in this world with the given streams (sh, bash) */
::method runScript
  expose world
  use strict arg script, io
  bad = .ShellExec~oldSyntax(world~shell, script)
  if bad \== "" then do
    io[2]~write(.ShellExec~shellName(world~shell) || ": -c: line 0: syntax error near unexpected token `" || bad || "'" || "0a"x)
    return 2
  end
  tree = .ShellParser~new~parse(script)
  return self~shellList(tree, io)

/* a list in a shell of its own: exit, set -e and an unset name under set -u
   end this list and give its status, and nothing outside it */
::method shellList
  expose world asking
  use strict arg tree, io
  before = asking; typed = world~depth = 0 & self~atPrompt & \self~within            /* the shell of the person: it goes on after this line */
  outer = self~traps; inside = self~within; self~within = .true; if \typed then self~traps = .directory~new
  signal on syntax name ended
  st = self~execList(tree, io)
  signal off syntax
  if \inside then do; do f over self~fds; if world~present(f) then world~remove(f); end; self~fds~empty; end
  if typed then self~within = inside; else do; st = self~atExit(st, io); self~traps = outer; self~within = inside; end
  return st
ended:
  self~within = inside
  c = condition("O")
  msg = ""
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  if msg~left(5) \== "EXIT:" then raise propagate
  asking = before
  parse var msg "EXIT:" st ":" text; if typed then self~gone = .true
  if text \== "" then io[2]~write(text || "0a"x)
  st = self~atExit(st, io); self~traps = outer
  world~status = st
  return st

/* the trap of EXIT: its own exit gives another status */
::attribute within private
::attribute fds private
/* two sinks for the errors of a command that has no others */
::method terminal private
  expose world
  io = .directory~new; io["in"] = ""; io[1] = .ShellSink~new("T1", "", world); io[2] = .ShellSink~new("T2", "", world); return io
::attribute aliasOff private
::method atExit private
  expose world asking leaving
  use strict arg st, io
  t = self~traps~remove("EXIT"); if t == .nil then return st
  if t[1] == "" then return st
  world~status = st; leaving = ""; asking = 0
  signal on syntax name ended
  self~runText(t[1], io)
  return st
ended:
  msg = ""; c = condition("O"); if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  if msg~left(5) \== "EXIT:" then raise propagate
  parse var msg "EXIT:" st ":" .
  return st

::method tick private
  expose steps
  steps = steps + 1
  if steps > 200000 then raise syntax 93.900 array("virtual bash: step limit reached")

/* ------------------------------------------------------------------ control */
::method execList
  expose world asking spared leaving stays
  use strict arg node, io
  st = 0
  do item over node["items"]
    before = self~fds~items
    if item~hasIndex("job") then do; st = self~startJob(item, io); iterate; end
    st = self~execAndOr(item, io)
    /* a server in a script: the script waits for it, and what stands after it is not reached */
    if stays \== .nil, \self~atPrompt then if stays~hasIndex("ender") then raise syntax 93.900 array("EXIT:0")
    do while self~fds~items > before; f = self~fds~remove(self~fds~items); if world~present(f) then world~remove(f); end
    if leaving \== "" then return st                                 /* break or continue: the rest of this list is passed over */
    if st \= 0, asking = 0, \spared, self~traps~hasIndex("ERR") then if self~traps["ERR"][2] = world~depth, self~traps["ERR"][1] \== "" then do
      t = self~traps~remove("ERR"); world~status = st; self~runText(t[1], io); world~status = st; self~traps["ERR"] = t
    end
    if st \= 0, asking = 0, \spared, world~opts~at("errexit") == .true then raise syntax 93.900 array("EXIT:" || st)
  end
  return st

/* a condition: its failures are answers, not errors */
::method ask private
  expose asking
  use strict arg node, io
  asking = asking + 1
  st = self~execList(node, io)
  asking = asking - 1
  return st

/* COMMAND &. A command that ends by itself is done at once: its words come first, and it is over when the next line is typed.
   A server (python3 -m http.server) says "stay": exec~stay(ender), and lives until kill, power off or the end of the machine. */
::method startJob private
  expose world stays asking spared leaving
  use strict arg item, io
  pid = world~lastPid + 1; world~lastPid = pid; world~lastJob = pid
  number = 1; do p over world~procs~allItems; if p~hasIndex("job") then number = max(number, p["job"] + 1); end
  rec = .directory~new; rec["role"] = "job"; rec["state"] = "running"; rec["job"] = number; rec["text"] = item["job"]; rec["user"] = world~user; if item["job"]~word(1) == "sudo" then rec["user"] = "root"
  keep = stays; stays = rec; jio = io~copy; jio["in"] = ""; jio~remove("cursor")
  do fd over .array~of(1, 2); if wordpos(jio[fd]~label, "T1 T2") > 0 then jio[fd] = .ShellLateSink~new(jio[fd], world); end
  if self~atPrompt then io[2]~write("[" || number || "]" pid || "0a"x)
  saved = world~env~copy; savedCwd = world~cwd; savedOpts = world~opts~copy
  only = .directory~new; only["kind"] = "andor"; only["items"] = item["items"]; only["ops"] = item["ops"]
  one = .directory~new; one["kind"] = "list"; one["items"] = .array~of(only)
  asking = asking + 1; st = self~shellList(one, jio); asking = asking - 1
  world~env = saved; world~cwd = savedCwd; world~opts = savedOpts; leaving = ""; spared = .true; stays = keep
  do fd over .array~of(1, 2); if jio[fd]~isA(.ShellLateSink) then jio[fd]~now = .false; end
  rec["status"] = st
  if rec~hasIndex("ender") then do; if world~clock~runs then rec["since"] = world~clock~now; world~procs[pid] = rec; end
  else if self~atPrompt then do
    how = "Done"; if st \= 0 then how = "Exit" st
    world~late = world~late || "[" || number || "]+ " how~left(23) || rec["text"] || "0a"x
  end
  world~status = 0
  return 0

/* the program of a unit of systemd: in the surroundings that the caller has made. rec gets "ender" when it stays. -> its exit status */
::method service
  expose world stays
  use strict arg argv, sink, rec, input = ""
  io = .directory~new; io["in"] = input; io[1] = sink; io[2] = sink; io["cursor"] = .ShellCursor~new
  stays = rec; rec["state"] = "running"; world~depth = world~depth + 1; signal on syntax name ended
  st = .ShellCommands~run(self, argv, io); world~depth = world~depth - 1; return st
ended:
  world~depth = world~depth - 1; c = condition("O"); msg = ""; if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~isA(.Array) then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  if msg~left(5) \== "EXIT:" then raise propagate
  parse var msg "EXIT:" st ":" .; return st

/* asked by a command that goes on working: -> .true when it was started with & */
::method stay
  expose stays
  use strict arg ender, argv = (.array~new)
  if stays == .nil then return .false
  stays["program"] = argv~makeString("L", " ")
  stays["ender"] = ender
  return .true

/* it could not begin after all */
::method stayNot
  expose stays
  if stays \== .nil then stays~remove("ender")

/* after the body of a loop: is the loop over? "break 2" leaves two of them */
::method loopEnds private
  expose leaving
  if leaving == "" then return .false
  parse var leaving what n
  if n > 1 then do; leaving = what (n - 1); return .true; end
  leaving = ""
  return what == "break"

/* break and continue, asked for by the command. Outside a loop they do nothing. */
::method leaveLoop
  expose leaving loops
  use strict arg what, n
  if loops = 0 then return .false
  leaving = what min(n, loops)
  return .true

::method execAndOr private
  expose world asking spared leaving
  use strict arg node, io
  n = node["ops"]~items
  if n > 0 then asking = asking + 1
  st = self~execPipe(node["items"][1], io)
  if n > 0 then asking = asking - 1
  ran = 0
  do i = 1 to n
    op = node["ops"][i]
    if leaving \== "" then leave
    if op == "&&", st \= 0 then iterate
    if op == "||", st = 0 then iterate
    if i < n then asking = asking + 1
    st = self~execPipe(node["items"][i + 1], io)
    if i < n then asking = asking - 1
    ran = i
  end
  /* set -e forgives a failure anywhere but the last command, and any ! */
  spared = (ran < n)
  if \spared then spared = (node["items"][ran + 1]["bang"] == .true)
  return st

::method execPipe private
  expose world
  use strict arg node, io
  cmds = node["cmds"]
  input = io["in"]
  st = 0
  each = .array~new; worst = 0
  do i = 1 to cmds~items
    cio = io~copy
    cio["in"] = input
    if i > 1 then cio["cursor"] = .ShellCursor~new
    sink = .nil
    if i < cmds~items then do
      sink = .ShellSink~new("pipe", self~nameOf(cmds[i + 1]), world)
      cio[1] = sink
    end
    if cmds~items > 1 then st = self~pipePart(cmds[i], cio)
    else st = self~execCommand(cmds[i], cio)
    each~append(st)
    if st \= 0 then worst = st
    if sink \== .nil then input = sink~buf~string
  end
  world~pipeStatus = each
  if world~opts~at("pipefail") == .true then st = worst
  if node["bang"] then st = (st = 0)
  world~status = st
  return st

/* one command of a pipeline runs in a subshell: exit ends only that, and
   what it sets is gone after (zsh runs the last one in the shell itself) */
::method pipePart private
  expose world asking leaving
  use strict arg cmd, io
  saved = world~env~copy; savedCwd = world~cwd; savedOpts = world~opts~copy; before = asking
  signal on syntax name ended
  st = self~execCommand(cmd, io)
  signal off syntax
back:
  leaving = ""
  if world~shell \== "zsh" then do; world~env = saved; world~cwd = savedCwd; world~opts = savedOpts; end
  return st
ended:
  c = condition("O")
  msg = ""
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  if msg~left(5) \== "EXIT:" then raise propagate
  asking = before
  parse var msg "EXIT:" st ":" text
  if text \== "" then io[2]~write(text || "0a"x)
  signal back

/* the literal command name of a node, for labelling a pipe */
::method nameOf private
  use strict arg cmd
  if cmd["kind"] \== "simple" then return cmd["kind"]
  if cmd["words"]~items = 0 then return ""
  w = cmd["words"][1]
  s = ""
  do p over w
    if p[2]~isA(.String) then s = s || p[2]
  end
  return s

::method execCommand private
  expose world leaving loops
  use strict arg node, io
  self~tick
  select
    when node["kind"] == "simple" then return self~execSimple(node, io)
    when node["kind"] == "for" then do
      rio = self~redirect(node["redirs"], io)
      if rio~isA(.String) then return self~fail(io, rio)
      if node["words"] == .nil then items = world~args
      else items = self~expandWords(node["words"])
      st = 0; loops = loops + 1
      do v over items
        world~env[node["name"]] = v
        st = self~execList(node["body"], rio)
        if self~loopEnds then leave
      end
      loops = loops - 1
      return st
    end
    when node["kind"] == "while" then do
      rio = self~redirect(node["redirs"], io)
      if rio~isA(.String) then return self~fail(io, rio)
      st = 0; loops = loops + 1
      do forever
        self~tick
        c = self~ask(node["cond"], rio)
        if leaving \== "" then do; if self~loopEnds then leave; iterate; end
        if node["until"] then do; if c = 0 then leave; end
        else if c \= 0 then leave
        st = self~execList(node["body"], rio)
        if self~loopEnds then leave
      end
      loops = loops - 1
      return st
    end
    when node["kind"] == "if" then do
      rio = self~redirect(node["redirs"], io)
      if rio~isA(.String) then return self~fail(io, rio)
      do i = 1 to node["conds"]~items
        if self~ask(node["conds"][i], rio) = 0 then return self~execList(node["bodies"][i], rio)
      end
      if node["else"] \== .nil then return self~execList(node["else"], rio)
      return 0
    end
    when node["kind"] == "cfor" then do
      rio = self~redirect(node["redirs"], io)
      if rio~isA(.String) then return self~fail(io, rio)
      if node["first"]~strip \== "" then if self~arithCommand(node["first"], rio, "((") > 1 then return 1
      st = 0; loops = loops + 1
      do forever
        self~tick
        if node["test"]~strip \== "" then if self~arithCommand(node["test"], rio, "((") \= 0 then leave
        st = self~execList(node["body"], rio)
        if self~loopEnds then leave
        if node["next"]~strip \== "" then x = self~arithCommand(node["next"], rio, "((")
      end
      loops = loops - 1
      return st
    end
    when node["kind"] == "arith" | node["kind"] == "cond" then do
      rio = self~redirect(node["redirs"], io)
      if rio~isA(.String) then return self~fail(io, rio)
      if node["kind"] == "arith" then st = self~arithCommand(node["text"], rio, "((")
      else st = self~condValue(node["pieces"], rio)
      world~status = st
      return st
    end
    when node["kind"] == "case" then do
      rio = self~redirect(node["redirs"], io)
      if rio~isA(.String) then return self~fail(io, rio)
      v = self~expandString(self~tilde(node["word"]))
      do arm over node["arms"]
        do pat over arm[1]
          if .ShellPath~match(self~asPattern(pat), v) then return self~execList(arm[2], rio)
        end
      end
      world~status = 0
      return 0
    end
    when node["kind"] == "group" then do
      rio = self~redirect(node["redirs"], io)
      if rio~isA(.String) then return self~fail(io, rio)
      return self~execList(node["body"], rio)
    end
    when node["kind"] == "subshell" then do
      rio = self~redirect(node["redirs"], io)
      if rio~isA(.String) then return self~fail(io, rio)
      saved = world~env~copy; savedCwd = world~cwd; savedOpts = world~opts~copy
      outer = loops; loops = 0                            /* break has no loop to leave in a subshell */
      st = self~shellList(node["body"], rio)
      leaving = ""; loops = outer
      world~env = saved; world~cwd = savedCwd; world~opts = savedOpts
      return st
    end
    when node["kind"] == "function" then do
      world~functions[node["name"]] = node["body"]
      return 0
    end
    otherwise raise syntax 93.900 array("virtual bash: unknown node" node["kind"])
  end

::method fail private
  use strict arg io, msg
  io[2]~write("bash: " || msg || "0a"x)
  return 1

::method execSimple private
  expose world
  use strict arg node, io
  before = self~fds~items; st = self~oneCommand(node, io)
  do while self~fds~items > before; f = self~fds~remove(self~fds~items); if world~present(f) then world~remove(f); end
  return st
::method oneCommand private
  expose world nomatch substituted stays
  use strict arg node, io
  argv = self~expandWords(node["words"])
  if nomatch \== "" then do
    /* real zsh: for a builtin the error ends the command line (a script
       stops); for an external command only that command fails */
    cls = .nil
    if argv~items > 0 then cls = world~system~commands~at(argv[1])
    if cls \== .nil then if cls~does == "shell_builtin" then raise syntax 93.900 array("ABORT:zsh: no matches found: " || nomatch)
    io[2]~write("zsh: no matches found: " || nomatch || "0a"x)
    world~status = 1
    return 1
  end
  /* zsh's own option commands */
  if argv~items > 0, world~shell == "zsh", (argv[1] == "setopt" | argv[1] == "unsetopt") then return self~setopt(argv)
  rio = self~redirect(node["redirs"], io)
  if rio~isA(.String) then return self~fail(io, rio)
  if argv~items = 0 then do
    /* x=$(false) has the status of the command substitution */
    substituted = 0
    do a over node["assigns"]
      self~doAssign(a)
    end
    world~status = substituted
    return substituted
  end
  saved = .nil
  if node["assigns"]~items > 0 then do
    /* NAME=value before a command is for that command; what else it sets (read, source) stays */
    saved = .array~new; before = world~env; world~env = before~copy
    do a over node["assigns"]
      self~doAssign(a)
    end
    do nm over world~env~allIndexes; if before~at(nm) \== world~env[nm] then saved~append(.array~of(nm, before~at(nm))); end
    /* the command gets them as exported ones */
    do a over node["assigns"]; nm = a["parts"][1][2]; nm = nm~left(nm~verify("=+[", "M") - 1); saved~append(.array~of(nm, "", before~exported(nm))); world~env~mark(nm); end
  end
  /* an alias of a line that was typed */
  if self~atPrompt, \self~aliasOff, world~aliases~hasIndex(argv[1]) then do
    text = world~aliases[argv[1]]; do i = 2 to argv~items; text = text "'" || argv[i]~changeStr("'", "'\''") || "'"; end
    self~aliasOff = .true; st = self~runText(text, rio); self~aliasOff = .false
    if saved \== .nil then self~putBack(saved)
    world~status = st; return st
  end
  /* a function of this shell comes before every command of that name; return ends it */
  if world~functions~hasIndex(argv[1]) then do
    st = self~callFunction(argv, rio)
    if saved \== .nil then self~putBack(saved)
    world~status = st
    return st
  end
  /* local name[=value] ...: the name is the function's own until the function ends */
  /* outside a function local stays what it was: not modelled (the decision engine relies on that) */
  if argv[1] == "local", world~depth > 0 then do
    frame = world~locals[world~locals~items]
    do i = 2 to argv~items
      parse value argv[i] with name "=" value
      if name~left(1) == "-" then iterate
      frame~append(.array~of(name, world~env~at(name)))
      if argv[i]~pos("=") > 0 then world~env[name] = value; else world~env~remove(name)
    end
    world~status = 0
    return 0
  end
  if argv[1] == "return" then do
    st = world~status; if argv~items > 1, datatype(argv[2], "W") then st = argv[2] // 256
    if world~depth = 0, self~sourcing = 0 then do; rio[2]~write(.ShellExec~shellName(world~shell) || ": return: can only `return' from a function or sourced script" || "0a"x); world~status = 1; return 1; end
    raise syntax 93.900 array("RETURN:" || st)
  end
  if argv[1] == "exec", world~net \== .nil then do          /* exec PROGRAM: the shell becomes it. exec > FILE: the shell itself writes there from now on */
    if saved \== .nil then raise syntax 93.900 array("virtual shell: exec with a variable before it is not modelled")
    if argv~items = 1 then do; io[1] = rio[1]; io[2] = rio[2]; if rio["in"] \== io["in"] then raise syntax 93.900 array("virtual shell: exec < FILE is not modelled"); world~status = 0; return 0; end
    if argv[2]~left(1) == "-" then raise syntax 93.900 array("virtual shell: exec" argv[2] "is not modelled")
    go = argv~section(2); if stays \== .nil then stays["became"] = .true; st = .ShellCommands~run(self, go, rio); raise syntax 93.900 array("EXIT:" || st)
  end
  rec = .directory~new
  rec["argv"] = argv; rec["fd1"] = rio[1]~label; rec["fd2"] = rio[2]~label
  rec["top"] = 1; rec["inlen"] = rio["in"]~length
  world~effect("exec", rec)
  st = .ShellCommands~run(self, argv, rio)
  if saved \== .nil then self~putBack(saved)
  world~status = st
  return st

::method expandAssign private
  use strict arg tok
  parts = tok["parts"]
  first = parts[1][2]
  e = first~pos("=")
  name = first~left(e - 1)
  rest = .array~new
  if e < first~length then rest~append(.array~of("lit", first~substr(e + 1)))
  do i = 2 to parts~items; rest~append(parts[i]); end
  return name || "=" || self~expandString(self~tilde(rest))

/* one assignment: name=value, name+=value, name[index]=value, name=(words),
   name+=(words). An array is an ooRexx Array held in the environment (bash
   index n is ooRexx index n+1; zsh counts from 1); it is replaced, never
   changed in place, because worlds share values when they are copied. */
::method doAssign private
  expose world
  use strict arg tok
  parts = tok["parts"]
  al = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_"
  if tok~hasIndex("array") then do
    first = parts[1][2]
    append = (first~right(2) == "+=")
    name = first~left(first~length - 1 - append)
    new = .array~new
    if append then do
      old = world~env~at(name)
      if old \== .nil then do
        if old~isA(.Array) then new = old~copy
        else new~append(old)
      end
    end
    do x over self~expandWords(tok["array"]); new~append(x); end
    world~env[name] = new
    return
  end
  s = self~expandAssign(tok)
  j = s~verify(al)
  name = s~left(j - 1); tail = s~substr(j)
  if tail~left(1) == "=" then do; world~env[name] = tail~substr(2); return; end
  if tail~left(2) == "+=" then do
    old = world~env~at(name); if old == .nil then old = ""
    if old~isA(.Array) then raise syntax 93.900 array("virtual shell: += of a string to an array is not modelled")
    world~env[name] = old || tail~substr(3); return
  end
  c = tail~pos("]="); plus = 0
  c2 = tail~pos("]+=")
  if c2 > 0, (c = 0 | c2 < c) then do; c = c2; plus = 1; end
  sub = tail~substr(2, c - 2); value = tail~substr(c + 2 + plus)
  idx = self~arith(self~expandInArith(sub))
  old = world~env~at(name)
  select
    when old == .nil then arr = .array~new
    when old~isA(.Array) then arr = old~copy
    otherwise arr = .array~of(old)
  end
  if world~shell == "zsh" then do
    if idx < 0 then idx = arr~items + idx + 1
    if idx < 1 then raise syntax 93.900 array("ABORT:zsh: " || name || ": assignment to invalid subscript range")
    do i = arr~items + 1 to idx - 1; arr[i] = ""; end
    oi = idx
  end
  else do
    if idx < 0 then raise syntax 93.900 array("virtual bash: a negative subscript in an assignment is not modelled")
    oi = idx + 1
  end
  if plus = 1, arr~hasIndex(oi) then value = arr[oi] || value
  arr[oi] = value
  world~env[name] = arr

/* a variable's elements in index order: an array's; a string is one; unset, none */
::method elements private
  expose world
  use strict arg name
  if name == "@" | name == "*" then return world~args
  v = self~held(name)
  if v == .nil then return .array~new
  if v~isA(.Array) then return v~allItems
  return .array~of(v)

/* name[sub]: an element (.nil when unset), or all of them joined for @ and * */
::method element private
  expose world
  use strict arg name, sub
  sub = sub~strip
  if sub == "@" | sub == "*" then return self~elements(name)~makeString("L", " ")
  v = self~held(name)
  if v == .nil then return .nil
  idx = self~arith(self~expandInArith(sub))
  zsh = (world~shell == "zsh")
  if \v~isA(.Array) then do
    if zsh then do
      if idx < 0 then idx = v~length + idx + 1
      if idx < 1 | idx > v~length then return ""
      return v~substr(idx, 1)
    end
    if idx = 0 then return v
    return .nil
  end
  if zsh then do
    items = v~allItems
    if idx < 0 then idx = items~items + idx + 1
    if idx < 1 | idx > items~items then return ""
    return items[idx]
  end
  if idx < 0 then do
    /* bash 4.3 and later count from the end; 3.2 prints "bad array subscript" */
    if world~shell \== "bash" then raise syntax 93.900 array("virtual bash: a negative subscript in bash 3.2 is not modelled")
    if v~last == .nil then return .nil
    oi = v~last + 1 + idx
    if oi < 1 then raise syntax 93.900 array("virtual bash: subscript before the first element is not modelled")
    return v[oi]
  end
  return v[idx + 1]

/* ${a[@]:offset:length} over a list */
::method slice private
  use strict arg items, rest
  spec = rest~substr(2)
  parse var spec off ":" len
  o = self~arith(self~expandInArith(off))
  if o < 0 then o = max(items~items + o, 0)
  n = items~items - o
  if spec~pos(":") > 0 then n = min(n, max(self~arith(self~expandInArith(len)), 0))
  out = .array~new
  do i = o + 1 to o + n
    if i <= items~items then out~append(items[i])
  end
  return out

/* a parameter that is a list of words: ${a[@]}, unquoted ${a[*]}, their
   slices, ${!a[@]} (bash: the indices), and in zsh an unquoted array name.
   .nil when the parameter is a single value. */
::method paramList private
  expose world
  use strict arg spec, quoted
  al = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_"
  zsh = (world~shell == "zsh")
  indices = .false
  if spec~left(1) == "!", spec~length > 4 then do
    if spec~right(3) \== "[@]", \(spec~right(3) == "[*]" & \quoted) then return .nil
    if zsh then raise syntax 93.900 array("virtual zsh: ${!name[@]} is not modelled")
    v = world~env~at(spec~substr(2, spec~length - 4))
    out = .array~new
    if v == .nil then return out
    if \v~isA(.Array) then return .array~of(0)
    if v~last == .nil then return out
    do i = 1 to v~last
      if v~hasIndex(i) then out~append(i - 1)
    end
    return out
  end
  b = spec~pos("[")
  if b = 0 then do
    if quoted | \zsh then return .nil
    if spec~verify(al) > 0 then return .nil
    v = world~env~at(spec)
    if v == .nil then return .nil
    if \v~isA(.Array) then return .nil
    return v~allItems
  end
  name = spec~left(b - 1)
  if name == "" | name~verify(al) > 0 then return .nil
  c = spec~pos("]", b)
  if c = 0 then return .nil
  sub = spec~substr(b + 1, c - b - 1); rest = spec~substr(c + 1)
  if sub \== "@", \(sub == "*" & \quoted) then return .nil
  items = self~elements(name)
  if rest == "" then return items
  if rest~left(1) == ":", pos(rest~substr(2, 1), "-=+?") = 0 then return self~slice(items, rest)
  return .nil

/* zsh reads $a[2] as ${a[2]}: join a plain $name to a following [subscript] */
::method zshSubs private
  use strict arg parts
  al = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_"
  out = .array~new; i = 1
  do while i <= parts~items
    p = parts[i]
    if p[1] == "param", i < parts~items, p[2]~verify(al) = 0 then do
      q = parts[i + 1]
      if q[1] == "lit", q[2]~left(1) == "[", q[2]~pos("]") > 2 then do
        c = q[2]~pos("]")
        out~append(.array~of("param", p[2] || q[2]~left(c)))
        if c < q[2]~length then out~append(.array~of("lit", q[2]~substr(c + 1)))
        i = i + 2; iterate
      end
    end
    out~append(p); i = i + 1
  end
  return out

/* ------------------------------------------------------------------ redirection */
/* returns a new io directory, or a String error */
::method putBack private
  expose world
  use strict arg saved
  do x over saved
    if x~items = 3 then do; if \x[3] then world~env~unmark(x[1]); else world~env~mark(x[1]); iterate; end
    if x[2] == .nil then world~env~remove(x[1]); else world~env[x[1]] = x[2]
  end

/* a function is called: its words are $1 $2 ..., and they are the caller's again afterwards */
::method callFunction private
  expose world loops leaving
  use strict arg argv, io
  if world~depth >= 100 then raise syntax 93.900 array("ABORT:" || .ShellExec~shellName(world~shell) || ": " || argv[1] || ": maximum function nesting level exceeded (100)")
  saved = world~args; mine = .array~new; do i = 2 to argv~items; mine~append(argv[i]); end
  world~args = mine; world~depth = world~depth + 1; deep = world~depth
  world~locals~append(.array~new)
  outer = loops; loops = 0
  signal on syntax name back
  st = self~execCommand(world~functions[argv[1]], io)
  loops = outer; leaving = ""
  world~args = saved; world~depth = deep - 1; self~endLocals
  return st
back:
  loops = outer; leaving = ""
  world~args = saved; world~depth = deep - 1; self~endLocals
  c = condition("O"); msg = ""
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  if msg~left(7) \== "RETURN:" then raise propagate
  return msg~substr(8)

/* the function is over: what it called local is the caller's again */
::method endLocals private
  expose world
  n = world~locals~items; if n = 0 then return
  frame = world~locals[n]; world~locals~delete(n)
  do i = frame~items to 1 by -1
    if frame[i][2] == .nil then world~env~remove(frame[i][1]); else world~env[frame[i][1]] = frame[i][2]
  end

::method redirect
  expose world
  use strict arg redirs, io
  rio = io~copy
  do r over redirs
    fd = r["fd"]; op = r["op"]
    if op~left(2) == "<<" then target = self~expandString(r["target"])          /* a here-document is not a path */
    else target = self~expandString(self~tilde(r["target"]))
    select
      when op == ">&" | op == "<&" then do
        if fd == "" then do
          if op == ">&" then fd = 1
          else fd = 0
        end
        if target == "-" then do; rio[fd] = .ShellSink~new("null"); iterate; end
        if datatype(target, "W") then do
          if \rio~hasIndex(target + 0) then return target || ": Bad file descriptor"
          rio[fd + 0] = rio[target + 0]
          iterate
        end
        /* >&file means both streams to file */
        sink = self~openFile(target, .false)
        if sink~isA(.String) then return sink
        rio[1] = sink; rio[2] = sink
      end
      when op == "&>" then do
        sink = self~openFile(target, .false)
        if sink~isA(.String) then return sink
        rio[1] = sink; rio[2] = sink
      end
      when op == ">" | op == ">|" | op == ">>" then do
        if fd == "" then fd = 1
        sink = self~openFile(target, op == ">>")
        if sink~isA(.String) then return sink
        rio[fd + 0] = sink
      end
      when op == "<<<" then do; rio["in"] = target || "0a"x; rio["cursor"] = .ShellCursor~new; end
      when op == "<<" then do; rio["in"] = target; rio["cursor"] = .ShellCursor~new; end          /* a here-document */
      when op == "<" then do
        n = world~node(target)
        why = world~whyNot(target, "r"); if why \== "" then return target || ":" why
        if n["type"] == "d" then return target || ": Is a directory"
        rio["in"] = n["data"]; rio["cursor"] = .ShellCursor~new; rio["cursor"]~file = .true
      end
      otherwise return "unsupported redirection" op
    end
  end
  return rio

::method openFile
  expose world
  use strict arg target, append
  if target == "/dev/null" then return .ShellSink~new("null", "/dev/null", world)
  p = world~abs(target)
  parent = .ShellPath~parentOf(p)
  if \world~isDir(parent) then return target || ": No such file or directory"
  if world~isDir(p) then return target || ": Is a directory"
  why = world~whyNot(target, "w"); if why == "Permission denied" then return target || ":" why
  n = world~node(p)
  if n == .nil then n = world~file(p, "")
  else if \append then n["data"] = ""
  return .ShellSink~new("file", p, world)

/* ------------------------------------------------------------------ expansion */
/* words -> fields (Array of Strings) */
::method expandWords
  expose nomatch
  use strict arg words
  nomatch = ""
  out = .array~new
  do w over words
    do f over self~expandWord(w); out~append(f); end
  end
  return out

/* a word as one string: no splitting, no globbing */
::method expandString
  use strict arg parts
  s = ""
  do seg over self~segments(parts, .true)
    s = s || seg[1]
  end
  return s

/* the word's segments: Array of (text, quoted, fieldBreakBefore) */
::method segments private
  expose world
  use strict arg parts, noSplit = .false
  segs = .array~new
  zsh = (world~shell == "zsh")
  if zsh then parts = self~zshSubs(parts)
  do p over parts
    kind = p[1]
    select
      when kind == "lit" then segs~append(.array~of(p[2], .false, .false))
      when kind == "sq" | kind == "esc" then segs~append(.array~of(p[2], .true, .false))
      when kind == "dq" then do
        if p[2]~items = 0 then segs~append(.array~of("", .true, .false))
        inner = p[2]
        if zsh then inner = self~zshSubs(inner)
        do q over inner
          if q[1] == "param", q[2] \== "@", \noSplit then do
            lst = self~paramList(q[2], .true)
            if lst \== .nil then do
              first = .true
              do a over lst
                segs~append(.array~of(a, .true, \first)); first = .false
              end
              if lst~items = 0 then segs~append(.array~of("", .false, .false))
              iterate
            end
          end
          if q[1] == "param", q[2] == "@" then do
            first = .true
            do a over world~args
              segs~append(.array~of(a, .true, \first)); first = .false
            end
            if world~args~items = 0 then segs~append(.array~of("", .false, .false))
            iterate
          end
          segs~append(.array~of(self~expandPart(q), .true, .false))
        end
      end
      otherwise do
        if kind == "param", \noSplit then do
          lst = self~paramList(p[2], .false)
          if lst \== .nil then do
            /* each element its own word: bash splits each further; zsh
               takes each whole and drops the empty ones */
            whole = (zsh & world~opts~at("shwordsplit") \== .true)
            first = .true
            do a over lst
              if \first then do
                brk = .array~of("", .false, .false); brk[4] = "lbreak"; segs~append(brk)
              end
              seg = .array~of(a, whole, .false)
              if whole then seg[4] = "zshparam"; else seg[4] = "split"
              segs~append(seg); first = .false
            end
            iterate
          end
        end
        v = self~expandPart(p)
        if noSplit then segs~append(.array~of(v, .true, .false))
        else if kind == "param", world~shell == "zsh", world~opts~at("shwordsplit") \== .true then do
          /* zsh: an unquoted parameter is one word, not globbed; empty, none */
          seg = .array~of(v, .true, .false); seg[4] = "zshparam"
          segs~append(seg)
        end
        else do
          /* unquoted expansion result: split on IFS later */
          seg = .array~of(v, .false, .false); seg[4] = "split"
          segs~append(seg)
        end
      end
    end
  end
  return segs

::method expandWord
  expose world nomatch
  use strict arg parts
  if world~shell == "zsh" then parts = self~equals(parts)
  segs = self~segments(self~tilde(parts))
  ifs = world~env~at("IFS"); if ifs == .nil then ifs = " " || "09"x || "0a"x
  /* build fields; each field is an Array of (text, quoted) */
  fields = .array~new
  cur = .array~new; started = .false
  do seg over segs
    if seg~items >= 4, seg[4] == "lbreak" then do   /* between list elements */
      if started then do; fields~append(cur); cur = .array~new; started = .false; end
      iterate
    end
    if seg[3] then do      /* "$@" boundary */
      fields~append(cur); cur = .array~new; started = .false
    end
    if seg~items >= 4, seg[4] == "zshparam" then do
      cur~append(.array~of(seg[1], .true))
      if seg[1] \== "" then started = .true
      iterate
    end
    if seg~items >= 4, seg[4] == "split" then do
      v = seg[1]
      i = 1
      do while i <= v~length
        c = v~substr(i, 1)
        if pos(c, ifs) > 0 then do
          if started then do; fields~append(cur); cur = .array~new; started = .false; end
          i = i + 1; iterate
        end
        j = i
        do while j <= v~length
          if pos(v~substr(j, 1), ifs) > 0 then leave
          j = j + 1
        end
        cur~append(.array~of(v~substr(i, j - i), .false)); started = .true
        i = j
      end
      iterate
    end
    cur~append(.array~of(seg[1], seg[2]))
    if seg[2] | seg[1] \== "" then started = .true
  end
  if started then fields~append(cur)
  /* pathname expansion, then quote removal */
  out = .array~new
  do f over fields
    text = ""; pat = ""; glob = .false
    do seg over f
      text = text || seg[1]
      if seg[2] then pat = pat || .ShellPath~escapeGlob(seg[1])
      else pat = pat || seg[1]
    end
    glob = .ShellExec~isPattern(pat)
    if world~opts~at("noglob") == .true then glob = .false
    if glob then do
      hits = self~glob(pat)
      if hits~items > 0 then do; do h over hits; out~append(h); end; iterate; end
      if world~opts["nullglob"] | world~opts~at("nullglob") == .true then iterate
      if world~shell == "zsh", world~opts~at("nomatch") \== .false then do
        if nomatch == "" then nomatch = text
      end
    end
    out~append(text)
  end
  return out

/* an unescaped * or ?, or a [ closed by a later ]: a lone "[" is literal */
::method isPattern class
  use strict arg pat
  i = 1
  do while i <= pat~length
    c = pat~substr(i, 1)
    if c == "\" then do; i = i + 2; iterate; end
    if c == "*" | c == "?" then return .true
    if c == "[", pat~pos("]", i + 2) > 0 then return .true
    i = i + 1
  end
  return .false

/* a word that begins with an unquoted ~ (alone or before a /) begins with a home directory: ~ is $HOME, ~name the home of
   that user where there is one. Any other ~ is left as it was typed. */
::method tilde private
  expose world
  use strict arg parts
  if parts~items = 0 then return parts
  if parts[1][1] \== "lit" then return parts
  t = parts[1][2]
  if t~left(1) \== "~" then return parts
  k = t~pos("/")
  if k = 0 then do
    if parts~items > 1 then return parts
    name = t~substr(2); rest = ""
  end
  else do; name = t~substr(2, k - 2); rest = t~substr(k); end
  home = .nil
  if name == "" then home = world~env~at("HOME")
  else if name == "root", world~exists("/root") then home = "/root"
  else if name~verify("abcdefghijklmnopqrstuvwxyz0123456789_-") = 0 then do
    if world~exists("/home/" || name) then home = "/home/" || name
  end
  if home == .nil then return parts
  out = .array~of(.array~of("sq", home))
  if rest \== "" then out~append(.array~of("lit", rest))
  do i = 2 to parts~items; out~append(parts[i]); end
  return out

/* zsh EQUALS: a word beginning with an unquoted "=name" is the command's
   path; an unknown name (and "==") ends the command line: zsh: = not found */
::method equals private
  expose world
  use strict arg parts
  if parts~items = 0 then return parts
  first = parts[1]
  if first[1] \== "lit" then return parts
  t = first[2]
  if t~left(1) \== "=" | t == "=" then return parts
  if world~opts~at("equals") == .false then return parts
  name = t~substr(2)
  k = name~pos("/"); rest = ""
  if k > 0 then do; rest = name~substr(k); name = name~left(k - 1); end
  cls = world~system~commands~at(name)
  if name == "" | cls == .nil then raise syntax 93.900 array("ABORT:zsh: " || name || " not found")
  path = world~system~pathOf(name)
  if cls~does == "shell_builtin" then raise syntax 93.900 array("ABORT:zsh: " || name || " not found")
  out = .array~of(.array~of("lit", path || rest))
  do i = 2 to parts~items; out~append(parts[i]); end
  return out

/* setopt / unsetopt: option names without case or underscores; "no" inverts */
::method setopt private
  expose world
  use strict arg argv
  on = (argv[1] == "setopt")
  do i = 2 to argv~items
    name = argv[i]~lower~changestr("_", "")
    val = on
    if name~left(2) == "no", name \== "nomatch", name \== "notify" then do; name = name~substr(3); val = \on; end
    world~opts[name] = val
  end
  return 0

/* pathname expansion over the virtual file system */
::method glob
  expose world
  use strict arg pat
  absolute = (pat~left(1) == "/")
  comps = .array~new
  do c over pat~makeArray("/")
    if c \== "" then comps~append(c)
  end
  if absolute then bases = .array~of("/")
  else bases = .array~of("")
  do ci = 1 to comps~items
    comp = comps[ci]
    nb = .array~new
    do b over bases
      dir = b
      if dir == "" then dir = world~cwd
      if \.ShellPath~hasGlob(comp) then do
        lit = .ShellPath~unescape(comp)
        cand = self~joinPath(b, lit)
        if world~guarded then if world~whyNot(cand, "") \== "" then iterate
        if world~exists(world~abs(cand)) then nb~append(cand)
        iterate
      end
      if \world~isDir(dir) then iterate
      if world~guarded then if world~whyNot(dir, "r") \== "" then iterate
      names = world~children(dir)
      if comp~left(1) == "." then do
        all = .array~of(".", "..")
        do nm over names; all~append(nm); end
        names = all
      end
      do name over .ShellPath~sortC(names)
        if name~left(1) == ".", comp~left(1) \== ".", \world~opts["dotglob"] then iterate
        if (name == "." | name == ".."), comp~left(1) \== "." then iterate
        if .ShellPath~match(comp, name) then nb~append(self~joinPath(b, name))
      end
    end
    bases = nb
  end
  return .ShellPath~sortC(bases)

::method joinPath private
  use strict arg base, name
  if base == "" then return name
  if base == "/" then return "/" || name
  return base || "/" || name

/* one expansion part -> its text */
::method expandPart private
  expose world
  use strict arg p
  select
    when p[1] == "param" then return self~param(p[2])
    when p[1] == "arith" then return self~arith(self~expandInArith(p[2]))
    when p[1] == "cmd" then return self~substitute(p[2])
    when p[1] == "psub" then do
      if world~shell == "sh32" | world~shell == "ksh" then raise syntax 93.900 array("virtual shell: <( ) in this shell is not modelled")
      fd = 63; do while world~present("/dev/fd/" || fd); fd = fd - 1; end
      got = self~capture(p[2], "", self~terminal); world~file("/dev/fd/" || fd, got[1]); self~fds~append("/dev/fd/" || fd)
      return "/dev/fd/" || fd
    end
    when p[1] == "esc" | p[1] == "lit" | p[1] == "sq" then return p[2]
    otherwise raise syntax 93.900 array("virtual bash: unknown part" p[1])
  end

/* $( ... ): runs in a subshell; trailing newlines are removed */
::method substitute private
  expose world substituted
  use strict arg src
  sink = .ShellSink~new("pipe", "$()", world)
  io = .directory~new; io["in"] = ""; io[1] = sink; io[2] = .ShellSink~new("T2", "", world)
  saved = world~env~copy; savedCwd = world~cwd; savedOpts = world~opts~copy
  tree = .ShellParser~new~parse(src)
  /* bash: a command substitution does not inherit set -e */
  if world~shell \== "zsh" then world~opts~remove("errexit")
  st = self~shellList(tree, io)
  world~env = saved; world~cwd = savedCwd; world~opts = savedOpts
  world~status = st; substituted = st
  v = sink~buf~string
  do while v~right(1) == "0a"x; v = v~left(v~length - 1); end
  return v

::method var private
  expose world zero
  use strict arg name
  select
    when name == "?" then return world~status
    when name == "#" then return world~args~items
    when name == "*" | name == "@" then return world~args~makeString("L", " ")
    when name == "$" then return 4242
    when name == "!" then return world~lastJob
    when name == "0" then do
      if zero \== "" then return zero
      return .ShellExec~shellName(world~shell)
    end
    when name == "BASH_VERSION", world~shell == "bash32" | world~shell == "sh32" then return "3.2.57(1)-release"
    when name == "ZSH_VERSION", world~shell == "zsh" then return "5.9"
    when datatype(name, "W") then do
      if name > world~args~items then return .nil
      return world~args[name]
    end
    otherwise do
      v = self~held(name)
      if v == .nil then return .nil
      if \v~isA(.Array) then return v
      /* an array named as one value: bash gives element 0, zsh all of them */
      if world~shell == "zsh" then return v~allItems~makeString("L", " ")
      return v[1]
    end
  end

::method unbound private
  expose world
  use strict arg name
  if datatype(name, "W") then name = "$" || name
  /* bash gives 127, and 1 when set -e is on as well (seen in 5.2.21) */
  st = 127
  if world~opts~at("errexit") == .true then st = 1
  raise syntax 93.900 array("EXIT:" || st || ":" || .ShellExec~shellName(world~shell) || ": line 1: " || name || ": unbound variable")

/* a variable's value, PIPESTATUS among them */
::method held private
  expose world
  use strict arg name
  if name == "PIPESTATUS", world~shell \== "zsh" then return world~pipeStatus
  if name == "pipestatus", world~shell == "zsh" then return world~pipeStatus
  return world~valueOf(name)

::method param private
  expose world
  use strict arg spec
  if spec~left(1) == "!", spec~length > 4, spec~right(1) == "]" then do
    lst = self~paramList(spec~left(spec~length - 3) || "[@]", .true)
    if lst \== .nil then return lst~makeString("L", " ")
  end
  if spec~left(1) == "#", spec~length > 1 then do
    inner = spec~substr(2)
    b = inner~pos("[")
    if b > 1, inner~right(1) == "]" then do
      sub = inner~substr(b + 1, inner~length - b - 1)
      if sub == "@" | sub == "*" then return self~elements(inner~left(b - 1))~items
      e = self~element(inner~left(b - 1), sub)
      if e == .nil then return 0
      return world~charCount(e)
    end
    if world~shell == "zsh" then do
      av = world~env~at(inner)
      if av \== .nil then if av~isA(.Array) then return av~items
    end
    v = self~var(spec~substr(2))
    if v == .nil then do
      if world~opts~at("nounset") == .true, wordpos(inner, "@ *") = 0 then self~unbound(inner)
      return 0
    end
    return world~charCount(v)
  end
  /* name, then operator */
  j = 1
  if pos(spec~left(1), "?#*@$!-") > 0 then j = 2
  else do while j <= spec~length
    c = spec~substr(j, 1)
    if \(datatype(c, "A") | c == "_") then leave
    j = j + 1
  end
  name = spec~left(j - 1)
  rest = spec~substr(j)
  v = self~var(name)
  /* name[subscript], then any operator applies to that element */
  if rest~left(1) == "[" then do
    c = rest~pos("]")
    if c = 0 then raise syntax 93.900 array("virtual shell: bad substitution ${" || spec || "}")
    sub = rest~substr(2, c - 2); rest = rest~substr(c + 1)
    if (sub == "@" | sub == "*"), rest~left(1) == ":", pos(rest~substr(2, 1), "-=+?") = 0 then
      return self~slice(self~elements(name), rest)~makeString("L", " ")
    v = self~element(name, sub)
  end
  /* set -u: an unset name ends the shell, unless the expansion provides for it */
  if v == .nil, world~opts~at("nounset") == .true, wordpos(name, "@ *") = 0 then do
    r = rest; if r~left(1) == ":" then r = r~substr(2)
    if r == "" | pos(r~left(1), "-=+?") = 0 then self~unbound(name)
  end
  if rest == "" then do
    if v == .nil then return ""
    return v
  end
  /* ${x:offset} and ${x:offset:length} */
  if rest~left(1) == ":", pos(rest~substr(2, 1), "-=+?") = 0 then do
    if v == .nil then v = ""
    if world~charCount(v) \= v~length then raise syntax 93.900 array("virtual shell: a substring of non-ASCII text in a UTF-8 locale is not modelled")
    sp = rest~substr(2)
    parse var sp off ":" len
    o = self~arith(self~expandInArith(off))
    if o < 0 then do
      o = v~length + o
      if o < 0 then return ""
    end
    if o >= v~length then return ""
    if sp~pos(":") = 0 then return v~substr(o + 1)
    l = self~arith(self~expandInArith(len))
    if l < 0 then do
      /* bash 4.2 and later: up to that many from the end; 3.2: an error */
      if world~shell \== "bash" then raise syntax 93.900 array("virtual shell: a negative substring length is not modelled here")
      l = v~length + l - o
      if l < 0 then raise syntax 93.900 array("virtual bash: substring expression < 0")
    end
    return v~substr(o + 1, min(l, v~length - o))
  end
  /* ${x,,} ${x^^} ${x,} ${x^}: bash 4 and later; bash 3.2 ends the line */
  if pos(rest~left(1), ",^") > 0 then do
    if world~shell == "bash32" | world~shell == "sh32" | world~shell == "ksh" then raise syntax 93.900 array("ABORT:" || .ShellExec~shellName(world~shell) || ": ${" || spec || "}: bad substitution")
    if v == .nil then v = ""
    select
      when rest == ",," then return v~lower
      when rest == "^^" then return v~upper
      when rest == "," then return v~left(1)~lower || v~substr(2)
      when rest == "^" then return v~left(1)~upper || v~substr(2)
      otherwise nop
    end
  end
  ops = ":- := :+ :? ## %% // - = + ? # % /"
  op = ""
  do o over ops~makeArray(" ")
    if rest~left(o~length) == o then do; op = o; leave; end
  end
  if op == "" then raise syntax 93.900 array("virtual bash: bad substitution ${" || spec || "}")
  wordText = rest~substr(op~length + 1)
  wparts = .ShellLexer~new~tokens(wordText)
  word = ""
  if wparts~items > 0 then do t over wparts
    if t["type"] == "WORD" then word = word || self~expandString(t["parts"])
    else word = word || t["text"]
  end
  unsetOrNull = (v == .nil); if \unsetOrNull then unsetOrNull = (v == "")
  select
    when op == ":-" then do; if unsetOrNull then return word; return v; end
    when op == "-" then do; if v == .nil then return word; return v; end
    when op == ":=" then do; if unsetOrNull then do; world~env[name] = word; return word; end; return v; end
    when op == "=" then do; if v == .nil then do; world~env[name] = word; return word; end; return v; end
    when op == ":+" then do; if unsetOrNull then return ""; return word; end
    when op == "+" then do; if v == .nil then return ""; return word; end
    when op == ":?" | op == "?" then do
      if (op == ":?" & unsetOrNull) | (op == "?" & v == .nil) then raise syntax 93.900 array("bash:" name || ":" word)
      return v
    end
    otherwise nop
  end
  if v == .nil then v = ""
  pat = wordText~strip   /* patterns: quoted parts would be literal; plain here */
  select
    when op == "#" | op == "##" then do
      best = -1
      do k = 0 to v~length
        if .ShellPath~match(pat, v~left(k)) then do
          best = k
          if op == "#" then leave
        end
      end
      if best < 0 then return v
      return v~substr(best + 1)
    end
    when op == "%" | op == "%%" then do
      best = -1
      if op == "%" then do k = v~length to 0 by -1
        if .ShellPath~match(pat, v~substr(k + 1)) then do; best = k; leave; end
      end
      else do k = 0 to v~length
        if .ShellPath~match(pat, v~substr(k + 1)) then do; best = k; leave; end
      end
      if best < 0 then return v
      return v~left(best)
    end
    when op == "/" | op == "//" then do
      parse var wordText from "/" to
      out = ""; i = 1; done = .false
      do while i <= v~length
        hit = 0
        if \done then do k = v~length to i by -1
          if .ShellPath~match(from, v~substr(i, k - i + 1)) then do; hit = k - i + 1; leave; end
        end
        if hit > 0 then do
          out = out || to; i = i + hit
          if op == "/" then done = .true
          iterate
        end
        out = out || v~substr(i, 1); i = i + 1
      end
      return out
    end
    otherwise return v
  end

/* $NAME inside $(( )) */
::method expandInArith private
  use strict arg expr
  expr = expr~changeStr('"', "")
  if expr~verify("$`", "M") = 0 then return expr
  q = .ShellLexer~new~tokens('"' || expr || '"')
  return self~expandString(q[1]["parts"])

/* integer arithmetic: ShellArith of ShellScript.cls. An error ends the command line, as in bash. */
::method arith
  expose world
  use strict arg expr
  signal on syntax name wrong
  return .ShellArith~new(self, expr)~value
wrong:
  c = condition("O"); said = ""
  if c~additional \== .nil then if c~additional~items > 0 then said = c~additional[1]~string
  if said~abbrev("ARITH:") then raise syntax 93.900 array("ABORT:" || .ShellExec~shellName(world~shell) || ": " || said~substr(7))
  raise propagate

/* (( )) and let: an error is the status 1 */
::method arithCommand
  expose world
  use strict arg expr, io, name
  signal on syntax name wrong
  v = .ShellArith~new(self, self~expandInArith(expr))~value
  return v = 0
wrong:
  c = condition("O"); said = ""
  if c~additional \== .nil then if c~additional~items > 0 then said = c~additional[1]~string
  if \said~abbrev("ARITH:") then raise propagate
  io[2]~write(.ShellExec~shellName(world~shell) || ": " || name || ": " || said~substr(7) || "0a"x)
  return 1

/* the names of an expression: what ShellArith asks its shell for */
::method plainZero                       /* 010 is ten in zsh, eight in the others */
  expose world
  return world~shell == "zsh"
::method arithGet
  expose world
  use strict arg name, sub
  if sub \== .nil then return self~element(name, sub)
  v = self~held(name)
  if v \== .nil then if v~isA(.Array) then return self~element(name, world~shell == "zsh")
  if v == .nil then if world~opts~at("nounset") == .true then self~unbound(name)
  return v
::method arithSet
  expose world
  use strict arg name, sub, v
  if sub == .nil then world~env[name] = v || ""
  else self~doAssign(.directory~of(.array~of("parts", .array~of(.array~of("lit", name || "[" || self~arith(self~expandInArith(sub)) || "]=" || v)))))

/* ------------------------------------------------------------------ [[ ]], case */
/* a word as a pattern: what was quoted stands for itself */
::method asPattern private
  use strict arg parts
  pat = ""
  do p over self~tilde(parts)
    select                                               /* the value of an unquoted $name is a pattern too */
      when p[1] == "lit" then pat = pat || p[2]
      when wordpos(p[1], "sq esc dq") > 0 then pat = pat || .ShellPath~escapeGlob(self~expandString(.array~of(p)))
      otherwise pat = pat || self~expandString(.array~of(p))
    end
  end
  return pat

/* a word as a regular expression: what was quoted stands for itself */
::method asRegex private
  use strict arg parts
  re = ""
  do p over parts
    if p[1] == "lit" then re = re || p[2]
    else if p[1] == "esc" then re = re || "\" || p[2]
    else if p[1] == "sq" | p[1] == "dq" then do c over self~expandString(.array~of(p))~makeArray("")
      if pos(c, ".[]*^$\+?(){}|") > 0 then re = re || "\"
      re = re || c
    end
    else re = re || self~expandString(.array~of(p))
  end
  return re

::method condValue private               /* 0 true, 1 false, 2 wrong */
  expose cond ck world
  use strict arg pieces, io
  keepCond = .nil; if var("COND") then do; keepCond = cond; keepK = ck; end
  cond = pieces; ck = 1
  signal on syntax name wrong
  r = self~condOr(io, .true)
  if ck <= cond~items then raise syntax 93.900 array("virtual bash: this [[ ]] is not modelled")
  if keepCond \== .nil then do; cond = keepCond; ck = keepK; end
  return \r
wrong:
  if keepCond \== .nil then do; cond = keepCond; ck = keepK; end
  c = condition("O"); said = ""
  if c~additional \== .nil then if c~additional~items > 0 then said = c~additional[1]~string
  if \said~abbrev("ARITH:") then raise propagate
  io[2]~write(.ShellExec~shellName(world~shell) || ": [[: " || said~substr(7) || "0a"x)
  return 1

::method condOp private
  expose cond ck
  if ck > cond~items then return ""
  if cond[ck][1] \== "op" then return ""
  return cond[ck][2]
::method condOr private
  expose ck
  use strict arg io, live
  v = self~condAnd(io, live)
  do while self~condOp == "||"; ck = ck + 1; r = self~condAnd(io, live & \v); v = v | r; end
  return v
::method condAnd private
  expose ck
  use strict arg io, live
  v = self~condOne(io, live)
  do while self~condOp == "&&"; ck = ck + 1; r = self~condOne(io, live & v); v = v & r; end
  return v
::method condText private
  use strict arg piece
  if piece[1] == "op" then return piece[2]
  if piece[2]~items = 1, piece[2][1][1] == "lit" then return piece[2][1][2]
  return ""
::method condOne private
  expose cond ck world
  use strict arg io, live
  if ck > cond~items then raise syntax 93.900 array("unexpected end of [[ ]]")
  t = self~condText(cond[ck])
  if t == "!" then do; ck = ck + 1; return \self~condOne(io, live); end
  if self~condOp == "(" then do
    ck = ck + 1; v = self~condOr(io, live)
    if self~condOp \== ")" then raise syntax 93.900 array("[[ ]] without )")
    ck = ck + 1
    return v
  end
  more = cond~items - ck
  nextText = ""; if more > 0 then nextText = self~condText(cond[ck + 1])
  binary = wordpos(nextText, "= == != =~ < > -eq -ne -lt -le -gt -ge -nt -ot -ef") > 0
  if \binary, t~length = 2, t~left(1) == "-", more > 0, self~condOpAt(ck + 1) == "" then do
    arg = cond[ck + 1][2]; ck = ck + 2
    if \live then return .false
    x = self~expandString(self~tilde(arg))
    if t == "-v" then return self~held(x) \== .nil
    return .CmdTest~new~eval(self, .array~of(t, x), io) = 0
  end
  if \binary then do
    x = cond[ck][2]; ck = ck + 1
    if \live then return .false
    return self~expandString(self~tilde(x)) \== ""
  end
  if more < 2 then raise syntax 93.900 array("unexpected end of [[ ]]")
  a = cond[ck][2]; b = cond[ck + 2]; ck = ck + 3
  if b[1] == "op" then raise syntax 93.900 array("unexpected" b[2] "in [[ ]]")
  if \live then return .false
  a = self~expandString(self~tilde(a))
  select
    when nextText == "=" | nextText == "==" then return .ShellPath~match(self~asPattern(b[2]), a)
    when nextText == "!=" then return \.ShellPath~match(self~asPattern(b[2]), a)
    when nextText == "=~" then do
      hit = .ShellRex~for(self~asRegex(b[2]))~find(a)
      if world~shell == "zsh" then do
        if hit == .nil then return .false
        raise syntax 93.900 array("virtual zsh: what =~ leaves in $MATCH is not modelled; use ==")
      end
      found = .array~new
      if hit \== .nil then do
        found[1] = a~substr(hit[1], hit[2] - hit[1])
        do g = 1 to .ShellRex~for(self~asRegex(b[2]))~groupCount
          if hit[3]~hasIndex(g) then found[g + 1] = a~substr(hit[3][g][1], hit[3][g][2] - hit[3][g][1]); else found[g + 1] = ""
        end
      end
      world~env["BASH_REMATCH"] = found
      return hit \== .nil
    end
    when nextText == "<" then return a << self~expandString(self~tilde(b[2]))
    when nextText == ">" then return a >> self~expandString(self~tilde(b[2]))
    when wordpos(nextText, "-nt -ot -ef") > 0 then return .CmdTest~new~eval(self, .array~of(a, nextText, self~expandString(b[2])), io) = 0
    otherwise do
      x = .ShellArith~new(self, a)~value; y = .ShellArith~new(self, self~expandString(b[2]))~value
      select
        when nextText == "-eq" then return x = y
        when nextText == "-ne" then return x \= y
        when nextText == "-lt" then return x < y
        when nextText == "-le" then return x <= y
        when nextText == "-gt" then return x > y
        otherwise return x >= y
      end
    end
  end
::method condOpAt private
  expose cond
  use strict arg at
  if cond[at][1] == "op" then return cond[at][2]
  return ""
