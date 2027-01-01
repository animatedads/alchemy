/* oodkeycheck.rex: ooDialog's native renderer (oodnative.cls): keys of a real keyboard.
   Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                              */
dialog = .KeyCheck~new
dialog~create(10, 10, 200, 160, 'Keys', 'CENTER')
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
say 'OODKEYCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class KeyCheck subclass UserDialog
::attribute results unguarded
::attribute got unguarded
::method defineDialog
  self~results = .array~new
  self~got = ''
  self~createTreeView(101, 6, 6, 180, 60, 'EDIT LINES SHOWSELALWAYS')
  self~createPushButton(IDOK, 144, 140, 50, 14, 'DEFAULT', 'OK')
  self~connectFKeyPress('fkey')
  self~connectKeyPress('letter', '65-90', 'CONTROL')
  self~connectKeyPress('plain', '88', 'NONE')
::method initDialog
  self~connectTreeViewEvent(101, 'KEYDOWN', 'treeKey')
  self~connectTreeViewEvent(101, 'DEFAULTEDIT')
  tv = self~newTreeView(101)
  tv~add('Alpha')
  self~start('drive')
::method fkey unguarded
  use arg key, shift
  self~got = self~got 'F' || (key - 111) shift
::method letter unguarded
  use arg key
  self~got = self~got 'ctrl' key~d2c
::method plain unguarded
  use arg key
  self~got = self~got 'plain' key~d2c
::method treeKey unguarded
  use arg id, key
  if key == 40 then self~got = self~got 'down'
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method key unguarded              -- an Android key code and S, C, A; what it made
  use strict arg code, mods = ''
  self~got = ''
  .Android~inject(.nil, 'hwkey', code mods)
  call SysSleep 0.5
  return self~got~strip
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  said = self~key(135)
  self~note(said == 'F5 0', 'a function key:' said)
  said = self~key(132, 'S')
  self~note(said == 'F2 1', 'with Shift:' said)
  said = self~key(39, 'C')
  self~note(said == 'ctrl K', 'a letter with Control:' said)
  said = self~key(52)
  self~note(said == 'plain X', 'a letter alone:' said)
  self~focusControl(1); call SysSleep 0.3
  said = self~key(20)
  self~note(said == '', 'a key nobody waits for says nothing:' said)
  tv = self~newTreeView(101)
  top = .js~page~renderer~dialog(.js~page~renderer~topDialog)
  .Android~inject(top~control(101)~nativeView, 'select', 1); call SysSleep 0.6
  said = self~key(20)
  self~note(said == 'down', 'the tree with the focus is told KEYDOWN:' said)
  .local~alchemy.android~post('test.answer', 'OK', 'Beta')~flush
  said = self~key(132)
  call SysSleep 0.6
  self~note(tv~itemText(tv~root) == 'Beta', 'F2 edits the chosen label:' tv~itemText(tv~root))
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
