/* DeskReady.cls -- Cornerman desktop: questions that Cornerman answers with rules of its own, for which the person writes no
 * rules: VAT (plugin vat, rules chat) and effects (plugin effects; the models are ChatGPT's). The answers are shown as they
 * are given, with what Cornerman says about their limits (DR09). Nothing of a question is kept.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
::requires "DeskFault.cls"
::requires "DeskPage.cls"
::requires "DeskReader.cls"
::class DeskReady public subclass DeskReader
::constant module_version "0.1-dev29"
::constant module_lastChanged "2026-12-29"
::constant QUESTIONS "vat.sale vat.digital vat.invoice effects.customer effects.reputation effects.legal effects.security effects.intervention"
::attribute owner
::attribute tool get                   -- the question that is open, or ""
::attribute tool private set
::attribute answer get                 -- the last answer, or .nil
::attribute answer private set
::attribute words get                  -- the answer of effects.words, or .nil
::attribute words private set
::attribute whole get                  -- is the whole answer shown?
::attribute whole private set
::attribute wordsShown get
::attribute wordsShown private set
::attribute asked get                  -- VAT: facts that Cornerman asked for besides the form: a directory NAME .array(type, allowed)
::attribute asked private set
::attribute last private               -- the box as it was sent
::method init
  use strict arg owner
  self~owner = owner; self~words = .nil; self~clear
::method clear unguarded
  self~tool = ""; self~answer = .nil; self~whole = .false; self~wordsShown = .false; self~asked = .directory~new; self~last = ""
::method say private unguarded
  use strict arg words, tone = "amber"
  self~owner~said = words; self~owner~saidTone = tone
::method ask private unguarded
  use strict arg words, what, calls
  self~owner~askFor(words, "READY" what, calls)
::method isEffect private unguarded
  return self~tool~startsWith("effects.")
::method titleOf class
  use strict arg tool
  select case tool
    when "vat.sale" then return "VAT of a sale to the UK"
    when "vat.digital" then return "VAT of a digital product"
    when "vat.invoice" then return "VAT of an invoice"
    when "effects.customer" then return "What a conversation did to a customer"
    when "effects.reputation" then return "What a plan or a reply risks in public"
    when "effects.legal" then return "What your contracts and rules say to a plan"
    when "effects.security" then return "May this go ahead, or should somebody look first?"
    when "effects.intervention" then return "Did a measure help?"
    otherwise return tool
  end
::method aboutOf class
  use strict arg tool
  select case tool
    when "vat.sale" then return "A seller abroad sells to somebody in the UK: when the sale counts, whose VAT it is, the rate, the amount and the last day for the return."
    when "vat.digital" then return "A product that delivers itself, bought in one country and opened in another: is UK VAT or Australian GST due?"
    when "vat.invoice" then return "Works out the VAT of an invoice, or checks one, by the rounding rules of an EU country or the UK."
    when "effects.customer" then return "Finds a hard tone before a customer leaves, selling right after a warning, and sensitive information used to sell. It judges the service and not the customer."
    when "effects.reputation" then return "A status for each region, with its reasons, from what you know about the world and when you last looked."
    when "effects.legal" then return "Applies the rules and contracts that you send, and says which missing fact would settle it. It holds no law and gives no legal advice."
    when "effects.security" then return "Applies your own rules to what somebody wants to do, and to what you found out about it. What is not known never becomes a silent yes. It says nothing about the person, gives no score, and keeps nothing."
    when "effects.intervention" then return "From totals with and without the measure: did it go along with what you wanted, and did something else get worse? It never says that the measure was the cause."
    otherwise return ""
  end
/* the form of a VAT question: name|type|words. L is a line that may come again. */
::method form private unguarded
  select case self~tool
    when "vat.sale" then f = .resources["SALE"]
    when "vat.digital" then f = .resources["DIGITAL"]
    when "vat.invoice" then f = .resources["INVOICE"]
    otherwise return .array~new
  end
  out = .array~new
  do l over f; parse var l n "|" t "|" w; out~append(.array~of(n, t, w)); end
  do n over self~asked~allIndexes~sort; if \self~inForm(out, n) then out~append(.array~of(n, self~asked[n][1], self~asked[n][2])); end
  return out
::method inForm private unguarded
  use strict arg f, n
  do x over f; if x[1] == n then return .true; end
  return .false
/* ---- the message box ---- */
::method boxHeight unguarded
  if self~tool == "" then return 0
  if self~isEffect then return 230
  return 178 + 20 * min(4, max(0, self~form~items - 5))
::method boxLabel unguarded
  return "Ask"
::method boxHint unguarded
  if self~isEffect then return "This is an example. Put your own case in its place."
  return "Fill in what you know. Leave the rest empty."
/* ---- what the person does ---- */
::method open unguarded
  use strict arg tool
  if wordPos(tool, self~QUESTIONS) = 0 then return
  self~clear; self~tool = tool
  if self~isEffect then if self~words == .nil then self~ask("Reading what it takes...", "WORDS", .array~of(.array~of("effects.words", .directory~new)))
  self~refill
::method refill unguarded              -- the box as this question needs it
  if self~tool == "" then return
  if self~last \== "" then do; self~owner~app~fillBox(self~last); return; end
  if self~isEffect then do; if self~words \== .nil then self~owner~app~fillBox(self~example); return; end
  t = ""; do x over self~form; if t \== "" then t = t || "0a"x; t = t || x[1] || ": "; end
  self~owner~app~fillBox(t)
::method example private unguarded
  e = self~words["examples"]; if \e~isA(.directory) then return ""
  t = self~first(e, self~tool~substr(9)); if t == "" then return ""
  return self~drawn(.JSON~new~fromJSON(t), 0)
::method drawn private unguarded       -- JSON as a person can read and change it: short things on one line
  use strict arg v, in
  nl = "0a"x; one = self~text(v)
  if one~length + in <= 88 | \(v~isA(.directory) | v~isA(.array)) then return one
  pad = " "~copies(in + 2); t = ""
  if v~isA(.array) then do
    do x over v; if t \== "" then t = t || "," || nl; t = t || pad || self~drawn(x, in + 2); end
    return "[" || nl || t || nl || " "~copies(in) || "]"
  end
  do k over v~allIndexes~sort; if t \== "" then t = t || "," || nl; t = t || pad || self~text(.JsonString~new(k)) || ":" self~drawn(v[k], in + 2); end
  return "{" || nl || t || nl || " "~copies(in) || "}"
::method act unguarded
  use strict arg verb, rest
  select case verb
    when "ready" then self~open(rest)
    when "whole" then self~whole = \self~whole
    when "words" then self~wordsShown = \self~wordsShown
    when "sources" then self~ask("Reading the rules and their sources...", "SOURCES", .array~of(.array~of("vat.rules", .directory~new)))
    when "agentready" then self~owner~app~taskFromPage(self~forAgent, "READY")
    otherwise nop
  end
::method forAgent private unguarded
  t = self~tool~substr(self~tool~pos(".") + 1)
  nl = "0a"x
  if self~tool == "effects.security" then return "Use my Cornerman to look at this before anything is done:" self~class~titleOf(self~tool) || ". Call effects.words with question security first, then effects.security. The rules are mine: take them from what I give you and make none up. Say in no call who the person is. Put a thing that you do not know in as UNKNOWN. Tell me for each action the status, the rule behind it, what must be done first and what is open. An ALLOW is no proof that all is well, and you do not carry out the action. The rules and the case are here:" || nl || nl
  if self~isEffect then return "Use my Cornerman to answer this:" self~class~titleOf(self~tool) || ". Call effects.words first, then effects." || t || ". Put names, addresses and what people wrote into none of the calls: codes only. Where you had to judge a tone or a mood, tell me what you put and why. Tell me the status, the reasons, and what it says it does not know. The case is in this file or text:" || nl || nl
  return "Use my Cornerman to work this out:" self~class~titleOf(self~tool) || ". Call" self~tool || ". Ask me for the facts that it needs and that you cannot find. Tell me the result, the rules behind it and its warnings. Say that nobody with knowledge of VAT has checked these rules yet, when the answer says so. These are the facts:" || nl || nl
::method pressed unguarded
  use strict arg text
  self~whole = .false; self~last = text~changeStr("0d"x, "")
  signal on syntax name odd
  if self~isEffect then r = self~caseOf(text); else r = self~requestOf(text)
  signal off syntax
  self~answer = .nil
  self~ask("Asking...", "ANSWER", .array~of(.array~of(self~tool, self~args("request", r))))
  return
odd:
  .DeskFault~announce("DeskReady~pressed", rc, sigl, condition("O"), condition("D"))
  w = "That cannot be read."; if condition("A")~isA(.array) then if condition("A")~items > 0 & condition("O")~code = 93.900 then w = condition("A")[1]
  self~say(w)
::method caseOf private unguarded
  use strict arg text
  signal on syntax name no
  d = .JSON~new~fromJSON(text~changeStr("0d"x, " ")~changeStr("0a"x, " ")~strip)
  signal off syntax
  if d~isA(.directory) then return self~text(d)
no:
  if condition("O") \== .nil then .DeskFault~announce("DeskReady~caseOf", rc, sigl, condition("O"), condition("D"))
  raise syntax 93.900 array("The case cannot be read. It has to keep the form of the example: names in quotes, a comma between two things, and every bracket closed.")
::method requestOf private unguarded   -- the form as the JSON that the tool takes
  use strict arg text
  form = self~form; names = ""; do x over form; names = names x[1]; end
  f = self~fields(text, names~strip); d = .directory~new
  do x over form
    n = x[1]
    if n == "line" then do; d["lines"] = self~linesOf(f); iterate; end
    v = self~given(f, n); if v == "" then iterate
    into = d; key = n
    if n~startsWith("stated") then do; if d["stated"] == .nil then d["stated"] = .directory~new; into = d["stated"]; key = n~substr(7)~lower; end
    into[key] = self~valued(n, x[2], v)
  end
  return self~text(d)
::method valued private unguarded
  use strict arg name, type, v
  select case type
    when "BOOLEAN" then do
      if self~isYes(v) then return .JSONBoolean~true
      if self~isNo(v) then return .JSONBoolean~false
      raise syntax 93.900 array("`" || name || "` takes yes or no.")
    end
    when "NUMBER" then do
      v = v~changeStr(",", ""); if \datatype(v, "N") | v~upper~pos("E") > 0 then raise syntax 93.900 array("`" || name || "` takes a number.")
      return self~number(v)
    end
    when "CODE" then return .JsonString~new(v~upper)
    otherwise return .JsonString~new(v)
  end
::method number private unguarded      -- as JSON writes one
  use strict arg v
  v = v~strip~strip("L", "+"); s = ""; if v~left(1) == "-" then do; s = "-"; v = v~substr(2)~strip; end
  v = v~strip("L", "0"); if v == "" | v~left(1) == "." then v = "0" || v
  return s || v~strip("T", ".")
::method linesOf private unguarded     -- "45 STANDARD", "2 x 45 STANDARD", "2 x 45 19"
  use strict arg f
  out = .array~new; if f["line"] == .nil then return out
  do l over f["line"]
    if l == "" then iterate
    d = .directory~new; t = l~space(1)
    if wordPos(t~word(2)~lower, "x *") > 0 then do; d["quantity"] = self~valued("line", "NUMBER", t~word(1)); t = t~subWord(3); end
    p = t~word(1); c = t~subWord(2)~strip~strip("T", "%")~strip
    if p == "" | c == "" | c~words > 1 then raise syntax 93.900 array("A line is a price and what stands after it, such as `" || self~lineLike || "`.")
    d["price"] = self~valued("line", "NUMBER", p)
    if self~tool == "vat.invoice" then d["rate"] = self~valued("line", "NUMBER", c); else d["category"] = .JsonString~new(c~upper)
    out~append(d)
  end
  return out
::method lineLike private unguarded
  if self~tool == "vat.invoice" then return "2 x 45.00 19"
  return "2 x 45.00 STANDARD"
/* ---- answers ---- */
::method came unguarded
  use strict arg what, answers
  a = answers[1]
  if \a["OK"] then do
    t = a["WORDS"]
    if a["CODE"] == "NO_RULES" & a["AWAY"] \== .nil then t = "That does not answer at the moment. Try it again."
    else if a["CODE"] == "NO_RULES" then do; t = "Your Cornerman does not offer the VAT questions."; if self~isEffect then t = "Your Cornerman does not offer the questions about effects."; t = t "The rest of this page works without them."; end
    self~say(t); return
  end
  select case what
    when "WORDS" then do; self~words = a["DATA"]; if self~last == "" then self~refill; end
    when "SOURCES" then do; d = .directory~new; d["SOURCES"] = a["DATA"]; self~answer = d; end
    when "ANSWER" then do
      self~answer = a["DATA"]
      more = 0
      do m over self~list(a["DATA"], "missing")
        n = self~first(m, "parameter"); if n == "" | n~words > 1 | self~inForm(self~form, n) then iterate
        ty = self~first(m, "type"); al = self~first(m, "allowed"); if ty == "BOOLEAN" then al = "yes or no"; if ty == "STRING" & al~pos(",") > 0 then ty = "CODE"
        self~asked[n] = .array~of(ty, al); self~last = self~last~strip("T", "0a"x) || "0a"x || n || ": "; more = more + 1
      end
      if more > 0 then self~owner~app~fillBox(self~last, .true)
    end
    otherwise nop
  end
/* ---- what the page shows ---- */
::method blocks unguarded
  B = .DeskBlock; out = .array~new
  if self~tool == "" then return self~listBlocks
  out~append(B~new("LINKS", , , .array~of(.array~of("All ready questions", "d readylist"))))
  out~append(B~new("H1", self~class~titleOf(self~tool)))
  out~append(B~new("PARA", self~class~aboutOf(self~tool)))
  if self~owner~said \== "" then out~append(B~new("CARD", self~owner~said, self~owner~saidTone))
  if self~answer \== .nil then out~appendAll(self~answerBlocks(self~answer))
  if \self~isEffect then do
    out~append(B~new("H2", "What it needs"))
    do x over self~form; out~append(B~new("POINT", "`" || x[1] || "`" x[3])); end
    out~append(B~new("CARD", "It is not tax advice. Somebody who knows VAT has to look at the rules before they are used for real sales.", "amber"))
  end
  else do
    out~append(B~new("SOFT", "An agent can read a conversation or a contract and put it into this form for you. Codes only: never put in what a person wrote, a name or an address."))
    if self~wordsShown & self~words \== .nil then out~appendAll(self~wordBlocks)
  end
  l = .array~of(.array~of("Work it out with my agent", "d agentready"))
  if self~isEffect then do; w = "Show the words that it knows"; if self~wordsShown then w = "Hide the words"; if self~words \== .nil then l~append(.array~of(w, "d words")); end
  else l~append(.array~of("The rules and their sources", "d sources"))
  out~append(B~new("LINKS", , , l))
  return out
::method listBlocks private unguarded
  B = .DeskBlock; out = .array~new
  out~append(B~new("LINKS", , , .array~of(.array~of("All decisions", "d list"))))
  out~append(B~new("H1", "Ready questions"))
  out~append(B~new("PARA", "Fixed rules answer these, no language model takes part, and nothing that you ask is kept. Cornerman brings the rules; only for contracts and for what may go ahead you send your own with the question."))
  if self~owner~said \== "" then out~append(B~new("CARD", self~owner~said, self~owner~saidTone))
  do t over self~QUESTIONS~makeArray(" ")
    if t == "vat.sale" then out~append(B~new("H2", "VAT")); if t == "effects.customer" then out~append(B~new("H2", "Effects"))
    out~append(B~new("CARD", self~class~aboutOf(t), , .array~of(.array~of("Open", "d ready" t, .false)), self~class~titleOf(t)))
  end
  return out
::method wordBlocks private unguarded
  B = .DeskBlock; out = .array~new; all = self~words["words"]; if \all~isA(.directory) then return out
  out~append(B~new("H2", "The words that it knows")); t = ""
  do k over all~allIndexes~sort
    if t \== "" then t = t || "0a0a"x; t = t || k
    if all[k]~isA(.directory) then do w over all[k]~allIndexes~sort; t = t || "0a"x || "  " || w || "  " || all[k][w]~string; end
  end
  out~append(B~new("CODE", t))
  return out
::method answerBlocks private unguarded
  use strict arg a
  B = .DeskBlock; out = .array~new
  if a["SOURCES"] \== .nil then return out~~append(B~new("H2", "The rules and their sources"))~~append(B~new("CODE", self~drawn(a["SOURCES"], 0)))
  if self~tool == "effects.security" & self~rows(a, "actions")~items > 0 then return self~actionBlocks(a)
  st = self~first(a, "status"); title = self~first(a, "inWords"); l = .array~new; tone = "steel"
  if wordPos(st, "HOLD BLOCKED ADVERSE") > 0 then tone = "red"
  if wordPos(st, "NEEDS GAP INVALID NOT_CHECKED REVIEW_REQUIRED CONDITIONAL MIXED_EFFECTS NO_RULE NOT_ASSESSED WARN CAUTION HOLD_REFRESH_REQUIRED") > 0 then tone = "amber"
  if title == "" then select case st
    when "DONE" then title = self~vatTitle(a)
    when "NEEDS" then title = "It depends on more facts"
    when "GAP" then title = "The rules do not say"
    when "INVALID" then title = "Something is missing or not right"
    when "NOT_CHECKED" then title = "This was not checked"
    otherwise title = st~lower~translate(" ", "_")~strip
  end
  if self~first(a, "why") \== "" & st \== "NEEDS" then l~append(self~said(self~first(a, "why")))
  do v over self~list(a, "invalid")
    if \v~isA(.directory) then do; l~append(self~said(v~string)); iterate; end
    t = "`" || self~first(v, "field") || "`" self~first(v, "problem why") || "."; u = ""; do x over self~list(v, "use"); u = u || "," x; end; if u \== "" then t = t "One of:" u~substr(3) || "."
    l~append(t)
  end
  do m over self~list(a, "missing"); l~append("`" || self~first(m, "parameter") || "`" self~allowedOf(m)); end
  if self~first(a, "says") \== "" then l~append(self~said(self~first(a, "says")))
  if st == "DONE" & \self~isEffect then l~appendAll(self~vatLines(a))
  do c over self~list(a, "countries")
    t = self~first(c, "tax") || ":"; w = self~first(c, "says inWords why")
    if w == "" then do; w = "not due"; if self~yes(c, "charge") then w = "due"; if self~first(c, "answer") == "NEEDS" then w = "it depends on more facts"; end
    l~append(t w || "."); do m over self~list(c, "missing"); l~append("`" || self~nameHere(self~first(m, "parameter")) || "`" self~allowedOf(m)); end
  end
  do f over self~list(a, "findings")
    t = self~first(f, "inWords message reason code"); e = ""; do x over self~list(f, "events"); e = e || ", `" || x || "`"; end
    if e \== "" then t = t "(" || e~substr(3) || ")"; if t \== "" then l~append(t)
  end
  do f over self~list(a, "missingFacts"); l~append("Missing: `" || self~first(f, "fact") || "`. When it is true:" self~plain(self~first(f, "ifTrue")) || ". When it is false:" self~plain(self~first(f, "ifFalse")) || "."); end
  do r over self~list(a, "regions")
    if \r~isA(.directory) then iterate
    l~append(self~said(self~first(r, "region id") || ":" self~plain(self~first(r, "inWords status")))); do f over self~list(r, "findings"); l~append(self~first(f, "inWords detail code")); end
  end
  do m over self~list(a, "main")~copy~~appendAll(self~list(a, "mustNotWorsen"))
    t = self~plain(self~first(m, "outcome")) || ":"; if self~first(m, "withPercent") \== "" then t = t self~first(m, "withPercent") || "% with the measure," self~first(m, "withoutPercent") || "% without."
    l~append(t self~first(m, "inWords"))
  end
  t = ""; do x over self~list(a, "mayAlsoExplain"); t = t || "," self~plain(x~string); end; if t \== "" then l~append("This may explain it too:" t~substr(3) || ".")
  do r over self~list(a, "rules"); if r~isA(.directory) then if self~first(r, "reason") \== "" then l~append(strip(self~first(r, "source") self~first(r, "clause")) || ":" self~first(r, "reason") || "," self~plain(self~first(r, "result")) || "."); end
  do k over .array~of("warnings", "duties", "contradict"); do x over self~list(a, k); t = x; if x~isA(.directory) then t = self~first(x, "inWords message reason text"); if t~string \== "" then l~append(self~said(t~string)); end; end
  do k over .array~of("matchedNothing", "factsNotUsed", "notSaid"); t = ""
    do x over self~list(a, k); w = x; if x~isA(.directory) then w = self~first(x, "inWords word name fact"); t = t || ", `" || w || "`"; end
    if t \== "" then l~append(.array~of("These met nothing. Look for a word spelt in two ways:", "These facts were not used:", "Nothing was said about:")[wordPos(k, "matchedNothing factsNotUsed notSaid")] t~substr(3) || ".")
  end
  title = title~left(1)~upper || title~substr(2)
  out~append(B~new("CARD", l~makeString("L", "0a"x), tone, , title~strip("T", ".")))
  src = self~list(a, "sources")~copy; if self~first(a, "source") \== "" then src~append(self~first(a, "source"))
  do x over src; if \x~isA(.directory) then out~append(B~new("POINT", "Source:" x)); end
  by = ""; if a["rules"]~isA(.directory) then by = self~first(a["rules"], "checkedBy"); if by \== "" then out~append(B~new("SOFT", self~said("Checked by" by), "amber"))
  if self~first(a, "advice") \== "" then out~append(B~new("SOFT", self~first(a, "advice")))
  w = "Show the whole answer"; if self~whole then w = "Hide the whole answer"
  out~append(B~new("LINKS", , , .array~of(.array~of(w, "d whole"))))
  if self~whole then out~append(B~new("CODE", self~drawn(a, 0)))
  return out
::method actionBlocks private unguarded -- effects.security: each action by itself, in the order in which it was sent (RS06)
  use strict arg a
  B = .DeskBlock; out = .array~new
  do x over self~rows(a, "actions")
    st = self~first(x, "status"); tone = "amber"; if wordPos(st, "HOLD REJECT") > 0 then tone = "red"; if st == "ALLOW" then tone = "steel"
    l = .array~of(self~said(self~first(x, "inWords status")))
    do w over self~rows(x, "because"); t = "Your rule `" || self~first(w, "rule") || "` says" self~plain(self~first(w, "says")); if self~first(w, "reason") \== "" then t = t || ":" self~first(w, "reason"); f = self~listed(w, "findings"); if f \== "" then t = t "(found:" f || ")"; l~append(self~said(t)); end
    f = self~listed(x, "require"); if f \== "" then l~append("**First:**" f || ".")
    do o over self~rows(x, "open"); t = "Open: your rule `" || self~first(o, "rule") || "` would say" self~plain(self~first(o, "wouldSay")) || ". Not known:" self~listed(o, "missing"); l~append(self~said(t)); end
    b1 = B~new("CARD", l~makeString("L", "0a"x), tone, , self~big(self~plain(self~first(x, "does id")))); b1~state = self~big(self~plain(st)); out~append(b1)
  end
  l = .array~new
  do k over .array~of("findingsNotUsed|Found, but no rule asks for it:", "detailsNotUsed|Details that no rule asks for:", "findingsNotGiven|A rule asks for it, and you sent nothing about it:", "findingsOutOfTime|Too old or too early to count:")
    parse var k n "|" w; f = self~listed(a, n); if f \== "" then l~append(w f || ".")
  end
  if l~items > 0 then out~append(B~new("CARD", l~makeString("L", "0a"x), , , "Look for a word spelt in two ways"))
  if self~first(a, "note") \== "" then out~append(B~new("SOFT", self~first(a, "note")))
  w = "Show the whole answer"; if self~whole then w = "Hide the whole answer"
  out~append(B~new("LINKS", , , .array~of(.array~of(w, "d whole")))); if self~whole then out~append(B~new("CODE", self~drawn(a, 0)))
  return out
::method big private unguarded
  use strict arg t
  return t~left(1)~upper || t~substr(2)
::method listed private unguarded      -- codes as words, with commas
  use strict arg d, key
  t = ""; do x over self~list(d, key); w = x; if x~isA(.directory) then w = self~first(x, "inWords name what id"); t = t || "," self~plain(w~string); end
  return t~substr(3)
::method said private unguarded
  use strict arg t
  t = t~left(1)~upper || t~substr(2); if wordPos(t~right(1), ". ? !") = 0 then t = t || "."
  return t
::method plain private unguarded       -- a code as words
  use strict arg t
  if t \== t~upper then return t
  return t~lower~translate(" ", "_")
::method nameHere private unguarded    -- the tool asks for a fact by the name in its rules; the form has the name that the tool takes
  use strict arg n
  if self~tool \== "vat.digital" then return n
  select case n
    when "customerIsBusiness" then return "buyerIsBusiness"
    when "customerVatNumber" then return "buyerVatNumber"
    when "turnover" then return "turnoverAU"
    otherwise return n
  end
::method allowedOf private unguarded
  use strict arg m
  if self~first(m, "type") == "BOOLEAN" then return "yes or no"
  return self~first(m, "allowed type")
::method vatTitle private unguarded
  use strict arg a
  if self~first(a, "verdict") \== "" then do                -- a check of an invoice
    if self~first(a, "verdict") == "WRONG" then return "The amount is not right"
    return "The amount is right"
  end
  s = a; if a["amounts"]~isA(.directory) then s = a["amounts"]
  c = self~first(a, "currency"); if c \== "" then c = " " || c; else if self~tool == "vat.sale" then c = " pounds"
  if self~first(s, "vat") \== "" then return "VAT" self~first(s, "vat") || c || ":" self~first(s, "net") "without it," self~first(s, "gross") "with it"
  if self~first(a, "says") \== "" then return self~first(a, "says")
  if a["countries"] \== .nil then do; n = ""; do x over self~list(a, "countries"); if self~yes(x, "charge") then n = n "and" self~first(x, "tax"); end; if n == "" then return "Nothing to charge"; return "Charge" n~subWord(2); end
  return "Worked out"
::method vatLines private unguarded
  use strict arg a
  l = .array~new
  who = self~first(a, "accounts"); if who \== "" then l~append("Who accounts for it:" self~plain(who) || ".")
  do r over self~list(a, "rates"); l~append(self~plain(self~first(r, "category")) || ":" self~first(r, "rate") || "%."); end
  if a["amounts"]~isA(.directory) then do r over self~list(a["amounts"], "rates"); l~append("At" self~first(r, "rate") || "%:" self~first(r, "vat") "on" self~first(r, "net") || "."); end
  if a["expected"]~isA(.directory) then l~append("Right would be: VAT" self~first(a["expected"], "vat") || "," self~first(a["expected"], "net") "without it," self~first(a["expected"], "gross") "with it.")
  do p over self~list(a, "parts")
    t = "It counts on" self~first(p, "taxPoint"); if self~first(p, "why") \== "" then t = t "(" || self~first(p, "why") || ")"
    if p["period"]~isA(.directory) then t = t || ", in the VAT period to" self~first(p["period"], "to") || ". The return and the money are due on" self~first(p["period"], "due")
    l~append(t || ".")
  end
  if self~first(a, "register") \== "" then if self~first(a, "register") \== "DONE" then l~append("Registering:" self~plain(self~first(a, "register")) || ".")
  return l
::resource SALE
sellerInBusiness|BOOLEAN|Do you sell to earn an income, also as a side job? yes or no
supply|CODE|GOODS or SERVICES
supplied|TEXT|the day the goods were sent or the service was done, YYYY-MM-DD
prices|CODE|GROSS (VAT is in them) or NET
line|L|a price and a category, such as `2 x 45.00 STANDARD`; one line for each. Categories: STANDARD, FOOD, BOOK_PRINTED, CHILD_CLOTHES, CYCLE_HELMET, SANITARY, CHILD_CAR_SEAT, MOBILITY_AID, NICOTINE_PATCH, INSURANCE, FINANCE, GOLD, INVESTMENT_GOLD
registeredFrom|TEXT|the day you are registered for UK VAT from, if you are
::END
::resource DIGITAL
sellerInBusiness|BOOLEAN|Do you sell to earn an income? yes or no
buyerIn|CODE|the country of the buyer, two letters: GB, AU
viewerIn|CODE|the country where it is opened, two letters
buyerIsBusiness|BOOLEAN|yes or no
buyerVatNumber|BOOLEAN|Did the buyer give a VAT number? yes or no
marketplace|BOOLEAN|Is it sold through a marketplace? yes or no
turnoverAU|NUMBER|your sales to Australia in 12 months, in A$
day|TEXT|the day of the sale, YYYY-MM-DD
::END
::resource INVOICE
country|CODE|two letters: GB for the UK, EL for Greece
prices|CODE|NET or GROSS (VAT is in them)
line|L|a price and its rate, such as `2 x 45.00 19`; one line for each
day|TEXT|the day of the invoice, YYYY-MM-DD
seller|CODE|for the UK: INVOICE_TRADER or RETAILER
statedVat|NUMBER|to check an invoice: the VAT that stands on it
statedNet|NUMBER|to check: its amount without VAT
statedGross|NUMBER|to check: its amount with VAT
::END
