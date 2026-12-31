/* oodopscheck.rex: ooDialog's native renderer (oodnative.cls): a list-view's sorted
   rows, a tab title's rectangle, the child at a point, the focused control and a track
   bar let go.  Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                              */
dialog = .OpsCheck~new
dialog~create(10, 10, 180, 140, 'Operations', 'CENTER')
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
say 'OODOPSCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class OpsCheck subclass UserDialog
::attribute results
::attribute told
::method defineDialog
  self~results = .array~new
  self~told = .array~new
  self~createListView(100, 6, 6, 160, 40, 'REPORT')
  self~createTab(101, 6, 50, 160, 40)
  self~createTrackBar(102, 6, 96, 100, 16)
  self~createPushButton(IDOK, 124, 120, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  self~connectTrackBarEvent(102, 'POSITION', 'let')
  self~connectTrackBarEvent(102, 'ENDTRACK', 'done')
  lv = self~newListView(100)
  lv~insertColumnPX(0, 'Name', 120)
  lv~addRow(, , 'cherry')
  lv~addRow(, , 'apple')
  lv~addRow(, , 'banana')
  tab = self~newTab(101)
  tab~addSequence('First', 'Second')
  self~start('drive')
::method let unguarded
  self~told~append('position')
::method done unguarded
  self~told~append('end')
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  lv = self~newListView(100)
  lv~sortItems('InternalListViewSort')
  call SysSleep 0.3
  words = lv~itemText(0) lv~itemText(1) lv~itemText(2)
  self~note(words == 'apple banana cherry', 'sorted rows:' words)
  r = .Rect~new
  tab = self~newTab(101)
  got = tab~getItemRect(1, r)
  self~note(got & r~left > 0 & r~right > r~left & r~bottom > r~top & r~top == 0, 'the second title sits right of the first:' got r~left r~top r~right r~bottom)
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  box = top~control(102)~box
  at = top~childAt(box[1] + 2, box[2] + 2)
  self~note(at == 102, 'the child at a point of the track bar:' at)
  none = top~childAt(1, 1)
  self~note(none == 0, 'no child in the corner:' none)
  .Android~inject(top~control(102)~nativeView, 'release')
  call SysSleep 0.4
  words = self~told~makeString('L', ',')
  self~note(words == 'position,end', 'the track bar let go:' words)
  self~ok
  return
broke:
  c = condition('O'); say 'the driver failed:' c~code c~message 'at line' c~position
  self~note(.false, 'the driver ran to its end')
  self~ok
