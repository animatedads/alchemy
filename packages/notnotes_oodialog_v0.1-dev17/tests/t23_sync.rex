/* t23_sync: an engineer in a basement: only what is missing is sent, a broken line goes on where it stopped, and it goes by itself.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
/* Needs rxsock and ooRexx 5.4's checksum.cls: not run in a web page.         */
.local~notnotes.log = .QuietLog~new
passed = 0; failed = 0
base = 48000 + random(200, 900)
call value "NOTNOTES_PORT", base, "ENVIRONMENT"
here = "t23office"; there = "t23phone"
do folder over .array~of(here, there, here"/PurchaseRequests.files", there"/PurchaseRequests.files")
  call empty folder
end
office = .Device~new(here, .PurchaseRequests~new)~desk
office~signIn("KEEPER", "tom-pass-1"); code = office~sharingCode
office~signIn("FIELD", "tom-pass-1")
waiting = serveOn(office, "PHONE")
join = .NotNotesJoin~new("127.0.0.1", code, "Engineer")
call settled waiting
join~keep(there)
phone = .Device~new(there, .NotNotesShelf~new(there)~application("PurchaseRequests"))~desk
phone~signIn("FIELD", "tom-pass-1")
mine = join~node
wire = .NotNotesWires~best
post = .NotNotesWires~classNamed("NOTNOTESPOST")

/* in the basement: forty-five readings and a photo; nobody answers */
photo = copies(xrange("00"x, "ff"x), 2400)
call charout there"/board.png", photo; call charout there"/board.png"
do i = 1 to 45
  edit = phone~beginEdit(mine, "", "Request/1")
  edit~entry("Item")~value = "Reading" i; edit~entry("Quantity")~value = 1; edit~entry("UnitPrice")~value = i; edit~entry("Reason")~value = "basement"
  do choice over edit~entry("BuyFrom")~choices
    if choice~label == "Caledonian Office Supply" then edit~entry("BuyFrom")~value = choice~documentId
  end
  if i = 1 then edit~entry("Quote")~value = .NotNotesAttachment~read(there"/board.png")
  saved = phone~commitEdit(edit)
  if i = 1 then first = saved~documentId
end
sender = post~new(phone, mine, "127.0.0.1", 1)
call check "no coverage: it is kept, and said", sender~once sender~state, "0 50 documents are not sent yet."

/* coverage, and the line breaks after one part */
call cut office, 1
call check "the line broke", sender~once, 0
call check "what arrived is kept", office~viewRows("PHONE", "Requests/1")~items, 22
waiting = serveOn(office, "PHONE")
call check "then it goes on", sender~once, 1
call settled waiting
call check "all is there", office~viewRows("PHONE", "Requests/1")~items sender~state~left(25), "47 The office has everything"
call check "with the photo", get(office~takeFile("PHONE", first, "Quote")) == photo, 1
parts = phone~partsFor(mine, office~inventory("PHONE"))
call check "nothing is sent twice", parts~items, 0

/* one value changed on the document with the photo: the photo stays at home */
edit = phone~beginEdit(mine, first); edit~entry("Quantity")~value = 3; phone~commitEdit(edit)
parts = phone~partsFor(mine, office~inventory("PHONE"))
call check "one small part", parts~items (parts[1]~length < 20000) (parts[1]~length > 500), "1 1 1"
call check "it is counted", phone~unsent(mine), 1

/* by itself: nobody presses anything */
waiting = serveOn(office, "PHONE")
sender~start
call settled waiting
call SysSleep 1
call check "it went by itself", phone~unsent(mine) office~beginEdit("PHONE", first)~entry("Quantity")~value (get(office~takeFile("PHONE", first, "Quote")) == photo), "0 3 1"
/* something new at the office comes with the next one */
edit = office~beginEdit("PHONE", first); edit~entry("Quantity")~value = 4; office~commitEdit(edit)
edit = phone~beginEdit(mine, saved~documentId); edit~entry("Quantity")~value = 9; phone~commitEdit(edit)
waiting = serveOn(office, "PHONE")
call settled waiting
call SysSleep 1
call check "and brings what is new there", phone~beginEdit(mine, first)~entry("Quantity")~value sender~news, "4 1"
/* an office stays for the next one */
waiting = .NotNotesWires~classNamed("NOTNOTESWAITING")~new(office, "PHONE")
waiting~always = .true
.Server~new~run(waiting)
call SysSleep .5
say2 = post~new(phone, mine, "127.0.0.1", 1)
call check "an office serves one after another", say2~once say2~once waiting~done, "1 1 0"
waiting~stop
phone~signOut
call SysSleep 4
tries = sender~tries
call SysSleep 3
call check "signed out: it stops", sender~tries, tries
say "SYNCCHECK" passed "passed," failed "failed"
return failed

/* an office whose line breaks after so many parts                           */
cut: procedure expose base
  use arg desk, parts
  .Cutter~new~run(desk, parts)
  call SysSleep .5
  return
get: procedure
  use strict arg file
  stream = .stream~new(file); stream~open("read"); text = stream~charIn(1, stream~chars); stream~close
  return text
serveOn: procedure
  use arg desk, nodeId
  waiting = .NotNotesWires~classNamed("NOTNOTESWAITING")~new(desk, nodeId)
  .Server~new~run(waiting)
  call SysSleep .5
  return waiting
settled: procedure
  use arg waiting
  call time "R"
  do until waiting~done | time("E") > 30
    call SysSleep .1
  end
  return
set: procedure
  use arg desk, nodeId, documentId, value
  edit = desk~beginEdit(nodeId, documentId)
  edit~entry("Quantity")~value = value
  desk~commitEdit(edit)
  return
empty: procedure
  parse arg folder
  call SysMkDir folder
  call SysFileTree folder || "/*", "FOUND.", "FO"
  do i = 1 to found.0
    call SysFileDelete found.i
  end
  return
check: procedure expose passed failed
  use arg what, got, want
  if got == want then passed += 1
  else do
    failed += 1
    say "FAILED:" what "- got [" || got || "] wanted [" || want || "]"
  end
  return
::class Cutter
::method run
  use strict arg desk, parts
  reply
  server = .Socket~new
  server~setOption("SO_REUSEADDR", 1)
  server~bind(.InetAddress~new("INADDR_ANY", .NotNotesWires~best~port)); server~listen(1)
  wire = .NotNotesWires~best~new(server~accept)
  mine = wire~class~challenge
  wire~sendMessage(wire~class~GREETING || "0a"x || mine)
  parse value wire~receiveMessage with wish "0a"x theirs "0a"x proof
  wire~sendMessage(desk~prove("waiting" wish mine theirs))
  wire~sendMessage(desk~inventory("PHONE"))
  inventory = wire~receiveMessage
  wire~sendMessage(0)                       -- nothing from here
  count = wire~receiveMessage
  do parts
    desk~takeCopyText("PHONE", wire~receiveMessage)
    wire~sendMessage("TOOK")
  end
  wire~close
  server~close
::class Server
::method run
  use strict arg waiting
  reply
  waiting~serve
/* a data folder with its people, as notNotes.rex makes them                 */
::class Device
::method init
  expose desk
  use strict arg folder, application
  book = .NotNotesPasswordBook~new(folder || "/notNotes.passwords", 2)
  people = .NotNotesPeople~new(folder || "/notNotes.people")
  if people~all~items = 0 then do
    people~keep("KEEPER", "Tom", .NotNotesPeople~ROLES~makeArray(" "))
    do person over .NotNotesPeople~forDemonstration
      people~keep(person~id, person~name, person~roles)
    end
    do person over people~all
      book~set(person~id, "tom-pass-1")
    end
  end
  workspace = .NotNotesWorkspace~new(application, folder)
  workspace~open
  desk = .NotNotesDesk~new(workspace, book, 3600, people)
::attribute desk get
::method make class
  use strict arg desk, nodeId, item, quantity
  edit = desk~beginEdit(nodeId, "", "Request/1")
  edit~entry("Item")~value = item
  edit~entry("Quantity")~value = quantity
  edit~entry("UnitPrice")~value = 2
  edit~entry("Reason")~value = "A test."
  do choice over edit~entry("BuyFrom")~choices
    if choice~label~word(1) == "Caledonian" then edit~entry("BuyFrom")~value = choice~documentId
  end
  return desk~commitEdit(edit)
::class QuietLog
::method info
::method warn

::requires "NotNotesTemplates.cls"
::requires "NotNotesSignIn.cls"
::requires "NotNotesWire.cls"
::requires "crypto.cls"
