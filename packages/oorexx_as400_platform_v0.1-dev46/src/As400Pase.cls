/* As400Pase.cls - PASE for i, and the integrated file system that it lives in.
 * Architecture: Tom Dyer (PASE pulls together what the estate has: the virtual AIX machine, the ppc64 chip, AlchemyOS4).
 * Code: Claude (Fable 5.2), 2026-12-29.
 *
 * Three parts that existed, and the join:
 *  - The machine is a virtual PC: ShellWorld of oorexx_steel_cage_machines with its system PaseForI (a kind of its AIX).
 *    It has the Korn shell, the commands, and a file system.
 *  - The stream files are those of As400Ifs.cls, on the disk of the host.  They are put into the file system of the machine before each
 *    entry, and what a command changed goes back to the disk after it.  So RPG, CL and PASE see the same files, and a crash loses none.
 *    (This join: Claude (Opus 5.6).)
 *  - /QSYS.LIB is a view of the libraries: LIB.LIB, FILE.FILE, MBR.MBR.  A member of a source file is a text file there, and what
 *    a command in PASE writes to it is written to the member.  Other objects are names only.
 *  - A program for a processor runs on the ppc64 chip of oorexx_asm_machine.  Its system calls for files go through the door
 *    for files (As400PaseFiles) into the same file system.
 *  - From PASE to the system: the command "system" carries out a CL command.  From the system to PASE: CALL QP2SHELL.
 *
 * Ours, and said in the README: a program of IBM's PASE is XCOFF for AIX; here it is ELF for Power with the system calls of
 * Linux, because that is what the chip has.  An XCOFF file is refused by name.  No IBM i was at hand: nothing was compared. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Database.cls"
::requires "ShellExec.cls"
::requires "AsmMachines.cls"
::requires "AsmElf.cls"

::class As400Pase public inherit As400Module
::attribute world get
::attribute job get                        /* the job that is in PASE now, or .nil */
::method init
  expose system world job door
  use strict arg system
  job = .nil; world = .ShellWorld~fromContext("PASE on IBM i."); door = .As400PaseDoor~new(self); world~programs = door
  world~remove("/backup"); world~remove("/dev/sda"); world~env["HOSTNAME"] = system~name~lower
  self~load
::method system
  expose system
  return system
::method file private
  expose system
  return system~root"/ifs.txt"
/* What a stream file on the disk cannot be, a link: PATH TARGET OWNER, in hexadecimal */
::method save
  expose world base
  s = .nil
  do p over world~fs~allIndexes~sort
    if p~abbrev("/QSYS.LIB/") | world~fs[p]["type"] \== "l" | base~hasIndex(p) then iterate
    if s == .nil then do; s = .stream~new(self~file); s~open("write replace"); end; s~lineOut(p~c2x world~fs[p]["data"]~c2x world~fs[p]["owner"]~c2x)
  end
  if s \== .nil then s~close; else if SysIsFile(self~file) then call SysFileDelete self~file
::method load private
  expose world base disk
  base = .set~new; disk = .directory~new; do p over world~fs~allIndexes; base~put(p); end                     /* what the machine is delivered with; it is not kept */
  s = .stream~new(self~file); if s~query("exists") == "" then return; do l over s~arrayIn; parse var l p to o; world~link(x2c(p), x2c(to)); world~fs[x2c(p)]["owner"] = x2c(o); end; s~close
/* ---- the stream files ---- */
::method unixName private                  /* QSECOFR is root there */
  use strict arg u
  if u == "QSECOFR" then return "root"; return u~lower
::method bring private                     /* the disk into the machine: only what changed since the last time */
  expose system world disk
  use strict arg job
  i = system~streams; now = .set~new
  do h over i~every
    p = h[3]; now~put(p); o = self~unixName(i~ownerOf(h)); m = i~modeOf(h)
    if SysIsFileDirectory(h[1]) then do; world~mkdir(p); world~fs[p]["owner"] = o; world~fs[p]["mode"] = m; disk[p] = .array~of("d", "", m, o); iterate; end
    if \i~may(h, job, 4) then do; if world~fs[p] \== .nil then world~fs~remove(p); disk~remove(p); iterate; end          /* not for this user: it is not there for him */
    b = i~bytesOf(h); old = disk[p]; if world~fs[p] \== .nil & old \== .nil then if old[2] == b & old[3] == m & old[4] == o then iterate
    ignore = world~file(p, b, m); world~fs[p]["owner"] = o; world~fs[p]["mode"] = m; disk[p] = .array~of("f", b, m, o)
  end
  do p over disk~allIndexes; if \now~hasIndex(p) then do; world~fs~remove(p); disk~remove(p); end; end
::method take private                      /* what the shell changed goes to the disk, with the authority of the user -> lines to tell */
  expose world disk base
  use strict arg job
  told = .array~new
  do p over world~fs~allIndexes~sort
    if p == "/" | p == "/QSYS.LIB" | p~abbrev("/QSYS.LIB/") then iterate; n = world~fs[p]; if n["type"] == "l" then iterate; old = disk[p]
    if old == .nil & base~hasIndex(p) then iterate                                                                 /* the machine's own: /etc, /QOpenSys */
    if old \== .nil then if old[1] == n["type"] & old[3] == n["mode"] & old[4] == n["owner"] & (n["type"] == "d" | old[2] == n["data"]~string) then iterate
    why = self~keepOne(job, p, n, old); if why == "" then iterate; told~append(p":" why "Nothing was kept.")
    if old == .nil then world~fs~remove(p); else do; n["data"] = old[2]; n["mode"] = old[3]; n["owner"] = old[4]; end
  end
  gone = disk~allIndexes~sort; do k = gone~items to 1 by -1                                                      /* what is in a directory before the directory */
    if world~fs[gone[k]] \== .nil then iterate; why = self~dropOne(job, gone[k]); if why \== "" then told~append(gone[k]":" why "It stays."); disk~remove(gone[k])
  end
  return told
::method keepOne private
  expose system disk
  use strict arg job, p, n, old
  signal on syntax name wrong; i = system~streams; at = ""                          /* a directory that the machine is delivered with is made on the disk when something in it is kept */
  do x over .ShellPath~parentOf(p)~strip("L", "/")~makeArray("/"); at = at"/" || x; if at == "/" then iterate; g = i~find(at, job); if \g[2] then do; call SysMkDir g[1]; i~record(g, "QSYS", "0755"); disk[at] = .array~of("d", "", "0755", "root"); end; end
  h = i~find(p, job); if h[2] then i~mine(h, job)
  if n["type"] == "d" then do; if \h[2] then call SysMkDir h[1]; end; else if old == .nil then i~keep(h, n["data"]); else if old[2] \== n["data"]~string then i~keep(h, n["data"])
  if n["owner"] == "user" then n["owner"] = self~unixName(job~user~name); u = n["owner"]~upper; if u == "ROOT" then u = "QSECOFR"
  i~record(h, u, n["mode"]); disk[p] = .array~of(n["type"], n["data"]~string, n["mode"], n["owner"]); return ""
wrong:
  return as400Caught(condition("O"))~text
::method dropOne private
  expose system disk
  use strict arg job, p
  signal on syntax name wrong; i = system~streams; h = i~find(p, job); if \h[2] then return ""
  i~mine(h, job); if disk[p][1] == "d" then call SysRmDir h[1]; else call SysFileDelete h[1]; i~gone(h); return ""
wrong:
  return as400Caught(condition("O"))~text
/* ---- the libraries as /QSYS.LIB ---- */
::method allowed private                   /* may the job do that with the object? */
  use strict arg job, o, what
  signal on syntax name no; o~require(job, what); return .true
no: return .false
::method mount private                     /* -> path of a member -> its text, as it is shown */
  expose system world
  use strict arg job
  world~remove("/QSYS.LIB"); world~mkdir("/QSYS.LIB", "0555"); seen = .directory~new
  do lib over system~libraries
    d = "/QSYS.LIB/"lib~name".LIB"; if lib~name == "QSYS" then d = "/QSYS.LIB"; else world~mkdir(d)
    do o over lib~objects
      if o~type == "*LIB" then iterate
      p = d"/"o~name"."o~type~substr(2)
      if \o~isA(.As400SourceFile) then do; world~file(p, "", "0000"); iterate; end
      world~mkdir(p); if \self~allowed(job, o, "*OBJOPR *READ") then iterate
      do m over o~members; t = o~member(m)~makeString("L", "0A"x) || "0A"x; world~file(p"/"m".MBR", t); seen[p"/"m".MBR"] = t; end
    end
  end
  return seen
::method unmount private                   /* what PASE wrote to members goes to the members -> lines to tell */
  expose system world
  use strict arg job, seen
  told = .array~new; now = .directory~new
  do p over world~fs~allIndexes
    if \p~abbrev("/QSYS.LIB/") | world~fs[p]["type"] \== "f" then iterate
    if p~right(4) \== ".MBR" then do; if world~fs[p]["mode"] \== "0000" | world~fs[p]["data"] \== "" then told~append(p": only a member of a source file can be written in /QSYS.LIB; nothing was kept"); iterate; end
    now[p] = world~fs[p]["data"]
  end
  do p over now~allIndexes~sort
    if seen[p] == now[p] then iterate
    w = self~memberOf(p); if w == .nil then do; told~append(p": only a member of a source file can be written in /QSYS.LIB; nothing was kept"); iterate; end
    if \self~allowed(job, w[1], "*OBJOPR *ADD *UPD") then do; told~append(p": not authorised to change" w[1]~qualified"; nothing was kept"); iterate; end
    w[1]~put(w[2], now[p]~strip("T", "0A"x)~makeArray("0A"x))
  end
  do p over seen~allIndexes~sort
    if now~hasIndex(p) then iterate
    w = self~memberOf(p); if w == .nil then iterate
    if \self~allowed(job, w[1], "*OBJOPR *DLT") then do; told~append(p": not authorised to remove members of" w[1]~qualified"; it stays"); iterate; end
    w[1]~drop(w[2])
  end
  return told
::method memberOf                          /* a path -> (source file, member name), or .nil */
  expose system
  use strict arg path
  parse upper var path "/QSYS.LIB/" a "/" b "/" c "/" more
  if more \== "" then return .nil
  if a~right(4) \== ".LIB" then do; if c \== "" | a~right(5) \== ".FILE" then return .nil; c = b; b = a; a = "QSYS.LIB"; end      /* a file of QSYS itself stands directly under /QSYS.LIB */
  if b~right(5) \== ".FILE" | c~right(4) \== ".MBR" then return .nil
  lib = system~library(a~left(a~length - 4)); if lib == .nil then return .nil
  f = lib~find(b~left(b~length - 5), "*FILE"); if f == .nil then return .nil; if \f~isA(.As400SourceFile) then return .nil
  n = c~left(c~length - 4); if n~length > 10 | n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789$#@_") > 0 then return .nil
  return .array~of(f, n)
/* ---- into PASE ---- */
::method enter private                     /* the machine is that of this job's user */
  expose world job system places
  use strict arg j
  if job \== .nil then call as400Escape "ALC0396", "PASE is in use by this job already: a command of PASE that calls CL cannot start PASE again."
  job = j; u = j~userName; home = "/home/"u
  self~bring(j); world~user = u~lower; if u == "QSECOFR" then world~user = "root"
  world~env["HOME"] = home; world~env["LOGNAME"] = u~lower; world~env["USER"] = u~lower
  if \var("places") then places = .directory~new
  if \world~exists(home) then do; world~mkdir(home); world~fs[home]["owner"] = self~unixName(u); end
  at = places[u]; if at == .nil then at = home; if \world~isDir(at) then at = home; world~cwd = at      /* each user is where that user was */
  world~notes~empty; world~status = 0
  return self~mount(j)
::method leave private
  expose job places world
  use strict arg j, seen
  places[j~userName] = world~cwd
  told = self~unmount(j, seen); told~appendAll(self~take(j)); self~save; job = .nil; return told
/* A CL command inside of PASE finds what the shell has written so far, and the shell finds afterwards what the command made */
::method handOver                          /* -> lines to tell */
  expose job mounted
  told = self~unmount(job, mounted); told~appendAll(self~take(job)); return told
::method takeBack
  expose job mounted system
  ignore = system~turn                     /* batch jobs that the command submitted */
  self~bring(job); mounted = self~mount(job)
/* a command line of the Korn shell -> (lines of output, exit status) */
::method shell
  expose world job mounted
  use strict arg j, text, input = ""
  mounted = self~enter(j)
  signal on syntax name broke
  r = .ShellExec~new(world)~run(text, input)
  signal off syntax
  out = (r~out || r~err)~strip("T", "0A"x)~makeArray("0A"x); do t over self~leave(j, mounted); out~append(t); end
  return .array~of(out, r~status)
broke:
  job = .nil; raise propagate
/* ---- the program door: scripts, the command system, and programs for the chip ---- */
::class As400PaseDoor public subclass ShellProgramDoor
::method init
  expose pase
  use strict arg pase
::method answers
  use strict arg world, name
  return name~pos("/") > 0 | name == "system"
::method run
  expose pase
  use strict arg exec, argv, io
  if .ShellPath~baseOf(argv[1]) == "system" & (argv[1] == "system" | argv[1] == "/QOpenSys/usr/bin/system" | argv[1] == "/usr/bin/system") then return self~cl(exec, argv, io)
  return self~run:super(exec, argv, io)
/* system [-i] [-q] "CL command": the lines it shows go to standard output, an escape message to standard error */
::method cl private
  expose pase
  use strict arg exec, argv, io
  quiet = .false; i = 2
  do while i <= argv~items; if argv[i]~left(1) \== "-" then leave; if argv[i]~substr(2)~verify("iqknbevsKpE") > 0 then do; io[2]~write("system: " || argv[i] || ": not an option" || "0A"x); return 2; end; if argv[i]~pos("q") > 0 then quiet = .true; i += 1; end
  text = ""; do k = i to argv~items; text = text argv[k]; end; text = text~strip
  if text == "" then do; io[2]~write("system: a CL command is missing" || "0A"x); return 2; end
  job = pase~job; before = job~shown~items; logged = job~log~items
  do t over pase~handOver; io[2]~write(t || "0A"x); end
  signal on syntax name refused
  job~perform(text); signal off syntax; pase~takeBack
  self~shown(job, before, io, quiet, logged); return 0
refused:
  m = as400Caught(condition("O")); pase~takeBack; self~shown(job, before, io, quiet, logged)
  io[2]~write(m~id || ": " || m~text || "0A"x); return 255
::method shown private                     /* what the command showed is the output of system, not of the job */
  use strict arg job, before, io, quiet, logged
  told = .bag~new; g = job~log; do k = logged + 1 to g~items; m = g[k]; if \quiet & m~type \== "*CMD" & m~type \== "*ESCAPE" then do; t = m~text; if m~id \== "" then t = m~id": "t; io[1]~write(t || "0A"x); told~put(m~string); end; end      /* the messages of the command, as system prints them */
  l = job~shown; do k = before + 1 to l~items; if told~hasIndex(l[k]~string) then do; told~remove(l[k]~string); iterate; end; if \quiet then io[1]~write(l[k]~string || "0A"x); end      /* a message is there twice: once is enough */
  do k = l~items to before + 1 by -1; l~remove(k); end
/* a program for a processor */
::method hasProcess                        /* does the emulator give a program arguments, an environment, brk and mmap? */
  return .AsmMachines~newEnvironment(.AsmMachines~newCpu("ppc64"), "")~hasMethod("ARGUMENTS=")
::method binary
  expose pase
  use strict arg exec, argv, io, node, kind
  w = exec~world; who = exec~class~shellName(w~shell)
  if kind == "xcoff" then do
    io[2]~write(who || ": " || argv[1] || ": an XCOFF program of AIX. This PASE runs ELF programs for Power (64-bit, big-endian, ELF V2, system calls of Linux): XCOFF and the system calls of AIX are not modelled; nothing was done" || "0A"x)
    w~notes~append(.array~of("tool", argv~makeString("L", " "))); return 126
  end
  signal on syntax name refused
  program = .AsmElf~read(node["data"], "")
  if program~chip \== "ppc64" then do; signal off syntax; io[2]~write(who || ": " || argv[1] || ": a program for" program~chip || ", and the processor of this machine is ppc64" || "0A"x); return 126; end
  strings = .array~new; do k over w~env~allIndexes~sort; v = w~env[k]; if v~isA(.String) & k \== "IFS" then strings~append(k"="v); end      /* the environment of the shell; an array of the shell is no text */
  if self~hasProcess then machine = .AsmMachines~machineFor(.AsmMachines~newCpu("ppc64"), program, io["in"], "paged", 2000, argv, strings)
  else do                                  /* an emulator before the patch for processes: oorexx_asm_machine up to v0.1-dev54 */
    if argv~items > 1 then do; signal off syntax; io[2]~write(who || ": " || argv[1] || ": this version of oorexx_asm_machine gives a program for the processor no arguments (standard input does); nothing was done" || "0A"x); return 126; end
    machine = .AsmMachines~machineFor(.AsmMachines~newCpu("ppc64"), program, io["in"], "paged", 2000)
  end
  files = .As400PaseFiles~new(w); machine~environment~door = files
  how = machine~sprint(pase~system~callSteps); signal off syntax
  files~closeAll; io[1]~write(machine~environment~output)
  select
    when how == "EXITED" then return machine~environment~exitCode
    when how == "STEP_LIMIT" then do; io[2]~write(who || ": " || argv[1] || ": ended after" pase~system~callSteps "instructions: that is all this machine gives one call" || "0A"x); return 137; end
    when how == "REFUSED" then do; f = machine~fault; io[2]~write(who || ": " || argv[1] || ": " || f~code || ": " || f~message || " (after" machine~steps "instructions)" || "0A"x); return 132; end
    otherwise do; io[2]~write(who || ": " || argv[1] || ": the program stopped:" how || "0A"x); return 134; end
  end
refused:
  c = condition("O"); t = c~message; a = c~additional; if a~isA(.Array) then if a~items > 0 then do; f = a[1]; if f~hasMethod("CODE") then t = f~code": "f~message; else t = f~string; end
  io[2]~write(who || ": " || argv[1] || ": cannot execute: " || t || "0A"x); return 126

/* ---- the door for files of the chip: open, close, read, write, lseek, unlink in the file system of the machine ---- */
::class As400PaseFiles public
::method init
  expose world opened
  use strict arg world
  opened = .directory~new
::method open                              /* -> a descriptor from 3, or a negative error number of Linux */
  expose world opened
  use strict arg path, flags, mode
  n = world~node(path); how = flags // 4
  if n == .nil then do
    if flags % 64 // 2 = 0 then return -2                                   /* ENOENT */
    if \world~isDir(.ShellPath~parentOf(world~abs(path))) then return -2
    if world~abs(path)~abbrev("/QSYS.LIB/") & world~abs(path)~right(4)~upper \== ".MBR" then return -13
    n = world~file(path, ""); n["mode"] = self~octal(mode)
  end
  else do
    if n["type"] == "d" then return -21                                           /* EISDIR: a directory is not read as a file here */
    if flags % 64 // 2 = 1 & flags % 128 // 2 = 1 then return -17                 /* O_CREAT with O_EXCL: EEXIST */
    if how \= 0 & n["mode"] == "0000" then return -13                             /* an object of a library that is a name only: EACCES */
  end
  if flags % 512 // 2 = 1 & how \= 0 then n["data"] = ""
  do fd = 3 while opened~hasIndex(fd); end
  at = 0; if flags % 1024 // 2 = 1 then at = n["data"]~length
  opened[fd] = .array~of(n, at, how, flags % 1024 // 2); return fd
::method octal private
  use strict arg mode
  m = mode // 512; return "0" || (m % 64) || (m % 8 // 8) || (m // 8)
::method close
  expose opened
  use strict arg fd
  if \opened~hasIndex(fd) then return -9                                    /* EBADF */
  opened~remove(fd); return 0
::method closeAll
  expose opened
  opened~empty
::method read                              /* -> (count or negative error number, bytes) */
  expose opened
  use strict arg fd, n
  o = opened[fd]; if o == .nil then return .array~of(-9, ""); if o[3] = 1 then return .array~of(-9, "")
  data = o[1]["data"]; d = data~substr(o[2] + 1, min(n, max(0, data~length - o[2]))); o[2] = o[2] + d~length
  return .array~of(d~length, d)
::method write
  expose opened
  use strict arg fd, bytes
  o = opened[fd]; if o == .nil then return -9; if o[3] = 0 then return -9
  data = o[1]["data"]; if o[4] = 1 then o[2] = data~length
  o[1]["data"] = data~left(o[2], "00"x) || bytes || data~substr(o[2] + bytes~length + 1); o[2] = o[2] + bytes~length
  return bytes~length
::method seek
  expose opened
  use strict arg fd, offset, origin
  o = opened[fd]; if o == .nil then return -9
  if origin > 2 then return -22                                             /* EINVAL */
  base = 0; if origin = 1 then base = o[2]; if origin = 2 then base = o[1]["data"]~length
  if base + offset < 0 then return -22
  o[2] = base + offset; return o[2]
::method remove
  expose world
  use strict arg path
  n = world~lnode(path); if n == .nil then return -2
  if n["type"] == "d" then return -21
  world~remove(path); return 0
