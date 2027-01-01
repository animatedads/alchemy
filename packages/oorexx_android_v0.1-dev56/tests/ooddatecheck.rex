/* ooddatecheck.rex: ooDialog's native renderer (oodnative.cls): date and time pickers.
   Run with OOD_RENDERER=native and the stand-in (it picks 2027-01-02 and 14:45).
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
dialog = .DateCheck~new
dialog~create(10, 10, 200, 160, 'Dates', 'CENTER')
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
say 'OODDATECHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class DateCheck subclass UserDialog
::attribute results unguarded
::attribute got unguarded
::attribute quarter unguarded
::method defineDialog
  self~results = .array~new
  self~got = ''
  self~quarter = 1
  self~createDateTimePicker(100, 6, 6, 180, 14, 'TIME')
  self~createDateTimePicker(101, 6, 26, 180, 14, 'LONG')
  self~createDateTimePicker(102, 6, 46, 180, 14, 'SHORT CANPARSE SHOWNONE')
  self~createDateTimePicker(103, 6, 66, 180, 14, 'SHORT')
  self~createPushButton(IDOK, 144, 140, 50, 14, 'DEFAULT', 'OK')
  do id = 100 to 103
    self~connectDateTimePickerEvent(id, 'DATETIMECHANGE', 'changed')
  end
  self~connectDateTimePickerEvent(101, 'DROPDOWN', 'drop')
  self~connectDateTimePickerEvent(101, 'CLOSEUP', 'drop')
  self~connectDateTimePickerEvent(102, 'USERSTRING', 'typed')
  self~connectDateTimePickerEvent(103, 'FORMAT', 'own')
  self~connectDateTimePickerEvent(103, 'KEYDOWN', 'ownKey')
::method initDialog
  do id = 100 to 103
    self~newDateTimePicker(id)~setDateTime(.DateTime~fromIsoDate('2026-03-15T09:30:20.000000'))
  end
  self~newDateTimePicker(103)~setFormat("X 'of' yyyy'; it''s' MMM d',' h':'mm tt")
  self~start('drive')
::method changed unguarded
  use arg dt, valid, id
  if valid then self~got = self~got 'change' id dt~isoDate~left(19)
  else self~got = self~got 'change' id 'none'
::method drop unguarded
  self~got = self~got 'drop'
::method typed unguarded
  use arg dt, text
  parse var text d '.' m '.' y
  return .DateTime~fromIsoDate(y'-'m'-'d'T00:00:00.000000')
::method own unguarded
  return 'Q' || self~quarter
::method ownKey unguarded
  use arg field, dt, key
  if key == 38 then self~quarter = self~quarter + 1
  return dt~addDays(92)
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method touch unguarded
  use strict arg top, id, answer = '', text = ''
  self~got = ''
  if answer \== '' then .local~alchemy.android~post('test.answer', answer)~flush
  if text \== '' then .local~alchemy.android~post('test.answer', 'OK', text)~flush
  .Android~inject(top~control(id)~nativeView, 'click')
  call SysSleep 0.7
  return self~got~strip
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  top = .js~page~renderer~dialog(.js~page~renderer~topDialog)
  shown = top~control(100)~dateShown
  self~note(shown == '09:30:20', 'a TIME picker shows a time:' shown)
  said = self~touch(top, 100)
  self~note(said == 'change 100 2026-03-15T14:45:00', 'and a touch chooses a time, the date kept:' said)
  shown = top~control(101)~dateShown
  self~note(shown == 'Sunday, 15 March 2026', 'a LONG picker:' shown)
  said = self~touch(top, 101)
  self~note(said == 'drop drop change 101 2027-01-02T09:30:20', 'its events in order, the time kept:' said)
  said = self~touch(top, 102, 'Type it', '24.12.2026')
  self~note(said == 'change 102 2026-12-24T00:00:00', 'a typed text, read by the program:' said)
  said = self~touch(top, 102, 'No date')
  self~note(said == 'change 102 none' & self~newDateTimePicker(102)~getDateTime == .nil, 'no date:' said)
  said = self~touch(top, 102, 'Choose the date')
  self~note(said == 'change 102 2027-01-02T00:00:00', 'and a date again:' said)
  shown = top~control(103)~dateShown
  self~note(shown == "Q1 of 2026; it's Mar 15, 9:30 AM", "a format with the program's own field:" shown)
  said = self~touch(top, 103, 'Q1 up')
  call SysSleep 0.3
  shown = top~control(103)~dateShown
  self~note(shown == "Q2 of 2026; it's Jun 15, 9:30 AM", 'the own field goes up:' shown)
  said = self~touch(top, 103, 'Choose the date')
  self~note(said == 'change 103 2027-01-02T14:45:00', 'a format with both asks for both:' said)
  self~newDateTimePicker(101)~setRange(.array~of(.DateTime~fromIsoDate('2026-01-01T00:00:00.000000'), .DateTime~fromIsoDate('2026-12-31T00:00:00.000000')))
  day = self~newDateTimePicker(101)~getDateTime~isoDate~left(10)
  self~note(day == '2026-12-31', 'a range holds the date:' day)
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
