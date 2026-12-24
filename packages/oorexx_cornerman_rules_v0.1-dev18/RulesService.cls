/* RulesService.cls -- a customer's library of decision endpoints: check,
 *  publish, list, select, decide. It keeps nothing itself: the store it is
 *  given (put, get, entries) is one customer's own, so another customer's
 *  rules cannot be named, seen or used.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesDecide.cls"
::requires "RulesDmn.cls"
::requires "crypto.cls"

::class RulesService public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-23"
::constant maxText 262144
::constant maxFacts 65536
::attribute effort            /* the work that one check may do; 0 is no limit */
/* store: put(key, text), get(key) or .nil, entries (each a directory with key
   and value). today: the day in use when a request gives none. */
::method init
  expose store today effort
  use strict arg store, today
  effort = 0
  today = .RulesField~date(today)

::method digest class
  use strict arg text
  return .SHA256~new(text)~digest~lower

::method failed private
  use strict arg code, detail
  d = .directory~new; d["error"] = code; d["detail"] = detail
  return d

::method languages
  d = .directory~new; a = .array~new
  do l over .RulesLanguages~table
    e = .directory~new; e["language"] = l[1]; e["versions"] = l[2]~makeArray(" "); e["use"] = l[3]; e["values"] = "numbers; true and false as 1 and 0; dates as YYYYMMDD"
    if l[1] == "DECISION-TABLE" then e["values"] = "numbers, text, true and false, dates"
    if l[1] == "DATALOG" then e["values"] = "relations, and numbers as above"
    if l[1] == "LITERAL-DECISION" then e["values"] = "none"
    e["grammar"] = .RulesLanguages~engine~plugin(l[1], l[2]~word(1))~describe["GRAMMAR"]
    a~append(e)
  end
  d["languages"] = a; d["policies"] = .RulesTablePlugin~policies~makeArray(","); d["combine"] = .RulesEndpoint~combines~makeArray(" ")
  d["import"] = "DMN XML decision tables become DECISION-TABLE rules; what cannot be carried over is named"
  return d

/* a declaration as text to an endpoint; or an error directory */
::method read private
  use strict arg text
  if text~length > self~maxText then return self~failed("INVALID_ARGUMENT", "the declaration is longer than" self~maxText "characters")
  read_ = .RulesText~clean(text); why = .RulesText~twiceSaid(read_); if why \== "" then return self~failed("INVALID_ARGUMENT", "the declaration:" why)
  signal on syntax name bad
  d = .json~new~fromJson(read_)
  return .RulesEndpoint~new(d)
bad:
  return self~failed("INVALID_ARGUMENT", "the declaration is not JSON that can be read:" condition("O")~message~string)

::method today private
  expose today
  use strict arg asOf
  if asOf == "" then return today
  return .RulesField~date(asOf)

/* 1. are the rules compatible? */
::method check
  use strict arg text, asOf = ""
  day = self~today(asOf); if day == "" then return self~failed("INVALID_ARGUMENT", "asOf is not a date YYYY-MM-DD:" asOf)
  e = self~read(text); if e~isA(.Directory) then return e
  r = .RulesCheck~new(e)~run(day, .RulesCheck~defaultLimit, .RulesCheck~maxRegions, .RulesCheck~defaultLimit, self~effort)
  r["endpoint"] = e~name; r["version"] = e~version; r["digest"] = self~class~digest(text); r["asOf"] = .RulesField~pretty("DATE", day)
  r["rules"] = .RulesSay~num(e~rules~items)
  return r

::method publish
  expose store
  use strict arg text, acceptGaps = .false
  r = self~check(text); if r~hasIndex("error") then return r
  key = "V|" || r["endpoint"] || "|" || r["version"]; old = self~load(r["endpoint"], r["version"])
  if old \== .nil then do
    if old["digest"] \== r["digest"] then return self~failed("CONFLICT", r["endpoint"] "version" r["version"] "is published with other text, and a published version never changes: give the new text a new version")
    r["published"] = .RulesSay~bool(.true); r["already"] = .RulesSay~bool(.true); return r
  end
  r["already"] = .RulesSay~bool(.false); r["published"] = .RulesSay~bool(.false)
  if r["status"] == "INCOMPATIBLE" then do; r["reason"] = "the rules have errors"; return r; end
  if r["status"] == "COMPATIBLE_WITH_GAPS" & \acceptGaps then do; r["reason"] = "there are gaps: add rules, declare otherwise, or publish again and accept the gaps"; return r; end
  d = .directory~new; d["text"] = text; d["digest"] = r["digest"]; d["status"] = r["status"]; d["gaps"] = .RulesSay~num(r["gaps"]~items)
  if \store~put(key, .RulesSay~json(d)) then return self~failed("INTERNAL", "the library could not be written")
  c = .directory~new; c["version"] = r["version"]
  if \store~put("C|" || r["endpoint"], .RulesSay~json(c)) then return self~failed("INTERNAL", "the version is stored, and could not be made the current one: publish it again")
  r["published"] = .RulesSay~bool(.true)
  return r

::method load private
  expose store
  use strict arg name, version
  t = store~get("V|" || name || "|" || version); if t == .nil then return .nil
  d = .json~new~fromJson(t)
  o = .directory~new; do k over d~allIndexes; o[k] = d[k]~string; end
  if self~class~digest(o["text"]) \== o["digest"] then return .nil      /* not what was published */
  return o

::method current private
  expose store
  use strict arg name
  t = store~get("C|" || name); if t == .nil then return ""
  return .json~new~fromJson(t)["version"]~string

::method list
  expose store
  d = .directory~new; a = .array~new
  do x over store~entries
    parse value x["key"] with kind "|" name "|" version
    if kind \== "V" then iterate
    o = self~load(name, version); e = .directory~new; e["endpoint"] = name; e["version"] = version
    if o == .nil then do; e["status"] = "DAMAGED"; a~append(.array~of(name version, e)); iterate; end
    e["digest"] = o["digest"]; e["status"] = o["status"]; e["gaps"] = .RulesSay~num(o["gaps"]); e["current"] = .RulesSay~bool(self~current(name) == version)
    p = self~read(o["text"]); e["title"] = p~title; e["fields"] = .array~new; e["outputs"] = p~outputs; e["rules"] = .RulesSay~num(p~rules~items)
    do f over p~fields~allIndexes~sort; if \p~derived~hasIndex(f) then do; g = .directory~new; g["name"] = f; g["type"] = p~fields[f]~type; g["values"] = p~fields[f]~choices; e["fields"]~append(g); end; end
    a~append(.array~of(name version, e))
  end
  k = .directory~new; do x over a; k[x[1]] = x[2]; end
  d["endpoints"] = .array~new; do n over k~allIndexes~sort; d["endpoints"]~append(k[n]); end
  return d

/* the endpoint for a request: an array of endpoint, version, digest; or an
   error or a question. No name: the only one that these facts fit. */
::method find private
  expose store
  use strict arg name, version, facts, day
  if name \== "" then do
    if version == "" then version = self~current(name)
    o = .nil; if version \== "" then o = self~load(name, version)
    if o == .nil then return self~failed("NOT_FOUND", "no published endpoint" strip(name version))
    return .array~of(self~read(o["text"]), version, o["digest"], .true)
  end
  fit = .array~new; tried = .array~new
  do x over store~entries
    parse value x["key"] with kind "|" n
    if kind \== "C" then iterate
    v = self~current(n); o = self~load(n, v); if o == .nil then iterate
    e = self~read(o["text"]); dec = .RulesDecide~new(e); f = dec~facts(facts); why = ""
    if f["ignored"]~items > 0 then why = "has no field" f["ignored"]~makeString("L", ", ")
    else if f["wrong"]~items > 0 then why = f["wrong"][1]["field"] || ":" f["wrong"][1]["why"]
    else do
      any = .false; do s over dec~select(f["facts"], day); if s["outputs"]~items > 0 then if s["standing"] == "SELECTED" | s["standing"] == "SCOPE_UNKNOWN" then any = .true; end
      if \any then why = "none of its rules applies to this request"
    end
    t = .directory~new; t["endpoint"] = n; t["version"] = v; t["title"] = e~title; t["fits"] = .RulesSay~bool(why == ""); t["why"] = why; tried~append(t)
    if why == "" then fit~append(.array~of(e, v, o["digest"], .true))
  end
  if fit~items = 1 then return fit[1]
  d = .directory~new; d["endpoints"] = tried
  if fit~items = 0 then do; d["status"] = "NO_ENDPOINT"; d["why"] = "no endpoint in the library fits these facts"; end
  else do; d["status"] = "WHICH_ENDPOINT"; d["why"] = "these facts fit" fit~items "endpoints: name one"; end
  return d

::method facts private
  use strict arg text
  if text~length > self~maxFacts then return "too long"
  text = .RulesText~clean(text); if .RulesText~twiceSaid(text) \== "" then return .RulesText~twiceSaid(text)
  signal on syntax name bad
  return .json~new~fromJson(text)
bad:
  return "not JSON"

/* 2. which rules apply; 3. the decision. text: a declaration to try without
   publishing it; then name and version are not used. */
::method select
  use strict arg name, version, facts, asOf = "", text = ""
  return self~answer("SELECT", name, version, facts, asOf, text)
::method decide
  use strict arg name, version, facts, asOf = "", text = ""
  return self~answer("DECIDE", name, version, facts, asOf, text)

::method answer private
  use strict arg kind, name, version, facts, asOf, text
  day = self~today(asOf); if day == "" then return self~failed("INVALID_ARGUMENT", "asOf is not a date YYYY-MM-DD:" asOf)
  f = self~facts(facts); if \f~isA(.Directory) then return self~failed("INVALID_ARGUMENT", "facts must be JSON text: an object of field to value")
  if text \== "" then do
    e = self~read(text); if e~isA(.Directory) then return e
    if e~problems~items > 0 then do; d = self~failed("INVALID_ARGUMENT", "the declaration has errors"); d["findings"] = e~problems; return d; end
    w = .array~of(e, e~version, self~class~digest(text), .false)
  end
  else do; w = self~find(name, version, f, day); if w~isA(.Directory) then return w; end
  dec = .RulesDecide~new(w[1]); dec~budget = self~effort
  if kind == "DECIDE" then a = dec~decide(f, day)
  else do
    a = .directory~new; r = dec~facts(f); a["wrong"] = r["wrong"]; a["ignored"] = r["ignored"]; a["rules"] = dec~select(r["facts"], day)
    a["status"] = "SELECTED"; if r["wrong"]~items > 0 then a["status"] = "INVALID"
    n = 0; do s over a["rules"]; if s["standing"] == "SELECTED" & s["outputs"]~items > 0 then n = n + 1; end
    if n = 0 & r["wrong"]~items = 0 then do; a["status"] = "NO_RULE"; do s over a["rules"]; if s["standing"] == "SCOPE_UNKNOWN" & s["outputs"]~items > 0 then a["status"] = "CLARIFY"; end; end
    a["asOf"] = .RulesField~pretty("DATE", day)
  end
  a["endpoint"] = w[1]~name; a["version"] = w[2]; a["digest"] = w[3]; a["published"] = .RulesSay~bool(w[4])
  return a

::method convert
  use strict arg xml, name, version
  if xml~length > self~maxText then return self~failed("INVALID_ARGUMENT", "the model is longer than" self~maxText "characters")
  d = .RulesDmn~convert(xml, name, version)
  if d~hasIndex("error") then return d
  d["text"] = .RulesSay~json(d["declaration"]); d~remove("declaration")
  return d

/* a store in memory, for tests and for the command line */
::class RulesMemoryStore public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-23"
::method init
  expose d
  d = .directory~new
::method put
  expose d
  use strict arg k, v
  d[k] = v
  return .true
::method get
  expose d
  use strict arg k
  return d[k]
::method entries
  expose d
  a = .array~new; do k over d~allIndexes~sort; e = .directory~new; e["key"] = k; e["value"] = d[k]; a~append(e); end
  return a
