/* renderersound.rex -- a game in a window of this machine's ooDialog: its sounds through the renderer itself.
   It plays for eight seconds and ends alone.  Listen, or record the sound card's monitor.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                    */
g = .Sounding~new
w = .GameWindow~new(g, "Sounds")
.Closer~new~after(8, w)
w~play
say "RENDERERSOUND provider" g~was "ticks" g~ticks "passed over:" g~sound~tried~makeString("L", "; ")
exit 0
::requires "GameDialog.cls"
::class Sounding subclass Game
::attribute ticks
::attribute was
::method init
  self~init:super(100, 100, "#203040")
  self~ticks = 0; self~was = ""
::method setup
  self~sound~add("LEFT", .GameTone~sweep(440, 440, 300))
  self~sound~add("TUNE", .GameTone~tune("C5 150 E5 150 G5 150"))
  self~stage~box(10, 10, 30, 30, "#ffcc00")
::method tick
  use strict arg seconds
  self~ticks = self~ticks + 1
  n = self~ticks
  if self~sound~provider~name \== "silent" then self~was = self~sound~provider~name
  if n == 45 then self~sound~loop("TUNE", 0.3)
  if n == 90 then self~sound~stop("TUNE")
  if n == 105 | n == 120 then self~sound~play("LEFT", 1, -1)
::class Closer
::method after
  use strict arg seconds, window
  reply
  call SysSleep seconds
  window~cancel
