/*----------------------------------------------------------------------------*/
/* Copyright (c) 2026 Tom Dyer, Rasen Falcon, Alchemy project.                */
/* Made available under the Common Public License v1.0.                       */
/* Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                        */
/*----------------------------------------------------------------------------*/
/* NotNotesRules.cls: the rules of a design, decided by the estate's business */
/* rules engine (oorexx_business_rules, ChatGPT, unchanged) in its FEEL       */
/* profile.  Here is only what joins the two: which names a rule may use, and */
/* what a document answers for them.                                          */
/* The engine compares numbers, so every name is a number:                    */
/*   Field             a NUMBER or COMPUTED field                             */
/*   Field             a DATE field, as days; today is today                  */
/*   Field             a YESNO field: 1 or 0                                  */
/*   Field.A_choice    1 when a CHOICE field holds "A choice", else 0         */
/*   Field.given       1 when the field holds something, else 0               */
/*   Field             a READING field, when it is an exact number             */
/*   Field.least .most what a reading is at least and at most: see            */
/*                     NotNotesReading.cls; a limit is asked of these         */
/*   Field.given       of a READING: 1 when something was read, not N/A, LIM  */
/*   Reference.Field   the same of the document it points at                  */

::class NotNotesRuleCheck public
::method init
  expose status text start length
  use strict arg status, text, start = 1, length = 0
::attribute status get              -- VALID, INCOMPLETE or INVALID
::attribute text get
::attribute start get
::attribute length get
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- what one name stands for -------------------------------------------- */
::class NotNotesRuleName public
::method init
  expose path label how choice steps
  use strict arg path, label, how, choice, steps
::attribute path get
::attribute label get
::attribute how get                 -- NUMBER DATE YESNO CHOICE GIVEN TODAY READ EXACT LEAST MOST
::attribute choice get
::attribute steps get               -- the field names to follow, one or two
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- what one document answers: one method for each name ----------------- */
/* reader~read(steps) gives the text of a field, "" when it holds nothing.    */
::class NotNotesFacts public
::method init
  expose names reader
  use strict arg names, reader
  do i = 1 to names~items
    self~setMethod("F" || i, "return self~answer(" || i || ")")
  end
::method answer
  expose names reader
  use strict arg number
  name = names[number]
  if name~how == "TODAY" then return .DateTime~today~baseDate
  value = reader~read(name~steps)
  select case name~how
    when "GIVEN" then return value~strip \== ""
    when "CHOICE" then return value~strip~caselessEquals(name~choice)
    when "YESNO" then do
      if value~strip == "" then return .nil
      return value~strip~caselessEquals("Yes")
    end
    when "DATE" then do
      days = .NotNotesRuleBook~days(value)
      if days == "" then return .nil
      return days
    end
    when "READ" then return .NotNotesReading~isRead(value)
    when "EXACT" then return .NotNotesReading~exact(value)
    when "LEAST" then return .NotNotesReading~least(value)
    when "MOST" then return .NotNotesReading~most(value)
    otherwise do
      if \value~datatype("N") then return .nil
      return value~strip
    end
  end
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* ---- the outcome for one document ---------------------------------------- */
::class NotNotesOutcome public
::method init
  expose rule status value trace
  use strict arg rule, status, value, trace
::attribute rule get                -- the .NotNotesRuleDesign
::attribute status get              -- OK, UNKNOWN (something it needs is empty) or ERROR
::attribute value get
::attribute trace get
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::class NotNotesRuleBook public
::constant LANGUAGE "FEEL"
::constant VERSION  "1.5-profile2"

::method init
  expose design engine names bindings
  use strict arg design
  engine = .BusinessRulesEngine~new
  engine~register(.FeelExpressionPlugin~new)
  engine~monitor = .RuleMonitor~new(200)
  names = .directory~new
  bindings = .directory~new
  do form over design~forms
    list = self~class~namesFor(design, form~name)
    names~put(list, form~name~upper)
    bindings~put(self~class~bind(list), form~name~upper)
  end
  do rule over design~rules
    select case rule~kind
      when "CHECK" then kind = .ConstraintRule
      when "APPROVAL" then kind = .ObligationRule
      otherwise kind = .DecisionRule
    end
    engine~library~add(kind~new(rule~id, self~LANGUAGE, self~VERSION, rule~source, design~revision~string))
    engine~library~addToGroup(rule~form~translate("-", "/") || "/" || rule~kind, rule~id)
  end
::attribute engine get

/* "" when a field may have this name.  notNotes answers a field by message,  */
/* so a name that every document already answers to cannot be a field.         */
::method badFieldName class
  use strict arg name
  if name == "" then return "a field needs a name."
  if \name~left(1)~datatype("M") then return "the field name" name "must begin with a letter."
  if name~verify(xrange("ALNUM") || "_") > 0 then return "the field name" name "may hold only letters, digits and _."
  if "if then else true false and or not abs today given"~wordPos(name~lower) > 0 then return "the field name" name "is a word of the rule language."
  if .AlchemyNotNotesDocument~new("NAMECHECK", "X")~hasMethod(name) then return "the field name" name "is one notNotes uses itself. Choose another, such as" name || "Text."
  return ""
/* Every name a rule for this form may use.                                   */
::method namesFor class
  use strict arg design, formName
  list = .array~of(.NotNotesRuleName~new("today", "today's date", "TODAY", "", .array~new))
  form = design~form(formName)
  if form == .nil then return list
  self~fieldNames(list, form, "", "", .array~new)
  do field over form~fields
    if field~type \== "REFERENCE" then iterate
    target = design~form(field~target)
    if target == .nil then iterate
    self~fieldNames(list, target, field~name || ".", field~label || ":" , .array~of(field~name))
  end
  return list
::method fieldNames private class
  use strict arg list, form, prefix, said, before
  do field over form~fields
    if self~badFieldName(field~name) \== "" then iterate
    steps = before~copy
    steps~append(field~name)
    path = prefix || field~name
    label = (said field~label)~strip
    select case field~type
      when "NUMBER", "COMPUTED" then list~append(.NotNotesRuleName~new(path, label, "NUMBER", "", steps))
      when "READING" then do
        list~append(.NotNotesRuleName~new(path, label, "EXACT", "", steps))
        list~append(.NotNotesRuleName~new(path || ".least", label "is at least", "LEAST", "", steps))
        list~append(.NotNotesRuleName~new(path || ".most", label "is at most", "MOST", "", steps))
        list~append(.NotNotesRuleName~new(path || ".given", label "was read", "READ", "", steps))
        iterate
      end
      when "DATE" then list~append(.NotNotesRuleName~new(path, label "(a date)", "DATE", "", steps))
      when "YESNO" then list~append(.NotNotesRuleName~new(path, label "(1 is yes)", "YESNO", "", steps))
      when "CHOICE" then do choice over field~choices
        list~append(.NotNotesRuleName~new(path || "." || self~word(choice), label "is" choice, "CHOICE", choice, steps))
      end
      otherwise nop
    end
    list~append(.NotNotesRuleName~new(path || ".given", label "is filled in", "GIVEN", "", steps))
  end
::method word class                  -- "On hold" -> On_hold, as a rule can write it
  use strict arg text
  made = ""
  do i = 1 to text~length
    c = text~subChar(i)
    if c~datatype("A") then made ||= c
    else made ||= "_"
  end
  if made~left(1)~datatype("W") then made = "_" || made
  if made~lower == "given" then made = made || "_"
  return made
::method bind private class
  use strict arg names
  bindings = .RuleBindings~new
  do i = 1 to names~items
    bindings~declare(names[i]~path, "DOCUMENT", "F" || i, "NUMBER")
  end
  return bindings

/* The days of a date typed as 2026-12-31; "" when it is not one.             */
::method days class
  use strict arg text
  text = text~strip
  if text~length \= 10 then return ""
  signal on syntax name notADate
  return .DateTime~fromIsoDate(text || "T00:00:00.000000")~baseDate
notADate:
  return ""

/* Is this source a rule of this kind for this form?                          */
::method checkSource class
  use strict arg design, formName, kind, source
  if source~strip == "" then return .NotNotesRuleCheck~new("INCOMPLETE", "Write the rule.")
  bindings = self~bind(self~namesFor(design, formName))
  found = .FeelExpressionPlugin~new~validate(source, bindings)
  if found~status \== "VALID" then return .NotNotesRuleCheck~new(found~status, self~said(found, source), found~start, found~length)
  kindOf = found~root~kind
  if kind \== "COMPUTE" & kindOf \== "BOOLEAN" then return .NotNotesRuleCheck~new("INVALID", "This rule must be true or false, such as a comparison.", 1, source~length)
  return .NotNotesRuleCheck~new("VALID", "The rule is good.")
::method said private class
  use strict arg found, source
  at = source~substr(found~start, max(1, found~length))~strip
  where = "at" found~start
  if at \== "" then where = "at" at
  select case found~code
    when "OPERAND_REQUIRED" then do
      if at == "" then return "Something is missing at the end: a number or a name."
      return at "is not a name this form has, nor a number."
    end
    when "EXPECTED_TOKEN" then return "Expected" found~expected~makeString("L", " or ") where || "."
    when "TRAILING_TOKEN" then return "Nothing was expected" where || "."
    when "BOOLEAN_REQUIRED" then return "A true or false part is needed" where || ", such as a comparison."
    when "NUMBER_REQUIRED" then return "A number is needed" where || "."
    when "COMPARISON_TYPE" then return "The two sides of the comparison" where "are not the same kind."
    when "BRANCH_TYPE" then return "The then part and the else part must be the same kind."
    otherwise return "It is not right" where "(" || found~code || ")."
  end
/* What may come next at the caret: an Array of .NotNotesRuleSuggestion.      */
::method suggest class
  use strict arg design, formName, source, cursor
  names = self~namesFor(design, formName)
  found = .array~new
  offered = .RuleEditorSession~new(.FeelExpressionPlugin~new, self~bind(names), source)~completion(cursor)
  if offered == .nil then return found
  do candidate over offered["CANDIDATES"]
    if candidate["INSERT"] == .nil then iterate
    label = ""
    do name over names
      if name~path == candidate["INSERT"] then label = name~label
    end
    found~append(.NotNotesRuleSuggestion~new(candidate["INSERT"], label, offered["START"], offered["LENGTH"]))
  end
  return found

/* Every rule of a kind on one document.                                      */
::method decide
  expose design engine names bindings
  use strict arg formName, kind, reader
  outcomes = .array~new
  key = formName~upper
  if \names~hasIndex(key) then return outcomes
  objects = .directory~new
  objects["DOCUMENT"] = .NotNotesFacts~new(names[key], reader)
  do rule over design~rulesOf(formName, kind)
    said = engine~evaluate(rule~id, objects, bindings[key])
    if said == .nil then outcomes~append(.NotNotesOutcome~new(rule, "ERROR", .nil, .array~new))
    else outcomes~append(.NotNotesOutcome~new(rule, said~status, said~value, said~trace))
  end
  return outcomes
/* One rule that is in no design: a draft, or a condition a person asks for.  */
::method try
  expose design names bindings
  use strict arg formName, kind, source, reader
  rule = .NotNotesDraftRule~new(formName, kind, source)
  key = formName~upper
  if \names~hasIndex(key) then return .NotNotesOutcome~new(rule, "ERROR", .nil, .array~new)
  if self~class~checkSource(design, formName, kind, source)~status \== "VALID" then return .NotNotesOutcome~new(rule, "ERROR", .nil, .array~new)
  engine = .BusinessRulesEngine~new
  engine~register(.FeelExpressionPlugin~new)
  engine~library~add(.Rule~new("draft", self~LANGUAGE, self~VERSION, source))
  objects = .directory~new
  objects["DOCUMENT"] = .NotNotesFacts~new(names[key], reader)
  said = engine~evaluate("draft", objects, bindings[key])
  return .NotNotesOutcome~new(rule, said~status, said~value, said~trace)

/* What a chart of a rule of this form needs to know of it.                   */
::method namesOf
  expose names
  use strict arg formName
  return names[formName~upper]
::method bindingsOf
  expose bindings
  use strict arg formName
  return bindings[formName~upper]

/* The names a rule uses and what the document holds for them, as texts.      */
::method valuesIn
  expose names
  use strict arg rule, reader
  found = .array~new
  seen = .set~new
  do token over .FeelExpressionPlugin~new~lex(rule~source)
    do name over names[rule~form~upper]
      if name~path \== token[2] then iterate
      steps = name~steps
      if name~how == "TODAY" then pair = .array~of("today", .DateTime~today~isoDate~left(10))
      else do
        said = steps~makeString("L", ".")
        value = reader~read(steps)
        if value == "" then value = "(empty)"
        pair = .array~of(said, value)
      end
      if seen~hasIndex(pair[1]) then iterate
      seen~put(pair[1])
      found~append(pair)
    end
  end
  return found
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

/* a rule that belongs to no design, with the messages of one that does       */
::class NotNotesDraftRule public
::method init
  expose form kind source target message
  use strict arg form, kind, source, target = "", message = ""
::attribute form get
::attribute kind get
::attribute source get
::method id
  return "draft"
::attribute target get
::attribute message get
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::class NotNotesRuleSuggestion public
::method init
  expose insert label start length
  use strict arg insert, label, start, length
::attribute insert get
::attribute label get
::attribute start get
::attribute length get
::method module_version
  return "0.1-dev19"
::method module_lastChanged
  return "2026-12-31"

::requires "AlchemyNotNotes.cls"
::requires "NotNotesReading.cls"
::requires "business_rules.cls"
::requires "feel_expression.cls"
::requires "rule_editor_session.cls"
