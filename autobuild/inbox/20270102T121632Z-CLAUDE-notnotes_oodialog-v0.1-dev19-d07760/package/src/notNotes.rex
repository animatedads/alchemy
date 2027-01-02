/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2, Sonnet 5.6, Opus 5.6). */
/*----------------------------------------------------------------------------*/
/* notNotes.rex: notNotes, a notes application, with ooDialog screens.        */
/* usage: rexx notNotes.rex [DATA_DIRECTORY]                                  */
/* without it: NOTNOTES_DATA, else the app's files folder on Android, else "."*/
/* NOTNOTES_APP=PurchaseRequests opens one application without asking.        */
/* NOTNOTES_LAYOUT=PHONE or WIDE chooses the layout (else by the screen).     */
/* Two notNotes nodes (PHONE and OFFICE) run in this one program; each keeps  */
/* its documents in DATA_DIRECTORY/APPLICATION.NODE.notnotes.json.            */
use arg argument = ""
log = notNotesLogger()
log~info("notNotes 0.1-dev19 on ooRexx" .rexxinfo~version "(" || .rexxinfo~platform || ")")
dataDirectory = .NotNotesWorkspace~dataDirectoryFor(argument)
log~info("documents are kept in" dataDirectory)
shelf = .NotNotesShelf~new(dataDirectory)
book = .NotNotesPasswordBook~new(dataDirectory || "/notNotes.passwords")
people = .NotNotesPeople~new(dataDirectory || "/notNotes.people")

/* the very first start: somebody looks after notNotes here */
if people~all~items = 0 then do
  /* 0.1-dev5 had three people and no one to look after them: they stay */
  setup = .NotNotesSetupDialog~new(book, people)
  if setup~execute("SHOWTOP") \= 1 then do
    log~info("notNotes was not set up; closed.")
    return 0
  end
  do person over .NotNotesPeople~forDemonstration
    if book~has(person~id) & people~person(person~id) == .nil then people~keep(person~id, person~name, person~roles)
  end
end

wanted = value("NOTNOTES_APP", , "ENVIRONMENT")~strip
desk = .nil
do forever
  application = .nil
  isNew = .false
  join = .nil
  if wanted \== "" & wanted \== "*" then application = shelf~application(wanted)
  if application == .nil then do
    fresh = "(a new application)"
    titles = shelf~titles
    titles~append(fresh)
    another = "(join another device)"
    titles~append(another)
    ask = .NotNotesChooseDialog~new("notNotes: choose", titles)
    ask~execute("SHOWTOP")
    if ask~chosen == "" then do
      log~info("no application chosen; closed.")
      return 0
    end
    if ask~chosen == fresh then do
      make = .NotNotesNewApplicationDialog~new(shelf)
      if make~execute("SHOWTOP") \= 1 then do
        wanted = "*"
        iterate
      end
      application = .NotNotesDesignedApplication~new(make~design)
      isNew = .true
    end
    else if ask~chosen == another then do
      make = .NotNotesJoinDialog~new(shelf)
      if make~execute("SHOWTOP") \= 1 then do
        wanted = "*"
        iterate
      end
      join = make~join
      application = .NotNotesDesignedApplication~new(join~copy~design)
      isNew = .true
    end
    else application = shelf~application(ask~chosen)
  end
  log~info("application:" application~title)
  workspace = .NotNotesWorkspace~new(application, dataDirectory)
  desk = .NotNotesDesk~new(workspace, book, 3600, people)
  sign = .NotNotesSignInDialog~new(desk)
  sign~execute("SHOWTOP")
  if desk~who == .nil then do
    log~info("nobody signed in; closed.")
    return 0
  end
  if isNew then if \desk~may("DESIGNER") then do
    log~warn(desk~who~id "may not make or join an application.")
    call MessageDialog "Only somebody who designs may make or join an application.", 0, "notNotes", "OK", "WARNING"
    desk~signOut
    wanted = "*"
    iterate
  end
  if join \== .nil then do
    join~keep(dataDirectory)
    workspace~readDevice
    if join~address \== "" then workspace~setOffice(join~address)     -- from now on it sends there by itself
    workspace~note(desk~who~id, "JOINED", join~node, "", "", .array~of("with a copy of" join~copy~node "made" join~copy~made "by" join~copy~person))
  end
  loaded = workspace~open
  if join \== .nil then if join~address \== "" then workspace~noteJoined(join~node)
  if loaded = 0 then log~info("no saved documents; the first ones were made.")
  else log~info("read the saved documents of" loaded "node(s).")
  dialog = .NotNotesMainDialog~for(desk)
  if dialog~initCode \= 0 then do
    log~warn("the dialog could not be made, initCode" dialog~initCode)
    return 1
  end
  dialog~execute("SHOWTOP")
  desk~signOut
  if dialog~again == "" then leave
  wanted = "*"
end
log~info("closed.")
return 0

::requires "NotNotesDialogs.cls"
::requires "NotNotesStudio.cls"
::requires "NotNotesTemplates.cls"
