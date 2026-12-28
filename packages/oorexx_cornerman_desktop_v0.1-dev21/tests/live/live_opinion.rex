/* live_opinion.rex -- SH02, SH04-SH11 (REQ-00014887) with a REAL agent program, the real Teach bridge, a real Cornerman core and
 * the core's own loopback provider. The model is a stand-in that sends the recorded replies of the hold's own test 2, which go round in circles.
 * rexx live_opinion.rex AGENT TEACH SCRIPT LOG NODEWORK PORT HOLDPKG     Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
parse arg agent teach script log node port hold .
parse source . . me; here = filespec("location", me)
.local~bad = 0; .local~n = 0; home = value("HOME", , "ENVIRONMENT"); nl = "0a"x
c = .DeskConversation~new(home"/work", agent); c~hold = .true
sess = "desk-" || c~id || "-0"
u = .array~new; t2 = hold"/tests/test2_haiku/"
do n = 0 to 3
  a = '"sessionId":"' || sess || '","reply":' || jsonText(whole(t2"reply_"n".txt"))
  if n = 0 then a = a || ',"question":' || jsonText(whole(t2"question.txt")) || ',"concepts":' || jsonText(whole(t2"concepts.src"))
  u~append('[".*hold_check",{' || a || '}]')
end
by = ""; if value("CONFIRM", , "ENVIRONMENT") \== "" then by = ',"confirmBy":"client"'      -- core dev39 (BW09)
u~append('[".*opinion_prepare",{"sessionId":"' || sess || '","ask":"Does S add anything?","callerFamily":"anthropic"' || by || '}]')
u~append('[".*opinion_send",{"quoteId":"Q0000000000000000"}]')
u~append('[".*rules_release",{"endpoint":"mayRefund"}]')
s = .stream~new(script); s~open("write replace"); s~lineout("[" || u~makeString("L", ",") || "]"); s~close
base = asked(node); call mode node, "OK 2"; call SysFileDelete log; call SysMkDir home"/deskhome"
app = .TestApp~new; app~talk = c
sv = .DeskService~new(teach, home"/deskhome", "https://localhost:"port); sv~listener = app; sv~readState
app~log = .DeskLog~new(home"/deskhome/desktop.log"); sv~log = app~log
op = .DeskOpinions~new(app, sv); op~pause = 1; app~op = op
r = .DeskReach~new(teach, .false, .false, .array~new, .true, sess)
l = .Heard~new
run = .DeskAgents~new~askIn("How likely is it?", "", home"/work", "", agent, l, r)
do 900 while l~over == 0; call SysSleep 0.1; end
say "    " l~steps~makeString("L", " | ")~left(700)~strip
all = whole(log)
call ok "SH02 it checked its reasoning, and that is said", l~steps~hasItem("Tests its answer with Sleeper Hold") & l~steps~hasItem("Prepares a second opinion for you to decide on")
call ok "SH02 its tools are there in the first turn", linein(log)~pos("hold_check") > 0; call stream log, "C", "CLOSE"
call ok "SH02 it is not given a way to send one, nor rules, nor lessons", all~pos("opinion_send" || '"') + all~pos("mcp__decisions") + all~pos("mcp__lessons") + all~pos("|opinion_send") = 0
call ok "SH03 the hold escalated first", all~pos("ESCALATE") > 0
if value("WITHOUT", , "ENVIRONMENT") \== "" then do                -- a Cornerman that lacks something (SH11)
  op~found(c, run~quotes, run~noOpinion); call SysSleep 6
  if c~entries~items = 1 then call ok "SH11 no card, and why in words", c~entries[1]~kind == "CHECK" & c~entries[1]~text~length > 40, c~entries[1]~text
  else call ok "SH11 no card, and why in words", .false, c~entries~items "entries"
  say "    " c~entries[1]~text; exit .local~bad > 0
end
if by \== "" then call ok "BW09 the app saw that this core knows confirmBy; the reply sends the agent to no address", r~confirmBy & run~prompt~pos("confirmBy client") > 0 & all~pos("/opinions") = 0 & all~pos("confirmAt") = 0, r~confirmBy all~pos("/opinions")
call ok "SH04 its quote was seen in the stream", run~quotes~items > 0, run~quotes~items run~noOpinion
if run~quotes~items = 0 then exit 1
q = run~quotes[1]
op~found(c, .array~of("Q00000000000000ff", q)); call until op, c, q, "WAITING"
call ok "SH04 one card, and none for a number that Cornerman does not know", c~entries~items = 1, c~entries~items
e = c~entries[1]; b = op~block(e, 1)[1]
call ok "SH04 the model, the price, that it waits", b~text~pos("grok") > 0 & b~text~pos("about $0.0") > 0 & b~title~pos("waits for you") > 0, b~title b~text
call ok "SH05 the page is that of the service", op~address == "https://localhost:" || port || "/opinions"
op~watch(c, e); call SysSleep 4
call ok "SH06 before the person confirms, nothing leaves", e~who~word(1) == "WAITING" & asked(node) = base, e~who asked(node)
b = op~block(e, 1)[1]; call ok "SH05 the address can be copied while it waits", b~actions~items = 3
say "    page:" confirm(here, node, port)
call until op, c, q, "ANSWERED"
call ok "SH06 confirmed there: sent, once", e~who~word(1) == "ANSWERED" & asked(node) = base + 1, e~who asked(node)
bs = op~block(e, 1); t = ""; do x over bs; t = t || x~text || nl; end
call ok "SH07 the reply, its model, its cost, and that it is no fact", t~pos("Second opinion from grok") > 0 & t~pos("not a fact") > 0 & t~pos("It cost $") > 0 & t~length > 400, t~left(300)
call ok "SH09 the task for the agent", op~task(e)~pos("testimony, not fact") > 0 & op~task(e)~pos(sess) > 0
st = .DeskStore~new(home"/deskhome"); x = st~save(c); d = st~load(c~id)
call ok "SH10 kept on the disk, whole", d~entries[1]~text == e~text & d~entries[1]~who == e~who & d~hold
/* left alone, then confirmed all the same: not sent */
q = another(sv, sess, 1); op~found(c, .array~of(q)); call until op, c, q, "WAITING"; e = op~entryOf(c, q)
op~watch(c, e); call SysSleep 1.5; op~leave(e); say "    page:" confirm(here, node, port); call SysSleep 4
call ok "SH06 left: not sent, even when it is confirmed there later", e~who~word(1) == "LEFT" & asked(node) = base + 1, e~who asked(node)
/* a restart while it waits; confirmed in between */
q = another(sv, sess, 2); op~found(c, .array~of(q)); call until op, c, q, "WAITING"; x = st~save(c)
say "    page:" confirm(here, node, port)
op2 = .DeskOpinions~new(app, sv); op2~pause = 1; app~op = op2; d = st~load(c~id); app~talk = d
op2~revive(d); call until op2, d, q, "CONFIRMED"; e = op2~entryOf(d, q); b = op2~block(e, 1)[1]
call ok "SH10 after a restart it is there, confirmed, and waits for the person", e~who~word(1) == "CONFIRMED" & b~actions[1][1] == "Send it" & asked(node) = base + 1, e~who asked(node)
/* the provider refuses */
call mode node, "STATUS 429"; op2~watch(d, e, .true); call until op2, d, q, "FAILED"
b = op2~block(e, 1)[1]; call ok "SH08 refused by the provider: said, no cost", e~who~word(1) == "FAILED" & b~text~pos("429") > 0 & b~text~pos("no cost") > 0, e~who b~text
/* an answer that cannot be read */
call mode node, "NOTJSON"; q = another(sv, sess, 3); op2~found(d, .array~of(q)); call until op2, d, q, "WAITING"; e = op2~entryOf(d, q); k = asked(node)
op2~watch(d, e); say "    page:" confirm(here, node, port); call until op2, d, q, "UNCERTAIN"; call SysSleep 3
b = op2~block(e, 1)[1]; call ok "SH08 uncertain: it may have been billed, and it is not sent again", e~who~word(1) == "UNCERTAIN" & b~text~pos("may have been billed") > 0 & asked(node) = k + 1, e~who asked(node) k
/* the reasoning goes on after the quote */
call mode node, "OK"; q = another(sv, sess, 4); op2~found(d, .array~of(q)); call until op2, d, q, "WAITING"; e = op2~entryOf(d, q)
g = .directory~new; g["sessionId"] = sess; g["reply"] = whole(t2"reply_4.txt"); z = sv~askNow(.array~of(.array~of("hold.check", g)))
op2~watch(d, e); say "    page:" confirm(here, node, port); call until op2, d, q, "STALE"
call ok "SH08 the agent went on: not sent, and said", e~who~word(1) == "STALE" & asked(node) = k + 1 & op2~block(e, 1)[1]~text~pos("went on") > 0, e~who asked(node) e~text
call ok "no fault of the app, and no reply in its log", app~faults~items = 0 & whole(home"/deskhome/desktop.log")~pos("opinion.send: sent") > 0 & whole(home"/deskhome/desktop.log")~pos("grok") = 0, app~faults~makeString("L", " / ")
say .local~n "checks," .local~bad "failed"
exit .local~bad > 0
until: procedure
  use arg op, c, q, want
  do 300; e = op~entryOf(c, q); if e \== .nil then if e~who~word(1) == want then return; call SysSleep .1; end
  return
another: procedure
  use arg sv, sess, n
  g = .directory~new; g["sessionId"] = sess; g["ask"] = "Once more, number" n"?"
  a = sv~askNow(.array~of(.array~of("opinion.prepare", g)))[1]
  if a["OK"] then return a["DATA"]["quoteId"]~string
  say "    not prepared:" a["CODE"] a["WORDS"]; return "Qnone"
asked: procedure; use arg node; f = node"/live/requests"; if \SysIsFile(f) then return 0; s = .stream~new(f); n = s~arrayIn~items; s~close; return n
mode: procedure; use arg node, m; s = .stream~new(node"/live/mode"); s~open("write replace"); s~lineout(m); s~close; return
confirm: procedure; use arg here, node, port; o = .array~new; address system "sh '"here"confirm.sh' '"node"'" port with output using (o) error stem e.; return o~makeString("L", " ")
whole: procedure; use arg f; s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(700)~strip; end
  return
::class TestApp
::attribute talk
::attribute op
::attribute log
::attribute faults
::method init; self~faults = .array~new
::method talkOf unguarded; use arg c; return self~talk
::method opinionCost unguarded
::method opinionMoved unguarded; use arg c
::method wentWrong unguarded; use arg o; self~faults~append(o~program o~position o~message)
::method serviceChanged unguarded
::method serviceCame unguarded
::class Heard
::attribute steps
::attribute over
::method init; self~steps = .array~new; self~over = 0
::method agentLine unguarded; use arg run, text; self~steps~append(text)
::method agentEnded unguarded; use arg run; self~over = 1
::requires "DeskAgents.cls"
::requires "DeskLog.cls"
::requires "DeskOpinion.cls"
