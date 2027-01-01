/* t10_ask: the Ask line, through the guard.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
dir = "t10data"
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

desk~savePerson("FAY", "Fay Orr", .array~of("READER", "EDITOR"), "ACTIVE")
desk~savePassword("FAY", "fay-password")
desk~savePerson("MO", "Mo Shah", .array~of("READER", "APPROVER"), "ACTIVE")
desk~savePassword("MO", "mo-password")
fay = .NotNotesDesk~new(ws, book, 3600, people)
fay~signIn("FAY", "fay-password")
mo = .NotNotesDesk~new(ws, book, 3600, people)
mo~signIn("MO", "mo-password")

/* the Ask line, as FAY */
ask = .NotNotesAsk~new(fay)
answer = ask~say("PHONE", "show requests")
call check "ask: show", answer~kind answer~value("viewId") answer~value("condition"), "VIEW Requests/1 "
answer = ask~say("PHONE", "show me requests over 1000")
call check "ask: a number", answer~value("condition"), "Amount > 1000"
rows = fay~viewRows("PHONE", answer~value("viewId"), answer~value("filter"), answer~value("condition"))
call check "ask: only those", rows~items rows[1]~cells[1], "1 Build server"
call check "ask: a choice", ask~say("PHONE", "which suppliers are on trial?")~value("condition"), "Standing.On_trial = 1"
call check "ask: not a choice", ask~say("PHONE", "suppliers not barred")~value("condition"), "Standing.Barred = 0"
call check "ask: from someone", ask~say("PHONE", "requests from Caledonian Office Supply")~value("filter"), "Caledonian Office Supply"
call check "ask: waiting", ask~say("PHONE", "what is waiting for approval?")~value("viewId"), "Waiting for approval"
answer = ask~say("PHONE", "open desk lamps")
call check "ask: open", answer~kind answer~value("documentId"), "OPEN PHONE/DOC/4"
call check "ask: new", ask~say("PHONE", "new request")~value("definitionId"), "Request/1"
answer = ask~say("PHONE", "set quantity of desk lamps to 8")
call check "ask: a change wants a yes", answer~kind answer~text, "ASK Set Quantity of Desk lamps to 8?"
call check "ask: nothing yet", ws~node("PHONE")~document("PHONE/DOC/4")~field("Quantity"), 6
answer = ask~say("PHONE", "yes")
call check "ask: done", answer~kind answer~text ws~node("PHONE")~document("PHONE/DOC/4")~field("Amount"), "SAVED Quantity of Desk lamps is now 8. 196"
ask~say("PHONE", "set quantity of desk lamps to 0")
call check "ask: the rules hold here too", ask~say("PHONE", "yes")~text, "The quantity must be more than 0 and the price cannot be below 0."
ask~say("PHONE", "set quantity of desk lamps to 99")
call check "ask: no", ask~say("PHONE", "no")~text ws~node("PHONE")~document("PHONE/DOC/4")~field("Quantity"), "Nothing was done. 8"
ask~say("PHONE", "approve the build server")
call check "ask: FAY may not approve", ask~say("PHONE", "yes")~text, "You are not allowed to do this."
answer = ask~say("PHONE", "refer build server")
call check "ask: who?", answer~kind answer~text, "ASK Who should decide it?"
answer = ask~say("PHONE", "Mo Shah")
call check "ask: now a yes", answer~text, "Ask MO to decide Build server?"
call check "ask: referred", ask~say("PHONE", "yes")~text, "MO was asked to decide Build server."
call check "ask: why", ask~say("PHONE", "why does build server need approval")~kind, "SAY"
call check "ask: not understood", ask~say("PHONE", "the weather is nice")~text~left(27), "I did not understand that. "

/* MO finds it and decides */
rows = mo~viewRows("PHONE", "Referred to me")
call check "referred to MO", rows~items rows[1]~cells[1] fay~viewRows("PHONE", "Referred to me")~items, "1 Build server 0"
ask = .NotNotesAsk~new(mo)
answer = ask~say("PHONE", "approve it")
call check "ask: which?", answer~text, "Which document?"
answer = ask~say("PHONE", "build server")
call check "ask: approve", answer~text, "Approve Build server?"
call check "ask: approved", ask~say("PHONE", "yes")~text mo~viewRows("PHONE", "Referred to me")~items, "Build server is approved. 0"
call check "by MO", mo~beginEdit("PHONE", rows[1]~documentId)~approvalText~pos("approved by MO") > 0, 1
call check "referring to one who may not", (fay~refer("PHONE", "PHONE/DOC/4", "FAY", "") == .nil) fay~reason, "1 Fay Orr may not approve, so cannot be asked to."

say "ASKCHECK" passed "passed," failed "failed"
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
