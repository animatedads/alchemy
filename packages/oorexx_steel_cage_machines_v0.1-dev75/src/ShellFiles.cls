/* ShellFiles.cls -- the commands that change files: cp mv rm rmdir mkdir touch ln chmod chown chgrp.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21 (the first form, in ShellCommands.cls); written again by Claude (Opus 5.6),
 * 2027-01-02, after GNU coreutils 9.4 (tests/fixtures/sh_rights.txt: what they say to an ordinary user). An option is known or refused
 * by name. Who may do what is asked of the world: w~whyNot(path, need), see ShellWorld.cls; a world that is not guarded allows all.
 * The times of files (touch -d, cp -u, ls -t) want a machine whose clock was set (ShellClock.cls); without one they are refused.
 */
::requires "ShellText.cls"
::requires "ShellClock.cls"
::options digits 20

::class FileTool subclass TextTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::constant does "file_manager"
/* an option that the real program does not have: its own words, and .nil to the caller */
::method opts
  use strict arg argv, io, flags, valued, longs, real
  do i = 2 to argv~items
    a = argv[i]; if a == "--" then leave; if a~left(1) \== "-" | a~left(2) == "--" | a == "-" then iterate
    do c over a~substr(2)~makeArray("")
      if pos(c, valued) > 0 then leave
      if pos(c, flags || real) = 0 then do; self~err(io, argv[1] || ": invalid option -- '" || c || "'"); self~help(io, argv[1]); return .nil; end
    end
  end
  return self~read(argv, flags, valued, longs)
::method help; use strict arg io, tool; self~err(io, "Try '" || tool "--help' for more information.")
::method say; use strict arg io, text; self~out(io, text || "0a"x)
/* DIR/NAME of a source inside of a folder, as the tools write it */
::method inside
  use strict arg dir, src
  b = src~strip("T", "/"); b = b~substr(b~lastPos("/") + 1); if dir~right(1) == "/" then return dir || b
  return dir || "/" || b
::method parentDir; use strict arg w, path; return .ShellPath~parentOf(w~abs(path))
/* is the target a folder to put things in? -> .true, .false, or .nil when that was said as an error */
::method folderOf
  use strict arg w, io, tool, ops, dest
  if w~isDir(dest) then return .true
  if ops~items <= 2 then return .false
  why = "No such file or directory"; if w~node(dest) \== .nil then why = "Not a directory"
  self~err(io, tool || ": target '" || dest || "':" why); return .nil
::method enough
  use strict arg io, tool, ops, word = "file"
  if ops~items = 0 then do; self~err(io, tool || ": missing" word "operand"); self~help(io, tool); return .false; end
  if ops~items = 1 then do; self~err(io, tool || ": missing destination file operand after '" || ops[1] || "'"); self~help(io, tool); return .false; end
  return .true

::class CmdCp subclass FileTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::constant can "copy_file=cp+FILE+FILE2"
::method run
  expose w io o st
  use strict arg exec, argv, io
  w = exec~world; st = 0
  o = self~opts(argv, io, "rRapdPfvnTu", "", "--update=u --recursive=r --archive=a --force=f --verbose=v --no-clobber=n --no-dereference=P --no-target-directory=T", "bHiLlsStxZ"); if o == .nil then return 1
  if o~hasIndex("u"), \w~clock~runs then self~nm("cp", "-u on a machine without a clock"); ops = o["ops"]; if \self~enough(io, "cp", ops) then return 1
  if o~hasIndex("a") then do; o["r"] = 1; o["P"] = 1; o["p"] = 1; end; if o~hasIndex("R") then o["r"] = 1; if o~hasIndex("d") then o["P"] = 1; if o~hasIndex("r") then o["P"] = 1
  if o~hasIndex("n"), w~distro \== "macos" then self~err(io, "cp: warning: behavior of -n is non-portable and may change in future; use --update=none instead")
  dest = ops[ops~items]; into = .false; if \o~hasIndex("T") then do; into = self~folderOf(w, io, "cp", ops, dest); if into == .nil then return 1; end
  do k = 1 to ops~items - 1
    target = dest; if into then target = self~inside(dest, ops[k]); self~copyOne(ops[k], target, ops[k])
  end
  return st
::method copyOne private
  expose w io o st
  use strict arg src, target, top
  n = w~node(src); if o~hasIndex("P"), w~isLink(src) then n = w~lnode(src)
  why = w~whyNot(src, ""); if why \== "", n == .nil | why == "Permission denied" then do; self~err(io, "cp: cannot stat '" || src || "':" why); st = 1; return; end
  old = w~node(target)
  if n["type"] == "d" then do
    if \o~hasIndex("r") then do; self~err(io, "cp: -r not specified; omitting directory '" || src || "'"); st = 1; return; end
    from = w~real(src, .true); to = w~real(target, .true)
    if to == from | to~abbrev(from || "/") | from == "/" then do; self~err(io, "cp: cannot copy a directory, '" || src || "', into itself, '" || target || "'"); st = 1; return; end
    if old \== .nil then if old["type"] \== "d" then do; self~err(io, "cp: cannot overwrite non-directory '" || target || "' with directory '" || src || "'"); st = 1; return; end
    if old == .nil then do
      why = w~whyNot(target, "c"); if why \== "" then do; self~err(io, "cp: cannot create directory '" || target || "':" why); st = 1; return; end
      w~mkdir(target, "0700"); if o~hasIndex("v") then self~say(io, "'" || src || "' -> '" || target || "'")
    end
    if w~whyNot(src, "r") \== "" then do; self~err(io, "cp: cannot access '" || src || "': Permission denied"); st = 1; if old == .nil then w~node(target)["mode"] = self~modeFor(n); return; end
    do name over w~children(src); self~copyOne(src~strip("T", "/") || "/" || name, target~strip("T", "/") || "/" || name, top); end
    if old == .nil then w~node(target)["mode"] = self~modeFor(n)
    self~keep(n, w~node(target)); return
  end
  if old \== .nil then do
    if old["type"] == "d" then do; self~err(io, "cp: cannot overwrite directory '" || target || "' with non-directory"); st = 1; return; end
    if old == w~node(src) then do; self~err(io, "cp: '" || src || "' and '" || target || "' are the same file"); st = 1; return; end
    if o~hasIndex("n") then return; if o~hasIndex("u") then if w~clock~of(old) >= w~clock~of(n) then return
  end
  if n["type"] == "l" then do
    why = w~whyNot(target, "c"); if why \== "" then do; self~err(io, "cp: cannot create symbolic link '" || target || "':" why); st = 1; return; end
    if w~present(target) then w~remove(target); w~link(target, n["data"])
  end
  else do
    if w~whyNot(src, "r") \== "" then do; self~err(io, "cp: cannot open '" || src || "' for reading: Permission denied"); st = 1; return; end
    why = w~whyNot(target, "w")
    if why \== "", o~hasIndex("f"), old \== .nil, w~whyNot(target, "d") == "" then do; w~remove(target); old = .nil; why = ""; end
    if why \== "" then do; self~err(io, "cp: cannot create regular file '" || target || "':" why); st = 1; return; end
    if old == .nil then m = w~file(target, n["data"], self~modeFor(n)); else do; old["data"] = n["data"]; m = old; end
    self~keep(n, m)
  end
  if o~hasIndex("v") then self~say(io, "'" || src || "' -> '" || target || "'")
/* the mode of a new file: that of the old one without the bits of umask */
::method modeFor private
  expose w
  use strict arg n
  return w~masked("0" || n["mode"]~right(3, "0"))
::method keep private          /* -p: the mode, and the owner when root copies */
  expose w o
  use strict arg n, m
  if \o~hasIndex("p") then return
  if w~clock~runs then m["mtime"] = w~clock~of(n); m["mode"] = n["mode"]; if w~user == "root" then do; m["owner"] = n["owner"]; m["group"] = n["group"]; end

::class CmdMv subclass FileTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::constant can "move_file=mv+FILE+FILE2 rename_file=mv+FILE+FILE2"
::method run
  use strict arg exec, argv, io
  w = exec~world; st = 0
  o = self~opts(argv, io, "fnvT", "", "--force=f --no-clobber=n --verbose=v --no-target-directory=T", "biStuZ"); if o == .nil then return 1
  ops = o["ops"]; if \self~enough(io, "mv", ops) then return 1
  dest = ops[ops~items]; into = .false; if \o~hasIndex("T") then do; into = self~folderOf(w, io, "mv", ops, dest); if into == .nil then return 1; end
  do k = 1 to ops~items - 1
    src = ops[k]; target = dest; if into then target = self~inside(dest, src)
    n = w~lnode(src); why = w~whyNot(src, ""); if n == .nil | why == "Permission denied" then do; self~err(io, "mv: cannot stat '" || src || "':" why); st = 1; iterate; end
    from = w~real(src, .false); to = w~real(target, .false); old = w~lnode(target)
    if old \== .nil then if old == n then do; self~err(io, "mv: '" || src || "' and '" || target || "' are the same file"); st = 1; iterate; end
    if n["type"] == "d", to~abbrev(from || "/") | to == from then do; self~err(io, "mv: cannot move '" || src || "' to a subdirectory of itself, '" || target || "'"); st = 1; iterate; end
    if old \== .nil then do
      if o~hasIndex("n") then do; self~err(io, "mv: not replacing '" || target || "'"); st = 1; iterate; end
      if n["type"] == "d", old["type"] \== "d" then do; self~err(io, "mv: cannot overwrite non-directory '" || target || "' with directory '" || src || "'"); st = 1; iterate; end
      if n["type"] \== "d", old["type"] == "d" then do; self~err(io, "mv: cannot overwrite directory '" || target || "' with non-directory"); st = 1; iterate; end
      if old["type"] == "d" then if w~children(target)~items > 0 then do; self~err(io, "mv: cannot overwrite '" || target || "': Directory not empty"); st = 1; iterate; end
      if exec~atPrompt, \o~hasIndex("f"), old["type"] == "f", w~whyNot(target, "w") \== "" then self~nm("mv", "asking at the keyboard (the target is write-protected; -f does not ask), which")
    end
    why = w~whyNot(src, "d"); if why == "" then if old == .nil then why = w~whyNot(target, "c"); else why = w~whyNot(target, "d")
    if why \== "" then do; self~err(io, "mv: cannot move '" || src || "' to '" || target || "':" why); st = 1; iterate; end
    if old \== .nil then w~remove(target)
    moves = .array~new; do q over w~walk(src); moves~append(q); end
    do q over moves; w~fs[to || q~substr(from~length + 1)] = w~fs[q]; end
    do q over moves; w~fs~remove(q); end
    if o~hasIndex("v") then self~say(io, "renamed '" || src || "' -> '" || target || "'")
  end
  return st

::class CmdRm subclass FileTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::constant can "remove_file=rm+FILE"
::method run
  expose w io o st exec
  use strict arg exec, argv, io
  w = exec~world; st = 0
  do i = 2 to argv~items; if argv[i]~abbrev("--no-preserve-root") | argv[i] == "-i" | argv[i] == "-I" | argv[i]~abbrev("--interactive") then self~nm("rm", argv[i]); end
  o = self~opts(argv, io, "rRfvd", "", "--recursive=r --force=f --verbose=v --dir=d --preserve-root=. --one-file-system=.", "iI"); if o == .nil then return 1
  if o~hasIndex("R") then o["r"] = 1
  if o["ops"]~items = 0 then do; if o~hasIndex("f") then return 0; self~err(io, "rm: missing operand"); self~help(io, "rm"); return 1; end
  do x over o["ops"]
    b = x~strip("T", "/"); b = b~substr(b~lastPos("/") + 1)
    n = w~lnode(x); why = w~whyNot(x, "")
    if n == .nil | why == "Permission denied" then do
      if why == "Permission denied" | \o~hasIndex("f") then do; self~err(io, "rm: cannot remove '" || x || "':" why); st = 1; end
      iterate
    end
    if n["type"] == "d", \o~hasIndex("r") then do
      if \o~hasIndex("d") then why = "Is a directory"; else if w~children(x)~items > 0 then why = "Directory not empty"
      if why \== "" then do; self~err(io, "rm: cannot remove '" || x || "':" why); st = 1; iterate; end
    end
    if b == "." | b == ".." then do; self~err(io, "rm: refusing to remove '.' or '..' directory: skipping '" || x || "'"); st = 1; iterate; end
    if w~abs(x) == "/" then do; self~err(io, "rm: it is dangerous to operate recursively on '/'"); self~err(io, "rm: use --no-preserve-root to override this failsafe"); st = 1; iterate; end
    self~away(x, n)
  end
  return st
/* -> .true when it is gone */
::method away private
  expose w io o st exec
  use strict arg x, n
  if n["type"] == "d" then do
    names = w~children(x)
    if names~items > 0, w~whyNot(x, "r") \== "" then do; self~err(io, "rm: cannot remove '" || x || "': Permission denied"); st = 1; return .false; end
    all = .true; do name over names; p = x~strip("T", "/") || "/" || name; if w~whyNot(p, "") \== "" then do; self~err(io, "rm: cannot remove '" || p || "': Permission denied"); st = 1; all = .false; iterate; end; if \self~away(p, w~lnode(p)) then all = .false; end
    if \all then return .false
  end
  why = w~whyNot(x, "d"); if why \== "" then do; self~err(io, "rm: cannot remove '" || x || "':" why); st = 1; return .false; end
  if exec~atPrompt, n["type"] == "f", \o~hasIndex("f"), w~whyNot(x, "w") \== "" then self~nm("rm", "asking at the keyboard ('" || x || "' is write-protected; -f does not ask), which")
  w~remove(x)
  if o~hasIndex("v") then if n["type"] == "d" then self~say(io, "removed directory '" || x || "'"); else self~say(io, "removed '" || x || "'")
  return .true

::class CmdRmdir subclass FileTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::method run
  use strict arg exec, argv, io
  w = exec~world; st = 0
  o = self~opts(argv, io, "pv", "", "--parents=p --verbose=v --ignore-fail-on-non-empty=q", ""); if o == .nil then return 1
  if o["ops"]~items = 0 then do; self~err(io, "rmdir: missing operand"); self~help(io, "rmdir"); return 1; end
  do x over o["ops"]
    p = x~strip("T", "/")
    do forever
      if o~hasIndex("v") then self~say(io, "rmdir: removing directory, '" || p || "'")
      n = w~lnode(p); why = w~whyNot(p, "")
      if why == "", n \== .nil then select
        when n["type"] \== "d" then why = "Not a directory"
        when w~whyNot(p, "d") \== "" then why = w~whyNot(p, "d")
        when w~children(p)~items > 0 then why = "Directory not empty"
        otherwise nop
      end
      if why \== "" then do
        if why == "Directory not empty", o~hasIndex("q") then leave
        if p == x~strip("T", "/") then self~err(io, "rmdir: failed to remove '" || x || "':" why); else self~err(io, "rmdir: failed to remove directory '" || p || "':" why); st = 1; leave
      end
      w~remove(p)
      if \o~hasIndex("p") | p~pos("/") = 0 then leave
      p = p~left(p~lastPos("/") - 1); if p == "" then leave
    end
  end
  return st

::class CmdMkdir subclass FileTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::constant can "make_dir=mkdir+DIR make_dirs=mkdir+-p+DIR"
::method run
  use strict arg exec, argv, io
  w = exec~world; st = 0
  o = self~opts(argv, io, "pv", "m", "--parents=p --verbose=v --mode=m", "Z"); if o == .nil then return 1
  if o["ops"]~items = 0 then do; self~err(io, "mkdir: missing operand"); self~help(io, "mkdir"); return 1; end
  mode = ""; if o~hasIndex("m") then do; mode = .CmdChmod~apply(o["m"], "0777", .true, w~umask); if mode == "" then do; self~err(io, "mkdir: invalid mode '" || o["m"] || "'"); return 1; end; end
  do x over o["ops"]
    if \o~hasIndex("p") then do
      why = ""; if w~present(x) then do; why = w~whyNot(x, ""); if why \== "Permission denied" then why = "File exists"; end; else why = w~whyNot(x, "c")
      if why \== "" then do; self~err(io, "mkdir: cannot create directory '" || x || "':" why); st = 1; iterate; end
      w~mkdir(x); if mode \== "" then w~node(x)["mode"] = mode; if o~hasIndex("v") then self~say(io, "mkdir: created directory '" || x || "'"); iterate
    end
    /* -p: each part that is not there */
    at = ""; if x~left(1) == "/" then at = "/"; parts = x~makeArray("/"); last = ""; do c over parts; if c \== "" then last = at || c; if c \== "" then at = at || c || "/"; end
    at = ""; if x~left(1) == "/" then at = "/"
    do c over parts
      if c == "" then iterate; p = at || c; at = p || "/"
      if w~isDir(p) then iterate
      why = ""; if w~present(p) then do; why = "Not a directory"; if p == last then why = "File exists"; end; else why = w~whyNot(p, "c")
      if why \== "" then do; self~err(io, "mkdir: cannot create directory '" || p || "':" why); st = 1; leave; end
      w~mkdir(p); if mode \== "", p == last then w~node(p)["mode"] = mode
      if o~hasIndex("v") then self~say(io, "mkdir: created directory '" || p || "'")
    end
  end
  return st

::class CmdTouch subclass FileTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::method run
  use strict arg exec, argv, io
  w = exec~world; st = 0
  o = self~opts(argv, io, "camf", "drt", "--no-create=c --date=d --reference=r", "h"); if o == .nil then return 1
  t = ""; if o~hasIndex("d") | o~hasIndex("r") | o~hasIndex("t") then do
    if \w~clock~runs then self~nm("touch", "-d, -r or -t on a machine without a clock"); t = w~clock~now
    if o~hasIndex("r") then do; q = w~node(o["r"]); if q == .nil then do; self~err(io, "touch: failed to get attributes of '" || o["r"] || "':" w~whyNot(o["r"], "")); return 1; end; t = w~clock~of(q); end
    if o~hasIndex("d") then do; t = .ShellTime~read(o["d"], t); if t == "" then do; self~err(io, "touch: invalid date format '" || o["d"] || "'"); return 1; end; end
    if o~hasIndex("t") then do; t = self~stamp(o["t"], t); if t == "" then do; self~err(io, "touch: invalid date format '" || o["t"] || "'"); return 1; end; end
  end
  if o["ops"]~items = 0 then do; self~err(io, "touch: missing file operand"); self~help(io, "touch"); return 1; end
  do x over o["ops"]
    n = w~node(x); why = w~whyNot(x, "")
    if n \== .nil, why == "" then do
      if w~whyNot(x, "w") \== "", n["owner"] \== w~user then do; self~err(io, "touch: cannot touch '" || x || "': Permission denied"); st = 1; end
      else if t \== "", n["owner"] \== w~user, w~user \== "root" then do; self~err(io, "touch: setting times of '" || x || "': Operation not permitted"); st = 1; end
      else if \o~hasIndex("a") | o~hasIndex("m") then if t == "" then n~touched; else n["mtime"] = t
      iterate
    end
    if o~hasIndex("c") then iterate
    if x~right(1) == "/" then do; self~err(io, "touch: setting times of '" || x || "':" why); st = 1; iterate; end
    why = w~whyNot(x, "c"); if why \== "" then do; self~err(io, "touch: cannot touch '" || x || "':" why); st = 1; iterate; end
    n = w~file(x, ""); if t \== "" then n["mtime"] = t
  end
  return st
/* [[CC]YY]MMDDhhmm[.ss] -> seconds, or "" */
::method stamp private
  use strict arg x, now
  parse var x a "." s; if x~pos(".") = 0 then s = 0; if s~length > 2 | s~verify("0123456789") > 0 | a~verify("0123456789") > 0 | s == "" then return ""
  select case a~length; when 8 then a = .ShellTime~format("%Y", now) || a; when 10 then do; c = 20; if a~left(2) > 68 then c = 19; a = c || a; end; when 12 then nop; otherwise return ""; end
  return .ShellTime~read(a~left(4) || "-" || a~substr(5, 2) || "-" || a~substr(7, 2) a~substr(9, 2) || ":" || a~right(2) || ":" || s~right(2, 0), now)

::class CmdLn subclass FileTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::method run
  use strict arg exec, argv, io
  w = exec~world; st = 0
  o = self~opts(argv, io, "sfnvT", "", "--symbolic=s --force=f --no-dereference=n --verbose=v --no-target-directory=T", "bdFiLPrSt"); if o == .nil then return 1
  ops = o["ops"]~copy; if ops~items = 0 then do; self~err(io, "ln: missing file operand"); self~help(io, "ln"); return 1; end
  if ops~items = 1 then ops~append("."); soft = o~hasIndex("s"); word = "hard"; if soft then word = "symbolic"
  dest = ops[ops~items]; into = .false
  if \o~hasIndex("T"), \(o~hasIndex("n") & w~isLink(dest)) then do; into = self~folderOf(w, io, "ln", ops, dest); if into == .nil then return 1; end
  do k = 1 to ops~items - 1
    src = ops[k]; target = dest; if into then target = self~inside(dest, src); if target~abbrev("./"), dest == "." then target = "./" || target~substr(3)
    n = .nil
    if \soft then do
      n = w~lnode(src); why = w~whyNot(src, "")
      if n == .nil | why == "Permission denied" then do; self~err(io, "ln: failed to access '" || src || "':" why); st = 1; iterate; end
      if n["type"] == "d" then do; self~err(io, "ln:" src || ": hard link not allowed for directory"); st = 1; iterate; end
    end
    tail = "'" || target || "'"; if \soft then tail = tail "=> '" || src || "'"
    old = w~lnode(target)
    if old \== .nil, w~whyNot(target, "") == "" then do
      if \o~hasIndex("f") then do; self~err(io, "ln: failed to create" word "link '" || target || "': File exists"); st = 1; iterate; end
      if old["type"] == "d" then do; self~err(io, "ln:" target || ": cannot overwrite directory"); st = 1; iterate; end
      if w~whyNot(target, "d") == "" then w~remove(target)
    end
    why = w~whyNot(target, "c"); if why \== "" then do; if why \== "Permission denied" then tail = "'" || target || "'"; self~err(io, "ln: failed to create" word "link" tail || ":" why); st = 1; iterate; end
    if soft then w~link(target, src)
    else do; if \n~hasIndex("links") then n["links"] = 2; else n["links"] = n["links"] + 1; w~fs[w~real(target, .false)] = n; end
    if o~hasIndex("v") then if soft then self~say(io, "'" || target || "' -> '" || src || "'"); else self~say(io, "'" || target || "' => '" || src || "'")
  end
  return st

::class CmdChmod subclass FileTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::constant does "permission_tool"
::constant can "change_mode=chmod+ARG+FILE"
::method run
  use strict arg exec, argv, io
  w = exec~world; st = 0; o = .set~new; ops = .array~new; ended = .false
  do i = 2 to argv~items
    a = argv[i]
    if ended | a~left(1) \== "-" | a == "-" then do; ops~append(a); iterate; end
    if a == "--" then do; ended = .true; iterate; end
    if a == "--recursive" then a = "-R"; if a == "--verbose" then a = "-v"; if a == "--changes" then a = "-c"; if a == "--silent" | a == "--quiet" then a = "-f"
    if a~left(2) == "--" then self~nm("chmod", a)
    if a~substr(2)~verify("Rvcf") = 0 then do; do c over a~substr(2)~makeArray(""); o~put(c); end; iterate; end
    if ops~items = 0, a~substr(2)~verify("rwxXst,+=-ugoa") = 0 then do; ops~append(a); iterate; end          /* chmod -w FILE */
    self~nm("chmod", a)
  end
  if ops~items = 0 then do; self~err(io, "chmod: missing operand"); self~help(io, "chmod"); return 1; end
  if ops~items = 1 then do; self~err(io, "chmod: missing operand after '" || ops[1] || "'"); self~help(io, "chmod"); return 1; end
  spec = ops[1]; if .CmdChmod~apply(spec, "0644", .false, w~umask) == "" then do; self~err(io, "chmod: invalid mode: '" || spec || "'"); self~help(io, "chmod"); return 1; end
  do k = 2 to ops~items
    x = ops[k]; why = w~whyNot(x, ""); if why \== "" then do; if \o~hasIndex("f") then self~err(io, "chmod: cannot access '" || x || "':" why); st = 1; iterate; end
    base = w~abs(x); targets = .array~of(base); if o~hasIndex("R") then targets = w~walk(x)
    do q over targets
      n = w~node(q); if n == .nil then iterate; if q \== base, w~isLink(q) then iterate; shown = x~strip("T", "/") || q~substr(base~length + 1); if shown == "" then shown = "/"
      if w~guarded, w~user \== "root", n["owner"] \== w~user then do; if \o~hasIndex("f") then self~err(io, "chmod: changing permissions of '" || shown || "': Operation not permitted"); st = 1; iterate; end
      was = n["mode"]~right(4, "0"); new = .CmdChmod~apply(spec, was, n["type"] == "d", w~umask); n["mode"] = new
      old = n~copy; old["mode"] = was
      if was \== new, o~hasIndex("v") | o~hasIndex("c") then self~say(io, "mode of '" || shown || "' changed from" was "(" || .CmdStat~symbolic(old)~substr(2) || ") to" new "(" || .CmdStat~symbolic(n)~substr(2) || ")")
      else if was == new, o~hasIndex("v") then self~say(io, "mode of '" || shown || "' retained as" new "(" || .CmdStat~symbolic(n)~substr(2) || ")")
    end
  end
  return st

/* the mode, four digits, after a chmod spec; "" when it is not valid. Without u, g, o or a, the bits of umask stay as they are */
::method apply class
  use strict arg spec, mode, isDir, umask = "0000"
  m = mode~right(4, "0")
  if spec \== "", spec~verify("01234567") = 0 then do
    if spec~length > 4 then if spec~strip("L", "0")~length > 4 then return ""
    new = spec~right(4, "0")
    /* a folder keeps s of user and group when the number does not say it with five digits */
    if isDir, spec~length < 5 then new = self~either(m~left(1) % 2 * 2, new~left(1)) || new~right(3)
    return new
  end
  if spec == "" then return ""
  high = m~left(1); bits = .array~of(m~subChar(2), m~subChar(3), m~subChar(4))
  do clause over spec~makeArray(",")
    k = clause~verify("ugoa"); if k = 0 then return ""; who = clause~left(k - 1); rest = clause~substr(k); free = who == ""; if free | who~pos("a") > 0 then who = "ugo"
    if rest == "" then return ""
    do while rest \== ""
      op = rest~left(1); if pos(op, "+-=") = 0 then return ""; rest = rest~substr(2); e = rest~verify("+-=", "M"); if e = 0 then e = rest~length + 1; perm = rest~left(e - 1); rest = rest~substr(e)
      v = 0; special = 0
      if perm~length = 1, pos(perm, "ugo") > 0 then v = bits[pos(perm, "ugo")]
      else do c over perm~makeArray("")
        select
          when c == "r" then v = self~either(v, 4); when c == "w" then v = self~either(v, 2); when c == "x" then v = self~either(v, 1)
          when c == "X" then if isDir | bits[1] // 2 = 1 | bits[2] // 2 = 1 | bits[3] // 2 = 1 then v = self~either(v, 1)
          when c == "s" then do; if who~pos("u") > 0 then special = self~either(special, 4); if who~pos("g") > 0 then special = self~either(special, 2); end
          when c == "t" then special = self~either(special, 1)
          otherwise return ""
        end
      end
      do c over who~makeArray("")
        k = pos(c, "ugo"); x = v; if free then x = c2d(bitand(d2c(v), bitxor(d2c(umask~subChar(k + 1)), "07"x)))
        select
          when op == "+" then bits[k] = self~either(bits[k], x)
          when op == "-" then bits[k] = c2d(bitand(d2c(bits[k]), bitxor(d2c(x), "07"x)))
          otherwise do; bits[k] = x; if k < 3, \isDir then high = c2d(bitand(d2c(high), bitxor(d2c(word("4 2", k)), "07"x))); end
        end
      end
      if op == "-" then high = c2d(bitand(d2c(high), bitxor(d2c(special), "07"x))); else high = self~either(high, special)
    end
  end
  return high || bits[1] || bits[2] || bits[3]
::method either class; use strict arg a, b; return c2d(bitor(d2c(a), d2c(b)))

::class CmdChown subclass FileTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::constant does "permission_tool"
::constant can "change_owner=chown+ARG+FILE"
::method run
  use strict arg exec, argv, io
  return self~change(exec, argv, io, "chown")
::method change
  use strict arg exec, argv, io, tool
  w = exec~world; st = 0
  o = self~opts(argv, io, "Rf", "", "--recursive=R --silent=f --quiet=f", "chvHLP"); if o == .nil then return 1
  ops = o["ops"]
  if ops~items = 0 then do; self~err(io, tool || ": missing operand"); self~help(io, tool); return 1; end
  if ops~items = 1 then do; self~err(io, tool || ": missing operand after '" || ops[1] || "'"); self~help(io, tool); return 1; end
  owner = ""; group = ops[1]; people = w~node("/etc/passwd"); groups = w~node("/etc/group")
  if tool == "chown" then do
    parse value ops[1] with owner ":" group
    if owner \== "", people \== .nil then do; e = self~entry(people, owner); if e == "", \datatype(owner, "W") then do; self~err(io, "chown: invalid user: '" || ops[1] || "'"); return 1; end
      if e \== "", ops[1]~right(1) == ":" then do; parse var e . ":" . ":" . ":" gid ":"; do l over groups["data"]~makeArray("0a"x); parse var l gn ":" . ":" id ":"; if id == gid then group = gn; end; end; end
  end
  if group \== "", groups \== .nil then if self~entry(groups, group) == "", \datatype(group, "W") then do; self~err(io, tool || ": invalid group: '" || ops[1] || "'"); return 1; end
  what = "ownership"; if owner == "" then what = "group"
  do k = 2 to ops~items
    x = ops[k]; why = w~whyNot(x, ""); if why \== "" then do; self~err(io, tool || ": cannot access '" || x || "':" why); st = 1; iterate; end
    base = w~abs(x); targets = .array~of(base); if o~hasIndex("R") then targets = w~walk(x)
    do q over targets
      n = w~node(q); if n == .nil then iterate
      if w~guarded, w~user \== "root" then if (owner \== "" & owner \== n["owner"]) | n["owner"] \== w~user | (group \== "" & \w~groupsOf(w~user)~hasItem(group)) then do; self~err(io, tool || ": changing" what "of '" || x~strip("T", "/") || q~substr(base~length + 1) || "': Operation not permitted"); st = 1; iterate; end
      if owner \== "" then n["owner"] = owner; if group \== "" then n["group"] = group
    end
  end
  return st
::method entry private
  use strict arg n, name
  do l over n["data"]~makeArray("0a"x); if l~abbrev(name || ":") then return l; end
  return ""
::class CmdChgrp subclass CmdChown public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::constant can "change_group=chgrp+ARG+FILE"
::method run
  use strict arg exec, argv, io
  return self~change(exec, argv, io, "chgrp")

/* du: blocks of 4096 bytes, as ext4 gives them; an empty file has none, a folder has one. Folders in the order of the alphabet */
::class CmdDu subclass FileTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::constant does "disk_reporter"
::constant can "dir_size=du+-sh+DIR"
::method run
  expose w io o st deep
  use strict arg exec, argv, io
  w = exec~world; st = 0
  o = self~opts(argv, io, "shakmcbxL", "d", "--summarize=s --human-readable=h --all=a --total=c --bytes=b --max-depth=d --one-file-system=x", "BDHlPStX0"); if o == .nil then return 1
  if o~hasIndex("L") then self~nm("du", "-L"); deep = 999999; if o~hasIndex("d") then deep = o["d"]; if o~hasIndex("s") then deep = 0; if \datatype(deep, "W") then do; self~err(io, "du: invalid maximum depth '" || deep || "'"); self~help(io, "du"); return 1; end
  ops = o["ops"]; if ops~items = 0 then ops = .array~of("."); all = 0
  do x over ops
    n = w~lnode(x); why = w~whyNot(x, ""); if n == .nil | why == "Permission denied" then do; self~err(io, "du: cannot access '" || x || "':" why); st = 1; iterate; end
    all = all + self~size(x, n, 0)
  end
  if o~hasIndex("c") then self~line(all, "total")
  return st
::method size private
  expose w io o st deep
  use strict arg x, n, depth
  if n["type"] \== "d" then do
    long = n["data"]~length; v = (long + 4095) % 4096 * 4096; if n["type"] == "l" then v = 0; if o~hasIndex("b") then v = long
    if depth = 0 | (o~hasIndex("a") & depth <= deep) then self~line(v, x); return v
  end
  v = 4096
  if w~whyNot(x, "r") \== "" then do; self~err(io, "du: cannot read directory '" || x || "': Permission denied"); st = 1; end
  else do name over w~children(x); p = x; if p~right(1) \== "/" then p = p || "/"; v = v + self~size(p || name, w~lnode(p || name), depth + 1); end
  if depth <= deep then self~line(v, x)
  return v
::method line private
  expose io o
  use strict arg v, name
  select
    when o~hasIndex("h") then do
      t = v; u = 0; do while t >= 1024; t = t / 1024; u = u + 1; end
      if u = 0 then t = v; else do; if t < 10 then do; c = (t * 10)~trunc; if c < t * 10 then c = c + 1; if c < 100 then t = (c / 10)~format(, 1)~strip; else t = 10; end; else do; c = t~trunc; if c < t then c = c + 1; t = c; end; t = t || "KMGT"~subChar(u); end
    end
    when o~hasIndex("b") then t = v
    when o~hasIndex("m") then t = (v + 1048575) % 1048576
    otherwise t = (v + 1023) % 1024
  end
  self~out(io, t || "09"x || name || "0a"x)

/* ls of GNU, one name on a line, as it writes to a file or a pipe. Without a clock the day and the hour of a file are
   Dec 21 12:00 */
::class CmdLsGnu subclass CmdLs public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::method run
  expose w io o st
  use strict arg exec, argv, io
  w = exec~world; st = 0; tool = .FileTool~new
  o = tool~opts(argv, io, "laAdhrSRFpgoG1LkUft", "", "--all=a --almost-all=A --directory=d --human-readable=h --reverse=r --recursive=R --classify=F --color=. --no-group=G --dereference=L", "bBcCDHiIKmnNqQsTuvwxXZ"); if o == .nil then return 2
  if o~hasIndex("t"), \w~clock~runs then tool~nm("ls", "-t on a machine without a clock")
  if o~hasIndex("U") | o~hasIndex("f") then tool~nm("ls", "-U"); if o~hasIndex("g") | o~hasIndex("o") then o["l"] = 1
  ops = .ShellPath~sortC(o["ops"]); if ops~items = 0 then ops = .array~of("."); many = ops~items > 1 | o~hasIndex("R"); files = .array~new; folders = .array~new
  do x over ops
    n = w~lnode(x); why = w~whyNot(x, ""); if n == .nil | why == "Permission denied" then do; self~err(io, "ls: cannot access '" || x || "':" why); st = 2; iterate; end
    if n["type"] == "l", o~hasIndex("L") | (\o~hasIndex("l") & \o~hasIndex("d") & \o~hasIndex("F")) | x~right(1) == "/" then do; t = w~node(x); if t \== .nil then n = t; end
    if n["type"] == "d", \o~hasIndex("d") then folders~append(x); else files~append(.array~of(x, n, x))
  end
  if o~hasIndex("r") then folders = self~turned(folders)
  first = .true
  if files~items > 0 then do; self~show(self~ordered(files), .false); first = .false; end
  do x over folders; if \first then self~out(io, "0a"x); first = .false; self~folder(x, many); end
  return st
::method folder private
  expose w io o st
  use strict arg x, head
  if w~whyNot(x, "r") \== "" then do; self~err(io, "ls: cannot open directory '" || x || "': Permission denied"); st = 2; return; end
  if head then self~out(io, x || ":" || "0a"x)
  list = .array~new; base = x; if base~right(1) \== "/" then base = base || "/"
  if o~hasIndex("a") then do; list~append(.array~of(".", w~node(x), base || ".")); list~append(.array~of("..", w~node(.ShellPath~parentOf(w~abs(x))), base || "..")); end
  closed = w~whyNot(x, "x") \== ""
  do c over w~children(x)
    if c~left(1) == ".", \o~hasIndex("a"), \o~hasIndex("A") then iterate
    if closed, o~hasIndex("l") then raise syntax 93.900 array("virtual shell: ls -l of a folder that may be read and not entered is not modelled")
    n = w~lnode(base || c); if o~hasIndex("L") then do; t = w~node(base || c); if t \== .nil then n = t; end
    list~append(.array~of(c, n, base || c))
  end
  list = self~ordered(list); self~show(list, .true)
  if o~hasIndex("R") then do e over list; if e[1] \== ".", e[1] \== "..", e[2]["type"] == "d" then do; self~out(io, "0a"x); self~folder(base || e[1], .true); end; end
::method turned private
  use strict arg a
  out = .array~new; do i = a~items to 1 by -1; out~append(a[i]); end; return out
::method ordered private
  expose o w
  use strict arg list
  if o~hasIndex("S") | o~hasIndex("t") then do
    out = .array~new; byTime = o~hasIndex("t")
    do e over list; z = self~weight(e[2], byTime); k = out~items; do while k > 0; if self~weight(out[k][2], byTime) >= z then leave; k = k - 1; end; if k = 0 then out~insert(e, .nil); else out~insert(e, k); end
    list = out
  end
  if o~hasIndex("r") then return self~turned(list)
  return list
::method weight private; expose w; use strict arg n, byTime; if byTime then return w~clock~of(n); return self~sizeOf(n)
::method sizeOf private; use strict arg n; if n["type"] == "d" then return 4096; return n["data"]~length
::method show private
  expose w io o
  use strict arg list, total
  if \o~hasIndex("l") then do; out = .mutableBuffer~new; do e over list; out~append(self~mark(e) || "0a"x); end; self~out(io, out~string); return; end
  rows = .array~new; wide = .array~of(0, 0, 0, 0); sum = 0
  do e over list
    n = e[2]; z = self~sizeOf(n); if n["type"] \== "l" then sum = sum + (z + 4095) % 4096 * 4
    links = .CmdStat~format("%h", e[3], n, w); if o~hasIndex("h") then z = self~human(z)
    r = .array~of(.CmdStat~symbolic(n), links, n["owner"], n["group"], z, self~mark(e), self~when(n)); if n["type"] == "l" then r[6] = e[1] "->" n["data"]
    rows~append(r); do k = 1 to 4; wide[k] = max(wide[k], r[k + 1]~length); end
  end
  if total then do; if o~hasIndex("h") then sum = self~human(sum * 1024); self~out(io, "total" sum || "0a"x); end
  do r over rows
    t = r[1] r[2]~right(wide[1]); if \o~hasIndex("g") then t = t r[3]~left(wide[2]); if \o~hasIndex("o"), \o~hasIndex("G") then t = t r[4]~left(wide[3])
    self~out(io, t r[5]~right(wide[4]) r[7] r[6] || "0a"x)
  end
::method when private; expose w; use strict arg n; if \w~clock~runs then return "Dec 21 12:00"; return .ShellTime~forList(w~clock~of(n), w~clock~now)
::method human private
  use strict arg v
  if v < 1024 then return v
  t = v; u = 0; do while t >= 1024; t = t / 1024; u = u + 1; end
  if t < 10 then do; c = (t * 10)~trunc; if c < t * 10 then c = c + 1; if c < 100 then return (c / 10)~format(, 1)~strip || "KMGT"~subChar(u); return 10 || "KMGT"~subChar(u); end
  c = t~trunc; if c < t then c = c + 1; return c || "KMGT"~subChar(u)
::method mark private
  expose o
  use strict arg e
  k = e[2]["type"]
  if k == "d", o~hasIndex("F") | o~hasIndex("p") then return e[1] || "/"
  if o~hasIndex("F") then do; if k == "l", \o~hasIndex("l") then return e[1] || "@"; if k == "f", e[2]["mode"]~right(3)~verify("1357", "M") > 0 then return e[1] || "*"; end
  return e[1]

/* date of GNU: -d, -r, -u, -I, -R, --rfc-3339, +FORMAT; refused without a clock. It is never set here: the cage has the clock */
::class CmdDate subclass FileTool public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::constant does "identity"
::method run
  use strict arg exec, argv, io
  w = exec~world; if \w~clock~runs then return .UnmodelledCommand~new~run(exec, argv, io)
  form = ""; t = w~clock~now; text = .nil; file = .nil; i = 2
  do while i <= argv~items
    a = argv[i]; i = i + 1
    select
      when a~left(1) == "+" then do; if form \== "" then do; self~err(io, "date: extra operand '" || a || "'"); self~help(io, "date"); return 1; end; form = a~substr(2); if form == "" then form = "00"x; end
      when a == "-u" | a == "--utc" | a == "--universal" then nop
      when a == "-d" | a == "--date" | a == "-r" | a == "--reference" then do; if i > argv~items then do; self~err(io, "date: option requires an argument -- '" || a~right(1) || "'"); self~help(io, "date"); return 1; end; if a == "-d" | a == "--date" then text = argv[i]; else file = argv[i]; i = i + 1; end
      when a~abbrev("--date=") then text = a~substr(8); when a~abbrev("--reference=") then file = a~substr(13)
      when a~abbrev("-d") then text = a~substr(3); when a~abbrev("-r") then file = a~substr(3)
      when a == "-R" | a == "--rfc-email" then form = "%a, %d %b %Y %H:%M:%S %z"
      when a~abbrev("-I") | a~abbrev("--iso-8601") | a~abbrev("--rfc-3339") then do
        k = a~substr(3); mid = "T"; zone = "%:z"; if a~left(2) == "--" then parse var a "=" k; if a~abbrev("--rfc") then mid = " "; if k == "" then k = "date"
        n = wordpos(k, "date hours minutes seconds ns"); if n = 0, k \== "" then do q = 1 to 5; if word("date hours minutes seconds ns", q)~abbrev(k) then n = q; end; if n = 0 then do; self~err(io, "date: invalid argument '" || k || "' for '" || word("--iso-8601 --rfc-3339", 1 + (mid == " ")) || "'"); self~err(io, "Valid arguments are:"); do q over .array~of("hours", "minutes", "date", "seconds", "ns"); self~err(io, "  - '" || q || "'"); end; self~help(io, "date"); return 1; end
        form = "%Y-%m-%d" || word("X |%H" || zone "|%H:%M" || zone "|%H:%M:%S" || zone "|%H:%M:%S,%N" || zone, n)~translate(mid, "|")
        if n = 1 then form = "%Y-%m-%d"; if mid == " " then form = form~changeStr(",%N", ".%N")
      end
      when a == "-s" | a~abbrev("--set") then self~nm("date", a "(the clock belongs to the cage)")
      when a~left(2) == "--" then self~nm("date", a)
      when a~left(1) == "-", a~length > 1 then do; self~err(io, "date: invalid option -- '" || a~substr(2, 1) || "'"); self~help(io, "date"); return 1; end
      otherwise do; if a~verify("0123456789") = 0 then self~nm("date", a "(the clock belongs to the cage)"); self~err(io, "date: invalid date '" || a || "'"); return 1; end
    end
  end
  if file \== .nil then do; n = w~node(file); why = w~whyNot(file, ""); if n == .nil then do; self~err(io, "date:" file || ":" why); return 1; end; t = w~clock~of(n); end
  if text \== .nil then do; t = .ShellTime~read(text, t); if t == "" then do; self~err(io, "date: invalid date '" || text || "'"); return 1; end; end
  if form == "" then form = "%a %b %e %H:%M:%S %Z %Y"; if form == "00"x then form = ""
  self~out(io, .ShellTime~format(form, t) || "0a"x); return 0

/* date of the other systems: without words, with -u and with +FORMAT it writes what GNU date writes; their -v, -j, -r and -d are others */
::class CmdDatePlain subclass CmdDate public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2027-01-02"
::method run
  use strict arg exec, argv, io
  if exec~world~clock~runs then do i = 2 to argv~items; if argv[i]~left(1) \== "+", argv[i] \== "-u" then self~nm("date", argv[i] "of this system"); if argv[i]~pos("%-") > 0 then self~nm("date", argv[i] "of this system"); end
  return self~run:super(exec, argv, io)
