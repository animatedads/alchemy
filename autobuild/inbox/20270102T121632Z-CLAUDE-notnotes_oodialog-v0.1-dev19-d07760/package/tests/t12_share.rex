/* t12_share: two devices, a copy each way, and a conflict settled.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
.local~notnotes.log = .QuietLog~new
/* the seal by true SHA-256 is slow in ooRexx: once against a value made by   */
/* Python's hmac, and the rest with a quick stand-in                          */
sealed = .NotNotesCopy~seal("origin", "000102030405060708090a0b", "body", "ABCD-EFGH-JKLM-NPQR-STUV") .NotNotesCopy~cipher("origin", "000102030405060708090a0b", "body", "ABCD-EFGH-JKLM-NPQR-STUV")~c2x~lower
.local["NOTNOTES.KEYS"] = .QuickKeys~new
passed = 0; failed = 0
here = "t12first"; there = "t12second"
do folder over .array~of(here, there)
  call empty folder
end
first = .Device~new(here, .PurchaseRequests~new)
desk = first~desk
requests = "Requests/1"

call check "the seal and the cipher, as Python makes them", sealed, "f15948a50c019bb327e9061ff1bcb4ba944b9cb6a458d9943b3960424eddf8af 920491ac"

/* the code, for the one who looks after notNotes */
call check "TOM sees the code", desk~signIn("KEEPER", "tom-pass-1") desk~sharingCode~length, "1 24"
code = desk~sharingCode
call check "FIELD signs in", desk~signIn("FIELD", "tom-pass-1"), 1
call check "and does not see it", (desk~sharingCode == "") desk~code, "1 ROLE_DEFAULT_DENY"
call check "a code as typed", .NotNotesDevice~tidyCode(" " || code~lower~changeStr("-", " ")), code
call check "a code that is none", .NotNotesDevice~tidyCode("ABCD-0000-ABCD-ABCD-ABCD") || .NotNotesDevice~tidyCode("ABCD"), ""
name = .NotNotesDevice~nodeNameFrom("Tom's big laptop")
call check "a name of its own", name~left(13) name~length, "TOMS-BIG-LAP- 17"

/* a copy */
file = desk~giveCopy("PHONE")
call check "FIELD gives a copy", desk~code (stream(file, "c", "query exists") \== ""), "OK 1"
call check "it is among the copies", desk~copies~items, 1

/* a device joins with it */
wrong = "ABCDABCDABCDABCDABCD"
call check "another code", .NotNotesJoin~new(file, wrong, "Laptop")~reason, "The code does not fit this copy, or the copy was changed."
call check "no name", .NotNotesJoin~new(file, code, "!")~reason, "Name this device, with letters or digits."
call check "no file", .NotNotesJoin~new("./nothing.here", code, "Laptop")~reason, "There is no such file."
text = charIn(file, 1, chars(file)); call stream file, "c", "close"
changed = here || "/changed.notnotes-copy"
call charOut changed, text~overlay(text~subChar(400)~bitxor("01"x), 400), 1; call stream changed, "c", "close"
call check "a changed copy", (text~pos("Purchase") = 0) .NotNotesJoin~new(changed, code, "Laptop")~reason, "1 The code does not fit this copy, or the copy was changed."
join = .NotNotesJoin~new(file, code, "Laptop")
call check "with the code", join~reason || join~copy~title, "Purchase Requests"
join~keep(there)
second = .Device~new(there, .NotNotesShelf~new(there)~application("PurchaseRequests"))
other = second~desk
call check "it has one node, its own", other~nodeIds~items (other~nodeIds[1] == join~node), "1 1"
laptop = join~node
other~signIn("FIELD", "tom-pass-1")
call check "with the documents of the first", other~viewRows(laptop, requests)~items, desk~viewRows("PHONE", requests)~items

/* both make a request: two documents, not one */
mine = .Device~make(desk, "PHONE", "Chairs", 3)
theirs = .Device~make(other, laptop, "Cables", 20)
call check "the names of the documents differ", (mine~documentId \== theirs~documentId) theirs~documentId, "1" laptop || "/DOC/1"
back = other~giveCopy(laptop)
taken = desk~takeCopy("PHONE", back)
call check "the first takes the copy of the second", desk~code taken~summary, "OK PHONE <-> " || laptop || ": 1 created, 5 unchanged"
call check "both requests are there", desk~viewRows("PHONE", requests, "Chairs")~items + desk~viewRows("PHONE", requests, "Cables")~items, 2
call check "taken twice, nothing new", desk~takeCopy("PHONE", back)~summary, "PHONE <->" laptop || ": 6 unchanged"
call check "its own copy is refused", (desk~takeCopy("PHONE", file) == .nil) desk~reason, "1 This copy was made on this device."
other~takeCopy(laptop, desk~giveCopy("PHONE"))
call check "and the other way", other~viewRows(laptop, requests, "Chairs")~items, 1

/* one document changed on both */
call set desk, "PHONE", mine~documentId, "Quantity", "4"
call set other, laptop, mine~documentId, "Quantity", "5"
taken = desk~takeCopy("PHONE", other~giveCopy(laptop))
call check "a conflict is named", taken~conflicts~makeString("L", " "), mine~documentId
call check "nothing was overwritten", valueOf(desk, "PHONE", mine~documentId, "Quantity"), 4
lines = desk~compareDocument(mine~documentId, "PHONE", laptop)
said = ""
do line over lines
  if line~differs then said = said line~label line~firstText line~secondText || ";"
end
call check "it can be compared", said~pos("Quantity 4 5;") > 0, 1
desk~signIn("AUDITOR", "tom-pass-1")
call check "AUDITOR settles nothing", (desk~settle(mine~documentId, laptop, "PHONE") == .nil) desk~code, "1 ROLE_DEFAULT_DENY"
call check "AUDITOR takes nothing", (desk~takeCopy("PHONE", back) == .nil) desk~code, "1 ROLE_DEFAULT_DENY"
desk~signIn("FIELD", "tom-pass-1")
settled = desk~settle(mine~documentId, laptop, "PHONE")
call check "FIELD keeps the other one", desk~code settled~revision valueOf(desk, "PHONE", mine~documentId, "Quantity"), "OK 3 5"
call check "settled once is settled", (desk~settle(mine~documentId, laptop, "PHONE") == .nil) desk~reason, "1 There is nothing to settle: one copy is only the older one."
taken = other~takeCopy(laptop, desk~giveCopy("PHONE"))
call check "the second takes what was settled", taken~conflicts~items valueOf(other, laptop, mine~documentId, "Quantity"), "0 5"
call check "and then all agree", desk~takeCopy("PHONE", other~giveCopy(laptop))~summary~pos("conflict"), 0

/* the design goes along, the newer one */
desk~signIn("KEEPER", "tom-pass-1")
design = desk~design
design~form("Request")~add(.NotNotesFieldDesign~new("Room", "Room", "TEXT", .false))
call check "a field more", desk~applyDesign(design)~items, 0
taken = other~takeCopy(laptop, desk~giveCopy("PHONE"))
call check "the design came with the copy", other~code (other~design~form("Request")~field("Room") \== .nil) other~design~revision, "OK 1 2"
call set other, laptop, mine~documentId, "Room", "101"
desk~signIn("FIELD", "tom-pass-1")
desk~takeCopy("PHONE", other~giveCopy(laptop))
call check "and is used", valueOf(desk, "PHONE", mine~documentId, "Room"), 101

/* an application made apart */
strange = here || "/strange.notnotes-copy"
own = .NotNotesCopy~read(other~giveCopy(laptop), code)
.NotNotesCopy~new("another origin", "PHONE-0000", "FIELD", own~design, own~state)~write(strange, code)
call check "a copy of another beginning is refused", (desk~takeCopy("PHONE", strange) == .nil) desk~reason, "1 This copy is of an application made apart from this one. A device joins at the start."

/* after a restart */
second = .Device~new(there, .NotNotesShelf~new(there)~application("PurchaseRequests"))
second~desk~signIn("FIELD", "tom-pass-1")
call check "the second again", second~desk~nodeIds[1] valueOf(second~desk, laptop, mine~documentId, "Room"), laptop 101
actions = ""
do entry over second~desk~journal
  if entry~action == "TOOK" | entry~action == "GAVE" then actions ||= entry~action~left(1)
end
call check "the journal has the copies", actions, "GGTGTGTG"
say "SHARECHECK" passed "passed," failed "failed"
return failed

set: procedure
  use arg desk, nodeId, documentId, name, value
  edit = desk~beginEdit(nodeId, documentId)
  edit~entry(name)~value = value
  desk~commitEdit(edit)
  return
valueOf: procedure
  use arg desk, nodeId, documentId, name
  return desk~beginEdit(nodeId, documentId)~entry(name)~value
empty: procedure
  parse arg folder
  call SysMkDir folder
  do part over .array~of(folder, folder || "/out")
    call SysFileTree part || "/*", "FOUND.", "FO"
    do i = 1 to found.0
      call SysFileDelete found.i
    end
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
::class QuickKeys subclass NotNotesPlainKeys
::method cipher
  use strict arg text, key, nonce
  return text~bitxor(copies(key~x2c~left(1), text~length))
::method derive
  use strict arg password, salt, rounds
  return self~sha256(salt password)
::method sha256
  use strict arg text
  return text~hashCode~c2x~right(64, "0")
::class QuietLog
::method info
::method warn

::requires "NotNotesTemplates.cls"
::requires "NotNotesSignIn.cls"
