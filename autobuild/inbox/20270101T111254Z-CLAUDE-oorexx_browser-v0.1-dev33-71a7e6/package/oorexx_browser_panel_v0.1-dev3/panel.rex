/* panel.rex - a clickable terminal web browser: a test application for the
   browser package, on ooDialog for ncurses.
   Architecture: Tom Dyer. First version: Muse (Muse Spark 1.3), 22 Dec 2026.
   This version: Claude (Opus 5.6), 23 Dec 2026, lane cornerman-browser: it
   uses only what the browser and the transport offer to any program.
   Usage: panel.sh [address]

   Choose a line of the page. Its text fields and drop-downs open where they
   stand on the page; its links and buttons are on the buttons below, in the
   order of the line. Enter in a field sends its form. Enter or a double click
   on a line acts only when the line has one link or button. Escape quits.   */
parse arg startUrl
if strip(startUrl) == "" then startUrl = "https://www.news-cy.com/en/"
dlg = .Panel~new
dlg~startUrl = strip(startUrl)
dlg~create(0, 0, 760, 526, "Browser Panel", "CENTER")
rc = dlg~execute("SHOWTOP")
dlg~browser~close
return 0

::requires "ooDialog.cls"
::requires "Browser.cls"
::requires "WebTransport.cls"

::class Panel subclass UserDialog
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-27"
::constant ENTRIES 5             /* fields that can be open on one line */
::constant CHOICES 3
::attribute startUrl
::attribute browser
::attribute tabs
::attribute currentTab
::attribute menu
::attribute screen               /* what is shown: browser~screen */
::attribute acts                 /* the links and buttons of the chosen line */
::attribute open                 /* the fields that are open: control id -> element */
::attribute busy

::method defineDialog
  do i = 1 to 3
    self~createPushButton(300 + i, 8 + (i - 1) * 90, 8, 86, 14, , "Tab" i, "onTab" || i)
  end
  self~createStaticText(-1, 8, 26, 50, 12, , "Address:")
  self~createEdit(101, 58, 26, 560, 12, , "address")
  self~createPushButton(102, 622, 26, 44, 14, "DEFAULT", "Go", onGo)
  self~createPushButton(103, 670, 26, 50, 14, , "Back", onBack)
  self~createStaticText(104, 8, 42, 744, 12, , "Loading...")
  self~createListBox(105, 8, 58, 744, 252)
  self~createStaticText(110, 8, 314, 744, 12, , "Links and buttons on the chosen line:")
  do i = 1 to 10
    col = (i - 1) // 5
    row = (i - 1) % 5
    self~createPushButton(200 + i, 8 + col * 150, 328 + row * 16, 146, 14, , "-", "onAct" || i)
  end
  self~createStaticText(107, 8, 362, 660, 12, , "")
  self~createPushButton(IDCANCEL, 670, 360, 50, 14, , "Quit")
  self~createStaticText(-1, 8, 380, 368, 12, , "Requests:")
  self~createListBox(111, 8, 394, 368, 110)
  self~createStaticText(-1, 384, 380, 368, 12, , "JavaScript log:")
  self~createListBox(112, 384, 394, 368, 110)
  /* last, so that they lie on top of the page */
  do i = 1 to self~ENTRIES
    self~createEdit(400 + i, 8, 58, 40, 8, "HIDDEN AUTOSCROLLH", "entry" || i)
    self~createEdit(440 + i, 8, 58, 40, 8, "HIDDEN AUTOSCROLLH PASSWORD", "secret" || i)
  end
  do i = 1 to self~CHOICES
    self~createComboBox(420 + i, 8, 58, 40, 60, "HIDDEN LIST", "choice" || i)
    self~connectComboBoxEvent(420 + i, "SELCHANGE", "onChoice" || i)
  end
  self~connectListBoxEvent(105, "DBLCLK", onPageLine)
  self~connectListBoxEvent(105, "SELCHANGE", onPageSelect)

::method initDialog
  self~tabs = .array~of(self~startUrl, "https://www.google.com", "examples/panel-home.html")
  self~currentTab = 1
  self~acts = .array~new
  self~open = .directory~new
  self~busy = 0
  transport = .WebTransport~new
  transport~userAgent = .RexxmasBrowser~userAgent
  self~browser = .RexxmasBrowser~new(180, transport)
  self~menu = .UserMenuBar~new(500, , , .false)
  self~menu~addPopup(200, "&File")
  self~menu~addItem(201, "&Home page", , onMenuHome)
  self~menu~addSeparator(202)
  self~menu~addItem(203, "E&xit", "END", onMenuExit)
  self~menu~addPopup(210, "&Go")
  self~menu~addItem(211, "&Back", , onBack)
  self~menu~addItem(212, "&Reload", , onReload)
  self~menu~addItem(213, "&news-cy.com", , onMenuNews)
  self~menu~addItem(214, "&Google", "END", onMenuGoogle)
  self~menu~addPopup(220, "&Help", "END")
  self~menu~addItem(221, "&About", "END", onMenuAbout)
  self~menu~complete
  self~menu~attachTo(self)
  /* the first page is fetched once the dialog is up: it shows at once, and the
     focus that showPage sets is not taken back by the start of the dialog */
  self~newEdit(101)~setText(self~startUrl)
  self~start("goTo", self~startUrl)

/* ---- pages ---- */
::method goTo
  use strict arg target
  self~closeFields
  self~newEdit(101)~setText(target)
  self~newStatic(104)~setText("Loading " || target || " ...")
  if .WebUrl~hasScheme(target) then self~browser~navigate(target)
  else do
    if \.File~new(target)~exists then do
      current = self~browser~urlValue
      slash = lastpos("/", current)
      if slash > 0, current~pos("://") = 0 then target = left(current, slash) || target
    end
    self~browser~loadFile(target)
  end
  self~showPage(1)

::method showPage
  /* line: the line to choose, 0 for none, 1 for the first with a field when
     the page is a short one, as a search page is */
  use strict arg line = 0
  self~closeFields
  b = self~browser
  self~newEdit(101)~setText(b~urlValue)
  self~newStatic(104)~setText(b~title~changeStr("&", "&&") " (" || b~lastStatus~strip || ")")
  self~screen = b~screen
  page = self~newListBox(105)
  self~busy = 1
  page~deleteAll
  n = 0
  do text over self~screen["lines"]
    n = n + 1
    if n > 3000 then leave
    page~add(text~left(max(1, text~length)))
  end
  self~busy = 0
  self~applyPageBackground
  self~showLogs
  self~acts = .array~new
  self~labelActs
  links = 0
  do it over self~screen["items"]
    links = links + (it["kind"] == "LINK")
  end
  self~say_("Choose a line to use its fields, links and buttons." links "links on this page.")
  page~assignFocus
  if line = 1 then do
    entries = 0
    do it over self~screen["items"]
      if it["kind"] == "ENTRY" then do
        entries = entries + 1
        if entries = 1 then at = it["line"]
      end
    end
    if entries \= 1 | n > 60 then return
    line = at
  end
  if line > 0 & line <= n then do
    page~selectIndex(line)
    self~openLine(line)
  end

::method showLogs
  box = self~newListBox(111)
  box~deleteAll
  entries = self~browser~requestLog
  do i = entries~items to 1 by -1                  /* the newest first */
    box~add(left(entries[i], 220))
  end
  box = self~newListBox(112)
  box~deleteAll
  do list over .array~of(self~browser~notices, self~browser~alertsList, self~browser~jsLog)
    do entry over list
      box~add(left(entry, 220))
    end
  end

::method say_
  use strict arg text
  self~newStatic(107)~setText(text)

/* ---- one line of the page ---- */
::method onPageSelect
  if self~busy then return
  line = self~newListBox(105)~selectedIndex
  if line <= 0 then return
  self~keepFields
  self~openLine(line)

::method openLine
  /* fields where they stand, links and buttons below */
  use strict arg line
  self~closeFields
  acts = .array~new
  entries = 0
  choices = 0
  first = 0
  top = self~newListBox(105)~getFirstVisible
  do it over self~screen["items"]
    if it["line"] < line then iterate
    if it["line"] > line then leave
    el = it["element"]
    select
      when it["kind"] == "ENTRY" | it["kind"] == "SECRET" then do
        entries = entries + 1
        if entries > self~ENTRIES then iterate
        id = 400 + entries
        if it["kind"] == "SECRET" then id = 440 + entries
        c = self~newEdit(id)
        value = el~getAttributeValue("value")
        if el~tagNameValue == "textarea" then value = el~textContentValue
        self~place(c, it, line - top)
        c~setText(value)
        c~show
        self~open[id] = .array~of(el, value)
        if first = 0 then first = id
      end
      when it["kind"] == "CHOICE" then do
        choices = choices + 1
        if choices > self~CHOICES then iterate
        id = 420 + choices
        c = self~newComboBox(id)
        self~busy = 1
        c~deleteAll
        chosen = 1
        n = 0
        do opt over el~descendants
          if opt~tagNameValue \== "option" then iterate
          n = n + 1
          c~add(opt~textContentValue~space)
          if opt~hasAttributeValue("selected") then chosen = n
        end
        self~place(c, it, line - top)
        if n > 0 then c~selectIndex(chosen)
        c~show
        self~busy = 0
        self~open[id] = .array~of(el, "")
        if first = 0 then first = id
      end
      otherwise acts~append(it)
    end
  end
  self~acts = acts
  self~labelActs
  words = .array~new
  if entries > 0 then words~append("type in the field, Enter sends the form")
  if choices > 0 then words~append("the drop-down opens with Space")
  if acts~items = 1 then words~append("Enter or a double click follows it")
  if acts~items > 1 then words~append("choose one of the buttons above")
  if words~items = 0 then words~append("nothing to use on this line")
  self~say_("Line" line || ":" words~makeString("L", "; "))
  if first > 0 then self~focusControl(first)

::method place
  /* one cell is 8 by 16 pixels; the page's text begins 2 cells into the list */
  use strict arg control, item, row
  control~moveTo(16 + (1 + item["column"]) * 8, 116 + row * 16)
  control~resizeTo(max(6, item["width"]) * 8, 16)

::method keepFields
  /* what was typed goes to the page, and the page's scripts hear of it */
  changed = 0
  do id over self~open~allIndexes
    if id >= 420 & id < 440 then iterate
    pair = self~open[id]
    text = self~newEdit(id)~getText
    if text \== pair[2] then do
      self~browser~setControlValue(pair[1], text)
      changed = 1
      pair[2] = text
    end
  end
  if changed then self~redrawLines
  return changed

::method redrawLines
  /* the page's text again, without losing the place */
  page = self~newListBox(105)
  self~screen = self~browser~screen
  self~busy = 1
  lines = self~screen["lines"]
  do i = 1 to min(lines~items, page~items)
    if page~getText(i)~strip("T") \== lines[i] then page~modify(i, lines[i]~left(max(1, lines[i]~length)))
  end
  self~busy = 0

::method closeFields
  do id over self~open~allIndexes
    if id >= 420 & id < 440 then self~newComboBox(id)~hide
    else self~newEdit(id)~hide
  end
  self~open = .directory~new

::method labelActs
  do i = 1 to 10
    label = "-"
    if i <= self~acts~items then do
      it = self~acts[i]
      el = it["element"]
      label = el~textContentValue~space
      if label == "" then label = el~getAttributeValue("aria-label")
      if label == "" then label = el~getAttributeValue("value")
      if label == "" then label = it["kind"]~lower
      if it["kind"] \== "LINK" then label = "[" || label || "]"
    end
    self~newPushButton(200 + i)~setText(label~left(min(28, label~length))~changeStr("&", "&&"))
  end

::method act
  use strict arg n
  if n > self~acts~items then return
  self~keepFields
  it = self~acts[n]
  el = it["element"]
  line = self~newListBox(105)~selectedIndex
  if it["kind"] == "LINK" then do
    self~newStatic(104)~setText("Loading" self~acts[n]["element"]~getAttributeValue("href") "...")
    before = self~browser~documentNode
    self~browser~clickNode(el)
  end
  else do
    before = self~browser~documentNode
    c = .directory~new
    c["element"] = el
    c["tag"] = el~tagNameValue
    c["type"] = lower(el~getAttributeValue("type"))
    self~newStatic(104)~setText("Working ...")
    self~browser~activateControl(c)
  end
  self~settled(before, line)

::method settled
  /* a new page begins at its top; the same page stays where it was */
  use strict arg before, line
  if self~browser~documentNode~identityHash == before~identityHash then self~showPage(line)
  else self~showPage(1)

::method onPageLine
  if self~acts~items = 1 then self~act(1)
  else if self~acts~items > 1 then self~say_("There are" self~acts~items "links or buttons on this line: choose one below the page.")

::method onGo
  /* Enter comes here from any edit. In a field of the page it sends that
     field's form; only in the address line does it go to the address. */
  id = self~fieldWithFocus
  if id > 0 then do
    el = self~open[id][1]
    self~keepFields
    form = self~browser~formOf(el)
    if form~identityHash == .nil~identityHash then do
      self~say_("This field is in no form.")
      return
    end
    before = self~browser~documentNode
    line = self~newListBox(105)~selectedIndex
    self~newStatic(104)~setText("Sending ...")
    self~browser~submitForm(form)
    self~settled(before, line)
    return
  end
  target = strip(self~newEdit(101)~getText)
  if target \== "" then self~goTo(target)

::method fieldWithFocus
  focus = self~getFocus
  do id over self~open~allIndexes
    if id >= 420 & id < 440 then iterate
    if self~newEdit(id)~hwnd == focus then return id
  end
  return 0

::method choose
  use strict arg n
  id = 420 + n
  if self~busy | \self~open~hasIndex(id) then return
  self~keepFields
  wanted = self~newComboBox(id)~selected
  self~browser~chooseOption(self~open[id][1], wanted)
  self~redrawLines
  self~showLogs
::method onChoice1
  self~choose(1)
::method onChoice2
  self~choose(2)
::method onChoice3
  self~choose(3)

::method onAct1
  self~act(1)
::method onAct2
  self~act(2)
::method onAct3
  self~act(3)
::method onAct4
  self~act(4)
::method onAct5
  self~act(5)
::method onAct6
  self~act(6)
::method onAct7
  self~act(7)
::method onAct8
  self~act(8)
::method onAct9
  self~act(9)
::method onAct10
  self~act(10)

/* ---- the rest ---- */
::method onBack
  if self~browser~back then self~showPage(0)
::method onReload
  self~goTo(self~browser~urlValue)
::method switchTab
  use strict arg n
  self~tabs[self~currentTab] = self~browser~urlValue
  self~currentTab = n
  do i = 1 to 3
    label = "Tab" i
    if i = n then label = "[Tab" i || "]"
    self~newPushButton(300 + i)~setText(label)
  end
  self~goTo(self~tabs[n])
::method onTab1
  self~switchTab(1)
::method onTab2
  self~switchTab(2)
::method onTab3
  self~switchTab(3)
::method onMenuHome
  self~goTo("examples/panel-home.html")
::method onMenuNews
  self~goTo("https://www.news-cy.com/en/")
::method onMenuGoogle
  self~goTo("https://www.google.com")
::method onMenuAbout
  self~say_("A test application for the ooRexx browser. Architecture: Tom Dyer. Code: Muse and Claude.")
::method onMenuExit unguarded
  return self~ok
::method applyPageBackground
  signal on syntax name bgFailed
  rgb = self~browser~pageBackground
  if rgb~identityHash == .nil~identityHash then return
  colour = .Image~colorRef(rgb[1], rgb[2], rgb[3])
  /* page area only - dialog and controls keep their own colours */
  luminance = (rgb[1] * 299 + rgb[2] * 587 + rgb[3] * 114) % 1000
  if luminance > 140 then fg = 0
  else fg = 15
  self~setControlColor(105, colour, fg)
  return
  bgFailed:
    return
