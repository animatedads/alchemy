/* oodentercheck.rex: ooDialog's native renderer (oodnative.cls): Enter in an entry field, the
   last styles, and the parts of a month calendar.
   Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
call writeBmp 'middle.bmp', 'ff0000'x
dialog = .EnterCheck~new
dialog~create(10, 10, 220, 240, 'Enter', 'CENTER')
ended = dialog~execute('SHOWTOP')
passed = 0; failed = 0
do line over dialog~results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
if ended == 1 then do; passed = passed + 1; say 'PASS  the dialog ended with OK, by Enter'; end
else do; failed = failed + 1; say 'FAIL  the dialog ended with OK, by Enter:' ended; end
say
say 'OODENTERCHECK' passed 'passed,' failed 'failed'
return failed

/* a 2x2 bitmap of one colour (24 bit; each row of 6 bytes is padded to 8) */
writeBmp: procedure
  use arg file, colour
  row = colour || colour || '0000'x
  head = 'BM' || le(54 + 16) || le(0) || le(54) || le(40) || le(2) || le(2) || '01001800'x || le(0) || le(16) || le(2835) || le(2835) || le(0) || le(0)
  stream = .stream~new(file)
  stream~open('write replace')
  stream~charOut(head || row || row)
  stream~close
  return
le: procedure
  return reverse(d2c(arg(1), 4))

::requires 'ooDialog.cls'

::class EnterCheck subclass UserDialog
::attribute results unguarded
::attribute got unguarded
::method defineDialog
  self~results = .array~new
  self~got = ''
  self~createEdit(100, 6, 6, 90, 12)
  self~createEdit(101, 6, 22, 90, 30, 'MULTILINE')
  self~createEdit(102, 6, 56, 90, 30, 'MULTILINE NOWANTRETURN')
  self~createCheckBox(103, 6, 90, 90, 10, 'LTEXT', 'Mark on the right')
  self~createCheckBox(104, 6, 102, 90, 10, '', 'Mark on the left')
  self~createStaticText(105, 6, 116, 90, 10, 'BORDER', 'In a frame')
  self~createStaticImage(109, 6, 130, 60, 40, 'BITMAP CENTERIMAGE SUNKEN')
  self~createListBox(106, 110, 6, 90, 50, 'KEYINPUT')
  self~createMonthCalendar(107, 110, 60, 100, 90)
  self~createMonthCalendar(108, 110, 154, 100, 60, 'NOTODAY WEEKNUMBERS DAYSTATE')
  self~createPushButton(110, 6, 200, 50, 14, 'DEFAULT', 'Find', onFind)
  self~createPushButton(IDOK, 60, 200, 40, 14, , 'OK')
  self~connectListBoxEvent(106, 'KEYDOWN', onKey)
::method initDialog
  list = self~newListBox(106)
  list~add('one'); list~add('two'); list~add('three')
  self~newStatic(109)~setImage(.Image~getImage('middle.bmp'))
  self~newMonthCalendar(107)~date = .DateTime~fromStandardDate('20261118')
  self~newMonthCalendar(108)~date = .DateTime~fromStandardDate('20261118')
  self~start('drive')
::method onFind unguarded
  self~got = self~got 'find'
  return 0
::method onKey unguarded
  use arg word
  self~got = self~got 'key' (word // 65536) (word % 65536)
  return -1
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method rule unguarded
  use strict arg top, id, name
  return .Android~ask('view.get', top~control(id)~nativeView~id, 'rule.'name)
::method part unguarded               -- a part of a calendar: dates, name, and the rectangle
  use strict arg id, part, row = .nil, col = .nil
  info = .directory~new
  info['PART'] = part; info['WHAT'] = 'DATE NAME RECT'
  if row \== .nil then info['ROW'] = row
  if col \== .nil then info['COL'] = col
  if \self~newMonthCalendar(id)~getGridInfo(info) then return .nil
  return info
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  self~note(self~rule(top, 100, 'enter') == 1 & self~rule(top, 101, 'enter') == '' & self~rule(top, 102, 'enter') == 1,,
    'Enter is told by a field of one line and by NOWANTRETURN, not by a text')
  .Android~inject(top~control(100)~nativeView, 'enter'); call SysSleep 0.4
  self~note(self~got~strip == 'find', 'Enter presses the default button:' self~got)
  self~got = ''
  .Android~inject(top~control(102)~nativeView, 'enter'); call SysSleep 0.4
  self~note(self~got~strip == 'find', 'and from a text made with NOWANTRETURN:' self~got)
  self~got = ''
  self~newPushButton(110)~disable; call SysSleep 0.3
  .Android~inject(top~control(100)~nativeView, 'enter'); call SysSleep 0.4
  self~note(self~got == '', 'a disabled default button is not pressed')
  self~note(self~rule(top, 103, 'side') == 'right' & self~rule(top, 104, 'side') == '', 'LTEXT has its mark on the right')
  self~note(self~rule(top, 105, 'outline') == '#7a7a7a', 'BORDER of a text is a frame')
  boxed = .Android~ask('view.get', top~control(109)~layer~view~id, 'rule.boxed')
  self~note(boxed~word(2) == 'C' & boxed~right(10) == 'middle.bmp' & self~rule(top, 109, 'outline') == '#a0a0a0',,
    'CENTERIMAGE is drawn in the middle, SUNKEN has a frame:' boxed)
  list = self~newListBox(106)
  list~selectIndex(2)
  list~assignFocus; call SysSleep 0.3
  renderer~hardwareKey(0, '29'); call SysSleep 0.4          -- Android's key code of A
  self~note(self~got~strip == 'key 65 1', 'a key in a KEYINPUT list is told with its line:' self~got)
  cell = self~part(107, 'CELL', 4, 4)
  self~note(cell['STARTDATE']~standardDate == '20261125' & cell['NAME'] == 25 & \cell['SELECTED'], 'a cell has its day:' cell['NAME'])
  cell = self~part(107, 'CELL', 3, 4)
  self~note(cell['SELECTED'] == .true, 'the chosen day is known')
  body = self~part(107, 'BODY')
  row = self~part(107, 'ROW', 6)
  r = row['RECT']; b = body['RECT']
  self~note(row['ENDDATE']~standardDate == '20261212' & r~top > b~top & abs(r~bottom - b~bottom) <= 1, 'the last row ends the body:' r~bottom b~bottom)
  self~note(self~part(107, 'ROW', 7) == .nil, 'there is no seventh row')
  self~note(self~part(107, 'HEADER')['NAME'] == 'November 2026', 'the title')
  self~note(self~part(107, 'FOOTER') \== .nil & self~part(108, 'FOOTER') == .nil, 'NOTODAY has no line of today')
  shown = .Android~ask('view.get', top~control(108)~nativeView~id, 'text')
  self~note(shown~pos('week 47') > 0, 'WEEKNUMBERS shows the week:' shown)
  state = .DayState~new(18)
  blank = .DayState~new
  before = top~control(108)~dayIsBold
  self~newMonthCalendar(108)~setDayState(.array~of(state, blank, blank)); call SysSleep 0.3
  self~note(before == .false & top~control(108)~dayIsBold == .true, 'a day of DAYSTATE is bold')
  self~newMonthCalendar(108)~date = .DateTime~fromStandardDate('20261119'); call SysSleep 0.3
  self~note(top~control(108)~dayIsBold == .false, 'the day after is not')
  top~defaultId = 1
  .Android~inject(top~control(100)~nativeView, 'enter')
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
