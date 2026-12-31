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
/* the third slice: table, popup, program menu, and the tabs and tree made in Rexx */
table = .Android~view('table')
table~columns(.array~of('Name', 'Lane'), .array~of(160, 120))
table~rows = .array~of(.array~of('ooPaint', 'oopaint'), .array~of('Designer', 'oodialog-designer'))
table~selected = 2
call check 'a table keeps the selection it was given', table~selected == 2
call check 'a popup menu answered with an entry', .Android~popupMenu(.array~of('Cut', 'Copy', 'Paste'), table) == 1
.Android~menu(.array~of('About'))
tabs = .AndroidTabs~new
first = tabs~add('One')
second = tabs~add('Two')
tabs~place(0, 0, 320, 400)
call check 'the first tab is shown first', tabs~selected == 1 & tabs~items == 2
tabs~on('select', watcher, 'onTab')
tabs~pressed(tabs~panel(2))                       -- not one of its buttons: nothing happens
call check 'only a tab''s own button selects it', tabs~selected == 1
tabs~select(2)
call check 'a tab is selected by the program', tabs~selected == 2
tree = .AndroidTree~new(second)
estate = tree~add('Alchemy')
tree~add('Autobuild', estate)
falcon = tree~add('Rasen Falcon', estate)
tree~add('spheres', falcon)
call check 'a closed tree shows its roots only', tree~rows == 1
tree~chosen(tree~view, 1)
call check 'choosing a node with children opens it', tree~rows == 3 & tree~selected == estate
tree~chosen(tree~view, 3)
call check 'a node inside opens too', tree~rows == 4 & falcon~level == 1
tree~chosen(tree~view, 4)                         -- the innermost node, then its ancestor is closed
tree~chosen(tree~view, 1)
call check 'closing a node above the chosen one is safe', tree~rows == 1
.Android~flush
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
::method onTab
::method module_version
  return '0.1-dev18'
::method module_lastChanged
  return '2026-12-31'
