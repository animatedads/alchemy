/* ShellVars.cls -- the builtins of bash around its variables, and the programs env and printenv: env printenv getopts trap pushd popd dirs
 * alias unalias hash umask builtin.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01. Compared with bash 5.2.21 and coreutils 9.4 (tests/fixtures/sh_vars.txt).
 * Which variables are exported is kept by .ShellEnv (ShellWorld.cls). env and printenv give them in the order of the alphabet; a real
 * one has the order of its table. _ and SHLVL are not kept here.
 */
::requires "ShellText.cls"
::requires "ShellFind.cls"

::class VarTool subclass TextTool public
::constant module_version "0.1-dev68"
::constant module_lastChanged "2027-01-01"
::constant does "shell_builtin"
::method table class
  return .array~of("env", .CmdEnv, "printenv", .CmdPrintenv, "getopts", .CmdGetopts, "trap", .CmdTrap, "pushd", .CmdPushd, "popd", .CmdPopd, "dirs", .CmdDirs, -
    "alias", .CmdAlias, "unalias", .CmdUnalias, "hash", .CmdHash, "umask", .CmdUmask, "builtin", .CmdBuiltin)
/* the exported variables as "NAME=value", PWD among them */
::method list
  use strict arg w
  out = .array~new; do k over .ShellPath~sortC(w~env~names); v = w~valueOf(k); if v \== .nil then if \v~isA(.Array) then out~append(k || "=" || v); end
  return out
::method says
  use strict arg exec, io, text
  who = exec~zero; if who == "" then who = exec~class~shellName(exec~world~shell)
  self~err(io, who || ":" text)

::class CmdEnv subclass VarTool public
::constant module_version "0.1-dev68"
::constant module_lastChanged "2027-01-01"
::constant does "starter"
::method run
  use strict arg exec, argv, io
  w = exec~world; old = w~env; new = old~child; i = 2; pwd = .true
  do while i <= argv~items
    a = argv[i]
    select
      when a == "-i" | a == "-" | a == "--ignore-environment" then do; new = old~class~new; pwd = .false; end
      when a == "-u" | a == "--unset" then do; i = i + 1; if i > argv~items then do; self~err(io, "env: option requires an argument -- 'u'"); return 125; end; new~remove(argv[i]); if argv[i] == "PWD" then pwd = .false; end
      when a~left(8) == "--unset=" then new~remove(a~substr(9))
      when a~left(2) == "-u" then new~remove(a~substr(3))
      when a == "--" then do; i = i + 1; leave; end
      when a~left(1) == "-" then self~nm("env", a)
      otherwise leave
    end
    i = i + 1
  end
  do while i <= argv~items, argv[i]~pos("=") > 1; parse value argv[i] with n "=" v; new[n] = v; new~mark(n); i = i + 1; end
  if \pwd then new~hidden = .true
  if i > argv~items then do
    w~env = new; l = self~list(w); w~env = old
    do x over l; self~out(io, x || "0a"x); end; return 0
  end
  run = .array~new; do k = i to argv~items; run~append(argv[k]); end
  if new~at("IFS") == .nil then new["IFS"] = old~at("IFS")
  w~env = new; st = shellStart(exec, run, io, "env"); w~env = old
  return st

::class CmdPrintenv subclass VarTool public
::constant module_version "0.1-dev68"
::constant module_lastChanged "2027-01-01"
::constant does "variable_lister"
::method run
  use strict arg exec, argv, io
  w = exec~world; st = 0; names = .array~new; stop = "0a"x
  do i = 2 to argv~items; if argv[i] == "-0" | argv[i] == "--null" then stop = "00"x; else if argv[i]~left(1) == "-" then self~nm("printenv", argv[i]); else names~append(argv[i]); end
  if names~items = 0 then do; do x over self~list(w); self~out(io, x || stop); end; return 0; end
  do n over names
    v = .nil; if w~env~names~hasItem(n) then v = w~valueOf(n); if v == .nil then do; st = 1; iterate; end
    self~out(io, v || stop)
  end
  return st

/* getopts OPTSTRING NAME [words]; where it stands inside of -abc is kept in the shell (exec~optAt) */
::class CmdGetopts subclass VarTool public
::constant module_version "0.1-dev68"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  w = exec~world; if argv~items < 3 then do; self~says(exec, io, "getopts: usage: getopts optstring name [arg ...]"); return 2; end
  spec = argv[2]; name = argv[3]; list = w~args; if argv~items > 3 then list = argv~section(4)
  quiet = spec~left(1) == ":"; if quiet then spec = spec~substr(2)
  n = w~env~at("OPTIND"); if n == .nil then n = 1; if \datatype(n, "W") then n = 1; if n < 1 then n = 1
  at = exec~optAt; if at == .nil then at = .array~of(0, 1); if at[1] \== n + 0 then at = .array~of(n + 0, 1)
  p = at[2]; w~env~remove("OPTARG")
  if p = 1 then do
    a = ""; if n <= list~items then a = list[n]
    if a~left(1) \== "-" | a == "-" | a == "--" then do; if a == "--" then n = n + 1; w~env[name] = "?"; w~env["OPTIND"] = n; exec~optAt = .nil; return 1; end
    p = 2
  end
  a = list[n]; c = a~subChar(p); p = p + 1; k = spec~pos(c); if c == ":" then k = 0
  last = p > a~length
  if k = 0 then do
    if quiet then w~env["OPTARG"] = c; else self~says(exec, io, "illegal option --" c)
    w~env[name] = "?"
  end
  else if spec~subChar(k + 1) == ":" then do
    if \last then do; w~env["OPTARG"] = a~substr(p); w~env[name] = c; end
    else if n < list~items then do; n = n + 1; w~env["OPTARG"] = list[n]; w~env[name] = c; end
    else if quiet then do; w~env["OPTARG"] = c; w~env[name] = ":"; end
    else do; self~says(exec, io, "option requires an argument --" c); w~env[name] = "?"; end
    last = .true
  end
  else w~env[name] = c
  if last then do; n = n + 1; p = 1; end
  w~env["OPTIND"] = n; exec~optAt = .array~of(n + 0, p)
  return 0

/* trap: EXIT and ERR act here; the signals of the system are kept and listed, and kill does not send them to the shell itself */
::class CmdTrap subclass VarTool public
::constant module_version "0.1-dev68"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  t = exec~traps; order = "EXIT HUP INT QUIT USR1 USR2 PIPE ALRM TERM ERR"; i = 2
  if argv~items > 1 then if argv[2] == "--" then i = 3
  if i > argv~items | argv~at(i) == "-p" then do
    if argv~items > i then self~nm("trap", "-p with a name")
    do k over order~makeArray(" "); if t~hasIndex(k) then do; n = k; if wordpos(k, "EXIT ERR") = 0 then n = "SIG" || k; self~out(io, "trap -- '" || t[k][1]~changeStr("'", "'\''") || "'" n || "0a"x); end; end
    return 0
  end
  if argv[i]~left(1) == "-", argv[i] \== "-" then self~nm("trap", argv[i])
  act = argv[i]; names = argv~section(i + 1); st = 0
  if names~items = 0 then do; names = .array~of(act); act = "-"; end
  do n over names
    k = n~upper; if k~left(3) == "SIG" then k = k~substr(4); if datatype(k, "W") then k = word("EXIT HUP INT QUIT . . . . . USR1 . USR2 PIPE ALRM TERM", k + 1)
    if wordpos(k, "DEBUG RETURN") > 0 then self~nm("trap", "on" k)
    if wordpos(k, order) = 0 then do; self~says(exec, io, "trap:" n || ": invalid signal specification"); st = 1; iterate; end
    if act == "-" then t~remove(k); else t[k] = .array~of(act, exec~world~depth)
  end
  return st

/* ------------------------------------------------------------------ the stack of folders */
::class CmdDirs subclass VarTool public
::constant module_version "0.1-dev68"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  w = exec~world; if argv~items > 1 then do; if argv[2] == "-c", argv~items = 2 then do; w~dirStack = .array~new; return 0; end; if argv[2] \== "-v" & argv[2] \== "-p" then self~nm("dirs", argv[2]); end
  if argv~items = 1 then return self~show(w, io)
  k = 0; do d over .array~of(w~cwd)~~appendAll(w~dirStack); t = self~short(w, d); if argv[2] == "-v" then t = right(k, 2) || "  " || t; self~out(io, t || "0a"x); k = k + 1; end
  return 0
::method show
  use strict arg w, io
  t = self~short(w, w~cwd); do d over w~dirStack; t = t self~short(w, d); end; self~out(io, t || "0a"x); return 0
::method short
  use strict arg w, d
  h = w~env~at("HOME"); if h == .nil then return d
  if d == h then return "~"; if d~abbrev(h || "/"), h \== "/" then return "~" || d~substr(h~length + 1)
  return d
::class CmdPushd subclass CmdDirs public
::constant module_version "0.1-dev68"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  w = exec~world; here = w~cwd; s = w~dirStack
  if argv~items > 2 then do; self~says(exec, io, "pushd: too many arguments"); return 1; end
  if argv~items = 1 then do; if s~items = 0 then do; self~says(exec, io, "pushd: no other directory"); return 1; end; to = s[1]; s[1] = here; end
  else do
    to = argv[2]; if "+-"~pos(to~left(1)) > 0, to~length > 1 then self~nm("pushd", to)
    if \w~isDir(to) then do; why = "No such file or directory"; if w~present(to) then why = "Not a directory"; self~says(exec, io, "pushd:" to || ":" why); return 1; end
    s~insert(here, .nil)
  end
  w~env["OLDPWD"] = here; w~cwd = w~abs(to); return self~show(w, io)
::class CmdPopd subclass CmdDirs public
::constant module_version "0.1-dev68"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  w = exec~world; s = w~dirStack; if argv~items > 1 then self~nm("popd", argv[2])
  if s~items = 0 then do; self~says(exec, io, "popd: directory stack empty"); return 1; end
  w~env["OLDPWD"] = w~cwd; w~cwd = s[1]; s~delete(1); return self~show(w, io)

/* ------------------------------------------------------------------ alias: a line that is typed knows them, a script does not (as in bash) */
::class CmdAlias subclass VarTool public
::constant module_version "0.1-dev68"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  t = exec~world~aliases; st = 0; ops = argv~section(2); if ops~items > 0 then if ops[1] == "-p" then ops~delete(1)
  if ops~items = 0 then do k over .ShellPath~sortC(t~allIndexes); self~out(io, self~line(k, t[k])); end
  do a over ops
    e = a~pos("="); if e > 1 then do; t[a~left(e - 1)] = a~substr(e + 1); iterate; end
    if t~hasIndex(a) then self~out(io, self~line(a, t[a])); else do; self~says(exec, io, "alias:" a || ": not found"); st = 1; end
  end
  return st
::method line; use strict arg k, v; return "alias" k || "='" || v~changeStr("'", "'\''") || "'" || "0a"x
::class CmdUnalias subclass VarTool public
::constant module_version "0.1-dev68"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  t = exec~world~aliases; st = 0
  do i = 2 to argv~items
    if argv[i] == "-a" then do; t~empty; iterate; end
    if t~hasIndex(argv[i]) then t~remove(argv[i]); else do; self~says(exec, io, "unalias:" argv[i] || ": not found"); st = 1; end
  end
  return st

::class CmdHash subclass VarTool public
::constant module_version "0.1-dev68"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  if argv~items = 2 then if argv[2] == "-r" then return 0
  self~nm("hash", "without -r")

::class CmdUmask subclass VarTool public
::constant module_version "0.1-dev68"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  w = exec~world; if argv~items = 1 then do; self~out(io, w~umask || "0a"x); return 0; end
  m = argv[2]; if argv~items > 2 | m~verify("01234567") > 0 | m~length > 4 then self~nm("umask", m)
  w~umask = m~right(4, "0"); return 0

::class CmdBuiltin subclass VarTool public
::constant module_version "0.1-dev68"
::constant module_lastChanged "2027-01-01"
::method run
  use strict arg exec, argv, io
  if argv~items = 1 then return 0
  c = exec~world~system~commands~at(argv[2]); ok = .false; if c \== .nil then ok = c~does == "shell_builtin" | wordpos(argv[2], "echo printf test [ pwd kill true false") > 0
  if \ok then do; self~says(exec, io, "builtin:" argv[2] || ": not a shell builtin"); return 1; end
  return .ShellCommands~run(exec, argv~section(2), io)
