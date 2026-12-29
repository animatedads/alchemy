/* EffectsIntervention.cls -- did a measure go along with what was wanted, and with something that must not get worse. Model: Brand Intervention
 *  Effectiveness v0.2, by ChatGPT, not changed. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. */
::options digits 20
::requires "EffectsForm.cls"
::requires "EffectsWords.cls"
::requires "BrandInterventionEffectiveness.cls"
::requires "RulesSay.cls"
::class EffectsIntervention public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2026-12-28"
::method model class
  return .BrandInterventionEffectivenessBuild~API_VERSION
::method ask class
  use strict arg f, g, now
  if \f~names(g, "", "measure group from to with without assignment main mustNotWorsen mayAlsoExplain needs") then return .nil
  c = .directory~new; c["measure"] = f~code(g, "", "measure", "X", .true); c["group"] = f~code(g, "", "group", "X", .true); c["from"] = f~day(g, "", "from", "2000-01-01", .true); c["to"] = f~day(g, "", "to", "2000-01-02", .true); c["how"] = f~word(g, "", "assignment", .EffectsWords~list("assignment"), "OBSERVATIONAL", .true)
  if c["to"] << c["from"] then x = f~bad("to", "lies before from"); if c["to"] >> now~left(10) then x = f~bad("to", "lies in the future")
  c["days"] = self~days(c["from"], c["to"]); do n over .array~of("with", "without"); if g[n] == .nil then x = f~bad(n, "is needed: how many"); c[n] = f~number(g, "", n, 0, 999999999999, 0, .true); end
  t = .BrandInterventionEffectivenessThreshold~new; k = g["needs"]
  if k \== .nil then if f~names(k, "needs", "eligible with without days outcomes percentPoints") then t = .BrandInterventionEffectivenessThreshold~new("CALLER", f~number(k, "needs", "eligible", 1, 1E12, t~minEligible, .true), f~number(k, "needs", "with", 1, 1E12, t~minApplied, .true), f~number(k, "needs", "without", 1, 1E12, t~minNotApplied, .true), 0, 0, f~number(k, "needs", "days", 1, 36600, t~minObservationDays, .true), f~number(k, "needs", "percentPoints", 0, 100, t~minAbsoluteEffectPct), f~number(k, "needs", "outcomes", 1, 1E12, t~minTotalOutcomes, .true))
  if g["main"] == .nil then x = f~bad("main", "is needed: the outcome that the measure is meant to change"); else main = self~outcome(f, g["main"], "main", c, "PRIMARY", 0)
  sides = .array~new; list = f~list(g, "", "mustNotWorsen", 20); do i = 1 to list~items; sides~append(self~outcome(f, list[i], "mustNotWorsen["i"]", c, "GUARDRAIL", i)); end
  conf = f~codes(g, "", "mayAlsoExplain", 20); if \f~ok then return .nil
  e = .BrandInterventionEffectivenessEngine~new; m = e~analyze(main, t)~value; s = .BrandInterventionEffectivenessStudy~new("Q", m); rest = .array~new
  do o over sides; n = e~analyze(o, t)~value; x = s~addGuardrail(n); rest~append(self~told(n)); end; do o over conf; x = s~addConfounder(o); end; x = s~seal
  d = .directory~new; d["status"] = s~status; d["modelStatus"] = s~status; d["main"] = self~told(m); d["mustNotWorsen"] = rest; d["proven"] = .JSONBoolean~false; d["mayAlsoExplain"] = s~confounders
  k = .directory~new; k["eligible"] = .RulesNumber~new(t~minEligible); k["with"] = .RulesNumber~new(t~minApplied); k["without"] = .RulesNumber~new(t~minNotApplied); k["days"] = .RulesNumber~new(t~minObservationDays); k["outcomes"] = .RulesNumber~new(t~minTotalOutcomes); k["percentPoints"] = .RulesNumber~new(t~minAbsoluteEffectPct); d["needs"] = k; d["days"] = .RulesNumber~new(c["days"])
  a = .array~new; if rest~items = 0 then a~append("mustNotWorsen"); d["notSaid"] = a; return d
::method days class private
  use strict arg a, b
  return date("B", b~changeStr("-", ""), "S") - date("B", a~changeStr("-", ""), "S") + 1
::method outcome class private
  use strict arg f, o, at, c, role, i
  if \f~names(o, at, "outcome want with without") then return .nil
  a = f~code(o, at, "outcome", "X", .true); w = f~word(o, at, "want", .EffectsWords~list("want"), "INCREASE", .true); n = .directory~new
  do k over .array~of("with", "without"); if o[k] == .nil then x = f~bad(at"."k, "is needed: how many of them had this outcome"); n[k] = f~number(o, at, k, 0, 999999999999, 0, .true); if n[k] > c[k] then x = f~bad(at"."k, "is more than there are in this part:" c[k]); end
  if \f~ok then return .nil
  z = .BrandInterventionEffectivenessAggregate~new("O"i, c["measure"], a, w, role, c["group"], c["from"], c["to"], c["days"], c["with"] + c["without"], c["with"], n["with"], c["without"], n["without"], 0, c["how"])
  r = z~seal; if \r~ok then return f~bad(at, "the model refused it:" r~code); return z
::method told class private
  use strict arg n
  a = n~aggregate; u = n~uncertainty; d = .directory~new; d["outcome"] = a~outcomeKind; d["want"] = a~desiredDirection; d["status"] = n~status; d["inWords"] = .EffectsWords~means("status", n~status); d["because"] = n~reasons
  d["withPercent"] = self~two(a~appliedOutcomeRate); d["withoutPercent"] = self~two(a~notAppliedOutcomeRate); d["withRange"] = .array~of(self~two(u~appliedLower95), self~two(u~appliedUpper95)); d["withoutRange"] = .array~of(self~two(u~notAppliedLower95), self~two(u~notAppliedUpper95)); return d
::method two class private
  use strict arg v
  return .RulesNumber~new(v~format(, 2) / 1)
