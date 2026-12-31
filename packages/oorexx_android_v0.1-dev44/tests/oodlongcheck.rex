/* oodlongcheck.rex: ooDialog's native renderer (oodnative.cls): a long press is the right
   button.  Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                              */
dialog = .LongCheck~new
dialog~create(10, 10, 200, 160, 'Long press', 'CENTER')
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
say 'OODLONGCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class LongCheck subclass UserDialog
::attribute results unguarded
::attribute got unguarded
::method defineDialog
  self~results = .array~new
  self~got = ''
  self~createListView(100, 6, 6, 180, 60, 'REPORT SHOWSELALWAYS')
  self~createTreeView(101, 6, 70, 180, 60, 'LINES SHOWSELALWAYS')
  self~createPushButton(IDOK, 144, 140, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  self~connectListViewEvent(100, 'GETINFOTIP', 'tip', .true)
  lv = self~newListView(100)
  lv~insertColumn(0, 'Name', 120)
  lv~addRow( , , 'one')
  lv~addRow( , , 'two')
  tv = self~newTreeView(101)
  tv~add('Alpha')
  self~connectButtonEvent(IDOK, 'CLICKED', 'finish')
  self~start('drive')
::method tip unguarded
  use arg id, item
  self~got = self~got 'tip' item
  return 'Row' item
::method context unguarded
  use arg hwnd, x, y
  self~got = self~got 'context' (x > 0) (y > 0)
::method finish unguarded
  self~ok
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method long unguarded
  use strict arg view, line
  self~got = ''
  .Android~inject(view, 'long', line)
  call SysSleep 0.5
  return self~got~strip
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  top = .js~page~renderer~dialog(.js~page~renderer~topDialog)
  lv = self~newListView(100)
  tv = self~newTreeView(101)
  list = top~control(100)~nativeView
  said = self~long(list, 2)
  self~note(said == 'tip 1', 'a row gives its info tip:' said)
  self~note(lv~selected == 1, 'and is the chosen row:' lv~selected)
  menu = .PopupMenu~new
  menu~insertItem(5, 5, 'Open')
  menu~connectContextMenu('context', self~hwnd, self)
  said = self~long(list, 1)
  self~note(said == 'context 1 1', 'a row asks for the context menu:' said)
  said = self~long(top~control(101)~nativeView, 1)
  self~note(said == 'context 1 1' & tv~selected == tv~root, 'so does a tree item, chosen first:' said)
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
