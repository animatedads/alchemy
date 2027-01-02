/* As400Schedule.cls - the job schedule: jobs that are submitted at a time, once or again and again.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), January 2027.
 * The entries live in QUSRSYS/QDFTJOBSCD, *JOBSCD, as on IBM i, and outlive a power down.  The system looks at them whenever it has a turn: a terminal
 * server each second, a shell at its next command.  A time that passed while the system was down is treated as RCYACN says.
 * The keywords are those of IBM's ADDJOBSCDE (7.3).  Each job is submitted by SBMJOB with the authority of the user who made the entry. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400WorkList.cls"

/* ---- time: yyyymmdd and yyyymmddhhmmss, which sort as text ---- */
::routine as400Now public
  return date("S") || time("N")~changeStr(":", "")
::routine as400DateGiven public            /* as the system value QDATFMT has dates, with or without separators -> yyyymmdd, or an escape */
  use strict arg t, form
  d = t~strip~translate("   ", "/-.")~space(0); y = .nil; signal on syntax name no
  if d~verify("0123456789") > 0 | d == "" then signal no
  if d~length = 8 then return date("S", date("B", d, "S"), "B")      /* with the century: year first */
  if form == "JUL" then do; if d~length \= 5 then signal no; y = d~left(2); n = d~right(3); if n < 1 | n > 366 then signal no; full = date("S", date("B", century(y)"0101", "S") + n - 1, "B"); if full~left(4) \== century(y) then signal no; return full; end
  if d~length \= 6 then signal no
  select case form; when "YMD" then parse var d y 3 m 5 n; when "DMY" then parse var d n 3 m 5 y; otherwise parse var d m 3 n 5 y; end
  return date("S", date("B", century(y) || m || n, "S"), "B")
no: call as400Escape "CPD0084", "'"t"' is no date in the format" form "of this system (QDATFMT)."
::routine century
  use strict arg y
  return word("20 19", 1 + (y >= 40)) || y
::routine as400TimeGiven public            /* hhmm or hhmmss -> hhmmss */
  use strict arg t
  d = t~strip~translate("   ", ":.,")~space(0); if d~length = 4 then d = d"00"
  if d~length \= 6 | d~verify("0123456789") > 0 then call as400Escape "CPD0084", "'"t"' is no time: hhmm or hhmmss."
  if d~left(2) > 23 | d~substr(3, 2) > 59 | d~right(2) > 59 then call as400Escape "CPD0084", "'"t"' is no time: hhmm or hhmmss."; return d

/* when?  One time, or a rule that gives one after the other */
::class As400Timing public inherit As400Module
::constant DAYNAMES "*MON *TUE *WED *THU *FRI *SAT *SUN"
::attribute frequency get                  /* *ONCE *WEEKLY *MONTHLY */
::attribute date get                       /* yyyymmdd *MONTHSTR *MONTHEND *NONE */
::attribute days get                       /* of *MON .. *SUN, or "" */
::attribute time get                       /* hhmmss */
::attribute relative get                   /* of 1 2 3 4 5 *LAST */
::attribute omitted get                    /* dates */
::method init
  expose frequency date days time relative omitted
  use strict arg frequency, date, days, time, relative = "1", omitted = ""
::method given class                       /* as a command has them; now: when it is given */
  use strict arg f, d, day, t, rel, omit, form, now
  d = d~strip~upper; day = day~space~upper; t = t~strip~upper; rel = rel~space~upper; omit = omit~space~upper
  if day == "*NONE" then day = ""; if day == "*ALL" then day = self~DAYNAMES; do x over day~makeArray(" "); if x \== "" & self~DAYNAMES~wordPos(x) = 0 then call as400Escape "CPD0084", "SCDDAY is *NONE, *ALL or some of" self~DAYNAMES", not" x"."; end
  if day == "" & d == "*NONE" then call as400Escape "CPD0084", "Either SCDDATE or SCDDAY says when: both are *NONE."
  if day \== "" then do; if d \== "*NONE" & d \== "*CURRENT" then call as400Escape "CPD0084", "SCDDATE and SCDDAY exclude one another: one of them is *NONE."; d = "*NONE"; end
  if wordPos(d, "*NONE *MONTHSTR *MONTHEND") = 0 then do; if d == "*CURRENT" then d = now~left(8); else d = as400DateGiven(d, form); end
  if f == "*WEEKLY" & d~left(6) == "*MONTH" then call as400Escape "CPD0084", d "goes with *ONCE and *MONTHLY, not with *WEEKLY."
  if t == "*CURRENT" then t = now~substr(9); else t = as400TimeGiven(t)
  if rel == "" then rel = "1"; do x over rel~makeArray(" "); if x \== "" & wordPos(x, "1 2 3 4 5 *LAST") = 0 then call as400Escape "CPD0084", "RELDAYMON is some of 1 2 3 4 5 *LAST, not" x"."; end
  if rel \== "1" & (f \== "*MONTHLY" | day == "") then call as400Escape "CPD0084", "RELDAYMON goes with FRQ(*MONTHLY) and SCDDAY."
  o = ""; if omit \== "*NONE" then do x over omit~makeArray(" "); if x \== "" then o = o as400DateGiven(x, form); end
  return self~new(f, d, day, t, rel, o~strip)
::method after                             /* the next time behind that one, or "" */
  expose frequency date days time relative omitted
  use strict arg past
  if frequency == "*ONCE" & date~datatype("W") then do; if date || time >> past & omitted~wordPos(date) = 0 then return date || time; return ""; end
  b = date("B", past~left(8), "S"); if date~datatype("W") then b = max(b, date("B", date, "S"))
  do n = b to b + 2000                     /* five years: a 29th of February is among them */
    d = date("S", n, "B"); if d || time <<= past then iterate; if self~fits(d, n) & omitted~wordPos(d) = 0 then return d || time
  end
  return ""
::method fits private
  expose frequency date days relative
  use strict arg d, n
  name = self~DAYNAMES~word(n // 7 + 1)    /* 1 January 0001 was a Monday */
  last = date("S", n + 1, "B")~right(2) == "01"; day = d~right(2) + 0
  if date == "*MONTHSTR" then return day = 1; if date == "*MONTHEND" then return last
  if date~datatype("W") then do; if frequency == "*WEEKLY" then return (n - date("B", date, "S")) // 7 = 0; return date~right(2) == d~right(2); end
  if days~wordPos(name) = 0 then return .false; if frequency \== "*MONTHLY" then return .true
  return relative~wordPos((day - 1) % 7 + 1) > 0 | (relative~wordPos("*LAST") > 0 & date("S", n + 7, "B")~substr(5, 2) \== d~substr(5, 2))
::method dayText                           /* what WRKJOBSCDE has in its column */
  expose date days
  if days \== "" then do; if days~words = 7 then return "*ALL"; return days; end
  return date

/* ---- one entry ---- */
::class As400ScheduleEntry public
::constant FIELDS "NAME NUMBER COMMAND TEXT FRQ DATE DAYS TIME RELATIVE OMITTED SAVE RECOVERY JOBD JOBQ USER MSGQ OWNER STATUS NEXT LASTTIME LASTJOB LASTRESULT"
::attribute timing
::method init
  expose d
  d = .directory~new; self~timing = .nil
::method "[]"
  expose d
  use strict arg n
  return d[n]
::method "[]="
  expose d
  use strict arg v, n
  d[n] = v
::method text                              /* to keep it */
  expose d
  t = self~timing; d["FRQ"] = t~frequency; d["DATE"] = t~date; d["DAYS"] = t~days; d["TIME"] = t~time; d["RELATIVE"] = t~relative; d["OMITTED"] = t~omitted
  o = ""; do n over self~FIELDS~makeArray(" "); o = o d[n]~string~c2x"."; end; return o~strip
::method from class
  use strict arg text
  e = self~new; f = self~FIELDS~makeArray(" "); w = text~makeArray(" "); do i = 1 to f~items; if \w~hasIndex(i) then leave; v = w[i]~strip("T", "."); e[f[i]] = x2c(v); end
  e~timing = .As400Timing~new(e["FRQ"], e["DATE"], e["DAYS"], e["TIME"], e["RELATIVE"], e["OMITTED"]); return e

::class As400JobSchedule public subclass As400Object
::constant TYPE "*JOBSCD"
::attribute entries get
::method init
  expose entries last born soonest
  use strict arg name, text = ""
  self~init:super(name, text); entries = .array~new; last = 0; born = as400Now(); soonest = .nil
::method of class                          /* the one of the system, made at its first use */
  use strict arg system
  l = system~library("QUSRSYS"); o = l~find("QDFTJOBSCD", "*JOBSCD"); if o == .nil then do; o = self~new("QDFTJOBSCD", "Default job schedule"); l~add(o); end; return o
::method known class                       /* or .nil: nobody ever scheduled a job */
  use strict arg system
  l = system~library("QUSRSYS"); if l == .nil then return .nil; return l~find("QDFTJOBSCD", "*JOBSCD")
::method add
  expose entries last
  use strict arg e
  last += 1; e["NUMBER"] = last~right(6, "0"); entries~append(e); self~changes
::method remove
  expose entries
  use strict arg e
  entries~delete(entries~index(e)); self~changes
::method changes                           /* something is another now: the soonest time is looked for again */
  expose soonest
  soonest = .nil; self~touched
::method state
  expose entries last
  d = self~state:super; d["LAST"] = last; do i = 1 to entries~items; d["E"i~right(5, "0")] = entries[i]~text; end; return d
::method restore
  expose entries last
  use strict arg d
  self~restore:super(d); last = d["LAST"]; entries = .array~new; do k over d~allIndexes~sort; if k~left(1) == "E" & k~length = 6 then if k~substr(2)~datatype("W") then entries~append(.As400ScheduleEntry~from(d[k])); end
::method describe
  expose entries
  out = self~describe:super; out~append("Entries  . . :" entries~items); return out
::method tick                              /* what is due is submitted */
  expose entries soonest born
  use strict arg system
  if entries~items = 0 then return; now = as400Now(); if soonest \== .nil then if soonest >> now then return
  do e over entries~copy
    n = e["NEXT"]; if e["STATUS"] \== "SCD" | n == "" | n >> now then iterate
    how = "RUN"; if n << born then how = e["RECOVERY"]                        /* its time passed while the system was down */
    if how == "*NOSBM" then e["LASTRESULT"] = "Not submitted: the system was down at its time, and RCYACN(*NOSBM)."
    else self~submit(system, e, how == "*SBMHLD", now)
    if e~timing~frequency == "*ONCE" then do; e["NEXT"] = ""; if e["SAVE"] == "*YES" then e["STATUS"] = "SAV"; else self~remove(e); end
    else e["NEXT"] = e~timing~after(now)
    self~changes
  end
  s = "99991231235959"; do e over entries; if e["STATUS"] == "SCD" & e["NEXT"] \== "" & e["NEXT"] << s then s = e["NEXT"]; end; soonest = s; system~keep(self~library)
::method submit                            /* by the one who made the entry, with the authority that is that user's now */
  use strict arg system, e, held, now
  signal on syntax name no; e["LASTTIME"] = now; j = .nil
  j = system~newJob("QJOBSCD", e["OWNER"], "BATCH"); c = "SBMJOB CMD("e["COMMAND"]") JOB("e["NAME"]") JOBQ("e["JOBQ"]") JOBD("e["JOBD"]") USER("e["USER"]") INLLIBL(*JOBD) CURLIB(*USRPRF) HOLD("word("*NO *YES", 1 + held)")"
  o = j~do(c, .false); if \o~ok then do; m = o~message~string; signal refused; end
  w = o~text; p = w~pos("Job "); e["LASTJOB"] = w~substr(p + 4)~word(1); e["LASTRESULT"] = "Submitted."; self~over(system, j); return
no: m = as400Caught(condition("O"))~string
refused:
  e["LASTRESULT"] = "Not submitted:" m; if j \== .nil then self~over(system, j); q = system~operatorQueue; if q \== .nil then q~send(.As400Message~new("*INFO", "ALC0114", "Job schedule entry" e["NAME"] "number" e["NUMBER"] "was not submitted:" m))
::method over private
  use strict arg system, j
  j~end; system~jobs~removeItem(j)

/* ---- the commands ---- */
::class As400ScheduleCommands public mixinclass Object
::method addjobscdeTiming private          /* from the values of a command */
  use strict arg p, f, now
  return .As400Timing~given(f, p["SCDDATE"], p["SCDDAY"]~translate(" ", "()"), p["SCDTIME"], p["RELDAYMON"]~translate(" ", "()"), p["OMITDATE"]~translate(" ", "()"), self~system~value("QDATFMT"), now)
::method do_addjobscde
  use strict arg job, p
  signal on syntax name no; e = .As400ScheduleEntry~new; now = as400Now(); e~timing = self~addjobscdeTiming(p, p["FRQ"], now)
  n = p["JOB"]; if n == "*JOBD" then do; d = job~user~jobDescription; if p["JOBD"] \== "*USRPRF" then d = p["JOBD"]; n = d~substr(d~pos("/") + 1); end
  s = .As400JobSchedule~of(self~system); s~require(job, "*CHANGE"); e["NAME"] = as400Name(n, "job name"); e["OWNER"] = job~userName; e["STATUS"] = "SCD"; e["LASTTIME"] = ""; e["LASTJOB"] = ""; e["LASTRESULT"] = ""
  self~fillEntry(job, e, p, .false)
  if p["SAVE"] == "*YES" & p["FRQ"] \== "*ONCE" then call as400Escape "CPD0084", "SAVE goes with FRQ(*ONCE)."
  at = now; c = p["SCDDATE"]~upper == "*CURRENT" & p["SCDTIME"]~upper == "*CURRENT"; if c & p["FRQ"] \== "*MONTHLY" & e~timing~days == "" then e["NEXT"] = now; else e["NEXT"] = e~timing~after(at)
  if e["NEXT"] == "" then call as400Escape "ALC0113", "The date and time have passed already."
  s~add(e); job~complete("Job schedule entry" e["NAME"] "number" e["NUMBER"] "added.", "CPC1238"); return
no: m = as400Caught(condition("O")); call as400Escape "CPF1633", "Job schedule entry" p["JOB"] "not added:" m~text
::method fillEntry private                 /* what ADD and CHG have in common; *SAME leaves it */
  use strict arg job, e, p, change
  sys = self~system
  if p["CMD"] \== "*SAME" then do; if p["CMD"]~length > 512 then call as400Escape "CPD0084", "CMD has at most 512 characters."; ignore = self~readCommand(job, p["CMD"]); e["COMMAND"] = p["CMD"]; end
  u = p["USER"]~upper; if u \== "*SAME" then do; if u == "*CURRENT" then x = job~user; else if u == "*JOBD" then call as400Escape "ALC0113", "USER(*JOBD): a job description has no user here."; else x = sys~user(u); if x \== job~user then x~require(job, "*USE"); e["USER"] = x~name; end
  d = p["JOBD"]~upper; if d \== "*SAME" then do; if d \== "*USRPRF" then d = self~findFor(job, d, "*JOBD", "*USE")~qualified; e["JOBD"] = d; end
  q = p["JOBQ"]~upper; if q \== "*SAME" then do; if q == "*JOBD" then q = "QGPL/QBATCH"; e["JOBQ"] = self~findFor(job, q, "*JOBQ", "*USE")~qualified; end
  q = p["MSGQ"]~upper; if q \== "*SAME" then do; if q \== "*USRPRF" then call as400Escape "ALC0113", "MSGQ("q"): the end of a job is told to the user who submitted it, and nobody else here. *USRPRF."; e["MSGQ"] = q; end
  if p["SAVE"] \== "*SAME" then e["SAVE"] = p["SAVE"]; if p["RCYACN"] \== "*SAME" then e["RECOVERY"] = p["RCYACN"]; t = p["TEXT"]; if t~upper \== "*SAME" then do; if t~upper == "*BLANK" then t = ""; e["TEXT"] = t~left(50)~strip("T"); end
::method findFor private
  use strict arg job, name, type, rights
  parse var name l "/" n; if n == "" then do; n = l; l = ""; end; if l == "" then o = job~search(n, type); else o = job~libraryNamed(l)~find(n, type); if o == .nil then call as400Escape "CPF9801", "Object" name "type" type "not found."; o~require(job, rights); return o
/* the entries that JOB and ENTRYNBR mean, which this user may change */
::method entriesFor private
  use strict arg job, p
  s = .As400JobSchedule~of(self~system); n = p["JOB"]~upper; k = p["ENTRYNBR"]~upper; generic = n == "*ALL" | n~right(1) == "*"; out = .array~new
  if k \== "*ONLY" & k \== "*ALL" then do; if \k~datatype("W") | k~length > 6 then call as400Escape "CPD0084", "ENTRYNBR is *ONLY, *ALL or a number."; k = k~right(6, "0"); end
  if generic & k \== "*ALL" then call as400Escape "CPF1646", "Entry number must be *ALL when a generic name is given."
  do e over s~entries; if n \== "*ALL" then if generic then do; if \e["NAME"]~abbrev(n~left(n~length - 1)) then iterate; end; else if e["NAME"] \== n then iterate; if k~datatype("W") then if e["NUMBER"] \== k then iterate; out~append(e); end
  if out~items = 0 then do; if k~datatype("W") then call as400Escape "CPF1628", "Job schedule entry" n "number" k "not found."; call as400Escape "CPF1645", "No job schedule entries found for" n"."; end
  if k == "*ONLY" & out~items > 1 then call as400Escape "CPF1629", "There are" out~items "job schedule entries" n": ENTRYNBR says which."
  mine = .array~new; do e over out; if job~has("*JOBCTL") | e["OWNER"] == job~userName then mine~append(e); end
  if mine~items = 0 then call as400Escape "CPF1630", "Not authorized to job schedule entry" n": it belongs to" out[1]["OWNER"]", and that needs *JOBCTL."
  return mine
::method do_chgjobscde
  use strict arg job, p
  e = self~entriesFor(job, p)[1]; s = .As400JobSchedule~of(self~system); signal on syntax name no; old = .As400ScheduleEntry~from(e~text); now = as400Now(); t = e~timing
  new = .false; do k over .array~of("FRQ", "SCDDATE", "SCDDAY", "SCDTIME", "RELDAYMON", "OMITDATE"); if p[k] \== "*SAME" then new = .true; end
  if p["CMD"] \== "*SAME" & e["OWNER"] \== job~userName & \job~has("*ALLOBJ") then call as400Escape "CPF1630", "The command of entry" e["NAME"] "runs with the authority of" e["USER"]", and only" e["OWNER"] "changes it."      /* *JOBCTL alone must not make somebody else's job do something */
  if p["USER"] \== "*SAME" & e["OWNER"] \== job~userName & \job~has("*ALLOBJ") then call as400Escape "CPF1630", "Only" e["OWNER"] "changes the user of entry" e["NAME"]"."
  self~fillEntry(job, e, p, .true)
  if new then do
    f = p["FRQ"]; if f == "*SAME" then f = t~frequency; q = .directory~new; form = self~system~value("QDATFMT")
    q["SCDDAY"] = p["SCDDAY"]; q["SCDDATE"] = p["SCDDATE"]; if p["SCDDAY"] == "*SAME" then do; q["SCDDAY"] = t~days; if p["SCDDATE"] \== "*SAME" & p["SCDDATE"] \== "*NONE" then q["SCDDAY"] = "*NONE"; end
    if p["SCDDATE"] == "*SAME" then do; q["SCDDATE"] = t~date; if q["SCDDAY"] \== "" & q["SCDDAY"] \== "*NONE" then q["SCDDATE"] = "*NONE"; end
    q["SCDTIME"] = p["SCDTIME"]; if q["SCDTIME"] == "*SAME" then q["SCDTIME"] = t~time; q["RELDAYMON"] = p["RELDAYMON"]; if q["RELDAYMON"] == "*SAME" then do; q["RELDAYMON"] = t~relative; if f \== "*MONTHLY" | q["SCDDAY"] == "" | q["SCDDAY"] == "*NONE" then q["RELDAYMON"] = "1"; end
    q["OMITDATE"] = p["OMITDATE"]; if q["OMITDATE"] == "*SAME" then do; q["OMITDATE"] = t~omitted; if q["OMITDATE"] == "" then q["OMITDATE"] = "*NONE"; end
    if q["SCDDAY"] == "" then q["SCDDAY"] = "*NONE"; e~timing = self~addjobscdeTiming(q, f, now); e["NEXT"] = e~timing~after(now); if e["NEXT"] == "" then call as400Escape "ALC0113", "The date and time have passed already."; if e["STATUS"] == "SAV" then e["STATUS"] = "SCD"
  end
  if e["SAVE"] == "*YES" & e~timing~frequency \== "*ONCE" then call as400Escape "CPD0084", "SAVE goes with FRQ(*ONCE)."
  s~changes; job~complete("Job schedule entry" e["NAME"] "number" e["NUMBER"] "changed.", "CPC1239"); return
no: m = as400Caught(condition("O")); do n over e~FIELDS~makeArray(" "); e[n] = old[n]; end; e~timing = old~timing; call as400Escape "CPF1632", "Job schedule entry" e["NAME"] "number" e["NUMBER"] "not changed:" m~text
::method do_rmvjobscde
  use strict arg job, p
  a = self~entriesFor(job, p); s = .As400JobSchedule~of(self~system); do e over a; s~remove(e); end; self~toldOf(job, a, "removed")
::method do_hldjobscde
  use strict arg job, p
  a = self~entriesFor(job, p); do e over a; if e["STATUS"] == "SCD" then e["STATUS"] = "HLD"; end; .As400JobSchedule~of(self~system)~changes; self~toldOf(job, a, "held")
::method do_rlsjobscde                     /* a time that passed while it was held is over */
  use strict arg job, p
  a = self~entriesFor(job, p); now = as400Now(); do e over a; if e["STATUS"] == "HLD" then do; e["STATUS"] = "SCD"; if e["NEXT"] \== "" & e["NEXT"] << now then e["NEXT"] = e~timing~after(now); end; end; .As400JobSchedule~of(self~system)~changes; self~toldOf(job, a, "released")
::method toldOf private
  use strict arg job, a, what
  if a~items = 1 then job~complete("Job schedule entry" a[1]["NAME"] "number" a[1]["NUMBER"] what"."); else job~complete(a~items "job schedule entries" what".")
::method do_wrkjobscde
  use strict arg job, p
  n = p["JOB"]~upper; s = .As400JobSchedule~known(self~system); l = .array~new; form = self~system~value("QDATFMT")
  if s \== .nil then do e over s~entries; if n \== "*ALL" then if n~right(1) == "*" then do; if \e["NAME"]~abbrev(n~left(n~length - 1)) then iterate; end; else if e["NAME"] \== n then iterate; l~append(.array~of(e["NAME"]~left(10) || e["NUMBER"], e)); end
  l~sortWith(.As400ScheduleOrder~new)
  if p["PRTFMT"] == "*FULL" then do x over l
    e = x[2]; t = e~timing; job~show("Job  . . . . . :" e["NAME"] "  Entry number" e["NUMBER"] "  Status" e["STATUS"]); job~show("  Command  . . :" e["COMMAND"]); job~show("  Frequency  . :" t~frequency "  Days or date" shownDate(t~dayText, self~system, form) "  Time" shownTime(t~time) || copies("  Relative days" t~relative, t~frequency == "*MONTHLY" & t~days \== ""))
    job~show("  Next . . . . :" shownWhen(e["NEXT"], self~system, form) "  Recovery" e["RECOVERY"] "  Save" e["SAVE"]); if t~omitted \== "" then do; o = ""; do y over t~omitted~makeArray(" "); o = o shownDate(y, self~system, form); end; job~show("  Omitted  . . :"o); end
    job~show("  Job queue  . :" e["JOBQ"] "  Job description" e["JOBD"] "  User" e["USER"] "  Entry made by" e["OWNER"]); if e["LASTTIME"] \== "" then job~show("  Last . . . . :" shownWhen(e["LASTTIME"], self~system, form) e["LASTJOB"] e["LASTRESULT"]); if e["TEXT"] \== "" then job~show("  Text . . . . :" e["TEXT"])
  end
  if p["PRTFMT"] == "*FULL" & l~items > 0 then return
  w = .As400WorkList~new("Work with Job Schedule Entries", "Job        Number Status Date       Time     Frequency Recovery Next submit", "(no job schedule entries)")
  w~option(2, "Change", "CHGJOBSCDE JOB(&JOB) ENTRYNBR(&NBR)")~option(3, "Hold", "HLDJOBSCDE JOB(&JOB) ENTRYNBR(&NBR)")~option(4, "Remove", "RMVJOBSCDE JOB(&JOB) ENTRYNBR(&NBR)")~option(5, "Details", "WRKJOBSCDE JOB(&JOB) PRTFMT(*FULL)")~option(6, "Release", "RLSJOBSCDE JOB(&JOB) ENTRYNBR(&NBR)")
  do x over l; e = x[2]; t = e~timing; d = t~dayText; if d~words > 1 then d = "USER DEF"; else d = shownDate(d, self~system, form); w~row(e["NAME"]~left(10) e["NUMBER"] e["STATUS"]~left(6) d~left(10) shownTime(t~time) t~frequency~left(9) e["RECOVERY"]~left(8) shownWhen(e["NEXT"], self~system, form), "JOB", e["NAME"], "NBR", e["NUMBER"]); end
  job~work(w)
::routine shownDate
  use strict arg d, system, form
  if \d~datatype("W") then return d; d = system~dateAs(d, form); if d~length = 5 then return d~left(2)"/"d~right(3); return d~left(2)"/"d~substr(3, 2)"/"d~right(2)
::routine shownTime
  use strict arg t
  return t~left(2)":"t~substr(3, 2)":"t~right(2)
::routine shownWhen
  use strict arg w, system, form
  if w == "" then return "*NONE"; return shownDate(w~left(8), system, form) shownTime(w~substr(9))
::class As400ScheduleOrder inherit Comparator
::method compare
  use strict arg a, b
  return a[1]~compareTo(b[1])
