/* unit_ask.rex -- LL01 to LL08 of tests/expected.txt. The stand-in for the core's
 *  context~ask keeps the rules of REQ-00014779: the first pass gets WAIT, the same
 *  call comes again, at most 8 questions and 4 passes, an answer only for the same
 *  name and the same prompt. No model is called.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
fail = 0; T0 = "2026-12-24T12:00:00Z"
/* a: decides alone when it says yes. b, c: matter only after that */
Q = '"questions":[{"name":"fraud","answer":"YESNO","ask":"Is this order a fraud?","sends":["text"],"from":{"kind":"LLM","provider":"acme","model":"m-1"}},{"name":"anger","answer":"YESNO","ask":"Is the customer angry?","sends":["text"],"from":{"kind":"LLM"}},{"name":"risk","answer":"PROBABILITY","ask":"How likely is a loss?","sends":["text"],"from":{"kind":"LLM"}},{"name":"tone","answer":"CHOICE","values":["warm","cold"],"ask":"What tone?","sends":["text"],"from":{"kind":"LLM"}}]'
R = .array~of('{"id":"a","rule":"if fraud then go -> stop"}', '{"id":"b","rule":"if not fraud and anger then go -> person"}', '{"id":"c","rule":"if not fraud and not anger and risk > 0.5 then go -> person"}', '{"id":"d","rule":"if not fraud and not anger and risk <= 0.5 and tone = \"cold\" then go -> person"}', '{"id":"e","rule":"if not fraud and not anger and risk <= 0.5 and tone = \"warm\" then go -> on"}')
D = '{"endpoint":"triage","parameters":[{"name":"text","type":"STRING","required":true}],' || Q || ',"groups":["g"],"returns":[{"name":"go","type":"STRING","values":["stop","person","on"]}],"data":{"about":"PEOPLE","effect":"MINOR","law":["UK"],"basis":"CONTRACT","contact":"a@example.org","purpose":"triage"}}'
st = .Watched~new; k = .RulesDesk~new(st, T0, "t")
do x over R; e = k~putRule("g", "", x, ""); call must e; end
e = k~putEndpoint(D, ""); call must e; e = k~release("triage", "", ""); call must e; do to over .array~of("live", "prod"); e = k~promote("triage", to, .true, ""); call must e; end
/* one question decides */
ai = .StandIn~new(.directory~new~~put("true", "triage.fraud")); r = loop(st, ai, "call", "triage", '{"text":"hello"}')
call report "LL01", r["status"] == "DECIDED" & r["result"]["go"] == "stop" & ai~passes = 2 & ai~sent~items = 1 & k~book~load("U|triage|prod|1")["calls"]~string == 1, r["status"] ai~passes ai~sent~items .RulesSay~json(k~book~load("U|triage|prod|1"))~left(300)
call report "LL07", ai~seen["triage.fraud"]["provider"] == "acme" & ai~seen["triage.fraud"]["model"] == "m-1" & .RulesSay~json(r)~pos("m-1 of acme") > 0 & .RulesSay~json(r["receipt"])~pos("m-1 of acme") > 0, .RulesSay~json(r)~left(900)
/* all four matter: one, one, then the two that are left together */
ai = .StandIn~new(.directory~new~~put("false", "triage.fraud")~~put("false", "triage.anger")~~put("0.1", "triage.risk")~~put('"warm"', "triage.tone")); r = loop(st, ai, "call", "triage", '{"text":"hello"}')
call report "LL02", r["status"] == "DECIDED" & r["result"]["go"] == "on" & ai~passes <= 4 & ai~sent~items = 4, r["status"] ai~passes ai~sent~makeString("L", ",") .RulesSay~json(r["open"])~left(400)
ai = .StandIn~new(.directory~new~~put("false", "triage.fraud")~~put("true", "triage.anger")); r = loop(st, ai, "call", "triage", '{"text":"hello"}')
call report "LL02 stops early", r["result"]["go"] == "person" & ai~sent~items = 2, ai~sent~makeString("L", ",")
/* LL05: a pass that waits writes nothing */
call report "LL05", st~early = 0, st~early
/* LL06 */
l = ""; do why over .array~of("CAP_NOT_SET", "CAP", "NO_KEY", "ALLOWANCE", "TIMEOUT", "UNCERTAIN", "CUT_SHORT", "REFUSED", "TOO_MANY", "BUSY", "NOT_DECLARED", "ZONE", "READ_ONLY", "OFF", "BAD_QUESTION", "PROVIDER_ERROR", "SOMETHING_NEW")
  ai = .StandIn~new(.directory~new); ai~none = why; r = loop(st, ai, "call", "triage", '{"text":"hello"}'); w = r["open"][1]["why"]
  if r["status"] \== "QUESTIONS" | w~length < 15 | w~pos(why) > 0 then l = l why r["status"] w; end
ai = .StandIn~new(.directory~new~~put('"perhaps, hard to say"', "triage.fraud")); r = loop(st, ai, "call", "triage", '{"text":"hello"}'); if r["status"] == "DECIDED" then l = l "took a reply that is not allowed"
D2 = D~changeStr('"endpoint":"triage"', '"endpoint":"second"')~changeStr('"from":{"kind":"LLM","provider":"acme","model":"m-1"}', '"from":{"kind":"LLM"},"ifNoAnswer":true'); e = k~putEndpoint(D2, ""); call must e; e = k~release("second", "", ""); do to over .array~of("live", "prod"); e = k~promote("second", to, .true, ""); call must e; end
ai = .StandIn~new(.directory~new); ai~none = "CAP"; r = loop(st, ai, "call", "second", '{"text":"hello"}'); if r["result"]["go"] \== "stop" | .RulesSay~json(r)~pos('"assumed":true') = 0 then l = l "not assumed" .RulesSay~json(r)~left(500)
call report "LL06 LV08", l == "", l
/* LL08 */
kk = .RulesDesk~new(.RulesHeldStore~new(st), T0, "t"); kk~answerer = .RulesAsker~new(.Object~new); r = kk~call("triage", '{"text":"hello"}')
call report "LL08", r["status"] == "QUESTIONS" & r["open"][1]["why"]~pos("cannot ask an LLM yet") > 0, r["status"] .RulesSay~json(r["open"])~left(300)
/* a chain: a person, then a question */
P = '{"process":"p","parameters":[{"name":"text","type":"STRING","required":true}],"steps":[{"id":"who","person":"Go on?","with":{"text":"input.text"},"go":["yes"],"days":3},{"id":"t","ask":"triage","with":{"text":"input.text"},"go":["on"]},{"id":"u","ask":"second","with":{"text":"input.text"},"go":["on"]}]}'
e = k~putProcess(P, ""); call must e; do to over .array~of("live", "prod"); e = k~promoteProcess("p", to, ""); if e~hasIndex("error") then say "SETUP" .RulesSay~json(e); end
say "CHAIN" .RulesSay~json(e)~left(200)
yes4 = .directory~new; do n over .array~of("triage", "second"); yes4[n".fraud"] = "false"; yes4[n".anger"] = "false"; yes4[n".risk"] = "0.1"; yes4[n".tone"] = '"warm"'; end
ai = .StandIn~new(.directory~new); w = loop(st, ai, "run", "p", '{"text":"hello"}'); s = .RulesSay~json(w["state"])
yes1 = yes4~copy; yes1["triage.fraud"] = "true"; ai = .StandIn~new(yes1); r = loop(st, ai, "on", s, "yes"); again = loop(st, .StandIn~new(yes1), "on", s, "yes")
call report "LL04", w["status"] == "WAITING" & r["status"] == "STOPPED" & r["steps"]~items = 2 & again["error"] == "CONFLICT", w["status"] .RulesSay~json(r)~left(500) .RulesSay~json(again)~left(200)
call report "LL03", .StandIn~drift = 0, .StandIn~drift
/* two steps of four questions each fit in four passes */
w = loop(st, .StandIn~new(yes4), "run", "p", '{"text":"hello"}'); ai = .StandIn~new(yes4); r = loop(st, ai, "on", .RulesSay~json(w["state"]), "yes")
call report "LL02 chain", r["status"] == "DONE" & ai~passes <= 4 & ai~sent~items <= 8, r["status"] ai~passes ai~sent~items r["why"]; say "LONG CHAIN" r["status"] "passes" ai~passes "questions" ai~sent~items
/* LL05: the marks are on the disk before the effect, and without the disk there is no effect */
G = '{"process":"q","parameters":[{"name":"text","type":"STRING","required":true}],"targets":{"shop":{"url":"https://example.org/x"}},"steps":[{"id":"t","ask":"triage","with":{"text":"input.text"},"go":["on"]},{"id":"d","do":"shop","with":{"text":"input.text"}}]}'
e = k~putProcess(G, ""); if e~hasIndex("error") then say "SETUP q" .RulesSay~json(e); do to over .array~of("live", "prod"); e = k~promoteProcess("q", to, ""); end
ca = .Carry~new(st); r = loop(st, .StandIn~new(yes4), "do", "q", '{"text":"hello"}', ca); n1 = ca~calls; m1 = ca~marked; st~broken = .true; r2 = loop(st, .StandIn~new(yes4), "do2", "q", '{"text":"hello"}', ca); st~broken = .false; r3 = loop(st, .StandIn~new(yes4), "do", "q", '{"text":"hello"}', ca)
call report "LL05 mark first", n1 = 1 & m1 & ca~calls = 1 & r2["error"] == "INTERNAL" & r3["status"] == "ALREADY_SENT", n1 m1 ca~calls .RulesSay~json(r)~left(300) .RulesSay~json(r2)~left(200) .RulesSay~json(r3)~left(200)
exit fail

/* the core's loop: call, and while something is out, throw away and call again */
loop: procedure expose T0
  use arg st, ai, what, a, b, ca = .nil
  do n = 1 to 4
    ai~passes = n; h = .RulesHeldStore~new(st); d = .RulesDesk~new(h, T0, "t"); d~answerer = .RulesAsker~new(ai); st~waiting = .true; if ca \== .nil then do; d~carrier = ca; st~waiting = .false; end
    select case what; when "call" then r = d~call(a, b); when "run" then r = d~runProcess(a, b, "prod"); when "do" then r = d~runProcess(a, b, "prod", "key-1"); when "do2" then r = d~runProcess(a, b, "prod", "key-2"); otherwise r = d~continueProcess(a, b); end
    if \d~waiting then do; st~waiting = .false; if \h~commit then r = .RulesBook~failed("INTERNAL", "the answer could not be recorded"); return r; end
    ai~arrive
  end
  return r
must: procedure
  use arg e; if e~hasIndex("error") then say "SETUP" .RulesSay~json(e); return
report:
  use arg id, ok_, detail = ""
  if ok_ then say id "PASS"; else do; say id "FAIL" detail; fail = 1; end; return
::requires "RulesCrypto.cls"
::requires "RulesDesk.cls"
::requires "RulesAsk.cls"

::class StandIn
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-24"
::attribute drift class
::method init class
  self~drift = 0
::attribute passes
::attribute none
::attribute sent get
::attribute seen get
::method init
  expose says sent seen came none passes
  use strict arg says
  sent = .array~new; seen = .directory~new; came = .set~new; none = ""; passes = 0
::method ask
  expose says sent seen came none passes
  use strict arg q
  n = q["question"]; a = .directory~new
  if seen~hasIndex(n) then do; if seen[n]["prompt"] \== q["prompt"] then self~class~drift = self~class~drift + 1; end
  if \came~hasIndex(n) then do
    if sent~items >= 8 | passes >= 4 then do; a["state"] = "NONE"; a["why"] = "TOO_MANY"; return a; end
    if \sent~hasItem(n) then sent~append(n); seen[n] = q; a["state"] = "WAIT"; return a
  end
  if none \== "" then do; a["state"] = "NONE"; a["why"] = none; a["detail"] = "a sentence of the core"; return a; end
  if \says~hasIndex(n) then do; a["state"] = "NONE"; a["why"] = "TIMEOUT"; return a; end
  a["state"] = "ANSWERED"; a["text"] = '{"answer":' || says[n] || ',"why":"a reason"}'; a["by"] = "m-1 of acme"; return a
::method arrive
  expose sent came
  do n over sent; came~put(n); end

/* a store that counts writes in a pass that may wait, and can break */
::class Watched subclass RulesMemoryStore
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-24"
::attribute waiting
::attribute early
::attribute broken
::method init
  self~init:super; self~waiting = .false; self~early = 0; self~broken = .false
::method put
  use strict arg key, value
  if self~waiting then self~early = self~early + 1
  if self~broken then return .false
  return self~put:super(key, value)

::class Carry
::constant module_version "0.1-dev10"
::constant module_lastChanged "2026-12-24"
::attribute calls get
::attribute marked get
::method init
  expose st calls marked
  use strict arg st
  calls = 0; marked = .false
::method carry
  expose st calls marked
  use strict arg k
  calls = calls + 1; do e over st~entries; if e["key"]~left(2) == "O|" then marked = .true; end
  r = .directory~new; r["status"] = 200; r["body"] = "{}"; return r
