/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* intents.rex: a Rexx program starts other apps by intents (.Android~intent): */
/* a web page opened, a text shared, a number put into the dialler, a contact */
/* picked (an intent with a result), and an intent no app takes.  It also      */
/* takes a text another app shares to ooRexx (.Intent~register): share a text */
/* to "ooRexx" from any app while this runs, or before it is started.          */
.Android~clear
screen = .IntentScreen~new
say 'The buttons are on the Native tab. Close there ends the program.'
.Android~pump
.Android~clear
return 0

::requires 'intent.cls'

::class IntentScreen
::method init
  expose answer
  title = .Android~view('label')
  title~text = 'Intents from ooRexx' .rexxinfo~version
  title~font(18, .true)
  title~place(16, 12, 330, 32)
  top = 52
  do pair over .array~of('Open oorexx.org onOpen', 'Share a text onShare', 'Dial a number onDial', 'Pick a contact onPick', 'An intent nobody takes onNone', 'Close onClose')
    button = .Android~view('button')
    button~text = pair~subWord(1, pair~words - 1)
    button~place(16, top, 330, 46)
    button~on('click', self, pair~word(pair~words))
    top = top + 52
  end
  answer = .Android~view('label')
  answer~place(16, top + 4, 330, 120)
  .Intent~new('SEND', , 'text/*')~register(self, 'onShared')
::method onShared unguarded
  use arg intent
  self~show('Shared to ooRexx:' intent['TEXT'])
::method show private
  expose answer
  use strict arg text
  answer~text = text
  say text
::method onOpen unguarded
  .Intent~open('https://www.oorexx.org')
  self~show('Asked Android to open https://www.oorexx.org')
::method onShare unguarded
  .Intent~share('Sent from an ooRexx program on Android.' || '0a'x || 'ooRexx' .rexxinfo~version, 'ooRexx on Android', 'Share with')
  self~show('Asked Android to share two lines of text')
::method onDial unguarded
  .Intent~dial('0141 555 0100')
  self~show('Asked Android''s dialler for 0141 555 0100 (it does not call)')
::method onPick unguarded
  back = .Intent~new('PICK', 'content://com.android.contacts/contacts')~startForResult
  if back~ok then self~show('Picked:' back~data)
  else self~show('Nothing picked (code' back~code || ')')
::method onNone unguarded
  signal on syntax name refused
  .Intent~new('none.such')~start
  self~show('Unexpected: an app took it')
  return
refused:
  self~show('As expected:' condition('O')~message)
::method onClose unguarded
  .Android~stop
::method module_version
  return '0.1-dev31'
::method module_lastChanged
  return '2026-12-31'
