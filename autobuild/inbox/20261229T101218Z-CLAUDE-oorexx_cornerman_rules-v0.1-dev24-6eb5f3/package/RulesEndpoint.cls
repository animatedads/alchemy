/* RulesEndpoint.cls -- one customer decision endpoint: fields, outputs and
 *  rules in any supported language, read, checked for faults and ready to run.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23.
 *  Engine and its languages: oorexx_business_rules, by ChatGPT. */
::options digits 34
::requires "RulesRows.cls"
::requires "RulesTable.cls"
::requires "RulesSay.cls"
::requires "feel_rules.cls"
::requires "feel_expression.cls"
::requires "datalog_rules.cls"
::requires "normative_rules.cls"

/* The languages a customer may use. A new one is one line here: anything that
   keeps the engine's plugin contract. */
::class RulesLanguages public
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-23"
::method engine class
  e = .BusinessRulesEngine~new
  do p over .array~of(.RulesTablePlugin, .FeelExpressionPlugin, .FeelDecisionPlugin, .DatalogRelationPlugin, .DatalogPlugin, .NormativeRulePlugin, .NumericDecisionPlugin, .LiteralDecisionPlugin); ok = e~register(p~new); end
  return e
/* name, versions (the first is used when none is given), what it is for */
::method table class
  return .array~of(.array~of("DECISION-TABLE", "1", "tables of tests and results, with the DMN hit policies"), -
    .array~of("FEEL", "1.5-profile2 1.5-profile1", "one expression: if, and, or, not, abs, arithmetic and comparisons on numbers; not full FEEL"), -
    .array~of("DATALOG", "positive-2 positive-1", "facts and clauses with one query; the rule says true when the query has an answer"), -
    .array~of("NORMATIVE", "snapshot-1", "oblige, prohibit and permit with dates; the rule says its state, for example VIOLATED"), -
    .array~of("NUMERIC-DECISION", "1", "WHEN field GE number THEN A ELSE B"), -
    .array~of("LITERAL-DECISION", "1", "ACCEPT or DECLINE"))
::method names class
  a = .array~new
  do l over self~table; do v over l[2]~makeArray(" "); a~append(l[1] v); end; end
  return a
::method version class
  use strict arg language, version
  do l over self~table; if l[1] == language~upper then do; if version == "" then return l[2]~word(1); if wordpos(version, l[2]) > 0 then return version; end; end
  return ""

/* ------------------------------------------------------------------------ */
::class RulesEndpoint public
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-23"
::constant combines "ANY UNIQUE LATEST SEVEREST PRIORITY SUM MIN MAX COLLECT"
::attribute name get
::attribute version get
::attribute title get
::attribute fields get         /* name -> RulesField, the facts of a request */
::attribute outputs get        /* array of names */
::attribute output get         /* name -> RulesField */
::attribute combine get        /* output name -> how opinions are combined */
::attribute otherwise get
::attribute abstain get
::attribute rules get          /* array of RulesUse, in the order declared */
::attribute byId get
::attribute words get
::attribute engine get
::attribute problems get
::attribute source get

::attribute sums get            /* a list with rows -> arrays of field name and RulesSum */
::attribute counts get          /* a list -> the field with the number of its items */
::attribute parts get           /* a list -> its items that rules speak of: arrays of field name and value */
::method init
  expose name version title fields outputs output combine otherwise abstain rules byId words engine problems source derived parts counts sums
  use strict arg d
  source = d; name = ""; version = ""; title = ""; fields = .directory~new; outputs = .array~new; output = .directory~new; combine = .directory~new
  otherwise = .directory~new; abstain = "NONE"; rules = .array~new; byId = .directory~new; problems = .array~new; derived = .directory~new
  words = .RulesBindings~new(fields, derived); engine = .nil
  if \d~isA(.Directory) then do; self~wrong("DECLARATION", "", "the declaration is not a JSON object"); return; end
  do k over d~allIndexes; if wordpos(k, "endpoint version title fields outputs rules derived otherwise abstain") = 0 then self~wrong("DECLARATION", "", "a property that is not known:" k); end
  name = self~text(d["endpoint"]); version = self~text(d["version"]); title = self~text(d["title"])
  if name == "" | name~length > 80 | name~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-") > 0 then self~wrong("DECLARATION", "", "endpoint needs a name of letters, digits, . _ or -")
  if version == "" | version~length > 40 | version~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-") > 0 then self~wrong("DECLARATION", "", "version needs letters, digits, . _ or -")
  if d["abstain"] \== .nil then abstain = self~text(d["abstain"])
  do f over self~array(d, "fields")
    x = .RulesField~new(f)
    if x~problem \== "" then do; self~wrong("FIELD", "", x~problem); iterate; end
    if fields~hasIndex(x~name) then self~wrong("FIELD", "", "declared twice:" x~name)
    fields[x~name] = x
  end
  if fields~items > 256 then self~wrong("LIMIT", "", "more than 256 fields")
  self~items
  do f over self~array(d, "outputs")
    x = .RulesField~new(f)
    if x~problem == "" & x~type == "RELATION" then do; self~wrong("OUTPUT", x~name, "an output cannot be a RELATION"); iterate; end
    if x~problem \== "" then do; self~wrong("OUTPUT", "", x~problem); iterate; end
    if output~hasIndex(x~name) then do; self~wrong("OUTPUT", "", "declared twice:" x~name); iterate; end
    outputs~append(x~name); output[x~name] = x
    c = self~text(f["combine"])~upper; if c == "" then c = "ANY"
    if wordpos(c, self~combines) = 0 then do; self~wrong("OUTPUT", "", x~name || ": combine is not known:" c "(" || self~combines || ")"); c = "ANY"; end
    if wordpos(c, "SUM MIN MAX") > 0 & x~type \== "NUMBER" then self~wrong("OUTPUT", "", x~name || ":" c "needs a NUMBER")
    if c == "SEVEREST" & x~values == .nil then self~wrong("OUTPUT", "", x~name || ": SEVEREST needs values, the most severe first")
    combine[x~name] = c
  end
  if outputs~items = 0 then self~wrong("OUTPUT", "", "the endpoint has no outputs")
  if d["otherwise"] \== .nil then do
    if \d["otherwise"]~isA(.Directory) then self~wrong("OTHERWISE", "", "otherwise is an object: output to value")
    else do k over d["otherwise"]~allIndexes~sort
      if \output~hasIndex(k) then do; self~wrong("OTHERWISE", "", "not an output:" k); iterate; end
      r = output[k]~read(d["otherwise"][k])
      if r[1] \== "OK" then self~wrong("OTHERWISE", "", k":" r[2]); else otherwise[k] = r[2]
    end
  end
  engine = .RulesLanguages~engine
  /* names given by one rule and read by others; the rule is checked below */
  do x over self~array(d, "derived")
    if \x~isA(.Directory) then do; self~wrong("DERIVED", "", "a derived name is not an object"); iterate; end
    c = .directory~new; do k over x~allIndexes; if k \== "rule" & k \== "output" then c[k] = x[k]; end
    f = .RulesField~new(c)
    if f~problem \== "" then do; self~wrong("DERIVED", "", f~problem); iterate; end
    if fields~hasIndex(f~name) then do; self~wrong("DERIVED", "", "declared twice:" f~name); iterate; end
    fields[f~name] = f; derived[f~name] = .array~of(self~text(x["rule"]), self~text(x["output"]))
  end
  list = self~array(d, "rules")
  if list~items = 0 then self~wrong("RULES", "", "the endpoint has no rules")
  if list~items > 1000 then do; self~wrong("LIMIT", "", "more than 1,000 rules"); return; end
  do r over list
    u = .RulesUse~new(r, self)
    if u~id \== "" then do
      if byId~hasIndex(u~id) then do; self~wrong("RULE_ID", u~id, "two rules have the id" u~id); iterate; end
      byId[u~id] = u; rules~append(u)
      if u~rule \== .nil then ok = engine~library~add(u~rule)
    end
  end
  do n over derived~allIndexes~sort
    id = derived[n][1]
    if \byId~hasIndex(id) then do; self~wrong("DERIVED", "", n "is given by a rule that is not there:" id); iterate; end
    if byId[id]~validation == .nil then iterate
    if byId[id]~language == "DECISION-TABLE" then do
      if derived[n][2] == "" & byId[id]~validation~outputs~items = 1 then derived[n][2] = byId[id]~validation~outputs[1]
      if \byId[id]~validation~outputs~hasItem(derived[n][2]) then self~wrong("DERIVED", id, n "reads a result that the table does not give:" derived[n][2])
    end
  end
  do u over rules
    do f over u~reads; if derived~hasIndex(f) then if byId~hasIndex(derived[f][1]) then do
      if derived[f][1] == u~id then self~wrong("CYCLE", u~id, "the rule reads its own result:" f)
      else ok = engine~library~dependsOn(u~id, derived[f][1])
    end; end
    u~outputsCheck
  end
  plan = engine~library~dependencyPlan(engine~library~ruleIds)
  if plan~status == "CYCLE" then self~wrong("CYCLE", plan~residual[1], "these rules need each other in a circle:" plan~residual~makeString("L", ", "))

/* the items of each list that the rules speak of */
::method items private
  expose fields parts counts sums
  parts = .directory~new; counts = .directory~new; sums = .directory~new
  do n over fields~allIndexes~sort
    f = fields[n]; if f~partOf == "" then iterate; l = fields[f~partOf]; if l == .nil then do; self~wrong("FIELD", "", n "is an item of a list that is not there:" f~partOf); iterate; end
    if f~sums \== .nil then do; m = .RulesSum~new(l, f~sums); if m~problem \== "" then do; self~wrong("ROWS", "", n || ":" m~problem); iterate; end; if \sums~hasIndex(l~name) then sums[l~name] = .array~new; sums[l~name]~append(.array~of(n, m)); iterate; end
    if f~counts then do; counts[l~name] = n; if \parts~hasIndex(l~name) then parts[l~name] = .array~new; iterate; end
    v = f~item; if l~type == "STRING" then v = .JsonString~new(v); r = l~read(v); if r[1] \== "OK" then do; self~wrong("FIELD", "", n || ":" r[2]); iterate; end
    if \parts~hasIndex(l~name) then parts[l~name] = .array~new; parts[l~name]~append(.array~of(n, r[2]))
  end
  /* the work of a call: each row is looked at for each number */
  do l over sums~allIndexes; fields[l]~most = min(.RulesField~listMost, .RulesSum~mostWork % sums[l]~items); end
/* the same endpoint that also hears of these items: so that two versions can be compared */
::method hearing
  use strict arg others
  c = self~copy; c~join(others); return c
/* the same endpoint, but rules that disagree on this output are a conflict */
::method withAny
  use strict arg o
  c = self~copy; c~anyFor(o); return c
::method anyFor protected
  expose combine
  use strict arg o
  combine = combine~copy; combine[o] = "ANY"
::method join protected
  expose fields
  use strict arg others
  fields = fields~copy; do f over others; fields[f~name] = f; end; self~items
/* a list to the facts on its items */
::method spread
  expose parts counts sums
  use strict arg n, list, facts
  if sums~hasIndex(n) then do s over sums[n]; facts[s[1]] = s[2]~of(list); end
  if \parts~hasIndex(n) then return
  do p over parts[n]; t = "false"; do v over list; if v == p[2] then do; t = "true"; leave; end; end; facts[p[1]] = t; end
  if counts~hasIndex(n) then facts[counts[n]] = list~items
/* names and values by field, with a list as one list: what a customer sees */
::method gathered
  expose fields counts
  use strict arg e
  out = .directory~new
  do n over e~allIndexes~sort
    f = fields[n]; if f == .nil then do; out[n] = e[n]; iterate; end
    if f~partOf == "" then do; out[n] = e[n]; iterate; end
    if f~sums \== .nil then iterate; l = f~partOf; if \out~hasIndex(l) then out[l] = .array~new; if f~counts then iterate; if .RulesSay~json(e[n]) == "true" then do; v = f~item; if fields[l]~type == "NUMBER" then v = .RulesSay~num(v); else if fields[l]~type == "BOOLEAN" then v = .RulesSay~bool(v == "true"); out[l]~append(v); end
  end
  do l over counts~allIndexes~sort                              /* filled up to the number that is asked for */
    if \e~hasIndex(counts[l]) then iterate; need = e[counts[l]]~string - out[l]~items; if need <= 0 then iterate
    fill = .array~new; do v over self~spare(l, min(need, 1000)); fill~append(.RulesSay~value(fields[l], v)); end; if fill~items = 0 then fill = out[l]~copy; if fill~items = 0 then iterate
    do i = 1 to need; out[l]~append(fill[(i - 1) // fill~items + 1]); end
  end
  return out
/* up to so many allowed values that no rule names */
::method spare
  expose fields parts
  use strict arg l, most
  f = fields[l]; out = .array~new; named = .set~new; if parts~hasIndex(l) then do p over parts[l]; named~put(p[2]); end
  all = f~all; if all \== .nil then do; do v over all while out~items < most; if \named~hasIndex(v) then out~append(v); end; return out; end
  lo = 1; if f~min \== "" then lo = f~min; else if f~max \== "" then lo = f~max - most - named~items; if f~whole then lo = lo~ceiling; step = 1; if \f~whole & f~min \== "" & f~max \== "" then step = min(1, (f~max - f~min) / (most + named~items + 1))
  first = 0; if f~type == "DATE" then do; first = date("B", "20260203", "S"); if f~min \== "" then first = date("B", f~min, "S"); else if f~max \== "" then first = date("B", f~max, "S") - most - named~items; end
  do i = 0 to most + named~items while out~items < most
    select; when f~type == "NUMBER" then v = (lo + i * step) / 1; when f~type == "DATE" then v = date("S", first + i, "B"); otherwise v = "other" (i + 1); end
    if f~max \== "" then if v > f~max then leave; if \named~hasIndex(v) then out~append(v)
  end
  return out

::method derived
  expose derived
  return derived

::method text private
  use strict arg v
  if v == .nil then return ""
  if v~isA(.Collection) then return ""
  return v~string~strip

::method array private
  use strict arg d, key
  if d[key] == .nil then return .array~new
  if d[key]~isA(.Array) then return d[key]
  self~wrong("DECLARATION", "", key "is not a list")
  return .array~new

/* a fault: the endpoint cannot be used with it */
::method wrong
  expose problems
  use strict arg code, rule, message, start = 0, length = 0
  problems~append(self~class~finding("ERROR", code, rule, message, start, length))

::method finding class
  use strict arg severity, code, rule, message, start = 0, length = 0
  f = .directory~new; f["severity"] = severity; f["code"] = code; f["rule"] = rule; f["message"] = message
  if start > 0 then do; f["start"] = .RulesSay~num(start); f["length"] = .RulesSay~num(length); end
  return f

/* the order in which these rules must run: what they need comes first */
::method order
  expose engine
  use strict arg ids
  return engine~library~dependencyPlan(ids)~order

/* ------------------------------------------------------------------------ */
/* A rule as this endpoint uses it. */
::class RulesUse public
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-23"
::attribute id get
::attribute language get
::attribute version get
::attribute definition get
::attribute gives get            /* outputs it can speak to; empty for a helper */
::attribute priority get
::attribute mandatory get
::attribute from get
::attribute until get
::attribute scope get            /* field name -> RulesTests */
::attribute map get
::attribute rule get
::attribute plugin get
::attribute validation get
::attribute reads get            /* fields its definition reads */
::attribute limits get           /* field -> values it compares the field with */
::attribute loose get            /* fields it uses in another way than against a limit */
::attribute computed get         /* fields its result is computed from */
::attribute can get              /* output -> values it can give, or .nil when computed */
::attribute relations get

::method init
  expose id language version definition gives priority mandatory from until scope map rule plugin validation reads limits loose computed can relations endpoint
  use strict arg d, endpoint
  id = ""; language = ""; version = ""; definition = ""; gives = .array~new; priority = 0; mandatory = .false; from = ""; until = ""; scope = .directory~new; map = .nil
  rule = .nil; plugin = .nil; validation = .nil; reads = .array~new; limits = .directory~new; loose = .array~new; computed = .array~new; can = .directory~new; relations = .false
  words = endpoint~words
  if \d~isA(.Directory) then do; endpoint~wrong("RULE", "", "a rule is not an object"); return; end
  if d["id"] \== .nil then id = d["id"]~string~strip
  if id == "" | id~length > 80 | id~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-") > 0 then do; endpoint~wrong("RULE_ID", id, "a rule needs an id of letters, digits, . _ or -"); id = ""; return; end
  do k over d~allIndexes; if wordpos(k, "id language version definition output priority mandatory from until applies map title") = 0 then endpoint~wrong("RULE", id, "a property that is not known:" k); end
  if d["priority"] \== .nil then do; priority = d["priority"]~string; if \priority~datatype("W") then do; endpoint~wrong("RULE", id, "priority is not a whole number"); priority = 0; end; end
  if d["mandatory"] \== .nil then mandatory = d["mandatory"]~string == 1
  do k over .array~of("from", "until")
    if d[k] == .nil then iterate
    x = .RulesField~date(d[k]~string)
    if x == "" then do; endpoint~wrong("DATES", id, k "is not a date YYYY-MM-DD:" d[k]~string); iterate; end
    if k == "from" then from = x; else until = x
  end
  if from \== "" & until \== "" then if from > until then endpoint~wrong("DATES", id, "the rule ends before it begins")
  if d["map"] \== .nil then do; if d["map"]~isA(.Directory) then map = d["map"]; else endpoint~wrong("MAP", id, "map is not an object"); end
  if d["applies"] \== .nil then do
    if \d["applies"]~isA(.Directory) then endpoint~wrong("SCOPE", id, "applies is an object: field to test")
    else do f over d["applies"]~allIndexes~sort
      if words~field(f) == .nil then do; endpoint~wrong("SCOPE", id, "applies names a field that is not declared:" f); iterate; end
      if words~derived~hasIndex(f) then do; endpoint~wrong("SCOPE", id, "applies must test a fact of the request, not a derived name:" f); iterate; end
      if words~field(f)~type == "RELATION" then do; endpoint~wrong("SCOPE", id, f "is a RELATION and cannot be tested here"); iterate; end
      given = d["applies"][f]; if \given~isA(.Array) then given = .array~of(given)
      tests = .array~new
      do g over given
        t = .RulesTests~new(g~string, words~field(f), words)
        if t~problem \== "" then endpoint~wrong("SCOPE", id, "applies," f":" t~problem, t~start, 1); else tests~append(t)
      end
      if tests~items = 1 then scope[f] = tests[1]; else if tests~items > 1 then scope[f] = .RulesAll~new(tests)
    end
  end
  if d["language"] == .nil then language = ""; else language = d["language"]~string~upper
  if d["version"] \== .nil then version = d["version"]~string
  if d["definition"] == .nil then do; endpoint~wrong("RULE", id, "the rule has no definition"); return; end
  definition = d["definition"]~string
  given = version; version = .RulesLanguages~version(language, given)
  if version == "" then do; endpoint~wrong("LANGUAGE", id, strip(language given) "is not a language that is supported here. Supported:" .RulesLanguages~names~makeString("L", ", ")); return; end
  plugin = endpoint~engine~plugin(language, version)
  v = plugin~validate(definition, words)
  if v~status \== "VALID" then do; self~explain(v); return; end
  validation = v; rule = .Rule~new(id, language, version, definition)
  if d["output"] \== .nil then gives~append(d["output"]~string)
  else if language == "DECISION-TABLE" then do o over v~outputs; if endpoint~output~hasIndex(o) then gives~append(o); end
  else if endpoint~outputs~items = 1 & \self~helper then gives~append(endpoint~outputs[1])
  if d["output"] \== .nil then do
    if gives[1] == "" then gives = .array~new
    else if \endpoint~output~hasIndex(gives[1]) then do; endpoint~wrong("OUTPUT", id, "the rule speaks to an output that is not declared:" gives[1]); gives = .array~new; end
    else if language == "DECISION-TABLE" then if \v~outputs~hasItem(gives[1]) then do; endpoint~wrong("OUTPUT", id, "the table has no result named" gives[1]); gives = .array~new; end
  end
  self~look
  if gives~items = 0 & \self~helper then endpoint~wrong("OUTPUT", id, "say which output the rule speaks to; the endpoint has" endpoint~outputs~makeString("L", ", "))

/* does a derived name read this rule? then it may speak to no output */
::method helper private
  expose id endpoint
  do n over endpoint~derived~allIndexes; if endpoint~derived[n][1] == id then return .true; end
  return .false

/* a fault in a definition, in words the author can use */
::method explain private
  expose id language version definition endpoint
  use strict arg v
  start = v~start; length = max(1, v~length); why = ""
  if v~hasMethod("WHY") then do; endpoint~wrong(v~code, id, v~why, start, length); return; end
  at = definition~substr(max(1, min(start, definition~length)))
  stop = at~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._"); if stop = 0 then stop = at~length + 1
  name = at~left(stop - 1)
  f = endpoint~words~field(name)
  if name \== "" & \name~left(1)~datatype("W") then do
    if f \== .nil then if wordpos(f~type, "STRING RELATION") > 0 then do
      endpoint~wrong("FIELD_TYPE", id, name "is" f~type":" language version "reads numbers, true/false (as 1 or 0) and dates (as YYYYMMDD) only. Use a DECISION-TABLE for" name, start, name~length); return
    end
    if f \== .nil then if f~type == "BOOLEAN" then do; endpoint~wrong(v~code, id, name "is true or false, and" language version "reads it as 1 or 0: write" name "= 1", start, name~length); return; end
    if f == .nil & name~pos(".") > 0 then do; endpoint~wrong("UNKNOWN_FIELD", id, "not a declared field:" name, start, name~length); return; end
    if f == .nil then if wordpos(name~lower, "if then else and or not when from until asof observed by unless always never") = 0 then if wordpos(v~code, "OPERAND_REQUIRED UNDECLARED_PATH UNKNOWN_PATH") > 0 then do; endpoint~wrong("UNKNOWN_FIELD", id, "not a declared field:" name, start, name~length); return; end
  end
  want = ""; n = 0
  if v~expected \== .nil then do e over v~expected; n = n + 1; if n <= 8 then want = want e; end
  why = "the" language version "text cannot be read here (" || v~code || ")"
  if want \== "" then why = why || "; expected one of:" || want
  endpoint~wrong("SYNTAX", id, why, start, length)

/* what the rule reads, the limits it compares with, and what it can say */
::method look private
  expose language version definition plugin validation reads limits loose computed can gives relations endpoint
  words = endpoint~words
  select
    when language == "DECISION-TABLE" then do
      do f over validation~inputs; self~read(f~name); end
      do row over validation~rows; do i = 1 to validation~inputs~items
        t = row["TESTS"][i]; self~limit(validation~inputs[i]~name, t~literals)
        do o over t~others; self~read(o); self~free(o); self~free(validation~inputs[i]~name); end
      end; end
      do i = 1 to validation~outputs~items
        a = .array~new; do row over validation~rows; if \a~hasItem(row["VALUES"][i][2]) then a~append(row["VALUES"][i][2]); end
        can[validation~outputs[i]] = a
        if validation~policy~word(1) == "COLLECT" & validation~policy~words = 2 then can[validation~outputs[i]] = .nil
      end
    end
    when language == "FEEL" & version == "1.5-profile2" then do
      g = plugin~graph(validation); label = .directory~new; kids = .directory~new
      do n over g["NODES"]; label[n[1]] = n[2]; kids[n[1]] = .array~new; end
      do e over g["EDGES"]; kids[e[1]]~append(e[2]); end
      a = .array~new; ok = self~results(g["NODES"][1][1], label, kids, a)
      if ok then can[""] = a; else can[""] = .nil
    end
    when language == "NUMERIC-DECISION" | language == "FEEL" then do
      if language == "FEEL" then do; w = .array~new; do t over plugin~lex(definition); w~append(t[2]); end; end
      else w = definition~translate(" ", "0A0D09"x)~makeArray(" ")
      a = .array~new; n = .array~new
      do i = 1 to w~items
        if words~binding(w[i]) \== .nil then self~read(w[i])
        else if w[i]~datatype("N") then n~append(w[i] / 1)
        if i > 1 then if wordpos(w[i - 1]~upper, "THEN ELSE") > 0 then a~append(w[i]~strip("B", '"'))
      end
      do f over reads; self~limit(f, n); end
      can[""] = a
    end
    when language == "LITERAL-DECISION" then can[""] = .array~of(definition~strip)
    when language == "NORMATIVE" then do
      do w over definition~translate(" ", "0A0D09"x)~makeArray(" "); if words~binding(w) \== .nil then self~read(w); end
      dates = .array~new; do w over definition~translate(" ", "0A0D09"x)~makeArray(" "); if w~length = 8 & w~datatype("W") then dates~append(w); end
      do f over reads; self~limit(f, dates); if words~field(f)~type \== "BOOLEAN" & definition~lower~pos(" observed ") > 0 then self~free(f); end
      can[""] = "INACTIVE NOT_APPLICABLE EXCUSED"~makeArray(" ")
      k = definition~strip~word(1)~lower
      if k == "oblige" then can[""]~appendAll("PENDING FULFILLED VIOLATED"~makeArray(" "))
      if k == "prohibit" then can[""]~appendAll("PROHIBITED VIOLATED"~makeArray(" "))
      if k == "permit" then can[""]~append("PERMITTED")
    end
    otherwise do                                             /* DATALOG */
      do w over definition~translate(" ", "0A0D09"x || ".,()")~makeArray(" ")
        if words~field(w) == .nil then iterate
        if words~field(w)~type == "RELATION" then do; relations = .true; self~read(w); end
        else if words~binding(w) \== .nil then do; self~read(w); self~free(w); end
      end
      can[""] = .array~of("true", "false")
    end
  end

::method read private
  expose reads endpoint id
  use strict arg f
  if \reads~hasItem(f) then do; reads~append(f); x = endpoint~fields[f]; if x \== .nil then if x~list & x~type \== "RELATION" then if x~type == "ROWS" then endpoint~wrong("ROWS", id, f "has rows: write count(" || f || ") or sum(" || f || ".price)"); else endpoint~wrong("LIST", id, f "is a list: write" f 'has "an item", which is yes or no'); end
::method free private
  expose loose
  use strict arg f
  if \loose~hasItem(f) then loose~append(f)
::method limit private
  expose limits
  use strict arg f, list
  if \limits~hasIndex(f) then limits[f] = .array~new
  do x over list; if \limits[f]~hasItem(x) then limits[f]~append(x); end

/* FEEL: the values an expression can give; .false when it is computed */
::method results private
  expose computed
  use strict arg n, label, kids, out
  k = kids[n]; op = label[n]
  if op == "()" & k~items = 1 then return self~results(k[1], label, kids, out)
  if op == "if" & k~items = 3 then do
    self~tests(k[1], label, kids)
    a = self~results(k[2], label, kids, out); b = self~results(k[3], label, kids, out)
    return a & b
  end
  if k~items = 0 & op~left(1) == '"' then do; if \out~hasItem(op~strip("B", '"')) then out~append(op~strip("B", '"')); return .true; end
  if k~items = 0 & op~datatype("N") then do; if \out~hasItem(op / 1) then out~append(op / 1); return .true; end
  if k~items = 0 & (op == "true" | op == "false") then do; if \out~hasItem(op) then out~append(op); return .true; end
  if op == "-" & k~items = 1 then if label[k[1]]~datatype("N") then do; if \out~hasItem(-label[k[1]]) then out~append(-label[k[1]]); return .true; end
  if wordpos(op, "and or not < <= > >= = !=") > 0 then do
    self~tests(n, label, kids); do v over .array~of("true", "false"); if \out~hasItem(v) then out~append(v); end
    return .true
  end
  self~paths(n, label, kids, computed)
  return .false

/* every condition in it: field against limit is exact, the rest is not */
::method tests private
  use strict arg n, label, kids
  op = label[n]; k = kids[n]
  if wordpos(op, "< <= > >= = !=") > 0 & k~items = 2 then do
    a = self~bare(k[1], label, kids); b = self~bare(k[2], label, kids)
    if a[1] == "F" & b[1] == "V" then do; self~read(a[2]); self~limit(a[2], .array~of(b[2])); return; end
    if a[1] == "V" & b[1] == "F" then do; self~read(b[2]); self~limit(b[2], .array~of(a[2])); return; end
    if a[1] == "?" | b[1] == "?" | a[1] == "F" then do
      free = .array~new; self~paths(n, label, kids, free); do f over free; self~free(f); end
      return
    end
    return
  end
  do c over k; self~tests(c, label, kids); end

::method bare private
  use strict arg n, label, kids
  k = kids[n]; op = label[n]
  if op == "()" & k~items = 1 then return self~bare(k[1], label, kids)
  if op == "-" & k~items = 1 then do; r = self~bare(k[1], label, kids); if r[1] == "V" then if r[2]~datatype("N") then return .array~of("V", -r[2]); return .array~of("?"); end
  if k~items > 0 then return .array~of("?")
  if op~datatype("N") then return .array~of("V", op / 1)
  if op~left(1) == '"' | op == "true" | op == "false" then return .array~of("V", op)
  return .array~of("F", op)

::method paths private
  use strict arg n, label, kids, into
  if kids[n]~items = 0 then do; r = self~bare(n, label, kids); if r[1] == "F" then do; self~read(r[2]); if \into~hasItem(r[2]) then into~append(r[2]); end; return; end
  if label[n] == "if" then do; self~tests(kids[n][1], label, kids); self~paths(kids[n][2], label, kids, into); self~paths(kids[n][3], label, kids, into); return; end
  do c over kids[n]; self~paths(c, label, kids, into); end

/* can it give a value that the output does not have? */
::method outputsCheck
  expose id gives can map endpoint language validation
  if validation == .nil then return
  do o over gives
    f = endpoint~output[o]; key = ""; if language == "DECISION-TABLE" then key = o
    list = can[key]
    if map \== .nil then do
      do k over map~allIndexes~sort
        r = f~read(map[k]); if r[1] \== "OK" then endpoint~wrong("VALUE", id, "map gives" o "a value it does not have:" r[2])
        if list \== .nil then if \list~hasItem(k) then endpoint~wrong("MAP", id, "map names a value that the rule never gives:" k "(it gives" list~makeString("L", ", ") || ")")
      end
      iterate
    end
    if list == .nil then do; if f~type \== "NUMBER" then endpoint~wrong("VALUE", id, "the rule computes a number and" o "is" f~type); iterate; end
    do v over list
      if v == endpoint~abstain then iterate
      if f~list & language == "DECISION-TABLE" then if wordpos(validation~policy, "UNIQUE ANY FIRST PRIORITY") > 0 then do; endpoint~wrong("VALUE", id, o "is a list and the table gives one value"); return; end
      r = f~read(self~class~raw(f, v))
      if r[1] \== "OK" then endpoint~wrong("VALUE", id, "the rule can give" o "a value that is not declared:" r[2])
    end
  end

/* our normal text back to what a JSON value would be */
::method raw class
  use strict arg f, v
  if f~type == "STRING" then return .JsonString~new(v)
  return v

/* what the rule says for this output: .nil for no opinion, else the value;
   or an array WRONG and why */
::method says
  expose map endpoint language
  use strict arg result, o
  key = ""; if language == "DECISION-TABLE" then key = o
  v = .RulesReading~of(result, key)
  f = endpoint~output[o]
  if v == .nil then return .nil
  if v~isA(.Array) then do
    if \f~list then return .array~of("WRONG", o "is one value and the rule gave a list")
    a = .array~new; do x over v; r = f~read(self~class~raw(f, x)); if r[1] \== "OK" then return .array~of("WRONG", r[2]); a~append(r[2]); end
    return .RulesList~new(a)
  end
  if map \== .nil then do
    if \map~hasIndex(v) then return .nil
    return f~read(map[v])[2]
  end
  if v == endpoint~abstain then return .nil
  r = f~read(self~class~raw(f, v))
  if r[1] \== "OK" then return .array~of("WRONG", o "would be" v || ":" r[2])
  return r[2]

/* a list as one opinion */
::class RulesList public
::constant module_version "0.1-dev24"
::constant module_lastChanged "2026-12-23"
::attribute items get
::method init
  expose items
  use strict arg items
::method string
  expose items
  return "[" || items~makeString("L", ", ") || "]"
::method makeString
  return self~string
