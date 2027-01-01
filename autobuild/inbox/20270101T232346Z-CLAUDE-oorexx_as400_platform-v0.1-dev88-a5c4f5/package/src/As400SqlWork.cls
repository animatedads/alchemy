/* As400SqlWork.cls - queries that the database cannot do in one go are done in steps, with files of QTEMP between: WITH, a SELECT in brackets
 * behind FROM, files of two libraries, MIN(A * 2) and its like, CASE in WHERE.  The files are gone when the statement ends.  Since v0.1-dev86.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "As400Core.cls"
::requires "As400Query.cls"
::requires "As400Database.cls"

::class As400SqlWork public inherit As400Module
::attribute rounds class                   /* of a WITH that reads itself */
::method init class
  self~init:super; self~rounds = 1000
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
  new = self~brackets(text); if new \== text then return new
  new = self~inner(text); if new \== text then return new
  new = self~crosses(text); if new \== text then return new
  new = self~commas(text); if new \== text then return new
  new = self~exists(text); if new \== text then return new
  new = self~oneLibrary(text); if new \== text then return new
  new = self~joined(text); if new \== text then return new
  new = self~cases(text); if new \== text then return new; return self~sums(text)

/* ---- INSERT INTO F (A, B) query, where the query needs steps: -> the statement with VALUES, "": no record, .nil: as it is ---- */
::method insertion
  expose job runner
  use strict arg text
  masked = as400Masked(text); if masked~word(2) \== "INTO" then return .nil; p = masked~wordIndex(3); e = masked~verify(self~SIGNS, "N", p); if e = 0 then return .nil
  rest = text~substr(e)~strip("L"); if rest~left(1) == "(" then if wordPos(rest~substr(2)~word(1), "SELECT WITH") = 0 then do; z = self~closing(as400Masked(rest), 1); e = text~length - rest~length + z + 1; rest = rest~substr(z + 1)~strip("L"); end
  if wordPos(rest~word(1), "SELECT WITH") = 0 & rest~left(1) \== "(" then return .nil; query = rest
  if .As400SetQuery~new(rest)~parts~items = 0 then do; query = self~steps(rest); if query == rest then if self~sameLibrary(rest, self~fileNamed(masked~word(3))) then return .nil; end
  a = runner~answer(job, query); numbers = .array~new; do c over a~columns; numbers~append(wordPos(c~typeName, "SMALLINT INTEGER BIGINT NUMERIC DECIMAL") > 0); end
  lines = .array~new; do r over a~rows; l = .array~new; do i = 1 to a~columns~items; v = r[i]; if v == .nil then l~append("NULL"); else if numbers[i] & v~datatype("N") then l~append(v); else l~append(as400Quoted(v~strip("T"))); end; lines~append("("l~makeString("L", ", ")")"); end
  if lines~items > 0 then return text~left(e - 1)~strip "VALUES" lines~makeString("L", ", ")
  f = self~fileNamed(masked~word(3)); f~require(job, "*OBJOPR *ADD"); return ""

::method fileNamed private                 /* LIB/F, LIB.F or F -> the file */
  expose job
  use strict arg name
  n = name~translate("/", "."); if n~pos("(") > 0 then n = n~left(n~pos("(") - 1); lib = "*LIBL"; if n~pos("/") > 0 then parse var n lib "/" n; return job~locate(n, "*FILE", lib)
::method sameLibrary private               /* are the files of a query where this one is? */
  use strict arg text, f
  l = .array~new; self~tables(text, .nil, l); do w over l; if wordPos(w~left(6), "SYSCAT SYSIBM") > 0 then return .true; if self~fileNamed(w)~library \== f~library then return .false; end; return .true

/* ---- UPDATE and DELETE with a CASE: the records get numbers in a copy, and the query over it says which change and how.
   -> .Array(the entries of the file, .Directory number -> "D" or the new values), .nil: as it is ---- */
::method changes
  expose job runner
  use strict arg text
  masked = as400Masked(text); set = 1; if masked~pos("(SELECT ") > 0 then do; set = as400WordAt(masked, "SET"); w = as400WordAt(masked, "WHERE"); if w = 0 then w = text~length; if set > 0 then if masked~pos("(SELECT ", set) < w then set = -1; new = self~inner(text); if new \== text then do; set = -1; text = new; masked = as400Masked(text); end; end
  if set \= -1 & self~wordIn(masked, "CASE", 1) = 0 then return .nil; verb = text~word(1); at = 2; if verb == "DELETE" then at = 3; name = text~word(at); w = as400WordAt(masked, "WHERE"); condition = ""; if w > 0 then condition = text~substr(w); else w = text~length + 1
  s = w; if verb == "UPDATE" then do; s = as400WordAt(masked, "SET"); if s = 0 then return .nil; end; alias = text~substr(text~wordIndex(at) + name~length, max(0, s - text~wordIndex(at) - name~length))~strip; if alias~word(1) == "AS" then alias = alias~subWord(2); if alias~words > 1 then return .nil
  f = self~fileNamed(name); if \f~isA(.As400PhysicalFile) then return .nil; if f~isView then return .nil; if alias == "" then alias = f~name
  fields = f~definition~fields; sets = .array~new; list = .array~of("ZQI")
  if verb == "UPDATE" then do x over as400PartsOf(text~substr(s + 3, w - s - 3))
    q = as400Masked(x)~pos("="); if q = 0 then return .nil; c = x~left(q - 1)~strip; c = c~substr(c~lastPos(".") + 1); k = 0; do i = 1 to fields~items; if fields[i]~name == c then k = i; end; if k = 0 then call as400Escape "SQL0206", "Column" c "is not in" f~qualified"."
    v = x~substr(q + 1)~strip; if v == "DEFAULT" then return .nil; if v == "NULL" then sets~append(.array~of(k, 0)); else do; sets~append(.array~of(k, list~items + 1)); list~append(v "AS ZQV"list~items); end
  end
  e = f~entries; a = runner~answer(job, "SELECT * FROM" name); rows = .array~new; i = 0; do r over a~rows; i += 1; l = r~section(1, a~columns~items); do while l~size < a~columns~items; l~append(.nil); end; l[a~columns~items + 1] = i; rows~append(l); end
  c = a~columns~copy; c~append(.As400SqlColumn~new("ZQI", "INTEGER", 10)); copy = self~keep(c, rows, f~name); got = runner~answer(job, "SELECT" list~makeString("L", ", ") "FROM QTEMP/"copy alias condition); out = .directory~new
  do r over got~rows
    n = r[1] + 0; if verb == "DELETE" then do; out[n] = "D"; iterate; end; new = e[n][2]~section(1)
    do x over sets
      d = fields[x[1]]; if x[2] = 0 then v = .nil; else v = r[x[2]]; if v == .nil then v = as400Null(d); else if d~type \== "A" & \v~datatype("N") then call as400Escape "SQL0408", "The value '"v"' is no number, and column" d~name "is one."
      new[x[1]] = v
    end
    out[n] = new
  end
  return .array~of(e, out)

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
    if wordPos(c~typeName, "SMALLINT INTEGER BIGINT NUMERIC DECIMAL") > 0 & number then do; d["TYPE"] = "P"; d["DECIMALS"] = min(max(c~decimals, part), 31); d["DIGITS"] = 31; end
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
  e = self~closing(as400Masked(t), 1); n = .array~new; do x over as400PartsOf(t~substr(2, e - 2)); n~append(x~strip); end; return .array~of(n, t~substr(e + 1)~strip("L"))

/* ---- tables in a text: what stands behind FROM and JOIN and the commas between, also in subqueries ---- */
::method tables private                    /* other: .Directory of names -> new names, or .nil: then all files are gathered as LIB/NAME in found */
  use strict arg text, other, found = .nil
  masked = as400Masked(text); out = .MutableBuffer~new; i = 1; expects = .false; from = .array~of(.false); d = 1
  do while i <= masked~length
    c = masked~subChar(i)
    if self~SIGNS~pos(c) = 0 then do; if c == "(" then do; d += 1; from[d] = .false; expects = .false; end; else if c == ")" then d = max(1, d - 1); else if c == "," then expects = from[d]; out~append(text~subChar(i)); i += 1; iterate; end
    e = masked~verify(self~SIGNS, "N", i); if e = 0 then e = masked~length + 1; w = masked~substr(i, e - i); new = text~substr(i, e - i)
    if expects then do
      if found \== .nil then if \found~hasItem(w) then found~append(w)
      if other \== .nil then if other~hasIndex(w) then do
        n = masked~substr(e)~strip("L")~word(1); q = n~verify(self~SIGNS); if q > 0 then n = n~left(q - 1); new = "QTEMP/"other[w]; if n == "" | wordPos(n, self~BEHIND) > 0 then new = new w~substr(max(w~lastPos("/"), w~lastPos(".")) + 1); end
    end
    expects = wordPos(w, "FROM JOIN") > 0; if w == "FROM" then from[d] = .true; else if wordPos(w, "WHERE GROUP ORDER HAVING UNION EXCEPT INTERSECT SELECT SET") > 0 then from[d] = .false
    out~append(new); i = e
  end
  return out~string
::method reads private                     /* does the text read a table of this name? */
  use strict arg text, name
  l = .array~new; self~tables(text, .nil, l); return l~hasItem(name)

/* ---- a subquery that the database cannot do and that needs nothing of the query around it is worked out first (v0.1-dev88):
   one value is written in its place, the rest is a file of QTEMP.  One that does need the outer query stays, and the database says what it cannot ---- */
::method inner private
  expose job runner made
  use strict arg text
  from = 1
  do forever
    masked = as400Masked(text); p = 0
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
  if \hard then do; m = as400Masked(query); w = as400WordAt(m, "WHERE"); if w > 0 then hard = self~wordIn(m, "CASE", w) > 0; end
  if \hard then hard = self~steps(query) \== query; if \hard then return .nil
  a = runner~answer(job, query); if exists then return "(1 =" (a~rows~items > 0)")"
  n = .array~new; do i = 1 to a~columns~items; n~append("ZQI"i); end; file = self~keep(a~columns, a~rows, "the subquery", n); return "SELECT" n~makeString("L", ", ") "FROM QTEMP/"file
syntax:
  do while made~items > have; f = made~lastItem; l = job~temporary; if l~find(f~name, "*FILE") == f then l~remove(f); made~delete(made~last); end; return .nil

/* ---- WITH ---- */
::method with private
  expose job runner made
  use strict arg text
  text = text~subWord(2); known = .directory~new
  do forever
    e = text~verify(self~SIGNS); name = text~left(max(0, e - 1)); text = text~substr(max(e, 1))~strip("L"); names = .array~new; if name == "" then call as400Escape "SQL0104", "WITH name AS (query)."
    if text~left(1) == "(" then do; x = self~namesIn(text); names = x[1]; text = x[2]; end
    if text~left(2) \== "AS" then call as400Escape "SQL0104", "WITH" name "AS (query)."; text = text~substr(3)~strip("L"); if text~left(1) \== "(" then call as400Escape "SQL0104", "WITH" name "AS (query)."
    e = self~closing(as400Masked(text), 1); query = self~tables(text~substr(2, e - 2)~strip, known); text = text~substr(e + 1)~strip("L")
    if self~reads(query, name) then known[name] = self~recursive(query, name, names); else known[name] = self~kept(query, name, names)
    if text~left(1) \== "," then leave; text = text~substr(2)~strip("L")
  end
  if text~word(1) \== "SELECT" then call as400Escape "SQL0104", "'"text~word(1)"' is not valid behind WITH; a SELECT is modelled there."; return self~tables(text, known)
::method recursive private                 /* first UNION ALL more: the rows of a round are what the next one reads */
  expose job runner made
  use strict arg query, name, names
  masked = as400Masked(query); u = as400WordAt(masked, "UNION"); if u = 0 then call as400Escape "SQL0345", name "reads itself without UNION ALL."; if masked~substr(u)~word(2) \== "ALL" then call as400Escape "SQL0345", name "reads itself without UNION ALL."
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
    masked = as400Masked(text); p = 0
    do i = from to masked~length; if masked~subChar(i) \== "(" then iterate; if masked~substr(i + 1)~strip("L")~left(7) \== "SELECT " then iterate; b = masked~left(i - 1)~strip("T"); w = b~word(b~words); if wordPos(w, "FROM JOIN TABLE") > 0 then do; p = i; leave; end; if b~right(1) == "," then if self~inFrom(b) then do; p = i; leave; end; end
    if p = 0 then return text; e = self~closing(masked, p); start = p; if w == "TABLE" then start = masked~left(p - 1)~strip("T")~length - 4
    rest = text~substr(e + 1)~strip("L"); if rest~word(1) == "AS" then rest = rest~subWord(2); q = rest~verify(self~SIGNS); if q = 0 then q = rest~length + 1; name = rest~left(q - 1); rest = rest~substr(q)
    if name == "" | wordPos(name, self~BEHIND) > 0 then call as400Escape "SQL0104", "A SELECT in brackets behind FROM needs a name behind it."
    names = .array~new; if rest~strip("L")~left(1) == "(" then do; x = self~namesIn(rest~strip("L")); names = x[1]; rest = " " || x[2]; end
    new = self~kept(text~substr(p + 1, e - p - 1)~strip, name, names); text = text~left(start - 1)"QTEMP/"new name || rest; from = start + 1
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

/* ---- EXISTS (... WHERE B.X = A.Y AND more) beside AND or OR becomes A.Y IN (SELECT B.X ...), with NULL minded on both sides ---- */
::method exists private
  use strict arg text
  from = 1
  do forever
    masked = as400Masked(text); w = as400WordAt(masked, "WHERE"); p = self~wordIn(masked, "EXISTS", from); if w = 0 | p = 0 then return text; o = masked~pos("(", p); if o = 0 then return text; e = self~closing(masked, o)
    before = masked~substr(w + 5, p - w - 5)~strip; stop = masked~length + 1; do x over .array~of("GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET"); q = as400WordAt(masked, x, w); if q > 0 & q < stop then stop = q; end
    if from = 1 & (before == "" | before == "NOT") & masked~substr(e + 1, stop - e - 1)~strip == "" then return text
    from = e; not = masked~left(p - 1)~strip("T"); start = p; not = not~word(not~words) == "NOT"; if not then start = masked~left(p - 1)~strip("T")~length - 2
    query = text~substr(o + 1, e - o - 1)~strip; m = as400Masked(query); b = as400WordAt(m, "WHERE"); g = as400WordAt(m, "FROM"); if b = 0 | g = 0 then iterate
    bad = .false; do x over .array~of("GROUP", "HAVING", "UNION", "EXCEPT", "INTERSECT", "FETCH"); if as400WordAt(m, x) > 0 then bad = .true; end; if as400WordAt(m, "OR", b) > 0 then bad = .true; if bad then iterate
    table = query~substr(g + 4, b - g - 4)~strip; if table~pos(",") > 0 | table~words > 3 then iterate; inner = table~word(table~words); inner = inner~substr(max(inner~lastPos("/"), inner~lastPos(".")) + 1)"."
    condition = query~substr(b + 5)~strip; c = as400Masked(condition); at = 1; hit = .nil
    do while hit == .nil
      t = c~substr(at); parse var t l "=" z; l = l~strip; z = z~strip("L")~word(1); k = at + t~pos("=") ; after = c~substr(k); after = after~substr(after~wordIndex(1) + z~length)~strip("L")
      if t~pos("=") > 0 & z \== "" & l~verify(self~SIGNS) = 0 & z~verify(self~SIGNS) = 0 & l~pos(".") > 0 & z~pos(".") > 0 & l~abbrev(inner) \= z~abbrev(inner) & (after == "" | after~word(1) == "AND") then do
        if l~abbrev(inner) then hit = .array~of(l, z); else hit = .array~of(z, l); more = condition~left(at - 1); rest = ""; if after \== "" then rest = condition~right(after~length)~subWord(2)
        if rest \== "" then more = more || rest; else if more \== "" then more = more~subWord(1, more~words - 1)
      end
      else do; n = as400WordAt(c, "AND", at); if n = 0 then leave; at = n + 4; end
    end
    if hit == .nil then iterate; outer = hit[2]~left(hit[2]~pos(".")); if (" "as400Masked(more))~translate(" ", "(,+-*/=<>")~pos(" "outer) > 0 then iterate
    new = hit[2] word("IN NOT", 1 + not); if not then new = new "IN"; new = new "(SELECT" hit[1] "FROM" table "WHERE" hit[1] "IS NOT NULL"; if more~strip \== "" then new = new "AND" more~strip; new = new")"
    if not then new = "("hit[2] "IS NULL OR" new")"; else new = "("hit[2] "IS NOT NULL AND" new")"; text = text~left(start - 1) || new || text~substr(e + 1); from = start + new~length
  end

/* FROM A P, A Q WHERE P.ID = Q.ID: for two tables behind a comma that are the same one, NoSQLServer up to v0.94-dev20 takes the columns of both for
   those of one of them, and gives wrong rows without an error.  With JOIN ... ON 1 = 1 it is right. */
::method crosses private                   /* CROSS JOIN B -> JOIN B ON 1 = 1 */
  use strict arg text
  do forever
    masked = as400Masked(text); p = as400WordAt(masked, "CROSS"); if p = 0 then return text; if masked~substr(p)~word(2) \== "JOIN" then return text; q = masked~pos("JOIN", p) + 4
    stop = masked~length + 1; do w over .array~of("JOIN", "INNER", "LEFT", "RIGHT", "FULL", "EXCEPTION", "CROSS", "WHERE", "GROUP", "ORDER", "HAVING", "OFFSET", "FETCH", "LIMIT", "UNION", "EXCEPT", "INTERSECT"); x = as400WordAt(masked, w, q); if x > 0 & x < stop then stop = x; end
    x = masked~pos(",", q); if x > 0 & x < stop then return text; text = text~left(p - 1)"JOIN" text~substr(q, stop - q)~strip "ON 1 = 1" text~substr(stop)
  end
::method commas private
  use strict arg text
  do once = 1 to 1                         /* in a subquery the database does it right */
    masked = as400Masked(text); f = as400WordAt(masked, "FROM"); if f = 0 then return text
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
      one = text~substr(ends[k] + 1, ends[k + 1] - ends[k] - 1); m = masked~substr(ends[k] + 1, one~length); j = one~length + 1; do w over .array~of("JOIN", "INNER", "LEFT", "RIGHT", "FULL", "CROSS"); x = as400WordAt(m, w); if x > 0 & x < j then j = x; end
      text = text~left(ends[k] - 1) "JOIN" one~left(j - 1)~strip "ON 1 = 1" one~substr(j) || text~substr(ends[k + 1])
    end
  end
  return text

/* ---- CASE over a join: the columns it reads go into one file under names of their own ---- */
::method joined private
  expose job runner
  use strict arg text
  masked = as400Masked(text); if self~wordIn(masked, "CASE", 1) = 0 | masked~substr(8)~pos("SELECT ") > 0 then return text
  f = as400WordAt(masked, "FROM"); if f = 0 then return text; stop = masked~length + 1; do x over .array~of("WHERE", "GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET"); p = as400WordAt(masked, x, f); if p > 0 & p < stop then stop = p; end
  from = text~substr(f, stop - f); m = as400Masked(from); if m~pos(",") = 0 & as400WordAt(m, "JOIN") = 0 then return text; if self~wordIn(m, "CASE", 1) > 0 then return text
  own = .set~new; do c over runner~answer(job, "SELECT *" from)~columns; own~put(c~label(1)); end; names = .directory~new; ask = .array~new
  head = text~left(f - 1); how = "SELECT"; list = head~subWord(2); if wordPos(list~word(1), "DISTINCT ALL") > 0 then do; how = how list~word(1); list = list~subWord(2); end; items = .array~new
  do x over as400PartsOf(list)
    if x == "*" | x~right(2) == ".*" then return text; a = as400WordAt(as400Masked(x), "AS"); behind = ""; if a > 0 then do; behind = " " || x~substr(a); x = x~left(a - 1)~strip; end
    if behind == "" & x~verify(self~SIGNS) = 0 & \x~datatype("N") then behind = " AS" x~substr(x~lastPos(".") + 1); items~append(self~renamed(x, own, names, ask) || behind)
  end
  after = self~renamed(text~substr(stop), own, names, ask); if ask~items = 0 then return text
  return how items~makeString("L", ", ") "FROM QTEMP/"self~kept("SELECT" ask~makeString("L", ", ") from, "the join") after
::method renamed private                   /* the columns of a text under the names of the file */
  use strict arg text, own, names, ask
  masked = as400Masked(text); out = ""; i = 1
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
  masked = as400Masked(text); w = as400WordAt(masked, "WHERE"); f = as400WordAt(masked, "FROM"); if w = 0 | f = 0 then return text
  stop = masked~length + 1; do x over .array~of("GROUP", "ORDER", "HAVING", "FETCH", "LIMIT", "OFFSET", "UNION"); p = as400WordAt(masked, x, w); if p > 0 & p < stop then stop = p; end
  condition = text~substr(w + 5, stop - w - 5); m = as400Masked(condition); if self~wordIn(m, "CASE", 1) = 0 | m~pos("SELECT ") > 0 then return text
  from = text~substr(f + 4, w - f - 4)~strip; if from~pos(",") > 0 | as400WordAt(as400Masked(from), "JOIN") > 0 then return text
  name = from~word(from~words); name = name~substr(max(name~lastPos("/"), name~lastPos(".")) + 1); own = .array~new; do c over runner~answer(job, "SELECT * FROM" from)~columns; own~append(c~label(1)); end; list = own~copy; last = own~items - 1; at = 1
  do forever
    m = as400Masked(condition); s = self~wordIn(m, "CASE", at); if s = 0 then leave; d = 1; i = s + 4; e = 0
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
  use strict arg text
  masked = self~outside(as400Masked(text)); f = as400WordAt(masked, "FROM"); if f = 0 then return text; stop = masked~length + 1; do w over .array~of("WHERE", "GROUP", "HAVING", "ORDER", "FETCH", "LIMIT", "OFFSET"); p = as400WordAt(masked, w, f); if p > 0 & p < stop then stop = p; end
  comma = as400PartsOf(text~substr(f, stop - f))~items > 1 | masked~substr(f, stop - f)~pos("ON 1 = 1") > 0; needed = comma & as400WordAt(masked, "GROUP", f) > 0; at = 1
  do forever
    p = 0; do w over self~FUNCTIONS; q = self~wordIn(masked, w, at); if q > 0 & (p = 0 | q < p) then if masked~substr(q + w~length)~strip("L")~left(1) == "(" then do; p = q; k = w; end; end; if p = 0 then leave
    o = masked~pos("(", p); e = self~closing(masked, o); a = masked~substr(o + 1, e - o - 1)~strip; if a~word(1) == "DISTINCT" then a = a~subWord(2); if comma then needed = .true; if a \== "*" & a~verify(self~SIGNS) > 0 | a~datatype("N") then if k \== "SUM" & k \== "AVG" | a~datatype("N") then needed = .true; at = e
  end
  h = as400WordAt(masked, "HAVING"); hard = .false; if h > 0 then hard = self~wordIn(masked, "NOT", h) > 0 | self~wordIn(masked, "CASE", h) > 0
  if h > 0 then if as400Masked(text)~substr(h)~pos("SELECT ") > 0 then return text; if as400Masked(text)~substr(8, f - 8)~pos("SELECT ") > 0 then return text
  if \needed & \hard then return text; if masked~substr(8, f - 8)~pos("SELECT ") > 0 then return text
  stop = masked~length + 1; place = .directory~new; do w over .array~of("GROUP", "HAVING", "ORDER", "FETCH", "LIMIT", "OFFSET"); p = as400WordAt(masked, w, f); place[w] = p; if p > 0 & p < stop then stop = p; end
  end2 = masked~length + 1; do w over .array~of("FETCH", "LIMIT", "OFFSET"); if place[w] > 0 & place[w] < end2 then end2 = place[w]; end
  after = text~substr(end2); terms = .array~new; if place["GROUP"] > 0 then do; e = end2; if place["ORDER"] > 0 then e = place["ORDER"]; if place["HAVING"] > 0 then e = place["HAVING"]; do t over as400PartsOf(text~substr(place["GROUP"], e - place["GROUP"])~subWord(3)); terms~append(t~strip); end; end
  ask = .array~new; names = .directory~new; i = 0; do t over terms; i += 1; names[t~space(0)] = "ZQG"i; ask~append(t "AS ZQG"i); end
  head = text~left(f - 1); how = ""; list = head~subWord(2); if wordPos(list~word(1), "DISTINCT ALL") > 0 then do; how = list~word(1)" "; list = list~subWord(2); end; items = .array~new; i = 0
  do x over as400PartsOf(list)
    i += 1; a = as400WordAt(as400Masked(x), "AS"); if a > 0 then do; as = x~substr(a + 2)~strip; x = x~left(a - 1)~strip; end; else do; n = x~words; as = ""; if n > 1 & x~word(n)~verify(self~SIGNS) = 0 & \x~word(n)~datatype("N") & as400Masked(x)~right(1) \== ")" & "+-*/|"~pos(x~subWord(1, n - 1)~right(1)) = 0 & x~word(n) \== "END" then do; as = x~word(n); x = x~subWord(1, n - 1); end; end
    if as == "" & x~verify(self~SIGNS) = 0 then as = x~substr(x~lastPos(".") + 1); items~append(.array~of(self~turned(x, terms, names, ask), as, x))
  end
  having = ""; if place["HAVING"] > 0 then do; e = end2; if place["ORDER"] > 0 then e = place["ORDER"]; having = " HAVING" self~turned(text~substr(place["HAVING"] + 6, e - place["HAVING"] - 6)~strip, terms, names, ask); end
  order = ""; if place["ORDER"] > 0 then do
    l = .array~new; do t over as400PartsOf(text~substr(place["ORDER"], end2 - place["ORDER"])~subWord(3)); way = ""; do while wordPos(t~word(t~words), "ASC DESC NULLS FIRST LAST") > 0; way = " "t~word(t~words) || way; t = t~subWord(1, t~words - 1); end
      hit = .false; do x over items; if x[2] == t & t \== "" then hit = .true; end; if \hit & \t~datatype("W") then t = self~turned(t, terms, names, ask); l~append(t || way); end
    order = " ORDER BY" l~makeString("L", ", "); end
  if ask~items = 0 then ask~append("1 AS ZQG0")
  file = self~kept("SELECT" ask~makeString("L", ", ") text~substr(f, stop - f), "the groups"); new = .array~new
  if hard then do                          /* a HAVING with NOT: the sums are columns of a second file, and HAVING is a WHERE over it */
    sums = .directory~new; ask2 = .array~new; do i = 1 to terms~items; ask2~append("ZQG"i); end; rest = ""; if ask2~items > 0 then rest = " GROUP BY" ask2~makeString("L", ", ")
    do x over items; x[1] = self~totals(x[1], sums, ask2); end; having = self~totals(having, sums, ask2)~subWord(2); order = self~totals(order, sums, ask2); file = self~kept("SELECT" ask2~makeString("L", ", ") "FROM QTEMP/"file || rest, "the sums"); having = " WHERE" having; terms = .array~new
  end
  do x over items; if x[2] == "" then new~append(x[1]); else new~append(x[1] "AS" x[2]); end
  text = "SELECT" how || new~makeString("L", ", ") "FROM QTEMP/"file; if terms~items > 0 then do; l = .array~new; do i = 1 to terms~items; l~append("ZQG"i); end; text = text "GROUP BY" l~makeString("L", ", "); end; return text || having || order || " "after
::method totals private                    /* MAX(ZQA0) -> ZQS0, a column */
  use strict arg x, sums, ask
  do forever
    m = as400Masked(x); p = 0; do w over self~FUNCTIONS; q = self~wordIn(m, w, 1); if q > 0 & (p = 0 | q < p) then if m~substr(q + w~length, 1) == "(" then p = q; end; if p = 0 then return x
    e = self~closing(m, p); k = x~substr(p, e - p + 1); if sums[k] == .nil then do; sums[k] = "ZQS"ask~items; ask~append(k "AS" sums[k]); end; x = x~left(p - 1) || sums[k] || x~substr(e + 1)
  end
/* an expression with the columns of the file in place of the terms of GROUP BY and of what stands in the sums */
::method turned private
  use strict arg x, terms, names, ask
  out = ""; i = 1; masked = as400Masked(x)
  do while i <= x~length
    b = " "; if i > 1 then b = masked~subChar(i - 1); hit = .false
    if self~SIGNS~pos(b) = 0 then do t over terms; n = t~length; if x~substr(i, n) == t & (self~SIGNS~pos(t~right(1)) = 0 | self~SIGNS~pos(masked~substr(i + n, 1)) = 0 | i + n > x~length) then do; out = out || names[t~space(0)]; i += n; hit = .true; leave; end; end
    if hit then iterate; c = masked~subChar(i); if self~SIGNS~pos(c) = 0 then do; out = out || x~subChar(i); i += 1; iterate; end
    e = masked~verify(self~SIGNS, "N", i); if e = 0 then e = masked~length + 1; w = masked~substr(i, e - i)
    if wordPos(w, "MIN MAX COUNT SUM AVG") > 0 & masked~substr(e)~strip("L")~left(1) == "(" then do
      o = masked~pos("(", e); z = self~closing(masked, o); a = x~substr(o + 1, z - o - 1)~strip; single = ""; if a~word(1) == "DISTINCT" then do; single = "DISTINCT "; a = a~subWord(2); end
      if a == "*" then out = out || w"(*)"; else do; k = a~space(0); if names["="k] == .nil then do; names["="k] = "ZQA"ask~items; ask~append(a "AS ZQA"ask~items); end; out = out || w"("single || names["="k]")"; end; i = z + 1; iterate; end
    short = w~substr(w~lastPos(".") + 1); hit = .false; do t over terms; if t~verify(self~SIGNS) = 0 & t~substr(t~lastPos(".") + 1) == short then do; out = out || names[t~space(0)]; hit = .true; leave; end; end
    if \hit then out = out || x~substr(i, e - i); i = e
  end
  return out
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
