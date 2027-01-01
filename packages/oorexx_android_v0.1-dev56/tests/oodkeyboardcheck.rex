/* oodkeyboardcheck.rex: ooDialog's native renderer (oodnative.cls): what the phone's keyboard
   does to a dialog.  Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
dialog = .KeyboardCheck~new
dialog~create(10, 10, 160, 150, 'Keyboard', 'CENTER')
ended = dialog~execute('SHOWTOP')
passed = 0; failed = 0
do line over dialog~results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
if ended == 1 then do; passed = passed + 1; say 'PASS  the dialog ended with OK'; end
else do; failed = failed + 1; say 'FAIL  the dialog ended with OK'; end
say
say 'OODKEYBOARDCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class KeyboardCheck subclass UserDialog
::attribute results unguarded
::method defineDialog
  self~results = .array~new
  self~createEdit(100, 6, 6, 140, 12)
  self~createEdit(101, 6, 110, 140, 12)
  self~createPushButton(IDOK, 100, 130, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  self~start('drive')
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method screen unguarded
  use strict arg wide, high
  .Android~post('test.root', wide, high)~flush
  call SysSleep 0.8
::method sight unguarded               -- how often a control was asked to come into sight
  use strict arg top, id
  times = .Android~ask('view.get', top~control(id)~nativeView~id, 'rule.intoview')
  if times == '' then return 0
  return times
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  self~screen(720, 1360)                             -- 360 by 680 dp
  sp = top~sp; wide = top~wide; high = top~high; at = top~topNow
  .Android~inject(top~control(101)~nativeView, 'focus', 1)
  call SysSleep 0.4
  before = self~sight(top, 101)
  other = self~sight(top, 100)
  self~screen(720, 500)                              -- the keyboard: 250 dp are left
  self~note(top~sp == sp & top~wide == wide & top~high == high, 'the keyboard changes no size:' sp wide high)
  self~note(top~topNow + top~bar + top~viewHigh <= 250, 'the dialog is above it:' top~topNow top~viewHigh)
  self~note(top~viewHigh < top~high, 'what has no room is scrolled:' top~viewHigh 'of' high)
  self~note(self~sight(top, 101) == before + 1, 'the box that is typed in comes into sight')
  self~note(self~sight(top, 100) == other, 'and no other')
  me = self~windowRect
  self~note(abs(me~top - top~topNow) <= 1, 'the program is told where the dialog is now:' me~top)
  self~screen(720, 1360)
  self~note(top~topNow == at & top~viewHigh == high, 'the keyboard gone, all is as it was:' top~topNow)
  parse value renderer~screen with across down
  self~screen(720, 500)
  parse value renderer~screen with across2 down2
  self~note(down == down2, 'the size of the screen is that without the keyboard:' down2)
  self~screen(1360, 720)
  self~note(top~topNow + top~bar + top~viewHigh <= 360, 'a turn of the screen is not a keyboard:' top~viewHigh)
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
