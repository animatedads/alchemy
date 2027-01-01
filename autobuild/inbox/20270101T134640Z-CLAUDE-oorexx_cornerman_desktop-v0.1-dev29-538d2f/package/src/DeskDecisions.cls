/* DeskDecisions.cls -- Cornerman desktop: the Decisions page. A person's business rules as questions with an answer:
 * the list, a try, the cases that no rule covers, and the way into the person's code. Every decision, reason, hole and
 * choice shown here is Cornerman's own, asked through DeskService; there is no rule logic in this file.
 * The app never chooses, releases, closes a review or answers for a person, and never touches a key.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::requires "DeskFault.cls"
::requires "json.cls"
::requires "DeskPage.cls"
::requires "DeskService.cls"
::requires "DeskReader.cls"
::requires "DeskRules.cls"
::requires "DeskReady.cls"
::requires "DeskCases.cls"
::requires "DeskBrand.cls"
::requires "DeskMatters.cls"
::class DeskDecisions public subclass DeskReader
::constant module_version "0.1-dev29"
::constant module_lastChanged "2026-12-29"
::constant LANGUAGES "python Python javascript JavaScript php PHP oorexx ooRexx curl curl"
::attribute app
::attribute service
::attribute place get                  -- LIST ONE HOLE
::attribute busy get                   -- what is being asked, in words, or ""
::attribute names                      -- the endpoints, as directories
::attribute one                        -- the endpoint that is open
::attribute stage                      -- the stage a try asks
::attribute takes                      -- its parameters: .array(name, type, words, required)
::attribute tried                      -- the last answer to a try, or .nil
::attribute values                     -- the values of the last try, as JSON text
::attribute answers                    -- the person's answers to open questions, for this case only: a directory
::attribute asks                       -- open questions that are answered in the box: as takes
::attribute hole                       -- the answer that holds the hole, or .nil
::attribute choice                     -- the person's choice of the hole's, or .nil
::attribute kept                       -- the answers that must stay, as Cornerman gave them (rules plugin dev12), or .nil
::attribute keptWhy                    -- why they could not be read, or ""
::attribute showKept                   -- those that hold are shown too
::attribute keep                       -- what the person is asked to keep: a directory NAME PARAMETERS ANSWERS RESULT, or .nil
::attribute drop                       -- the name of the kept answer that is about to be taken away, or ""
::attribute skipped                    -- holes put aside: ids
::attribute said                       -- a sentence on top of the page, or ""
::attribute saidTone
::attribute desk get                   -- DeskRules: rules, releases, reviews
::attribute ready get                  -- DeskReady: VAT and effects
::attribute matters get                -- DeskMatters: sheets, and matters that were argued
::attribute brand get                  -- DeskBrand: the person's brands
::attribute cases get                  -- DeskCases: complaints, referrals and other cases
::method init
  expose place busy ask desk ready cases brand matters
  use strict arg app, service
  self~app = app; self~service = service
  desk = .DeskRules~new(self); ready = .DeskReady~new(self); cases = .DeskCases~new(self); brand = .DeskBrand~new(self); matters = .DeskMatters~new(self)
  place = "LIST"; busy = ""; ask = 0
  self~names = .nil; self~one = .nil; self~stage = ""; self~takes = .array~new; self~tried = .nil
  self~forget
  self~hole = .nil; self~choice = .nil; self~skipped = ""; self~said = ""; self~saidTone = "amber"
  self~kept = .nil; self~keptWhy = ""; self~showKept = .false; self~keep = .nil; self~drop = ""
::method forget private unguarded       -- answers belong to one case
  self~keep = .nil; self~drop = ""
  self~values = "{}"; self~answers = .directory~new; self~asks = .array~new
/* ---- what the message box is for ---- */
::method boxHeight unguarded
  expose place busy
  if self~service~state \== "IN" then return 0
  if place == "DESK" then return self~desk~boxHeight
  if place == "READY" then return self~ready~boxHeight
  if place == "CASES" then return self~cases~boxHeight
  if place == "BRAND" then return self~brand~boxHeight
  if place == "MATTER" then return self~matters~boxHeight
  n = self~takes~items + self~asks~items
  if place == "ONE" & n > 0 then return 118 + 20 * min(4, max(0, n - 2))
  if place == "HOLE" & self~choice \== .nil then return 118
  return 0
::method boxLabel unguarded
  expose place
  if place == "DESK" then return self~desk~boxLabel
  if place == "READY" then return self~ready~boxLabel
  if place == "CASES" then return self~cases~boxLabel
  if place == "BRAND" then return self~brand~boxLabel
  if place == "MATTER" then return self~matters~boxLabel
  if place == "HOLE" then return "Put it in"
  return "Ask"
::method boxHint unguarded
  expose place
  if place == "DESK" then return self~desk~boxHint
  if place == "READY" then return self~ready~boxHint
  if place == "CASES" then return self~cases~boxHint
  if place == "BRAND" then return self~brand~boxHint
  if place == "MATTER" then return self~matters~boxHint
  if place == "HOLE" then return "Say where this answer comes from. It is kept with the rule."
  return "Fill in what you know. Leave the rest empty."
/* ---- asking ---- */
::method enter unguarded               -- the page is opened
  expose place
  self~said = ""
  if self~service~state == "IN" & self~names == .nil then self~readList
  if self~service~state == "IN" then self~service~readUsage
::method askFor unguarded
  expose busy ask
  use strict arg words, what, calls
  ask = ask + 1; busy = words
  self~service~ask(ask what, calls)
::method readList unguarded
  expose place
  place = "LIST"; self~one = .nil; self~tried = .nil; self~hole = .nil; self~choice = .nil
  self~askFor("Reading your decisions...", "LIST", .array~of(.array~of("rules.endpoints", .directory~new)))
::method refresh unguarded             -- the open decision as Cornerman gave it last
  use strict arg e
  self~one = e
  if self~names~isA(.array) then do i = 1 to self~names~items; if self~names[i]["endpoint"] == e["endpoint"] then self~names[i] = e; end
  if self~stage \== "" then if self~release(e, self~stage) == "" then self~stage = ""
  do s over .array~of("prod", "live", "dev"); if self~stage == "" & self~release(e, s) \== "" then self~stage = s; end
::method openOne unguarded
  expose place
  use strict arg name
  self~one = .nil
  if self~names == .nil then return
  do e over self~names; if e["endpoint"] == name then self~one = e; end
  if self~one == .nil then return
  place = "ONE"; self~tried = .nil; self~hole = .nil; self~choice = .nil; self~skipped = ""; self~takes = .array~new; self~said = ""; self~forget
  self~kept = .nil; self~keptWhy = ""; self~showKept = .false
  self~stage = ""
  do s over .array~of("prod", "live", "dev"); if self~stage == "" & self~release(self~one, s) \== "" then self~stage = s; end
  self~describe
::method describe private unguarded
  if self~stage == "" then self~askFor("Reading what it needs...", "KEPT", .array~of(self~keptCall))
  else self~askFor("Reading what it needs...", "DESCRIBE", .array~of(.array~of("rules.describe", self~args("endpoint", self~one["endpoint"], "of", self~stage)), self~keptCall))
::method keptCall private unguarded
  return .array~of("rules.cases", self~args("endpoint", self~one["endpoint"]))
::method release private unguarded     -- the number of the release in a stage, or ""
  use strict arg e, s
  if e["stages"] == .nil then return ""
  n = e["stages"][s]
  if n == .nil then return ""
  return n~string
/* the window hears an answer; .true when the page has to be drawn again */
::method came unguarded
  expose busy ask place
  use strict arg tag, answers
  parse var tag number what
  if number \= ask then return .false      -- the person has gone on
  signal on syntax name broken
  if what~word(1) == "RULES" then self~desk~came(what~word(2), answers)
  else if what~word(1) == "CASES" then self~cases~came(what~subWord(2), answers)
  else if what~word(1) == "BRAND" then self~brand~came(what~subWord(2), answers)
  else if what~word(1) == "MATTER" then self~matters~came(what~subWord(2), answers)
  else if what~word(1) == "READY" then self~ready~came(what~word(2), answers)
  else do
    if wordPos(what, "DESCRIBE KEPT KEEP DROP") > 0 then self~takeKept(answers[answers~items])
    if what \== "KEPT" then self~take(what, answers[1])
  end
  if number = ask then busy = ""                                -- last: whoever sees that nothing is asked any more sees the answer too
  return .true
broken:
  .DeskFault~announce("DeskDecisions~came", rc, sigl, condition("O"), condition("D"))
  busy = ""
  raise propagate
/* the kept answers; a plugin before dev12 has none, and then nothing is said of them */
::method takeKept private unguarded
  use strict arg a
  self~kept = .nil; self~keptWhy = ""
  if a["OK"] then do; if self~list(a["DATA"], "cases")~items = 0 | a["DATA"]["cases"]~isA(.array) then self~kept = a["DATA"]; end
  else if a["CODE"] \== "NO_RULES" then self~keptWhy = a["WORDS"]
::method take private unguarded
  expose place
  use strict arg what, a
  if \a["OK"] then do
    self~said = a["WORDS"]; self~saidTone = "amber"
    if a["CODE"] == "UNCERTAIN" & wordPos(what, "KEEP DROP") > 0 then self~said = a["WORDS"] "The list below shows whether it was done."
    if what == "KEEP" & a["CODE"] == "CONFLICT" then self~said = "It was not kept." a["WORDS"]
    if a["CODE"] == "UNCERTAIN" & what == "FILL" then self~said = a["WORDS"] "Read the holes again to see whether your rule is there."
    if what == "LIST" then self~names = .nil
    return
  end
  d = a["DATA"]
  select case what
    when "LIST" then self~names = d["endpoints"]
    when "DESCRIBE" then do; self~takes = self~parameters(d); self~app~fillBox(self~template); end
    when "TRY" then do
      self~service~readUsage
      self~tried = d; was = self~asks~items; self~asks = .array~new
      do q over self~list(d, "open")
        if self~may(q) & self~choicesOf(q)~items = 0 then self~asks~append(.array~of(self~first(q, "question"), "NUMBER", self~first(q, "ask"), .true))
      end
      if self~asks~items > 0 | was > 0 then self~app~fillBox(self~boxAgain, self~asks~items > 0)
    end
    when "HOLES" then do; self~hole = d; self~choice = .nil; end
    when "FILL" then do
      self~hole = d; self~choice = .nil; self~app~fillBox("")
      self~said = "Your answer is in the rules. It counts after the next release."; self~saidTone = "green"
    end
    when "SNIPPET" then self~toCode(d)
    when "KEEP" then do
      self~service~readUsage
      self~said = "Kept. A release that changes this answer does not go to live or prod."; self~saidTone = "green"
      if \self~yes(d, "holds") then do                  -- a release answered; the rules have changed since (KA06)
        self~said = "Kept. But the rules as they are now say something else:" self~first(d, "says") || "."; self~saidTone = "amber"
      end
    end
    when "DROP" then do; self~service~readUsage; self~said = "Taken away. Its history stays in Cornerman."; self~saidTone = "green"; end
    otherwise nop
  end
  return
::method parameters private unguarded   -- Cornerman's own list: name, type, allowed, title, required
  use strict arg d
  first = .array~new; later = .array~new
  do p over self~list(d, "parameters")
    if \p~isA(.directory) then iterate
    w = self~first(p, "title"); a = self~first(p, "allowed")
    if p["type"] == "BOOLEAN" then a = "yes or no"
    if p["type"] == "DATE" & a == "" then a = "YYYY-MM-DD"
    if a == "" & w == "" then a = self~first(p, "type")~lower
    if a \== "" then w = strip(w "(" || a~changeStr('"', "") || ")")
    must = .false; if p["required"] \== .nil then must = p["required"]~value
    x = .array~of(p["name"]~string, p["type"]~string, w, must)
    if must then first~append(x); else later~append(x)
  end
  return first~~appendAll(later)
::method refill unguarded              -- the box again as this page needs it, after another page had it
  expose place
  if place == "ONE" then self~app~fillBox(self~template)
  if place == "READY" then self~ready~refill
  if place == "CASES" then self~cases~refill
  if place == "BRAND" then self~brand~refill
  if place == "MATTER" then self~matters~refill
  if place == "DESK" then self~desk~act("editno", "")
  if place == "HOLE" & self~choice \== .nil then if self~wantsValue(self~choice) then self~app~fillBox("value: " || "0a"x || "reason: ")
::method template private unguarded
  t = ""
  do p over self~takes; if t \== "" then t = t || "0a"x; t = t || p[1] || ": "; end
  return t
::method boxAgain private unguarded     -- the values that were asked with, and a line for each question answered here
  t = ""; v = .JSON~new~fromJSON(self~values)
  do p over self~takes
    if t \== "" then t = t || "0a"x
    t = t || p[1] || ": "; if v[p[1]] \== .nil then t = t || self~shown(v[p[1]])
  end
  do p over self~asks; if t \== "" then t = t || "0a"x; t = t || p[1] || ": "; end
  return t
/* a question the caller may answer, by the plugin's word alone */
::method may private unguarded
  use strict arg q
  if \q~isA(.directory) then return .false
  if q["callerMayAnswer"] == .nil then return .false
  return q["callerMayAnswer"]~value
/* the allowed answers to press: .array(as shown, as sent); none for a number */
::method choicesOf private unguarded
  use strict arg q
  out = .array~new
  if q["answer"] == "YESNO" then return .array~of(.array~of("Yes", .JSONBoolean~true), .array~of("No", .JSONBoolean~false))
  if wordPos(q["answer"]~string, "NUMBER PROBABILITY") > 0 then return out
  signal on syntax name odd              -- (no list that can be read: the plugin says no to what does not fit)
  do x over .JSON~new~fromJSON("[" || q["allowed"] || "]"); out~append(.array~of(x~string, .JsonString~new(x~string))); end
odd:
  .DeskFault~announce("DeskDecisions~choicesOf", rc, sigl, condition("O"), condition("D"))
  return out
/* what stands in the box, as JSON text; or raises 93.900 with a sentence */
::method valuesOf unguarded
  use strict arg text
  d = .directory~new; given = .directory~new
  do l over text~changeStr("0d"x, "")~makeArray("0a"x)
    if l~strip == "" then iterate
    parse var l n ":" v
    n = n~strip; v = v~strip
    q = .nil; into = d
    do p over self~asks; if p[1]~caselessEquals(n) then do; q = p; into = given; end; end
    do p over self~takes; if p[1]~caselessEquals(n) then do; q = p; into = d; end; end
    if l~pos(":") = 0 | q == .nil then raise syntax 93.900 array("`" || l~strip~left(60)~strip || "` is not one of the values. Write each as `name: value`, on its own line.")
    if v == "" then iterate
    into[q[1]] = .JsonString~new(v)
    select case q[2]
      when "NUMBER" then if datatype(v, "N") then do
        if v~left(1) == "+" then v = v~substr(2)
        if v~left(1) == "." then v = "0" || v; if v~left(2) == "-." then v = "-0" || v~substr(2)
        into[q[1]] = v~strip("T", ".")
      end
      when "BOOLEAN" then do
        if wordPos(v~lower, "yes true y") > 0 then into[q[1]] = .JSONBoolean~true
        if wordPos(v~lower, "no false n") > 0 then into[q[1]] = .JSONBoolean~false
      end
      otherwise nop
    end
  end
  j = .JSON~new~toJSON(d)~changeStr("0a"x, "")~changeStr("0d"x, "")
  if j \== self~values then self~answers = .directory~new      -- another case: what was answered before was about the old one
  do k over given~allIndexes; self~answers[k] = given[k]; end
  return j
/* ---- what the person does ---- */
::method pressed unguarded             -- the button in the message box
  expose place busy
  use strict arg text
  if busy \== "" then return
  self~said = ""
  if place == "DESK" then do; self~desk~pressed(text); return; end
  if place == "READY" then do; self~ready~pressed(text); return; end
  if place == "CASES" then do; self~cases~pressed(text); return; end
  if place == "BRAND" then do; self~brand~pressed(text); return; end
  if place == "MATTER" then do; self~matters~pressed(text); return; end
  if place == "ONE" then do
    signal on syntax name notValues
    v = self~valuesOf(text)
    signal off syntax
    self~tryIt(v)
    return
  end
  if place == "HOLE" & self~choice \== .nil then do
    reason = text~strip; value = ""
    if self~wantsValue(self~choice) then do
      value = ""; reason = ""
      do l over text~changeStr("0d"x, "")~makeArray("0a"x)
        parse var l n ":" v
        if n~strip~caselessEquals("value") & value == "" then value = v~strip
        else if n~strip~caselessEquals("reason") then reason = strip(reason v~strip)
        else reason = strip(reason l~strip)
      end
      if value == "" then do; self~said = "Give the value first, after `value:`."; self~saidTone = "amber"; return; end
    end
    if reason == "" then do; self~said = "Say where this answer comes from first: a policy, a person, a decision and its date."; self~saidTone = "amber"; return; end
    h = self~hole["hole"]
    a = self~args("endpoint", self~one["endpoint"], "hole", h["id"]~string, "choice", self~choice["choice"]~string, "reason", reason~changeStr("0a"x, " "))
    if value \== "" then a["value"] = .JsonString~new(value)
    self~askFor("Putting your answer in...", "FILL", .array~of(.array~of("rules.hole_fill", a)))
  end
  return
notValues:
  .DeskFault~announce("DeskDecisions~pressed", rc, sigl, condition("O"), condition("D"))
  self~said = condition("A")[1]; self~saidTone = "amber"
::method tryIt private unguarded
  use strict arg values
  self~keep = .nil; self~drop = ""
  self~tried = .nil; self~values = values
  a = self~args("endpoint", self~one["endpoint"], "stage", self~stage, "parameters", values)
  if self~answers~items > 0 then a["answers"] = .JsonString~new(.JSON~new~toJSON(self~answers)~changeStr("0a"x, "")~changeStr("0d"x, ""))
  self~askFor("Asking...", "TRY", .array~of(.array~of("rules.call", a)))
::method act unguarded                 -- a click on this page
  expose place busy
  use strict arg a
  parse var a verb rest
  if busy \== "" & verb \== "list" & verb \== "stopsignin" then return
  if wordPos(verb, "whole words") = 0 then self~said = ""
  s = self~service
  if self~names == .nil & self~one == .nil & wordPos(verb, "ready readylist reviews cases brands matters") > 0 & s~state \== "IN" then return
  if verb == "cases" | (place == "CASES" & verb~startsWith("case")) then do; place = "CASES"; self~cases~act(verb, rest); return; end
  if verb == "brands" | (place == "BRAND" & verb~startsWith("brand")) then do; place = "BRAND"; self~brand~act(verb, rest); return; end
  if verb == "matters" | (place == "MATTER" & verb~startsWith("matter")) then do; place = "MATTER"; self~matters~act(verb, rest); return; end
  if place == "DESK" & wordPos(verb, "change new editno away awayno awayyes todev on return movegaps movebreaks moveno moveyes close") > 0 then do; self~desk~act(verb, rest); return; end
  select case verb
    when "signin" then s~signIn
    when "stopsignin" then s~stopWaiting
    when "rules", "release" then if self~one \== .nil then do; place = "DESK"; self~app~fillBox(""); self~desk~open(verb~upper); end
    when "reviews" then do; place = "DESK"; self~app~fillBox(""); self~desk~openReviews; end
    when "readylist" then do; place = "READY"; self~ready~clear; self~app~fillBox(""); end
    when "ready", "whole", "words", "sources", "agentready" then do; place = "READY"; self~ready~act(verb, rest); end
    when "agentrule" then self~app~taskFromPage(self~ruleTask, "DECISIONS")
    when "agentnew" then self~app~taskFromPage(self~newTask, "DECISIONS")
    when "signout" then do; self~desk~clear; self~ready~clear; self~cases~clear; self~brand~clear; self~matters~clear; s~signOut; self~names = .nil; self~one = .nil; place = "LIST"; end
    when "again" then do; s~readState; if s~state == "IN" then self~readList; end
    when "list" then self~readList
    when "one" then self~openOne(rest)
    when "stage" then do; self~stage = rest; self~tried = .nil; self~forget; self~describe; end
    when "ask" then do; self~forget; self~tryIt("{}"); end
    when "clear" then do; v = self~values; self~forget; self~tryIt(v); end
    when "answer" then do
      q = self~tried["open"][rest~word(1)]
      if self~may(q) then do; self~answers[q["question"]~string] = self~choicesOf(q)[rest~word(2)][2]; self~tryIt(self~values); end
    end
    when "holes" then do; place = "HOLE"; self~skipped = ""; self~nextHole; end
    when "back" then if self~one == .nil then self~readList; else do; place = "ONE"; self~hole = .nil; self~choice = .nil; self~tried = .nil; self~forget; self~describe; end
    when "choose" then do
      self~choice = self~hole["hole"]["choices"][rest]
      if self~wantsValue(self~choice) then self~app~fillBox("value: " || "0a"x || "reason: "); else self~app~fillBox("")
    end
    when "skip" then do; self~skipped = strip(self~skipped self~hole["hole"]["id"]); self~nextHole; end
    when "keep" then if self~mayKeep(self~tried) then self~keep = self~keepOf(self~tried)
    when "keepyes" then if self~keep \== .nil then do
      k = self~keep; self~keep = .nil
      c = self~args("endpoint", self~one["endpoint"], "case", k["NAME"], "parameters", k["PARAMETERS"], "result", k["RESULT"], "agent", "Cornerman desktop")
      if k["ANSWERS"] \== "" then c["answers"] = .JsonString~new(k["ANSWERS"])
      self~askFor("Keeping it...", "KEEP", .array~of(.array~of("rules.case_put", c), self~keptCall))
    end
    when "keepno" then do; self~keep = .nil; self~drop = ""; end
    when "showkept" then self~showKept = \self~showKept
    when "drop" then do; x = self~list(self~kept, "cases")[rest]; if x \== .nil then self~drop = self~first(x, "case"); end
    when "dropyes" then if self~drop \== "" then do
      c = self~args("endpoint", self~one["endpoint"], "case", self~drop, "agent", "Cornerman desktop"); self~drop = ""
      self~askFor("Taking it away...", "DROP", .array~of(.array~of("rules.case_remove", c), self~keptCall))
    end
    when "code" then self~askFor("Getting the code...", "SNIPPET", .array~of(.array~of("rules.snippet", self~args("endpoint", self~one["endpoint"], "language", rest, "stage", self~stage))))
    otherwise nop
  end
/* ---- answers that must stay (KA01-KA08) ---- what is right is for the person to say, never for this app */
::method mayKeep private unguarded
  use strict arg r
  if self~kept == .nil | r == .nil then return .false
  return r["status"]~string == "DECIDED" & r["result"]~isA(.directory)
::method keepOf private unguarded      -- a decided try as a case: its values, the answers it rests on, its result
  use strict arg r
  k = .directory~new; v = .JSON~new~fromJSON(self~values)
  do n over self~list(r, "ignored"); v~remove(n~string); end          -- the plugin keeps parameters of the endpoint only
  q = .directory~new; do x over self~list(r, "questions"); if self~first(x, "question") \== "" & x["answer"] \== .nil then q[self~first(x, "question")] = x["answer"]; end
  t = ""
  do p over self~takes; if v[p[1]] \== .nil then t = t || ", " || p[1] self~shown(v[p[1]]); end
  do n over q~allIndexes~sort; t = t || "," n self~shown(q[n]); end
  t = t~substr(3)~strip; if t == "" then t = "nothing given"
  if t~length > 90 then t = t~left(90)~subWord(1, max(1, t~left(90)~words - 1)) || "..."
  if t~length > 93 then t = "a case with long values"
  k["PARAMETERS"] = self~text(v); k["ANSWERS"] = ""; if q~items > 0 then k["ANSWERS"] = self~text(q); k["RESULT"] = self~text(r["result"])
  k["OLD"] = .false; name = t                                         -- the same case again changes it; another one of that name gets a number
  do i = 2
    x = self~keptOf(name); if x == .nil then leave
    if self~same(x["parameters"], v) & self~same(x["answers"], q) then do; k["OLD"] = .true; leave; end
    name = t "(" || i || ")"
  end
  k["NAME"] = name; k["PERSON"] = r["receipt"] \== .nil
  return k
::method keptOf private unguarded
  use strict arg name
  do x over self~list(self~kept, "cases"); if self~first(x, "case") == name then return x; end
  return .nil
::method keepBlocks private unguarded  -- below a try: the offer, or the question whether it is right
  B = .DeskBlock; out = .array~new; k = self~keep
  if k == .nil then do
    if \self~mayKeep(self~tried) then return out
    k = self~keepOf(self~tried); x = self~keptOf(k["NAME"])
    if k["OLD"] then if self~same(x["expected"], self~tried["result"]) then return .array~of(B~new("SOFT", "You keep this answer."))
    out~append(B~new("LINKS", , , .array~of(.array~of("This is right, keep it", "d keep"))))
    return out
  end
  r = self~tried["result"]; a = ""
  do n over r~allIndexes~sort; if a \== "" then a = a || ", "; a = a || n || ":" self~shown(r[n]); end
  t = "For" k["NAME"] || ", this answer must stay:" a || ". A release that changes it does not go to live or prod."
  if k["OLD"] then t = t "An answer for these values is kept already. This one takes its place."
  t = t "Cornerman's rules gave this answer. Whether it is right, only you can say."
  if k["PERSON"] then t = t || "0a"x || "This decision is about a person. Keep it only when the values are of an invented one: they stay in Cornerman."
  out~append(B~new("CARD", t, "steel", .array~of(.array~of("Yes, it is right", "d keepyes", .true), .array~of("No", "d keepno", .false)), "Is this the right answer?"))
  return out
::method keptBlocks private unguarded
  B = .DeskBlock; out = .array~new
  if self~keptWhy \== "" then return .array~of(B~new("H2", "Answers that must stay"), B~new("SOFT", "They could not be read." self~keptWhy, "amber"))
  if self~kept == .nil then return out
  all = self~list(self~kept, "cases"); if all~items = 0 then return out
  bad = 0; do x over all; if \self~yes(x, "holds") then bad = bad + 1; end
  good = all~items - bad
  out~append(B~new("H2", "Answers that must stay"))
  t = "All" all~items "are what the rules say now."; if all~items = 1 then t = "You keep one. It is what the rules say now."
  are = "are"; if bad = 1 then are = "is"
  if bad > 0 then t = bad "of" all~items are "not what the rules say now. Until that is settled, no release goes to live or prod."
  if bad > 0 & all~items = 1 then t = "The one that you keep is not what the rules say now. Until that is settled, no release goes to live or prod."
  out~append(B~new("SOFT", t)); i = 0
  do x over all
    i = i + 1; name = self~first(x, "case"); holds = self~yes(x, "holds")
    if holds & \self~showKept & self~drop \== name then iterate
    select
      when self~drop == name then out~append(B~new("CARD", "Cornerman no longer checks it then. Its history stays.", "amber", .array~of(.array~of("Take it away", "d dropyes", .true), .array~of("Leave it", "d keepno", .false)), "Take away:" name || "?"))
      when holds then do; out~append(B~new("POINT", name || ":" self~pairs(x["expected"]))); out~append(B~new("LINKS", , , .array~of(.array~of("Take it away...", "d drop" i)))); end
      otherwise do
        w = self~first(x, "says"); lead = '"' || name || '":'; if w~startsWith(lead) then w = w~substr(lead~length + 1)~strip
        out~append(B~new("CARD", w~left(1)~upper || w~substr(2) || ". Either a rule is wrong, or this answer is out of date.", "amber", .array~of(.array~of("Take it away...", "d drop" i, .false)), name))
      end
    end
  end
  if good > 0 then do
    w = "Show the" good "that hold"; if good = 1 then w = "Show the one that holds"; if self~showKept then w = "Hide those that hold"
    out~append(B~new("LINKS", , , .array~of(.array~of(w, "d showkept"))))
  end
  return out
::method pairs private unguarded
  use strict arg d
  if \d~isA(.directory) then return ""
  t = ""; do n over d~allIndexes~sort; if t \== "" then t = t || ", "; t = t || n self~shown(d[n]); end
  return t
::method nextHole private unguarded
  self~hole = .nil; self~choice = .nil
  a = self~args("endpoint", self~one["endpoint"])
  if self~skipped \== "" then a["skip"] = .JsonString~new(self~skipped)
  self~askFor("Looking for the next hole...", "HOLES", .array~of(.array~of("rules.holes", a)))
::method wantsValue private unguarded
  use strict arg c
  if c["needsValue"] == .nil then return .false
  return c["needsValue"]~value
::method toCode private unguarded      -- the plugin's code as a task for the person's agent; the person sends it
  use strict arg d
  nl = "0a"x
  t = "Use my Cornerman decision" self~one["endpoint"] "in my code, at the place where that is decided now. Show me the place first if you are not sure. This is the call, as Cornerman gives it:"
  t = t || nl || nl || d["code"]~string~changeStr("0d"x, "")~strip("T", nl) || nl || nl || "It goes" d["where"]
  do n over d["notes"]; t = t || nl || n; end
  got = .directory~new
  do f over self~list(d, "files")          -- rules plugin dev7 or later
    name = f["name"]~string
    if name == "" | verify(name, xrange("ALNUM") || "._-") > 0 | name~left(1) == "." then iterate
    got[name] = f["text"]~string~changeStr("0d"x, "")~strip("T", nl)
  end
  if got~items > 0 then do
    t = t || nl || nl || "The call needs a file of Cornerman's beside it. Do not write that file yourself: Cornerman puts in its own text. Say only where it goes, like this. If it is there already, leave this out."
    do name over got~allIndexes~sort; t = t || nl || "@@NEW path/inside/the/folder/" || name || nl || "@@CORNERMAN" name || nl || "@@END"; end
    self~app~clientFiles = got
  end
  t = t || nl || nl || "Do not copy the rules into the code, do not write a key in it, and do not make a yes of a call that gives no decision."
  self~app~taskFromPage(t)
/* ---- what the page shows ---- */
::method blocks unguarded
  expose place busy
  B = .DeskBlock; out = .array~new; s = self~service
  if s~state == "IN" & place == "READY" then out = self~ready~blocks
  else if s~state == "IN" & place == "CASES" then out = self~cases~blocks
  else if s~state == "IN" & place == "BRAND" then out = self~brand~blocks
  else if s~state == "IN" & place == "MATTER" then out = self~matters~blocks
  else if s~state == "IN" & place == "DESK" & self~desk~view == "REVIEWS" then out = self~reviewsPage
  else if s~state == "IN" & place \== "LIST" & self~one \== .nil then do
    if place == "ONE" then out = self~oneBlocks
    else if place == "DESK" then out = self~deskPage
    else out = self~holeBlocks
  end
  else do
    out~append(B~new("H1", "Decisions"))
    out~append(B~new("PARA", "Your business rules as questions that have an answer: may the desk pay this refund, where does new source code go. Cornerman keeps the rules and answers with the reason."))
    out~append(B~new("GAP"))
    if self~said \== "" then out~append(B~new("CARD", self~said, self~saidTone))
    if s~state \== "IN" then out~appendAll(self~doorBlocks); else out~appendAll(self~listBlocks)
  end
  if busy \== "" then out~append(B~new("STEP", busy))
  return out
::method door unguarded                -- the way in, for another page of the same service
  use strict arg words
  return self~doorBlocks(words)
::method doorBlocks private unguarded
  use strict arg words = "This app then lists your decisions and lets you try them, and shows the cases that no rule covers."
  B = .DeskBlock; out = .array~new; s = self~service
  select case s~state
    when "UNREAD" then nop
    when "MISSING" then out~append(B~new("CARD", "Cornerman Teach carries the sign-in, and it was not found on this computer. Put version dev16 or later beside this app and start again.", "amber", , "Not connected"))
    when "OLD" then out~append(B~new("CARD", "Your Cornerman Teach is older than dev16, the first that can sign in. Your lessons still work.", "amber", .array~of(.array~of("Look again", "d again", .true)), "Not connected"))
    when "LEAVING" then out~append(B~new("STEP", "Signing out, here and at Cornerman..."))
    when "WAITING" then do
      if s~pageAddress == "" then t = "Opening Cornerman's page in your browser."
      else t = "Sign in on Cornerman's page in your browser, then press Allow there. This page goes on by itself."
      out~append(B~new("CARD", t, "steel", .array~of(.array~of("Stop", "d stopsignin", .false)), "Finish in your browser"))
      if s~pageAddress \== "" then out~append(B~new("LINKS", , , .array~of(.array~of("No page opened? Copy its address", "copypage"))))
    end
    otherwise do
      if s~why \== "" then do; tone = "amber"; if s~left == "ENDED" then tone = "green"; out~append(B~new("CARD", s~why, tone))
        if s~left == "CAN_END" then out~append(B~new("LINKS", , , .array~of(.array~of("Connected programs", "page connected")))); end
      out~append(B~new("CARD", "You sign in on Cornerman's own page, in your browser." words "Your conversations stay on this computer.", "",,
        .array~of(.array~of("Sign in...", "d signin", .true)), "Sign in to" s~host))
    end
  end
  return out
::method listBlocks private unguarded
  expose busy
  B = .DeskBlock; out = .array~new
  if self~names == .nil then do
    if busy == "" then out~append(B~new("LINKS", , , .array~of(.array~of("Try again", "d list"))))
    return out
  end
  l = .array~of(.array~of("VAT and effects, with ready rules", "d readylist"), .array~of("Reviews", "d reviews"), .array~of("Cases", "d cases"), .array~of("Brands", "d brands"), .array~of("Matters", "d matters")); if self~names~items > 0 then l~insert(.array~of("Make a new one", "d agentnew"), .nil)
  out~append(B~new("LINKS", , , l))
  if self~names~items = 0 then out~append(B~new("CARD", "Your agent asks for the rules in your words and suggests them. You put each one in, or not.", , .array~of(.array~of("Make one with my agent", "d agentnew", .true)), "No decisions yet"))
  do e over self~names
    out~append(B~new("CARD", self~stagesText(e), , .array~of(.array~of("Open", "d one" e["endpoint"], .false)), self~titleOf(e)))
  end
  out~append(B~new("LINKS", , , .array~of(.array~of("Read them again", "d list"))))
  return out
::method titleOf private unguarded
  use strict arg e
  t = e["title"]; if t == .nil then t = ""
  if t~string~strip == "" then return e["endpoint"]~string
  return t~string
::method stagesText private unguarded
  use strict arg e
  t = ""; last = ""; run = .array~new
  do s over .array~of("dev", "live", "prod", "")     -- the stages with one release are named together
    n = ""; if s \== "" then n = self~release(e, s)
    if n \== last & run~items > 0 then do
      if t \== "" then t = t || "; "
      t = t || "release" last "in" run~makeString("L", ", "); run = .array~new
    end
    if n \== "" then run~append(s)
    last = n
  end
  if t == "" then t = "not released yet"
  return "`" || e["endpoint"] || "`," t || "."
::method oneBlocks private unguarded
  expose busy
  B = .DeskBlock; out = .array~new; e = self~one
  out~append(B~new("LINKS", , , .array~of(.array~of("All decisions", "d list"))))
  out~append(B~new("H1", self~titleOf(e)))
  out~append(B~new("PARA", self~stagesText(e)))
  out~append(self~ways("d back"))
  if self~said \== "" then out~append(B~new("CARD", self~said, self~saidTone))
  if self~stage == "" then do
    out~append(B~new("CARD", "Nothing of it is released, so there is nothing to ask yet. Look at the rules, answer the holes, then release it into dev.", , .array~of(.array~of("Release...", "d release", .true), .array~of("Find the holes", "d holes", .false)), "Not released"))
    if busy == "" then out~appendAll(self~keptBlocks)
    return out
  end
  out~append(B~new("H2", "Try it"))
  other = .array~new
  do s over .array~of("prod", "live", "dev"); if s \== self~stage & self~release(e, s) \== "" then other~append(.array~of("Ask" s "instead", "d stage" s)); end
  t = "This asks release" self~release(e, self~stage) "in" self~stage || ". It is a real call, and a decision counts on your allowance."
  do p over self~takes
    w = p[3]; if w == "" then w = "text"
    if \p[4] then w = w || ", may be left out"
    out~append(B~new("POINT", "`" || p[1] || "`" w))
  end
  if self~takes~items = 0 & busy == "" then out~append(B~new("CARD", "It needs nothing from you.", , .array~of(.array~of("Ask", "d ask", .true))))
  out~append(B~new("SOFT", t))
  if other~items > 0 then out~append(B~new("LINKS", , , other))
  if self~tried \== .nil then do; out~appendAll(self~triedBlocks(self~tried)); out~appendAll(self~openBlocks(self~tried)); end
  if self~tried \== .nil & self~answers~items > 0 then out~append(B~new("LINKS", , , .array~of(.array~of("Answer again", "d clear"))))
  if busy \== "" then return out
  out~appendAll(self~keepBlocks); out~appendAll(self~keptBlocks)
  out~append(B~new("H2", "Put it in your code"))
  out~append(B~new("SOFT", "Your agent gets the code from Cornerman as a task, and suggests the change. The rules stay in Cornerman, so they can change without your code. Your program needs a key: you make it yourself on Cornerman's page /programs. This app never sees it."))
  l = .array~new; w = self~LANGUAGES
  do i = 1 to w~words by 2; l~append(.array~of(w~word(i + 1), "d code" w~word(i))); end
  out~append(B~new("LINKS", , , l))
  return out
::method ways private unguarded         -- what one can do with a decision; the one that is open is not a link
  use strict arg here
  l = .array~new
  do w over .array~of("d back|Try it", "d rules|Rules", "d holes|Holes", "d release|Release"); parse var w a "|" t; if a == here then a = ""; l~append(.array~of(t, a)); end
  return .DeskBlock~new("LINKS", , , l)
::method deskPage private unguarded
  B = .DeskBlock; out = .array~new; at = "d rules"; if self~desk~view == "RELEASE" then at = "d release"
  out~append(B~new("LINKS", , , .array~of(.array~of("All decisions", "d list"))))
  out~append(B~new("H1", self~titleOf(self~one)))
  out~append(self~ways(at))
  if self~said \== "" then out~append(B~new("CARD", self~said, self~saidTone))
  return out~~appendAll(self~desk~blocks)
::method reviewsPage private unguarded
  B = .DeskBlock; out = .array~of(B~new("LINKS", , , .array~of(.array~of("All decisions", "d list"))))
  if self~said \== "" then out~append(B~new("CARD", self~said, self~saidTone))
  return out~~appendAll(self~desk~blocks)
::method ruleTask private unguarded
  nl = "0a"x
  return "Help me with a rule for my Cornerman decision" self~one["endpoint"] || ". Look at its rules and at what they leave open first. Ask me when the rule is not clear, and suggest it as a rule that I can put in. Name the source that I give you. This is what should hold:" || nl || nl
::method newTask private unguarded
  nl = "0a"x
  return "Help me make a new decision in my Cornerman. Ask me first what it decides, for whom, what it has to know and what the answers are. Then suggest the decision and its rules, one by one, so that I can put them in. Name the source of each rule as I give it to you. This is what it should decide:" || nl || nl
::method triedBlocks private unguarded
  use strict arg r
  B = .DeskBlock; out = .array~new; st = r["status"]~string
  acts = .array~new; tone = "amber"; lines = .array~new
  select case st
    when "DECIDED" then do
      tone = "steel"; title = ""
      do k over r["result"]~allIndexes~sort; if title \== "" then title = title || ", "; title = title || k || ":" self~shown(r["result"][k]); end
      do x over self~list(r, "because")
        t = self~first(x, "title sentence rule") || "."
        if self~first(x, "source") \== "" then t = t "Source:" self~first(x, "source") || "."
        lines~append("Because:" t)
      end
      do q over self~list(r, "questions")
        by = self~first(q, "by"); if by == "the caller" then by = "you"
        how = "answered by" by; if q["assumed"] \== .nil then if q["assumed"]~value then how = "assumed, nobody has answered it"
        lines~append("It rests on:" self~first(q, "ask question") self~shown(q["answer"]) "(" || how || ").")
      end
      if self~list(r, "byOtherwise")~items > 0 then lines~append("No rule speaks of this case. This is the answer that you gave for all other cases.")
    end
    when "GAP" then do
      title = "No decision: no rule covers this case"
      do x over self~list(r, "gaps"); do y over self~list(x, "nearest"); do f over self~list(y, "failed"); lines~append("Rule `" || self~ruleName(self~first(y, "rule")) || "` does not apply:" f~string || "."); end; end; end
      acts~append(.array~of("Find the holes", "d holes", .true))
    end
    when "CONFLICT" then do; title = "No decision: rules disagree"; lines = self~sayings(r); acts~append(.array~of("Find the holes", "d holes", .true)); end
    when "INVALID" then do; title = "No decision: a value is not right"; lines = self~sentences(r, "invalid"); end
    when "CLARIFY" then do; title = "No decision: something is missing"; lines = self~sentences(r, "missing open"); end
    when "QUESTIONS" then do; title = "No decision: a question must be answered first"; lines~append("Cornerman needs to know something that the values do not say."); end
    otherwise do; title = "No decision:" st; lines = self~sentences(r, "invalid missing questions"); end
  end
  if self~list(r, "ignored")~items > 0 then lines~append("Some values were not used.")
  if r["receipt"] \== .nil then lines~append("This is a decision about a person. Your program keeps the receipt and sends the notice that come with it.")
  out~append(B~new("CARD", lines~makeString("L", "0a"x), tone, acts, title))
  return out
::method openBlocks private unguarded   -- the open questions of a try, each with its allowed answers
  use strict arg r
  B = .DeskBlock; out = .array~new; i = 0; any = .false
  do q over self~list(r, "open")
    i = i + 1; ask = self~first(q, "ask question")
    if \self~may(q) then do
      out~append(B~new("CARD", "Your rules do not let the one who asks answer this. It has to come from somebody else.", "", .array~new, ask))
      iterate
    end
    any = .true; c = self~choicesOf(q)
    select
      when c~items = 0 then out~append(B~new("CARD", "Write the answer in the box, after `" || self~first(q, "question") || ":`. Allowed:" self~first(q, "allowed") || ".", "", .array~new, ask))
      otherwise do
        acts = .array~new
        do j = 1 to c~items; acts~append(.array~of(c[j][1], "d answer" i j, .false)); end
        out~append(B~new("CARD", "", "", acts, ask))
      end
    end
  end
  if any then out~append(B~new("SOFT", "Your answer is for this try only. Nothing is saved, and the rules stay as they are."))
  return out
::method holeBlocks private unguarded
  expose busy
  B = .DeskBlock; out = .array~new; e = self~one
  out~append(B~new("LINKS", , , .array~of(.array~of("All decisions", "d list"))))
  out~append(B~new("H1", self~titleOf(e)))
  out~append(self~ways("d holes"))
  if self~said \== "" then out~append(B~new("CARD", self~said, self~saidTone))
  if self~hole == .nil then do
    if busy == "" then out~append(B~new("LINKS", , , .array~of(.array~of("Read the holes again", "d holes"))))
    return out
  end
  h = self~hole["hole"]
  if h == .nil then do
    out~append(B~new("CARD", self~hole["says"]~string, "green", , "Nothing left to answer"))
    out~append(B~new("SOFT", "Your answers count after a release."))
    out~append(B~new("LINKS", , , .array~of(.array~of("Go to the release", "d release"))))
    return out
  end
  n = self~hole["left"]~string
  t = n "are left to answer."; if n = 1 then t = "This is the last one."
  out~append(B~new("PARA", t))
  out~append(B~new("CARD", h["says"]~string, "amber"))
  if h["question"] \== .nil then if h["question"] \== h["says"] then out~append(B~new("H2", h["question"]~string))
  i = 0
  do c over h["choices"]
    i = i + 1
    if self~choice == c then out~append(B~new("CARD", c["says"]~string || ".", "steel", , "Your choice"))
    else out~append(B~new("LINKS", , , .array~of(.array~of(c["says"]~string, "d choose" i))))
  end
  out~append(B~new("GAP"))
  out~append(B~new("LINKS", , , .array~of(.array~of("Leave this one for later", "d skip"))))
  if self~choice \== .nil then if self~wantsValue(self~choice) then out~append(B~new("SOFT", "Write the value below and where it comes from, then press Put it in. It changes the rules, not what is released."))
  else out~append(B~new("SOFT", "Write below where the answer comes from, then press Put it in. It changes the rules, not what is released."))
  do x over self~list(self~hole, "notes"); out~append(B~new("SOFT", x~string)); end
  return out
/* ---- reading Cornerman's answers without trusting their shape ---- */
::method sayings private unguarded      -- a conflict: what each rule says
  use strict arg r
  out = .array~new
  do x over self~list(r, "because")
    s = ""; v = .nil; if x~isA(.directory) then v = x["says"]
    if v~isA(.directory) then do k over v~allIndexes~sort; if s \== "" then s = s || ", "; s = s || k || ":" self~shown(v[k]); end
    out~append(self~first(x, "title rule") "says" s || ".")
  end
  if out~items = 0 then out = self~sentences(r, "conflicts why")
  return out
::method sentences private unguarded
  use strict arg r, keys
  out = .array~new
  do k over keys~makeArray(" ")
    do x over self~list(r, k)
      if \x~isA(.directory) then do; out~append(x~string); iterate; end
      a = self~first(x, "ask title field parameter name output rule"); w = self~first(x, "why message allowed sentence")
      if a == "" then t = w; else if w == "" then t = a; else if a~right(1) == "?" then t = a w; else t = a || ":" w
      if t \== "" then out~append(t)
    end
    if out~items > 0 then leave
  end
  return out
::method ruleName private unguarded     -- without the number of its revision
  use strict arg n
  p = n~lastPos(".r")
  if p > 1 then if datatype(n~substr(p + 2), "W") then return n~left(p - 1)
  return n
