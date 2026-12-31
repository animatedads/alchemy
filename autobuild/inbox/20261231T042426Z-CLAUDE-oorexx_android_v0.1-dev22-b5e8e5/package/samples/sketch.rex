/* sketch.rex: a sketch pad in ooDialog: an owner-drawn button to draw on with the mouse
   (on a phone: a finger; a long press is the right button and makes a ring), a scroll bar
   for the pen's width, and sizing rules, so the pad follows the window (on a phone: the
   screen, also when it turns).  It shows what a stroke costs.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                                   */
dialog = .SketchPad~new
dialog~create(10, 10, 220, 170, 'Sketch', 'CENTER THICKFRAME')
dialog~execute('SHOWTOP')
return 0

::requires 'ooDialog.cls'

::class SketchPad subclass UserDialog inherit ResizingAdmin
::method defineDialog
  expose lines width last pieces spent
  lines = .array~new; width = 3; last = .nil; pieces = 0; spent = 0
  self~createPushButton(100, 4, 4, 212, 124, 'OWNER', '')
  self~createScrollBar(101, 4, 132, 212, 10, 'HORIZONTAL')
  self~createStaticText(102, 4, 148, 130, 18, , 'Draw with the mouse or a finger.')
  self~createPushButton(103, 138, 150, 36, 14, , 'Clear', onClear)
  self~createPushButton(IDOK, 180, 150, 36, 14, 'DEFAULT', 'Close')
  self~connectDraw(100, onDraw)
::method defineSizing
  self~defaultSizing(.array~of('STATIONARY', 'RIGHT'), .array~of('STATIONARY', 'BOTTOM'), .array~of('MYLEFT', 'LEFT'), .array~of('MYTOP', 'TOP'))
  self~controlSizing(100, .array~of('STATIONARY', 'LEFT'), .array~of('STATIONARY', 'TOP'), .array~of('STATIONARY', 'RIGHT'), .array~of('STATIONARY', 'BOTTOM'))
  self~controlSizing(101, .array~of('STATIONARY', 'LEFT'), .array~of('STATIONARY', 'BOTTOM'), .array~of('STATIONARY', 'RIGHT'), .array~of('MYTOP', 'TOP'))
  self~controlSizing(102, .array~of('STATIONARY', 'LEFT'), .array~of('STATIONARY', 'BOTTOM'), .array~of('STATIONARY', 'RIGHT'), .array~of('MYTOP', 'TOP'))
  return 0
::method initDialog
  expose pad
  pad = self~newPushButton(100)
  mouse = .Mouse~new(pad)
  mouse~connectEvent('LBUTTONDOWN', onDown, .true)
  mouse~connectEvent('MOUSEMOVE', onMove, .true)
  mouse~connectEvent('LBUTTONUP', onUp, .true)
  mouse~connectEvent('RBUTTONDOWN', onRing, .true)
  self~connectAllSBEvents(101, onWidth)
  bar = self~newScrollBar(101)
  bar~setRange(1, 20)
  bar~setPos(3)
/* all of it again: when the pad is first shown, and when its size has changed */
::method onDraw unguarded
  expose lines pad
  use arg id, lp, win, itemID, flags, dc, r
  brush = win~createBrush(10)
  win~objectToDC(dc, brush)
  win~rectangle(dc, 0, 0, r~right, r~bottom, 'FILL')
  win~deleteObject(brush)
  do line over lines
    self~piece(win, dc, line)
  end
  return .true
::method piece private
  use strict arg win, dc, line
  pen = win~createPen(line[5], 'SOLID', line[6])
  win~objectToDC(dc, pen)
  if line[7] == 'ring' then win~drawArc(dc, line[1] - 14, line[2] - 14, line[1] + 14, line[2] + 14, line[1], line[2] - 14, line[1], line[2] - 14)
  else win~drawLine(dc, line[1], line[2], line[3], line[4])
  win~deleteObject(pen)
::method add private
  expose lines pad pieces spent
  use strict arg line
  began = .DateTime~new
  lines~append(line)
  dc = pad~getDC
  self~piece(pad, dc, line)
  pad~freeDC(dc)
  pieces = pieces + 1
  spent = spent + (.DateTime~new - began)~microseconds + (.DateTime~new - began)~seconds * 1000000
::method onDown unguarded
  expose last
  use arg state, pt
  last = pt
  return 0
::method onMove unguarded
  expose last width
  use arg state, pt
  if last == .nil | state~caselessPos('lButton') == 0 then return 0
  self~add(.array~of(last~x, last~y, pt~x, pt~y, width, 1, 'line'))
  last = pt
  return 0
::method onUp unguarded
  expose last pieces spent
  last = .nil
  if pieces > 0 then self~newStatic(102)~setText(pieces 'pieces,' format(spent / pieces / 1000, , 2) 'ms a piece')
  return 0
::method onRing unguarded
  expose width
  use arg state, pt
  self~add(.array~of(pt~x, pt~y, 0, 0, width, 13, 'ring'))
  return 0
::method onWidth unguarded
  expose width
  use arg wParam
  code = wParam // 65536
  if code \== 5 & code \== 4 then return
  width = max(1, wParam % 65536)
  self~newScrollBar(101)~setPos(width)
  self~newStatic(102)~setText('Pen width' width)
::method onClear unguarded
  expose lines pieces spent
  lines = .array~new; pieces = 0; spent = 0
  self~redrawControl(100, .true)
::method module_version
  return '0.1-dev22'
::method module_lastChanged
  return '2026-12-31'
