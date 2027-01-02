/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesSignIn.cls: who is using notNotes, and what they may do.           */
/* The deciding is not done here.  It is done by the estate's own classes,    */
/* used unchanged: IdentityDirectory (people and groups), RFAuthentication    */
/* (sessions), RFDirectoryRoles (roles from groups) and RFApplication (each   */
/* call is judged by the interpreter's Security Manager).                     */
/* Here are: the people of an application, the check of a password, the       */
/* protected methods (NotNotesService), and what a screen talks to            */
/* (NotNotesDesk).  A screen never holds the workspace, a document, a role    */
/* or the session token.                                                      */

/* ---- what a password check answers (RFAuthentication reads ok, principalId) */
::class NotNotesBind public
::method init
  expose ok principalId
  use strict arg ok, principalId = ""
::attribute ok get
::attribute principalId get
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the passwords set on this device ------------------------------------- */
/* Kept as salted, repeated SHA-256 in one file; the password itself is never */
/* written.  An object with bind(name, password) can take its place (an LDAP  */
/* bind, the Secret Broker); nothing else changes.                            */
/* A line of the file: name, method, salt, rounds, key.  (Before 0.1-dev19 the */
/* method was not written: SALTED-SHA256.)  An entry made with a weaker method */
/* than this device has is made again at the next right password.             */
/* Who can write the file can replace it.                                     */
::class NotNotesPasswordBook public
::constant SHORTEST     8
::constant TRIES        5            -- wrong passwords in a row before the first wait
::constant FIRST_WAIT   30           -- seconds; doubled by each further wrong one
::constant LONGEST_WAIT 3600

::method init
  expose file entries failures rounds keys
  use strict arg file, rounds = "", keys = (.NotNotesKeys~best)          -- rounds: fewer, for a test only
  numeric digits 20                                     -- the time in seconds has ten digits
  if rounds == "" then rounds = keys~rounds
  entries = .directory~new
  failures = .directory~new
  stream = .stream~new(file)
  if stream~query("exists") \== "" then do
    do line over stream~arrayIn
      if line~words == 4 then parse var line id salt times digest .
      else parse var line id method salt times digest .
      if line~words == 4 then method = "SALTED-SHA256"
      if id == "" | digest~length \= 64 then iterate
      if \times~datatype("W") then iterate
      entries~put(.array~of(method, salt, times, digest), id)
    end
    stream~close
  end
  /* wrong passwords are counted over a restart too                           */
  stream = .stream~new(file || ".tries")
  if stream~query("exists") \== "" then do
    do line over stream~arrayIn
      parse var line id count at .
      if count~datatype("W") & at~datatype("W") then failures~put(.array~of(count, at), id)
    end
    stream~close
  end

::method has
  expose entries
  use strict arg id
  return entries~hasIndex(id~upper)

::method isStrong                    -- .false: the screens say that this device keeps passwords simply
  expose keys
  return keys~isStrong

/* "" when it was set, else why not.  A password already set is not replaced. */
::method set
  expose entries
  use strict arg id, password
  id = id~upper
  if entries~hasIndex(id) then return "A password is already set for" id || "."
  if password~length < self~SHORTEST then return "A password needs at least" self~SHORTEST "characters."
  return self~enter(id, password)

/* The same password as another has, for the people of a demonstration: they  */
/* are told that it is the same, so its key is not made again for each.       */
::method setAs
  expose entries
  use strict arg id, other
  id = id~upper
  if entries~hasIndex(id) | \entries~hasIndex(other~upper) then return .false
  entries~put(entries~at(other~upper)~copy, id)
  self~write
  return .true
::method enter private
  expose file entries rounds keys
  use strict arg id, password
  salt = keys~random(16)
  if salt~length \= 32 then return "This device gave no random numbers; no password was set."
  entries~put(.array~of(keys~method, salt, rounds, keys~derive(password, salt, rounds)), id)
  self~write
  return ""
::method write private
  expose file entries
  stream = .stream~new(file)
  stream~open("write replace")
  do kept over entries~allIndexes~sort
    stream~lineOut(kept entries~at(kept)~makeString("L", " "))
  end
  stream~close

/* A new password for a person that may have one: the desk asked who does this. */
::method replace
  expose entries failures
  use strict arg id, password
  id = id~upper
  if password~length < self~SHORTEST then return "A password needs at least" self~SHORTEST "characters."
  kept = entries~at(id)
  why = self~enter(id, password)
  if why \== "" & kept \== .nil then entries~put(kept, id)
  if why == "" & failures~hasIndex(id) then do
    failures~remove(id)
    self~keepFailures
  end
  return why

/* The key by the method an entry was made with; "" when this device has not  */
/* that method.                                                               */
::method keyBy private
  expose keys
  use strict arg method, password, salt, times
  if method == keys~method then return keys~derive(password, salt, times)
  plain = .NotNotesPlainKeys~new
  if method == plain~method then return plain~derive(password, salt, times)
  return ""

/* .true: this name's password was made by a method that is not here.         */
::method isForeign
  expose entries keys
  use strict arg name
  entry = entries~at(name~upper)
  if entry == .nil then return .false
  return entry[1] \== keys~method & entry[1] \== .NotNotesPlainKeys~new~method

::method keepFailures private
  expose file failures
  stream = .stream~new(file || ".tries")
  stream~open("write replace")
  do id over failures~allIndexes~sort
    stream~lineOut(id failures~at(id)~makeString("L", " "))
  end
  stream~close

/* Seconds until this name may try again; 0: now.  A clock put back does not  */
/* make the wait longer than it was.                                          */
::method waitFor
  expose failures
  use strict arg name
  numeric digits 20
  failure = failures~at(name~upper)
  if failure == .nil then return 0
  if failure[1] < self~TRIES then return 0
  wait = min(self~LONGEST_WAIT, self~FIRST_WAIT * 2 ** min(20, failure[1] - self~TRIES))
  left = min(wait, failure[2] + wait - time("T"))
  if left <= 0 then return 0
  return left

::method bind
  expose entries failures rounds keys
  use strict arg name, password
  numeric digits 20
  id = name~upper
  entry = entries~at(id)
  if entry == .nil then return .NotNotesBind~new(.false)
  if self~waitFor(id) > 0 then return .NotNotesBind~new(.false)
  key = self~keyBy(entry[1], password, entry[2], entry[3])
  if key == "" then return .NotNotesBind~new(.false)            -- isForeign says why; not a wrong password
  if .CryptoUtils~secureEquals(key, entry[4]) then do
    if failures~hasIndex(id) then do
      failures~remove(id)
      self~keepFailures
    end
    if entry[1] \== keys~method | entry[3] < rounds then call renew
    return .NotNotesBind~new(.true, id)
  end
  count = 1
  if failures~hasIndex(id) then count = failures~at(id)[1] + 1
  failures~put(.array~of(count, time("T")), id)
  self~keepFailures
  return .NotNotesBind~new(.false)
renew:
  if self~enter(id, password) \== "" then entries~put(entry, id)
  return
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the people of this device ------------------------------------------- */
/* One line each in notNotes.people: ID STATE ROLE,ROLE NAME                  */
::class NotNotesPeople public
::constant ROLES "READER EDITOR APPROVER DESIGNER ADMIN"
::method init
  expose file people states changes newPasswords
  use strict arg file = ""
  changes = 0
  newPasswords = .directory~new
  people = .array~new
  states = .directory~new
  if file == "" then return
  stream = .stream~new(file)
  if stream~query("exists") == "" then return
  stream~open("read")
  do while stream~lines > 0
    parse value stream~lineIn with id state roles name
    if id == "" | roles == "" then iterate
    people~append(.NotNotesPerson~new(id, name~strip, roles~makeArray(",")))
    states[id~upper] = state
  end
  stream~close
::method forDemonstration class
  return .array~of(.NotNotesPerson~new("FIELD", "Field engineer", .array~of("READER", "EDITOR")), -
                   .NotNotesPerson~new("MANAGER", "Manager", .array~of("READER", "EDITOR", "APPROVER")), -
                   .NotNotesPerson~new("AUDITOR", "Auditor", .array~of("READER")))
::attribute changes get             -- grows with every change, so that every desk can follow
::method passwordChanged            -- by whom: that person's own session goes on
  expose changes newPasswords
  use strict arg id
  changes += 1
  newPasswords[id~upper] = changes
::method passwordChange
  expose newPasswords
  use strict arg id
  if newPasswords~hasIndex(id~upper) then return newPasswords[id~upper]
  return 0
::method all
  expose people
  return people~copy
::method person
  expose people
  use strict arg id
  do person over people
    if person~id~caselessEquals(id~strip) then return person
  end
  return .nil
::method state
  expose states
  use strict arg id
  state = states[id~upper]
  if state == .nil then return "ACTIVE"
  return state
/* Add a person, or change the one with this id.  "" or why not.              */
::method keep
  expose file people states changes
  use strict arg id, name, roles, state = "ACTIVE"
  id = id~strip~upper
  if id == "" | id~verify(xrange("UPPER") || xrange("DIGIT") || "_-") > 0 then return "A sign-in name may hold only letters, digits, _ and -."
  if name~strip == "" then return "The person needs a name."
  if roles~items = 0 then return "The person needs something they may do."
  do role over roles
    if self~ROLES~wordPos(role) = 0 then return "There is no role" role || "."
  end
  if state \== "ACTIVE" & state \== "SUSPENDED" then return "A person is ACTIVE or SUSPENDED."
  others = 0
  do person over people
    if person~id == id then iterate
    if person~roles~hasItem("ADMIN") & self~state(person~id) == "ACTIVE" then others += 1
  end
  if others = 0 & (\roles~hasItem("ADMIN") | state \== "ACTIVE") then return "Somebody must stay who can look after the people."
  made = .NotNotesPerson~new(id, name~strip, roles~copy)
  at = 0
  do i = 1 to people~items
    if people[i]~id == id then at = i
  end
  if at = 0 then people~append(made)
  else people[at] = made
  states[id] = state
  changes += 1
  if file == "" then return ""
  stream = .stream~new(file)
  stream~open("write replace")
  do person over people
    stream~lineOut(person~id self~state(person~id) person~roles~makeString("L", ",") person~name)
  end
  stream~close
  return ""
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the protected methods: texts in, one text out ----------------------- */
/* Reached only through RFApplication.  save, decide and replicate get the    */
/* session token first, put there by NotNotesDesk, and ask the authentication */
/* service again whose it is: a caller cannot say who it is.                  */
::class NotNotesService public
::method init
  expose workspace auth scope people
  use strict arg workspace, auth, scope, people

::method person private
  expose auth scope people
  use strict arg token
  identity = auth~resolve(token, scope)
  if identity == .nil then raise syntax 93.900 array ("no session")
  return people~person(identity["PRINCIPAL"])

::method viewRows protected
  expose workspace
  use strict arg token, nodeId, viewIdentity, filter, condition
  rows = .array~new
  do row over workspace~viewRows(nodeId, viewIdentity, filter, self~person(token)~id, condition)
    cells = row~cells~copy
    cells~insert(row~documentId, .nil)
    rows~append(.NotNotesPack~of(cells))
  end
  return .NotNotesPack~of(rows)

::method openDocument protected
  expose workspace
  use strict arg nodeId, documentId, definitionIdentity
  edit = workspace~beginEdit(nodeId, documentId, definitionIdentity)
  parts = .array~of(edit~documentId, edit~definitionIdentity, edit~title, edit~revision, edit~revisionText, edit~approvalName, edit~approvalText, edit~approvalOpen)
  do entry over edit~entries
    texts = .array~of(entry~name, entry~label, entry~kind, entry~value, entry~required)
    do choice over entry~choices
      texts~append(choice~documentId)
      texts~append(choice~label)
    end
    parts~append(.NotNotesPack~of(texts))
  end
  return .NotNotesPack~of(parts)

::method compareDocument protected
  expose workspace
  use strict arg documentId, firstId, secondId
  lines = .array~new
  do line over workspace~compareDocument(documentId, firstId, secondId)
    lines~append(.NotNotesPack~of(.array~of(line~label, line~firstText, line~secondText)))
  end
  return .NotNotesPack~of(lines)

/* The answer starts with SAVED, SAME (nothing was changed) or REFUSED.       */
::method saveDocument protected
  expose workspace
  use strict arg token, nodeId, documentId, definitionIdentity, revision, values
  signal on syntax name refused
  person = self~person(token)
  edit = workspace~beginEdit(nodeId, documentId, definitionIdentity)
  if edit~revision \== revision then return .NotNotesPack~of(.array~of("REFUSED", "It was changed after you opened it. Open it again."))
  given = .NotNotesPack~items(values)
  do i = 1 to given~items by 2
    entry = edit~entry(given[i])
    if entry == .nil then iterate
    if entry~kind \== "FIXED" then entry~value = given[i + 1]
  end
  document = workspace~commitEdit(edit, person~id)
  if document == .nil then return .NotNotesPack~of(.array~of("SAME"))
  notNotesLogger()~info(person~id "saved" document~documentId "revision" document~revision "on" nodeId)
  return .NotNotesPack~of(.array~of("SAVED", document~documentId, document~revision))
refused:
  return self~refused(condition("O"), sigl)

/* What the rules work out from values that are not saved yet.               */
::method workOutFields protected
  expose workspace
  use strict arg nodeId, documentId, definitionIdentity, values
  edit = workspace~beginEdit(nodeId, documentId, definitionIdentity)
  given = .NotNotesPack~items(values)
  do i = 1 to given~items by 2
    entry = edit~entry(given[i])
    if entry \== .nil then if entry~kind \== "FIXED" then entry~value = given[i + 1]
  end
  workspace~workOut(edit)
  texts = .array~new
  do entry over edit~entries
    if entry~kind == "COMPUTED" then texts~appendAll(.array~of(entry~name, entry~value))
  end
  return .NotNotesPack~of(texts)

::method decide protected
  expose workspace
  use strict arg token, nodeId, documentId, revision, outcome
  signal on syntax name refused
  if \workspace~keyAllows("APPROVER") then raise syntax 93.900 array ("The office's key for this device does not approve.")
  person = self~person(token)
  edit = workspace~beginEdit(nodeId, documentId)
  if edit~revision \== revision then return .NotNotesPack~of(.array~of("REFUSED", "It was changed after you opened it. Open it again."))
  document = workspace~decide(nodeId, documentId, outcome, person~id, person~name)
  notNotesLogger()~info(person~id outcome~lower document~documentId "revision" document~revision "on" nodeId)
  return .NotNotesPack~of(.array~of("SAVED", document~documentId, document~revision))
refused:
  return self~refused(condition("O"), sigl)

::method refused private
  use strict arg why, line
  text = why~errorText
  if why~code == 93.900 & why~additional \== .nil then text = why~additional[1]     -- the sentence itself
  notNotesLogger()~warn("refused: rc" why~rc "line" line why~condition text)
  return .NotNotesPack~of(.array~of("REFUSED", text))

::method replicateNode protected
  expose workspace
  use strict arg token, nodeId
  person = self~person(token)
  reports = .array~new
  do report over workspace~replicateAll(nodeId, person~id)
    texts = .array~of(report~firstId, report~secondId, report~summary)
    texts~appendAll(report~conflicts)
    reports~append(.NotNotesPack~of(texts))
  end
  notNotesLogger()~info(person~id "replicated" nodeId)
  return .NotNotesPack~of(reports)

/* ---- with another device: a copy given, a copy taken, a conflict settled -- */
::method giveCopy protected
  expose workspace
  use strict arg token, nodeId
  signal on syntax name refused
  return .NotNotesPack~of(.array~of("SAVED", workspace~giveCopy(nodeId, self~person(token)~id), ""))
refused:
  return self~refused(condition("O"), sigl)
::method takeCopy protected
  expose workspace
  use strict arg token, nodeId, file
  signal on syntax name refused
  report = workspace~takeCopy(nodeId, file, self~person(token)~id)
  return .NotNotesPack~of(.array~of("TAKEN", report~firstId, report~secondId, report~summary, report~total("CREATED") + report~total("UPDATED"))~~appendAll(report~conflicts))
refused:
  return self~refused(condition("O"), sigl)
::method giveCopyText protected
  expose workspace
  use strict arg token, nodeId
  signal on syntax name refused
  return .NotNotesPack~of(.array~of("SAVED", workspace~giveCopyText(nodeId, self~person(token)~id), ""))
refused:
  return self~refused(condition("O"), sigl)
::method takeCopyText protected
  expose workspace
  use strict arg token, nodeId, text
  signal on syntax name refused
  report = workspace~takeCopyText(nodeId, text, self~person(token)~id)
  return .NotNotesPack~of(.array~of("TAKEN", report~firstId, report~secondId, report~summary, report~total("CREATED") + report~total("UPDATED"))~~appendAll(report~conflicts))
refused:
  return self~refused(condition("O"), sigl)
/* What only the other device lacks: a list goes there, its list comes back,  */
/* and the copies that bring it up to date are packed in the answer.          */
::method inventoryText protected
  expose workspace
  use strict arg nodeId
  return workspace~inventory(nodeId)
::method missingParts protected
  expose workspace
  use strict arg token, nodeId, inventory
  signal on syntax name refused
  return .NotNotesPack~of(.array~of("PARTS")~~appendAll(workspace~partsFor(nodeId, inventory, self~person(token)~id)))
refused:
  return self~refused(condition("O"), sigl)
::method noteSentList protected
  expose workspace
  use strict arg inventory
  signal on syntax name refused
  workspace~noteSent(inventory)
  return .NotNotesPack~of(.array~of("SAME"))
refused:
  return self~refused(condition("O"), sigl)
::method officeAddress protected
  expose workspace
  use strict arg
  return workspace~office
::method setOfficeAddress protected
  expose workspace
  use strict arg address
  workspace~setOffice(address)
  return ""
::method countUnsent protected
  expose workspace
  use strict arg nodeId
  return workspace~unsent(nodeId)~string
::method proveCode protected         -- shows another device that this one has the code
  expose workspace
  use strict arg text
  return .NotNotesCopy~hmac(workspace~device~code, "notNotes wire" text)
::method settleDocument protected
  expose workspace
  use strict arg token, documentId, keptId, otherId
  signal on syntax name refused
  document = workspace~settle(documentId, keptId, otherId, self~person(token)~id)
  return .NotNotesPack~of(.array~of("SAVED", document~documentId, document~revision))
refused:
  return self~refused(condition("O"), sigl)
::method sharingCode protected
  expose workspace
  use strict arg
  if workspace~rights \== "" then return "(this device has a key of its own)"
  return workspace~device~code

::method referDocument protected
  expose workspace people
  use strict arg token, nodeId, documentId, toId, reason
  signal on syntax name refused
  person = self~person(token)
  to = people~person(toId)
  if to == .nil then raise syntax 93.900 array ("There is nobody named" toId || ".")
  if \to~roles~hasItem("APPROVER") then raise syntax 93.900 array (to~name "may not approve, so cannot be asked to.")
  document = workspace~refer(nodeId, documentId, to~id, reason, person~id)
  return .NotNotesPack~of(.array~of("SAVED", document~documentId, document~revision))
refused:
  return self~refused(condition("O"), sigl)

::method findNamed protected
  expose workspace
  use strict arg nodeId, text
  rows = .array~new
  do row over workspace~findNamed(nodeId, text)
    rows~append(.NotNotesPack~of(.array~of(row~documentId, row~cells[1], row~cells[2])))
  end
  return .NotNotesPack~of(rows)

::method findCoded protected
  expose workspace
  use strict arg nodeId, code
  rows = .array~new
  do row over workspace~findCoded(nodeId, code)
    rows~append(.NotNotesPack~of(.array~of(row~documentId, row~cells[1], row~cells[2])))
  end
  return .NotNotesPack~of(rows)

::method explainDocument protected
  expose workspace
  use strict arg nodeId, documentId
  lines = .array~new
  do line over workspace~explain(nodeId, documentId)
    lines~append(.NotNotesPack~of(line))
  end
  return .NotNotesPack~of(lines)

::method journalEntries protected   -- documentId "": the whole journal
  expose workspace
  use strict arg documentId, most
  lines = .array~new
  do entry over workspace~journal~entries(documentId, most)
    texts = .array~of(entry~number, entry~time, entry~person, entry~action, entry~nodeId, entry~documentId, entry~revision)
    texts~appendAll(entry~details)
    lines~append(.NotNotesPack~of(texts))
  end
  return .NotNotesPack~of(lines)
::method checkJournal protected
  expose workspace
  use strict arg
  return workspace~journal~check

::method exportView protected
  expose workspace
  use strict arg token, nodeId, viewIdentity, filter, condition, format
  signal on syntax name refused
  return .NotNotesPack~of(.array~of("SAVED", workspace~export(nodeId, viewIdentity, filter, self~person(token)~id, condition, format), 0))
refused:
  return self~refused(condition("O"), sigl)
::method printDocument protected
  expose workspace
  use strict arg token, nodeId, documentId
  signal on syntax name refused
  return .NotNotesPack~of(.array~of("SAVED", workspace~print(nodeId, documentId, self~person(token)~id), 0))
refused:
  return self~refused(condition("O"), sigl)

::method fileDocument protected     -- an attached file, written to the folder "out"
  expose workspace
  use strict arg token, nodeId, documentId, fieldName
  signal on syntax name refused
  return .NotNotesPack~of(.array~of("SAVED", workspace~takeFile(nodeId, documentId, fieldName, self~person(token)~id), 0))
refused:
  return self~refused(condition("O"), sigl)

::method designText protected
  expose workspace
  use strict arg
  return workspace~application~design~toText
::method applyDesign protected      -- "": taken; else what is wrong, packed
  expose workspace
  use strict arg token, text
  signal on syntax name refused
  if \workspace~keyAllows("DESIGNER") then raise syntax 93.900 array ("The office's key for this device does not change the design.")
  return .NotNotesPack~of(workspace~applyDesign(.NotNotesDesign~fromText(text), self~person(token)~id))
refused:
  answer = .NotNotesPack~items(self~refused(condition("O"), sigl))
  return .NotNotesPack~of(.array~of(answer[2]))

/* Try a draft rule on a document: status, value, and what it read.           */
::method tryRule protected
  expose workspace
  use strict arg nodeId, documentId, kind, source, text
  design = .NotNotesDesign~fromText(text)
  document = workspace~node(nodeId)~document(documentId)
  if document == .nil then return .NotNotesPack~of(.array~of("ERROR", "", ""))
  book = .NotNotesRuleBook~new(design)
  reader = .NotNotesDocumentReader~new(document)
  outcome = book~try(document~formName, kind, source, reader)
  used = .array~new
  do pair over book~valuesIn(outcome~rule, reader)
    used~append(pair[1] "=" pair[2])
  end
  value = ""
  if outcome~value \== .nil then value = outcome~value~string
  return .NotNotesPack~of(.array~of(outcome~status, value, used~makeString("L", ", ")))
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- what a screen gets back ----------------------------------------------- */
::class NotNotesSaved public
::method init
  expose documentId revision
  use strict arg documentId, revision
::attribute documentId get
::attribute revision get
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::class NotNotesReplicated public
::method init
  expose firstId secondId summary conflicts changed remark
  use strict arg firstId, secondId, summary, conflicts, changed = 0, remark = ""
::attribute remark get              -- what a server did not take, and why; or ""
::attribute changed get             -- how many documents are new or newer here
::attribute firstId get
::attribute secondId get
::attribute summary get
::attribute conflicts get
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the desk: what the screens talk to ------------------------------------ */
/* Every call that shows or changes a document goes through the guard.  After */
/* a call, code is OK, or why not: AUTHENTICATION_REQUIRED (not signed in, or */
/* the session is over), ROLE_DEFAULT_DENY, REFUSED (notNotes said no), or    */
/* another code of RFApplication.  reason is the same for a person to read.   */
::class NotNotesDesk public
::method init
  expose workspace auth guard scope people verifier token code reason directory seen
  use strict arg workspace, verifier, sessionSeconds = 3600, people = .nil
  application = workspace~application
  scope = "NOTNOTES." || application~fileKey~upper
  if people == .nil then do
    people = .NotNotesPeople~new
    people~keep("KEEPER", "Keeper", .array~of("ADMIN"))
    do person over application~people
      people~keep(person~id, person~name, person~roles)
    end
  end
  token = ""
  code = "OK"
  reason = ""
  directory = .IdentityDirectory~new(scope)
  roles = .RFDirectoryRoles~new(directory, scope)
  do role over .NotNotesPeople~ROLES~makeArray(" ")
    call mustBe directory~createGroup("GROUP-" || role, "cn=" || role~lower || ",dc=notnotes")
    roles~bindRole(role, "GROUP-" || role)
  end
  seen = -1
  self~follow
  auth = .RFAuthentication~new(verifier, roles, scope, sessionSeconds)
  service = .NotNotesService~new(workspace, auth, scope, people)
  routes = .RFMethodRegistry~new(scope)
  routes~register("view", service, "VIEWROWS", .array~of("READER"))
  routes~register("open", service, "OPENDOCUMENT", .array~of("READER"))
  routes~register("compare", service, "COMPAREDOCUMENT", .array~of("READER"))
  routes~register("work", service, "WORKOUTFIELDS", .array~of("READER"))
  routes~register("save", service, "SAVEDOCUMENT", .array~of("EDITOR"))
  routes~register("replicate", service, "REPLICATENODE", .array~of("EDITOR"))
  routes~register("decide", service, "DECIDE", .array~of("APPROVER"))
  routes~register("refer", service, "REFERDOCUMENT", .array~of("EDITOR"))
  routes~register("give", service, "GIVECOPY", .array~of("EDITOR"))
  routes~register("take", service, "TAKECOPY", .array~of("EDITOR"))
  routes~register("givetext", service, "GIVECOPYTEXT", .array~of("EDITOR"))
  routes~register("taketext", service, "TAKECOPYTEXT", .array~of("EDITOR"))
  routes~register("inventory", service, "INVENTORYTEXT", .array~of("EDITOR"))
  routes~register("parts", service, "MISSINGPARTS", .array~of("EDITOR"))
  routes~register("sent", service, "NOTESENTLIST", .array~of("EDITOR"))
  routes~register("office", service, "OFFICEADDRESS", .array~of("READER"))
  routes~register("setoffice", service, "SETOFFICEADDRESS", .array~of("EDITOR"))
  routes~register("unsent", service, "COUNTUNSENT", .array~of("READER"))
  routes~register("prove", service, "PROVECODE", .array~of("EDITOR"))
  routes~register("settle", service, "SETTLEDOCUMENT", .array~of("EDITOR"))
  routes~register("code", service, "SHARINGCODE", .array~of("ADMIN"))
  routes~register("find", service, "FINDNAMED", .array~of("READER"))
  routes~register("coded", service, "FINDCODED", .array~of("READER"))
  routes~register("explain", service, "EXPLAINDOCUMENT", .array~of("READER"))
  routes~register("journal", service, "JOURNALENTRIES", .array~of("READER"))
  routes~register("check", service, "CHECKJOURNAL", .array~of("READER"))
  routes~register("export", service, "EXPORTVIEW", .array~of("READER"))
  routes~register("print", service, "PRINTDOCUMENT", .array~of("READER"))
  routes~register("file", service, "FILEDOCUMENT", .array~of("READER"))
  routes~register("design", service, "DESIGNTEXT", .array~of("READER"))
  routes~register("redesign", service, "APPLYDESIGN", .array~of("DESIGNER"))
  routes~register("try", service, "TRYRULE", .array~of("DESIGNER"))
  routes~register("person", self, "KEEPPERSON", .array~of("ADMIN"))
  routes~register("password", self, "SETPASSWORD", .array~of("ADMIN"))
  routes~seal
  guard = .RFApplication~new(auth, routes)
  return
mustBe: procedure
  use strict arg answer
  if \answer~ok then raise syntax 93.900 array ("the directory of people could not be made:" answer~code)
  return

/* Take in what changed about the people since the last call, here or at      */
/* another desk: roles, suspensions, new passwords (which end the sessions).  */
::method follow private
  expose people seen auth
  if people~changes == seen then return
  before = seen
  seen = people~changes
  do person over people~all
    self~enter(person)
    if before >= 0 then if people~passwordChange(person~id) > before then auth~revokePrincipal(person~id)
  end

/* A person into the identity directory, or their roles and state changed.   */
::method enter private
  expose directory people
  use strict arg person
  if directory~entryById(person~id) == .nil then directory~createPrincipal(person~id, "uid=" || person~id~lower || ",dc=notnotes", "PERSON")
  do role over .NotNotesPeople~ROLES~makeArray(" ")
    group = directory~entryById("GROUP-" || role)
    has = group~hasMember(person~id)
    if person~roles~hasItem(role) then do
      if \has then directory~addGroupMember("GROUP-" || role, person~id)
    end
    else if has then directory~removeGroupMember("GROUP-" || role, person~id)
  end
  if directory~entryById(person~id)~state \== people~state(person~id) then directory~setEntityState(person~id, people~state(person~id))

/* ---- looking after the people: reached through the guard by ADMIN only --- */
::method keepPerson protected
  expose people workspace auth scope
  use strict arg token, id, name, roles, state
  id = id~strip~upper
  why = people~keep(id, name, roles~makeArray(","), state)
  if why \== "" then return why
  self~follow
  workspace~note(auth~resolve(token, scope)["PRINCIPAL"], "PERSON", "", "", "", .array~of(id state roles))
  return ""
::method setPassword protected
  expose people workspace auth scope verifier
  use strict arg token, id, password
  if people~person(id) == .nil then return "There is nobody named" id || "."
  if \verifier~hasMethod("REPLACE") then return "Passwords are not kept here."
  why = verifier~replace(id, password)
  if why == "" then do
    who = auth~resolve(token, scope)["PRINCIPAL"]
    workspace~note(who, "PASSWORD", "", "", "", .array~of("a new password for" id~upper))
    if \who~caselessEquals(id) then people~passwordChanged(id)
    self~follow
  end
  return why

::attribute code get
::attribute reason get

/* ---- names and lists that say nothing of any document: not guarded ------- */
::method title
  expose workspace
  return workspace~application~title
::method people
  expose people
  return people~all
::method personState
  expose people
  use strict arg id
  return people~state(id)
::method nodeIds
  expose workspace
  return workspace~nodeIds
::method viewIds
  expose workspace
  use strict arg nodeId
  return workspace~viewIds(nodeId)
::method viewColumns
  expose workspace
  use strict arg nodeId, viewIdentity
  return workspace~viewColumns(nodeId, viewIdentity)
::method viewTotalColumn
  expose workspace
  use strict arg viewIdentity
  return workspace~viewTotalColumn(viewIdentity)
::method definitionIds
  expose workspace
  return workspace~definitionIds
::method composeFor
  expose workspace
  use strict arg viewIdentity
  return workspace~application~composeFor(viewIdentity)

/* ---- signing in and out -------------------------------------------------- */
::method signIn
  expose auth verifier token code reason workspace
  use strict arg id, password
  self~signOut
  self~follow
  given = auth~login(id, password)
  if given == .nil then do
    code = "AUTHENTICATION_REQUIRED"
    reason = "The name or the password is wrong."
    if verifier~hasMethod("ISFOREIGN") then do
      if verifier~isForeign(id) then reason = "This password was made on another kind of device. Have it set again here."
    end
    if verifier~hasMethod("WAITFOR") then do
      seconds = verifier~waitFor(id)
      if seconds > 0 then reason = "Too many wrong passwords. Wait" seconds "seconds."
    end
    notNotesLogger()~warn("sign-in refused for" id~upper)
    workspace~note(id~upper, "NOT SIGNED IN")
    return .false
  end
  token = given
  code = "OK"
  reason = ""
  notNotesLogger()~info(id~upper "signed in")
  workspace~note(id~upper, "SIGNED IN")
  return .true

::method signOut
  expose auth token workspace
  if token == "" then return
  person = self~who
  auth~revoke(token)
  token = ""
  if person == .nil then return
  notNotesLogger()~info(person~id "signed out")
  workspace~note(person~id, "SIGNED OUT")

/* The person signed in, or .nil.                                             */
::method who
  expose auth scope people token
  self~follow
  if token == "" then return .nil
  identity = auth~resolve(token, scope)
  if identity == .nil then return .nil
  return people~person(identity["PRINCIPAL"])

/* For the screen, to leave out what would be refused.  The guard decides.    */
::method may
  expose auth scope token workspace
  use strict arg role
  self~follow
  if token == "" then return .false
  identity = auth~resolve(token, scope)
  if identity == .nil then return .false
  return identity["ROLES"]~hasIndex(role~upper) & workspace~keyAllows(role)

::method auditEvents
  expose guard
  return guard~auditEvents

/* ---- the guarded calls ----------------------------------------------------- */
::method ask private
  expose guard token code reason workspace
  use strict arg route, texts
  self~follow
  answer = guard~invoke(token, route, texts)
  code = answer["CODE"]
  reason = ""
  if answer["OK"] then return answer["VALUE"]
  select case code
    when "AUTHENTICATION_REQUIRED" then reason = "Your sign-in is over. Sign in again."
    when "ROLE_DEFAULT_DENY" then reason = "You are not allowed to do this."
    otherwise reason = "notNotes could not do this (" || code || ")."
  end
  notNotesLogger()~warn(route "not done:" code)
  if code == "ROLE_DEFAULT_DENY" then workspace~note(self~who~id, "NOT ALLOWED", "", "", "", .array~of(route))
  return .nil

::method viewRows                    -- condition: a rule that a document must meet; "" none
  expose token
  use strict arg nodeId, viewIdentity, filter = "", condition = ""
  rows = .array~new
  packed = self~ask("view", .array~of(token, nodeId, viewIdentity, filter, condition))
  if packed == .nil then return rows
  do one over .NotNotesPack~items(packed)
    cells = .NotNotesPack~items(one)
    documentId = cells[1]
    cells~delete(1)
    rows~append(.NotNotesRow~new(documentId, cells))
  end
  return rows

::method beginEdit                  -- .nil when it was not allowed
  use strict arg nodeId, documentId, definitionIdentity = ""
  packed = self~ask("open", .array~of(nodeId, documentId, definitionIdentity))
  if packed == .nil then return .nil
  parts = .NotNotesPack~items(packed)
  entries = .array~new
  do i = 9 to parts~items
    texts = .NotNotesPack~items(parts[i])
    choices = .array~new
    do j = 6 to texts~items by 2
      choices~append(.NotNotesChoice~new(texts[j], texts[j + 1]))
    end
    entries~append(.NotNotesEditEntry~new(texts[1], texts[2], texts[3], texts[4], choices, texts[5]))
  end
  return .NotNotesEdit~new(nodeId, parts[1], parts[2], parts[3], entries, parts[4], parts[5], parts[6], parts[7], parts[8])

::method compareDocument
  use strict arg documentId, firstId, secondId
  lines = .array~new
  packed = self~ask("compare", .array~of(documentId, firstId, secondId))
  if packed == .nil then return lines
  do one over .NotNotesPack~items(packed)
    texts = .NotNotesPack~items(one)
    lines~append(.NotNotesComparison~new(texts[1], texts[2], texts[3]))
  end
  return lines

/* The worked-out fields of a form that is being filled in: a Directory.  It  */
/* leaves code and reason alone, because nobody asked for it.                 */
::method workOut
  expose guard token
  use strict arg edit
  found = .directory~new
  values = .array~new
  do entry over edit~entries
    if \entry~changed | entry~kind == "FILE" then iterate
    values~append(entry~name)
    values~append(entry~value)
  end
  answer = guard~invoke(token, "work", .array~of(edit~nodeId, edit~documentId, edit~definitionIdentity, .NotNotesPack~of(values)))
  if \answer["OK"] then return found
  texts = .NotNotesPack~items(answer["VALUE"])
  do i = 1 to texts~items by 2
    found[texts[i]] = texts[i + 1]
  end
  return found

/* A .NotNotesSaved; .nil with code OK when nothing was changed.              */
::method commitEdit
  expose token
  use strict arg edit
  values = .array~new
  do entry over edit~entries
    if \entry~changed then iterate
    values~append(entry~name)
    values~append(entry~value)
  end
  return self~saved(self~ask("save", .array~of(token, edit~nodeId, edit~documentId, edit~definitionIdentity, edit~revision, .NotNotesPack~of(values))))

::method decide                     -- outcome: APPROVED or REJECTED
  expose token
  use strict arg nodeId, documentId, revision, outcome
  return self~saved(self~ask("decide", .array~of(token, nodeId, documentId, revision, outcome)))

::method refer
  expose token
  use strict arg nodeId, documentId, toId, reason
  return self~saved(self~ask("refer", .array~of(token, nodeId, documentId, toId, reason)))

::method findNamed                  -- an Array of .NotNotesRow: id and (label, form)
  use strict arg nodeId, text
  return self~rowsOf(self~ask("find", .array~of(nodeId, text)))
::method findCoded                  -- the same, by a barcode; id "": a form that could have it
  use strict arg nodeId, code
  return self~rowsOf(self~ask("coded", .array~of(nodeId, code)))
::method explain                    -- rows: rule, what it said, what it read, its source
  use strict arg nodeId, documentId
  lines = .array~new
  packed = self~ask("explain", .array~of(nodeId, documentId))
  if packed == .nil then return lines
  do one over .NotNotesPack~items(packed)
    lines~append(.NotNotesPack~items(one))
  end
  return lines
::method rowsOf private
  use strict arg packed
  rows = .array~new
  if packed == .nil then return rows
  do one over .NotNotesPack~items(packed)
    cells = .NotNotesPack~items(one)
    documentId = cells[1]
    cells~delete(1)
    rows~append(.NotNotesRow~new(documentId, cells))
  end
  return rows

::method journal                    -- newest first, an Array of .NotNotesEntry
  use strict arg documentId = "", most = 200
  found = .array~new
  packed = self~ask("journal", .array~of(documentId, most~string))
  if packed == .nil then return found
  do one over .NotNotesPack~items(packed)
    texts = .NotNotesPack~items(one)
    found~append(.NotNotesEntry~new(texts[1], texts[2], texts[3], texts[4], texts[5], texts[6], texts[7], texts~section(8)))
  end
  return found
::method checkJournal               -- 0: whole; else the first line that is not as it was written
  return self~ask("check", .array~new)

::method export                     -- the file written, or "" (see reason)
  expose token
  use strict arg nodeId, viewIdentity, filter, condition, format
  return self~fileOf(self~saved(self~ask("export", .array~of(token, nodeId, viewIdentity, filter, condition, format))))
::method print
  expose token
  use strict arg nodeId, documentId
  return self~fileOf(self~saved(self~ask("print", .array~of(token, nodeId, documentId))))
::method takeFile                   -- the name of the file written, or ""
  expose token
  use strict arg nodeId, documentId, fieldName
  return self~fileOf(self~saved(self~ask("file", .array~of(token, nodeId, documentId, fieldName))))
::method fileOf private
  use strict arg saved
  if saved == .nil then return ""
  return saved~documentId

::method design                     -- a copy to change and give back, or .nil
  text = self~ask("design", .array~new)
  if text == .nil then return .nil
  return .NotNotesDesign~fromText(text)
::method applyDesign                -- an Array of what is wrong; empty: it was taken
  expose token reason
  use strict arg design
  packed = self~ask("redesign", .array~of(token, design~toText))
  if packed == .nil then return .array~of(reason)
  return .NotNotesPack~items(packed)
::method tryRule                    -- (status, value, what it read)
  use strict arg nodeId, documentId, kind, source, design
  packed = self~ask("try", .array~of(nodeId, documentId, kind, source, design~toText))
  if packed == .nil then return .array~of("ERROR", "", "")
  return .NotNotesPack~items(packed)

::method savePerson                 -- "" or why not
  expose token reason
  use strict arg id, name, roles, state
  why = self~ask("person", .array~of(token, id, name, roles~makeString("L", ","), state))
  if why == .nil then return reason
  return why
::method savePassword
  expose token reason
  use strict arg id, password
  why = self~ask("password", .array~of(token, id, password))
  if why == .nil then return reason
  return why

/* Everybody may change their own password, with the one they have.          */
::method changeMyPassword
  expose verifier workspace
  use strict arg old, new
  person = self~who
  if person == .nil then return "Sign in first."
  if \verifier~hasMethod("REPLACE") then return "Passwords are not kept here."
  if \verifier~bind(person~id, old)~ok then return "That is not the password you have."
  why = verifier~replace(person~id, new)
  if why == "" then workspace~note(person~id, "PASSWORD", "", "", "", .array~of("a new password of my own"))
  return why

::method saved private
  expose code reason
  use strict arg packed
  if packed == .nil then return .nil
  texts = .NotNotesPack~items(packed)
  if texts[1] == "SAME" then return .nil
  if texts[1] == "SAVED" then return .NotNotesSaved~new(texts[2], texts[3])
  code = "REFUSED"
  reason = texts[2]
  return .nil

/* ---- with another device ---------------------------------------------------- */
::method copies
  expose workspace
  return workspace~copies
::method giveCopy                   -- the file, or "" (see reason)
  expose token
  use strict arg nodeId
  return self~fileOf(self~saved(self~ask("give", .array~of(token, nodeId))))
::method takeCopy                   -- a .NotNotesReplicated, or .nil (see reason)
  expose token
  use strict arg nodeId, file
  return self~taken(self~ask("take", .array~of(token, nodeId, file)))
::method giveCopyText
  expose token
  use strict arg nodeId
  return self~fileOf(self~saved(self~ask("givetext", .array~of(token, nodeId))))
::method takeCopyText
  expose token
  use strict arg nodeId, text
  return self~taken(self~ask("taketext", .array~of(token, nodeId, text)))
::method inventory
  use strict arg nodeId
  given = self~ask("inventory", .array~of(nodeId))
  if given == .nil then return ""
  return given
::method partsFor                    -- an Array of copies, or .nil
  expose token code reason
  use strict arg nodeId, inventory
  packed = self~ask("parts", .array~of(token, nodeId, inventory))
  if packed == .nil then return .nil
  texts = .NotNotesPack~items(packed)
  if texts[1] == "PARTS" then return texts~section(2)
  code = "REFUSED"
  reason = texts[2]
  return .nil
::method noteSent
  use strict arg inventory
  self~ask("sent", .array~of(inventory))
::method office
  address = self~ask("office", .array~new)
  if address == .nil then return ""
  return address
::method setOffice
  use strict arg address
  return self~ask("setoffice", .array~of(address)) \== .nil
::method unsent                      -- how many documents the other side lacks
  use strict arg nodeId
  count = self~ask("unsent", .array~of(nodeId))
  if count == .nil then return 0
  return count
/* The same session in another activity: it has a code and a reason of its    */
/* own, so that what goes on there does not change what a screen reads here.  */
::method twin
  return self~copy
/* Says to a server whose code this is, and gives nothing of it away.         */
::method badge
  return self~prove("badge")~left(16)
::method prove
  use strict arg text
  given = self~ask("prove", .array~of(text))
  if given == .nil then return ""
  return given
::method taken private
  expose code reason
  use strict arg packed
  if packed == .nil then return .nil
  texts = .NotNotesPack~items(packed)
  if texts[1] == "TAKEN" then return .NotNotesReplicated~new(texts[2], texts[3], texts[4], texts~section(6), texts[5])
  code = "REFUSED"
  reason = texts[2]
  return .nil
::method settle
  expose token
  use strict arg documentId, keptId, otherId
  return self~saved(self~ask("settle", .array~of(token, documentId, keptId, otherId)))
::method sharingCode
  given = self~ask("code", .array~new)
  if given == .nil then return ""
  return given

::method replicateAll
  expose token
  use strict arg nodeId
  reports = .array~new
  packed = self~ask("replicate", .array~of(token, nodeId))
  if packed == .nil then return reports
  do one over .NotNotesPack~items(packed)
    texts = .NotNotesPack~items(one)
    conflicts = texts~section(4)
    reports~append(.NotNotesReplicated~new(texts[1], texts[2], texts[3], conflicts))
  end
  return reports

::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::requires "RasenFalconAuth.cls"
::requires "IdentityDirectory.cls"
::requires "NotNotesKeys.cls"
::requires "crypto.cls"
::requires "NotNotesFrontEnd.cls"
