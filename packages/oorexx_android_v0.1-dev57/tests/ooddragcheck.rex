/* ooddragcheck.rex: ooDialog's native renderer (oodnative.cls): a row dragged from one
   list-view to another with the Mouse class, as upstream's dragNdrop sample does it: the
   program waits inside LBUTTONDOWN (dragDetect), captures the mouse and drops on LBUTTONUP.
   Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
dialog = .DragCheck~new
dialog~create(10, 10, 240, 160, 'Drag', 'CENTER')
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
say 'OODDRAGCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class DragCheck subclass UserDialog
::attribute results unguarded
::attribute got unguarded
::method defineDialog
  self~results = .array~new
  self~got = ''
  self~createListView(101, 6, 6, 100, 100, 'REPORT SHOWSELALWAYS')
  self~createListView(102, 116, 6, 100, 100, 'REPORT')
  self~createEdit(103, 6, 112, 60, 14)
  self~createPushButton(IDOK, 60, 140, 40, 14, 'DEFAULT', 'OK')
::method initDialog
  expose from to mouse dragging
  dragging = .false
  from = self~newListView(101); to = self~newListView(102)
  do list over .array~of(from, to)
    list~insertColumn(0, 'Name', 50); list~insertColumn(1, 'More', 40)
  end
  do word over .array~of('one', 'two', 'three')
    from~addRow(, , word, 'x')
  end
  mouse = .Mouse~new(from)
  mouse~connectEvent('LBUTTONDOWN', onDown)
  mouse~connectEvent('LBUTTONUP', onUp)
  mouse~connectEvent('MOUSEMOVE', onMove)
  .Mouse~new(self~newEdit(103))~connectEvent('MOUSEWHEEL', onMove)
  self~start('drive')
::method onDown unguarded
  expose from mouse dragging row
  use arg state, p
  row = from~hitTestInfo(p)
  if row < 0 then return .false
  began = time('E')
  dragging = mouse~dragDetect(p)
  self~got = self~got 'down' row dragging (time('E') - began < 2)
  if dragging then mouse~capture
  return .true
::method onMove unguarded
  expose dragging
  if dragging then if self~got~wordPos('move') == 0 then self~got = self~got 'move'
  return .true
::method onUp unguarded
  expose from to mouse dragging row
  use arg state, p
  self~got = self~got 'up'
  if \dragging then return .true
  dragging = .false
  mouse~releaseCapture
  from~mapWindowPoints(to~hwnd, p)
  r = to~clientRect
  if p~x >= r~left & p~x < r~right & p~y >= r~top & p~y < r~bottom then do
    to~addRow(, , from~itemText(row), 'dropped')
    from~delete(row)
    self~got = self~got 'dropped'
  end
  return .true
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method told unguarded
  call SysSleep 0.8
  was = self~got~strip
  self~got = ''
  return was
::method drive unguarded
  expose from to
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  a = top~control(101); b = top~control(102)
  d = .Android~density
  box = a~operation('lv.rect', 1, '', '')                     -- the second row
  parse var box left high right low .
  x = 20 * d; y = format((high + low) / 2 * d, , 0)
  away = b~box[1] - a~box[1] + 20
  self~note(from~hitTestInfo(.Point~new(20, (high + low) % 2)) == 1, 'the row at a point:' from~hitTestInfo(.Point~new(20, (high + low) % 2)))
  view = a~nativeView
  .Android~inject(view, 'drag', 'down' x y); call SysSleep 0.3
  .Android~inject(view, 'drag', 'move' x + 10 y x + 30 y)
  call SysSleep 0.3
  .Android~inject(view, 'drag', 'move' format(away * d, , 0) y)
  .Android~inject(view, 'drag', 'up' format(away * d, , 0) y)
  said = self~told
  self~note(said == 'down 1 1 1 move up dropped', 'a row is picked up, dragged and dropped:' said)
  self~note(from~items == 2 & to~items == 1 & to~itemText(0) == 'two', 'it went to the other list-view:' to~itemText(0))
  .Android~inject(view, 'drag', 'down' x y); call SysSleep 0.3
  .Android~inject(view, 'drag', 'up' x y)
  said = self~told
  self~note(said == 'down 1 0 1 up', 'let go where it was, it is no drag:' said)
  .Android~inject(view, 'select', 1)
  said = self~told
  self~note(said == '' & from~selected == 0, 'a touch still chooses a row, and is no mouse:' from~selected)
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
