/* oodrebarcheck.rex: ooDialog's native renderer (oodnative.cls): the re-bar.  Bands are
   stacked, one to a row, each with its words and the control it holds.  Run with
   OOD_RENDERER=native and the stand-in (ANDROIDFAKE=1).
   Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).                               */
passed = 0; failed = 0
dialog = .RebarCheck~new
dialog~create(10, 10, 200, 130, 'Re-bar', 'CENTER')
ended = dialog~execute('SHOWTOP')
do line over dialog~results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
if ended == 1 then do; passed = passed + 1; say 'PASS  the dialog ended with OK'; end
else do; failed = failed + 1; say 'FAIL  the dialog ended with OK'; end
say
say 'OODREBARCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class RebarCheck subclass UserDialog inherit CreateWindows
::attribute results
::method defineDialog
  self~results = .array~new
  self~createEdit(100, 6, 60, 80, 14)
  self~createPushButton(IDOK, 144, 110, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  self~initCreateWindows
  self~start('drive')
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  rb = self~createReBarWindow(62)
  self~note(rb \== .nil, 'a re-bar is made')
  one = .ReBarBandInfo~new
  one~text = 'Find "it"'
  one~child = self~newEdit(100)
  two = .ReBarBandInfo~new
  two~text = 'Second'
  two~style = 'BREAK'
  self~note(rb~insertBand(one) & rb~insertBand(two) & rb~getBandCount == 2, 'two bands are in:' rb~getBandCount)
  call SysSleep 0.5
  got = rb~getBandInfo(1)
  self~note(got \== .nil, 'a band is read back')
  if got \== .nil then self~note(got~text == 'Find "it"', 'with its words whole:' got~text)
  self~note(rb~getRowCount == 2, 'two rows:' rb~getRowCount)
  high = rb~getBarHeight
  self~note(high >= 60, 'the bar is as tall as its bands:' high)
  edit = top~control(100)~box
  self~note(edit[2] < high / 2 & edit[1] > 10, 'the first band''s control is in the band:' edit[1] edit[2] edit[3] edit[4])
  self~note(rb~moveBand(2, 1) & rb~getBandInfo(1)~text == 'Second', 'a band is moved up')
  rb~showBand(1, .false)
  call SysSleep 0.3
  self~note(rb~getRowCount == 1, 'a hidden band takes no row:' rb~getRowCount)
  self~note(rb~deleteBand(1) & rb~getBandCount == 1, 'a band is deleted:' rb~getBandCount)
  rb~deleteBand(1)
  a = .ReBarBandInfo~new(, 'A', , , , 80)
  b = .ReBarBandInfo~new(, 'B', , , , 80)
  rb~insertBand(a); rb~insertBand(b)
  call SysSleep 0.3
  self~note(rb~getRowCount == 1 & rb~getRect(2)~left == rb~getRect(1)~right, 'bands that fit share a row:' rb~getRowCount)
  self~ok
  return
broke:
  c = condition('O'); say 'the driver failed:' c~code c~message 'at line' c~position
  self~note(.false, 'the driver ran to its end')
  self~ok
