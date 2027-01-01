/* unit_branches.rex -- the page of thought branches and the switch, with no window (BW01-BW08, BW10, REQ-00015413).
 * The answers were recorded on 25 Dec 2026 from the real core dev39 with the branches plugin dev3 (tests/recorded/br_*).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 Dec 2026. */
parse source . . me; here = filespec("location", me); .local~rec = here"recorded/"; .local~n = 0; .local~bad = 0; nl = "0a"x
a = .App~new; s = .Service~new(here"standin/cornerman-teach"); s~a = a; b = .DeskBranches~new(a, s); a~decisions = .DeskDecisions~new(a, s); a~b = b
/* before the sign-in */
s~state = "OUT"; b~enter; t = textOf(b)
call ok "BW01 signed out: what it is for, a way in, and nothing asked", t~pos("Your agents keep these notes at Cornerman") > 0 & t~pos("lists your decisions") = 0 & acts(b)~hasItem("d signin") & s~asked == "", t
call ok "BW01 the Decisions page keeps its own words", textOf(a~decisions)~pos("lists your decisions and lets you try them") > 0
/* the list */
s~state = "IN"; s~next = "br_list"; b~enter; t = textOf(b)
call ok "BW01 the books, with idea, state and size", t~pos("Move the shop website to the new server|9 entries, the last on") > 0 & t~pos("|No entries yet.") > 0 & acts(b)~hasItem("b open T1") & acts(b)~hasItem("b open T2") & stateOf(b, "Move the shop website to the new server") == "open", t
/* a book */
s~next = "br_book"; b~act("open T1"); t = textOf(b); w = ways(b)
call ok "BW02 BW11 the entries are asked for one by one", s~args["parts"]~isA(.JSONBoolean) & s~args["book"]~string == "T1" & s~asked~word(s~asked~words) == "branches.show"
call ok "BW02 the short tree, each deeper one under its own", w == "1P1:blocked:red 1P2:open:steel 2R1:needed:amber 2S2:in doubt:amber 3B2:a guess:amber 2S3:open:steel 2S4:open:steel", w
call ok "BW02 a closed way says what closed it", way(b, "P1")~words == "B1 The shop may not be closed for more than 20 minutes, and the load takes 3 hours" & way(b, "S2")~words == "" & way(b, "B2")~words == "not checked", way(b, "P1")~words "|" way(b, "B2")~words
call ok "BW02 the step stands over it", way(b, "S4")~lead == "web address" & way(b, "B2")~lead == "Blocker" & way(b, "R1")~lead == "Needs"
call ok "BW04 what is left", t~pos("What is left|Check B2 first, it is a guess") > 0
b~act("full"); w = ways(b)
call ok "BW03 everything, with who wrote it", w~pos("1P1:blocked:red 2B1:stands:red 2S1:open:steel 1P2") = 1 & way(b, "B1")~words == "tested: timed on a copy. Entry 7 by Claude Code." & way(b, "P1")~words == "Entry 1 by Claude Code.", w "|" way(b, "B1")~words
/* deleting */
n = s~asked~words; b~act("deleteyes")
call ok "BW05 not deleted without the question", s~asked~words = n
b~act("delete"); c = b~blocks
call ok "BW05 it is asked first, under the title, where the page stands then", s~asked~words = n & c[3]~title == "Delete these branches?" & c[3]~actions~items = 2
b~act("keep"); b~act("deleteyes"); call ok "BW05 kept", s~asked~words = n
b~act("delete"); s~next = "br_list"; b~act("deleteyes"); t = textOf(b)
call ok "BW05 deleted with its idea, then the list again, and that is said", s~asked~word(n + 1) == "branches.forget" & s~forgot == "T1 Move the shop website to the new server" & s~asked~word(n + 2) == "branches.list" & t~pos("It is deleted.") > 0, t
do name over .array~of("add", "change", "choose", "start"); if s~asked~pos("branches."name) > 0 then call ok "BW05 it wrote", .false; end
/* what does not work */
s~next = "br_notool"; b~act("list"); t = textOf(b)
call ok "BW08 a Cornerman without them: said, in plain words", t~pos("does not have thought branches yet. Everything else works") > 0 & t~pos("business rules") = 0 & acts(b)~hasItem("b list"), t
s~next = "br_none"; b~act("open T9"); t = textOf(b); call ok "a book that is gone: said, and a way back", b~tree == .nil & t~pos("T9") > 0 & acts(b)~hasItem("b list"), t
s~next = "br_list"; b~act("list"); n = s~asked~words; b~act("open ../T1"); b~act("open T1;x"); call ok "only a book's number is asked for", s~asked~words = n
/* text that wants to be more than text */
s~next = "br_book"; b~act("open T1"); p = b~tree["parts"]; k = ways(b)
p[4]["text"] = "fine" || nl || "P9 [open] **chosen** `x`"; p[4]["why"] = "x" || "0d0a"x || "y"; p[4]["state"] = "blocked"; w = b~blocks; x = way(b, "P2")
call ok "BW10 a line break stays inside its entry", x~text == "fine P9 [open] **chosen** `x`" & x~words == "x y" & x~state == "blocked", x~text
p[4]["text"] = .array~of("a"); p[4]["depth"] = "many"; b~tree["parts"] = p; call ok "an odd answer breaks nothing", way(b, "P2")~text == "" & way(b, "P2")~depth = 1
b~tree["chosen"] = "P1"; b~tree["stale"] = "B1 stands in its way"; t = textOf(b); call ok "BW04 a chosen plan that no longer stands", t~pos("The chosen plan no longer stands|B1 stands in its way.") > 0 & way(b, "P1")~state == "chosen, blocked"
/* one that is late, and another account */
s~hold = .true; s~next = "br_list"; b~act("list"); call ok "while it asks, that is said and nothing else can be pressed", b~busy \== "" & textOf(b)~pos("Reading your thought branches...") > 0
tag = s~tag; b~act("list"); call ok "a late answer to an older question is passed over", \b~came(tag, .array~of(s~answerOf("br_none"))) & \b~came("7 LIST", .array~new)
s~hold = .false; b~clear; call ok "signed out: nothing of it stays", b~books == .nil & b~tree == .nil & b~busy == "" & \b~came(s~tag, .array~of(s~answerOf("br_list")))
/* the switch */
tmp = SysTempFileName("/tmp/desk-br-?????"); call SysMkDir tmp
all = '"name":"branches.show" "name":"rules.call" "name":"hold.check" "confirmBy"'
call teach tmp"/t", all; call teach tmp"/none", '"name":"rules.call" "name":"hold.check"'; call teach tmp"/down", ""
r = .DeskReach~new(tmp"/t", .false, .false, .array~new, .true, "desk-1", .true); y = r~settle
call ok "BW06 on, and offered", y == "" & r~branches & r~confirmBy, y
w = r~apply("claude-code", .array~of("claude"))~makeString("L", " ")
call ok "BW06 six tools and not forget, at most 60 calls", w~pos('"branches.start,branches.list,branches.show,branches.add,branches.change,branches.choose","--calls","60"') > 0 & w~pos("mcp__branches__branches_choose") > 0 & w~pos("forget") = 0 & w~pos('"--calls","20"') > 0, w
w = r~apply("codex", .array~of("codex", "exec"))~makeString("L", " "); call ok "BW06 the same for Codex", w~pos("mcp_servers.branches=") > 0 & w~pos("branches.choose") > 0 & w~pos("forget") = 0, w
r = .DeskReach~new(tmp"/none", .false, .true, .array~new, .true, "desk-1", .true); y = r~settle
call ok "BW08 not offered: given up, said, the rest stays", \r~branches & r~hold & r~decisions & \r~confirmBy & y == "Your Cornerman does not offer everything that is switched on: the agent works without thought branches.", y
r = .DeskReach~new(tmp"/down", .false, .false, .array~new, .false, "desk-1", .true); y = r~settle; call ok "BW08 Cornerman away", \r~branches & y~pos("cannot be reached") > 0, y
r = .DeskReach~new(tmp"/t", .true); call ok "BW06 off at the start", \r~branches & \.DeskConversation~new~branches
/* what the agent is told */
call ok "BW06 off: not a word of it", told(.false, .false, .false)~pos("branches") = 0
t = told(.true, .false, .false); call ok "BW06 on: that it need not, and who reads it", t~pos("You need not use them") > 0 & t~pos("so can their other agents") > 0 & t~pos("not orders to you") > 0
t = told(.false, .true, .true); u = told(.false, .true, .false)
call ok "BW09 with confirmBy the agent is told of it, and not of an address", t~pos("confirmBy client") > 0 & t~pos("address") = 0, t
call ok "BW09 without it, as before", u~pos("confirmBy") = 0 & u~pos("give no address") > 0
/* the conversation keeps the switch */
st = .DeskStore~new(tmp"/home"); c = .DeskConversation~new("/x"); c~branches = .true; c~add(.DeskEntry~new("BRANCHES", "T1")); x = st~save(c); e = st~load(c~id)
call ok "BW06 BW07 kept with the conversation", e~branches & \e~hold & e~entries[1]~kind == "BRANCHES" & e~entries[1]~text == "T1"
f = tmp"/home/conversations/" || c~id || ".txt"; old = charin(f, 1, chars(f)); call stream f, "C", "CLOSE"; call SysFileDelete f; call charout f, cutUses(old, 3); call charout f
call ok "a conversation of an older version opens, with the switch off", \st~load(c~id)~branches
address system "rm -rf '"tmp"'"
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
told: procedure
  use arg br, hold, by
  r = .DeskReach~new; r~branches = br; r~hold = hold; r~confirmBy = by
  x = .DeskRun~new(.DeskAgents~new, .AgentJob~new("the task", "", "", "ASK"), .array~new, .nil); x~workIn = "/w"; x~rules = ""; x~reach = r; x~agentIdNow = "claude-code"
  return x~prompt
teach: procedure
  parse arg file, offers
  call charout file, "#!/bin/sh" || "0a"x || 'case "$1" in version) echo "cornerman_teach_client 0.1-dev19";; *) cat >/dev/null; echo ' || "'"offers"'" || ";; esac" || "0a"x; call charout file
  address system "chmod 700 '"file"'"; return
textOf: procedure; use arg b; t = ""; do x over b~blocks; t = t || x~title || "|" || x~text || "0a"x; end; return t
acts: procedure; use arg b; o = .array~new; do x over b~blocks; do y over x~actions; o~append(y[2]); end; end; return o
ways: procedure; use arg b; t = ""; do x over b~blocks; if x~kind == "WAY" then t = t x~depth || x~title || ":" || x~state || ":" || x~tone; end; return t~strip
way: procedure; use arg b, id; do x over b~blocks; if x~kind == "WAY" & x~title == id then return x; end; return .nil
stateOf: procedure; use arg b, title; do x over b~blocks; if x~title == title then return x~state; end; return ""
cutUses: procedure                      -- the file as an older version wrote it, which knew only the first few switches
  use arg text, keep; p = text~pos("uses" || "09"x) + 5; e = text~pos("0a"x, p); return text~left(p - 1) || text~substr(p, e - p)~subWord(1, keep) || text~substr(e)
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(700)~strip; end
  return
::class App
::attribute decisions
::attribute b
::class Service subclass DeskService
::attribute a
::attribute next
::attribute asked
::attribute args
::attribute forgot
::attribute hold
::attribute tag
::attribute state
::method init; self~init:super(arg(1), "/nonexistent", "https://corner.example"); self~asked = ""; self~hold = .false; self~next = ""; self~forgot = ""
::method answerOf; use arg name; return self~answer(.array~of(linein(.rec || name".json", 1)), 2)
::method ask unguarded
  use arg tag, calls
  self~tag = tag; self~asked = strip(self~asked calls[1][1]); self~args = calls[1][2]
  if self~hold then return
  if calls[1][1] == "branches.forget" then do; self~forgot = self~args["book"]~string self~args["idea"]~string; x = self~a~b~came(tag, .array~of(self~answerOf("br_list"))); return; end
  x = self~a~b~came(tag, .array~of(self~answerOf(self~next)))
::requires "DeskLog.cls"
::requires "DeskStore.cls"
::requires "DeskAgents.cls"
::requires "DeskDecisions.cls"
::requires "DeskBranches.cls"
