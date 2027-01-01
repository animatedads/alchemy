/* oodlabelcheck.rex: ooDialog's native renderer (oodnative.cls): editing a label of a
   list-view and a tree-view (the EDIT style).  Run with OOD_RENDERER=native and the
   stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                              */
dialog = .LabelCheck~new
dialog~create(10, 10, 200, 160, 'Labels', 'CENTER')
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
say 'OODLABELCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class LabelCheck subclass UserDialog
::attribute results
::attribute asked
::method defineDialog
  self~results = .array~new
  self~asked = .array~new
  self~createListView(100, 6, 6, 180, 60, 'REPORT EDIT SHOWSELALWAYS')
  self~createTreeView(101, 6, 70, 180, 60, 'EDIT LINES SHOWSELALWAYS')
  self~createPushButton(IDOK, 144, 140, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  self~connectListViewEvent(100, 'BEGINEDIT', 'begin', .true)
  self~connectListViewEvent(100, 'ENDEDIT', 'ended', .true)
  self~connectTreeViewEvent(101, 'DEFAULTEDIT')
  lv = self~newListView(100)
  lv~insertColumn(0, 'Name', 120)
  lv~addRow( , , 'one')
  lv~addRow( , , 'two')
  tv = self~newTreeView(101)
  tv~add('Alpha')
  tv~add('Beta')
  self~start('drive')
::method begin unguarded
  use arg id, item
  self~asked~append('begin' item)
  return item \== 1                         -- the second row may not be edited
::method ended unguarded
  use arg id, item, text
  if text == .nil then do
    self~asked~append('cancelled' item)
    return .false
  end
  self~asked~append('end' item text)
  return text \== 'bad'
::method note
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method answer
  use strict arg button, text = ''
  .local~alchemy.android~post('test.answer', button, text)~flush
::method touch unguarded
  use strict arg view, line
  .Android~inject(view, 'select', line)
  call SysSleep 0.6
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  lv = self~newListView(100)
  tv = self~newTreeView(101)
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  list = top~control(100)~nativeView
  tree = top~control(101)~nativeView
  self~touch(list, 1)
  self~answer('OK', 'first of all')
  self~touch(list, 1)
  self~note(lv~itemText(0) == 'first of all', 'a second touch edits the label:' lv~itemText(0))
  self~answer('OK', 'bad')
  self~touch(list, 1)
  self~note(lv~itemText(0) == 'first of all', 'a text the program refuses is not kept:' lv~itemText(0))
  self~answer('Cancel')
  self~touch(list, 1)
  self~note(self~asked~lastItem == 'cancelled 0', 'Cancel ends the edit with no text:' self~asked~lastItem)
  self~touch(list, 2)
  before = self~asked~items
  self~touch(list, 2)
  self~note(self~asked~items == before + 1 & lv~itemText(1) == 'two', 'BEGINEDIT can say no:' lv~itemText(1))
  self~answer('OK', 'edited by message')
  lv~edit(0)
  call SysSleep 0.6
  self~note(lv~itemText(0) == 'edited by message', 'the program starts an edit:' lv~itemText(0))
  self~touch(tree, 1)
  self~answer('OK', 'Gamma')
  self~touch(tree, 1)
  root = tv~root
  self~note(tv~itemText(root) == 'Gamma', 'a tree label, kept by default:' tv~itemText(root))
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
