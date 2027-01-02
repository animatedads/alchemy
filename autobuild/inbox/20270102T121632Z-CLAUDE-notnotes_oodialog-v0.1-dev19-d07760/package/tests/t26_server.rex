/* t26_server: the office without a screen: companies apart, a key for each person, one person's own work, a cancelled key, an ended subscription.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
/* Needs rxsock and ooRexx 5.4's checksum.cls: not run in a web page.         */
signal on syntax name broke
.local~notnotes.log = .QuietLog~new
passed = 0; failed = 0
port = 46000 + random(200, 900)
call value "NOTNOTES_PORT", port, "ENVIRONMENT"
call empty "t26root"
server = .NotNotesServer~new("t26root")
acme = server~company("ACME"); acme~make("SiteTesting", .true)
other = server~company("OTHER"); other~make("SiteTesting", .true)
/* a second job, for somebody else, at a site of its own                      */
office = acme~workspace
node = office~nodeIds[1]
call add office, node, "Site", "SiteName=Secret House", "Address=2 Example Street", "Premises=Dwelling"
call add office, node, "Job", "JobName=J-2002", "@JobSite=Secret House", "OrderedBy=Somebody", "Engineer=OTHERENG", "Purpose=New", "Extent=All"
call add office, node, "Board", "BoardName=DB9", "@BoardJob=J-2002", "Place=Loft", "Ze=0.35"

field = acme~addKey("field", "OWN", .array~new)
boss = acme~addKey("BOSS", "ALL", .array~of("APPROVER", "DESIGNER"))
foreign = other~addKey("FIELD", "OWN", .array~new)
call check "a key has a code of its own", (field~code == boss~code) (field~badge == boss~badge) field~person, "0 0 FIELD"
call check "a wrong role is refused", refusedBy(acme, "ADDKEY", .array~of("X", "OWN", .array~of("KING"))), "A key's roles are APPROVER DESIGNER."
.Run~new~run(server)
call SysSleep 1

/* the engineer's device                                                      */
phone = .Device~new("t26phone", field~code, "FIELD")
call check "the engineer joined", phone~reason, ""
call check "own job only", phone~names("Jobs/1") "|" phone~names("Sites/1") "|" phone~names("Boards/1") "|" phone~rows("Circuits/1"), "J-1001 | Example Works | DB1 | 10"
manager = .Device~new("t26boss", boss~code, "BOSS")
call check "the office has all", manager~names("Jobs/1") "|" manager~names("Sites/1") "|" manager~names("Boards/1"), "J-1001 J-2002 | Example Works,Secret House | DB1 DB9"
/* readings from the basement come to the office's device by the server       */
call add phone~workspace, phone~node, "Circuit Test", "TestName=DB1/04", "@TestCircuit=DB1/04", "R1R2=0.35", "MeasuredZs=0.55", "Polarity=Yes"
call check "sent", phone~exchange phone~unsent, "1 0"
call check "and fetched", manager~exchange manager~cell("Circuit tests/1", 2), "1 0.55"
/* a new job for the engineer comes to the device                             */
call add manager~workspace, manager~node, "Job", "JobName=J-1003", "@JobSite=Secret House", "OrderedBy=Somebody", "Engineer=FIELD", "Purpose=Again", "Extent=All"
call check "a new job goes out", manager~exchange phone~exchange phone~names("Jobs/1") "|" phone~names("Sites/1") "|" phone~names("Boards/1"), "1 1 J-1001 J-1003 | Example Works,Secret House | DB1"

/* an approval needs a key that may                                           */
job = manager~id("Jobs/1", "J-1001")
call check "it waits for approval", phone~workspace~approvalGiven(phone~document(job)), ""
phone~workspace~decide(phone~node, job, "APPROVED", "FIELD", "Field engineer")
call check "the engineer's own approval is refused", phone~exchange phone~reason, "1 "
call check "and said", phone~state, "1 document is not sent yet. An approval by FIELD cannot come with the key of FIELD."
call add phone~workspace, phone~node, "Circuit Test", "TestName=DB1/05", "@TestCircuit=DB1/05", "R1R2=0.3", "MeasuredZs=0.5", "Polarity=Yes"
call check "but the other documents go", phone~exchange phone~unsent office~viewRows(node, "Circuit tests/1")~items, "1 1 2"
call check "its key is not shown", phone~desk~sharingCode, "(this device has a key of its own)"
call check "its screens do not offer it", phone~desk~may("APPROVER") phone~desk~may("DESIGNER") phone~desk~may("EDITOR"), "0 0 1"
call check "it did not come in", office~approvalGiven(office~node(node)~document(job)), ""
second = .Device~new("t26phone2", field~code, "FIELD")
second~workspace~decide(second~node, job, "APPROVED", "BOSS", "The boss")
call check "nor one in the manager's name", second~exchange second~state, "1 1 document is not sent yet. An approval by BOSS cannot come with the key of FIELD."
call check "the manager's do", manager~desk~may("APPROVER"), 1
manager~workspace~decide(manager~node, job, "APPROVED", "BOSS", "The boss")
call check "the manager's comes", manager~exchange office~approvalGiven(office~node(node)~document(job)), "1 BOSS"
third = .Device~new("t26phone3", field~code, "FIELD")
call check "and goes to the engineer", third~workspace~approvalGiven(third~document(job)), "BOSS"
/* a design needs a key that may                                              */
design = .NotNotesDesign~fromText(third~workspace~application~design~toText)
design~about = "changed by an engineer"
third~workspace~applyDesign(design, "FIELD")
call check "a changed design is refused", third~exchange third~reason, "0 The other device did not take it: This key may not change the application's design."

/* companies apart                                                            */
stranger = .Device~new("t26other", foreign~code, "FIELD")
call check "another company sees its own", stranger~names("Jobs/1") "|" stranger~rows("Circuit tests/1"), "J-1001 | 0"
call check "another company's ids are not ours", stranger~id("Jobs/1", "J-1001") == job, 0
nobody = .Device~new("t26nobody", "ABCD-EFGH-JKLM-NPQR-STUV", "FIELD")
call check "a code nobody gave", nobody~reason, "The other device has another sharing code."
call check "somebody who talks rubbish", rubbish(port), "1"

/* cancelled, and ended                                                       */
fourth = .Device~new("t26phone4", field~code, "FIELD")
acme~cancel(field~badge)
call add fourth~workspace, fourth~node, "Circuit Test", "TestName=late", "@TestCircuit=DB1/01", "R1R2=0.2"
call check "a cancelled key", fourth~exchange fourth~state, "0 The office has ended the key of this device. Everything stays on this device."
call check "what was written stays", fourth~names("Circuit tests/1"), "DB1/04 DB1/05 late"
call check "it cannot join again", .Device~new("t26late", field~code, "FIELD")~reason, "The office has ended the key of this device. Everything stays on this device."
call check "the others go on", manager~exchange, 1
acme~setState("LAPSED")
call check "a subscription that ended", manager~exchange manager~state, "0 The office's subscription has ended. Everything stays on this device."
acme~setState("GOOD", "2026-01-01")
call check "a date that has passed", manager~exchange, 0
acme~setState("GOOD", "2099-12-31")
call check "renewed: it goes on", manager~exchange manager~state~left(25), "1 The office has everything"
call check "the other company never noticed", stranger~exchange, 1

/* many at one time                                                           */
crowd = .array~new
do i = 1 to 6
  key = acme~addKey("FIELD", "OWN", .array~new)
  device = .Device~new("t26crowd" || i, key~code, "FIELD")
  call add device~workspace, device~node, "Circuit Test", "TestName=crowd" i, "@TestCircuit=DB1/02", "R1R2=0." || i
  crowd~append(device)
end
before = office~viewRows(node, "Circuit tests/1")~items
messages = .array~new
do device over crowd
  messages~append(device~start("EXCHANGE"))
end
good = 0
do message over messages
  good += message~result
end
call check "six at one time", good (office~viewRows(node, "Circuit tests/1")~items - before), "6 6"

/* it is started again: everything is there                                   */
server~stop
call SysSleep 2
again = .NotNotesServer~new("t26root")~company("ACME")
call check "after a restart", again~workspace~viewRows(node, "Circuit tests/1")~items again~keys~items, office~viewRows(node, "Circuit tests/1")~items "8"
copied = again~class~new("t26root", "ACME"); saved = .NotNotesServer~new("t26root")~backup("t26root/../t26backup")
call check "a backup opens", .NotNotesServer~new(saved[1])~company("ACME")~workspace~viewRows(node, "Circuit tests/1")~items, again~workspace~viewRows(node, "Circuit tests/1")~items
call check "with its keys", .NotNotesServer~new(saved[1])~company("ACME")~keys~items, again~keys~items
/* a save that is broken off, by a battery                                    */
file = phone~workspace~stateFile(phone~node)
count = phone~rows("Circuits/1")
call lineout file || ".new", '{"half'; call lineout file || ".new"
call check "half a new file: the old one holds", phone~again~rows("Circuits/1"), count
call SysFileDelete file || ".new"
call SysFileMove file, file || ".new"
call check "ended before the rename: the new one is taken", phone~again~rows("Circuits/1"), count
say "SERVERCHECK" passed "passed," failed "failed"
return failed
broke:
  why = condition("O")
  say "SERVERCHECK stopped at line" sigl why~code why~message why~traceBack~makeArray~makeString
  return 1

refusedBy: procedure
  use arg company, message, arguments
  signal on syntax name no
  company~sendWith(message, arguments)
  return "taken"
no:
  return condition("O")~additional[1]
/* .true when the server says goodbye to somebody who is not notNotes         */
rubbish: procedure
  use arg port
  socket = .Socket~new
  socket~connect(.InetAddress~new("127.0.0.1", port))
  greeting = socket~recv(1000)
  socket~send("99999999" || "0a"x || copies("x", 5000))
  do until got == "" | got == .nil
    got = socket~recv(1000)
  end
  socket~close
  return greeting~pos("notNotes wire 3") > 0
/* a document: NAME=value, and @NAME=label for one it refers to               */
add: procedure
  use arg workspace, nodeId, form
  edit = workspace~beginEdit(nodeId, "", form || "/1")
  do i = 4 to arg()
    parse value arg(i) with name "=" value
    if name~left(1) == "@" then do
      name = name~substr(2)
      do choice over edit~entry(name)~choices
        if choice~label == value then edit~entry(name)~value = choice~documentId
      end
    end
    else edit~entry(name)~value = value
  end
  return workspace~commitEdit(edit, "TEST")
empty: procedure
  parse arg folder
  call SysFileTree folder || "/*", "FOUND.", "FSO"
  do i = 1 to found.0
    call SysFileDelete found.i
  end
  call SysMkDir folder
  return
check: procedure expose passed failed
  use arg what, got, want
  if got == want then passed += 1
  else do
    failed += 1
    say "FAILED:" what "- got [" || got || "] wanted [" || want || "]"
  end
  return
::class Run
::method run
  use strict arg server
  reply
  server~serve
/* a device that joins by the network and is then used without its screens    */
::class Device
::method init
  expose folder workspace node reason desk post
  use strict arg folder, code, person
  call SysFileTree folder || "/*", "FOUND.", "FSO"
  do i = 1 to found.0
    call SysFileDelete found.i
  end
  call SysMkDir folder
  join = .NotNotesJoin~new("127.0.0.1", code, folder)
  reason = join~reason
  if join~copy == .nil then return
  join~keep(folder)
  node = join~node
  workspace = .NotNotesWorkspace~new(.NotNotesShelf~new(folder)~application("SiteTesting"), folder)
  workspace~open
  book = .NotNotesPasswordBook~new(folder || "/pw", 2)
  people = .NotNotesPeople~new(folder || "/people")
  people~keep(person, person, .NotNotesPeople~ROLES~makeArray(" "))
  book~set(person, "test-pass-1")
  desk = .NotNotesDesk~new(workspace, book, 3600, people)
  desk~signIn(person, "test-pass-1")
  post = .NotNotesWires~classNamed("NOTNOTESPOST")~new(desk, node, "127.0.0.1", 1)
::method again                       -- as after a new start
  expose folder workspace
  workspace = .NotNotesWorkspace~new(.NotNotesShelf~new(folder)~application("SiteTesting"), folder)
  workspace~open
  return self
::attribute workspace get
::attribute node get
::attribute desk get
::attribute reason get
::method exchange
  expose desk node reason
  if self~state == "" then nop
  signal on syntax name no
  got = .NotNotesWires~best~exchange("127.0.0.1", desk, node)
  reason = ""
  self~post~once
  return 1
no:
  reason = condition("O")~additional[1]
  self~post~once
  return 0
::attribute post get
::method state
  expose post
  return post~state
::method unsent
  expose workspace node
  return workspace~unsent(node)
::method document
  expose workspace node
  use strict arg documentId
  return workspace~node(node)~document(documentId)
::method rows
  expose workspace node
  use strict arg view
  return workspace~viewRows(node, view)~items
::method names
  expose workspace node
  use strict arg view
  found = .array~new
  do row over workspace~viewRows(node, view)
    found~append(row~cells[1])
  end
  separator = " "
  if view == "Sites/1" then separator = ","
  return found~sort~makeString("L", separator)
::method cell
  expose workspace node
  use strict arg view, number
  return workspace~viewRows(node, view)[1]~cells[number]
::method id
  expose workspace node
  use strict arg view, name
  do row over workspace~viewRows(node, view)
    if row~cells[1] == name then return row~documentId
  end
  return ""
::class QuietLog
::method info
::method warn

::requires "NotNotesServer.cls"
::requires "crypto.cls"
