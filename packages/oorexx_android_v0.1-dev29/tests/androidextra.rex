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
/* intents (.Intent, intent.cls): the stand-in keeps the last one as action|data|type|extras|chooser|package */
.Intent~open('https://www.oorexx.org')
call check 'open is VIEW with the URI', .Android~ask('device.lastintent') == 'android.intent.action.VIEW|https://www.oorexx.org||||'
.Intent~share('two' || '0a'x || 'lines', 'A subject', 'Send it with')
call check 'share is SEND, text/plain, the text and the subject, a chooser', .Android~ask('device.lastintent') == 'android.intent.action.SEND||text/plain|s android.intent.extra.SUBJECT A subject' || '1c'x || 's android.intent.extra.TEXT two' || '0a'x || 'lines|Send it with|'
.Intent~dial('0141 555 0100')
call check 'dial is DIAL with a tel: URI', .Android~ask('device.lastintent') == 'android.intent.action.DIAL|tel:01415550100||||'
mail = .Intent~new('SENDTO', 'mailto:')
mail['EMAIL'] = .array~of('a@example.org', 'b@example.org')
mail['int:com.example.COUNT'] = 3
mail~package = 'com.example.mail'
mail~start
call check 'an array, a kind and a full name in the extras; a package', .Android~ask('device.lastintent') == 'android.intent.action.SENDTO|mailto:||a android.intent.extra.EMAIL a@example.org' || '09'x || 'b@example.org' || '1c'x || 'i com.example.COUNT 3||com.example.mail'
answer = .Intent~new('PICK', 'content://contacts')~startForResult
call check 'a result comes back as an intent: ok, its data, its extras', answer~ok & answer~code == -1 & answer~data == 'content://stand-in/1' & answer['answer.it'] == '' & answer~extras['answer'] == 'yes it did'
refused = .false
signal on syntax name noApp
.Intent~new('none.such')~start
signal after
noApp: refused = (condition('O')~message~pos('no app on this device') > 0)
after:
call check 'an intent no app takes is an error the program can catch', refused
/* in: a pattern registered; androidland hands an arriving intent over and the object is sent the message */
taker = .Taker~new
.Android~ask('device.arrive', 'android.intent.action.SEND||text/plain|android.intent.extra.TEXT=came early')
texts = .Intent~new('SEND', , 'text/*')~register(taker, 'onText')
pictures = .Intent~new('SEND', , 'image/*')~register(taker, 'onPicture')
first = .Intent~wait(2)
call check 'an intent that came before any program registered is handed to the first that does', first \== .nil & taker~texts == 'came early' & taker~pictures == 0
.Android~ask('device.arrive', 'android.intent.action.SEND||image/png|android.intent.extra.STREAM=content://x/1|org.oorexx.FILE=/tmp/received/a.png')
second = .Intent~wait(2)
call check 'the pattern it fits gets it, the other does not; the copy of its stream is named', taker~pictures == 1 & taker~texts == 'came early' & second~file == '/tmp/received/a.png' & second['STREAM'] == 'content://x/1'
texts~unregister
.Android~ask('device.arrive', 'android.intent.action.SEND||text/plain|android.intent.extra.TEXT=too late')
third = .Intent~wait(1)
call check 'a pattern taken back gets no more', third \== .nil & taker~texts == 'came early'
call check 'no intent in the time is .nil', .Intent~wait(0.5) == .nil
pictures~unregister
.Android~flush
say
say 'ANDROIDEXTRA' passed 'passed,' failed 'failed'
return failed

check: procedure expose passed failed
  if arg(2) then do; passed = passed + 1; say 'PASS ' arg(1); end
  else do; failed = failed + 1; say 'FAIL ' arg(1); end
  return

::requires 'android.cls'
::requires 'intent.cls'
::class Taker
::attribute texts
::attribute pictures
::method init
  expose texts pictures
  texts = ''; pictures = 0
::method onText
  expose texts
  use arg intent
  texts = intent['TEXT']
::method onPicture
  expose pictures
  pictures = pictures + 1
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
  return '0.1-dev29'
::method module_lastChanged
  return '2026-12-31'
