/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* console.rex: the first program of the Android app.  Each line typed is     */
/* run as a Rexx instruction; variables stay from one line to the next.       */
/* A syntax error is reported and the console goes on.  "exit" ends it.       */
parse version consoleVersion
say consoleVersion
say 'Platform' .rexxinfo~platform', architecture' .rexxinfo~architecture
say 'Type a Rexx instruction, or "exit".'
do forever
  parse pull consoleLine
  if consoleLine~strip~caselessEquals('exit') then leave
  if consoleLine~strip == '' then iterate
  call consoleRun consoleLine
end
say 'Console ended.'
return 0

/* runs one line; shares the caller's variables on purpose */
consoleRun:
  signal on syntax name consoleSyntax
  interpret arg(1)
  return
consoleSyntax:
  say 'SYNTAX rc' rc 'sigl' sigl condition('C') condition('D')
  say '  Error' condition('O')~code':' condition('O')~message
  return
