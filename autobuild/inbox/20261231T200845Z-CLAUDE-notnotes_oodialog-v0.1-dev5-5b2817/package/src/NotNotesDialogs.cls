/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2); 0.1-dev2: Claude (Sonnet 5.6).                       */
/*----------------------------------------------------------------------------*/
/* NotNotesDialogs.cls: notNotes shown with ooDialog.  Plain UserDialogs made */
/* in the program (no resource file), sized for a phone held upright: 220     */
/* dialog units wide, buttons 20 high.  Everything shown comes from a         */
/* NotNotesDesk (NotNotesSignIn.cls);        nothing here knows one           */
/* application from another.                                                  */

/* ---- the main window: a node, one of its views, the documents in it ------ */
::class NotNotesMainDialog public subclass UserDialog

::constant ID_NODE       100
::constant ID_VIEW       101
::constant ID_LIST       102
::constant ID_STATUS     103
::constant ID_NEW        104
::constant ID_OPEN       105
::constant ID_REPLICATE  106
::constant ID_FIND       107
::constant ID_SIGNOUT    108

::method init
  expose desk nodeId viewId rowIds findText
  use strict arg desk
  findText = ""
  self~init:super
  self~noAutoDetection          -- the controls are filled in initDialog, not from attributes
  nodeId = desk~nodeIds[1]
  viewId = ""
  rowIds = .array~new
  self~create(6, 6, 220, 286, "notNotes:" desk~title, "CENTER")

::method defineDialog
  self~createStaticText(-1, 6, 9, 24, 10, , "Node")
  self~createComboBox(self~ID_NODE, 32, 6, 76, 70, "LIST")
  self~createPushButton(self~ID_SIGNOUT, 112, 5, 102, 16, , "Sign out", onSignOut)
  self~createStaticText(-1, 6, 29, 24, 10, , "View")
  self~createComboBox(self~ID_VIEW, 32, 26, 182, 90, "LIST")
  self~createStaticText(-1, 6, 49, 24, 10, , "Find")
  self~createEdit(self~ID_FIND, 32, 46, 182, 14, "AUTOSCROLLH")
  self~createListView(self~ID_LIST, 6, 64, 208, 168, "REPORT SINGLESEL SHOWSELALWAYS")
  self~createStaticText(self~ID_STATUS, 6, 236, 208, 20, , "")
  self~createPushButton(self~ID_NEW, 6, 260, 49, 20, , "New", onNew)
  self~createPushButton(self~ID_OPEN, 59, 260, 49, 20, , "Open", onOpen)
  self~createPushButton(self~ID_REPLICATE, 112, 260, 49, 20, , "Replicate", onReplicate)
  self~createPushButton(IDOK, 165, 260, 49, 20, , "Close")
  self~connectComboBoxEvent(self~ID_NODE, "SELCHANGE", onNode)
  self~connectComboBoxEvent(self~ID_VIEW, "SELCHANGE", onView)
  self~connectListViewEvent(self~ID_LIST, "ACTIVATE", onOpen)
  self~connectEditEvent(self~ID_FIND, "CHANGE", onFind)

::method initDialog
  expose desk nodeId viewId
  self~newListView(self~ID_LIST)~addExtendedStyle("FULLROWSELECT GRIDLINES")
  nodes = self~newComboBox(self~ID_NODE)
  do id over desk~nodeIds
    nodes~add(id)
  end
  nodes~selectIndex(1)
  views = self~newComboBox(self~ID_VIEW)
  ids = desk~viewIds(nodeId)
  do id over ids
    views~add(id)
  end
  if ids~items > 0 then do
    views~selectIndex(1)
    viewId = ids[1]
  end
  self~showPerson
  self~showView
  self~status(self~countText)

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
  desk~signOut
  self~signInAgain

::method signInAgain unguarded
  expose desk rowIds
  self~newListView(self~ID_LIST)~deleteAll
  rowIds = .array~new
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
  return .true

/* .true when the last guarded call was done; else the person is told why.    */
::method done unguarded
  expose desk
  if desk~code == "OK" then return .true
  if desk~code == "AUTHENTICATION_REQUIRED" then self~signInAgain
  else self~status(desk~reason)
  return .false

/* Fill the list from the view: its columns, then its rows.                   */
::method showView
  expose desk nodeId viewId rowIds findText
  list = self~newListView(self~ID_LIST)
  list~deleteAll
  do while list~getColumnCount > 0
    list~deleteColumn(0)
  end
  rowIds = .array~new
  if viewId == "" then return
  names = desk~viewColumns(nodeId, viewId)
  if names~items = 0 then return
  width = 196 % names~items
  number = 0
  do name over names
    list~insertColumn(number, name, width)
    number += 1
  end
  do row over desk~viewRows(nodeId, viewId, findText)
    /* addRow(index, icon, text, subitem texts...) */
    arguments = .array~new
    arguments[3] = row~cells[1]
    do i = 2 to row~cells~items
      arguments[i + 2] = row~cells[i]
    end
    list~sendWith("addRow", arguments)
    rowIds~append(row~documentId)
  end

::method countText unguarded
  expose desk nodeId viewId rowIds findText
  if findText~strip \== "" & viewId \== "" then return rowIds~items "of" desk~viewRows(nodeId, viewId)~items "on" nodeId
  if rowIds~items = 1 then return "1 document on" nodeId
  return rowIds~items "documents on" nodeId

::method status unguarded
  use strict arg text
  self~newStatic(self~ID_STATUS)~setText(text)
  notNotesLogger()~info(text)

/* The Find box: only the rows with a cell that holds the text are shown.     */
::method onFind unguarded
  expose findText
  findText = self~newEdit(self~ID_FIND)~getText
  self~showView
  if self~done then self~newStatic(self~ID_STATUS)~setText(self~countText)

::method onNode unguarded
  expose desk nodeId
  chosen = self~newComboBox(self~ID_NODE)~selected
  if chosen == "" then return
  nodeId = chosen
  self~showView
  if self~done then self~status(self~countText)

::method onView unguarded
  expose viewId
  chosen = self~newComboBox(self~ID_VIEW)~selected
  if chosen == "" then return
  viewId = chosen
  self~showView
  if self~done then self~status(self~countText)

/* New: the kind of document this view lists, or the person is asked.         */
::method onNew unguarded
  expose desk nodeId viewId
  identity = desk~composeFor(viewId)
  if identity == "" then do
    ask = .NotNotesChooseDialog~new("New document", desk~definitionIds)
    ask~execute("SHOWTOP")
    identity = ask~chosen
  end
  if identity == "" then return
  edit = desk~beginEdit(nodeId, "", identity)
  if self~done then self~edit(edit)

::method onOpen unguarded
  expose desk nodeId rowIds
  item = self~newListView(self~ID_LIST)~selected
  if item < 0 then do
    self~status("Choose a document first.")
    return
  end
  if item >= rowIds~items then return
  edit = desk~beginEdit(nodeId, rowIds[item + 1])
  if self~done then self~edit(edit)

::method edit unguarded
  use strict arg edit
  dialog = .NotNotesDocumentDialog~new(self~desk, edit)
  ended = dialog~execute("SHOWTOP")
  if ended \= 1 then return
  self~showView
  if dialog~saved == .nil then self~status("Nothing was changed.")
  else self~status("Saved" dialog~saved~documentId "revision" dialog~saved~revision)

::method desk unguarded
  expose desk
  return desk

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
  if conflicts~items = 0 then return
  text = "Changed on both nodes since they last agreed. Neither copy was overwritten:" || .endOfLine
  do documentId over conflicts
    text = text || .endOfLine || documentId
  end
  text = text || .endOfLine || .endOfLine || "Compare the two copies of" pair[1] || "?"
  answer = MessageDialog(text, self~hwnd, "notNotes: conflict", "YESNO", "WARNING")
  if answer \= 6 then return                    -- 6: Yes
  compare = .NotNotesCompareDialog~new(desk, pair[1], pair[2], pair[3])
  compare~execute("SHOWTOP")

::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- one document: a row for every field of its form --------------------- */
::class NotNotesDocumentDialog public subclass UserDialog

::constant ID_INFO       900
::constant ID_APPROVAL   901
::constant ID_APPROVE    902
::constant ID_REJECT     903
::constant FIRST_FIELD   1000
::constant ROW_HEIGHT    28

::method init
  expose desk edit saved decision
  use strict arg desk, edit
  decision = ""
  self~init:super
  self~noAutoDetection          -- the controls are filled in initDialog, not from attributes
  saved = .nil
  height = 8 + edit~entries~items * self~ROW_HEIGHT + 22 + 28
  if edit~approvalName \== "" then height += 12
  title = edit~title
  if edit~isNew then title = "New" title
  self~create(6, 6, 220, height, title, "CENTER")

::attribute saved get unguarded

::method controlId
  use strict arg number
  return self~FIRST_FIELD + number

::method defineDialog
  expose desk edit
  editor = desk~may("EDITOR")
  y = 6
  number = 0
  do entry over edit~entries
    number += 1
    self~createStaticText(-1, 6, y, 208, 9, , entry~label)
    style = "AUTOSCROLLH"
    if \editor then style = "READONLY"
    if entry~kind == "TEXT" then self~createEdit(self~controlId(number), 6, y + 10, 208, 14, style)
    if entry~kind == "FIXED" then self~createEdit(self~controlId(number), 6, y + 10, 208, 14, "READONLY")
    if entry~kind == "REFERENCE" then self~createComboBox(self~controlId(number), 6, y + 10, 208, 80, "LIST")
    y += self~ROW_HEIGHT
  end
  self~createStaticText(self~ID_INFO, 6, y + 2, 208, 18, , edit~revisionText)
  y += 22
  if edit~approvalName == "" then do
    if editor then self~createPushButton(IDOK, 59, y, 74, 20, "DEFAULT", "Save")
    self~createPushButton(IDCANCEL, 140, y, 74, 20, , "Cancel")
  end
  else do
    self~createStaticText(self~ID_APPROVAL, 6, y - 2, 208, 10, , edit~approvalText)
    y += 12
    if desk~may("APPROVER") then do
      self~createPushButton(self~ID_APPROVE, 6, y, 49, 20, , "Approve", onApprove)
      self~createPushButton(self~ID_REJECT, 59, y, 49, 20, , "Reject", onReject)
    end
    if editor then self~createPushButton(IDOK, 112, y, 49, 20, "DEFAULT", "Save")
    self~createPushButton(IDCANCEL, 165, y, 49, 20, , "Cancel")
  end

::method initDialog
  expose edit
  number = 0
  do entry over edit~entries
    number += 1
    if entry~kind == "REFERENCE" then do
      box = self~newComboBox(self~controlId(number))
      box~add("(none)")
      do choice over entry~choices
        box~add(choice~label)
      end
      box~selectIndex(1)
    end
    else self~newEdit(self~controlId(number))~setText(entry~value)
  end

/* Approve and Reject save the document with the decision.                    */
::method onApprove unguarded
  expose decision
  decision = "APPROVED"
  self~ok

::method onReject unguarded
  expose decision
  decision = "REJECTED"
  self~ok

/* Save was pressed: the controls go into the edit and the edit to the desk.  */
/* .false keeps the dialog open with what was typed.  Approve and Reject save */
/* typed changes first, as a revision of their own.                           */
::method validate unguarded
  expose desk edit saved decision
  wanted = decision
  decision = ""
  number = 0
  do entry over edit~entries
    number += 1
    if entry~kind == "TEXT" then entry~value = self~newEdit(self~controlId(number))~getText
    if entry~kind == "REFERENCE" then do
      index = self~newComboBox(self~controlId(number))~selectedIndex
      if index > 1 then entry~value = entry~choices[index - 1]~documentId
      else entry~value = ""
    end
  end
  revision = edit~revision
  if wanted == "" | edit~anyChanged then do
    saved = desk~commitEdit(edit)
    if desk~code \== "OK" then return self~notDone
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
  expose desk
  if desk~code == "AUTHENTICATION_REQUIRED" then do
    sign = .NotNotesSignInDialog~new(desk)
    sign~execute("SHOWTOP")
    if desk~who \== .nil then call MessageDialog "You are signed in. Press the button again; what you typed is still here.", self~hwnd, "notNotes", "OK", "INFORMATION"
    return .false
  end
  call MessageDialog "The document was not saved." || .endOfLine || .endOfLine || desk~reason, self~hwnd, "notNotes", "OK", "ERROR"
  return .false

::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- a document as two nodes hold it, field by field, read only ---------- */
::class NotNotesCompareDialog public subclass UserDialog

::constant ID_TABLE 100

::method init
  expose desk documentId firstId secondId
  use strict arg desk, documentId, firstId, secondId
  self~init:super
  self~noAutoDetection          -- the controls are filled in initDialog, not from attributes
  self~create(6, 6, 220, 180, "Compare" documentId, "CENTER")

::method defineDialog
  self~createListView(self~ID_TABLE, 6, 6, 208, 140, "REPORT SINGLESEL")
  self~createPushButton(IDOK, 73, 154, 74, 20, "DEFAULT", "Close")

::method initDialog
  expose desk documentId firstId secondId
  list = self~newListView(self~ID_TABLE)
  list~addExtendedStyle("FULLROWSELECT GRIDLINES")
  list~insertColumn(0, "Field", 56)
  list~insertColumn(1, firstId, 70)
  list~insertColumn(2, secondId, 70)
  do line over desk~compareDocument(documentId, firstId, secondId)
    label = line~label
    if line~differs then label = "*" label
    list~addRow( , , label, line~firstText, line~secondText)
  end

::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- choose one of a few names ------------------------------------------- */
::class NotNotesChooseDialog public subclass UserDialog

::constant ID_NAMES 100

::method init
  expose names chosen
  use strict arg title, names
  self~init:super
  self~noAutoDetection          -- the controls are filled in initDialog, not from attributes
  chosen = ""
  self~create(6, 6, 220, 160, title, "CENTER")

::attribute chosen get unguarded

::method defineDialog
  self~createListBox(self~ID_NAMES, 6, 6, 208, 120)
  self~createPushButton(IDOK, 59, 134, 74, 20, "DEFAULT", "OK")
  self~createPushButton(IDCANCEL, 140, 134, 74, 20, , "Cancel")

::method initDialog
  expose names
  box = self~newListBox(self~ID_NAMES)
  do name over names
    box~add(name)
  end
  if names~items > 0 then box~selectIndex(1)

::method validate unguarded
  expose chosen
  chosen = self~newListBox(self~ID_NAMES)~selected
  return .true

::method module_version
  return "0.1-dev5"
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
    names~add(person~id "-" person~name)
  end
  names~selectIndex(1)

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
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- first start: a password for each person that has none --------------- */
::class NotNotesPasswordsDialog public subclass UserDialog

::constant ID_SAID    100
::constant FIRST_EDIT 200
::constant ROW_HEIGHT 28

::method init
  expose book people
  use strict arg book, people
  self~init:super
  self~noAutoDetection          -- the controls are filled in initDialog, not from attributes
  self~create(6, 6, 220, 76 + people~items * self~ROW_HEIGHT, "notNotes: set the passwords", "CENTER")

::method defineDialog
  expose people
  self~createStaticText(-1, 6, 6, 208, 18, , "Choose a password for each person, 8 characters or more. Type it twice.")
  y = 28
  number = 0
  do person over people
    number += 1
    self~createStaticText(-1, 6, y, 208, 9, , person~id "-" person~name)
    self~createPasswordEdit(self~FIRST_EDIT + number * 2, 6, y + 10, 102, 14, "AUTOSCROLLH")
    self~createPasswordEdit(self~FIRST_EDIT + number * 2 + 1, 112, y + 10, 102, 14, "AUTOSCROLLH")
    y += self~ROW_HEIGHT
  end
  self~createStaticText(self~ID_SAID, 6, y, 208, 18, , "")
  self~createPushButton(IDOK, 59, y + 22, 74, 20, "DEFAULT", "Set")
  self~createPushButton(IDCANCEL, 140, y + 22, 74, 20, , "Close")

::method initDialog

/* All are looked at before any is set.                                       */
::method validate unguarded
  expose book people
  passwords = .array~new
  number = 0
  do person over people
    number += 1
    first = self~newEdit(self~FIRST_EDIT + number * 2)~getText
    second = self~newEdit(self~FIRST_EDIT + number * 2 + 1)~getText
    why = ""
    if first \== second then why = "The two passwords of" person~id "differ."
    if first~length < book~SHORTEST then why = "The password of" person~id "needs at least" book~SHORTEST "characters."
    if why \== "" then do
      self~newStatic(self~ID_SAID)~setText(why)
      return .false
    end
    passwords~append(first)
  end
  number = 0
  do person over people
    number += 1
    why = book~set(person~id, passwords[number])
    if why == "" then iterate
    self~newStatic(self~ID_SAID)~setText(why)
    return .false
  end
  return .true

::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

::requires "ooDialog.cls"
::requires "NotNotesSignIn.cls"
::requires "NotNotesFrontEnd.cls"
