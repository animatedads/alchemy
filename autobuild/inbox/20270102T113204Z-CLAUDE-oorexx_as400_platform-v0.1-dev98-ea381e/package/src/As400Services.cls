/* As400Services.cls - the operating system as SQL: the services of QSYS2, QCMDEXC, and a session that gives rows and not a picture of them.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The names of the services and of their columns are those of IBM's "IBM i Services"; each has the columns that this system can fill.
 * A service shows its caller what the command of the same matter shows him, and nothing more. */
::requires "As400Core.cls"
::requires "As400Schedule.cls"
::requires "As400Database.cls"
::requires "As400Columns.cls"

::class As400Services public inherit As400Module
/* name | F: table function | columns NAME:type, where type is a length, I (integer) or T (a time, 26 characters) */
::method catalog class
  return .resources~services
::method init
  expose system store
  use strict arg system
  store = .nil
::method concerns class                    /* does the statement speak of a service?  Quoted text does not count */
  use strict arg sql
  t = sql~upper; if t~pos("QSYS2") + t~pos("SYSIBMADM") = 0 then return .false
  do forever; p = t~pos("'"); if p = 0 then leave; q = t~pos("'", p + 1); if q = 0 then leave; t = t~left(p - 1) t~substr(q + 1); end
  return t~pos("QSYS2.") + t~pos("QSYS2/") + t~pos("SYSIBMADM.") + t~pos("SYSIBMADM/") > 0
::method columnsOf private                 /* .Array of .Array(name, type), or .nil */
  use strict arg name
  do l over self~class~catalog; parse var l n "|" f "|" c; if n~strip == name then do; out = .array~new; do x over c~makeArray(" "); if x \== "" then out~append(x~makeArray(":")); end; return .array~of(f~strip == "F", out); end; end
  return .nil
/* SELECT ... FROM QSYS2.NAME or FROM TABLE(QSYS2.NAME(...)) -> As400SqlAnswer */
::method answer
  expose system store
  use strict arg job, sql
  text = sql~strip~strip("T", ";")~caselessChangeStr("SYSIBMADM.ENV_SYS_INFO", "QSYS2.ENV_SYS_INFO")~caselessChangeStr("SYSIBMADM/ENV_SYS_INFO", "QSYS2.ENV_SYS_INFO"); if wordPos(text~word(1)~upper, "SELECT WITH") = 0 then call as400Escape "SQL7008", "The services of QSYS2 can be read and not changed."
  out = ""; rest = text; tables = .array~new; n = 0
  do forever
    p = self~next(rest); if p = 0 then do; out = out || rest; leave; end
    head = rest~left(p - 1); tail = rest~substr(p + 6); e = tail~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_"); if e = 0 then e = tail~length + 1
    name = tail~left(e - 1)~upper; tail = tail~substr(e); d = self~columnsOf(name); if d == .nil then call as400Escape "SQL0204", name "in QSYS2 type *FILE is not modelled. There are:" self~names"."
    given = .directory~new; h = head~strip("T")
    if tail~strip("L")~left(1) == "(" then do
      tail = tail~strip("L"); c = self~closing(tail); given = self~arguments(name, tail~substr(2, c - 2)); tail = tail~substr(c + 1)
      if h~right(1) == "(" then h = h~left(h~length - 1)~strip("T"); if h~right(5)~upper == "TABLE" & tail~strip("L")~left(1) == ")" then do; h = h~left(h~length - 5); tail = tail~strip("L")~substr(2); end; else call as400Escape "SQL0104", "A table function stands in TABLE( )."
      head = h
    end
    else if d[1] then call as400Escape "SQL0204", name "is a table function: TABLE(QSYS2."name"())."
    n += 1; tables~append(.array~of(name || "_" || n, name, d[2], given)); out = out || head || name || "_" || n
    if tail~strip("L")~left(1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz") = 1 | wordPos(tail~word(1)~upper, "WHERE ORDER GROUP HAVING FETCH JOIN INNER LEFT RIGHT FULL CROSS ON UNION LIMIT") > 0 then out = out name      /* its own name goes on being good for its columns */
    rest = tail
  end
  if store == .nil then store = .As400LibraryDatabase~new(system~root"/QSYS2.services", "QSYS2", system~name)
  made = .array~new; taken = .array~new      /* entries of data queues that go when the statement has worked */
  signal on syntax name gone
  do t over tables
    rows = self~send("LIST_"t[2], job, t[4]); if t[2] == "RECEIVE_DATA_QUEUE" then do; if taken~items > 0 then call as400Escape "ALC0079", "RECEIVE_DATA_QUEUE stands once in a statement here."; taken~append(self~found); end; defs = ""; do c over t[3]; defs = defs || ", " || c[1] self~typeFor(c[2]); end
    made~append(t[1]); store~run("CREATE TABLE" t[1] "("defs~substr(3)")")
    do i = 1 to rows~items by 100
      values = ""; do k = i to min(i + 99, rows~items); v = ""; j = 0; do c over t[3]; j += 1; v = v || ", " || self~literal(rows[k][j], c[2]); end; values = values || ", (" || v~substr(3) || ")"; end
      store~run("INSERT INTO" t[1] "VALUES" values~substr(3))
    end
  end
  r = store~run(as400InLists(out)); self~drop(made); signal off syntax; do x over taken; if x[1] \== .nil then x[1]~take(x[2]); end
  return .As400SqlAnswer~query(self~columnsFor(text), r~rows, .false, r~columnNames)
gone:
  c = condition("O"); signal off syntax; self~drop(made); raise syntax 93.900 array(as400Caught(c))
::method drop private
  expose store
  use strict arg names
  signal on syntax name on; do n over names; store~run("DROP TABLE" n); end
on:
  return
::method names
  out = ""; do l over self~class~catalog; out = out || ", " || l~makeArray("|")[1]~strip; end; return out~substr(3)
::method next private                      /* where "QSYS2." stands outside of quotes, or 0 */
  use strict arg s
  i = 1; u = s~upper
  do forever
    p = u~pos("QSYS2.", i); k = u~pos("QSYS2/", i); if p = 0 | (k > 0 & k < p) then p = k; if p = 0 then return 0; q = u~pos("'", i); if q = 0 | q > p then return p
    q = u~pos("'", q + 1); if q = 0 then return 0; i = q + 1
  end
::method closing private                   /* of the bracket at 1 */
  use strict arg s
  depth = 0; quoted = .false
  do i = 1 to s~length; c = s~subChar(i); if c == "'" then quoted = \quoted; if quoted then iterate; if c == "(" then depth += 1; if c == ")" then do; depth -= 1; if depth = 0 then return i; end; end
  call as400Escape "SQL0104", "A bracket has no end."
::method arguments private                 /* NAME => 'value', ...  Those without a name count in the order below */
  use strict arg service, s
  out = .directory~new; if s~strip == "" then return out
  known = "DETAILED_INFO"; select case service; when "ACTIVE_JOB_INFO" then known = "RESET_STATISTICS SUBSYSTEM_LIST_FILTER JOB_NAME_FILTER CURRENT_USER_LIST_FILTER DETAILED_INFO"; when "OBJECT_STATISTICS" then known = "OBJECT_SCHEMA OBJTYPELIST OBJECT_NAME"; when "JOBLOG_INFO" then known = "JOB_NAME"; when "HISTORY_LOG_INFO" then known = "START_TIME END_TIME"; when "DATA_AREA_INFO" then known = "DATA_AREA_NAME DATA_AREA_LIBRARY"; when "DATA_QUEUE_ENTRIES" then known = "DATA_QUEUE DATA_QUEUE_LIBRARY SELECTION_TYPE KEY_DATA KEY_ORDER"
    when "RECEIVE_DATA_QUEUE" then known = "DATA_QUEUE DATA_QUEUE_LIBRARY REMOVE WAIT_TIME KEY_DATA KEY_ORDER"; when "SEND_DATA_QUEUE" then known = "MESSAGE_DATA DATA_QUEUE DATA_QUEUE_LIBRARY KEY_DATA ASYNCHRONOUS"; when "CLEAR_DATA_QUEUE" then known = "DATA_QUEUE DATA_QUEUE_LIBRARY KEY_DATA KEY_ORDER"; otherwise nop; end
  n = 0
  do forever
    s = s~strip; if s == "" then leave; n += 1; name = known~word(n)
    p = s~pos("=>"); q = s~pos("'"); if p > 0 & (q = 0 | p < q) then do; name = s~left(p - 1)~strip~upper; s = s~substr(p + 2)~strip; end
    if known~wordPos(name) = 0 | name == "" then call as400Escape "SQL0440", service "has no argument" name || "; there are" known~translate(",", " ")"."
    if service == "HISTORY_LOG_INFO" & s~left(1) \== "'" then do; parse var s x "," +0 s; out[name] = "=" || x~strip~upper~translate(" ", "_"); if s \== "" then s = s~substr(2); iterate; end
    if name == "WAIT_TIME" & s~left(1) \== "'" then do; parse var s x "," +0 s; x = x~strip; if \x~datatype("N") then call as400Escape "SQL0420", "WAIT_TIME is a number of seconds, not" x"."; out[name] = x; if s \== "" then s = s~substr(2); iterate; end
    if s~left(1) \== "'" then call as400Escape "SQL0104", "The argument" name "stands in quotes."
    e = 1; do forever; e = s~pos("'", e + 1); if e = 0 then call as400Escape "SQL0010", "A quoted text has no end."; if s~substr(e + 1, 1) \== "'" then leave; e += 1; end
    x = s~substr(2, e - 2)~changeStr("''", "'"); if x \== "" then out[name] = x; s = s~substr(e + 1)~strip; if s~left(1) == "," then s = s~substr(2); else if s \== "" then call as400Escape "SQL0104", "The arguments of" service "are not understood at" s~left(20)"."
  end
  return out
::method typeFor private
  use strict arg t
  if t == "I" then return "INTEGER"; if t == "T" then return "VARCHAR(26)"; return "VARCHAR("t")"
::method literal private
  use strict arg v, t
  if v == .nil then return "NULL"; numeric digits 31; if t == "I" then return v + 0; return "'"v~changeStr("'", "''")"'"
::method columnsFor                        /* what the statement will give; nothing is listed for it */
  use strict arg text
  known = .array~new; rest = text
  do forever; p = self~next(rest); if p = 0 then leave; rest = rest~substr(p + 6); e = rest~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_"); if e = 0 then e = rest~length + 1; d = self~columnsOf(rest~left(e - 1)~upper); if d \== .nil then do c over d[2]; known~append(.As400SqlColumn~forService(c[1], c[2])); end; end
  return as400Columns(text, known)

/* ---- what the services list.  Every method: job, arguments -> .Array of rows ---- */
::method list_active_job_info
  expose system
  use strict arg job, given
  out = .array~new; in = .identityTable~new; do s over system~subsystems; do j over s~jobs; in[j] = s~name; end; end
  do j over system~jobs
    if wordPos(j~status, "ACTIVE MSGW") = 0 then iterate
    s = in[j]; if j~kind == "INTER" & j~sitter \== .nil then s = "QINTER"
    if given~hasIndex("SUBSYSTEM_LIST_FILTER") then if \listed(given["SUBSYSTEM_LIST_FILTER"], s) then iterate; if given~hasIndex("CURRENT_USER_LIST_FILTER") then if \listed(given["CURRENT_USER_LIST_FILTER"], j~userName) then iterate
    if given~hasIndex("JOB_NAME_FILTER") then do; f = given["JOB_NAME_FILTER"]~upper~strip; g = j~name; if f == "*" then do; if j \== job then iterate; end; else if f \== "*ALL" then if \(f == g | f~right(1) == "*" & g~abbrev(f~strip("T", "*"))) then iterate; end
    g = .nil; k = .nil; if j~run \== .nil then do; g = j~run~program~name; k = "PGM"; end
    select; when j~inquiry \== .nil then t = "MSGW"; when j~held then t = "HLD"; when j~queueWait \== .nil then t = "DEQW"; when j == job then t = "RUN"; when j~kind == "INTER" then t = "DSPW"; otherwise t = "RUN"; end
    lib = .nil; if s \== .nil then lib = "QSYS"
    out~append(.array~of(out~items + 1, j~string, s, lib, j~userName, word("INT BCH", 1 + (j~kind == "BATCH")), k, g, t, j~instructions, j~priority))
  end
  return out
::method list_message_queue_info
  expose system
  use strict arg job, given
  out = .array~new
  do l over self~visible(job); do q over l~objects("*MSGQ")
    r = job~rightsTo(q); if \r~hasIndex("*READ") then iterate; n = 0
    do m over q~messages
      n += 1; t = wordPos(m~type, "*INFO *COMP *DIAG *ESCAPE *INQ"); id = m~id; if id == "" then id = .nil
      parse value m~from with . "/" u "/" .; if u == "" then u = m~from; a = m~answer; if a == "" then a = .nil
      out~append(.array~of(l~name, q~name, id, word("INFORMATIONAL COMPLETION DIAGNOSTIC ESCAPE INQUIRY INFORMATIONAL", (t + 5) // 6 + 1), self~severity(m), stamp(m~at), n, a, m~text~left(min(1024, m~text~length)), u~left(min(10, u~length)), m~from~left(min(28, m~from~length))))
    end
  end; end
  return out
::method severity private                  /* ours: a message has none of its own */
  use strict arg m
  select case m~type; when "*INQ" then return 99; when "*ESCAPE" then return 40; when "*DIAG" then return 30; otherwise return 0; end
::method list_systables
  use strict arg job, given
  out = .array~new
  do l over self~visible(job); do f over l~objects("*FILE")
    if f~isA(.As400SqlView) then do; if job~rightsTo(f)~items > 0 then out~append(.array~of(l~name, f~name, f~owner, "V", f~names~items, f~text, f~name, l~name)); iterate; end
    if \f~isA(.As400PhysicalFile) then iterate; if job~rightsTo(f)~items = 0 then iterate; t = "P"; if f~isView then t = "L"; if f~dds == .nil then t = "T"; else if f~dds~items = 0 then t = "T"
    out~append(.array~of(l~name, f~name, f~owner, t, f~definition~fields~items, f~text, f~name, l~name))
  end; end
  return out
::method list_syscolumns
  use strict arg job, given
  out = .array~new
  do l over self~visible(job); do f over l~objects("*FILE")
    if f~isA(.As400SqlView) then do; if job~rightsTo(f)~items > 0 then out~appendAll(self~columnsOfView(job, l, f)); iterate; end
    if \f~isA(.As400PhysicalFile) then iterate; if job~rightsTo(f)~items = 0 then iterate; n = 0
    do x over f~definition~fields; n += 1; c = .As400SqlColumn~forField(x, f); s = .nil; if x~type \== "A" then s = x~decimals; out~append(.array~of(l~name, f~name, x~name, n, c~typeName~changeStr("TIMESTAMP", "TIMESTMP"), c~length, s, word("N Y", 1 + f~takesNull(x~name)))); end
  end; end
  return out
::method columnsOfView private             /* a view that cannot be read any more has none */
  expose system
  use strict arg job, l, f
  out = .array~new; n = 0; signal on syntax
  do c over system~commands~answer(job, f~sql)~columns; n += 1; s = .nil; if wordPos(c~typeName, "CHAR VARCHAR DATE TIME TIMESTAMP") = 0 then s = c~decimals; out~append(.array~of(l~name, f~name, f~names[n], n, c~typeName~changeStr("TIMESTAMP", "TIMESTMP")~left(min(8, c~typeName~changeStr("TIMESTAMP", "TIMESTMP")~length)), c~length, s, "Y")); end
syntax: return out
::method list_sysviews
  use strict arg job, given
  out = .array~new; do l over self~visible(job); do f over l~objects("*FILE"); if \f~isA(.As400SqlView) then iterate; if job~rightsTo(f)~items = 0 then iterate; out~append(.array~of(l~name, f~name, f~owner, 1, f~sql~left(min(f~sql~length, 2000)), "N")); end; end; return out
::method list_sysschemas
  use strict arg job, given
  out = .array~new; do l over self~visible(job); out~append(.array~of(l~name, l~owner, l~name, l~text)); end; return out
::method list_user_info                    /* as WRKUSRPRF: himself, and the profiles that he has a right to */
  expose system
  use strict arg job, given
  out = .array~new
  do u over system~qsys~objects("*USRPRF")
    if job~rightsTo(u)~items = 0 & u~name \== job~userName then iterate
    s = .nil; if u~special \== "" then do; s = ""; do x over u~special~makeArray(" "); s = s || x~left(11); end; end; g = u~group; if g == "" then g = .nil; i = u~initialProgram; if i == "" then i = "*NONE"
    out~append(.array~of(u~name, word("*DISABLED *ENABLED", 1 + u~enabled), word("YES NO", 1 + u~signsOn), .nil, s, g, u~userClass, u~currentLibrary, i~substr(i~pos("/") + 1), u~initialMenu, word("*NO *YES", 1 + u~limited), u~text))
  end
  return out
::method list_user_info_basic
  forward message "LIST_USER_INFO"
::method list_output_queue_entries
  use strict arg job, given
  out = .array~new
  do l over self~visible(job); do q over l~objects("*OUTQ"); if \job~rightsTo(q)~hasIndex("*READ") then iterate
    do f over q~files; parse value f~job with . "/" u "/" .; s = word("READY HELD OPEN", max(1, wordPos(f~status, "RDY HLD OPN"))); out~append(.array~of(q~name, l~name, f~name, f~job, f~number, u, s, f~pages, f~copies, f~formType)); end
  end; end
  return out
::method list_output_queue_entries_basic
  forward message "LIST_OUTPUT_QUEUE_ENTRIES"
::method list_data_area_info               /* all that he may read, or the one that is named */
  use strict arg job, given
  out = .array~new; n = given~entry("DATA_AREA_NAME"); if n \== .nil then n = n~strip~upper
  if n == .nil then do lib over self~visible(job); do a over lib~objects("*DTAARA"); if job~rightsTo(a)~hasIndex("*READ") then out~append(areaRow(a, lib~name)); end; end
  else if n == "*LDA" then out~append(areaRow(job~localData, .nil)); else do; l = given~entry("DATA_AREA_LIBRARY"); if l == .nil then l = "*LIBL"; a = job~locate(n, "*DTAARA", l~strip~upper, "*USE"); out~append(areaRow(a, a~library~name)); end
  return out
::routine areaRow
  use strict arg a, lib
  n = a~name; if lib == .nil then n = "*LDA"; d = .nil; if a~kind == "*DEC" then d = a~decimals; t = a~text; if t == "" then t = .nil; return .array~of(lib, n, a~kind, a~length, d, a~value, t)
::method list_data_queue_info
  use strict arg job, given
  out = .array~new; do lib over self~visible(job); do q over lib~objects("*DTAQ"); if \job~rightsTo(q)~hasIndex("*READ") then iterate; k = q~keyLength; if k = 0 then k = .nil; t = q~text; if t == "" then t = .nil; out~append(.array~of(lib~name, q~name, "STANDARD", q~maxLength, q~sequence~substr(2), k, word("NO YES", 1 + q~senderId), q~items, t)); end; end; return out
::routine backwards
  use strict arg a; r = .array~new; do i = a~items to 1 by -1; r~append(a[i]); end; return r
::method list_data_queue_entries
  use strict arg job, given
  n = given~entry("DATA_QUEUE"); if n == .nil then call as400Escape "SQL0440", "DATA_QUEUE_ENTRIES needs the name of a data queue."; l = given~entry("DATA_QUEUE_LIBRARY"); if l == .nil then l = "*LIBL"; q = job~locate(n~strip~upper, "*DTAQ", l~strip~upper, "*OBJOPR *READ")
  how = given~entry("SELECTION_TYPE"); if how == .nil then how = "ALL"; how = how~strip~upper; if wordPos(how, "ALL FIRST LAST REVERSE KEY") = 0 then call as400Escape "SQL0443", "SELECTION_TYPE is ALL, FIRST, LAST, REVERSE or KEY, not" how"."
  e = q~entries; if q~sequence == "*LIFO" then e = backwards(e); keyed = q~keyLength > 0; if keyed & wordPos(how, "FIRST LAST REVERSE") > 0 then call as400Escape "SQL0443", how "is not for a queue with keys."
  key = given~entry("KEY_DATA"); order = given~entry("KEY_ORDER"); if how == "KEY" then do; if \keyed then call as400Escape "SQL0443", q~qualified "has no keys."; if key == .nil | order == .nil then call as400Escape "SQL0443", "KEY needs KEY_DATA and KEY_ORDER."; if key~length \= q~keyLength then call as400Escape "SQL0443", "KEY_DATA has" key~length "characters, and the keys of" q~qualified "have" q~keyLength"."; end
  select case how; when "FIRST" then e = e~section(1, 1); when "LAST" then e = backwards(e)~section(1, 1); when "REVERSE" then e = backwards(e); otherwise nop; end; out = .array~new
  do x over e
    if how == "KEY" then if \q~fits(x~key, order~strip, key) then iterate; k = .nil; if keyed then k = x~key; j = .nil; u = .nil; if x~sender \== "" then parse value x~sender with j u; w = .nil; if x~at \== "" then w = stamp(x~at); out~append(.array~of(out~items + 1, q~library~name, q~name, x~data, k, w, j, u)); end
  return out
/* RECEIVE_DATA_QUEUE: the entry is found here and removed when the statement has worked */
::attribute found private                  /* .Array(queue, entry); .nil: nothing is to be removed */
::method list_receive_data_queue
  use strict arg job, given
  self~found = .array~of(.nil, .nil); q = queueOf(job, given, "RECEIVE_DATA_QUEUE", "*OBJOPR *READ"); k = keyGiven(q, given, .true)
  r = given~entry("REMOVE"); if r == .nil then r = "YES"; r = r~strip~upper; if wordPos(r, "YES NO") = 0 then call as400Escape "SQL0443", "REMOVE is YES or NO, not" r"."
  w = given~entry("WAIT_TIME"); if w == .nil then w = 0; if \w~datatype("N") then call as400Escape "SQL0420", "WAIT_TIME is a number of seconds, not" w"."; if w < -99999 | w > 99999 then call as400Escape "SQL0443", "WAIT_TIME is from -99999 to 99999."
  e = q~peek(k[2], k[1]); if e == .nil then do; if w \= 0 then call as400Escape "ALC0079", "SQL does not wait for a data queue here, and" q~qualified "has no such entry. QRCVDTAQ waits."; return .array~new; end
  if r == "YES" then self~found = .array~of(q, e); j = .nil; u = .nil; if e~sender \== "" then parse value e~sender with j u; k = .nil; if q~keyLength > 0 then k = e~key; return .array~of(.array~of(e~data, k, j, u))
::method procedures class
  return "SEND_DATA_QUEUE CLEAR_DATA_QUEUE"
::method procedure                         /* CALL QSYS2.name(arguments) */
  use strict arg job, name, text
  given = self~arguments(name, text)
  if name == "SEND_DATA_QUEUE" then do
    q = queueOf(job, given, name, "*OBJOPR *ADD"); k = keyGiven(q, given, .false); a = given~entry("ASYNCHRONOUS"); if a \== .nil then if a~strip~upper \== "NO" then call as400Escape "SQL0443", "ASYNCHRONOUS is NO: only a queue of another system (DDM) takes YES."
    d = given~entry("MESSAGE_DATA"); if d == .nil then d = ""; q~send(d, k[1], job)
  end
  else do; q = queueOf(job, given, name, "*OBJOPR *READ"); if given~entry("KEY_DATA") == .nil then q~clear; else do; k = keyGiven(q, given, .true); q~clearBy(k[2], k[1]); end; end
::routine queueOf
  use strict arg job, given, name, need
  n = given~entry("DATA_QUEUE"); if n == .nil then call as400Escape "SQL0440", name "needs the name of a data queue."; l = given~entry("DATA_QUEUE_LIBRARY"); if l == .nil then l = "*LIBL"; return job~locate(n~strip~upper, "*DTAQ", l~strip~upper, need)
::routine keyGiven                         /* -> .Array of key and order */
  use strict arg q, given, ordered
  k = given~entry("KEY_DATA"); if k == .nil then do; if q~keyLength > 0 then call as400Escape "SQL0443", q~qualified "has keys: KEY_DATA is needed."; return .array~of("", ""); end
  if q~keyLength = 0 then call as400Escape "SQL0443", q~qualified "has no keys."; if k~length \= q~keyLength then call as400Escape "SQL0443", "KEY_DATA has" k~length "characters, and the keys of" q~qualified "have" q~keyLength"."
  o = given~entry("KEY_ORDER"); if ordered then do; if o == .nil then call as400Escape "SQL0443", "KEY_DATA needs KEY_ORDER."; o = o~strip~upper; if wordPos(o, "EQ NE LT LE GT GE") = 0 then call as400Escape "SQL0443", "KEY_ORDER is EQ, NE, LT, LE, GT or GE, not" o"."; end; return .array~of(k, o)
::method list_env_sys_info
  expose system
  use strict arg job, given
  parse value system~release with "V" v "R" r "M" .; return .array~of(.array~of("IBM i", v, r, system~name))
::method list_scheduled_job_info
  expose system
  use strict arg job, given
  out = .array~new; s = .As400JobSchedule~known(system); if s == .nil then return out
  do e over s~entries
    t = e~timing; value = .nil; day = .nil; d = t~date; if d~datatype("W") then day = iso(d); if d~left(6) == "*MONTH" then value = d~substr(2); rel = .nil; if t~frequency == "*MONTHLY" & t~days \== "" then rel = t~relative~changeStr(" ", ", "); days = .nil; if t~days \== "" then do; days = t~days~changeStr(" ", ", "); if t~days~words = 7 then days = "*ALL"; end
    next = .nil; if e["NEXT"] \== "" then next = iso(e["NEXT"]~left(8)); omit = .nil; if t~omitted \== "" then do; omit = ""; do x over t~omitted~makeArray(" "); omit = omit iso(x); end; omit = omit~strip; end; parse value e["JOBQ"] with l "/" q; when = .nil; lastJob = .nil; if e["LASTJOB"] \== "" then do; lastJob = e["LASTJOB"]; w = e["LASTTIME"]; when = stamp(iso(w~left(8)) w~substr(9, 2)":"w~substr(11, 2)":"w~right(2)); end; text = e["TEXT"]; if text == "" then text = .nil
    out~append(.array~of(e["NUMBER"] + 0, e["NAME"], value, day, t~time~left(2)":"t~time~substr(3, 2)":"t~time~right(2), days, t~frequency, rel, e["RECOVERY"], next, word("SCHEDULED HELD SAVED", wordPos(e["STATUS"], "SCD HLD SAV")), q, l, omit, text, e["COMMAND"], e["USER"], when, lastJob)); end
  return out
::routine iso
  use strict arg d
  return d~left(4)"-"d~substr(5, 2)"-"d~right(2)
::method list_subsystem_info
  expose system
  use strict arg job, given
  out = .array~new
  do s over system~subsystems; if job~rightsTo(s~library)~hasIndex("*EXECUTE") then do; m = s~maxJobs; if \m~datatype("W") then m = .nil; out~append(.array~of(s~library~name, s~name, word("INACTIVE ACTIVE", 1 + s~active), m, s~jobs~items, s~text)); end; end
  return out
::method list_netstat_interface_info
  expose system
  use strict arg job, given
  net = system~network; net~look; out = .array~new
  do r over net~interfaces; out~append(.array~of("IPV4", r[1], r[4], r[3], r[2], net~statusOf(r[1]), word("NO YES", 1 + (r[5] == "*YES")), r[6])); end
  return out
::method list_library_list_info
  use strict arg job, given
  out = .array~new; do l over job~libraryList; n = out~items + 1; k = "USER"; if n = 1 then k = "SYSTEM"; if n = 2 then k = "CURRENT"; out~append(.array~of(n, l~name, l~name, k, l~text)); end; return out
::method list_object_statistics
  expose system
  use strict arg job, given
  if \given~hasIndex("OBJECT_SCHEMA") then call as400Escape "SQL0440", "OBJECT_STATISTICS needs the library first."
  types = "*ALL"; if given~hasIndex("OBJTYPELIST") then types = given["OBJTYPELIST"]~upper; types = types~translate(" ", ","); n = "*ALL"; if given~hasIndex("OBJECT_NAME") then n = given["OBJECT_NAME"]~upper~strip; s = given["OBJECT_SCHEMA"]~upper~strip
  select case s; when "*ALL" then a = self~visible(job); when "*LIBL" then a = job~libraryList; otherwise do; l = job~libraryNamed(s); l~require(job, "*USE"); a = .array~of(l); end; end
  out = .array~new
  do l over a; do o over l~objects("*ALL")
    if types~wordPos("*ALL") + types~wordPos("ALL") = 0 & types~wordPos(o~type) = 0 & types~wordPos(o~type~strip("L", "*")) = 0 then iterate
    if \(n == "*ALL" | n == o~name | n~right(1) == "*" & o~name~abbrev(n~strip("T", "*"))) then iterate; if job~rightsTo(o)~items = 0 then iterate
    x = o~attribute; if x == "" then x = .nil; out~append(.array~of(o~name, o~type, o~owner, l~name, x, o~text))
  end; end
  return out
::method list_joblog_info
  expose system
  use strict arg job, given
  j = job; if given~hasIndex("JOB_NAME") then if given["JOB_NAME"]~strip \== "*" then j = system~jobNamed(given["JOB_NAME"]); if j \== job & j~user \== job~user then if job~user~special~wordPos("*JOBCTL") = 0 then call as400Escape "CPF2189", "The log of another user's job needs *JOBCTL."
  out = .array~new
  do m over j~log; id = m~id; if id == "" then id = .nil; k = m~type~strip("L", "*"); t = wordPos(k, "INFO COMP DIAG ESCAPE INQ CMD"); out~append(.array~of(out~items + 1, id, word("INFORMATIONAL COMPLETION DIAGNOSTIC ESCAPE INQUIRY COMMAND OTHER", (t + 6) // 7 + 1), self~severity(m), stamp(m~at), m~text~left(min(1024, m~text~length)))); end
  return out
::method list_history_log_info             /* anybody may read it, as on IBM i */
  expose system
  use strict arg job, given
  numeric digits 20; from = given~entry("START_TIME"); if from == .nil then from = "=CURRENT DATE - 1 DAY"; to = given~entry("END_TIME"); if to == .nil then to = "9999-12-30"; from = instant(from, "START_TIME"); to = instant(to, "END_TIME"); out = .array~new; n = 0
  do e over system~qhst~entries
    if e~at < from | e~at > to then iterate; n += 1; id = e~id; if id == "" then id = .nil; u = .nil; if e~from~countStr("/") = 2 then parse value e~from with "/" u "/"
    t = wordPos(e~type~strip("L", "*"), "INFO COMP DIAG ESCAPE INQ CMD"); out~append(.array~of(n, id, word("INFORMATIONAL COMPLETION DIAGNOSTIC ESCAPE INQUIRY COMMAND OTHER", (t + 6) // 7 + 1), self~severity(.As400Message~new(e~type, e~id, e~text)), stamp(e~at), u, e~from~left(min(28, e~from~length)), e~text~left(min(1024, e~text~length))))
  end
  return out
::routine instant                          /* '2027-01-01-14.05.09.000000', a date, or =CURRENT TIMESTAMP - 2 HOURS -> 2027-01-01 14:05:09 */
  use strict arg t, name
  numeric digits 20; signal on syntax name no
  if t~left(1) \== "=" then do; t = t~strip; d = t~left(10); ignore = date("S", d, "I"); if t~length = 10 then return d "00:00:00"; c = t~substr(12, 8)~translate(":", "."); if t~length < 19 then signal no; if \c~translate(, ":", " ")~space(0)~datatype("W") | c~substr(3, 1)c~substr(6, 1) \== "::" then signal no; return d c; end
  parse value t~substr(2)~changeStr("-", " - ")~changeStr("+", " + ")~space with a b sign n unit rest; if a \== "CURRENT" | wordPos(b, "DATE TIMESTAMP") = 0 | rest \== "" then signal no
  w = .DateTime~new; if b == "DATE" then w = w~date
  if sign \== "" then do; if wordPos(sign, "+ -") = 0 | \n~datatype("W") then signal no; if sign == "-" then n = -n; select case unit~strip("T", "S"); when "DAY" then w = w~addDays(n); when "HOUR" then w = w~addHours(n); when "MINUTE" then w = w~addMinutes(n); when "SECOND" then w = w~addSeconds(n); otherwise signal no; end; end
  w = w~isoDate; return w~left(10) w~substr(12, 8)
no: call as400Escape "SQL0180", name "is a time as '2027-01-01-14.05.09', a date, or CURRENT TIMESTAMP or CURRENT DATE with - n DAYS, HOURS, MINUTES or SECONDS."
::method visible private                   /* the libraries that he may use */
  expose system
  use strict arg job
  out = .array~new; do l over system~libraries; if job~rightsTo(l)~hasIndex("*EXECUTE") then out~append(l); end; return out
::routine listed                           /* A,B,C */
  use strict arg list, what
  if what == .nil then return .false; do x over list~upper~makeArray(","); if x~strip == what then return .true; end; return .false
::routine stamp                            /* "2026-12-28 14:31:02" -> as Db2 writes a time */
  use strict arg at
  return at~word(1)"-"at~word(2)~translate(".", ":")".000000"
::routine as400WordAt public               /* where a name stands as a whole word, or 0 */
  use strict arg text, name
  letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@"; p = 0
  do forever; p = text~pos(name, p + 1); if p = 0 then return 0; if p > 1 then if letters~pos(text~subChar(p - 1)) > 0 then iterate; if letters~pos(text~substr(p + name~length, 1)) > 0 then iterate; return p; end

/* ---- answers ---- */
::class As400SqlAnswer public
::attribute isQuery get
::attribute columns get                    /* .Array of As400SqlColumn */
::attribute rows get                       /* .Array of .Array: text, or .nil */
::attribute updateCount get                /* -1 for a query */
::method init
  expose isQuery columns rows updateCount
  use strict arg isQuery, columns, rows, updateCount
::method query class                       /* the rows as the database gives them have names and no order */
  use strict arg columns, given, keyed = .false, names = .nil      /* names: of the database, in the order of the list; without them two columns without a name could change places (v0.1-dev98) */
  if names \== .nil then if names~items \= columns~items then names = .nil
  if names \== .nil & \keyed then do; i = 0; do c over columns; i += 1; c~key = names[i]; end; end
  else if given~items > 0 & \keyed then do
    free = .set~new; do n over given[1]~values~allIndexes; free~put(n); end; open = .array~new
    do c over columns                      /* each column finds its name: the alias, the expression, the bare name */
      found = .nil; do want over .array~of(c~alias, c~expression~space(0), c~name~space(0), c~expression~space~translate("_", " ")); if want == "" then iterate; do n over free; if n~space(0)~caselessEquals(want) then do; found = n; leave want; end; end; end
      if found == .nil then do n over free; if n~upper~substr(n~lastPos(".") + 1) == c~name~upper~substr(c~name~lastPos(".") + 1) then do; found = n; leave; end; end
      if found == .nil then open~append(c); else do; c~key = found; free~remove(found); end
    end
    left = free~makeArray~sort; i = 0; do c over open; i += 1; if i <= left~items then c~key = left[i]; end
  end
  rows = .array~new; m = columns~items
  do r over given; v = .array~new(m); i = 0; do c over columns; i += 1; x = r[c~key]; if x \== .nil then x = x~string; v[i] = x; end; rows~append(v); end
  return self~new(.true, columns, rows, -1)
::method changed class
  use strict arg n
  return self~new(.false, .array~new, .array~new, n)

/* a program outside asks: each statement is a command RUNSQL of its job, with the log, the locks, the rights and the journal of one.
 * What is refused is raised as SYNTAX 93.900 with an As400Message; as400SqlState has its SQLSTATE and code. */
::class As400SqlSession public inherit As400Module
::attribute job get
::attribute autoCommit get
::method init
  expose job autoCommit commitment
  use strict arg job
  autoCommit = .true; commitment = .false
::method execute
  expose job autoCommit commitment
  use strict arg sql, parameters = (.array~new)
  text = sql~strip~strip("T", ";")~strip; parse upper var text w procedure "(" .; if w == "CALL" then do; procedure = procedure~strip~translate(".", "/"); if procedure~abbrev("SYSIBM.SQL") then return as400Catalog(job, procedure~substr(8), parameters); end
  if parameters~items > 0 | text~pos("?") > 0 then text = self~filled(text, parameters)
  select case text~upper; when "COMMIT", "COMMIT WORK" then return self~commit; when "ROLLBACK", "ROLLBACK WORK" then return self~rollback; otherwise nop; end
  verb = text~word(1)~upper
  if \autoCommit & wordPos(verb, "INSERT UPDATE DELETE") > 0 then do; s = .As400SqlStatement~new(job, text); do f over s~files; if f~journal == "" then call as400Escape "SQL7008", f~qualified "is not journaled: it cannot be changed under commitment control."; leave; end; end
  job~quiet = .true; job~sqlAnswer = .nil; o = job~do("RUNSQL SQL("as400Quoted(text)")", .false); job~quiet = .false
  a = job~sqlAnswer; job~sqlAnswer = .nil; if \o~ok then raise syntax 93.900 array(o~message); if a == .nil then a = .As400SqlAnswer~changed(0); return a
::method describe                          /* a query -> .Array of As400SqlColumn, without running it; anything else -> .nil */
  expose job
  use strict arg sql
  text = sql~strip~strip("T", ";")~strip; if wordPos(text~word(1)~upper, "SELECT WITH VALUES") = 0 then return .nil
  if text~word(1)~upper == "WITH" & text~pos("?") = 0 then return self~execute(text)~columns
  if .As400Services~concerns(text) then return .As400Services~new(job~system)~columnsFor(text)
  s = .As400SqlStatement~new(job, text); do f over s~files; f~require(job, "*OBJOPR"); end; return as400Columns(s~text, s~known)
::method parameters                        /* what each ? stands for -> .Array of As400SqlColumn */
  expose job
  use strict arg sql
  text = sql~strip; verb = text~word(1)~upper; known = .array~new; signal on syntax name on
  if .As400Services~concerns(text) then known = .As400Services~new(job~system)~columnsFor("SELECT * FROM" text~subWord(wordPos("FROM", text~upper) + 1)); else if wordPos(verb, "CALL VALUES") = 0 then known = .As400SqlStatement~new(job, text)~known
on:
  signal off syntax; out = .array~new; names = .array~new; if verb == "INSERT" then do; parse var text head "(" list ")"; if head~upper~wordPos("VALUES") > 0 then do k over known; names~append(k~name); end; else do n over list~makeArray(","); names~append(n~strip~upper); end; end
  i = 1; before = ""; word = ""; quote = ""; depth = 0; place = 1
  do while i <= text~length
    c = text~subChar(i); i += 1; if quote \== "" then do; if c == quote then quote = ""; iterate; end; if c == "'" | c == '"' then do; quote = c; iterate; end
    if c == "(" then do; depth += 1; if depth = 1 then place = 1; end; else if c == ")" then depth -= 1; else if c == "," & depth = 1 then place += 1
    if c == "?" then do
      d = .nil; if names~items > 0 then do; if names~hasIndex(place) then d = knownAs(known, names[place]); end; else if before \== "" then d = knownAs(known, before); if d == .nil then d = .As400SqlColumn~new("", "VARCHAR", 32000)
      out~append(d); iterate; end
    if "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_$#@./"~pos(c) > 0 then word = word || c; else do; if word \== "" then do; if wordPos(word~upper, "LIKE BETWEEN AND OR NOT WHERE SET IN") = 0 then before = word; if wordPos(word~upper, "FETCH FIRST LIMIT") > 0 then before = ""; end; word = ""; end
  end
  return out
::method "autoCommit="
  expose job autoCommit commitment
  use strict arg on
  if on == autoCommit then return; if on then do; self~commit; self~command("ENDCMTCTL"); end; else self~command("STRCMTCTL LCKLVL(*CHG)")
  autoCommit = on
::method commit
  expose autoCommit
  if \autoCommit then self~command("COMMIT"); return .As400SqlAnswer~changed(0)
::method rollback
  expose autoCommit
  if \autoCommit then self~command("ROLLBACK"); return .As400SqlAnswer~changed(0)
::method command private
  expose job
  use strict arg c
  o = job~do(c, .false); if \o~ok then raise syntax 93.900 array(o~message)
::method close                             /* what is not committed is taken back */
  expose autoCommit
  if \autoCommit then do; self~rollback; self~command("ENDCMTCTL"); autoCommit = .true; end
::method filled                            /* a value for each ?, never inside of quotes.  A number is a number, .nil is NULL, all else is quoted text */
  use strict arg text, values
  out = .MutableBuffer~new; rest = text; n = 0
  do forever
    p = rest~verify("?'""", "M"); if p = 0 then do; out~append(rest); leave; end
    c = rest~subChar(p); if c \== "?" then do; e = rest~pos(c, p + 1); if e = 0 then e = rest~length; out~append(rest~left(e)); rest = rest~substr(e + 1); iterate; end
    n += 1; if n > values~items & \values~hasIndex(n) then if n > values~size then call as400Escape "SQL0313", "The statement has more parameter markers than values."
    v = values[n]; if v == .nil then t = "NULL"; else if v~isA(.As400SqlNumber) then t = v~string; else t = "'"v~string~changeStr("'", "''")"'"
    out~append(rest~left(p - 1), t); rest = rest~substr(p + 1)
  end
  if n < values~items then call as400Escape "SQL0313", "The statement has" n "parameter markers;" values~items "values were given."
  return out~string
/* what a driver asks when a program wants the names of tables: the procedures SYSIBM.SQLTABLES, SQLCOLUMNS, SQLPRIMARYKEYS */
::routine as400Catalog public
  use strict arg job, what, given
  v = .array~new; do i = 1 to 5; x = given[i]; if x == .nil then x = "%"; else x = x~string~strip("T"); if x == "" & i < 5 then x = "%"; v[i] = x; end
  options = v[given~items]; if options == .nil then options = ""; server = job~system~name; rows = .array~new; spec = ""
  libraries = .array~new; do l over job~system~libraries; if job~rightsTo(l)~hasIndex("*EXECUTE") then if likes(v[2], l~name) then libraries~append(l); end
  select case what
    when "SQLTABLES" then do
      spec = "TABLE_CAT:128 TABLE_SCHEM:128 TABLE_NAME:128 TABLE_TYPE:128 REMARKS:254 TYPE_CAT:128 TYPE_SCHEM:128 TYPE_NAME:128 SELF_REFERENCING_COL_NAME:128 REF_GENERATION:6"
      select
        when options~pos("GETCATALOGS=1") > 0 then rows~append(.array~of(server, .nil, .nil, .nil, .nil))
        when options~pos("GETSCHEMAS=1") > 0 then do l over libraries; rows~append(.array~of(server, l~name, .nil, .nil, .nil)); end
        when options~pos("GETTABLETYPES=1") > 0 then do x over .array~of("TABLE", "VIEW"); rows~append(.array~of(.nil, .nil, .nil, x, .nil)); end
        otherwise types = v[4]~upper~changeStr("'", ""); do l over libraries; do f over l~objects("*FILE"); if \f~isA(.As400PhysicalFile) then iterate; if job~rightsTo(f)~items = 0 | \likes(v[3], f~name) then iterate; k = word("TABLE VIEW", 1 + f~isView); if types \== "%" then if types~translate(" ", ",")~wordPos(k) = 0 then iterate; rows~append(.array~of(server, l~name, f~name, k, f~text)); end; end
      end
    end
    when "SQLCOLUMNS" then do
      spec = "TABLE_CAT:128 TABLE_SCHEM:128 TABLE_NAME:128 COLUMN_NAME:128 DATA_TYPE:I TYPE_NAME:128 COLUMN_SIZE:I BUFFER_LENGTH:I DECIMAL_DIGITS:I NUM_PREC_RADIX:I NULLABLE:I REMARKS:254 COLUMN_DEF:254 SQL_DATA_TYPE:I SQL_DATETIME_SUB:I CHAR_OCTET_LENGTH:I ORDINAL_POSITION:I IS_NULLABLE:3"
      do l over libraries; do f over l~objects("*FILE"); if \f~isA(.As400PhysicalFile) then iterate; if job~rightsTo(f)~items = 0 | \likes(v[3], f~name) then iterate; n = 0
        do x over f~definition~fields; n += 1; if \likes(v[4], x~name) then iterate; c = .As400SqlColumn~forField(x, f); k = word("1 12 3 2 4 5 -5 91 92 93", wordPos(c~typeName, "CHAR VARCHAR DECIMAL NUMERIC INTEGER SMALLINT BIGINT DATE TIME TIMESTAMP")); d = c~decimals; r = 10; o = .nil; if k = 1 | k = 12 then do; d = .nil; r = .nil; o = c~length; end
          rows~append(.array~of(server, l~name, f~name, x~name, k, c~typeName, c~length, c~length, d, r, f~takesNull(x~name) + 0, .nil, .nil, k, .nil, o, n, word("NO YES", 1 + f~takesNull(x~name)))); end; end; end
    end
    when "SQLPRIMARYKEYS" then do
      spec = "TABLE_CAT:128 TABLE_SCHEM:128 TABLE_NAME:128 COLUMN_NAME:128 KEY_SEQ:I PK_NAME:128"
      do l over libraries; f = l~find(v[3]~upper~changeStr("\", ""), "*FILE"); if f == .nil then iterate; if \f~isA(.As400PhysicalFile) then iterate; if job~rightsTo(f)~items = 0 then iterate; n = 0; if f~definition~unique then do k over f~definition~keys; n += 1; rows~append(.array~of(server, l~name, f~name, k~name, n, .nil)); end; end
    end
    otherwise call as400Escape "SQL0204", what "in SYSIBM type *N is not modelled: there are SQLTABLES, SQLCOLUMNS and SQLPRIMARYKEYS."
  end
  columns = .array~new; do x over spec~makeArray(" "); parse var x n ":" t; columns~append(.As400SqlColumn~forService(n, t)); end; do r over rows; if r~size < columns~items then r[columns~items] = .nil; end
  return .As400SqlAnswer~new(.true, columns, rows, -1)
::routine likes                            /* % any text, _ one character, \ before a sign that is meant itself */
  use strict arg pattern, name
  if pattern == "%" then return .true; p = pattern~upper; i = 1
  do while p \== ""
    c = p~left(1); p = p~substr(2)
    if c == "%" then do; do k = i to name~length + 1; if likes(p || copies("%", p == ""), name~substr(k)) then return .true; end; return .false; end
    if c == "\" & p \== "" then do; if name~substr(i, 1) \== p~left(1) then return .false; p = p~substr(2); i += 1; iterate; end
    if i > name~length then return .false; if c \== "_" & c \== name~substr(i, 1) then return .false; i += 1
  end
  return i > name~length
::class As400SqlNumber public              /* a parameter that is a number and not text */
::attribute string get
::method init
  expose string
  use strict arg v
  if \v~datatype("N") then call as400Escape "SQL0420", v "is not a number."; string = v~strip

/* message -> .Array: SQLSTATE, SQLCODE, text */
::routine as400SqlState public
  use strict arg m
  id = m~id; t = m~string
  if id~left(3) == "SQL" & id~substr(4)~datatype("W") & id \== "SQL9010" then do; code = -(id~substr(4) + 0); state = "58004"; do l over .resources~states; if l~word(1) == code then state = l~word(2); end; return .array~of(state, code, t); end
  if id == "SQL9010" then do                /* the database said it: Db2's codes, where its words are clear */
    u = t~upper
    select
      when u~pos("DUPLICATE") + u~pos("UNIQUE") + u~pos("PRIMARY KEY") > 0 then return .array~of("23505", -803, t)
      when u~pos("COLUMN") > 0 & u~pos("NULL") = 0 then return .array~of("42703", -206, t)
      when u~pos("NULL") > 0 then return .array~of("23502", -407, t)
      otherwise return .array~of("42601", -104, t)
    end
  end
  select case id
    when "CPF9801", "CPF9810", "CPF2110" then return .array~of("42704", -204, t)
    when "CPF2189", "CPF9802", "CPF9820", "CPF2182", "CPF2292" then return .array~of("42501", -551, t)
    when "CPF3202", "CPF3203", "CPF1002" then return .array~of("57033", -913, t)
    when "CPF5009" then return .array~of("23505", -803, t)
    otherwise return .array~of("38501", -443, t)
  end

::resource services
ACTIVE_JOB_INFO|F|ORDINAL_POSITION:I JOB_NAME:28 SUBSYSTEM:10 SUBSYSTEM_LIBRARY_NAME:10 AUTHORIZATION_NAME:10 JOB_TYPE:3 FUNCTION_TYPE:3 FUNCTION:10 JOB_STATUS:4 CPU_TIME:I RUN_PRIORITY:I
DATA_AREA_INFO||DATA_AREA_LIBRARY:10 DATA_AREA_NAME:10 DATA_AREA_TYPE:5 LENGTH:I DECIMAL_POSITIONS:I DATA_AREA_VALUE:2000 TEXT_DESCRIPTION:50
DATA_QUEUE_ENTRIES|F|ORDINAL_POSITION:I DATA_QUEUE_LIBRARY:10 DATA_QUEUE:10 MESSAGE_DATA:4096 KEY_DATA:256 MESSAGE_ENQUEUE_TIMESTAMP:T SENDER_JOB_NAME:28 SENDER_CURRENT_USER:10
RECEIVE_DATA_QUEUE|F|MESSAGE_DATA:4096 KEY_DATA:256 SENDER_JOB_NAME:28 SENDER_CURRENT_USER:10
DATA_QUEUE_INFO||DATA_QUEUE_LIBRARY:10 DATA_QUEUE_NAME:10 DATA_QUEUE_TYPE:8 MAXIMUM_MESSAGE_LENGTH:I SEQUENCE:5 KEY_LENGTH:I INCLUDE_SENDER_ID:3 CURRENT_MESSAGES:I TEXT_DESCRIPTION:50
HISTORY_LOG_INFO|F|ORDINAL_POSITION:I MESSAGE_ID:7 MESSAGE_TYPE:13 SEVERITY:I MESSAGE_TIMESTAMP:T FROM_USER:10 FROM_JOB:28 MESSAGE_TEXT:1024
JOBLOG_INFO|F|ORDINAL_POSITION:I MESSAGE_ID:7 MESSAGE_TYPE:13 SEVERITY:I MESSAGE_TIMESTAMP:T MESSAGE_TEXT:1024
ENV_SYS_INFO||OS_NAME:256 OS_VERSION:256 OS_RELEASE:256 HOST_NAME:256
LIBRARY_LIST_INFO||ORDINAL_POSITION:I SCHEMA_NAME:128 SYSTEM_SCHEMA_NAME:10 TYPE:7 TEXT_DESCRIPTION:50
MESSAGE_QUEUE_INFO||MESSAGE_QUEUE_LIBRARY:10 MESSAGE_QUEUE_NAME:10 MESSAGE_ID:7 MESSAGE_TYPE:13 SEVERITY:I MESSAGE_TIMESTAMP:T MESSAGE_KEY:I ASSOCIATED_REPLY:132 MESSAGE_TEXT:1024 FROM_USER:10 FROM_JOB:28
NETSTAT_INTERFACE_INFO||CONNECTION_TYPE:4 INTERNET_ADDRESS:45 SUBNET_MASK:15 LINE_DESCRIPTION:10 ALIAS_NAME:50 INTERFACE_STATUS:12 AUTOSTART:3 TEXT_DESCRIPTION:50
OBJECT_STATISTICS|F|OBJNAME:10 OBJTYPE:10 OBJOWNER:10 OBJLIB:10 OBJATTRIBUTE:10 OBJTEXT:50
OUTPUT_QUEUE_ENTRIES||OUTPUT_QUEUE_NAME:10 OUTPUT_QUEUE_LIBRARY_NAME:10 SPOOLED_FILE_NAME:10 JOB_NAME:28 FILE_NUMBER:I USER_NAME:10 STATUS:15 TOTAL_PAGES:I COPIES:I FORM_TYPE:10
OUTPUT_QUEUE_ENTRIES_BASIC||OUTPUT_QUEUE_NAME:10 OUTPUT_QUEUE_LIBRARY_NAME:10 SPOOLED_FILE_NAME:10 JOB_NAME:28 FILE_NUMBER:I USER_NAME:10 STATUS:15 TOTAL_PAGES:I COPIES:I FORM_TYPE:10
SCHEDULED_JOB_INFO||SCHEDULED_JOB_ENTRY_NUMBER:I SCHEDULED_JOB_NAME:10 SCHEDULED_DATE_VALUE:14 SCHEDULED_DATE:10 SCHEDULED_TIME:8 SCHEDULED_DAYS:34 FREQUENCY:10 RELATIVE_DAYS_OF_MONTH:13 RECOVERY_ACTION:10 NEXT_SUBMISSION_DATE:10 STATUS:9 JOB_QUEUE_NAME:10 JOB_QUEUE_LIBRARY_NAME:10 DATES_OMITTED:219 DESCRIPTION:50 COMMAND_STRING:512 USER_PROFILE_FOR_SUBMITTED_JOB:10 LAST_SUCCESSFUL_SUBMISSION_TIMESTAMP:T LAST_SUCCESSFUL_SUBMISSION_JOB:28
SUBSYSTEM_INFO||SUBSYSTEM_DESCRIPTION_LIBRARY:10 SUBSYSTEM_DESCRIPTION:10 STATUS:8 MAXIMUM_ACTIVE_JOBS:I CURRENT_ACTIVE_JOBS:I TEXT_DESCRIPTION:50
SYSCOLUMNS||TABLE_SCHEMA:128 TABLE_NAME:128 COLUMN_NAME:128 ORDINAL_POSITION:I DATA_TYPE:8 LENGTH:I NUMERIC_SCALE:I IS_NULLABLE:1
SYSVIEWS||TABLE_SCHEMA:128 TABLE_NAME:128 TABLE_OWNER:128 SEQNO:I VIEW_DEFINITION:2000 IS_INSERTABLE_INTO:1
SYSSCHEMAS||SCHEMA_NAME:128 SCHEMA_OWNER:128 SYSTEM_SCHEMA_NAME:10 SCHEMA_TEXT:50
SYSTABLES||TABLE_SCHEMA:128 TABLE_NAME:128 TABLE_OWNER:128 TABLE_TYPE:1 COLUMN_COUNT:I TABLE_TEXT:50 SYSTEM_TABLE_NAME:10 SYSTEM_TABLE_SCHEMA:10
USER_INFO||AUTHORIZATION_NAME:10 STATUS:10 NO_PASSWORD_INDICATOR:3 SIGN_ON_ATTEMPTS_NOT_VALID:I SPECIAL_AUTHORITIES:88 GROUP_PROFILE_NAME:10 USER_CLASS_NAME:10 CURRENT_LIBRARY_NAME:10 INITIAL_PROGRAM_NAME:10 INITIAL_MENU_NAME:10 LIMIT_CAPABILITIES:10 TEXT_DESCRIPTION:50
USER_INFO_BASIC||AUTHORIZATION_NAME:10 STATUS:10 NO_PASSWORD_INDICATOR:3 SIGN_ON_ATTEMPTS_NOT_VALID:I SPECIAL_AUTHORITIES:88 GROUP_PROFILE_NAME:10 USER_CLASS_NAME:10 CURRENT_LIBRARY_NAME:10 INITIAL_PROGRAM_NAME:10 INITIAL_MENU_NAME:10 LIMIT_CAPABILITIES:10 TEXT_DESCRIPTION:50
::END

::resource states
-10 42603
-84 42612
-104 42601
-117 42802
-125 42805
-153 42908
-158 42811
-345 42836
-204 42704
-206 42703
-313 07001
-404 22001
-407 23502
-415 42825
-421 42826
-408 42821
-420 22018
-440 42884
-601 42710
-802 22012
-803 23505
-707 42939
-880 3B001
-881 3B501
-882 3B502
-7001 42858
-7008 55019
-7010 42832
::END
