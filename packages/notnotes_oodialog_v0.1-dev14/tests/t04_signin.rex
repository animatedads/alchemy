/* t04_signin: who may do what, without a screen.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
dir = "t04data"
call SysMkDir dir
do stale over .array~of("ServiceSalesTracker.PHONE.notnotes.json", "ServiceSalesTracker.OFFICE.notnotes.json", "PHONE.notnotes.json", "OFFICE.notnotes.json", "notNotes.passwords", "notNotes.passwords.tries")
  call SysFileDelete dir || "/" || stale
end
.local~notnotes.log = .QuietLog~new                   -- its lines have times in them
passed = 0; failed = 0

/* the passwords */
file = dir || "/notNotes.passwords"
book = .NotNotesPasswordBook~new(file, 2)
call check "no password yet", book~has("FIELD"), 0
call check "a short password is refused", book~set("FIELD", "short"), "A password needs at least 8 characters."
call check "set FIELD", book~set("field", "field pass word"), ""
call check "set MANAGER", book~set("MANAGER", "manager-pass"), ""
call check "set AUDITOR", book~set("AUDITOR", "auditor-pass"), ""
call check "a password is not set twice", book~set("FIELD", "something else"), "A password is already set for FIELD."
kept = charIn(file, 1, chars(file)); call stream file, "c", "close"
call check "the file does not hold a password", kept~pos("field pass") + kept~pos("manager-pass"), 0
book = .NotNotesPasswordBook~new(file, 2)
call check "the file is read back", book~has("MANAGER") book~bind("MANAGER", "manager-pass")~ok book~bind("MANAGER", "Manager-pass")~ok, "1 1 0"
call check "an unknown name is refused", book~bind("NOBODY", "manager-pass")~ok, 0

/* how an entry was made is written, and an older or weaker one is made again */
kept = file || "2"
call SysFileDelete kept
call SysFileDelete kept || ".tries"
call lineout kept, "FIELD 00112233445566778899AABBCCDDEEFF 2" .NotNotesPlainKeys~new~derive("field pass word", "00112233445566778899AABBCCDDEEFF", 2)
call lineout kept
book = .NotNotesPasswordBook~new(kept, , .StrongKeys~new)
call check "an entry of an earlier version, wrong password", book~bind("FIELD", "field pass wort")~ok, 0
call check "and it is as it was", linein(kept, 1)~words, 4
call stream kept, "c", "close"
call check "an entry of an earlier version", book~bind("FIELD", "field pass word")~ok, 1
call check "is made again by this device's method", secondAndFourth(linein(kept, 1)), "TEST-STRONG 7"
call stream kept, "c", "close"
book = .NotNotesPasswordBook~new(kept, , .StrongKeys~new)
call check "and is right after that", book~bind("FIELD", "field pass word")~ok book~isStrong, "1 1"
book = .NotNotesPasswordBook~new(kept, 2, .NotNotesPlainKeys~new)
call check "a method that is not here is named, not guessed", book~isForeign("FIELD") book~bind("FIELD", "field pass word")~ok book~waitFor("FIELD"), "1 0 0"

/* a wait that grows, and is kept over a restart */
book = .NotNotesPasswordBook~new(kept, , .StrongKeys~new)
do 4
  book~bind("FIELD", "wrong password")
end
call check "four wrong ones: no wait", book~waitFor("FIELD"), 0
book~bind("FIELD", "wrong password")
call check "five: a wait", book~waitFor("FIELD") > 25 & book~waitFor("FIELD") <= 30, 1
book = .NotNotesPasswordBook~new(kept, , .StrongKeys~new)
call check "over a restart too", (book~waitFor("FIELD") > 20) book~bind("FIELD", "field pass word")~ok, "1 0"
numeric digits 20
call SysFileDelete kept || ".tries"
call lineout kept || ".tries", "FIELD 7" time("T")
call lineout kept || ".tries"
book = .NotNotesPasswordBook~new(kept, , .StrongKeys~new)
call check "seven: four times as long", book~waitFor("FIELD") > 115 & book~waitFor("FIELD") <= 120, 1
call check "a new password ends it", book~replace("FIELD", "another password") || book~waitFor("FIELD"), 0
call check "for good", .NotNotesPasswordBook~new(kept, , .StrongKeys~new)~waitFor("FIELD"), 0
call SysFileDelete kept || ".tries"
call lineout kept || ".tries", "FIELD 5" time("T") + 100000
call lineout kept || ".tries"
call check "a clock put back does not lock the door", .NotNotesPasswordBook~new(kept, , .StrongKeys~new)~waitFor("FIELD"), 30
numeric digits 9
book = .NotNotesPasswordBook~new(file, 2)

/* packing keeps every character */
odd = .array~of("", "3:abc", "0a0d00"x, " 007 ")
call check "packed and back", .NotNotesPack~items(.NotNotesPack~of(odd))~makeString("L", "|") == odd~makeString("L", "|"), 1

ws = .NotNotesWorkspace~new(.ServiceSalesTracker~new, dir)
ws~open
desk = .NotNotesDesk~new(ws, book)
customers = "All Customers/1"

/* nobody signed in: nothing */
call check "signed out: no rows", desk~viewRows("PHONE", customers)~items desk~code, "0 AUTHENTICATION_REQUIRED"
call check "signed out: no document", desk~beginEdit("PHONE", "", "Customer/1") == .nil, 1
call check "signed out: nobody", desk~who == .nil, 1
call check "wrong password", desk~signIn("FIELD", "wrong password"), 0
call check "wrong password, reason", desk~reason, "The name or the password is wrong."
call check "still nothing", desk~viewRows("PHONE", customers)~items, 0

/* FIELD reads and writes and does not approve */
call check "FIELD signs in", desk~signIn("FIELD", "field pass word") desk~who~id, "1 FIELD"
call check "FIELD reads", desk~viewRows("PHONE", customers)~items desk~code, "2 OK"
edit = desk~beginEdit("PHONE", "", "Sales Order/1")
customer = edit~entry("Customer")
call check "choices come through", customer~choices~items customer~choices[1]~label, "2 Acme Engineering"
customer~value = customer~choices[1]~documentId
edit~entry("OrderNumber")~value = "007"
order = desk~commitEdit(edit)
call check "FIELD saves", desk~code order~revision, "OK 1"
call check "the order is as typed", desk~viewRows("PHONE", "Sales Orders by Customer/1")[1]~cells~makeString("L", ","), "Acme Engineering,007,"
call check "nothing changed makes no revision", (desk~commitEdit(desk~beginEdit("PHONE", order~documentId)) == .nil) desk~code, "1 OK"
call check "FIELD does not approve", (desk~decide("PHONE", order~documentId, 1, "APPROVED") == .nil) desk~code, "1 ROLE_DEFAULT_DENY"
call check "and nothing was approved", desk~beginEdit("PHONE", order~documentId)~approvalText~left(31), "Manager approval: not yet given"
call check "may", desk~may("EDITOR") desk~may("APPROVER"), "1 0"

/* AUDITOR reads only */
stale = desk~beginEdit("PHONE", order~documentId)     -- opened by FIELD, used below
desk~signIn("AUDITOR", "auditor-pass")
call check "AUDITOR reads", desk~viewRows("PHONE", customers)~items, 2
edit = desk~beginEdit("PHONE", order~documentId)
edit~entry("TotalSales")~value = "1"
call check "AUDITOR does not save", (desk~commitEdit(edit) == .nil) desk~code, "1 ROLE_DEFAULT_DENY"
call check "AUDITOR does not replicate", desk~replicateAll("PHONE")~items desk~code, "0 ROLE_DEFAULT_DENY"
call check "nothing was written", ws~node("PHONE")~document(order~documentId)~revision, 1

/* MANAGER approves, and is named */
desk~signIn("MANAGER", "manager-pass")
decided = desk~decide("PHONE", order~documentId, 1, "APPROVED")
call check "MANAGER approves", desk~code decided~revision, "OK 2"
call check "by name", desk~beginEdit("PHONE", order~documentId)~approvalText, "Manager approval: approved by MANAGER at revision 2"
call check "a decision that is neither is refused", (desk~decide("PHONE", order~documentId, 2, "MAYBE") == .nil) desk~code, "1 REFUSED"
stale~entry("TotalSales")~value = "5"
call check "an edit of an old revision is refused", (desk~commitEdit(stale) == .nil) desk~code desk~reason, "1 REFUSED It was changed after you opened it. Open it again."
report = desk~replicateAll("PHONE")[1]
call check "MANAGER replicates", report~summary, "PHONE <-> OFFICE: 4 created, 3 unchanged"
call check "the name goes with the document", desk~beginEdit("OFFICE", order~documentId)~approvalText, "Manager approval: approved by MANAGER at revision 2"
customer = desk~viewRows("PHONE", customers)[1]~documentId
call check "a customer cannot be approved", (desk~decide("PHONE", customer, 1, "APPROVED") == .nil) desk~code, "1 REFUSED"
call check "compare goes through", desk~compareDocument(customer, "PHONE", "OFFICE")~items, 5

/* conflicts come through with their documents */
edit = desk~beginEdit("PHONE", customer); edit~entry("Phone")~value = "1"; desk~commitEdit(edit)
edit = desk~beginEdit("OFFICE", customer); edit~entry("Phone")~value = "2"; desk~commitEdit(edit)
call check "a conflict is named", desk~replicateAll("PHONE")[1]~conflicts~makeString("L", " "), customer

/* signed out, the session is gone */
desk~signOut
call check "after signing out", desk~viewRows("PHONE", customers)~items desk~code, "0 AUTHENTICATION_REQUIRED"

/* the methods themselves are closed to a caller who is let through as somebody else */
quick = .NotNotesDesk~new(ws, book, 1)
quick~signIn("MANAGER", "manager-pass")
call SysSleep 2.2
call check "a session ends by itself", quick~viewRows("PHONE", customers)~items quick~code, "0 AUTHENTICATION_REQUIRED"
service = .NotNotesService~new(ws, .RFAuthentication~new(book, .NoRoles~new, "X"), "X", .directory~new)
said = .NotNotesPack~items(service~saveDocument("not a token", "PHONE", customer, "", 2, ""))
call check "a save with no session is refused inside too", said[1], "REFUSED"

/* five wrong passwords, then a wait even for the right one */
do 5
  desk~signIn("AUDITOR", "wrong password")
end
call check "a wait after five", desk~reason~word(1) desk~signIn("AUDITOR", "auditor-pass"), "Too 0"
call check "for that name only", desk~signIn("FIELD", "field pass word"), 1
names = ""
do event over desk~auditEvents
  if event["DECISION"] \== "ALLOW" & event["PRINCIPAL"] \== "" then names = names event["PRINCIPAL"] || ":" || event["METHOD"]
end
call check "the guard's record names who was refused what", names~strip, "FIELD:DECIDE AUDITOR:SAVEDOCUMENT AUDITOR:REPLICATENODE"
say "SIGNINCHECK" passed "passed," failed "failed"
return failed

secondAndFourth: procedure
  parse arg . second . fourth .
  return second fourth

check: procedure expose passed failed
  use arg what, got, want
  if got == want then passed += 1
  else do
    failed += 1
    say "FAILED:" what "- got [" || got || "] wanted [" || want || "]"
  end
  return

::class NoRoles
::method active
  return .false
/* a method that this device "has", for the test                               */
::class StrongKeys subclass NotNotesPlainKeys
::method method
  return "TEST-STRONG"
::method rounds
  return 7
::method isStrong
  return .true
::class QuietLog
::method info
::method warn

::requires "NotNotesTemplates.cls"
::requires "NotNotesSignIn.cls"
