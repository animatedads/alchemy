/* RulesImpact.cls -- where two versions of an endpoint answer differently: from
 *  what, to what, and one call that shows it. Both are run by their own judge.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesCheck.cls"

/* two judges that answer as one: SAME, or CHANGED with both answers */
::class RulesPair public
::constant module_version "0.1-dev22"
::constant module_lastChanged "2026-12-23"
::method init
  expose one two
  use strict arg one, two
::method tired
  expose one
  return one~tired
::method request
  expose one two
  use strict arg facts, asOf
  one~request(facts, asOf); two~request(facts, asOf)
::method output
  expose one two
  use strict arg o
  d = .directory~new; d["opinions"] = .array~new; d["winners"] = .array~new; d["value"] = .nil; d["note"] = ""
  a = self~word(one, o); c = self~word(two, o)
  if a == "UNKNOWN" | c == "UNKNOWN" then d["status"] = "UNKNOWN"
  else if a == c then d["status"] = "SAME"
  else do; d["status"] = "CHANGED"; d["value"] = .array~of(a, c); d["note"] = a "to" c; end
  return d
::method word private
  use strict arg judge, o
  r = judge~output(o)
  select
    when r["status"] == "VALUE" then return "VALUE" r["value"]~string
    when r["status"] == "UNKNOWN" then return "UNKNOWN"
    when r["status"] == "GAP" & judge~endpoint~otherwise~hasIndex(o) then return "VALUE" judge~endpoint~otherwise[o]~string
    when r["status"] == "GAP" then return "GAP"
    when r["status"] == "FAILED" then return "RULE_ERROR"
    otherwise return r["status"]
  end

::class RulesImpact public
::constant module_version "0.1-dev22"
::constant module_lastChanged "2026-12-23"
::method alone class private
  use strict arg a, b
  out = .array~new
  do n over a~fields~allIndexes~sort; f = a~fields[n]; if f~partOf == "" | b~fields~hasIndex(n) then iterate; l = b~fields[f~partOf]; if l == .nil then iterate; if \l~list then iterate; if f~sums \== .nil then do; if l~type == "ROWS" then if .RulesSum~new(l, f~sums)~problem == "" then out~append(f); iterate; end; if f~counts then do; out~append(f); iterate; end
    v = f~item; if l~type == "STRING" then v = .JsonString~new(v); if l~read(v)[1] == "OK" then out~append(f); end
  return out
/* one, two: endpoints. Changes for each output that both have, and what cannot
   be compared */
::method run class
  use strict arg one, two, asOf, limit = 6000, most = 25, budget = 0
  d = .directory~new; d["changes"] = .array~new; d["proof"] = .directory~new; d["notCompared"] = .array~new
  /* an item of a list that only one of the two speaks of: the other one is asked on it as well */
  only1 = self~alone(one, two); only2 = self~alone(two, one); if only1~items > 0 then two = two~hearing(only1); if only2~items > 0 then one = one~hearing(only2)
  j1 = .RulesJudge~new(one); j2 = .RulesJudge~new(two); j1~limit = budget % (2 * max(1, two~outputs~items)); pair = .RulesPair~new(j1, j2); c1 = .RulesCheck~new(one); c2 = .RulesCheck~new(two)
  /* the calls that the newer one accepts: its fields, wherever they are looked at */
  do f over one~fields~allIndexes~sort
    if one~fields[f]~partOf \== "" then iterate
    if \two~fields~hasIndex(f) then do; d["notCompared"]~append("the parameter" f "is gone"); iterate; end
    if one~fields[f]~type \== two~fields[f]~type | one~fields[f]~list \= two~fields[f]~list | one~fields[f]~choices \== two~fields[f]~choices then d["notCompared"]~append("the parameter" f "was" one~fields[f]~type || "," one~fields[f]~choices || ", and is" two~fields[f]~type || "," two~fields[f]~choices || ": compared on what it allows now")
  end
  do f over two~fields~allIndexes~sort; if \one~fields~hasIndex(f) & two~fields[f]~partOf == "" then d["notCompared"]~append("the parameter" f "is new"); end
  do o over one~outputs; if \two~output~hasIndex(o) then d["notCompared"]~append(o "no longer comes back"); end
  do o over two~outputs
    if \one~output~hasIndex(o) then do; d["notCompared"]~append(o "is new"); iterate; end
    uses = .array~new; names = .array~new; hard = .array~new
    do s over .array~of(.array~of(one, j1, c1), .array~of(two, j2, c2))
      mine = .array~new
      do u over s[1]~rules; if u~gives~hasItem(o) then do x over s[2]~needs(u); if \mine~hasItem(x) then mine~append(x); end; end
      do n over s[3]~ordered(mine); if \names~hasItem(n) & two~fields~hasIndex(n) then names~append(n); end
      do n over s[3]~hardFields(mine); if \hard~hasItem(n) then hard~append(n); end
      uses~appendAll(mine)
    end
    j1~spent = 0; cells = .RulesCells~new(two, names, uses, asOf, hard, hard)
    w = .RulesWalk~new(pair, o, cells, .directory~new, asOf, min(limit, max(300, 60000 % max(1, uses~items))), .nil)
    state = "PROVED"; if w~stopped | w~rough~items > 0 then state = "SAMPLED"
    p = .directory~new; p["proof"] = state; p["cases"] = .RulesSay~num(cells~size); p["steps"] = .RulesSay~num(w~steps + w~samples); d["proof"][o] = p
    kinds = .directory~new
    do b over w~boxes; if b[1]["status"] \== "CHANGED" then iterate; k = b[1]["note"]; if \kinds~hasIndex(k) then kinds[k] = .array~new; kinds[k]~append(b); end
    do k over kinds~allIndexes~sort
      n = 0; list = .RulesWalk~merge(kinds[k])
      do b over list
        n = n + 1; if n > most then do; d["notCompared"]~append(o":" (list~items - most) "more changes" k "are not listed"); leave; end
        r = c2~regionOf(o, cells, b, state, w~rough); if r~hasIndex("unsure") then do; d["notCompared"]~append(o || ": there may be a change when" r["when"] || ", but no rows for" r["unsure"] "were found that show it"); iterate; end; r["was"] = b[1]["value"][1]~changeStr("VALUE ", ""); r["is"] = b[1]["value"][2]~changeStr("VALUE ", ""); d["changes"]~append(r)
      end
    end
  end
  d["status"] = "NO_CHANGE"; if d["changes"]~items > 0 then d["status"] = "CHANGES"
  return d
