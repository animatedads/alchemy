/* androidextra.rex: what androidcheck.rex cannot do without a finger, against the
   stand-in of tests/hosttest (ANDROIDFAKE=1): the message box, the file picker,
   events kept while one of them waits, and an operation Android refuses.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                          */
passed = 0; failed = 0
watcher = .Watcher~new
button = .Android~view('button')
button~on('click', watcher, 'onClick')
button~click                                   -- its event is waiting while the box is up
pressed = .Android~messageBox('Carry on?', 'Check', 'Yes', 'No')
call check 'the message box answered with a button (' || pressed || ')', pressed == 1
call check 'nothing was delivered while the box waited', watcher~clicks == 0
event = .Android~nextEvent(1)
if event \== .nil then event~dispatch
call check 'the click kept back was delivered afterwards', watcher~clicks == 1
path = .Android~pickFile('text/plain')
call check 'the file picker answered (nothing chosen: "' || path || '")', path == ''
.Android~onRoot('resize', watcher, 'onResize')
call check 'a root handler is kept', .Android~rootHandler('resize') \== .nil
label = .Android~view('label')
refused = .false
signal on syntax name wasRefused
label~draw('L 0 0 1 1')
.Android~flush
signal after
wasRefused:
  refused = condition('A')[1]~pos('not a canvas') > 0
after:
call check 'drawing on a label is refused with its reason', refused
say
say 'ANDROIDEXTRA' passed 'passed,' failed 'failed'
return failed

check: procedure expose passed failed
  if arg(2) then do; passed = passed + 1; say 'PASS ' arg(1); end
  else do; failed = failed + 1; say 'FAIL ' arg(1); end
  return

::requires 'android.cls'
::class Watcher
::attribute clicks
::method init
  expose clicks
  clicks = 0
::method onClick
  expose clicks
  clicks = clicks + 1
::method onResize
::method module_version
  return '0.1-dev12'
::method module_lastChanged
  return '2026-12-31'
