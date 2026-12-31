/* oodgdicheck.rex: ooDialog's native renderer (oodnative.cls), stage 3, without a finger:
   drawing on an owner-drawn button, the finger as the mouse, a scroll bar and sizing rules.
   A dialog is made through ooDialog itself; a second thread then does what a user would
   (events as the views send them) and looks at what the stand-in's canvas was sent.
   Run with OOD_RENDERER=native and the stand-in (ANDROIDFAKE=1: root 400 by 500 dp, density 2).
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                                      */
passed = 0; failed = 0
dialog = .StageThree~new
dialog~create(10, 10, 180, 130, 'Stage three', 'CENTER THICKFRAME')
ended = dialog~execute('SHOWTOP')
do line over dialog~results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
if ended == 1 then do; passed = passed + 1; say 'PASS  the dialog ended with OK'; end
else do; failed = failed + 1; say 'FAIL  the dialog ended with OK'; end
say
say 'OODGDICHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'
::requires 'rxmath' LIBRARY

::class StageThree subclass UserDialog inherit ResizingAdmin
::attribute results
::attribute seen
::attribute draws
::method defineDialog
  self~results = .array~new
  self~seen = ''
  self~draws = 0
  self~createPushButton(100, 6, 6, 168, 80, 'OWNER', '')
  self~createScrollBar(101, 6, 90, 168, 10, 'HORIZONTAL')
  self~createPushButton(IDOK, 124, 110, 50, 14, 'DEFAULT', 'OK')
  self~connectDraw(100, onDraw)
::method defineSizing
  self~defaultSizing(.array~of('STATIONARY', 'RIGHT'), .array~of('STATIONARY', 'BOTTOM'), .array~of('MYLEFT', 'LEFT'), .array~of('MYTOP', 'TOP'))
  self~controlSizing(100, .array~of('STATIONARY', 'LEFT'), .array~of('STATIONARY', 'TOP'), .array~of('STATIONARY', 'RIGHT'), .array~of('STATIONARY', 'BOTTOM'))
  self~controlSizing(101, .array~of('STATIONARY', 'LEFT'), .array~of('STATIONARY', 'BOTTOM'), .array~of('STATIONARY', 'RIGHT'), .array~of('MYTOP', 'TOP'))
  return 0
::method initDialog
  m = .Mouse~new(self~newPushButton(100))
  m~connectEvent('LBUTTONDOWN', onDown, .true)
  m~connectEvent('MOUSEMOVE', onMove, .true)
  m~connectEvent('LBUTTONUP', onUp, .true)
  m~connectEvent('RBUTTONDOWN', onRight, .true)
  self~connectAllSBEvents(101, onScroll)
  self~newScrollBar(101)~setRange(0, 200)
  self~newScrollBar(101)~setPos(50)
  self~start('drive')
::method onDraw unguarded
  use arg id, lp, win, itemID, flags, dc, r
  self~draws = self~draws + 1
  pen = win~createPen(3, 'SOLID', 1)
  brush = win~createBrush(4)
  win~objectToDC(dc, pen)
  win~objectToDC(dc, brush)
  win~drawLine(dc, 5, 5, 60, 40)
  win~rectangle(dc, 10, 10, 30, 20, 'FILL')
  win~drawPie(dc, 40, 10, 60, 30, 40, 10, 40, 10)
  win~drawArc(dc, 70, 10, 110, 50, 110, 30, 90, 10)
  win~transparentText(dc)
  win~writeDirect(dc, 10, 50, 'Hello')
  win~deleteObject(pen); win~deleteObject(brush)
  return .true
::method onDown unguarded
  use arg state, pt
  self~seen = self~seen 'down' pt~x pt~y
  return 0
::method onMove unguarded
  use arg state, pt
  self~seen = self~seen 'move' pt~x pt~y
  return 0
::method onUp unguarded
  use arg state, pt
  self~seen = self~seen 'up' pt~x pt~y
  return 0
::method onRight unguarded
  use arg state, pt
  self~seen = self~seen 'right' pt~x pt~y
  return 0
::method onScroll unguarded
  use arg wParam
  self~seen = self~seen 'sb' (wParam // 65536) (wParam % 65536)
::method note
  use strict arg ok, what
  self~results~append(ok what)
::method drive unguarded
  call SysSleep 0.8
  renderer = .js~page~renderer
  native = renderer~dialog(renderer~topDialog)
  canvas = native~control(100)
  layer = canvas~layer(.false)
  self~note(layer \== .nil, 'the owner-drawn button has a drawing layer')
  if layer == .nil then do; self~ok; return; end
  sent = layer~view~text                     -- (the stand-in keeps a canvas's commands as its text)
  self~note(self~draws >= 1, 'ooDialog asked the draw method (' || self~draws || ')')
  self~note(sent~pos('Z 2|') > 0 & sent~pos('N|') > 0, 'the layer was told the density and made transparent')
  self~note(sent~pos('W 3|') > 0 & sent~pos('L 5 5 60 40|') > 0, 'a line with its pen')
  self~note(sent~pos('F 10 10 20 10|') > 0 & sent~pos('R 10 10 20 10|') > 0, 'a rectangle, filled and outlined')
  self~note(sent~pos('E 40 10 20 20|') > 0, 'a whole pie is a filled oval')
  self~note(sent~pos('A 70 10 40 40 0.000 -90.000 0|') > 0, 'an arc from 3 to 12 o''clock goes counter-clockwise')
  self~note(sent~pos('K -|') > 0 & sent~pos('T 10 50 Hello|') > 0, 'a text, transparent')
  self~note(native~wide = 400 & native~high = 464, 'a dialog with sizing rules fills the screen (' || native~wide native~high || ')')
  box = canvas~box; bar = native~control(101)~box; ok = native~control(1)~box
  self~note(box[3] > 300 & box[4] > 300, 'the canvas followed the dialog (' || box[3] box[4] || ')')
  self~note(abs(bar[2] - (box[2] + box[4])) < 12 & bar[3] = box[3], 'the scroll bar kept under it, as wide')
  self~note(ok[1] + ok[3] > 380 & ok[2] + ok[4] > 440, 'the OK button kept to the corner')
  r = self~newPushButton(100)~clientRect
  self~note(r~right = format(box[3], , 0), 'ooDialog sees the canvas''s new size (' || r~right r~bottom || ')')
  /* the finger: a stroke, then a long press */
  .Android~inject(layer~view, 'touch', 'down 40 60')
  .Android~inject(layer~view, 'touch', 'move 60 80 100 120')
  .Android~inject(layer~view, 'touch', 'up 100 120')
  .Android~inject(layer~view, 'touch', 'down 200 100')
  .Android~inject(layer~view, 'touch', 'hold 200 100')
  .Android~inject(layer~view, 'touch', 'up 200 100')
  call SysSleep 0.8
  self~note(self~seen~space == 'down 20 30 move 50 60 up 50 60 right 100 50', 'a stroke is the left button, a long press the right (' || self~seen~space || ')')
  /* a finger's path: many moves that wait together are thinned to the points that give the shape */
  self~seen = ''
  .Android~inject(layer~view, 'touch', 'down 20 20')
  line = 'move'
  do i = 1 to 30
    line = line (20 + i * 6) (20 + i * 4)
  end
  .Android~inject(layer~view, 'touch', line)
  .Android~inject(layer~view, 'touch', 'up 200 140')
  call SysSleep 0.6
  self~note(self~seen~space == 'down 10 10 move 100 70 up 100 70', 'a straight run of 30 points is one move to its end (' || self~seen~space || ')')
  self~seen = ''
  .Android~inject(layer~view, 'touch', 'down 300 200')
  do i = 1 to 72                             -- a circle of radius 50 about 100, 100 (in the program's units)
    .Android~inject(layer~view, 'touch', 'move' format(200 + 100 * rxCalcCos(i * 5, 9, 'D'), , 0) format(200 + 100 * rxCalcSin(i * 5, 9, 'D'), , 0))
  end
  .Android~inject(layer~view, 'touch', 'up 300 200')
  call SysSleep 1
  moves = 0; round = .true; words = self~seen~space
  do i = 1 to words~words - 2
    if words~word(i) \== 'move' then iterate
    moves = moves + 1
    dx = words~word(i + 1) - 100; dy = words~word(i + 2) - 100
    if abs(dx * dx + dy * dy - 2500) > 300 then round = .false
  end
  self~note(moves >= 10 & moves <= 45 & round, 'a circle of 72 waiting moves keeps its shape in fewer (' || moves || ' moves)')
  self~seen = ''
  /* the scroll bar: the middle of its track, then let go */
  barView = native~control(101)~nativeView
  middle = format(bar[3], , 0)             -- half its width in dp, in the stand-in's pixels
  .Android~inject(barView, 'touch', 'down' middle 8)
  .Android~inject(barView, 'touch', 'up' middle 8)
  call SysSleep 0.6
  self~note(self~seen~space == 'sb 5 100 sb 4 100 sb 8 0', 'the scroll bar sends track, position and end (' || self~seen~space || ')')
  self~note(self~newScrollBar(101)~getPos == 50, 'its position stays the program''s (' || self~newScrollBar(101)~getPos || ')')
  self~note(barView~text~pos('F') > 0, 'the bar was drawn')
  self~ok
::method module_version
  return '0.1-dev29'
::method module_lastChanged
  return '2026-12-31'
