/* As400Columns.cls - the columns that a query gives, with their types, before it runs.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::class As400SqlColumn public
::attribute name get
::attribute typeName get                   /* CHAR VARCHAR DECIMAL NUMERIC SMALLINT INTEGER BIGINT TIMESTAMP */
::attribute length get                     /* characters, or digits */
::attribute decimals get
::attribute expression                     /* as the statement writes it */
::attribute alias                          /* AS ..., or "" */
::attribute table                          /* of the file, or "" */
::attribute key                            /* its name in a row that the database gives */
::method init
  expose name typeName length decimals
  use strict arg name, typeName, length, decimals = 0
  self~expression = name; self~alias = ""; self~table = ""; self~key = name
::method label                             /* as a program gets it: without the name of the table; what was computed has a number */
  expose name
  use strict arg position
  if self~alias \== "" then return self~alias~upper
  if name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_$#@.") > 0 then return position~right(5, "0"); return name~substr(name~lastPos(".") + 1)~upper
::method forField class                    /* of a file */
  use strict arg f
  select case f~type
    when "A" then return self~new(f~name, "CHAR", f~digits)
    when "P" then return self~new(f~name, "DECIMAL", f~digits, f~decimals)
    when "S" then return self~new(f~name, "NUMERIC", f~digits, f~decimals)
    otherwise if f~digits > 9 then return self~new(f~name, "BIGINT", 19); if f~digits > 4 then return self~new(f~name, "INTEGER", 10); return self~new(f~name, "SMALLINT", 5)
  end
::method forService class
  use strict arg name, t
  if t == "I" then return self~new(name, "INTEGER", 10); if t == "T" then return self~new(name, "TIMESTAMP", 26); if t == "" then return self~new(name, "", 0); return self~new(name, "VARCHAR", t)

/* what a query gives, read from its text: a column for each item, typed by what is known of the files or services behind it */
::routine as400Columns public              /* text, .Array of known As400SqlColumn -> .Array of As400SqlColumn, or .nil: not readable (WITH ...) */
  use strict arg text, known
  if text~word(1)~upper \== "SELECT" then return .nil
  rest = text~subWord(2); if wordPos(rest~word(1)~upper, "DISTINCT ALL") > 0 then rest = rest~subWord(2); items = .array~new; item = ""; depth = 0; quote = ""; i = 1; letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_$#@./"
  do while i <= rest~length
    c = rest~subChar(i)
    if quote == "" & depth = 0 & c == " " then if rest~substr(i + 1, 5)~upper == "FROM " then leave
    if quote \== "" then do; if c == quote then quote = ""; end; else if c == "'" | c == '"' then quote = c; else if c == "(" then depth += 1; else if c == ")" then depth -= 1
    if c == "," & depth = 0 & quote == "" then do; items~append(item~strip); item = ""; end; else item = item || c
    i += 1
  end
  items~append(item~strip); out = .array~new
  do x over items
    if x == "*" | x~right(2) == ".*" then do
      here = tablesOf(rest~substr(i)); had = out~items; if here~items > 0 then do          /* the tables of its own FROM, and not those of a subquery (v0.1-dev90) */
        only = x~left(x~length - 1)~strip("T", ".")~upper; only = only~substr(max(only~lastPos("."), only~lastPos("/")) + 1)
        do t over here; if only \== "" & t[2] \== only then iterate; mine = .set~new; do k over known; if k~table \== t[1] | mine~hasIndex(k~name) then iterate; mine~put(k~name); c = k~copy; if t[2] \== t[1] then c~expression = t[2]"."c~name; out~append(c); end; end; if out~items > had then iterate
      end
      do k over known; if x == "*" | k~table == "" | x~upper~abbrev(k~table || ".") then out~append(k~copy); end; iterate; end
    as = ""; n = x~words; if n > 1 & x~right(1) \== ")" then do; w = x~word(n); if w~strip("B", '"')~verify(letters) = 0 & (n = 2 | x~word(n - 1)~upper == "AS") then do; as = w~strip("B", '"'); if x~word(n - 1)~upper == "AS" then x = x~subWord(1, n - 2); else x = x~subWord(1, n - 1); end; end
    c = .nil; if x~verify(letters) = 0 then c = knownAs(known, x); if c \== .nil then do; c = c~copy; c~expression = x; c~alias = as; out~append(c); iterate; end
    u = x~upper~space(0); parse var u f "(" a; a = a~strip("T", ")"); d = knownAs(known, a)
    select
      when f == "COUNT" then c = .As400SqlColumn~new(x, "INTEGER", 10)
      when wordPos(f, "MIN MAX") > 0 & d \== .nil then c = .As400SqlColumn~new(x, d~typeName, d~length, d~decimals)
      when f == "SUM" & d \== .nil then c = .As400SqlColumn~new(x, "DECIMAL", 31, d~decimals)
      when f == "AVG" & d \== .nil then c = .As400SqlColumn~new(x, "DECIMAL", 31, 10)
      when wordPos(f, "LENGTH CHARACTER_LENGTH CHAR_LENGTH LOCATE POSSTR SIGN INTEGER INT") > 0 & x~right(1) == ")" then c = .As400SqlColumn~new(x, "INTEGER", 10)
      when wordPos(f, "COALESCE VALUE IFNULL NULLIF ROUND TRUNC TRUNCATE ABS ABSVAL MOD") > 0 & x~right(1) == ")" & wholeCall(x) then do      /* as its first value, or as all of them together */
        p = as400PartsOf(x~substr(x~pos("(") + 1, x~length - x~pos("(") - 1)); if wordPos(f, "COALESCE VALUE IFNULL") = 0 then p = .array~of(p[1]); c = together(x, p, known)
      end
      when x~word(1)~upper == "CASE" & x~word(x~words)~upper == "END" then c = together(x, resultsOf(x), known)
      when x~datatype("W") & x~length < 10 then c = .As400SqlColumn~new(x, "INTEGER", 10)
      otherwise                             /* figures only: a decimal number; anything else is text */
        t = "VARCHAR"; e = 0; if x~pos("'") + x~pos("|") = 0 then do; t = "DECIMAL"; do w over x~translate("       ", "+-*/(),")~makeArray(" "); if w == "" then iterate; if x~pos("(") > 0 & wordPos(w~upper, "SUM COUNT AVG MIN MAX ABS ABSVAL MOD SIGN CEILING CEIL FLOOR POWER SQRT INTEGER INT BIGINT LENGTH ROUND TRUNC TRUNCATE COALESCE VALUE IFNULL NULLIF") > 0 then do; if wordPos(w~upper, "AVG SQRT") > 0 then e = 10; iterate; end; if w~datatype("N") then do; q = w~pos("."); if q > 0 then e += w~length - q; iterate; end; d = knownAs(known, w); if d == .nil then t = "VARCHAR"; else if wordPos(d~typeName, "CHAR VARCHAR TIMESTAMP") > 0 then t = "VARCHAR"; else e += d~decimals; end; if x~pos("/") > 0 then e = 15; end
        if t == "DECIMAL" then c = .As400SqlColumn~new(x, "DECIMAL", 31, min(e, 15)); else c = .As400SqlColumn~new(x, "VARCHAR", 256)
    end
    c~expression = x; c~alias = as; out~append(c)
  end
  return out
::routine tablesOf                         /* " FROM A X JOIN B ..." -> .Array of .Array(table, its name here), at the level of this FROM; empty: not readable */
  use strict arg text
  m = .MutableBuffer~new; quote = ""; d = 0; out = .array~new
  do i = 1 to text~length; c = text~subChar(i); if quote \== "" then do; if c == quote then quote = ""; m~append("~"); iterate; end; if c == "'" | c == '"' then do; quote = c; m~append("~"); iterate; end
    if c == "(" then do; d += 1; if d = 1 then m~append(" ( "); iterate; end; if c == ")" then do; d -= 1; if d = 0 then m~append(" ) "); iterate; end; if d = 0 then do; if c == "," then m~append(" , "); else m~append(c~upper); end; end
  w = m~string~makeArray(" "); l = .array~new; do x over w; if x \== "" then l~append(x); end; if l~items < 2 then return out; if l[1] \== "FROM" then return out; expects = .true; i = 2
  do while i <= l~items
    x = l[i]; i += 1; if wordPos(x, "WHERE GROUP ORDER HAVING FETCH LIMIT OFFSET UNION EXCEPT INTERSECT FOR OPTIMIZE WITH") > 0 then leave; if x == "JOIN" | x == "," then do; expects = .true; iterate; end; if \expects then iterate; if x == "(" then return .array~new
    expects = .false; x = x~substr(max(x~lastPos("."), x~lastPos("/")) + 1); n = ""; if i <= l~items then n = l[i]; if n == "AS" then do; i += 1; n = ""; if i <= l~items then n = l[i]; end
    if n == "" | wordPos(n, ", ( ) ON WHERE GROUP ORDER HAVING JOIN INNER LEFT RIGHT FULL CROSS UNION EXCEPT INTERSECT FETCH LIMIT OFFSET FOR USING OPTIMIZE WITH") > 0 then n = x; else i += 1; out~append(.array~of(x, n))
  end
  return out
::routine as400PartsOf public                          /* a, f(b, c), 'd,e' -> .Array of texts */
  use strict arg t
  out = .array~new; q = ""; d = 0; at = 1
  do i = 1 to t~length; c = t~subChar(i); if q \== "" then do; if c == q then q = ""; iterate; end; if c == "'" | c == '"' then q = c; else if c == "(" then d += 1; else if c == ")" then d -= 1; else if c == "," & d = 0 then do; out~append(t~substr(at, i - at)~strip); at = i + 1; end; end
  out~append(t~substr(at)~strip); return out
::routine wholeCall                        /* F(...) to the end, and not F(...) + G(...) */
  use strict arg t
  q = ""; d = 0; do i = 1 to t~length - 1; c = t~subChar(i); if q \== "" then do; if c == q then q = ""; iterate; end; if c == "'" | c == '"' then q = c; else if c == "(" then d += 1; else if c == ")" then do; d -= 1; if d = 0 then return .false; end; end; return .true
::routine resultsOf                        /* what stands behind THEN and ELSE of a CASE; one within it is a value like others */
  use strict arg t
  out = .array~new; q = ""; d = 0; word = ""; from = 0; cases = 0; t = t" "
  do i = 1 to t~length
    c = t~subChar(i); if q \== "" then do; if c == q then q = ""; iterate; end; if c~datatype("A") | c == "_" then do; word = word || c; iterate; end
    w = word~upper; word = ""; if d = 0 then do; if w == "CASE" then cases += 1; if cases = 1 & wordPos(w, "WHEN ELSE END") > 0 & from > 0 then do; out~append(t~substr(from, i - w~length - from)~strip); from = 0; end; if cases = 1 & wordPos(w, "THEN ELSE") > 0 then from = i; if w == "END" then cases -= 1; end
    if c == "'" | c == '"' then q = c; else if c == "(" then d += 1; else if c == ")" then d -= 1
  end
  return out
::routine together                         /* one type for several values: numbers if all are, else characters */
  use strict arg x, parts, known
  kind = ""; e = 0; n = 0
  do p over parts
    if p~upper == "NULL" | p == "?" then iterate; l = as400Columns("SELECT" p "FROM", known); if l == .nil then return .As400SqlColumn~new(x, "VARCHAR", 256); if l~items \= 1 then return .As400SqlColumn~new(x, "VARCHAR", 256); d = l[1]
    k = "VARCHAR"; if wordPos(d~typeName, "DECIMAL NUMERIC SMALLINT INTEGER BIGINT") > 0 then do; k = "DECIMAL"; e = max(e, d~decimals); end; else if d~typeName == "TIMESTAMP" then k = "TIMESTAMP"; n = max(n, d~length); if kind == "" then kind = k; else if kind \== k then kind = "VARCHAR"
  end
  if kind == "" then return .As400SqlColumn~new(x, "VARCHAR", 256); if kind == "DECIMAL" then return .As400SqlColumn~new(x, "DECIMAL", 31, min(e, 15)); if kind == "TIMESTAMP" then return .As400SqlColumn~new(x, kind, 26); return .As400SqlColumn~new(x, kind, max(n, 1))
::routine knownAs public                    /* a name of the statement among the known columns, or .nil */
  use strict arg known, x
  u = x~upper; p = max(u~lastPos("."), u~lastPos("/")); t = ""; if p > 0 then t = u~left(p - 1); u = u~substr(p + 1)
  do k over known; if k~name == u & (t == "" | k~table == "" | k~table == t) then return k; end
  if t \== "" then do k over known; if k~name == u then return k; end; return .nil
