/* DeskApp.cls -- Cornerman desktop: the window. One set of ooDialog calls, so the same program runs on every
 * renderer ("ooPanels"). Its drawing surfaces are the ooDialog Designer's (OodSurface, used unchanged).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026. */
::requires "DeskFault.cls"
::requires "ooDialog.cls"
::requires "OodSurfaceDlg.cls"
::requires "DeskPage.cls"
::requires "DeskStore.cls"
::requires "DeskGuard.cls"
::requires "DeskTeach.cls"
::requires "DeskTools.cls"
::requires "DeskAgents.cls"
::requires "DeskReach.cls"
::requires "DeskChanges.cls"
::requires "DeskLog.cls"
::requires "DeskService.cls"
::requires "DeskDecisions.cls"
::requires "DeskPut.cls"
::requires "DeskCages.cls"
::requires "DeskBranches.cls"
::requires "DeskTasks.cls"

::class DeskApp public subclass UserDialog inherit OodSurfaceHost
::constant module_version "0.1-dev28"
::constant module_lastChanged "2026-12-29"
::constant RAIL 100
::constant PAGE 110
::constant SIDE 120
::constant CARD 130
::constant EDIT 131
::attribute lock
::attribute mode                           -- WORK DECIDE LESSONS TOOLS
::attribute tool                           -- the tool chosen: code private english
::attribute talk                           -- the open conversation
::attribute talks                          -- all of them, newest first
::attribute agents
::attribute teach
::attribute log                            -- the running log
::attribute service                        -- the person's own Cornerman, through Teach's bridge
::attribute decisions                      -- the Decisions page
::attribute puts                           -- rules that the agent suggests
::attribute cages                          -- the Cages page
::attribute tasks                          -- the page of testable jobs
::attribute branches                       -- the page of thought branches
::attribute guard
::attribute store
::attribute tools
::attribute running                            -- the agent's run, or .nil
::attribute runTalk                        -- the conversation it belongs to: the person may look at another meanwhile
::attribute steps                          -- what it has done so far
::attribute held                           -- a message the guard stopped: a directory, or .nil
::attribute lastCheck                      -- what the guard said of the last message, in words
::attribute toolSaid                       -- the last tool's answer
::attribute pageView
::attribute railView
::attribute sideView
::attribute cardView
::attribute edgeViews                      -- the card round the field: above it, left of it, right of it
::attribute cardW
::attribute cardH
::attribute readyToType
::attribute tallBox                        -- a task from another page is in the box: it is shown whole, to be read
::attribute changes                        -- checks, applies and undoes what an agent suggests
::attribute clientFiles                    -- files that Cornerman gave with the code of a decision: name to text
::attribute opinions                       -- a DeskOpinions
::attribute startAt                        -- the entry to show from, once: where a new answer begins
::attribute opened                         -- the steps the person asked to see
::attribute escapeAt
::attribute enterAt                        -- when Enter last sent something
::method init
  use strict arg home, teachProgram = "", folder = ""
  self~init:super
  self~lock = .DeskPaintLock~new
  self~store = .DeskStore~new(home)
  self~guard = .DeskGuard~new
  self~tools = .DeskTools~new(self~guard)
  self~teach = .DeskTeach~new(teachProgram)
  self~service = .DeskService~new(teachProgram, home, value("CORNERMAN_URL", , "ENVIRONMENT"), value("CORNERMAN_CA", , "ENVIRONMENT"))
  self~log = .DeskLog~new(home"/desktop.log")
  .DeskFault~log = self~log
  self~log~note("started")
  self~service~listener = self; self~service~log = self~log
  self~decisions = .DeskDecisions~new(self, self~service); self~puts = .DeskPut~new(self, self~service); self~cages = .DeskCages~new(self, self~service); self~branches = .DeskBranches~new(self, self~service); self~tasks = .DeskTasks~new(self, self~service)
  self~agents = .DeskAgents~new
  self~opinions = .DeskOpinions~new(self, self~service); self~clientFiles = .directory~new
  self~mode = "WORK"; self~tool = "code"; self~running = .nil; self~runTalk = .nil; self~held = .nil
  self~opened = .array~new; self~startAt = 0
  self~changes = .DeskChanges~new(home"/undo")
  self~steps = .array~new; self~lastCheck = ""; self~toolSaid = ""; self~readyToType = .false; self~tallBox = .false
  self~talks = self~store~all
  self~talk = .DeskConversation~new(folder)
  if self~talks~items > 0 then do; self~talk~agent = self~talks[1]~agent; self~talk~model = self~talks[1]~model; end      -- as the person left it
  parse value self~sizeFor(790, 470) with w h
  self~create(0, 0, w, h, "Cornerman", "CENTER THICKFRAME MINIMIZEBOX MAXIMIZEBOX")
::method defineDialog
  /* made before the card's pieces, which reach 2 pixels over its edge: Qt 6 (v0.31) draws a frame round a field of
     several lines whatever its style says, and there the later-made lie on top */
  self~createEdit(self~EDIT, 0, 0, 10, 10, "MULTILINE AUTOSCROLLV WANTRETURN NOBORDER")
  self~defineSurface(self~RAIL, 0, 0, 10, 10, "rail")
  self~defineSurface(self~PAGE, 0, 0, 10, 10, "page")
  self~defineSurface(self~SIDE, 0, 0, 10, 10, "side")
  self~defineSurface(self~CARD, 0, 0, 10, 10, "card")
  do id = 132 to 134; self~defineSurface(id, 0, 0, 10, 10, "card" || id); end
  self~createPushButton(1, -50, -50, 10, 10, "DEFAULT NOTAB", "Send")
::method initDialog
  self~buildMenu
  self~railView = self~view(.DeskRail, self~RAIL)
  self~pageView = self~view(.DeskPage, self~PAGE)
  self~sideView = self~view(.DeskSide, self~SIDE)
  self~cardView = self~view(.DeskCard, self~CARD)
  self~edgeViews = .array~new
  do id = 132 to 134; self~edgeViews~append(self~view(.DeskCard, id)); end
  e = self~newEdit(self~EDIT)
  e~setFont(self~createFontEx(.DeskTheme~uiFont, 10))
  self~enterAt = 0
  e~connectKeyPress("onFieldKey", 13)
  self~escapeAt = 0
  e~connectKeyPress("onFieldEscape", 27)
  self~connectEditEvent(self~EDIT, "CHANGE", "onFieldChange")
  self~connectResize("onDeskResize")
  self~arrange
  self~readLessons
  self~service~readState
  self~show_
  self~readyToType = .true
  e~assignFocus
::method view private
  use strict arg class, id
  v = class~new
  v~app = self
  self~attachSurface(id, v)
  return v
::method buildMenu private
  m = .UserMenuBar~new(300, , , .false)
  m~addPopup(301, "&Cornerman")
  m~addItem(310, "&New conversation" || "09"x || "Ctrl+N", "", "onNew")
  m~addItem(311, "Choose &folder...", "", "onFolder")
  m~addItem(312, "&Stop the agent", "", "onStop")
  m~addSeparator(390)
  m~addItem(319, "E&xit", "END", "onExit")
  m~addPopup(302, "&View")
  m~addItem(320, "&Work", "", "onWork")
  m~addItem(326, "&Decisions", "", "onDecide")
  m~addItem(328, "Tas&ks", "", "onTasks")
  m~addItem(329, "&Cages", "", "onCages")
  m~addItem(327, "&Branches", "", "onBranches")
  m~addItem(321, "&Lessons", "", "onLessons")
  m~addItem(322, "&Tools", "", "onTools")
  m~addSeparator(391)
  m~addItem(323, "Page &up", "", "onPageUp")
  m~addItem(324, "Page &down", "", "onPageDown")
  m~addItem(325, "To the &end", "END", "onPageEnd")
  m~addPopup(303, "&Agent", "END")
  n = 0
  do id over self~agents~talkers
    n = n + 1
    opt = ""; if id == self~agents~talkers~lastItem then opt = "END"
    m~addItem(340 + n, self~agents~titleOf(id), opt, "onAgent" || n)
  end
  if \m~complete then return
  do n = 1 to self~agents~talkers~items; m~connectCommandEvent(340 + n, "onAgent" || n, self); end
  do pair over .array~of("310 onNew", "311 onFolder", "312 onStop", "319 onExit", "320 onWork", "321 onLessons", "326 onDecide", "327 onBranches", "328 onTasks", "329 onCages", "322 onTools", "323 onPageUp", "324 onPageDown", "325 onPageEnd")
    m~connectCommandEvent(pair~word(1), pair~word(2), self)
  end
  m~attachTo(self)
/* ---- where things are ---- */
::method sizeFor private unguarded         -- in dialog units: what is wanted, or what a small screen has room for
  use strict arg w, h
  signal on syntax name asItIs
  d = .DlgUtil~screenSize                  -- the screen in dialog units, then in pixels
  if \datatype(d[1], "N") | \datatype(d[2], "N") then return w h
  if d[1] < 300 | d[2] < 200 then return w h
  return min(w, trunc(d[1] - 8)) min(h, trunc(d[2] - 60))     -- 60: the title, the menu and a task bar
asItIs:
  .DeskFault~announce("DeskApp~sizeFor", rc, sigl, condition("O"), condition("D"))
  return w h
::method arrange unguarded
  r = self~clientRect
  w = r~right - r~left; h = r~bottom - r~top
  rail = 228; side = 268
  if w < 980 then side = 224
  mid = w - rail - side
  card = 118; if self~tallBox then card = min(330, h % 2)
  if self~mode == "LESSONS" | self~mode == "BRANCHES" | self~mode == "TASKS" then card = 0
  if self~mode == "TOOLS" then card = 190
  if self~mode == "DECIDE" then card = self~decisions~boxHeight
  if self~mode == "CAGES" then card = self~cages~boxHeight
  self~put(self~RAIL, 0, 0, rail, h)
  self~put(self~PAGE, rail, 0, mid, h - card)
  self~put(self~SIDE, w - side, 0, side, h)
  /* The field stands in a gap between four drawn pieces of one card. Nothing overlaps: Windows puts the first-made
     control on top and Qt the last-made, so a field lying on a drawn card would be hidden on one of them. */
  self~cardW = mid; self~cardH = card
  cw = min(740, mid - 72); x = max(36, (mid - cw) % 2) + 14; fw = cw - 28
  top = 11; fh = card - 72
  if card = 0 then do; x = 0; fw = 1; fh = 1; rail = -9000; end      -- put away, not hidden: a drawn layer outlives hide
  y = h - card
  self~edge(self~cardView, self~CARD, rail, y, 0, top + fh - 2, mid, max(1, card - top - fh + 2))
  self~edge(self~edgeViews[1], 132, rail, y, 0, 0, mid, top + 2)
  self~edge(self~edgeViews[2], 133, rail, y, 0, top + 2, x + 2, max(1, fh - 4))
  self~edge(self~edgeViews[3], 134, rail, y, x + fw - 2, top + 2, max(1, mid - x - fw + 2), max(1, fh - 4))
  e = self~newEdit(self~EDIT)
  e~moveTo(rail + x, y + top); e~resizeTo(fw, fh)
::method edge private unguarded
  use strict arg view, id, left, top, x, y, w, h
  view~ox = x; view~oy = y
  self~put(id, left + x, top + y, w, h)
::method put private unguarded
  use strict arg id, x, y, w, h
  b = self~newPushButton(id)
  b~moveTo(x, y); b~resizeTo(max(1, w), max(1, h))
::method onDeskResize unguarded
  self~arrange
  self~surfacesMoved
  return 0
/* ---- what the page shows ---- */
::method show_ unguarded
  select case self~mode
    when "WORK" then b = self~workBlocks
    when "LESSONS" then b = self~lessonBlocks
    when "DECIDE" then b = self~decisions~blocks
    when "BRANCHES" then b = self~branches~blocks
    when "TASKS" then b = self~tasks~blocks
    when "CAGES" then b = self~cages~blocks
    otherwise b = self~toolBlocks
  end
  self~pageView~goTo = .nil
  if self~startAt > 0 & self~mode == "WORK" then do x over b; if x~entry = self~startAt then do; self~pageView~goTo = x; leave; end; end
  self~startAt = 0
  if self~mode == "CAGES" & self~cages~view == "AT" then do x over b; if x~kind == "SCREEN" then do; self~pageView~goTo = x; leave; end; end      -- a terminal is seen from its first row
  self~pageView~blocks = b
  do v over .array~of(self~pageView, self~railView, self~sideView, self~cardView); v~redraw; end
  do v over self~edgeViews; v~redraw; end
::method workBlocks private unguarded
  B = .DeskBlock; out = .array~new
  c = self~talk
  if c~entries~items = 0 & self~held == .nil then do
    out~append(B~new("HERO"))
    out~append(B~new("H1", "What needs doing?"))
    if c~folder == "" then do
      out~append(B~new("PARA", "Choose the folder the work is in, then say what you want in your own words."))
      out~append(B~new("GAP"))
      out~append(B~new("CARD", "The agent starts there and reads what it needs. It can suggest changes. Nothing changes until you press Apply.", , .array~of(.array~of("Choose folder...", "folder", .true)), "Start with a folder"))
    end
    else do
      out~append(B~new("PARA", "The agent works in `" || c~folder || "`. It can read files there and suggest changes. Nothing changes until you press Apply."))
      out~append(B~new("GAP"))
      out~append(B~new("SOFT", "To begin with, you could ask:"))
      out~append(B~new("LINKS", , , .array~of(.array~of("What is in this folder?", "say What is in this folder, and what is it for? Keep it short."))))
      out~append(B~new("LINKS", , , .array~of(.array~of("What looks unfinished here?", "say What looks unfinished or broken here? Show me where."))))
      out~append(B~new("LINKS", , , .array~of(.array~of("What have I taught you about it?", "say What have I taught you about this folder, and where must you never go?"))))
    end
    return out
  end
  n = 0
  do e over c~entries
    n = n + 1
    select case e~kind
      when "YOU" then do; q = B~new("YOU", e~text); q~entry = n; out~append(q); end
      when "STEP" then do                  -- once there is an answer it leads; the steps are a click away
        first = n
        do while first > 1; if c~entries[first - 1]~kind \== "STEP" then leave; first = first - 1; end
        last = n
        do while last < c~entries~items; if c~entries[last + 1]~kind \== "STEP" then leave; last = last + 1; end
        done = last < c~entries~items
        if done then done = wordPos(c~entries[last + 1]~kind, "ANSWER CHANGE RULE BROKEN") > 0
        key = c~id"."first
        if done & \self~opened~hasItem(key) then do
          steps = "Show its" (last - first + 1) "steps"; if last = first then steps = "Show its step"
          if n == first then out~append(B~new("LINKS", , , .array~of(.array~of(steps, "steps" key))))
        end
        else do
          out~append(B~new("STEP", e~text))
          if n == last & done then out~append(B~new("LINKS", , , .array~of(.array~of("Hide the steps", "steps" key))))
        end
      end
      when "ANSWER" then do
        out~append(B~new("GAP"))
        out~appendAll(blocksOf(e~text))
        out~append(B~new("LINKS", , , .array~of(.array~of("Copy", "copy" n))))
        out~append(B~new("GAP"))
      end
      when "CHANGE" then do
        out~append(self~changeBlock(c, e, n))
        last = n = c~entries~items
        if \last then last = c~entries[n + 1]~kind \== "CHANGE"
        if last then do
          m = 0
          do j = n to 1 by -1 while c~entries[j]~kind == "CHANGE"; if self~canApply(c~entries[j]) then m = m + 1; end
          if m > 1 then out~append(B~new("CARD", "They are all checked first. If one no longer fits, none is applied.", , .array~of(.array~of("Apply all" m, "applyall" n, .true)), m "changes are waiting"))
        end
      end
      when "RULE" then out~append(self~puts~block(e, n))
      when "BROKEN" then do
        out~append(B~new("CODE", e~text))
        out~append(B~new("SOFT", "This looks like a change, but it cannot be used:" e~who || ". Ask for it again.", "amber"))
      end
      when "OPINION" then out~appendAll(self~opinions~block(e, n))
      when "WAITS" then do                   -- the page is Cornerman's own; this app cannot say yes and does not know what was said (WB02-WB05)
        l = .array~of(.array~of("See what waits", "page approvals", .true))
        if e~text~word(1) == "PLAN" then do
          l = .array~of(.array~of("Read the plan", "page approvals", .true)); if self~running == .nil & c~tasks & \self~askedSince(c, n) then l~append(.array~of("I have answered", "answeredplan", .false))
          out~append(B~new("CARD", "Cornerman's page shows every step and every test. Ask yourself what a wrong program could still get past. Until you say yes, nobody works on it.", "amber", l, "A plan waited for your yes or no"))
          iterate
        end
        if self~running == .nil & c~browser & \self~askedSince(c, n) then l~append(.array~of("I have answered", "answered", .false))
        out~append(B~new("CARD", "Nothing was sent. The page at your Cornerman shows what would go out and where, and you say yes or no there. It waits for about ten minutes.", "amber", l, "Something waited for your yes or no"))
      end
      when "TASKS" then do                   -- Cornerman's own verdicts, and not what the agent says of them (TP09)
        parse value e~text with ids "|" all
        do v over all~makeArray(","); parse var v id s how; if how == "" then iterate
          if how == "PASSED" then out~append(B~new("SOFT", "Cornerman tested step" s "of" id || ": passed.", "green")); else out~append(B~new("SOFT", "Cornerman tested step" s "of" id || ": did not pass.", "red"))
        end
        l = .array~new; do id over ids~makeArray(" "); if id \== "" then l~append(.array~of("See task" id, "tasks" id)); end
        if l~items > 0 then out~append(B~new("LINKS", , , l))
      end
      when "BRANCHES" then do                -- the books that it used, each a click away
        l = .array~new; do id over e~text~makeArray(" "); if id \== "" then l~append(.array~of("See" id, "branches" id)); end
        if l~items = 0 then l~append(.array~of("See them", "branches"))
        out~append(B~new("SOFT", "It used thought branches for this.")); out~append(B~new("LINKS", , , l))
      end
      when "GIVEN" then nop
      when "SEARCHES" then do                -- a flag, and it does not call the answer wrong (SG07)
        l = e~text~makeArray("0a"x); parse value l[1] with all with dark more .
        if with > 0 then do
          t = with "of its" all "searches held a figure that nothing had given it: not you, no page, no file. A page found that way may only repeat the figure."
          if all = 1 then t = "Its search held a figure that nothing had given it: not you, no page, no file. A page found that way may only repeat the figure."
          hit = .false
          do i = 2 to l~items; parse value l[i] with kind "09"x in "09"x figures "09"x words
            t = t || "0a"x || "-" figures; if in == "IN" then do; t = t "(in the answer too)"; hit = .true; end; t = t || "." .DeskApp~searchKind(kind) || ":" words
          end
          if more > 0 then t = t || "0a"x || "- and" more "more"
          t = t || "0a"x || "The figure may still be right. Only figures are compared, not names or opinions."
          k = .array~new; if self~running == .nil & c~browser & \self~askedSince(c, n) then k~append(.array~of("Look them up again", "again", .true))
          h = "It searched with a figure of its own"; if hit then h = "A figure in this answer may be the agent's own"
          out~append(B~new("CARD", t, "amber", k, h))
        end
        else if all > dark then do
          if all - dark = 1 then t = "One search, with no figure of its own."; else t = all - dark "searches, none with a figure of its own."
          out~append(B~new("SOFT", t))
        end
        if dark > 0 then do
          if dark = 1 then t = "One search was not checked for figures of its own:"; else t = dark "searches were not checked for figures of its own:"
          out~append(B~new("SOFT", t "this app cannot see what the maker's own search gave back.", "amber"))
        end
      end
      when "CHECK" then out~append(B~new("SOFT", e~text, "amber"))
      when "TROUBLE" then do; out~append(B~new("GAP")); out~append(B~new("CARD", e~text, "red")); end
      otherwise out~append(B~new("SOFT", e~text))
    end
  end
  if self~runTalk == c then do
    do s over self~steps; out~append(B~new("STEP", s)); end
    out~append(B~new("STEP", "Working..."))
  end
  if self~held \== .nil then if self~held["TALK"] == c then do
    r = self~held["CHECK"]
    out~append(B~new("YOU", self~held["TEXT"]))
    list = ""
    k = r["FOUND"]~items
    do i = 1 to k
      list = list || r["FOUND"][i]
      if i = k - 1 then list = list "and "; else if i < k then list = list || ", "
    end
    if list \== "" then t = "Your message seems to hold" list || "."
    else t = r["LIMIT"]
    if list \== "" & r["LIMIT"] \== "" then t = t r["LIMIT"]
    out~append(B~new("CARD", t "Nothing has been sent. If you send it, it goes to" self~agents~titleOf(c~agent) || ".", "amber",,
      .array~of(.array~of("Change it", "heldchange", .true), .array~of("Send it anyway", "heldsend", .false)), "Hold on"))
  end
  return out
/* ---- suggested changes ---- */
::method canApply unguarded
  use strict arg e
  return e~who == "WAITING" & e~data \== .nil & e~data~problem == ""
::method look private unguarded             -- a waiting change checked against its file as it is now
  use strict arg c, e
  if e~data == .nil then e~data = .DeskChanges~parse(e~text)
  self~changes~check(e~data, c~folder, self~teach~keepOut, self~teach~state == "READY")
::method changeBlock private unguarded
  use strict arg c, e, n
  B = .DeskBlock
  if e~data == .nil then self~look(c, e)
  d = e~data
  words = ""; acts = .array~new; tone = ""; rows = .array~new
  fate = e~who~word(1)
  key = "change" c~id"."n
  select
    when fate == "APPLIED" then do
      k = self~changes~kept(e~who~word(2))
      if k == .nil then words = "What was there before is no longer kept, so it cannot be undone."
      else do; rows = deskDiff(k[1], k[2]); acts~append(.array~of("Undo", "undo" n, .false)); end
      state = "Applied"; tone = "green"
    end
    when fate == "WAITING" & d~problem == "" then do
      rows = deskDiff(d~before, d~after)
      state = "Not applied yet"; words = d~note
      if words \== "" then tone = "amber"
      acts~append(.array~of("Apply", "apply" n, .true)); acts~append(.array~of("Leave it", "leave" n, .false))
    end
    otherwise do
      do x over d~edits
        do l over x[1]; rows~append(.array~of("-", l)); end
        do l over x[2]; rows~append(.array~of("+", l)); end
      end
      do l over d~content; rows~append(.array~of("+", l)); end
      state = "Left"
      if fate == "UNDONE" then state = "Undone"
      if fate == "WAITING" then do
        state = "Cannot be applied"; tone = "red"; words = d~problem
        acts~append(.array~of("Look again", "relook" n, .false)); acts~append(.array~of("Leave it", "leave" n, .false))
      end
    end
  end
  most = 40
  if rows~items > most + 5 & \self~opened~hasItem(key) then do
    acts~append(.array~of("Show" (rows~items - most) "more lines", "steps" key, .false))
    rows = rows~section(1, most)
  end
  title = d~path; if d~kind == "NEW" then title = title "(new file)"
  if e~said \== "" then do
    words = strip(e~said words)
    if tone == "" & fate == "WAITING" then tone = "amber"
  end
  b = B~new("DIFF", rows, tone, acts, title)
  b~words = words; b~state = state
  return b
::method applyOne private unguarded         -- answers "" or why not
  use strict arg c, n
  e = c~entries[n]
  key = c~id"-"n
  do i = 2 while \(self~changes~kept(key) == .nil); key = c~id"-"n"-"i; end      -- (applied, undone, applied again)
  why = self~changes~apply(e~data, c~folder, self~teach~keepOut, self~teach~state == "READY", key)
  if why == "" then e~who = "APPLIED" key
  return why
::method decide unguarded                   -- Apply, Leave it, Undo, Look again, Apply all
  use strict arg what, n
  c = self~talk
  self~pageView~follow = .false
  do x over c~entries; x~said = ""; end
  e = c~entries[n]
  if self~runTalk == c then do; e~said = "Wait for the agent to finish, or stop it first."; self~show_; return; end
  if wordPos(what, "apply applyall relook") > 0 then self~teach~read(c~folder)       -- the rules as they are now
  select case what
    when "apply" then do
      why = self~applyOne(c, n)
      if why \== "" then e~said = "Not applied." why
    end
    when "undo" then do
      why = self~changes~undo(e~who~word(2))
      if why == "" then do; e~who = "UNDONE"; e~said = "The file is as it was before."; end
      else e~said = "Not undone." why
    end
    when "leave" then e~who = "LEFT"
    when "relook" then self~look(c, e)
    when "applyall" then do
      group = .array~new
      do j = n to 1 by -1 while c~entries[j]~kind == "CHANGE"; if self~canApply(c~entries[j]) then group~insert(j, .nil); end
      bad = 0; paths = .stringTable~new
      do j over group                       -- first every one is checked, then the first is written
        d = c~entries[j]~data; before = d~before; after = d~after
        self~look(c, c~entries[j])
        if d~problem \== "" | \same(d~before, before) | d~after \== after then bad = j
        if paths~hasIndex(d~path) then bad = j; paths[d~path] = j
      end
      if bad > 0 then c~entries[bad]~said = "None was applied:" c~entries[bad]~data~path "has changed since it was shown, or is there twice. Apply them one by one."
      else do
        done = .array~new; why = ""; failed = 0
        do j over group
          why = self~applyOne(c, j)
          if why \== "" then do; failed = j; leave; end
          done~append(j)
        end
        if why == "" then nop
        else do                             -- one could not be written: the ones before it are taken back
          back = 0
          do j over done
            if self~changes~undo(c~entries[j]~who~word(2)) == "" then do; c~entries[j]~who = "WAITING"; self~look(c, c~entries[j]); back = back + 1; end
          end
          if back = done~items then why = why "The others were put back."
          else why = why "Some of the others could not be put back: see their cards."
          c~entries[failed]~said = "Not applied." why
        end
      end
    end
  end
  self~keep(c)
  self~show_
::method lessonBlocks private unguarded
  B = .DeskBlock; out = .array~new; t = self~teach
  out~append(B~new("H1", "Lessons"))
  out~append(B~new("PARA", "What you taught in Cornerman Teach, and approved. Agents started here are told your rules every time."))
  out~append(B~new("GAP"))
  if t~state \== "READY" then do
    out~append(B~new("CARD", t~why "So no rules of yours are being passed on now.", "amber", .array~of(.array~of("Try again", "relearn", .true)), "Your lessons could not be read"))
    return out
  end
  if t~keepOut~items > 0 then do
    out~append(B~new("H2", "Never go here"))
    do k over t~keepOut
      note = k["note"]; if note == .nil then note = ""
      if note == "" then note = "No reason was given."
      out~append(B~new("CARD", note, "plum", , k["path"]))
    end
  end
  out~append(B~new("H2", "In the terminal"))
  if t~lessons~items = 0 then out~append(B~new("PARA", "None approved yet. Teach one in Cornerman Teach, then approve it in its Library."))
  do l over t~lessons
    les = l; if l~hasIndex("lesson") then les = l["lesson"]
    n = 0; if les["steps"] \== .nil then n = les["steps"]~items
    title = les["title"]; if title == .nil then title = "Untitled"
    words = n "steps."; if n = 1 then words = "One step."
    d = les["whatThisDoes"]; if d \== .nil then if d \== "" then words = d
    out~append(B~new("CARD", words, , , title))
  end
  if t~interests~items > 0 then do
    out~append(B~new("H2", "What interests you"))
    do i over t~interests
      out~append(B~new("POINT", i["text"]~string~changeStr("0a"x, " ")~left(200)~strip))
    end
  end
  out~append(B~new("LINKS", , , .array~of(.array~of("Read them again", "relearn"))))
  return out
::method toolBlocks private unguarded
  B = .DeskBlock; out = .array~new
  out~append(B~new("H1", .DeskTools~title(self~tool)))
  out~append(B~new("PARA", .DeskTools~about(self~tool)))
  others = .array~new
  do id over .DeskTools~names
    if id \== self~tool then others~append(.array~of(.DeskTools~title(id), "tool" id))
  end
  out~append(B~new("LINKS", , , others))
  if self~toolSaid \== "" then do
    out~append(B~new("GAP"))
    out~appendAll(blocksOf(self~toolSaid))
    out~append(B~new("LINKS", , , .array~of(.array~of("Copy", "copytool"))))
  end
  else out~append(B~new("SOFT", "It runs on this computer. Nothing is sent anywhere and no model is asked."))
  return out
/* ---- what the person does ---- */
::method act unguarded                     -- a click on something drawn
  use strict arg a
  signal on syntax name broken
  self~doAct(a)
  return
broken:
  .DeskFault~announce("DeskApp~act", rc, sigl, condition("O"), condition("D"))
  self~wentWrong(condition("O"))
::method wentWrong unguarded               -- a fault of the app is said and logged: an error in an event is shown nowhere else
  use strict arg c, draw = .true
  at = ""; if c~program \== .nil then at = filespec("name", c~program)
  e = c~condition; if c~hasIndex("CODE") then e = "error" c~code         -- not its text, which can hold what the person typed (SH02)
  self~log~note("fault in" at "line" c~position || ":" e, .Log~ERROR)
  self~lastCheck = "Something went wrong in this app (" || at "line" c~position || "). It is in desktop.log."
  if \draw then return
  signal on syntax name silent
  self~sideView~redraw
silent:
  .DeskFault~announce("DeskApp~wentWrong", rc, sigl, condition("O"), condition("D"))
::method doAct private unguarded
  use strict arg a
  parse var a verb rest
  select case verb
    when "mode" then if rest~strip == "DECIDE" & self~mode == "DECIDE" then self~decided("list"); else self~go(rest~strip)      -- pressed again: back to the list
    when "d" then self~decided(rest)
    when "b" then do; self~branches~act(rest); self~pageView~scroll = 0; self~settle; end
    when "c" then do
      keep = self~pageView~scroll; self~cages~act(rest); if wordPos(rest~word(1), "pick cable kind moved stop back delete remove net cut mend off on place undo wire unwire edit editno start") = 0 then self~pageView~scroll = 0; else self~pageView~scroll = keep
      self~settle
    end
    when "agentcage" then self~taskFromPage("Use my Cornerman to build a network in Steel Cage for me. Call cage_kinds first, then make a new network, place the switches first, and check it with cage_read. Switch it on and try at the machines whether it does what I want. Tell me its name, so that I can look at it under Cages. This is what I want:" || "0a0a"x, "CAGE")
    when "t" then do; self~tasks~act(rest); self~pageView~scroll = 0; self~settle; end
    when "answeredplan" then if self~running == .nil & self~talk~tasks then self~sendTask("I have answered on the page of what waits. Look at the task again and go on with it.", .false)
    when "tasks" then do; if rest == "" then self~tasks~task = ""; else self~tasks~open(rest); self~go("TASKS"); end
    when "answered" then if self~running == .nil & self~talk~browser then self~sendTask("I have answered on the page of what waits. Read the open web page again, say what became of it, and go on with the task.", .false)
    when "again" then if self~running == .nil & self~talk~browser then self~sendTask("Look the figures of your answer up again. Put no figure into the words of a search unless I, a page or a file gave it to you first. Then say for each figure where it stands, or that you did not find it.", .false)
    when "branches" then do; if rest == "" then self~branches~book = ""; else self~branches~open(rest); self~go("BRANCHES"); end
    when "page" then if \self~opinions~openPage(self~service~site~strip("T", "/") || "/" || rest) then do; self~lastCheck = "No browser could be opened."; self~sideView~redraw; end
    when "copypage" then self~copyText(self~service~pageAddress)
    when "tool" then do; self~tool = rest; self~toolSaid = ""; self~go("TOOLS"); end
    when "new" then self~onNew
    when "open" then self~open(rest)
    when "folder" then self~onFolder
    when "agent" then self~chooseAgent
    when "use" then do
      c = self~talk
      if self~runTalk \== c then do
        select case rest
          when "LESSONS" then c~lessons = \c~lessons
          when "BRANCHES" then c~branches = \c~branches
          when "TASKS" then c~tasks = \c~tasks
          when "READY" then c~ready = \c~ready
          when "CAGE" then c~cage = \c~cage
          when "BROWSER" then c~browser = \c~browser
          when "DECISIONS" then c~decisions = \c~decisions
          otherwise c~hold = \c~hold
        end
        if c~entries~items > 0 then self~keep(c)
        self~sideView~redraw
      end
    end
    when "send" then self~ok
    when "stop" then self~onStop
    when "say" then self~sayText(rest)
    when "steps" then do
      if self~opened~hasItem(rest) then self~opened~removeItem(rest); else self~opened~append(rest)
      self~pageView~follow = .false
      self~show_
    end
    when "copy" then self~copyText(self~talk~entries[rest]~text)
    when "copytool" then self~copyText(self~toolSaid)
    when "apply", "leave", "undo", "relook", "applyall" then self~decide(verb, rest)
    when "put", "putleave", "puttell" then do
      if self~running \== .nil then do; self~lastCheck = "Wait for the agent to finish, or stop it first."; self~sideView~redraw; return; end
      self~pageView~follow = .false; self~puts~act(verb, rest~word(1), self~talk); self~show_
    end
    when "opinion" then self~onOpinion(rest~word(1), rest~word(2))
    when "relearn" then do; self~readLessons; self~show_; end
    when "heldsend" then do; h = self~held; self~held = .nil; self~sendTask(h["TEXT"], .true); end
    when "heldchange" then do; t = self~held["TEXT"]; self~held = .nil; self~newEdit(self~EDIT)~setText(t); self~show_; self~newEdit(self~EDIT)~assignFocus; end
    otherwise nop
  end
/* ---- the Decisions page ---- */
::method decided private unguarded         -- something was pressed on it
  use strict arg a
  self~decisions~act(a)
  if wordPos(a~word(1), "away awayno drop keepno showkept whole words movegaps movebreaks") = 0 then self~pageView~scroll = 0      -- (these answer where they were pressed)
  if self~ofService then self~settle
::method searchKind class unguarded
  use strict arg kind
  select case kind; when "FIELD" then return "It typed"; when "LOOK" then return "It looked on a page for"; otherwise return "It searched for"; end
::method askedSince private unguarded     -- the person has written something after entry n
  use strict arg c, n
  do i = n + 1 to c~entries~items; if c~entries[i]~kind == "YOU" then return .true; end
  return .false
::method ofService unguarded               -- a page that lives at Cornerman is shown
  return self~mode == "DECIDE" | self~mode == "BRANCHES" | self~mode == "TASKS" | self~mode == "CAGES"
::method settle unguarded                  -- the message box may have come or gone
  self~arrange
  self~show_
  self~surfacesMoved
::method serviceCame unguarded             -- told by DeskService, on its own thread
  use strict arg tag, answers
  signal on syntax name broken
  if tag~word(1) == "put" then do                      -- LOOK or WRITE, the conversation, the entry
    if self~talk~id == tag~word(3) then do; self~puts~came(tag~word(2), tag~word(4), self~talk, answers); if self~mode == "WORK" then self~show_; end
    else if tag~word(2) == "WRITE" then do; c = self~store~load(tag~word(3)); if c \== .nil then self~puts~came("WRITE", tag~word(4), c, answers); end
    return
  end
  if tag~word(1) == "tasks" then do; if \self~tasks~came(tag, answers) then return; end
  else if tag~word(1) == "cages" then do; at = self~pageView~scroll; if \self~cages~came(tag, answers) then return; self~pageView~scroll = at; if self~mode == "CAGES" & self~cages~view == "AT" then self~pageView~follow = .true; else self~pageView~follow = .false; end
  else if tag~word(1) == "branches" then do; if \self~branches~came(tag, answers) then return; end
  else if \self~decisions~came(tag, answers) then return
  if self~ofService then self~settle
  return
broken:
  .DeskFault~announce("DeskApp~serviceCame", rc, sigl, condition("O"), condition("D"))
  self~wentWrong(condition("O"))
::method usageCame unguarded               -- the figures of the allowance are there
  self~sideView~redraw
::method serviceChanged unguarded
  use strict arg what
  signal on syntax name broken
  if what == "SIGNIN" & self~service~state == "IN" then do; self~decisions~names = .nil; self~decisions~enter; if self~mode == "BRANCHES" then self~branches~enter; if self~mode == "TASKS" then self~tasks~enter; if self~mode == "CAGES" then self~cages~enter; end
  if self~service~state \== "IN" then do; self~branches~clear; self~tasks~clear; self~cages~clear; end
  if self~ofService then self~settle; else self~railView~redraw
  return
broken:
  .DeskFault~announce("DeskApp~serviceChanged", rc, sigl, condition("O"), condition("D"))
  self~wentWrong(condition("O"))
::method fillBox unguarded
  use strict arg text, atEnd = .false
  e = self~newEdit(self~EDIT)
  e~setText(text~changeStr("0a"x, "0d0a"x))
  if self~mode \== "DECIDE" & self~mode \== "CAGES" then return
  e~assignFocus
  if text == "" then return
  n = text~pos("0a"x); if n = 0 | atEnd then n = text~changeStr("0a"x, "0d0a"x)~length + 1
  if self~mode == "CAGES" & self~cages~view == "TEXT" then n = 1
  e~select(n, n)                           -- the caret after the first name: there the person types
::method boxText unguarded                 -- what stands in the message box
  return self~newEdit(self~EDIT)~getText~changeStr("0d"x, "")
::method taskFromPage unguarded            -- a task made on another page: the person reads it and sends it
  use strict arg text, use = ""
  if self~talk~entries~items > 0 | self~runTalk == self~talk then do; m = self~talk~model; self~talk = .DeskConversation~new(self~talk~folder, self~talk~agent); self~talk~model = m; end
  self~held = .nil
  self~tallBox = .true
  self~go("WORK", .true)
  self~fillBox(text)
  if use \== "" then do; e = self~newEdit(self~EDIT); e~assignFocus; n = e~getText~length + 1; e~select(n, n); end      -- what is left to say goes to the end
  self~lastCheck = "Read the task below, then press Send."
  if use \== "" then do                                                    -- the page's own link was pressed, so this conversation may ask there
    if .DeskReach~givesTools(self~talk~agent) & self~service~state == "IN" & .DeskReach~limits(self~teach~program) then do
      if use == "READY" then self~talk~ready = .true; else if use == "CAGE" then self~talk~cage = .true; else self~talk~decisions = .true
      self~lastCheck = self~lastCheck "The switch for it is on in this conversation, under What it may use."
    end
    else self~lastCheck = "This agent cannot be given your Cornerman for one task. Choose Claude Code or Codex, or it answers from what it knows."
  end
  self~sideView~redraw
::method go unguarded
  use strict arg mode, tall = .false
  was = self~mode; self~tallBox = tall
  self~mode = mode
  self~pageView~scroll = 0; self~pageView~follow = mode == "WORK"
  if was \== mode then self~newEdit(self~EDIT)~setText("")
  if mode == "DECIDE" then do
    if was \== mode then self~decisions~enter
    self~decisions~refill
  end
  if mode == "BRANCHES" then self~branches~enter
  if mode == "TASKS" then self~tasks~enter
  if mode == "CAGES" then do; self~cages~enter; self~cages~refill; end
  self~arrange
  self~show_
  self~surfacesMoved
  if mode \== "LESSONS" & mode \== "BRANCHES" & mode \== "TASKS" & mode \== "CAGES" then self~newEdit(self~EDIT)~assignFocus
/* Enter is handled here and not by a style: Qt 6 (v0.31) knows no NOWANTRETURN. The field also puts in the new line
   that Enter means to it, before or after this is called: ok strips it, and onFieldChange clears one left alone. */
::method onFieldKey unguarded
  use arg code, shift, control, alt
  if shift | control | alt | self~mode == "TOOLS" | self~mode == "DECIDE" then return 0
  if self~mode == "CAGES" then if self~cages~view \== "AT" | self~cages~isTerminal(self~cages~machine) then return 0      -- at a console Enter sends; elsewhere it is a new line
  self~enterAt = .DateTime~new~fullDate
  self~ok
  return 0
::method onFieldChange unguarded
  if millisecondsSince(self~enterAt) > 700 then return 0
  e = self~newEdit(self~EDIT)
  t = e~getText
  if t \== "" then if t~verify("0d0a"x) = 0 then e~setText("")
  return 0
::method ok unguarded                      -- Enter, or Send: never closes the window
  if \self~readyToType then return 0
  t = self~newEdit(self~EDIT)~getText~changeStr("0d"x, "")~strip("B", "0a"x)
  if self~mode == "TOOLS" then do
    if t~strip == "" then return 0
    self~toolSaid = self~tools~run(self~tool, t)
    self~pageView~scroll = 0
    self~show_
    return 0
  end
  if self~mode == "DECIDE" then do
    if self~decisions~boxHeight = 0 then return 0
    self~decisions~pressed(t)
    self~settle
    return 0
  end
  if self~mode == "CAGES" then do
    if self~cages~boxHeight = 0 then return 0
    self~cages~pressed(t); self~settle
    return 0
  end
  if self~mode == "LESSONS" | self~mode == "BRANCHES" | self~mode == "TASKS" | t~strip == "" then return 0
  if self~running \== .nil then return 0       -- (what was typed stays where it is)
  self~newEdit(self~EDIT)~setText("")
  if self~tallBox then do; self~tallBox = .false; self~arrange; self~surfacesMoved; end
  self~sayText(t)
  return 0
::method sayText unguarded
  use strict arg t
  if self~running \== .nil then return
  if self~talk~folder == "" then do
    self~newEdit(self~EDIT)~setText(t)
    if \self~pickFolder then return
    self~newEdit(self~EDIT)~setText("")
  end
  r = self~guard~check(t)
  if r["STOP"] then do
    h = .directory~new; h["TEXT"] = t; h["CHECK"] = r; h["TALK"] = self~talk
    self~held = h
    self~lastCheck = "Stopped: it needs your yes."
    self~pageView~follow = .true
    self~show_
    return
  end
  self~sendTask(t, .false)
::method sendTask unguarded
  use strict arg t, anyway
  c = self~talk
  history = c~history; said = c~said
  c~add(.DeskEntry~new("YOU", t))
  if anyway then do; c~add(.DeskEntry~new("CHECK", "You chose to send this after a warning.")); self~lastCheck = "Sent on your yes."; end
  else self~lastCheck = "Nothing sensitive was seen."
  self~teach~read(c~folder)                -- the rules as they are now, not as they were when the app started
  if self~teach~state \== "READY" then c~add(.DeskEntry~new("CHECK", "Your lessons could not be read, so the agent was not told your rules." self~teach~why))
  self~steps = .array~new
  self~runTalk = c
  self~pageView~follow = .true
  signal on syntax name refused
  if self~teach~cwdKeptOut then raise syntax 93.900 array("You said never to go into this folder, so no agent was started there. Choose another folder, or change the rule in Cornerman Teach.")
  self~running = self~agents~askIn(t, history, c~folder, self~teach~rulesText, c~agent, self, self~reachOf(c), c~model, said)
  signal off syntax
  self~keep(c)
  self~show_
  return
refused:
  .DeskFault~announce("DeskApp~sendTask", rc, sigl, condition("O"), condition("D"))
  self~running = .nil; self~runTalk = .nil
  c~add(.DeskEntry~new("TROUBLE", condition("A")[1]))
  self~keep(c)
  self~show_
::method reachOf unguarded                 -- what the agent of this conversation may reach
  use strict arg c
  denied = .array~new
  do k over self~teach~keepOut; p = wholePath(k["path"]); if \denied~hasItem(p) then denied~append(p); end
  gives = .DeskReach~givesTools(c~agent)
  can = self~service~state == "IN"
  return .DeskReach~new(self~teach~program, gives & c~lessons & self~teach~state == "READY", gives & c~decisions & can, denied, gives & c~hold & can, "desk-" || c~id || "-" || c~entries~items, gives & c~branches & can, gives & c~browser & can, gives & c~tasks & can, gives & c~ready & can, gives & c~cage & can)
::method keep unguarded
  use strict arg c
  if \self~store~save(c) then self~lastCheck = "This conversation could not be saved: is the disk full?"
  self~talks = self~store~all
/* told by the run, on its own thread */
::method agentLine unguarded
  use strict arg run, text
  self~steps = self~steps~copy~~append(text)
  if self~runTalk == self~talk & self~mode == "WORK" then self~show_
::method agentEnded unguarded
  use strict arg run
  c = self~runTalk
  if c == .nil then return
  last = ""
  do s over self~steps; c~add(.DeskEntry~new("STEP", s)); last = s; end
  o = run~outcome
  select
    when wordPos(run~state, "STOPPED TIMEOUT") > 0 then nop      -- its last step says so
    when o == .nil then c~add(.DeskEntry~new("TROUBLE", "The agent ended without an answer."))
    when run~stoppedByMaker \== "" then c~add(.DeskEntry~new("TROUBLE", run~stoppedByMaker))
    when run~state == "FAILED" & o["STATUS"] == "answer" then c~add(.DeskEntry~new("TROUBLE", run~answerText))
    when o["STATUS"] == "answer" then do p over .DeskChanges~read(run~answerText)
      select case p[1]
        when "TEXT" then c~add(.DeskEntry~new("ANSWER", p[2], c~agent))
        when "RULE" then c~add(.DeskEntry~new("RULE", p[2], "WAITING"))
        when "CHANGE" then do
          t = .DeskChanges~fillIn(p[2], self~clientFiles)
          if t~left(1) == "?" then c~add(.DeskEntry~new("BROKEN", p[2], t~substr(2))); else c~add(.DeskEntry~new("CHANGE", t, "WAITING"))
        end
        otherwise c~add(.DeskEntry~new("BROKEN", p[2], p[3]))
      end
    end
    otherwise c~add(.DeskEntry~new("TROUBLE", o["NOTES"]~makeString("L", " ")))
  end
  self~running = .nil; self~runTalk = .nil; self~steps = .array~new
  quotes = run~quotes
  if run~swapWords \== "" then c~add(.DeskEntry~new("CHECK", run~swapWords))
  if run~waits then c~add(.DeskEntry~new("WAITS", ""))
  if run~planWaits then c~add(.DeskEntry~new("WAITS", "PLAN" run~tasks~makeString("L", " ")))
  if run~tasks~items > 0 then do                                            -- Cornerman's verdicts, in the order of task and step
    w = .array~new; do k over run~verdicts~allIndexes~sort; w~append(k run~verdicts[k]); end
    c~add(.DeskEntry~new("TASKS", run~tasks~makeString("L", " ") || "|" || w~makeString("L", ",")))
  end
  if run~searches \== .nil then do                                         -- whose figures did its searches hold? (SG01)
    a = ""; if o \== .nil then if o["STATUS"] == "answer" then a = run~answerText
    f = run~searches~known(a); if f \== "" then c~add(.DeskEntry~new("GIVEN", f))
    f = run~searches~report(a); if f \== "" then c~add(.DeskEntry~new("SEARCHES", f))
  end
  if run~branched then c~add(.DeskEntry~new("BRANCHES", run~books~makeString("L", " ")))
  if run~without \== "" & run~state \== "STOPPED" then c~add(.DeskEntry~new("CHECK", run~without))
  if c == self~talk then do i = c~entries~items to 1 by -1        -- a new answer is shown from the question it answers
    if c~entries[i]~kind == "YOU" then do; self~startAt = i; leave; end
  end
  self~keep(c)
  self~show_
  if c~decisions | c~hold then if self~service~state == "IN" then self~service~readUsage
  if quotes~items > 0 | run~noOpinion \== "" then self~opinions~found(c, quotes, run~noOpinion)
::method onStop unguarded
  if self~running \== .nil then self~agents~stop
  return 0
::method onNew unguarded
  f = self~talk~folder; a = self~talk~agent; m = self~talk~model
  self~talk = .DeskConversation~new(f, a); self~talk~model = m
  self~held = .nil
  self~go("WORK")
  return 0
::method open unguarded
  use strict arg id
  if self~runTalk \== .nil then if self~runTalk~id == id then do; self~talk = self~runTalk; self~go("WORK"); return; end
  c = self~store~load(id)
  if c == .nil then return
  self~talk = c; self~held = .nil
  self~go("WORK")
  self~opinions~revive(c)
/* ---- a second opinion ---- */
::method talkOf unguarded                  -- the conversation as it is now: the one on the page, the one at work, or from the disk
  use strict arg c
  if self~talk~id == c~id then return self~talk
  if self~runTalk \== .nil then if self~runTalk~id == c~id then return self~runTalk
  d = self~store~load(c~id)
  if d == .nil then return c
  return d
::method opinionCost unguarded
  self~service~readUsage
::method opinionMoved unguarded
  use strict arg c
  self~keep(c)
  if self~talk == c & self~mode == "WORK" then self~show_; else self~railView~redraw
::method onOpinion private unguarded
  use strict arg what, n
  c = self~talk; e = c~entries[n]; e~said = ""
  select case what
    when "see" then if \self~opinions~see(c, e) then self~lastCheck = "No browser could be opened. Copy the page's address and open it yourself."
    when "address" then self~copyText(self~opinions~address)
    when "leave" then do; self~opinions~leave(e); self~keep(c); end
    when "send" then self~opinions~watch(c, e, .true)
    when "copy" then self~copyText(e~text~substr(e~text~pos("0a"x) + 1))
    when "give" then do
      if self~running \== .nil then return
      self~tallBox = .true; self~go("WORK", .true)
      self~fillBox(self~opinions~task(e))
      self~lastCheck = "Read the task below, then press Send."
    end
  end
  self~show_
::method onFolder unguarded
  if self~running \== .nil then return 0
  self~pickFolder
  self~show_
  return 0
::method pickFolder private unguarded
  f = simpleFolderBrowse("Choose the folder the work is in", "Cornerman", self~talk~folder, self)
  if f == .nil then return .false
  if f == "" | f == 0 then return .false
  self~talk~folder = f~string~strip("T", "/")
  self~readLessons
  return .true
::method readLessons unguarded
  self~teach~read(self~talk~folder)
::method chooseAgent unguarded
  if self~running \== .nil then return
  menu = .PopupMenu~new(999)
  list = self~agents~choices; before = 0
  do i = list~items to 1 by -1
    t = list[i][3]
    if self~agents~adapter(list[i][1])~unavailable \== "" then t = t "(not on this computer)"
    if before = 0 then menu~insertItem(1000 + i, 1000 + i, t); else menu~insertItem(before, 1000 + i, t)
    before = 1000 + i
  end
  p = .Point~new(self~cardView~chipX, 30)
  self~newPushButton(self~CARD)~client2screen(p)
  chosen = menu~track(p, self)
  menu~destroy
  if chosen > 1000 & chosen <= 1000 + list~items then self~useModel(list[chosen - 1000])
::method useModel unguarded
  use strict arg choice
  c = self~talk
  if self~running == .nil then do; c~agent = choice[1]; c~model = choice[2]; if c~entries~items > 0 then self~keep(c); end
  self~show_
::method useAgent unguarded
  use strict arg n
  if self~running == .nil then do; self~talk~agent = self~agents~talkers[n]; self~talk~model = ""; end
  self~show_
  return 0
::method onAgent1 unguarded
  return self~useAgent(1)
::method onAgent2 unguarded
  return self~useAgent(2)
::method onAgent3 unguarded
  return self~useAgent(3)
::method onWork unguarded
  self~go("WORK"); return 0
::method onDecide unguarded
  self~go("DECIDE"); return 0
::method onTasks unguarded
  self~go("TASKS"); return 0
::method onCages unguarded
  self~go("CAGES"); return 0
::method onBranches unguarded
  self~go("BRANCHES"); return 0
::method onLessons unguarded
  self~go("LESSONS"); return 0
::method onTools unguarded
  self~go("TOOLS"); return 0
::method onPageUp unguarded
  self~pageView~page("UP"); return 0
::method onPageDown unguarded
  self~pageView~page("DOWN"); return 0
::method onPageEnd unguarded
  self~pageView~page("END"); return 0
::method copyText unguarded
  use strict arg t
  signal on syntax name cannot
  .context~package~loadPackage("winsystm.cls")
  .context~package~findClass("WindowsClipboard")~new~copy(t)
  self~lastCheck = "Copied."
  self~sideView~redraw
  return
cannot:
  .DeskFault~announce("DeskApp~copyText", rc, sigl, condition("O"), condition("D"))
  self~lastCheck = "Copying is not possible here."
  self~sideView~redraw
/* The close button and Escape both arrive as cancel. Escape in the field must not throw the window away. */
::method onFieldEscape unguarded
  self~escapeAt = .DateTime~new~fullDate
  return 0
::method cancel unguarded
  if millisecondsSince(self~escapeAt) < 400 then return 0
  return self~onExit
::method onExit unguarded
  if self~running \== .nil then self~agents~stop      -- its last words are kept by agentEnded
  do 30 while self~running \== .nil; call SysSleep 0.1; end
  return self~cancel:super

/* ---- the rail ---- */
::class DeskRail subclass DeskView
::method draw unguarded
  use strict arg g, w, h
  T = .DeskTheme; app = self~app
  self~hits = .array~new
  g~fill(0, 0, w, h, T~c("rail"))
  T~mark(g, 18, 18, 22, T~c("railink"), T~c("railsteel"))
  g~text(50, 19, "Cornerman", T~c("railink"), "H2")
  y = 62
  do row over .array~of("WORK Work", "TASKS Tasks", "DECIDE Decisions", "BRANCHES Branches", "CAGES Cages", "LESSONS Lessons", "TOOLS Tools")
    parse var row id label
    on = app~mode == id
    if on then T~box(g, 10, y, w - 20, 34, 7, T~c("rail2"))
    ink = T~c("railsoft"); if on | self~hot == "mode" id then ink = T~c("railink")
    font = "BODY"; if on then font = "STRONG"
    g~textIn(label, 22, y, w - 44, 34, ink, "LEFT", font)
    if id == "LESSONS" & app~teach~state \== "READY" then g~textIn("not read", 22, y, w - 44, 34, T~c("railsoft"), "RIGHT", "SMALL")
    self~hit(10, y, w - 20, 34, "mode" id)
    y = y + 38
  end
  y = y + 18
  g~textIn("Conversations", 22, y, w - 44, 24, T~c("railsoft"), "LEFT", "SMALLB")
  ink = T~c("railsteel"); if self~hot == "new" then ink = T~c("railink")
  g~textIn("New", 22, y, w - 44, 24, ink, "RIGHT", "SMALLB")
  self~hit(w - 62, y, 52, 24, "new")
  y = y + 30
  foot = h - 62
  if app~talks~items = 0 then g~textIn("None yet", 22, y, w - 44, 24, T~c("railsoft"), "LEFT", "SMALL")
  do c over app~talks
    if y + 46 > foot then leave
    on = app~talk~id == c~id & app~mode == "WORK"
    if on then T~box(g, 10, y, w - 20, 44, 7, T~c("rail2"))
    ink = T~c("railink")
    g~text(22, y + 5, g~fitText(c~shownTitle, w - 48, "BODY"), ink, "BODY")
    where = filespec("name", c~folder); if where == "" then where = c~folder
    if app~runTalk \== .nil then if app~runTalk~id == c~id then where = "Working"
    g~text(22, y + 24, g~fitText(where, w - 48, "SMALL"), T~c("railsoft"), "SMALL")
    self~hit(10, y, w - 20, 44, "open" c~id)
    y = y + 48
  end
  if app~store~problems~items > 0 then do
    n = app~store~problems~items
    g~textIn(n "could not be read", 22, foot - 24, w - 44, 20, T~c("railsteel"), "LEFT", "SMALL")
  end
  g~fill(0, foot, w, 1, T~c("rail2"))
  g~textIn("Cornerman service", 22, foot + 10, w - 44, 18, T~c("railink"), "LEFT", "SMALL")
  s = app~service; how = "Not signed in"
  if s~state == "IN" then how = "Signed in at" s~host
  if s~state == "WAITING" then how = "Finish in your browser"
  if wordPos(s~state, "MISSING OLD") > 0 then how = "Not connected"
  ink = T~c("railsoft"); if self~hot == "mode DECIDE " then ink = T~c("railink")
  g~textIn(g~fitText(how, w - 44, "SMALL"), 22, foot + 29, w - 44, 18, ink, "LEFT", "SMALL")
  self~hit(10, foot + 2, w - 20, 56, "mode DECIDE ")

/* ---- the message box ---- */
::class DeskCard subclass DeskView
::attribute chipX
::attribute ox                             -- this piece's place in the whole card
::attribute oy
::method draw unguarded
  use strict arg g, w, h
  T = .DeskTheme; app = self~app
  self~hits = .array~new
  g~fill(0, 0, w, h, T~c("ground"))
  if app~cardH = 0 then return
  cw = min(740, app~cardW - 72); x = max(36, (app~cardW - cw) % 2)
  self~chipX = x + 12
  T~box(g, x - self~ox, -self~oy, cw, app~cardH - 18, 10, T~c("paper"), T~c("line"))
  if self~oy <= 13 then return             -- only the lower piece has anything in it
  y = app~cardH - 18 - 40 - self~oy
  if app~mode == "TOOLS" then do
    label = "Look"; if app~tool == "english" then label = "Rewrite"
    g~textIn(.DeskTools~hint(app~tool) || ", then press" label || ".", x + 16, y, cw - 140, 30, T~c("soft"), "LEFT", "SMALL")
    bw = g~textSize(label, "STRONG")[1] + 28
    self~button(g, x + cw - bw - 10, y, label, "send", .true)
    return
  end
  if app~mode == "CAGES" then do
    label = app~cages~boxLabel
    g~textIn(app~cages~boxHint, x + 16, y, cw - 140, 30, T~c("soft"), "LEFT", "SMALL")
    bw = g~textSize(label, "STRONG")[1] + 28
    self~button(g, x + cw - bw - 10, y, label, "send", app~cages~busy == "")
    return
  end
  if app~mode == "DECIDE" then do
    label = app~decisions~boxLabel
    g~textIn(app~decisions~boxHint, x + 16, y, cw - 140, 30, T~c("soft"), "LEFT", "SMALL")
    bw = g~textSize(label, "STRONG")[1] + 28
    self~button(g, x + cw - bw - 10, y, label, "send", app~decisions~busy == "")
    return
  end
  name = app~agents~nameOf(app~talk~agent, app~talk~model)
  ink = T~c("steel"); if app~running \== .nil then ink = T~c("soft")
  z = g~textSize(name, "SMALLB")
  if self~hot == "agent" then T~box(g, x + 8, y + 2, z[1] + 32, 26, 6, T~c("steelpale"))
  g~text(x + 16, y + 7, name, ink, "SMALLB")
  ax = x + 16 + z[1] + 8
  g~line(ax, y + 13, ax + 4, y + 17, ink); g~line(ax + 4, y + 17, ax + 8, y + 13, ink)
  self~hit(x + 8, y + 2, z[1] + 32, 26, "agent")
  g~textIn("Enter sends. Shift+Enter starts a new line.", ax + 24, y, x + cw - ax - 24 - 90, 30, T~c("soft"), "LEFT", "SMALL")
  label = "Send"; act = "send"
  if app~running \== .nil then do; label = "Stop"; act = "stop"; end
  bw = g~textSize(label, "STRONG")[1] + 28
  self~button(g, x + cw - bw - 10, y, label, act, act == "send")

/* ---- the side: what the corner sees ---- */
::class DeskSide subclass DeskPage
::method columnWidth unguarded
  use strict arg w
  return w - 40
::method mouseUp unguarded
  forward class (super)
::method draw unguarded
  use strict arg g, w, h
  T = .DeskTheme; app = self~app
  self~hits = .array~new
  g~fill(0, 0, w, h, T~c("paper"))
  g~fill(0, 0, 1, h, T~c("line"))
  x = 20; cw = w - 40
  y = 22
  if app~ofService then do; self~drawService(g, x, cw); return; end
  y = self~head(g, x, y, "In your corner", "H2") + 10
  y = self~head(g, x, y, "Working folder")
  f = app~talk~folder
  if f == "" then y = self~words(g, x, y, cw, "None chosen yet.", "soft")
  else y = self~words(g, x, y, cw, f, "ink", .false)
  if app~running == .nil then do
    label = "Change"; if f == "" then label = "Choose folder..."
    z = g~textSize(label, "SMALLB")
    g~text(x, y + 1, label, T~c("steel"), "SMALLB")
    self~hit(x - 4, y - 3, z[1] + 8, z[2] + 8, "folder")
    y = y + 22
  end
  y = self~head(g, x, y + 14, "What the agent may do")
  y = self~words(g, x, y, cw, "Read files, starting in that folder, and suggest changes. Only your Apply writes.", "ink")
  c = app~talk; gives = .DeskReach~givesTools(c~agent); name = app~agents~titleOf(c~agent)
  y = self~head(g, x, y + 14, "Never go here")          -- above the switches, whose explanations must not push it out (dev16)
  k = app~teach
  if k~state \== "READY" then do
    y = self~words(g, x, y, cw, "Not known:" k~why, "amber")
  end
  else if k~keepOut~items = 0 then y = self~words(g, x, y, cw, "You have set no such rule.", "soft")
  else do
    seen = .array~new
    do r over k~keepOut
      if seen~hasItem(r["path"]) then iterate
      seen~append(r["path"])
      if seen~items > 1 & y > h - 460 then do; y = self~words(g, x, y, cw, "and more, under Lessons", "soft"); leave; end
      T~box(g, x, y, cw, 28, 6, T~c("plumpale"))
      g~textIn(r["path"], x + 10, y, cw - 20, 28, T~c("plum"), "LEFT", "SMALLB")
      y = y + 34
    end
    if .DeskReach~locks(c~agent, app~agents~adapter(c~agent)~programPath) then y = self~words(g, x, y, cw, "Locked:" name "cannot read there.", "soft")
    else y = self~words(g, x, y, cw, name "is told this with every message. It is an instruction, not a lock.", "soft")
    if k~cwdKeptOut then y = self~words(g, x, y, cw, "The folder you chose is one of these.", "red")
  end
  y = self~head(g, x, y + 14, "Before it is sent")
  s = app~lastCheck
  if s == "" then s = "Each message is read here first for sensitive details."
  y = self~words(g, x, y, cw, s, "ink")
  y = self~head(g, x, y + 14, "What it may use")
  if \gives then y = self~words(g, x, y, cw, name "cannot be given your lessons or decisions for one task. It gets your rules in words.", "soft")
  else do
    ready = app~teach~state == "READY"
    y = self~toggle(g, x, y, cw, "Your lessons", c~lessons & ready, "use LESSONS", ready)
    in = app~service~state == "IN"
    limits = in; if in then limits = .DeskReach~limits(app~teach~program)
    y = self~toggle(g, x, y, cw, "Your decisions", c~decisions & limits, "use DECISIONS", limits)
    y = self~toggle(g, x, y, cw, "VAT, effects, cases, brands", c~ready & limits, "use READY", limits)
    y = self~toggle(g, x, y, cw, "Sleeper Hold", c~hold & limits, "use HOLD", limits)
    y = self~toggle(g, x, y, cw, "Thought branches", c~branches & limits, "use BRANCHES", limits)
    y = self~toggle(g, x, y, cw, "Tasks", c~tasks & limits, "use TASKS", limits)
    y = self~toggle(g, x, y, cw, "Steel Cage", c~cage & limits, "use CAGE", limits)
    y = self~toggle(g, x, y, cw, "Web browser", c~browser & limits, "use BROWSER", limits)
    if in & \limits then y = self~words(g, x, y, cw, "This needs Cornerman Teach dev18 or later, which can hold an agent to asking.", "soft")
    else if \in then y = self~words(g, x, y, cw, "Sign in under Decisions first.", "soft")
    else do
      if c~decisions then do
        if app~service~usageState == "UNREAD" then app~service~readUsage
        u = app~service~usageWords; if app~service~usageState == "READ" then y = self~words(g, x, y, cw, "Decisions:" u[1], u[2]); else y = self~words(g, x, y, cw, "Each decision counts on your allowance.", "soft")
      end
      if c~hold then y = self~words(g, x, y, cw, "Answers that Sleeper Hold tests go to your Cornerman.", "soft")
      if c~tasks then y = self~words(g, x, y, cw, "Tasks: you say yes to each plan, and Cornerman tests the programs.", "soft")
      if c~browser then y = self~words(g, x, y, cw, "Your Cornerman says which web sites open. Sending data there waits for your yes.", "soft")
      if c~branches then y = self~words(g, x, y, cw, "Its notes stand under Branches.", "soft")
      if c~decisions | c~hold then y = self~words(g, x, y, cw, "At most" .DeskReach~new~MOST_CALLS "calls each per answer.", "soft")
    end
  end
::method toggle private unguarded          -- a switch with its name; answers the next y
  use strict arg g, x, y, w, label, on, action, can
  T = .DeskTheme
  if on then do; T~box(g, x, y + 3, 32, 18, 9, T~c("steel")); g~ellipse(x + 17, y + 6, 12, 12, T~c("onsteel"), T~c("onsteel")); end
  else do; T~box(g, x, y + 3, 32, 18, 9, T~c("sunk"), T~c("line")); g~ellipse(x + 3, y + 6, 12, 12, T~c("soft"), T~c("soft")); end
  ink = "ink"; if \can then ink = "soft"
  if self~hot == action then ink = "steel"
  g~textIn(label, x + 42, y, w - 42, 24, T~c(ink), "LEFT", "SMALLB")
  if can then self~hit(x - 4, y, w + 4, 24, action)
  return y + 28
::method drawService private unguarded     -- beside the Decisions page: what is sent, and what is not done here
  use strict arg g, x, cw
  T = .DeskTheme; s = self~app~service
  y = self~head(g, x, 22, "Your Cornerman", "H2") + 10
  y = self~head(g, x, y, "Signed in at")
  if s~state == "IN" then do
    y = self~words(g, x, y, cw, s~host, "ink", .false)
    z = g~textSize("Sign out", "SMALLB")
    g~text(x, y + 1, "Sign out", T~c("steel"), "SMALLB")
    self~hit(x - 4, y - 3, z[1] + 8, z[2] + 8, "d signout")
    y = y + 22
  end
  else y = self~words(g, x, y, cw, "Not signed in. Work, Lessons and Tools do not need it.", "soft")
  if s~state == "IN" then do
    if wordPos(self~app~mode, "BRANCHES TASKS CAGES") = 0 then do      -- notes do not count on it, and it is read for the Decisions page
    y = self~head(g, x, y + 14, "Your allowance")
    u = s~usageWords; if u[1] \== "" then y = self~words(g, x, y, cw, u[1], u[2])
    if s~usageState == "READ" then do
      all = s~usage["allowanceWlu"]~string; left = s~usage["leftWlu"]~string
      g~fill(x, y + 4, cw, 5, T~c("line"))
      if all > 0 & left > 0 then g~fill(x, y + 4, max(3, trunc(cw * min(1, left / all))), 5, T~c("steel"))
      y = y + 16
    end
    if s~usageAgain \== "" then y = self~words(g, x, y, cw, s~usageAgain, "soft")
    y = self~pageLink(g, x, y, "Usage page", "page usage")
    if wordPos(s~usageState, "READ UNCOUNTED") > 0 then y = self~pageLink(g, x, y, "Connected programs", "page connected")      -- both came with core dev37
    end
  end
  y = self~head(g, x, y + 14, "What goes there")
  if self~app~mode == "CAGES" then do
    y = self~words(g, x, y, cw, "The drawing, and what you type at the machines. Never your files.", "ink")
    y = self~head(g, x, y + 14, "What it is")
    y = self~words(g, x, y, cw, "Emulators in a sealed process at your Cornerman. None of them can reach a real network. What an emulator does not know, it says.", "ink")
    y = self~head(g, x, y + 14, "How long it lasts")
    y = self~words(g, x, y, cw, "The drawing stays until you delete it. A running network ends when nobody uses it for a while, and what was done in it is gone.", "ink")
    y = self~head(g, x, y + 14, "Your agent")
    y = self~words(g, x, y, cw, "It can build and work in your networks when you switch on Steel Cage in Work. It cannot delete one.", "ink")
    return
  end
  if self~app~mode == "TASKS" then do
    y = self~words(g, x, y, cw, "The plan with its tests, and each program that an agent hands in, once you switch on Tasks in Work.", "ink")
    y = self~head(g, x, y + 14, "Who decides what")
    y = self~words(g, x, y, cw, "You say yes to a plan. The agent writes the program. Cornerman says whether it passed.", "ink")
    y = self~head(g, x, y + 14, "What to look for")
    y = self~words(g, x, y, cw, "The agent sees the tests. Before you say yes, ask what a wrong program could still get past.", "ink")
    return
  end
  if self~app~mode == "BRANCHES" then do
    y = self~words(g, x, y, cw, "What your agents note about the ways of an idea, once you switch on Thought branches in Work. Never your files.", "ink")
    y = self~head(g, x, y + 14, "Who can read it")
    y = self~words(g, x, y, cw, "You, and each agent that you signed in to your Cornerman.", "ink")
    y = self~head(g, x, y + 14, "What is not done here")
    y = self~words(g, x, y, cw, "This app writes nothing into the notes. An agent that works here can add to them, but cannot delete a book.", "ink")
    return
  end
  y = self~words(g, x, y, cw, "What you do on this page. Never your files or your lessons. The agent's answers go there only if you switch on Sleeper Hold in Work.", "ink")
  y = self~head(g, x, y + 14, "What counts")
  y = self~words(g, x, y, cw, "Each decision that Cornerman makes counts on your allowance, a try too. An answer without a decision is not one.", "ink")
  y = self~head(g, x, y + 14, "What is not done here")
  y = self~words(g, x, y, cw, "Nothing is released, taken back or closed without your own press. This app makes no keys: you make them on Cornerman's page /programs.", "ink")
::method pageLink private unguarded
  use strict arg g, x, y, label, action
  z = g~textSize(label, "SMALLB")
  g~text(x, y + 1, label, .DeskTheme~c("steel"), "SMALLB")
  self~hit(x - 4, y - 3, z[1] + 8, z[2] + 8, action)
  return y + 21
::method head private unguarded
  use strict arg g, x, y, text, font = "SMALLB"
  ink = "soft"; if font == "H2" then ink = "ink"
  g~text(x, y, text, .DeskTheme~c(ink), font)
  return y + 21
::method words private unguarded
  use strict arg g, x, y, w, text, ink, marks = .true
  do line over self~wrap(g, text, w, "SMALL", marks)
    do r over line; g~text(x + r[1], y, r[2], .DeskTheme~c(ink), r[3]); end
    y = y + 19
  end
  return y

/* a moment as .DateTime~fullDate gives it has 18 digits: at the usual 9 the difference of two would be nothing */
::routine millisecondsSince
  use strict arg moment
  numeric digits 20
  return (.DateTime~new~fullDate - moment) % 1000
