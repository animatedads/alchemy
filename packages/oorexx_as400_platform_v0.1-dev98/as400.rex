/* as400.rex - the platform from a shell.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *   rexx as400.rex FOLDER                      commands from the keyboard, one a line (QSECOFR; --user NAME)
 *   rexx as400.rex FOLDER run "COMMAND" ...    these commands
 *   rexx as400.rex FOLDER attach PATH [LIB]    a source, or a folder of sources as a library: it goes to the CPU emulator
 *   rexx as400.rex FOLDER source FILE LIB/SRCFILE    a file as a source member
 *   rexx as400.rex FOLDER stmf FILE PATH       a file of the host as a stream file, /home/x.csv
 *   rexx as400.rex FOLDER export LIB/SAVF FILE     a save file, to take to another system: attach FILE.as4sav there
 *   rexx as400.rex FOLDER paper NUMBER FILE.svg [LIB/OUTQ]   a spooled file as a picture of its paper
 *   AS400_SECONDS=5 AS400_STEPS=100000 before it: the most that one CALL may take
 *   rexx as400.rex FOLDER serve [PORT ... up to four]  5250 terminals at 127.0.0.1:2323, and FTP at 127.0.0.1:2121
 *                                             STRTCPSVR *SNMP there starts the SNMP agent at the third PORT, 1161; *IMAP mail over TLS at the fourth, 1993
 *                                             STRTCPSVR *HTTP *ADMIN there starts the web console at 127.0.0.1:2001, STRTCPSVR *HTTP NAME an HTTP server instance
 *                                             STRHOSTSVR starts what IBM's JDBC driver jt400 talks to: ports 449, 8476 and 8471
 *   rexx as400.rex FOLDER serve [PORT [PORT]] directory   the same, with a directory of its own for the passwords; FOLDER/directory/people has them
 *   AS400_LDAP_URL=ldaps://HOST AS400_LDAP_USER='uid=&USER,ou=people,dc=..' before serve: a directory checks the passwords (README)
 *   rexx as400.rex FOLDER lab ["LINE" ...]     a switch beside the system: switch ..., plug LINE PORT, unplug LINE, host NAME ADDRESS PORT, or a command
 *             and there: ibmcloud ..., edge, on INSTANCE COMMAND, desk, seen, password, run (README: An IBM i from the cloud)
 *   rexx as400.rex check FILE ...              the DDS referee: everything that is wrong in .pf .lf .dspf .prtf, by line and position
 *   rexx as400.rex FOLDER screen               a 5250 session: type NAME=value; NAME=value; KEY
 * FOLDER keeps the system; it is made when it is new. */
args = .array~new; do x over .syscargs; args~append(x); end      /* as the shell parted them */
user = "QSECOFR"; do i = args~items - 1 to 1 by -1; if args[i] == "--user" then do; user = args[i + 1]; args~delete(i + 1); args~delete(i); end; end
if args~items = 0 then do; do i = 1 to 27; say sourceline(i); end; exit 2; end
signal on syntax name failed
if args[1] == "check" then do
  bad = 0
  do i = 2 to args~items
    kind = pos(args[i]~lower~substr(args[i]~lastPos(".") + 1)~left(2), "pf lf ds pr"); kind = (kind + 2) % 3; if kind = 0 | \SysIsFile(args[i]) then do; say args[i] "is no file .pf, .lf .dspf or .prtf"; bad = 1; iterate; end
    s = .stream~new(args[i]); r = .As400DdsReferee~new("PLDW"~substr(kind, 1), s~arrayIn); s~close
    do x over r~problems; say args[i]":" x; end; if r~ok then say args[i]": no faults"; else bad = 1
  end
  exit bad
end
system = .As400System~new(args[1]); verb = "keys"; if args~items > 1 then verb = args[2]; bad = 0
do x over .array~of("STEPS", "SECONDS"); v = value("AS400_" || x, , "ENVIRONMENT"); if v == "" then iterate                 /* the most one call may take */
  if \v~datatype("W") | v < 1 then do; say "AS400_" || x "is a whole number from 1."; exit 2; end
  if x == "STEPS" then system~callSteps = v; else system~callSeconds = v
end
if verb == "screen" then do
  p = .context~package~loadPackage("As400Session.cls"); s = p~findClass("As400Session")~new(system)
  do while s~state \== "ENDED"
    say s~text; say "NAME=value; KEY (ENTER F3 PAGEDOWN), or a command alone:"; if lines() = 0 then leave
    parse pull t; if s~state == "COMMAND" & t~pos("=") = 0 & wordPos(t~upper, "F3 F12 ENTER PAGEUP PAGEDOWN") = 0 & t \== "" then t = "CMDLINE="t
    why = s~send(t); if s~state == "WAITS" then ignore = system~settle(s~job); if why \== "" then say "***" why; system~checkpoint
  end
  system~powerDown; exit 0
end
job = system~newJob("SHELL", user)
if verb == "serve" then do
  mine = .nil; if args~items > 2 then if args[args~items] == "directory" then do; mine = .As400InstanceDirectory~new(system, args[1]); args~delete(args~items); end
  ports = .array~of(2323, 2121, 1161, 1993); do i = 1 to 4; if args~items > i + 1 then do; if \args[i + 2]~datatype("W") then do; say "The port is a number."; exit 2; end; ports[i] = args[i + 2] + 0; end; end
  p = .context~package~loadPackage("As400Telnet.cls"); f = .context~package~loadPackage("As400Ftp.cls"); s = .context~package~loadPackage("As400Server.cls")
  door = as400DoorOfHost(); if mine \== .nil then do; door = mine~start; .local~as400Mine = mine; say "The names and passwords of this instance:" args[1]"/directory/people"; end; if door == .nil then door = s~findClass("As400RunPassword")~new; net = system~network; wheel = s~findClass("As400Server")
  net~server = p~findClass("As400TelnetServer")~new(system, door, ports[1]); net~server = f~findClass("As400FtpServer")~new(system, door, ports[2]); net~server = .context~package~loadPackage("As400Snmp.cls")~findClass("As400SnmpServer")~new(system, ports[3])
  own = .nil; if value("AS400_TLS_CERT", , "ENVIRONMENT") \== "" then own = .array~of(value("AS400_TLS_CERT", , "ENVIRONMENT"), value("AS400_TLS_KEY", , "ENVIRONMENT")); v = s~findRoutine("as400ImapServer")~call(system, door, ports[4], own); if v \== .nil then net~server = v
  do v over s~findRoutine("as400HostServers")~call(system, door); net~server = v; end; net~web = .As400Web~new(system, door)
  do n over .array~of("*TELNET", "*FTP"); do l over net~startServer(n); say l; end; end
  if door~isA(s~findClass("As400RunPassword")) then say "The password of this run, for every user:" door~text; else say "Passwords are checked by" door~string"; nobody else has one."; say "Telnet and FTP can be read on the way: from another machine come through ssh or XTP.  Ctrl-C ends the servers."
  signal on halt name stop
  do forever; all = .array~new; do n over net~servers; all~append(net~server(n)); end; done = wheel~turn(all, 1) + system~turn; do n over net~servers; net~server(n)~tick; end; if done > 0 then system~checkpoint; end
end
if verb == "lab" then do
  lab = .As400Lab~new(system, args[1]); n = 2; .local~as400Mine = .As400LabEnd~new(lab); signal on halt name stop
  do forever
    if args~items > 2 then do; n += 1; if n > args~items then leave; t = args[n]; end; else do; call charOut , "lab> "; if lines() = 0 then leave; parse pull t; if wordPos(t~upper~strip, "EXIT SIGNOFF") > 0 then leave; end
    a = lab~do(t); if a == .nil then do; o = settled(job, job~do(t)); if o~text \== "" then say o~text; if \o~ok then bad = 1; end; else do l over a; say l; if l~strip~left(1) == "%" then bad = 1; end; system~checkpoint
  end
  lab~powerDown; system~powerDown; exit bad
end
select case verb
  when "keys" then do forever
    call charOut , "> "; if lines() = 0 then leave
    parse pull t; if wordPos(t~upper~strip, "EXIT SIGNOFF") > 0 then leave
    o = settled(job, job~do(t)); if o~text \== "" then say o~text; system~checkpoint
  end
  when "run" then do i = 3 to args~items; o = settled(job, job~do(args[i])); if o~text \== "" then say o~text; if \o~ok then bad = 1; end
  when "attach" then do; lib = ""; if args~items > 3 then lib = args[4]; do l over system~attach(job, args[3], lib); say l; if l~pos("is NOT created") > 0 then bad = 1; end; end
  when "export" then say system~export(job, .As400Qualified~new(args[3]), args[4])
  when "paper" then do; q = "QGPL/QPRINT"; if args~items > 4 then q = args[5]; q = .As400Qualified~new(q); o = job~locate(q~name, "*OUTQ", q~library, "*USE"); f = o~spooled(args[3]); if f == .nil then do; say "There is no spooled file" args[3] "in" o~qualified; bad = 1; end; else do; if SysIsFile(args[4]) then do; say args[4] "is there already."; bad = 1; end; else do; t = .stream~new(args[4]); t~charOut(as400PaperPicture(f)); t~close; say f~name "is drawn in" args[4]; end; end; end
  when "stmf" then do; i = system~streams; h = i~find(args[4], job); s = .stream~new(args[3]); if \SysIsFile(args[3]) then do; say "There is no file" args[3]"."; bad = 1; end; else do; if h[2] then i~mine(h, job); s~open("read"); b = ""; if s~chars > 0 then b = s~charIn(1, s~chars); s~close; i~keep(h, b); if \h[2] then i~owned(h, job); say h[3] "has" b~length "bytes."; end; end
  when "source" then say system~attachSource(job, args[3], .As400Qualified~new(args[4]))
  otherwise do; say "There is no" verb; bad = 2; end
end
system~powerDown; exit bad
stop:
  if .local~hasIndex("AS400MINE") then .local["AS400MINE"]~stop; say "The servers end."; system~powerDown; exit 0
failed:
  if condition("O")~code == 4.1 then signal stop                              /* Ctrl-C inside of a method */
  say as400Caught(condition("O"))~string; exit 1
::routine settled                          /* a program that waits at a data queue: the system goes on until it is ready */
  use strict arg job, o
  if job~queueWait == .nil then return o; return job~system~settle(job)
::class As400LabEnd                        /* what Ctrl-C ends */
::method init
  expose lab
  use strict arg lab
::method stop
  expose lab
  lab~powerDown
::requires "As400System.cls"
