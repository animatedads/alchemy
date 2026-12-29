/* RulesDesk.cls -- all that a customer does with decision endpoints: groups of
 *  rules, endpoints, releases in dev, live and prod, calls, reports. It sees
 *  one customer's store and nothing else.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesShelf.cls"
::requires "RulesService.cls"
::requires "RulesMake.cls"
::requires "RulesImpact.cls"
::requires "RulesReport.cls"
::requires "RulesRights.cls"
::requires "RulesChain.cls"
::requires "RulesHoles.cls"
::requires "RulesKept.cls"
::requires "RulesExamples.cls"
::requires "RulesOverrule.cls"
::requires "RulesPaste.cls"

::class RulesDesk public inherit RulesRights RulesChain RulesHoles RulesKept RulesExamples RulesOverrule
::constant module_version "0.1-dev27"
::constant module_lastChanged "2026-12-23"
::constant stages "dev live prod"
::attribute effort            /* the work that one check may do, in rules heard; 0 is no limit */
::attribute answerer          /* who puts questions to an LLM or an API, or .nil */
::attribute agent             /* the agent that acts for a person, as it names itself, or "" */
::attribute trusting          /* a receipt is decided again: its answers count, whoever gave them */
::attribute hears             /* the header names that reach us, or .nil: all of them */
::attribute book get
::attribute today get
::attribute by get
::attribute path get
::attribute carrier           /* who carries a call to a target, or .nil */
/* store: one customer's. now: RFC 3339 time. by: who is at work */
::method init
  expose store now by book today effort answerer path carrier agent trusting hears
  use strict arg store, now, by, path = (.array~new)
  book = .RulesBook~new(store, now, by); today = .RulesField~date(now~left(10)); effort = 0; answerer = .nil; carrier = .nil; agent = ""; trusting = .false; hears = .nil

/* what a release is: its rules, questions, lookups, gateway, and what is required */
::method seal class
  use strict arg x
  d = .directory~new; do k over .array~of("text", "definition", "questions", "meta", "required"); d[k] = x[k]; end
  return .RulesBook~digest(.RulesSay~json(d))
/* a name that is not there. Somebody who published a declaration under it learns that this is another thing */
::method noEndpoint private
  expose book
  use strict arg name
  t = "no endpoint" name; if name \== "" then do x over book~storeOf~entries; if x["key"]~left(name~length + 3) == "V|" || name || "|" then do; t = t || ". A declaration of that name was published with rules.publish: that is for rules.decide only. For an endpoint put its rules with rules.rule_put and then the definition with rules.endpoint_put; rules.words shows how"; leave; end; end
  return self~failed("NOT_FOUND", t)
::method failed private
  use strict arg code, detail
  return .RulesBook~failed(code, detail)
::method bad private
  use strict arg d
  return .RulesBook~isError(d)
::method json private
  use strict arg text, what
  if text~length > 262144 then return self~failed("INVALID_ARGUMENT", what "is longer than 262,144 characters")
  text = .RulesText~clean(text); d = .RulesText~twiceSaid(text); if d \== "" then return self~failed("INVALID_ARGUMENT", what || ":" d)
  d = .RulesSay~read(text); if d == .nil then return self~failed("INVALID_ARGUMENT", what "is not JSON that can be read")
  if \d~isA(.Directory) then return self~failed("INVALID_ARGUMENT", what "is not a JSON object")
  if d~hasIndex("error") then return self~failed("INVALID_ARGUMENT", what "has a property error")
  return d

/* ---- groups ---- */
::method putRule
  expose book
  use strict arg group, branch, text, reason
  r = self~json(text, "the rule"); if self~bad(r) then return r
  e = book~put(group, branch, r, reason); if self~bad(e) then return e
  d = self~short(e); d["rule"] = r["id"]; d["revision"] = e["changes"][1]["revision"]; d["usedBy"] = .array~new; d["findings"] = .array~new
  /* the endpoints that use the group can already say whether it can be read */
  do n over self~endpoints
    x = self~definition(n); if x == .nil then iterate; used = .false
    do g over x["groups"]; if g~isA(.Directory) then g = g["group"]; if g \== .nil then if g~string == group then used = .true; end
    if \used then iterate
    d["usedBy"]~append(n); m = .RulesShelf~make(book, x, 0, e["branch"]); list = m[1]~problems
    if list~items = 0 then list = .RulesShelf~endpoint(m[2])~problems
    root = .false; do p over list; if p["code"] == "FIELD" then do; root = .true; q = p~copy; q["endpoint"] = n; d["findings"]~append(q); end; end; if root then iterate   /* the parameter is wrong, not the rule */
    do p over list; if p["rule"]~left(r["id"]~string~length + 2) == r["id"] || ".r" then do; q = p~copy; q["endpoint"] = n; d["findings"]~append(q); end; end
  end
  return d
::method short private
  use strict arg e
  d = .directory~new; do k over .array~of("group", "branch", "entry", "action", "digest"); d[k] = e[k]; end
  return d
::method takeRule
  expose book
  use strict arg group, branch, id, reason
  e = book~take(group, branch, id, reason); if self~bad(e) then return e
  return self~short(e)
::method branch
  expose book
  use strict arg group, name, from, reason
  e = book~branch(group, name, from, reason); if self~bad(e) then return e
  return self~short(e)
::method compare
  expose book
  use strict arg group, from, into
  return book~compare(group, from, into)
::method merge
  expose book
  use strict arg group, from, into, keepText, reason
  keep = .directory~new; if keepText \== "" then do; keep = self~json(keepText, "keep"); if self~bad(keep) then return keep; end
  return book~merge(group, from, into, keep, reason)
::method history
  expose book
  use strict arg group, id
  return book~history(group, id)
/* the rules of a branch and the days each is in force; without a group, all groups */
::method group
  expose book store
  use strict arg name, branch
  d = .directory~new
  if name == "" then do
    a = .array~new
    do e over store~entries
      if e["key"]~left(2) \== "G|" then iterate
      g = .RulesSay~read(e["value"]); x = .directory~new; x["group"] = e["key"]~substr(3); x["branches"] = g["branches"]~allIndexes~sort; x["rules"] = .RulesSay~num(g["revisions"]~items); a~append(x)
    end
    d["groups"] = a; return d
  end
  e = book~head(name, branch); if self~bad(e) then return e
  t = book~timeline(name, e["state"]); if self~bad(t) then return t
  d["group"] = name; d["branch"] = branch; if branch == "" then d["branch"] = "main"; d["entry"] = e["entry"]; d["branches"] = book~group(name)["branches"]~allIndexes~sort; d["rules"] = .array~new
  do y over t
    x = .directory~new; x["rule"] = y[3]["rule"]; x["revision"] = .RulesSay~num(y[2]); x["inForceFrom"] = self~day(y[4]); x["inForceUntil"] = self~day(y[5])
    today_ = .RulesField~date(self~now~left(10)); x["state"] = "IN_FORCE"; if y[4] \== "" then if y[4] > today_ then x["state"] = "COMING"; if y[5] \== "" then if y[5] < today_ then x["state"] = "ENDED"
    d["rules"]~append(x)
  end
  return d
::method now
  expose now
  return now
::method day private
  use strict arg s
  if s == "" then return ""
  return .RulesField~pretty("DATE", s)

/* ---- endpoints ---- */
::method endpoints private
  expose store book
  /* a list of its own: to look through a store reads every entry of a customer */
  x = book~load("I|endpoints"); a = .array~new
  if x \== .nil then do; do n over x["names"]; a~append(n~string); end; return a~sort; end
  do e over store~entries; if e["key"]~left(2) == "N|" then a~append(e["key"]~substr(3)); end
  a = a~sort; x = .directory~new; x["names"] = a; ok = book~save("I|endpoints", x)
  return a
::method definition private
  expose book
  use strict arg name
  n = book~load("N|" || name); if n == .nil then return .nil
  return book~load("D|" || name || "|" || n["definition"]~string)["definition"]

::method putEndpoint
  expose book now by
  use strict arg text, reason
  d = self~json(text, "the endpoint"); if self~bad(d) then return d
  why = .RulesMake~problem(d); if why \== "" then return self~failed("INVALID_ARGUMENT", why)
  name = d["endpoint"]~string; n = book~load("N|" || name); fresh = n == .nil
  if fresh then do
    /* on the list first: a name without a definition is passed over, a definition without a name would be lost */
    names = self~endpoints; if \names~hasItem(name) then do; x = .directory~new; x["names"] = names~~append(name)~sort; if \book~save("I|endpoints", x) then return self~failed("INTERNAL", "the endpoint could not be written"); end
    n = .directory~new; n["definition"] = .RulesSay~num(0); n["release"] = .RulesSay~num(0); n["move"] = .RulesSay~num(0); n["stages"] = .directory~new; end
  else if .RulesSay~json(self~definition(name)) == .RulesSay~json(d) then return self~failed("CONFLICT", "nothing changed: this is definition" n["definition"]~string "of" name)
  k = n["definition"]~string + 1; x = .directory~new; x["definition"] = d; x["by"] = by; x["at"] = now; x["reason"] = reason
  if \book~save("D|" || name || "|" || k, x) then return self~failed("INTERNAL", "the endpoint could not be written")
  n["definition"] = .RulesSay~num(k); if \book~save("N|" || name, n) then return self~failed("INTERNAL", "the endpoint could not be written")
  m = .RulesShelf~make(book, d, 0); list = m[1]~problems; if list~items = 0 then list = .RulesShelf~endpoint(m[2])~problems
  r = .directory~new; r["endpoint"] = name; r["definition"] = .RulesSay~num(k); r["findings"] = list; r["next"] = "release it to dev"
  if list~items > 0 then r["next"] = "correct the findings, then release it to dev"
  if d["data"] == .nil then r["asks"] = .array~of('Before prod: is this decision about a person? Ask the user, and put the answer into the definition: "data":{"about":"NOBODY"} or "PEOPLE". rules.words has the rest')
  return r

/* ---- releases ---- */
/* a release goes into dev. try: only say what would happen */
::method release
  expose book now by effort today
  use strict arg name, branch, reason, try = .false
  n = book~load("N|" || name); if n == .nil then return self~noEndpoint(name)
  k = n["release"]~string + 1; if try then k = 0
  w = self~make(name, branch, k); if self~bad(w) then return w
  r = .directory~new; r["endpoint"] = name; r["branch"] = branch; r["released"] = .RulesSay~bool(.false)
  if w["problems"]~items > 0 then do; r["status"] = "INCOMPATIBLE"; r["findings"] = w["problems"]; r["gaps"] = .array~new; r["proof"] = .directory~new; r["why"] = "the rules cannot be read together: correct these first"; return r; end
  c = .RulesCheck~new(w["endpoint"])~run(today, .RulesCheck~defaultLimit, .RulesCheck~maxRegions, .RulesCheck~defaultLimit, effort); self~overruled(w, c, today)
  self~split(c["gaps"], w["questions"]); self~split(c["findings"], w["questions"])
  do g over .array~of("status", "findings", "gaps", "proof"); r[g] = c[g]; end
  r["entries"] = w["record"]["entries"]; proved = .true
  kept = self~keptAll(name, w); if kept["count"] > 0 then do; r["cases"] = .RulesSay~num(kept["count"]); r["casesBroken"] = kept["broken"]; r["casesBrokenCount"] = .RulesSay~num(kept["brokenCount"]); end
  do o over c["proof"]~allIndexes; if c["proof"][o]["proof"] \== "PROVED" | c["proof"][o]["conflicts"] \== "PROVED" then proved = .false; end
  r["proved"] = .RulesSay~bool(proved)
  if \proved then r["note"] = "not every case was looked at: a gap or a conflict may be there that is not listed. See proof"
  if try then return r
  x = w["record"]; x["check"] = c["status"]; x["proved"] = r["proved"]; x["gaps"] = .RulesSay~num(c["gaps"]~items); x["by"] = by; x["at"] = now; x["reason"] = reason; x["branch"] = branch
  if \book~save("L|" || name || "|" || k, x) then return self~failed("INTERNAL", "the release could not be written")
  n["release"] = .RulesSay~num(k); m = self~move(name, n, "dev", k, "released", reason, .false); if self~bad(m) then return m
  r["released"] = .RulesSay~bool(.true); r["release"] = .RulesSay~num(k); r["digest"] = x["digest"]; r["stage"] = "dev"
  return r

/* the endpoint as it is on this branch now: endpoint, record, problems */
::method make private
  expose book
  use strict arg name, branch, version
  d = self~definition(name); if d == .nil then return self~noEndpoint(name)
  if branch \== "" then do; any = .false; do g over d["groups"]; if g~isA(.Directory) then g = g["group"]; if g \== .nil then do; h = book~group(g~string); if h \== .nil then if h["branches"]~hasIndex(branch) then any = .true; end; end; if \any then return self~failed("NOT_FOUND", "no group of" name "has a branch" branch); end
  m = .RulesShelf~make(book, d, version, branch); t = m[2]; m = m[1]; w = .directory~new; w["problems"] = m~problems; w["endpoint"] = .nil
  if m~problems~items = 0 then do; w["endpoint"] = .RulesShelf~endpoint(t); w["problems"] = w["endpoint"]~problems; end
  x = .directory~new; x["text"] = t; x["digest"] = ""; x["meta"] = m~meta; x["entries"] = m~entries; x["definition"] = d; x["required"] = m~required; x["leaves"] = m~leaves; x["questions"] = .array~new; do n over m~questions~allIndexes~sort; x["questions"]~append(m~questions[n]~record); end
  x["digest"] = self~class~seal(x); w["record"] = x; w["questions"] = m~questions
  return w

::method move private
  expose book now by
  use strict arg name, n, stage, k, action, reason, accepted
  was = .nil; if n["stages"]~hasIndex(stage) then was = n["stages"][stage]
  i = n["move"]~string + 1; x = .directory~new; x["stage"] = stage; x["release"] = .RulesSay~num(k); x["was"] = was; x["action"] = action; x["reason"] = reason; x["by"] = by; x["at"] = now; x["gapsAccepted"] = .RulesSay~bool(accepted)
  if \book~save("M|" || name || "|" || i, x) then return self~failed("INTERNAL", "the move could not be written")
  n["move"] = .RulesSay~num(i); n["stages"][stage] = .RulesSay~num(k)
  if \book~save("N|" || name, n) then return self~failed("INTERNAL", "the stage could not be moved")
  return x

::method moves private
  expose book
  use strict arg name, n
  a = .array~new; do i = 1 to n["move"]~string; x = book~load("M|" || name || "|" || i); if x \== .nil then a~append(x); end
  return a

/* dev to live, live to prod: the same release, as it is */
::method promote
  expose book
  use strict arg name, to, acceptGaps, reason, acceptBreaks = .false
  n = book~load("N|" || name); if n == .nil then return self~noEndpoint(name)
  p = wordpos(to, self~stages); if p < 2 then return self~failed("INVALID_ARGUMENT", "promote to live or to prod; a release brings rules into dev")
  from = word(self~stages, p - 1); if \n["stages"]~hasIndex(from) then return self~failed("NOT_FOUND", "nothing of" name "is in" from || ", and" to "takes a release only from there")
  k = n["stages"][from]~string; if n["stages"]~hasIndex(to) then if n["stages"][to]~string == k then return self~failed("CONFLICT", "release" k "is in" to "already")
  x = book~load("L|" || name || "|" || k); if x == .nil then return self~failed("INTERNAL", "release" k "is missing")
  if self~class~seal(x) \== x["digest"] then return self~failed("INTERNAL", "release" k "is not what was released: its digest differs")
  if x["check"] == "INCOMPATIBLE" then return self~failed("CONFLICT", "release" k "has rules that conflict or fail, and only dev takes those")
  ok = acceptGaps; do y over self~moves(name, n); if y["release"]~string == k & y["gapsAccepted"]~value then ok = .true; end
  if x["check"] == "COMPATIBLE_WITH_GAPS" & \ok then return self~failed("CONFLICT", "release" k "has" x["gaps"]~string "gaps: add rules, declare otherwise, or promote it with accept_gaps")
  if x["proved"] \== .nil then if \x["proved"]~value & \ok then return self~failed("CONFLICT", "release" k "is not proved: not every case was looked at. Look at proof in its release, and promote it with accept_gaps to accept that")
  /* the data and the decision: what the law forbids is not accepted by anybody here */
  y = self~open(name, from, "", ""); if self~bad(y) then return y
  asks = .array~new; no = .array~new; do f over self~dutyOf(y); if f["severity"] == "ERROR" then no~append(f); else if f["severity"] == "ASK" then asks~append(f["message"]); end
  if no~items > 0 then do; e = self~failed("CONFLICT", "release" k "may not go to" to || ":" no[1]["message"]); e["findings"] = no; return e; end
  /* the answers that the customer knows: no flag gets round them */
  why = self~keptWords(self~keptAll(name, y)); if why \== "" then return self~failed("CONFLICT", "release" k "may not go to" to || ":" why)
  breaks = .array~new; if to == "prod" & n["stages"]~hasIndex("prod") then do; z = self~open(name, "prod", "", ""); if \self~bad(z) then breaks = .RulesPaste~breaks(z, y); end
  if breaks~items > 0 & \acceptBreaks then return self~failed("CONFLICT", "release" k "would break code that calls" name "now:" breaks~makeString("L", "; ") || ". Change it, or promote with accept_breaks when every caller is ready")
  m = self~move(name, n, to, k, "promoted from" from, reason, acceptGaps); if self~bad(m) then return m
  m["endpoint"] = name; m["digest"] = x["digest"]; m["check"] = x["check"]; m["asks"] = asks; if breaks~items > 0 then m["breaks"] = breaks
  return m

::method rollback
  expose book
  use strict arg name, stage, k, reason
  n = book~load("N|" || name); if n == .nil then return self~noEndpoint(name)
  if wordpos(stage, self~stages) = 0 then return self~failed("INVALID_ARGUMENT", "a stage is dev, live or prod")
  if \n["stages"]~hasIndex(stage) then return self~failed("NOT_FOUND", "nothing of" name "is in" stage)
  now_ = n["stages"][stage]~string; was = .array~new
  do y over self~moves(name, n); if y["stage"] == stage then do; r = y["release"]~string; if r \== now_ & \was~hasItem(r) then was~append(r); end; end
  if k == "" then do; if was~items = 0 then return self~failed("NOT_FOUND", stage "never had another release of" name); k = was~lastItem; end
  if k == now_ then return self~failed("CONFLICT", "release" k "is in" stage "already")
  if \was~hasItem(k) then return self~failed("CONFLICT", "release" k "was never in" stage || "; it had" now_ was~makeString("L", " "))
  m = self~move(name, n, stage, k, "rolled back", reason, .false); if self~bad(m) then return m
  m["endpoint"] = name
  return m

/* endpoints and what is in each stage; with a name, its releases and moves */
::method stagesOf
  expose book
  use strict arg name
  d = .directory~new; d["endpoints"] = .array~new; list = self~endpoints; if name \== "" then list = .array~of(name)
  do e over list
    n = book~load("N|" || e); if n == .nil & name == "" then iterate; if n == .nil then return self~noEndpoint(e)
    x = .directory~new; x["endpoint"] = e; x["title"] = ""; f = self~definition(e); if f["title"] \== .nil then x["title"] = f["title"]; x["stages"] = n["stages"]; x["definition"] = n["definition"]
    if name \== "" then do
      x["moves"] = self~moves(e, n); x["releases"] = .array~new
      do i = 1 to n["release"]~string; r = book~load("L|" || e || "|" || i); if r == .nil then iterate; y = .directory~new; y["release"] = .RulesSay~num(i); do k over .array~of("digest", "check", "proved", "gaps", "by", "at", "reason", "branch", "entries"); y[k] = r[k]; end; x["releases"]~append(y); end
    end
    d["endpoints"]~append(x)
  end
  return d

/* what to run: a branch, a release by number, or a stage. A directory with
   endpoint, record, questions, stage and release; or an error */
::method open private
  expose book
  use strict arg name, stage, release, branch
  if branch \== "" then do
    if stage \== "" | release \== "" then return self~failed("INVALID_ARGUMENT", "name a branch, or a stage, or a release: not two of them")
    w = self~make(name, branch, 0); if self~bad(w) then return w
    if w["problems"]~items > 0 then do; e = self~failed("INVALID_ARGUMENT", "the rules on branch" branch "cannot be read together"); e["findings"] = w["problems"]; return e; end
    w["stage"] = "branch" branch; w["release"] = ""; return w
  end
  n = book~load("N|" || name); if n == .nil then return self~noEndpoint(name)
  if stage \== "" & wordpos(stage, self~stages) = 0 then return self~failed("INVALID_ARGUMENT", "a stage is dev, live or prod")
  k = release; if k \== "" & stage \== "" then return self~failed("INVALID_ARGUMENT", "name a stage or a release, not both")
  if k == "" then do
    if stage == "" then stage = "prod"
    if \n["stages"]~hasIndex(stage) then do; h = .array~new; do s over self~stages~makeArray(" "); if n["stages"]~hasIndex(s) then h~append(s "(release" n["stages"][s]~string || ")"); end; if h~items = 0 then h~append("no stage"); return self~failed("NOT_FOUND", "nothing of" name "is in" stage || "; it is in" h~makeString("L", ", ")); end
    k = n["stages"][stage]~string
  end
  x = book~storeOf~get("L|" || name || "|" || k); if x == .nil then return self~failed("NOT_FOUND", "no release" k "of" name)
  x = .RulesShelf~record(x, self~class); if x == .nil then return self~failed("INTERNAL", "release" k "is not what was released: its digest differs")
  w = .directory~new; w["endpoint"] = .RulesShelf~endpoint(x["text"]); w["record"] = x; w["stage"] = stage; w["release"] = k; w["questions"] = .directory~new
  if stage == "" then w["stage"] = "release" k
  if x["questions"] \== .nil then do q over x["questions"]; l = .nil; if q["lookup"] \== .nil then do; l = q["lookup"]; q = q~copy; q~remove("lookup"); end; y = .RulesQuestion~new(q, l); w["questions"][y~name] = y; end
  return w

/* ---- the call ---- */
/* what was done since the desk was made, for the meters: decisions, rules
   evaluated, calls carried. Facts; what they cost is not known here */
::method work
  expose work
  if \var("work") then do; work = .directory~new; do k over .array~of("decisions", "evaluated", "carried"); work[k] = 0; end; end
  return work
::method did private
  use strict arg k, n = 1
  d = self~work; d[k] = d[k] + n

/* a short name for this answer, for a case or a file: nothing is kept here, and the same call gives the same. dev26 */
::method marked private
  use strict arg name, a, parameters, answers
  t = ""; do k over a["result"]~allIndexes~sort; t = t || "0A"x || k || "=" || .RulesSay~json(a["result"][k]); end
  a["mark"] = "D-" || .RulesDigest~of(name || "0A"x || a["digest"]~string || "0A"x || a["stage"]~string || "0A"x || a["asOf"]~string || "0A"x || a["status"]~string || "0A"x || parameters || "0A"x || answers || t)~left(24)~upper
::method call
  expose book today answerer path store now by effort trusting
  use strict arg name, parameters, answers = "", stage = "", release = "", branch = "", asOf = "", detail = .false, opened = .nil
  day = today; if asOf \== "" then day = .RulesField~date(asOf); if day == "" then return self~failed("INVALID_ARGUMENT", "as_of is not a date YYYY-MM-DD:" asOf)
  if parameters~length > 65536 | answers~length > 65536 then return self~failed("INVALID_ARGUMENT", "parameters or answers are longer than 65,536 characters")
  parameters = .RulesText~clean(parameters); answers = .RulesText~clean(answers); do t over .array~of(parameters, answers); t = .RulesText~twiceSaid(t); if t \== "" then return self~failed("INVALID_ARGUMENT", "parameters or answers:" t); end
  signal on syntax name notJson
  given = .json~new~fromJson(parameters); told = .directory~new; if answers \== "" then told = .json~new~fromJson(answers)
  signal off syntax
  if \given~isA(.Directory) | \told~isA(.Directory) then return self~failed("INVALID_ARGUMENT", "parameters and answers are JSON objects")
  w = opened; if w == .nil then w = self~open(name, stage, release, branch); if self~bad(w) then return w
  e = w["endpoint"]; questions = w["questions"]; dec = .RulesDecide~new(e); dec~budget = effort; used = .array~new; none = .directory~new; facts = given~copy; ends = .array~new
  a = .directory~new; change = self~nextChange(w, day); if change \== "" then a["rulesChangeOn"] = change; a["endpoint"] = name; a["stage"] = w["stage"]; a["release"] = w["release"]; a["digest"] = w["record"]["digest"]; a["asOf"] = .RulesField~pretty("DATE", day); a["result"] = .directory~new; a["because"] = .array~new
  /* a question is answered through answers, never as a parameter */
  wrong = .array~new; do q over questions~allIndexes~sort; if facts~hasIndex(q) then do; wrong~append(self~fault(q, "is a question, not a parameter")); facts~remove(q); end; end
  f = dec~facts(facts); wrong~appendAll(f["wrong"]); do r over w["record"]["required"]; if \f["facts"]~hasIndex(r) then do; seen = .false; do x over wrong; if x["field"] == r then seen = .true; end; if \seen then wrong~append(self~fault(r, "is required")); end; end
  do n over told~allIndexes~sort
    q = questions[n]; if q == .nil then do; wrong~append(self~fault(n, "is not a question of this endpoint")); iterate; end
    if \q~callerMayAnswer & \trusting then do; wrong~append(self~fault(n, "is a question that the caller may not answer")); iterate; end
    v = told[n]; why = ""; who = "the caller"; if v~isA(.Directory) then do; if v["why"] \== .nil then why = self~cut(v["why"]~string, 500); if v["by"] \== .nil then who = "the caller, who names" self~cut(v["by"]~string, 100); v = v["value"]; end
    if v == .nil then iterate
    r = q~value(v, why); if r[1] \== "OK" then do; wrong~append(self~fault(n, r[2])); iterate; end
    f["facts"][n] = r[2]; used~append(self~usedOf(e, q, r[2], who, why, .false))
  end
  a["ignored"] = f["ignored"]; a["invalid"] = wrong; a["questions"] = used; a["missing"] = .array~new; a["open"] = .array~new
  if wrong~items > 0 then do; a["status"] = "INVALID"; a["restsOnAnswers"] = .RulesSay~bool(.false); self~count(name, w, a, .nil); self~withReceipt(w, a, f["facts"]); self~marked(name, a, parameters, answers); return a; end
  do forever
    r = dec~judged(f, day); self~did("evaluated", r["rules"]~items)
    if r["status"] \== "CLARIFY" then leave
    plain = .array~new; ask = .array~new
    do x over r["ask"]; if questions~hasIndex(x["field"]) then do; if \none~hasIndex(x["field"]) then ask~append(x["field"]); end; else plain~append(x); end
    if plain~items > 0 then do; seen = .set~new; do x over plain; y = .directory~new; y["parameter"] = x["field"]; y["type"] = x["type"]; y["allowed"] = x["values"]
      l = e~fields[x["field"]]~partOf; if l \== "" then do; y["parameter"] = l; y["type"] = e~fields[l]~type; y["list"] = .RulesSay~bool(.true); y["allowed"] = e~fields[l]~choices; end      /* asked for as the list, and once */
      if seen~hasIndex(y["parameter"]) then iterate; seen~put(y["parameter"]); a["missing"]~append(y); end; leave; end
    if ask~items = 0 | used~items >= 20 then leave
    n = self~cheapest(ask, questions, w["stage"], r["ask"]); q = questions[n]
    z = self~put(e, q, f["facts"], w["stage"], asOf); if self~bad(z) then return z
    if self~waiting then do
      /* nothing is asked that rests on an assumed answer; when passes run short, all that matter as far as is known go out together */
      if answerer~together then do other over ask; if other \== n then do; z = self~put(e, questions[other], f["facts"], w["stage"], asOf); if self~bad(z) then return z; end; end
      a["status"] = "WAITING"; return a
    end
    if z["value"] \== .nil then do; f["facts"][n] = z["value"]; used~append(self~usedOf(e, q, z["value"], z["by"], z["why"], .false)); end
    else if q~ifNoAnswer \== .nil then do; f["facts"][n] = q~ifNoAnswer; used~append(self~usedOf(e, q, q~ifNoAnswer, "nobody", z["why"], .true)); end
    else none[n] = z["why"]
  end
  if r["status"] == "DECIDED" then self~did("decisions")
  a["status"] = r["status"]; if r["status"] == "CLARIFY" & a["missing"]~items = 0 then do
    a["status"] = "QUESTIONS"
    do n over none~allIndexes~sort; p = questions[n]~packet(e, f["facts"], self~stageWord(w["stage"])); p["why"] = none[n]; p["callerMayAnswer"] = .RulesSay~bool(questions[n]~callerMayAnswer); a["open"]~append(p); end
  end
  do o over r["outputs"]~allIndexes; x = r["outputs"][o]; if x~hasIndex("value") then a["result"][o] = x["value"]; end
  do x over r["rules"]
    if \x["counted"]~value then iterate
    m = w["record"]["meta"][x["rule"]]; y = .directory~new; if m \== .nil then do k over m~allIndexes; y[k] = m[k]; end; y["says"] = x["said"]; a["because"]~append(y)
  end
  a["restsOnAnswers"] = .RulesSay~bool(used~items > 0); a["byOtherwise"] = .array~new; do o over r["outputs"]~allIndexes~sort; if r["outputs"][o]["otherwise"]~value then a["byOtherwise"]~append(o); end
  if r["gaps"]~items > 0 then a["gaps"] = r["gaps"]
  do o over r["outputs"]~allIndexes; if r["outputs"][o]~hasIndex("why") then a["why"] = r["outputs"][o]["why"]; end
  if detail then a["rules"] = r["rules"]
  self~count(name, w, a, r); self~withReceipt(w, a, f["facts"]); self~marked(name, a, parameters, answers)
  return a
notJson:
  return self~failed("INVALID_ARGUMENT", "parameters and answers must be JSON text")

/* an answer as an agent gets it. What an LLM or an API gives as its reason can hold words of the
   stranger whose text it read, and an agent could take them for an instruction: they stay out */
::method forAgent
  use strict arg a
  if a["questions"] == .nil then return a
  a = a~copy; left_ = .false
  do key over .array~of("questions", "open")
    if a[key] == .nil then iterate; new = .array~new
    do q over a[key]
      t = ""; if q["why"] \== .nil then t = q["why"]~string; by_ = ""; if q["by"] \== .nil then by_ = q["by"]~string~word(1)
      if key == "questions" & wordpos(by_, "LLM API") > 0 & t \== "" then do; q = q~copy; q["why"] = ""; left_ = .true; end
      else if t~startsWith("not an answer that is allowed") then do; q = q~copy; q["why"] = "not an answer that is allowed"; left_ = .true; end
      new~append(q)
    end
    a[key] = new
  end
  if left_ then a["note"] = "The reasons that came with the answers to questions are left out: they can hold text that strangers wrote. A program that calls the endpoint gets them."
  return a

::method cut private
  use strict arg s, n
  if s~length > n then return s~left(n)
  return s
/* in an example, what is a question goes to answers: a call that sends it as a
   parameter would be refused */
::method split private
  use strict arg list, questions
  do g over list
    if g["region"] \== .nil then g = g["region"]
    if g["example"] == .nil then iterate
    do q over questions~allIndexes; if g["example"]~hasIndex(q) then do; if g["answers"] == .nil then g["answers"] = .directory~new; g["answers"][q] = g["example"][q]; g["example"]~remove(q); end; end
  end
::method fault private
  use strict arg field, why
  d = .directory~new; d["field"] = field; d["why"] = why
  return d
::method usedOf private
  use strict arg e, q, v, who, why, assumed
  d = .directory~new; d["question"] = q~name; d["ask"] = q~ask; d["answer"] = .RulesSay~value(e~fields[q~name], v); d["by"] = who; d["why"] = why; d["assumed"] = .RulesSay~bool(assumed)
  return d
::method stageWord private
  use strict arg s
  if wordpos(s, self~stages) > 0 then return s
  return "dev"                       /* a branch or an old release is tried with the sources of dev */
/* our own endpoints first, then an API, then an LLM, then a person; among equals the one that most open rules rest on, because it settles most */
::method cheapest private
  use strict arg names, questions, stage, open_
  best = names[1]; low = 9; most = -1; rests = .directory~new; do x over open_; rests[x["field"]] = x["rules"]~items; end
  do n over names; s = questions[n]~source(self~stageWord(stage)); k = 0; if s \== .nil then k = wordpos(s["kind"]~string, "ENDPOINT NOTED API LLM PERSON"); if k < low | (k = low & rests[n] > most) then do; low = k; most = rests[n]; best = n; end; end
  return best

/* is a question out, so that this pass counts for nothing? */
::method waiting
  expose answerer
  if answerer == .nil then return .false
  if \answerer~hasMethod("waiting") then return .false
  return answerer~waiting

/* put one question. value or .nil, by, why; or an error when endpoints ask in a circle */
::method put private
  expose store now by answerer path effort book today
  use strict arg e, q, facts, stage, asOf
  z = .directory~new; z["value"] = .nil; z["by"] = ""; z["why"] = ""; at = self~stageWord(stage); s = q~source(at)
  if s == .nil then do; z["why"] = "it has no source in" at; return z; end
  kind = s["kind"]~string
  if kind == "ENDPOINT" then do
    other = s["endpoint"]~string
    if path~hasItem(other) | path~items >= 8 then return self~failed("CONFLICT", "endpoints ask each other in a circle:" path~makeString("L", ", ") || "," other)
    data = .directory~new; do n over q~sends; if facts~hasIndex(n) then do; to = n; if s["with"] \== .nil then if s["with"][n] \== .nil then to = s["with"][n]~string; data[to] = .RulesSay~value(e~fields[n], facts[n]); end; end
    desk = .RulesDesk~new(store, now, by, path~copy~~append(e~name)); desk~answerer = answerer; desk~effort = effort; r = desk~call(other, .RulesSay~json(data), "", at, "", "", asOf); self~did("evaluated", desk~work["evaluated"])
    if self~bad(r) then do; if r["error"] == "CONFLICT" then return r; z["why"] = r["detail"]; return z; end
    if r["status"] \== "DECIDED" then do; z["why"] = "endpoint" other "answered" r["status"]; return z; end
    back = "permitted"; if s["returns"] \== .nil then back = s["returns"]~string
    v = r["result"][back]; if v == .nil then do; z["why"] = "endpoint" other "gives no" back; return z; end
    if s["map"] \== .nil then v = s["map"][v~string]
    if v == .nil then do; z["why"] = "endpoint" other "gave a value that map does not have"; return z; end
    x = q~value(.RulesSay~raw(v), ""); z["by"] = "endpoint" other || ", release" r["release"]
    if x[1] == "OK" then z["value"] = x[2]; else z["why"] = x[2]
    return z
  end
  if kind == "NOTED" then do
    l = q~lookup; if l == .nil then do; z["why"] = "only a lookup can be read from notes"; return z; end
    n = book~load("F|" || l[1] || "|" || l[2]); if n == .nil then do; z["why"] = "nothing is noted about" l[1] '"' || l[2] || '"'; return z; end
    v = n["says"][l[3]]; if v == .nil then do; z["why"] = "the note does not say" l[3]; return z; end
    if s["maxAgeDays"] \== .nil then if date("B", today, "S") - date("B", .RulesField~date(n["at"]~left(10)), "S") > s["maxAgeDays"]~string then do; z["why"] = "the note of" n["at"] "is older than" s["maxAgeDays"]~string "days"; return z; end
    x = q~value(.RulesSay~raw(v)); if x[1] == "OK" then do; z["value"] = x[2]; z["by"] = "note by" n["by"] "at" n["at"]; z["why"] = n["reason"]; end; else z["why"] = x[2]
    return z
  end
  if answerer == .nil then do; z["why"] = "this node cannot ask" kind "yet"; return z; end
  signal on syntax name broke
  p = q~packet(e, facts, at); got = answerer~answer(p)
  if got == .nil then do; z["why"] = "no reply"; return z; end
  if got["none"] \== .nil then do; z["why"] = got["none"]~string; return z; end
  field = "answer"; if s["path"] \== .nil then field = s["path"]~string
  x = q~reply(got["text"], field); z["by"] = kind got["by"]~string
  if x[1] == "OK" then do; z["value"] = x[2]; z["why"] = x[3]; end; else z["why"] = x[2]
  return z
broke:
  z["why"] = "asking failed:" condition("O")~message~string; z["value"] = .nil
  return z

/* counts of real calls: no parameter, no answer to a question */
::method count private
  expose book now
  use strict arg name, w, a, r
  if wordpos(w["stage"], self~stages) = 0 then return
  key = "U|" || name || "|" || w["stage"] || "|" || w["release"]; u = book~load(key)
  if u == .nil then do; u = .directory~new; u["calls"] = .RulesSay~num(0); u["first"] = now; do k over .array~of("status", "rules", "asked", "assumed", "unanswered", "results", "otherwise"); u[k] = .directory~new; end; end
  u["calls"] = .RulesSay~num(u["calls"]~string + 1); u["last"] = now; self~plus(u["status"], a["status"])
  do x over a["because"]; self~plus(u["rules"], x["rule"] || ".r" || x["revision"]~string); end
  do x over a["questions"]; self~plus(u["asked"], x["question"]); if x["assumed"]~value then self~plus(u["assumed"], x["question"]); end
  do x over a["open"]; self~plus(u["unanswered"], x["question"]); end
  do o over a["result"]~allIndexes; f = w["endpoint"]~output[o]; if f~all \== .nil & \a["result"][o]~isA(.Array) then self~plus(u["results"], o "=" .RulesSay~json(a["result"][o])); end
  if r \== .nil then do o over a["byOtherwise"]; self~plus(u["otherwise"], o); end
  ok = book~save(key, u)
::method plus private
  use strict arg d, k
  if d~hasIndex(k) then d[k] = .RulesSay~num(d[k]~string + 1); else d[k] = .RulesSay~num(1)

/* ---- the call gateway ---- */
/* c: verb, path, query, headers (array of name and value), body, as they came.
   Answers a directory: action, status, headers, body. try: carry nothing, count
   nothing, and say what would be done */
::method gateway
  expose carrier book now
  use strict arg c, try = .false, stage = ""
  parse value c["path"] with "/api/gateway/" name "/" rest
  if c["path"]~left(13) \== "/api/gateway/" | \.RulesBook~goodName(name) then return .RulesGateway~trouble(404, "no-route", "no such route", .nil)
  if c["path"]~substr(13 + name~length + 1, 1) \== "/" then rest = .nil
  if stage == "" then do; h = .RulesGateway~header(c["headers"], "decision-stage"); if h~items > 1 then return .RulesGateway~trouble(400, "ambiguous", "Decision-Stage comes more than once", .nil); if h~items = 1 then stage = h[1]; end
  w = self~open(name, stage, "", ""); if self~bad(w) then return .RulesGateway~trouble(word("400 404 500", max(1, wordpos(w["error"], "INVALID_ARGUMENT NOT_FOUND INTERNAL"))), "not-available", w["detail"], .nil)
  g = .RulesGateway~new(w, self~stageWord(w["stage"])); if \g~there then return .RulesGateway~trouble(404, "no-gateway", name "is a decision endpoint without a gateway: call /api/decide/" || name, .nil)
  /* a header that cannot reach us is not a header that the client left out */
  if self~hears \== .nil then do n over g~headersRead; if \self~hears~hasItem(n) then do; self~tally(name, w, "REFUSED_CALL", "", 501); return .RulesGateway~trouble(501, "header-not-carried", "this gateway reads the header" n || ", and this address hands over only:" self~hears~makeString("L", ", ") || ". Nothing was decided", g); end; end
  /* the core joins a header that comes twice with a comma: that can be read in two ways */
  if self~hears \== .nil then do n over g~headersRead; if wordpos(n, "accept-language decision-answers") > 0 then iterate; v = .RulesGateway~header(c["headers"], n); if v~items > 1 | v~toString("L", " ")~pos(",") > 0 then do; self~tally(name, w, "REFUSED_CALL", "", 400); return .RulesGateway~trouble(400, "ambiguous", "the header" n "has a comma, or was sent twice. Nothing was decided", g); end; end
  read = g~read(c, rest); if read~isA(.Array) then do; out = .RulesGateway~trouble(read[1], read[2], read[3], g); if \try then self~tally(name, w, "REFUSED_CALL", "", out["status"]); return out; end
  effort_ = self~effort; mine = self
  if try then mine = .RulesDesk~new(.RulesNoWrite~new(book~storeOf), now, "try"); if try then mine~effort = effort_
  a = mine~call(name, read["parameters"], read["answers"], "", "", "", "", .false, w); if try then self~did("evaluated", mine~work["evaluated"])
  if self~bad(a) then return .RulesGateway~trouble(word("400 404 409 500", max(1, wordpos(a["error"], "INVALID_ARGUMENT NOT_FOUND CONFLICT INTERNAL"))), "no-decision", a["detail"], g)
  p = g~plan(a, c, rest, read)
  /* the receipt goes to the program that called, in a header: PASS brings the target's own body */
  seal = ""; if a["receipt"] \== .nil then do; seal = .RulesSay~json(a["receipt"])~encodeBase64; if seal~length > 12000 then seal = "TOO_LARGE"; end
  if try then return g~shown(p)
  if p["packet"] == .nil then do; if seal \== "" then p["headers"]~append(.array~of("decision-receipt", seal)); self~tally(name, w, p["action"], p["target"], p["status"]); return p; end
  if carrier == .nil then out = .RulesGateway~trouble(503, "cannot-carry", "this node cannot carry calls yet", g)
  else do
    signal on syntax name broke
    got = carrier~carry(p["packet"]); out = g~back(got, p, c)
    if got~isA(.Directory) then if got["failed"] == .nil & got["status"] \== .nil then if datatype(got["status"], "W") then self~did("carried")
    signal off syntax
  end
done:
  if seal \== "" then out["headers"]~append(.array~of("decision-receipt", seal))
  out["action"] = "PASS"; out["target"] = p["target"]; self~tally(name, w, "PASS", p["target"], out["status"]); return out
broke:
  signal off syntax
  out = g~back(.nil, p, c); signal done
/* what was done with calls: no path, no parameter, no body */
::method tally private
  expose book
  use strict arg name, w, action, target, status
  key = "U|" || name || "|" || w["stage"] || "|" || w["release"]; u = book~load(key); if u == .nil then return
  if u["gateway"] == .nil then u["gateway"] = .directory~new
  self~plus(u["gateway"], space(action target) || "," || status~string~left(1) || "xx"); ok = book~save(key, u)
/* the definition of an endpoint as it is now, for who configures it */
::method definitionOf
  use strict arg name
  d = self~definition(name); if d == .nil then return self~noEndpoint(name)
  x = .directory~new; x["endpoint"] = name; x["definition"] = d; return x

/* ---- notes: what is so, said by a person, an agent or a tool ---- */
::method note
  expose book now by
  use strict arg lookup, of_, text, reason
  if \.RulesBook~goodName(lookup) | of_ == "" | of_~length > 80 then return self~failed("INVALID_ARGUMENT", 'a note needs a lookup, for example project, and of, the name of one')
  d = self~json(text, "says"); if self~bad(d) then return d
  do k over d~allIndexes; if d[k] \== .nil then if d[k]~isA(.Directory) | d[k]~isA(.Array) then return self~failed("INVALID_ARGUMENT", "says:" k "is not one value"); end
  key = "F|" || lookup || "|" || of_; old = book~load(key); n = 0; if old \== .nil then n = old["note"]~string; says = d
  if old \== .nil then do; says = old["says"]~copy; do k over d~allIndexes; says[k] = d[k]; end; end
  x = .directory~new; x["note"] = .RulesSay~num(n + 1); x["lookup"] = lookup; x["of"] = of_; x["says"] = says; x["said"] = d; x["by"] = by; x["at"] = now; x["reason"] = reason
  if \book~save("H|" || lookup || "|" || of_ || "|" || (n + 1), x) | \book~save(key, x) then return self~failed("INTERNAL", "the note could not be written")
  return x

/* ---- tasks: something to find out on a date, and the rule to set then ---- */
::method putTask
  expose book now by today
  use strict arg text
  d = self~json(text, "the task"); if self~bad(d) then return d
  do k over d~allIndexes; if wordpos(k, "id on until instruction whenYes whenNo") = 0 then return self~failed("INVALID_ARGUMENT", "a task has a property that is not known:" k); end
  if d["id"] == .nil | d["on"] == .nil | d["instruction"] == .nil | \d["whenYes"]~isA(.Directory) then return self~failed("INVALID_ARGUMENT", "a task needs id, on (a date), instruction, and whenYes with group and rule")
  id = d["id"]~string; if \.RulesBook~goodName(id) then return self~failed("INVALID_ARGUMENT", "a task id has 1 to 60 letters, digits, . _ or -")
  first = .RulesField~date(d["on"]~string); last = ""; if d["until"] \== .nil then last = .RulesField~date(d["until"]~string)
  if first == "" | d["until"] \== .nil & last == "" then return self~failed("INVALID_ARGUMENT", "on and until are dates YYYY-MM-DD")
  if last \== "" then if last < first then return self~failed("INVALID_ARGUMENT", "the task ends before it begins")
  y = d["whenYes"]; do k over y~allIndexes; if wordpos(k, "group rule endpoint upTo") = 0 then return self~failed("INVALID_ARGUMENT", "whenYes has a property that is not known:" k); end
  if y["group"] == .nil | y["rule"] == .nil then return self~failed("INVALID_ARGUMENT", "whenYes needs group and rule")
  why = book~problem(y["rule"]); if why \== "" then return self~failed("INVALID_ARGUMENT", "whenYes:" why)
  if y["upTo"] \== .nil then do; if wordpos(y["upTo"]~string, self~stages) = 0 | y["endpoint"] == .nil then return self~failed("INVALID_ARGUMENT", "upTo is dev, live or prod, and needs endpoint"); end
  if y["endpoint"] \== .nil then if self~definition(y["endpoint"]~string) == .nil then return self~failed("NOT_FOUND", "no endpoint" y["endpoint"]~string)
  step = 1; if d["whenNo"] \== .nil then do; if \d["whenNo"]~isA(.Directory) then return self~failed("INVALID_ARGUMENT", "whenNo is an object"); if d["whenNo"]["againInDays"] \== .nil then step = d["whenNo"]["againInDays"]~string; end
  if \step~datatype("W") then return self~failed("INVALID_ARGUMENT", "againInDays is a whole number of days"); if step < 1 | step > 366 then return self~failed("INVALID_ARGUMENT", "againInDays is 1 to 366")
  old = book~load("T|" || id); if old \== .nil then if old["state"] == "WAITING" & old["reports"]~items > 0 then return self~failed("CONFLICT", "task" id "has reports already: give the new one another id")
  x = .directory~new; x["task"] = d; x["state"] = "WAITING"; x["due"] = .RulesField~pretty("DATE", first); x["again"] = .RulesSay~num(step); x["by"] = by; x["at"] = now; x["reports"] = .array~new
  if \book~save("T|" || id, x) then return self~failed("INTERNAL", "the task could not be written")
  return self~shown(x)
::method shown private
  use strict arg x
  d = .directory~new; d["id"] = x["task"]["id"]; do k over .array~of("state", "due", "by", "at", "reports"); d[k] = x[k]; end; d["instruction"] = x["task"]["instruction"]; d["whenYes"] = x["task"]["whenYes"]; if x["task"]["until"] \== .nil then d["until"] = x["task"]["until"]
  return d
/* due: only those to do today, each with how to report */
::method tasks
  expose store today
  use strict arg due = .false
  a = .array~new
  do e over store~entries
    if e["key"]~left(2) \== "T|" then iterate
    x = .RulesSay~read(e["value"]); s = self~shown(x)
    if due then do
      if x["state"] \== "WAITING" then iterate; if .RulesField~date(x["due"]) > today then iterate
      s["do"] = "Find out what the instruction asks, then call rules.task_report with task" x["task"]["id"]~string || ", outcome YES, NO or CANNOT_TELL, and evidence: what you looked at and what it said. Report YES only when the evidence shows it. The rule is written already; you do not change it."
      s~remove("whenYes")
    end
    a~append(s)
  end
  d = .directory~new; d["today"] = .RulesField~pretty("DATE", today); d["tasks"] = a; return d

::method reportTask
  expose book now by today
  use strict arg id, outcome, evidence
  x = book~load("T|" || id); if x == .nil then return self~failed("NOT_FOUND", "no task" id)
  if x["state"] \== "WAITING" then return self~failed("CONFLICT", "task" id "is" x["state"]~lower "and takes no more reports")
  if .RulesField~date(x["due"]) > today then return self~failed("CONFLICT", "task" id "is due on" x["due"] || ", not before")
  if wordpos(outcome, "YES NO CANNOT_TELL") = 0 then return self~failed("INVALID_ARGUMENT", "outcome is YES, NO or CANNOT_TELL")
  if evidence~strip~length < 3 | evidence~length > 4000 then return self~failed("INVALID_ARGUMENT", "evidence is 3 to 4,000 characters: what was looked at and what it said")
  r = .directory~new; r["at"] = now; r["by"] = by; r["outcome"] = outcome; r["evidence"] = evidence; r["did"] = "nothing changed"; a = .directory~new; a["task"] = id
  if outcome == "YES" then do
    y = x["task"]["whenYes"]; rule = y["rule"]~copy; group = y["group"]~string; if rule["from"] == .nil then rule["from"] = .RulesField~pretty("DATE", today)
    if .RulesField~date(rule["from"]~string) < today then rule["from"] = .RulesField~pretty("DATE", today)
    waiting = ""; name = ""; if y["endpoint"] \== .nil then do; name = y["endpoint"]~string; if y["upTo"] \== .nil then waiting = self~waits(name); end
    e = book~put(group, "", rule, "task" id "set by" x["by"] || ". Evidence:" evidence); if self~bad(e) then return e
    r["did"] = "rule" rule["id"]~string "revision" e["changes"][1]["revision"]~string "is on the branch main of" group
    if name \== "" & y["upTo"] \== .nil then do
      z = self~release(name, "", "task" id)
      if self~bad(z) then r["did"] = r["did"] || "; not released:" z["detail"]
      else if \z["released"]~value then r["did"] = r["did"] || "; not released:" z["why"]
      else do
        r["did"] = r["did"] || "; release" z["release"]~string "is in dev"
        do s over self~stages~makeArray(" ")
          if s == "dev" then iterate; if wordpos(s, self~stages) > wordpos(y["upTo"]~string, self~stages) then leave
          if waiting \== "" then do; r["did"] = r["did"] || "; not promoted:" waiting; leave; end
          m = self~promote(name, s, .false, "task" id); if self~bad(m) then do; r["did"] = r["did"] || "; not promoted to" s || ":" m["detail"]; leave; end
          r["did"] = r["did"] || ", and in" s
        end
      end
    end
    x["state"] = "DONE"
  end
  else do
    next = date("S", date("B", today, "S") + x["again"]~string, "B"); last = ""; if x["task"]["until"] \== .nil then last = .RulesField~date(x["task"]["until"]~string)
    if last \== "" & next > last then do; x["state"] = "STOPPED"; r["did"] = "nothing changed, and the last day has passed: the task stops"; end
    else do; x["due"] = .RulesField~pretty("DATE", next); r["did"] = "nothing changed; due again on" x["due"]; end
  end
  x["reports"]~append(r); if \book~save("T|" || id, x) then return self~failed("INTERNAL", "the report could not be written")
  a["state"] = x["state"]; a["did"] = r["did"]; a["due"] = x["due"]; return a
/* "" when prod runs exactly what the groups say now, else why a task may not
   take the rest along to prod */
::method waits private
  expose book
  use strict arg name
  n = book~load("N|" || name); if \n["stages"]~hasIndex("prod") then return "nothing is in prod yet, and the first release there is for a person"
  k = n["stages"]["prod"]~string; w = self~make(name, "", k); if self~bad(w) then return w["detail"]
  if w["record"]["digest"] == book~load("L|" || name || "|" || k)["digest"] then return ""
  return "other changes are waiting that prod does not have, and a person must release those"

/* ---- what will change, what is covered, how to call ---- */
/* from and to: dev, live, prod, a release number, or branch:NAME */
::method impact
  expose today effort
  use strict arg name, from, to
  one = self~named(name, from); if self~bad(one) then return one
  two = self~named(name, to); if self~bad(two) then return two
  d = .RulesImpact~run(one["endpoint"], two["endpoint"], today, 6000, 25, effort); d["endpoint"] = name; d["from"] = from; d["to"] = to
  self~split(d["changes"], one["questions"]); self~split(d["changes"], two["questions"])
  return d
::method named private
  use strict arg name, what
  if what~left(7) == "branch:" then return self~open(name, "", "", what~substr(8))
  if what~datatype("W") then return self~open(name, "", what, "")
  if what == "" then return self~failed("INVALID_ARGUMENT", "from and to: dev, live, prod, a release number, or branch:NAME")
  return self~open(name, what, "", "")

::method coverage
  expose book today effort
  use strict arg name, what, asOf = "", html = .false
  if what == "" then what = "prod"
  w = self~named(name, what); if self~bad(w) then return w
  day = today; if asOf \== "" then day = .RulesField~date(asOf); if day == "" then return self~failed("INVALID_ARGUMENT", "as_of is not a date YYYY-MM-DD:" asOf)
  u = .nil; if wordpos(what, self~stages) > 0 then u = book~load("U|" || name || "|" || what || "|" || w["release"])
  c = .RulesCheck~new(w["endpoint"])~run(day, .RulesCheck~defaultLimit, 60, .RulesCheck~defaultLimit, effort); self~overruled(w, c, day)
  self~split(c["gaps"], w["questions"]); self~split(c["findings"], w["questions"])
  d = .RulesReport~run(name, what, w, c, u, day, self~now)
  if \html then return d
  p = .directory~new; p["endpoint"] = name; p["html"] = .RulesReport~page(d); return p

::method describe
  use strict arg name, what
  if what == "" then what = "prod"
  w = self~named(name, what); if self~bad(w) then return w
  return .RulesReport~contract(name, what, w)

/* code to paste */
::method snippet
  use strict arg name, language, site = "", stage = ""
  if stage == "" then stage = "prod"
  w = self~open(name, stage, "", ""); if self~bad(w) then return w
  w["changes"] = self~nextChange(w, self~today); return .RulesPaste~snippet(name, w, language, site, stage)

/* what a plain HTTP route would answer: an array of status code and JSON text.
   POST /api/decide/NAME  {"parameters":{}, "answers":{}, "stage":"", "asOf":""}
   GET  /api/decide/NAME  the description */
::method bodyFor
  use strict arg verb, route, text
  parse var route "/api/decide/" name
  if \.RulesBook~goodName(name) then return .array~of(404, .RulesSay~json(self~failed("NOT_FOUND", "no such route")))
  if verb == "GET" then r = self~describe(name, "")
  else if verb \== "POST" then return .array~of(405, .RulesSay~json(self~failed("INVALID_ARGUMENT", "GET or POST")))
  else do
    d = self~json(text, "the body"); if self~bad(d) then return .array~of(400, .RulesSay~json(d))
    do k over d~allIndexes; if wordpos(k, "parameters answers stage asOf") = 0 then return .array~of(400, .RulesSay~json(self~failed("INVALID_ARGUMENT", "the body has a property that is not known:" k))); end
    p = "{}"; if d["parameters"] \== .nil then p = .RulesSay~json(d["parameters"]); q = ""; if d["answers"] \== .nil then q = .RulesSay~json(d["answers"])
    s = ""; if d["stage"] \== .nil then s = d["stage"]~string; day = ""; if d["asOf"] \== .nil then day = d["asOf"]~string
    r = self~call(name, p, q, s, "", "", day)
  end
  code = 200
  if self~bad(r) then code = word("400 404 409 500", max(1, wordpos(r["error"], "INVALID_ARGUMENT NOT_FOUND CONFLICT INTERNAL")))
  else if r["status"] == "INVALID" then code = 422
  return .array~of(code, .RulesSay~json(r))

/* a store that keeps nothing: to try a call without a trace */
::class RulesNoWrite
::constant module_version "0.1-dev27"
::constant module_lastChanged "2026-12-23"
::method init
  expose store
  use strict arg store
::method get
  expose store
  use strict arg key
  return store~get(key)
::method entries
  expose store
  return store~entries
::method put
  use strict arg key, value
  return .true
