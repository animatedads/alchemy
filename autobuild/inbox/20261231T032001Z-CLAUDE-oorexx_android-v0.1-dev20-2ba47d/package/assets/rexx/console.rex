/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* console.rex: the first program of the Android app.  Each line typed is     */
/* run as a Rexx instruction; variables stay from one line to the next.       */
/* A script is run by calling it:  call 'name.rex'  (the app's Open script    */
/* and Scripts menu items type that line for you).                            */
/* A syntax error or a Halt is reported and the console goes on.              */
/* "exit" ends it.                                                            */
signal on halt name consoleEnd
consoleHasResult = .false
parse version consoleVersion
say consoleVersion
say 'Platform' .rexxinfo~platform', architecture' .rexxinfo~architecture
say 'Type a Rexx instruction, or "exit".'
do forever
  /* tell the app that the next line asked for is the console's own */
  address android 'prompt console'
  parse pull consoleLine
  if consoleLine~strip~caselessEquals('exit') then leave
  if consoleLine~strip == '' then iterate
  call consoleRun consoleLine
  call consoleClear
  /* RESULT does not live through the return from consoleRun: put it back */
  if consoleHasResult then result = consoleKeptResult
  else drop result
end
say 'Console ended.'
return 0

/* Halt arrived between two instructions: end in good order */
consoleEnd:
  say 'HALT rc' rc 'sigl' sigl condition('C') condition('D')
  say 'Console ended.'
  return 0

/* runs one line; shares the caller's variables on purpose */
/* Nothing of the program that has just run stays on the screen.  A program that was
   halted, or stopped on an error, never took its views or its dialogs away, and the next
   program would find them there (seen on the phone, 0.1-dev20: a dialog halted when it
   had gone off the screen stayed under the next two). */
consoleClear: procedure
  signal on syntax name consoleCleared
  consoleJs = .local~alchemy.js
  if consoleJs \== .nil then if consoleJs~native then consoleJs~page~renderer~reset
  consoleAndroid = .local~alchemy.android
  if consoleAndroid \== .nil then consoleAndroid~clear
consoleCleared:
  return

consoleRun:
  signal on syntax name consoleSyntax
  signal on halt name consoleHalted
  interpret arg(1)
  consoleHasResult = var('RESULT')
  if consoleHasResult then consoleKeptResult = result
  return
consoleSyntax:
  say 'SYNTAX rc' rc 'sigl' sigl condition('C') condition('D')
  consoleCondition = condition('O')
  say '  Error' consoleCondition~code':' consoleCondition~message
  if consoleCondition~traceback~isA(.List) then do consoleTraceLine over consoleCondition~traceback
    say ' ' consoleTraceLine
  end
  consoleHasResult = .false
  return
consoleHalted:
  say 'HALT rc' rc 'sigl' sigl condition('C') condition('D')
  say '  Halted; the console goes on.'
  consoleHasResult = .false
  return
