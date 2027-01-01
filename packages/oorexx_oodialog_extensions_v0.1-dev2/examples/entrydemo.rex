/* entrydemo.rex: a purchase request with number boxes and dates that can be empty.
   Copyright (c) 2026-2027 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 January 2027. */
parse arg today                           -- (the screen test: a day to take for today)
.EntryDemo~new(today)~execute("SHOWTOP")
return 0
::requires "OodExtensions.cls"
::class EntryDemo subclass UserDialog inherit OodEntryHost
::method init
  expose today
  use arg today
  forward class (super) array () continue
  self~noAutoDetection
  self~create(10, 10, 230, 168, "Purchase request", "CENTER")
::method defineDialog
  y = 8
  do f over .array~of(.array~of(100, "Quantity"), .array~of(110, "Price of one"), .array~of(120, "Needed by"), .array~of(130, "Ordered on"))
    self~createStaticText(-1, 8, y + 2, 50, 10, , f[2])
    w = 70
    if f[1] >= 120 then do; w = 54; self~createPushButton(f[1] + 1, 118, y, 14, 12, , "..."); end
    self~createEdit(f[1], 62, y, w, 12, "AUTOSCROLLH")
    self~createStaticText(f[1] + 2, 62, y + 14, 160, 10, , "")
    y += 30
  end
  self~createStaticText(140, 8, 132, 214, 10, , "")
  self~createPushButton(150, 118, 148, 50, 14, "DEFAULT", "Save", onSave)
  self~createPushButton(IDCANCEL, 172, 148, 50, 14, , "Close")
::method initDialog
  expose quantity price due ordered today
  quantity = self~attachNumber(100, .OodNumberBox~new("Quantity", 0, 1, 1000), 102); quantity~needed = .true
  price = self~attachNumber(110, .OodNumberBox~new("Price", 2, 0), 112); price~unit = "GBP"; price~group = ","; price~step = 0.5; price~needed = .true
  due = self~attachDate(120, .OodDateField~new("Needed by"), 121, 122)
  ordered = self~attachDate(130, .OodDateField~new("Ordered on"), 131, 132)
  if today \== "" then do; due~today = today; ordered~today = today; end
  do f over self~entries; f~listener = self; end
  quantity~value = 3
::method entryChanged unguarded
  expose quantity price
  use arg field
  v = field~value
  if v == .nil then v = "(empty)"
  say field~title":" v
  if quantity~value \== .nil, price~value \== .nil then self~newStatic(140)~setText("In all" price~show(quantity~value * price~value))
::method onSave unguarded
  if \self~entriesGood then do
    say "not saved"
    return
  end
  line = "saved"
  do f over self~entries
    v = f~value
    if v == .nil then v = "(empty)"
    line = line "|" f~title v
  end
  say line
