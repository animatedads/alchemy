/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* oodcheck.rex: ooDialog on this device, checked without a finger.  A dialog */
/* is made in the web view; a second thread writes into its edit, presses its */
/* button the way the page does and ends it.  PASS or FAIL lines and a count. */
passed = 0
failed = 0
say 'ooDialog check on' .rexxinfo~platform
dialog = .CheckDialog~new
call check 'the dialog object is made', dialog~initCode == 0
dialog~create(10, 10, 160, 70, 'ooDialog check', 'CENTER')
ended = dialog~execute('SHOWTOP')
call check 'execute returned 1 (OK)', ended == 1
call check 'the edit kept what was typed into it', dialog~typed == 'typed by Rexx'
call check 'text written to the page was read back from it', dialog~readBack == 'written 1'
call check 'the button handler ran', dialog~pressed == 1
call check 'the dialog was measured by the page', dialog~width > 0
say
say 'OODCHECK' passed 'passed,' failed 'failed'
return failed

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

::requires 'ooDialog.cls'

::class CheckDialog subclass UserDialog
::attribute readBack
::attribute pressed
::attribute width
::method defineDialog
  self~pressed = 0
  self~readBack = ''
  self~width = 0
  self~createEdit(101, 10, 10, 140, 12, , 'typed')
  self~createStaticText(102, 10, 28, 140, 10, , '')
  self~createPushButton(103, 10, 46, 50, 14, , 'Press', onPress)
  self~createPushButton(IDOK, 100, 46, 50, 14, 'DEFAULT', 'OK')
::method initDialog
  self~start('drive')
::method onPress unguarded
  self~pressed = self~pressed + 1
  self~newStatic(102)~setText('written' self~pressed)
/* the second thread: what a person would do, through ooDialog's own calls */
::method drive unguarded
  call SysSleep 0.4
  self~newEdit(101)~setText('typed by Rexx')
  self~width = self~getRealSize~width
  self~onPress
  call SysSleep 0.2
  self~readBack = self~newStatic(102)~getText
  self~ok
::method module_version
  return '0.1-dev12'
::method module_lastChanged
  return '2026-12-30'
