/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesDialogs.cls: notNotes shown with ooDialog: the main window and a   */
/* document, sign-in, the journal and the small ones.  The designer and the   */
/* people are in NotNotesStudio.cls.  Plain UserDialogs made in the program.  */
/* One program, two layouts: a phone held upright (220 dialog units wide) and */
/* a desktop window (views at the left, the chosen document read below).     */
/* Everything shown comes from a NotNotesDesk (NotNotesSignIn.cls).           */

/* ---- the main window ------------------------------------------------------ */
::class NotNotesMainDialog public subclass UserDialog inherit NotNotesScreen
::method for class                   -- the window for this layout
  use strict arg desk
  if self~layout == "WIDE" then return .NotNotesWideDialog~new(desk)
  return self~new(desk)

::constant ID_NODE       100
::constant ID_VIEW       101
::constant ID_LIST       102
::constant ID_STATUS     103
::constant ID_NEW        104
::constant ID_OPEN       105
::constant ID_REPLICATE  106
::constant ID_ASK        107
::constant ID_SIGNOUT    108
::constant ID_GO         109
::constant ID_MORE       110
::constant ID_READ       111
::constant ID_VIEWS      112
::constant ID_PRINT      113
::constant ID_EXPORT     114
::constant ID_JOURNAL    115

::method init
  expose desk nodeId viewId rowIds findText condition asker wide again extra post said
  use strict arg desk
  findText = ""
  condition = ""
  again = ""
  post = .nil
  said = ""
  self~init:super
  self~noAutoDetection          -- the controls are filled in initDialog, not from attributes
  nodeId = desk~nodeIds[1]
  viewId = desk~viewIds(nodeId)[1]
  rowIds = .array~new
  asker = .NotNotesAsk~new(desk)
  wide = self~class~layout == "WIDE"
  if wide then self~create(6, 6, 470, 300, "notNotes:" desk~title, "CENTER")
  else do
    extra = self~class~highest(286, 400) - 286      -- the list gets what a phone's screen has over
    self~create(6, 6, 220, 286 + extra, "notNotes:" desk~title, "CENTER")
  end

/* "" when it just ended; else the title of the application to open next.    */
::attribute again get unguarded

::method defineDialog
  expose wide
  if wide then self~defineWide
  else self~definePhone
  self~connectButtonEvent(self~ID_GO, "CLICKED", onGo)
  self~connectComboBoxEvent(self~ID_NODE, "SELCHANGE", onNode)
  self~connectListViewEvent(self~ID_LIST, "ACTIVATE", onOpen)
  self~connectEditEvent(self~ID_ASK, "CHANGE", onFind)

::method definePhone private
  expose extra
  self~createStaticText(-1, 6, 9, 24, 10, , "Node")
  self~createComboBox(self~ID_NODE, 32, 6, 76, 70, "LIST")
  self~createPushButton(self~ID_SIGNOUT, 112, 5, 102, 16, , "Sign out", onSignOut)
  self~createStaticText(-1, 6, 29, 24, 10, , "View")
  self~createComboBox(self~ID_VIEW, 32, 26, 182, 110, "LIST")
  self~createStaticText(-1, 6, 49, 24, 10, , "Ask")
  self~createEdit(self~ID_ASK, 32, 46, 146, 14, "AUTOSCROLLH")
  self~createPushButton(self~ID_GO, 182, 45, 32, 16, "DEFAULT", "Go")
  self~createListView(self~ID_LIST, 6, 64, 208, 168 + extra, "REPORT SINGLESEL SHOWSELALWAYS")
  self~createStaticText(self~ID_STATUS, 6, 236 + extra, 208, 20, , "")
  self~createPushButton(self~ID_NEW, 6, 260 + extra, 49, 20, , "New", onNew)
  self~createPushButton(self~ID_OPEN, 59, 260 + extra, 49, 20, , "Open", onOpen)
  self~createPushButton(self~ID_REPLICATE, 112, 260 + extra, 49, 20, , "Replicate", onReplicate)
  self~createPushButton(self~ID_MORE, 165, 260 + extra, 49, 20, , "More...", onMore)
  self~connectComboBoxEvent(self~ID_VIEW, "SELCHANGE", onView)

::method defineWide private
  self~createStaticText(-1, 6, 9, 24, 10, , "Node")
  self~createComboBox(self~ID_NODE, 30, 6, 76, 70, "LIST")
  self~createStaticText(-1, 114, 9, 18, 10, , "Ask")
  self~createEdit(self~ID_ASK, 134, 6, 188, 14, "AUTOSCROLLH")
  self~createPushButton(self~ID_GO, 326, 5, 28, 16, "DEFAULT", "Go")
  self~createPushButton(self~ID_SIGNOUT, 362, 5, 102, 16, , "Sign out", onSignOut)
  self~createListBox(self~ID_VIEWS, 6, 26, 122, 226, "NOTIFY")
  self~createListView(self~ID_LIST, 134, 26, 330, 128, "REPORT SINGLESEL SHOWSELALWAYS")
  self~createEdit(self~ID_READ, 134, 158, 330, 94, "MULTILINE READONLY VSCROLL")
  self~createStaticText(self~ID_STATUS, 6, 258, 458, 10, , "")
  self~createPushButton(self~ID_NEW, 6, 274, 54, 20, , "New", onNew)
  self~createPushButton(self~ID_OPEN, 64, 274, 54, 20, , "Open", onOpen)
  self~createPushButton(self~ID_PRINT, 122, 274, 54, 20, , "Print", onPrint)
  self~createPushButton(self~ID_EXPORT, 180, 274, 62, 20, , "Spreadsheet", onExport)
  self~createPushButton(self~ID_REPLICATE, 246, 274, 54, 20, , "Replicate", onReplicate)
  self~createPushButton(self~ID_JOURNAL, 304, 274, 54, 20, , "Journal", onJournal)
  self~createPushButton(self~ID_MORE, 352 + 10, 274, 48, 20, , "More...", onMore)
  self~createPushButton(IDCANCEL, 414, 274, 50, 20, , "Close")
  self~connectListBoxEvent(self~ID_VIEWS, "SELCHANGE", onView)
  self~connectListViewEvent(self~ID_LIST, "SELECTCHANGED", onRow)

::method initDialog
  expose desk
  self~newListView(self~ID_LIST)~addExtendedStyle("FULLROWSELECT GRIDLINES")
  self~fillCombo(self~ID_NODE, desk~nodeIds)
  self~showPerson
  self~showViews
  self~showView
  self~status(self~countText)
  self~startPost

/* ---- sending to the office by itself --------------------------------------- */
::method startPost unguarded
  expose desk nodeId post
  self~stopPost
  address = desk~office
  if address == "" | \desk~may("EDITOR") | .NotNotesWires~best == .nil then return
  post = .NotNotesWires~classNamed("NOTNOTESPOST")~new(desk, nodeId, address)
  post~start
  self~watchPost(post)
::method stopPost unguarded
  expose post
  if post \== .nil then post~stop
  post = .nil
::method leaving unguarded
  self~stopPost
/* Every few seconds: how much is not sent yet, and what came.                */
::method watchPost unguarded
  expose desk post said
  use strict arg mine
  reply
  signal on syntax name over                   -- the window closed just now
  shown = ""
  do while post == mine
    call SysSleep 2
    if post \== mine then leave
    if desk~who == .nil then leave
    count = mine~news
    if count > 0 then do
      if self~chosenRow(self~ID_LIST) < 1 then self~showView
      said = count "new from the office."
      if count = 1 then said = "1 new from the office."
    end
    fights = mine~conflicts
    if fights~items > 0 then said = fights~items "changed here and at the office: press Replicate."
    text = self~withPost(said)
    if text == shown then iterate
    shown = text
    self~newStatic(self~ID_STATUS)~setText(text)
  end
over:
::method withPost private unguarded
  expose post wide
  use strict arg text
  if post == .nil then return text
  if wide then return text " " post~state
  return text || .endOfLine || post~state

/* The names of the views, the one shown chosen.                              */
::method showViews unguarded
  expose desk nodeId viewId wide
  ids = desk~viewIds(nodeId)
  if \ids~hasItem(viewId) then viewId = ids[1]
  names = .array~new
  do id over ids
    names~append(self~said(id))
  end
  if \wide then self~fillCombo(self~ID_VIEW, names, self~said(viewId))
  else do
    box = self~newListBox(self~ID_VIEWS)
    box~deleteAll
    do name over names
      box~add(name)
    end
    box~selectIndex(ids~index(viewId))
  end

/* The buttons say who is signed in and leave out what would be refused.      */
::method showPerson unguarded
  expose desk
  person = desk~who
  if person == .nil then return
  self~newPushButton(self~ID_SIGNOUT)~setText("Sign out" person~id)
  editor = desk~may("EDITOR")
  do id over .array~of(self~ID_NEW, self~ID_REPLICATE)
    if editor then self~newPushButton(id)~enable
    else self~newPushButton(id)~disable
  end

/* Sign out: nothing of a document stays on the screen; then sign in or close.*/
::method onSignOut unguarded
  expose desk
  self~stopPost
  desk~signOut
  self~signInAgain

::method signInAgain unguarded
  expose desk rowIds wide asker
  asker~forget
  self~newListView(self~ID_LIST)~deleteAll
  if wide then self~newEdit(self~ID_READ)~setText("")
  rowIds = .array~new
  self~clearAsk                 -- the next person starts with the whole view
  self~newStatic(self~ID_STATUS)~setText("Not signed in.")
  sign = .NotNotesSignInDialog~new(desk)
  sign~execute("SHOWTOP")
  if desk~who == .nil then do
    self~ok
    return .false
  end
  self~showPerson
  self~showView
  self~status(self~countText)
  self~startPost
  return .true

/* .true when the last guarded call was done; else the person is told why.    */
::method done unguarded
  expose desk
  if desk~code == "OK" then return .true
  if desk~code == "AUTHENTICATION_REQUIRED" then self~signInAgain
  else self~status(desk~reason)
  return .false

/* Fill the list from the view: its columns, then its rows.                   */
::method showView unguarded
  expose desk nodeId viewId rowIds findText condition wide total shares
  names = desk~viewColumns(nodeId, viewId)
  room = 203
  if wide then room = self~listRoom
  rowIds = .array~new
  cells = .array~new
  total = ""
  sum = 0
  numeric digits 20
  at = desk~viewTotalColumn(viewId)
  do row over desk~viewRows(nodeId, viewId, findText, condition)
    cells~append(row~cells)
    rowIds~append(row~documentId)
    if at > 0 then if row~cells[at]~datatype("N") then sum += row~cells[at]
  end
  if at > 0 & rowIds~items > 0 then total = names[at] "in all:" sum
  shares = self~widthsFor(names, cells, room)
  columns = .array~new
  do column = 1 to names~items
    columns~append(.array~of(names[column], shares[column]))
  end
  /* before the rows: who clicks one while the list is being filled keeps     */
  /* what onRow writes there                                                  */
  if wide then self~newEdit(self~ID_READ)~setText("")
  self~fillList(self~ID_LIST, columns, cells)

::method countText unguarded
  expose nodeId rowIds findText condition total
  text = rowIds~items "documents on" nodeId
  if rowIds~items = 1 then text = "1 document on" nodeId
  if condition \== "" then text = text "where" condition
  if findText~strip \== "" then text = text "with" findText~strip
  if total \== "" then text = text || "." total
  return text

::method status unguarded
  expose said
  use strict arg text
  said = text
  self~newStatic(self~ID_STATUS)~setText(self~withPost(text))
  notNotesLogger()~info(text)

/* Desktop: the chosen document, to read.                                     */
::method onRow unguarded
  expose desk nodeId rowIds
  at = self~chosenRow(self~ID_LIST)
  if at < 1 | at > rowIds~items then return
  edit = desk~beginEdit(nodeId, rowIds[at])
  if edit == .nil then return
  text = ""
  do entry over edit~entries
    if entry~value == "" then iterate
    text = text || entry~label || ":" entry~shown || .endOfLine
  end
  if edit~approvalName \== "" then text = text || edit~approvalText || .endOfLine
  self~newEdit(self~ID_READ)~setText(text || edit~revisionText)

/* The Ask box, while it is typed in: rows with a cell that holds the text.   */
/* Words that match nothing leave the list alone: they may be a question.     */
::method onFind unguarded
  expose desk nodeId viewId findText condition
  typed = self~newEdit(self~ID_ASK)~getText~strip
  if typed == findText then return
  if typed \== "" then if desk~viewRows(nodeId, viewId, typed, condition)~items = 0 then do
    self~newStatic(self~ID_STATUS)~setText("Press Go to ask that.")
    if findText == "" then return
    typed = ""
  end
  findText = typed
  self~showView
  if self~done then self~newStatic(self~ID_STATUS)~setText(self~countText)

/* Go: what the box says goes to the Intention Service.                       */
::method onGo unguarded
  expose asker nodeId
  text = self~newEdit(self~ID_ASK)~getText~strip
  if text == "" then do
    self~status(asker~help)
    return
  end
  self~follow(asker~say(nodeId, text))

::method follow unguarded           -- do what an answer says; ask on while it asks
  expose desk asker nodeId viewId findText condition
  use strict arg answer
  if desk~code == "AUTHENTICATION_REQUIRED" then do
    self~signInAgain
    return
  end
  do while answer~kind == "ASK"
    ask = .NotNotesQuestionDialog~new(answer~text, answer~choices)
    ask~execute("SHOWTOP")
    if ask~answer == "" then do
      asker~forget
      self~status("Nothing was done.")
      return
    end
    answer = asker~say(nodeId, ask~answer)
  end
  if answer~kind \== "SAY" then self~newEdit(self~ID_ASK)~setText("")
  select case answer~kind
    when "VIEW" then do
      viewId = answer~value("viewId")
      condition = answer~value("condition")
      findText = answer~value("filter")
      self~showViews
      self~showView
      if self~done then self~status(self~countText)
    end
    when "OPEN" then do
      edit = desk~beginEdit(nodeId, answer~value("documentId"))
      if self~done then self~edit(edit)
    end
    when "NEW" then do
      edit = desk~beginEdit(nodeId, "", answer~value("definitionId"))
      if self~done then self~edit(edit)
    end
    when "JOURNAL" then self~showJournal(answer~value("documentId"))
    when "FILE" then do
      self~status(answer~text)
      call sendOn answer~value("file"), "Send the file"
    end
    when "SAVED", "REPLICATED" then do
      self~showView
      self~status(answer~text)
    end
    otherwise do
      if answer~text~pos(.endOfLine) > 0 | answer~text~length > 90 then self~tell(answer~text)
      else self~status(answer~text)
    end
  end

::method clearAsk unguarded
  expose findText condition
  findText = ""
  condition = ""
  self~newEdit(self~ID_ASK)~setText("")

::method onNode unguarded
  expose nodeId
  chosen = self~newComboBox(self~ID_NODE)~selected
  if chosen == "" then return
  nodeId = chosen
  self~showView
  if self~done then self~status(self~countText)

::method onView unguarded
  expose desk nodeId viewId wide
  if wide then at = self~newListBox(self~ID_VIEWS)~selectedIndex
  else at = self~newComboBox(self~ID_VIEW)~selectedIndex
  if at < 1 then return
  viewId = desk~viewIds(nodeId)[at]
  self~clearAsk
  self~showView
  if self~done then self~status(self~countText)

/* New: the kind of document this view lists, or the person is asked.         */
::method onNew unguarded
  expose desk nodeId viewId
  identity = desk~composeFor(viewId)
  if identity == "" then do
    names = .array~new
    do id over desk~definitionIds
      names~append(self~said(id))
    end
    if names~items = 1 then name = names[1]
    else name = self~pick("New document", names)
    if name == "" then return
    identity = name || "/1"
  end
  edit = desk~beginEdit(nodeId, "", identity)
  if self~done then self~edit(edit)

/* Scan, and there it is: the outlet or the appliance with this barcode.     */
/* When nothing has it: a new one, and the code is in it.                    */
::method onScan unguarded
  expose desk nodeId
  code = self~askForCode
  if code == "" then return
  rows = desk~findCoded(nodeId, code)
  if \self~done then return
  if rows~items = 0 then do
    self~status("No form here has a barcode.")
    return
  end
  isNew = rows[1]~documentId == ""
  if isNew & \desk~may("EDITOR") then do
    self~status("Nothing has the barcode" code || ".")
    return
  end
  row = rows[1]
  if rows~items > 1 then do
    names = .array~new
    do one over rows
      if isNew then names~append(one~cells[2])
      else names~append(one~cells[2] || ":" one~cells[1])
    end
    title = "More than one has" code
    if isNew then title = code "is new. What is it?"
    wanted = self~pick(title, names)
    if wanted == "" then return
    row = rows[names~index(wanted)]
  end
  if isNew then edit = desk~beginEdit(nodeId, "", row~cells[2] || "/1")
  else edit = desk~beginEdit(nodeId, row~documentId)
  if \self~done then return
  if isNew then do entry over edit~entries
    if entry~kind \== "CODE" then iterate
    entry~value = code
    leave
  end
  self~edit(edit)

/* The chosen document's id, or "" when none is: then the person is told.    */
::method chosen unguarded
  expose rowIds
  at = self~chosenRow(self~ID_LIST)
  if at >= 1 & at <= rowIds~items then return rowIds[at]
  self~status("Choose a document first.")
  return ""

::method onOpen unguarded
  expose desk nodeId
  documentId = self~chosen
  if documentId == "" then return
  edit = desk~beginEdit(nodeId, documentId)
  if self~done then self~edit(edit)

::method edit unguarded
  expose desk
  use strict arg edit
  saved = .nil
  many = 0
  do forever
    dialog = .NotNotesDocumentDialog~new(desk, edit)
    ended = dialog~execute("SHOWTOP")
    if dialog~saved \== .nil then do
      saved = dialog~saved
      many += 1
    end
    if \dialog~another | saved == .nil then leave
    /* Save, next: another of the same kind, as far as it can be known        */
    next = desk~beginEdit(edit~nodeId, "", edit~definitionIdentity)
    if desk~code \== "OK" then leave
    if \.NotNotesSeries~next(edit, next) then do
      self~tell("That was the last one.")
      leave
    end
    edit = next
  end
  if ended \= 1 & saved == .nil then return
  self~showView
  if saved == .nil then self~status("Nothing was changed.")
  else if many > 1 then self~status(many "documents were saved.")
  else self~status("Saved" saved~documentId "revision" saved~revision)

::method onPrint unguarded
  expose desk nodeId
  documentId = self~chosen
  if documentId == "" then return
  file = desk~print(nodeId, documentId)
  if self~done then do
    self~status("Written:" file)
    call sendOn file, "Send the report"
  end

::method onExport unguarded
  expose desk nodeId viewId findText condition
  file = desk~export(nodeId, viewId, findText, condition, "XLSX")
  if self~done then do
    self~status("Written:" file)
    call sendOn file, "Send the table"
  end

::method onJournal unguarded
  self~showJournal("")
::method showJournal unguarded
  expose desk
  use strict arg documentId
  dialog = .NotNotesJournalDialog~new(desk, documentId)
  dialog~execute("SHOWTOP")

/* What has no button of its own.                                             */
::method onMore unguarded
  expose desk again wide
  offered = .array~new
  offered~append("Scan a barcode")
  if \wide then offered~appendAll(.array~of("Print the document", "Spreadsheet of this view", "Journal"))
  if desk~may("DESIGNER") then offered~append("Design: forms, views, rules")
  if desk~may("EDITOR") | desk~may("ADMIN") then offered~append("Other devices")
  if desk~may("ADMIN") then offered~append("People")
  offered~append("My password")
  offered~append("Another application")
  offered~append("What notNotes is made of")
  if \wide then offered~append("Close notNotes")
  wanted = self~pick("More", offered)
  if desk~who == .nil then return          -- signed out while this was open
  select case wanted
    when "Scan a barcode" then self~onScan
    when "Print the document" then self~onPrint
    when "Spreadsheet of this view" then self~onExport
    when "Journal" then self~onJournal
    when "Design: forms, views, rules" then do
      if desk~design == .nil then do         -- the session is over, or the role was taken away
        self~done
        return
      end
      dialog = .NotNotesDesignDialog~new(desk)
      dialog~execute("SHOWTOP")
      if dialog~taken then do
        self~clearAsk
        self~showViews
        self~showView
        self~status("The design was changed; it is now revision" desk~design~revision || ".")
      end
    end
    when "Other devices" then self~onDevices
    when "People" then do
      dialog = .NotNotesPeopleDialog~new(desk)
      dialog~execute("SHOWTOP")
      if desk~who == .nil then self~signInAgain
      else self~showPerson
    end
    when "My password" then do
      dialog = .NotNotesMyPasswordDialog~new(desk)
      if dialog~execute("SHOWTOP") = 1 then self~status("Your password was changed.")
    end
    when "Another application" then do
      again = "*"
      self~ok
    end
    when "What notNotes is made of" then self~tell(self~class~madeOf)
    when "Close notNotes" then self~ok
    otherwise nop
  end

::method madeOf class
  text = "notNotes 0.1-dev19. Architecture: Tom Dyer." || .endOfLine
  do line over .array~of("Documents, views, replication: alchemy_notnotes (ChatGPT)", "Sign-in and roles: IdentityDirectory, RFAuthentication, RFApplication (ChatGPT)", "Rules: oorexx_business_rules, FEEL profile (ChatGPT)", "The Ask line: oorexx_intention_service (ChatGPT)", "PDF and spreadsheets: Mini NotNotes' oorexx_pdf and spreadsheet classes (ChatGPT)", "Hashes: oorexx_crypto (ChatGPT). Log: oorexx_logging", "Screens, designs, journal: notnotes_oodialog (Claude)", "Shown by ooDialog on ooRexx" .rexxinfo~version "(" || .rexxinfo~platform || ")")
    text = text || .endOfLine || line
  end
  return text

/* Replicate this node with every other node, both ways.                      */
::method onReplicate unguarded
  expose desk nodeId
  lines = .array~new
  conflicts = .array~new
  pair = .nil                   -- the first conflict: its document and the two nodes
  reports = desk~replicateAll(nodeId)
  if \self~done then return
  do report over reports
    lines~append(report~summary)
    do documentId over report~conflicts
      conflicts~append(documentId)
      if pair == .nil then pair = .array~of(documentId, report~firstId, report~secondId)
    end
  end
  self~showView
  self~status(lines~makeString("L", "; "))
  if conflicts~items > 0 then self~settle(conflicts, pair)

/* What was changed on both sides: compare the first, and keep one.           */
::method settle unguarded
  expose desk nodeId
  use strict arg conflicts, pair
  text = "Changed on both nodes since they last agreed. Neither copy was overwritten:" || .endOfLine
  do documentId over conflicts
    text = text || .endOfLine || documentId
  end
  text = text || .endOfLine || .endOfLine || "Compare the two copies of" pair[1] || "?"
  answer = MessageDialog(text, self~hwnd, "notNotes: conflict", "YESNO", "WARNING")
  if answer \= 6 then return                    -- 6: Yes
  do documentId over conflicts
    compare = .NotNotesCompareDialog~new(desk, documentId, pair[2], pair[3])
    if compare~execute("SHOWTOP") \= 1 then leave
    if compare~kept == "" then leave
    other = pair[2]
    if compare~kept == other then other = pair[3]
    settled = desk~settle(documentId, compare~kept, other)
    if \self~done then return
    self~showView
    self~status("Settled" documentId || ": the one of" compare~kept "was kept, as revision" settled~revision || ".")
  end

/* A copy given to another device, or one of its copies taken.                */
::method onDevices unguarded
  expose desk nodeId
  office = desk~office
  dialog = .NotNotesDevicesDialog~new(desk, nodeId)
  dialog~execute("SHOWTOP")
  if desk~office \== office then self~startPost
  taken = dialog~taken
  if taken == .nil then return
  self~showViews
  self~showView
  self~status(taken~summary)
  if taken~conflicts~items > 0 then self~settle(taken~conflicts, .array~of(taken~conflicts[1], taken~firstId, taken~secondId))

::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the same window on a desktop, which can be made larger -------------- */
/* The list and the reading pane take the room; the rest keeps its size.     */
::class NotNotesWideDialog public subclass NotNotesMainDialog inherit ResizingAdmin
::method defineSizing
  left   = .array~of("STATIONARY", "LEFT")
  top    = .array~of("STATIONARY", "TOP")
  right  = .array~of("STATIONARY", "RIGHT")
  bottom = .array~of("STATIONARY", "BOTTOM")
  ownWidth  = .array~of("MYLEFT", "LEFT")
  ownHeight = .array~of("MYTOP", "TOP")
  do id over .array~of(self~ID_NODE)
    self~controlSizing(id, left, top, ownWidth, ownHeight)
  end
  self~controlSizing(self~ID_ASK, left, top, right, ownHeight)
  do id over .array~of(self~ID_GO, self~ID_SIGNOUT)
    self~controlSizing(id, right, top, ownWidth, ownHeight)
  end
  self~controlSizing(self~ID_VIEWS, left, top, ownWidth, bottom)
  self~controlSizing(self~ID_LIST, left, top, right, .array~of("PROPORTIONAL", "BOTTOM"))
  self~controlSizing(self~ID_READ, left, .array~of("STATIONARY", "BOTTOM", self~ID_LIST), right, bottom)
  self~controlSizing(self~ID_STATUS, left, bottom, right, ownHeight)
  do id over .array~of(self~ID_NEW, self~ID_OPEN, self~ID_PRINT, self~ID_EXPORT, self~ID_REPLICATE, self~ID_JOURNAL, self~ID_MORE)
    self~controlSizing(id, left, bottom, ownWidth, ownHeight)
  end
  self~controlSizing(IDCANCEL, right, bottom, ownWidth, ownHeight)
  self~wantSizeEnded(onSized)
  return 0
/* How wide the columns may be together, in dialog units.                     */
::method listRoom unguarded
  expose firstWidth
  rect = self~newListView(self~ID_LIST)~windowRect
  width = rect~right - rect~left
  if \var("FIRSTWIDTH") then firstWidth = width
  if firstWidth < 1 then return 318
  return trunc(318 * width / firstWidth)
/* Only the columns get another width.  The list is not filled again: that    */
/* took away a row somebody chose meanwhile (found in 0.1-dev13; the event    */
/* also comes once when the window opens).                                    */
::method onSized unguarded
  self~fitColumns
  return 0
::method fitColumns unguarded
  expose shares
  list = self~newListView(self~ID_LIST)
  count = list~getColumnCount
  if count < 1 then return
  rect = list~windowRect
  if \var("SHARES") then return
  if shares~items \= count then return
  all = 0
  do share over shares
    all += share
  end
  do column = 0 to count - 1
    list~setColumnWidthPx(column, trunc((rect~right - rect~left) * 0.97 * shares[column + 1] / all))
  end
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2027-01-01"

/* ---- one document: a place for every field of its form ------------------- */
/* Short fields stand two side by side; a form too tall for the window has    */
/* pages.                                                                     */
::class NotNotesDocumentDialog public subclass UserDialog inherit NotNotesScreen

::constant ID_INFO       900
::constant ID_APPROVAL   901
::constant ID_APPROVE    902
::constant ID_REJECT     903
::constant ID_MORE       904
::constant ID_PAGE       905
::constant ID_NEXT       906
::constant FIRST_FIELD   1000
::constant FIRST_LABEL   2000
::constant FIRST_FILE    3000
::constant ROW_HEIGHT    28
::constant LONG_HEIGHT   58
::constant LOWER         86           -- what stands under the fields

::method init
  expose desk edit saved decision places pages page another
  use strict arg desk, edit
  decision = ""
  another = .false
  self~init:super
  self~noAutoDetection          -- the controls are filled in initDialog, not from attributes
  saved = .nil
  page = 1
  /* where each field stands: page, x, y, width, height */
  places = .array~new
  pages = 1
  y = 6
  tallest = 0
  /* one page when the screen has room for it, else pages                     */
  if self~class~layout == "WIDE" then room = 230
  else room = self~class~highest(282, 400) - self~LOWER
  left = .true                  -- the next short field starts a row
  number = 0
  do entry over edit~entries
    number += 1
    if edit~isNew & entry~kind == "PERSON" & entry~value == "" then entry~value = desk~who~id
    short = .array~of("NUMBER", "READING", "DATE", "YESNO", "CHOICE", "COMPUTED", "FILE", "TIME", "CODE")~hasItem(entry~kind)
    height = self~ROW_HEIGHT
    if entry~kind == "LONG" then height = self~LONG_HEIGHT
    if short & \left then do
      places~append(.array~of(pages, 112, y - self~ROW_HEIGHT, 102, height))
      left = .true
      iterate
    end
    if y + height > room + 6 then do
      pages += 1
      y = 6
    end
    /* a short field alone in its row takes the whole of it */
    beside = .false
    if short & number < edit~entries~items then beside = .array~of("NUMBER", "READING", "DATE", "YESNO", "CHOICE", "COMPUTED", "FILE", "TIME", "CODE")~hasItem(edit~entries[number + 1]~kind)
    if beside then width = 102
    else width = 208
    places~append(.array~of(pages, 6, y, width, height))
    left = \beside
    y += height
    tallest = max(tallest, y)
  end
  bottom = tallest + 24
  if edit~approvalName \== "" then bottom += 20
  title = self~said(edit~title)
  if edit~isNew then title = "New" title
  self~create(6, 6, 220, bottom + 26, title, "CENTER")

::attribute saved get unguarded
::attribute another get unguarded    -- .true: it was saved by Save, next

::method controlId unguarded
  use strict arg number
  return self~FIRST_FIELD + number

::method label private              -- * for a field that must be filled in; how a date is written
  use strict arg entry
  text = entry~label
  if entry~kind == "DATE" & \self~isDateBox(entry) then text = text "(2026-12-31)"
  if entry~required then text = text "*"
  return text

::method defineDialog
  expose desk edit places pages
  editor = desk~may("EDITOR")
  number = 0
  bottom = 0
  do entry over edit~entries
    number += 1
    parse value places[number]~makeString("L", " ") with . x y width height
    self~createStaticText(self~FIRST_LABEL + number, x, y, width, 9, , self~label(entry))
    id = self~controlId(number)
    style = "AUTOSCROLLH"
    if \editor then style = "READONLY"
    select
      when entry~kind == "FIXED" | entry~kind == "COMPUTED" then self~createEdit(id, x, y + 10, width, 14, "READONLY")
      when entry~kind == "FILE" then do
        self~createEdit(id, x, y + 10, width - 36, 14, "AUTOSCROLLH READONLY")
        if editor | entry~value \== "" then self~createPushButton(self~FIRST_FILE + number, x + width - 33, y + 10, 33, 14, , "File...", onFile)
      end
      when entry~kind == "TIME" | entry~kind == "CODE" then do
        room = width
        if editor then do
          room = width - 36
          word = "Now"
          if entry~kind == "CODE" then word = "Scan"
          self~createPushButton(self~FIRST_FILE + number, x + width - 33, y + 10, 33, 14, , word, onMoment)
        end
        self~createEdit(id, x, y + 10, room, 14, style)
      end
      when entry~kind == "LONG" then do
        style = "MULTILINE VSCROLL WANTRETURN"
        if \editor then style = "MULTILINE VSCROLL READONLY"
        self~createEdit(id, x, y + 10, width, height - 14, style)
      end
      when entry~choices~items > 0 | entry~kind == "REFERENCE" then self~createComboBox(id, x, y + 10, width, 90, "LIST")
      when self~isDateBox(entry) then self~createDateTimePicker(id, x, y + 10, width, 14, "SHORT SHOWNONE")
      when entry~kind == "NUMBER" | entry~kind == "READING" then do
        self~createEdit(id, x, y + 10, width, 14, style)
        self~connectEditEvent(id, "LOSTFOCUS", onLeave)
      end
      otherwise self~createEdit(id, x, y + 10, width, 14, style)
    end
    bottom = max(bottom, y + height)
  end
  self~createStaticText(self~ID_INFO, 6, bottom + 2, 150, 18, , edit~revisionText)
  if pages > 1 then self~createPushButton(self~ID_PAGE, 160, bottom, 54, 16, , "Next page", onPage)
  y = bottom + 22
  if edit~approvalName \== "" then do
    self~createStaticText(self~ID_APPROVAL, 6, y - 2, 208, 20, , edit~approvalText)
    y += 20
  end
  if edit~isNew then do
    if editor then self~createPushButton(IDOK, 59, y, 74, 20, "DEFAULT", "Save")
    self~createPushButton(IDCANCEL, 140, y, 74, 20, , "Cancel")
    if editor then self~createPushButton(self~ID_NEXT, 6, y, 49, 20, , "Save, next", onNext)
    return
  end
  x = 6
  if edit~approvalOpen then if desk~may("APPROVER") then do
    self~createPushButton(self~ID_APPROVE, x, y, 42, 20, , "Approve", onApprove)
    self~createPushButton(self~ID_REJECT, x + 45, y, 38, 20, , "Reject", onReject)
    x += 86
  end
  self~createPushButton(self~ID_MORE, 214 - 124, y, 40, 20, , "More...", onMore)
  if editor then self~createPushButton(IDOK, 214 - 81, y, 38, 20, "DEFAULT", "Save")
  self~createPushButton(IDCANCEL, 214 - 40, y, 40, 20, , "Cancel")

::method initDialog
  expose desk edit
  editor = desk~may("EDITOR")
  number = 0
  do entry over edit~entries
    number += 1
    if self~isBox(entry) then do
      box = self~newComboBox(self~controlId(number))
      box~add("(none)")
      at = 1
      count = 1
      do choice over entry~choices
        box~add(choice~label)
        count += 1
        if choice~documentId == entry~value then at = count
      end
      box~selectIndex(at)
      if \editor then box~disable
    end
    else if self~isDateBox(entry) then do
      box = self~newDateTimePicker(self~controlId(number))
      box~setFormat("yyyy-MM-dd")
      if entry~value == "" then box~setDateTime(.nil)
      else box~setDateTime(.DateTime~fromIsoDate(entry~value~strip || "T00:00:00.000000"))
    end
    else self~newEdit(self~controlId(number))~setText(entry~shown)
  end
  self~showPage

/* A date box, with a tick when there is a date.  A date that cannot be read  */
/* as one is left to be seen and mended as text.                              */
::method isDateBox private unguarded
  expose desk
  use strict arg entry
  if entry~kind \== "DATE" | \desk~may("EDITOR") then return .false
  return entry~value == "" | .NotNotesRuleBook~days(entry~value) \== ""

::method isBox private unguarded
  use strict arg entry
  if entry~kind == "FIXED" | entry~kind == "COMPUTED" then return .false
  return entry~choices~items > 0 | entry~kind == "REFERENCE"

::method showPage unguarded
  expose places pages page desk edit
  if pages = 1 then return
  do number = 1 to places~items
    ids = .array~of(self~FIRST_LABEL + number, self~controlId(number))
    if edit~entries[number]~kind == "FILE" then if desk~may("EDITOR") | edit~entries[number]~value \== "" then ids~append(self~FIRST_FILE + number)
    if edit~entries[number]~kind == "TIME" | edit~entries[number]~kind == "CODE" then if desk~may("EDITOR") then ids~append(self~FIRST_FILE + number)
    do id over ids
      if places[number][1] = page then self~showControl(id)
      else self~hideControl(id)
    end
  end
  if page < pages then self~newPushButton(self~ID_PAGE)~setText("Next page")
  else self~newPushButton(self~ID_PAGE)~setText("First page")
::method onPage unguarded
  expose pages page
  page = page // pages + 1
  self~showPage

/* Now, and Scan.                                                            */
::method onMoment unguarded
  expose edit
  use arg information
  number = .DlgUtil~loWord(information) - self~FIRST_FILE
  if edit~entries[number]~kind == "TIME" then text = .DateTime~new~isoDate~left(16)~translate(" ", "T")
  else text = self~askForCode("Hold the barcode of" edit~entries[number]~label "in the frame")
  if text \== "" then self~newEdit(self~controlId(number))~setText(text)
/* The button of a field that has a file.                                     */
::method onFile unguarded
  expose desk edit
  use arg information
  number = .DlgUtil~loWord(information) - self~FIRST_FILE
  entry = edit~entries[number]
  editor = desk~may("EDITOR")
  offered = .array~new
  if entry~value \== "" & \entry~changed then do       -- what is saved, not what was just chosen
    if .NotNotesPicture~kind(entry~shown) \== "" then offered~append("Look at it")
    if self~opener \== .nil & .NotNotesAttachment~opens(entry~shown) then offered~append("Open it")
    offered~append("Save a copy")
  end
  if editor then do
    if entry~value == "" then offered~append("Choose a file")
    else do
      offered~append("Choose another file")
      offered~append("Take it out")
    end
  end
  if offered~items = 1 then wanted = offered[1]
  else wanted = self~pick(entry~label, offered)
  select case wanted
    when "Look at it", "Open it", "Save a copy" then do
      file = desk~takeFile(edit~nodeId, edit~documentId, entry~name)
      if file == "" then self~tell(desk~reason)
      else if wanted == "Look at it" then do
        self~look(file, entry~shown)
        call SysFileDelete file                     -- the copy was only made to be shown
      end
      else if wanted == "Save a copy" then self~tell("Written:" file)
      else if \self~opener~open(file) then self~tell("No program here opens it. It was written:" file)
    end
    when "Choose a file", "Choose another file" then do
      file = self~askForFile
      if file == "" then return
      value = .NotNotesAttachment~read(file)
      if value~left(1) == " " then do
        self~tell(value~strip)
        return
      end
      entry~value = value
    end
    when "Take it out" then entry~value = ""
    otherwise return
  end
  self~newEdit(self~controlId(number))~setText(entry~shown)

::method look private unguarded
  use strict arg file, name
  stream = .stream~new(file)
  stream~open("read")
  bytes = stream~charIn(1, stream~chars)
  stream~close
  if .NotNotesPicture~kind(name) == "PICTURE" & .NotNotesPicture~sizeOf(bytes) == "" then
    self~tell("This is not a picture, whatever its name says:" name)
  else .NotNotesPictureDialog~new(file, name, bytes)~execute("SHOWTOP")

/* Ten breakers in a row: saved, and the next one is there.                   */
::method onNext unguarded
  expose another
  another = .true
  self~ok

/* Approve and Reject save the document with the decision.                    */
::method onApprove unguarded
  expose decision
  decision = "APPROVED"
  self~ok

::method onReject unguarded
  expose decision
  decision = "REJECTED"
  self~ok

::method onMore unguarded
  expose desk edit saved
  offered = .array~of("Journal of this document", "What the rules say", "Print")
  if edit~approvalOpen then if desk~may("EDITOR") then offered~append("Ask somebody to approve")
  wanted = self~pick("More", offered)
  select case wanted
    when "Journal of this document" then .NotNotesJournalDialog~new(desk, edit~documentId)~execute("SHOWTOP")
    when "What the rules say" then .NotNotesWhyDialog~new(desk, edit~nodeId, edit~documentId)~execute("SHOWTOP")
    when "Print" then do
      file = desk~print(edit~nodeId, edit~documentId)
      if file == "" then self~tell(desk~reason)
      else if \sendOn(file, "Send the report") then self~tell("Written:" file)
    end
    when "Ask somebody to approve" then do
      names = .array~new
      do person over desk~people
        if person~roles~hasItem("APPROVER") then names~append(person~id "-" person~name)
      end
      who = self~pick("Who should decide?", names)
      if who == "" then return
      saved = desk~refer(edit~nodeId, edit~documentId, who~word(1), "asked by" desk~who~name)
      if saved == .nil then do
        self~tell(desk~reason)
        return
      end
      self~tell(who~word(1) "was asked to decide.")
      self~cancel
    end
    otherwise nop
  end

/* A number was filled in: what the rules work out from it is shown at once.  */
::method onLeave unguarded
  expose desk edit
  signal on syntax name closed                          -- the window may be on its way out
  self~gather
  found = desk~workOut(edit)
  number = 0
  do entry over edit~entries
    number += 1
    if entry~kind \== "COMPUTED" then iterate
    if \found~hasIndex(entry~name) then iterate
    if found[entry~name] \== entry~value then self~newEdit(self~controlId(number))~setText(found[entry~name])
    entry~value = found[entry~name]
  end
closed:
  return

::method gather private unguarded    -- the controls into the edit
  expose edit
  number = 0
  do entry over edit~entries
    number += 1
    if entry~kind == "FIXED" | entry~kind == "COMPUTED" | entry~kind == "FILE" then iterate
    if self~isBox(entry) then do
      index = self~newComboBox(self~controlId(number))~selectedIndex
      if index > 1 then entry~value = entry~choices[index - 1]~documentId
      else entry~value = ""
    end
    else if self~isDateBox(entry) then do
      date = self~newDateTimePicker(self~controlId(number))~getDateTime
      if date == .nil then entry~value = ""
      else entry~value = date~isoDate~left(10)
    end
    else entry~value = self~newEdit(self~controlId(number))~getText
  end

/* Save was pressed: the controls go into the edit and the edit to the desk.  */
/* .false keeps the dialog open with what was typed.  Approve and Reject save */
/* typed changes first, as a revision of their own.                           */
::method validate unguarded
  expose desk edit saved decision
  wanted = decision
  decision = ""
  self~gather
  revision = edit~revision
  if wanted == "" | edit~anyChanged then do
    made = desk~commitEdit(edit)
    if desk~code \== "OK" then return self~notDone
    saved = made
    if saved \== .nil then revision = saved~revision
  end
  if wanted == "" then return .true
  decided = desk~decide(edit~nodeId, edit~documentId, revision, wanted)
  if desk~code \== "OK" then do
    if saved == .nil then return self~notDone
    call MessageDialog "Your changes were saved. The decision was not:" || .endOfLine || desk~reason, self~hwnd, "notNotes", "OK", "ERROR"
    return .true
  end
  saved = decided
  return .true

::method notDone private unguarded
  expose desk another
  another = .false
  if desk~code == "AUTHENTICATION_REQUIRED" then do
    sign = .NotNotesSignInDialog~new(desk)
    sign~execute("SHOWTOP")
    if desk~who \== .nil then self~tell("You are signed in. Press the button again; what you typed is still here.")
    return .false
  end
  call MessageDialog "The document was not saved." || .endOfLine || .endOfLine || desk~reason, self~hwnd, "notNotes", "OK", "ERROR"
  self~turnTo(desk~reason)
  return .false

/* The field that the first refusal names: its page, and the cursor in it.    */
::method turnTo private unguarded
  expose edit places pages page
  use strict arg reason
  number = 0
  do entry over edit~entries
    number += 1
    if \reason~startsWith(entry~label "must ") then iterate
    if places[number][1] \= page then do
      page = places[number][1]
      self~showPage
    end
    self~focusControl(self~controlId(number))
    return
  end

::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- a document as two nodes hold it, field by field, read only ---------- */
::class NotNotesCompareDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_TABLE  100
::constant ID_FIRST  101
::constant ID_SECOND 102
::attribute kept get unguarded       -- the node whose copy is kept; "": none yet
::method init
  expose desk documentId firstId secondId kept
  use strict arg desk, documentId, firstId, secondId
  self~init:super
  self~noAutoDetection
  kept = ""
  self~create(6, 6, 220, 200, "Compare" documentId, "CENTER")
::method defineDialog
  expose desk firstId secondId
  self~createListView(self~ID_TABLE, 6, 6, 208, 140, "REPORT SINGLESEL")
  if desk~may("EDITOR") then do
    self~createPushButton(self~ID_FIRST, 6, 152, 102, 18, , "Keep" firstId, onFirst)
    self~createPushButton(self~ID_SECOND, 112, 152, 102, 18, , "Keep" secondId, onSecond)
  end
  self~createPushButton(IDOK, 140, 176, 74, 18, "DEFAULT", "Close")
::method onFirst unguarded
  expose kept firstId
  kept = firstId
  self~ok
::method onSecond unguarded
  expose kept secondId
  kept = secondId
  self~ok
::method initDialog
  expose desk documentId firstId secondId
  rows = .array~new
  do line over desk~compareDocument(documentId, firstId, secondId)
    label = line~label
    if line~differs then label = "*" label
    rows~append(.array~of(label, line~firstText, line~secondText))
  end
  self~fillList(self~ID_TABLE, .array~of(.array~of("Field", 56), .array~of(firstId, 70), .array~of(secondId, 70)), rows)
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- what every rule says of a document, and what it read ---------------- */
::class NotNotesWhyDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_TABLE 100
::constant ID_SOURCE 101
::constant ID_CHART  102
::method init
  expose desk nodeId documentId lines
  use strict arg desk, nodeId, documentId
  self~init:super
  self~noAutoDetection
  lines = desk~explain(nodeId, documentId)
  self~create(6, 6, 220, 200, "What the rules say", "CENTER")
::method defineDialog
  self~createListView(self~ID_TABLE, 6, 6, 208, 116, "REPORT SINGLESEL SHOWSELALWAYS")
  self~createEdit(self~ID_SOURCE, 6, 126, 208, 44, "MULTILINE READONLY VSCROLL")
  self~createPushButton(self~ID_CHART, 6, 174, 102, 20, , "Show it as a chart", onChart)
  self~createPushButton(IDOK, 140, 174, 74, 20, "DEFAULT", "Close")
  self~connectListViewEvent(self~ID_TABLE, "SELECTCHANGED", onRow)
::method initDialog
  expose lines
  rows = .array~new
  do line over lines
    rows~append(.array~of(line[1], line[2]))
  end
  self~newListView(self~ID_TABLE)~addExtendedStyle("FULLROWSELECT GRIDLINES")
  self~fillList(self~ID_TABLE, .array~of(.array~of("Rule", 80), .array~of("Says", 116)), rows)
  if lines~items = 0 then self~newEdit(self~ID_SOURCE)~setText("No rule applies to this document.")
  else self~newEdit(self~ID_SOURCE)~setText("Choose a rule to see how it is written and what it read.")
::method onRow unguarded
  expose lines
  at = self~chosenRow(self~ID_TABLE)
  if at < 1 | at > lines~items then return
  self~newEdit(self~ID_SOURCE)~setText(lines[at][4] || .endOfLine || "It read:" lines[at][3])
::method onChart unguarded
  expose lines
  at = self~chosenRow(self~ID_TABLE)
  if at < 1 | at > lines~items then do
    self~newEdit(self~ID_SOURCE)~setText("Choose a rule first.")
    return
  end
  self~showChart("Rule:" lines[at][1], lines[at][5], "It says:" lines[at][2])
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the journal: of one document, or all of it --------------------------- */
::class NotNotesJournalDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_TABLE  100
::constant ID_MORE   101
::constant ID_CHECK  102
::method init
  expose desk documentId entries
  use strict arg desk, documentId = ""
  self~init:super
  self~noAutoDetection
  entries = desk~journal(documentId)
  title = "Journal"
  if documentId \== "" then title = "Journal of" documentId
  self~create(6, 6, 220, 232, title, "CENTER")
::method defineDialog
  self~createListView(self~ID_TABLE, 6, 6, 208, 138, "REPORT SINGLESEL SHOWSELALWAYS")
  self~createEdit(self~ID_MORE, 6, 148, 208, 54, "MULTILINE READONLY VSCROLL")
  self~createPushButton(self~ID_CHECK, 6, 206, 94, 20, , "Is it unchanged?", onCheck)
  self~createPushButton(IDOK, 140, 206, 74, 20, "DEFAULT", "Close")
  self~connectListViewEvent(self~ID_TABLE, "SELECTCHANGED", onRow)
::method initDialog
  expose desk entries
  rows = .array~new
  do entry over entries
    rows~append(.array~of(entry~time~left(16)~translate(" ", "T")~substr(6), entry~person, entry~action~lower))
  end
  self~newListView(self~ID_TABLE)~addExtendedStyle("FULLROWSELECT GRIDLINES")
  self~fillList(self~ID_TABLE, .array~of(.array~of("When", 58), .array~of("Who", 58), .array~of("What", 80)), rows)
  if desk~code \== "OK" then self~newEdit(self~ID_MORE)~setText(desk~reason)
::method onRow unguarded
  expose entries
  at = self~chosenRow(self~ID_TABLE)
  if at < 1 | at > entries~items then return
  entry = entries[at]
  text = entry~time~left(19)~translate(" ", "T") entry~person entry~action~lower entry~documentId
  if entry~revision \== "" & entry~revision \== "0" then text = text "revision" entry~revision
  self~newEdit(self~ID_MORE)~setText(text || .endOfLine || entry~details~makeString("L", .endOfLine))
::method onCheck unguarded
  expose desk
  self~newEdit(self~ID_MORE)~setText("Looking at every line...")
  bad = desk~checkJournal
  if bad == .nil then text = desk~reason
  else if bad = 0 then text = "Every line is as it was written, and follows the one before it." || .endOfLine || "(Lines cut off the end cannot be seen this way.)"
  else text = "Line" bad "is not as it was written, or a line before it is missing."
  self~newEdit(self~ID_MORE)~setText(text)
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- a question of the Ask line ------------------------------------------ */
::class NotNotesQuestionDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_TEXT   100
::constant ID_LIST   101
::constant ID_ANSWER 102
::constant ID_YES    103
::method init
  expose text choices answer yesNo
  use strict arg text, choices
  self~init:super
  self~noAutoDetection
  answer = ""
  yesNo = choices~items = 2 & choices[1] == "Yes"
  height = 82
  if choices~items > 0 & \yesNo then height = 150
  self~create(6, 6, 220, height, "notNotes asks", "CENTER")
::attribute answer get unguarded
::method defineDialog
  expose text choices yesNo
  self~createStaticText(self~ID_TEXT, 6, 6, 208, 28, , text~word(1) text~subWord(2))
  if yesNo then do
    self~createPushButton(IDOK, 59, 54, 74, 20, "DEFAULT", "Yes")
    self~createPushButton(IDCANCEL, 140, 54, 74, 20, , "No")
    return
  end
  if choices~items > 0 then do
    self~createListBox(self~ID_LIST, 6, 38, 208, 76)
    self~createPushButton(IDOK, 59, 122, 74, 20, "DEFAULT", "OK")
    self~createPushButton(IDCANCEL, 140, 122, 74, 20, , "Cancel")
    return
  end
  self~createEdit(self~ID_ANSWER, 6, 36, 208, 14, "AUTOSCROLLH")
  self~createPushButton(IDOK, 59, 56, 74, 20, "DEFAULT", "OK")
  self~createPushButton(IDCANCEL, 140, 56, 74, 20, , "Cancel")
::method initDialog
  expose choices yesNo
  if yesNo | choices~items = 0 then return
  box = self~newListBox(self~ID_LIST)
  do choice over choices
    box~add(choice)
  end
  box~selectIndex(1)
::method validate unguarded
  expose choices answer yesNo
  if yesNo then answer = "yes"
  else if choices~items > 0 then answer = self~newListBox(self~ID_LIST)~selectedIndex
  else answer = self~newEdit(self~ID_ANSWER)~getText~strip
  return answer \== ""
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- sign in: a name from the list and its password ---------------------- */
::class NotNotesSignInDialog public subclass UserDialog

::constant ID_NAME     100
::constant ID_PASSWORD 101
::constant ID_SAID     102

::method init
  expose desk
  use strict arg desk
  self~init:super
  self~noAutoDetection          -- the controls are filled in initDialog, not from attributes
  self~create(6, 6, 220, 126, "notNotes: sign in", "CENTER")

::method defineDialog
  self~createStaticText(-1, 6, 6, 208, 9, , "Name")
  self~createComboBox(self~ID_NAME, 6, 16, 208, 80, "LIST")
  self~createStaticText(-1, 6, 38, 208, 9, , "Password")
  self~createPasswordEdit(self~ID_PASSWORD, 6, 48, 208, 14, "AUTOSCROLLH")
  self~createStaticText(self~ID_SAID, 6, 68, 208, 20, , "")
  self~createPushButton(IDOK, 59, 96, 74, 20, "DEFAULT", "Sign in")
  self~createPushButton(IDCANCEL, 140, 96, 74, 20, , "Close")

::method initDialog
  expose desk
  names = self~newComboBox(self~ID_NAME)
  do person over desk~people
    if desk~personState(person~id) == "ACTIVE" then names~add(person~id "-" person~name)
  end
  names~selectIndex(1)
  if onAPhone() & value("OOREXX_APP", , "ENVIRONMENT") == "" then self~newStatic(self~ID_SAID)~setText("Can you read a password as you type it? Then update the ooRexx app.")

::method validate unguarded
  expose desk
  parse value self~newComboBox(self~ID_NAME)~selected with id .
  box = self~newEdit(self~ID_PASSWORD)
  password = box~getText
  box~setText("")
  if desk~signIn(id, password) then return .true
  self~newStatic(self~ID_SAID)~setText(desk~reason)
  return .false

::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"


/* ---- the very first start: who looks after notNotes here ----------------- */
::class NotNotesSetupDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_ID     100
::constant ID_NAME   101
::constant ID_FIRST  102
::constant ID_SECOND 103
::constant ID_DEMO   104
::constant ID_SAID   105
::constant ID_KEPT   106
::method init
  expose book people
  use strict arg book, people
  self~init:super
  self~noAutoDetection
  self~create(6, 6, 220, 214, "notNotes: set up", "CENTER")
::method defineDialog
  self~createStaticText(-1, 6, 6, 208, 18, , "You look after notNotes here: its people, its applications.")
  self~createStaticText(-1, 6, 28, 100, 9, , "Sign-in name")
  self~createEdit(self~ID_ID, 6, 38, 102, 14, "AUTOSCROLLH")
  self~createStaticText(-1, 112, 28, 100, 9, , "Your name")
  self~createEdit(self~ID_NAME, 112, 38, 102, 14, "AUTOSCROLLH")
  self~createStaticText(-1, 6, 58, 208, 9, , "Password, 8 characters or more, twice")
  self~createPasswordEdit(self~ID_FIRST, 6, 68, 102, 14, "AUTOSCROLLH")
  self~createPasswordEdit(self~ID_SECOND, 112, 68, 102, 14, "AUTOSCROLLH")
  self~createCheckBox(self~ID_DEMO, 6, 90, 208, 12, , "Also add people for a demonstration")
  self~createStaticText(-1, 6, 104, 208, 9, , "FIELD writes, MANAGER approves, AUDITOR reads.")
  self~createStaticText(-1, 6, 114, 208, 9, , "They get your password: change it before real use.")
  self~createStaticText(-1, 6, 128, 208, 9, , "For one device. Not protection from somebody who")
  self~createStaticText(-1, 6, 138, 208, 9, , "can read this app's files.")
  self~createStaticText(self~ID_KEPT, 6, 150, 208, 9, , "")
  self~createStaticText(self~ID_SAID, 6, 162, 208, 18, , "")
  self~createPushButton(IDOK, 59, 186, 74, 20, "DEFAULT", "Set up")
  self~createPushButton(IDCANCEL, 140, 186, 74, 20, , "Close")
::method initDialog
  expose book
  if \book~isStrong then self~newStatic(self~ID_KEPT)~setText("Passwords are kept in a simple way here: use a new one.")
  if onAPhone() & value("OOREXX_APP", , "ENVIRONMENT") == "" then self~newStatic(self~ID_SAID)~setText("Can you read a password as you type it? Then update the ooRexx app.")
  else if onAPhone() then self~newStatic(self~ID_SAID)~setText("What you write is on this phone only, until it is sent to an office or a copy is given. Android's own backup leaves it out.")
::method validate unguarded
  expose book people
  id = self~newEdit(self~ID_ID)~getText~strip
  name = self~newEdit(self~ID_NAME)~getText~strip
  first = self~newEdit(self~ID_FIRST)~getText
  second = self~newEdit(self~ID_SECOND)~getText
  said = self~newStatic(self~ID_SAID)
  if name == "" then name = id
  why = ""
  if first \== second then why = "The two passwords differ."
  if first~length < book~SHORTEST then why = "The password needs at least" book~SHORTEST "characters."
  if why == "" then why = people~keep(id, name, .NotNotesPeople~ROLES~makeArray(" "))
  if why == "" then why = book~replace(id, first)
  if why \== "" then do
    said~setText(why)
    return .false
  end
  if self~newCheckBox(self~ID_DEMO)~checked then do person over .NotNotesPeople~forDemonstration
    if people~person(person~id) == .nil then people~keep(person~id, person~name, person~roles)
    if \book~has(person~id) then book~setAs(person~id, id)
  end
  return .true
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- my own password ------------------------------------------------------ */
::class NotNotesMyPasswordDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_OLD    100
::constant ID_FIRST  101
::constant ID_SECOND 102
::constant ID_SAID   103
::method init
  expose desk
  use strict arg desk
  self~init:super
  self~noAutoDetection
  self~create(6, 6, 220, 128, "My password", "CENTER")
::method defineDialog
  self~createStaticText(-1, 6, 6, 208, 9, , "The password you have")
  self~createPasswordEdit(self~ID_OLD, 6, 16, 208, 14, "AUTOSCROLLH")
  self~createStaticText(-1, 6, 36, 208, 9, , "The new one, twice")
  self~createPasswordEdit(self~ID_FIRST, 6, 46, 102, 14, "AUTOSCROLLH")
  self~createPasswordEdit(self~ID_SECOND, 112, 46, 102, 14, "AUTOSCROLLH")
  self~createStaticText(self~ID_SAID, 6, 68, 208, 20, , "")
  self~createPushButton(IDOK, 59, 100, 74, 20, "DEFAULT", "Change")
  self~createPushButton(IDCANCEL, 140, 100, 74, 20, , "Cancel")
::method initDialog
::method validate unguarded
  expose desk
  first = self~newEdit(self~ID_FIRST)~getText
  why = ""
  if first \== self~newEdit(self~ID_SECOND)~getText then why = "The two new passwords differ."
  if why == "" then why = desk~changeMyPassword(self~newEdit(self~ID_OLD)~getText, first)
  if why == "" then return .true
  self~newStatic(self~ID_SAID)~setText(why)
  return .false
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- an attached picture or text, looked at ------------------------------- */
::class NotNotesPictureDialog public subclass UserDialog
::constant ID_PICTURE 100
::constant WIDEST     208
::constant HIGHEST    220
::method init
  expose file width height text
  use strict arg file, title, bytes
  size = .NotNotesPicture~sizeOf(bytes)
  text = .nil
  if size == "" then do
    text = bytes
    width = self~WIDEST
    height = self~HIGHEST
  end
  else do
    /* as large as fits, both sides in the picture's own proportion           */
    parse var size across down
    width = self~WIDEST
    height = width * down / across
    if height > self~HIGHEST then do
      height = self~HIGHEST
      width = height * across / down
    end
    width = max(4, width~format( , 0))
    height = max(4, height~format( , 0))
    title = title || "," across "x" down
  end
  self~init:super
  self~noAutoDetection
  self~create(6, 6, 220, height + 36, title, "CENTER")
::method defineDialog
  expose width height text
  if text == .nil then self~createPushButton(self~ID_PICTURE, 6 + (self~WIDEST - width) % 2, 6, width, height, "OWNER NOTAB")
  else self~createEdit(self~ID_PICTURE, 6, 6, width, height, "MULTILINE READONLY VSCROLL")
  self~createPushButton(IDCANCEL, 140, height + 12, 74, 20, "DEFAULT", "Close")
::method initDialog
  expose file text
  if text == .nil then self~installBitmapButton(self~ID_PICTURE, "", file, , , , "STRETCH")
  else self~newEdit(self~ID_PICTURE)~setText(text~left(min(text~length, 30000)))
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2027-01-01"

/* .true in the ooRexx app of Android: NotNotesWorkspace found its folder     */
::routine onAPhone private
  return .local~at("NOTNOTES.PHONE") == .true
/* On a phone with the ooRexx app 0.1-dev64 or later, or as an app of its     */
/* own: a file goes to the app the person chooses.  .false: it cannot be done.*/
::routine sendOn private
  use strict arg file, title
  if .local~at("NOTNOTES.ANDROID") == .nil then return .false
  signal on syntax name cannot
  intents = .context~package~loadPackage("intent.cls")~publicClasses~at("INTENT")
  if \intents~hasMethod("shareFile") then return .false
  intents~shareFile(file, title, filespec("name", file))
  return .true
cannot:
  notNotesLogger()~warn("a file was not sent on:" condition("D"))
  return .false

::requires "ooDialog.cls"
::requires "NotNotesScreen.cls"
::requires "NotNotesSignIn.cls"
::requires "NotNotesAsk.cls"
::requires "NotNotesStudio.cls"
::requires "NotNotesPicture.cls"
