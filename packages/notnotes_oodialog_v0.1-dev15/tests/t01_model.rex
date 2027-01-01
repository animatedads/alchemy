/* t01_model: the workspace without a screen.  Architecture: Tom Dyer.  Coding: Claude (Fable 5.2); 0.1-dev2: Claude (Sonnet 5.6). */
/* Views, forms, an edit, references, both ways of replication, a conflict, and the files read back. */
dir = "t01data"
call SysMkDir dir
do stale over .array~of("PHONE", "OFFICE")
  call SysFileDelete dir || "/" || stale || ".notnotes.json"
  call SysFileDelete dir || "/ServiceSalesTracker." || stale || ".notnotes.json"
end
passed = 0; failed = 0
ws = .NotNotesWorkspace~new(.ServiceSalesTracker~new, dir)
call check "first open finds no files", ws~open, 0
call check "nodes", ws~nodeIds~makeString("L", " "), "PHONE OFFICE"
call check "views", ws~viewIds("PHONE")~makeString("L", "|"), "All Customers/1|Sales Orders by Customer/1|Service Visits by Customer/1|Waiting for approval|Referred to me"
call check "columns", ws~viewColumns("PHONE", "All Customers/1")~makeString("L", "|"), "Company|Contact|Status|Phone"
call check "seed on PHONE", rowText(ws, "PHONE", "All Customers/1"), "Acme Engineering,Alice Smith,Active,0161 555 0100;Central Hydraulics,Chris Green,Active,0161 555 0200"
call check "seed on OFFICE", rowText(ws, "OFFICE", "All Customers/1"), "Northern Pumps,Nadia Khan,Prospect,0141 555 0300"
form = ws~formFor("Service Visit/1")
labels = ""
do f over form~fields
  labels = labels f~label
end
call check "form order", labels~strip, "Date Customer Type Summary Follow up"

report = ws~replicateAll("PHONE")[1]
call check "first replication", report~summary, "PHONE <-> OFFICE: 3 created, 2 unchanged"
call check "OFFICE has three", ws~viewRows("OFFICE", "All Customers/1")~items, 3
call check "second replication", ws~replicate("PHONE", "OFFICE")~summary, "PHONE <-> OFFICE: 6 unchanged"

/* a sales order on OFFICE that points at a customer made on PHONE */
edit = ws~beginEdit("OFFICE", "", "Sales Order/1")
customer = edit~entry("Customer")
call check "reference entry", customer~kind customer~choices~items, "REFERENCE 3"
wanted = ""
do choice over customer~choices
  if choice~label == "Acme Engineering" then wanted = choice~documentId
end
customer~value = wanted
edit~entry("OrderNumber")~value = "SO-3001"
edit~entry("TotalSales")~value = "12500"
order = ws~commitEdit(edit)
call check "order saved", order~revision order~lastWriterNode, "1 OFFICE"
call check "order view", rowText(ws, "OFFICE", "Sales Orders by Customer/1"), "Acme Engineering,SO-3001,12500"
again = ws~beginEdit("OFFICE", order~documentId)
call check "a made reference is fixed", again~entry("Customer")~kind again~entry("Customer")~value, "FIXED Acme Engineering"
call check "an edit with nothing changed makes no revision", ws~commitEdit(again) == .nil, 1
call check "order reaches PHONE", ws~replicate("OFFICE", "PHONE")~summary, "OFFICE <-> PHONE: 1 created, 7 unchanged"
call check "resolved on PHONE", rowText(ws, "PHONE", "Sales Orders by Customer/1"), "Acme Engineering,SO-3001,12500"

/* the same customer changed on both nodes: a conflict is shown, nothing is overwritten */
acmeId = ws~viewRows("PHONE", "All Customers/1")[1]~documentId
edit = ws~beginEdit("PHONE", acmeId); edit~entry("Phone")~value = "0161 555 0111"; ws~commitEdit(edit)
edit = ws~beginEdit("OFFICE", acmeId); edit~entry("Status")~value = "On hold"; ws~commitEdit(edit)
report = ws~replicate("PHONE", "OFFICE")
call check "conflict", report~summary, "PHONE <-> OFFICE: 6 unchanged, 1 conflict"
call check "conflict names the document", report~conflicts~makeString("L", " "), acmeId
call check "PHONE kept its own", ws~node("PHONE")~document(acmeId)~field("Phone") ws~node("PHONE")~document(acmeId)~field("Status"), "0161 555 0111 Active"
call check "OFFICE kept its own", ws~node("OFFICE")~document(acmeId)~field("Phone") ws~node("OFFICE")~document(acmeId)~field("Status"), "0161 555 0100 On hold"

/* 0.1-dev3: the two copies side by side */
lines = ws~compareDocument(acmeId, "PHONE", "OFFICE")
differ = ""
do line over lines
  if line~differs then differ = differ line~label
end
call check "compare: every field", lines~items, 5
call check "compare: the fields that differ", differ~strip, "Phone Status"
call check "compare: both texts", lines[3]~firstText "/" lines[3]~secondText, "0161 555 0111 / 0161 555 0100"

/* a second workspace on the same files: what was saved is what is read */
ws2 = .NotNotesWorkspace~new(.ServiceSalesTracker~new, dir)
call check "second open reads both files", ws2~open, 2
call check "customers read back", rowText(ws2, "PHONE", "All Customers/1"), rowText(ws, "PHONE", "All Customers/1")
call check "reference read back", rowText(ws2, "PHONE", "Sales Orders by Customer/1"), "Acme Engineering,SO-3001,12500"
call check "revision read back", ws2~node("PHONE")~document(acmeId)~revision, 2
edit = ws2~beginEdit("PHONE", "", "Customer/1"); edit~entry("CompanyName")~value = "Delta Valves"; made = ws2~commitEdit(edit)
call check "a new id after reading does not reuse one", ws~node("PHONE")~document(made~documentId) == .nil, 1
call check "every class answers module_version", .NotNotesWorkspace~new(.ServiceSalesTracker~new)~module_version .ServiceSalesTracker~new~module_version report~module_version, "0.1-dev15 0.1-dev15 0.1-dev15"
/* 0.1-dev2: where documents are kept, and Find */
call value "NOTNOTES_DATA", "", "ENVIRONMENT"
call check "data folder: argument", .NotNotesWorkspace~dataDirectoryFor("here"), "here"
call check "data folder: nothing given, no Android", .NotNotesWorkspace~dataDirectoryFor, "."
.local~alchemy.android = .FakeAndroid~new(directory() || "/" || dir)
call check "data folder: Android files folder", .NotNotesWorkspace~dataDirectoryFor, directory() || "/" || dir || "/notNotes-data"
call value "NOTNOTES_DATA", "fromenv", "ENVIRONMENT"
call check "data folder: NOTNOTES_DATA before Android", .NotNotesWorkspace~dataDirectoryFor, "fromenv"
call check "data folder: argument before NOTNOTES_DATA", .NotNotesWorkspace~dataDirectoryFor("here"), "here"
call value "NOTNOTES_DATA", "", "ENVIRONMENT"
.local~remove("ALCHEMY.ANDROID")
call check "find, case ignored", ws~viewRows("PHONE", "All Customers/1", "aCmE")~items, 1
call check "find in any cell", ws~viewRows("PHONE", "All Customers/1", "0161 555 02")~items, 1
call check "find nothing", ws~viewRows("PHONE", "All Customers/1", "zzz")~items, 0
call check "find blank shows all", ws~viewRows("PHONE", "All Customers/1", "  ")~items, ws~viewRows("PHONE", "All Customers/1")~items
/* 0.1-dev3: approval of a sales order */
adir = "t01appr"
call SysMkDir adir
do stale over .array~of("PHONE", "OFFICE")
  call SysFileDelete adir || "/ServiceSalesTracker." || stale || ".notnotes.json"
end
wa = .NotNotesWorkspace~new(.ServiceSalesTracker~new, adir)
wa~open
edit = wa~beginEdit("PHONE", "", "Sales Order/1")
call check "a new order has no approval buttons", edit~approvalName, ""
edit~entry("OrderNumber")~value = "SO-1"
order = wa~commitEdit(edit)
edit = wa~beginEdit("PHONE", order~documentId)
call check "approval asked for", edit~approvalName "|" edit~approvalText, "Manager | Manager approval: not yet given. An order over 10000 needs a manager. (it could not be decided: something is empty)"
call check "a customer asks for none", wa~beginEdit("PHONE", wa~viewRows("PHONE", "All Customers/1")[1]~documentId)~approvalName, ""
order = wa~decide("PHONE", order~documentId, "APPROVED", "MANAGER", "Manager")
call check "approving makes one revision", order~revision, 2
call check "approved, and by whom", wa~beginEdit("PHONE", order~documentId)~approvalText, "Manager approval: approved by MANAGER at revision 2"
wa~replicate("PHONE", "OFFICE")
call check "approval replicates", wa~beginEdit("OFFICE", order~documentId)~approvalText, "Manager approval: approved by MANAGER at revision 2"
wa3 = .NotNotesWorkspace~new(.ServiceSalesTracker~new, adir)
wa3~open
call check "approval read back", wa3~beginEdit("PHONE", order~documentId)~approvalText, "Manager approval: approved by MANAGER at revision 2"
edit = wa~beginEdit("PHONE", order~documentId)
edit~entry("TotalSales")~value = "99"
wa~commitEdit(edit)
call check "a change after approval is said", wa~beginEdit("PHONE", order~documentId)~approvalText, "Manager approval: approved by MANAGER at revision 2, changed since"
wa~decide("PHONE", order~documentId, "REJECTED", "DIRECTOR", "Director")
call check "the latest decision is the one said", wa~beginEdit("PHONE", order~documentId)~approvalText, "Manager approval: rejected by DIRECTOR at revision 4"
wa~decide("PHONE", order~documentId, "APPROVED", "MANAGER", "Manager")
call check "the same person may decide again", wa~beginEdit("PHONE", order~documentId)~approvalText, "Manager approval: approved by MANAGER at revision 5"
call check "nobody is left as the node's user", wa~node("PHONE")~currentUser == .nil, 1
/* 0.1-dev5: an approval made by 0.1-dev3 or dev4 names nobody, and says so */
edit = wa~beginEdit("PHONE", "", "Sales Order/1")
edit~entry("OrderNumber")~value = "SO-OLD"
old = wa~commitEdit(edit)
old~approval("Manager", .true, "", 2)
wa~node("PHONE")~save(old)
call check "an old approval names nobody", wa~beginEdit("PHONE", old~documentId)~approvalText, "Manager approval: approved by nobody named at revision 2"
/* 0.1-dev4: a second application, and the files named by application */
sdir = "t01sites"
call SysMkDir sdir
do stale over .array~of("PHONE", "OFFICE")
  call SysFileDelete sdir || "/SiteVisits." || stale || ".notnotes.json"
  call SysFileDelete sdir || "/ServiceSalesTracker." || stale || ".notnotes.json"
  call SysFileDelete sdir || "/" || stale || ".notnotes.json"
end
sv = .NotNotesWorkspace~new(.SiteVisits~new, sdir)
call check "site visits: first open", sv~open, 0
call check "site visits: views", sv~viewIds("PHONE")~makeString("L", "|"), "All Sites/1|Visits by Site/1|Actions by Visit/1"
call check "site visits: sites", sv~viewRows("PHONE", "All Sites/1")~items sv~viewRows("OFFICE", "All Sites/1")~items, "2 1"
edit = sv~beginEdit("PHONE", "", "Visit/1")
edit~entry("Reference")~value = "V-1"
site = edit~entry("Site")
site~value = site~choices[1]~documentId
visit = sv~commitEdit(edit)
edit = sv~beginEdit("PHONE", "", "Action/1")
edit~entry("Title")~value = "Replace fuse"
link = edit~entry("Visit")
call check "site visits: a visit is offered by its reference", link~choices~items link~choices[1]~label, "1 V-1"
link~value = link~choices[1]~documentId
sv~commitEdit(edit)
call check "site visits: actions view", rowText(sv, "PHONE", "Actions by Visit/1"), "V-1,Replace fuse,,"
call check "files are named by application", stream(sdir || "/SiteVisits.PHONE.notnotes.json", "c", "query exists") \== "", 1
tracker = .NotNotesWorkspace~new(.ServiceSalesTracker~new, sdir)
call check "the two applications do not read each other's files", tracker~open, 0
/* files under the old name are read by the tracker only */
do nodeId over .array~of("PHONE", "OFFICE")
  call SysFileMove sdir || "/ServiceSalesTracker." || nodeId || ".notnotes.json", sdir || "/" || nodeId || ".notnotes.json"
  call SysFileDelete sdir || "/SiteVisits." || nodeId || ".notnotes.json"
end
quiet = .QuietLog~new
.local~notnotes.log = quiet                  -- the log line has a time in it
old = .NotNotesWorkspace~new(.ServiceSalesTracker~new, sdir)
call check "old files are read", old~open, 2
call check "and the log says so", quiet~lines, 2
.local~remove("NOTNOTES.LOG")
call check "site visits ignores old files", .NotNotesWorkspace~new(.SiteVisits~new, sdir)~open, 0
say "MODELCHECK" passed "passed," failed "failed"
return failed

check: procedure expose passed failed
  use arg what, got, want
  if got == want then passed += 1
  else do
    failed += 1
    say "FAILED:" what "- got [" || got || "] wanted [" || want || "]"
  end
  return

rowText: procedure
  use arg ws, nodeId, viewId
  text = ""
  do row over ws~viewRows(nodeId, viewId)
    text = text || row~cells~makeString("L", ",") || ";"
  end
  return text~strip("T", ";")

::class QuietLog
::method init
  expose lines
  lines = 0
::attribute lines get
::method info
  expose lines
  lines += 1
::method warn
  expose lines
  lines += 1

::class FakeAndroid
::method init
  expose folder
  use strict arg folder
::method value
  expose folder
  use strict arg name
  if name == "filesDir" then return folder
  return ""

::requires "NotNotesTemplates.cls"
