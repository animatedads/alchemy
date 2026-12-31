/* GroundsJournal.cls -- matters: a state of claims, evidence and decisions that is kept under a name, so that evidence of today shows which
 *  decision of last week falls. Kept in the store of one account, which the core gives; the door of grounds answers every state.
 *  Keys: "M|" and the name: one matter. "L": the list of names. "P": the policy of the company: how long a matter is kept.
 *  Tom Dyer, 30 December 2026, 23:24, on how long a matter may be kept: "Needs to be set by policy".
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-30. */
::requires "GroundsDoor.cls"
::class GroundsJournal public
::constant module_version "0.1-dev12"
::constant module_lastChanged "2026-12-30"
::constant operations "keep add matter matters forget policy policy_put"
::constant writes "keep add forget policy_put"
::constant maxDays 3650
::constant maxMatters 200
::constant maxHistory 50
::constant maxBytes 65536
::constant idLetters "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-"

::method answer class
  use strict arg status, d, counts = 0
  o = .directory~new; o["status"] = status; o["body"] = .RulesSay~json(d); o["headers"] = .array~new; o["said"] = d; o["counts"] = counts
  return o

::method refuse class
  use strict arg status, code, why
  d = .directory~new; d["error"] = code; d["detail"] = why
  return self~answer(status, d)

/* a refusal that is an answer: the request was understood and cannot be done */
::method no class
  use strict arg status, code, why
  d = .directory~new; d["status"] = code; d["why"] = why
  return self~answer(status, d)

::method ask class
  use strict arg store, now, op, body
  if body~length > self~maxBytes then return self~refuse(422, "INVALID_ARGUMENT", "the body has more than" self~maxBytes "bytes")
  if body~strip == "" then body = "{}"
  body = .RulesText~clean(body); why = .RulesText~twiceSaid(body)
  if why \== "" then return self~refuse(400, "INVALID_ARGUMENT", "the body:" why)
  signal on syntax name notJson
  g = .json~new~fromJson(body)
  signal off syntax
  ok = (g \== .nil); if ok then ok = g~isA(.Directory)
  if \ok then return self~refuse(400, "INVALID_ARGUMENT", "the body is not a JSON object")
  signal on syntax name stopped
  if op == "policy_put" then do; o = self~policyPut(store, now, g); x = self~sweep(store, now, self~policy(store)); return o; end
  pol = self~policy(store)
  if op == "policy" then return self~policyGet(pol)
  /* every use of the journal takes away the matters whose time is over */
  over = self~sweep(store, now, pol)
  if op == "matters" then return self~matters(store, pol)
  name = g["matter"]; ok = (name \== .nil); if ok then ok = name~isA(.String); if ok then ok = (name \== "" & name~length <= 64 & name~verify(self~idLetters) = 0)
  if \ok then return self~no(422, "INVALID", "matter is the name of the matter: 1 to 64 letters, digits, dots, hyphens or underscores")
  name = name~string
  select case op
    when "keep" then return self~keep(store, now, name, g, pol)
    when "add" then return self~add(store, now, name, g, pol, over)
    when "matter" then return self~matter(store, now, name, pol, over)
    when "forget" then return self~forget(store, name)
    otherwise return self~refuse(404, "NOT_FOUND", "there are keep, add, matter, matters, forget, policy and policy_put")
  end
notJson:
  return self~refuse(400, "INVALID_ARGUMENT", "the body is not JSON")
stopped:
  c = condition("O")
  o = self~refuse(500, "INTERNAL", "this could not be done; that is a fault here, not in the request")
  o["fault"] = .GroundsDoor~faultOf(c)
  return o

/* /api/grounds/... : matter and matters are answered here, everything else by the door */
::method door class
  use strict arg store, now, verb, path, query, body
  parse var path "/api/grounds/" what
  if wordpos(what, "matter matters policy") = 0 | what~words \= 1 then return .GroundsDoor~door(now, verb, path, query, body)
  if query \== "" then return self~refuse(400, "INVALID_ARGUMENT", "this address takes no query: everything goes in the body")
  if verb \== "POST" then return self~refuse(405, "INVALID_ARGUMENT", "use POST")
  return self~ask(store, now, what, body)

/* /api/groundwork/... : what changes a kept matter */
::method work class
  use strict arg store, now, verb, path, query, body
  if query \== "" then return self~refuse(400, "INVALID_ARGUMENT", "this address takes no query: everything goes in the body")
  parse var path "/api/groundwork/" what
  ok = (what~words = 1); if ok then ok = wordpos(what, self~writes) > 0
  if \ok then return self~refuse(404, "NOT_FOUND", .GroundsDoor~addresses)
  if verb \== "POST" then return self~refuse(405, "INVALID_ARGUMENT", "use POST")
  return self~ask(store, now, what, body)

/* ------------------------------------------------------------------ the store */

::method load class private
  use strict arg store, name
  t = store~get("M|"name)
  if t == .nil then return .nil
  if t == "" then return .nil
  return .json~new~fromJson(t)

::method names class private
  use strict arg store
  t = store~get("L"); d = .directory~new
  if t == .nil then return d
  do z over t~makeArray("0A"x)
    parse var z n "09"x rest
    if n \== "" then d[n] = rest
  end
  return d

::method listed class private
  use strict arg store, names
  out = .array~new; ks = names~allIndexes~sort
  do k over ks; out~append(k || "09"x || names[k]); end
  return store~put("L", out~makeString("L", "0A"x))

::method save class private
  use strict arg store, name, rec, said
  stands = 0; falls = 0
  do x over said["decisions"]; if x["status"] == "STANDS" then stands = stands + 1; else falls = falls + 1; end
  if \store~put("M|"name, .RulesSay~json(rec)) then return .false
  names = self~names(store); names[name] = rec["version"] || "09"x || rec["changed"] || "09"x || stands || "09"x || falls || "09"x || rec["first"]
  return self~listed(store, names)

/* claims, evidence and decisions of a request, and nothing else of it */
::method stateOf class private
  use strict arg g
  s = .directory~new
  do k over .array~of("claims", "evidence", "decisions")
    v = g[k]; if v == .nil then v = .array~new
    s[k] = v
  end
  return s

::method note class private
  use strict arg rec, line
  h = rec["history"]; h~append(line)
  do while h~items > self~maxHistory; h~remove(1); end
  n = .array~new; do x over h; n~append(x); end
  rec["history"] = n
  return 0

::method idsOf class private
  use strict arg list
  out = .array~new
  do x over list; if x~isA(.Directory) then out~append(x["id"]); else out~append(x); end
  return out

/* ------------------------------------------------------------------ keep */

::method keep class private
  use strict arg store, now, name, g, pol
  if pol == .nil then return self~no(422, "POLICY_NEEDED", "No matter is kept before the company has said how long: set the policy with grounds.policy_put, keepDays and countFrom. grounds.weigh answers the same question and keeps nothing")
  do k over g~allIndexes
    if wordpos(k, "matter replace claims evidence decisions") = 0 | k~words \= 1 then return self~no(422, "INVALID", "the field" k "is not known. There are: matter replace claims evidence decisions")
  end
  replace = .false; v = g["replace"]
  if v \== .nil then do
    if v~class~id \== "JSONBoolean" then return self~no(422, "INVALID", "replace is true or false")
    replace = (v == 1)
  end
  state = self~stateOf(g); text = .RulesSay~json(state)
  o = .GroundsDoor~ask(now, "weigh", text)
  if o["status"] \= 200 then return o
  was = self~load(store, name); names = self~names(store)
  if was \== .nil & \replace then do
    d = .directory~new; d["status"] = "CONFLICT"; d["why"] = "the matter" name "is there already. Change it with add, or send replace true"; d["version"] = .RulesNumber~new(was["version"])
    return self~answer(409, d)
  end
  if was == .nil & names~items >= self~maxMatters then return self~no(422, "LIMIT", "there are" self~maxMatters "matters, and that is the limit. Take one away with forget")
  rec = .directory~new; rec["matter"] = name; rec["changed"] = now; rec["state"] = state
  line = .directory~new; line["at"] = now; line["claims"] = state["claims"]~items; line["evidence"] = state["evidence"]~items; line["decisions"] = state["decisions"]~items
  if was == .nil then do; rec["version"] = 1; rec["history"] = .array~new; line["did"] = "KEPT"; rec["first"] = now; end
  else do; rec["version"] = was["version"] + 1; rec["history"] = was["history"]; line["did"] = "REPLACED"; rec["first"] = self~firstOf(was); end
  self~note(rec, line)
  if \self~save(store, name, rec, o["said"]) then return self~refuse(503, "UNAVAILABLE", "the matter could not be kept now; try again")
  d = o["said"]; d["question"] = "keep"; d["matter"] = name; d["version"] = .RulesNumber~new(rec["version"]); d["kept"] = self~keptText; d["keptUntil"] = self~until(pol, rec["first"], rec["changed"])
  return self~answer(200, d, o["counts"])

::method keptText class
  return "Kept: the state as it was sent, with the words of the claims and the sources. grounds.forget takes all of it away."

/* ------------------------------------------------------------------ add */

::method add class private
  use strict arg store, now, name, g, pol, over
  do k over g~allIndexes
    if wordpos(k, "matter expectedVersion then evidence withdraw claims decisions reword") = 0 | k~words \= 1 then return self~no(422, "INVALID", "the field" k "is not known. There are: matter expectedVersion then withdraw claims decisions reword")
  end
  /* evidence is another name for then here. From round 4 of the long trial: a larger model sent evidence first on each of 8 days */
  if g["evidence"] \== .nil then do
    if g["then"] \== .nil then return self~no(422, "INVALID", "send the new evidence in then, or in evidence, and not in both")
    g["then"] = g["evidence"]; x = g~remove("evidence")
  end
  rec = self~load(store, name)
  if rec == .nil then return self~gone(name, over)
  v = g["expectedVersion"]
  if v \== .nil then do
    if \v~datatype("W") then return self~no(422, "INVALID", "expectedVersion is a whole number")
    if v \= rec["version"] then do
      d = .directory~new; d["status"] = "CONFLICT"; d["why"] = "the matter" name "is at version" rec["version"] || ", and not at" v || ". Read it again with grounds.matter"; d["version"] = .RulesNumber~new(rec["version"])
      return self~answer(409, d)
    end
  end
  parts = .directory~new
  do k over .array~of("then", "withdraw", "claims", "decisions", "reword")
    x = g[k]; if x == .nil then x = .array~new
    if \x~isA(.Array) then return self~no(422, "INVALID", k "is not a list")
    parts[k] = x
  end
  if parts["then"]~items + parts["withdraw"]~items + parts["claims"]~items + parts["decisions"]~items + parts["reword"]~items = 0 then return self~no(422, "INVALID", "nothing to add: send then (new evidence), withdraw (ids of evidence), claims, decisions or reword")
  /* the words of a kept claim or decision, said again. From round 2 of the long trial: a claim worded too narrowly on day 1 */
  words = .directory~new
  do i = 1 to parts["reword"]~items
    x = parts["reword"][i]; ok = (x \== .nil); if ok then ok = x~isA(.Directory)
    if \ok then return self~no(422, "INVALID", "reword["i"] is not an object with id and says")
    do k over x~allIndexes; if wordpos(k, "id says") = 0 | k~words \= 1 then return self~no(422, "INVALID", "reword["i"] has the field" k || ". There are: id says"); end
    id = x["id"]; t = x["says"]; ok = (id \== .nil & t \== .nil); if ok then ok = (id~isA(.String) & t~isA(.String)); if ok then ok = (t~string~strip \== "")
    if \ok then return self~no(422, "INVALID", "reword["i"] needs id and says, both text")
    if words~hasIndex(id~string) then return self~no(422, "INVALID", "reword["i"]: the id" id~string "is there twice")
    words[id~string] = t
  end
  old = rec["state"]; before = .GroundsDoor~ask(now, "weigh", .RulesSay~json(old))
  if before["status"] \= 200 then return self~refuse(500, "INTERNAL", "the kept matter can no longer be read; that is a fault here")
  gone = .array~new
  do i = 1 to parts["withdraw"]~items
    x = parts["withdraw"][i]; ok = (x \== .nil); if ok then ok = x~isA(.String)
    if \ok then return self~no(422, "INVALID", "withdraw["i"] is not the id of a piece of evidence")
    gone~append(x~string)
  end
  new = .directory~new; ev = .array~new; found = .array~new
  do e over old["evidence"]
    if gone~hasItem(e["id"]~string) then found~append(e["id"]~string); else ev~append(e)
  end
  /* a piece that was replaced may be taken back: the newer piece stays and no longer names it */
  do i = 1 to ev~items
    e = ev[i]; r = e["replaces"]; if r == .nil then iterate; if \r~isA(.Array) then iterate
    hit = .false; do t over r; if t~isA(.String) then if gone~hasItem(t~string) then hit = .true; end
    if \hit then iterate
    n = .directory~new; do k over e~allIndexes; n[k] = e[k]; end
    keep = .array~new; do t over r; if \gone~hasItem(t~string) then keep~append(t); end
    if keep~items = 0 then n~remove("replaces"); else n["replaces"] = keep
    ev[i] = n
  end
  nrep = 0; do e over parts["then"]; if e~isA(.Directory) then do; r = e["replaces"]; if r \== .nil then if r~isA(.Array) then nrep = nrep + r~items; end; end
  do id over gone; if \found~hasItem(id) then return self~no(422, "INVALID", "there is no evidence" id "in this matter"); end
  do e over parts["then"]; ev~append(e); end
  new["evidence"] = ev
  do k over .array~of("claims", "decisions")
    l = .array~new; do x over old[k]; l~append(x); end; do x over parts[k]; l~append(x); end
    do i = 1 to l~items
      x = l[i]; if \x~isA(.Directory) then iterate; id = x["id"]; if id == .nil then iterate; if \id~isA(.String) then iterate
      if \words~hasIndex(id~string) then iterate
      n = .directory~new; do kk over x~allIndexes; n[kk] = x[kk]; end; n["says"] = words[id~string]; l[i] = n; words~remove(id~string)
    end
    new[k] = l
  end
  do id over words~allIndexes; return self~no(422, "INVALID", "reword: there is no claim or decision" id "in this matter"); end
  text = .RulesSay~json(new)
  if text~length > self~maxBytes then return self~no(422, "LIMIT", "the matter would have more than" self~maxBytes "bytes")
  after = .GroundsDoor~ask(now, "weigh", text)
  if after["status"] \= 200 then return after       /* refused whole: the kept state is as before */
  b = before["said"]; a = after["said"]
  was = .directory~new; do c over b["claims"]; was[c["id"]] = c["status"]; end
  moved = .array~new; movedIds = .array~new
  do c over a["claims"]
    if was~hasIndex(c["id"]) then if was[c["id"]] \== c["status"] then do
      x = .directory~new; x["id"] = c["id"]; x["from"] = was[c["id"]]; x["to"] = c["status"]; moved~append(x); movedIds~append(c["id"])
    end
  end
  wasD = .directory~new; do c over b["decisions"]; wasD[c["id"]] = c["status"]; end
  fell = .array~new; again = .array~new
  do c over a["decisions"]
    if \wasD~hasIndex(c["id"]) then iterate
    if wasD[c["id"]] == "STANDS" & c["status"] == "FALLS" then fell~append(c["id"])
    if wasD[c["id"]] == "FALLS" & c["status"] == "STANDS" then again~append(c["id"])
  end
  rec["state"] = new; rec["version"] = rec["version"] + 1; rec["changed"] = now
  line = .directory~new; line["at"] = now; line["did"] = "ADDED"; line["came"] = parts["then"]~items; line["went"] = gone~items; line["replaced"] = nrep; line["reworded"] = parts["reword"]~items
  line["newClaims"] = parts["claims"]~items; line["newDecisions"] = parts["decisions"]~items
  line["moved"] = movedIds; line["fell"] = fell; line["standAgain"] = again
  self~note(rec, line)
  if \self~save(store, name, rec, a) then return self~refuse(503, "UNAVAILABLE", "the matter could not be kept now; try again")
  d = .directory~new; d["status"] = "DONE"; d["question"] = "add"; d["matter"] = name; d["version"] = .RulesNumber~new(rec["version"])
  d["moved"] = moved; d["fell"] = fell; d["standAgain"] = again; ne = .GroundsDoor~still(parts["then"], b["claims"], a["claims"]); if ne~items > 0 then d["noEffect"] = ne
  d["keptUntil"] = self~until(pol, self~firstOf(rec), rec["changed"])
  n = .directory~new; n["claims"] = a["claims"]; n["decisions"] = a["decisions"]; d["now"] = n
  do k over .array~of("noLikelihood", "classesAsGiven", "model", "mark"); d[k] = a[k]; end
  return self~answer(200, d, after["counts"])

/* ------------------------------------------------------------------ read, list, forget */

::method matter class private
  use strict arg store, now, name, pol, over
  rec = self~load(store, name)
  if rec == .nil then return self~gone(name, over)
  o = .GroundsDoor~ask(now, "weigh", .RulesSay~json(rec["state"]))
  if o["status"] \= 200 then return self~refuse(500, "INTERNAL", "the kept matter can no longer be read; that is a fault here")
  a = o["said"]
  d = .directory~new; d["status"] = "DONE"; d["question"] = "matter"; d["matter"] = name; d["version"] = .RulesNumber~new(rec["version"]); d["changed"] = rec["changed"]; d["keptUntil"] = self~until(pol, self~firstOf(rec), rec["changed"])
  d["state"] = rec["state"]; h = .array~new
  do x over rec["history"]
    y = .directory~new
    do k over x~allIndexes; v = x[k]; if v~isA(.String) then if wordpos(k, "claims evidence decisions came went replaced reworded newClaims newDecisions") > 0 then v = .RulesNumber~new(v); y[k] = v; end
    h~append(y)
  end
  d["history"] = h
  n = .directory~new; n["claims"] = a["claims"]; n["decisions"] = a["decisions"]; d["now"] = n
  do k over .array~of("noLikelihood", "classesAsGiven", "model"); d[k] = a[k]; end
  return self~answer(200, d)

::method matters class private
  use strict arg store, pol
  names = self~names(store); out = .array~new; ks = names~allIndexes~sort
  do k over ks
    parse value names[k] with version "09"x changed "09"x stands "09"x falls "09"x first
    if first == "" then first = changed
    x = .directory~new; x["keptUntil"] = self~until(pol, first, changed); x["matter"] = k; x["version"] = .RulesNumber~new(version); x["changed"] = changed; x["stand"] = .RulesNumber~new(stands); x["fall"] = .RulesNumber~new(falls); out~append(x)
  end
  d = .directory~new; d["status"] = "DONE"; d["question"] = "matters"; d["matters"] = out; d["limit"] = .RulesNumber~new(self~maxMatters)
  return self~answer(200, d)

::method forget class private
  use strict arg store, name
  names = self~names(store); rec = self~load(store, name)
  if rec == .nil & \names~hasIndex(name) then return self~no(404, "NOT_FOUND", "there is no matter" name)
  x = store~remove("M|"name)
  if names~hasIndex(name) then do; y = names~remove(name); if \self~listed(store, names) then return self~refuse(503, "UNAVAILABLE", "the list could not be written now; send forget again"); end
  if store~get("M|"name) \== .nil then return self~refuse(503, "UNAVAILABLE", "the matter is still there; send forget again")
  d = .directory~new; d["status"] = "DONE"; d["question"] = "forget"; d["matter"] = name; d["forgotten"] = .RulesSay~bool(.true)
  return self~answer(200, d)

/* ------------------------------------------------------------------ how long a matter is kept: the policy of the company */

::method policy class private
  use strict arg store
  t = store~get("P")
  if t == .nil then return .nil
  if t == "" then return .nil
  return .json~new~fromJson(t)

::method firstOf class private
  use strict arg rec
  f = rec["first"]; if f == .nil then f = rec["changed"]
  return f

::method stamp class private
  use strict arg t, days
  d = .DateTime~new(t~substr(1, 4), t~substr(6, 2), t~substr(9, 2), t~substr(12, 2), t~substr(15, 2), t~substr(18, 2))
  return d~addDays(days)~isoDate~left(19) || "Z"

/* the time until which a matter is kept; "" when no policy says */
::method until class private
  use strict arg pol, first, changed
  if pol == .nil then return ""
  from = changed; if pol["countFrom"] == "FIRST_KEPT" then from = first
  return self~stamp(from, pol["keepDays"])

/* takes away every matter whose time is over, and gives their names */
::method sweep class private
  use strict arg store, now, pol
  out = .array~new
  if pol == .nil then return out
  names = self~names(store); ks = names~allIndexes~sort
  do k over ks
    parse value names[k] with version "09"x changed "09"x stands "09"x falls "09"x first
    if first == "" then first = changed
    if self~until(pol, first, changed) << now then do
      x = store~remove("M|"k); y = names~remove(k); out~append(k)
    end
  end
  if out~items > 0 then x = self~listed(store, names)
  return out

::method gone class private
  use strict arg name, over
  if over~hasItem(name) then return self~no(404, "NOT_FOUND", "the keep time of the matter" name "is over, by the policy of the company. It was taken away")
  return self~no(404, "NOT_FOUND", "there is no matter" name)

::method policyShown class private
  use strict arg pol
  d = .directory~new; d["status"] = "DONE"; d["question"] = "policy"
  if pol == .nil then do
    d["set"] = .RulesSay~bool(.false); d["inWords"] = "No policy is set. Until one is, no matter is kept. Set it with grounds.policy_put: keepDays (1 to" self~maxDays || ") and countFrom (FIRST_KEPT or LAST_CHANGE)."
    return d
  end
  d["set"] = .RulesSay~bool(.true); d["keepDays"] = .RulesNumber~new(pol["keepDays"]); d["countFrom"] = pol["countFrom"]; d["version"] = .RulesNumber~new(pol["version"]); d["at"] = pol["at"]
  h = .array~new
  do x over pol["history"]
    y = .directory~new; y["version"] = .RulesNumber~new(x["version"]); y["at"] = x["at"]; y["keepDays"] = .RulesNumber~new(x["keepDays"]); y["countFrom"] = x["countFrom"]; h~append(y)
  end
  d["history"] = h
  from = "the day it was first kept"; if pol["countFrom"] == "LAST_CHANGE" then from = "the day of its last change"
  d["inWords"] = "A matter is kept for" pol["keepDays"] "days from" from || ". After that it is not given, and it is taken away at the next use of the journal."
  return d

::method policyGet class private
  use strict arg pol
  return self~answer(200, self~policyShown(pol))

::method policyPut class private
  use strict arg store, now, g
  do k over g~allIndexes
    if wordpos(k, "keepDays countFrom") = 0 | k~words \= 1 then return self~no(422, "INVALID", "the field" k "is not known. There are: keepDays countFrom")
  end
  days = g["keepDays"]; ok = (days \== .nil); if ok then ok = days~isA(.String); if ok then ok = days~datatype("W"); if ok then ok = (days >= 1 & days <= self~maxDays)
  if \ok then return self~no(422, "INVALID", "keepDays is a whole number of days, 1 to" self~maxDays)
  from = g["countFrom"]; ok = (from \== .nil); if ok then ok = from~isA(.String); if ok then ok = (from~words = 1); if ok then ok = wordpos(from, "FIRST_KEPT LAST_CHANGE") > 0
  if \ok then return self~no(422, "INVALID", "countFrom is FIRST_KEPT (the days count from the day a matter was first kept) or LAST_CHANGE (from its last change)")
  was = self~policy(store)
  pol = .directory~new; pol["keepDays"] = days / 1; pol["countFrom"] = from~string; pol["at"] = now
  if was == .nil then do; pol["version"] = 1; h = .array~new; end
  else do; pol["version"] = was["version"] + 1; h = .array~new; do x over was["history"]; h~append(x); end; end
  line = .directory~new; line["version"] = pol["version"]; line["at"] = now; line["keepDays"] = pol["keepDays"]; line["countFrom"] = pol["countFrom"]; h~append(line)
  do while h~items > self~maxHistory; h~remove(1); end
  n = .array~new; do x over h; n~append(x); end; pol["history"] = n
  if \store~put("P", .RulesSay~json(pol)) then return self~refuse(503, "UNAVAILABLE", "the policy could not be written now; try again")
  d = self~policyShown(self~policy(store)); d["question"] = "policy_put"
  return self~answer(200, d)
