/* ShellSystems.cls -- the virtual systems SLAM's virtual bash runs on.
 * Architecture: Tom Dyer. A system is a file-system layout plus a set of
 *   command classes. ShellSystem is the superclass every platform shares
 *   (bash, coreutils, systemd); .Debian is VirtualFsLayoutDebian plus apt-get
 *   and its family; .SUSE is VirtualFsLayoutSUSE plus zypper and its family;
 *   both get bash. ~commands returns the directory of commands;
 *   ~findCommand("install_pkg") searches it by what the commands can do.
 * Coding: Claude (Opus 5.5), 2026-12-21.
 */
::requires "ShellCommands.cls"
::requires "ShellText.cls"
::requires "ShellFind.cls"
::requires "ShellSmall.cls"
::requires "ShellVars.cls"
::requires "ShellFiles.cls"
::requires "ShellPackages.cls"

/* ------------------------------------------------------------------ layouts */
::class VirtualFsLayout public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::constant osName "GNU/Linux"
::method dirs
  return .array~of("/bin", "/sbin", "/usr/bin", "/usr/sbin", "/usr/lib", "/etc", "/var", "/var/log", "/var/lib", "/run", "/srv", "/opt", "/root")
::method files
  return .directory~new
::method build
  use strict arg world
  do d over self~dirs; world~mkdir(d); end
  f = self~files
  do p over f~allIndexes; world~file(p, f[p]); end

::class VirtualFsLayoutDebian subclass VirtualFsLayout public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::constant osName "Debian GNU/Linux 12 (bookworm)"
::method dirs
  d = self~dirs:super
  do x over .array~of("/etc/apt", "/etc/apt/sources.list.d", "/var/lib/dpkg", "/var/cache/apt", "/etc/alternatives")
    d~append(x)
  end
  return d
::method files
  f = self~files:super
  f["/etc/os-release"] = 'PRETTY_NAME="Debian GNU/Linux 12 (bookworm)"' || "0a"x || "ID=debian" || "0a"x
  f["/etc/debian_version"] = "12.8" || "0a"x
  f["/etc/apt/sources.list"] = "deb http://deb.debian.org/debian bookworm main" || "0a"x
  return f

::class VirtualFsLayoutSUSE subclass VirtualFsLayout public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::constant osName "openSUSE Leap 15.6"
::method dirs
  d = self~dirs:super
  do x over .array~of("/etc/zypp", "/etc/zypp/repos.d", "/var/lib/rpm", "/var/cache/zypp", "/.snapshots")
    d~append(x)
  end
  return d
::method files
  f = self~files:super
  f["/etc/os-release"] = 'PRETTY_NAME="openSUSE Leap 15.6"' || "0a"x || 'ID="opensuse-leap"' || "0a"x
  f["/etc/zypp/repos.d/repo-oss.repo"] = "[repo-oss]" || "0a"x || "enabled=1" || "0a"x
  return f

/* ------------------------------------------------------------------ systems */
::class ShellSystem public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-22"
::constant name "linux"
::constant catalogueFile ""
::constant firewallTool ""
::constant pythonBare 0
::constant pep668 1
::attribute commandSet

::method init
  expose commandSet
  commandSet = .directory~new
  do pair over self~shared
    commandSet[pair[1]] = pair[2]
  end
  t = self~smallTools; do k = 1 to t~items by 2; commandSet[t[k]] = t[k + 1]; end
  do pair over self~platform
    commandSet[pair[1]] = pair[2]
  end

/* the small tools of GNU (ShellSmall.cls): name, class, name, class ...; macOS and AIX have others of these names */
::method smallTools
  return .SmallTool~table~~appendAll(.VarTool~table)~~appendAll(.array~of("ls", .CmdLsGnu))~~appendAll(.array~of("date", .CmdDate))

::method layoutClass
  return .VirtualFsLayout

::method basePackages
  return ""

/* where the package catalogues live: SLAM_PKGDB, else pkgdb next to this file */
::method catalogueDir class
  d = value("SLAM_PKGDB", , "ENVIRONMENT")
  if d == "" then d = filespec("location", .context~package~name) || "pkgdb"
  return d~strip("T", "/")

::method hasData class
  use strict arg w
  if w~packages == .nil then return .false
  return w~packages~catalogue \== .nil

/* a fresh VirtualPackageDb for a new world: catalogue shared, base set resolved once */
::method packageDb
  expose baseCache
  f = self~catalogueFile
  if f == "" then return .VirtualPackageDb~new(.nil)
  path = .ShellSystem~catalogueDir || "/" || f
  if \.ShellSystem~fileExists(path) then return .VirtualPackageDb~new(.nil)
  cat = .VirtualPackageCatalogue~load(path)
  base = .ShellSystem~baseFor(self~name)
  if base == .nil then do
    db = .VirtualPackageDb~new(cat, self~basePackages~space(1)~makeArray(" "))
    .ShellSystem~baseFor(self~name, db~installed)
    return db
  end
  db = .VirtualPackageDb~new(.nil)
  db~setTo(cat, base~copy)
  return db

::method baseFor class
  expose bases
  use strict arg name, installed = .nil
  if \var("bases") then bases = .directory~new
  if installed \== .nil then do; bases[name] = installed; return installed; end
  return bases~at(name)

::method fileExists class
  use strict arg path
  return stream(path, "c", "query exists") \== ""

::method layout
  use strict arg world
  self~layoutClass~new~build(world)

/* what every system has: bash and its builtins, coreutils, systemd */
::method shared
  t = .array~new
  t~append(.array~of("true", .CmdTrue)); t~append(.array~of("false", .CmdFalse))
  t~append(.array~of(":", .CmdColon)); t~append(.array~of("echo", .CmdEcho))
  t~append(.array~of("printf", .CmdPrintf)); t~append(.array~of("test", .CmdTest))
  t~append(.array~of("[", .CmdTest)); t~append(.array~of("cd", .CmdCd))
  t~append(.array~of("pwd", .CmdPwd)); t~append(.array~of("command", .CmdCommand))
  t~append(.array~of("type", .CmdType)); t~append(.array~of("help", .CmdHelp))
  t~append(.array~of("read", .CmdRead)); t~append(.array~of("export", .CmdExport))
  t~append(.array~of("unset", .CmdUnset)); t~append(.array~of("kill", .CmdKill))
  t~append(.array~of("set", .CmdSet)); t~append(.array~of("exit", .CmdExit))
  t~append(.array~of("readlink", .CmdReadlink)); t~append(.array~of("realpath", .CmdReadlink))
  t~append(.array~of("declare", .CmdDeclare)); t~append(.array~of("typeset", .CmdDeclare))
  t~append(.array~of("mapfile", .CmdMapfile)); t~append(.array~of("readarray", .CmdMapfile))
  t~append(.array~of("shopt", .CmdShopt))
  t~append(.array~of("jobs", .CmdJobs)); t~append(.array~of("wait", .CmdWait)); t~append(.array~of("break", .CmdBreak)); t~append(.array~of("continue", .CmdBreak)); t~append(.array~of("shift", .CmdShift))
  t~append(.array~of("expr", .CmdExpr)); t~append(.array~of("tee", .CmdTee)); t~append(.array~of("let", .CmdLet)); t~append(.array~of("eval", .CmdEval))
  t~append(.array~of("source", .CmdSource)); t~append(.array~of(".", .CmdSource))
  t~append(.array~of("cat", .CmdCat)); t~append(.array~of("less", .CmdLess))
  t~append(.array~of("more", .CmdLess)); t~append(.array~of("head", .CmdHead))
  t~append(.array~of("tail", .CmdTail)); t~append(.array~of("sort", .CmdSort))
  t~append(.array~of("uniq", .CmdUniq)); t~append(.array~of("wc", .CmdWc))
  t~append(.array~of("grep", .CmdGrep)); t~append(.array~of("cut", .CmdCut))
  t~append(.array~of("tr", .CmdTr)); t~append(.array~of("sed", .CmdSed))
  t~append(.array~of("awk", .CmdAwk)); t~append(.array~of("basename", .CmdBasename))
  t~append(.array~of("dirname", .CmdDirname)); t~append(.array~of("ls", .CmdLs))
  t~append(.array~of("stat", .CmdStat)); t~append(.array~of("du", .CmdDu))
  t~append(.array~of("file", .CmdFile)); t~append(.array~of("find", .CmdFind))
  t~append(.array~of("xargs", .CmdXargs)); t~append(.array~of("mkdir", .CmdMkdir))
  t~append(.array~of("touch", .CmdTouch)); t~append(.array~of("cp", .CmdCp))
  t~append(.array~of("mv", .CmdMv)); t~append(.array~of("ln", .CmdLn))
  t~append(.array~of("rm", .CmdRm)); t~append(.array~of("rmdir", .CmdRmdir)); t~append(.array~of("chmod", .CmdChmod))
  t~append(.array~of("chown", .CmdChown)); t~append(.array~of("chgrp", .CmdChgrp))
  t~append(.array~of("curl", .CmdCurl)); t~append(.array~of("wget", .CmdWget))
  t~append(.array~of("sh", .CmdSh)); t~append(.array~of("bash", .CmdSh))
  t~append(.array~of("dd", .CmdDd)); t~append(.array~of("systemctl", .CmdSystemctl))
  t~append(.array~of("journalctl", .CmdJournalctl))
  t~append(.array~of("sha256sum", .CmdSha256sum)); t~append(.array~of("sha512sum", .CmdSha512sum))
  t~append(.array~of("md5sum", .CmdMd5sum))
  t~append(.array~of("whoami", .CmdWhoami)); t~append(.array~of("which", .CmdWhich))
  t~append(.array~of("df", .CmdDf)); t~append(.array~of("sleep", .CmdSleep))
  return t

/* Commands that are not modelled. everywhere: every Linux here has them in
   /usr/bin (coreutils, util-linux, procps, iputils, tar, gzip; checked with
   the package lists by tests/test_honest.rex). some: a usual system has them,
   but not each one, or not in /usr/bin. */
::method everywhere
  return "b2sum base32 base64 chcon cksum comm csplit date dir dircolors env expand expr factor fmt fold groups hostid id install join link logname mkfifo mknod mktemp nice nl nohup nproc numfmt od paste pathchk pr printenv ptx rmdir runcon seq sha1sum sha224sum sha384sum shred shuf split stdbuf stty sum sync tac tee timeout truncate tsort tty uname unexpand unlink vdir yes",
    "dmesg flock lscpu mount mountpoint nsenter setsid su taskset umount unshare whereis free pgrep pkill pmap ps top vmstat w watch ping tar gzip gunzip zcat"
::method some
  return "vi nano ssh scp sftp ssh-keygen ssh-copy-id ssh-agent ssh-add ip ss hostname hostnamectl timedatectl loginctl localectl uptime lsblk blkid fdisk hexdump man diff cmp column rev crontab perl xz bzip2 useradd usermod userdel groupadd groupdel passwd chage sysctl modprobe lsmod insmod reboot shutdown poweroff halt getent locale tput clear openssl visudo who users last service history"

/* a command that a real system of this kind has, or usually has */
::method knows
  use strict arg name
  return wordpos(name, self~everywhere self~some) > 0

/* builtins of the shell that are files as well */
::method builtinFiles
  return "echo printf test [ pwd kill true false"

/* the path of a command; "" when it is not there; "?" when it depends on the system */
::method whereIs
  expose commandSet
  use strict arg name
  cls = commandSet~at(name)
  if cls \== .nil then do
    if cls~does == "shell_builtin", wordpos(name, self~builtinFiles) = 0 then return ""
    return self~pathOf(name)
  end
  if wordpos(name, self~everywhere) > 0 then return self~pathOf(name)
  if wordpos(name, self~some) > 0 then return "?"
  return ""

/* where a command lives on this system: "/usr/bin/NAME" unless a system says */
::method pathOf
  use strict arg name
  return "/usr/bin/" || name

/* what only this platform has: the subclasses add their own */
::method platform
  return .array~new

::method commands
  expose commandSet
  return commandSet

/* the first command that can do it: Directory name, cls, template; or .nil */
::method findCommand
  use strict arg capability
  all = self~findCommands(capability)
  if all~items = 0 then return .nil
  return all[1]

::method findCommands
  expose commandSet
  use strict arg capability
  out = .array~new
  do name over .ShellSystem~sortNames(commandSet~allIndexes)
    cls = commandSet[name]
    do pair over cls~can~makeArray(" ")
      if pair == "" then iterate
      parse var pair cap "=" template
      if cap \== capability then iterate
      if template~word(1)~changestr("+", " ")~word(1) \== name then iterate
      d = .directory~new
      d["name"] = name; d["cls"] = cls; d["template"] = template~changestr("+", " ")
      out~append(d)
    end
  end
  return out

::method sortNames class
  use strict arg names
  a = names~makeArray
  do i = 2 to a~items
    v = a[i]; j = i - 1
    do while j >= 1
      if \(a[j] >> v) then leave
      a[j + 1] = a[j]; j = j - 1
    end
    a[j + 1] = v
  end
  return a

/* ------------------------------------------------------------------ admin tools */
/* A tool whose effect is decided by its verb: ::constant verbs lists
   verb=read or verb=modify. The verb is the first operand, or the first
   option that is listed. Every call is recorded as an effect. */
::class VerbCommand subclass ShellCommand public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::constant does "admin_tool"
::constant verbs ""
::constant effectKind "admin"
::constant valued ""

::method classify
  use strict arg argv
  p = self~options(argv, self~valued)
  table = .directory~new
  do pair over self~verbs~makeArray(" ")
    if pair == "" then iterate
    parse var pair v "=" c
    table[v] = c
  end
  verb = ""
  do i = 2 to argv~items
    a = argv[i]
    if table~hasIndex(a) then do; verb = a; leave; end
    if a~left(1) == "-", a~left(2) \== "--", a~length > 2 then do
      /* -ql, -qi: try the two-letter head */
      if table~hasIndex(a~left(2)) then do; verb = a~left(2); leave; end
    end
  end
  if verb == "" then do
    if p["ops"]~items > 0 then verb = p["ops"][1]
    else verb = "*"
  end
  cls = table~at(verb)
  if cls == .nil then cls = table~at("*")
  r = .directory~new; r["verb"] = verb; r["class"] = cls; r["ops"] = p["ops"]; r["opts"] = p["opts"]
  return r

::method run
  use strict arg exec, argv, io
  w = exec~world
  r = self~classify(argv)
  if r["class"] == .nil then do
    self~err(io, argv[1] || ": unknown command '" || r["verb"] || "'"); return 1
  end
  d = .directory~new
  d["tool"] = argv[1]; d["verb"] = r["verb"]; d["class"] = r["class"]
  d["operands"] = r["ops"]~makeString("L", " ")
  w~effect(self~effectKind, d)
  return self~act(exec, argv, io, r)

/* the platform tool's own output; subclasses refine */
::method act
  use strict arg exec, argv, io, r
  if self~stubbed(exec, argv, "tool") then do
    self~out(io, argv[1] r["verb"] r["ops"]~makeString("L", " ") || "0a"x); return 0
  end
  return self~notModelled(exec, argv, io, "tool")

/* for the decision engine, which compares what commands ask for: noted, and
   the old answer with status 0 stays */
::method stubbed
  use strict arg exec, argv, kind
  w = exec~world
  if \w~stubsSucceed then return .false
  w~notes~append(.array~of(kind, argv~makeString("L", " ")))
  return .true

::class CmdSystemctl subclass VerbCommand public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::constant does "service_manager"
::constant effectKind "service"
::constant verbs "status=read is-active=read is-enabled=read show=read cat=read list-units=read is-failed=read start=modify stop=modify restart=modify reload=modify enable=modify disable=modify mask=modify unmask=modify kill=modify"
::constant can "service_status=systemctl+status+UNIT service_active=systemctl+is-active+UNIT service_stop=systemctl+stop+UNIT service_start=systemctl+start+UNIT service_restart=systemctl+restart+UNIT service_enable=systemctl+enable+UNIT service_disable=systemctl+disable+UNIT service_enabled=systemctl+is-enabled+UNIT"
::method act
  use strict arg exec, argv, io, r
  w = exec~world
  verb = r["verb"]
  st = 0
  do unit over r["ops"]
    if unit == verb then iterate
    u = unit
    if u~pos(".") = 0 then u = u || ".service"
    s = w~services~at(u)
    if s == .nil then do
      self~err(io, "Unit " || u || " could not be found."); st = 4; iterate
    end
    select
      when verb == "status" then self~out(io, "* " || u || " - " || u || "0a"x || "     Active: " || s["active"] || "0a"x)
      when verb == "is-active" then do
        self~out(io, s["active"] || "0a"x)
        if s["active"] \== "active" then st = 3
      end
      when verb == "is-enabled" then self~out(io, s["enabled"] || "0a"x)
      when wordpos(verb, "start restart reload stop kill") > 0 then do
        if verb == "stop" | verb == "kill" then s["active"] = "inactive"; else s["active"] = "active"
        /* on a machine with a network card the unit may be a server of this package (nginx) */
        if w~net \== .nil then if w~net~hasMethod("UNITCHANGED") then st = max(st, w~net~unitChanged(exec, io, u, verb))
      end
      when verb == "enable" then s["enabled"] = "enabled"
      when verb == "disable" then s["enabled"] = "disabled"
      when verb == "mask" then s["enabled"] = "masked"
      otherwise nop
    end
  end
  return st

::class CmdJournalctl subclass VerbCommand public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::constant does "log_viewer"
::constant effectKind "journal"
::constant valued "u n p S U t"
::constant verbs "*=read"
::constant can "service_logs=journalctl+-u+UNIT follow_service_logs=journalctl+-f+-u+UNIT kernel_logs=journalctl+-k"
::method run
  use strict arg exec, argv, io
  w = exec~world
  p = self~options(argv, self~valued)
  o = p["opts"]
  d = .directory~new
  d["tool"] = "journalctl"
  keys = ""
  do k over .ShellSystem~sortNames(o~allIndexes)
    v = o[k]; if v == 1 then v = ""
    keys = keys k || v
  end
  d["verb"] = keys~strip; d["class"] = "read"; d["operands"] = p["ops"]~makeString("L", " ")
  w~effect("journal", d)
  unit = o~at("u")
  if unit \== .nil then self~out(io, "-- Logs for " || unit || " --" || "0a"x)
  else if o~hasIndex("k") then self~out(io, "-- Kernel log --" || "0a"x)
  else self~out(io, "-- Journal --" || "0a"x)
  return 0

::class PackageCommand subclass VerbCommand public
::constant module_version "0.1-dev75"
::constant module_lastChanged "2026-12-21"
::constant does "package_manager"
::constant effectKind "package"

