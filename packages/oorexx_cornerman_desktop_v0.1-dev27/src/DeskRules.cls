/* DeskRules.cls -- Cornerman desktop: the rules of a decision, its releases, and the reviews of decisions about people.
 * The rules stay in Cornerman, and Cornerman checks them; there is no rule logic in this file. It shows what Cornerman says,
 * and it writes, releases, goes back or closes only when the person presses for just that (DR01-DR07).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
::requires "DeskFault.cls"
::requires "DeskPage.cls"
::requires "DeskReader.cls"
::class DeskRules public subclass DeskReader
::constant module_version "0.1-dev27"
::constant module_lastChanged "2026-12-29"
::constant RULE_FIELDS "rule title source from until why name"
::attribute owner                      -- the page Decisions
::attribute view get                   -- RULES  RELEASE  REVIEWS
::attribute def get                    -- the definition of the endpoint, or .nil
::attribute info get                   -- its releases and moves, or .nil
::attribute books get                  -- its groups of rules: answers of rules.groups
::attribute check get                  -- what the check finds in the rules as they are now, or .nil
::attribute change get                 -- what a release into dev would change, or .nil when that is not known
::attribute data get                   -- what data protection asks of it, or .nil
::attribute edit get                   -- the rule that is written: a directory GROUP ID BASE, or .nil
::attribute drop get                   -- a rule that is about to be taken away: "group id", or ""
::attribute move get                   -- a step that waits for the person: a directory KIND TO FROM RELEASE CHANGE DATA GAPS OPEN BREAKS, or .nil
::attribute reviews get                -- the answer of rules.reviews, or .nil
::attribute closing get                -- a review that is being closed: a directory REVIEW OUTCOME, or .nil
::method init
  use strict arg owner
  self~owner = owner; self~clear
::attribute view private set
::attribute def private set
::attribute info private set
::attribute books private set
::attribute check private set
::attribute change private set
::attribute data private set
::attribute edit private set
::attribute drop private set
::attribute move private set
::attribute reviews private set
::attribute closing private set
::method clear unguarded
  self~view = "RULES"; self~def = .nil; self~info = .nil; self~books = .array~new; self~check = .nil; self~change = .nil; self~data = .nil
  self~edit = .nil; self~drop = ""; self~move = .nil; self~reviews = .nil; self~closing = .nil
::method name private unguarded        -- the endpoint that is open
  return self~owner~one["endpoint"]~string
::method say private unguarded
  use strict arg words, tone = "amber"
  self~owner~said = words; self~owner~saidTone = tone
::method ask private unguarded
  use strict arg words, what, calls
  self~owner~askFor(words, "RULES" what, calls)
/* ---- the message box ---- */
::method boxHeight unguarded
  if self~edit \== .nil then return 178
  if self~closing \== .nil then return 118
  return 0
::method boxLabel unguarded
  if self~closing \== .nil then return "Close it"
  return "Put it in"
::method boxHint unguarded
  if self~closing \== .nil then return "What you looked at, and why. No personal data."
  return "It counts after the next release."
/* ---- opening ---- */
::method open unguarded
  use strict arg view
  self~clear; self~view = view
  e = self~name
  if view == "RULES" then self~ask("Reading the rules...", "DEFINED", .array~of(.array~of("rules.endpoint_get", self~args("endpoint", e)), .array~of("rules.endpoints", self~args("endpoint", e))))
  else self~readRelease
::method openReviews unguarded
  self~clear; self~view = "REVIEWS"
  self~ask("Reading the reviews...", "REVIEWS", .array~of(.array~of("rules.reviews", .directory~new)))
::method readRelease private unguarded
  e = self~name
  calls = .array~of(.array~of("rules.endpoints", self~args("endpoint", e)), .array~of("rules.release", self~trying(e)))
  if self~stageOf("dev") \== "" then calls~~append(.array~of("rules.data", self~args("endpoint", e, "stage", "dev")))~append(.array~of("rules.impact", self~args("endpoint", e, "from", "dev", "to", "branch:main")))
  self~ask("Checking the rules...", "RELEASE", calls)
::method trying private unguarded
  use strict arg e
  a = self~args("endpoint", e); a["try"] = .JSONBoolean~true
  return a
::method stageOf private unguarded     -- the number of the release in a stage, or ""
  use strict arg s
  d = self~info; if d == .nil then d = self~owner~one
  if \d["stages"]~isA(.directory) then return ""
  if d["stages"][s] == .nil then return ""
  return d["stages"][s]~string
::method groupNames private unguarded
  out = .array~new
  do g over self~list(self~def, "groups"); n = g; if g~isA(.directory) then n = self~first(g, "group"); if n~string \== "" then out~append(n~string); end
  return out
::method bookCalls private unguarded   -- the rules, and what the check finds in them
  calls = .array~new
  do g over self~groupNames; calls~append(.array~of("rules.groups", self~args("group", g))); end
  return calls~~append(.array~of("rules.coverage", self~args("endpoint", self~name, "of", "branch:main")))
/* ---- answers ---- */
::method came unguarded
  use strict arg what, answers
  a = answers[1]
  select case what
    when "DEFINED" then do
      if \a["OK"] then do; self~say(a["WORDS"]); return; end
      self~def = a["DATA"]["definition"]; if \self~def~isA(.directory) then self~def = .directory~new; self~takeInfo(answers[2])
      self~ask("Reading the rules...", "BOOKS", self~bookCalls)
    end
    when "BOOKS" then self~takeBooks(answers, 1)
    when "FRESH" then self~writeIf(answers)
    when "PUT", "GONE" then do
      if \a["OK"] then do
        self~say(a["WORDS"]); if a["CODE"] == "UNCERTAIN" then self~say(a["WORDS"] "Look at the rules below to see whether it is there.")
        self~takeBooks(answers, 2); return
      end
      if what == "PUT" then do
        t = "Your rule is in. It counts after the next release."
        others = ""; do u over self~list(a["DATA"], "usedBy"); if u~string \== self~name then others = others || ", `" || u || "`"; end
        if others \== "" then t = t "These decisions use the same group of rules, so it will count there too:" others~substr(3) || "."
        do f over self~rows(a["DATA"], "findings"); if self~first(f, "message") \== "" then t = t self~sentence(self~first(f, "message")); end
        self~edit = .nil; self~owner~app~fillBox("")
      end
      else t = "The rule is taken away. That counts after the next release, and its history stays."
      self~say(t, "green"); self~drop = ""
      self~takeBooks(answers, 2)
    end
    when "RELEASE" then do
      self~takeInfo(a)
      self~check = .nil; if answers[2]["OK"] then self~check = answers[2]["DATA"]; else self~say(answers[2]["WORDS"])
      self~data = .nil; self~change = .nil
      if answers~items > 3 then do; if answers[3]["OK"] then self~data = answers[3]["DATA"]; if answers[4]["OK"] then self~change = answers[4]["DATA"]; end
    end
    when "LOOKED" then do                       -- before a step: what it changes, and what it needs
      self~takeInfo(a); m = self~move; if m == .nil then return
      if m["KIND"] == "ON" then if self~stageOf(m["FROM"]) \== m["RELEASE"] then do; self~move = .nil; self~say("Another release has come into" m["FROM"] "meanwhile. Look at it again first."); return; end
      m["DATA"] = .nil; m["CHANGE"] = .nil
      if m["KIND"] == "ON" then if answers[2]["OK"] then m["DATA"] = answers[2]["DATA"]
      x = answers~lastItem; if answers~items > 1 & (m["KIND"] == "BACK" | answers~items > 2) then if x["OK"] then m["CHANGE"] = x["DATA"]
      m["READY"] = .true
    end
    when "CERTAIN" then do                      -- the release in the stage is still the one that was shown
      m = self~move; if m == .nil then return
      if \a["OK"] then do; self~say(a["WORDS"] "Nothing was released."); return; end
      self~takeInfo(a)
      if self~stageOf(m["FROM"]) \== m["RELEASE"] then do; self~move = .nil; self~say("Another release has come into" m["FROM"] "meanwhile. Nothing was released. Look at it again first."); return; end
      c = self~args("endpoint", self~name, "to", m["TO"], "reason", "pressed in Cornerman desktop")
      if m["GAPS"] == "YES" then c["accept_gaps"] = .JSONBoolean~true
      if m["BREAKS"] == "YES" then c["accept_breaks"] = .JSONBoolean~true
      self~ask("Putting release" m["RELEASE"] "into" m["TO"] || "...", "MOVED", .array~of(.array~of("rules.promote", c), .array~of("rules.endpoints", self~args("endpoint", self~name))))
    end
    when "MOVED", "BACK", "DEV" then self~moved(what, answers)
    when "REVIEWS" then do; self~reviews = .nil; if a["OK"] then self~reviews = a["DATA"]; else self~say(a["WORDS"]); end
    when "CLOSED" then do
      if a["OK"] then do; self~closing = .nil; self~owner~app~fillBox(""); self~say("The review is closed. Tell the person what came of it.", "green"); end
      else self~say(a["WORDS"])
      if answers[2]["OK"] then self~reviews = answers[2]["DATA"]
    end
    otherwise nop
  end
::method takeInfo private unguarded
  use strict arg a
  if \a["OK"] then return
  do e over self~rows(a["DATA"], "endpoints"); if e["endpoint"] == self~name then do; self~info = e; self~owner~refresh(e); end; end
::method takeBooks private unguarded
  use strict arg answers, from
  books = .array~new; why = ""
  do i = from to answers~items - 1; if answers[i]["OK"] then books~append(answers[i]["DATA"]); else why = answers[i]["WORDS"]; end
  if books~items > 0 | why == "" then self~books = books
  if why \== "" then self~say("Some rules could not be read." why)
  x = answers~lastItem; self~check = .nil; if x["OK"] then self~check = x["DATA"]
::method moved private unguarded
  use strict arg what, answers
  a = answers[1]; m = self~move
  if \a["OK"] then do
    t = a["WORDS"]
    if what == "MOVED" & a["CODE"] == "CONFLICT" then do
      if t~pos("accept_gaps") > 0 then do; if m["GAPS"] == "" then m["GAPS"] = "ASK"; t = "Not released. In release" m["RELEASE"] "some cases have no rule, or were not all looked at. You can accept that below."; end
      else if t~pos("accept_breaks") > 0 | t~caselessPos("would break code") > 0 then do; if m["BREAKS"] == "" then m["BREAKS"] = "ASK"; t = "Not released." self~plain(t); end
      else t = "Not released." self~plain(t)
    end
    if a["CODE"] == "UNCERTAIN" then t = t "The stages below show whether it was done."
    self~say(t); self~takeInfo(answers[2]); return
  end
  self~takeInfo(answers[2])
  select case what
    when "DEV" then do
      if self~yes(a["DATA"], "released") then self~say("Release" self~first(a["DATA"], "release") "is in dev.", "green")
      else self~say("Not released." self~first(a["DATA"], "why"))
    end
    when "MOVED" then self~say("Release" m["RELEASE"] "is in" m["TO"] || ".", "green")
    otherwise self~say("Release" m["RELEASE"] "is back in" m["TO"] || ".", "green")
  end
  self~move = .nil
  self~readRelease
/* Cornerman's words for a program, as a person reads them */
::method plain private unguarded
  use strict arg t
  t = t~changeStr(", or promote it with accept_gaps", "")~changeStr(" or promote it with accept_breaks", " or say below that every caller is ready")~changeStr("with accept_breaks", "when you say below that every caller is ready")
  return self~ranges(t)
::method sentence private unguarded
  use strict arg t
  t = self~ranges(t); t = t~left(1)~upper || t~substr(2)
  do n = 1 to 99 while t~pos(".r" || n) > 0; t = t~changeStr(".r" || n || " ", " ")~changeStr(".r" || n || ",", ","); end
  if wordPos(t~right(1), ". ? !") = 0 then t = t || "."
  return t
/* ---- writing a rule ---- */
::method keyed private unguarded       -- the revision of a rule that a change is made from: the last one
  use strict arg group, id
  out = .nil
  do b over self~books; if self~first(b, "group") \== group then iterate
    do r over self~rows(b, "rules"); if self~first(r["rule"], "id") == id then if out == .nil then out = r; else if r["revision"] > out["revision"] then out = r; end
  end
  return out
::method startEdit private unguarded
  use strict arg group, id
  e = .directory~new; e["GROUP"] = group; e["ID"] = id; e["BASE"] = .nil
  nl = "0a"x
  if id == "" then t = "rule: " || nl || "title: " || nl || "source: " || nl || "from: "
  else do
    r = self~keyed(group, id); if r == .nil then return
    e["BASE"] = r["rule"]
    t = "rule:" self~first(r["rule"], "rule")~changeStr("0d"x, "")~changeStr(nl, " ") || nl || "title:" self~first(r["rule"], "title") || nl || "source:" self~first(r["rule"], "source") || nl || "from:" self~first(r["rule"], "from")
    if self~first(r["rule"], "until") \== "" then t = t || nl || "until:" self~first(r["rule"], "until")
    t = t || nl || "why: "
  end
  self~edit = e; self~drop = ""
  self~owner~app~fillBox(t)
::method pressed unguarded             -- the button in the message box
  use strict arg text
  if self~closing \== .nil then do; self~closeIt(text); return; end
  if self~edit == .nil then return
  signal on syntax name odd
  f = self~fields(text, self~RULE_FIELDS)
  signal off syntax
  e = self~edit
  if self~given(f, "rule") == "" then do; self~say("Write the rule first, after `rule:`."); return; end
  do k over .array~of("from", "until"); v = self~given(f, k); if v \== "" then if \.DeskRules~isDay(v) then do; self~say("`" || k || "` is a day, such as" .DateTime~new~isoDate~left(10) || "."); return; end; end
  if self~given(f, "source") == "" then do; self~say("Say where the rule comes from first, after `source:`: a policy, a contract, a person and a day."); return; end
  e["FIELDS"] = f
  self~ask("Looking at the rules as they are now...", "FRESH", .array~of(.array~of("rules.groups", self~args("group", e["GROUP"]))))
  return
odd:
  .DeskFault~announce("DeskRules~pressed", rc, sigl, condition("O"), condition("D"))
  self~say(condition("A")[1])
::method isDay class
  use strict arg v
  if v~length \= 10 | v~translate("", "0123456789", "0") \== "" & v~translate("0000000000", "123456789", "0") \== "0000-00-00" then return .false
  signal on syntax name no
  d = .DateTime~fromIsoDate(v || "T00:00:00.000000")
  return d~isoDate~left(10) == v
no:                                    -- not a day: that is the answer
  .DeskFault~announce("DeskRules~isDay", rc, sigl, condition("O"), condition("D"))
  return .false
::method writeIf private unguarded     -- the group as it is now: nobody's change is written over (DR02)
  use strict arg answers
  e = self~edit; if e == .nil then return
  if \answers[1]["OK"] then do; self~say(answers[1]["WORDS"] "Nothing was written."); return; end
  now = answers[1]["DATA"]
  do i = 1 to self~books~items; if self~first(self~books[i], "group") == e["GROUP"] then self~books[i] = now; end
  if e["BASE"] \== .nil then do
    r = self~keyed(e["GROUP"], e["ID"])
    if r == .nil then do; self~say("Somebody has taken this rule away meanwhile. Nothing was written."); return; end
    if self~text(r["rule"]) \== self~text(e["BASE"]) then do
      e["BASE"] = r["rule"]
      self~say("Somebody has changed this rule meanwhile. It now says: `" || self~first(r["rule"], "rule") || "`. Nothing was written. Look at your words, then press again.")
      return
    end
  end
  f = e["FIELDS"]
  if e["BASE"] == .nil then rule = .directory~new; else rule = self~copyOf(e["BASE"])
  rule["rule"] = .JsonString~new(self~given(f, "rule"))
  do k over .array~of("title", "source", "from", "until")
    if f[k] == .nil then iterate                                            -- the line was taken out: that field stays
    v = self~given(f, k); if v == "" then rule~remove(k); else rule[k] = .JsonString~new(v)
  end
  if e["BASE"] == .nil then rule["id"] = .JsonString~new(self~newId(e["GROUP"], self~given(f, "name"), self~given(f, "title")))
  c = self~args("group", e["GROUP"], "rule", self~text(rule))
  if self~given(f, "why") \== "" then c["reason"] = .JsonString~new(self~given(f, "why")~left(500)~strip)
  self~ask("Putting your rule in...", "PUT", .array~of(.array~of("rules.rule_put", c))~~appendAll(self~bookCalls))
::method newId private unguarded       -- a name that no rule of the group has
  use strict arg group, name, title
  t = name; if t == "" then t = title
  id = t~lower~translate("", xrange("00"x, "ff"x)~translate("", xrange("LOWER") || xrange("DIGIT"), " ")~space(0), " ")
  id = id~space(1)~translate("-", " ")~left(40)~strip("B", " ")~strip("B", "-")
  if id == "" then id = "rule"
  try = id
  do i = 2 while self~keyed(group, try) \== .nil; try = id || "-" || i; end
  return try
/* ---- what the person does ---- */
::method act unguarded
  use strict arg verb, rest
  select case verb
    when "change" then self~startEdit(rest~word(1), rest~word(2))
    when "new" then self~startEdit(rest, "")
    when "editno" then do; self~edit = .nil; self~closing = .nil; self~owner~app~fillBox(""); end
    when "away" then do; self~drop = rest; self~edit = .nil; end
    when "awayno" then self~drop = ""
    when "awayyes" then if self~drop \== "" then do
      parse value self~drop with group id
      self~ask("Taking the rule away...", "GONE", .array~of(.array~of("rules.rule_remove", self~args("group", group, "rule", id, "reason", "taken away in Cornerman desktop")))~~appendAll(self~bookCalls))
    end
    when "todev" then self~ask("Releasing into dev...", "DEV", .array~of(.array~of("rules.release", self~args("endpoint", self~name, "reason", "released in Cornerman desktop")), .array~of("rules.endpoints", self~args("endpoint", self~name))))
    when "on" then self~startMove(rest)
    when "return" then self~startBack(rest)
    when "movegaps" then if self~move \== .nil then self~move["GAPS"] = "YES"
    when "movebreaks" then if self~move \== .nil then self~move["BREAKS"] = "YES"
    when "moveno" then self~move = .nil
    when "moveyes" then if self~move \== .nil then do
      m = self~move
      if m["KIND"] == "ON" then self~ask("Looking at the stages as they are now...", "CERTAIN", .array~of(.array~of("rules.endpoints", self~args("endpoint", self~name))))
      else self~ask("Putting release" m["RELEASE"] "back...", "BACK", .array~of(.array~of("rules.rollback", self~args("endpoint", self~name, "stage", m["TO"], "release", m["RELEASE"], "reason", "put back in Cornerman desktop")), .array~of("rules.endpoints", self~args("endpoint", self~name))))
    end
    when "close" then do
      c = .directory~new; parse var rest c1 c2; c["REVIEW"] = c1; c["OUTCOME"] = c2
      self~closing = c; self~owner~app~fillBox("")
    end
    otherwise nop
  end
::method startMove private unguarded
  use strict arg to
  from = "dev"; if to == "prod" then from = "live"
  m = .directory~new; m["KIND"] = "ON"; m["TO"] = to; m["FROM"] = from; m["RELEASE"] = self~stageOf(from); m["GAPS"] = ""; m["BREAKS"] = ""; m["READY"] = .false; m["OLD"] = self~stageOf(to)
  r = self~releaseOf(m["RELEASE"]); m["OPEN"] = ""
  if r \== .nil then do
    n = self~first(r, "gaps"); if datatype(n, "W") then if n > 0 then do; m["GAPS"] = "ASK"; m["OPEN"] = n; end
    if m["GAPS"] == "" & r["proved"] \== .nil then if \self~yes(r, "proved") then m["GAPS"] = "ASK"
  end
  self~move = m; e = self~name
  calls = .array~of(.array~of("rules.endpoints", self~args("endpoint", e)), .array~of("rules.data", self~args("endpoint", e, "stage", from)))
  if m["OLD"] \== "" then calls~append(.array~of("rules.impact", self~args("endpoint", e, "from", to, "to", from)))
  self~ask("Looking at what would change...", "LOOKED", calls)
::method startBack private unguarded
  use strict arg where
  parse var where to number
  m = .directory~new; m["KIND"] = "BACK"; m["TO"] = to; m["FROM"] = to; m["RELEASE"] = number; m["OLD"] = self~stageOf(to); m["GAPS"] = ""; m["BREAKS"] = ""; m["OPEN"] = ""; m["READY"] = .false
  self~move = m; e = self~name
  self~ask("Looking at what would change...", "LOOKED", .array~of(.array~of("rules.endpoints", self~args("endpoint", e)), .array~of("rules.impact", self~args("endpoint", e, "from", to, "to", number))))
::method releaseOf private unguarded
  use strict arg n
  do r over self~rows(self~info, "releases"); if self~first(r, "release") == n then return r; end
  return .nil
::method earlier private unguarded     -- the release that was in a stage before, or ""
  use strict arg stage
  now = self~stageOf(stage); out = ""
  do m over self~rows(self~info, "moves"); if self~first(m, "stage") == stage & self~first(m, "release") \== now then out = self~first(m, "release"); end
  return out
::method closeIt private unguarded
  use strict arg text
  t = text~changeStr("0d"x, "")~changeStr("0a"x, " ")~strip
  if t == "" then do; self~say("Say first what you looked at and why you decided so."); return; end
  c = self~closing                    -- no agent is named: the person decides, and Cornerman refuses it with one
  self~ask("Closing the review...", "CLOSED", .array~of(.array~of("rules.review_close", self~args("review", c["REVIEW"], "outcome", c["OUTCOME"], "reason", t~left(1000)~strip)), .array~of("rules.reviews", .directory~new)))
/* ---- what the page shows ---- */
::method blocks unguarded
  select case self~view
    when "RULES" then return self~rulesBlocks
    when "RELEASE" then return self~releaseBlocks
    otherwise return self~reviewBlocks
  end
::method rulesBlocks private unguarded
  B = .DeskBlock; out = .array~new
  if self~edit \== .nil then return self~editBlocks
  if self~def == .nil then do; if self~owner~busy == "" then out~append(B~new("LINKS", , , .array~of(.array~of("Read them again", "d rules")))); return out; end
  out~append(B~new("PARA", "These are the rules as they are now. Your programs get a change after the next release."))
  if self~books~items > 0 | self~owner~busy == "" then out~appendAll(self~checkBlocks(self~check))
  warn = .stringTable~new
  do r over self~rows(self~check, "rules"); w = ""; do x over self~list(r, "warnings"); t = x; if x~isA(.directory) then t = self~first(x, "message code"); w = w self~sentence(t~string); end
    warn[self~first(r, "group") self~first(r, "rule")] = w~strip; warn["S" self~first(r, "group") self~first(r, "rule")] = self~first(r, "sentence")
  end
  do b1 over self~books
    group = self~first(b1, "group"); rules = self~rows(b1, "rules")
    if self~books~items > 1 then out~append(B~new("H2", "Group" group)); else out~append(B~new("H2", "Rules"))
    if rules~items = 0 then out~append(B~new("SOFT", "No rules yet."))
    do r over rules
      u = r["rule"]; id = self~first(u, "id"); st = self~first(r, "state")
      if self~keyed(group, id)["revision"] \= r["revision"] & wordPos(st, "ENDED REPLACED") > 0 then iterate          -- older ones: the history has them
      key = group id
      if self~drop == key & self~keyed(group, id)["revision"] = r["revision"] then do
        out~append(B~new("CARD", "`" || self~words(u, warn["S" key]) || "`" || "0a"x || "Cases that only this rule settles have no answer then. It counts after the next release, and the history stays.", "amber", .array~of(.array~of("Take it away", "d awayyes", .true), .array~of("Leave it", "d awayno", .false)), "Take this rule away?"))
        iterate
      end
      t = "`" || self~words(u, warn["S" key]) || "`" || "0a"x || self~facts(r)
      if warn[key] \== .nil then if warn[key] \== "" then t = t || "0a"x || warn[key]
      acts = .array~new
      if self~keyed(group, id)["revision"] = r["revision"] & id~words = 1 then do
        if self~first(u, "rule") \== "" then acts~append(.array~of("Change it", "d change" key, .false))
        acts~append(.array~of("Take it away...", "d away" key, .false))
      end
      title = self~first(u, "title id"); tone = ""; if warn[key] \== .nil then if warn[key] \== "" then tone = "amber"
      out~append(B~new("CARD", t, tone, acts, title))
    end
    out~append(B~new("LINKS", , , .array~of(.array~of("Add a rule", "d new" group), .array~of("Ask my agent for one", "d agentrule"))))
  end
  return out
::method words private unguarded       -- a rule in the rules' own form
  use strict arg u, sentence
  if self~first(u, "rule") \== "" then return self~first(u, "rule")~changeStr("0d"x, "")~changeStr("0a"x, " ")
  if sentence \== .nil then if sentence \== "" then return sentence~changeStr("0d"x, "")~changeStr("0a"x, " ")
  if self~first(u, "language") \== "" then return "a table or a text in" self~first(u, "language")
  return self~text(u)
::method facts private unguarded
  use strict arg r
  u = r["rule"]; st = self~first(r, "state")
  p = "IN_FORCE COMING ENDED REPLACED REMOVED"~wordPos(st); t = st~lower
  if p > 0 then t = .array~of("In force", "Not yet in force", "Ended", "Replaced", "Taken away")[p]
  if self~first(r, "inForceFrom") \== "" then t = t "from" self~first(r, "inForceFrom")
  if self~first(r, "inForceUntil") \== "" then t = t "until" self~first(r, "inForceUntil")
  if u["regions"] \== .nil then t = t || ", only in" self~several(u["regions"])
  if u["exceptRegions"] \== .nil then t = t || ", not in" self~several(u["exceptRegions"])
  if self~yes(u, "mandatory") then t = t || ", mandatory"
  t = t || "."
  if self~first(u, "source") \== "" then t = t "Source:" self~first(u, "source") || "."; else t = t "No source is named."
  if self~first(u, "owner") \== "" then t = t "Owner:" self~first(u, "owner") || "."
  return t
::method several private unguarded
  use strict arg v
  if \v~isA(.array) then return self~shown(v)
  t = ""; do x over v; if t \== "" then t = t || ", "; t = t || self~shown(x); end
  return t
::method checkBlocks private unguarded -- conflicts first, then holes, in Cornerman's words, with an example each
  use strict arg c
  B = .DeskBlock; out = .array~new
  if c == .nil then return .array~of(B~new("SOFT", "The check could not be read.", "amber"))
  bad = .array~new; other = .array~new
  do f over self~rows(c, "findings")
    m = self~first(f, "message"); if m == "" then iterate
    if f["region"] \== .nil then if self~pairsOf(f["region"]["example"]) \== "" then m = self~sentence(m) "For example:" self~pairsOf(f["region"]["example"])
    if self~first(f, "severity") == "ERROR" then bad~append(self~sentence(m)); else if self~first(f, "code") \== "USE_NOT_CHECKED" then other~append(self~sentence(m))
  end
  gaps = self~rows(c, "gaps"); g = .array~new
  do x over gaps; if g~items = 4 then leave; g~append(self~sentence("When" self~first(x, "when")) "For example:" self~pairsOf(x["example"]) || "."); end
  if gaps~items > g~items then g~append("And" (gaps~items - g~items) "more.")
  if bad~items = 0 & self~first(c, "status") == "INCOMPATIBLE" then bad~append(self~sentence(self~first(c, "why status")))
  if bad~items > 0 then out~append(B~new("CARD", bad~section(1, 6)~makeString("L", "0a"x), "red", , "Rules disagree or cannot be read"))
  if gaps~items > 0 then out~append(B~new("CARD", g~makeString("L", "0a"x), "amber", .array~of(.array~of("Answer them one by one", "d holes", .true)), self~counted(gaps~items, "kind of case has no rule", "kinds of cases have no rule")))
  if bad~items = 0 & gaps~items = 0 then do
    t = "Cornerman looked at every kind of case."; if \self~sure(c) then t = "Not every kind of case could be looked at, so this is not proved."
    out~append(B~new("CARD", t, "green", , "Every case that was looked at has one answer"))
  end
  if other~items > 0 then do; do o over other~section(1, 6); out~append(B~new("POINT", o)); end; end
  n = self~first(c, "casesBrokenCount")
  if n \== "" & n \== "0" then out~append(B~new("CARD", "They are answers that you keep. Until that is settled, no release goes to live or prod.", "amber", .array~of(.array~of("Look at them", "d back", .false)), self~counted(n, "kept answer is", "kept answers are") "not what the rules say now"))
  return out
::method sure private unguarded
  use strict arg c
  if c["proved"] \== .nil then return self~yes(c, "proved")
  if \c["proof"]~isA(.directory) then return .false
  do k over c["proof"]~allIndexes; if self~first(c["proof"][k], "proof") \== "PROVED" then return .false; end
  return .true
::method pairsOf private unguarded
  use strict arg d
  if \d~isA(.directory) then return ""
  t = ""; do n over d~allIndexes~sort; if t \== "" then t = t || ", "; t = t || n self~shown(d[n]); end
  return t
::method editBlocks private unguarded
  B = .DeskBlock; out = .array~new; e = self~edit
  if e["ID"] == "" then out~append(B~new("H2", "A new rule in the group" e["GROUP"])); else out~append(B~new("H2", "Change the rule" self~first(e["BASE"], "title id")))
  out~append(B~new("PARA", "Write it like this: `if amount > 500 then permitted -> no`. You can use =, !=, <, <=, >, >=, `in (...)`, and, or, not, and brackets. Text stands in quotes."))
  do p over self~rows(self~def, "parameters"); out~append(B~new("POINT", "`" || self~first(p, "name") || "`" self~kindOf(p))); end
  t = ""
  do p over self~rows(self~def, "returns"); t = strip(t "`" || self~first(p, "name") || "`" self~kindOf(p) || "."); end
  out~append(B~new("PARA", "The answer after `->`:" t))
  out~append(B~new("SOFT", "`from:` is the day it comes into force; empty means now." self~laterWords(e)))
  if e["BASE"] \== .nil then do
    keep = ""; do k over e["BASE"]~allIndexes~sort; if wordPos(k, "id rule title source from until") = 0 then keep = keep || "," k self~shown(e["BASE"][k]); end
    if keep \== "" then out~append(B~new("SOFT", "This stays as it is:" keep~substr(3) || "."))
  end
  out~append(B~new("LINKS", , , .array~of(.array~of("Leave it as it was", "d editno"))))
  return out
::method laterWords private unguarded
  use strict arg e
  if e["ID"] == "" then return ""
  return "With a later day the rule of today holds until the day before."
::method kindOf private unguarded
  use strict arg p
  t = self~first(p, "type")~lower
  select case self~first(p, "type")
    when "NUMBER" then do; t = "a number"
      if p["min"] \== .nil & p["max"] \== .nil then t = "a number from" p["min"] "to" p["max"]; else if p["min"] \== .nil then t = "a number from" p["min"] "up"; else if p["max"] \== .nil then t = "a number up to" p["max"]
    end
    when "BOOLEAN" then t = "yes or no, written true or false"
    when "DATE" then t = "a day"
    when "STRING" then t = "text"
    when "ROWS" then t = "a list with several columns"
    otherwise nop
  end
  if p["values"]~isA(.array) then t = "one of:" self~several(p["values"])
  if self~yes(p, "list") then t = "a list," t
  if self~first(p, "title") \== "" then t = self~first(p, "title") "(" || t || ")"
  return t
/* ---- releases ---- */
::method releaseBlocks private unguarded
  B = .DeskBlock; out = .array~new
  if self~move \== .nil then return self~moveBlocks
  if self~info == .nil then do; if self~owner~busy == "" then out~append(B~new("LINKS", , , .array~of(.array~of("Look again", "d release")))); return out; end
  out~append(B~new("PARA", "A release is your rules at one moment, checked together. dev is for trying, live for programs that ask for it, prod for all others."))
  out~append(B~new("H2", "Your rules as they are now")); dev = self~stageOf("dev")
  if self~check \== .nil then do
    out~appendAll(self~checkBlocks(self~check))
    same = .false; if self~change \== .nil & dev \== "" then same = self~first(self~change, "status") == "NO_CHANGE"
    if same then out~~append(B~new("SOFT", "Release" dev "in dev answers every case in the same way. A new one would differ only in what the rules say beside the answers, such as a title or a source."))~append(B~new("LINKS", , , .array~of(.array~of("Release into dev all the same", "d todev"))))
    else do
      if self~change \== .nil then out~appendAll(self~changeBlocks(self~change, "What dev would answer differently"))
      out~append(B~new("CARD", "Programs get it only when they ask for dev.", , .array~of(.array~of("Release into dev", "d todev", .true)), "Ready to try?"))
    end
  end
  out~append(B~new("H2", "Stages"))
  do s over .array~of("dev", "live", "prod")
    n = self~stageOf(s); acts = .array~new; from = "dev"; if s == "prod" then from = "live"
    t = "Nothing is here yet."
    if n \== "" then do
      r = self~releaseOf(n); t = "Release" n || "."
      if r \== .nil then do
        t = "Release" n "of" self~first(r, "at")~left(10) || "."; g = self~first(r, "gaps")
        if g \== "" & g \== "0" then t = t self~counted(g, "kind of case has", "kinds of cases have") "no rule in it."
        if self~first(r, "check") == "INCOMPATIBLE" then t = t "Rules disagree in it, so it cannot go further."
      end
    end
    f = self~stageOf(from)
    if s \== "dev" & f \== "" & f \== n then do
      r = self~releaseOf(f); can = .true; if r \== .nil then can = self~first(r, "check") \== "INCOMPATIBLE"
      if can then acts~append(.array~of("Put release" f "of" from "here...", "d on" s, s == "live"))
    end
    old = self~earlier(s); if n \== "" & old \== "" then acts~append(.array~of("Put release" old "back...", "d return" s old, .false))
    out~append(B~new("CARD", t, , acts, s))
  end
  if self~data \== .nil then out~appendAll(self~dataBlocks(self~data, "Data protection, for the release in dev"))
  moves = self~rows(self~info, "moves")
  if moves~items > 0 then do
    out~append(B~new("H2", "What happened"))
    do i = moves~items to max(1, moves~items - 7) by -1
      m = moves[i]; a = self~first(m, "action"); t = "Release" self~first(m, "release") a
      if a == "released" then t = t "into dev"; else if a == "rolled back" then t = t "in" self~first(m, "stage"); else t = t "to" self~first(m, "stage")
      t = t || "," self~first(m, "at")~left(10); by = self~first(m, "by"); p = by~pos(" through "); if p > 0 then t = t || ", through" by~substr(p + 9)
      if self~first(m, "reason") \== "" then t = t || ":" self~first(m, "reason")
      out~append(B~new("POINT", t || "."))
    end
  end
  return out
::method changeBlocks private unguarded
  use strict arg c, title
  B = .DeskBlock; out = .array~new; l = .array~new; all = self~rows(c, "changes")
  do x over all
    if l~items = 6 then do; l~append("And" (all~items - 6) "more."); leave; end
    l~append(self~sentence("When" self~first(x, "when")) self~first(x, "output") "was" self~answerWord(x["was"]) || ", then" self~answerWord(x["is"]) || ". For example:" self~pairsOf(x["example"]) || ".")
  end
  n = self~list(c, "notCompared"); do x over n~section(1, min(3, n~items)); t = x; if x~isA(.directory) then t = self~first(x, "message why name"); l~append("Not compared:" self~sentence(t~string)); end
  if all~items = 0 & n~items = 0 then return .array~of(B~new("SOFT", "No answer changes."))
  out~append(B~new("CARD", l~makeString("L", "0a"x), "steel", , title))
  return out
::method answerWord private unguarded
  use strict arg v
  if v == .nil then return "nothing"
  if v~string == "GAP" then return "no answer"
  if v~string == "CONFLICT" then return "no answer, because rules disagree"
  return '"' || self~shown(v) || '"'
::method moveBlocks private unguarded  -- one step, all that it changes, and the person's own press for each thing to accept (DR04)
  B = .DeskBlock; out = .array~new; m = self~move
  to = m["TO"]; n = m["RELEASE"]
  if m["KIND"] == "ON" then title = "Put release" n "into" to || "?"; else title = "Put release" n "back into" to || "?"
  out~append(B~new("H2", title))
  if \m["READY"] then return out
  if m["CHANGE"] \== .nil then out~appendAll(self~changeBlocks(m["CHANGE"], "What" to "will answer differently"))
  else if m["OLD"] == "" then out~append(B~new("SOFT", "Nothing is in" to "yet, so no program there changes its answer."))
  else out~append(B~new("CARD", "Cornerman did not say what changes against release" m["OLD"] || ".", "amber"))
  if m["DATA"] \== .nil then out~appendAll(self~dataBlocks(m["DATA"], "Data protection"))
  waits = .false
  if m["GAPS"] == "ASK" then do
    waits = .true; t = "Not every kind of case was looked at in this release."; if m["OPEN"] \== "" then t = self~counted(m["OPEN"], "kind of case has", "kinds of cases have") "no rule in this release. Programs get no decision there."
    out~append(B~new("CARD", t, "amber", .array~of(.array~of("I know, and accept it", "d movegaps", .false)), "Holes"))
  end
  if m["BREAKS"] == "ASK" then do; waits = .true; out~append(B~new("CARD", "Programs that call this decision now must be changed for this release. Accept it only when each of them is ready.", "amber", .array~of(.array~of("Every caller is ready", "d movebreaks", .false)), "It breaks callers")); end
  if m["GAPS"] == "YES" then out~append(B~new("SOFT", "You accept the holes."))
  if m["BREAKS"] == "YES" then out~append(B~new("SOFT", "You said that every caller is ready."))
  t = "Programs that ask for live get these rules at once."; if to == "prod" then t = "Programs get these rules at once, unless they name another stage."; if to == "dev" then t = "Programs that ask for dev get these rules at once."
  acts = .array~new; if waits then t = "First answer what stands above."; else acts~append(.array~of(title~strip("T", "?"), "d moveyes", .true))
  acts~append(.array~of("Leave it as it is", "d moveno", .false))
  out~append(B~new("CARD", t, "steel", acts))
  return out
::method dataBlocks private unguarded  -- in Cornerman's words; what it forbids it refuses itself (DR06)
  use strict arg d, title
  B = .DeskBlock; out = .array~new; l = .array~new; tone = ""
  do f over self~rows(d, "findings")
    s = self~first(f, "severity"); if wordPos(s, "ERROR REFUSE STOP") > 0 then tone = "red"; else if s == "ASK" & tone == "" then tone = "amber"
    if l~items < 8 then l~append(self~sentence(self~first(f, "message code")))
  end
  if l~items = 0 then return out
  acts = .array~new; do f over self~rows(d, "findings"); if self~first(f, "severity") == "ASK" then acts = .array~of(.array~of("Answer it", "d holes", .false)); end
  out~append(B~new("H2", title)); out~append(B~new("CARD", l~makeString("L", "0a"x), tone, acts))
  out~append(B~new("SOFT", "This is not legal advice. What you answer counts after the next release."))
  return out
/* ---- reviews ---- */
::method reviewBlocks private unguarded
  B = .DeskBlock; out = .array~new
  out~append(B~new("H1", "Reviews"))
  out~append(B~new("PARA", "Somebody did not agree with a decision about them, or was held up, and asked for a person. Each is due a month after the request came."))
  if self~reviews == .nil then return out
  all = self~rows(self~reviews, "reviews"); open = 0
  if self~closing \== .nil then do
    c = self~closing; t = "the decision stands"; if c["OUTCOME"] == "CHANGED" then t = "the decision is changed"
    out~append(B~new("CARD", "You close it as:" t || ". Do this only when you looked at the case yourself and could have changed it. Write below what you looked at and why. No personal data.", "amber", .array~of(.array~of("Not now", "d editno", .false)), "Review" c["REVIEW"]))
    return out
  end
  do r over all
    if self~first(r, "state") \== "OPEN" then iterate
    open = open + 1; n = self~first(r, "review"); tone = ""; t = "Due on" self~first(r, "due") || "."
    if self~yes(r, "late") then do; tone = "red"; t = "It was due on" self~first(r, "due") || ". It is late."; end
    t = t "Decided on" self~first(r, "decided")~left(10) "in" self~first(r, "stage") || ", asked for on" self~first(r, "received") || "."
    if self~first(r, "delayed delayReason") \== "" then t = t "Put off:" self~first(r, "delayReason delayed") || "."
    out~append(B~new("CARD", t, tone, .array~of(.array~of("The decision stands...", "d close" n "UPHELD", .false), .array~of("I changed it...", "d close" n "CHANGED", .false)), "Review" n || ":" self~first(r, "what")))
  end
  if open = 0 then out~append(B~new("CARD", "Nobody waits for a person.", "green"))
  shown = 0
  do i = all~items to 1 by -1
    r = all[i]; if self~first(r, "state") == "OPEN" then iterate
    if shown = 0 then out~append(B~new("H2", "Closed")); shown = shown + 1; if shown > 10 then leave
    w = "the decision stands"; if self~first(r, "state") == "CHANGED" then w = "the decision was changed"
    out~append(B~new("POINT", "Review" self~first(r, "review") || "," self~first(r, "what") || ":" w || "."))
  end
  out~append(B~new("LINKS", , , .array~of(.array~of("Read them again", "d reviews"))))
  return out
