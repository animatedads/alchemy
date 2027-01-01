/* DeskCages.cls -- Cornerman desktop: Steel Cage. Networks of emulated machines, drawn, switched on, worked in, broken and wound back
 * (plugin cage, steel-cage chat). All of it happens at Cornerman; here is the drawing of what it answers, and the person's presses.
 * What is typed at a machine and what it showed stand in memory only (DG01-DG11).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 Dec 2026. */
::requires "DeskFault.cls"
::requires "DeskPage.cls"
::requires "DeskReader.cls"
::requires "DeskService.cls"
::class DeskCages public subclass DeskReader
::constant module_version "0.1-dev29"
::constant module_lastChanged "2026-12-29"
::constant MOST_SHOWN 24000
::attribute app
::attribute service
::attribute view get                   -- LIST  NET  TEXT  AT (a machine)
::attribute view private set
::attribute busy get
::attribute busy private set
::attribute said
::attribute saidTone
::attribute nets get                   -- the answer of cage.designs, or .nil
::attribute nets private set
::attribute kinds get                  -- the answer of cage.kinds, or .nil
::attribute kinds private set
::attribute net get                    -- the open network: the answer of cage.read, or .nil
::attribute net private set
::attribute state get                  -- of the running network: the answer of cage.state, or .nil
::attribute state private set
::attribute pick get                   -- "thing NAME", "cable NAME", "kind KIND" or ""
::attribute pick private set
::attribute editing get                -- the thing whose fields stand in the box, or ""
::attribute editing private set
::attribute asking get                 -- a step that waits for a second press, or ""
::attribute asking private set
::attribute machine get                -- the one that is worked at
::attribute machine private set
::attribute output get                  -- machine -> what it showed
::attribute output private set
::attribute screen get                 -- a terminal's screen, or .nil
::attribute screen private set
::attribute filled get                 -- the texts of its fields as they were put into the box
::attribute filled private set
::attribute ask private
::attribute queue private              -- changes that wait for the one before: a refused one ends them
::method init
  use strict arg app, service
  self~app = app; self~service = service; self~ask = 0; self~queue = .array~new; self~kinds = .nil; self~clear
::method clear unguarded
  self~view = "LIST"; self~busy = ""; self~said = ""; self~saidTone = "amber"; self~nets = .nil; self~forget
::method forget private unguarded
  self~net = .nil; self~state = .nil; self~pick = ""; self~editing = ""; self~asking = ""; self~machine = ""; self~output = .stringTable~new; self~screen = .nil; self~filled = .array~new
::method say private unguarded
  use strict arg words, tone = "amber"
  self~said = words; self~saidTone = tone
::method id2 unguarded                  -- the name of the open network at Cornerman, or ""
  if self~net == .nil then return ""
  return self~first(self~net, "design")
::method askFor private unguarded
  use strict arg words, what, calls
  self~ask = self~ask + 1; self~busy = words
  self~service~ask("cages" self~ask what, calls)
::method call private unguarded        -- cage.TOOL with names and texts by turns
  use strict arg tool, ...
  a = .directory~new; do i = 2 to arg() by 2; v = arg(i + 1); if v~isA(.String) | v~isA(.JsonString) then v = .JsonString~new(v); a[arg(i)] = v; end
  return .array~of("cage." || tool, a)
/* ---- opening ---- */
::method enter unguarded
  self~said = ""; self~asking = ""
  if self~service~state \== "IN" then return
  if self~view == "LIST" | self~net == .nil then self~readList; else self~readNet
::method readList unguarded
  self~forget; self~view = "LIST"; self~app~fillBox("")
  calls = .array~of(self~call("designs")); if self~kinds == .nil then calls~append(self~call("kinds"))
  self~askFor("Reading your networks...", "LIST", calls)
::method readNet private unguarded
  self~askFor("Reading the network...", "NET", .array~of(self~call("read", "design", self~id2), self~call("state", "design", self~id2)))
::method runs unguarded                -- OFF  STARTING  UP  FAILED  STOPPED
  s = ""; if self~state \== .nil then s = self~first(self~state, "state")
  if s == "" & self~net \== .nil then s = self~first(self~net, "running")
  if s == "" then return "OFF"
  return s
/* ---- answers; .true: the page has changed ---- */
::method came unguarded
  use strict arg tag, answers
  parse var tag . number what rest
  if number \== self~ask then return .false
  self~busy = ""
  a = answers[1]
  if \a["OK"] then do
    if a["CODE"] == "NO_RULES" & a["AWAY"] \== .nil then do; self~say("Steel Cage does not answer at the moment. Try it again."); return .true; end
    if a["CODE"] == "NO_RULES" then do; self~say("Your Cornerman does not have the plugin for Steel Cage. The rest of this app works without it."); self~nets = .nil; return .true; end
    self~say(a["WORDS"])
    if a["CODE"] == "UNCERTAIN" then self~say(a["WORDS"] "Look again to see whether it was done.")
    if what == "TYPED" | what == "SCREEN" | what == "BROKE" then if a["CODE"] == "CONFLICT" then do; self~state = .nil; self~net["running"] = "OFF"; end      -- it was switched off, or nobody used it for a while
    if what == "NET" & a["CODE"] == "NOT_FOUND" then self~forget
    if self~net == .nil then self~view = "LIST"
    return .true
  end
  d = a["DATA"]
  select case what
    when "LIST" then do; self~nets = d; if answers~items > 1 then if answers[2]["OK"] then self~kinds = answers[2]["DATA"]; end
    when "NET" then do; if self~id2 \== self~first(d, "design") then do; self~forget; self~view = "NET"; end; self~takeNet(d); if answers[2]["OK"] then self~takeState(answers[2]["DATA"]); end
    when "TEXT" then do; self~takeNet(d); self~view = "TEXT"; self~refill; end
    when "OPENED" then do; self~forget; self~takeNet(d); self~view = "NET"; self~app~fillBox(""); end
    when "CHANGED" then do
      self~takeNet(d)
      if self~queue~items > 0 then do; next = self~queue~delete(1); self~askFor("Changing it...", "CHANGED" rest, .array~of(next)); return .true; end
      self~editing = ""; self~asking = ""; self~app~fillBox("")
      if rest \== "" then self~pick = rest
      if self~view == "TEXT" then self~view = "NET"
      if self~runs == "UP" then self~say("Changed in the drawing. The running network takes it over at its next start.")
    end
    when "DELETED" then do; self~readList; self~say("The network is deleted.", "green"); end
    when "STARTED", "STATE", "REWOUND" then do
      if what == "STARTED" then do; self~output = .stringTable~new; self~screen = .nil; self~asking = ""; end
      if what == "REWOUND" then do; self~output = .stringTable~new; self~screen = .nil; self~asking = ""; end
      s = d; l = answers~lastItem; if l["OK"] then s = l["DATA"]
      self~takeState(s)
      if self~runs == "STARTING" then do; self~busy = "It is being built..."; self~start("later", self~ask); return .true; end
      if self~runs == "FAILED" then self~say("It did not start:" self~first(self~state, "why") || ".")
      if what == "REWOUND" then self~say("Wound back. The steps before it were done again.", "green")
      if self~view == "AT" & self~isTerminal(self~machine) & self~runs == "UP" then self~readScreen("")
    end
    when "STOPPED" then do; self~asking = ""; self~state = .nil; self~net["running"] = "OFF"; self~output = .stringTable~new; self~screen = .nil; self~view = "NET"; self~pick = ""; self~app~fillBox(""); self~say("It is off. The drawing stays.", "green"); end
    when "TYPED" then do; self~keepRun(d); self~show(rest, self~first(d, "text")); end
    when "BROKE" then do; self~keepRun(d); if self~first(d, "text") \== "" then self~say(self~first(d, "text")~strip || ".", "steel"); end
    when "SCREEN" then do
      self~keepRun(d); self~screen = .nil; if d["screen"]~isA(.directory) then self~screen = d["screen"]
      if self~first(d, "lost") \== "" then self~say("The connection is lost:" self~first(d, "lost") || ".")
      self~fillScreen
    end
    otherwise nop
  end
  return .true
::method later unguarded               -- a network needs some seconds to stand: asked again, as long as the page waits for it
  use strict arg number
  signal on syntax name odd
  reply
  call SysSleep 1.2
  if number \== self~ask | self~net == .nil then return
  self~askFor("It is being built...", "STATE", .array~of(self~call("state", "design", self~id2)))
  return
odd:
  .DeskFault~announce("DeskCages~later", rc, sigl, condition("O"), condition("D"))
::method takeNet private unguarded
  use strict arg d
  if \d~isA(.directory) then return
  if d["things"]~isA(.array) then self~net = d
  if self~pick~word(1) == "thing" then if self~thing(self~pick~word(2)) == .nil then self~pick = ""
::method takeState private unguarded
  use strict arg d
  if d~isA(.directory) then self~state = d
::method keepRun private unguarded     -- an answer from inside the network: what is off, what is cut, the steps
  use strict arg d
  d["state"] = "UP"; if d["why"] == .nil then d["why"] = ""
  self~state = d
::method show private unguarded
  use strict arg name, text
  t = ""; if self~output[name] \== .nil then t = self~output[name] || "0a"x
  t = t || text; if t~length > self~MOST_SHOWN then do; t = t~right(self~MOST_SHOWN); p = t~pos("0a"x); if p > 0 then t = t~substr(p + 1); end
  self~output[name] = t
/* ---- what is where ---- */
::method thing unguarded
  use strict arg name
  do t over self~rows(self~net, "things"); if self~first(t, "name") == name then return t; end
  return .nil
::method cable unguarded
  use strict arg name
  do t over self~rows(self~net, "cables"); if self~first(t, "cable") == name then return t; end
  return .nil
::method kindOf unguarded
  use strict arg kind
  do k over self~rows(self~kinds, "kinds"); if self~first(k, "kind") == kind then return k; end
  return .nil
::method mayMove unguarded             -- can a machine be dragged now?
  return self~busy == "" & self~view == "NET" & wordPos(self~runs, "OFF STOPPED FAILED") > 0
::method isTerminal unguarded
  use strict arg name
  t = self~thing(name); if t == .nil then return .false
  return wordPos(self~first(t, "console"), "5250 3270") > 0
::method isOff unguarded
  use strict arg name
  do x over self~list(self~state, "off"); if x~string == name then return .true; end
  return .false
::method cableState unguarded          -- "" whole, or cut, dark, spoilt as Cornerman says
  use strict arg name
  if self~state == .nil then return ""
  if \self~state["cables"]~isA(.directory) then return ""
  return self~first(self~state["cables"], name)
/* ---- the message box ---- */
::method boxHeight unguarded
  if self~service~state \== "IN" then return 0
  if self~view == "TEXT" then return 330
  if self~view == "AT" & self~runs == "UP" then do; if self~isTerminal(self~machine) then do; if self~screen == .nil then return 0; return 84 + 20 * min(8, max(2, self~filled~items)); end; return 118; end
  if self~view == "NET" & self~editing \== "" then return 190
  return 0
::method boxLabel unguarded
  if self~view == "TEXT" then return "Put it in"
  if self~view == "AT" then do; if self~isTerminal(self~machine) then return "Enter"; return "Type it"; end
  return "Change it"
::method boxHint unguarded
  if self~view == "TEXT" then return "The whole network, as a model of Steel Cage."
  if self~view == "AT" then do; if self~isTerminal(self~machine) then return "Write behind the colon, then press Enter or a key above."; return "One line or several. It is an emulator, sealed from every real network."; end
  return "An empty line leaves it as it is."
::method refill unguarded
  select
    when self~view == "TEXT" then do; t = ""; if self~net \== .nil then t = self~first(self~net, "text"); self~app~fillBox(t); end
    when self~view == "AT" & self~isTerminal(self~machine) then self~fillScreen
    when self~view == "NET" & self~editing \== "" then do
      t = self~thing(self~editing); if t == .nil then do; self~editing = ""; self~app~fillBox(""); return; end
      s = "name:" self~editing; do k over "address vlan words"~makeArray(" "); if self~first(t, k) \== "" | (k \== "address" & k \== "vlan") then s = s || "0a"x || k || ":" self~first(t, k); end
      self~app~fillBox(s)
    end
    otherwise self~app~fillBox("")
  end
/* each input field of a terminal's screen as a line of the box: its number, what stands before it, its text */
::method fillScreen private unguarded
  self~filled = .array~new; if self~screen == .nil then do; self~app~fillBox(""); return; end
  t = ""; rows = self~list(self~screen, "rows"); i = 0
  do f over self~rows(self~screen, "fields")
    i = i + 1; label = ""; r = self~first(f, "row"); c = self~first(f, "col")
    if datatype(r, "W") & datatype(c, "W") then if r <= rows~items & c > 1 then label = rows[r]~string~left(c - 1)
    label = label~translate("  ", ".:")~space(1); if label~words > 4 then label = label~subWord(label~words - 3)
    if self~yes(f, "hidden") then label = label "(hidden)"
    v = self~first(f, "text")~strip("T"); self~filled~append(v)
    if t \== "" then t = t || "0a"x
    t = t || strip(i label) || ":" v
  end
  self~app~fillBox(t)
/* what the person wrote behind the numbers, against what stood there: only what is new is typed */
::method typedFields unguarded
  use strict arg text
  out = .array~new; fields = self~rows(self~screen, "fields")
  do l over text~changeStr("0d"x, "")~makeArray("0a"x)
    parse var l head ":" v; n = head~word(1); v = v~strip
    if \datatype(n, "W") then iterate
    if n < 1 | n > fields~items then iterate
    n = n % 1; if v == self~filled[n] then iterate
    d = .directory~new; d["row"] = self~first(fields[n], "row"); d["col"] = self~first(fields[n], "col"); d["text"] = .JsonString~new(v); out~append(d)
  end
  return out
/* ---- what the person does ---- */
::method act unguarded
  use strict arg a
  parse var a verb rest
  if self~service~state \== "IN" then return
  if self~busy \== "" & self~runs \== "STARTING" & wordPos(verb, "pick cable") = 0 then return
  if wordPos(verb, "pick cable kind") = 0 then self~said = ""
  id = self~id2; was = self~asking; self~asking = ""
  select case verb
    when "list" then self~readList
    when "again" then if id == "" then self~readList; else self~readNet
    when "new" then do; o = self~call("open"); if rest \== "empty" then o[2]["from"] = .JsonString~new(rest); self~askFor("Making a network...", "OPENED", .array~of(o)); end
    when "paste" then do; self~forget; self~view = "TEXT"; self~app~fillBox(""); end
    when "open" then self~askFor("Reading the network...", "NET", .array~of(self~call("read", "design", rest), self~call("state", "design", rest)))
    when "board" then if \self~app~opinions~openPage(self~service~site~strip("T", "/") || "/plugin/cage/") then self~say("No browser could be opened.")
    otherwise if id \== "" then self~actIn(verb, rest, id, was)
  end
::method actIn private unguarded
  use strict arg verb, rest, id, was
  select case verb
    when "net" then do; self~view = "NET"; self~editing = ""; self~machine = ""; self~app~fillBox(""); end
    when "text" then self~askFor("Reading the text...", "TEXT", .array~of(self~call("read", "design", id)))      -- only read gives it
    when "pick" then do; self~view = "NET"; self~editing = ""; self~app~fillBox(""); if self~pick == "thing" rest then self~pick = ""; else self~pick = "thing" rest; end
    when "cable" then do; self~view = "NET"; self~editing = ""; self~app~fillBox(""); if self~pick == "cable" rest then self~pick = ""; else self~pick = "cable" rest; end
    when "kind" then do                                   -- one choice: placed at once; several, or a pair: asked which
      k = self~kindOf(rest); if k == .nil then return
      if self~list(k, "choices")~items > 1 | self~canPair(k) then self~pick = "kind" rest; else self~place(rest, 1, .false)
    end
    when "place" then self~place(rest~word(1), rest~word(2), rest~word(3) == "PAIR")
    when "edit" then do; self~editing = rest; self~refill; end
    when "editno" then do; self~editing = ""; self~app~fillBox(""); end
    when "wire" then self~change("Drawing the cable...", "", .array~of(self~call("wire", "design", id, "name", rest~word(1), "to", rest~word(2))))
    when "unwire" then self~change("Taking the cable away...", "", .array~of(self~call("unwire", "design", id, "cable", rest)))
    when "remove" then if was == "remove" rest then self~change("Removing...", "", .array~of(self~call("remove", "design", id, "name", rest))); else self~asking = "remove" rest
    when "undo" then self~change("Undoing...", self~pick, .array~of(self~call("undo", "design", id)))
    when "moved" then do
      parse var rest name x y .
      self~change("Moving it...", "thing" name, .array~of(self~call("change", "design", id, "name", name, "field", "x", "value", x), self~call("change", "design", id, "name", name, "field", "y", "value", y)))
    end
    when "delete" then if was == "delete" then self~askFor("Deleting...", "DELETED", .array~of(self~call("delete", "design", id))); else self~asking = "delete"
    when "start" then self~askFor("It is being built...", "STARTED", .array~of(self~call("start", "design", id)))
    when "stop" then if was == "stop" then self~askFor("Switching off...", "STOPPED", .array~of(self~call("stop", "design", id))); else self~asking = "stop"
    when "at" then do; self~machine = rest; self~view = "AT"; self~screen = .nil; self~app~fillBox(""); if self~isTerminal(rest) & self~runs == "UP" then self~readScreen(""); end
    when "try" then self~typeAt(rest)
    when "connect" then self~readScreen(rest)
    when "key" then self~press(rest)
    when "cut", "mend", "off", "on" then self~askFor("...", "BROKE", .array~of(self~call("break", "design", id, "action", verb, "what", rest)))
    when "back" then do
      c = self~call("rewind", "design", id); if rest == "1" then c[2]["count"] = 1
      if rest == "1" | was == "back" then self~askFor("Winding back...", "REWOUND", .array~of(c, self~call("state", "design", id))); else self~asking = "back"
    end
    otherwise nop
  end
::method canPair private unguarded
  use strict arg k
  return self~first(k, "pair") \== "" & self~first(k, "kind") == "as400"
::method change private unguarded      -- a change of the drawing; the last answer has the whole network
  use strict arg words, pick, calls
  self~queue = calls~copy; first = self~queue~delete(1)
  self~askFor(words, "CHANGED" pick, .array~of(first))
::method place private unguarded
  use strict arg kind, choice, pair
  k = self~kindOf(kind); if k == .nil then return
  c = self~call("place", "design", self~id2, "kind", kind); l = self~rows(k, "choices")
  if datatype(choice, "W") then if choice >= 1 & choice <= l~items then if self~first(l[choice], "words") \== "" then c[2]["words"] = .JsonString~new(self~first(l[choice], "words"))
  if pair then c[2]["pair"] = .JSONBoolean~true
  p = self~freePlace(self~first(k, "icon") == "switch"); c[2]["x"] = p[1]; c[2]["y"] = p[2]
  self~pick = ""; self~change("Placing it...", "", .array~of(c))
::method freePlace unguarded           -- the first place of a grid where nothing stands: switches above, the rest below
  use strict arg above
  y0 = 250; if above then y0 = 60
  do y = y0 to 1500 by 130; do x = 60 to 740 by 170; free = .true
    do t over self~rows(self~net, "things"); tx = self~first(t, "x"); ty = self~first(t, "y"); if datatype(tx, "N") & datatype(ty, "N") then if abs(tx - x) < 150 & abs(ty - y) < 80 then free = .false; end
    if free then return .array~of(x, y)
  end; end
  return .array~of(60, 1630)
::method typeAt private unguarded
  use strict arg lines
  if self~runs \== "UP" then do; self~say("Switch the network on first."); return; end
  self~askFor("Working...", "TYPED" self~machine, .array~of(self~call("type", "design", self~id2, "machine", self~machine, "lines", lines)))
::method readScreen private unguarded
  use strict arg to
  c = self~call("screen", "design", self~id2, "machine", self~machine); if to \== "" then c[2]["connect"] = .JsonString~new(to)
  self~askFor("Reading the screen...", "SCREEN", .array~of(c))
::method press private unguarded
  use strict arg key, text = (self~app~boxText)
  if self~screen == .nil then return
  self~askFor("Working...", "SCREEN", .array~of(self~call("key", "design", self~id2, "machine", self~machine, "key", key, "fields", self~text(self~typedFields(text)))))
::method pressed unguarded             -- the button in the message box
  use strict arg text
  if self~busy \== "" then return
  self~said = ""; id = self~id2
  select
    when self~view == "TEXT" then do
      if text~strip == "" then do; self~say("Write or paste a model first."); return; end
      if self~net == .nil then self~askFor("Reading the model...", "OPENED", .array~of(self~call("open", "text", text)))
      else self~change("Putting it in...", "", .array~of(self~call("write", "design", id, "text", text)))
    end
    when self~view == "AT" & self~isTerminal(self~machine) then self~press("ENTER", text)
    when self~view == "AT" then do; if text~strip == "" then return; self~app~fillBox(""); self~typeAt(text); end
    when self~editing \== "" then self~edited(text)
    otherwise nop
  end
::method edited private unguarded      -- the fields of a thing: only those that differ, the name last, since it names the others
  use strict arg text
  signal on syntax name odd
  f = self~fields(text, "name address vlan words"); t = self~thing(self~editing); calls = .array~new; name = self~editing
  do k over "address vlan words name"~makeArray(" ")
    v = self~given(f, k); if v == "" then iterate
    if k == "name" then do; if v == name then iterate; end; else if v == self~first(t, k) then iterate
    calls~append(self~call("change", "design", self~id2, "name", name, "field", k, "value", v)); if k == "name" then name = v
  end
  if calls~items = 0 then do; self~editing = ""; self~app~fillBox(""); return; end
  self~change("Changing it...", "thing" name, calls)
  return
odd:
  .DeskFault~announce("DeskCages~edited", rc, sigl, condition("O"), condition("D"))
  self~say(condition("A")[1])
/* ---- what the page shows ---- */
::method blocks unguarded
  B = .DeskBlock; out = .array~new; s = self~service
  if s~state \== "IN" then return out~~append(B~new("H1", "Cages"))~~append(B~new("PARA", "Draw a network of emulated machines, switch it on, work in it and break it. Nothing in it can reach a real network."))~~append(B~new("CARD", "Sign in under Decisions first.", "amber", .array~of(.array~of("Go to Decisions", "mode DECIDE", .true))))
  if self~view == "LIST" | (self~net == .nil & self~view \== "TEXT") then out = self~listBlocks
  else if self~view == "TEXT" then out = self~textBlocks
  else if self~view == "AT" then out = self~atBlocks
  else out = self~netBlocks
  if self~busy \== "" then out~append(B~new("STEP", self~busy))
  return out
::method sayBlock private unguarded
  use strict arg out
  if self~said \== "" then out~append(.DeskBlock~new("CARD", self~said, self~saidTone))
::method listBlocks private unguarded
  B = .DeskBlock; out = .array~of(B~new("H1", "Cages"), B~new("PARA", "Draw a network of emulated machines, switch it on, work in it and break it. Nothing in it can reach a real network."))
  self~sayBlock(out)
  if self~nets == .nil then do; if self~busy == "" then out~append(B~new("LINKS", , , .array~of(.array~of("Look again", "c list")))); return out; end
  do d over self~rows(self~nets, "designs")
    id = self~first(d, "design id"); st = self~first(d, "state"); if st == "" then do; st = "OFF"; if self~yes(d, "running") then st = "UP"; end
    n = self~first(d, "things machines"); t = ""; if datatype(n, "W") then t = self~counted(n, "thing", "things") || "."
    k = B~new("CARD", t, , .array~of(.array~of("Open", "c open" id, .false)), self~nameOf(d)); k~state = self~stateWord(st); if st == "UP" then k~stateTone = "green"; if st == "FAILED" then k~stateTone = "amber"
    out~append(k)
  end
  ex = .array~of(.array~of("A small office", "office"), .array~of("Two AS/400 as a pair", "pair"), .array~of("Three switches in a ring", "ring"), .array~of("A site and a cloud", "cloud"), .array~of("A Windows domain", "domain"), .array~of("Terminals", "terminals"))
  l = .array~new; do e over ex; l~append(.array~of(e[1], "c new" e[2], .false)); end
  out~append(B~new("CARD", "An example is the quickest way to see how it works.", , l, "Begin with an example"))
  out~append(B~new("CARD", "", , .array~of(.array~of("Empty network", "c new empty", .true), .array~of("From the text of a model", "c paste", .false), .array~of("Build one with my agent", "agentcage", .false)), "Or begin a new one"))
  return out
::method nameOf private unguarded
  use strict arg d
  if self~first(d, "title") \== "" then return self~first(d, "title")
  return "Network" self~first(d, "design id")
::method stateWord private unguarded
  use strict arg s
  p = "OFF STARTING UP FAILED STOPPED"~wordPos(s); if p = 0 then return s~lower
  return .array~of("Off", "Starting", "Running", "Did not start", "Off: nobody used it")[p]
::method head private unguarded
  B = .DeskBlock; out = .array~of(B~new("LINKS", , , .array~of(.array~of("All networks", "c list"))), B~new("H1", self~nameOf(self~net)))
  l = .array~new; do w over .array~of("NET|Drawing|c net", "TEXT|Text|c text"); parse var w v "|" t "|" a; if self~view == v then a = ""; l~append(.array~of(t, a)); end
  if self~view == "AT" then l~append(.array~of(self~machine, ""))
  l~append(.array~of("Look again", "c again")); l~append(.array~of("Open in the browser", "c board")); out~append(B~new("LINKS", , , l))
  if self~view \== "NET" then self~sayBlock(out)            -- under the drawing there, so that nothing moves away under the pointer
  return out
::method textBlocks private unguarded
  B = .DeskBlock; if self~net \== .nil then out = self~head; else do; out = .array~of(B~new("LINKS", , , .array~of(.array~of("All networks", "c list"))), B~new("H1", "A network from its text")); self~sayBlock(out); end
  out~append(B~new("PARA", "One line for each thing: `switch CORE`, `vlan 10 OFFICE`, `linux WEB 10.0.10.20 vlan 10 port CORE:1 Debian 12 with bash.` Lines with `#@` hold the title and the places on the board."))
  out~append(B~new("SOFT", "It is taken as a whole or not at all."))
  return out
::method netBlocks private unguarded
  B = .DeskBlock; out = self~head; id = self~id2; run = self~runs; n = self~net
  things = self~rows(n, "things")
  /* the one row that says how it stands */
  acts = .array~new; tone = ""
  select
    when self~asking == "stop" then do; tone = "amber"; t = "What was done in it is gone then. The drawing stays."; acts = .array~of(.array~of("Switch it off", "c stop", .true), .array~of("Leave it on", "c net", .false)); end
    when self~asking == "back" then do; tone = "amber"; t = "It is built again as it was at the start. Everything that was done in it is gone."; acts = .array~of(.array~of("Wind back everything", "c back", .true), .array~of("Leave it", "c net", .false)); end
    when self~asking == "delete" then do; tone = "red"; t = "The drawing and the running network are gone then."; acts = .array~of(.array~of("Delete this network", "c delete", .true), .array~of("Leave it", "c net", .false)); end
    when run == "UP" then do
      steps = self~list(self~state, "steps"); tone = "green"; t = "It is running. Click a machine to work at it, or a cable to cut it."
      acts~append(.array~of("Switch off...", "c stop", .false)); if steps~items > 0 then do; acts~append(.array~of("Wind back one step", "c back 1", .false)); acts~append(.array~of("Wind back all...", "c back", .false)); end
    end
    when run == "STARTING" then do; tone = "steel"; t = "It takes 5 to 15 seconds."; end
    otherwise
      tone = "steel"; t = "It is off. Place machines, drag them where you like, then switch it on."
      if run == "STOPPED" then t = "It was switched off, because nobody used it for a while."; if run == "FAILED" then t = "It did not start:" self~first(self~state, "why") || "."
      stops = .false; do p over self~rows(n, "problems"); if self~yes(p, "stops") then stops = .true; end
      if things~items > 0 & \stops then acts~append(.array~of("Switch on", "c start", .true))
      if self~yes(n, "canUndo") then acts~append(.array~of("Undo", "c undo", .false))
      acts~append(.array~of("Delete...", "c delete", .false))
  end
  if things~items > 0 then out~append(self~board)
  self~sayBlock(out)
  out~append(B~new("CARD", t, tone, acts))
  do p over self~rows(n, "problems"); out~append(B~new("CARD", self~first(p, "text message problem why what"), "amber", , self~first(p, "name thing"))); end
  if self~pick~word(1) == "thing" then out~appendAll(self~thingBlocks(self~pick~word(2)))
  else if self~pick~word(1) == "cable" then out~appendAll(self~cableBlocks(self~pick~word(2)))
  if run == "UP" then do
    steps = self~list(self~state, "steps")
    if steps~items > 0 then do; out~append(B~new("H2", "What was done in it")); do i = steps~items to max(1, steps~items - 9) by -1; out~append(B~new("POINT", "`" || steps[i]~string~changeStr("`", "'")~left(110)~strip || "`")); end; end
  end
  else if run \== "STARTING" then out~appendAll(self~paletteBlocks)
  return out
::method board unguarded
  b = .DeskBlock~new("BOARD"); b~rows = self~rows(self~net, "things"); b~words = self
  return b
::method thingBlocks private unguarded
  use strict arg name
  B = .DeskBlock; out = .array~new; t = self~thing(name); if t == .nil then return out
  k = self~kindOf(self~first(t, "kind")); up = self~runs == "UP"; off = self~isOff(name); acts = .array~new
  s = self~first(t, "title") || "."; if self~first(t, "address") \== "" then s = s "Address" self~first(t, "address") || ", VLAN" self~first(t, "vlan") || "."
  if self~first(t, "words") \== "" then s = s self~first(t, "words")
  if self~first(t, "partner") \== "" then s = s "A pair with" self~first(t, "partner") || ", shared address" self~first(t, "shared") || "."
  if k \== .nil then if self~first(k, "note") \== "" then s = s || "0a"x || self~first(k, "note")
  if self~asking == "remove" name then return .array~of(B~new("CARD", "Its cable goes too. Undo brings it back.", "amber", .array~of(.array~of("Remove" name, "c remove" name, .true), .array~of("Leave it", "c net", .false)), "Remove" name || "?"))
  if up then do
    if self~first(t, "console") \== "none" & \off then acts~append(.array~of("Work at" name, "c at" name, .true))
    if self~first(t, "kind") \== "cloud" then if off then acts~append(.array~of("Power on", "c on" name, .false)); else acts~append(.array~of("Take the power", "c off" name, .false))
  end
  else do
    acts~append(.array~of("Change it", "c edit" name, .false)); acts~append(.array~of("Remove...", "c remove" name, .false))
    from = ""; do c over self~rows(self~net, "cables"); if self~first(c, "from") == name & self~first(c, "vlan") \== "" then from = self~first(c, "to"); end
    do w over self~rows(self~net, "things"); o = self~first(w, "name"); if self~first(w, "kind") == "switch" & o \== name & o \== from then acts~append(.array~of("Cable to" o, "c wire" name o, .false)); if acts~items > 8 then leave; end
  end
  c = B~new("CARD", s, "steel", acts, name); if off then do; c~state = "Off"; c~stateTone = "red"; end
  return out~~append(c)
::method cableBlocks private unguarded
  use strict arg name
  B = .DeskBlock; c = self~cable(name); if c == .nil then return .array~new
  st = self~cableState(name); acts = .array~new; t = "From" self~first(c, "from") "to" self~first(c, "to") || ", port" self~first(c, "port") || "."
  if self~runs == "UP" then do; if st == "" then acts~append(.array~of("Cut it", "c cut" name, .true)); else if st \== "dark" then acts~append(.array~of("Mend it", "c mend" name, .true)); end
  else acts~append(.array~of("Take it away", "c unwire" name, .false))
  k = B~new("CARD", t, "steel", acts, "Cable" name)
  if st \== "" then do; k~state = st~left(1)~upper || st~substr(2); if st == "dark" then k~state = "No power behind it"; k~stateTone = "red"; end
  return .array~of(k)
::method paletteBlocks private unguarded
  B = .DeskBlock; out = .array~of(B~new("H2", "Place a machine")); groups = .array~new; by = .stringTable~new; no = .array~new
  if self~pick~word(1) == "kind" then do
    k = self~kindOf(self~pick~word(2)); if k \== .nil then do
      kind = self~first(k, "kind"); l = .array~new; i = 0
      do c over self~rows(k, "choices"); i = i + 1; l~append(.array~of(self~first(c, "label"), "c place" kind i, .false)); end
      if l~items = 0 then l~append(.array~of("One", "c place" kind 0, .false))
      if self~canPair(k) then l~append(.array~of("Two as a pair", "c place" kind "1 PAIR", .true))
      out~append(B~new("CARD", self~first(k, "note"), "steel", l, self~first(k, "title") || ": which one?"))
    end
  end
  do k over self~rows(self~kinds, "kinds")
    if \self~yes(k, "ready") then do; no~append(self~first(k, "title") || ":" self~first(k, "reason")); iterate; end
    g = self~first(k, "group"); if by[g] == .nil then do; by[g] = .array~new; groups~append(g); end
    dots = ""; if self~list(k, "choices")~items > 1 | self~canPair(k) then dots = "..."
    by[g]~append(.array~of(self~first(k, "title") || dots, "c kind" self~first(k, "kind"), .false))
  end
  do g over groups; out~append(B~new("CARD", "", , by[g], g)); end
  do x over no; out~append(B~new("SOFT", "Not yet." x)); end
  return out
::method atBlocks private unguarded
  B = .DeskBlock; out = self~head; name = self~machine; t = self~thing(name); if t == .nil then return out
  if self~runs \== "UP" then return out~~append(B~new("CARD", "Switch the network on first.", "amber", .array~of(.array~of("Back to the drawing", "c net", .true))))
  if self~isTerminal(name) then return self~terminalBlocks(out, name)
  x = self~output[name]; k = self~kindOf(self~first(t, "kind")); l = .array~new
  if x == .nil then do; w = self~first(t, "title") || "."; if self~first(t, "words") \== "" then w = w self~first(t, "words"); out~append(B~new("PARA", w "Write below what you would type there.")); end
  else out~append(B~new("CODE", x))
  do y over self~list(k, "try"); l~append(.array~of(y~string, "c try" y~string)); end
  if l~items > 0 then out~append(B~new("LINKS", , , l))
  return out
::method terminalBlocks private unguarded
  use strict arg out, name
  B = .DeskBlock; at = ""; if self~state["connected"]~isA(.directory) then at = self~first(self~state["connected"], name); l = .array~new
  do t over self~rows(self~net, "things"); o = self~first(t, "name"); if self~first(t, "kind") == "as400" & o \== at then l~append(.array~of("Connect to" o, "c connect" o, at == "" & l~items = 0)); end
  do t over self~rows(self~net, "things"); if self~first(t, "shared") \== "" then do; l~append(.array~of("Connect to the pair", "c connect" self~first(t, "shared"), .false)); leave; end; end
  if self~screen == .nil | at == "" then do; out~append(B~new("CARD", "Sign on as QSECOFR with the password SESAME.", "steel", l, "Which system?")); return out; end
  s = B~new("SCREEN"); s~words = self~screen; s~title = name "at" at; out~append(s)
  k = .array~new; keys = "F3 F4 F12 PAGEUP PAGEDOWN HELP"; if self~first(self~thing(name), "console") == "3270" then keys = "PF3 PF4 PF12 PA1 CLEAR"
  do w over keys~makeArray(" "); k~append(.array~of(w, "c key" w)); end
  do w over l; k~append(.array~of(w[1], w[2])); end; out~append(B~new("LINKS", , , k)); secret = .false
  do f over self~rows(self~screen, "fields"); if self~yes(f, "hidden") then secret = .true; end
  if secret then out~append(B~new("SOFT", "What you write for a hidden field can be read in the box. These are passwords of an emulator: never put a real one there."))
  return out
