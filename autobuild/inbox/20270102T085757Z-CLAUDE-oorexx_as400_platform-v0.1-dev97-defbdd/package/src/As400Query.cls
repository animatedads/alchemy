/* As400Query.cls - what the platform does to a query before and after the database: capitals, UNION and its sisters, names of columns,
 * ORDER BY a number, HAVING, and functions of Db2 that NoSQLServer does not have.  Since v0.1-dev84.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "As400Core.cls"
::requires "As400Columns.cls"
::requires "As400SqlScalar.cls"
::requires "NoSQLServer.cls"

/* Names are in capitals, as Db2 takes them: what stands outside of '...' and "...".  The database looks for the letters as they are in some places:
 * "where item in (select item from t)" found nothing, without a word, until v0.1-dev83 */
::routine as400Folded public
  use strict arg text
  out = .MutableBuffer~new; i = 1
  do while i <= text~length
    k = text~verify("'" || '"', "M", i); if k = 0 then do; out~append(text~substr(i)~upper); leave; end
    out~append(text~substr(i, k - i)~upper); e = text~pos(text~subChar(k), k + 1); if e = 0 then e = text~length; out~append(text~substr(k, e - k + 1)); i = e + 1
  end
  return out~string
/* the same length, with a # for each character in quotes */
::routine as400SqlOperand public           /* where does the term at the end of a masked text begin?  0: not known */
  use strict arg b
  signs = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@./"; i = b~length; d = 0; start = i + 1
  do while i > 0
    c = b~subChar(i); if c == ")" then d += 1; else if c == "(" then do; d -= 1; if d < 0 then leave; end
    else if d = 0 & c == "," then leave
    else if d = 0 & signs~pos(c) > 0 then do; z = i; do while z > 1; if signs~pos(b~subChar(z - 1)) = 0 then leave; z -= 1; end; w = b~substr(z, i - z + 1); if w == "END" then return 0; if wordPos(w, "WHERE AND OR NOT WHEN THEN ELSE ON HAVING SELECT DISTINCT CASE BY") > 0 then leave; i = z; end
    if c \== " " then start = i; i -= 1
  end
  return start * (start <= b~length)
/* K + 0 IN (1, 2): the database wants brackets around what is worked out; x NOT IN (1, 2) becomes NOT (x IN (1, 2)) where x is more than a name (v0.1-dev90) */
::routine as400SqlNotIn public
  use strict arg text
  at = 1
  do forever
    m = as400SqlMasked(text); p = as400SqlIn(m, at); if p = 0 then return text; at = p + 2; o = p + 2 + m~substr(p + 2)~verify(" ") - 1; if m~subChar(o) \== "(" then iterate; if m~substr(o + 1)~strip("L")~left(7) == "SELECT " then iterate
    b = m~left(p - 1)~strip("T"); not = b~word(max(1, b~words)) == "NOT"; if not then b = b~left(b~length - 3)~strip("T"); s = as400SqlOperand(b); if s = 0 then iterate; x = text~substr(s, b~length - s + 1)~strip; mx = m~substr(s, x~length)
    if mx~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@./") = 0 & \x~datatype("N") then iterate
    d = 0; e = 0; do i = o to m~length; c = m~subChar(i); if c == "(" then d += 1; if c == ")" then do; d -= 1; if d = 0 then do; e = i; leave; end; end; end; if e = 0 then return text
    flat = 0; d = 0; do i = 1 to mx~length; c = mx~subChar(i); if c == "(" then d += 1; if c == ")" then d -= 1; if d = 0 & "+-*/|"~pos(c) > 0 then flat = 1; end; if flat then x = "(" || x || ")"; if \not & \flat then iterate
    new = x "IN" text~substr(o, e - o + 1); if not then new = "NOT (" || new || ")"; text = text~left(s - 1) || new || text~substr(e + 1); at = s + new~length
  end
::routine as400SqlIn                       /* the next word IN, in brackets or not */
  use strict arg m, at
  p = m~pos(" IN", at); do while p > 0; c = m~substr(p + 3, 1); if c == " " | c == "(" then return p + 1; p = m~pos(" IN", p + 1); end; p = m~pos(")IN", at); if p > 0 then if " ("~pos(m~substr(p + 3, 1)) > 0 then return p + 1; return 0
::routine isLetter
  use strict arg c
  return c \== "" & "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@"~pos(c) > 0
/* where a word stands outside of brackets and quotes, or 0.  masked: As400Masked */
::routine as400SqlWordAt public
  use strict arg masked, word, from = 1
  depth = 0; i = 1; n = word~length
  do while i <= masked~length
    c = masked~subChar(i); if c == "(" then depth += 1; else if c == ")" then depth -= 1
    else if depth = 0 & i >= from & c == word~left(1) then if masked~substr(i, n) == word then do
      before = ""; if i > 1 then before = masked~subChar(i - 1); if \isLetter(before) & before \== "." & \isLetter(masked~substr(i + n, 1)~strip) then return i; end
    i += 1
  end
  return 0
::routine firstOf                          /* the first of some words behind a place, or the end + 1 */
  use strict arg masked, words, from = 1
  stop = masked~length + 1; do w over words~makeArray(" "); p = as400SqlWordAt(masked, w, from); if p > 0 & p < stop then stop = p; end; return stop
::routine bare
  use strict arg name
  return name~substr(max(name~lastPos("."), name~lastPos("/")) + 1)~upper

/* ---- one query for the database ---- */
::class As400Query public
::attribute columns get                    /* .Array of As400SqlColumn, each with its key; .nil: the query was left as it is */
::attribute text get
::constant ENDS "WHERE GROUP HAVING ORDER FETCH LIMIT OFFSET FOR WITH OPTIMIZE"
::method init
  expose text columns
  use strict arg given, files
  text = havingMoved(given); columns = .nil; masked = as400SqlMasked(text)
  if masked~word(1) \== "SELECT" then return
  f = as400SqlWordAt(masked, "FROM"); if f = 0 then return; if as400SqlWordAt(masked, "UNION") > 0 then return
  list = text~substr(7, f - 7)~strip; tail = text~substr(f); how = ""
  if wordPos(list~word(1)~upper, "DISTINCT ALL") > 0 then do; how = list~word(1)" "; list = list~subWord(2); end
  sources = self~sources(tail, files); if sources == .nil then return; known = .array~new
  do s over sources; do x over s[2]~definition~fields; c = .As400SqlColumn~forField(x, s[2]); c~table = s[1]; known~append(c); end; end
  needed = .false; items = .array~new
  do x over as400PartsOf(list)
    if x == "*" & sources~items = 1 then do; do k over known; items~append(k~name); end; iterate; end
    if x == "*" | x~right(2) == ".*" then do
      n = items~items; q = x~left(max(0, x~length - 2))~upper; do k over known; if x == "*" | k~table == q then items~append(k~table"."k~name); end; if items~items = n then return; needed = .true; end
    else items~append(x)
  end
  c = as400Columns("SELECT" items~makeString("L", ", ") "FROM", known); if c == .nil then return; if c~items \= items~items then return
  seen = .set~new; do x over c; n = x~alias~upper; if n == "" then n = bare(x~expression); if seen~hasIndex(n) then needed = .true; seen~put(n); end
  do x over c; if besideSum(x~expression, known) \== x~expression then needed = .true; end
  masked = as400SqlMasked(tail); o = as400SqlWordAt(masked, "ORDER"); terms = .array~new; after = ""
  if o > 0 then do
    stop = firstOf(masked, "FETCH LIMIT OFFSET FOR WITH OPTIMIZE", o); order = tail~substr(o, stop - o)~subWord(3); after = tail~substr(stop); tail = tail~left(o - 1)
    empty = firstOf(as400SqlMasked(tail), "LEFT RIGHT FULL EXCEPTION") <= tail~length; do x over sources; do y over x[2]~definition~fields; if x[2]~takesNull(y~name) then empty = .true; end; end
    do t over as400PartsOf(order)
      last = ""; if t~words > 2 then if t~word(t~words - 1)~upper == "NULLS" then do; last = " NULLS" t~word(t~words); t = t~subWord(1, t~words - 2); end
      way = ""; if wordPos(t~word(t~words)~upper, "ASC DESC") > 0 then do; way = " "t~word(t~words); t = t~subWord(1, t~words - 1); end; n = 0
      if t~datatype("W") then do; if t < 1 | t > c~items then call as400Escape "SQL0125", "ORDER BY" t": the list has" c~items "columns."; n = t + 0; needed = .true; end
      else do i = 1 to c~items while n = 0; if c[i]~alias~upper == t~upper | c[i]~expression~space(0)~upper == t~space(0)~upper then n = i; else if c[i]~alias == "" & t~pos(".") = 0 & bare(c[i]~expression) == t~upper then n = i; end
      if n > 0 then if c[n]~expression~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@.") > 0 & c[n]~alias == "" then needed = .true
      if n = 0 & how == "" then if t~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@.") > 0 then needed = .true
      if last == "" & empty then do; needed = .true; last = " NULLS" word("LAST FIRST", 1 + (way~strip~upper == "DESC")); end      /* NULL is the highest value of Db2; the database takes it for the lowest */
      terms~append(.array~of(n, t, way || last))
    end
  end
  if \needed then return
  new = .array~new; i = 0; do x over c; i += 1; x~key = "ZQ9_"i; new~append(besideSum(x~expression, known) "AS" x~key); end
  do t over terms                          /* what the result is sorted by and does not show: asked for, and left out again */
    if t[1] > 0 | how \== "" then iterate; k = "ZQ9_S" || (new~items + 1); x = t[2]; if as400SqlWordAt(as400SqlMasked(tail), "GROUP") > 0 then if knownAs(known, x) \== .nil then x = "MIN(" || x || ")"; new~append(x "AS" k); t[2] = k
  end
  text = "SELECT" how || new~makeString("L", ", ") tail
  if terms~items > 0 then do; l = .array~new; do t over terms; if t[1] > 0 then l~append("ZQ9_"t[1] || t[3]); else l~append(t[2] || t[3]); end; text = text "ORDER BY" l~makeString("L", ", ") after; end
  columns = c
::method sources private                   /* FROM A X JOIN B ON ... -> .Array of .Array(name it has here, file), or .nil: not only files */
  use strict arg tail, files
  from = tail~substr(5); from = from~left(firstOf(as400SqlMasked(from), self~ENDS) - 1); out = .array~new
  do while from~strip \== ""
    masked = as400SqlMasked(from); p = firstOf(masked, "JOIN"); skip = 4; d = 0
    do i = 1 to masked~length; c = masked~subChar(i); if c == "(" then d += 1; else if c == ")" then d -= 1; else if c == "," & d = 0 then do; if i < p then do; p = i; skip = 1; end; leave; end; end
    one = from~left(p - 1); from = from~substr(p + skip); one = one~left(firstOf(as400SqlMasked(one), "ON INNER LEFT RIGHT FULL CROSS EXCEPTION USING") - 1)~strip
    if one~pos("(") > 0 | one == "" then return .nil
    n = bare(one~word(1)); a = one~word(2)~upper; if a == "AS" then a = one~word(3)~upper; if a == "" then a = n; file = .nil; do f over files; if f~name == n then file = f; end
    if file == .nil then return .nil; out~append(.array~of(a, file))
  end
  if out~items = 0 then return .nil; return out

/* SUM(C) + ID in a query with GROUP BY ID gives NULL in NoSQLServer up to v0.94-dev20, and SUM(C) + MIN(ID) the right sum: ID is the same in the whole group */
::routine besideSum
  use strict arg x, known
  masked = as400SqlMasked(x); if as400SqlWordAt(masked, "CASE") > 0 | masked~pos("SELECT ") > 0 then return x; sums = .false; out = ""; i = 1
  do while i <= x~length
    c = masked~subChar(i); if \isLetter(c) then do; out = out || x~subChar(i); i += 1; iterate; end
    e = i; do while isLetter(masked~substr(e, 1)~strip) | masked~substr(e, 1) == "."; e += 1; end; w = masked~substr(i, e - i)
    if masked~substr(e)~strip("L")~left(1) == "(" & wordPos(w, "SUM COUNT AVG MIN MAX") > 0 then do
      sums = .true; d = 0; k = e; do k = e to masked~length; if masked~subChar(k) == "(" then d += 1; if masked~subChar(k) == ")" then do; d -= 1; if d = 0 then leave; end; end; out = out || x~substr(i, k - i + 1); i = k + 1; iterate; end
    if w~left(1)~datatype("W") then out = out || w; else if masked~substr(e)~strip("L")~left(1) \== "(" & isColumn(known, w) then out = out || "MIN("w")"; else out = out || x~substr(i, e - i)
    i = e
  end
  if sums then return out; return x
/* HAVING ID = 1, a condition without a sum, gives no row in NoSQLServer up to v0.94-dev20.  Its columns are those of GROUP BY, so it means the same in WHERE */
::routine havingMoved
  use strict arg given
  masked = as400SqlMasked(given); h = as400SqlWordAt(masked, "HAVING"); g = as400SqlWordAt(masked, "GROUP"); if h = 0 | g = 0 | g > h then return given
  stop = firstOf(masked, "ORDER FETCH LIMIT OFFSET FOR WITH OPTIMIZE", h); condition = given~substr(h + 6, stop - h - 6)~strip; m = as400SqlMasked(condition); if m~pos("SELECT ") > 0 then return given
  parts = .array~new
  if as400SqlWordAt(m, "OR") > 0 | as400SqlWordAt(m, "BETWEEN") > 0 then parts~append(condition)
  else do; do forever; p = as400SqlWordAt(as400SqlMasked(condition), "AND"); if p = 0 then leave; parts~append(condition~left(p - 1)~strip); condition = condition~substr(p + 3)~strip; end; parts~append(condition); end
  stays = .array~new; goes = .array~new
  do p over parts; m = as400SqlMasked(p)~space(0); sums = .false; do f over .array~of("SUM(", "COUNT(", "AVG(", "MIN(", "MAX("); if m~pos(f) > 0 then sums = .true; end; if sums then stays~append(p); else goes~append("("p")"); end
  if goes~items = 0 then return given; w = as400SqlWordAt(masked, "WHERE"); if w > g then w = 0
  if w > 0 then head = given~left(w + 4) "("given~substr(w + 5, g - w - 5)~strip") AND"; else head = given~left(g - 1)~strip "WHERE"
  head = head goes~makeString("L", " AND ") given~substr(g, h - g); if stays~items > 0 then head = head "HAVING" stays~makeString("L", " AND "); return head given~substr(stop)

::routine isColumn
  use strict arg known, w
  if known \== .nil then return knownAs(known, w) \== .nil
  return wordPos(w, "NULL DISTINCT CURRENT DATE TIME TIMESTAMP USER CONCAT AS AND OR NOT IS IN LIKE BETWEEN") = 0
/* the same two in every query that stands within the statement: in brackets, and behind INSERT INTO */
::routine as400InnerQueries public
  use strict arg text
  done = text~length + 1
  do forever
    masked = as400SqlMasked(text); p = masked~left(done - 1)~lastPos("(SELECT "); if p = 0 then leave; done = p
    d = 0; do e = p to masked~length; if masked~subChar(e) == "(" then d += 1; if masked~subChar(e) == ")" then do; d -= 1; if d = 0 then leave; end; end; if e > masked~length then leave
    text = text~left(p) || grouped(text~substr(p + 1, e - p - 1)) || text~substr(e)
  end
  masked = as400SqlMasked(text); if masked~word(1) \== "INSERT" then return text; p = as400SqlWordAt(masked, "SELECT"); if p = 0 then return text; return text~left(p - 1) || grouped(text~substr(p))
::routine grouped
  use strict arg query
  query = havingMoved(query); masked = as400SqlMasked(query); f = as400SqlWordAt(masked, "FROM"); if f = 0 | as400SqlWordAt(masked, "GROUP") = 0 then return query
  list = query~substr(7, f - 7)~strip; how = ""; if wordPos(list~word(1)~upper, "DISTINCT ALL") > 0 then do; how = list~word(1)" "; list = list~subWord(2); end; out = .array~new
  do x over as400PartsOf(list); a = as400SqlWordAt(as400SqlMasked(x), "AS"); if a = 0 then out~append(besideSum(x, .nil)); else out~append(besideSum(x~left(a - 1)~strip, .nil) x~substr(a)); end
  return "SELECT" how || out~makeString("L", ", ") query~substr(f)

/* ORDER BY over a join is done here, as for a UNION: the database cannot be told there where NULL goes.  What the list does not show is added at its end.
 * -> .Array(the text, how many were added), or .nil: another query */
::routine sortedApart
  use strict arg text
  masked = as400SqlMasked(text); if masked~word(1) \== "SELECT" then return .nil; do w over .array~of("UNION", "EXCEPT", "INTERSECT"); if as400SqlWordAt(masked, w) > 0 then return .nil; end
  f = as400SqlWordAt(masked, "FROM"); if f = 0 then return .nil; o = as400SqlWordAt(masked, "ORDER", f); if o = 0 then return .nil; stop = firstOf(masked, "WHERE GROUP HAVING ORDER", f); m = masked~substr(f, stop - f); if as400SqlWordAt(m, "JOIN") = 0 then if as400PartsOf(m)~items < 2 then return .nil
  stop = firstOf(masked, "FETCH LIMIT OFFSET FOR WITH OPTIMIZE", o); order = text~substr(o, stop - o)~subWord(3); if as400SqlWordAt(as400SqlMasked(order), "NULLS") > 0 then return .nil; after = text~substr(stop)
  list = text~substr(7, f - 7)~strip; how = ""; if wordPos(list~word(1)~upper, "DISTINCT ALL") > 0 then do; how = list~word(1)" "; list = list~subWord(2); end; names = .set~new; n = 0; terms = .array~new; distinct = how~upper = "DISTINCT"
  do x over as400PartsOf(list); a = x~strip; k = a~words; if k > 1 then if "+-*/|(,"~pos(a~word(k - 1)~right(1)) > 0 then iterate; if a~word(k)~verify("()+-*/|'", "M") = 0 then names~put(bare(a~word(k))); end
  do t over as400PartsOf(order)
    t = t~strip; way = ""; if wordPos(t~word(t~words)~upper, "ASC DESC") > 0 then do; way = " "t~word(t~words); t = t~subWord(1, t~words - 1); end
    if t~datatype("W") | t~pos(".") = 0 & names~hasIndex(t~upper) then nop
    else if distinct then t = bare(t)
    else do; n += 1; list = list"," t "AS ZQ9_H"n; t = "ZQ9_H"n; end
    terms~append(t || way)
  end
  return .array~of("SELECT" how || list text~substr(f, o - f)~strip "ORDER BY" terms~makeString("L", ", ") after, n)

/* ---- UNION, UNION ALL, EXCEPT, INTERSECT: each part is a query of its own, and the whole is put together here ---- */
::class As400SetQuery public
::attribute parts get
::attribute hidden get                     /* so many columns at the end are there for ORDER BY only; -1: this is no such query */
::method init
  expose parts ways order skip take hidden
  use strict arg text
  hidden = -1; new = sortedApart(text); if new \== .nil then do; text = new[1]; hidden = new[2]; end
  parts = .array~new; ways = .array~new; order = .array~new; skip = 0; take = -1
  do forever
    masked = as400SqlMasked(text); p = 0; do w over .array~of("UNION", "EXCEPT", "INTERSECT"); q = as400SqlWordAt(masked, w); if q > 0 & (p = 0 | q < p) then do; p = q; op = w; end; end; if p = 0 then leave
    parts~append(text~left(p - 1)~strip); text = text~substr(p + op~length)~strip; if text~word(1)~upper == "ALL" then do; op = op "ALL"; text = text~subWord(2); end; else if text~word(1)~upper == "DISTINCT" then text = text~subWord(2); ways~append(op)
  end
  if ways~items = 0 & self~hidden < 0 then return
  if ways~hasItem("EXCEPT ALL") | ways~hasItem("INTERSECT ALL") then call as400Escape "SQL0084", "EXCEPT ALL and INTERSECT ALL are not modelled."
  masked = as400SqlMasked(text); stop = firstOf(masked, "ORDER FETCH LIMIT OFFSET FOR WITH OPTIMIZE"); rest = text~substr(stop); text = text~left(stop - 1)~strip; parts~append(text)
  do i = 1 to parts~items; p = parts[i]; if p~left(1) == "(" & p~right(1) == ")" then parts[i] = p~substr(2, p~length - 2)~strip; if parts[i]~word(1)~upper \== "SELECT" then call as400Escape "SQL0104", "'"parts[i]~word(1)"' is not valid beside" ways[1]"."; end
  masked = as400SqlMasked(rest); o = as400SqlWordAt(masked, "ORDER"); if o > 0 then do; stop = firstOf(masked, "FETCH LIMIT OFFSET FOR WITH OPTIMIZE"); order = as400PartsOf(rest~substr(o, stop - o)~subWord(3)); rest = rest~substr(stop); end
  w = rest~upper~makeArray(" "); i = 1; u = rest~upper~space
  p = u~wordPos("OFFSET"); if p > 0 then do; skip = u~word(p + 1); u = u~delWord(p, 3); end
  p = u~wordPos("FETCH"); if p > 0 then do; take = u~word(p + 2); if \take~datatype("W") then do; take = 1; u = u~delWord(p, 4); end; else u = u~delWord(p, 5); end
  p = u~wordPos("LIMIT"); if p > 0 then do; take = u~word(p + 1); u = u~delWord(p, 2); end
  if \skip~datatype("W") | \take~datatype("W") then call as400Escape "SQL0104", "'"rest"' is not valid."
/* answers: .Array of .Array(columns, rows), one for each part -> .Array(columns, rows) */
::method together
  expose parts ways order skip take
  use strict arg answers
  columns = .array~new; wide = "SMALLINT INTEGER BIGINT NUMERIC DECIMAL"
  do a over answers; if a[1]~items \= answers[1][1]~items then call as400Escape "SQL0421", "The parts of" ways[1] "do not have the same number of columns."; end
  do i = 1 to answers[1][1]~items
    first = answers[1][1][i]; best = first; long = best~length; places = best~decimals
    do a over answers; c = a[1][i]; x = wide~wordPos(self~typeIn(a, i)); y = wide~wordPos(self~typeIn(answers[1], i)); if (x = 0) \== (y = 0) then call as400Escape "SQL0415", "Column" i "is a number in one part and a text in another."; if x > wide~wordPos(best~typeName) then best = .As400SqlColumn~new(c~name, wide~word(x), c~length, c~decimals); long = max(long, c~length); places = max(places, c~decimals); end
    c = .As400SqlColumn~new(first~name, best~typeName, long, places); c~alias = first~alias; c~expression = first~expression; columns~append(c)
  end
  lists = .array~new; do a over answers; lists~append(a[2]); end; op = ways~copy
  do while op~hasItem("INTERSECT"); k = op~index("INTERSECT"); lists[k] = self~joined("INTERSECT", lists[k], lists[k + 1], columns); lists~delete(k + 1); op~delete(k); end
  rows = lists[1]; do k = 1 to op~items; rows = self~joined(op[k], rows, lists[k + 1], columns); end
  if order~items > 0 then do
    keys = .array~new
    do t over order
      down = t~word(t~words)~upper == "DESC"; if wordPos(t~word(t~words)~upper, "ASC DESC") > 0 then t = t~subWord(1, t~words - 1); n = 0
      if t~datatype("W") then n = t; else do i = 1 to columns~items while n = 0; if columns[i]~label(i) == t~upper then n = i; end
      if n < 1 | n > columns~items then call as400Escape "SQL0125", "ORDER BY" t": it is no column of the result."; keys~append(.array~of(n, down, wide~wordPos(columns[n]~typeName) > 0))
    end
    rows = rows~copy; rows~stableSortWith(.As400RowOrder~new(keys))
  end
  if self~hidden > 0 then columns = columns~section(1, columns~items - self~hidden)
  if skip = 0 & take < 0 then return .array~of(columns, rows); last = rows~items; if take >= 0 then last = min(last, skip + take); return .array~of(columns, rows~section(skip + 1, max(0, last - skip)))
::method typeIn private                    /* what was computed has sometimes no known type: then its values tell */
  use strict arg a, i
  c = a[1][i]; if c~typeName \== "VARCHAR" | c~length \= 256 | c~expression~verify(" +-*/(", "M") = 0 then return c~typeName
  some = .false; do r over a[2]; if r[i] == .nil then iterate; some = .true; if \r[i]~datatype("N") then return "VARCHAR"; end; return word("VARCHAR DECIMAL", 1 + some)
::method joined private
  use strict arg op, left, right, columns
  rows = .array~new; if op == "UNION ALL" then do; rows~appendAll(left); rows~appendAll(right); return rows; end
  seen = .set~new; there = .set~new; all = left; if op == "UNION" then do; all = left~copy; all~appendAll(right); end; else do r over right; there~put(self~keyOf(r, columns)); end
  do r over all; k = self~keyOf(r, columns); if seen~hasIndex(k) then iterate; if op \== "UNION" then if there~hasIndex(k) \== (op == "INTERSECT") then iterate; seen~put(k); rows~append(r); end
  return rows
::method keyOf private
  use strict arg r, columns
  numeric digits 40; k = ""
  do i = 1 to columns~items; v = r[i]; if v == .nil then do; k = k || "00"x"N"; iterate; end; if wordPos(columns[i]~typeName, "SMALLINT INTEGER BIGINT NUMERIC DECIMAL") > 0 & v~datatype("N") then do; v = v + 0; if v~pos(".") > 0 & v~pos("E") = 0 then v = v~strip("T", "0")~strip("T", "."); end; else v = v~strip("T"); k = k || "00"x"V"v; end
  return k
::class As400RowOrder public subclass Comparator
::method init
  expose keys
  use strict arg keys
::method compare                           /* NULL is the highest, as in Db2 */
  expose keys
  use arg a, b
  numeric digits 40
  do k over keys
    x = a[k[1]]; y = b[k[1]]; c = 0
    select; when x == .nil then c = y \== .nil; when y == .nil then c = -1; when k[3] & x~datatype("N") & y~datatype("N") then c = sign(x - y); when x~strip("T") << y~strip("T") then c = -1; when x~strip("T") >> y~strip("T") then c = 1; otherwise nop; end
    if k[2] then c = -c; if c \= 0 then return c
  end
  return 0

/* ---- functions of Db2 that the database does not have; its registry is one for the process ---- */
::class As400SqlFunctions public
::constant LIST "ABS:1:1 ABSVAL:1:1 MOD:2:2 SIGN:1:1 CEILING:1:1 CEIL:1:1 FLOOR:1:1 ZQ9INT:1:1 ZQ9DIV:2:2 POWER:2:2 SQRT:1:1 INTEGER:1:1 INT:1:1 BIGINT:1:1 ZQ9COALESCE:2:254 ZQ9NULLIF:2:2"
::method install class
  expose installed
  if installed == .true then return; installed = .true; me = self~new
  do f over self~LIST~makeArray(" "); parse var f n ":" least ":" most; if \.SQLFunctionRegistry~has(n) then call registered n, me, least, most; end
::method number private
  use strict arg v
  if \v~datatype("N") then raise syntax 93.900 array("SQL0420: '"v"' is no number."); return v
::method sqlFunction
  use strict arg name, values, references
  numeric digits 31; a = values[1]; b = values[2]
  if name == "ZQ9COALESCE" then do; do i = 1 to values~size; if values[i] \== .nil then return values[i]; end; return .nil; end
  if name == "ZQ9NULLIF" then do; if a == .nil | b == .nil then return a; if a~datatype("N") & b~datatype("N") then do; if a = b then return .nil; end; else if a~strip("T") == b~strip("T") then return .nil; return a; end
  if a == .nil then return .nil; a = self~number(a~string~strip)
  select case name
    when "ABS", "ABSVAL" then return abs(a)
    when "SIGN" then return sign(a)
    when "CEILING", "CEIL" then return trunc(a) + (a > trunc(a))
    when "FLOOR" then return trunc(a) - (a < trunc(a))
    when "INTEGER", "INT", "BIGINT", "ZQ9INT" then return trunc(a)
    when "SQRT" then do; if a < 0 then raise syntax 93.900 array("SQL0802: SQRT of a number below zero."); return rxcalcsqrt(a, 15) + 0; end
    otherwise nop
  end
  if b == .nil then return .nil; b = self~number(b~string~strip)
  if name == "POWER" then do; if \b~datatype("W") then raise syntax 93.900 array("SQL0084: POWER with an exponent that is no whole number is not modelled."); return a ** b; end
  if name == "ZQ9DIV" then do; if b = 0 then raise syntax 93.900 array("SQL0802: Division by zero."); return a % b; end
  if b = 0 then raise syntax 93.900 array("SQL0802: MOD by zero."); return a // b
::routine registered
  use strict arg name, provider, least, most
  signal on syntax; .SQLFunctionRegistry~register(name, provider, least, most)
syntax: return
/* N / 2 between whole numbers is a whole number, its remainder is lost: IBM's page rbafz2intoper (v0.1-dev92; before, 7 / 2 gave 3.5).  A packed or zoned number
   without decimals is no integer for SQL, and its division has decimals.  known: the columns of the files */
::routine as400WholeDivision public
  use strict arg text, known
  if text~pos("/") = 0 then return text; text = as400CaseAtoms(text); from = 1      /* CASE ... END / 2 kept its fraction until v0.1-dev93 */
  do forever
    m = as400SqlMasked(text); p = m~pos("/", from); if p = 0 then return text; from = p + 1; if p = 1 | p = m~length then iterate; if isName(m~substr(p - 1, 1)) & isName(m~substr(p + 1, 1)) then if nameBefore(m, p) then iterate           /* LIB/FILE */
    s = atomBefore(m, p - 1); do while s > 1; b = m~left(s - 1)~strip("T"); if b~right(1) \== "*" & b~right(1) \== "/" then leave; t = atomBefore(m, b~length - 1); if t = 0 then leave; s = t; end
    e = atomAfter(m, p + 1); if s = 0 | e = 0 then iterate; left = text~substr(s, p - s)~strip; right = text~substr(p + 1, e - p)~strip; if \as400IsWhole(left, known) | \as400IsWhole(right, known) then iterate
    text = text~left(s - 1) || "ZQ9DIV(" || left || "," right || ")" || text~substr(e + 1); from = s + 7
  end
::routine nameBefore                       /* does a name of a file begin before this stroke: behind FROM, JOIN, INTO, UPDATE, a comma of FROM? */
  use strict arg m, p
  s = p - 1; do while s > 0; if \isName(m~subChar(s)) then leave; s -= 1; end; b = m~left(s)~strip("T"); w = b~word(max(1, b~words)); if wordPos(w, "FROM JOIN INTO UPDATE TABLE") > 0 then return .true; if b~right(1) \== "," then return .false
  d = 0; i = b~length; do while i > 0; c = b~subChar(i); if c == ")" then d += 1; else if c == "(" then do; d -= 1; if d < 0 then return .false; end; else if d = 0 & isName(c) then do; z = i; do while z > 1; if \isName(b~subChar(z - 1)) then leave; z -= 1; end; w = b~substr(z, i - z + 1); if w == "FROM" then return .true; if wordPos(w, "SELECT WHERE GROUP ORDER HAVING VALUES SET BY") > 0 then return .false; i = z; end; i -= 1; end; return .false
::routine isName
  use strict arg c
  return isLetter(c) | c == "."
::routine atomBefore                       /* where the operand begins that ends at or before a place; 0: none */
  use strict arg m, e
  do while e > 0; if m~subChar(e) \== " " then leave; e -= 1; end; if e < 1 then return 0; s = e; c = m~subChar(s)
  if c == ")" then do; d = 0; do while s > 0; x = m~subChar(s); if x == ")" then d += 1; if x == "(" then do; d -= 1; if d = 0 then leave; end; s -= 1; end; if s < 1 then return 0; do while s > 1; if \isName(m~subChar(s - 1)) then leave; s -= 1; end; return s; end
  do while s > 0; if \isName(m~subChar(s)) then leave; s -= 1; end; if s = e then return 0; return s + 1
::routine atomAfter                        /* where the operand ends that begins at or behind a place; 0: none */
  use strict arg m, e
  do while e <= m~length; if m~subChar(e) \== " " then leave; e += 1; end; if e > m~length then return 0; if m~subChar(e) == "-" then e += 1; s = e; do while e <= m~length; if \isName(m~subChar(e)) then leave; e += 1; end
  if e <= m~length then if m~subChar(e) == "(" then do; d = 0; do while e <= m~length; x = m~subChar(e); if x == "(" then d += 1; if x == ")" then do; d -= 1; if d = 0 then return e; end; e += 1; end; return 0; end; if e = s then return 0; return e - 1
/* CASE ... END beside a sign gets brackets: the database takes it for no operand without them.  Since v0.1-dev87 */
::routine as400CaseAtoms public
  use strict arg text
  from = 1
  do forever
    masked = as400SqlMasked(text); s = caseWord(masked, "CASE", from); if s = 0 then return text; from = s + 4; d = 1; i = from; e = 0
    do while e = 0; c = caseWord(masked, "CASE", i); x = caseWord(masked, "END", i); if x = 0 then return text; if c > 0 & c < x then do; d += 1; i = c + 4; iterate; end; d -= 1; i = x + 3; if d = 0 then e = x + 2; end
    before = masked~left(s - 1)~strip("T")~right(1); after = masked~substr(e + 1)~strip("L")~left(1); if "+-*/|"~pos(before) = 0 then if "+-*/|"~pos(after) = 0 then iterate
    text = text~left(s - 1)"("text~substr(s, e - s + 1)")"text~substr(e + 1); from = s + 5
  end
::routine caseWord                         /* in brackets or not */
  use strict arg masked, word, from
  p = masked~pos(word, from)
  do while p > 0; b = " "; if p > 1 then b = masked~subChar(p - 1); if \isLetter(b) & \isLetter(masked~substr(p + word~length, 1)~strip) then return p; p = masked~pos(word, p + 1); end; return 0
/* COALESCE, VALUE, IFNULL and NULLIF in WHERE and ON: the database has them in a list of SELECT only */
::routine as400WhereFunctions public
  use strict arg text
  masked = as400SqlMasked(text); if masked~pos("COALESCE") + masked~pos("NULLIF") + masked~pos("VALUE") + masked~pos("IFNULL") = 0 then return text
  clause = .array~of(""); cases = .array~new; d = 1; i = 1; out = .MutableBuffer~new
  do while i <= masked~length
    c = masked~subChar(i); if c == "(" then do; d += 1; clause[d] = clause[d - 1]; end; else if c == ")" then d = max(1, d - 1)
    if \isLetter(c) then do; out~append(text~subChar(i)); i += 1; iterate; end
    e = i; do while isLetter(masked~substr(e, 1)~strip); e += 1; end; w = masked~substr(i, e - i); new = text~substr(i, e - i)
    if wordPos(w, "SELECT WHERE ON HAVING SET GROUP ORDER FROM JOIN VALUES") > 0 then clause[d] = w
    else if w == "CASE" then cases~append(clause[d])       /* the condition behind WHEN is one, too (v0.1-dev87) */
    else if w == "WHEN" then clause[d] = "WHERE"
    else if (w == "THEN" | w == "ELSE" | w == "END") & cases~items > 0 then do; clause[d] = cases~lastItem; if w == "END" then ignore = cases~delete(cases~last); end
    else if masked~substr(e)~strip("L")~left(1) == "(" & wordPos(clause[d], "WHERE ON") > 0 then do; if wordPos(w, "COALESCE VALUE IFNULL") > 0 then new = "ZQ9COALESCE"; if w == "NULLIF" then new = "ZQ9NULLIF"; end
    out~append(new); i = e
  end
  return out~string
::requires "rxmath" LIBRARY
