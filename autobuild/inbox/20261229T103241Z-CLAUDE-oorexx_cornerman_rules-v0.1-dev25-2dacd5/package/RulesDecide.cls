/* RulesDecide.cls -- one request against one endpoint: which rules apply, and
 *  the decision they make together, or the exact reason that there is none.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesCheck.cls"

::class RulesDecide public
::constant module_version "0.1-dev25"
::constant module_lastChanged "2026-12-23"
::constant askLimit 2000
::attribute budget            /* work for one question of what is missing; 0 is no limit */
::method init
  expose endpoint judge budget
  use strict arg endpoint
  budget = 0
  judge = .RulesJudge~new(endpoint)

/* the facts of a request in normal form: facts, wrong, ignored */
::method facts
  expose endpoint
  use strict arg given
  d = .directory~new; d["facts"] = .directory~new; d["wrong"] = .array~new; d["ignored"] = .array~new
  if \given~isA(.Directory) then do; d["wrong"]~append(self~bad("", "the facts are not a JSON object")); return d; end
  self~read(given, "", d, 0)
  return d

/* an object in the request is read by its parts: applicant.age */
::method read private
  expose endpoint
  use strict arg given, under, d, depth
  do key over given~allIndexes~sort
    n = under || key; f = endpoint~fields[n]
    if f == .nil then do
      if given[key] \== .nil then if given[key]~isA(.Directory) & depth < 8 then do; self~read(given[key], n || ".", d, depth + 1); iterate; end
      d["ignored"]~append(n); iterate
    end
    if endpoint~derived~hasIndex(n) then do; d["wrong"]~append(self~bad(n, "is worked out by rule" endpoint~derived[n][1] "and cannot be sent")); iterate; end
    if f~partOf \== "" then do; d["wrong"]~append(self~bad(n, "is not a parameter: give the list" f~partOf)); iterate; end
    if given[key] == .nil then iterate                              /* null: not known */
    r = f~given(given[key]); if r[1] == "OK" & f~list then endpoint~spread(n, r[2], d["facts"])
    if f~type == "ROWS" then do c over f~extra~sort; d["ignored"]~append(n || "." || c); end
    if r[1] == "OK" then d["facts"][n] = r[2]; else d["wrong"]~append(self~bad(n, r[2]))
  end

::method known private
  expose judge
  use strict arg u
  if judge~standing(u)[1] == "SCOPE_UNKNOWN" then return .false
  return judge~result(u)~status \== "UNKNOWN"

::method bad private
  use strict arg field, why
  d = .directory~new; d["field"] = field; d["why"] = why
  return d

/* every rule and why it does or does not apply */
::method select
  expose endpoint judge
  use strict arg facts, asOf
  judge~request(facts, asOf); a = .array~new
  do u over endpoint~rules
    s = judge~standing(u); d = .directory~new
    d["rule"] = u~id; d["standing"] = s[1]; d["reason"] = s[2]; d["language"] = u~language u~version; d["outputs"] = u~gives
    d["mandatory"] = .RulesSay~bool(u~mandatory); d["priority"] = .RulesSay~num(u~priority); d["needs"] = .array~new
    do x over judge~needs(u); if x \== u then d["needs"]~append(x~id); end
    need = .array~new; do f over judge~fieldsOf(u); if \facts~hasIndex(f) then need~append(f); end
    d["missing"] = need; a~append(d)
  end
  return a

/* the answer to a request */
::method decide
  expose endpoint judge
  use strict arg given, asOf
  return self~judged(self~facts(given), asOf)
/* the same for facts that are read already: what the method facts gives */
::method judged
  expose endpoint judge
  use strict arg r, asOf
  a = .directory~new; a["endpoint"] = endpoint~name; a["asOf"] = .RulesField~pretty("DATE", asOf); a["outputs"] = .directory~new; a["ask"] = .array~new; a["notNeeded"] = .array~new; a["gaps"] = .array~new
  a["ignored"] = r["ignored"]; a["wrong"] = r["wrong"]
  if r["wrong"]~items > 0 then do; a["status"] = "INVALID"; a["rules"] = .array~new; return a; end
  facts = r["facts"]
  a["rules"] = self~select(facts, asOf); by = .directory~new; do d over a["rules"]; by[d["rule"]] = d; d["said"] = .directory~new; d["counted"] = .RulesSay~bool(.false); end
  states = .set~new; asks = .directory~new; idle = .directory~new
  do o over endpoint~outputs
    judge~request(facts, asOf); d = judge~output(o); e = .directory~new; free = .array~new
    if d["status"] == "UNKNOWN" then do
      m = self~missing(o, facts, asOf)
      if m[1] == "SAME" then do; d = m[2]; do f over m[3]; free~append(f); idle[f] = .true; end; end
      else do f over m[3]; if \asks~hasIndex(f) then asks[f] = .array~new; asks[f]~append(o); end
      if m[1] == "ASK" then do f over m[4]; idle[f] = .true; end
    end
    st = d["status"]
    select
      when st == "VALUE" then do; e["status"] = "DECIDED"; e["value"] = self~plain(endpoint~output[o], d["value"]); end
      when st == "GAP" & endpoint~otherwise~hasIndex(o) then do; e["status"] = "DECIDED"; e["value"] = self~plain(endpoint~output[o], endpoint~otherwise[o]); e["otherwise"] = .RulesSay~bool(.true); a["gaps"]~append(self~gap(o, facts, asOf)); end
      when st == "GAP" then do; e["status"] = "GAP"; a["gaps"]~append(self~gap(o, facts, asOf)); end
      when st == "UNKNOWN" then e["status"] = "CLARIFY"
      when st == "FAILED" then do; e["status"] = "RULE_ERROR"; e["why"] = d["note"]; end
      otherwise do; e["status"] = "CONFLICT"; e["why"] = d["note"]; end
    end
    /* who said it: only what the facts that were sent really make a rule say */
    judge~request(facts, asOf); by_ = .array~new; open = .array~new
    if d["status"] \== "UNKNOWN" then do w over d["winners"]
      if free~items = 0 then do; by_~append(w); iterate; end
      if self~known(endpoint~byId[w]) then by_~append(w); else open~append(w)
    end
    e["combine"] = endpoint~combine[o]; e["by"] = by_; if \e~hasIndex("otherwise") then e["otherwise"] = .RulesSay~bool(.false)
    if open~items > 0 & by_~items = 0 then e["note"] = "with the facts that are missing it could be another rule, and the answer would be the same"
    states~put(e["status"]); a["outputs"][o] = e
    do u over endpoint~rules
      if \u~gives~hasItem(o) then iterate
      if judge~standing(u)[1] \== "SELECTED" then iterate
      if \self~known(u) then do; by[u~id]["said"][o] = "not known: a fact is missing"; iterate; end
      r = judge~result(u); v = u~says(r, o)
      if u~language == "DECISION-TABLE" & r~status == "OK" then by[u~id]["rows"] = r~trace
      if v == .nil then iterate
      if \v~isA(.Array) then by[u~id]["said"][o] = self~plain(endpoint~output[o], v)
      if by_~hasItem(u~id) then by[u~id]["counted"] = .RulesSay~bool(.true)
    end
  end
  do f over asks~allIndexes~sort
    q = .directory~new; q["field"] = f; q["type"] = endpoint~fields[f]~type; q["values"] = endpoint~fields[f]~choices; q["for"] = asks[f]; q["rules"] = .array~new
    do u over endpoint~rules; if judge~fieldsOf(u)~hasItem(f) & u~gives~items > 0 then if judge~standing(u)[1] == "SELECTED" | judge~standing(u)[1] == "SCOPE_UNKNOWN" then q["rules"]~append(u~id); end
    a["ask"]~append(q)
  end
  do f over idle~allIndexes~sort; if \asks~hasIndex(f) then a["notNeeded"]~append(f); end
  a["status"] = "DECIDED"
  do s over .array~of("RULE_ERROR", "CONFLICT", "CLARIFY", "GAP"); if states~hasIndex(s) then do; a["status"] = s; leave; end; end
  return a

/* would the facts that are missing change the output? SAME, the outcome and
   the fields; or ASK, the outcome so far, the fields that can change it and
   the fields that cannot */
::method missing private
  expose endpoint judge budget
  use strict arg o, facts, asOf
  judge~spent = 0; judge~limit = budget; uses = .array~new; names = .array~new
  do u over endpoint~rules
    if \u~gives~hasItem(o) then iterate
    s = judge~standing(u)[1]; if s == "OUT_OF_SCOPE" | s == "NOT_IN_FORCE" then iterate
    do x over judge~needs(u)
      if \uses~hasItem(x) then uses~append(x)
      do f over judge~fieldsOf(x); if \facts~hasIndex(f) & \names~hasItem(f) then names~append(f); end
    end
  end
  checker = .RulesCheck~new(endpoint); names = names~sort; hard = checker~hardFields(uses)
  cells = .RulesCells~new(endpoint, names, uses, "", hard, hard)
  w = .RulesWalk~new(judge, o, cells, facts, asOf, self~askLimit, .nil)
  judge~limit = 0; kinds = .directory~new
  do b over w~boxes; kinds[self~outcome(b[1])] = b[1]; end
  open = w~stopped | w~rough~items > 0
  if kinds~items = 1 & \open then return .array~of("SAME", w~boxes[1][1], names)
  unknown = .directory~new; unknown["status"] = "UNKNOWN"; unknown["opinions"] = .array~new; unknown["winners"] = .array~new; unknown["note"] = ""
  if open | w~boxes~items > 150 then return .array~of("ASK", unknown, names, .array~new)
  /* a field matters when two cases that differ in it alone have different outcomes */
  matter = .array~new; idle = .array~new
  do i = 1 to names~items
    if self~matters(w~boxes, i) then matter~append(names[i]); else idle~append(names[i])
  end
  return .array~of("ASK", unknown, matter, idle)

::method matters private
  use strict arg boxes, i
  do p = 1 to boxes~items
    a = boxes[p]
    do q = p + 1 to boxes~items
      b = boxes[q]
      if self~outcome(a[1]) == self~outcome(b[1]) then iterate
      ok = .true
      do j = 1 to a[2]~items while ok
        if j = i then iterate
        both = .false; do k over a[2][j]; if b[2][j]~hasItem(k) then do; both = .true; leave; end; end
        ok = both
      end
      if ok then return .true
    end
  end
  return .false

::method outcome private
  use strict arg d
  if d["status"] == "VALUE" then return "VALUE" d["value"]~string
  if d["status"] == "GAP" then return "GAP"
  return d["status"] d["note"]

/* a value of an output as an answer carries it */
::method plain private
  use strict arg f, v
  if v \== .nil then if v~isA(.RulesList) then return .RulesSay~value(f, v~items)
  return .RulesSay~value(f, v)

/* why nothing was said, and which rows came nearest */
::method gap private
  expose endpoint judge
  use strict arg o, facts, asOf
  judge~request(facts, asOf); objects = .directory~new; objects["FACTS"] = facts
  g = .directory~new; g["output"] = o; g["silent"] = .array~new; near = .array~new
  do u over endpoint~rules
    if \u~gives~hasItem(o) then iterate
    s = judge~standing(u); e = .directory~new; e["rule"] = u~id
    if s[1] \== "SELECTED" then do; e["why"] = s[1]~changeStr("_", " ")~lower || ":" s[2]; g["silent"]~append(e); iterate; end
    e["why"] = "it applies and gives no opinion"; g["silent"]~append(e)
    if u~language \== "DECISION-TABLE" then iterate
    do x over judge~needs(u); if x \== u then do; r = judge~result(x); objects["RULE:" || x~id] = r; end; end
    e["why"] = "no row matches"; v = u~validation; matched = .false
    do row over v~rows
      failed = .array~new
      do i = 1 to v~inputs~items
        x = endpoint~words~value(v~inputs[i]~name, objects); y = .nil; if x[1] == "OK" then y = x[2]
        if row["TESTS"][i]~matches(y, objects) \== 1 then failed~append(.array~of(v~inputs[i], row["TESTS"][i]~text, y))
      end
      if failed~items = 0 then matched = .true
      else near~append(.array~of(failed~items, u~id, row["ID"], failed))
    end
    if matched then e["why"] = "the row that matches gives no opinion"
  end
  best = 999; do n over near; best = min(best, n[1]); end
  a = .array~new
  do n over near
    if n[1] \= best | a~items >= 5 then iterate
    e = .directory~new; e["rule"] = n[2]; e["row"] = n[3]; f = .array~new
    do t over n[4]; it = "not known"; if t[3] \== .nil then it = .RulesField~pretty(t[1]~type, t[3]); f~append(t[1]~name "is" it "and the row needs" t[2]); end
    e["failed"] = f; a~append(e)
  end
  g["nearest"] = a
  return g
