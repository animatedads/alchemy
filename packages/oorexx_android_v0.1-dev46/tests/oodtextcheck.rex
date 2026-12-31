/* oodtextcheck.rex: ooDialog's native renderer (oodnative.cls): what an edit box is asked
   to be (password, number, limit, read-only), its selection, undo, scrolling and margins.
   Run with OOD_RENDERER=native and the stand-in.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
dialog = .TextCheck~new
dialog~create(10, 10, 200, 160, 'Text', 'CENTER')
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
say 'OODTEXTCHECK' passed 'passed,' failed 'failed'
return failed

::requires 'ooDialog.cls'

::class TextCheck subclass UserDialog
::attribute results unguarded
::method defineDialog
  self~results = .array~new
  self~createPasswordEdit(100, 6, 6, 180, 14)
  self~createEdit(101, 6, 24, 180, 14, 'NUMBER')
  self~createEdit(102, 6, 42, 180, 14, 'UPPER')
  self~createEdit(103, 6, 60, 180, 14)
  self~createEdit(104, 6, 78, 180, 40, 'MULTILINE READONLY')
  self~createPushButton(IDOK, 144, 140, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  self~start('drive')
::method note unguarded
  use strict arg ok, what
  self~results~append((ok + 0) what)
::method told unguarded                -- what Android was told about a box
  use strict arg top, id, rule
  return .Android~ask('view.get', top~control(id)~nativeView~id, 'rule.'rule)
::method type unguarded
  use strict arg top, id, text
  .Android~inject(top~control(id)~nativeView, 'change', text)
  call SysSleep 0.25
::method drive unguarded
  signal on any name broke
  call SysSleep 0.8
  top = .js~page~renderer~dialog(.js~page~renderer~topDialog)
  secret = self~newEdit(100)
  self~note(self~told(top, 100, 'password') == 1, 'a password box is hidden')
  self~note(secret~passwordChar \== '', 'and says so to the program')
  self~type(top, 100, 'open sesame')
  self~note(secret~getText == 'open sesame', 'the program still gets the password')
  .Android~clipboard = 'before'
  secret~select(1, 5); secret~copyText
  self~note(.Android~clipboard == 'before', 'a password is not copied')
  self~note(self~told(top, 101, 'number') == 1, 'a NUMBER box asks for numbers')
  self~note(self~told(top, 102, 'upper') == 1, 'an UPPER box makes capitals')
  self~note(self~told(top, 104, 'readonly') == 1, 'a READONLY box can be read, not typed in')
  e = self~newEdit(103)
  e~setLimit(12)
  self~note(self~told(top, 103, 'limit') == 12, 'the limit of a box reaches Android')
  e~setText('hello world')
  self~note(\e~canUndo, 'a new text has nothing to undo')
  view = top~control(103)~nativeView
  view~selectText(6, 11)                                    -- as a finger would
  self~note(e~selected == '7 12', 'the program sees what a finger selected:' e~selected)
  e~cutText
  self~note(e~getText == 'hello' || ' ' & .Android~clipboard == 'world', 'and cuts it: ['e~getText']')
  e~select(1, 1); e~pasteText
  self~note(e~getText == 'worldhello ', 'paste goes to the caret: ['e~getText']')
  e~replaceSelText('! ')
  self~note(e~getText == 'world! hello ', 'so does new text: ['e~getText']')
  self~type(top, 103, 'world! hello x'); self~type(top, 103, 'world! hello xy')
  e~undo
  self~note(e~getText == 'world! hello ', 'undo takes a run of typing back: ['e~getText']')
  e~undo
  self~note(e~getText == 'world! hello xy', 'and again brings it back: ['e~getText']')
  m = self~newEdit(104)
  m~setText('one' || '0a'x || 'two' || '0a'x || 'three' || '0a'x || 'four')
  m~lineScroll(0, 2)
  self~note(m~firstVisibleLine == 3, 'a text scrolls by lines:' m~firstVisibleLine)
  m~select(5, 5)
  self~note(m~lineFromIndex == 2, "the caret's line is known:" m~lineFromIndex)
  m~setMargins(4, 9)
  self~note(m~margins == '4 9', 'margins are kept:' m~margins)
  self~ok
  return
broke:
  self~note(.false, 'the drive broke:' condition('c') condition('d') condition('o')~message)
  self~cancel
