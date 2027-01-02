/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesDesign.cls: an application as data that people can change: its     */
/* forms (document definitions), views and rules.  A design is checked, kept  */
/* as one JSON text (as notNotes keeps its state), and turned into an         */
/* ordinary notNotes ApplicationDefinition.                                   */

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
  return "0.1-dev19"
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
  return "0.1-dev19"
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
  return "0.1-dev19"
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
::method fieldDesign                -- the .NotNotesFieldDesign of a field, or .nil: plain text
  use strict arg definitionIdentity, name
  return .nil
::method rules                      -- a .NotNotesRuleBook, or .nil: no rules
  return .nil
::method design                     -- the .NotNotesDesign it is made from, or .nil
  return .nil
::method people                     -- who may sign in, and as what (READER, EDITOR, APPROVER)
  return .array~of(.NotNotesPerson~new("FIELD", "Field engineer", .array~of("READER", "EDITOR")), -
                   .NotNotesPerson~new("MANAGER", "Manager", .array~of("READER", "EDITOR", "APPROVER")), -
                   .NotNotesPerson~new("AUDITOR", "Auditor", .array~of("READER")))
::method seed                       -- the first documents, made once when no node has a file yet
  use strict arg workspace
  return self
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- one field of a form ------------------------------------------------- */
::class NotNotesFieldDesign public
::constant TYPES "TEXT LONG NUMBER DATE YESNO CHOICE REFERENCE COMPUTED FILE TIME CODE PERSON ASSIGNED READING"
::method init
  expose name label type required choices target
  use strict arg name, label = "", type = "TEXT", required = .false, choices = (.array~new), target = ""
  if label == "" then label = name
  type = type~upper
::attribute name get
::attribute label
::attribute type
::attribute required
::attribute choices                 -- CHOICE: an Array of texts
::attribute target                  -- REFERENCE: the name of a form
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- one form ------------------------------------------------------------ */
::class NotNotesFormDesign public
::method init
  expose name approval fields
  use strict arg name, approval = ""
  fields = .array~new
::attribute name get
::attribute approval                -- the name of the approval its documents ask for; "" none
::attribute fields
::method identity
  expose name
  return name || "/1"
::method add
  expose fields
  use strict arg field
  fields~append(field)
  return self
::method field
  expose fields
  use strict arg wanted
  do field over fields
    if field~name~caselessEquals(wanted) then return field
  end
  return .nil
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- one view ------------------------------------------------------------ */
::class NotNotesViewDesign public
::method init
  expose name form columns sortPath descending totalPath
  use strict arg name, form, columns = (.array~new), sortPath = "", descending = .false, totalPath = ""
::attribute name get
::attribute form
::attribute columns                 -- an Array of (label, path); path is FIELD or REFERENCE.FIELD
::attribute sortPath
::attribute totalPath                -- the column that is added up; "": none
::attribute descending
::method identity
  expose name
  return name || "/1"
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- one business rule, in the rules engine's FEEL profile --------------- */
/* CHECK     true or the document is not saved; message says why              */
/* COMPUTE   its value goes into the field target                             */
/* APPROVAL  true: the document needs its approval                            */
::class NotNotesRuleDesign public
::constant KINDS "CHECK COMPUTE APPROVAL"
::method init
  expose id form kind source target message
  use strict arg id, form, kind, source, target = "", message = ""
  kind = kind~upper
::attribute id get
::attribute form
::attribute kind
::attribute source
::attribute target
::attribute message
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the design ---------------------------------------------------------- */
::class NotNotesDesign public
::constant SCHEMA "notnotes.design/1"
::method init
  expose title about forms views rules revision
  use strict arg title, about = ""
  forms = .array~new
  views = .array~new
  rules = .array~new
  revision = 1
::attribute title
::attribute about
::attribute forms get
::attribute views get
::attribute rules get
::attribute revision
::method form
  expose forms
  use strict arg wanted
  do form over forms
    if form~name~caselessEquals(wanted) then return form
    if form~identity~caselessEquals(wanted) then return form
  end
  return .nil
::method view
  expose views
  use strict arg wanted
  do view over views
    if view~name~caselessEquals(wanted) then return view
    if view~identity~caselessEquals(wanted) then return view
  end
  return .nil
::method rule
  expose rules
  use strict arg wanted
  do rule over rules
    if rule~id~caselessEquals(wanted) then return rule
  end
  return .nil
::method rulesOf
  expose rules
  use strict arg formName, kind = ""
  found = .array~new
  do rule over rules
    if \rule~form~caselessEquals(formName) then iterate
    if kind \== "" then if rule~kind \== kind then iterate
    found~append(rule)
  end
  return found
/* "Sales Order" -> "SalesOrder": names the application's files.              */
::method fileKey
  expose title
  key = ""
  do i = 1 to title~length
    c = title~subChar(i)
    if c~datatype("A") then key ||= c
  end
  return key

/* What is wrong with the design, as sentences; an empty Array: nothing.      */
::method problems
  expose title forms views rules
  found = .array~new
  if self~fileKey == "" then found~append("The application needs a name with letters or digits in it.")
  if forms~items = 0 then found~append("The application has no form.")
  seen = .set~new
  do form over forms
    if form~name~strip == "" | form~name~pos("/") > 0 then found~append("A form needs a name without a / in it.")
    if seen~hasIndex(form~name~upper) then found~append("There are two forms named" form~name || ".")
    seen~put(form~name~upper)
    if form~fields~items = 0 then found~append("The form" form~name "has no field.")
    names = .set~new
    do field over form~fields
      why = .NotNotesRuleBook~badFieldName(field~name)
      if why \== "" then found~append(form~name || ":" why)
      if names~hasIndex(field~name~upper) then found~append(form~name "has two fields named" field~name || ".")
      names~put(field~name~upper)
      if .NotNotesFieldDesign~TYPES~wordPos(field~type) = 0 then found~append(form~name || "." || field~name "has no type notNotes knows:" field~type || ".")
      if field~type == "CHOICE" & field~choices~items = 0 then found~append(form~name || "." || field~name "is a choice with nothing to choose.")
      if field~type == "REFERENCE" then if self~form(field~target) == .nil then found~append(form~name || "." || field~name "points at the form" field~target || ", which is not there.")
    end
  end
  seen = .set~new
  do view over views
    if view~name~strip == "" | view~name~pos("/") > 0 then found~append("A view needs a name without a / in it.")
    if seen~hasIndex(view~name~upper) then found~append("There are two views named" view~name || ".")
    seen~put(view~name~upper)
    form = self~form(view~form)
    if form == .nil then do
      found~append("The view" view~name "shows the form" view~form || ", which is not there.")
      iterate
    end
    if view~columns~items = 0 then found~append("The view" view~name "has no column.")
    do column over view~columns
      if \self~pathIsGood(form, column[2]) then found~append("The view" view~name "has a column for" column[2] || ", which the form" form~name "does not have.")
    end
    if view~totalPath \== "" then do
      shown = .false
      do column over view~columns
        if column[2] == view~totalPath then shown = .true
      end
      if \shown then found~append("The view" view~name "adds up" view~totalPath || ", which is not one of its columns.")
      else if \self~isNumber(form, view~totalPath) then found~append("The view" view~name "adds up" view~totalPath || ", which is not a number.")
    end
    if view~sortPath \== "" then if \self~pathIsGood(form, view~sortPath) then found~append("The view" view~name "is sorted by" view~sortPath || ", which the form" form~name "does not have.")
  end
  seen = .set~new
  do rule over rules
    if rule~id~strip == "" then found~append("A rule needs a name.")
    if seen~hasIndex(rule~id~upper) then found~append("There are two rules named" rule~id || ".")
    seen~put(rule~id~upper)
    form = self~form(rule~form)
    if form == .nil then do
      found~append("The rule" rule~id "is for the form" rule~form || ", which is not there.")
      iterate
    end
    if .NotNotesRuleDesign~KINDS~wordPos(rule~kind) = 0 then found~append("The rule" rule~id "has no kind notNotes knows:" rule~kind || ".")
    if rule~kind == "COMPUTE" then do
      field = form~field(rule~target)
      if field == .nil then found~append("The rule" rule~id "fills" rule~target || ", which the form" form~name "does not have.")
      else if field~type \== "COMPUTED" then found~append("The rule" rule~id "fills" rule~target || ", which is not a computed field.")
    end
    if rule~kind == "CHECK" & rule~message~strip == "" then found~append("The rule" rule~id "needs a message that says what is wrong.")
    if rule~kind == "APPROVAL" & form~approval == "" then found~append("The rule" rule~id "asks for an approval, and the form" form~name "names none.")
    check = .NotNotesRuleBook~checkSource(self, rule~form, rule~kind, rule~source)
    if check~status \== "VALID" then found~append("The rule" rule~id || ":" check~text)
  end
  return found

/* "" when a field may have this name (the rules decide: they name fields).   */
::method badFieldName class
  use strict arg name
  return .NotNotesRuleBook~badFieldName(name)
::method pathIsGood private
  use strict arg form, path
  parse var path first "." rest
  field = form~field(first)
  if field == .nil then return .false
  if rest == "" then return .true
  if field~type \== "REFERENCE" then return .false
  target = self~form(field~target)
  if target == .nil then return .false
  return target~field(rest) \== .nil

/* ---- to and from its text ------------------------------------------------ */
::method toText
  expose title about forms views rules revision
  d = .directory~new
  d["schema"] = self~SCHEMA
  d["title"] = title
  d["about"] = about
  d["revision"] = revision
  list = .array~new
  do form over forms
    f = .directory~new
    f["name"] = form~name
    f["approval"] = form~approval
    fields = .array~new
    do field over form~fields
      one = .directory~new
      one["name"] = field~name
      one["label"] = field~label
      one["type"] = field~type
      if field~required then one["required"] = "yes"
      if field~choices~items > 0 then one["choices"] = field~choices~copy
      if field~target \== "" then one["target"] = field~target
      fields~append(one)
    end
    f["fields"] = fields
    list~append(f)
  end
  d["forms"] = list
  list = .array~new
  do view over views
    v = .directory~new
    v["name"] = view~name
    v["form"] = view~form
    columns = .array~new
    do column over view~columns
      c = .directory~new
      c["label"] = column[1]
      c["path"] = column[2]
      columns~append(c)
    end
    v["columns"] = columns
    v["sort"] = view~sortPath
    if view~totalPath \== "" then v["total"] = view~totalPath
    if view~descending then v["descending"] = "yes"
    list~append(v)
  end
  d["views"] = list
  list = .array~new
  do rule over rules
    r = .directory~new
    r["id"] = rule~id
    r["form"] = rule~form
    r["kind"] = rule~kind
    r["source"] = rule~source
    if rule~target \== "" then r["target"] = rule~target
    if rule~message \== "" then r["message"] = rule~message
    list~append(r)
  end
  d["rules"] = list
  return .json~new~toJSON(d)

::method fromText class
  use strict arg text
  d = .json~new~fromJSON(text)
  if \d~isA(.directory) then raise syntax 93.900 array ("this is not a notNotes design")
  if d["schema"] \== self~SCHEMA then raise syntax 93.900 array ("this is not a notNotes design that this version reads")
  design = self~new(self~text(d, "title"), self~text(d, "about"))
  revision = self~text(d, "revision")
  if revision~datatype("W") then design~revision = revision
  do f over self~list(d, "forms")
    form = .NotNotesFormDesign~new(self~text(f, "name"), self~text(f, "approval"))
    do one over self~list(f, "fields")
      choices = .array~new
      do choice over self~list(one, "choices")
        choices~append(choice~string)
      end
      form~add(.NotNotesFieldDesign~new(self~text(one, "name"), self~text(one, "label"), self~text(one, "type"), self~text(one, "required") == "yes", choices, self~text(one, "target")))
    end
    design~forms~append(form)
  end
  do v over self~list(d, "views")
    columns = .array~new
    do c over self~list(v, "columns")
      columns~append(.array~of(self~text(c, "label"), self~text(c, "path")))
    end
    design~views~append(.NotNotesViewDesign~new(self~text(v, "name"), self~text(v, "form"), columns, self~text(v, "sort"), self~text(v, "descending") == "yes", self~text(v, "total")))
  end
  do r over self~list(d, "rules")
    design~rules~append(.NotNotesRuleDesign~new(self~text(r, "id"), self~text(r, "form"), self~text(r, "kind"), self~text(r, "source"), self~text(r, "target"), self~text(r, "message")))
  end
  return design
::method text private class
  use strict arg from, key
  value = from[key]
  if value == .nil then return ""
  return value~string
::method list private class
  use strict arg from, key
  value = from[key]
  if value == .nil then return .array~new
  if \value~isA(.array) then raise syntax 93.900 array ("the design's" key "are not a list")
  return value
::method plural class
  use strict arg name
  if "aeiou"~pos(name~right(2)~left(1)~lower) = 0 & name~right(1)~lower == "y" then return name~left(name~length - 1) || "ies"
  if name~right(1)~lower == "s" then return name
  return name || "s"
::method copy
  return self~class~fromText(self~toText)

/* Is FIELD or REFERENCE.FIELD of a form a number?                            */
::method isNumber
  use strict arg form, path
  parse var path first "." second
  if form == .nil then return .false
  field = form~field(first)
  if field == .nil then return .false
  if second \== "" then do
    target = self~form(field~target)
    if target == .nil then return .false
    field = target~field(second)
    if field == .nil then return .false
  end
  return field~type == "NUMBER" | field~type == "COMPUTED"

/* ---- the notNotes definition --------------------------------------------- */
::method definition
  expose title forms views
  made = .ApplicationDefinition~new(title, "1")
  do form over forms
    document = .DocumentDefinition~new(form~name, "1")
    do field over form~fields
      if field~type == "REFERENCE" then added = document~field(field~name, .FromReference~new(.Document~type(field~target)))
      else if field~type == "FILE" then added = document~field(field~name, .FromExternalDocument~new)
      else added = document~field(field~name)
      added~semanticType(field~type)
      if field~type == "COMPUTED" then added~computed(.true)
    end
    made~addDocumentDefinition(document)
  end
  do view over views
    shown = .ViewDefinition~new(view~name, "1", .Document~type(view~form))
    do column over view~columns
      shown~column(column[1], column[2])
    end
    if view~sortPath \== "" then do
      direction = "ASC"
      if view~descending then direction = "DESC"
      shown~sortBy(view~sortPath, direction)
    end
    made~addViewDefinition(shown)
  end
  return made~seal
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- an application made from a design ----------------------------------- */
::class NotNotesDesignedApplication public subclass NotNotesApplication
::method init
  expose design definition book
  use strict arg design
  definition = design~definition
  book = .NotNotesRuleBook~new(design)
::attribute design get
::method definition
  expose definition
  return definition
::method fileKey
  expose design
  return design~fileKey
::method readsUnnamedFiles          -- only the first application ever had such files
  expose design
  return design~fileKey == "ServiceSalesTracker"
::method forms
  expose design
  made = .array~new
  do form over design~forms
    shown = .NotNotesForm~new(form~identity, form~name)
    do field over form~fields
      shown~field(field~name, field~label)
    end
    made~append(shown)
  end
  return made
::method fieldDesign
  expose design
  use strict arg definitionIdentity, name
  form = design~form(definitionIdentity)
  if form == .nil then return .nil
  return form~field(name)
::method composeFor
  expose design
  use strict arg viewIdentity
  view = design~view(viewIdentity)
  if view == .nil then return ""
  form = design~form(view~form)
  if form == .nil then return ""
  return form~identity
::method approvalFor
  expose design
  use strict arg definitionIdentity
  form = design~form(definitionIdentity)
  if form == .nil then return ""
  return form~approval
::method rules
  expose book
  return book
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::requires "NotNotesRules.cls"
::requires "json.cls"
