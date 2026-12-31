/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* nativekit.rex: every kind of native view .Android has, in a scroll, with   */
/* its events said on the console; a message box and Android's file picker.   */
.Android~clear                 -- nothing of a program before this one
kit = .Kit~new
say 'The kit is on the Native tab. Close there ends it.'
.Android~pump
.Android~clear
return 0

::requires 'android.cls'

::class Kit
::method init
  expose status slider progress memo scroll
  size = .Android~rootSize
  wide = .Android~toDp(size[1]) - 32
  scroll = .Android~view('scroll')
  scroll~placePx(0, 0, size[1], size[2])
  .Android~onRoot('resize', self, 'onResize')     -- the keyboard, a rotation
  top = 12
  status = self~add(scroll, 'label', top, wide, 28);   status~text = 'Touch something.'; status~font(16, .true)
  top = top + 36
  edit = self~add(scroll, 'edit', top, wide, 48);      edit~hint = 'an edit'; edit~on('change', self, 'said')
  top = top + 56
  memo = self~add(scroll, 'memo', top, wide, 96);      memo~hint = 'a memo: several lines'
  top = top + 104
  check = self~add(scroll, 'check', top, wide % 2, 40); check~text = 'a check'; check~on('change', self, 'said')
  radio = .Android~view('radio', scroll); radio~place(16 + wide % 2, top, wide % 2, 40); radio~text = 'a radio'; radio~on('change', self, 'said')
  top = top + 48
  combo = self~add(scroll, 'combo', top, wide, 48);    combo~items = .array~of('combo: one', 'two', 'three'); combo~on('select', self, 'said')
  top = top + 56
  list = self~add(scroll, 'list', top, wide, 150);     list~items = .array~of('list: ooRexx', 'ooDialog', 'Wire', 'Alchemy', 'Rasen Falcon'); list~on('select', self, 'said')
  top = top + 158
  slider = self~add(scroll, 'slider', top, wide, 40);  slider~max = 100; slider~value = 30; slider~on('change', self, 'slid')
  top = top + 44
  progress = self~add(scroll, 'progress', top, wide, 16); progress~max = 100; progress~value = 30
  top = top + 28
  canvas = self~add(scroll, 'canvas', top, wide, 80)
  canvas~draw('C #eceff1', 'X', 'C #1976d2', 'W 6', 'O 10 10 120 120', 'C #d32f2f', 'E 160 30 80 80', 'C #000000', 'S 40', 'T 270 90 a canvas')
  top = top + 92
  third = wide % 3
  names = .array~of('Box', 'File', 'Close')
  do i = 1 to 3
    button = .Android~view('button', scroll)
    button~text = names[i]
    button~place(16 + (i - 1) * third, top, third - 4, 48)
    button~on('click', self, 'on'names[i])
  end
::method onResize unguarded
  expose scroll
  use arg , extra
  parse var extra wide high
  scroll~placePx(0, 0, wide, high)
::method add
  use strict arg scroll, kind, top, wide, high
  view = .Android~view(kind, scroll)
  view~place(16, top, wide, high)
  return view
::method said unguarded
  expose status
  use arg view, extra
  status~text = view~kind':' extra
  say view~kind 'said' extra
::method slid unguarded
  expose progress status
  use arg , extra
  progress~value = extra
  status~text = 'slider:' extra
::method onBox unguarded
  expose status
  pressed = .Android~messageBox('A message box from Rexx.', 'nativekit', 'Yes', 'No', 'Later')
  status~text = 'box: button' pressed
  say 'box answered' pressed
::method onFile unguarded
  expose status memo
  path = .Android~pickFile('text/*')
  if path == '' then status~text = 'file: none chosen'
  else do
    status~text = 'file:' filespec('N', path)
    file = .stream~new(path)
    memo~text = file~charIn(1, min(file~chars, 2000))
    file~close
  end
  say 'picked "'path'"'
::method onClose unguarded
  .Android~stop
::method module_version
  return '0.1-dev24'
::method module_lastChanged
  return '2026-12-31'
