/* unit_service.rex -- the person's own Cornerman: DeskService and DeskDecisions, with no window (sealed DC01-DC12,
 * REQ-00014627). Teach is a stand-in that gives answers recorded from the real core and the real rules plugin.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
parse source . . me
here = filespec("location", me)
.local~n = 0; .local~bad = 0
H = SysTempFileName("/tmp/desk-service-?????"); call SysMkDir H; .local~H = H
call value "STANDIN_HOME", H, "ENVIRONMENT"
prog = here"standin/cornerman-teach"
/* DC01, DC10: before the sign-in */
a = .TestApp~new
s = .DeskService~new("", H"/home"); d = .DeskDecisions~new(a, s); s~readState; d~enter
call ok "DC01 no Teach: said", s~state == "MISSING" & textOf(d)~pos("was not found") > 0
call touch "old"; s = .DeskService~new(prog, H"/home"); s~readState; d = .DeskDecisions~new(a, s)
call ok "DC01 an older Teach: said", s~state == "OLD" & textOf(d)~pos("older than dev16") > 0
call gone "old"
s = .DeskService~new(prog, H"/home", "https://corner.example"); s~listener = a; s~readState; d = .DeskDecisions~new(a, s); a~d = d
d~enter
call ok "DC01 signed out: what it gives, and a button", s~state == "OUT" & actsOf(d)~hasItem("d signin") & textOf(d)~pos("corner.example") > 0 & d~boxHeight = 0
call ok "DC10 nothing was asked before the sign-in", \SysIsFile(H"/asked") & lines("ran") == "account account"
/* the sign-in */
call ok "DC01 sign-in is begun", s~signIn & s~state == "WAITING" & \s~signIn
call until "s~pageAddress", s
call ok "DC01 the page's address can be copied", s~pageAddress == "https://corner.example/authorize?x=1" & actsOf(d)~hasItem("copypage")
s~stopWaiting
call ok "DC01 stopped by the person: ended, and said", s~state == "OUT" & s~why~pos("stopped") > 0 & \SysIsFile(H"/home/signin.out")
call SysSleep 0.6; address system "pgrep -f '"prog~changeStr("standin/", "[s]tandin/")" signin'" with output using (.array~new~~append("")) error stem e.
call ok "DC01 the program that waited is gone", rc \= 0
call touch "no"; x = s~signIn; call until "over", s
call ok "DC01 a no on the page is said", s~state == "OUT" & s~why == "The answer was no." & textOf(d)~pos("The answer was no.") > 0
call gone "no"; call touch "yes"; x = s~signIn; call until "over", s
call ok "DC01 a yes signs in", s~state == "IN" & s~host == "corner.example" & a~heard~hasItem("SIGNIN")
modes = .array~new; address system "stat -c %a '"H"/home'" with output using (modes)
call ok "DC01 its folder is the owner's", modes[1] == "700"
odd = .DeskService~new(prog, H"/home", "https://x.example/'$(touch "H"/evil)'"); odd~readState; call gone "in"; odd~readState; x = odd~signIn; call until "over", odd
call ok "DC01 an address cannot become a command", \SysIsFile(H"/evil")
s~readState
/* DC02 */
d~readList; call wait d
call ok "DC02 the list, with its stages", d~names~items >= 3 & textOf(d)~pos("mayRefund`, release 1 in dev.") > 0 & textOf(d)~pos("SourceControlLocation`, release 1 in dev, live, prod.") > 0, textOf(d)
/* DC04 */
d~act("one mayRefund"); call wait d
call ok "DC04 the stage it asks, and that it counts", d~stage == "dev" & textOf(d)~pos("release 1 in dev. It is a real call") > 0
call ok "DC03 what it needs: the needed first", d~takes~items = 2 & d~takes[1][1] == "amount" & d~takes[1][4] & \d~takes[2][4] & a~box == "amount: " || "0a"x || "receipt: "
call ok "DC03 the box is there to fill in", d~boxHeight > 0 & d~boxLabel == "Ask"
/* DC03: the values */
call ok "DC03 values as JSON", d~valuesOf("amount: 20" || "0a"x || "receipt: yes")~space(0) == '{"amount":20,"receipt":true}', d~valuesOf("amount: 20" || "0a"x || "receipt: yes")
call ok "DC03 what is empty is left out", d~valuesOf("amount: " || "0d0a"x || "receipt:")~space(0) == "{}"
call ok "DC03 no number stays as typed, for Cornerman to refuse", d~valuesOf('amount: 2"0')~space(0) == '{"amount":"2\"0"}'
call ok "DC03 odd numbers become JSON", d~valuesOf("amount: +.5")~space(0) == '{"amount":0.5}' & d~valuesOf("amount: 7.")~space(0) == '{"amount":7}'
call ok "DC03 a name that is not there is said", raised(d, "price: 4") & raised(d, "just words")
keep = d~takes; d~takes = .array~of(.array~of("code", "STRING", "", .false))
call ok "DC03 text of digits stays text", d~valuesOf("code: 007")~space(0) == '{"code":"007"}'
d~takes = keep
/* DC03: every outcome as it is */
do row over .array~of("decided|permitted: yes|Because: Small refunds need nobody. Source: Refund policy, part 2.", "gap|No decision: no rule covers this case|Rule `large` does not apply: amount is 200", "invalid|No decision: a value is not right|amount", "conflict|No decision: rules disagree|Rule b says permitted: no.", "clarify|No decision: something is missing|age: 0 to 120", "questions|No decision: a question must be answered first|Is it risky?")
  parse var row file "|" title "|" words
  call next file; d~pressed("amount: 1"); call wait d
  t = textOf(d)
  call ok "DC03" file, t~pos(title) > 0 & t~pos(words) > 0, t
  if file \== "decided" then call ok "DC03" file "is no yes and no no", t~pos("permitted: yes") = 0 | file == "conflict"
end
call next 'raw:{"id":1,"jsonrpc":"2.0","result":{"structuredContent":{"status":"RULE_ERROR","result":{"permitted":"yes"}}}}'; d~pressed("amount: 1"); call wait d
call ok "DC03 an outcome that this app does not know is no decision", textOf(d)~pos("No decision: RULE_ERROR") > 0 & textOf(d)~pos("permitted: yes") = 0
/* AN01-AN08, REQ-00014791: open questions */
call next "qrisky"; d~pressed("amount: 1"); call wait d
call ok "AN01 AN02 a yes or no to press", textOf(d)~pos("Is it risky?") > 0 & actsOf(d)~hasItem("d answer 1 1") & actsOf(d)~hasItem("d answer 1 2")
call ok "AN07 it is for this try only, and that is said", textOf(d)~pos("for this try only") > 0
call SysFileDelete H"/asked"; call next "qdecided"; d~act("answer 1 1"); call wait d; q = lines("asked")
call ok "AN04 the same values are asked with, and the answer", q~pos('\"amount\":1')+q~pos('\"amount\": 1') > 0 & q~space(0)~pos('"answers":"{\"risky\":true}"') > 0, q
call ok "AN06 what it rests on, and who said so", textOf(d)~pos("It rests on: Is it risky? yes (answered by you).") > 0, textOf(d)
call SysFileDelete H"/asked"; d~pressed("amount: 1"); call wait d
call ok "AN04 the same case keeps the answer", lines("asked")~pos("risky") > 0
call SysFileDelete H"/asked"; d~pressed("amount: 2"); call wait d
call ok "AN05 another case drops it", lines("asked")~pos("risky") = 0, lines("asked")
call next "qrisky"; d~pressed("amount: 1"); call wait d; call next "qdecided"; d~act("answer 1 2"); call wait d
call SysFileDelete H"/asked"; call ok "AN04 it can be answered again", actsOf(d)~hasItem("d clear")
d~act("clear"); call wait d; call ok "AN04 and then nothing is answered yet", lines("asked")~pos("risky") = 0
call next "qchance"; d~pressed("amount: 1"); call wait d; t = textOf(d); w = actWords(d)
call ok "AN02 the PHIA words in their order", w~makeString("L", "|")~pos("remote chance|highly unlikely|unlikely|realistic possibility|likely|highly likely|almost certain") > 0, w~makeString("L", "|")
call next "qsort"; d~pressed("amount: 5"); call wait d
call ok "AN02 a choice with a comma in it is one choice", actWords(d)~hasItem("known, and paid on time")
call SysFileDelete H"/asked"; d~act("answer 1 2"); call wait d
call ok "AN02 and is sent as it is", lines("asked")~pos("known, and paid on time") > 0
call next "qdays"; d~pressed("amount: 1"); call wait d
call ok "AN02 a number has a line in the box, with the values", a~box == "amount: 1" || "0a"x || "receipt: " || "0a"x || "days: " & textOf(d)~pos("Allowed: 0 to 90") > 0, a~box
call SysFileDelete H"/asked"; call next "qbad"; d~pressed("amount: 1" || "0a"x || "days: 120"); call wait d; q = lines("asked")~space(0)
call ok "AN02 it is sent as an answer and not as a value", q~pos('"answers":"{\"days\":120}"') > 0 & q~pos('"parameters":"{\"amount\":1}"') > 0, q
call ok "AN08 an answer that is not allowed: the plugin's words", textOf(d)~pos("not an answer that is allowed: 120 is above 90") > 0
call next "qboss"; d~pressed("amount: 1"); call wait d
call ok "AN03 not theirs to answer: said, nothing to press", textOf(d)~pos("has to come from somebody else") > 0 & \hasAnswer(d) & textOf(d)~pos("for this try only") = 0
call SysFileDelete H"/asked"; d~act("answer 1 1"); call SysSleep 0.3
call ok "AN03 and nothing is sent for it", \SysIsFile(H"/asked")
call next "qassumed"; d~pressed("amount: 1"); call wait d
call ok "AN06 an assumed answer is called assumed", textOf(d)~pos("Is the customer angry? no (assumed, nobody has answered it).") > 0, textOf(d)
/* DC09 and the road */
do row over .array~of('ALLOWANCE_USED|used 2 of 2|allowance is used up', 'NOT_ENTITLED|x|does not have the business rules', 'NOT_FOUND|no such tool: rules.call|does not have the business rules', 'RATE_LIMITED|x|Wait a minute', 'PLUGIN_UNAVAILABLE|x|not available now')
  parse var row code "|" detail "|" want
  call next 'raw:{"id":1,"jsonrpc":"2.0","result":{"isError":true,"structuredContent":{"code":"'code'","detail":"'detail'"}}}'; d~pressed("amount: 1"); call wait d
  call ok "DC09" code detail, textOf(d)~pos(want) > 0 & d~tried == .nil, textOf(d)
end
do row over .array~of('raw:{"id":1,"jsonrpc":"2.0","error":{"code":-32050,"message":"Cornerman cannot be reached. Nothing was sent.","data":{"code":"NOT_REACHED"}}}|cannot be reached', 'raw:nonsense|no answer that could be read', 'raw:{"id":1,"jsonrpc":"2.0","result":{}}|no answer that could be read')
  parse var row n "|" want
  call next n; d~pressed("amount: 1"); call wait d
  call ok "DC09 the road:" want, textOf(d)~pos(want) > 0
end
call next ""
/* an answer that comes after the person has gone on */
call touch "slow"; d~pressed("amount: 1"); d~act("list"); call wait d; call SysSleep 1.5
call ok "DC03 a late answer is not shown on another page", d~place == "LIST" & d~tried == .nil
call gone "slow"
/* DC05 */
d~act("one mayRefund"); call wait d
d~act("holes"); call wait d
call ok "DC05 the plugin's words and choices", textOf(d)~pos("Nothing says what price is when") > 0 & actsOf(d)~hasItem("d choose 1") & actsOf(d)~hasItem("d skip")
call ok "DC05 nothing is chosen for the person", d~choice == .nil & d~boxHeight = 0
call SysFileDelete H"/asked"; d~pressed("a reason")
call ok "DC05 no choice, nothing sent", \SysIsFile(H"/asked")
d~act("choose 1")
call ok "DC05 a value is asked for", a~box == "value: " || "0a"x || "reason: "
d~pressed("value:" || "0a"x || "reason: price list"); one = d~said; d~pressed("value: 7.50" || "0a"x || "reason:"); two = d~said
call ok "DC05 without a value or a reason nothing is sent", one~pos("value") > 0 & two~pos("where this answer comes from") > 0 & \SysIsFile(H"/asked")
d~pressed("value: 7.50" || "0a"x || "reason: price list" || "0a"x || "of 1 December"); call wait d
q = lines("asked")
call ok "DC05 the choice, the value and the reason are sent", q~pos('"rules.hole_fill"') > 0 & q~space(0)~pos('"value":"7.50"') > 0 & q~pos("price list of 1 December") > 0 & q~space(0)~pos('"choice":"value"') > 0, q
call ok "DC05 it says when it counts, and gives the next", textOf(d)~pos("after the next release") > 0 & textOf(d)~pos("Is this decision about a person?") > 0
d~act("skip"); call wait d
call ok "DC05 one put aside is not asked again", lines("asked")~space(0)~pos('"skip":"2b38940fc4"') > 0
/* DC06, DC07 */
d~act("back"); call wait d; d~act("code python"); call wait d
call ok "DC06 the plugin's code becomes a task, whole", a~task~pos('decide("mayRefund", amount=0, receipt=True)') > 0 & a~task~pos("Do not copy the rules into the code") > 0
call ok "DC07 no key in it", a~task~pos("cmk_") = 0 & a~task~pos("do not write a key") > 0
/* AW08: the code with its files (rules dev9) */
call next "snippet9"; d~act("code python"); call wait d; call next ""
call ok "AW08 the task names the file and asks only where it goes", a~task~pos("@@CORNERMAN cornerman_rules.py") > 0 & a~task~pos("urllib") = 0, a~task
call ok "AW08 the file's text is kept, whole", a~clientFiles["cornerman_rules.py"]~pos("def decide(endpoint") > 0 & a~clientFiles["cornerman_rules.py"]~right(12) == "    return d", a~clientFiles["cornerman_rules.py"]~right(30)
/* AW01-AW06: the allowance */
do 40 while s~usageState \== "READ"; call SysSleep .1; end
call ok "AW01 Cornerman's own figures", s~usageWords[1] == "5 of 5 WLU left this month." & s~usageAgain == "It starts again on 1 January.", s~usageState s~usageWords[1] s~usageAgain
call usage '{"allowanceWlu":"5","counted":"yes","extraWlu":"2","leftWlu":"0","startsAgain":"2027-02-01","usedWlu":"6.5"}'
call ok "AW05 nothing left, and the person's own limit", s~usageWords[2] == "amber" & s~usageWords[1]~pos("You allow 2 more") > 0 & s~usageAgain~pos("1 February") > 0, s~usageWords[1]
call usage '{"allowanceWlu":"5","counted":"yes","extraWlu":"0","leftWlu":"0","startsAgain":"soon","usedWlu":"5"}'
call ok "AW05 no limit of the person's: not named; a date that is none is left out", s~usageWords[1]~pos("You allow") = 0 & s~usageAgain == ""
call usage '{"counted":"no","note":"usage is not counted on this node"}'
call ok "AW03 not counted: said", s~usageState == "UNCOUNTED" & s~usageWords[1]~pos("not counted") > 0
call usage '{"counted":"yes","allowanceWlu":"5","usedWlu":"1"}'
call ok "AW06 a figure that is missing is not shown as 0", s~usageState == "FAILED" & s~usageWords[1] == "It could not be read now." & s~usage == .nil
call raw '{"id":1,"jsonrpc":"2.0","result":{"isError":true,"structuredContent":{"code":"NOT_FOUND","detail":"no such tool: usage.status"}}}'
call ok "AW04 an older Cornerman: its page shows it", s~usageState == "NOTOOL" & s~usageWords[1]~pos("its own page") > 0, s~usageState
call raw 'nonsense'
call ok "AW06 an answer that cannot be read", s~usageState == "FAILED"
call ok "AW02 the page hears of it", a~came > 5, a~came
/* DC08: what this app can ask at all */
used = .array~new
do f over "DeskDecisions.cls DeskService.cls DeskApp.cls"~makeArray(" ")
  st = .stream~new(here"../src/"f); do l over st~arrayIn
    p = l~pos('"rules.'); do while p > 0; parse value l~substr(p + 1) with w '"'; if \used~hasItem(w) then used~append(w); p = l~pos('"rules.', p + 1); end
  end; st~close
end
call ok "DC08 nine tools, and none that releases, promotes, rolls back, publishes or answers for a person", used~sort~makeString("L", " ") == "rules.call rules.case_put rules.case_remove rules.cases rules.describe rules.endpoints rules.hole_fill rules.holes rules.snippet", used~makeString("L", " ")
/* KA01-KA08 (REQ-00015327): answers that must stay */
call next ""; d~readList; call wait d; d~act("one mayRefund"); call wait d
call next "decided"; d~pressed("amount: 20"); call wait d
call ok "KA08 an older plugin: nothing is offered, and nothing looks broken", d~kept == .nil & d~keptWhy == "" & \actsOf(d)~hasItem("d keep") & textOf(d)~pos("must stay") = 0 & textOf(d)~pos("permitted: yes") > 0, textOf(d)
call next ""; call keptIs 'raw:{"id":2,"error":{"code":-32000,"message":"odd"}}'; d~act("one mayRefund"); call wait d
call ok "KA08 a list that could not be read is said", textOf(d)~pos("They could not be read.") > 0 & \actsOf(d)~hasItem("d keep"), textOf(d)
call keptIs "cases"; d~act("one mayRefund"); call wait d; t = textOf(d)
call ok "KA03 how many hold, and the broken one with its rule", t~pos("1 of 2 is not what the rules say now") > 0 & t~pos('Permitted should be "no" and is "yes", because of small') > 0, t
call ok "KA04 the others are folded away", t~pos("receipt yes") = 0 & actWords(d)~hasItem("Show the one that holds"), actWords(d)~makeString("L", ", ")
d~act("showkept"); call ok "KA04 and can be opened", textOf(d)~pos("amount 30, receipt yes: permitted yes") > 0
d~act("showkept"); asked = lines("asked")
call next "decided"; d~pressed("amount: 20" || "0a"x || "receipt: yes"); call wait d; d~act("keep"); t = textOf(d)
call ok "KA01 it asks first: the values, the answer, and that only the person knows", t~pos("For amount 20, receipt yes, this answer must stay: permitted: yes") > 0 & t~pos("only you can say") > 0 & lines("asked")~pos("case_put") = 0, t
d~act("keepno"); call ok "KA01 no: nothing is kept", d~keep == .nil & lines("asked")~pos("case_put") = 0
d~act("keep"); d~act("keepyes"); call wait d; g = lines("asked"); g = g~substr(max(1, g~pos('"agent":"Cornerman desktop"')))
call ok "KA02 what was asked and answered goes", g~pos('"amount 20, receipt yes"') > 0 & g~pos('{\"amount\":20,\"receipt\":true}') > 0 & g~pos('{\"permitted\":\"yes\"}') > 0 & g~pos('"answers"') = 0, g~left(700)
call ok "KA01 kept, and said", d~saidTone == "green" & d~said~startsWith("Kept.") & g~pos("rules.cases") > 0, d~said
d~act("keepyes"); call wait d; g2 = lines("asked"); call ok "KA01 a second press keeps nothing twice", g2~countStr('"rules.case_put"') = 1, g2~countStr('"rules.case_put"')
d~pressed("amount: 20"); call wait d; d~act("keep"); call ok "KA02 the same values again: said", d~keep["NAME"] == "amount 20" & d~keep["OLD"] & textOf(d)~pos("takes its place") > 0, d~keep["NAME"]
x = d~kept["cases"][1]; x["parameters"]["amount"] = 21; d~act("keepno"); d~act("keep")
call ok "KA02 other values under that name: a name of its own", d~keep["NAME"] == "amount 20 (2)" & \d~keep["OLD"], d~keep["NAME"]
d~act("keepno"); x["parameters"]["amount"] = 20; x["expected"]["permitted"] = "yes"; call ok "KA01 kept already: said, and not offered again", textOf(d)~pos("You keep this answer.") > 0 & \actsOf(d)~hasItem("d keep"); x["parameters"]["amount"] = 21
d~tried["receipt"] = .directory~new; d~act("keep"); call ok "KA07 about a person: said before", textOf(d)~pos("an invented one") > 0
f = H"/put"; call lineout f, "putbroken"; call lineout f; d~act("keepyes"); call wait d; call gone "put"
call ok "KA06 the rules have changed since: said", d~saidTone == "amber" & d~said~pos("say something else") > 0, d~said
call next "gap"; d~pressed("amount: 200"); call wait d; call ok "KA01 no decision: nothing to keep", \actsOf(d)~hasItem("d keep")
d~act("drop 1"); call ok "KA05 it asks first", textOf(d)~pos("Take away: amount 20?") > 0 & lines("asked")~pos("case_remove") = 0
d~act("dropyes"); call wait d; call ok "KA05 taken away, by its name", lines("asked")~pos('"case":"amount 20"') + lines("asked")~pos('"case": "amount 20"') > 0 & d~said~startsWith("Taken away."), d~said
call gone "cases"; call next ""
/* the running log */
log = .DeskLog~new(H"/desktop.log"); s~log = log
d~pressed("amount: 4711"); call wait d
g = lines("desktop.log")
call ok "the log names the tool and the end, and no value", g~pos("asked Cornerman rules.call: answered") > 0 & g~pos("4711") = 0, g
x = s~signOut
call ok "SO04 signing out runs beside the window, and is said", x & s~state == "LEAVING" & textOf(d)~pos("Signing out") > 0 & \s~signOut, s~state
call away
call ok "DC01 signed out", s~state == "OUT" & s~usageState == "UNREAD"
call ok "SO04 an older Teach: what is not ended is said", s~left == "NOT_ENDED" & textOf(d)~pos("older than dev19") > 0, textOf(d)
do row over .array~of("ENDED|Signed out. The access of this computer has ended at Cornerman too.|green", "NOT_ENDED|Signed out on this computer. Cornerman could not be told.|amber|NOT_REACHED|1", "NOT_ENDED|Signed out on this computer. That Cornerman is too old.|amber|TOO_OLD|0")
  parse var row how "|" says "|" tone "|" word "|" link
  call touch "in"; f = H"/out"; call SysFileDelete f; call lineout f, '{"status":"SIGNED_OUT","atCornerman":"' || how || '","code":"' || word || '","says":"' || says || '"}'; call lineout f
  s~readState; s~signOut; call away; b = .nil; do z over d~blocks; if z~kind == "CARD" & b == .nil then b = z; end
  call ok "SO04 a link where the person can end it:" how word, actWords(d)~hasItem("Connected programs") == (link == 1)
  call ok "SO04" how, s~state == "OUT" & b~text == says & b~tone == tone, s~state b~text b~tone
end
if .local~bad = 0 then address system "rm -r '"H"'"
else say "The folder of this run is kept:" H", there:" SysFileExists(H)", place" d~place", state" s~state", busy <"d~busy">"      -- seen once on 24 Dec, cause not found
say .local~n "checks," .local~bad "failed"
exit .local~bad > 0

ok: procedure
  use arg what, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" what
  else do; .local~bad = .local~bad + 1; say "FAIL" what "|" detail~string~left(600); end
  return
touch: procedure; use arg f; call lineout .local~H"/"f, ""; call lineout .local~H"/"f; return
keptIs: procedure; use arg t; f = .local~H"/cases"; call SysFileDelete f; call charout f, t; call charout f; return
gone: procedure; use arg f; call SysFileDelete .local~H"/"f; return
next: procedure; use arg t; f = .local~H"/next"; call SysFileDelete f; if t \== "" then do; call charout f, t; call charout f; end; return
lines: procedure; use arg f; st = .stream~new(.local~H"/"f); a = st~arrayIn; st~close; return a~makeString("L", " ")
wait: procedure; use arg d; do 600 while d~busy \== ""; call SysSleep 0.05; end; return
usage: procedure expose s; use arg j; call raw '{"id":1,"jsonrpc":"2.0","result":{"isError":false,"structuredContent":' || j || '}}'; return
raw: procedure expose s; use arg t; f = .local~H"/usage.raw"; call SysFileDelete f; call lineout f, t; call lineout f; n = s~listener~came; s~readUsage; do 60 while s~listener~came = n; call SysSleep .05; end; return
away: procedure expose s; do 100 while s~state == "LEAVING"; call SysSleep .05; end; return
until: procedure; use arg what, s; do 100; if what == "over" then if s~state \== "WAITING" then leave; if what \== "over" then if s~pageAddress \== "" then leave; call SysSleep 0.05; end; return
textOf: procedure; use arg d; t = ""; do b over d~blocks; t = t || "0a"x || b~title || "0a"x || b~text; end; return t
actsOf: procedure; use arg d; o = .array~new; do b over d~blocks; do x over b~actions; o~append(x[2]); end; end; return o
actWords: procedure; use arg d; o = .array~new; do b over d~blocks; do x over b~actions; o~append(x[1]); end; end; return o
hasAnswer: procedure; use arg d; do x over actsOf(d); if x~startsWith("d answer") then return .true; end; return .false
raised: procedure; use arg d, t; signal on syntax name yes; x = d~valuesOf(t); return .false
yes: return condition("A")[1]~pos("name: value") > 0
::class TestApp
::attribute box
::attribute task
::attribute heard
::attribute d
::attribute clientFiles
::attribute came
::method init; self~box = ""; self~task = ""; self~heard = .array~new; self~d = .nil; self~came = 0
::method usageCame unguarded; self~came = self~came + 1
::method fillBox unguarded; use arg t; self~box = t
::method taskFromPage unguarded; use arg t; self~task = t
::method serviceCame unguarded; use arg tag, a; if self~d \== .nil then self~d~came(tag, a)
::method serviceChanged unguarded; use arg w; self~heard~append(w)
::requires "DeskLog.cls"
::requires "DeskDecisions.cls"
