/* breaktest.rex -- the window's thread breaks: the loop must end, not play on behind a dead window.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0. */
w = .BreakWindow~new(.Starfall~new, "Break")
signal on syntax name yes
w~play
say "BREAKTEST 1 failed: the fault was not passed on"
return 1
yes:
call SysSleep 0.5
if w~player~loop~running then say "BREAKTEST 1 failed: the loop plays on"
else say "BREAKTEST 0 failed"
return 0
::requires "GameDialog.cls"
::requires "Starfall.cls"
::class BreakWindow subclass GameWindow
::method initDialog
  self~initDialog:super
  self~player~game~surface~view~on("touch", self, "bad")
  self~start("drive")
::method drive unguarded
  call SysSleep 1
  .Android~inject(self~player~game~surface~view, "touch", "down 5 5")
::method bad unguarded
  raise syntax 98.900 array("the window's thread broke")
