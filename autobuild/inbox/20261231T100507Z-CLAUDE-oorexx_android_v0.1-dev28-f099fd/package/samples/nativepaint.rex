/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* nativepaint.rex: paint with a finger on a native canvas, from Rexx.  Each  */
/* touch event is one message to Rexx and one crossing back with the stroke's */
/* next piece.  Close prints how many pieces were painted and what one cost.  */
.Android~clear                 -- nothing of a program before this one
painter = .Painter~new
say 'Paint on the Native tab. Close there ends it.'
.Android~pump
painter~report
.Android~clear
return 0

::requires 'android.cls'

::class Painter
::method init
  expose canvas colours colour lastX lastY pieces points spent width
  pieces = 0; points = 0; spent = 0; lastX = 0; lastY = 0; width = 6
  colours = .array~of('#000000', '#d32f2f', '#1976d2', '#388e3c', '#f9a825')
  colour = 1
  size = .Android~rootSize
  bar = .Android~dp(56)
  canvas = .Android~view('canvas')
  canvas~placePx(0, bar, size[1], size[2] - bar)
  canvas~draw('C #ffffff', 'X', 'C' colours[colour], 'W' width)
  canvas~on('touch', self, 'onTouch')
  names = .array~of('Colour', 'Thicker', 'Clear', 'Close')
  each = size[1] % names~items
  do i = 1 to names~items
    button = .Android~view('button')
    button~text = names[i]
    button~placePx((i - 1) * each, 0, each, bar)
    button~on('click', self, 'on'names[i])
  end
  .Android~onRoot('resize', self, 'onResize')
::method onTouch unguarded
  expose canvas lastX lastY pieces points spent
  use arg , extra
  parse var extra what rest
  started = .DateTime~new
  if what == 'down' then do
    parse var rest lastX lastY
    canvas~draw('P' lastX lastY)
  end
  else do
    canvas~draw('P' lastX lastY rest)
    lastY = rest~word(rest~words)
    lastX = rest~word(rest~words - 1)
    points = points + rest~words % 2
  end
  .Android~flush
  elapsed = .DateTime~new - started
  spent = spent + elapsed~seconds * 1000 + elapsed~microseconds / 1000
  pieces = pieces + 1
::method onColour unguarded
  expose canvas colours colour
  colour = colour // colours~items + 1
  canvas~draw('C' colours[colour])
::method onThicker unguarded
  expose canvas width
  width = width + 6
  if width > 36 then width = 6
  canvas~draw('W' width)
::method onClear unguarded
  expose canvas colours colour
  canvas~draw('C #ffffff', 'X', 'C' colours[colour])
::method onClose unguarded
  .Android~stop
::method onResize unguarded
  expose canvas
  use arg , extra
  parse var extra wide high
  bar = .Android~dp(56)
  canvas~placePx(0, bar, wide, high - bar)
::method report
  expose pieces points spent
  if pieces == 0 then say 'Nothing was painted.'
  else say 'TIMING' pieces 'stroke pieces,' points 'points:' format(spent / pieces, , 2) 'ms a piece in Rexx and across'
::method module_version
  return '0.1-dev28'
::method module_lastChanged
  return '2026-12-31'
