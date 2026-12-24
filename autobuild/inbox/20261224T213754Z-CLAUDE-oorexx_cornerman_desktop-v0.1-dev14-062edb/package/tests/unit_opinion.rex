/* unit_opinion.rex -- a second opinion in Work, with a service that answers from a script (SH03-SH11, REQ-00014887).
 * The real programs and a real Cornerman are in live/live_opinion.rex. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
.local~n = 0; .local~bad = 0; nl = "0a"x; Q = "Q0123456789abcdef"
call ok "SH04 quote numbers in a stream, whole ones only, once", .DeskOpinions~quotesIn('{\"quoteId\":\"' || Q || '\"} Q12 Q0123456789abcdefff Q0123456789abcdeg x"' || Q || '"')~makeString("L", ",") == Q
call ok "SH11 a refusal in words", .DeskOpinions~refusalIn('"code\":\"NO_KEY\",\"detail\":\"no API key registered for that provider')~pos("/keys") > 0 & .DeskOpinions~refusalIn("the word NO_KEY in a file") == ""
app = .App~new; sv = .Service~new; op = .DeskOpinions~new(app, sv); op~pause = .05
c = .DeskConversation~new("/tmp", "codex"); app~c = c
/* found */
sv~next = .array~of(no("NOT_FOUND")); op~found(c, .array~of(Q), "Because."); call SysSleep .3
call ok "SH04 a number that Cornerman does not know: no card, the reason instead", c~entries~items = 1 & c~entries[1]~kind == "CHECK" & c~entries[1]~text == "Because."
sv~next = .array~of(st("PENDING_CONFIRMATION")); op~found(c, .array~of(Q)); call SysSleep .3
e = c~entries[2]; b = op~block(e, 2)[1]
call ok "SH04 the card", e~who == "WAITING" Q "s1" & b~text~pos("grok-x from xai") > 0 & b~text~pos("about $0.01,") > 0 & b~actions[1][2] == "opinion see 2", e~who b~text
op~found(c, .array~of(Q)); call SysSleep .2; call ok "SH04 the same one again: no second card", c~entries~items = 2
/* the whole way */
sv~asked = ""; sv~next = .array~of(st("PENDING_CONFIRMATION"), st("PENDING_CONFIRMATION"), st("CONFIRMED"), yes(), st("DISPATCHED"), st("SENT", "The reply." || nl || "Second line." || nl || "PREMISE: no." || nl || "LIKELIHOOD: low", "0.0042"))
op~watch(c, e); op~watch(c, e); call SysSleep 1.2
call ok "SH06 sent once, after CONFIRMED", sv~asked == "opinion.status opinion.status opinion.status opinion.send opinion.status opinion.status ", sv~asked
t = ""; do x over op~block(e, 2); t = t || x~text || nl; end
call ok "SH07 the reply with its real cost", e~who~word(1) == "ANSWERED" & t~pos("The reply.") > 0 & t~pos("It cost $0.0042") > 0 & t~pos("not a fact") > 0, t
z = .DeskEntry~new("OPINION", "anthropic claude-opus-5-6 0.08718" || nl || whole(filespec("location", where()) || "recorded/opinion_real.txt"), "ANSWERED" Q "s1")
bs = op~block(z, 1); t = 0; do x over bs; if x~text~string~pos("[C3]") > 0 & x~text~string~pos("[C5]") > 0 then t = t + 1; end
call ok "SH07 the first real reply (24 Dec 2026): each point a line of its own", bs~items > 35 & t = 0, bs~items t
call ok "SH07 labelled lines stay apart", op~block(e, 2)~items >= 7, op~block(e, 2)~items
call ok "SH09 the task quotes every line", op~task(e)~pos("> The reply." || nl || "> Second line.") > 0 & op~task(e)~pos("session s1, not") > 0, op~task(e)
call ok "SH09 the reply is not in what the next agent is told by itself", c~history~pos("The reply") = 0
/* leaving while the answer to a look is on its way */
e = fresh(c); sv~wait = .3; sv~asked = ""; sv~next = .array~of(st("CONFIRMED"), yes()); op~watch(c, e); call SysSleep .1; op~leave(e); call SysSleep .8; sv~wait = 0
call ok "SH06 left in that moment: not sent", e~who~word(1) == "LEFT" & sv~asked~pos("opinion.send") = 0, e~who sv~asked
/* ends */
do row over .array~of("STALE|the session has moved on|STALE|went on", "INTERNAL|STALE: the session has moved on|STALE|went on", "INTERNAL|ZONE_DENIED:|REFUSED|zone book", "OVER_CAP|x|REFUSED|cap", "ODD_CODE|odd words|REFUSED|Odd words", "NOT_REACHED|Cornerman cannot be reached.|CONFIRMED|cannot be reached")
  parse var row code "|" words "|" want "|" seen
  e = fresh(c); sv~next = .array~of(st("CONFIRMED"), no(code, words)); op~watch(c, e); call SysSleep .3
  call ok "SH08" code words, e~who~word(1) == want & op~block(e, 1)[1]~text~pos(seen) > 0, e~who op~block(e, 1)[1]~text
end
b = op~block(e, 9)[1]; call ok "SH08 not reached: the person may press Send it", b~actions[1][1] == "Send it"
do row over .array~of("FAILED|NOT_SENT closed|nothing was billed", "FAILED|PROVIDER_ERROR 429|refused the question", "UNCERTAIN|TIMEOUT|may have been billed")
  parse var row s "|" o "|" seen
  e = fresh(c); d = st(s); d["DATA"]["outcome"] = o; sv~next = .array~of(d); sv~asked = ""; op~watch(c, e); call SysSleep .3
  call ok "SH08" s o || ": said, and not sent", e~who~word(1) == s & op~block(e, 1)[1]~text~pos(seen) > 0 & sv~asked == "opinion.status ", e~who op~block(e, 1)[1]~text
end
e = fresh(c); d = st("PENDING_CONFIRMATION"); d["DATA"]["created"] = "2026-01-01T00:00:00Z"; sv~next = .array~of(d); op~watch(c, e); call SysSleep .3
call ok "SH08 not confirmed in time", e~who~word(1) == "EXPIRED" & op~block(e, 1)[1]~text~pos("15 minutes") > 0
/* KA09 (REQ-00015327): core dev38 */
call ok "KA09 a provider outside the zone book, refused before anyone is asked", .DeskOpinions~refusalIn('"structuredContent":{"code":"ZONE_DENIED","detail":"the zone book does not let this account go to that provider"')~pos("zone book") > 0
e = fresh(c); d = st("PENDING_CONFIRMATION"); d["DATA"]["ask"] = "Does S add" || "0a"x || "anything?"; sv~next = .array~of(d); op~watch(c, e); call SysSleep .3
call ok "KA09 the card shows what will be asked", op~block(e, 1)[1]~text~pos("It asks: Does S add anything?") > 0 & op~block(e, 1)[1]~text~pos("about $") > 0, op~block(e, 1)[1]~text
op~leave(e); call SysSleep .3
/* SH10 */
e = fresh(c); sv~asked = ""; sv~next = .array~of(st("CONFIRMED"), st("CONFIRMED"), yes(), st("DISPATCHED")); op~revive(c); call SysSleep .5
call ok "SH10 a conversation opened again: looked at, never sent by itself", e~who~word(1) == "CONFIRMED" & sv~asked~pos("send") = 0, e~who sv~asked
/* SH05 */
call ok "SH05 the page of the service signed in to", op~address == "https://corner.example/opinions"
call ok "SH05 only a plain https address is opened", \op~openPage("https://x/$(touch /tmp/zz)") & \op~openPage("file:///etc/passwd") & \op~openPage("https://x/' ; ls '")
/* SH03: the app can ask for these and no others */
s = .stream~new(filespec("location", where()) || "../src/DeskOpinion.cls"); all = s~arrayIn~makeString("L", " "); s~close
call ok "SH03 this app never prepares or confirms one", all~pos('"opinion.prepare"') = 0 & all~pos('"opinion.confirm"') = 0
call ok "no fault", app~faults = 0
say .local~n "checks," .local~bad "failed"
exit .local~bad > 0
whole: procedure; use arg f; s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
where: procedure; parse source . . me; return me
fresh: procedure
  use arg c
  do i = c~entries~items to 1 by -1; c~entries~remove(i); c~entries~delete(i); end
  e = .DeskEntry~new("OPINION", "xai grok-x 0.0139", "WAITING Q0123456789abcdef s1"); c~add(e); return e
st: procedure
  use arg s, text = .nil, cost = ""
  d = .directory~new; d["status"] = s; d["provider"] = "xai"; d["model"] = "grok-x"; d["estimatedCostUsd"] = "0.0139"; d["costUsd"] = cost; d["sessionId"] = "s1"
  d["created"] = .DateTime~new~toTimeZone(0)~isoDate~left(19) || "Z"; if text \== .nil then d["text"] = text
  a = .directory~new; a["OK"] = .true; a["DATA"] = d; a["CODE"] = ""; a["WORDS"] = ""; return a
yes: procedure; a = .directory~new; a["OK"] = .true; a["DATA"] = .directory~new; a["CODE"] = ""; a["WORDS"] = ""; return a
no: procedure; use arg code, words = "x"; a = .directory~new; a["OK"] = .false; a["DATA"] = .nil; a["CODE"] = code; a["WORDS"] = words; return a
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(600)~strip; end
  return
::class Service
::attribute next
::attribute asked
::attribute wait
::attribute log
::attribute state
::attribute site
::method init; self~next = .array~new; self~asked = ""; self~wait = 0; self~log = .nil; self~state = "IN"; self~site = "https://corner.example/"
::method askNow unguarded
  use arg calls
  self~asked = self~asked || calls[1][1] || " "
  if self~wait > 0 then call SysSleep self~wait
  if self~next~items = 0 then do; a = .directory~new; a["OK"] = .false; a["CODE"] = "NONE"; a["WORDS"] = "none"; a["DATA"] = .nil; return .array~of(a); end
  a = self~next[1]; self~next~delete(1); return .array~of(a)
::class App
::attribute c
::attribute faults
::method init; self~faults = 0
::method talkOf unguarded; return self~c
::method opinionCost unguarded
::method opinionMoved unguarded
::method wentWrong unguarded; use arg o; self~faults = self~faults + 1; say "FAULT" o~program o~position o~message
::requires "DeskOpinion.cls"
