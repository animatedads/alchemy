/* Plan42EmitRules.cls -- the same facts as a business rules declaration.

   One decision endpoint for each action of each class, in the declaration
   form of oorexx_cornerman_rules (Claude (Opus 5.6)) over the rule engine
   oorexx_business_rules (ChatGPT): fields with their limits, outputs, and one
   FEEL rule for each rule of the statements.

     permitted   PERMITTED or REFUSED (combine SEVEREST; PERMITTED when no rule speaks)
     because     every rule that refused (combine COLLECT)
   The limits of a value are on its field, so the engine itself refuses a
   request outside them.
     fee, due    derived names, when the action has a table of fees or a date
     new X       the value of X after the action, to be read when PERMITTED

   The test replays the cases the engine got by running the facts, through
   RulesDecide, and compares.  It runs only where RulesDecide.cls is on
   REXX_PATH.

   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 30 Dec 2026. */

::class P42EmitRules public subclass P42Emitter
::method language
  return "rules"

::method nm
  use arg name
  return self~snake(name)

/* a name of the statements as a name of the declaration */
::method key
  use arg name
  return name~translate("_", " ")

/* the fields a condition reads, gathered as it is written */
::method need
  expose needed
  use arg name
  if \needed~hasItem(name) then needed~append(name)
  return self~key(name)

::method sum
  use arg chk
  out = ""
  do t over chk~terms
    if t~isField then one = self~need(t~name)
    else if t~name == "fee" | t~name == "due" then one = t~name
    else one = self~need(t~name)
    if out == "" then out = one
    else out = out "+" one
  end
  if chk~terms~items > 1 then return "("out")"
  return out

/* a check as a FEEL test that is true when the action must be refused, or "" */
::method refusal
  use arg chk
  select
    when chk~kind == "never" then return "1 = 1"
    when chk~kind == "least" then return self~need(chk~arg) "<=" chk~least
    when chk~kind == "argrange" then return "("self~need(chk~arg) "<" chk~low") or ("self~need(chk~arg) ">" chk~high")"
    when chk~kind == "argfield" then return self~need(chk~arg) ">" self~need(chk~field)
    when chk~kind == "state" & wordPos(chk~op, "full bare") == 0 then do
      sign = "!="
      if chk~op == "not" then sign = "="
      if chk~op == "over" then sign = ">"
      if chk~op == "under" then sign = "<"
      return self~need(chk~field) sign chk~value
    end
    when chk~kind == "limit" then do
      if chk~dir == "down" then return self~need(chk~field) "-" self~sum(chk) "<" chk~limit
      return self~need(chk~field) "+" self~sum(chk) ">" chk~limit
    end
    when chk~kind == "bound" then do
      if chk~dir == "under" then return self~need(chk~field) "-" self~sum(chk) "<" self~need(chk~bound)
      return self~need(chk~field) "+" self~sum(chk) ">" self~need(chk~bound)
    end
    otherwise return ""
  end

::method q
  use arg text
  return '"' || text~changeStr('\', '\\')~changeStr('"', '\"')~changeStr("0a"x, "\n") || '"'

::method emit
  expose needed
  use arg c
  out = .array~new
  cases = .array~new
  ranges = c~ranges
  do cls over c~classes
    do chk over cls~givenChecks
      if chk~kind == "textlen" then self~notes~append("'"cls~name"': the limits of the" chk~arg "are not in a declaration. An endpoint decides on an action, and a text is looked at when the thing is made.")
    end
    do act over cls~actions
      if act~composite then do
        self~notes~append("'"act~name"' of '"cls~name"' is an action on two things: it is not a decision endpoint yet.")
        iterate
      end
      needed = .array~new
      endpoint = self~snake(cls~name)"_"self~snake(act~name)
      rules = .array~new
      derived = .array~new
      /* a fee from its table, and what is due before a date */
      if act~fee \== .nil then do
        text = ""
        closes = ""
        do i = act~fee~bands~items to 2 by -1
          band = act~fee~bands[i]
          text = text"if" self~need(act~fee~arg) ">=" band~from "then" band~fixed "+" self~key(act~fee~arg) "*" band~rate "else "
        end
        band = act~fee~bands[1]
        text = text || band~fixed "+" self~need(act~fee~arg) "*" band~rate
        rules~append(self~rule("fee", text, "", "the table of fees of" act~name))
        derived~append("fee")
      end
      if act~cond \== .nil then do
        text = "if" self~need("today") "<" self~need(act~cond~date) "then" self~need(act~cond~operand) "else 0"
        rules~append(self~rule("due", text, "", "what is due on a day before the" act~cond~date))
        derived~append("due")
      end
      n = 0
      do chk over act~checks
        /* the limits of a given value are on its field: the engine refuses a
           request outside them before any rule is asked */
        if chk~kind == "argrange" then do
          ignore = self~need(chk~arg)
          iterate
        end
        test = self~refusal(chk)
        if test == "" then iterate
        n = n + 1
        rules~append(self~rule("r"n, "if" test 'then "REFUSED" else "NONE"', "permitted", chk~text))
        rules~append(self~rule("b"n, "if" test 'then "'chk~text'" else "NONE"', "because", chk~text))
      end
      /* the value of each changed value after the action */
      changed = .array~new
      do e over act~effects
        if e~thing \== .nil & e~thing \== "" then iterate
        if \changed~hasItem(e~field) then changed~append(e~field)
      end
      do field over changed
        text = ""
        do e over act~effects
          if e~thing \== .nil & e~thing \== "" then iterate
          if e~field \== field then iterate
          /* the last word that is given counts, and not what stood there */
          if e~dir == "set" then do
            text = e~value
            iterate
          end
          if text == "" then text = self~need(field)
          if e~isField == .true then one = self~need(e~arg)
          else if e~arg == "fee" | e~arg == "due" then one = e~arg
          else one = self~need(e~arg)
          if e~dir == "down" then text = text "-" one
          else text = text "+" one
        end
        rules~append(self~rule("new_"self~key(field), text, "new_"self~key(field), "the" field "after the action; read it when permitted is PERMITTED"))
      end
      do e over act~effects
        if e~thing \== .nil & e~thing \== "" then self~notes~append("'"act~name"' of '"cls~name"' also changes '"e~thing"': a decision endpoint decides, it does not change another thing; that part is left out.")
      end

      J = .array~new
      J~append("{")
      J~append(' "endpoint":' self~q(endpoint)",")
      J~append(' "version": "1",')
      J~append(' "title":' self~q(act~phrase "a" cls~name "(derived from Plan42 statements; change the statements, not this file)")",")
      J~append(' "fields": [')
      do i = 1 to needed~items
        name = needed[i]
        line = '  {"name":' self~q(self~key(name))', "type": "NUMBER"'
        base = name
        if name~pos(" of the ") > 0 then parse var name base " of the " .
        if ranges~hasIndex(base) then line = line', "min":' ranges[base]~low', "max":' ranges[base]~high
        whole = (name == "today" | c~types[base] == "date")
        if ranges~hasIndex(base) then do
          if ranges[base]~places == 0 then whole = .true
          else self~notes~append("'"name"' has" ranges[base]~places "decimal places: the rules engine checks its limits, not its places.")
        end
        if whole then line = line', "whole": true'
        line = line"}"
        if i < needed~items then line = line","
        J~append(line)
      end
      J~append(" ],")
      J~append(' "outputs": [')
      J~append('  {"name": "permitted", "type": "STRING", "values": ["REFUSED", "PERMITTED"], "combine": "SEVEREST"},')
      line = '  {"name": "because", "type": "STRING", "combine": "COLLECT"}'
      do field over changed
        J~append(line",")
        line = '  {"name":' self~q("new_"self~key(field))', "type": "NUMBER"}'
      end
      J~append(line)
      J~append(" ],")
      if derived~items > 0 then do
        J~append(' "derived": [')
        do i = 1 to derived~items
          line = '  {"name":' self~q(derived[i])', "type": "NUMBER", "rule":' self~q(derived[i])"}"
          if i < derived~items then line = line","
          J~append(line)
        end
        J~append(" ],")
      end
      J~append(' "otherwise": {"permitted": "PERMITTED", "because": "no rule refused"},')
      J~append(' "rules": [')
      do i = 1 to rules~items
        line = rules[i]
        if i < rules~items then line = line","
        J~append(line)
      end
      J~append(" ]")
      J~append("}")
      out~append(self~file(endpoint".json", J))

      /* the cases: what the thing held, what was given, and what happened */
      do s over c~tests
        if s~act \== act | s~cls \== cls | s~held == .nil then iterate
        if s~op \== "call" & s~op \== "refused" then iterate
        facts = ""
        sep = ""
        ok = .true
        do name over needed
          select
            when name == "today" then value = s~today
            when s~held~hasIndex(name) then value = s~held[name]
            otherwise value = s~value
          end
          if value == .nil then ok = .false
          else facts = facts || sep || self~key(name)"="value
          sep = ";"
        end
        if \ok then iterate
        want = "PERMITTED"
        if s~op == "refused" then want = "REFUSED"
        after = ""
        if s~op == "call" then do field over changed
          after = after self~key(field)"="s~holds[field]
        end
        cases~append(endpoint"|"want"|"facts"|"after~strip)
      end
    end
  end
  T = .array~new
  T~append("/* The cases that came from running the facts, decided by the rules engine.")
  T~append("   " || self~header "*/")
  T~append("parse source . . me")
  T~append('here = filespec("location", me)')
  T~append("checks = 0")
  T~append("fails = 0")
  T~append("endpoints = .directory~new")
  T~append("do line over .resources~cases")
  T~append('  parse var line name "|" want "|" facts "|" after')
  T~append("  if \endpoints~hasIndex(name) then do")
  T~append('    s = .stream~new(here || name".json")')
  T~append("    e = .RulesEndpoint~new(.json~new~fromJson(s~charIn(1, s~chars)))")
  T~append("    s~close")
  T~append('    call check e~problems~items == 0, name": the rules engine takes the declaration"')
  T~append("    if e~problems~items > 0 then do problem over e~problems")
  T~append('      say "    " problem~string')
  T~append("    end")
  T~append("    endpoints[name] = .RulesDecide~new(e)")
  T~append("  end")
  T~append("  given = .directory~new")
  T~append('  do pair over facts~makeArray(";")')
  T~append('    parse var pair key "=" value')
  T~append("    given[key] = value")
  T~append("  end")
  T~append('  x = endpoints[name]~decide(given, .RulesField~date("2026-12-30"))')
  T~append('  got = x["outputs"]["permitted"]')
  T~append('  /* a value outside the limits of its field is refused before any rule is read */')
  T~append('  said = "REFUSED"')
  T~append('  if got == .nil then if x["status"] \== "INVALID" | x["wrong"]~items == 0 then said = x["status"]')
  T~append('  if got \== .nil then said = got["status"]')
  T~append('  if said == "DECIDED" then said = got["value"]~string')
  T~append('  call check said == want, name "with" facts": the engine says" said", the facts say" want')
  T~append("  do pair over after~makeArray(' ')")
  T~append('    parse var pair key "=" value')
  T~append('    y = x["outputs"]["new_"key]')
  T~append('    worked = "?"')
  T~append('    if y["status"] == "DECIDED" then worked = y["value"]~string')
  T~append('    near = worked~datatype("N")')
  T~append("    if near then near = abs(worked - value) < 0.006")
  T~append('    call check near, name "with" facts": new" key "is" worked", the facts say" value')
  T~append("  end")
  T~append("end")
  T~append('if fails == 0 then say "PASS rules on oorexx_business_rules:" checks "checks"')
  T~append('else say "FAIL rules:" fails "of" checks "checks failed"')
  T~append("exit (fails > 0)")
  T~append("")
  T~append("check: procedure expose checks fails")
  T~append("  use arg ok, label")
  T~append("  checks = checks + 1")
  T~append("  if \ok then do")
  T~append("    fails = fails + 1")
  T~append('    say "FAIL" label')
  T~append("  end")
  T~append("  return")
  T~append("")
  T~append("::resource cases")
  do line over cases
    T~append(line)
  end
  T~append("::END")
  T~append('::requires "RulesDecide.cls"')
  T~append('::requires "json.cls"')
  out~append(self~file("test_rules.rex", T))
  if self~engineReachable then self~addRun("", "rexx test_rules.rex")
  else self~notes~append("not tested: RulesDecide.cls of oorexx_cornerman_rules is not on REXX_PATH.")
  self~notes~append(cases~items "cases from running the facts.")
  return out

::method rule
  use arg id, definition, output, title
  return '  {"id":' self~q(id)', "language": "FEEL", "definition":' self~q(definition)', "output":' self~q(output)', "title":' self~q(title)'}'

::method engineReachable
  path = value("REXX_PATH", , "ENVIRONMENT")
  do dir over path~makeArray(":")
    if SysFileExists(dir"/RulesDecide.cls") then return .true
  end
  return .false

::requires "Plan42Emit.cls"
