/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesStudio.cls: where an application is made: its forms, views and     */
/* rules; a new application; and the people who may use notNotes.             */

/* ---- the design: everything in it, in one list --------------------------- */
::class NotNotesDesignDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_LIST   100
::constant ID_FORM   101
::constant ID_VIEW   102
::constant ID_RULE   103
::constant ID_CHANGE 104
::constant ID_OUT    105
::constant ID_SAID   106
::method init
  expose desk design taken parts changed
  use strict arg desk
  self~init:super
  self~noAutoDetection
  design = desk~design
  taken = .false
  changed = .false
  parts = .array~new
  self~create(6, 6, 220, 262, "Design:" desk~title, "CENTER")
::attribute taken get unguarded
::method defineDialog
  self~createListView(self~ID_LIST, 6, 6, 208, 150, "REPORT SINGLESEL SHOWSELALWAYS")
  self~createPushButton(self~ID_FORM, 6, 160, 66, 18, , "Add a form", onForm)
  self~createPushButton(self~ID_VIEW, 77, 160, 66, 18, , "Add a view", onView)
  self~createPushButton(self~ID_RULE, 148, 160, 66, 18, , "Add a rule", onRule)
  self~createPushButton(self~ID_CHANGE, 6, 182, 102, 18, , "Open", onChange)
  self~createPushButton(self~ID_OUT, 112, 182, 102, 18, , "Take out", onOut)
  self~createStaticText(self~ID_SAID, 6, 204, 208, 28, , "")
  self~createPushButton(IDOK, 59, 236, 74, 20, , "Use this design")
  self~createPushButton(IDCANCEL, 140, 236, 74, 20, , "Cancel")
  self~connectListViewEvent(self~ID_LIST, "ACTIVATE", onChange)
::method initDialog
  expose design
  self~newListView(self~ID_LIST)~addExtendedStyle("FULLROWSELECT GRIDLINES")
  self~refill
  self~newStatic(self~ID_SAID)~setText("Revision" design~revision || ". Nothing changes until you press Use this design.")
::method refill unguarded
  expose design parts
  parts = .array~new
  rows = .array~new
  do form over design~forms
    parts~append(.array~of("FORM", form~name))
    about = form~fields~items "fields"
    if form~fields~items = 1 then about = "1 field"
    rows~append(.array~of("form", form~name, about))
  end
  do view over design~views
    parts~append(.array~of("VIEW", view~name))
    rows~append(.array~of("view", view~name, "of" view~form))
  end
  do rule over design~rules
    parts~append(.array~of("RULE", rule~id))
    rows~append(.array~of("rule", rule~id, rule~kind~lower "on" rule~form))
  end
  self~fillList(self~ID_LIST, .array~of(.array~of("", 28), .array~of("Name", 94), .array~of("About", 74)), rows)
::method again private unguarded    -- after a change: show it, and say what is wrong now
  expose design changed
  changed = .true
  self~refill
  found = design~problems
  if found~items = 0 then text = "The design is good. Press Use this design to put it to work."
  else text = found[1]
  self~newStatic(self~ID_SAID)~setText(text)
::method onForm unguarded
  expose design
  form = .NotNotesFormDesign~new("")
  dialog = .NotNotesFormDesignDialog~new(design, form, .true)
  if dialog~execute("SHOWTOP") \= 1 then return
  design~forms~append(dialog~form)
  /* a form nobody can see is no use: give it a view */
  name = "All" .NotNotesDesign~plural(dialog~form~name)
  if design~view(name) == .nil then do
    columns = .array~new
    do field over dialog~form~fields
      if columns~items < 3 & field~type \== "LONG" & field~type \== "REFERENCE" then columns~append(.array~of(field~label, field~name))
    end
    if columns~items > 0 then design~views~append(.NotNotesViewDesign~new(name, dialog~form~name, columns, columns[1][2]))
  end
  self~again
::method onView unguarded
  expose design
  dialog = .NotNotesViewDesignDialog~new(design, .NotNotesViewDesign~new("", design~forms[1]~name), .true)
  if dialog~execute("SHOWTOP") \= 1 then return
  design~views~append(dialog~view)
  self~again
::method onRule unguarded
  expose desk design
  dialog = .NotNotesRuleDesignDialog~new(desk, design, .NotNotesRuleDesign~new("", design~forms[1]~name, "CHECK", ""), .true)
  if dialog~execute("SHOWTOP") \= 1 then return
  design~rules~append(dialog~rule)
  self~again
::method onChange unguarded
  expose desk design parts
  at = self~chosenRow(self~ID_LIST)
  if at < 1 | at > parts~items then return
  name = parts[at][2]
  select case parts[at][1]
    when "FORM" then do
      dialog = .NotNotesFormDesignDialog~new(design, design~form(name), .false)
      if dialog~execute("SHOWTOP") \= 1 then return
      self~swap(design~forms, design~form(name), dialog~form)
    end
    when "VIEW" then do
      dialog = .NotNotesViewDesignDialog~new(design, design~view(name), .false)
      if dialog~execute("SHOWTOP") \= 1 then return
      self~swap(design~views, design~view(name), dialog~view)
    end
    otherwise do
      dialog = .NotNotesRuleDesignDialog~new(desk, design, design~rule(name), .false)
      if dialog~execute("SHOWTOP") \= 1 then return
      self~swap(design~rules, design~rule(name), dialog~rule)
    end
  end
  self~again
::method swap private unguarded
  use strict arg list, old, new
  list[list~index(old)] = new
::method onOut unguarded
  expose design parts
  at = self~chosenRow(self~ID_LIST)
  if at < 1 | at > parts~items then return
  name = parts[at][2]
  if \self~sure("Take out the" parts[at][1]~lower name || "?") then return
  select case parts[at][1]
    when "FORM" then list = design~forms
    when "VIEW" then list = design~views
    otherwise list = design~rules
  end
  do i = 1 to list~items
    if parts[at][1] == "RULE" then known = list[i]~id
    else known = list[i]~name
    if known == name then do
      list~delete(i)
      leave
    end
  end
  self~again
::method validate unguarded
  expose desk design taken changed
  if \changed then return .true
  found = desk~applyDesign(design)
  if found~items = 0 then do
    taken = .true
    return .true
  end
  self~newStatic(self~ID_SAID)~setText(found[1])
  if found~items > 1 then self~tell("The design was not taken:" || .endOfLine || found~makeString("L", .endOfLine))
  return .false
::method cancel unguarded
  expose changed
  if changed then if \self~sure("Leave without using the changed design?") then return 0
  return self~cancel:super
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- one form ------------------------------------------------------------- */
::class NotNotesFormDesignDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_NAME     100
::constant ID_APPROVAL 101
::constant ID_LIST     102
::constant ID_ADD      103
::constant ID_CHANGE   104
::constant ID_OUT      105
::constant ID_UP       106
::constant ID_DOWN     107
::constant ID_SAID     108
::method init
  expose design form isNew fields
  use strict arg design, form, isNew
  self~init:super
  self~noAutoDetection
  fields = form~fields~copy
  title = "A new form"
  if \isNew then title = "Form:" form~name
  self~create(6, 6, 220, 262, title, "CENTER")
::attribute form get unguarded
::method defineDialog
  expose isNew
  self~createStaticText(-1, 6, 6, 102, 9, , "Name of the form")
  style = "AUTOSCROLLH"
  if \isNew then style = "READONLY"
  self~createEdit(self~ID_NAME, 6, 16, 102, 14, style)
  self~createStaticText(-1, 112, 6, 102, 9, , "Approval it asks for, if any")
  self~createEdit(self~ID_APPROVAL, 112, 16, 102, 14, "AUTOSCROLLH")
  self~createListView(self~ID_LIST, 6, 36, 208, 130, "REPORT SINGLESEL SHOWSELALWAYS")
  self~createPushButton(self~ID_ADD, 6, 170, 66, 18, , "Add a field", onAdd)
  self~createPushButton(self~ID_CHANGE, 77, 170, 66, 18, , "Open", onChange)
  self~createPushButton(self~ID_OUT, 148, 170, 66, 18, , "Take out", onOut)
  self~createPushButton(self~ID_UP, 6, 192, 66, 18, , "Up", onUp)
  self~createPushButton(self~ID_DOWN, 77, 192, 66, 18, , "Down", onDown)
  self~createStaticText(self~ID_SAID, 6, 214, 208, 18, , "The first field names a document wherever it is mentioned.")
  self~createPushButton(IDOK, 59, 236, 74, 20, , "OK")
  self~createPushButton(IDCANCEL, 140, 236, 74, 20, , "Cancel")
  self~connectListViewEvent(self~ID_LIST, "ACTIVATE", onChange)
::method initDialog
  expose form
  self~newEdit(self~ID_NAME)~setText(form~name)
  self~newEdit(self~ID_APPROVAL)~setText(form~approval)
  self~newListView(self~ID_LIST)~addExtendedStyle("FULLROWSELECT GRIDLINES")
  self~refill
::method refill unguarded
  expose fields
  use strict arg chosen = 0
  rows = .array~new
  do field over fields
    about = .NotNotesFieldDialog~wordFor(field~type)
    if field~type == "REFERENCE" then about = "points at" field~target
    if field~required then about = about || ", must be filled in"
    rows~append(.array~of(field~label, field~name, about))
  end
  self~fillList(self~ID_LIST, .array~of(.array~of("Shown as", 62), .array~of("Name", 62), .array~of("Kind", 72)), rows)
  if chosen > 0 then self~newListView(self~ID_LIST)~select(chosen - 1)
::method onAdd unguarded
  expose design fields
  dialog = .NotNotesFieldDialog~new(design, .NotNotesFieldDesign~new(""), .true, fields)
  if dialog~execute("SHOWTOP") \= 1 then return
  fields~append(dialog~field)
  self~refill(fields~items)
::method onChange unguarded
  expose design fields
  at = self~chosenRow(self~ID_LIST)
  if at < 1 | at > fields~items then return
  dialog = .NotNotesFieldDialog~new(design, fields[at], .false, fields)
  if dialog~execute("SHOWTOP") \= 1 then return
  fields[at] = dialog~field
  self~refill(at)
::method onOut unguarded
  expose fields
  at = self~chosenRow(self~ID_LIST)
  if at < 1 | at > fields~items then return
  if \self~sure("Take out the field" fields[at]~label || "? What documents hold in it is kept, and shown at their end.") then return
  fields~delete(at)
  self~refill
::method onUp unguarded
  self~moveField(-1)
::method onDown unguarded
  self~moveField(1)
::method moveField private unguarded
  expose fields
  use strict arg by
  at = self~chosenRow(self~ID_LIST)
  to = at + by
  if at < 1 | at > fields~items | to < 1 | to > fields~items then return
  field = fields[at]
  fields[at] = fields[to]
  fields[to] = field
  self~refill(to)
::method validate unguarded
  expose design form isNew fields
  name = self~newEdit(self~ID_NAME)~getText~strip
  why = ""
  if name == "" | name~pos("/") > 0 then why = "The form needs a name without a / in it."
  if isNew & design~form(name) \== .nil then why = "There is a form with that name."
  if fields~items = 0 then why = "The form needs a field."
  if why \== "" then do
    self~newStatic(self~ID_SAID)~setText(why)
    return .false
  end
  made = .NotNotesFormDesign~new(name, self~newEdit(self~ID_APPROVAL)~getText~strip)
  do field over fields
    made~add(field)
  end
  form = made
  return .true
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- one field ------------------------------------------------------------ */
::class NotNotesFieldDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_LABEL    100
::constant ID_NAME     101
::constant ID_TYPE     102
::constant ID_REQUIRED 103
::constant ID_CHOICES  104
::constant ID_TARGET   105
::constant ID_SAID     106
::constant ID_ABOUT    107
::method wordFor class
  use strict arg type
  select case type
    when "TEXT" then return "text"
    when "LONG" then return "long text"
    when "NUMBER" then return "number"
    when "READING" then return "reading, such as >200"
    when "DATE" then return "date"
    when "YESNO" then return "yes or no"
    when "CHOICE" then return "choice"
    when "REFERENCE" then return "another document"
    when "COMPUTED" then return "worked out by a rule"
    when "FILE" then return "a file"
    when "TIME" then return "a time, with Now"
    when "CODE" then return "a code, with Scan"
    when "PERSON" then return "who is signed in"
    when "ASSIGNED" then return "who is to do it"
    otherwise return type
  end
::method init
  expose design field isNew others
  use strict arg design, field, isNew, others
  self~init:super
  self~noAutoDetection
  title = "A new field"
  if \isNew then title = "Field:" field~label
  self~create(6, 6, 220, 218, title, "CENTER")
::attribute field get unguarded
::method defineDialog
  expose isNew
  self~createStaticText(-1, 6, 6, 102, 9, , "Shown as")
  self~createEdit(self~ID_LABEL, 6, 16, 102, 14, "AUTOSCROLLH")
  self~createStaticText(-1, 112, 6, 102, 9, , "Name in rules")
  style = "AUTOSCROLLH"
  if \isNew then style = "READONLY"
  self~createEdit(self~ID_NAME, 112, 16, 102, 14, style)
  self~createStaticText(-1, 6, 36, 102, 9, , "Kind")
  self~createComboBox(self~ID_TYPE, 6, 46, 102, 110, "LIST")
  self~createCheckBox(self~ID_REQUIRED, 112, 47, 102, 12, , "Must be filled in")
  self~createStaticText(self~ID_ABOUT, 6, 66, 208, 9, , "The choices, one on each line")
  self~createEdit(self~ID_CHOICES, 6, 76, 208, 76, "MULTILINE VSCROLL WANTRETURN")
  self~createComboBox(self~ID_TARGET, 6, 76, 208, 90, "LIST")
  self~createStaticText(self~ID_SAID, 6, 158, 208, 28, , "")
  self~createPushButton(IDOK, 59, 192, 74, 20, , "OK")
  self~createPushButton(IDCANCEL, 140, 192, 74, 20, , "Cancel")
  self~connectComboBoxEvent(self~ID_TYPE, "SELCHANGE", onType)
  if isNew then self~connectEditEvent(self~ID_LABEL, "CHANGE", onLabel)
::method initDialog
  expose design field
  self~newEdit(self~ID_LABEL)~setText(field~label)
  self~newEdit(self~ID_NAME)~setText(field~name)
  words = .array~new
  do type over .NotNotesFieldDesign~TYPES~makeArray(" ")
    words~append(self~class~wordFor(type))
  end
  self~fillCombo(self~ID_TYPE, words, self~class~wordFor(field~type))
  if field~required then self~newCheckBox(self~ID_REQUIRED)~check
  self~newEdit(self~ID_CHOICES)~setText(field~choices~makeString("L", .endOfLine))
  names = .array~new
  do form over design~forms
    names~append(form~name)
  end
  self~fillCombo(self~ID_TARGET, names, field~target)
  self~onType
/* "Date wanted" -> DateWanted, while the name is not typed by hand          */
::method onLabel unguarded
  label = self~newEdit(self~ID_LABEL)~getText
  name = ""
  do word over label~makeArray(" ")
    word = word~strip
    if word == "" then iterate
    part = ""
    do i = 1 to word~length
      if word~subChar(i)~datatype("A") then part ||= word~subChar(i)
    end
    if part \== "" then name ||= part~left(1)~upper || part~substr(2)
  end
  if name \== "" then if .NotNotesRuleBook~badFieldName(name) \== "" then name ||= "Text"
  self~newEdit(self~ID_NAME)~setText(name)
::method type private unguarded
  at = self~newComboBox(self~ID_TYPE)~selectedIndex
  if at < 1 then return "TEXT"
  return .NotNotesFieldDesign~TYPES~word(at)
::method onType unguarded
  type = self~type
  about = self~newStatic(self~ID_ABOUT)
  self~hideControl(self~ID_CHOICES)
  self~hideControl(self~ID_TARGET)
  select case type
    when "CHOICE" then do
      about~setText("The choices, one on each line")
      self~showControl(self~ID_CHOICES)
    end
    when "REFERENCE" then do
      about~setText("Documents of which form?")
      self~showControl(self~ID_TARGET)
    end
    when "COMPUTED" then about~setText("Add a rule of the kind Compute that fills it.")
    when "READING" then about~setText("A number, >200, <0.01, N/A or LIM. Ask rules of its .least and .most.")
    when "DATE" then about~setText("Written as 2026-12-31.")
    when "TIME" then about~setText("The day and the time. Now puts in this moment.")
    when "CODE" then about~setText("A barcode, scanned with the camera or typed.")
    when "PERSON" then about~setText("A new document begins with the name that is signed in.")
    when "ASSIGNED" then about~setText("A sign-in name. A key for own work gets only what is assigned to it.")
    when "FILE" then about~setText("A picture or any other file, kept with the document.")
    otherwise about~setText("")
  end
::method validate unguarded
  expose field isNew others
  name = self~newEdit(self~ID_NAME)~getText~strip
  label = self~newEdit(self~ID_LABEL)~getText~strip
  type = self~type
  why = .NotNotesRuleBook~badFieldName(name)
  if isNew then do other over others
    if other~name~caselessEquals(name) then why = "The form has a field named" name || "."
  end
  choices = .array~new
  if type == "CHOICE" then do
    do line over self~newEdit(self~ID_CHOICES)~getText~makeArray
      line = line~strip~strip("T", "0d"x)
      if line \== "" then choices~append(line)
    end
    if choices~items = 0 & why == "" then why = "Write at least one choice."
  end
  target = ""
  if type == "REFERENCE" then target = self~newComboBox(self~ID_TARGET)~selected
  if why \== "" then do
    self~newStatic(self~ID_SAID)~setText(why~left(1)~upper || why~substr(2))
    return .false
  end
  field = .NotNotesFieldDesign~new(name, label, type, self~newCheckBox(self~ID_REQUIRED)~checked == .true, choices, target)
  return .true
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- one view -------------------------------------------------------------- */
::class NotNotesViewDesignDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_NAME  100
::constant ID_FORM  101
::constant ID_LIST  102
::constant ID_FIELD 103
::constant ID_ADD   104
::constant ID_OUT   105
::constant ID_UP    106
::constant ID_SORT  107
::constant ID_DOWNWARD 108
::constant ID_SAID  109
::constant ID_TOTAL 110
::method init
  expose design view isNew columns paths totals
  use strict arg design, view, isNew
  self~init:super
  self~noAutoDetection
  columns = view~columns~copy
  paths = .array~new
  title = "A new view"
  if \isNew then title = "View:" view~name
  self~create(6, 6, 220, 276, title, "CENTER")
::attribute view get unguarded
::method defineDialog
  expose isNew
  self~createStaticText(-1, 6, 6, 102, 9, , "Name of the view")
  style = "AUTOSCROLLH"
  if \isNew then style = "READONLY"
  self~createEdit(self~ID_NAME, 6, 16, 102, 14, style)
  self~createStaticText(-1, 112, 6, 102, 9, , "Shows documents of")
  self~createComboBox(self~ID_FORM, 112, 16, 102, 90, "LIST")
  self~createStaticText(-1, 6, 36, 208, 9, , "A column to add")
  self~createComboBox(self~ID_FIELD, 6, 46, 154, 110, "LIST")
  self~createPushButton(self~ID_ADD, 164, 45, 50, 16, , "Add", onAdd)
  self~createListView(self~ID_LIST, 6, 66, 208, 100, "REPORT SINGLESEL SHOWSELALWAYS")
  self~createPushButton(self~ID_UP, 6, 170, 66, 18, , "Up", onUp)
  self~createPushButton(self~ID_OUT, 77, 170, 66, 18, , "Take out", onOut)
  self~createStaticText(-1, 6, 194, 40, 9, , "Sorted by")
  self~createComboBox(self~ID_SORT, 48, 192, 100, 90, "LIST")
  self~createCheckBox(self~ID_DOWNWARD, 152, 193, 62, 12, , "Last first")
  self~createStaticText(-1, 6, 210, 40, 9, , "Add up")
  self~createComboBox(self~ID_TOTAL, 48, 208, 100, 90, "LIST")
  self~createStaticText(self~ID_SAID, 6, 228, 208, 18, , "")
  self~createPushButton(IDOK, 59, 250, 74, 20, , "OK")
  self~createPushButton(IDCANCEL, 140, 250, 74, 20, , "Cancel")
  self~connectComboBoxEvent(self~ID_FORM, "SELCHANGE", onForm)
::method initDialog
  expose design view
  self~newEdit(self~ID_NAME)~setText(view~name)
  names = .array~new
  do form over design~forms
    names~append(form~name)
  end
  self~fillCombo(self~ID_FORM, names, view~form)
  self~newListView(self~ID_LIST)~addExtendedStyle("FULLROWSELECT GRIDLINES")
  if view~descending then self~newCheckBox(self~ID_DOWNWARD)~check
  self~offer(view~sortPath)
  self~refill
::method formName private unguarded
  return self~newComboBox(self~ID_FORM)~selected
/* the fields of the form, and of the documents it points at                 */
::method offer private unguarded
  expose design paths view totals
  use strict arg sortPath
  form = design~form(self~formName)
  paths = .array~new
  labels = .array~new
  if form \== .nil then do field over form~fields
    if field~type \== "REFERENCE" then do
      paths~append(field~name)
      labels~append(field~label)
      iterate
    end
    target = design~form(field~target)
    if target == .nil then iterate
    do inner over target~fields
      if inner~type == "REFERENCE" then iterate
      paths~append(field~name || "." || inner~name)
      labels~append(field~label || ":" inner~label)
    end
  end
  self~fillCombo(self~ID_FIELD, labels)
  sorts = labels~copy
  sorts~insert("(as they were made)", .nil)
  at = paths~index(sortPath)
  chosen = sorts[1]
  if at \== .nil then chosen = sorts[at + 1]
  self~fillCombo(self~ID_SORT, sorts, chosen)
  /* only numbers can be added up                                            */
  totals = .array~of("")
  offered = .array~of("(nothing)")
  chosen = offered[1]
  do i = 1 to paths~items
    if \design~isNumber(form, paths[i]) then iterate
    totals~append(paths[i])
    offered~append(labels[i])
    if paths[i] == view~totalPath & view~form == self~formName then chosen = labels[i]
  end
  self~fillCombo(self~ID_TOTAL, offered, chosen)
::method refill unguarded
  expose columns
  use strict arg chosen = 0
  rows = .array~new
  do column over columns
    rows~append(.array~of(column[1], column[2]))
  end
  self~fillList(self~ID_LIST, .array~of(.array~of("Column", 96), .array~of("Holds", 100)), rows)
  if chosen > 0 then self~newListView(self~ID_LIST)~select(chosen - 1)
::method onForm unguarded
  expose columns
  columns = .array~new
  self~offer("")
  self~refill
::method onAdd unguarded
  expose columns paths
  box = self~newComboBox(self~ID_FIELD)
  at = box~selectedIndex
  if at < 1 then return
  label = box~selected
  if label~pos(":") > 0 then label = label~substr(label~pos(":") + 1)~strip
  do column over columns
    if column[1]~caselessEquals(label) then label = box~selected~changeStr(":", "")
  end
  columns~append(.array~of(label, paths[at]))
  self~refill(columns~items)
::method onOut unguarded
  expose columns
  at = self~chosenRow(self~ID_LIST)
  if at < 1 | at > columns~items then return
  columns~delete(at)
  self~refill
::method onUp unguarded
  expose columns
  at = self~chosenRow(self~ID_LIST)
  if at < 2 | at > columns~items then return
  column = columns[at]
  columns[at] = columns[at - 1]
  columns[at - 1] = column
  self~refill(at - 1)
::method validate unguarded
  expose design view isNew columns paths totals
  name = self~newEdit(self~ID_NAME)~getText~strip
  why = ""
  if name == "" | name~pos("/") > 0 then why = "The view needs a name without a / in it."
  if isNew & design~view(name) \== .nil then why = "There is a view with that name."
  if columns~items = 0 then why = "Add at least one column."
  totalPath = totals[max(1, self~newComboBox(self~ID_TOTAL)~selectedIndex)]
  if totalPath \== "" then do
    shown = .false
    do column over columns
      if column[2] == totalPath then shown = .true
    end
    if \shown then why = "What is added up must be a column of the view too."
  end
  if why \== "" then do
    self~newStatic(self~ID_SAID)~setText(why)
    return .false
  end
  at = self~newComboBox(self~ID_SORT)~selectedIndex
  sortPath = ""
  if at > 1 then sortPath = paths[at - 1]
  view = .NotNotesViewDesign~new(name, self~formName, columns, sortPath, self~newCheckBox(self~ID_DOWNWARD)~checked == .true, totalPath)
  return .true
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- one rule: written, looked at while it is written, and tried --------- */
::class NotNotesRuleDesignDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_NAME    100
::constant ID_FORM    101
::constant ID_KIND    102
::constant ID_TARGET  103
::constant ID_SOURCE  104
::constant ID_SAID    105
::constant ID_WORDS   106
::constant ID_MESSAGE 107
::constant ID_TRY     108
::constant ID_ABOUT   109
::constant ID_PUT     110
::constant ID_CHART   111
::method init
  expose desk design rule isNew offered
  use strict arg desk, design, rule, isNew
  self~init:super
  self~noAutoDetection
  offered = .array~new
  title = "A new rule"
  if \isNew then title = "Rule:" rule~id
  self~create(6, 6, 220, 282, title, "CENTER")
::attribute rule get unguarded
::method defineDialog
  expose isNew
  self~createStaticText(-1, 6, 6, 102, 9, , "Name of the rule")
  style = "AUTOSCROLLH"
  if \isNew then style = "READONLY"
  self~createEdit(self~ID_NAME, 6, 16, 102, 14, style)
  self~createStaticText(-1, 112, 6, 102, 9, , "For documents of")
  self~createComboBox(self~ID_FORM, 112, 16, 102, 90, "LIST")
  self~createStaticText(-1, 6, 34, 102, 9, , "What it does")
  self~createComboBox(self~ID_KIND, 6, 44, 102, 70, "LIST")
  self~createStaticText(self~ID_ABOUT, 112, 34, 102, 9, , "Fills the field")
  self~createComboBox(self~ID_TARGET, 112, 44, 102, 90, "LIST")
  self~createStaticText(-1, 6, 62, 208, 9, , "The rule")
  self~createEdit(self~ID_SOURCE, 6, 72, 208, 50, "MULTILINE VSCROLL WANTRETURN")
  self~createStaticText(self~ID_SAID, 6, 125, 208, 18, , "")
  self~createStaticText(-1, 6, 146, 150, 9, , "What may come next")
  self~createListBox(self~ID_WORDS, 6, 156, 154, 54, "NOTIFY")
  self~createPushButton(self~ID_PUT, 164, 156, 50, 16, , "Put in", onPut)
  self~createPushButton(self~ID_TRY, 164, 175, 50, 16, , "Try it", onTry)
  self~createPushButton(self~ID_CHART, 164, 194, 50, 16, , "Chart", onChart)
  self~createStaticText(-1, 6, 214, 208, 9, , "What to tell the person")
  self~createEdit(self~ID_MESSAGE, 6, 224, 208, 14, "AUTOSCROLLH")
  self~createPushButton(IDOK, 59, 256, 74, 20, , "OK")
  self~createPushButton(IDCANCEL, 140, 256, 74, 20, , "Cancel")
  self~connectComboBoxEvent(self~ID_FORM, "SELCHANGE", onForm)
  self~connectComboBoxEvent(self~ID_KIND, "SELCHANGE", onKind)
  self~connectEditEvent(self~ID_SOURCE, "CHANGE", onSource)
  self~connectListBoxEvent(self~ID_WORDS, "DBLCLK", onPut)
::method initDialog
  expose design rule
  self~newEdit(self~ID_NAME)~setText(rule~id)
  names = .array~new
  do form over design~forms
    names~append(form~name)
  end
  self~fillCombo(self~ID_FORM, names, rule~form)
  words = .array~of("Checks before saving", "Works out a field", "Asks for approval")
  self~fillCombo(self~ID_KIND, words, words[.NotNotesRuleDesign~KINDS~wordPos(rule~kind)])
  self~fillTargets(rule~target)
  self~newEdit(self~ID_SOURCE)~setText(rule~source)
  self~newEdit(self~ID_MESSAGE)~setText(rule~message)
  self~onKind
::method formName private unguarded
  return self~newComboBox(self~ID_FORM)~selected
::method kind private unguarded
  return .NotNotesRuleDesign~KINDS~word(max(1, self~newComboBox(self~ID_KIND)~selectedIndex))
::method source private unguarded    -- in one line: the engine counts characters, not lines
  return self~newEdit(self~ID_SOURCE)~getText~translate("  ", "0d0a"x)
::method fillTargets private unguarded
  expose design
  use strict arg target
  names = .array~new
  form = design~form(self~formName)
  if form \== .nil then do field over form~fields
    if field~type == "COMPUTED" then names~append(field~name)
  end
  self~fillCombo(self~ID_TARGET, names, target)
::method onForm unguarded
  self~fillTargets("")
  self~onSource
::method onKind unguarded
  if self~kind == "COMPUTE" then do
    self~showControl(self~ID_ABOUT)
    self~showControl(self~ID_TARGET)
  end
  else do
    self~hideControl(self~ID_ABOUT)
    self~hideControl(self~ID_TARGET)
  end
  self~onSource
/* Every change: is it good, and what may come next at its end?              */
::method onSource unguarded
  expose design offered
  source = self~source
  found = .NotNotesRuleBook~checkSource(design, self~formName, self~kind, source)
  self~newStatic(self~ID_SAID)~setText(found~text)
  /* after an operator the next word begins; a half-typed name is completed */
  if source~strip \== "" then if "<>=!+-*/(,"~pos(source~right(1)) > 0 then source = source || " "
  offered = .NotNotesRuleBook~suggest(design, self~formName, source, source~length + 1)
  box = self~newListBox(self~ID_WORDS)
  box~deleteAll
  do one over offered
    if one~label == "" then box~add(one~insert)
    else box~add(one~insert "  -" one~label)
  end
::method onPut unguarded
  expose offered
  at = self~newListBox(self~ID_WORDS)~selectedIndex
  if at < 1 | at > offered~items then return
  one = offered[at]
  source = self~source || " "                   -- the suggestion may begin after a blank not typed
  before = source~left(one~start - 1)
  if before \== "" then if before~right(1) \== " " & before~right(1) \== "(" then before = before || " "
  self~newEdit(self~ID_SOURCE)~setText(before || one~insert || " ")
  self~onSource
::method onChart unguarded
  expose design
  found = .NotNotesRuleBook~checkSource(design, self~formName, self~kind, self~source)
  if found~status \== "VALID" then do
    self~tell(found~text)
    return
  end
  book = .NotNotesRuleBook~new(design)
  target = ""
  if self~kind == "COMPUTE" then target = self~newComboBox(self~ID_TARGET)~selected
  draft = .NotNotesDraftRule~new(self~formName, self~kind, self~source, target, self~newEdit(self~ID_MESSAGE)~getText~strip)
  chart = .NotNotesRuleChart~new(draft, book~namesOf(self~formName), book~bindingsOf(self~formName), self~formName)
  self~showChart("The rule as a chart", chart~toText, self~source)
::method onTry unguarded
  expose desk design
  source = self~source
  found = .NotNotesRuleBook~checkSource(design, self~formName, self~kind, source)
  if found~status \== "VALID" then do
    self~tell(found~text)
    return
  end
  labels = .array~new
  places = .array~new
  do nodeId over desk~nodeIds
    do viewId over desk~viewIds(nodeId)
      identity = desk~composeFor(viewId)
      if identity \== self~formName || "/1" then iterate
      do row over desk~viewRows(nodeId, viewId)
        place = nodeId row~documentId
        if places~hasItem(place) then iterate
        places~append(place)
        labels~append(places~items || "." row~cells[1] "(" || nodeId || ")")
      end
    end
  end
  if labels~items = 0 then do
    self~tell("There is no document of this form to try it on.")
    return
  end
  chosen = self~pick("Try it on", labels)
  if chosen == "" then return
  parse value places[labels~index(chosen)] with nodeId documentId
  tried = desk~tryRule(nodeId, documentId, self~kind, source, design)
  if desk~code \== "OK" then text = desk~reason
  else do
    select
      when tried[1] == "UNKNOWN" then text = "It cannot say: something it needs is empty."
      when tried[1] \== "OK" then text = "It could not be worked out."
      when self~kind == "COMPUTE" then text = "It gives" tried[2] || "."
      when tried[2] == 1 then text = "It says true."
      otherwise text = "It says false."
    end
    if tried[3] \== "" then text = text || .endOfLine || .endOfLine || "It read:" tried[3]
  end
  self~tell(text, "Tried")
::method validate unguarded
  expose design rule isNew
  name = self~newEdit(self~ID_NAME)~getText~strip
  kind = self~kind
  source = self~source~strip
  target = ""
  if kind == "COMPUTE" then target = self~newComboBox(self~ID_TARGET)~selected
  message = self~newEdit(self~ID_MESSAGE)~getText~strip
  why = ""
  found = .NotNotesRuleBook~checkSource(design, self~formName, kind, source)
  if found~status \== "VALID" then why = found~text
  if name == "" then why = "The rule needs a name."
  if isNew & design~rule(name) \== .nil then why = "There is a rule with that name."
  if kind == "COMPUTE" & target == "" then why = "The form has no field that a rule works out. Give it one first."
  if kind == "CHECK" & message == "" then why = "Say what the person is told when it is not so."
  if why \== "" then do
    self~newStatic(self~ID_SAID)~setText(why)
    return .false
  end
  rule = .NotNotesRuleDesign~new(name, self~formName, kind, source, target, message)
  return .true
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- a new application ------------------------------------------------------ */
::class NotNotesNewApplicationDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_TITLE 100
::constant ID_FORM  101
::constant ID_SAID  102
::method init
  expose shelf design
  use strict arg shelf
  self~init:super
  self~noAutoDetection
  design = .nil
  self~create(6, 6, 220, 126, "A new application", "CENTER")
::attribute design get unguarded
::method defineDialog
  self~createStaticText(-1, 6, 6, 208, 9, , "What is it called? (such as Equipment Loans)")
  self~createEdit(self~ID_TITLE, 6, 16, 208, 14, "AUTOSCROLLH")
  self~createStaticText(-1, 6, 36, 208, 9, , "What is one document of it? (such as Loan)")
  self~createEdit(self~ID_FORM, 6, 46, 208, 14, "AUTOSCROLLH")
  self~createStaticText(self~ID_SAID, 6, 66, 208, 26, , "You give it its fields, views and rules next: More..., Design.")
  self~createPushButton(IDOK, 59, 98, 74, 20, "DEFAULT", "Make it")
  self~createPushButton(IDCANCEL, 140, 98, 74, 20, , "Cancel")
::method initDialog
::method validate unguarded
  expose shelf design
  made = shelf~make(self~newEdit(self~ID_TITLE)~getText, self~newEdit(self~ID_FORM)~getText)
  if made~isA(.String) then do
    self~newStatic(self~ID_SAID)~setText(made)
    return .false
  end
  design = made
  return .true
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- a new device: it begins with a copy of another one ------------------ */
::class NotNotesJoinDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_FILE 100
::constant ID_CODE 101
::constant ID_NAME 102
::constant ID_SAID 103
::method init
  expose shelf join
  use strict arg shelf
  self~init:super
  self~noAutoDetection
  join = .nil
  self~create(6, 6, 220, 164, "Join another device", "CENTER")
::attribute join get unguarded
::method defineDialog
  self~createStaticText(-1, 6, 6, 208, 9, , "The other device's address, or a file it gave")
  self~createEdit(self~ID_FILE, 6, 16, 208, 14, "AUTOSCROLLH")
  self~createStaticText(-1, 6, 36, 208, 9, , "Its sharing code (More..., Other devices)")
  self~createEdit(self~ID_CODE, 6, 46, 208, 14, "AUTOSCROLLH")
  self~createStaticText(-1, 6, 66, 208, 9, , "A name for this device, such as Laptop")
  self~createEdit(self~ID_NAME, 6, 76, 208, 14, "AUTOSCROLLH")
  self~createStaticText(self~ID_SAID, 6, 98, 208, 28, , "")
  self~createPushButton(IDOK, 59, 136, 74, 20, "DEFAULT", "Join")
  self~createPushButton(IDCANCEL, 140, 136, 74, 20, , "Cancel")
::method initDialog
  expose shelf
  copies = shelf~copies
  if copies~items > 0 then self~newEdit(self~ID_FILE)~setText(copies[1])
::method validate unguarded
  expose shelf join
  said = self~newStatic(self~ID_SAID)
  said~setText("Looking at the copy...")
  made = .NotNotesJoin~new(self~newEdit(self~ID_FILE)~getText~strip, self~newEdit(self~ID_CODE)~getText, self~newEdit(self~ID_NAME)~getText)
  why = made~reason
  if why == "" then why = shelf~whyNotJoin(made)
  if why \== "" then do
    said~setText(why)
    return .false
  end
  join = made
  return .true
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the other devices: the code, a copy to give, a copy to take --------- */
::class NotNotesDevicesDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_CODE 100
::constant ID_GIVE 101
::constant ID_FILE 102
::constant ID_TAKE 103
::constant ID_SAID 104
::constant ID_WAIT 105
::constant ID_SEND 106
::method init
  expose desk nodeId taken given
  use strict arg desk, nodeId
  self~init:super
  self~noAutoDetection
  taken = .nil
  given = ""
  self~create(6, 6, 220, 186, "Other devices", "CENTER")
::attribute taken get unguarded     -- the last .NotNotesReplicated
::method defineDialog
  expose nodeId
  self~createStaticText(-1, 6, 6, 208, 9, , "The sharing code: only for those who join")
  self~createEdit(self~ID_CODE, 6, 16, 208, 14, "READONLY AUTOSCROLLH")
  self~createPushButton(self~ID_WAIT, 6, 38, 102, 20, , "Wait for a device", onWait)
  self~createPushButton(self~ID_GIVE, 112, 38, 102, 20, , "Give a file", onGive)
  self~createStaticText(-1, 6, 70, 208, 9, , "The address of one that waits, or a file it gave")
  self~createEdit(self~ID_FILE, 6, 80, 208, 14, "AUTOSCROLLH")
  self~createPushButton(self~ID_TAKE, 6, 100, 102, 20, , "Exchange", onTake)
  if .local~at("NOTNOTES.PHONE") == .true then self~createPushButton(self~ID_SEND, 112, 100, 102, 20, , "Send the file on", onSend)
  self~createEdit(self~ID_SAID, 6, 126, 208, 32, "MULTILINE READONLY")
  self~createPushButton(IDOK, 140, 162, 74, 20, "DEFAULT", "Close")
::method initDialog
  expose desk
  code = "(whoever looks after notNotes can see it)"
  if desk~may("ADMIN") then code = desk~sharingCode
  self~newEdit(self~ID_CODE)~setText(code)
  self~newEdit(self~ID_FILE)~setText(desk~office)
  if .NotNotesWires~best == .nil then self~newPushButton(self~ID_WAIT)~disable      -- a page has no sockets
  if \desk~may("EDITOR") then do id over .array~of(self~ID_GIVE, self~ID_TAKE, self~ID_WAIT)
    self~newPushButton(id)~disable
  end
::method onGive unguarded
  expose desk nodeId given
  self~say("Making the copy...")
  given = desk~giveCopy(nodeId)
  if given == "" then self~say(desk~reason)
  else self~say(given)
/* On a phone: the copy, as text, to whatever app the person chooses.        */
::method onSend unguarded
  expose given
  if given == "" then self~onGive
  if given == "" then return
  signal on syntax name notHere
  intents = .context~package~loadPackage("intent.cls")~publicClasses~at("INTENT")
  if intents~hasMethod("shareFile") then do     -- the ooRexx app 0.1-dev64 or later
    intents~shareFile(given, "Send the copy", filespec("name", given))
    self~say("On the other device, name this file under Join another device, or Exchange.")
    return
  end
  stream = .stream~new(given)
  text = stream~charIn(1, stream~chars)
  stream~close
  intents~share(text, filespec("name", given), "Send the copy")
  self~say("On the other device, keep it as a file whose name ends in .notnotes-copy.")
  return
notHere:
  self~say("This phone could not send it. The file is" given)
::method onWait unguarded
  expose desk nodeId taken
  waiting = .NotNotesWaitDialog~new(desk, nodeId)
  waiting~execute("SHOWTOP")
  self~say(waiting~said)
  if waiting~taken \== .nil then taken = waiting~taken
::method onTake unguarded
  expose desk nodeId taken
  typed = self~newEdit(self~ID_FILE)~getText~strip
  self~say("Working...")
  if .NotNotesWires~isAddress(typed) then got = self~called(typed)
  else do
    got = desk~takeCopy(nodeId, typed)
    if got == .nil then self~say(desk~reason)
  end
  if got == .nil then return
  if .NotNotesWires~isAddress(typed) & typed \== desk~office then
    if self~sure("Send to" typed "by itself from now on, whenever it can be reached?") then desk~setOffice(typed)
  taken = got
  if got~conflicts~items > 0 then self~ok              -- the main window asks what to keep
  else self~say(got~summary)
::method called private unguarded
  expose desk nodeId
  use strict arg address
  signal on syntax name failed
  return .NotNotesWires~best~exchange(address, desk, nodeId)
failed:
  self~say(.NotNotesWires~best~reasonIn(condition("O")))
  return .nil
::method say unguarded
  use strict arg text
  self~newEdit(self~ID_SAID)~setText(text)
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- waiting for another device to call --------------------------------------- */
::class NotNotesWaitDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_ADDRESS 100
::constant ID_SAID    101
::constant ID_ALWAYS  102
::method init
  expose waiting said taken
  use strict arg desk, nodeId
  self~init:super
  self~noAutoDetection
  waiting = .NotNotesWires~classNamed("NOTNOTESWAITING")~new(desk, nodeId)
  said = "Nobody called."
  taken = .nil
  self~create(6, 6, 220, 122, "Waiting for a device", "CENTER")
::attribute said get unguarded
::attribute taken get unguarded
::method defineDialog
  self~createStaticText(-1, 6, 6, 208, 9, , "On the other device, type this address:")
  self~createEdit(self~ID_ADDRESS, 6, 18, 208, 14, "READONLY AUTOSCROLLH")
  self~createStaticText(-1, 6, 38, 208, 9, , "in More..., Other devices; or to join, at the start.")
  self~createEdit(self~ID_SAID, 6, 54, 208, 34, "MULTILINE READONLY")
  self~createCheckBox(self~ID_ALWAYS, 6, 98, 130, 14, , "Stay open for the next", onAlways)
  self~createPushButton(IDCANCEL, 140, 96, 74, 20, "DEFAULT", "Stop")
::method initDialog
  self~newEdit(self~ID_ADDRESS)~setText(.NotNotesWires~best~address)
  self~newEdit(self~ID_SAID)~setText("Waiting...")
  self~work
::method onAlways unguarded           -- an office: everybody's devices call here
  expose waiting
  waiting~always = self~newCheckBox(self~ID_ALWAYS)~checked == .true
::method work unguarded               -- in an activity of its own
  expose waiting said taken
  reply
  self~follow
  waiting~serve
  if waiting~said \== "" then said = waiting~said
  taken = waiting~taken
  if self~isDialogActive then self~ok
::method follow private unguarded     -- what happens, on the screen
  expose waiting
  reply
  shown = ""
  do until waiting~done
    call SysSleep .3
    if waiting~said == shown | waiting~said == "" then iterate
    shown = waiting~said
    if \self~isDialogActive then leave
    box = self~newEdit(self~ID_SAID)
    if box \== .nil then box~setText(shown)               -- .nil: the window closed just now
  end
::method cancel unguarded
  expose waiting
  waiting~stop
  self~cancel:super
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the people -------------------------------------------------------------- */
::class NotNotesPeopleDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_LIST   100
::constant ID_ADD    101
::constant ID_CHANGE 102
::method init
  expose desk
  use strict arg desk
  self~init:super
  self~noAutoDetection
  self~create(6, 6, 220, 200, "People", "CENTER")
::method defineDialog
  self~createListView(self~ID_LIST, 6, 6, 208, 160, "REPORT SINGLESEL SHOWSELALWAYS")
  self~createPushButton(self~ID_ADD, 6, 174, 66, 20, , "Add", onAdd)
  self~createPushButton(self~ID_CHANGE, 77, 174, 66, 20, , "Open", onChange)
  self~createPushButton(IDOK, 148, 174, 66, 20, "DEFAULT", "Close")
  self~connectListViewEvent(self~ID_LIST, "ACTIVATE", onChange)
::method initDialog
  self~newListView(self~ID_LIST)~addExtendedStyle("FULLROWSELECT GRIDLINES")
  self~refill
::method refill unguarded
  expose desk
  rows = .array~new
  do person over desk~people
    may = person~roles~makeString("L", ", ")~lower
    if person~roles~items = .NotNotesPeople~ROLES~words then may = "everything"
    if desk~personState(person~id) \== "ACTIVE" then may = "suspended"
    rows~append(.array~of(person~id, person~name, may))
  end
  self~fillList(self~ID_LIST, .array~of(.array~of("Signs in as", 50), .array~of("Name", 62), .array~of("May", 84)), rows)
::method onAdd unguarded
  expose desk
  dialog = .NotNotesPersonDialog~new(desk, .nil)
  if dialog~execute("SHOWTOP") = 1 then self~refill
::method onChange unguarded
  expose desk
  at = self~chosenRow(self~ID_LIST)
  if at < 1 | at > desk~people~items then return
  dialog = .NotNotesPersonDialog~new(desk, desk~people[at])
  if dialog~execute("SHOWTOP") = 1 then self~refill
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::class NotNotesPersonDialog public subclass UserDialog inherit NotNotesScreen
::constant ID_ID     100
::constant ID_NAME   101
::constant ID_ROLE   110
::constant ID_AWAY   120
::constant ID_FIRST  121
::constant ID_SECOND 122
::constant ID_SAID   123
::method init
  expose desk person
  use strict arg desk, person
  self~init:super
  self~noAutoDetection
  title = "A new person"
  if person \== .nil then title = person~name
  self~create(6, 6, 220, 232, title, "CENTER")
::method defineDialog
  expose person
  self~createStaticText(-1, 6, 6, 102, 9, , "Signs in as")
  style = "AUTOSCROLLH"
  if person \== .nil then style = "READONLY"
  self~createEdit(self~ID_ID, 6, 16, 102, 14, style)
  self~createStaticText(-1, 112, 6, 102, 9, , "Name")
  self~createEdit(self~ID_NAME, 112, 16, 102, 14, "AUTOSCROLLH")
  y = 38
  number = 0
  do words over .array~of("reads documents", "writes and replicates documents", "approves and rejects", "designs forms, views and rules", "looks after the people")
    number += 1
    self~createCheckBox(self~ID_ROLE + number, 6, y, 208, 12, , words)
    y += 14
  end
  self~createCheckBox(self~ID_AWAY, 6, y + 2, 208, 12, , "suspended: cannot sign in")
  self~createStaticText(-1, 6, y + 20, 208, 9, , "A new password, twice (empty: as it is)")
  self~createPasswordEdit(self~ID_FIRST, 6, y + 30, 102, 14, "AUTOSCROLLH")
  self~createPasswordEdit(self~ID_SECOND, 112, y + 30, 102, 14, "AUTOSCROLLH")
  self~createStaticText(self~ID_SAID, 6, y + 50, 208, 20, , "")
  self~createPushButton(IDOK, 59, 206, 74, 20, "DEFAULT", "Save")
  self~createPushButton(IDCANCEL, 140, 206, 74, 20, , "Cancel")
::method initDialog
  expose desk person
  if person == .nil then do
    self~newCheckBox(self~ID_ROLE + 1)~check
    return
  end
  self~newEdit(self~ID_ID)~setText(person~id)
  self~newEdit(self~ID_NAME)~setText(person~name)
  number = 0
  do role over .NotNotesPeople~ROLES~makeArray(" ")
    number += 1
    if person~roles~hasItem(role) then self~newCheckBox(self~ID_ROLE + number)~check
  end
  if desk~personState(person~id) \== "ACTIVE" then self~newCheckBox(self~ID_AWAY)~check
::method validate unguarded
  expose desk person
  id = self~newEdit(self~ID_ID)~getText~strip
  roles = .array~new
  number = 0
  do role over .NotNotesPeople~ROLES~makeArray(" ")
    number += 1
    if self~newCheckBox(self~ID_ROLE + number)~checked then roles~append(role)
  end
  state = "ACTIVE"
  if self~newCheckBox(self~ID_AWAY)~checked then state = "SUSPENDED"
  first = self~newEdit(self~ID_FIRST)~getText
  why = ""
  if first \== self~newEdit(self~ID_SECOND)~getText then why = "The two passwords differ."
  if person == .nil & first == "" then why = "A new person needs a password."
  if first \== "" & first~length < .NotNotesPasswordBook~SHORTEST then why = "A password needs at least 8 characters."
  if person == .nil then do one over desk~people
    if one~id~caselessEquals(id) then why = "There is somebody who signs in as" id || "."
  end
  if why == "" then why = desk~savePerson(id, self~newEdit(self~ID_NAME)~getText, roles, state)
  if why == "" & first \== "" then why = desk~savePassword(id, first)
  if why == "" then return .true
  self~newStatic(self~ID_SAID)~setText(why)
  return .false
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::requires "ooDialog.cls"
::requires "NotNotesScreen.cls"
::requires "NotNotesDesign.cls"
::requires "NotNotesSignIn.cls"
