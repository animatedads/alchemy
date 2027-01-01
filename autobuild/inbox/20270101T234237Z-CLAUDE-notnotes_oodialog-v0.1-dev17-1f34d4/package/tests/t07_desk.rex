/* t07_desk: people, export, print and design, all through the guard.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
dir = "t07data"
call SysMkDir dir
call SysFileTree dir || "/*", "OLD.", "FOS"
do i = 1 to old.0
  call SysFileDelete old.i
end
.local~notnotes.log = .QuietLog~new
passed = 0; failed = 0
book = .NotNotesPasswordBook~new(dir || "/notNotes.passwords", 2)
book~set("TOM", "tom-password")
people = .NotNotesPeople~new(dir || "/notNotes.people")
call check "the first person must look after people", people~keep("TOM", "Tom", .array~of("READER")), "Somebody must stay who can look after the people."
call check "the first person", people~keep("tom", "Tom", .array~of("READER", "EDITOR", "APPROVER", "DESIGNER", "ADMIN")), ""
ws = .NotNotesWorkspace~new(.PurchaseRequests~new, dir)
ws~open
desk = .NotNotesDesk~new(ws, book, 3600, people)
call check "TOM signs in", desk~signIn("TOM", "tom-password"), 1

/* people */
call check "a person is added", desk~savePerson("fay", "Fay Orr", .array~of("READER", "EDITOR"), "ACTIVE"), ""
call check "with a password", desk~savePassword("FAY", "fay-password"), ""
call check "a manager", desk~savePerson("MO", "Mo Shah", .array~of("READER", "APPROVER"), "ACTIVE") desk~savePassword("MO", "mo-password"), " "
call check "a bad sign-in name", desk~savePerson("a b", "A B", .array~of("READER"), "ACTIVE")~word(1), "A"
call check "TOM cannot be the last to go", desk~savePerson("TOM", "Tom", .array~of("READER"), "ACTIVE")~word(1), "Somebody"
call check "read back", .NotNotesPeople~new(dir || "/notNotes.people")~person("FAY")~name, "Fay Orr"
fay = .NotNotesDesk~new(ws, book, 3600, people)
call check "FAY signs in", fay~signIn("FAY", "fay-password") fay~may("EDITOR") fay~may("ADMIN"), "1 1 0"
call check "FAY may not add people", fay~savePerson("X", "X", .array~of("ADMIN"), "ACTIVE") fay~code, "You are not allowed to do this. ROLE_DEFAULT_DENY"
call check "FAY may not change the design", fay~applyDesign(fay~design)[1], "You are not allowed to do this."

/* out of notNotes */
file = fay~export("PHONE", "Requests/1", "", "", "CSV")
text = charIn(file, 1, chars(file)); call stream file, "c", "close"
call check "a csv", text~countStr("Build server") text~countStr("Desk lamps"), "1 1"
file = fay~export("PHONE", "Requests/1", "", "Amount > 1000", "XLSX")
call check "an xlsx", charIn(file, 1, 2), "PK"; call stream file, "c", "close"
call check "the amount is a number there, the item a text", (charIn(file, 1, chars(file))~pos("<v>4200</v>") > 0) (charIn(file, 1, 1) == "P"), "1 1"; call stream file, "c", "close"
call check "the column that is added up", fay~viewColumns("PHONE", "Requests/1")[fay~viewTotalColumn("Requests/1")] fay~viewTotalColumn("Suppliers/1"), "Amount 0"
file = fay~export("PHONE", "Requests/1", "", "", "ODS")
text = charIn(file, 1, chars(file)); call stream file, "c", "close"
call check "an ods, its kind first", text~left(2) text~substr(31, 8) text~countStr("Build server"), "PK mimetype 1"
file = fay~print("PHONE", "PHONE/DOC/4")
call check "a pdf", charIn(file, 1, 5), "%PDF-"; call stream file, "c", "close"

/* the design through the guard */
design = desk~design
design~form("Supplier")~add(.NotNotesFieldDesign~new("Phone", "Phone"))
call check "TOM changes the design", desk~applyDesign(design)~items desk~design~revision, "0 2"
bad = desk~design; bad~rule("amount")~source = "Quantity *"
call check "a broken rule is refused", desk~applyDesign(bad)[1], "The rule amount: Something is missing at the end: a number or a name."
tried = desk~tryRule("PHONE", "PHONE/DOC/4", "CHECK", "Amount > 100", desk~design)
call check "a draft rule is tried", tried~makeString("L", "|"), "OK|1|Amount = 147"

/* suspended, and a new password */
desk~savePerson("FAY", "Fay Orr", .array~of("READER", "EDITOR"), "SUSPENDED")
call check "suspended: the session is over", fay~viewRows("PHONE", "Requests/1")~items fay~code fay~signIn("FAY", "fay-password"), "0 AUTHENTICATION_REQUIRED 0"
desk~savePerson("FAY", "Fay Orr", .array~of("READER"), "ACTIVE")
call check "back, with less", fay~signIn("FAY", "fay-password") fay~may("EDITOR"), "1 0"
desk~savePassword("FAY", "another-password")
call check "a new password ends the session", fay~viewRows("PHONE", "Requests/1")~items fay~signIn("FAY", "fay-password") fay~signIn("FAY", "another-password"), "0 0 1"

/* the journal knows */
said = ""
do entry over desk~journal("", 500)
  if entry~action == "NOT ALLOWED" then said = entry~person entry~details[1] said
end
call check "what was not allowed", said~strip, "FAY person FAY redesign"
call check "the journal is whole", desk~checkJournal, 0
say "DESKCHECK" passed "passed," failed "failed"
return failed

check: procedure expose passed failed
  use arg what, got, want
  if got == want then passed += 1
  else do
    failed += 1
    say "FAILED:" what "- got [" || got || "] wanted [" || want || "]"
  end
  return
::class QuietLog
::method info
::method warn
::requires "NotNotesTemplates.cls"
::requires "NotNotesAsk.cls"
