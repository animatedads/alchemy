/* oodplaces.rex: where the controls of an ooDialog program stand on a phone's screen, in
   ooDialog's NATIVE renderer on the stand-in.  The program is started; when its dialogs
   stand still their controls' places are read back as Android was told them, upright and
   then turned.  Each fault is a line:
     PLACE <screen> <fault> <what>
   faults: OUTSIDE   a control (partly) outside its dialog     (more than 2 dp)
           OVER      two controls on each other that the program did not put on each other
           NOSIZE    a control with no width or no height
           CUT       a text wider than its button, box or one-line label
           SMALL     a text smaller than 9 sp
           BIG       a dialog larger than the screen
   usage (stand-in, OOD_RENDERER=native ANDROIDFAKE=1, ANDROIDFAKE_ROOT="720 1360"):
     hosttest FILES oodplaces.rex --dir DIR --arg PROGRAM.rex
   The last line: PLACES dialogs D controls C faults F measured M (M: the places read, both
   ways up; "PLACES BROKE" before it if there were controls and none was read)
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                  */
parse arg program
watch = .PlaceWatch~new
watch~start("run")
signal on any name broke
call (program~strip)
watch~report
return 0
broke:
  what = condition("O")
  if what~hasIndex("MESSAGE") then what = what~message "(line" what~position "of" what~program || ")"
  else what = condition("D")
  say "PROGRAM ERROR" condition("C") what
  watch~report
  return 1

::class PlaceWatch
::method init
  expose dialogs controls faults done measured
  measured = 0; dialogs = 0; controls = 0; faults = 0; done = .false
::method report
  expose dialogs controls faults done measured
  if done then return
  done = .true
  if controls > 0 & measured == 0 then say "PLACES BROKE no control's place was read"
  say "PLACES dialogs" dialogs "controls" controls "faults" faults "measured" measured
::method renderer
  page = .local~alchemy.js
  if page == .nil then return .nil
  if page~page == .nil then return .nil
  return page~page~renderer
::method run unguarded
  signal on any name broke
  count = -1; still = 0
  do 60 until still >= 6            -- the dialogs stand still for a second and a half
    call SysSleep 0.25
    r = self~renderer
    if r == .nil then iterate
    now = 0
    do key over r~keys
      d = r~dialog(key)
      if d \== .nil then if d~shown then now = now + 1 + d~all~items * 100
    end
    if now > 0 & now == count then still = still + 1
    else still = 0
    count = now
  end
  if r \== .nil then if r~keys~items > 0 then do
    self~look(r, "upright")
    self~pages(r)
    size = .local~alchemy.android~rootSize
    .local~alchemy.android~post("test.root", size[2], size[1])~flush
    call SysSleep 1
    self~look(r, "turned")
  end
  self~report
  do 12                             -- Back closes the top dialog
    r = self~renderer
    if r == .nil then leave
    if r~keys~items == 0 then leave
    .local~alchemy.android~inject(.nil, "back")
    call SysSleep 0.3
  end
  return
broke:
  say "PLACES BROKE" condition("C") condition("D") condition("O")~message "line" sigl
  self~report
/* every page of every tab, one after another: each is touched as a finger does */
::method pages
  use strict arg r
  d = r~dialog(r~topDialog)
  if d == .nil then return
  do c over d~all
    if c~kind \== "TAB" then iterate
    do i = 2 to 20
      button = c~tabButton(i)
      if button == .nil then leave
      .local~alchemy.android~inject(button, "click")
      call SysSleep 0.8
      self~look(r, "page" || i)
    end
    button = c~tabButton(1)
    if button \== .nil then do
      .local~alchemy.android~inject(button, "click")
      call SysSleep 0.5
    end
  end
::method fault
  expose faults told
  use strict arg screen, kind, what
  if \var("told") then told = .set~new
  way = "upright"                    -- (the pages are looked at upright: what stays is told once)
  if screen == "turned" then way = screen
  if told~hasIndex(way kind what) then return
  told~put(way kind what)
  faults = faults + 1
  say "PLACE" screen kind what
::method placeOf                     -- left, top, wide, high in dp as Android was told; .nil if it was not
  use strict arg view
  signal on syntax name none
  parse value .local~alchemy.android~ask("view.get", view~id, "rule.place") with x y w h .
  if \x~datatype("N") then return .nil
  density = .local~alchemy.android~density
  x = x / density; y = y / density; w = w / density; h = h / density
  factor = .local~alchemy.android~ask("view.get", view~id, "rule.scale")
  if factor~datatype("N") then do; w = w * factor; h = h * factor; end
  turned = .local~alchemy.android~ask("view.get", view~id, "rule.turn")
  if turned == 90 | turned == 270 then return .array~of(x + (w - h) / 2, y + (h - w) / 2, h, w)
  return .array~of(x, y, w, h)
none:
  return .nil
::method cross                       -- how much two rectangles lie on each other, across and down
  use strict arg a, b
  return .array~of(min(a[1] + a[3], b[1] + b[3]) - max(a[1], b[1]), min(a[2] + a[4], b[2] + b[4]) - max(a[2], b[2]))
::method name
  use strict arg c
  return c~kind c~id "'"c~shownText~string~changeStr("0a"x, " ")~left(24)~strip"'"
::method look
  expose dialogs controls measured
  use strict arg r, screen
  root = r~rootDp
  do key over r~keys
    d = r~dialog(key)
    if d == .nil then iterate
    if \d~shown then iterate
    if screen == "upright" then dialogs = dialogs + 1
    if d~host == .nil then if d~wide > root[1] + 1 | d~viewHigh + d~bar > root[2] + 1 then self~fault(screen, "BIG", "dialog '"d~caption"'" d~wide "x" d~high "on" root[1] "x" root[2])
    if d~viewHigh < d~high then say "PLACENOTE" screen "scrolled: dialog '"d~caption"'" d~viewHigh "of" d~high
    if d~sp < 9 then self~fault(screen, "SMALL", "dialog '"d~caption"'" d~sp "sp")
    shown = .array~new
    do c over d~all
      if screen == "upright" then controls = controls + 1
      if \c~isShown then iterate
      if "GROUP FRAME UPDOWN TOOLTIP"~wordPos(c~kind) > 0 then iterate
      box = self~placeOf(c~nativeView)
      if box == .nil then iterate
      measured = measured + 1
      if box[3] < 1 | box[4] < 1 then do
        if c~shownText \== "" | "STATIC"~wordPos(c~kind) == 0 then self~fault(screen, "NOSIZE", self~name(c) box[3] "x" box[4])
        iterate
      end
      if box[1] < -2 | box[2] < -2 | box[1] + box[3] > d~wide + 2 | box[2] + box[4] > d~high + 2 then
        self~fault(screen, "OUTSIDE", self~name(c) box[1]~format(, 0) box[2]~format(, 0) (box[1] + box[3])~format(, 0) (box[2] + box[4])~format(, 0) "in" d~wide d~high)
      if "BUTTON CHECK RADIO STATIC"~wordPos(c~kind) > 0 & c~shownText~pos("0a"x) == 0 & \c~hasBitmap then do
        room = box[3]
        if "CHECK RADIO"~wordPos(c~kind) > 0 then room = room - min(26, box[4])     -- (Android's box or ring)
        size = c~fittedSize
        if size == .nil then size = d~sp
        need = r~measureDp(c~shownText, size)      -- (the stand-in measures every letter as wide as the mean of A to z
        need[1] = need[1] * 0.85                   --  and a to z, which ordinary words are not)
        lines = max(1, (box[4] / need[2])~trunc)
        if need[1] > room * lines + 2 then self~fault(screen, "CUT", self~name(c) "needs" need[1]~format(, 0) "has" (room * lines)~format(, 0))
      end
      shown~append(.array~of(c, box))
    end
    do i = 1 to shown~items
      do j = i + 1 to shown~items
        a = shown[i]; b = shown[j]
        if a[1]~kind == "TAB" | b[1]~kind == "TAB" | a[1]~kind == "REBAR" | b[1]~kind == "REBAR" then iterate
        on = self~cross(a[2], b[2])
        if on[1] <= 4 | on[2] <= 4 then iterate
        ua = a[1]~unitBox; ub = b[1]~unitBox
        if ua \== .nil & ub \== .nil then do
          was = self~cross(ua, ub)
          if was[1] > 0 & was[2] > 0 then iterate          -- the program's own doing
        end
        self~fault(screen, "OVER", self~name(a[1]) "and" self~name(b[1]) on[1]~format(, 0) "x" on[2]~format(, 0))
      end
    end
  end
::method module_version
  return "0.1-dev49"
::method module_lastChanged
  return "2026-12-31"
