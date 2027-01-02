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
  use strict arg f, file = .nil
  if file \== .nil then if file~moments~hasIndex(f~name) then do; k = "LTZ"~pos(file~moments[f~name]); return self~new(f~name, word("DATE TIME TIMESTAMP", k), word("10 8 26", k)); end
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
    as = ""; n = x~words; if n > 1 & x~right(1) \== ")" & \(n = 2 & x~word(1)~upper == "CURRENT") then do; w = x~word(n); if w~strip("B", '"')~verify(letters) = 0 & (n = 2 | x~word(n - 1)~upper == "AS") then do; as = w~strip("B", '"'); if x~word(n - 1)~upper == "AS" then x = x~subWord(1, n - 2); else x = x~subWord(1, n - 1); end; end
    c = .nil; if x~verify(letters) = 0 then c = knownAs(known, x); if c \== .nil then do; c = c~copy; c~expression = x; c~alias = as; out~append(c); iterate; end
    u = x~upper~space(0); parse var u f "(" a; a = a~strip("T", ")"); d = knownAs(known, a); integer = .false; if d \== .nil then integer = wordPos(d~typeName, "SMALLINT INTEGER BIGINT") > 0
    if f \== "SUM" & \x~datatype("N") then if as400IsWhole(x, known) then do; c = .As400SqlColumn~new(x, "INTEGER", 10); c~expression = x; c~alias = as; out~append(c); iterate; end      /* v0.1-dev92 */
    select
      when f~abbrev("ZQ9_") & x~right(1) == ")" & wholeCall(x) then c = scalarColumn(x, f~substr(5), known)
      when f == "ZQ9DIV" | f == "ZQ9INT" then c = .As400SqlColumn~new(x, "INTEGER", 10)
      when f == "COUNT" then c = .As400SqlColumn~new(x, "INTEGER", 10)
      when wordPos(f, "MIN MAX") > 0 & d \== .nil then c = .As400SqlColumn~new(x, d~typeName, d~length, d~decimals)
      when f == "SUM" & integer then c = .As400SqlColumn~new(x, word("INTEGER BIGINT", 1 + (d~typeName == "BIGINT")), word("10 19", 1 + (d~typeName == "BIGINT")))
      when f == "SUM" & d \== .nil then c = .As400SqlColumn~new(x, "DECIMAL", 31, d~decimals)
      when f == "AVG" & d \== .nil then c = .As400SqlColumn~new(x, "DECIMAL", 31, 10)
      when wordPos(f, "LENGTH CHARACTER_LENGTH CHAR_LENGTH LOCATE POSSTR SIGN INTEGER INT") > 0 & x~right(1) == ")" then c = .As400SqlColumn~new(x, "INTEGER", 10)
      when wordPos(f, "COALESCE VALUE IFNULL NULLIF ROUND TRUNC TRUNCATE ABS ABSVAL MOD") > 0 & x~right(1) == ")" & wholeCall(x) then do      /* as its first value, or as all of them together */
        p = as400PartsOf(x~substr(x~pos("(") + 1, x~length - x~pos("(") - 1)); if wordPos(f, "COALESCE VALUE IFNULL") = 0 then p = .array~of(p[1]); c = together(x, p, known)
      end
      when x~word(1)~upper == "CASE" & x~word(x~words)~upper == "END" then c = together(x, as400ResultsOf(x), known)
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
::routine scalarColumn                     /* what a function of As400SqlScalar.cls gives (v0.1-dev93) */
  use strict arg x, f, known
  l = as400PartsOf(x~substr(x~pos("(") + 1, x~length - x~pos("(") - 1)); if wordPos(f, "TIMESTAMPDIFF LOCATE POSSTR LENGTH YEAR MONTH DAY DAYS HOUR MINUTE SECOND DAYOFWEEK DAYOFWEEK_ISO DAYOFYEAR WEEK WEEK_ISO QUARTER MIDNIGHT_SECONDS") > 0 then return .As400SqlColumn~new(x, "INTEGER", 10)
  select
    when f == "CAST" then do; t = l[2]~strip~strip("B", "'"); n = l[3]~strip; if wordPos(t, "INTEGER SMALLINT BIGINT") > 0 then return .As400SqlColumn~new(x, t, word("10 5 19", wordPos(t, "INTEGER SMALLINT BIGINT"))); if t == "DECIMAL" then return .As400SqlColumn~new(x, t, min(max(n, 1), 31), l[4]~strip); if t == "FLOAT" then return .As400SqlColumn~new(x, "DECIMAL", 31, 15); if t == "TIMESTAMP" then return .As400SqlColumn~new(x, t, 26); if t == "DATE" then return .As400SqlColumn~new(x, t, 10); if t == "TIME" then return .As400SqlColumn~new(x, t, 8); return .As400SqlColumn~new(x, t, max(n, 1)); end
    when f == "NOW" | f == "TIMESTAMP" then return .As400SqlColumn~new(x, "TIMESTAMP", 26)
    when f == "DIGITS" then return .As400SqlColumn~new(x, "CHAR", l[2]~strip)
    when wordPos(f, "DATE LAST_DAY ADD_MONTHS") > 0 then return .As400SqlColumn~new(x, "DATE", 10)
    when f == "DIFF" then do; k = "LTZ"~pos(l[3]~strip~strip("B", "'")); return .As400SqlColumn~new(x, "DECIMAL", word("8 6 20", k), word("0 0 6", k)); end
    when f == "DATEADD" then do; k = as400Columns("SELECT" l[1] "FROM", known); if k \== .nil then if k~items = 1 then if wordPos(k[1]~typeName, "DATE TIME TIMESTAMP") > 0 then return .As400SqlColumn~new(x, k[1]~typeName, k[1]~length); return .As400SqlColumn~new(x, "VARCHAR", 256); end
    when f == "TIME" then return .As400SqlColumn~new(x, "TIME", 8)
    when wordPos(f, "LN LOG10 EXP FLOAT") > 0 then return .As400SqlColumn~new(x, "DECIMAL", 31, 15)
    when wordPos(f, "ROUND TRUNCATE") > 0 then do; k = as400Columns("SELECT" l[1] "FROM", known); if k \== .nil then if k~items = 1 then if wordPos(k[1]~typeName, "VARCHAR CHAR") = 0 then return .As400SqlColumn~new(x, k[1]~typeName, k[1]~length, k[1]~decimals); return .As400SqlColumn~new(x, "DECIMAL", 31, 10); end
    when f == "MAX" | f == "MIN" then return together(x, l, known)
    otherwise return .As400SqlColumn~new(x, "VARCHAR", 256)
  end
::routine as400ResultsOf public                        /* what stands behind THEN and ELSE of a CASE; one within it is a value like others */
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
::routine as400SqlMasked public
  use strict arg text
  out = .MutableBuffer~new; i = 1
  do while i <= text~length
    k = text~verify("'" || '"', "M", i); if k = 0 then do; out~append(text~substr(i)~upper); leave; end
    out~append(text~substr(i, k - i)~upper); e = text~pos(text~subChar(k), k + 1); if e = 0 then e = text~length; out~append(copies("~", e - k + 1)); i = e + 1
  end
  return out~string
::routine as400IsWhole public              /* is an expression an integer for Db2?  Only what is known to be one */
  use strict arg x, known
  x = x~strip; if x == "" then return .false; m = as400SqlMasked(x); d = 0; cases = 0; at = 1; i = 1
  do while i <= m~length                   /* a sign between two operands: both sides */
    c = m~subChar(i); if c == "(" then d += 1; else if c == ")" then d -= 1; else if wordSign(c) then do; z = i; do while z <= m~length; if \nameSign(m~subChar(z)) then leave; z += 1; end; w = m~substr(i, z - i); if d = 0 then do; if w == "CASE" then cases += 1; if w == "END" then cases -= 1; end; i = z; iterate; end
    else if d = 0 & cases = 0 & "+-*/"~pos(c) > 0 then do; if x~substr(at, i - at)~strip \== "" then do; if \as400IsWhole(x~substr(at, i - at), known) then return .false; end; at = i + 1; end
    i += 1
  end
  if at > 1 then return as400IsWhole(x~substr(at), known); if x~datatype("N") then return x~verify("0123456789") = 0 & x~length < 19
  if m~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@./") = 0 then do; n = m~substr(max(m~lastPos("."), m~lastPos("/")) + 1); hit = .false; do k over known; if k~name \== n then iterate; if wordPos(k~typeName, "SMALLINT INTEGER BIGINT") = 0 | k~decimals > 0 then return .false; hit = .true; end; return hit; end
  if m~word(1) == "CASE" then do; hit = .false; do r over as400ResultsOf(x); if r~strip~upper == "NULL" then iterate; if \as400IsWhole(r, known) then return .false; hit = .true; end; return hit; end
  o = m~pos("("); if o = 0 | m~right(1) \== ")" then return .false; f = m~left(o - 1)~strip; a = x~substr(o + 1, x~length - o - 1)~strip; if f == "" then return as400IsWhole(a, known)
  if wordPos(f, "COUNT LENGTH CHAR_LENGTH CHARACTER_LENGTH LOCATE POSSTR SIGN INTEGER INT BIGINT SMALLINT ZQ9INT ZQ9DIV ZQ9_LOCATE ZQ9_POSSTR ZQ9_LENGTH ZQ9_TIMESTAMPDIFF ZQ9_YEAR ZQ9_MONTH ZQ9_DAY ZQ9_DAYS ZQ9_HOUR ZQ9_MINUTE ZQ9_SECOND ZQ9_DAYOFWEEK ZQ9_DAYOFWEEK_ISO ZQ9_DAYOFYEAR ZQ9_WEEK ZQ9_WEEK_ISO ZQ9_QUARTER ZQ9_MIDNIGHT_SECONDS") > 0 then return .true; if f == "ZQ9_CAST" then return wordPos(as400PartsOf(a)[2]~strip~strip("B", "'"), "INTEGER SMALLINT BIGINT") > 0; if wordPos(f, "ZQ9_ROUND ZQ9_TRUNCATE") > 0 then return as400IsWhole(as400PartsOf(a)[1], known); if wordPos(f, "ZQ9_MAX ZQ9_MIN SUM MIN MAX ABS ABSVAL MOD COALESCE VALUE IFNULL NULLIF") = 0 then return .false
  if a~word(1)~upper == "DISTINCT" then a = a~subWord(2); hit = .false; do p over as400PartsOf(a); if p~strip~upper == "NULL" then iterate; if \as400IsWhole(p, known) then return .false; hit = .true; end; return hit
/* the decimals that the type of a number has: 2 for a DEC(9,2) column, 1.25 and COALESCE(D, 10) of it; 0: a whole number; -1: not known */
::routine as400PlacesOf public
  use strict arg x, known
  x = x~strip; do while x~left(1) == "-" | x~left(1) == "+"; x = x~substr(2)~strip; end; if x == "" then return -1; if x~datatype("N") then do; if x~upper~pos("E") > 0 then return -1; parse var x . "." d; return d~length; end
  if as400IsWhole(x, known) then return 0; m = as400SqlMasked(x); d = 0; cases = 0; at = 1; i = 1; best = 0; product = .false; sum = 0
  do while i <= m~length
    c = m~subChar(i); if c == "(" then d += 1; else if c == ")" then d -= 1; else if wordSign(c) then do; z = i; do while z <= m~length; if \nameSign(m~subChar(z)) then leave; z += 1; end; w = m~substr(i, z - i); if d = 0 then do; if w == "CASE" then cases += 1; if w == "END" then cases -= 1; end; i = z; iterate; end
    else if d = 0 & cases = 0 & "/|<>="~pos(c) > 0 then return -1; else if d = 0 & cases = 0 & "+-*"~pos(c) > 0 then do; if x~substr(at, i - at)~strip \== "" then do; p = as400PlacesOf(x~substr(at, i - at), known); if p < 0 then return -1; sum += p; if c \== "*" then do; best = max(best, sum); sum = 0; end; end; at = i + 1; end
    i += 1
  end
  if at > 1 then do; p = as400PlacesOf(x~substr(at), known); if p < 0 then return -1; return max(best, sum + p); end
  if m~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@./") = 0 then do; n = m~substr(max(m~lastPos("."), m~lastPos("/")) + 1); p = -1; do k over known; if k~name \== n then iterate; if wordPos(k~typeName, "DECIMAL NUMERIC SMALLINT INTEGER BIGINT") = 0 then return -1; if p >= 0 & p \= k~decimals then return -1; p = k~decimals; end; return p; end
  if m~word(1) == "CASE" then l = as400ResultsOf(x); else do; o = m~pos("("); if o = 0 | m~right(1) \== ")" then return -1; f = m~left(o - 1)~strip; a = x~substr(o + 1, x~length - o - 1)~strip; if f == "" then return as400PlacesOf(a, known); if wordPos(f, "COALESCE NULLIF MAX MIN SUM ABS ZQ9_MAX ZQ9_MIN") = 0 then return -1; if a~word(1)~upper == "DISTINCT" then a = a~subWord(2); l = as400PartsOf(a); if f == "NULLIF" then l = l~section(1, 1); end
  do p over l; if p~strip~upper == "NULL" then iterate; p = as400PlacesOf(p, known); if p < 0 then return -1; best = max(best, p); end; return best
::routine wordSign
  use strict arg c
  return c \== "" & "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@"~pos(c) > 0
::routine nameSign
  use strict arg c
  return c \== "" & "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@."~pos(c) > 0
