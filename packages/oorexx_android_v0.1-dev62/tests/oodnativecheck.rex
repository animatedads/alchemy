/* oodnativecheck.rex: ooDialog's native renderer (oodnative.cls), stage 2, without a finger.
   A dialog with the larger controls is made through ooDialog itself; a second thread then
   does what a user would (through the renderer's own event methods, the ones the views call)
   and asks ooDialog what it sees.  Run with OOD_RENDERER=native.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                                      */
passed = 0; failed = 0
dialog = .StageTwo~new
dialog~create(10, 10, 300, 170, 'Stage two', 'CENTER')
ended = dialog~execute('SHOWTOP')
do line over dialog~results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
call check 'the dialog ended with OK', ended == 1
say
say 'OODNATIVECHECK' passed 'passed,' failed 'failed'
return failed

check: procedure expose passed failed
  if arg(2) then do; passed = passed + 1; say 'PASS ' arg(1); end
  else do; failed = failed + 1; say 'FAIL ' arg(1); end
  return

::requires 'ooDialog.cls'

::class StageTwo subclass UserDialog
::attribute results
::attribute seen
::attribute buddyAtStart
::method defineDialog
  self~results = .array~new
  self~seen = ''
  self~createEdit(101, 10, 8, 50, 12, 'NUMBER')
  self~createUpDown(102, 0, 0, 10, 12, 'AUTOBUDDY SETBUDDYINT RIGHT ARROWKEYS')
  self~createTrackBar(103, 70, 8, 120, 16, 'HORIZONTAL')
  self~createDateTimePicker(104, 200, 8, 80, 12, 'SHORT')
  self~createTab(110, 6, 26, 288, 20)
  self~createListView(111, 10, 50, 170, 90, 'REPORT SHOWSELALWAYS')
  self~createTreeView(112, 186, 50, 104, 90, 'LINES BUTTONS ATROOT')
  self~createPushButton(IDOK, 240, 148, 50, 14, 'DEFAULT', 'OK')
  self~connectUpDownEvent(102, 'DELTAPOS', onDelta)
  self~connectDateTimePickerEvent(104, 'DATETIMECHANGE', onDate)
  self~connectListViewEvent(111, 'SELECTCHANGED', onRow)
  self~connectListViewEvent(111, 'CHECKBOXCHANGED', onCheck)
  self~connectTreeViewEvent(112, 'SELCHANGED', onNode)
  self~connectTabEvent(110, 'SELCHANGE', onTab)
::method initDialog
  menu = .UserMenuBar~new(500, , , .false)
  menu~addPopup(200, '&File')
  menu~addItem(201, '&Open...', , onOpen)
  menu~addItem(203, 'E&xit', 'END', onExit)
  menu~addPopup(210, '&View', 'END')
  menu~addItem(211, '&Toolbar', 'CHECKED END', onOpen)
  menu~complete
  menu~attachTo(self)
  ud = self~newUpDown(102); ud~setRange(1, 5); ud~setPosition(3)
  self~buddyAtStart = self~newEdit(101)~getText      -- read here, as ooDialog/WASM's t05 does: ooDialog sets the dialog's data after initDialog
  tb = self~newTrackBar(103); tb~initRange(0, 50); tb~pos = 20
  self~newDateTimePicker(104)~setDateTime(.DateTime~fromIsoDate('2026-11-14T12:00:00.000000'))
  self~newTab(110)~addSequence('First', 'Second', 'Third')
  list = self~newListView(111)
  list~addExtendedStyle('FULLROWSELECT CHECKBOXES')
  list~insertColumnPx(0, 'Name', 110); list~insertColumnPx(1, 'Role', 130)
  list~addRow( , , 'Mike Cowlishaw', 'Created Rexx')
  list~addRow( , , 'Rick McGuire', 'ooRexx interpreter')
  list~addRow( , , 'Mark Miesfeld', 'ooDialog')
  tree = self~newTreeView(112)
  root = tree~add('ooRexx', , , 'BOLD EXPANDED')
  tree~add( , 'Interpreter')
  ext = tree~add( , 'Extensions')
  tree~add( , , 'ooDialog')
  self~start('drive')
::method note
  use strict arg ok, what
  self~results~append(ok what)
::method onDelta unguarded
  use arg pos, delta
  self~seen = self~seen 'delta' pos delta
::method onDate unguarded
  use arg dt
  self~seen = self~seen 'date' dt~isoDate~left(10)
::method onRow unguarded
  use arg id, item, state
  if state == 'SELECTED' then self~seen = self~seen 'row' item
::method onCheck unguarded
  use arg id, item, state
  self~seen = self~seen 'check' item state
::method onNode unguarded
  use arg id, old, oldData, new, newData, action, tree
  self~seen = self~seen 'node' tree~itemText(new)
::method onTab unguarded
  use arg id, hwnd, tab
  self~seen = self~seen 'tab' tab~selectedIndex
::method onOpen unguarded
  self~seen = self~seen 'open'
::method onExit unguarded
  self~seen = self~seen 'exit'
::method drive unguarded
  call SysSleep 0.5
  renderer = .js~page~renderer
  native = renderer~dialog(renderer~topDialog)
  ud = self~newUpDown(102); tb = self~newTrackBar(103); dtp = self~newDateTimePicker(104)
  list = self~newListView(111); tree = self~newTreeView(112); tab = self~newTab(110)
  r = ud~getRange
  self~note(r~min == 1 & r~max == 5 & ud~getPosition == 3, 'the up-down has its range and position')
  self~note(self~buddyAtStart == 3, 'its buddy showed the position (' || self~buddyAtStart || ')')
  self~note(tb~pos == 20 & tb~range == '0 50', 'the track bar has its range and position (' || tb~pos tb~range || ')')
  self~note(dtp~getDateTime~isoDate~left(10) == '2026-11-14', 'the date picker has the date it was given')
  self~note(list~items == 3 & list~getColumnCount == 2 & list~itemText(1, 1) == 'ooRexx interpreter', 'the list-view has its rows, columns and cells')
  self~note(tree~items == 4, 'the tree-view has its items (' || tree~items || ')')
  self~note(tab~items == 3 & tab~selectedIndex == 0, 'the tab has its tabs, the first chosen')
  /* a user's hands: events as the views send them, delivered on the pump's thread */
  .Android~inject(native~control(102)~extraView(2), 'click')              -- the up-down's plus
  .Android~inject(native~control(104)~nativeView, 'click')                -- the stand-in's picker answers 2027-01-02
  .Android~inject(native~control(111)~nativeView, 'select', 2)
  .Android~inject(native~control(111)~nativeView, 'check', '2 1')           -- a touch on its check box turns it
  call SysSleep 0.6                                                        -- the tab's buttons are made at the next wait
  .Android~inject(native~control(110)~lastButton, 'click')
  .Android~inject(native~control(112)~nativeView, 'select', 3)            -- Extensions: it opens and is chosen
  .Android~inject(.nil, 'resize', '800 1000')                             -- as a rotation: every dialog is fitted and laid out again
  .Android~inject(native~menuButton, 'click')                             -- the stand-in takes the first entry each time: File, Open
  call SysSleep 1.2
  self~note(ud~getPosition == 4 & self~newEdit(101)~getText == 4, 'plus stepped the up-down and its buddy (' || ud~getPosition || ')')
  self~note(dtp~getDateTime~isoDate~left(10) == '2027-01-02', 'the date picked is the date it has')
  self~note(list~selected == 1 & list~isChecked(1), 'the row touched is selected, and its box touched is checked')
  self~note(tab~selectedIndex == 2, 'the tab pressed is the tab chosen')
  self~note(tree~itemText(tree~selected) == 'Extensions' & tree~itemText(tree~child(tree~selected)) == 'ooDialog', 'the node touched is chosen, and its child is found')
  want = 'delta 3 1 date 2027-01-02 row 1 check 1 CHECKED tab 2 node Extensions open'
  self~note(self~seen~space == want, 'every event reached its method, in order (' || self~seen~space || ')')
  self~ok
::method module_version
  return '0.1-dev31'
::method module_lastChanged
  return '2026-12-31'
