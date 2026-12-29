/* EffectsCustomer.cls -- what a conversation did to the relationship. Model: Brand Interaction Effect v0.6, by ChatGPT, not changed.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. */
::requires "EffectsForm.cls"
::requires "EffectsWords.cls"
::requires "BrandInteractionEffect.cls"
::class EffectsCustomer public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2026-12-28"
::method model class
  return .BrandInteractionBuild~API_VERSION
::method ask class
  use strict arg f, g, now
  if \f~names(g, "", "events") then return .nil
  list = f~list(g, "", "events", 100, .true); seen = .directory~new; notSaid = .array~new; judged = .false; obs = .array~new; W = .EffectsWords; tones = W~list("tone")
  do i = 1 to list~items
    e = list[i]; at = "events["i"]"; if \f~names(e, at, "id kind tone mood turningAway did sells aboutSecurity usedSensitiveToSell usedOtherwiseThanSaid goodService") then iterate
    id = f~code(e, at, "id", "", .true); x = f~fresh(seen, id, at".id"); kind = f~word(e, at, "kind", W~list("kind"), "OTHER", .true); if id == "" then id = "e"i
    o = .BrandInteractionObservation~new(id, id, W~model("kind", kind), id, "", "", .DateTime~new(2000, 1, 1)); mine = kind == "AGENT_REPLY"
    if \mine then do n over .array~of("tone", "did", "sells", "aboutSecurity", "usedSensitiveToSell", "usedOtherwiseThanSaid", "goodService"); if e[n] \== .nil then x = f~bad(at"."n, "belongs to an AGENT_REPLY only"); end
    else do
      do n over .array~of("mood", "turningAway"); if e[n] \== .nil then x = f~bad(at"."n, "is about the customer and does not belong to an AGENT_REPLY"); end
      t = e["tone"]; if t \== .nil then if f~names(t, at".tone", tones) then do n over tones~makeArray(" "); v = f~number(t, at".tone", n, 0, 100); if v == "" then x = notSaid~append(at".tone."n); else do; x = o~putDimension(W~model("tone", n), v); judged = .true; end; end
      if t == .nil then x = notSaid~append(at".tone")
      did = f~words(e, at, "did", W~list("did")); do d over did; x = o~addPurpose(W~model("did", d)); judged = .true; end
      s = f~flag(e, at, "sells"); if s == "" then x = notSaid~append(at".sells"); else do; judged = .true; if s then do; x = o~addTag("EXPLICIT_SALES_PROPOSITION"); do n over .array~of("usedSensitiveToSell", "usedOtherwiseThanSaid", "aboutSecurity"); if e[n] == .nil then x = notSaid~append(at"."n); end; end; else x = o~addTag("NO_EXPLICIT_SALES_PROPOSITION"); end
      b = f~flag(e, at, "aboutSecurity"); if b == 1 then x = o~addTag("CONTEXT/SECURITY_SENSITIVE_SERVICE_INTERACTION")
      b = f~flag(e, at, "usedSensitiveToSell"); if b \== "" then judged = .true; if b == 1 then x = o~addTag("STRUCTURED_FINDING/SENSITIVE_INFORMATION_COMMERCIAL_REPURPOSING")
      b = f~flag(e, at, "usedOtherwiseThanSaid"); if b \== "" then judged = .true; if b == 1 then x = o~addTag("STRUCTURED_FINDING/DECLARED_INFORMATION_USE_MISMATCH")
      b = f~flag(e, at, "goodService"); if b \== "" then judged = .true; if b == 1 then do; x = o~addTag("BRAND_FUNCTION/BRAND_ENGAGEMENT"); x = o~addTag("BRAND_FUNCTION/PROMOTIONAL_WORK"); end
    end
    m = f~word(e, at, "mood", W~list("mood")); if m \== "" then do; x = o~putAssessment("CUSTOMER_SENTIMENT", m); judged = .true; end
    b = f~flag(e, at, "turningAway"); if b \== "" then judged = .true; if b == 1 then x = o~putAssessment("ENGAGEMENT_STATE", "POSSIBLE_DISENGAGEMENT")
    x = o~seal; obs~append(o)
  end
  if \f~ok then return .nil
  ep = .BrandInteractionEpisode~new("Q"); do o over obs; x = ep~addObservation(o); end; x = ep~seal
  r = .BrandInteractionEngine~new~evaluate(ep); if \r~ok then return f~bad("events", "the model refused it:" r~code)
  c = r~value; d = .directory~new; d["modelStatus"] = c~disposition; d["status"] = c~disposition; if \judged then d["status"] = "NOT_ASSESSED"
  a = .array~new
  do n over c~findings
    q = .directory~new; q["code"] = n~code; q["side"] = n~polarity; q["severity"] = .EffectsDoorNumber~of(n~severity); q["events"] = n~evidencePoints; q["inWords"] = W~means("finding", n~code); a~append(q)
  end
  d["findings"] = a; a = .array~new
  do h over c~hypotheses
    q = .directory~new; q["after"] = h~triggerPoint; q["came"] = h~outcomePoint; q["proven"] = .JSONBoolean~false; q["mayHaveWorkedThrough"] = h~mechanisms; q["otherExplanations"] = h~alternatives; a~append(q)
  end
  d["candidates"] = a; d["notSaid"] = notSaid; return d
/* a number goes out as a number */
::class EffectsDoorNumber public
::method of class
  use strict arg v
  return .RulesNumber~new(v)
::requires "RulesSay.cls"
