/* RulesMake.cls -- an endpoint as the customer describes it (parameters, what
 *  comes back, groups of rules, regions, questions) to one declaration that
 *  the check and the decision run.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesBook.cls"
::requires "RulesQuestions.cls"
::requires "RulesGateway.cls"
::requires "RulesEndpoint.cls"
::requires "RulesDuty.cls"
::requires "RulesRights.cls"

::class RulesMake public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-23"
::constant known "endpoint title parameters returns groups regions questions lookups derived otherwise gateway data public"
::attribute questions get        /* name -> RulesQuestion */
::attribute problems get
::attribute meta get             /* compiled rule id -> what the customer calls it */
::attribute entries get          /* group -> the entry that was used */
::attribute required get
::attribute leaves get
::method init
  expose book questions problems meta entries required leaves areas place
  use strict arg book
  questions = .directory~new; problems = .array~new; meta = .directory~new; entries = .directory~new; required = .array~new; leaves = .array~new; areas = .directory~new; place = ""

::method wrong private
  expose problems
  use strict arg code, rule, why
  problems~append(.RulesEndpoint~finding("ERROR", code, rule, why))

/* the shape of a definition, before its groups are looked at */
::method problem class
  use strict arg d
  if \d~isA(.Directory) then return "an endpoint is a JSON object"
  do k over d~allIndexes; if wordpos(k, self~known) = 0 then return "a property that is not known:" k "(known:" self~known || ")"; end
  if d["endpoint"] == .nil then return "an endpoint needs a name"
  if \.RulesBook~goodName(d["endpoint"]~string) then return "an endpoint name has 1 to 60 letters, digits, . _ or -"
  do k over .array~of("parameters", "returns", "groups", "questions", "derived"); if d[k] \== .nil then if \d[k]~isA(.Array) then return k "is a list"; end
  if d["groups"] == .nil then return "an endpoint needs groups: the groups of rules that it uses"
  if d["groups"]~items = 0 then return "groups is empty"
  names = .array~new; do k over .array~of("parameters", "questions"); if d[k] \== .nil then do p over d[k]; if p~isA(.Directory) then if p["name"] \== .nil then names~append(p["name"]~string); end; end
  if d["data"] \== .nil then do; why = .RulesDuty~problem(d["data"], names); if why \== "" then return why; end
  if d["public"] \== .nil then do; why = .RulesRights~publicProblem(d); if why \== "" then return why; end
  if d["gateway"] \== .nil then return .RulesGateway~problem(d)
  return ""

/* branch: use this branch of each group that has it. Answers the declaration
   as text. Look at problems. */
::method run
  expose book questions problems meta entries required leaves areas place types known_ fields made
  use strict arg d, version, branch = ""
  out = .directory~new; out["endpoint"] = d["endpoint"]; out["version"] = version~string; if d["title"] \== .nil then out["title"] = d["title"]
  if d["otherwise"] \== .nil then out["otherwise"] = d["otherwise"]
  self~regions(d["regions"]); fields = .array~new; types = .directory~new
  known_ = .directory~new; if d["lookups"] \== .nil then do; if d["lookups"]~isA(.Directory) then known_ = d["lookups"]; else self~wrong("LOOKUP", "", "lookups is an object: name to where the answer comes from"); end
  if d["parameters"] \== .nil then do p over d["parameters"]
    if \p~isA(.Directory) then do; self~wrong("PARAMETER", "", "a parameter is not an object"); iterate; end
    if p["partOf"] \== .nil | p["item"] \== .nil | p["counts"] \== .nil | p["sums"] \== .nil then do; self~wrong("PARAMETER", "", "a property that is not known: partOf, item, counts or sums"); iterate; end
    f = p~copy; f~remove("required"); if p["name"] == .nil then do; self~wrong("PARAMETER", "", "a parameter has no name"); iterate; end
    n = p["name"]~string; if p["required"] \== .nil then if p["required"]~string == 1 then required~append(n)
    if n == place & f["values"] == .nil then f["values"] = leaves~copy
    q = .RulesField~new(.json~new~fromJson(.RulesSay~json(f))); if q~problem \== "" then self~wrong("FIELD", "", "parameter" q~problem)   /* else the rules that use it seem to be wrong */
    fields~append(f); types[n] = f
  end
  if place \== "" then if self~isList(place) then self~wrong("REGIONS", "", "regions names a list:" place)
  if place \== "" then if \types~hasIndex(place) then self~wrong("REGIONS", "", "regions names a parameter that is not there:" place)
  if d["questions"] \== .nil then do x over d["questions"]
    q = .RulesQuestion~new(x); if q~problem \== "" then do; self~wrong("QUESTION", "", q~problem); iterate; end
    do s over q~sends; if \types~hasIndex(s) then self~wrong("QUESTION", "", q~name "sends a parameter that is not there:" s); end
    questions[q~name] = q; fields~append(q~field); types[q~name] = q~field
  end
  out["fields"] = fields
  if d["returns"] == .nil then do
    o = .directory~new; o["name"] = "permitted"; o["type"] = "STRING"; o["values"] = .array~of("no", "refer", "yes"); o["combine"] = "SEVEREST"; out["outputs"] = .array~of(o)
  end
  else do; out["outputs"] = .array~new; do o over d["returns"]; if o~isA(.Directory) then if o["combine"] == .nil then do; o = o~copy; o["combine"] = "LATEST"; end; out["outputs"]~append(o); end; end
  outTypes = .directory~new; do o over out["outputs"]; if o~isA(.Directory) then if o["name"] \== .nil then outTypes[o["name"]~string] = o; end
  derived = .array~new; helper = .directory~new; if d["derived"] \== .nil then do x over d["derived"]; if x~isA(.Directory) then do; derived~append(x~copy); if x["rule"] \== .nil then helper[x["rule"]~string] = .array~new; if x["name"] \== .nil then types[x["name"]~string] = x; end; end
  rules = .array~new; from = .directory~new
  do g over d["groups"]
    when_ = .nil; b_ = ""; name = g
    if g~isA(.Directory) then do; name = g["group"]; when_ = g["applies"]; if g["branch"] \== .nil then b_ = g["branch"]~string; end
    if name == .nil then do; self~wrong("GROUP", "", "a group has no name"); iterate; end
    name = name~string; w = book~group(name)
    if w == .nil then do; self~wrong("GROUP", "", "no group" name || ": put a rule in it first"); iterate; end
    if branch \== "" then if w["branches"]~hasIndex(branch) then b_ = branch
    e = book~head(name, b_); if .RulesBook~isError(e) then do; self~wrong("GROUP", "", e["detail"]); iterate; end
    x = .directory~new; x["entry"] = e["entry"]; x["digest"] = e["digest"]; x["branch"] = e["branch"]; if b_ \== "" then x["branch"] = b_; entries[name] = x
    t = book~timeline(name, e["state"]); if .RulesBook~isError(t) then do; self~wrong("GROUP", "", t["detail"]); iterate; end
    do y over t
      id = y[1] || ".r" || y[2]
      if from~hasIndex(y[1]) then if from[y[1]] \== name then do; self~wrong("RULE_ID", y[1], "the groups" from[y[1]] "and" name "both have a rule" y[1]); iterate; end
      from[y[1]] = name; r = self~rule(id, y, when_, outTypes); if r == .nil then iterate
      rules~append(r); if helper~hasIndex(y[1]) then helper[y[1]]~append(id)
      m = .directory~new; m["rule"] = y[1]; m["revision"] = .RulesSay~num(y[2]); m["group"] = name; m["from"] = self~day(y[4]); m["until"] = self~day(y[5])
      do k over .array~of("title", "source", "owner", "regions", "exceptRegions"); if y[3]["rule"][k] \== .nil then m[k] = y[3]["rule"][k]; end
      if y[3]["rule"]["rule"] \== .nil then m["sentence"] = y[3]["rule"]["rule"]
      meta[id] = m
    end
  end
  do x over derived
    if x["rule"] == .nil then iterate
    ids = helper[x["rule"]~string]
    if ids~items = 1 then do; x["rule"] = ids[1]; if x["output"] == .nil then do r over rules; if r["id"]~string == ids[1] then if r["output"] == .nil then r["output"] = ""; end; end
    else if ids~items = 0 then self~wrong("DERIVED", "", "no rule" x["rule"]~string "in these groups")
    else self~wrong("DERIVED", x["rule"]~string, "a rule that other rules read can have one revision in force over time, and this has" ids~items || ": give the new text a rule id and a derived name of its own")
  end
  if derived~items > 0 then out["derived"] = derived
  out["rules"] = rules; made = out
  return self~textOf(version)
/* the text for a version: nothing else depends on it */
::method textOf
  expose made
  use strict arg version
  d = made~copy; d["version"] = version~string; return .RulesSay~json(d)

::method day private
  use strict arg s
  if s == "" then return ""
  return .RulesField~pretty("DATE", s)

/* regions: parameter, and areas: a name to the places or areas in it */
::method regions private
  expose leaves areas place
  use strict arg r
  if r == .nil then return
  if \r~isA(.Directory) then do; self~wrong("REGIONS", "", "regions is not an object"); return; end
  if r["parameter"] == .nil | \r["areas"]~isA(.Directory) then do; self~wrong("REGIONS", "", "regions needs parameter and areas"); return; end
  place = r["parameter"]~string; areas = r["areas"]
  do a over areas~allIndexes~sort; do x over self~places(a, 0); if \leaves~hasItem(x) then leaves~append(x); end; end
  leaves = leaves~sort
/* the places in an area, or in the place itself */
::method places
  expose areas
  use strict arg name, depth
  out = .array~new
  if \areas~hasIndex(name) then return .array~of(name)
  if depth > 10 then do; self~wrong("REGIONS", "", "the area" name "contains itself"); return out; end
  if \areas[name]~isA(.Array) then do; self~wrong("REGIONS", "", "the area" name "is not a list"); return out; end
  do x over areas[name]; do y over self~places(x~string, depth + 1); if \out~hasItem(y) then out~append(y); end; end
  return out

/* one revision of a rule as the declaration carries it */
::method rule private
  expose leaves areas place types
  use strict arg id, y, group, outTypes
  s = y[3]["rule"]; r = .directory~new; r["id"] = id
  do k over .array~of("language", "version", "definition", "output", "priority", "mandatory", "map"); if s[k] \== .nil then r[k] = s[k]; end
  if y[4] \== "" then r["from"] = self~day(y[4])
  if y[5] \== "" then r["until"] = self~day(y[5])
  if y[4] \== "" & y[5] \== "" then if y[4] > y[5] then return .nil
  scope = .directory~new
  do src over .array~of(s["applies"], group)
    if src == .nil then iterate
    if \src~isA(.Directory) then do; self~wrong("SCOPE", id, "applies is an object: parameter to test"); iterate; end
    do g over src~allIndexes~sort; f = self~named(id, g); if f == .nil then return .nil; if \scope~hasIndex(f) then scope[f] = .array~new; scope[f]~append(self~test(f, src[g])); end
  end
  if s["regions"] \== .nil | s["exceptRegions"] \== .nil then do
    if place == "" then do; self~wrong("REGIONS", id, "the rule has regions and the endpoint has none"); return .nil; end
    in_ = leaves; if s["regions"] \== .nil then in_ = self~area(id, s["regions"])
    not_ = .array~new; if s["exceptRegions"] \== .nil then not_ = self~area(id, s["exceptRegions"])
    a = .array~new; do x over in_; if \not_~hasItem(x) then a~append('"' || x || '"'); end
    if a~items = 0 then do; self~wrong("REGIONS", id, "no place is left for the rule"); return .nil; end
    if \scope~hasIndex(place) then scope[place] = .array~new
    if a~items < leaves~items then scope[place]~append(a~makeString("L", ", "))
    if scope[place]~items = 0 then scope~remove(place)
  end
  if scope~items > 0 then r["applies"] = scope
  if s["rule"] \== .nil then return self~sentence(id, r, s["rule"]~string, outTypes)
  if s["then"] \== .nil then do
    head = .array~new; row = .array~new; back = .array~new; vals = .array~new
    if s["when"] \== .nil then do g over s["when"]~allIndexes~sort; f = self~named(id, g); if f == .nil then return .nil; head~append(f); row~append(self~test(f, s["when"][g])); end
    do o over s["then"]~allIndexes~sort
      back~append(o); v = s["then"][o]; t = "STRING"; if outTypes~hasIndex(o) then if outTypes[o]["type"] \== .nil then t = outTypes[o]["type"]~string~upper
      if t == "STRING" & \v~isA(.RulesNumber) & \v~isA(.JSONBoolean) then vals~append('"' || v~string || '"'); else vals~append(.RulesSay~json(v)~strip("B", '"'))
    end
    nl = "0A"x; r["language"] = "DECISION-TABLE"; r["definition"] = head~makeString("L", " | ") "||" back~makeString("L", " | ") || nl || row~makeString("L", " | ") "||" vals~makeString("L", " | ")
  end
  if r["language"] \== .nil then if r["language"]~string == "DECISION-TABLE" & r["definition"]~isA(.String) then do      /* tags has red at the head of a column */
    do l over r["definition"]~makeArray("0A"x); if l~strip == "" | l~strip~word(1)~lower == "policy" then iterate; parse var l l "||" .; do c over l~makeArray("|"); if c~pos(" has ") > 0 | c~strip~startsWith("count(") | c~strip~startsWith("sum(") then if self~named(id, c~strip) == .nil then return .nil; end; leave; end
  end
  return r

::method isRows private
  expose types
  use strict arg n
  if \types~hasIndex(n) then return .false; if types[n]["type"] == .nil then return .false; return types[n]["type"]~string~upper == "ROWS"
::method isList private
  expose types
  use strict arg n
  if \types~hasIndex(n) then return .false
  if self~isRows(n) then return .true
  if types[n]["list"] == .nil then return .false
  if types[n]["type"] \== .nil then if types[n]["type"]~string~upper == "RELATION" then return .false
  return types[n]["list"]~string == 1
/* the name of a field in a rule. "tags has red" becomes a field: it is there because a rule speaks of it.
   .nil when it cannot be */
::method named private
  expose types
  use strict arg id, f
  if self~isRows(f) then do; self~wrong("ROWS", id, f "has rows: write count(" || f || ") or sum(" || f || ".price) and compare that"); return .nil; end
  if self~isList(f) then do; self~wrong("LIST", id, f "is a list: write" f 'has "an item", or not (' || f 'has "an item")'); return .nil; end
  if types~hasIndex(f) then return f
  if f~startsWith("sum(") | f~startsWith("count(") & f~word(2) \== "" then do      /* as a rule in words would say it */
    p = .RulesPlain~new("if" f "= 0 then x -> 1"); if p~problem \== "" then do; self~wrong("PLAIN", id, f || ":" p~problem); return .nil; end
    if p~sums~items = 1 then return self~summed(id, p~sums[p~sums~allIndexes[1]])
  end
  if f~startsWith("count(") & f~right(1) == ")" then return self~counter(id, f~substr(7, f~length - 7)~strip)
  p = f~pos(" has "); if p = 0 then return f
  l = f~left(p - 1); if \self~isList(l) then return f
  x = f~substr(p + 5)~strip; k = "NAME"; if x~length > 1 & x~left(1) == '"' & x~right(1) == '"' then do; x = x~substr(2, x~length - 2); k = "TEXT"; end; else if x~datatype("N") then k = "NUMBER"; else if .RulesField~date(x) \== "" then k = "DATE"
  return self~item(id, l, x, k)
/* a number worked out from rows as a field: its name, or .nil. The name is what a rule in words says */
::method summed private
  expose types fields
  use strict arg id, q
  l = q["list"]; if \self~isRows(l) then do; if types~hasIndex(l) then self~wrong("ROWS", id, l "has no rows: a sum and a where need a parameter of type ROWS with columns"); else self~wrong("UNKNOWN_FIELD", id, "not a parameter:" l); return .nil; end
  f = .RulesField~new(.RulesQuestion~rawOf(types[l])); if f~problem \== "" then do; self~wrong("FIELD", id, f~problem); return .nil; end
  m = .RulesSum~new(f, q); if m~problem \== "" then do; self~wrong("ROWS", id, m~problem); return .nil; end
  spec = .directory~new; spec["op"] = m~op; spec["columns"] = m~columns; if m~factor \= 1 then spec["factor"] = .RulesSay~num(m~factor); spec["where"] = .array~new; t = .array~new
  do w over m~where~sortWith(.RulesWhereOrder~new)
    g = f~cellOf(w[1]); vals = .array~new; say_ = .array~new
    do v over w[3]; if v~verify('|#"', "match") > 0 | v~length > 80 then do; self~wrong("ROWS", id, 'a value after where has 1 to 80 characters without | # and "'); return .nil; end
      vals~append(.RulesSay~value(g, v)); x = .RulesField~pretty(g~type, v); if g~type == "STRING" then x = "'" || v~changeStr("'", "''") || "'"; say_~append(x); end
    spec["where"]~append(.array~of(w[1], w[2], vals)); if say_~items = 1 then t~append(w[1] w[2] say_[1]); else if w[2] == "=" then t~append(w[1] "in (" || say_~makeString("L", ", ") || ")"); else do x over say_; t~append(w[1] "!=" x); end
  end
  if m~op == "count" then n = l; else do; a = .array~new; do c over m~columns; a~append(l || "." || c); end; if m~factor \= 1 then a~append(m~factor); n = a~makeString("L", " * "); end
  if t~items > 0 then n = n "where" t~makeString("L", " and "); n = m~op || "(" || n || ")"
  if n~length > 120 then do; self~wrong("ROWS", id, "too long: a count or a sum has at most 120 characters:" n); return .nil; end
  if types~hasIndex(n) then return n
  d = .directory~new; d["name"] = n; d["type"] = "NUMBER"; d["partOf"] = l; d["counts"] = .RulesSay~bool(.true); d["sums"] = spec
  if m~op == "count" then do; d["min"] = .RulesSay~num(0); d["max"] = .RulesSay~num(.RulesField~listMost); d["whole"] = .RulesSay~bool(.true); end
  else do; b = m~span(f); if b[1] \== "" then do; d["min"] = .RulesSay~num(0); if b[2] \== "" then d["max"] = .RulesSay~num(b[2] * .RulesField~listMost); end; all_ = m~factor~datatype("W"); do c over m~columns; if \f~cellOf(c)~whole then all_ = .false; end; if all_ then d["whole"] = .RulesSay~bool(.true); end
  fields~append(d); types[n] = d; return n
/* the number of items as a field: its name, or .nil */
::method counter private
  expose types fields
  use strict arg id, l
  if self~isRows(l) then do; d = .directory~new; d["list"] = l; d["op"] = "count"; d["columns"] = .array~new; d["where"] = .array~new; return self~summed(id, d); end
  if \self~isList(l) then do; if types~hasIndex(l) then self~wrong("LIST", id, l "is not a list, so its items cannot be counted: say ""list"": true at the parameter"); else self~wrong("UNKNOWN_FIELD", id, "not a parameter:" l); return .nil; end
  n = "count(" || l || ")"; d = .directory~new; d["name"] = n; d["type"] = "NUMBER"; d["min"] = .RulesSay~num(0); d["max"] = .RulesSay~num(.RulesField~listMost); d["whole"] = .RulesSay~bool(.true); d["partOf"] = l; d["counts"] = .RulesSay~bool(.true); if \types~hasIndex(n) then do; fields~append(d); types[n] = d; end; return n
/* one item of a list as a yes-or-no field: its name, or .nil */
::method item private
  expose types fields
  use strict arg id, l, x, kind
  if self~isRows(l) then do; self~wrong("ROWS", id, l "has rows: write count(" || l "where product = ""x"") > 0"); return .nil; end
  if \self~isList(l) then do; if types~hasIndex(l) then self~wrong("LIST", id, l "is not a list, so it cannot have" x || ': say "list": true at the parameter, or write' l "= ..."); else self~wrong("UNKNOWN_FIELD", id, "not a parameter:" l); return .nil; end
  f = .RulesField~new(.RulesQuestion~rawOf(types[l])); if f~problem \== "" then do; self~wrong("FIELD", id, f~problem); return .nil; end
  v = x; if f~type == "STRING" then v = .JsonString~new(x); else if kind == "TEXT" & f~type \== "DATE" then v = .JsonString~new(x)
  r = f~read(v); if r[1] \== "OK" then do; self~wrong("LIST", id, l "has" x || ":" r[2]); return .nil; end
  t = r[2]; if f~type == "DATE" then t = .RulesField~pretty("DATE", t); n = l "has" t
  if types~hasIndex(n) then return n
  d = .directory~new; d["name"] = n; d["type"] = "BOOLEAN"; d["partOf"] = l; d["item"] = t
  if .RulesField~new(d)~problem \== "" then do; self~wrong("LIST", id, "an item cannot be written so:" x); return .nil; end
  fields~append(d); types[n] = d; return n

/* a sentence to a table; each lookup in it becomes a question */
::method sentence private
  expose types known_ questions fields
  use strict arg id, r, text, outTypes
  p = .RulesPlain~new(text); if p~problem \== "" then do; self~wrong("SENTENCE", id, "character" p~start || ":" p~problem); return .nil; end
  do f over p~lookups~allIndexes~sort
    if types~hasIndex(f) then iterate
    l = p~lookups[f]; k = known_[l[1]]
    if k == .nil then do; self~wrong("LOOKUP", id, "the endpoint does not say where" l[1] || "( ) comes from: declare it in lookups"); return .nil; end
    if \k~isA(.Directory) then do; self~wrong("LOOKUP", id, "lookups:" l[1] "is not an object"); return .nil; end
    if \k["gives"]~isA(.Directory) then do; self~wrong("LOOKUP", id, "lookups:" l[1] "needs gives: property to answer"); return .nil; end
    g = k["gives"][l[3]]; if g == .nil then do; self~wrong("LOOKUP", id, l[1] "does not give" l[3] "(it gives" k["gives"]~allIndexes~sort~makeString("L", ", ") || ")"); return .nil; end
    if \g~isA(.Directory) then do; self~wrong("LOOKUP", id, "lookups:" l[1] l[3] "is not an object"); return .nil; end
    d = g~copy; d["name"] = f; if k["from"] \== .nil then d["from"] = k["from"]; if k["sends"] \== .nil then d["sends"] = k["sends"]; if k["callerMayAnswer"] \== .nil then d["callerMayAnswer"] = k["callerMayAnswer"]
    if d["ask"] == .nil then d["ask"] = "What is the" l[3] "of the" l[1] '"' || l[2] || '"?'
    q = .RulesQuestion~new(d, l); if q~problem \== "" then do; self~wrong("LOOKUP", id, q~problem); return .nil; end
    questions[f] = q; fields~append(q~field); types[f] = q~field
  end
  is = .directory~new; do n over p~has~allIndexes~sort; h = p~has[n]; y = self~item(id, h[1], h[2], h[3]); if y == .nil then return .nil; is[n] = y; end
  do n over p~sums~allIndexes~sort; y = self~summed(id, p~sums[n]); if y == .nil then return .nil; is[n] = y; end
  do n over p~counted~allIndexes~sort; if self~counter(id, p~counted[n]) == .nil then return .nil; end
  do row over p~rows; do t over row; if is~hasIndex(t[1]) then t[1] = is[t[1]]; else if self~isList(t[1]) then do; y = self~named(id, t[1]); return .nil; end; end; end
  head = .array~new; count = .directory~new; lines = .array~new
  do row over p~rows                                       /* a column for each time a field is tested in one row */
    n = .directory~new; do t over row; if n~hasIndex(t[1]) then n[t[1]] = n[t[1]] + 1; else n[t[1]] = 1; end
    do f over n~allIndexes; if \count~hasIndex(f) then count[f] = n[f]; else count[f] = max(count[f], n[f]); end
  end
  do f over count~allIndexes~sort
    if \types~hasIndex(f) then do; self~wrong("UNKNOWN_FIELD", id, "not a parameter:" f); return .nil; end
    do count[f]; head~append(f); end
  end
  back = p~results~allIndexes~sort; vals = .array~new
  do o over back; v = p~results[o]; if v[2] == "TEXT" | v[2] == "NAME" & (v[1] \== "true" & v[1] \== "false" | self~isText(outTypes, o)) then vals~append('"' || v[1] || '"'); else vals~append(v[1]); end
  do row over p~rows
    cells = .array~new; seen = .directory~new
    do f over head
      if seen~hasIndex(f) then seen[f] = seen[f] + 1; else seen[f] = 1
      i = 0; c = "-"
      do t over row; if t[1] \== f then iterate; i = i + 1; if i \= seen[f] then iterate
        v = t[3]; if t[4] == "TEXT" | t[4] == "NAME" & self~isText(types, f) & \types~hasIndex(v) then v = '"' || v || '"'
        c = t[2] v
      end
      cells~append(c)
    end
    lines~append(cells~makeString("L", " | ") "||" vals~makeString("L", " | "))
  end
  r["language"] = "DECISION-TABLE"; r["definition"] = "policy ANY" || "0A"x || head~makeString("L", " | ") "||" back~makeString("L", " | ") || "0A"x || lines~makeString("L", "0A"x)
  return r
::method isText private
  use strict arg where_, name
  if \where_~hasIndex(name) then return .false
  if where_[name]["type"] == .nil then return .false
  return where_[name]["type"]~string~upper == "STRING"

::method area private
  expose leaves areas
  use strict arg id, list
  out = .array~new
  do x over list
    n = x~string; if \areas~hasIndex(n) & \leaves~hasItem(n) then do; self~wrong("REGIONS", id, "a region that the endpoint does not know:" n); iterate; end
    do y over self~places(n, 0); if \out~hasItem(y) then out~append(y); end
  end
  return out

/* a test as people write it, to the text of a cell: a list of values, a bare
   value, or a test already */
::method test private
  expose types
  use strict arg f, v
  if v == .nil then return "-"
  text = .false; if types~hasIndex(f) then if types[f]["type"] \== .nil then text = types[f]["type"]~string~upper == "STRING"
  if v~isA(.Array) then do; a = .array~new; do x over v; if text then a~append('"' || x~string || '"'); else a~append(.RulesSay~json(x)~strip("B", '"')); end; return a~makeString("L", ", "); end
  if v~isA(.JSONBoolean) | v~isA(.RulesNumber) then return .RulesSay~json(v)
  s = v~string
  if text & s \== "-" & s~left(4) \== "not(" & pos(s~left(1), '"<>=!') = 0 & \(pos(s~left(1), "[(") > 0 & s~pos("..") > 0) & s \== "" then return '"' || s || '"'
  return s

/* conditions in one order, so that one number has one name */
::class RulesWhereOrder subclass Object inherit Comparator
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-27"
::method compare
  use strict arg a, b
  return (a[1] a[2] a[3]~makeString("L", ","))~compareTo(b[1] b[2] b[3]~makeString("L", ","))
