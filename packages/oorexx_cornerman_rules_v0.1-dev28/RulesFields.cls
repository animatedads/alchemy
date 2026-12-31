/* RulesFields.cls -- the words of an endpoint: its fields, their types and
 *  limits, and the facts of a request read against them.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23.
 *  oorexx_cornerman_rules. The rule engine is oorexx_business_rules, by
 *  ChatGPT; its shared bindings carry numbers only, so RulesBindings gives
 *  its languages numbers (true/false as 1/0, a date as YYYYMMDD) and gives the
 *  languages of this package the typed value. */
::options digits 34
::requires "business_rules.cls"
::requires "json.cls"
::requires "RulesText.cls"

::class RulesField public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-23"
::attribute name get
::attribute type get
::attribute values get
::attribute min get
::attribute max get
::attribute whole get
::attribute columns get
::attribute list get
::attribute partOf get          /* the list of which this is one item, or "" */
::attribute item get            /* that item, as it is written */
::attribute counts get          /* or: the number of its items */
::attribute sums get            /* or: a number worked out from rows: op, columns, where */
::attribute default get         /* of a column: what a row counts as that does not have it, or .nil */
::attribute extra get           /* columns in the last rows that are not known */
::constant listMost 1000
::constant known "name type values min max whole columns list combine title description unit ordered default partOf item counts sums"
::attribute most            /* how many items or rows one call may send */
::attribute ordered get         /* values run from low to high: >= "likely" can be asked */
::attribute problem get

/* d: name, type, and by type values, min, max, whole, columns, list */
::method init
  expose name type values min max whole columns list problem ordered partOf item counts sums cells extra most default
  use strict arg d, column = .false
  most = self~listMost; partOf = ""; item = ""; counts = .false; sums = .nil; cells = .directory~new; extra = .array~new
  default = .nil; problem = ""; name = ""; type = ""; values = .nil; min = ""; max = ""; whole = .false; columns = .nil; list = .false; ordered = .false
  if \d~isA(.Directory) then do; problem = "a field is not an object"; return; end
  /* the name first, so that a problem can say whose it is */
  of_ = ""; if d["name"] \== .nil then of_ = d["name"]~string
  do k over d~allIndexes; if wordpos(k, self~known) = 0 then do; problem = strip(of_ "has a property that is not known:") k "(known:" self~known~changeStr(" partOf item counts sums", "") || ")"; return; end; end
  if \self~class~word(d["name"]) then do; problem = "a field has no usable name"; return; end
  name = d["name"]~string
  if d["type"] == .nil then do; problem = name "has no type"; return; end
  type = d["type"]~string~upper
  if wordpos(type, "NUMBER STRING BOOLEAN DATE RELATION ROWS") = 0 then do; problem = name "has a type that is not known:" type "(NUMBER, STRING, BOOLEAN, DATE or ROWS)"; return; end
  if d["whole"] \== .nil then whole = d["whole"]~string == 1
  if d["ordered"] \== .nil then ordered = d["ordered"]~string == 1
  if d["default"] \== .nil & \column then do; problem = name "has a default, and that is for a column of rows. A parameter that is left out is missing: say in a rule what holds then"; return; end
  if ordered & (type \== "STRING" | d["values"] == .nil) then do; problem = name "is ordered: it must be a STRING with values, the lowest first"; return; end
  if d["list"] \== .nil then list = d["list"]~string == 1
  if d["partOf"] \== .nil then do; partOf = d["partOf"]~string; if d["counts"] \== .nil then counts = .true; if d["sums"] \== .nil then sums = d["sums"]; if \counts then item = d["item"]~string; end
  if type == "ROWS" then do
    list = .true; c = d["columns"]; if \c~isA(.Array) then do; problem = name "has rows and needs columns: a list of name and type"; return; end
    if c~items = 0 | c~items > 16 then do; problem = name "needs 1 to 16 columns"; return; end
    columns = .array~new
    do x over c
      f = .RulesField~new(x, .true); if f~problem \== "" then do; problem = name || ": a column:" f~problem; return; end
      if wordpos(f~type, "NUMBER STRING BOOLEAN DATE") = 0 | f~list | f~partOf \== "" then do; problem = name || ": the column" f~name "is not one value"; return; end
      if f~name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_" || xrange("80"x, "FF"x)) > 0 | f~name~left(1)~datatype("W") | wordpos(f~name~lower, "and or not where in is true false") > 0 then do; problem = name || ": the name of a column is one word, and not" f~name; return; end
      if cells~hasIndex(f~name) then do; problem = name "has the column" f~name "twice"; return; end
      cells[f~name] = f; columns~append(f~name)
    end
    return
  end
  if type == "RELATION" then do
    c = d["columns"]
    if \c~isA(.Array) then do; problem = name "is a RELATION and needs columns"; return; end
    if c~items = 0 | c~items > 16 then do; problem = name "needs 1 to 16 columns"; return; end
    columns = .array~new; do x over c; columns~append(x~string); end
    return
  end
  do k over .array~of("min", "max")
    if d[k] == .nil then iterate
    if type \== "NUMBER" & type \== "DATE" then do; problem = name "is" type "and cannot have" k; return; end
    r = self~class~typed(type, d[k])
    if r[1] \== "OK" then do; problem = name k":" r[2]; return; end
    if k == "min" then min = r[2]; else max = r[2]
  end
  if min \== "" & max \== "" then if min > max then do; problem = name "has min above max"; return; end
  if d["values"] \== .nil then do
    if \d["values"]~isA(.Array) then do; problem = name "values is not a list"; return; end
    if d["values"]~items = 0 then do; problem = name "values is empty"; return; end
    values = .array~new
    do v over d["values"]
      r = self~class~typed(type, v)
      if r[1] \== "OK" then do; problem = name "values:" r[2]; return; end
      if \values~hasItem(r[2]) then values~append(r[2])
    end
  end
  if d["default"] \== .nil then do; r = self~read(d["default"]); if r[1] \== "OK" then do; problem = name "default:" r[2]; return; end; default = r[2]; end

/* the columns that every row must have */
::method needed
  expose columns cells
  a = .array~new; do c over columns; if cells[c]~default == .nil then a~append(c); end; return a
/* the field of a column, or .nil */
::method cellOf
  expose cells
  use strict arg c
  return cells[c]
/* one row: column -> value. A column that is not there has its default, and without one the row is wrong */
::method row private
  expose columns cells extra
  use strict arg v
  if \v~isA(.Directory) then return .array~of("WRONG", "a row is an object with" columns~makeString("L", ", "))
  a = .directory~new
  do c over columns; if v[c] == .nil then do; if cells[c]~default == .nil then return .array~of("WRONG", "has no" c); a[c] = cells[c]~default; iterate; end; r = cells[c]~read(v[c]); if r[1] \== "OK" then return .array~of(r[1], c || ":" r[2]); a[c] = r[2]; end
  do c over v~allIndexes; if \cells~hasIndex(c) then if \extra~hasItem(c) & extra~items < 20 then extra~append(c); end
  return .array~of("OK", a)

/* the place of a value of an ordered field; other values stand for themselves */
::method rank
  expose ordered values
  use strict arg v
  if ordered then return values~index(v)
  return v

::method word class
  use strict arg n
  if n == .nil then return .false
  if n~isA(.Collection) then return .false
  s = n~string
  if s~strip \== s | s == "" | s~length > 120 then return .false
  return s~verify('|"#' || "0A0D09"x, "match") = 0

/* a JSON value or text as one of our types: OK and the normal form, or
   WRONG and why. A quoted "18" is text, not a number. */
::method typed class
  use strict arg type, v
  if v == .nil then return .array~of("WRONG", "no value")
  bool = v~isA(.JSONBoolean); quoted = v~isA(.JsonString)
  if \v~isA(.String) & \bool & \quoted then return .array~of("WRONG", "a" type "was expected, not a list or an object")
  s = v~string
  select
    when type == "NUMBER" then do
      if bool | quoted | \s~datatype("N") then return .array~of("WRONG", "a number was expected, not" self~show(v))
      if s~length > 40 then return .array~of("WRONG", "a number of more than 34 digits")
      return .array~of("OK", s / 1)
    end
    when type == "BOOLEAN" then do
      if bool then do; if s == 1 then return .array~of("OK", "true"); return .array~of("OK", "false"); end
      if s == "true" | s == "false" then return .array~of("OK", s)
      return .array~of("WRONG", "true or false was expected, not" self~show(v))
    end
    when type == "DATE" then do
      t = self~date(s)
      if t == "" then return .array~of("WRONG", "a date YYYY-MM-DD was expected, not" self~show(v))
      return .array~of("OK", t)
    end
    otherwise do
      if bool | (v~class~id == "String" & \quoted & s~datatype("N")) then return .array~of("WRONG", "text in quotation marks was expected, not" self~show(v))
      return .array~of("OK", .RulesText~nfc(s))
    end
  end

::method show class
  use strict arg v
  if v~isA(.JSONBoolean) then do; if v~string == 1 then return "true"; return "false"; end
  if v~isA(.JsonString) then return '"' || v~string || '"'
  return v~string

/* 2026-12-23 or 20261223 to 20261223, or "" */
::method date class
  use strict arg s
  t = s
  if s~length = 10 then do
    if s~subchar(5) \== "-" | s~subchar(8) \== "-" then return ""
    t = s~changeStr("-", "")
  end
  if t~length \= 8 | \t~datatype("W") | t~verify("0123456789") > 0 then return ""
  y = t~left(4); m = t~substr(5, 2); d = t~right(2)
  if y < 1 | m < 1 | m > 12 | d < 1 then return ""
  last = word("31 28 31 30 31 30 31 31 30 31 30 31", m)
  if m = 2 then if (y // 4 = 0 & y // 100 \= 0) | y // 400 = 0 then last = 29
  if d > last then return ""
  return t

/* a value of this field, in its limits? OK and the normal form, or why not */
::method read
  expose name type values min max whole columns
  use strict arg v
  if type == "RELATION" then return self~rows(v)
  if type == "ROWS" then return self~row(v)
  r = self~class~typed(type, v)
  if r[1] \== "OK" then return r
  x = r[2]
  if whole then if \x~datatype("W") then return .array~of("OUTSIDE", x "is not a whole number")
  if min \== "" then if x < min then return .array~of("OUTSIDE", self~class~pretty(type, x) "is below" self~class~pretty(type, min))
  if max \== "" then if x > max then return .array~of("OUTSIDE", self~class~pretty(type, x) "is above" self~class~pretty(type, max))
  if values \== .nil then if \values~hasItem(x) then return .array~of("OUTSIDE", self~class~pretty(type, x) "is not one of" self~choices)
  return r

/* what a caller gives: a list of values, or one value. The items are in the order given */
::method given
  expose type list extra most
  use strict arg v
  extra = .array~new; what = "item"; if type == "ROWS" then what = "row"
  if \list | type == "RELATION" then return self~read(v)
  if \v~isA(.Array) then return .array~of("WRONG", "a list was expected, also for one" word("value row", 1 + (type == "ROWS")) || ": [...]")
  if v~items > most then return .array~of("OUTSIDE", "more than" most what || "s")
  out = .array~new
  do i = 1 to v~size
    if v[i] == .nil then return .array~of("WRONG", what i "has no value")
    r = self~read(v[i]); if r[1] \== "OK" then return .array~of(r[1], what i || ":" r[2]); out~append(r[2])
  end
  return .array~of("OK", out)

/* tags has "red", or that it does not */
::method hasItem class
  use strict arg l, type, x, yes
  if type == "STRING" then x = '"' || x || '"'; if yes then return l "has" x; return l "does not have" x
::method rows private
  expose columns
  use strict arg v
  if \v~isA(.Array) then return .array~of("WRONG", "a list of rows was expected")
  if v~items > 2048 then return .array~of("OUTSIDE", "more than 2048 rows")
  out = .array~new
  do row over v
    a = .array~new
    if row~isA(.Directory) then do c over columns
      if row[c] == .nil then return .array~of("WRONG", "a row has no" c)
      a~append(row[c]~string)
    end
    else if row~isA(.Array) then do
      if row~items \= columns~items then return .array~of("WRONG", "a row does not have" columns~items "values")
      do x over row; a~append(x~string); end
    end
    else return .array~of("WRONG", "a row is not a list or an object")
    out~append(a)
  end
  return .array~of("OK", out)

::method choices
  expose type values min max columns cells most
  if type == "ROWS" then do; a = .array~new; do c over columns; x = c "(" || cells[c]~choices || ")"; if cells[c]~default \== .nil then x = x || ", left out it is" self~class~pretty(cells[c]~type, cells[c]~default); a~append(x); end; t = "rows with" a~makeString("L", ", "); if most < self~listMost then t = "up to" most t; return t; end
  if type == "BOOLEAN" then return "true, false"
  if values \== .nil then do; a = .array~new; do v over values; a~append(self~class~pretty(type, v)); end; return a~makeString("L", ", "); end
  if min \== "" & max \== "" then return self~class~pretty(type, min) "to" self~class~pretty(type, max)
  if min \== "" then return self~class~pretty(type, min) "or more"
  if max \== "" then return self~class~pretty(type, max) "or less"
  return "any" type~lower

::method pretty class
  use strict arg type, v
  select
    when type == "DATE" then return v~left(4)"-"v~substr(5, 2)"-"v~right(2)
    when type == "STRING" then return '"' || v || '"'
    otherwise return v~string
  end

/* every value, when there are few enough to try them all; else .nil */
::method all
  expose type values min max whole
  if type == "BOOLEAN" then return .array~of("true", "false")
  if values \== .nil then return values~copy
  if type == "NUMBER" & whole & min \== "" & max \== "" then if max - min <= 64 then do
    a = .array~new; do i = min~ceiling to max~floor; a~append(i); end
    return a
  end
  return .nil

/* ------------------------------------------------------------------------ */
/* The names a rule may use. The engine's own languages call paths, binding
   and examine; they see numbers. Ours call field and value. */
::class RulesBindings public subclass RuleBindings
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-23"
::method init
  expose fields derived
  use strict arg fields, derived
  self~init:super
/* name -> array of the rule that gives it and the output it reads */
::method derived
  expose derived
  return derived
::method field
  expose fields
  use strict arg name
  return fields[name]
::method names
  expose fields
  return fields~allIndexes~sort
::method paths
  expose fields
  a = .array~new
  do n over fields~allIndexes~sort; if wordpos(fields[n]~type, "NUMBER BOOLEAN DATE") > 0 then a~append(n); end
  return a
::method binding
  expose fields
  use strict arg path
  if \fields~hasIndex(path) then return .nil
  if wordpos(fields[path]~type, "NUMBER BOOLEAN DATE") = 0 then return .nil
  return .array~of("FACTS", path, "NUMBER")
/* OK and the typed value, or UNKNOWN */
::method value
  expose derived
  use strict arg path, objects
  if derived~hasIndex(path) then do
    d = derived[path]
    key = "RULE:" || d[1]
    if \objects~hasIndex(key) then return .array~of("UNKNOWN", path)
    v = .RulesReading~of(objects[key], d[2])
    if v == .nil then return .array~of("UNKNOWN", path)
    f = self~field(path)~read(v)
    if f[1] \== "OK" then return .array~of("ERROR", path f[2])
    return f
  end
  facts = objects["FACTS"]
  if \facts~hasIndex(path) then return .array~of("UNKNOWN", path)
  return .array~of("OK", facts[path])
::method examine
  use strict arg path, objects
  f = self~field(path)
  if f == .nil then return .array~of("ERROR", "UNBOUND_PATH")
  r = self~value(path, objects)
  if r[1] \== "OK" then return r
  if f~type == "BOOLEAN" then return .array~of("OK", (r[2] == "true"))
  return r
::method relationNames
  expose fields
  a = .array~new
  do n over fields~allIndexes~sort; if fields[n]~type == "RELATION" then a~append(n); end
  return a
::method relationArity
  use strict arg name
  f = self~field(name)
  if f == .nil then return 0
  if f~type \== "RELATION" then return 0
  return f~columns~items
::method examineRelation
  use strict arg name, objects
  if self~relationArity(name) = 0 then return .array~of("ERROR", "UNBOUND_RELATION")
  return self~value(name, objects)

/* What a rule said, whatever its language: one plain value, or .nil when it
   said nothing. A table can give several outputs: name one, or "". */
::class RulesReading public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-23"
::method of class
  use strict arg result, output = ""
  if result == .nil then return .nil
  if result~status \== "OK" then return .nil
  if result~hasMethod("OUTPUTS") then do
    if result~outputs == .nil then return .nil
    if output == "" then do; if result~outputs~items \= 1 then return .nil; return result~outputs[result~outputs~allIndexes[1]]; end
    return result~outputs[output]
  end
  v = result~value
  if v == .nil then return .nil
  if v~isA(.Array) then do; if v~items > 0 then return "true"; return "false"; end     /* a query: did anything match? */
  if \v~isA(.String) then do; if v~hasMethod("STATE") then return v~state; return .nil; end
  if result~hasMethod("VALUEKIND") then if result~valueKind == "BOOLEAN" then do; if v = 1 then return "true"; return "false"; end
  return v
