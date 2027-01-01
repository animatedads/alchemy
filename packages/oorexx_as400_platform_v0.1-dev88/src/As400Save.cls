/* As400Save.cls - save files: objects of a library as one text, and back, here or on another system.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The form is our own, not IBM's.  Lines: SAVE, OBJECT with its state, ROW for each record, and END with the number of lines
 * and a sum.  The sum finds damage; it does not prove who made the file.  So a restore trusts nothing that gives power:
 *   the owner is the one it had, if that profile is here; else QDFTOWN.  An object that is here already keeps its owner,
 *   its authorities and its list.  Private authorities do not travel.  A program that ran with its owner's authority does so
 *   again only when the person who restores has *ALLOBJ and *SECADM. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Logical.cls"
::requires "As400Printer.cls"
::requires "As400Apis.cls"
::requires "As400Modules.cls"
::requires "As400Cics.cls"
::requires "As400Pli.cls"
::options digits 40

::class As400SaveFile public subclass As400File
::attribute content                        /* .Array of lines, empty when nothing is saved in it */
::method init
  use strict arg name, text = ""
  self~init:super(name, text); self~attribute = "SAVF"; self~content = .array~new
::method state
  d = self~state:super; d["CONTENT"] = self~content~makeString("L", "0A"x)
  return d
::method restore
  use strict arg d
  self~restore:super(d); self~content = d["CONTENT"]~makeArray("0A"x)
::method describe
  out = self~describe:super
  if self~content~items = 0 then out~append("Contents . . : nothing is saved in it"); else out~append("Contents . . : library" self~content[1]~word(3)", saved" self~content[1]~word(4) self~content[1]~word(5) "on" self~content[1]~word(6))
  return out
/* ---- to and from a file of the host ---- */
::method take                              /* lines from outside: whole and undamaged, or a refusal */
  use strict arg lines
  if lines~items < 2 then call as400Escape "ALC0015", "That is no save file of this platform."
  if lines[1]~subWord(1, 2) \== "SAVE 1" then call as400Escape "ALC0015", "That is no save file of this platform; it begins with '"lines[1]~left(20)~strip"'."
  if lines~lastItem \== self~class~seal(lines~section(1, lines~items - 1)) then call as400Escape "ALC0015", "The save file is damaged or not complete."
  self~content = lines; self~touched
::method seal class
  use strict arg lines
  h = 7
  do l over lines; do i = 1 to max(1, l~length) by 12; h = (h * 281474976710677 + l~substr(i, 12)~c2d + 1) // 1208925819614629174706111; end; end
  return "END" lines~items h~d2x
/* ---- saving ---- */
::method save
  use strict arg library, objects, system, job = .nil
  out = .array~of("SAVE 1" library~name date("I") time("N") system~name)
  do o over objects
    out~append("OBJECT" o~class~id o~type o~name); d = o~state
    if o~isA(.As400MessageQueue) then do; do k over d~allIndexes; if k~left(2) == "M." then d~remove(k); end; d["MESSAGES"] = 0; end      /* only the description, as on the machine */
    do k over d~allIndexes~sort; if k~left(4) \== "AUT." then out~append("" k~c2x d[k]~string~c2x); end
    if o~isA(.As400PhysicalFile) & \o~isA(.As400LogicalFile) then do r over o~rows; t = "ROW"; do v over r; h = v~string~c2x; if h == "" then h = "-"; t = t copies("N", v~isA(.As400NoValue)) || h; end; out~append(t); end
  end
  out~append(self~class~seal(out)); self~content = out; self~touched
  do o over objects; if o~isA(.As400PhysicalFile) then if \o~isA(.As400LogicalFile) then if o~journal \== "" then system~journals~mark(o, "MS", job, "SAVED IN" self~name); end      /* APYJRNCHG FROMENT(*LASTSAVE) begins there */
/* ---- what is in it: .Array of .Array(class, type, name, state, rows) ---- */
::method objects
  out = .array~new; now = .nil
  do l over self~content
    select case l~word(1)
      when "OBJECT" then do; now = .array~of(l~word(2), l~word(3), l~word(4), .directory~new, .array~new); out~append(now); end
      when "ROW" then do; r = .array~new; do i = 2 to l~words; v = l~word(i); if v~left(1) == "N" then r~append(.As400NoValue~new(v~substr(2)~strip("L", "-")~x2c)); else if v == "-" then r~append(""); else r~append(v~x2c); end; now[5]~append(r); end
      when "SAVE", "END" then nop
      otherwise now[4][l~word(1)~x2c] = l~word(2)~x2c
    end
  end
  return out
::method savedLibrary
  if self~content~items = 0 then call as400Escape "CPF3782", "Nothing is saved in" self~qualified"."
  return self~content[1]~word(3)

/* one restore: .Array of saved objects -> into a library.  Each object by itself: what cannot be restored is said, and the rest goes on */
::class As400Restore public inherit As400Module
::constant CLASSES "AS400DATAAREA AS400DATAQUEUE AS400MESSAGEQUEUE AS400MESSAGEFILE AS400OUTPUTQUEUE AS400JOBQUEUE AS400SUBSYSTEM AS400JOBDESCRIPTION AS400MENU AS400PROGRAM AS400COMPILEDMODULE AS400DISPLAYFILE AS400PRINTERFILE AS400USERSPACE AS400SOURCEFILE AS400PHYSICALFILE AS400LOGICALFILE AS400SAVEFILE AS400CICSGROUP AS400CICSMAPSET AS400PLIPROGRAM"
::attribute done get
::attribute failed get                     /* .Array of texts */
::attribute notes get
::method init
  expose job library from done failed notes
  use strict arg job, library, from
  done = 0; failed = .array~new; notes = .array~new
::method run
  expose done failed library
  use strict arg objects
  do turn over .array~of("other", "AS400LOGICALFILE")                          /* physical files come before the logical ones over them */
    do o over objects
      if (o[1]~upper == "AS400LOGICALFILE") \= (turn == "AS400LOGICALFILE") then iterate
      t = self~one(o); if t == "" then done += 1; else failed~append(library~name"/"o[3] o[2]":" t)
    end
  end
  return self
::method one private
  expose job library from notes
  use strict arg o
  signal on syntax name refused
  if self~CLASSES~wordPos(o[1]~upper) = 0 then call as400Escape "ALC0015", "'"o[1]"' is no type that is restored."
  d = o[4]; name = as400Name(o[3]); cls = .context~package~findClass(o[1]); logical = o[1]~upper == "AS400LOGICALFILE"
  if d["NAME"] \== name then call as400Escape "ALC0015", "Its state belongs to another name."
  here = library~find(name, o[2]); if here \== .nil then if \job~has("*SAVSYS") then here~require(job, "*OBJEXIST")
  if here \== .nil then job~system~locks~need(job, here, "*EXCL")
  if here \== .nil then if here~isA(.As400PhysicalFile) then return self~records(here, o, d)
  system = job~system; owner = d["OWNER"]
  if system~qsys~find(owner, "*USRPRF") == .nil then do
    d["OWNER"] = "QDFTOWN"; notes~append(name o[2] "belongs to QDFTOWN: the profile" owner "is not on this system.")
    if d["ADOPTS"] == 1 then do; d["PUBLIC"] = "*EXCLUDE"; d["LIST"] = ""; end
  end
  if d["LIST"] \== "" then if system~qsys~find(d["LIST"], "*AUTL") == .nil then do; notes~append(name o[2] "is without its authorization list" d["LIST"]", which is not on this system."); d["LIST"] = ""; if d["PUBLIC"] == "*AUTL" then d["PUBLIC"] = "*EXCLUDE"; end
  if d["ADOPTS"] == 1 & \(job~has("*ALLOBJ") & job~has("*SECADM")) then do; d["ADOPTS"] = 0; notes~append(name o[2] "runs with the authority of its user only; to restore the other needs *ALLOBJ and *SECADM."); end
  again = .false
  if d["JOURNAL"] \== .nil then if d["JOURNAL"] \== "" then do                 /* back where it was, and its journal is there: the journaling goes on, as on the machine */
    parse value d["JOURNAL"] with l "/" n; l = system~library(l); if l \== .nil then again = l~find(n, "*JRN") \== .nil & library~name == from; if \again then do; d~remove("JOURNAL"); notes~append(name o[2] "is not journaled here: STRJRNPF."); end
  end
  if logical then do; t = ""; do b over d["BASE"]~makeArray(" "); t = t self~baseFor(b); end; d["BASE"] = t~strip; end
  new = cls~new(name); new~restore(d)
  if new~type \== o[2] then call as400Escape "ALC0015", "Its type is not that of its class."
  if here \== .nil then do; new~owner = here~owner; new~public = here~public; new~list = here~list; do u over here~authorities~allIndexes; new~authorities[u] = here~authorities[u]; end; library~release(here); end
  library~add(new)
  if new~isA(.As400PhysicalFile) & \logical then do
    signal on syntax name undone
    new~createTable; if o[5]~items > 0 then self~put(new, o[5])
    new~changed = d["CHANGED"]                                                  /* being restored is no change */
    if again then do; system~journals~mark(new, "MR", job, "RESTORED"); notes~append(name o[2] "is journaled to" new~journal "again."); end
  end
  return ""
undone:
  c = condition("O"); library~remove(new); return as400Caught(c)~string
refused:
  return as400Caught(condition("O"))~string
::method put private
  use strict arg file, rows
  n = file~definition~fields~items; do r over rows; if r~items \= n then call as400Escape "ALC0015", "A record has" r~items "values and the file" n "fields."; ignore = file~encode(r); end
  file~add(rows)
::method records private                   /* the file is here: its records are replaced, when it has the same format */
  expose job
  use strict arg here, o, d
  signal on syntax name refused
  if o[1]~upper == "AS400LOGICALFILE" then do; if here~isA(.As400LogicalFile) then return ""; call as400Escape "CPF3283", "There is a physical file of that name."; end      /* it has no records of its own */
  if here~isA(.As400LogicalFile) then call as400Escape "CPF3283", "There is a logical file of that name."
  t = .As400PhysicalFile~new(o[3]); t~restore(d)
  if t~levels \== here~levels then call as400Escape "CPF3283", "The file that is here has the format" here~levels", the saved one" t~levels"."
  if here~journal \== "" then call as400Escape "CPF3283", here~qualified "is journaled: ENDJRNPF, restore, STRJRNPF."
  old = here~rows; here~clear
  signal on syntax name back
  if o[5]~items > 0 then self~put(here, o[5])
  return ""
back:
  c = condition("O"); here~clear; if old~items > 0 then here~add(old); return as400Caught(c)~string
refused:
  return as400Caught(condition("O"))~string
::method baseFor private                   /* the physical file: beside it, when both came from one library; else where it was */
  expose library from job
  use strict arg base
  parse var base l "/" n
  if l == from then do; f = library~find(n, "*FILE"); if f \== .nil then if f~isA(.As400PhysicalFile) then return library~name"/"n; end
  x = job~system~library(l); f = .nil; if x \== .nil then f = x~find(n, "*FILE")
  if f == .nil then call as400Escape "CPF3204", "The physical file" base "is not here, nor" library~name"/"n"."
  return base
