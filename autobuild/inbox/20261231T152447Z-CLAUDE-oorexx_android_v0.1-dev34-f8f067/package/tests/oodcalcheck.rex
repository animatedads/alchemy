/* oodcalcheck.rex: ooDialog's native renderer (oodnative.cls): the month calendar.
   The program's calls are answered from the kept state, and a touch opens Android's
   date dialog (the stand-in's always answers 2 January 2027).  Run with
   OOD_RENDERER=native and the stand-in (ANDROIDFAKE=1).
   Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                               */
passed = 0; failed = 0
dialog = .CalCheck~new
dialog~create(10, 10, 180, 130, 'Calendar', 'CENTER')
ended = dialog~execute('SHOWTOP')
do line over dialog~results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
if ended == 1 then do; passed = passed + 1; say 'PASS  the dialog ended with OK'; end
else do; failed = failed + 1; say 'FAIL  the dialog ended with OK'; end
say
say 'OODCALCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class CalCheck subclass UserDialog
::attribute results
::attribute seen
::method defineDialog
  self~results = .array~new
  self~seen = ''
  self~createMonthCalendar(100, 6, 6, 160, 90)
  self~createPushButton(IDOK, 124, 110, 50, 14, 'DEFAULT', 'OK')
  self~connectMonthCalendarEvent(100, 'SELCHANGE', onSelChange)
  self~connectMonthCalendarEvent(100, 'RELEASED', onReleased)
::method initDialog
  self~start('drive')
::method onSelChange unguarded
  use arg first
  self~seen = self~seen 'selchange' first~isoDate~left(10)
  return 0
::method onReleased unguarded
  self~seen = self~seen 'released'
  return 0
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  view = renderer~dialog(renderer~topDialog)~control(100)~view
  cal = self~newMonthCalendar(100)
  self~note(cal~date~isoDate~left(10) == .DateTime~new~isoDate~left(10), 'it starts on today')
  cal~date = .DateTime~fromIsoDate('2026-11-14T00:00:00.000000')
  self~note(cal~date~isoDate~left(10) == '2026-11-14', 'the date set is the date read:' cal~date~isoDate~left(10))
  self~note(view~text == '14/11/2026' | view~text == '11/14/2026', 'the view shows it:' view~text)
  self~note(cal~getFirstDayOfWeek == 6, 'the week starts on Sunday until set')
  cal~setFirstDayOfWeek('MONDAY')
  self~note(cal~getFirstDayOfWeek == 0, 'and on Monday when set')
  shown = .array~of(.nil, .nil)
  months = cal~getMonthRange(shown)
  self~note(months == 1 & shown[1]~isoDate~left(10) == '2026-11-01' & shown[2]~isoDate~left(10) == '2026-11-30', 'the month shown is November 2026')
  months = cal~getMonthRange(shown, 'PARTIAL')
  self~note(months == 3 & shown[1]~isoDate~left(10) == '2026-10-26' & shown[2]~isoDate~left(10) == '2026-12-06', 'with the days around it: 26 October to 6 December')
  .Android~inject(view, 'click', '')
  call SysSleep 1
  self~note(cal~date~isoDate~left(10) == '2027-01-02', 'a day picked in Android''s dialog is the date:' cal~date~isoDate~left(10))
  self~note(self~seen~strip == 'selchange 2027-01-02 released', 'the program was told:' self~seen~strip)
  cal~setRange(.array~of(.DateTime~fromIsoDate('2026-12-01T00:00:00.000000'), .DateTime~fromIsoDate('2026-12-20T00:00:00.000000')))
  self~note(cal~date~isoDate~left(10) == '2026-12-20', 'a range moves the date inside it:' cal~date~isoDate~left(10))
  .Android~inject(view, 'click', '')
  call SysSleep 1
  self~note(cal~date~isoDate~left(10) == '2026-12-20', 'a day picked outside the range changes nothing:' cal~date~isoDate~left(10))
  self~ok
  return
broke:
  say 'the driver failed:' condition('C') condition('D') 'at line' sigl
  self~note(.false, 'the driver ran to its end')
  self~ok
