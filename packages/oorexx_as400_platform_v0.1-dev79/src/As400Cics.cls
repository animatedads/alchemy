/* As400Cics.cls - CICS/400: resource groups, a control region, the shell of a user, tasks, and what EXEC CICS does.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * No thread waits.  A shell stands in its job as a System/36 procedure does: a transaction is a program that runs, and when it is over
 * As400Job~goOn goes on here.  Between two transactions the shell itself waits at the screen (As400CicsKeyboard).
 * The terminal is a 3270 as far as programs see it: fields with an attribute byte before them, and what was typed comes back alone.  What the
 * person sees is a display file, made anew for each screen, so every 5250 of the platform shows it.
 * Commands and behaviour: IBM's CICS for iSeries Administration and Operations Guide SC41-5455 ("Adm") and Application Programming Guide
 * SC41-5454 ("App").  No text of IBM is here, and nothing was compared with CICS/400.  Message numbers ALC0385 to ALC0399 are ours. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Database.cls"
::requires "As400WorkList.cls"
::requires "As400CicsText.cls"
::requires "As400Emulator.cls"

/* ---- what is kept: groups and map sets.  A physical map is a *USRSPC, as IBM says (App 141): its bytes are the source, 80 to a line.  On the
   machine a group is a set of members in files AAEG...; here it is one *USRSPC of the attribute CICSGRP, whose own byte says nothing ---- */
::class As400CicsGroup public subclass As400UserSpace inherit As400CicsModule
::attribute entries get                    /* "PCT ORDR" -> .Directory of its parameters */
::method init
  expose entries
  use strict arg name, text = ""
  self~init:super(name, text); self~attribute = "CICSGRP"; entries = .directory~new
::method of                                /* the entries of a table, by name */
  expose entries
  use strict arg table
  out = .array~new; do k over entries~allIndexes~sort; if k~word(1) == table then out~append(entries[k]); end; return out
::method describe
  expose entries
  out = self~describe:super; do k over entries~allIndexes~sort; t = k; d = entries[k]; do x over d~allIndexes~sort; if x \== "NAME" & d[x] \== "" then t = t x"("d[x]")"; end; out~append(t); end; return out
::method state
  expose entries
  d = self~state:super; do k over entries~allIndexes; t = ""; do x over entries[k]~allIndexes; t = t || x"="entries[k][x]~c2x" "; end; d["E."k] = t; end; return d
::method restore
  expose entries
  use strict arg d
  do k over d~allIndexes; if k~left(2) \== "E." then iterate; e = .directory~new; do w over d[k]~strip~makeArray(" "); parse var w x "=" v; e[x] = v~x2c; end; entries[k~substr(3)] = e; end; self~restore:super(d)
::class As400CicsMapSet public subclass As400UserSpace inherit As400CicsModule
::method init
  expose set was
  use strict arg name, text = "", lines = (.array~new)
  set = .nil; was = ""; self~init:super(name, text, max(1, lines~items * 80), "40"x, "CICSMAP"); at = 1; do l over lines; self~write(at, as400ToBytes(l~left(80))); at += 80; end
::method set                               /* As400BmsSet: of what is in the space now, a program may have changed it */
  expose set was
  b = self~read(1, self~size); if set == .nil | b \== was then do; l = .array~new; do i = 1 to b~length by 80; l~append(fromEbcdic(b~substr(i, 80))~strip("T")); end; set = .As400BmsSet~new(l); was = b; end; return set
::method describe
  out = self~describe:super; do m over self~set~maps; out~append("Map" m~name~left(8) m~fields~items "fields, symbolic map of" m~size "bytes"); end; return out

/* ---- a control region ---- */
::class As400CicsRegion public inherit As400CicsModule
::attribute name get
::attribute system get
::attribute tables get                     /* "PCT ORDR" -> .Directory: the entry as it was installed, and STATUS */
::attribute shells get
::attribute storage get                    /* temporary storage: queue -> .Array of bytes */
::attribute transient get                  /* destination -> .Array of bytes */
::attribute due get                        /* .Array of .Directory: what START and trigger levels ask for */
::attribute log get
::attribute held get                       /* file and key -> the shell that reads it for update */
::attribute owned get                      /* resources of ENQ -> the shell */
::attribute ending
::method init
  expose name system tables shells storage transient due log held owned tasks
  use strict arg name, system
  tables = .directory~new; shells = .array~new; storage = .directory~new; transient = .directory~new; due = .array~new; log = .array~new; held = .directory~new; owned = .directory~new; tasks = 0; self~ending = .false
::method install
  expose tables
  use strict arg group
  do k over group~entries~allIndexes; if wordPos(k~word(1), "PCT PPT FCT DCT TST") = 0 then iterate; tables[k] = group~entries[k]~copy; end
::method entry
  expose tables
  use strict arg table, name
  return tables[table name~strip]
::method of
  expose tables
  use strict arg table
  out = .array~new; do k over tables~allIndexes~sort; if k~word(1) == table then out~append(tables[k]); end; return out
::method nextTask
  expose tasks
  tasks += 1; return tasks
::method note                              /* the log of the region: CSMT is the name that CICS has for it */
  expose log system name
  use strict arg text
  log~append(date("I") time("N") text); if log~items > 1000 then log~delete(1); system~record("CICS" name, .As400Message~new("*INFO", "ALC0386", text))
::method leftBy                            /* what a task held is free */
  expose held owned
  use strict arg shell
  do d over .array~of(held, owned); do k over d~allIndexes; if d[k] == shell then d~remove(k); end; end

/* ---- a task: one transaction from its start to its end ---- */
::class As400CicsTask public inherit As400CicsModule
::attribute transaction
::attribute number
::attribute program                        /* the one that has control */
::attribute startCode                      /* TD typed at a terminal, S START, SD with data, QD trigger level */
::attribute area                           /* COMMAREA in bytes, or .nil */
::attribute next                           /* .Array(program, area) of XCTL, or .nil */
::attribute goesOn                         /* .Array(transaction, area, immediate) of RETURN TRANSID, or .nil */
::attribute levels                         /* of LINK: .Array of .Array(program, EIBCALEN) */
::attribute data                           /* for RETRIEVE: .Array of bytes */
::attribute terminal                       /* does it have one? */
::attribute browses                        /* file/REQID -> .Array(key, place or 0, generic length) */
::attribute updates                        /* file -> .Array(entry, key) read for update */
::attribute places                         /* TS queue -> the item that was read last */
::attribute changes                        /* what a ROLLBACK does with recoverable queues: .Array of .Array(TS or TD, name, how it was) */
::attribute ignored                        /* .Set of conditions */
::attribute abend                          /* its code, or "" */
::method init
  use strict arg transaction, number, startCode, terminal
  self~transaction = transaction; self~number = number; self~startCode = startCode; self~terminal = terminal; self~program = ""; self~area = .nil; self~next = .nil; self~goesOn = .nil; self~levels = .array~new; self~data = .array~new
  self~browses = .directory~new; self~updates = .directory~new; self~places = .directory~new; self~changes = .array~new; self~ignored = .set~new; self~abend = ""

/* ---- a field as it stands on the screen ---- */
::class As400CicsField public inherit As400CicsModule
::attribute name
::attribute at                             /* of its attribute byte, from 0 */
::attribute size
::attribute text
::attribute protected
::attribute numeric
::attribute shade                          /* NORM BRT DRK */
::attribute tag                            /* the modified data tag */
::attribute cursor
::attribute color
::attribute light
::attribute emptied                        /* somebody typed it empty */
::method init
  use strict arg at, size, text
  self~at = at; self~size = size; self~text = text; self~name = ""; self~protected = .true; self~numeric = .false; self~shade = "NORM"; self~tag = .false; self~cursor = .false; self~color = ""; self~light = ""; self~emptied = .false
::method flags                             /* ATTRB: with any word it is UNPROT and NORM unless another word says so (App 568) */
  use strict arg f
  self~protected = f~wordPos("ASKIP") + f~wordPos("PROT") > 0; self~numeric = f~wordPos("NUM") > 0 | f~wordPos("ASKIP") > 0; self~shade = "NORM"; if f~wordPos("BRT") > 0 then self~shade = "BRT"; if f~wordPos("DRK") > 0 then self~shade = "DRK"; self~tag = f~wordPos("FSET") > 0; self~cursor = f~wordPos("IC") > 0
::method byte                              /* the attribute byte of a 3270, as DFHBMSCA has it: 20 protected, 10 numeric, 08 bright, 0C dark, 01 modified */
  use strict arg b
  n = b~c2d; self~protected = n~d2c~bitAnd("20"x) \== "00"x; self~numeric = b~bitAnd("10"x) \== "00"x; k = b~bitAnd("0C"x); self~shade = "NORM"; if k == "08"x then self~shade = "BRT"; if k == "0C"x then self~shade = "DRK"; self~tag = b~bitAnd("01"x) \== "00"x

/* ---- the shell of a user ---- */
::class As400CicsShell public inherit As400CicsModule
::attribute region get
::attribute job get
::attribute task get
::attribute waits get                      /* does a program wait at the terminal in the middle of an EXEC CICS? */
::attribute single                         /* TRANID(xxxx): one transaction, and the shell is over */
::attribute leaving
::method init
  expose region job task waits fields aid cursor fresh pending shown eib lines message started logOff
  use strict arg region, job
  task = .nil; waits = .false; fields = .array~new; aid = "ENTER"; cursor = 0; fresh = .false; pending = .nil; shown = .nil; lines = .nil; message = ""; self~entry = .nil; self~single = .false; self~leaving = .false; logOff = .false; eib = .directory~new; self~clearEib
::method clearEib private
  expose eib
  eib~empty; do n over .array~of("CALEN", "RESP", "RESP2", "DATE", "TIME", "CPOSN", "TASKN"); eib[n] = 0; end; eib["AID"] = "7D"x; do n over .array~of("TRNID", "TRMID", "DS", "RSRCE"); eib[n] = ""; end
::method active                            /* is this shell there? */
  expose region
  return region~shells~hasItem(self)
::method enter
  expose region job started
  region~shells~append(self); started = .false; if job~commitment == .nil then do; job~system~commands~startCommitment(job); started = .true; end
::method first                             /* without a display there is no terminal, only what DATA brings.  DATA of STRCICSUSR is what the first RECEIVE gets */
  expose fields
  use strict arg name, data
  if data == "" then data = name; f = .As400CicsField~new(1, max(1, data~length), data); f~protected = .false; f~tag = .true; fields~empty; fields~append(f); self~begin(name, .nil, "TD", self~job~workstation \== .nil, .array~new, .true)
::method terminalId                        /* autoinstall takes it from the device; here it is T and the last three figures of the job's number */
  expose job
  return "T"job~number~right(3, "0")
/* on and on, until somebody has to do something */
::method go
  expose job task region pending fresh message fields aid logOff
  do forever
    if job~run \== .nil then return
    if task \== .nil then do; self~over; iterate; end
    if self~leaving then leave
    d = self~itsTurn; if d \== .nil then do; self~begin(d["TRANSID"], .nil, d["CODE"], d["TERMINAL"], d["DATA"]); iterate; end
    if pending \== .nil then if pending[3] then do; p = pending; pending = .nil; aid = "ENTER"; self~begin(p[1], p[2], "TD", .true, .array~new); iterate; end
    if self~single & pending == .nil then leave
    if fresh then do; self~typed; iterate; end
    if job~workstation == .nil then do; if message \== "" then job~show(message); leave; end
    job~await(.As400CicsKeyboard~new(self)); if fresh then iterate; return
  end
  self~leave
::method leave                             /* the shell is over */
  expose region job started task logOff message
  if \self~active then return
  region~leftBy(self); region~shells~removeItem(self); if started then job~system~commands~endCommitment(job); job~forgetLines; if message \== "" then job~show(message)
  if region~ending & region~shells~items = 0 then job~system~commands~regionOver(region); if logOff then job~signedOff = .true
::method drop                              /* the job is ended from outside, or its program was */
  expose task job
  if task \== .nil then do; signal on syntax name done; ignore = job~system~journals~rollback(job); end
done:
  task = .nil; self~leave
/* ---- transactions ---- */
::method itsTurn private                   /* what START or a trigger level asked for, when its time has come: for this terminal, or for none */
  expose region pending
  numeric digits 20; do i = 1 to region~due~items; d = region~due[i]; if d["AT"] > time("F") then iterate; if d["TERMID"] \== "" & (d["TERMID"] \== self~terminalId | pending \== .nil) then iterate
    if d["TERMID"] == "" & region~entry("PCT", d["TRANSID"]) == .nil then do; region~due~delete(i); region~note("Transaction" d["TRANSID"] "was started and is not defined."); return .nil; end; region~due~delete(i); return d; end
  return .nil
::method typed private                     /* a key was pressed, and no task waits for it */
  expose pending fresh fields message lines aid
  fresh = .false; message = ""
  if pending \== .nil then do; p = pending; pending = .nil; self~begin(p[1], p[2], "TD", .true, .array~new, .true); return; end
  t = self~said~strip
  if t == "" then do; fields~empty; lines = .nil; return; end                 /* nothing typed: the screen is cleared, as the CLEAR key does */
  self~begin(t~left(4)~word(1)~upper, .nil, "TD", .true, .array~new, .true)
::method begin
  expose region task job message aid cursor eib fresh lines input
  use strict arg name, area, code, terminal, data, typed = .false
  name = name~strip~upper; e = region~entry("PCT", name); input = typed
  if e == .nil then do; if self~supplied(name) then return; message = "ALC0386: Transaction" name "is not defined in region" region~name"."; return; end
  if e["STATUS"] == "*DISABLED" then do; message = "ALC0386: Transaction" name "is disabled."; return; end
  if e["UCTRN"] == "*YES" then self~capitals; task = .As400CicsTask~new(name, region~nextTask, code, terminal); task~data = data; task~area = area; lines = .nil; job~forgetLines
  self~clearEib; eib["TRNID"] = name; if terminal then eib["TRMID"] = self~terminalId; eib["TASKN"] = task~number; self~clock; eib["AID"] = .As400CicsVerbs~aid(aid); eib["CPOSN"] = cursor
  self~program(e["PGMID"], area)
::method capitals private
  expose fields
  do f over fields; if f~tag & \f~protected then f~text = f~text~upper; end
::method clock private
  expose eib
  d = date("S"); eib["DATE"] = "0"d~substr(3, 2) || date("D")~right(3, "0"); parse value time() with h ":" m ":" s; eib["TIME"] = "0"h || m || s
::method objectOf private                  /* a program of the PPT -> *PGM, or a word for what is wrong */
  expose region job
  use strict arg name
  e = region~entry("PPT", name); if e == .nil then return "is not defined"; if e["CICSMAP"] == "*YES" then return "is a map set"; if e["STATUS"] == "*DISABLED" then return "is disabled"
  o = e["PGMOBJ"]; if o == "" then o = "*LIBL/"name; parse var o l "/" n; signal on syntax name none; o = job~locate(n, "*PGM", l, "*NONE"); if \o~isA(.As400Program) then return "is no program of a user"; return o
none:
  return "has no object" o
::method program private                   /* it gets control on the highest level */
  expose task job region eib
  use strict arg name, area
  o = self~objectOf(name); task~program = name
  if o~isA(.String) then do; self~failed("APCT", "Program" name o"."); return; end
  a = .array~new; eib["CALEN"] = 0; if area \== .nil then eib["CALEN"] = area~length
  if self~parametersOf(o) = 1 then do; b = area; if b == .nil then b = ""; x = .As400Argument~new(""); x~bytes = b; a~append(x); end
  job~forget(o); signal on syntax name wrong; job~call(o, a); return          /* a task begins with the storage as the program was made: what a task before it left does not count */
wrong:
  self~abended(as400Caught(condition("O")))
::method parametersOf private              /* 0 or 1: a program that takes a COMMAREA has one parameter */
  use strict arg o
  if o~language == "ibm-cobol" then do; do l over o~lines; u = l~upper; if u~pos("PROCEDURE") > 0 & u~pos("DIVISION") > 0 then return (u~pos("USING") > 0); end; return 0; end
  if o~language == "ibm-cl" then do; do s over as400ClStatements(o~lines)[1]; if s~word(1)~upper~strip("T", "(") == "PGM" | s~upper~left(4) == "PGM(" then return min(1, s~pos("&")); end; return 0; end
  k = 0; on = .false; do l over o~lines; u = l~upper; if u~substr(6, 1) \== "C" | u~substr(7, 1) == "*" then iterate; if u~substr(28, 5)~strip == "PLIST" then on = u~substr(18, 10)~strip == "*ENTRY"; else if on & u~substr(28, 5)~strip == "PARM" then k += 1; else on = .false; end; return min(k, 1)
::method abended                           /* a program ended with an escape message */
  expose task
  use strict arg m
  if task == .nil then return; code = task~abend; if code == "" then code = "ASRA"; t = m~string; if m~id == "ALC0390" then t = m~text; self~failed(code, t)
::method failed private
  expose task job region message lines eib waits shown fresh
  use strict arg code, text
  t = "Transaction" task~transaction "ended with abend" code":" text; job~log~append(.As400Message~new("*DIAG", "ALC0390", t)); region~note(t); self~undo; region~leftBy(self); waits = .false; shown = .nil; if task~terminal | self~single then message = "ALC0390:" t; task = .nil; job~forgetLines
  if self~single then self~leaving = .true
::method over private                      /* its program returned */
  expose task job region pending message fresh
  if task~next \== .nil then do; n = task~next; task~next = .nil; self~program(n[1], n[2]); return; end
  signal on syntax name wrong; self~sync; signal off syntax; region~leftBy(self); if task~goesOn \== .nil then pending = task~goesOn; else if self~single & task~terminal then self~leaving = .true; task = .nil; job~forgetLines; return
wrong:
  self~abended(as400Caught(condition("O")))
::method sync private
  expose job task
  ignore = job~system~journals~commit(job); task~changes~empty; task~updates~empty; self~region~leftBy(self)
::method undo private
  expose job task region
  signal on syntax name on; ignore = job~system~journals~rollback(job)
on:
  signal off syntax; do i = task~changes~items to 1 by -1; c = task~changes[i]; d = region~storage; if c[1] == "TD" then d = region~transient; if c[3] == .nil then d~remove(c[2]); else d[c[2]] = c[3]; end; task~changes~empty; task~updates~empty
/* ---- the terminal ---- */
::method screen                            /* what the person is to see now -> .Array(DDS, .Directory of values); idle: no task has the terminal */
  expose fields task pending lines message
  idle = task == .nil & pending == .nil; all = fields~section(1); free = \idle
  if idle then do
    e = .As400CicsField~new(23 * 80 + 1, 70, ""); e~protected = .false; e~cursor = .true; e~name = "TRAN"
    if lines \== .nil | fields~items = 0 then do; all = .array~new; e~at = 1; end
    if lines \== .nil then do; r = 2; do l over lines; if r > 20 then leave; if l~strip \== "" then all~append(.As400CicsField~new(r * 80 + 1, min(77, l~length), l~left(77)~strip("T"))); r += 1; end; end
    else do; all2 = .array~new; do f over all; if f~at < 1760 then all2~append(f); end; if all2~items > 0 then do f over all2; if \f~protected then do; g = .As400CicsField~new(f~at, f~size, f~text); g~shade = f~shade; all2[all2~index(f)] = g; end; end; all = all2; end
    if message \== "" then do; m = .As400CicsField~new(22 * 80 + 1, min(77, message~length), message~left(77)~strip("T")); m~shade = "BRT"; all~append(m); end; all~append(e); self~entry = e
  end
  return self~drawn(all)
::attribute entry
::method drawn private
  use strict arg all
  dds = .array~new; do k = 1 to 24; dds~append("     A" || copies(" ", 38) || "CF"k~right(2, "0")); end; dds~append("     A          R SCREEN"); out = .directory~new; self~names = .directory~new; n = 0; order = .array~new; do f over all; order~append(.array~of(f~at~right(5, "0"), f)); end
  order = order~stableSortWith(.As400CicsOrder~new); at = .nil; do x over order; f = x[2]; if f~cursor then at = f; end; if at == .nil then do x over order; f = x[2]; if \f~protected & f~size > 0 then do; at = f; leave; end; end
  do x over order
    f = x[2]; if f~size = 0 then iterate; n += 1; name = f~name; if name == "" | self~names[name] \== .nil | name~length > 10 | name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789$#@") > 0 then name = "F"n~right(4, "0"); self~names[name] = f; p = f~at + 1; k = "DSPATR("; w = ""
    if f~shade == "BRT" then w = w "HI"; if f~shade == "DRK" then w = w "ND"; if f~light == "REVERSE" then w = w "RI"; if f~light == "UNDERLINE" then w = w "UL"; if f~light == "BLINK" then w = w "BL"; if f == at then w = w "PC"
    if w \== "" then k = k || w~strip")"; else k = ""; if \f~protected then k = ("CHECK(LC)" k)~strip; c = wordPos(f~color, "BLUE RED PINK GREEN TURQUOISE YELLOW NEUTRAL"); more = ""; if c > 0 then more = "COLOR("word("BLU RED PNK GRN TRQ YLW WHT", c)")"
    dds~append("     A" || copies(" ", 12) || name~left(10) || " " || f~size~right(5) || "A  " || word("B O", 1 + f~protected) || (p % 80 + 1)~right(3) || (p // 80 + 1)~right(3) || k); if more \== "" then dds~append("     A" || copies(" ", 38) || more)
    t = f~text~left(f~size); t = t~translate(copies(".", 32) || xrange("20"x, "7E"x) || copies(".", 129)); out[name] = t~strip("T")
  end
  if n = 0 then do; dds~append("     A            F0000          1A  O  1  2"); out["F0000"] = ""; end
  return .array~of(dds, out)
::attribute names
::attribute said                           /* what was typed where a transaction is asked for */
::method exchange                          /* with the person; raises while nobody has answered */
  expose job shown fields aid cursor fresh task
  if shown == .nil then do; shown = self~screen; f = .As400DisplayFile~new("QCICSDSP", "", shown[1]); f~owner = job~userName; l = job~temporary; o = l~find("QCICSDSP", "*FILE"); if o \== .nil then l~remove(o); l~add(f); end
  a = job~workstation~exchange("QCICSDSP", "SCREEN", "EXFMT", shown[2]); shown = .nil; self~said = ""; aid = a["AID"]; if a["END"] == 1 then aid = "ENTER"; cursor = 0
  do n over self~names~allIndexes; f = self~names[n]; if f~cursor then cursor = f~at + 1; if a[n] == .nil then iterate; f~text = a[n]~strip("T"); f~tag = .true; f~emptied = f~text = ""; cursor = f~at + 1; if f == self~entry & \fields~hasItem(f) then do; fields~empty; f~at = 1; f~name = ""; fields~append(f); self~said = f~text; end; end; fresh = .true
::method answered                          /* the keyboard asks: from the shell's own wait */
  self~exchange
::method input private                     /* for RECEIVE: what the task was started with, or what the person does now */
  expose task job input waits fresh aid cursor eib fields
  if input then do; input = .false; return; end; if \task~terminal then self~raise(11)
  if job~workstation == .nil then self~raise(11); waits = .true; do f over fields; f~emptied = .false; end; self~exchange; waits = .false; fresh = .false; e = self~region~entry("PCT", task~transaction); if e \== .nil then if e["UCTRN"] == "*YES" then self~capitals; eib["AID"] = .As400CicsVerbs~aid(aid); eib["CPOSN"] = cursor
::method output private                    /* something is sent: the screen is another one, and what was typed before is gone */
  expose task input shown
  if \task~terminal then self~raise(11); input = .false; shown = .nil
/* ---- EXEC CICS ---- */
::method raise private                     /* a condition; it becomes RESP, or the end of the task */
  use strict arg code, second = 0
  self~code = code; self~second = second; raise syntax 93.900 array("CICS CONDITION")
::attribute code private
::attribute second private
::method execute                           /* verb, options -> .Directory option -> bytes or number, and @fields of the EIB */
  expose eib task job region waits
  use strict arg verb, in
  if task == .nil then call as400Escape "ALC0387", "No task is under way."
  if \.As400CicsVerbs~has(verb~translate(" ", "_")) & wordPos(verb, "ASKEIB LINKBACK") = 0 then call as400Escape "ALC0389", "'"verb"' is no command of CICS."; self~code = 0; self~second = 0; out = .directory~new; if verb \== "ASKEIB" then do; eib["RESP"] = 0; eib["RESP2"] = 0; end
  signal on syntax name raised; if verb \== "ASKEIB" then self~carry(verb, in, out)
finish:
  signal off syntax; if verb \== "ASKEIB" & verb \== "LINKBACK" then do; eib["RESP"] = self~code; eib["RESP2"] = self~second; out["RESP"] = self~code; out["RESP2"] = self~second; end
  if self~code \= 0 then if in["RESP"] == .nil & in["OUT RESP"] == .nil & in["NOHANDLE"] == .nil & \task~ignored~hasIndex(.As400CicsVerbs~condition(self~code)) then do
    n = .As400CicsVerbs~condition(self~code); task~abend = .As400CicsVerbs~abend(self~code); call as400Escape "ALC0390", verb~translate(" ", "_") "in" task~program "got the condition" n || copies(" ("eib["RSRCE"]")", eib["RSRCE"] \== "") || ", and the program does not look at it."
  end
  do k over eib~allIndexes; v = eib[k]; if k \== "AID" & \v~datatype("N") | wordPos(k, "TRNID TRMID DS RSRCE") > 0 then v = as400ToBytes(v); out["@EIB"k] = v; end; out["@GO"] = as400ToBytes((self~code = 0)~string); return out
raised:
  c = condition("O"); if waits then raise syntax 93.900 array("WAITING"); if self~code \= 0 then if c~additional \== .nil then if c~additional[1]~string == "CICS CONDITION" then signal finish; m = as400Caught(c); if m~id == "CPF9802" then do; self~code = 70; signal finish; end; raise syntax 93.900 array(m)
::method word private                      /* an option that is text */
  use strict arg in, k, default = ""
  if in[k] == .nil then return default; return as400Text2(in[k])~strip("T", "00"x)~strip~upper
::method number private
  use strict arg in, k, default = ""
  if in[k] == .nil then return default; v = in["NUMBER "k]; if v == .nil then return as400Text2(in[k]) % 1; return v
::method area private                      /* a data area, cut to LENGTH */
  use strict arg in, k, length = "LENGTH"
  v = in[k]; n = self~number(in, length, v~length); if n < 0 | n > v~length then self~raise(22); return v~left(n)
::method into private                      /* INTO: what does not fit is cut, and that is LENGERR; LENGTH says how long it really was */
  use strict arg out, in, bytes
  room = self~number(in, "LENGTH", in["OUT INTO"]); if room < 0 then self~raise(22); room = min(room, in["OUT INTO"]); out["INTO"] = bytes~left(min(room, bytes~length)); out["LENGTH"] = bytes~length; if bytes~length > room then self~raise(22)
/* maps */
::method mapOf private
  expose region job eib
  use strict arg in
  m = self~word(in, "MAP"); s = self~word(in, "MAPSET", m); eib["RSRCE"] = m; e = region~entry("PPT", s); if e == .nil then self~raise(27, 1); if e["CICSMAP"] \== "*YES" then self~raise(27, 2)
  o = e["PGMOBJ"]; if o == "" then o = "*LIBL/"s; parse var o l "/" n; signal on syntax name none; o = job~locate(n, "*USRSPC", l); signal off syntax; if \o~isA(.As400CicsMapSet) then self~raise(27, 3); x = o~set~map(m); if x == .nil then call as400Escape "ALC0391", "Map set" s "has no map" m"."; return x
none:
  self~raise(27, 3)
::method send_map
  expose fields message
  use strict arg in, out
  m = self~mapOf(in); self~output; message = ""; if in["ERASE"] == 1 then fields~empty; if in["FRSET"] == 1 then do f over fields; f~tag = .false; end; if in["ERASEAUP"] == 1 then self~unprotectedEmpty
  data = .nil; if in["MAPONLY"] \== 1 then do; data = self~area(in, "FROM"); if data~length < m~size then data = data~left(m~size, "00"x); end; only = in["DATAONLY"] == 1; first = .nil
  do x over m~fields
    f = .nil; do y over fields; if y~at = x~at then f = y; end; if only then if x~name == "" then iterate
    if f == .nil then do; if only then iterate; f = .As400CicsField~new(x~at, x~size, x~text); fields~append(f); f~flags(x~flags); end
    else if \only then do; f~size = x~size; f~text = x~text; f~flags(x~flags); f~emptied = .false; end
    if \only then do; f~name = x~name; f~color = x~color; f~light = x~light; end; if x~name == "" | data == .nil then iterate
    p = x~offset + 1; b = data~substr(p + 2, 1); v = data~substr(p + 3, x~size); if b \== "00"x then f~byte(b); if v~left(1) \== "00"x then f~text = as400Text2(v~translate("40"x, "00"x))~strip("T")
    if data~substr(p, 2) == "FFFF"x & first == .nil then first = f
  end
  if in["CURSOR"] == 1 then do; if first \== .nil then self~cursorTo(first); end; else if in["CURSOR"] \== .nil then self~cursorAt(self~number(in, "CURSOR"))
::method unprotectedEmpty private
  expose fields
  do f over fields; if \f~protected then do; f~text = ""; f~tag = .false; end; end
::method cursorTo private
  expose fields
  use strict arg g
  do f over fields; f~cursor = f == g; end
::method cursorAt private                  /* a place on the screen, from 0: the field it is in */
  expose fields
  use strict arg n
  if n < 0 | n > 1919 then self~raise(16); do f over fields; if n > f~at & n <= f~at + f~size then self~cursorTo(f); end
::method receive_map
  expose fields aid eib
  use strict arg in, out
  m = self~mapOf(in); self~input; b = copies("00"x, m~size); any = .false
  do x over m~fields
    if x~name == "" then iterate; f = .nil; do y over fields; if y~at = x~at then f = y; end; if f == .nil then iterate; if \f~tag then iterate; any = .true; p = x~offset + 1
    if f~text == "" then do; if f~emptied then b = b~overlay("80"x, p + 2); iterate; end
    v = f~text~left(x~size)~strip("T"); n = v~length; if x~right \== "" then v = v~strip("L")~right(x~size, x~right); b = b~overlay(n~d2c(2), p); b = b~overlay(as400ToBytes(v)~left(x~size, "40"x), p + 3)
  end
  if \any then self~raise(36); out["INTO"] = b~left(min(in["OUT INTO"], b~length)); if in["OUT INTO"] < b~length then call as400Escape "ALC0391", "The area of RECEIVE MAP has" in["OUT INTO"] "bytes, and the symbolic map of" m~name "has" b~length"."
::method send_text
  expose fields message
  use strict arg in, out
  self~output; message = ""; if in["ERASE"] == 1 then fields~empty; t = as400Text2(self~area(in, "FROM")~translate("40"x, "00"x)); r = 0; do f over fields; r = max(r, f~at % 80 + 1); end
  line = ""; list = .array~new; do piece over t~makeArray("0A"x); line = ""; do w over piece~makeArray(" "); if line~length + w~length > 78 & line \== "" then do; list~append(line); line = ""; end; if line == "" & list~items = 0 then line = w; else if line == "" then line = w; else line = line w; end; list~append(line); end
  do l over list; if r > 23 then leave; if l \== "" then do; f = .As400CicsField~new(r * 80, min(79, l~length), l~left(79)~strip("T")); fields~append(f); end; r += 1; end
::method carry private                     /* the way to the method of a verb; some have a name that says more */
  use strict arg verb, in, out
  n = verb; if n == "SEND" then n = "SEND_TEXT"; if n == "SEND_CONTROL" then n = "CONTROL"; if n == "START" then n = "STARTLATER"; if n == "RETURN" then n = "GOBACK"; if n == "DELETE" then n = "TAKEOUT"; if n == "READ" then n = "READONE"; if n == "WRITE" then n = "WRITEONE"
  forward message (n) array (in, out)
::method control
  expose fields
  use strict arg in, out
  self~output; if in["ERASE"] == 1 then fields~empty; if in["FRSET"] == 1 then do f over fields; f~tag = .false; end; if in["ERASEAUP"] == 1 then self~unprotectedEmpty; if in["CURSOR"] \== .nil then self~cursorAt(self~number(in, "CURSOR"))
::method receive                           /* the fields that were typed, one after the other */
  expose fields
  use strict arg in, out
  self~input; t = ""; do f over fields; if f~tag then t = t || f~text; end; if in["OUT INTO"] == .nil then do; out["LENGTH"] = t~length; return; end; self~into(out, in, as400ToBytes(t))
/* programs */
::method goBack
  expose task region pending
  use strict arg in, out
  t = self~word(in, "TRANSID"); if task~levels~items > 0 then do; if t \== "" | in["COMMAREA"] \== .nil | in["IMMEDIATE"] == 1 then self~raise(16, 1); return; end; if t == "" & in["COMMAREA"] \== .nil then self~raise(16, 2); if t \== "" & \task~terminal then self~raise(16, 3)
  a = .nil; if in["COMMAREA"] \== .nil then a = self~area(in, "COMMAREA"); if t \== "" then task~goesOn = .array~of(t, a, in["IMMEDIATE"] == 1)
::method xctl
  expose task eib
  use strict arg in, out
  n = self~word(in, "PROGRAM"); eib["RSRCE"] = n; if task~levels~items > 0 then call as400Escape "ALC0392", "XCTL in a program that was reached by LINK is not modelled."; if self~objectOf(n)~isA(.String) then self~raise(27); a = .nil; if in["COMMAREA"] \== .nil then a = self~area(in, "COMMAREA"); task~next = .array~of(n, a)
::method link
  expose task eib
  use strict arg in, out
  n = self~word(in, "PROGRAM"); eib["RSRCE"] = n; o = self~objectOf(n); if o~isA(.String) then self~raise(27); if o~name \== n then call as400Escape "ALC0392", "LINK reaches" n "only when its object has that name, not" o~name"."; w = 0; if in["WIDTH"] \== .nil then w = as400Text2(in["WIDTH"]); k = self~number(in, "LENGTH", w); if k < 0 | k > w then self~raise(22)
  task~levels~append(.array~of(task~program, eib["CALEN"])); task~program = n; eib["CALEN"] = k
::method linkBack
  expose task eib
  use strict arg in, out
  l = task~levels~lastItem; task~levels~delete(task~levels~items); task~program = l[1]; eib["CALEN"] = l[2]; eib["RESP"] = 0
::method abend
  expose task
  use strict arg in, out
  c = self~word(in, "ABCODE", "????"); task~abend = c~left(4)~strip; call as400Escape "ALC0390", "program" task~program "asked for it."
::method syncPoint
  use strict arg in, out
  if in["ROLLBACK"] == 1 then self~undo; else self~sync
::method ignore_condition
  expose task
  use strict arg in, out
  do k over in~allIndexes; task~ignored~put(k); end
/* files */
::method fileOf private                    /* -> .Array(entry of the FCT, the file, its physical file, first byte of the key, its bytes) */
  expose region job eib
  use strict arg in, action
  n = self~word(in, "FILE"); eib["RSRCE"] = n; eib["DS"] = n; e = region~entry("FCT", n); if e == .nil then self~raise(12, 1); if e["STATUS"] == "*DISABLED" then self~raise(84, 50); if e["STATUS"] == "*CLOSED" then self~raise(19, 60)
  if action \== "" then if (" "e["RCDACT"]" ")~pos(" *"action" ") = 0 then self~raise(16, 20)
  parse value e["FILE"] with l "/" x; f = job~locate(x, "*FILE", l, "*NONE"); if \f~isA(.As400PhysicalFile) then call as400Escape "ALC0393", f~qualified "of FCT entry" n "is no database file."; need = "*READ"; if action == "ADD" then need = "*ADD"; if action == "UPD" then need = "*UPD"; if action == "DLT" then need = "*DLT"; f~require(job, "*OBJOPR" need)
  keys = f~definition~keys; if f~odd \== "" | keys~items = 0 then call as400Escape "ALC0393", f~qualified "has no key that goes up by value: other access methods are not modelled."; at = keys[1]~from; w = 0; do k over keys; if k~from \= at + w then call as400Escape "ALC0393", "The key of" f~qualified "does not stand in one piece."; w += k~bytes; end
  do l over f~dds; if l~substr(17, 1) == "K" & l~upper~pos("DESCEND") > 0 then call as400Escape "ALC0393", f~qualified "has a key that goes down: not modelled."; end; return .array~of(e, f, f~physical, at, w)
::method recordsOf private                 /* -> .Array of .Array(key, record, entry, its number), by key */
  use strict arg x
  out = .array~new; i = 0; do e over x[2]~entries; i += 1; b = x[2]~encode(e[1])~x2c; out~append(.array~of(b~substr(x[4], x[5]), b, e, i)); end; return out~stableSortWith(.As400CicsOrder~new)
::method keyOf private                     /* RIDFLD -> .Array(bytes, generic) */
  use strict arg x, in
  k = in["RIDFLD"]; n = self~number(in, "KEYLENGTH", ""); if in["GENERIC"] == 1 then do; if n == "" then self~raise(16, 25); if n < 0 | n >= x[5] then self~raise(16, 25); return .array~of(k~left(n), .true); end
  if n \== "" then if n \= x[5] then self~raise(16, 26); if k~length < x[5] then call as400Escape "ALC0393", "RIDFLD has" k~length "bytes, and the key of" x[2]~qualified "has" x[5]"."; return .array~of(k~left(x[5]), .false)
::method seek private                      /* the first record that fits, 0 when none does */
  use strict arg all, key, more
  i = 0; do r over all; i += 1; a = r[1]; if key[2] then a = a~left(key[1]~length); if a == key[1] then return i; if more & a >> key[1] then return i; end; return 0
::method readOne
  expose task region job
  use strict arg in, out
  x = self~fileOf(in, "READ"); if in["UPDATE"] == 1 then if (" " || x[1]["RCDACT"] || " ")~pos(" *UPD ") + (" " || x[1]["RCDACT"] || " ")~pos(" *DLT ") = 0 then self~raise(16, 20); all = self~recordsOf(x); i = self~seek(all, self~keyOf(x, in), in["GTEQ"] == 1); if i = 0 then self~raise(13, 80); r = all[i]
  if in["UPDATE"] == 1 then do; name = x[1]["NAME"]; if task~updates[name] \== .nil then self~raise(16, 28); self~hold(x, r); task~updates[name] = r; end
  self~into(out, in, r[2])
::method hold private                      /* for update: nobody else in the region, and nobody outside */
  expose region job task
  use strict arg x, r
  k = x[3]~qualified r[1]~c2x; o = region~held[k]; if o \== .nil & o \== self then call as400Escape "ALC0394", "The record is read for update by job" o~job", which waits at its terminal. CICS would wait here; this platform does not."; region~held[k] = self; job~system~locks~touches(job, x[3], r[3][2])
::method change private                    /* one record of a file: changed, deleted ("D") or added */
  expose job region task
  use strict arg x, entry, how
  p = x[3]; journals = job~system~journals; def = job~commitment; if x[1]["RECOVER"] == "*YES" then do; if journals~journalOf(p) == .nil then call as400Escape "ALC0395", "FCT entry" x[1]["NAME"] "has RECOVER(*YES), and" p~qualified "is not journaled: STRJRNPF, or RECOVER(*NO)."; end; else job~commitment = .nil
  signal on syntax name wrong; changes = .array~new; added = .array~new; all = x[2]~entries; if entry == .nil then added~append(x[2]~decode(how~c2x)); else do; i = entry[4]; if how == "D" then changes[i] = "D"; else changes[i] = x[2]~decode(how~c2x, x[2]~encode(all[i][1]), all[i][1]); end
  s = x[2]~apply(all, changes, added); token = journals~begin(job, .array~of(p), "CICS"); if token \== .nil & how == "D" then do; g = .identityTable~new; g[p] = .array~of(entry[3][2]); token["GONE"] = g; end; p~library~database~commit(s); p~touched; journals~finish(token); job~commitment = def; return
wrong:
  c = condition("O"); job~commitment = def; raise syntax 93.900 array(as400Caught(c))
::method again private                     /* where a record stands now that was read before */
  use strict arg x, r
  do y over self~recordsOf(x); if y[1] == r[1] then if y[2] == r[2] then return y; end; call as400Escape "ALC0394", "The record was changed by somebody outside of CICS."
::method writeOne
  use strict arg in, out
  x = self~fileOf(in, "ADD"); b = self~recordFrom(x, in); if in["RIDFLD"] \== .nil then if in["RIDFLD"]~left(x[5], "40"x) \== b~substr(x[4], x[5]) then self~raise(16, 23)
  if x[2]~definition~unique then do r over self~recordsOf(x); if r[1] == b~substr(x[4], x[5]) then self~raise(14, 150); end; self~change(x, .nil, b)
::method recordFrom private
  use strict arg x, in
  b = self~area(in, "FROM"); n = x[2]~definition~length; if b~length \= n then self~raise(22, 14); return b
::method rewrite
  expose task region
  use strict arg in, out
  x = self~fileOf(in, "UPD"); name = x[1]["NAME"]; r = task~updates[name]; if r == .nil then self~raise(16, 30); b = self~recordFrom(x, in); if b~substr(x[4], x[5]) \== r[1] then self~raise(16, 23); self~change(x, self~again(x, r), b); task~updates~remove(name); region~held~remove(x[3]~qualified r[1]~c2x)
::method takeOut
  expose task region
  use strict arg in, out
  x = self~fileOf(in, "DLT"); name = x[1]["NAME"]
  if in["RIDFLD"] == .nil then do; r = task~updates[name]; if r == .nil then self~raise(16, 31); self~change(x, self~again(x, r), "D"); task~updates~remove(name); region~held~remove(x[3]~qualified r[1]~c2x); return; end
  if task~updates[name] \== .nil then self~raise(16, 28); k = self~keyOf(x, in); n = 0; do forever; all = self~recordsOf(x); i = self~seek(all, k, .false); if i = 0 then leave; self~hold(x, all[i]); self~change(x, all[i], "D"); n += 1; if \k[2] then leave; end; if n = 0 then self~raise(13, 80); out["NUMREC"] = n
::method unlock
  expose task region
  use strict arg in, out
  x = self~fileOf(in, ""); n = x[1]["NAME"]; r = task~updates[n]; if r == .nil then return; task~updates~remove(n); region~held~remove(x[3]~qualified r[1]~c2x)
::method startBr
  expose task
  use strict arg in, out
  x = self~fileOf(in, "BROWSE"); n = x[1]["NAME"] self~number(in, "REQID", 0); if task~browses[n] \== .nil then self~raise(16, 33); self~placeAt(x, in, n)
::method placeAt private
  expose task
  use strict arg x, in, n
  k = self~keyOf(x, in); all = self~recordsOf(x); if k[1]~length = x[5] & k[1] == copies("FF"x, x[5]) then do; task~browses[n] = .array~of(k[1], "END", .true); return; end; i = self~seek(all, k, in["EQUAL"] \== 1); if i = 0 then self~raise(13, 80); task~browses[n] = .array~of(all[i][1], "AT", .true)
::method resetBr
  expose task
  use strict arg in, out
  x = self~fileOf(in, "BROWSE"); n = x[1]["NAME"] self~number(in, "REQID", 0); if task~browses[n] == .nil then self~raise(16, 36); self~placeAt(x, in, n)
::method endBr
  expose task
  use strict arg in, out
  x = self~fileOf(in, "BROWSE"); n = x[1]["NAME"] self~number(in, "REQID", 0); if task~browses~remove(n) == .nil then self~raise(16, 35)
::method readNext
  use strict arg in, out
  self~stepTo(in, out, 1)
::method readPrev
  use strict arg in, out
  self~stepTo(in, out, -1)
::method stepTo private                    /* after another direction the same record comes once more, as in CICS.  Keys that are there twice: each READNEXT gives the next of them only when nothing was put between */
  expose task
  use strict arg in, out, way
  x = self~fileOf(in, "BROWSE"); n = x[1]["NAME"] self~number(in, "REQID", 0); b = task~browses[n]; if b == .nil then self~raise(16, word("34 41", 1 + (way < 0))); all = self~recordsOf(x); i = 0; k = b[1]
  if way > 0 & b[2] \== "END" then do j = 1 to all~items; if all[j][1] >> k | all[j][1] == k & b[2] \== "NEXT" then do; i = j; leave; end; end
  if way < 0 then do j = all~items to 1 by -1; if all[j][1] << k | all[j][1] == k & b[2] \== "PREV" then do; i = j; leave; end; end
  if way > 0 & b[2] == "NEXT" & b[4] \== .nil then do j = 1 to all~items; if all[j][1] == k then if all[j][4] > b[4] then do; i = j; leave; end; end
  if i = 0 then self~raise(20, 90); r = all[i]; task~browses[n] = .array~of(r[1], word("NEXT PREV", 1 + (way < 0)), .true, r[4]); if in["OUT RIDFLD"] >= r[1]~length then out["RIDFLD"] = r[1]; self~into(out, in, r[2])
/* temporary storage and transient data */
::method queueName private
  expose eib
  use strict arg in
  n = self~word(in, "QUEUE"); eib["RSRCE"] = n; return n
::method recoverable private               /* TST: the longest entry that the name begins with */
  expose region
  use strict arg n
  best = .nil; do e over region~of("TST"); if n~abbrev(e["NAME"]) then if best == .nil then best = e; else if e["NAME"]~length > best["NAME"]~length then best = e; end; if best == .nil then return .false; return best["TYPE"] == "*RECOVERABLE"
::method remember private                  /* before it is changed */
  expose task region
  use strict arg kind, n
  d = region~storage; if kind == "TD" then d = region~transient; q = d[n]; if q \== .nil then q = q~copy; task~changes~append(.array~of(kind, n, q))
::method writeQ_ts
  expose region
  use strict arg in, out
  n = self~queueName(in); b = self~area(in, "FROM"); if b~length = 0 then self~raise(22); q = region~storage[n]
  if in["REWRITE"] == 1 then do; if q == .nil then self~raise(44); i = self~number(in, "ITEM"); if i == "" then self~raise(26); if i < 1 | i > q~items then self~raise(26); if self~recoverable(n) then self~remember("TS", n); region~storage[n] = q~copy; region~storage[n][i] = b; end
  else do; if self~recoverable(n) then self~remember("TS", n); if q == .nil then q = .array~new; else q = q~copy; if q~items >= 32767 then self~raise(18); q~append(b); region~storage[n] = q; i = q~items; end; out["ITEM"] = i; out["NUMITEMS"] = region~storage[n]~items
::method readQ_ts
  expose region task
  use strict arg in, out
  n = self~queueName(in); q = region~storage[n]; if q == .nil then self~raise(44); i = self~number(in, "ITEM", ""); if i == "" then do; i = task~places[n]; if i == .nil then i = 0; i += 1; end; if i < 1 | i > q~items then self~raise(26); task~places[n] = i; out["NUMITEMS"] = q~items; self~into(out, in, q[i])
::method deleteQ_ts
  expose region task
  use strict arg in, out
  n = self~queueName(in); if region~storage[n] == .nil then self~raise(44); if self~recoverable(n) then self~remember("TS", n); region~storage~remove(n); task~places~remove(n)
::method destination private
  expose region eib
  use strict arg in
  n = self~queueName(in); do 10; e = region~entry("DCT", n); if e == .nil then self~raise(44); if e["TYPE"] == "*INDIRECT" then do; n = e["PHYDEST"]; iterate; end; if e["STATUS"] == "*DISABLED" then self~raise(84); return e; end; self~raise(44)
::method writeQ_td
  expose region job task
  use strict arg in, out
  e = self~destination(in); b = self~area(in, "FROM"); if b~length = 0 then self~raise(22)
  if e["TYPE"] == "*EXTERNAL" then do; parse value e["FILE"] with l "/" x; f = job~locate(x, "*FILE", l, "*OBJOPR *ADD"); if \f~isA(.As400PhysicalFile) then call as400Escape "ALC0393", f~qualified "is no physical file."; w = f~definition~length; if b~length > w then self~raise(22); y = .array~of(.directory~new, f, f~physical, 1, 1); y[1]["RECOVER"] = "*NO"; self~change(y, .nil, b~left(w, "40"x)); return; end
  n = e["NAME"]; if e["RECOVER"] == "*YES" then self~remember("TD", n); q = region~transient[n]; if q == .nil then q = .array~new; else q = q~copy; q~append(b); region~transient[n] = q
  if e["TRGLVL"] > 0 & e["TRANSID"] \== "" & q~items >= e["TRGLVL"] & e["ASKED"] \== 1 then do; e["ASKED"] = 1; d = .directory~new; d["TRANSID"] = e["TRANSID"]; d["CODE"] = "QD"; d["AT"] = 0; d["TERMID"] = ""; d["TERMINAL"] = .false; d["DATA"] = .array~new; d["REQID"] = ""; region~due~append(d); end
::method readQ_td
  expose region
  use strict arg in, out
  e = self~destination(in); if e["TYPE"] == "*EXTERNAL" then call as400Escape "ALC0393", "An extrapartition queue is only written here."; n = e["NAME"]; q = region~transient[n]; if q == .nil then self~raise(23); if q~items = 0 then self~raise(23); if e["RECOVER"] == "*YES" then self~remember("TD", n); q = q~copy; b = q[1]; q~delete(1); region~transient[n] = q; if q~items < max(1, e["TRGLVL"]) then e["ASKED"] = 0; self~into(out, in, b)
::method deleteQ_td
  expose region
  use strict arg in, out
  e = self~destination(in); if e["RECOVER"] == "*YES" then self~remember("TD", e["NAME"]); region~transient~remove(e["NAME"]); e["ASKED"] = 0
/* other transactions, time, names */
::method startLater
  expose region
  use strict arg in, out
  numeric digits 20; n = self~word(in, "TRANSID"); if region~entry("PCT", n) == .nil then self~raise(28); i = self~number(in, "INTERVAL", 0)~right(6, "0"); if \i~datatype("W") then self~raise(16, 4); if i~substr(3, 2) > 59 | i~substr(5, 2) > 59 then self~raise(16, 5)
  d = .directory~new; d["TRANSID"] = n; d["AT"] = time("F") + (i~left(2) * 3600 + i~substr(3, 2) * 60 + i~right(2)) * 1000000; d["TERMID"] = self~word(in, "TERMID"); d["TERMINAL"] = d["TERMID"] \== ""; d["REQID"] = self~word(in, "REQID"); d["DATA"] = .array~new; d["CODE"] = "S"; if in["FROM"] \== .nil then do; d["DATA"]~append(self~area(in, "FROM")); d["CODE"] = "SD"; end
  if d["TERMID"] \== "" then do; found = .false; do s over region~shells; if s~terminalId == d["TERMID"] then found = .true; end; if \found then self~raise(11); end; if i = 0 then d["AT"] = 0; region~due~append(d)
::method retrieve
  expose task
  use strict arg in, out
  if task~startCode~left(1) \== "S" then self~raise(16); if task~data~items = 0 then self~raise(29); b = task~data[1]; task~data~delete(1); self~into(out, in, b)
::method cancel
  expose region
  use strict arg in, out
  r = self~word(in, "REQID"); do i = 1 to region~due~items; if region~due[i]["REQID"] == r then do; region~due~delete(i); return; end; end; self~raise(13)
::method askTime
  use strict arg in, out
  self~clock; out["ABSTIME"] = as400AbsTime()
::method formatTime
  use strict arg in, out
  numeric digits 20; t = self~number(in, "ABSTIME"); if t < 0 then self~raise(16, 1); day = t % 86400000 + 693595; s = date("S", day, "B"); y = s~left(4); m = s~substr(5, 2); d = s~right(2); x = in["DATESEP"]; if x == .nil then x = ""; else x = self~word(in, "DATESEP", "/"); if in["DATESEP"] == 1 then x = "/"
  sec = t // 86400000 % 1000; c = ""; if in["TIMESEP"] \== .nil then do; c = ":"; if in["TIMESEP"] \== 1 then c = self~word(in, "TIMESEP", ":"); end
  out["YYMMDD"] = as400ToBytes(y~right(2) || x || m || x || d); out["YYYYMMDD"] = as400ToBytes(y || x || m || x || d); out["MMDDYY"] = as400ToBytes(m || x || d || x || y~right(2)); out["DATE"] = out["MMDDYY"]; out["DDMMYY"] = as400ToBytes(d || x || m || x || y~right(2)); out["TIME"] = as400ToBytes((sec % 3600)~right(2, "0") || c || (sec // 3600 % 60)~right(2, "0") || c || (sec // 60)~right(2, "0")); out["YEAR"] = y; out["DAYOFWEEK"] = (day + 1) // 7
::method assign
  expose region job task
  use strict arg in, out
  out["APPLID"] = as400ToBytes(region~name); out["SYSID"] = as400ToBytes(region~name); out["USERID"] = as400ToBytes(job~userName); out["STARTCODE"] = as400ToBytes(task~startCode); out["PROGRAM"] = as400ToBytes(task~program); out["SCRNHT"] = 24; out["SCRNWD"] = 80
::method enq
  expose region
  use strict arg in, out
  k = self~area(in, "RESOURCE")~c2x; o = region~owned[k]; if o \== .nil & o \== self then do; if in["NOSUSPEND"] == 1 then self~raise(55); call as400Escape "ALC0394", "The resource is held by job" o~job", which waits at its terminal. CICS would wait here; this platform does not: NOSUSPEND."; end; region~owned[k] = self
::method deq
  expose region
  use strict arg in, out
  k = self~area(in, "RESOURCE")~c2x; if region~owned[k] == self then region~owned~remove(k)
/* ---- the transactions that come with CICS: CESF CEMT CEBR CECI CECS ---- */
::method supplied private
  expose fields lines logOff region message job task eib aid
  use strict arg name
  if wordPos(name, "CESF CEMT CEBR CECI CECS") = 0 then do; if wordPos(name, "CEDA CEDF CRTE CESN CSMT") = 0 then return .false; message = "ALC0386:" name "of CICS is not modelled."; return .true; end
  t = ""; if fields~items > 0 then t = fields[1]~text~strip; fields~empty; rest = t~subWord(2); signal on syntax name wrong
  select case name
    when "CESF" then do; if rest \== "" & rest~upper \== "LOGOFF" then call as400Escape "ALC0386", "CESF takes LOGOFF or nothing."; self~leaving = .true; logOff = rest~upper == "LOGOFF"; end
    when "CEBR" then do; q = rest~upper~word(1); lines = .array~new; if q == "" then do; lines~append("Temporary storage queues of region" region~name); do n over region~storage~allIndexes~sort; lines~append(n~left(10) region~storage[n]~items "items"); end; end; else do; if region~storage[q] == .nil then call as400Escape "ALC0386", "There is no temporary storage queue" q"."; lines~append("Queue" q); i = 0; do b over region~storage[q]; i += 1; lines~append(i~right(5) as400Text2(b)); end; end; end
    when "CEMT" then do; if \job~has("*JOBCTL") then call as400Escape "CPF9802", "CEMT needs *JOBCTL here."; lines = self~master(rest~upper); end
    otherwise do
      if rest~upper~left(9) == "EXEC CICS" then rest = rest~subWord(3); c = .As400CicsVerbs~read(rest); if wordPos(c[1], "LINK XCTL RETURN RECEIVE SEND ABEND") + wordPos(c[1]~word(1), "SEND RECEIVE") > 0 then call as400Escape "ALC0386", c[1] "is not for CECI here."; in = .directory~new; show = .array~new
      do k over c[2]~allIndexes; x = c[2][k][1]; v = c[2][k][2]; if x == "f" | v == .nil then do; in[k] = 1; iterate; end; if wordPos(x, "o os on b bd") > 0 then do; in["OUT "k] = 4096; show~append(k); if wordPos(x, "o os on") > 0 then iterate; end; if v~left(1) == "'" then v = v~substr(2, v~length - 2)~changeStr("''", "'"); if x == "s" then v = v~upper; in[k] = as400ToBytes(v); if v~datatype("W") then in["NUMBER "k] = v; end
      lines = .array~of("EXEC CICS" rest); if name == "CECS" then do; lines~append("The command is right."); return .true; end; in["RESP"] = 1; task = .As400CicsTask~new(name, region~nextTask, "TD", .true); task~program = name; out = self~execute(c[1]~translate("_", " "), in)
      lines~append("RESPONSE:" .As400CicsVerbs~condition(eib["RESP"])); do k over show; if out[k] \== .nil then do; v = out[k]; if wordPos(c[2][k][1], "on b") = 0 then v = "'"as400Text2(v)"'"; lines~append(k "=" v); end; end; self~sync; task = .nil
    end
  end
  return .true
wrong:
  m = as400Caught(condition("O")); if task \== .nil then do; self~undo; task = .nil; end; message = m~string; return .true
::method master private                    /* CEMT INQUIRE, SET and PERFORM SHUTDOWN; three letters are enough */
  expose region
  use strict arg t
  t = t~translate("  ", "()")~space; w = t~word(1); what = t~word(2); names = t~subWord(3); set = "SET"~abbrev(w, 1); if w == "" then return .array~of("CEMT INQUIRE | SET  TRANSACTION PROGRAM FILE TDQUEUE TASK TERMINAL", "CEMT PERFORM SHUTDOWN")
  if "PERFORM"~abbrev(w, 1) then do; if \"SHUTDOWN"~abbrev(what, 2) | what == "" then call as400Escape "ALC0386", "CEMT PERFORM takes SHUTDOWN here."; region~ending = .true; self~leaving = .true; return .array~of("Region" region~name "ends when its last shell does."); end
  if \set & \"INQUIRE"~abbrev(w, 1) then call as400Escape "ALC0386", "CEMT takes INQUIRE, SET or PERFORM."; if what == "" then call as400Escape "ALC0386", "CEMT" w "needs a kind of resource."
  k = ""; do x over .array~of("TRANSACTION PCT", "PROGRAM PPT", "FILE FCT", "TDQUEUE DCT", "QUEUE DCT", "TASK TASK", "TERMINAL TERM"); if x~word(1)~abbrev(what, 3) then do; k = x~word(2); leave; end; end; if k == "" then call as400Escape "ALC0386", "CEMT" w what "is not modelled."
  out = .array~new; if set & wordPos(k, "TASK TERM") > 0 then call as400Escape "ALC0386", "CEMT SET" what "is not modelled: ENDCICSUSR ends a shell."
  if k == "TASK" then do; do s over region~shells; if s~task \== .nil then out~append("Tas("s~task~number~right(7, "0")") Tra("s~task~transaction") Fac("s~terminalId") Job("s~job")"); end; if out~items = 0 then out~append("No task."); return out; end
  if k == "TERM" then do; do s over region~shells; out~append("Ter("s~terminalId") Use("s~job~userName") Job("s~job")"); end; return out; end
  name = ""; value = ""; if set then do; parse var names name value; if name == "" | value == "" then call as400Escape "ALC0386", "CEMT SET" what "takes a name and a state."; end; else name = names~word(1); if name == "ALL" then name = ""
  do e over region~of(k)
    if name \== "" then if name~right(1) == "*" then do; if \e["NAME"]~abbrev(name~strip("T", "*")) then iterate; end; else if e["NAME"] \== name then iterate
    if set then do; n = ""; do v over .array~of("ENABLED *ENABLED", "DISABLED *DISABLED", "OPEN *ENABLED", "CLOSED *CLOSED", "NEWCOPY *SAME"); if v~word(1)~abbrev(value~word(1), 3) then n = v~word(2); end; if n == "" | (n == "*CLOSED" | value~abbrev("OPE")) & k \== "FCT" | n == "*SAME" & k \== "PPT" then call as400Escape "ALC0386", "'"value"' is no state for" what"."; if n \== "*SAME" then e["STATUS"] = n; end
    s = e["STATUS"]~strip("L", "*")~lower; select case k; when "PCT" then t = "Tra("e["NAME"]~left(4)") Pro("e["PGMID"]")"; when "PPT" then t = "Prog("e["NAME"]~left(8)")" word("Pgm Map", 1 + (e["CICSMAP"] == "*YES")); when "FCT" then t = "Fil("e["NAME"]~left(8)") Dsn("e["FILE"]")"; otherwise do; q = region~transient[e["NAME"]]; n = 0; if q \== .nil then n = q~items; t = "Tdq("e["NAME"]~left(4)")" e["TYPE"] "Num("n")"; end; end; out~append(t s)
  end
  if out~items = 0 then call as400Escape "ALC0386", "There is no" what names~word(1)"."; return out

/* what stands in the job while the shell waits at the screen: to the job it is a program */
::class As400CicsKeyboard public inherit As400CicsModule
::attribute status get
::attribute program get
::attribute prints get
::attribute output get
::attribute results get
::attribute escape get
::method init
  expose shell status program prints output results escape
  use strict arg shell
  status = "NEW"; program = .As400Program~new("CICSSHELL"); prints = .false; output = .array~new; results = .array~new; escape = .nil
::method go
  expose shell status
  signal on syntax name waiting; shell~answered; status = "ENDED"; return
waiting:
  c = condition("O"); if shell~job~workstation == .nil then raise syntax 93.900 array(as400Caught(c)); if shell~job~workstation~waiting == .nil then raise syntax 93.900 array(as400Caught(c)); status = "WAITING"
::method refresh
  use strict arg taking
::method holdOpened
::method flush
::method hasRecords
  return .array~new
::method sources
  return .array~new
::method dump
  return .array~of("The CICS shell waits for a transaction.")
::method steps
  return 0
::method refuse
  expose status escape
  use strict arg message
  status = "ENDED"; escape = message

::class As400CicsOrder inherit Comparator  /* by the first item, byte for byte */
::method compare
  use strict arg a, b
  if a[1] << b[1] then return -1; if a[1] >> b[1] then return 1; return 0
::routine as400Text2                       /* EBCDIC -> characters */
  use strict arg bytes
  return fromEbcdic(bytes)
::routine as400AbsTime                     /* milliseconds since 1900 */
  numeric digits 20; return (date("B") - 693595) * 86400000 + time("F") // 86400000000 % 1000

/* a member that a source copies: LIB/FILE,MEMBER or FILE,MEMBER or MEMBER */
::class As400CicsCopies public inherit As400CicsModule
::method init
  expose job
  use strict arg job
::method copied
  expose job
  use strict arg name
  parse var name f "," m; if m == "" then do; m = f; f = "QRPGSRC"; end; l = "*LIBL"; if f~pos("/") > 0 then parse var f l "/" f; o = job~locate(f, "*FILE", l); if \o~isA(.As400SourceFile) then call as400Escape "ALC0385", o~qualified "is no source file."; x = o~member(m); if x == .nil then call as400Escape "ALC0385", "There is no member" m "in" o~qualified"."; return x

/* ---- the commands ---- */
::class As400CicsCommands public mixinclass Object
::method regions
  expose regions
  if \var("REGIONS") then regions = .directory~new; return regions
::method regionOver
  use strict arg r
  self~regions~remove(r~name)
::method startCommitment
  use strict arg job
  self~quietly(job, "STRCMTCTL LCKLVL(*CHG)")
::method endCommitment
  use strict arg job
  self~quietly(job, "ENDCMTCTL")
::method quietly private
  use strict arg job, text
  self~carryOut(job, self~system~parse(job, text))
::method groupOf private
  use strict arg job, p, level = "*USE", lib = "LIB", group = "GROUP"
  return self~groupAt(job, p[group], p[lib], level)
::method groupAt private
  use strict arg job, name, lib, level = "*USE"
  g = job~locate(name, "*USRSPC", lib, level); if \g~isA(.As400CicsGroup) then call as400Escape "ALC0396", g~qualified "is a user space and no group of CICS."; return g
::method addEntry private                  /* the parameters of an ADDCICSxxx, as text */
  use strict arg job, p, table, name, words
  g = self~groupOf(job, p, "*CHANGE"); k = table name; if g~entries[k] \== .nil then call as400Escape "ALC0396", "Group" g~qualified "has an entry" name "in" table "already."; d = .directory~new; d["NAME"] = name; d["STATUS"] = "*ENABLED"
  do w over words~makeArray(" "); v = p[w]; if v == .nil then v = ""; else if v~hasMethod("LIBRARY") then v = v~library"/"v~name; else if v~isA(.Array) then do; t = ""; do x over v; t = t x~text; end; v = t~strip; end; if v == "*NONE" then v = ""; d[w] = v; end; g~entries[k] = d; g~touched; job~complete(table "entry" name "is added to group" g~qualified"."); return d
::method four private
  use strict arg n, what
  if n~length > 4 | n == "" then call as400Escape "CPD0084", what "has 1 to 4 characters:" n"."; return n~upper
::method local private
  use strict arg p
  if p["SYSID"] \== "*NONE" then call as400Escape "ALC0396", "Resources of another CICS system are not modelled: SYSID(*NONE)."
::method do_crtcicsgrp
  use strict arg job, p
  l = p["LIB"]; self~place(job, self~qualifiedOf(l"/"p["GROUP"]), .As400CicsGroup~new(p["GROUP"]), p["TEXT"])
::method do_dltcicsgrp
  use strict arg job, p
  g = self~groupOf(job, p, "*OBJEXIST"); g~library~remove(g); job~complete("Group" g~qualified "is deleted.")
::method do_wrkcicsgrp
  use strict arg job, p
  w = .As400WorkList~new("Work with CICS/400 Groups", "Group      Library    Entries  Text", "(no groups)")~option(4, "Delete", "DLTCICSGRP &LIB &GRP")~option(5, "Display", "DSPCICSGRP &LIB &GRP"); do l over job~libraryList; do g over l~objects("*USRSPC"); if \g~isA(.As400CicsGroup) then iterate; w~row(g~name~left(10) l~name~left(10) g~entries~items~right(7)"  "g~text, "LIB", l~name, "GRP", g~name); end; end; job~work(w)
::method do_dspcicsgrp
  use strict arg job, p
  job~show(self~groupOf(job, p)~describe)
::method do_addcicspct
  use strict arg job, p
  self~local(p); if p["PGMID"] == "" then call as400Escape "CPD0084", "A transaction has a program: PGMID."; d = self~addEntry(job, p, "PCT", self~four(p["TRANSID"], "TRANSID"), "PGMID UCTRN"); d["STATUS"] = p["TRANSTS"]
::method do_addcicsppt
  use strict arg job, p
  self~local(p); if p["PGMID"]~length > 8 then call as400Escape "CPD0084", "PGMID has 1 to 8 characters."; d = self~addEntry(job, p, "PPT", p["PGMID"], "CICSMAP PGMOBJ"); d["STATUS"] = p["PGMSTS"]
::method do_addcicsfct
  use strict arg job, p
  self~local(p); if p["ACCMTH"] \== "*KEY" then call as400Escape "ALC0396", "ACCMTH(*KEY) is the access method that is modelled."; if p["FILEID"]~length > 8 then call as400Escape "CPD0084", "FILEID has 1 to 8 characters."; do x over p["RCDACT"]; if wordPos(x~text~upper, "*ADD *BROWSE *DLT *READ *UPD *NOADD *NOBROWSE *NODLT *NOREAD *NOUPD") = 0 then call as400Escape "CPD0084", "RCDACT:" x~text"."; end; d = self~addEntry(job, p, "FCT", p["FILEID"], "FILE RECOVER RCDACT"); d["RCDACT"] = d["RCDACT"]~upper; if d["RCDACT"]~pos("*READ") = 0 & d["RCDACT"]~pos("*NOREAD") = 0 then d["RCDACT"] = "*READ" d["RCDACT"]; d["STATUS"] = p["FILESTS"]
::method do_addcicsdct
  use strict arg job, p
  if p["TYPE"] == "*REMOTE" then call as400Escape "ALC0396", "Resources of another CICS system are not modelled."; if p["TYPE"] == "*EXTERNAL" & p["FILE"] == .nil then call as400Escape "CPD0084", "An external destination has a FILE."; if p["TYPE"] == "*INDIRECT" & p["PHYDEST"] == "" then call as400Escape "CPD0084", "An indirect destination has a PHYDEST."; ignore = self~addEntry(job, p, "DCT", self~four(p["DEST"], "DEST"), "TYPE FILE PHYDEST TRGLVL TRANSID RECOVER")
::method do_addcicstst
  use strict arg job, p
  if p["TSQUEUE"]~length > 8 then call as400Escape "CPD0084", "TSQUEUE has 1 to 8 characters."; ignore = self~addEntry(job, p, "TST", p["TSQUEUE"]~upper, "TYPE")
::method do_addcicsglt
  use strict arg job, p
  ignore = self~addEntry(job, p, "GLT", p["INSLIB"]"/"p["INSGRP"], "INSLIB INSGRP")
::method do_addcicssit
  use strict arg job, p
  ignore = self~addEntry(job, p, "SIT", "SIT", "GLTLIB GLTGRP")
::method removeEntry private
  use strict arg job, p, table, name
  g = self~groupOf(job, p, "*CHANGE"); if g~entries~remove(table name) == .nil then call as400Escape "ALC0396", "Group" g~qualified "has no entry" name "in" table"."; g~touched; job~complete(table "entry" name "is removed.")
::method do_rmvcicspct
  use strict arg job, p
  self~removeEntry(job, p, "PCT", p["TRANSID"]~upper)
::method do_rmvcicsppt
  use strict arg job, p
  self~removeEntry(job, p, "PPT", p["PGMID"])
::method do_rmvcicsfct
  use strict arg job, p
  self~removeEntry(job, p, "FCT", p["FILEID"])
::method do_rmvcicsdct
  use strict arg job, p
  self~removeEntry(job, p, "DCT", p["DEST"]~upper)
::method do_rmvcicstst
  use strict arg job, p
  self~removeEntry(job, p, "TST", p["TSQUEUE"]~upper)
::method do_rmvcicsglt
  use strict arg job, p
  self~removeEntry(job, p, "GLT", p["INSLIB"]"/"p["INSGRP"])
::method do_crtcicsmap
  use strict arg job, p
  q = p["MAP"]; n = q~name; m = p["SRCMBR"]~upper; if m == "*MAP" then m = n; lines = self~sourceOf(job, p["SRCFILE"], m, n); o = .As400CicsMapSet~new(n, "", lines); s = o~set; if s~name \== n then call as400Escape "ALC0391", "The map set in member" m "is" s~name", and the object is to be" n"."
  t = .nil; if s~language \== "" then do; f = p["LMAPSRC"]; if f~name == "*DEFAULT" then f = self~qualifiedOf(f~library"/"word("QRPGSRC QCLSRC QLBLSRC", max(1, wordPos(s~language, "RPG CL COBOL")))); t = job~locate(f~name, "*FILE", f~library, "*CHANGE"); if \t~isA(.As400SourceFile) then call as400Escape "CPF3210", t~qualified "is no source file."; x = p["LMAPMBR"]~upper; if x == "*MAP" then x = n; if t == self~find(job, p["SRCFILE"], "*FILE") & x == m then call as400Escape "ALC0391", "The symbolic map would take the place of its source: LMAPMBR."; y = s~symbolic; end
  if p["REPLACE"] == "*YES" then do; old = self~target(job, q)~find(n, "*USRSPC"); if old~isA(.As400CicsMapSet) then do; old~require(job, "*OBJEXIST"); old~library~remove(old); end; end; self~place(job, q, o, p["TEXT"]); if t \== .nil then do; t~put(x, y, s~language, "Symbolic map of" n); job~complete("Its symbolic map is member" x "of" t~qualified"."); end
::method do_dltcicsmap
  use strict arg job, p
  o = self~find(job, p["MAP"], "*USRSPC"); if \o~isA(.As400CicsMapSet) then call as400Escape "ALC0391", o~qualified "is a user space and no map set."; self~delete(job, p["MAP"], "*USRSPC")
/* regions and shells */
::method do_strcics
  use strict arg job, p
  self~special(job, "A control region", "*JOBCTL"); n = self~four(p["CTLRGN"], "CTLRGN"); if self~regions[n] \== .nil then call as400Escape "ALC0387", "Control region" n "is active."; if p["STRTYPE"] \== "*COLD" then call as400Escape "ALC0387", "STRTYPE("p["STRTYPE"]") is not modelled: queues are gone when the region ends, so every start is *COLD."
  g = .nil; if p["SITGRP"] \== "*FIRST" then g = self~groupAt(job, p["SITGRP"], p["SITLIB"]); else do l over job~libraryList; if p["SITLIB"] \== "*LIBL" then if l \== job~libraryNamed(p["SITLIB"]) then iterate; do x over l~objects("*USRSPC"); if g == .nil & x~isA(.As400CicsGroup) then if x~entries["SIT SIT"] \== .nil then g = x; end; end
  if g == .nil then call as400Escape "ALC0387", "No group with an entry of ADDCICSSIT was found."; s = g~entries["SIT SIT"]; if s == .nil then call as400Escape "ALC0387", "Group" g~qualified "has no system initialization table: ADDCICSSIT."; list = self~groupAt(job, s["GLTGRP"], s["GLTLIB"]); r = .As400CicsRegion~new(n, self~system); names = ""
  do e over list~of("GLT"); if e["INSLIB"] == "QCICS" then iterate; x = self~groupAt(job, e["INSGRP"], e["INSLIB"]); r~install(x); names = names x~name; end; if names == "" then do; r~install(list); names = list~name; end; self~regions[n] = r; r~note("Control region" n "started with" names~strip"."); job~complete("Control region" n "is active. Groups:" names~strip". STRCICSUSR" n "starts a shell.")
::method regionOf private
  use strict arg name
  r = self~regions[name~upper]; if r == .nil then call as400Escape "ALC0387", "There is no active control region" name~upper": STRCICS."; return r
::method do_endcics
  use strict arg job, p
  self~special(job, "A control region", "*JOBCTL"); r = self~regionOf(p["CTLRGN"]); r~ending = .true; do s over r~shells~copy; self~endShell(s, p["OPTION"]); end; if r~shells~items = 0 then do; self~regionOver(r); job~complete("Control region" r~name "is ended."); end; else job~complete("Control region" r~name "ends when" r~shells~items "tasks are over.")
::method endShell private
  use strict arg s, option
  s~leaving = .true; if option == "*CNTRLD" & s~task \== .nil then return; s~drop; if s~job~run \== .nil then self~system~endedAtScreen(s~job)
::method do_endcicsusr
  use strict arg job, p
  self~special(job, "The shell of another user", "*JOBCTL"); r = self~regionOf(p["CTLRGN"]); found = .array~new; do s over r~shells; j = s~job~string; if j == p["JOB"]~upper | j~substr(j~pos("/") + 1) == p["JOB"]~upper | s~job~name == p["JOB"]~upper then found~append(s); end
  if found~items \= 1 then call as400Escape "ALC0387", found~items "shells of region" r~name "have the job name" p["JOB"]"."; self~endShell(found[1], p["OPTION"]); job~complete("The shell of job" found[1]~job "is ended" || copies(" when its task is over", found[1]~active)".")
::method do_strcicsusr
  use strict arg job, p
  r = self~regionOf(p["CTLRGN"]); if r~ending then call as400Escape "ALC0387", "Control region" r~name "ends."; if job~cicsActive then call as400Escape "ALC0387", "This job is in CICS already."; t = p["TRANID"]~upper; d = p["DATA"]; if d == "*NONE" then d = ""; if t == "*DATA" then do; if d~strip == "" then call as400Escape "CPD0084", "TRANID(*DATA) needs DATA."; end; if t == "*NONE" & job~workstation == .nil then call as400Escape "ALC0387", "A shell without a transaction needs a person at a display."
  s = .As400CicsShell~new(r, job); job~cics = s; s~enter; if t \== "*NONE" then do; if t \== "*DATA" then do; s~single = .true; t = self~four(t, "TRANID"); end; else t = d~left(4)~word(1); s~first(t, d); end; s~go
::method do_wrkcics
  use strict arg job, p
  w = .As400WorkList~new("Work with CICS/400 Control Regions", "Region  Shells  Tasks due  Transactions", "(no active control region)")~option(4, "End", "ENDCICS &R")~option(5, "Display its log", "DSPCICSLOG &R"); do n over self~regions~allIndexes~sort; r = self~regions[n]; w~row(n~left(6) r~shells~items~right(7) r~due~items~right(10) r~of("PCT")~items~right(13), "R", n); end; job~work(w)
::method do_dspcicslog
  use strict arg job, p
  job~show(self~regionOf(p["CTLRGN"])~log)
