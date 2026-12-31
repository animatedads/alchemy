/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).                       */
/*----------------------------------------------------------------------------*/
/* notNotes.rex: notNotes with an ooDialog front end.                         */
/* usage: rexx notNotes.rex [DATA_DIRECTORY]                                  */
/* Two notNotes nodes (PHONE and OFFICE) run in this one program; each keeps  */
/* its documents in DATA_DIRECTORY/NODE.notnotes.json (default: the current   */
/* directory).  Replicate carries documents between them, both ways.          */
use arg dataDirectory = "."
if dataDirectory~strip == "" then dataDirectory = "."
say "notNotes 0.1-dev1 on ooRexx" .rexxinfo~version "(" || .rexxinfo~platform || ")"
workspace = .NotNotesWorkspace~new(.ServiceSalesTracker~new, dataDirectory)
loaded = workspace~open
if loaded = 0 then say "notNotes: no saved documents; the first ones were made."
else say "notNotes: read the saved documents of" loaded "node(s)."
dialog = .NotNotesMainDialog~new(workspace)
if dialog~initCode \= 0 then do
  say "notNotes: the dialog could not be made, initCode" dialog~initCode
  return 1
end
dialog~execute("SHOWTOP")
say "notNotes: closed."
return 0

::requires "NotNotesDialogs.cls"
::requires "ServiceSalesTracker.cls"
