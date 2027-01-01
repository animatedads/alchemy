/* As400Locks.cls - who holds what: objects, and records.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The five lock states and which of them go together are as IBM's CL documentation gives them.  A job is never in its own way.
 * A lock is held by ALCOBJ until DLCOBJ or the end of the job, or by a program for the files it has open and for itself.
 * A record is locked while a program that has it for update waits at its screen: the CPU emulator says which one it is.
 * One thread: nobody else can let go while somebody waits, so nothing waits here.  What is in use is refused at once. */
::requires "As400Core.cls"
::requires "As400Logical.cls"
::requires "As400WorkList.cls"

::class As400Locks public inherit As400Module
::constant STATES "*SHRRD *SHRUPD *SHRNUP *EXCLRD *EXCL"
::method init
  expose held records kept
  kept = .array~new                        /* the same, by COMMIT: records that a job changed under commitment control */
  held = .array~new                        /* of .Array(job, object, state, by); by: ALCOBJ or the program's name */
  records = .array~new                     /* of .Array(job, physical file, record's values, its number, by) */
::method goTogether class                  /* may somebody have the second when another has the first? */
  use strict arg one, other
  select case one
    when "*SHRRD" then return other \== "*EXCL"
    when "*SHRUPD" then return wordPos(other, "*SHRUPD *SHRRD") > 0
    when "*SHRNUP" then return wordPos(other, "*SHRNUP *SHRRD") > 0
    when "*EXCLRD" then return other == "*SHRRD"
    otherwise return .false
  end
::method against                           /* the lock of another job that is in the way, or .nil */
  expose held
  use strict arg job, object, state
  do l over held; if l[1] \== job & l[2] == object then if \self~class~goTogether(l[3], state) then return l; end
  return .nil
::method need                              /* for the moment of a command: is it free enough?  or CPF3202, CPF1002 */
  use strict arg job, object, state
  if state == "*EXCL" then if job~isOpen(object) then call as400Escape "CPF3202", object~qualified "is open in this job: a program that returned with LR off has it.  RCLRSC closes it."
  if state == "*EXCL" then do l over self~of(object); if l[1] == job & l[4] == "COMMIT" then call as400Escape "CPF3202", object~qualified "type" object~type "has changes of this job that are not committed."; end
  l = self~against(job, object, state); if l == .nil then return
  id = "CPF1002"; if object~type == "*FILE" then id = "CPF3202"
  call as400Escape id, object~qualified "type" object~type "is in use: job" l[1] "holds" l[3] "by" l[4]", and" state "is needed."
::method take
  expose held
  use strict arg job, object, state, by
  self~need(job, object, state); held~append(.array~of(job, object, state, by))
::method give                              /* one lock of that state; .false when there is none */
  expose held
  use strict arg job, object, state, by
  do i = held~items to 1 by -1; l = held[i]; if l[1] == job & l[2] == object & l[3] == state & l[4] == by then do; held~delete(i); return .true; end; end
  return .false
::method leave                             /* all of a job, or what its program holds */
  expose held records
  use strict arg job, programs = .false
  if \programs then self~committed(job)
  do i = held~items to 1 by -1; if held[i][1] == job then if \programs | wordPos(held[i][4], "ALCOBJ COMMIT") = 0 then held~delete(i); end
  if programs then do x over job~activeHolds; held~append(.array~of(job, x[1], x[2], x[3])); end      /* programs that returned with LR off keep their files */
  do i = records~items to 1 by -1; if records[i][1] == job then records~delete(i); end
  if programs then do x over job~activeRecords; records~append(.array~of(job, x[1], x[2], x[3], x[4])); end
::method gone                              /* the object is not there any more: nobody holds it */
  expose held records kept
  use strict arg object
  do i = held~items to 1 by -1; if held[i][2] == object then held~delete(i); end; do l over .array~of(records, kept); do i = l~items to 1 by -1; if l[i][2] == object then l~delete(i); end; end
::method of                                /* the locks of an object */
  expose held
  use strict arg object
  out = .array~new; do l over held; if l[2] == object then out~append(l); end; return out
/* ---- records ---- */
::method recordsOf                         /* of a physical file, those of other jobs than this one (.nil: of all) */
  expose records kept
  use strict arg object, job = .nil
  out = .array~new; do l over .array~of(records, kept); do r over l; if r[2] == object & r[1] \== job then out~append(r); end; end; return out
/* commitment control: what a change leaves behind is locked until the cycle ends, and the file is not free either */
::method commits
  expose held kept
  use strict arg job, object, type, record, place
  mine = .false; do l over self~of(object); mine = mine | l[1] == job & l[4] == "COMMIT"; end; if \mine then held~append(.array~of(job, object, "*SHRUPD", "COMMIT"))
  if wordPos(type, "UB DL") > 0 then do i = kept~items to 1 by -1; if kept[i][1] == job & kept[i][2] == object then if as400Same(kept[i][3], record) then do; kept~delete(i); leave; end; end
  if wordPos(type, "UP PT") > 0 then kept~append(.array~of(job, object, record, place, "COMMIT"))
::method committed
  expose held kept
  use strict arg job
  do i = kept~items to 1 by -1; if kept[i][1] == job then kept~delete(i); end
  do i = held~items to 1 by -1; if held[i][1] == job & held[i][4] == "COMMIT" then held~delete(i); end
::method takeRecords                       /* what a job has now, instead of what it had.  -> the record that another job has, or .nil */
  expose records
  use strict arg job, list
  do i = records~items to 1 by -1; if records[i][1] == job then records~delete(i); end
  do x over list; do r over self~recordsOf(x[1], job); if as400Same(r[3], x[2]) then return r; end; end
  do x over list; records~append(.array~of(job, x[1], x[2], x[3], x[4])); end
  return .nil
::method touches                           /* a record is to be changed: or CPF5027 */
  use strict arg job, object, row
  do r over self~recordsOf(object, job); if as400Same(r[3], row) then self~refuse(r); end
::method refuse
  use strict arg r
  call as400Escape "CPF5027", "Record" r[4] "of" r[2]~qualified "is in use by job" r[1]"."

::routine as400Same public                 /* two records with the same values */
  use strict arg a, b
  if a~items \= b~items then return .false
  do i = 1 to a~items; if a[i] \== b[i] | a[i]~isA(.As400NoValue) \= b[i]~isA(.As400NoValue) then return .false; end
  return .true

/* ---- the commands ---- */
::class As400LockCommands public mixinclass Object
::method lockList private                  /* OBJ((X *FILE *EXCL) (Y *DTAARA *SHRRD)), or one without the inner brackets -> .Array of .Array(object, state) */
  use strict arg job, p
  a = .array~new; do e over p["OBJ"]; a~append(e~text); end
  if a~items > 0 then if a[1]~left(1) \== "(" then a = .array~of("("a~makeString("L", " ")")")
  out = .array~new
  do t over a
    w = self~partsOf(t~strip~substr(2, t~strip~length - 2)); if w~items \= 3 then call as400Escape "CPD0084", "An element of OBJ is (NAME TYPE STATE), not" t"."
    s = w[3]~upper; if wordPos(s, .As400Locks~STATES) = 0 then call as400Escape "CPD0084", s "is no lock state:" .As400Locks~STATES"."
    q = self~qualifiedOf(w[1]); out~append(.array~of(job~locate(q~name, w[2]~upper, q~library, "*OBJOPR"), s))
  end
  return out
::method do_alcobj                         /* all of them or none */
  use strict arg job, p
  list = self~lockList(job, p); locks = self~system~locks
  do x over list; locks~need(job, x[1], x[2]); end
  do x over list; locks~take(job, x[1], x[2], "ALCOBJ"); end
  job~complete(list~items "objects are allocated.")
::method do_dlcobj                         /* what is not held is no error, as on the machine */
  use strict arg job, p
  n = 0; do x over self~lockList(job, p); n += self~system~locks~give(job, x[1], x[2], "ALCOBJ"); end; job~complete(n "locks are given back.")
::method do_wrkobjlck
  use strict arg job, p
  o = job~locate(p["OBJ"]~name, p["OBJTYPE"]~upper, p["OBJ"]~library, "*OBJOPR")
  w = .As400WorkList~new("Work with Object Locks" o~qualified o~type, "Job                          Lock      By", "(no locks)")~option(4, "End job", "ENDJOB JOB(&JOB)")~option(5, "Display log", "DSPJOBLOG JOB(&JOB)")
  do l over self~system~locks~of(o); w~row(l[1]~string~left(28) l[3]~left(9) l[4], "JOB", l[1]~string); end
  job~work(w)
::method do_dsprcdlck
  use strict arg job, p
  f = job~locate(p["FILE"]~name, "*FILE", p["FILE"]~library, "*OBJOPR"); if \f~isA(.As400PhysicalFile) then call as400Escape "CPF3210", f~qualified "has no records of its own."
  w = .As400WorkList~new("Work with Record Locks" f~qualified, "    Record Job                          Lock  By", "(no records are locked)")~option(4, "End job", "ENDJOB JOB(&JOB)")~option(5, "Display log", "DSPJOBLOG JOB(&JOB)")
  do r over self~system~locks~recordsOf(f~physical); w~row(r[4]~right(10) r[1]~string~left(28) "UPDAT" r[5], "JOB", r[1]~string); end
  job~work(w)
