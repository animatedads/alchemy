/* unit_branches.rex -- BranchBook (sealed TB01-TB12, REQ-00015379). Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
.local~n = 0; .local~bad = 0; nl = "0a"x
c = .Clock~new
/* TB01, TB10: Tom's own sketch */
b = .BranchBook~new("Idea", c)
call do_ "plan", "possible plan"; call do_ "option", "P1", "", "step option one"; call do_ "block", "S1", "blocker", "TOLD", "Tom"
call do_ "option", "P1", "", "step option two"; call do_ "plan", "other possible plan"; call do_ "requirement", "P2", "requirement"; call do_ "block", "R1", "blocker two", "TOLD", "Tom"
want = .array~of("Idea: Idea [open]", "- P1 possible plan [open]", "-- S1 step option one [blocked]", "--- B1 blocker: blocker (told: Tom)", "-- S2 step option two [open]", "- P2 other possible plan [blocked]", "-- R1 needs: requirement [blocked]", "--- B2 blocker: blocker two (told: Tom)")~makeString("L", nl)
call ok "TB01 TB10 Tom's sketch, in his form", b~show == want, b~show
call ok "TB10 short: a closed branch is one line with its reason", b~show(.true)~pos("- P2 other possible plan [blocked] R1: B2 blocker two") > 0 & b~show(.true)~makeArray(nl)~items = 5, b~show(.true)
b = .BranchBook~new("i", c); call ok "TB08 nothing looked at yet: said", b~next["SAYS"]~pos("no plan yet") > 0 & b~state == "OPEN", b~next["SAYS"]
b = .BranchBook~new("i", c); call do_ "plan", "p [open]" || nl || "- P9 made up [open]"; call do_ "option", "P1", "s", "o"; call do_ "block", "S1 P1", "x", "TOLD", "Tom"; call do_ "requirement", "P1", "r"
x = b~parts; s = ""; do y over x; s = s y["DEPTH"] || y["ID"] || ":" || y["STATE"]; end
call ok "BW10 BW11 entry by entry; a line break in a text makes no entry", s == " 1P1:blocked 2B1:stands 2R1:needed 2S1:blocked 3B1:stands" & x[1]["TEXT"]~pos("- P9 made up") > 0 & x[4]["STEP"] == "s" & x[4]["WHY"] == "B1 x" & x[2]["WHY"] == "told: Tom" & x[4]["BY"] == "me" & x[4]["N"] = 2, s
/* TB02 */
b = .BranchBook~new("Keep the books somewhere", c)
call do_ "plan", "a file"; call do_ "option", "P1", "store", "SQLite"; call do_ "option", "P1", "store", "plain text"; call do_ "option", "P1", "sync", "rsync"
call do_ "block", "S1", "no build for the node", "TESTED", "run 12"
call ok "TB02 one option of two blocked: the plan is open", b~state("P1") == "OPEN" & b~state("S1") == "BLOCKED"
call do_ "block", "S3", "port 22 is closed", "TESTED", "run 13"
call ok "TB02 the only option of another step blocked: the plan is blocked, and so is the idea", b~state("P1") == "BLOCKED" & b~state == "BLOCKED", b~show
call do_ "plan", "a service"; call ok "TB02 another plan: the idea is open again", b~state == "OPEN"
/* TB03 */
call do_ "option", "P2", "", "use the grid"; r = do_("block", "S4", "it may be too slow", "GUESSED"); call ok "TB03 a guess closes nothing", b~state("P2") == "DOUBT" & b~state == "DOUBT" & r["SAYS"]~pos("closes nothing") > 0, b~show
r = b~do("me", "block", .array~of("S4", "too dear", "TESTED")); call ok "TB03 tested, and by what: asked for", r["CODE"] == "INVALID" & r["SAYS"]~pos("what showed it") > 0, r["SAYS"]
call ok "TB03 no such basis", b~do("me", "block", .array~of("S4", "too dear", "SURE", "x"))["CODE"] == "INVALID" & b~do("me", "block", .array~of("S4", "too dear"))["CODE"] == "INVALID"
call ok "TB03 a guess lifts nothing and meets nothing", b~do("me", "lift", .array~of("B2", "GUESSED", "", "seems fine"))["CODE"] == "INVALID"
call do_ "check", "B3", "TESTED", "4 s for each entry"; call ok "TB03 checked: now it closes", b~state("P2") == "BLOCKED"
/* TB04, TB09 */
b = .BranchBook~new("Reach the node", c)
call do_ "plan", "direct"; call do_ "plan", "through the gate"; call do_ "option", "P1", "", "TLS"; call do_ "option", "P2", "", "TLS too"
call do_ "block", "S1 S2", "no certificate", "TESTED", "handshake refused"
call ok "TB04 one blocker on two branches", b~state == "BLOCKED" & b~state("P1") == "BLOCKED" & b~state("P2") == "BLOCKED"
x = b~next; call ok "TB09 nothing is left: which one would open a way", x["LIFT"]~makeString("L", " ") == "B1" & x["SAYS"]~pos("no certificate") > 0, x["SAYS"]
call do_ "block", "S1", "the port is shut", "TESTED", "nmap"; x = b~next; call ok "TB09 it still opens the other plan", x["LIFT"]~makeString("L", " ") == "B1", x["SAYS"]
call do_ "block", "P2", "the gate is down", "TOLD", "Tom"; x = b~next; call ok "TB09 no single one would: said", x["LIFT"]~items = 0 & x["SAYS"]~pos("no single blocker") > 0, x["SAYS"]
r = do_("lift", "B1", "TESTED", "handshake done", "a certificate came"); call ok "TB04 lifted, others still stand", b~state("S1") == "BLOCKED" & b~state("S2") == "OPEN" & b~state("P2") == "BLOCKED"
r = do_("lift", "B3", "TOLD", "Tom", "the gate is up"); call ok "TB04 and now it is open, and that is said", b~state("P2") == "OPEN" & r["SAYS"]~pos("Open now: P2") > 0, r["SAYS"]
/* TB07 */
r = b~do("me", "option", .array~of("P1", "", "  The TLS. ")); call ok "TB07 been there: the one that exists, with its blocker", r["CODE"] == "EXISTS" & r["ID"] == "S1" & r["SAYS"]~pos("the port is shut") > 0, r["SAYS"]
n = b~journal~items; r = b~do("me", "block", .array~of("S1", "The port is shut!", "GUESSED")); call ok "TB07 the same blocker again: no second one", r["CODE"] == "EXISTS" & r["ID"] == "B2" & b~journal~items = n, r["SAYS"]
r = do_("block", "S2", "the port is shut", "TESTED", "nmap 2"); call ok "TB04 the same blocker on another branch: extended", r["ID"] == "B2" & b~state("S2") == "BLOCKED", r["SAYS"]
call do_ "option", "P1", "x", "C"; r = b~do("me", "option", .array~of("P1", "x", "C++")); call ok "TB07 C++ is not C", r["CODE"] == "OK", r["SAYS"]
r = b~do("me", "option", .array~of("P1", "x", "port -80")); r2 = b~do("me", "option", .array~of("P1", "x", "port 80")); call ok "TB07 -80 is not 80", r2["CODE"] == "OK"
/* TB05, TB06 */
call ok "TB05 a reason is needed", b~do("me", "aside", .array~of("P1"))["CODE"] == "INVALID" & b~do("me", "withdraw", .array~of("P1"))["CODE"] == "INVALID" & b~do("me", "lift", .array~of("B2", "TESTED", "x"))["CODE"] == "INVALID"
b = .BranchBook~new("i", c); call do_ "plan", "one"; call do_ "aside", "P1", "too dear for us"
call ok "TB06 set aside is not blocked, and it says so", b~state == "ASIDE" & b~next["SAYS"]~pos("set aside, not blocked") > 0 & b~show~pos("[set aside] (too dear for us)") > 0, b~show
call do_ "reconsider", "P1", "the price fell"; call ok "TB06 taken up again", b~state == "OPEN"
call do_ "option", "P1", "", "o"; call do_ "withdraw", "P1", "entered by mistake"; call ok "TB05 withdrawn: gone from the tree with what is under it, kept in the journal", b~show~pos("one") = 0 & b~state("S1") == "WITHDRAWN" & b~journal~items = 5, b~show
call ok "TB07 a withdrawn one may be entered again", do_("plan", "one")["ID"] == "P2"
/* TB08 */
b = .BranchBook~new("i", c); call do_ "plan", "p"; call do_ "plan", "q"; call do_ "option", "P1", "a", "a1"; call do_ "option", "P1", "a", "a2"; call do_ "option", "P2", "", "q1"
call do_ "block", "S1", "small guess", "GUESSED"; call do_ "block", "P1 S3", "big guess", "GUESSED"
x = b~next; call ok "TB08 the guess that decides most comes first", x["CHECK"]~makeString("L", " ") == "B2 B1" & x["SAYS"]~pos("Check B2 first") > 0, x["SAYS"] x["CHECK"]~makeString("L", " ")
/* requirements */
b = .BranchBook~new("i", c); call do_ "plan", "p"; call do_ "option", "P1", "one", "a"; call do_ "option", "P1", "two", "b"; call do_ "option", "P1", "two", "c"; call do_ "option", "P1", "three", "d"; call do_ "requirement", "P1", "a key"; call do_ "requirement", "S2", "only for b"
call ok "TB01 a requirement does not close its plan", b~state("P1") == "OPEN" & b~state("R1") == "NEEDED"
/* TB11 */
r = b~do("me", "choose", .array~of("P1")); call ok "TB11 two are open for a step: asked, not guessed", r["CODE"] == "CHOOSE" & r["SAYS"]~pos("S2, S3") > 0, r["CODE"] r["SAYS"]
r = b~do("me", "choose", .array~of("P1", "S3")); call ok "TB11 a requirement is open: no", r["CODE"] == "NEEDED" & r["SAYS"]~pos("R1") > 0 & r["SAYS"]~pos("R2") = 0, r["CODE"] r["SAYS"]
call do_ "meet", "R1", "TOLD", "Tom"; call do_ "aside", "S2", "slower"
r = do_("choose", "P1", "S3"); d = r["DRAFT"]
call ok "TB11 the draft: the steps in order, each after the one before", d["STEPS"]~items = 3 & d["STEPS"][1]["ID"] == "S1" & d["STEPS"][2]["ID"] == "S3" & d["STEPS"][3]["DEPENDS"]~makeString("L", " ") == "S3"
call ok "TB11 what was not taken, and why", d["NOT_TAKEN"]~items = 1 & d["NOT_TAKEN"][1]["ID"] == "S2" & d["NOT_TAKEN"][1]["WHY"] == "slower", d["NOT_TAKEN"][1]["WHY"]
call ok "TB11 the holes are named and not filled", d["MISSING"]~pos("BUDGET") > 0 & d["STEPS"][1]["BUDGET"] == .nil & r["SAYS"]~pos("MAX_ATTEMPTS") > 0
call do_ "block", "S1", "it broke", "TESTED", "run 9"; call ok "TB11 the chosen plan met a blocker later: said", b~stale~pos("S1 is blocked") > 0 & b~show~pos("no longer stands") > 0, b~stale
r = b~do("me", "choose", .array~of("P1", "S3")); call ok "TB11 a blocked plan cannot be chosen", r["CODE"] == "BLOCKED" & r["SAYS"]~pos("it broke") > 0, r["SAYS"]
b = .BranchBook~new("i", c); call do_ "plan", "p"; call ok "TB11 a plan with no steps cannot be chosen", b~do("me", "choose", .array~of("P1"))["CODE"] == "EMPTY"
call do_ "option", "P1", "one", "a"; call do_ "option", "S1", "x", "a small step"; call do_ "option", "S1", "y", "the next"; call do_ "option", "P1", "two", "b"
r = do_("choose", "P1", ""); s = ""; do y over r["DRAFT"]["STEPS"]; s = s y["ID"]; end; call ok "TB01 TB11 steps inside a step come in its place", s == " S2 S3 S4", s
call do_ "block", "S1", "may fail", "GUESSED"; call ok "TB11 a plan in doubt cannot be chosen", b~do("me", "choose", .array~of("P1"))["CODE"] == "DOUBT"
/* contradictions */
b = .BranchBook~new("i", c); call do_ "plan", "p"; call do_ "requirement", "P1", "a key"; call do_ "block", "R1", "no key to be had", "TOLD", "Tom"
call ok "a requirement cannot be met while its blocker stands", b~do("me", "meet", .array~of("R1", "TESTED", "x"))["CODE"] == "CONFLICT" & b~state("P1") == "BLOCKED"
call ok "what is not there is not found", b~do("me", "option", .array~of("P9", "", "x"))["CODE"] == "NOT_FOUND" & b~do("me", "lift", .array~of("B9", "TOLD", "x", "y"))["CODE"] == "NOT_FOUND" & b~do("me", "eat", .array~new)["CODE"] == "INVALID" & b~do("", "plan", .array~of("z"))["CODE"] == "INVALID"
call ok "an option that belongs nowhere: asked", b~do("me", "option", .array~of("", "", "x"))["SAYS"]~pos("which plan") > 0
call ok "a long text is refused, not cut", b~do("me", "plan", .array~of("x"~copies(301)))["CODE"] == "TOO_LONG"
r = b~do("me", "plan", .array~of("two" || nl || "lines [open]")); call ok "one line, whatever came", b~show~makeArray(nl)~items = 5, b~show
/* TB12 */
b = .BranchBook~new("back\slash", c); call do_ "plan", "a\tb" || "09"x || "c"; call do_ "option", "P1", "", "o"; call do_ "option", "P1", "", "o2"; call do_ "block", "S1 S2", "x", "TOLD", "Tom"; call do_ "lift", "B1", "TOLD", "Tom", "gone"; call do_ "aside", "S2", "no"; call do_ "choose", "P1", ""
l = b~lines; b2 = .BranchBook~load(l, c)
call ok "TB12 the journal gives the same tree", b2~show == b~show & b2~lines~makeString("L", nl) == l~makeString("L", nl) & b2~chosen["STEPS"]~items = 1, b2~show
e = b2~journal[4]; call ok "TB12 author, step and time", e["BY"] == "me" & e["N"] = 4 & e["AT"]~pos("t") = 1, e["BY"] e["N"] e["AT"]
call ok "TB12 a journal out of order or changed is refused", refused(l, 3, "9") & refused(l, 5, "")
do i = 1 to l~items; if l[i]~pos("0a"x) > 0 then call ok "TB12 one line each", .false; end
/* a refused entry leaves nothing */
n = b~journal~items; s = b~show; x = b~do("me", "block", .array~of("S1 P9", "zz", "TOLD", "T")); call ok "a refusal changes nothing", x["CODE"] == "NOT_FOUND" & b~journal~items = n & b~show == s
/* a full book */
b = .BranchBook~new("big", c); call time "R"
do i = 1 to 10; call do_ "plan", "plan" i; do j = 1 to 24; call do_ "option", "P"i, "step" j % 3, "option" j; end; do j = 1 to 24; call do_ "block", "S" || (i - 1) * 24 + j, "guess" i j, "GUESSED"; end; end
t1 = time("E"); x = b~next; t2 = time("E")
do i = 1 to 20; x = b~do("me", "plan", .array~of("more" i)); if x["CODE"] == "FULL" then leave; end
call ok "a full book says so, and still answers in time:" format(t1, , 1) "s to fill," format(t2 - t1, , 1) "s for next", x["CODE"] == "FULL" & t2 - t1 < 5, x["CODE"]
say .local~n "checks," .local~bad "failed"
exit .local~bad > 0
do_: procedure expose b
  a = arg(1, "A"); op = a[1]; a = a~section(2)
  r = b~do("me", op, a); if r["CODE"] \== "OK" then call ok op a~makeString("L", "|"), .false, r["CODE"] r["SAYS"]
  return r
refused: procedure expose c
  use arg l, i, start
  signal on syntax name yes
  m = l~copy
  if start == "" then m~delete(i); else m[i] = start || m[i]~substr(2)
  x = .BranchBook~load(m, c)
  return .false
yes: return condition("A")[1]~pos("journal") > 0
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(900)~strip; end
  return
::class Clock
::method init; expose n; n = 0
::method now; expose n; n = n + 1; return "t" || n
::requires "BranchBook.cls"
