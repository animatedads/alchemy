/* oodowncheck.rex: ooDialog's native renderer (oodnative.cls): the text of a dialog that is too
   wide for the screen.  One whose program puts every control at a place of its own for the
   screen it has (a phone's layout) gets text of a desktop's size; one that leaves a control
   where it was designed keeps the small text that makes its places fit.
   Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
.local~owncheck.results = .array~new
passed = 0; failed = 0
do leaves over .array~of(.false, .true)
  dialog = .OwnCheck~new
  dialog~leaves = leaves
  dialog~create(10, 10, 480, 300, 'Own', 'CENTER THICKFRAME')
  dialog~execute('SHOWTOP')
end
do line over .local~owncheck.results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
say
say 'OODOWNCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class OwnCheck subclass UserDialog
::attribute leaves unguarded           -- does it leave a control where it was designed?
::attribute told unguarded
::method defineDialog
  self~told = 0
  self~createPushButton(101, 6, 6, 200, 14, , 'One')
  self~createPushButton(102, 240, 6, 200, 14, , 'Two')
  self~createEdit(103, 6, 30, 400, 200, 'MULTILINE')
  self~createStaticText(104, 6, 280, 400, 9, , 'The line under it')
  self~createEdit(105, 1, 1, 1, 1)                 -- (a dot: kept for measuring, as the designer's studio has one)
  self~connectResize('onSize')
::method initDialog
  self~start('drive')
::method onSize unguarded
  self~told = self~told + 1
  r = self~clientRect
  w = r~right - r~left; h = r~bottom - r~top
  call put self~newPushButton(101), 0, 0, w % 2, 38
  call put self~newPushButton(102), w % 2, 0, w - w % 2, 38
  call put self~newEdit(103), 0, 40, w, h - 70
  if \self~leaves then call put self~newStatic(104), 0, h - 28, w, 26
  return 0
::method note unguarded
  use strict arg ok, what
  .local~owncheck.results~append((ok + 0) what)
::method drive unguarded
  signal on any name broke
  .Android~post('test.root', 720, 1360)~flush      -- 360 by 680 dp
  call SysSleep 1
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  designed = renderer~spOf(top~points)
  if self~leaves then do
    self~note(top~sp < designed * 0.7, 'one control left where it was designed: the small text stays:' top~sp 'of' designed)
  end
  else do
    self~note(abs(top~sp - designed * 0.8) < 0.1, 'every control placed for the screen: the text of a desktop:' top~sp 'of' designed)
    self~note(top~control(101)~fittedSize == top~sp~format(, 1), 'its buttons have it:' top~control(101)~fittedSize)
    told = self~told
    self~note(told >= 2, 'and the program was told its size again:' told)
    call SysSleep 0.6
    self~note(self~told == told, 'once, not for ever:' self~told)
    box = top~control(103)~box
    self~note(box[3] = 360, 'the places are the program''s:' box~makeString('L', ' '))
    .Android~post('test.root', 1360, 720)~flush
    call SysSleep 0.8
    self~note(abs(top~sp - designed * 0.8) < 0.1, 'turned, it stays:' top~sp)
  end
  self~ok
  return
broke:
  self~note(.false, 'the check broke:' condition('O')~message 'line' condition('O')~position)
  self~ok
::routine put
  use strict arg c, x, y, w, h
  c~moveTo(x, y); c~resizeTo(w, h)
