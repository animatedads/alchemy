/* check_strangers.rex -- CO02 of tests/expected.txt. A mark is sent through every way by which text of a
 *  stranger comes in: what an LLM gives as its reason, a reply that cannot be used, and what an API answers.
 *  Which answers give it back? Those tools, and no others, have "content": "UNTRUSTED". What a caller sends
 *  comes back to that caller only (a receipt holds it): it is OWNTEXT, and may stand in an answer to a call or
 *  a receipt, and nowhere else. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
fail = 0; T0 = "2026-12-24T12:00:00Z"; M = "ZZMARKZZ"; found = .set~new; k = .RulesDesk~new(.RulesMemoryStore~new, T0, "tom"); f = .Two~new(M); k~carrier = f; k~answerer = f; tried = 0
call must k~putRule("g", "", '{"id":"a","rule":"if fraud then go -> stop"}', ""); call must k~putRule("g", "", '{"id":"b","rule":"if not fraud then go -> on"}', "")
call must k~putEndpoint('{"endpoint":"ask","parameters":[{"name":"text","type":"STRING"}],"questions":[{"name":"fraud","answer":"YESNO","ask":"Fraud?","sends":["text"],"from":{"kind":"LLM"}}],"groups":["g"],"returns":[{"name":"go","type":"STRING"}],"gateway":{"read":{"text":"body.text"},"do":{"*":{"action":"ANSWER"}}},"data":{"about":"PEOPLE","effect":"SIGNIFICANT","law":["UK"],"basis":"CONTRACT","contact":"a@example.org","purpose":"p"}}', "")
call must k~release("ask", "", ""); do to over .array~of("live", "prod"); call must k~promote("ask", to, .true, ""); end
G = '{"text":"please OWNTEXT"}'
do how over .array~of("good", "bad", "none"); f~how = how; r = k~call("ask", G, "", "prod"); call see "door decide", r; call see "rules.call", k~forAgent(r); if how == "good" then receipt = r["receipt"]; c = .directory~new; c["verb"] = "POST"; c["path"] = "/api/gateway/ask"; c["query"] = ""; c["body"] = G; c["headers"] = .array~new; call see "door gateway", k~gateway(c); end; f~how = "good"
if r~hasIndex("receipt") then receipt = r["receipt"]; call see "rules.receipt_check", k~checkReceipt(.RulesSay~json(receipt)); call see "rules.review_open", k~openReview(.RulesSay~json(receipt)); call see "rules.review_delay", k~delayReview("1", "1", "much to read"); call see "rules.reviews", k~reviews
call must k~putProcess('{"process":"p","parameters":[{"name":"who","type":"STRING"}],"targets":{"crm":{"url":"https://crm.example.org/{who}"}},"steps":[{"id":"get","get":"crm","with":{"who":"input.who"},"take":{"name":{"type":"STRING"}}},{"id":"look","person":"Is this right?","with":{"name":"get.name"},"go":["yes"],"days":3}]}', "")
r = k~runProcess("p", '{"who":"x"}', "dev"); call see "rules.process_run", r; call see "door process", r; if r~hasIndex("state") then call see "rules.process_continue", k~continueProcess(.RulesSay~json(r["state"]), "no", "a reason that is long enough"); else say "no state" .RulesSay~json(r)
own = .false
/* nothing of it may be kept and come out somewhere else */
call see "rules.coverage", k~coverage("ask", "prod"); call see "rules.endpoints", k~stagesOf("ask"); call see "rules.groups", k~group("g", ""); call see "rules.history", k~history("g", ""); call see "rules.describe", k~describe("ask", "prod"); call see "rules.holes", k~holes("ask"); call see "rules.examples", k~examples("ask"); call see "rules.tasks", k~tasks; call see "rules.processes", k~processOf("p", "dev"); call see "rules.impact", k~impact("ask", "dev", "prod"); call see "rules.cases", k~casesOf("ask"); call see "rules.snippet", k~snippet("ask", "python"); call see "rules.endpoint_get", k~definitionOf("ask")
mf = .json~new~fromJson(.stream~new("cornerman.plugin.json")~~open("read")~charIn(1, 1000000)); marked = .set~new
do t over mf["tools"]; if t["content"] \== .nil then marked~put(t["name"]~string); end; do t over mf["doors"]; if t["content"] \== .nil then marked~put("door" t["name"]); end
/* with a reason: the answer is the state that the caller gives, and what the person sees was shown to that person before */
do x over found; if \marked~hasIndex(x) then do; say "FAIL" x "gives back text of strangers and has no mark"; fail = 1; end; end
do x over marked; if \found~hasIndex(x) then do; if x == "rules.process_continue" then do; say "ON THE LIST" x || ": a later step can take the text of an API, as in rules.process_run"; iterate; end; say "FAIL" x "has a mark and gives nothing back"; fail = 1; end; end
if own then do; say "FAIL the text of a caller was kept"; fail = 1; end
if tried < 25 | \found~hasIndex("door decide") then do; say "FAIL only" tried "answers looked at"; fail = 1; end
say word("PASS FAIL", 1 + fail) "CO02" tried "answers," found~items "with text of strangers:" found~makeArray~sort~makeString("L", ", "); exit fail
see: procedure expose found M tried own
  use arg what, r; tried = tried + 1; if r~hasIndex("error") then do; say "ERROR" what .RulesSay~json(r)~left(200); return; end; if .RulesSay~json(r)~pos(M) > 0 then found~put(what); if .RulesSay~json(r)~pos("OWNTEXT") > 0 & own == .false then do; say "KEPT" what; own = .true; end; return
must: procedure
  use arg r; if r~hasIndex("error") then say "SETUP" .RulesSay~json(r); return
::class Two
::constant module_version "0.1-dev19"
::constant module_lastChanged "2026-12-24"
::attribute how
::method init; expose mark how; use strict arg mark; how = "good"
::method answer
  expose mark how
  use strict arg p
  d = .directory~new; d["by"] = "m-1"
  if how == "none" then d["none"] = "no answer came in time"; else if how == "bad" then d["text"] = '{"answer":"' || mark || '","why":"' || mark || '"}'; else d["text"] = '{"answer":true,"why":"it says' mark '"}'
  return d
::method carry
  expose mark
  use strict arg p
  d = .directory~new; d["status"] = 200; d["body"] = '{"name":"' || mark || '"}'; return d
::requires "json.cls"
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"
