/* oodtabcheck.rex: ooDialog's native renderer (oodnative.cls): the focus of a dialog just
   shown, the focus from control to control, the keys a list-view, a tree-view and a tab are
   told, the nodes a tree-view deletes, a tool bar's touches, an up-down held down.
   Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
dialog = .TabCheck~new
dialog~create(10, 10, 220, 200, 'Tab', 'CENTER')
ended = dialog~execute('SHOWTOP')
passed = 0; failed = 0
do line over dialog~results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
if ended == 1 then do; passed = passed + 1; say 'PASS  the dialog ended with OK'; end
else do; failed = failed + 1; say 'FAIL  the dialog ended with OK:' ended; end
say
say 'OODTABCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class TabCheck subclass UserDialog
::attribute results unguarded
::attribute got unguarded
::method defineDialog
  self~results = .array~new
  self~got = ''
  self~createStaticText(90, 6, 2, 60, 9, , 'A text')
  self~createEdit(99, 70, 2, 30, 12, 'NOTAB')
  self~createEdit(100, 6, 16, 60, 12)
  self~createUpDown(101, 70, 16, 12, 12, 'AUTOBUDDY BUDDYINT')
  self~createListView(102, 6, 32, 90, 50, 'REPORT SHOWSELALWAYS')
  self~createTreeView(103, 110, 32, 90, 50, 'HASBUTTONS')
  self~createTab(104, 6, 90, 120, 30)
  self~createToolBar(105, 'TOP')
  self~createPushButton(IDOK, 60, 180, 40, 14, 'DEFAULT', 'OK')
::method initDialog
  list = self~newListView(102)
  list~insertColumn(0, 'Name', 60)
  do word over .array~of('one', 'two', 'three')
    list~addRow(, , word)
  end
  tree = self~newTreeView(103)
  root = tree~add('root')
  tree~add(, 'leaf')
  tree~add(, 'twig')
  self~newTab(104)~addSequence('First', 'Second')
  self~connectListViewEvent(102, 'KEYDOWNEX', onKey)
  self~connectTreeViewEvent(103, 'KEYDOWNEX', onKey)
  self~connectTreeViewEvent(103, 'DELETE', onDelete)
  self~connectTabEvent(104, 'KEYDOWN', onTabKey)
  bar = self~newToolBar(105)
  button = .TbButton~new(301, 'Alpha')
  bar~addButtons(.array~of(button))
  self~connectToolBarEvent(105, 'CLICK', onTool)
  self~connectToolBarEvent(105, 'RCLICK', onTool)
  self~start('drive')
::method onKey unguarded
  use arg key, shift, control, alt
  self~got = self~got 'key' key shift control alt
  return .true
::method onDelete unguarded
  self~got = self~got 'gone'
  return 0
::method onTabKey unguarded
  use arg id, key
  self~got = self~got 'tab' id key
  return 0
::method onTool unguarded
  use arg id, code, item, point
  self~got = self~got 'tool' item (code // 65536 \== 0) (point~x > 0 & point~y > 0)
  return .false
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method told unguarded               -- what came since the last question
  call SysSleep 0.4
  was = self~got~strip
  self~got = ''
  return was
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  self~note(top~focusId == 100, 'a new dialog has its focus on the first control that can have it:' top~focusId)
  plus = top~control(101)~extraView(2)
  self~note(.Android~ask('view.get', plus~id, 'rule.repeat') == 1, 'an arrow held down goes on')
  self~tabToNext; call SysSleep 0.4
  self~note(top~focusId == 102, 'the next control:' top~focusId)
  renderer~hardwareKey(0, '20'); call SysSleep 0.3       -- Android's arrow down
  renderer~hardwareKey(0, '20 S')
  said = self~told
  self~note(said == 'key 40 0 0 0 key 40 1 0 0', 'a list-view is told its keys, with Shift:' said)
  self~note(self~newListView(102)~selected == 1, 'and the arrow moved the chosen row:' self~newListView(102)~selected)
  self~tabToNext; call SysSleep 0.3
  renderer~hardwareKey(0, '45')
  said = self~told
  self~note(said == 'key 81 0 0 0', 'so is a tree-view:' said)
  self~tabToNext; call SysSleep 0.3
  renderer~hardwareKey(0, '22')
  said = self~told
  self~note(said == 'tab 104 39', 'and a tab:' said)
  self~tabToPrevious; call SysSleep 0.3
  self~note(top~focusId == 103, 'the control before:' top~focusId)
  tree = self~newTreeView(103)
  tree~dropHighlight(tree~root)
  state. = tree~itemInfo(tree~root)
  self~note(tree~dropHighlighted == tree~root & state.!State~wordPos('INDROP') > 0, 'a node can be marked as a drop target:' state.!State)
  tree~dropHighlight(0)
  self~note(tree~dropHighlighted == 0, 'and the mark goes:' tree~dropHighlighted)
  tree~delete(tree~root)
  said = self~told
  self~note(said~words >= 1 & said~changeStr('gone', '')~strip == '', 'each node deleted is told:' said)
  button = top~control(105)~buttonViews[1][1]
  .Android~inject(button, 'click')
  said = self~told
  self~note(said == 'tool 301 1 1', 'a tool bar button is told with its place:' said)
  .Android~inject(button, 'long', '0')
  said = self~told
  self~note(said == 'tool 301 1 1', 'a long press on it is the right button:' said)
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
