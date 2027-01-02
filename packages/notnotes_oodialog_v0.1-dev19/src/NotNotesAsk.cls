/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesAsk.cls: plain words to something notNotes does.  What was meant   */
/* is settled by the estate's Intention Service (oorexx_intention_service,    */
/* ChatGPT, unchanged): its policies ask for what is missing, offer a choice  */
/* when two things were possible, and want a yes before anything is written.  */
/* Here is what it needs from notNotes: a provider that reads the words with  */
/* the application's own forms, fields, choices, people and documents (asked  */
/* anew each time), and what to do when an intention is ready.  All of it     */
/* goes through NotNotesDesk, so asking gets nobody more than their buttons   */
/* do.                                                                        */

/* ---- what a screen gets back --------------------------------------------- */
/* kind: SAY    only text to show                                            */
/*       ASK    a question; the next words are its answer (choices may help)  */
/*       VIEW   show a view (viewId, condition, filter)                       */
/*       OPEN   open a document (documentId); NEW make one (definitionId)     */
/*       JOURNAL show the journal of documentId; REPLICATED; SAVED; FILE      */
::class NotNotesAnswer public
::method init
  expose kind text values
  use strict arg kind, text, values = (.directory~new)
::attribute kind get
::attribute text get
::method value
  expose values
  use strict arg name
  value = values[name~upper]
  if value == .nil then return ""
  return value
::method choices                    -- texts a person can touch as an answer
  expose values
  if values~hasIndex("CHOICES") then return values["CHOICES"]
  return .array~new
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the reader of words -------------------------------------------------- */
::class NotNotesWordReader public
::method init
  expose desk
  use strict arg desk
::attribute nodeId unguarded
::method name
  return "NOTNOTES"

::method propose
  expose desk
  use arg service, text
  offered = .array~new
  design = desk~design
  if design == .nil then return offered
  self~nodeId = self~nodeId
  words = " " || text~translate(" ", ",?!;")~space || " "
  low = words~lower
  document = .nil
  named = desk~findNamed(self~nodeId, text)
  if named~items > 0 then document = named[1]
  form = self~formIn(design, low)

  /* what is done to one document */
  outcome = ""
  if self~has(low, "approve agree accept") then outcome = "APPROVED"
  if self~has(low, "reject refuse decline") then outcome = "REJECTED"
  if outcome \== "" then do
    proposal = .IntentionProposal~new("DECIDE_DOCUMENT", 96, "NOTNOTES", .true, "a decision word")
    proposal~putSlot("OUTCOME", outcome, .true)
    self~putDocument(proposal, document)
    offered~append(proposal)
    return offered
  end
  if self~has(low, "refer pass forward") then do
    proposal = .IntentionProposal~new("REFER_DOCUMENT", 96, "NOTNOTES", .true, "a word for passing on")
    self~putDocument(proposal, document)
    do person over desk~people
      if low~pos(" " || person~id~lower || " ") > 0 | low~pos(" " || person~name~lower || " ") > 0 then proposal~putSlot("PERSON", person~id, .true)
    end
    offered~append(proposal)
    return offered
  end
  if self~has(low, "set change make") & low~pos(" to ") > 0 & document \== .nil then do
    field = self~fieldIn(design~form(document~cells[2]), low, document~cells[1])
    if field \== .nil then do
      proposal = .IntentionProposal~new("SET_FIELD", 96, "NOTNOTES", .true, "a field and a value")
      self~putDocument(proposal, document)
      proposal~putSlot("FIELD", field~name, .true)
      value = words~substr(low~lastPos(" to ") + 4)~strip
      if field~type == "CHOICE" then do choice over field~choices
        if choice~caselessEquals(value) then value = choice
      end
      if value \== "" then proposal~putSlot("VALUE", value, .true)
      offered~append(proposal)
      return offered
    end
  end
  if self~has(low, "print pdf") then do
    proposal = .IntentionProposal~new("PRINT_DOCUMENT", 95, "NOTNOTES", .true, "a word for printing")
    self~putDocument(proposal, document)
    offered~append(proposal)
    return offered
  end
  if self~has(low, "history journal changed who") then do
    proposal = .IntentionProposal~new("SHOW_JOURNAL", 94, "NOTNOTES", .true, "a word for the journal")
    if document \== .nil then self~putDocument(proposal, document)
    offered~append(proposal)
    return offered
  end
  if self~has(low, "why explain") & document \== .nil then do
    proposal = .IntentionProposal~new("EXPLAIN_DOCUMENT", 95, "NOTNOTES", .true, "a word for why")
    self~putDocument(proposal, document)
    offered~append(proposal)
    return offered
  end

  /* what needs no document */
  if self~has(low, "replicate synchronise synchronize sync") then do
    offered~append(.IntentionProposal~new("REPLICATE", 97, "NOTNOTES", .true, "a word for replication"))
    return offered
  end
  if self~has(low, "new create add write") & form \== .nil then do
    proposal = .IntentionProposal~new("NEW_DOCUMENT", 95, "NOTNOTES", .true, "a form and a word for new")
    proposal~putSlot("FORM", form~name, .true)
    offered~append(proposal)
    return offered
  end
  if low~pos("waiting") > 0 | low~pos("to approve") > 0 | low~pos("needs approval") > 0 | low~pos("need approval") > 0 then do
    proposal = .IntentionProposal~new("SHOW_VIEW", 95, "NOTNOTES", .true, "waiting for approval")
    proposal~putSlot("VIEW", .NotNotesWorkspace~WAITING, .true)
    offered~append(proposal)
    return offered
  end
  if low~pos("referred to me") > 0 then do
    proposal = .IntentionProposal~new("SHOW_VIEW", 95, "NOTNOTES", .true, "referred to me")
    proposal~putSlot("VIEW", .NotNotesWorkspace~REFERRED, .true)
    offered~append(proposal)
    return offered
  end
  view = self~viewOf(design, form, low)
  if view \== .nil then do
    form = design~form(view~form)
    export = self~has(low, "export spreadsheet excel")
    if export then proposal = .IntentionProposal~new("EXPORT_VIEW", 95, "NOTNOTES", .true, "a word for a spreadsheet")
    else proposal = .IntentionProposal~new("SHOW_VIEW", 93, "NOTNOTES", .true, "the name of a form or a view")
    proposal~putSlot("VIEW", view~identity, .true)
    proposal~putSlot("CONDITION", self~conditionIn(form, low), .true)
    target = self~linkedIn(design, form, named)
    if target \== "" then proposal~putSlot("FILTER", target, .true)
    offered~append(proposal)
    return offered
  end
  if document \== .nil then do
    proposal = .IntentionProposal~new("OPEN_DOCUMENT", 92, "NOTNOTES", .true, "the name of a document")
    self~putDocument(proposal, document)
    offered~append(proposal)
  end
  return offered

::method has private
  use strict arg low, wanted
  do word over wanted~makeArray(" ")
    if low~pos(" " || word || " ") > 0 then return .true
  end
  return .false
::method putDocument private
  use strict arg proposal, document
  if document == .nil then return
  proposal~putSlot("DOCUMENT", document~documentId, .true)
  proposal~putSlot("LABEL", document~cells[1], .true)

/* The form whose name is in the words, one or many; the longest name wins;   */
/* the last word of a name of several will do ("orders" for Sales Order).     */
::method formIn private
  use strict arg design, low
  best = .nil
  length = 0
  do form over design~forms
    do name over .array~of(form~name~lower, form~name~word(form~name~words)~lower)
      do said over .array~of(name, name || "s", name || "es", self~many(name))
        if low~pos(" " || said || " ") > 0 & said~length > length then do
          best = form
          length = said~length
        end
      end
    end
  end
  return best
::method many private
  use strict arg name
  if name~right(1) == "y" then return name~left(name~length - 1) || "ies"
  return name || "s"

/* The view named in the words; else the first one that lists the form.      */
::method viewOf private
  use strict arg design, form, low
  do view over design~views
    if low~pos(" " || view~name~lower || " ") > 0 then return view
  end
  if form == .nil then return .nil
  do view over design~views
    if view~form~caselessEquals(form~name) then return view
  end
  return .nil

/* The field named in the words, beside the document's own name.             */
::method fieldIn private
  use strict arg form, low, label
  if form == .nil then return .nil
  low = low~changeStr(label~lower, " ")
  low = low~left(low~lastPos(" to "))
  best = .nil
  length = 0
  do field over form~fields
    do name over .array~of(field~label~lower, field~name~lower)
      if name~length > length then if low~pos(" " || name || " ") > 0 then do
        best = field
        length = name~length
      end
    end
  end
  return best

/* The words as a rule: "over 1000" "urgent" "on hold" "due before 2027-01-31"*/
::method conditionIn private
  use strict arg form, low
  parts = .array~new
  number = .nil
  do field over form~fields
    if field~type == "NUMBER" | field~type == "READING" | field~type == "COMPUTED" then do
      if number == .nil then number = field
      if low~pos(" " || field~label~lower || " ") > 0 then number = field
    end
    if field~type == "COMPUTED" then if low~pos(" " || number~label~lower || " ") = 0 then number = field
    if field~type == "YESNO" then do
      if low~pos(" not " || field~label~lower || " ") > 0 then parts~append(field~name "= 0")
      else if low~pos(" " || field~label~lower || " ") > 0 then parts~append(field~name "= 1")
    end
    if field~type == "CHOICE" then do choice over field~choices
      if low~pos(" " || choice~lower || " ") = 0 then iterate
      path = field~name || "." || .NotNotesRuleBook~word(choice)
      if low~pos(" not " || choice~lower || " ") > 0 then parts~append(path "= 0")
      else parts~append(path "= 1")
    end
  end
  if number \== .nil then do pair over .array~of("over >", "above >", "more than >", "at least >=", "under <", "below <", "less than <", "at most <=")
    sign = pair~word(pair~words)
    words = pair~subWord(1, pair~words - 1)
    at = low~pos(" " || words || " ")
    if at = 0 then iterate
    amount = low~substr(at + words~length + 2)~word(1)
    path = number~name
    if number~type == "READING" then if sign~left(1) == ">" then path = path || ".least"
    else path = path || ".most"
    if amount~datatype("N") then parts~append(path sign amount)
  end
  if parts~items = 0 then return ""
  return parts~makeString("L", " and ")

/* "requests from Caledonian ...": the name of a document this form points at */
::method linkedIn private
  use strict arg design, form, named
  do row over named
    do field over form~fields
      if field~type \== "REFERENCE" then iterate
      if field~target~caselessEquals(row~cells[2]) then return row~cells[1]
    end
  end
  return ""
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the line itself ------------------------------------------------------ */
::class NotNotesAsk public
::method init
  expose desk service reader
  use strict arg desk
  service = .IntentionService~new
  service~registerBucket("LOOK", .IntentionBucketPolicy~new("FLEXIBLE", 60, 12, .false, .true))
  service~registerBucket("WRITE", .IntentionBucketPolicy~new("EXPLICIT", 70, 12, .true, .false))
  do pair over .array~of("show view", "open document", "new document", "show journal", "explain document", "print document", "export view", "replicate")
    service~register(pair, self, "LOOK")
  end
  do pair over .array~of("decide document", "refer document", "set field")
    service~register(pair, self, "WRITE")~requireSlot("DOCUMENT", "Which document?", .true)
  end
  service~registration("REFER_DOCUMENT")~requireSlot("PERSON", "Who should decide it?", .true)
  service~registration("SET_FIELD")~requireSlot("VALUE", "What should it say?", .true)
  service~registration("PRINT_DOCUMENT")~requireSlot("DOCUMENT", "Which document should be printed?", .true)
  do name over .array~of("DECIDE_DOCUMENT", "REFER_DOCUMENT", "SET_FIELD", "PRINT_DOCUMENT")
    service~registration(name)~slotType("DOCUMENT", "NOTNOTES_DOCUMENT")
  end
  service~registration("REFER_DOCUMENT")~slotType("PERSON", "NOTNOTES_PERSON")
  service~registerSlotResolver("NOTNOTES_DOCUMENT", self)
  service~registerSlotResolver("NOTNOTES_PERSON", self)
  reader = .NotNotesWordReader~new(desk)
  service~registerProvider(reader)

/* Words from a person, on a node: a .NotNotesAnswer.                         */
::method say
  expose service reader
  use strict arg nodeId, text
  reader~nodeId = nodeId
  self~nodeId = nodeId
  if text~strip == "" then return .NotNotesAnswer~new("SAY", self~help)
  decision = service~input(text)
  select case decision~status
    when "READY" then return self~act(decision)
    when "CONFIRM" then return .NotNotesAnswer~new("ASK", self~meaning(decision), self~with("CHOICES", .array~of("Yes", "No")))
    when "CLARIFY" then do
      texts = .array~new
      do choice over decision~choices
        texts~append(choice~index || "." choice~label)
      end
      return .NotNotesAnswer~new("ASK", decision~question, self~with("CHOICES", texts))
    end
    otherwise do
      if text~strip~caselessEquals("no") then return .NotNotesAnswer~new("SAY", "Nothing was done.")
      return .NotNotesAnswer~new("SAY", "I did not understand that." self~help)
    end
  end
::attribute nodeId unguarded
::method forget                     -- leave a question unanswered
  expose service
  service~cancelActiveDecision("USER_CANCEL")
::method help
  expose desk
  design = desk~design
  if design == .nil then return ""
  form = design~forms[design~forms~items]
  return "Try: show" self~class~plural(form~name) || "; new" form~name || "; waiting for approval; replicate."
::method plural class
  use strict arg name
  name = name~lower
  if name~right(1) == "y" then return name~left(name~length - 1) || "ies"
  return name || "s"
::method with private
  use strict arg name, value
  values = .directory~new
  values[name] = value
  return values
::method slot private
  use strict arg decision, name
  slot = decision~slots~at(name)
  if slot == .nil then return ""
  return slot~value~string

/* What a yes would do, said with its own names.                              */
::method meaning private
  use strict arg decision
  label = self~slot(decision, "LABEL")
  if label == "" then label = self~slot(decision, "DOCUMENT")
  select case decision~registration~id
    when "DECIDE_DOCUMENT" then do
      word = "Approve"
      if self~slot(decision, "OUTCOME") == "REJECTED" then word = "Reject"
      return word label || "?"
    end
    when "REFER_DOCUMENT" then return "Ask" self~slot(decision, "PERSON") "to decide" label || "?"
    when "SET_FIELD" then return "Set" self~slot(decision, "FIELD") "of" label "to" self~slot(decision, "VALUE") || "?"
    otherwise return decision~question
  end

/* The answer to "Which document?" or "Who?".                                 */
::method resolve
  expose desk
  use arg service, registration, proposal, requirement, text
  found = .array~new
  if requirement~name == "PERSON" then do
    do person over desk~people
      if \person~roles~hasItem("APPROVER") then iterate
      if (" " || text~lower || " ")~pos(" " || person~id~lower || " ") = 0 & (" " || text~lower || " ")~pos(" " || person~name~lower || " ") = 0 then iterate
      found~append(self~candidate("PERSON", person~id, person~name))
    end
    return .IntentionSlotResolution~new(found)
  end
  do row over desk~findNamed(self~nodeId, text)
    found~append(self~candidate("DOCUMENT", row~documentId, row~cells[1]))
  end
  return .IntentionSlotResolution~new(found)
::method candidate private
  use strict arg name, value, label
  made = .IntentionSlotResolutionCandidate~new(label, 100, "notNotes")
  made~putBinding(name, value, .true)
  if name == "DOCUMENT" then made~putBinding("LABEL", label, .true)
  return made

/* An intention that is ready: do it through the desk.                        */
::method act private
  expose desk service
  use strict arg decision
  documentId = self~slot(decision, "DOCUMENT")
  label = self~slot(decision, "LABEL")
  values = .directory~new
  values["DOCUMENTID"] = documentId
  service~dispatch(decision)
  select case decision~registration~id
    when "SHOW_VIEW" then do
      values["VIEWID"] = self~slot(decision, "VIEW")
      values["CONDITION"] = self~slot(decision, "CONDITION")
      values["FILTER"] = self~slot(decision, "FILTER")
      said = values["VIEWID"]
      if said~right(2) == "/1" then said = said~left(said~length - 2)
      if values["CONDITION"] \== "" then said = said "where" values["CONDITION"]
      if values["FILTER"] \== "" then said = said "with" values["FILTER"]
      return .NotNotesAnswer~new("VIEW", said, values)
    end
    when "OPEN_DOCUMENT" then return .NotNotesAnswer~new("OPEN", label, values)
    when "NEW_DOCUMENT" then do
      values["DEFINITIONID"] = self~slot(decision, "FORM") || "/1"
      return .NotNotesAnswer~new("NEW", "A new" self~slot(decision, "FORM"), values)
    end
    when "SHOW_JOURNAL" then return .NotNotesAnswer~new("JOURNAL", label, values)
    when "EXPLAIN_DOCUMENT" then do
      text = ""
      do line over desk~explain(self~nodeId, documentId)
        text = text || line[1] || ":" line[2]
        if line[3] \== "" then text = text "(" || line[3] || ")"
        text = text || .endOfLine
      end
      if text == "" then text = "No rule applies to" label || "."
      return .NotNotesAnswer~new("SAY", text)
    end
    when "REPLICATE" then do
      lines = .array~new
      conflicts = 0
      do report over desk~replicateAll(self~nodeId)
        lines~append(report~summary)
        conflicts += report~conflicts~items
      end
      if desk~code \== "OK" then return .NotNotesAnswer~new("SAY", desk~reason)
      return .NotNotesAnswer~new("REPLICATED", lines~makeString("L", "; "))
    end
    when "PRINT_DOCUMENT" then return self~file(desk~print(self~nodeId, documentId))
    when "EXPORT_VIEW" then return self~file(desk~export(self~nodeId, self~slot(decision, "VIEW"), self~slot(decision, "FILTER"), self~slot(decision, "CONDITION"), "XLSX"))
    when "DECIDE_DOCUMENT" then do
      edit = desk~beginEdit(self~nodeId, documentId)
      if edit == .nil then return .NotNotesAnswer~new("SAY", desk~reason)
      if edit~approvalName == "" then return .NotNotesAnswer~new("SAY", label "asks for no approval.")
      return self~done(desk~decide(self~nodeId, documentId, edit~revision, self~slot(decision, "OUTCOME")), label "is" self~slot(decision, "OUTCOME")~lower || ".", values)
    end
    when "REFER_DOCUMENT" then return self~done(desk~refer(self~nodeId, documentId, self~slot(decision, "PERSON"), "asked by" desk~who~name), self~slot(decision, "PERSON") "was asked to decide" label || ".", values)
    when "SET_FIELD" then do
      edit = desk~beginEdit(self~nodeId, documentId)
      if edit == .nil then return .NotNotesAnswer~new("SAY", desk~reason)
      entry = edit~entry(self~slot(decision, "FIELD"))
      if entry == .nil then return .NotNotesAnswer~new("SAY", label "has no such field.")
      if entry~kind == "FIXED" | entry~kind == "COMPUTED" | entry~kind == "REFERENCE" | entry~kind == "FILE" then return .NotNotesAnswer~new("SAY", entry~label "cannot be set this way.")
      entry~value = self~slot(decision, "VALUE")
      return self~done(desk~commitEdit(edit), entry~label "of" label "is now" entry~value || ".", values)
    end
    otherwise return .NotNotesAnswer~new("SAY", "Nothing was done.")
  end
::method done private
  expose desk
  use strict arg saved, text, values
  if desk~code \== "OK" then return .NotNotesAnswer~new("SAY", desk~reason)
  if saved == .nil then return .NotNotesAnswer~new("SAY", "It says that already.")
  return .NotNotesAnswer~new("SAVED", text, values)
::method file private
  expose desk
  use strict arg name
  if name == "" then return .NotNotesAnswer~new("SAY", desk~reason)
  values = .directory~new
  values["FILE"] = name
  return .NotNotesAnswer~new("FILE", "Written:" name, values)
::method invoke                     -- the service dispatches here; act does the work
  use arg decision
  return decision
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::requires "NotNotesSignIn.cls"
::requires "NotNotesRules.cls"
::requires "IntentionService.cls"
::requires "IntentionProviders.cls"
