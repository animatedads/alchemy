/* GroundsDoor.cls -- what is held to be true, on what evidence, and which decisions stand on it. Text in, status and text out. Nothing is kept.
 *  The model is oorexx_reasoned_thought v0.2-dev7, unchanged: object model and journal by Claude (Opus 4.8), combiner by ChatGPT,
 *  one line of dev7 (settled needs assertible) by Claude (Fable 5.2).
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. */
::requires "ReasonedThought.cls"
::requires "EvidenceCombiner.cls"
::requires "BeliefJournal.cls"
::requires "ProofOfAnalysis.cls"
::requires "GroundsWords.cls"
::requires "RulesSay.cls"
::requires "RulesText.cls"
::requires "RulesDigest.cls"
::class GroundsDoor public
::constant module_version "0.1-dev12"
::constant module_lastChanged "2026-12-29"
::constant questions "weigh revise compare"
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
  if what == "compare" then do
    self~check(spec, spec["a"], wrong); self~check(spec, spec["b"], wrong, .true); self~plain(spec, wrong)
    first = .nil; last = .nil
    if wrong~items = 0 then first = self~compute(spec, spec["a"], wrong, "a.")
    if wrong~items = 0 then last = self~compute(spec, spec["b"], wrong, "b.")
    if wrong~items > 0 then do
      d = .directory~new; d["status"] = "INVALID"; d["invalid"] = wrong
      return self~answer(422, d)
    end
    d = .directory~new; d["status"] = "DONE"; d["question"] = what
    self~parted(d, spec, first, last)
    return self~finish(d, what, first["combiner"], 1)
  end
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
    x = self~still(spec["then"], first["claims"], last["claims"]); if x~items > 0 then d["noEffect"] = x
    n = .directory~new; n["claims"] = last["claims"]; n["decisions"] = last["decisions"]; d["now"] = n
  end
  return self~finish(d, what, first["combiner"], counts)
notJson:
  return self~refuse(400, "INVALID_ARGUMENT", "the body is not JSON")
/* Anything that stops here is a fault here or in the model, and never an answer */
stopped:
  c = condition("O")
  o = self~refuse(500, "INTERNAL", "this question could not be answered; that is a fault here, not in the question")
  o["fault"] = self~faultOf(c)
  return o

/* the new pieces after which their claim is as it was, and why. From round 2 of the long trial, 31 December 2026: a letter was kept as
   TESTIMONY against a record, nothing moved, nothing was said, and the agent answered that every decision stands */
::method still class
  use strict arg pieces, before, after
  out = .array~new; was = .directory~new; now = .directory~new
  do c over before; was[c["id"]~string] = c; end
  do c over after; now[c["id"]~string] = c; end
  do e over pieces
    if \e~isA(.Directory) then iterate
    if e["id"] == .nil | e["claim"] == .nil | e["kind"] == .nil | e["class"] == .nil then iterate
    id = e["id"]~string; cid = e["claim"]~string; kind = e["kind"]~string; cls = e["class"]~string
    if \was~hasIndex(cid) | \now~hasIndex(cid) then iterate
    b = was[cid]; a = now[cid]
    if b["status"] \== a["status"] then iterate
    why = ""
    do p over a["evidence"]; if p["id"] == id then if p["state"] \== "LIVE" then why = "it is" p["state"] || ":" p["why"]; end
    other = ""; if kind == "REBUT" then other = a["strongestFor"]; else if kind == "SUPPORT" then other = a["strongestAgainst"]
    if other == .nil then other = ""
    if why == "" & other \== "" then if wordpos(cls, self~classes) < wordpos(other, self~classes) then do
      if kind == "REBUT" then why = "it is of class" cls || ", and" other "evidence speaks for the claim: a REBUT moves a claim only when it is of the same class as the strongest support, or higher"
      else why = "it is of class" cls || ", and" other "evidence speaks against the claim: a SUPPORT moves a claim only when it is of the same class as the strongest evidence against, or higher"
    end
    if why == "" then why = "the claim had this status already:" a["status"]
    x = .directory~new; x["id"] = id; x["claim"] = cid; x["why"] = why
    x["check"] = "The class is the one you sent, and nothing here changes it. A dated written message is DOCUMENTARY; what somebody said is TESTIMONY."
    out~append(x)
  end
  return out

/* what every answer says at its end */
::method finish class private
  use strict arg d, what, combiner, counts
  d["noLikelihood"] = "No likelihood is worked out. A status says what the evidence that was given allows, by its class. It is not a chance that the claim is true."
  d["classesAsGiven"] = "The class of each piece of evidence is the one that was sent. Nothing here checks a source."
  m = .directory~new; m["name"] = "oorexx_reasoned_thought v0.2-dev7"; m["by"] = "Claude (Opus 4.8) and ChatGPT"; m["combiner"] = combiner; m["door"] = self~module_version
  d["model"] = m
  /* a short name for this answer. Nothing is kept here; the same content gives the same, in any order */
  d["mark"] = "G-" || .RulesDigest~of(what || "0A"x || .RulesSay~json(d))~left(24)~upper
  o = self~answer(200, d); o["counts"] = counts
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
  if what~words \= 1 then return self~refuse(404, "NOT_FOUND", self~addresses)
  if wordpos(what, self~questions) = 0 then return self~refuse(404, "NOT_FOUND", self~addresses)
  if verb \== "POST" then return self~refuse(405, "INVALID_ARGUMENT", "use POST")
  return self~ask(now, what, body)

::method addresses class
  return "there are /api/grounds/weigh, /revise, /compare, /matter, /matters, /policy and /words, and for changes /api/groundwork/keep, /add, /forget and /policy_put"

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
  use strict arg o, name, label, wrong, hint = ""
  out = .array~new; v = o[name]
  if v == .nil then return out
  if \v~isA(.Array) then do; self~bad(wrong, label"."name, ("is not a list." hint)~strip); return out; end
  do i = 1 to v~items
    x = v[i]; ok = self~isText(x)
    if ok then ok = (x \== "" & x~length <= 64 & x~verify(self~idLetters) = 0)
    if \ok then self~bad(wrong, label"."name"["i"]", ("has 1 to 64 letters, digits, dots, hyphens or underscores, and no blanks." hint)~strip)
    else if out~hasItem(x) then self~bad(wrong, label"."name"["i"]", "is there twice:" x)
    else out~append(x)
  end
  return out

::method parse class private
  use strict arg g, wrong, what
  allowed = "claims evidence decisions"; if what == "revise" then allowed = allowed "then withdraw"
  if what == "compare" then allowed = "claims decisions a b objections"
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
    x["accepts"] = self~ids(c, "accepts", lab, wrong, 'It is a list of short names of bindings, such as ["INVOICE"], and is left out unless evidence has binds. The claim in words goes in says.')
    /* the model would call such a claim SETTLED while it may not be said. Found by tests/judge.py, 29 December 2026 */
    if x["settleAt"] \== "" & x["sayAt"] \== "" then if wordpos(x["settleAt"], self~classes) < wordpos(x["sayAt"], self~classes) then self~bad(wrong, lab".settleAt", "is weaker than sayAt (" || x["sayAt"] || "): what settles a claim must be strong enough to say it")
    t = self~text(c, "says", lab, wrong, 500)
    spec["claims"]~append(x)
  end
  spec["evidence"] = .array~new
  if what == "compare" then do side over .array~of("a", "b")
    spec[side] = .array~new; spec[side"By"] = ""; o = g[side]; ok = (o \== .nil); if ok then ok = o~isA(.Directory)
    if \ok then do; self~bad(wrong, side, "is missing: a and b are the two readings, each an object with evidence"); iterate; end
    self~known(o, "by evidence", side, wrong); t = self~text(o, "by", side, wrong, 100)
    spec[side] = self~pieces(o, "evidence", wrong, side".")
    do e over spec[side]; if e["replaces"]~items > 0 then self~bad(wrong, e["label"]".replaces", "is not for compare: the two readings are compared as they were given"); end
  end
  else spec["evidence"] = self~pieces(g, "evidence", wrong)
  spec["objections"] = .array~new
  if what == "compare" then do
    l = self~list(g, "objections", wrong, 100)
    do i = 1 to l~items
      lab = "objections["i"]"; c = l[i]; ok = (c \== .nil); if ok then ok = c~isA(.Directory)
      if \ok then do; self~bad(wrong, lab, "is not an object"); iterate; end
      self~known(c, "on reason accepted by", lab, wrong)
      x = .directory~new; x["on"] = self~id(c, "on", lab, wrong); t = self~text(c, "reason", lab, wrong, 500); t = self~text(c, "by", lab, wrong, 100)
      v = c["accepted"]; x["accepted"] = .false
      if v \== .nil then do
        if v~class~id == "JSONBoolean" then x["accepted"] = (v == 1); else self~bad(wrong, lab".accepted", "is true or false")
      end
      if x["on"] \== "" then do
        found = .false; do side over .array~of("a", "b"); do e over spec[side]; if e["id"] == x["on"] then found = .true; end; end
        if \found then self~bad(wrong, lab".on", "there is no evidence" x["on"] "in a or in b")
      end
      spec["objections"]~append(x)
    end
  end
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
    x["restsOn"] = self~ids(c, "restsOn", lab, wrong, 'It is a list of ids of claims, such as ["C1"].'); x["needsSettled"] = self~ids(c, "needsSettled", lab, wrong, 'It is a list of ids of claims from restsOn that must be SETTLED, such as ["C1"].')
    if x["restsOn"]~items = 0 then self~bad(wrong, lab".restsOn", "is missing: name the claims or decisions that this decision rests on")
    t = self~text(c, "says", lab, wrong, 500)
    spec["decisions"]~append(x)
  end
  return spec

::method pieces class private
  use strict arg g, name, wrong, side = ""
  out = .array~new
  l = self~list(g, name, wrong, self~maxEvidence)
  do i = 1 to l~items
    lab = side || name"["i"]"; c = l[i]
    if c == .nil then do; self~bad(wrong, lab, "is not an object"); iterate; end
    if \c~isA(.Directory) then do; self~bad(wrong, lab, "is not an object"); iterate; end
    self~known(c, "id claim kind class source binds undercuts replaces note", lab, wrong)
    x = .directory~new; x["label"] = lab; x["id"] = self~id(c, "id", lab, wrong)
    x["claim"] = self~id(c, "claim", lab, wrong)
    x["kind"] = self~oneOf(c, "kind", self~kinds, lab, wrong, "MISSING")
    x["class"] = self~oneOf(c, "class", self~classes, lab, wrong, "MISSING")
    x["source"] = self~text(c, "source", lab, wrong, 200); if x["source"] == "" then x["source"] = "id:" || x["id"]
    b = c["binds"]; x["binds"] = "GENERAL"
    if b \== .nil then do
      ok = self~isText(b); if ok then ok = (b \== "" & b~length <= 64 & b~verify(self~idLetters) = 0)
      if ok then x["binds"] = b; else self~bad(wrong, lab".binds", "is one short name without blanks, such as DELIVERY. Leave it out when the evidence is about the claim as it is said")
    end
    x["undercuts"] = ""; if c["undercuts"] \== .nil then x["undercuts"] = self~id(c, "undercuts", lab, wrong)
    x["replaces"] = self~ids(c, "replaces", lab, wrong, 'It is a list of ids of older pieces of evidence of the same claim, such as ["E2"].')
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
  use strict arg spec, evs, wrong, quiet = .false
  base = wrong; if quiet then base = .array~new   /* the claims and decisions were checked with the first side */
  seen = .directory~new; claims = .directory~new; decs = .directory~new
  do c over spec["claims"]
    if c["id"] == "" then iterate
    u = c["id"]~upper
    if seen~hasIndex(u) then self~bad(base, c["label"]".id", "this id is there already:" c["id"]); else do; seen[u] = 1; claims[c["id"]] = c; end
  end
  do c over spec["decisions"]
    if c["id"] == "" then iterate
    u = c["id"]~upper
    if seen~hasIndex(u) then self~bad(base, c["label"]".id", "this id is there already:" c["id"]); else do; seen[u] = 1; decs[c["id"]] = c; end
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
    /* a newer record in the place of an older one. From the long trial, 31 December 2026: nothing could say it */
    r = e["replaces"]
    if r~items > 0 & e["kind"] == "UNDERCUT" then self~bad(wrong, e["label"]".replaces", "only evidence of kind SUPPORT or REBUT takes the place of other evidence")
    else do i = 1 to r~items
      t = r[i]; lab = e["label"]".replaces["i"]"
      if t == e["id"] then self~bad(wrong, lab, "evidence cannot replace itself")
      else if \byId~hasIndex(t) then self~bad(wrong, lab, "there is no evidence" t)
      else if byId[t]["claim"] \== e["claim"] then self~bad(wrong, lab, "evidence" t "is for another claim:" byId[t]["claim"])
      else if wordpos(byId[t]["class"], self~classes) > wordpos(e["class"], self~classes) & wordpos(e["class"], self~classes) > 0 then self~bad(wrong, lab, "evidence" t "is of a higher class (" || byId[t]["class"] || "): what takes its place must be at least as strong")
    end
  end
  /* replaces in a circle */
  do e over evs
    if e["replaces"]~items = 0 | e["id"] == "" then iterate
    seenR = .set~new; todo = .queue~new; do t over e["replaces"]; todo~queue(t); end; round = .false
    do while todo~items > 0
      t = todo~pull; if t == e["id"] then do; round = .true; leave; end
      if seenR~hasIndex(t) | \byId~hasIndex(t) then iterate
      seenR~put(t); do u over byId[t]["replaces"]; todo~queue(u); end
    end
    if round then if \self~said(wrong, e["label"]".replaces") then self~bad(wrong, e["label"]".replaces", "goes in a circle: a piece cannot replace what replaces it")
  end
  do d over spec["decisions"]
    do i = 1 to d["restsOn"]~items
      on = d["restsOn"][i]
      if \claims~hasIndex(on) & \decs~hasIndex(on) then self~bad(base, d["label"]".restsOn["i"]", "there is no claim or decision" on)
    end
    do i = 1 to d["needsSettled"]~items
      on = d["needsSettled"][i]
      if \d["restsOn"]~hasItem(on) then self~bad(base, d["label"]".needsSettled["i"]", on "is not in restsOn of this decision. needsSettled names claims by their id, and not a class")
      else if \claims~hasIndex(on) then self~bad(base, d["label"]".needsSettled["i"]", "only a claim can be settled, and" on "is a decision")
      else if claims[on]["settleAt"] == "" then self~bad(base, d["label"]".needsSettled["i"]", "claim" on "has no settleAt, so nothing can settle it")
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
  use strict arg spec, evs, wrong, side = ""
  comb = .EvidenceCombiner~new; net = .ThoughtNetwork~new(comb); j = .BeliefJournal~new(net)
  per = .directory~new; cspec = .directory~new; cids = .array~new
  do c over spec["claims"]; per[c["id"]] = .array~new; cspec[c["id"]] = c; cids~append(c["id"]); end
  /* what was replaced leaves the count, and what undercuts it goes with it; both stay in the answer */
  gone = .directory~new; goneOf = .directory~new
  do e over evs; do t over e["replaces"]; if \gone~hasIndex(t) then do; x = .directory~new; x["state"] = "REPLACED"; x["by"] = e["id"]; gone[t] = x; end; end; end
  do e over evs; if e["kind"] == "UNDERCUT" then if gone~hasIndex(e["undercuts"]) & \gone~hasIndex(e["id"]) then do; x = .directory~new; x["state"] = "MOOT"; x["by"] = ""; x["why"] = "the evidence that it undercuts," e["undercuts"] || ", was replaced"; gone[e["id"]] = x; end; end
  do e over evs
    if gone~hasIndex(e["id"]) then do; if \goneOf~hasIndex(e["claim"]) then goneOf[e["claim"]] = .array~new; goneOf[e["claim"]]~append(e["id"]); end
    else per[e["claim"]]~append(e)
  end
  cids~sort
  out = .directory~new; out["counts"] = 0; out["combiner"] = ""; out["raw"] = .directory~new
  cl = .array~new; weak = .directory~new; state = .directory~new
  classList = self~classes~makeArray(" ")
  do id over cids
    c = cspec[id]; mine = per[id]
    p = self~prop(c, mine); net~add(p)
    d = comb~evaluate(p)
    if d["status"] == "INVALID" then do
      why = "the evidence of this claim does not hold together"
      do n over d["validationNotes"]; if n~pos("CYCLIC_UNDERCUT") > 0 then why = "the UNDERCUT evidence of this claim goes in a circle"; end
      self~bad(wrong, side || c["label"], why); iterate
    end
    out["combiner"] = d["derivationVersion"]; out["raw"][id] = d
    a = .directory~new; a["id"] = id; a["status"] = d["status"]
    a["maySay"] = .RulesSay~bool(d["assertible"]); a["settled"] = .RulesSay~bool(d["settled"])
    holds = "OPEN"; if d["assertible"] then do; if d["stance"] == "PRO" then holds = "TRUE"; else if d["stance"] == "CONTRA" then holds = "FALSE"; end
    a["holds"] = holds; a["inWords"] = .GroundsWords~means(d["status"])
    if d["supportTier"] > 0 then a["strongestFor"] = self~className(d["supportTier"])
    if d["rebutTier"] > 0 then a["strongestAgainst"] = self~className(d["rebutTier"])
    if d["status"] \== "UNDETERMINED" then out["counts"] = 1
    /* the caller set the bar so low that a resemblance alone lets the claim be said: say so. From the trial with Claude Haiku 5.5, story GH4 */
    if d["assertible"] & max(d["supportTier"], d["rebutTier"]) = 1 then a["caution"] = "This claim may be said on a resemblance alone, because sayAt is STYLOMETRIC. That is the setting of the request, and not a finding."
    /* a piece in dispute holds the whole claim back, by the rule of the model, even when new evidence came. Say which piece, and what
       the claim would be without it. Found by gold.rex of the long trial, 31 December 2026, before any call to a model */
    if d["status"] == "DISPUTED" & d["disputedGrounds"]~items > 0 then do
      rest = .array~new; outIds = d["disputedGrounds"]
      do e over mine; if \outIds~hasItem(e["id"]) & \outIds~hasItem(e["undercuts"]) then rest~append(e); end
      whole = .true; have = .set~new; do e over rest; have~put(e["id"]); end
      do e over rest; if e["kind"] == "UNDERCUT" then if \have~hasItem(e["undercuts"]) then whole = .false; end
      if whole then do
        s2 = comb~evaluate(self~prop(c, rest))
        if s2["status"] \== "INVALID" & s2["assertible"] == .true then do
          hb = .array~new; do x over outIds; hb~append(x); end; a["heldBackBy"] = hb~sort; a["without"] = s2["status"]
          a["hint"] = "Evidence in dispute holds this claim back, whatever else speaks for it. Without the pieces in heldBackBy the claim would be" s2["status"] || ". If such a piece is no longer relied on, take it back with withdraw."
        end
      end
    end
    /* for and against of the same class, and no piece in dispute: a newer record may be the answer */
    if d["status"] == "DISPUTED" & d["disputedGrounds"]~items = 0 & d["supportTier"] > 0 & d["supportTier"] = d["rebutTier"] then a["ifNewer"] = "If one of these pieces is a newer record of the same matter that takes the place of an older one, send the newer piece with replaces naming the older. The older piece then leaves the count and stays on record."
    /* each piece of evidence, with what became of it */
    el = .array~new; eids = .array~new; byId = .directory~new
    do e over mine; eids~append(e["id"]); byId[e["id"]] = e; end
    rl = .array~new
    if goneOf~hasIndex(id) then do eid over goneOf[id]~sort
      eids~append(eid); if gone[eid]["state"] == "REPLACED" then do; x = .directory~new; x["id"] = eid; x["by"] = gone[eid]["by"]; rl~append(x); end
    end
    if rl~items > 0 then a["replaced"] = rl
    eids~sort
    do eid over eids
      x = .directory~new; x["id"] = eid; e = byId[eid]
      select
        when gone~hasIndex(eid) then do; x["state"] = gone[eid]["state"]; if x["state"] == "REPLACED" then do; x["by"] = gone[eid]["by"]; x["why"] = "a newer piece took its place; it does not count"; end; else x["why"] = gone[eid]["why"]; end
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

/* ------------------------------------------------------------------ two readings */

/* the review compares ids and bindings as numbers when they look like numbers, so here they must not */
::method plain class private
  use strict arg spec, wrong
  do c over spec["claims"]
    if c["id"]~datatype("N") then self~bad(wrong, c["label"]".id", "in compare an id must not be a plain number: put a letter in front")
    do b over c["accepts"]; if b~datatype("N") then self~bad(wrong, c["label"]".accepts", "in compare a binding must not be a plain number"); end
  end
  do c over spec["decisions"]; if c["id"]~datatype("N") then self~bad(wrong, c["label"]".id", "in compare an id must not be a plain number: put a letter in front"); end
  do side over .array~of("a", "b"); do e over spec[side]
    if e["id"]~datatype("N") then self~bad(wrong, e["label"]".id", "in compare an id must not be a plain number: put a letter in front")
    if e["binds"]~datatype("N") then self~bad(wrong, e["label"]".binds", "in compare a binding must not be a plain number")
  end; end
  return 0

::method certificate class private
  use strict arg side, evs, spec, state
  cert = .ProofCertificate~new("compare", side, "1", side)
  do e over evs; cert~addCategorisation(e["id"], e["id"], e["class"], e["binds"], e["kind"], e["claim"], e["undercuts"]); end
  do c over spec["claims"]; cert~addDecision(c["id"], state["raw"][c["id"]]); end
  cert~seal
  return cert

::method index class private
  use strict arg evs
  d = .directory~new; do e over evs; d[e["id"]] = e; end
  return d

::method parted class private
  use strict arg d, spec, first, last
  A = self~index(spec["a"]); B = self~index(spec["b"])
  objs = .array~new
  do o over spec["objections"]
    x = .directory~new; x["on"] = o["on"]; x["reason"] = ""; x["by"] = ""; x["accepted"] = o["accepted"]; objs~append(x)
  end
  /* ProofReview of Reasoned Thought, unchanged, says in what the two readings differ */
  rv = .ProofReview~compare(self~certificate("a", spec["a"], spec, first), self~certificate("b", spec["b"], spec, last), objs)
  kind = rv["classification"]
  cd = .array~new
  do x over rv["categorisationDiffs"]
    id = x["id"]; y = .directory~new; y["id"] = id
    do side over .array~of("a", "b")
      e = A[id]; if side == "b" then e = B[id]
      z = .directory~new; z["class"] = e["class"]; z["binds"] = e["binds"]; y[side] = z
    end
    cd~append(y)
  end
  sd = .array~new
  do x over rv["structuralDiffs"]
    id = x["id"]; y = .directory~new; y["id"] = id
    do side over .array~of("a", "b")
      e = A[id]; if side == "b" then e = B[id]
      z = .directory~new; z["kind"] = e["kind"]; z["claim"] = e["claim"]; if e["undercuts"] \== "" then z["undercuts"] = e["undercuts"]; y[side] = z
    end
    sd~append(y)
  end
  /* the source is not in the review: the door looks at it */
  so = .array~new; ids = A~allIndexes~sort
  do id over ids
    if B~hasIndex(id) then if A[id]["source"] \== B[id]["source"] then so~append(id)
  end
  if so~items > 0 & wordpos(kind, "AGREE CONCLUSION_ONLY CATEGORISATION") > 0 then kind = "STRUCTURE"
  d["differsIn"] = kind; d["inWords"] = .GroundsWords~means(kind)
  d["classedDifferently"] = cd; d["wiredDifferently"] = sd; d["sourcedDifferently"] = so
  d["onlyA"] = rv["missing"]; d["onlyB"] = rv["extra"]
  ob = .directory~new; acc = .array~new; pen = .array~new
  do o over rv["acceptedObjections"]; acc~append(o["on"]); end
  do o over rv["pendingObjections"]; pen~append(o["on"]); end
  ob["accepted"] = acc~sort; ob["pending"] = pen~sort; d["objections"] = ob
  /* every piece that is not the same on both sides */
  diff = .set~new
  do x over cd; diff~put(x["id"]); end
  do x over sd; diff~put(x["id"]); end
  do id over so; diff~put(id); end
  do id over rv["missing"]; diff~put(id); end
  do id over rv["extra"]; diff~put(id); end
  cspec = .directory~new; do c over spec["claims"]; cspec[c["id"]] = c; end
  comb = .EvidenceCombiner~new
  cl = .array~new
  do x over rv["conclusionDiffs"]
    cid = x["id"]; y = .directory~new; y["id"] = cid
    y["a"] = first["raw"][cid]["status"]; y["b"] = last["raw"][cid]["status"]
    want = last["raw"][cid]; turns = .array~new
    cands = diff~makeArray~sort
    do id over cands
      mineIs = .false; if A~hasIndex(id) then mineIs = (A[id]["claim"] == cid)
      theirsIs = .false; if B~hasIndex(id) then theirsIs = (B[id]["claim"] == cid)
      if \mineIs & \theirsIs then iterate
      /* a reads just this piece as b does */
      new = .array~new; have = .set~new
      do e over spec["a"]; if e["claim"] == cid & e["id"] \== id then do; new~append(e); have~put(e["id"]); end; end
      if theirsIs then do; new~append(B[id]); have~put(id); end
      whole = .true
      do e over new; if e["kind"] == "UNDERCUT" then if \have~hasItem(e["undercuts"]) then whole = .false; end
      if \whole then iterate
      s = comb~evaluate(self~prop(cspec[cid], new))
      if s["status"] == want["status"] & s["assertible"] == want["assertible"] & s["settled"] == want["settled"] then turns~append(id)
    end
    y["turnsOn"] = turns; y["together"] = .RulesSay~bool(turns~items = 0)
    cl~append(y)
  end
  d["claims"] = cl
  wasD = .directory~new; do c over first["decisions"]; wasD[c["id"]] = c["status"]; end
  dl = .array~new
  do c over last["decisions"]
    if wasD[c["id"]] \== c["status"] then do; y = .directory~new; y["id"] = c["id"]; y["a"] = wasD[c["id"]]; y["b"] = c["status"]; dl~append(y); end
  end
  d["decisions"] = dl
  d["sameOutcome"] = .RulesSay~bool(cl~items = 0 & dl~items = 0)
  return 0
