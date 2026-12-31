/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Fable 5.2); 0.1-dev2: Claude (Sonnet 5.6).                       */
/*----------------------------------------------------------------------------*/
/* NotNotesFrontEnd.cls: what a notNotes screen needs, with no screen in it.  */
/* A workspace holds the nodes of one notNotes application, keeps each node's */
/* documents in a file, and gives views, forms, edits and replication to      */
/* whatever shows them.  NotNotesDialogs.cls shows them with ooDialog.        */
/* notNotes itself (AlchemyNotNotes.cls) is used as it is and not changed.    */

/* ---- one field on a form: the document's field name and the words shown -- */
::class NotNotesFormField public
::method init
  expose name label
  use strict arg newName, newLabel = ""
  name = newName~string~upper
  label = newLabel~string
  if label = "" then label = newName~string
::attribute name get
::attribute label get
::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- a form: the fields of one document definition, in the order shown --- */
/* notNotes keeps a definition's fields in a Directory, which has no order,   */
/* so the order a person sees is kept here, as a Notes form keeps it.         */
::class NotNotesForm public
::method init
  expose definitionIdentity title fields
  use strict arg newDefinitionIdentity, newTitle = ""
  definitionIdentity = newDefinitionIdentity~string
  title = newTitle~string
  if title = "" then title = definitionIdentity
  fields = .array~new
::attribute definitionIdentity get
::attribute title get
::method field
  expose fields
  use strict arg name, label = ""
  fields~append(.NotNotesFormField~new(name, label))
  return self
::method fields
  expose fields
  return fields~copy
::method hasField
  expose fields
  use strict arg name
  wanted = name~string~upper
  do formField over fields
    if formField~name == wanted then return .true
  end
  return .false
::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- one person an application knows ------------------------------------- */
::class NotNotesPerson public
::method init
  expose id name roles
  use strict arg id, name, roles          -- roles: an Array of READER, EDITOR, APPROVER
  id = id~upper
::attribute id get
::attribute name get
::attribute roles get
::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- what an application gives a workspace; subclass it for a new one ---- */
::class NotNotesApplication public
::method definition abstract        -- a sealed .ApplicationDefinition
::method title
  return self~definition~name
::method fileKey                    -- names this application's files in the data folder
  return self~title~changeStr(" ", "")
::method readsUnnamedFiles          -- .true: also read NODE.notnotes.json, the name used up to 0.1-dev3
  return .false
::method nodeIds                    -- the nodes of the workspace, in the order shown
  return .array~of("PHONE", "OFFICE")
::method forms                      -- an Array of .NotNotesForm; a definition without one gets its fields by name
  return .array~new
::method composeFor                 -- the definition identity that New makes in this view; "" asks the person
  use strict arg viewIdentity
  return ""
::method approvalFor                -- the name of the approval this definition's documents ask for; "" none
  use strict arg definitionIdentity
  return ""
::method people                     -- who may sign in, and as what (READER, EDITOR, APPROVER)
  return .array~of(.NotNotesPerson~new("FIELD", "Field engineer", .array~of("READER", "EDITOR")), -
                   .NotNotesPerson~new("MANAGER", "Manager", .array~of("READER", "EDITOR", "APPROVER")), -
                   .NotNotesPerson~new("AUDITOR", "Auditor", .array~of("READER")))
::method seed                       -- the first documents, made once when no node has a file yet
  use strict arg workspace
  return self
::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- one row of a view, as texts ----------------------------------------- */
::class NotNotesRow public
::method init
  expose documentId cells
  use strict arg documentId, cells
::attribute documentId get
::attribute cells get
::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- one document a reference field may point at ------------------------- */
::class NotNotesChoice public
::method init
  expose documentId label
  use strict arg documentId, label
::attribute documentId get
::attribute label get
::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- one field of a document while a person edits it --------------------- */
/* kind TEXT: value is the text.  kind REFERENCE: value is the documentId     */
/* chosen from choices, "" for none.  kind FIXED: value is shown, not changed.*/
::class NotNotesEditEntry public
::method init
  expose name label kind value original choices
  use strict arg name, label, kind, value, choices = (.array~new)
  original = value
::attribute name get
::attribute label get
::attribute kind get
::attribute choices get
::attribute value unguarded
::method changed
  expose value original
  return value \== original
::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- one field of a document on two nodes, side by side ------------------ */
::class NotNotesComparison public
::method init
  expose label firstText secondText
  use strict arg label, firstText, secondText
::attribute label get
::attribute firstText get
::attribute secondText get
::method differs
  expose firstText secondText
  return firstText \== secondText
::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- a document being edited: nothing reaches notNotes until commitEdit -- */
::class NotNotesEdit public
::method init
  expose nodeId documentId definitionIdentity title entries revision revisionText approvalName approvalText
  use strict arg nodeId, documentId, definitionIdentity, title, entries, revision, revisionText, approvalName = "", approvalText = ""
::attribute approvalName get        -- "" when no approval is asked for
::attribute approvalText get
::attribute revision get            -- the revision it was read at; 0 for a new document
::attribute nodeId get
::attribute documentId get
::attribute definitionIdentity get
::attribute title get
::attribute entries get
::attribute revisionText get
::method isNew
  expose documentId
  return documentId == ""
::method entry
  expose entries
  use strict arg name
  wanted = name~string~upper
  do entry over entries
    if entry~name == wanted then return entry
  end
  return .nil
::method anyChanged
  expose entries
  do entry over entries
    if entry~changed then return .true
  end
  return .false
::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- what one replication between two nodes did -------------------------- */
::class NotNotesReplicationReport public
::method init
  expose firstId secondId counts conflicts statuses
  use strict arg firstId, secondId
  statuses = .array~of("CREATED", "UPDATED", "UNCHANGED", "STALE", "CONFLICT", "REJECTED", "NOT_FOUND")
  counts = .directory~new
  conflicts = .array~new
::attribute firstId get
::attribute secondId get
::attribute conflicts get
::method record                     -- one direction: the sender's document ids and the batch result
  expose counts conflicts statuses
  use strict arg direction, documentIds, batch
  do status over statuses
    counts~put(batch~count(status), direction status)
  end
  do documentId over documentIds
    result = batch~result(documentId)
    if result == .nil then iterate
    if result~status == "CONFLICT" then do
      if \conflicts~hasItem(documentId) then conflicts~append(documentId)
    end
  end
  return self
::method count
  expose counts
  use strict arg direction, status
  number = counts~at(direction status)
  if number == .nil then return 0
  return number
::method total                      -- both directions together
  use strict arg status
  return self~count("OUT", status) + self~count("BACK", status)
::method summary
  expose firstId secondId statuses conflicts
  text = firstId "<->" secondId || ":"
  said = 0
  do status over statuses
    number = self~total(status)
    if status == "CONFLICT" then number = conflicts~items
    if number = 0 then iterate
    text = text number status~lower || ","
    said += 1
  end
  if said = 0 then return text "nothing to replicate"
  return text~strip("T", ",")
::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

/* ---- the workspace -------------------------------------------------------- */
::class NotNotesWorkspace public
::method init
  expose application dataDirectory nodes nodeOrder forms
  use strict arg application, dataDirectory = "."
  nodes = .directory~new
  nodeOrder = .array~new
  forms = .directory~new
  do form over application~forms
    forms~put(form, form~definitionIdentity)
  end

::attribute application get

/* Where the documents are kept: the argument; else the environment variable  */
/* NOTNOTES_DATA; else, on Android, notNotes-data in the app's files folder,  */
/* which installing an .rxa again does not delete; else the current folder.   */
::method dataDirectoryFor class
  use strict arg argument = ""
  if argument~strip \== "" then return argument
  fromEnvironment = value("NOTNOTES_DATA", , "ENVIRONMENT")
  if fromEnvironment~strip \== "" then return fromEnvironment
  filesDirectory = self~androidFilesDirectory
  if filesDirectory == "" then return "."
  kept = filesDirectory || "/notNotes-data"
  call SysMkDir kept
  if SysIsFileDirectory(kept) then return kept
  return "."

/* "" where there is no android.cls or no device behind it.                   */
::method androidFilesDirectory private class
  signal on syntax name notAndroid
  android = .local~at("ALCHEMY.ANDROID")
  if android == .nil then do
    loaded = .context~package~loadPackage("android.cls")
    android = loaded~publicClasses~at("ANDROID")
  end
  if android == .nil then return ""
  return android~value("filesDir")~string
notAndroid:
  return ""

/* Make the nodes, install the application on each, read each node's file.   */
/* Answers how many nodes had a file; none means the application's seed ran.  */
::method open
  expose application nodes nodeOrder
  loaded = 0
  do nodeId over application~nodeIds
    node = .AlchemyNotNotesNode~new(nodeId)
    application~definition~install(node)
    nodes~put(node, nodeId)
    nodeOrder~append(nodeId)
    if self~loadState(nodeId) then loaded += 1
  end
  if loaded = 0 then do
    application~seed(self)
    do nodeId over nodeOrder
      self~saveState(nodeId)
    end
  end
  return loaded

::method nodeIds
  expose nodeOrder
  return nodeOrder~copy

::method node
  expose nodes
  use strict arg nodeId
  node = nodes~at(nodeId)
  if node == .nil then raise syntax 93.900 array ("no such notNotes node:" nodeId)
  return node

::method stateFile
  expose application dataDirectory
  use strict arg nodeId
  return dataDirectory || "/" || application~fileKey || "." || nodeId || ".notnotes.json"

/* Read one node's documents from its file.  .false: no file, or not readable.*/
::method loadState
  expose application dataDirectory
  use strict arg nodeId
  file = self~stateFile(nodeId)
  stream = .stream~new(file)
  if stream~query("exists") == "" then do
    if \application~readsUnnamedFiles then return .false
    file = dataDirectory || "/" || nodeId || ".notnotes.json"
    stream = .stream~new(file)
    if stream~query("exists") == "" then return .false
    notNotesLogger()~info("reading the documents an earlier version kept in" file)
  end
  stream~open("read")
  text = stream~charIn(1, stream~chars)
  stream~close
  if text~strip == "" then return .false
  signal on syntax name stateUnreadable
  state = .json~new~fromJSON(text)
  self~node(nodeId)~rtoImportState(state)
  return .true
stateUnreadable:
  notNotesLogger()~warn("the file" file "could not be read as a notNotes state: rc" rc "line" sigl condition("C") condition("D"))
  keep = .stream~new(file || ".unreadable")
  keep~open("write replace")
  keep~charOut(text)
  keep~close
  notNotesLogger()~warn("its text is kept in" file || ".unreadable")
  return .false

/* Write one node's documents to its file (notNotes' own replayable state).   */
::method saveState
  use strict arg nodeId
  file = self~stateFile(nodeId)
  text = .json~new~toJSON(self~node(nodeId)~rtoExportState)
  stream = .stream~new(file)
  stream~open("write replace")
  stream~charOut(text)
  stream~close
  return file

/* ---- views ---------------------------------------------------------------- */
::method viewIds
  use strict arg nodeId
  return self~node(nodeId)~viewDefinitionIds~sort

::method viewColumns
  use strict arg nodeId, viewIdentity
  names = .array~new
  definition = self~node(nodeId)~viewDefinition(viewIdentity)
  if definition == .nil then return names
  do column over definition~columnDefinitions
    names~append(column~name)
  end
  return names

::method viewRows
  use strict arg nodeId, viewIdentity, filter = ""
  wanted = filter~string~strip
  rows = .array~new
  names = self~viewColumns(nodeId, viewIdentity)
  do viewRow over self~node(nodeId)~view(viewIdentity)
    cells = .array~new
    do name over names
      cells~append(self~displayText(viewRow~value(name)))
    end
    if wanted \== "" then do
      found = .false
      do cell over cells
        if cell~caselessPos(wanted) > 0 then found = .true
      end
      if \found then iterate
    end
    rows~append(.NotNotesRow~new(viewRow~documentId, cells))
  end
  return rows

/* A value as a person reads it: a referenced document by its first field.    */
::method displayText
  use strict arg value
  if value == .nil then return ""
  if value~isA(.String) then return value
  if value~isA(.AlchemyNotNotesDocument) then return self~documentLabel(value)
  if value~isA(.AlchemyNotNotesExternalDocumentLink) then return value~displayName
  return value~string

::method documentLabel
  use strict arg document
  form = self~formForDocument(document)
  do formField over form~fields
    text = self~displayText(document~field(formField~name))
    if text \== "" then return text
  end
  return document~documentId

/* ---- forms ---------------------------------------------------------------- */
::method definitionIds
  expose nodeOrder
  if nodeOrder~items = 0 then return .array~new
  return self~node(nodeOrder[1])~documentDefinitionIds~sort

/* The declared form with any fields it leaves out added, or one by name.     */
::method formFor
  expose forms nodeOrder
  use strict arg definitionIdentity
  declared = forms~at(definitionIdentity)
  title = definitionIdentity
  if declared \== .nil then title = declared~title
  form = .NotNotesForm~new(definitionIdentity, title)
  if declared \== .nil then do formField over declared~fields
    form~field(formField~name, formField~label)
  end
  definition = .nil
  if nodeOrder~items > 0 then definition = self~node(nodeOrder[1])~documentDefinition(definitionIdentity)
  if definition \== .nil then do name over definition~fieldNames~sort
    if \form~hasField(name) then form~field(name)
  end
  return form

::method formForDocument
  use strict arg document
  form = self~formFor(document~definitionIdentity)
  do name over document~fieldNames~sort
    if name == "APPROVALS" then iterate
    if name == "REFERRALS" then iterate
    if \form~hasField(name) then form~field(name)
  end
  return form

/* ---- editing -------------------------------------------------------------- */
/* An edit of a stored document, or of a new one of a definition ("" id).     */
::method beginEdit
  use strict arg nodeId, documentId, definitionIdentity = ""
  node = self~node(nodeId)
  document = .nil
  if documentId \== "" then do
    document = node~document(documentId)
    if document == .nil then raise syntax 93.900 array ("no such document on" nodeId || ":" documentId)
    definitionIdentity = document~definitionIdentity
    form = self~formForDocument(document)
    revision = document~revision
    revisionText = documentId "revision" document~revision "by" document~lastWriterNode
  end
  else do
    if node~documentDefinition(definitionIdentity) == .nil then raise syntax 93.900 array ("no such document definition:" definitionIdentity)
    form = self~formFor(definitionIdentity)
    revision = 0
    revisionText = "new on" nodeId
  end
  definition = node~documentDefinition(definitionIdentity)
  entries = .array~new
  do formField over form~fields
    entries~append(self~editEntry(node, document, definition, formField))
  end
  approvalName = ""
  approvalText = ""
  if document \== .nil then do
    approvalName = self~application~approvalFor(definitionIdentity)
    if approvalName \== "" then approvalText = self~approvalText(document, approvalName)
  end
  return .NotNotesEdit~new(nodeId, documentId, definitionIdentity, form~title, entries, revision, revisionText, approvalName, approvalText)

/* What the document says of one approval: the latest decision, who made it  */
/* and at which revision.  Decisions are notNotes' own referral decisions,    */
/* which name the person.  An approval made up to 0.1-dev4 names nobody.      */
::method approvalText
  use strict arg document, approvalName
  latest = .nil
  given = 0
  do item over document~Referrals~snapshotItems
    if item~decision == .nil then iterate
    parse value item~decision~note with "revision" number .
    if \number~datatype("W") then iterate
    if number > given then do
      given = number
      latest = item~decision
    end
  end
  if latest \== .nil then text = approvalName "approval:" latest~outcome~lower "by" latest~actorIdentity "at revision" given
  else do
    old = document~Approvals~item(approvalName)
    if old == .nil then return approvalName "approval: not yet given"
    word = "rejected"
    if old~passed then word = "approved"
    text = approvalName "approval:" word "by nobody named"
    given = old~evidence
    if given == .nil then return text
    text = text "at revision" given
  end
  if document~revision > given then text = text || ", changed since"
  return text

/* Record a person's decision: a referral to them, decided by them as the     */
/* node's current user, in one new revision.                                  */
::method decide
  use strict arg nodeId, documentId, outcome, personId, personName
  node = self~node(nodeId)
  document = node~document(documentId)
  if document == .nil then raise syntax 93.900 array ("no such document on" nodeId || ":" documentId)
  approvalName = self~application~approvalFor(document~definitionIdentity)
  if approvalName == "" then raise syntax 93.900 array ("this document asks for no approval")
  if \.array~of("APPROVED", "REJECTED")~hasItem(outcome) then raise syntax 93.900 array ("a decision is APPROVED or REJECTED")
  person = .UserIdentity~new(personId, personName)
  document~refer(person, approvalName "approval")
  node~setCurrentUser(person)
  node~decideReferral(document, outcome, "revision" document~revision + 1)
  node~setCurrentUser(.nil)
  self~saveState(nodeId)
  return document

/* The fields of one document as two nodes hold it.  Read only.               */
::method compareDocument
  use strict arg documentId, firstId, secondId
  first = self~node(firstId)~document(documentId)
  second = self~node(secondId)~document(documentId)
  if first == .nil | second == .nil then raise syntax 93.900 array ("the document is not on both nodes:" documentId)
  form = self~formForDocument(first)
  do name over second~fieldNames~sort
    if name == "APPROVALS" then iterate
    if name == "REFERRALS" then iterate
    if \form~hasField(name) then form~field(name)
  end
  compared = .array~new
  do formField over form~fields
    compared~append(.NotNotesComparison~new(formField~label, self~fieldText(first, formField~name), self~fieldText(second, formField~name)))
  end
  approvalName = self~application~approvalFor(first~definitionIdentity)
  if approvalName \== "" then compared~append(.NotNotesComparison~new("Approval", self~approvalText(first, approvalName), self~approvalText(second, approvalName)))
  return compared

::method fieldText private
  use strict arg document, name
  target = document~relatedDocument(name)
  if target \== .nil then return self~documentLabel(target)
  return self~displayText(document~field(name))

::method editEntry private
  use strict arg node, document, definition, formField
  name = formField~name
  source = .nil
  if definition \== .nil then do
    fieldDefinition = definition~fieldDefinition(name)
    if fieldDefinition \== .nil then source = fieldDefinition~source
  end
  isReference = .false
  if source \== .nil then isReference = source~isA(.AlchemyNotNotesFromReference)
  if isReference then do
    /* notNotes can add a named link and cannot take one away, so a reference
       already made is shown and left alone */
    if document \== .nil then do
      target = document~relatedDocument(name)
      if target \== .nil then return .NotNotesEditEntry~new(name, formField~label, "FIXED", self~documentLabel(target))
    end
    choices = .array~new
    do reference over source~references(node)
      choices~append(.NotNotesChoice~new(reference~documentId, self~documentLabel(reference~resolve(node))))
    end
    return .NotNotesEditEntry~new(name, formField~label, "REFERENCE", "", choices)
  end
  value = .nil
  if document \== .nil then value = document~field(name)
  if value == .nil then return .NotNotesEditEntry~new(name, formField~label, "TEXT", "")
  if value~isA(.String) then return .NotNotesEditEntry~new(name, formField~label, "TEXT", value)
  return .NotNotesEditEntry~new(name, formField~label, "FIXED", self~displayText(value))

/* Put an edit into notNotes: a new revision, saved to the node's file.       */
/* Answers the document, or .nil when nothing was changed (no new revision).  */
::method commitEdit
  use strict arg edit
  if \edit~anyChanged then if \edit~isNew then return .nil
  node = self~node(edit~nodeId)
  if edit~isNew then document = node~compose(edit~definitionIdentity)
  else document = node~document(edit~documentId)
  do entry over edit~entries
    if \entry~changed then iterate
    if entry~kind == "TEXT" then document~putField(entry~name, entry~value)
    if entry~kind == "REFERENCE" & entry~value \== "" then do
      reference = .nil
      do candidate over node~documentDefinition(edit~definitionIdentity)~fieldDefinition(entry~name)~source~references(node)
        if candidate~documentId == entry~value then reference = candidate
      end
      if reference == .nil then raise syntax 93.900 array ("no such document to point at:" entry~value)
      document~setReferenceField(entry~name, reference)
    end
  end
  node~save(document)
  self~saveState(edit~nodeId)
  return document

/* ---- replication ---------------------------------------------------------- */
/* Both ways between two nodes; both nodes' files are written afterwards.     */
::method replicate
  use strict arg firstId, secondId
  first = self~node(firstId)
  second = self~node(secondId)
  report = .NotNotesReplicationReport~new(firstId, secondId)
  connection = first~connect(second)
  outIds = first~documentIds
  report~record("OUT", outIds, connection~replicate)
  backIds = second~documentIds
  report~record("BACK", backIds, connection~reverse~replicate)
  self~saveState(firstId)
  self~saveState(secondId)
  return report

/* One node with every other node, in the workspace's order.                  */
::method replicateAll
  expose nodeOrder
  use strict arg nodeId
  reports = .array~new
  do otherId over nodeOrder
    if otherId == nodeId then iterate
    reports~append(self~replicate(nodeId, otherId))
  end
  return reports

::method module_version
  return "0.1-dev5"
::method module_lastChanged
  return "2026-12-31"

::requires "AlchemyNotNotes.cls"
::requires "json.cls"
::requires "NotNotesLog.cls"
