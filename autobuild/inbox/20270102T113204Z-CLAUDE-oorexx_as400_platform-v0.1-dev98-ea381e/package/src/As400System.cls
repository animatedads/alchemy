/* As400System.cls - the machine: its libraries, users, jobs and values, the start, the power down, and what is attached to it.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * To a program storage has one level: what is there stays there.  Under it is a folder.  Rows are in the database as soon
 * as they are written; the other objects are written by checkpoint, whole library by whole library. */
::requires "As400Core.cls"
::requires "As400History.cls"
::requires "As400Objects.cls"
::requires "As400Logical.cls"
::requires "As400Printer.cls"
::requires "As400Apis.cls"
::requires "As400Emulator.cls"
::requires "As400Job.cls"
::requires "As400Commands.cls"
::requires "As400Network.cls"
::requires "As400Mq.cls"
::requires "As400Locks.cls"
::requires "As400Journal.cls"
::requires "As400Office.cls"
::requires "As400Crypto.cls"
::requires "As400Hardware.cls"
::requires "As400Source.cls"
::requires "As400Directory.cls"
::requires "As400PowerHa.cls"
::requires "As400Instance.cls"

::class As400System public inherit As400Module
::attribute root get
::method streams                           /* the stream files; made at the first use */
  expose streamFiles
  if \var("STREAMFILES") then streamFiles = .As400Ifs~new(self); return streamFiles
::attribute name get
::attribute commands get
::attribute locks get
::attribute journals get
::attribute qsys get                       /* the library of the libraries */
::attribute logger                         /* .nil, or an object with info(text), for the estate's logging */
/* the start (IPL): what the folder has, and what always is there */
::method init
  expose root name commands qsys values jobs history qhst lastJob network mq locks journals office cryptography textServices hardware cluster
  use strict arg root, name = "ALCHEMY4"
  self~callSteps = 5000000; self~callSeconds = 0; self~logger = .nil; cluster = .nil; network = .nil; mq = .nil; office = .nil; cryptography = .nil; textServices = .nil; hardware = .nil; locks = .As400Locks~new; journals = .As400Journaling~new(self); jobs = .array~new; history = .array~new; lastJob = 0; values = .directory~new
  name = as400Name(name, "system name")
  if \SysIsFileDirectory(root) then if SysMkDir(root) \= 0 then call as400Escape "ALC0002", "The folder" root "cannot be made."
  root = .File~new(root)~absolutePath
  call SysFileTree root"/QTEMP.*", "OLD.", "DO"; do i = 1 to old.0; call removeFolder old.i; end
  commands = .As400Commands~new(self)
  qsys = .As400Library~new("QSYS", "System library"); qsys~public = "*USE"
  qsys~add(qsys)
  self~shelve(qsys); self~standard
  call SysFileTree root"/*.LIB", "L.", "DO"
  names = .array~new; do i = 1 to l.0; names~append(filespec("name", l.i)); end
  do n over names~sort; n = n~left(n~length - 4); if n == "QSYS" then iterate; if self~library(n) == .nil then qsys~add(.As400Library~new(n)); end
  self~load(qsys); .As400TextServices~library(self)
  qhst = .As400HistoryLog~new(root); if qsys~find("QHST", "*MSGQ") == .nil then qsys~add(.As400HistoryQueue~new("QHST", "History log")); qsys~find("QHST", "*MSGQ")~log = qhst
  do lib over self~libraries; if lib \== qsys then do; self~shelve(lib); self~load(lib); end; end
  do l over journals~recover; self~noted("", l); end
  if self~library("QGPL") == .nil then self~createLibrary("QGPL", "General purpose library")
  g = self~library("QGPL")
  if g~find("QPRINT", "*OUTQ") == .nil then g~add(.As400OutputQueue~new("QPRINT", "Printed output"))
  if g~find("QBATCH", "*JOBQ") == .nil then g~add(.As400JobQueue~new("QBATCH", "Batch jobs"))
  if g~find("QBATCH", "*JOBD") == .nil then g~add(.As400JobDescription~new("QBATCH", "Batch jobs of a job stream"))
  if g~find("QDFTJOBD", "*JOBD") == .nil then g~add(.As400JobDescription~new("QDFTJOBD", "Default job description"))
  if self~library("QUSRSYS") == .nil then self~createLibrary("QUSRSYS", "Message queues of the users")
  do x over .array~of(g, self~library("QUSRSYS")); if x~find("QSS1MRI", "*DTAARA") == .nil then x~add(.As400ReleaseArea~new("QSS1MRI", "Release of the system: system value QEMURLS")); x~find("QSS1MRI", "*DTAARA")~system = self; end
  if qsys~find("QSECOFR", "*USRPRF") == .nil then self~createUser("QSECOFR", "Security officer", .As400UserProfile~new("X")~SPECIALS)
  if qsys~find("QSYSOPR", "*MSGQ") == .nil then do; q = .As400MessageQueue~new("QSYSOPR", "Messages for the operator"); q~owner = "QSYSOPR"; qsys~add(q); end
  if g~find("QBATCH", "*SBSD") == .nil then g~add(.As400Subsystem~new("QBATCH", "Batch subsystem", "QGPL/QBATCH"))
  qsys~find("QSECOFR", "*USRPRF")~special = .As400UserProfile~new("X")~SPECIALS      /* also those that are new since the system was made */
  /* the four classes of people: who may do everything, who programs, who operates, who works */
  if qsys~find("QPGMR", "*USRPRF") == .nil then self~createUser("QPGMR", "Programmer", "*JOBCTL *SAVSYS")
  if qsys~find("QSYSOPR", "*USRPRF") == .nil then self~createUser("QSYSOPR", "System operator", "*JOBCTL *SAVSYS *SPLCTL")
  if qsys~find("QUSER", "*USRPRF") == .nil then self~createUser("QUSER", "Workstation user")
  if qsys~find("QDFTOWN", "*USRPRF") == .nil then do; u = self~createUser("QDFTOWN", "Owner of objects without one"); u~enabled = .false; end
  /* how did it end the last time?  The mark is there while the system runs (QABNORMSW; history: CPI091D) */
  mark = root"/running"; values["QABNORMSW"] = "0"
  if SysIsFile(mark) then do
    values["QABNORMSW"] = "1"; history~append(date("I") time("N") "SYSTEM *INFO CPI091D Previous ending abnormal, reason code 7 (the system lost its power, or was not powered down)."); qhst~add("*INFO", "CPI091D", "SYSTEM", "Previous ending abnormal, reason code 7 (the system lost its power, or was not powered down).")
    lost = self~mend; q = self~operatorQueue
    do n over lost; t = "File" n "had no records on the disk after the abnormal end. It is there, and it is empty."; self~noted("ALC0011", t); if q \== .nil then q~send(.As400Message~new("*INFO", "ALC0011", t)); end
  end
  else do; s = .stream~new(mark); if s~open("write replace") == "READY:" then do; s~lineOut(date("I") time("N")); s~close; end; end
  self~checkpoint; if SysIsFile(root"/cluster") then ignore = self~cluster
::method standard private                  /* commands and programs that the platform carries out itself */
  expose qsys values
  folder = filespec("location", .context~package~name)
  s = .stream~new(folder"commands.txt")
  do line over s~arrayIn
    if line~strip == "" | line~left(2) == "--" then iterate
    parse var line name "|" text "|" rest
    a = .array~new; do w over self~entries(rest); a~append(.As400Parameter~new(w)); end
    name = name~strip; c = .As400Command~new(name~strip("T", "+")~strip("T", "-"), text~strip, a); c~allowsLimited = name~right(1) == "+"; if name~right(1) == "-" then do; c~shipped = "*EXCLUDE"; c~public = "*EXCLUDE"; end
    qsys~add(c)
  end
  s~close
  do p over .array~of("QUSCRTUS Create user space", "QUSCHGUS Change user space", "QUSRTVUS Retrieve user space", "QUSDLTUS Delete user space", "QUSLOBJ List objects", "QCMDEXC Run a command", "QSNDDTAQ Send to a data queue: name, library, data, key", "QRCVDTAQ Receive from a data queue: name, library, order, key", "QCLRDTAQ Clear a data queue: name, library", "QWCRDTAA Retrieve data area", "QMHQRDQD Retrieve data queue description", "QMHRDQM Retrieve data queue message", "AMQSPUT4 Put to an MQ queue: queue, text", "AMQSGET4 Get from an MQ queue: queue", "AMQSBCG4 Browse an MQ queue: queue", "QP2SHELL Run a program of PASE: path, arguments", "QP2SHELL2 Run a program of PASE: path, arguments", "QP2TERM A terminal of PASE")
    qsys~add(.As400SystemProgram~new(p~word(1), p~subWord(2)))
  end
  s = .stream~new(folder"menus.txt"); do m over .As400Menu~read(s~arrayIn); m~attribute = "SYS"; m~public = "*USE"; qsys~add(m); end; s~close
  values["QMODEL"] = "OOREXX"; values["QCCSID"] = 37; values["QMQMSTS"] = "*ENDED"; values["QSECURITY"] = 30; values["QDECFMT"] = "."; values["QDATFMT"] = "MDY"; values["QEMURLS"] = "V7R6M0"
::method entries private                   /* KEYWORD:kind=default, at blanks outside of brackets */
  use strict arg t
  return .As400CommandReader~parts(t~strip)
/* ---- libraries ---- */
::method library                           /* or .nil */
  expose qsys
  use strict arg n
  return qsys~find(n, "*LIB")
::method libraries
  expose qsys
  return qsys~objects("*LIB")
::method shelve private                    /* the library gets its database */
  expose root name
  use strict arg lib
  lib~database = .As400LibraryDatabase~new(self~folderOf(lib)"/db", lib~name, name); lib~database~keeper = .array~of(self, lib)
  if \SysIsFileDirectory(self~folderOf(lib)) then call SysMkDir self~folderOf(lib)
::method folderOf
  expose root
  use strict arg lib
  if lib~asp \== "" then return root"/"lib~asp".ASP/"lib~name".LIB"; return root"/"lib~name".LIB"
::method createLibrary
  expose qsys
  use strict arg n, text = "", asp = ""
  if n~upper == "QTEMP" then call as400Escape "CPF2111", "QTEMP is made for each job."
  lib = .As400Library~new(n, text); lib~asp = asp; qsys~add(lib); self~shelve(lib)
  return lib
::method deleteLibrary
  expose qsys
  use strict arg lib
  qsys~remove(lib); call removeFolder self~folderOf(lib)
/* ---- an independent ASP: its libraries come and go with the device (As400PowerHa.cls) ---- */
::method cluster                           /* made at its first use, or at the start when this system is in one */
  expose cluster
  if cluster == .nil then cluster = .As400Cluster~new(self); return cluster
::method librariesOf
  use strict arg asp
  out = .array~new; do l over self~libraries; if l~asp == asp then out~append(l); end; return out
::method mountAsp                          /* all of its libraries, or none */
  expose root qsys journals history
  use strict arg asp
  folder = root"/"asp".ASP"; if \SysIsFileDirectory(folder) then call SysMkDir folder; call SysFileTree folder"/*.LIB", "L.", "DO"; names = .array~new; do i = 1 to l.0; n = filespec("name", l.i); names~append(n~left(n~length - 4)); end
  do n over names; if self~library(n) \== .nil then call as400Escape "ALC0376", asp "is not varied on: there is a library" n "in the system already."; end
  do n over names~sort
    lib = .As400Library~new(n); lib~asp = asp; f = self~folderOf(lib)"/library.txt"; if SysIsFile(f) then do; s = .stream~new(f); d = .directory~new; do line over s~arrayIn; d[line~word(1)~x2c] = line~word(2)~x2c; end; s~close; lib~restore(d); end
    qsys~add(lib); self~shelve(lib); self~load(lib)
  end
  if names~items > 0 then do l over journals~recover; self~noted("", l); end
::method unmountAsp
  expose qsys
  use strict arg asp
  do l over self~librariesOf(asp); ignore = self~write(l); do o over l~objects; self~locks~gone(o); end; qsys~release(l); end
::method stateOfAsp                        /* library -> a text that is another one when something in it was changed; what is only in memory is written first */
  use strict arg asp
  out = .directory~new; do l over self~librariesOf(asp); t = self~write(l); call SysFileTree self~folderOf(l)"/*", "F.", "FS"; do i = 1 to f.0; if f.i~right(12) == "/objects.txt" | f.i~right(12) == "/library.txt" then iterate; t = t || "0A"x || f.i; end; out[l~name] = l~database~changes"/"t; end; return out
::method newTemporary
  expose root name
  use strict arg number
  lib = .As400Library~new("QTEMP", "Library of this job"); folder = root"/QTEMP."number
  call SysMkDir folder; lib~database = .As400LibraryDatabase~new(folder"/db", "QTEMP", name)
  return lib
::method dropTemporary
  use strict arg lib
  call removeFolder lib~database~root~left(lib~database~root~length - 3)
/* ---- users ---- */
::method user                              /* or CPF2204 */
  expose qsys
  use strict arg n
  u = qsys~find(n, "*USRPRF"); if u == .nil then call as400Escape "CPF2204", "There is no user profile" n~upper"."
  return u
::method createUser
  expose qsys
  use strict arg n, text = "", special = "", currentLibrary = "QGPL", initialProgram = ""
  u = .As400UserProfile~new(n, text, special, currentLibrary, initialProgram); u~grant(u~name, "*USE")
  qsys~add(u); if u~name == "QSYSOPR" then return u
  q = .As400MessageQueue~new(n, "Messages for" n~upper); q~owner = u~name; self~library("QUSRSYS")~add(q)
  return u
::method queueOf                           /* the messages of a user */
  use strict arg n
  u = self~user(n); if u~name == "QSYSOPR" then return self~operatorQueue
  q = self~library("QUSRSYS")~find(u~name, "*MSGQ")
  if q == .nil then do; q = .As400MessageQueue~new(u~name, "Messages for" u~name); q~owner = u~name; self~library("QUSRSYS")~add(q); end
  return q
/* ---- jobs ---- */
::method newJob
  expose jobs lastJob
  use strict arg n, user, kind = "INTER"
  if user~isA(.String) then user = self~user(user)
  lastJob += 1; j = .As400Job~new(self, as400Name(n, "job name"), lastJob~right(6, "0"), user, kind)
  jobs~append(j); if kind \== "BATCH" then j~began("QINTER in QSYS")      /* a batch job begins when a subsystem takes it */
  do while jobs~items > 200; if jobs[1]~status \== "OUTQ" then leave; jobs~delete(1); end
  return j
::method jobs
  expose jobs
  return jobs
::method jobNamed                          /* number/user/name, or the name alone: the latest */
  expose jobs
  use strict arg n
  found = .nil; do j over jobs; if j~string == n~upper | j~name == n~upper | j~number == n then found = j; end
  if found == .nil then call as400Escape "CPF1070", "There is no job" n~upper"."
  return found
::method parse                             /* a command's text -> As400CommandCall */
  use strict arg job, text
  return .As400CommandReader~read(job, text)
/* The subsystems take their jobs, one after the other, whenever an interactive job is at rest.  So a run can be repeated. */
::method dispatch
  do s over self~subsystems
    if \s~active then iterate
    do n over s~queues~makeArray(" ")
      parse var n l "/" q; l = self~library(l); if l == .nil then iterate; q = l~find(q, "*JOBQ"); if q == .nil then iterate
      do while s~jobs~items < s~maxJobs
        j = q~take; if j == .nil then leave
        j~status = "ACTIVE"; s~jobs~append(j); j~began(s~name "in" s~library~name); self~finished(s, j, j~do(j~commandText))
      end
    end
  end
/* Jobs that wait at a data queue go on, when there is an entry for them or their time is over; and new batch jobs begin.  -> how many went on.
   Who drives the system calls it: the server at each turn, as400.rex while a program waits, a job at rest */
::method clustered
  expose cluster
  if \var("CLUSTER") then return .false; return cluster \== .nil
::method turn
  expose jobs turning
  if var("TURNING") then if turning then return 0
  turning = .true; done = 0; scheduled = .nil; signal on syntax name over; if self~clustered then self~cluster~tick
  do 1000                                  /* two programs that send to one another do not keep everybody else out */
    if scheduled == .nil then scheduled = .As400JobSchedule~known(self); if scheduled \== .nil then scheduled~tick(self); self~dispatch; went = 0
    do j over jobs~copy
      w = j~queueWait; if w == .nil then iterate; if \w~due then iterate
      o = j~resume; went += 1; done += 1; if j~queueWait \== .nil then iterate
      if j~kind == "BATCH" then do; s = .nil; do x over self~subsystems; if x~jobs~hasItem(j) then s = x; end; if s \== .nil then self~finished(s, j, o); end
      else if j~sitter \== .nil then j~sitter~woken(o); else j~lastOutcome = o
    end
    if went = 0 then leave
  end
  turning = .false; return done
over:
  c = condition("O"); turning = .false; raise syntax 93.900 array(as400Caught(c))
/* The program of a job waits at a data queue, and nobody serves: the system goes on until it is ready -> its outcome.  Where no other job could ever
   send, or the host's seconds are over, it is ended */
::method settle
  expose jobs
  use strict arg j
  numeric digits 20; began = time("F"); queue = j~queueWait~queue~qualified
  do forever
    ignore = self~turn; if j~queueWait == .nil then return j~lastOutcome
    why = ""; if self~callSeconds > 0 then if (time("F") - began) / 1000000 > self~callSeconds then why = "ALC0003 The program waited longer than" self~callSeconds "seconds at data queue" queue": that is all this machine gives one call."
    if why == "" then do; hope = .false; do x over jobs; if x~queueWait \== .nil then if \x~queueWait~forever then hope = .true; end; if \hope then why = "ALC0078 The program waits at data queue" queue "without an end, and no other job is here that could send."; end
    if why == "" then do; call SysSleep .05; iterate; end
    s = j~sitter; j~stop; o = .As400Outcome~new("ESCAPE", .As400Message~new("*ESCAPE", why~word(1), why~subWord(2)), .array~new); j~send(o~message); if s \== .nil then s~woken(o); return o
  end
::method finished private
  use strict arg s, j, o
  if j~queueWait \== .nil then do; if j~stream \== .nil then j~stream~keep(o); return; end      /* it stays in its subsystem */
  if j~inquiry \== .nil then do; j~status = "MSGW"; return; end
  if j~stream \== .nil then do; j~status = "ACTIVE"; o = j~stream~goOn(o); if j~queueWait \== .nil then return; if j~inquiry \== .nil then do; j~status = "MSGW"; return; end; end      /* the other commands of the job stream */
  s~jobs~removeItem(j)
  lines = .array~new; do m over j~log; lines~append(m~type~left(8) m~string); end; lines~append(""); lines~appendAll(o~lines)
  f = self~library("QGPL")~find("QPRINT", "*OUTQ")~spool("QPJOBLOG", j~string, lines)
  how = "normally"; if \o~ok then how = "abnormally:" o~message~id
  m = .As400Message~new("*COMP", "", "Job" j "ended" how"; its log is spooled file" f~number"."); m~from = j~string
  u = j~submitter; if u == .nil then u = j~user; self~queueOf(u~name)~send(m); j~end
::method reply                             /* the operator's answer to a job that waits */
  use strict arg message, answer
  j = message~job; if j == .nil then call as400Escape "CPF2422", "That message waits for no reply."
  if j~isA(.As400FailoverQuestion) then do; answer = answer~strip~upper; if answer \== "G" & answer \== "C" then call as400Escape "CPF2422", "The reply is G or C, not '"answer"'."; j~answer(answer); return; end
  answer = answer~strip~upper; if wordPos(answer, "C D") = 0 | answer~words \= 1 then call as400Escape "CPF2422", "The reply is C or D, not '"answer"'."
  message~answer = answer; message~job = .nil
  s = .nil; do x over self~subsystems; if x~jobs~hasItem(j) then s = x; end
  o = j~reply(answer); if s \== .nil then self~finished(s, j, o)
::method endedAtScreen                     /* a program that waits for a person is ended by another job */
  use strict arg j
  waited = j~queueWait \== .nil; s = j~sitter; j~stop
  if j~kind == "BATCH" then do; if waited then do x over self~subsystems; if x~jobs~hasItem(j) then self~finished(x, j, .As400Outcome~new("ESCAPE", j~log~lastItem, .array~new)); end; return; end
  if waited & s \== .nil then s~woken(.As400Outcome~new("ESCAPE", j~log~lastItem, .array~new))
  self~queueOf(j~user~name)~send(.As400Message~new("*INFO", "CPC1125", "The program of job" j "was ended by another job."))
::method subsystems
  out = .array~new; do lib over self~libraries; out~appendAll(lib~objects("*SBSD")); end
  return out
::method mq                                /* made at its first use */
  expose mq
  if mq == .nil then mq = .As400Mq~new(self)
  return mq
::method valueNames
  expose values
  a = .array~new; do n over values~allIndexes; if n~left(4) \== "ENV:" then a~append(n); end; a~append("QDATE"); a~append("QTIME"); return a~sort
::attribute callSteps                      /* so many instructions a call may take, and so many seconds (0: as long as it likes).  For the host to set: no command does */
::attribute callSeconds
::method hardware                          /* made at its first use */
  expose hardware
  if hardware == .nil then hardware = .As400Hardware~new(self)
  return hardware
::method pase                              /* made at its first use: PASE needs the virtual PC and the chip, and a system that never enters PASE does not */
  expose pase
  if \var("pase") then pase = .nil
  if pase == .nil then do
    signal on syntax name missing
    k = .Package~new("As400Pase.cls")~classes["AS400PASE"]; signal off syntax
    pase = k~new(self)
  end
  return pase
missing:
  c = condition("O"); call as400Escape "ALC0395", "PASE is not installed on this machine:" c~message "It needs oorexx_steel_cage_machines (the virtual AIX machine, ShellAix.cls) and oorexx_asm_machine in the path of ooRexx."
::method paseStarted
  expose pase
  if \var("pase") then return .false; return pase \== .nil
::method textServices                      /* made at its first use */
  expose textServices
  if textServices == .nil then textServices = .As400TextServices~new(self)
  return textServices
::method cryptography                      /* made at its first use */
  expose cryptography
  if cryptography == .nil then cryptography = .As400Cryptography~new(self)
  return cryptography
::method office                            /* made at its first use */
  expose office
  if office == .nil then office = .As400Office~new(self)
  return office
::method putValue                          /* what the platform itself remembers */
  expose values
  use strict arg n, v
  values[n] = v
::method network                           /* made at its first use */
  expose network
  if network == .nil then do; network = .As400Network~new(self); network~begin; end
  return network
::method operatorQueue                     /* QSYS/QSYSOPR: what the system asks */
  expose qsys
  return qsys~find("QSYSOPR", "*MSGQ")
/* ---- history and values.  Two things: what the jobs said since the start, in memory, and the history log QHST, which stays ---- */
::method qhst
  expose qhst
  return qhst
::method noted private                     /* the system says it itself, at its start */
  expose history qhst
  use strict arg id, text
  history~append((date("I") time("N") "SYSTEM *INFO" id)~strip text); qhst~add("*INFO", id, "SYSTEM", text)
::method record
  expose history qhst
  use strict arg job, message, lasting = .true      /* what a job says to itself does not last: that is in its job log */
  if lasting then qhst~add(message~type, message~id, job, message~text)
  l = message~at job message~type message~string
  history~append(l); do while history~items > 1000; history~delete(1); end
  if self~logger \== .nil then self~logger~info(l)
::method history
  expose history
  return history
::method value
  expose values
  use strict arg n
  select case n~upper
    when "QDATE" then return self~dateAs(date("S"), values["QDATFMT"])
    when "QTIME" then return time("L")~changeStr(":", "")~changeStr(".", "")~left(9)      /* HHMMSS and thousandths, as RTVSYSVAL gives it */
    otherwise v = values[n~upper]
  end
  if v == .nil then call as400Escape "CPF1059", "There is no system value" n~upper"."
  return v
/* yyyymmdd as the system value QDATFMT wants it: six digits, or five for the Julian form (v0.1-dev70) */
::method dateAs
  use strict arg full, form
  y = full~substr(3, 2); m = full~substr(5, 2); d = full~substr(7, 2)
  select case form
    when "YMD" then return y || m || d
    when "DMY" then return d || m || y
    when "JUL" then return y || (date("B", full, "S") - date("B", full~left(4)"0101", "S") + 1)~right(3, "0")
    otherwise return m || d || y
  end
::method setValue
  expose values qhst
  use strict arg n, v, by = "SYSTEM"
  if values[n~upper] == .nil then call as400Escape "CPF1059", "System value" n~upper "is not there, or cannot be changed."
  if n~upper == "QABNORMSW" then call as400Escape "CPF1030", "System value QABNORMSW cannot be changed."
  if wordPos(n~upper, "QCCSID QSECURITY QMODEL QMQMSTS") > 0 then call as400Escape "CPF1059", n~upper "says how this platform is made; it cannot be changed."
  if n~upper == "QEMURLS" then do; v = v~strip~upper; if wordPos(v, self~RELEASES) = 0 then call as400Escape "CPF1076", "QEMURLS is one of" self~RELEASES", not" v"."; end
  if values[n~upper] \== v then qhst~add("*INFO", "CPF1806", by, "System value" n~upper "changed from" values[n~upper] "to" v"."); values[n~upper] = v
/* environment variables of the system: a job has them from its begin */
::method environment
  expose values
  d = .directory~new; do n over values~allIndexes; if n~left(4) == "ENV:" then d[n~substr(5)~x2c] = values[n]; end; return d
::method setEnvironment                    /* .nil takes it away */
  expose values
  use strict arg n, v
  if v == .nil then values~remove("ENV:"n~c2x); else values["ENV:"n~c2x] = v
/* which release of the machine is this?  QEMURLS is a system value of ours: what uname, QSS1MRI, ENV_SYS_INFO and WRKSYSSTS say.  It takes no function away */
::constant RELEASES "V5R4M0 V6R1M0 V7R1M0 V7R2M0 V7R3M0 V7R4M0 V7R5M0 V7R6M0"
::method release
  expose values
  return values["QEMURLS"]
/* ---- over a power down ---- */
::method keep                              /* the objects of one library, now */
  use strict arg lib
  if lib~library == .nil & lib~name \== "QSYS" then return      /* not in the system yet */
  ignore = self~write(lib)
::method harden                            /* behind every command: what it made or changed is on the disk, as on a machine that keeps its objects there */
  expose settling
  if var("SETTLING") then if settling then return; settling = .true; signal on syntax name wrong
  do lib over self~libraries; ignore = self~write(lib); end; settling = .false; return
wrong: settling = .false; raise propagate
/* After a loss of power: a file whose table is not there gets it again, empty.  Its records were never written, or DLTF had begun. */
::method mend private
  expose history
  out = .array~new
  do lib over self~libraries
    if lib~asp \== "" | lib~database == .nil then iterate
    do f over lib~objects("*FILE"); if \f~isA(.As400PhysicalFile) then iterate; if lib~database~has(f~name) then iterate
      if self~mendOne(f) then out~append(lib~name"/"f~name)
    end
  end
  return out
::method mendOne private
  use strict arg f
  signal on syntax name no; f~createTable; return .true
no: return .false
::method checkpoint
  do lib over self~libraries; self~write(lib); end
  if self~paseStarted then self~pase~save
::method powerDown
  expose jobs network cluster
  if cluster \== .nil then do; cluster~goingDown("FAILED", "powered down"); .As400Interconnect~leave(self); end      /* while its lines still carry the word */
  if network \== .nil then network~end
  do j over jobs; if j~status \== "OUTQ" then j~end; end
  self~checkpoint; call SysFileDelete self~root"/running"
::method write private
  expose values lastJob written
  use strict arg lib
  out = .array~new; n = 0
  if lib~asp \== "" then do; s = .stream~new(self~folderOf(lib)"/library.txt"); s~open("write replace"); d = lib~state; do k over d~allIndexes~sort; s~lineOut(k~c2x d[k]~string~c2x); end; s~close; end
  do o over lib~objects
    if o~isA(.As400Library) then if o~asp \== "" then iterate                       /* it is in its ASP, and not in the system */
    if o~attribute == "SYS" | o~type == "*CMD" then do           /* made new at every start: kept is only who may use it */
      normal = "*USE"; if o~type == "*CMD" then normal = o~shipped
      if o~public == normal & o~authorities~items = 0 & o~list == "" & o~owner == "QSECOFR" then iterate
    end
    n += 1; out~append("OBJECT" o~class~id o~name); d = o~state
    do k over d~allIndexes~sort; out~append("" k~c2x d[k]~string~c2x); end
  end
  if lib~name == "QSYS" then do; do k over values~allIndexes~sort; out~append("VALUE" k values[k]~c2x); end; out~append("LASTJOB" lastJob); end
  out~append("COMPLETE" n)
  t = out~makeString("L", "0A"x)
  file = self~folderOf(lib)"/objects.txt"
  if \var("WRITTEN") then written = .directory~new; if written[file] == t then return t; written[file] = t      /* as it is on the disk already */
  s = .stream~new(file".new"); s~open("write replace"); s~charOut(t"0A"x); s~close
  if SysFileMove(file".new", file) \= 0 then do; call SysFileDelete file; if SysFileMove(file".new", file) \= 0 then call as400Escape "ALC0002", "The objects of" lib~name "cannot be written to" file"."; end
  return t
::method load private
  expose values lastJob
  use strict arg lib
  file = self~folderOf(lib)"/objects.txt"; if \SysIsFile(file) then return
  s = .stream~new(file); lines = s~arrayIn; s~close
  if lines~items = 0 then call as400Escape "ALC0006", file "is empty: the objects of" lib~name "were not written completely."
  if lines[lines~items]~word(1) \== "COMPLETE" then call as400Escape "ALC0006", file "has no end: the objects of" lib~name "were not written completely."
  o = .nil; d = .nil
  do line over lines
    if line~left(1) == " " then do; d[line~word(1)~x2c] = line~word(2)~x2c; iterate; end
    if d \== .nil then self~bring(lib, class, name, d)
    d = .nil; parse var line verb class name
    select case verb
      when "OBJECT" then d = .directory~new
      when "VALUE" then values[class] = name~x2c
      when "LASTJOB" then lastJob = class
      otherwise nop
    end
  end
::method bring private
  use strict arg lib, class, name, d
  if wordPos(class~upper, "AS400COMMAND AS400SYSTEMPROGRAM AS400LIBRARY AS400DATAAREA AS400DATAQUEUE AS400MESSAGEQUEUE AS400HISTORYQUEUE AS400OUTPUTQUEUE AS400JOBQUEUE AS400SUBSYSTEM AS400USERPROFILE AS400AUTHORIZATIONLIST AS400JOBSCHEDULE AS400RELEASEAREA AS400JOBDESCRIPTION AS400MESSAGEFILE AS400MENU AS400PROGRAM AS400COMPILEDMODULE AS400DISPLAYFILE AS400PRINTERFILE AS400USERSPACE AS400SOURCEFILE AS400PHYSICALFILE AS400LOGICALFILE AS400SQLVIEW AS400SAVEFILE AS400JOURNAL AS400JOURNALRECEIVER AS400FOLDER AS400DOCUMENT AS400LINEDESCRIPTION AS400CONTROLLERDESCRIPTION AS400DEVICEDESCRIPTION AS400ASPDEVICE AS400CICSGROUP AS400CICSMAPSET AS400PLIPROGRAM") = 0 then call as400Escape "ALC0006", "The objects of" lib~name "hold a" class", which is no type of this platform."
  k = wordPos(class~upper, "AS400COMMAND AS400SYSTEMPROGRAM"); if class~upper == "AS400MENU" & lib~name == "QSYS" then k = 3
  if k > 0 then do                                                             /* it is there already: only who may use it comes back */
    o = lib~find(name, word("*CMD *PGM *MENU", k)); if o == .nil then return
    if k = 3 then do; now = o~state; do x over now~allIndexes; if x == "TITLE" | x~left(1) == "O" & x \== "OWNER" then d[x] = now[x]; end; end
    o~restore(d); return
  end
  o = lib~find(name, .context~package~findClass(class)~new(name)~type)
  if o == .nil then do; o = .context~package~findClass(class)~new(name); lib~add(o); end
  o~restore(d)
/* ---- attached: a source file, or a folder of them as a library ---- */
::method attach                            /* -> .Array of lines that say what became of it */
  use strict arg job, path, libraryName = ""
  path = path~strip; do while path~length > 1 & path~right(1) == "/"; path = path~left(path~length - 1); end
  isFolder = SysIsFileDirectory(path)
  if \isFolder & \SysIsFile(path) then call as400Escape "ALC0007", "There is no file or folder" path"."
  if libraryName == "" then do; libraryName = job~currentLibrary~name; if isFolder then do; libraryName = filespec("name", path)~upper; if libraryName~right(4) == ".LIB" then libraryName = libraryName~left(libraryName~length - 4); end; end
  files = .array~of(path)
  if isFolder then do; call SysFileTree path"/*", "F.", "FO"; files = .array~new; do i = 1 to f.0; files~append(f.i); end; files = files~sort; end
  pieces = .array~new; out = .array~new
  do x over files
    if x~lower~right(7) == ".as4sav" then do; out~append(self~import(job, x, libraryName)); iterate; end
    kind = self~kindOf(x)
    if kind == "" then do
      t = filespec("name", x) "is left out: attached are sources .pf .lf .dspf .menu .clp .clle .rpg .rpgle .mi, and save files .as4sav."
      if wordPos(x~upper~substr(x~lastPos(".") + 1), "SAVF SAV PGM") > 0 then t = filespec("name", x) "is left out: a save file or a compiled program holds IBM's own form of a program, and the CPU emulator runs from source. Save files of this platform end in .as4sav."
      if \isFolder then call as400Escape "ALC0008", t
      out~append(t); iterate
    end
    pieces~appendAll(self~split(x, kind))
  end
  lib = self~library(libraryName); if lib == .nil then do; lib = self~createLibrary(libraryName, "Attached from" filespec("name", path)); lib~owner = job~user~ownerOfNew; out~append("Library" lib~name "is created."); end
  lib~require(job, "*EXECUTE *ADD"); was = job~currentLibrary; job~currentLibrary = lib
  do turn over .array~of("dds", "lf", "dspf prtf", "menu", "ibm-cl ibm-rpg ibm-rpgle ibm-mi ibm-pli ibm-cobol")
    do p over pieces; if turn~wordPos(p[1]) > 0 then out~append(self~install(job, lib, p)); end
  end
  job~currentLibrary = was
  return out
/* a save file as a file of the host */
::method import                            /* -> a line */
  use strict arg job, path, libraryName
  s = .stream~new(path); lines = s~arrayIn; s~close
  name = filespec("name", path); name = as400Name(name~left(name~length - 7)); lib = self~library(libraryName)
  if lib == .nil then do; lib = self~createLibrary(libraryName, "Attached save files"); lib~owner = job~user~ownerOfNew; end
  lib~require(job, "*EXECUTE *ADD")
  f = .As400SaveFile~new(name, "Attached"); f~take(lines); f~owner = job~user~ownerOfNew
  old = lib~find(name, "*FILE"); if old \== .nil then do; old~require(job, "*OBJEXIST"); if \old~isA(.As400SaveFile) then call as400Escape "CPF5813", old "is there, and is no save file."; self~locks~need(job, old, "*EXCL"); lib~remove(old); end
  lib~add(f); return f "has library" f~savedLibrary"; restore it with RSTLIB SAVLIB("f~savedLibrary") SAVF("f~qualified")."
::method export                            /* -> a line */
  use strict arg job, q, path
  f = job~locate(q~name, "*FILE", q~library, "*USE"); if \f~isA(.As400SaveFile) then call as400Escape "CPF3782", f~qualified "is no save file."
  ignore = f~savedLibrary; if path~lower~right(7) \== ".as4sav" then path = path".as4sav"
  if SysIsFile(path) then call as400Escape "ALC0007", path "is there already."
  s = .stream~new(path); if s~open("write replace") \== "READY:" then call as400Escape "ALC0002", path "cannot be written."
  s~charOut(f~content~makeString("L", "0A"x)"0A"x); s~close; return f~qualified "is written to" path"."
::method kindOf private
  use strict arg path
  e = path~lower~substr(path~lastPos(".") + 1)
  return word("dds lf dspf prtf menu ibm-cl ibm-cl ibm-cl ibm-rpg ibm-rpgle ibm-mi ibm-pli ibm-pli ibm-cobol ibm-cobol" , max(1, wordPos(e, "pf lf dspf prtf menu clp clle cl rpg rpgle mi pli pl1 cbl cob")))~copies(wordPos(e, "pf lf dspf prtf menu clp clle cl rpg rpgle mi pli pl1 cbl cob") > 0)
/* one file may hold several objects: each after the first behind a comment with its compiler and name */
::method split private                     /* -> .Array of .Array(language, name, lines) */
  use strict arg path, kind
  s = .stream~new(path); lines = s~arrayIn; s~close
  name = filespec("name", path); name = as400Name(name~left(name~lastPos(".") - 1))
  out = .array~new; now = .array~of(kind, name, .array~new)
  do l over lines
    l = l~strip("T", "0D"x); m = self~mark(l)
    if m \== .nil then do; if self~full(now[3]) then out~append(now); now = .array~of(m[1], m[2], .array~new); iterate; end
    now[3]~append(l)
  end
  if self~full(now[3]) then out~append(now)
  return out
::method full private
  use strict arg lines
  do l over lines; if l~strip \== "" then return .true; end
  return .false
::method mark private                      /* the same comments as the emulator's IbmLanguages */
  use strict arg line
  u = line~upper~strip; if u~left(2) \== "/*" then return .nil
  if u~substr(3)~word(1) == "CRTPRTF:" then return .array~of("prtf", as400Name(u~substr(3)~word(2)))
  if u~substr(3)~word(1) == "CRTLF:" then return .array~of("lf", as400Name(u~substr(3)~word(2)))
  do l over .IbmLanguages~languages
    if u~substr(3)~word(1) \== l[2] then iterate
    n = u~substr(3)~word(2); if n == "" | n~left(1) == "*" then return .nil
    return .array~of(l[1], as400Name(n))
  end
  return .nil
::method install private                   /* -> a line; what is refused is said and the rest goes on */
  expose commands
  use strict arg job, lib, piece
  language = piece[1]; name = piece[2]; lines = piece[3]; q = .As400Qualified~new(lib~name"/"name)
  signal on syntax name refused
  if language == "menu" then do
    t = ""
    do m over .As400Menu~read(lines); old = lib~find(m~name, "*MENU"); if old \== .nil then do; old~require(job, "*OBJEXIST"); self~locks~need(job, old, "*EXCL"); lib~remove(old); end; m~owner = job~user~ownerOfNew; lib~add(m); t = t || "0A"x || m "is created."; end
    return t~substr(2)
  end
  if wordPos(language, "dds lf dspf prtf") > 0 then do
    old = lib~find(name, "*FILE")
    if old \== .nil then do; old~require(job, "*OBJEXIST"); if old~dds~makeString == lines~makeString then return old "is as it was, with its records."
      if old~isA(.As400PhysicalFile) then call as400Escape "CPF7302", old "is there with another description; DLTF it first, its records go with it."; self~locks~need(job, old, "*EXCL"); lib~remove(old); end
    if language == "lf" then commands~newLogical(job, q, .As400LogicalFile~fromDds(name, lines, "", job))
    else if language == "dds" then commands~newTable(job, q, .As400PhysicalFile~fromDds(name, lines, "", job))
    else do; if language == "prtf" then f = .As400PrinterFile~fromDds(name, lines, "", job); else f = .As400DisplayFile~new(name, "", lines); f~owner = job~user~ownerOfNew; lib~add(f); end
    return lib~find(name, "*FILE") "is created."
  end
  o = commands~compile(job, q, language, lines, "", .true)
  return o o~attribute "is created."
refused:
  return lib~name"/"name "is NOT created." as400Caught(condition("O"))~string
::method attachSource                      /* a file as a member of a source file */
  use strict arg job, path, q
  if \SysIsFile(path) then call as400Escape "ALC0007", "There is no file" path"."
  f = job~locate(q~name, "*FILE", q~library, "*OBJOPR *ADD *UPD"); if \f~isA(.As400SourceFile) then call as400Escape "CPF3210", f~qualified "is no source file."
  s = .stream~new(path); lines = s~arrayIn; s~close; name = filespec("name", path); if name~pos(".") > 1 then name = name~left(name~lastPos(".") - 1)
  t = path~substr(path~lastPos(".") + 1)~upper; if path~pos(".") = 0 | wordPos(t, .As400Columns~TYPES) = 0 then t = ""
  f~put(name, lines, t); return f~qualified"("name~upper") has" lines~items "lines."

::routine removeFolder
  use strict arg folder
  if folder~length < 4 | \SysIsFileDirectory(folder) then return
  if folder~right(4) \== ".LIB" & folder~pos("/QTEMP.") = 0 then call as400Escape "ALC0002", folder "is no folder of a library."
  call SysFileTree folder"/*", "F.", "FOS"; do i = 1 to f.0; call SysFileDelete f.i; end
  call SysFileTree folder"/*", "D.", "DOS"; do i = d.0 to 1 by -1; call SysRmDir d.i; end
  call SysRmDir folder
