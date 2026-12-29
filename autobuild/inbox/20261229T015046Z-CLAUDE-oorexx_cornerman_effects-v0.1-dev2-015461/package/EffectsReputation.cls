/* EffectsReputation.cls -- what a planned action risks, where and why. Model: Reputation Effect v0.2, by ChatGPT, not changed.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. */
::options digits 20
::requires "EffectsForm.cls"
::requires "EffectsWords.cls"
::requires "ReputationEffect.cls"
::requires "RulesSay.cls"
::class EffectsReputation public
::constant module_version "0.1-dev2"
::constant module_lastChanged "2026-12-28"
::method model class
  return .ReputationEffectBuild~API_VERSION
::method ask class
  use strict arg f, g, now
  if \f~names(g, "", "action communication context regions related") then return .nil
  W = .EffectsWords; act = .nil; none = .directory~new; judged = .false; cat = .ReputationGeographyCatalog~new; known = .directory~new; parentOf = .directory~new
  list = f~list(g, "", "regions", 300)
  do i = 1 to list~items; e = list[i]; at = "regions["i"]"; if \f~names(e, at, "id within") then iterate; id = f~code(e, at, "id", "", .true)~upper; up = f~code(e, at, "within")~upper; if id == "" then iterate; if known~hasIndex(id) then x = f~bad(at".id", "is there twice:" id); known[id] = .true; parentOf[id] = up; end
  do id over parentOf~allIndexes~sort; up = parentOf[id]; if up \== "" then if \known~hasIndex(up) then do; known[up] = .true; x = cat~add(.ReputationGeography~new(up)); end; x = cat~add(.ReputationGeography~new(id, "TERRITORY", up)); end
  /* the action */
  a = g["action"]; if a == .nil then a = none; if \f~names(a, "action", "actor kind at reach target regions audiences themes behaviours connected") then return .nil
  actor = f~code(a, "action", "actor", "", .true)~upper; kind = f~code(a, "action", "kind", "PUBLICATION"); at_ = f~moment(a, "action", "at", now); reach = f~word(a, "action", "reach", W~list("reach"), "NORMAL"); target = f~code(a, "action", "target")~upper
  if actor == "" then actor = "X"; act = .ReputationActionSurface~new("Q", actor, kind, at_, reach, target)
  regions = f~codes(a, "action", "regions", 50, .true); do r over regions; x = act~addGeography(r); x = self~region(cat, known, r); end
  audiences = f~codes(a, "action", "audiences", 50); do r over audiences; x = act~addAudience(r); end
  themes = f~codes(a, "action", "themes", 50); do r over themes; x = act~addConcept(r); end
  behaviours = f~codes(a, "action", "behaviours", 20); do r over behaviours; x = act~addBehaviorClass(r); end
  connected = .array~new; list = f~list(a, "action", "connected", 50)
  do i = 1 to list~items; e = list[i]; at = "action.connected["i"]"; if \f~names(e, at, "kind id strength") then iterate; k = f~code(e, at, "kind", "", .true)~upper; id = f~code(e, at, "id", "", .true)~upper; x = act~addAssociation(k, id, f~number(e, at, "strength", 0, 100, 100)); connected~append(k"/"id); end
  /* the reply to somebody, when there is one */
  c = g["communication"]
  if c \== .nil then if f~names(c, "communication", "failures acts") then do
    s = .ReputationCommunicationSurface~new("Q"); list = f~list(c, "communication", "failures", 50); seen = .directory~new
    do i = 1 to list~items; e = list[i]; at = "communication.failures["i"]"; if \f~names(e, at, "id kind route open severity") then iterate; id = f~code(e, at, "id", "", .true); x = f~fresh(seen, id, at".id")
      state = "CLOSED"; if f~flag(e, at, "open", .true) == 1 then state = "OPEN"; x = s~addFailure(.ReputationCommunicationFailure~new(id, f~code(e, at, "kind", "OTHER"), f~code(e, at, "route"), state, f~number(e, at, "severity", 0, 100, 70))); end
    list = f~list(c, "communication", "acts", 50, .true)
    do i = 1 to list~items; e = list[i]; at = "communication.acts["i"]"; if \f~names(e, at, "act route") then iterate; w_ = f~word(e, at, "act", W~list("act"), "", .true); if w_ == "" then iterate; judged = .true
      route = f~code(e, at, "route"); if route \== "" & w_ \== "REDIRECT" then x = f~bad(at".route", "belongs to a REDIRECT only"); if w_ == "REDIRECT" & route == "" then x = f~bad(at".route", "is needed: where the recipient is sent")
      if w_ == "STOP_SELLING" then x = s~addAct("DECLARED_INTENT", "", "STOP_SELLING"); else x = s~addAct(W~model("act", w_), route); end
    x = s~seal; x = act~setCommunicationSurface(s); end
  x = act~seal
  /* what is known about the world */
  c = g["context"]; if c == .nil then c = none; if \f~names(c, "context", "refreshed covers events norms competitors") then return .nil
  /* the examples say NOW, so that they can be sent as they are */
  if c["refreshed"] \== .nil then if c["refreshed"]~string == "NOW" then do; k = .directory~new; do n over c~allIndexes; k[n] = c[n]; end; k["refreshed"] = now; c = k; end
  fresh = f~moment(c, "context", "refreshed", "", .true); if fresh == .nil then fresh = .DateTime~new(2000, 1, 1); else if fresh > .EffectsForm~momentOf(now) then x = f~bad("context.refreshed", "lies in the future")
  snap = .ReputationSnapshot~new("Q", fresh, fresh); covers = f~codes(c, "context", "covers", 300, .true); do r over covers; x = snap~addCoverageGeography(r); x = self~region(cat, known, r); end
  met = .directory~new; list = f~list(c, "context", "events", 50); seen = .directory~new
  do i = 1 to list~items
    e = list[i]; at = "context.events["i"]"; if \f~names(e, at, "id kind happened severity harm sector about themes where") then iterate; judged = .true
    id = f~code(e, at, "id", "", .true); x = f~fresh(seen, id, at".id"); when_ = f~moment(e, at, "happened", "", .true); if when_ == .nil then when_ = fresh; if id == "" then id = "e"i
    sector = f~code(e, at, "sector")~upper; if e["severity"] == .nil then x = f~bad(at".severity", "is needed: 0 to 100")
    ev = .ReputationEvent~new(id, f~code(e, at, "kind", "OTHER"), "", when_, when_, f~number(e, at, "severity", 0, 100, 50), f~word(e, at, "harm", W~list("harm"), "NONE", .true), sector); if sector \== "" then met["C SECTOR/"sector] = .true
    l2 = f~list(e, at, "about", 30); do j = 1 to l2~items; y = l2[j]; a2 = at".about["j"]"; if \f~names(y, a2, "kind id strength") then iterate; k = f~code(y, a2, "kind", "", .true)~upper; n = f~code(y, a2, "id", "", .true)~upper; x = ev~addSubject(k, n, f~number(y, a2, "strength", 0, 100, 100)); met["C" k"/"n] = .true; if k == "ACTOR" then met["T" n] = .true; end
    do t over f~codes(e, at, "themes", 50); x = ev~addConcept(t); met["H" t] = .true; end
    l2 = f~list(e, at, "where", 50, .true); do j = 1 to l2~items; y = l2[j]; a2 = at".where["j"]"; if \f~names(y, a2, "region audience attention spreads until") then iterate; r = f~code(y, a2, "region", "", .true)~upper; if r == "" then iterate; x = self~region(cat, known, r)
      if y["attention"] == .nil then x = f~bad(a2".attention", "is needed: 0 to 100, how much people there care about it"); u = f~moment(y, a2, "until"); w_ = f~code(y, a2, "audience")~upper; if w_ == "" then do; w_ = "*"; met["A *"] = .true; end; else met["A" w_] = .true
      x = ev~addGeographicEffect(.ReputationGeographicEffect~new(id, r, w_, f~number(y, a2, "attention", 0, 100, 50), "ADVERSE", 100, when_, u, f~word(y, a2, "spreads", W~list("spread"), "DESCENDANTS"))); end
    x = ev~seal; x = snap~addEvent(ev)
  end
  list = f~list(c, "context", "norms", 50)
  do i = 1 to list~items; e = list[i]; at = "context.norms["i"]"; if \f~names(e, at, "behaviour region audience expected accepted") then iterate; judged = .true; b = f~code(e, at, "behaviour", "", .true)~upper; r = f~code(e, at, "region", "", .true)~upper; w_ = f~code(e, at, "audience")~upper; if w_ == "" then w_ = "*"
    do n over .array~of("expected", "accepted"); if e[n] == .nil then x = f~bad(at"."n, "is needed: 0 to 100"); end; if r \== "" then x = self~region(cat, known, r)
    met["B" b] = .true; if w_ == "*" then met["A *"] = .true; else met["A" w_] = .true; x = snap~addBrandNorm(.ReputationBrandNorm~new("n"i, actor, r, w_, b, f~number(e, at, "expected", 0, 100, 50), f~number(e, at, "accepted", 0, 100, 50))); end
  norms = list~items
  /* without any norm for a joke about a competitor the model stops with an error (its line 1503). This one says nothing: every norm of the caller goes before it */
  x = snap~addBrandNorm(.ReputationBrandNorm~new("none", actor, "*", "*", "COMPETITIVE_MOCKERY", 0, 100))
  do t over f~codes(c, "context", "competitors", 50); x = snap~addRelationship(.ReputationRelationship~new("c"t, actor, "COMPETITOR", t)); met["K" t] = .true; end
  x = snap~seal
  graph = .ReputationConceptGraph~new; list = f~list(g, "", "related", 300); linked = .directory~new
  do i = 1 to list~items; y = list[i]; at = "related["i"]"; if \y~isA(.Array) then do; x = f~bad(at, 'must be a pair such as ["DOOR","CABIN"]'); iterate; end; if y~items \= 2 then do; x = f~bad(at, 'must be a pair such as ["DOOR","CABIN"]'); iterate; end
    p = f~codeOf(y[1], at"[1]")~upper; q = f~codeOf(y[2], at"[2]")~upper; if p \== "" & q \== "" then do; x = graph~link(p, q); linked[p] = .true; linked[q] = .true; end; end
  if \f~ok then return .nil
  r = .ReputationEngine~new~evaluate(act, snap, cat, graph); if \r~ok then return f~bad("action", "the model refused it:" r~code)
  v = r~value; d = .directory~new; d["modelStatus"] = v~overallDisposition; d["status"] = v~overallDisposition; places = .array~new
  do z over v~geographicDecisions
    p = .directory~new; p["region"] = z~geographyId; p["status"] = z~disposition; l2 = .array~new
    do n over z~items; q = .directory~new; q["code"] = n~code; q["side"] = n~itemKind; q["severity"] = .RulesNumber~new(n~severity); if n~eventId \== "" then q["event"] = n~eventId; q["inWords"] = W~means("finding", n~code); q["detail"] = n~detail; l2~append(q); end
    p["findings"] = l2; if \judged & p["status"] == "CLEAR" then p["status"] = "NOT_ASSESSED"; p["inWords"] = W~means("status", p["status"]); places~append(p)
  end
  if \judged & d["status"] == "CLEAR" then d["status"] = "NOT_ASSESSED"
  /* regions that differ hide how bad the worst one is */
  order = "NOT_ASSESSED CLEAR WARN REVIEW HOLD HOLD_REFRESH_REQUIRED"; worst = 1; do p over places; worst = max(worst, wordpos(p["status"], order)); end; d["worst"] = order~word(worst)
  d["regions"] = places; nothing = .array~new
  do t over themes; if \met~hasIndex("H" t) & \linked~hasIndex(t) then nothing~append("action.themes" t); end
  do t over connected; if \met~hasIndex("C" t) then nothing~append("action.connected" t); end
  if \met~hasIndex("A *") & met~items > 0 then do t over audiences; if \met~hasIndex("A" t) then nothing~append("action.audiences" t); end
  if target \== "" then if \met~hasIndex("T" target) then nothing~append("action.target" target)
  do t over behaviours; if \met~hasIndex("B" t) then nothing~append("action.behaviours" t); end
  d["matchedNothing"] = nothing; notSaid = .array~new; if g["communication"] == .nil then notSaid~append("communication"); if snap~events~items = 0 then notSaid~append("context.events"); if norms = 0 then notSaid~append("context.norms"); if audiences~items = 0 then notSaid~append("action.audiences"); d["notSaid"] = notSaid; return d
::method region class private
  use strict arg cat, known, r
  if \known~hasIndex(r) then do; known[r] = .true; x = cat~add(.ReputationGeography~new(r)); end; return .true
