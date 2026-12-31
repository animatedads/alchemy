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
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- the passwords set on this device ------------------------------------- */
/* Kept as salted, repeated SHA-256 in one file; the password itself is never */
/* written.  An object with bind(name, password) can take its place (an LDAP  */
/* bind, the Secret Broker); nothing else changes.                            */
/* Limits: pure ooRexx hashing is slow, so ROUNDS is small and a copied file  */
/* can be guessed at off the device.  Who can write the file can replace it.  */
::class NotNotesPasswordBook public
::constant ROUNDS       10
::constant SHORTEST     8
::constant TRIES        5
::constant WAIT_SECONDS 30

::method init
  expose file entries failures
  use strict arg file
  entries = .directory~new
  failures = .directory~new
  stream = .stream~new(file)
  if stream~query("exists") == "" then return
  stream~open("read")
  do while stream~lines > 0
    parse value stream~lineIn with id salt rounds digest .
    if id == "" | digest~length \= 64 then iterate
    if \rounds~datatype("W") then iterate
    entries~put(.array~of(salt, rounds, digest), id)
  end
  stream~close

::method has
  expose entries
  use strict arg id
  return entries~hasIndex(id~upper)

/* "" when it was set, else why not.  A password already set is not replaced. */
::method set
  expose file entries
  use strict arg id, password
  id = id~upper
  if entries~hasIndex(id) then return "A password is already set for" id || "."
  if password~length < self~SHORTEST then return "A password needs at least" self~SHORTEST "characters."
  source = .stream~new("/dev/urandom")
  salt = source~charIn( , 16)~c2x
  source~close
  if salt~length \= 32 then return "This device gave no random numbers; no password was set."
  entries~put(.array~of(salt, self~ROUNDS, self~digest(password, salt, self~ROUNDS)), id)
  stream = .stream~new(file)
  stream~open("write replace")
  do kept over entries~allIndexes~sort
    entry = entries~at(kept)
    stream~lineOut(kept entry[1] entry[2] entry[3])
  end
  stream~close
  return ""

::method digest private
  use strict arg password, salt, rounds
  value = .SHA256~new(salt || ":" || password)~digest
  do rounds - 1
    value = .SHA256~new(salt || ":" || value || ":" || password)~digest
  end
  return value

/* Seconds until this name may try again; 0: now.                             */
::method waitFor
  expose failures
  use strict arg name
  numeric digits 20
  failure = failures~at(name~upper)
  if failure == .nil then return 0
  if failure[1] < self~TRIES then return 0
  left = failure[2] + self~WAIT_SECONDS - time("T")
  if left <= 0 then return 0
  return left

::method bind
  expose entries failures
  use strict arg name, password
  numeric digits 20
  id = name~upper
  entry = entries~at(id)
  if entry == .nil then return .NotNotesBind~new(.false)
  if self~waitFor(id) > 0 then return .NotNotesBind~new(.false)
  if .CryptoUtils~secureEquals(self~digest(password, entry[1], entry[2]), entry[3]) then do
    failures~remove(id)
    return .NotNotesBind~new(.true, id)
  end
  failure = failures~at(id)
  count = 1
  if failure \== .nil then count = failure[1] + 1
  if count > self~TRIES then count = 1             -- the wait is over: count again
  failures~put(.array~of(count, time("T")), id)
  return .NotNotesBind~new(.false)
::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- several texts as one, exactly (the guard passes texts only) --------- */
::class NotNotesPack public
::method of class                   -- an Array of strings -> one string
  use strict arg texts
  packed = .mutableBuffer~new
  do text over texts
    packed~append(text~length, ":", text)
  end
  return packed~string
::method items class                -- and back
  use strict arg packed
  texts = .array~new
  at = 1
  do while at <= packed~length
    colon = packed~pos(":", at)
    if colon = 0 then raise syntax 93.900 array ("not a packed text")
    size = packed~substr(at, colon - at)
    if \size~datatype("W") then raise syntax 93.900 array ("not a packed text")
    if colon + size > packed~length then raise syntax 93.900 array ("a packed text is cut short")
    texts~append(packed~substr(colon + 1, size))
    at = colon + 1 + size
  end
  return texts
::method module_version class
  return "0.1-dev5"
::method module_lastChanged class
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
  return people~at(identity["PRINCIPAL"])

::method viewRows protected
  expose workspace
  use strict arg nodeId, viewIdentity, filter
  rows = .array~new
  do row over workspace~viewRows(nodeId, viewIdentity, filter)
    cells = row~cells~copy
    cells~insert(row~documentId, .nil)
    rows~append(.NotNotesPack~of(cells))
  end
  return .NotNotesPack~of(rows)

::method openDocument protected
  expose workspace
  use strict arg nodeId, documentId, definitionIdentity
  edit = workspace~beginEdit(nodeId, documentId, definitionIdentity)
  parts = .array~of(edit~documentId, edit~definitionIdentity, edit~title, edit~revision, edit~revisionText, edit~approvalName, edit~approvalText)
  do entry over edit~entries
    texts = .array~of(entry~name, entry~label, entry~kind, entry~value)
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
  document = workspace~commitEdit(edit)
  if document == .nil then return .NotNotesPack~of(.array~of("SAME"))
  notNotesLogger()~info(person~id "saved" document~documentId "revision" document~revision "on" nodeId)
  return .NotNotesPack~of(.array~of("SAVED", document~documentId, document~revision))
refused:
  return self~refused(condition("O"), sigl)

::method decide protected
  expose workspace
  use strict arg token, nodeId, documentId, revision, outcome
  signal on syntax name refused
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
  text = why~message
  if text == .nil then text = why~errorText
  notNotesLogger()~warn("refused: rc" why~rc "line" line why~condition text)
  return .NotNotesPack~of(.array~of("REFUSED", text))

::method replicateNode protected
  expose workspace
  use strict arg token, nodeId
  person = self~person(token)
  reports = .array~new
  do report over workspace~replicateAll(nodeId)
    texts = .array~of(report~firstId, report~secondId, report~summary)
    texts~appendAll(report~conflicts)
    reports~append(.NotNotesPack~of(texts))
  end
  notNotesLogger()~info(person~id "replicated" nodeId)
  return .NotNotesPack~of(reports)
::method module_version
  return "0.1-dev5"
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
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

::class NotNotesReplicated public
::method init
  expose firstId secondId summary conflicts
  use strict arg firstId, secondId, summary, conflicts
::attribute firstId get
::attribute secondId get
::attribute summary get
::attribute conflicts get
::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- the desk: what the screens talk to ------------------------------------ */
/* Every call that shows or changes a document goes through the guard.  After */
/* a call, code is OK, or why not: AUTHENTICATION_REQUIRED (not signed in, or */
/* the session is over), ROLE_DEFAULT_DENY, REFUSED (notNotes said no), or    */
/* another code of RFApplication.  reason is the same for a person to read.   */
::class NotNotesDesk public
::method init
  expose workspace auth guard scope people order verifier token code reason
  use strict arg workspace, verifier, sessionSeconds = 3600
  application = workspace~application
  scope = "NOTNOTES." || application~fileKey~upper
  order = application~people
  people = .directory~new
  token = ""
  code = "OK"
  reason = ""
  directory = .IdentityDirectory~new(scope)
  roles = .RFDirectoryRoles~new(directory, scope)
  do role over .array~of("READER", "EDITOR", "APPROVER")
    call mustBe directory~createGroup("GROUP-" || role, "cn=" || role~lower || ",dc=notnotes")
    roles~bindRole(role, "GROUP-" || role)
  end
  do person over order
    people~put(person, person~id)
    call mustBe directory~createPrincipal(person~id, "uid=" || person~id~lower || ",dc=notnotes", "PERSON")
    do role over person~roles
      call mustBe directory~addGroupMember("GROUP-" || role~upper, person~id)
    end
  end
  auth = .RFAuthentication~new(verifier, roles, scope, sessionSeconds)
  service = .NotNotesService~new(workspace, auth, scope, people)
  routes = .RFMethodRegistry~new(scope)
  routes~register("view", service, "VIEWROWS", .array~of("READER"))
  routes~register("open", service, "OPENDOCUMENT", .array~of("READER"))
  routes~register("compare", service, "COMPAREDOCUMENT", .array~of("READER"))
  routes~register("save", service, "SAVEDOCUMENT", .array~of("EDITOR"))
  routes~register("replicate", service, "REPLICATENODE", .array~of("EDITOR"))
  routes~register("decide", service, "DECIDE", .array~of("APPROVER"))
  routes~seal
  guard = .RFApplication~new(auth, routes)
  return
mustBe: procedure
  use strict arg answer
  if \answer~ok then raise syntax 93.900 array ("the directory of people could not be made:" answer~code)
  return

::attribute code get
::attribute reason get

/* ---- names and lists that say nothing of any document: not guarded ------- */
::method title
  expose workspace
  return workspace~application~title
::method people
  expose order
  return order~copy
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
::method definitionIds
  expose workspace
  return workspace~definitionIds
::method composeFor
  expose workspace
  use strict arg viewIdentity
  return workspace~application~composeFor(viewIdentity)

/* ---- signing in and out -------------------------------------------------- */
::method signIn
  expose auth verifier token code reason
  use strict arg id, password
  self~signOut
  given = auth~login(id, password)
  if given == .nil then do
    code = "AUTHENTICATION_REQUIRED"
    reason = "The name or the password is wrong."
    if verifier~hasMethod("WAITFOR") then do
      seconds = verifier~waitFor(id)
      if seconds > 0 then reason = "Too many wrong passwords. Wait" seconds "seconds."
    end
    notNotesLogger()~warn("sign-in refused for" id~upper)
    return .false
  end
  token = given
  code = "OK"
  reason = ""
  notNotesLogger()~info(id~upper "signed in")
  return .true

::method signOut
  expose auth token
  if token == "" then return
  person = self~who
  auth~revoke(token)
  token = ""
  if person \== .nil then notNotesLogger()~info(person~id "signed out")

/* The person signed in, or .nil.                                             */
::method who
  expose auth scope people token
  if token == "" then return .nil
  identity = auth~resolve(token, scope)
  if identity == .nil then return .nil
  return people~at(identity["PRINCIPAL"])

/* For the screen, to leave out what would be refused.  The guard decides.    */
::method may
  expose auth scope token
  use strict arg role
  if token == "" then return .false
  identity = auth~resolve(token, scope)
  if identity == .nil then return .false
  return identity["ROLES"]~hasIndex(role~upper)

::method auditEvents
  expose guard
  return guard~auditEvents

/* ---- the guarded calls ----------------------------------------------------- */
::method ask private
  expose guard token code reason
  use strict arg route, texts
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
  return .nil

::method viewRows
  use strict arg nodeId, viewIdentity, filter = ""
  rows = .array~new
  packed = self~ask("view", .array~of(nodeId, viewIdentity, filter))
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
  do i = 8 to parts~items
    texts = .NotNotesPack~items(parts[i])
    choices = .array~new
    do j = 5 to texts~items by 2
      choices~append(.NotNotesChoice~new(texts[j], texts[j + 1]))
    end
    entries~append(.NotNotesEditEntry~new(texts[1], texts[2], texts[3], texts[4], choices))
  end
  return .NotNotesEdit~new(nodeId, parts[1], parts[2], parts[3], entries, parts[4], parts[5], parts[6], parts[7])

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
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

::requires "RasenFalconAuth.cls"
::requires "IdentityDirectory.cls"
::requires "crypto.cls"
::requires "NotNotesFrontEnd.cls"
