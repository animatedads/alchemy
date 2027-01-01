/* DeskMatters.cls -- Cornerman desktop: matters that will be looked at again. The plugin sheet (Claude (Fable 5.2)) keeps facts,
 * decisions and what each decision needs; the person says which facts hold, and who said so. The plugin grounds (the same) is
 * for a matter that must be argued, and is shown here to read only. Tom Dyer's ruling of 31 Dec 2026 says which is for what.
 * (MS01-MS10, REQ-00018661.) Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 Jan 2027. */
::requires "DeskFault.cls"
::requires "DeskPage.cls"
::requires "DeskReader.cls"
::class DeskMatters public subclass DeskReader
::constant module_version "0.1-dev29"
::constant module_lastChanged "2027-01-01"
::attribute owner
::attribute view get                   -- LIST  SHEET  NEW  TIME  ARGUED
::attribute view private set
::attribute sheets get                 -- the rows of sheet.sheets, or .nil
::attribute sheets private set
::attribute argued get                 -- the rows of grounds.matters, or .nil when there is no such plugin
::attribute argued private set
::attribute keepTime get               -- the answer of sheet.policy, or .nil
::attribute keepTime private set
::attribute sheet get                  -- the sheet that is open, or .nil
::attribute sheet private set
::attribute moved get                  -- the answer of the last sheet.set, for what fell and what stands again, or .nil
::attribute moved private set
::attribute ground get                 -- the answer of grounds.matter, or .nil
::attribute ground private set
::attribute fact get                   -- "OUT STOCK" or "HOLDS STOCK": the fact that the form is about, or ""
::attribute fact private set
::attribute asking get                 -- "FORGET name"  "TIME days from"  or ""
::attribute asking private set
::attribute written get                -- the form of a new sheet as it was sent
::attribute written private set
::method init
  use strict arg owner
  self~owner = owner; self~clear
::method clear unguarded
  self~view = "LIST"; self~sheets = .nil; self~argued = .nil; self~keepTime = .nil; self~sheet = .nil; self~moved = .nil; self~ground = .nil; self~fact = ""; self~asking = ""; self~written = ""
::method say private unguarded
  use strict arg words, tone = "amber"
  self~owner~said = words; self~owner~saidTone = tone
::method ask private unguarded
  use strict arg words, what, calls
  self~owner~askFor(words, "MATTER" what, calls)
::method call private unguarded        -- a call with its request as JSON text
  use strict arg tool, d
  return .array~of(tool, self~args("request", self~text(d)))
::method plainCall private unguarded   -- a call that takes nothing
  use strict arg tool
  return .array~of(tool, .directory~new)
::method named private unguarded
  use strict arg name
  d = .directory~new; d["matter"] = .JsonString~new(name); return d
::method truth private unguarded
  use strict arg b
  if b then return .JSONBoolean~true
  return .JSONBoolean~false
/* ---- the message box ---- */
::method boxHeight unguarded
  select case self~view
    when "NEW" then return 230
    when "TIME" then return 118
    when "SHEET" then if self~fact \== "" then return 140
    otherwise nop
  end
  return 0
::method boxLabel unguarded
  select case self~view
    when "NEW" then return "Keep it"
    when "TIME" then return "Set it"
    otherwise return "Write it down"
  end
::method boxHint unguarded
  select case self~view
    when "NEW" then return "Name | in words | what you have for it | yes or no"
    when "TIME" then return "count: from the last change, or from the first day"
    otherwise return "by: who or what said so"
  end
::method refill unguarded
  nl = "0a"x; t = ""
  select case self~view
    when "NEW" then do; t = self~written; if t == "" then t = "matter: " || nl || "fact: " || nl || "decision: "; end
    when "TIME" then t = "days: " || nl || "count: last change"
    when "SHEET" then if self~fact \== "" then do; t = "have: " || nl; if self~fact~word(1) == "HOLDS" & self~onRecord(self~fact~word(2)) then t = t || "record: " || nl; t = t || "by: "; end      -- the cursor stands in the last line, and that one is needed
    otherwise nop
  end
  self~owner~app~fillBox(t, t \== "")
::method go private unguarded
  use strict arg v
  self~view = v; self~fact = ""; self~asking = ""; self~refill
::method factOf private unguarded      -- a fact of the sheet that is open, or .nil
  use strict arg id
  do x over self~rows(self~sheet, "facts"); if self~first(x, "id") == id then return x; end
  return .nil
::method onRecord private unguarded
  use strict arg id
  x = self~factOf(id); if x == .nil then return .false
  return self~yes(x, "needsRecord")
/* ---- answers ---- */
::method came unguarded
  use strict arg what, answers
  a = answers[1]; w = what~word(1)
  if w == "LIST" then do; self~tookList(answers); return; end
  if \a["OK"] then do
    if a["CODE"] == "NO_RULES" & a["AWAY"] \== .nil then self~say("That does not answer at the moment. Try it again.")
    else if a["CODE"] == "NO_RULES" then self~say("Your Cornerman does not have the plugin for matters. Your decisions work without it.")
    else if a["CODE"] == "UNCERTAIN" then self~say("It is not certain that this arrived:" a["WORDS"] "Read the sheet again before you send it once more.")
    else self~say(a["WORDS"])
    return
  end
  d = a["DATA"]; st = self~first(d, "status")
  if st \== "DONE" then do
    t = self~first(d, "why inWords"); if t == "" then t = self~spoken(st)
    self~say(self~sentence(t))
    if w == "SET" & st == "CONFLICT" then do; self~fact = ""; self~refill; self~say("Somebody changed this sheet meanwhile. Nothing of yours was written. This is how it stands now."); self~ask("Reading it again...", "AGAIN", .array~of(self~call("sheet.read", self~named(self~first(self~sheet, "matter"))))); end
    if st == "POLICY_NEEDED" then self~say("Nothing is kept yet. First somebody has to say for how long sheets are kept.")
    if w == "SHEET" then do; self~view = "LIST"; self~sheet = .nil; end
    if w == "ARGUED" then do; self~view = "LIST"; self~ground = .nil; end
    return
  end
  select case w
    when "SHEET" then do; self~sheet = d; self~moved = .nil; self~go("SHEET"); end
    when "AGAIN" then self~sheet = d
    when "SET" then do; self~moved = d; self~sheet = d; self~go("SHEET"); self~ask("Reading it...", "AGAIN", .array~of(self~call("sheet.read", self~named(self~first(d, "matter"))))); end
    when "KEPT" then do; self~written = ""; self~sheet = d; self~moved = .nil; self~go("SHEET"); self~say("It is kept.", "green"); self~ask("Reading it...", "AGAIN", .array~of(self~call("sheet.read", self~named(self~first(d, "matter"))))); end
    when "FORGOTTEN" then do; self~readList; self~say("The sheet" self~first(d, "matter") "is gone, with its history.", "green"); end
    when "TIME" then do; self~keepTime = d; self~readList; self~say(self~first(d, "inWords"), "green"); end
    when "ARGUED" then do; self~ground = d; self~go("ARGUED"); end
    otherwise nop
  end
::method tookList private unguarded    -- three calls; each plugin may be missing without the other (MS10)
  use strict arg l
  self~sheets = .nil; self~argued = .nil
  if l[1]["OK"] then self~sheets = self~rows(l[1]["DATA"], "sheets")
  if l[2]["OK"] then self~keepTime = l[2]["DATA"]
  if l[3]["OK"] then self~argued = self~rows(l[3]["DATA"], "matters")
  if l[1]["OK"] then return
  if l[1]["AWAY"] \== .nil then t = "The sheets do not answer at the moment. Try it again."
  else if l[1]["CODE"] \== "NO_RULES" then t = l[1]["WORDS"]
  else if l[3]["OK"] then t = "Your Cornerman does not have the plugin for sheets. What was argued is below."
  else t = "Your Cornerman does not have the plugin for matters. Your decisions work without it."
  self~say(t)
/* ---- what the person does ---- */
::method readList private unguarded
  self~sheet = .nil; self~ground = .nil; self~moved = .nil; self~go("LIST")
  self~ask("Reading your matters...", "LIST", .array~of(self~plainCall("sheet.sheets"), self~plainCall("sheet.policy"), self~plainCall("grounds.matters")))
::method act unguarded
  use strict arg verb, rest
  select case verb
    when "matters" then self~readList
    when "matterone" then self~ask("Reading it...", "SHEET", .array~of(self~call("sheet.read", self~named(rest))))
    when "matterargued" then self~ask("Reading it...", "ARGUED", .array~of(self~call("grounds.matter", self~named(rest))))
    when "matterout", "matterholds" then if self~view == "SHEET" & self~factOf(rest) \== .nil then do; self~asking = ""; self~fact = verb~substr(7)~upper rest; self~refill; end
    when "matterno" then do; self~fact = ""; self~asking = ""; self~refill; end
    when "matternew" then self~go("NEW")
    when "matterexample" then do; self~written = .resources["EXAMPLE"]~makeString("L", "0a"x); self~go("NEW"); end
    when "mattertime" then self~go("TIME")
    when "mattertimeyes" then if self~asking~word(1) == "TIME" then self~setTime(self~asking~word(2), self~asking~word(3))
    when "matterforget" then if self~sheet \== .nil then do; self~fact = ""; self~refill; self~asking = "FORGET" self~first(self~sheet, "matter"); end
    when "matterforgetyes" then if self~asking~word(1) == "FORGET" then do; n = self~asking~word(2); self~asking = ""; self~ask("Forgetting it...", "FORGOTTEN", .array~of(self~call("sheet.forget", self~named(n)))); end
    when "matterask" then self~owner~app~taskFromPage("Help me write down a matter as a sheet for my Cornerman. Ask me for what you do not know, and make nothing up: a name, the facts, each with what we have for it and whether it holds now, the decisions, and for each decision everything that it needs. Look for needs that I forgot, because they cannot be changed afterwards. Then suggest it. This is the matter:" || "0a0a"x, "READY")
    when "matterweigh" then if self~ground \== .nil then self~owner~app~taskFromPage("Look at the matter" self~first(self~ground, "matter") "in my Cornerman with grounds_matter. Tell me in plain words what it rests on, what is in dispute, and which single record would change the most. Then try with grounds_revise what the following would do. That keeps nothing. What came up: ", "READY")
    otherwise nop
  end
::method setTime private unguarded
  use strict arg days, from
  d = .directory~new; d["keepDays"] = days; d["countFrom"] = .JsonString~new(from); self~asking = ""
  self~ask("Writing it down...", "TIME", .array~of(self~call("sheet.policy_put", d)))
::method pressed unguarded
  use strict arg text
  signal on syntax name odd
  select case self~view
    when "NEW" then do; self~written = text; self~ask("Keeping it...", "KEPT", .array~of(self~call("sheet.keep", self~sheetOf(text)))); end
    when "TIME" then do
      f = self~fields(text, "days count"); n = self~given(f, "days")
      if \n~dataType("W") | n~length > 4 then raise syntax 93.900 array("`days` takes a whole number, 1 to 3650.")
      if n < 1 | n > 3650 then raise syntax 93.900 array("`days` takes a whole number, 1 to 3650.")
      n = n % 1; c = self~given(f, "count")~lower
      select
        when c~pos("last") > 0 then c = "LAST_CHANGE"
        when c~pos("first") > 0 then c = "FIRST_KEPT"
        otherwise raise syntax 93.900 array("`count` takes `last change` or `first day`.")
      end
      if self~yes(self~keepTime, "set") then self~asking = "TIME" n c; else self~setTime(n, c)
    end
    when "SHEET" then if self~fact \== "" then self~setFact(text)
    otherwise nop
  end
  return
odd:
  .DeskFault~announce("DeskMatters~pressed", rc, sigl, condition("O"), condition("D"))
  w = "That cannot be read."; if condition("A")~isA(.array) then if condition("A")~items > 0 & condition("O")~code = 93.900 then w = condition("A")[1]
  self~say(w)
::method setFact private unguarded
  use strict arg text
  f = self~fields(text, "by have record"); by = self~given(f, "by"); id = self~fact~word(2); holds = self~fact~word(1) == "HOLDS"
  if by == "" then raise syntax 93.900 array("Say who or what said so, such as `by: letter of the bank of 3 May`. It stays in the history.")
  x = .directory~new; x["id"] = .JsonString~new(id); x["holds"] = self~truth(holds); x["by"] = .JsonString~new(by)
  if self~given(f, "have") \== "" then x["have"] = .JsonString~new(self~given(f, "have"))
  if holds & self~onRecord(id) then do
    if \self~isYes(self~given(f, "record")) then raise syntax 93.900 array("This fact holds only on a record, and not on a word. When `by` names a record that shows it, write `record: yes`.")
    x["record"] = self~truth(.true)
  end
  d = self~named(self~first(self~sheet, "matter")); d["facts"] = .array~of(x); v = self~first(self~sheet, "version"); if v~dataType("W") then d["expectedVersion"] = v
  self~ask("Writing it down...", "SET", .array~of(self~call("sheet.set", d)))
::method sheetOf private unguarded     -- the form of a new sheet as the request that the tool takes
  use strict arg text
  f = self~fields(text, "matter fact decision"); name = self~given(f, "matter")
  if name == "" | name~words > 1 then raise syntax 93.900 array("`matter` is a name in one word, such as `order-812`.")
  d = self~named(name); facts = .array~new; decs = .array~new
  if f["fact"] \== .nil then do l over f["fact"]
    if l == "" then iterate
    parse var l id "|" says "|" have "|" now "|" rec; self~oneWord(id, "fact", l); x = .directory~new
    if says~strip == "" then raise syntax 93.900 array("The fact `" || id~strip || "` is not said in words. Write it as `PAID | the order is paid | bank statement | yes`.")
    if \self~isYes(now~strip) & \self~isNo(now~strip) then raise syntax 93.900 array("The fact `" || id~strip || "` does not say whether it holds now: yes or no, in the fourth place.")
    x["id"] = .JsonString~new(id~strip~upper); x["says"] = .JsonString~new(says~strip); x["have"] = .JsonString~new(have~strip); x["holds"] = self~truth(self~isYes(now~strip))
    if rec~strip~lower == "record" then x["needsRecord"] = self~truth(.true)
    else if rec~strip \== "" then raise syntax 93.900 array("In the fifth place of a fact stands `record`, when it may hold only on a record, or nothing.")
    facts~append(x)
  end
  if f["decision"] \== .nil then do l over f["decision"]
    if l == "" then iterate
    parse var l id "|" says "|" needs; self~oneWord(id, "decision", l); x = .directory~new
    if says~strip == "" | needs~strip == "" then raise syntax 93.900 array("Write a decision as `SHIP | send the parcel | PAID ADDRESS`: its name, what is done, and everything that it needs.")
    n = .array~new; do y over needs~changeStr(",", " ")~upper~space(1)~makeArray(" "); n~append(.JsonString~new(y)); end
    x["id"] = .JsonString~new(id~strip~upper); x["says"] = .JsonString~new(says~strip); x["needs"] = n; decs~append(x)
  end
  if facts~items = 0 | decs~items = 0 then raise syntax 93.900 array("A sheet needs at least one fact and one decision.")
  d["facts"] = facts; d["decisions"] = decs
  return d
::method oneWord private unguarded
  use strict arg id, kind, l
  if id~words \= 1 then raise syntax 93.900 array("A" kind "begins with its name in one word and then `|`. This does not:" l~left(60)~strip || ".")
/* ---- what the page shows ---- */
::method spoken private unguarded
  use strict arg t
  return t~lower~translate(" ", "_")
::method sentence private unguarded
  use strict arg t
  t = t~left(1)~upper || t~substr(2); if wordPos(t~right(1), ". ? !") = 0 then t = t || "."
  return t
::method day private unguarded
  use strict arg t
  return t~left(10)
::method saysOf private unguarded      -- a fact or a decision of the sheet by its words, with its name
  use strict arg id
  do k over .array~of("facts", "decisions"); do x over self~rows(self~sheet, k); if self~first(x, "id") == id then return self~first(x, "says") "`" || id || "`"; end; end
  return "`" || id || "`"
::method allOf private unguarded
  use strict arg d, key
  t = ""; do x over self~list(d, key); t = t || "; " || self~saysOf(x~string); end
  return t~substr(3)
::method blocks unguarded
  select
    when self~view == "SHEET" & self~sheet \== .nil then return self~sheetBlocks
    when self~view == "ARGUED" & self~ground \== .nil then return self~groundBlocks
    when self~view == "NEW" then return self~newBlocks
    when self~view == "TIME" then return self~timeBlocks
    otherwise return self~listBlocks
  end
::method top private unguarded
  use strict arg title, home
  B = .DeskBlock; l = .array~of(.array~of("All decisions", "d list")); if \home then l~append(.array~of("All matters", "d matters"))
  out = .array~of(B~new("LINKS", , , l), B~new("H1", title))
  if self~owner~said \== "" then out~append(B~new("CARD", self~owner~said, self~owner~saidTone))
  return out
::method listBlocks private unguarded
  B = .DeskBlock; out = self~top("Matters", .true)
  if self~sheets \== .nil then do
    out~append(B~new("PARA", "A matter that will be looked at again: its facts, its decisions, and what each decision needs. When a fact does not hold any more, the sheet says which decisions fall with it."))
    do falling over .array~of(.true, .false)                 -- what falls first
      do x over self~sheets
        n = self~first(x, "fall"); if (n \== "" & n \== "0") \= falling then iterate
        t = self~counted(self~first(x, "stand"), "decision stands", "decisions stand"); tone = ""; if falling then do; t = self~counted(n, "decision falls", "decisions fall") || "," t; tone = "red"; end
        b1 = B~new("CARD", t || ". Changed" self~day(self~first(x, "changed")) || ", kept until" self~day(self~first(x, "keptUntil")) || ".", tone, .array~of(.array~of("Open", "d matterone" self~first(x, "matter"), .false)), self~first(x, "matter")); out~append(b1)
      end
    end
    if self~yes(self~keepTime, "set") then do
      out~append(B~new("CARD", "Write it as a form, begin with the example, or let your agent ask you for it and suggest it.", "steel", .array~of(.array~of("Write one", "d matternew", .true), .array~of("Work it out with my agent", "d matterask", .false), .array~of("Show me the example", "d matterexample", .false)), "A new sheet"))
      out~append(B~new("SOFT", self~first(self~keepTime, "inWords"))); out~append(B~new("LINKS", , , .array~of(.array~of("Change how long", "d mattertime"))))
    end
    else if self~keepTime \== .nil then out~append(B~new("CARD", "No sheet is kept before your company has said for how long. Somebody who answers for its records should say it.", "amber", .array~of(.array~of("Say how long", "d mattertime", .true)), "How long are sheets kept?"))
  end
  if self~argued \== .nil then do
    out~append(B~new("H2", "Matters that were argued")); out~append(B~new("SOFT", "For a decision that will be disputed: claims, the evidence for and against each, and what it allows you to say. To read here; your agent can weigh a new one."))
    if self~argued~items = 0 then out~append(B~new("PARA", "None is kept."))
    do x over self~argued
      tone = ""; n = self~first(x, "fall"); if n \== "" & n \== "0" then tone = "red"
      out~append(B~new("CARD", self~counted(self~first(x, "stand"), "decision stands", "decisions stand") || "," self~counted(n, "falls", "fall") || ". Changed" self~day(self~first(x, "changed")) || ".", tone, .array~of(.array~of("Read it", "d matterargued" self~first(x, "matter"), .false)), self~first(x, "matter")))
    end
  end
  return out
::method newBlocks private unguarded
  B = .DeskBlock; out = self~top("A new sheet", .false)
  out~append(B~new("POINT", "`fact: PAID | the order is paid | bank statement of 2 May | yes` A name, the fact in words, what you have for it, and whether it holds now."))
  out~append(B~new("POINT", "`| record` behind it, when the fact may hold only on a record and not on somebody's word."))
  out~append(B~new("POINT", "`decision: SHIP | send the parcel | PAID ADDRESS` A name, what is done, and everything that it needs: facts or other decisions."))
  out~append(B~new("CARD", "What a decision needs cannot be changed afterwards, and no fact can be added. Look once more for a need that is missing.", "amber", , "Before you keep it"))
  return out
::method timeBlocks private unguarded
  B = .DeskBlock; out = self~top("How long sheets are kept", .false)
  if self~keepTime \== .nil then out~append(B~new("PARA", self~first(self~keepTime, "inWords")~changeStr("Set it with sheet.policy_put: keepDays (1 to 3650) and countFrom (FIRST_KEPT or LAST_CHANGE).", "")))
  if self~asking~word(1) == "TIME" then out~append(B~new("CARD", "It holds for every sheet at once, for everybody in your company. Sheets that are older than" self~counted(self~asking~word(2), "day", "days") "are taken away, and that cannot be undone.", "red", .array~of(.array~of("Yes, change it", "d mattertimeyes", .true), .array~of("Not now", "d matters", .false)), "Change it for all sheets?"))
  else out~append(B~new("CARD", "It is the company's decision, for every sheet of everybody in it. After that time a sheet is taken away.", "steel", , "Who should say this?"))
  return out
::method sheetBlocks private unguarded
  B = .DeskBlock; s = self~sheet; out = self~top(self~first(s, "matter"), .false)
  if self~moved \== .nil then do
    t = self~allOf(self~moved, "fell"); u = self~allOf(self~moved, "standAgain")
    if t \== "" then out~append(B~new("CARD", self~sentence(t), "red", , "This falls now"))
    if u \== "" then out~append(B~new("CARD", self~sentence(u), "green", , "This stands again"))
    if t == "" & u == "" then out~append(B~new("CARD", "It is written down. No decision fell, and none stands again.", "steel"))
  end
  if self~asking~word(1) == "FORGET" then out~append(B~new("CARD", "The sheet, its words and its history will be gone for everybody. This cannot be undone.", "red", .array~of(.array~of("Yes, forget it", "d matterforgetyes", .true), .array~of("Not now", "d matterno", .false)), "Forget" self~first(s, "matter") || "?"))
  if self~fact \== "" then do
    t = "This does not hold any more"; if self~fact~word(1) == "HOLDS" then t = "This holds now"
    w = "Write below who or what said so. `have` is what you have for it now, when that changed."; if self~fact~word(1) == "HOLDS" & self~onRecord(self~fact~word(2)) then w = w "This one holds only on a record: `record: yes` says that `by` names one."
    out~append(B~new("CARD", self~sentence(self~saysOf(self~fact~word(2))) || "0a"x || w, "steel", .array~of(.array~of("Not now", "d matterno", .false)), t))
  end
  out~append(B~new("H2", "Decisions"))
  do x over self~rows(s, "decisions")
    if self~first(x, "state") == "STANDS" then do; tone = "green"; t = "Everything that it needs holds."; st = "Stands"; end
    else do; tone = "red"; t = "It falls, because this does not hold:" self~allOf(x, "because") || "."; st = "Falls"; end
    b1 = B~new("CARD", t, tone, , self~sentence(self~first(x, "says"))~strip("T", ".")); b1~state = st; out~append(b1)
  end
  out~append(B~new("H2", "Facts"))
  do x over self~rows(s, "facts")
    id = self~first(x, "id"); tone = "amber"; st = "Does not hold"; l = .array~of("It holds now...", "d matterholds" id, .false)
    if self~first(x, "state") == "HOLDS" then do; tone = ""; st = "Holds"; l = .array~of("It does not hold any more...", "d matterout" id, .false); end
    t = self~first(x, "have"); if t == "" then t = "Nothing is written down for it."; else if self~first(x, "state") == "HOLDS" then t = "We have:" self~sentence(t); else t = "Last written down:" self~sentence(t)
    if self~yes(x, "needsRecord") then t = t "It holds only on a record."
    b1 = B~new("CARD", t, tone, .array~of(l), self~sentence(self~first(x, "says"))~strip("T", ".")); b1~state = st; out~append(b1)
  end
  out~append(B~new("SOFT", "Nothing here checks a fact. It holds because somebody said so, and the list below says who. Kept until" self~day(self~first(s, "keptUntil")) || "."))
  h = self~rows(s, "history")
  if h~items > 0 then do
    out~append(B~new("H2", "What happened"))
    do i = h~items to 1 by -1
      x = h[i]; f = self~rows(x, "facts"); w = self~first(x, "at")~left(16)~changeStr("T", " ") "UTC:"
      if f~items = 0 then do; out~append(B~new("POINT", w "it was kept.")); iterate; end
      do y over f; t = "does not hold any more"; if self~first(y, "to") == "HOLDS" then t = "holds"; v = ""; if self~yes(y, "record") then v = ", a record"; out~append(B~new("POINT", w self~saysOf(self~first(y, "id")) t || ". Said by:" self~first(y, "by") || v || ".")); end
    end
  end
  out~append(B~new("LINKS", , , .array~of(.array~of("Read it again", "d matterone" self~first(s, "matter")), .array~of("Forget this sheet...", "d matterforget"))))
  return out
::method groundBlocks private unguarded -- to read: what was sent ("state") beside what it comes to ("now")
  B = .DeskBlock; g = self~ground; out = self~top(self~first(g, "matter"), .false); state = g["state"]; now = g["now"]
  out~append(B~new("SOFT", "To read only. It is changed with the tools of grounds, by a program or an agent of yours that may do so."))
  said = .directory~new; do k over .array~of("claims", "decisions"); do x over self~rows(state, k); said[self~first(x, "id")] = self~first(x, "says"); end; end
  out~append(B~new("H2", "Decisions"))
  do x over self~rows(now, "decisions")
    tone = "red"; st = "Falls"; if self~first(x, "status") == "STANDS" then do; tone = "green"; st = "Stands"; end
    t = self~first(x, "inWords"); if st == "Falls" & self~rows(x, "because")~items > 0 then t = "Do not act on it before this is put right:"; do y over self~rows(x, "because"); t = t || "0a"x || "- " || self~wordsFor(said, self~first(y, "on")) || ":" self~lowWords(self~first(y, "why")) || "."; end
    b1 = B~new("CARD", t, tone, , self~wordsFor(said, self~first(x, "id"))); b1~state = st; out~append(b1)
  end
  out~append(B~new("H2", "Claims"))
  do x over self~rows(now, "claims")
    id = self~first(x, "id"); st = self~first(x, "status"); tone = "amber"; if st == "SETTLED" then tone = "green"; if st == "SUPPORTED" then tone = "steel"; if st == "REBUTTED" then tone = "red"
    t = self~first(x, "inWords"); gone = .directory~new; do y over self~rows(x, "evidence"); gone[self~first(y, "id")] = self~first(y, "state"); end
    do e over self~rows(state, "evidence"); if self~first(e, "claim") \== id then iterate
      w = "For it:"; if self~first(e, "kind") == "REBUT" then w = "Against it:"; if self~first(e, "kind") == "UNDERCUT" then w = "Against a piece of evidence:"
      u = self~first(e, "source") "(" || self~classOf(self~first(e, "class")) || ")"; z = gone[self~first(e, "id")]; if z \== .nil then if z \== "LIVE" & z \== "" then u = u || "," self~spoken(z); t = t || "0a"x || "-" w u || "."
    end
    do y over self~rows(x, "wouldChange"); w = "for it"; if self~first(y, "add") == "REBUT" then w = "against it"; t = t || "0a"x || "It would be" self~spoken(self~first(y, "gives")) "with one more piece" w || ":" self~classOf(self~first(y, "class")) || "."; end
    b1 = B~new("CARD", t, tone, , self~wordsFor(said, id)); b1~state = self~sentence(self~spoken(st))~strip("T", "."); out~append(b1)
  end
  out~append(B~new("SOFT", strip(self~first(g, "classesAsGiven") self~first(g, "noLikelihood"))))
  out~append(B~new("LINKS", , , .array~of(.array~of("Look at it with my agent", "d matterweigh"), .array~of("Read it again", "d matterargued" self~first(g, "matter")))))
  return out
::method wordsFor private unguarded
  use strict arg said, id
  if said[id] == .nil then return id
  if said[id] == "" then return id
  return self~sentence(said[id])~strip("T", ".")
::method lowWords private unguarded    -- "the claim is DISPUTED": the status as a word
  use strict arg t
  do w over "SETTLED SUPPORTED REBUTTED DISPUTED HINT UNDETERMINED"~makeArray(" "); t = t~changeStr(w, w~lower); end
  return t
::method classOf private unguarded
  use strict arg c
  select case c
    when "STYLOMETRIC" then return "it only looks like it"
    when "TESTIMONY" then return "somebody says so"
    when "DOCUMENTARY" then return "a dated record"
    when "PROVENANCE" then return "a record of proven origin"
    otherwise return self~spoken(c)
  end
::resource EXAMPLE
matter: order-812
fact: PAID | the order is paid | bank statement of 2 May | yes
fact: STOCK | the goods are in stock | the warehouse says so | yes
fact: ADDRESS | the address is confirmed | mail of the customer | yes
decision: PACK | pack the order | PAID STOCK
decision: SHIP | send the parcel | PACK ADDRESS
decision: INVOICE | send the invoice | SHIP
::END
