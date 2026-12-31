/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2); 0.1-dev2: Claude (Sonnet 5.6).                       */
/*----------------------------------------------------------------------------*/
/* notNotes.rex: notNotes with an ooDialog front end.                         */
/* usage: rexx notNotes.rex [DATA_DIRECTORY]                                  */
/* without it: NOTNOTES_DATA, else the app files folder on Android, else ".". */
/* Two notNotes nodes (PHONE and OFFICE) run in this one program; each keeps  */
/* its documents in DATA_DIRECTORY/NODE.notnotes.json (default: the current   */
/* directory).  Replicate carries documents between them, both ways.          */
use arg argument = ""
log = notNotesLogger()
log~info("notNotes 0.1-dev2 on ooRexx" .rexxinfo~version "(" || .rexxinfo~platform || ")")
dataDirectory = .NotNotesWorkspace~dataDirectoryFor(argument)
log~info("documents are kept in" dataDirectory)
workspace = .NotNotesWorkspace~new(.ServiceSalesTracker~new, dataDirectory)
loaded = workspace~open
if loaded = 0 then log~info("no saved documents; the first ones were made.")
else log~info("read the saved documents of" loaded "node(s).")
dialog = .NotNotesMainDialog~new(workspace)
if dialog~initCode \= 0 then do
  log~warn("the dialog could not be made, initCode" dialog~initCode)
  return 1
end
dialog~execute("SHOWTOP")
log~info("closed.")
return 0

::requires "NotNotesDialogs.cls"
::requires "ServiceSalesTracker.cls"
