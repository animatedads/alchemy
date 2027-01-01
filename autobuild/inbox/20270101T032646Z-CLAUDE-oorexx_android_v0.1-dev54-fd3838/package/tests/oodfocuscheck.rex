/* oodfocuscheck.rex: ooDialog's native renderer (oodnative.cls): which control has the
   focus, and a list-view's column titles.  Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                              */
dialog = .FocusCheck~new
dialog~create(10, 10, 180, 120, 'Focus', 'CENTER')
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
say 'OODFOCUSCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class FocusCheck subclass UserDialog
::attribute results
::attribute told
::method defineDialog
  self~results = .array~new
  self~told = .array~new
  self~createEdit(100, 6, 6, 60, 14)
  self~createPushButton(101, 80, 6, 60, 14, '', 'One')
  self~createListView(102, 6, 30, 160, 60, 'REPORT')
  self~createPushButton(IDOK, 124, 100, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  self~connectEditEvent(100, 'GOTFOCUS', 'editGot')
  self~connectEditEvent(100, 'LOSTFOCUS', 'editLost')
  self~connectNotifyEvent(101, 'GOTFOCUS', 'oneGot')
  self~connectNotifyEvent(101, 'LOSTFOCUS', 'oneLost')
  self~connectListViewEvent(102, 'COLUMNCLICK', 'column')
  lv = self~newListView(102)
  lv~insertColumnPX(0, 'Name', 120)
  lv~insertColumnPX(1, 'Role', 100)
  lv~addRow(, , 'a', 'b')
  self~start('drive')
::method editGot unguarded
  self~told~append('edit+')
::method editLost unguarded
  self~told~append('edit-')
::method oneGot unguarded
  self~told~append('one+')
::method oneLost unguarded
  self~told~append('one-')
::method column unguarded
  use arg id, column
  self~told~append('column' column)
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method said unguarded            -- what was told since the last look
  call SysSleep 0.4
  words = self~told~makeString('L', ',')
  self~told~empty
  return words
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  edit = top~control(100)~nativeView
  one = top~control(101)~nativeView
  table = top~control(102)~nativeView
  words = self~said
  self~note(words == 'edit+', 'a new dialog has its focus on the first control:' words)
  edit~focus
  words = self~said
  self~note(words == '', 'a touch in it then says nothing:' words)
  .Android~inject(one, 'click')
  words = self~said
  self~note(words == 'edit-,one+', 'the button takes it from the edit box:' words)
  .Android~inject(one, 'click')
  words = self~said
  self~note(words == '', 'a second touch says nothing:' words)
  .Android~inject(edit, 'click')
  words = self~said
  self~note(words == 'one-,edit+', 'back to the edit box, which kept Android''s focus:' words)
  .Android~inject(table, 'header', 2)
  words = self~said
  self~note(words == 'edit-,column 1', 'the second column''s title, numbered from 0:' words)
  self~ok
  return
broke:
  c = condition('O'); say 'the driver failed:' c~code c~message 'at line' c~position
  self~note(.false, 'the driver ran to its end')
  self~ok
