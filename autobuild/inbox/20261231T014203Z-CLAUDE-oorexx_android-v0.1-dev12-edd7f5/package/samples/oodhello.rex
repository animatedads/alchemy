/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* oodhello.rex: a first ooDialog dialog for the Android app.  A name, a      */
/* Greet button that answers in the dialog, OK and Cancel.  The classes are   */
/* upstream ooDialog's, unchanged.                                            */
dialog = .HelloDialog~new
if dialog~initCode \= 0 then do
  say 'The dialog could not be made, initCode' dialog~initCode
  return 1
end
dialog~create(10, 10, 170, 90, 'ooDialog on Android', 'CENTER')
dialog~name = 'Tom'
ended = dialog~execute('SHOWTOP')
say 'The dialog ended with' ended '(1 is OK, 2 is Cancel)'
say 'Name:' dialog~name
say 'Greeted' dialog~greeted 'time(s)'
return 0

::requires 'ooDialog.cls'

::class HelloDialog subclass UserDialog
::attribute greeted
::method defineDialog
  self~greeted = 0
  self~createStaticText(-1, 10, 12, 30, 10, , '&Name:')
  self~createEdit(101, 42, 10, 118, 12, , 'name')
  self~createStaticText(102, 10, 32, 150, 20, , '')
  self~createPushButton(103, 10, 66, 46, 14, , '&Greet', onGreet)
  self~createPushButton(IDOK, 62, 66, 46, 14, 'DEFAULT', 'OK')
  self~createPushButton(IDCANCEL, 114, 66, 46, 14, , 'Cancel')
::method onGreet
  self~greeted = self~greeted + 1
  self~newStatic(102)~setText('Hello,' self~newEdit(101)~getText || '! This is ooRexx' .rexxinfo~version 'on' .rexxinfo~platform'.')
::method module_version
  return '0.1-dev12'
::method module_lastChanged
  return '2026-12-30'
