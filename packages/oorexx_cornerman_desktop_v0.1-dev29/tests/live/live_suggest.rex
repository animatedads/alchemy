/* live_suggest.rex -- DR08, DR10 with a REAL agent program, the real Teach bridge, a real Cornerman core and the real plugins rules,
 * effects and vat. The model is a stand-in: it calls what the script says and thinks nothing. What an agent would suggest stands in
 * this file, and goes the way of the app: DeskChanges reads it, DeskPut shows it and writes it.
 * rexx live_suggest.rex AGENT TEACH SCRIPT LOG NODEWORK PORT      Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
parse arg agent teach script log node port .
.local~bad = 0; .local~n = 0; home = value("HOME", , "ENVIRONMENT"); nl = "0a"x; g = "s" || time("S") || random(100, 999); e = "ask" || g
call SysMkDir home"/deskhome"; call SysFileDelete log
app = .TestApp~new; sv = .DeskService~new(teach, home"/deskhome", "https://localhost:"port); sv~listener = app; sv~readState; app~service = sv
u = .array~new
u~append('[".*rules_endpoint_get",{"endpoint":"mayRefund"}]'); u~append('[".*rules_groups",{"group":"refunds"}]'); u~append('[".*rules_coverage",{"endpoint":"mayRefund","of":"dev"}]')
u~append('[".*effects_words",{}]'); u~append('[".*cases_policies",{"request":"{}"}]'); u~append('[".*vat_digital",{"request":"{\"sellerInBusiness\":true,\"buyerIn\":\"AU\"}"}]')
u~append('[".*effects_security",{"request":"{\"actions\":[{\"id\":\"a\",\"does\":\"PAY\"}],\"rules\":[{\"id\":\"r\",\"about\":\"PAY\",\"then\":\"HOLD\"}]}"}]'); u~append('[".*cases_reminders",{"request":"{\"role\":\"COMPLAINTS\"}"}]'); brand = value("BRAND", , "ENVIRONMENT") == "YES"
matters = value("MATTERS", , "ENVIRONMENT") == "YES"; if matters then do; u~append('[".*sheet_sheets",{}]'); u~append('[".*grounds_words",{}]'); u~append('[".*grounds_matters",{}]'); end
if brand then do; u~append('[".*brand_guide",{}]'); u~append('[".*brand_brief",{"brand":"b1","occasion":"late delivery"}]'); u~append('[".*brand_check",{"brand":"b1","text":"Dear users"}]'); end
do t over "rule_put rule_remove endpoint_put release promote rollback review_close hole_fill case_put"~makeArray(" "); u~append('[".*rules_' || t || '",{"group":"refunds"}]'); end
s = .stream~new(script); s~open("write replace"); s~lineout("[" || u~makeString("L", ",") || "]"); s~close
r = .DeskReach~new(teach, .false, .true, .array~new, .false, "desk-1", .false, .false, .false, .true)
l = .Heard~new; run = .DeskAgents~new~askIn("Look at the rules.", "", home"/work", "", agent, l, r)
do 900 while l~over == 0; call SysSleep 0.1; end
all = whole(log); st = l~steps~makeString("L", " | "); say "    " st~left(900)~strip
call ok "DR10 the questions about VAT and effects and cases are there, all seventeen, and brands where the node has them", r~ready & r~readyTools~words = 17 + 5 * (r~readyTools~pos("brand.") > 0) + 4 * (r~readyTools~pos("sheet.") > 0) + 6 * (r~readyTools~pos("grounds.") > 0) & run~without == "", r~readyTools run~without
call ok "DR08 it looks at the rules, and the steps say so", l~steps~hasItem("Looks at your rules") & l~steps~hasItem("Reads what a question about effects takes") & l~steps~hasItem("Works out VAT") & l~steps~hasItem("Looks at how you work on cases"), st
call ok "RS07 RS04 security and reminders, by their names", l~steps~hasItem("Asks whether your rules let it go ahead") & l~steps~hasItem("Looks at what is due"), st
if brand then do; call ok "RS08 it uses the brand, and the steps say so", l~steps~hasItem("Looks at your brand") & l~steps~hasItem("Asks what to write for an occasion") & l~steps~hasItem("Checks a text against your brand"), st; call ok "RS08 the answers came from the plugin", all~pos("riders") > 0 & all~pos("Say that the bike is late") > 0; end
no = ""; do t over "open attach step erase policy_put promise settle reminded"~makeArray(" "); if all~pos("cases_" || t || '"') + all~pos("|cases_" || t || "|") > 0 then no = no "cases_" || t; end
do t over "rule_put rule_remove endpoint_put release promote rollback review_close review_open hole_fill case_put"~makeArray(" "); if all~pos("rules_" || t || '"') + all~pos("|rules_" || t || "|") > 0 then no = no t; end
call ok "DR08 no tool that writes is offered to it", no == "", no
if matters then call ok "MS08 it reads matters, and the steps say so", l~steps~hasItem("Reads your matters") & l~steps~hasItem("Reads what was argued"), st
no = ""; do t over "sheet_keep sheet_set sheet_forget sheet_policy_put grounds_keep grounds_add grounds_forget grounds_policy_put"~makeArray(" "); if all~pos(t || '"') + all~pos("|" || t || "|") > 0 then no = no t; end; call ok "MS08 no tool that changes a matter is offered to it", no == "", no
no = ""; do t over "open set word channel claim story told effect delete"~makeArray(" "); if all~pos("brand_" || t || '"') + all~pos("|brand_" || t || "|") > 0 then no = no "brand_" || t; end; call ok "BD08 no tool that changes a brand is offered to it", no == "", no
/* what it suggests, on its way through the app */
c = .DeskConversation~new(home"/work", agent); app~talk = c; p = .DeskPut~new(app, sv); app~p = p
answer = "Here are two rules and the decision." || nl || "@@RULE" g || nl || '{"id":"low","title":"Small ones, caf' || "c3a9"x || '","rule":"if amount <= 50 then permitted -> yes","source":"Ann, 29 December"}' || nl || "@@END" || nl ||,
  "```" || nl || "@@RULE" g || nl || '{"id":"high","rule":"if amount > 50 then permited -> no","source":"Ann"}' || nl || "@@END" || nl || "```" || nl ||,
  "@@DECISION" || nl || '{"endpoint":"' || e || '","title":"May we pay it?","parameters":[{"name":"amount","type":"NUMBER","min":0,"max":100,"required":true}],"returns":[{"name":"permitted","type":"STRING","values":["yes","no"]}],"groups":["' || g || '"]}' || nl || "@@END" || nl || "@@RULE" g || nl || "{broken" || nl || "@@END"
k = ""; do x over .DeskChanges~read(answer); k = k x[1]; kind = "ANSWER"; if x[1] == "RULE" then kind = "RULE"; who = agent; if kind == "RULE" then who = "WAITING"; c~entries~append(.DeskEntry~new(kind, x[2], who)); end
call ok "DR08 the answer is taken apart: words, two rules, a decision, a broken one", k == " TEXT RULE RULE RULE RULE", k
x = p~block(c~entries[2], 2); call ok "DR08 shown, and nothing is written", x~text~pos("if amount <= 50") > 0 & x~text~pos("Source: Ann") > 0 & x~actions[1][2] == "put 2" & groups(sv, g) == "", x~text
call ok "DR08 one that cannot be read says so", p~block(c~entries[5], 5)~text~pos("it is not JSON that can be read") > 0
do i = 2 to 4; p~act("put", i, c); call until c~entries[i]; end
call ok "DR08 put in by a press; a new group comes into being", c~entries[2]~who == "IN" & groups(sv, g)~pos("low") > 0, c~entries[2]~said groups(sv, g)
x = p~block(c~entries[3], 3); call ok "DR08 a rule that names no answer of the decision or is misspelt: Cornerman says so, on its card", c~entries[4]~who~word(1) == "IN" & c~entries[4]~said~pos("which output") > 0 & p~block(c~entries[4], 4)~state == "In, but not right yet", c~entries[4]~who c~entries[4]~said
x = sv~askNow(.array~of(.array~of("rules.history", args("group", g)))); by = x[1]["DATA"]["history"][1]["by"]~string
call ok "DR08 the history names the agent beside the person", by~pos("through" agent) > 0, by
/* the same again, changed: what stands there is shown first */
c~entries~append(.DeskEntry~new("RULE", "@@RULE" g || nl || '{"id":"low","rule":"if amount <= 60 then permitted -> yes","source":"Ann"}' || nl || "@@END", "WAITING")); n = c~entries~items
p~act("put", n, c); call until c~entries[n]; x = p~block(c~entries[n], n)
call ok "DR08 what stands there is shown before it is replaced", c~entries[n]~who == "WAITING" & x~text~pos("This takes its place") > 0 & x~text~pos("<= 50") > 0 & x~actions[1][1] == "Yes, put it in its place", x~text
p~act("put", n, c); call until c~entries[n]; x = groups(sv, g); call ok "then it is", c~entries[n]~who == "IN" & x~pos("<= 60") > 0, "who:" c~entries[n]~who "said:" c~entries[n]~said "Cornerman has:" x
t = .DeskStore~new(home"/deskhome/store"); y = t~save(c); z = t~load(c~id); call ok "it is kept with the conversation", z~entries[2]~kind == "RULE" & z~entries[2]~who == "IN" & p~block(z~entries[2], 2)~text~pos("caf" || "c3a9"x) + p~block(z~entries[2], 2)~title~pos("caf" || "c3a9"x) > 0, p~block(z~entries[2], 2)~title
call ok "no fault", app~faults~items = 0, app~faults~makeString("L", " | ")
say .local~n "checks," .local~bad "failed"
exit .local~bad > 0
until: procedure; use arg e; do 400 while e~data~isA(.directory); if \e~data["ASKING"] then leave; call SysSleep 0.05; end; return
groups: procedure; use arg sv, g; x = sv~askNow(.array~of(.array~of("rules.groups", args("group", g)))); if \x[1]["OK"] then return ""; return .JSON~new~toJSON(x[1]["DATA"])
args: procedure; d = .directory~new; do i = 1 to arg() by 2; d[arg(i)] = .JsonString~new(arg(i + 1)); end; return d
whole: procedure; use arg f; s = .stream~new(f); s~open("read"); t = s~charIn(1, s~chars); s~close; return t
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(900)~strip; end
  return
::class TestApp
::attribute p
::attribute talk
::attribute service
::attribute faults
::method init; self~faults = .array~new
::method keep unguarded; use arg c
::method serviceCame unguarded; use arg tag, a; signal on syntax; self~p~came(tag~word(2), tag~word(4), self~talk, a); return
syntax: self~faults~append(condition("O")~program condition("O")~position condition("O")~message); return
::method serviceChanged unguarded
::method usageCame unguarded
::method wentWrong unguarded; use arg o; self~faults~append(o~program o~position o~message)
::class Heard
::attribute steps
::attribute over
::method init; self~steps = .array~new; self~over = 0
::method agentLine unguarded; use arg run, text; self~steps~append(text)
::method agentEnded unguarded; use arg run; self~over = 1
::requires "DeskAgents.cls"
::requires "DeskPut.cls"
::requires "DeskChanges.cls"
::requires "DeskStore.cls"
