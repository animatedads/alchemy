/* oodroomcheck.rex: ooDialog's native renderer (oodnative.cls): a dialog and the room of the
   screen: what is too high is scrolled, what is too wide is made to fit.
   Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
dialog = .RoomCheck~new
dialog~create(10, 10, 260, 240, 'Room', 'CENTER')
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
say 'OODROOMCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class RoomCheck subclass UserDialog
::attribute results unguarded
::method defineDialog
  self~results = .array~new
  self~createEdit(100, 6, 6, 240, 12)
  self~createRadioButton(101, 6, 30, 100, 9, , 'one')
  self~createRadioButton(102, 6, 39, 100, 9, , 'two')
  self~createStaticText(103, 6, 50, 34, 9, , 'Discount')
  self~createStaticText(104, 6, 60, 34, 9, , 'City')
  self~createStaticText(105, 6, 70, 20, 9, , 'A text that is far too long for it')
  self~createPushButton(IDOK, 200, 220, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  self~start('drive')
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method screen unguarded
  use strict arg wide, high
  .Android~post('test.root', wide, high)~flush
  call SysSleep 0.8
::method place unguarded               -- left, top, wide, high in dp, as Android was told
  use strict arg view
  parse value .Android~ask('view.get', view~id, 'rule.place') with x y w h
  each = .Android~density
  return .array~of(x / each, y / each, w / each, h / each)
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  self~screen(2000, 2400)
  self~note(top~viewHigh == top~high, 'with room for all nothing is scrolled:' top~viewHigh top~high)
  self~screen(720, 1360)                             -- 360 by 680 dp
  self~note(top~wide <= 360, 'upright it is no wider than the screen:' top~wide)
  self~note(top~viewHigh + top~bar <= 680, 'nor higher:' top~viewHigh)
  self~screen(1360, 720)                             -- turned: 680 by 360 dp
  self~note(top~viewHigh + top~bar <= 360, 'turned, what shows is no higher than the screen:' top~viewHigh)
  self~note(top~high > top~viewHigh, 'and the rest is scrolled:' top~high)
  outer = self~place(top~scroller); inner = self~place(top~client)
  self~note(abs(outer[4] - top~viewHigh) < 1 & abs(inner[4] - top~high) < 1, 'Android was told so:' outer[4] inner[4])
  ok = self~place(top~control(1)~nativeView)
  self~note(ok[2] + ok[4] <= inner[4], 'the button at the bottom is in what is scrolled:' ok[2]~format(, 0) 'of' inner[4])
  self~note(top~sp >= renderer~spOf(top~points) * 0.6, 'the text is still to be read:' top~sp)
  self~screen(720, 1360)
  one = self~place(top~control(101)~nativeView); two = self~place(top~control(102)~nativeView)
  factor = .Android~ask('view.get', top~control(101)~nativeView~id, 'rule.scale')
  self~note(one[2] + one[4] * factor <= two[2] + 1, 'a radio button does not lie over the next:' (one[2] + one[4] * factor)~format(, 1) two[2]~format(, 1))
  self~note(one[4] >= 26, 'and Android has the height it needs for its ring:' one[4])
  long = top~control(103)~fittedSize; short = top~control(104)~fittedSize; worst = top~control(105)~fittedSize
  self~note(short == top~sp~format(, 1), 'a text that fits keeps the size of its dialog:' short)
  self~note(worst < short & worst >= 7, 'one that does not is written smaller, but not too small:' worst)
  self~newStatic(104)~setText('City of residence')
  call SysSleep 0.3
  self~note(top~control(104)~fittedSize < short, 'so is a new text that is longer:' top~control(104)~fittedSize)
  self~newStatic(104)~setText('Town')
  call SysSleep 0.3
  self~note(top~control(104)~fittedSize == short, 'and a short one is as it was:' top~control(104)~fittedSize)
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
