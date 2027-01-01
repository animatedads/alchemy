/* CageMachines.cls -- the machines of this package as kinds of a Steel Cage.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), lane steel-cage (REQ-00016401), who wrote and
 * tested it against oorexx_steel_cage v0.1-dev1; taken into this package, with "holds" for the
 * environment and "where", by Claude (Fable 5.2), 2026-12-28.
 * In a model:   uses CageMachines.cls
 * After that line every "linux NAME ...", "windows NAME ...", "mac NAME ..." and "aix NAME ..." of the model is a CageMachine.
 * A cage asks six things of a machine: new(cage, name, mac, ip, vlan, words), nic, gatewayIs(ip),
 * do(line), holds, about. The words of the model line are the context of the machine
 * ("openSUSE Leap 15.6 with bash."); without words it is the standard below.
 */
.SteelCage~kind("linux", .CageLinuxPC); .SteelCage~kind("windows", .CageWindowsPC); .SteelCage~kind("mac", .CageMacPC); .SteelCage~kind("aix", .CageAixPC)
::requires "SteelCage.cls"
::requires "CageMachine.cls"
::requires "ShellCommands.cls"

/* what every Linux has and the shell's own world did not: who the users are, localhost, uname and id (dev44). Only the
   two accounts that the machine has are written; a real Debian has many system accounts beside them. */
::class CageLinuxBasics
::method install class
  use strict arg world
  nl = "0a"x
  /* root, the account "user", and the account that is logged on at the console, when that is another */
  people = "root:x:0:0:root:/root:/bin/bash" || nl || "user:x:1000:1000::/home/user:/bin/bash" || nl
  groups = "root:x:0:" || nl || "user:x:1000:" || nl
  who = world~user
  if who \== "user", who \== "root" then do
    people = people || who || ":x:1001:1001::/home/" || who || ":/bin/bash" || nl; groups = groups || who || ":x:1001:" || nl
  end
  do p over .array~of(.array~of("/etc/passwd", people), .array~of("/etc/group", groups), .array~of("/etc/hosts", -
               "127.0.0.1" || "09"x || "localhost" || nl || "::1" || "09"x || "localhost ip6-localhost ip6-loopback" || nl))
    n = world~file(p[1], p[2]); n["owner"] = "root"; n["group"] = "root"
  end
  world~system~commandSet["uname"] = .CageUname
  world~system~commandSet["id"] = .CageId
  world~system~commandSet["useradd"] = .CageUseradd
  world~system~commandSet["userdel"] = .CageUserdel
  world~system~commandSet["tar"] = .CageTar
  world~system~commandSet["seq"] = .CageSeq
  world~system~commandSet["tac"] = .CageTac
  world~system~commandSet["rev"] = .CageRev
  world~system~commandSet["base64"] = .CageBase64
  world~system~commandSet["groups"] = .CageGroups
  world~system~commandSet["cmp"] = .CageCmp
  world~system~commandSet["diff"] = .CageDiff
  world~system~commandSet["getent"] = .CageGetent
  world~system~commandSet["paste"] = .CagePaste

/* uname [-s] [-m] [-o] [-n]: the release and the version of a kernel are not made up, so -r, -v and -a are not modelled */
::class CageUname subclass ShellCommand
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-31"
::constant does "identity"
::method run
  use strict arg exec, argv, io
  if argv~items = 1 then do; self~out(io, "Linux" || "0a"x); return 0; end
  if argv~items \= 2 then return self~notModelled(exec, argv, io, "command")
  select
    when argv[2] == "-s" then self~out(io, "Linux" || "0a"x)
    when argv[2] == "-m" then self~out(io, "x86_64" || "0a"x)
    when argv[2] == "-o" then self~out(io, "GNU/Linux" || "0a"x)
    otherwise return self~notModelled(exec, argv, io, "command")
  end
  return 0

/* id, for the two accounts that the machine has */
::class CageId subclass ShellCommand
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-31"
::constant does "identity"
::method run
  use strict arg exec, argv, io
  if argv~items > 2 then return self~notModelled(exec, argv, io, "command")
  who = exec~world~user
  if argv~items = 2 then do
    if argv[2]~left(1) == "-" then return self~notModelled(exec, argv, io, "command")
    who = argv[2]
  end
  /* the accounts are those of /etc/passwd, as it stands now */
  text = ""; node = exec~world~node("/etc/passwd"); if node \== .nil then text = node["data"]
  do line over text~makeArray("0a"x)
    parse var line name ":" . ":" uid ":" gid ":" .
    if name == who then do
      self~out(io, "uid=" || uid || "(" || who || ") gid=" || gid || "(" || who || ") groups=" || gid || "(" || who || ")" || "0a"x)
      return 0
    end
  end
  if argv~items = 2 then do; self~err(io, "id: '" || who || "': no such user"); return 1; end
  return self~notModelled(exec, argv, io, "command")

/* useradd [-m] [-s SHELL] NAME and userdel [-r] NAME: an account is a line of /etc/passwd and of /etc/group. Root only.
   No password is set or kept. */
::class CageUseradd subclass ShellCommand
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-31"
::constant does "identity"
::method run
  use strict arg exec, argv, io
  w = exec~world; home = .false; sh = "/bin/sh"; name = ""; i = 2
  do while i <= argv~items
    a = argv[i]
    if a == "-m" then home = .true
    else if a == "-s", i < argv~items then do; i = i + 1; sh = argv[i]; end
    else if a~left(1) == "-" | name \== "" then return self~notModelled(exec, argv, io, "command")
    else name = a
    i = i + 1
  end
  if name == "" then return self~notModelled(exec, argv, io, "command")
  if w~user \== "root" then do
    self~err(io, "useradd: Permission denied."); self~err(io, "useradd: cannot lock /etc/passwd; try again later."); return 1
  end
  if verify(name, "abcdefghijklmnopqrstuvwxyz0123456789_-") > 0 | verify(name~left(1), "abcdefghijklmnopqrstuvwxyz_") > 0 then do
    self~err(io, "useradd: invalid user name '" || name || "'"); return 3
  end
  passwd = w~node("/etc/passwd"); group = w~node("/etc/group")
  if passwd == .nil | group == .nil then return self~notModelled(exec, argv, io, "command")
  uid = 999
  do line over passwd["data"]~makeArray("0a"x)
    parse var line who ":" . ":" n ":" .
    if who == name then do; self~err(io, "useradd: user '" || name || "' already exists"); return 9; end
    if n~datatype("W") then if n > uid, n < 60000 then uid = n
  end
  uid = uid + 1
  passwd["data"] = passwd["data"] || name || ":x:" || uid || ":" || uid || "::/home/" || name || ":" || sh || "0a"x
  group["data"] = group["data"] || name || ":x:" || uid || ":" || "0a"x
  if home then w~mkdir("/home/" || name)
  return 0

::class CageUserdel subclass ShellCommand
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-31"
::constant does "identity"
::method run
  use strict arg exec, argv, io
  w = exec~world
  if argv~items \= 2 then return self~notModelled(exec, argv, io, "command")
  name = argv[2]
  if name~left(1) == "-" | name == "root" | name == w~user then return self~notModelled(exec, argv, io, "command")
  if w~user \== "root" then do
    self~err(io, "userdel: Permission denied."); self~err(io, "userdel: cannot lock /etc/passwd; try again later."); return 1
  end
  gone = .false
  do path over .array~of("/etc/passwd", "/etc/group")
    node = w~node(path); if node == .nil then return self~notModelled(exec, argv, io, "command")
    keep = ""
    do line over node["data"]~makeArray("0a"x)
      parse var line who ":" .
      if who == name then gone = .true
      else if line \== "" then keep = keep || line || "0a"x
    end
    node["data"] = keep
  end
  if \gone then do; self~err(io, "userdel: user '" || name || "' does not exist"); return 6; end
  return 0

/* tar -c, -t, -x with -f FILE, -v and -C DIR, in the ustar format. The virtual file system keeps no file times, so the
   time in a header is 0. Compression, links, standard input and output, and every other option are not modelled. */
::class CageTar subclass ShellCommand
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-31"
::constant does "files"
::method run
  use strict arg exec, argv, io
  w = exec~world; mode = ""; archive = ""; verbose = .false; dir = ""; names = .array~new; i = 2
  do while i <= argv~items
    a = argv[i]
    if a == "-C", i < argv~items then do; i = i + 1; dir = argv[i]; end
    else if (i == 2 | a~left(1) == "-") & a~length > 1 then do
      letters = a; if letters~left(1) == "-" then letters = letters~substr(2)
      if letters == "" | verify(letters, "ctxvf") > 0 then return self~notModelled(exec, argv, io, "command")
      do k = 1 to letters~length
        c = letters~subchar(k)
        select
          when c == "v" then verbose = .true
          when c == "f" then do
            if k \== letters~length | i >= argv~items then return self~notModelled(exec, argv, io, "command")
            i = i + 1; archive = argv[i]
          end
          otherwise do
            if mode \== "" then return self~notModelled(exec, argv, io, "command")
            mode = c
          end
        end
      end
    end
    else names~append(a)
    i = i + 1
  end
  if mode == "" | archive == "" | archive == "-" then return self~notModelled(exec, argv, io, "command")
  if verbose & mode == "t" then return self~notModelled(exec, argv, io, "command")   /* -tv prints times, which are not kept */
  base = w~abs(".")
  if dir \== "" then do
    base = w~abs(dir)
    if \w~isDir(base) then return self~fatal(io, dir || ": Cannot open: No such file or directory")
  end
  if mode == "c" then return self~create(exec, argv, io, w~abs(archive), base, names, verbose)
  if names~items > 0 then return self~notModelled(exec, argv, io, "command")
  node = w~node(w~abs(archive))
  if node == .nil then return self~fatal(io, archive || ": Cannot open: No such file or directory")
  return self~unpack(exec, argv, io, node["data"], base, mode == "x", verbose)

::method fatal
  use strict arg io, text
  self~err(io, "tar:" text); self~err(io, "tar: Error is not recoverable: exiting now"); return 2

::method join
  use strict arg base, name
  return base~strip("T", "/") || "/" || name

::method octal
  use strict arg n, width
  t = ""
  do until n = 0; t = (n // 8) || t; n = n % 8; end
  return t~right(width - 1, "0") || "00"x

::method create
  use strict arg exec, argv, io, target, base, names, verbose
  w = exec~world
  if names~items = 0 then do
    self~err(io, "tar: Cowardly refusing to create an empty archive")
    self~err(io, "Try 'tar --help' or 'tar --usage' for more information."); return 2
  end
  queue = .array~new; rc = 0; told = .false
  do n over names
    full = n; if n~left(1) \== "/" then full = self~join(base, n)
    shown = n~strip("T", "/")
    if shown~left(1) == "/" then do
      shown = shown~strip("L", "/")
      if \told then self~err(io, "tar: Removing leading `/' from member names")
      told = .true
    end
    if w~lnode(full) == .nil then do; self~err(io, "tar:" n || ": Cannot stat: No such file or directory"); rc = 2; iterate; end
    queue~append(.array~of(w~abs(full), shown))
  end
  ids = .directory~new; passwd = w~node("/etc/passwd")
  if passwd \== .nil then do line over passwd["data"]~makeArray("0a"x)
    parse var line who ":" . ":" u ":" g ":" .
    ids[who] = .array~of(u, g)
  end
  out = .mutableBuffer~new; listed = ""; j = 1
  do while j <= queue~items
    path = queue[j][1]; shown = queue[j][2]; node = w~lnode(path); j = j + 1
    if path == target then do; self~err(io, "tar:" shown || ": file is the archive; not dumped"); iterate; end
    type = node["type"]
    if type \== "f" & type \== "d" then return self~notModelled(exec, argv, io, "command")
    data = ""; flag = "0"
    if type == "d" then do
      shown = shown || "/"; flag = "5"
      k = 0
      do child over w~children(path)
        queue~insert(.array~of(self~join(path, child), shown || child), j - 1 + k); k = k + 1
      end
    end
    else data = node["data"]
    if shown~length > 100 then return self~notModelled(exec, argv, io, "command")
    id = ids[node["owner"]]; if id == .nil then id = .array~of(0, 0)
    head = shown~left(100, "00"x) || node["mode"]~right(7, "0") || "00"x || self~octal(id[1], 8) || self~octal(id[2], 8) || -
           self~octal(data~length, 12) || self~octal(0, 12)
    rest = flag || copies("00"x, 100) || "ustar" || "00"x || "00" || node["owner"]~left(32, "00"x) || node["group"]~left(32, "00"x)
    rest = rest~left(512 - 148 - 8, "00"x)
    sum = 0; t = head || copies(" ", 8) || rest
    do k = 1 to 512; sum = sum + t~subchar(k)~c2d; end
    o = ""
    do until sum = 0; o = (sum // 8) || o; sum = sum % 8; end
    out~append(head || o~right(6, "0") || "00"x || " " || rest)
    if data \== "" then out~append(data~left((data~length + 511) % 512 * 512, "00"x))
    listed = listed || shown || "0a"x
  end
  out~append(copies("00"x, 1024))
  t = out~string; t = t~left((t~length + 10239) % 10240 * 10240, "00"x)
  made = w~file(target, t)
  if verbose then self~out(io, listed)
  if rc \= 0 then self~err(io, "tar: Exiting with failure status due to previous errors")
  return rc

::method unpack
  use strict arg exec, argv, io, t, base, writing, verbose
  w = exec~world; at = 1; members = .array~new
  do while at + 511 <= t~length
    head = t~substr(at, 512)
    if head~verify("00"x) = 0 then leave
    if head~substr(258, 5) \== "ustar" then do; members = .nil; leave; end
    name = head~substr(1, 100); k = name~pos("00"x); if k > 0 then name = name~left(k - 1)
    fmode = head~substr(101, 7)
    size = 0; digits = head~substr(125, 11)
    if verify(digits, "01234567") > 0 then do; members = .nil; leave; end
    do k = 1 to 11; size = size * 8 + digits~subchar(k); end
    flag = head~substr(157, 1)
    uname = head~substr(266, 32); k = uname~pos("00"x); if k > 0 then uname = uname~left(k - 1)
    gname = head~substr(298, 32); k = gname~pos("00"x); if k > 0 then gname = gname~left(k - 1)
    if (flag \== "0" & flag \== "5") | wordpos("..", name~changeStr("/", " ")) > 0 | head~substr(346, 1) \== "00"x then -
      return self~notModelled(exec, argv, io, "command")
    data = ""; if size > 0 then data = t~substr(at + 512, size)
    members~append(.array~of(name, fmode, flag, data, uname, gname))
    at = at + 512 + (size + 511) % 512 * 512
  end
  if members \== .nil then if members~items = 0, (t~length < 512 | t~verify("00"x) > 0) then members = .nil
  if members == .nil then do
    self~err(io, "tar: This does not look like a tar archive")
    self~err(io, "tar: Exiting with failure status due to previous errors"); return 2
  end
  listed = ""
  do m over members
    listed = listed || m[1] || "0a"x
    if \writing then iterate
    full = self~join(base, m[1]~strip("B", "/"))
    if m[3] == "5" then do
      fresh = w~node(full) == .nil
      w~mkdir(full, m[2]~right(4, "0"))
      made = w~node(full)
      if \fresh | made == .nil then iterate
    end
    else made = w~file(full, m[4], m[2]~right(4, "0"))
    made["mode"] = m[2]~right(4, "0")
    /* root keeps the owners of the archive; anyone else gets the files as their own */
    if w~user == "root" then do; made["owner"] = m[5]; made["group"] = m[6]; end
    else do; made["owner"] = w~user; made["group"] = w~user; end
  end
  if \writing | verbose then self~out(io, listed)
  return 0

/* seq with one to three whole numbers, up to 100000 lines */
::class CageSeq subclass ShellCommand
::constant module_version "0.1-dev63"
::constant module_lastChanged "2027-01-01"
::constant does "text_filter"
::method run
  use strict arg exec, argv, io
  numeric digits 30
  if argv~items < 2 | argv~items > 4 then return self~notModelled(exec, argv, io, "command")
  do i = 2 to argv~items
    if \datatype(argv[i], "W") then return self~notModelled(exec, argv, io, "command")
  end
  numeric digits 30
  first = 1; step = 1; last = argv[argv~items]
  if argv~items > 2 then first = argv[2]
  if argv~items = 4 then step = argv[3]
  if step = 0 then return self~notModelled(exec, argv, io, "command")
  if (last - first) % step > 100000 then return self~notModelled(exec, argv, io, "command")
  t = .mutableBuffer~new; n = first
  do while (step > 0 & n <= last) | (step < 0 & n >= last)
    t~append(n || "0a"x); n = n + step
  end
  self~out(io, t~string)
  return 0

::class CageTac subclass ShellCommand
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-31"
::constant does "text_filter"
::method run
  use strict arg exec, argv, io
  p = self~options(argv)
  if p["opts"]~items > 0 then return self~notModelled(exec, argv, io, "command")
  ins = self~inputs(exec, io, p["ops"], "tac")
  if ins~isA(.String) then do; self~err(io, ins); return 1; end
  do x over ins
    lines = self~lines(x[2]); back = .array~new
    do i = lines~items to 1 by -1; back~append(lines[i]); end
    self~out(io, self~joinLines(back))
  end
  return 0

/* rev: ASCII text only, so that no character is cut into its bytes */
::class CageRev subclass ShellCommand
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-31"
::constant does "text_filter"
::method run
  use strict arg exec, argv, io
  p = self~options(argv)
  if p["opts"]~items > 0 then return self~notModelled(exec, argv, io, "command")
  ins = self~inputs(exec, io, p["ops"], "rev")
  if ins~isA(.String) then do; self~err(io, ins); return 1; end
  do x over ins
    if x[2]~verify(xrange("00"x, "7f"x)) > 0 then return self~notModelled(exec, argv, io, "command")
  end
  do x over ins
    out = .array~new
    do line over self~lines(x[2]); out~append(line~reverse); end
    self~out(io, self~joinLines(out))
  end
  return 0

/* base64 [-d] [FILE] */
::class CageBase64 subclass ShellCommand
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-31"
::constant does "text_filter"
::method run
  use strict arg exec, argv, io
  decode = .false; ops = .array~new
  do i = 2 to argv~items
    a = argv[i]
    if a == "-d" | a == "--decode" then decode = .true
    else if a~left(1) == "-", a~length > 1 then return self~notModelled(exec, argv, io, "command")
    else ops~append(a)
  end
  if ops~items > 1 then return self~notModelled(exec, argv, io, "command")
  ins = self~inputs(exec, io, ops, "base64")
  if ins~isA(.String) then do; self~err(io, ins); return 1; end
  data = ins[1][2]
  if \decode then do
    if data == "" then return 0
    t = data~encodeBase64; lines = .array~new
    do while t \== ""; lines~append(t~left(min(76, t~length))); t = t~substr(77); end
    self~out(io, self~joinLines(lines)); return 0
  end
  t = data~changeStr("0a"x, "")
  body = t~strip("T", "=")
  if t~length // 4 \= 0 | t~length - body~length > 2 | -
     body~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/") > 0 then do
    self~err(io, "base64: invalid input"); return 1
  end
  if t \== "" then self~out(io, t~decodeBase64)
  return 0

/* groups [NAME]: the groups of /etc/group that the account has */
::class CageGroups subclass ShellCommand
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-31"
::constant does "identity"
::method run
  use strict arg exec, argv, io
  w = exec~world
  if argv~items > 2 then return self~notModelled(exec, argv, io, "command")
  name = w~user; if argv~items = 2 then name = argv[2]
  passwd = w~node("/etc/passwd"); group = w~node("/etc/group")
  if passwd == .nil | group == .nil then return self~notModelled(exec, argv, io, "command")
  gid = ""
  do line over passwd["data"]~makeArray("0a"x)
    parse var line who ":" . ":" . ":" g ":" .
    if who == name then gid = g
  end
  if gid == "" then do; self~err(io, "groups: '" || name || "': no such user"); return 1; end
  primary = ""; others = ""
  do line over group["data"]~makeArray("0a"x)
    parse var line gname ":" . ":" g ":" members
    if g == gid then primary = gname
    else if wordpos(name, members~translate(" ", ",")) > 0 then others = others gname
  end
  text = (primary others)~space
  if argv~items = 2 then text = name ":" text
  self~out(io, text || "0a"x)
  return 0

/* cmp [-s] FILE FILE */
::class CageCmp subclass ShellCommand
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-31"
::constant does "text_filter"
::method run
  use strict arg exec, argv, io
  p = self~options(argv); o = p["opts"]; ops = p["ops"]
  do k over o~allIndexes
    if k \== "s" then return self~notModelled(exec, argv, io, "command")
  end
  if ops~items \= 2 then return self~notModelled(exec, argv, io, "command")
  ins = self~inputs(exec, io, ops, "cmp")
  if ins~isA(.String) then do; self~err(io, ins); return 2; end
  a = ins[1][2]; b = ins[2][2]
  if a == b then return 0
  if o~hasIndex("s") then return 1
  n = min(a~length, b~length); i = 1
  do while i <= n
    if a~subchar(i) \== b~subchar(i) then leave
    i = i + 1
  end
  if i <= n then do
    self~out(io, ops[1] ops[2] "differ: byte" i || ", line" a~left(i - 1)~countStr("0a"x) + 1 || "0a"x)
    return 1
  end
  short = ops[1]; t = a
  if b~length < a~length then do; short = ops[2]; t = b; end
  if t == "" then self~err(io, "cmp: EOF on" short "which is empty")
  else if t~right(1) == "0a"x then self~err(io, "cmp: EOF on" short "after byte" t~length || ", line" t~countStr("0a"x))
  else self~err(io, "cmp: EOF on" short "after byte" t~length || ", in line" t~countStr("0a"x) + 1)
  return 1

/* diff FILE FILE, in the normal format only, text of up to about a thousand lines each */
::class CageDiff subclass ShellCommand
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-31"
::constant does "text_filter"
::method run
  use strict arg exec, argv, io
  if argv~items \= 3 then return self~notModelled(exec, argv, io, "command")
  if argv[2]~left(1) == "-" | argv[3]~left(1) == "-" then return self~notModelled(exec, argv, io, "command")
  ins = self~inputs(exec, io, .array~of(argv[2], argv[3]), "diff")
  if ins~isA(.String) then do; self~err(io, ins); return 2; end
  x = ins[1][2]; y = ins[2][2]
  if x == y then return 0
  if x~pos("00"x) > 0 | y~pos("00"x) > 0 then return self~notModelled(exec, argv, io, "command")
  a = self~lines(x); b = self~lines(y); n = a~items; m = b~items
  if n * m > 1000000 then return self~notModelled(exec, argv, io, "command")
  noA = x \== "" & x~right(1) \== "0a"x; noB = y \== "" & y~right(1) \== "0a"x
  /* what is compared: a last line without its newline is not the same as the line with it */
  ka = a~copy; kb = b~copy
  if noA then ka[n] = ka[n] || "00"x
  if noB then kb[m] = kb[m] || "00"x
  /* len[i, j]: the longest common run of lines from line i of one and line j of the other */
  len = .table~new; w = m + 2
  do i = n to 1 by -1
    do j = m to 1 by -1
      if ka[i] == kb[j] then v = self~at(len, (i + 1) * w + j + 1) + 1
      else v = max(self~at(len, (i + 1) * w + j), self~at(len, i * w + j + 1))
      if v > 0 then len[i * w + j] = v
    end
  end
  out = .mutableBuffer~new; i = 1; j = 1
  do while i <= n | j <= m
    if i <= n & j <= m then if ka[i] == kb[j] then do; i = i + 1; j = j + 1; iterate; end
    i0 = i; j0 = j
    do while i <= n | j <= m
      if i <= n & j <= m then do
        if ka[i] == kb[j] then leave
        if self~at(len, (i + 1) * w + j) >= self~at(len, i * w + j + 1) then i = i + 1
        else j = j + 1
      end
      else if i <= n then i = i + 1
      else j = j + 1
    end
    select
      when i == i0 then out~append((i0 - 1) || "a" || self~range(j0, j - 1) || "0a"x)
      when j == j0 then out~append(self~range(i0, i - 1) || "d" || (j0 - 1) || "0a"x)
      otherwise out~append(self~range(i0, i - 1) || "c" || self~range(j0, j - 1) || "0a"x)
    end
    do k = i0 to i - 1
      out~append("< " || a[k] || "0a"x)
      if k == n & noA then out~append("\ No newline at end of file" || "0a"x)
    end
    if i > i0 & j > j0 then out~append("---" || "0a"x)
    do k = j0 to j - 1
      out~append("> " || b[k] || "0a"x)
      if k == m & noB then out~append("\ No newline at end of file" || "0a"x)
    end
  end
  self~out(io, out~string)
  return 1

::method at
  use strict arg table, key
  v = table[key]
  if v == .nil then return 0
  return v

::method range
  use strict arg from, to
  if from == to then return from
  return from || "," || to

/* getent passwd [NAME] and getent group [NAME], from the files of /etc. 2: no such entry. */
::class CageGetent subclass ShellCommand
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-31"
::constant does "identity"
::method run
  use strict arg exec, argv, io
  if argv~items < 2 | argv~items > 3 then return self~notModelled(exec, argv, io, "command")
  if wordpos(argv[2], "passwd group") = 0 then return self~notModelled(exec, argv, io, "command")
  node = exec~world~node("/etc/" || argv[2])
  if node == .nil then return self~notModelled(exec, argv, io, "command")
  out = ""; found = argv~items = 2
  do line over node["data"]~makeArray("0a"x)
    if argv~items = 3 then do
      parse var line who ":" .
      if who \== argv[3] then iterate
      found = .true
    end
    out = out || line || "0a"x
  end
  self~out(io, out)
  if found then return 0
  return 2

/* paste [-d C] FILE... */
::class CagePaste subclass ShellCommand
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-31"
::constant does "text_filter"
::method run
  use strict arg exec, argv, io
  p = self~options(argv, "d"); o = p["opts"]; ops = p["ops"]
  do k over o~allIndexes
    if k \== "d" then return self~notModelled(exec, argv, io, "command")
  end
  delim = "09"x
  if o~hasIndex("d") then delim = o["d"]
  if delim == .nil then return self~notModelled(exec, argv, io, "command")
  if delim~length \= 1 | delim == "\" | ops~items = 0 then return self~notModelled(exec, argv, io, "command")
  if ops~hasItem("-") then return self~notModelled(exec, argv, io, "command")
  ins = self~inputs(exec, io, ops, "paste")
  if ins~isA(.String) then do; self~err(io, ins); return 1; end
  all = .array~new; most = 0
  do x over ins
    l = self~lines(x[2]); all~append(l); most = max(most, l~items)
  end
  t = .mutableBuffer~new
  do i = 1 to most
    do f = 1 to all~items
      if f > 1 then t~append(delim)
      if i <= all[f]~items then t~append(all[f][i])
    end
    t~append("0a"x)
  end
  self~out(io, t~string)
  return 0

::class CageLinuxPC public
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-28"
::attribute nic get
/* the card. From oorexx_steel_cage v0.1-dev5 the cage has cards of its own, whose resolveName asks the cage first, so that
   "ssh WEB" finds the machine that the drawing calls WEB (lane steel-cage, REQ-00016879). With an older cage it is Muse's card. */
::method hostClass
  c = .CageLinuxNic
  if c~isA(.Class) then return c
  return .VirtualLinux
::method kind; return "linux"
::method standard; return "Debian 12 with bash."
::method about; return "Linux with bash"

/* a room for each build of a cage: a rematch builds the cage again, and the
   machines of the build before must not be found by address */
/* things that answer install(machine): each is asked for every machine that is made after it was added here */
::method installers class
  expose installers
  if \var("INSTALLERS") then installers = .array~new
  return installers

::method rooms class
  expose r
  if \var("r") then r = .directory~new
  return r

::method init
  expose nic machine session
  use strict arg cage, name, mac, ip, vlan, words
  nic = self~hostClass~new(name, mac, "", vlan)
  if nic~hasMethod("cage=") then nic~cage = cage
  ignore = nic~setStatic(ip, "255.255.255.0", "", "")
  /* the words of the line may end with folders of real files for the machine:  ... Folder C:\tools from /real/folder.
     A word that begins with $ in the real path is taken from the environment ($DOTNET_PROGRAMS). */
  folders = .array~new
  do while words~caselessPos("Folder ") > 0
    at = words~caselessLastPos("Folder ")
    parse value words~substr(at) with . there " from " here
    here = here~strip; if here~right(1) == "." then here = here~left(here~length - 1)
    if there == "" | here == "" then raise syntax 93.900 array("a machine of a cage: write 'Folder PATH-THERE from REAL-FOLDER.' at the end of the line of" name)
    if here~left(1) == "$" then do
      parse var here "$" var "/" rest
      v = value(var, , "ENVIRONMENT"); if v == "" then raise syntax 93.900 array("a machine of a cage:" name "wants a folder from $" || var || ", and that is not set")
      here = v; if rest \== "" then here = v || "/" || rest
    end
    folders~append(.array~of(there~strip, here)); words = words~left(at - 1)~strip
  end
  if words == "" then words = self~standard
  k = cage~identityHash cage~root("")
  rooms = .CageLinuxPC~rooms
  if rooms[k] == .nil then rooms[k] = .MachineRoom~new
  machine = rooms[k]~send(self~kind, nic, words)
  if self~kind == "linux" then .CageLinuxBasics~install(machine~world)
  if self~kind == "windows" then do
    /* the file of hosts: every line of it is a comment on a real Windows too; these words are this package's own */
    nl = "0d0a"x
    ignore = machine~world~file("C:\Windows\System32\drivers\etc\hosts", "# hosts: an address, then the names it has. A line that starts with # is a comment." || nl || -
                              "# localhost is answered by the machine itself:" || nl || "#   127.0.0.1       localhost" || nl || "#   ::1             localhost" || nl)
    /* what the machine on the network runs, the shell's service table shows too: Get-Service, sc and netstat agree at the start */
    do name over .array~of("DNS", "LanmanServer", "WinRM")
      rec = machine~host~service(name)
      if rec == .nil then iterate
      if rec["status"]~lower \== "running" then iterate
      known = machine~world~services~at(name~lower)
      if known == .nil then machine~world~service(name, rec["display"], "Running")
      else known~set("Status", "Running")
    end
  end
  do f over folders
    if machine~loadFolder(f[1], f[2]) < 0 then raise syntax 93.900 array("a machine of a cage:" name "wants the folder" f[2] || ", and it is not there")
  end
  /* what other class files put on every machine that is drawn after them (CageMsSqlServer.cls puts sqlcmd there) */
  do i over .CageLinuxPC~installers; i~install(machine); end
  session = machine~session

::method machine
  expose machine
  return machine

::method gatewayIs
  expose nic
  use strict arg g
  if g \== "" then nic~setGateway(g)

::method address
  expose nic
  return nic~ipAddress

/* the power switch of the cage */
::method power
  expose machine
  use strict arg on
  machine~power(on)

/* what is typed there -> what it shows */
::method do
  expose session
  use strict arg line
  return session~execute(line)

/* the machine the next line goes to: another one after an ssh */
::method where
  expose session
  return session~machine~host~name

/* all that the machine holds, as text: the same state gives the same text */
::method holds
  expose machine
  w = machine~world
  env = .array~new
  do k over w~env~allIndexes~sort; env~append("env" k || "=" || w~env[k]); end
  return w~snapshot || "0a"x || env~makeString("L", "0a"x)

/* what a server keeps in databases below a folder, as text for the holds of its machine: the folders (a database, a
   table), and of each table its row count and its rows. Journals are left out: they carry the time they were written. */
::routine cageFolderHolds public
  use strict arg folder
  signal on notready name done
  out = .array~new
  if \SysIsFileDirectory(folder) then return ""
  call SysFileTree folder || "/*", "d.", "DOS"
  list = .array~new
  do i = 1 to d.0; list~append(d.i); end
  skip = .array~of(".tx-", ".old-", "/journal")
  do full over list~sort
    name = full~substr(folder~length + 2)
    keep = .true
    do word over skip; if name~pos(word) > 0 then keep = .false; end
    if \keep then iterate
    out~append("database folder" name)
    meta = full || "/table.yaml"
    if SysFileExists(meta) then do
      s = .stream~new(meta)
      do while s~lines > 0
        line = s~linein
        if line~word(1) == "rowCount:" then out~append("  rows" line~word(2))
      end
      s~close
      data = .stream~new(full || "/data")
      do while data~lines > 0; out~append("  " || data~linein); end
      data~close
    end
  end
done:
  return out~makeString("L", "0a"x)

::class CageWindowsPC public subclass CageLinuxPC
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-28"
::method hostClass
  c = .CageWindowsNic
  if c~isA(.Class) then return c
  return .VirtualWindowsServer
::method kind; return "windows"
::method standard; return "Windows 11 with PowerShell 7.4."
::method about; return "Windows with PowerShell"

/* an Apple machine. In a model:  mac NAME address vlan N port N [words], e.g. "macOS 15 with zsh." */
::class CageMacPC public subclass CageLinuxPC
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-29"
::method kind; return "mac"
::method standard; return "macOS 15 with zsh."
::method about; return "macOS with zsh"

/* an AIX machine. In a model:  aix NAME address vlan N port N [words], e.g. "AIX 7.3 with ksh." */
::class CageAixPC public subclass CageLinuxPC
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-29"
::method kind; return "aix"
::method standard; return "AIX 7.3 with ksh."
::method about; return "AIX with the Korn shell"
