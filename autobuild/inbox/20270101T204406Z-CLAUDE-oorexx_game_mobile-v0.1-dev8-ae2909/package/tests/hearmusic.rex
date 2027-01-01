/* hearmusic.rex -- for tests/hearmusic.sh: a bar of music of two layers (left and right) begun together, and twenty effects over it.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0. */
s = .GameSound~new
s~add("L", .GameTone~sweep(440, 440, 2000, 0.5), "MUSIC"); s~add("R", .GameTone~sweep(660, 660, 2000, 0.5), "MUSIC")
s~add("FX", .GameTone~sweep(3000, 3000, 900, 0.04))

say "provider:" s~openBest
call SysSleep 0.7
s~playTogether(.array~of("L", "R"), .array~of(0.5, 0.5), .array~of(-1, 1))
call SysSleep 0.2
do 20
  s~play("FX")
end
call SysSleep 2.3
s~remove("L"); s~remove("R")
call SysSleep 0.3
s~close
exit 0
::requires "GameSound.cls"
