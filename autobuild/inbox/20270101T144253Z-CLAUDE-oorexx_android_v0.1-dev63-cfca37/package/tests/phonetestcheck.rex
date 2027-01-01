/* phonetestcheck.rex: samples/phonetest.rex from its first dialog to its report, each test
   touched as a finger would and answered.  Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
passed = 0; failed = 0
parse source . . me
folder = filespec('location', me)
.Driver~new~start('go')
call (folder'phonetest.rex')
report = .local~phoneReport
if \report~isA(.array) then report = .array~new
do line over report
  say '  ' line
end
lines = report~makeString('L', '0a'x)
want = .array~of('1 keyboard keeps the size: YES | program saw: "abc"', -
                 '2 space bar and Go key: YES | program saw: "two words"', -
                 '3 password dots, number keys: YES | program saw: 3 letters, number 42', -
                 '4 tabs: YES | program saw: Second', '5 turned sideways: NO | it was cut off', -
                 '6 date and time: YES | program saw: 2027-01-02 14:45', '7 pictures on buttons: YES | program saw: turned off', -
                 '8 coloured rows: YES', '9 a row dragged: YES | program saw: held row 2 dropped', -
                 '10 arrow held down: YES | program saw: stopped at 3', '11 long press menu: YES | program saw: Second', -
                 '12 a long list stays: YES | program saw: Line 58', '13 sliders: YES | program saw: level 30, upright 70', -
                 '14 tree, and a label changed: YES | program saw: Animals Cat Cat is now Tiger', -
                 '15 letters large enough: SKIP', 'Yes 13, No 1, Skip 1')
do line over want
  found = .false
  do have over report
    if have == line then found = .true
  end
  if found then do; passed = passed + 1; say 'PASS ' line; end
  else do; failed = failed + 1; say 'FAIL ' line; end
end
if .Android~clipboard == lines & lines \== '' then do; passed = passed + 1; say 'PASS  the report is on the clipboard'; end
else do; failed = failed + 1; say 'FAIL  the report is on the clipboard'; end
say
say 'PHONETESTCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class Driver
::method go unguarded
  signal on any name broke
  d = .Android~density
  do n = 1 to 15
    top = self~await('Test' n 'of')
    if top == .nil then do; say 'DRIVER: no dialog' n; return; end
    answer = 901
    select case n
      when 1 then do; .Android~inject(top~control(101)~nativeView, 'change', 'abc'); end
      when 2 then do
        .Android~inject(top~control(100)~nativeView, 'change', 'two words'); call SysSleep 0.2
        .Android~inject(top~control(100)~nativeView, 'enter')
      end
      when 3 then do
        .Android~inject(top~control(100)~nativeView, 'change', 'xyz')
        .Android~inject(top~control(101)~nativeView, 'change', '42')
      end
      when 4 then .Android~inject(top~control(100)~tabButton(2), 'click')
      when 5 then do
        answer = 902
        .Android~post('test.answer', 'OK', 'it was cut off')~flush
      end
      when 6 then do
        .Android~inject(top~control(100)~nativeView, 'click'); call SysSleep 0.3
        .Android~inject(top~control(101)~nativeView, 'click')
      end
      when 7 then .Android~inject(top~control(103)~nativeView, 'click')
      when 9 then do
        a = top~control(100); b = top~control(101)
        parse value a~operation('lv.rect', 1, '', '') with . high . low .
        y = format((high + low) / 2 * d, , 0); far = format((b~box[1] - a~box[1] + 20) * d, , 0)
        .Android~inject(a~nativeView, 'drag', 'down' 30 y); call SysSleep 0.3
        .Android~inject(a~nativeView, 'drag', 'move' far y); call SysSleep 0.3
        .Android~inject(a~nativeView, 'drag', 'up' far y)
      end
      when 10 then do 3
        .Android~inject(top~control(101)~extraView(2), 'click'); call SysSleep 0.1
      end
      when 11 then do
        .Android~post('test.answer', 'Second')~flush
        .Android~inject(top~control(100)~nativeView, 'long', 2)
      end
      when 12 then .Android~inject(top~control(100)~nativeView, 'select', 58)
      when 13 then do pair over .array~of(.array~of(100, 30), .array~of(101, 70))
        .Android~inject(top~control(pair[1])~nativeView, 'change', pair[2])
        .Android~inject(top~control(pair[1])~nativeView, 'release'); call SysSleep 0.3
      end
      when 14 then do
        view = top~control(100)~nativeView
        .Android~inject(view, 'select', 1); call SysSleep 0.5
        .Android~inject(view, 'select', 2); call SysSleep 0.5
        .Android~post('test.answer', 'OK', 'Tiger')~flush
        .Android~inject(view, 'select', 2)
      end
      when 15 then answer = 903
      otherwise nop
    end
    call SysSleep 0.9
    .Android~inject(top~control(answer)~nativeView, 'click')
  end
  top = self~await('Report')
  if top == .nil then return
  call SysSleep 0.4
  .Android~inject(top~control(1)~nativeView, 'click')
  return
broke:
  say 'DRIVER BROKE' condition('c') condition('d') condition('o')~message 'line' condition('o')~position
::method await unguarded               -- the top dialog, once it is the one with this title
  use strict arg title
  renderer = .js~page~renderer
  do 100
    top = renderer~dialog(renderer~topDialog)
    if top \== .nil then if top~shown & top~caption~abbrev(title) then do
      call SysSleep 0.3
      return top
    end
    call SysSleep 0.1
  end
  return .nil
