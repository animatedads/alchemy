/* oodrevealcheck.rex: ooDialog's native renderer (oodnative.cls): rows brought into view,
   a control's own font, the active dialog and F1.  Run with OOD_RENDERER=native and the
   stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
dialog = .RevealCheck~new
dialog~create(10, 10, 200, 170, 'Rows', 'CENTER')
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
say 'OODREVEALCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class RevealCheck subclass UserDialog
::attribute results unguarded
::attribute got unguarded
::method defineDialog
  self~results = .array~new
  self~got = ''
  self~createListBox(100, 6, 6, 80, 40)
  self~createListView(101, 100, 6, 90, 40, 'REPORT')
  self~createTreeView(102, 6, 50, 80, 40, 'LINES')
  self~createEdit(103, 100, 50, 90, 12)
  self~createPushButton(IDOK, 144, 150, 50, 14, 'DEFAULT', 'OK')
  self~connectActivate('active')
  self~connectHelp('helped')
::method initDialog
  expose deep
  lv = self~newListView(101)
  lv~insertColumn(0, 'Name', 80)
  tv = self~newTreeView(102)
  do i = 1 to 30
    self~newListBox(100)~add('line' i)
    lv~addRow( , , 'row' i)
  end
  root = tv~add('Root')
  do i = 1 to 20
    deep = tv~add( , 'item' i)
  end
  self~start('drive')
::method active unguarded
  use arg flag
  self~got = self~got flag
  return .false
::method helped unguarded
  use arg id, type
  self~got = self~got 'help' id type
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method rule unguarded
  use strict arg top, id, name
  return .Android~ask('view.get', top~control(id)~nativeView~id, 'rule.'name)
::method drive unguarded
  expose deep
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  self~note(self~got~strip == 'ACTIVE', 'the dialog shown is the active one:' self~got)
  self~note(self~rule(top, 101, 'reveal') == '', 'filling a list moves nothing')
  lb = self~newListBox(100)
  lb~makeFirstVisible(12)
  self~note(self~rule(top, 100, 'reveal') == '12 top' & lb~getFirstVisible == 12, 'a list box goes to a line:' lb~getFirstVisible)
  lv = self~newListView(101)
  lv~addRow( , , 'the newest')
  lv~ensureVisible(30)
  call SysSleep 0.4
  said = self~rule(top, 101, 'reveal')
  self~note(said == '31 near', 'the newest row of a list-view is brought into view:' said)
  tv = self~newTreeView(102)
  tv~ensureVisible(deep)
  call SysSleep 0.4
  said = self~rule(top, 102, 'reveal')
  self~note(said == '21 near', 'a tree opens to show an item:' said)
  font = self~createFontEx('Courier New', 10)
  self~setControlFont(103, font)
  self~note(top~control(103)~fontPoints == 10, 'a control has its own font:' top~control(103)~fontPoints)
  self~got = ''
  .Android~inject(.nil, 'hwkey', '131 '); call SysSleep 0.4
  self~note(self~got~strip == 'help 100 WINDOW', 'F1 asks for help, for the control with the focus:' self~got)
  self~got = ''
  other = .Other~new
  other~create(20, 20, 100, 60, 'Other', 'CENTER')
  other~popup('SHOWTOP')
  call SysSleep 1
  self~note(self~got~strip == 'INACTIVE', 'another dialog makes this one inactive:' self~got)
  self~got = ''
  other~ok
  call SysSleep 0.8
  self~note(self~got~strip == 'ACTIVE', 'and its end makes it active again:' self~got)
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel

::class Other subclass UserDialog
::method defineDialog
  self~createPushButton(IDOK, 40, 40, 50, 14, 'DEFAULT', 'OK')
