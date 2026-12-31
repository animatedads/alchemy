/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesRuleChart.cls: a rule as a flow chart: its questions, each with a  */
/* yes and a no, and what it comes to; and, for one document, the way that    */
/* document took.  The rules engine parses the rule and says which parts it   */
/* looked at; here they are only put in the order a person reads them.        */
/* Nothing in this file needs ooDialog.                                       */

::class NotNotesChartNode public
::method init
  expose id kind text state
  use strict arg id, kind, text, state = ""
::attribute id get
::attribute kind get                -- START END STEP DECISION, as OodFlowNode has them
::attribute text get
::attribute state                   -- "", VISITED, or FAILED: something it needs is empty

::class NotNotesChartEdge public
::method init
  expose from to label taken
  use strict arg from, to, label, taken = .false
::attribute from get
::attribute to get
::attribute label get               -- Yes, No or ""
::attribute taken

::class NotNotesRuleChart public
::attribute nodes get
::attribute edges get

/* rule: with form, kind, source, target, message.  names: the names of its   */
/* form.  reader, outcome: of one document, or .nil for the rule alone.       */
::method init
  expose nodes edges names reader rule root evaluated
  use strict arg rule, names, bindings, start, reader = .nil, outcome = .nil
  nodes = .array~new
  edges = .array~new
  evaluated = .array~new
  found = .FeelExpressionPlugin~new~validate(rule~source, bindings)
  if found~status \== "VALID" then return
  root = found~root
  if outcome \== .nil then evaluated = outcome~trace
  self~add("S", "START", self~folded(start))
  if root~kind == "BOOLEAN" then first = self~question(root, "T", "F")
  else first = self~working(root)
  self~join("S", first, "")
  if outcome \== .nil then self~walk(outcome)

/* The node where a true-or-false part begins, given where true and false go. */
::method question private
  expose rule
  use strict arg part, yes, no
  select
    when part~op == "group" then return self~question(part~children[1], yes, no)
    when part~op == "not" then return self~question(part~children[1], no, yes)
    when part~op == "and" then return self~question(part~children[1], self~question(part~children[2], yes, no), no)
    when part~op == "or" then return self~question(part~children[1], yes, self~question(part~children[2], yes, no))
    when part~op == "if" then return self~question(part~children[1], self~question(part~children[2], yes, no), self~question(part~children[3], yes, no))
    when part~op == "literal" then do
      if part~value then return self~ending(yes)
      return self~ending(no)
    end
    otherwise nop
  end
  parse value self~asked(part) with turned text
  if turned then parse value no yes with yes no
  self~add(part~id, "DECISION", self~folded(text) || self~valuesOf(part))
  self~join(part~id, self~ending(yes), "Yes")
  self~join(part~id, self~ending(no), "No")
  return part~id

/* The node where the working out of a number begins.                         */
::method working private
  expose rule names
  use strict arg part
  if part~op == "group" then if part~children[1]~op == "if" then return self~working(part~children[1])
  if part~op == "if" then return self~question(part~children[1], self~working(part~children[2]), self~working(part~children[3]))
  target = rule~target
  do name over names
    if name~path == target then target = name~label
  end
  if target == "" then target = "The number"
  self~add(part~id, "STEP", self~folded(target "=" self~worded(part)) || self~valuesOf(part))
  self~join(part~id, self~ending("E"), "")
  return part~id

/* What the rule comes to; made when something first leads there.             */
::method ending private
  expose rule nodes
  use strict arg id
  if id \== "T" & id \== "F" & id \== "E" then return id
  do node over nodes
    if node~id == id then return id
  end
  select
    when id == "E" then text = "Filled in"
    when rule~kind == "APPROVAL" & id == "T" then text = "Approval is asked for"
    when rule~kind == "APPROVAL" then text = "No approval needed"
    when id == "T" then text = "Good"
    when rule~message == "" then text = "Not good"
    otherwise text = "Not good:" rule~message
  end
  self~add(id, "END", self~folded(text))
  return id

/* A comparison as a question.  "Standing.Barred = 0" is a yes-or-no asked    */
/* the other way round: "Standing is Barred?", with yes and no changed.       */
::method asked private
  use strict arg part
  if part~op == "=" & part~children[1]~op == "path" & part~children[2]~op == "literal" then do
    name = self~nameOf(part~children[1]~value)
    value = part~children[2]~value
    if name \== .nil then if "YESNO CHOICE GIVEN"~wordPos(name~how) > 0 & (value == 0 | value == 1) then
      return (value == 0) name~label~changeStr(" (1 is yes)", "") || "?"
  end
  return .false self~worded(part) || "?"

::method nameOf private
  expose names
  use strict arg path
  do name over names
    if name~path == path then return name
  end
  return .nil

/* The part as it is written, with the fields as people know them.           */
::method worded private
  expose rule
  use strict arg part
  words = .array~new
  do token over .FeelExpressionPlugin~new~lex(rule~source~substr(part~start, part~length))
    name = self~nameOf(token[2])
    if name == .nil then words~append(token[2])
    else words~append(name~label~changeStr(" (a date)", ""))
  end
  return words~makeString("L", " ")~changeStr("( ", "(")~changeStr(" )", ")")

/* A second line: what this document has for the fields of the part.          */
::method valuesOf private
  expose rule reader evaluated
  use strict arg part
  if reader == .nil then return ""
  if \evaluated~hasItem(part~id) then return ""
  words = .array~new
  do token over .FeelExpressionPlugin~new~lex(rule~source~substr(part~start, part~length))
    name = self~nameOf(token[2])
    if name == .nil then words~append(token[2])
    else do
      if name~how == "TODAY" then value = .DateTime~today~isoDate~left(10)
      else value = reader~read(name~steps)
      if "YESNO CHOICE GIVEN"~wordPos(name~how) > 0 then do      -- the question says it all; say what is there
        if value == "" then return "0a"x || "(empty)"
        return "0a"x || "(" || self~short(value) || ")"
      end
      if value == "" then value = "(empty)"
      words~append(self~short(value))
    end
  end
  return "0a"x || "(" || words~makeString("L", " ") || ")"
::method short private
  use strict arg text
  text = text~translate("  ", "0d0a"x)
  if text~length > 24 then return text~left(22) || ".."
  return text

/* Lines of about 26 letters: a question is a diamond, and a long one is wide */
::method folded private
  use strict arg text
  lines = ""
  line = ""
  do word over text~makeArray(" ")
    if line \== "" & line~length + word~length >= 26 then do
      lines = lines || line || "0a"x
      line = word
    end
    else line = (line word)~strip
  end
  return lines || line

/* The way a document took: from each question to the next one looked at, and */
/* from the last to what the rule said.                                       */
::method walk private
  expose nodes evaluated rule
  use strict arg outcome
  at = "S"
  self~node("S")~state = "VISITED"
  do id over evaluated
    if self~node(id) == .nil then iterate
    self~take(at, id)
    self~node(id)~state = "VISITED"
    at = id
  end
  if outcome~status \== "OK" then do
    self~node(at)~state = "FAILED"
    return
  end
  last = "E"
  if rule~kind \== "COMPUTE" then do
    last = "F"
    if outcome~value then last = "T"
  end
  if self~node(last) == .nil then return
  self~take(at, last)
  self~node(last)~state = "VISITED"
::method take private
  expose edges
  use strict arg from, to
  ways = .array~new
  do edge over edges
    if edge~from == from & edge~to == to then ways~append(edge)
  end
  if ways~items = 1 then ways[1]~taken = .true          -- two ways to one place: which, the engine does not say
::method node
  expose nodes
  use strict arg id
  do node over nodes
    if node~id == id then return node
  end
  return .nil
::method add private
  expose nodes
  use strict arg id, kind, text
  nodes~append(.NotNotesChartNode~new(id, kind, text))
::method join private
  expose edges
  use strict arg from, to, label
  edges~append(.NotNotesChartEdge~new(from, to, label))

/* As one text, and back: a screen gets texts only.                           */
::method toText
  expose nodes edges
  parts = .array~new
  do node over nodes
    parts~append(.NotNotesPack~of(.array~of("NODE", node~id, node~kind, node~text, node~state)))
  end
  do edge over edges
    parts~append(.NotNotesPack~of(.array~of("EDGE", edge~from, edge~to, edge~label, edge~taken)))
  end
  return .NotNotesPack~of(parts)
::method partsOf class              -- a Directory: NODES and EDGES
  use strict arg text
  found = .directory~new
  found["NODES"] = .array~new
  found["EDGES"] = .array~new
  do one over .NotNotesPack~items(text)
    part = .NotNotesPack~items(one)
    if part[1] == "NODE" then found["NODES"]~append(.NotNotesChartNode~new(part[2], part[3], part[4], part[5]))
    else found["EDGES"]~append(.NotNotesChartEdge~new(part[2], part[3], part[4], part[5]))
  end
  return found
::method module_version
  return "0.1-dev10"
::method module_lastChanged
  return "2026-12-31"

::requires "NotNotesRules.cls"
::requires "NotNotesJournal.cls"
