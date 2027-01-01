/* ShellAix.cls -- the virtual AIX machine, and PASE for i as a kind of it.
 * Architecture: Tom Dyer (an AIX machine as a virtual PC; PASE pulls it together
 *   with AlchemyOS4 and the ppc64 chip of oorexx_asm_machine).
 * Coding: Claude (Fable 5.2), 2026-12-29.
 *
 * What it models, and where each fact comes from. No AIX and no IBM i were at
 * hand: nothing here was compared with a real one.
 *  - The shell of AIX is the Korn shell: /usr/bin/ksh is ksh88, and /usr/bin/sh
 *    is the same program (AIX 7.3 Commands Reference, ksh and sh). There is no
 *    bash in the base system. The dialect "ksh" lives in ShellExec.
 *  - echo of the Korn shell reads backslash escapes; print is its own builtin
 *    (-n no new line, -r no escapes, -u2 to standard error); whence names a
 *    command (ksh in the Commands Reference).
 *  - The System Resource Controller instead of systemd: lssrc -a, -s NAME,
 *    -g GROUP; startsrc -s; stopsrc -s (lssrc, startsrc, stopsrc).
 *  - oslevel, oslevel -s, oslevel -r; uname with -s -n -r -v -m -p -a: on AIX
 *    -v is the version and -r the release (uname). lslpp -l, -L (lslpp).
 *  - PASE for i (IBM i 7.5, "IBM PASE for i" in the IBM i documentation): the
 *    AIX runtime of IBM i. Its root is the integrated file system; its own
 *    files are under /QOpenSys; uname -s says OS400; there is no System
 *    Resource Controller. The commands system and qsh belong to IBM i: they
 *    come through the program door from the platform, not from here.
 *  - Ours: the machine identifier, the list of file sets and of subsystems,
 *    the service pack of oslevel -s. They are of the right form, and of no
 *    real machine.
 */
::requires "ShellDistros.cls"

/* ------------------------------------------------------------------ layout */
::class VirtualFsLayoutAix subclass VirtualFsLayout public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::constant osName "AIX"
::method dirs
  return .array~of("/usr", "/usr/bin", "/usr/sbin", "/usr/lib", "/usr/ccs", "/usr/ccs/bin", "/usr/lpp", "/usr/ucb", "/usr/local", -
    "/etc", "/etc/security", "/sbin", "/home", "/home/user", "/tmp", "/var", "/var/adm", "/var/adm/ras", "/var/spool", -
    "/opt", "/opt/freeware", "/opt/freeware/bin", "/proc", "/audit", "/admin", "/lpp")
::method files
  f = .directory~new; nl = "0a"x
  f["/etc/shells"] = "/bin/csh" || nl || "/bin/ksh" || nl || "/bin/psh" || nl || "/bin/tsh" || nl || "/bin/bsh" || nl || "/usr/bin/csh" || nl || "/usr/bin/ksh" || nl || "/usr/bin/psh" || nl || "/usr/bin/tsh" || nl || "/usr/bin/bsh" || nl || "/usr/bin/ksh93" || nl
  f["/etc/environment"] = "PATH=/usr/bin:/etc:/usr/sbin:/usr/ucb:/usr/bin/X11:/sbin" || nl || "TZ=UTC" || nl || "LANG=C" || nl
  return f
::method build
  use strict arg world
  self~build:super(world)
  world~link("/bin", "/usr/bin")              /* on AIX /bin is a link to /usr/bin */

::class VirtualFsLayoutPase subclass VirtualFsLayout public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::constant osName "PASE for i"
::method dirs
  return .array~of("/QOpenSys", "/QOpenSys/usr", "/QOpenSys/usr/bin", "/QOpenSys/usr/sbin", "/QOpenSys/usr/lib", "/QOpenSys/usr/ccs", "/QOpenSys/usr/ccs/bin", -
    "/QOpenSys/etc", "/QOpenSys/var", "/QOpenSys/pkgs", "/QOpenSys/pkgs/bin", "/QOpenSys/pkgs/lib", "/QOpenSys/QIBM", "/QOpenSys/QIBM/ProdData", "/QOpenSys/QIBM/UserData", -
    "/QIBM", "/QIBM/ProdData", "/QIBM/UserData", "/QSYS.LIB", "/QDLS", "/QOPT", "/home", "/tmp", "/etc", "/var", "/usr", "/usr/bin", "/usr/sbin", "/usr/lib", "/usr/ccs", "/usr/ccs/bin", "/dev")
::method files
  return .directory~new

/* ------------------------------------------------------------------ AIX */
::class AIX subclass ShellSystem public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::constant name "AIX"
::constant shell "ksh"
::constant catalogueFile ""
::constant pythonBare 0
::constant version 7
::constant release 3
::constant level "7.3.0.0"
::constant servicePack "7300-02-01-2346"
::constant machine "00F9C1964C00"

::method smallTools; return .array~new          /* those of GNU are not its own */
::method init
  self~init:super
  /* no systemd, no bash and no Linux package manager on AIX */
  do c over .array~of("systemctl", "journalctl", "bash", "apt", "apt-get", "dpkg", "zypper", "dnf", "yum", "pacman", "shopt", "mapfile", "readarray")
    self~commands~remove(c)
  end

::method layoutClass
  return .VirtualFsLayoutAix

::method layout
  use strict arg world
  self~layout:super(world)
  world~shell = "ksh"
  world~env["HOME"] = "/home/user"; world~env["SHELL"] = "/usr/bin/ksh"; world~env["LOGNAME"] = world~user
  world~env["PATH"] = "/usr/bin:/etc:/usr/sbin:/usr/ucb:/home/user/bin:/usr/bin/X11:/sbin:."
  world~cwd = "/home/user"
  if world~programs == .nil then world~programs = .ShellProgramDoor~new
  do s over self~subsystems
    parse var s name group state
    u = .directory~new; u["active"] = (state == "active"); u["enabled"] = .true; u["group"] = group
    if world~services~at(name) == .nil then world~services[name] = u
  end

/* subsystem, group, state: ours, of the usual kind */
::method subsystems
  return .array~of("syslogd ras active", "sendmail mail active", "portmap portmap active", "inetd tcpip active", "snmpd tcpip active", "sshd ssh active", "xntpd tcpip inoperative", "named tcpip inoperative", "cron none active", "qdaemon spooler active", "writesrv spooler active")

/* file set, level, text: ours, of the usual kind */
::method fileSets
  return .array~of("bos.rte 7.3.2.0 Base Operating System Runtime", "bos.rte.shell 7.3.2.0 Shells (bsh, ksh, csh)", "bos.rte.commands 7.3.2.0 Commands", "bos.rte.libc 7.3.2.0 libc Library", -
    "bos.net.tcp.client_core 7.3.2.0 TCP/IP Client Core Support", "bos.mp64 7.3.2.0 Base Operating System 64-bit Multiprocessor Runtime", "bos.adt.include 7.3.2.0 Base Application Development Include Files", "openssh.base.server 9.2.112.2400 Open Secure Shell Server")

::method platform
  t = .array~new
  t~append(.array~of("ksh", .CmdSh)); t~append(.array~of("print", .CmdPrintKsh)); t~append(.array~of("whence", .CmdWhence))
  t~append(.array~of("oslevel", .CmdOslevel)); t~append(.array~of("uname", .CmdUnameAix)); t~append(.array~of("lslpp", .CmdLslpp))
  t~append(.array~of("lssrc", .CmdLssrc)); t~append(.array~of("startsrc", .CmdStartsrc)); t~append(.array~of("stopsrc", .CmdStopsrc))
  return t

/* not modelled, and on every AIX in /usr/bin or /usr/sbin */
::method everywhere
  return "bsh csh psh tsh ksh93 date env expr id install join link logname nice nl nohup od paste pr printenv rmdir sum tee tty unlink who cksum comm fold fmt ps topas w ping tar compress uncompress zcat diff cmp man hostname uptime mount umount vi ed ex errpt lsattr lsdev lscfg lspv lsvg lslv lsfs lsuser mkuser rmuser chuser lsgroup installp instfix smit smitty mksysb bootlist prtconf nmon svmon vmstat iostat netstat ifconfig entstat no lparstat chdev mkdev rmdev crontab at awk nawk pax cpio bc dc"
::method some
  return "ssh scp sftp ssh-keygen rpm dnf yum bash perl python3 gzip gunzip sudo curl wget git xlc xlC cc gcc make"

::method pathOf
  use strict arg name
  if wordpos(name, "lssrc startsrc stopsrc installp lsattr lsdev lscfg lspv lsvg lslv lsfs lsuser mkuser rmuser chuser lsgroup mksysb bootlist prtconf errpt mount umount ifconfig no chdev mkdev rmdev netstat entstat") > 0 then return "/usr/sbin/" || name
  if wordpos(name, "ssh scp sftp ssh-keygen") > 0 then return "/usr/bin/" || name
  if wordpos(name, "rpm dnf yum bash perl python3 gzip gunzip sudo curl wget git gcc make") > 0 then return "/opt/freeware/bin/" || name
  return "/usr/bin/" || name

/* what uname answers */
::method unameOf
  use strict arg letter, world
  select case letter
    when "s" then return "AIX"
    when "n" then return self~hostOf(world)
    when "r" then return self~release
    when "v" then return self~version
    when "m" then return self~machine
    when "p" then return "powerpc"
    otherwise return ""
  end
::method hostOf
  use strict arg world
  h = world~env~at("HOSTNAME"); if h == .nil then h = "aix1"
  return h

/* ------------------------------------------------------------------ PASE for i */
::class PaseForI subclass AIX public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::constant name "PASE"
::constant version 7
::constant release 5
::constant level "7.2.0.0"
::constant servicePack "7200-05-07-2346"
::method init
  self~init:super
  do c over .array~of("lssrc", "startsrc", "stopsrc", "lslpp")       /* no System Resource Controller and no installp in PASE */
    self~commands~remove(c)
  end
::method layoutClass
  return .VirtualFsLayoutPase
::method layout
  use strict arg world
  self~layout:super(world)
  world~env["SHELL"] = "/QOpenSys/usr/bin/sh"
  world~env["PATH"] = "/QOpenSys/usr/bin:/usr/ccs/bin:/QOpenSys/usr/bin/X11:/usr/sbin:.:/usr/bin"
  world~env["PASE_PATH"] = world~env["PATH"]; world~env["QIBM_MULTI_THREADED"] = "N"
  do s over self~subsystems; parse var s name .; world~services~remove(name); end
::method subsystems
  return .array~new
::method everywhere
  return "system bsh csh date env expr id join logname nice nl nohup od paste pr printenv rmdir sum tee tty who cksum comm fold fmt ps w tar compress uncompress zcat diff cmp hostname vi ed ex awk nawk pax cpio bc dc"      /* system carries out a CL command: IBM i answers it through the program door */
::method some
  return "ssh scp sftp ssh-keygen rpm yum bash perl python3 gzip gunzip curl wget git gcc make db2 qsh"
::method pathOf
  use strict arg name
  if wordpos(name, "rpm yum bash perl python3 gzip gunzip curl wget git gcc make") > 0 then return "/QOpenSys/pkgs/bin/" || name
  return "/QOpenSys/usr/bin/" || name
::method unameOf
  use strict arg letter, world
  if letter == "s" then return "OS400"
  return self~unameOf:super(letter, world)
::method hostOf
  use strict arg world
  h = world~env~at("HOSTNAME"); if h == .nil then h = "as400"
  return h

/* ------------------------------------------------------------------ the program door */
/* A command with a slash in its name is a file. A text is a script, and its first
   line may name the interpreter. A program for a processor needs a processor: a
   subclass that has one answers binary (the AS/400 platform plugs in the ppc64
   chip of oorexx_asm_machine). */
::class ShellProgramDoor public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::method answers
  use strict arg world, name
  return name~pos("/") > 0
::method kindOf class                      /* elf, xcoff, pe (a program of Windows or of .NET), macho, script */
  use strict arg data
  if data~left(4) == "7F454C46"x then return "elf"
  if data~left(2) == "MZ" then return "pe"
  if wordpos(data~left(4)~c2x, "FEEDFACE FEEDFACF CEFAEDFE CFFAEDFE CAFEBABE") > 0 then return "macho"
  if data~left(2) == "01DF"x | data~left(2) == "01F7"x then return "xcoff"      /* XCOFF32 and XCOFF64 of AIX */
  return "script"
::method run
  use strict arg exec, argv, io
  w = exec~world; n = w~node(argv[1]); who = exec~class~shellName(w~shell)
  if n == .nil then do
    /* the path of a command that the system has, and that is no file here: /usr/bin/ls is ls */
    b = .ShellPath~baseOf(argv[1]); p = w~system~pathOf(b)
    if (w~system~commands~at(b) \== .nil | w~system~knows(b)) & (p == w~abs(argv[1]) | wordpos(.ShellPath~parentOf(w~abs(argv[1])), "/usr/bin /bin /usr/sbin /QOpenSys/usr/bin") > 0) then do
      a = argv~copy; a[1] = b; if b == "sh" | b == "ksh" then return w~system~commands~at(b)~new~run(exec, argv, io)
      return .ShellCommands~run(exec, a, io)
    end
    io[2]~write(who || ": " || argv[1] || ":  not found." || "0a"x); return 127
  end
  if n["type"] == "d" then do; io[2]~write(who || ": " || argv[1] || ": cannot execute" || "0a"x); return 126; end
  if n["mode"]~right(3)~verify("1357", "M") = 0 then do; io[2]~write(who || ": " || argv[1] || ": cannot execute" || "0a"x); return 126; end
  kind = self~class~kindOf(n["data"])
  if kind \== "script" then return self~binary(exec, argv, io, n, kind)
  script = n["data"]; shell = "sh"
  if script~left(2) == "#!" then do; parse var script "#!" line "0a"x .; shell = .ShellPath~baseOf(line~word(1)); if shell == "env" then shell = line~word(2); end
  cls = w~system~commands~at(shell)
  if cls \== .CmdSh then do; io[2]~write(who || ": " || argv[1] || ": the interpreter" shell "is not modelled here; nothing was done" || "0a"x); w~notes~append(.array~of("tool", argv~makeString("L", " "))); return 126; end
  /* the shell of the first line runs the file; the words after it are the script's $1 $2 ... (the shell command sets and restores them) */
  a = .array~of(shell, argv[1]); do i = 2 to argv~items; a~append(argv[i]); end
  return cls~new~run(exec, a, io)
::method binary
  use strict arg exec, argv, io, node, kind
  w = exec~world
  /* a program of another system: bash of Linux and zsh of a Mac refuse it, and these are their words. (What the Korn shell
     of AIX says is not known to this model, so there the plain sentence below stays.) */
  own = "elf"; if w~distro == "macos" then own = "macho"
  sh = exec~class~shellName(w~shell)
  if kind \== own & w~distro \== "aix" & w~distro \== "pase" & (sh == "bash" | sh == "zsh") then do
    if sh == "zsh" then io[2]~write("zsh: exec format error: " || argv[1] || "0a"x)
    else io[2]~write("bash: " || argv[1] || ": cannot execute binary file: Exec format error" || "0a"x)
    return 126
  end
  w~notes~append(.array~of("tool", argv~makeString("L", " ")))
  io[2]~write(exec~class~shellName(w~shell) || ": " || argv[1] || ": a program for a processor (" || kind || "), and no processor is plugged into this machine; nothing was done" || "0a"x)
  return 126

/* ------------------------------------------------------------------ commands */
/* print [-nr] [-u2] [--] words: the Korn shell's own echo */
::class CmdPrintKsh subclass ShellCommand public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  nl = .true; esc = .true; to = 1; i = 2
  do while i <= argv~items
    a = argv[i]
    if a == "--" | a == "-" then do; i += 1; leave; end
    if a~left(1) \== "-" then leave
    if a~left(2) == "-u" then do; u = a~substr(3); if u == "" then do; i += 1; u = argv[i]; end
      if u \== 1 & u \== 2 then do; self~err(io, "print: -u" || u || ": only the units 1 and 2 are modelled"); return 1; end; to = u; i += 1; iterate; end
    if a~substr(2)~verify("nrR") > 0 then do; self~err(io, "ksh: print: " || a || ": this option is not modelled"); return 1; end
    if a~pos("n") > 0 then nl = .false
    if a~caselessPos("r") > 0 then esc = .false
    i += 1
  end
  s = ""; do k = i to argv~items; s = s || argv[k]; if k < argv~items then s = s || " "; end
  if esc then s = .CmdPrintf~escapes(s)
  if nl then s = s || "0a"x
  io[to]~write(s)
  return 0

/* whence [-v] name ... */
::class CmdWhence subclass ShellCommand public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::constant does "shell_builtin"
::method run
  use strict arg exec, argv, io
  w = exec~world; v = .false; st = 0; i = 2
  if argv[2] == "-v" then do; v = .true; i = 3; end
  do k = i to argv~items
    name = argv[k]; cls = w~system~commands~at(name); path = ""
    if cls \== .nil then if cls~does == "shell_builtin" then do; if v then self~out(io, name "is a shell builtin" || "0a"x); else self~out(io, name || "0a"x); iterate; end
    if cls \== .nil then path = w~system~pathOf(name); else if w~system~knows(name) then path = w~system~pathOf(name)
    if name~pos("/") > 0 then if w~isFile(name) then path = w~abs(name)
    if path == "" | path == "?" then do; if v then self~out(io, name "not found" || "0a"x); st = 1; iterate; end
    if v then self~out(io, name "is" path || "0a"x); else self~out(io, path || "0a"x)
  end
  return st

/* oslevel [-s | -r] */
::class CmdOslevel subclass ShellCommand public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::constant does "system_report"
::method run
  use strict arg exec, argv, io
  s = exec~world~system
  select
    when argv~items = 1 then self~out(io, s~level || "0a"x)
    when argv[2] == "-s" then self~out(io, s~servicePack || "0a"x)
    when argv[2] == "-r" then self~out(io, s~servicePack~left(7) || "0a"x)
    otherwise return self~notModelled(exec, argv, io, "command")
  end
  return 0

/* uname [-snrvmpa]: on AIX -v is the version and -r the release */
::class CmdUnameAix subclass ShellCommand public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::constant does "system_report"
::method run
  use strict arg exec, argv, io
  w = exec~world; letters = ""
  do i = 2 to argv~items
    a = argv[i]; if a~left(1) \== "-" | a~substr(2)~verify("snrvmpa") > 0 then return self~notModelled(exec, argv, io, "command")
    letters = letters || a~substr(2)
  end
  if letters == "" then letters = "s"
  if letters~pos("a") > 0 then letters = "snrvm"
  out = ""
  do l over .array~of("s", "n", "r", "v", "m", "p"); if letters~pos(l) > 0 then out = out w~system~unameOf(l, w); end
  self~out(io, out~strip || "0a"x)
  return 0

/* lslpp -l [fileset] and lslpp -L [fileset] */
::class CmdLslpp subclass ShellCommand public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::constant does "package_report"
::method run
  use strict arg exec, argv, io
  if argv~items < 2 | wordpos(argv[2], "-l -L") = 0 then return self~notModelled(exec, argv, io, "command")
  want = ""; if argv~items > 2 then want = argv[3]
  rows = .array~new
  do f over exec~world~system~fileSets
    parse var f name level text
    if want \== "" then do; if want~right(1) == "*" then do; if \name~abbrev(want~strip("T", "*")) then iterate; end; else if name \== want then iterate; end
    rows~append(.array~of(name, level, text))
  end
  if rows~items = 0 then do; self~err(io, "lslpp: 0504-132  Fileset" want "not installed."); return 1; end
  nl = "0a"x
  self~out(io, "  Fileset                      Level  State      Description" || nl || "  " || copies("-", 76) || nl || "Path: /usr/lib/objrepos" || nl)
  do r over rows; self~out(io, "  " || r[1]~left(max(27, r[1]~length)) r[2]~right(max(9, r[2]~length)) " COMMITTED " r[3] || nl); end
  return 0

/* lssrc -a | -s subsystem | -g group */
::class CmdLssrc subclass ShellCommand public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::constant does "service_report"
::method run
  use strict arg exec, argv, io
  w = exec~world; mode = ""; want = ""
  if argv~items >= 2 then mode = argv[2]
  if argv~items >= 3 then want = argv[3]
  if wordpos(mode, "-a -s -g") = 0 | (mode \== "-a" & want == "") then return self~notModelled(exec, argv, io, "command")
  rows = .array~new
  do name over w~services~allIndexes~sort
    u = w~services[name]; g = u~at("group"); if g == .nil then g = ""; if g == "none" then g = ""
    if mode == "-s" & name \== want then iterate
    if mode == "-g" & g \== want then iterate
    rows~append(.array~of(name, g, u["active"]))
  end
  if rows~items = 0 then do
    if mode == "-s" then self~err(io, "0513-085 The" want "Subsystem is not on file."); else self~err(io, "0513-086 The" want "Group is not on file.")
    return 1
  end
  nl = "0a"x; self~out(io, "Subsystem         Group            PID          Status " || nl)
  do r over rows
    if r[3] then self~out(io, " " || r[1]~left(17) r[2]~left(16) .CmdLssrc~pidOf(r[1])~left(12) "active" || nl)
    else self~out(io, " " || r[1]~left(17) r[2]~left(16) copies(" ", 12) "inoperative" || nl)
  end
  return 0
::method pidOf class                       /* a number that stays the same for a name */
  use strict arg name
  n = 0; do i = 1 to name~length; n = (n * 31 + name~subChar(i)~c2d) // 9000000; end
  return 2000000 + n * 2

/* startsrc -s subsystem */
::class CmdStartsrc subclass ShellCommand public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::constant does "service_control"
::method run
  use strict arg exec, argv, io
  w = exec~world
  if argv~items \= 3 | argv[2] \== "-s" then return self~notModelled(exec, argv, io, "command")
  u = w~services~at(argv[3])
  if u == .nil then do; self~err(io, "0513-085 The" argv[3] "Subsystem is not on file."); return 1; end
  if w~user \== "root" then do; self~err(io, "0513-006 The System Resource Controller is experiencing problems with its socket communications. You must be root user to start a subsystem."); return 1; end
  if u["active"] then do; self~err(io, "0513-029 The" argv[3] "Subsystem is already active." || "0a"x || "Multiple instances are not supported."); return 1; end
  u["active"] = .true; w~effect("service", "start" argv[3])
  self~out(io, "0513-059 The" argv[3] "Subsystem has been started. Subsystem PID is" .CmdLssrc~pidOf(argv[3]) || "." || "0a"x)
  return 0

/* stopsrc -s subsystem */
::class CmdStopsrc subclass ShellCommand public
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::constant does "service_control"
::method run
  use strict arg exec, argv, io
  w = exec~world
  if argv~items \= 3 | argv[2] \== "-s" then return self~notModelled(exec, argv, io, "command")
  u = w~services~at(argv[3])
  if u == .nil then do; self~err(io, "0513-085 The" argv[3] "Subsystem is not on file."); return 1; end
  if w~user \== "root" then do; self~err(io, "0513-006 You must be root user to stop a subsystem."); return 1; end
  if \u["active"] then do; self~err(io, "0513-004 The Subsystem or Group," argv[3] || ", is currently inoperative."); return 1; end
  u["active"] = .false; w~effect("service", "stop" argv[3])
  self~out(io, "0513-044 The" argv[3] "Subsystem was requested to stop." || "0a"x)
  return 0
