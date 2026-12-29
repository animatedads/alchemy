/* RulesRights.cls -- the part of RulesDesk that serves the people a decision is
 *  about: what the data statements say, the receipt and the notice, deciding again,
 *  reviews by a person, and what a web page may ask.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::options digits 34
::requires "RulesReceipt.cls"
::requires "RulesDuty.cls"

::class RulesRights public mixinclass Object
::constant module_version "0.1-dev27"
::constant module_lastChanged "2026-12-23"

/* fields that a rule, a scope, a derived name, a question or a target uses */
::method usedBy
  use strict arg w
  s = .set~new; e = w["endpoint"]
  do u over e~rules; do f over u~reads; s~put(f); end; do f over u~scope~allIndexes; s~put(f); end; end
  do q over w["questions"]~allItems; do f over q~sends; s~put(f); end; end
  g = w["record"]["definition"]["gateway"]; if g \== .nil then if g["targets"] \== .nil then do t over g["targets"]~allItems; x = .RulesSay~json(t); do f over e~fields~allIndexes; if x~pos("{" || f || "}") > 0 then s~put(f); end; end
  r = w["record"]["definition"]["regions"]; if r \== .nil then s~put(r["parameter"]~string)
  do l over e~parts~allIndexes; do p over e~parts[l]; if s~hasIndex(p[1]) then s~put(l); end; end
  do l over e~sums~allIndexes; do p over e~sums[l]; if s~hasIndex(p[1]) then s~put(l); end; end      /* who reads an item reads the list */
  return s

/* the findings and the questions about data and decision */
::method dutyOf
  use strict arg w
  def = w["record"]["definition"]; x = .directory~new; x["data"] = def["data"]; x["names"] = .array~new; if def["parameters"] \== .nil then do p over def["parameters"]; x["names"]~append(p["name"]~string); end
  x["used"] = self~usedBy(w); x["goes"] = .array~new; x["early"] = .array~new; x["person"] = .false; x["special"] = .false; x["acts"] = .false
  do n over w["questions"]~allIndexes~sort; q = w["questions"][n]; do s over self~stages~makeArray(" "); y = q~source(s); if y == .nil then iterate; if wordpos(y["kind"]~string, "LLM API") > 0 then do; x["goes"]~append(.array~of("for the question" n, "an" y["kind"]~string, q~sends)); leave; end; end; end
  g = def["gateway"]; if g \== .nil then do a over g["do"]~allItems; if a["action"]~string \== "ANSWER" then x["acts"] = .true; end
  out = .RulesDuty~look(x)
  if def["public"] \== .nil & .RulesDuty~solely(def["data"]) then out~append(.RulesEndpoint~finding("WARNING", "DECIDED_IN_A_PAGE", "", "a web page may ask this endpoint. Take the decision itself on your server, where the receipt and the notice can be kept and sent"))
  return out

/* what is said of the data of an endpoint, what is wrong with it, and who gets what */
::method dataOf
  use strict arg name, stage
  if stage == "" then stage = "prod"
  w = self~open(name, stage, "", ""); if self~bad(w) then return w
  r = .directory~new; r["endpoint"] = name; r["stage"] = stage; r["release"] = w["release"]; r["data"] = w["record"]["definition"]["data"]; r["findings"] = self~dutyOf(w); return r

/* the first day after this one on which another rule is in force, or "" */
::method nextChange
  use strict arg w, day
  best = ""; m = w["record"]["meta"]
  do id over m~allIndexes
    f = ""; if m[id]["from"] \== .nil then if m[id]["from"]~string \== "" then f = .RulesField~date(m[id]["from"]~string)
    if f \== "" then if f > day then if best == "" | f < best then best = f
    u = ""; if m[id]["until"] \== .nil then if m[id]["until"]~string \== "" then u = .RulesField~date(m[id]["until"]~string)
    if u \== "" then if u >= day then do; n = date("S", date("B", u, "S") + 1, "B"); if best == "" | n < best then best = n; end
  end
  if best == "" then return ""
  return .RulesField~pretty("DATE", best)

/* ---- the receipt and the notice ---- */
::method withReceipt private
  use strict arg w, a, facts
  d = w["record"]["definition"]["data"]
  if \.RulesDuty~people(d) | self~path~items > 0 | self~trusting then return
  if wordpos(w["stage"], self~stages) = 0 then return
  if self~book~storeOf~class~id == "RulesNoWrite" then return   /* a try */
  if a["status"] \== "DECIDED" then do; a["receipt"] = .RulesReceipt~seal(self~book, "receipt", self~noDecision(w, a)); return; end
  r = self~factsFor(w, a, facts); r["receipt"] = "endpoint"; r["nonce"] = .RulesReceipt~chance(16)
  a["notice"] = self~noticeOf(d, w, a, facts, ""); r["notice"] = a["notice"]
  a["receipt"] = .RulesReceipt~seal(self~book, "receipt", r)
/* nothing was decided: when, by which rules, and why, in names that the endpoint itself uses. Nothing
   that the caller sent stands in it, and no reply of a model: a name that is not known is not repeated */
::method noDecision
  use strict arg w, a
  r = .directory~new; r["receipt"] = "no-decision"; do k over .array~of("endpoint", "stage", "release", "digest", "asOf", "status"); r[k] = a[k]; end
  r["at"] = self~now; r["nonce"] = .RulesReceipt~chance(16); e = w["endpoint"]; q = w["questions"]; t = .array~new
  names = .array~new; do x over a["missing"]; names~append(x["parameter"]); end; if names~items > 0 then do; r["missing"] = names; t~append("not given:" names~makeString("L", ", ")); end
  names = .array~new; do x over a["invalid"]; n = x["field"]~string; if e~fields~hasIndex(n) then do; if e~fields[n]~partOf \== "" then n = e~fields[n]~partOf; end; else if \q~hasIndex(n) then n = "a name that is not known"; if \names~hasItem(n) then names~append(n); end
  if names~items > 0 then do; r["invalid"] = names; t~append("not allowed:" names~makeString("L", ", ")); end
  names = .array~new; do x over a["open"]; names~append(x["question"]); end; if names~items > 0 then do; r["unanswered"] = names; t~append("no usable answer to:" names~makeString("L", ", ")); end
  if wordpos(a["status"], "GAP CONFLICT RULE_ERROR") > 0 then do
    names = .array~new; do o over e~outputs; if \a["result"]~hasIndex(o) then names~append(o); end; r["results"] = names
    said = word("no~rule~covers the~rules~do~not~agree~on a~rule~failed~for", wordpos(a["status"], "GAP CONFLICT RULE_ERROR"))~translate(" ", "~"); t~append(said names~makeString("L", ", "))
  end
  r["says"] = "Nothing was decided. The reason:" t~makeString("L", "; ") || "."; return r
/* what is needed to decide again */
::method factsFor
  use strict arg w, a, facts
  r = .directory~new; do k over .array~of("endpoint", "stage", "release", "digest", "asOf", "result"); r[k] = a[k]; end
  r["at"] = self~now; r["parameters"] = .directory~new; r["answers"] = .directory~new; e = w["endpoint"]
  do n over facts~allIndexes; if e~fields~hasIndex(n) then if e~fields[n]~partOf \== "" then iterate; if \w["questions"]~hasIndex(n) & e~fields~hasIndex(n) then r["parameters"][n] = .RulesSay~value(e~fields[n], facts[n]); end
  do x over a["questions"]; y = .directory~new; y["value"] = x["answer"]; y["by"] = x["by"]; y["assumed"] = x["assumed"]; r["answers"][x["question"]] = y; end
  r["rules"] = .array~new; do x over a["because"]; r["rules"]~append(x["rule"] || ".r" || x["revision"]~string); end
  return r
::method noticeOf
  use strict arg d, w, a, facts, title
  e = w["endpoint"]; if title == "" then title = e~title; if title == "" then title = a["endpoint"]
  names = .directory~new; def = w["record"]["definition"]; if def["parameters"] \== .nil then do p over def["parameters"]; names[p["name"]~string] = p["name"]~string; if p["title"] \== .nil then names[p["name"]~string] = p["title"]~string; end
  res = .array~new; do o over a["result"]~allIndexes~sort; res~append(o || ":" self~words(a["result"][o])); end
  hide = .array~new; if d["withhold"] \== .nil then do x over d["withhold"]; hide~append(x~string); end
  why = .array~new; hidden = .false
  do x over a["because"]
    if hide~hasItem(x["rule"]) then do; hidden = .true; iterate; end
    t = x["rule"]; if x["sentence"] \== .nil then t = x["sentence"]~string; if x["title"] \== .nil then t = x["title"]~string; if x["source"] \== .nil then t = t "(" || x["source"]~string || ")"; if \why~hasItem(t) then why~append(t)
  end
  if a["byOtherwise"]~items > 0 then why~append("No rule spoke to your case, and the answer for such cases was given")
  used = .array~new; reads = self~usedBy(w)
  do n over facts~allIndexes~sort; if w["questions"]~hasIndex(n) | \e~fields~hasIndex(n) | \reads~hasIndex(n) then iterate; if e~fields[n]~partOf \== "" then iterate; t = n; if names~hasIndex(n) then t = names[n]; used~append(t || ":" self~words(.RulesSay~value(e~fields[n], facts[n]))); end
  guess = .array~new
  do x over a["questions"]; q = w["questions"][x["question"]]; t = q~ask self~words(x["answer"]); if x["assumed"]~value then guess~append(t); else used~append(t "(answered by" x["by"]~word(1) self~firstPart(x["by"]) || ")"); end
  minds = .array~new; do x over a["questions"]; if \x["assumed"]~value then self~mind(minds, x["ask"], x["by"], x["answer"]); end
  return .RulesDuty~notice(d, title, .RulesField~date(a["asOf"]), res, used, why, hidden, guess, minds)
::method mind
  use strict arg minds, ask, by, answer
  if by~word(1) \== "LLM" then return; t = "The model" self~firstPart(by) "answered the question" .RulesSay~quoted(ask) "with:" self~words(answer); if \minds~hasItem(t) then minds~append(t)
/* no names of staff in a notice: "the caller, who names Ann" is the caller */
::method firstPart private
  use strict arg t
  parse var t t ","; return t~subWord(2)
::method words
  use strict arg v
  if v == .nil then return "not known"
  if v~isA(.Directory) then do; t = .array~new; do c over v~allIndexes~sort; t~append(c self~words(v[c])); end; return "(" || t~makeString("L", ", ") || ")"; end
  if v~isA(.JSONBoolean) then do; if v~value then return "yes"; return "no"; end
  if v~isA(.Array) then do; t = .array~new; do x over v; t~append(self~words(x)); end; if t~items = 0 then return "none"; return t~makeString("L", ", "); end
  return v~string

/* decide again from a receipt */
::method checkReceipt
  use strict arg text
  r = .RulesReceipt~open(self~book, "receipt", text); if self~bad(r) then return r
  out = .directory~new; out["receipt"] = r["receipt"]; out["at"] = r["at"]; out["unchanged"] = .RulesSay~bool(.true); out["decisions"] = .array~new; same = .true
  if r["receipt"] == "no-decision" then do
    do k over .array~of("endpoint", "process", "stage", "release", "version", "asOf", "status", "says"); if r[k] \== .nil then out[k] = r[k]; end
    out["note"] = "Nothing was decided, so there is nothing to decide again. The receipt holds nothing that the caller sent."; return out
  end
  if r["receipt"] == "process" then do; out["process"] = r["process"]; list = r["decisions"]; end; else do; out["endpoint"] = r["endpoint"]; list = .array~of(r); end
  do x over list
    d = self~class~new(self~book~storeOf, self~now, self~by); d~trusting = .true; d~effort = self~effort
    told = .directory~new; do q over x["answers"]~allIndexes; told[q] = x["answers"][q]["value"]; end
    a = d~call(x["endpoint"], .RulesSay~json(x["parameters"]), .RulesSay~json(told), "", x["release"], "", x["asOf"], .false, .nil); y = .directory~new; y["endpoint"] = x["endpoint"]; y["release"] = x["release"]; y["asOf"] = x["asOf"]; y["was"] = x["result"]
    self~did("evaluated", d~work["evaluated"])
    if self~bad(a) then do; y["again"] = .nil; y["why"] = a["detail"]; ok = .false; end
    else do; y["again"] = a["result"]; y["because"] = a["because"]; ok = a["digest"] == x["digest"] & .RulesSay~json(a["result"]) == .RulesSay~json(x["result"]); end
    y["same"] = .RulesSay~bool(ok); if \ok then same = .false; out["decisions"]~append(y)
  end
  if r["notice"] \== .nil then out["notice"] = r["notice"]
  out["same"] = .RulesSay~bool(same); return out

/* ---- reviews ---- */
/* one month later: the same day, or the last day of a shorter month */
::method month class
  use strict arg s, n = 1
  y = s~left(4); m = s~substr(5, 2) + n; d = s~right(2); do while m > 12; m = m - 12; y = y + 1; end
  last = word("31 28 31 30 31 30 31 31 30 31 30 31", m); if m = 2 then if y // 4 = 0 & (y // 100 \= 0 | y // 400 = 0) then last = 29
  return y || m~right(2, 0) || min(d, last)~right(2, 0)
::method openReview
  use strict arg text, received = ""
  r = .RulesReceipt~open(self~book, "receipt", text); if self~bad(r) then return r
  got = self~today; if received \== "" then got = .RulesField~date(received); if got == "" then return self~failed("INVALID_ARGUMENT", "received is not a date YYYY-MM-DD:" received); if got > self~today then return self~failed("INVALID_ARGUMENT", "received is a day that has not come yet")
  tag = .RulesBook~digest(r["seal"]); had = self~book~load("W|" || tag); if had \== .nil then return self~failed("CONFLICT", "there is a review of this decision already:" had["review"]~string)
  h = self~book~load("VH|"); n = 1; if h \== .nil then n = h["last"]~string + 1
  v = .directory~new; v["review"] = .RulesSay~num(n); v["of"] = tag; v["what"] = r["endpoint"]; if r["process"] \== .nil then v["what"] = r["process"]; if r["receipt"] == "no-decision" then v["about"] = "NO_DECISION"; v["stage"] = r["stage"]; v["decided"] = r["at"]
  v["received"] = .RulesField~pretty("DATE", got); v["due"] = .RulesField~pretty("DATE", .RulesRights~month(got)); v["state"] = "OPEN"; v["openedBy"] = self~by
  h = .directory~new; h["last"] = .RulesSay~num(n); if \self~book~save("VH|", h) then return self~failed("INTERNAL", "the review could not be written")
  if \self~book~save("V|" || n, v) then return self~failed("INTERNAL", "the review could not be written"); ok = self~book~save("W|" || tag, v)
  if v["about"] \== .nil then do; v = v~copy; v["next"] = "Nothing had been decided:" r["says"]~string~substr(22) "A person looks at the case, with the view of the one it is about, and helps it on. Do not put personal data in the reason."; return v; end
  v = v~copy; v["next"] = "A person who may change the decision looks at it, with the view of the one it is about. Decide it again with rules.receipt_check. Do not put personal data in the reason."; return v
::method review private
  use strict arg n
  if \n~datatype("W") then return self~failed("NOT_FOUND", "a review has a number:" n)
  v = self~book~load("V|" || n); if v == .nil then return self~failed("NOT_FOUND", "no review" n)
  if v["state"] \== "OPEN" then return self~failed("CONFLICT", "review" n "is closed:" v["state"])
  return v
::method delayReview
  use strict arg n, months, reason
  v = self~review(n); if self~bad(v) then return v
  if v["wasDue"] \== .nil then return self~failed("CONFLICT", "it was put off once already")
  if wordpos(months, "1 2") = 0 then return self~failed("INVALID_ARGUMENT", "a review can be put off by 1 or 2 months: article 12(3)")
  if reason~strip == "" then return self~failed("INVALID_ARGUMENT", "say why: the person must be told the reason within the first month")
  if self~today > .RulesField~date(v["due"]) then return self~failed("CONFLICT", "it is late already, and can only be put off within the first month")
  v["wasDue"] = v["due"]; v["due"] = .RulesField~pretty("DATE", .RulesRights~month(.RulesField~date(v["received"]), 1 + months)); v["delayReason"] = reason
  if \self~book~save("V|" || n, v) then return self~failed("INTERNAL", "the review could not be written")
  v = v~copy; v["next"] = "Tell the person now that it takes longer, and why."; return v
::method closeReview
  use strict arg n, outcome, reason
  if self~agent \== "" then return self~failed("INVALID_ARGUMENT", "a review is closed by a person, not by an agent: UK GDPR 22C(2)(c)")
  v = self~review(n); if self~bad(v) then return v
  if wordpos(outcome, "UPHELD CHANGED") = 0 then return self~failed("INVALID_ARGUMENT", "a review ends with UPHELD or CHANGED")
  if reason~strip~length < 10 then return self~failed("INVALID_ARGUMENT", "say what you looked at and why you decided so")
  v["state"] = outcome; v["reason"] = reason; v["closedBy"] = self~by; v["closed"] = self~now
  if \self~book~save("V|" || n, v) then return self~failed("INTERNAL", "the review could not be written")
  return v
::method reviews
  use strict arg openOnly = .false
  h = self~book~load("VH|"); out = .directory~new; out["reviews"] = .array~new; t = .directory~new; late = 0
  if h \== .nil then do i = 1 to h["last"]~string
    v = self~book~load("V|" || i); if v == .nil then iterate
    s = v["what"]; if \t~hasIndex(s) then do; y = .directory~new; do k over .array~of("OPEN", "UPHELD", "CHANGED"); y[k] = 0; end; t[s] = y; end; if v["about"] == .nil | v["state"] == "OPEN" then t[s][v["state"]] = t[s][v["state"]] + 1      /* where nothing was decided, no decision was upheld or changed */
    if v["state"] == "OPEN" then do; v["late"] = .RulesSay~bool(self~today > .RulesField~date(v["due"])); if v["late"]~value then late = late + 1; end; else if openOnly then iterate
    out["reviews"]~append(v)
  end
  out["late"] = .RulesSay~num(late); out["totals"] = .array~new
  do s over t~allIndexes~sort; y = .directory~new; y["what"] = s; do k over .array~of("OPEN", "UPHELD", "CHANGED"); y[k~lower] = .RulesSay~num(t[s][k]); end; c = t[s]["UPHELD"] + t[s]["CHANGED"]; if c >= 5 & t[s]["CHANGED"] * 4 >= c then y["note"] = "people change a quarter or more of these decisions: look at the rules"; out["totals"]~append(y); end
  return out

/* ---- what a web page may ask ---- */
::method publicProblem class
  use strict arg d
  p = d["public"]; if \p~isA(.Directory) then return "public is an object with sites and results"
  do k over p~allIndexes; if wordpos(k, "sites results") = 0 then return "public has a property that is not known:" k; end
  do k over .array~of("sites", "results"); if \p[k]~isA(.Array) then return "public needs" k || ", a list"; if p[k]~items = 0 then return "public" k "is empty"; end
  do s over p["sites"]; u = s~string; parse var u how "://" host; h = host; parse var h h ":" port
    if how == "http" & (h == "localhost" | h == "127.0.0.1") then nop; else if how \== "https" then return "a site begins with https://:" u
    if host == "" | host~verify("abcdefghijklmnopqrstuvwxyz0123456789.-:") > 0 then return "a site is https:// and a host name in small letters, with no path and no *:" u
  end
  have = .array~new; if d["returns"] == .nil then have~append("permitted"); else do o over d["returns"]; if o~isA(.Directory) then if o["name"] \== .nil then have~append(o["name"]~string); end
  do r over p["results"]; if \have~hasItem(r~string) then return "public results names a result that is not there:" r~string; end
  return ""
/* a call from a page: an array of status, headers and body. The caller of this
   method has checked the key; the site is checked here */
::method publicFor
  use strict arg verb, route, origin, text
  parse var route "/api/public/" name; none = .array~of(404, .array~new, '{"error":"NOT_FOUND"}')
  if \.RulesBook~goodName(name) then return none
  w = self~open(name, "prod", "", ""); if self~bad(w) then return none
  p = w["record"]["definition"]["public"]; if p == .nil then return none
  ok = .false; do s over p["sites"]; if s~string == origin then ok = .true; end; if \ok then return .array~of(403, .array~new, '{"error":"SITE"}')
  h = .array~of(.array~of("access-control-allow-origin", origin), .array~of("vary", "origin"), .array~of("cache-control", "no-store"), .array~of("content-type", "application/json"))
  if verb == "OPTIONS" then do; h~append(.array~of("access-control-allow-methods", "POST")); h~append(.array~of("access-control-allow-headers", "content-type, decision-key")); h~append(.array~of("access-control-max-age", "600")); return .array~of(204, h, ""); end
  if verb \== "POST" then return .array~of(405, h, '{"error":"METHOD"}')
  d = self~json(text, "the body"); if \self~bad(d) then do k over d~allIndexes; if k \== "parameters" then d = self~failed("INVALID_ARGUMENT", "only parameters"); if self~bad(d) then leave; end
  if self~bad(d) then return .array~of(400, h, '{"error":"BODY"}')
  g = "{}"; if d["parameters"] \== .nil then g = .RulesSay~json(d["parameters"])
  a = self~call(name, g, "", "", "", "", "", .false, w); if self~bad(a) then return .array~of(400, h, '{"error":"CALL"}')
  o = .directory~new; o["status"] = a["status"]; o["result"] = .directory~new; if a["status"] == "DECIDED" then do r over p["results"]; if a["result"]~hasIndex(r~string) then o["result"][r~string] = a["result"][r~string]; end
  else do; o["needs"] = .array~new; do x over a["missing"]; o["needs"]~append(x["parameter"]); end; do x over a["invalid"]; o["needs"]~append(x["field"]); end; end
  return .array~of(200, h, .RulesSay~json(o))
