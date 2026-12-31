/* CasesPolicy.cls -- a company's way of working, read, checked and handed to the model. Model: Relationship Case v0.2, by ChatGPT, not changed.
 *  A policy: opens, attach, steps, views, ends. A field that is left out means any. As in the model the most specific rule wins, then the smaller id.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::requires "EffectsForm.cls"
::requires "RulesSay.cls"
::requires "RelationshipCase.cls"
::requires "CasesTime.cls"
::class CasesPolicy public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-29"
::constant secrecies "PUBLIC CUSTOMER INTERNAL RESTRICTED SECRET"
::constant priorities "LOW NORMAL HIGH URGENT"
/* a role or a kind that no rule names. No code of a caller has a space */
::constant other "ANY OTHER"
::attribute name get
::attribute title get
::attribute version
::attribute opens get
::attribute attach get
::attribute steps get
::attribute views get
::attribute ends get
/* since dev3, and all may be left out */
::attribute deadlines get
::attribute promises get
::attribute reminders get
::attribute workdays get
::attribute holidays get
::attribute lastHoliday get
/* .nil and f~wrong filled when it cannot be read */
::method read class
  use strict arg f, g
  p = self~new; if \p~take(f, g) then return .nil; return p
::method take
  expose name title opens attach steps views ends version deadlines promises reminders workdays holidays lastHoliday
  use strict arg f, g
  version = 0; title = ""; opens = .array~new; attach = .array~new; steps = .array~new; views = .array~new; ends = .array~new; name = ""
  if \f~names(g, "", "name title opens attach steps views ends deadlines promises reminders calendar") then return .false
  name = f~code(g, "", "name", "", .true)~upper; title = f~text(g, "", "title", 200, name); S = self~secrecies
  opens = self~rules(f, g, "opens", 20, "id kind by state priority secrecy owner", .true, S)
  attach = self~rules(f, g, "attach", 60, "id kind state what sort by allow", .true, S)
  steps = self~rules(f, g, "steps", 60, "id kind from do to by needs", .true, S)
  views = self~rules(f, g, "views", 30, "id kind role upTo above", .true, S); ends = f~codes(g, "", "ends", 30, .true)
  deadlines = self~rules(f, g, "deadlines", 10, "id kind starts stops within unit owner", .false, S)
  promises = self~rules(f, g, "promises", 40, "id kind what do by within unit allow", .false, S)
  reminders = self~rules(f, g, "reminders", 20, "id kind about what when count unit to", .false, S)
  workdays = "MON TUE WED THU FRI"; holidays = .directory~new; lastHoliday = ""; c = g["calendar"]
  if c \== .nil then if f~names(c, "calendar", "workdays holidays") then do
    l = f~words(c, "calendar", "workdays", .CasesTime~week); if l~items > 0 then workdays = l~makeString("L", " ")
    l = f~list(c, "calendar", "holidays", 400); do i = 1 to l~items; if l[i]~isA(.String) then if .EffectsForm~goodDay(l[i]~string) then do; holidays[l[i]~string] = .true; if l[i]~string >> lastHoliday then lastHoliday = l[i]~string; iterate; end; x = f~bad("calendar.holidays["i"]", "must be a day such as 2026-12-28"); end
  end
  return f~ok
::method rules private
  use strict arg f, g, part, max, names, need, S
  out = .array~new; list = f~list(g, "", part, max, need); seen = .directory~new
  do i = 1 to list~items
    e = list[i]; at = part"["i"]"; if \f~names(e, at, names) then iterate; r = .directory~new; r["id"] = f~code(e, at, "id", "", .true)~upper; x = f~fresh(seen, r["id"], at".id")
    do n over names~makeArray(" ")
      select
        when n == "id" then nop
        when n == "allow" then r[n] = f~flag(e, at, n) \== "0"
        when n == "priority" then r[n] = f~word(e, at, n, self~priorities, "NORMAL")
        when n == "secrecy" then r[n] = f~word(e, at, n, S, "INTERNAL")
        when n == "upTo" then r[n] = f~word(e, at, n, S, "INTERNAL", .true)
        when n == "above" then r[n] = f~word(e, at, n, "SHELL HIDE", "HIDE")
        when n == "stops" then r[n] = f~codes(e, at, n, 10)
        when n == "within" then do; r[n] = f~number(e, at, n, 1, 1000, "", .true); if part == "deadlines" & e[n] == .nil then x = f~bad(at".within", "is needed: how many"); end
        when n == "about" then do; r[n] = f~word(e, at, n, "DEADLINE PROMISE"); if e["what"] \== .nil & e[n] == .nil then x = f~bad(at".about", "is needed with what", "DEADLINE PROMISE"); end
        when n == "when" then r[n] = f~word(e, at, n, "BEFORE AFTER", "", .true)
        when n == "count" then do; r[n] = f~number(e, at, n, 0, 1000, "", .true); if e[n] == .nil then x = f~bad(at".count", "is needed: how many"); end
        when n == "unit" & part == "reminders" then do; r[n] = f~word(e, at, n, "HOURS DAYS WORKDAYS", "", .true); if r["when"] == "AFTER" & r["count"] == "0" & r[n] \== "HOURS" then x = f~bad(at".count", "0 days after is the same day: use 1, or HOURS"); end
        when n == "unit" then do; r[n] = f~word(e, at, n, .CasesTime~units); if (e["within"] == .nil) \== (e[n] == .nil) then x = f~bad(at".unit", "within and unit belong together", .CasesTime~units); end
        when n == "do" & part == "promises" then r[n] = f~word(e, at, n, "MAKE KEEP MOVE CANCEL", "", .true)
        when n == "needs" then do; r[n] = .array~new; l2 = f~list(e, at, n, 10); do j = 1 to l2~items; a2 = at".needs["j"]"; if \f~names(l2[j], a2, "what sort") then iterate; q = .directory~new; q["what"] = f~code(l2[j], a2, "what", "", .true)~upper; q["sort"] = f~code(l2[j], a2, "sort")~upper; r[n]~append(q); end; end
        otherwise do; must = (wordpos(n, "do to") > 0 & part == "steps") | (part == "opens" & n == "state"); r[n] = f~code(e, at, n, "", must)~upper; end
      end
    end
    out~append(r)
  end
  return out
/* the text that is stored. The same policy gives the same text */
::method text
  expose name title opens attach steps views ends deadlines promises reminders workdays holidays
  d = .directory~new; d["name"] = name; d["title"] = title; d["ends"] = ends
  if workdays \== "MON TUE WED THU FRI" | holidays~items > 0 then do; q = .directory~new; q["workdays"] = workdays~makeArray(" "); q["holidays"] = holidays~allIndexes~sort; d["calendar"] = q; end
  do part over .array~of("opens", "attach", "steps", "views", "deadlines", "promises", "reminders")
    a = .array~new
    do r over self~send(part)
      q = .directory~new; do k over r~allIndexes; v = r[k]; if v~isA(.String) then if v == "" then iterate
        if k == "stops" then do; if v~items > 0 then q[k] = v; end; else if k == "within" | k == "count" then q[k] = .RulesNumber~new(v); else if k == "allow" then q[k] = .RulesSay~bool(v); else if k == "needs" then do; if v~items = 0 then iterate; l2 = .array~new; do z over v; w = .directory~new; w["what"] = z["what"]; if z["sort"] \== "" then w["sort"] = z["sort"]; l2~append(w); end; q[k] = l2; end; else q[k] = v; end; a~append(q)
    end
    if a~items > 0 | wordpos(part, "deadlines promises reminders") = 0 then d[part] = a
  end
  return .RulesSay~json(d)
/* the policy of the model */
::method model
  expose opens attach steps views
  p = .RelationshipCasePolicy~new; s = .CasesPolicy
  do r over opens; x = p~addOpenRule(.RelationshipCaseOpenRule~new(r["id"], s~star(r["kind"]), s~star(r["by"]), r["state"], r["priority"], r["secrecy"], r["owner"])); end
  do r over attach; x = p~addElementRule(.RelationshipCaseElementRule~new(r["id"], s~star(r["kind"]), s~star(r["state"]), s~star(r["what"]), s~star(r["sort"]), s~star(r["by"]), r["allow"])); end
  do r over steps; t = .RelationshipCaseTransitionRule~new(r["id"], s~star(r["kind"]), s~star(r["from"]), r["do"], r["to"], s~star(r["by"])); do q over r["needs"]; x = t~requireElement(q["what"], s~star(q["sort"])); end; x = p~addTransitionRule(t); end
  do r over views; x = p~addProjectionRule(.RelationshipCaseProjectionRule~new(r["id"], s~star(r["kind"]), s~star(r["role"]), r["upTo"], r["above"])); end
  return p~seal
::method star class
  use strict arg t
  if t == "" then return "*"; return t
/* ---- which rule wins, by the way of the model */
::method best class
  use strict arg rules, is, weights
  won = .nil; most = -1
  do r over rules
    n = 0; fits = .true
    do k over weights~allIndexes; if r[k] == "" then iterate; if r[k] \== is[k] then do; fits = .false; leave; end; n = n + weights[k]; end
    if \fits then iterate; if n > most then do; won = r; most = n; end; else if n = most then if r["id"] << won["id"] then won = r
  end
  return won
::method stepFor
  expose steps
  use strict arg kind, state, act, role
  is = .directory~of(.array~of("kind", kind), .array~of("from", state), .array~of("by", role)); mine = .array~new; do r over steps; if r["do"] == act then mine~append(r); end
  return .CasesPolicy~best(mine, is, .directory~of(.array~of("kind", 8), .array~of("from", 4), .array~of("by", 2)))
::method attachFor
  expose attach
  use strict arg kind, state, what, sort, role
  return .CasesPolicy~best(attach, .directory~of(.array~of("kind", kind), .array~of("state", state), .array~of("what", what), .array~of("sort", sort), .array~of("by", role)), .directory~of(.array~of("kind", 16), .array~of("state", 8), .array~of("what", 4), .array~of("sort", 2), .array~of("by", 1)))
::method promiseFor
  expose promises
  use strict arg kind, what, act, role
  mine = .array~new; do r over promises; if r["do"] == act then mine~append(r); end
  return .CasesPolicy~best(mine, .directory~of(.array~of("kind", kind), .array~of("what", what), .array~of("by", role)), .directory~of(.array~of("kind", 4), .array~of("what", 2), .array~of("by", 1)))
/* the end of a time, by the calendar of this version */
::method until
  expose workdays holidays
  use strict arg start, rule
  return .CasesTime~after(start, rule["within"], rule["unit"], workdays, holidays)
::method ripe
  expose workdays holidays
  use strict arg due, rule
  return .CasesTime~reminder(due, rule["when"], rule["count"], rule["unit"], workdays, holidays)
::method viewFor
  expose views
  use strict arg kind, role
  return .CasesPolicy~best(views, .directory~of(.array~of("kind", kind), .array~of("role", role)), .directory~of(.array~of("kind", 2), .array~of("role", 1)))
::method openFor
  expose opens
  use strict arg kind, role
  return .CasesPolicy~best(opens, .directory~of(.array~of("kind", kind), .array~of("by", role)), .directory~of(.array~of("kind", 10), .array~of("by", 5)))
::method actions
  expose steps
  d = .directory~new; do r over steps; d[r["do"]] = .true; end; return d~allIndexes~sort
::method roles
  expose opens attach steps views promises
  d = .directory~new; do l over .array~of(opens, attach, steps, promises); do r over l; if r["by"] \== "" then d[r["by"]] = .true; end; end; do r over views; if r["role"] \== "" then d[r["role"]] = .true; end; return d~allIndexes~sort
/* ---- the check before it is published. Each problem says what cannot work, and where */
::method problems
  expose opens attach steps views ends deadlines promises reminders
  lives = .directory~new; whats = .directory~new; do r over promises; if r["what"] \== "" then whats[r["what"]] = .true; end; whats[self~other] = .true; makes = .directory~new
  out = .array~new; kinds = .directory~new; anyKind = .false; named = .directory~new
  do r over opens; if r["kind"] == "" then anyKind = .true; else kinds[r["kind"]] = .true; end
  do l over .array~of(attach, steps, views, deadlines, promises, reminders); do r over l; if r["kind"] \== "" then if \kinds~hasIndex(r["kind"]) then if anyKind then kinds[r["kind"]] = .true; else out~append(r["id"]": no case of the kind" r["kind"] "can be opened"); end; end
  if anyKind then kinds[self~other] = .true
  if kinds~items > 12 then return .array~of("a policy has at most 12 kinds of cases")
  roles = self~roles; roles~append(self~other); acts = self~actions; everReached = .directory~new; used = .directory~new
  do kind over kinds~allIndexes~sort
    starts = .directory~new; secret = 0; openers = 0
    do role over roles; o = self~openFor(kind, role); if o == .nil then iterate; starts[o["state"]] = .true; secret = max(secret, wordpos(o["secrecy"], self~secrecies)); used[o["id"]] = .true; end
    say_ = kind; if kind == self~other then say_ = "that no rule names"
    if starts~items = 0 then do; out~append("kind" say_": nobody can open one"); iterate; end
    /* every state that is reached, and who moves on from there. The best rule for a role holds */
    reached = .directory~new; todo = starts~allIndexes; edges = .array~new; actors = .directory~new
    do while todo~items > 0
      s = todo~delete(1); if reached~hasIndex(s) then iterate; reached[s] = .true; everReached[s] = .true
      do a over acts; do role over roles; r = self~stepFor(kind, s, a, role); if r == .nil then iterate; used[r["id"]] = .true; edges~append(.array~of(s, r["to"], r)); if r["by"] == role then actors[role] = r["id"]; if \reached~hasIndex(r["to"]) then todo~append(r["to"]); end; end
    end
    first = starts; lives[kind] = .array~of(first, reached)
    /* what somebody may promise somebody must be able to keep */
    do w over whats~allIndexes~sort; can = .false; keep = .false
      do role over roles; r = self~promiseFor(kind, w, "MAKE", role); if r \== .nil then if r["allow"] then can = r["id"]; r = self~promiseFor(kind, w, "KEEP", role); if r \== .nil then if r["allow"] then keep = .true; end
      if can == .false then iterate; makes[w] = .true; if \keep then do; t = "a promise"; if w \== self~other then t = "the promise" w; out~append(can":" t "can be made for a case of the kind" say_", and nobody may keep it"); end
    end
    /* from every state that is reached there must be a way to an end */
    good = .directory~new; do e over ends; if reached~hasIndex(e) then good[e] = .true; end; more = .true
    do while more; more = .false; do e over edges; if good~hasIndex(e[2]) & \good~hasIndex(e[1]) then do; good[e[1]] = .true; more = .true; end; end; end
    do s over reached~allIndexes~sort; if \good~hasIndex(s) then out~append("kind" say_": a case in" s "never comes to an end. Give a step out of" s", or name it in ends"); end
    /* what a step needs must be possible to attach, by some role, in some state */
    asked = .directory~new
    do e over edges; do q over e[3]["needs"]; k = e[3]["id"] q["what"] q["sort"]; if asked~hasIndex(k) then iterate; asked[k] = .true; if \self~attachable(kind, reached~allIndexes, roles, q) then out~append(e[3]["id"]": needs" strip(q["what"] q["sort"])", and nobody may attach that to a case of the kind" say_); end; end
    /* a role that a rule names must see what it acts on. A role that no rule names and that does not see cannot act anyway */
    do s over reached~allIndexes; do role over roles; do r over attach; if r["by"] \== role | \r["allow"] then iterate; if r["kind"] \== "" & r["kind"] \== kind then iterate; if \actors~hasIndex(role) then actors[role] = r["id"]; end; end; end
    do r over promises; if r["by"] == "" | \r["allow"] then iterate; if r["kind"] \== "" & r["kind"] \== kind then iterate; if \actors~hasIndex(r["by"]) then actors[r["by"]] = r["id"]; end
    /* who is reminded must see such a case */
    do r over reminders; if r["kind"] \== "" & r["kind"] \== kind then iterate; if r["to"] \== "" then do; if \actors~hasIndex(r["to"]) then actors[r["to"]] = r["id"]; iterate; end; if r["about"] == "PROMISE" then iterate
      do t over deadlines; if t["kind"] \== "" & t["kind"] \== kind then iterate; if r["what"] \== "" & r["what"] \== t["id"] then iterate; if t["owner"] \== "" then do; if \actors~hasIndex(t["owner"]) then actors[t["owner"]] = r["id"]; iterate; end
        do role over roles; o = self~openFor(kind, role); if o \== .nil then if o["owner"] == "" then do; w = r["id"]": a case of the kind" say_ "can have no owner, so the reminder about" t["id"] "would go to nobody. Say to"; if \out~hasItem(w) then out~append(w); leave; end; else if \actors~hasIndex(o["owner"]) then actors[o["owner"]] = r["id"]; end; end
    end
    do role over actors~allIndexes~sort
      if role == self~other then iterate; v = self~viewFor(kind, role); if v == .nil then do; out~append("role" role": may act on a case of the kind" say_ "("actors[role]"), and no view says what the role sees"); iterate; end
      if wordpos(v["upTo"], self~secrecies) < secret then out~append("role" role": may act on a case of the kind" say_ "("actors[role]"), and does not see it: the case is" self~secrecies~word(secret) "and" v["id"] "goes up to" v["upTo"])
    end
  end
  do r over deadlines
    from = .false; at = .directory~new; firsts = .directory~new
    do kind over lives~allIndexes; if r["kind"] \== "" & r["kind"] \== kind then iterate; from = .true; do s over lives[kind][1]~allIndexes; firsts[s] = .true; end; do s over lives[kind][2]~allIndexes; at[s] = .true; end; end
    if \from then iterate
    if r["starts"] \== "" then do; if \at~hasIndex(r["starts"]) then out~append(r["id"]": no case reaches the state" r["starts"]); if r["stops"]~hasItem(r["starts"]) | ends~hasItem(r["starts"]) then out~append(r["id"]": stops where it starts, in" r["starts"]); end
    else do s over firsts~allIndexes~sort; if r["stops"]~hasItem(s) | ends~hasItem(s) then out~append(r["id"]": stops where it starts, in" s); end
    do s over r["stops"]; if \at~hasIndex(s) then out~append(r["id"]": no case reaches the state" s); end
  end
  do r over promises; if r["do"] \== "MAKE" & r["what"] \== "" & r["allow"] then if \makes~hasIndex(r["what"]) then out~append(r["id"]": nobody may make the promise" r["what"]); end
  do r over reminders
    if r["about"] == "DEADLINE" | r["about"] == "" then n = deadlines~items; else n = 0; if r["about"] \== "DEADLINE" then n = n + makes~items; if n = 0 then do; out~append(r["id"]": there is nothing to be reminded of"); iterate; end; if r["what"] == "" then iterate
    if r["about"] == "PROMISE" then do; w = r["what"]; if \whats~hasIndex(w) then w = self~other; if \makes~hasIndex(w) then out~append(r["id"]": nobody may make the promise" r["what"]); iterate; end
    good = .false; do t over deadlines; if t["id"] \== r["what"] then iterate; if t["kind"] == "" | r["kind"] == "" | t["kind"] == r["kind"] then good = .true; end; if \good then out~append(r["id"]": there is no deadline" r["what"] "for it")
  end
  do e over ends; if \everReached~hasIndex(e) then out~append("ends: no case reaches" e); end
  do r over attach; if r["state"] \== "" then if \everReached~hasIndex(r["state"]) then out~append(r["id"]": no case reaches the state" r["state"]); end
  do r over steps; if r["from"] \== "" & \everReached~hasIndex(r["from"]) then out~append(r["id"]": no case reaches the state" r["from"]); else if \used~hasIndex(r["id"]) then out~append(r["id"]": never used, another rule always goes before it"); end
  return out
::method attachable private
  expose attach
  use strict arg kind, states, roles, q
  sorts = .directory~new; if q["sort"] \== "" then sorts[q["sort"]] = .true; else do; sorts[self~other] = .true; do r over attach; if r["sort"] \== "" then sorts[r["sort"]] = .true; end; end
  do s over states; do role over roles; do z over sorts~allIndexes; r = self~attachFor(kind, s, q["what"], z, role); if r \== .nil then if r["allow"] then return .true; end; end; end
  return .false
/* the catalog that the model asks: one release */
::class CasesRelease public
::attribute payload get
::attribute policyId get
::attribute version get
::attribute semanticIdentity get
::attribute ok get
::attribute value get
::method init
  expose payload policyId version semanticIdentity ok value
  use strict arg policy, identity
  payload = policy~model; policyId = policy~name; version = policy~version; semanticIdentity = identity; ok = .true; value = self
::method resolve
  return self
