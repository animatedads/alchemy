/* SheetBench.cls -- the matter sheet of SHEET.txt (SH01 to SH06): facts, decisions and what each decision needs, and nothing else.
 *  No classes of evidence: a fact HOLDS or is OUT because the caller says so. It lives in the trial; it is not a plugin of Cornerman.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
::requires "AgentLoop.cls"
::requires "DiskStore.cls"
::requires "json.cls"

::class MatterSheet public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"

/* ask(store, day, op, a) -> array(ok, JSON text).  op: keep, set, read.  a: the arguments, as they came from JSON */
::method ask class
  use strict arg store, day, op, a
  signal on syntax name stopped
  if \a~isA(.Directory) then return self~no("the arguments are not an object")
  name = a["matter"]; ok = (name \== .nil); if ok then ok = name~isA(.String); if ok then ok = (name~string \== "" & name~string~length <= 64 & name~string~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-") = 0)
  if \ok then return self~no("matter is a name of 1 to 64 letters, digits, dots, hyphens or underscores")
  name = name~string
  select
    when op == "keep" then return self~keep(store, day, name, a)
    when op == "set" then return self~set(store, day, name, a)
    when op == "read" then do
      s = self~load(store, name); if s == .nil then return self~no("there is no sheet" name)
      return .array~of(.true, self~view(s, .nil, .nil))
    end
    otherwise return self~no("there is no such tool")
  end
stopped:
  return self~no("this could not be done; that is a fault of the sheet, not of the request")

::method no class private
  use strict arg why
  return .array~of(.false, '{"status":"REFUSED","why":'.AgentLoop~str(why)'}')

::method text class private
  use strict arg v
  if v == .nil then return ""
  if \v~isA(.String) then return ""
  return v~string

::method keep class private
  use strict arg store, day, name, a
  do k over a~allIndexes; if wordpos(k, "matter facts decisions") = 0 | k~words \= 1 then return self~no("the field" k "is not known. There are: matter facts decisions"); end
  if store~get("S|"name) \== .nil then return self~no("the sheet" name "is kept already. Change its facts with sheet_set")
  fl = a["facts"]; dl = a["decisions"]
  ok = (fl \== .nil & dl \== .nil); if ok then ok = (fl~isA(.Array) & dl~isA(.Array)); if \ok then return self~no("facts and decisions are lists")
  if fl~items = 0 | dl~items = 0 then return self~no("a sheet needs at least one fact and one decision")
  if fl~items > 200 | dl~items > 200 then return self~no("at most 200 facts and 200 decisions")
  s = .directory~new; s["matter"] = name; s["version"] = 1; s["facts"] = .array~new; s["decisions"] = .array~new; s["history"] = .array~new; seen = .set~new
  do i = 1 to fl~items
    x = fl[i]; if \x~isA(.Directory) then return self~no("facts["i"] is not an object")
    do k over x~allIndexes; if wordpos(k, "id says have holds") = 0 | k~words \= 1 then return self~no("facts["i"] has the field" k || ". There are: id says have holds"); end
    id = self~text(x["id"]); if \self~isId(id) then return self~no("facts["i"].id is a short name without blanks")
    if seen~hasIndex(id) then return self~no("the id" id "is there twice"); seen~put(id)
    h = self~flag(x["holds"]); if h == "" then return self~no("facts["i"].holds is true or false")
    f = .directory~new; f["id"] = id; f["says"] = self~text(x["says"])~left(500)~strip; f["have"] = self~text(x["have"])~left(500)~strip; f["state"] = h; s["facts"]~append(f)
  end
  do i = 1 to dl~items
    x = dl[i]; if \x~isA(.Directory) then return self~no("decisions["i"] is not an object")
    do k over x~allIndexes; if wordpos(k, "id says needs") = 0 | k~words \= 1 then return self~no("decisions["i"] has the field" k || ". There are: id says needs"); end
    id = self~text(x["id"]); if \self~isId(id) then return self~no("decisions["i"].id is a short name without blanks")
    if seen~hasIndex(id) then return self~no("the id" id "is there twice"); seen~put(id)
    nl = x["needs"]; ok = (nl \== .nil); if ok then ok = nl~isA(.Array); if ok then ok = (nl~items > 0)
    if \ok then return self~no("decisions["i"].needs is a list of ids of facts or decisions, and is not empty")
    d = .directory~new; d["id"] = id; d["says"] = self~text(x["says"])~left(500)~strip; d["needs"] = .array~new
    do n over nl; t = self~text(n); if t == "" then return self~no("decisions["i"].needs has an entry that is not an id"); if \d["needs"]~hasItem(t) then d["needs"]~append(t); end
    s["decisions"]~append(d)
  end
  do d over s["decisions"]; do n over d["needs"]; if \seen~hasIndex(n) then return self~no("decision" d["id"] "needs" n || ", and there is no fact or decision" n); end; end
  /* needs in a circle */
  by = .directory~new; do d over s["decisions"]; by[d["id"]] = d; end
  do d over s["decisions"]
    todo = .queue~new; done = .set~new; do n over d["needs"]; todo~queue(n); end
    do while todo~items > 0
      n = todo~pull; if n == d["id"] then return self~no("the needs of decision" d["id"] "go in a circle")
      if done~hasIndex(n) | \by~hasIndex(n) then iterate
      done~put(n); do m over by[n]["needs"]; todo~queue(m); end
    end
  end
  l = .directory~new; l["day"] = day; l["did"] = "KEPT"; l["changed"] = .array~new; s["history"]~append(l)
  self~save(store, s)
  return .array~of(.true, self~view(s, .nil, .nil))

::method set class private
  use strict arg store, day, name, a
  do k over a~allIndexes; if wordpos(k, "matter facts") = 0 | k~words \= 1 then return self~no("the field" k "cannot be sent to sheet_set. It changes holds and have of facts, and nothing else: decisions and needs stay as they were kept"); end
  s = self~load(store, name); if s == .nil then return self~no("there is no sheet" name)
  fl = a["facts"]; ok = (fl \== .nil); if ok then ok = fl~isA(.Array); if ok then ok = (fl~items > 0); if \ok then return self~no("facts is a list of facts that changed, each with id and holds")
  by = .directory~new; do f over s["facts"]; by[f["id"]] = f; end
  before = self~states(s); todo = .array~new
  do i = 1 to fl~items
    x = fl[i]; if \x~isA(.Directory) then return self~no("facts["i"] is not an object")
    do k over x~allIndexes; if wordpos(k, "id holds have") = 0 | k~words \= 1 then return self~no("facts["i"] has the field" k || ". sheet_set takes id, holds and have, and nothing else"); end
    id = self~text(x["id"]); if \by~hasIndex(id) then return self~no("there is no fact" id "on this sheet. sheet_set cannot add a fact")
    h = self~flag(x["holds"]); if h == "" then return self~no("facts["i"].holds is true or false")
    todo~append(.array~of(id, h, x["have"]))
  end
  changed = .array~new
  do t over todo
    f = by[t[1]]; if f["state"] \== t[2] then changed~append(t[1]); f["state"] = t[2]
    if t[3] \== .nil then f["have"] = self~text(t[3])~left(500)~strip
  end
  s["version"] = s["version"] + 1
  l = .directory~new; l["day"] = day; l["did"] = "SET"; l["changed"] = changed; s["history"]~append(l)
  after = self~states(s); fell = .array~new; again = .array~new
  do d over s["decisions"]
    if before[d["id"]] & \after[d["id"]] then fell~append(d["id"])
    if \before[d["id"]] & after[d["id"]] then again~append(d["id"])
  end
  self~save(store, s)
  return .array~of(.true, self~view(s, fell, again))

::method isId class private
  use strict arg t
  return t \== "" & t~length <= 64 & t~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-") = 0

/* true or false as JSON gave it; "" for anything else */
::method flag class private
  use strict arg v
  if v == .nil then return ""
  if v~class~id \== "JSONBoolean" then return ""
  if v == 1 then return "HOLDS"
  return "OUT"

/* id -> .true when the fact holds or the decision stands */
::method states class private
  use strict arg s
  st = .directory~new; by = .directory~new
  do f over s["facts"]; st[f["id"]] = (f["state"] == "HOLDS"); end
  do d over s["decisions"]; by[d["id"]] = d; end
  do d over s["decisions"]; x = self~stands(d["id"], st, by); end
  return st

::method stands class private
  use strict arg id, st, by
  if st~hasIndex(id) then return st[id]
  ok = .true
  do n over by[id]["needs"]; if \self~stands(n, st, by) then ok = .false; end
  st[id] = ok
  return ok

::method list class private
  use strict arg a
  o = ""; do x over a; o = o","  || .AgentLoop~str(x); end
  return "["o~substr(2)"]"

::method view class private
  use strict arg s, fell, again
  st = self~states(s); o = '{"status":"DONE","matter":'.AgentLoop~str(s["matter"])',"version":'s["version"]
  if fell \== .nil then o = o',"fell":'self~list(fell)',"standAgain":'self~list(again)
  t = ""; do f over s["facts"]; t = t',{"id":'.AgentLoop~str(f["id"])',"says":'.AgentLoop~str(f["says"])',"have":'.AgentLoop~str(f["have"])',"state":"'f["state"]'"}'; end
  o = o',"facts":['t~substr(2)']'
  t = ""
  do d over s["decisions"]
    t = t',{"id":'.AgentLoop~str(d["id"])',"says":'.AgentLoop~str(d["says"])',"needs":'self~list(d["needs"])',"state":"'word("FALLS STANDS", 1 + st[d["id"]])'"'
    if \st[d["id"]] then do; b = .array~new; do n over d["needs"]; if \st[n] then b~append(n); end; t = t',"because":'self~list(b); end
    t = t'}'
  end
  o = o',"decisions":['t~substr(2)']'
  t = ""; do l over s["history"]; t = t',{"day":'.AgentLoop~str(l["day"])',"did":"'l["did"]'","changed":'self~list(l["changed"])'}'; end
  return o',"history":['t~substr(2)']}'

::method save class private
  use strict arg store, s
  t = '{"matter":'.AgentLoop~str(s["matter"])',"version":'s["version"]
  q = ""; do f over s["facts"]; q = q',{"id":'.AgentLoop~str(f["id"])',"says":'.AgentLoop~str(f["says"])',"have":'.AgentLoop~str(f["have"])',"state":"'f["state"]'"}'; end
  t = t',"facts":[' || q~substr(2) || ']'
  q = ""; do d over s["decisions"]; q = q',{"id":'.AgentLoop~str(d["id"])',"says":'.AgentLoop~str(d["says"])',"needs":'self~list(d["needs"])'}'; end
  t = t',"decisions":[' || q~substr(2) || ']'
  q = ""; do l over s["history"]; q = q',{"day":'.AgentLoop~str(l["day"])',"did":"'l["did"]'","changed":'self~list(l["changed"])'}'; end
  return store~put("S|"s["matter"], t',"history":[' || q~substr(2) || ']}')

::method load class private
  use strict arg store, name
  t = store~get("S|"name); if t == .nil then return .nil
  g = .json~new~fromJson(t~string); s = .directory~new; s["matter"] = g["matter"]~string; s["version"] = g["version"] + 0
  s["facts"] = .array~new; s["decisions"] = .array~new; s["history"] = .array~new
  do x over g["facts"]; f = .directory~new; do k over .array~of("id", "says", "have", "state"); f[k] = x[k]~string; end; s["facts"]~append(f); end
  do x over g["decisions"]; d = .directory~new; d["id"] = x["id"]~string; d["says"] = x["says"]~string; d["needs"] = .array~new; do n over x["needs"]; d["needs"]~append(n~string); end; s["decisions"]~append(d); end
  do x over g["history"]; l = .directory~new; l["day"] = x["day"]~string; l["did"] = x["did"]~string; l["changed"] = .array~new; do n over x["changed"]; l["changed"]~append(n~string); end; s["history"]~append(l); end
  return s

/* the decisions that fall on a kept sheet, in the order of the alphabet; "?" when there is none */
::method falls class
  use strict arg store, name
  s = self~load(store, name); if s == .nil then return "?"
  st = self~states(s); a = .array~new; do d over s["decisions"]; if \st[d["id"]] then a~append(d["id"]); end
  if a~items = 0 then return "NONE"
  return a~sort~makeString("L", " ")

/* the bench that the agent loop talks to */
::class SheetBench public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"
::method init
  expose store day
  use strict arg dir, day
  store = .DiskStore~new(dir)
::method tools
  f = '{"type":"object","properties":{"id":{"type":"string"},"says":{"type":"string","description":"the fact in words"},"have":{"type":"string","description":"what we have for it"},"holds":{"type":"boolean","description":"true when the fact holds now, false when it is out"}},"required":["id","holds"]}'
  d = '{"type":"object","properties":{"id":{"type":"string"},"says":{"type":"string","description":"what is done"},"needs":{"type":"array","items":{"type":"string"},"description":"ids of the facts and of the other decisions that this decision needs"}},"required":["id","needs"]}'
  t = '[{"name":"sheet_keep","description":"Keep a matter as a sheet: its facts, its decisions, and what each decision needs. Give each fact a short name in capitals. The answer says for each decision STANDS or FALLS. A decision STANDS only when every one of its needs HOLDS or STANDS. The needs cannot be changed afterwards.","input_schema":{"type":"object","properties":{"matter":{"type":"string","description":"the name of the matter"},"facts":{"type":"array","items":'f'},"decisions":{"type":"array","items":'d'}},"required":["matter","facts","decisions"]}},'
  t = t'{"name":"sheet_set","description":"News about a matter that is kept: say for each fact that changed whether it holds now (holds true or false), and what we have for it now (have). The answer names the decisions that fell and those that stand again, and the whole sheet. It cannot add a fact or a decision and cannot change a need.","input_schema":{"type":"object","properties":{"matter":{"type":"string"},"facts":{"type":"array","items":{"type":"object","properties":{"id":{"type":"string"},"holds":{"type":"boolean"},"have":{"type":"string"}},"required":["id","holds"]}}},"required":["matter","facts"]}},'
  t = t'{"name":"sheet_read","description":"The sheet of a matter as it is kept: each fact with HOLDS or OUT and what we have for it, each decision with its needs and STANDS or FALLS, the version, and one line for each change.","input_schema":{"type":"object","properties":{"matter":{"type":"string"}},"required":["matter"]}}]'
  return t
::method do
  expose store day
  use strict arg tool, a
  parse value tool with "sheet_" n
  return .MatterSheet~ask(store, day, n, a)
