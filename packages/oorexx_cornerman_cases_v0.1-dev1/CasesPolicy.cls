/* CasesPolicy.cls -- a company's way of working, read, checked and handed to the model. Model: Relationship Case v0.2, by ChatGPT, not changed.
 *  A policy: opens, attach, steps, views, ends. A field that is left out means any. As in the model the most specific rule wins, then the smaller id.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::requires "EffectsForm.cls"
::requires "RulesSay.cls"
::requires "RelationshipCase.cls"
::class CasesPolicy public
::constant module_version "0.1-dev1"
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
/* .nil and f~wrong filled when it cannot be read */
::method read class
  use strict arg f, g
  p = self~new; if \p~take(f, g) then return .nil; return p
::method take
  expose name title opens attach steps views ends version
  use strict arg f, g
  version = 0; title = ""; opens = .array~new; attach = .array~new; steps = .array~new; views = .array~new; ends = .array~new; name = ""
  if \f~names(g, "", "name title opens attach steps views ends") then return .false
  name = f~code(g, "", "name", "", .true)~upper; title = f~text(g, "", "title", 200, name); S = self~secrecies
  opens = self~rules(f, g, "opens", 20, "id kind by state priority secrecy owner", .true, S)
  attach = self~rules(f, g, "attach", 60, "id kind state what sort by allow", .true, S)
  steps = self~rules(f, g, "steps", 60, "id kind from do to by needs", .true, S)
  views = self~rules(f, g, "views", 30, "id kind role upTo above", .true, S); ends = f~codes(g, "", "ends", 30, .true)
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
        when n == "needs" then do; r[n] = .array~new; l2 = f~list(e, at, n, 10); do j = 1 to l2~items; a2 = at".needs["j"]"; if \f~names(l2[j], a2, "what sort") then iterate; q = .directory~new; q["what"] = f~code(l2[j], a2, "what", "", .true)~upper; q["sort"] = f~code(l2[j], a2, "sort")~upper; r[n]~append(q); end; end
        otherwise do; must = wordpos(n, "do to") > 0 | (part == "opens" & n == "state"); r[n] = f~code(e, at, n, "", must)~upper; end
      end
    end
    out~append(r)
  end
  return out
/* the text that is stored. The same policy gives the same text */
::method text
  expose name title opens attach steps views ends
  d = .directory~new; d["name"] = name; d["title"] = title; d["ends"] = ends
  do part over .array~of("opens", "attach", "steps", "views")
    a = .array~new
    do r over self~send(part)
      q = .directory~new; do k over r~allIndexes; v = r[k]; if v~isA(.String) then if v == "" then iterate
        if k == "allow" then q[k] = .RulesSay~bool(v); else if k == "needs" then do; if v~items = 0 then iterate; l2 = .array~new; do z over v; w = .directory~new; w["what"] = z["what"]; if z["sort"] \== "" then w["sort"] = z["sort"]; l2~append(w); end; q[k] = l2; end; else q[k] = v; end; a~append(q)
    end
    d[part] = a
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
  expose opens attach steps views
  d = .directory~new; do l over .array~of(opens, attach, steps); do r over l; if r["by"] \== "" then d[r["by"]] = .true; end; end; do r over views; if r["role"] \== "" then d[r["role"]] = .true; end; return d~allIndexes~sort
/* ---- the check before it is published. Each problem says what cannot work, and where */
::method problems
  expose opens attach steps views ends
  out = .array~new; kinds = .directory~new; anyKind = .false; named = .directory~new
  do r over opens; if r["kind"] == "" then anyKind = .true; else kinds[r["kind"]] = .true; end
  do l over .array~of(attach, steps, views); do r over l; if r["kind"] \== "" then if \kinds~hasIndex(r["kind"]) then if anyKind then kinds[r["kind"]] = .true; else out~append(r["id"]": no case of the kind" r["kind"] "can be opened"); end; end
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
    /* from every state that is reached there must be a way to an end */
    good = .directory~new; do e over ends; if reached~hasIndex(e) then good[e] = .true; end; more = .true
    do while more; more = .false; do e over edges; if good~hasIndex(e[2]) & \good~hasIndex(e[1]) then do; good[e[1]] = .true; more = .true; end; end; end
    do s over reached~allIndexes~sort; if \good~hasIndex(s) then out~append("kind" say_": a case in" s "never comes to an end. Give a step out of" s", or name it in ends"); end
    /* what a step needs must be possible to attach, by some role, in some state */
    asked = .directory~new
    do e over edges; do q over e[3]["needs"]; k = e[3]["id"] q["what"] q["sort"]; if asked~hasIndex(k) then iterate; asked[k] = .true; if \self~attachable(kind, reached~allIndexes, roles, q) then out~append(e[3]["id"]": needs" strip(q["what"] q["sort"])", and nobody may attach that to a case of the kind" say_); end; end
    /* a role that a rule names must see what it acts on. A role that no rule names and that does not see cannot act anyway */
    do s over reached~allIndexes; do role over roles; do r over attach; if r["by"] \== role | \r["allow"] then iterate; if r["kind"] \== "" & r["kind"] \== kind then iterate; if \actors~hasIndex(role) then actors[role] = r["id"]; end; end; end
    do role over actors~allIndexes~sort
      if role == self~other then iterate; v = self~viewFor(kind, role); if v == .nil then do; out~append("role" role": may act on a case of the kind" say_ "("actors[role]"), and no view says what the role sees"); iterate; end
      if wordpos(v["upTo"], self~secrecies) < secret then out~append("role" role": may act on a case of the kind" say_ "("actors[role]"), and does not see it: the case is" self~secrecies~word(secret) "and" v["id"] "goes up to" v["upTo"])
    end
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
