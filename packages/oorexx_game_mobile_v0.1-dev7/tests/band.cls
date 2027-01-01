/* band.cls -- a music player for tests: a thread of its own that reads the game's mood and plays layers, far more often than music would.
   It is also the smallest example of such a player.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0. */
::requires "GameSound.cls"
::class Band public
::attribute bars get unguarded
::attribute events get unguarded
::method init
  expose playing bars events
  playing = .false; bars = 0; events = 0
::method start unguarded
  expose playing bars
  use strict arg game
  sound = game~sound
  sound~add("LOW", .GameTone~sweep(110, 110, 150, 0.2), "MUSIC"); sound~add("HIGH", .GameTone~sweep(440, 440, 150, 0.2), "MUSIC")
  playing = .true
  reply
  do while playing
    danger = game~mood~danger
    if danger == .nil then danger = 0    -- (a game says only what it wants)
    sound~playTogether(.array~of("LOW", "HIGH"), .array~of(0.3, 0.3 * danger))
    bars = bars + 1
    call SysSleep 0.15
  end
::method event unguarded
  expose events
  use strict arg word, value
  events = events + 1
::method stop unguarded
  expose playing
  playing = .false
