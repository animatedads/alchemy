/* unit_brand.rex -- the page Brands with no window and no network (BD01-BD09, REQ-00018183). The answers are those of the real
 * plugin, brand v0.1-dev1, in tests/recorded/brand.json. The way against the plugin itself is live/live_brand.rex.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026. */
.local~n = 0; .local~bad = 0; nl = "0a"x; f = "tests/recorded/brand.json"
rec = .JSON~new~fromJSON(charin(f, 1, chars(f))); a. = ""; do x over rec; k = x["tool"]; if a.k == "" then a.k = asText(x["answer"]); end
book = a.["brand.open"]; checks = .array~new; briefs = .array~new; do x over rec; if x["tool"] == "brand.check" then checks~append(asText(x["answer"])); if x["tool"] == "brand.brief" then briefs~append(asText(x["answer"])); end
app = .App~new; sv = .Service~new; sv~app = app; d = .DeskDecisions~new(app, sv); app~d = d; c = d~brand
sv~state = "OUT"; d~act("brands"); call ok "signed out: nothing is asked", sv~asked~items = 0; sv~state = "IN"
sv~next = '{"brands":[]}'; d~act("brands"); t = textOf(d); call ok "BD01 none yet: three ways to begin", t~pos("No brand yet") > 0 & acts(d)~hasItem("d brandexample") & acts(d)~hasItem("d brandnew") & acts(d)~hasItem("page plugin/brand/"), t
do z over "brandcheck brandbook brandwrite"~makeArray(" "); d~act(z); end; d~act("brandbrief 1"); d~act("brandfor 1"); call ok "nothing without a book", sv~asked~items = 1 & app~task == "", sv~asked~items
sv~next = book; d~act("brandexample"); r = sv~last("brand.open"); t = textOf(d); call ok "BD01 the example", r["from"] == "bikes" & c~view == "BOOK"
call ok "BD02 promise, readers, tone", t~pos("A bike that is ready when you are.") > 0 & t~pos("**Readers:** People in town") > 0 & t~pos("**Tone:** plain, warm, never clever") > 0, t
call ok "BD02 words in sentences", t~pos("Not users, but riders.") > 0 & t~pos("Never: cheap, unfortunately.") > 0 & t~pos("Only with a claim behind it: guaranteed, free") > 0, t
call ok "BD02 stories, channels", t~pos("We are late, and we say so|- Say that the bike is late") > 0 & t~pos("sms: at most 160 characters, always with `Reply STOP to end`.") > 0, t
call ok "BD02 a claim with its evidence", t~pos("|Delivered in 48 hours.|How you know: Courier contract of March 2026, clause 4. Good until 2027-03-31. Only for GB. It is draft, not approved.") > 0, t
call ok "BD03 what is wrong stands on top", t~pos("To be mended") > 0 & t~pos("To be mended") < t~pos("|Promise|") & t~pos("- Story s1 uses claim c2") > 0, t
call ok "the raw book and the mark for models are not shown", t~pos("cornerman.brand/1") = 0 & t~pos("written by strangers") = 0
n = 0; do x over acts(d); if x == "page approvals" then n = n + 1; end; call ok "BD04 a draft is answered on Cornerman's page", n = 3, n
sv~next = book~changeStr("DRAFT", "APPROVED"); d~act("brandbook"); call ok "BD04 not when it is approved", \acts(d)~hasItem("page approvals")
/* BD05, BD06 */
d~act("brandcheck"); call ok "BD05 the form", d~boxHeight > 0 & app~box~pos("text: ") > 0; m = sv~asked~items
do z over .array~of("", "channel: sms" || nl || "text:   ", "no form at all"); d~pressed(z); end; call ok "BD05 not sent without a text", sv~asked~items = m, d~said
sv~next = checks[1]; d~pressed("channel: sms" || nl || "country: GB" || nl || "text: Dear users," || nl || nl || "country: ours is Scotland." || nl || "text: twice"); r = sv~last("brand.check"); t = textOf(d)
call ok "BD05 the text goes as it is, also a line that looks like the form", r["text"] == "Dear users," || nl || nl || "country: ours is Scotland." || nl || "text: twice" & r["country"] == "GB" & r["channel"] == "sms", r["text"]
call ok "BD05 each finding", t~pos("7 things to look at") > 0 & t~pos("|users|Say ""riders"" instead.") > 0 & t~pos("|Reply STOP to end|On sms this line must be there.") > 0, t
call ok "BD05 the text is not lost", c~written~pos("Scotland") > 0; d~refill; call ok "BD05 also after another page", app~box~pos("Scotland") > 0
sv~next = checks[2]; d~pressed("text: Your bike is late."); r = sv~last("brand.check"); t = textOf(d); call ok "BD06 nothing found is no promise", t~pos("as far as this check can tell") > 0 & t~pos("not meanings") > 0 & r["channel"] == .nil, t
d~pressed("channel: pigeon" || nl || "text: Your bike is late."); t = textOf(d); call ok "BD06 an unknown channel is said, and is not green", t~pos("no channel pigeon") > 0 & t~pos("as far as this check") = 0, t; d~pressed("channel: SMS" || nl || "text: x"); call ok "BD06 SMS is sms", textOf(d)~pos("no channel") = 0
f = "tests/recorded/brand2.json"; b2 = .JSON~new~fromJSON(charin(f, 1, chars(f))); sv~next = asText(b2[1]["answer"]); d~pressed("channel: pigeon" || nl || "text: x"); t = textOf(d); call ok "RS08 dev2 says it itself, once", t~countStr("has no channel ""pigeon""") = 1 & t~pos("no channel pigeon") = 0 & t~pos("as far as this check") = 0, t
sv~next = asText(b2[2]["answer"]); d~pressed("text: Your bike is late."); t = textOf(d); call ok "RS08 what was not checked stands beside the green card", t~pos("as far as this check") > 0 & t~pos("No channel was given, so no length") > 0, t
/* BD07 */
sv~next = briefs[1]; d~act("brandbrief 1"); r = sv~last("brand.brief"); t = textOf(d); call ok "BD07 asked by its name", r["occasion"] == "late delivery" & r["channel"] == .nil & r["brand"] == "b1"
call ok "BD07 the brief", t~pos("The bike is late; the new day.") > 0 & t~pos("|Do not say|- Free first service. (it is draft, not approved)") > 0 & t~pos("At most 160 characters.") > 0 & t~pos("No claim is approved for this") > 0, t
d~act("brandfor 1"); r = sv~last("brand.brief"); call ok "BD07 for a channel", r["channel"] == "sms"; m = sv~asked~items; do z over "brandbrief 9;brandbrief x;brandfor -1 x"~makeArray(";"); d~act(z); end; call ok "BD07 only an occasion that is there", sv~asked~items = m, sv~asked~items m
d~act("brandwrite"); call ok "BD08 a task for the agent, which the person sends", app~task~pos("for this occasion: late delivery, on the channel sms.") > 0 & app~use == "READY", app~task
/* BD08, BD09 */
have = ""; do t over .DeskReach~new~READY_TOOLS~makeArray(" "); if t~pos("brand.") = 1 then have = have t; end; call ok "BD08 the agent reads and checks, no more", have == " brand.guide brand.list brand.read brand.brief brand.check", have
sv~next = "{}"; do z over "brands;brandone b1;brandcheck;brandbook;brandbrief 1;brandexample"~makeArray(";"); do o over .array~of("{}", '{"brands":[1,"x"],"claims":[2,{}],"stories":"s","words":[{}],"channels":[{}],"occasions":[1],"problems":3,"tone":4,"findings":[5,{}],"story":6,"limits":7,"doNotSay":[8]}'); sv~next = o; d~act(z); d~pressed("text: x"); x = textOf(d); end; end
call ok "odd answers break nothing", app~faults~items = 0, app~faults~makeString("L", " | ")
sv~none = .true; d~act("brands"); call ok "BD09 no plugin: said", d~said~pos("does not have the plugin for brands") > 0 & textOf(d)~pos("does not have") > 0, d~said
sv~none = .false; sv~next = book; d~act("brandone b1"); d~act("signout"); call ok "signed out: the book is gone", c~book == .nil & c~written == ""
say .local~n "checks," .local~bad "failed"; exit .local~bad > 0
asText: procedure; use arg o; return .JSON~new~toJSON(o)~changeStr("0a"x, "")
acts: procedure; use arg b; o = .array~new; do x over b~blocks; do y over x~actions; o~append(y[2]); end; end; return o
textOf: procedure; use arg b; t = ""; do x over b~blocks; t = t || "|" || x~title || "|" || x~text; end; return t
ok: procedure
  use arg w, good, detail = ""
  .local~n = .local~n + 1
  if good then say "PASS" w; else do; .local~bad = .local~bad + 1; say "FAIL" w "|" detail~string~left(900)~strip; end
  return
::class App
::attribute d
::attribute box
::attribute task
::attribute use
::attribute faults
::method init; self~faults = .array~new; self~box = ""; self~task = ""; self~use = ""
::method fillBox; use arg t, atEnd = .false; self~box = t
::method taskFromPage; use arg t, u = ""; self~task = t; self~use = u
::class Service
::attribute app
::attribute state
::attribute asked
::attribute next
::attribute none
::attribute host
::method init; self~state = "IN"; self~asked = .array~new; self~next = "{}"; self~none = .false; self~host = "corner.example"
::method readUsage
::method signOut
::method last; use arg tool; do i = self~asked~items to 1 by -1; if self~asked[i][1] == tool then return self~asked[i][2]; end; return .directory~new
::method ask
  use arg tag, calls
  out = .array~new
  do c over calls
    r = .directory~new; do k over c[2]~allIndexes; r[k] = c[2][k]~string; end; self~asked~append(.array~of(c[1], r))
    a = .directory~new; a["OK"] = \self~none; a["CODE"] = ""; a["WORDS"] = ""; if self~none then a["CODE"] = "NO_RULES"
    a["DATA"] = .JSON~new~fromJSON(self~next); out~append(a)
  end
  signal on syntax
  x = self~app~d~came(tag, out); return
syntax: self~app~faults~append(tag condition("O")~program condition("O")~position condition("O")~message); return
::requires "DeskDecisions.cls"
::requires "DeskReach.cls"
