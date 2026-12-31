/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* androidcheck.rex: the .Android class on this device, checked without a     */
/* finger, and the cost of crossing to the screen thread, measured.           */
passed = 0
failed = 0
say 'Android check:' .Android~model', Android SDK' .Android~sdk', locale' .Android~locale', density' .Android~density', screen' .Android~widthPx 'x' .Android~heightPx
call check 'the device says what it is', .Android~sdk~datatype('W') & .Android~locale \== ''

.Android~clipboard = 'copied by Rexx'
call check 'clipboard written and read back', .Android~clipboard == 'copied by Rexx'

textSize = .Android~measure('Hello, Android', 16)
call check 'a text is measured ('textSize[1] 'x' textSize[2] 'px)', textSize[1] > 0 & textSize[2] > 0

checker = .Checker~new
label = .Android~view('label')
edit = .Android~view('edit')
button = .Android~view('button')
label~place(16, 16, 300, 32)
edit~place(16, 56, 300, 48)
button~place(16, 112, 140, 48)
label~text = 'made by Rexx'
button~text = 'Press'
button~on('click', checker, 'pressed')
edit~on('change', checker, 'changed')
call check 'operations wait until they are needed', .Android~waiting >= 9
call check 'a view gives back the text it was given', label~text == 'made by Rexx'
call check 'nothing waits after an answer', .Android~waiting == 0

edit~text = 'typed by Rexx'
button~click
checkEnd = .DateTime~new~addSeconds(3)
do while (checker~presses == 0 | checker~lastChange \== 'typed by Rexx') & .DateTime~new < checkEnd
  checkEvent = .Android~nextEvent(0.2)
  if checkEvent \== .nil then checkEvent~dispatch
end
call check 'a click came back as a message', checker~presses == 1
call check 'a change of the edit came back with its text', checker~lastChange == 'typed by Rexx'
call check 'the handler was given the view', checker~lastView == button

/* the other kinds of view: what the program sets is what it reads back */
list = .Android~view('list')
list~place(16, 160, 200, 120)
list~items = .array~of('ooRexx', 'ooDialog', 'Wire')
list~selected = 2
call check 'a list keeps the selection it was given', list~selected == 2
combo = .Android~view('combo')
combo~place(16, 290, 200, 48)
combo~items = .array~of('one', 'two', 'three')
combo~selected = 3
call check 'a combo keeps the selection it was given', combo~selected == 3
slider = .Android~view('slider')
slider~place(16, 340, 200, 40)
slider~max = 200
slider~value = 150
call check 'a slider keeps its value', slider~value == 150
box = .Android~view('check')
box~place(16, 380, 200, 40)
box~on('change', checker, 'onChange')
box~checked = .true
call check 'a check box is checked by the program', box~checked
canvas = .Android~view('canvas')
canvas~placePx(0, 900, 200, 100)
canvas~draw('C #ff0000', 'F 0 0 200 100', 'C #000000', 'W 4', 'L 0 0 200 100', 'T 10 60 drawn by Rexx')
call check 'a canvas keeps what was painted', canvas~pixel(190, 10)~right(6)~lower == 'ff0000' | canvas~pixel(190, 10) == '#ff000000'
size = .Android~rootSize
call check 'the Native tab has a size ('size[1] 'x' size[2] 'px)', size[1] > 0 & size[2] > 0

/* a stroke as a paint program sends it: 200 pieces, each its own crossing, and all in one */
strokeStart = .DateTime~new
do piece = 1 to 200
  canvas~draw('P' piece 10 piece + 1 12)
  .Android~flush
end
elapsed = .DateTime~new - strokeStart
strokeMs = elapsed~seconds * 1000 + elapsed~microseconds / 1000
say 'TIMING 200 stroke pieces, a crossing each:' format(strokeMs, , 1) 'ms ('format(strokeMs / 200, , 2) 'ms each)'

/* what a crossing costs: one call with many operations, and many calls with one.
   The queueing (Rexx only) and the crossing (Android's work) are timed apart. */
manyCount = 1000
timeStart = .DateTime~new
do manyCount
  label~text = 'batch'
end
elapsed = .DateTime~new - timeStart
queueMs = elapsed~seconds * 1000 + elapsed~microseconds / 1000
timeStart = .DateTime~new
.Android~flush
elapsed = .DateTime~new - timeStart
crossMs = elapsed~seconds * 1000 + elapsed~microseconds / 1000
singleCount = 200
timeStart = .DateTime~new
do singleCount
  call measureOne label
end
elapsed = .DateTime~new - timeStart
singleMs = elapsed~seconds * 1000 + elapsed~microseconds / 1000
say 'TIMING' manyCount 'operations queued in Rexx:' format(queueMs, , 1) 'ms ('format(queueMs * 1000 / manyCount, , 1) 'us each)'
say 'TIMING' manyCount 'operations in one crossing:' format(crossMs, , 1) 'ms ('format(crossMs * 1000 / manyCount, , 1) 'us each)'
say 'TIMING' singleCount 'crossings of one operation:' format(singleMs, , 1) 'ms ('format(singleMs / singleCount, , 2) 'ms each)'
/* an operation, queueing included, against an operation that crosses alone */
call check 'an operation in a batch is cheaper than an operation that crosses alone', (queueMs + crossMs) / manyCount < singleMs / singleCount

/* for comparison, the same count of crossings to the web view (ooDialog's page) */
webMs = webCrossings(singleCount)
if webMs < 0 then say 'TIMING the web view is not there to compare with'
else say 'TIMING' singleCount 'crossings to the web view:' format(webMs, , 1) 'ms ('format(webMs / singleCount, , 2) 'ms each)'

.Android~clear
say
say 'ANDROIDCHECK' passed 'passed,' failed 'failed'
return failed

measureOne:
  return arg(1)~text

webCrossings: procedure
  signal on syntax name webAbsent
  webStart = .DateTime~new
  do arg(1)
    webAnswer = AndroidWebEval('1+1')
  end
  webElapsed = .DateTime~new - webStart
  return webElapsed~seconds * 1000 + webElapsed~microseconds / 1000
webAbsent:
  return -1

check:
  if arg(2) then do
    passed = passed + 1
    say 'PASS ' arg(1)
  end
  else do
    failed = failed + 1
    say 'FAIL ' arg(1)
  end
  return

::requires 'android.cls'
::routine AndroidWebEval external "LIBRARY orxhost AndroidWebEval"

::class Checker
::attribute presses
::attribute lastChange
::attribute lastView
::method init
  expose presses lastChange lastView
  presses = 0
  lastChange = ''
  lastView = .nil
::method pressed unguarded
  expose presses lastView
  use arg view, extra
  presses = presses + 1
  lastView = view
::method changed unguarded
  expose lastChange
  use arg view, extra
  lastChange = extra
::method module_version
  return '0.1-dev20'
::method module_lastChanged
  return '2026-12-31'
