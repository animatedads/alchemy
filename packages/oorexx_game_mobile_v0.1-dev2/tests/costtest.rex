/* costtest.rex -- what one frame of a moving scene costs, by both of a phone's ways.
   100 sprites, 30 of them moving.  Times are this machine's: compare the two, not with a phone.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.                                */
g = .CostGame~new
w = .CostWindow~new(g, "Cost")
w~play
return 0
::requires "GameDialog.cls"
::class CostGame subclass Game
::method init
  self~init:super(360, 600, "#101830", 30)
::attribute moving unguarded
::method setup
  self~moving = .array~new
  do i = 1 to 100
    s = self~stage~box(i * 3, i * 5, 12, 12, "#40c0ff")
    if i <= 30 then self~moving~append(s)
  end
::class CostWindow subclass GameWindow
::method initDialog
  self~initDialog:super
  self~start("measure")
::method measure unguarded
  signal on syntax name broke
  call SysSleep 0.5
  self~player~loop~stop
  g = self~player~game; clock = .GameTime~new
  numeric digits 18
  n = 100
  began = clock~now
  do i = 1 to n
    do s over g~moving
      s~moveBy(1, 1)
    end
    g~surface~show(g~stage, 33)
  end
  say "COST" g~surface~name ((clock~now - began) / n / 1000)~format(, 2) "ms a frame (100 sprites, 30 moving)"
  self~cancel
  return
broke:
  say "measure broke: rc" rc "line" sigl condition("C") condition("D") condition("O")~message
  self~cancel
