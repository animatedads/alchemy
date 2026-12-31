/* oodeditcheck.rex: ooDialog's native renderer (oodnative.cls): what is typed into an
   entry field reaches the program whole, spaces at the end included, and nothing other
   than what was typed is written into the field afterwards.  (The stand-in cannot say
   whether the same text was written again.)
   The events are those Android's text watcher sends.  Run with OOD_RENDERER=native and
   the stand-in (ANDROIDFAKE=1).
   Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                               */
passed = 0; failed = 0
dialog = .EditCheck~new
dialog~create(10, 10, 180, 60, 'Entry', 'CENTER')
ended = dialog~execute('SHOWTOP')
do line over dialog~results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
if ended == 1 then do; passed = passed + 1; say 'PASS  the dialog ended with OK'; end
else do; failed = failed + 1; say 'FAIL  the dialog ended with OK'; end
say
say 'OODEDITCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class EditCheck subclass UserDialog
::attribute results
::method defineDialog
  self~results = .array~new
  self~createEdit(100, 6, 6, 160, 14)
  self~createPushButton(IDOK, 124, 40, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  self~start('drive')
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method drive unguarded
  signal on any name broke      -- (a fault here must still end the dialog)
  call SysSleep 0.8
  renderer = .js~page~renderer
  native = renderer~dialog(renderer~topDialog)
  view = native~control(100)~view
  field = self~newEdit(100)
  do typed over .array~of('a', 'a ', 'a b', 'a b  ', ' ', '')
    .Android~inject(view, 'change', typed)
    call SysSleep 0.3
    got = field~getText
    self~note(got == typed, 'typed [' || typed || '] the program reads [' || got || ']')
    self~note(view~text == typed | view~text == '', 'typed [' || typed || '] nothing other was written to the field')
  end
  self~ok
  return
broke:
  say 'the driver failed:' condition('C') condition('D') 'at line' sigl
  self~note(.false, 'the driver ran to its end')
  self~ok
