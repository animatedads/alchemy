/* As400SqlWork.cls - queries that the database cannot do in one go are done in steps, with files of QTEMP between: WITH, a SELECT in brackets
 * behind FROM, files of two libraries, MIN(A * 2) and its like, CASE in WHERE.  The files are gone when the statement ends.  Since v0.1-dev86.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "As400Core.cls"
::requires "As400Query.cls"
::requires "As400Database.cls"

::class As400SqlWork public inherit As400Module
::attribute rounds class                   /* of a WITH that reads itself */
::attribute turn class                     /* names of helper columns are new in each round of related */
::method init class
  self~init:super; self~rounds = 1000; self~turn = 0
::constant FUNCTIONS (.array~of("MIN", "MAX", "COUNT", "SUM", "AVG"))
::constant SIGNS "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@./"
::constant BEHIND "ON WHERE GROUP ORDER HAVING JOIN INNER LEFT RIGHT FULL CROSS EXCEPTION UNION EXCEPT INTERSECT FETCH LIMIT OFFSET SET FOR WITH USING OPTIMIZE"
::method init
  expose job runner made
  use strict arg job, runner               /* runner: has answer(job, query) -> As400SqlAnswer */
  made = .array~new
::method done                              /* the files go */
  expose job made
  do f over made; l = job~temporary; if l~find(f~name, "*FILE") == f then l~remove(f); end; made~empty
/* the statement as it can be done, or the same text when nothing is to be done */
::method steps
  use strict arg text
  if text~word(1) == "WITH" then return self~with(text); if text~word(1) \== "SELECT" then return text
  new = self~hidden(text); if new \== text then return new
  new = self~lateral(text); if new \== text then return new
  new = self~brackets(text); if new \== text then return new
  new = self~views(text); if new \== text then return new
  new = self~windows(text); if new \== text then return new
  new = self~outerSum(text); if new \== text then return new
  new = self~inner(text); if new \== text then return new
  new = self~crosses(text); if new \== text then return new
  new = self~commas(text); if new \== text then return new
  new = self~exists(text); if new \== text then return new
  new = self~oneLibrary(text); if new \== text then return new
  new = self~blanks(text); if new \== text then return new
  self~namesKnown(text); new = self~averages(text); if new \== text then return new; new = self~joined(text); if new \== text then return new
  new = self~cases(text); if new \== text then return new; return self~sums(text)

/* ---- INSERT INTO F (A, B) query, where the query needs steps: -> the statement with VALUES, "": no record, .nil: as it is ---- */
::method insertion
  expose job runner
  use strict arg text, always = .false, dates = .false; always = always | dates
  masked = as400SqlMasked(text); if masked~word(2) \== "INTO" then return .nil; p = masked~wordIndex(3); e = masked~verify(self~SIGNS, "N", p); if e = 0 then return .nil
  rest = text~substr(e)~strip("L"); if rest~left(1) == "(" then if wordPos(rest~substr(2)~word(1), "SELECT WITH") = 0 then do; z = self~closing(as400SqlMasked(rest), 1); e = text~length - rest~length + z + 1; rest = rest~substr(z + 1)~strip("L"); end
  target = self~fileNamed(masked~word(3)); extra = .array~new; names = .array~new                                                      /* DEFAULT, and the columns that are left out and have one (v0.1-dev89) */
  if target~isA(.As400PhysicalFile) then if \target~isView then do
    dft = target~sqlDefaults; list = text~substr(1, e - 1)~strip; z = list~pos("("); if z > 0 then do; do n over as400PartsOf(list~substr(z + 1, list~lastPos(")") - z - 1)); n = n~strip; names~append(n~substr(n~lastPos(".") + 1)); end; end; else do g over target~definition~fields; names~append(g~name); end
    if z > 0 then do g over target~definition~fields; if dft~hasIndex(g~name) & \names~hasItem(g~name) then extra~append(g); end
    if rest~word(1)~left(6) == "VALUES" then do
      if extra~items = 0 & as400SqlMasked(rest)~pos("DEFAULT") = 0 then return .nil; lines = .array~new
      do t over as400PartsOf(rest~substr(7)~strip); t = t~strip; if t~left(1) == "(" then t = t~substr(2, t~length - 2); l = .array~new; i = 0
        do v over as400PartsOf(t); i += 1; if v~strip == "DEFAULT" & i <= names~items then do; v = "NULL"; if dft~hasIndex(names[i]) then v = self~literal(dft[names[i]], target, names[i]); end; l~append(v); end; do g over extra; l~append(self~literal(dft[g~name], target, g~name)); end; lines~append("("l~makeString("L", ", ")")"); end
      head = list; if extra~items > 0 then do; head = list~left(list~lastPos(")") - 1); do g over extra; head = head"," g~name; end; head = head")"; end; return head "VALUES" lines~makeString("L", ", ")
    end
  end
  if wordPos(rest~word(1), "SELECT WITH") = 0 & rest~left(1) \== "(" then return .nil; query = rest
  if .As400SetQuery~new(rest)~parts~items = 0 then do; query = self~steps(rest); if query == rest & extra~items = 0 & \always then if self~sameLibrary(rest, self~fileNamed(masked~word(3))) then return .nil; end
  a = runner~answer(job, query); numbers = .array~new; do c over a~columns; numbers~append(wordPos(c~typeName, "SMALLINT INTEGER BIGINT NUMERIC DECIMAL") > 0); end
  lines = .array~new; do r over a~rows; l = .array~new; do i = 1 to a~columns~items; v = r[i]; if v == .nil then l~append("NULL"); else if numbers[i] & v~datatype("N") then l~append(v); else l~append(as400Quoted(v~strip("T"))); end; do g over extra; l~append(self~literal(dft[g~name], target, g~name)); end; lines~append("("l~makeString("L", ", ")")"); end
  head = text~left(e - 1)~strip; if extra~items > 0 then do; head = head~left(head~lastPos(")") - 1); do g over extra; head = head"," g~name; end; head = head")"; end
  if lines~items > 0 then return head "VALUES" lines~makeString("L", ", ")
  f = self~fileNamed(masked~word(3)); f~require(job, "*OBJOPR *ADD"); return ""

::method literal private                   /* a value as SQL writes it */
  use strict arg v, f, name
  if as400IsNull(v) then return "NULL"; do x over f~definition~fields; if x~name == name then if x~type == "A" then return as400Quoted(v~strip("T")); end; return v
::method fileNamed private                 /* LIB/F, LIB.F or F -> the file */
  expose job
  use strict arg name
  n = name~translate("/", "."); if n~pos("(") > 0 then n = n~left(n~pos("(") - 1); lib = "*LIBL"; if n~pos("/") > 0 then parse var n lib "/" n; return job~locate(n, "*FILE", lib)
::method sameLibrary private               /* are the files of a query where this one is? */
  use strict arg text, f
  l = .array~new; self~tables(text, .nil, l); do w over l; if wordPos(w~left(6), "SYSCAT SYSIBM") > 0 then return .true; g = self~fileNamed(w); if g~library \== f~library | g~isView then return .false; end; return .true

/* ---- UPDATE and DELETE with a CASE: the records get numbers in a copy, and the query over it says which change and how.
   -> .Array(the entries of the file, .Directory number -> "D" or the new values), .nil: as it is ---- */
::method changes
  expose job runner
  use strict arg text, always = .false         /* always: the database refused it as it was */
  masked = as400SqlMasked(text); set = 1; if masked~pos("(SELECT ") > 0 & \always then do; set = as400SqlWordAt(masked, "SET"); w = as400SqlWordAt(masked, "WHERE"); if w = 0 then w = text~length; if set > 0 then if masked~pos("(SELECT ", set) < w then set = -1; new = self~inner(text); if new \== text then do; set = -1; text = new; masked = as400SqlMasked(text); end; end
  if as400SqlWordAt(masked, "DEFAULT") > 0 then set = -1
  if set \= -1 & \always & self~wordIn(masked, "CASE", 1) = 0 then return .nil; verb = text~word(1); at = 2; if verb == "DELETE" then at = 3; name = text~word(at); w = as400SqlWordAt(masked, "WHERE"); condition = ""; if w > 0 then condition = text~substr(w); else w = text~length + 1
  s = w; if verb == "UPDATE" then do; s = as400SqlWordAt(masked, "SET"); if s = 0 then return .nil; end; alias = text~substr(text~wordIndex(at) + name~length, max(0, s - text~wordIndex(at) - name~length))~strip; if alias~word(1) == "AS" then alias = alias~subWord(2); if alias~words > 1 then return .nil
  f = self~fileNamed(name); if \f~isA(.As400PhysicalFile) then return .nil; if f~isView then return .nil; if alias == "" then alias = f~name
  fields = f~definition~fields; sets = .array~new; list = .array~of("ZQI")
  if verb == "UPDATE" then do x over as400PartsOf(text~substr(s + 3, w - s - 3))
    q = as400SqlMasked(x)~pos("="); if q = 0 then return .nil; c = x~left(q - 1)~strip; c = c~substr(c~lastPos(".") + 1); k = 0; do i = 1 to fields~items; if fields[i]~name == c then k = i; end; if k = 0 then call as400Escape "SQL0206", "Column" c "is not in" f~qualified"."
    v = x~substr(q + 1)~strip; if v == "DEFAULT" then do; v = "NULL"; if f~sqlDefaults~hasIndex(c) then v = self~literal(f~sqlDefaults[c], f, c); end; if v == "NULL" then sets~append(.array~of(k, 0)); else do; sets~append(.array~of(k, list~items + 1)); list~append(v "AS ZQV"list~items); end
  end
  e = f~entries; a = runner~answer(job, "SELECT * FROM" name); rows = .array~new; i = 0; do r over a~rows; i += 1; l = r~section(1, a~columns~items); do while l~size < a~columns~items; l~append(.nil); end; l[a~columns~items + 1] = i; rows~append(l); end
  c = a~columns~copy; c~append(.As400SqlColumn~new("ZQI", "INTEGER", 10)); copy = self~keep(c, rows, f~name); got = runner~answer(job, "SELECT" list~makeString("L", ", ") "FROM QTEMP/"copy alias condition); out = .directory~new
  do r over got~rows
    n = r[1] + 0; if verb == "DELETE" then do; out[n] = "D"; iterate; end; new = e[n][2]~section(1)
    do x over sets
      d = fields[x[1]]; if x[2] = 0 then v = .nil; else v = r[x[2]]; if v == .nil then v = as400Null(d); else if d~type \== "A" & \v~datatype("N") then call as400Escape "SQL0408", "The value '"v"' is no number, and column" d~name "is one."; else v = self~forField(v, d, f)
      new[x[1]] = v
    end
    out[n] = new
  end
  return .array~of(e, out, .array~new, name, fields[1]~name)

/* ---- MERGE INTO T USING S ON ... WHEN ... (v0.1-dev89): copies of both with numbers, and the queries over them say which record goes which way; the first WHEN that
   fits has it.  -> .Array(the entries of T, .Directory number -> "D" or the new values, the new records, T, one of its columns) ---- */
::method merge
  expose job runner
  use strict arg text
  m = as400SqlMasked(text); u = as400SqlWordAt(m, "USING"); o = 0; if u > 0 then o = as400SqlWordAt(m, "ON", u); w = 0; if o > 0 then w = as400SqlWordAt(m, "WHEN", o); if w = 0 then call as400Escape "SQL0104", "MERGE INTO T USING S ON ... WHEN ..."
  t = text~substr(1, u - 1)~subWord(3); name = t~word(1); ta = t~word(t~words); f = self~fileNamed(name); if \f~isA(.As400PhysicalFile) then call as400Escape "SQL7001", f~qualified "is no table."; if f~isView then call as400Escape "SQL7001", f~qualified "is a logical file."; if t~words = 1 then ta = f~name; fields = f~definition~fields; on = text~substr(o + 2, w - o - 2)~strip
  s = self~brackets("FROM" text~substr(u + 5, o - u - 5)~strip)~subWord(2); sa = s~word(s~words); if s~words = 1 then sa = s~substr(max(s~lastPos("/"), s~lastPos(".")) + 1)
  a = runner~answer(job, "SELECT * FROM" s); c = a~columns~copy; c~append(.As400SqlColumn~new("ZQS", "INTEGER", 10)); st = "QTEMP/"self~keep(c, self~numbered(a), sa) sa; a = runner~answer(job, "SELECT * FROM" name); c = a~columns~copy; c~append(.As400SqlColumn~new("ZQI", "INTEGER", 10)); tt = "QTEMP/"self~keep(c, self~numbered(a), ta) ta
  starts = .array~new; p = w; do while p > 0; n = m~substr(p)~space; if n~abbrev("WHEN MATCHED ") | n~abbrev("WHEN NOT MATCHED ") then starts~append(p); p = as400SqlWordAt(m, "WHEN", p + 4); end; stop = m~length + 1; p = as400SqlWordAt(m, "ELSE IGNORE", w); if p > 0 then stop = p; if starts~items = 0 then call as400Escape "SQL0104", "WHEN MATCHED THEN or WHEN NOT MATCHED THEN is missing."; starts~append(stop)
  both = "FROM" tt "JOIN" st "ON" on; matched = .set~new; do x over runner~answer(job, "SELECT" sa".ZQS" both)~rows; matched~put(x[1] + 0); end; e = f~entries; out = .directory~new; added = .array~new; takenS = .set~new; seen = .set~new; f~require(job, "*OBJOPR")
  do i = 1 to starts~items - 1
    c = text~substr(starts[i], starts[i + 1] - starts[i])~strip; cm = as400SqlMasked(c); none = cm~word(2) == "NOT"; h = 0; p = as400SqlWordAt(cm, "THEN"); do while p > 0; if wordPos(cm~substr(p + 4)~strip~left(6), "UPDATE DELETE INSERT SIGNAL") > 0 then do; h = p; leave; end; p = as400SqlWordAt(cm, "THEN", p + 4); end; if h = 0 then call as400Escape "SQL0104", "WHEN ... THEN UPDATE SET, DELETE or INSERT."
    b = c~wordIndex(2 + none) + 7; extra = c~substr(b, h - b)~strip; where = ""; if extra \== "" then do; if extra~word(1) \== "AND" then call as400Escape "SQL0104", "'"extra~word(1)"' is not valid behind MATCHED."; where = " WHERE" extra~subWord(2); end
    action = c~substr(h + 4)~strip; verb = action~left(6); if verb == "SIGNAL" then call as400Escape "SQL0084", "SIGNAL in MERGE is not modelled."; if none \== (verb == "INSERT") then call as400Escape "SQL0104", verb "is not valid behind WHEN" copies("NOT ", none)"MATCHED."; f~require(job, word("*UPD *DLT *ADD", ("UPDATE DELETE INSERT")~wordPos(verb))); sets = .array~new; list = ""
    if verb == "UPDATE" then do x over as400PartsOf(action~subWord(3)); q = as400SqlMasked(x)~pos("="); if q = 0 then call as400Escape "SQL0104", "SET column = value."; n = x~left(q - 1)~strip; self~merged(sets, n, x~substr(q + 1)~strip, f); end
    if verb == "INSERT" then do
      z = action~substr(7)~strip; cols = .array~new; if z~left(1) == "(" then do; x = self~namesIn(z); cols = x[1]; z = x[2]; end; else do x over fields; cols~append(x~name); end; if z~left(6) \== "VALUES" then call as400Escape "SQL0104", "INSERT (columns) VALUES (values)."; z = z~substr(7)~strip; if z~left(1) == "(" then z = z~substr(2, self~closing(as400SqlMasked(z), 1) - 2)
      v = as400PartsOf(z); if v~items \= cols~items then call as400Escape "SQL0117", "The number of values is not the number of columns."; do k = 1 to cols~items; self~merged(sets, cols[k], v[k]~strip, f); end
    end
    ask = .array~new; do x over sets; if x[2] \== .nil then do; ask~append(x[2] "AS ZQV" || (ask~items + 1)); x[3] = ask~items; end; end; list = ""; if ask~items > 0 then list = "," ask~makeString("L", ", ")
    if none then do r over runner~answer(job, "SELECT" sa".ZQS" || list "FROM" st || where)~rows
      k = r[1] + 0; if matched~hasIndex(k) | takenS~hasIndex(k) then iterate; takenS~put(k); new = .array~new; dft = f~sqlDefaults; g = 0
      do x over fields; g += 1; hit = .nil; do y over sets; if y[1] = g then hit = y; end; if hit \== .nil then new~append(self~mergedValue(hit, r, 1, x)); else if dft~hasIndex(x~name) then new~append(dft[x~name]); else if f~takesNull(x~name) then new~append(as400Null(x)); else call as400Escape "SQL0407", "Column" x~name "is NOT NULL and gets no value."; end; added~append(new)
    end
    else do r over runner~answer(job, "SELECT" ta".ZQI," sa".ZQS" || list both || where)~rows
      n = r[1] + 0; k = r[2] + 0; if seen~hasIndex(n k) then iterate; seen~put(n k); if out~hasIndex(n) then call as400Escape "SQL0788", "A record of" f~qualified "fits more than one record of the source."; if verb == "DELETE" then do; out[n] = "D"; iterate; end
      new = e[n][2]~section(1); do x over sets; new[x[1]] = self~mergedValue(x, r, 2, fields[x[1]]); end; out[n] = new
    end
  end
  return .array~of(e, out, added, name, fields[1]~name)
/* ---- the values that SQL gives to columns (v0.1-dev96).  INTEGER and SMALLINT have limits that the database does not know, and a DATE, TIME or TIMESTAMP has one
   form in the file.  A literal is looked at here; what is worked out goes through ZQ9_ASSIGN on its way ---- */
::method kindsOf private                   /* name -> I, S, J, L, T, Z, of the columns that need it */
  use strict arg f
  d = .directory~new; m = f~moments; do x over f~definition~fields; if x~type == "B" & x~decimals = 0 then d[x~name] = word("S I J", 1 + (x~digits > 4) + (x~digits > 9)); if m~hasIndex(x~name) then d[x~name] = m[x~name]; end; return d
::method forField private                  /* a value that a record gets without the database */
  use strict arg v, field, f
  k = ""; if field~type == "B" & field~decimals = 0 then k = word("S I J", 1 + (field~digits > 4) + (field~digits > 9)); if f \== .nil then if f~moments~hasIndex(field~name) then k = f~moments[field~name]
  if k == "" then return v; return as400Assigned(v, k, field~name)
::method given private                     /* one value, as it stands in a statement */
  use strict arg v, kind, name
  x = v~strip; if x == "" | wordPos(x, "NULL DEFAULT ?") > 0 | x~left(10) == "ZQ9_ASSIGN" | x~left(1) == ":" then return v; m = as400SqlMasked(x); if m~pos("SELECT ") > 0 then return v
  sign = ""; n = x; if "+-"~pos(n~left(1)) > 0 then n = n~substr(2)~strip
  if n~datatype("N") & n~verify("0123456789.") = 0 then do; if "LTZ"~pos(kind) > 0 then call as400Escape "SQL0408", "The value" x "is a number, and column" name "is a date or a time."; y = as400Assigned(x~space(0), kind, name); return " "y; end
  if x~left(1) == "'" & x~right(1) == "'" & m~verify("~") = 0 then do; t = x~substr(2, x~length - 2)~changeStr("''", "'"); y = as400Assigned(t, kind, name); if "ISJ"~pos(kind) > 0 then return " "y; return " "as400Quoted(y); end
  return " ZQ9_ASSIGN(" || x || ", '" || kind || "', '" || name || "')"
::method intoDates                         /* INSERT ... SELECT into a file with dates: its rows are worked out first */
  use strict arg text
  signal on syntax; if as400SqlMasked(text)~word(2) \== "INTO" then return .false; n = text~word(3); if n~pos("(") > 0 then n = n~left(n~pos("(") - 1); f = self~fileNamed(n); if \f~isA(.As400PhysicalFile) then return .false; if f~isView then return .false; return f~moments~items > 0
syntax: return .false
::method assigned
  use strict arg text
  verb = text~word(1); if verb == "UPDATE" | verb == "DELETE" | verb == "SELECT" | verb == "WITH" then text = self~dated(self~hidden(text)); masked = as400SqlMasked(text)
  if verb == "UPDATE" then do
    f = self~fileNamed(text~word(2)); if \f~isA(.As400PhysicalFile) then return text; if f~isView then return text; d = self~kindsOf(f); if d~items = 0 then return text
    s = as400SqlWordAt(masked, "SET"); if s = 0 then return text; w = as400SqlWordAt(masked, "WHERE", s); if w = 0 then w = text~length + 1; out = .array~new
    do x over as400PartsOf(text~substr(s + 3, w - s - 3)); q = as400SqlMasked(x)~pos("="); if q < 2 then return text; c = x~left(q - 1)~strip; c = c~substr(c~lastPos(".") + 1); if d~hasIndex(c) then x = x~left(q) || self~given(x~substr(q + 1), d[c], c); out~append(x); end
    return text~left(s + 2) out~makeString("L", ",")~strip("T") || copies(" ", w <= text~length) || text~substr(w)
  end
  if verb \== "INSERT" | masked~word(2) \== "INTO" then return text; p = masked~wordIndex(3); e = masked~verify(self~SIGNS, "N", p); if e = 0 then return text; f = self~fileNamed(masked~substr(p, e - p)); if \f~isA(.As400PhysicalFile) then return text; if f~isView then return text
  d = self~kindsOf(f); if d~items = 0 then return text; names = .array~new; rest = text~substr(e); o = rest~verify(" "); if rest~substr(o, 1) == "(" then do; if wordPos(rest~substr(o + 1)~word(1), "SELECT WITH") > 0 then return text; z = self~closing(as400SqlMasked(rest), o); do n over as400PartsOf(rest~substr(o + 1, z - o - 1)); n = n~strip; names~append(n~substr(n~lastPos(".") + 1)); end; e += z; rest = rest~substr(z + 1); end
  else do x over f~definition~fields; names~append(x~name); end
  if rest~word(1)~left(6) \== "VALUES" then return text; at = rest~pos("VALUES") + 6; lines = .array~new
  do t over as400PartsOf(rest~substr(at)); t = t~strip; if t~left(1) \== "(" | t~right(1) \== ")" then return text; l = .array~new; i = 0; do v over as400PartsOf(t~substr(2, t~length - 2)); i += 1; if i <= names~items then if d~hasIndex(names[i]) then v = self~given(v, d[names[i]], names[i]); l~append(v); end; lines~append("("l~makeString("L", ",")~strip")"); end
  return text~left(e - 1) || rest~left(at - 1) lines~makeString("L", ", ")
/* ---- a date beside a text in another form: D = '01/31/2027', T BETWEEN '8.00' AND '12.00', Z > '2027-01-31-08.00.00'; a date beside a timestamp; and date - date ---- */
::method dated private
  use strict arg text
  text = self~oneDay(text); c = self~dateNames(text); known = c \== .nil; if known then known = c[1]~items > 0; if \known then c = .array~of(.directory~new, .set~new, .directory~new)
  if text~pos("-") > 0 then if known | text~pos("CURRENT ") > 0 | text~pos("ZQ9_") > 0 then text = self~differences(text, c); if \known then return text
  masked = as400SqlMasked(text); i = 1; if text~word(1) == "UPDATE" then do; i = as400SqlWordAt(masked, "WHERE"); if i = 0 then return text; end
  do forever
    masked = as400SqlMasked(text); if i > masked~length then return text; if self~SIGNS~pos(masked~subChar(i)) = 0 then do; i += 1; iterate; end
    e = masked~verify(self~SIGNS, "N", i); if e = 0 then e = masked~length + 1; w = masked~substr(i, e - i); b = masked~left(i - 1)~strip("T"); first = i; i = e; n = w~substr(w~lastPos(".") + 1); k = self~nameKind(w, c); if k == "" & w~left(4) == "ZQ9_" & masked~substr(e, 1) == "(" then do; z = self~closing(masked, e); k = self~kindOfDate(text~substr(first, z - first + 1), c); if k \== "" & "=<>"~pos(masked~substr(z + 1)~strip~left(1)) > 0 then do; e = z + 1; i = e; end; else k = ""; end; if k == "" then iterate; rest = masked~substr(e)~strip("L")
    if b~right(1) \== "" & "=<>"~pos(b~right(1)) > 0 then do; z = b~length; do while z > 0; if "=<> "~pos(b~subChar(z)) = 0 then leave; z -= 1; end; if z > 0 then if b~subChar(z) == "~" then do; a = self~quoteBefore(masked, z); if a > 0 then do; new = self~moment(text~substr(a, z - a + 1), k, n); text = text~left(a - 1) || new || text~substr(z + 1); i += new~length - (z - a + 1); end; end; iterate; end      /* '...' = D */
    not = rest~word(1) == "NOT"; if not then rest = rest~substr(4)~strip("L"); at = masked~length - rest~length + 1
    select
      when "=<>"~pos(rest~left(1)) > 0 & rest \== "" then do
        at = at + rest~verify("=<>") - 1; text = self~momentAt(text, at, k, n); m = as400SqlMasked(text); z = self~operandAhead(m, at); if z = 0 then iterate; q = m~verify(" ", "N", at); k2 = self~kindOfDate(text~substr(q, z - q + 1), c)
        if k == "L" & k2 == "Z" then do; new = "ZQ9_TIMESTAMP(" || text~substr(first, e - first) || ", '00:00:00')"; text = text~left(first - 1) || new || text~substr(e); i += new~length - (e - first); end      /* a date is its first moment (v0.1-dev97) */
        if k == "Z" & k2 == "L" then text = text~left(q - 1) || "ZQ9_TIMESTAMP(" || text~substr(q, z - q + 1) || ", '00:00:00')" || text~substr(z + 1)
      end
      when rest~word(1) == "BETWEEN" then do; text = self~momentAt(text, at + 7, k, n); m = as400SqlMasked(text); a = as400SqlWordAt(m~substr(at), "AND"); if a = 0 then a = m~pos(" AND ", at) + 1; else a = a + at - 1; if a > 1 then text = self~momentAt(text, a + 3, k, n); end
      when rest~word(1) == "IN" | rest~left(3) == "IN(" then do; o = masked~pos("(", at); z = self~closing(masked, o); inner = text~substr(o + 1, z - o - 1); if inner~strip~word(1) \== "SELECT" then do; l = .array~new; do x over as400PartsOf(inner); x = x~strip; if x~left(1) == "'" then x = self~moment(x, k, n); l~append(x); end; text = text~left(o) || l~makeString("L", ", ") || text~substr(z); end; end
      otherwise nop
    end
  end
::method oneDay private                    /* CURRENT DATE within a function: its value, for the database gave the columns of such a list in another order (v0.1-dev97) */
  use strict arg text
  if text~pos("CURRENT ") = 0 then return text; at = 1
  do forever
    m = as400SqlMasked(text); p = m~pos("CURRENT ", at); if p = 0 then return text; at = p + 8; w = m~substr(p + 8)~word(1); w = w~left(4); if w \== "DATE" & w \== "TIME" then iterate; if p > 1 then if self~SIGNS~pos(m~subChar(p - 1)) > 0 then iterate; if p + 12 <= m~length then if self~SIGNS~pos(m~subChar(p + 12)) > 0 then iterate
    o = p - 1; d = 0; do while o > 0; x = m~subChar(o); if x == ")" then d += 1; if x == "(" then do; if d = 0 then leave; d -= 1; end; o -= 1; end; if o < 2 then iterate; f = o; do while f > 1; if self~SIGNS~pos(m~subChar(f - 1)) = 0 then leave; f -= 1; end; if m~substr(f, 4) \== "ZQ9_" then iterate
    new = date("I"); if w == "TIME" then new = time(); new = "ZQ9_"w"('"new"')"; text = text~left(p - 1) || new || text~substr(p + 12); at = p + new~length
  end
::method dateNames private                 /* the columns of a statement that are dates: .Array(name -> L, T, Z; names that are not so everywhere; file or alias -> its dates), or .nil */
  use strict arg text
  masked = as400SqlMasked(text); l = .array~new; signal on syntax; self~tables(text, .nil, l); if text~word(1) == "UPDATE" then l~append(text~word(2)); kinds = .directory~new; other = .set~new; by = .directory~new
  do w over l; if wordPos(w~left(5), "SYSCA SYSIB QSYS2") > 0 then iterate; f = self~fileNamed(w); if \f~isA(.As400PhysicalFile) then iterate; if f~isA(.As400SqlView) then iterate; m = f~moments; do a over self~aliases(masked, w); by[a] = m; end; do x over f~definition~fields; if m~hasIndex(x~name) then do; if kinds~hasIndex(x~name) then if kinds[x~name] \== m[x~name] then other~put(x~name); kinds[x~name] = m[x~name]; end; else other~put(x~name); end; end
  return .array~of(kinds, other, by)
syntax: return .nil
::method nameKind private                  /* "": no date; "?": in one file and not in the other */
  use strict arg w, c
  n = w~substr(w~lastPos(".") + 1); if \c[1]~hasIndex(n) then return ""; if \c[2]~hasIndex(n) then return c[1][n]; q = w~left(max(0, w~lastPos(".") - 1)); q = q~substr(max(q~lastPos("/"), q~lastPos(".")) + 1); if \c[3]~hasIndex(q) then return "?"; if \c[3][q]~hasIndex(n) then return ""; return c[3][q][n]
::method kindOfDate private                /* of an operand: L, T, Z, "~" for a text in quotes, "" */
  use strict arg x, c
  x = x~strip; if x == "" then return ""; if x == "CURRENT DATE" then return "L"; if x == "CURRENT TIME" then return "T"; if x~left(1) == "'" then return "~"; m = as400SqlMasked(x); if m~verify(self~SIGNS) = 0 then return self~nameKind(m, c)
  o = m~pos("("); if o = 0 then return ""; f = m~left(o - 1)~strip; if self~closing(m, o) \= m~length then return ""; a = as400PartsOf(x~substr(o + 1, x~length - o - 1)); if f == "" then return self~kindOfDate(a[1], c)
  if wordPos(f, "ZQ9_DATE ZQ9_LAST_DAY ZQ9_ADD_MONTHS") > 0 then return "L"; if f == "ZQ9_TIME" then return "T"; if f == "ZQ9_NOW" | f == "ZQ9_TIMESTAMP" then return "Z"; if f == "ZQ9_CAST" & a~items > 1 then do; k = wordPos(a[2]~strip~strip("B", "'"), "DATE TIME TIMESTAMP"); if k = 0 then return ""; return "LTZ"~subChar(k); end
  if wordPos(f, "ZQ9_DATEADD MAX MIN COALESCE ZQ9_MAX ZQ9_MIN NULLIF") > 0 then return self~kindOfDate(a[1], c); return ""
::method differences private               /* a - b -> ZQ9_DIFF(a, b, 'L') */
  use strict arg text, c
  at = 1
  do forever
    m = as400SqlMasked(text); p = m~pos("-", at); if p = 0 then return text; at = p + 1; s = self~operandBehind(m, p - 1); if s = 0 then iterate; z = self~operandAhead(m, p + 1); if z = 0 then iterate; l = text~substr(s, p - s)~strip; r = text~substr(p + 1, z - p)~strip; k = self~kindOfDate(l, c); k2 = self~kindOfDate(r, c)
    if k == "" | k2 == "" | k == "?" | k2 == "?" | k == "~" & k2 == "~" then iterate; if k == "~" then do; l = self~moment(l, k2, "-"); k = k2; end; if k2 == "~" then do; r = self~moment(r, k, "-"); k2 = k; end; if k \== k2 then do; if k == "T" | k2 == "T" then iterate; k = "Z"; end
    new = "ZQ9_DIFF(" || l || ", " || r || ", '" || k || "')"; text = text~left(s - 1) || new || text~substr(z + 1); at = s + new~length
  end
::method operandBehind private                    /* where the operand begins that ends at or before a place; 0: none */
  use strict arg m, e
  do while e > 0; if m~subChar(e) \== " " then leave; e -= 1; end; if e < 1 then return 0; x = m~subChar(e); if x == "~" then return self~quoteBefore(m, e); if m~left(e)~right(12) == "CURRENT DATE" | m~left(e)~right(12) == "CURRENT TIME" then return e - 11; s = e
  if x == ")" then do; d = 0; do while s > 0; y = m~subChar(s); if y == ")" then d += 1; if y == "(" then do; d -= 1; if d = 0 then leave; end; s -= 1; end; if s < 1 then return 0; do while s > 1; if self~SIGNS~pos(m~subChar(s - 1)) = 0 then leave; s -= 1; end; return s; end
  do while s > 0; if self~SIGNS~pos(m~subChar(s)) = 0 then leave; s -= 1; end; if s = e then return 0; return s + 1
::method operandAhead private                     /* where the operand ends that begins at or behind a place; 0: none */
  use strict arg m, e
  q = m~verify(" ", "N", e); if q = 0 | e > m~length then return 0; if m~subChar(q) == "~" then do; z = m~verify("~", "N", q); if z = 0 then return m~length; return z - 1; end; if m~substr(q, 12) == "CURRENT DATE" | m~substr(q, 12) == "CURRENT TIME" then return q + 11
  z = q; if m~subChar(q) \== "(" then do; z = m~verify(self~SIGNS, "N", q); if z = 0 then return m~length; if z = q then return 0; end; if m~substr(z, 1) == "(" then return self~closing(m, z); return z - 1
::method quoteBefore private               /* where the text begins that ends at a place */
  use strict arg masked, z
  a = z; do while a > 1; if masked~subChar(a - 1) \== "~" then leave; a -= 1; end; return a
::method momentAt private
  use strict arg text, at, kind, name
  m = as400SqlMasked(text); q = m~verify(" ", "N", at); if q = 0 then return text; if text~subChar(q) \== "'" then return text; z = m~verify("~", "N", q); if z = 0 then z = m~length + 1; z -= 1; return text~left(q - 1) || self~moment(text~substr(q, z - q + 1), kind, name) || text~substr(z + 1)
::method moment private
  use strict arg t, kind, name
  v = t~substr(2, t~length - 2)~changeStr("''", "'"); if kind == "?" then do; if v~length < 8 | v~verify("0123456789./:- AMPamp") > 0 then return t; do k over .array~of("L", "T", "Z"); if as400Assigned(v, k, name, .true) == "" then return t; end; call as400Escape "SQL0084", "Column" name "stands in several files, and is a date or a time in one of them: write it with the name of its file."; end; return as400Quoted(as400Assigned(v, kind, name))
::method aliases private                   /* the names under which a file stands in a statement */
  use strict arg masked, w
  out = .array~new; p = self~wordPlace(masked, w, 1)
  do while p > 0; k = self~nextWord(masked, p + w~length); if k[1] == "AS" then k = self~nextWord(masked, k[2] + 2); if k[1] == "" | wordPos(k[1], self~BEHIND) > 0 | masked~substr(p + w~length)~strip("L")~left(1) == "," then out~append(w~substr(max(w~lastPos("/"), w~lastPos(".")) + 1)); else out~append(k[1]); p = self~wordPlace(masked, w, p + 1); end; return out
::method wordPlace private
  use strict arg masked, w, from
  p = masked~pos(w, from); do while p > 0; a = masked~substr(p + w~length, 1); b = " "; if p > 1 then b = masked~subChar(p - 1); if (a == " " | self~SIGNS~pos(a) = 0) & self~SIGNS~pos(b) = 0 then return p; p = masked~pos(w, p + 1); end; return 0
::method numbered private
  use strict arg a
  rows = .array~new; i = 0; do r over a~rows; i += 1; l = .array~new; do k = 1 to a~columns~items; l~append(r[k]); end; l~append(i); rows~append(l); end; return rows
::method merged private                    /* one SET or one column of INSERT -> .Array(place of the field, its expression or .nil, number, the value when there is no expression) */
  use strict arg sets, name, v, f
  name = name~substr(name~lastPos(".") + 1); k = 0; i = 0; do x over f~definition~fields; i += 1; if x~name == name then k = i; end; if k = 0 then call as400Escape "SQL0206", "Column" name "is not in" f~qualified"."
  if v == "NULL" then sets~append(.array~of(k, .nil, 0, .nil)); else if v == "DEFAULT" then sets~append(.array~of(k, .nil, 0, f~sqlDefaults[name])); else sets~append(.array~of(k, v, 0, .nil))
::method mergedValue private
  use strict arg x, r, before, field
  v = x[4]; if x[2] \== .nil then v = r[x[3] + before]; if v == .nil then return as400Null(field); if field~type \== "A" & \v~datatype("N") then call as400Escape "SQL0408", "The value '"v"' is no number, and column" field~name "is one."; return self~forField(v, field, .nil)

/* ---- a file of QTEMP from an answer ---- */
::method free private
  expose job
  n = 1; do while job~temporary~find("ZQT"n, "*FILE") \== .nil; n += 1; end; return "ZQT"n
::method keep
  expose job made
  use strict arg columns, rows, about, names = (.array~new)
  if names~items > 0 & names~items \= columns~items then call as400Escape "SQL0158", "The names of" about":" names~items", and the query has" columns~items "columns."
  fields = .array~new; seen = .set~new; i = 0
  do c over columns
    i += 1; n = c~label(i); if names~items > 0 then n = names[i]; if n~datatype("W") then call as400Escape "SQL0153", "Column" i "of" about "has no name: AS gives it one."
    if n~length > 10 then call as400Escape "SQL0084", "The column" n "of" about": names of more than 10 characters are not modelled."; if seen~hasIndex(n) then call as400Escape "SQL0153", "The column" n "stands twice in" about"."; seen~put(n)
    d = .directory~new; d["NAME"] = n; d["ALWNULL"] = .true; d["DECIMALS"] = 0; wide = 1; part = 0; number = .true
    do r over rows; v = r[i]; if v == .nil then iterate; wide = max(wide, v~length); if \v~datatype("N") then number = .false; else do; q = v~pos("."); if q > 0 then part = max(part, v~length - q); end; end
    m = wordPos(c~typeName, "DATE TIME TIMESTAMP"); if m > 0 then do r over rows while m > 0; if r[i] == .nil then iterate; if as400Assigned(r[i], word("L T Z", m), n, .true) \== "" then m = 0; end
    if m > 0 then do; d["TYPE"] = word("L T Z", m); d["DIGITS"] = word("10 8 26", m); end      /* a date stays one in a file of QTEMP (v0.1-dev96) */
    else if wordPos(c~typeName, "SMALLINT INTEGER BIGINT") > 0 & number & part = 0 & wide <= 9 then do; d["TYPE"] = "B"; d["DIGITS"] = 9; end
    else if wordPos(c~typeName, "SMALLINT INTEGER BIGINT NUMERIC DECIMAL") > 0 & number then do; d["TYPE"] = "P"; d["DECIMALS"] = min(max(c~decimals, part), 31); d["DIGITS"] = 31; end
    else do; d["TYPE"] = "A"; d["DIGITS"] = min(32740, max(wide, 1)); d["VARLEN"] = c~typeName \== "CHAR"; if \d["VARLEN"] then d["DIGITS"] = max(wide, c~length); end
    fields~append(d)
  end
  f = .As400PhysicalFile~fromTable(self~free, fields, .array~new); job~temporary~add(f); made~append(f); f~createTable; all = .array~new; defined = f~definition~fields
  do r over rows; l = .array~new; do i = 1 to columns~items; v = r[i]; if v == .nil then v = as400Null(defined[i]); l~append(v); end; all~append(l); end
  if all~items > 0 then f~add(all); return f~name
::method kept private                      /* a query -> the file with its answer */
  expose job runner
  use strict arg query, about, names = (.array~new)
  a = runner~answer(job, query); return self~keep(a~columns, a~rows, about, names)
::method closing private
  use strict arg masked, from
  d = 0; do i = from to masked~length; if masked~subChar(i) == "(" then d += 1; if masked~subChar(i) == ")" then do; d -= 1; if d = 0 then return i; end; end
  call as400Escape "SQL0104", "A bracket has no end."
::method namesIn private                   /* (A, B) at the beginning of a text -> .Array of names; the rest */
  use strict arg t
  e = self~closing(as400SqlMasked(t), 1); n = .array~new; do x over as400PartsOf(t~substr(2, e - 2)); n~append(x~strip); end; return .array~of(n, t~substr(e + 1)~strip("L"))

/* ---- tables in a text: what stands behind FROM and JOIN and the commas between, also in subqueries ---- */
::method tables private                    /* other: .Directory of names -> new names, or .nil: then all files are gathered as LIB/NAME in found */
  use strict arg text, other, found = .nil
  masked = as400SqlMasked(text); out = .MutableBuffer~new; i = 1; expects = .false; from = .array~of(.false); d = 1
  do while i <= masked~length
    c = masked~subChar(i)
    if self~SIGNS~pos(c) = 0 then do; if c == "(" then do; d += 1; from[d] = .false; expects = .false; end; else if c == ")" then d = max(1, d - 1); else if c == "," then expects = from[d]; out~append(text~subChar(i)); i += 1; iterate; end
    e = masked~verify(self~SIGNS, "N", i); if e = 0 then e = masked~length + 1; w = masked~substr(i, e - i); new = text~substr(i, e - i)
    if expects then do
      if found \== .nil then if \found~hasItem(w) then found~append(w)
      if other \== .nil then if other~hasIndex(w) then do
        n = masked~substr(e)~strip("L")~word(1); q = n~verify(self~SIGNS); if q > 0 then n = n~left(q - 1); new = "QTEMP/"other[w]; if other[w]~pos("/") > 0 then new = other[w]; if n == "" | wordPos(n, self~BEHIND) > 0 then new = new w~substr(max(w~lastPos("/"), w~lastPos(".")) + 1); end
    end
    expects = wordPos(w, "FROM JOIN") > 0; if w == "FROM" then from[d] = .true; else if wordPos(w, "WHERE GROUP ORDER HAVING UNION EXCEPT INTERSECT SELECT SET") > 0 then from[d] = .false
    out~append(new); i = e
  end
  return out~string
::method reads private                     /* does the text read a table of this name? */
  use strict arg text, name
  l = .array~new; self~tables(text, .nil, l); return l~hasItem(name)

/* ---- views of SQL and logical files: their records become a file of QTEMP (v0.1-dev89) ---- */
::method views private
  expose job runner
  use strict arg text
  l = .array~new; self~tables(text, .nil, l); d = .directory~new
  do w over l
    if wordPos(w~left(6), "SYSCAT SYSIBM") > 0 then iterate; f = self~fileNamed(w); if \f~isView then iterate; f~library~require(job, "*USE"); f~require(job, "*OBJOPR *READ")
    if f~isA(.As400SqlView) then do; a = runner~answer(job, f~sql); d[w] = self~keep(a~columns, a~rows, f~qualified, f~names); iterate; end
    if f~several then call as400Escape "SQL7001", f~qualified "is a logical file with several formats; SQL takes one with one format."; job~system~locks~need(job, f, "*SHRRD")
    c = .array~new; do x over f~definition~fields; c~append(.As400SqlColumn~forField(x, f)); end; rows = .array~new; do r over f~rows; k = .array~new; do v over r; if as400IsNull(v) then k~append(.nil); else k~append(v); end; rows~append(k); end; d[w] = self~keep(c, rows, f~qualified)
  end
  if d~items = 0 then return text; return self~tables(text, d)
::method viewOf                            /* CREATE VIEW: -> .Array(the query with every file as LIB/NAME, the names of its columns, the files) */
  expose job runner
  use strict arg query, names, itself
  l = .array~new; self~tables(query, .nil, l); d = .directory~new; base = .array~new
  do w over l; if wordPos(w~left(6), "SYSCAT SYSIBM") > 0 then iterate; f = self~fileNamed(w); if f~library == job~temporary then call as400Escape "SQL0084", "A view over" f~qualified "is not modelled."; if f~qualified == itself then call as400Escape "SQL0104", "The view" itself "reads itself."; d[w] = f~qualified; if \base~hasItem(f~qualified) then base~append(f~qualified); end
  text = query; if d~items > 0 then text = self~tables(query, d); a = runner~answer(job, text); self~keep(a~columns, a~rows, itself, names); if names~items = 0 then do; i = 0; names = .array~new; do c over a~columns; i += 1; names~append(c~label(i)); end; end
  return .array~of(text, names, base)

/* ---- a subquery that the database cannot do and that needs nothing of the query around it is worked out first (v0.1-dev88):
   one value is written in its place, the rest is a file of QTEMP.  One that does need the outer query stays, and the database says what it cannot ---- */
::method inner private
  expose job runner made
  use strict arg text
  from = 1
  do forever
    masked = as400SqlMasked(text); p = 0
    do i = from to masked~length; if masked~subChar(i) \== "(" then iterate; w = masked~substr(i + 1)~strip("L"); if w~left(7) \== "SELECT " & w~left(5) \== "WITH " then iterate; b = masked~left(i - 1)~strip("T"); if wordPos(b~word(max(1, b~words)), "FROM JOIN TABLE") > 0 | b == "" then do; i = self~closing(masked, i); iterate; end; if b~right(1) == "," then if self~inFrom(b) then do; i = self~closing(masked, i); iterate; end; p = i; leave; end
    if p = 0 then return text; e = self~closing(masked, p); from = e + 1; query = text~substr(p + 1, e - p - 1)~strip
    before = masked~left(p - 1)~strip("T"); exists = before~word(before~words) == "EXISTS"; new = self~innerAnswer(query, exists); if new == .nil then iterate
    if exists then do; b = before~length - 5; text = text~left(b - 1)new || text~substr(e + 1); from = b + new~length; iterate; end
    text = text~left(p)new || text~substr(e); from = p + new~length + 2
  end
::method innerAnswer private               /* -> what stands in the brackets instead, or .nil: as it is */
  expose job runner made
  use strict arg query, exists
  have = made~items; signal on syntax; hard = query~word(1) == "WITH"; if \hard then hard = .As400SetQuery~new(query)~parts~items > 0
  if \hard then do; m = as400SqlMasked(query); w = as400SqlWordAt(m, "WHERE"); if w > 0 then hard = self~wordIn(m, "CASE", w) > 0; end
  if \hard then hard = self~steps(query) \== query; if \hard then return .nil
  a = runner~answer(job, query); if exists then return "(1 =" (a~rows~items > 0)")"
  n = .array~new; do i = 1 to a~columns~items; n~append("ZQI"i); end; file = self~keep(a~columns, a~rows, "the subquery", n); return "SELECT" n~makeString("L", ", ") "FROM QTEMP/"file
syntax:
  do while made~items > have; f = made~lastItem; l = job~temporary; if l~find(f~name, "*FILE") == f then l~remove(f); made~delete(made~last); end; return .nil

/* ---- what the database refused (v0.1-dev90): a subquery that needs the row around it, outside of the forms that the database has, and a CASE in the condition
   of a CASE.  The rows of FROM go into a file with the columns that are needed; each such subquery is asked once for each different set of values from its row,
   and its answer is one more column: the value, or 1, 0 and null for EXISTS, IN, ANY and ALL.  -> the new statement, or the same text ---- */
::method related
  expose job runner round
  use strict arg text
  if text~word(1) \== "SELECT" then return text; full = as400SqlMasked(text); masked = self~outside(full); f = as400SqlWordAt(masked, "FROM"); if f = 0 then return text
  stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET"); p = as400SqlWordAt(masked, x, f); if p > 0 & p < stop then stop = p; end
  from = text~substr(f, stop - f); if full~substr(f, stop - f)~pos("SELECT ") > 0 then return text; group = as400SqlWordAt(masked, "GROUP", f); seen = self~named(from); outer = seen[1]; order = seen[3]
  self~class~turn = self~class~turn // 999 + 1; round = self~class~turn; zx = "ZQX"round"_"; zr = "ZQR"round"_"; zj = "ZQJ"round"_"; lifts = .array~new; ask = .array~new; names = .directory~new; at = 1; new = text; m = full        /* each: query, its places, what it is, sign, column of the other side */
  do forever
    p = m~pos("(SELECT ", at); if p = 0 then leave; e = self~closing(m, p); query = new~substr(p + 1, e - p - 1)~strip; at = e; before = m~left(p - 1)~strip("T"); w = before~word(max(1, before~words)); kind = "VALUE"; sign = ""; start = p; left = ""
    select
      when w == "EXISTS" then do; kind = w; start = before~length - 5; end
      when wordPos(w, "IN ALL ANY SOME") > 0 then do
        kind = w; b = before~left(before~length - w~length)~strip("T"); if kind == "IN" then do; kind = "ANY"; sign = "="; if b~word(max(1, b~words)) == "NOT" then do; kind = "ALL"; sign = "<>"; b = b~left(b~length - 3)~strip("T"); end; end
        else do; i = b~length; do while i > 0; if "<>=!"~pos(b~subChar(i)) = 0 then leave; i -= 1; end; sign = b~substr(i + 1); b = b~left(i)~strip("T"); if sign == "" then iterate; if sign == "!=" then sign = "<>"; end
        start = as400SqlOperand(b); if start = 0 then iterate; left = new~substr(start, b~length - start + 1)~strip; if left == "" | as400SqlMasked(left)~pos("SELECT ") > 0 then iterate
      end
      otherwise nop
    end
    places = self~outerPlaces(query, outer)
    if kind == "VALUE" & places~items = 0 then do; g = runner~answer(job, query); if g~rows~items > 1 then call as400Escape "SQL0811", "A subquery that stands for one value gives" g~rows~items "rows."; v = .nil; if g~rows~items = 1 then v = g~rows[1][1]      /* it needs nothing outside: its value stands there (v0.1-dev93) */
      if v == .nil then stand = "(NULL)"; else if self~isNumber(g~columns[1]) then stand = word(v "("v")", 1 + (v < 0)); else stand = as400Quoted(v~strip("T")); new = new~left(p - 1) || stand || new~substr(e + 1); m = as400SqlMasked(new); at = p + stand~length; iterate; end
    n = zr || lifts~items; other = 0; if left \== "" then do; ask~append(left "AS" zx || ask~items); other = ask~items; end
    do x over places; if names[x[3]] == .nil then do; names[x[3]] = zj || ask~items; ask~append(x[3] "AS" names[x[3]]); end; x~append(names[x[3]]~substr(zj~length + 1) + 1); end
    lifts~append(.array~of(query, places, kind, sign, other)); stand = n; if kind \== "VALUE" then stand = "("n "= 1)"; else if group > 0 & (p < as400SqlWordAt(self~outside(m), "FROM") | p > as400SqlWordAt(self~outside(m), "GROUP")) then if \self~inSum(m, p) then stand = "MAX("n")"
    new = new~left(start - 1) || stand || new~substr(e + 1); m = as400SqlMasked(new); at = start + stand~length
  end
  if lifts~items = 0 & new \== text then return new
  if lifts~items = 0 then do                 /* CASE in the condition of a CASE: the one within becomes a column */
    at = 1; if full~substr(1, max(1, f))~pos("(SELECT ") > 0 then return text
    do forever
      p = self~wordIn(m, "CASE", at); if p = 0 then leave; if p > as400SqlWordAt(self~outside(m), "FROM") then leave; e = self~caseEnd(m, p); c = self~wordIn(m, "CASE", p + 4); if c = 0 | c > e then do; at = e; iterate; end
      do forever; q = self~wordIn(m, "CASE", c + 4); if q = 0 | q > self~caseEnd(m, c) then leave; c = q; end
      z = self~caseEnd(m, c); if m~substr(c, z - c + 1)~pos(zx) > 0 then do; at = e; iterate; end       /* that one in the next round */
      ask~append(new~substr(c, z - c + 1) "AS" zx || ask~items); new = new~left(c - 1) || zx || (ask~items - 1) || new~substr(z + 1); m = as400SqlMasked(new); at = p
    end
    if ask~items = 0 then return text
  end
  if ask~items = 0 then ask~append("1 AS" zx"0")
  /* the rest of the statement over the columns of the file */
  masked = self~outside(m); f = as400SqlWordAt(masked, "FROM"); stop = f + from~length; head = new~left(f - 1); tail = new~substr(stop); how = "SELECT"; list = head~subWord(2); if wordPos(list~word(1), "DISTINCT ALL") > 0 then do; how = how list~word(1); list = list~subWord(2); end
  labels = .set~new; items = self~itemsOver(list, outer, order, names, ask, labels)
  mt = self~outside(as400SqlMasked(tail)); o = as400SqlWordAt(mt, "ORDER"); if o = 0 then o = tail~length + 1; rest = self~overOuter(tail~left(o - 1), outer, names, ask, .set~new) || self~overOuter(tail~substr(o), outer, names, ask, labels)
  first = ""; if stop - 1 < text~length then first = self~alone(tail); query = "SELECT" ask~makeString("L", ", ") from; if first \== "" then query = query "WHERE" first
  a = runner~answer(job, query); columns = a~columns~copy; rows = .array~new; do r over a~rows; l = .array~new; do i = 1 to ask~items; l[i] = r[i]; end; rows~append(l); end; wide = ask~items
  do i = 1 to ask~items; columns[i] = .As400SqlColumn~new(ask[i]~word(ask[i]~words), columns[i]~typeName, columns[i]~length, columns[i]~decimals); end; k = 0
  do x over lifts
    known = .directory~new; column = .nil
    do r over rows
      key = "K"; do y over x[2]; v = r[y[4]]; if v == .nil then key = key"N;"; else key = key || v~length":"v; end
      if known[key] == .nil then do
        q = self~withRow(x[1], x[2], r, a~columns)
        g = runner~answer(job, q); known[key] = g; if column == .nil then column = g~columns[1]; else if g~rows~items > 0 then column = g~columns[1]
      end
      g = known[key]; r[wide + k + 1] = .nil
      select
        when x[3] == "EXISTS" then r[wide + k + 1] = g~rows~items > 0
        when x[3] == "VALUE" then do; if g~rows~items > 1 then call as400Escape "SQL0811", "A subquery that stands for one value gives" g~rows~items "rows."; if g~rows~items = 1 then r[wide + k + 1] = g~rows[1][1]; end
        otherwise r[wide + k + 1] = self~compared(r[x[5]], x[4], x[3] == "ALL", g~rows, self~isNumber(a~columns[x[5]]) & self~isNumber(g~columns[1]))
      end
    end
    if x[3] \== "VALUE" | column == .nil then columns~append(.As400SqlColumn~new(zr || k, "INTEGER", 10)); else columns~append(.As400SqlColumn~new(zr || k, column~typeName, column~length, column~decimals)); k += 1
  end
  return how items~makeString("L", ", ") "FROM QTEMP/"self~keep(columns, rows, "the query") rest
::method stars                             /* SELECT A.*, B.K ... ORDER BY ID: the columns of A are written out, so that ORDER BY finds ID among them */
  use strict arg text
  signal on syntax; m = as400SqlMasked(text); f = as400SqlWordAt(m, "FROM"); if m~word(1) \== "SELECT" | f = 0 then return text; stop = m~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "UNION", "EXCEPT", "INTERSECT"); p = as400SqlWordAt(m, x, f); if p > 0 & p < stop then stop = p; end
  if m~substr(f, stop - f)~pos("(") > 0 then return text; tables = self~named(text~substr(f, stop - f))[1]; list = text~left(f - 1)~subWord(2); how = "SELECT"; if wordPos(list~word(1), "DISTINCT ALL") > 0 then do; how = how list~word(1); list = list~subWord(2); end; out = .array~new
  do x over as400PartsOf(list); x = x~strip; a = ""; if x~right(2) == ".*" then a = x~left(x~length - 2); if a == "" | tables[a] == .nil then do; out~append(x); iterate; end; do c over tables[a]; out~append(a"."c); end; end
  return how out~makeString("L", ", ") text~substr(f)
syntax: return text                        /* what is wrong with it is said where the query is done */
/* In a query with GROUP BY or a sum, NoSQLServer up to v0.94-dev21 takes a name that no file has for NULL, or for a text with this name, without an error:
   the names in the sums, the terms of GROUP BY and the bare names of the list are looked at before (v0.1-dev91) */
::method namesKnown private
  use strict arg text
  masked = self~outside(as400SqlMasked(text)); f = as400SqlWordAt(masked, "FROM"); if f = 0 then return; group = as400SqlWordAt(masked, "GROUP", f); parts = .array~new; at = 1
  do forever
    p = 0; do w over self~FUNCTIONS; q = self~wordIn(masked, w, at); if q > 0 & (p = 0 | q < p) then if masked~substr(q + w~length)~strip("L")~left(1) == "(" then p = q; end; if p = 0 then leave; o = masked~pos("(", p); e = self~closing(masked, o); parts~append(masked~substr(o + 1, e - o - 1)); at = e; end
  if group = 0 & parts~items = 0 then return; stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET"); p = as400SqlWordAt(masked, x, f); if p > 0 & p < stop then stop = p; end
  if group > 0 then do
    e = masked~length + 1; do x over .array~of("ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET"); p = as400SqlWordAt(masked, x, group); if p > 0 & p < e then e = p; end; parts~append(masked~substr(group, e - group)~subWord(3))
    list = masked~left(f - 1)~subWord(2); if wordPos(list~word(1), "DISTINCT ALL") > 0 then list = list~subWord(2); do x over as400PartsOf(list); x = x~strip~word(1); if x \== "" & x~verify(self~SIGNS) = 0 then parts~append(x); end
  end
  tables = self~tablesKnown(text~substr(f, stop - f)); if tables == .nil then return
  do x over parts
    i = 1; do while i <= x~length
      if self~SIGNS~pos(x~subChar(i)) = 0 then do; i += 1; iterate; end; e = x~verify(self~SIGNS, "N", i); if e = 0 then e = x~length + 1; w = x~substr(i, e - i); host = x~left(i - 1)~right(1) == ":"; i = e
      if host | w~datatype("N") | w~left(1)~datatype("W") | x~substr(e)~strip("L")~left(1) == "(" | x~substr(e, 1) == "~" | wordPos(w, "DISTINCT CASE WHEN THEN ELSE END AND OR NOT NULL IS IN LIKE BETWEEN ESCAPE AS ASC DESC NULLS FIRST LAST ALL INT INTEGER BIGINT SMALLINT TINYINT DECIMAL NUMERIC DEC FLOAT REAL DOUBLE PRECISION CHAR CHARACTER VARCHAR VARYING NCHAR NVARCHAR DATE TIME TIMESTAMP DATETIME DATETIME2 SMALLDATETIME MONEY BIT MAX MIN TRUE FALSE CURRENT_DATE CURRENT_TIME CURRENT_TIMESTAMP CURRENT USER SESSION_USER SYSTEM_USER CONCAT FROM FOR BOTH LEADING TRAILING YEAR YEARS QUARTER MONTH MONTHS WEEK DAY DAYS HOUR HOURS MINUTE MINUTES SECOND SECONDS MILLISECOND MICROSECOND MICROSECONDS NANOSECOND WEEKDAY DAYOFYEAR ISO_WEEK YY YYYY QQ Q MM M DY Y DD D WK WW DW W HH MI N SS S MS MCS NS COLLATE WITHIN GROUP ORDER BY") > 0 | w~pos("/") > 0 then iterate
      p = w~lastPos("."); if p = 0 then do; hit = .false; do a over tables~allIndexes; if tables[a]~hasItem(w) then hit = .true; end; end; else do; a = w~left(p - 1); a = a~substr(a~lastPos(".") + 1); hit = .true; if tables[a] \== .nil then hit = tables[a]~hasItem(w~substr(p + 1)); end
      if \hit then call as400Escape "SQL0206", "Column" w "is not in the files of the statement."
    end
  end
::method tablesKnown private               /* .nil: not to be known here */
  use strict arg from
  signal on syntax; return self~named(from)[1]
syntax: return .nil
::method typed                             /* the columns of the tables of a FROM, each with the name of its table here, or .nil */
  use strict arg from
  signal on syntax; known = .array~new; masked = as400SqlMasked(from); l = .array~new; self~tables(from, .nil, l)
  do w over l; if wordPos(w~left(5), "SYSCA SYSIB QSYS2") > 0 then return .nil; f = self~fileNamed(w); if f~isView then return .nil; do x over f~definition~fields; c = .As400SqlColumn~forField(x, f); c~table = f~name; known~append(c); end; end; return known
syntax: return .nil
/* AVG of whole numbers is a whole number, its remainder is lost: IBM's page rbafzcolavg (v0.1-dev92) */
::method averages private
  use strict arg text
  from = 1; known = .nil
  do forever
    masked = self~outside(as400SqlMasked(text)); p = self~wordIn(masked, "AVG", from); if p = 0 then return text; from = p + 3; o = masked~pos("(", p); if o = 0 then return text; if masked~substr(p + 3, o - p - 3)~strip \== "" then iterate; e = self~closing(masked, o); if masked~left(p - 1)~strip("T")~right(8) == "ZQ9INT (" | masked~left(p - 1)~right(7) == "ZQ9INT(" then iterate
    if known == .nil then do; f = as400SqlWordAt(masked, "FROM"); if f = 0 then return text; stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET"); z = as400SqlWordAt(masked, x, f); if z > 0 & z < stop then stop = z; end; known = self~typed(text~substr(f, stop - f)); if known == .nil then return text; end
    if masked~substr(e + 1)~strip("L")~left(6) == "AS ZQS" then iterate         /* the second file of sums: its reader has the function around it */
    a = text~substr(o + 1, e - o - 1)~strip; if a~word(1) == "DISTINCT" then a = a~subWord(2); if \as400IsWhole(a, known) then iterate; text = text~left(p - 1) || "ZQ9INT(" || text~substr(p, e - p + 1) || ")" || text~substr(e + 1); from = e + 8
  end
::method isNumber private
  use strict arg c
  return wordPos(c~typeName, "SMALLINT INTEGER BIGINT NUMERIC DECIMAL FLOAT DOUBLE REAL DECFLOAT") > 0
::method compared private                  /* x sign ANY or ALL of the rows -> 1, 0, or .nil: unknown */
  use strict arg x, sign, all, rows, number
  numeric digits 63; unknown = .false
  do r over rows
    v = r[1]; if x == .nil | v == .nil then do; unknown = .true; iterate; end
    if number then c = (x > v) - (x < v); else do; l = max(x~length, v~length); c = (x~left(l) >> v~left(l)) - (x~left(l) << v~left(l)); end
    select case sign; when "=" then t = c = 0; when "<>" then t = c \= 0; when "<" then t = c < 0; when ">" then t = c > 0; when "<=" then t = c <= 0; when ">=" then t = c >= 0; otherwise call as400Escape "SQL0104", "'"sign"' is no sign of a comparison."; end
    if t \= all then return t
  end
  if unknown then return .nil; return all
::method inSum private                     /* does a place of a masked text stand in a sum? */
  use strict arg m, p
  d = 0; do i = p - 1 to 1 by -1; c = m~subChar(i); if c == ")" then d += 1; if c == "(" then do; if d > 0 then do; d -= 1; iterate; end; b = m~left(i - 1)~strip("T"); q = b~length; do while q > 0; if self~SIGNS~pos(b~subChar(q)) = 0 then leave; q -= 1; end; if self~FUNCTIONS~hasItem(b~substr(q + 1)) then return .true; end; end; return .false
::method caseEnd private                   /* the place of the last letter of the END of a CASE */
  use strict arg m, s
  d = 1; i = s + 4; do forever; c = self~wordIn(m, "CASE", i); x = self~wordIn(m, "END", i); if x = 0 then call as400Escape "SQL0104", "A CASE has no END."; if c > 0 & c < x then do; d += 1; i = c + 4; iterate; end; d -= 1; i = x + 3; if d = 0 then return x + 2; end
::method named private                     /* the tables of a text, at all its levels -> .Array(.Directory name -> names of columns, .Set of the places of these names, .Array of the names) */
  expose job runner
  use strict arg text
  masked = as400SqlMasked(text); i = 1; expects = .false; from = .array~of(.false); d = 1; out = .directory~new; spots = .set~new; order = .array~new
  do while i <= masked~length
    c = masked~subChar(i); if self~SIGNS~pos(c) = 0 then do; if c == "(" then do; d += 1; from[d] = .false; expects = .false; end; else if c == ")" then d = max(1, d - 1); else if c == "," then expects = from[d]; i += 1; iterate; end
    e = masked~verify(self~SIGNS, "N", i); if e = 0 then e = masked~length + 1; w = masked~substr(i, e - i)
    if expects then do
      spots~put(i); n = w~substr(max(w~lastPos("/"), w~lastPos(".")) + 1); k = self~nextWord(masked, e); if k[1] == "AS" then do; spots~put(k[2]); k = self~nextWord(masked, k[2] + 2); end; if k[1] \== "" & wordPos(k[1], self~BEHIND) = 0 then do; n = k[1]; spots~put(k[2]); end
      l = .array~new; if wordPos(w~left(5), "SYSCA SYSIB QSYS2") > 0 then do x over runner~answer(job, "SELECT * FROM" w)~columns; l~append(x~label(1)); end; else do x over self~fileNamed(w)~definition~fields; l~append(x~name); end; if out[n] == .nil then order~append(n); out[n] = l
    end
    expects = wordPos(w, "FROM JOIN") > 0; if w == "FROM" then from[d] = .true; else if wordPos(w, "WHERE GROUP ORDER HAVING UNION EXCEPT INTERSECT SELECT SET") > 0 then from[d] = .false; i = e
  end
  return .array~of(out, spots, order)
::method nextWord private                  /* -> .Array(the name behind a place or "", its place) */
  use strict arg masked, at
  p = masked~verify(" ", "N", at); if p = 0 | at > masked~length then return .array~of("", 0); e = masked~verify(self~SIGNS, "N", p); if e = 0 then e = masked~length + 1; return .array~of(masked~substr(p, e - p), p)
::method columnOf private                  /* a name -> ALIAS.NAME of the tables, or "" */
  use strict arg w, tables
  p = w~lastPos("."); n = w~substr(p + 1); if p > 0 then do; a = w~left(p - 1); a = a~substr(max(a~lastPos("."), a~lastPos("/")) + 1); if tables[a] == .nil then return ""; if tables[a]~hasItem(n) then return a"."n; return ""; end
  found = ""; do a over tables~allIndexes; if \tables[a]~hasItem(n) then iterate; if found \== "" then call as400Escape "SQL0203", "The column" n "is in more than one file."; found = a"."n; end; return found
::method outerPlaces private               /* the names in a subquery that belong to the query around it -> .Array of .Array(place, length, ALIAS.NAME) */
  use strict arg query, outer
  out = .array~new; seen = self~named(query); masked = as400SqlMasked(query); i = 1
  do while i <= masked~length
    if self~SIGNS~pos(masked~subChar(i)) = 0 then do; i += 1; iterate; end; e = masked~verify(self~SIGNS, "N", i); if e = 0 then e = masked~length + 1; w = masked~substr(i, e - i); at = i; i = e
    if seen[2]~hasIndex(at) | w~datatype("N") | masked~substr(e)~strip("L")~left(1) == "(" then iterate; b = masked~left(at - 1)~strip("T"); if b~word(max(1, b~words)) == "AS" then iterate
    if w~pos(".") = 0 then do; inside = .false; do a over seen[1]~allIndexes; if seen[1][a]~hasItem(w) then inside = .true; end; if inside then iterate; end
    else do; a = w~left(w~lastPos(".") - 1); if seen[1]~hasIndex(a~substr(max(a~lastPos("."), a~lastPos("/")) + 1)) then iterate; end
    c = self~columnOf(w, outer); if c \== "" then out~append(.array~of(at, w~length, c))
  end
  return out
::method overOuter private                 /* a text, outside of its subqueries, over the columns of the file; labels stay */
  expose round
  use strict arg text, outer, names, ask, labels
  masked = self~outside(as400SqlMasked(text)); out = ""; i = 1
  do while i <= text~length
    if self~SIGNS~pos(masked~subChar(i)) = 0 then do; out = out || text~subChar(i); i += 1; iterate; end; e = masked~verify(self~SIGNS, "N", i); if e = 0 then e = masked~length + 1; w = masked~substr(i, e - i); new = text~substr(i, e - i); i = e
    if \w~datatype("N") & \labels~hasIndex(w) & masked~substr(e)~strip("L")~left(1) \== "(" then do; c = self~columnOf(w, outer); if c \== "" then do; if names[c] == .nil then do; names[c] = "ZQJ"round"_"ask~items; ask~append(c "AS" names[c]); end; new = names[c]; end; end; out = out || new
  end
  return out
::method alone private                     /* the parts of WHERE between ANDs that need no subquery: fewer rows to ask for */
  use strict arg tail
  m = as400SqlMasked(tail); if m~word(1) \== "WHERE" then return ""; stop = m~length + 1; o = self~outside(m); do x over .array~of("GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET"); p = as400SqlWordAt(o, x, 1); if p > 0 & p < stop then stop = p; end
  c = tail~substr(6, stop - 6); m = m~substr(6, stop - 6); if as400SqlWordAt(m, "OR", 1) > 0 | self~wordIn(m, "CASE", 1) > 0 | self~wordIn(m, "BETWEEN", 1) > 0 then return ""; out = ""; at = 1
  do forever; p = as400SqlWordAt(m, "AND", at); z = p; if p = 0 then z = m~length + 1; x = c~substr(at, z - at)~strip; k = m~substr(at, z - at); if k~pos("ZQR") = 0 & k~pos("ZQX") = 0 & k~pos("SELECT ") = 0 & x \== "" then do; if out \== "" then out = out "AND "; out = out || x; end; if p = 0 then return out; at = p + 3; end

/* ---- FROM A X, LATERAL (SELECT ... X.ID ...) Q (v0.1-dev93): the rows on the left go into a file, and each gets the rows that the query gives for it ---- */
::method outerSum private                  /* SUM(X.N * B.K) of a subquery in WHERE, B being outside: the database gives no row at all, silently; so it is asked for each row (v0.1-dev97) */
  use strict arg text
  full = as400SqlMasked(text); if full~pos("(SELECT ") = 0 then return text; masked = self~outside(full); f = as400SqlWordAt(masked, "FROM"); if f = 0 then return text
  stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET"); p = as400SqlWordAt(masked, x, f); if p > 0 & p < stop then stop = p; end
  from = text~substr(f, stop - f); if full~substr(f, stop - f)~pos("SELECT ") > 0 then return text; signal on syntax; outer = self~named(from)[1]; at = stop
  do forever
    p = full~pos("(SELECT ", at); if p = 0 then return text; e = self~closing(full, p); at = e; q = text~substr(p + 1, e - p - 1); m = as400SqlMasked(q); do x over self~outerPlaces(q, outer); if self~inSum(m, x[1]) then return self~related(text); end
  end
syntax: return text
::method hidden private                    /* FROM E ... (SELECT ... FROM E X ... E.PAY): there E is the file outside, which gets a name of its own; the database took the row of X (v0.1-dev97) */
  use strict arg text
  full = as400SqlMasked(text); if full~pos("(SELECT ") = 0 then return text; masked = self~outside(full); f = as400SqlWordAt(masked, "FROM"); if text~word(1) == "UPDATE" then f = 1; if f = 0 then return text
  stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET", "SET"); p = as400SqlWordAt(masked, x, f); if p > 0 & p < stop then stop = p; end
  i = f; expects = .false
  do while i < stop
    c = masked~subChar(i); if self~SIGNS~pos(c) = 0 then do; if c == "," then expects = .true; if c \== " " & c \== "," then expects = .false; i += 1; iterate; end
    e = masked~verify(self~SIGNS, "N", i); if e = 0 then e = masked~length + 1; w = masked~substr(i, e - i); at = e; now = expects; expects = wordPos(w, "FROM JOIN UPDATE") > 0; i = e; if \now then iterate
    k = self~nextWord(masked, e); n = w~substr(max(w~lastPos("/"), w~lastPos(".")) + 1); if k[1] == "AS" then k = self~nextWord(masked, k[2] + 2); first = at - w~length; named = k[1] \== "" & k[2] < stop & wordPos(k[1], self~BEHIND) = 0
    if named then do; n = k[1]; first = k[2]; at = first + n~length; i = at; end      /* FROM F E ... (SELECT ... FROM E X ...): a name that is that of a file inside */
    spots = .array~new; own = .array~new; p = 1
    do forever       /* each subquery: does it read N under another name only, and speak of N? */
      p = full~pos("(SELECT ", p); if p = 0 then leave; z = self~closing(full, p); q = text~substr(p + 1, z - p - 1); m = full~substr(p + 1, z - p - 1); if self~reads(m, n) then do; signal on syntax name no; l = self~named(q)[1]; signal off syntax; if l~hasIndex(n) then own~append(.array~of(p, z)); else spots~append(p); end; p += 1
    end
    if spots~items = 0 then iterate; new = "ZQO"n; out = text; z = full~length
    do while z > 0
      p = full~lastPos(n".", z); if p = 0 then leave; z = p - 1; if p > 1 then if self~SIGNS~pos(full~subChar(p - 1)) > 0 then iterate; skip = .false; do x over own; if p > x[1] & p < x[2] then skip = .true; end; if skip then iterate
      if p >= first & p < at then iterate; out = out~left(p - 1) || new || out~substr(p + n~length); if p < at then do; at += new~length - n~length; first += new~length - n~length; end
    end
    if out == text then iterate; if named then return out~left(first - 1) || new || out~substr(at); return out~left(at - 1) new || out~substr(at)
  end
  return text
no: return text
::method lateral private
  expose job runner round
  use strict arg text
  masked = self~outside(as400SqlMasked(text)); if self~wordIn(masked, "LATERAL", 1) = 0 then return text; f = as400SqlWordAt(masked, "FROM"); if f = 0 then return text; p = as400SqlWordAt(masked, "LATERAL", f); if p = 0 then return text
  stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET"); q = as400SqlWordAt(masked, x, f); if q > 0 & q < stop then stop = q; end; if p > stop then return text
  how = self~beforeLateral(masked, p); from = text~substr(f, how[2] - f)~strip("T"); if as400SqlMasked(from)~pos("SELECT ") > 0 then do; new = self~brackets(text~left(how[2] - 1)); if new \== text~left(how[2] - 1) then return new || text~substr(how[2]); end
  seen = self~named(from); outer = seen[1]; order = seen[3]; self~class~turn = self~class~turn // 999 + 1; round = self~class~turn; zj = "ZQJ"round"_"; names = .directory~new; ask = .array~new; do a over order; do c over outer[a]; names[a"."c] = zj || ask~items; ask~append(a"."c "AS" zj || ask~items); end; end
  a = runner~answer(job, "SELECT" ask~makeString("L", ", ") from); columns = a~columns~copy; rows = .array~new; do r over a~rows; l = .array~new; do i = 1 to ask~items; l[i] = r[i]; end; rows~append(l); end; conditions = .array~new
  do forever
    o = masked~pos("(", p); if o = 0 then call as400Escape "SQL0104", "LATERAL (SELECT ...) NAME."; if masked~substr(p + 7, o - p - 7)~strip \== "" then call as400Escape "SQL0104", "LATERAL (SELECT ...) NAME."; e = self~closing(as400SqlMasked(text), o); query = text~substr(o + 1, e - o - 1)~strip; k = self~nextWord(masked, e + 1); if k[1] == "AS" then k = self~nextWord(masked, k[2] + 2); if k[1] == "" | wordPos(k[1], self~BEHIND) > 0 then call as400Escape "SQL0104", "LATERAL (SELECT ...) needs a name behind it."
    alias = k[1]; at = k[2] + alias~length; given = .array~new; if masked~substr(at)~strip("L")~left(1) == "(" then do; x = self~namesIn(text~substr(masked~pos("(", at))); given = x[1]; at = self~closing(masked, masked~pos("(", at)) + 1; end
    if how[1] == "LEFT" | how[1] == "JOIN" then do
      if masked~substr(at)~word(1) \== "ON" then call as400Escape "SQL0104", "JOIN LATERAL needs ON."; z = stop; do w over .array~of("JOIN", "INNER", "LEFT", "RIGHT", "FULL", "CROSS", "LATERAL"); q = as400SqlWordAt(masked, w, at); if q > 0 & q < z then z = q; end; q = self~commaAt(masked, at); if q > 0 & q < z then z = q
      b = masked~pos("ON", at) + 2; on = text~substr(b, z - b)~strip; at = z; if wordPos(on~space(0), "1=1 0=0") = 0 then if how[1] == "LEFT" then call as400Escape "SQL0084", "LEFT JOIN LATERAL is modelled with ON 1 = 1."; else conditions~append("("on")"); end
    places = self~outerPlaces(query, outer); do x over places; x~append(names[x[3]]~substr(zj~length + 1) + 1); end; known = .directory~new; more = .array~new; wide = columns~items; first = .nil
    do r over rows
      key = "K"; do y over places; v = r[y[4]]; if v == .nil then key = key"N;"; else key = key || v~length":"v; end; if known[key] == .nil then known[key] = runner~answer(job, self~withRow(query, places, r, columns)); g = known[key]; if first == .nil then first = g
      do x over g~rows; l = .array~new; do i = 1 to wide; l[i] = r[i]; end; do i = 1 to g~columns~items; l[wide + i] = x[i]; end; more~append(l); end; if g~rows~items = 0 & how[1] == "LEFT" then do; l = .array~new; do i = 1 to wide; l[i] = r[i]; end; do i = 1 to g~columns~items; l[wide + i] = .nil; end; more~append(l); end
    end
    if first == .nil then first = runner~answer(job, self~withRow(query, places, .array~new, columns)); rows = more; if given~items > 0 & given~items \= first~columns~items then call as400Escape "SQL0158", "The names of" alias":" given~items", and the query has" first~columns~items "columns."
    l = .array~new; i = 0; do c over first~columns; i += 1; n = c~label(i); if given~items > 0 then n = given[i]; if n~datatype("W") then call as400Escape "SQL0153", "Column" i "of" alias "has no name: AS gives it one."; l~append(n); names[alias"."n] = zj || ask~items; ask~append(n "AS" zj || ask~items); columns~append(c); end; outer[alias] = l; order~append(alias)
    if masked~substr(at, max(0, stop - at))~strip == "" then leave; p = as400SqlWordAt(masked, "LATERAL", at); if p = 0 | p > stop then call as400Escape "SQL0084", "A join behind LATERAL is not modelled: put LATERAL last."; how = self~beforeLateral(masked, p); if masked~substr(at, how[2] - at)~strip \== "" then call as400Escape "SQL0084", "A join behind LATERAL is not modelled: put LATERAL last."
  end
  do i = 1 to ask~items; columns[i] = .As400SqlColumn~new(zj || (i - 1), columns[i]~typeName, columns[i]~length, columns[i]~decimals); end; tail = text~substr(stop)
  if conditions~items > 0 then do; c = conditions~makeString("L", " AND "); if tail~word(1)~upper == "WHERE" then do; z = tail~length + 1; m = self~outside(as400SqlMasked(tail)); do x over .array~of("GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET"); q = as400SqlWordAt(m, x, 1); if q > 0 & q < z then z = q; end; tail = "WHERE" c "AND (" || tail~left(z - 1)~subWord(2)") "tail~substr(z); end; else tail = "WHERE" c tail; end
  head = text~left(f - 1); how = "SELECT"; list = head~subWord(2); if wordPos(list~word(1), "DISTINCT ALL") > 0 then do; how = how list~word(1); list = list~subWord(2); end; labels = .set~new; items = self~itemsOver(list, outer, order, names, ask, labels); mt = self~outside(as400SqlMasked(tail)); o = as400SqlWordAt(mt, "ORDER"); if o = 0 then o = tail~length + 1
  file = self~keep(columns, rows, "the query"); rest = self~overOuter(tail~left(o - 1), outer, names, ask, .set~new) || self~overOuter(tail~substr(o), outer, names, ask, labels); return how self~innerNamed(items~makeString("L", ", "), outer, names, file) "FROM QTEMP/"file self~innerNamed(rest, outer, names, file)
::method beforeLateral private             /* -> .Array("," or CROSS, JOIN, LEFT; the place where that begins) */
  use strict arg masked, p
  b = masked~left(p - 1)~strip("T"); if b~right(1) == "," then return .array~of(",", b~length); n = b~words; if b~word(n) \== "JOIN" then call as400Escape "SQL0104", "A comma or a JOIN stands before LATERAL."; w = ""; if n > 1 then w = b~word(n - 1)
  select; when w == "OUTER" & b~word(n - 2) == "LEFT" then return .array~of("LEFT", b~wordIndex(n - 2)); when w == "LEFT" then return .array~of("LEFT", b~wordIndex(n - 1)); when w == "CROSS" then return .array~of("CROSS", b~wordIndex(n - 1)); when w == "INNER" then return .array~of("JOIN", b~wordIndex(n - 1)); when wordPos(w, "OUTER RIGHT FULL EXCEPTION") > 0 then call as400Escape "SQL0084", w "JOIN LATERAL is not modelled."; otherwise return .array~of("JOIN", b~wordIndex(n)); end
::method commaAt private
  use strict arg m, at
  d = 0; do i = at to m~length; c = m~subChar(i); if c == "(" then d += 1; else if c == ")" then d -= 1; else if c == "," & d = 0 then return i; end; return 0
::method innerNamed private                /* the names of outer files within the subqueries of a text */
  use strict arg text, outer, names, file
  at = 1
  do forever
    m = as400SqlMasked(text); p = m~pos("(SELECT ", at); if p = 0 then return text; e = self~closing(m, p); q = text~substr(p + 1, e - p - 1)~strip; places = self~outerPlaces(q, outer)
    do i = places~items to 1 by -1; y = places[i]; q = q~left(y[1] - 1) || file"."names[y[3]] || q~substr(y[1] + y[2]); end; text = text~left(p) || q || text~substr(e); at = p + q~length + 1
  end
::method withRow private                   /* a subquery with the values of a row in place of the names that belong to it */
  use strict arg q, places, r, columns
  do i = places~items to 1 by -1; y = places[i]; v = r[y[4]]; number = self~isNumber(columns[y[4]]); if v == .nil then v = "(NULL)"; else if \number then v = as400Quoted(v~strip("T")); else if v < 0 then v = "("v")"; z = y[1] + y[2]
    u = as400SqlMasked(q~substr(z))~translate("  ", "()"); if u~subWord(1, 2) == "IS NULL" | u~subWord(1, 3) == "IS NOT NULL" then do; n = 2 + (u~word(2) == "NOT"); v = word("1=0 1=1", 1 + ((v == "(NULL)") \= (n = 3)))~changeStr("=", " = "); z += u~wordIndex(n) + 3; end; q = q~left(y[1] - 1) || v || q~substr(z); end
  return q

/* ---- window functions: F(x) OVER (PARTITION BY ... ORDER BY ...) (v0.1-dev92).  The rows of FROM and WHERE go into a file, with what stands in the windows; each window
   is worked out here and is one more column ---- */
::constant WINDOWED "ROW_NUMBER RANK DENSE_RANK NTILE LAG LEAD FIRST_VALUE LAST_VALUE SUM COUNT AVG MIN MAX"
::method windows private
  expose job runner round
  use strict arg text
  masked = self~outside(as400SqlMasked(text)); if self~wordIn(masked, "OVER", 1) = 0 then return text; f = as400SqlWordAt(masked, "FROM"); if f = 0 then return text
  stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET"); p = as400SqlWordAt(masked, x, f); if p > 0 & p < stop then stop = p; end; rest = masked~length + 1; do x over .array~of("ORDER", "FETCH", "LIMIT", "OFFSET"); p = as400SqlWordAt(masked, x, f); if p > 0 & p < rest then rest = p; end
  if as400SqlWordAt(masked, "GROUP", f) + as400SqlWordAt(masked, "HAVING", f) > 0 then call as400Escape "SQL0084", "A window function beside GROUP BY is not modelled: put the query with GROUP BY in brackets behind FROM."
  from = text~substr(f, stop - f); where = text~substr(stop, rest - stop); seen = self~named(from); outer = seen[1]; order = seen[3]
  self~class~turn = self~class~turn // 999 + 1; round = self~class~turn; zw = "ZQW"round"_"; zx = "ZQX"round"_"; ask = .array~new; names = .directory~new; done = .array~new
  head = self~eachWindow(text~left(f - 1), zw, zx, ask, done); tail = self~eachWindow(text~substr(rest), zw, zx, ask, done)
  how = "SELECT"; list = head~subWord(2); if wordPos(list~word(1), "DISTINCT ALL") > 0 then do; how = how list~word(1); list = list~subWord(2); end
  labels = .set~new; items = self~itemsOver(list, outer, order, names, ask, labels); tail = self~overOuter(tail, outer, names, ask, labels); if ask~items = 0 then ask~append("1 AS" zx || "0")
  a = runner~answer(job, "SELECT" ask~makeString("L", ", ") from where); columns = a~columns~copy; rows = .array~new; do r over a~rows; l = .array~new; do i = 1 to ask~items; l[i] = r[i]; end; rows~append(l); end
  do i = 1 to ask~items; columns[i] = .As400SqlColumn~new(ask[i]~word(ask[i]~words), columns[i]~typeName, columns[i]~length, columns[i]~decimals); end; k = 0
  do w over done; columns~append(self~oneWindow(w, rows, columns, zw || k)); k += 1; end
  return how items~makeString("L", ", ") "FROM QTEMP/"self~keep(columns, rows, "the query") tail
::method eachWindow private                /* each window of a text -> a name; what it is goes into done as .Directory */
  use strict arg text, zw, zx, ask, done
  do forever
    m = as400SqlMasked(text); o = self~wordIn(m, "OVER", 1); if o = 0 then return text; b = m~left(o - 1)~strip("T"); if b~right(1) \== ")" then call as400Escape "SQL0104", "A function with its brackets stands before OVER."
    d = 0; do i = b~length to 1 by -1; c = b~subChar(i); if c == ")" then d += 1; if c == "(" then do; d -= 1; if d = 0 then leave; end; end; if i < 1 then call as400Escape "SQL0104", "A bracket has no beginning."; s = b~left(i - 1)~strip("T")~length; z = s; do while z > 0; if self~SIGNS~pos(m~subChar(z)) = 0 then leave; z -= 1; end
    w = .directory~new; w["F"] = m~substr(z + 1, s - z); if wordPos(w["F"], self~WINDOWED) = 0 then call as400Escape "SQL0084", "The window function" w["F"] "is not modelled. There are:" self~WINDOWED"."
    args = .array~new; inside = text~substr(i + 1, b~length - i - 1)~strip; if inside \== "" then if inside~word(1) == "DISTINCT" then call as400Escape "SQL0084", "DISTINCT in a window function is not modelled."; else do x over as400PartsOf(inside); args~append(x~strip); end
    w["STAR"] = .false; w["ARGS"] = .array~new; do x over args; if x == "*" then do; w["STAR"] = .true; iterate; end; if w["ARGS"]~items = 1 & wordPos(w["F"], "LAG LEAD") > 0 & x~datatype("W") | w["F"] == "NTILE" then do; if \x~datatype("W") then call as400Escape "SQL0084", w["F"] "takes a whole number here."; w["ARGS"]~append(x + 0); iterate; end; ask~append(x "AS" zx || ask~items); w["ARGS"]~append(ask~items); end
    p = m~pos("(", o); if p = 0 then call as400Escape "SQL0104", "OVER needs brackets."; if m~substr(o + 4, p - o - 4)~strip \== "" then call as400Escape "SQL0104", "OVER needs brackets."; e = self~closing(m, p); spec = text~substr(p + 1, e - p - 1)~strip; u = as400SqlMasked(spec); w["BY"] = .array~new; w["ORDER"] = .array~new; w["FRAME"] = ""
    q = as400SqlWordAt(u, "ORDER"); g = as400SqlWordAt(u, "ROWS"); if g = 0 then g = as400SqlWordAt(u, "RANGE"); if g > 0 then do; w["FRAME"] = u~substr(g)~space; spec = spec~left(g - 1)~strip; end
    if u~subWord(1, 2) == "PARTITION BY" then do; y = spec; if q > 0 then y = spec~left(q - 1); do x over as400PartsOf(y~subWord(3)); ask~append(x~strip "AS" zx || ask~items); w["BY"]~append(ask~items); end; end; else if q \= 1 & spec \== "" then call as400Escape "SQL0104", "OVER (PARTITION BY ... ORDER BY ...)."
    if q > 0 then do x over as400PartsOf(spec~substr(q)~subWord(3)); x = x~strip; if wordPos("NULLS", as400SqlMasked(x)) > 0 then call as400Escape "SQL0084", "NULLS FIRST and NULLS LAST in a window are not modelled."; down = .false; t = x~word(x~words); if t == "ASC" | t == "DESC" then do; down = t == "DESC"; x = x~subWord(1, x~words - 1); end; ask~append(x "AS" zx || ask~items); w["ORDER"]~append(.array~of(ask~items, down)); end
    if w["ORDER"]~items = 0 & wordPos(w["F"], "RANK DENSE_RANK NTILE LAG LEAD") > 0 then call as400Escape "SQL0441", w["F"] "needs ORDER BY in its window."
    done~append(w); text = text~left(z) || zw || (done~items - 1) || text~substr(e + 1)
  end
::method oneWindow private                 /* a window is worked out: each row gets its value at the end -> the column */
  use strict arg w, rows, columns, name
  numeric digits 31; f = w["F"]; at = columns~items + 1; keys = .array~new; by = .array~new; do x over w["BY"]; keys~append(.array~of(x, .false, self~isNumber(columns[x]))); end; do x over w["ORDER"]; k = .array~of(x[1], x[2], self~isNumber(columns[x[1]])); keys~append(k); by~append(k); end
  sorted = rows~section(1); if keys~items > 0 then sorted~stableSortWith(.As400RowOrder~new(keys)); peer = .As400RowOrder~new(by); arg = 0; if w["ARGS"]~items > 0 & f \== "NTILE" then arg = w["ARGS"][1]; if arg = 0 & wordPos(f, "ROW_NUMBER RANK DENSE_RANK NTILE COUNT") = 0 then call as400Escape "SQL0440", f "needs a value in its brackets."; whole = .false; number = .false; if arg > 0 then do; whole = wordPos(columns[arg]~typeName, "SMALLINT INTEGER BIGINT") > 0; number = self~isNumber(columns[arg]); end
  from = 1
  do while from <= sorted~items
    g = self~partOf(sorted[from], w["BY"]); to = from; do while to < sorted~items; if self~partOf(sorted[to + 1], w["BY"]) \== g then leave; to += 1; end; n = to - from + 1
    first = .array~new; last = .array~new; dense = .array~new; k = 0; s = 1                   /* the rows with the same ORDER BY */
    do while s <= n; e = s; do while e < n; if peer~compare(sorted[from + s - 1], sorted[from + e]) \= 0 then leave; e += 1; end; k += 1; do i = s to e; first[i] = s; last[i] = e; dense[i] = k; end; s = e + 1; end
    frame = self~frameOf(w, n, first, last); sum = 0; count = 0; best = .nil; done = 0
    do i = 1 to n
      r = sorted[from + i - 1]; v = .nil
      select
        when f == "ROW_NUMBER" then v = i
        when f == "RANK" then v = first[i]
        when f == "DENSE_RANK" then v = dense[i]
        when f == "NTILE" then do; t = w["ARGS"][1]; if t < 1 then call as400Escape "SQL0441", "NTILE takes a number above zero."; q = n % t; o = n // t; if i <= o * (q + 1) then v = (i - 1) % (q + 1) + 1; else v = o + (i - 1 - o * (q + 1)) % q + 1; end
        when f == "LAG" | f == "LEAD" then do; o = 1; if w["ARGS"]~items > 1 then o = w["ARGS"][2]; if f == "LAG" then o = -o; if i + o >= 1 & i + o <= n then v = sorted[from + i + o - 1][arg]; else if w["ARGS"]~items > 2 then v = r[w["ARGS"][3]]; end
        otherwise
          low = max(1, frame[i][1]); high = min(n, frame[i][2])
          if f == "FIRST_VALUE" then do; if low <= high then v = sorted[from + low - 1][arg]; end
          else if f == "LAST_VALUE" then do; if low <= high then v = sorted[from + high - 1][arg]; end
          else do
            if low \= 1 | high < done then do; sum = 0; count = 0; best = .nil; done = low - 1; end
            do j = done + 1 to high; if arg = 0 then do; count += 1; iterate; end; x = sorted[from + j - 1][arg]; if x == .nil then iterate; count += 1
              if f == "SUM" | f == "AVG" then sum += x; else if best == .nil then best = x; else do; if number then c = sign(x - best); else do; c = 0; if x~strip("T") << best~strip("T") then c = -1; else if x~strip("T") >> best~strip("T") then c = 1; end; if f == "MIN" & c < 0 | f == "MAX" & c > 0 then best = x; end; end; done = high; if low \= 1 then done = n + 1
            select case f; when "COUNT" then v = count; when "SUM" then if count > 0 then v = sum; when "AVG" then if count > 0 then do; v = sum / count; if whole then v = trunc(v); end; otherwise v = best; end
          end
      end
      r[at] = v
    end
    from = to + 1
  end
  if wordPos(f, "ROW_NUMBER RANK DENSE_RANK NTILE") > 0 then return .As400SqlColumn~new(name, "BIGINT", 19); if f == "COUNT" then return .As400SqlColumn~new(name, "INTEGER", 10); c = columns[arg]; if f == "AVG" & \whole then return .As400SqlColumn~new(name, "DECIMAL", 31, 10); if f == "SUM" & \whole then return .As400SqlColumn~new(name, "DECIMAL", 31, c~decimals); return .As400SqlColumn~new(name, c~typeName, c~length, c~decimals)
::method frameOf private                   /* for each row of a part the first and the last row that count */
  use strict arg w, n, first, last
  out = .array~new; t = w["FRAME"]; if t == "" then do; do i = 1 to n; if w["ORDER"]~items = 0 then out[i] = .array~of(1, n); else out[i] = .array~of(1, last[i]); end; return out; end
  parse var t kind rest; if rest~word(1) == "BETWEEN" then do; p = as400SqlWordAt(rest, "AND"); if p = 0 then call as400Escape "SQL0104", "ROWS BETWEEN ... AND ..."; a = rest~substr(8, p - 8)~strip; b = rest~substr(p + 3)~strip; end; else do; a = rest; b = "CURRENT ROW"; end
  do i = 1 to n
    l = .array~of(0, 0); k = 0
    do x over .array~of(a, b); k += 1; parse var x y z
      select; when x == "UNBOUNDED PRECEDING" then l[k] = 1; when x == "UNBOUNDED FOLLOWING" then l[k] = n; when x == "CURRENT ROW" then do; l[k] = i; if kind == "RANGE" then if k = 1 then l[k] = first[i]; else l[k] = last[i]; end; when kind == "ROWS" & y~datatype("W") & z == "PRECEDING" then l[k] = i - y; when kind == "ROWS" & y~datatype("W") & z == "FOLLOWING" then l[k] = i + y; otherwise call as400Escape "SQL0084", "The frame" t "is not modelled."; end; end
    out[i] = l
  end
  return out
::method partOf private
  use strict arg r, by
  g = "G"; do i over by; v = r[i]; if v == .nil then g = g"N;"; else do; if v~datatype("N") then v = plainNumber(v); else v = v~strip("T"); g = g || v~length":"v; end; end; return g
::method itemsOver private                 /* the list of a SELECT over the columns of a file; its names go into labels */
  use strict arg list, outer, order, names, ask, labels
  items = .array~new
  do x over as400PartsOf(list)
    x = x~strip; if x == "*" | x~right(2) == ".*" then do; only = ""; if x \== "*" then do; only = x~left(x~length - 2); only = only~substr(max(only~lastPos("."), only~lastPos("/")) + 1); end
      do a over order; if only \== "" & only \== a then iterate; do c over outer[a]; items~append(self~overOuter(a"."c, outer, names, ask, .set~new) "AS" c); labels~put(c); end; end; iterate; end
    a = as400SqlWordAt(self~outside(as400SqlMasked(x)), "AS"); behind = ""; if a > 0 then do; behind = " " || x~substr(a); labels~put(x~substr(a + 2)~strip); x = x~left(a - 1)~strip; end
    if behind == "" & x~verify(self~SIGNS) = 0 & \x~datatype("N") then do; n = x~substr(x~lastPos(".") + 1); behind = " AS" n; labels~put(n); end; items~append(self~overOuter(x, outer, names, ask, .set~new) || behind)
  end
  return items

/* ---- WITH ---- */
::method with private
  expose job runner made
  use strict arg text
  text = text~subWord(2); if text~word(1) == "RECURSIVE" then text = text~subWord(2); known = .directory~new
  do forever
    e = text~verify(self~SIGNS); name = text~left(max(0, e - 1)); text = text~substr(max(e, 1))~strip("L"); names = .array~new; if name == "" then call as400Escape "SQL0104", "WITH name AS (query)."
    if text~left(1) == "(" then do; x = self~namesIn(text); names = x[1]; text = x[2]; end
    if text~left(2) \== "AS" then call as400Escape "SQL0104", "WITH" name "AS (query)."; text = text~substr(3)~strip("L"); if text~left(1) \== "(" then call as400Escape "SQL0104", "WITH" name "AS (query)."
    e = self~closing(as400SqlMasked(text), 1); query = self~tables(text~substr(2, e - 2)~strip, known); text = text~substr(e + 1)~strip("L")
    if self~reads(query, name) then known[name] = self~recursive(query, name, names); else known[name] = self~kept(query, name, names)
    if text~left(1) \== "," then leave; text = text~substr(2)~strip("L")
  end
  if text~word(1) \== "SELECT" then call as400Escape "SQL0104", "'"text~word(1)"' is not valid behind WITH; a SELECT is modelled there."; return self~tables(text, known)
::method recursive private                 /* first UNION ALL more: the rows of a round are what the next one reads */
  expose job runner made
  use strict arg query, name, names
  masked = as400SqlMasked(query); u = as400SqlWordAt(masked, "UNION"); if u = 0 then call as400Escape "SQL0345", name "reads itself without UNION ALL."; if masked~substr(u)~word(2) \== "ALL" then call as400Escape "SQL0345", name "reads itself without UNION ALL."
  first = query~left(u - 1)~strip; more = query~substr(u)~subWord(3); if self~reads(first, name) then call as400Escape "SQL0345", "The first part of" name "reads" name "itself."
  a = runner~answer(job, first); columns = a~columns; all = a~rows~copy; last = a~rows; if names~items = 0 then do i = 1 to columns~items; names~append(columns[i]~label(i)); end; n = 0
  do while last~items > 0
    n += 1; if n > self~class~rounds then call as400Escape "SQL0084", name "did not end in" self~class~rounds "rounds; that is all this machine gives it."
    d = .directory~new; d[name] = self~keep(columns, last, name, names); b = runner~answer(job, self~tables(more, d)); job~temporary~remove(made[made~last]); made~delete(made~last)
    if b~columns~items \= columns~items then call as400Escape "SQL0421", "The parts of" name "do not have the same number of columns."; last = b~rows; all~appendAll(last)
  end
  return self~keep(columns, all, name, names)

/* ---- FROM (SELECT ...) X ---- */
::method brackets private
  use strict arg text
  from = 1
  do forever
    masked = as400SqlMasked(text); p = 0
    do i = from to masked~length; if masked~subChar(i) \== "(" then iterate; if masked~substr(i + 1)~strip("L")~left(7) \== "SELECT " & masked~substr(i + 1)~strip("L")~left(6) \== "VALUES" then iterate; b = masked~left(i - 1)~strip("T"); w = b~word(max(1, b~words)); if wordPos(w, "FROM JOIN TABLE") > 0 then do; p = i; leave; end; if b~right(1) == "," then if self~inFrom(b) then do; p = i; leave; end; end
    if p = 0 then return text; e = self~closing(masked, p); start = p; if w == "TABLE" then start = masked~left(p - 1)~strip("T")~length - 4
    rest = text~substr(e + 1)~strip("L"); if rest~word(1) == "AS" then rest = rest~subWord(2); q = rest~verify(self~SIGNS); if q = 0 then q = rest~length + 1; name = rest~left(q - 1); rest = rest~substr(q)
    if name == "" | wordPos(name, self~BEHIND) > 0 then call as400Escape "SQL0104", "A SELECT in brackets behind FROM needs a name behind it."
    names = .array~new; if rest~strip("L")~left(1) == "(" then do; x = self~namesIn(rest~strip("L")); names = x[1]; rest = " " || x[2]; end
    query = text~substr(p + 1, e - p - 1)~strip; if query~left(6) == "VALUES" then do; l = .array~new; do x over as400PartsOf(query~substr(7)); x = x~strip; if x~left(1) == "(" then x = x~substr(2, x~length - 2); l~append("SELECT" x "FROM SYSIBM.SYSDUMMY1"); end; query = l~makeString("L", " UNION ALL "); end
    new = self~kept(query, name, names); text = text~left(start - 1)"QTEMP/"new name || rest; from = start + 1
  end
::method inFrom private                    /* is the end of this text in a FROM, at its own level of brackets? */
  use strict arg masked
  d = 0; i = masked~length
  do while i > 0
    c = masked~subChar(i); if c == ")" then d += 1; else if c == "(" then do; d -= 1; if d < 0 then return .false; end
    else if d = 0 & self~SIGNS~pos(c) > 0 then do; b = i; do while b > 1; if self~SIGNS~pos(masked~subChar(b - 1)) = 0 then leave; b -= 1; end; w = masked~substr(b, i - b + 1); if w == "FROM" then return .true; if wordPos(w, "SELECT WHERE GROUP ORDER HAVING VALUES SET BY") > 0 then return .false; i = b; end
    i -= 1
  end
  return .false

/* ---- files of several libraries: copies in QTEMP ---- */
::method oneLibrary private
  expose job made
  use strict arg text
  l = .array~new; self~tables(text, .nil, l); files = .array~new; home = .nil; several = .false
  do w over l
    w1 = w~translate("/", "."); if w1~pos("/") > 0 then parse var w1 lib "/" n; else do; lib = ""; n = w1; end; if wordPos(lib, "SYSCAT SYSIBM") > 0 then return text
    if lib == "" then lib = "*LIBL"; f = job~locate(n, "*FILE", lib); if \f~isA(.As400PhysicalFile) then return text; if f~isView then return text; if home == .nil then home = f~library; else if home \== f~library then several = .true; files~append(.array~of(w, f))
  end
  if \several then return text; d = .directory~new
  do x over files
    f = x[2]; if f~library == job~temporary then iterate; f~library~require(job, "*USE"); f~require(job, "*OBJOPR *READ"); job~system~locks~need(job, f, "*SHRRD")
    new = .As400PhysicalFile~new(self~free); t = f~state; new~restore(t); new~journal = ""; job~temporary~add(new); made~append(new); new~createTable; r = f~rows; if r~items > 0 then new~add(r); d[x[1]] = new~name
  end
  return self~tables(text, d)

/* ---- 'ab' and 'ab ' are equal for Db2, and so they are one group and one value of DISTINCT; the database keeps them apart.  Where a file really has such values in a
   VARCHAR column that the query names, the query reads a copy of it without the blanks at the end (v0.1-dev95) ---- */
::method blanks private
  expose job made runner
  use strict arg text
  masked = as400SqlMasked(text); if self~wordIn(masked, "GROUP", 1) + self~wordIn(masked, "DISTINCT", 1) = 0 then return text
  if masked~pos("|") + self~wordIn(masked, "CONCAT", 1) + self~wordIn(masked, "LENGTH", 1) > 0 then return text      /* there the blanks count */
  l = .array~new; self~tables(text, .nil, l); d = .directory~new; star = masked~pos("*") > 0 & masked~space(0)~changeStr("(*)", "")~pos("*") > 0
  do w over l
    if wordPos(w~left(5), "SYSCA SYSIB QSYS2") > 0 then iterate; f = self~fileNamed(w); if \f~isA(.As400PhysicalFile) then iterate; if f~isView then iterate; spots = .array~new; i = 0; names = .array~new
    do x over f~definition~fields; i += 1; if x~type \== "A" then iterate; if \f~varying(x~name) then iterate; if \star then if self~wordUsed(masked, x~name) = .false then iterate; spots~append(i); names~append(x~name); end
    if spots~items = 0 then iterate; any = .false; f~library~require(job, "*USE"); f~require(job, "*OBJOPR *READ"); rows = .nil
    do n over names while \any; r = runner~answer(job, "SELECT COUNT(*) AS N FROM" w "WHERE" n "LIKE '% '")~rows; any = r[1][1] > 0; end
    if \any then iterate; job~system~locks~need(job, f, "*SHRRD"); new = .As400PhysicalFile~new(self~free); new~restore(f~state); new~journal = ""; job~temporary~add(new); made~append(new); new~createTable; rows = .array~new
    do r over f~rows; r = r~section(1, f~definition~fields~items); do i over spots; if r[i] \== .nil then if \as400IsNull(r[i]) then r[i] = r[i]~strip("T"); end; rows~append(r); end; if rows~items > 0 then new~add(rows); d[w] = new~name
  end
  if d~items = 0 then return text; return self~tables(text, d)
::method wordUsed private                  /* a name, alone or behind a point */
  use strict arg masked, name
  p = masked~pos(name); signs = self~SIGNS~changeStr(".", "")
  do while p > 0; a = masked~substr(p + name~length, 1); b = " "; if p > 1 then b = masked~subChar(p - 1); if signs~pos(b) = 0 & (a == " " | self~SIGNS~pos(a) = 0) then return .true; p = masked~pos(name, p + 1); end; return .false

/* ---- EXISTS (... WHERE B.X = A.Y AND more) beside AND or OR becomes A.Y IN (SELECT B.X ...), with NULL minded on both sides ---- */
::method exists private
  use strict arg text
  from = 1
  do forever
    masked = as400SqlMasked(text); w = as400SqlWordAt(masked, "WHERE"); p = self~wordIn(masked, "EXISTS", from); if w = 0 | p = 0 then return text; o = masked~pos("(", p); if o = 0 then return text; e = self~closing(masked, o)
    before = masked~substr(w + 5, p - w - 5)~strip; stop = masked~length + 1; do x over .array~of("GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET"); q = as400SqlWordAt(masked, x, w); if q > 0 & q < stop then stop = q; end
    if from = 1 & (before == "" | before == "NOT") & masked~substr(e + 1, stop - e - 1)~strip == "" then return text
    from = e; not = masked~left(p - 1)~strip("T"); start = p; not = not~word(not~words) == "NOT"; if not then start = masked~left(p - 1)~strip("T")~length - 2
    query = text~substr(o + 1, e - o - 1)~strip; m = as400SqlMasked(query); b = as400SqlWordAt(m, "WHERE"); g = as400SqlWordAt(m, "FROM"); if b = 0 | g = 0 then iterate
    bad = .false; do x over .array~of("GROUP", "HAVING", "UNION", "EXCEPT", "INTERSECT", "FETCH"); if as400SqlWordAt(m, x) > 0 then bad = .true; end; if as400SqlWordAt(m, "OR", b) > 0 then bad = .true; if bad then iterate
    table = query~substr(g + 4, b - g - 4)~strip; if table~pos(",") > 0 | table~words > 3 then iterate; inner = table~word(table~words); inner = inner~substr(max(inner~lastPos("/"), inner~lastPos(".")) + 1)"."
    condition = query~substr(b + 5)~strip; c = as400SqlMasked(condition); at = 1; hit = .nil
    do while hit == .nil
      t = c~substr(at); parse var t l "=" z; l = l~strip; z = z~strip("L")~word(1); k = at + t~pos("=") ; after = c~substr(k); after = after~substr(after~wordIndex(1) + z~length)~strip("L")
      if t~pos("=") > 0 & z \== "" & l~verify(self~SIGNS) = 0 & z~verify(self~SIGNS) = 0 & l~pos(".") > 0 & z~pos(".") > 0 & l~abbrev(inner) \= z~abbrev(inner) & (after == "" | after~word(1) == "AND") then do
        if l~abbrev(inner) then hit = .array~of(l, z); else hit = .array~of(z, l); more = condition~left(at - 1); rest = ""; if after \== "" then rest = condition~right(after~length)~subWord(2)
        if rest \== "" then more = more || rest; else if more \== "" then more = more~subWord(1, more~words - 1)
      end
      else do; n = as400SqlWordAt(c, "AND", at); if n = 0 then leave; at = n + 4; end
    end
    if hit == .nil then iterate; outer = hit[2]~left(hit[2]~pos(".")); if (" "as400SqlMasked(more))~translate(" ", "(,+-*/=<>")~pos(" "outer) > 0 then iterate
    new = hit[2] word("IN NOT", 1 + not); if not then new = new "IN"; new = new "(SELECT" hit[1] "FROM" table "WHERE" hit[1] "IS NOT NULL"; if more~strip \== "" then new = new "AND" more~strip; new = new")"
    if not then new = "("hit[2] "IS NULL OR" new")"; else new = "("hit[2] "IS NOT NULL AND" new")"; text = text~left(start - 1) || new || text~substr(e + 1); from = start + new~length
  end

/* FROM A P, A Q WHERE P.ID = Q.ID: for two tables behind a comma that are the same one, NoSQLServer up to v0.94-dev20 takes the columns of both for
   those of one of them, and gives wrong rows without an error.  With JOIN ... ON 1 = 1 it is right. */
::method crosses private                   /* CROSS JOIN B -> JOIN B ON 1 = 1 */
  use strict arg text
  do forever
    masked = as400SqlMasked(text); p = as400SqlWordAt(masked, "CROSS"); if p = 0 then return text; if masked~substr(p)~word(2) \== "JOIN" then return text; if masked~substr(p)~words < 3 then call as400Escape "SQL0104", "A file is missing behind CROSS JOIN."; q = masked~pos("JOIN", p) + 4
    stop = masked~length + 1; do w over .array~of("JOIN", "INNER", "LEFT", "RIGHT", "FULL", "EXCEPTION", "CROSS", "WHERE", "GROUP", "ORDER", "HAVING", "OFFSET", "FETCH", "LIMIT", "UNION", "EXCEPT", "INTERSECT"); x = as400SqlWordAt(masked, w, q); if x > 0 & x < stop then stop = x; end
    x = masked~pos(",", q); if x > 0 & x < stop then return text; text = text~left(p - 1)"JOIN" text~substr(q, stop - q)~strip "ON 1 = 1" text~substr(stop)
  end
::method commas private
  use strict arg text
  do once = 1 to 1                         /* in a subquery the database does it right */
    masked = as400SqlMasked(text); f = as400SqlWordAt(masked, "FROM"); if f = 0 then return text
    depth = 0; ends = .array~new; open = f + 4; i = f + 4; names = .array~new; twice = .false
    do while i <= masked~length + 1
      c = masked~substr(i, 1); if c == "(" then depth += 1; if c == ")" then do; depth -= 1; if depth < 0 then leave; end
      if depth = 0 & (c == "," | isSign(c)) then do
        if c == "," then do; ends~append(i); i += 1; iterate; end
        e = i; do while isSign(masked~substr(e, 1)) | masked~substr(e, 1) == "." | masked~substr(e, 1) == "/"; e += 1; end; w = masked~substr(i, e - i); if wordPos(w, "WHERE GROUP ORDER HAVING UNION EXCEPT INTERSECT OFFSET FETCH LIMIT SET FOR OPTIMIZE") > 0 then leave
        before = masked~substr(f + 4, i - f - 4)~strip; if before == "" | before~right(1) == "," | before~word(max(1, before~words)) == "JOIN" then do; w = w~substr(max(w~lastPos("."), w~lastPos("/")) + 1); if names~hasItem(w) then twice = .true; names~append(w); end; i = e; iterate
      end
      i += 1
    end
    if \twice | ends~items = 0 then iterate; ends~append(min(i, text~length + 1))
    do k = ends~items - 1 to 1 by -1         /* A P, A Q -> A P JOIN A Q ON 1 = 1 */
      one = text~substr(ends[k] + 1, ends[k + 1] - ends[k] - 1); m = masked~substr(ends[k] + 1, one~length); j = one~length + 1; do w over .array~of("JOIN", "INNER", "LEFT", "RIGHT", "FULL", "CROSS"); x = as400SqlWordAt(m, w); if x > 0 & x < j then j = x; end
      text = text~left(ends[k] - 1) "JOIN" one~left(j - 1)~strip "ON 1 = 1" one~substr(j) || text~substr(ends[k + 1])
    end
  end
  return text

/* ---- CASE over a join: the columns it reads go into one file under names of their own ---- */
::method joined private
  expose job runner
  use strict arg text
  masked = as400SqlMasked(text); if self~wordIn(masked, "CASE", 1) = 0 | masked~substr(8)~pos("SELECT ") > 0 then return text
  f = as400SqlWordAt(masked, "FROM"); if f = 0 then return text; stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET"); p = as400SqlWordAt(masked, x, f); if p > 0 & p < stop then stop = p; end
  from = text~substr(f, stop - f); m = as400SqlMasked(from); if m~pos(",") = 0 & as400SqlWordAt(m, "JOIN") = 0 then return text; if self~wordIn(m, "CASE", 1) > 0 then return text
  own = .set~new; do c over runner~answer(job, "SELECT *" from)~columns; own~put(c~label(1)); end; names = .directory~new; ask = .array~new
  head = text~left(f - 1); how = "SELECT"; list = head~subWord(2); if wordPos(list~word(1), "DISTINCT ALL") > 0 then do; how = how list~word(1); list = list~subWord(2); end; items = .array~new
  do x over as400PartsOf(list)
    if x == "*" | x~right(2) == ".*" then return text; a = as400SqlWordAt(as400SqlMasked(x), "AS"); behind = ""; if a > 0 then do; behind = " " || x~substr(a); x = x~left(a - 1)~strip; end
    if behind == "" & x~verify(self~SIGNS) = 0 & \x~datatype("N") then behind = " AS" x~substr(x~lastPos(".") + 1); items~append(self~renamed(x, own, names, ask) || behind)
  end
  after = self~renamed(text~substr(stop), own, names, ask); if ask~items = 0 then return text
  return how items~makeString("L", ", ") "FROM QTEMP/"self~kept("SELECT" ask~makeString("L", ", ") from, "the join") after
::method renamed private                   /* the columns of a text under the names of the file */
  use strict arg text, own, names, ask
  masked = as400SqlMasked(text); out = ""; i = 1
  do while i <= text~length
    if self~SIGNS~pos(masked~subChar(i)) = 0 then do; out = out || text~subChar(i); i += 1; iterate; end
    e = masked~verify(self~SIGNS, "N", i); if e = 0 then e = masked~length + 1; w = masked~substr(i, e - i); i = e
    if \w~datatype("N") & own~hasIndex(w~substr(w~lastPos(".") + 1)) & masked~substr(e)~strip("L")~left(1) \== "(" then do; if names[w] == .nil then do; names[w] = "ZQJ"ask~items; ask~append(w "AS ZQJ"ask~items); end; w = names[w]; end
    out = out || w
  end
  return out

/* ---- CASE in the WHERE of one file: its value becomes a column of a file in QTEMP ---- */
::method cases private
  expose job runner
  use strict arg text
  masked = as400SqlMasked(text); w = as400SqlWordAt(masked, "WHERE"); f = as400SqlWordAt(masked, "FROM"); if w = 0 | f = 0 then return text
  stop = masked~length + 1; do x over .array~of("GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET", "UNION"); p = as400SqlWordAt(masked, x, w); if p > 0 & p < stop then stop = p; end
  condition = text~substr(w + 5, stop - w - 5); m = as400SqlMasked(condition); if self~wordIn(m, "CASE", 1) = 0 | m~pos("SELECT ") > 0 then return text
  from = text~substr(f + 4, w - f - 4)~strip; if from~pos(",") > 0 | as400SqlWordAt(as400SqlMasked(from), "JOIN") > 0 then return text
  name = from~word(from~words); name = name~substr(max(name~lastPos("/"), name~lastPos(".")) + 1); own = .array~new; do c over runner~answer(job, "SELECT * FROM" from)~columns; own~append(c~label(1)); end; list = own~copy; last = own~items - 1; at = 1
  do forever
    m = as400SqlMasked(condition); s = self~wordIn(m, "CASE", at); if s = 0 then leave; d = 1; i = s + 4; e = 0
    do while e = 0; c = self~wordIn(m, "CASE", i); x = self~wordIn(m, "END", i); if x = 0 then call as400Escape "SQL0104", "A CASE has no END."; if c > 0 & c < x then do; d += 1; i = c + 4; iterate; end; d -= 1; i = x + 3; if d = 0 then e = x + 2; end
    n = "ZQC"list~items - last; list~append(condition~substr(s, e - s + 1) "AS" n); condition = condition~left(s - 1) || n || condition~substr(e + 1); at = s + n~length
  end
  file = self~kept("SELECT" list~makeString("L", ", ") "FROM" from, name); head = text~left(f - 1); p = as400PartsOf(head~subWord(2 + (wordPos(head~word(2), "DISTINCT ALL") > 0)))
  if p~hasItem("*") | p~hasItem(name".*") then do                             /* the columns of the file, and not those of CASE */
    new = .array~new; do x over p; if x == "*" | x == name".*" then new~append(own~makeString("L", ", ")); else new~append(x); end
    head = "SELECT" word("x" head~word(2), 1 + (wordPos(head~word(2), "DISTINCT ALL") > 0))~changeStr("x", "") new~makeString("L", ", ")" "
  end
  return head"FROM QTEMP/"file name "WHERE"condition || " "text~substr(stop)
::method wordIn private                    /* in brackets or not */
  use strict arg masked, word, from
  p = masked~pos(word, from)
  do while p > 0; a = masked~substr(p + word~length, 1); b = " "; if p > 1 then b = masked~subChar(p - 1); if self~SIGNS~pos(b) = 0 & (a == " " | self~SIGNS~pos(a) = 0) then return p; p = masked~pos(word, p + 1); end; return 0

/* ---- sums of what is worked out, MAX(A * 2): the rows with the terms of GROUP BY and what stands in the sums go into a file, and the sums are over its columns ---- */
::method outside private                   /* masked, with blanks for the queries in brackets */
  use strict arg masked
  p = masked~pos("(SELECT "); do while p > 0; e = self~closing(masked, p); masked = masked~left(p) || " "~copies(e - p - 1) || masked~substr(e); p = masked~pos("(SELECT ", p + 1); end; return masked
::method sums private
  expose job runner lists
  use strict arg text
  lists = .array~new
  masked = self~outside(as400SqlMasked(text)); f = as400SqlWordAt(masked, "FROM"); if f = 0 then return text; stop = masked~length + 1; do w over .array~of("WHERE", "GROUP", "HAVING", "ORDER", "FETCH", "LIMIT", "OFFSET"); p = as400SqlWordAt(masked, w, f); if p > 0 & p < stop then stop = p; end
  comma = as400PartsOf(text~substr(f, stop - f))~items > 1 | masked~substr(f, stop - f)~pos("ON 1 = 1") > 0; needed = comma & as400SqlWordAt(masked, "GROUP", f) > 0 | self~wordIn(masked, "LISTAGG", 1) > 0; at = 1
  do forever
    p = 0; do w over self~FUNCTIONS; q = self~wordIn(masked, w, at); if q > 0 & (p = 0 | q < p) then if masked~substr(q + w~length)~strip("L")~left(1) == "(" then do; p = q; k = w; end; end; if p = 0 then leave
    o = masked~pos("(", p); e = self~closing(masked, o); a = masked~substr(o + 1, e - o - 1)~strip; if a~word(1) == "DISTINCT" then a = a~subWord(2); do y over self~FUNCTIONS; if a~space(0)~abbrev(y"(") then call as400Escape "SQL0112", "The sum" k "has the sum" y "in it."; end; if comma then needed = .true; if a \== "*" & a~verify(self~SIGNS) > 0 | a~datatype("N") then if k \== "SUM" & k \== "AVG" | a~datatype("N") then needed = .true; at = e
  end
  h = as400SqlWordAt(masked, "HAVING"); hard = .false; if h > 0 then hard = self~wordIn(masked, "NOT", h) > 0 | self~wordIn(masked, "CASE", h) > 0
  g = as400SqlWordAt(masked, "GROUP", f); counted = at > 1; if g > 0 | counted then do      /* v0.1-dev92: GROUP BY N + 1, and 5 + COUNT(*): before, the text "N + 1" came back, or a refusal */
    if h > 0 then do; z = masked~length + 1; do w over .array~of("ORDER", "FETCH", "LIMIT", "OFFSET"); p = as400SqlWordAt(masked, w, h); if p > 0 & p < z then z = p; end; y = masked~substr(h + 6, z - h - 6); if y~verify("+-*/|", "M") > 0 | self~wordIn(y, "IN", 1) + self~wordIn(y, "BETWEEN", 1) + self~wordIn(y, "IS", 1) + self~wordIn(y, "LIKE", 1) > 0 then if y~space(0)~changeStr("(*)", "")~verify("+-*/|", "M") > 0 | self~wordIn(y, "IN", 1) + self~wordIn(y, "BETWEEN", 1) + self~wordIn(y, "IS", 1) + self~wordIn(y, "LIKE", 1) > 0 then hard = .true; end
    if g > 0 then do; z = masked~length + 1; do w over .array~of("HAVING", "ORDER", "FETCH", "LIMIT", "OFFSET"); p = as400SqlWordAt(masked, w, g); if p > 0 & p < z then z = p; end; do t over as400PartsOf(masked~substr(g, z - g)~subWord(3)); if t~strip~verify(self~SIGNS) > 0 then needed = .true; end; end
    y = masked~substr(8, f - 8)~strip; if wordPos(y~word(1), "DISTINCT ALL") > 0 then y = y~subWord(2); o = as400SqlWordAt(masked, "ORDER", f); if o > 0 then do; z = masked~length + 1; do w over .array~of("FETCH", "LIMIT", "OFFSET"); p = as400SqlWordAt(masked, w, o); if p > 0 & p < z then z = p; end; y = y"," masked~substr(o, z - o)~subWord(3); end
    do x over as400PartsOf(y); x = x~strip; p = as400SqlWordAt(x, "AS"); if p > 0 then x = x~left(p - 1)~strip; if x~verify(self~SIGNS"~") = 0 then iterate; if wordPos(x~word(x~words), "ASC DESC") > 0 then x = x~subWord(1, x~words - 1); inside = .false; pure = .false
      do w over self~FUNCTIONS; if self~wordIn(x, w, 1) > 0 then inside = .true; if x~space(0)~abbrev(w"(") then if self~closing(x, x~pos("(")) = x~length then pure = .true; end
      if inside & \pure then hard = .true; if \inside & g > 0 & x~verify(self~SIGNS" ") > 0 then hard = .true; end
  end
  if h > 0 then if as400SqlMasked(text)~substr(h)~pos("SELECT ") > 0 then return text; if as400SqlMasked(text)~substr(8, f - 8)~pos("SELECT ") > 0 then return text
  if \needed & \hard then return text; if masked~substr(8, f - 8)~pos("SELECT ") > 0 then return text
  stop = masked~length + 1; place = .directory~new; do w over .array~of("GROUP", "HAVING", "ORDER", "FETCH", "LIMIT", "OFFSET"); p = as400SqlWordAt(masked, w, f); place[w] = p; if p > 0 & p < stop then stop = p; end
  end2 = masked~length + 1; do w over .array~of("FETCH", "LIMIT", "OFFSET"); if place[w] > 0 & place[w] < end2 then end2 = place[w]; end
  after = text~substr(end2); terms = .array~new; if place["GROUP"] > 0 then do; e = end2; if place["ORDER"] > 0 then e = place["ORDER"]; if place["HAVING"] > 0 then e = place["HAVING"]; do t over as400PartsOf(text~substr(place["GROUP"], e - place["GROUP"])~subWord(3)); terms~append(t~strip); end; end
  ask = .array~new; names = .directory~new; i = 0; do t over terms; i += 1; names[t~space(0)] = "ZQG"i; ask~append(t "AS ZQG"i); end
  head = text~left(f - 1); how = ""; list = head~subWord(2); if wordPos(list~word(1), "DISTINCT ALL") > 0 then do; how = list~word(1)" "; list = list~subWord(2); end; items = .array~new; i = 0
  do x over as400PartsOf(list)
    i += 1; a = as400SqlWordAt(as400SqlMasked(x), "AS"); if a > 0 then do; as = x~substr(a + 2)~strip; x = x~left(a - 1)~strip; end; else do; n = x~words; as = ""; if n > 1 & x~word(n)~verify(self~SIGNS) = 0 & \x~word(n)~datatype("N") & as400SqlMasked(x)~right(1) \== ")" & "+-*/|"~pos(x~subWord(1, n - 1)~right(1)) = 0 & x~word(n) \== "END" then do; as = x~word(n); x = x~subWord(1, n - 1); end; end
    if as == "" & x~verify(self~SIGNS) = 0 then as = x~substr(x~lastPos(".") + 1); if terms~items = 0 & (x~left(1) == "'" & as400SqlMasked(x)~verify("~") = 0 | x~datatype("N")) then x = "MAX(" || x || ")"; items~append(.array~of(self~turned(x, terms, names, ask), as, x))
  end
  having = ""; if place["HAVING"] > 0 then do; e = end2; if place["ORDER"] > 0 then e = place["ORDER"]; having = " HAVING" self~turned(text~substr(place["HAVING"] + 6, e - place["HAVING"] - 6)~strip, terms, names, ask); end
  order = ""; if place["ORDER"] > 0 then do
    l = .array~new; do t over as400PartsOf(text~substr(place["ORDER"], end2 - place["ORDER"])~subWord(3)); way = ""; do while wordPos(t~word(t~words), "ASC DESC NULLS FIRST LAST") > 0; way = " "t~word(t~words) || way; t = t~subWord(1, t~words - 1); end
      hit = .false; do x over items; if x[2] == t & t \== "" then hit = .true; end; if \hit & \t~datatype("W") then t = self~turned(t, terms, names, ask); l~append(t || way); end
    order = " ORDER BY" l~makeString("L", ", "); end
  if ask~items = 0 then ask~append("1 AS ZQG0")
  query = "SELECT" ask~makeString("L", ", ") text~substr(f, stop - f); if lists~items = 0 then file = self~kept(query, "the groups"); else file = self~listed(runner~answer(job, query), terms~items); new = .array~new
  if hard then do                          /* a HAVING with NOT: the sums are columns of a second file, and HAVING is a WHERE over it */
    sums = .directory~new; ask2 = .array~new; do i = 1 to terms~items; ask2~append("ZQG"i); end; rest = ""; if ask2~items > 0 then rest = " GROUP BY" ask2~makeString("L", ", ")
    do x over items; x[1] = self~totals(x[1], sums, ask2); end; if having \== "" then having = self~totals(having, sums, ask2)~subWord(2); order = self~totals(order, sums, ask2); file = self~kept("SELECT" ask2~makeString("L", ", ") "FROM QTEMP/"file || rest, "the sums"); if having \== "" then having = " WHERE" having; terms = .array~new
  end
  do x over items; if x[2] == "" then new~append(x[1]); else new~append(x[1] "AS" x[2]); end
  text = "SELECT" how || new~makeString("L", ", ") "FROM QTEMP/"file; if terms~items > 0 then do; l = .array~new; do i = 1 to terms~items; l~append("ZQG"i); end; text = text "GROUP BY" l~makeString("L", ", "); end; return text || having || order || " "after
::method listed private                    /* LISTAGG: each record gets the whole text of its group, so that MAX of it is the answer (v0.1-dev89) */
  expose lists
  use strict arg a, n
  columns = a~columns~copy; rows = .array~new; do r over a~rows; l = .array~new; do i = 1 to a~columns~items; l~append(r[i]); end; rows~append(l); end
  do x over lists                          /* .Array(column, separator, DISTINCT, .Array of .Array(column, down)) */
    keys = .array~new; do k over x[4]; keys~append(.array~of(k[1], k[2], wordPos(a~columns[k[1]]~typeName, "SMALLINT INTEGER BIGINT NUMERIC DECIMAL") > 0)); end; sorted = rows~section(1); if keys~items > 0 then sorted~stableSortWith(.As400RowOrder~new(keys)); texts = .directory~new; seen = .set~new; wide = 1
    do r over sorted; g = self~groupOf(r, n); v = r[x[1]]; if v == .nil then iterate; v = v~strip("T"); if x[3] then do; if seen~hasIndex(g"00"x || v) then iterate; seen~put(g"00"x || v); end; if texts[g] == .nil then texts[g] = v; else texts[g] = texts[g] || x[2] || v; end
    do r over rows; t = texts[self~groupOf(r, n)]; if t \== .nil then wide = max(wide, t~length); r~append(t); end; columns~append(.As400SqlColumn~new("ZQL"columns~items, "VARCHAR", wide))
  end
  i = a~columns~items; names = .array~new; do c over a~columns; names~append(c~label(names~items + 1)); end; do x over lists; names~append(x[5]); end; return self~keep(columns, rows, "the groups", names)
::method groupOf private
  use strict arg r, n
  g = "G"; do i = 1 to n; v = r[i]; if v == .nil then g = g"N;"; else do; if v~datatype("N") then v = plainNumber(v); else v = v~strip("T"); g = g || v~length":"v; end; end; return g
::method listOf private                    /* LISTAGG(...) WITHIN GROUP (ORDER BY ...) at a place -> .Array(what stands for it, the place behind it) */
  expose lists
  use strict arg x, masked, e, terms, names, ask
  o = masked~pos("(", e); z = self~closing(masked, o); p = as400PartsOf(x~substr(o + 1, z - o - 1)); a = p[1]~strip; single = a~word(1) == "DISTINCT"; if single then a = a~subWord(2); by = ""; if p~items > 1 then by = p[2]~strip; if by \== "" then do; if by~left(1) \== "'" then call as400Escape "SQL0171", "The separator of LISTAGG is a text in quotes."; by = by~substr(2, by~length - 2)~changeStr("''", "'"); end
  keys = .array~new; rest = masked~substr(z + 1); if rest~word(1) == "WITHIN" then do; o = masked~pos("(", z); y = self~closing(masked, o); do k over as400PartsOf(x~substr(o + 1, y - o - 1)~strip~subWord(3)); k = k~strip; down = k~word(k~words) == "DESC"; if wordPos(k~word(k~words), "ASC DESC") > 0 then k = k~subWord(1, k~words - 1); ask~append(k "AS ZQA"ask~items); keys~append(.array~of(ask~items, down)); end; z = y; end
  ask~append(a "AS ZQA"ask~items); n = "ZQL" || (lists~items + 1); lists~append(.array~of(ask~items, by, single, keys, n)); return .array~of("MAX("n")", z + 1)
::method totals private                    /* MAX(ZQA0) -> ZQS0, a column */
  use strict arg x, sums, ask
  do forever
    m = as400SqlMasked(x); p = 0; do w over self~FUNCTIONS; q = self~wordIn(m, w, 1); if q > 0 & (p = 0 | q < p) then if m~substr(q + w~length, 1) == "(" then p = q; end; if p = 0 then return x
    e = self~closing(m, p); k = x~substr(p, e - p + 1); if sums[k] == .nil then do; sums[k] = "ZQS"ask~items; ask~append(k "AS" sums[k]); end; x = x~left(p - 1) || sums[k] || x~substr(e + 1)
  end
/* an expression with the columns of the file in place of the terms of GROUP BY and of what stands in the sums */
::method turned private
  use strict arg x, terms, names, ask
  out = ""; i = 1; masked = as400SqlMasked(x)
  do while i <= x~length
    b = " "; if i > 1 then b = masked~subChar(i - 1); hit = .false
    if self~SIGNS~pos(b) = 0 then do t over terms; n = t~length; if x~substr(i, n) == t & (self~SIGNS~pos(t~right(1)) = 0 | self~SIGNS~pos(masked~substr(i + n, 1)) = 0 | i + n > x~length) then do; out = out || names[t~space(0)]; i += n; hit = .true; leave; end; end
    if hit then iterate; c = masked~subChar(i); if self~SIGNS~pos(c) = 0 then do; out = out || x~subChar(i); i += 1; iterate; end
    e = masked~verify(self~SIGNS, "N", i); if e = 0 then e = masked~length + 1; w = masked~substr(i, e - i)
    if wordPos(w, "MIN MAX COUNT SUM AVG") > 0 & masked~substr(e)~strip("L")~left(1) == "(" then do
      o = masked~pos("(", e); z = self~closing(masked, o); a = x~substr(o + 1, z - o - 1)~strip; single = ""; if a~word(1) == "DISTINCT" then do; single = "DISTINCT "; a = a~subWord(2); end
      if a == "*" then out = out || w"(*)"; else do; k = a~space(0); if names["="k] == .nil then do; names["="k] = "ZQA"ask~items; ask~append(a "AS ZQA"ask~items); end; out = out || w"("single || names["="k]")"; end; i = z + 1; iterate; end
    if w == "LISTAGG" then do; y = self~listOf(x, masked, e, terms, names, ask); out = out || y[1]; i = y[2]; iterate; end
    short = w~substr(w~lastPos(".") + 1); hit = .false; do t over terms; if t~verify(self~SIGNS) = 0 & t~substr(t~lastPos(".") + 1) == short then do; out = out || names[t~space(0)]; hit = .true; leave; end; end
    if \hit then out = out || x~substr(i, e - i); i = e
  end
  return out
::options digits 63                        /* groups of large numbers were told apart by nine digits only until v0.1-dev95 */
::routine plainNumber                      /* 1.50 -> 1.5, 2.00 -> 2 */
  use strict arg v
  v = v + 0; if v~pos(".") > 0 & v~pos("E") = 0 then v = v~strip("T", "0")~strip("T", "."); return v
::routine isSign
  use strict arg c
  return "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@"~pos(c) > 0

::class As400ChangedRows public            /* what the database says of a change, when the platform made it */
::attribute rows get
::attribute affectedRows get
::method init
  expose rows affectedRows
  use strict arg affectedRows
  rows = .array~new
