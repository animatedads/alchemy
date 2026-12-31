/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2); 0.1-dev2: Claude (Sonnet 5.6).                       */
/*----------------------------------------------------------------------------*/
/* notNotes.rex: notNotes with an ooDialog front end.                         */
/* usage: rexx notNotes.rex [DATA_DIRECTORY]                                  */
/* NOTNOTES_APP (ServiceSalesTracker, SiteVisits) skips the question.        */
/* without it: NOTNOTES_DATA, else the app files folder on Android, else ".". */
/* Two notNotes nodes (PHONE and OFFICE) run in this one program; each keeps  */
/* its documents in DATA_DIRECTORY/APPLICATION.NODE.notnotes.json.             */
/* directory).  Replicate carries documents between them, both ways.          */
use arg argument = ""
log = notNotesLogger()
log~info("notNotes 0.1-dev5 on ooRexx" .rexxinfo~version "(" || .rexxinfo~platform || ")")
dataDirectory = .NotNotesWorkspace~dataDirectoryFor(argument)
log~info("documents are kept in" dataDirectory)
/* which application: NOTNOTES_APP names one (its files' key); else ask */
applications = .array~of(.ServiceSalesTracker~new, .SiteVisits~new)
application = .nil
wanted = value("NOTNOTES_APP", , "ENVIRONMENT")~strip
do candidate over applications
  if candidate~fileKey~caselessEquals(wanted) then application = candidate
end
if application == .nil then do
  titles = .array~new
  do candidate over applications
    titles~append(candidate~title)
  end
  ask = .NotNotesChooseDialog~new("notNotes: choose", titles)
  ask~execute("SHOWTOP")
  do candidate over applications
    if candidate~title == ask~chosen then application = candidate
  end
end
if application == .nil then do
  log~info("no application chosen; closed.")
  return 0
end
log~info("application:" application~title)
workspace = .NotNotesWorkspace~new(application, dataDirectory)
loaded = workspace~open
if loaded = 0 then log~info("no saved documents; the first ones were made.")
else log~info("read the saved documents of" loaded "node(s).")
/* who: the first start asks for the passwords, every start asks for a name */
book = .NotNotesPasswordBook~new(dataDirectory || "/notNotes.passwords")
unset = .array~new
do person over application~people
  if \book~has(person~id) then unset~append(person)
end
if unset~items > 0 then do
  passwords = .NotNotesPasswordsDialog~new(book, unset)
  if passwords~execute("SHOWTOP") \= 1 then do
    log~info("the passwords were not set; closed.")
    return 0
  end
end
desk = .NotNotesDesk~new(workspace, book)
sign = .NotNotesSignInDialog~new(desk)
sign~execute("SHOWTOP")
if desk~who == .nil then do
  log~info("nobody signed in; closed.")
  return 0
end
dialog = .NotNotesMainDialog~new(desk)
if dialog~initCode \= 0 then do
  log~warn("the dialog could not be made, initCode" dialog~initCode)
  return 1
end
dialog~execute("SHOWTOP")
desk~signOut
log~info("closed.")
return 0

::requires "NotNotesDialogs.cls"
::requires "ServiceSalesTracker.cls"
::requires "SiteVisits.cls"
