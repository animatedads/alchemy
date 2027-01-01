/* marble3d.rex OUT -- Marble as it is seen in 3D: its commands for ood3d, written to OUT, for the
   real core to draw (marble3d.c).  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0. */
parse arg out
c = .Checks~new("MARBLE3D")
g = .Marble~new; g~setup
s = g~surfaceFor(.nil, "the control")
c~true("there is a 3D view", g~seen3D)
g~touch~~post("DOWN", 0, 200, 300)~~post("MOVE", 0, 230, 240)
f = .stream~new(out)
f~open("write replace")
size = 0; last = ""
do 24
  g~step(1 / 30)
  s~show(g~stage, 33)
end
n = 0
do batch over s~view~batches
  f~lineout(batch)
  n = n + 1
  if n > 1 then size = max(size, batch~makeArray("0a"x)~items)
end
f~close
c~true("a later frame is small: at most" size "lines", size <= 22)
c~is("faults", s~faults, "")
exit c~end
::requires "check.cls"
::requires "Marble.cls"
