/* oodbarcheck.rex: ooDialog's native renderer (oodnative.cls): a rebar's controls come and go
   with their bands, the size of a tool tip, a track bar's keys, and the Customize Toolbar
   dialog, opened by a long press on an adjustable tool bar.
   Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
dialog = .BarCheck~new
dialog~create(10, 10, 240, 200, 'Bars', 'CENTER')
ended = dialog~execute('SHOWTOP')
passed = 0; failed = 0
do line over dialog~results
  parse var line ok what
  if ok then do; passed = passed + 1; say 'PASS ' what; end
  else do; failed = failed + 1; say 'FAIL ' what; end
end
if ended == 1 then do; passed = passed + 1; say 'PASS  the dialog ended with OK'; end
else do; failed = failed + 1; say 'FAIL  the dialog ended with OK:' ended; end
say
say 'OODBARCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class BarCheck subclass UserDialog
::attribute results unguarded
::attribute got unguarded
::method defineDialog
  self~results = .array~new
  self~got = ''
  self~createReBar(100, 0, 0, 0, 0)
  self~createEdit(101, 0, 0, 60, 12)
  self~createEdit(102, 0, 0, 60, 12)
  self~createToolBar(110, 0, 0, 240, 16, 'CCS_ADJUSTABLE CCS_BOTTOM')
  self~createTrackBar(120, 6, 80, 100, 14)
  self~createToolTip(130)
  self~createPushButton(IDOK, 60, 140, 40, 14, 'DEFAULT', 'OK')
::method initDialog
  rb = self~newReBar(100)
  rb~insertBand(.ReBarBandInfo~new(self~newEdit(101), 'One', , , 1))
  rb~insertBand(.ReBarBandInfo~new(self~newEdit(102), 'Two', 'HIDETITLE BREAK', , 2))
  self~newToolBar(110)~addButtons(.array~of(.TbButton~new(301, 'Alpha')))
  self~connectToolBarEvent(110, 'BEGINADJUST', onAdjust)
  self~connectToolBarEvent(110, 'ENDADJUST', onAdjust)
  self~connectToolBarEvent(110, 'QUERYINSERT', onQuery)
  tb = self~newTrackBar(120)
  tb~initRange(0, 10)
  tb~setPos(5)
  do event over .array~of('UP', 'PAGEDOWN', 'TOP')
    self~connectTrackBarEvent(120, event, onTrack)
  end
  self~newToolTip(130)~addTool(self~newPushButton(1), 'A tip of a few words')
  self~start('drive')
::method onAdjust unguarded
  self~got = self~got 'adjust'
  return .true
::method onQuery unguarded
  return .true
::method onTrack unguarded
  use arg word
  self~got = self~got (word // 65536)||':'||(word % 65536)
  return 0
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method told unguarded
  was = ''
  do 6                                   -- until nothing more comes (a slow device needs more than half a second)
    call SysSleep 0.5
    if self~got~strip == was & was \== '' then leave
    was = self~got~strip
  end
  self~got = ''
  return was
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  renderer = .js~page~renderer
  top = renderer~dialog(renderer~topDialog)
  rb = self~newReBar(100)
  info = .directory~new
  first = rb~getRect(1); second = rb~getRect(2)
  rb~hitTestInfo(.Point~new(first~left + 8, first~top + 5), info); one = info~component
  rb~hitTestInfo(.Point~new(second~left + 8, second~top + 5), info); two = info~component
  self~note(one == 'CAPTION' & two == 'CLIENT', 'HIDETITLE shows no title:' one two)
  rb~showBand(1, .false)
  gone = self~newEdit(101)~isVisible
  rb~showBand(1, .true)
  self~note(\gone & self~newEdit(101)~isVisible, 'a control goes and comes with its band')
  rb~deleteBand(2)
  self~note(\self~newEdit(102)~isVisible, 'and is hidden when the band is deleted')
  size = self~newToolTip(130)~getBubbleSize(self~newPushButton(1))
  self~note(size~width > 60 & size~height > 10, 'a tip has a size:' size~width size~height)
  renderer~dialog(renderer~topDialog)~takeFocus(top~control(120))
  renderer~hardwareKey(0, '21'); renderer~hardwareKey(0, '93'); renderer~hardwareKey(0, '122')
  said = self~told
  self~note(said == '0:4 3:6 6:0', 'a track bar''s keys move it as in Windows:' said)
  before = renderer~keys~items
  .Android~inject(top~control(110)~nativeView, 'long', 0)
  said = self~told
  call SysSleep 0.5
  self~note(said == 'adjust' & renderer~keys~items == before + 1, 'a long press opens Customize Toolbar:' said)
  .Android~inject(.nil, 'back')
  said = self~told
  self~note(said == 'adjust' & renderer~keys~items == before, 'Back closes it, and the program is told:' said)
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
