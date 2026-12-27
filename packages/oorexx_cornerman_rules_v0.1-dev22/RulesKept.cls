/* RulesKept.cls -- the part of RulesDesk for kept cases: answers that a customer knows
 *  and that must stay as they are. The check says whether rules agree and leave no gap;
 *  only the customer can say whether they are right. Each release is held against the
 *  cases, and none goes to live or prod while one is broken.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
::options digits 34
::requires "RulesSay.cls"
::requires "RulesBook.cls"
::requires "RulesJudge.cls"
::requires "RulesDecide.cls"
::requires "RulesDuty.cls"

::class RulesKept public mixinclass Object
::constant module_version "0.1-dev22"
::constant module_lastChanged "2026-12-24"
::constant keptMost 50
::constant keptRows 1000        /* rows of baskets in all cases together: each check reads them all */
::constant keptTold 10          /* a release explains so many broken ones and counts the rest */

/* keep a case, or change one. parameters, result and answers: JSON text */
::method putCase
  use strict arg name, title, parameters, result, asOf = "", answers = "", reason = ""
  title = title~strip; if title == "" | title~length > 100 | title~verify(xrange("00"x, "1F"x), "match") > 0 then return self~failed("INVALID_ARGUMENT", "a case needs a name of 1 to 100 characters")
  w = self~make(name, "", 0); if self~bad(w) then return w
  if w["problems"]~items > 0 then return self~failed("CONFLICT", "correct the rules first:" w["problems"][1]["message"])
  given = self~json(parameters, "parameters"); if self~bad(given) then return given; want = self~json(result, "result"); if self~bad(want) then return want
  told = .directory~new; if answers \== "" then do; told = self~json(answers, "answers"); if self~bad(told) then return told; end
  day = ""; if asOf \== "" then do; day = .RulesField~date(asOf); if day == "" then return self~failed("INVALID_ARGUMENT", "as_of is not a date YYYY-MM-DD:" asOf); day = .RulesField~pretty("DATE", day); end
  e = w["endpoint"]; if want~items = 0 then return self~failed("INVALID_ARGUMENT", "result says what must come, for example {""" || e~outputs[1] || """: ...}")
  x = .directory~new; x["parameters"] = given; x["answers"] = told; x["asOf"] = day; x["result"] = .directory~new
  do o over want~allIndexes~sort
    f = e~output[o]; if f == .nil then return self~failed("INVALID_ARGUMENT", "the endpoint gives no result" o "(it gives" e~outputs~makeString("L", ", ") || ")")
    if want[o] == .nil then return self~failed("INVALID_ARGUMENT", "result" o "has no value")
    /* what every rule says is a list; the value for otherwise is not */
    list = want[o]; many = e~combine[o] == "COLLECT" & list~isA(.Array); if \many & e~combine[o] == "COLLECT" & \e~otherwise~hasIndex(o) then return self~failed("INVALID_ARGUMENT", "result" o "collects what every rule says, so it is a list"); if \many then list = .array~of(list)
    a = .array~new; do i over list; if i == .nil then return self~failed("INVALID_ARGUMENT", "result" o "has no value"); v = f~read(.RulesSay~raw(i)); if v[1] \== "OK" then return self~failed("INVALID_ARGUMENT", "result" o || ":" v[2]); a~append(.RulesSay~value(f, v[2])); end
    if many then x["result"][o] = a; else x["result"][o] = a[1]
  end
  kit = self~keptKit(e); z = self~keptFacts(w, x, kit[2]); if z~isA(.String) then return self~failed("INVALID_ARGUMENT", z)
  r = self~keptOf(name); old = r["cases"][title]
  if old == .nil & r["cases"]~items >= self~keptMost then return self~failed("CONFLICT", "an endpoint keeps at most" self~keptMost "cases")
  x["by"] = self~by; x["at"] = self~now; x["reason"] = reason; r["cases"][title] = x
  n = 0; do y over r["cases"]~allItems; do v over y["parameters"]~allItems; if v~isA(.Array) then if v~items > 0 then if v[1]~isA(.Directory) then n = n + v~items; end; end
  if n > self~keptRows then return self~failed("CONFLICT", "the cases of an endpoint hold at most" self~keptRows "rows together, and with this one it is" n || ": a case needs only the rows that matter")
  word = "kept"; if old \== .nil then word = "changed"; z = self~keptWrite(name, r, title, word, old, x, reason); if self~bad(z) then return z
  d = self~keptRun(w, title, x, kit); d["endpoint"] = name; d["action"] = word; d["count"] = .RulesSay~num(r["cases"]~items)
  if .RulesDuty~people(w["record"]["definition"]["data"]) then d["note"] = "This endpoint decides about people. A case is kept as you wrote it: use invented people, never the data of a real one."
  return d

::method takeCase
  use strict arg name, title, reason = ""
  if self~book~load("N|" || name) == .nil then return self~failed("NOT_FOUND", "no endpoint" name)
  title = title~strip; r = self~keptOf(name); old = r["cases"][title]; if old == .nil then return self~failed("NOT_FOUND", "no case" .RulesSay~quoted(title))
  r["cases"]~remove(title); z = self~keptWrite(name, r, title, "removed", old, .nil, reason); if self~bad(z) then return z
  d = .directory~new; d["endpoint"] = name; d["case"] = title; d["action"] = "removed"; d["count"] = .RulesSay~num(r["cases"]~items); return d

/* all of them, run against what: main, a stage, or a release by number; history: the changes too */
::method casesOf
  use strict arg name, what = "", history = .false
  if what == "" then what = "main"
  if what == "main" then do; w = self~make(name, "", 0); if \self~bad(w) then if w["problems"]~items > 0 then return self~failed("CONFLICT", "correct the rules first:" w["problems"][1]["message"]); end
  else w = self~named(name, what)
  if self~bad(w) then return w
  r = self~keptOf(name); k = self~keptAll(name, w, .true); d = .directory~new; d["endpoint"] = name; d["of"] = what; d["count"] = .RulesSay~num(r["cases"]~items); d["broken"] = .RulesSay~num(k["brokenCount"]); d["cases"] = k["all"]
  if history then do; d["history"] = .array~new; do i = 1 to r["moves"]~string; y = self~book~load("KH|" || name || "|" || i); if y \== .nil then d["history"]~append(y); end; end
  return d

/* every case against one state of the rules. all: those that hold as well */
::method keptAll
  use strict arg name, w, all = .false
  d = .directory~new; d["broken"] = .array~new; d["brokenCount"] = 0; d["all"] = .array~new; r = self~keptOf(name); d["count"] = r["cases"]~items; if d["count"] = 0 then return d
  kit = self~keptKit(w["endpoint"])
  do t over r["cases"]~allIndexes~sort
    x = r["cases"][t]; brief = \all & d["broken"]~items >= self~keptTold
    y = self~keptRun(w, t, x, kit, brief); if \y["holds"]~value then do; d["brokenCount"] = d["brokenCount"] + 1; if \brief then d["broken"]~append(y); end; if \all then iterate
    do k over .array~of("parameters", "answers", "asOf", "by", "at", "reason"); y[k] = x[k]; end; d["all"]~append(y)
  end
  return d
/* the words for a refusal, or "" */
::method keptWords
  use strict arg k
  if k["broken"]~items = 0 then return ""
  a = .array~new; do i = 1 to min(3, k["broken"]~items); a~append(k["broken"][i]["says"]); end
  t = k["brokenCount"] "of" k["count"] "kept cases"; if k["count"] = 1 then t = "the kept case"; else if k["brokenCount"] = 1 then t = "1 of" k["count"] "kept cases"
  v = "are"; if k["brokenCount"] = 1 then v = "is"
  return t v "broken." a~makeString("L", ". ") || ". Correct the rule, or change the case with rules.case_put when the new answer is the right one"

/* one case: case, holds, expected, got, says, because */
::method keptRun private
  use strict arg w, title, x, kit, brief = .false
  judge = kit[1]
  d = .directory~new; d["case"] = title; d["expected"] = x["result"]; d["got"] = .directory~new; d["because"] = .array~new; d["holds"] = .RulesSay~bool(.false)
  f = self~keptFacts(w, x, kit[2]); if f~isA(.String) then do; d["says"] = .RulesSay~quoted(title) || ":" f; return d; end
  e = w["endpoint"]; day = self~today; if x["asOf"] \== "" then day = .RulesField~date(x["asOf"])
  told = .array~new; late = .nil
  do o over x["result"]~allIndexes~sort
    judge~request(f["facts"], day); y = judge~output(o); s = y["status"]; v = .nil; by_ = y["winners"]; note = y["note"]; needs = ""
    if s == "UNKNOWN" then do                                 /* a fact is not known: perhaps it changes nothing */
      if late == .nil then late = kit[2]~judged(f, day)
      z = late["outputs"][o]; if z~hasIndex("value") then do; s = "OTHER"; v = z["value"]; by_ = z["by"]; end
      else do; s = z["status"]; note = ""; if z["why"] \== .nil then note = z["why"]; a = .array~new; do q over late["ask"]; if q["for"]~hasItem(o) then a~append(q["field"]); end; needs = a~makeString("L", ", "); end
    end
    if s == "VALUE" then do; v = y["value"]; if v~isA(.RulesList) then v = v~items; v = .RulesSay~value(e~output[o], v); end
    if s == "GAP" & e~otherwise~hasIndex(o) then v = .RulesSay~value(e~output[o], e~otherwise[o])
    if v \== .nil then d["got"][o] = v
    if v \== .nil then if .RulesSay~json(v) == .RulesSay~json(x["result"][o]) then iterate
    if brief then return d
    names = .array~new; do i over by_; m = w["record"]["meta"][i]; if m == .nil then iterate; n = m["rule"]; if m["title"] \== .nil then n = n "(" || m["title"]~string || ")"; names~append(n); d["because"]~append(m["rule"]); end
    t = o "should be" .RulesSay~json(x["result"][o]) "and"
    select
      when v \== .nil then t = t "is" .RulesSay~json(v)
      when s == "GAP" then t = t "no rule covers the case"
      when needs \== "" then do; q = .false; do n over needs~changeStr(",", "")~makeArray(" "); if w["questions"]~hasIndex(n) then q = .true; end; t = t "needs" needs; if q then t = t || ": put the answer in answers, because a case asks nobody"; end
      otherwise t = t "the rules do not agree or fail:" note
    end
    if names~items > 0 then t = t || ", because of" names~makeString("L", ", ")
    told~append(t)
  end
  if told~items = 0 then do; d["holds"] = .RulesSay~bool(.true); d["says"] = .RulesSay~quoted(title) "holds"; end; else d["says"] = .RulesSay~quoted(title) || ":" told~makeString("L", "; ")
  return d

/* the facts of a case as the judge takes them; or, as text, what makes it impossible
   for this state of the endpoint */
::method keptFacts private
  use strict arg w, x, decide
  e = w["endpoint"]; q = w["questions"]; all = .directory~new
  do n over x["parameters"]~allIndexes; if q~hasIndex(n) then return n "is a question: its answer goes in answers"; all[n] = self~keptRaw(x["parameters"][n]); end
  do n over x["answers"]~allIndexes; if \q~hasIndex(n) then return n "is not a question of this endpoint"; all[n] = self~keptRaw(x["answers"][n]); end
  do o over x["result"]~allIndexes~sort; if \e~output~hasIndex(o) then return "there is no result" o "any more"; end
  f = decide~facts(all); if f["ignored"]~items > 0 then return f["ignored"][1] "is not a parameter"; if f["wrong"]~items > 0 then return f["wrong"][1]["field"] f["wrong"][1]["why"]
  do r over w["record"]["required"]; if \f["facts"]~hasIndex(r) then return "the parameter" r "is required"; end
  return f
/* as json.cls would have given it, also inside a list */
::method keptRaw private
  use strict arg v
  if v~isA(.Array) | v~isA(.Directory) then return .json~new~fromJson(.RulesSay~json(v))
  return .RulesSay~raw(v)
/* one judge and one reader for all cases: to make them walks through every rule */
::method keptKit private
  use strict arg e
  return .array~of(.RulesJudge~new(e), .RulesDecide~new(e))
::method keptOf private
  use strict arg name
  r = self~book~load("KC|" || name); if r == .nil then do; r = .directory~new; r["cases"] = .directory~new; r["moves"] = .RulesSay~num(0); end
  return r
/* the change first, then the cases: a change that is told and not done can be seen, one that is done and not told cannot */
::method keptWrite private
  use strict arg name, r, title, action, was, is, reason
  n = r["moves"]~string + 1; x = .directory~new; x["case"] = title; x["action"] = action; x["was"] = was; x["is"] = is; x["by"] = self~by; x["at"] = self~now; x["reason"] = reason
  if \self~book~save("KH|" || name || "|" || n, x) then return self~failed("INTERNAL", "the change could not be written")
  r["moves"] = .RulesSay~num(n); if \self~book~save("KC|" || name, r) then return self~failed("INTERNAL", "the case could not be written")
  return x
