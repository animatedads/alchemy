/* t16_wire: two devices exchange over a socket; and the hashing this needs.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
/* Needs rxsock and ooRexx 5.4's checksum.cls: not run in a web page.         */
.local~notnotes.log = .QuietLog~new
passed = 0; failed = 0
salt = "00112233445566778899aabbccddeeff"
odd = "corr" || "c3a9"x || "ct horse"
keys = .NotNotesKeys~best
call check "the device's own SHA-256 is used", keys~method keys~isStrong, "PBKDF2-SHA256 1"
call check "PBKDF2, as Python has it", keys~derive(odd, salt, 1), "fe959b27beb9f8c39dec5188c758c941a47214661cd02a291904eecc03b7aace"
call check "PBKDF2, 20000 rounds", keys~derive(odd, salt, 20000), "7ae264d5685b1484886494583a27afd3f7e4761071ef527b24322b09fba67c0a"
text = "Ladies and Gentlemen of the class of '99: If I could offer you only one tip for the future, sunscreen would be it."
key = xrange("00"x, "1f"x)~c2x; nonce = "000000000000004a00000000"
call check "ChaCha20, RFC 8439 2.4.2", keys~cipher(text, key, nonce)~c2x~lower~left(32), "6e2e359a2568f98041ba0728dd0d6981"
call check "and as crypto.cls has it", keys~cipher(text~copies(9), key, nonce) == .ChaCha20~crypt(text~copies(9), key, nonce), 1
call check "both ways", keys~cipher(keys~cipher(text, key, nonce), key, nonce) == text, 1

call value "NOTNOTES_PORT", 47000 + random(200, 900), "ENVIRONMENT"
here = "t16first"; there = "t16second"
do folder over .array~of(here, there)
  call empty folder
end
first = .Device~new(here, .PurchaseRequests~new)~desk
code = first~sharingCode
first~signIn("KEEPER", "tom-pass-1")
code = first~sharingCode
first~signIn("FIELD", "tom-pass-1")
wire = .NotNotesWires~best
call check "an address is not a file", .NotNotesWires~isAddress("192.168.1.20") .NotNotesWires~isAddress("./a") .NotNotesWires~isAddress("x.notnotes-copy"), "1 0 0"
join = .NotNotesJoin~new("127.0.0.1", code, "Laptop")
call check "nobody waits", join~reason, "No device is waiting at 127.0.0.1. Press Wait there first."

/* the first waits; a stranger, then the second */
waiting = serveOn(first, "PHONE")
join = .NotNotesJoin~new("127.0.0.1", "ABCD-ABCD-ABCD-ABCD-ABCD", "Laptop")
call check "another code is turned away", join~reason, "The other device has another sharing code."
join = .NotNotesJoin~new("127.0.0.1", code, "Laptop")
call check "the right one is given a copy", join~reason || join~copy~title, "Purchase Requests"
call settled waiting
call check "the waiting side says so", waiting~said (waiting~taken == .nil), "The other device has its copy. 1"
join~keep(there)
second = .Device~new(there, .NotNotesShelf~new(there)~application("PurchaseRequests"))~desk
second~signIn("FIELD", "tom-pass-1")
laptop = join~node
mine = .Device~make(first, "PHONE", "Chairs", 3)
theirs = .Device~make(second, laptop, "Cables", 20)

waiting = serveOn(first, "PHONE")
taken = wire~exchange("127.0.0.1", second, laptop)
call settled waiting
call check "the calling side took one", taken~summary, laptop "<-> PHONE: 1 created, 5 unchanged"
call check "the waiting side took one", waiting~said, "PHONE <->" laptop || ": 1 created, 6 unchanged"
call check "both have both", first~viewRows("PHONE", "Requests/1")~items second~viewRows(laptop, "Requests/1")~items, "4 4"

/* both change one document */
call set first, "PHONE", mine~documentId, "4"
call set second, laptop, mine~documentId, "5"
waiting = serveOn(first, "PHONE")
taken = wire~exchange("127.0.0.1", second, laptop)
call settled waiting
call check "a conflict is named on both sides", taken~conflicts~items waiting~taken~conflicts~items, "1 1"
second~settle(mine~documentId, laptop, "PHONE")
waiting = serveOn(first, "PHONE")
taken = wire~exchange("127.0.0.1", second, laptop)
call settled waiting
call check "settled on one side, both agree", taken~conflicts~items waiting~taken~conflicts~items first~beginEdit("PHONE", mine~documentId)~entry("Quantity")~value, "0 0 5"

/* something else calls: it gets a greeting, and no more */
waiting = serveOn(first, "PHONE")
stranger = .NotNotesWire~new(.Socket~new)
plain = .Socket~new
plain~connect(.InetAddress~new("127.0.0.1", wire~port))
plain~send("GET / HTTP/1.1" || "0d0a0d0a"x)
call SysSleep .5
got = plain~recv(4096)
call check "a stranger gets no copy", got~pos("notNotes copy") got~pos("notNotes wire 1") > 0, 1
plain~close
waiting~stop
call settled waiting
call check "stopped", waiting~taken == .nil, 1
second~signIn("AUDITOR", "tom-pass-1")
call check "AUDITOR exchanges nothing", second~giveCopyText(laptop) || second~code, "ROLE_DEFAULT_DENY"
say "WIRECHECK" passed "passed," failed "failed"
return failed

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
