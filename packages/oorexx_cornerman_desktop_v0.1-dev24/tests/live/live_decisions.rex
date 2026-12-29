/* live_decisions.rex -- DC11: the service part of the app with the real Teach dev16, the real core dev34 and the real
 * rules plugin dev6 over TLS. The node is started with the Teach client's tests/node/start_node.sh.
 * rexx live_decisions.rex TEACH NODEDIR PORT RULES|NORULES|SMALL      (SMALL: an allowance of 2 decisions)
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
parse arg prog node port what
parse source . . me
here = filespec("location", me); .local~bad = 0; .local~n = 0
H = SysTempFileName("/tmp/desk-live-?????"); call SysMkDir H
a = .LiveApp~new
s = .DeskService~new(prog, H, "https://localhost:"port, node"/tls.crt"); s~listener = a; s~readState
if s~state == "IN" then do; s~signOut; do 200 while s~state == "LEAVING"; call SysSleep .1; end; end
d = .DeskDecisions~new(a, s); a~d = d
x = s~signIn
do 200 while s~pageAddress == "" & s~state == "WAITING"; call SysSleep 0.1; end
address system "sh '"here"person.sh' '"s~pageAddress"' '"node"' allow"
do 200 while s~state == "WAITING"; call SysSleep 0.1; end
call ok "signed in", s~state == "IN", s~why
if what \== "NORULES" then do
  p = .directory~new; p["group"] = "ship"; p["rule"] = '{"id":"small","title":"Small orders ship free","source":"Shipping terms, part 1","rule":"if weight <= 2 then price -> 0"}'
  e = .directory~new; e["definition"] = '{"endpoint":"sending","title":"What does sending cost?","parameters":[{"name":"weight","title":"Weight in kilograms","type":"NUMBER","min":0,"max":30,"required":true}],"groups":["ship"],"returns":[{"name":"price","type":"NUMBER"}]}'
  r = .directory~new; r["endpoint"] = "sending"
  do z over s~askNow(.array~of(.array~of("rules.rule_put", p), .array~of("rules.endpoint_put", e), .array~of("rules.release", r))); if \z["OK"] then say "SETUP" z["WORDS"]; end
end
d~readList; call wait d
if what == "NORULES" then do
  call ok "a Cornerman without the rules is said", textOf(d)~pos("does not have the business rules") > 0, textOf(d)
end
else do
  call ok "the list", textOf(d)~pos("`sending`, release 1 in dev.") > 0, textOf(d)
  d~act("one sending"); call wait d
  call ok "what it needs", d~takes~items = 1 & textOf(d)~pos("Weight in kilograms (0 to 30)") > 0, textOf(d)
  d~pressed("weight: 1"); call wait d
  call ok "decided", textOf(d)~pos("price: 0") > 0 & textOf(d)~pos("Shipping terms, part 1") > 0, textOf(d)
  if what == "SMALL" then do
    do 3; d~pressed("weight: 1"); call wait d; end
    call ok "the allowance is used up, and that is said", textOf(d)~pos("allowance is used up") > 0 & d~tried == .nil, textOf(d)
  end
  else do
    d~pressed("weight: 9"); call wait d
    call ok "no rule", textOf(d)~pos("no rule covers this case") > 0, textOf(d)
    d~act("holes"); call wait d
    left = d~hole["left"]
    d~act("choose 1"); d~pressed("value: 7.50" || "0a"x || "reason: price list of 1 December"); call wait d
    call ok "the hole is filled and the next one asked", d~hole["left"] = left - 1 & textOf(d)~pos("Your answer is in the rules") > 0, textOf(d)
    d~act("back"); call wait d; d~pressed("weight: 9"); call wait d
    call ok "and it does not count before a release", textOf(d)~pos("no rule covers this case") > 0, textOf(d)
    p1 = .directory~new; p1["group"] = "ask"; p1["rule"] = '{"id":"no","rule":"if risky = true then permitted -> no"}'
    p2 = .directory~new; p2["group"] = "ask"; p2["rule"] = '{"id":"yes","rule":"if risky = false and days <= 30 then permitted -> yes"}'
    e = .directory~new; e["definition"] = '{"endpoint":"asks","title":"May it go out?","parameters":[],"groups":["ask"],"returns":[{"name":"permitted","type":"STRING","values":["yes","no"]}],"questions":[{"name":"risky","ask":"Is it risky?","answer":"YESNO","from":{"kind":"PERSON"},"callerMayAnswer":true},{"name":"days","ask":"How many days late?","answer":"NUMBER","min":0,"max":90,"from":{"kind":"PERSON"},"callerMayAnswer":true}]}'
    r = .directory~new; r["endpoint"] = "asks"
    do z over s~askNow(.array~of(.array~of("rules.rule_put", p1), .array~of("rules.rule_put", p2), .array~of("rules.endpoint_put", e), .array~of("rules.release", r))); if \z["OK"] then say "SETUP" z["WORDS"]; end
    d~readList; call wait d; d~act("one asks"); call wait d; d~act("ask"); call wait d
    call ok "AN09 a question is open", textOf(d)~pos("Is it risky?") > 0, textOf(d)
    i = 0; do q over d~tried["open"]; i = i + 1; if q["question"] == "risky" then n = i; end
    d~act("answer" n 2); call wait d
    call ok "AN09 then the next one", textOf(d)~pos("How many days late?") > 0 & textOf(d)~pos("Is it risky?") = 0, textOf(d)
    d~pressed("days: 5"); call wait d
    call ok "AN09 then it is decided, and says on what", textOf(d)~pos("permitted: yes") > 0 & textOf(d)~pos("How many days late? 5 (answered by you)") > 0 & textOf(d)~pos("Is it risky? no (answered by you)") > 0, textOf(d)
    d~readList; call wait d; d~act("one sending"); call wait d
    do l over "python javascript php oorexx curl"~makeArray(" ")
      a~task = ""; d~act("code" l); call wait d
      call ok "the code in" l, a~task~pos("sending") > 0 & a~task~pos("cmk_") = 0, d~said
    end
  end
end
/* KA01-KA08 (REQ-00015327): kept answers, with the rules plugin dev12 or later; KEPT says whether to expect them */
if value("KEPT", , "ENVIRONMENT") \== "" then do
  d~readList; call wait d; d~act("one mayRefund"); call wait d
  d~pressed("amount: 33"); call wait d
  if value("KEPT", , "ENVIRONMENT") == "NO" then call ok "KA08 an older plugin: nothing offered, nothing looks broken", d~kept == .nil & d~keptWhy == "" & d~said == "" & textOf(d)~pos("permitted: yes") > 0, d~keptWhy d~said
  else do
    d~act("keep"); d~act("keepyes"); call wait d
    call ok "KA01 KA02 kept in a real Cornerman", d~said~startsWith("Kept. A release") & self_(d, "amount 33") \== .nil, d~said
    d~pressed("amount: 33"); call wait d; call ok "KA02 known again", textOf(d)~pos("You keep this answer.") > 0, textOf(d)
    x = s~askNow(.array~of(.array~of("rules.case_put", .JSON~new~fromJSON('{"endpoint":"mayRefund","case":"wrong on purpose","parameters":"{\"amount\":34}","result":"{\"permitted\":\"no\"}"}'))))
    d~act("one mayRefund"); call wait d
    call ok "KA03 a broken one, with its rule", textOf(d)~pos("wrong on purpose") > 0 & textOf(d)~pos("because of small") > 0, textOf(d)
    do name over "wrong on purpose|amount 33"~makeArray("|")
      i = 0; do y over d~kept["cases"]; i = i + 1; if y["case"] == name then leave; end
      d~act("drop" i); d~act("dropyes"); call wait d
      call ok "KA05 taken away:" name, d~said~startsWith("Taken away.") & self_(d, name) == .nil, d~said
    end
  end
end
s~signOut; do 200 while s~state == "LEAVING"; call SysSleep .1; end; d~readList; call wait d
call ok "signed out: said at the next question", s~state == "OUT", s~state
want = value("LEFT", , "ENVIRONMENT")      -- ENDED for core dev37 or later with Teach dev19, NOT_ENDED for an older core
if want \== "" then call ok "SO04 at Cornerman:" want, s~left == want & s~why \== "", s~left s~why
address system "rm -r '"H"'"
say .local~n "checks," .local~bad "failed"
exit .local~bad > 0
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(700)~strip; end
  return
self_: procedure; use arg d, name; do x over d~kept["cases"]; if x["case"]~string == name then return x; end; return .nil
wait: procedure; use arg d; do 400 while d~busy \== ""; call SysSleep 0.05; end; return
textOf: procedure; use arg d; t = ""; do b over d~blocks; t = t || "0a"x || b~title || "0a"x || b~text; end; return t
::class LiveApp
::attribute task
::attribute clientFiles
::attribute d
::method init; self~task = ""; self~d = .nil
::method fillBox unguarded
::method taskFromPage unguarded; use arg t; self~task = t
::method serviceCame unguarded; use arg tag, a; self~d~came(tag, a)
::method serviceChanged unguarded
::requires "DeskDecisions.cls"
::requires "json.cls"
