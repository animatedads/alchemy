/* As400Journal.cls - journals, and commitment control: what a job changed is made final, or taken back, all of it.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * A physical file is journaled from STRJRNPF on.  Then each change of a record, by whomever, is an entry: PT added, UB and UP before and
 * after, DL deleted.  A job with STRCMTCTL has its changes to journaled files in a cycle: SC, the changes, CM or RB.  They are in the
 * database at once, and everybody sees them; but the records stay locked, and nobody else changes them, until COMMIT or ROLLBACK.
 * ROLLBACK writes entries too: UR and BR, DR.  MQ messages under SYNCPOINT go with it.  (Letters: IBM, journal entries by code and type.)
 *
 * A change and its entries belong together, also when the power goes between them:
 *   1  the file INFLIGHT gets the records as they were          no end mark: nothing was changed yet, it is thrown away
 *   2  the database is changed, one transaction for a library   end mark of 1 only: the records are put back
 *   3  INFLIGHT gets the entries                                end mark of 3: entries that the journal has not yet are added
 *   4  the receiver gets the entries, INFLIGHT goes
 * At the start of the system that is finished first; then every cycle without CM or RB is taken back.
 * A receiver is a file of lines in the folder of its library: only ever added to. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::requires "As400Logical.cls"
::requires "As400WorkList.cls"
::requires "As400Schedule.cls"
::options digits 40

::class As400JournalEntry public inherit As400Module
::attribute sequence
::attribute code get
::attribute type get
::attribute at get
::attribute job get
::attribute user get
::attribute program get
::attribute object get                     /* LIB/NAME, or "" */
::attribute place get                      /* the record's place in the file at that moment */
::attribute cycle get                      /* "" outside of commitment control */
::attribute record get                     /* .Array of the values, or .nil */
::attribute undoes                         /* of a rollback's entry: the number of the one it takes back, or 0 */
::method init
  expose code type at job user program object place cycle record
  use strict arg code, type, job, user, program, object = "", place = 0, cycle = "", record = .nil, at = (date("I") time("L")), undoes = 0, sequence = 0
  self~undoes = undoes; self~sequence = sequence
::method line
  expose code type at job user program object place cycle record
  t = self~sequence code type; do v over .array~of(at, job, user, program, object, cycle); t = t as400Hex(v); end
  return t place self~undoes as400RecordLine(record) "."
::method read class                        /* or .nil: a line that was not written completely */
  use strict arg l
  if l~words \= 13 | l~word(13) \== "." then return .nil
  v = .array~new; do i = 4 to 9; v~append(as400Unhex(l~word(i))); end
  return self~new(l~word(2), l~word(3), v[2], v[3], v[4], v[5], l~word(10), v[6], as400LineRecord(l~word(12)), v[1], l~word(11), l~word(1))
::routine as400Hex
  use strict arg t
  if t == "" then return "-"; return t~c2x
::routine as400Unhex
  use strict arg t
  if t == "-" then return ""; return t~x2c
::routine as400RecordLine public
  use strict arg r
  if r == .nil then return "-"
  t = "R"; do v over r; t = t || copies("N", v~isA(.As400NoValue)) || v~string~c2x","; end; return t
::routine as400LineRecord public
  use strict arg t
  if t == "-" then return .nil
  r = .array~new; t = t~substr(2); do while t \== ""; parse var t v "," t; if v~left(1) == "N" then r~append(.As400NoValue~new(v~substr(2)~x2c)); else r~append(v~x2c); end; return r

/* *JRNRCV: the entries */
::class As400JournalReceiver public subclass As400Object
::constant TYPE "*JRNRCV"
::attribute journal                        /* LIB/NAME of the one it is or was attached to, or "" */
::method init
  use strict arg name, text = ""
  self~init:super(name, text); self~journal = ""
::method path private
  f = self~library~database~root; return f~left(f~length - 3)"/"self~name".RCV"
::method entries
  expose entries
  if var("ENTRIES") then return entries
  entries = .array~new; if \SysIsFile(self~path) then return entries
  s = .stream~new(self~path); lines = s~arrayIn; s~close; torn = .false
  do l over lines; e = .As400JournalEntry~read(l); if e == .nil then torn = .true; else entries~append(e); end
  if torn then do; s = .stream~new(self~path); s~open("write replace"); do e over entries; s~lineOut(e~line); end; s~close; end     /* the last line, when the power went */
  return entries
::method put
  use strict arg list
  a = self~entries; s = .stream~new(self~path); t = ""; do e over list; t = t || e~line || "0A"x; end
  s~open("write append"); if s~charOut(t) \= 0 then call as400Escape "ALC0002", "The receiver" self~qualified "cannot be written."; s~close; a~appendAll(list)
::method destroyed
  call SysFileDelete self~path
::method state
  d = self~state:super; d["JOURNAL"] = self~journal; return d
::method restore
  use strict arg d
  self~restore:super(d); self~journal = d["JOURNAL"]
::method describe
  out = self~describe:super; e = self~entries; t = "no entries"; if e~items > 0 then t = "entries" e[1]~sequence "to" e~lastItem~sequence
  j = self~journal; if j == "" then j = "(none)"; out~append("Journal  . . :" j "  " t); return out

/* *JRN: its receivers, the last one is attached */
::class As400Journal public subclass As400Object
::constant TYPE "*JRN"
::attribute receivers                      /* LIB/NAME with blanks between */
::attribute last                           /* the last number when the last receiver was attached */
::method init
  use strict arg name, text = "", receivers = ""
  self~init:super(name, text); self~receivers = receivers; self~last = 0
::method state
  d = self~state:super; d["RECEIVERS"] = self~receivers; d["LAST"] = self~last; return d
::method restore
  use strict arg d
  self~restore:super(d); self~receivers = d["RECEIVERS"]; self~last = d["LAST"]
::method describe
  out = self~describe:super; out~append("Receivers  . :" self~receivers "  (the last is attached)"); return out

/* what a job has under commitment control */
::class As400CommitmentDefinition public inherit As400Module
::attribute cycle get
::attribute pending get                    /* .Array of .Array(journal, entry), in their order */
::attribute journals get                   /* that have its SC */
::attribute level get
::attribute savepoints get                 /* .Array of .Array(name, unique, how many changes were pending), the oldest first */
::method init
  expose level job
  use strict arg job, level
  self~next
::method next
  expose cycle pending journals job savepoints
  savepoints = .array~new; cycle = job~number"."date("S")time("L")~translate("", ":."); cycle = cycle~space(0); pending = .array~new; journals = .array~new

::class As400Journaling public inherit As400Module
::method init
  expose system
  use strict arg system
::method inflight private
  expose system
  return system~root"/INFLIGHT"
::method object private                    /* LIB/NAME of a type, or .nil */
  expose system
  use strict arg q, type
  parse var q l "/" n; l = system~library(l); if l == .nil then return .nil
  return l~find(n, type)
::method journalOf                         /* of a physical file, or .nil */
  use strict arg file
  if file~journal == "" then return .nil
  j = self~object(file~journal, "*JRN"); if j == .nil then call as400Escape "ALC0042", "The journal" file~journal "of" file~qualified "is not there; ENDJRNPF ends the journaling."
  return j
::method receiverOf                        /* the attached one */
  use strict arg journal
  r = self~object(journal~receivers~word(journal~receivers~words), "*JRNRCV"); if r == .nil then call as400Escape "ALC0042", "The receiver of" journal~qualified "is not there."
  return r
::method entriesOf
  use strict arg journal, which = (journal~receivers~makeArray(" "))
  out = .array~new; do q over which; r = self~object(q, "*JRNRCV"); if r \== .nil then out~appendAll(r~entries); end
  return out
::method numbered private                  /* the entries get their numbers.  -> the last one */
  use strict arg journal, list
  r = self~receiverOf(journal); n = journal~last; if r~entries~items > 0 then n = r~entries~lastItem~sequence
  do e over list; n += 1; e~sequence = n; end
/* ---- a change of files: begin, the change, finish; abandon when it failed.  .nil when none of them is journaled ---- */
::method begin
  use strict arg job, files, program = "*CMD"
  t = .directory~new; t["JOB"] = job; t["PROGRAM"] = program; t["FILES"] = .array~new; t["GONE"] = .identityTable~new; seen = .array~new
  do f over files
    f = f~physical; if seen~hasItem(f) then iterate; seen~append(f)
    if self~journalOf(f) == .nil then do; if job~commitment \== .nil then job~unprotected(f); iterate; end
    ignore = self~receiverOf(self~journalOf(f)); t["FILES"]~append(.array~of(f, f~rows))
  end
  if t["FILES"]~items = 0 then return .nil
  self~hold(t["FILES"]); return t
::method hold private                      /* step 1 */
  use strict arg files
  s = .stream~new(self~inflight); s~open("write replace")
  do x over files; s~lineOut("FILE" x[1]~library~name x[1]~name); do r over x[2]; s~lineOut("ROW" as400RecordLine(r)); end; end
  s~lineOut("HELD"); s~close
::method finish
  use strict arg token
  if token == .nil then return
  job = token["JOB"]; def = job~commitment; cycle = ""; if def \== .nil then cycle = def~cycle
  lists = .array~new                       /* of .Array(journal, its entries) */
  do x over token["FILES"]
    f = x[1]; j = self~journalOf(f); list = .array~new; gone = token["GONE"][f]; if gone == .nil then gone = .array~new
    do c over self~differences(x[2], f~rows, gone); list~append(.As400JournalEntry~new("R", c[1], job~string, job~userName, token["PROGRAM"], f~qualified, c[2], cycle, c[3])); end
    if list~items = 0 then iterate
    k = 0; do i = 1 to lists~items; if lists[i][1] == j then k = i; end; if k = 0 then do; lists~append(.array~of(j, .array~new)); k = lists~items; end
    lists[k][2]~appendAll(list)
  end
  if def \== .nil then do l over lists
    if def~journals~hasItem(l[1]) then iterate
    def~journals~append(l[1]); l[2]~insert(.As400JournalEntry~new("C", "SC", job~string, job~userName, token["PROGRAM"], , , cycle), .nil)
  end
  self~deposit(lists); if def == .nil then return
  do l over lists; do e over l[2]
    if e~code \== "R" then iterate
    def~pending~append(.array~of(l[1], e)); f = self~object(e~object, "*FILE"); job~system~locks~commits(job, f, e~type, e~record, e~place)
  end; end
::method abandon                           /* the change was refused half way: everything as it was */
  use strict arg token
  if token \== .nil then self~settle
::method deposit                           /* steps 3 and 4 */
  use strict arg lists
  n = 0; do l over lists; self~numbered(l[1], l[2]); n += l[2]~items; end
  if n > 0 then do
    s = .stream~new(self~inflight); if SysIsFile(self~inflight) then s~open("write append"); else do; s~open("write replace"); s~lineOut("HELD"); end
    do l over lists; do e over l[2]; s~lineOut("ENTRY" l[1]~qualified e~line); end; end; s~lineOut("DONE"); s~close
    do l over lists; self~receiverOf(l[1])~put(l[2]); end
  end
  call SysFileDelete self~inflight
/* From one state of a file to the other, as entries: .Array of .Array(type, place, record).  Each place is that in the file as it is by then,
 * so the way back is the same, backwards.  gone: records of which it is known that they were deleted, and not changed */
::method differences private
  use strict arg was, now, gone
  a = .array~new; do r over was; a~append(as400RecordLine(r)); end
  b = .array~new; do r over now; b~append(as400RecordLine(r)); end
  g = .bag~new; do r over gone; g~put(as400RecordLine(r)); end
  left = .bag~new; do t over a; left~put(t); end; right = .bag~new; do t over b; right~put(t); end      /* what is still to come on each side */
  out = .array~new; i = 1; k = 1; at = 1
  do while i <= a~items | k <= b~items
    select
      when i > a~items then how = "ADD"
      when k > b~items then how = "DELETE"
      when a[i] == b[k] then how = "SAME"
      when right~hasIndex(a[i]) & \left~hasIndex(b[k]) then how = "ADD"
      when g~hasIndex(a[i]) | left~hasIndex(b[k]) then how = "DELETE"
      otherwise how = "UPDATE"
    end
    select case how
      when "SAME" then at += 1
      when "ADD" then do; out~append(.array~of("PT", at, now[k])); at += 1; end
      when "DELETE" then out~append(.array~of("DL", at, was[i]))
      otherwise do; out~append(.array~of("UB", at, was[i])); out~append(.array~of("UP", at, now[k])); at += 1; end
    end
    if how \== "ADD" then do; left~remove(a[i]); g~remove(a[i]); i += 1; end
    if how \== "DELETE" then do; right~remove(b[k]); k += 1; end
  end
  return out
/* ---- the end of a cycle ---- */
::method commit                            /* -> how many records */
  use strict arg job, id = ""
  def = self~definitionOf(job); n = self~records(def)
  m = job~settleMq(.true)                                                     /* first the messages: when they cannot go, nothing is final */
  if m \== "" then do; self~rollback(job); call as400Escape "ALC0043", "MQ did not commit:" m".  All changes were rolled back."; end
  self~close(job, def, "CM", id); return n
::method rollback
  use strict arg job
  def = self~definitionOf(job); n = self~records(def)
  self~takeBack(def~pending, def~journals, def~cycle, job~string, job~userName)
  ignore = job~settleMq(.false); job~system~locks~committed(job); def~next; return n
::method close private
  use strict arg job, def, type, id
  lists = .array~new; do j over def~journals; lists~append(.array~of(j, .array~of(.As400JournalEntry~new("C", type, job~string, job~userName, id, , , def~cycle)))); end
  self~deposit(lists); job~system~locks~committed(job); def~next
/* ---- savepoints of SQL: SAVEPOINT, ROLLBACK TO SAVEPOINT, RELEASE SAVEPOINT ---- */
::method savepoint
  use strict arg job, name, unique
  def = self~definitionOf(job); do i = def~savepoints~items to 1 by -1
    p = def~savepoints[i]; if p[1] \== name then iterate
    if unique | p[2] then call as400Escape "SQL0881", "Savepoint" name "already exists, and it cannot be set again: it or this statement says UNIQUE."
    def~savepoints~delete(i)
  end
  def~savepoints~append(.array~of(name, unique, def~pending~items)); self~note(job, def, "SB", name)
::method toSavepoint                       /* -> how many changes went.  name "": the newest one.  It stays, those after it go */
  use strict arg job, name
  def = self~definitionOf(job); i = self~savepointAt(def, name); from = def~savepoints[i][3] + 1; list = .array~new; n = 0
  do k = from to def~pending~items; list~append(def~pending[k]); n += def~pending[k][2]~type \== "UB"; end
  self~takeBack(list, def~journals, def~cycle, job~string, job~userName, "SU", def~savepoints[i][1])
  do while def~pending~items >= from; def~pending~delete(def~pending~items); end; do while def~savepoints~items > i; def~savepoints~delete(def~savepoints~items); end
  return n
::method release
  use strict arg job, name
  def = self~definitionOf(job); i = self~savepointAt(def, name); self~note(job, def, "SQ", name); do while def~savepoints~items >= i; def~savepoints~delete(def~savepoints~items); end
::method savepointAt private
  use strict arg def, name
  if name == "" & def~savepoints~items = 0 then call as400Escape "SQL0882", "No savepoint is set."
  do i = def~savepoints~items to 1 by -1; if name == "" | def~savepoints[i][1] == name then return i; end
  call as400Escape "SQL0880", "Savepoint" name "does not exist."
::method note private
  use strict arg job, def, type, name
  lists = .array~new; do j over def~journals; lists~append(.array~of(j, .array~of(.As400JournalEntry~new("C", type, job~string, job~userName, name, , , def~cycle)))); end; self~deposit(lists)
::method definitionOf
  use strict arg job
  if job~commitment == .nil then call as400Escape "CPF8350", "There is no commitment definition: STRCMTCTL begins one."
  return job~commitment
::method records                           /* that were changed: UB and UP are one */
  use strict arg def
  n = 0; do p over def~pending; n += p[2]~type \== "UB"; end; return n
::method finishJob                         /* the end of a job, or ENDCMTCTL: what is not final is taken back */
  use strict arg job
  if job~commitment == .nil then return 0
  n = self~rollback(job); job~commitment = .nil; return n
/* pending: .Array of .Array(journal, entry).  Backwards; the entries of the way back, and RB, become one deposit with the change */
::method takeBack private
  use strict arg pending, journals, cycle, job, user, last = "RB", name = ""
  files = .array~new; now = .directory~new; objects = .directory~new; back = .identityTable~new; do j over journals; back[j] = .array~new; end
  do i = pending~items to 1 by -1
    j = pending[i][1]; e = pending[i][2]; q = e~object
    if now[q] == .nil then do
      f = self~object(q, "*FILE"); if f == .nil then call as400Escape "ALC0044", "The file" q "of the changes that are to be rolled back is not there."
      objects[q] = f; now[q] = f~rows; files~append(.array~of(f, f~rows))
    end
    r = now[q]
    select case e~type
      when "PT" then do; at = self~placeOf(r, e); r~delete(at); how = "DR"; end
      when "DL" then do; at = min(e~place, r~items + 1); if at = 1 then r~insert(e~record, .nil); else r~insert(e~record, at - 1); how = "UR"; end
      when "UP" then do; at = self~placeOf(r, e); how = "BR"; end
      otherwise do; r[at] = e~record; how = "UR"; end                          /* UB: at is that of its UP, which came before it on the way back */
    end
    back[j]~append(.As400JournalEntry~new("R", how, job, user, "*ROLLBACK", q, at, cycle, e~record, , e~sequence))
  end
  if files~items > 0 then do
    self~hold(files); signal on syntax name failed; libraries = .identityTable~new
    do x over files; q = x[1]~qualified; l = x[1]~library; if libraries[l] == .nil then libraries[l] = .array~new; libraries[l]~appendAll(x[1]~difference(x[2], now[q], .false)); end
    do l over libraries~allIndexes; l~database~commit(libraries[l]); end; do x over files; x[1]~touched; end
    signal off syntax
  end
  lists = .array~new; do j over journals; back[j]~append(.As400JournalEntry~new("C", last, job, user, name, , , cycle)); lists~append(.array~of(j, back[j])); end
  self~deposit(lists); return
failed:
  c = condition("O"); self~settle; raise syntax 93.900 array(as400Caught(c))
::method placeOf private                   /* where the record stands now: other jobs can have changed others before it */
  use strict arg rows, e
  t = as400RecordLine(e~record); best = 0
  do i over rows~allIndexes; if as400RecordLine(rows[i]) == t then if best = 0 then best = i; else if abs(i - e~place) < abs(best - e~place) then best = i; end
  if best = 0 then call as400Escape "ALC0044", "A record of" e~object "that is to be rolled back is not there as it was written."
  return best
/* ---- changes of the journal applied to a file again, or removed from it: APYJRNCHG, RMVJRNCHG ---- */
/* An entry that is no change: MS saved, MR restored, AY applied, RC removed */
::method mark
  use strict arg file, type, job = .nil, what = ""
  if file~journal == "" then return; j = self~object(file~journal, "*JRN"); if j == .nil then return; who = ""; user = ""; if job \== .nil then do; who = job~string; user = job~userName; end
  self~deposit(.array~of(.array~of(j, .array~of(.As400JournalEntry~new("F", type, who, user, what, file~qualified)))))
/* The range for one file -> .Array(from, to), the smaller number first.  given: .Directory FROM and TO as they were typed, TIME or .nil, WHOLE: commit boundaries count */
::method rangeFor private
  use strict arg all, q, forward, given
  if all~items = 0 then call as400Escape "ALC0048", "The journal has no entries."
  first = all[1]~sequence; last = all~lastItem~sequence; saved = 0; restored = 0
  do e over all; if e~code \== "F" | e~object \== q then iterate; if e~type == "MS" then saved = e~sequence; if e~type == "MR" then restored = e~sequence; end
  from = given["FROM"]; to = given["TO"]
  if from == "*LASTSAVE" | to == "*LASTSAVE" then if saved = 0 then call as400Escape "ALC0048", q "was not saved while it was journaled: give the number of an entry."
  if forward then do
    select case from; when "*LASTSAVE" then from = saved + 1; when "*FIRST" then from = first; otherwise nop; end
    select case to; when "*LASTRST" then do; to = last; if restored >= from then to = restored - 1; end; when "*LAST" then to = last; otherwise nop; end
    if given["TIME"] \== .nil then do; to = from - 1; do e over all; if e~at <<= given["TIME"] then to = max(to, e~sequence); end; end
  end
  else do                                  /* from the newest to the oldest */
    select case from; when "*LAST" then high = last; otherwise high = from; end
    select case to; when "*FIRST" then low = first; when "*LASTSAVE" then low = saved + 1; otherwise low = to; end; from = low; to = high
  end
  do n over .array~of(from, to); if \n~datatype("W") then call as400Escape "ALC0048", "'"n"' is no number of an entry and no special value of this command."; end
  do n over .array~of(given["FROM"], given["TO"]); if n~datatype("W") then if n < first | n > last then call as400Escape "ALC0048", "Entry" n "is not there: the receivers have" first "to" last"."; end
  if from > to + 1 then call as400Escape "ALC0048", "From" given["FROM"] "to" given["TO"] "is the wrong way round:" word("RMVJRNCHG APYJRNCHG", 1 + forward) "goes from the" word("newest oldest", 1 + forward) "entry to the" word("oldest newest", 1 + forward)"."
  if \given["WHOLE"] then return .array~of(from + 0, to + 0)
  begins = .directory~new; ends = .directory~new; here = .set~new
  do e over all; if e~cycle == "" then iterate; if e~code == "C" then do; if e~type == "SC" then do; if begins[e~cycle] == .nil then begins[e~cycle] = e~sequence; end; else if wordPos(e~type, "SB SU SQ") = 0 then ends[e~cycle] = e~sequence; end; else if e~object == q then here~put(e~cycle); end
  do until \moved                          /* to cut one cycle off can cut another one in two */
    moved = .false
    do c over here~allItems
      b = begins[c]; if b == .nil then b = 0; z = ends[c]; if z == .nil then z = last + 1; if z < from | b > to then iterate; if b >= from & z <= to then iterate
      if forward then do; if b < from then call as400Escape "ALC0048", "Entry" from "is inside of a commit cycle, which is" b "to" z".  Begin at its start, or CMTBDY(*NO)."; to = b - 1; end
      else do; if z > to then call as400Escape "ALC0048", "Entry" to "is inside of a commit cycle, which is" b "to" z".  Begin at its end, or CMTBDY(*NO)."; from = z + 1; end
      moved = .true; leave
    end
  end
  return .array~of(from + 0, to + 0)
/* files of one journal -> .Array of .Array(file, number of changes, from, to).  All of them or none; every record must be as the journal says, else nothing is changed */
::method play
  use strict arg job, journal, files, forward, given
  if given["RECEIVERS"] == .nil then all = self~entriesOf(journal); else all = self~entriesOf(journal, given["RECEIVERS"]); work = .array~new; out = .array~new
  do f over files
    q = f~qualified; if f~journal \== journal~qualified then call as400Escape "ALC0048", q "is not journaled to" journal~qualified"."; job~system~locks~need(job, f, "*EXCL")
    range = self~rangeFor(all, q, forward, given); list = .array~new; do e over all; if e~object == q & e~sequence >= range[1] & e~sequence <= range[2] then list~append(e); end
    n = range[1]; do e over all; if e~sequence < range[1] | e~sequence > range[2] then iterate; if e~sequence \= n then leave; n += 1; end; if n <= range[2] then call as400Escape "ALC0048", "Entry" n "of the range is in no receiver that is here; nothing was changed."
    rows = f~rows; was = f~rows; n = 0; i = 1; step = 1; if \forward then do; i = list~items; step = -1; end
    do while i >= 1 & i <= list~items
      e = list[i]; if e~code == "F" then do; self~passes(e, forward); i += step; iterate; end; if e~code \== "R" then do; i += step; iterate; end
      pair = .nil; k = i + step; if k >= 1 & k <= list~items then pair = list[k]; n += 1
      if forward then select case e~type
        when "PT" then self~putIn(rows, e)
        when "DL", "DR" then self~takeOut(rows, e)
        when "UB", "BR" then do; self~expects(rows, e); if pair == .nil then self~unpaired(e); if pair~type \== word("UP UR", 1 + (e~type == "BR")) | pair~place \= e~place then self~unpaired(e); rows[e~place] = pair~record; i += step; end
        when "UR" then self~putIn(rows, e)      /* without a BR before it: a deleted record came back */
        otherwise self~unpaired(e)
      end
      else select case e~type
        when "PT" then self~takeOut(rows, e)
        when "DL", "DR" then self~putIn(rows, e)
        when "UP", "UR" then do
          two = .false; if pair \== .nil then two = pair~type == word("UB BR", 1 + (e~type == "UR")) & pair~place = e~place
          if two then do; self~expects(rows, e); rows[e~place] = pair~record; i += step; end; else do; if e~type == "UP" then self~unpaired(e); self~takeOut(rows, e); end
        end
        otherwise self~unpaired(e)
      end
      i += step
    end
    work~append(.array~of(f, was, rows)); out~append(.array~of(f, n, range[1], range[2]))
  end
  held = .array~new; do w over work; held~append(.array~of(w[1], w[2])); end; self~hold(held); signal on syntax name failed; libraries = .identityTable~new
  do w over work; l = w[1]~library; if libraries[l] == .nil then libraries[l] = .array~new; libraries[l]~appendAll(w[1]~difference(w[2], w[3], .false)); end
  do l over libraries~allIndexes; if libraries[l]~items > 0 then l~database~commit(libraries[l]); end; do w over work; w[1]~touched; end; signal off syntax
  marks = .array~new; do x over out; marks~append(.As400JournalEntry~new("F", word("RC AY", 1 + forward), job~string, job~userName, "ENTRIES" x[3] "TO" x[4], x[1]~qualified)); end
  self~deposit(.array~of(.array~of(journal, marks))); return out
failed:
  c = condition("O"); self~settle; raise syntax 93.900 array(as400Caught(c))
::method passes private                    /* entries of the file that are no change of a record: may one go over them?  After IBM's table of actions by journal code */
  use strict arg e, forward
  stop = "MR AY RC"; if forward then stop = stop "EJ"; else stop = stop "JM"
  if stop~wordPos(e~type) > 0 then call as400Escape "ALC0048", "Entry" e~sequence "of" e~object "is F" e~type":" word("the_file_was_restored changes_were_applied_to_it changes_were_removed_from_it its_journaling_ended its_journaling_began", "MR AY RC EJ JM"~wordPos(e~type))~translate(" ", "_")".  The command does not go over it; give a range that ends before, or begins after it.  Nothing was changed."
::method expects private
  use strict arg rows, e
  if e~place >= 1 & e~place <= rows~items then if as400RecordLine(rows[e~place]) == as400RecordLine(e~record) then return
  call as400Escape "ALC0048", "Entry" e~sequence "does not fit: record" e~place "of" e~object "is not as the journal has it.  The file is in another state than at that entry.  Nothing was changed."
::method putIn private
  use strict arg rows, e
  if e~place < 1 | e~place > rows~items + 1 then call as400Escape "ALC0048", "Entry" e~sequence "does not fit:" e~object "has" rows~items "records, and it puts one in place" e~place".  Nothing was changed."
  if e~place = 1 then rows~insert(e~record, .nil); else rows~insert(e~record, e~place - 1)
::method takeOut private
  use strict arg rows, e
  self~expects(rows, e); rows~delete(e~place)
::method unpaired private
  use strict arg e
  call as400Escape "ALC0048", "Entry" e~sequence "("e~type") is half of a change, and the other half is not in the range.  Nothing was changed."
/* ---- after the power went ---- */
::method settle private                    /* what was in flight */
  if \SysIsFile(self~inflight) then return
  s = .stream~new(self~inflight); lines = s~arrayIn; s~close; stage = 0
  do l over lines; if l == "HELD" then stage = 1; end; if lines~items > 0 then if lines~lastItem == "DONE" then stage = 2
  select case stage
    when 0 then nop
    when 1 then do
      files = .array~new; do l over lines; parse var l w a b; if w == "FILE" then files~append(.array~of(self~object(a"/"||b, "*FILE"), .array~new)); else if w == "ROW" then files[files~items][2]~append(as400LineRecord(a)); end
      do x over files; if x[1] == .nil then iterate; now = x[1]~rows; if self~differences(now, x[2], .array~new)~items > 0 then x[1]~library~database~commit(x[1]~difference(now, x[2], .false)); end
    end
    otherwise do
      lists = .directory~new; do l over lines; parse var l w q t; if w \== "ENTRY" then iterate; if lists[q] == .nil then lists[q] = .array~new; lists[q]~append(.As400JournalEntry~read(t)); end
      do q over lists~allIndexes; j = self~object(q, "*JRN"); if j == .nil then iterate; r = self~receiverOf(j); n = j~last; if r~entries~items > 0 then n = r~entries~lastItem~sequence
        a = .array~new; do e over lists[q]; if e~sequence > n then a~append(e); end; if a~items > 0 then r~put(a); end
    end
  end
  call SysFileDelete self~inflight
::method recover                           /* -> .Array of lines for the history */
  expose system
  self~settle; cycles = .directory~new; out = .array~new
  do l over system~libraries; do j over l~objects("*JRN")
    do e over self~entriesOf(j)
      if e~cycle == "" then iterate
      if e~code == "C" then do
        if wordPos(e~type, "SB SU SQ") > 0 then iterate        /* of savepoints: the cycle goes on */
        if e~type \== "SC" then do; cycles~remove(e~cycle); iterate; end
        if cycles[e~cycle] == .nil then cycles[e~cycle] = .array~of(.array~new, .array~new, e~job, e~user); cycles[e~cycle][2]~append(j)
      end
      else if cycles[e~cycle] \== .nil then do
        list = cycles[e~cycle][1]; if wordPos(e~type, "BR UR DR") = 0 then do; list~append(.array~of(j, e)); iterate; end
        do i = list~items to 1 by -1; if list[i][1] == j & list[i][2]~sequence = e~undoes then do; list~delete(i); leave; end; end      /* ROLLBACK TO SAVEPOINT took it back already */
      end
    end
  end; end
  do c over cycles~allIndexes~sort; out~append(self~openCycle(c, cycles[c])); end
  return out
::method openCycle private
  use strict arg c, x
  signal on syntax name wrong
  self~takeBack(x[1], x[2], c, x[3], x[4]); return "The open changes of job" x[3] "were rolled back:" x[1]~items "entries."
wrong:
  return "The open changes of job" x[3] "could NOT be rolled back:" as400Caught(condition("O"))~string

/* ---- the commands ---- */
::class As400JournalCommands public mixinclass Object
::method do_crtjrnrcv
  use strict arg job, p
  if self~target(job, p["JRNRCV"]) == job~temporary then call as400Escape "ALC0045", "Nothing is journaled in QTEMP here."
  self~place(job, p["JRNRCV"], .As400JournalReceiver~new(p["JRNRCV"]~name), p["TEXT"]); self~system~checkpoint
::method do_crtjrn
  use strict arg job, p
  r = self~find(job, p["JRNRCV"], "*JRNRCV", "*OBJOPR *OBJMGT"); if r~journal \== "" then call as400Escape "ALC0045", r~qualified "belongs to the journal" r~journal"."
  if self~target(job, p["JRN"]) == job~temporary then call as400Escape "ALC0045", "Nothing is journaled in QTEMP here."
  j = self~place(job, p["JRN"], .As400Journal~new(p["JRN"]~name, "", r~qualified), p["TEXT"]); r~journal = j~qualified
  self~note(j, "J", "PR", job, r~qualified); self~system~checkpoint
::method note private                      /* an entry that is no change of a record */
  use strict arg journal, code, type, job, object
  self~system~journals~deposit(.array~of(.array~of(journal, .array~of(.As400JournalEntry~new(code, type, job~string, job~userName, "", object)))))
::method do_chgjrn                         /* a new receiver; *GEN: the name of the old one with the next number */
  use strict arg job, p
  j = self~find(job, p["JRN"], "*JRN", "*OBJOPR *OBJMGT"); old = self~system~journals~receiverOf(j)
  if p["JRNRCV"] == "*GEN" then do
    n = old~name; k = n~length; do while k > 0 & n~substr(k, 1)~datatype("W"); k -= 1; if k = 0 then leave; end
    d = n~substr(k + 1); if d == "" then d = "0000"; b = n~left(k)~left(min(k, 10 - d~length)); n = b || (d + 1)~right(d~length, "0")
    if old~library~find(n, "*JRNRCV") \== .nil then call as400Escape "CPF5813", "There is already" n "*JRNRCV in library" old~library~name"."
    r = .As400JournalReceiver~new(n, old~text); r~owner = old~owner; r~public = old~public; r~list = old~list; do u over old~authorities~allIndexes; r~authorities[u] = old~authorities[u]; end; old~library~add(r)
  end
  else do; r = self~find(job, self~qualifiedOf(p["JRNRCV"]), "*JRNRCV", "*OBJOPR *OBJMGT"); if r~journal \== "" then call as400Escape "ALC0045", r~qualified "belongs to the journal" r~journal "already."; end
  self~note(j, "J", "NR", job, r~qualified); j~last = old~entries~lastItem~sequence; j~receivers = j~receivers r~qualified; r~journal = j~qualified
  self~note(j, "J", "PR", job, old~qualified); self~system~checkpoint; job~complete("Receiver" r~qualified "is attached to" j~qualified".")
::method do_strjrnpf
  use strict arg job, p
  f = self~table(job, p["FILE"], "*OBJOPR *OBJMGT"); if f~isA(.As400LogicalFile) then call as400Escape "CPF3210", f~qualified "is a logical file; journaled is" f~baseNames~toString("L", " ")"."
  j = self~find(job, p["JRN"], "*JRN", "*OBJOPR *OBJMGT")
  if f~library == job~temporary then call as400Escape "ALC0045", "Nothing is journaled in QTEMP here."
  if f~journal \== "" then call as400Escape "ALC0045", f~qualified "is journaled already, to" f~journal"."
  self~system~locks~need(job, f, "*EXCL"); f~journal = j~qualified; self~note(j, "F", "JM", job, f~qualified); self~system~checkpoint; job~complete(f~qualified "is journaled to" j~qualified".")
::method do_endjrnpf
  use strict arg job, p
  f = self~table(job, p["FILE"], "*OBJOPR *OBJMGT"); if f~journal == "" then call as400Escape "ALC0045", f~qualified "is not journaled."
  self~system~locks~need(job, f, "*EXCL"); parse value f~journal with l "/" n; l = self~system~library(l); j = .nil; if l \== .nil then j = l~find(n, "*JRN")
  if j \== .nil then self~note(j, "F", "EJ", job, f~qualified); f~journal = ""; self~system~checkpoint; job~complete(f~qualified "is not journaled any more.")
::method do_dltjrn
  use strict arg job, p
  j = self~find(job, p["JRN"], "*JRN", "*OBJEXIST"); q = j~qualified
  do l over self~system~libraries; do f over l~objects("*FILE"); if f~isA(.As400PhysicalFile) then if f~journal == q then call as400Escape "ALC0045", f~qualified "is journaled to" q", and more perhaps: ENDJRNPF."; end; end
  do l over self~system~libraries; do r over l~objects("*JRNRCV"); if r~journal == q then r~journal = ""; end; end
  self~delete(job, p["JRN"], "*JRN"); self~system~checkpoint
::method do_dltjrnrcv
  use strict arg job, p
  r = self~find(job, p["JRNRCV"], "*JRNRCV", "*OBJEXIST"); q = r~qualified
  if r~journal \== "" then do
    parse value r~journal with l "/" n; l = self~system~library(l); j = .nil; if l \== .nil then j = l~find(n, "*JRN")
    if j \== .nil then do
      if j~receivers~word(j~receivers~words) == q then call as400Escape "ALC0045", q "is attached to" j~qualified": CHGJRN gives it another."
      do x over self~system~jobs; if x~commitment \== .nil then do y over x~commitment~pending; if r~entries~hasItem(y[2]) then call as400Escape "ALC0045", q "has changes of job" x "that are not final yet."; end; end
      j~receivers = j~receivers~delWord(j~receivers~wordPos(q), 1)~strip
    end
  end
  self~delete(job, p["JRNRCV"], "*JRNRCV"); self~system~checkpoint
::method do_dspjrn
  use strict arg job, p
  j = self~find(job, p["JRN"], "*JRN"); q = ""; if p["FILE"] \== .nil then q = self~find(job, p["FILE"], "*FILE")~qualified; types = p["ENTTYP"]~upper
  a = .array~new; do e over self~system~journals~entriesOf(j)
    if q \== "" & e~object \== q | types \== "*ALL" & types~wordPos(e~type) = 0 | p["FROMENT"] \== "" & e~sequence < p["FROMENT"] | p["TOENT"] \== "" & e~sequence > p["TOENT"] then iterate
    a~append(e)
  end
  if p["FROMENT"] \== "" & p["FROMENT"] == p["TOENT"] & a~items = 1 then do                /* one of them, with its record */
    e = a[1]; job~show("Entry  . . . :" e~sequence "  " e~code e~type "  " self~meaning(e~type)); job~show("When . . . . :" e~at); job~show("Job  . . . . :" e~job "  user" e~user "  program" e~program); job~show("Object . . . :" e~object "  record" e~place)
    if e~cycle \== "" then job~show("Commit cycle :" e~cycle); if e~undoes \== 0 then job~show("Takes back . :" e~undoes); if e~record \== .nil then do; job~show("Record . . . :"); do v over e~record; job~show("  '"v"'"); end; end
    return
  end
  w = .As400WorkList~new("Display Journal" j~qualified, " Number Code Type Object                Job                  Time", "(no entries)")
  w~option(5, "Display entire entry", "DSPJRN JRN("j~qualified") FROMENT(&SEQ) TOENT(&SEQ)")
  do e over a; w~row(e~sequence~right(7) e~code~center(4) e~type~center(4) e~object~left(21) e~job~left(20) e~at~word(2)~left(8), "SEQ", e~sequence); end
  job~work(w)
::method meaning private
  use strict arg t
  m = "PT added UB before_a_change UP after_a_change DL deleted BR before_the_rollback_of_a_change UR as_the_rollback_left_it DR deleted_by_the_rollback SC cycle_started CM committed RB rolled_back JM journaling_started EJ journaling_ended PR previous_receiver NR next_receiver MS saved MR restored AY changes_applied RC changes_removed SB savepoint_set SU rolled_back_to_a_savepoint SQ savepoint_released"
  return m~word(m~wordPos(t) + 1)~translate(" ", "_")
::method do_apyjrnchg
  use strict arg job, p
  self~played(job, p, .true)
::method do_rmvjrnchg
  use strict arg job, p
  self~played(job, p, .false)
::method played private
  use strict arg job, p, forward
  j = self~find(job, p["JRN"], "*JRN", "*OBJOPR *READ"); g = .directory~new; do w over .array~of("FROM", "TO"); v = p[w"ENTLRG"]; if v == .nil then v = ""; if v = "" then v = p[w"ENT"]; if v == .nil then v = ""; g[w] = v~strip~upper; end
  if g["TO"] == "" then call as400Escape "CPD0071", "TOENT is needed: the number of the oldest entry to remove, *FIRST or *LASTSAVE."
  g["WHOLE"] = p["CMTBDY"] == "*YES"; time = .array~new; if forward then time = self~textsIn(p["TOTIME"])
  if time~items > 0 then do
    parse value time~makeString("L", " ")~translate("  ", "()")~space with d t x; t = t~changeStr(":", ""); if t == "" then t = "235959"; if t~length = 4 then t = t"00"; if x \== "" | t~length \= 6 | t~verify("0123456789") > 0 then call as400Escape "CPD0084", "TOTIME is (DATE TIME), the time as HHMMSS."
    d = as400DateGiven(d, self~system~value("QDATFMT")); g["TIME"] = d~left(4)"-"d~substr(5, 2)"-"d~right(2) t~left(2)":"t~substr(3, 2)":"t~right(2)".999999"
  end
  r = self~textsIn(p["RCVRNG"]); x = r~makeString("L", " ")~translate("  ", "()")~space~upper; all = j~receivers~makeArray(" ")
  select                                   /* the receivers that count */
    when x == "" then nop
    when x == "*LASTSAVE" & forward then if g["FROM"] \== "*LASTSAVE" then call as400Escape "ALC0048", "RCVRNG(*LASTSAVE) goes with FROMENT(*LASTSAVE) only."
    when x == "*CURRENT" then g["RECEIVERS"] = .array~of(all~lastItem)
    when x~words = 2 then do
      n = .array~new; do i = 1 to 2; w = x~word(i); if w == "*CURRENT" & i = 2 then w = all~lastItem; k = 0; do m = 1 to all~items; if all[m] == w | w~pos("/") = 0 & all[m]~substr(all[m]~pos("/") + 1) == w then k = m; end; if k = 0 then call as400Escape "ALC0048", "The receiver" w "does not belong to" j~qualified"."; n~append(k); end
      if \forward & n[1] > n[2] then n = .array~of(n[2], n[1]); if n[1] > n[2] then call as400Escape "ALC0048", "RCVRNG goes from the older receiver to the newer one."; g["RECEIVERS"] = all~section(n[1], n[2] - n[1] + 1)
    end
    otherwise call as400Escape "ALC0048", "RCVRNG:" word("*CURRENT *LASTSAVE,_*CURRENT", 1 + forward)~translate(" ", "_") "or two receivers."
  end
  files = .array~new; need = "*OBJOPR *OBJMGT *READ *ADD *UPD *DLT"
  do t over self~textsIn(p["FILE"])
    t = t~translate("  ", "()")~strip~word(1)~upper
    select
      when t == "*ALLJRNOBJ" then do l over self~system~libraries; do f over l~objects("*FILE"); if f~isA(.As400PhysicalFile) then if \f~isA(.As400LogicalFile) then if f~journal == j~qualified then do; f~require(job, need); files~append(f); end; end; end
      when t~right(5) == "/*ALL" then do; l = job~libraryNamed(t~left(t~length - 5)); do f over l~objects("*FILE"); if f~isA(.As400PhysicalFile) then if \f~isA(.As400LogicalFile) then if f~journal == j~qualified then do; f~require(job, need); files~append(f); end; end; end
      when t~left(1) == "*" then iterate      /* the member: a file has one here */
      otherwise do; f = self~table(job, self~qualifiedOf(t), need); if f~isA(.As400LogicalFile) then call as400Escape "CPF3210", f~qualified "is a logical file; journaled is" f~baseNames~toString("L", " ")"."; if \files~hasItem(f) then files~append(f); end
    end
  end
  if files~items = 0 then call as400Escape "ALC0048", "No file of" p["FILE"]~makeString("L", " ") "is journaled to" j~qualified"."
  do x over self~system~journals~play(job, j, files, forward, g); job~complete(x[2] "changes were" word("removed_from applied_to", 1 + forward)~translate(" ", "_") x[1]~qualified", entries" x[3] "to" x[4]"."); end
::method do_strcmtctl
  use strict arg job, p
  if p["LCKLVL"] \== "*CHG" then call as400Escape "ALC0046", "LCKLVL("p["LCKLVL"]") is not modelled: records that are only read are not locked.  *CHG locks what is changed."
  if job~commitment \== .nil then call as400Escape "CPF8351", "Commitment control is active in this job already."
  job~commitment = .As400CommitmentDefinition~new(job, p["LCKLVL"]); job~complete("Commitment control is started; it is for journaled files.")
::method do_commit
  use strict arg job, p
  n = self~system~journals~commit(job, p["CMTID"]); job~complete(n "changes are committed.")
::method do_rollback
  use strict arg job, p
  n = self~system~journals~rollback(job); job~complete(n "changes are rolled back.")
::method do_endcmtctl
  use strict arg job, p
  ignore = self~system~journals~definitionOf(job); n = self~system~journals~finishJob(job); t = "Commitment control is ended."; if n > 0 then t = n "changes that were not committed are rolled back." t; job~complete(t)
::method do_wrkcmtdfn
  use strict arg job, p
  w = .As400WorkList~new("Work with Commitment Definitions", "Job                          Level  Changes  Files", "(no commitment definitions)"); w~option(5, "Display the job", "DSPJOB JOB(&JOB)")
  do j over self~system~jobs; d = j~commitment; if d == .nil then iterate; if j~user \== job~user & \job~has("*JOBCTL") then iterate
    f = ""; do x over d~pending; if f~wordPos(x[2]~object) = 0 then f = f x[2]~object; end; w~row(j~string~left(28) d~level~left(6) self~system~journals~records(d)~right(7) " "f~strip~left(30), "JOB", j~string); end
  job~work(w)
