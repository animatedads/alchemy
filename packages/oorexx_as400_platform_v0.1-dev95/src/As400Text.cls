/* As400Text.cls - DB2 Text Extender on this platform: the library QDB2TX with its programs, and text functions in SQL.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).  Commands after IBM's manual SH12-6720-01, chapters 9 and 10.
 * The search itself is the estate's oorexx_text_extender (Tom Dyer, Claude), used as it is; it is loaded when it is first needed.
 * What is enabled is state of the table (As400PhysicalFile~textColumns).  The indexes are in memory, and made again when they are first asked for. */
::requires "As400Core.cls"
::requires "As400Objects.cls"
::options digits 40

::class As400TextServices public inherit As400Module
::constant PROGRAMS "DB2TX TXICRT TXIDROP TXSTART TXSTOP TXSTATUS TXSAMPLE"
::constant FUNCTIONS "CONTAINS NO_OF_MATCHES RANK REFINE HIGHLIGHT"
::constant STATE "TXSTATE"                 /* a data area: INSTANCE STARTED ENABLED as 1 or 0, INDEXTYPE, UPDATEINDEX, UPDATEFREQ */
::method init
  expose system extender classes columns files
  use strict arg system
  extender = .nil; classes = .directory~new; columns = .directory~new; files = .array~new
::method library class                     /* at the start of a system: the library and its programs; TX.. is for an administrator */
  use strict arg system
  l = system~library("QDB2TX"); new = l == .nil; if new then do; l = system~createLibrary("QDB2TX", "DB2 Text Extender"); l~public = "*USE"; end
  texts = "Commands_of_the_Text_Extender Create_the_instance Drop_the_instance Start_the_search_services Stop_the_search_services Are_the_services_running Make_a_table_to_try"
  do i = 1 to self~PROGRAMS~words
    n = self~PROGRAMS~word(i); if l~find(n, "*PGM") \== .nil then iterate
    p = .As400SystemProgram~new(n, texts~word(i)~translate(" ", "_")); if wordPos(n, "TXICRT TXIDROP TXSTART TXSTOP") > 0 then p~public = "*EXCLUDE"; l~add(p)
  end
/* ---- the state ---- */
::method area private
  expose system
  l = system~library("QDB2TX"); a = l~find(self~STATE, "*DTAARA")
  if a == .nil then do; a = .As400DataArea~new(self~STATE, "State of the Text Extender", "*CHAR", 200, 0, "0 0 0 LINGUISTIC UPDATE NONE"); a~public = "*EXCLUDE"; l~add(a); end
  return a
::method flag private                      /* 1 instance, 2 started, 3 enabled */
  use strict arg n
  return self~area~value~word(n) == "1"
::method put private
  use strict arg n, v
  t = self~area~value~strip; if n = 6 then t = t~subWord(1, 5) v; else t = t~subWord(1, n - 1) v t~subWord(n + 1); self~area~value = t~strip
::method started
  return self~flag(2)
::method needs private                     /* the order of things, as on the machine */
  use strict arg n
  if \self~flag(1) then call as400Escape "ALC0067", "There is no instance of the Text Extender. CALL QDB2TX/TXICRT makes it."
  if n > 1 then if \self~flag(2) then call as400Escape "ALC0068", "The search services are not running. CALL QDB2TX/TXSTART starts them."
  if n > 2 then if \self~flag(3) then call as400Escape "ALC0069", "The database is not enabled for text. CALL QDB2TX/DB2TX PARM('ENABLE SERVER FOR DB2TEXT')"
/* ---- the estate's Text Extender ---- */
::method extender
  expose extender classes
  if extender \== .nil then return extender
  signal on syntax name missing
  p = .context~package~loadPackage("TextExtender.cls"); do n over .array~of("TextExtender", "TextColumn", "TextIndex"); classes[n~upper] = p~findClass(n); end
  r = .context~package~loadPackage("NoSQLServer.cls")~findClass("SQLFunctionRegistry"); if r == .nil then raise syntax 93.900 array("this NoSQLServer has no SQLFunctionRegistry")
  extender = classes["TEXTEXTENDER"]~new
  .As400TextBridge~join(r, self~FUNCTIONS); return extender
missing:
  extender = .nil; call as400Escape "ALC0066", "The Text Extender (oorexx_text_extender, with NoSQLServer 0.94 or later) is not here:" condition("O")~message
/* the index of a column of a table; made or made again when the table is another one now */
::method index private
  expose columns classes
  use strict arg file, column, fresh = .false
  key = file~qualified"."column; e = columns[key]; tx = self~extender
  if e \== .nil then if e[1] \== file then e = .nil
  if e \== .nil & \fresh then return e[2]
  type = self~entry(file, column)[3]; c = classes["TEXTCOLUMN"]~new(file~library~database~db2, file~name, column, type, classes["TEXTINDEX"]~new(tx~language, type == "PRECISE"))
  c~update; columns[key] = .array~of(file, c); return c
::method entry private                     /* "COLUMN HANDLE TYPE FREQUENCY" of a column, as an array */
  use strict arg file, column
  do t over file~textColumns~makeArray("0A"x); if t~word(1) == column then return .array~of(t~word(1), t~word(2), t~word(3), t~subWord(4)); end; return .nil
::method byHandle private                  /* the handle, or the text column itself */
  use strict arg file, name
  do t over file~textColumns~makeArray("0A"x); if t~word(2) == name | t~word(1) == name then return self~entry(file, t~word(1)); end
  call as400Escape "ALC0072", name "of" file~qualified "is no handle of an enabled text column."
/* ---- SQL ---- */
::method concerns class                    /* does a statement call a text function?  RANK() OVER is SQL's own */
  use strict arg text
  u = text~upper~space(1)~changeStr(" (", "("); if u~pos("DB2TX.") > 0 then return .true
  do f over self~FUNCTIONS~makeArray(" "); at = u~pos(f"("); if at > 0 then if u~substr(at + f~length + 1, 1) \== ")" & (at = 1 | u~substr(max(1, at - 1), 1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@") > 0) then return .true; end
  return .false
::method handlesOf                         /* handle -> its text column, for the files of a statement */
  use strict arg list
  d = .directory~new; do f over list; if \f~hasMethod("TEXTCOLUMNS") then iterate; do t over f~textColumns~makeArray("0A"x); d[t~word(2)] = t~word(1); end; end; return d
::method during                            /* the files of the statement that runs now */
  expose files
  use strict arg list
  self~needs(3); ignore = self~extender; files = list; .As400TextBridge~service = self
::method sqlFunction                       /* the values of the arguments, and the column that each came from */
  expose files extender
  use strict arg name, values, references
  if name~left(6) == "DB2TX." then name = name~substr(7)
  if name == "REFINE" then do; if values[1] == .nil | values[2] == .nil then return .nil; return extender~refine(values[1]~string, values[2]~string); end
  if references[1] == .nil then raise syntax 93.900 array(name "takes a text column or its handle first")
  if values[2] == .nil then raise syntax 93.900 array(name "needs a search argument"); a = extender~argument(values[2]~string)
  text = values[1]; if text == .nil then do; if name == "HIGHLIGHT" then return .nil; return 0; end
  text = text~string; column = references[1]~upper~changeStr('"', ""); column = column~substr(column~lastPos(".") + 1); ix = .nil
  do f over files; if self~entry(f, column) == .nil then iterate; x = self~index(f, column)~index; if ix == .nil then ix = x; else if ix~numberOf(text) == "" then ix = x; end
  if ix == .nil then raise syntax 93.900 array("the column" column "is not enabled for text")
  select case name
    when "CONTAINS" then return ix~contains(text, a) + 0
    when "NO_OF_MATCHES" then return ix~matches(text, a)
    when "RANK" then return ix~rank(text, a)
    otherwise do; before = "<<"; after = ">>"; if values~items > 2 then before = values[3]; if values~items > 3 then after = values[4]; return ix~highlight(text, a, before, after); end
  end
/* ---- the programs ---- */
::method program
  expose columns
  use strict arg job, name, text
  if wordPos(name, "DB2TX TXSAMPLE") = 0 & text \= "" then call as400Escape "MCH0802", name "takes no parameters."
  select case name
    when "TXICRT" then do; if self~flag(1) then call as400Escape "ALC0070", "The instance is there already."; self~put(1, 1); job~complete("The instance of the Text Extender is made."); end
    when "TXIDROP" then do; self~needs(1); if self~flag(3) then call as400Escape "ALC0071", "The database is enabled for text; DISABLE SERVER FOR DB2TEXT comes first."; self~put(1, 0); self~put(2, 0); columns~empty; job~complete("The instance of the Text Extender is dropped."); end
    when "TXSTART" then do; self~needs(1); if self~flag(2) then do; job~complete("The search services are running already."); return; end; ignore = self~extender; self~put(2, 1); job~complete("The search services are started."); end
    when "TXSTOP" then do; self~needs(1); self~put(2, 0); columns~empty; job~complete("The search services are stopped."); end
    when "TXSTATUS" then do; self~needs(1); job~show("The search services are" word("not_running. running.", 1 + self~flag(2))~translate(" ", "_")); end
    when "TXSAMPLE" then self~sample(job)
    otherwise self~command(job, text)
  end
::method command private
  use strict arg job, text
  words = .array~new; do w over text~strip~strip("T", ";")~translate(" ", "()")~space~upper~makeArray(" "); words~append(w); end; t = words~toString(, " ")
  known = .array~of("ENABLE SERVER FOR DB2TEXT", "DISABLE SERVER FOR DB2TEXT", "ENABLE TEXT COLUMN", "DISABLE TEXT COLUMN", "UPDATE INDEX", "REORGANIZE INDEX", "GET STATUS", "GET INDEX STATUS", "GET INDEX SETTINGS", "GET TEXT CONFIGURATION", "GET TEXT CFG", "GET TEXT INFO", "CHANGE INDEX SETTINGS", "CHANGE TEXT CONFIGURATION", "CHANGE TEXT CFG", "RESET INDEX STATUS", "DELETE INDEX EVENTS")
  verb = ""; do k over known; if (t" ")~abbrev(k" ") then verb = k; end
  if verb == "" then do
    if wordPos(t~word(1), "CONNECT QUIT") > 0 then call as400Escape "ALC0073", t~word(1) "belongs to a dialogue; here each CALL is one command, and the database is that of this system."
    if t~abbrev("ENABLE TEXT TABLE") | t~abbrev("DISABLE TEXT TABLE") | t~abbrev("ENABLE TEXT FILES") | t~abbrev("DISABLE TEXT FILES") then call as400Escape "ALC0073", t~subWord(1, 3) "is not modelled. ENABLE TEXT COLUMN gives each column an index of its own."
    call as400Escape "ALC0073", "'"t~left(40)~strip"' is no command of the Text Extender."
  end
  rest = t~subWord(verb~words + 1)
  if verb == "GET STATUS" then do; if rest \== "" then call as400Escape "ALC0073", "GET STATUS takes nothing more."; self~status(job); return; end
  if verb~abbrev("GET TEXT C") then do; job~show("CCSID 37   LANGUAGE US_ENGLISH   FORMAT TDS"); s = self~area~value; job~show("INDEXTYPE" s~word(4)"   UPDATEINDEX" s~word(5)"   UPDATEFREQ" s~subWord(6)); return; end
  self~needs(1 + (verb \== "DISABLE SERVER FOR DB2TEXT"))
  if verb~wordPos("SERVER") > 0 then do
    if rest \== "" then call as400Escape "ALC0073", verb "takes nothing more."
    if verb~word(1) == "ENABLE" then do; self~put(3, 1); job~complete("The database is enabled for text."); return; end
    n = 0; do f over self~enabled; f~require(job, "*OBJOPR *OBJMGT"); end; do f over self~enabled; n += f~textColumns~makeArray("0A"x)~items; f~textColumns = ""; f~touched; end; self~put(3, 0); job~complete("The database is not enabled for text any more;" n "columns are disabled."); return
  end
  self~needs(3)
  if verb~abbrev("CHANGE TEXT C") then do
    if rest~word(1) == "USING" then rest = rest~subWord(2 + (wordPos(rest~word(2), "CFG CONFIGURATION") > 0)); d = self~options(rest, "INDEXTYPE UPDATEINDEX UPDATEFREQ CCSID LANGUAGE FORMAT"); if d["INDEXTYPE"] \== .nil then self~put(4, d["INDEXTYPE"]); if d["UPDATEINDEX"] \== .nil then self~put(5, d["UPDATEINDEX"]); if d["UPDATEFREQ"] \== .nil then self~put(6, d["UPDATEFREQ"]); job~complete("The text configuration is changed."); return
  end
  file = self~table(job, rest~word(1)); rest = rest~subWord(2)
  if verb == "ENABLE TEXT COLUMN" then do; self~enable(job, file, rest); return; end
  h = ""; if rest~word(1) == "HANDLE" then do; h = rest~word(2); rest = rest~subWord(3); end
  if h == "" & wordPos(verb, "GET INDEX SETTINGS GET TEXT INFO") = 0 then if file~textColumns~makeArray("0A"x)~items = 1 & verb \== "DISABLE TEXT COLUMN" then h = file~textColumns~word(1); else call as400Escape "ALC0073", verb "needs HANDLE and the handle's name."
  if h == "" then list = file~textColumns~makeArray("0A"x); else list = .array~of(self~byHandle(file, h)~toString(, " "))
  if list~items = 0 then call as400Escape "ALC0072", file~qualified "has no enabled text column."
  if verb == "CHANGE INDEX SETTINGS" then do; d = self~options(rest, "UPDATEFREQ"); if d["UPDATEFREQ"] == .nil then call as400Escape "ALC0073", "CHANGE INDEX SETTINGS changes UPDATEFREQ."; self~may(job, file); e = self~byHandle(file, h); self~keep(file, e[1], e[1] e[2] e[3] d["UPDATEFREQ"]); job~complete("The settings are changed."); return; end
  if verb == "UPDATE INDEX" & rest~word(1) == "COMMITCOUNT" & rest~word(2)~datatype("W") then rest = rest~subWord(3)
  if rest \== "" then call as400Escape "ALC0073", "'"rest"' is too much for" verb"."
  select case verb
    when "DISABLE TEXT COLUMN" then do; self~may(job, file); e = self~byHandle(file, h); self~keep(file, e[1], ""); self~forget(file, e[1]); job~complete("Column" e[1] "of" file~qualified "is disabled; its index is gone, and its texts are as they were."); end
    when "UPDATE INDEX" then do; self~may(job, file); e = self~byHandle(file, h); c = self~index(file, e[1]); parse value c~update with new old; job~complete("The index of" file~qualified e[2] "is updated:" new "texts new," old "gone."); end
    when "REORGANIZE INDEX" then do; self~may(job, file); e = self~byHandle(file, h); c = self~index(file, e[1], .true); job~complete("The index of" file~qualified e[2] "is made anew:" c~index~items "texts."); end
    when "RESET INDEX STATUS", "DELETE INDEX EVENTS" then job~complete("There was nothing to reset: this index keeps no events; what goes wrong is told at once.")
    when "GET INDEX STATUS" then do; file~require(job, "*OBJOPR *READ"); e = self~byHandle(file, h); n = self~counts(file, e[1]); job~show("Search status . . . . : Search available"); job~show("Update status . . . . : Update available"); job~show("Scheduled documents . :" n[1]); job~show("Indexed documents . . :" n[2]); job~show("Error events  . . . . : No error events"); end
    when "GET INDEX SETTINGS" then do t over list; job~show(t~word(1)~left(10) "HANDLE" t~word(2)~left(18) "INDEXTYPE" t~word(3) "UPDATEFREQ" t~subWord(4)); end
    otherwise do t over list; job~show(t~word(1)~left(10) "HANDLE" t~word(2)~left(18) "CCSID 37 LANGUAGE US_ENGLISH FORMAT TDS"); end
  end
::method may private                       /* what the manual asks for: alter the object, and change its data */
  use strict arg job, file
  file~require(job, "*OBJOPR *OBJMGT *READ *ADD *UPD *DLT")
::method keep private                      /* one line of the table's state, or its end */
  use strict arg file, column, line
  a = .array~new; do t over file~textColumns~makeArray("0A"x); if t~word(1) \== column then a~append(t); end; if line \== "" then a~append(line); file~textColumns = a~toString("L", "0A"x); file~touched
::method forget private
  expose columns
  use strict arg file, column
  columns~remove(file~qualified"."column)
::method counts private                    /* -> texts that the index does not have yet, and those that it has */
  use strict arg file, column
  ix = self~index(file, column)~index; seen = .set~new; new = 0
  do row over file~library~database~run("SELECT" column "FROM" file~name)~rows; v = row[column]; if v == .nil then iterate; if ix~numberOf(v~string) == "" & \seen~hasIndex(v~string) then do; seen~put(v~string); new += 1; end; end
  return .array~of(new, ix~items)
::method enabled private
  expose system
  out = .array~new; do l over system~libraries; do f over l~objects("*FILE"); if f~hasMethod("TEXTCOLUMNS") then if \f~isView then if f~textColumns \== "" then out~append(f); end; end; return out
::method table private
  use strict arg job, name
  if name == "" then call as400Escape "ALC0073", "The command needs a table."; n = name~translate("/", "."); l = "*LIBL"; if n~pos("/") > 0 then parse var n l "/" n
  f = job~locate(n, "*FILE", l, "*OBJOPR"); if \f~hasMethod("TEXTCOLUMNS") then call as400Escape "SQL7001", f~qualified "is no table."; if f~isView then call as400Escape "SQL7001", f~qualified "is a logical file; the texts are in" f~baseNames~toString("L", " ")"."; return f
::method options private                   /* KEYWORD VALUE ... -> .Directory; what is not modelled is refused by name */
  use strict arg text, allowed
  d = .directory~new; w = text~makeArray(" "); i = 1
  do while i <= w~items
    k = w[i]; if k == "," | k == "" then do; i += 1; iterate; end
    if wordPos(k, "FUNCTION INDEXOPTION INDEXPROPERTY DIRECTORY TABLESPACE") > 0 then call as400Escape "ALC0073", k "is not modelled."
    if k == "COMMITCOUNT" then do; i += 2; iterate; end                                /* each text is kept at once: nothing to count */
    if allowed~wordPos(k) = 0 then call as400Escape "ALC0073", "'"k"' does not belong here; there can be" allowed"."
    v = ""; if i < w~items then v = w[i + 1]; v = v~strip("T", ","); i += 2
    select case k
      when "INDEXTYPE" then if wordPos(v, "LINGUISTIC PRECISE") = 0 then call as400Escape "ALC0073", "INDEXTYPE is LINGUISTIC or PRECISE here, not" v"."
      when "LANGUAGE" then if wordPos(v, "US_ENGLISH UK_ENGLISH") = 0 then call as400Escape "ALC0073", "Only English is there, not" v"."
      when "FORMAT" then if v \== "TDS" then call as400Escape "ALC0073", "Only plain text (TDS) is there, not" v"."
      when "CCSID" then if v \== "37" then call as400Escape "ALC0073", "The texts have CCSID 37 here."
      when "UPDATEINDEX" then if wordPos(v, "UPDATE NOUPDATE") = 0 then call as400Escape "ALC0073", "UPDATEINDEX is UPDATE or NOUPDATE."
      when "UPDATEFREQ" then if v \== "NONE" then do; do while i <= w~items; x = w[i]; if x~length > 1 & x~datatype("U") & \abbrev(x, "MIN") then leave; v = v x; i += 1; end; if wordPos(v~word(1), "MIN D H M") = 0 then call as400Escape "ALC0073", "UPDATEFREQ is NONE or MIN() D() H() M()."; end
      otherwise nop
    end
    d[k] = v
  end
  return d
::method enable private
  use strict arg job, file, rest
  column = rest~word(1); rest = rest~subWord(2); self~may(job, file); f = .nil; do x over file~definition~fields; if x~name == column then f = x; end
  if f == .nil then call as400Escape "ALC0072", "'"column"' is no column of" file~qualified"."; if f~type \== "A" then call as400Escape "ALC0072", column "of" file~qualified "holds no characters."
  if self~entry(file, column) \== .nil then call as400Escape "ALC0074", column "of" file~qualified "is enabled already."
  at = rest~wordPos("HANDLE"); if at = 0 | rest~word(at + 1) == "" then call as400Escape "ALC0073", "ENABLE TEXT COLUMN needs HANDLE and a name for it."
  handle = rest~word(at + 1); rest = rest~delWord(at, 2); do x over file~definition~fields; if x~name == handle then call as400Escape "ALC0074", handle "is a column of" file~qualified "already."; end
  if \handle~datatype("S") | handle~length > 18 then call as400Escape "ALC0073", "'"handle"' is no name for a handle."
  do t over file~textColumns~makeArray("0A"x); if t~word(2) == handle then call as400Escape "ALC0074", "There is a handle" handle "already."; end
  s = self~area~value; d = self~options(rest, "INDEXTYPE UPDATEINDEX UPDATEFREQ CCSID LANGUAGE FORMAT"); type = d["INDEXTYPE"]; if type == .nil then type = s~word(4); freq = d["UPDATEFREQ"]; if freq == .nil then freq = s~subWord(6); now = d["UPDATEINDEX"]; if now == .nil then now = s~word(5)
  self~keep(file, column, column handle type freq); n = "is indexed when it is first searched"; if now == "UPDATE" then n = "has" self~index(file, column)~index~items "texts in its index"
  job~complete("Column" column "of" file~qualified "is enabled, with the handle" handle "and" n".")
::method status private
  self~needs(1); use strict arg job
  job~show("The database is" copies("not ", \self~flag(3))"enabled for text."); do f over self~enabled; do t over f~textColumns~makeArray("0A"x); job~show("Table" f~qualified~left(21) "column" t~word(1)~left(10) "HANDLE" t~word(2)); end; end
::method sample private                    /* a table to try, in the library DB2TX */
  expose system
  use strict arg job
  self~needs(3); l = system~library("DB2TX"); if l == .nil then job~perform("CRTLIB DB2TX TEXT('Texts to try')"); else if l~find("SAMPLE", "*FILE") \== .nil then call as400Escape "ALC0074", "DB2TX/SAMPLE is there already."
  job~perform("RUNSQL SQL('CREATE TABLE DB2TX/SAMPLE (DOCID INTEGER, SUBJECT VARCHAR(30), COMMENT VARCHAR(250), PRIMARY KEY (DOCID))')"); n = 0
  do t over .resources~sample; parse var t s "|" c; n += 1; job~perform("RUNSQL SQL('INSERT INTO DB2TX/SAMPLE VALUES("n", ''"s"'', ''"c"'')')"); end
  self~command(job, "ENABLE TEXT COLUMN DB2TX.SAMPLE COMMENT HANDLE COMMENTHANDLE")
::resource sample
Backup|The backup writes to the tape drive every night. When the tape is full, the operator changes it and the save goes on.
Disk space|The hard disk is nearly full. Old spooled files can be compressed or deleted to make room.
Printer|The printer in the warehouse eats paper. Two engineers have looked at it, and it still jams on Mondays.
Mice|Users keep asking for a mouse. A 5250 has none, and nobody has missed the mice so far.
Order entry|The program that enters orders runs slowly when many clerks type at once. The index on the customer number was missing.
Passwords|A user wrote the password on a note under the keyboard. The security officer found it before anyone else did.
Upgrade|The new release was installed at the weekend. The library list of three jobs had to be corrected afterwards.
Cooling|The fan of the disk unit failed. The machine called the engineer by itself, and he arrived before the operator knew.
::END

/* NoSQLServer has one registry of functions for the process.  This object stands in it and passes on to the system whose statement runs. */
::class As400TextBridge public
::attribute service class
::method join class
  use strict arg registry, names
  do n over names~makeArray(" "); high = 2; if n == "HIGHLIGHT" then high = 4; registry~register(n, self, 2, high); registry~register("DB2TX."n, self, 2, high); end
::method sqlFunction class
  use strict arg name, values, references
  return self~service~sqlFunction(name, values, references)
