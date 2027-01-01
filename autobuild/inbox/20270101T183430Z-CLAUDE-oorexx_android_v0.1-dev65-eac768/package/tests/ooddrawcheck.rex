/* ooddrawcheck.rex [SECONDS]: a thread of the program draws on a control, whole pictures between getDC and
   freeDC, while a finger never rests on it and lists are filled from a third thread: nothing may
   lock, and no picture may reach Android half drawn.  Found by lane game-mobile on Tom Dyer's
   phone, 1 January 2027 (REQ-00018541).  To make the finger's side
   as slow as a phone, put  call SysSleep 0.002  before renderer~pointerAt in a copy of oodnative.cls.
   Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
parse arg seconds .
if seconds == '' then seconds = 6
.local~draw.seconds = seconds
dialog = .DrawCheck~new
dialog~create(10, 10, 220, 200, 'Draw', 'CENTER')
dialog~execute('SHOWTOP')
passed = 0; failed = 0
do line over dialog~results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
say
say 'OODDRAWCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class DrawCheck subclass UserDialog
::attribute results unguarded
::attribute live unguarded
::attribute frames unguarded
::attribute moves unguarded
::attribute ended unguarded
::method defineDialog
  self~results = .array~new; self~frames = 0; self~moves = 0; self~ended = 0
  self~createPushButton(100, 6, 6, 200, 100, 'OWNER')
  self~createListView(101, 6, 110, 200, 50, 'REPORT')
  self~createPushButton(IDOK, 150, 180, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  self~newListView(101)~insertColumn(0, 'Name', 60)
  .Mouse~new(self~newPushButton(100))~connectEvent('MOUSEMOVE', onMove, .true)
  self~live = .true
  self~start('paint'); self~start('fill'); self~start('drive')
::method onMove unguarded
  self~moves = self~moves + 1
  return .true
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method paint unguarded                 -- thirty pictures a second, each of 41 parts
  signal on any name broke
  b = self~newPushButton(100)
  brush = self~createBrush('RED')
  call SysSleep 0.5
  do while self~live
    dc = b~getDC
    old = b~objectToDC(dc, brush)
    b~rectangle(dc, 0, 0, 300, 200, 'FILL')
    do i = 1 to 40
      b~rectangle(dc, i, i, i + 9, i + 9)
    end
    b~objectToDC(dc, old)
    b~freeDC(dc)
    self~frames = self~frames + 1
    call SysSleep 0.02
  end
  self~ended = self~ended + 1
  return
broke:
  self~note(.false, 'the painting thread broke:' condition('O')~message 'line' condition('O')~position 'of' condition('O')~program)
::method fill unguarded
  signal on any name broke
  lv = self~newListView(101)
  call SysSleep 0.5
  do n = 1 while self~live
    lv~addRow( , , 'row' n)
    if n // 20 == 0 then lv~deleteAll
    call SysSleep 0.01
  end
  self~ended = self~ended + 1
  return
broke:
  self~note(.false, 'the filling thread broke:' condition('O')~message 'line' condition('O')~position 'of' condition('O')~program)
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  view = top~control(100)~layer~view
  .Android~post('test.access', 'pieces', 41)
  call time 'R'
  do while time('E') < .local~draw.seconds
    .Android~inject(view, 'touch', 'down 20 20')
    do i = 1 to 40
      .Android~inject(view, 'touch', 'move' 20 + i * 4 20 + i // 7 * 9)
      call SysSleep 0.008
    end
    .Android~inject(view, 'touch', 'up 180 20')
  end
  self~live = .false
  call SysSleep 0.5
  self~note(self~ended == 2, 'both threads ran to their end:' self~ended)
  self~note(self~frames > .local~draw.seconds * 5, 'pictures were drawn all the time:' self~frames)
  self~note(self~moves > 20, 'and the finger was told:' self~moves)
  parse value .Android~ask('view.get', view~id, 'rule.pieces') with whole half
  self~note(whole > 10 & half == 0, 'every picture reached Android whole:' whole 'whole,' half 'in pieces')
  self~ok
  return
broke:
  self~note(.false, 'the finger broke:' condition('O')~message 'line' condition('O')~position 'of' condition('O')~program)
  self~live = .false
  self~ok
