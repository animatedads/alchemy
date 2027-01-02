/* t06_design: designs, rules, the journal and changing a design, without a screen.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
dir = "t06data"
call SysMkDir dir
call SysFileTree dir || "/*", "OLD.", "FO"
do i = 1 to old.0
  call SysFileDelete old.i
end
.local~notnotes.log = .QuietLog~new
passed = 0; failed = 0
do template over .NotNotesShelf~templates
  application = template~new
  call check application~design~title "has no problem", application~design~problems~makeString("L", " "), ""
  again = .NotNotesDesign~fromText(application~design~toText)
  call check application~design~title "to text and back", again~toText == application~design~toText, 1
end
/* what is said of a wrong design */
d = .PurchaseRequests~new~design~copy
d~form("Request")~field("BuyFrom")~target = "Nobody"
call check "a reference to no form", d~problems[1], "Request.BuyFrom points at the form Nobody, which is not there."
call check "a name notNotes uses", .NotNotesDesign~badFieldName("Revision")~word(1), "the"
call check "a name with a blank", .NotNotesDesign~badFieldName("Due date") \== "", 1
call check "a good name", .NotNotesDesign~badFieldName("DueDate"), ""
/* checking a rule as it is written */
d = .PurchaseRequests~new~design
call check "a good rule", .NotNotesRuleBook~checkSource(d, "Request", "CHECK", "Amount <= 5")~status, "VALID"
call check "a rule that is not finished", .NotNotesRuleBook~checkSource(d, "Request", "CHECK", "Amount <=")~status, "INCOMPLETE"
call check "a wrong name", .NotNotesRuleBook~checkSource(d, "Request", "CHECK", "Price <= 5")~text, "Price is not a name this form has, nor a number."
call check "a number is no check", .NotNotesRuleBook~checkSource(d, "Request", "CHECK", "Amount * 2")~status, "INVALID"
offered = .NotNotesRuleBook~suggest(d, "Request", "Qua", 4)
call check "a name is offered", offered[1]~insert offered[1]~label, "Quantity Quantity"

/* purchase requests: computed, checked, approved */
ws = .NotNotesWorkspace~new(.PurchaseRequests~new, dir)
ws~open
call check "computed on saving", rowText(ws, "PHONE", "Requests/1"), "Build server,Caledonian Office Supply,4200,;Desk lamps,Caledonian Office Supply,147,"
call check "waiting for approval", rowText(ws, "PHONE", "Waiting for approval"), "Build server,Request,Over 1000, urgent, or from a supplier on trial."
edit = ws~beginEdit("PHONE", "", "Request/1")
call check "nothing filled in, each on its line", refusal(ws, edit)~makeArray~makeString("L", " "), "Item must be filled in. Supplier must be filled in. Quantity must be filled in. Price of one must be filled in. Reason must be filled in."
edit~entry("Item")~value = "Cable"; edit~entry("Quantity")~value = "ten"; edit~entry("UnitPrice")~value = "3"; edit~entry("Reason")~value = "Short"
call choose edit, "BuyFrom", "Lost Shipments Ltd"
call check "not a number", refusal(ws, edit), "Quantity must be a number, such as 1250.50."
edit~entry("Quantity")~value = "10"
call check "a barred supplier", refusal(ws, edit), "Nothing may be bought from this supplier."
call choose edit, "BuyFrom", "Bargain Parts Direct"
edit~entry("NeededBy")~value = "31/12/2026"
call check "not a date", refusal(ws, edit), "Needed by must be a date written as 2026-12-31."
edit~entry("NeededBy")~value = "2001-01-01"
call check "a date that has passed", refusal(ws, edit), "The date it is needed by has passed."
edit~entry("NeededBy")~value = "2999-02-30"
call check "a day that is not there", refusal(ws, edit), "Needed by must be a date written as 2026-12-31."
edit~entry("NeededBy")~value = "2999-02-28"; edit~entry("UnitPrice")~value = "60"
call check "over the supplier's limit", refusal(ws, edit), "The amount is over the most this supplier may take in one order."
call check "nothing was stored by the refusals", ws~viewRows("PHONE", "Requests/1")~items, 2
edit~entry("UnitPrice")~value = "0.333"
cable = ws~commitEdit(edit, "FIELD")
call check "saved, computed", cable~field("Amount"), "3.33"
call check "on trial waits for approval", ws~viewRows("PHONE", "Waiting for approval")~items, 2
ws~decide("PHONE", cable~documentId, "APPROVED", "MANAGER", "Manager")
call check "decided: no longer waiting", ws~viewRows("PHONE", "Waiting for approval")~items, 1
edit = ws~beginEdit("PHONE", cable~documentId); edit~entry("Quantity")~value = "20"
ws~commitEdit(edit, "FIELD")
call check "changed after: waiting again", ws~viewRows("PHONE", "Waiting for approval")~items ws~beginEdit("PHONE", cable~documentId)~approvalOpen, "2 1"
lamps = ws~viewRows("PHONE", "Requests/1", "lamps")[1]~documentId
call check "a small one asks for none", ws~beginEdit("PHONE", lamps)~approvalText, "Manager approval: not needed"
edit = ws~beginEdit("PHONE", cable~documentId); edit~entry("Quantity")~value = "-1"
call check "a refused change", refusal(ws, edit) \== "", 1
call check "leaves the document as it was", ws~node("PHONE")~document(cable~documentId)~field("Quantity"), 20

/* the journal */
entries = ws~journal~entries(cable~documentId)
call check "the journal of one document", entries~items entries[3]~action entries[3]~person entries[2]~action entries[2]~person, "3 CREATED FIELD APPROVED MANAGER"
call check "what was changed", entries[1]~details~makeString("L", "; "), "Quantity: 10 -> 20; Amount: 3.33 -> 6.66"
call check "the journal is whole", ws~journal~check, 0
file = dir || "/PurchaseRequests.journal"
lines = .stream~new(file)~arrayIn
s = .stream~new(file || ".bad"); s~open("write replace")
do i = 1 to lines~items
  line = lines[i]
  if i = 3 then line = lines[2]~word(1) lines[3]~word(2)
  s~lineOut(line)
end
s~close
call check "a changed line is found", .NotNotesJournal~new(file || ".bad")~check, 3
s = .stream~new(file || ".cut"); s~open("write replace")
do i = 1 to lines~items
  if i \= 4 then s~lineOut(lines[i])
end
s~close
call check "a line taken out is found", .NotNotesJournal~new(file || ".cut")~check, 4

/* changing the design under the documents */
design = ws~application~design~copy
design~form("Request")~add(.NotNotesFieldDesign~new("CostCentre", "Cost centre", "CHOICE", .true, .array~of("Works", "Office")))
design~form("Supplier")~add(.NotNotesFieldDesign~new("Parent", "Belongs to", "REFERENCE", .false, .array~new, "Supplier"))
design~rules~append(.NotNotesRuleDesign~new("works only", "Request", "CHECK", "CostCentre.Works = 1", "", "Only Works may buy."))
call check "the design is taken", ws~applyDesign(design, "ADMIN")~items ws~application~design~revision, "0 2"
call check "the documents are still there", ws~viewRows("PHONE", "Requests/1")~items ws~node("PHONE")~document(cable~documentId)~revision, "3 3"
edit = ws~beginEdit("PHONE", lamps)
call check "the new field is there", edit~entry("CostCentre")~kind edit~entry("CostCentre")~choices~items, "CHOICE 2"
edit~entry("CostCentre")~value = "Office"
call check "the new rule decides", refusal(ws, edit), "Only Works may buy."
edit~entry("CostCentre")~value = "Works"
call check "and lets through", ws~commitEdit(edit, "FIELD")~revision, 2
supplier = ws~viewRows("PHONE", "Suppliers/1")[1]~documentId
edit = ws~beginEdit("PHONE", supplier)
call choose edit, "Parent", "Lost Shipments Ltd"
ws~commitEdit(edit, "FIELD")
call check "an old document takes a new reference", ws~beginEdit("PHONE", supplier)~entry("Parent")~value, "Lost Shipments Ltd"
call check "the journal says what was designed", ws~journal~entries("", 3)[3]~details~makeString("L", "; "), "form Request changed; form Supplier changed; rule works only added"
bad = design~copy
bad~forms~remove(1); bad~forms~delete(1)
call check "a form with documents stays", ws~applyDesign(bad)~makeString("L", " ")~pos("still has documents") > 0, 1
bad = design~copy; bad~title = "Other"
call check "the name stays", ws~applyDesign(bad)[1]~word(2), "application's"

/* the shelf reads the changed design, and a new application */
shelf = .NotNotesShelf~new(dir)
call check "the shelf", shelf~titles~makeString("L", "|"), "Service Sales Tracker|Purchase Requests|Site Visits|Site Testing"
again = .NotNotesWorkspace~new(shelf~application("Purchase Requests"), dir)
call check "read back with its design", again~open again~application~design~revision again~viewRows("PHONE", "Requests/1")~items, "2 2 3"
call check "an application needs a new name", shelf~make("Site Visits", "Thing"), "There is an application with that name."
design = shelf~make("Pub Quiz", "Question")
mine = .NotNotesWorkspace~new(.NotNotesDesignedApplication~new(design), dir)
mine~open
call check "a new application is on the shelf", shelf~titles~lastItem, "Pub Quiz"
edit = mine~beginEdit("PHONE", "", "Question/1"); edit~entry("Title")~value = "007"; mine~commitEdit(edit)
call check "and takes a document", rowText(mine, "PHONE", "All Questions/1"), "007"
say "DESIGNCHECK" passed "passed," failed "failed"
return failed

choose: procedure
  use arg edit, name, label
  do choice over edit~entry(name)~choices
    if choice~label == label then edit~entry(name)~value = choice~documentId
  end
  return
refusal: procedure
  use arg ws, edit
  signal on syntax name refused
  ws~commitEdit(edit, "TEST")
  return "NOT REFUSED"
refused:
  return condition("O")~additional[1]
rowText: procedure
  use arg ws, nodeId, viewId
  text = ""
  do row over ws~viewRows(nodeId, viewId)
    text = text || row~cells~makeString("L", ",") || ";"
  end
  return text~strip("T", ";")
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
