/* complaint.rex -- one complaint, from the first message to the closed case, through the plugins rules, effects, cases, sheet and grounds of Cornerman.
 *  Started by bin/walk.sh. Every step is a call that a customer can make as well. The shop and the persons are invented.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6); dev3: Claude (Sonnet 5.6), 2026-12-29.     rexx story/complaint.rex WORKDIR PACKAGE CASESPKG */
parse arg w pkg cases .
exit .ComplaintStory~new(w, pkg, cases)~play
::requires "WalkClient.cls"
::class ComplaintStory public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-31"
::method init
  expose w pkg cases c bad due
  use strict arg w, pkg, cases
  c = .WalkClient~new(w); bad = 0; due = .directory~new; do p over .array~of("rules.decisions", "effects.answers", "cases.decisions", "sheet.answers", "grounds.answers"); due[p] = 0; end
::method file private
  expose pkg c
  use strict arg n
  return c~read(pkg"/story/"n)
::method day private
  expose c
  use strict arg t, name
  x = c~setClock(t); say; say "=====" name", "t~substr(12, 5) "====="
::method tell private
  use strict arg t
  say; line = "  "; do z over t~makeArray(" "); if line~length + z~length > 108 then do; say line; line = "  "; end; if line == "  " then line = line || z; else line = line z; end; say line
/* what came, against what should come. counts: what the book should show for it */
::method check private
  expose bad due
  use strict arg what, got, want, counts = ""
  if counts \== "" then due[counts] = due[counts] + 1; if got == want then do; say "     ->" what":" got; return .true; end
  bad = bad + 1; say "     -> OTHERWISE THAN EXPECTED" what":" got", and not" want; return .false
::method work private
  expose c
  use strict arg op, d
  d["case"] = "K-2041"; o = c~api("/api/casework/"op, d); return o[2]
::method with class
  d = .directory~new; do i = 1 to arg() by 2; d[arg(i)] = arg(i + 1); end; return d
::method play
  expose w pkg cases c bad due
  N = .ComplaintStory; s = "S-7"; b = "B-2"
  say "One complaint through Cornerman. Real core, real plugins, an invented shop. Nobody is sent anything."
  say; say "===== Once, before the first customer ====="
  self~tell("The shop writes down two things: who takes a complaint and when to call back (four rules), and how a complaint is worked on (a policy). An agent does this over MCP.")
  do t over self~file("rules.txt")~makeArray; if t~strip \== "" then r = c~tool("rules.rule_put", N~with("group", "complaints", "rule", t)); end
  r = c~tool("rules.endpoint_put", N~with("definition", self~file("endpoint.json"))); r = c~tool("rules.release", N~with("endpoint", "complaintRoute")); do to over .array~of("live", "prod"); r = c~tool("rules.promote", N~with("endpoint", "complaintRoute", "to", to)); end; self~check("the rules are in", r["stage"]~string, "prod")
  r = c~tool("cases.policy_put", N~with("request", '{"by":"OWNER","policy":'self~file("policy.json")~changeStr("0A"x, " ")'}')); self~check("the way of working", r["status"], "PUBLISHED")
  do t over self~file("remedy_rules.txt")~makeArray; if t~strip \== "" then r = c~tool("rules.rule_put", N~with("group", "remedies", "rule", t)); end
  r = c~tool("rules.endpoint_put", N~with("definition", self~file("remedy.json"))); r = c~tool("rules.release", N~with("endpoint", "complaintRemedy")); do to over .array~of("live", "prod"); r = c~tool("rules.promote", N~with("endpoint", "complaintRemedy", "to", to)); end; self~check("the rules of the remedy are in", r["stage"]~string, "prod")
  r = c~tool("sheet.policy_put", N~with("request", '{"keepDays":90,"countFrom":"LAST_CHANGE"}')); self~check("sheets are kept", r["keepDays"]~string, 90)

  self~day("2026-12-29T10:12:00Z", "Tuesday")
  self~tell("A kettle arrived broken. The customer wrote, got a curt answer, complained, and opened the page for cancelling. The shop's own software sends what happened as codes: no name, no text.")
  say "  effects.customer: what did this do to the relationship?"; e = c~api("/api/effects/customer", self~file("conversation.json"))[2]; self~check("the effect", e["status"], "HOLD", "effects.answers"); do f over e["findings"]; say "        " f["code"]; end
  self~tell("The answer goes straight into the shop's own decision.")
  d = c~api("/api/decide/complaintRoute", N~with("parameters", N~with("effect", e["status"], "complaintsBefore", 0)))[2]; self~check("team", d["result"]["team"], "SENIOR", "rules.decisions"); self~check("call back", d["result"]["callBack"], "NEXT_WORKDAY"); do z over d["because"]; say "         because:" z["title"]; end
  say; say "  A case is opened, and what led to it is attached as references."
  r = self~work("open", N~with("policy", "COMPLAINTS", "kind", "COMPLAINT", "by", s, "role", "SERVICE", "key", "o1")); self~check("the case", r["status"] r["state"], "OPENED NEW")
  do t over .array~of("subject SUBJECT CUSTOMER CRM C-88213 REFERENCE", "talk CONVERSATION CHAT DESK T-5561 REFERENCE", "effect ASSESSMENT RELATIONSHIP CORNERMAN" self~mark(e) "ASSESSMENT", "route DECISION ROUTE CORNERMAN" self~mark(d) "DECISION")
    parse var t id what sort sys ref st; r = self~work("attach", N~with("by", s, "role", "SERVICE", "id", id, "what", what, "sort", sort, "system", sys, "ref", ref, "standing", st)); self~check("attached" id, r["status"], "ATTACHED"); end
  self~tell("The decision said NEXT_WORKDAY. The shop passes it on as one working day; the calendar in the way of working finds the date.")
  r = self~work("promise", N~with("by", s, "role", "SERVICE", "id", "call", "what", "CALLBACK", "within", 1, "unit", "WORKDAYS", "owner", "B-2", "ownerRole", "SENIOR", "key", "p1")); self~check("the promise", r["status"] r["due"], "PROMISED 2026-12-30T23:59:59Z")
  r = self~work("step", N~with("by", b, "role", "COMPLAINTS", "do", "TAKE_UP", "key", "s1")); self~check("taken up", r["status"] r["state"], "MOVED LOOKING", "cases.decisions")
  self~tell("The shop keeps the order as a sheet: what holds, what it can offer, and what each offer needs.")
  r = c~api("/api/sheetwork/keep", self~file("sheet.json"))[2]; due["sheet.answers"] = due["sheet.answers"] + 1; self~check("a new kettle", self~stands(r, "REPLACE"), "STANDS"); self~check("paying to the account", self~stands(r, "PAY_OUT"), "FALLS")
  self~remedy(self~stands(r, "REPLACE"), "REPLACEMENT")
  self~tell("The warehouse counts: there is no kettle left.")
  r = c~api("/api/sheetwork/set", '{"matter":"K-2041","facts":[{"id":"IN_STOCK","holds":false,"by":"count of the warehouse","have":"count sheet: none left"}]}')[2]; due["sheet.answers"] = due["sheet.answers"] + 1; self~check("a new kettle now", self~stands(r, "REPLACE"), "FALLS")
  self~remedy(self~stands(r, "REPLACE"), "REFUND")
  self~tell("Was the kettle broken when it arrived? The service desk and the complaints team read the same photo in two ways.")
  r = c~api("/api/grounds/compare", self~file("compare.json"))[2]; due["grounds.answers"] = due["grounds.answers"] + 1; self~check("refund without asking, as service reads it", self~side(r, "a"), "STANDS"); self~check("as complaints reads it", self~side(r, "b"), "FALLS"); self~check("it turns on", self~turns(r), "PHOTO")
  self~tell("The customer also asks for 640 pounds back, to another account than the one on file. May the shop pay?")
  q = self~file("refund.json"); r = c~api("/api/effects/security", q)[2]; self~check("the refund", r["actions"][1]["status"], "REVIEW_REQUIRED"); do z over r["actions"][1]["open"]; say "         missing:" z["missing"][1]~string", then the rule would say" z["wouldSay"]; end; self~check("telling how things stand", r["actions"][2]["status"], "ALLOW")

  self~day("2026-12-30T08:00:00Z", "Wednesday"); self~remind("SENIOR", 1); self~tell("The reminder arrives. Nobody calls.")

  self~day("2026-12-31T08:00:00Z", "Thursday"); r = c~api("/api/cases/due", N~with("role", "COMPLAINTS", "overdue", .JSONBoolean~true))[2]; self~check("overdue", r["due"]~items, 1); say "        " r["due"][1]["sort"] r["due"][1]["what"]", due" r["due"][1]["due"]; self~remind("COMPLAINTS", 1)
  self~tell("Now somebody calls, on the number on file. The customer confirms the account.")
  r = self~work("settle", N~with("by", b, "role", "SENIOR", "id", "call", "do", "KEEP", "key", "k1")); self~check("the promise", r["status"], "KEPT_LATE")
  r = c~api("/api/effects/security", q~changeStr('"UNKNOWN"', '"SUPPORT"'))[2]; self~check("the same question about the refund", r["actions"][1]["status"], "ALLOW", "effects.answers")
  r = self~work("attach", N~with("by", b, "role", "COMPLAINTS", "id", "refund", "what", "DECISION", "sort", "REFUND", "system", "CORNERMAN", "ref", self~mark(r), "standing", "DECISION")); self~check("attached refund", r["status"], "ATTACHED")
  set = '{"matter":"K-2041","facts":[{"id":"ACCOUNT_CONFIRMED","holds":true,"by":"call on the number on file"}]}'
  o = c~api("/api/sheetwork/set", set); self~check("the account without a record is refused", o[1], 422)
  r = c~api("/api/sheet/read", '{"matter":"K-2041"}')[2]; self~check("and nothing changed", self~stands(r, "PAY_OUT"), "FALLS")
  r = c~api("/api/sheetwork/set", set~changeStr('"by":"call on the number on file"', '"by":"call record of 31 December","record":true'))[2]; due["sheet.answers"] = due["sheet.answers"] + 1; self~check("with the record", self~stands(r, "PAY_OUT"), "STANDS")
  r = self~work("step", N~with("by", b, "role", "COMPLAINTS", "do", "JUDGE", "key", "s2")); self~check("judged", r["status"] r["state"], "MOVED JUDGED", "cases.decisions")
  r = self~work("attach", N~with("by", s, "role", "SERVICE", "id", "answer", "what", "ANSWER", "sort", "SENT", "system", "MAIL", "ref", "M-9")); self~check("service may not answer a complaint itself", r["status"], "FORBIDDEN", "cases.decisions")
  r = self~work("step", N~with("by", b, "role", "COMPLAINTS", "do", "CLOSE")); self~check("closing without an answer", r["status"], "MISSING")

  self~day("2027-01-04T09:30:00Z", "Monday"); r = self~work("attach", N~with("by", b, "role", "COMPLAINTS", "id", "answer", "what", "ANSWER", "sort", "SENT", "system", "MAIL", "ref", "M-9")); self~check("the answer was sent", r["status"], "ATTACHED")
  r = self~work("step", N~with("by", b, "role", "COMPLAINTS", "do", "CLOSE", "key", "s3")); self~check("closed", r["status"] r["state"], "MOVED CLOSED", "cases.decisions")
  g = c~api("/api/cases/get", N~with("case", "K-2041", "role", "COMPLAINTS"))[2]; say; say "  What the case tells afterwards:"
  do h over g["history"]; t = h["at"]~left(16)~changeStr("T", " ") h["what"]~left(18) h["by"]; if h["do"] \== .nil then t = t h["do"]; if h["attached"] \== .nil then t = t h["attached"]; if h["promise"] \== .nil then t = t h["promise"]; say "    " t; end
  do z over g["deadlines"]; self~check("deadline" z["deadline"], z["state"], "MET"); end; self~check("the history is whole", g["chainWhole"]~string, 1); self~remind("SENIOR", 0); self~remind("COMPLAINTS", 0)

  say; say "===== The bill: only what was decided counts ====="; k = c~book; all = 0; do m over c~calls~allIndexes~sort; all = all + c~calls[m]; end
  do m over due~allIndexes~sort; got = k[m]; if got == .nil then got = 0; self~check(m, got, due[m]); end; say "    " all "calls, not counting those of the reminder program."
  say; if bad = 0 then say "The story went as written."; else say bad "step(s) came out otherwise."; return bad > 0
::method stands private
  use strict arg r, id
  if r["decisions"] \== .nil then do d over r["decisions"]; if d["id"] == id then return d["state"]; end
  return "no decision" id "in" .WalkClient~json(r)
::method side private
  use strict arg r, who
  if r["decisions"] \== .nil then return r["decisions"][1][who]
  return "no decisions in" .WalkClient~json(r)
::method turns private
  use strict arg r
  if r["claims"] \== .nil then return r["claims"][1]["turnsOn"]~makeArray~makeString("L", " ")
  return "no claims in" .WalkClient~json(r)
/* what the sheet says goes to the rules, and they say what to offer */
::method remedy private
  expose c
  use strict arg state, want
  d = c~api("/api/decide/complaintRemedy", .ComplaintStory~with("parameters", .ComplaintStory~with("replacement", state)))[2]; self~check("the remedy", d["result"]["remedy"], want, "rules.decisions")
/* the mark of an answer. Cornerman keeps no answers, so the shop keeps this one under its mark */
::method mark private
  expose w
  use strict arg answer
  t = .WalkClient~json(answer); m = answer["mark"]; if m == .nil then return "NO-MARK"; if m~verify("ABCDEF0123456789-DE") > 0 then return "BAD-MARK"; x = SysMkDir(w"/kept"); s = .stream~new(w"/kept/"m".json"); s~open("write replace"); s~charOut(t || "0a"x); s~close; return m
/* the reminder program, as cron would start it. In place of a mail the sentence goes to a file, a new one each time */
::method remind private
  expose w c cases round
  use strict arg role, n
  if \var("round") then round = 0; round = round + 1; said = w"/said."round; x = SysMkDir(w"/cronhome"); f = w"/key.cases"; address system "chmod 600 '"f"'"
  e = 'HOME="'w'/cronhome" CORNERMAN_KEY_FILE="'f'" CORNERMAN_CACERT="'w'/tls.crt" CORNERMAN_URL=https://localhost:'c~read(w"/port")~strip 'REMIND_LOG="'w'/remind.log" SAID="'said'"'
  address system e 'rexx "'cases'/bin/remind.rex"' role "'cat >> ""$SAID""'"; a = c~read(said)~makeArray; self~check("reminders for" role, a~items, n); do t over a; say "        " t; end
