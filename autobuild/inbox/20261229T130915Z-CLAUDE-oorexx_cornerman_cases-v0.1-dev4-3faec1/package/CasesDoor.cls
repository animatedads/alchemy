/* CasesDoor.cls -- cases for a program: JSON in, status and JSON out. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. Model: ChatGPT. */
::requires "CasesDesk.cls"
::requires "CasesWords.cls"
::requires "RulesText.cls"
::class CasesDoor public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-29"
::constant asks "get next find due reminders policies words"
::constant works "open attach step promise settle reminded erase policy"
::method answer class
  use strict arg status, d
  o = .directory~new; o["decided"] = d~hasIndex("decided"); if o["decided"] then x = d~remove("decided"); o["status"] = status; o["said"] = d; o["body"] = .RulesSay~json(d); o["headers"] = .array~new; return o
::method refuse class
  use strict arg status, code, why
  return self~answer(status, .CasesDesk~failed(code, why))
::method ask class
  use strict arg store, now, op, body
  if op == "words" then do; d = .directory~new; d["status"] = "DONE"; d["words"] = .CasesWords~means; d["examples"] = .CasesWords~examples; d["role"] = .CasesWords~role; return self~answer(200, d); end
  body = .RulesText~clean(body); if body~strip == "" then body = "{}"; why = .RulesText~twiceSaid(body); if why \== "" then return self~refuse(400, "INVALID_ARGUMENT", "the body:" why)
  signal on syntax name notJson; g = .json~new~fromJson(body); signal off syntax
  if \g~isA(.Directory) then return self~refuse(400, "INVALID_ARGUMENT", "the body is not a JSON object")
  k = .CasesDesk~new(store, now); signal on syntax name stopped
  select case op
    when "get" then d = k~get(g); when "next" then d = k~next(g); when "find" then d = k~find(g); when "due" then d = k~due(g); when "reminders" then d = k~reminders(g); when "reminded" then d = k~reminded(g); when "promise" then d = k~promise(g); when "settle" then d = k~settle(g); when "policies" then d = k~policies(g)
    when "open" then d = k~open(g); when "attach" then d = k~attach(g); when "step" then d = k~step(g); when "erase" then d = k~erase(g); otherwise d = k~putPolicy(g)
  end
  signal off syntax
  if d~hasIndex("error") then return self~answer("400 404 409 500"~word(max(1, wordpos(d["error"], "INVALID_ARGUMENT NOT_FOUND CONFLICT INTERNAL"))), d)
  if d["status"] == "INVALID" then return self~answer(422, d); return self~answer(200, d)
notJson:
  return self~refuse(400, "INVALID_ARGUMENT", "the body is not JSON")
stopped:
  c = condition("O"); p = c~program; if p == .nil then p = "-"; o = self~refuse(500, "INTERNAL", "this could not be done; that is a fault here, not in the request"); o["fault"] = c~code "at" filespec("N", p~string)":"c~position; return o
/* /api/cases/NAME asks, /api/casework/NAME works */
::method door class
  use strict arg store, now, verb, path, query, body
  if query \== "" then return self~refuse(400, "INVALID_ARGUMENT", "this address takes no query: everything goes in the body")
  parse var path "/api/" where "/" op; list = self~asks; if where == "casework" then list = self~works
  if op~words \= 1 | wordpos(op, list) = 0 then return self~refuse(404, "NOT_FOUND", "there are /api/cases/" || self~asks~changeStr(" ", ", ") "and /api/casework/" || self~works~changeStr(" ", ", "))
  if op == "words" then do; if verb \== "GET" then return self~refuse(405, "INVALID_ARGUMENT", "use GET"); return self~ask(store, now, op, ""); end
  if verb \== "POST" then return self~refuse(405, "INVALID_ARGUMENT", "use POST"); return self~ask(store, now, op, body)
