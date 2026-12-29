/* EffectsDoor.cls -- one question about an effect, from a program or an agent: text in, status and text out. Nothing is kept.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. The models are by ChatGPT; two are corrected by Claude. */
::requires "EffectsForm.cls"
::requires "EffectsWords.cls"
::requires "EffectsCustomer.cls"
::requires "EffectsReputation.cls"
::requires "EffectsLegal.cls"
::requires "EffectsIntervention.cls"
::requires "EffectsSecurity.cls"
::requires "RulesSay.cls"
::requires "RulesText.cls"
::requires "RulesDigest.cls"
::class EffectsDoor public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2026-12-28"
::constant kinds "customer reputation legal intervention security"
/* Tom Dyer, 29 December 2026, 09:31: "No charge for no decision". These statuses leave the question open */
::constant undecided "NOT_ASSESSED NO_RULE REVIEW_REQUIRED INSUFFICIENT HOLD_REFRESH_REQUIRED INVALID"
::method decided class
  use strict arg o
  if o["status"] \= 200 | \o["said"]~hasIndex("question") then return .false
  /* several actions: only when each was decided, and none left open by something missing. EF21 */
  if o["said"]["question"] == "security" then do a over o["said"]["actions"]; if wordpos(a["status"], self~undecided) > 0 | a~hasIndex("changedBecause") then return .false; end; return wordpos(o["said"]["status"], self~undecided) = 0
::method classFor class
  use strict arg kind
  select; when kind == "customer" then return .EffectsCustomer; when kind == "reputation" then return .EffectsReputation; when kind == "legal" then return .EffectsLegal; when kind == "security" then return .EffectsSecurity; otherwise return .EffectsIntervention; end
::method answer class
  use strict arg status, d
  o = .directory~new; o["status"] = status; o["body"] = .RulesSay~json(d); o["headers"] = .array~new; o["said"] = d; return o
::method refuse class
  use strict arg status, code, why
  d = .directory~new; d["error"] = code; d["detail"] = why; return self~answer(status, d)
::method ask class
  use strict arg now, kind, body
  body = .RulesText~clean(body); why = .RulesText~twiceSaid(body); if why \== "" then return self~refuse(400, "INVALID_ARGUMENT", "the body:" why)
  signal on syntax name notJson
  g = .json~new~fromJson(body); signal off syntax
  if \g~isA(.Directory) then return self~refuse(400, "INVALID_ARGUMENT", "the body is not a JSON object")
  f = .EffectsForm~new; m = self~classFor(kind); d = .nil
  signal on syntax name stopped; d = m~ask(f, g, now); signal off syntax
  if \f~ok then do; d = .directory~new; d["status"] = "INVALID"; d["invalid"] = f~wrong; return self~answer(422, d); end
  d["question"] = kind; d["inWords"] = .EffectsWords~means("status", d["status"]); x = .directory~new; x["name"] = m~model; x["by"] = "ChatGPT"; if wordpos(kind, "legal reputation security") > 0 then x["corrected"] = "Claude"; x["door"] = self~module_version; d["model"] = x
  /* a short name for this answer, for a case or a file. Nothing is kept here; the same question gives the same */
  d["mark"] = "E-" || .RulesDigest~of(kind || "0A"x || body || "0A"x || .RulesSay~json(d))~left(24)~upper; return self~answer(200, d)
notJson:
  return self~refuse(400, "INVALID_ARGUMENT", "the body is not JSON")
/* a model refuses half a question with an error. Then what was wrong is known already. Anything else is a fault here or in the model, and never an answer */
stopped:
  c = condition("O"); if \f~ok then do; d = .directory~new; d["status"] = "INVALID"; d["invalid"] = f~wrong; return self~answer(422, d); end
  o = self~refuse(500, "INTERNAL", "this question could not be answered; that is a fault here, not in the question"); o["fault"] = self~faultOf(c); return o
/* the number of the error and its place, never its message: ooRexx puts the value itself into many messages, and that can be a customer's */
::method faultOf class
  use strict arg c
  p = c~program; if p == .nil then p = "-"; return c~code "at" filespec("N", p~string)":"c~position
::method words class
  use strict arg kind = ""
  d = .directory~new; d["status"] = "DONE"; w = .EffectsWords~all; x = .EffectsWords~examples; d["fields"] = .EffectsWords~fields(kind); if kind == "" then do; d["words"] = w; d["examples"] = x; return self~answer(200, d); end
  if wordpos(kind, self~kinds) = 0 | kind~words \= 1 then return self~refuse(422, "INVALID_ARGUMENT", "question is one of" self~kinds); n = .directory~new; do l over .EffectsWords~usedBy(kind)~makeArray(" "); n[l] = w[l]; end; d["words"] = n; e = .directory~new; e[kind] = x[kind]; d["examples"] = e; return self~answer(200, d)
/* /api/effects/... */
::method door class
  use strict arg now, verb, path, query, body
  if query \== "" then return self~refuse(400, "INVALID_ARGUMENT", "this address takes no query: everything goes in the body")
  parse var path "/api/effects/" kind
  if kind == "words" then do; if verb \== "GET" then return self~refuse(405, "INVALID_ARGUMENT", "use GET"); return self~words; end
  if wordpos(kind, self~kinds) = 0 | kind~words \= 1 then return self~refuse(404, "NOT_FOUND", "there are /api/effects/customer, /reputation, /legal, /intervention, /security and /words")
  if verb \== "POST" then return self~refuse(405, "INVALID_ARGUMENT", "use POST"); return self~ask(now, kind, body)
