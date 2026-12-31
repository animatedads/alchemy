/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2); 0.1-dev2: Claude (Sonnet 5.6).                       */
/*----------------------------------------------------------------------------*/
/* NotNotesDialogs.cls: notNotes shown with ooDialog.  Plain UserDialogs made */
/* in the program (no resource file), sized for a phone held upright: 220     */
/* dialog units wide, buttons 20 high.  Everything shown comes from a         */
/* NotNotesWorkspace (NotNotesFrontEnd.cls); nothing here knows one           */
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

::method init
  expose workspace nodeId viewId rowIds findText
  use strict arg workspace
  findText = ""
  self~init:super
  self~noAutoDetection          -- the controls are filled in initDialog, not from attributes
  nodeId = workspace~nodeIds[1]
  viewId = ""
  rowIds = .array~new
  self~create(6, 6, 220, 286, "notNotes:" workspace~application~title, "CENTER")

::method defineDialog
  self~createStaticText(-1, 6, 9, 24, 10, , "Node")
  self~createComboBox(self~ID_NODE, 32, 6, 90, 70, "LIST")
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
  expose workspace nodeId viewId
  self~newListView(self~ID_LIST)~addExtendedStyle("FULLROWSELECT GRIDLINES")
  nodes = self~newComboBox(self~ID_NODE)
  do id over workspace~nodeIds
    nodes~add(id)
  end
  nodes~selectIndex(1)
  views = self~newComboBox(self~ID_VIEW)
  ids = workspace~viewIds(nodeId)
  do id over ids
    views~add(id)
  end
  if ids~items > 0 then do
    views~selectIndex(1)
    viewId = ids[1]
  end
  self~showView
  self~status(self~countText)

/* Fill the list from the view: its columns, then its rows.                   */
::method showView
  expose workspace nodeId viewId rowIds findText
  list = self~newListView(self~ID_LIST)
  list~deleteAll
  do while list~getColumnCount > 0
    list~deleteColumn(0)
  end
  rowIds = .array~new
  if viewId == "" then return
  names = workspace~viewColumns(nodeId, viewId)
  if names~items = 0 then return
  width = 196 % names~items
  number = 0
  do name over names
    list~insertColumn(number, name, width)
    number += 1
  end
  do row over workspace~viewRows(nodeId, viewId, findText)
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
  expose workspace nodeId viewId rowIds findText
  if findText~strip \== "" & viewId \== "" then return rowIds~items "of" workspace~viewRows(nodeId, viewId)~items "on" nodeId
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
  self~newStatic(self~ID_STATUS)~setText(self~countText)

::method onNode unguarded
  expose workspace nodeId
  chosen = self~newComboBox(self~ID_NODE)~selected
  if chosen == "" then return
  nodeId = chosen
  self~showView
  self~status(self~countText)

::method onView unguarded
  expose viewId
  chosen = self~newComboBox(self~ID_VIEW)~selected
  if chosen == "" then return
  viewId = chosen
  self~showView
  self~status(self~countText)

/* New: the kind of document this view lists, or the person is asked.         */
::method onNew unguarded
  expose workspace nodeId viewId
  identity = workspace~application~composeFor(viewId)
  if identity == "" then do
    ask = .NotNotesChooseDialog~new("New document", workspace~definitionIds)
    ask~execute("SHOWTOP")
    identity = ask~chosen
  end
  if identity == "" then return
  self~edit(workspace~beginEdit(nodeId, "", identity))

::method onOpen unguarded
  expose workspace nodeId rowIds
  item = self~newListView(self~ID_LIST)~selected
  if item < 0 then do
    self~status("Choose a document first.")
    return
  end
  if item >= rowIds~items then return
  self~edit(workspace~beginEdit(nodeId, rowIds[item + 1]))

::method edit unguarded
  use strict arg edit
  dialog = .NotNotesDocumentDialog~new(self~workspace, edit)
  ended = dialog~execute("SHOWTOP")
  if ended \= 1 then return
  self~showView
  if dialog~saved == .nil then self~status("Nothing was changed.")
  else self~status("Saved" dialog~saved~documentId "revision" dialog~saved~revision)

::method workspace unguarded
  expose workspace
  return workspace

/* Replicate this node with every other node, both ways.                      */
::method onReplicate unguarded
  expose workspace nodeId
  lines = .array~new
  conflicts = .array~new
  do report over workspace~replicateAll(nodeId)
    lines~append(report~summary)
    do documentId over report~conflicts
      conflicts~append(documentId)
    end
  end
  self~showView
  self~status(lines~makeString("L", "; "))
  if conflicts~items = 0 then return
  text = "Changed on both nodes since they last agreed. Neither copy was overwritten:" || .endOfLine
  do documentId over conflicts
    text = text || .endOfLine || documentId
  end
  call MessageDialog text, self~hwnd, "notNotes: conflict", "OK", "WARNING"

::method module_version
  return "0.1-dev2"
::method module_lastChanged
  return "2026-12-31"

/* ---- one document: a row for every field of its form --------------------- */
::class NotNotesDocumentDialog public subclass UserDialog

::constant ID_INFO       900
::constant FIRST_FIELD   1000
::constant ROW_HEIGHT    28

::method init
  expose workspace edit saved
  use strict arg workspace, edit
  self~init:super
  self~noAutoDetection          -- the controls are filled in initDialog, not from attributes
  saved = .nil
  height = 8 + edit~entries~items * self~ROW_HEIGHT + 22 + 28
  title = edit~title
  if edit~isNew then title = "New" title
  self~create(6, 6, 220, height, title, "CENTER")

::attribute saved get unguarded

::method controlId
  use strict arg number
  return self~FIRST_FIELD + number

::method defineDialog
  expose edit
  y = 6
  number = 0
  do entry over edit~entries
    number += 1
    self~createStaticText(-1, 6, y, 208, 9, , entry~label)
    if entry~kind == "TEXT" then self~createEdit(self~controlId(number), 6, y + 10, 208, 14, "AUTOSCROLLH")
    if entry~kind == "FIXED" then self~createEdit(self~controlId(number), 6, y + 10, 208, 14, "READONLY")
    if entry~kind == "REFERENCE" then self~createComboBox(self~controlId(number), 6, y + 10, 208, 80, "LIST")
    y += self~ROW_HEIGHT
  end
  self~createStaticText(self~ID_INFO, 6, y + 2, 208, 18, , edit~revisionText)
  y += 22
  self~createPushButton(IDOK, 59, y, 74, 20, "DEFAULT", "Save")
  self~createPushButton(IDCANCEL, 140, y, 74, 20, , "Cancel")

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

/* Save was pressed: the controls go into the edit and the edit into notNotes.*/
/* .false keeps the dialog open (notNotes refused the document).              */
::method validate unguarded
  expose workspace edit saved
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
  signal on syntax name refused
  saved = workspace~commitEdit(edit)
  return .true
refused:
  why = condition("O")
  notNotesLogger()~warn("the document was not saved: rc" rc "line" sigl condition("C") condition("D"))
  text = why~message
  if text == .nil then text = why~errorText
  call MessageDialog "The document was not saved." || .endOfLine || .endOfLine || text, self~hwnd, "notNotes", "OK", "ERROR"
  return .false

::method module_version
  return "0.1-dev2"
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
  return "0.1-dev2"
::method module_lastChanged
  return "2026-12-31"

::requires "ooDialog.cls"
::requires "NotNotesFrontEnd.cls"
