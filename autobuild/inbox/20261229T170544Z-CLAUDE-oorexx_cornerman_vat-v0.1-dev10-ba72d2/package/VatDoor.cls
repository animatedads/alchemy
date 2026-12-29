/* VatDoor.cls -- one request for a VAT answer, from a program or an agent: text in, status and text out. The rules are part of the package, so
 *  nothing is stored; what was made of them is kept.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-27. */
::options digits 34
::requires "VatSale.cls"
::class VatDoor public
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-27"
::constant kinds "sale digital invoice"
::constant checkedBy "nobody with knowledge of VAT yet. Do not use for real sales before that"
::method init class
  expose kept digest
  kept = .nil; digest = ""
  /* the rules for sales are made when the plugin is loaded, so that the first customer does not wait for it. If that cannot be yet, the first question does it */
  signal on any name later; s = self~made("2026-12-27T00:00:00Z"); do n over .array~of("who", "rate", "au"); s~need(n); end; return
later:
  kept = .nil; return
/* made once: the day goes with each question, so a rule holds from its first day without a new start */
::method made class
  expose kept
  use strict arg now
  if kept == .nil then do; k = .RulesDesk~new(.RulesMemoryStore~new, now, "vat"); k~effort = 5000; kept = .VatSale~new(k, .true); end; return kept
::method digest class
  expose digest
  if digest == "" then do; t = ""; do n over .VatTables~names~makeArray(" "); t = t || n || "0A"x || .VatTables~lines(n)~makeString("L", "0A"x) || "0A"x; end; digest = .RulesBook~digest(t); end
  return digest
::method answer class
  use strict arg status, d
  x = .directory~new; x["version"] = self~module_version; x["digest"] = self~digest; x["checkedBy"] = self~checkedBy; d["rules"] = x
  o = .directory~new; o["status"] = status; o["body"] = .RulesSay~json(d); o["headers"] = .array~new; o["said"] = d; return o
::method refuse class
  use strict arg status, code, why
  d = .directory~new; d["error"] = code; d["detail"] = why; return self~answer(status, d)
/* kind: sale, digital or invoice */
::method ask class
  use strict arg now, kind, body
  body = .RulesText~clean(body); why = .RulesText~twiceSaid(body); if why \== "" then return self~refuse(400, "INVALID_ARGUMENT", "the body:" why)
  signal on syntax name notJson
  g = .json~new~fromJson(body); signal off syntax
  if \g~isA(.Directory) then return self~refuse(400, "INVALID_ARGUMENT", "the body is not a JSON object")
  s = self~made(now)
  select; when kind == "sale" then a = s~sale(g); when kind == "digital" then a = s~digital(g, now~left(10)); otherwise a = s~pack~invoice(g, now~left(10)); end
  if a["status"]~string == "INVALID" then return self~answer(422, a); return self~answer(200, a)
notJson:
  return self~refuse(400, "INVALID_ARGUMENT", "the body is not JSON")
/* Tom Dyer, 29 December 2026: "No charge for no decision". NEEDS, GAP, NOT_CHECKED and INVALID leave the question open; the list of rules is no question */
::method decided class
  use strict arg o
  if o["status"] \= 200 then return .false; d = o["said"]; if d~hasIndex("list") then return .false; return d["status"] == "DONE"
::method rulesList class
  use strict arg now
  s = self~made(now); d = .directory~new; d["status"] = "DONE"; a = .array~new
  do n over .array~of("uk_sale", "au_digital"); do t over s~pack~lines(n); parse var t id "|" when_ "|" who "|" state "|" from "|" until_ "|" src; x = .directory~new; x["table"] = n; x["id"] = id; x["when"] = when_; x["then"] = who; x["state"] = state; x["source"] = src; if from \== "" then x["from"] = from; if until_ \== "" then x["until"] = until_; a~append(x); end; end
  do t over s~pack~lines("uk_rates"); parse var t c "|" how "|" rate "|" src; x = .directory~new; x["table"] = "uk_rates"; x["id"] = c; x["then"] = how rate || "%"; x["source"] = src; a~append(x); end
  do t over .VatUk~table; parse var t who "|" b "|" m "|" src; x = .directory~new; x["table"] = "uk_rounding"; x["id"] = m; x["when"] = who b; x["then"] = m; x["source"] = src; a~append(x); end
  do t over s~pack~lines("rounding"); parse var t c "|" u "|" from "|" until_ "|" level "|" dir "|" unit "|" ev "|" src; x = .directory~new; x["table"] = "rounding"; x["id"] = c u; x["then"] = level dir unit; x["evidence"] = ev; x["source"] = src; if from \== "" then x["from"] = from; if until_ \== "" then x["until"] = until_; a~append(x); end
  d["list"] = a; return self~answer(200, d)
/* /api/vat/... */
::method door class
  use strict arg now, verb, path, query, body
  if query \== "" then return self~refuse(400, "INVALID_ARGUMENT", "this address takes no query: everything goes in the body")
  parse var path "/api/vat/" kind
  if kind == "rules" then do; if verb \== "GET" then return self~refuse(405, "INVALID_ARGUMENT", "use GET"); return self~rulesList(now); end
  if wordpos(kind, self~kinds) = 0 | kind == "" then return self~refuse(404, "NOT_FOUND", "there are /api/vat/sale, /api/vat/digital, /api/vat/invoice and /api/vat/rules")
  if verb \== "POST" then return self~refuse(405, "INVALID_ARGUMENT", "use POST"); return self~ask(now, kind, body)
