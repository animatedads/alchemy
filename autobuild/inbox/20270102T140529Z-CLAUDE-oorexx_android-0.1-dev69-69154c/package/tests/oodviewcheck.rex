/* oodviewcheck.rex: ooDialog's native renderer (oodnative.cls): the window at a point, and
   the views of a list-view.  Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
dialog = .ViewCheck~new
dialog~create(10, 10, 200, 160, 'Views', 'CENTER')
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
say 'OODVIEWCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class ViewCheck subclass UserDialog
::attribute results unguarded
::method defineDialog
  self~results = .array~new
  self~createListView(100, 6, 6, 180, 60, 'REPORT')
  self~createListView(101, 6, 70, 180, 40, 'LIST')
  self~createListView(102, 6, 114, 100, 20, 'REPORT NOHEADER')
  self~createPushButton(IDOK, 144, 140, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  do id = 100 to 102
    lv = self~newListView(id)
    lv~insertColumn(0, 'Name', 60)
    lv~insertColumn(1, 'Size', 40)
    lv~addRow( , , 'one', '10')
    lv~addRow( , , 'two', '20')
  end
  self~start('drive')
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  lv = self~newListView(100)
  high = lv~getItemRect(0)~top
  self~note(lv~getView == 'REPORT' & high > 0, 'a report has its titles above the first row:' lv~getView high)
  lv~setView('ICON')
  call SysSleep 0.4
  self~note(lv~getView == 'ICON', 'the program changes the view:' lv~getView)
  self~note(lv~getItemRect(0)~top == 0, 'the icon view has no titles:' lv~getItemRect(0)~top)
  self~note(lv~itemText(1, 1) == '20', 'the other columns are kept:' lv~itemText(1, 1))
  .Android~inject(top~control(100)~nativeView, 'select', 2); call SysSleep 0.4
  self~note(lv~selected == 1, 'a touch still chooses the right row:' lv~selected)
  self~note(self~newListView(101)~getView == 'LIST', 'a list-view made as LIST is one')
  lv~addExtendedStyle('CHECKBOXES'); call SysSleep 0.4
  self~note(.Android~ask('view.get', top~control(100)~nativeView~id, 'rule.checks') == '0 0', 'a check box stands in each row')
  was = lv~selected
  .Android~inject(top~control(100)~nativeView, 'check', '1 1'); call SysSleep 0.5
  self~note(lv~isChecked(0) & \lv~isChecked(1) & lv~selected == was, 'a touch on one turns it and chooses no row:' lv~selected)
  self~note(.Android~ask('view.get', top~control(100)~nativeView~id, 'rule.checks') == '1 0' & lv~itemText(0, 0) == 'one', 'it is shown so, and the text is the text')
  lv~removeExtendedStyle('CHECKBOXES'); call SysSleep 0.4
  self~note(.Android~ask('view.get', top~control(100)~nativeView~id, 'rule.checks') == '', 'and they go again')
  self~note(self~newListView(102)~getItemRect(0)~top == 0, 'NOHEADER shows no titles')
  pos = self~newPushButton(1)~windowRect
  at = .DlgUtil~windowFromPoint(.Point~new(pos~left + 5, pos~top + 5))
  self~note(at == self~getControlHandle(1), 'the button is found at its place')
  me = self~windowRect
  self~note(.DlgUtil~windowFromPoint(.Point~new(me~left + 3, me~top + 3)) == self~hwnd, 'the dialog at its title')
  self~note(.DlgUtil~windowFromPoint(.Point~new(-5, -5)) == 0, 'nothing off the screen')
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
