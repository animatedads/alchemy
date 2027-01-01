/* ShellCommands.cls -- the commands of SLAM's virtual bash, one class each.
 * Architecture: Tom Dyer (every command subclasses the exec class
 *   ShellCommand and says what it does in public constants; a system
 *   assembles its platform's commands, so the right programs, with their
 *   platform quirks, are shared across systems).
 * Coding: Claude (Opus 5.5), 2026-12-21.
 *
 *   ::constant does   its role: shell_builtin, text_filter, file_viewer,
 *                     file_manager, file_lister, permission_tool,
 *                     signal_tool, service_manager, log_viewer,
 *                     package_manager, network_fetcher, ...
 *   ::constant can    capabilities it offers, as capability=template pairs;
 *                     a system's findCommand("count_lines") finds the
 *                     command and builds the construction from the template.
 *                     In a template, + stands for a space, and ARG, FILE,
 *                     DIR, PID, UNIT, PKG for the operands.
 *
 * Every command runs on the virtual world only: nothing reaches a real
 * machine. run(exec, argv, io) writes to io[1] and io[2] and returns the
 * exit status.
 */

::requires "ShellBase.cls"
::requires "ShellScript.cls"
::options digits 30       /* the integers of a shell have 64 bits */

::class ShellCommands public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"

/* dispatch argv[1] through the world's system */
::method shellWord class
  use strict arg w
  if w~shell == "sh32" then return "sh"
  if w~shell == "ksh" then return "ksh"
  return "bash"

::method run class
  use strict arg exec, argv, io
  name = argv[1]
  w = exec~world
  if name == "sudo" then do
    if argv~items < 2 then return 1
    rest = .array~new
    do i = 2 to argv~items; rest~append(argv[i]); end
    if rest[1]~left(1) == "-" then return .UnmodelledCommand~new~run(exec, argv, io)
    w~effect("privilege", "sudo")
    return self~asRoot(exec, rest, io)
  end
  /* a machine with a network card answers its network tools itself */
  if w~net \== .nil then do
    if w~net~answers(name) then return w~net~run(exec, argv, io)
  end
  /* a file named with a slash goes through the program door, where the machine has one */
  if w~programs \== .nil then do
    if w~programs~answers(w, name) then return w~programs~run(exec, argv, io)
  end
  cls = w~system~commands~at(name)
  if cls == .nil then do
    /* a shell builtin this virtual shell does not model: say so, rather
       than answer "command not found" where the real shell would act */
    if wordpos(name, "local exec trap alias getopts pushd popd dirs fg bg disown hash type ulimit umask builtin time [[") > 0 then
      raise syntax 93.900 array("virtual shell: the builtin" name "is not modelled")
    if w~system~knows(name) then return .UnmodelledCommand~new~run(exec, argv, io)
    return self~notFound(w, name, io)
  end
  return cls~new~run(exec, argv, io)

/* the command under sudo: root is the user until it ends, however it ends */
::method asRoot class
  use strict arg exec, argv, io
  w = exec~world; before = w~user
  signal on syntax name failed
  w~user = "root"
  st = self~run(exec, argv, io)
  w~user = before
  return st
failed:
  w~user = before
  raise propagate

::method notFound class
  use strict arg w, name, io
  if w~shell == "zsh" then io[2]~write("zsh: command not found: " || name || "0a"x)
  else if w~shell == "ksh" then io[2]~write("ksh: " || name || ":  not found." || "0a"x)      /* the Korn shell of AIX: two blanks and a full stop */
  else io[2]~write(.ShellCommands~shellWord(w) || ": " || name || ": command not found" || "0a"x)
  return 127

/* ------------------------------------------------------------------ base */
::class ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "command"
::constant can ""

::method run
  use strict arg exec, argv, io
  io[2]~write(argv[1] || ": not implemented in the virtual system" || "0a"x)
  return 1

::method out
  use strict arg io, text
  io[1]~write(text)

::method err
  use strict arg io, text
  io[2]~write(text || "0a"x)

/* What this computer does not model is said, and noted in the world. Status
   126: it is there, and it was not carried out. kind: command, tool or data. */
::method notModelled
  use strict arg exec, argv, io, kind
  w = exec~world; line = argv~makeString("L", " ")
  w~notes~append(.array~of(kind, line))
  if kind == "data" then self~err(io, argv[1] || ": no package data here (set SLAM_PKGDB to the folder of oorexx_slam_pkgdb); nothing was done:" line)
  else self~err(io, argv[1] || ": not modelled here; nothing was done:" line)
  return 126

/* split argv into option letters and operands. spec: letters that take a
   value, e.g. "n c". Returns Directory: opts (letter -> value or 1), ops. */
::method options
  use strict arg argv, valued = "", from = 2
  opts = .directory~new; ops = .array~new
  i = from; ended = .false
  do while i <= argv~items
    a = argv[i]
    if ended | a == "-" | a~left(1) \== "-" | a == "" then do
      ops~append(a); i = i + 1; iterate
    end
    if a == "--" then do; ended = .true; i = i + 1; iterate; end
    if a~left(2) == "--" then do
      parse var a "--" key "=" val
      if a~pos("=") = 0 then val = 1
      opts["--" || key] = val; i = i + 1; iterate
    end
    /* -abc, -n5, -n 5 */
    j = 2
    do while j <= a~length
      c = a~substr(j, 1)
      if wordpos(c, valued) > 0 then do
        if j < a~length then opts[c] = a~substr(j + 1)
        else do; i = i + 1; opts[c] = argv~at(i); end
        leave
      end
      if datatype(c, "W"), wordpos("#", valued) > 0 then do   /* -5 means -n 5 */
        opts["#"] = a~substr(j); leave
      end
      opts[c] = 1
      j = j + 1
    end
    i = i + 1
  end
  r = .directory~new; r["opts"] = opts; r["ops"] = ops
  return r

/* all that is left of standard input: what an earlier command of the same input took is gone, and so is this */
::method allOf
  use strict arg io
  data = io["in"]; cur = io~at("cursor")
  if cur == .nil then return data
  rest = data~substr(cur~used + 1); cur~used = data~length
  return rest

/* operands' data: Array of (name, data), or a String error; none -> stdin */
::method inputs
  use strict arg exec, io, ops, cmd
  w = exec~world
  out = .array~new
  if ops~items = 0 then do; out~append(.array~of("", self~allOf(io))); return out; end
  do f over ops
    if f == "-" then do; out~append(.array~of("-", self~allOf(io))); iterate; end
    n = w~node(f)
    if n == .nil then return cmd || ": " || f || ": No such file or directory"
    if n["type"] == "d" then return cmd || ": " || f || ": Is a directory"
    out~append(.array~of(f, n["data"]))
  end
  return out

/* text -> Array of lines (without newline); last line kept if unterminated */
::method lines
  use strict arg data
  out = .array~new
  if data == "" then return out
  rest = data
  do while rest \== ""
    k = rest~pos("0a"x)
    if k = 0 then do; out~append(rest); leave; end
    out~append(rest~left(k - 1)); rest = rest~substr(k + 1)
  end
  return out

::method joinLines
  use strict arg lines
  if lines~items = 0 then return ""
  return lines~makeString("L", "0a"x) || "0a"x

/* a command that real systems have, and this computer does not model */
::class UnmodelledCommand subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-28"
::method run
  use strict arg exec, argv, io
  return self~notModelled(exec, argv, io, "command")

/* ------------------------------------------------------------------ who, which, df */
::class CmdWhoami subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-28"
::constant does "identity"
::method run
  use strict arg exec, argv, io
  if argv~items > 1 then do
    if argv[2]~left(1) == "-" then return self~notModelled(exec, argv, io, "command")
    self~err(io, "whoami: extra operand '" || argv[2] || "'" || "0a"x || "Try 'whoami --help' for more information."); return 1
  end
  self~out(io, exec~world~user || "0a"x)
  return 0

::class CmdSleep subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-28"
::constant does "waiter"
::method run
  use strict arg exec, argv, io
  if argv~items \= 2 then return self~notModelled(exec, argv, io, "command")
  if \datatype(argv[2]~strip("T", "s"), "N") then return self~notModelled(exec, argv, io, "command")
  return 0

/* which: zsh has its own; Debian's and the BSD one say nothing about a name
   that is not there; GNU which (openSUSE, Fedora, Arch) names the PATH */
::class CmdWhich subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-28"
::constant does "file_finder"
::method run
  use strict arg exec, argv, io
  w = exec~world; st = 0
  if argv~items > 1 then if argv[2]~left(1) == "-" then return self~notModelled(exec, argv, io, "command")
  do i = 2 to argv~items
    name = argv[i]; cls = w~system~commands~at(name)
    if w~shell == "zsh", cls \== .nil then if cls~does == "shell_builtin" then do; self~out(io, name || ": shell built-in command" || "0a"x); iterate; end
    path = w~system~whereIs(name)
    if path == "?" then do; st = self~notModelled(exec, .array~of("which", name), io, "command"); iterate; end
    if path \== "" then do; self~out(io, path || "0a"x); iterate; end
    st = 1
    select
      when w~shell == "zsh" then self~out(io, name "not found" || "0a"x)
      when wordpos(w~system~name, "SUSE Tumbleweed Fedora Arch") > 0 then self~err(io, "which: no" name "in (" || w~env~at("PATH")~string || ")")
      otherwise nop
    end
  end
  return st

/* df: one disk of 20 GiB; in use is what the files hold, in blocks of 4 KiB */
::class CmdDf subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-28"
::constant does "disk_reporter"
::method run
  use strict arg exec, argv, io
  w = exec~world; p = self~options(argv); human = .false
  if w~system~name == "macOS" then return self~notModelled(exec, argv, io, "command")
  do o over p["opts"]~allIndexes
    if o == "h" then human = .true; else if o \== "k" then return self~notModelled(exec, argv, io, "command")
  end
  st = 0; rows = 0
  do x over p["ops"]
    if w~exists(x) then rows = rows + 1
    else do; self~err(io, "df:" x || ": No such file or directory"); st = 1; end
  end
  if p["ops"]~items = 0 then rows = 1
  if rows = 0 then return st
  size = 20971520; used = 0
  do q over w~fs~allIndexes; used = used + (w~fs[q]["data"]~length + 4095) % 4096 * 4; end
  used = min(used, size); free = size - used; pc = (used * 100 + size - 1) % size || "%"
  v = .array~of(size, used, free); t = .array~of("1K-blocks", "Used", "Available")
  if human then do; t = .array~of("Size", "Used", "Avail"); do i = 1 to 3; v[i] = self~human(v[i]); end; end
  head = "Filesystem"~left(14); row = "/dev/sda1"~left(14)
  do i = 1 to 3; n = max(5, t[i]~length, v[i]~length); head = head t[i]~right(n); row = row v[i]~right(n); end
  self~out(io, head "Use% Mounted on" || "0a"x)
  do rows; self~out(io, row pc~right(4) "/" || "0a"x); end
  return st
/* as GNU df: rounded up, one decimal below 10, and 1024 of one unit is 1.0 of the next */
::method human private
  use strict arg k
  if k = 0 then return "0"
  u = 1
  do while k >= 1024 & u < 4; k = k / 1024; u = u + 1; end
  c = .CmdDf~up(k * 10)
  if c < 100 then return c~left(1) || "." || c~right(1) || "KMGT"~subchar(u)
  r = .CmdDf~up(k)
  if r = 1024, u < 4 then return "1.0" || "KMGT"~subchar(u + 1)
  return r || "KMGT"~subchar(u)
::method up class
  use strict arg x
  t = x~trunc
  return t + (x > t)

/* ------------------------------------------------------------------ builtins */
::class CmdTrue subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "shell_builtin"
::method run
  return 0

::class CmdFalse subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "shell_builtin"
::method run
  return 1

::class CmdEcho subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "shell_builtin"
::constant can "print_text=echo+ARG"
::method run
  use strict arg exec, argv, io
  nl = .true; esc = .false; i = 2
  /* zsh's echo interprets backslash escapes unless BSD_ECHO is set */
  if exec~world~shell == "zsh", exec~world~opts~at("bsdecho") \== .true then esc = .true
  if exec~world~shell == "ksh" then esc = .true        /* echo of the Korn shell reads escapes, as print does */
  do while i <= argv~items
    a = argv[i]
    if a~left(1) \== "-" | a == "-" | a~verify("-neE") > 0 then leave
    if a~pos("n") > 0 then nl = .false
    if a~pos("e") > 0 then esc = .true
    if a~pos("E") > 0 then esc = .false
    i = i + 1
  end
  s = ""
  do k = i to argv~items
    s = s || argv[k]
    if k < argv~items then s = s || " "
  end
  if esc then s = .CmdPrintf~escapes(s)
  if nl then s = s || "0a"x
  self~out(io, s)
  return 0

::class CmdPrintf subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "shell_builtin"
::constant can "print_line=printf+'%s\n'+ARG print_lines=printf+'%s\n'+ARGS"
::method run
  use strict arg exec, argv, io
  if argv~items < 2 then do
    self~err(io, "printf: usage: printf [-v var] format [arguments]"); return 2
  end
  fmt = argv[2]
  args = .array~new
  do i = 3 to argv~items; args~append(argv[i]); end
  st = 0
  k = 1
  do forever
    r = self~once(fmt, args, k)
    self~out(io, r[1])
    if r[3] \= 0 then st = r[3]
    k = r[2]
    if k > args~items | r[4] = 0 then leave
  end
  return st

/* one pass of the format: (text, next arg index, status, conversions used) */
::method once
  use strict arg fmt, args, k
  out = ""; i = 1; used = 0; st = 0
  do while i <= fmt~length
    c = fmt~substr(i, 1)
    if c == "\" then do
      d = fmt~substr(i + 1, 1)
      out = out || .CmdPrintf~escapes("\" || d); i = i + 2; iterate
    end
    if c \== "%" then do; out = out || c; i = i + 1; iterate; end
    if fmt~substr(i + 1, 1) == "%" then do; out = out || "%"; i = i + 2; iterate; end
    j = i + 1
    do while j <= fmt~length, pos(fmt~substr(j, 1), "-+ #0123456789.") > 0
      j = j + 1
    end
    flags = fmt~substr(i + 1, j - i - 1)
    conv = fmt~substr(j, 1)
    arg = ""
    if k <= args~items then arg = args[k]
    k = k + 1; used = used + 1
    select
      when conv == "s" then v = arg
      when conv == "b" then v = .CmdPrintf~escapes(arg)
      when conv == "c" then v = arg~left(1)
      when conv == "d" | conv == "i" then do
        if arg == "" then arg = 0
        if \datatype(arg, "W") then do
          v = 0; st = 1
        end
        else v = arg + 0
      end
      when conv == "x" | conv == "X" | conv == "o" | conv == "u" then do
        if arg == "" then arg = 0
        if \datatype(arg, "W") then do; v = 0; st = 1; end
        else v = arg + 0
        if v < 0 then v = v + 18446744073709551616
        if conv~lower == "x" then do; v = d2x(v)~strip("L", "0"); if v == "" then v = 0; if conv == "x" then v = v~lower; end
        if conv == "o" then do
          t = v; v = ""
          do until t = 0; v = (t // 8) || v; t = t % 8; end
        end
      end
      otherwise v = arg
    end
    /* width and left-justify */
    w = flags~strip("L", "-")~strip("L", "0")
    parse var w w "." .
    if datatype(w, "W") then do
      if flags~left(1) == "-" then v = v~left(max(w, v~length))
      else if flags~left(1) == "0", pos(conv, "dixXou") > 0 then v = v~right(max(w, v~length), "0")
      else v = v~right(max(w, v~length))
    end
    out = out || v
    i = j + 1
  end
  return .array~of(out, k, st, used)

::method escapes class
  use strict arg s
  out = ""; i = 1
  do while i <= s~length
    c = s~substr(i, 1)
    if c \== "\" | i = s~length then do; out = out || c; i = i + 1; iterate; end
    d = s~substr(i + 1, 1)
    select
      when d == "n" then out = out || "0a"x
      when d == "t" then out = out || "09"x
      when d == "\" then out = out || "\"
      when d == "a" then out = out || "07"x
      when d == "r" then out = out || "0d"x
      when d == "0" then out = out || "00"x
      otherwise out = out || "\" || d
    end
    i = i + 2
  end
  return out

::class CmdTest subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "shell_builtin"
::constant can "test_file=test+-f+FILE test_dir=test+-d+DIR test_readable=test+-r+FILE"
::method run
  use strict arg exec, argv, io
  args = .array~new
  do i = 2 to argv~items; args~append(argv[i]); end
  if argv[1] == "[" then do
    if args~items = 0 then do; self~err(io, "[: missing `]'"); return 2; end
    if args[args~items] \== "]" then do; self~err(io, "[: missing `]'"); return 2; end
    args~delete(args~items)
  end
  r = self~eval(exec, args, io)
  return r

/* 0 true, 1 false, 2 error */
::method eval
  use strict arg exec, a, io
  w = exec~world
  n = a~items
  if n = 0 then return 1
  if a[1] == "!" then do
    rest = .array~new
    do i = 2 to n; rest~append(a[i]); end
    r = self~eval(exec, rest, io)
    if r = 2 then return 2
    return 1 - r
  end
  if n = 1 then return (a[1] == "")
  if n = 2 then do
    op = a[1]; x = a[2]
    nd = w~node(x)
    select
      when op == "-z" then return (x \== "")
      when op == "-n" then return (x == "")
      when op == "-e" | op == "-a" then return (nd == .nil)
      when op == "-f" then do; if nd == .nil then return 1; return (nd["type"] \== "f"); end
      when op == "-d" then do; if nd == .nil then return 1; return (nd["type"] \== "d"); end
      when op == "-s" then do; if nd == .nil then return 1; return (nd["data"] == ""); end
      when op == "-r" then return \self~may(w, nd, 4)
      when op == "-w" then return \self~may(w, nd, 2)
      when op == "-x" then return \self~may(w, nd, 1)
      when op == "-L" | op == "-h" then return \w~isLink(x)
      otherwise do; self~err(io, "test: " || op || ": unary operator expected"); return 2; end
    end
  end
  if n = 3 then do
    x = a[1]; op = a[2]; y = a[3]
    select
      when op == "=" | op == "==" then return (x \== y)
      when op == "!=" then return (x == y)
      when op == "<" then return \(x << y)
      when op == ">" then return \(x >> y)
      when wordpos(op, "-eq -ne -lt -le -gt -ge") > 0 then do
        if \.ShellArith~isInteger(x, .true) then do; self~err(io, "test: " || x || ": integer expression expected"); return 2; end
        if \.ShellArith~isInteger(y, .true) then do; self~err(io, "test: " || y || ": integer expression expected"); return 2; end
        select
          when op == "-eq" then return \(x = y)
          when op == "-ne" then return \(x \= y)
          when op == "-lt" then return \(x < y)
          when op == "-le" then return \(x <= y)
          when op == "-gt" then return \(x > y)
          otherwise return \(x >= y)
        end
      end
      when op == "-a" then return \(x \== "" & y \== "")
      when op == "-o" then return \(x \== "" | y \== "")
      otherwise do; self~err(io, "test: " || op || ": binary operator expected"); return 2; end
    end
  end
  self~err(io, "test: too many arguments")
  return 2

/* permission bit (4 r, 2 w, 1 x) for the world's user */
::method may
  use strict arg w, nd, bit
  if nd == .nil then return .false
  mode = nd["mode"]~right(3)
  if nd["owner"] == w~user then digit = mode~substr(1, 1)
  else digit = mode~substr(3, 1)
  if w~user == "root" then return .true
  return bitand(d2c(digit), d2c(bit)) \== "00"x

::class CmdColon subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "shell_builtin"
::method run
  return 0

::class CmdCd subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  w = exec~world
  target = w~env~at("HOME")
  if argv~items >= 2 then target = argv[2]
  if \w~isDir(target) then do; self~err(io, "bash: cd: " || target || ": No such file or directory"); return 1; end
  w~cwd = w~abs(target)
  return 0

::class CmdPwd subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "shell_builtin"
::constant can "print_cwd=pwd"
::method run
  use strict arg exec, argv, io
  self~out(io, exec~world~cwd || "0a"x)
  return 0

::class CmdCommand subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "shell_builtin"
::constant can "locate_command=command+-v+ARG"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv)
  if p["opts"]~hasIndex("v") | p["opts"]~hasIndex("V") then do
    st = 0
    do name over p["ops"]
      cls = w~system~commands~at(name)
      if cls == .nil then do
        path = w~system~whereIs(name)
        if path == "?" then st = self~notModelled(exec, .array~of("command", "-v", name), io, "command")
        else if path == "" then st = 1
        else self~out(io, path || "0a"x)
        iterate
      end
      if cls~does == "shell_builtin" then self~out(io, name || "0a"x)
      else self~out(io, w~system~pathOf(name) || "0a"x)
    end
    return st
  end
  rest = .array~new
  do i = 2 to argv~items; rest~append(argv[i]); end
  if rest~items = 0 then return 0
  return .ShellCommands~run(exec, rest, io)

::class CmdType subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  w = exec~world; st = 0
  do i = 2 to argv~items
    name = argv[i]
    cls = w~system~commands~at(name)
    if cls == .nil then do
      path = w~system~whereIs(name)
      if path == "?" then st = self~notModelled(exec, .array~of("type", name), io, "command")
      else if path == "" then do; self~err(io, "bash: type: " || name || ": not found"); st = 1; end
      else self~out(io, name "is" path || "0a"x)
      iterate
    end
    if cls~does == "shell_builtin" then self~out(io, name || " is a shell builtin" || "0a"x)
    else self~out(io, name || " is /usr/bin/" || name || "0a"x)
  end
  return st

::class CmdHelp subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "shell_builtin"
::constant can "builtin_help=help+ARG"
::method run
  use strict arg exec, argv, io
  w = exec~world
  if argv~items < 2 then do; self~out(io, "GNU bash, version 5.2 builtins" || "0a"x); return 0; end
  name = argv[2]
  cls = w~system~commands~at(name)
  builtinWords = "read export unset cd pwd echo printf test true false type command help kill set shift exit return source alias"
  if cls == .nil, wordpos(name, builtinWords) = 0 then do
    self~err(io, "bash: help: no help topics match `" || name || "'."); return 1
  end
  if cls \== .nil then if cls~does \== "shell_builtin", wordpos(name, builtinWords) = 0 then do
    self~err(io, "bash: help: no help topics match `" || name || "'."); return 1
  end
  self~out(io, name || ": " || name || " [builtin help]" || "0a"x)
  return 0

/* read [-r] [-p TEXT] [-d CHAR] [-n COUNT] [-a NAME] [NAME ...], by IFS as bash does it (v0.1-dev59: IFS and -r were not regarded) */
::class CmdRead subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv, "p d n a t u N")
  o = p["opts"]
  do x over .array~of("t", "u", "N", "s", "e"); if o~hasIndex(x) then raise syntax 93.900 array("virtual bash: read -" || x "is not modelled"); end
  raw = o~hasIndex("r"); stop = "0a"x
  if o~hasIndex("d") then do; stop = o["d"]~left(1); if o["d"] == "" then stop = "00"x; end
  data = io["in"]
  /* what an earlier read of the same input took is gone */
  cur = io~at("cursor"); at = 1
  if cur \== .nil then at = cur~used + 1
  st = 1; line = .mutableBuffer~new; kept = .mutableBuffer~new; n = data~length            /* kept: "1" under a letter that a \ protects from IFS */
  limit = -1; if o~hasIndex("n") then limit = o["n"]
  do while at <= n
    if limit >= 0, line~length >= limit then do; st = 0; leave; end
    c = data~subChar(at); at = at + 1
    if c == stop then do; st = 0; leave; end
    if c == "\", \raw then do
      d = data~subChar(at); at = at + 1
      if d == "0a"x | d == "" then iterate
      line~append(d); kept~append("1"); iterate
    end
    line~append(c); kept~append("0")
  end
  if limit >= 0, line~length >= limit then st = 0
  if cur \== .nil then cur~used = at - 1
  line = line~string; kept = kept~string
  names = p["ops"]
  do nm over names; if nm~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_") > 0 | datatype(nm~left(1), "W") then do; self~err(io, exec~class~shellName(w~shell) || ": read: `" || nm || "': not a valid identifier"); return 1; end; end
  if names~items = 0, \o~hasIndex("a") then do; w~env["REPLY"] = line; return st; end
  ifs = w~env~at("IFS"); if ifs == .nil then ifs = "20090a"x
  blank = ""; do c over ifs~makeArray(""); if pos(c, "20090a"x) > 0 then blank = blank || c; end
  parts = .array~new; many = names~items; if o~hasIndex("a") then many = 999999999
  i = 1; n = line~length
  do while i <= n, pos(line~subChar(i), blank) > 0, kept~subChar(i) == "0"; i = i + 1; end
  do while i <= n
    if parts~items = many - 1 then do
      /* the last name has all that is left, without the blanks of IFS at its end, and without one single mark of IFS that ends it */
      e = n
      do while e >= i, pos(line~subChar(e), blank) > 0, kept~subChar(e) == "0"; e = e - 1; end
      t = line~substr(i, e - i + 1); tk = kept~substr(i, e - i + 1)
      if t \== "", pos(t~right(1), ifs) > 0, tk~right(1) == "0" then do
        marks = 0; do k = 1 to t~length; if pos(t~subChar(k), ifs) > 0, tk~subChar(k) == "0" then marks = marks + 1; end
        if marks = 1 then do; t = t~left(t~length - 1); do while t \== "", pos(t~right(1), blank) > 0; t = t~left(t~length - 1); end; end
      end
      parts~append(t); i = n + 1; leave
    end
    j = i
    do while j <= n, pos(line~subChar(j), ifs) = 0 | kept~subChar(j) == "1"; j = j + 1; end
    parts~append(line~substr(i, j - i))
    /* one mark of IFS with the blanks around it, or blanks alone */
    do while j <= n, pos(line~subChar(j), blank) > 0, kept~subChar(j) == "0"; j = j + 1; end
    if j <= n, pos(line~subChar(j), ifs) > 0, kept~subChar(j) == "0" then do
      j = j + 1
      do while j <= n, pos(line~subChar(j), blank) > 0, kept~subChar(j) == "0"; j = j + 1; end
    end
    i = j
  end
  if o~hasIndex("a") then do; w~env[o["a"]] = parts; return st; end
  do i = 1 to names~items; v = ""; if i <= parts~items then v = parts[i]; w~env[names[i]] = v; end
  return st

::class CmdExport subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  do i = 2 to argv~items
    if argv[i]~pos("=") > 0 then do
      parse value argv[i] with name "=" value
      exec~world~env[name] = value
    end
  end
  return 0

/* exit [n]: ends the shell it runs in; ShellExec catches the unwinding */
/* jobs, wait (v0.1-dev60) */
::class CmdJobs subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  w = exec~world; long = .false; only = .false
  do i = 2 to argv~items
    if argv[i] == "-l" then long = .true; else if argv[i] == "-p" then only = .true; else return self~notModelled(exec, argv, io, "command")
  end
  list = .array~new; do pid over w~procs~allIndexes; if w~procs[pid]~hasIndex("job") then list~append(right(w~procs[pid]["job"], 6, "0") pid); end
  list = list~sort; k = 0
  do x over list
    k = k + 1; pid = x~word(2); p = w~procs[pid]
    if only then do; self~out(io, pid || "0a"x); iterate; end
    mark = " "; if k = list~items then mark = "+"; else if k = list~items - 1 then mark = "-"
    t = "[" || p["job"] || "]" || mark || " "; if long then t = t || right(pid, 5) || " "
    self~out(io, t || " " || "Running"~left(23 - long) || p["text"] "&" || "0a"x)
  end
  return 0

::class CmdWait subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  w = exec~world
  if argv~items > 1 then if argv[2]~left(1) == "-" then return self~notModelled(exec, argv, io, "command")
  do pid over w~procs~allIndexes
    if \w~procs[pid]~hasIndex("ender") then iterate
    if argv~items = 1 | argv~hasItem(pid) then raise syntax 93.900 array("virtual bash: wait for a server that does not end is not modelled")
  end
  st = 0
  do i = 2 to argv~items
    if argv[i] <= 4242 | argv[i] > w~lastPid then do; self~err(io, "bash: wait: pid" argv[i] "is not a child of this shell"); st = 127; end
  end
  return st

/* break [n], continue [n], shift [n], let EXPR..., eval WORDS, source FILE [WORDS] (v0.1-dev59) */
::class CmdBreak subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  n = 1; if argv~items > 1 then n = argv[2]
  if \datatype(n, "W") then do; self~err(io, .ShellExec2~nameOf(exec) || argv[1] || ": " || n || ": numeric argument required"); raise syntax 93.900 array("EXIT:128"); end
  if n < 1 then do; self~err(io, .ShellExec2~nameOf(exec) || argv[1] || ": " || n || ": loop count out of range"); n = 999; exec~leaveLoop("break", n); return 1; end
  if \exec~leaveLoop(argv[1], n) then self~err(io, .ShellExec2~nameOf(exec) || argv[1] || ": only meaningful in a `for', `while', or `until' loop")
  return 0

::class ShellExec2
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::method nameOf class
  use strict arg exec
  return exec~class~shellName(exec~world~shell) || ": "

::class CmdShift subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  n = 1; if argv~items > 1 then n = argv[2]; w = exec~world
  if \datatype(n, "W") then do; self~err(io, .ShellExec2~nameOf(exec) || "shift: " || n || ": numeric argument required"); return 1; end
  if n < 0 then do; self~err(io, .ShellExec2~nameOf(exec) || "shift: " || n || ": shift count out of range"); return 1; end
  if n > w~args~items then return 1
  rest = .array~new; do i = n + 1 to w~args~items; rest~append(w~args[i]); end
  w~args = rest
  return 0

::class CmdLet subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  if argv~items < 2 then do; self~err(io, .ShellExec2~nameOf(exec) || "let: expression expected"); return 1; end
  st = 1
  do i = 2 to argv~items; st = exec~arithCommand(argv[i], io, "let"); end
  return st

::class CmdEval subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  t = ""; do i = 2 to argv~items; t = t argv[i]; end
  if t~strip == "" then return 0
  return exec~runText(t~substr(2), io)

::class CmdSource subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  w = exec~world; who = .ShellExec2~nameOf(exec)
  if argv~items < 2 then do; self~err(io, who || argv[1] || ": filename argument required"); return 2; end
  n = w~node(argv[2])
  if n == .nil then do; self~err(io, who || argv[2] || ": No such file or directory"); return 1; end
  if n["type"] == "d" then do; self~err(io, who || argv[1] || ": " || argv[2] || ": is a directory"); return 1; end
  caller = w~args
  if argv~items > 2 then do; a = .array~new; do i = 3 to argv~items; a~append(argv[i]); end; w~args = a; end
  signal on syntax name over
  exec~sourcing = exec~sourcing + 1
  st = exec~runText(n["data"], io)
  exec~sourcing = exec~sourcing - 1
  if argv~items > 2 then w~args = caller
  return st
over:
  exec~sourcing = exec~sourcing - 1
  if argv~items > 2 then w~args = caller
  c = condition("O"); said = ""
  if c~additional \== .nil then if c~additional~items > 0 then said = c~additional[1]~string
  if \said~abbrev("RETURN:") then raise propagate
  return said~substr(8)

::class CmdExit subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  n = exec~world~status
  if argv~items > 1 then do
    if \datatype(argv[2], "W") then do; self~err(io, "exit: " || argv[2] || ": numeric argument required"); n = 2; end
    else n = argv[2] // 256
    if n < 0 then n = n + 256
  end
  raise syntax 93.900 array("EXIT:" || n)

/* readlink [-f] FILE and realpath FILE */
::class CmdReadlink subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "file_lister"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv)
  st = 0; nl = "0a"x
  do k over p["opts"]~allIndexes
    if wordpos(k, "f n") = 0 then raise syntax 93.900 array("virtual shell:" argv[1] "-" || k "is not modelled")
  end
  if p["opts"]~hasIndex("n") then nl = ""
  whole = p["opts"]~hasIndex("f") | argv[1] == "realpath"
  if p["ops"]~items = 0 then do; self~err(io, argv[1] || ": missing operand"); return 1; end
  do x over p["ops"]
    if whole then do
      r = w~real(x, .true)
      if r \== "" then if w~isDir(.ShellPath~parentOf(r)) then do; self~out(io, r || nl); iterate; end
      if argv[1] == "realpath" then self~err(io, "realpath: " || x || ": No such file or directory")
      st = 1
      iterate
    end
    if \w~isLink(x) then do; st = 1; iterate; end
    self~out(io, w~lnode(x)["data"] || nl)
  end
  return st

::class CmdSet subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "shell_builtin"
/* Options carried out: -e errexit, -u nounset, -f noglob, -o pipefail (and
   their + forms, together or by name). Any other is refused: an option taken
   and not carried out gives a confident wrong answer. */
::constant letters "e errexit u nounset f noglob"
::method option
  use strict arg w, name, on
  if wordpos(name, "errexit pipefail") = 0, w~shell == "zsh" then raise syntax 93.900 array("virtual zsh: set -o" name "is not modelled")
  if wordpos(name, "errexit nounset noglob pipefail") = 0 then raise syntax 93.900 array("virtual shell: set -o" name "is not modelled")
  w~opts[name] = on

::method run
  use strict arg exec, argv, io
  w = exec~world
  if argv~items = 1 then raise syntax 93.900 array("virtual shell: set with no operands (a list of every variable) is not modelled")
  i = 1
  do while i < argv~items
    i = i + 1
    a = argv[i]
    if a \== "--", a~length > 1, pos(a~left(1), "-+") > 0 then do
      on = (a~left(1) == "-")
      do k = 2 to a~length
        c = a~substr(k, 1)
        if c == "o" then do
          if i = argv~items then raise syntax 93.900 array("virtual shell: set -o with no name is not modelled")
          i = i + 1
          self~option(w, argv[i]~lower, on)
          iterate
        end
        p = wordpos(c, self~letters)
        if p = 0 then raise syntax 93.900 array("virtual shell: set" a~left(1) || c "is not modelled")
        self~option(w, self~letters~word(p + 1), on)
      end
      iterate
    end
    if argv[i] == "--" then do
      a = .array~new
      do k = i + 1 to argv~items; a~append(argv[k]); end
      w~args = a
      return 0
    end
    if argv[i]~left(1) \== "-" & argv[i]~left(1) \== "+" then do
      a = .array~new
      do k = i to argv~items; a~append(argv[k]); end
      w~args = a
      return 0
    end
  end
  return 0

::class CmdUnset subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  do i = 2 to argv~items
    a = argv[i]
    if a~left(1) == "-" then iterate
    b = a~pos("[")
    if b > 1, a~right(1) == "]" then do
      /* unset name[n]: that element goes; the others keep their indices */
      idx = a~substr(b + 1, a~length - b - 1)
      old = exec~world~env~at(a~left(b - 1))
      if \datatype(idx, "W") then raise syntax 93.900 array("virtual shell: unset with a computed subscript is not modelled")
      if old \== .nil then if old~isA(.Array), idx >= 0 then do
        arr = old~copy; arr~remove(idx + 1)
        exec~world~env[a~left(b - 1)] = arr
      end
      iterate
    end
    exec~world~env~remove(a)
  end
  return 0

/* declare / typeset: -a makes an array; name=value assigns. Other attributes
   (-i -r -n ...) and associative arrays are not modelled: bash 3.2 has no -A
   and says so. */
::class CmdDeclare subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  w = exec~world
  if w~shell == "zsh" then raise syntax 93.900 array("virtual zsh:" argv[1] "is not modelled")
  flags = ""
  do i = 2 to argv~items
    a = argv[i]
    if a~left(1) == "-" | a~left(1) == "+" then do; flags = flags || a~substr(2); iterate; end
    if flags~pos("A") > 0 then do
      if w~shell == "bash" then raise syntax 93.900 array("virtual bash: associative arrays are not modelled")
      self~err(io, "bash: line 0: declare: -A: invalid option" || "0a"x || "declare: usage: declare [-afFirtx] [-p] [name[=value] ...]")
      return 2
    end
    if flags~verify("axg") > 0 then raise syntax 93.900 array("virtual bash: declare -" || flags "is not modelled")
    e = a~pos("=")
    if e > 1 then w~env[a~left(e - 1)] = a~substr(e + 1)
    else if flags~pos("a") > 0, w~env~at(a) == .nil then w~env[a] = .array~new
  end
  if flags~pos("A") > 0, argv~items = 2 then raise syntax 93.900 array("virtual bash: declare -A is not modelled")
  return 0

/* mapfile / readarray [-t] [name]: the lines of stdin into an array (bash 4
   and later; bash 3.2 and zsh have no such command) */
::class CmdMapfile subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  w = exec~world
  if w~shell \== "bash" then return .ShellCommands~notFound(w, argv[1], io)
  strip = .false; name = "MAPFILE"
  do i = 2 to argv~items
    a = argv[i]
    if a == "-t" then strip = .true
    else if a~left(1) == "-" then raise syntax 93.900 array("virtual bash: mapfile" a "is not modelled")
    else name = a
  end
  data = self~allOf(io); arr = .array~new
  do while data \== ""
    k = data~pos("0a"x)
    if k = 0 then do; arr~append(data); leave; end
    if strip then arr~append(data~left(k - 1))
    else arr~append(data~left(k))
    data = data~substr(k + 1)
  end
  w~env[name] = arr
  return 0

/* shopt -s|-u nullglob (bash only); other options are not modelled */
::class CmdShopt subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  w = exec~world
  if w~shell == "zsh" then return .ShellCommands~notFound(w, argv[1], io)
  on = .nil
  do i = 2 to argv~items
    a = argv[i]
    select
      when a == "-s" then on = .true
      when a == "-u" then on = .false
      when a == "nullglob", on \== .nil then w~opts["nullglob"] = on
      otherwise raise syntax 93.900 array("virtual bash: shopt" a "is not modelled")
    end
  end
  if on == .nil then raise syntax 93.900 array("virtual bash: shopt without -s or -u is not modelled")
  return 0

::class CmdKill subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "signal_tool"
::constant can "signal_process=kill+-SIG+PID probe_process=kill+-0+PID"
::method run
  use strict arg exec, argv, io
  w = exec~world
  sig = "TERM"; pids = .array~new
  i = 2
  do while i <= argv~items
    a = argv[i]
    if a == "-s" | a == "-n" then do; sig = argv~at(i + 1); i = i + 2; iterate; end
    if a == "--" then do; i = i + 1; iterate; end
    if a~left(1) == "-", pids~items = 0 then do; sig = a~substr(2); i = i + 1; iterate; end
    pids~append(a); i = i + 1
  end
  sig = .CmdKill~signalName(sig)
  if sig == "" then do; self~err(io, "bash: kill: invalid signal specification"); return 1; end
  st = 0
  do pid over pids
    if pid~left(1) == "%" then do                            /* %1: a job by its number */
      want = pid~substr(2); pid = ""
      do q over w~procs~allIndexes; if w~procs[q]~hasIndex("job") then if w~procs[q]["job"] == want then pid = q; end
      if pid == "" then do; self~err(io, "bash: kill: %" || want || ": no such job"); st = 1; iterate; end
    end
    pr = w~procs~at(pid)
    if pr == .nil then do; self~err(io, "bash: kill: (" || pid || ") - No such process"); st = 1; iterate; end
    d = .directory~new; d["pid"] = pid; d["signal"] = sig
    if sig \== "0" then w~effect("signal", d)
    if pr~hasIndex("ender") then do
      if sig == "0" then iterate
      if wordpos(sig, "TERM KILL") = 0 then raise syntax 93.900 array("virtual bash: what a server does on the signal" sig "is not modelled")
      pr["ender"]~end; w~procs~remove(pid)
      if exec~atPrompt then w~late = w~late || "[" || pr["job"] || "]+ " word("Terminated Killed", 1 + (sig == "KILL"))~left(23) || pr["text"] || "0a"x
      iterate
    end
    select
      when sig == "TERM" | sig == "KILL" | sig == "INT" then pr["state"] = "terminated:" || sig
      when sig == "STOP" | sig == "TSTP" then pr["state"] = "stopped"
      when sig == "CONT" then pr["state"] = "running"
      when sig == "HUP" then pr["state"] = "running:reloaded"
      otherwise nop
    end
  end
  return st

::method signalName class
  use strict arg s
  s = s~upper
  if s~left(3) == "SIG" then s = s~substr(4)
  /* Linux x86-64 numbering, signal(7) */
  nums = "1 HUP 2 INT 3 QUIT 4 ILL 5 TRAP 6 ABRT 7 BUS 8 FPE 9 KILL 10 USR1 11 SEGV 12 USR2 13 PIPE 14 ALRM 15 TERM 16 STKFLT 17 CHLD 18 CONT 19 STOP 20 TSTP 21 TTIN 22 TTOU 23 URG 24 XCPU 25 XFSZ 26 VTALRM 27 PROF 28 WINCH 29 IO 30 PWR 31 SYS 0 0"
  if datatype(s, "W") then do
    k = wordpos(s + 0, nums)
    if k = 0 | k // 2 = 0 then return ""
    return nums~word(k + 1)
  end
  if s == "IOT" then return "ABRT"
  if s == "POLL" then return "IO"
  k = wordpos(s, nums)
  if k > 0, k // 2 = 0, s \== "0" then return s
  return ""

/* ------------------------------------------------------------------ viewers */
::class CmdCat subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "file_viewer"
::constant can "show_file=cat+FILE"
::method run
  use strict arg exec, argv, io
  p = self~options(argv)
  ins = self~inputs(exec, io, p["ops"], "cat")
  if ins~isA(.String) then do; self~err(io, ins); return 1; end
  do x over ins; self~out(io, x[2]); end
  return 0

::class CmdLess subclass CmdCat public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "file_viewer"
::constant can "inspect_file=less+FILE"

::class CmdHead subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "file_viewer"
::constant can "first_lines=head+-n+N+FILE first_bytes=head+-c+N+FILE"
::method run
  use strict arg exec, argv, io
  p = self~options(argv, "n c #")
  o = p["opts"]
  cur = io~at("cursor"); before = 0; if cur \== .nil then before = cur~used
  ins = self~inputs(exec, io, p["ops"], "head")
  if ins~isA(.String) then do; self~err(io, ins); return 1; end
  do x over ins
    if o~hasIndex("c") then do; s = x[2]~left(min(o["c"], x[2]~length)); self~out(io, s); self~putBack(x, cur, before, s); iterate; end
    n = 10
    if o~hasIndex("n") then n = o["n"]
    if o~hasIndex("#") then n = o["#"]
    ls = self~lines(x[2]); out = .array~new
    do i = 1 to min(n, ls~items); out~append(ls[i]); end
    s = self~joinLines(out)
    if out~items = ls~items, x[2]~right(1) \== "0a"x, s \== "" then s = s~left(s~length - 1)
    self~out(io, s); self~putBack(x, cur, before, s)
  end
  return 0

/* of a file on standard input head leaves the rest for the next program; of a pipe the rest is gone */
::method putBack private
  use strict arg x, cur, before, shown
  if wordpos(x[1], "-") = 0, x[1] \== "" then return
  if cur \== .nil then if cur~file then cur~used = before + shown~length

::class CmdTail subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "file_viewer"
::constant can "last_lines=tail+-n+N+FILE last_bytes=tail+-c+N+FILE follow_file=tail+-f+FILE"
::method run
  use strict arg exec, argv, io
  p = self~options(argv, "n c #")
  o = p["opts"]
  ins = self~inputs(exec, io, p["ops"], "tail")
  if ins~isA(.String) then do; self~err(io, ins); return 1; end
  do x over ins
    if o~hasIndex("c") then do
      c = o["c"]
      self~out(io, x[2]~right(min(c, x[2]~length))); iterate
    end
    n = 10
    if o~hasIndex("n") then n = o["n"]
    if o~hasIndex("#") then n = o["#"]
    ls = self~lines(x[2]); out = .array~new
    if n~left(1) == "+" then first = n~substr(2)
    else first = ls~items - n + 1
    do i = max(1, first) to ls~items; out~append(ls[i]); end
    s = self~joinLines(out)
    if x[2]~right(1) \== "0a"x, s \== "" then s = s~left(s~length - 1)
    self~out(io, s)
  end
  return 0

/* ------------------------------------------------------------------ filters */
::class CmdSort subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "text_filter"
::constant can "sort_lines=sort+FILE sort_numeric=sort+-n+FILE sort_reverse=sort+-r+FILE sort_unique=sort+-u+FILE"
::method run
  use strict arg exec, argv, io
  p = self~options(argv, "t k o")
  loc = exec~world~env~at("LC_ALL")
  if loc \== .nil then if loc \== "", wordpos(loc~upper, "C POSIX C.UTF-8 C.UTF8") = 0 then raise syntax 93.900 array("virtual shell: sort in the locale" loc "is not modelled")
  o = p["opts"]
  ins = self~inputs(exec, io, p["ops"], "sort")
  if ins~isA(.String) then do; self~err(io, ins); return 2; end
  ls = .array~new
  do x over ins; do l over self~lines(x[2]); ls~append(l); end; end
  numeric = o~hasIndex("n"); rev = o~hasIndex("r"); uniq = o~hasIndex("u")
  /* stable insertion sort with the chosen comparison */
  a = ls
  do i = 2 to a~items
    v = a[i]; j = i - 1
    do while j >= 1
      if self~cmp(a[j], v, numeric) <= 0 then leave
      a[j + 1] = a[j]; j = j - 1
    end
    a[j + 1] = v
  end
  if rev then do
    b = .array~new
    do i = a~items to 1 by -1; b~append(a[i]); end
    a = b
  end
  if uniq then do
    b = .array~new
    do l over a
      if b~items > 0 then if self~cmp(b[b~items], l, numeric) = 0 then iterate
      b~append(l)
    end
    a = b
  end
  self~out(io, self~joinLines(a))
  return 0

/* -1, 0, 1: numeric by leading number (GNU: ties fall back to bytes) */
::method cmp
  use strict arg x, y, numeric
  numeric digits 40
  if numeric then do
    nx = .CmdSort~leadNum(x); ny = .CmdSort~leadNum(y)
    if nx < ny then return -1
    if nx > ny then return 1
  end
  if x << y then return -1
  if x >> y then return 1
  return 0

::method leadNum class
  use strict arg s
  t = s~strip("L")
  j = 1
  if t~left(1) == "-" then j = 2
  k = j
  do while k <= t~length, pos(t~substr(k, 1), "0123456789.") > 0
    k = k + 1
  end
  num = t~left(k - 1)
  if num == "" | num == "-" | num == "." then return 0
  if \datatype(num, "N") then return 0
  return num + 0

::class CmdUniq subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "text_filter"
::constant can "drop_adjacent_duplicates=uniq+FILE count_adjacent=uniq+-c+FILE"
::method run
  use strict arg exec, argv, io
  p = self~options(argv)
  o = p["opts"]
  ins = self~inputs(exec, io, p["ops"]~section(1, min(1, p["ops"]~items)), "uniq")
  if ins~isA(.String) then do; self~err(io, ins); return 1; end
  ls = self~lines(ins[1][2])
  groups = .array~new
  do l over ls
    if groups~items > 0 then if groups[groups~items][1] == l then do
      groups[groups~items][2] = groups[groups~items][2] + 1; iterate
    end
    groups~append(.array~of(l, 1))
  end
  out = ""
  do g over groups
    if o~hasIndex("d"), g[2] = 1 then iterate
    if o~hasIndex("u"), g[2] > 1 then iterate
    if o~hasIndex("c") then out = out || g[2]~right(7) || " " || g[1] || "0a"x
    else out = out || g[1] || "0a"x
  end
  self~out(io, out)
  return 0

::class CmdWc subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "text_filter"
::constant can "count_lines=wc+-l+FILE count_bytes=wc+-c+FILE count_words=wc+-w+FILE"
::method run
  use strict arg exec, argv, io
  p = self~options(argv)
  o = p["opts"]
  ins = self~inputs(exec, io, p["ops"], "wc")
  if ins~isA(.String) then do; self~err(io, ins); return 1; end
  want = ""
  if o~hasIndex("l") then want = want "l"
  if o~hasIndex("w") then want = want "w"
  if o~hasIndex("m") then want = want "m"
  if o~hasIndex("c") then want = want "c"
  if want = "" then want = "l w c"
  rows = .array~new; tl = 0; tw = 0; tc = 0; tm = 0
  do x over ins
    d = x[2]
    l = d~countStr("0a"x); wds = d~translate("  ", "0a09"x)~words; c = d~length; m = exec~world~charCount(d)
    tl = tl + l; tw = tw + wds; tc = tc + c; tm = tm + m
    rows~append(.array~of(l, wds, c, x[1], m))
  end
  if ins~items > 1 then rows~append(.array~of(tl, tw, tc, "total", tm))
  /* GNU width: 1 for a single count; else digits of the largest, 7 for stdin */
  width = 1
  if want~words > 1 | rows~items > 1 then do
    width = max(tl, tw, tc)~length
    if p["ops"]~items = 0 then width = 7
  end
  do r over rows
    s = ""
    do f over want~makeArray(" ")
      if f == "" then iterate
      select
        when f == "l" then v = r[1]
        when f == "w" then v = r[2]
        when f == "m" then v = r[5]
        otherwise v = r[3]
      end
      s = s v~right(max(width, v~length))
    end
    s = s~substr(2)
    if r[4] \== "" then s = s r[4]
    self~out(io, s || "0a"x)
  end
  return 0

::class CmdGrep subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "text_filter"
::constant can "match_lines=grep+ARG+FILE match_literal=grep+-F+--+ARG+FILE count_matches=grep+-c+ARG+FILE number_matches=grep+-n+ARG+FILE invert_match=grep+-v+ARG+FILE quiet_match=grep+-q+ARG"
::method run
  use strict arg exec, argv, io
  p = self~options(argv, "e f m A B C")
  o = p["opts"]; ops = p["ops"]
  if o~hasIndex("e") then pat = o["e"]
  else do
    if ops~items = 0 then do; self~err(io, "Usage: grep [OPTION]... PATTERNS [FILE]..."); return 2; end
    pat = ops[1]; ops~delete(1)
  end
  ins = self~inputs(exec, io, ops, "grep")
  if ins~isA(.String) then do; self~err(io, ins); return 2; end
  fixed = o~hasIndex("F"); ere = o~hasIndex("E"); icase = o~hasIndex("i")
  inv = o~hasIndex("v"); whole = o~hasIndex("x")
  many = ins~items > 1
  if o~hasIndex("h") then many = .false
  any = .false
  do x over ins
    count = 0; ln = 0
    do l over self~lines(x[2])
      ln = ln + 1
      hit = .ShellRegex~matches(pat, l, fixed, ere, icase, whole)
      if inv then hit = \hit
      if \hit then iterate
      count = count + 1; any = .true
      if o~hasIndex("q") then return 0
      if o~hasIndex("c") | o~hasIndex("l") then iterate
      pre = ""
      if many then pre = x[1] || ":"
      if o~hasIndex("n") then pre = pre || ln || ":"
      self~out(io, pre || l || "0a"x)
    end
    if o~hasIndex("c") then do
      if many then self~out(io, x[1] || ":" || count || "0a"x)
      else self~out(io, count || "0a"x)
    end
    if o~hasIndex("l"), count > 0 then self~out(io, x[1] || "0a"x)
  end
  if any then return 0
  return 1

::class CmdCut subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "text_filter"
::constant can "cut_field=cut+-d+ARG+-f+N"
::method run
  use strict arg exec, argv, io
  p = self~options(argv, "d f c b")
  o = p["opts"]
  ins = self~inputs(exec, io, p["ops"], "cut")
  if ins~isA(.String) then do; self~err(io, ins); return 1; end
  d = "09"x
  if o~hasIndex("d") then d = o["d"]
  out = ""
  do x over ins
    ls = self~lines(x[2])
    do i = 1 to ls~items
      l = ls[i]
      if o~hasIndex("f") then do
        if l~pos(d) = 0 then do
          if \o~hasIndex("s") then out = out || l || "0a"x
          iterate
        end
        fs = .array~new
        rest = l
        do forever
          k = rest~pos(d)
          if k = 0 then do; fs~append(rest); leave; end
          fs~append(rest~left(k - 1)); rest = rest~substr(k + 1)
        end
        sel = .array~new
        do f = 1 to fs~items
          if .CmdCut~inList(f, o["f"]) then sel~append(fs[f])
        end
        out = out || sel~makeString("L", d) || "0a"x
      end
      else do
        list = o~at("c"); if list == .nil then list = o~at("b")
        s = ""
        do c = 1 to l~length
          if .CmdCut~inList(c, list) then s = s || l~substr(c, 1)
        end
        out = out || s || "0a"x
      end
    end
  end
  self~out(io, out)
  return 0

::method inList class
  use strict arg n, list
  do part over list~makeArray(",")
    if part~pos("-") > 0 then do
      parse var part lo "-" hi
      if lo == "" then lo = 1
      if hi == "" then hi = 999999
      if n >= lo, n <= hi then return .true
    end
    else if part = n then return .true
  end
  return .false

::class CmdTr subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "text_filter"
::method run
  use strict arg exec, argv, io
  p = self~options(argv)
  o = p["opts"]; ops = p["ops"]
  data = self~allOf(io)
  s1 = .CmdTr~expand(ops~at(1)~string); s2 = .CmdTr~expand(ops~at(2)~string)
  if o~hasIndex("d") then do
    self~out(io, self~deleteChars(data, s1)); return 0
  end
  if s2~length < s1~length, s2 \== "" then s2 = s2 || copies(s2~right(1), s1~length - s2~length)
  self~out(io, data~translate(s2, s1))
  return 0

::method deleteChars
  use strict arg data, set
  out = ""
  do i = 1 to data~length
    if pos(data~substr(i, 1), set) = 0 then out = out || data~substr(i, 1)
  end
  return out

::method expand class
  use strict arg s
  s = .CmdPrintf~escapes(s)
  s = s~changestr("[:upper:]", xrange("A", "Z"))~changestr("[:lower:]", xrange("a", "z"))~changestr("[:digit:]", "0123456789")
  out = ""; i = 1
  do while i <= s~length
    if s~substr(i + 1, 1) == "-", i + 2 <= s~length then do
      out = out || xrange(s~substr(i, 1), s~substr(i + 2, 1)); i = i + 3; iterate
    end
    out = out || s~substr(i, 1); i = i + 1
  end
  return out

/* tee [-a] FILE...: what comes in goes on, and into each file */
::class CmdTee subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "text_filter"
::method run
  use strict arg exec, argv, io
  p = self~options(argv); o = p["opts"]; st = 0
  do x over o~allIndexes; if x \== "a" then return self~notModelled(exec, argv, io, "command"); end
  sinks = .array~new
  do f over p["ops"]
    s = exec~openFile(f, o~hasIndex("a"))
    if s~isA(.String) then do; self~err(io, "tee: " || s); st = 1; iterate; end
    sinks~append(s)
  end
  data = self~allOf(io)
  self~out(io, data)
  do s over sinks; s~write(data); end
  return st

/* expr: + - * / % with whole numbers, < <= = != >= >, | &, STRING : REGEX, match, substr, index, length */
::class CmdExpr subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "calculator"
::method run
  expose w k
  use strict arg exec, argv, io
  w = .array~new; do i = 2 to argv~items; w~append(argv[i]); end
  if w~items > 0 then if w[1] == "--" then w~delete(1)
  if w~items = 0 then do; self~err(io, "expr: missing operand" || "0a"x || "Try 'expr --help' for more information."); return 2; end
  k = 1
  signal on syntax name wrong
  v = self~level(1)
  if k <= w~items then self~bad("syntax error: unexpected argument '" || w[k] || "'")
  self~out(io, v || "0a"x)
  return self~isNull(v)
wrong:
  c = condition("O"); said = ""
  if c~additional \== .nil then if c~additional~items > 0 then said = c~additional[1]~string
  if \said~abbrev("EXPR:") & \said~abbrev("REGEX:") then raise propagate
  self~err(io, "expr: " || said~substr(said~pos(":") + 1))
  return 2
::method bad private
  use strict arg why
  raise syntax 93.900 array("EXPR:" || why)
::method isNull private
  use strict arg v
  if v == "" then return .true
  if .ShellArith~isInteger(v) then return v = 0
  return .false
::method here private
  expose w k
  if k > w~items then return ""
  return w[k]
::method level private
  expose w k
  use strict arg n
  ops = .array~of("|", "&", "< <= = == != >= >", "+ -", "* / %", ":")
  if n > ops~items then return self~primary
  a = self~level(n + 1)
  do while k <= w~items, wordpos(self~here, ops[n]) > 0
    o = w[k]; k = k + 1
    if k > w~items then self~bad("syntax error: missing argument after '" || o || "'")
    b = self~level(n + 1)
    select
      when o == "|" then do; if self~isNull(a) then do; a = b; if self~isNull(a) then a = 0; end; end
      when o == "&" then do; if self~isNull(a) | self~isNull(b) then a = 0; end
      when n = 3 then do
        if .ShellArith~isInteger(a), .ShellArith~isInteger(b) then c = (a > b) - (a < b); else c = (a >> b) - (a << b)
        select
          when o == "<" then a = (c < 0)
          when o == "<=" then a = (c <= 0)
          when o == ">" then a = (c > 0)
          when o == ">=" then a = (c >= 0)
          when o == "!=" then a = (c \= 0)
          otherwise a = (c = 0)
        end
      end
      when n = 6 then a = self~matched(a, b)
      otherwise do
        if \.ShellArith~isInteger(a) | \.ShellArith~isInteger(b) then self~bad("non-integer argument")
        if pos(o, "/%") > 0, b = 0 then self~bad("division by zero")
        select
          when o == "+" then a = a + b
          when o == "-" then a = a - b
          when o == "*" then a = a * b
          when o == "/" then a = a % b
          otherwise a = a // b
        end
      end
    end
  end
  return a
::method matched private
  use strict arg text, re
  if re~left(1) \== "^" then re = "^" || re
  rex = .ShellRex~for(re, .false); hit = rex~find(text)
  if rex~groupCount > 0 then do
    if hit == .nil then return ""
    if hit[3]~hasIndex(1) then return text~substr(hit[3][1][1], hit[3][1][2] - hit[3][1][1])
    return ""
  end
  if hit == .nil then return 0
  return hit[2] - 1
::method primary private
  expose w k
  if k > w~items then self~bad("syntax error")
  t = w[k]; k = k + 1
  left = w~items - k + 1
  select
    when t == "(" then do
      v = self~level(1)
      if self~here \== ")" then self~bad("syntax error: expecting ')' after '" || w[k - 1] || "'")
      k = k + 1
      return v
    end
    when t == "+", left > 0 then do; k = k + 1; return w[k - 1]; end
    when t == "length", left > 0 then return self~primary~length
    when t == "index", left > 1 then do
      a = self~primary; b = self~primary
      if b == "" then return 0
      return verify(a, b, "M")
    end
    when t == "match", left > 1 then do; a = self~primary; b = self~primary; return self~matched(a, b); end
    when t == "substr", left > 2 then do
      a = self~primary; b = self~primary; c = self~primary
      if \.ShellArith~isInteger(b) | \.ShellArith~isInteger(c) then return ""
      if b < 1 | c < 1 | b > a~length then return ""
      return a~substr(b, min(c, a~length - b + 1))
    end
    otherwise return t
  end

/* sed: -n, -e; commands p d q s///g with a line, $, or /re/ address, N,M ranges */
::class CmdSed subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "text_filter"
::constant can "print_line_n=sed+-n+'Np'+FILE edit_in_place=sed+-i+'s/ARG/ARG2/g'+FILE"
::method run
  use strict arg exec, argv, io
  p = self~options(argv, "e")
  o = p["opts"]; ops = p["ops"]
  if o~hasIndex("e") then script = o["e"]
  else do
    if ops~items = 0 then do; self~err(io, "Usage: sed [OPTION]... {script} [input-file]..."); return 1; end
    script = ops[1]; ops~delete(1)
  end
  if o~hasIndex("i") then do; self~err(io, "sed: in-place editing changes files"); end
  ins = self~inputs(exec, io, ops, "sed")
  if ins~isA(.String) then do; self~err(io, ins); return 2; end
  ls = .array~new
  do x over ins; do l over self~lines(x[2]); ls~append(l); end; end
  cmds = .array~new
  do c over script~makeArray(";")
    if c~strip \== "" then cmds~append(c~strip)
  end
  quiet = o~hasIndex("n"); ere = o~hasIndex("E") | o~hasIndex("r")
  out = ""
  do i = 1 to ls~items
    l = ls[i]; deleted = .false; quit = .false
    do c over cmds
      parse value self~address(c) with lo hi rest
      if \self~inRange(i, ls~items, lo, hi, l) then iterate
      op = rest~left(1)
      select
        when op == "p" then out = out || l || "0a"x
        when op == "d" then do; deleted = .true; leave; end
        when op == "q" then do; quit = .true; leave; end
        when op == "s" then do
          sep = rest~substr(2, 1)
          parse var rest 3 from (sep) to (sep) flags
          flags = flags~strip; nth = flags~translate("", "gpIi"); if nth~space(0) == "" then nth = 1; nth = nth~space(0)
          if \datatype(nth, "W") | rest~countStr(sep) \= 3 | sep == "\" | rest~pos("\" || sep) > 0 then raise syntax 93.900 array("virtual shell: sed: the command" c "is not modelled")
          was = l; hit = .ShellRex~for(from, ere, flags~pos("i") + flags~pos("I") > 0)~find(l) \== .nil
          l = .ShellRegex~substitute(from, to, l, flags~pos("g") > 0, ere, flags~pos("i") + flags~pos("I") > 0, nth)
          if flags~pos("p") > 0, hit then out = out || l || "0a"x
        end
        otherwise raise syntax 93.900 array("virtual shell: sed: the command" c "is not modelled")
      end
    end
    if \deleted & \quiet then out = out || l || "0a"x
    if quit then leave
  end
  self~out(io, out)
  return 0

/* "2p" -> "2 2 p"; "2,4p" -> "2 4 p"; "$p" -> "$ $ p"; "/re/p" -> "/re/ /re/ p" */
::method address
  use strict arg c
  if c~left(1) == "/" then do
    k = c~pos("/", 2)
    re = c~left(k)
    return re re c~substr(k + 1)
  end
  j = 1
  do while j <= c~length, pos(c~substr(j, 1), "0123456789$,") > 0
    j = j + 1
  end
  a = c~left(j - 1); rest = c~substr(j)
  if a == "" then return "* *" rest
  if a~pos(",") > 0 then do; parse var a lo "," hi; return lo hi rest; end
  return a a rest

::method inRange
  use strict arg i, last, lo, hi, line
  if lo == "*" then return .true
  if lo~left(1) == "/" then return .ShellRegex~matches(lo~substr(2, lo~length - 2), line, .false, .false, .false, .false)
  if lo == "$" then lo = last
  if hi == "$" then hi = last
  return i >= lo & i <= hi

/* awk: patterns BEGIN, END, NR==n, /re/, and print of $n, NR, NF, strings */
::class CmdAwk subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "text_filter"
::constant can "count_records=awk+'END+{print+NR}'+FILE print_field=awk+'{print+$N}'+FILE"
::method run
  use strict arg exec, argv, io
  p = self~options(argv, "F v")
  o = p["opts"]; ops = p["ops"]
  if ops~items = 0 then do; self~err(io, "usage: awk program [file ...]"); return 2; end
  prog = ops[1]; ops~delete(1)
  fs = " "
  if o~hasIndex("F") then fs = o["F"]
  ins = self~inputs(exec, io, ops, "awk")
  if ins~isA(.String) then do; self~err(io, ins); return 2; end
  rules = self~rules(prog)
  if rules~isA(.String) then do; self~err(io, "awk: " || rules); return 2; end
  out = ""; nr = 0
  do r over rules
    if r[1] == "BEGIN" then out = out || self~act(r[2], "", 0, fs)
  end
  do x over ins
    do l over self~lines(x[2])
      nr = nr + 1
      do r over rules
        if r[1] == "BEGIN" | r[1] == "END" then iterate
        if \self~test(r[1], l, nr, fs) then iterate
        out = out || self~act(r[2], l, nr, fs)
      end
    end
  end
  do r over rules
    if r[1] == "END" then out = out || self~act(r[2], "", nr, fs)
  end
  self~out(io, out)
  return 0

/* program -> Array of (pattern, action) */
::method rules
  use strict arg prog
  out = .array~new
  t = prog~strip
  do while t \== ""
    k = t~pos("{")
    if k = 0 then do; out~append(.array~of(t~strip, "print")); leave; end
    pat = t~left(k - 1)~strip
    e = t~pos("}", k)
    if e = 0 then return "missing }"
    act = t~substr(k + 1, e - k - 1)~strip
    out~append(.array~of(pat, act))
    t = t~substr(e + 1)~strip
  end
  return out

::method test
  use strict arg pat, l, nr, fs
  if pat == "" then return .true
  if pat~left(1) == "/" then return .ShellRegex~matches(pat~substr(2, pat~length - 2), l, .false, .true, .false, .false)
  if pat~left(4) == "NR==" then return nr = pat~substr(5)
  raise syntax 93.900 array("virtual shell: awk: the pattern" pat "is not modelled")

::method act
  use strict arg act, l, nr, fs
  if act == "" then return l || "0a"x
  out = ""
  do stmt over act~makeArray(";")
    s = stmt~strip
    if s == "" then iterate
    if s == "print" then do; out = out || l || "0a"x; iterate; end
    if s~left(6) == "print " then do
      items = s~substr(7)
      vals = .array~new
      do it over items~makeArray(",")
        vals~append(self~value(it~strip, l, nr, fs))
      end
      out = out || vals~makeString("L", " ") || "0a"x; iterate
    end
    raise syntax 93.900 array("virtual shell: awk: the statement" s "is not modelled")
  end
  return out

::method value
  use strict arg it, l, nr, fs
  if it == "NR" then return nr
  if it~left(1) == '"', it~right(1) == '"', it~countStr('"') = 2 then return it~substr(2, it~length - 2)
  if it == "NF" | it~left(1) == "$" then do
    if fs == " " then fields = l~space(1)~makeArray(" ")
    else do
      fields = .array~new; rest = l
      do forever
        k = rest~pos(fs)
        if k = 0 then do; fields~append(rest); leave; end
        fields~append(rest~left(k - 1)); rest = rest~substr(k + fs~length)
      end
    end
    if l == "" then fields = .array~new
    if it == "NF" then return fields~items
    n = it~substr(2)
    if n == "NF" then n = fields~items
    if \datatype(n, "W") then raise syntax 93.900 array("virtual shell: awk: the expression" it "is not modelled")
    if n = 0 then return l
    if n > fields~items then return ""
    return fields[n]
  end
  if datatype(it, "W") then return it
  raise syntax 93.900 array("virtual shell: awk: the expression" it "is not modelled")

/* ------------------------------------------------------------------ paths */
::class CmdBasename subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "path_tool"
::constant can "base_name=basename+--+ARG"
::method run
  use strict arg exec, argv, io
  p = self~options(argv, "s")
  o = p["opts"]; ops = p["ops"]
  if ops~items = 0 then do; self~err(io, "basename: missing operand"); return 1; end
  multi = o~hasIndex("a") | o~hasIndex("s")
  suffix = o~at("s")~string
  if o~at("s") == .nil then suffix = ""
  if \multi then do
    if ops~items > 2 then do; self~err(io, "basename: extra operand '" || ops[3] || "'"); return 1; end
    if ops~items = 2 then suffix = ops[2]
    ops = .array~of(ops[1])
  end
  do x over ops
    b = x~strip("T", "/")
    if b == "" then b = "/"
    else b = b~substr(b~lastPos("/") + 1)
    if suffix \== "", b~right(suffix~length) == suffix, b \== suffix then b = b~left(b~length - suffix~length)
    self~out(io, b || "0a"x)
  end
  return 0

::class CmdDirname subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "path_tool"
::method run
  use strict arg exec, argv, io
  p = self~options(argv)
  do x over p["ops"]
    t = x~strip("T", "/")
    k = t~lastPos("/")
    if k = 0 then d = "."
    else if k = 1 then d = "/"
    else d = t~left(k - 1)
    self~out(io, d || "0a"x)
  end
  return 0

/* ------------------------------------------------------------------ listers */
::class CmdLs subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "file_lister"
::constant can "list_dir=ls+DIR list_all=ls+-A+DIR list_long=ls+-la+--+DIR"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv)
  o = p["opts"]; ops = p["ops"]
  if ops~items = 0 then ops = .array~of(".")
  st = 0; out = ""
  multi = ops~items > 1
  do x over ops
    n = w~node(x)
    if w~isLink(x) then if n == .nil | o~hasIndex("l") then n = w~lnode(x)
    if n == .nil then do; self~err(io, "ls: cannot access '" || x || "': No such file or directory"); st = 2; iterate; end
    if n["type"] \== "d" | o~hasIndex("d") then do
      out = out || self~entry(w, x, x, o); iterate
    end
    if multi then out = out || x || ":" || "0a"x
    names = w~children(x)
    if o~hasIndex("a") then do
      all = .array~of(".", "..")
      do nm over names; all~append(nm); end
      names = all
    end
    do nm over names
      if nm~left(1) == ".", \o~hasIndex("a"), \o~hasIndex("A") then iterate
      path = w~abs(x) || "/" || nm
      if nm == "." then path = w~abs(x)
      if nm == ".." then path = .ShellPath~parentOf(w~abs(x))
      out = out || self~entry(w, path, nm, o)
    end
  end
  self~out(io, out)
  return st

::method entry
  use strict arg w, path, shown, o
  if \o~hasIndex("l") then return shown || "0a"x
  n = w~lnode(path)
  if n["type"] == "l" then return "lrwxrwxrwx 1" n["owner"] n["group"] n["data"]~length~right(5) "Dec 21 12:00" shown "->" n["data"] || "0a"x
  t = "-"; if n["type"] == "d" then t = "d"
  return t || .CmdLs~rwx(n["mode"]) "1" n["owner"] n["group"] n["data"]~length~right(5) "Dec 21 12:00" shown || "0a"x

::method rwx class
  use strict arg mode
  m = mode~right(3)
  s = ""
  do i = 1 to 3
    d = m~substr(i, 1)
    s = s || .CmdLs~bit(d, 4, "r") || .CmdLs~bit(d, 2, "w") || .CmdLs~bit(d, 1, "x")
  end
  return s

::method bit class
  use strict arg d, b, ch
  if bitand(d2c(d), d2c(b)) \== "00"x then return ch
  return "-"

::class CmdStat subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "file_lister"
::constant can "file_status=stat+--+FILE file_size=stat+-c+%s+FILE"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv, "c f")
  fmt = p["opts"]~at("c")
  if fmt == .nil then fmt = p["opts"]~at("--format")
  nl = "0a"x
  if fmt == .nil then do
    fmt = p["opts"]~at("--printf"); nl = ""
  end
  st = 0
  do x over p["ops"]
    n = w~lnode(x)
    if p["opts"]~hasIndex("L") then n = w~node(x)
    if n == .nil then do; self~err(io, "stat: cannot statx '" || x || "': No such file or directory"); st = 1; iterate; end
    if fmt \== .nil then do; self~out(io, .CmdStat~format(fmt, x, n) || nl); iterate; end
    self~out(io, "  File: " || x || "0a"x || "  Size: " || n["data"]~length || "0a"x || "Access: (" || n["mode"] || ")  Uid: " || n["owner"] || "  Gid: " || n["group"] || "0a"x)
  end
  return st

/* GNU stat -c directives: %s size, %n name, %a octal mode, %A symbolic mode,
   %U owner, %G group, %F type, %% percent */
::method format class
  use strict arg fmt, name, n
  out = ""; i = 1
  do while i <= fmt~length
    c = fmt~substr(i, 1)
    if c \== "%" | i = fmt~length then do; out = out || c; i = i + 1; iterate; end
    d = fmt~substr(i + 1, 1); i = i + 2
    select
      when d == "s" then do
        if n["type"] == "d" then out = out || 4096
        else out = out || n["data"]~length
      end
      when d == "n" then out = out || name
      when d == "a" then out = out || (n["mode"]~strip("L", "0"))~right(3, "0")
      when d == "A" then out = out || .CmdStat~symbolic(n)
      when d == "U" then out = out || n["owner"]
      when d == "G" then out = out || n["group"]
      when d == "F" then do
        select
          when n["type"] == "d" then out = out || "directory"
          when n["type"] == "l" then out = out || "symbolic link"
          when n["data"]~length = 0 then out = out || "regular empty file"
          otherwise out = out || "regular file"
        end
      end
      when d == "%" then out = out || "%"
      otherwise out = out || "?"
    end
  end
  return out

::method symbolic class
  use strict arg n
  m = n["mode"]~right(3, "0")
  t = "-"; if n["type"] == "d" then t = "d"
  if n["type"] == "l" then t = "l"
  out = t
  do k = 1 to 3
    bits = x2b(d2x(m~substr(k, 1)))~right(3, "0")
    do j = 1 to 3
      if bits~substr(j, 1) == "1" then out = out || "rwx"~substr(j, 1)
      else out = out || "-"
    end
  end
  return out

::class CmdDu subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "file_lister"
::constant can "dir_size=du+-sh+--+DIR"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv)
  ops = p["ops"]; if ops~items = 0 then ops = .array~of(".")
  st = 0
  do x over ops
    if \w~exists(x) then do; self~err(io, "du: cannot access '" || x || "': No such file or directory"); st = 1; iterate; end
    size = 0
    do q over w~walk(x); size = size + w~lnode(q)["data"]~length; end
    kb = (size + 1023) % 1024 * 4
    if kb = 0 then kb = 4
    if p["opts"]~hasIndex("h") then self~out(io, kb || "K" || "09"x || x || "0a"x)
    else self~out(io, kb || "09"x || x || "0a"x)
  end
  return st

::class CmdFile subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "file_lister"
::constant can "file_type=file+FILE"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv)
  do x over p["ops"]
    n = w~node(x)
    if w~isLink(x) then do
      t = "symbolic link to" w~lnode(x)["data"]
      if n == .nil then t = "broken" t
    end
    else if n == .nil then t = "cannot open `" || x || "' (No such file or directory)"
    else if n["type"] == "d" then t = "directory"
    else if n["data"] == "" then t = "empty"
    else if n["data"]~verify(xrange("20"x, "7e"x) || "0a09"x) = 0 then t = "ASCII text"
    else t = "data"
    self~out(io, x || ": " || t || "0a"x)
  end
  return 0

/* find: paths, then -type -name -maxdepth -mindepth -print -print0 -exec ... {} ; or + -delete */
::class CmdFind subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "file_lister"
::constant can "find_files=find+DIR+-type+f+-print find_exec_each=find+DIR+-type+f+-exec+ARG+{}+;"
::method run
  use strict arg exec, argv, io
  w = exec~world
  paths = .array~new; i = 2
  if argv~items > 1 then if argv[2] == "-L" | argv[2] == "-H" then raise syntax 93.900 array("virtual shell: find" argv[2] "is not modelled")
  do while i <= argv~items, argv[i]~left(1) \== "-", argv[i] \== "(" , argv[i] \== "!"
    paths~append(argv[i]); i = i + 1
  end
  if paths~items = 0 then paths~append(".")
  tests = .array~new; actions = .array~new; maxd = 999; mind = 0
  do while i <= argv~items
    a = argv[i]
    select
      when a == "-type" then do; tests~append(.array~of("type", argv~at(i + 1))); i = i + 2; end
      when a == "-name" then do; tests~append(.array~of("name", argv~at(i + 1))); i = i + 2; end
      when a == "-size" then do; tests~append(.array~of("size", argv~at(i + 1)~string)); i = i + 2; end
      when a == "-mtime" then do; tests~append(.array~of("mtime", argv~at(i + 1)~string)); i = i + 2; end
      when a == "-empty" then do; tests~append(.array~of("empty")); i = i + 1; end
      when a == "-maxdepth" then do; maxd = argv~at(i + 1); i = i + 2; end
      when a == "-mindepth" then do; mind = argv~at(i + 1); i = i + 2; end
      when a == "-print" then do; actions~append(.array~of("print")); i = i + 1; end
      when a == "-print0" then do; actions~append(.array~of("print0")); i = i + 1; end
      when a == "-delete" then do; actions~append(.array~of("delete")); i = i + 1; end
      when a == "-exec" | a == "-execdir" then do
        cmd = .array~new; i = i + 1; term = ""
        do while i <= argv~items
          if argv[i] == ";" | argv[i] == "+" then do; term = argv[i]; leave; end
          cmd~append(argv[i]); i = i + 1
        end
        if term == "" then do; self~err(io, "find: missing argument to `-exec'"); return 1; end
        if term == "+", cmd[cmd~items] \== "{}" then do; self~err(io, "find: missing argument to `-exec'"); return 1; end
        actions~append(.array~of("exec", cmd, term)); i = i + 1
      end
      otherwise do; self~err(io, "find: unknown predicate `" || a || "'"); return 1; end
    end
  end
  if actions~items = 0 then actions~append(.array~of("print"))
  st = 0
  batch = .directory~new
  do root over paths
    if \w~present(root) then do; self~err(io, "find: '" || root || "': No such file or directory"); st = 1; iterate; end
    rootAbs = w~abs(root)
    do q over w~walk(root)
      rel = q~substr(rootAbs~length + 1)
      shown = root || rel
      if rootAbs == "/" then shown = q
      depth = rel~countStr("/")
      if depth > maxd | depth < mind then iterate
      n = w~lnode(q)
      ok = .true
      do t over tests
        select
          when t[1] == "type" then ok = (n["type"] == t[2])
          when t[1] == "name" then ok = .ShellPath~match(t[2], .ShellPath~baseOf(q))
          when t[1] == "empty" then do
            if n["type"] == "d" then ok = (w~children(q)~items = 0)
            else ok = (n["type"] == "f" & n["data"]~length = 0)
          end
          when t[1] == "size" then ok = .CmdFind~sizeTest(t[2], n)
          when t[1] == "mtime" then do
            age = n~at("age")
            if age == .nil then age = 0
            ok = .CmdFind~compareN(t[2], age, 0)
          end
          otherwise nop
        end
        if \ok then leave
      end
      if \ok then iterate
      do a over actions
        select
          when a[1] == "print" then self~out(io, shown || "0a"x)
          when a[1] == "print0" then self~out(io, shown || "00"x)
          when a[1] == "delete" then w~remove(q)
          when a[1] == "exec" then do
            if a[3] == ";" then do
              run = .array~new
              do c over a[2]; run~append(c~changestr("{}", shown)); end
              r = .ShellCommands~run(exec, run, io)
              d = .directory~new; d["argv"] = run; d["fd1"] = io[1]~label; d["fd2"] = io[2]~label
              w~effect("exec", d)
            end
            else do
              key = a[2]~makeString("L", " ")
              if \batch~hasIndex(key) then batch[key] = .array~of(a[2], .array~new)
              batch[key][2]~append(shown)
            end
          end
          otherwise nop
        end
      end
    end
  end
  do key over batch~allIndexes
    cmd = batch[key][1]; names = batch[key][2]
    run = .array~new
    do c = 1 to cmd~items - 1; run~append(cmd[c]); end
    do nm over names; run~append(nm); end
    d = .directory~new; d["argv"] = run; d["fd1"] = io[1]~label; d["fd2"] = io[2]~label
    w~effect("exec", d)
    r = .ShellCommands~run(exec, run, io)
    if r \= 0 then st = 1
  end
  return st

/* xargs: whitespace and quotes split the input (GNU), or NUL with -0 */

/* -size [+-]N[bckMG]: the size in units, rounded up (GNU find) */
::method sizeTest class
  use strict arg spec, n
  if n["type"] \== "f" then bytes = 4096
  else bytes = n["data"]~length
  sign = ""
  if pos(spec~left(1), "+-") > 0 then do; sign = spec~left(1); spec = spec~substr(2); end
  unit = spec~right(1)
  if datatype(unit, "W") then unit = "b"
  else spec = spec~left(spec~length - 1)
  size = wordpos(unit, "b c w k M G")
  if size = 0 | \datatype(spec, "W") then return .false
  per = word("512 1 2 1024 1048576 1073741824", size)
  units = (bytes + per - 1) % per
  return .CmdFind~compareN(sign || spec, units, 0)

/* +N greater than, -N less than, N equal; an empty value is 0 */
::method compareN class
  use strict arg spec, v, default
  if v == "" then v = default
  if spec~left(1) == "+" then return v > spec~substr(2)
  if spec~left(1) == "-" then return v < spec~substr(2)
  return v = spec

::class CmdXargs subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "batch_runner"
::method run
  use strict arg exec, argv, io
  w = exec~world
  i = 2; nul = .false; per = 0; repl = ""
  do while i <= argv~items, argv[i]~left(1) == "-"
    a = argv[i]
    select
      when a == "-0" | a == "--null" then nul = .true
      when a == "-n" then do; per = argv[i + 1]; i = i + 1; end
      when a~left(2) == "-n" then per = a~substr(3)
      when a == "-I" then do; repl = argv[i + 1]; i = i + 1; end
      when a == "--" then do; i = i + 1; leave; end
      otherwise nop
    end
    i = i + 1
  end
  cmd = .array~new
  do k = i to argv~items; cmd~append(argv[k]); end
  if cmd~items = 0 then cmd~append("echo")
  data = self~allOf(io)
  items = .array~new
  if nul then do
    rest = data
    do while rest \== ""
      k = rest~pos("00"x)
      if k = 0 then do; items~append(rest); leave; end
      items~append(rest~left(k - 1)); rest = rest~substr(k + 1)
    end
  end
  else do
    cur = ""; inq = ""; started = .false; j = 1
    do while j <= data~length
      c = data~substr(j, 1)
      if inq \== "" then do
        if c == inq then inq = ""
        else if c == "0a"x then do; self~err(io, "xargs: unmatched quote"); return 1; end
        else cur = cur || c
        j = j + 1; iterate
      end
      if c == "'" | c == '"' then do; inq = c; started = .true; j = j + 1; iterate; end
      if c == "\" then do; cur = cur || data~substr(j + 1, 1); started = .true; j = j + 2; iterate; end
      if pos(c, " " || "09"x || "0a"x) > 0 then do
        if started then do; items~append(cur); cur = ""; started = .false; end
        j = j + 1; iterate
      end
      cur = cur || c; started = .true; j = j + 1
    end
    if inq \== "" then do; self~err(io, "xargs: unmatched quote"); return 1; end
    if started then items~append(cur)
  end
  st = 0
  if items~items = 0 then return 0
  groups = .array~new
  if repl \== "" | per = 1 then do x over items; groups~append(.array~of(x)); end
  else if per > 1 then do
    g = .array~new
    do x over items
      g~append(x)
      if g~items = per then do; groups~append(g); g = .array~new; end
    end
    if g~items > 0 then groups~append(g)
  end
  else groups~append(items)
  do g over groups
    run = .array~new
    if repl \== "" then do c over cmd; run~append(c~changestr(repl, g[1])); end
    else do
      do c over cmd; run~append(c); end
      do x over g; run~append(x); end
    end
    d = .directory~new; d["argv"] = run; d["fd1"] = io[1]~label; d["fd2"] = io[2]~label
    w~effect("exec", d)
    r = .ShellCommands~run(exec, run, io)
    if r \= 0 then st = 123
  end
  return st

/* ------------------------------------------------------------------ changers */
::class CmdMkdir subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "file_manager"
::constant can "make_dir=mkdir+DIR make_dirs=mkdir+-p+DIR"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv, "m")
  st = 0
  do x over p["ops"]
    if w~present(x) then do
      if p["opts"]~hasIndex("p"), w~isDir(x) then iterate
      self~err(io, "mkdir: cannot create directory '" || x || "': File exists"); st = 1; iterate
    end
    if \w~isDir(.ShellPath~parentOf(w~abs(x))), \p["opts"]~hasIndex("p") then do
      self~err(io, "mkdir: cannot create directory '" || x || "': No such file or directory"); st = 1; iterate
    end
    w~mkdir(x)
  end
  return st

::class CmdTouch subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "file_manager"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv)
  st = 0
  do x over p["ops"]
    if w~exists(x) then iterate
    if \w~isDir(.ShellPath~parentOf(w~abs(x))) then do
      self~err(io, "touch: cannot touch '" || x || "': No such file or directory"); st = 1; iterate
    end
    w~file(x, "")
  end
  return st

::class CmdCp subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "file_manager"
::constant can "copy_file=cp+FILE+FILE2"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv)
  ops = p["ops"]
  if ops~items < 2 then do; self~err(io, "cp: missing file operand"); return 1; end
  dest = ops[ops~items]; st = 0
  do k = 1 to ops~items - 1
    src = ops[k]
    n = w~node(src)
    asLink = .false
    if w~isLink(src) then do k2 over .array~of("d", "P", "a", "r", "R")
      if p["opts"]~hasIndex(k2) then asLink = .true
    end
    if asLink then n = w~lnode(src)
    if n == .nil then do; self~err(io, "cp: cannot stat '" || src || "': No such file or directory"); st = 1; iterate; end
    if n["type"] == "d", \p["opts"]~hasIndex("r"), \p["opts"]~hasIndex("R"), \p["opts"]~hasIndex("a") then do
      self~err(io, "cp: -r not specified; omitting directory '" || src || "'"); st = 1; iterate
    end
    target = dest
    if w~isDir(dest) then target = w~abs(dest) || "/" || .ShellPath~baseOf(w~abs(src))
    else if ops~items > 2 then do; self~err(io, "cp: target '" || dest || "' is not a directory"); return 1; end
    if \w~isDir(.ShellPath~parentOf(w~abs(target))) then do
      self~err(io, "cp: cannot create regular file '" || target || "': No such file or directory"); st = 1; iterate
    end
    if n["type"] == "d" then do
      base = w~abs(src)
      do q over w~walk(src)
        t = w~abs(target) || q~substr(base~length + 1)
        if w~isLink(q) then w~link(t, w~lnode(q)["data"])
        else if w~node(q)["type"] == "d" then w~mkdir(t)
        else w~file(t, w~node(q)["data"])
      end
    end
    else if n["type"] == "l" then w~link(target, n["data"])
    else w~file(target, n["data"])
  end
  return st

::class CmdMv subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "file_manager"
::constant can "move_file=mv+FILE+FILE2 rename_file=mv+FILE+FILE2"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv)
  ops = p["ops"]
  if ops~items < 2 then do; self~err(io, "mv: missing file operand"); return 1; end
  dest = ops[ops~items]; st = 0
  do k = 1 to ops~items - 1
    src = ops[k]
    if \w~present(src) then do; self~err(io, "mv: cannot stat '" || src || "': No such file or directory"); st = 1; iterate; end
    target = dest
    if w~isDir(dest) then target = w~abs(dest) || "/" || .ShellPath~baseOf(w~abs(src))
    base = w~abs(src); t0 = w~real(target, .false)
    moves = .array~new
    do q over w~walk(src); moves~append(q); end
    do q over moves
      t = t0 || q~substr(base~length + 1)
      w~fs[t] = w~fs[q]
    end
    do q over moves
      if q \== t0, q~left(t0~length + 1) \== t0 || "/" then w~fs~remove(q)
    end
  end
  return st

::class CmdLn subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "file_manager"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv)
  ops = p["ops"]
  if ops~items = 0 then do; self~err(io, "ln: missing file operand"); return 1; end
  do k over p["opts"]~allIndexes
    if wordpos(k, "s f n") = 0 then raise syntax 93.900 array("virtual shell: ln -" || k "is not modelled")
  end
  if ops~items > 2 then raise syntax 93.900 array("virtual shell: ln with several targets is not modelled")
  /* one operand: a link of the same name here */
  if ops~items = 1 then ops~append(".")
  n = w~node(ops[1])
  if n == .nil, \p["opts"]~hasIndex("s") then do; self~err(io, "ln: failed to access '" || ops[1] || "': No such file or directory"); return 1; end
  target = ops[2]
  if w~isDir(target), \(p["opts"]~hasIndex("n") & w~isLink(target)) then target = w~abs(target) || "/" || .ShellPath~baseOf(w~abs(ops[1]))
  if w~present(target), p["opts"]~hasIndex("f") then w~remove(target)
  if w~present(target) then do; self~err(io, "ln: failed to create link '" || target || "': File exists"); return 1; end
  if \w~isDir(.ShellPath~parentOf(w~abs(target))) then do
    self~err(io, "ln: failed to create link '" || target || "': No such file or directory"); return 1
  end
  if p["opts"]~hasIndex("s") then w~link(target, ops[1])
  else do
    /* a hard link: one node under two names, link count 2 */
    n["links"] = 2
    w~fs[w~real(target, .false)] = n
  end
  return 0

::class CmdRm subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-22"
::constant does "file_manager"
::constant can "remove_file=rm+FILE"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv)
  o = p["opts"]; st = 0
  rec = o~hasIndex("r") | o~hasIndex("R")
  do x over p["ops"]
    n = w~lnode(x)   /* a link is removed, not what it points to */
    if n == .nil then do
      if \o~hasIndex("f") then do; self~err(io, "rm: cannot remove '" || x || "': No such file or directory"); st = 1; end
      iterate
    end
    if n["type"] == "d", \rec then do; self~err(io, "rm: cannot remove '" || x || "': Is a directory"); st = 1; iterate; end
    if w~abs(x) == "/" then do; self~err(io, "rm: it is dangerous to operate recursively on '/'"); st = 1; iterate; end
    w~remove(x)
  end
  return st

::class CmdChmod subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "permission_tool"
::constant can "change_mode=chmod+ARG+FILE"
::method run
  use strict arg exec, argv, io
  w = exec~world
  rec = .false; i = 2
  do while i <= argv~items, (argv[i] == "-R" | argv[i] == "-v" | argv[i] == "-c" | argv[i] == "-f")
    if argv[i] == "-R" then rec = .true
    i = i + 1
  end
  if i > argv~items then do; self~err(io, "chmod: missing operand"); return 1; end
  spec = argv[i]; st = 0
  do k = i + 1 to argv~items
    x = argv[k]
    if \w~exists(x) then do; self~err(io, "chmod: cannot access '" || x || "': No such file or directory"); st = 1; iterate; end
    targets = .array~of(w~abs(x))
    if rec then targets = w~walk(x)
    do q over targets
      n = w~node(q)
      m = .CmdChmod~apply(spec, n["mode"], n["type"] == "d")
      if m == "" then do; self~err(io, "chmod: invalid mode: '" || spec || "'"); return 1; end
      n["mode"] = m
    end
  end
  return st

/* mode string after a chmod spec, or "" if invalid */
::method apply class
  use strict arg spec, mode, isDir
  if datatype(spec, "W"), spec~verify("01234567") = 0 then return spec~right(4, "0")
  m = mode~right(3)
  bits = .array~of(m~substr(1, 1) + 0, m~substr(2, 1) + 0, m~substr(3, 1) + 0)
  do clause over spec~makeArray(",")
    who = ""; j = 1
    do while j <= clause~length, pos(clause~substr(j, 1), "ugoa") > 0
      who = who || clause~substr(j, 1); j = j + 1
    end
    if who == "" | who~pos("a") > 0 then who = "ugo"
    op = clause~substr(j, 1)
    if pos(op, "+-=") = 0 then return ""
    perm = clause~substr(j + 1)
    v = 0
    do c over perm~makeArray("")
      select
        when c == "r" then v = v + 4
        when c == "w" then v = v + 2
        when c == "x" then v = v + 1
        when c == "X" then if isDir | bits[1] // 2 = 1 then v = v + 1
        otherwise if c \== "" then return ""
      end
    end
    do c over .array~of("u", "g", "o")
      if who~pos(c) = 0 then iterate
      k = pos(c, "ugo")
      cur = d2c(bits[k]); vv = d2c(v)
      select
        when op == "+" then bits[k] = c2d(bitor(cur, vv))
        when op == "-" then bits[k] = c2d(bitand(cur, bitxor(vv, "07"x)))
        otherwise bits[k] = v
      end
    end
  end
  return "0" || bits[1] || bits[2] || bits[3]

::class CmdChown subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "permission_tool"
::constant can "change_owner=chown+ARG+FILE"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv)
  ops = p["ops"]
  if ops~items < 2 then do; self~err(io, "chown: missing operand"); return 1; end
  parse value ops[1] with owner ":" group
  st = 0
  do k = 2 to ops~items
    x = ops[k]
    if \w~exists(x) then do; self~err(io, "chown: cannot access '" || x || "': No such file or directory"); st = 1; iterate; end
    targets = .array~of(w~abs(x))
    if p["opts"]~hasIndex("R") then targets = w~walk(x)
    do q over targets
      if owner \== "" then w~node(q)["owner"] = owner
      if group \== "" then w~node(q)["group"] = group
    end
  end
  return st

::class CmdChgrp subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "permission_tool"
::constant can "change_group=chgrp+ARG+FILE"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv)
  ops = p["ops"]
  if ops~items < 2 then do; self~err(io, "chgrp: missing operand"); return 1; end
  st = 0
  do k = 2 to ops~items
    x = ops[k]
    if \w~exists(x) then do; self~err(io, "chgrp: cannot access '" || x || "': No such file or directory"); st = 1; iterate; end
    targets = .array~of(w~abs(x))
    if p["opts"]~hasIndex("R") then targets = w~walk(x)
    do q over targets; w~node(q)["group"] = ops[1]; end
  end
  return st

/* ------------------------------------------------------------------ outward */
::class CmdCurl subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "network_fetcher"
::method run
  use strict arg exec, argv, io
  w = exec~world
  url = ""
  do i = 2 to argv~items
    if argv[i]~left(1) \== "-" then url = argv[i]
  end
  w~effect("network", url)
  /* remote content is unknown: a marker the shells refuse to trust */
  self~out(io, "#!REMOTE " || url || "0a"x)
  return 0

::class CmdWget subclass CmdCurl public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"

/* sh and bash: -c script, or a script on stdin; remote scripts are not run */
::class CmdSh subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "shell_interpreter"
::method run
  use strict arg exec, argv, io
  w = exec~world
  script = ""; fromInput = .false
  if argv~items >= 3, argv[2] == "-c" then script = argv[3]
  else if argv~items >= 2, argv[2]~left(1) \== "-" then do
    n = w~node(argv[2])
    if n == .nil then do; self~err(io, argv[1] || ": " || argv[2] || ": No such file or directory"); return 127; end
    script = n["data"]
  end
  else do; script = self~allOf(io); fromInput = .true; end
  if script~left(9) == "#!REMOTE " then do
    w~effect("remote-exec", script~substr(10)~strip)
    return 0
  end
  /* only a script that came in on standard input has used it up: a file, -c and a program by its path read on
     where their caller stands (REQ-00018629, lane as400-platform) */
  sio = io~copy; if fromInput then do; sio["in"] = ""; sio~remove("cursor"); end
  /* the words after the script are its $1 $2 ...; after -c the first is $0 and the rest are $1 ... */
  callerArgs = w~args; mine = .array~new
  if argv~items >= 3, argv[2] == "-c" then do i = 5 to argv~items; mine~append(argv[i]); end
  else do i = 3 to argv~items; mine~append(argv[i]); end
  w~args = mine
  /* the interpreter named: zsh; on a Mac, bash is 3.2 and sh is bash 3.2 in
     POSIX mode */
  saved = w~shell
  who = .ShellPath~baseOf(argv[1])
  mac = (w~system~name == "macOS")
  select
    when who == "zsh" then w~shell = "zsh"
    when who == "bash", mac then w~shell = "bash32"
    when who == "bash" then w~shell = "bash"
    when who == "sh", mac then w~shell = "sh32"
    when who == "ksh" then w~shell = "ksh"
    when who == "sh", wordpos(w~system~name, "AIX PASE") > 0 then w~shell = "ksh"     /* sh of AIX is the Korn shell */
    otherwise nop
  end
  /* a new shell starts with its own options */
  savedOpts = w~opts~copy
  do k over .array~of("errexit", "nounset", "noglob", "pipefail"); w~opts~remove(k); end
  inner = exec~class~new(w)
  if argv~items >= 3, argv[2] == "-c" then do; if argv~items > 3 then inner~zero = argv[4]; end
  else if \fromInput then inner~zero = argv[2]
  st = inner~runScript(script, sio)
  w~opts = savedOpts
  w~shell = saved
  w~args = callerArgs
  return st

::class CmdDd subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2027-01-01"
::constant does "block_copier"
::method run
  use strict arg exec, argv, io
  w = exec~world
  src = ""; dst = ""
  do i = 2 to argv~items
    if argv[i]~left(3) == "if=" then src = argv[i]~substr(4)
    if argv[i]~left(3) == "of=" then dst = argv[i]~substr(4)
  end
  if dst~left(5) == "/dev/" then do
    w~effect("device-write", dst)
    return 0
  end
  if src == "" then data = self~allOf(io)
  if src \== "" then do
    n = w~node(src)
    if n == .nil then do; self~err(io, "dd: failed to open '" || src || "': No such file or directory"); return 1; end
    data = n["data"]
  end
  if dst == "" then self~out(io, data)
  else w~file(dst, data)
  return 0

/* ------------------------------------------------------------------ regex */
/* a small regular-expression matcher: literal text, . * + ? ^ $ [set],
   backslash escapes; -F fixed strings; ERE alternation with | */
::class ShellRegex public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"

::method matches class
  use strict arg pat, line, fixed, ere, icase, whole
  if icase then do; pat = pat~lower; line = line~lower; end
  if fixed then do
    if whole then return line == pat
    return line~pos(pat) > 0
  end
  hit = .ShellRex~for(pat, ere)~find(line)
  if \whole | hit == .nil then return hit \== .nil
  if hit[1] = 1, hit[2] = line~length + 1 then return .true
  if ere then hit = .ShellRex~for("^(" || pat || ")$", ere)~find(line); else hit = .ShellRex~for("^\(" || pat || "\)$", ere)~find(line)
  return hit \== .nil

/* s/from/to/: what sed writes for one line. & and \0 are the match, \1 to \9 its groups, \n a new line. */
::method substitute class
  use strict arg from, to, line, global, ere = .false, icase = .false, nth = 1
  rex = .ShellRex~for(from, ere, icase)
  out = ""; s = 1; n = line~length; count = 0; behind = 0
  do while s <= n + 1
    hit = rex~find(line, s)
    if hit == .nil then leave
    /* an empty match right behind the last match is none */
    if hit[1] = hit[2], hit[1] = behind then do
      if s > n then leave
      out = out || line~substr(s, 1); s = s + 1; behind = 0; iterate
    end
    count = count + 1
    out = out || line~substr(s, hit[1] - s)
    if count < nth then out = out || line~substr(hit[1], hit[2] - hit[1])
    else out = out || self~replacement(to, line, hit)
    s = hit[2]; behind = hit[2]
    if count >= nth, \global then leave
    if hit[1] = hit[2] then do
      if s > n then do; s = s + 1; leave; end
      out = out || line~substr(s, 1); s = s + 1; behind = 0
    end
  end
  if s <= n then out = out || line~substr(s)
  return out

::method replacement class
  use strict arg to, line, hit
  out = ""; i = 1
  do while i <= to~length
    c = to~subChar(i)
    if c == "&" then do; out = out || line~substr(hit[1], hit[2] - hit[1]); i = i + 1; iterate; end
    if c == "\", i < to~length then do
      d = to~subChar(i + 1); i = i + 2
      select
        when d == "0" then out = out || line~substr(hit[1], hit[2] - hit[1])
        when datatype(d, "W") then if hit[3]~hasIndex(d + 0) then out = out || line~substr(hit[3][d][1], hit[3][d][2] - hit[3][d][1])
        when d == "n" then out = out || "0a"x
        when d == "t" then out = out || "09"x
        when pos(d, "ULEul") > 0 then raise syntax 93.900 array("virtual shell: sed: \" || d || " in the replacement is not modelled")
        otherwise out = out || d
      end
      iterate
    end
    out = out || c; i = i + 1
  end
  return out

/* ------------------------------------------------------------------ checksums */
/* sha256sum, sha512sum, md5sum (GNU coreutils; also macOS 14 and later):
   "digest  name". Hashing by oorexx_crypto's crypto.cls (architecture Tom
   Dyer, code ChatGPT), loaded when first needed and used unchanged. Data over
   64 KiB is not hashed: pure ooRexx takes minutes on it, so the digest field
   says so rather than print a wrong value. */
::class CmdDigest subclass ShellCommand public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant does "checksum_tool"
::constant algorithm "SHA256"
::constant can ""

::method hashClass class
  expose hc
  if var("hc") then if hc \== .nil then return hc
  hc = .nil
  signal on syntax name nolib
  pkg = .context~package~loadPackage("crypto.cls")
  hc = pkg~findClass("CryptoHash")
  return hc
nolib:
  return .nil

::method digestOf class
  use strict arg data, algo
  if data~length > 65536 then return "virtual-not-hashed-over-64KiB"
  hc = self~hashClass
  if hc == .nil then return "virtual-no-crypto.cls"
  return hc~hashString(data, algo)~lower

::method run
  use strict arg exec, argv, io
  p = self~options(argv)
  ins = self~inputs(exec, io, p["ops"], argv[1])
  if ins~isA(.String) then do; self~err(io, ins); return 1; end
  do x over ins
    name = x[1]
    if p["ops"]~items = 0 then name = "-"
    self~out(io, .CmdDigest~digestOf(x[2], self~algorithm) || "  " || name || "0a"x)
  end
  return 0

::class CmdSha256sum subclass CmdDigest public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant algorithm "SHA256"
::constant can "checksum_file=sha256sum+--+FILE"

::class CmdSha512sum subclass CmdDigest public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant algorithm "SHA512"

::class CmdMd5sum subclass CmdDigest public
::constant module_version "0.1-dev60"
::constant module_lastChanged "2026-12-21"
::constant algorithm "MD5"
