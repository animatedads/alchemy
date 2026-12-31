/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* nativehello.rex: native Android views made from Rexx with the .Android     */
/* class: a label, a text field, two buttons.  Greet answers in the label;    */
/* Close ends the program.                                                    */
.Android~clear                 -- nothing of a program before this one
screen = .HelloScreen~new
say 'Native views are on the Native tab. Press Close there to end.'
.Android~pump
.Android~clear
say 'Greeted' screen~greeted 'time(s); the last name was' screen~lastName
return 0

::requires 'android.cls'

::class HelloScreen
::attribute greeted
::attribute lastName
::method init
  expose title name answer greeted lastName
  greeted = 0
  lastName = ''
  title = .Android~view('label')
  title~text = 'ooRexx' .rexxinfo~version 'on' .Android~model
  title~font(20, .true)
  title~place(16, 16, 320, 36)
  name = .Android~view('edit')
  name~text = 'Tom'
  name~place(16, 64, 320, 48)
  greet = .Android~view('button')
  greet~text = 'Greet'
  greet~place(16, 124, 150, 48)
  greet~on('click', self, 'onGreet')
  close = .Android~view('button')
  close~text = 'Close'
  close~place(186, 124, 150, 48)
  close~on('click', self, 'onClose')
  answer = .Android~view('label')
  answer~font(16)
  answer~place(16, 188, 320, 80)
::method onGreet unguarded
  expose name answer greeted lastName
  greeted = greeted + 1
  lastName = name~text
  answer~text = 'Hello,' lastName'! Greeted' greeted 'time(s).'
::method onClose unguarded
  .Android~stop
::method module_version
  return '0.1-dev26'
::method module_lastChanged
  return '2026-12-31'
