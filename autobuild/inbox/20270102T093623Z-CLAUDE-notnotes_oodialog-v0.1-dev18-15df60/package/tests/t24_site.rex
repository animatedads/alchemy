/* t24_site: Site Testing: a job from the office to the report.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
/* The board is that of Tom Dyer's picture; the site and every reading are made up.                                  */
.local~notnotes.log = .QuietLog~new
passed = 0; failed = 0
dir = "t24data"
call SysMkDir dir
call SysFileTree dir || "/*", "OLD.", "FSO"
do i = 1 to old.0
  call SysFileDelete old.i
end
application = .NotNotesShelf~new(dir)~application("SiteTesting")
call check "the design has no faults", application~design~problems~makeString("L", "|"), ""
ws = .NotNotesWorkspace~new(application, dir)
ws~open
n = "PHONE"
rows = ws~viewRows(n, "Circuits/1")
call check "ten circuits, left to right", rows~items rows[4]~cells[2] rows[4]~cells[3], "10 B 32"
/* 230 x 0.95 / (5 x 32), and 80 % of it; the On-Site Guide prints 1.1 for the second */
circuit = ws~node(n)~document(rows[4]~documentId)
call check "a B32", circuit~field("MaxZs") circuit~field("LimitZs"), "1.365625 1.0925"
call check "a B6 and a B40", ws~node(n)~document(rows[1]~documentId)~field("LimitZs") ws~node(n)~document(rows[10]~documentId)~field("LimitZs"), "5.826667 0.874"
c = make("Circuit", .array~of("CircuitName=X/1", "@CircuitBoard=DB1", "Curve=C", "Rating=32")); call check "a C32", c~field("LimitZs"), "0.54625"
c = make("Circuit", .array~of("CircuitName=X/2", "@CircuitBoard=DB1", "Curve=D", "Rating=32")); call check "a D32", c~field("LimitZs"), "0.273125"

report = certificate("C-0", "Condition report")
call check "nothing tested: nothing is said to be safe", report~assessment~left(15), "NOT YET DECIDED"

call make "Visit", .array~of("@VisitJob=J-1001", "VisitBy=FIELD", "Arrived=2027-01-04 08:55", "LeftAt=2027-01-04 12:10")
good = make("Circuit Test", .array~of("TestName=DB1/01", "@TestCircuit=DB1/01", "R1R2=1.1", "LiveLive=200", "LiveEarth=200", "MeasuredZs=1.3", "RcdTime=22", "Polarity=Yes"))
call check "Ze + (R1+R2), and what is left", good~field("Expected") good~field("ZsSpare") good~field("Failed"), "1.3 4.526667 0"
part = make("Circuit Test", .array~of("TestName=DB1/02", "@TestCircuit=DB1/02", "MeasuredZs=1.2"))
call check "a reading not taken is not a failure", part~field("Failed") (part~field("Expected") == .nil), "0 1"
call check "then it may be satisfactory", certificate("C-1", "Condition report")~assessment, "SATISFACTORY"
bad = make("Circuit Test", .array~of("TestName=DB1/04", "@TestCircuit=DB1/04", "MeasuredZs=1.2", "LiveEarth=0.4", "RcdTime=310", "Polarity=No"))
call check "four out of limits", bad~field("Failed"), 4
call check "and no observation: not decided", certificate("C-2", "Condition report")~assessment~left(15), "NOT YET DECIDED"
edge = make("Circuit Test", .array~of("TestName=DB1/05", "@TestCircuit=DB1/05", "MeasuredZs=1.0925", "LiveEarth=1", "RcdTime=300", "Polarity=Yes"))
call check "exactly at the limits is within them", edge~field("Failed"), 0
outlet = make("Outlet", .array~of("OutletName=Hall socket", "@OutletCircuit=DB1/05", "Barcode=5012345678900", "Room=Hall", "OutletKind=Double socket", "OutletZs=0.9", "OutletPolarity=Yes", "Sound=No"))
call check "an outlet against its circuit", outlet~field("OutletSpare"), "0.1925"

/* 1 m of 1.0 mm2: 0.1 + 0.0195 */
toaster = make("Appliance", .array~of("ApplianceName=Toaster", "@ApplianceJob=J-1001", "ApplianceCode=5012345678917", "Found=Kitchen", "Protection=Class I", "Fuse=13", "CableLength=1", "CableSize=1.0", "EarthReading=0.11", "ApplianceInsulation=50", "LooksSound=Yes"))
call check "a toaster that is good", toaster~field("EarthLimit") toaster~field("LeastInsulation") toaster~field("Outcome"), "0.1195 1 0"
call check "found by its barcode", coded("5012345678917") "|" coded("5012345678900"), "Toaster,Appliance | Hall socket,Outlet"
call check "the next breaker", series("Circuit", "DB1/10", "CircuitBoard", "DB1"), "DB1/11 | DB1"
call check "the next circuit's test", series("Circuit Test", "DB1/04", "TestCircuit", "DB1/04"), "DB1/05 | DB1/05"
call check "after the last circuit", series("Circuit Test", "DB1/10", "TestCircuit", "DB1/10"), "none"
call check "an outlet: the same circuit, no name", series("Outlet", "Hall socket", "OutletCircuit", "DB1/04"), " | DB1/04"
call check "counting on", .NotNotesSeries~countOn("DB1/09") .NotNotesSeries~countOn("A99") .NotNotesSeries~countOn("7"), "DB1/10 A100 8"
call check "a new barcode: the forms for it", coded("999"), ",Outlet ,Appliance"
kettle = make("Appliance", .array~of("ApplianceName=Kettle", "@ApplianceJob=J-1001", "Found=Kitchen", "Protection=Class I", "CableLength=1", "CableSize=1.0", "EarthReading=0.12", "ApplianceInsulation=0.9", "LooksSound=No"))
call check "a kettle that is not, three times", kettle~field("Outcome"), 3
charger = make("Appliance", .array~of("ApplianceName=Charger", "@ApplianceJob=J-1001", "Protection=Class II", "ApplianceInsulation=1.5", "LooksSound=Yes"))
call check "Class II needs 2 Mohm", charger~field("LeastInsulation") charger~field("Outcome"), "2 1"

call make "Observation", .array~of("Seen=Circuits are not labelled", "@SeenJob=J-1001", "SeenAt=DB1", "Code=C3", "ToDo=Label them")
call check "C3 alone is advice", certificate("C-3", "Condition report")~assessment, "SATISFACTORY"
call make "Observation", .array~of("Seen=Zs of DB1/04 is too high and polarity is wrong", "@SeenJob=J-1001", "SeenAt=DB1", "Code=C2", "ToDo=Find the fault and put it right")
last = certificate("C-4", "Condition report")
call check "C2 is not", last~assessment, "UNSATISFACTORY"
call check "what is out of limits is listed", last~outOfLimits~items, 4

/* another job's readings stay out of it */
call make "Job", .array~of("JobName=J-2", "@JobSite=Example Works", "OrderedBy=x", "Engineer=FIELD", "Purpose=x", "Extent=x")
call make "Observation", .array~of("Seen=Danger", "@SeenJob=J-2", "SeenAt=x", "Code=C1", "ToDo=x")
call check "another job is another report", certificate("C-5", "Condition report", "J-2")~assessment certificate("C-6", "Condition report")~outOfLimits~items, "UNSATISFACTORY 4"

/* signed by one, authorised by another */
document = signed
call check "nobody authorised it", ws~approvalGiven(document), ""
ws~decide(n, document~documentId, "APPROVED", "MANAGER", "Manager")
call check "then the manager did", ws~approvalGiven(ws~node(n)~document(document~documentId)), "MANAGER"
file = ws~print(n, document~documentId, "FIELD")
call SysFileCopy file, "t24-condition.pdf"
call check "a pdf", charin(file, 1, 5), "%PDF-"; call stream file, "c", "close"
edit = ws~beginEdit(n, document~documentId); edit~entry("WhyThen")~value = "changed"; changed = ws~commitEdit(edit)
call check "changed after that: authorised no more", ws~approvalGiven(changed), ""
do kind over .array~of("Minor works", "Appliance report")
  call certificate "K-" || kind~left(1), kind
  file = ws~print(n, signed~documentId)
  call SysFileCopy file, "t24-" || kind~word(1)~lower || ".pdf"
  call check kind, charin(file, 1, 5), "%PDF-"; call stream file, "c", "close"
end
say "SITECHECK" passed "passed," failed "failed"
return failed

certificate: procedure expose ws n signed
  use arg number, kind, job = "J-1001"
  signed = .NotNotesTemplate~new(ws~application~design)~make(ws, n, "Certificate", .array~of("CertNumber=" || number, "@CertJob=" || job, "Kind=" || kind, "WorkDone=One socket added in the hall", "InspectedBy=A. Engineer", "InspectedOn=2027-01-04", "Position=Engineer", "NextDue=2028-01-04", "WhyThen=Readings out of limits"))
  return .context~package~loadPackage("NotNotesSiteReport.cls")~publicClasses~at("NOTNOTESSITEREPORT")~new(ws, n, signed)
make: procedure expose ws n
  use arg form, values
  return .NotNotesTemplate~new(ws~application~design)~make(ws, n, form, values)
/* Save, next: from one new document to the next                              */
series: procedure expose ws n
  parse arg form, name, field, label
  before = ws~beginEdit(n, "", form || "/1")
  before~entries[1]~value = name
  do choice over before~entry(field)~choices
    if choice~label == label then before~entry(field)~value = choice~documentId
  end
  do entry over before~entries
    if entry~kind == "NUMBER" then entry~value = 7
    if entry~kind == "CHOICE" then entry~value = entry~choices[1]~documentId
  end
  next = ws~beginEdit(n, "", form || "/1")
  if \.NotNotesSeries~next(before, next) then return "none"
  text = next~entries[1]~value
  do choice over next~entry(field)~choices
    if choice~documentId == next~entry(field)~value then text = text "|" choice~label
  end
  do entry over next~entries
    if entry~kind == "NUMBER" | entry~kind == "CHOICE" then if entry~value \== "" then text = text "CARRIED" entry~name
  end
  return text
coded: procedure expose ws n
  parse arg code
  text = ""
  do row over ws~findCoded(n, code)
    if row~documentId == "" then text = text "," || row~cells[2]
    else text = text row~cells[1] || "," || row~cells[2]
  end
  return text~strip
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
  say "warn" arg(1)
::requires "NotNotesTemplates.cls"
