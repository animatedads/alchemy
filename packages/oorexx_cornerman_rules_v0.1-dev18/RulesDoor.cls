/* RulesDoor.cls -- what a program gets at the HTTP doors of the core:
 *  /api/decide/NAME, /api/gateway/NAME/... and /api/process/NAME. The core has
 *  proved who calls; this class turns the call into one of RulesDesk and the
 *  answer into status, headers and body that the core takes.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
::options digits 34
::requires "RulesDesk.cls"

::class RulesDoor public
::constant module_version "0.1-dev18"
::constant module_lastChanged "2026-12-24"
::constant most 2048            /* the longest header value that the core takes */
::constant parts 6
/* as in requestHeaders of the manifest */
::constant hears "decision-stage decision-answers x-region x-country x-language x-channel x-client x-version accept-language"

::method answer class
  use strict arg status, body, headers = (.array~new)
  d = .directory~new; d["status"] = status; d["body"] = body; d["headers"] = headers; return d
::method refuse class
  use strict arg status, code, why
  d = .directory~new; d["error"] = code; d["detail"] = why; return self~answer(status, .RulesSay~json(d))

::method decide class
  use strict arg desk, verb, path, query, body
  if query \== "" then return self~refuse(400, "INVALID_ARGUMENT", "this address takes no query: parameters go in the body")
  if verb == "GET" & body \== "" then return self~refuse(400, "INVALID_ARGUMENT", "to decide, use POST")
  x = desk~bodyFor(verb, path, body); return self~answer(x[1], x[2])

/* hears: the header names that the core hands over */
::method gateway class
  use strict arg desk, verb, path, query, headers, body, hears
  c = .directory~new; c["verb"] = verb; c["path"] = path; c["query"] = query; c["body"] = body; c["headers"] = .array~new
  h = .RulesSay~read(headers); if h~isA(.Array) then do x over h; c["headers"]~append(.array~of(x[1]~string, x[2]~string)); end
  desk~hears = hears; out = desk~gateway(c)
  keep = .array~new; seal = ""; place = ""
  do x over out["headers"]; if x[1] == "decision-receipt" then do; seal = x[2]; iterate; end; if x[1] == "location" then place = x[2]; keep~append(x); end
  if place~length > self~most then return self~refuse(400, "INVALID_ARGUMENT", "the address that this call would be sent to is too long")
  text = out["body"]~string
  if seal \== "" then do
    b = .nil; if wordpos(out["status"], "302 303 307") = 0 then b = .RulesSay~read(text)
    if b~isA(.Directory) then do; r = .RulesSay~read(seal~decodeBase64); b["receipt"] = r; if r["notice"] \== .nil then b["notice"] = r["notice"]; text = .RulesSay~json(b); end
    else do i = 1 to self~parts while seal \== ""; n = "decision-receipt"; if i > 1 then n = n || "-" || i; keep~append(.array~of(n, seal~left(min(seal~length, self~most)))); seal = seal~substr(self~most + 1); end
  end
  return self~answer(out["status"], text, keep)

/* a chain. A program that calls again after a fault must not do a thing twice:
   a chain that changes something needs a key, and every ending is a 200 */
::method process class
  use strict arg desk, path, query, body
  parse var path "/api/process/" name
  if \.RulesBook~goodName(name) then return self~refuse(404, "NOT_FOUND", "no such process")
  if query \== "" then return self~refuse(400, "INVALID_ARGUMENT", "this address takes no query: parameters go in the body")
  why = .RulesText~twiceSaid(.RulesText~clean(body)); if why \== "" then return self~refuse(400, "INVALID_ARGUMENT", "the body:" why)
  d = .RulesSay~read(body); if \d~isA(.Directory) then return self~refuse(400, "INVALID_ARGUMENT", "the body is not a JSON object")
  on = d["state"] \== .nil; may = "parameters stage key try"; if on then may = "state answer person reason"
  do k over d~allIndexes; if wordpos(k, may) = 0 then return self~refuse(400, "INVALID_ARGUMENT", "the body has a property that is not known here:" k "(known:" may || ")"); end
  if on then do
    if \d["state"]~isA(.Directory) then return self~refuse(400, "INVALID_ARGUMENT", "state is the object that WAITING gave")
    if d["state"]["process"]~string \== name then return self~refuse(400, "INVALID_ARGUMENT", "this state is of another process")
    who = ""; if d["person"] \== .nil then who = d["person"]~string~strip
    if who == "" | who~length > 100 then return self~refuse(400, "INVALID_ARGUMENT", "person is needed: who gave this answer, 1 to 100 characters")
    if d["answer"] == .nil then return self~refuse(400, "INVALID_ARGUMENT", "answer is needed")
    why = ""; if d["reason"] \== .nil then why = d["reason"]~string
    r = desk~continueProcess(.RulesSay~json(d["state"]), d["answer"]~string, why, who)
  end
  else do
    p = "{}"; if d["parameters"] \== .nil then p = .RulesSay~json(d["parameters"]); s = ""; if d["stage"] \== .nil then s = d["stage"]~string; key = ""; if d["key"] \== .nil then key = d["key"]~string
    try = .false; if d["try"] \== .nil then do; if \d["try"]~isA(.JSONBoolean) then return self~refuse(400, "INVALID_ARGUMENT", "try is true or false"); try = d["try"]~value; end
    if key == "" & \try then if desk~changes(name, s) then return self~refuse(400, "INVALID_ARGUMENT", "this process changes something, so it needs key: your own name for this run, for example an order number. The same key changes it once")
    r = desk~runProcess(name, p, s, key, try)
  end
  if .RulesBook~isError(r) then return self~answer(word("400 404 409 500", max(1, wordpos(r["error"], "INVALID_ARGUMENT NOT_FOUND CONFLICT INTERNAL"))), .RulesSay~json(r))
  if r["status"] == "INVALID" then return self~answer(422, .RulesSay~json(r))
  return self~answer(200, .RulesSay~json(r))
