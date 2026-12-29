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
    if x == "*" | x~right(2) == ".*" then do; do k over known; if x == "*" | k~table == "" | x~upper~abbrev(k~table || ".") then out~append(k~copy); end; iterate; end
    as = ""; n = x~words; if n > 1 & x~right(1) \== ")" then do; w = x~word(n); if w~strip("B", '"')~verify(letters) = 0 & (n = 2 | x~word(n - 1)~upper == "AS") then do; as = w~strip("B", '"'); if x~word(n - 1)~upper == "AS" then x = x~subWord(1, n - 2); else x = x~subWord(1, n - 1); end; end
    c = .nil; if x~verify(letters) = 0 then c = knownAs(known, x); if c \== .nil then do; c = c~copy; c~expression = x; c~alias = as; out~append(c); iterate; end
    u = x~upper~space(0); parse var u f "(" a; a = a~strip("T", ")"); d = knownAs(known, a)
    select
      when f == "COUNT" then c = .As400SqlColumn~new(x, "INTEGER", 10)
      when wordPos(f, "MIN MAX") > 0 & d \== .nil then c = .As400SqlColumn~new(x, d~typeName, d~length, d~decimals)
      when f == "SUM" & d \== .nil then c = .As400SqlColumn~new(x, "DECIMAL", 31, d~decimals)
      when f == "AVG" & d \== .nil then c = .As400SqlColumn~new(x, "DECIMAL", 31, 10)
      when x~datatype("W") & x~length < 10 then c = .As400SqlColumn~new(x, "INTEGER", 10)
      otherwise                             /* figures only: a decimal number; anything else is text */
        t = "VARCHAR"; e = 0; if x~pos("'") + x~pos("(") + x~pos("|") = 0 then do; t = "DECIMAL"; do w over x~translate("       ", "+-*/(),")~makeArray(" "); if w == "" then iterate; if w~datatype("N") then do; q = w~pos("."); if q > 0 then e += w~length - q; iterate; end; d = knownAs(known, w); if d == .nil then t = "VARCHAR"; else if wordPos(d~typeName, "CHAR VARCHAR TIMESTAMP") > 0 then t = "VARCHAR"; else e += d~decimals; end; if x~pos("/") > 0 then e = 15; end
        if t == "DECIMAL" then c = .As400SqlColumn~new(x, "DECIMAL", 31, min(e, 15)); else c = .As400SqlColumn~new(x, "VARCHAR", 256)
    end
    c~expression = x; c~alias = as; out~append(c)
  end
  return out
::routine knownAs public                    /* a name of the statement among the known columns, or .nil */
  use strict arg known, x
  u = x~upper; p = max(u~lastPos("."), u~lastPos("/")); t = ""; if p > 0 then t = u~left(p - 1); u = u~substr(p + 1)
  do k over known; if k~name == u & (t == "" | k~table == "" | k~table == t) then return k; end
  if t \== "" then do k over known; if k~name == u then return k; end; return .nil
