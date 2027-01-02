/* tabsdemo.rex: notes in tabs that close, change their order and say what is not saved.
   Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 2 January 2027. */
.TabsDemo~new~execute("SHOWTOP")
return 0
::requires "OodExtensions.cls"
::class TabsDemo subclass UserDialog inherit OodSurfaceHost
::constant PAGES 6                        -- the edits made in advance: a dialog's controls are made before it opens
::method init
  forward class (super) continue
  self~noAutoDetection
  self~create(10, 10, 260, 150, "Notes", "CENTER")
::method defineDialog
  self~defineSurface(200, 4, 4, 252, 15, "note tabs", 201)
  do i = 1 to self~PAGES; self~createEdit(300 + i, 4, 20, 252, 90, "MULTILINE WANTRETURN VSCROLL HIDDEN"); end
  self~createStaticText(120, 4, 114, 252, 10, , "")
  self~createPushButton(150, 148, 130, 50, 14, , "Save", onSave)
  self~createPushButton(IDCANCEL, 206, 130, 50, 14, , "Close")
::method initDialog
  expose tabs free next
  tabs = .OodTabs~new; tabs~listener = self; tabs~newButton = .true
  free = .array~new; next = 0
  do i = 1 to self~PAGES; free~append(self~newEdit(300 + i)); self~connectEditEvent(300 + i, "CHANGE", onTyped); end
  self~attachSurface(200, tabs, 201)
  do title over .array~of("Shopping", "Build server", "Questions for Friday"); self~note(title); end
::method note unguarded
  expose tabs free next
  use arg title
  if free~isEmpty then do; self~tell("No more than" self~PAGES "notes in this demonstration."); return; end
  next += 1
  t = tabs~add("note"next, title, .array~of(free[1])); free~delete(1)
  tabs~select(t~key)
::method tell unguarded
  use arg words
  say words
  self~newStatic(120)~setText(words)
::method onTyped unguarded
  expose tabs
  if \var("TABS") then return
  t = tabs~selected
  if t \== .nil then t~unsaved = .true
::method onSave unguarded
  expose tabs
  t = tabs~selected
  if t == .nil then return
  t~unsaved = .false; self~tell("Saved:" t~title)
/* ---- what the tabs tell ---- */
::method tabSelected unguarded
  use arg tabs, t
  if t == .nil then self~tell("No note is open."); else self~tell("In front:" t~title)
::method tabClosing unguarded
  use arg tabs, t
  if \t~unsaved then return .true
  return MessageDialog(t~title "is not saved. Close it all the same?", self~hwnd, "Notes", "YESNO", "QUESTION") == 6
::method tabClosed unguarded
  expose free
  use arg tabs, t
  t~controls[1]~setText(""); free~append(t~controls[1])
  say "closed:" t~title
::method tabsMoved unguarded
  use arg tabs
  self~tell("The order now:" tabs~order)
::method tabNew unguarded
  expose next
  self~note("Note" next + 1)
::method cancel unguarded
  if self~surfaceTookEscape then return 0
  forward class (super)
