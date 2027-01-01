/* As400Everyday.cls - the everyday commands that people know from a printed sheet, and the table of the object types.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "As400Core.cls"
::requires "As400Types.cls"
::requires "As400Objects.cls"
::requires "As400Logical.cls"
::requires "As400Display3270.cls"
::requires "As400WorkList.cls"

::class As400EverydayCommands public mixinclass Object
::method do_dspobjtyp                      /* our own: all types of the machine, and which live here */
  use strict arg job, p
  w = .As400WorkList~new("Display Object Types", "Type      MI    Here  Library   What it is", "(no such type)"); w~option(5, "Objects of this type", "&SHOW"); t = p["TYPE"]~upper
  do r over .As400Types~rows
    if t \== "*ALL" & t \== r[1] & t \== "*HERE" | t == "*HERE" & \.As400Types~here(r[1]) then iterate
    s = ""; h = "no"; if .As400Types~here(r[1]) then do; h = "yes"; s = "WRKOBJ OBJ(*ALL/*ALL) OBJTYPE("r[1]")"; end; w~row(r[1]~left(9) r[2] "" h~left(5) r[3]~left(9) r[4], "SHOW", s)
  end
  job~work(w)
::method do_clrlib
  use strict arg job, p
  l = job~libraryNamed(p["LIB"]); if wordPos(l~name, "QSYS QGPL QUSRSYS QDOC") > 0 then call as400Escape "CPF2110", l~name "belongs to the system."
  l~require(job, "*USE"); a = .array~new; do o over l~objects; if o~isA(.As400LogicalFile) then a~insert(o, .nil); else a~append(o); end
  do f over l~objects("*FILE"); if \f~isA(.As400PhysicalFile) then iterate; do x over f~dependents; if x~library \== l then f~alone("deleted"); end; end
  do o over a; o~require(job, "*OBJEXIST"); self~system~locks~need(job, o, "*EXCL"); if wordPos(o~type, "*JRN *JRNRCV") > 0 then call as400Escape "ALC0045", o "has to be deleted on its own: DLTJRN, DLTJRNRCV."; end
  do o over a; l~remove(o); end; job~complete("Library" l~name "is empty:" a~items "objects are deleted.")
::method do_chglibl
  use strict arg job, p
  a = .array~new; do x over p["LIBL"]
    if x~text == "*NONE" then iterate; l = job~libraryNamed(x~text); l~require(job, "*USE"); if a~hasItem(l) then call as400Escape "CPF2103", "Library" l~name "is on the list twice."; a~append(l); end
  c = p["CURLIB"]~upper; if c \== "*SAME" then do; l = job~libraryNamed(c); l~require(job, "*USE"); job~currentLibrary = l; end
  job~userList~empty; job~userList~appendAll(a); job~complete("The library list is changed.")
/* the same list under the names that people know for one type */
::method listOf private
  use strict arg job, q, type
  o = .directory~new; o["OBJ"] = q; o["OBJTYPE"] = type; self~do_wrkobj(job, o)
::method do_wrkpgm
  self~listOf(arg(1), arg(2)["PGM"], "*PGM")
::method do_wrkdtaq
  self~listOf(arg(1), arg(2)["DTAQ"], "*DTAQ")
::method do_wrkmsgf
  self~listOf(arg(1), arg(2)["MSGF"], "*MSGF")
::method do_wrkjobd
  self~listOf(arg(1), arg(2)["JOBD"], "*JOBD")
::method do_wrksbsd
  self~listOf(arg(1), arg(2)["SBSD"], "*SBSD")
::method do_wrkautl
  use strict arg job, p
  if self~system~qsys~objects("*AUTL")~items = 0 then job~work(.As400WorkList~new("Work with Objects QSYS/*ALL", "Object", "(no authorization list)")); else self~listOf(job, self~qualifiedOf("QSYS/"p["AUTL"]), "*AUTL")
::method do_wrkobjpdm
  use strict arg job, p
  self~listOf(job, self~qualifiedOf(p["LIB"]"/"p["OBJ"]), p["OBJTYPE"])
::method do_wrklibpdm
  self~do_wrklib(arg(1), arg(2))
::method do_wrkmsg
  self~do_dspmsg(arg(1), arg(2))
::method do_sltcmd                         /* commands by the beginning of their names */
  use strict arg job, p
  n = p["CMD"]~upper; w = .As400WorkList~new("Select Command" n, "Command    What it does", "(no command begins so)"); w~option(5, "Parameters", "DSPCMD CMD(&C)")
  do o over self~system~qsys~objects("*CMD"); if n == "*ALL" | o~name == n | n~right(1) == "*" & o~name~abbrev(n~strip("T", "*")) then w~row(o~name~left(10) o~text, "C", o~name); end; job~work(w)
::method do_dsppgm
  use strict arg job, p
  job~show(self~find(job, p["PGM"], "*PGM")~describe)
::method do_dsplibd
  use strict arg job, p
  l = job~libraryNamed(p["LIB"]); l~require(job, "*OBJOPR"); job~show(l~describe)
::method do_chglib
  use strict arg job, p
  l = job~libraryNamed(p["LIB"]); l~require(job, "*OBJMGT"); l~text = p["TEXT"]; l~touched; job~complete("Library" l~name "is changed.")
::method do_chgobjd
  use strict arg job, p
  t = .As400Types~must(p["OBJTYPE"]); o = job~locate(p["OBJ"]~name, t, p["OBJ"]~library, "*OBJMGT"); if o~isA(.As400SystemProgram) then call as400Escape "CPF2105", o~qualified "belongs to the system."; o~text = p["TEXT"]; o~touched; job~complete("Object" o~qualified "type" t "is changed.")
::method do_dltobj                         /* each by the command of its type, so with everything that belongs to it */
  use strict arg job, p
  a = self~matching(job, p); if a~items = 0 then call as400Escape "CPF2105", "There is no" p["OBJ"]~name "type" p["OBJTYPE"]~upper"."
  n = 0; do o over a; q = o~qualified; if o~library~library == .nil then q = "QTEMP/"o~name; c = self~verbFor(o, q, "D"); if c == "" then call as400Escape "CPF2105", o~qualified "type" o~type "is not deleted by a command here."
    r = job~do(c, .false); if \r~ok then call as400Escape r~message~id, r~message~text n "deleted before that."; n += 1; end
  job~complete(n "objects are deleted.")
::method do_clrjobq
  use strict arg job, p
  q = job~locate(p["JOBQ"]~name, "*JOBQ", p["JOBQ"]~library, "*NONE"); if q~owner \== job~userName then self~special(job, "Job queue" q~qualified, "*JOBCTL"); a = q~jobs; do j over a; q~drop(j); j~end; end; job~complete("Job queue" q~qualified "is empty:" a~items "jobs are gone.")
::method do_dltjobq
  use strict arg job, p
  q = self~find(job, p["JOBQ"], "*JOBQ", "*OBJEXIST"); if q~items > 0 then call as400Escape "CPF3324", q~qualified "has jobs: CLRJOBQ first."
  do s over self~system~subsystems; if s~queues~wordPos(q~qualified) > 0 then call as400Escape "CPF3324", "Subsystem" s~name "takes its jobs from" q~qualified"."; end; self~delete(job, p["JOBQ"], "*JOBQ")
::method do_clroutq
  use strict arg job, p
  q = self~find(job, p["OUTQ"], "*OUTQ", "*CHANGE"); a = q~files~section(1); do f over a; ignore = self~spooledFile(job, q, f~number); end; do f over a; q~drop(f); end; q~touched; job~complete("Output queue" q~qualified "is empty:" a~items "spooled files are deleted.")
::method do_chgjobd
  use strict arg job, p
  d = self~find(job, p["JOBD"], "*JOBD", "*OBJMGT"); if p["INLLIBL"]~items > 0 then do; t = ""; do x over p["INLLIBL"]; ignore = job~libraryNamed(x~text); t = t x~text; end; d~libraries = t~strip; end
  if p["TEXT"] \== "" then d~text = p["TEXT"]; d~touched; job~complete("Job description" d~qualified "is changed.")
::method do_rmvmsgd
  use strict arg job, p
  self~find(job, p["MSGF"], "*MSGF", "*OBJOPR *DLT")~drop(p["MSGID"]); job~complete("Message" p["MSGID"]~upper "is removed.")
::method do_chgmsgd
  use strict arg job, p
  f = self~find(job, p["MSGF"], "*MSGF", "*OBJOPR *ADD *DLT"); t = ""; do x over p["FMT"]; t = t x~text; end; f~drop(p["MSGID"]); f~put(p["MSGID"], p["MSG"], t~strip); job~complete("Message" p["MSGID"]~upper "is changed.")
::method do_chgautle
  use strict arg job, p
  l = job~locate(p["AUTL"], "*AUTL", "QSYS", "*OBJMGT"); if \l~authorities~hasIndex(p["USER"]) & p["USER"] \== "*PUBLIC" then call as400Escape "CPF2281", p["USER"] "is not on the list" l~name": ADDAUTLE."; self~do_addautle(job, p)
::method do_crtbndcl
  use strict arg job, p
  self~do_crtclpgm(job, p)
::constant DUPLICATED "AS400DATAAREA AS400PROGRAM AS400COMPILEDMODULE AS400DISPLAYFILE AS400PRINTERFILE AS400USERSPACE AS400SOURCEFILE AS400PHYSICALFILE AS400JOBDESCRIPTION AS400MESSAGEFILE AS400MENU"
::method do_crtdupobj
  use strict arg job, p
  o = job~locate(p["OBJ"], .As400Types~must(p["OBJTYPE"]), p["FROMLIB"], "*USE"); if self~DUPLICATED~wordPos(o~class~id~upper) = 0 then call as400Escape "CPF2105", o "is not of a kind that is duplicated here."
  n = p["NEWOBJ"]~upper; if n == "*OBJ" then n = o~name; to = p["TOLIB"]~upper; if to == "*FROMLIB" then to = o~library~name; q = self~qualifiedOf(to"/"n)
  physical = o~isA(.As400PhysicalFile); if physical then if o~flat & n \== o~name then call as400Escape "CPF2132", o~qualified "has its name as its field; its duplicate keeps the name."
  d = o~state; new = o~class~new(n); new~restore(d); if o~type == "*FILE" then new~journal = ""; if o~isA(.As400Program) then new~adopts = .false; stamp = date("I") time("N"); new~created = stamp; new~changed = stamp
  if \physical then do; self~place(job, q, new); return; end
  self~system~locks~need(job, o, "*SHRRD"); self~newTable(job, q, new); if p["DATA"] == "*YES" then do; r = o~rows; if r~items > 0 then new~add(r); job~complete(r~items "records are copied."); end
/* the keys of a 3270 (IBM: CPF8701 anywhere else) */
::method keyboardOf private
  use strict arg job
  if job~keyboard == .nil then call as400Escape "CPF8701", "This display is no 3270; its keys are what they say."; return job~keyboard
::method do_dspkbdmap
  use strict arg job, p
  l = self~keyboardOf(job)~help; l~delete(l~last); l~delete(1); job~show(l)
::method do_chgkbdmap                      /* until the sign off */
  use strict arg job, p
  k = self~keyboardOf(job); new = k~map~copy; words = .As400Display3270~KEYMAP; n = 0
  do i = 1 to 24
    v = p["PF"i]~upper~strip("L", "*"); if v == "SAME" then iterate; n += 1; if v == "DFT" then v = words~word(i); if v == "UP" then v = "PAGEDOWN"; if v == "DOWN" then v = "PAGEUP"
    good = wordPos(v, words) > 0; if v~left(1) == "F" & v~substr(2)~datatype("W") then good = v~substr(2) >= 1 & v~substr(2) <= 24
    if \good then call as400Escape "CPD0084", "PF"i "takes *F1 to *F24, *HELP *HLP3270 *CLEAR *PRINT *DOWN *UP *RESET *SYSREQ *NONE or *DFT, not" p["PF"i]"."
    if v~left(1) == "F" then v = "F" || v~substr(2) + 0; new[i] = v
  end
  k~map = new; job~complete(n "keys are changed.")
::method do_dspdbr
  use strict arg job, p
  f = self~table(job, p["FILE"], "*OBJOPR"); do g over f~physicals; d = g~dependents; if d~items = 0 then job~show("(no file is over" g~qualified")"); do x over d; job~show(x~qualified~left(22) x~text); end; end
::method do_rgzpfm
  use strict arg job, p
  f = self~table(job, p["FILE"], "*OBJOPR *OBJMGT"); self~system~locks~need(job, f, "*EXCL"); job~complete("File" f~qualified "has no deleted records: here a deleted record leaves no place behind.")
::method do_runsqlstm                      /* statements with ; between; what is wrong ends it, and what was done stays, or is under commitment control */
  use strict arg job, p
  t = ""; q = .false; all = .array~new
  do l over self~sourceOf(job, p["SRCFILE"], p["SRCMBR"], p["SRCMBR"])
    k = 1; do while k <= l~length
      c = l~substr(k, 1); if c == "'" then q = \q
      if \q & l~substr(k, 2) == "--" then leave
      if c == ";" & \q then do; all~append(t~strip); t = ""; end; else t = t || c
      k += 1; end
    t = t" "
  end
  all~append(t~strip); if q then call as400Escape "SQL0010", "A quote is not closed."; n = 0
  level = p["COMMIT"]; whole = job~commitment == .nil & level \== .nil & wordPos(level, "*NONE *NC *JOB") = 0; signal on syntax name wrong
  if whole then job~system~commands~startCommitment(job)
  do s over all; if s == "" then iterate; n += 1; d = .directory~new; d["SQL"] = s; d["COMMIT"] = level; self~do_runsql(job, d); end
  if whole then do; ignore = job~system~journals~commit(job); job~commitment = .nil; end
  job~complete(n "statements were run."); return
wrong:
  m = as400Caught(condition("O")); if whole & job~commitment \== .nil then do; ignore = job~system~journals~rollback(job); job~commitment = .nil; end
  call as400Escape m~id, m~text "(statement" n")"
/* jobs and the system */
::method do_dspjob
  use strict arg job, p
  j = job; if p["JOB"] \== "*" then j = self~controlled(job, p["JOB"])
  job~show("Job  . . . . :" j "  " j~kind j~status); job~show("Job date . . :" j~date~right(4)j~date~left(2)); t = ""; do l over j~libraryList; t = t l~name; end; job~show("Library list :"t); job~show("Current  . . :" j~currentLibrary~name)
  r = "(none)"; if j~run \== .nil then r = j~run~program~qualified "waits at its screen"; job~show("Program  . . :" r)
  do a over j~activations; t = ""; do n over a~files~allIndexes~sort; t = t a~files[n]~qualified; end; job~show("Active . . . :" a~program~qualified "keeps its storage" || copies(", open:"t, t \== "")); end
  d = j~commitment; if d \== .nil then do; job~show("Commitment . :" d~level "with" self~system~journals~records(d) "changes that are not final"); f = .set~new; do x over d~pending; if f~hasIndex(x[2]~object) then iterate; f~put(x[2]~object); job~show("  " x[2]~object "journaled to" x[1]~qualified); end; end
::method do_rclrsc
  use strict arg job, p
  n = job~reclaim; job~complete(n "programs that were active are ended, and their files closed.")
::method do_wrkjob
  use strict arg job, p
  self~do_dspjob(job, p)
::method do_wrksbmjob
  use strict arg job, p
  self~jobList(job, "Work with Submitted Jobs", job~userName, "*ALL", "BATCH")
::method do_wrksbs
  use strict arg job, p
  w = .As400WorkList~new("Work with Subsystems", "Subsystem  Library    State   Jobs  Max  Queues"); w~option(4, "End", "ENDSBS SBSD(&SBS)")~option(5, "Description", "DSPOBJD OBJ(&SBS) OBJTYPE(*SBSD)")~option(6, "Start", "STRSBS SBSD(&SBS)")
  do s over self~system~subsystems; w~row(s~name~left(10) s~library~name~left(10) word("ended active", 1 + s~active)~left(7) s~jobs~items~right(4) s~maxJobs~right(4) "" s~queues, "SBS", s~qualified); end; job~work(w)
::method do_wrksyssts                      /* what the platform knows of itself; processor and disk belong to the host */
  use strict arg job, p
  s = self~system; a = .directory~new; a["ACTIVE"] = 0; a["JOBQ"] = 0; a["MSGW"] = 0; a["OUTQ"] = 0; do j over s~jobs; if a[j~status] \== .nil then a[j~status] += 1; end; n = 0; do l over s~libraries; n += l~objects~items; end
  job~show("System . . . :" s~name "  AlchemyOS4" s~module_version", as" s~release); job~show("Jobs . . . . :" a["ACTIVE"] "active," a["JOBQ"] "in a job queue," a["MSGW"] "wait for a reply," a["OUTQ"] "ended")
  job~show("Libraries  . :" s~libraries~items "with" n "objects"); job~show("Subsystems . :" s~subsystems~items); job~show("Disks . . . . : WRKDSKSTS.  Processor: WRKHDWRSC *PRC. How busy the host is, is not measured here.")
::method do_wrksysval
  use strict arg job, p
  w = .As400WorkList~new("Work with System Values", "Value      Now"); w~option(2, "Change, VALUE() below", "CHGSYSVAL SYSVAL(&VAL)")~option(5, "Display", "DSPSYSVAL SYSVAL(&VAL)"); do n over self~system~valueNames; w~row(n~left(10) self~system~value(n), "VAL", n); end; job~work(w)
::method do_wrkcfgsts
  use strict arg job, p
  t = p["CFGTYPE"]; w = .As400WorkList~new("Work with Configuration Status" t, "Name       Type   Status      Text", "(nothing is configured)"); w~option(1, "Vary on", "VRYCFG CFGOBJ(&OBJ) CFGTYPE(&TYPE) STATUS(*ON)")~option(2, "Vary off", "VRYCFG CFGOBJ(&OBJ) CFGTYPE(&TYPE) STATUS(*OFF)")
  self~system~network~look; do o over self~system~network~configured; k = o~type~left(4); if t \== "*ALL" & t \== k then iterate; w~row(o~name~left(10) k~left(6) o~status~left(11) o~text~left(40), "OBJ", o~name, "TYPE", k); end; job~work(w)
::method do_cfgtcp
  use strict arg job, p
  self~do_wrknet(job, p)
::method do_dspneta
  use strict arg job, p
  job~show("System name  :" self~system~name); n = self~system~network; job~show("Servers may listen at" n~reach); do i over n~interfaces; job~show("Interface  . :" i[1]~left(16) i[2]~left(12) i[3]); end
  a = .nil; do x over n~servers; v = n~server(x); if v \== .nil then a = v~authenticator; end; if a \== .nil then job~show("Passwords  . : checked by" a~string)
/* messages, users, output */
::method do_wrkmsgd
  use strict arg job, p
  f = self~find(job, p["MSGF"], "*MSGF"); m = p["MSGID"]~upper; w = .As400WorkList~new("Work with Message Descriptions" f~qualified, "Message  Text", "(no messages)"); w~option(5, "Display", "DSPMSGD RANGE(&ID) MSGF("f~qualified")")
  do i over f~identifiers; if m == "*ALL" | m == i | m~right(1) == "*" & i~abbrev(m~strip("T", "*")) then w~row(i "" f~message(i)~left(62), "ID", i); end; job~work(w)
::method do_dspusrprf
  use strict arg job, p
  u = self~system~user(p["USRPRF"]); if u~name \== job~userName then do; self~special(job, "The profile of another user", "*SECADM"); u~require(job, "*READ"); end
  job~show("User profile :" u~name "  " word("*DISABLED *ENABLED", 1 + u~enabled) u~text); s = u~special; if s == "" then s = "*NONE"; job~show("Special  . . :" s); g = u~group; if g == "" then g = "*NONE"; job~show("Group  . . . :" g)
  job~show("Current  . . :" u~currentLibrary); i = u~initialProgram; if i == "" then i = "*NONE"; job~show("Program  . . :" i "  menu" u~initialMenu); job~show("Limited  . . :" word("*NO *YES", 1 + u~limited)); job~show("Job descr. . :" u~jobDescription)
::method do_wrkusrprf
  use strict arg job, p
  m = p["USRPRF"]~upper; w = .As400WorkList~new("Work with User Profiles", "User       Status     Text", "(no profile that you may see)"); w~option(2, "Change", "CHGUSRPRF USRPRF(&USER)")~option(4, "Delete", "DLTUSRPRF USRPRF(&USER)")~option(5, "Display", "DSPUSRPRF USRPRF(&USER)")
  do u over self~system~qsys~objects("*USRPRF"); if \(m == "*ALL" | m == u~name | m~right(1) == "*" & u~name~abbrev(m~strip("T", "*"))) then iterate; if job~rightsTo(u)~items > 0 | u~name == job~userName then w~row(u~name~left(10) word("*DISABLED *ENABLED", 1 + u~enabled)~left(10) u~text~left(50), "USER", u~name); end; job~work(w)
::method do_cpysplf                        /* into a member of a source file */
  use strict arg job, p
  f = self~find(job, p["TOFILE"], "*FILE", "*OBJOPR *ADD *UPD"); if \f~isA(.As400SourceFile) then call as400Escape "CPF3210", f~qualified "is no source file."
  l = self~spooledFile(job, self~find(job, p["OUTQ"], "*OUTQ"), p["SPLNBR"])~lines; a = .array~new; do x over l; a~append(x~changeStr("0C"x, "")); end; f~put(p["TOMBR"], a); job~complete(a~items "lines are in" f~qualified"("p["TOMBR"]").")
