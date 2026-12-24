/* RulesTable.cls -- decision tables as a rule language of oorexx_business_rules
 *  (its seven-method contract, by ChatGPT). Language DECISION-TABLE, version 1.
 *
 *    policy UNIQUE
 *    order decision: "REJECT", "REFER", "APPROVE"
 *    customer.age | customer.country || decision | rate
 *    < 18         | -                || "REJECT" | 0
 *    [18..65)     | "UK","IE"        || "APPROVE"| 4.5
 *
 *  Policies: UNIQUE, ANY, FIRST, PRIORITY (needs order), OUTPUT ORDER (needs
 *  order), RULE ORDER, COLLECT, COLLECT SUM, MIN, MAX or COUNT. # begins a
 *  comment line. The policies are those of DMN decision tables.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesTests.cls"

::class RulesTablePlugin public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-23"
::constant policies "UNIQUE,ANY,FIRST,PRIORITY,RULE ORDER,OUTPUT ORDER,COLLECT,COLLECT SUM,COLLECT MIN,COLLECT MAX,COLLECT COUNT"
::method language
  return "DECISION-TABLE"
::method version
  return "1"
::method describe
  d = .directory~new
  d["LANGUAGE"] = self~language; d["VERSION"] = self~version
  d["GRAMMAR"] = "policy P | order output: values | field | field || output | output | rows of tests and values"
  d["KEYWORDS"] = .array~of("policy", "order", "not", "date", "true", "false")
  d["CAPABILITIES"] = .array~of("TYPED_FIELDS", "MULTI_OUTPUT", "TRACE")
  d["IMPLEMENTATION"] = "0.1-dev1"
  return d

/* parts between | outside quotation marks, each with its place */
::method cells class
  use strict arg s, at
  out = .array~new; q = .false; b = 1
  do i = 1 to s~length + 1
    c = "|"; if i <= s~length then c = s~subchar(i)
    if c == '"' then q = \q
    if (c \== "|" | q) & i <= s~length then iterate
    p = s~substr(b, i - b); lead = p~length - p~strip("L")~length
    out~append(.array~of(p~strip, at + b - 1 + lead)); b = i + 1
  end
  return out

::method validate
  use strict arg source, words
  bad = .nil; policy = ""; order = .directory~new; inputs = .nil; outputs = .nil; rows = .array~new; at = 1
  if source~length > 65536 then return self~wrong("SOURCE_LIMIT", 1, source~length, "a table of more than 65,536 characters")
  do line over source~changeStr("0D"x, " ")~makeArray("0A"x)
    here = at; at = at + line~length + 1
    s = line~strip; if s == "" | s~left(1) == "#" then iterate
    here = here + line~length - line~strip("L")~length
    if inputs == .nil & s~word(1)~lower == "policy" & s~pos("|") = 0 then do
      policy = s~subword(2)~upper~space
      if \self~policies~makeArray(",")~hasItem(policy) then return self~wrong("POLICY", here, s~length, "not a policy:" policy "(" || self~policies~changeStr(",", ", ") || ")")
      iterate
    end
    if inputs == .nil & s~word(1)~lower == "order" & s~pos("||") = 0 then do
      parse var s . name ":" list
      if list~strip == "" then return self~wrong("ORDER", here, s~length, "write: order output: value, value")
      order[name~strip] = list; iterate
    end
    split = 0; q = .false
    do i = 1 to s~length - 1 while split = 0; if s~subchar(i) == '"' then q = \q; if \q then if s~substr(i, 2) == "||" then split = i; end
    if split = 0 then return self~wrong("TABLE_ROW", here, s~length, "a row needs || between its tests and its results")
    left = self~class~cells(s~left(split - 1), here); right = self~class~cells(s~substr(split + 2), here + split + 1)
    if inputs == .nil then do
      inputs = .array~new; outputs = .array~new
      do c over left
        if c[1] == "" & left~items = 1 then iterate
        f = words~field(c[1])
        if f == .nil then return self~wrong("UNKNOWN_FIELD", c[2], max(1, c[1]~length), "not a declared field:" c[1])
        if f~type == "RELATION" then return self~wrong("FIELD_TYPE", c[2], c[1]~length, c[1] "is a RELATION: a table cannot test it")
        inputs~append(f)
      end
      do c over right
        if \.RulesField~word(c[1]) then return self~wrong("OUTPUT_NAME", c[2], max(1, c[1]~length), "a result has no usable name")
        if outputs~hasItem(c[1]) then return self~wrong("OUTPUT_NAME", c[2], c[1]~length, "two results have the name" c[1])
        outputs~append(c[1])
      end
      iterate
    end
    if left~items \= max(1, inputs~items) | right~items \= outputs~items then return self~wrong("TABLE_ROW", here, s~length, "a row must have" inputs~items "test(s) and" outputs~items "result(s), as the first line has")
    row = .directory~new; row["ID"] = "R" || (rows~items + 1); row["TESTS"] = .array~new; row["VALUES"] = .array~new; row["START"] = here; row["LENGTH"] = s~length
    do i = 1 to inputs~items
      t = .RulesTests~new(left[i][1], inputs[i], words)
      if t~problem \== "" then return self~wrong("TEST", left[i][2] + t~start - 1, max(1, left[i][1]~length - t~start + 1), row["ID"] || "," inputs[i]~name || ":" t~problem)
      row["TESTS"]~append(t)
    end
    do c over right
      v = self~literal(c[1])
      if v == .nil then return self~wrong("RESULT_VALUE", c[2], max(1, c[1]~length), row["ID"] || ": a result must be text in quotation marks, a number, true, false or a date, not:" c[1])
      row["VALUES"]~append(v)
    end
    rows~append(row)
  end
  if inputs == .nil then return .RulesTableValidation~new("INCOMPLETE", "HEADER_REQUIRED", source~length + 1, 0, "the line with the names of fields and results is missing")
  if rows~items = 0 then return .RulesTableValidation~new("INCOMPLETE", "ROW_REQUIRED", source~length + 1, 0, "the table has no rows")
  if policy == "" then policy = "UNIQUE"
  rank = .directory~new
  do o over outputs
    if \order~hasIndex(o) then iterate
    a = .array~new
    do c over self~class~cells(self~bars(order[o]), 1); v = self~literal(c[1]); if v == .nil then return self~wrong("ORDER", 1, 1, "order" o": not a value:" c[1]); a~append(v[2]); end
    rank[o] = a
  end
  if wordpos(policy~word(1), "PRIORITY OUTPUT") > 0 then do
    if rank~items = 0 then return self~wrong("ORDER_REQUIRED", 1, 6, policy "needs a line: order" outputs[1]": value, value")
    do row over rows; do i = 1 to outputs~items; if rank~hasIndex(outputs[i]) then if \rank[outputs[i]]~hasItem(row["VALUES"][i][2]) then return self~wrong("ORDER", row["START"], row["LENGTH"], row["ID"] "gives a value that is not in the order:" row["VALUES"][i][2]); end; end
  end
  if policy~words = 2 & policy~word(1) == "COLLECT" & policy \== "COLLECT COUNT" then do row over rows; do v over row["VALUES"]; if v[1] \== "NUMBER" then return self~wrong("RESULT_VALUE", row["START"], row["LENGTH"], row["ID"] || ":" policy "needs numbers"); end; end
  return .RulesTableValidation~new("VALID", "OK", source~length + 1, 0, "", policy, inputs, outputs, rows, rank)

/* commas outside quotation marks become bars */
::method bars private
  use strict arg s
  q = .false; out = ""
  do i = 1 to s~length; c = s~subchar(i); if c == '"' then q = \q; if c == "," & \q then c = "|"; out = out || c; end
  return out

::method wrong private
  use strict arg code, start, length, why
  return .RulesTableValidation~new("INVALID", code, start, length, why)

/* type and value, or .nil */
::method literal private
  use strict arg v
  if v == "" then return .nil
  if v~left(1) == '"' then do
    if v~length < 2 | v~right(1) \== '"' then return .nil
    t = v~substr(2, v~length - 2); if t~pos('"') > 0 then return .nil
    return .array~of("STRING", t)
  end
  if v == "true" | v == "false" then return .array~of("BOOLEAN", v)
  if v~left(5)~lower == "date(" & v~right(1) == ")" then v = v~substr(6, v~length - 6)~strip~strip("B", '"')
  if v~pos("-") > 1 then if .RulesField~date(v) \== "" then return .array~of("DATE", .RulesField~date(v))
  if v~datatype("N") then return .array~of("NUMBER", v / 1)
  return .nil

::method complete
  use strict arg source, cursor, words
  if cursor < 1 | cursor > source~length + 1 then return .nil
  s = cursor; do while s > 1; if source~subchar(s - 1)~verify("|,(" || "0A0D"x, "match") > 0 then leave; s = s - 1; end
  part = source~substr(s, cursor - s)~strip("L"); items = .array~new
  do x over words~names~union(.array~of("policy", "not(", "true", "false", "-")); if x~left(part~length) == part then items~append(x); end
  d = .directory~new; d["START"] = cursor - part~length; d["LENGTH"] = part~length; d["ITEMS"] = items~sort
  return d

::method graph
  use strict arg v
  if v~status \== "VALID" then return .nil
  g = .directory~new; g["NODES"] = .array~new; g["EDGES"] = .array~new; g["SPANS"] = .directory~new
  do f over v~inputs; g["NODES"]~append(.array~of("IN:" || f~name, f~name)); end
  do o over v~outputs; g["NODES"]~append(.array~of("OUT:" || o, o)); end
  do row over v~rows
    g["NODES"]~append(.array~of(row["ID"], row["ID"])); g["SPANS"][row["ID"]] = .array~of(row["START"], row["LENGTH"])
    do i = 1 to v~inputs~items; if row["TESTS"][i]~text \== "-" then g["EDGES"]~append(.array~of("IN:" || v~inputs[i]~name, row["ID"], row["TESTS"][i]~text)); end
    do o over v~outputs; g["EDGES"]~append(.array~of(row["ID"], "OUT:" || o, "GIVES")); end
  end
  return g

::method evaluate
  use strict arg rule, v, objects, words
  if v~status \== "VALID" then return .RulesTableResult~new(rule, "INVALID", .nil, .array~of(v~code))
  hits = .array~new; missing = .array~new; values = .array~new
  do f over v~inputs
    r = words~value(f~name, objects)
    if r[1] == "ERROR" then return .RulesTableResult~new(rule, "ERROR", .nil, .array~of(r[2]))
    if r[1] == "OK" then values~append(r[2]); else values~append(.nil)
  end
  do row over v~rows
    m = 1
    do i = 1 to v~inputs~items while m \== 0
      r = row["TESTS"][i]~matches(values[i], objects)
      if r == "?" then m = "?"; else if r == 0 then m = 0
    end
    if m == "?" then missing~append(row["ID"])
    if m == 1 then do
      hits~append(row)
      /* FIRST: the rows below cannot count, but one above that is not known can */
      if v~policy == "FIRST" then leave
    end
  end
  if missing~items > 0 then return .RulesTableResult~new(rule, "UNKNOWN", .nil, missing)
  trace = .array~new; do h over hits; trace~append(h["ID"]); end
  p = v~policy; n = v~outputs~items
  if hits~items = 0 & p \== "COLLECT COUNT" then return .RulesTableResult~new(rule, "OK", .nil, trace)
  if hits~items > 1 & p == "UNIQUE" then return .RulesTableResult~new(rule, "ERROR", .nil, .array~of("TABLE_CONFLICT")~~appendAll(trace))
  if p == "ANY" then do h over hits; do i = 1 to n; if h["VALUES"][i][2] \== hits[1]["VALUES"][i][2] then return .RulesTableResult~new(rule, "ERROR", .nil, .array~of("TABLE_CONFLICT")~~appendAll(trace)); end; end
  out = .directory~new
  if p == "PRIORITY" | p == "OUTPUT ORDER" then hits = self~ranked(hits, v)
  if p == "PRIORITY" | p == "UNIQUE" | p == "ANY" | p == "FIRST" then do i = 1 to n; out[v~outputs[i]] = hits[1]["VALUES"][i][2]; end
  else do i = 1 to n
    a = .array~new; do h over hits; a~append(h["VALUES"][i][2]); end
    select
      when p == "COLLECT SUM" then do; x = 0; do y over a; x = x + y; end; out[v~outputs[i]] = x; end
      when p == "COLLECT MIN" then do; x = a[1]; do y over a; if y < x then x = y; end; out[v~outputs[i]] = x; end
      when p == "COLLECT MAX" then do; x = a[1]; do y over a; if y > x then x = y; end; out[v~outputs[i]] = x; end
      when p == "COLLECT COUNT" then out[v~outputs[i]] = a~items
      otherwise out[v~outputs[i]] = a
    end
  end
  if p == "PRIORITY" then trace = .array~of(hits[1]["ID"])
  return .RulesTableResult~new(rule, "OK", out, trace)

/* best first by each output that has an order, first output first; ties stay */
::method ranked private
  use strict arg hits, v
  out = .array~new
  do h over hits
    key = ""
    do i = 1 to v~outputs~items; if v~rank~hasIndex(v~outputs[i]) then key = key || v~rank[v~outputs[i]]~index(h["VALUES"][i][2])~right(6, 0); end
    at = out~items + 1
    do k = 1 to out~items; if key << out[k][1] then do; at = k; leave; end; end
    if at > out~items then out~append(.array~of(key, h)); else if at = 1 then out~insert(.array~of(key, h), .nil); else out~insert(.array~of(key, h), at - 1)
  end
  a = .array~new; do x over out; a~append(x[2]); end
  return a

::class RulesTableValidation public subclass RuleDiagnostic
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-23"
::attribute why get
::attribute policy get
::attribute inputs get
::attribute outputs get
::attribute rows get
::attribute rank get
::method init
  expose why policy inputs outputs rows rank
  use strict arg status, code, start, length, why, policy = "", inputs = .nil, outputs = .nil, rows = .nil, rank = .nil
  self~init:super(status, code, start, length, .array~new, .array~new)

/* outputs: a directory of result name to value, or .nil when no row matched */
::class RulesTableResult public subclass RuleResult
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-23"
::attribute outputs get
::method init
  expose outputs
  use strict arg rule, status, outputs, trace
  self~init:super(rule, status, outputs, trace)
