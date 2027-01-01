/* dockdemo.rex: a desk of notes with panels to dock.  Drag a tab to another side; drag a bar; fold; close; View opens again.
   Copyright (c) 2026-2027 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 January 2027. */
.DockDemo~new~execute("SHOWTOP")
return 0
::requires "OodExtensions.cls"
::class DockDemo subclass UserDialog inherit OodSurfaceHost OodSplitterHost OodDockHost
::method init
  forward class (super) continue
  self~noAutoDetection                    -- (or ooDialog writes its empty data attributes over what initDialog put in the edits)
  self~create(10, 10, 420, 260, "Notes desk", "THICKFRAME MAXIMIZEBOX")
::method defineDialog
  self~createListBox(101, 5, 5, 90, 90, "NOTIFY VSCROLL")
  self~createTreeView(102, 5, 5, 90, 90, "LINES ATROOT BUTTONS")
  self~createListView(103, 100, 5, 200, 100, "REPORT SINGLESEL SHOWSELALWAYS")
  self~createEdit(104, 100, 110, 200, 60, "MULTILINE VSCROLL WANTRETURN")
  self~createEdit(105, 5, 100, 90, 60, "MULTILINE READONLY VSCROLL")
  self~createPushButton(110, 5, 242, 50, 14, , "Views", onPanel)
  self~createPushButton(111, 58, 242, 50, 14, , "Outline", onPanel)
  self~createPushButton(112, 111, 242, 50, 14, , "Reader", onPanel)
  self~createPushButton(113, 164, 242, 50, 14, , "Journal", onPanel)
  self~createStaticText(120, 220, 244, 130, 10, , "")
  self~createPushButton(IDCANCEL, 365, 242, 50, 14, , "Close")
  self~defineDock(900)
::method initDialog
  expose site
  site = .OodDockSite~new
  site~margins = "4 4 4 34"; site~listener = self
  site~centre~fill(self~newListView(103))
  site~addPanel("views", "Views", "LEFT", 170)~pane~fill(self~newListBox(101), 2)
  site~addPanel("outline", "Outline", "LEFT")~pane~fill(self~newTreeView(102), 2)
  site~addPanel("reader", "Reader", "BOTTOM", 120)~pane~fill(self~newEdit(104), 2)
  site~addPanel("journal", "Journal", "BOTTOM")~pane~fill(self~newEdit(105), 2)
  do v over .array~of("Requests", "Suppliers", "Waiting for approval", "Referred to me"); self~newListBox(101)~add(v); end
  t = self~newTreeView(102); h = t~add("Purchase requests"); t~add( , "Build server"); t~add( , "Desk lamps"); t~expand(h)
  l = self~newListView(103); l~insertColumn(0, "Item", 80); l~insertColumn(1, "Supplier", 110); l~insertColumn(2, "Amount", 50)
  l~addRow(1, , "Build server", "Caledonian Office Supply", 4200); l~addRow(2, , "Desk lamps", "Caledonian Office Supply", 147)
  self~newEdit(104)~setText("The old one takes an hour for each build.")
  self~newEdit(105)~setText("10:02 FIELD saved revision 1")
  self~attachDock(site)
::method dockChanged unguarded
  use arg site
  say site~layoutText
  self~newStatic(120)~setText("Layout kept:" site~layoutText~length "characters")
::method onPanel unguarded
  expose site
  use arg id
  site~open("views outline reader journal"~word(id // 65536 - 109))
::method cancel unguarded
  if self~surfaceTookEscape then return 0
  forward class (super)
