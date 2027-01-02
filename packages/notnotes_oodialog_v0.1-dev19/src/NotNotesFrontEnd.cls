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

/* ---- one row of a view, as texts ----------------------------------------- */
::class NotNotesRow public
::method init
  expose documentId cells
  use strict arg documentId, cells
::attribute documentId get
::attribute cells get
::method module_version
  return "0.1-dev19"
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
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- one field of a document while a person edits it --------------------- */
/* TEXT LONG NUMBER DATE: value is the text typed (a date as 2026-12-31).      */
/* CHOICE YESNO: value is one of choices, "" for none.  REFERENCE: value is   */
/* the documentId chosen from choices.  FIXED COMPUTED: shown, not changed.   */
::class NotNotesEditEntry public
::method init
  expose name label kind value original choices required
  use strict arg name, label, kind, value, choices = (.array~new), required = .false
  original = value
::attribute name get
::attribute label get
::attribute kind get
::attribute required get
::attribute choices get
::attribute original get
::attribute value unguarded
::method shown                       -- for a person: of a file, its name
  expose kind value
  if kind \== "FILE" | value == "" then return value
  return .NotNotesPack~items(value)[2]
::method shownBefore
  expose original
  if original == "" then return ""
  return .NotNotesPack~items(original)[2]
::method changed
  expose value original
  return value \== original
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- a file for a field of the type FILE ----------------------------------- */
/* The value of such an entry is packed: the id of what the field has, and    */
/* its name; for a file just chosen "", its name and its bytes.               */
::class NotNotesAttachment public
::method most class                  -- bytes; less where hashing is slow (a web page)
  if .NotNotesKeys~best~isStrong then return 4194304
  return 51200
::method size class
  use strict arg bytes
  if bytes < 1024 then return bytes "bytes"
  if bytes < 1048576 then return (bytes / 1024)~format( , 0)~strip "KB"
  return (bytes / 1048576)~format( , 1)~strip "MB"
/* The value for a file on this device; else, after a blank, why not.         */
::method read class
  use strict arg file
  signal on notReady name unreadable
  stream = .stream~new(file)
  if stream~query("exists") == "" then return " There is no such file."
  size = stream~query("size")
  if \size~datatype("W") then return " This file could not be read."
  if size = 0 then return " This file is empty."
  if size > self~most then return " This file has" self~size(size) || "; the most for one file is" self~size(self~most) "here."
  stream~open("read")
  bytes = stream~charIn(1, size)
  stream~close
  return .NotNotesPack~of(.array~of("", self~nameOf(file), bytes))
unreadable:
  return " This file could not be read."
::method nameOf class
  use strict arg file
  name = file~translate("/", "\")
  name = name~substr(name~lastPos("/") + 1)~translate(" ", xrange("00"x, "1f"x))~strip
  if name == "" then return "file"
  return name~left(min(120, name~length))
/* Kinds that are looked at: only these are handed to the system to open.  A  */
/* program that another device attached is never started from here.            */
::method opens class
  use strict arg name
  return "jpg jpeg png gif webp pdf txt log md csv docx xlsx pptx odt ods odp"~wordPos(name~substr(name~lastPos(".") + 1)~lower) > 0
/* Is this what "read" makes?  Asked where a document is saved: another id    */
/* than the field had would point at the file of another document.            */
::method wrong class
  use strict arg entry
  signal on syntax name notOne
  given = .NotNotesPack~items(entry~value)
  if given~items \= 3 | given[1] \== "" then return entry~label "must be a file chosen here."
  if given[3]~length > self~most then return entry~label "has more than" self~size(self~most) || "."
  if self~nameOf(given[2]) \== given[2] then return entry~label "has a name that cannot be used."
  return ""
notOne:
  return entry~label "must be a file chosen here."
::method mediaType class
  use strict arg name
  select case name~substr(name~lastPos(".") + 1)~lower
    when "jpg", "jpeg" then return "image/jpeg"
    when "png" then return "image/png"
    when "gif" then return "image/gif"
    when "webp" then return "image/webp"
    when "pdf" then return "application/pdf"
    when "txt", "log", "md" then return "text/plain"
    when "csv" then return "text/csv"
    otherwise return "application/octet-stream"
  end
::method module_version class
  return "0.1-dev19"
::method module_lastChanged class
  return "2027-01-01"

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
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- a document being edited: nothing reaches notNotes until commitEdit -- */
::class NotNotesEdit public
::method init
  expose nodeId documentId definitionIdentity title entries revision revisionText approvalName approvalText approvalOpen
  use strict arg nodeId, documentId, definitionIdentity, title, entries, revision, revisionText, approvalName = "", approvalText = "", approvalOpen = .false
::attribute approvalName get        -- "" when no approval is asked for
::attribute approvalText get
::attribute approvalOpen get        -- .true: the document waits for a decision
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
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- one document after another of the same kind --------------------------- */
/* What Save, next begins the next one with: where it belongs, and its name   */
/* counted on.  DB1/04 is followed by DB1/05.  A test that is named like the  */
/* circuit it is of goes on to the next circuit.  Nothing that somebody read, */
/* chose or measured is carried over: a rating left standing from the last    */
/* breaker would make a wrong limit that looks right.                         */
::class NotNotesSeries public
::method next class                  -- .false: there is no next one
  use strict arg before, after
  name = .nil
  do entry over before~entries
    if entry~kind \== "TEXT" then iterate
    name = entry
    leave
  end
  named = ""
  if name \== .nil then named = name~value~strip
  counted = self~countOn(named)
  do entry over before~entries
    if entry~kind \== "REFERENCE" | entry~value == "" then iterate
    fresh = after~entry(entry~name)
    if fresh == .nil then iterate
    place = 0
    do i = 1 to fresh~choices~items
      if fresh~choices[i]~documentId == entry~value then place = i
    end
    if place = 0 then iterate
    if named \== "" & fresh~choices[place]~label == named then do
      following = self~after(fresh~choices, named)
      if following == .nil then return .false
      fresh~value = following~documentId
      counted = following~label
    end
    else fresh~value = entry~value
  end
  if name \== .nil then after~entry(name~name)~value = counted
  return .true
/* By their names and not by when they were made; DB1/10 is not followed by   */
/* the first of another board.                                                */
::method after private class
  use strict arg choices, label
  found = .nil
  do choice over choices
    if choice~label~compareTo(label) <= 0 then iterate
    if choice~label~strip("T", "0123456789") \== label~strip("T", "0123456789") then iterate
    if found \== .nil then if choice~label~compareTo(found~label) >= 0 then iterate
    found = choice
  end
  return found
::method countOn class               -- "" when it does not end in a number
  use strict arg text
  digits = ""
  do i = text~length to 1 by -1 while text~subChar(i)~datatype("W") & digits~length < 9
    digits = text~subChar(i) || digits
  end
  if digits == "" then return ""
  return text~left(text~length - digits~length) || (digits + 1)~right(max(digits~length, (digits + 1)~length), "0")
::method module_version class
  return "0.1-dev19"
::method module_lastChanged class
  return "2027-01-02"

/* ---- what one replication between two nodes did -------------------------- */
::class NotNotesReplicationReport public
::method init
  expose firstId secondId counts conflicts statuses remark
  use strict arg firstId, secondId
  remark = ""
  statuses = .array~of("CREATED", "UPDATED", "UNCHANGED", "STALE", "CONFLICT", "REJECTED", "NOT_FOUND")
  counts = .directory~new
  conflicts = .array~new
::attribute firstId get
::attribute secondId get
::attribute conflicts get
::attribute remark                  -- what a server did not take, and why; or ""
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
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the text of a field, for the rules: of a stored document ------------ */
::class NotNotesDocumentReader public
::method init
  expose document
  use strict arg document
::method read
  expose document
  use strict arg steps
  at = document
  do i = 1 to steps~items
    if at == .nil then return ""
    if i < steps~items then at = at~relatedDocument(steps[i])
    else do
      value = at~field(steps[i])
      if value == .nil then do
        if at~relatedDocument(steps[i]) \== .nil then return "linked"
        return ""
      end
      return value~string
    end
  end
  return ""
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- and of a document as a person is typing it -------------------------- */
::class NotNotesEditReader public
::method init
  expose node document edit
  use strict arg node, edit
  document = .nil
  if \edit~isNew then document = node~document(edit~documentId)
::method read
  expose node document edit
  use strict arg steps
  entry = edit~entry(steps[1])
  if entry == .nil then do
    if document == .nil then return ""
    return .NotNotesDocumentReader~new(document)~read(steps)
  end
  if steps~items = 1 then return entry~value
  target = .nil
  if entry~kind == "REFERENCE" & entry~value \== "" then target = node~document(entry~value)
  if entry~kind == "FIXED" & document \== .nil then target = document~relatedDocument(steps[1])
  if target == .nil then return ""
  return .NotNotesDocumentReader~new(target)~read(steps~section(2))
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the workspace -------------------------------------------------------- */
::class NotNotesWorkspace public
::method init
  expose application dataDirectory nodes nodeOrder forms journal device
  use strict arg application, dataDirectory = "."
  nodes = .directory~new
  nodeOrder = .array~new
  journal = .NotNotesJournal~new(dataDirectory || "/" || application~fileKey || ".journal")
  self~readDevice
  self~takeForms

::method readDevice                  -- again after a join has written it
  expose application dataDirectory device
  device = .NotNotesDevice~new(dataDirectory || "/" || application~fileKey || ".device", application~nodeIds)

::attribute device
::attribute application get
::attribute dataDirectory get
::attribute journal get
::constant WAITING  "Waiting for approval"
::constant REFERRED "Referred to me"

::method takeForms private
  expose application forms
  forms = .directory~new
  do form over application~forms
    forms~put(form, form~definitionIdentity)
  end

/* Take a changed design: check it, keep it in its file, and make the nodes   */
/* again with it and with the documents they hold.  Answers what is wrong, as */
/* sentences; nothing was done unless the Array is empty.                     */
::method applyDesign
  expose application nodes nodeOrder
  use strict arg design, person = "", revision = 0        -- revision: of a design that came with a copy
  old = application~design
  if old == .nil then return .array~of("This application is not made from a design.")
  found = design~problems
  if design~fileKey \== old~fileKey then found~append("The application's name names its files, so it cannot be changed here.")
  do form over old~forms
    if design~form(form~name) \== .nil then iterate
    count = 0
    do nodeId over nodeOrder
      count += self~node(nodeId)~documents(.Document~type(form~name))~items
    end
    if count > 0 then found~append("The form" form~name "still has documents (" || count || "), so it cannot be taken out.")
  end
  if found~items > 0 then return found
  if revision = 0 then revision = old~revision + 1
  design~revision = revision
  made = .NotNotesDesignedApplication~new(design)
  states = .directory~new
  do nodeId over nodeOrder
    self~saveState(nodeId)
    states~put(self~node(nodeId)~rtoExportState, nodeId)
  end
  do nodeId over nodeOrder
    node = .AlchemyNotNotesNode~new(nodeId)
    made~definition~install(node)
    node~rtoImportState(states~at(nodeId))
    nodes~put(node, nodeId)
  end
  application = made
  self~takeForms
  self~saveDesign
  self~note(person, "DESIGNED", "", "", design~revision, self~designChanges(old, design))
  return found

::method designFile
  expose application dataDirectory
  return dataDirectory || "/" || application~fileKey || ".design.json"
::method saveDesign
  expose application
  if application~design == .nil then return ""
  file = self~designFile
  stream = .stream~new(file)
  stream~open("write replace")
  stream~charOut(application~design~toText)
  stream~close
  return file

/* What differs between two designs, for the journal.                         */
::method designChanges private
  use strict arg old, design
  said = .array~new
  do kind over .array~of("form", "view", "rule")
    before = self~designParts(old, kind)
    after = self~designParts(design, kind)
    do name over after~allIndexes~sort
      if \before~hasIndex(name) then said~append(kind name "added")
      else if before[name] \== after[name] then said~append(kind name "changed")
    end
    do name over before~allIndexes~sort
      if \after~hasIndex(name) then said~append(kind name "taken out")
    end
  end
  return said
::method designParts private
  use strict arg design, kind
  parts = .directory~new
  select case kind
    when "form" then do form over design~forms
      text = form~approval
      do field over form~fields
        text = text || "|" || field~name || ":" || field~label || ":" || field~type || ":" || field~required || ":" || field~choices~makeString("L", ",") || ":" || field~target
      end
      parts[form~name] = text
    end
    when "view" then do view over design~views
      text = view~form view~sortPath view~descending
      do column over view~columns
        text = text || "|" || column[1] || ":" || column[2]
      end
      parts[view~name] = text
    end
    otherwise do rule over design~rules
      parts[rule~id] = rule~form rule~kind rule~target rule~source rule~message
    end
  end
  return parts

/* One line in the journal.                                                    */
::method note
  expose journal
  use strict arg person, action, nodeId = "", documentId = "", revision = "", details = (.array~new)
  if person == "" then person = "notNotes"
  return journal~add(person, action, nodeId, documentId, revision, details)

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
  filesDirectory = android~value("filesDir")~string
  /* the screens ask for both; the native display loads android.cls itself    */
  .local["NOTNOTES.ANDROID"] = android
  .local["NOTNOTES.PHONE"] = .true
  return filesDirectory
notAndroid:
  return ""

/* Make the nodes, install the application on each, read each node's file.   */
/* Answers how many nodes had a file; none means the application's seed ran.  */
::method open
  expose application nodes nodeOrder device
  loaded = 0
  if \device~canShare then if \device~start then notNotesLogger()~warn("no random numbers here, so this application cannot be shared.")
  do nodeId over device~nodes
    node = .AlchemyNotNotesNode~new(nodeId)
    application~definition~install(node)
    nodes~put(node, nodeId)
    nodeOrder~append(nodeId)
    if self~loadState(nodeId) then loaded += 1
  end
  if loaded = 0 then do
    application~seed(self)
    self~saveDesign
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
  /* it ended between the two renames of saveState                            */
  if \SysIsFile(file) then if SysIsFile(file || ".new") then do
    notNotesLogger()~warn("finishing a save that was broken off:" file)
    call SysFileMove file || ".new", file
  end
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
  self~fillFiles(state)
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
  expose dataDirectory unsentCount
  use strict arg nodeId
  if \var("UNSENTCOUNT") then unsentCount = .directory~new
  unsentCount~remove(nodeId)
  file = self~stateFile(nodeId)
  state = self~node(nodeId)~rtoExportState
  loose = self~putFilesApart(state)
  text = .json~new~toJSON(state)
  /* written beside it and then renamed: a battery that ends in the middle    */
  /* costs this save and not the documents                                    */
  stream = .stream~new(file || ".new")
  stream~open("write replace")
  stream~charOut(text)
  if stream~close \== "READY:" then raise syntax 93.900 array ("The documents could not be written. Is there room on this device?")
  if SysIsFile(file) then do
    call SysFileDelete file || ".old"
    call SysFileMove file, file || ".old"
  end
  if SysFileMove(file || ".new", file) \= 0 then raise syntax 93.900 array ("The documents could not be written to" file)
  call SysFileDelete file || ".old"
  do externalId over loose
    call SysFileDelete self~contentFile(externalId)
  end
  return file

/* ---- attached files -------------------------------------------------------- */
/* notNotes' external documents.  Their bytes never change, so each is kept   */
/* once in a file of its own in the folder APPLICATION.files, and the node's  */
/* file, which is written at every save, stays small.                         */
::method contentFile private
  expose application dataDirectory
  use strict arg externalId
  return dataDirectory || "/" || application~fileKey || ".files/" || externalId~translate("-", "/")

/* The bytes go out of the state into their files.  A file that no document   */
/* has any more leaves the state; answers those no node here has: they are    */
/* deleted, so a file that was taken out is not kept or given to anybody.     */
::method putFilesApart private
  expose application dataDirectory nodes
  use strict arg state
  pointed = .NotNotesCopy~pointedAt(state)
  kept = .array~new
  loose = .array~new
  do external over state["externals"]
    externalId = external["externalId"]
    if \pointed~hasIndex(externalId) then do
      elsewhere = .false
      do other over nodes~allItems
        if other~nodeId \== state["nodeId"] then if self~hasLinkTo(other, externalId) then elsewhere = .true
      end
      if \elsewhere then loose~append(externalId)
      iterate
    end
    kept~append(external)
    if external["contentHex"] == .nil then iterate
    file = self~contentFile(externalId)
    if stream(file, "c", "query exists") == "" then do
      call SysMkDir dataDirectory || "/" || application~fileKey || ".files"
      stream = .stream~new(file)
      stream~open("write replace")
      stream~charOut(external["contentHex"]~x2c)
      stream~close
    end
    external["contentHex"] = .nil
  end
  state["externals"] = kept
  return loose
::method hasLinkTo private
  use strict arg node, externalId
  do documentId over node~documentIds
    do link over node~document(documentId)~externalDocumentLinks
      if link~externalId == externalId then return .true
    end
  end
  return .false

/* And back, when a node's file is read.                                      */
::method fillFiles private
  use strict arg state
  if state["externals"] == .nil then return
  do external over state["externals"]
    if external["contentHex"] \== .nil then iterate
    stream = .stream~new(self~contentFile(external["externalId"]))
    if stream~query("exists") == "" then do
      notNotesLogger()~warn("the attached file" external["externalId"] external["displayName"] "is not here any more")
      iterate
    end
    stream~open("read")
    bytes = ""
    if stream~query("size") > 0 then bytes = stream~charIn(1, stream~query("size"))
    stream~close
    external["contentHex"] = bytes~c2x
  end

/* An attached file as a file again, in the folder "out"; answers its name.   */
::method takeFile
  use strict arg nodeId, documentId, fieldName, personId = ""
  document = self~node(nodeId)~document(documentId)
  if document == .nil then raise syntax 93.900 array ("no such document on" nodeId || ":" documentId)
  link = document~field(fieldName)
  if \link~isA(.AlchemyNotNotesExternalDocumentLink) then raise syntax 93.900 array ("There is no file in this field.")
  external = link~resolve(self~node(nodeId))
  if external == .nil then raise syntax 93.900 array ("The file is not on this device.")
  if external~content == .nil then raise syntax 93.900 array ("The file is not on this device.")
  name = link~displayName
  at = name~lastPos(".")
  extension = "dat"
  if at > 1 then if name~substr(at + 1)~datatype("A") then do
    extension = name~substr(at + 1)~lower
    name = name~left(at - 1)
  end
  file = self~outFile(name, extension)
  stream = .stream~new(file)
  stream~open("write replace")
  stream~charOut(external~content)
  stream~close
  self~note(personId, "READ A FILE", nodeId, documentId, document~revision, .array~of(link~displayName))
  return file

/* ---- views ---------------------------------------------------------------- */
::method viewIds
  expose application
  use strict arg nodeId
  ids = .array~new                       -- in the order the designer gave them
  do view over application~design~views
    if self~node(nodeId)~viewDefinition(view~name || "/1") \== .nil then ids~append(view~name || "/1")
  end
  do identity over self~node(nodeId)~viewDefinitionIds~sort
    if \ids~hasItem(identity) then ids~append(identity)
  end
  do identity over self~node(nodeId)~documentDefinitionIds
    if application~approvalFor(identity) == "" then iterate
    ids~append(self~WAITING)
    ids~append(self~REFERRED)
    leave
  end
  return ids

::method viewColumns
  use strict arg nodeId, viewIdentity
  if viewIdentity == self~WAITING | viewIdentity == self~REFERRED then return .array~of("Document", "Form", "Why")
  names = .array~new
  definition = self~node(nodeId)~viewDefinition(viewIdentity)
  if definition == .nil then return names
  do column over definition~columnDefinitions
    names~append(column~name)
  end
  return names

/* The column of a view that is added up: its number, 0 for none.            */
::method viewTotalColumn
  expose application
  use strict arg viewIdentity
  do view over application~design~views
    if view~identity \== viewIdentity | view~totalPath == "" then iterate
    do i = 1 to view~columns~items
      if view~columns[i][2] == view~totalPath then return i
    end
  end
  return 0

::method viewRows
  use strict arg nodeId, viewIdentity, filter = "", personId = "", condition = ""
  wanted = filter~string~strip
  made = viewIdentity == self~WAITING | viewIdentity == self~REFERRED
  rows = .array~new
  names = self~viewColumns(nodeId, viewIdentity)
  select case viewIdentity
    when self~WAITING then shown = self~waitingRows(nodeId)
    when self~REFERRED then shown = self~referredRows(nodeId, personId)
    otherwise shown = self~node(nodeId)~view(viewIdentity)
  end
  do viewRow over shown
    if condition~strip \== "" then if \self~conditionHolds(nodeId, viewRow~documentId, condition) then iterate
    if made then cells = viewRow~cells
    else do
      cells = .array~new
      do name over names
        cells~append(self~displayText(viewRow~value(name)))
      end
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

/* The documents that ask for an approval and have none for what they say now.*/
::method waitingRows private
  use strict arg nodeId
  rows = .array~new
  do document over self~node(nodeId)~documents
    if \self~approvalOpen(document) then iterate
    rows~append(.NotNotesRow~new(document~documentId, .array~of(self~documentLabel(document), document~formName, self~approvalReason(document))))
  end
  return rows

/* The documents someone asked this person to decide.                         */
::method referredRows private
  use strict arg nodeId, personId
  rows = .array~new
  if personId == "" then return rows
  do document over self~node(nodeId)~referralTray(personId)
    reason = document~Referrals~item(personId)~reason
    rows~append(.NotNotesRow~new(document~documentId, .array~of(self~documentLabel(document), document~formName, reason)))
  end
  return rows

/* Ask a person who approves to decide a document.                            */
::method refer
  use strict arg nodeId, documentId, personId, reason, byId = ""
  node = self~node(nodeId)
  document = node~document(documentId)
  if document == .nil then raise syntax 93.900 array ("no such document on" nodeId || ":" documentId)
  if self~application~approvalFor(document~definitionIdentity) == "" then raise syntax 93.900 array ("this document asks for no approval")
  document~refer(personId, reason)
  node~save(document)
  self~saveState(nodeId)
  self~note(byId, "REFERRED", nodeId, documentId, document~revision, .array~of(self~documentLabel(document) "to" personId || ":" reason))
  return document

/* Does a condition, written as a rule, hold for a document?                  */
::method conditionHolds private
  expose application
  use strict arg nodeId, documentId, condition
  document = self~node(nodeId)~document(documentId)
  if document == .nil | application~rules == .nil then return .false
  outcome = application~rules~try(document~formName, "CHECK", condition, .NotNotesDocumentReader~new(document))
  if outcome~status \== "OK" then return .false
  return outcome~value == .true

/* The documents whose first field is named in a text, the longest name first.*/
/* Answers an Array of .NotNotesRow: id and (label, form).                    */
::method findNamed
  use strict arg nodeId, text
  found = .array~new
  do document over self~node(nodeId)~documents
    label = self~documentLabel(document)~strip
    if label~length < 2 then iterate
    if (" " || text~translate("     ", ",.?!:") || " ")~caselessPos(" " || label || " ") = 0 then iterate
    at = 1
    do while at <= found~items
      if found[at]~cells[1]~length < label~length then leave
      at += 1
    end
    row = .NotNotesRow~new(document~documentId, .array~of(label, document~formName))
    if at > found~items then found~append(row)
    else if at = 1 then found~insert(row, .nil)
    else found~insert(row, at - 1)
  end
  return found

/* Whose barcode is this?  .NotNotesRow: id and (label, form); when nothing  */
/* has it, the forms that have a place for a code, with "" for an id.         */
::method findCoded
  expose application
  use strict arg nodeId, code
  coded = .directory~new
  forms = .array~new
  do form over application~design~forms
    do field over form~fields
      if field~type \== "CODE" then iterate
      coded[form~name] = field~name
      forms~append(.NotNotesRow~new("", .array~of(form~name, form~name)))
      leave
    end
  end
  found = .array~new
  do document over self~node(nodeId)~documents
    name = coded[document~formName]
    if name == .nil then iterate
    if self~displayText(document~field(name))~strip \== code then iterate
    found~append(.NotNotesRow~new(document~documentId, .array~of(self~documentLabel(document), document~formName)))
  end
  if found~items = 0 then return forms
  return found

/* Every rule on one document, for a person: what it said and why.            */
::method explain
  expose application
  use strict arg nodeId, documentId
  lines = .array~new
  document = self~node(nodeId)~document(documentId)
  if document == .nil | application~rules == .nil then return lines
  reader = .NotNotesDocumentReader~new(document)
  do kind over .array~of("COMPUTE", "CHECK", "APPROVAL")
    do outcome over application~rules~decide(document~formName, kind, reader)
      select
        when outcome~status == "UNKNOWN" then said = "something it needs is empty"
        when outcome~status \== "OK" then said = "could not be decided"
        when kind == "COMPUTE" then said = outcome~rule~target "=" self~tidyNumber(outcome~value)
        when kind == "CHECK" & outcome~value then said = "good"
        when kind == "CHECK" then said = "NOT GOOD:" outcome~rule~message
        when outcome~value then said = "asks for approval"
        otherwise said = "asks for none"
      end
      used = .array~new
      do pair over application~rules~valuesIn(outcome~rule, reader)
        used~append(pair[1] "=" pair[2])
      end
      book = application~rules
      chart = .NotNotesRuleChart~new(outcome~rule, book~namesOf(document~formName), book~bindingsOf(document~formName), self~documentLabel(document), reader, outcome)
      lines~append(.array~of(outcome~rule~id, said, used~makeString("L", ", "), outcome~rule~source, chart~toText))
    end
  end
  return lines

/* ---- out of notNotes ------------------------------------------------------- */
::method outFile private            -- a new name in the folder "out"
  expose dataDirectory
  use strict arg name, extension
  folder = dataDirectory || "/out"
  call SysMkDir folder
  stem = ""
  do i = 1 to name~length
    c = name~subChar(i)
    if c~datatype("A") then stem ||= c
    else if stem~right(1) \== "-" then stem ||= "-"
  end
  stem = folder || "/" || stem~strip("B", "-") || "-" || .DateTime~new~isoDate~left(19)~translate("--", ":T")
  file = stem || "." || extension
  number = 1
  do while stream(file, "c", "query exists") \== ""
    number += 1
    file = stem || "-" || number || "." || extension
  end
  return file

/* The rows of a view as a spreadsheet: xlsx, ods or csv.                     */
::method export
  expose application
  use strict arg nodeId, viewIdentity, filter, personId, condition, format
  names = self~viewColumns(nodeId, viewIdentity)
  columns = .array~new
  do name over names
    columns~append(name~string)
  end
  rows = .array~new
  do row over self~viewRows(nodeId, viewIdentity, filter, personId, condition)
    record = .directory~new
    do i = 1 to columns~items
      record[columns[i]] = row~cells[i]
    end
    rows~append(record)
  end
  types = .directory~new                 -- a number is a number there, so that it can be added up
  design = application~design
  do view over design~views
    if view~identity \== viewIdentity then iterate
    do column over view~columns
      if design~isNumber(design~form(view~form), column[2]) then types[column[1]] = "NUMBER"
    end
  end
  data = .SpreadsheetTableData~new(viewIdentity, columns, rows, types)
  file = self~outFile(viewIdentity, format~lower)
  select case format~upper
    when "XLSX" then call void .NotNotesWorkbookWriter~new~writeXlsx(data, file, "notNotes")
    when "ODS" then call void .NotNotesWorkbookWriter~new~writeOds(data, file, "notNotes")
    when "CSV" then call void .SpreadsheetInterchange~writeCsv(data, file)
    otherwise raise syntax 93.900 array ("notNotes writes xlsx, ods and csv, not" format)
  end
  self~note(personId, "EXPORTED", nodeId, "", "", .array~of(viewIdentity || ":" rows~items "rows as" format~upper))
  return file
void: return

/* One document as a PDF page: its fields, its approval, its journal.        */
::method print
  use strict arg nodeId, documentId, personId = ""
  document = self~node(nodeId)~document(documentId)
  if document == .nil then raise syntax 93.900 array ("no such document on" nodeId || ":" documentId)
  if self~application~fileKey == "SiteTesting" & document~formName == "Certificate" then do
    file = self~outFile(document~field("Kind") self~documentLabel(document), "pdf")
    .context~package~loadPackage("NotNotesSiteReport.cls")~publicClasses~at("NOTNOTESSITEREPORT")~new(self, nodeId, document)~render(file)
    self~note(personId, "PRINTED", nodeId, documentId, document~revision)
    return file
  end
  report = .PdfFlowReport~new
  report~title = self~pdfText(document~formName || ":" self~documentLabel(document))
  report~subtitle = self~pdfText(self~application~design~title "-" documentId "revision" document~revision)
  report~footer = "notNotes, printed" .DateTime~new~isoDate~left(16)~translate(" ", "T")
  edit = self~beginEdit(nodeId, documentId)
  do entry over edit~entries
    report~addField(self~pdfText(entry~label), self~pdfText(entry~shown))
  end
  if edit~approvalName \== "" then report~addField("Approval", self~pdfText(edit~approvalText))
  report~addParagraph("Journal", 11, .true)
  do entry over self~journal~entries(documentId, 40)
    report~addParagraph(self~pdfText(entry~time~left(16)~translate(" ", "T") entry~person~lower entry~action~lower || "." entry~details~makeString("L", "; ")), 8, .false, 3)
  end
  file = self~outFile(document~formName self~documentLabel(document), "pdf")
  report~render(file)
  self~note(personId, "PRINTED", nodeId, documentId, document~revision)
  return file
::method pdfText            -- the PDF fonts are Windows Latin 1: UTF-8 made that, or ?
  expose bracketed
  use strict arg text
  /* PdfCore.cls 0.1-dev24 writes two backslashes before a bracket, where PDF */
  /* wants one: they are seen on the page, and a single bracket breaks it.    */
  /* The octal form goes through it untouched.  Not used once that is mended. */
  if \var("BRACKETED") then do
    escapes = .context~package~loadPackage("PdfCore.cls")~classes~at("PDFTEXT")
    bracketed = .false
    if escapes \== .nil then bracketed = escapes~escape("(") == "\\("
  end
  made = ""
  i = 1
  do while i <= text~length
    c = text~subChar(i)
    if c << "80"x then do
      if c << " " then c = " "
      if bracketed then select case c
        when "(" then c = "\050"
        when ")" then c = "\051"
        when "\" then c = "\134"
        otherwise nop
      end
      made ||= c
      i += 1
      iterate
    end
    if c >>= "C2"x & c <<= "C3"x then do
      made ||= d2c((c~c2d - 192) * 64 + (text~substr(i + 1, 1)~c2d - 128))
      i += 2
      iterate
    end
    if text~substr(i, 3) == "E282AC"x then made ||= "80"x
    else made ||= "?"
    i += 1
    do while i <= text~length
      next = text~subChar(i)
      if next << "80"x | next >>= "C0"x then leave
      i += 1
    end
  end
  return made

/* Why a document asks for its approval; "" when it does not.                 */
::method approvalReason
  expose application
  use strict arg document
  name = application~approvalFor(document~definitionIdentity)
  if name == "" then return ""
  book = application~rules
  if book == .nil then return name "approval"
  outcomes = book~decide(document~formName, "APPROVAL", .NotNotesDocumentReader~new(document))
  if outcomes~items = 0 then return name "approval"
  do outcome over outcomes
    if outcome~status == "OK" then if \outcome~value then iterate
    why = outcome~rule~message
    if why == "" then why = name "approval"
    if outcome~status \== "OK" then why = why "(it could not be decided: something is empty)"
    return why
  end
  return ""

/* .true: it asks for an approval and no decision was made on what it says now*/
/* Who approved this revision: a sign-in name; "" when nobody has.            */
::method approvalGiven
  use strict arg document
  decision = self~lastDecision(document)
  if decision[1] < document~revision | decision[2] == .nil then return ""
  if decision[2]~outcome \== "APPROVED" then return ""
  return decision[2]~actorIdentity
::method approvalOpen
  use strict arg document
  if self~approvalReason(document) == "" then return .false
  return self~lastDecision(document)[1] < document~revision

/* The latest decision: (revision, the ReferralDecision); (0, .nil) for none.  */
::method lastDecision private
  use strict arg document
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
  return .array~of(given, latest)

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
  approvalOpen = .false
  if document \== .nil then do
    approvalName = self~application~approvalFor(definitionIdentity)
    if approvalName \== "" then do
      approvalText = self~approvalText(document, approvalName)
      approvalOpen = self~approvalOpen(document)
    end
  end
  return .NotNotesEdit~new(nodeId, documentId, definitionIdentity, form~title, entries, revision, revisionText, approvalName, approvalText, approvalOpen)

/* What the document says of one approval: the latest decision, who made it  */
/* and at which revision.  Decisions are notNotes' own referral decisions,    */
/* which name the person.  An approval made up to 0.1-dev4 names nobody.      */
::method approvalText
  use strict arg document, approvalName
  decision = self~lastDecision(document)
  given = decision[1]
  latest = decision[2]
  if latest \== .nil then text = approvalName "approval:" latest~outcome~lower "by" latest~actorIdentity "at revision" given
  else do
    old = document~Approvals~item(approvalName)
    if old == .nil then do
      why = self~approvalReason(document)
      if why == "" then return approvalName "approval: not needed"
      if why == approvalName "approval" then return approvalName "approval: not yet given"
      return approvalName "approval: not yet given." why
    end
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
  self~note(personId, outcome, nodeId, documentId, document~revision, .array~of(self~documentLabel(document)))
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
    needed = .false
    if definition \== .nil then do
      designed = self~application~fieldDesign(definition~identity, name)
      if designed \== .nil then needed = designed~required
    end
    return .NotNotesEditEntry~new(name, formField~label, "REFERENCE", "", choices, needed)
  end
  value = .nil
  if document \== .nil then value = document~field(name)
  if value~isA(.AlchemyNotNotesExternalDocumentLink) then return .NotNotesEditEntry~new(name, formField~label, "FILE", .NotNotesPack~of(.array~of(value~externalId, value~displayName)), .array~new, self~isRequired(definition, name))
  kind = "TEXT"
  required = .false
  choices = .array~new
  designed = .nil
  if definition \== .nil then designed = self~application~fieldDesign(definition~identity, name)
  if designed \== .nil then do
    kind = designed~type
    required = designed~required
    offered = designed~choices
    if kind == "YESNO" then offered = .array~of("Yes", "No")
    if kind == "CHOICE" | kind == "YESNO" then do choice over offered
      choices~append(.NotNotesChoice~new(choice, choice))
    end
  end
  if value == .nil then return .NotNotesEditEntry~new(name, formField~label, kind, "", choices, required)
  if value~isA(.String) then return .NotNotesEditEntry~new(name, formField~label, kind, value, choices, required)
  return .NotNotesEditEntry~new(name, formField~label, "FIXED", self~displayText(value))

::method isRequired private
  use strict arg definition, name
  if definition == .nil then return .false
  designed = self~application~fieldDesign(definition~identity, name)
  if designed == .nil then return .false
  return designed~required

/* Look at an edit before anything is stored: each field against its type,    */
/* the computed fields filled, the CHECK rules asked.  Answers what is wrong, */
/* as sentences.                                                              */
::method prepare
  expose application
  use strict arg edit
  found = .array~new
  do entry over edit~entries
    if entry~kind == "FIXED" | entry~kind == "COMPUTED" then iterate
    value = entry~value~strip
    if value == "" then do
      if entry~required then found~append(entry~label "must be filled in.")
      iterate
    end
    if \entry~changed then iterate
    if entry~kind == "FILE" then do
      wrong = .NotNotesAttachment~wrong(entry)
      if wrong \== "" then found~append(wrong)
    end
    if entry~kind == "NUMBER" then if \value~datatype("N") then found~append(entry~label "must be a number, such as 1250.50.")
    if entry~kind == "READING" then do
      kept = .NotNotesReading~tidy(value)
      if kept == "" then found~append(entry~label "must be a reading, such as 0.35, >200, <0.01, N/A or LIM.")
      else entry~value = kept
    end
    if entry~kind == "DATE" then if .NotNotesRuleBook~days(value) == "" then found~append(entry~label "must be a date written as 2026-12-31.")
    if entry~kind == "CHOICE" | entry~kind == "YESNO" then do
      offered = .false
      do choice over entry~choices
        if choice~documentId == entry~value then offered = .true
      end
      if \offered then found~append(entry~label "cannot be" value || ".")
    end
  end
  book = application~rules
  if book == .nil then return found
  if found~items > 0 then return found
  form = application~design~form(edit~definitionIdentity)
  if form == .nil then return found
  self~workOut(edit)
  reader = .NotNotesEditReader~new(self~node(edit~nodeId), edit)
  do outcome over book~decide(form~name, "CHECK", reader)
    if outcome~status == "UNKNOWN" then iterate         -- something it needs is empty: required says that
    if outcome~status == "OK" then if outcome~value then iterate
    if outcome~status == "OK" then found~append(outcome~rule~message)
    else found~append("The rule" outcome~rule~id "could not be decided.")
  end
  return found
/* The fields that rules work out, put into the edit.  Nothing is stored.      */
::method workOut
  expose application
  use strict arg edit
  book = application~rules
  form = application~design~form(edit~definitionIdentity)
  if book == .nil | form == .nil then return
  reader = .NotNotesEditReader~new(self~node(edit~nodeId), edit)
  do 4 until \again                     -- one that is worked out may need another
    again = .false
    do outcome over book~decide(form~name, "COMPUTE", reader)
      entry = edit~entry(outcome~rule~target)
      if entry == .nil then iterate
      value = ""
      if outcome~status == "OK" then value = self~tidyNumber(outcome~value)
      if value \== entry~value then again = .true
      entry~value = value
    end
  end
::method tidyNumber private         -- at most 6 decimals, and no zeros after them
  use strict arg value
  if \value~datatype("N") then return value
  numeric digits 34
  value = value~format( , 6)~strip
  if value~pos(".") > 0 then value = value~strip("T", "0")~strip("T", ".")
  return value

/* Put an edit into notNotes: a new revision, saved to the node's file.       */
/* Answers the document, or .nil when nothing was changed (no new revision).  */
/* Refused (a syntax condition with what is wrong) before anything is stored. */
::method commitEdit
  use strict arg edit, person = ""
  if \edit~anyChanged then if \edit~isNew then return .nil
  found = self~prepare(edit)
  if found~items > 0 then raise syntax 93.900 array (found~makeString("L", .endOfLine))
  node = self~node(edit~nodeId)
  definition = node~documentDefinition(edit~definitionIdentity)
  references = .directory~new                             -- found first, so nothing is half done
  do entry over edit~entries
    if entry~kind \== "REFERENCE" | entry~value == "" then iterate
    do candidate over definition~fieldDefinition(entry~name)~source~references(node)
      if candidate~documentId == entry~value then references[entry~name] = candidate
    end
    if \references~hasIndex(entry~name) then raise syntax 93.900 array ("no such document to point at:" entry~value)
  end
  if edit~isNew then document = node~compose(edit~definitionIdentity)
  else document = node~document(edit~documentId)
  details = .array~new
  do entry over edit~entries
    if \entry~changed then iterate
    if entry~kind == "FIXED" then iterate
    if entry~kind == "REFERENCE" then do
      if entry~value == "" then iterate
      /* a document older than the field does not know it yet */
      if document~fieldObject(entry~name) == .nil then document~defineField(entry~name, definition~fieldDefinition(entry~name)~source)
      document~setReferenceField(entry~name, references[entry~name])
      details~append(entry~label || ":" self~documentLabel(document~relatedDocument(entry~name)))
      iterate
    end
    if entry~kind == "FILE" then do
      if entry~value == "" then do
        details~append(entry~label || ":" entry~shownBefore "was taken out")
        document~putField(entry~name, "")
        iterate
      end
      if document~fieldObject(entry~name) == .nil then document~defineField(entry~name, definition~fieldDefinition(entry~name)~source)
      given = .NotNotesPack~items(entry~value)
      external = node~createExternalDocument(given[2], .NotNotesAttachment~mediaType(given[2]), given[3], "ATTACHED")
      document~setExternalField(entry~name, definition~fieldDefinition(entry~name)~source~link(external))
      details~append(entry~label || ":" given[2] || "," .NotNotesAttachment~size(given[3]~length))
      iterate
    end
    if entry~original == "" then details~append(entry~label || ":" entry~value)
    else details~append(entry~label || ":" entry~original "->" entry~value)
    document~putField(entry~name, entry~value)
  end
  node~save(document)
  self~saveState(edit~nodeId)
  action = "CHANGED"
  if edit~isNew then action = "CREATED"
  self~note(person, action, edit~nodeId, document~documentId, document~revision, details)
  return document

/* ---- replication ---------------------------------------------------------- */
/* Both ways between two nodes; both nodes' files are written afterwards.     */
::method replicate
  use strict arg firstId, secondId, person = ""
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
  self~note(person, "REPLICATED", firstId, "", "", .array~of(report~summary))
  return report

/* One node with every other node, in the workspace's order.                  */
::method replicateAll
  expose nodeOrder
  use strict arg nodeId, person = ""
  reports = .array~new
  do otherId over nodeOrder
    if otherId == nodeId then iterate
    reports~append(self~replicate(nodeId, otherId, person))
  end
  return reports

/* ---- with another device --------------------------------------------------- */
/* The documents of one node and the design, in a file for another device.   */
::method giveCopy
  expose application device
  use strict arg nodeId, person = ""
  copy = self~copyOf(nodeId, person)
  file = self~outFile(application~title nodeId, "notnotes-copy")
  copy~write(file, device~code)
  self~note(person, "GAVE", nodeId, "", "", .array~of(file~substr(file~lastPos("/") + 1)))
  return file
::method giveCopyText                -- for a device at the other end of a wire
  expose device
  use strict arg nodeId, person = "", only = .nil, rights = ""
  copy = self~copyOf(nodeId, person, only)
  copy~rights = rights
  text = copy~toText(device~code)
  self~note(person, "GAVE", nodeId, "", "", .array~of("to a device over the network"))
  return text
/* ---- only what the other one lacks ----------------------------------------- */
/* What is here, for another device: the node, the design's revision, the     */
/* attached files, and each document with its revision.                       */
::method inventory
  expose application device
  use strict arg nodeId
  files = .set~new
  lines = .array~of(nodeId, application~design~revision, "")
  do documentId over self~node(nodeId)~documentIds
    document = self~node(nodeId)~document(documentId)
    lines~append(documentId document~revisionId)
    do link over document~externalDocumentLinks
      files~put(link~externalId)
    end
  end
  lines[3] = files~makeArray~makeString("L", " ")
  return .NotNotesCopy~wrap(device~origin, lines~makeString("L", "0a"x), device~code)

/* The copies that bring the other device up to what is here, each of some    */
/* documents and not much over 1 MB of files.  Each is whole in itself: when  */
/* the connection breaks, those that arrived are kept, and the next inventory */
/* does not ask for them again.                                               */
::constant PART_DOCUMENTS 20
::constant PART_BYTES     1048576
::method partsFor                    -- only: a Set of document ids, or .nil for all
  expose application device
  use strict arg nodeId, inventory, person = "", only = .nil
  theirs = self~readInventory(inventory)
  /* most of the time nothing is lacking: then nothing is exported            */
  lacking = theirs["DESIGN"] < application~design~revision
  do documentId over self~node(nodeId)~documentIds while \lacking
    if theirs["DOCUMENTS"][documentId] == self~node(nodeId)~document(documentId)~revisionId then iterate
    if only \== .nil then if \only~hasIndex(documentId) then iterate
    lacking = .true
  end
  if \lacking then return .array~new
  state = self~node(nodeId)~rtoExportState
  externals = .directory~new
  do external over state["externals"]
    externals[external["externalId"]] = external
  end
  parts = .array~new
  documents = .array~new
  files = .array~new
  bytes = 0
  has = .set~new
  do document over state["documents"]
    if only \== .nil then if \only~hasIndex(document["documentId"]) then iterate
    if theirs["DOCUMENTS"][document["documentId"]] == document["revisionId"] then iterate
    do externalId over .NotNotesCopy~linksIn(document)
      if theirs["FILES"]~hasIndex(externalId) | has~hasIndex(externalId) | \externals~hasIndex(externalId) then iterate
      has~put(externalId)
      files~append(externals[externalId])
      if externals[externalId]["contentHex"] \== .nil then bytes += externals[externalId]["contentHex"]~length % 2
    end
    documents~append(document)
    if documents~items < self~PART_DOCUMENTS & bytes < self~PART_BYTES then iterate
    parts~append(self~part(nodeId, person, state, documents, files))
    documents = .array~new
    files = .array~new
    bytes = 0
  end
  if documents~items > 0 | (parts~items = 0 & theirs["DESIGN"] < application~design~revision) then
    parts~append(self~part(nodeId, person, state, documents, files))
  return parts
::method part private
  expose application device
  use strict arg nodeId, person, state, documents, files
  some = .directory~new
  do index over state~allIndexes
    some[index] = state[index]
  end
  some["documents"] = documents
  some["externals"] = files
  return .NotNotesCopy~new(device~origin, nodeId, person, application~design, some)~toText(device~code)
::method readInventory private
  expose device
  use strict arg inventory
  text = .NotNotesCopy~unwrap(device~origin, inventory, device~code)
  if text == .nil then raise syntax 93.900 array ("The other device's list could not be read.")
  parse var text node "0a"x revision "0a"x files "0a"x rest
  found = .directory~new
  found["NODE"] = node
  found["DESIGN"] = revision
  found["FILES"] = .set~new~union(files~makeArray(" "))
  documents = .directory~new
  do line over rest~makeArray("0a"x)
    parse var line documentId revisionId
    if documentId \== "" then documents[documentId] = revisionId
  end
  found["DOCUMENTS"] = documents
  return found
/* How many documents here has the office not got, by its last list?          */
/* Asked every few seconds: counted again only after something was saved or   */
/* sent, for a phone's battery.                                               */
::method unsent
  expose unsentCount
  use strict arg nodeId
  if \var("UNSENTCOUNT") then unsentCount = .directory~new
  if \unsentCount~hasIndex(nodeId) then unsentCount[nodeId] = self~countUnsent(nodeId)
  return unsentCount[nodeId]
::method countUnsent private
  use strict arg nodeId
  known = self~sentList
  count = 0
  do documentId over self~node(nodeId)~documentIds
    if known[documentId] \== self~node(nodeId)~document(documentId)~revisionId then count += 1
  end
  return count
/* The address of the office, or "": where this device sends by itself.       */
::method office
  expose dataDirectory application
  stream = .stream~new(dataDirectory || "/" || application~fileKey || ".office")
  if stream~query("exists") == "" then return ""
  address = stream~lineIn
  stream~close
  return address~strip
::method setOffice
  expose dataDirectory application
  use strict arg address
  stream = .stream~new(dataDirectory || "/" || application~fileKey || ".office")
  stream~open("write replace")
  stream~lineOut(address)
  stream~close
::method sentFile private
  expose dataDirectory application
  return dataDirectory || "/" || application~fileKey || ".sent"
::method sentList private
  expose sent
  if \var("SENT") then do
    sent = .directory~new
    stream = .stream~new(self~sentFile)
    if stream~query("exists") \== "" then do
      do line over stream~arrayIn
        parse var line documentId revisionId
        sent[documentId] = revisionId
      end
      stream~close
    end
  end
  return sent
/* The other side's list, after an exchange: what it has of ours.             */
/* After joining: all that is here came from there.                          */
::method noteJoined
  use strict arg nodeId
  self~noteSent(self~inventory(nodeId))
::method noteSent
  expose sent unsentCount
  use strict arg inventory
  unsentCount = .directory~new
  sent = self~readInventory(inventory)["DOCUMENTS"]
  stream = .stream~new(self~sentFile)
  stream~open("write replace")
  do documentId over sent~allIndexes
    stream~lineOut(documentId sent[documentId])
  end
  stream~close
::method copyOf private
  expose application device
  use strict arg nodeId, person, only = .nil
  if \device~canShare then raise syntax 93.900 array ("This device gave no random numbers, so nothing can be shared.")
  state = self~node(nodeId)~rtoExportState
  if only \== .nil then do
    documents = .array~new
    do document over state["documents"]
      if only~hasIndex(document["documentId"]) then documents~append(document)
    end
    state["documents"] = documents
  end
  return .NotNotesCopy~new(device~origin, nodeId, person, application~design, state)

/* A server asks more of a copy than a device does: see NotNotesServer.cls.   */
/* "" when the copy may come in, else why not.                                */
::method wrongWith
  use strict arg copy
  return ""
/* The documents that may not: id -> why.  The others come in.                */
::method refusedOf
  use strict arg guest, node
  return .directory~new
/* What the office's key allows on this device: "" when it is no such device. */
::method rights
  expose dataDirectory application
  stream = .stream~new(dataDirectory || "/" || application~fileKey || ".rights")
  if stream~query("exists") == "" then return ""
  line = stream~lineIn
  stream~close
  return line~strip
/* A role that somebody has on this device counts only if the key has it too. */
::method keyAllows
  use strict arg role
  if \.array~of("APPROVER", "DESIGNER")~hasItem(role~upper) then return .true
  rights = self~rights
  return rights == "" | rights~wordPos(role~upper) > 0

/* Take a copy of another device in: its design when it is the newer one, and */
/* its documents.  Nothing is overwritten; where both changed, the other      */
/* device's node stays here as a guest, to compare and settle.                */
::method takeCopy
  expose device
  use strict arg nodeId, file, person = ""
  return self~take(nodeId, .NotNotesCopy~read(file, device~code), person)
::method takeCopyText
  expose device
  use strict arg nodeId, text, person = ""
  return self~take(nodeId, .NotNotesCopy~fromText(text, device~code), person)
::method take private
  expose application nodes nodeOrder device
  use strict arg nodeId, copy, person
  node = self~node(nodeId)
  if copy~isA(.String) then raise syntax 93.900 array (copy)
  if copy~origin \== device~origin then raise syntax 93.900 array ("This copy is of an application made apart from this one. A device joins at the start.")
  if nodeOrder~hasItem(copy~node) then raise syntax 93.900 array ("This copy was made on this device.")
  mine = application~design
  theirs = copy~design
  if theirs~revision == mine~revision then if theirs~toText \== mine~toText then
    raise syntax 93.900 array ("Both designs are revision" mine~revision "and differ. Change the one to keep once more, then give its copy.")
  known = theirs
  if theirs~revision < mine~revision then known = mine
  do document over copy~state["documents"]
    if known~form(document["definitionIdentity"]) == .nil then
      raise syntax 93.900 array ("The copy has documents of a form that the newer design has not:" document["formName"] || ".")
  end
  why = self~wrongWith(copy)
  if why \== "" then raise syntax 93.900 array (why)
  if theirs~revision > mine~revision then do
    found = self~applyDesign(theirs, person, theirs~revision)
    if found~items > 0 then raise syntax 93.900 array (found[1])
  end
  guest = self~guestOf(copy, node)
  refused = self~refusedOf(guest, self~node(nodeId))
  if refused~items > 0 then do
    good = .array~new
    do document over copy~state["documents"]
      if \refused~hasIndex(document["documentId"]) then good~append(document)
    end
    copy~state["documents"] = good
    guest = self~guestOf(copy, node)
  end
  nodes~put(guest, copy~node)
  report = .NotNotesReplicationReport~new(nodeId, copy~node)
  report~record("BACK", guest~documentIds, guest~connect(self~node(nodeId))~replicate)
  do documentId over refused
    report~remark = refused[documentId]
  end
  self~saveState(nodeId)
  self~note(person, "TOOK", nodeId, "", "", .array~of(report~summary, "a copy of" copy~made "by" copy~person))
  return report

::method guestOf private
  expose application
  use strict arg copy, node
  guest = .AlchemyNotNotesNode~new(copy~node)
  application~definition~install(guest)
  guest~rtoImportState(copy~state)
  /* a file that is here already was not sent again: lend it to the guest     */
  do documentId over guest~documentIds
    do link over guest~document(documentId)~externalDocumentLinks
      if guest~externalDocument(link~externalId) \== .nil then iterate
      external = node~externalDocument(link~externalId)
      if external \== .nil then guest~receiveExternalSnapshot(external~snapshot)
    end
  end
  return guest

/* Settle a document that was changed on two nodes: the one kept becomes a    */
/* new revision that descends from both, so every node takes it.  An approval */
/* is asked for again: what was approved was one side of it.                  */
::method settle
  expose nodeOrder
  use strict arg documentId, keptId, otherId, person = ""
  kept = self~node(keptId)~document(documentId)
  other = self~node(otherId)~document(documentId)
  if kept == .nil | other == .nil then raise syntax 93.900 array ("The document is not on both nodes.")
  if kept~revisionId == other~revisionId | kept~snapshot~hasAncestor(other~revisionId) | other~snapshot~hasAncestor(kept~revisionId) then
    raise syntax 93.900 array ("There is nothing to settle: one copy is only the older one.")
  writer = keptId
  if \nodeOrder~hasItem(writer) then writer = otherId
  state = .AlchemyNotNotesRTOCodec~encodeDocument(kept)
  lineage = state["lineage"]
  seen = .set~new
  do revisionId over lineage
    seen~put(revisionId)
  end
  do revisionId over other~snapshot~lineage~copy~~append(other~revisionId)~~append(kept~revisionId)
    if \seen~hasIndex(revisionId) then lineage~append(revisionId)
    seen~put(revisionId)
  end
  revision = max(kept~revision, other~revision) + 1
  state["revision"] = revision
  state["revisionId"] = documentId || ":" || revision || ":" || writer
  state["lastWriterNode"] = writer
  settled = .AlchemyNotNotesRTOCodec~decodeDocument(state)~snapshot
  do link over kept~externalDocumentLinks            -- its files go with it
    external = link~resolve(self~node(keptId))
    if external == .nil then raise syntax 93.900 array ("A file of this document is not here:" link~displayName)
    self~node(otherId)~receiveExternalSnapshot(external~snapshot)
  end
  do nodeId over .array~of(keptId, otherId)
    result = self~node(nodeId)~receiveSnapshot(settled)
    if \result~accepted then raise syntax 93.900 array ("The document could not be settled on" nodeId || ":" result~status)
    if nodeOrder~hasItem(nodeId) then self~saveState(nodeId)
  end
  self~note(person, "SETTLED", writer, documentId, revision, .array~of("kept the one of" keptId, "not the one of" otherId))
  return self~node(writer)~document(documentId)

/* The copies in the data folder, newest first: given here, or put there.     */
::method copies
  expose dataDirectory
  names = .array~new
  do folder over .array~of("copies", "out")
    call SysFileTree dataDirectory || "/" || folder || "/*.notnotes-copy", "FOUND.", "FO"
    do i = found.0 to 1 by -1
      names~append(found.i)
    end
  end
  return names

::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::requires "AlchemyNotNotes.cls"
::requires "json.cls"
::requires "NotNotesLog.cls"
::requires "NotNotesJournal.cls"
::requires "NotNotesDesign.cls"
::requires "NotNotesCopy.cls"
::requires "NotNotesRuleChart.cls"
::requires "PdfCore.cls"
::requires "SpreadsheetInterchange.cls"
::requires "NotNotesWorkbook.cls"
