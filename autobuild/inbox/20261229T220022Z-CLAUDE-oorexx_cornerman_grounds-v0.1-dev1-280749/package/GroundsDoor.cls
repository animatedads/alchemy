/* GroundsDoor.cls -- what is held to be true, on what evidence, and which decisions stand on it. Text in, status and text out. Nothing is kept.
 *  The model is oorexx_reasoned_thought v0.2-dev6, unchanged: object model and journal by Claude (Opus 4.8), combiner by ChatGPT.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. */
::requires "ReasonedThought.cls"
::requires "EvidenceCombiner.cls"
::requires "BeliefJournal.cls"
::requires "GroundsWords.cls"
::requires "RulesSay.cls"
::requires "RulesText.cls"
::requires "RulesDigest.cls"
::class GroundsDoor public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::constant questions "weigh revise"
::constant classes "STYLOMETRIC TESTIMONY DOCUMENTARY PROVENANCE"
::constant kinds "SUPPORT REBUT UNDERCUT"
::constant maxBytes 65536
::constant maxClaims 200
::constant maxEvidence 1000
::constant maxPerClaim 60
::constant maxDecisions 200
::constant idLetters "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-"

/* Tom Dyer, 29 December 2026, 09:31: "No charge for no decision" */
::method decided class
  use strict arg o
  return o["status"] = 200 & o["counts"] == 1

::method answer class
  use strict arg status, d
  o = .directory~new; o["status"] = status; o["body"] = .RulesSay~json(d); o["headers"] = .array~new; o["said"] = d; o["counts"] = 0
  return o

::method refuse class
  use strict arg status, code, why
  d = .directory~new; d["error"] = code; d["detail"] = why
  return self~answer(status, d)

::method ask class
  use strict arg now, what, body
  if body~length > self~maxBytes then return self~refuse(422, "INVALID_ARGUMENT", "the body has more than" self~maxBytes "bytes")
  body = .RulesText~clean(body); why = .RulesText~twiceSaid(body)
  if why \== "" then return self~refuse(400, "INVALID_ARGUMENT", "the body:" why)
  signal on syntax name notJson
  g = .json~new~fromJson(body)
  signal off syntax
  if g == .nil then return self~refuse(400, "INVALID_ARGUMENT", "the body is not a JSON object")
  if \g~isA(.Directory) then return self~refuse(400, "INVALID_ARGUMENT", "the body is not a JSON object")
  wrong = .array~new
  signal on syntax name stopped
  spec = self~parse(g, wrong, what)
  self~check(spec, spec["evidence"], wrong)
  second = .nil
  if what == "revise" & wrong~items = 0 then do
    second = self~after(spec, wrong)
    if wrong~items = 0 then self~check(spec, second, wrong)
  end
  first = .nil; last = .nil
  if wrong~items = 0 then first = self~compute(spec, spec["evidence"], wrong)
  if wrong~items = 0 & second \== .nil then last = self~compute(spec, second, wrong)
  if wrong~items > 0 then do
    d = .directory~new; d["status"] = "INVALID"; d["invalid"] = wrong
    return self~answer(422, d)
  end
  d = .directory~new; d["status"] = "DONE"; d["question"] = what
  if what == "weigh" then do
    d["claims"] = first["claims"]; d["decisions"] = first["decisions"]; counts = first["counts"]
  end
  else do
    self~changes(d, first, last); counts = last["counts"]
    n = .directory~new; n["claims"] = last["claims"]; n["decisions"] = last["decisions"]; d["now"] = n
  end
  d["noLikelihood"] = "No likelihood is worked out. A status says what the evidence that was given allows, by its class. It is not a chance that the claim is true."
  d["classesAsGiven"] = "The class of each piece of evidence is the one that was sent. Nothing here checks a source."
  m = .directory~new; m["name"] = "oorexx_reasoned_thought v0.2-dev6"; m["by"] = "Claude (Opus 4.8) and ChatGPT"; m["combiner"] = first["combiner"]; m["door"] = self~module_version
  d["model"] = m
  /* a short name for this answer. Nothing is kept here; the same content gives the same, in any order */
  d["mark"] = "G-" || .RulesDigest~of(what || "0A"x || .RulesSay~json(d))~left(24)~upper
  o = self~answer(200, d); o["counts"] = counts
  return o
notJson:
  return self~refuse(400, "INVALID_ARGUMENT", "the body is not JSON")
/* Anything that stops here is a fault here or in the model, and never an answer */
stopped:
  c = condition("O")
  o = self~refuse(500, "INTERNAL", "this question could not be answered; that is a fault here, not in the question")
  o["fault"] = self~faultOf(c)
  return o

/* the number of the error and its place, never its message: ooRexx puts the value itself into many messages */
::method faultOf class
  use strict arg c
  p = c~program; if p == .nil then p = "-"
  return c~code "at" filespec("N", p~string)":"c~position

::method words class
  d = .directory~new; d["status"] = "DONE"; d["words"] = .GroundsWords~all; d["fields"] = .GroundsWords~fields; d["examples"] = .GroundsWords~examples; d["limits"] = .GroundsWords~limits
  return self~answer(200, d)

/* /api/grounds/... */
::method door class
  use strict arg now, verb, path, query, body
  if query \== "" then return self~refuse(400, "INVALID_ARGUMENT", "this address takes no query: everything goes in the body")
  parse var path "/api/grounds/" what
  if what == "words" then do
    if verb \== "GET" then return self~refuse(405, "INVALID_ARGUMENT", "use GET")
    return self~words
  end
  if what~words \= 1 then return self~refuse(404, "NOT_FOUND", "there are /api/grounds/weigh, /revise and /words")
  if wordpos(what, self~questions) = 0 then return self~refuse(404, "NOT_FOUND", "there are /api/grounds/weigh, /revise and /words")
  if verb \== "POST" then return self~refuse(405, "INVALID_ARGUMENT", "use POST")
  return self~ask(now, what, body)

/* ------------------------------------------------------------------ reading the request */

::method bad class private
  use strict arg wrong, field, why
  x = .directory~new; x["field"] = field; x["why"] = why; wrong~append(x)
  return 0

::method isText class private
  use strict arg v
  if v == .nil then return .false
  if v~isA(.Directory) then return .false
  if v~isA(.Array) then return .false
  return v~isA(.String)

::method list class private
  use strict arg g, name, wrong, most
  v = g[name]
  if v == .nil then return .array~new
  if \v~isA(.Array) then do; self~bad(wrong, name, "is not a list"); return .array~new; end
  if v~items > most then do; self~bad(wrong, name, "has" v~items "entries; the limit is" most); return .array~new; end
  return v

::method known class private
  use strict arg o, allowed, label, wrong
  do k over o~allIndexes
    ok = .false
    if k~words = 1 then ok = wordpos(k, allowed) > 0
    if \ok then self~bad(wrong, label"."k, "this field is not known. There are:" allowed)
  end
  return 0

::method id class private
  use strict arg o, name, label, wrong
  v = o[name]
  if \self~isText(v) then do; self~bad(wrong, label"."name, "is missing"); return ""; end
  if v == "" | v~length > 64 | v~verify(self~idLetters) > 0 then do
    self~bad(wrong, label"."name, "an id has 1 to 64 letters, digits, dots, hyphens or underscores"); return ""
  end
  return v

::method oneOf class private
  use strict arg o, name, allowed, label, wrong, otherwise
  v = o[name]
  if v == .nil then do
    if otherwise == "MISSING" then do; self~bad(wrong, label"."name, "is missing. It is one of:" allowed); return ""; end
    return otherwise
  end
  ok = .false
  if self~isText(v) then if v~words = 1 then ok = wordpos(v, allowed) > 0
  if \ok then do; self~bad(wrong, label"."name, "is one of:" allowed); return ""; end
  return v

::method text class private
  use strict arg o, name, label, wrong, most
  v = o[name]
  if v == .nil then return ""
  if \self~isText(v) then do; self~bad(wrong, label"."name, "is not text"); return ""; end
  if v~length > most then do; self~bad(wrong, label"."name, "has more than" most "bytes"); return ""; end
  return v

/* a list of ids or of names of bindings */
::method ids class private
  use strict arg o, name, label, wrong
  out = .array~new; v = o[name]
  if v == .nil then return out
  if \v~isA(.Array) then do; self~bad(wrong, label"."name, "is not a list"); return out; end
  do i = 1 to v~items
    x = v[i]; ok = self~isText(x)
    if ok then ok = (x \== "" & x~length <= 64 & x~verify(self~idLetters) = 0)
    if \ok then self~bad(wrong, label"."name"["i"]", "has 1 to 64 letters, digits, dots, hyphens or underscores")
    else if out~hasItem(x) then self~bad(wrong, label"."name"["i"]", "is there twice:" x)
    else out~append(x)
  end
  return out

::method parse class private
  use strict arg g, wrong, what
  allowed = "claims evidence decisions"; if what == "revise" then allowed = allowed "then withdraw"
  self~known(g, allowed, "request", wrong)
  spec = .directory~new
  spec["claims"] = .array~new
  if g["claims"] == .nil then self~bad(wrong, "claims", "is missing: say at least one claim")
  l = self~list(g, "claims", wrong, self~maxClaims)
  if g["claims"] \== .nil then if l~items = 0 & wrong~items = 0 then self~bad(wrong, "claims", "is empty: say at least one claim")
  do i = 1 to l~items
    lab = "claims["i"]"; c = l[i]
    if c == .nil then do; self~bad(wrong, lab, "is not an object"); iterate; end
    if \c~isA(.Directory) then do; self~bad(wrong, lab, "is not an object"); iterate; end
    self~known(c, "id says settleAt sayAt accepts", lab, wrong)
    x = .directory~new; x["label"] = lab; x["id"] = self~id(c, "id", lab, wrong)
    x["settleAt"] = self~oneOf(c, "settleAt", self~classes, lab, wrong, "")
    x["sayAt"] = self~oneOf(c, "sayAt", self~classes, lab, wrong, "TESTIMONY")
    x["accepts"] = self~ids(c, "accepts", lab, wrong)
    /* the model would call such a claim SETTLED while it may not be said. Found by tests/judge.py, 29 December 2026 */
    if x["settleAt"] \== "" & x["sayAt"] \== "" then if wordpos(x["settleAt"], self~classes) < wordpos(x["sayAt"], self~classes) then self~bad(wrong, lab".settleAt", "is weaker than sayAt (" || x["sayAt"] || "): what settles a claim must be strong enough to say it")
    t = self~text(c, "says", lab, wrong, 500)
    spec["claims"]~append(x)
  end
  spec["evidence"] = self~pieces(g, "evidence", wrong)
  if what == "revise" then do
    spec["then"] = self~pieces(g, "then", wrong)
    spec["withdraw"] = self~ids(g, "withdraw", "request", wrong)
    if spec["then"]~items = 0 & spec["withdraw"]~items = 0 & g["then"] == .nil & g["withdraw"] == .nil then self~bad(wrong, "then", "is missing: revise needs new evidence in then, or ids in withdraw")
  end
  spec["decisions"] = .array~new
  l = self~list(g, "decisions", wrong, self~maxDecisions)
  do i = 1 to l~items
    lab = "decisions["i"]"; c = l[i]
    if c == .nil then do; self~bad(wrong, lab, "is not an object"); iterate; end
    if \c~isA(.Directory) then do; self~bad(wrong, lab, "is not an object"); iterate; end
    self~known(c, "id says restsOn needsSettled", lab, wrong)
    x = .directory~new; x["label"] = lab; x["id"] = self~id(c, "id", lab, wrong)
    x["restsOn"] = self~ids(c, "restsOn", lab, wrong); x["needsSettled"] = self~ids(c, "needsSettled", lab, wrong)
    if x["restsOn"]~items = 0 then self~bad(wrong, lab".restsOn", "is missing: name the claims or decisions that this decision rests on")
    t = self~text(c, "says", lab, wrong, 500)
    spec["decisions"]~append(x)
  end
  return spec

::method pieces class private
  use strict arg g, name, wrong
  out = .array~new
  l = self~list(g, name, wrong, self~maxEvidence)
  do i = 1 to l~items
    lab = name"["i"]"; c = l[i]
    if c == .nil then do; self~bad(wrong, lab, "is not an object"); iterate; end
    if \c~isA(.Directory) then do; self~bad(wrong, lab, "is not an object"); iterate; end
    self~known(c, "id claim kind class source binds undercuts note", lab, wrong)
    x = .directory~new; x["label"] = lab; x["id"] = self~id(c, "id", lab, wrong)
    x["claim"] = self~id(c, "claim", lab, wrong)
    x["kind"] = self~oneOf(c, "kind", self~kinds, lab, wrong, "MISSING")
    x["class"] = self~oneOf(c, "class", self~classes, lab, wrong, "MISSING")
    x["source"] = self~text(c, "source", lab, wrong, 200); if x["source"] == "" then x["source"] = "id:" || x["id"]
    b = c["binds"]; x["binds"] = "GENERAL"
    if b \== .nil then do
      ok = self~isText(b); if ok then ok = (b \== "" & b~length <= 64 & b~verify(self~idLetters) = 0)
      if ok then x["binds"] = b; else self~bad(wrong, lab".binds", "has 1 to 64 letters, digits, dots, hyphens or underscores")
    end
    x["undercuts"] = ""; if c["undercuts"] \== .nil then x["undercuts"] = self~id(c, "undercuts", lab, wrong)
    t = self~text(c, "note", lab, wrong, 500)
    out~append(x)
  end
  return out

/* the evidence after a revision: what was there, less what was taken back, and what is new */
::method after class private
  use strict arg spec, wrong
  out = .array~new; gone = spec["withdraw"]; found = .array~new
  do e over spec["evidence"]
    if gone~hasItem(e["id"]) then found~append(e["id"]); else out~append(e)
  end
  do i = 1 to gone~items
    if \found~hasItem(gone[i]) then self~bad(wrong, "withdraw["i"]", "there is no evidence" gone[i])
  end
  do e over spec["then"]; out~append(e); end
  if out~items > self~maxEvidence then self~bad(wrong, "then", "there would be" out~items "pieces of evidence; the limit is" self~maxEvidence)
  return out

/* what one part says about another */
::method check class private
  use strict arg spec, evs, wrong
  seen = .directory~new; claims = .directory~new; decs = .directory~new
  do c over spec["claims"]
    if c["id"] == "" then iterate
    u = c["id"]~upper
    if seen~hasIndex(u) then self~bad(wrong, c["label"]".id", "this id is there already:" c["id"]); else do; seen[u] = 1; claims[c["id"]] = c; end
  end
  do c over spec["decisions"]
    if c["id"] == "" then iterate
    u = c["id"]~upper
    if seen~hasIndex(u) then self~bad(wrong, c["label"]".id", "this id is there already:" c["id"]); else do; seen[u] = 1; decs[c["id"]] = c; end
  end
  byId = .directory~new; eseen = .directory~new; per = .directory~new
  do e over evs
    if e["id"] == "" then iterate
    u = e["id"]~upper
    if eseen~hasIndex(u) then self~bad(wrong, e["label"]".id", "this id is there already:" e["id"]); else do; eseen[u] = 1; byId[e["id"]] = e; end
  end
  do e over evs
    if e["claim"] \== "" then do
      if \claims~hasIndex(e["claim"]) then self~bad(wrong, e["label"]".claim", "there is no claim" e["claim"])
      else do
        if \per~hasIndex(e["claim"]) then per[e["claim"]] = 0
        per[e["claim"]] = per[e["claim"]] + 1
        if per[e["claim"]] = self~maxPerClaim + 1 then self~bad(wrong, e["label"]".claim", "claim" e["claim"] "has more than" self~maxPerClaim "pieces of evidence")
      end
    end
    if e["kind"] == "UNDERCUT" then do
      t = e["undercuts"]
      if t == "" then do; if \self~said(wrong, e["label"]".undercuts") then self~bad(wrong, e["label"]".undercuts", "is missing: UNDERCUT names the evidence whose step to the claim it attacks"); end
      else if t == e["id"] then self~bad(wrong, e["label"]".undercuts", "evidence cannot undercut itself")
      else if \byId~hasIndex(t) then self~bad(wrong, e["label"]".undercuts", "there is no evidence" t)
      else if byId[t]["claim"] \== e["claim"] then self~bad(wrong, e["label"]".undercuts", "evidence" t "is for another claim:" byId[t]["claim"])
    end
    else if e["undercuts"] \== "" then self~bad(wrong, e["label"]".undercuts", "only evidence of kind UNDERCUT has undercuts")
  end
  do d over spec["decisions"]
    do i = 1 to d["restsOn"]~items
      on = d["restsOn"][i]
      if \claims~hasIndex(on) & \decs~hasIndex(on) then self~bad(wrong, d["label"]".restsOn["i"]", "there is no claim or decision" on)
    end
    do i = 1 to d["needsSettled"]~items
      on = d["needsSettled"][i]
      if \d["restsOn"]~hasItem(on) then self~bad(wrong, d["label"]".needsSettled["i"]", on "is not in restsOn of this decision")
      else if \claims~hasIndex(on) then self~bad(wrong, d["label"]".needsSettled["i"]", "only a claim can be settled, and" on "is a decision")
      else if claims[on]["settleAt"] == "" then self~bad(wrong, d["label"]".needsSettled["i"]", "claim" on "has no settleAt, so nothing can settle it")
    end
  end
  return 0

::method said class private
  use strict arg wrong, field
  do w over wrong; if w["field"] == field then return .true; end
  return .false

/* ------------------------------------------------------------------ the answer */

::method prop class private
  use strict arg c, evs, extraKind = "", extraClass = ""
  if c["accepts"]~items = 0 then p = .Proposition~new(c["id"], "", c["settleAt"], c["sayAt"])
  else p = .Proposition~new(c["id"], "", c["settleAt"], c["sayAt"], c["accepts"])
  do e over evs
    p~addGround(.Ground~new(e["id"], e["kind"], .EvidenceClass~of(e["class"]), e["source"], c["id"], e["undercuts"], e["binds"], ""))
  end
  if extraKind \== "" then p~addGround(.Ground~new("+", extraKind, .EvidenceClass~of(extraClass), "+", c["id"], "", "GENERAL", ""))
  return p

::method className class private
  use strict arg tier
  if tier < 1 then return ""
  return self~classes~word(tier)

::method compute class private
  use strict arg spec, evs, wrong
  comb = .EvidenceCombiner~new; net = .ThoughtNetwork~new(comb); j = .BeliefJournal~new(net)
  per = .directory~new; cspec = .directory~new; cids = .array~new
  do c over spec["claims"]; per[c["id"]] = .array~new; cspec[c["id"]] = c; cids~append(c["id"]); end
  do e over evs; per[e["claim"]]~append(e); end
  cids~sort
  out = .directory~new; out["counts"] = 0; out["combiner"] = ""
  cl = .array~new; weak = .directory~new; state = .directory~new
  classList = self~classes~makeArray(" ")
  do id over cids
    c = cspec[id]; mine = per[id]
    p = self~prop(c, mine); net~add(p)
    d = comb~evaluate(p)
    if d["status"] == "INVALID" then do
      why = "the evidence of this claim does not hold together"
      do n over d["validationNotes"]; if n~pos("CYCLIC_UNDERCUT") > 0 then why = "the UNDERCUT evidence of this claim goes in a circle"; end
      self~bad(wrong, c["label"], why); iterate
    end
    out["combiner"] = d["derivationVersion"]
    a = .directory~new; a["id"] = id; a["status"] = d["status"]
    a["maySay"] = .RulesSay~bool(d["assertible"]); a["settled"] = .RulesSay~bool(d["settled"])
    holds = "OPEN"; if d["assertible"] then do; if d["stance"] == "PRO" then holds = "TRUE"; else if d["stance"] == "CONTRA" then holds = "FALSE"; end
    a["holds"] = holds; a["inWords"] = .GroundsWords~means(d["status"])
    if d["supportTier"] > 0 then a["strongestFor"] = self~className(d["supportTier"])
    if d["rebutTier"] > 0 then a["strongestAgainst"] = self~className(d["rebutTier"])
    if d["status"] \== "UNDETERMINED" then out["counts"] = 1
    /* each piece of evidence, with what became of it */
    el = .array~new; eids = .array~new; byId = .directory~new
    do e over mine; eids~append(e["id"]); byId[e["id"]] = e; end
    eids~sort
    do eid over eids
      x = .directory~new; x["id"] = eid; e = byId[eid]
      select
        when d["duplicates"]~hasItem(eid) then do; x["state"] = "DUPLICATE"; x["why"] = "the same source for the same claim in the same direction counts once"; end
        when d["ineligible"]~hasItem(eid) then do; x["state"] = "INELIGIBLE"; x["why"] = "it binds" e["binds"] || ", and the claim does not accept" e["binds"]; end
        when d["defeated"]~hasItem(eid) then do; x["state"] = "DEFEATED"; x["why"] = "evidence of a higher class undercuts it"; end
        when d["disputedGrounds"]~hasItem(eid) then do; x["state"] = "DISPUTED"; x["why"] = "evidence of the same class undercuts it, or what undercuts it is itself in dispute"; end
        otherwise x["state"] = "LIVE"
      end
      el~append(x)
    end
    a["evidence"] = el
    /* what would change it: one new piece of evidence from a new source, tried class by class */
    wc = .array~new; okAt = .directory~new; setAt = .directory~new
    if mine~items < self~maxPerClaim then do kind over .array~of("SUPPORT", "REBUT")
      last = d["status"]
      do cls over classList
        s = comb~evaluate(self~prop(c, mine, kind, cls))
        if kind == "REBUT" then do; okAt[cls] = (s["stance"] == "PRO" & s["assertible"]); setAt[cls] = s["settled"]; end
        if s["status"] \== last then do
          last = s["status"]
          if s["status"] \== d["status"] then do
            x = .directory~new; x["add"] = kind; x["class"] = cls; x["gives"] = s["status"]; wc~append(x)
          end
        end
      end
    end
    a["wouldChange"] = wc
    w = .directory~new; w["ok"] = okAt; w["settled"] = setAt; weak[id] = w
    state[id] = a; cl~append(a)
  end
  out["claims"] = cl
  if wrong~items > 0 then return out
  /* decisions: the journal of Reasoned Thought says whether each still stands */
  dspec = .directory~new; dids = .array~new
  do x over spec["decisions"]; dspec[x["id"]] = x; dids~append(x["id"]); j~decision(x["id"], ""); end
  do x over spec["decisions"]
    do on over x["restsOn"]
      mode = "assertible"; if x["needsSettled"]~hasItem(on) then mode = "settled"
      j~restsOn(x["id"], on, mode)
    end
  end
  dids~sort; dl = .array~new
  do id over dids
    x = dspec[id]; s = j~status(id)
    a = .directory~new; a["id"] = id
    ons = x["restsOn"]~copy; ons~sort
    if s["ok"] == .true then do
      a["status"] = "STANDS"; a["inWords"] = .GroundsWords~means("STANDS")
      need = .directory~new; self~under(id, dspec, need, .set~new)
      fi = .array~new; names = need~allIndexes~sort
      do cid over names
        t = weak[cid]["ok"]; if need[cid] == "settled" then t = weak[cid]["settled"]
        do cls over classList
          if \t~hasIndex(cls) then leave
          if t[cls] \== .true then do
            f = .directory~new; f["claim"] = cid; f["add"] = "REBUT"; f["class"] = cls; fi~append(f); leave
          end
        end
      end
      a["fallsIf"] = fi
    end
    else do
      a["status"] = "FALLS"; a["inWords"] = .GroundsWords~means("FALLS")
      be = .array~new
      do on over ons
        b = .directory~new; b["on"] = on
        if dspec~hasIndex(on) then do
          if self~reaches(on, id, dspec, .set~new) then b["why"] = "CYCLE: these decisions rest on each other, so none of them stands"
          else if j~status(on)["ok"] \== .true then b["why"] = "that decision falls"
          else iterate
        end
        else do
          st = state[on]
          if x["needsSettled"]~hasItem(on) then do
            if st["status"] == "SETTLED" then iterate
            b["why"] = "the claim is" st["status"] || ", and this decision needs it SETTLED"
          end
          else do
            if st["holds"] == "TRUE" then iterate
            b["why"] = "the claim is" st["status"]
          end
        end
        be~append(b)
      end
      a["because"] = be
    end
    dl~append(a)
  end
  out["decisions"] = dl
  if dl~items > 0 then out["counts"] = 1
  return out

/* every claim under a decision, with what the decision needs of it */
::method under class private
  use strict arg id, dspec, need, seen
  if seen~hasItem(id) then return 0
  seen~put(id); x = dspec[id]
  do on over x["restsOn"]
    if dspec~hasIndex(on) then self~under(on, dspec, need, seen)
    else if x["needsSettled"]~hasItem(on) then need[on] = "settled"
    else if \need~hasIndex(on) then need[on] = "assertible"
  end
  return 0

::method reaches class private
  use strict arg from, to, dspec, seen
  if from == to then return .true
  if seen~hasItem(from) then return .false
  seen~put(from)
  do on over dspec[from]["restsOn"]
    if dspec~hasIndex(on) then if self~reaches(on, to, dspec, seen) then return .true
  end
  return .false

/* what moved between the first state and the second */
::method changes class private
  use strict arg d, first, last
  was = .directory~new; do c over first["claims"]; was[c["id"]] = c; end
  moved = .array~new
  do c over last["claims"]
    b = was[c["id"]]
    if b["status"] \== c["status"] then do
      x = .directory~new; x["id"] = c["id"]; x["from"] = b["status"]; x["to"] = c["status"]; moved~append(x)
    end
  end
  wasD = .directory~new; do c over first["decisions"]; wasD[c["id"]] = c["status"]; end
  fell = .array~new; again = .array~new
  do c over last["decisions"]
    if wasD[c["id"]] == "STANDS" & c["status"] == "FALLS" then fell~append(c["id"])
    if wasD[c["id"]] == "FALLS" & c["status"] == "STANDS" then again~append(c["id"])
  end
  d["moved"] = moved; d["fell"] = fell; d["standAgain"] = again
  return 0
