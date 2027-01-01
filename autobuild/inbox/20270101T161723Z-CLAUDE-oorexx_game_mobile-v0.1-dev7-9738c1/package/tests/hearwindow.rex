/* hearwindow.rex -- hearmusic.rex's programme from a game in a window, for the sound of ooDialog's own renderer.  It ends alone.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0. */
g = .Programme~new
w = .GameWindow~new(g, "Hear")
.Closer~new~after(9, w)
w~play
say "provider:" g~was
exit 0
::requires "GameDialog.cls"
::class Programme subclass Game
::attribute was
::attribute n
::method init
  self~init:super(100, 100, "#203040"); self~was = "none"; self~n = 0
::method setup
  s = self~sound
  s~add("L", .GameTone~sweep(440, 440, 2000, 0.5), "MUSIC"); s~add("R", .GameTone~sweep(660, 660, 2000, 0.5), "MUSIC"); s~add("FX", .GameTone~sweep(3000, 3000, 900, 0.04))
::method tick
  use strict arg seconds
  self~n = self~n + 1
  if self~n == 110 then do
    self~was = self~sound~provider~name
    self~sound~playTogether(.array~of("L", "R"), .array~of(0.5, 0.5), .array~of(-1, 1))
  end
  if self~n == 116 then do 20
    self~sound~play("FX")
  end
  if self~n == 190 then do
    self~sound~remove("L"); self~sound~remove("R")
  end
::class Closer
::method after
  use strict arg seconds, window
  reply
  call SysSleep seconds
  window~cancel
