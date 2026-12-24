/* RulesTests.cls -- the test in one cell of a table or one line of a rule's
 *  scope: -   18   >= 18   [18..65)   "UK","IE"   not("FR")   2026-12-23
 *  date("2026-12-23")   > other field
 *  Written after the unary tests of DMN; not a full implementation of them.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesFields.cls"

::class RulesTests public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-23"
::attribute problem get          /* "" or why the test cannot be read */
::attribute start get            /* where in the text, from 1 */
::attribute literals get         /* the limits: values compared with */
::attribute others get           /* other fields it reads */
::attribute text get
::method init
  expose items problem start literals others text field words
  use strict arg text, field, words
  problem = ""; start = 1; literals = .array~new; others = .array~new
  items = self~list(text, 1, 0)

::method fail private
  expose problem start
  use strict arg why, at
  if problem == "" then do; problem = why; start = at; end
  return .array~new

::method list private
  expose problem field
  use strict arg s, at, depth
  out = .array~new
  if depth > 4 then return self~fail("not( ) is nested too deep", at)
  if s~strip == "" then return self~fail("an empty test: write - for any value", at)
  do p over self~cut(s, at)
    if problem \== "" then return out
    x = p[1]; i = p[2]
    if x == "" then return self~fail("nothing between two commas", i)
    if x == "-" then do; out~append(.array~of("ANY")); iterate; end
    if x~left(4)~lower == "not(" & x~right(1) == ")" then do; out~append(.array~of("NOT", self~list(x~substr(5, x~length - 5), i + 4, depth + 1))); iterate; end
    if pos(x~left(1), "[(]") > 0 & x~pos("..") > 0 then do
      if pos(x~right(1), "])[") = 0 then return self~fail("a range ends with ] or )", i + x~length - 1)
      parse value x~substr(2, x~length - 2) with a ".." b
      lo = self~term(a~strip, i + 1); if problem \== "" then return out
      hi = self~term(b~strip, i + 1 + x~pos("..")); if problem \== "" then return out
      if \self~ordered(i) then return out
      if lo[1] == "V" & hi[1] == "V" then if field~rank(lo[2]) > field~rank(hi[2]) then return self~fail("the range is upside down", i)
      out~append(.array~of("RANGE", lo, x~left(1) == "[", hi, x~right(1) == "]")); iterate
    end
    op = ""
    do o over .array~of("<=", ">=", "!=", "<", ">", "="); if op == "" & x~left(o~length) == o then op = o; end
    v = x~substr(op~length + 1); lead = v~length - v~strip("L")~length; v = v~strip
    t = self~term(v, i + op~length + lead); if problem \== "" then return out
    if op == "" then op = "="
    if op \== "=" & op \== "!=" then if \self~ordered(i) then return out
    out~append(.array~of(op, t))
  end
  return out

::method ordered private
  expose field
  use strict arg at
  if field~type == "NUMBER" | field~type == "DATE" | field~ordered then return .true
  call_ = self~fail(field~name "is" field~type "and has no order: use = or a list", at)
  return .false

/* parts between commas outside quotation marks and brackets, each with its place */
::method cut private
  use strict arg s, at
  out = .array~new; q = .false; d = 0; b = 1
  do i = 1 to s~length + 1
    c = ","; if i <= s~length then c = s~subchar(i)
    if i <= s~length then do
      if c == '"' then q = \q
      if q then iterate
      if c == "(" then d = d + 1
      if c == ")" then d = max(0, d - 1)
      if c \== "," | d > 0 then iterate
    end
    p = s~substr(b, i - b); lead = p~length - p~strip("L")~length
    out~append(.array~of(p~strip, at + b - 1 + lead)); b = i + 1
  end
  return out

/* V and a value, or F and another field */
::method term private
  expose field words literals others
  use strict arg v, at
  if v == "" then return self~fail("a value is missing", at)
  if v~left(1) == '"' then do
    if v~length < 2 | v~right(1) \== '"' then return self~fail('a closing " is missing', at)
    raw = .JsonString~new(v~substr(2, v~length - 2)); given = "STRING"
  end
  else if v == "true" | v == "false" then do; raw = v; given = "BOOLEAN"; end
  else if v~left(5)~lower == "date(" & v~right(1) == ")" then do; raw = v~substr(6, v~length - 6)~strip~strip("B", '"'); given = "DATE"; end
  else if .RulesField~date(v) \== "" & field~type == "DATE" then do; raw = v; given = "DATE"; end
  else if v~datatype("N") then do; raw = v; given = "NUMBER"; end
  else do
    f = words~field(v)
    if f == .nil then return self~fail("not a value and not a declared field:" v, at)
    if f~type \== field~type then return self~fail(v "is" f~type "and" field~name "is" field~type, at)
    if \others~hasItem(v) then others~append(v)
    return .array~of("F", v)
  end
  if given \== field~type then return self~fail(field~name "is" field~type "and the test has a" given":" v, at)
  r = .RulesField~typed(field~type, raw)
  if r[1] \== "OK" then return self~fail(r[2], at)
  if field~ordered then if \field~values~hasItem(r[2]) then return self~fail(v "is not one of" field~choices, at)
  if \literals~hasItem(r[2]) then literals~append(r[2])
  return .array~of("V", r[2])

/* 1, 0, or ? when a field that is needed has no value */
::method matches
  expose items words
  use strict arg value, objects
  return self~any(items, value, objects)

::method any private
  use strict arg list, value, objects
  unknown = .false
  do t over list
    r = self~one(t, value, objects)
    if r == 1 then return 1
    if r == "?" then unknown = .true
  end
  if unknown then return "?"
  return 0

::method one private
  expose field
  use strict arg t, value, objects
  op = t[1]
  if op == "ANY" then return 1
  if value == .nil then return "?"
  if op == "NOT" then do; r = self~any(t[2], value, objects); if r == "?" then return r; return \r; end
  if op == "RANGE" then do
    lo = self~val(t[2], objects); hi = self~val(t[4], objects)
    if lo == .nil | hi == .nil then return "?"
    lo = field~rank(lo); hi = field~rank(hi); value = field~rank(value)
    if t[3] then ok = value >= lo; else ok = value > lo
    if \ok then return 0
    if t[5] then return value <= hi
    return value < hi
  end
  v = self~val(t[2], objects)
  if v == .nil then return "?"
  if op \== "=" & op \== "!=" then do; v = field~rank(v); value = field~rank(value); end
  select
    when op == "=" then return self~same(value, v)
    when op == "!=" then return \self~same(value, v)
    when op == "<" then return value < v
    when op == "<=" then return value <= v
    when op == ">" then return value > v
    otherwise return value >= v
  end

::method same private
  expose field
  use strict arg a, b
  if field~type == "NUMBER" then return a = b
  return a == b

::method val private
  expose words
  use strict arg term, objects
  if term[1] == "V" then return term[2]
  r = words~value(term[2], objects)
  if r[1] == "OK" then return r[2]
  return .nil

/* several tests on one field that must all hold: a rule's own, its group's,
   its region's */
::class RulesAll public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-23"
::attribute literals get
::attribute others get
::attribute text get
::method init
  expose tests literals others text
  use strict arg tests
  literals = .array~new; others = .array~new; a = .array~new
  do t over tests
    do v over t~literals; if \literals~hasItem(v) then literals~append(v); end
    do v over t~others; if \others~hasItem(v) then others~append(v); end
    a~append(t~text)
  end
  text = a~makeString("L", " and ")
::method matches
  expose tests
  use strict arg value, objects
  unknown = .false
  do t over tests
    m = t~matches(value, objects)
    if m == 0 then return 0
    if m == "?" then unknown = .true
  end
  if unknown then return "?"
  return 1
