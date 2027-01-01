/* oodstylecheck.rex: ooDialog's native renderer (oodnative.cls): styles of the controls:
   SORT, a combo box that takes any text, a check box of three states, VERTICAL.
   Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
dialog = .StyleCheck~new
dialog~create(10, 10, 200, 170, 'Styles', 'CENTER')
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
say 'OODSTYLECHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class StyleCheck subclass UserDialog
::attribute results unguarded
::attribute got unguarded
::method defineDialog
  self~results = .array~new
  self~got = ''
  self~createListBox(100, 6, 6, 80, 40, 'SORT')
  self~createComboBox(101, 6, 50, 80, 60, 'SORT')
  self~createComboBox(102, 6, 70, 80, 60, 'LIST SORT')
  self~createCheckBox(103, 6, 90, 80, 12, '3STATE', 'three')
  self~createTrackBar(104, 120, 6, 14, 80, 'VERTICAL')
  self~createTrackBar(105, 6, 110, 80, 14)
  self~createPushButton(IDOK, 144, 150, 50, 14, 'DEFAULT', 'OK')
  self~connectComboBoxEvent(101, 'CHANGE', 'typed')
  self~connectComboBoxEvent(101, 'SELCHANGE', 'picked')
::method initDialog
  do name over .array~of('pear', 'Apple', 'fig', 'banana')
    self~newListBox(100)~add(name)
    self~newComboBox(101)~add(name)
    self~newComboBox(102)~add(name)
  end
  self~start('drive')
::method typed unguarded
  self~got = self~got 'typed'
::method picked unguarded
  self~got = self~got 'picked'
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method lines unguarded
  use strict arg c
  all = ''
  do i = 1 to c~items
    all = all c~getText(i)
  end
  return all~strip
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  top = .js~page~renderer~dialog(.js~page~renderer~topDialog)
  said = self~lines(self~newListBox(100))
  self~note(said == 'Apple banana fig pear', 'a sorted list box:' said)
  at = self~newListBox(100)~add('cherry')
  self~note(at == 3, 'and the place of a new line is told:' at)
  c = self~newComboBox(101)
  said = self~lines(c)
  self~note(said == 'Apple banana fig pear', 'a sorted combo box:' said)
  said = self~lines(self~newComboBox(102))
  self~note(said == 'Apple banana fig pear', 'a sorted drop-down list:' said)
  view = top~control(101)~nativeView
  .Android~inject(view, 'change', 'quince'); call SysSleep 0.4
  said = self~getControlData(101)
  self~note(said == 'quince' & self~got~strip == 'typed', 'any text can be typed in a combo box:' said self~got)
  self~note(c~selectedIndex == 0, 'that is none of its lines:' c~selectedIndex)
  self~got = ''
  .Android~post('test.answer', 'fig')~flush
  .Android~inject(view~arrow, 'click'); call SysSleep 0.5
  said = self~getControlData(101)
  self~note(said == 'fig' & c~selectedIndex == 3 & self~got~strip == 'picked', 'the arrow opens the lines:' said c~selectedIndex self~got)
  self~setControlData(101, 'plum')
  said = self~getControlData(101)
  self~note(said == 'plum', 'the program writes in the field:' said)
  b = self~newCheckBox(103)
  states = ''
  do 3
    .Android~inject(top~control(103)~nativeView, 'change', 1); call SysSleep 0.3
    states = states b~getCheckState
  end
  self~note(states~strip == 'CHECKED INDETERMINATE UNCHECKED', 'three states in turn:' states)
  turned = .Android~ask('view.get', top~control(104)~nativeView~id, 'rule.turn')
  flat = .Android~ask('view.get', top~control(105)~nativeView~id, 'rule.turn')
  self~note(turned == 90 & flat == '', 'a VERTICAL track bar is upright, the other is not:' turned)
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
