/* testsheet.rex: an engineer's test sheet: readings judged against their limits, and a signature.
   The limits are made up for the demonstration and come from no standard.
   Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 January 2027. */
.TestSheet~new~execute("SHOWTOP")
return 0
::requires "OodExtensions.cls"
::class TestSheet subclass UserDialog inherit OodEntryHost OodSurfaceHost
::method init
  expose rows
  forward class (super) continue
  self~noAutoDetection
  -- what, unit, places, at least, at most, the limit in words
  rows = .array~of(.array~of("Insulation", "MOhm", 2, 1, .nil, "1 or more"), .array~of("Earth bond", "Ohm", 3, .nil, 0.1, "0.1 or less"), .array~of("Trip time", "ms", 0, .nil, 300, "300 or less"))
  self~create(10, 10, 250, 200, "Test sheet", "CENTER")
::method defineDialog
  expose rows
  do i = 1 to rows~items
    y = 8 + (i - 1) * 30
    self~createStaticText(-1, 8, y + 2, 50, 10, , rows[i][1])
    self~createEdit(100 + i, 62, y, 60, 12, "AUTOSCROLLH")
    self~createStaticText(-1, 128, y + 2, 50, 10, , rows[i][6])
    self~createStaticText(120 + i, 184, y + 2, 60, 10, , "")
    self~createStaticText(110 + i, 62, y + 14, 182, 10, , "")
  end
  self~createStaticText(-1, 8, 100, 234, 10, , "Also >200, <0.01, N/A. Signature of the engineer:")
  self~defineSurface(200, 8, 112, 234, 48, "signature")
  self~createStaticText(140, 8, 164, 234, 10, , "")
  self~createPushButton(150, 138, 180, 50, 14, "DEFAULT", "Save", onSave)
  self~createPushButton(IDCANCEL, 192, 180, 50, 14, , "Close")
::method initDialog
  expose rows boxes sign
  boxes = .array~new
  do i = 1 to rows~items
    box = self~attachNumber(100 + i, .OodReadingBox~new(rows[i][1], rows[i][3], 0), 110 + i)
    box~unit = rows[i][2]; box~needed = .true; box~listener = self
    boxes~append(box)
  end
  sign = .OodSignBox~new("The sheet"); sign~needed = .true
  self~attachSurface(200, sign, 0)
::method verdict unguarded
  expose rows boxes
  use arg i
  if boxes[i]~value == .nil then return ""
  ok = boxes[i]~meets(rows[i][4], rows[i][5])
  if ok == .nil then return "not decided"
  if ok then return "pass"
  return "FAIL"
::method entryChanged unguarded
  expose rows boxes
  use arg field
  i = boxes~index(field)
  self~newStatic(120 + i)~setText(self~verdict(i))
  say field~title":" field~value "-" self~verdict(i)
::method onSave unguarded
  expose rows boxes sign
  self~newStatic(140)~setText("")
  if \self~entriesGood then do; say "not saved"; return; end
  if sign~problem \== "" then do; self~newStatic(140)~setText(sign~problem); say "not signed"; return; end
  do i = 1 to rows~items; say "saved" rows[i][1] boxes[i]~value self~verdict(i); end
  say "signed in" sign~strokeCount "stroke"
