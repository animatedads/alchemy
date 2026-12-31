/* SheetDoor.cls -- the matter sheet: facts that hold or are out, decisions, and what each decision needs. Text in, status and text out.
 *  No classes of evidence: a fact HOLDS or is OUT because the caller says so, and the history keeps who or what said so.
 *  Kept in the store of one account, which the core gives. Keys: "S|" and the name: one sheet. "L": the list. "P": the policy of the company.
 *  From the long trial (sphere cornerman-long-trial): a small model that hands a matter on decided best with this and nothing more.
 *  The store, the list and the policy follow GroundsJournal.cls of oorexx_cornerman_grounds, by the same coder.
 *  Tom Dyer, 31 December 2026, 04:26: "Yes to alll". Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
::requires "SheetWords.cls"
::requires "RulesSay.cls"
::requires "RulesText.cls"
::requires "json.cls"
::class SheetDoor public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-31"
::constant operations "keep set read sheets forget policy policy_put"
::constant reads "read sheets policy"
::constant writes "keep set forget policy_put"
::constant maxDays 3650
::constant maxSheets 200
::constant maxFacts 200
::constant maxDecisions 200
::constant maxHistory 50
::constant maxBytes 65536
::constant maxText 500
::constant maxBy 200
::constant idLetters "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-"
::constant asGiven "A fact HOLDS or is OUT because the caller said so. Nothing here checks it; the history says who or what said so."

/* Tom Dyer, 29 December 2026, 09:31: "No charge for no decision" */
::method decided class
  use strict arg o
  return o["status"] = 200 & o["counts"] == 1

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

/* the number of the error and its place, never its message: ooRexx puts the value itself into many messages */
::method faultOf class
  use strict arg c
  p = c~program; if p == .nil then p = "-"
  return c~code "at" filespec("N", p~string)":"c~position

::method words class
  d = .directory~new; d["status"] = "DONE"; d["fields"] = .SheetWords~fields; d["examples"] = .SheetWords~examples; d["limits"] = .SheetWords~limits; d["words"] = .SheetWords~all
  return self~answer(200, d)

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
  if op == "policy" then return self~answer(200, self~policyShown(pol))
  /* every use takes away the sheets whose time is over */
  over = self~sweep(store, now, pol)
  if op == "sheets" then return self~sheets(store, pol)
  name = g["matter"]; ok = (name \== .nil); if ok then ok = name~isA(.String); if ok then ok = (name \== "" & name~length <= 64 & name~verify(self~idLetters) = 0)
  if \ok then return self~no(422, "INVALID", "matter is the name of the sheet: 1 to 64 letters, digits, dots, hyphens or underscores")
  name = name~string
  select case op
    when "keep" then return self~keep(store, now, name, g, pol)
    when "set" then return self~set(store, now, name, g, pol, over)
    when "read" then return self~read(store, name, pol, over)
    when "forget" then return self~forget(store, name)
    otherwise return self~refuse(404, "NOT_FOUND", "there are keep, set, read, sheets, forget, policy and policy_put")
  end
notJson:
  return self~refuse(400, "INVALID_ARGUMENT", "the body is not JSON")
/* Anything that stops here is a fault here, and never an answer */
stopped:
  c = condition("O")
  o = self~refuse(500, "INTERNAL", "this could not be done; that is a fault here, not in the request")
  o["fault"] = self~faultOf(c)
  return o

::method addresses class
  return "there are /api/sheet/read, /sheets, /policy and /words, and for changes /api/sheetwork/keep, /set, /forget and /policy_put"

/* /api/sheet/... : what reads */
::method door class
  use strict arg store, now, verb, path, query, body
  if query \== "" then return self~refuse(400, "INVALID_ARGUMENT", "this address takes no query: everything goes in the body")
  parse var path "/api/sheet/" what
  if what == "words" then do
    if verb \== "GET" then return self~refuse(405, "INVALID_ARGUMENT", "use GET")
    return self~words
  end
  ok = (what~words = 1); if ok then ok = wordpos(what, self~reads) > 0
  if \ok then return self~refuse(404, "NOT_FOUND", self~addresses)
  if verb \== "POST" then return self~refuse(405, "INVALID_ARGUMENT", "use POST")
  return self~ask(store, now, what, body)

/* /api/sheetwork/... : what changes */
::method work class
  use strict arg store, now, verb, path, query, body
  if query \== "" then return self~refuse(400, "INVALID_ARGUMENT", "this address takes no query: everything goes in the body")
  parse var path "/api/sheetwork/" what
  ok = (what~words = 1); if ok then ok = wordpos(what, self~writes) > 0
  if \ok then return self~refuse(404, "NOT_FOUND", self~addresses)
  if verb \== "POST" then return self~refuse(405, "INVALID_ARGUMENT", "use POST")
  return self~ask(store, now, what, body)

/* ------------------------------------------------------------------ the store */

::method load class private
  use strict arg store, name
  t = store~get("S|"name)
  if t == .nil then return .nil
  if t == "" then return .nil
  g = .json~new~fromJson(t~string)
  /* plain text and plain lists, whatever the reader of JSON gave */
  r = .directory~new; r["matter"] = g["matter"]~string; r["version"] = g["version"] + 0; r["changed"] = g["changed"]~string; r["first"] = g["first"]~string
  r["facts"] = .array~new; r["decisions"] = .array~new; r["history"] = .array~new
  do x over g["facts"]; f = .directory~new; do k over .array~of("id", "says", "have", "state"); f[k] = x[k]~string; end; f["needsRecord"] = .RulesSay~bool(x["needsRecord"] == 1); r["facts"]~append(f); end
  do x over g["decisions"]; d = .directory~new; d["id"] = x["id"]~string; d["says"] = x["says"]~string; d["needs"] = .array~new; do n over x["needs"]; d["needs"]~append(n~string); end; r["decisions"]~append(d); end
  do x over g["history"]
    l = .directory~new; l["at"] = x["at"]~string; l["did"] = x["did"]~string; l["facts"] = .array~new
    do y over x["facts"]; e = .directory~new; do k over .array~of("id", "to", "by"); e[k] = y[k]~string; end; if y["record"] \== .nil then e["record"] = .RulesSay~bool(y["record"] == 1); l["facts"]~append(e); end
    r["history"]~append(l)
  end
  return r

::method names class private
  use strict arg store
  t = store~get("L"); d = .directory~new
  if t == .nil then return d
  do z over t~string~makeArray("0A"x)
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
  use strict arg store, rec
  st = self~states(rec); stands = 0; falls = 0
  do d over rec["decisions"]; if st[d["id"]] then stands = stands + 1; else falls = falls + 1; end
  if \store~put("S|"rec["matter"], .RulesSay~json(rec)) then return .false
  names = self~names(store); names[rec["matter"]] = rec["version"] || "09"x || rec["changed"] || "09"x || stands || "09"x || falls || "09"x || rec["first"]
  return self~listed(store, names)

/* ------------------------------------------------------------------ what stands */

/* id -> .true when the fact holds or the decision stands */
::method states class private
  use strict arg rec
  st = .directory~new; by = .directory~new
  do f over rec["facts"]; st[f["id"]] = (f["state"] == "HOLDS"); end
  do d over rec["decisions"]; by[d["id"]] = d; end
  do d over rec["decisions"]; x = self~stands(d["id"], st, by); end
  return st

::method stands class private
  use strict arg id, st, by
  if st~hasIndex(id) then return st[id]
  ok = .true
  do n over by[id]["needs"]; if \self~stands(n, st, by) then ok = .false; end
  st[id] = ok
  return ok

/* the sheet as an answer shows it */
::method shown class private
  use strict arg d, rec, pol
  st = self~states(rec); fl = .array~new; dl = .array~new
  do f over rec["facts"]; x = .directory~new; x["id"] = f["id"]; x["says"] = f["says"]; x["have"] = f["have"]; x["state"] = f["state"]; x["needsRecord"] = .RulesSay~bool(f["needsRecord"] == 1); fl~append(x); end
  do c over rec["decisions"]
    x = .directory~new; x["id"] = c["id"]; x["says"] = c["says"]; x["needs"] = c["needs"]
    if st[c["id"]] then x["state"] = "STANDS"
    else do; x["state"] = "FALLS"; b = .array~new; do n over c["needs"]; if \st[n] then b~append(n); end; x["because"] = b; end
    dl~append(x)
  end
  d["matter"] = rec["matter"]; d["version"] = .RulesNumber~new(rec["version"]); d["changed"] = rec["changed"]; d["facts"] = fl; d["decisions"] = dl
  d["keptUntil"] = self~until(pol, rec["first"], rec["changed"]); d["asGiven"] = self~asGiven
  return d

::method text class private
  use strict arg v
  if v == .nil then return ""
  if \v~isA(.String) then return .nil
  return v~string~strip

/* true or false as JSON gave it; "" for anything else */
::method flag class private
  use strict arg v
  if v == .nil then return ""
  if v~class~id \== "JSONBoolean" then return ""
  if v == 1 then return "HOLDS"
  return "OUT"

/* a true or false that may be left out: left out is false; "" for anything else */
::method yesNo class private
  use strict arg v
  if v == .nil then return .false
  if v~class~id \== "JSONBoolean" then return ""
  return v == 1

::method isId class private
  use strict arg v
  if v == .nil then return .false
  if \v~isA(.String) then return .false
  return v \== "" & v~length <= 64 & v~verify(self~idLetters) = 0

/* ------------------------------------------------------------------ keep */

::method keep class private
  use strict arg store, now, name, g, pol
  if pol == .nil then return self~no(422, "POLICY_NEEDED", "No sheet is kept before the company has said how long: set the policy with sheet.policy_put, keepDays and countFrom")
  do k over g~allIndexes
    if wordpos(k, "matter facts decisions") = 0 | k~words \= 1 then return self~no(422, "INVALID", "the field" k "is not known. There are: matter facts decisions")
  end
  was = self~load(store, name)
  if was \== .nil then do
    d = .directory~new; d["status"] = "CONFLICT"; d["why"] = "the sheet" name "is kept already. Change its facts with sheet.set. To start again: sheet.forget, then sheet.keep"; d["version"] = .RulesNumber~new(was["version"])
    return self~answer(409, d)
  end
  names = self~names(store)
  if names~items >= self~maxSheets then return self~no(422, "LIMIT", "there are" self~maxSheets "sheets, and that is the limit. Take one away with sheet.forget")
  fl = g["facts"]; dl = g["decisions"]
  ok = (fl \== .nil & dl \== .nil); if ok then ok = (fl~isA(.Array) & dl~isA(.Array))
  if \ok then return self~no(422, "INVALID", "facts and decisions are lists, and both are needed")
  if fl~items = 0 | dl~items = 0 then return self~no(422, "INVALID", "a sheet needs at least one fact and one decision")
  if fl~items > self~maxFacts then return self~no(422, "LIMIT", "there are more than" self~maxFacts "facts")
  if dl~items > self~maxDecisions then return self~no(422, "LIMIT", "there are more than" self~maxDecisions "decisions")
  rec = .directory~new; rec["matter"] = name; rec["version"] = 1; rec["changed"] = now; rec["first"] = now; rec["facts"] = .array~new; rec["decisions"] = .array~new; rec["history"] = .array~new
  seen = .set~new
  do i = 1 to fl~items
    x = fl[i]; lab = "facts["i"]"; ok = (x \== .nil); if ok then ok = x~isA(.Directory); if \ok then return self~no(422, "INVALID", lab "is not an object")
    do k over x~allIndexes; if wordpos(k, "id says have holds needsRecord") = 0 | k~words \= 1 then return self~no(422, "INVALID", lab "has the field" k || ". There are: id says have holds needsRecord"); end
    if \self~isId(x["id"]) then return self~no(422, "INVALID", lab".id is a short name without blanks: 1 to 64 letters, digits, dots, hyphens or underscores")
    id = x["id"]~string; if seen~hasIndex(id~upper) then return self~no(422, "INVALID", "the id" id "is there twice"); seen~put(id~upper)
    h = self~flag(x["holds"]); if h == "" then return self~no(422, "INVALID", lab".holds is true (the fact holds now) or false (it is out)")
    says = self~text(x["says"]); have = self~text(x["have"])
    if says == .nil | have == .nil then return self~no(422, "INVALID", lab": says and have are text")
    if says~length > self~maxText | have~length > self~maxText then return self~no(422, "LIMIT", lab": says and have have at most" self~maxText "letters each")
    nr = self~yesNo(x["needsRecord"]); if nr == "" then return self~no(422, "INVALID", lab".needsRecord is true (the fact holds only on a record) or false, or is left out")
    f = .directory~new; f["id"] = id; f["says"] = says; f["have"] = have; f["state"] = h; f["needsRecord"] = .RulesSay~bool(nr); rec["facts"]~append(f)
  end
  by = .directory~new
  do i = 1 to dl~items
    x = dl[i]; lab = "decisions["i"]"; ok = (x \== .nil); if ok then ok = x~isA(.Directory); if \ok then return self~no(422, "INVALID", lab "is not an object")
    do k over x~allIndexes; if wordpos(k, "id says needs") = 0 | k~words \= 1 then return self~no(422, "INVALID", lab "has the field" k || ". There are: id says needs"); end
    if \self~isId(x["id"]) then return self~no(422, "INVALID", lab".id is a short name without blanks: 1 to 64 letters, digits, dots, hyphens or underscores")
    id = x["id"]~string; if seen~hasIndex(id~upper) then return self~no(422, "INVALID", "the id" id "is there twice"); seen~put(id~upper)
    says = self~text(x["says"]); if says == .nil then return self~no(422, "INVALID", lab".says is text")
    if says~length > self~maxText then return self~no(422, "LIMIT", lab".says has at most" self~maxText "letters")
    nl = x["needs"]; ok = (nl \== .nil); if ok then ok = nl~isA(.Array); if ok then ok = (nl~items > 0)
    if \ok then return self~no(422, "INVALID", lab'.needs is a list of ids of facts or of other decisions, such as ["PAID","SHIP"], and is not empty')
    c = .directory~new; c["id"] = id; c["says"] = says; c["needs"] = .array~new
    do n over nl
      if \self~isId(n) then return self~no(422, "INVALID", lab".needs has an entry that is not an id")
      if \c["needs"]~hasItem(n~string) then c["needs"]~append(n~string)
    end
    rec["decisions"]~append(c); by[id] = c
  end
  known = .set~new; do f over rec["facts"]; known~put(f["id"]); end; do c over rec["decisions"]; known~put(c["id"]); end
  do c over rec["decisions"]; do n over c["needs"]; if \known~hasIndex(n) then return self~no(422, "INVALID", "decision" c["id"] "needs" n || ", and there is no fact or decision" n); end; end
  /* needs in a circle */
  do c over rec["decisions"]
    todo = .queue~new; done = .set~new; do n over c["needs"]; todo~queue(n); end
    do while todo~items > 0
      n = todo~pull; if n == c["id"] then return self~no(422, "INVALID", "the needs of decision" c["id"] "go in a circle")
      if done~hasIndex(n) | \by~hasIndex(n) then iterate
      done~put(n); do m over by[n]["needs"]; todo~queue(m); end
    end
  end
  l = .directory~new; l["at"] = now; l["did"] = "KEPT"; l["facts"] = .array~new; rec["history"]~append(l)
  if .RulesSay~json(rec)~length > self~maxBytes then return self~no(422, "LIMIT", "the sheet would have more than" self~maxBytes "bytes")
  if \self~save(store, rec) then return self~refuse(503, "UNAVAILABLE", "the sheet could not be kept now; try again")
  d = .directory~new; d["status"] = "DONE"; d["question"] = "keep"
  d["kept"] = "Kept: the facts and decisions with their words, and what each decision needs. The needs cannot be changed afterwards. sheet.forget takes all of it away."
  return self~answer(200, self~shown(d, rec, pol), 1)

/* ------------------------------------------------------------------ set */

::method set class private
  use strict arg store, now, name, g, pol, over
  do k over g~allIndexes
    if wordpos(k, "matter facts expectedVersion") = 0 | k~words \= 1 then return self~no(422, "INVALID", "the field" k "cannot be sent to sheet.set. It changes holds and have of facts and nothing else: decisions and needs stay as they were kept. There are: matter facts expectedVersion")
  end
  rec = self~load(store, name)
  if rec == .nil then return self~gone(name, over)
  v = g["expectedVersion"]
  if v \== .nil then do
    ok = v~isA(.String); if ok then ok = v~datatype("W"); if \ok then return self~no(422, "INVALID", "expectedVersion is a whole number")
    if v \= rec["version"] then do
      d = .directory~new; d["status"] = "CONFLICT"; d["why"] = "the sheet" name "is at version" rec["version"] || ", and not at" v || ". Read it again with sheet.read"; d["version"] = .RulesNumber~new(rec["version"])
      return self~answer(409, d)
    end
  end
  fl = g["facts"]; ok = (fl \== .nil); if ok then ok = fl~isA(.Array); if ok then ok = (fl~items > 0)
  if \ok then return self~no(422, "INVALID", "facts is a list of the facts that changed, each with id, holds and by")
  by = .directory~new; do f over rec["facts"]; by[f["id"]] = f; end
  dec = .set~new; do c over rec["decisions"]; dec~put(c["id"]); end
  todo = .array~new; seen = .set~new
  do i = 1 to fl~items
    x = fl[i]; lab = "facts["i"]"; ok = (x \== .nil); if ok then ok = x~isA(.Directory); if \ok then return self~no(422, "INVALID", lab "is not an object")
    do k over x~allIndexes; if wordpos(k, "id holds have by record") = 0 | k~words \= 1 then return self~no(422, "INVALID", lab "has the field" k || ". sheet.set takes id, holds, have, by and record, and nothing else: the words of a fact and the needs of a decision stay as they were kept"); end
    if \self~isId(x["id"]) then return self~no(422, "INVALID", lab".id is the id of a fact of this sheet")
    id = x["id"]~string
    if dec~hasIndex(id) then return self~no(422, "INVALID", id "is a decision. A decision stands or falls by its needs; set the facts")
    if \by~hasIndex(id) then return self~no(422, "INVALID", "there is no fact" id "on this sheet. sheet.set cannot add a fact")
    if seen~hasIndex(id) then return self~no(422, "INVALID", "the fact" id "is there twice"); seen~put(id)
    h = self~flag(x["holds"]); if h == "" then return self~no(422, "INVALID", lab".holds is true (the fact holds now) or false (it is out)")
    who = self~text(x["by"]); ok = (who \== .nil); if ok then ok = (who \== "" & who~length <= self~maxBy)
    if \ok then return self~no(422, "INVALID", lab".by is needed: who or what said so, in 1 to" self~maxBy "letters, such as letter of the bank of 3 May")
    have = .nil
    if x["have"] \== .nil then do
      have = self~text(x["have"]); if have == .nil then return self~no(422, "INVALID", lab".have is text")
      if have~length > self~maxText then return self~no(422, "LIMIT", lab".have has at most" self~maxText "letters")
    end
    rc = self~yesNo(x["record"]); if rc == "" then return self~no(422, "INVALID", lab".record is true (by names a record) or false, or is left out")
    if h == "HOLDS" & by[id]["needsRecord"] == 1 & \rc then return self~no(422, "INVALID", "the fact" id "has needsRecord: it holds only on a record, and a word alone is not taken. Nothing was changed. Send record true, with by naming the record, or send holds false")
    todo~append(.array~of(id, h, who, have, rc))
  end
  before = self~states(rec)
  l = .directory~new; l["at"] = now; l["did"] = "SET"; l["facts"] = .array~new
  do t over todo
    f = by[t[1]]; f["state"] = t[2]; if t[4] \== .nil then f["have"] = t[4]
    e = .directory~new; e["id"] = t[1]; e["to"] = t[2]; e["by"] = t[3]; e["record"] = .RulesSay~bool(t[5]); l["facts"]~append(e)
  end
  h = rec["history"]; h~append(l); do while h~items > self~maxHistory; h~remove(1); end
  n = .array~new; do x over h; n~append(x); end; rec["history"] = n
  rec["version"] = rec["version"] + 1; rec["changed"] = now
  after = self~states(rec); fell = .array~new; again = .array~new
  do c over rec["decisions"]
    if before[c["id"]] & \after[c["id"]] then fell~append(c["id"])
    if \before[c["id"]] & after[c["id"]] then again~append(c["id"])
  end
  if .RulesSay~json(rec)~length > self~maxBytes then return self~no(422, "LIMIT", "the sheet would have more than" self~maxBytes "bytes")
  if \self~save(store, rec) then return self~refuse(503, "UNAVAILABLE", "the sheet could not be kept now; try again")
  d = .directory~new; d["status"] = "DONE"; d["question"] = "set"; d["fell"] = fell; d["standAgain"] = again
  return self~answer(200, self~shown(d, rec, pol), 1)

/* ------------------------------------------------------------------ read, list, forget */

::method read class private
  use strict arg store, name, pol, over
  rec = self~load(store, name)
  if rec == .nil then return self~gone(name, over)
  d = .directory~new; d["status"] = "DONE"; d["question"] = "read"; d = self~shown(d, rec, pol)
  d["history"] = rec["history"]
  return self~answer(200, d)

::method sheets class private
  use strict arg store, pol
  names = self~names(store); out = .array~new; ks = names~allIndexes~sort
  do k over ks
    parse value names[k] with version "09"x changed "09"x stands "09"x falls "09"x first
    x = .directory~new; x["matter"] = k; x["version"] = .RulesNumber~new(version); x["changed"] = changed; x["stand"] = .RulesNumber~new(stands); x["fall"] = .RulesNumber~new(falls); x["keptUntil"] = self~until(pol, first, changed); out~append(x)
  end
  d = .directory~new; d["status"] = "DONE"; d["question"] = "sheets"; d["sheets"] = out; d["limit"] = .RulesNumber~new(self~maxSheets)
  return self~answer(200, d)

::method forget class private
  use strict arg store, name
  names = self~names(store)
  if store~get("S|"name) == .nil & \names~hasIndex(name) then return self~no(404, "NOT_FOUND", "there is no sheet" name)
  x = store~remove("S|"name)
  if names~hasIndex(name) then do; y = names~remove(name); if \self~listed(store, names) then return self~refuse(503, "UNAVAILABLE", "the list could not be written now; send forget again"); end
  if store~get("S|"name) \== .nil then return self~refuse(503, "UNAVAILABLE", "the sheet is still there; send forget again")
  d = .directory~new; d["status"] = "DONE"; d["question"] = "forget"; d["matter"] = name; d["forgotten"] = .RulesSay~bool(.true)
  return self~answer(200, d)

::method gone class private
  use strict arg name, over
  if over~hasItem(name) then return self~no(404, "NOT_FOUND", "the keep time of the sheet" name "is over, by the policy of the company. It was taken away")
  return self~no(404, "NOT_FOUND", "there is no sheet" name)

/* ------------------------------------------------------------------ how long a sheet is kept: the policy of the company */

::method policy class private
  use strict arg store
  t = store~get("P")
  if t == .nil then return .nil
  if t == "" then return .nil
  return .json~new~fromJson(t~string)

::method stamp class private
  use strict arg t, days
  d = .DateTime~new(t~substr(1, 4), t~substr(6, 2), t~substr(9, 2), t~substr(12, 2), t~substr(15, 2), t~substr(18, 2))
  return d~addDays(days)~isoDate~left(19) || "Z"

/* the time until which a sheet is kept; "" when no policy says */
::method until class private
  use strict arg pol, first, changed
  if pol == .nil then return ""
  from = changed; if pol["countFrom"] == "FIRST_KEPT" then from = first
  return self~stamp(from, pol["keepDays"])

/* takes away every sheet whose time is over, and gives their names */
::method sweep class private
  use strict arg store, now, pol
  out = .array~new
  if pol == .nil then return out
  names = self~names(store); ks = names~allIndexes~sort
  do k over ks
    parse value names[k] with version "09"x changed "09"x stands "09"x falls "09"x first
    if self~until(pol, first, changed) << now then do
      x = store~remove("S|"k); y = names~remove(k); out~append(k)
    end
  end
  if out~items > 0 then x = self~listed(store, names)
  return out

::method policyShown class private
  use strict arg pol
  d = .directory~new; d["status"] = "DONE"; d["question"] = "policy"
  if pol == .nil then do
    d["set"] = .RulesSay~bool(.false); d["inWords"] = "No policy is set. Until one is, no sheet is kept. Set it with sheet.policy_put: keepDays (1 to" self~maxDays || ") and countFrom (FIRST_KEPT or LAST_CHANGE)."
    return d
  end
  d["set"] = .RulesSay~bool(.true); d["keepDays"] = .RulesNumber~new(pol["keepDays"]); d["countFrom"] = pol["countFrom"]; d["version"] = .RulesNumber~new(pol["version"]); d["at"] = pol["at"]
  h = .array~new
  do x over pol["history"]
    y = .directory~new; y["version"] = .RulesNumber~new(x["version"]); y["at"] = x["at"]; y["keepDays"] = .RulesNumber~new(x["keepDays"]); y["countFrom"] = x["countFrom"]; h~append(y)
  end
  d["history"] = h
  from = "the day it was first kept"; if pol["countFrom"] == "LAST_CHANGE" then from = "the day of its last change"
  d["inWords"] = "A sheet is kept for" pol["keepDays"] "days from" from || ". After that it is not given, and it is taken away at the next use of the plugin."
  return d

::method policyPut class private
  use strict arg store, now, g
  do k over g~allIndexes
    if wordpos(k, "keepDays countFrom") = 0 | k~words \= 1 then return self~no(422, "INVALID", "the field" k "is not known. There are: keepDays countFrom")
  end
  days = g["keepDays"]; ok = (days \== .nil); if ok then ok = days~isA(.String); if ok then ok = days~datatype("W"); if ok then ok = (days >= 1 & days <= self~maxDays)
  if \ok then return self~no(422, "INVALID", "keepDays is a whole number of days, 1 to" self~maxDays)
  from = g["countFrom"]; ok = (from \== .nil); if ok then ok = from~isA(.String); if ok then ok = (from~words = 1); if ok then ok = wordpos(from, "FIRST_KEPT LAST_CHANGE") > 0
  if \ok then return self~no(422, "INVALID", "countFrom is FIRST_KEPT (the days count from the day a sheet was first kept) or LAST_CHANGE (from its last change)")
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
