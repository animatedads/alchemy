/* oodmulticheck.rex: ooDialog's native renderer (oodnative.cls): a list box where several
   lines can be chosen.  Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                              */
dialog = .MultiCheck~new
dialog~create(10, 10, 180, 120, 'Several', 'CENTER')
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
say 'OODMULTICHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class MultiCheck subclass UserDialog
::attribute results
::attribute told
::method defineDialog
  self~results = .array~new
  self~told = 0
  self~createListBox(100, 6, 6, 100, 80, 'MULTI NOTIFY')
  self~createPushButton(IDOK, 124, 100, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  self~connectListBoxEvent(100, 'SELCHANGE', 'changed')
  lb = self~newListBox(100)
  lb~add('alpha')
  lb~add('beta')
  lb~add('gamma')
  self~start('drive')
::method changed unguarded
  self~told = self~told + 1
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  lb = self~newListBox(100)
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  list = top~control(100)
  view = list~nativeView
  self~note(\lb~isSingleSelection, 'it is a list of several')
  .Android~inject(view, 'select', 1); call SysSleep 0.3
  .Android~inject(view, 'select', 3); call SysSleep 0.3
  words = self~getControlData(100)
  self~note(words == '1 3', 'two touched lines are chosen:' words)
  self~note(self~told == 2, 'the program was told twice:' self~told)
  .Android~inject(view, 'select', 1); call SysSleep 0.3
  words = self~getControlData(100)
  self~note(words == '3', 'a second touch takes a line out:' words)
  lb~delete(1)
  words = self~getControlData(100)
  self~note(words == '2', 'the mark moves with its line:' words)
  lb~deselectIndex
  words = self~getControlData(100)
  self~note(words == '', 'all cleared:' words)
  self~ok
  return
broke:
  c = condition('O'); say 'the driver failed:' c~code c~message 'at line' c~position
  self~note(.false, 'the driver ran to its end')
  self~ok
