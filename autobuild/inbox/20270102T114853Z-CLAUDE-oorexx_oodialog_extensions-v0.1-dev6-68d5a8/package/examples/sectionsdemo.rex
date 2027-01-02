/* sectionsdemo.rex: a job sheet in three sections that fold; the window gets lower with it.
   Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 2 January 2027. */
.JobSheet~new~execute("SHOWTOP")
return 0
::requires "OodExtensions.cls"
::class JobSheet subclass UserDialog inherit OodSurfaceHost
::method init
  forward class (super) continue
  self~noAutoDetection
  self~create(10, 10, 240, 196, "Job sheet", "CENTER")
::method defineDialog
  self~defineSurface(200, 4, 4, 232, 14, "customer heading", 201)
  self~createStaticText(301, 12, 24, 50, 10, , "Name"); self~createEdit(101, 66, 22, 166, 12, "AUTOSCROLLH")
  self~createStaticText(302, 12, 40, 50, 10, , "Telephone"); self~createEdit(102, 66, 38, 166, 12, "AUTOSCROLLH")
  self~defineSurface(210, 4, 56, 232, 14, "site heading", 211)
  self~createStaticText(303, 12, 76, 50, 10, , "Address"); self~createEdit(103, 66, 74, 166, 12, "AUTOSCROLLH")
  self~createCheckBox(104, 66, 90, 120, 11, , "There is a dog")
  self~defineSurface(220, 4, 106, 232, 14, "work heading", 221)
  self~createEdit(105, 12, 124, 220, 44, "MULTILINE WANTRETURN VSCROLL")
  self~createPushButton(150, 130, 176, 50, 14, "DEFAULT", "Save", onSave)
  self~createPushButton(IDCANCEL, 186, 176, 50, 14, , "Close")
::method initDialog
  expose parts
  parts = .OodSections~new(self); parts~shrink = .true
  s = parts~add("customer", "Customer", 200, 201, .array~of(self~newStatic(301), self~newEdit(101), self~newStatic(302), self~newEdit(102)))
  s~note = "needed"
  parts~add("site", "Site", 210, 211, .array~of(self~newStatic(303), self~newEdit(103), self~newCheckBox(104)))
  parts~add("work", "Work done", 220, 221, .array~of(self~newEdit(105)))
  parts~below = .array~of(self~newPushButton(150), self~newPushButton(2))
  parts~listener = self
::method sectionFolded unguarded
  use arg parts, s
  say s~title word("open folded", s~isFolded + 1) "- folded:" "["parts~folded"]"
::method onSave unguarded
  expose parts
  if self~newEdit(101)~getText == "" then do
    parts~unfold("customer")
    self~newEdit(101)~assignFocus
    say "the name is needed"
    return
  end
  say "saved for" self~newEdit(101)~getText
