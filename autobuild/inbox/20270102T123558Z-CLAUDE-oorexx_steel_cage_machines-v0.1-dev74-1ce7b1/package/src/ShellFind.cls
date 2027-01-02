/* ShellFind.cls -- find and xargs of the virtual shells, as GNU findutils has them.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-22 (the first form, in ShellCommands.cls); written again by Claude
 * (Opus 5.6), 2027-01-01, with the whole expression of find: -o, !, ( ), -prune, -printf, -regex, -perm.
 * Compared with GNU findutils 4.9.0 in the locale C (tests/fixtures/sh_find.txt).
 * A file has one time, when it was written: -mmin, -newer and -newermt want a machine whose clock was set; -mtime also knows the age in
 * days that the words of a machine gave to a file. The names in a folder come in the order of the alphabet; a real one has the order of its disk.
 */
::requires "ShellText.cls"
::options digits 20

/* what find and xargs start: a program, never a builtin of the shell (find -exec cd is "No such file or directory") */
::routine shellStart public
  use strict arg exec, run, io, tool
  w = exec~world; name = run[1]; there = .true
  if wordpos(name, "cd export unset set shift return exit source . eval read let local declare typeset jobs wait fg bg alias unalias : readonly trap break continue history exec") > 0 then there = .false
  else if w~system~commands~at(name) == .nil, \w~system~knows(name) then do
    there = .false
    if w~net \== .nil then there = w~net~answers(name)
    if \there, w~programs \== .nil then there = w~programs~answers(w, name)
  end
  if \there then do; io[2]~write(tool || ":" shellQuoted(tool, name) || ": No such file or directory" || "0a"x); return 127; end
  d = .directory~new; d["argv"] = run; d["fd1"] = io[1]~label; d["fd2"] = io[2]~label
  w~effect("exec", d)
  return .ShellCommands~run(exec, run, io)
::routine shellQuoted
  use strict arg tool, name
  if tool == "env" then return "'" || name || "'"
  if tool == "find" then return "'" || name || "'"
  return name

::class CmdFind subclass TextTool public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-01"
::constant does "file_lister"
::constant can "find_files=find+DIR+-type+f+-print find_exec_each=find+DIR+-type+f+-exec+ARG+{}+;"
::method run
  expose w exec io ioOut argv i st batch maxd mind deep follow finished acts regexType root distro
  use strict arg exec, argv, io
  ioOut = io; w = exec~world; distro = w~distro; st = 0; batch = .array~new; maxd = -1; mind = 0; deep = .false; follow = .false; finished = .false; acts = .false; regexType = "emacs"
  paths = .array~new; i = 2
  do while i <= argv~items, wordpos(argv[i], "-P -L -H") > 0
    if argv[i] == "-H" then self~nm("find", "-H"); follow = argv[i] == "-L"; i = i + 1
  end
  do while i <= argv~items
    a = argv[i]; if a~left(1) == "-" | a == "(" | a == "!" | a == "," | a == ")" then leave
    paths~append(a); i = i + 1
  end
  if paths~items = 0 then do
    if distro == "macos" then do; self~err(io, "usage: find [-H | -L | -P] [-EXdsx] [-f path] path ... [expression]"); self~err(io, "       find [-H | -L | -P] [-EXdsx] -f path [path ...] [expression]"); return 1; end
    if distro == "aix" then self~nm("find", "a path that is missing (AIX wants one), which")
    paths~append(".")
  end
  signal on syntax name said
  tree = .nil
  if i <= argv~items then tree = self~list
  if i <= argv~items then self~complain("find: invalid expression; you have too many ')'")
  signal off syntax
  if \acts then do; p = .array~of("print"); if tree == .nil then tree = p; else tree = .array~of("and", tree, p); end
  do root over paths
    if finished then leave
    if \w~present(root) then do; self~err(io, "find: '" || root || "': No such file or directory"); st = 1; iterate; end
    self~visit(root, root, 0, "", tree)
  end
  do b over batch
    run = b[1]~copy; run~appendAll(b[2]); if run~items = b[1]~items then iterate
    if shellStart(exec, run, io, "find") \= 0 then st = 1
  end
  return st
said:
  t = .nil; c = condition("O")~additional; if c \== .nil then if c~items > 0 then t = c[1]~string
  if t == .nil then raise propagate
  if \t~abbrev("FIND:") then raise propagate
  self~err(io, t~substr(6)); return 1
::method complain private
  use strict arg text
  raise syntax 93.900 array("FIND:" || text)

/* one file, then what is in the folder (or before it, with -depth) */
::method visit private
  expose w maxd mind deep follow finished root st ioOut
  use strict arg shown, path, depth, rel, tree
  f = .directory~new; f["shown"] = shown; f["path"] = path; f["depth"] = depth; f["rel"] = rel; f["root"] = root; f["pruned"] = .false
  n = w~lnode(path); if follow then do; t = w~node(path); if t \== .nil then n = t; end
  if depth = 0, path~right(1) == "/" then do; t = w~node(path); if t \== .nil then n = t; end
  f["node"] = n
  if \deep, depth >= mind then self~is(tree, f)
  if finished then return
  if n["type"] == "d", \f["pruned"], maxd < 0 | depth < maxd then if w~whyNot(path, "r") \== "" then do; self~err(ioOut, "find: '" || shown || "': Permission denied"); st = 1; end
  else do name over w~children(path)
    slash = "/"; if shown~right(1) == "/" then slash = ""
    below = name; if rel \== "" then below = rel || "/" || name
    self~visit(shown || slash || name, path || slash || name, depth + 1, below, tree)
    if finished then return
  end
  if deep, depth >= mind then self~is(tree, f)

/* ---- the expression: list = or {"," or}; or = and {"-o" and}; and = not {["-a"] not} */
::method list private
  expose i argv
  l = self~either
  do while i <= argv~items, argv[i] == ","; i = i + 1; l = .array~of("list", l, self~either); end
  return l
::method either private
  expose i argv
  l = self~both
  do while i <= argv~items, argv[i] == "-o" | argv[i] == "-or"
    i = i + 1; if i > argv~items then self~complain("find: expected an expression after '" || argv[i - 1] || "'")
    l = .array~of("or", l, self~both)
  end
  return l
::method both private
  expose i argv
  l = self~single
  do while i <= argv~items
    a = argv[i]; if a == "-o" | a == "-or" | a == "," | a == ")" then leave
    if a == "-a" | a == "-and" then do; i = i + 1; if i > argv~items then self~complain("find: expected an expression after '" || a || "'"); end
    l = .array~of("and", l, self~single)
  end
  return l
::method value private
  expose i argv
  use strict arg a
  if i > argv~items then self~complain("find: missing argument to `" || a || "'")
  i = i + 1; return argv[i - 1]
::method single private
  expose w i argv acts maxd mind deep regexType distro
  a = argv[i]; i = i + 1
  if a == "!" | a == "-not" then do
    if i > argv~items then self~complain("find: expected an expression after '" || a || "'")
    return .array~of("not", self~single)
  end
  if a == "(" then do
    if i > argv~items then self~complain("find: invalid expression; expected to find a ')' but didn't see one. Perhaps you need an extra predicate after '('")
    if argv[i] == ")" then self~complain("find: invalid expression; empty parentheses are not allowed.")
    l = self~list
    if i > argv~items then self~complain("find: invalid expression; I was expecting to find a ')' somewhere but did not see one.")
    i = i + 1; return l
  end
  if a~left(1) \== "-" then do
    t = "find: paths must precede expression: `" || a || "'"
    if i > 3 then if wordpos(argv[i - 3], "-name -iname -path -ipath -regex -iregex") > 0 then t = t || "0a"x || "find: possible unquoted pattern after predicate `" || argv[i - 3] || "'?"
    self~complain(t)
  end
  if distro == "macos", wordpos(a, "-printf -regextype -executable -readable -writable -fprint -xtype") > 0 then self~complain("find:" a || ": unknown primary or operator")
  if distro == "aix", wordpos(a, "-printf -regextype -executable -readable -writable -fprint -xtype -maxdepth -mindepth -print0 -delete -quit -empty") > 0 then self~nm("find", a "(GNU has it)")
  select
    when wordpos(a, "-name -iname -path -ipath -wholename -iwholename -lname -ilname") > 0 then return .array~of(a, self~value(a))
    when a == "-regextype" then do
      regexType = self~value(a)
      if wordpos(regexType, "emacs findutils-default posix-extended posix-egrep egrep posix-awk posix-basic ed sed grep posix-minimal-basic") = 0 then self~complain("find: Unknown regular expression type '" || regexType || "'")
      return .array~of("-true")
    end
    when a == "-regex" | a == "-iregex" then do
      pat = self~value(a); ere = .true
      if wordpos(regexType, "emacs findutils-default") > 0 then pat = self~fromEmacs(pat); else if pos("basic", regexType) > 0 | wordpos(regexType, "ed sed grep") > 0 then ere = .false
      return .array~of("-regex", pat, ere, a == "-iregex")
    end
    when a == "-type" | a == "-xtype" then do
      v = self~value(a)
      do t over v~makeArray(","); if t~length \= 1 | pos(t, "fdlbcps") = 0 then self~complain("find: Unknown argument to" a || ":" v); end
      return .array~of(a, v)
    end
    when a == "-size" then do
      v = self~value(a); t = v; if pos(t~left(1), "+-") > 0 then t = t~substr(2); if pos(t~right(1), "bcwkMG") > 0 then t = t~left(t~length - 1)
      if t == "" | t~verify("0123456789") > 0 then self~complain("find: Invalid argument `" || v || "' to -size")
      return .array~of(a, v)
    end
    when a == "-mtime" then do; v = self~value(a); if \datatype(v, "W") then self~complain("find: invalid argument `" || v || "' to `" || a || "'"); return .array~of(a, v); end
    when a == "-perm" then return self~permission(self~value(a))
    when a == "-user" | a == "-group" then return .array~of(a, self~value(a))
    when a == "-maxdepth" | a == "-mindepth" then do
      v = self~value(a); if v == "" | v~verify("0123456789") > 0 then self~complain("find: Expected a positive decimal integer argument to" a || ", but got '" || v || "'")
      if a == "-maxdepth" then maxd = v + 0; else mind = v + 0
      return .array~of("-true")
    end
    when a == "-depth" | a == "-d" then do; deep = .true; return .array~of("-true"); end
    when wordpos(a, "-xdev -mount -noleaf -warn -nowarn -ignore_readdir_race") > 0 then return .array~of("-true")
    when wordpos(a, "-true -false -empty -prune -executable") > 0 then return .array~of(a)
    when a == "-quit" | a == "-print" | a == "-print0" then do; acts = .true; return .array~of(a~substr(2)); end
    when a == "-delete" then do; acts = .true; deep = .true; return .array~of("delete"); end
    when a == "-printf" then do; acts = .true; return .array~of("printf", self~value(a)); end
    when a == "-exec" | a == "-execdir" then do
      acts = .true; cmd = .array~new; ended = ""
      do while i <= argv~items
        x = argv[i]; i = i + 1
        if x == ";" then do; ended = x; leave; end
        if x == "+", cmd~items > 0 then if cmd[cmd~items] == "{}" then do; ended = x; leave; end
        cmd~append(x)
      end
      if ended == "" | cmd~items = 0 then self~complain("find: missing argument to `" || a || "'")
      if ended == "+" then do
        if a == "-execdir" then self~nm("find", "-execdir with +")
        cmd~delete(cmd~items); if cmd~items = 0 then self~complain("find: invalid argument `+' to `-exec'")
        do x over cmd; if x~pos("{}") > 0 then self~complain("find: Only one instance of {} is supported with -exec ... +"); end
        return .array~of("batch", cmd, .array~new)
      end
      return .array~of(a~substr(2), cmd)
    end
    when a == "-mmin" then do; if \w~clock~runs then self~nm("find", "-mmin on a machine without a clock"); v = self~value(a); if \datatype(v, "W") then self~complain("find: invalid argument `" || v || "' to `-mmin'"); return .array~of(a, v); end
    when a == "-newer" | a == "-newermt" then do
      if \w~clock~runs then self~nm("find", a "on a machine without a clock"); v = self~value(a)
      if a == "-newermt" then do; t = .ShellTime~read(v, w~clock~now); if t == "" then self~complain("find: I cannot figure out how to interpret ‘" || v || "’ as a date or time"); end
      else do; x = w~node(v); if x == .nil then self~complain("find: ‘" || v || "’:" w~whyNot(v, "")); t = w~clock~of(x); end
      return .array~of("-newer", t)
    end
    when wordpos(a, "-anewer -cnewer -amin -cmin -atime -ctime -used -daystart") > 0 | a~abbrev("-newer") then self~nm("find", a "(the machines keep one time of a file: when it was written), which")
    when wordpos(a, "-ok -okdir -ls -fls -fprint -fprint0 -fprintf -inum -samefile -links -uid -gid -nouser -nogroup -readable -writable -fstype -context -follow -files0-from -help --help -version --version") > 0 then self~nm("find", a)
    otherwise self~complain("find: unknown predicate `" || a || "'")
  end

/* a regular expression of Emacs, which is what -regex means by itself: \( \) \| are the signs, ( ) | { } letters */
::method fromEmacs private
  use strict arg p
  out = ""; k = 1
  do while k <= p~length
    c = p~subChar(k)
    select
      when c == "\" then do; d = p~subChar(k + 1); if d \== "", pos(d, "()|") > 0 then out = out || d; else out = out || c || d; k = k + 2; end
      when c == "[" then do
        e = k + 1; if p~subChar(e) == "^" then e = e + 1; if p~subChar(e) == "]" then e = e + 1
        e = p~pos("]", e); if e = 0 then e = p~length
        out = out || p~substr(k, e - k + 1); k = e + 1
      end
      when pos(c, "()|{}") > 0 then do; out = out || "\" || c; k = k + 1; end
      otherwise do; out = out || c; k = k + 1; end
    end
  end
  return out

/* -perm 644, -perm -u+x, -perm /111 -> ("-perm", sign, the nine bits and the three before them as a number) */
::method permission private
  use strict arg v
  sign = ""; t = v; if pos(t~left(1), "-/") > 0 then do; sign = t~left(1); t = t~substr(2); end
  if t \== "", t~verify("01234567") = 0 then return .array~of("-perm", sign, self~bitsOf(t))
  set = copies("0", 12)
  do part over t~makeArray(",")
    k = part~verify("ugoa"); if k = 0 then self~complain("find: invalid mode `" || v || "'")
    who = part~left(k - 1); if who == "" | who~pos("a") > 0 then who = "ugo"; op = part~subChar(k); what = part~substr(k + 1)
    if pos(op, "+=") = 0 | what~verify("rwx") > 0 then self~nm("find", "-perm" v)
    do g over who~makeArray(""); do b over what~makeArray(""); set = set~overlay("1", 3 + (pos(g, "ugo") - 1) * 3 + pos(b, "rwx")); end; end
  end
  return .array~of("-perm", sign, set)
::method bitsOf private
  use strict arg octal
  out = ""; do c over octal~right(4, "0")~makeArray(""); out = out || x2b(c)~right(3); end
  return out

/* is the expression true of this file? The actions are done on the way, as find does */
::method is private
  expose w exec io st finished follow deep
  use strict arg e, f
  k = e[1]; n = f["node"]
  select
    when k == "and" then do; if \self~is(e[2], f) | finished then return .false; return self~is(e[3], f); end
    when k == "or" then do; if self~is(e[2], f) then return .true; if finished then return .false; return self~is(e[3], f); end
    when k == "not" then return \self~is(e[2], f)
    when k == "list" then do; yes = self~is(e[2], f); if finished then return yes; return self~is(e[3], f); end
    when k == "-true" then return .true
    when k == "-false" then return .false
    when k == "-name" then return .ShellPath~match(e[2], self~base(f))
    when k == "-iname" then return .ShellPath~match(e[2]~lower, self~base(f)~lower)
    when k == "-path" | k == "-wholename" then return .ShellPath~match(e[2], f["shown"])
    when k == "-ipath" | k == "-iwholename" then return .ShellPath~match(e[2]~lower, f["shown"]~lower)
    when k == "-lname" then return n["type"] == "l" & .ShellPath~match(e[2], n["data"])
    when k == "-ilname" then return n["type"] == "l" & .ShellPath~match(e[2]~lower, n["data"]~lower)
    when k == "-regex" then return .ShellRegex~matches(e[2], f["shown"], .false, e[3], e[4], .true)
    when k == "-type" then return wordpos(n["type"], e[2]~translate(" ", ",")) > 0
    when k == "-xtype" then do; if n["type"] == "l" then do; t = w~node(f["path"]); if t \== .nil then n = t; end; return wordpos(n["type"], e[2]~translate(" ", ",")) > 0; end
    when k == "-empty" then do; if n["type"] == "d" then return w~children(f["path"])~items = 0; return n["type"] == "f" & n["data"]~length = 0; end
    when k == "-size" then return self~sizeTest(e[2], self~sizeOf(n))
    when k == "-mtime" then do; if w~clock~runs then age = .ShellTime~floor(w~clock~now - w~clock~of(n), 86400); else do; age = n~at("age"); if age == .nil then age = 0; end; return self~compareN(e[2], age); end
    when k == "-mmin" then return self~compareN(e[2], .ShellTime~floor(w~clock~now - w~clock~of(n), 60))
    when k == "-newer" then return w~clock~of(n) > e[2]
    when k == "-user" then return n["owner"] == e[2]
    when k == "-group" then return n["group"] == e[2]
    when k == "-perm" then do
      m = self~bitsOf(n["mode"]); any = e[3]~pos("1") = 0; all = .true
      do j = 1 to 12; if e[3]~subChar(j) == "0" then iterate; if m~subChar(j) == "1" then any = .true; else all = .false; end
      if e[2] == "/" then return any; if e[2] == "-" then return all; return m == e[3]
    end
    when k == "-executable" then do
      if n["type"] == "l" then do; t = w~node(f["path"]); if t == .nil then return .false; n = t; end
      m = self~bitsOf(n["mode"]); x = m~subChar(6) || m~subChar(9) || m~subChar(12)
      if x == "000" then return .false; if x == "111" | w~user == "root" then return .true
      if n["owner"] == w~user then return x~left(1) == "1"
      self~nm("find", "-executable of a file that not everybody may run, which")
    end
    when k == "-prune" then do; if \deep then f["pruned"] = .true; return .true; end
    when k == "quit" then do; finished = .true; return .true; end
    when k == "print" then do; self~out(io, f["shown"] || "0a"x); return .true; end
    when k == "print0" then do; self~out(io, f["shown"] || "00"x); return .true; end
    when k == "printf" then do; self~out(io, self~format(e[2], f)); return .true; end
    when k == "delete" then do
      if f["shown"] == "." then return .true
      if n["type"] == "d" then if w~children(f["path"])~items > 0 then do; self~err(io, "find: cannot delete '" || f["shown"] || "': Directory not empty"); st = 1; return .false; end
      why = w~whyNot(f["path"], "d"); if why \== "" then do; self~err(io, "find: cannot delete '" || f["shown"] || "':" why); st = 1; return .false; end
      w~remove(f["path"]); return .true
    end
    when k == "exec" | k == "execdir" then do
      name = f["shown"]; back = w~cwd
      if k == "execdir" then do; name = "./" || self~base(f); w~cwd = .ShellPath~parentOf(w~abs(f["path"])); end
      run = .array~new; do c over e[2]; run~append(c~changeStr("{}", name)); end
      r = shellStart(exec, run, io, "find"); w~cwd = back; return r = 0
    end
    when k == "batch" then do; if e[3]~items = 0 then self~waiting(e); e[3]~append(f["shown"]); return .true; end
  end
::method waiting private
  expose batch
  use strict arg e
  batch~append(.array~of(e[2], e[3]))
::method base private
  use strict arg f
  t = f["shown"]~strip("T", "/"); if t == "" then return "/"
  return t~substr(t~lastPos("/") + 1)
::method sizeOf private
  use strict arg n
  if n["type"] == "d" then return 4096
  return n["data"]~length

/* %p %f %h %P %H %s %m %M %y %Y %d %l %u %g with a width, and the signs behind \ */
::method format private
  expose w
  use strict arg t, f
  n = f["node"]; out = ""; i = 1
  do while i <= t~length
    c = t~subChar(i)
    if c == "\" then do
      d = t~subChar(i + 1); k = pos(d, "abfnrtv\")
      if d \== "", k > 0 then do; out = out || "07080c0a0d090b5c"x~subChar(k); i = i + 2; iterate; end
      e = i + 1; do while e <= t~length, e < i + 4, pos(t~subChar(e), "01234567") > 0; e = e + 1; end
      if e > i + 1 then do; v = 0; do j = i + 1 to e - 1; v = v * 8 + t~subChar(j); end; out = out || d2c(v // 256); i = e; iterate; end
      if d == "c" then self~nm("find", "-printf with \c")
      out = out || c; i = i + 1; iterate
    end
    if c \== "%" then do; out = out || c; i = i + 1; iterate; end
    if t~subChar(i + 1) == "%" then do; out = out || "%"; i = i + 2; iterate; end
    k = t~verify("-0123456789.", , i + 1); if k = 0 then self~nm("find", "-printf" t)
    spec = t~substr(i + 1, k - i - 1); d = t~subChar(k); i = k + 1
    select case d
      when "p" then v = f["shown"]
      when "f" then v = self~base(f)
      when "h" then do; s = f["shown"]; if s~length > 1 then s = s~strip("T", "/"); q = s~lastPos("/"); v = "."; if q = 1 then v = ""; if q > 1 then v = s~left(q - 1); if f["depth"] = 0, f["shown"]~right(1) == "/", f["shown"] \== "/" then v = s; end
      when "P" then v = f["rel"]
      when "H" then v = f["root"]
      when "s" then v = self~sizeOf(n)
      when "m" then do; v = n["mode"]~strip("L", "0"); if v == "" then v = 0; end
      when "M" then v = .CmdStat~symbolic(n)
      when "y" then v = n["type"]
      when "Y" then do; v = n["type"]; if v == "l" then do; q = w~node(f["path"]); v = "N"; if q \== .nil then v = q["type"]; end; end
      when "d" then v = f["depth"]
      when "l" then do; v = ""; if n["type"] == "l" then v = n["data"]; end
      when "u" then v = n["owner"]
      when "g" then v = n["group"]
      otherwise self~nm("find", "-printf with %" || d)
    end
    parse var spec wide "." cut
    if cut \== "" then v = v~left(min(cut, v~length))
    minus = wide~left(1) == "-"; if minus then wide = wide~substr(2)
    if wide~left(1) == "0" then self~nm("find", "-printf with %" || spec || d)
    if wide \== "", v~length < wide then if minus then v = v~left(wide); else v = v~right(wide)
    out = out || v
  end
  return out

/* -size [+-]N[bcwkMG]: the size in units, rounded up */
::method sizeTest private
  use strict arg spec, bytes
  sign = ""; if pos(spec~left(1), "+-") > 0 then do; sign = spec~left(1); spec = spec~substr(2); end
  unit = spec~right(1); if datatype(unit, "W") then unit = "b"; else spec = spec~left(spec~length - 1)
  per = word("512 1 2 1024 1048576 1073741824", wordpos(unit, "b c w k M G"))
  return self~compareN(sign || spec, (bytes + per - 1) % per)
/* +N more than, -N less than, N equal */
::method compareN private
  use strict arg spec, v
  if spec~left(1) == "+" then return v > spec~substr(2)
  if spec~left(1) == "-" then return v < spec~substr(2)
  return v = spec

/* ------------------------------------------------------------------ xargs */
::class CmdXargs subclass TextTool public
::constant module_version "0.1-dev74"
::constant module_lastChanged "2027-01-01"
::constant does "batch_runner"
::method run
  use strict arg exec, argv, io
  w = exec~world; nl = "0a"x; i = 2; nul = .false; delim = ""; per = 0; lines = 0; repl = ""; idle = .false; trace = .false; file = ""
  mac = w~distro == "macos"; if mac then idle = .true                   /* without input, GNU runs the command once; macOS does not */
  do while i <= argv~items, argv[i]~left(1) == "-"
    a = argv[i]; i = i + 1; if a == "--" then leave
    if a~left(2) == "--" then do
      parse var a n "=" v; k = wordpos(n, "--null --delimiter --max-args --max-lines --replace --no-run-if-empty --verbose --arg-file --max-procs --exit --max-chars")
      if k = 0 then self~nm("xargs", a)
      o = "0dnLIrtaPxs"~subChar(k); if wordpos(n, "--max-lines --replace") > 0, a~pos("=") = 0 then v = word("1 {}", 1 + (k = 5))
      else if pos(o, "dnaPs") > 0, a~pos("=") = 0 then do; if i > argv~items then self~nm("xargs", a "without a value"); v = argv[i]; i = i + 1; end
      rest = ""
    end
    else do
      o = a~substr(2, 1); rest = a~substr(3)
      if o == "i" then do; v = "{}"; if rest \== "" then v = rest; o = "I"; rest = ""; end
      else if o == "l" then do; v = 1; if rest \== "" then v = rest; o = "L"; rest = ""; end
      else if pos(o, "dnLIaPs") > 0 then do
        if rest \== "" then v = rest; else do; if i > argv~items then do; self~err(io, "xargs: option requires an argument -- '" || o || "'"); return 1; end; v = argv[i]; i = i + 1; end
        rest = ""
      end
    end
    select
      when o == "0" then nul = .true
      when o == "d" then do
        if mac then do; self~err(io, "xargs: illegal option -- d"); return 1; end
        delim = v; if v~length > 1, v~left(1) == "\" then do; r = .CmdPrintf~escapeAt(v, 1, 1); if r[2] > v~length then delim = r[1]; end
        if delim~length \= 1 then self~nm("xargs", "-d" v)
      end
      when o == "n" then do; per = v; lines = 0; if per == "" | per~verify("0123456789") > 0 then self~nm("xargs", "-n" v); if per = 0 then do; self~err(io, "xargs: value 0 for -n option should be >= 1"); return 1; end; end
      when o == "L" then do; lines = v; per = 0; if lines == "" | lines~verify("0123456789") > 0 | lines = 0 then self~nm("xargs", "-L" v); end
      when o == "I" then repl = v
      when o == "r" then idle = .true
      when o == "t" then trace = .true
      when o == "a" then file = v
      when o == "P" | o == "x" then nop                 /* more than one at a time: here they still come one after the other */
      otherwise self~nm("xargs", a)
    end
    if rest \== "" then do; i = i - 1; argv = argv~copy; argv[i] = "-" || rest; end
  end
  cmd = .array~new; do k = i to argv~items; cmd~append(argv[k]); end
  if cmd~items = 0 then cmd~append("echo")
  if file \== "" then do
    n = w~node(file); why = w~whyNot(file, "r"); if why \== "" then do; self~err(io, "xargs: Cannot open input file '" || file || "':" why); return 1; end
    data = n["data"]
  end
  else data = self~allOf(io)
  /* the parts, and where a line ends: items of (text, the number of its line) */
  items = .array~new; line = 1
  if nul | delim \== "" then do
    if nul then delim = "00"x
    do while data \== ""; k = data~pos(delim); if k = 0 then k = data~length + 1; items~append(.array~of(data~left(k - 1), line)); line = line + 1; data = data~substr(k + 1); end
  end
  else do
    cur = ""; started = .false; j = 1; filled = .false; n = data~length; stop = " " || "09"x || nl; if repl \== "" then stop = nl
    do while j <= n
      c = data~subChar(j)
      select
        when c == "'" | c == '"' then do
          e = data~pos(c, j + 1); z = data~pos(nl, j + 1)
          if e = 0 | (z > 0 & z < e) then do
            kind = "single"; if c == '"' then kind = "double"
            self~err(io, "xargs: unmatched" kind "quote; by default quotes are special to xargs unless you use the -0 option"); return 1
          end
          cur = cur || data~substr(j + 1, e - j - 1); started = .true; j = e + 1
        end
        when c == "\" then do; cur = cur || data~subChar(j + 1); started = .true; j = j + 2; end
        when pos(c, stop) > 0 then do
          if started then do; items~append(.array~of(cur, line)); filled = .true; end
          cur = ""; started = .false; j = j + 1
          if c == nl then do; if filled, pos(data~subChar(max(1, j - 2)), " " || "09"x) = 0 then line = line + 1; filled = .false; end
        end
        when \started, c == " " | c == "09"x then j = j + 1                 /* with -I: the blanks before the words of a line */
        otherwise do; cur = cur || c; started = .true; j = j + 1; end
      end
    end
    if started then items~append(.array~of(cur, line))
  end
  groups = .array~new
  select
    when repl \== "" then do x over items; groups~append(.array~of(x[1])); end
    when lines > 0 then do
      g = .array~new; first = 0; seen = 0; last = 0
      do x over items
        if x[2] \= last then do; if seen = lines then do; groups~append(g); g = .array~new; seen = 0; end; seen = seen + 1; last = x[2]; end
        g~append(x[1])
      end
      if g~items > 0 then groups~append(g)
    end
    when per > 0 then do
      g = .array~new
      do x over items; g~append(x[1]); if g~items = per then do; groups~append(g); g = .array~new; end; end
      if g~items > 0 then groups~append(g)
    end
    otherwise do; g = .array~new; do x over items; g~append(x[1]); end; if g~items > 0 then groups~append(g); end
  end
  if groups~items = 0, \idle, repl == "" then groups~append(.array~new)
  own = io~copy; if file == "" then do; own["in"] = ""; own~remove("cursor"); end
  st = 0
  do g over groups
    run = .array~new
    if repl \== "" then do c over cmd; run~append(c~changeStr(repl, g[1])); end
    else do; run~appendAll(cmd); run~appendAll(g); end
    if trace then self~err(io, run~makeString("L", " "))
    r = shellStart(exec, run, own, "xargs")
    if r = 126 | r = 127 then return r
    if r = 255 then do; self~err(io, "xargs:" run[1] || ": exited with status 255; aborting"); return 124; end
    if r \= 0 then st = 123
  end
  return st
