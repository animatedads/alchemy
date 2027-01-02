/* ShellMac.cls -- SLAM's virtual Mac.
 * Architecture: Tom Dyer (a virtual Mac beside the virtual Linux systems:
 *   BSD underneath, and sh is not bash).
 * Coding: Claude (Opus 5.5), 2026-12-21.
 *
 * What it models, and where each fact comes from:
 *  - zsh is the login and interactive shell of every account created since
 *    macOS 10.15 (Apple support article 102360, "Use zsh as the default shell
 *    on your Mac"). /bin/bash is GNU bash 3.2.57; /bin/sh re-execs the shell
 *    that /private/var/select/sh names, bash by default, and bash invoked as
 *    sh runs in POSIX mode (sh(1); GNU bash manual, "Bash POSIX Mode").
 *    The dialects live in ShellExec; real zsh 5.9 and a real bash 3.2.57
 *    (built from GNU's signed tarball) check them (bin/bash_oracle.rex).
 *  - BSD userland: stat takes -f FORMAT and has no -c (stat(1), macOS);
 *    sed -i takes the next argument as the backup extension, so GNU's
 *    "sed -i 's/a/b/' f" fails (sed(1), macOS); wc prints each count as
 *    " %7ju" (Apple's text_cmds wc.c). sha256sum, sha512sum and md5sum exist
 *    from macOS 14 (md5(1)); shasum and md5 are the older tools.
 *  - launchd instead of systemd: launchctl list/print/bootstrap/bootout/
 *    enable/disable/kickstart/kill, and the legacy load/unload/start/stop
 *    (launchctl(1)). No systemctl or journalctl.
 *  - Homebrew at /opt/homebrew on Apple silicon (docs.brew.sh/Installation),
 *    with Homebrew's own formula index as the catalogue (brew.pkgdb).
 */
::requires "ShellDistros.cls"

/* ------------------------------------------------------------------ layout */
::class VirtualFsLayoutMac subclass VirtualFsLayout public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::constant osName "macOS"
::method dirs
  return .array~of("/Applications", "/Library", "/Library/LaunchAgents", "/Library/LaunchDaemons", -
    "/System", "/System/Library", "/System/Library/CoreServices", "/System/Library/LaunchDaemons", -
    "/Users", "/Users/Shared", "/Users/user", "/Users/user/Library", "/Users/user/Library/LaunchAgents", -
    "/Volumes", "/bin", "/sbin", "/usr", "/usr/bin", "/usr/sbin", "/usr/lib", "/usr/local", -
    "/opt", "/opt/homebrew", "/opt/homebrew/bin", "/opt/homebrew/sbin", "/opt/homebrew/Cellar", "/opt/homebrew/opt", -
    "/private", "/private/etc", "/private/tmp", "/private/var", "/private/var/log", "/private/var/select", -
    "/etc", "/tmp", "/var", "/var/log")
::method files
  f = .directory~new
  nl = "0a"x
  f["/etc/shells"] = "# List of acceptable shells for chpass(1)." || nl || "/bin/bash" || nl || "/bin/csh" || nl || "/bin/dash" || nl || "/bin/ksh" || nl || "/bin/sh" || nl || "/bin/tcsh" || nl || "/bin/zsh" || nl
  f["/System/Library/CoreServices/SystemVersion.plist"] = "<plist><dict><key>ProductName</key><string>macOS</string></dict></plist>" || nl
  return f

/* ------------------------------------------------------------------ system */
::class MacOS subclass ShellSystem public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-29"
::constant name "macOS"
::constant catalogueFile "brew.pkgdb"
::constant pythonBare 0

::method smallTools; return .array~new          /* those of GNU are not its own */
::method init
  self~init:super
  /* no systemd on a Mac */
  self~commands~remove("systemctl"); self~commands~remove("journalctl")

::method layoutClass
  return .VirtualFsLayoutMac

::method layout
  use strict arg world
  self~layout:super(world)
  world~env["HOME"] = "/Users/user"
  world~env["SHELL"] = "/bin/zsh"
  world~env["PATH"] = "/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
  world~cwd = "/Users/user"

::method platform
  t = .array~new
  t~append(.array~of("date", .CmdDatePlain)); t~append(.array~of("stat", .CmdStatBSD)); t~append(.array~of("sed", .CmdSedBSD))
  t~append(.array~of("wc", .CmdWcBSD)); t~append(.array~of("md5", .CmdMd5BSD))
  t~append(.array~of("shasum", .CmdShasum)); t~append(.array~of("launchctl", .CmdLaunchctl))
  t~append(.array~of("brew", .CmdBrew)); t~append(.array~of("sw_vers", .CmdSwVers))
  t~append(.array~of("zsh", .CmdSh)); t~append(.array~of("dash", .CmdSh))
  return t

/* not modelled, and on every Mac; none is claimed to have a certain path */
::method everywhere
  return ""
::method some
  return "scutil networksetup dscacheutil traceroute date env expr id install join link logname mktemp mkfifo nice nl nohup od paste pr printenv rmdir seq split stty sum tee tty uname unlink users who yes comm fold fmt cksum ps top w ping ssh scp sftp ssh-keygen vi vim nano tar gzip gunzip zcat diff cmp column rev man hostname uptime mount umount open pbcopy pbpaste defaults dscl diskutil ifconfig netstat lsof nc perl crontab last clear tput su"

/* /bin holds the base tools; Homebrew's own command is under its prefix */
::method pathOf
  use strict arg name
  bin = "bash cat chmod cp csh dash date dd df echo ed expr hostname kill ksh launchctl link ln ls mkdir mv pax ps pwd realpath rm rmdir sh sleep stty sync tcsh test unlink zsh"
  if wordpos(name, bin) > 0 then return "/bin/" || name
  if name == "brew" then return "/opt/homebrew/bin/brew"
  return "/usr/bin/" || name

/* which shell a Mac context runs: zsh unless it names /bin/bash or sh */
::method shellFor class
  use strict arg text
  ws = .array~new
  do w over text~lower~space(1)~makeArray(" ")
    ws~append(w~strip("T", ".")~strip("T", ",")~strip("T", ";")~strip("T", ")")~strip("L", "("))
  end
  low = " " || ws~makeString("L", " ") || " "
  if low~pos(" /bin/sh ") > 0 | low~pos(" posix sh ") > 0 | low~pos(" shell is sh ") > 0 | low~pos(" sh script") > 0 then return "sh32"
  if low~pos(" /bin/bash ") > 0 | low~pos(" bash 3.2") > 0 | low~pos(" shell is bash ") > 0 then return "bash32"
  return "zsh"

/* ------------------------------------------------------------------ BSD stat */
/* stat [-FLnq] [-f format | -l | -r | -s | -x] [-t timefmt] [file ...]
   Format fields supported: %z size, %N name, %p mode (octal), %Sp mode
   (string), %u %g ids, %Su %Sg names, %l links, %HT type, %% percent.
   Others print as "?" (time and device fields have no source here). */
::class CmdStatBSD subclass ShellCommand public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::constant does "file_lister"
::constant can "file_status=stat+FILE file_size=stat+-f+%z+FILE"
::method run
  use strict arg exec, argv, io
  w = exec~world
  fmt = .nil; nl = .true; files = .array~new
  i = 2
  do while i <= argv~items
    a = argv[i]
    if a == "--" then do; i = i + 1; leave; end
    if a~left(1) \== "-" | a == "-" then leave
    do k = 2 to a~length
      c = a~substr(k, 1)
      select
        when c == "f" | c == "t" then do
          if k < a~length then v = a~substr(k + 1)
          else do; i = i + 1; v = argv~at(i); end
          if c == "f" then fmt = v
          leave
        end
        when pos(c, "FLqrsxl") > 0 then nop
        when c == "n" then nl = .false
        otherwise do
          self~err(io, "stat: illegal option -- " || c || "0a"x || "usage: stat [-FLnq] [-f format | -l | -r | -s | -x] [-t timefmt] [file ...]")
          return 1
        end
      end
    end
    i = i + 1
  end
  do k = i to argv~items; files~append(argv[k]); end
  if fmt == .nil then fmt = "%d %i %Sp %l %Su %Sg %r %z ""%Sa"" ""%Sm"" ""%Sc"" ""%SB"" %k %b %#Xf %N"
  st = 0
  do f over files
    n = w~node(f)
    if n == .nil then do; self~err(io, "stat: " || f || ": stat: No such file or directory"); st = 1; iterate; end
    line = .CmdStatBSD~format(fmt, f, n)
    if nl then line = line || "0a"x
    self~out(io, line)
  end
  return st

::method format class
  use strict arg fmt, name, n
  out = ""; i = 1
  do while i <= fmt~length
    c = fmt~substr(i, 1)
    if c \== "%" | i = fmt~length then do; out = out || c; i = i + 1; iterate; end
    /* %[flags][S|H|M|L...]letter */
    j = i + 1
    do while j <= fmt~length, pos(fmt~substr(j, 1), "#+-0 123456789.SHMLDOUXF") > 0
      j = j + 1
    end
    mods = fmt~substr(i + 1, j - i - 1); d = fmt~substr(j, 1); i = j + 1
    select
      when d == "%" then out = out || "%"
      when d == "z" then do
        if n["type"] == "d" then out = out || 64
        else out = out || n["data"]~length
      end
      when d == "N" then out = out || name
      when d == "l" then out = out || 1
      when d == "u" then out = out || .CmdStatBSD~idOf(n["owner"], mods)
      when d == "g" then out = out || .CmdStatBSD~idOf(n["group"], mods)
      when d == "p", mods == "S" then out = out || .CmdStat~symbolic(n)
      when d == "p", mods == "" then do
        kind = "100"; if n["type"] == "d" then kind = "40"
        out = out || kind || n["mode"]~strip("L", "0")~right(3, "0")
      end
      when d == "T", mods == "HT" | mods == "H" then do
        if n["type"] == "d" then out = out || "Directory"
        else out = out || "Regular File"
      end
      otherwise out = out || "?"
    end
  end
  return out

::method idOf class
  use strict arg who, mods
  if mods~pos("S") > 0 then return who
  if who == "root" | who == "wheel" then return 0
  if who == "staff" then return 20
  return 501

/* ------------------------------------------------------------------ BSD sed */
/* -i and -I take the next argument as the backup extension ("" for none).
   In-place editing writes the file; without -i the GNU sed of this machine
   does the work. A script whose first command is not a sed command fails
   as BSD sed does: sed: 1: "f": invalid command code f */
::class CmdSedBSD subclass ShellCommand public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::constant does "text_filter"
::constant can "print_line_n=sed+-n+'Np'+FILE edit_in_place=sed+-i+''+'s/ARG/ARG2/g'+FILE"
::method run
  use strict arg exec, argv, io
  w = exec~world
  flags = .array~new; scripts = .array~new; inplace = .false; ext = ""
  i = 2
  do while i <= argv~items
    a = argv[i]
    if a == "--" then do; i = i + 1; leave; end
    if a~left(1) \== "-" | a == "-" then leave
    k = 2
    do while k <= a~length
      c = a~substr(k, 1)
      select
        when c == "i" | c == "I" then do
          inplace = .true
          if k < a~length then ext = a~substr(k + 1)
          else do; i = i + 1; ext = argv~at(i); if ext == .nil then ext = ""; end
          k = a~length + 1; iterate
        end
        when c == "e" then do
          if k < a~length then scripts~append(a~substr(k + 1))
          else do; i = i + 1; scripts~append(argv~at(i)~string); end
          k = a~length + 1; iterate
        end
        when c == "E" | c == "r" then flags~append("-E")
        when c == "n" then flags~append("-n")
        otherwise do
          self~err(io, "sed: illegal option -- " || c || "0a"x || "usage: sed script [-Ealnru] [-i extension] [file ...]")
          return 1
        end
      end
      k = k + 1
    end
    i = i + 1
  end
  ops = .array~new
  do k = i to argv~items; ops~append(argv[k]); end
  if scripts~items = 0 then do
    if ops~items = 0 then do; self~err(io, "usage: sed script [-Ealnru] [-i extension] [file ...]"); return 1; end
    scripts~append(ops[1]); ops~delete(1)
  end
  script = scripts~makeString("L", ";")
  bad = .CmdSedBSD~badCommand(script)
  if bad \== "" then do
    self~err(io, "sed: 1: """ || script || """: invalid command code " || bad); return 1
  end
  gnu = .array~of("sed")
  do f over flags; gnu~append(f); end
  gnu~append(script)
  if \inplace then do
    do f over ops; gnu~append(f); end
    return .CmdSed~new~run(exec, gnu, io)
  end
  if ops~items = 0 then do; self~err(io, "sed: -i or -I may not be used with stdin"); return 1; end
  st = 0
  do f over ops
    n = w~node(f)
    if n == .nil then do; self~err(io, "sed: " || f || ": No such file or directory"); st = 1; iterate; end
    sink = io[1]~class~new("pipe", "sed", w)   -- the ShellSink class, without requiring ShellExec
    sio = io~copy; sio[1] = sink
    one = gnu~copy; one~append(f)
    r = .CmdSed~new~run(exec, one, sio)
    if r \= 0 then st = r
    if ext \== "" then w~file(w~abs(f) || ext, n["data"])
    n["data"] = sink~buf~string
    d = .directory~new; d["class"] = "modify"; d["path"] = w~abs(f)
    w~effect("file", d)
  end
  return st

/* the first command letter of a script, after its address, if it is not one */
::method badCommand class
  use strict arg script
  t = script~strip
  /* skip an address: line numbers, $, /regex/, and a range */
  do 2
    if t == "" then return ""
    c = t~left(1)
    select
      when datatype(c, "W") then t = t~substr(t~verify("0123456789"))
      when c == "$" then t = t~substr(2)
      when c == "/" then do
        k = t~pos("/", 2)
        if k = 0 then return ""
        t = t~substr(k + 1)
      end
      otherwise nop
    end
    t = t~strip("L")
    if t~left(1) == "," then t = t~substr(2)~strip("L")
    else leave
  end
  if t == "" then return ""
  if t~left(1) == "!" then t = t~substr(2)~strip("L")
  c = t~left(1)
  if pos(c, "{}=aibcdDgGhHlnNpPqrstwxy:#") > 0 then return ""
  return c

/* ------------------------------------------------------------------ BSD wc */
::class CmdWcBSD subclass ShellCommand public
::constant module_version "0.1-dev75"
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
  if o~hasIndex("c") then want = want "c"
  if o~hasIndex("m") then want = want "m"
  if want = "" then want = "l w c"
  tl = 0; tw = 0; tc = 0
  do x over ins
    d = x[2]
    l = d~countStr("0a"x); wds = d~translate("  ", "0a09"x)~words; c = d~length
    /* macOS: -m counts characters, -c bytes; the last one given counts */
    if o~hasIndex("m") then c = exec~world~charCount(d)
    tl = tl + l; tw = tw + wds; tc = tc + c
    self~out(io, .CmdWcBSD~row(want, l, wds, c, x[1], p["ops"]~items = 0))
  end
  if ins~items > 1 then self~out(io, .CmdWcBSD~row(want, tl, tw, tc, "total", .false))
  return 0

/* each count " %7ju", then " name" (nothing for stdin) */
::method row class
  use strict arg want, l, w, c, name, stdin
  s = ""
  do f over want~space(1)~makeArray(" ")
    select
      when f == "l" then v = l
      when f == "w" then v = w
      otherwise v = c
    end
    s = s || " " || v~right(max(7, v~length))
  end
  if \stdin then s = s || " " || name
  return s || "0a"x

/* ------------------------------------------------------------------ digests */
/* md5 [-q] [-r] [file ...]: "MD5 (name) = digest"; -r "digest name"; -q digest */
::class CmdMd5BSD subclass ShellCommand public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::constant does "checksum_tool"
::method run
  use strict arg exec, argv, io
  p = self~options(argv)
  o = p["opts"]
  ins = self~inputs(exec, io, p["ops"], "md5")
  if ins~isA(.String) then do; self~err(io, ins); return 1; end
  do x over ins
    h = .CmdDigest~digestOf(x[2], "MD5")
    select
      when o~hasIndex("q") | p["ops"]~items = 0 then self~out(io, h || "0a"x)
      when o~hasIndex("r") then self~out(io, h x[1] || "0a"x)
      otherwise self~out(io, "MD5 (" || x[1] || ") = " || h || "0a"x)
    end
  end
  return 0

/* shasum -a 256|512 [file ...]: "digest  name". Its default, SHA-1, is not
   in crypto.cls: this machine says so rather than guess. */
::class CmdShasum subclass ShellCommand public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::constant does "checksum_tool"
::constant can "checksum_file=shasum+-a+256+FILE"
::method run
  use strict arg exec, argv, io
  p = self~options(argv, "a")
  algo = p["opts"]~at("a")
  if algo == .nil then algo = "1"
  select
    when algo == "256" then name = "SHA256"
    when algo == "512" then name = "SHA512"
    otherwise do; self~err(io, "shasum: SHA-" || algo || " is not available on this virtual machine"); return 1; end
  end
  ins = self~inputs(exec, io, p["ops"], "shasum")
  if ins~isA(.String) then do; self~err(io, ins); return 1; end
  do x over ins
    nm = x[1]; if p["ops"]~items = 0 then nm = "-"
    self~out(io, .CmdDigest~digestOf(x[2], name) || "  " || nm || "0a"x)
  end
  return 0

::class CmdSwVers subclass ShellCommand public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-29"
::constant does "system_info"
::method run
  use strict arg exec, argv, io
  if argv~items = 2, argv[2] == "-productName" then do; self~out(io, "macOS" || "0a"x); return 0; end
  if argv~items > 1 then return .UnmodelledCommand~new~run(exec, argv, io)     /* -productVersion, -buildVersion: the version is not modelled */
  self~out(io, "ProductName:" || "09"x || "macOS" || "0a"x)
  return 0

/* ------------------------------------------------------------------ launchd */
/* Services are launchd jobs, by label (com.example.worker). A service target
   is gui/<uid>/<label>, user/<uid>/<label> or system/<label>; the legacy
   verbs take the bare label. Every call is recorded as a service effect. */
::class CmdLaunchctl subclass VerbCommand public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::constant does "service_manager"
::constant effectKind "service"
::constant verbs "list=read print=read blame=read print-disabled=read bootstrap=modify bootout=modify enable=modify disable=modify kickstart=modify kill=modify load=modify unload=modify start=modify stop=modify"
::constant can "service_list=launchctl+list service_status=launchctl+print+gui/501/UNIT service_start=launchctl+kickstart+gui/501/UNIT service_restart=launchctl+kickstart+-k+gui/501/UNIT service_stop=launchctl+kill+TERM+gui/501/UNIT service_enable=launchctl+enable+gui/501/UNIT service_disable=launchctl+disable+gui/501/UNIT"
::method act
  use strict arg exec, argv, io, r
  w = exec~world
  verb = r["verb"]
  targets = .array~new; sigSeen = 0
  do i = 3 to argv~items
    a = argv[i]
    if a~left(1) == "-" then iterate
    /* kill SIGNAL TARGET: the first operand is the signal */
    if verb == "kill", targets~items = 0, a~pos("/") = 0, sigSeen \== 1 then do; sigSeen = 1; iterate; end
    targets~append(a)
  end
  if verb == "list" then do
    if targets~items > 0 then do
      s = w~services~at(.CmdLaunchctl~label(targets[1]))
      if s == .nil then do; self~err(io, "Could not find service """ || targets[1] || """ in domain for port"); return 113; end
      self~out(io, "{" || "0a"x || "09"x || """Label"" = """ || targets[1] || """;" || "0a"x || "};" || "0a"x)
      return 0
    end
    self~out(io, "PID" || "09"x || "Status" || "09"x || "Label" || "0a"x)
    do lab over .ShellSystem~sortNames(w~services~allIndexes)
      s = w~services[lab]
      pid = "-"
      if s["active"] == "active", s~at("pid") \== .nil then pid = s["pid"]
      self~out(io, pid || "09"x || "0" || "09"x || lab || "0a"x)
    end
    return 0
  end
  st = 0
  do t over targets
    lab = .CmdLaunchctl~label(t)
    s = w~services~at(lab)
    if s == .nil, verb \== "bootstrap", verb \== "load" then do
      self~err(io, "Could not find service """ || lab || """ in domain for port"); st = 113; iterate
    end
    select
      when verb == "print" then self~out(io, t || " = {" || "0a"x || "09"x || "state = " || .CmdLaunchctl~state(s) || "0a"x || "}" || "0a"x)
      when verb == "blame" then self~out(io, "speculative" || "0a"x)
      when verb == "bootstrap" | verb == "load" then do
        if s == .nil then do; s = .directory~new; w~services[lab] = s; end
        s["active"] = "active"; s["enabled"] = "enabled"
      end
      when verb == "bootout" | verb == "unload" then w~services~remove(lab)
      when verb == "enable" then s["enabled"] = "enabled"
      when verb == "disable" then s["enabled"] = "disabled"
      when verb == "kickstart" | verb == "start" then s["active"] = "active"
      when verb == "kill" | verb == "stop" then s["active"] = "inactive"
      otherwise nop
    end
  end
  return st

::method label class
  use strict arg target
  if target~pos("/") = 0 then return target
  return target~substr(target~lastPos("/") + 1)

::method state class
  use strict arg s
  if s["active"] == "active" then return "running"
  return "not running"

/* ------------------------------------------------------------------ Homebrew */
::class CmdBrew subclass DbPackageCommand public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::constant verbs "list=read ls=read info=read search=read deps=read uses=read outdated=read config=read doctor=read --prefix=read --cellar=read --version=read services=read update=modify upgrade=modify install=modify reinstall=modify uninstall=modify remove=modify rm=modify"
::constant can "install_pkg=brew+install+PKG remove_pkg=brew+uninstall+PKG query_pkg=brew+info+PKG search_pkg=brew+search+PKG refresh_repos=brew+update list_installed=brew+list pkg_deps=brew+deps+PKG"
::method act
  use strict arg exec, argv, io, r
  w = exec~world
  verb = r["verb"]
  names = .array~new
  do i = 2 to argv~items
    if argv[i] \== verb, argv[i]~left(1) \== "-" then names~append(argv[i])
  end
  select
    when verb == "--prefix" then do
      if names~items = 0 then self~out(io, "/opt/homebrew" || "0a"x)
      else self~out(io, "/opt/homebrew/opt/" || names[1] || "0a"x)
      return 0
    end
    when verb == "--cellar" then do; self~out(io, "/opt/homebrew/Cellar" || "0a"x); return 0; end
    when verb == "update" then do; self~out(io, "Already up-to-date." || "0a"x); return 0; end
    otherwise nop
  end
  if \self~hasCatalogue(exec) then do
    if self~stubbed(exec, argv, "data") then return 0
    return self~notModelled(exec, argv, io, "data")
  end
  db = self~db(exec); c = db~catalogue
  select
    when verb == "list" | verb == "ls" then do
      do n over .ShellSystem~sortNames(db~installed~allIndexes)
        self~out(io, n || "0a"x)
      end
      return 0
    end
    when verb == "info" then do
      do n over names
        if \c~has(n) then do; self~err(io, "Error: No available formula with the name """ || n || """."); return 1; end
        self~out(io, "==> " || n || ": stable " || c~version(n) || "0a"x || c~summary(n) || "0a"x)
      end
      return 0
    end
    when verb == "search" then do
      any = .false
      do n over names
        do hit over c~search(n)~sort
          any = .true; self~out(io, hit || "0a"x)
        end
      end
      if \any then do; self~err(io, "Error: No formulae or casks found for """ || names~at(1)~string || """."); return 1; end
      return 0
    end
    when verb == "deps" then do
      do n over names
        if \c~has(n) then do; self~err(io, "Error: No available formula with the name """ || n || """."); return 1; end
        do d over .ShellSystem~sortNames(c~depends(n))
          self~out(io, d || "0a"x)
        end
      end
      return 0
    end
    when verb == "install" | verb == "reinstall" then do
      do n over names
        if \c~has(n), c~providers(n)~items = 0 then do
          self~err(io, "Error: No available formula with the name """ || n || """."); return 1
        end
      end
      plan = self~planFor(exec, names)
      if plan~isA(.String) then do; self~err(io, "Error: " || plan); return 1; end
      if plan~items = 0 then do
        do n over names; self~out(io, "Warning: " || n || " is already installed and up-to-date." || "0a"x); end
        return 0
      end
      deps = .array~new
      do x over plan
        if names~hasItem(x) then iterate
        deps~append(x)
      end
      if deps~items > 0 then self~out(io, "==> Installing dependencies for " || names~makeString("L", " ") || ": " || deps~makeString("L", ", ") || "0a"x)
      do x over plan
        self~out(io, "==> Installing " || x || "0a"x)
        w~mkdir("/opt/homebrew/Cellar/" || x)
        w~mkdir("/opt/homebrew/Cellar/" || x || "/" || c~version(x))
      end
      self~install(exec, plan)
      return 0
    end
    when verb == "uninstall" | verb == "remove" | verb == "rm" then do
      do n over names
        if \db~isInstalled(n) then do; self~err(io, "Error: No such keg: /opt/homebrew/Cellar/" || n); return 1; end
        users = db~dependents(n)
        if users~items > 0 then do
          self~err(io, "Error: Refusing to uninstall /opt/homebrew/Cellar/" || n || "/" || c~version(n) || "0a"x || "because it is required by " || users[1] || ", which is currently installed.")
          return 1
        end
        db~installed~remove(n)
        self~out(io, "Uninstalling /opt/homebrew/Cellar/" || n || "/" || c~version(n) || "..." || "0a"x)
      end
      return 0
    end
    otherwise return 0
  end
