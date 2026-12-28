/* RulesHoles.cls -- the part of RulesDesk that talks a person through the holes in
 *  their rules: one at a time, in plain words, with an example and choices. A choice
 *  becomes a rule for exactly the cases of the hole. It is tried on a copy first and
 *  written only when the example then gets the answer that was chosen.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesCheck.cls"
::requires "RulesDuty.cls"
::requires "RulesBook.cls"

::class RulesHoles public mixinclass Object
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-23"

/* the first hole and how many there are; skip: ids to leave for later */
::method holes
  use strict arg name, skip = ""
  l = self~holeList(name); if self~bad(l) then return l
  d = .directory~new; d["endpoint"] = name; d["proved"] = l["proved"]; d["notes"] = l["notes"]; d["skipped"] = .RulesSay~num(0); left = .array~new; n = 0
  do h over l["holes"]; if wordpos(h["id"], skip) > 0 then n = n + 1; else left~append(h); end
  d["left"] = .RulesSay~num(left~items); d["skipped"] = .RulesSay~num(n)
  if left~items = 0 then do; d["says"] = "No hole is left"; if n > 0 then d["says"] = d["says"] "but the" n "that you put aside"; if \l["proved"]~value then d["says"] = d["says"] || ". Not every case could be looked at, so there may be one that is not seen"; d["says"] = d["says"] || ". Release it to dev to try it."; return d; end
  h = left[1]~copy; h~remove("work"); d["hole"] = h; d["says"] = h["says"]
  return d

/* put a choice. value: for a choice that needs one. reason: where the answer
   comes from; it is kept in the history */
::method fillHole
  use strict arg name, id, choice, value = "", reason = ""
  l = self~holeList(name); if self~bad(l) then return l
  h = .nil; do x over l["holes"]; if x["id"] == id then h = x; end
  if h == .nil then return self~failed("CONFLICT", "that hole is not there any more: ask for the next one")
  c = .nil; do x over h["choices"]; if x["choice"] == choice then c = x; end
  if c == .nil then return self~failed("INVALID_ARGUMENT", "this hole has no choice" choice)
  w = h["work"]; r = .nil
  if h["kind"] == "DATA" then do
    d = self~definition(name); d = d~copy; y = .directory~new; if d["data"] \== .nil then y = d["data"]~copy
    v = value; if c["needsValue"]~value then do; if value~strip == "" then return self~failed("INVALID_ARGUMENT", "this choice needs a value"); end; else v = c["value"]
    k = w["key"]; if k == "law" then v = v~makeArray(" "); if k == "keepDays" then do; if \v~datatype("W") then return self~failed("INVALID_ARGUMENT", "a number of days is needed"); v = .RulesSay~num(v); end; if k == "children" then v = .RulesSay~bool(v == "YES")
    if k~left(7) == "fields." then do; f = .directory~new; if y["fields"] \== .nil then f = y["fields"]~copy; f[k~substr(8)] = v; y["fields"] = f; end; else y[k] = v
    d["data"] = y; r = self~putEndpoint(.RulesSay~json(d), reason); if self~bad(r) then return r
  end
  else do
    f = l["endpoint"]~output[w["output"]]; v = c["value"]; if c["needsValue"]~value then do; g = f~read(.JsonString~new(value)); if f~type == "NUMBER" & value~datatype("N") then g = f~read(value); if f~type == "BOOLEAN" & wordpos(value, "true false") > 0 then g = f~read(.RulesSay~bool(value == "true")); if g[1] \== "OK" then return self~failed("INVALID_ARGUMENT", w["output"] || ":" g[2]); v = .RulesSay~value(f, g[2]); end
    if c["everywhere"] \== .nil then do
      d = self~definition(name)~copy; o = .directory~new; if d["otherwise"] \== .nil then o = d["otherwise"]~copy; o[w["output"]] = v; d["otherwise"] = o; text = .RulesSay~json(d)
      t = self~trial; r = t~putEndpoint(text, reason); if \self~bad(r) then r = self~shows(t, name, w, v); if self~bad(r) then return r; r = self~putEndpoint(text, reason); if self~bad(r) then return r
    end
    else do
      u = .directory~new; u["id"] = "fill-" || id; u["title"] = c["says"]; u["when"] = w["when"]; u["then"] = .directory~new; u["then"][w["output"]] = v; if w["from"] \== "" then u["from"] = w["from"]; if w["until"] \== "" then u["until"] = w["until"]; if reason \== "" then u["source"] = reason; text = .RulesSay~json(u)
      ok = .false; why = ""; do g over w["groups"]; t = self~trial; r = t~putRule(g, "", text, reason); if \self~bad(r) then r = self~shows(t, name, w, v); if \self~bad(r) then do; ok = .true; leave; end; why = r["detail"]; end
      if \ok & h["kind"] == "CONFLICT" & w["tie"] == .true then return self~failed("CONFLICT", "these rules come into force on the same day," w["from"] || ", so no later rule can settle it. Put one of them again, with another day or a narrower condition. Nothing was changed")
      if \ok then return self~failed("CONFLICT", "this choice cannot be written as one rule:" why || ". Nothing was changed")
      r = self~putRule(g, "", text, reason); if self~bad(r) then return r; also = .array~new; do x over r["usedBy"]; if x \== name then also~append(x); end
    end
  end
  n = self~holes(name); if self~bad(n) then return n; n["filled"] = id
  if h["kind"] \== "DATA" & c["everywhere"] == .nil then do; n["rule"] = "fill-" || id; n["group"] = g; if also~items > 0 then n["alsoUsedBy"] = also; end
  return n
::method trial private
  d = self~class~new(.RulesTryStore~new(self~book~storeOf), self~now, self~by); d~effort = self~effort; return d
/* does the example get the answer now? */
::method shows private
  use strict arg t, name, w, v
  given = .RulesSay~json(w["example"]); told = ""; if w["answers"] \== .nil then told = .RulesSay~json(w["answers"]); t~trusting = .true
  a = t~call(name, given, told, "", "", "main", w["asOf"]); if self~bad(a) then return a
  if .RulesSay~json(a["result"][w["output"]]) == .RulesSay~json(v) then return a
  return self~failed("CONFLICT", "with it the example still gets" a["status"])

/* every hole of the rules as they are on the branch main now */
::method holeList private
  use strict arg name
  w = self~make(name, "", 0); if self~bad(w) then return w; w["stage"] = "main"; w["release"] = ""
  out = .directory~new; out["holes"] = .array~new; out["notes"] = .array~new; out["proved"] = .RulesSay~bool(.false); out["endpoint"] = w["endpoint"]
  if w["problems"]~items > 0 then do; e = self~failed("CONFLICT", "correct this first:" w["problems"][1]["rule"] w["problems"][1]["message"]); e["findings"] = w["problems"]; return e; end
  c = .RulesCheck~new(w["endpoint"])~run(self~today, .RulesCheck~defaultLimit, .RulesCheck~maxRegions, .RulesCheck~defaultLimit, self~effort); self~overruled(w, c, self~today)
  proved = .true; do o over c["proof"]~allItems; if o["proof"] \== "PROVED" | o["conflicts"] \== "PROVED" then proved = .false; end; out["proved"] = .RulesSay~bool(proved)
  self~split(c["gaps"], w["questions"]); self~split(c["findings"], w["questions"]); g = .array~new; narrow = .array~new; do x over w["record"]["definition"]["groups"]; if x~isA(.Directory) then do; if x["applies"] == .nil then g~append(x["group"]~string); else narrow~append(x["group"]~string); end; else g~append(x~string); end; g~appendAll(narrow)
  do f over c["findings"]
    if f["code"] == "CONFLICT" & f["region"] \== .nil then do; r = f["region"]; ids = f["rule"]~changeStr(",", " "); mine = .array~new; do i = 1 to ids~words; m = w["record"]["meta"][ids~word(i)]; if m \== .nil then if \mine~hasItem(m["group"]) then mine~append(m["group"]); end; mine~appendAll(g)
      out["holes"]~append(self~hole("CONFLICT", w, f["output"], r, mine, ids)); end
    else if wordpos(f["severity"], "ERROR WARNING") > 0 then out["notes"]~append(strip(self~titleOf(w, f["rule"]) || ":" f["message"], "L", ":")~strip)
  end
  do x over c["gaps"]; if x["otherwise"] \== .nil then iterate; out["holes"]~append(self~hole("GAP", w, x["output"], x, g, "")); end
  do f over self~dutyOf(w)
    if f["severity"] == "ERROR" & f["key"] \== .nil then if wordpos(f["key"], "contact condition basis") > 0 then do; out["holes"]~append(self~dataHole(f)); iterate; end
    if f["severity"] == "ASK" then out["holes"]~append(self~dataHole(f)); else if f["severity"] \== "NOTE" then out["notes"]~append(f["message"])
  end
  return out
::method titleOf private
  use strict arg w, id
  m = w["record"]["meta"][id]; if m == .nil then return id
  if m["title"] \== .nil then return m["title"]~string; return m["rule"]

::method hole private
  use strict arg kind, w, o, r, groups, ids
  h = .directory~new; k = .directory~new; h["kind"] = kind; h["output"] = o; k["output"] = o; k["example"] = r["example"]; k["answers"] = r["answers"]; k["asOf"] = r["asOf"]; k["groups"] = groups; k["when"] = .directory~new; k["from"] = ""; k["until"] = ""; f = w["endpoint"]~output[o]
  sampled = .false; if r["sampled"]~value then sampled = .true; titles = self~fieldNames(w); say_ = .array~new
  do n over r["where"]~allIndexes~sort
    t = r["where"][n]; if t~left(6) == "tried:" then do; sampled = .true; say_~append(titles~at(n) "one of the values that were tried (" || t~substr(8) || ")"); iterate; end
    if n == "as-of date" then do; self~dates(k, t, r["asOf"]); iterate; end
    k["when"][n] = t; say_~append(self~plainly(titles, n, t))
  end
  if k["from"] \== "" & k["from"] \== .RulesField~pretty("DATE", self~today) then say_~append("the day is from" k["from"]); if k["until"] \== "" then say_~append("the day is up to" k["until"])
  /* the rule that came into force last counts: what settles a disagreement needs a day */
  if kind == "CONFLICT" then do; if k["from"] == "" then k["from"] = .RulesField~pretty("DATE", self~today); k["tie"] = .false; do i = 1 to ids~words; m = w["record"]["meta"][ids~word(i)]; if m \== .nil then if m["from"] \== .nil then if m["from"]~string == k["from"] then k["tie"] = .true; end; end
  cond = "in every case"; if say_~items > 0 then cond = "when" say_~makeString("L", " and ")
  ex = .array~new; do n over r["example"]~allIndexes~sort; ex~append(titles~at(n) self~words(r["example"][n])); end; if r["answers"] \== .nil then do n over r["answers"]~allIndexes~sort; ex~append(titles~at(n) self~words(r["answers"][n])); end
  h["example"] = r["example"]; h["asOf"] = r["asOf"]; h["sampled"] = .RulesSay~bool(sampled); h["choices"] = .array~new
  name = o; if f~type == "" then nop
  if kind == "GAP" then h["says"] = "Nothing says what" name "is" cond || "."
  else do
    h["says"] = "Two rules disagree" cond || ":"; t = .array~new; do i = 1 to ids~words; t~append('"' || self~titleOf(w, ids~word(i)) || '"'); end
    q = self~trial; q~trusting = .true; told = ""; if r["answers"] \== .nil then told = .RulesSay~json(r["answers"]); a = q~call(w["endpoint"]~name, .RulesSay~json(r["example"]), told, "", "", "main", r["asOf"], .true); s = .array~new
    if \self~bad(a) then if a["rules"] \== .nil then do x over a["rules"]; if wordpos(x["rule"], ids) > 0 & x["said"]~hasIndex(o) then s~append('"' || self~titleOf(w, x["rule"]) || '" says' self~words(x["said"][o])); end
    if s~items = 0 then s = t; h["says"] = h["says"] s~makeString("L", ", and ") || "."
  end
  if ex~items > 0 then h["says"] = h["says"] "For example:" ex~makeString("L", ", ") || "."
  if sampled then h["says"] = h["says"] "Only some values were tried here, so this may be wider or narrower than it looks."
  h["question"] = "What should" name "be then?"
  if \sampled then do
    if f~values \== .nil & f~type \== "BOOLEAN" then do; if f~values~items <= 12 then do v over f~values; self~choose(h, "" || h["choices"]~items + 1, name "is" self~words(.RulesSay~value(f, v)) cond, .RulesSay~value(f, v), .false); end; end
    else if f~type == "BOOLEAN" then do v over .array~of(.true, .false); self~choose(h, "" || h["choices"]~items + 1, name "is" self~words(.RulesSay~bool(v)) cond, .RulesSay~bool(v), .false); end
    if h["choices"]~items = 0 then self~choose(h, "value", name "is a value that you give" cond, .nil, .true)
  end
  if kind == "GAP" then do
    n = 0; if f~values \== .nil & f~type \== "BOOLEAN" then do; if f~values~items <= 12 then do v over f~values; n = n + 1; self~choose(h, "all-" || n, name "is" self~words(.RulesSay~value(f, v)) "whenever no rule says anything", .RulesSay~value(f, v), .false, .true); end; end
    else if f~type == "BOOLEAN" then do v over .array~of(.true, .false); n = n + 1; self~choose(h, "all-" || n, name "is" self~words(.RulesSay~bool(v)) "whenever no rule says anything", .RulesSay~bool(v), .false, .true); end
    if n = 0 then self~choose(h, "all-value", name "is a value that you give, whenever no rule says anything", .nil, .true, .true)
  end
  y = .directory~new; do n over .array~of("when", "from", "until", "output", "asOf"); y[n] = k[n]; end; y["kind"] = kind; y["ids"] = ids; y["where"] = r["where"]; h["id"] = .RulesBook~digest(.RulesSay~json(y))~left(10); h["work"] = k
  return h
::method choose private
  use strict arg h, id, says, value, needs, everywhere = .nil
  c = .directory~new; c["choice"] = id; c["says"] = says; c["needsValue"] = .RulesSay~bool(needs); if value \== .nil then c["value"] = value; if everywhere \== .nil then c["everywhere"] = .RulesSay~bool(.true); h["choices"]~append(c)
/* the first run of days that holds the example's day */
::method dates private
  use strict arg k, t, day
  d = .RulesField~date(day)
  do x over t~changeStr(", ", ",")~makeArray(",")
    x = x~strip; a = ""; b = ""
    select
      when x~left(2) == ">=" then a = x~substr(3)~strip
      when x~left(1) == ">" then a = .RulesField~pretty("DATE", date("S", date("B", .RulesField~date(x~substr(2)~strip), "S") + 1, "B"))
      when x~left(2) == "<=" then b = x~substr(3)~strip
      when x~left(1) == "<" then b = .RulesField~pretty("DATE", date("S", date("B", .RulesField~date(x~substr(2)~strip), "S") - 1, "B"))
      when x~left(1) == "[" | x~left(1) == "(" then do; parse value x~substr(2, x~length - 2) with a ".." b; if x~left(1) == "(" then a = .RulesField~pretty("DATE", date("S", date("B", .RulesField~date(a), "S") + 1, "B")); if x~right(1) == ")" then b = .RulesField~pretty("DATE", date("S", date("B", .RulesField~date(b), "S") - 1, "B")); end
      otherwise do; a = x; b = x; end
    end
    if (a == "" | .RulesField~date(a) <= d) & (b == "" | .RulesField~date(b) >= d) then do; k["from"] = a; k["until"] = b; return; end
  end
::method fieldNames private
  use strict arg w
  return .RulesNames~new(w)
/* a test in words: [18..120] is 18 to 120 */
::method plainly private
  use strict arg titles, n, t
  if t == "true" | t == "false" then do; h = titles~itemOf(n, t == "true"); if h \== .nil then return h; end
  who = titles~at(n)
  select
    when t == "true" then return who "yes"
    when t == "false" then return who "no"
    when t~left(4) == "not(" then return titles~at(n, "is") "anything but" t~substr(5, t~length - 5)~changeStr('"', "")
    when t~left(2) == ">=" then return who t~substr(3)~strip "or more"
    when t~left(2) == "<=" then return who t~substr(3)~strip "or less"
    when t~left(1) == ">" then return who "more than" t~substr(2)~strip
    when t~left(1) == "<" then return who "less than" t~substr(2)~strip
    when (t~left(1) == "[" | t~left(1) == "(") & t~pos(",") = 0 then do
      parse value t~substr(2, t~length - 2) with a ".." b; x = a "to" b; if t~left(1) == "(" & t~right(1) == ")" then x = "between" a "and" b; else if t~left(1) == "(" then x = "more than" a "and up to" b; else if t~right(1) == ")" then x = "from" a "to less than" b; return who x
    end
    when t~pos(",") > 0 then return who t~changeStr('"', "")~changeStr(", ", " or ")
    otherwise return who t~changeStr('"', "")
  end

::method dataHole private
  use strict arg f
  h = .directory~new; h["kind"] = "DATA"; key = f["key"]; w = .directory~new; w["key"] = key; h["work"] = w; h["says"] = f["message"]; h["question"] = f["message"]; h["choices"] = .array~new; h["id"] = .RulesBook~digest("DATA" key)~left(10); h["sampled"] = .RulesSay~bool(.false)
  t = .nil
  select
    when key == "about" then t = "PEOPLE|Yes, about a person;NOBODY|No, about things or companies only"
    when key == "effect" then t = "SIGNIFICANT|Yes, or not sure;MINOR|No"
    when key == "decides" then t = "MACHINE|The machine alone;PERSON|A person, before anything happens"
    when key == "law" then t = "UK|In the UK;EU|In the EU;UK EU|In both"
    when key == "basis" then t = "CONTRACT|A contract with them needs it;LAW|A law requires or authorises it;EXPLICIT_CONSENT|They agreed expressly;CONSENT|They agreed;LEGITIMATE_INTERESTS|Our legitimate interests;PUBLIC_TASK|A public task;VITAL_INTERESTS|Somebody's life;RECOGNISED_INTERESTS|A recognised legitimate interest (UK)"
    when key == "condition" then t = "EXPLICIT_CONSENT|They agreed expressly to the use of this data;PUBLIC_INTEREST|A contract or a law, and a substantial public interest"
    when key == "children" then t = "YES|Yes;NO|No"
    when key~left(7) == "fields." then t = "NONE|Not about a person;PERSONAL|Personal;SPECIAL|Special: health, origin, belief and the like;CRIMINAL|Crimes or convictions"
    otherwise nop
  end
  if t == .nil then do; s = "Your answer in words"; if key == "keepDays" then s = "A number of days"; self~choose(h, "value", s, .nil, .true); end
  else do x over t~makeArray(";"); parse var x v "|" s; self~choose(h, v~changeStr(" ", "+"), s, v, .false); end
  return h

/* names of fields as people read them */
::class RulesNames
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-23"
::method init
  expose t fields
  use strict arg w
  fields = .nil; if w["endpoint"] \== .nil then fields = w["endpoint"]~fields
  t = .directory~new; d = w["record"]["definition"]; if d["parameters"] \== .nil then do p over d["parameters"]; if p["title"] \== .nil then t[p["name"]~string] = p["title"]~string; end
  do q over w["questions"]~allItems; t[q~name] = 'the answer to "' || q~ask || '"'; end
/* .nil, or an item of a list in words */
::method itemOf
  expose t fields
  use strict arg n, yes
  if fields == .nil then return .nil; f = fields[n]; if f == .nil then return .nil; if f~partOf == "" | f~counts then return .nil
  l = f~partOf; if t~hasIndex(l) then l = t[l]; return .RulesField~hasItem(l, fields[f~partOf]~type, f~item, yes)
::method at
  expose t fields
  use strict arg n, verb = "is"
  if fields \== .nil then if fields~hasIndex(n) then if fields[n]~counts & fields[n]~sums == .nil then do; l = fields[n]~partOf; if t~hasIndex(l) then l = t[l]; return "the number of items in" l verb; end
  if t~hasIndex(n) then return t[n] verb
  return n verb

/* what a trial writes stays here; what it reads and did not write comes from the store */
::class RulesTryStore public
::constant module_version "0.1-dev23"
::constant module_lastChanged "2026-12-23"
::method init
  expose store mine
  use strict arg store
  mine = .directory~new
::method get
  expose store mine
  use strict arg key
  if mine~hasIndex(key) then return mine[key]
  return store~get(key)
::method put
  expose mine
  use strict arg key, value
  mine[key] = value; return .true
::method entries
  expose store mine
  a = .array~new; seen = .set~new; do e over store~entries; if mine~hasIndex(e["key"]) then do; f = .directory~new; f["key"] = e["key"]; f["value"] = mine[e["key"]]; a~append(f); end; else a~append(e); seen~put(e["key"]); end
  do k over mine~allIndexes~sort; if \seen~hasIndex(k) then do; f = .directory~new; f["key"] = k; f["value"] = mine[k]; a~append(f); end; end
  return a
