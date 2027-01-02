/*----------------------------------------------------------------------------*/
/* Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesServer.cls: the office that people's devices call.  No screen, and */
/* nobody signed in: started by notNotesServer.rex.                           */
/*                                                                            */
/* One folder holds a folder for each company:                                */
/*   ROOT/ACME/company    its application, GOOD or LAPSED, and until when     */
/*   ROOT/ACME/keys       a key for each person and device                    */
/*   ROOT/ACME/...        its documents, as on any device                     */
/* A key is a sharing code of its own.  The device proves that it has it and  */
/* everything to and from it is encrypted with it, so a company's data cannot */
/* be reached, or read on the way, with another company's key or a cancelled  */
/* one.  Both files are read again at each call: what somebody changes holds  */
/* from the next call on.                                                     */
/*                                                                            */
/* What a key may do:                                                         */
/*   scope ALL  everything of its company; OWN: see NotNotesOwnWork           */
/*   APPROVER   its person's approvals are taken; without it none are         */
/*   DESIGNER   a changed design is taken; without it it is refused           */

/* ---- a key --------------------------------------------------------------- */
::class NotNotesKey public
::method init
  expose badge code state scope person roles made
  use strict arg badge, code, state, scope, person, roles, made
::attribute badge get
::attribute code get
::attribute state
::attribute scope get
::attribute person get
::attribute roles get                -- an Array
::attribute made get
::method may
  expose roles
  use strict arg role
  return roles~hasItem(role)
::method line
  expose badge code state scope person roles made
  return badge code state scope person made roles~makeString("L", " ")
::method fromLine class
  use strict arg line
  parse var line badge code state scope person made roles
  return self~new(badge, code, state, scope, person, roles~makeArray(" "), made)
/* What the device of this code says it is.                                   */
::method badgeOf class
  use strict arg code
  return .NotNotesCopy~hmac(code, "notNotes wire badge")~left(16)
::method module_version
  return "0.1-dev18"
::method module_lastChanged
  return "2027-01-01"

/* ---- a company ------------------------------------------------------------ */
::class NotNotesCompany public
::constant ROLES "APPROVER DESIGNER"

::method nameFrom class              -- "" when it cannot be one
  use strict arg typed
  name = typed~strip~upper
  if name == "" | name~length > 30 then return ""
  if name~verify(xrange("UPPER") || xrange("DIGIT") || "-") > 0 then return ""
  return name

::method init
  expose folder name
  use strict arg root, name
  folder = root || "/" || name
::attribute name get
::attribute folder get
::method exists
  expose folder
  return SysIsFile(folder || "/company")

/* A new company.  withExamples: with the application's made-up documents.    */
::method make
  expose folder name
  use strict arg applicationName, withExamples = .false
  if self~exists then raise syntax 93.900 array ("There is a company" name "already.")
  application = .NotNotesShelf~new(folder)~application(applicationName)
  if application == .nil then raise syntax 93.900 array ("There is no application" applicationName || ". There are:" .NotNotesShelf~new(folder)~titles~makeString("L", ", "))
  call SysMkDir folder
  if \SysIsFileDirectory(folder) then raise syntax 93.900 array ("The folder could not be made:" folder)
  address system 'chmod 700 "' || folder || '" 2>/dev/null'
  if \withExamples then application = .NotNotesDesignedApplication~new(application~design)
  /* the node's name is in every document's id, so it is this company's own   */
  node = .NotNotesDevice~nodeNameFrom("OFFICE")
  device = .NotNotesDevice~new(folder || "/" || application~fileKey || ".device", .array~of(node))
  if \device~start then raise syntax 93.900 array ("This computer gave no random numbers.")
  .NotNotesServerWorkspace~new(application, folder)~open
  self~write("company", .array~of("application" application~fileKey, "state GOOD", "until -"))

/* From a copy that a notNotes gave, with its sharing code.                   */
::method makeFrom
  expose folder name
  use strict arg file, code
  if self~exists then raise syntax 93.900 array ("There is a company" name "already.")
  join = .NotNotesJoin~new(file, code, "OFFICE")
  if join~copy == .nil then raise syntax 93.900 array (join~reason)
  call SysMkDir folder
  address system 'chmod 700 "' || folder || '" 2>/dev/null'
  join~keep(folder)
  self~write("company", .array~of("application" join~copy~design~fileKey, "state GOOD", "until -"))

::method facts private
  expose folder
  found = .directory~new
  do line over self~read("company")
    parse var line word rest
    found[word] = rest~strip
  end
  return found
/* "" when it is served, else LAPSED.                                         */
::method state
  facts = self~facts
  if facts["state"] \== "GOOD" then return "LAPSED"
  if facts["until"] \== "-" then if .DateTime~today~isoDate~left(10) > facts["until"] then return "LAPSED"
  return ""
::method until
  return self~facts["until"]
::method setState                    -- until: YYYY-MM-DD, or "-" for no end
  use strict arg state, until = "-"
  if until \== "-" then do
    signal on syntax name noDate
    parse var until year "-" month "-" day
    until = .DateTime~new(year, month, day)~isoDate~left(10)
    signal off syntax
  end
  self~write("company", .array~of("application" self~facts["application"], "state" state, "until" until))
  return
noDate:
  raise syntax 93.900 array ("A date looks like 2027-12-31.")

/* ---- its keys --------------------------------------------------------------- */
::method keys
  found = .array~new
  do line over self~read("keys")
    if line~strip \== "" then found~append(.NotNotesKey~fromLine(line))
  end
  return found
::method key                         -- by its badge, or .nil
  use strict arg badge
  do key over self~keys
    if key~badge == badge then return key
  end
  return .nil
::method addKey guarded
  use strict arg person, scope, roles
  person = person~strip~upper
  if person == "" | person~verify(xrange("UPPER") || xrange("DIGIT") || "._-") > 0 then raise syntax 93.900 array ("A sign-in name has letters, digits, and . _ -")
  if \.array~of("ALL", "OWN")~hasItem(scope) then raise syntax 93.900 array ("The scope is ALL or OWN.")
  do role over roles
    if self~ROLES~wordPos(role) = 0 then raise syntax 93.900 array ("A key's roles are" self~ROLES || ".")
  end
  code = .NotNotesDevice~newCode
  if code == "" then raise syntax 93.900 array ("This computer gave no random numbers.")
  key = .NotNotesKey~new(.NotNotesKey~badgeOf(code), code, "GOOD", scope, person, roles, .DateTime~today~isoDate~left(10))
  self~writeKeys(self~keys~~append(key))
  return key
::method cancel guarded
  use strict arg badge
  keys = self~keys
  do key over keys
    if key~badge \== badge then iterate
    key~state = "CANCELLED"
    self~writeKeys(keys)
    return key
  end
  raise syntax 93.900 array ("There is no key" badge || ".")
::method writeKeys private
  use strict arg keys
  lines = .array~new
  do key over keys
    lines~append(key~line)
  end
  self~write("keys", lines)

/* Both files are written beside and renamed: the server may be reading.      */
::method read private
  expose folder
  use strict arg name
  stream = .stream~new(folder || "/" || name)
  if stream~query("exists") == "" then return .array~new
  stream~open("read shared")
  lines = stream~arrayIn
  stream~close
  return lines
::method write private
  expose folder
  use strict arg name, lines
  file = folder || "/" || name
  stream = .stream~new(file || ".new")
  stream~open("write replace")
  stream~arrayOut(lines)
  if stream~close \== "READY:" then raise syntax 93.900 array ("This could not be written:" file)
  address system 'chmod 600 "' || file || '.new" 2>/dev/null'
  if SysFileMove(file || ".new", file) \= 0 then do
    call SysFileDelete file                       -- Windows does not rename over a file
    if SysFileMove(file || ".new", file) \= 0 then raise syntax 93.900 array ("This could not be written:" file)
  end

/* ---- its documents, opened once --------------------------------------------- */
::method workspace guarded
  expose folder workspace
  if var("WORKSPACE") then return workspace
  application = .NotNotesShelf~new(folder)~application(self~facts["application"])
  if application == .nil then raise syntax 93.900 array ("The application of" self~name "is not here.")
  made = .NotNotesServerWorkspace~new(application, folder)
  made~open
  workspace = made
  return workspace
::method module_version
  return "0.1-dev18"
::method module_lastChanged
  return "2027-01-01"

/* ---- a workspace that is asked with one key at a time ---------------------- */
::class NotNotesServerWorkspace public subclass NotNotesWorkspace
/* A message to the workspace, as the device with that key would mean it.     */
/* Guarded: one caller at a time, for the length of this message only.        */
::method with guarded
  expose asking
  use strict arg key, message, arguments
  own = self~device
  asking = key
  self~device = .NotNotesKeyedDevice~new(own, key~code)
  signal on syntax name failed
  given = self~sendWith(message, arguments)
  self~device = own
  return given
failed:
  self~device = own
  raise propagate

/* What may come in with the key that asks.                                   */
::method wrongWith
  expose asking
  use strict arg copy
  if copy~design~revision > self~application~design~revision then if \asking~may("DESIGNER") then
    return "This key may not change the application's design."
  return ""
/* A document with somebody's approval that this key cannot give stays out;   */
/* the others of the same copy come in.                                       */
::method refusedOf
  expose asking
  use strict arg guest, node
  refused = .directory~new
  do documentId over guest~documentIds
    known = .set~new
    mine = node~document(documentId)
    if mine \== .nil then do decision over self~decisions(mine)
      known~put(decision)
    end
    do decision over self~decisions(guest~document(documentId))
      if known~hasIndex(decision) then iterate
      parse var decision . actor .
      if asking~may("APPROVER") & actor == asking~person then iterate
      notNotesLogger()~warn("refused from" asking~person || ": a decision by" actor "on" documentId)
      refused[documentId] = "An approval by" actor "cannot come with the key of" asking~person || "."
    end
  end
  return refused
::method decisions private           -- "outcome actor note", one of each
  use strict arg document
  found = .array~new
  do item over document~Referrals~snapshotItems
    if item~decision \== .nil then found~append(item~decision~outcome item~decision~actorIdentity item~decision~note)
  end
  return found
::method module_version
  return "0.1-dev18"
::method module_lastChanged
  return "2027-01-01"

/* The company's device, with the code of a key in place of its own.          */
::class NotNotesKeyedDevice public
::method init
  expose device code
  use strict arg device, code
::attribute code get
::method origin
  expose device
  return device~origin
::method nodes
  expose device
  return device~nodes
::method canShare
  return .true
::method module_version
  return "0.1-dev18"
::method module_lastChanged
  return "2027-01-01"

/* ---- one person's own work ---------------------------------------------------- */
/* In an application that assigns work (a field of the kind ASSIGNED) a key   */
/* with the scope OWN gets                                                    */
/*   - what is assigned to its person, or has that person in a PERSON field;  */
/*   - what refers to something assigned to them, and what refers to that;    */
/*   - what all of these refer to (the site of a job, but not its other jobs);*/
/*   - the documents of forms that have nothing to do with assigned work.     */
::class NotNotesOwnWork public
::method of class
  use strict arg workspace, nodeId, person
  design = workspace~application~design
  /* the forms: which refer to which, and which name a person                 */
  assigns = .set~new
  names = .directory~new                              -- form -> its fields with a person
  toward = .directory~new                             -- form -> forms it refers to, both ways
  do form over design~forms
    toward[form~name] = .set~new
  end
  do form over design~forms
    names[form~name] = .directory~new
    do field over form~fields
      if field~type == "ASSIGNED" then assigns~put(form~name)
      if field~type == "ASSIGNED" | field~type == "PERSON" then names[form~name][field~name~upper] = field~type
      if field~type == "REFERENCE" then do
        target = field~target
        if toward~hasIndex(target) then do
          toward[form~name]~put(target)
          toward[target]~put(form~name)
        end
      end
    end
  end
  bound = self~reach(assigns, toward)
  /* the documents */
  documents = workspace~node(nodeId)~rtoExportState["documents"]
  refersTo = .directory~new
  referredBy = .directory~new
  found = .set~new
  assigned = .set~new
  do document over documents
    documentId = document["documentId"]
    refersTo[documentId] = .set~new
    if \bound~hasIndex(document["formName"]) then found~put(documentId)
    do link over document["links"]
      target = link["documentId"]
      refersTo[documentId]~put(target)
      if \referredBy~hasIndex(target) then referredBy[target] = .set~new
      referredBy[target]~put(documentId)
    end
    people = names[document["formName"]]
    if people == .nil then iterate
    do field over document["fields"]
      if \people~hasIndex(field["name"]) then iterate
      if \field["value"]~isA(.Directory) then iterate
      if field["value"]["kind"] \== "STRING" then iterate
      if field["value"]["hex"]~x2c~strip~upper \== person then iterate
      found~put(documentId)
      if people[field["name"]] == "ASSIGNED" then assigned~put(documentId)
    end
  end
  found = found~union(self~reach(assigned, referredBy))
  return self~reach(found, refersTo)
/* Everything that can be come to from these, and these.                      */
::method reach private class
  use strict arg from, ways
  seen = .set~new
  waiting = .queue~new
  do item over from
    waiting~queue(item)
  end
  do while \waiting~isEmpty
    item = waiting~pull
    if seen~hasIndex(item) then iterate
    seen~put(item)
    if \ways~hasIndex(item) then iterate
    do next over ways[item]
      waiting~queue(next)
    end
  end
  return seen
::method module_version class
  return "0.1-dev18"
::method module_lastChanged class
  return "2027-01-01"

/* ---- a caller whose key is known: what NotNotesWaiting asks of a desk ------ */
::class NotNotesCaller public
::method init
  expose company key reason
  use strict arg company, key
  reason = ""
::attribute company get
::attribute key get
::attribute reason get
::method nodeId
  expose company
  return company~workspace~nodeIds[1]
::method prove
  expose key
  use strict arg text
  return .NotNotesCopy~hmac(key~code, "notNotes wire" text)
::method only private                -- what this key is given; .nil: everything
  expose company key
  use strict arg nodeId
  if key~scope == "ALL" then return .nil
  return .NotNotesOwnWork~of(company~workspace, nodeId, key~person)
::method ask private                 -- the answer, or the value for a failure, with a reason
  expose company key reason
  use strict arg message, arguments, otherwise
  signal on syntax name refused
  return company~workspace~with(key, message, arguments)
refused:
  reason = .NotNotesWire~reasonIn(condition("O"))
  return otherwise
::method inventory
  use strict arg nodeId
  return self~ask("INVENTORY", .array~of(nodeId), "")
::method partsFor
  expose key
  use strict arg nodeId, theirs
  return self~ask("PARTSFOR", .array~of(nodeId, theirs, key~person, self~only(nodeId)), .nil)
::method giveCopyText
  expose key
  use strict arg nodeId
  return self~ask("GIVECOPYTEXT", .array~of(nodeId, key~person, self~only(nodeId), ("KEY" key~person key~roles~makeString("L", " "))~strip), "")
::method takeCopyText
  expose key
  use strict arg nodeId, text
  report = self~ask("TAKECOPYTEXT", .array~of(nodeId, text, key~person), .nil)
  if report == .nil then return .nil
  return .NotNotesReplicated~new(report~firstId, report~secondId, report~summary, report~conflicts, report~total("CREATED") + report~total("UPDATED"), report~remark)
::method noteSent                    -- a server sends nothing by itself
  use strict arg theirs
::method module_version
  return "0.1-dev18"
::method module_lastChanged
  return "2027-01-01"

/* ---- one call ------------------------------------------------------------------ */
::class NotNotesServerCall public subclass NotNotesWaiting
::method init
  expose server found
  use strict arg server
  found = .nil
  self~init:super(.nil, "")
::method deskFor unguarded
  expose server found
  use strict arg badge
  found = server~callerFor(badge)
  if found == .nil then call SysSleep 1          -- guessing is slow
  return found
::method nodeFor unguarded
  use strict arg ours
  return ours~nodeId
::method barred unguarded
  use strict arg ours
  if ours~key~state \== "GOOD" then return "CANCELLED"
  return ours~company~state
/* In an activity of its own.                                                 */
::method answer unguarded
  expose server found
  use strict arg wire, from
  reply
  signal on any name over
  self~one(wire)
  who = "nobody known"
  if found \== .nil then who = found~company~name found~key~person found~key~badge
  notNotesLogger()~info("call from" from || "," who || ":" self~said)
over:
  server~gone
::method module_version
  return "0.1-dev18"
::method module_lastChanged
  return "2027-01-01"

/* ---- the server ------------------------------------------------------------- */
::class NotNotesServer public
::constant MOST_CALLS 40             -- at one time; the next one waits in the queue

::method init
  expose root companies calls stopped
  use strict arg root
  companies = .directory~new
  calls = 0
  stopped = .false
::attribute root get
::method company guarded             -- one object for each, as long as the server runs
  expose root companies
  use strict arg name
  if \companies~hasIndex(name) then companies[name] = .NotNotesCompany~new(root, name)
  return companies[name]
::method names
  expose root
  found = .array~new
  call SysFileTree root || "/*", "FOUND.", "DO"
  do i = 1 to found.0
    name = found.i~substr(found.i~lastPos("/") + 1)
    if .NotNotesCompany~new(root, name)~exists then found~append(name)
  end
  return found~sort
/* Everything of every company into a new folder beside or elsewhere, while   */
/* it serves: each file is whole, as it is written beside and renamed.        */
::method backup
  expose root
  use strict arg target
  stamp = .DateTime~new~isoDate~left(19)~changeStr(":", "-")
  place = target || "/notNotes-" || stamp
  call SysMkDir target
  if SysMkDir(place) \= 0 then raise syntax 93.900 array ("This folder could not be made:" place)
  address system 'chmod 700 "' || place || '" 2>/dev/null'
  count = 0
  do name over self~names
    count += self~copyFolder(root || "/" || name, place || "/" || name)
  end
  return .array~of(place, count)
::method copyFolder private
  use strict arg from, to
  call SysMkDir to
  address system 'chmod 700 "' || to || '" 2>/dev/null'
  count = 0
  call SysFileTree from || "/*", "FOUND.", "FO"
  do i = 1 to found.0
    name = filespec("name", found.i)
    if name~endsWith(".new") | name~endsWith(".old") then iterate   -- being written now
    if SysFileCopy(found.i, to || "/" || name) \= 0 then raise syntax 93.900 array ("This file could not be copied:" found.i)
    count += 1
  end
  call SysFileTree from || "/*", "FOLDER.", "DO"
  do i = 1 to folder.0
    count += self~copyFolder(folder.i, to || "/" || filespec("name", folder.i))
  end
  return count
::method callerFor                   -- .nil: nobody has that key
  use strict arg badge
  if badge~length \= 16 | \badge~datatype("X") then return .nil
  do name over self~names
    company = self~company(name)
    key = company~key(badge)
    if key \== .nil then return .NotNotesCaller~new(company, key)
  end
  return .nil
::method gone unguarded
  self~count(-1)
::method count private guarded
  expose calls
  use strict arg change = 0
  calls += change
  return calls
::method stop unguarded
  expose stopped
  stopped = .true
::method serve unguarded
  expose stopped
  server = .Socket~new
  server~setOption("SO_REUSEADDR", 1)
  if server~bind(.InetAddress~new("INADDR_ANY", .NotNotesWire~port)) = -1 | server~listen(20) = -1 then
    raise syntax 93.900 array ("The port" .NotNotesWire~port "is in use on this computer.")
  notNotesLogger()~info("the server waits at port" .NotNotesWire~port "for" self~names~makeString("L", ", "))
  do until stopped
    if self~count >= self~MOST_CALLS then do
      call SysSleep .5
      iterate
    end
    ready = .array~of(server)
    if server~select(ready, .array~new, .array~new, 1) \== 1 then iterate
    socket = server~accept
    if socket == .nil then iterate
    self~count(1)
    .NotNotesServerCall~new(self)~answer(.NotNotesWire~new(socket), self~addressOf(socket))
  end
  server~close
  notNotesLogger()~info("the server stopped.")
::method addressOf private unguarded
  use strict arg socket
  signal on any name unknown
  return socket~getPeerName~address
unknown:
  return "somewhere"
::method module_version
  return "0.1-dev18"
::method module_lastChanged
  return "2027-01-01"

::requires "NotNotesWire.cls"
::requires "NotNotesTemplates.cls"
::requires "NotNotesCopy.cls"
::requires "NotNotesSignIn.cls"
::requires "NotNotesLog.cls"
