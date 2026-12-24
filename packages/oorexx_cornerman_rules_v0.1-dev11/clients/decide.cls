/* decide.cls -- ask a decision endpoint from ooRexx. It uses curl, and hands the
 *  key over on standard input, where no process list shows it.
 *     d = .Decide~ask("checkPermitted", .Decide~with("age", 44, "place", "Wales"))
 *     if d["permitted"] == "yes" then ...
 *  Without a decision it raises: there is no default answer. Numbers go as
 *  numbers; .true and .false as .JSONBoolean~true and ~false.
 *  Environment: CORNERMAN_KEY, CORNERMAN_STAGE (prod when absent), CORNERMAN_URL,
 *  CORNERMAN_TIMEOUT in seconds (90 when absent: an endpoint may ask an LLM).
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-23. */
::requires "json.cls"
::class Decide public
::constant module_version "0.1-dev11"
::constant module_lastChanged "2026-12-23"
::method with class                /* names and values, two by two */
  d = .directory~new; do i = 1 to arg() by 2; d[arg(i)] = arg(i + 1); end; return d
::method ask class
  use strict arg endpoint, parameters = (.directory~new)
  site = value("CORNERMAN_URL", , "ENVIRONMENT"); if site == "" then site = "https://cornerman.rasenfalcon.com"
  if site~left(8) \== "https://" & site~left(17) \== "http://127.0.0.1:" then raise syntax 88.900 array("the address must begin with https://")
  if endpoint~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-") > 0 then raise syntax 88.900 array("not an endpoint name:" endpoint)
  stage = value("CORNERMAN_STAGE", , "ENVIRONMENT"); if stage == "" then stage = "prod"
  most = value("CORNERMAN_TIMEOUT", , "ENVIRONMENT"); if \most~datatype("W") then most = 90
  b = .directory~new; b["parameters"] = parameters; b["stage"] = stage; body = .json~new~toJson(b)~changeStr("0D"x, "")~changeStr("0A"x, " ")
  in_ = .array~of('url = "' || site || '/api/decide/' || endpoint || '"', 'header = "content-type: application/json"', 'header = "authorization: Bearer' value("CORNERMAN_KEY", , "ENVIRONMENT") || '"', 'data-binary = "' || body~changeStr("\", "\\")~changeStr('"', '\"') || '"', "silent", "max-time =" most)
  out = .array~new; address system "curl --config -" with input using (in_) output using (out)
  if rc \= 0 then raise syntax 88.900 array("no answer: curl ended with" rc)
  a = .json~new~fromJson(out~makeString("L", "0A"x)); if \a~isA(.Directory) then raise syntax 88.900 array("the answer cannot be read")
  if a["status"]~string \== "DECIDED" then do; w = a["status"]; if w == .nil then w = a["error"]; raise syntax 88.900 array(endpoint "gave no decision:" w~string); end
  return a["result"]
