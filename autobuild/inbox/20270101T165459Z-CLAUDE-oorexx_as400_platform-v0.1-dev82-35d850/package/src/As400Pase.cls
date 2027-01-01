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
::requires "As400QshTools.cls"

/* the release that uname tells is that of the system (system value QEMURLS) */
::class As400PaseSystem subclass PaseForI
::method init
  expose os
  use strict arg os
  self~init:super
::method version
  expose os
  parse value os~release with "V" v "R" .; return v
::method release
  expose os
  parse value os~release with "R" r "M" .; return r
::routine qshName                          /* "ksh: " at the begin of a line of the shell is "qsh: " in Qshell */
  use strict arg t
  out = .array~new; do l over t~makeArray("0A"x); if l~abbrev("ksh: ") then l = "qsh: "l~substr(6); else if l~abbrev("bash: ") then l = "qsh: "l~substr(7); out~append(l); end; return out~makeString("L", "0A"x) || copies("0A"x, t~right(1) == "0A"x)

::class As400Pase public inherit As400Module
::attribute world get
::attribute job get                        /* the job that is in PASE now, or .nil */
::attribute keyboard                       /* .true while a line of QP2TERM runs: a program that reads and finds nothing waits for the next line that is typed */
::attribute qshell                         /* .true while a line of STRQSH runs: the same shell, with the name and the utilities of Qshell */
::attribute waiting                        /* such a program, until the console that started it has taken it: MACHINE, FILES, NAME, SHOWN */
::method init
  expose system world job door cleanEnv cleanOpts
  use strict arg system
  job = .nil; self~keyboard = .false; self~qshell = .false; self~waiting = .nil; world = .ShellWorld~fromContext("PASE on IBM i."); world~system = .As400PaseSystem~new(system); door = .As400PaseDoor~new(self); world~programs = door
  world~remove("/backup"); world~remove("/dev/sda"); world~env["HOSTNAME"] = system~name~lower; cleanEnv = self~copyOf(world~env); cleanOpts = self~copyOf(world~opts)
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
  shut = ""                                                                      /* the directory that is not open to this user: what is in it is not there for him */
  do h over i~every
    p = h[3]; if shut \== "" then if p~abbrev(shut) then do; if world~fs[p] \== .nil then world~fs~remove(p); disk~remove(p); iterate; end
    now~put(p); o = self~unixName(i~ownerOf(h)); m = i~modeOf(h)
    if SysIsFileDirectory(h[1]) then do; world~mkdir(p); world~fs[p]["owner"] = o; world~fs[p]["mode"] = m; disk[p] = .array~of("d", "", m, o); if \i~may(h, job, 1) then shut = p"/"; iterate; end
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
  h = i~find(p, job); if h[2] then i~mine(h, job); else if p \== "/home/"job~userName then i~makes(h, job)      /* the home of a user the system makes */
  if h[2] & old \== .nil then if (old[3] \== n["mode"] | old[4] \== n["owner"]) & \job~has("*ALLOBJ") & i~ownerOf(h) \== job~user~name then call as400Escape "CPFA09C", "User" job~user~name "is not the owner of" p", and only the owner changes who may use it."
  if n["type"] == "d" then do; if \h[2] then call SysMkDir h[1]; end; else if old == .nil then i~keep(h, n["data"]); else if old[2] \== n["data"]~string then i~keep(h, n["data"])
  if n["owner"] == "user" then n["owner"] = self~unixName(job~user~name); u = n["owner"]~upper; if u == "ROOT" then u = "QSECOFR"
  i~record(h, u, n["mode"]); disk[p] = .array~of(n["type"], n["data"]~string, n["mode"], n["owner"]); return ""
wrong:
  return as400Caught(condition("O"))~text
::method dropOne private
  expose system disk
  use strict arg job, p
  signal on syntax name wrong; i = system~streams; h = i~find(p, job); if \h[2] then return ""
  i~drops(h, job); if disk[p][1] == "d" then call SysRmDir h[1]; else call SysFileDelete h[1]; i~gone(h); return ""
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
  expose world job mounted places
  use strict arg j, text, input = "", state = .nil      /* state: a .Directory of a console, that keeps what its shell knows; without one each call is a new shell */
  mounted = self~enter(j); at = places[j~userName]; self~dress(state)
  signal on syntax name broke
  r = .ShellExec~new(world)~run(text, input)
  signal off syntax
  err = r~err; if self~qshell then err = qshName(err); out = (r~out || err)~strip("T", "0A"x)~makeArray("0A"x); status = r~status; do t over self~leave(j, mounted); out~append(t); end
  self~undress(state, at); return .array~of(out, status)
broke:                                     /* what was done before it is kept with the authority of this user, and not of the next one who comes in */
  c = condition("O"); out = .array~new; do t over self~leave(j, mounted); out~append(t); end; self~undress(state, at)
  if c~code \= 93.900 then raise syntax 93.900 array(as400Caught(c)); m = c~additional[1]; if \m~isA(.String) then raise syntax 93.900 array(m)
  out~append(word("ksh: qsh:", 1 + self~qshell) m); return .array~of(out, 2)
/* A program for the HTTP server, in its own directory.  -> .Array(what it wrote, its errors, its status, lines to tell) */
::method serve
  expose world job mounted places
  use strict arg j, path, input
  q = "'"; dir = path~left(path~lastPos("/") - 1); if dir == "" then dir = "/"; name = path~substr(path~lastPos("/") + 1); mounted = self~enter(j); at = world~cwd; world~cwd = dir; self~dress(.nil); signal on syntax name broke
  c = .nil; n = world~node(path); if n \== .nil then if .ShellProgramDoor~kindOf(n["data"]) == "script" then do      /* a started script gets no standard input in oorexx_steel_cage_machines v0.1-dev5: its text is run here */
    sh = "sh"; if n["data"]~left(2) == "#!" then parse value n["data"] with "#!" line "0A"x .; else line = "sh"; sh = .ShellPath~baseOf(line~word(1)); if sh == "env" then sh = line~word(2); if wordPos(sh, "sh ksh") > 0 then c = n["data"]~string; end
  if c \== .nil then do; world~args = .array~new; r = .ShellExec~new(world)~run(c, input); end; else r = .ShellExec~new(world)~run("./" || q || name~changeStr(q, q"\"q || q) || q, input); signal off syntax; world~cwd = at; told = self~leave(j, mounted); self~undress(.nil, at); return .array~of(r~out, r~err, r~status, told)
broke:
  c = condition("O"); world~cwd = at; told = self~leave(j, mounted); self~undress(.nil, at); return .array~of("", as400Caught(c)~string, 2, told)
/* What is typed goes to a program that waits for it.  -> .Array(lines it printed, its status or .nil while it still waits) */
::method feed
  expose world places
  use strict arg j, w, text, state, more = .true
  mounted = self~enter(j); at = places[j~userName]; self~dress(state); m = w["MACHINE"]; status = .nil; note = ""
  signal on syntax name broke
  if \more then m~environment~moreInput = .false
  m~giveInput(text); how = m~sprint(self~system~callSteps)
  signal off syntax
  select
    when how == "EXITED" then status = m~environment~exitCode
    when how == "STEP_LIMIT" then do; status = 137; note = w["NAME"]": ended after" self~system~callSteps "instructions: that is all this machine gives one call"; end
    when how == "REFUSED" then do; f = m~fault; if f~code \== "WAITS_INPUT" then do; status = 132; note = w["NAME"]":" f~code":" f~message "(after" m~steps "instructions)"; end; end
    otherwise do; status = 134; note = w["NAME"]": the program stopped:" how; end
  end
  all = m~environment~output; new = all~substr(w["SHOWN"] + 1); w["SHOWN"] = all~length; w["OPEN"] = new \== "" & new~right(1) \== "0A"x
  if status \== .nil then w["FILES"]~closeAll
  out = new~strip("T", "0A"x)~makeArray("0A"x); if note \== "" then out~append(note); do t over self~leave(j, mounted); out~append(t); end
  self~undress(state, at); return .array~of(out, status)
broke:
  c = condition("O"); w["FILES"]~closeAll; out = .array~new; do t over self~leave(j, mounted); out~append(t); end; self~undress(state, at)
  out~append(w["NAME"]":" as400Caught(c)~string); return .array~of(out, 134)
::method stop                              /* the program is taken away, as a key that interrupts does */
  use strict arg w
  w["FILES"]~closeAll
::method copyOf private
  use strict arg d
  if \d~isA(.Directory) then return d; n = .directory~new; do k over d~allIndexes; v = d[k]; if v~isA(.Array) then v = v~section(1); n[k] = v; end; return n
::method dress private                     /* the variables and options of a new shell, or those of this console */
  expose job world cleanEnv cleanOpts
  use strict arg state
  keep = .directory~new; do n over .array~of("HOME", "LOGNAME", "USER"); keep[n] = world~env[n]; end
  if state == .nil | (state \== .nil & \state~isA(.Directory)) then env = .nil; else env = state["ENV"]
  if env == .nil then do; world~env = self~copyOf(cleanEnv); world~opts = self~copyOf(cleanOpts); world~status = 0; end
  else do; world~env = self~copyOf(env); world~opts = self~copyOf(state["OPTS"]); world~status = state["STATUS"]; if world~isDir(state["CWD"]) then world~cwd = state["CWD"]; end
  if env == .nil then do; do n over keep~allIndexes; world~env[n] = keep[n]; end; if job \== .nil then do n over job~environment~allIndexes; if n~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_") = 0 & \n~left(1)~datatype("W") then world~env[n] = job~environment[n]; end; end
  world~env["PWD"] = world~cwd
::method undress private                   /* nothing of it is left for the next one */
  expose world cleanEnv cleanOpts places
  use strict arg state, at
  if state \== .nil then do; state["ENV"] = world~env; state["OPTS"] = world~opts; state["CWD"] = world~cwd; state["STATUS"] = world~status; end
  world~env = self~copyOf(cleanEnv); world~opts = self~copyOf(cleanOpts); world~status = 0
::method unfinished                        /* does the line need another one behind it? */
  use strict arg text
  if text~right(1) == "\" & text~right(2) \== "\\" then return .true
  signal on syntax name wrong; ignore = .ShellParser~new~parse(text); return .false
wrong:
  m = condition("O")~message; t = text~strip
  return m~pos("found end of input") > 0 | m~left(8) == "unclosed" | (m~pos("a command is missing") > 0 & (t~right(1) == "|" | t~right(2) == "&&"))
/* the time of a file, in seconds since 1970: that of the file on the disk, or now, when this session has changed it.  An object of a library says when it was changed */
::method timeOf
  expose system disk job
  use strict arg p, n
  signal on syntax name unknown
  if p~upper~abbrev("/QSYS.LIB") then do
    parse upper value p~substr(11) with one "/" two "/" .; if one == "" then return self~secondsOf(system~qsys~changed); if one~right(4) \== ".LIB" then do; two = one; lib = system~qsys; end; else lib = system~library(one~left(one~length - 4))
    if lib == .nil then return 0; if two == "" then return self~secondsOf(lib~changed); k = two~lastPos("."); o = lib~find(two~left(k - 1), "*" || two~substr(k + 1)); if o == .nil then return 0
    return self~secondsOf(o~changed)
  end
  old = disk[p]; if old == .nil then return self~seconds(.DateTime~new); if n["type"] == "f" then if old[2] \== n["data"]~string then return self~seconds(.DateTime~new)
  h = system~streams~find(p, job); if \h[2] then return self~seconds(.DateTime~new); return self~seconds(.File~new(h[1])~lastModified)
unknown: return 0
::method secondsOf private                 /* YYYY-MM-DD HH:MM:SS, as the objects have it */
  use strict arg t
  return self~seconds(.DateTime~fromIsoDate(t~left(10)"T"t~substr(12, 8)".000000"))
::method seconds
  use strict arg d
  numeric digits 20; return (d~toUtcTime~fullDate - .DateTime~new(1970, 1, 1)~fullDate) % 1000000
/* ---- the program door: scripts, the command system, and programs for the chip ---- */
::class As400PaseDoor public subclass ShellProgramDoor
::method init
  expose pase
  use strict arg pase
::method answers
  use strict arg world, name
  return name~pos("/") > 0 | wordPos(name, "system db2 liblist getjobid Rfile datarea dataq sysval catsplf logger gencat dspmsg") > 0
::method run
  expose pase
  use strict arg exec, argv, io
  if .ShellPath~baseOf(argv[1]) == "system" & (argv[1] == "system" | argv[1] == "/QOpenSys/usr/bin/system" | argv[1] == "/usr/bin/system") then return self~cl(exec, argv, io)
  b = .ShellPath~baseOf(argv[1]); if wordPos(b, "db2 liblist getjobid Rfile datarea dataq sysval catsplf logger gencat dspmsg") > 0 then if argv[1] == b | wordPos(argv[1], "/usr/bin/" || b "/QOpenSys/usr/bin/" || b) > 0 then return .As400QshTools~new(pase, self)~send(b, exec, argv, io)
  return self~run:super(exec, argv, io)
/* system [-i] [-q] "CL command": the lines it shows go to standard output, an escape message to standard error */
::method cl
  expose pase
  use strict arg exec, argv, io
  quiet = .false; i = 2
  do while i <= argv~items; if argv[i]~left(1) \== "-" then leave; if argv[i]~substr(2)~verify("iqknbevsKpE") > 0 then do; io[2]~write("system: " || argv[i] || ": not an option" || "0A"x); return 2; end; if argv[i]~pos("q") > 0 then quiet = .true; i += 1; end
  text = ""; do k = i to argv~items; text = text argv[k]; end; text = text~strip
  if text == "" then do; io[2]~write("system: a CL command is missing" || "0A"x); return 2; end
  job = pase~job; screen = job~workstation; before = job~shown~items; logged = job~log~items
  do t over pase~handOver; io[2]~write(t || "0A"x); end
  signal on syntax name refused; job~workstation = .nil          /* PASE is no display: a command that wants one is told so */
  verb = text~word(1)~upper; verb = verb~substr(verb~lastPos("/") + 1); if verb == "SIGNOFF" | verb == "GO" then call as400Escape "ALC0050", "That needs a person at a display."
  job~perform(text); signal off syntax; job~workstation = screen; pase~takeBack
  self~shown(job, before, io, quiet, logged); return 0
refused:
  m = as400Caught(condition("O")); job~workstation = screen; pase~takeBack; self~shown(job, before, io, quiet, logged)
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
  files = .As400PaseFiles~new(w, pase~job, pase)
  if self~hasProcess & .AsmMachines~newEnvironment(.AsmMachines~newCpu("ppc64"), "")~hasMethod("GIVEN") then machine = .AsmMachines~machineFor(.AsmMachines~newCpu("ppc64"), program, io["in"], "paged", 2000, argv, strings, files)
  else if self~hasProcess then machine = .AsmMachines~machineFor(.AsmMachines~newCpu("ppc64"), program, io["in"], "paged", 2000, argv, strings)      /* up to v0.1-dev57: the door comes after the load */
  else do                                  /* an emulator before the patch for processes: oorexx_asm_machine up to v0.1-dev54 */
    if argv~items > 1 then do; signal off syntax; io[2]~write(who || ": " || argv[1] || ": this version of oorexx_asm_machine gives a program for the processor no arguments (standard input does); nothing was done" || "0A"x); return 126; end
    machine = .AsmMachines~machineFor(.AsmMachines~newCpu("ppc64"), program, io["in"], "paged", 2000)
  end
  machine~environment~door = files
  /* at a console, with nothing piped in and nothing piped out, the keyboard is the standard input (oorexx_asm_machine from v0.1-dev64) */
  typed = .false; if pase~keyboard == .true then if io["in"] == "" then if io[1]~kind == "T1" then if machine~environment~hasMethod("MOREINPUT=") then do; typed = .true; machine~environment~moreInput = .true; end
  machine~cpu~checkAbi = .false            /* a finished program runs as the hardware runs it: longjmp goes back to where nobody called it from */
  how = machine~sprint(pase~system~callSteps); signal off syntax
  if typed then if how == "REFUSED" then if machine~fault~code == "WAITS_INPUT" then do      /* it waits: the line ends here, and the console goes on with it */
    io[1]~write(machine~environment~output); w = .directory~new; w["MACHINE"] = machine; w["FILES"] = files; w["NAME"] = who || ": " || argv[1]; w["SHOWN"] = machine~environment~output~length; w["OPEN"] = machine~environment~output \== "" & machine~environment~output~right(1) \== "0A"x
    pase~waiting = w; raise syntax 93.900 array("ABORT:")
  end
  files~closeAll; io[1]~write(machine~environment~output)
  select
    when how == "EXITED" then return machine~environment~exitCode
    when how == "STEP_LIMIT" then do; io[2]~write(who || ": " || argv[1] || ": ended after" pase~system~callSteps "instructions: that is all this machine gives one call" || "0A"x); return 137; end
    when how == "REFUSED" then do; f = machine~fault; io[2]~write(who || ": " || argv[1] || ": " || f~code || ": " || f~message || " (after" machine~steps "instructions)" || "0A"x); return 132; end
    otherwise do; io[2]~write(who || ": " || argv[1] || ": the program stopped:" how || "0A"x); return 134; end
  end
refused:
  c = condition("O"); t = c~message; a = c~additional; if a~isA(.Array) then if a~items > 0 then do; f = a[1]; if f~hasMethod("CODE") then t = f~code": "f~message; else t = f~string; end
  if var("FILES") then files~closeAll
  io[2]~write(who || ": " || argv[1] || ": cannot execute: " || t || "0A"x); return 126

/* ---- the door for files of the chip: open, close, read, write, lseek, unlink in the file system of the machine ---- */
::class As400PaseFiles public
::method init
  expose world opened home job pase touched
  use strict arg world, job = .nil, pase = .nil; touched = .set~new
  opened = .directory~new; home = world~cwd       /* a program that changes its directory does not move the shell that started it */
/* what only the host knows (oorexx_asm_machine after v0.1-dev57 asks for it).  uid and the user of a file agree: numberOf makes both */
::method userId
  expose world
  return self~numberOf(world~user)
::method processId                         /* the number of the job */
  expose job
  if job == .nil then return 4242; return job~number + 0
::method random
  use strict arg n
  b = ""; s = .stream~new("/dev/urandom"); if s~open("read shared") == "READY:" then do; b = s~charIn(, n); s~close; end
  if b~length == n then return b           /* some builds of ooRexx read nothing from a device this way (Autobuild, 29 December 2026): then the system's own tool reads it */
  address system "od -An -v -tx1 -N" || n "/dev/urandom" with output stem o. error stem e.
  h = ""; do i = 1 to o.0; h = h || o.i~space(0); end
  if h~length == 2 * n & h~datatype("X") then return h~x2c; return ""
::method now                               /* seconds since 1970, in UTC, and nanoseconds */
  numeric digits 20; m = .DateTime~new~toUtcTime; return .array~of((m~fullDate - .DateTime~new(1970, 1, 1)~fullDate) % 1000000, m~microseconds * 1000)
::method open                              /* -> a descriptor from 3, or a negative error number of Linux */
  expose world opened
  use strict arg path, flags, mode
  n = world~node(path); how = flags // 4
  if n == .nil then do
    if flags % 64 // 2 = 0 then return -2                                   /* ENOENT */
    if path == "" then return -2; if \world~isDir(.ShellPath~parentOf(world~real(path, .true))) then return -2
    p = world~real(path, .true); if self~inLibraries(p) & p~right(4)~upper \== ".MBR" then return -13
    n = world~file(path, ""); n["mode"] = self~octal(mode)
  end
  else do
    if n["type"] == "d" & how \= 0 then return -21                                /* EISDIR: a directory is opened for reading its entries only */
    if n["type"] \== "d" & flags % 16384 // 2 = 1 then return -20                 /* O_DIRECTORY (its number on Power) and no directory: ENOTDIR */
    if flags % 64 // 2 = 1 & flags % 128 // 2 = 1 then return -17                 /* O_CREAT with O_EXCL: EEXIST */
    if how \= 0 & n["mode"] == "0000" then return -13                             /* an object of a library that is a name only: EACCES */
  end
  if flags % 512 // 2 = 1 & how \= 0 then n["data"] = ""
  do fd = 3 while opened~hasIndex(fd); end
  at = 0; if flags % 1024 // 2 = 1 then at = n["data"]~length
  opened[fd] = .array~of(n, at, how, flags % 1024 // 2, world~real(path, .true)); return fd
::method octal private
  use strict arg mode
  m = mode // 512; return "0" || (m % 64) || (m % 8 // 8) || (m // 8)
::method close
  expose opened
  use strict arg fd
  if \opened~hasIndex(fd) then return -9                                    /* EBADF */
  opened~remove(fd); return 0
::method closeAll
  expose opened world home
  opened~empty; do while \world~isDir(home); home = .ShellPath~parentOf(home); end; world~cwd = home      /* the program may have removed it */
::method read                              /* -> (count or negative error number, bytes) */
  expose opened
  use strict arg fd, n
  o = opened[fd]; if o == .nil then return .array~of(-9, ""); if o[3] = 1 then return .array~of(-9, "")
  if o[1]["type"] == "d" then return .array~of(-21, "")                      /* EISDIR */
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
/* ---- what a file is, and directories: stat, fstat, opendir and readdir, getcwd, chdir, access, mkdir, rmdir, rename, readlink.
   Code of this part: Claude (Fable 5.2), 29 December 2026.  The chip asks through these methods where its door has them
   (oorexx_asm_machine with the patch for stat and directories). ---- */
::method status                            /* -> (kind f d l, bytes, rights as a number, user, group, seconds, number of the file, names) or a negative error number */
  expose world
  use strict arg path, follow
  if path == "" then return -2
  if follow then n = world~node(path); else n = world~lnode(path)
  if n == .nil then return -2
  return self~described(n, world~real(path, follow))
::method statusOf
  expose opened
  use strict arg fd
  o = opened[fd]; if o == .nil then return -9
  return self~described(o[1], o[5])
::method described private
  expose touched pase
  use strict arg n, name
  size = n["data"]~length; if n["type"] == "d" then size = 4096
  rights = 0; do c over n["mode"]~makeArray(""); if c~datatype("W") then rights = rights * 8 + c; end
  who = self~numberOf(n["owner"]); group = n["group"]; if group == .nil then group = n["owner"]
  if touched~hasIndex(name) then when = self~now[1]; else if pase == .nil then when = 0; else when = pase~timeOf(name, n)
  return .array~of(n["type"], size, rights // 4096, who, self~numberOf(group), when, self~numberOf(name) + 2, 1)
/* A name as a number.  This machine has names for its users and no numbers; a program in C wants a number.  The security officer
   and root are 0; every other name gets a number that is the same in every run.  The time of a file is not kept: 0. */
::method numberOf private
  expose world
  use strict arg name
  if name == .nil then return 0; t = name~string~upper; if t == "USER" then t = world~user~string~upper      /* made in this session: it belongs to who made it */
  if t == "QSECOFR" | t == "ROOT" | t == "QSYS" then return 0
  h = 7; do c over t~makeArray(""); h = (h * 31 + c~c2d) // 2147483647; end
  return 100 + h // 2000000000
::method entries                           /* -> the names in an open directory, each with its kind and number, or a negative error number */
  expose opened world
  use strict arg fd
  o = opened[fd]; if o == .nil then return -9
  if o[1]["type"] \== "d" then return -20
  out = .array~new; pre = o[5]; if pre \== "/" then pre = pre"/"
  do name over world~children(o[5])
    n = world~lnode(pre || name); if n == .nil then iterate
    out~append(.array~of(name, n["type"], self~numberOf(pre || name) + 2))
  end
  return out
::method current
  expose world
  return world~cwd
::method change
  expose world
  use strict arg path
  if path == "" then return -2
  n = world~node(path); if n == .nil then return -2
  if n["type"] \== "d" then return -20
  world~cwd = world~real(path, .true); return 0
::method access                            /* mode: 4 read, 2 write, 1 execute; 0 asks only whether it is there */
  expose world
  use strict arg path, mode
  if path == "" then return -2
  n = world~node(path); if n == .nil then return -2
  if n["mode"] == "0000" & mode \= 0 then return -13                         /* an object of a library that is a name only */
  if mode % 2 // 2 = 1 & n["mode"]~verify("2367", "M") = 0 then return -13   /* nobody may write it */
  if mode // 2 = 1 & n["mode"]~verify("1357", "M") = 0 then return -13       /* nobody may run it */
  return 0
::method makeDirectory
  expose world
  use strict arg path, mode
  if path == "" then return -2; if world~present(path) then return -17
  p = self~placeOf(path); if \world~isDir(.ShellPath~parentOf(p)) then return -2
  if self~inLibraries(p) then return -13                                   /* a library is made with CRTLIB, not as a directory */
  world~mkdir(p, self~octal(mode)); return 0
::method removeDirectory
  expose world
  use strict arg path
  if path == "" then return -2; n = world~lnode(path); if n == .nil then return -2
  if n["type"] \== "d" then return -20
  p = self~placeOf(path); if self~inLibraries(p) then return -13
  if p == "/" | world~cwd == p then return -16                               /* EBUSY */
  if world~children(p)~items > 0 then return -39                             /* ENOTEMPTY */
  world~remove(p); return 0
::method rename
  expose world opened home
  use strict arg from, to
  if from == "" | to == "" then return -2; n = world~lnode(from); if n == .nil then return -2
  a = self~placeOf(from); b = self~placeOf(to); if a == b then return 0
  if a == "/" | b == "/" then return -16                                     /* the root stays */
  if self~inLibraries(a) | self~inLibraries(b) then return -13           /* an object is renamed with RNMOBJ, a member with RNMM */
  if \world~isDir(.ShellPath~parentOf(b)) then return -2
  if b~abbrev(a"/") then return -22
  t = world~lnode(to)
  if t \== .nil then do
    if t["type"] == "d" & n["type"] \== "d" then return -21
    if t["type"] \== "d" & n["type"] == "d" then return -20
    if t["type"] == "d" then if world~children(b)~items > 0 then return -39
    world~remove(b)
  end
  fs = world~fs
  do k over fs~allIndexes
    if k == a | k~abbrev(a"/") then do; fs[b || k~substr(a~length + 1)] = fs[k]; fs~remove(k); end
  end
  if home == a | home~abbrev(a"/") then home = b || home~substr(a~length + 1); c = world~cwd; if c == a | c~abbrev(a"/") then world~cwd = b || c~substr(a~length + 1)      /* who stands in it goes along, */
  do o over opened~allItems; if o[5] == a | o[5]~abbrev(a"/") then o[5] = b || o[5]~substr(a~length + 1); end                                              /* and what is open stays open */
  return 0
::method placeOf private                   /* where a name really is: links on the way are followed, the last name is not.  Without that a link into /QSYS.LIB would be a way round the refusals */
  expose world
  use strict arg path
  return world~real(path, .false)
::method link                              /* where a link points, or a negative error number */
  expose world
  use strict arg path
  n = world~lnode(path); if n == .nil then return -2
  if n["type"] \== "l" then return -22
  return n["data"]
::method inLibraries private
  use strict arg p
  p = p~upper; return p == "/QSYS.LIB" | p~abbrev("/QSYS.LIB/")
/* ---- what is done to a file that is open or has a name: chmod, fchmod, truncate, ftruncate, dup, symlink; and uname.
   Code of this part: Claude (Fable 5.2), 29 December 2026. ---- */
::method names                             /* what uname says in this machine: system, node, release, version, machine */
  expose world
  out = .array~new; do l over .array~of("s", "n", "r", "v", "m"); out~append(world~system~unameOf(l, world)); end
  return out
::method rights
  expose world
  use strict arg path, mode
  if path == "" then return -2; n = world~node(path); if n == .nil then return -2
  if self~inLibraries(world~real(path, .true)) then return -1              /* EPERM: the authority to an object is given with GRTOBJAUT */
  n["mode"] = self~octal(mode); return 0
::method rightsOf
  expose opened
  use strict arg fd, mode
  o = opened[fd]; if o == .nil then return -9
  if self~inLibraries(o[5]) then return -1
  o[1]["mode"] = self~octal(mode); return 0
::method resize
  expose world
  use strict arg path, length
  if path == "" then return -2; n = world~node(path); if n == .nil then return -2
  return self~cut(n, length)
::method resizeOf
  expose opened
  use strict arg fd, length
  o = opened[fd]; if o == .nil then return -9
  if o[3] = 0 then return -22                                                /* opened for reading only */
  return self~cut(o[1], length)
::method cut private
  use strict arg n, length
  if n["type"] == "d" then return -21
  if length < 0 | length > 16777216 then return -22
  if n["mode"] == "0000" then return -13
  n["data"] = n["data"]~left(length, "00"x); return 0
::method duplicate                         /* a second number for an open file: the same entry, so the two share the place */
  expose opened
  use strict arg fd, to = .nil
  o = opened[fd]; if o == .nil then return -9
  if to == .nil then do to = 3 while opened~hasIndex(to); end
  opened[to] = o; return to
::method makeLink
  expose world
  use strict arg target, path
  if path == "" | target == "" then return -2; if world~present(path) then return -17
  p = self~placeOf(path); if \world~isDir(.ShellPath~parentOf(p)) then return -2      /* a link on the way is followed first, as in rename */
  if self~inLibraries(p) then return -13
  ignore = world~link(p, target); return 0

