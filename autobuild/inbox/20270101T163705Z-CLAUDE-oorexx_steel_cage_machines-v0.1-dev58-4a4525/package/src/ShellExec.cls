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
::options digits 30       /* the integers of a shell have 64 bits */

/* where a stream goes */
::class ShellSink public
::constant module_version "0.1-dev58"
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

/* the result of running a command line */
/* how far the input has been read: shared by every command that reads the same input, so that a
   second read gets the second line (while read line; do ...; done < file) */
::class ShellCursor public
::constant module_version "0.1-dev58"
::constant module_lastChanged "2027-01-01"
::attribute used
::attribute file        /* the input is a file, so a program can put its place back */
::method init
  self~used = 0; self~file = .false

::class ShellResult public
::constant module_version "0.1-dev58"
::constant module_lastChanged "2026-12-21"
::attribute out
::attribute err
::attribute status
::attribute effects
::attribute world

::class ShellExec public
::constant module_version "0.1-dev58"
::constant module_lastChanged "2027-01-01"
::attribute world
::attribute steps

::method init
  expose world steps nomatch asking spared substituted zero
  use strict arg world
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
  r~effects = world~effects; r~world = world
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
  before = asking
  signal on syntax name ended
  return self~execList(tree, io)
ended:
  c = condition("O")
  msg = ""
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then msg = c["ADDITIONAL"][1]~string
  if msg~left(5) \== "EXIT:" then raise propagate
  asking = before
  parse var msg "EXIT:" st ":" text
  if text \== "" then io[2]~write(text || "0a"x)
  world~status = st
  return st

::method tick private
  expose steps
  steps = steps + 1
  if steps > 200000 then raise syntax 93.900 array("virtual bash: step limit reached")

/* ------------------------------------------------------------------ control */
::method execList
  expose world asking spared
  use strict arg node, io
  st = 0
  do item over node["items"]
    st = self~execAndOr(item, io)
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

::method execAndOr private
  expose world asking spared
  use strict arg node, io
  n = node["ops"]~items
  if n > 0 then asking = asking + 1
  st = self~execPipe(node["items"][1], io)
  if n > 0 then asking = asking - 1
  ran = 0
  do i = 1 to n
    op = node["ops"][i]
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
  expose world asking
  use strict arg cmd, io
  saved = world~env~copy; savedCwd = world~cwd; savedOpts = world~opts~copy; before = asking
  signal on syntax name ended
  st = self~execCommand(cmd, io)
  signal off syntax
back:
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
  expose world
  use strict arg node, io
  self~tick
  select
    when node["kind"] == "simple" then return self~execSimple(node, io)
    when node["kind"] == "for" then do
      rio = self~redirect(node["redirs"], io)
      if rio~isA(.String) then return self~fail(io, rio)
      if node["words"] == .nil then items = world~args
      else items = self~expandWords(node["words"])
      st = 0
      do v over items
        world~env[node["name"]] = v
        st = self~execList(node["body"], rio)
      end
      return st
    end
    when node["kind"] == "while" then do
      rio = self~redirect(node["redirs"], io)
      if rio~isA(.String) then return self~fail(io, rio)
      st = 0
      do forever
        self~tick
        c = self~ask(node["cond"], rio)
        if node["until"] then do; if c = 0 then leave; end
        else if c \= 0 then leave
        st = self~execList(node["body"], rio)
      end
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
    when node["kind"] == "group" then do
      rio = self~redirect(node["redirs"], io)
      if rio~isA(.String) then return self~fail(io, rio)
      return self~execList(node["body"], rio)
    end
    when node["kind"] == "subshell" then do
      rio = self~redirect(node["redirs"], io)
      if rio~isA(.String) then return self~fail(io, rio)
      saved = world~env~copy; savedCwd = world~cwd; savedOpts = world~opts~copy
      st = self~shellList(node["body"], rio)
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
  expose world nomatch substituted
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
    saved = world~env~copy
    do a over node["assigns"]
      self~doAssign(a)
    end
  end
  /* a function of this shell comes before every command of that name; return ends it */
  if world~functions~hasIndex(argv[1]) then do
    st = self~callFunction(argv, rio)
    if saved \== .nil then world~env = saved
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
    if world~depth = 0 then do; rio[2]~write(.ShellExec~shellName(world~shell) || ": return: can only `return' from a function or sourced script" || "0a"x); world~status = 1; return 1; end
    raise syntax 93.900 array("RETURN:" || st)
  end
  rec = .directory~new
  rec["argv"] = argv; rec["fd1"] = rio[1]~label; rec["fd2"] = rio[2]~label
  rec["top"] = 1; rec["inlen"] = rio["in"]~length
  world~effect("exec", rec)
  st = .ShellCommands~run(self, argv, rio)
  if saved \== .nil then world~env = saved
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
/* a function is called: its words are $1 $2 ..., and they are the caller's again afterwards */
::method callFunction private
  expose world
  use strict arg argv, io
  if world~depth >= 100 then raise syntax 93.900 array("ABORT:" || .ShellExec~shellName(world~shell) || ": " || argv[1] || ": maximum function nesting level exceeded (100)")
  saved = world~args; mine = .array~new; do i = 2 to argv~items; mine~append(argv[i]); end
  world~args = mine; world~depth = world~depth + 1; deep = world~depth
  world~locals~append(.array~new)
  signal on syntax name back
  st = self~execCommand(world~functions[argv[1]], io)
  world~args = saved; world~depth = deep - 1; self~endLocals
  return st
back:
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
        if n == .nil then return target || ": No such file or directory"
        if n["type"] == "d" then return target || ": Is a directory"
        rio["in"] = n["data"]; rio["cursor"] = .ShellCursor~new; rio["cursor"]~file = .true
      end
      otherwise return "unsupported redirection" op
    end
  end
  return rio

::method openFile private
  expose world
  use strict arg target, append
  if target == "/dev/null" then return .ShellSink~new("null", "/dev/null", world)
  p = world~abs(target)
  parent = .ShellPath~parentOf(p)
  if \world~isDir(parent) then return target || ": No such file or directory"
  if world~isDir(p) then return target || ": Is a directory"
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
        if world~exists(world~abs(cand)) then nb~append(cand)
        iterate
      end
      if \world~isDir(dir) then iterate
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
  return world~env~at(name)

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
  expose world
  use strict arg expr
  out = ""; i = 1
  do while i <= expr~length
    c = expr~substr(i, 1)
    if c == "$" then do
      j = i + 1
      if expr~substr(j, 1) == "{" then do
        k = expr~pos("}", j)
        out = out || self~param(expr~substr(j + 1, k - j - 1)); i = k + 1; iterate
      end
      k = j
      do while k <= expr~length
        if \(datatype(expr~substr(k, 1), "A") | expr~substr(k, 1) == "_") then leave
        k = k + 1
      end
      v = self~var(expr~substr(j, k - j)); if v == .nil then v = 0
      out = out || v; i = k; iterate
    end
    out = out || c; i = i + 1
  end
  return out

/* integer arithmetic as bash does it (C rules: division truncates) */
::method arith
  expose world atoks ak
  use strict arg expr
  numeric digits 30
  atoks = .array~new
  i = 1
  do while i <= expr~length
    c = expr~substr(i, 1)
    if c == " " | c == "09"x | c == "0a"x then do; i = i + 1; iterate; end
    two = expr~substr(i, 2)
    if wordpos(two, "<= >= == != && || << >> **") > 0 then do; atoks~append(two); i = i + 2; iterate; end
    if pos(c, "+-*/%()<>!") > 0 then do; atoks~append(c); i = i + 1; iterate; end
    j = i
    do while j <= expr~length
      if \(datatype(expr~substr(j, 1), "A") | expr~substr(j, 1) == "_") then leave
      j = j + 1
    end
    if j = i then raise syntax 93.900 array("virtual bash: bad arithmetic" expr)
    atoks~append(expr~substr(i, j - i)); i = j
  end
  ak = 1
  v = self~aOr
  return .ShellExec~wrap(v)

/* a shell counts in 64 bits with a sign, and goes round at the end */
::method wrap class
  use strict arg v
  if v >= -9223372036854775808, v <= 9223372036854775807 then return v
  v = v // 18446744073709551616
  if v < 0 then v = v + 18446744073709551616
  if v > 9223372036854775807 then v = v - 18446744073709551616
  return v

::method aPeek private
  expose atoks ak
  if ak > atoks~items then return ""
  return atoks[ak]
::method aTake private
  expose atoks ak
  t = atoks[ak]; ak = ak + 1
  return t
::method aOr private
  v = self~aAnd
  do while self~aPeek == "||"; t = self~aTake; r = self~aAnd; v = (v \= 0 | r \= 0); end
  return v
::method aAnd private
  v = self~aCmp
  do while self~aPeek == "&&"; t = self~aTake; r = self~aCmp; v = (v \= 0 & r \= 0); end
  return v
::method aCmp private
  v = self~aAdd
  do while wordpos(self~aPeek, "< > <= >= == !=") > 0
    op = self~aTake; r = self~aAdd
    select
      when op == "<" then v = (v < r)
      when op == ">" then v = (v > r)
      when op == "<=" then v = (v <= r)
      when op == ">=" then v = (v >= r)
      when op == "==" then v = (v = r)
      otherwise v = (v \= r)
    end
  end
  return v
::method aAdd private
  v = self~aMul
  do while wordpos(self~aPeek, "+ -") > 0
    op = self~aTake; r = self~aMul
    if op == "+" then v = v + r; else v = v - r
  end
  return v
::method aMul private
  v = self~aPow
  do while wordpos(self~aPeek, "* / %") > 0
    op = self~aTake; r = self~aPow
    if op \== "*", r = 0 then raise syntax 93.900 array("virtual bash: division by 0")
    select
      when op == "*" then v = v * r
      when op == "/" then v = v % r
      otherwise v = v // r
    end
  end
  return v
::method aPow private
  v = self~aUnary
  if self~aPeek == "**" then do
    t = self~aTake; r = self~aPow
    v = v ** r
  end
  return v
::method aUnary private
  expose world
  t = self~aPeek
  if t == "-" then do; t = self~aTake; return -self~aUnary; end
  if t == "+" then do; t = self~aTake; return self~aUnary; end
  if t == "!" then do; t = self~aTake; return (self~aUnary = 0); end
  if t == "(" then do
    t = self~aTake; v = self~aOr
    if self~aTake \== ")" then raise syntax 93.900 array("virtual bash: ) missing")
    return v
  end
  t = self~aTake
  if t~lower~left(2) == "0x", t~length > 2, t~substr(3)~datatype("X") then return .ShellExec~wrap(x2d(t~substr(3)))
  if datatype(t, "W") then return t + 0
  v = world~env~at(t)
  if v == .nil then return 0
  if \datatype(v, "W") then return 0
  return v + 0

