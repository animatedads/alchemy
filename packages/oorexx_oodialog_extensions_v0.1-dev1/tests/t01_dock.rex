/* t01_dock.rex: the docking model without a dialog: where everything is put, and that the area is always filled.
   Copyright (c) 2026-2027 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
.local~bad = 0; .local~n = 0
s = .OodDockSite~new; rec = .Recorder~new; s~placer = rec; ear = .Ear~new; s~listener = ear
c = .Thing~new("c"); s~centre~fill(c)
v = .Thing~new("v"); s~addPanel("views", "Views", "LEFT", 200)~pane~fill(v)
o = .Thing~new("o"); s~addPanel("outline", "Outline", "LEFT")~pane~fill(o)
r = .Thing~new("r"); s~addPanel("read", "Reader", "BOTTOM", 150)~pane~fill(r)
s~layoutClient(800, 600)
call is "left panel", rec[v], "0 22 200 578"
call is "centre", rec[c], "206 0 594 444"
call is "bottom panel", rec[r], "206 472 594 128"
call is "the one behind is hidden", v~seen o~seen r~seen, "1 0 1"
s~activate("outline"); call is "turned", v~seen o~seen rec[o], "0 1 0 22 200 578"
s~dock("outline", "right"); call is "docked at the right", rec[o] "|" rec[c], "620 22 180 578 | 206 0 408 444"
call is "its old side shows the other", v~seen, 1
s~side("LEFT")~moveBarTo(260); s~relayout; call is "the left bar dragged", rec[v], "0 22 260 578"
s~side("RIGHT")~moveBarTo(500); s~relayout; call is "the right bar dragged", rec[o], "506 22 294 578"
s~side("BOTTOM")~moveBarTo(400); s~relayout; call is "the bottom bar dragged", rec[r]~word(2) rec[r]~word(4), "428 172"
s~side("LEFT")~moveBarTo(3); s~relayout; call is "not under the least size", rec[v]~word(3), 60
s~fold("left"); call is "folded", v~seen s~side("LEFT")~rect[3], "0 22"
s~unfold("left"); call is "unfolded", v~seen rec[v]~word(3), "1 60"
s~close("read"); call is "closed: the centre has the room", r~seen rec[c]~word(4), "0 600"
keep = s~layoutText
call is "a line to keep", keep, "LEFT:60:0:views:views;RIGHT:294:0:outline:outline;TOP:180:0::;BOTTOM:194:0::;CLOSED:read@BOTTOM"
s~open("read"); s~dock("views", "TOP"); call is "told of each change", ear~n > 6, 1
call is "the line used again", s~useLayout(keep) (s~layoutText == keep), "1 1"
do wrong over .array~of("", "LEFT:1", keep";LEFT:60:0::views", keep~changeStr("60", "-5"), keep~changeStr("LEFT", "INSIDE"), keep~changeStr("read@BOTTOM", "read@NOWHERE"), keep~changeStr("294", "x"))
  call is "a bad line changes nothing ("wrong~left(20)")", s~useLayout(wrong) (s~layoutText == keep), "0 1"
end
call is "a panel the program no longer has", s~useLayout(keep~changeStr("views:views", "views:views,old")) (s~layoutText == keep), "1 1"
-- dragging: the empty sides show, the pointer chooses
s~dragStart(s~panel("views")); call is "strips while dragging", s~side("TOP")~rect[4] s~side("BOTTOM")~rect[4], "26 26"
call is "the side under the pointer", s~sideAt(400, 5) s~sideAt(400, 590) s~sideAt(790, 300) s~sideAt(400, 300)"|", "TOP BOTTOM RIGHT |"
s~dragEnd(.false); call is "let be", s~layoutText == keep, 1
-- whatever is asked, the parts never overlap and never leave the area
call random 1, 2, 4711
names = "views outline read"; sides = "LEFT RIGHT TOP BOTTOM"
do i = 1 to 400
  name = names~word(random(1, 3)); side = sides~word(random(1, 4))
  select case random(1, 7)
    when 1, 2 then s~dock(name, side)
    when 3 then s~close(name)
    when 4 then s~open(name)
    when 5 then s~fold(side)
    when 6 then s~unfold(side)
    otherwise s~side(side)~moveBarTo(random(0, 900)); s~relayout
  end
  w = random(150, 900); h = random(150, 700); s~layoutClient(w, h)
  sum = rec[c]~word(3) * rec[c]~word(4)
  do e over s~splits
    q = e~rect; sum += q[3] * q[4]
    if q[1] < 0 | q[2] < 0 | q[3] < 0 | q[4] < 0 | q[1] + q[3] > w | q[2] + q[4] > h then leave i
  end
  if sum \= w * h then leave
end
call is "400 random changes and sizes: the area is filled exactly", i, 401
say .n "checks," .bad "failed"
exit .bad > 0
is: procedure
  use arg what, got, want
  .local~n = .n + 1
  if got = want then return
  .local~bad = .bad + 1
  say "FAILED" what": got ["got"], want ["want"]"
  return
::requires "OodDock.cls"
::class Recorder
::method init; expose t; t = .identityTable~new
::method place; expose t; use arg item, x, y, w, h; t[item] = x y w h
::method "[]"; expose t; use arg item; return t[item]
::class Thing
::attribute seen
::method init; self~seen = "?"
::method show; self~seen = 1
::method hide; self~seen = 0
::class Ear
::attribute n
::method init; self~n = 0
::method dockChanged; self~n += 1
