/* DeskBranches.cls -- Cornerman desktop: the page of thought branches (BW01-BW05, BW08, BW10, REQ-00015413).
 * Agents note there which ways an idea has, which are blocked and what showed it. The person reads the books here as
 * trees and can delete one. This page writes nothing into them. All facts come from the plugin (branches.show, parts).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 Dec 2026. */
::requires "DeskFault.cls"
::requires "json.cls"
::requires "DeskPage.cls"
::requires "DeskService.cls"
::class DeskBranches public
::constant module_version "0.1-dev22"
::constant module_lastChanged "2026-12-29"
::attribute app
::attribute service
::attribute busy get                   -- what is being asked, in words, or ""
::attribute books                      -- as Cornerman listed them, or .nil
::attribute book                       -- the id of the one that is open, or ""
::attribute tree                       -- its answer, or .nil
::attribute full                       -- closed branches are shown whole
::attribute asks                       -- the person is asked whether to delete it
::attribute said                       -- a sentence on top of the page, or ""
::attribute saidTone
::method init
  expose busy ask
  use strict arg app, service
  self~app = app; self~service = service; ask = 0; busy = ""
  self~clear
::method clear unguarded               -- signed out: nothing of that account stays on the page
  expose busy ask
  ask = ask + 1; busy = ""
  self~books = .nil; self~book = ""; self~tree = .nil; self~full = .false; self~asks = .false; self~said = ""; self~saidTone = "amber"
/* ---- asking ---- */
::method enter unguarded               -- the page is opened: agents may have written since
  self~said = ""; self~asks = .false
  if self~service~state \== "IN" then return
  if self~book == "" then self~readList; else self~readBook
::method askFor private unguarded
  expose busy ask
  use strict arg words, what, name, args
  ask = ask + 1; busy = words
  self~service~ask("branches" ask what, .array~of(.array~of(name, args)))
::method readList private unguarded
  self~book = ""; self~tree = .nil
  self~askFor("Reading your thought branches...", "LIST", "branches.list", .directory~new)
::method readBook private unguarded
  d = .directory~new; d["book"] = .JsonString~new(self~book); d["parts"] = .JSONBoolean~true
  self~askFor("Reading" self~book || "...", "BOOK", "branches.show", d)
::method open unguarded                -- a book, from a click here or beside an answer
  use strict arg id
  if id~left(1) \== "T" | \datatype(id~substr(2), "W") then return
  self~book = id; self~tree = .nil; self~full = .false; self~asks = .false; self~said = ""
::method act unguarded                 -- a click on this page
  expose busy
  use strict arg a
  parse var a verb rest
  if busy \== "" & verb \== "list" then return
  self~said = ""
  select case verb
    when "list" then do; self~asks = .false; self~readList; end
    when "open" then do; self~open(rest); if self~book \== "" then self~readBook; end
    when "again" then do; self~asks = .false; self~readBook; end
    when "full" then self~full = \self~full
    when "delete" then self~asks = .true
    when "keep" then self~asks = .false
    when "deleteyes" then if self~asks & self~tree \== .nil then do
      self~asks = .false
      d = .directory~new; d["book"] = .JsonString~new(self~book); d["idea"] = .JsonString~new(self~tree["idea"]~string)
      self~askFor("Deleting" self~book || "...", "DELETE", "branches.forget", d)
    end
    otherwise nop
  end
/* the window hears an answer; .true when the page has to be drawn again */
::method came unguarded
  expose busy ask
  use strict arg tag, answers
  parse var tag who number what
  if who \== "branches" then return .false
  if number \= ask then return .false  -- the person has gone on
  a = answers[1]
  signal on syntax name broken
  select
    when \a["OK"] then do
      if what == "LIST" then self~books = .nil
      if a["CODE"] == "NO_RULES" then do; self~said = "Your Cornerman does not have thought branches yet. Everything else works as before."; self~saidTone = ""; end
      else do; self~said = a["WORDS"]; self~saidTone = "amber"; end
    end
    when what == "LIST" then do; b = a["DATA"]["books"]; if \b~isA(.array) then b = .array~new; self~books = b; end
    when what == "BOOK" then do
      if a["DATA"]["parts"]~isA(.array) then self~tree = a["DATA"]
      else do; self~said = "The thought branches of your Cornerman are older than dev3 and cannot be drawn here."; self~saidTone = "amber"; end
    end
    when what == "DELETE" then do; self~readList; self~said = "It is deleted."; self~saidTone = "green"; return .true; end
    otherwise nop
  end
  busy = ""                            -- last: whoever sees that nothing is asked any more sees the answer too
  return .true
broken:
  .DeskFault~announce("DeskBranches~came", rc, sigl, condition("O"), condition("D"))
  busy = ""
  raise propagate
/* ---- what the page shows ---- */
::method blocks unguarded
  expose busy
  B = .DeskBlock; out = .array~new
  if self~service~state == "IN" & self~book \== "" then out = self~bookBlocks
  else do
    out~append(B~new("H1", "Branches"))
    out~append(B~new("PARA", "The ways that an idea has, as your agents explored them: what is still open, what is blocked, and what showed it. A way that one agent found closed, the next one need not try again."))
    out~append(B~new("GAP"))
    if self~said \== "" then out~append(B~new("CARD", self~said, self~saidTone))
    if self~service~state \== "IN" then out~appendAll(self~app~decisions~door("Your agents keep these notes at Cornerman, so that every agent of yours can read them. This app then shows them to you as trees."))
    else out~appendAll(self~listBlocks)
  end
  if busy \== "" then out~append(B~new("STEP", busy))
  return out
::method listBlocks private unguarded
  expose busy
  B = .DeskBlock; out = .array~new
  if self~books == .nil then do
    if busy == "" then out~append(B~new("LINKS", , , .array~of(.array~of("Try again", "b list"))))
    return out
  end
  if self~books~items = 0 then out~append(B~new("CARD", "Switch on Thought branches in Work, then give your agent a task that has more than one way. It decides itself whether notes help.", , , "Nothing noted yet"))
  do x over self~books
    id = line(x["book"]); s = line(x["state"]); idea = line(x["idea"])
    if s == "unreadable" then do; out~append(B~new("CARD", "Cornerman cannot read this one any more. It is not shown and not changed.", "amber", , id)); iterate; end
    n = line(x["entries"]); w = "entries"; if n = 1 then w = "entry"
    if n = 0 then w = "No entries yet"; else w = n w || self~when(x["written"])
    k = B~new("CARD", w || ".", , .array~of(.array~of("See the tree", "b open" id, .false)), idea)
    k~state = s; k~stateTone = self~toneOf(s); out~append(k)
  end
  out~append(B~new("LINKS", , , .array~of(.array~of("Read them again", "b list"))))
  return out
::method when private unguarded        -- the day of the last entry, when it can be read
  use strict arg t
  if t == .nil then return ""
  d = line(t)~left(10)~changeStr("-", ""); if d~length \= 8 then d = line(t)~left(8)
  if \datatype(d, "W") then return ""
  signal on syntax name no
  return ", the last on" .DateTime~fromStandardDate(d)~normalDate
no:
  .DeskFault~announce("DeskBranches~when", rc, sigl, condition("O"), condition("D"))
  return ""
::method bookBlocks private unguarded
  expose busy
  B = .DeskBlock; out = .array~new; d = self~tree
  out~append(B~new("LINKS", , , .array~of(.array~of("All branches", "b list"))))
  if d == .nil then do
    if self~said \== "" then out~append(B~new("CARD", self~said, self~saidTone))
    if busy == "" then out~append(B~new("LINKS", , , .array~of(.array~of("Try again", "b again"))))
    return out
  end
  out~append(B~new("H1", line(d["idea"])))
  if self~said \== "" then out~append(B~new("CARD", self~said, self~saidTone))
  if self~asks then out~append(B~new("CARD", "The notes go for good, for your agents too. An agent may then try a closed way again.", "amber", .array~of(.array~of("Delete them", "b deleteyes", .true), .array~of("Keep them", "b keep", .false)), "Delete these branches?"))
  s = line(d["stale"]); if s \== "" then out~append(B~new("CARD", s || ".", "amber", , "The chosen plan no longer stands"))
  t = line(d["next"]); if t \== "" then out~append(B~new("CARD", t, "steel", , "What is left"))
  chosen = line(d["chosen"]); skip = 999; hidden = 0
  do p over d["parts"]
    deep = p["depth"]; if \datatype(deep, "W") then deep = 1
    kind = line(p["kind"]); s = line(p["state"]); why = line(p["why"])
    if deep > skip then do; hidden = hidden + 1; iterate; end
    skip = 999
    if \self~full then do
      if kind == "blocker" & s == "lifted" then do; hidden = hidden + 1; iterate; end
      if s == "blocked" then skip = deep         -- one line, with what closed it
    end
    k = B~new("WAY", line(p["text"]), self~toneOf(s)); k~depth = min(8, deep); k~title = line(p["id"]); k~state = s
    k~lead = line(p["step"]); if kind == "blocker" then k~lead = "Blocker"; if kind == "requirement" then k~lead = "Needs"
    if kind == "plan" & k~title == chosen then k~state = "chosen," s
    if kind \== "blocker" & (s == "in doubt" | self~full & s == "blocked") then why = ""      -- its blockers stand under it
    if s == "a guess" & why~startsWith("a guess, ") then why = why~substr(10)
    if self~full then do
      by = line(p["by"]); w = "Entry" line(p["n"]); if by \== "" then w = w "by" by
      if why \== "" then why = why~strip("T", ".") || "."; why = strip(why w || ".")
    end
    k~words = why; out~append(k)
  end
  out~append(B~new("GAP"))
  l = .array~new
  if self~full then l~append(.array~of("Show the short tree", "b full"))
  else if hidden > 0 then l~append(.array~of("Show everything", "b full")); else l~append(.array~of("Show who wrote what", "b full"))
  l~append(.array~of("Read it again", "b again"))
  if \self~asks then l~append(.array~of("Delete...", "b delete"))
  out~append(B~new("LINKS", , , l))
  out~append(B~new("SOFT", "Agents wrote this. It is what they noted, not what was proved. You can only read or delete it here."))
  return out
::method toneOf private unguarded
  use strict arg s
  select
    when wordPos(s, "blocked stands") > 0 then return "red"
    when s == "in doubt" | s == "a guess" | s == "needed" then return "amber"
    when s == "met" then return "green"
    when s == "open" then return "steel"
    otherwise return ""
  end
/* one line of text: what an agent wrote cannot break into another line, and so not look like another entry (BW10) */
::routine line public
  use arg x
  if x == .nil then return ""
  if x~isA(.array) | x~isA(.directory) then return ""
  return x~string~translate(" "~copies(33), xrange("00"x, "1f"x) || "7f"x)~space(1)
