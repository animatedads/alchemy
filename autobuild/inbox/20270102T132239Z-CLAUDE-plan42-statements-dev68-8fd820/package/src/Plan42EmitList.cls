/* Plan42EmitList.cls -- a list of things and its storage, by language.

   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).

   One fact ("I keep a list of cats", "The list is kept") gives a different
   storage in each language, each the usual one where that language lives:
     python3   a SQL table (sqlite3 from the standard library), and the same
               table as MySQL text in schema_mysql.sql; a web page when the
               screen shows the list
     oorexx    a file, one line for each thing
     rpg3      records: a physical file with a key, and a subfile on the screen
   The emitter of the language calls the class here at the end of its emit. */

::class P42ListBase public
/* the part of a value a derived test looks for: all but the first letter, and
   the whole of a value of one */
/* the places a number that is found by is shown with; -1 for a text, -2 for a
   number that has no places of its own */
::method shownPlaces
  use arg lst, c, name
  do f over lst~columns
    if f~name \== name then iterate
    if f~type == "text" then return -1
    if c~ranges~hasIndex(name) then return c~ranges[name]~places
    if f~type == "whole" | f~type == "int32" | f~type == "int64" then return 0
    return -2
  end
  return -1

/* dev42: the first value somebody types; a thing that is added with nothing
   typed (an order that starts as a basket) has none, and
   what it starts with stands in */
::method firstGiven
  use arg lst
  if lst~given~items > 0 then return lst~given[1]
  return lst~columns[1]

::method partOf
  use arg value
  if value~length > 1 then return value~substr(2)
  return value

::method module_version
  return "0.1-dev68"

::method module_lastChanged
  return "2026-12-30"

::method label
  use arg cls, name
  do lf over cls~layout
    if lf~what == "label" & lf~name == name then return lf~text
  end
  /* dev53: kept as "team standing" because a teacher has a standing too: on
     the page of the teams it is the Standing, as the author said it */
  if cls~ownNames~isA(.Set) then if cls~ownNames~hasIndex(name) then name = name~substr(cls~name~length + 2)
  return name~left(1)~upper || name~substr(2)

/* dev46: a label for a page: what means something in HTML or in a Python
   string is written as its mark */
::method pageLabel
  use arg cls, name
  return self~label(cls, name)~changestr("&", "&amp;")~changestr("<", "&lt;")~changestr(">", "&gt;")~changestr("'", "&#39;")~changestr('"', "&quot;")~changestr("\", "&#92;")

/* dev46: a text of the author inside a "..." of Python.  The reader has made
   every double quote an apostrophe; the backslash is left. */
::method py
  use arg text
  return text~changestr("\", "\\")~changestr('"', '\"')

::method title
  use arg lst
  do lf over lst~cls~layout
    if lf~what == "title" then return lf~text
  end
  return "List of" lst~plural

/* the least and the most letters of a text; 0 for a value that is no text */
::method least
  use arg f
  if f~type \== "text" then return 0
  if f~minLen == .nil then return 0
  return f~minLen

::method most
  use arg f
  if f~type \== "text" then return 0
  if f~maxLen == .nil then return 0
  return f~maxLen

/* what the list says after an add, a change or a remove */
::method saying
  use arg lst, op
  if lst~says~hasIndex(op) then return lst~says[op]
  if op == "add" then return "Added."
  if op == "change" then return "Changed."
  if op == "close" then return "Closed."
  return "Removed."

/* dev18: the name of the k-th list a thing belongs to, and of a number in it */
::method ownVar
  use arg k
  if k == 1 then return "owners"
  return "owners"k

::method ownNum
  use arg k
  if k == 1 then return "nO"
  return "nO"k

/* dev19: where to add a thing does an action on the thing it belongs to, a
   test adds each thing to a new one: own1() makes it */
/* the ooRexx method that asks the rules about two values */
::method comparedMethod
  use arg em, lst, L
  cls = lst~cls
  closable = lst~closable
        L~append("/* two things that a" cls~name "belongs to must fit each other; changed: list, number, what it will be */")
        L~append("::method compared")
        L~append("  use strict arg thing, numbers, changed")
        k = 0
        L~append("  held = .array~new")
        do o over lst~owners
          k = k + 1
          L~append("  held["k"] = self~"self~ownVar(k)"~get(numbers["k"])")
          L~append('  if changed \== .nil then if changed[1] == "'o~plural'" & changed[2] = numbers['k'] then held['k'] = changed[3]')
        end
        do r over lst~compares
          bad = "\="
          if r~op == "not" then bad = "="
          if r~op == "over" then bad = ">"
          if r~op == "under" then bad = "<"
          other = "thing"
          if r~partner > 0 then other = "held["r~partner"]"
          L~append("  if held["r~slot"]~"em~camel(r~field) bad other"~"em~camel(r~partnerField) 'then raise syntax 93.900 array("'r~text'")')
        end
        do r over lst~whenRules
          left = "thing~"em~camel(r~field)
          if r~slot > 0 then left = "held["r~slot"]~"em~camel(r~field)
          condition = ""
          do one over r~conds
            side = "thing~"em~camel(one~field)
            if one~slot > 0 then side = "held["one~slot"]~"em~camel(one~field)
            condition = condition "then if" side self~sign(one~cop, .false, "oorexx") one~cvalue
          end
          L~append("  "condition~substr(7) "then if" self~whenTest(left, r, "oorexx") 'then raise syntax 93.900 array("'r~text'")')
        end
        L~append("")
        if lst~stillFits then do
          L~append("/* refused when a change of what it belongs to would break this for a" cls~name "that is there */")
          L~append("::method stillFits")
          L~append("  use strict arg number, whose, new")
          L~append("  signal on syntax")
          L~append("  n = 0")
          L~append("  do n over self~of(number, whose)")
          if closable then L~append("    if self~closed(n) \== '' then iterate")
          nums = ""
          do o over lst~owners
            nums = nums', self~ownerNumber(n, "'o~plural'")'
          end
          L~append("    self~compared(self~get(n), .array~of("nums~substr(3)"), .array~of(whose, number, new))")
          L~append("  end")
          L~append("  return")
          L~append("syntax:")
          L~append('  raise syntax 93.900 array(condition("O")~additional[1]":' cls~name '"n "is there")')
          L~append("")
        end

/* dev58: has the class an action that sets a day by the clock? */
::method setsDays
  use arg cls
  do act over cls~actions
    if act~days \== .nil then if act~days~items > 0 then return .true
  end
  return .false

/* dev58: an action that wants a text or a day that is not empty, tried without it */
::method emptyTries
  use arg lst
  out = .array~new
  do act over lst~actions
    if act~args~items > 0 then iterate
    do chk over act~checks
      if chk~kind \== "state" | chk~op \== "full" then iterate
      k = 0
      do f over lst~given
        k = k + 1
        if f~name \== chk~field then iterate
        if f~minLen > 0 then iterate
        row = lst~rows[1]~copy
        row[k] = ""
        out~append(.array~of(row, act, chk~text))
      end
    end
  end
  return out

::method mayBeNoDay
  use arg lst
  if lst~due~how \== "before" & lst~due~how \== "after" then return .false
  return lst~due~field~mayEmpty == .true

/* dev59: does the list look at the day without a stamp of its own? */
::method usesClock
  use arg lst
  if self~setsDays(lst~cls) | self~vatAsks(lst)~items > 0 then return .true
  do f over lst~columns
    if f~initial == "today" then return .true
  end
  return .false

/* dev60: what a response may be when it becomes a value */
::method answerKind
  use strict arg c, f, language
  dot = "."
  if language == "python" then dot = ""
  new = "~new"
  if language == "python" then new = ""
  if f~type == "text" then return dot"Words"new"("f~minLen"," f~maxLen")"
  v = c~ranges[f~name]
  return dot"Number"new"("v~low"," v~high"," v~places")"

/* for the tests: a response that is taken, as the value it becomes; and some that are refused */
::method answerTries
  use strict arg c, f, lst
  if f~type == "text" then do
    bad = .array~of("x"~copies(f~maxLen + 1))
    if f~minLen > 0 then bad~append(" ")
    return .array~of("a good answer"~left(min(13, f~maxLen), "a"), bad)
  end
  v = c~ranges[f~name]
  good = v~high
  do row over lst~rows
    k = 0
    do g over lst~given
      k = k + 1
      if g == f then if row[k] = good then good = v~low
    end
    leave
  end
  bad = .array~of(v~high + 1, v~low - 1, "many", "", good "or so")
  if v~places == 0 then if v~high > v~low then bad~append(v~low".5")
  return .array~of(good, bad)

::method startText
  use arg f, clock
  if f~initial == "empty" then return '""'
  if f~initial == "today" then return clock
  return f~initial

/* the questions to a language model, and those for the VAT of what a thing holds */
::method llmAsks
  use strict arg lst
  out = .array~new
  do a over lst~asks
    if a~vat == .nil then out~append(a)
  end
  return out

/* dev63: who answers: a language model (api), or the customer's own rules (rules) */
::method asker
  use strict arg a
  if a~endpoint == "" then return "api"
  return "rules"

::method askers
  use strict arg lst
  out = .array~new
  do a over self~llmAsks(lst)
    if \out~hasItem(self~asker(a)) then out~append(self~asker(a))
  end
  return out

/* does a change by hand change what was sent?  A value that only an action changes is not typed */
::method sendsTyped
  use strict arg lst, a
  do g over a~sent
    if lst~given~hasItem(g) then return .true
  end
  return .false

/* the name of a value as it leaves the app */
::method sentName
  use strict arg a, g
  if a~endpoint == "" then return g~name
  out = g~name~word(1)
  do i = 2 to g~name~words
    out = out || g~name~word(i)~left(1)~upper || g~name~word(i)~substr(2)
  end
  return out

::method vatAsks
  use strict arg lst
  out = .array~new
  do a over lst~asks
    if a~vat \== .nil then out~append(a)
  end
  return out

::method vatNumber
  use strict arg c, f
  v = c~ranges[f~name]
  return v~low"," v~high"," v~places

/* dev61: the VAT of an order, by vat.invoice: python3 */
::method vatMethods
  use strict arg em, lst, get, L, c, table, clock
  do a over self~vatAsks(lst)
    v = a~vat
    name = em~verb(a~name)
    target = em~snake(a~target~name)
    L~append("")
    L~append("    def ask_"name"(self, number):")
    L~append('        """The VAT of the' v~kid~plural 'of one' lst~cls~name', from vat.invoice. It may be charged."""')
    L~append("        self."get"(number)")
    L~append("        sent = self.invoice_"name"(number)  # all that leaves this app")
    L~append("        # asked before anything is held: an answer can take a minute")
    L~append("        response = Number("self~vatNumber(c, a~target)').of(self.falcon.vat(self.db, sent, "'v~method'"))')
    L~append("        with together(self):")
    L~append("            thing = self."get"(number)")
    L~append("            if sent != self.invoice_"name"(number):")
    L~append('                raise RuleBroken("the' lst~cls~name 'was changed while the VAT was asked for; ask again")')
    L~append("            thing."target "= response")
    if lst~cls~autos~items > 0 then L~append("            thing._settle()")
    sets = ""
    values = ""
    do f over lst~columns
      sets = sets", "em~snake(f~name) "= ?"
      values = values"thing."em~snake(f~name)", "
    end
    L~append('            self._run("UPDATE' table 'SET' sets~substr(3) 'WHERE number = ?", ('values'number))')
    L~append('        self.said = "The VAT:" + " " + str(response) + "."')
    L~append("        return response")
    L~append("")
    L~append("    def invoice_"name"(self, number):")
    L~append('        """What is in the' lst~cls~name', as vat.invoice wants it."""')
    L~append('        held = [one for one in self.holders if one.plural == "'v~kid~plural'"]')
    L~append("        if not held:")
    L~append('            raise RuleBroken("the list of' v~kid~plural 'is not open")')
    rate = v~rate
    if v~rateField \== .nil then rate = "part."em~snake(v~rateField~name)
    which = ""
    if v~kidClosable then which = " if not part.closed"
    L~append('        lines = [{"price": part.'em~snake(v~price~name)', "quantity": part.'em~snake(v~quantity~name)', "rate":' rate"}")
    L~append("                 for n, part in held[0].of(number, self.plural)"which"]")
    L~append("        if not lines:")
    L~append('            raise RuleBroken("there are no' v~kid~plural 'in the' lst~cls~name', so there is no VAT to ask for")')
    seller = ""
    if v~seller \== "" then seller = ' "seller": "'v~seller'",'
    L~append('        return {"country": "'v~country'", "prices": "'v~prices'",'seller '"day": self.clock()[:10], "lines": lines}')
  end

::method vatMethodsRexx
  use strict arg em, lst, get, L, c
  do a over self~vatAsks(lst)
    v = a~vat
    name = self~askName(em, a)
    tail = name~substr(4)
    target = em~camel(a~target~name)
    L~append("")
    L~append("/* The VAT of the" v~kid~plural "of one" lst~cls~name", from vat.invoice. It may be charged. */")
    L~append("::method" name)
    L~append("  expose said falcon things")
    L~append("  use strict arg number")
    L~append("  self~"get"(number)")
    L~append("  sent = self~invoice"tail"(number)    -- all that leaves this app")
    L~append("  response = .Number~new("self~vatNumber(c, a~target)')~of(falcon~vat(sent, "'v~method'"))')
    L~append("  /* an answer can take a minute */")
    L~append("  if jsonText(self~invoice"tail"(number)) \== jsonText(sent) then raise syntax 93.900 array(""the" lst~cls~name 'was changed while the VAT was asked for; ask again")')
    L~append("  thing = self~"get"(number)")
    L~append("  was = thing~copy")
    L~append("  signal on any name undo")
    L~append("  thing~"target "= response")
    if lst~cls~autos~items > 0 then L~append("  thing~settle")
    L~append("  self~save")
    L~append("  signal off any")
    L~append('  said = "The VAT:" response"."')
    L~append("  return response")
    L~append("undo:")
    L~append("  things[number] = was")
    L~append("  raise propagate")
    L~append("")
    L~append("/* what is in the" lst~cls~name", as vat.invoice wants it */")
    L~append("::method invoice"tail)
    L~append("  expose holders plural clock")
    L~append("  use strict arg number")
    L~append("  parts = .nil")
    L~append("  do held over holders")
    L~append('    if held~plural == "'v~kid~plural'" then parts = held')
    L~append("  end")
    L~append('  if parts == .nil then raise syntax 93.900 array("the list of' v~kid~plural 'is not open")')
    L~append("  lines = .array~new")
    L~append("  do n over parts~of(number, plural)")
    if v~kidClosable then L~append("    if parts~closed(n) \== '' then iterate")
    L~append("    part = parts~get(n)")
    L~append("    line = .directory~new")
    L~append('    line["price"] = .JsonNumber~new(part~'em~camel(v~price~name)")")
    L~append('    line["quantity"] = .JsonNumber~new(part~'em~camel(v~quantity~name)")")
    rate = v~rate
    if v~rateField \== .nil then rate = "part~"em~camel(v~rateField~name)
    L~append('    line["rate"] = .JsonNumber~new('rate")")
    L~append("    lines~append(line)")
    L~append("  end")
    L~append('  if lines~items = 0 then raise syntax 93.900 array("there are no' v~kid~plural 'in the' lst~cls~name', so there is no VAT to ask for")')
    L~append("  sent = .directory~new")
    L~append('  sent["country"] = "'v~country'"')
    L~append('  sent["prices"] = "'v~prices'"')
    if v~seller \== "" then L~append('  sent["seller"] = "'v~seller'"')
    L~append('  sent["day"] = .DateTime~new~isoDate~left(10)')
    L~append("  if clock \== '' then sent[""day""] = clock~left(10)")
    L~append('  sent["lines"] = lines')
    L~append("  return sent")
  end

/* the test is in the list of what the thing holds: both lists are open there */
::method vatSteps
  use strict arg em, c, lst, S
  rexx = em~language == "oorexx"
  do own over lst~owners
    do a over self~vatAsks(own)
      v = a~vat
      if v~kid \== lst | \self~has(lst, "add") | \self~has(own, "add") then iterate
      var = self~ownVar(v~slot)
      if rexx then pA = var"~add("self~memoryNums(own, var) || self~row(own, own~rows[1])")"
      else pA = var".add("self~memoryNums(own, var) || self~rowOf(own, own~rows[1])")"
      nums = ""
      do k = 1 to lst~owners~items
        if k == v~slot then nums = nums"pA, "
        else nums = nums || self~ownUse(lst, k)", "
      end
      row = self~row(lst, lst~rows[1])
      good = c~ranges[a~target~name]~high
      if good > 1.5 & c~ranges[a~target~name]~low <= 1.5 & c~ranges[a~target~name]~places > 0 then good = 1.5
      bad = c~ranges[a~target~name]~high + 1
      if rexx then do
        act = em~camel(a~name)
        target = em~camel(a~target~name)
        S~append("falcon = .FalconStandIn~new")
        S~append(var"~falcon = falcon")
        S~append("pA =" pA)
        self~eachPut(em, S, own, var, "pA", lst~ownerSets[v~slot])
        S~append('call check refused('var', "act", pA, "'act'") & falcon~heard~items = 0, "'''a~name''': nothing is asked for a' own~cls~name 'with nothing in it"')
        S~append("store~@ADD@("nums || row")")
        S~append('falcon~says = "'good'"')
        S~append('call check \refused('var', "act", pA, "'act'") &' var'~get(pA)~'target '=' good', "'''a~name''': the VAT becomes the' a~target~name'"')
        S~append('call check falcon~heard[1]["country"] == "'v~country'" & falcon~heard[1]["lines"]~items = 1 & falcon~heard[1]["lines"][1]~allIndexes~sort~toString("L", " ") == "price quantity rate" & falcon~way == "'v~method'", "'''a~name''': the quantity, the price and the rate leave the app, and no name"')
        S~append('falcon~says = "'bad'"')
        S~append('call check refused('var', "act", pA, "'act'") &' var'~get(pA)~'target '=' good', "'''a~name''': an answer outside the limits changes nothing"')
        S~append("falcon~store = store")
        S~append("falcon~change = .array~of("nums || row")")
        S~append('falcon~says = "'c~ranges[a~target~name]~low'"')
        S~append('call check refused('var', "act", pA, "'act'") &' var'~get(pA)~'target '=' good', "'''a~name''': when something is put in it meanwhile, the answer is not used"')
      end
      else do
        act = em~verb(a~name)
        target = em~snake(a~target~name)
        S~append("heard = []")
        S~append("")
        S~append("class Falcon:")
        S~append("    says = ''")
        S~append("    def vat(self, db, request, method):")
        S~append("        heard.append((request, method))")
        S~append("        return self.says")
        S~append(var".falcon = Falcon()")
        S~append("pA =" pA)
        self~eachPut(em, S, own, var, "pA", lst~ownerSets[v~slot])
        S~append("check(refused("var".act, pA, '"act"') and not heard, ""'"a~name"': nothing is asked for a" own~cls~name "with nothing in it"")")
        S~append("@ADD@("nums || row")")
        S~append("Falcon.says = '"good"'")
        S~append("check(not refused("var".act, pA, '"act"') and" var".get(pA)."target "==" good", ""'"a~name"': the VAT becomes the" a~target~name""")")
        S~append("check(heard[0][0]['country'] == '"v~country"' and [set(line) for line in heard[0][0]['lines']] == [{'price', 'quantity', 'rate'}] and heard[0][1] == '"v~method"', ""'"a~name"': the quantity, the price and the rate leave the app, and no name"")")
        S~append("Falcon.says = '"bad"'")
        S~append("check(refused("var".act, pA, '"act"') and" var".get(pA)."target "==" good", ""'"a~name"': an answer outside the limits changes nothing"")")
        S~append("")
        S~append("class Slow:")
        S~append("    def vat(self, db, request, method):")
        S~append("        @ADD@("nums || row")")
        S~append("        return '"c~ranges[a~target~name]~low"'")
        S~append(var".falcon = Slow()")
        S~append("check(refused("var".act, pA, '"act"') and" var".get(pA)."target "==" good", ""'"a~name"': when something is put in it meanwhile, the answer is not used"")")
      end
    end
  end

::method vatStandIn
  use strict arg lst, T
  some = .false
  do own over lst~owners
    do a over self~vatAsks(own)
      if a~vat~kid == lst then some = .true
    end
  end
  if \some then return
  do line over .array~of("", "/* answers in the place of Rasen Falcon */", "::class FalconStandIn", "::attribute says", "::attribute heard get", "::attribute way get", "::attribute store", "::attribute change", -
      "::method init", "  expose heard change", "  heard = .array~new", "  change = .nil", "::method vat", "  expose says heard way store change", "  use strict arg request, way", "  heard~append(request)", -
      '  if change \== .nil then store~sendWith("add", change)', "  return says")
    T~append(line)
  end

/* dev59: the question to a language model about one thing, in ooRexx */
::method askName
  use arg em, a
  name = em~camel(a~name)
  return "ask"name~left(1)~upper || name~substr(2)

::method askMethods
  use arg em, lst, get, L, c
  do a over self~llmAsks(lst)
    name = self~askName(em, a)
    L~append("")
    if a~endpoint == "" then L~append("/* One question to a language model about one" lst~cls~name". It may be charged.")
    else L~append("/* One decision by our own rules ("a~endpoint") about one" lst~cls~name". It is charged.")
    if a~target == .nil then L~append("   The response is one of the words; what follows from it is done by the rules, or not at all. */")
    else L~append("   The response becomes the" a~target~name "when it is in its limits; else nothing is changed. */")
    L~append("::method" name)
    if a~target == .nil then L~append("  expose said" self~asker(a))
    else L~append("  expose said" self~asker(a) "things")
    L~append("  use strict arg number")
    L~append("  sent = self~sent"name~substr(4)"(self~"get"(number))    -- all that leaves this app")
    if a~target == .nil then L~append('  response =' self~asker(a)'~ask("'a~question~changestr('"', '""')'", sent,' self~names(a~answers)")")
    else do
      L~append("  kind =" self~answerKind(c, a~target, "oorexx"))
      L~append("  /* whoever answers: what is no such value is refused here, and nothing is changed */")
      L~append('  response = kind~of('self~asker(a)'~ask("'a~question~changestr('"', '""')'", sent, kind))')
    end
    L~append("  /* an answer can take a minute */")
    L~append("  if self~sent"name~substr(4)"(self~"get"(number)) \== sent then raise syntax 93.900 array(""the" lst~cls~name 'was changed while the question was asked; ask again")')
    do d over a~decides
      L~append('  if response == "'d[1]'" then self~act(number, "'em~camel(d[2]~name)'")')
    end
    if a~target \== .nil then do
      L~append("  thing = self~"get"(number)")
      L~append("  was = thing~copy")
      L~append("  signal on any name undo")
      L~append("  thing~"em~camel(a~target~name) "= response")
      if lst~cls~autos~items > 0 then L~append("  thing~settle")
      L~append("  self~save")
      L~append("  signal off any")
    end
    L~append('  said = "The response:" response"."')
    L~append("  return response")
    if a~target \== .nil then do
      L~append("undo:")
      L~append("  things[number] = was")
      L~append("  raise propagate")
    end
    L~append("")
    L~append("::method sent"name~substr(4))
    L~append("  use strict arg thing")
    L~append("  sent = .directory~new")
    do g over a~sent
      value = "thing~"em~camel(g~name)
      /* a choice is kept as a number, and its word leaves the app */
      if c~choices~hasIndex(g~name) then value = self~names(c~choices[g~name])"["value"]"
      else if g~type \== "text" then value = ".JsonNumber~new("value")"
      L~append('  sent["'self~sentName(a, g)'"] =' value)
    end
    L~append("  return jsonText(sent)")
  end
  byAdd = .false
  do a over self~llmAsks(lst)
    if a~byAdd then byAdd = .true
  end
  if byAdd then do
    L~append("")
    L~append("/* asked because it was added: it is kept also when there is no answer, and that is said */")
    L~append("::method askedByItself")
    L~append("  expose said")
    L~append("  use strict arg number, question")
    L~append("  added = said")
    L~append("  signal on syntax")
    L~append("  response = self~sendWith(question, .array~of(number))")
    L~append('  said = added "The response:" response"."')
    L~append("  return")
    L~append("syntax:")
    L~append('  said = added condition("O")~message')
    L~append("  return")
  end

/* the same questions of the test as in python3, with a stand-in: no call leaves the machine */
::method askStepsRexx
  use arg em, lst, T, c
  if self~llmAsks(lst)~items == 0 | \self~has(lst, "add") then return
  one = "."em~pascal(lst~cls~name)
  row = self~row(lst, lst~rows[1])
  do a over self~llmAsks(lst)
    name = em~camel(a~name)
    T~append("standIn = .StandIn~new")
    T~append("store~"self~asker(a) "= standIn")
    T~append('standIn~about = "'a~question~changestr('"', '""')'"')
    asked = a~answers~items
    firstWord = ""
    lastWord = ""
    if a~target == .nil then do
      firstWord = a~answers[1]
      lastWord = a~answers[asked]
    end
    else do
      tries = self~answerTries(c, a~target, lst)
      firstWord = tries[1]
      lastWord = tries[1]
      field = em~camel(a~target~name)
      T~append("nQ = store~add("row")")
      T~append('standIn~says = "'tries[1]'"')
      T~append('call check \refused(store, "act", nQ, "'name'") & store~get(nQ)~'field '= "'tries[1]'" & store~said == "The response: 'tries[1]'.", "'''a~name''': the response becomes the' a~target~name'"')
      T~append("held = store~get(nQ)~copy")
      do bad over tries[2]
        T~append('standIn~says = "'bad'"')
        T~append('call check refused(store, "act", nQ, "'name'") & alike(held, store~get(nQ)), "'''a~name''': a response that is no' a~target~name 'is refused, and nothing is changed"')
      end
      asked = 1 + tries[2]~items
      if a~byAdd then asked = asked + 1
      T~append('standIn~says = "'tries[1]'"')
    end
    do w over a~answers
      hit = .nil
      do d over a~decides
        if d[1] == w then hit = d[2]
      end
      T~append("nQ = store~add("row")")
      T~append("nR = store~add("row")")
      T~append('standIn~says = "'w'"')
      T~append('done = \refused(store, "act", nQ, "'name'")')
      T~append("told = store~said")
      if hit == .nil then do
        T~append("same = done")
      end
      else T~append('same = \refused(store, "act", nR, "'em~camel(hit~name)'")')
      what = "nothing is changed"
      if hit \== .nil then what = "'"hit~name"' is done, by its rules"
      T~append('call check done == same & alike(store~get(nQ), store~get(nR)), "'''a~name''': when the response is' w what'"')
      T~append('call check \done | told == "The response: 'w'.", "'''a~name''': the list says the response"')
    end
    if a~byAdd & a~target == .nil then asked = asked * 3
    T~append('call check refused(store, "act", nQ + 50, "'name'") & standIn~heard~items ==' asked', "'''a~name''': nothing is asked about a' lst~cls~name 'that is not there"')
    keys = .array~new
    do g over a~sent
      keys~append(self~sentName(a, g))
    end
    T~append("only = .true")
    T~append("do sent over standIn~heard")
    T~append("  if jsonRead(sent)~allIndexes~sort~toString('L', ',') \== '"keys~sort~toString("L", ",")"' then only = .false")
    T~append("end")
    T~append('call check only, "'''a~name''': only what was said leaves the app"')
    if a~byAdd then do
      T~append('standIn~says = "'firstWord'"')
      T~append("asked = standIn~heard~items")
      T~append("nQ = store~add("row")")
      T~append('call check standIn~heard~items == asked + 1, "'''a~name''': it is asked once by itself when a' lst~cls~name 'is added"')
    end
    T~append("before = store~get(nQ)~copy")
    T~append('standIn~mode = "broken"')
    T~append('call check refused(store, "act", nQ, "'name'") & alike(before, store~get(nQ)), "'''a~name''': without an answer nothing is changed"')
    if a~byAdd then do
      T~append("nQ = store~add("row")")
      T~append('call check store~said~pos("could not be reached") > 0 & store~get(nQ) \== .nil, "'''a~name''': a' lst~cls~name 'is kept also when there is no answer, and that is said"')
    end
    if self~has(lst, "change") & self~sendsTyped(lst, a) then do
      T~append('standIn~mode = ""')
      T~append('standIn~says = "'lastWord'"')
      T~append("nQ = store~add("row")")
      T~append("standIn~says = '"firstWord"'")
      T~append("standIn~store = store")
      T~append("standIn~change = .array~of(nQ," self~row(lst, lst~rows[4])")")
      T~append('standIn~mode = "slow"')
      T~append('call check refused(store, "act", nQ, "'name'"), "'''a~name''': a' lst~cls~name 'that was changed while the question was asked keeps its change, and nothing is decided"')
    end
    T~append('standIn~mode = ""')
  end

/* the class that stands for the supplier, at the end of the test */
::method askStandIn
  use arg em, lst, T
  if self~llmAsks(lst)~items == 0 | \self~has(lst, "add") then return
  T~append("")
  T~append("::routine alike")
  T~append("  use strict arg one, other")
  do f over lst~columns
    T~append("  if one~"em~camel(f~name) "\== other~"em~camel(f~name) "then return .false")
  end
  T~append("  return .true")
  T~append("")
  T~append("/* answers in the place of a language model */")
  T~append("::class StandIn")
  T~append("::attribute says")
  T~append("::attribute heard get")
  T~append("::attribute mode")
  T~append("::attribute about                    -- only this question is written down")
  T~append("::attribute store")
  T~append("::attribute change")
  T~append("::method init")
  T~append("  expose says heard mode")
  T~append('  says = ""')
  T~append('  mode = ""')
  T~append("  heard = .array~new")
  T~append("::method ask")
  T~append("  expose says heard mode store change about")
  T~append("  use strict arg question, sent, words")
  T~append('  if mode == "broken" then raise syntax 93.900 array("the API could not be reached")')
  T~append("  if question == about then heard~append(sent)")
  T~append('  if mode == "slow" then store~sendWith("change", change)')
  T~append("  return says")

/* dev55: does a change of a thing of this list have to ask what belongs to it? */
::method keptFitting
  use arg lst
  do kid over lst~owned
    if \kid~stillFits then iterate
    do r over kid~whenRules
      do side over self~whenSides(r)
        if side[1] > 0 then if kid~owners[side[1]] == lst then return .true
      end
    end
    do r over kid~compares
      if r~owner == lst then return .true
      if r~partner > 0 then if kid~owners[r~partner] == lst then return .true
    end
  end
  return .false

/* is a value of the thing itself compared with what it belongs to? */
::method fitsItself
  use arg lst
  do r over lst~whenRules
    do side over self~whenSides(r)
      if side[1] == 0 then if self~isGiven(lst, side[2]) then return .true
    end
  end
  do r over lst~compares
    if r~partner == 0 then return .true
  end
  return .false

::method whenSides
  use strict arg r
  out = .array~of(.array~of(r~slot, r~field))
  do one over r~conds
    out~append(.array~of(one~slot, one~field))
  end
  return out

/* dev56: the parts of a rule with a condition, as code */
::method whenSide
  use arg em, lst, slot, field
  if slot == 0 then return "thing."em~snake(field)
  return "held(self."self~ownVar(slot)"," slot - 1")."em~snake(field)

/* the sign of a comparison; turned: the sign that says it is broken */
::method sign
  use arg op, turned, language
  same = "=="
  other = "!="
  if language == "oorexx" then do
    same = "="
    other = "\="
  end
  if op == "over" then return ">"
  if op == "under" then return "<"
  if (op == "is") \== turned then return same
  return other

::method whenTest
  use arg left, r, language
  out = ""
  word = " and "
  if r~op == "not" then word = " or "
  if language == "oorexx" then word = word~changestr("and", "&")~changestr("or", "|")
  do v over r~values
    out = out || word || left self~sign(r~op, .true, language) v
  end
  return "("out~substr(word~length + 1)")"

/* dev56: each rule with a condition is asked and kept, and asked and broken */
::method whenSteps
  use arg em, lst, language
  S = .array~new
  rexx = (language == "oorexx")
  do r over lst~whenRules
    if r~kept == .nil | r~broken == .nil then iterate
    do pass = 1 to 2
      values = r~kept
      if pass == 2 then values = r~broken
      row = lst~rows[1]~copy
      nums = ""
      do j = 1 to lst~owners~items
        sets = .directory~new
        do name over lst~ownerSets[j]~allIndexes
          sets[name] = lst~ownerSets[j][name]
        end
        mine = .false
        do i = 1 to r~keys~items
          if r~keys[i][1] \== j then iterate
          mine = .true
          sets[r~keys[i][2]] = values[i]
        end
        if \mine then do
          nums = nums || self~ownUse(lst, j)", "
          iterate
        end
        o = lst~owners[j]
        v = self~ownVar(j)
        if rexx then do
          S~append("nW"j "=" v"~add("self~memoryNums(o, v) || self~row(o, self~rowWith(o, sets, "", 0))")")
          do name over sets~allIndexes~sort
            S~append(v"~get(nW"j")~"em~camel(name) "=" sets[name])
          end
        end
        else do
          S~append("nW"j "=" v".add("self~memoryNums(o, v) || self~row(o, self~rowWith(o, sets, "", 0))")")
          do name over sets~allIndexes~sort
            S~append(v'._run("UPDATE' em~snake(o~plural) "SET" em~snake(name) '= ? WHERE number = ?", ('sets[name]", nW"j"))")
          end
        end
        nums = nums"nW"j", "
      end
      do i = 1 to r~keys~items
        if r~keys[i][1] \== 0 then iterate
        g = 0
        do f over lst~given
          g = g + 1
          if f~name == r~keys[i][2] then row[g] = values[i]
        end
      end
      given = nums || self~row(lst, row)
      if pass == 1 then do
        if rexx then do
          S~append("was = store~count")
          S~append("nX = store~@ADD@("given")")
          S~append('call check store~count == was + 1, "kept:' r~text'"')
        end
        else do
          S~append("was = store.count()")
          S~append("nX = @ADD@("given")")
          S~append('check(store.count() == was + 1, "kept:' r~text'")')
        end
      end
      else if rexx then S~append('call check refused(store, "@ADD@",' given') & store~count == was + 1, "refused:' r~text'"')
      else S~append('check(refused(@ADD@,' given') and store.count() == was + 1, "refused:' r~text'")')
    end
  end
  return S

/* a row of a list, with one value in the place of another */
::method rowWith
  use arg lst, sets, field, value
  row = lst~rows[1]~copy
  g = 0
  do f over lst~given
    g = g + 1
    if sets~hasIndex(f~name) then row[g] = sets[f~name]
    if f~name == field then row[g] = value
  end
  return row

/* .true when the value is typed, so that a change can give another */
::method isGiven
  use arg lst, field
  do f over lst~given
    if f~name == field then return .true
  end
  return .false

/* dev55: a mark that hangs on what a thing belongs to, there and gone */
::method awaySteps
  use arg em, lst, language
  S = .array~new
  rexx = (language == "oorexx")
  do m over lst~awayMarks
    nums = ""
    do j = 1 to lst~owners~items
      if j == m~slot then nums = nums"nM, "
      else nums = nums || self~ownUse(lst, j)", "
    end
    o = lst~owners[m~slot]
    v = self~ownVar(m~slot)
    yes = m~value
    no = m~value + 1
    if m~op == "not" then do
      yes = m~value + 1
      no = m~value
    end
    if m~op == "over" then do
      yes = m~value + 1
      no = m~value
    end
    if m~op == "under" then do
      yes = m~value - 1
      no = m~value
    end
    words = "'"m~words"'"
    if rexx then do
      S~append("nM =" v"~add("self~memoryNums(o, v) || self~row(o, self~rowWith(o, lst~ownerSets[m~slot], "", 0))")")
      do name over lst~ownerSets[m~slot]~allIndexes~sort
        S~append(v"~get(nM)~"em~camel(name) "=" lst~ownerSets[m~slot][name])
      end
      S~append("nX = store~@ADD@("nums || self~row(lst, lst~rows[1])")")
      S~append(v"~get(nM)~"em~camel(m~field) "=" no)
      S~append('call check \store~away(nX)~hasItem('words'), "not marked: the' m~field 'of its' o~cls~name 'is' no'"')
      S~append(v"~get(nM)~"em~camel(m~field) "=" yes)
      S~append('call check store~away(nX)~hasItem('words'), "marked: the' m~field 'of its' o~cls~name 'is' yes'"')
      if lst~closable then do
        S~append("store~closeOne(nX)")
        S~append('call check store~away(nX)~items == 0, "a closed' lst~cls~name 'is not marked"')
      end
    end
    else do
      put = v'._run("UPDATE' em~snake(o~plural) "SET"
      S~append("nM =" v".add("self~memoryNums(o, v) || self~row(o, self~rowWith(o, lst~ownerSets[m~slot], "", 0))")")
      do name over lst~ownerSets[m~slot]~allIndexes~sort
        S~append(put em~snake(name) '= ? WHERE number = ?", ('lst~ownerSets[m~slot][name]", nM))")
      end
      S~append("nX = @ADD@("nums || self~row(lst, lst~rows[1])")")
      S~append(put em~snake(m~field) '= ? WHERE number = ?", ('no", nM))")
      S~append("check("words "not in store.away(nX), 'not marked: the" m~field "of its" o~cls~name "is" no"')")
      S~append(put em~snake(m~field) '= ? WHERE number = ?", ('yes", nM))")
      S~append("check("words "in store.away(nX), 'marked: the" m~field "of its" o~cls~name "is" yes"')")
      if lst~closable then do
        S~append("store.close_one(nX)")
        S~append("check(store.away(nX) == [], 'a closed" lst~cls~name "is not marked')")
      end
    end
  end
  return S

/* dev54: the steps of a test that puts somebody in two places at once */
::method clashSteps
  use arg lst, language
  S = .array~new
  rexx = (language == "oorexx")
  cls = lst~cls
  do clash over lst~clashes
    nums = .array~new
    do how over .array~of("same", "later", "another")
      line = ""
      do j = 1 to lst~owners~items
        one = self~ownUse(lst, j)
        if j == clash~whoAt & how \== "another" then one = "nW"
        if j == clash~slotAt & how \== "later" then one = "nT"
        line = line || one", "
      end
      nums~append(line || self~row(lst, lst~rows[1]))
    end
    S~append("nW =" self~ownUse(lst, clash~whoAt))
    S~append("nT =" self~ownUse(lst, clash~slotAt))
    words = .array~of("a" clash~who~cls~name "has one" cls~name "in a" clash~slot~cls~name, "refused:" clash~text, "the same" clash~who~cls~name "in another" clash~slot~cls~name, "another" clash~who~cls~name "in the same" clash~slot~cls~name, "when the first is closed, the" clash~slot~cls~name "is free again")
    if rexx then do
      S~append("nX = store~@ADD@("nums[1]")")
      S~append('call check refused(store, "@ADD@",' nums[1]'), "'words[2]'"')
      S~append("was = store~count")
      S~append("nY = store~@ADD@("nums[2]")")
      S~append('call check store~count == was + 1, "'words[3]'"')
      S~append("nY = store~@ADD@("nums[3]")")
      S~append('call check store~count == was + 2, "'words[4]'"')
      if lst~closable then do
        S~append("store~closeOne(nX)")
        S~append("nX = store~@ADD@("nums[1]")")
        S~append('call check store~count == was + 3, "'words[5]'"')
      end
    end
    else do
      S~append("nX = @ADD@("nums[1]")")
      S~append('check(refused(@ADD@,' nums[1]'), "'words[2]'")')
      S~append("was = store.count()")
      S~append("nY = @ADD@("nums[2]")")
      S~append('check(store.count() == was + 1, "'words[3]'")')
      S~append("nY = @ADD@("nums[3]")")
      S~append('check(store.count() == was + 2, "'words[4]'")')
      if lst~closable then do
        S~append("store.close_one(nX)")
        S~append("nX = @ADD@("nums[1]")")
        S~append('check(store.count() == was + 3, "'words[5]'")')
      end
    end
  end
  return S

/* a test of the whole app adds things of many lists to the same people: where
   nobody may have two in one slot, each gets a slot of its own */
::method madeOf
  use arg lst, k, usual, language
  do clash over lst~clashes
    if clash~slotAt \== k then iterate
    o = lst~owners[k]
    above = ""
    do oo over o~owners
      above = above"made['"oo~plural"'][" || (language == "oorexx") || "], "
    end
    sets = ""
    do name over lst~ownerSets[k]~allIndexes~sort
      if language == "oorexx" then sets = sets', "'P42Camel(name)'",' lst~ownerSets[k][name]
      else sets = sets", "P42Snake(name)"="lst~ownerSets[k][name]
    end
    if language == "oorexx" then do
      made = 'lists["'o~plural'"]~add('above || self~row(o, o~rows[1])")"
      if sets \== "" then made = 'stood(lists["'o~plural'"],' made || sets")"
    end
    else do
      made = "lists['"o~plural"'].add("above || self~row(o, o~rows[1])")"
      if sets \== "" then made = "stood(lists['"o~plural"'], '"P42Snake(o~plural)"'," made || sets")"
    end
    return made
  end
  return usual

/* the word for the number of an owner in the add of an ooRexx list */
::method numVar
  use arg k
  if k == 1 then return "ownerNumber"
  return "ownerNumber"k

::method ownUse
  use arg lst, k
  if lst~fresh~hasItem(k) then return "own"k"()"
  return self~ownNum(k)

::method has
  use arg lst, op
  return lst~ops~hasItem(op)

/* dev23: .true when a list these things belong to, or whose things belong to
   them, can be closed: then the open things are counted by themselves */
::method countsOpen
  use arg lst
  if lst~closable then return .true
  do o over lst~owners
    if o~closable then return .true
  end
  return .false

/* dev45: what a thing is made with: the typed values, and the copied ones
   from the thing it belongs to (copy), or as they were (old) */
::method makeArgs
  use arg em, lst, how
  out = ""
  sep = ""
  rexx = em~language == "oorexx"
  do f over lst~columns
    if f~initial \== .nil then iterate
    c = .nil
    do one over lst~copied
      if one~field == f then c = one
    end
    select
      when c == .nil & rexx then value = em~camel(f~name)
      when c == .nil then value = em~snake(f~name)
      when rexx & how == "old" then value = "old~"em~camel(f~name)
      when how == "old" then value = "old."em~snake(f~name)
      when rexx then do
        num = "ownerNumber"
        if c~slot > 1 then num = num || c~slot
        value = self~ownVar(c~slot)"~get("num")~"em~camel(c~from~name)
      end
      otherwise value = "self."self~ownVar(c~slot)".get("em~numberOf(c~owner~cls~name)")."em~snake(c~from~name)
    end
    out = out || sep || value
    sep = ", "
  end
  return out

/* another value of a field of an owner than the one of its first test row */
::method otherValue
  use arg owner, f
  g = 0
  do h over owner~given
    g = g + 1
    if h == f then return owner~rows[4][g]
  end
  if f~type == "text" then return "other"
  return f~initial + 1

/* dev52: what is asked of a known API, with a stand-in for it: no call leaves the machine */
::method askSteps
  use arg em, lst, S, c
  cls = lst~cls
  if self~llmAsks(lst)~items == 0 | \self~has(lst, "add") then return
  do a over self~llmAsks(lst)
    name = em~verb(a~name)
    S~append("heard = []")
    S~append("")
    S~append("class StandIn:")
    S~append("    says = ''")
    S~append("    def ask(self, db, question, sent, words):")
    S~append('        if question == "'self~py(a~question)'":')
    S~append("            heard.append((question, sent, words))")
    S~append("        return self.says")
    S~append("store."self~asker(a) "= StandIn()")
    asked = a~answers~items
    firstWord = ""
    if a~target == .nil then firstWord = a~answers[1]
    else do
      tries = self~answerTries(c, a~target, lst)
      firstWord = tries[1]
      field = em~snake(a~target~name)
      want = tries[1]
      if a~target~type == "text" then want = "'"want"'"
      S~append("nQ = store.add("self~row(lst, lst~rows[1])")")
      S~append("StandIn.says = '"tries[1]"'")
      S~append("check(not refused(store.act, nQ, '"name"') and store.get(nQ)."field "==" want "and store.said == 'The response: "tries[1]".', ""'"a~name"': the response becomes the" a~target~name""")")
      S~append("held = vars(store.get(nQ))")
      do bad over tries[2]
        S~append("StandIn.says = '"bad"'")
        S~append("check(refused(store.act, nQ, '"name"') and vars(store.get(nQ)) == held, ""'"a~name"': a response that is no" a~target~name "is refused, and nothing is changed"")")
      end
      asked = 1 + tries[2]~items
      if a~byAdd then asked = asked + 1
      S~append("StandIn.says = '"tries[1]"'")
    end
    do w over a~answers
      hit = .nil
      do d over a~decides
        if d[1] == w then hit = d[2]
      end
      S~append("nQ = store.add("self~row(lst, lst~rows[1])")")
      S~append("nR = store.add("self~row(lst, lst~rows[1])")")
      S~append("StandIn.says = '"w"'")
      S~append("try:")
      S~append("    store.act(nQ, '"name"')")
      S~append("    done = True")
      S~append("except RuleBroken:")
      S~append("    done = False")
      S~append("told = store.said")
      if hit == .nil then do
        S~append("check(done and vars(store.get(nQ)) == vars(store.get(nR)), ""'"a~name"': when the response is" w "nothing is changed"")")
      end
      else do
        S~append("try:")
        S~append("    store.act(nR, '"em~verb(hit~name)"')")
        S~append("    same = True")
        S~append("except RuleBroken:")
        S~append("    same = False")
        S~append("check(done == same and vars(store.get(nQ)) == vars(store.get(nR)), ""'"a~name"': when the response is" w "'"hit~name"' is done, by its rules"")")
      end
      S~append("check(not done or told == 'The response: "w".', ""'"a~name"': the list says the response"")")
    end
    keys = ""
    do g over a~sent
      keys = keys"'"self~sentName(a, g)"', "
    end
    S~append("check(all(set(one[1]) == {"keys"} for one in heard), ""'"a~name"': only the" a~sent[1]~name || copies(" and the others that were said", a~sent~items > 1) "leave the app"")")
    if a~byAdd & a~target == .nil then asked = asked * 3
    S~append("check(refused(store.act, nQ + 50, '"name"') and len(heard) ==" asked", ""'"a~name"': nothing is asked about a" cls~name "that is not there"")")
    if a~byAdd then do
      S~append("StandIn.says = '"firstWord"'")
      S~append("asked = len(heard)")
      S~append("nQ = store.add("self~row(lst, lst~rows[1])")")
      S~append("check(len(heard) == asked + 1, ""'"a~name"': it is asked once by itself when a" cls~name "is added"")")
    end
    S~append("before = vars(store.get(nQ))")
    S~append("")
    S~append("class Broken:")
    S~append("    def ask(self, db, question, sent, words):")
    S~append('        raise RuleBroken("the API could not be reached")')
    S~append("store."self~asker(a) "= Broken()")
    S~append("check(refused(store.act, nQ, '"name"') and vars(store.get(nQ)) == before, ""'"a~name"': without an answer nothing is changed"")")
    if a~byAdd then S~append("check(store.get(store.add("self~row(lst, lst~rows[1])")) is not None and 'could not be reached' in store.said, ""'"a~name"': a" cls~name "is kept also when there is no answer, and that is said"")")
    if self~has(lst, "change") & self~sendsTyped(lst, a) then do
      S~append("nQ = store.add("self~row(lst, lst~rows[1])")")
      S~append("")
      S~append("class Slow:")
      S~append("    def ask(self, db, question, sent, words):")
      S~append("        store.change(nQ," self~row(lst, lst~rows[4])")")
      S~append("        return '"firstWord"'")
      S~append("store."self~asker(a) "= Slow()")
      S~append("check(refused(store.act, nQ, '"name"'), ""'"a~name"': a" cls~name "that was changed while the question was asked keeps its change, and nothing is decided"")")
    end
  end

/* dev51: an action of what these things belong to that does one for each of them */
::method eachSteps
  use arg em, c, lst, S
  rexx = em~language == "oorexx"
  do own over lst~owners
    do w over own~eachActs
      if w~kid \== lst | \self~has(lst, "add") then iterate
      a = self~ownVar(w~ownSlot)
      other = self~ownVar(w~slot)
      given = ""
      if w~on~args~items > 0 then given = "," w~given
      if rexx then do
        dot = "~"
        q = '"'
        act = em~camel(w~on~name)
        say = "call check "
      end
      else do
        dot = "."
        q = "'"
        act = em~verb(w~on~name)
      end
      whole = own~cls~name
      if \rexx then makeA = a".add("self~memoryNums(own, a) || self~rowOf(own, own~rows[1])")"
      else makeA = a"~add("self~memoryNums(own, a) || self~row(own, own~rows[1])")"
      nums = ""
      numsU = ""
      do k = 1 to lst~owners~items
        select
          when k == w~ownSlot then num = "pA"
          when k == w~slot then num = "pB"
          otherwise num = self~ownUse(lst, k)
        end
        nums = nums || num", "
        if k == w~slot then num = "pC"
        numsU = numsU || num", "
      end
      row = self~row(lst, lst~rows[1])
      /* the thing, as the rules of a new part want it; and then as the action wants it */
      S~append("pA =" makeA)
      self~eachPut(em, S, own, a, "pA", lst~ownerSets[w~ownSlot])
      S~append("pB =" self~ownUse(lst, w~slot))
      S~append("pC =" self~ownUse(lst, w~slot))
      if rexx then S~append("store~@ADD@("nums || row")")
      else S~append("@ADD@("nums || row")")
      self~eachPut(em, S, own, a, "pA", w~sets)
      if rexx then do
        S~append(a"~act(pA, '"act"'"given")")
        do name over w~expect~allIndexes~sort
          S~append('call check' other'~get(pB)~'em~camel(name) '=' w~expect[name]', "'act "of a" whole "does '"w~act~name"' for its" lst~cls~name": the" name "is" w~expect[name]'"')
        end
        if w~twice then do
          S~append("call check refused("a", 'act', pA, '"act"'"given"), ""'"act"' is refused a second time""")
          do name over w~expect~allIndexes~sort
            S~append('call check' other'~get(pB)~'em~camel(name) '=' w~expect[name]', "and then nothing is done again"')
          end
        end
        if w~top \== .nil then do
          S~append("pA =" makeA)
          self~eachPut(em, S, own, a, "pA", lst~ownerSets[w~ownSlot])
          S~append("pB =" self~ownUse(lst, w~slot))
          S~append("store~@ADD@("nums || row")")
          S~append("store~@ADD@("numsU || row")")
          self~eachPut(em, S, own, a, "pA", w~sets)
          fn = em~camel(w~top[1])
          S~append(other"~get(pC)~"fn "=" w~top[2])
          S~append("before =" other"~get(pB)~"fn)
          S~append("call check refused("a", 'act', pA, '"act"'"given"), ""'"act"' is refused when one of the" lst~plural "cannot do its part""")
          S~append("call check" other"~get(pB)~"fn "= before, ""and then the other one is as it was""")
          do name over self~eachState(w)
            S~append("call check" a"~get(pA)~"em~camel(name[1]) "\=" name[2]", ""and the" whole "too""")
          end
        end
      end
      else do
        S~append(a".act(pA, '"act"'"given")")
        do name over w~expect~allIndexes~sort
          S~append('check('other'.get(pB).'em~snake(name) '==' w~expect[name]', "'act "of a" whole "does '"w~act~name"' for its" lst~cls~name": the" name "is" w~expect[name]'")')
        end
        if w~twice then do
          S~append("check(refused("a".act, pA, '"act"'"given"), ""'"act"' is refused a second time"")")
          do name over w~expect~allIndexes~sort
            S~append('check('other'.get(pB).'em~snake(name) '==' w~expect[name]', "and then nothing is done again")')
          end
        end
        S~append("pA =" makeA)
        self~eachPut(em, S, own, a, "pA", lst~ownerSets[w~ownSlot])
        S~append("pB =" self~ownUse(lst, w~slot))
        S~append("@ADD@("nums || row")")
        S~append("@ADD@("numsU || row")")
        self~eachPut(em, S, own, a, "pA", w~sets)
        S~append("before = (vars("a".get(pA)), vars("other".get(pB)))")
        S~append("whole =" other".act")
        S~append(other".act = lambda number, *more: whole(number, *more) if number == pB else" other".get(0)")
        S~append("check(refused("a".act, pA, '"act"'"given"), ""'"act"' is refused when one of the" lst~plural "cannot do its part"")")
        S~append("del" other".act")
        S~append("check((vars("a".get(pA)), vars("other".get(pB))) == before, ""and then the" whole "and the other" w~owner~cls~name "are as they were"")")
        S~append("others =" a".holders[:]")
        S~append(a".holders.clear()")
        S~append("check(refused("a".act, pA, '"act"'"given"), ""'"act"' is refused while the list of" lst~plural "is not open"")")
        S~append(a".holders.extend(others)")
      end
    end
  end

/* the words and numbers an action gives: after a refusal they are not there */
::method eachState
  use arg w
  out = .array~new
  do e over w~on~effects
    if e~dir == "set" then if e~thing == .nil | e~thing == "" then out~append(.array~of(e~field, e~value))
  end
  return out

::method eachPut
  use arg em, S, owner, var, number, sets
  do name over sets~allIndexes~sort
    if em~language == "oorexx" then S~append(var"~get("number")~"em~camel(name) "=" sets[name])
    else S~append("put("var", '"em~snake(owner~plural)"'," number", '"em~snake(name)"'," sets[name]")")
  end

/* dev45: the words that end a wait, as a test on the thing */
::method doneWords
  use arg em, lst, what
  rexx = em~language == "oorexx"
  out = ""
  sep = ""
  do nd over lst~notDue
    if rexx then out = out || sep || what"~"em~camel(nd~field) "=" nd~value
    else out = out || sep || what"."em~snake(nd~field) "==" nd~value
    if rexx then sep = " | "
    else sep = " or "
  end
  return out

/* dev44: the places of the owners that actions change, each once */
::method actSlots
  use arg acts
  out = .array~new
  do w over acts
    if \out~hasItem(w~slot) then out~append(w~slot)
  end
  return out

/* dev44: the lines after "from" are one piece of work: all of it is kept or
   nothing, and nobody else changes the database meanwhile */
::method whole
  use arg L, from
  do i = from + 1 to L~items
    if L[i] \== "" then L[i] = "    "L[i]
  end
  L~insert("        with together(self):", from)

/* dev44: the one database of a package */
::method databaseFile
  use arg em, pack
  L = .array~new
  L~append('"""Package' pack': one database for all its lists.')
  L~append("")
  L~append(em~header)
  L~append("")
  L~append("Lists that name the same place use one connection in a thread. A change that goes")
  L~append("through more than one list (an order line that takes stock from a product) is one")
  L~append("transaction: all of it is kept, or nothing. While it runs no other program changes")
  L~append('the database, so two buyers cannot both take the last one."""')
  L~append("import contextlib")
  L~append("import os")
  L~append("import sqlite3")
  L~append("import threading")
  L~append("")
  L~append("")
  L~append("class Database:")
  L~append("    _here = threading.local()")
  L~append("")
  L~append("    @classmethod")
  L~append("    def at(cls, path, on_mysql=None):")
  L~append('        """The database at a file, or on a MySQL server. A database in memory is always a new one."""')
  L~append("        if on_mysql is None and path == ':memory:':")
  L~append("            return cls(path, None)")
  L~append("        if on_mysql is None:")
  L~append("            name = os.path.abspath(path)")
  L~append("        else:")
  L~append("            name = repr(sorted((key, str(value)) for key, value in on_mysql.items()))")
  L~append("        # a program that forks must not share a connection")
  L~append("        if getattr(cls._here, 'program', None) != os.getpid():")
  L~append("            cls._here.program = os.getpid()")
  L~append("            cls._here.known = {}")
  L~append("        if name not in cls._here.known:")
  L~append("            cls._here.known[name] = cls(path, on_mysql)")
  L~append("        return cls._here.known[name]")
  L~append("")
  L~append("    def __init__(self, path, on_mysql):")
  L~append("        self.path = path")
  L~append("        self.on_mysql = on_mysql")
  L~append("        self.link = None")
  L~append("        self.depth = 0")
  L~append("")
  L~append("    def cursor(self):")
  L~append("        if self.link is None:")
  L~append("            if self.on_mysql is None:")
  L~append("                # a transaction begins only where it is said; another program's is waited for")
  L~append("                self.link = sqlite3.connect(self.path, timeout=30, isolation_level=None)")
  L~append("            else:")
  L~append("                import mysql.connector")
  L~append("                self.link = mysql.connector.connect(**self.on_mysql)")
  L~append("                self.link.autocommit = True")
  L~append("        return self.link.cursor()")
  L~append("")
  L~append("    def run(self, sql, values=()):")
  L~append('        """One statement; the mark of a value is ? in sqlite3 and %s in MySQL."""')
  L~append("        cursor = self.cursor()")
  L~append("        if self.on_mysql is not None:")
  L~append("            sql = sql.replace('?', '%s')")
  L~append("            # what a change reads is held until the change is kept")
  L~append("            if self.depth > 0 and sql.startswith('SELECT'):")
  L~append("                sql += ' FOR UPDATE'")
  L~append("        cursor.execute(sql, values)")
  L~append("        return cursor")
  L~append("")
  L~append("    def begin(self):")
  L~append("        if self.depth == 0:")
  L~append("            self.cursor().execute('BEGIN IMMEDIATE' if self.on_mysql is None else 'START TRANSACTION')")
  L~append("        self.depth += 1")
  L~append("")
  L~append("    def end(self, keep):")
  L~append("        self.depth -= 1")
  L~append("        if self.depth == 0:")
  L~append("            self.cursor().execute('COMMIT' if keep else 'ROLLBACK')")
  L~append("")
  L~append("    def close(self):")
  L~append('        """The next statement opens it again."""')
  L~append("        if self.link is not None:")
  L~append("            self.link.close()")
  L~append("        self.link = None")
  L~append("")
  L~append("")
  L~append("def _databases(store, seen, found):")
  L~append('    """The databases of a list, of what it belongs to, and of what belongs to it."""')
  L~append("    if id(store) in seen:")
  L~append("        return found")
  L~append("    seen.add(id(store))")
  L~append("    if store.db not in found:")
  L~append("        found.append(store.db)")
  L~append("    for name, other in vars(store).items():")
  L~append("        if name.startswith('owners'):")
  L~append("            _databases(other, seen, found)")
  L~append("    for other in store.holders:")
  L~append("        _databases(other, seen, found)")
  L~append("    return found")
  L~append("")
  L~append("")
  L~append("@contextlib.contextmanager")
  L~append("def together(store):")
  L~append('    """One piece of work on a list and the lists it touches: kept whole, or not at all."""')
  L~append("    begun = []")
  L~append("    try:")
  L~append("        for database in sorted(_databases(store, set(), []), key=lambda one: (str(one.path), id(one))):")
  L~append("            database.begin()")
  L~append("            begun.append(database)")
  L~append("        yield")
  L~append("    except BaseException:")
  L~append("        while begun:")
  L~append("            begun.pop().end(False)")
  L~append("        raise")
  L~append("    while begun:")
  L~append("        begun.pop().end(True)")
  return L

::method ownersFirst
  use arg c
  order = .array~new
  do c~lists~items
    do lst over c~lists
      if order~hasItem(lst) then iterate
      ready = .true
      do o over lst~owners
        if \order~hasItem(o) then ready = .false
      end
      if ready then order~append(lst)
    end
  end
  return order

/* dev43: things that can be neither closed nor removed (the lines of an order)
   are finished as they are: they do not keep what they belong to open for ever */
::method blocksClose
  use arg lst
  return lst~closable | lst~ops~hasItem("remove")

/* dev24: what the list can be asked by, each field once */
::method shownBy
  use arg lst
  out = .array~new
  seen = .directory~new
  if lst~only \== .nil then do
    out~append(lst~only~field)
    seen[lst~only~field~name] = 1
  end
  do sw over lst~shows
    if seen~hasIndex(sw~field~name) then iterate
    seen[sw~field~name] = 1
    out~append(sw~field)
  end
  return out

/* dev24: the totals that the lists this one belongs to ask of it, each value once */
::method ownerAsks
  use arg lst
  out = .array~new
  seen = .directory~new
  do o over lst~owners
    do tot over o~ownerTotals
      if tot~kid~cls~name \== lst~cls~name | seen~hasIndex(tot~field~name) then iterate
      seen[tot~field~name] = 1
      out~append(tot)
    end
  end
  return out

/* dev25: the hooks of a list, each once, in the order they were said */
/* .true when the hook is one a sweep of overdue things calls */
::method dueHook
  use arg lst, hook
  do d over lst~tellsDue
    if d~hook == hook then return .true
  end
  return .false

::method hooksOf
  use arg lst
  out = .array~new
  do h over lst~tellsAdd~union(lst~tellsDue)
    if \out~hasItem(h~hook) then out~append(h~hook)
  end
  return out

::method asArray
  use arg one
  if one == .nil then return .array~new
  return .array~of(one)

::method unclosed
  use arg lst
  if lst~hideClosed then return " if not t.closed"
  return ""

/* ------------------------------------------------------------------ python3 */
::class P42ListPython public subclass P42ListBase

::method lit
  use arg f, value
  if f~type == "text" then return '"'value'"'
  return value

::method row
  use arg lst, values
  out = ""
  sep = ""
  i = 0
  do f over lst~given
    i = i + 1
    out = out || sep || self~lit(f, values[i])
    sep = ", "
  end
  return out

/* a row of another list (the owner's), in its own given values */
::method rowOf
  use arg other, values
  return self~row(other, values)

/* dev18: a list whose things belong to others is opened with their lists.
   For a test, each of those is a list in memory, with one thing in it. */
::method memoryOwners
  use arg em, o
  out = ""
  do oo over o~owners
    out = out || em~pascal(oo~cls~name)"List("self~memoryOwners(em, oo)"':memory:'), "
  end
  return out

::method memoryNums
  use arg o, var
  out = ""
  k = 0
  do oo over o~owners
    k = k + 1
    made = var"."self~ownVar(k)".add("self~memoryNums(oo, var"."self~ownVar(k)) || self~row(oo, oo~rows[1])")"
    /* dev54: what it belongs to must itself stand as the rules want it: the
       product of an order of an approved customer */
    sets = ""
    do name over o~ownerSets[k]~allIndexes~sort
      sets = sets", "P42Snake(name)"="o~ownerSets[k][name]
    end
    if sets \== "" then made = "stood("var"."self~ownVar(k)", '"P42Snake(oo~plural)"', "made || sets")"
    out = out || made", "
  end
  return out

/* dev19: a new thing of the other list for each add of a test */
::method freshLines
  use arg em, lst, k, o
  v = self~ownVar(k)
  out = .array~new
  out~append("")
  out~append("")
  out~append("made"k "= []")
  out~append("")
  out~append("")
  out~append("def own"k"():")
  out~append('    """A new' o~cls~name 'for each' lst~cls~name 'of the test: to add a' lst~cls~name 'does an action on it."""')
  out~append("    number =" v".add("self~memoryNums(o, v) || self~row(o, o~rows[1])")")
  do name over lst~ownerSets[k]~allIndexes~sort
    out~append("    put("v", '"em~snake(o~plural)"', number, '"em~snake(name)"'," lst~ownerSets[k][name]")")
  end
  out~append("    made"k".append(number)")
  out~append("    return number")
  out~append("")
  out~append("")
  return out

/* the modules of the lists above the owners of a list */
::method memoryImports
  use arg em, o, T
  do oo over o~owners
    line = "from" em~module(oo~cls~name)"_list import *"
    if \T~hasItem(line) then T~append(line)
    self~memoryImports(em, oo, T)
  end

::method sqlType
  use arg f, c, mysql
  if f~type == "text" then do
    if mysql & f~maxLen > 255 then return "TEXT"
    return "VARCHAR("f~maxLen")"
  end
  if c~ranges~hasIndex(f~name) then do
    v = c~ranges[f~name]
    if v~places > 0 then return "DECIMAL("v~width - 1","v~places")"
    return "INTEGER"
  end
  if f~type == "whole" | f~type == "int32" then return "INTEGER"
  if f~type == "int64" then return "BIGINT"
  return "DOUBLE PRECISION"

::method emit
  use arg c, em, out
  schemas = .directory~new
  do lst over c~lists
    cls = lst~cls
    dir = ""
    if cls~package \== "" then dir = cls~package"/"
    one = em~pascal(cls~name)
    mod = em~module(cls~name)
    table = em~snake(lst~plural)
    listName = one"List"
    cols = ""
    marks = ""
    sep = ""
    do f over lst~columns
      cols = cols || sep || em~snake(f~name)
      marks = marks || sep"?"
      sep = ", "
    end
    if lst~stamp then do
      cols = cols", added"
      marks = marks", ?"
    end
    /* dev18: a thing can belong to more than one other thing; each is a
       number of its own.  The first one said is "the owner". */
    own = ""
    ownCol = ""
    ownParams = ""
    ownNums = ""
    k = 0
    do o over lst~owners
      k = k + 1
      col = em~numberOf(o~cls~name)""
      if k == 1 then ownCol = col
      own = own || self~ownVar(k)", "
      cols = cols"," col
      marks = marks", ?"
      ownParams = ownParams || col", "
      ownNums = ownNums || self~ownUse(lst, k)", "
    end
    /* dev23: the day and time a thing was closed; empty while it is open */
    closable = lst~closable
    get = "get"
    if closable then do
      cols = cols", closed"
      marks = marks", ?"
      get = "_open"
    end
    params = ""
    sep = ""
    sets = ""
    do f over lst~given
      params = params || sep || em~snake(f~name)
      sets = sets || sep || em~snake(f~name) "= ?"
      sep = ", "
    end
    order = "number"
    if lst~order == "newest" then order = "number DESC"
    else if lst~order == "field" then order = em~snake(lst~orderField)", number"

    /* the table, in two dialects */
    do mysql over .array~of(.false, .true)
      S = .array~new
      S~append("--" em~header)
      S~append("-- line" lst~line": a list of" lst~plural)
      S~append("CREATE TABLE IF NOT EXISTS" table "(")
      if mysql then S~append("  number BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,")
      else S~append("  number INTEGER PRIMARY KEY AUTOINCREMENT,")
      n = 0
      do f over lst~columns
        n = n + 1
        comma = ","
        if n == lst~columns~items & \lst~stamp & lst~owner == .nil & \closable then comma = ""
        S~append("  "em~snake(f~name) self~sqlType(f, c, mysql) "NOT NULL"comma)
      end
      if lst~stamp & (lst~owner \== .nil | closable) then S~append("  added VARCHAR(19) NOT NULL,")
      else if lst~stamp then S~append("  added VARCHAR(19) NOT NULL")
      k = 0
      do o over lst~owners
        k = k + 1
        comma = ","
        if k == lst~owners~items & \closable then comma = ""
        S~append("  "em~numberOf(o~cls~name)" INTEGER NOT NULL"comma)
      end
      if closable then S~append("  closed VARCHAR(19) NOT NULL")
      if mysql then S~append(") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;")
      else S~append(");")
      /* dev18: every table of a package is in its schema file.  Up to dev17
         each list wrote the file again, and only the last table was in it. */
      key = dir"schema.sql"
      if mysql then key = dir"schema_mysql.sql"
      if \schemas~hasIndex(key) then schemas[key] = .array~new
      else schemas[key]~append("")
      do line over S
        if line~abbrev("--") & line~pos("-- line") == 0 & schemas[key]~items > 0 then iterate
        schemas[key]~append(line)
      end
      made = .array~new
      do line over S
        if \line~abbrev("--") then made~append(line~strip)
      end
      if mysql then createMy = made
      else create = made
    end

    L = .array~new
    L~append('"""Package' cls~package': the list of' lst~plural', in a SQL table.')
    L~append("")
    L~append(em~header)
    L~append('"""')
    if lst~stamp | closable | self~usesClock(lst) then L~append("import datetime")
    if self~hooksOf(lst)~items > 0 then L~append("import logging")
    L~append("")
    L~append("from database import Database, together")
    if self~llmAsks(lst)~items > 0 then L~append("from known_api import Decisions, Llm, Number, RasenFalcon, Words")
    if self~vatAsks(lst)~items > 0 then L~append("from known_api import Number, RasenFalcon")
    L~append("from rule_broken import RuleBroken")
    L~append("from" mod "import *")
    L~append("")
    L~append("")
    hooks = self~hooksOf(lst)
    if hooks~items > 0 then do
      list = ""
      do h over hooks
        list = list"'"h"', "
      end
      L~append("class" one"Outside:")
      L~append('    """What the list tells the outside. By itself it only records: nothing is sent,')
      L~append('    printed or read until someone gives a hook a routine with on()."""')
      L~append("")
      L~append("    HOOKS = ("list")")
      L~append("")
      L~append("    def __init__(self):")
      L~append("        self.record = []")
      L~append("        # (hook, number, the day it was due or '', the reason): told and not done.")
      L~append("        # Nothing retries it; whoever reads the list may tell again on purpose.")
      L~append("        self.failed = []")
      L~append("        self._routines = {}")
      L~append("")
      L~append("    def on(self, hook, routine):")
      L~append("        if hook not in self.HOOKS:")
      L~append('            raise RuleBroken("there is no hook called " + str(hook))')
      L~append("        self._routines[hook] = routine")
      L~append("")
      L~append('    def tell(self, hook, number, thing, day=""):')
      L~append('        """The change is already made: a routine that fails leaves it, and is recorded."""')
      L~append("        self.record.append((hook, number))")
      L~append("        routine = self._routines.get(hook)")
      L~append("        if routine is None:")
      L~append("            return")
      L~append("        try:")
      L~append("            routine(number, thing)")
      L~append("        except Exception as broken:")
      L~append("            self.failed.append((hook, number, day, str(broken)))")
      L~append('            logging.getLogger(__name__).warning("the hook %s did not work for number %s: %s", hook, number, broken)')
      L~append("")
      L~append("")
    end
    L~append("class" listName":")
    L~append('    """The same list on two databases: sqlite3 in a file of this machine, or a')
    L~append("    MySQL server (on_mysql= the arguments of mysql.connector.connect). On the estate")
    L~append('    the MySQL server is Ringer, the MySQL front of NoSQLServer."""')
    L~append("")
    place = '":memory:"'
    /* dev44: one file for the lists of a package, so that a change that goes
       through two lists is one transaction.  Up to dev43 each list had a file. */
    if lst~kept then do
      place = '"'table'.db"'
      if cls~package \== "" then place = '"'em~snake(cls~package)'.db"'
    end
    outsideArg = ""
    if self~hooksOf(lst)~items > 0 then outsideArg = ", outside=None"
    L~append("    def __init__(self," own"path="place", on_mysql=None"outsideArg"):")
    L~append("        self.plural = '"lst~plural"'")
    L~append("        # the lists whose things belong to a thing of this list")
    L~append("        self.holders = []")
    k = 0
    do o over lst~owners
      k = k + 1
      v = self~ownVar(k)
      L~append("        self."v "=" v)
      if k == 1 then L~append("        # one list of" lst~plural "for an owner: a list that was opened again takes the place of the earlier one")
      L~append("        "v".holders[:] = [held for held in "v".holders if held.plural != self.plural] + [self]")
    end
    L~append("        # one connection for every list that names the same place")
    L~append("        self.db = Database.at(path, on_mysql)")
    L~append("        if on_mysql is None:")
    L~append("            self._run(")
    do line over create
      L~append('                "'line~strip("T", ";")' "')
    end
    L~append("            )")
    L~append("        else:")
    L~append("            self._run(")
    do line over createMy
      L~append('                "'line~strip("T", ";")' "')
    end
    L~append("            )")
    if lst~tellsDue~items > 0 then L~append('        self._run("CREATE TABLE IF NOT EXISTS' table'_told (number INTEGER NOT NULL PRIMARY KEY, day VARCHAR(19) NOT NULL)")')
    L~append("        self.said = ''")
    if self~llmAsks(lst)~items > 0 then do
      L~append("        # who answers the questions; another object with ask(...) can take its place")
      if self~askers(lst)~hasItem("rules") then L~append("        self.rules = Decisions(RasenFalcon("c~apiMost"))")
      if self~askers(lst)~hasItem("api") then L~append("        self.api = Llm('"c~llm~provider"', '"c~llm~modelName"'," c~apiMost")")
    end
    if self~vatAsks(lst)~items > 0 then do
      L~append("        # who works out the VAT; another object with vat(...) can take its place")
      L~append("        self.falcon = RasenFalcon("c~apiMost")")
    end
    if self~hooksOf(lst)~items > 0 then L~append("        self.outside = outside if outside is not None else" one"Outside()")
    if lst~stamp | closable | self~usesClock(lst) then do
      L~append("        # the clock: a test puts its own in its place")
      L~append("        self.clock = lambda: datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')")
    end
    L~append("")
    L~append("    def _run(self, sql, values=()):")
    L~append('        """One statement, with ? for a value."""')
    L~append("        return self.db.run(sql, values)")
    L~append("")
    L~append("    def close(self):")
    L~append("        self.db.close()")
    L~append("")
    L~append("    def count(self):")
    L~append('        return self._run("SELECT COUNT(*) FROM' table'").fetchone()[0]')
    L~append("")
    L~append("    def _thing(self, row):")
    L~append("        thing =" one".__new__("one")")
    i = 0
    do f over lst~columns
      i = i + 1
      if f~type \== "text" & self~sqlType(f, c, .false)~abbrev("DECIMAL") then L~append("        thing."em~snake(f~name) "= float(row["i"])")
      else L~append("        thing."em~snake(f~name) "= row["i"]")
    end
    if lst~stamp then L~append("        thing.added = row["i + 1"]")
    k = 0
    do o over lst~owners
      k = k + 1
      L~append("        thing."em~numberOf(o~cls~name)" = row["i + k + lst~stamp"]")
    end
    if closable then L~append("        thing.closed = row["i + lst~owners~items + lst~stamp + 1"]")
    L~append("        return thing")
    L~append("")
    L~append("    def get(self, number):")
    L~append('        row = self._run("SELECT number,' cols 'FROM' table 'WHERE number = ?", (number,)).fetchone()')
    L~append("        if row is None:")
    L~append('            raise RuleBroken("there is no' cls~name '" + str(number))')
    L~append("        return self._thing(row)")
    L~append("")
    L~append("    def all(self):")
    L~append('        """Every' cls~name 'with its number, the' lst~order 'first."""')
    L~append('        rows = self._run("SELECT number,' cols 'FROM' table 'ORDER BY' order'").fetchall()')
    L~append("        return [(row[0], self._thing(row)) for row in rows]")
    if self~has(lst, "add") then do
      L~append("")
      if lst~owner \== .nil then do
        L~append("    def add(self," ownParams || params"):")
        addFrom = L~items
        k = 0
        do o over lst~owners
          k = k + 1
          opened = "get"
          if o~closable then opened = "_open"
          L~append("        self."self~ownVar(k)"."opened"("em~numberOf(o~cls~name)")")
        end
        /* what the other thing must be like, before anything is kept */
        do r over lst~newRules
          if r~partner \== .nil then iterate
          bad = "!="
          if r~op == "not" then bad = "=="
          if r~op == "over" then bad = ">"
          if r~op == "under" then bad = "<"
          value = r~value
          L~append("        if self."self~ownVar(r~slot)".get("em~numberOf(r~owner~cls~name)")."em~snake(r~field) bad value":")
          L~append('            raise RuleBroken("'r~text'")')
        end
        /* dev54: nobody is in two places at once, over every list that counts */
        do clash over lst~clashes
          kids = ""
          do kid over clash~kids
            kids = kids"'"kid~plural"': '"kid~cls~name"', "
          end
          L~append("        for holder in self."self~ownVar(clash~whoAt)".holders:")
          L~append("            kind = {"kids~strip"}.get(holder.plural)")
          L~append("            if kind is not None:")
          L~append("                there = holder.at_once("em~numberOf(clash~who~cls~name)", '"clash~who~plural"'," em~numberOf(clash~slot~cls~name)", '"clash~slot~plural"')")
          L~append("                if there is not None:")
          L~append('                    raise RuleBroken("'clash~text': there is " + kind + " " + str(there))')
        end
      end
      else do
        L~append("    def add(self," params"):")
        addFrom = L~items
      end
      L~append("        thing =" one"("self~makeArgs(em, lst, "copy")")")
      do f over lst~columns
        if f~initial == "today" then L~append("        thing."em~snake(f~name) "= self.clock()[:10]")
      end
      if cls~dayOrderUntyped == .true then L~append("        thing._days_in_order()")
      if lst~compares~items + lst~whenRules~items > 0 then do
        nums = ""
        do o over lst~owners
          nums = nums || em~numberOf(o~cls~name)", "
        end
        L~append("        self._compared(thing, ("nums~strip"))")
      end
      /* dev19: the action on the thing it belongs to, with that action's own
         rules.  It comes after every check of the new thing and before the
         thing is kept: when it refuses, nothing is added. */
      do w over lst~addActs
        value = ""
        if w~kind == "number" then value = "," w~value
        if w~kind == "field" then value = ", thing."em~snake(w~field~name)
        L~append("        self."self~ownVar(w~slot)".act("em~numberOf(w~owner~cls~name)', "'em~verb(w~act~name)'"'value")  #" w~text)
      end
      values = ""
      do f over lst~columns
        values = values"thing."em~snake(f~name)", "
      end
      if lst~stamp then do
        L~append("        thing.added = self.clock()")
        values = values"thing.added, "
      end
      values = values || ownParams
      if closable then do
        L~append("        thing.closed = ''")
        values = values"thing.closed, "
      end
      L~append('        done = self._run("INSERT INTO' table '('cols') VALUES ('marks')", ('values'))')
      self~whole(L, addFrom)
      L~append('        self.said = "'self~py(self~saying(lst, "add"))'"')
      do h over lst~tellsAdd
        L~append("        self.outside.tell('"h~hook"', done.lastrowid, self.get(done.lastrowid))  #" h~text)
      end
      do a over self~llmAsks(lst)
        if \a~byAdd then iterate
        L~append("        number = done.lastrowid")
        L~append("        added = self.said")
        L~append("        if self.db.depth == 0:")
        L~append("            try:")
        L~append("                self.said = added + ' ' + 'The response: ' + self.ask_"em~verb(a~name)"(number) + '.'")
        L~append("            except RuleBroken as broken:")
        L~append("                # it is kept as it was added: a person can ask again or decide")
        L~append("                self.said = added + ' ' + str(broken)")
      end
      L~append("        return done.lastrowid")
    end
    if self~has(lst, "change") then do
      L~append("")
      L~append("    def change(self, number," params"):")
      from = L~items
      values = ""
      do f over lst~given
        values = values"thing."em~snake(f~name)", "
      end
      if cls~autos~items > 0 then do
        /* dev18: a changed value can set off a change by itself; the other
           values are those the thing had, and every value is kept */
        L~append("        old = self."get"(number)")
        L~append("        thing =" one"("self~makeArgs(em, lst, "old")")")
        values = ""
        setsAll = ""
        sep = ""
        do f over lst~columns
          if \lst~given~hasItem(f) then L~append("        thing."em~snake(f~name) "= old."em~snake(f~name))
          values = values"thing."em~snake(f~name)", "
          setsAll = setsAll || sep || em~snake(f~name) "= ?"
          sep = ", "
        end
        L~append("        thing._settle()")
        L~append('        self._run("UPDATE' table 'SET' setsAll 'WHERE number = ?", ('values'number))')
      end
      else do
        if lst~copied~items > 0 then L~append("        old = self."get"(number)")
        else L~append("        self."get"(number)")
        L~append("        thing =" one"("self~makeArgs(em, lst, "old")")")
        L~append('        self._run("UPDATE' table 'SET' sets 'WHERE number = ?", ('values'number))')
      end
      /* dev55: what belongs to it must still fit, and it must fit itself */
      late = L[L~items]
      if self~keptFitting(lst) | self~fitsItself(lst) | cls~dayOrderUntyped == .true then do
        L~remove(L~items)
        L = self~checkedChange(em, lst, L)
        L~append(late)
      end
      self~whole(L, from)
      L~append('        self.said = "'self~py(self~saying(lst, "change"))'"')
    end
    if self~has(lst, "remove") then do
      L~append("")
      L~append("    def remove(self, number):")
      from = L~items
      L~append("        self.get(number)")
      L~append("        for holder in self.holders:")
      L~append("            if holder.count_of(number, self.plural) > 0:")
      L~append('                raise RuleBroken("the' cls~name '" + str(number) + " still has " + holder.plural)')
      L~append('        self._run("DELETE FROM' table 'WHERE number = ?", (number,))')
      self~whole(L, from)
      L~append('        self.said = "'self~py(self~saying(lst, "remove"))'"')
    end
    if closable then do
      L~append("")
      L~append("    def _open(self, number):")
      L~append('        """The' cls~name', refused when it is closed."""')
      L~append("        thing = self.get(number)")
      L~append("        if thing.closed:")
      L~append('            raise RuleBroken("the' cls~name '" + str(number) + " is closed")')
      L~append("        return thing")
      L~append("")
      L~append("    def close_one(self, number):")
      L~append('        """Close one' cls~name': it stays in the list, with the day and time it was closed."""')
      from = L~items
      L~append("        thing = self._open(number)")
      L~append("        for holder in self.holders:")
      L~append("            # a thing that can be neither closed nor removed does not count as open")
      L~append("            if not (hasattr(holder, 'close_one') or hasattr(holder, 'remove')):")
      L~append("                continue")
      L~append("            if holder.open_count_of(number, self.plural) > 0:")
      L~append('                raise RuleBroken("the' cls~name '" + str(number) + " still has open " + holder.plural)')
      do w over lst~closeActs
        value = ""
        if w~kind == "number" then value = "," w~value
        if w~kind == "field" then value = ", thing."em~snake(w~field~name)
        L~append("        self."self~ownVar(w~slot)".act(thing."em~numberOf(w~owner~cls~name)", '"em~verb(w~act~name)"'"value")  #" w~text)
      end
      L~append('        self._run("UPDATE' table 'SET closed = ? WHERE number = ?", (self.clock(), number))')
      self~whole(L, from)
      L~append('        self.said = "'self~py(self~saying(lst, "close"))'"')
    end
    if lst~owner \== .nil then do
      known = ""
      names = ""
      sep = ""
      do o over lst~owners
        known = known"'"o~plural"': '"em~numberOf(o~cls~name)"', "
        names = names || sep || o~plural
        sep = " or "
      end
      L~append("")
      L~append("    def _column(self, whose):")
      L~append('        """The number a' cls~name 'holds of the thing it belongs to:' names'."""')
      L~append("        columns = {"known"}")
      L~append("        if whose is None:")
      L~append("            return '"ownCol"'")
      L~append("        if whose not in columns:")
      L~append('            raise RuleBroken("a' cls~name 'belongs to no " + str(whose))')
      L~append("        return columns[whose]")
      L~append("")
      L~append("    def of(self, number, whose=None):")
      L~append('        """Every' cls~name 'of one' lst~owner~cls~name', in the order of the list. whose= names another list it belongs to."""')
      L~append('        rows = self._run("SELECT number,' cols 'FROM' table 'WHERE " + self._column(whose) + " = ? ORDER BY' order'", (number,)).fetchall()')
      L~append("        return [(row[0], self._thing(row)) for row in rows]")
      L~append("")
      L~append("    def count_of(self, number, whose=None):")
      L~append('        return self._run("SELECT COUNT(*) FROM' table 'WHERE " + self._column(whose) + " = ?", (number,)).fetchone()[0]')
      if self~countsOpen(lst) then do
        L~append("")
        L~append("    def open_count_of(self, number, whose=None):")
        if closable then L~append('        return self._run("SELECT COUNT(*) FROM' table 'WHERE " + self._column(whose) + " = ? AND closed = ?", (number, "")).fetchone()[0]')
        else L~append("        return self.count_of(number, whose)")
      end
    end
    if lst~compares~items + lst~whenRules~items > 0 then do
      L~append("")
      L~append("    def _compared(self, thing, numbers, changed=None):")
      L~append('        """Two things that a' cls~name 'belongs to must fit each other. changed: (list, number, what it will be)."""')
      L~append("        def held(listed, place):")
      L~append("            if changed is not None and changed[0] == listed.plural and changed[1] == numbers[place]:")
      L~append("                return changed[2]")
      L~append("            return listed.get(numbers[place])")
      L~append("")
      do r over lst~compares
        bad = "!="
        if r~op == "not" then bad = "=="
        if r~op == "over" then bad = ">"
        if r~op == "under" then bad = "<"
        other = "thing"
        if r~partner > 0 then other = "held(self."self~ownVar(r~partner)"," r~partner - 1")"
        L~append("        if held(self."self~ownVar(r~slot)"," r~slot - 1")."em~snake(r~field) bad other"."em~snake(r~partnerField)":")
        L~append('            raise RuleBroken("'r~text'")')
      end
      do r over lst~whenRules
        left = self~whenSide(em, lst, r~slot, r~field)
        condition = ""
        do one over r~conds
          condition = condition "and" self~whenSide(em, lst, one~slot, one~field) self~sign(one~cop, .false, "python") one~cvalue
        end
        L~append("        if" condition~substr(6) "and" self~whenTest(left, r, "python")":")
        L~append('            raise RuleBroken("'r~text'")')
      end
      if lst~stillFits then do
        L~append("")
        L~append("    def still_fits(self, number, whose, new):")
        L~append('        """Refused when a change of what it belongs to would break this for a' cls~name 'that is there."""')
        L~append("        for n, thing in self.of(number, whose):")
        if closable then L~~append("            if thing.closed:")~append("                continue")
        nums = ""
        do o over lst~owners
          nums = nums"thing."em~numberOf(o~cls~name)", "
        end
        L~append("            try:")
        L~append("                self._compared(thing, ("nums~strip"), (whose, number, new))")
        L~append("            except RuleBroken as broken:")
        L~append('                raise RuleBroken(str(broken) + ":' cls~name '" + str(n) + " is there") from None')
      end
    end
    if lst~clashes~items > 0 then do
      L~append("")
      L~append("    def at_once(self, number, whose, other, others):")
      L~append('        """The number of a' cls~name 'of this one in that one' || copies(", open ones only", closable)'; None when there is none."""')
      L~append('        return self._run("SELECT MIN(number) FROM' table 'WHERE " + self._column(whose) + " = ? AND " + self._column(others) + " = ?' || copies(" AND closed = ''", closable)'", (number, other)).fetchone()[0]')
    end
    /* dev18: a total over the list.  It is added up here and not by the
       database, so it is the same sum on sqlite3 and on MySQL. */
    do tot over lst~totals
      L~append("")
      L~append("    def total_"em~snake(tot~field~name)"(self):")
      L~append('        """' || tot~text || '"""')
      L~append("        return round(sum(thing."em~snake(tot~field~name) "for number, thing in self.all())," tot~places")")
    end
    /* dev24: the total of the things of one owner */
    do tot over self~ownerAsks(lst)
      L~append("")
      L~append("    def total_"em~snake(tot~field~name)"_of(self, number, whose=None):")
      L~append('        """' || tot~text || '"""')
      L~append("        return round(sum(thing."em~snake(tot~field~name) "for n, thing in self.of(number, whose))," tot~places")")
    end
    /* dev24: the list shown by a value; picked here, not by the database */
    by = self~shownBy(lst)
    if by~items > 0 then do
      names = ""
      do f over by
        names = names"'"em~snake(f~name)"', "
      end
      L~append("")
      L~append("    def where(self, field, value):")
      L~append('        """Every' cls~name 'where the field has the value, in the order of the list."""')
      L~append("        if field not in ("names"):")
      L~append("            raise RuleBroken('the list cannot be shown by ' + str(field))")
      L~append("        return [(number, thing) for number, thing in self.all() if getattr(thing, field) == value]")
    end
    /* dev20: the day a thing is due, worked out from the day it was added */
    if lst~due \== .nil then do
      days = lst~due~days
      if lst~due~how == "field" then days = "int(thing."em~snake(lst~due~field~name)")"
      L~append("")
      L~append("    def due(self, number):")
      L~append('        """' || lst~due~text || '. The day, as 2027-01-31."""')
      L~append("        thing = self.get(number)")
      from = "thing.added[:10]"
      if lst~due~how == "before" | lst~due~how == "after" then from = "thing."em~snake(lst~due~field~name)
      if lst~due~how == "before" then days = "-"days
      if self~mayBeNoDay(lst) then do
        L~append("        if not" from":")
        L~append("            return ''")
      end
      L~append("        day = datetime.date.fromisoformat("from") + datetime.timedelta(days="days")")
      L~append("        return day.isoformat()")
      L~append("")
      L~append("    def overdue(self, number):")
      L~append('        """True from the day after the day the' cls~name 'is due, by the clock of the list."""')
      if lst~notDue~items > 0 then do
        L~append("        thing = self.get(number)")
        L~append("        if" self~doneWords(em, lst, "thing")":")
        L~append("            return False")
      end
      if self~mayBeNoDay(lst) then do
        L~append("        if not self.due(number):")
        L~append("            return False")
      end
      if closable then L~append("        return not self.get(number).closed and self.clock()[:10] > self.due(number)")
      else L~append("        return self.clock()[:10] > self.due(number)")
    end
    if lst~tellsDue~items > 0 then do
      L~append("")
      L~append("    def tell_overdue(self):")
      L~append('        """Tells the outside, once for each thing and day it was due. The numbers told now."""')
      L~append("        told = []")
      L~append("        for number, thing in self.all():")
      L~append("            if not self.overdue(number):")
      L~append("                continue")
      L~append("            day = self.due(number)")
      L~append("            with together(self):")
      L~append('                row = self._run("SELECT day FROM' table'_told WHERE number = ?", (number,)).fetchone()')
      L~append("                known = row is not None and row[0] == day")
      L~append("                if not known:")
      L~append('                    self._run("DELETE FROM' table'_told WHERE number = ?", (number,))')
      L~append('                    self._run("INSERT INTO' table'_told (number, day) VALUES (?, ?)", (number, day))')
      L~append("            if known:")
      L~append("                continue")
      do h over lst~tellsDue
        L~append("            self.outside.tell('"h~hook"', number, thing, day)  #" h~text)
      end
      L~append("            told.append(number)")
      L~append("        return told")
    end
    if lst~finds~items > 0 then do
      /* dev41: the search is made here, not by SQL, on the text a number is
         shown with, so that every language finds the same things */
      test = ""
      sep = ""
      do field over lst~finds
        value = "str(thing."em~snake(field)")"
        places = self~shownPlaces(lst, c, field)
        if places >= 0 then value = "('%."places"f' % thing."em~snake(field)")"
        else if places == -2 then value = "('%.9f' % thing."em~snake(field)").rstrip('0').rstrip('.')"
        test = test || sep"part in" value".encode().lower()"
        sep = " or "
      end
      L~append("")
      L~append("    def find(self, text):")
      L~append('        """Every' cls~name 'that has the text in its' lst~finds~toString("L", " or its ")', in the order of the list."""')
      L~append("        part = str(text).encode().lower()")
      L~append("        return [(number, thing) for number, thing in self.all()")
      L~append("                if" test"]")
    end
    if lst~mark \== .nil then do
      sign = "=="
      if lst~mark~op == "over" then sign = ">"
      if lst~mark~op == "under" then sign = "<"
      L~append("")
      L~append("    def marked(self, thing):")
      L~append('        """' || lst~mark~text || '"""')
      test = ""
      sep = ""
      do m over lst~marks
        sign = "=="
        if m~op == "over" then sign = ">"
        if m~op == "under" then sign = "<"
        test = test || sep"thing."em~snake(m~field) sign m~value
        sep = " or "
      end
      L~append("        return" test)
    end
    if lst~awayMarks~items > 0 then do
      L~append("")
      L~append("    def away(self, number):")
      L~append('        """What somebody must look at, in words: it hangs on what a' cls~name 'belongs to."""')
      L~append("        thing = self.get(number)")
      if closable then L~~append("        if thing.closed:")~append("            return []")
      L~append("        out = []")
      do m over lst~awayMarks
        sign = "=="
        if m~op == "not" then sign = "!="
        if m~op == "over" then sign = ">"
        if m~op == "under" then sign = "<"
        L~append("        if self."self~ownVar(m~slot)".get(thing."em~numberOf(lst~owners[m~slot]~cls~name)")."em~snake(m~field) sign m~value":  #" m~text)
        L~append("            out.append('"m~words"')")
      end
      L~append("        return out")
    end
    if lst~actions~items + lst~asks~items > 0 then do
      names = ""
      allSets = ""
      allValues = ""
      sep = ""
      do act over lst~actions
        names = names'"'em~verb(act~name)'", '
      end
      do a over lst~asks
        names = names'"'em~verb(a~name)'", '
      end
      do f over lst~columns
        allSets = allSets || sep || em~snake(f~name) "= ?"
        allValues = allValues"thing."em~snake(f~name)", "
        sep = ", "
      end
      L~append("")
      L~append("    def act(self, number, action, *values):")
      L~append('        """An action of the' cls~name 'on one' cls~name 'of the list; the list keeps what it changed."""')
      L~append("        if action not in ("names"):")
      L~append('            raise RuleBroken("a' cls~name 'has no action " + str(action))')
      do a over lst~asks
        L~append('        if action == "'em~verb(a~name)'":')
        L~append("            return self.ask_"em~verb(a~name)"(number)")
      end
      from = L~items
      L~append("        thing = self."get"(number)")
      if self~setsDays(cls) then L~append("        thing._today = self.clock()[:10]")
      L~append("        getattr(thing, action)(*values)")
      L~append('        self._run("UPDATE' table 'SET' allSets 'WHERE number = ?", ('allValues'number))')
      do w over lst~eachActs
        value = ""
        if w~kind == "number" then value = "," w~value
        if w~kind == "field" then value = ", part."em~snake(w~field~name)
        L~append("        if action == '"em~verb(w~on~name)"':  #" w~text)
        L~append('            held = [one for one in self.holders if one.plural == "'w~kid~plural'"]')
        L~append("            if not held:")
        L~append('                raise RuleBroken("the list of' w~kid~plural 'is not open")')
        L~append("            for n, part in held[0].of(number, self.plural):")
        if w~kid~closable then do
          L~append("                if part.closed:")
          L~append("                    continue")
        end
        L~append("                held[0]."self~ownVar(w~slot)".act(part."em~numberOf(w~owner~cls~name)", '"em~verb(w~act~name)"'"value")")
      end
      self~whole(L, from)
      L~append('        self.said = ""')
    end
    do a over self~llmAsks(lst)
      sent = ""
      do g over a~sent
        value = "thing."em~snake(g~name)
        /* a choice is kept as a number, and its word leaves the app */
        if c~choices~hasIndex(g~name) then do
          value = ""
          do w over c~choices[g~name]
            value = value"'"w"', "
          end
          value = "("value")[thing."em~snake(g~name) "- 1]"
        end
        sent = sent || '"'self~sentName(a, g)'":' value", "
      end
      words = ""
      do w over a~answers
        words = words'"'w'", '
      end
      L~append("")
      L~append("    def ask_"em~verb(a~name)"(self, number):")
      if a~endpoint == "" then L~append('        """One question to a language model about one' cls~name'. It may be charged.')
      else L~append('        """One decision by our own rules ('a~endpoint') about one' cls~name'. It is charged.')
      if a~target == .nil then L~append("        The response is one of the words; what follows from it is done by the rules, or not at all." || '"""')
      else L~append("        The response becomes the" a~target~name "when it is in its limits; else nothing is changed." || '"""')
      L~append("        thing = self."get"(number)")
      L~append("        sent = {"sent"}  # all that leaves this app")
      L~append("        # asked before anything is held: an answer can take a minute")
      if a~target == .nil then L~append('        response = self.'self~asker(a)'.ask(self.db, "'self~py(a~question)'", sent, ('words'))')
      else do
        L~append("        kind =" self~answerKind(c, a~target, "python"))
        L~append("        # whoever answers: what is no such value is refused here, and nothing is changed")
        L~append('        response = kind.of(self.'self~asker(a)'.ask(self.db, "'self~py(a~question)'", sent, kind))')
      end
      L~append("        with together(self):")
      L~append("            thing = self."get"(number)")
      L~append("            if sent != {"sent"}:")
      L~append('                raise RuleBroken("the' cls~name 'was changed while the question was asked; ask again")')
      word = "if"
      do d over a~decides
        L~append("            "word 'response == "'d[1]'":')
        L~append("                self.act(number, '"em~verb(d[2]~name)"')")
        word = "if"
      end
      if a~target \== .nil then do
        L~append("            thing."em~snake(a~target~name) "= response")
        if cls~autos~items > 0 then L~append("            thing._settle()")
        sets = ""
        values = ""
        do f over lst~columns
          sets = sets", "em~snake(f~name) "= ?"
          values = values"thing."em~snake(f~name)", "
        end
        L~append('            self._run("UPDATE' table 'SET' sets~substr(3) 'WHERE number = ?", ('values'number))')
      end
      L~append('        self.said = "The response:" + " " + str(response) + "."')
      L~append("        return response")
    end
    self~vatMethods(em, lst, get, L, c, table, "")
    if (c~llm \== .nil | c~apis~items > 0) & \schemas~hasIndex(dir"known_api.py") then do
      words = .directory~new
      words["HEADER"] = em~header
      words["PACKAGE"] = cls~package
      codes = .array~new
      do a over c~apis
        codes~append("    '"a["code"]"': ('"a["method"]"', '"a["path"]"'),  # "a["what"])
      end
      words["CODES"] = codes
      /* @NAME@ in a path is for the running app, and not for the words above */
      schemas[dir"known_api.py"] = .P42SignIn~text("known_api_py", .false, words)
      schemas[dir"test_known_api.py"] = .P42SignIn~text("test_known_api_py", .false, words)
      em~addRun(dir, "python3 test_known_api.py")
    end
    if \schemas~hasIndex(dir"database.py") then schemas[dir"database.py"] = self~databaseFile(em, cls~package)
    out~append(em~file(dir || mod"_list.py", L))
    if lst~shown then do
      if \schemas~hasIndex(dir"look.py") then do
        words = .directory~new
        words["HEADER"] = em~header
        words["PACKAGE"] = cls~package
        brand = lst~plural
        if cls~package \== "" then brand = cls~package
        words["BRAND"] = brand~left(1)~upper || brand~substr(2)
        schemas[dir"look.py"] = .P42SignIn~text("look_py", .false, words)
        schemas[dir"LAYOUT.md"] = .P42SignIn~text("layout_md", .false, words)
      end
      self~web(c, em, out, lst)
    end
    if lst == c~lists[c~lists~items] then self~site(c, em, out)

    /* the test: derived from the same facts */
    T = .array~new
    T~append('"""Test of the list of' lst~plural':' em~header'"""')
    T~append("import os")
    T~append("")
    T~append("from" mod"_list import *")
    T~append("")
    T~append("checks = 0")
    T~append("")
    T~append("")
    T~append("def check(ok, what):")
    T~append("    global checks")
    T~append("    if not ok:")
    T~append('        raise SystemExit("FAIL " + what)')
    T~append("    checks += 1")
    T~append("")
    T~append("")
    T~append("def refused(action, *args):")
    T~append("    try:")
    T~append("        action(*args)")
    T~append("    except RuleBroken:")
    T~append("        return True")
    T~append("    return False")
    T~append("")
    T~append("")
    T~append("def steps(make, wipe):")
    T~append('    """The same steps on each database: make() opens the list, wipe() empties the place."""')
    S = .array~new
    S~append("wipe()")
    do k over lst~fresh
      S~append("made"k".clear()")
    end
    S~append("store = make()")
    S~append('check(store.count() == 0, "a new list is empty")')
    do tot over lst~totals
      S~append('check(store.total_'em~snake(tot~field~name)'() == 0, "the total of the' tot~field~name 'of an empty list is 0")')
    end
    f1 = self~firstGiven(lst)
    a1 = em~snake(f1~name)
    if self~has(lst, "add") then do
      do n = 1 to 3
        S~append("n"n "= store.add("self~row(lst, lst~rows[n])")")
      end
      S~append('check(store.count() == 3, "three' lst~plural 'were added")')
      S~append('check(n1 < n2 < n3, "each' cls~name 'has a number of its own")')
      do tot over lst~totals
        tf = em~snake(tot~field~name)
        if tot~given then do
          at = 0
          k = 0
          do g over lst~given
            k = k + 1
            if g == tot~field then at = k
          end
          S~append("check(abs(store.total_"tf"() - ("lst~rows[1][at] "+" lst~rows[2][at] "+" lst~rows[3][at]")) < 0.005," '"the total of the' tot~field~name 'is the sum of the three")')
        end
        S~append("check(abs(store.total_"tf"() - sum(t."tf "for n, t in store.all())) < 0.005," '"the total of the' tot~field~name 'is the sum over the list")')
      end
      /* dev24 */
      do f over self~shownBy(lst)
        fn = em~snake(f~name)
        do sw over lst~shows~union(self~asArray(lst~only))
          if sw~field~name \== f~name then iterate
          S~append("check([n for n, t in store.where('"fn"'," sw~value")] == [n for n, t in store.all() if t."fn "==" sw~value"]," '"the list shows the' lst~plural 'where the' f~name 'is' sw~word'")')
        end
        S~append("check(refused(store.where, 'no_such_field', 1), 'the list is not shown by a value it has not got')")
      end
      /* dev19: the action that an add does on the other thing */
      do w over lst~addActs
        v = self~ownVar(w~slot)
        do name over w~expect~allIndexes~sort
          S~append("check(abs("v".get(made"w~slot"[0])."em~snake(name) "- ("w~expect[name]")) < 0.005," '"to add a' cls~name "did '"w~act~name"' on its" w~owner~cls~name": the" name "is" w~expect[name]'")')
        end
        /* dev44: the database fails after the other thing was changed */
        nums = ""
        do j = 1 to lst~owners~items
          if j == w~slot then nums = nums"nU, "
          else nums = nums || self~ownUse(lst, j)", "
        end
        S~append("nU =" self~ownUse(lst, w~slot))
        S~append("held = vars("v".get(nU)).copy()")
        S~append("run = store.db.run")
        S~append("")
        S~append("def full(sql, values=()):")
        S~append("    if sql.startswith('INSERT'):")
        S~append("        raise OSError('the disk is full')")
        S~append("    return run(sql, values)")
        S~append("")
        S~append("was = store.count()")
        S~append("store._run = full")
        S~append("try:")
        S~append("    @ADD@("nums || self~row(lst, lst~rows[1])")")
        S~append("    check(False, 'a failure of the database is not hidden')")
        S~append("except OSError:")
        S~append("    pass")
        S~append("del store._run")
        S~append("check(vars("v".get(nU)) == held and store.count() == was, 'when the database fails halfway, the" w~owner~cls~name "is as it was and no" cls~name "is kept')")
        if w~twice then do
          nums = ""
          do j = 1 to lst~owners~items
            if j == w~slot then nums = nums"made"j"[0], "
            else nums = nums || self~ownUse(lst, j)", "
          end
          S~append('check(refused(@ADD@,' nums || self~row(lst, lst~rows[1])"), ""'"w~act~name"' refuses a second time, so a second" cls~name "of the same" w~owner~cls~name 'is refused")')
          S~append('check(store.count() == 3, "and it is not in the list")')
        end
      end
      select
        when lst~order == "newest" then S~append('check([n for n, t in store.all()] == [n3, n2, n1], "the newest' cls~name 'comes first")')
        when lst~order == "oldest" then S~append('check([n for n, t in store.all()] == [n1, n2, n3], "the oldest' cls~name 'comes first")')
        otherwise do
          fo = em~snake(lst~orderField)
          S~append("shown = [t."fo "for n, t in store.all()]")
          S~append('check(shown == sorted(shown), "the list is in the order of the' lst~orderField'")')
        end
      end
      i = 0
      do f over lst~given
        i = i + 1
        S~append("check(store.get(n2)."em~snake(f~name) "==" self~lit(f, lst~rows[2][i])', "the' f~name 'that was added is read back")')
      end
      do one over lst~copied
        v = self~ownVar(one~slot)
        mine = em~snake(one~field~name)
        theirs = em~snake(one~from~name)
        link = em~numberOf(one~owner~cls~name)""
        S~append("held = store.get(n1)."mine)
        S~append("whose = store.get(n1)."link)
        S~append("check(held == "v".get(whose)."theirs", 'the" one~field~name "is that of its" one~owner~cls~name"')")
        other = self~lit(one~from, self~otherValue(one~owner, one~from))
        S~append(v"._run('UPDATE" em~snake(one~owner~plural) "SET" theirs "= ? WHERE number = ?', ("other", whose))")
        S~append("check(store.get(n1)."mine "== held and" v".get(whose)."theirs "!= held, 'it stays when the" one~owner~cls~name "gets another" one~from~name"')")
        S~append(v"._run('UPDATE" em~snake(one~owner~plural) "SET" theirs "= ? WHERE number = ?', (held, whose))")
      end
      do f over lst~columns
        if f~initial \== .nil then S~append("check(store.get(n1)."em~snake(f~name) "==" self~startText(f, "store.clock()[:10]")', "a new' cls~name 'starts with a' f~name 'of' f~initial'")')
      end
      if lst~bad \== .nil then do
        S~append("check(refused(store.add," self~row(lst, lst~bad)'), "refused:' lst~badText'")')
        S~append('check(store.count() == 3, "a refused' cls~name 'is not in the list")')
      end
      do try over lst~dayTries
        word = "refused"
        if try[2] then word = "not refused"
        S~append("check("word"("em~pascal(cls~name)"," self~row(lst, try[1])'), "'try[3]'")')
      end
      do try over self~emptyTries(lst)
        S~append("check(refused("em~pascal(cls~name)"("self~row(lst, try[1])")."em~verb(try[2]~name)'), "refused:' try[3]'")')
      end
      do f over lst~given
        if self~least(f) > 0 then do
          row = lst~rows[1]~copy
          k = 0
          do g over lst~given
            k = k + 1
            if g == f then row[k] = "  "
          end
          S~append("check(refused(store.add," self~row(lst, row)'), "refused: a' f~name 'of blanks only")')
        end
      end
      if self~has(lst, "change") then do
        S~append("store.change(n2," self~row(lst, lst~rows[4])")")
        i = 0
        do f over lst~given
          i = i + 1
          S~append("check(store.get(n2)."em~snake(f~name) "==" self~lit(f, lst~rows[4][i])', "the' f~name 'was changed")')
        end
        S~append("check(store.get(n1)."a1 "==" self~lit(f1, lst~rows[1][1])', "the other' lst~plural 'were not changed")')
        if lst~bad \== .nil then do
          S~append("check(refused(store.change, n2," self~row(lst, lst~bad)'), "a change is refused:' lst~badText'")')
          S~append("check(store.get(n2)."a1 "==" self~lit(f1, lst~rows[4][1])', "a refused change changes nothing")')
        end
        S~append("check(refused(store.change, n3 + 50," self~row(lst, lst~rows[4])'), "a' cls~name 'that is not there cannot be changed")')
        S~append('check(store.count() == 3, "a change adds nothing")')
      end
      if self~has(lst, "remove") then do
        S~append("store.remove(n1)")
        S~append('check(store.count() == 2, "one' cls~name 'was removed")')
        S~append('check(refused(store.get, n1), "the removed' cls~name 'is gone")')
        S~append('check(refused(store.remove, n1), "it cannot be removed twice")')
        S~append('check(n3 in [n for n, t in store.all()], "the others stay")')
      end
      do field over lst~finds
        k = 0
        at = 0
        do g over lst~given
          k = k + 1
          if g~name == field then at = k
        end
        if at == 0 then iterate
        S~append('check(n3 in [n for n, t in store.find("'self~partOf(lst~rows[3][at])'")], "a' cls~name 'is found by a part of its' field'")')
        S~append('check(store.find("no such text anywhere") == [], "nothing is found when no' cls~name 'has the text")')
      end
      if lst~mark \== .nil then do
        edge = lst~mark~value
        yes = edge
        if lst~mark~op == "over" then yes = edge + 1
        if lst~mark~op == "under" then yes = edge - 1
        no = edge
        if lst~mark~op == "is" then no = edge + 1
        S~append("thing = store.get(n3)")
        S~append("thing."em~snake(lst~mark~field) "=" yes)
        S~append('check(store.marked(thing), "marked: the' lst~mark~field 'is' yes'")')
        S~append("thing."em~snake(lst~mark~field) "=" no)
        S~append('check(not store.marked(thing), "not marked: the' lst~mark~field 'is' no'")')
      end
      k = 0
      do o over lst~owners
        k = k + 1
        nums = ""
        do j = 1 to lst~owners~items
          if j == k then nums = nums || self~ownNum(j) "+ 50, "
          else nums = nums || self~ownUse(lst, j)", "
        end
        whose = ""
        if k > 1 then whose = ", '"o~plural"'"
        S~append('check(refused(@ADD@,' nums || self~row(lst, lst~rows[1])'), "a' cls~name 'cannot belong to a' o~cls~name 'that is not there")')
        if lst~fresh~hasItem(k) then do
          S~append('check(sum(store.count_of(n' || whose') for n in made'k') == store.count(), "every' cls~name 'is found by the number of its' o~cls~name'")')
          if self~has(o, "remove") then S~append('check(refused('self~ownVar(k)'.remove, made'k'[2]), "a' o~cls~name 'that still has' lst~plural 'cannot be removed")')
        end
        else do
          S~append('check(store.count_of('self~ownNum(k) || whose') == store.count() and len(store.of('self~ownNum(k) || whose')) == store.count(), "every' cls~name 'of the' o~cls~name 'is found by its number")')
          if self~has(o, "remove") then S~append('check(store.count() == 0 or refused('self~ownVar(k)'.remove,' self~ownNum(k)'), "a' o~cls~name 'that still has' lst~plural 'cannot be removed")')
        end
      end
      do j = 1 to lst~owners~items
        o = lst~owners[j]
        do tot over o~ownerTotals
          if tot~kid~cls~name \== cls~name then iterate
          tf = em~snake(tot~field~name)
          whose = ""
          if j > 1 then whose = ", '"o~plural"'"
          if lst~fresh~hasItem(j) then nums = "made"j
          else nums = "["self~ownNum(j)"]"
          S~append("check(all(abs(store.total_"tf"_of(n"whose") - sum(t."tf "for m, t in store.of(n"whose"))) < 0.005 for n in" nums")," '"the total of the' tot~field~name 'of one' o~cls~name 'is the sum over its' lst~plural'")')
          S~append("check(abs(sum(store.total_"tf"_of(n"whose") for n in" nums") - sum(t."tf "for m, t in store.all())) < 0.005," '"the totals of the' o~plural 'add up to the total of them all")')
        end
      end
      if lst~owners~items > 1 then S~append('check(refused(store.count_of, nO, "no such list"), "a' cls~name 'belongs to no list of that name")')
      /* dev18: what the other thing must be like before a new thing is added */
      do r over lst~newRules
        if r~breaks == .nil then iterate
        v = self~ownVar(r~slot)
        nums = ""
        do j = 1 to lst~owners~items
          if j == r~slot then nums = nums"nB, "
          else nums = nums || self~ownUse(lst, j)", "
        end
        S~append("nB =" v".add("self~memoryNums(r~owner, v) || self~row(r~owner, r~owner~rows[1])")")
        do name over lst~ownerSets[r~slot]~allIndexes~sort
          S~append("put("v", '"em~snake(r~owner~plural)"', nB, '"em~snake(name)"'," lst~ownerSets[r~slot][name]")")
        end
        S~append("was = store.count()")
        S~append("nOk = @ADD@("nums || self~row(lst, lst~rows[1])")")
        S~append('check(store.count() == was + 1, "added: the' r~field 'of the' r~owner~cls~name 'is' lst~ownerSets[r~slot][r~field]'")')
        if r~partner \== .nil & lst~stillFits then if self~has(r~owner, "change") & self~isGiven(r~owner, r~field) then do
          S~append("check(refused("v".change, nB," self~row(r~owner, self~rowWith(r~owner, lst~ownerSets[r~slot], r~field, r~breaks))"), ""refused: a change of a" r~owner~cls~name "that breaks this for a" cls~name "that is there"")")
          S~append(v".change(nB," self~row(r~owner, self~rowWith(r~owner, lst~ownerSets[r~slot], "", 0))")")
        end
        if r~partner = 0 then if r~mine \== .nil & self~has(lst, "change") & self~isGiven(lst, r~partnerField) then S~append("check(refused(store.change, nOk," self~row(lst, self~rowWith(lst, .directory~new, r~partnerField, r~mine))'), "refused, a change too:' r~text'")')
        if r~partner \== .nil & lst~stillFits & lst~closable then if self~has(r~owner, "change") & self~isGiven(r~owner, r~field) then do
          S~append("store.close_one(nOk)")
          S~append(v".change(nB," self~row(r~owner, self~rowWith(r~owner, lst~ownerSets[r~slot], r~field, r~breaks))")")
          S~append('check('v'.get(nB).'em~snake(r~field) '==' r~breaks', "a closed' cls~name 'does not hold back a change of its' r~owner~cls~name'")')
        end
        S~append("put("v", '"em~snake(r~owner~plural)"', nB, '"em~snake(r~field)"'," r~breaks")")
        S~append('check(refused(@ADD@,' nums || self~row(lst, lst~rows[1])'), "refused:' r~text'")')
        S~append('check(store.count() == was + 1, "a refused' cls~name 'is not in the list")')
      end
      S~appendAll(self~clashSteps(lst, "python"))
      S~appendAll(self~awaySteps(em, lst, "python"))
      S~appendAll(self~whenSteps(em, lst, "python"))
      if lst~stamp then do
        S~append('store.clock = lambda: "2027-01-02 03:04:05"')
        S~append("nS = store.add("self~row(lst, lst~rows[1])")")
        S~append('check(store.get(nS).added == "2027-01-02 03:04:05", "the day and the time it was added are remembered")')
        if lst~due \== .nil then do
          d = lst~due
          S~append('check(store.due(nS) == "'d~dueOn[1]'", "added on' d~addedOn[1]', due' d~sample 'days after:' d~dueOn[1]'")')
          S~append('store.clock = lambda: "'d~dueOn[1] '23:59:59"')
          S~append('check(not store.overdue(nS), "on the day it is due a' cls~name 'is not overdue")')
          S~append('store.clock = lambda: "'d~after '00:00:00"')
          S~append('check(store.overdue(nS), "the day after, it is overdue")')
          do nd over lst~notDue
            held = em~snake(nd~field)
            S~append("before = store.get(nS)."held)
            S~append("store._run('UPDATE" em~snake(lst~plural) "SET" held "= ? WHERE number = ?', ("nd~value", nS))")
            S~append("check(not store.overdue(nS), 'a" cls~name "is not overdue when the" nd~field "is" nd~word"')")
            S~append("store._run('UPDATE" em~snake(lst~plural) "SET" held "= ? WHERE number = ?', (before, nS))")
          end
          S~append('store.clock = lambda: "'d~addedOn[2] '23:59:59"')
          S~append("nY = store.add("self~row(lst, lst~rows[1])")")
          S~append('check(store.due(nY) == "'d~dueOn[2]'", "added on the last day of a year, due' d~sample 'days after:' d~dueOn[2]'")')
          S~append('check(refused(store.due, nY + 50), "a' cls~name 'that is not there has no day it is due")')
          S~append('store.clock = lambda: "2027-01-02 03:04:05"')
        end
        if self~has(lst, "change") then do
          S~append('store.clock = lambda: "2028-01-01 00:00:00"')
          S~append("store.change(nS," self~row(lst, lst~rows[2])")")
          S~append('check(store.get(nS).added == "2027-01-02 03:04:05", "a change leaves the day it was added")')
        end
      end
      do op over lst~says~allIndexes~sort
        if op == "add" then do
          S~append("nT = store.add("self~row(lst, lst~rows[1])")")
          S~append('check(store.said.startswith("'self~py(lst~says[op])'"), "after an add the list says:' self~py(lst~says[op])'")')
        end
      end
      do act over lst~actions
        if act~args~items \== 1 then iterate
        S~append("nA = store.add("self~row(lst, lst~rows[1])")")
        S~append("held = vars(store.get(nA)).copy()")
        S~append("try:")
        S~append('    store.act(nA, "'em~verb(act~name)'", 1)')
        S~append("    done = True")
        S~append("except RuleBroken:")
        S~append("    done = False")
        S~append('check(done == (vars(store.get(nA)) != held), "'act~name': the list keeps what the action changed, and nothing when it is refused")')
        S~append('check(refused(store.act, nA + 50, "'em~verb(act~name)'", 1), "'act~name' on a' cls~name 'that is not there is refused")')
      end
      self~askSteps(em, lst, S, c)
      if lst~actions~items > 0 then S~append('check(refused(store.act, 1, "no such action"), "an action the' cls~name 'does not have is refused")')
      if self~countsOpen(lst) & (lst~closable | lst~owners~items > 0) then self~closeSteps(em, lst, S)
      /* dev25 */
      if self~hooksOf(lst)~items > 0 then do
        nums = ""
        do j = 1 to lst~owners~items
          nums = nums || self~ownUse(lst, j)", "
        end
        row1 = self~row(lst, lst~rows[1])
        if lst~stamp then S~append('store.clock = lambda: "2027-03-04 05:06:07"')
        if lst~tellsAdd~items > 0 then do
          S~append("nT = @ADD@("nums || row1")")
          do h over lst~tellsAdd
            S~append("check(store.outside.record.count(('"h~hook"', nT)) == 1, 'after an add the outside is told "h~hook"')")
          end
        end
        if lst~tellsDue~items > 0 then do
          S~append("nW = @ADD@("nums || row1")")
          if lst~due~how == "before" | lst~due~how == "after" then if lst~due~field~initial == .nil then S~append('store.clock = lambda: "'lst~due~dueOn[1] '12:00:00"')
          S~append("check(nW not in store.tell_overdue(), 'a" cls~name "that is not overdue is not told')")
          S~append('store.clock = lambda: "9999-12-31 00:00:00"')
          S~append("check(nW in store.tell_overdue(), 'an overdue" cls~name "is told')")
          do h over lst~tellsDue
            /* dev43: one hook may be told of the add and of the due day */
            times = 1
            do other over lst~tellsAdd
              if other~hook == h~hook then times = times + 1
            end
            S~append("check(store.outside.record.count(('"h~hook"', nW)) ==" times", 'the outside is told "h~hook"')")
          end
          S~append("check(nW not in store.tell_overdue(), 'an overdue" cls~name "is told once')")
          if lst~due~how == "field" & self~has(lst, "change") then do
            S~append("day = store.due(nW)")
            S~append("store.change(nW," self~row(lst, lst~rows[4])")")
            S~append("check((nW in store.tell_overdue()) == (store.due(nW) != day), 'it is told again when the day it is due has changed')")
          end
          if lst~closable then do
            S~append('store.clock = lambda: "2027-03-04 05:06:07"')
            S~append("nX = @ADD@("nums || row1")")
            S~append("store.close_one(nX)")
            S~append('store.clock = lambda: "9999-12-31 00:00:00"')
            S~append("check(nX not in store.tell_overdue(), 'a closed" cls~name "is never told')")
          end
        end
        do h over self~hooksOf(lst)
          S~append("def broke(number, thing):")
          S~append("    raise ValueError('it did not work')")
          S~append("store.outside.on('"h"', broke)")
          if lst~stamp then S~append('store.clock = lambda: "2027-03-04 05:06:07"')
          S~append("nF = @ADD@("nums || row1")")
          if lst~tellsDue~items > 0 then do
            S~append('store.clock = lambda: "9999-12-31 00:00:00"')
            S~append("store.tell_overdue()")
          end
          S~append("check(nF in [n for n, t in store.all()] and ('"h"', nF) in [(f[0], f[1]) for f in store.outside.failed], 'when the routine of "h" fails, the" cls~name "stays and the failure is recorded')")
          if self~dueHook(lst, h) then do
            S~append("check(any(f[0] == '"h"' and f[1] == nF and f[2] == store.due(nF) and 'it did not work' in f[3] for f in store.outside.failed), 'the list of failed calls gives hook, number, due day and reason')")
            S~append("calls = store.outside.record.count(('"h"', nF))")
            S~append("check(nF not in store.tell_overdue() and store.outside.record.count(('"h"', nF)) == calls, 'the next sweep does not call "h" again')")
          end
        end
        S~append("check(refused(store.outside.on, 'no such hook', print), 'a hook no sentence names is refused')")
        if lst~stamp then S~append('store.clock = lambda: "2027-03-04 05:06:07"')
      end
      self~eachSteps(em, c, lst, S)
      self~vatSteps(em, c, lst, S)
      held = "t."a1
      if closable then held = held", t.closed"
      S~append("before = [(n," held") for n, t in store.all()]")
      S~append("store.close()")
      S~append("if kept:")
      S~append("    store = make()")
      S~append('    check([(n,' held') for n, t in store.all()] == before, "the list is kept: it is read back as it was")')
      S~append("    n4 = store.add("self~row(lst, lst~rows[1])")")
      S~append('    check(n4 > n3, "a number is not used twice, also after the program stopped")')
      S~append("    store.close()")
      S~append("wipe()")
    end
    do line over S
      if lst~owner \== .nil then line = line~changestr("store.add(", "store.add("ownNums)~changestr("refused(store.add,", "refused(store.add," ownNums~strip)
      T~append("    "line~changestr("@ADD@", "store.add"))
    end
    k = 0
    do o over lst~owners
      k = k + 1
      if k == 1 then do
        T~append("")
        T~append("")
        T~append("def put(owners, table, number, field, value):")
        T~append('    """The test puts a value in a thing of another list, to show a rule that reads it."""')
        T~append('    owners._run("UPDATE " + table + " SET " + field + " = ? WHERE number = ?", (value, number))')
        T~append("")
        T~append("")
      end
      T~append("# the" o~cls~name "that every" cls~name "of the test belongs to")
      T~append("from" em~module(o~cls~name)"_list import *")
      self~memoryImports(em, o, T)
      T~append(self~ownVar(k) "=" em~pascal(o~cls~name)"List("self~memoryOwners(em, o)"':memory:')")
      T~append(self~ownNum(k) "=" self~ownVar(k)".add("self~memoryNums(o, self~ownVar(k)) || self~rowOf(o, o~rows[1])")")
      do name over lst~ownerSets[k]~allIndexes~sort
        T~append("put("self~ownVar(k)", '"em~snake(o~plural)"'," self~ownNum(k)", '"em~snake(name)"'," lst~ownerSets[k][name]")")
      end
      if lst~fresh~hasItem(k) then do line over self~freshLines(em, lst, k, o)
        T~append(line)
      end
    end
    T~append("")
    T~append("")
    T~append("def no_file():")
    T~append("    if os.path.exists(path):")
    T~append("        os.remove(path)")
    T~append("")
    T~append("")
    T~append('path = "test_'table'.db"')
    if lst~kept then do
      T~append("kept = True")
      T~append("steps(lambda:" listName"("own"path), no_file)")
    end
    else do
      T~append("kept = False")
      T~append("steps(lambda:" listName"("own~strip~strip("T", ",")"), no_file)")
    end
    T~append('where = "sqlite3"')
    T~append("# the same steps on a MySQL server, when one is named: P42_MYSQL=host:port:database")
    T~append('server = os.environ.get("P42_MYSQL", "")')
    T~append("if server:")
    T~append("    import mysql.connector")
    T~append('    host, port, database = server.split(":")')
    T~append('    link = {"host": host, "port": int(port), "user": os.environ.get("P42_MYSQL_USER", "plan42"), "password": os.environ.get("P42_MYSQL_PASSWORD", "")}')
    T~append("")
    T~append("    def no_table():")
    T~append("        db = mysql.connector.connect(**link)")
    T~append("        cursor = db.cursor()")
    T~append('        cursor.execute("CREATE DATABASE IF NOT EXISTS " + database)')
    T~append('        cursor.execute("USE " + database)')
    T~append('        cursor.execute("DROP TABLE IF EXISTS' table'")')
    if lst~tellsDue~items > 0 then T~append('        cursor.execute("DROP TABLE IF EXISTS' table'_told")')
    T~append("        db.commit()")
    T~append("        db.close()")
    T~append("")
    T~append("    kept = True")
    T~append("    steps(lambda:" listName"("own"on_mysql=dict(link, database=database)), no_table)")
    T~append('    where = "sqlite3 and MySQL (" + server + ")"')
    T~append('print("PASS python3 list on " + where + ":", checks, "checks")')

    out~append(em~file(dir"test_"mod"_list.py", P42Stood(T, "python")))
    em~addRun(dir, "python3 test_"mod"_list.py")
  end
  do key over schemas~allIndexes~sort
    out~append(em~file(key, schemas[key]))
  end

/* dev23: the steps of closing, added to the steps of a list test.  The lines
   say store.add( without the numbers of the owners; they are put in later. */
::method closeSteps
  use arg em, lst, S
  cls = lst~cls
  if \self~has(lst, "add") then return
  row = self~row(lst, lst~rows[1])
  if lst~closable then do
    S~append('store.clock = lambda: "2027-03-04 05:06:07"')
    S~append("nC = store.add("row")")
    S~append('check(store.get(nC).closed == "", "a new' cls~name 'is open")')
    S~append("store.close_one(nC)")
    S~append('check(store.get(nC).closed == "2027-03-04 05:06:07", "a closed' cls~name 'remembers when it was closed")')
    S~append('check(nC in [n for n, t in store.all()], "a closed' cls~name 'stays in the list")')
    S~append('check(refused(store.close_one, nC), "a' cls~name 'cannot be closed twice")')
    S~append('check(refused(store.close_one, nC + 50), "a' cls~name 'that is not there cannot be closed")')
    if self~has(lst, "change") then S~append("check(refused(store.change, nC," self~row(lst, lst~rows[4])'), "a closed' cls~name 'cannot be changed")')
    do act over lst~actions
      value = ""
      if act~args~items == 1 then value = ", 1"
      S~append('check(refused(store.act, nC, "'em~verb(act~name)'"'value'), "'act~name' is refused on a closed' cls~name'")')
    end
    if lst~due \== .nil then do
      S~append('store.clock = lambda: "9999-12-31 00:00:00"')
      S~append('check(not store.overdue(nC), "a closed' cls~name 'is not overdue")')
      S~append('store.clock = lambda: "2027-03-04 05:06:07"')
    end
    do w over lst~closeActs
      v = self~ownVar(w~slot)
      do name over w~expect~allIndexes~sort
        S~append("check(abs("v".get(made"w~slot"[-1])."em~snake(name) "- ("w~expect[name]")) < 0.005," '"to close a' cls~name "did '"w~act~name"' on its" w~owner~cls~name": the" name "is" w~expect[name]'")')
      end
      if w~again then do
        nums = ""
        do j = 1 to lst~owners~items
          if j == w~slot then nums = nums"made"j"[-1], "
          else nums = nums || self~ownUse(lst, j)", "
        end
        S~append("nR = @ADD@("nums || row")")
        S~append('check(nR > nC, "after the close, the same' w~owner~cls~name 'takes a new' cls~name'")')
      end
    end
  end
  /* what belongs to a list that can be closed, and what such a list holds */
  k = 0
  do o over lst~owners
    k = k + 1
    if \o~closable then iterate
    v = self~ownVar(k)
    nums = ""
    do j = 1 to lst~owners~items
      if j == k then nums = nums"nK, "
      else nums = nums || self~ownUse(lst, j)", "
    end
    S~append("nK =" v".add("self~memoryNums(o, v) || self~row(o, o~rows[1])")")
    do name over lst~ownerSets[k]~allIndexes~sort
      S~append("put("v", '"em~snake(o~plural)"', nK, '"em~snake(name)"'," lst~ownerSets[k][name]")")
    end
    S~append("nH = @ADD@("nums || row")")
    if self~blocksClose(lst) then S~append('check(refused('v'.close_one, nK), "a' o~cls~name 'with an open' cls~name 'cannot be closed")')
    else do
      S~append(v".close_one(nK)")
      S~append('check('v'.get(nK).closed != "", "a' o~cls~name 'that has' lst~plural 'can be closed: they are finished as they are")')
    end
    if \self~blocksClose(lst) then nop
    else if lst~closable then do
      S~append("store.close_one(nH)")
      S~append(v".close_one(nK)")
      S~append('check('v'.get(nK).closed != "", "a' o~cls~name 'whose' lst~plural 'are all closed can be closed")')
    end
    else if self~has(lst, "remove") then do
      S~append("store.remove(nH)")
      S~append(v".close_one(nK)")
      S~append('check('v'.get(nK).closed != "", "a' o~cls~name 'with no' cls~name 'left can be closed")')
    end
    else iterate
    S~append("was = store.count()")
    S~append('check(refused(@ADD@,' nums || row'), "nothing is added to a closed' o~cls~name'")')
    S~append('check(store.count() == was, "and it is not in the list")')
  end

/* the list as a web page: the standard library only (wsgiref) */
::method web
  use arg c, em, out, lst
  cls = lst~cls
  guarded = (c~guard \== .nil)
  dir = ""
  if cls~package \== "" then dir = cls~package"/"
  one = em~pascal(cls~name)
  mod = em~module(cls~name)
  title = self~title(lst)
  W = .array~new
  W~append('"""Package' cls~package': the list of' lst~plural 'as a web page.')
  W~append("")
  W~append(em~header)
  W~append("")
  if lst~owner \== .nil then W~append("Run:  python3" mod"_web.py     then open http://127.0.0.1:8001  (the lists it belongs to are on 8000)")
  else W~append("Run:  python3" mod"_web.py     then open http://127.0.0.1:8000")
  W~append("With MYSQL_HOST set (and MYSQL_PORT, MYSQL_USER, MYSQL_PASSWORD, MYSQL_DATABASE) the")
  W~append("list is on that MySQL server; without it, in a sqlite3 file here.")
  if guarded then W~append("It is a page of app.py, which asks for the log on; it cannot be started alone.")
  else W~append("One user, on this machine only: there is no sign-in. app.py has every page at one address.")
  W~append('"""')
  W~append("from look import Column, Owner, Page")
  W~append("from" mod"_list import *")
  W~append("")
  W~append("# what the page shows; look.py draws it, by the rules of LAYOUT.md")
  W~append("PAGE = Page(")
  W~append('    "'self~py(title)'", "'cls~name'", "'lst~plural'",')
  W~append("    [")
  do f over lst~columns
    W~append("        "self~column(c, em, cls, f, lst~given~hasItem(f))",")
  end
  W~append("    ],")
  if guarded then W~append("    signed=True,")
  ops = .array~new
  do op over .array~of("add", "change", "close", "remove")
    if self~has(lst, op) then ops~append(op)
  end
  W~append("    ops="self~tuple(ops)",")
  if lst~owners~items > 0 then do
    W~append("    owners=(")
    do k = 1 to lst~owners~items
      W~append("        "self~ownerOf(c, em, lst, k)",")
    end
    W~append("    ),")
  end
  worked = self~workedOut(c, em, lst)
  if worked~items > 0 then do
    W~append("    computed=(")
    do line over worked
      W~append("        "line",")
    end
    W~append("    ),")
  end
  if lst~asks~items > 0 then do
    W~append("    asks=(")
    do a over lst~asks
      does = ""
      do d over a~decides
        does = does"'"em~verb(d[2]~name)"', "
      end
      W~append("        ('"em~verb(a~name)"', '"a~name~left(1)~upper || a~name~substr(2)~translate(" ", "_")"', ("does")),")
    end
    W~append("    ),")
  end
  if lst~actions~items > lst~noHand~items then do
    W~append("    actions=(")
    do act over lst~actions
      if lst~noHand~hasItem(act~name) then iterate
      given = "None"
      if act~args~items == 1 then given = self~argument(c, act~args[1])
      W~append("        ('"em~verb(act~name)"', '"act~name~left(1)~upper || act~name~substr(2)~translate(" ", "_")"'," given"),")
    end
    W~append("    ),")
  end
  if lst~finds~items > 0 then W~append("    finds=True,")
  if lst~only \== .nil then W~append("    only=('"em~snake(lst~only~field~name)"'," lst~only~value"),")
  if lst~shows~items > 0 then do
    W~append("    shows=(")
    done = .directory~new
    do sw over lst~shows
      fn = em~snake(sw~field~name)
      if c~choices~hasIndex(sw~field~name) then do
        if done~hasIndex(fn) then iterate
        done[fn] = 1
        do n = 1 to c~choices[sw~field~name]~items
          W~append("        ('"fn"'," n", '"c~choices[sw~field~name][n]"'),")
        end
      end
      else W~append("        ('"fn"'," sw~value", '"sw~field~name sw~value"'),")
    end
    W~append("    ),")
  end
  if lst~totals~items > 0 then do
    W~append("    totals=(")
    do tot over lst~totals
      W~append("        ('"em~snake(tot~field~name)"', """self~py(self~label(cls, tot~field~name))"""," tot~places"),")
    end
    W~append("    ),")
  end
  if lst~counts~items > 0 then W~append("    counts=True,")
  if lst~openCounts~items > 0 then do
    names = .array~new
    do kid over lst~openCounts
      names~append(kid~plural)
    end
    W~append("    open_counts="self~tuple(names)",")
  end
  if lst~ownerTotals~items > 0 then do
    W~append("    owner_totals=(")
    do tot over lst~ownerTotals
      W~append("        ('"em~snake(tot~field~name)"', """self~py(self~label(tot~kid~cls, tot~field~name))""", '"tot~kid~plural"'," tot~places"),")
    end
    W~append("    ),")
  end
  /* the parts of a thing (order product of an order) stand inside it */
  parts = .array~new
  do kid over lst~owned
    if kid~owners~items == 2 & kid~cls~name~word(1) == cls~name~word(cls~name~words) & kid~cls~name \== cls~name then parts~append(kid)
  end
  if parts~items > 0 then do
    W~append("    parts={")
    do kid over parts
      other = 2
      if kid~owners[2] == lst then other = 1
      W~append("        '"kid~plural"': ("self~ownerOf(c, em, kid, other)", "self~ownerOf(c, em, kid, 3 - other)", (")
      do f over kid~columns
        W~append("            "self~column(c, em, kid~cls, f, .false)",")
      end
      do line over self~workedOut(c, em, kid)
        W~append("            "line",")
      end
      W~append("        )),")
    end
    W~append("    },")
  end
  if lst~stamp then W~append("    stamp=True,")
  if lst~dueShown then W~append("    due=True,")
  if lst~dueMark then W~append("    due_mark=True,")
  if lst~mark \== .nil then W~append("    mark=True,")
  if lst~awayMarks~items > 0 then W~append("    away_mark=True,")
  if lst~hideClosed then W~append("    hide_closed=True,")
  if lst~inside \== .nil then W~append("    inside='"lst~inside~plural"',")
  W~append(")")
  W~append("TITLE = PAGE.title")
  W~append("fields = PAGE.fields")
  W~append("given = PAGE.given")
  W~append("make_app = PAGE.app")
  W~append("")
  W~append("")
  W~append('if __name__ == "__main__":')
  if guarded then do
    W~append("    # a page by itself would know no person: the app is started, with its log on")
    W~append("    from app import main")
    W~append("    main()")
    out~append(em~file(dir || mod"_web.py", W))
    signal theTest
  end
  /* dev44: the same for every page of a package: they are one shop */
  place = em~snake(lst~plural)
  if cls~package \== "" then place = em~snake(cls~package)
  W~append("    from wsgiref.simple_server import make_server")
  W~append("    import os")
  W~append("    link = None")
  W~append("    if os.environ.get('MYSQL_HOST'):")
  W~append("        link = {'host': os.environ['MYSQL_HOST'], 'port': int(os.environ.get('MYSQL_PORT', '3306')),")
  W~append("                'user': os.environ.get('MYSQL_USER', '"place"'), 'password': os.environ.get('MYSQL_PASSWORD', ''),")
  W~append("                'database': os.environ.get('MYSQL_DATABASE', '"place"')}")
  /* dev18: a list is opened with the lists its things belong to, and the
     lists whose things belong to it are opened too, for the counts */
  if lst~owner \== .nil then do
    self~linkImports(em, lst, W)
    W~append("    store =" one"List("self~linkOwners(em, lst, .nil)"on_mysql=link)")
  end
  else W~append("    store =" one"List(on_mysql=link)")
  do kid over lst~owned
    W~append("    from" em~module(kid~cls~name)"_list import *")
    self~linkImports(em, kid, W)
    W~append("    "em~pascal(kid~cls~name)"List("self~linkOwners(em, kid, lst)"on_mysql=link)")
  end
  port = 8000
  if lst~owner \== .nil then port = 8001
  W~append("    with make_server('127.0.0.1'," port", make_app(store)) as server:")
  W~append("        print(TITLE + ': http://127.0.0.1:"port"')")
  W~append("        server.serve_forever()")
  out~append(em~file(dir || mod"_web.py", W))

theTest:
  /* the page is tested by calling it, with no socket */
  T = .array~new
  T~append('"""Test of the web page of' lst~plural':' em~header'"""')
  T~append("import html")
  T~append("import io")
  T~append("from urllib.parse import urlencode")
  T~append("")
  T~append("from look import figure, moment")
  T~append("from look import text as text_of")
  T~append("from" mod"_web import *")
  app = "store"
  if guarded then do
    T~append("from scope import ROLES")
    T~append("from signin import Person, Scoped")
    app = "Whole(store, Person('a test', ROLES[0]))"
  end
  T~append("")
  T~append("checks = 0")
  T~append("")
  T~append("")
  T~append("def check(ok, what):")
  T~append("    global checks")
  T~append("    if not ok:")
  T~append('        raise SystemExit("FAIL " + what)')
  T~append("    checks += 1")
  T~append("")
  T~append("")
  T~append("def call(app, method, path, form=None, query=''):")
  T~append("    body = urlencode(form or {}).encode('utf-8')")
  T~append("    seen = {}")
  T~append("    environ = {'REQUEST_METHOD': method, 'PATH_INFO': path, 'QUERY_STRING': query,")
  T~append("               'CONTENT_LENGTH': str(len(body)), 'wsgi.input': io.BytesIO(body)}")
  T~append("    text = b''.join(app(environ, lambda status, headers: seen.update(status=status))).decode('utf-8')")
  T~append("    return seen['status'], text")
  T~append("")
  T~append("")
  if lst~owner \== .nil then do
    names = ""
    k = 0
    do o over lst~owners
      k = k + 1
      v = self~ownVar(k)
      T~append("from" em~module(o~cls~name)"_list import *")
      self~memoryImports(em, o, T)
      T~append(v "=" em~pascal(o~cls~name)"List("self~memoryOwners(em, o)"':memory:')")
      T~append(self~ownNum(k) "=" v".add("self~memoryNums(o, v) || self~row(o, o~rows[1])")")
      do name over lst~ownerSets[k]~allIndexes~sort
        T~append(v'._run("UPDATE' em~snake(o~plural) 'SET' em~snake(name) '= ? WHERE number = ?", ('lst~ownerSets[k][name]',' self~ownNum(k)'))')
      end
      if lst~fresh~hasItem(k) then do
        T~append("")
        T~append("")
        T~append("def put(owners, table, number, field, value):")
        T~append('    owners._run("UPDATE " + table + " SET " + field + " = ? WHERE number = ?", (value, number))')
        do line over self~freshLines(em, lst, k, o)
          T~append(line)
        end
      end
      names = names || v", "
    end
    T~append("store =" one"List("names"':memory:')")
  end
  else T~append("store =" one"List(':memory:')")
  if guarded then do
    T~append("")
    T~append("")
    T~append("class Whole(Scoped):")
    T~append('    """Somebody who may do everything: here the page is tested, not the permissions."""')
    T~append("    def may(self, op):")
    T~append("        return True")
    T~append("")
    T~append("")
  end
  if lst~only == .nil then T~append("app = make_app("app")")
  else T~append("app = make_app("app", only=False)")
  hook = T~items
  T~append("status, text = call(app, 'GET', '/')")
  T~append("check(status == '200 OK' and html.escape(TITLE) in text, 'the page shows its title')")
  f1 = self~firstGiven(lst)
  if self~has(lst, "add") then do
    form = "{'token': app.token"
    bad = "{'token': app.token"
    i = 0
    do f over lst~given
      i = i + 1
      value = lst~rows[1][i]
      if i == 1 & self~most(f) >= value~length + 7 then value = "<b>"value"</b>"
      form = form", '"em~snake(f~name)"': '"value"'"
      if lst~bad \== .nil then bad = bad", '"em~snake(f~name)"': '"lst~bad[i]"'"
    end
    T~append("status, text = call(app, 'POST', '/add'," form"})")
    T~append("check(status == '200 OK' and store.count() == 1, 'a" cls~name "is added from the form')")
    if lst~says~hasIndex("add") then T~append("check(html.escape("""self~py(lst~says["add"])""") in text, 'after an add the page says what the statements said')")
    if lst~rows[1][1] \== .nil then if self~most(f1) >= lst~rows[1][1]~length + 7 then T~append("check('<b>"lst~rows[1][1]"' not in text and '&lt;b&gt;' in text, 'typed text is shown as text, not as a part of the page')")
    if lst~bad \== .nil then do
      T~append("status, text = call(app, 'POST', '/add'," bad"})")
      T~append("check(store.count() == 1 and '"lst~badText"' in text, 'the page says why: "lst~badText"')")
    end
    T~append("status, text = call(app, 'POST', '/add'," form~changestr("app.token", "'x'")"})")
    T~append("check(status.startswith('400') and store.count() == 1, 'a form from another page is refused')")
    if lst~dueShown | lst~dueMark then do
      T~append("first = store.all()[0][0]")
      T~append("store.clock = lambda: store.due(first) + ' 12:00:00'")
      T~append("status, text = call(app, 'GET', '/')")
      if lst~dueShown then T~append("check('Due: ' + moment(store.due(first)) in text, 'the page shows the day a" cls~name "is due')")
      if lst~dueMark then do
        T~append("check('class=""marked""' not in text, 'on the day it is due a" cls~name "is not marked')")
        T~append("store.clock = lambda: '9999-12-31 00:00:00'")
        T~append("status, text = call(app, 'GET', '/')")
        T~append("check('class=""marked""' in text, 'an overdue" cls~name "is marked on the page')")
      end
      T~append("store.clock = lambda: '2027-01-02 03:04:05'")
    end
    do tot over lst~totals
      T~append("status, text = call(app, 'GET', '/')")
      T~append("check('Total of' in text and figure(store.total_"em~snake(tot~field~name)"()," tot~places") in text, 'the page shows the total of the" tot~field~name"')")
    end
    T~append("number = store.all()[0][0]")
    if self~has(lst, "change") then do
      form = "{'token': app.token, 'number': number"
      i = 0
      do f over lst~given
        i = i + 1
        form = form", '"em~snake(f~name)"': '"lst~rows[4][i]"'"
      end
      T~append("status, text = call(app, 'GET', '/change', query='number=' + str(number))")
      T~append("check(status == '200 OK' and 'Change' in text, 'the page to change a" cls~name "is shown')")
      T~append("status, text = call(app, 'POST', '/change'," form"})")
      /* dev43: 4 and 4.0 are one number */
      if f1~type == "text" then T~append("check(str(store.get(number)."em~snake(f1~name)") == '"lst~rows[4][1]"', 'a" cls~name "is changed from the form')")
      else T~append("check(float(store.get(number)."em~snake(f1~name)") == float("lst~rows[4][1]"), 'a" cls~name "is changed from the form')")
      T~append("status, text = call(app, 'GET', '/change', query='number=999')")
      T~append("check(status.startswith('404'), 'a" cls~name "that is not there has no page')")
    end
    do act over lst~actions
      if act~args~items \== 1 then iterate
      T~append("status, text = call(app, 'POST', '/act', {'token': app.token, 'number': number, 'action': '"em~verb(act~name)"', 'value': '1'})")
      T~append("check(status == '200 OK', 'the button of "act~name" answers, with what was done or the rule that refused it')")
    end
    if self~has(lst, "remove") then do
      T~append("status, text = call(app, 'GET', '/remove', query='number=' + str(number))")
      T~append("check(store.count() == 1, 'a link alone removes nothing: it takes the form')")
      T~append("status, text = call(app, 'POST', '/remove', {'token': app.token, 'number': number})")
      T~append("check(store.count() == 0, 'a" cls~name "is removed from the form')")
    end
    if lst~closable then do
      T~append("shut = store.add("self~row(lst, lst~rows[1])")")
      T~append("status, text = call(app, 'POST', '/close', {'token': app.token, 'number': shut})")
      T~append("check(status == '200 OK' and store.get(shut).closed != '', 'a" cls~name "is closed from the page')")
      if lst~hideClosed then T~append("check('<small>' + str(shut) + '</small>' not in text, 'the page does not show a closed" cls~name"')")
      else T~append("check('Closed: ' + moment(store.get(shut).closed) in text, 'the page shows when a" cls~name "was closed')")
      T~append("when = store.get(shut).closed")
      T~append("status, text = call(app, 'POST', '/close', {'token': app.token, 'number': shut})")
      T~append("check(status == '200 OK' and 'is closed' in text and store.get(shut).closed == when, 'a" cls~name "cannot be closed twice')")
    end
  end
  if lst~finds~items > 0 & self~has(lst, "add") then do
    /* a "3" stands on any page: a text of some letters is looked for */
    word = ""
    k = 0
    do f over lst~given
      k = k + 1
      if word == "" & f~type == "text" & lst~rows[3][k]~length > 3 then word = lst~rows[3][k]
    end
    if word == "" then word = lst~rows[3][1]
    T~append("store.add("self~row(lst, lst~rows[3])")")
    T~append("status, text = call(app, 'GET', '/', query='find=no+such+text')")
    T~append("check('"word"' not in text, 'the page finds: a text that no" cls~name "has shows none')")
  end
  /* dev24: what is shown is what the rule says */
  if (lst~only \== .nil | lst~shows~items > 0) & self~has(lst, "add") then do
    T~append("store.add("self~row(lst, lst~rows[1])")")
    T~append("store.add("self~row(lst, lst~rows[2])")")
    T~append("open_ones = [(n, t) for n, t in store.all()" || self~unclosed(lst) || "]")
    if lst~only \== .nil then do
      T~append("status, text = call(make_app("app"), 'GET', '/')")
      T~append("check(all(('<small>' + str(n) + '</small>' in text) == (t."em~snake(lst~only~field~name) "==" lst~only~value") for n, t in open_ones), 'the page shows only the" lst~plural "where the" lst~only~field~name "is" lst~only~word"')")
    end
    do sw over lst~shows
      fn = em~snake(sw~field~name)
      T~append("status, text = call(app, 'GET', '/', query='field="fn"&value="sw~value"')")
      T~append("check(status == '200 OK' and all(('<small>' + str(n) + '</small>' in text) == (t."fn "==" sw~value") for n, t in open_ones), 'a link shows the" lst~plural "where the" sw~field~name "is" sw~word"')")
    end
    if lst~shows~items > 0 then do
      T~append("status, text = call(app, 'GET', '/', query='field=no_such_field&value=1')")
      T~append("check(status.startswith('404'), 'the page is not shown by a value the list has not got')")
    end
  end
  if lst~owner \== .nil then do
    keys = ""
    nums = ""
    do k = 1 to lst~owners~items
      key = "owner"
      if k > 1 then key = "owner"k
      keys = keys", '"key"':" self~ownUse(lst, k)
      nums = nums || self~ownUse(lst, k)", "
    end
    do k = hook + 1 to T~items
      T[k] = T[k]~changestr("{'token': app.token", "{'token': app.token"keys)~changestr("{'token': 'x'", "{'token': 'x'"keys)~changestr("store.add(", "store.add("nums)
    end
    /* dev24: the page of the owner shows the total beside each one */
    do k = 1 to lst~owners~items
      o = lst~owners[k]
      suffix = ""
      if k > 1 then suffix = k
      do tot over o~ownerTotals
        if tot~kid~cls~name \== cls~name then iterate
        tf = em~snake(tot~field~name)
        how = ""
        if o~only \== .nil then how = ", only=False"
        T~append("from" em~module(o~cls~name)"_web import make_app as owner_page")
        above = "owners"suffix
        if guarded then above = "Whole("above", Person('a test', ROLES[0]))"
        T~append("status, text = call(owner_page("above || how"), 'GET', '/')")
        T~append("check(all((text_of(""" || self~py(self~label(tot~kid~cls, tot~field~name)) || """) + ' of" tot~kid~plural'">Total'' in text) and (''</i> '' + figure(store.total_'tf"_of(n, '"o~plural"')," tot~places") + '<' in text) for n, t in owners"suffix".all()" || self~unclosed(o)"), 'the page of" o~plural "shows the total of the" tot~field~name "beside each one')")
      end
    end
  end
  T~append('print("PASS python3 web page:", checks, "checks")')
  out~append(em~file(dir"test_"mod"_web.py", P42Stood(T, "python")))
  em~addRun(dir, "python3 test_"mod"_web.py")

/* dev18: the lists a list is opened with, on the database of the page.
   "store" stands where the list of the page itself is one of them. */
/* the lines after this one stand one step deeper */
::method deeper
  use arg W, mark
  do n = mark + 1 to W~items
    W[n] = "    "W[n]
  end

/* dev47: every list at one address; with a log on also who may do what */
::method site
  use arg c, em, out
  pages = 0
  do lst over c~lists
    if lst~shown then pages = pages + 1
  end
  if c~guard == .nil & pages < 2 & c~views~items = 0 then return
  if pages = 0 & c~views~items > 0 then em~notes~append("the views have no page: no list is shown on a screen. views.py answers them for a program.")
  pack = c~lists[1]~cls~package
  dir = ""
  place = em~snake(c~lists[1]~plural)
  if pack \== "" then do
    dir = pack"/"
    place = em~snake(pack)
  end
  /* the lists of several packages do not share one app yet */
  do lst over c~lists
    if lst~cls~package \== pack then do
      if c~guard \== .nil then em~notes~append("the log on and the permissions are not derived: the lists are in more than one package. Do not let other people use the app.")
      c~guard = .nil
      return
    end
  end
  words = .directory~new
  words["HEADER"] = em~header
  words["PACKAGE"] = pack
  words["PLACE"] = place
  words["EXAMPLE"] = "person"
  if c~guard \== .nil then if c~guard~people~items > 0 then words["EXAMPLE"] = c~guard~people[1]~role
  imports = .array~new
  entries = .array~new
  lists = .array~new
  do lst over c~lists
    imports~append("from" em~module(lst~cls~name)"_list import" em~pascal(lst~cls~name)"List")
  end
  do lst over c~lists
    if lst~shown then do
      imports~append("import" em~module(lst~cls~name)"_web")
      entries~append("    ('"em~snake(lst~plural)"', '"lst~plural"'," em~module(lst~cls~name)"_web),")
    end
  end
  /* an owner first */
  order = self~ownersFirst(c)
  do lst over order
    given = ""
    do o over lst~owners
      given = given"lists['"o~plural"'], "
    end
    lists~append("    lists['"lst~plural"'] =" em~pascal(lst~cls~name)"List("given"on_mysql=link, **where)")
  end
  words["IMPORTS"] = imports
  words["PAGES"] = entries
  inner = .array~new
  do lst over c~lists
    if lst~shown & lst~inside \== .nil then inner~append("    '"em~snake(lst~plural)"',")
  end
  words["INSIDE"] = inner
  words["LISTS"] = lists
  words["VIEWS"] = .array~of("VIEWS = ()")
  if c~views~items > 0 then words["VIEWS"] = .array~of("from views import VIEWS")
  signed = (c~guard \== .nil)
  words["BRAND"] = c~lists[1]~plural
  if c~lists[1]~cls~package \== "" then words["BRAND"] = c~lists[1]~cls~package
  words["BRAND"] = words["BRAND"]~left(1)~upper || words["BRAND"]~substr(2)
  if signed then words["FIRST"] = "'""" || c~guard~roles[1] || """'"
  out~append(em~file(dir"app.py", .P42SignIn~text("app_py", signed, words)))
  if c~views~items > 0 then .P42ViewPython~new~emit(self, c, em, out, dir, words)
  if \signed then do
    out~append(em~file(dir"test_app.py", P42Stood(.P42SignIn~text("test_app_py", .false, words), "python")))
    em~addRun(dir, "python3 test_app.py")
    return
  end
  out~append(em~file(dir"scope.py", self~scope(c, em)))
  out~append(em~file(dir"signin.py", .P42SignIn~text("signin_py", .true, words)))
  words["MADE"] = self~madeLines(c, em, order)
  words["RULES"] = self~ruleLines(c, em, order)
  words["SIGNUP"] = self~signUpLines(c, em)
  out~append(em~file(dir"test_signin.py", P42Stood(.P42SignIn~text("test_signin_py", .true, words), "python")))
  em~addRun(dir, "python3 test_signin.py")

/* the names in a tuple of Python */
::method tuple
  use arg names
  out = ""
  do one over names
    out = out"'"one"', "
  end
  return "("out~strip")"

::method guardOps
  use arg em, lst
  out = .array~of("see")
  do op over .array~of("add", "change", "close", "remove")
    if lst~ops~hasItem(op) then out~append(op)
  end
  do act over lst~actions
    out~append(em~verb(act~name))
  end
  return out

::method scope
  use arg c, em
  g = c~guard
  L = .array~new
  L~append('"""Package' c~lists[1]~cls~package': who may see and do what.')
  L~append("")
  L~append(em~header)
  L~append("")
  L~append("A role may do everything, but for an action that is kept for other roles ('only').")
  L~append("People of a list (a customer) may do what stands in 'may', and nothing else;")
  L~append("'whose' ties a thing to the person, and another person's things do not exist for them.")
  L~append("signin.py asks these tables for every list and every action" || '."""')
  L~append("ACCOUNTS_IN = '"g~where"'")
  L~append("ROLES =" self~tuple(g~roles))
  people = ""
  named = ""
  up = .array~new
  do who over g~people
    people = people"'"who~role"': '"who~list~plural"', "
    named = named"'"who~role"': '"em~snake(who~field~name)"', "
    if who~signUp then up~append(who~role)
  end
  L~append("PEOPLE = {"people~strip"}")
  L~append("NAMED_BY = {"named~strip"}")
  L~append("SIGN_UP =" self~tuple(up))
  L~append("RULES = {")
  do lst over c~lists
    L~append("    '"lst~plural"': {")
    L~append("        'one': '"lst~cls~name"',")
    L~append("        'ops':" self~tuple(self~guardOps(em, lst))",")
    owners = .array~new
    do k = 1 to lst~owners~items
      owners~append(self~ownVar(k))
    end
    L~append("        'owners':" self~tuple(owners)",")
    helds = .array~new
    do o over lst~owners
      helds~append(em~numberOf(o~cls~name)"")
    end
    L~append("        'held':" self~tuple(helds)",")
    typed = .array~new
    do f over lst~given
      typed~append(em~snake(f~name))
    end
    L~append("        'given':" self~tuple(typed)",")
    L~append("        'values': {")
    do who over g~people
      if \lst~guardValues~hasIndex(who~role) then iterate
      free = .array~new
      do name over lst~guardValues[who~role]
        free~append(em~snake(name))
      end
      L~append("            '"who~role"':" self~tuple(free)",")
    end
    L~append("        },")
    L~append("        'only': {")
    do op over lst~guardOnly~allIndexes~sort
      L~append("            '"em~verb(op)"':" self~tuple(lst~guardOnly[op])",")
    end
    L~append("        },")
    L~append("        'may': {")
    do who over g~people
      if \lst~guardMay~hasIndex(who~role) then iterate
      ops = .array~new
      do op over lst~guardMay[who~role]
        ops~append(em~verb(op))
      end
      L~append("            '"who~role"':" self~tuple(ops)",")
    end
    L~append("        },")
    L~append("        'when': {")
    do who over g~people
      if \lst~guardWhen~hasIndex(who~role) then iterate
      line = ""
      do w over lst~guardWhen[who~role]
        line = line"('"em~snake(w[1]~name)"'," w[2]"), "
      end
      L~append("            '"who~role"': ("line~strip"),")
    end
    L~append("        },")
    L~append("        'whose': {")
    do who over g~people
      if \lst~guardWhose~hasIndex(who~role) then iterate
      tie = lst~guardWhose[who~role]
      if tie[1] == "self" then L~append("            '"who~role"': ('self',),")
      else do
        k = tie[2]
        key = "owner"
        if k > 1 then key = "owner"k
        /* the column, the list above, the field of the form, the place in add() */
        L~append("            '"who~role"': ('"tie[1]"', '"em~numberOf(lst~owners[k]~cls~name)"', '"self~ownVar(k)"', '"key"'," k - 1"),")
      end
    end
    L~append("        },")
    L~append("    },")
  end
  L~append("}")
  return L

/* the test: two of everything, the second of another person */
::method madeLines
  use arg c, em, order
  L = .array~new
  do lst over order
    L~append("for n in (0, 1):")
    nums = ""
    k = 0
    do o over lst~owners
      k = k + 1
      nums = nums || self~madeOf(lst, k, "made['"o~plural"'][n]", "python")", "
      do name over lst~ownerSets[k]~allIndexes~sort
        L~append("    lists['"o~plural"']._run(""UPDATE" em~snake(o~plural) "SET" em~snake(name) "= ? WHERE number = ?"", ("lst~ownerSets[k][name]", made['"o~plural"'][n]))")
      end
    end
    L~append("    made['"lst~plural"'].append(lists['"lst~plural"'].add("nums || self~row(lst, lst~rows[1])"))")
  end
  return L

::method ruleLines
  use arg c, em, order
  L = .array~new
  g = c~guard
  call_ = .directory~new
  do lst over order
    store = "lists['"lst~plural"']"
    two = "made['"lst~plural"'][1]"
    one = "made['"lst~plural"'][0]"
    row = self~row(lst, lst~rows[1])
    nums = ""
    k = 0
    do o over lst~owners
      k = k + 1
      nums = nums || self~madeOf(lst, k, "made['"o~plural"'][0]", "python")", "
    end
    /* how each thing is asked for: with the first thing, and with the second */
    asks = .directory~new
    asks["see"] = "seen.get, NUMBER"
    /* a thing may be added with nothing to give */
    given = (nums || row)~strip~strip("T", ",")
    if given \== "" then given = "," given
    asks["add"] = "seen.add" || given
    asks["change"] = "seen.change, NUMBER," row
    asks["close"] = "seen.close_one, NUMBER"
    asks["remove"] = "seen.remove, NUMBER"
    do act over lst~actions
      value = ""
      if act~args~items == 1 then value = ", 1"
      asks[em~verb(act~name)] = "seen.act, NUMBER, '"em~verb(act~name)"'"value
    end
    do r over g~roles
      L~append("seen = Scoped("store", Person('a', '"r"'))")
      do op over self~guardOps(em, lst)
        kept = .false
        do key over lst~guardOnly~allIndexes
          if em~verb(key) == op then if \lst~guardOnly[key]~hasItem(r) then kept = .true
        end
        if kept then L~append("check(not seen.may('"op"') and refused("asks[op]~changestr("NUMBER", one)", by=NotAllowed), '"r "may not" op "the" lst~plural"')")
        else L~append("check(seen.may('"op"'), '"r "may" op "the" lst~plural"')")
      end
    end
    do who over g~people
      r = who~role
      L~append("seen = Scoped("store", Person('a', '"r"', made['"who~list~plural"'][0]))")
      if lst~guardWhen~hasIndex(r) then do w over lst~guardWhen[r]
        field = em~snake(w[1]~name)
        L~append("for n, held in" store".all():")
        L~append("    "store"._run(""UPDATE" em~snake(lst~plural) "SET" field "= ? WHERE number = ?"", ("w[2] + 1", n))")
        L~append("check(seen.count() == 0 and refused(seen.get," one"), 'a" r "sees no" lst~cls~name "that is not" w[3]"')")
        L~append("for n, held in" store".all():")
        L~append("    "store"._run(""UPDATE" em~snake(lst~plural) "SET" field "= ? WHERE number = ?"", ("w[2]", n))")
      end
      tied = lst~guardWhose~hasIndex(r)
      sees = lst~guardMay~hasIndex(r)
      if sees & tied then do
        L~append("check([n for n, thing in seen.all()] == ["one"] and seen.count() == 1, 'a" r "sees only their own of the" lst~plural"')")
        L~append("check(refused(seen.get," two"), 'the" lst~plural "of another" r "are not there')")
      end
      else if sees then L~append("check(seen.count() ==" store".count(), 'a" r "sees the" lst~plural"')")
      else L~append("check(refused(seen.all, by=NotAllowed) and refused(seen.get," one", by=NotAllowed), 'a" r "sees nothing of the" lst~plural"')")
      do op over self~guardOps(em, lst)
        if op == "see" then iterate
        may = .false
        if sees then do key over lst~guardMay[r]
          if em~verb(key) == op then may = .true
        end
        if \may then L~append("check(not seen.may('"op"') and refused("asks[op]~changestr("NUMBER", one)", by=NotAllowed), 'a" r "may not" op "the" lst~plural"')")
        else do
          L~append("check(seen.may('"op"'), 'a" r "may" op "the" lst~plural"')")
          if op == "change" & lst~guardValues~hasIndex(r) then do
            i = 0
            do f over lst~given
              i = i + 1
              free = lst~guardValues[r]~hasItem(f~name)
              if lst~rows[3][i] == lst~rows[4][i] | (free & (f~isDate == .true | f~type \== "text")) then iterate
              L~append("held = [getattr("store".get("one"), name) for name in RULES['"lst~plural"']['given']]")
              L~append("held["i - 1"] = "self~lit(f, lst~rows[4][i]) "if held["i - 1"] !=" self~lit(f, lst~rows[4][i]) "else" self~lit(f, lst~rows[3][i]))
              if free then L~append("check(not refused(seen.change," one", *held) and "store".get("one")."em~snake(f~name) "== held["i - 1"], 'a" r "changes the" f~name "of a" lst~cls~name"')")
              else L~append("check(refused(seen.change," one", *held, by=NotAllowed), 'a" r "may not change the" f~name "of a" lst~cls~name"')")
            end
          end
          if \tied then iterate
          if op \== "add" then L~append("check(refused("asks[op]~changestr("NUMBER", two)"), 'a" r "may not" op "the" lst~plural "of another" r"')")
          else if lst~guardWhose[r][1] \== "self" then do
            other = ""
            k = 0
            do o over lst~owners
              k = k + 1
              n = 0
              if k == lst~guardWhose[r][2] then n = 1
              other = other || self~madeOf(lst, k, "made['"o~plural"']["n"]", "python")", "
            end
            L~append("was =" store".count()")
            L~append("check(refused(seen.add" || (", "other || row)~strip~strip("T", ",") || ") and" store".count() == was, 'a" r "adds nothing for another" r"')")
          end
        end
      end
    end
  end
  return L

::method signUpLines
  use arg c, em
  L = .array~new
  do who over c~guard~people
    if \who~signUp then iterate
    lst = who~list
    form = ""
    i = 0
    do f over lst~given
      i = i + 1
      value = lst~rows[2][i]
      form = form"'"em~snake(f~name)"': '"value"', "
    end
    place = "/signup/"who~role~changestr(" ", "-")
    L~append("was = lists['"lst~plural"'].count()")
    L~append("status, text = call('POST', '"place"', {"form"'password': 'short'})")
    L~append("check(lists['"lst~plural"'].count() == was and not jar['signin'], 'a sign up that is refused leaves no" who~role"')")
    L~append("status, text = call('POST', '"place"', {"form"'password': GOOD})")
    L~append("check(status == '303' and lists['"lst~plural"'].count() == was + 1, 'a" who~role "signs up')")
    L~append("somebody = accounts.person(jar['signin'])")
    L~append("check(somebody.role == '"who~role"' and somebody.number == lists['"lst~plural"'].all()[-1][0] or somebody.number in [n for n, t in lists['"lst~plural"'].all()], 'and is in, as the new" who~role"')")
    L~append("for address, name, module in PAGES:")
    L~append("    status, text = call('GET', '/' + address + '/')")
    L~append("    check((status == '200') == Scoped(lists[name], somebody).may('see'), 'a" who~role "has the page of ' + name + ' only when it may be seen')")
    L~append("    check(all(('href=""/' + other + '/""' in text) == Scoped(lists[listed], somebody).may('see') for other, listed, page in PAGES if other not in INSIDE), 'the menu shows only what may be seen')")
    if lst~closable then do
      L~append("lists['"lst~plural"'].close_one(somebody.number)")
      L~append("check(accounts.person(jar['signin']) is None, 'a closed" who~role "is out at once')")
    end
    L~append("jar['signin'] = ''")
    L~append("was = lists['"lst~plural"'].count()")
    L~append("status, text = call('POST', '"place"', {"form"'password': GOOD})")
    L~append("check(lists['"lst~plural"'].count() == was and not jar['signin'], 'a second account with the same" who~field~name "is refused, and no" who~role "is left')")
  end
  return L

/* dev49: a value of a page */
::method column
  use arg c, em, cls, f, typed
  label = self~py(self~label(cls, f~name))
  out = 'Column("'em~snake(f~name)'", "'label'", '
  select
    when c~choices~hasIndex(f~name) then do
      words = ""
      do n = 1 to c~choices[f~name]~items
        words = words", "n": '"c~choices[f~name][n]"'"
      end
      out = out"'choice', choices={"words~substr(3)"}"
    end
    when f~type == "text" then do
      kind = "text"
      if self~most(f) > 120 then kind = "long"
      if f~isDate == .true then kind = "date"
      out = out"'"kind"', low="self~least(f)", high="f~maxLen
    end
    otherwise out = out"'number'" || self~limitsOf(c, f~name)
  end
  if \typed then out = out", typed=False"
  return out")"

::method limitsOf
  use arg c, name
  if \c~ranges~hasIndex(name) then return ""
  v = c~ranges[name]
  out = ", low="v~low", high="v~high
  if v~places > 0 then out = out", places="v~places
  return out

::method argument
  use arg c, an
  name = an
  if \an~isA(.String) then name = an~name
  return 'Column("value", "'name'", ' || "'number'" || self~limitsOf(c, name)")"

/* the values of a thing that are worked out */
::method workedOut
  use arg c, em, lst
  out = .array~new
  k = lst~cls
  do while k \== .nil
    do comp over k~computed
      line = 'Column("'em~snake(comp~name)'", "'self~py(self~label(lst~cls, comp~name))'", ' || "'number'"
      if comp~places > 0 then line = line", places="comp~places
      out~append(line", typed=False)")
    end
    k = k~parent
  end
  return out

::method ownerOf
  use arg c, em, lst, k
  o = lst~owners[k]
  key = "owner"
  if k > 1 then key = "owner"k
  title = "None"
  do f over o~columns
    if title == "None" & f~type == "text" then title = "'"em~snake(f~name)"'"
  end
  more = ""
  rules = ""
  do r over lst~newRules
    if r~slot \== k | r~partner \== .nil then iterate
    must = "is"
    if wordPos(r~op, "not over under") > 0 then must = r~op
    rules = rules"('"em~snake(r~field)"', '"must"'," r~value"), "
  end
  if rules \== "" then more = ", rules=("rules~strip")"
  do w over lst~addActs
    if w~slot \== k | more~pos(", act=") > 0 then iterate
    value = ""
    if w~kind == "number" then value = w~value
    if w~kind == "field" then do
      value = 1
      if c~ranges~hasIndex(w~field~name) then value = c~ranges[w~field~name]~low
    end
    more = more", act=('"em~verb(w~act~name)"', ["value"])"
  end
  return "Owner('"key"', '"self~ownVar(k)"', '"o~cls~name"', '"o~plural"'," title || more")"

::method linkOwners
  use arg em, lst, page
  out = ""
  do o over lst~owners
    if o == page then out = out"store, "
    else out = out || em~pascal(o~cls~name)"List("self~linkOwners(em, o, page)"on_mysql=link), "
  end
  return out

::method linkImports
  use arg em, lst, W
  do o over lst~owners
    line = "    from" em~module(o~cls~name)"_list import *"
    if \W~hasItem(line) then W~append(line)
    self~linkImports(em, o, W)
  end

::method need
  use arg f
  if f~minLen > 0 then return " required"
  return ""

/* ------------------------------------------------------------------- oorexx */
/* the lines of a change that asks before it writes */
::method checkedChange
  use arg em, lst, L
  L~append("        now = self.get(number)")
  do f over lst~given
    L~append("        now."em~snake(f~name) "= thing."em~snake(f~name))
  end
  if lst~cls~dayOrderUntyped == .true then L~append("        now._days_in_order()")
  if self~fitsItself(lst) then do
    nums = ""
    do o over lst~owners
      nums = nums"now."em~numberOf(o~cls~name)", "
    end
    L~append("        self._compared(now, ("nums~strip"))")
  end
  if self~keptFitting(lst) then do
    L~append("        for holder in self.holders:")
    L~append("            if hasattr(holder, 'still_fits'):")
    L~append("                holder.still_fits(number, self.plural, now)")
  end
  return L

::class P42ListOoRexx public subclass P42ListBase

/* dev23: the steps of closing, as the python test has them */
::method closeSteps
  use arg em, lst, T
  cls = lst~cls
  if \self~has(lst, "add") then return
  row = self~row(lst, lst~rows[1])
  if lst~closable then do
    T~append('store~clock = "2027-03-04 05:06:07"')
    T~append("nC = store~add("row")")
    T~append('call check store~closed(nC) == "", "a new' cls~name 'is open"')
    T~append("store~closeOne(nC)")
    T~append('call check store~closed(nC) == "2027-03-04 05:06:07", "a closed' cls~name 'remembers when it was closed"')
    T~append('call check store~all~hasItem(nC), "a closed' cls~name 'stays in the list"')
    T~append('call check refused(store, "closeOne", nC), "a' cls~name 'cannot be closed twice"')
    T~append('call check refused(store, "closeOne", nC + 50), "a' cls~name 'that is not there cannot be closed"')
    if self~has(lst, "change") then T~append('call check refused(store, "change", nC,' self~row(lst, lst~rows[4])'), "a closed' cls~name 'cannot be changed"')
    do act over lst~actions
      value = ""
      if act~args~items == 1 then value = ", 1"
      T~append('call check refused(store, "act", nC, "'em~camel(act~name)'"'value'), "'act~name' is refused on a closed' cls~name'"')
    end
    if lst~due \== .nil then do
      T~append('store~clock = "9999-12-31 00:00:00"')
      T~append('call check \store~overdue(nC), "a closed' cls~name 'is not overdue"')
      T~append('store~clock = "2027-03-04 05:06:07"')
    end
    do w over lst~closeActs
      v = self~ownVar(w~slot)
      do name over w~expect~allIndexes~sort
        T~append("call check" v"~get(made"w~slot"~lastItem)~"em~camel(name) "=" w~expect[name]"," '"to close a' cls~name "did '"w~act~name"' on its" w~owner~cls~name": the" name "is" w~expect[name]'"')
      end
      if w~again then do
        nums = ""
        do j = 1 to lst~owners~items
          if j == w~slot then nums = nums"made"j"~lastItem, "
          else nums = nums || self~ownUse(lst, j)", "
        end
        T~append("nR = store~@ADD@("nums || row")")
        T~append('call check nR > nC, "after the close, the same' w~owner~cls~name 'takes a new' cls~name'"')
      end
    end
  end
  k = 0
  do o over lst~owners
    k = k + 1
    if \o~closable then iterate
    v = self~ownVar(k)
    nums = ""
    do j = 1 to lst~owners~items
      if j == k then nums = nums"nK, "
      else nums = nums || self~ownUse(lst, j)", "
    end
    T~append("nK =" v"~add("self~memoryNums(o, v) || self~row(o, o~rows[1])")")
    do name over lst~ownerSets[k]~allIndexes~sort
      T~append(v"~get(nK)~"em~camel(name) "=" lst~ownerSets[k][name])
    end
    T~append("nH = store~@ADD@("nums || row")")
    if self~blocksClose(lst) then T~append('call check refused('v', "closeOne", nK), "a' o~cls~name 'with an open' cls~name 'cannot be closed"')
    else do
      T~append(v"~closeOne(nK)")
      T~append('call check' v'~closed(nK) \== "", "a' o~cls~name 'that has' lst~plural 'can be closed: they are finished as they are"')
    end
    if \self~blocksClose(lst) then nop
    else if lst~closable then do
      T~append("store~closeOne(nH)")
      T~append(v"~closeOne(nK)")
      T~append('call check' v'~closed(nK) \== "", "a' o~cls~name 'whose' lst~plural 'are all closed can be closed"')
    end
    else if self~has(lst, "remove") then do
      T~append("store~remove(nH)")
      T~append(v"~closeOne(nK)")
      T~append('call check' v'~closed(nK) \== "", "a' o~cls~name 'with no' cls~name 'left can be closed"')
    end
    else iterate
    T~append("was = store~count")
    T~append('call check refused(store, "@ADD@",' nums || row'), "nothing is added to a closed' o~cls~name'"')
    T~append('call check store~count == was, "and it is not in the list"')
  end

::method lit
  use arg f, value
  if f~type == "text" then return '"'value'"'
  return value

::method row
  use arg lst, values
  out = ""
  sep = ""
  i = 0
  do f over lst~given
    i = i + 1
    out = out || sep || self~lit(f, values[i])
    sep = ", "
  end
  return out

/* dev18: for a test, the lists a list is opened with, each in memory with one thing in it */
::method memoryOwners
  use arg em, o
  out = ""
  do oo over o~owners
    out = out"."em~pascal(oo~cls~name)"List~new("self~memoryOwners(em, oo)"''), "
  end
  return out

::method memoryNums
  use arg o, var
  out = ""
  k = 0
  do oo over o~owners
    k = k + 1
    made = var"~"self~ownVar(k)"~add("self~memoryNums(oo, var"~"self~ownVar(k)) || self~row(oo, oo~rows[1])")"
    sets = ""
    do name over o~ownerSets[k]~allIndexes~sort
      sets = sets', "'P42Camel(name)'",' o~ownerSets[k][name]
    end
    if sets \== "" then made = "stood("var"~"self~ownVar(k)"," made || sets")"
    out = out || made", "
  end
  return out

::method emit
  use arg c, em, out
  apisDone = .false
  if c~guard \== .nil then em~notes~append("ooRexx: the lists are files of the machine, and who can open those files needs no log on.")
  do lst over c~lists
    cls = lst~cls
    dir = ""
    if cls~package \== "" then dir = cls~package"/"
    one = em~pascal(cls~name)
    mod = em~module(cls~name)
    listName = one"List"
    fileName = em~snake(lst~plural)".txt"
    params = ""
    sep = ""
    do f over lst~given
      params = params || sep || em~camel(f~name)
      sep = ", "
    end
    closable = lst~closable
    get = "get"
    if closable then get = "openThing"
    nOwn = lst~owners~items
    L = .array~new
    L~append("/*" em~header "*/")
    L~append("/* Package" cls~package": the list of" lst~plural", in a file: one line for each" cls~name",")
    L~append("   its number first, the values with a tab between them. The first line holds the next number. */")
    L~append("")
    hooks = self~hooksOf(lst)
    if hooks~items > 0 then do
      list = ""
      sep = ""
      do h over hooks
        list = list || sep"'"h"'"
        sep = ", "
      end
      L~append("/* what the list tells the outside. By itself it only records: nothing is sent,")
      L~append("   printed or read until someone gives a hook a routine with on. */")
      L~append("::class" one"Outside public")
      L~append("::attribute record get")
      L~append("::attribute failed get")
      L~append("::method init")
      L~append("  expose record failed routines")
      L~append("  record = .array~new")
      L~append("  failed = .array~new")
      L~append("  routines = .directory~new")
      L~append("::method on")
      L~append("  expose routines")
      L~append("  use arg hook, work")
      L~append("  if \.array~of("list")~hasItem(hook) then raise syntax 93.900 array('there is no hook called' hook)")
      L~append("  routines[hook] = work")
      L~append("::method tell")
      L~append("  expose record failed routines")
      L~append('  use arg hook, number, thing, day = ""')
      L~append('  record~append(hook":"number)')
      L~append("  if \routines~hasIndex(hook) then return")
      L~append("  /* the change is already made: a routine that fails leaves it, and is recorded */")
      L~append("  signal on syntax name broke")
      L~append("  routines[hook]~call(number, thing)")
      L~append("  return")
      L~append("broke:")
      L~append("  /* told and not done.  Nothing retries it; whoever reads the list may tell")
      L~append("     again on purpose. */")
      L~append("  entry = .directory~new")
      L~append("  entry~hook = hook")
      L~append("  entry~number = number")
      L~append("  entry~due = day")
      L~append('  entry~reason = condition("O")~message')
      L~append("  failed~append(entry)")
      L~append("  .error~say('the hook' hook 'did not work for number' number)")
      L~append("  return")
      L~append("")
    end
    L~append("::class" listName "public")
    L~append("")
    if hooks~items > 0 then L~append("::attribute outside")
    if lst~tellsDue~items > 0 then L~append("::attribute toldOn get")
    if self~vatAsks(lst)~items > 0 then do
      L~append("/* who works out the VAT; another object with vat(...) can take its place */")
      L~append("::attribute falcon")
    end
    if self~llmAsks(lst)~items > 0 then do
      L~append("/* who answers the questions; another object with ask(...) can take its place */")
      do who over self~askers(lst)
        L~append("::attribute" who)
      end
    end
    L~append("::attribute said")
    L~append("/* the clock: a test puts a text of its own here */")
    L~append("::attribute clock")
    L~append("")
    L~append("/* the lists whose things belong to a thing of this list */")
    L~append("::attribute holders")
    L~append("::attribute plural")
    L~append("")
    /* dev18: a thing can belong to more than one other thing: for each, the
       list it is in (owners, owners2 ...) and the number held (ownerOf, ownerOf2 ...) */
    more = ""
    moreArgs = ""
    moreNums = ""
    do k = 2 to lst~owners~items
      more = more "owners"k "ownerOf"k
      moreArgs = moreArgs"owners"k", "
      moreNums = moreNums "ownerNumber"k","
    end
    do k = 1 to lst~owners~items
      L~append("::attribute" self~ownVar(k) "get")
    end
    if closable then more = more "closedAt"
    L~append("")
    L~append("::method init")
    extra = ""
    if hooks~items > 0 then extra = " outside"
    if lst~tellsDue~items > 0 then extra = extra "toldOn"
    extra = (extra self~askers(lst)~toString("L", " "))~strip("T")
    if self~vatAsks(lst)~items > 0 then extra = extra "falcon"
    L~append("  expose path things next stamps said clock holders plural owners ownerOf"more || extra)
    if hooks~items > 0 then L~append("  outside = ."one"Outside~new")
    if lst~tellsDue~items > 0 then L~append("  toldOn = .directory~new")
    L~append("  holders = .array~new")
    L~append("  ownerOf = .directory~new")
    do k = 2 to lst~owners~items
      L~append("  ownerOf"k "= .directory~new")
    end
    L~append('  plural = "'lst~plural'"')
    L~append("  stamps = .directory~new")
    if closable then L~append("  closedAt = .directory~new")
    L~append('  said = ""')
    L~append('  clock = ""')
    lead = ""
    if lst~owner \== .nil then lead = "owners, "moreArgs
    if lst~kept then L~append('  use arg' lead'path = "'fileName'"')
    else L~append('  use arg' lead'path = ""')
    if lst~asks~items > 0 then do
      L~append('  folder = ""')
      L~append("  if path \== '' then folder = filespec('L', path)")
      L~append("  if path \== '' & folder == '' then folder = '.' || .File~separator")
    end
    if self~askers(lst)~hasItem("rules") then L~append("  rules = .Decisions~new(.RasenFalcon~new("c~apiMost", folder))")
    if self~askers(lst)~hasItem("api") then L~append('  api = .Llm~new("'c~llm~provider'", "'c~llm~modelName'",' c~apiMost", folder)")
    if self~vatAsks(lst)~items > 0 then L~append("  falcon = .RasenFalcon~new("c~apiMost", folder)")
    do k = 1 to lst~owners~items
      v = self~ownVar(k)
      if k == 1 then L~append("  /* a list that was opened again takes the place of the earlier one */")
      L~append("  do held over" v"~holders~copy")
      L~append("    if held~plural == plural then" v"~holders~removeItem(held)")
      L~append("  end")
      L~append("  "v"~holders~append(self)")
    end
    L~append("  things = .directory~new")
    L~append("  next = 1")
    L~append('  if path \== "" then self~load')
    L~append("")
    toldName = ""
    if lst~tellsDue~items > 0 then toldName = " toldOn"
    L~append("::method load")
    L~append("  expose path things next stamps ownerOf"more || toldName)
    L~append("  /* stopped between the two files: the new one is whole */")
    L~append('  if \SysFileExists(path) & SysFileExists(path".new") then call SysFileMove path".new", path')
    L~append("  file = .stream~new(path)")
    L~append('  if file~query("exists") == "" then return')
    L~append('  file~open("read")')
    L~append('  lines = file~arrayIn("L")')
    L~append("  file~close")
    L~append("  do line over lines")
    L~append("    parts = line~makearray(d2c(9))")
    L~append('    if parts[1] == "next" then do')
    L~append("      next = parts[2]")
    L~append("      iterate")
    L~append("    end")
    if lst~tellsDue~items > 0 then do
      L~append('    if parts[1] == "told" then do')
      L~append("      toldOn[parts[2]] = parts[3]")
      L~append("      iterate")
      L~append("    end")
    end
    args = ""
    sep = ""
    i = 1
    places = .directory~new
    do f over lst~columns
      i = i + 1
      places[f~name] = i
    end
    do f over lst~columns
      if f~initial \== .nil then iterate
      args = args || sep"self~plain(parts["places[f~name]"])"
      sep = ", "
    end
    L~append("    thing = ."one"~new("args")")
    do f over lst~columns
      if f~initial \== .nil then L~append("    thing~"em~camel(f~name) "= parts["places[f~name]"]")
    end
    L~append("    things[parts[1]] = thing")
    if lst~stamp then L~append("    stamps[parts[1]] = parts["lst~columns~items + 2"]")
    if lst~owner \== .nil then L~append("    ownerOf[parts[1]] = parts["lst~columns~items + 2 + lst~stamp"]")
    do k = 2 to lst~owners~items
      L~append("    ownerOf"k"[parts[1]] = parts["lst~columns~items + 1 + k + lst~stamp"]")
    end
    if closable then do
      /* one more field at the end of a line; a line without it is an open thing */
      at = lst~columns~items + 2 + lst~stamp + nOwn
      L~append("    closedAt[parts[1]] = ''")
      L~append("    if parts~items >" at "then closedAt[parts[1]] = parts["at"]")
    end
    L~append("  end")
    L~append("")
    L~append("::method save")
    L~append("  expose path things next stamps ownerOf"more || toldName)
    L~append('  if path == "" then return')
    L~append("  lines = .array~new")
    L~append('  lines~append("next" || d2c(9) || next)')
    L~append("  do number = 1 to next - 1")
    L~append("    if \things~hasIndex(number) then iterate")
    L~append("    thing = things[number]")
    line = "number"
    do f over lst~columns
      if f~type == "text" then line = line "|| d2c(9) || self~coded(thing~"em~camel(f~name)")"
      else line = line "|| d2c(9) || thing~"em~camel(f~name)
    end
    if lst~stamp then line = line "|| d2c(9) || stamps[number]"
    if lst~owner \== .nil then line = line "|| d2c(9) || ownerOf[number]"
    do k = 2 to lst~owners~items
      line = line "|| d2c(9) || ownerOf"k"[number]"
    end
    if closable then line = line "|| d2c(9) || closedAt[number]"
    L~append("    lines~append("line '|| d2c(9) || ".")')
    L~append("  end")
    if lst~tellsDue~items > 0 then do
      L~append("  do number over toldOn~allIndexes")
      L~append('    lines~append("told" || d2c(9) || number || d2c(9) || toldOn[number] || d2c(9) || ".")')
      L~append("  end")
    end
    L~append("  /* written beside the old file, read back, and only then put in its place */")
    L~append('  wanted = lines~toString("L", "0a"x) || "0a"x')
    L~append('  written = ""')
    L~append('  file = .stream~new(path".new")')
    L~append('  if file~open("write replace") == "READY:" then do')
    L~append("    file~charout(wanted)")
    L~append("    file~close")
    L~append('    file = .stream~new(path".new")')
    L~append('    if file~open("read") == "READY:" then if file~chars > 0 then written = file~charin(1, file~chars)')
    L~append("    file~close")
    L~append("  end")
    L~append('  if written \== wanted then raise syntax 93.900 array("the list of' lst~plural 'could not be written to" path)')
    L~append("  call SysFileDelete path")
    L~append('  if SysFileMove(path".new", path) \== 0 then raise syntax 93.900 array("the list of' lst~plural 'could not be put in the place of" path)')
    L~append("")
    L~append("/* a thing as it was before a piece of work that failed */")
    L~append("::method putBack")
    L~append("  expose things")
    L~append("  use arg number, thing")
    L~append("  signal on syntax")
    L~append("  things[number] = thing")
    L~append("  self~save")
    L~append("  return")
    L~append("syntax:")
    L~append("  return  /* it is right here; the file could not be written just now either */")
    L~append("")
    L~append("/* a text on one line: the tab, the line ends and the mark itself are written with a mark */")
    L~append("::method coded")
    L~append("  use arg text")
    L~append('  return text~changestr("\", "\\")~changestr(d2c(9), "\t")~changestr(d2c(10), "\n")~changestr(d2c(13), "\r")')
    L~append("")
    L~append("::method plain")
    L~append("  use arg text")
    L~append('  out = ""')
    L~append("  do while text \== ''")
    L~append('    parse var text before "\" +1 mark +1 text')
    L~append("    out = out || before")
    L~append("    select")
    L~append('      when mark == "t" then out = out || d2c(9)')
    L~append('      when mark == "n" then out = out || d2c(10)')
    L~append('      when mark == "r" then out = out || d2c(13)')
    L~append("      otherwise out = out || mark")
    L~append("    end")
    L~append("  end")
    L~append("  return out")
    L~append("")
    L~append("::method count")
    L~append("  expose things")
    L~append("  return things~items")
    L~append("")
    L~append("::method get")
    L~append("  expose things")
    L~append("  use arg number")
    L~append('  if \things~hasIndex(number) then raise syntax 93.900 array("there is no' cls~name '"number)')
    L~append("  return things[number]")
    L~append("")
    L~append("/* the numbers of every" cls~name", the" lst~order "first */")
    L~append("::method all")
    L~append("  expose things next")
    L~append("  out = .array~new")
    if lst~order == "newest" then L~append("  do number = next - 1 to 1 by -1")
    else L~append("  do number = 1 to next - 1")
    L~append("    if things~hasIndex(number) then out~append(number)")
    L~append("  end")
    if lst~order == "field" then do
      fo = em~camel(lst~orderField)
      of = .nil
      do f over lst~columns
        if f~name == lst~orderField then of = f
      end
      less = "<"
      if of \== .nil then do
        if of~type == "text" then less = "<<"
      end
      L~append("  /* in the order of the" lst~orderField": an insertion sort that keeps the order of equal ones */")
      L~append("  do i = 2 to out~items")
      L~append("    moving = out[i]")
      L~append("    j = i - 1")
      L~append("    do while j >= 1")
      L~append("      if \(things[moving]~"fo less "things[out[j]]~"fo") then leave")
      L~append("      out[j + 1] = out[j]")
      L~append("      j = j - 1")
      L~append("    end")
      L~append("    out[j + 1] = moving")
      L~append("  end")
    end
    L~append("  return out")
    if self~has(lst, "add") then do
      L~append("")
      L~append("::method add")
      tellName = ""
      if lst~tellsAdd~items > 0 then tellName = " outside"
      L~append("  expose things next stamps said clock owners ownerOf"more || tellName)
      if lst~owner \== .nil then do
        L~append("  use arg" ("ownerNumber,"moreNums params)~strip~strip("T", ","))
        do k = 1 to lst~owners~items
          opened = "get"
          if lst~owners[k]~closable then opened = "openThing"
          num = "ownerNumber"
          if k > 1 then num = "ownerNumber"k
          L~append("  "self~ownVar(k)"~"opened"("num")")
        end
        /* what the other thing must be like, before anything is kept */
        do r over lst~newRules
          if r~partner \== .nil then iterate
          bad = "\="
          if r~op == "not" then bad = "="
          if r~op == "over" then bad = ">"
          if r~op == "under" then bad = "<"
          num = "ownerNumber"
          if r~slot > 1 then num = "ownerNumber"r~slot
          value = r~value
          L~append("  if" self~ownVar(r~slot)"~get("num")~"em~camel(r~field) bad value 'then raise syntax 93.900 array("'r~text'")')
        end
        /* dev54: nobody is in two places at once, over every list that counts */
        do clash over lst~clashes
          kids = .array~new
          kinds = .array~new
          do kid over clash~kids
            kids~append(kid~plural)
            kinds~append(kid~cls~name)
          end
          L~append("  do holder over" self~ownVar(clash~whoAt)"~holders")
          L~append("    at =" self~names(kids)"~index(holder~plural)")
          L~append("    if at == .nil then iterate")
          L~append("    there = holder~atOnce("self~numVar(clash~whoAt)", '"clash~who~plural"'," self~numVar(clash~slotAt)", '"clash~slot~plural"')")
          L~append('    if there > 0 then raise syntax 93.900 array("'clash~text': there is" 'self~names(kinds)'[at] there)')
          L~append("  end")
        end
      end
      else L~append("  use arg" params)
      L~append("  thing = ."one"~new("self~makeArgs(em, lst, "copy")")")
      do f over lst~columns
        if f~initial == "today" then L~append("  if clock \== '' then thing~"em~camel(f~name) "= clock~left(10)")
      end
      if cls~dayOrderUntyped == .true then L~append("  thing~p42_order")
      if lst~compares~items + lst~whenRules~items > 0 then do
        nums = ""
        do j = 1 to lst~owners~items
          nums = nums", "self~numVar(j)
        end
        L~append("  self~compared(thing, .array~of("nums~substr(3)"), .nil)")
      end
      /* dev19: the action on the thing it belongs to; when it refuses, nothing is added */
      /* dev44: all of it is kept, or nothing */
      L~append("  number = 0")
      do slot over self~actSlots(lst~addActs)
        num = "ownerNumber"
        if slot > 1 then num = "ownerNumber"slot
        L~append("  was"slot "=" self~ownVar(slot)"~get("num")~copy")
      end
      L~append("  signal on any name undo")
      do w over lst~addActs
        value = ""
        if w~kind == "number" then value = "," w~value
        if w~kind == "field" then value = ", thing~"em~camel(w~field~name)
        num = "ownerNumber"
        if w~slot > 1 then num = "ownerNumber"w~slot
        L~append("  "self~ownVar(w~slot)"~act("num', "'em~camel(w~act~name)'"'value")  /*" w~text "*/")
      end
      L~append("  number = next")
      L~append("  next = next + 1")
      L~append("  things[number] = thing")
      if closable then L~append("  closedAt[number] = ''")
      if lst~stamp then do
        L~append("  now = clock")
        L~append("  if now == '' then now = .DateTime~new~isoDate~left(19)~translate(' ', 'T')")
        L~append("  stamps[number] = now")
      end
      if lst~owner \== .nil then L~append("  ownerOf[number] = ownerNumber")
      do k = 2 to lst~owners~items
        L~append("  ownerOf"k"[number] = ownerNumber"k)
      end
      L~append("  self~save")
      L~append("  signal off any")
      L~append('  said = "'self~saying(lst, "add")'"')
      do h over lst~tellsAdd
        L~append("  outside~tell('"h~hook"', number, thing)  /*" h~text "*/")
      end
      do a over self~llmAsks(lst)
        if a~byAdd then L~append('  self~askedByItself(number, "'self~askName(em, a)'")')
      end
      L~append("  return number")
      L~append("undo:")
      L~append("  if number \== 0 then do")
      L~append("    things~remove(number)")
      L~append("    next = number")
      L~append("  end")
      do slot over self~actSlots(lst~addActs)
        num = "ownerNumber"
        if slot > 1 then num = "ownerNumber"slot
        L~append("  "self~ownVar(slot)"~putBack("num", was"slot")")
      end
      L~append("  raise propagate")
    end
    if self~has(lst, "change") then do
      L~append("")
      L~append("::method change")
      L~append("  expose things said")
      L~append("  use arg number," params)
      L~append("  old = self~"get"(number)")
      L~append("  thing = ."one"~new("self~makeArgs(em, lst, "old")")")
      do f over lst~columns
        if f~initial \== .nil then L~append("  thing~"em~camel(f~name) "= old~"em~camel(f~name))
      end
      if cls~dayOrderUntyped == .true then L~append("  thing~p42_order")
      /* dev18: a changed value can set off a change by itself */
      if cls~autos~items > 0 then L~append("  thing~settle")
      if self~fitsItself(lst) then do
        nums = ""
        do o over lst~owners
          nums = nums', self~ownerNumber(number, "'o~plural'")'
        end
        L~append("  self~compared(thing, .array~of("nums~substr(3)"), .nil)")
      end
      if self~keptFitting(lst) then do
        L~append("  do holder over self~holders")
        L~append('    if holder~hasMethod("STILLFITS") then holder~stillFits(number, self~plural, thing)')
        L~append("  end")
      end
      L~append("  signal on any name undo")
      L~append("  things[number] = thing")
      L~append("  self~save")
      L~append("  signal off any")
      L~append('  said = "'self~saying(lst, "change")'"')
      L~append("  return")
      L~append("undo:")
      L~append("  things[number] = old")
      L~append("  raise propagate")
    end
    if self~has(lst, "remove") then do
      L~append("")
      L~append("::method remove")
      L~append("  expose things holders plural ownerOf"more)
      L~append("  use arg number")
      L~append("  self~get(number)")
      L~append("  do holder over holders")
      L~append('    if holder~countOf(number, plural) > 0 then raise syntax 93.900 array("the' cls~name '"number "still has" holder~plural)')
      L~append("  end")
      L~append("  ownerOf~remove(number)")
      if closable then do
        L~append("  self~forget(number)")
      end
      do k = 2 to lst~owners~items
        L~append("  ownerOf"k"~remove(number)")
      end
      L~append("  things~remove(number)")
      L~append("  self~save")
    end
    if closable then do
      L~append("")
      L~append("/* the day and the time the" cls~name "was closed; empty while it is open */")
      L~append("::method closed")
      L~append("  expose closedAt")
      L~append("  use arg number")
      L~append("  self~get(number)")
      L~append("  return closedAt[number]")
      L~append("")
      L~append("::method openThing")
      L~append("  use arg number")
      L~append("  thing = self~get(number)")
      L~append('  if self~closed(number) \== "" then raise syntax 93.900 array("the' cls~name '"number "is closed")')
      L~append("  return thing")
      L~append("")
      L~append("::method forget private")
      L~append("  expose closedAt")
      L~append("  use arg number")
      L~append("  closedAt~remove(number)")
      L~append("")
      L~append("/* a closed" cls~name "stays in the list */")
      L~append("::method closeOne")
      more2 = ""
      do k = 2 to nOwn
        more2 = more2 "owners"k "ownerOf"k
      end
      L~append("  expose closedAt holders plural clock said owners ownerOf"more2)
      L~append("  use arg number")
      L~append("  thing = self~openThing(number)")
      L~append("  do holder over holders")
      L~append("    /* a thing that can be neither closed nor removed does not count as open */")
      L~append('    if \holder~hasMethod("closeOne") & \holder~hasMethod("remove") then iterate')
      L~append('    if holder~openCountOf(number, plural) > 0 then raise syntax 93.900 array("the' cls~name '"number "still has open" holder~plural)')
      L~append("  end")
      do slot over self~actSlots(lst~closeActs)
        held = "ownerOf"
        if slot > 1 then held = "ownerOf"slot
        L~append("  was"slot "=" self~ownVar(slot)"~get("held"[number])~copy")
      end
      L~append("  signal on any name undo")
      do w over lst~closeActs
        value = ""
        if w~kind == "number" then value = "," w~value
        if w~kind == "field" then value = ", thing~"em~camel(w~field~name)
        held = "ownerOf"
        if w~slot > 1 then held = "ownerOf"w~slot
        L~append("  "self~ownVar(w~slot)"~act("held"[number], '"em~camel(w~act~name)"'"value")  /*" w~text "*/")
      end
      L~append("  now = clock")
      L~append("  if now == '' then now = .DateTime~new~isoDate~left(19)~translate(' ', 'T')")
      L~append("  closedAt[number] = now")
      L~append("  self~save")
      L~append("  signal off any")
      L~append('  said = "'self~saying(lst, "close")'"')
      L~append("  return")
      L~append("undo:")
      L~append("  closedAt[number] = ''")
      do slot over self~actSlots(lst~closeActs)
        held = "ownerOf"
        if slot > 1 then held = "ownerOf"slot
        L~append("  "self~ownVar(slot)"~putBack("held"[number], was"slot")")
      end
      L~append("  raise propagate")
    end
    if lst~owner \== .nil then do
      L~append("")
      L~append("/* the numbers of every" cls~name "of one" lst~owner~cls~name", in the order of the list */")
      L~append("::method of")
      L~append("  expose ownerOf"more)
      L~append('  use arg ownerNumber, whose = "'lst~owner~plural'"')
      L~append("  select")
      L~append('    when whose == "'lst~owner~plural'" then held = ownerOf')
      do k = 2 to lst~owners~items
        L~append('    when whose == "'lst~owners[k]~plural'" then held = ownerOf'k)
      end
      L~append('    otherwise raise syntax 93.900 array("a' cls~name 'belongs to no" whose)')
      L~append("  end")
      L~append("  out = .array~new")
      L~append("  do number over self~all")
      L~append("    if held[number] = ownerNumber then out~append(number)")
      L~append("  end")
      L~append("  return out")
      L~append("")
      L~append("/* the number of what it belongs to: the screens and scope.cls ask whose it is */")
      L~append("::method ownerNumber")
      L~append("  expose ownerOf"more)
      L~append('  use arg number, whose = "'lst~owner~plural'"')
      L~append("  self~get(number)")
      do k = 2 to lst~owners~items
        L~append('  if whose == "'lst~owners[k]~plural'" then return ownerOf'k'[number]')
      end
      L~append("  return ownerOf[number]")
      L~append("")
      if lst~compares~items + lst~whenRules~items > 0 then self~comparedMethod(em, lst, L)
      if lst~clashes~items > 0 then do
        L~append("/* the number of a" cls~name "of this one in that one" || copies(", open ones only", closable)"; 0 when there is none */")
        L~append("::method atOnce")
        L~append("  use strict arg number, whose, other, others")
        L~append("  do n over self~of(number, whose)")
        if closable then L~append("    if self~closed(n) \== '' then iterate")
        L~append("    if self~ownerNumber(n, others) = other then return n")
        L~append("  end")
        L~append("  return 0")
        L~append("")
      end
      L~append("::method countOf")
      L~append('  use arg ownerNumber, whose = "'lst~owner~plural'"')
      L~append("  return self~of(ownerNumber, whose)~items")
      if self~countsOpen(lst) then do
        L~append("")
        L~append("::method openCountOf")
        L~append('  use arg ownerNumber, whose = "'lst~owner~plural'"')
        if closable then do
          L~append("  n = 0")
          L~append("  do number over self~of(ownerNumber, whose)")
          L~append("    if self~closed(number) == '' then n = n + 1")
          L~append("  end")
          L~append("  return n")
        end
        else L~append("  return self~countOf(ownerNumber, whose)")
      end
    end
    if lst~owner == .nil & lst~whenRules~items > 0 then do
      L~append("")
      self~comparedMethod(em, lst, L)
    end
    /* dev18: a total over the list */
    do tot over lst~totals
      L~append("")
      L~append("/*" tot~text "*/")
      L~append("::method total"em~pascal(tot~field~name))
      L~append("  expose things")
      L~append("  numeric digits 20")
      L~append("  total = 0")
      L~append("  do thing over things~allItems")
      L~append("    total = total + thing~"em~camel(tot~field~name))
      L~append("  end")
      L~append("  return total")
    end
    if lst~tellsDue~items > 0 then do
      L~append("")
      L~append("/* tells the outside, once for each thing and day it was due; the numbers told now */")
      L~append("::method tellOverdue")
      L~append("  expose things toldOn outside")
      L~append("  told = .array~new")
      L~append("  do number over self~all")
      L~append("    if \self~overdue(number) then iterate")
      L~append("    day = self~due(number)")
      L~append("    if toldOn~hasIndex(number) then if toldOn[number] == day then iterate")
      L~append("    toldOn[number] = day")
      L~append("    self~save")
      do h over lst~tellsDue
        L~append("    outside~tell('"h~hook"', number, things[number], day)  /*" h~text "*/")
      end
      L~append("    told~append(number)")
      L~append("  end")
      L~append("  return told")
    end
    /* dev24 */
    do tot over self~ownerAsks(lst)
      L~append("")
      L~append("/*" tot~text "*/")
      L~append("::method total"em~pascal(tot~field~name)"Of")
      L~append("  expose things")
      L~append('  use arg ownerNumber, whose = "'lst~owner~plural'"')
      L~append("  numeric digits 20")
      L~append("  total = 0")
      L~append("  do number over self~of(ownerNumber, whose)")
      L~append("    total = total + things[number]~"em~camel(tot~field~name))
      L~append("  end")
      L~append("  return total")
    end
    by = self~shownBy(lst)
    if by~items > 0 then do
      L~append("")
      L~append("/* the numbers of every" cls~name "where the field has the value */")
      L~append("::method where")
      L~append("  expose things")
      L~append("  use arg field, value")
      L~append("  select")
      do f over by
        L~append("    when field == '"em~snake(f~name)"' then nop")
      end
      L~append("    otherwise raise syntax 93.900 array('the list cannot be shown by' field)")
      L~append("  end")
      L~append("  out = .array~new")
      L~append("  do number over self~all")
      L~append("    select")
      do f over by
        L~append("      when field == '"em~snake(f~name)"' then is = things[number]~"em~camel(f~name))
      end
      L~append("    end")
      L~append("    if is = value then out~append(number)")
      L~append("  end")
      L~append("  return out")
    end
    if lst~finds~items > 0 then do
      L~append("")
      L~append("/* the numbers of every" cls~name "that has the text in its" lst~finds~toString("L", " or its ")" */")
      L~append("::method find")
      L~append("  expose things")
      L~append("  use arg text")
      L~append("  if text == '' then return self~all")
      /* a long whole number is not to be shown with an exponent */
      L~append("  numeric digits 20")
      L~append("  out = .array~new")
      L~append("  do number over self~all")
      L~append("    thing = things[number]")
      test = ""
      sep = ""
      do field over lst~finds
        value = "thing~"em~camel(field)
        places = self~shownPlaces(lst, c, field)
        if places >= 0 then value = value"~format(,"places")"
        else if places == -2 then value = value"~format(,9)~strip('T', '0')~strip('T', '.')"
        test = test || sep || value"~caselessPos(text) > 0"
        sep = " | "
      end
      L~append("    if" test "then out~append(number)")
      L~append("  end")
      L~append("  return out")
    end
    if lst~awayMarks~items > 0 then do
      L~append("")
      L~append("/* what somebody must look at, in words: it hangs on what a" cls~name "belongs to */")
      L~append("::method away")
      L~append("  use strict arg number")
      L~append("  out = .array~new")
      L~append("  self~get(number)")
      if closable then L~append("  if self~closed(number) \== '' then return out")
      do m over lst~awayMarks
        sign = "="
        if m~op == "not" then sign = "\="
        if m~op == "over" then sign = ">"
        if m~op == "under" then sign = "<"
        L~append("  if self~"self~ownVar(m~slot)"~get(self~ownerNumber(number, '"lst~owners[m~slot]~plural"'))~"em~camel(m~field) sign m~value 'then out~append("'m~words'")')
      end
      L~append("  return out")
    end
    if lst~mark \== .nil then do
      sign = "="
      if lst~mark~op == "over" then sign = ">"
      if lst~mark~op == "under" then sign = "<"
      L~append("")
      L~append("/*" lst~mark~text "*/")
      L~append("::method marked")
      L~append("  use arg thing")
      test = ""
      sep = ""
      do m over lst~marks
        sign = "="
        if m~op == "over" then sign = ">"
        if m~op == "under" then sign = "<"
        test = test || sep"thing~"em~camel(m~field) sign m~value
        sep = " | "
      end
      L~append("  return" test)
    end
    if lst~stamp then do
      L~append("")
      L~append("/* the day and the time the" cls~name "was added */")
      L~append("::method added")
      L~append("  expose stamps")
      L~append("  use arg number")
      L~append("  self~get(number)")
      L~append("  return stamps[number]")
    end
    /* dev20: the day a thing is due, worked out from the day it was added */
    if lst~due \== .nil then do
      days = lst~due~days
      if lst~due~how == "field" then days = "self~get(number)~"em~camel(lst~due~field~name)
      L~append("")
      L~append("/*" lst~due~text". The day, as 2027-01-31. */")
      L~append("::method due")
      L~append("  use arg number")
      from = "self~added(number)~left(10)"
      if lst~due~how == "before" | lst~due~how == "after" then from = "self~get(number)~"em~camel(lst~due~field~name)
      if lst~due~how == "before" then days = "-"days
      if self~mayBeNoDay(lst) then L~append("  if" from "== '' then return ''")
      L~append('  day = .DateTime~fromIsoDate('from' || "T00:00:00.000000")~addDays('days')')
      L~append("  return day~isoDate~left(10)")
      L~append("")
      L~append("/* .true from the day after the day the" cls~name "is due, by the clock of the list */")
      L~append("::method overdue")
      L~append("  expose clock")
      L~append("  use arg number")
      if closable then L~append("  if self~closed(number) \== '' then return .false")
      if lst~notDue~items > 0 then do
        L~append("  thing = self~get(number)")
        L~append("  if" self~doneWords(em, lst, "thing") "then return .false")
      end
      L~append("  now = clock")
      L~append("  if now == '' then now = .DateTime~new~isoDate")
      if self~mayBeNoDay(lst) then L~append("  if self~due(number) == '' then return .false")
      L~append("  return now~left(10) >> self~due(number)")
    end
    if lst~actions~items + lst~asks~items > 0 then do
      names = ""
      do act over lst~actions
        names = names em~camel(act~name)~upper
      end
      do a over lst~asks
        names = names em~camel(a~name)~upper
      end
      L~append("")
      L~append("/* an action of the" cls~name "on one" cls~name "of the list; the list keeps what it changed */")
      L~append("::method act")
      more3 = ""
      if self~setsDays(cls) then more3 = " clock"
      if lst~eachActs~items > 0 then L~append("  expose things holders plural"more3)
      else L~append("  expose things"more3)
      L~append("  use arg number, action, ...")
      L~append('  if wordPos(action~upper, "'names~strip'") == 0 then raise syntax 93.900 array("a' cls~name 'has no action" action)')
      do a over lst~asks
        L~append('  if action~upper == "'em~camel(a~name)~upper'" then return self~'self~askName(em, a)"(number)")
      end
      L~append("  thing = self~"get"(number)")
      L~append("  was = thing~copy")
      if self~setsDays(cls) then L~append("  if clock \== '' then thing~p42_clock(clock~left(10))")
      if lst~eachActs~items > 0 then L~append("  touched = .array~new")
      L~append("  signal on any name undo")
      L~append("  thing~sendWith(action, arg(3, 'A'))")
      do w over lst~eachActs
        value = ""
        if w~kind == "number" then value = "," w~value
        if w~kind == "field" then value = ", parts~get(n)~"em~camel(w~field~name)
        L~append("  if action~caselessEquals('"em~camel(w~on~name)"') then do  /*" w~text "*/")
        L~append("    parts = .nil")
        L~append("    do held over holders")
        L~append('      if held~plural == "'w~kid~plural'" then parts = held')
        L~append("    end")
        L~append('    if parts == .nil then raise syntax 93.900 array("the list of' w~kid~plural 'is not open")')
        L~append("    do n over parts~of(number, plural)")
        if w~kid~closable then L~append("      if parts~closed(n) \== '' then iterate")
        L~append("      whole = parts~ownerNumber(n, '"w~owner~plural"')")
        L~append("      touched~append(.array~of(whole, parts~"self~ownVar(w~slot)"~get(whole)~copy, parts~"self~ownVar(w~slot)"))")
        L~append("      parts~"self~ownVar(w~slot)"~act(whole, '"em~camel(w~act~name)"'"value")")
        L~append("    end")
        L~append("  end")
      end
      L~append("  self~save")
      L~append("  return")
      L~append("undo:")
      if lst~eachActs~items > 0 then do
        L~append("  do i = touched~items to 1 by -1")
        L~append("    touched[i][3]~putBack(touched[i][1], touched[i][2])")
        L~append("  end")
      end
      L~append("  things[number] = was")
      L~append("  raise propagate")
    end
    self~askMethods(em, lst, get, L, c)
    self~vatMethodsRexx(em, lst, get, L, c)
    L~append("")
    L~append('::requires "'mod'.cls"')
    if lst~asks~items > 0 then L~append('::requires "known_api.cls"')
    out~append(em~file(dir || mod"_list.cls", L))
    if (c~llm \== .nil | c~apis~items > 0) & \apisDone then do
      apisDone = .true
      words = .directory~new
      words["HEADER"] = em~header
      words["PACKAGE"] = cls~package
      codes = .array~new
      do a over c~apis
        codes~append('  codes["'a["code"]'"] = "'a["method"] a["path"]'"     -- 'a["what"])
      end
      words["CODES"] = codes
      out~append(em~file(dir"known_api.cls", .P42SignIn~text("known_api_cls", .false, words)))
      out~append(em~file(dir"test_known_api.rex", P42Stood(.P42SignIn~text("test_known_api_rex", .false, words), "rexx")))
      em~addRun(dir, "rexx test_known_api.rex")
    end

    T = .array~new
    T~append("/* Test of the list of" lst~plural":" em~header "*/")
    T~append("checks = 0")
    mark0 = T~items
    lead = ""
    ownNums = ""
    k = 0
    do o over lst~owners
      k = k + 1
      v = self~ownVar(k)
      T~append(v "= ."em~pascal(o~cls~name)"List~new("self~memoryOwners(em, o)"'')")
      T~append(self~ownNum(k) "=" v"~add("self~memoryNums(o, v) || self~row(o, o~rows[1])")")
      /* the test puts each value that a rule of a new thing reads */
      do name over lst~ownerSets[k]~allIndexes~sort
        T~append(v"~get("self~ownNum(k)")~"em~camel(name) "=" lst~ownerSets[k][name])
      end
      if lst~fresh~hasItem(k) then T~append("made"k "= .array~new")
      lead = lead || v", "
      ownNums = ownNums || self~ownUse(lst, k)", "
    end
    from = T~items + 1
    if lst~kept then do
      T~append('path = "test_'fileName'"')
      T~append("call SysFileDelete path")
      T~append("store = ."listName"~new("lead"path)")
    end
    else T~append("store = ."listName"~new("lead~strip~strip("T", ",")")")
    T~append('call check store~count == 0, "a new list is empty"')
    do tot over lst~totals
      T~append('call check store~total'em~pascal(tot~field~name)' = 0, "the total of the' tot~field~name 'of an empty list is 0"')
    end
    f1 = self~firstGiven(lst)
    a1 = em~camel(f1~name)
    if self~has(lst, "add") then do
      do n = 1 to 3
        T~append("n"n "= store~add("self~row(lst, lst~rows[n])")")
      end
      T~append('call check store~count == 3, "three' lst~plural 'were added"')
      do tot over lst~totals
        if \tot~given then iterate
        at = 0
        k = 0
        do g over lst~given
          k = k + 1
          if g == tot~field then at = k
        end
        T~append('call check store~total'em~pascal(tot~field~name) '= ('lst~rows[1][at] "+" lst~rows[2][at] "+" lst~rows[3][at]'), "the total of the' tot~field~name 'is the sum of the three"')
      end
      /* dev24 */
      do sw over lst~shows~union(self~asArray(lst~only))
        T~append("found = 0")
        T~append("do n over store~all")
        T~append("  if store~get(n)~"em~camel(sw~field~name) "=" sw~value "then found = found + 1")
        T~append("end")
        T~append("call check store~where('"em~snake(sw~field~name)"'," sw~value")~items == found, " || '"the list shows the' lst~plural 'where the' sw~field~name 'is' sw~word'"')
      end
      /* dev19: the action that an add does on the other thing */
      do w over lst~addActs
        v = self~ownVar(w~slot)
        do name over w~expect~allIndexes~sort
          T~append("call check" v"~get(made"w~slot"[1])~"em~camel(name) "=" w~expect[name]"," '"to add a' cls~name "did '"w~act~name"' on its" w~owner~cls~name": the" name "is" w~expect[name]'"')
        end
        if w~twice then do
          nums = ""
          do j = 1 to lst~owners~items
            if j == w~slot then nums = nums"made"j"[1], "
            else nums = nums || self~ownUse(lst, j)", "
          end
          T~append('call check refused(store, "@ADD@",' nums || self~row(lst, lst~rows[1])"), ""'"w~act~name"' refuses a second time, so a second" cls~name "of the same" w~owner~cls~name 'is refused"')
          T~append('call check store~count == 3, "and it is not in the list"')
        end
      end
      T~append('call check n1 < n2 & n2 < n3, "each' cls~name 'has a number of its own"')
      T~append('shown = store~all~toString("L", " ")')
      select
        when lst~order == "newest" then T~append('call check shown == n3 n2 n1, "the newest' cls~name 'comes first"')
        when lst~order == "oldest" then T~append('call check shown == n1 n2 n3, "the oldest' cls~name 'comes first"')
        otherwise do
          fo = em~camel(lst~orderField)
          less = ">"
          do f over lst~columns
            if f~name == lst~orderField & f~type == "text" then less = ">>"
          end
          T~append("ordered = .true")
          T~append("numbers = store~all")
          T~append("do i = 2 to numbers~items")
          T~append("  if store~get(numbers[i - 1])~"fo less "store~get(numbers[i])~"fo "then ordered = .false")
          T~append("end")
          T~append('call check ordered, "the list is in the order of the' lst~orderField'"')
        end
      end
      i = 0
      do f over lst~given
        i = i + 1
        T~append("call check store~get(n2)~"em~camel(f~name) "==" self~lit(f, lst~rows[2][i])', "the' f~name 'that was added is read back"')
      end
      do one over lst~copied
        v = self~ownVar(one~slot)
        mine = em~camel(one~field~name)
        theirs = em~camel(one~from~name)
        list = "nO"
        if one~slot > 1 then list = "nO"one~slot
        if lst~fresh~hasItem(one~slot) then list = "made"one~slot"[1]"
        T~append("held = store~get(n1)~"mine)
        T~append("call check held ==" v"~get("list")~"theirs", 'the" one~field~name "is that of its" one~owner~cls~name"'")
        T~append(v"~get("list")~"theirs "=" self~lit(one~from, self~otherValue(one~owner, one~from)))
        T~append("call check store~get(n1)~"mine "== held &" v"~get("list")~"theirs "\== held, 'it stays when the" one~owner~cls~name "gets another" one~from~name"'")
        T~append(v"~get("list")~"theirs "= held")
      end
      do f over lst~columns
        if f~initial \== .nil then T~append("call check store~get(n1)~"em~camel(f~name) "=" self~startText(f, ".DateTime~new~isoDate~left(10)")', "a new' cls~name 'starts with a' f~name 'of' f~initial'"')
      end
      if lst~bad \== .nil then do
        T~append('call check refused(store, "add",' self~row(lst, lst~bad)'), "refused:' lst~badText'"')
        T~append('call check store~count == 3, "a refused' cls~name 'is not in the list"')
      end
      do try over lst~dayTries
        word = "refused"
        if try[2] then word = "\refused"
        T~append("call check" word"(."em~pascal(cls~name)', "new",' self~row(lst, try[1])'), "'try[3]'"')
      end
      do try over self~emptyTries(lst)
        T~append("call check refused(."em~pascal(cls~name)"~new("self~row(lst, try[1])'), "'em~camel(try[2]~name)'"), "refused:' try[3]'"')
      end
      do f over lst~given
        if f~type == "text" then do
          if f~minLen > 0 then do
            row = lst~rows[1]~copy
            k = 0
            do g over lst~given
              k = k + 1
              if g == f then row[k] = "  "
            end
            T~append('call check refused(store, "add",' self~row(lst, row)'), "refused: a' f~name 'of blanks only"')
          end
        end
      end
      if self~has(lst, "change") then do
        T~append("store~change(n2," self~row(lst, lst~rows[4])")")
        i = 0
        do f over lst~given
          i = i + 1
          T~append("call check store~get(n2)~"em~camel(f~name) "==" self~lit(f, lst~rows[4][i])', "the' f~name 'was changed"')
        end
        T~append("call check store~get(n1)~"a1 "==" self~lit(f1, lst~rows[1][1])', "the other' lst~plural 'were not changed"')
        if lst~bad \== .nil then do
          T~append('call check refused(store, "change", n2,' self~row(lst, lst~bad)'), "a change is refused:' lst~badText'"')
          T~append("call check store~get(n2)~"a1 "==" self~lit(f1, lst~rows[4][1])', "a refused change changes nothing"')
        end
        T~append('call check refused(store, "change", n3 + 50,' self~row(lst, lst~rows[4])'), "a' cls~name 'that is not there cannot be changed"')
        T~append('call check store~count == 3, "a change adds nothing"')
      end
      if self~has(lst, "remove") then do
        T~append("store~remove(n1)")
        T~append('call check store~count == 2, "one' cls~name 'was removed"')
        T~append('call check refused(store, "get", n1), "the removed' cls~name 'is gone"')
        T~append('call check refused(store, "remove", n1), "it cannot be removed twice"')
        T~append('call check store~all~hasItem(n3), "the others stay"')
      end
      do field over lst~finds
        k = 0
        at = 0
        do g over lst~given
          k = k + 1
          if g~name == field then at = k
        end
        if at == 0 then iterate
        T~append('call check store~find("'self~partOf(lst~rows[3][at])'")~hasItem(n3), "a' cls~name 'is found by a part of its' field'"')
        T~append('call check store~find("no such text anywhere")~items == 0, "nothing is found when no' cls~name 'has the text"')
      end
      if lst~mark \== .nil then do
        edge = lst~mark~value
        yes = edge
        if lst~mark~op == "over" then yes = edge + 1
        if lst~mark~op == "under" then yes = edge - 1
        no = edge
        if lst~mark~op == "is" then no = edge + 1
        T~append("thing = store~get(n3)~copy")
        T~append("thing~"em~camel(lst~mark~field) "=" yes)
        T~append('call check store~marked(thing), "marked: the' lst~mark~field 'is' yes'"')
        T~append("thing~"em~camel(lst~mark~field) "=" no)
        T~append('call check \store~marked(thing), "not marked: the' lst~mark~field 'is' no'"')
      end
      k = 0
      do o over lst~owners
        k = k + 1
        nums = ""
        do j = 1 to lst~owners~items
          if j == k then nums = nums || self~ownNum(j) "+ 50, "
          else nums = nums || self~ownUse(lst, j)", "
        end
        whose = ""
        if k > 1 then whose = ', "'o~plural'"'
        T~append('call check refused(store, "@ADD@",' nums || self~row(lst, lst~rows[1])'), "a' cls~name 'cannot belong to a' o~cls~name 'that is not there"')
        if lst~fresh~hasItem(k) then do
          T~append("found = 0")
          T~append("do n over made"k)
          T~append('  found = found + store~countOf(n' || whose')')
          T~append("end")
          T~append('call check found == store~count, "every' cls~name 'is found by the number of its' o~cls~name'"')
          if self~has(o, "remove") then T~append('call check refused('self~ownVar(k)', "remove", made'k'[3]), "a' o~cls~name 'that still has' lst~plural 'cannot be removed"')
        end
        else do
          T~append('call check store~countOf('self~ownNum(k) || whose') == store~count, "every' cls~name 'of the' o~cls~name 'is found by its number"')
          if self~has(o, "remove") then T~append('call check store~count == 0 | refused('self~ownVar(k)', "remove",' self~ownNum(k)'), "a' o~cls~name 'that still has' lst~plural 'cannot be removed"')
        end
      end
      do j = 1 to lst~owners~items
        o = lst~owners[j]
        do tot over o~ownerTotals
          if tot~kid~cls~name \== cls~name then iterate
          whose = ""
          if j > 1 then whose = ', "'o~plural'"'
          if lst~fresh~hasItem(j) then T~append("p42These = made"j)
          else T~append("p42These = .array~of("self~ownNum(j)")")
          T~append("found = 0")
          T~append("do n over p42These")
          T~append("  found = found + store~total"em~pascal(tot~field~name)"Of(n"whose")")
          T~append("end")
          T~append("every = 0")
          T~append("do n over store~all")
          T~append("  every = every + store~get(n)~"em~camel(tot~field~name))
          T~append("end")
          T~append('call check found = every, "the totals of the' o~plural 'add up to the total of them all"')
        end
      end
      if lst~owners~items > 1 then T~append('call check refused(store, "countOf", nO, "no such list"), "a' cls~name 'belongs to no list of that name"')
      /* dev18: what the other thing must be like before a new thing is added */
      do r over lst~newRules
        if r~breaks == .nil then iterate
        v = self~ownVar(r~slot)
        nums = ""
        do j = 1 to lst~owners~items
          if j == r~slot then nums = nums"nB, "
          else nums = nums || self~ownUse(lst, j)", "
        end
        T~append("nB =" v"~add("self~memoryNums(r~owner, v) || self~row(r~owner, r~owner~rows[1])")")
        do name over lst~ownerSets[r~slot]~allIndexes~sort
          T~append(v"~get(nB)~"em~camel(name) "=" lst~ownerSets[r~slot][name])
        end
        T~append("was = store~count")
        T~append('nOk = store~@ADD@('nums || self~row(lst, lst~rows[1])')')
        T~append('call check store~count == was + 1, "added: the' r~field 'of the' r~owner~cls~name 'is' lst~ownerSets[r~slot][r~field]'"')
        if r~partner \== .nil & lst~stillFits then if self~has(r~owner, "change") & self~isGiven(r~owner, r~field) then do
          T~append("call check refused("v', "change", nB,' self~row(r~owner, self~rowWith(r~owner, lst~ownerSets[r~slot], r~field, r~breaks))'), "refused: a change of a' r~owner~cls~name 'that breaks this for a' cls~name 'that is there"')
          T~append(v"~change(nB," self~row(r~owner, self~rowWith(r~owner, lst~ownerSets[r~slot], "", 0))")")
        end
        if r~partner = 0 then if r~mine \== .nil & self~has(lst, "change") & self~isGiven(lst, r~partnerField) then T~append('call check refused(store, "change", nOk,' self~row(lst, self~rowWith(lst, .directory~new, r~partnerField, r~mine))'), "refused, a change too:' r~text'"')
        if r~partner \== .nil & lst~stillFits & lst~closable then if self~has(r~owner, "change") & self~isGiven(r~owner, r~field) then do
          T~append("store~closeOne(nOk)")
          T~append(v"~change(nB," self~row(r~owner, self~rowWith(r~owner, lst~ownerSets[r~slot], r~field, r~breaks))")")
          T~append('call check' v'~get(nB)~'em~camel(r~field) '=' r~breaks', "a closed' cls~name 'does not hold back a change of its' r~owner~cls~name'"')
        end
        T~append(v"~get(nB)~"em~camel(r~field) "=" r~breaks)
        T~append('call check refused(store, "@ADD@",' nums || self~row(lst, lst~rows[1])'), "refused:' r~text'"')
        T~append('call check store~count == was + 1, "a refused' cls~name 'is not in the list"')
      end
      T~appendAll(self~clashSteps(lst, "oorexx"))
      T~appendAll(self~awaySteps(em, lst, "oorexx"))
      T~appendAll(self~whenSteps(em, lst, "oorexx"))
      if lst~stamp then do
        T~append('store~clock = "2027-01-02 03:04:05"')
        T~append("nS = store~add("self~row(lst, lst~rows[1])")")
        T~append('call check store~added(nS) == "2027-01-02 03:04:05", "the day and the time it was added are remembered"')
        if lst~due \== .nil then do
          d = lst~due
          T~append('call check store~due(nS) == "'d~dueOn[1]'", "added on' d~addedOn[1]', due' d~sample 'days after:' d~dueOn[1]'"')
          T~append('store~clock = "'d~dueOn[1] '23:59:59"')
          T~append('call check \store~overdue(nS), "on the day it is due a' cls~name 'is not overdue"')
          T~append('store~clock = "'d~after '00:00:00"')
          T~append('call check store~overdue(nS), "the day after, it is overdue"')
          do nd over lst~notDue
            held = em~camel(nd~field)
            T~append("before = store~get(nS)~"held)
            T~append("store~get(nS)~"held "=" nd~value)
            T~append('call check \store~overdue(nS), "a' cls~name 'is not overdue when the' nd~field 'is' nd~word'"')
            T~append("store~get(nS)~"held "= before")
          end
          T~append('store~clock = "'d~addedOn[2] '23:59:59"')
          T~append("nY = store~add("self~row(lst, lst~rows[1])")")
          T~append('call check store~due(nY) == "'d~dueOn[2]'", "added on the last day of a year, due' d~sample 'days after:' d~dueOn[2]'"')
          T~append('call check refused(store, "due", nY + 50), "a' cls~name 'that is not there has no day it is due"')
          T~append('store~clock = "2027-01-02 03:04:05"')
        end
        if self~has(lst, "change") then do
          T~append('store~clock = "2028-01-01 00:00:00"')
          T~append("store~change(nS," self~row(lst, lst~rows[2])")")
          T~append('call check store~added(nS) == "2027-01-02 03:04:05", "a change leaves the day it was added"')
        end
        T~append('store~clock = ""')
        T~append("nN = store~add("self~row(lst, lst~rows[1])")")
        T~append('call check store~added(nN)~length == 19 & store~added(nN)~left(2) == "20", "with no clock given, the day and time come from the machine"')
      end
      if lst~says~hasIndex("add") then do
        T~append("nT = store~add("self~row(lst, lst~rows[1])")")
        T~append('call check store~said~abbrev("'lst~says["add"]'"), "after an add the list says:' lst~says["add"]'"')
      end
      do act over lst~actions
        if act~args~items \== 1 then iterate
        T~append("nA = store~add("self~row(lst, lst~rows[1])")")
        held = ""
        now = ""
        /* dev28: every value: an action can change one that is given */
        do f over lst~columns
          held = held "store~get(nA)~"em~camel(f~name)
          now = held
        end
        T~append("held =" held~strip)
        T~append('was = refused(store, "act", nA, "'em~camel(act~name)'", 1)')
        T~append("now =" held~strip)
        T~append('call check was == (now == held), "'act~name': the list keeps what the action changed, and nothing when it is refused"')
        T~append('call check refused(store, "act", nA + 50, "'em~camel(act~name)'", 1), "'act~name' on a' cls~name 'that is not there is refused"')
      end
      if lst~actions~items > 0 then T~append('call check refused(store, "act", 1, "nosuchaction"), "an action the' cls~name 'does not have is refused"')
      if self~countsOpen(lst) & (lst~closable | nOwn > 0) then self~closeSteps(em, lst, T)
      /* dev25 */
      if self~hooksOf(lst)~items > 0 then do
        nums = ""
        do j = 1 to lst~owners~items
          nums = nums || self~ownUse(lst, j)", "
        end
        row1 = self~row(lst, lst~rows[1])
        later = 'store~clock = "9999-12-31 00:00:00"'
        now = 'store~clock = "2027-03-04 05:06:07"'
        if lst~stamp then T~append(now)
        if lst~tellsAdd~items > 0 then do
          T~append("nT = store~@ADD@("nums || row1")")
          do h over lst~tellsAdd
            T~append('call check store~outside~record~hasItem("'h~hook':"nT), "after an add the outside is told' h~hook'"')
          end
        end
        if lst~tellsDue~items > 0 then do
          T~append("nW = store~@ADD@("nums || row1")")
          if lst~due~how == "before" | lst~due~how == "after" then if lst~due~field~initial == .nil then T~append('store~clock = "'lst~due~dueOn[1] '12:00:00"')
          T~append('call check \store~tellOverdue~hasItem(nW), "a' cls~name 'that is not overdue is not told"')
          T~append(later)
          T~append('call check store~tellOverdue~hasItem(nW), "an overdue' cls~name 'is told"')
          do h over lst~tellsDue
            T~append('call check store~outside~record~hasItem("'h~hook':"nW), "the outside is told' h~hook'"')
          end
          T~append('call check \store~tellOverdue~hasItem(nW), "an overdue' cls~name 'is told once"')
          if lst~closable then do
            T~append(now)
            T~append("nX = store~@ADD@("nums || row1")")
            T~append("store~closeOne(nX)")
            T~append(later)
            T~append('call check \store~tellOverdue~hasItem(nX), "a closed' cls~name 'is never told"')
          end
        end
        do h over self~hooksOf(lst)
          T~append("store~outside~on('"h"', .Routine~new('broke', .array~of(" || '"' || "raise syntax 93.900 array('it did not work')" || '"' || ")))")
          if lst~stamp then T~append(now)
          T~append("nF = store~@ADD@("nums || row1")")
          if lst~tellsDue~items > 0 then do
            T~append(later)
            T~append("x = store~tellOverdue")
          end
          T~append("kept = .nil")
          T~append("do f over store~outside~failed")
          T~append("  if f~hook == '"h"' & f~number == nF then kept = f")
          T~append("end")
          T~append('call check store~all~hasItem(nF) & kept \== .nil, "when the routine of' h 'fails, the' cls~name 'stays and the failure is recorded"')
          if self~dueHook(lst, h) then do
            T~append('call check kept~due == store~due(nF) & kept~reason~pos("it did not work") > 0, "the list of failed calls gives hook, number, due day and reason"')
            T~append("calls = store~outside~record~items")
            T~append('call check \store~tellOverdue~hasItem(nF) & store~outside~record~items == calls, "the next sweep does not call' h 'again"')
          end
        end
        if lst~stamp then T~append(now)
      end
      self~eachSteps(em, c, lst, T)
      self~vatSteps(em, c, lst, T)
      self~askStepsRexx(em, lst, T, c)
      if lst~kept then do
        if f1~type == "text" & f1~isDate \== .true then do
          T~append("/* a text with a tab, a line end and the mark in it comes back as it was */")
          T~append('odd = "a" || d2c(9) || "b\c" || d2c(10) || "d"')
          rowOdd = ""
          sep = ""
          k = 0
          do f over lst~given
            k = k + 1
            if k == 1 then rowOdd = "odd"
            else rowOdd = rowOdd", "self~lit(f, lst~rows[1][k])
          end
          if f1~maxLen >= 7 then T~append("nOdd = store~add("rowOdd")")
        end
        held = "store~get(number)~"a1
        if closable then held = held '|| "/" || store~closed(number)'
        T~append('before = ""')
        T~append("do number over store~all")
        T~append('  before = before number || ":" ||' held)
        T~append("end")
        T~append("store = ."listName"~new("lead"path)")
        T~append('after = ""')
        T~append("do number over store~all")
        T~append('  after = after number || ":" ||' held)
        T~append("end")
        T~append('call check after == before, "the list is kept: it is read back from the file as it was"')
        T~append("n4 = store~add("self~row(lst, lst~rows[1])")")
        T~append('call check n4 > n3, "a number is not used twice, also after the program stopped"')
        T~append("call SysFileDelete path")
      end
    end
    do k = from to T~items
      if lst~owner \== .nil then T[k] = T[k]~changestr("store~add(", "store~add("ownNums)~changestr('refused(store, "add",', 'refused(store, "add",' ownNums~strip)
      T[k] = T[k]~changestr("@ADD@", "add")
    end
    T~append('say "PASS oorexx list:" checks "checks"')
    T~append("exit 0")
    T~append("")
    T~append("check: procedure expose checks")
    T~append("  use arg ok, what")
    T~append("  if \ok then do")
    T~append('    say "FAIL" what')
    T~append("    exit 1")
    T~append("  end")
    T~append("  checks = checks + 1")
    T~append("  return")
    k = 0
    do o over lst~owners
      k = k + 1
      if \lst~fresh~hasItem(k) then iterate
      v = self~ownVar(k)
      T~append("")
      T~append("/* a new" o~cls~name "for each" cls~name "of the test: to add a" cls~name "does an action on it */")
      T~append("own"k": procedure expose" v "made"k)
      T~append("  number =" v"~add("self~memoryNums(o, v) || self~row(o, o~rows[1])")")
      do name over lst~ownerSets[k]~allIndexes~sort
        T~append("  "v"~get(number)~"em~camel(name) "=" lst~ownerSets[k][name])
      end
      T~append("  made"k"~append(number)")
      T~append("  return number")
    end
    T~append("")
    T~append("/* .true when the list refused the message */")
    T~append("::routine refused")
    T~append("  use arg store, message, ...")
    T~append("  signal on syntax")
    T~append("  store~sendWith(message, arg(3, 'A'))")
    T~append("  return .false")
    T~append("syntax:")
    T~append('  if condition("O")~code == 93.900 then return .true')
    T~append('  say "unexpected condition" rc "at line" sigl":" condition("C") condition("D")')
    T~append("  return .false")
    T~append("")
    self~askStandIn(em, lst, T)
    self~vatStandIn(lst, T)
    T~append("")
    T~append('::requires "'mod'_list.cls"')
    if self~llmAsks(lst)~items > 0 then T~append('::requires "known_api.cls"')
    seenReq = .array~new
    todo = .queue~new
    do o over lst~owners
      todo~queue(o)
    end
    do while todo~items > 0
      o = todo~pull
      if seenReq~hasItem(o) then iterate
      seenReq~append(o)
      T~append('::requires "'em~module(o~cls~name)'_list.cls"')
      do oo over o~owners
        todo~queue(oo)
      end
    end
    out~append(em~file(dir"test_"mod"_list.rex", P42Stood(T, "rexx")))
    em~addRun(dir, "rexx test_"mod"_list.rex")
    if lst == c~lists[c~lists~items] then do
      self~scopeFile(c, em, out)
      self~screens(c, em, out)
      if c~views~items > 0 then do
        words = .directory~new
        words["HEADER"] = em~header
        words["PACKAGE"] = c~lists[1]~cls~package
        dir = ""
        if words["PACKAGE"] \== "" then dir = words["PACKAGE"]"/"
        .P42ViewRexx~new~emit(self, c, em, out, dir, words)
        em~notes~append("the views have no ooDialog screen yet: views.cls answers them, and the pages of python3 show them.")
      end
    end
  end

/* --------------------------------------------------------------------- rpg3 */
/* Records: a physical file with a key for the things, one more with a single
   record for the next number and the count, a display file, and an RPG III
   program that works on one record at a time (WRITE, CHAIN, UPDAT, DELET,
   SETGT, READ).  Run as it stands on AlchemyOS4. */

/* dev48: who may see and do what, for ooRexx.  The same rules and the same
   questions in the test as in python3. */
::method scopeFile
  use arg c, em, out
  if c~guard == .nil then return
  pack = c~lists[1]~cls~package
  do lst over c~lists
    if lst~cls~package \== pack then return
  end
  dir = ""
  if pack \== "" then dir = pack"/"
  g = c~guard
  words = .directory~new
  words["HEADER"] = em~header
  words["PACKAGE"] = pack
  words["EXAMPLE"] = "customer"
  if g~people~items > 0 then words["EXAMPLE"] = g~people[1]~role
  L = .array~new
  L~append('  all["roles"] =' self~names(g~roles))
  people = .array~new
  do who over g~people
    people~append(who~role)
  end
  L~append('  all["people"] =' self~names(people))
  do lst over c~lists
    L~append("")
    L~append("  rule = .directory~new")
    L~append('  lists["'lst~plural'"] = rule')
    L~append('  rule["one"] = "'lst~cls~name'"')
    L~append('  rule["owners"] =' lst~owners~items)
    L~append('  rule["only"] = .directory~new')
    do op over lst~guardOnly~allIndexes~sort
      L~append('  rule["only"]["'em~camel(op)~lower'"] =' self~names(lst~guardOnly[op]))
    end
    typed = .array~new
    do f over lst~given
      typed~append(em~camel(f~name))
    end
    L~append('  rule["given"] =' self~names(typed))
    L~append('  rule["values"] = .directory~new')
    do who over g~people
      if \lst~guardValues~hasIndex(who~role) then iterate
      free = .array~new
      do name over lst~guardValues[who~role]
        free~append(em~camel(name))
      end
      L~append('  rule["values"]["'who~role'"] =' self~names(free))
    end
    L~append('  rule["may"] = .directory~new')
    L~append('  rule["when"] = .directory~new')
    L~append('  rule["whose"] = .directory~new')
    do who over g~people
      r = who~role
      if lst~guardMay~hasIndex(r) then do
        ops = .array~new
        do op over lst~guardMay[r]
          ops~append(em~camel(op)~lower)
        end
        L~append('  rule["may"]["'r'"] =' self~names(ops))
      end
      if lst~guardWhen~hasIndex(r) then do
        pairs = ""
        do w over lst~guardWhen[r]
          pairs = pairs || ', .array~of("'em~camel(w[1]~name)'",' w[2]')'
        end
        L~append('  rule["when"]["'r'"] = .array~of('pairs~substr(3)')')
      end
      if lst~guardWhose~hasIndex(r) then do
        tie = lst~guardWhose[r]
        L~append('  rule["whose"]["'r'"] = .array~of("'tie[1]'",' tie[2]')')
      end
    end
  end
  L~append("")
  L~append("  all[""listOf""] = .directory~new")
  L~append("  all[""signUp""] = .directory~new       -- role -> the place of the value that is the name")
  do who over g~people
    L~append('  all["listOf"]["'who~role'"] = "'who~list~plural'"')
    if who~signUp then L~append('  all["signUp"]["'who~role'"] =' who~list~given~index(who~field))
  end
  words["TABLES"] = L
  out~append(em~file(dir"scope.cls", .P42SignIn~text("scope_cls", .true, words)))

  order = self~ownersFirst(c)
  M = .array~new
  requires = .array~new
  do lst over order
    requires~append('::requires "'em~module(lst~cls~name)'_list.cls"')
    given = ""
    do o over lst~owners
      given = given'lists["'o~plural'"], '
    end
    M~append('lists["'lst~plural'"] = .'em~pascal(lst~cls~name)"List~new("given"'')")
    M~append('made["'lst~plural'"] = .array~new')
    M~append("do n = 1 to 2")
    nums = ""
    k = 0
    do o over lst~owners
      k = k + 1
      nums = nums || self~madeOf(lst, k, 'made["'o~plural'"][n]', "oorexx")", "
      do name over lst~ownerSets[k]~allIndexes~sort
        M~append('  lists["'o~plural'"]~get(made["'o~plural'"][n])~'em~camel(name) "=" lst~ownerSets[k][name])
      end
    end
    M~append('  made["'lst~plural'"]~append(lists["'lst~plural'"]~add('nums || self~row(lst, lst~rows[1])"))")
    M~append("end")
  end
  words["MADE"] = M
  words["REQUIRES"] = requires
  words["RULES"] = self~scopeChecks(c, em, order)
  out~append(em~file(dir"test_scope.rex", P42Stood(.P42SignIn~text("test_scope_rex", .true, words), "rexx")))
  em~addRun(dir, "rexx test_scope.rex")

/* dev50: the app with ooDialog screens */
::method screens
  use arg c, em, out
  pages = 0
  do lst over c~lists
    if lst~cls~package \== c~lists[1]~cls~package then return
    if lst~shown then pages = pages + 1
  end
  if pages == 0 then return
  pack = c~lists[1]~cls~package
  dir = ""
  brand = c~lists[1]~plural
  if pack \== "" then do
    dir = pack"/"
    brand = pack
  end
  signed = (c~guard \== .nil)
  words = .directory~new
  words["HEADER"] = em~header
  words["PACKAGE"] = pack
  words["BRAND"] = brand~left(1)~upper || brand~substr(2)
  words["EXAMPLE"] = "person"
  if signed then if c~guard~people~items > 0 then words["EXAMPLE"] = c~guard~people[1]~role
  order = self~ownersFirst(c)
  L = .array~new
  L~append("/* Package" pack": what the screens show of each list." em~header)
  L~append("   screen_model.cls works out the rest, screens.cls draws it. */")
  L~append("")
  L~append("/* every list, opened with the lists that its things belong to */")
  L~append("::routine appLists public")
  L~append("  use strict arg folder")
  L~append("  lists = .directory~new")
  requires = .array~new
  do lst over order
    given = ""
    do o over lst~owners
      given = given'lists["'o~plural'"], '
    end
    place = 'folder"/'em~snake(lst~plural)'.txt"'
    if \lst~kept then place = '""'
    L~append('  lists["'lst~plural'"] = .'em~pascal(lst~cls~name)"List~new("given || place")")
    requires~append('::requires "'em~module(lst~cls~name)'_list.cls"')
  end
  L~append("  return lists")
  L~append("")
  L~append("::routine appPages public")
  L~append("  pages = .array~new")
  /* what has no page of its own stands last, so that the menu can leave it out */
  do lst over c~lists
    if lst~shown & lst~inside == .nil then self~screenPage(c, em, lst, L)
  end
  do lst over c~lists
    if \lst~shown | lst~inside == .nil then iterate
    self~screenPage(c, em, lst, L)
    L~append("  p~inside = .true")
    if lst~ops~hasItem("remove") | lst~ops~hasItem("change") then em~notes~append("ooRexx: the" lst~plural "are seen in their" lst~inside~cls~name "and added there; they cannot be changed or removed on the screen yet.")
  end
  L~append("  return pages")
  L~append("")
  L~append('::requires "screen_model.cls"')
  L~appendAll(requires)
  out~append(em~file(dir"pages.cls", L))
  do name over .array~of("screen_model.cls", "screens.cls", "app.cls", "app.rex", "LAYOUT_OODIALOG.md")
    out~append(em~file(dir || name, .P42SignIn~text(name~translate("_", "."), signed, words)))
  end
  if signed then do
    out~append(em~file(dir"signin.cls", .P42SignIn~text("signin_cls", .true, words)))
    out~append(em~file(dir"accounts.rex", .P42SignIn~text("accounts_rex", .true, words)))
  end
  words["MADE"] = self~rexxMade(em, order)
  /* before an add: what it belongs to must be as the rules want it */
  P = .array~new
  do lst over order
    if lst~owners~items == 0 then iterate
    P~append('  if plural == "'lst~plural'" then do')
    k = 0
    do o over lst~owners
      k = k + 1
      if lst~fresh~hasItem(k) then P~append('    chosen["'o~plural'"] = 'self~rexxNew(o, "1"))
      else P~append('    chosen["'o~plural'"] = made["'o~plural'"][1]')
      do name over lst~ownerSets[k]~allIndexes~sort
        P~append('    lists["'o~plural'"]~get(chosen["'o~plural'"])~'em~camel(name) "=" lst~ownerSets[k][name])
      end
    end
    P~append("  end")
  end
  words["PREPARE"] = P
  U = .array~new
  if signed then do who over c~guard~people
    if \who~signUp then iterate
    lst = who~list
    given = self~row(lst, lst~rows[2])
    U~append('  again~directory = .nil')
    U~append('  was = lists["'lst~plural'"]~count')
    U~append('  call check refused(again, "signUp", .array~of("'who~role'", .array~of('given'), "short"), "from 12 to") & lists["'lst~plural'"]~count == was, "a sign up that is refused leaves no' who~role'"')
    U~append('  name = again~signUp("'who~role'", .array~of('given'), good)')
    U~append('  person = again~logOn(name, good)')
    U~append('  call check person \== .nil & lists["'lst~plural'"]~count == was + 1, "a' who~role 'signs up"')
    U~append('  call check person~role == "'who~role'" & lists["'lst~plural'"]~get(person~number) \== .nil, "and is the new' who~role'"')
    U~append('  call check refused(again, "signUp", .array~of("'who~role'", .array~of('given'), good), "already") & lists["'lst~plural'"]~count == was + 1, "the same' who~field~name 'twice is refused, and no' who~role 'is left"')
    if lst~closable then do
      U~append('  lists["'lst~plural'"]~closeOne(person~number)')
      U~append('  call check again~logOn(name, good) == .nil, "a closed' who~role 'cannot log on"')
    end
  end
  words["SIGNUP"] = U
  out~append(em~file(dir"test_screens.rex", P42Stood(.P42SignIn~text("test_screens_rex", signed, words), "rexx")))
  em~addRun(dir, "rexx test_screens.rex")
  /* a phone opens this as one file: see tools/rxa.rex of oorexx_android */
  X = .array~new
  X~append("Rxa-Version: 1")
  X~append("Name:" em~snake(brand))
  X~append("Version: 1")
  X~append("Main: app.rex")
  X~append("Needs: ooDialog")
  X~append("Description:" brand", derived from Plan42 statements")
  out~append(em~file(dir"RXA-INF/MANIFEST", X))

/* one more thing of a list, which belongs to what was made first or second */
::method rexxNew
  use arg lst, n
  nums = ""
  do o over lst~owners
    nums = nums'made["'o~plural'"]['n'], '
  end
  return 'lists["'lst~plural'"]~add('nums || self~row(lst, lst~rows[1])")"

/* two of everything, for a test.  To add a thing can do an action on what it
   belongs to: the second list that does so gets new things to belong to */
::method rexxMade
  use arg em, order
  M = .array~new
  used = .set~new
  do lst over order
    given = ""
    do o over lst~owners
      given = given'lists["'o~plural'"], '
    end
    M~append('lists["'lst~plural'"] = .'em~pascal(lst~cls~name)"List~new("given"'')")
    M~append('made["'lst~plural'"] = .array~new')
    M~append("do n = 1 to 2")
    nums = ""
    k = 0
    do o over lst~owners
      k = k + 1
      number = 'made["'o~plural'"][n]'
      if lst~fresh~hasItem(k) then do
        if used~hasIndex(o~plural) then do
          M~append("  other"k "=" self~rexxNew(o, "n"))
          number = "other"k
        end
        used~put(o~plural)
      end
      nums = nums || number", "
      do name over lst~ownerSets[k]~allIndexes~sort
        M~append('  lists["'o~plural'"]~get('number')~'em~camel(name) "=" lst~ownerSets[k][name])
      end
    end
    M~append('  made["'lst~plural'"]~append(lists["'lst~plural'"]~add('nums || self~row(lst, lst~rows[1])"))")
    M~append("end")
  end
  return M

::method screenPage
  use arg c, em, lst, L
  cls = lst~cls
  L~append("")
  L~append('  p = .Page~new("'self~title(lst)'", "'cls~name'", "'lst~plural'")')
  L~append("  pages~append(p)")
  do f over lst~columns
    L~append("  p~columns~append("self~screenColumn(c, em, cls, f, lst~given~hasItem(f))")")
  end
  do line over self~screenWorked(em, lst)
    L~append("  p~computed~append("line")")
  end
  ops = .array~new
  do op over .array~of("add", "change", "close", "remove")
    if lst~ops~hasItem(op) then ops~append(op)
  end
  if ops~items > 0 then L~append("  p~ops =" self~names(ops))
  do k = 1 to lst~owners~items
    L~append("  p~owners~append("self~screenOwner(c, em, lst, k)")")
  end
  do act over lst~actions
    if lst~noHand~hasItem(act~name) then iterate
    given = ".nil"
    if act~args~items == 1 then do
      an = act~args[1]
      if \an~isA(.String) then an = an~name
      given = '.Column~new("value", "'an'", "number", .true' || self~screenLimits(c, an)")"
    end
    L~append('  p~actions~append(.array~of("'em~camel(act~name)'", "'act~name~left(1)~upper || act~name~substr(2)~translate(" ", "_")'",' given"))")
  end
  do a over lst~asks
    does = .array~new
    do d over a~decides
      does~append(em~camel(d[2]~name))
    end
    L~append('  p~asks~append(.array~of("'em~camel(a~name)'", "'a~name~left(1)~upper || a~name~substr(2)~translate(" ", "_")'",' self~names(does)"))")
  end
  if lst~finds~items > 0 then L~append("  p~finds = .true")
  if lst~only \== .nil then L~append('  p~only = .array~of("'em~camel(lst~only~field~name)'",' lst~only~value', "'lst~only~word'")')
  done = .set~new
  do sw over lst~shows
    fn = em~camel(sw~field~name)
    if c~choices~hasIndex(sw~field~name) then do
      if done~hasIndex(fn) then iterate
      done~put(fn)
      do n = 1 to c~choices[sw~field~name]~items
        L~append('  p~shows~append(.array~of("'fn'",' n', "'c~choices[sw~field~name][n]'"))')
      end
    end
    else L~append('  p~shows~append(.array~of("'fn'",' sw~value', "'sw~field~name sw~value'"))')
  end
  do tot over lst~totals
    L~append('  p~totals~append(.array~of("total'em~pascal(tot~field~name)'", "'self~label(cls, tot~field~name)'",' tot~places"))")
  end
  do kid over lst~counts
    L~append('  p~counts~append("'kid~plural'")')
  end
  do kid over lst~openCounts
    L~append('  p~openCounts~append("'kid~plural'")')
  end
  do tot over lst~ownerTotals
    L~append('  p~ownerTotals~append(.array~of("total'em~pascal(tot~field~name)'Of", "'self~label(tot~kid~cls, tot~field~name)'", "'tot~kid~plural'",' tot~places"))")
  end
  do kid over lst~owned
    if kid~owners~items \== 2 | kid~cls~name~word(1) \== cls~name~word(cls~name~words) | kid~cls~name == cls~name then iterate
    if \kid~shown then iterate
    other = 2
    if kid~owners[2] == lst then other = 1
    L~append("  columns = .array~new")
    do f over kid~columns
      L~append("  columns~append("self~screenColumn(c, em, kid~cls, f, .false)")")
    end
    do line over self~screenWorked(em, kid)
      L~append("  columns~append("line")")
    end
    L~append('  p~parts["'kid~plural'"] = .array~of('self~screenOwner(c, em, kid, other)"," self~screenOwner(c, em, kid, 3 - other)", columns)")
  end
  if lst~stamp then L~append("  p~stamp = .true")
  if lst~dueShown then L~append("  p~due = .true")
  if lst~dueMark then L~append("  p~dueMark = .true")
  if lst~mark \== .nil then L~append("  p~mark = .true")
  if lst~awayMarks~items > 0 then L~append("  p~awayMark = .true")
  if lst~hideClosed then L~append("  p~hideClosed = .true")

::method screenColumn
  use arg c, em, cls, f, typed
  out = '.Column~new("'em~camel(f~name)'", "'self~label(cls, f~name)'", '
  t = ".true"
  if \typed then t = ".false"
  select
    when c~choices~hasIndex(f~name) then return out'"choice",' t', "", "", 0,' self~names(c~choices[f~name])")"
    when f~type == "text" then do
      kind = "text"
      if self~most(f) > 120 then kind = "long"
      if f~isDate == .true then kind = "date"
      return out'"'kind'",' t"," self~least(f)"," f~maxLen")"
    end
    otherwise return out'"number",' t || self~screenLimits(c, f~name)")"
  end

::method screenLimits
  use arg c, name
  if \c~ranges~hasIndex(name) then return ""
  v = c~ranges[name]
  return "," v~low"," v~high"," v~places

::method screenWorked
  use arg em, lst
  out = .array~new
  k = lst~cls
  do while k \== .nil
    do comp over k~computed
      out~append('.Column~new("'em~camel(comp~name)'", "'self~label(lst~cls, comp~name)'", "number", .false, "", "",' comp~places")")
    end
    k = k~parent
  end
  return out

::method screenOwner
  use arg c, em, lst, k
  o = lst~owners[k]
  title = ""
  do f over o~columns
    if title == "" & f~type == "text" then title = em~camel(f~name)
  end
  rules = ""
  do r over lst~newRules
    if r~slot \== k | r~partner \== .nil then iterate
    must = "is"
    if wordPos(r~op, "not over under") > 0 then must = r~op
    rules = rules', .array~of("'em~camel(r~field)'", "'must'",' r~value")"
  end
  act = ".nil"
  do w over lst~addActs
    if w~slot \== k | act \== ".nil" then iterate
    value = ""
    if w~kind == "number" then value = w~value
    if w~kind == "field" then do
      value = 1
      if c~ranges~hasIndex(w~field~name) then value = c~ranges[w~field~name]~low
    end
    act = '.array~of("'em~camel(w~act~name)'", .array~of('value"))"
  end
  return '.Owner~new('k', "'o~cls~name'", "'o~plural'", "'title'", .array~of('rules~substr(3)")," act")"

::method names
  use arg list
  out = ""
  do one over list
    out = out', "'one'"'
  end
  return ".array~of("out~substr(3)")"

::method scopeChecks
  use arg c, em, order
  L = .array~new
  g = c~guard
  do lst over order
    store = 'lists["'lst~plural'"]'
    L~append("one =" 'made["'lst~plural'"][1]')
    L~append("two =" 'made["'lst~plural'"][2]')
    row = self~row(lst, lst~rows[1])
    nums = ""
    k = 0
    do o over lst~owners
      k = k + 1
      nums = nums || self~madeOf(lst, k, 'made["'o~plural'"][1]', "oorexx")", "
    end
    ops = .array~of("see")
    asks = .directory~new
    asks["see"] = '"get", .array~of(NUMBER)'
    asks["add"] = '"add", .array~of(' || (nums || row)~strip~strip("T", ",") || ')'
    asks["change"] = '"change", .array~of(NUMBER, 'row')'
    asks["close"] = '"closeOne", .array~of(NUMBER)'
    asks["remove"] = '"remove", .array~of(NUMBER)'
    do op over .array~of("add", "change", "close", "remove")
      if lst~ops~hasItem(op) then ops~append(op)
    end
    do act over lst~actions
      value = ""
      if act~args~items == 1 then value = ", 1"
      ops~append(act~name)
      asks[act~name] = '"act", .array~of(NUMBER, "'em~camel(act~name)'"'value")"
    end
    do a over lst~asks
      ops~append(a~name)
      asks[a~name] = '"act", .array~of(NUMBER, "'em~camel(a~name)'")'
    end
    do r over g~roles
      L~append('seen = .Scoped~new('store', .Person~new("a", "'r'"))')
      do op over ops
        kept = .false
        if lst~guardOnly~hasIndex(op) then kept = \lst~guardOnly[op]~hasItem(r)
        name = em~camel(op)
        if kept then L~append('call check \seen~may("'name'") & refused(seen,' asks[op]~changestr("NUMBER", "one")', "may not"), "'r 'may not' op 'the' lst~plural'"')
        else L~append('call check seen~may("'name'"), "'r 'may' op 'the' lst~plural'"')
      end
    end
    do who over g~people
      r = who~role
      L~append('seen = .Scoped~new('store', .Person~new("a", "'r'", made["'who~list~plural'"][1]))')
      if lst~guardWhen~hasIndex(r) then do w over lst~guardWhen[r]
        field = em~camel(w[1]~name)
        L~append("do n over" store"~all")
        L~append("  "store"~get(n)~"field "=" w[2] + 1)
        L~append("end")
        L~append('call check seen~count == 0 & refused(seen, "get", .array~of(one), "there is no"), "a' r 'sees no' lst~cls~name 'that is not' w[3]'"')
        L~append("do n over" store"~all")
        L~append("  "store"~get(n)~"field "=" w[2])
        L~append("end")
      end
      tied = lst~guardWhose~hasIndex(r)
      sees = lst~guardMay~hasIndex(r)
      if sees & tied then do
        L~append('call check seen~count == 1 & seen~all[1] == one, "a' r 'sees only their own of the' lst~plural'"')
        L~append('call check refused(seen, "get", .array~of(two), "there is no"), "the' lst~plural 'of another' r 'are not there"')
      end
      else if sees then L~append("call check seen~count ==" store'~count, "a' r 'sees the' lst~plural'"')
      else L~append('call check refused(seen, "all", .array~new, "may not") & refused(seen, "get", .array~of(one), "may not"), "a' r 'sees nothing of the' lst~plural'"')
      do op over ops
        if op == "see" then iterate
        may = .false
        if sees then may = lst~guardMay[r]~hasItem(op)
        name = em~camel(op)
        if \may then L~append('call check \seen~may("'name'") & refused(seen,' asks[op]~changestr("NUMBER", "one")', "may not"), "a' r 'may not' op 'the' lst~plural'"')
        else do
          L~append('call check seen~may("'name'"), "a' r 'may' op 'the' lst~plural'"')
          if op == "change" & lst~guardValues~hasIndex(r) then do
            i = 0
            do f over lst~given
              i = i + 1
              free = lst~guardValues[r]~hasItem(f~name)
              if lst~rows[3][i] == lst~rows[4][i] | (free & (f~isDate == .true | f~type \== "text")) then iterate
              held = ""
              do one2 over lst~given
                held = held", "store"~get(one)~"em~camel(one2~name)
              end
              L~append("held = .array~of("held~substr(3)")")
              L~append("new =" self~lit(f, lst~rows[4][i]))
              L~append("if held["i"] = new then new =" self~lit(f, lst~rows[3][i]))
              L~append("held["i"] = new")
              if free then L~append('call check \refused(seen, "change", .array~of(one)~~appendAll(held), "may") &' store"~get(one)~"em~camel(f~name) '= new, "a' r 'changes the' f~name 'of a' lst~cls~name'"')
              else L~append('call check refused(seen, "change", .array~of(one)~~appendAll(held), "may change only"), "a' r 'may not change the' f~name 'of a' lst~cls~name'"')
            end
          end
          if \tied then iterate
          if op \== "add" then L~append('call check refused(seen,' asks[op]~changestr("NUMBER", "two")', "there is no"), "a' r 'may not' op 'the' lst~plural 'of another' r'"')
          else if lst~guardWhose[r][1] \== "self" then do
            other = ""
            do k = 1 to lst~owners~items
              other = other || self~madeOf(lst, k, 'made["'lst~owners[k]~plural'"]['1 + (k == lst~guardWhose[r][2])']', "oorexx")", "
            end
            why = "adds only"
            if lst~guardWhose[r][1] == "parent" then why = "there is no"
            L~append("was =" store"~count")
            L~append('call check refused(seen, "add", .array~of(' || (other || row)~strip~strip("T", ",") || '), "'why'") &' store'~count == was, "a' r 'adds nothing for another' r'"')
          end
        end
      end
    end
  end
  return L

::class P42ListRpg3 public subclass P42ListBase

::method emit
  expose ownTail
  use arg c, em, out
  do lst over c~lists
    do a over self~llmAsks(lst)
      em~notes~append("the question '"a~name"' about a" lst~cls~name "is not derived in RPG III.")
    end
  end
  if c~apis~items > 0 then em~notes~append("the known APIs of Rasen Falcon are not derived in RPG III.")
  if c~guard \== .nil then em~notes~append("the log on and the permissions are not derived in RPG III: the sign-on and the object authority of the AS/400 must do it. Do not let other people use the RPG III app before they do.")
  /* dev31: an owner comes before what belongs to it, so that the derived test
     of a list can first add an owner with the program of the owner's list */
  ordered = .array~new
  placed = .directory~new
  do c~lists~items
    do l over c~lists
      if placed~hasIndex(l~cls~name) then iterate
      ready = .true
      do own over l~owners
        if \placed~hasIndex(own~cls~name) then ready = .false
      end
      if ready then do
        ordered~append(l)
        placed[l~cls~name] = l
      end
    end
  end
  samples = .directory~new
  closeKeys = .directory~new
  do lst over ordered
    /* dev45 */
    if lst~copied~items > 0 then do
      em~notes~append("list of" lst~plural": it is left out in RPG III: a value copied from another record is not derived there yet.")
      iterate
    end
    ownTail = ""
    programs = .array~new
    cls = lst~cls
    em~freshNames
    library = "P42"
    if cls~package \== "" then library = cls~package~upper~space(0)~left(10)~strip
    base = em~apart(cls~name, c)~upper~space(0)~translate("", "_")~space(0)~left(5)~strip
    lst~rpgBase = base
    pf = base"P"
    pfRec = base"PR"
    nf = base"N"
    nfRec = base"NR"
    display = base"LD"
    dRec = base"LR"
    program = base"L"
    do word over .array~of("NUM", "SNUM", "SCNT", "NEXTNO", "CNT", "CHECK", "COUNT", "DADD", "TODAY", "DUEDT", "DUEX", "DY", "DMD", "DM", "DN", "DML", "DGO", "DQ", "DR", "DWY", "DWM", "DWD", "DLATE", "DWDADD", "DCLOS", "DWDCL", "CLOSX", "ADDX")
      em~reserve(word)
    end
    /* dev31: what belongs to what.  An owner list also keeps a file of its
       numbers, each with how many things belong to it.  Two files cannot
       share field names in RPG III, so the names begin with the list's. */
    kids = .array~new
    do other over c~lists
      do own over other~owners
        if own~cls~name \== lst~cls~name then iterate
        if self~libraryOf(other) == library & self~has(lst, "add") then kids~append(other)
      end
    end
    xf = base"X"
    /* dev32: an RPG III name is at most 6 letters: the names inside a file take four of the class */
    xRec = base~left(4)~strip"XR"
    xKey = base~left(4)~strip"XK"
    xCount = base~left(4)~strip"XC"
    xOpen = base~left(4)~strip"XO"
    xShut = base~left(4)~strip"XS"
    ups = .array~new
    do own over lst~owners
      if self~libraryOf(own) \== library then do
        em~notes~append("list of" lst~plural": that a" cls~name "belongs to a" own~cls~name "is not derived in RPG III: the two are in different packages.")
        iterate
      end
      if \self~has(own, "add") then do
        em~notes~append("list of" lst~plural": no" own~cls~name "can be added, so that a" cls~name "belongs to one is not derived in RPG III.")
        iterate
      end
      ub = em~apart(own~cls~name, c)~upper~space(0)~translate("", "_")~space(0)~left(5)~strip
      up = .directory~new
      up~owner = own
      up~base = ub
      stem = ub~left(4)~strip
      up~field = stem"NO"
      up~old = stem"NW"
      up~typed = stem"NT"
      up~file = ub"X"
      up~rec = stem"XR"
      up~count = stem"XC"
      up~nf = 53 + ups~items
      up~missing = 65 + ups~items
      up~said = "There is no" own~cls~name "with that number"
      /* dev35: nothing is added to a closed one */
      up~shut = closeKeys~hasIndex(own~cls~name) & ups~items < 3
      up~flag = stem"XS"
      up~open = stem"XO"
      up~blocks = self~blocksClose(lst)
      up~count = stem"XC"
      if up~shut then do
        up~shutInd = word("19 02 01", ups~items + 1)
        up~shutSaid = "The" own~cls~name "with that number is closed"
        em~reserve(up~flag)
        em~reserve(up~open)
      end
      do word over .array~of(up~field, up~old, up~typed, up~count)
        em~reserve(word)
      end
      ups~append(up)
    end
    stillHas = "The" cls~name "still has" self~kidWords(kids) "and stays"
    stillHas = stillHas~left(76)~strip
    title = self~title(lst)
    /* the columns: a name of six letters, a width, and what RPG III can hold */
    cols = .array~new
    row = 5
    do f over lst~columns
      col = .directory~new
      col~f = f
      col~name = em~short(f~name)
      col~work = em~short("w" || f~name)
      col~given = (f~initial == .nil)
      col~text = (f~type == "text")
      if col~text then do
        col~length = f~maxLen
        if col~length > 256 then do
          col~length = 256
          em~notes~append("list of" lst~plural": '"f~name"' is" f~maxLen "letters in the statements; a character field of RPG III holds 256 at most, so it is 256 here.")
        end
        col~decimals = ""
        col~rows = (col~length + 75) % 76
      end
      else do
        col~decimals = 0
        col~length = 9
        if c~ranges~hasIndex(f~name) then do
          v = c~ranges[f~name]
          col~decimals = v~places
          col~length = em~wholeDigits(v) + v~places
          col~low = v~low
          col~high = v~high
          col~signed = (v~low < 0)
        end
        col~rows = 1
      end
      cols~append(col)
    end

    /* dev30: the actions on one record.  Each works on the fields of the record
       and on one typed value; what needs more than that is said and left out. */
    names = .directory~new
    do col over cols
      if col~row == 0 & col~f == .nil then iterate
      slot = .directory~new
      slot~short = col~name
      slot~digits = col~length
      slot~decimals = col~decimals
      slot~text = col~text
      names[col~f~name] = slot
    end
    do n = 1 to 20
      em~reserve("W"n)
    end
    acts = .array~new
    free = .queue~of(7, 9, 12, 13, 14, 15)
    do act over lst~actions
      why = self~notInList(cls, act, names)
      if lst~noHand~hasItem(act~name) then why = "nobody does it by hand"
      if why == "" & free~items == 0 then why = "there is no function key left"
      if why \== "" then do
        em~notes~append("list of" lst~plural": the action '"act~name"' is not in the RPG III list program:" why".")
        iterate
      end
      entry = .directory~new
      entry~act = act
      entry~fkey = free~pull
      entry~arg = ""
      if act~args~items == 1 then entry~arg = act~args[1]~name
      acts~append(entry)
    end

    /* dev38: the totals an owner keeps of this list, beside its numbers */
    do up over ups
      up~sums = .array~new
      do i = 1 to up~owner~ownerTotals~items
        tot = up~owner~ownerTotals[i]
        if tot~kid~cls~name \== cls~name then iterate
        col = self~column(cols, tot~field~name)
        if col == .nil then iterate
        one = .directory~new
        one~from = col~name
        stem = up~count~left(up~count~length - 2)
        one~into = stem"T"i
        one~save = stem"S"i
        one~digits = col~length
        one~decimals = col~decimals
        em~reserve(one~into)
        em~reserve(one~save)
        up~sums~append(one)
      end
    end

    /* dev32: find looks in the text fields; a mark reads the fields of the record */
    finds = .array~new
    findLength = 0
    do field over lst~finds
      col = self~column(cols, field)
      if col == .nil then iterate
      if \col~text then do
        why = ""
        if c~choices~hasIndex(field) | (col~f~type \== "whole" & col~f~type \== "number" & col~f~type \== "double") then why = "to find by '"field"', which is kept as a number,"
        else if \c~ranges~hasIndex(field) then why = "to find by the number '"field"', which has no range,"
        else if col~decimals <> 0 then why = "to find by the number '"field"', which has decimal places,"
        else if col~signed then why = "to find by the number '"field"', which can be under 0,"
        if why \== "" then do
          em~notes~append("list of" lst~plural":" why "is not derived in RPG III.")
          iterate
        end
      end
      finds~append(col)
      findLength = max(findLength, col~length)
    end
    marks = .array~new
    do m over lst~marks
      col = self~column(cols, m~field)
      if col == .nil then iterate
      value = m~value
      if c~choices~hasIndex(m~field) then do
        /* a choice is kept as its number */
        value = 0
        do n = 1 to c~choices[m~field]~items
          if c~choices[m~field][n]~lower == m~value~lower then value = n
        end
        if value == 0 then iterate
      end
      if col~text then em~notes~append("list of" lst~plural": a mark by the text '"m~field"' is not derived in RPG III.")
      else marks~append(.array~of(col, m~op, value))
    end
    do word over .array~of("FWHAT", "FUP", "FHAY", "FLEN", "FPOS", "FTRY", "FLO", "FHI")
      em~reserve(word)
    end

    /* ---- the physical files */
    P = .array~new
    P~append("     A*" em~header)
    P~append("     A* Physical file" pf": one record for each" cls~name".")
    P~append("     A                                      UNIQUE")
    /* dev35: closing; a close that acts on another thing is not done here */
    closing = .false
    closeKey = 0
    if lst~closable & self~has(lst, "add") then do
      if \self~callable(lst~closeActs, ups) then em~notes~append("list of" lst~plural": to close a" cls~name "is not derived in RPG III: a close also does an action on another thing.")
      else if free~items == 0 then em~notes~append("list of" lst~plural": there is no function key left to close a" cls~name".")
      else do
        closing = .true
        closeKey = free~pull
        closeKeys[cls~name] = closeKey
      end
    end
    closedSaid = lst~says["close"]
    if closedSaid == .nil then closedSaid = "Closed"
    closedSaid = closedSaid~left(76)~strip
    /* dev34: a thing that is due keeps the day it was added */
    dueing = .false
    if lst~due \== .nil & lst~notDue~items > 0 then em~notes~append("list of" lst~plural": the day it is due is left out in RPG III: when it is no longer overdue is not derived there yet.")
    else if lst~due \== .nil & self~has(lst, "add") then dueing = lst~dueShown | lst~dueMark
    /* dev39: one that is remembered keeps the day it was added, due or not */
    keepDay = dueing | (lst~stamp & self~has(lst, "add"))
    dueDays = ""
    if dueing then do
      if lst~due~how == "field" then do
        col = self~column(cols, lst~due~field~name)
        if col == .nil then do
          dueing = .false
          em~notes~append("list of" lst~plural": the day a" cls~name "is due reads a value the record does not hold.")
        end
        else dueDays = col~name
      end
      else dueDays = lst~due~days
    end
    P~append(em~dds("", "R", pfRec, "", "", "", "", "", ""))
    P~append(self~pfField("NUM", 7, 0))
    do col over cols
      P~append(self~pfField(col~name, col~length, col~decimals))
    end
    do up over ups
      P~append(self~pfField(up~field, 7, 0))
    end
    if keepDay then P~append(self~pfField("DADD", 8, 0))
    if closing then P~append(self~pfField("DCLOS", 8, 0))
    key = ""
    if lst~order == "newest" then key = "DESCEND"
    P~append(em~dds("", "K", "NUM", "", "", "", "", "", key))
    if lst~order == "field" then em~notes~append("list of" lst~plural": the order of the" lst~orderField "needs a logical file, which AlchemyOS4 does not model; the records come in the order of their numbers.")
    out~append(em~file(library"/"pf".pf", P))
    N = .array~new
    N~append("     A*" em~header)
    N~append("     A* Physical file" nf": one record, the next number and the count.")
    N~append(em~dds("", "R", nfRec, "", "", "", "", "", ""))
    N~append(self~pfField("NEXTNO", 7, 0))
    N~append(self~pfField("CNT", 7, 0))
    out~append(em~file(library"/"nf".pf", N))
    if kids~items > 0 then do
      X = .array~new
      X~append("     A*" em~header)
      X~append(("     A* Physical file" xf": each" cls~name "number, and how many belong to it.")~left(80)~strip("T"))
      X~append("     A                                      UNIQUE")
      X~append(em~dds("", "R", xRec, "", "", "", "", "", ""))
      X~append(self~pfField(xKey, 7, 0))
      X~append(self~pfField(xCount, 7, 0))
      X~append(self~pfField(xOpen, 7, 0))
      X~append(self~pfField(xShut, 1, 0))
      do i = 1 to lst~ownerTotals~items
        X~append(self~pfField(base~left(4)~strip"T"i, 13, lst~ownerTotals[i]~places))
      end
      X~append(em~dds("", "K", xKey, "", "", "", "", "", ""))
      out~append(em~file(library"/"xf".pf", X))
    end

    /* ---- the display file */
    D = .array~new
    D~append("     A*" em~header)
    D~append("     A* Display file" display": one" cls~name "at a time, format" dRec".")
    D~append("     A                                      DSPSIZ(24 80 *DS3)")
    D~append(em~dds("", "R", dRec, "", "", "", "", "", ""))
    D~append("     A                                      CA03(03 'Exit')")
    if finds~items > 0 then D~append("     A                                      CF04(04 'Find')")
    D~append("     A                                      CF05(05 'Show')")
    keys = "F3=Exit F5=Show"
    if finds~items > 0 then keys = "F3=Exit F4=Find F5=Show"
    if self~has(lst, "add") then do
      D~append("     A                                      CF06(06 'Add')")
      keys = keys "F6=Add"
    end
    D~append("     A                                      CF08(08 'Next')")
    if closing then D~append("     A                                      CF"closeKey~right(2, "0")"("closeKey~right(2, "0")" 'Close')")
    keys = keys "F8=Next"
    do entry over acts
      D~append("     A                                      CF"entry~fkey~right(2, "0")"("entry~fkey~right(2, "0")" '"entry~act~name~left(20)"')")
    end
    if self~has(lst, "change") then do
      D~append("     A                                      CF10(10 'Change')")
      keys = keys "F10=Change"
    end
    if self~has(lst, "remove") then do
      D~append("     A                                      CF11(11 'Remove')")
      keys = keys "F11=Remove"
    end
    em~constant(D, "", 1, max(2, (80 - title~length) % 2 + 1), title)
    D~append(em~dds("", "", "", "", "", "", 3, 5, "'Number:'"))
    D~append(em~dds("", "", "SNUM", 7, 0, "B", 3, 24, "EDTCDE(Z)"))
    plural = lst~plural~left(1)~upper || lst~plural~substr(2)
    D~append(em~dds("", "", "", "", "", "", 3, 42, "'"plural":'"))
    D~append(em~dds("", "", "SCNT", 7, 0, "O", 3, 62, "EDTCDE(1)"))
    ind = 40
    do col over cols
      lab = self~label(cls, col~f~name)
      if row + col~rows > 20 then do
        em~notes~append("list of" lst~plural": '"col~f~name"' has no room on the screen of 24 rows; it is kept in the record and not shown.")
        col~row = 0
        iterate
      end
      D~append(em~dds("", "", "", "", "", "", row, 5, "'"lab~changestr("'", "''")":'"))
      usage = "O"
      if col~given then usage = "B"
      if col~text then do
        col~row = row + 1
        col~col = 5
        word = ""
        if col~given then word = "CHECK(LC)"
        D~append(em~dds("", "", col~name, col~length, "", usage, row + 1, 5, word))
        row = row + 1 + col~rows + 1
      end
      else do
        col~row = row
        col~col = 24
        code = "EDTCDE(1)"
        if col~signed == .true then code = "EDTCDE(L)"
        D~append(em~dds("", "", col~name, col~length, col~decimals, usage, row, 24, code))
        row = row + 2
      end
      if col~given then do
        ind = ind + 1
        col~ind = ind
        said = ""
        if col~text then do
          if col~f~minLen > 0 then said = em~sentence("the" col~f~name "must be from" col~f~minLen "to" col~length "letters")
          if col~f~isDate == .true then em~notes~append("list of" lst~plural": an empty '"col~f~name"' is refused; whether it is a day that there is, and the order of two days, are not checked in RPG III yet.")
          else if col~f~minLen > 1 then em~notes~append("list of" lst~plural": an empty '"col~f~name"' is refused; one that is shorter than" col~f~minLen "letters is not refused in RPG III yet.")
        end
        else if col~low \== .nil then said = em~sentence("the" col~f~name "must be from" col~low "to" col~high)
        col~said = said
        if said \== "" then em~constant(D, ind, 22, 2, said)
      end
    end
    do up over ups
      if row > 20 then em~notes~append("list of" lst~plural": there is no room for the number of the" up~owner~cls~name"; a" cls~name "cannot be given one.")
      else do
        D~append(em~dds("", "", "", "", "", "", row, 5, "'"em~sentence(up~owner~cls~name) "number:'"))
        D~append(em~dds("", "", up~field, 7, 0, "B", row, 24, "EDTCDE(Z)"))
        row = row + 2
      end
      em~constant(D, up~missing, 22, 2, up~said)
      ownTail = ownTail"; "up~field"=1"
    end
    if kids~items > 0 then em~constant(D, 64, 22, 2, stillHas)
    if marks~items > 0 | (dueing & lst~dueMark) then em~constant(D, 69, 2, 68, "** MARKED **")
    /* dev29: a choice is kept as its number; the screen shows the word beside it */
    worded = .array~new
    wordInd = 69
    do col over cols
      if col~row == 0 | col~text then iterate
      if \c~choices~hasIndex(col~f~name) then iterate
      words = c~choices[col~f~name]
      at = col~col + col~length + 3
      longest = 0
      do word over words
        longest = max(longest, word~length)
      end
      if at + longest > 79 | wordInd + words~items > 99 then do
        em~notes~append("list of" lst~plural": no room to show the words of '"col~f~name"'; the screen shows the number.")
        iterate
      end
      do n = 1 to words~items
        wordInd = wordInd + 1
        em~constant(D, wordInd, col~row, at, words[n])
        entry = .directory~new
        entry~col = col
        entry~value = n
        entry~ind = wordInd
        entry~wcol = at
        entry~word = words[n]
        worded~append(entry)
      end
    end
    do entry over acts
      if entry~arg == "" then iterate
      if names~hasIndex(entry~arg) then iterate
      slot = .directory~new
      slot~short = em~short(entry~arg)
      slot~decimals = 0
      slot~digits = 9
      slot~text = .false
      if c~ranges~hasIndex(entry~arg) then do
        v = c~ranges[entry~arg]
        slot~decimals = v~places
        slot~digits = em~wholeDigits(v) + v~places
      end
      if row > 20 then do
        em~notes~append("list of" lst~plural": the value '"entry~arg"' has no room on the screen; the action '"entry~act~name"' is left out.")
        slot~row = 0
      end
      else do
        slot~row = row
        D~append(em~dds("", "", "", "", "", "", row, 5, "'"self~label(cls, entry~arg)~changestr("'", "''")":'"))
        D~append(em~dds("", "", slot~short, slot~digits, slot~decimals, "B", row, 24, "EDTCDE(1)"))
        row = row + 2
      end
      names[entry~arg] = slot
    end
    /* dev32: an action whose value has no place on the screen is not put in the program */
    kept = .array~new
    do entry over acts
      if entry~arg \== "" then if names[entry~arg]~row == 0 then iterate
      kept~append(entry)
    end
    acts = kept
    indicatorOf = .directory~new
    ruleInd = 19
    do entry over acts
      entry~inds = .array~new
      do chk over entry~act~checks
        if chk~kind == "places" then iterate
        if \indicatorOf~hasIndex(chk~text) then do
          ruleInd = ruleInd + 1
          indicatorOf[chk~text] = ruleInd
          em~constant(D, ruleInd, 22, 2, em~sentence(chk~text))
        end
        if \entry~inds~hasItem(indicatorOf[chk~text]) then entry~inds~append(indicatorOf[chk~text])
      end
    end
    /* dev37: what another list does to this one when a thing is added to it or
       closed is a small program of its own, which that list calls: two files
       cannot share field names in RPG III */
    /* dev40: a rule of a new thing that reads this one is asked of a program
       of this list too: 1 when the rule is broken */
    ruleProgs = .array~new
    do kid over kids
      /* dev42: what this one must be before the kid's action on it succeeds,
         for the kid's test */
      if \kid~hasEntry("RPGSETS") then kid~rpgSets = .array~new
      do k = 1 to kid~owners~items
        if kid~owners[k]~cls~name \== cls~name then iterate
        do name over kid~ownerSets[k]~allIndexes~sort
          col = self~column(cols, name)
          if col == .nil then iterate
          same = .false
          do f over lst~columns
            if f~name == name & f~initial \== .nil then same = (f~initial = kid~ownerSets[k][name])
          end
          if \same then kid~rpgSets~append("UPDATE" library"/"pf "SET" col~name "=" kid~ownerSets[k][name])
        end
      end
      do r over kid~newRules
        if r~owner~cls~name \== cls~name | r~partner \== .nil then iterate
        col = self~column(cols, r~field)
        if col == .nil | ruleProgs~items >= 9 then iterate
        call = .directory~new
        call~program = base~left(4)~strip || "K" || (ruleProgs~items + 1)
        call~column = col~name
        call~file = library"/"pf
        r~rpgCall = call
        pending = .directory~new
        pending~call = call
        pending~rule = r
        ruleProgs~append(pending)
      end
    end
    called = .array~new
    do kid over kids
      do which over .array~of(kid~addActs, kid~closeActs)
        do w over which
          if w~owner~cls~name \== cls~name then iterate
          do entry over acts
            if entry~act~name \== w~act~name then iterate
            call = .directory~new
            call~program = base~left(4)~strip || "A" || entry~fkey
            call~arg = .nil
            if entry~arg \== "" then call~arg = names[entry~arg]
            call~codes = .array~new
            do ind over entry~inds
              do text over indicatorOf~allIndexes
                if indicatorOf[text] == ind then call~codes~append(.array~of(ind, em~sentence(text)))
              end
            end
            if closing then call~codes~append(.array~of(16, "The" cls~name "with that number is closed"))
            call~codes~append(.array~of(60, "There is no" cls~name "with that number"))
            w~rpgCall = call
            if \called~hasItem(call~program) then do
              called~append(call~program)
              pending = .directory~new
              pending~call = call
              pending~action = entry
              programs~append(pending)
            end
          end
        end
      end
    end
    noSuch = "There is no" cls~name "with that number"
    em~constant(D, 60, 22, 2, noSuch)
    words = .directory~new
    words["add"] = "Added"
    words["change"] = "Changed"
    words["remove"] = "Removed"
    do op over lst~says~allIndexes
      words[op] = lst~says[op]~left(76)~strip
    end
    em~constant(D, 61, 22, 2, words["add"])
    em~constant(D, 62, 22, 2, words["change"])
    em~constant(D, 63, 22, 2, words["remove"])
    /* dev33: the total over the list, and how many belong to the record */
    sums = .array~new
    do tot over lst~totals
      col = self~column(cols, tot~field~name)
      if col == .nil then do
        em~notes~append("list of" lst~plural": the total of '"tot~field~name"', which is worked out, is not derived in RPG III.")
        iterate
      end
      if row > 20 then do
        em~notes~append("list of" lst~plural": there is no room on the screen for the total of '"tot~field~name"'.")
        iterate
      end
      entry = .directory~new
      entry~col = col
      entry~row = row
      entry~field = em~short("TOT"sums~items + 1)
      entry~digits = min(15, col~length + 4)
      D~append(em~dds("", "", "", "", "", "", row, 5, "'" || ("Total" self~label(cls, tot~field~name)~lower)~left(17)~strip~changestr("'", "''") || ":'"))
      D~append(em~dds("", "", entry~field, entry~digits, col~decimals, "O", row, 24, "EDTCDE(1)"))
      row = row + 1
      sums~append(entry)
    end
    howMany = .nil
    if lst~counts~items > 0 then do
      if kids~items \== 1 | lst~counts~items \== 1 then em~notes~append("list of" lst~plural": how many belong to a" cls~name "is not derived in RPG III where more than one kind belongs to it.")
      else if row > 20 then em~notes~append("list of" lst~plural": there is no room on the screen to say how many belong to a" cls~name".")
      else do
        howMany = .directory~new
        howMany~row = row
        em~reserve("HMANY")
        D~append(em~dds("", "", "", "", "", "", row, 5, "'"self~capital(kids[1]~plural)~left(17)~strip":'"))
        D~append(em~dds("", "", "HMANY", 7, 0, "O", row, 24, "EDTCDE(1)"))
        row = row + 1
      end
    end
    dueRow = 0
    if dueing & lst~dueShown then do
      if row > 20 then em~notes~append("list of" lst~plural": there is no room on the screen for the day a" cls~name "is due.")
      else do
        dueRow = row
        D~append(em~dds("", "", "", "", "", "", row, 5, "'Due:'"))
        D~append(em~dds("", "", "DUEX", 10, "", "O", row, 24, ""))
        row = row + 1
      end
    end
    closeRow = 0
    if closing then do
      em~constant(D, 16, 22, 2, "The" cls~name "with that number is closed")
      em~constant(D, 17, 22, 2, closedSaid)
      if kids~items > 0 then em~constant(D, 18, 22, 2, ("The" cls~name "still has open" self~kidWords(kids))~left(76)~strip)
      if row > 20 then em~notes~append("list of" lst~plural": there is no room on the screen for the day a" cls~name "was closed.")
      else do
        closeRow = row
        D~append(em~dds("", "", "", "", "", "", row, 5, "'Closed:'"))
        D~append(em~dds("", "", "CLOSX", 10, "", "O", row, 24, ""))
        row = row + 1
      end
    end
    do up over ups
      if up~shut then em~constant(D, up~shutInd, 22, 2, up~shutSaid)
    end
    noneSaid = "No" cls~name "has that"
    if finds~items > 0 then do
      findLength = min(findLength, 50)
      if row > 20 then do
        em~notes~append("list of" lst~plural": there is no room on the screen to find a" cls~name".")
        finds = .array~new
        /* no field to type into, so no key either */
        at = D~index("     A                                      CF04(04 'Find')")
        if at \== .nil then D~delete(at)
        keys = keys~changestr(" F4=Find", "")
      end
      else do
        D~append(em~dds("", "", "", "", "", "", row, 5, "'Find:'"))
        D~append(em~dds("", "", "FWHAT", findLength, "", "B", row, 24, "CHECK(LC)"))
        row = row + 1
        em~constant(D, 58, 22, 2, noneSaid)
        em~constant(D, 59, 22, 2, "Type what to find")
      end
    end
    /* dev38: how many are open, and the totals of the things of the record */
    openRow = 0
    if lst~openCounts~items > 0 then do
      if kids~items \== 1 | lst~openCounts~items \== 1 then em~notes~append("list of" lst~plural": how many open things belong to a" cls~name "is not derived in RPG III where more than one kind belongs to it.")
      else if lst~openCounts[1]~cls~name \== kids[1]~cls~name then em~notes~append("list of" lst~plural": how many open" lst~openCounts[1]~plural "a" cls~name "has is not derived in RPG III.")
      else if howMany == .nil & row > 20 then em~notes~append("list of" lst~plural": there is no room on the screen to say how many are open.")
      else do
        /* beside how many there are, when the screen says that */
        em~reserve("HOPEN")
        openCol = 5
        openRow = row
        if howMany \== .nil then do
          openCol = 35
          openRow = howMany~row
        end
        else row = row + 1
        D~append(em~dds("", "", "", "", "", "", openRow, openCol, "'" || ("Open" kids[1]~plural":")~left(18)~strip"'"))
        D~append(em~dds("", "", "HOPEN", 7, 0, "O", openRow, openCol + 19, "EDTCDE(1)"))
      end
    end
    ownSums = .array~new
    do i = 1 to lst~ownerTotals~items
      tot = lst~ownerTotals[i]
      counted = .false
      do k over kids
        if k~cls~name == tot~kid~cls~name then counted = .true
      end
      stored = .false
      do f over tot~kid~columns
        if f == tot~field then stored = .true
      end
      if \counted | \stored then do
        em~notes~append("list of" lst~plural": the total of '"tot~field~name"' of the" tot~kid~plural "of a" cls~name "is not derived in RPG III.")
        iterate
      end
      if row > 20 then do
        em~notes~append("list of" lst~plural": there is no room on the screen for the total of '"tot~field~name"' of the" tot~kid~plural".")
        iterate
      end
      one = .directory~new
      one~from = base~left(4)~strip"T"i
      one~shown = em~short("HSUM"i)
      one~decimals = tot~places
      D~append(em~dds("", "", "", "", "", "", row, 5, "'" || (("Total" self~label(tot~kid~cls, tot~field~name) "of" tot~kid~plural)~left(32)~strip~changestr("'", "''")":")"'"))
      D~append(em~dds("", "", one~shown, 13, tot~places, "O", row, 40, "EDTCDE(1)"))
      row = row + 1
      ownSums~append(one)
    end
    /* dev39: the day it was added, beside the day it is due or was closed */
    addedRow = 0
    addedCol = 40
    if lst~stamp then do
      if \keepDay then em~notes~append("list of" lst~plural": the day a" cls~name "was added is not derived in RPG III: the list adds none.")
      else do
        addedRow = dueRow
        if addedRow == 0 then addedRow = closeRow
        if addedRow == 0 & row <= 20 then do
          addedRow = row
          addedCol = 5
          row = row + 1
        end
        if addedRow == 0 then em~notes~append("list of" lst~plural": there is no room on the screen for the day a" cls~name "was added.")
        else do
          D~append(em~dds("", "", "", "", "", "", addedRow, addedCol, "'Added:'"))
          D~append(em~dds("", "", "ADDX", 10, "", "O", addedRow, addedCol + 12, ""))
          em~notes~append("list of" lst~plural": the day a" cls~name "was added is kept and shown; the time of day is not derived in RPG III.")
        end
      end
    end
    if lst~tellsAdd~items > 0 | lst~tellsDue~items > 0 then em~notes~append("list of" lst~plural": to tell the outside is not derived in RPG III yet.")
    if lst~only \== .nil | lst~shows~items > 0 then em~notes~append("list of" lst~plural": to show by a value is not derived in RPG III yet.")
    do w over lst~eachActs
      em~notes~append("list of" lst~plural": '"w~on~name"' does not do '"w~act~name"' for each of its" w~kid~plural": not derived in RPG III.")
    end
    if \self~callable(lst~addActs, ups) then em~notes~append("list of" lst~plural": the action that an add does on the thing it belongs to is not derived in RPG III.")
    /* dev37: each reason a called program can give has its own message here */
    calls = .array~new
    /* dev42: after the indicators of the words of choices, which also start at
       70: up to dev41 the word of a state could put a refusal on the screen */
    codeInd = wordInd
    do which over .array~of(.array~of("add", lst~addActs), .array~of("close", lst~closeActs))
      if \self~callable(which[2], ups) then iterate
      if which[1] == "close" & \closing then iterate
      do w over which[2]
        one = .directory~new
        one~on = which[1]
        one~w = w
        one~inds = .array~new
        do up over ups
          if up~owner~cls~name == w~owner~cls~name then one~up = up
        end
        do code over w~rpgCall~codes
          codeInd = codeInd + 1
          one~inds~append(.array~of(code[1], codeInd))
          em~constant(D, codeInd, 22, 2, code[2])
        end
        calls~append(one)
      end
    end
    /* dev40: the rules of a new thing that read what it belongs to */
    ruleCalls = .array~new
    do r over lst~whenRules
      em~notes~append("list of" lst~plural": the rule '"r~text"' is not derived in RPG III.")
    end
    do clash over lst~clashes
      em~notes~append("list of" lst~plural": the rule '"clash~text"' is not derived in RPG III.")
    end
    do r over lst~newRules
      one = .directory~new
      one~r = r
      do up over ups
        if up~owner~cls~name == r~owner~cls~name then one~up = up
      end
      if r~rpgCall == .nil | one~up == .nil | \self~has(lst, "add") then do
        em~notes~append("list of" lst~plural": the rule '"r~text"' is not derived in RPG III.")
        iterate
      end
      codeInd = codeInd + 1
      one~ind = codeInd
      one~said = em~sentence(r~text)~left(76)~strip
      em~constant(D, codeInd, 22, 2, one~said)
      ruleCalls~append(one)
    end
    line = ""
    do entry over acts
      said = "F"entry~fkey"="em~sentence(entry~act~name)
      if (line said)~strip~length <= 76 then line = (line said)~strip
    end
    if closing then if (line "F"closeKey"=Close")~strip~length <= 76 then line = (line "F"closeKey"=Close")~strip
    if line \== "" then em~constant(D, "", 23, 2, line)
    em~constant(D, "", 24, 2, keys)
    out~append(em~file(library"/"display".dspf", D))

    /* ---- the program */
    R = .array~new
    R~append("      *" em~header)
    R~append("      * Program" program": the list of" lst~plural", in the records of" pf". RPG III.")
    R~append("     F"display~left(7)" CF  E                    WORKSTN")
    R~append("     F"pf~left(7)" UF  E           K        DISK                      A")
    R~append("     F"nf~left(7)" UF  E                    DISK                      A")
    if kids~items > 0 then R~append("     F"xf~left(7)" UF  E           K        DISK                      A")
    do up over ups
      R~append("     F"up~file~left(7)" UF  E           K        DISK")
    end
    off = ""
    do col over cols
      if col~ind \== .nil then off = off || col~ind
    end
    R~append(em~calc("", "EXSR", "COUNT"))
    if finds~items > 0 then do
      /* the letters in both cases, so that case does not matter to F4 */
      do pair over .array~of(.array~of("abcdefghijklmnopqrstuvwxyz", "FLO"), .array~of("ABCDEFGHIJKLMNOPQRSTUVWXYZ", "FHI"))
        R~append(em~calc("", "MOVEL", "'"pair[1]~left(6)"'", pair[2], 26))
        do from = 7 to 25 by 6
          part = pair[1]~substr(from, min(6, 27 - from))
          R~append(em~calc("", "CAT", "'"part"':0", pair[2]))
        end
      end
    end
    R~append(em~calc("*IN03", "DOWEQ", "'0'"))
    R~append(em~calc("", "Z-ADD", "CNT", "SCNT"))
    if sums~items > 0 | keepDay | closing then do
      /* records are read; what is on the screen is kept and put back */
      do col over cols
        if col~text then R~append(em~calc("", "MOVE", col~name, col~work, col~length))
        else R~append(em~calc("", "Z-ADD", col~name, col~work, col~length, col~decimals))
      end
      do up over ups
        R~append(em~calc("", "Z-ADD", up~field, up~typed, 7, 0))
      end
      if keepDay then R~append(em~calc("", "Z-ADD", "DADD", "DWDADD", 8, 0))
      if closing then R~append(em~calc("", "Z-ADD", "DCLOS", "DWDCL", 8, 0))
      do entry over sums
        R~append(em~calc("", "Z-ADD", "0", entry~field, entry~digits, entry~col~decimals))
      end
      if sums~items > 0 then do
      R~append(em~calc("*LOVAL", "SETLL", pfRec))
      R~append(em~calc("", "READ", pfRec, "", "", "", "    51"))
      R~append(em~calc("*IN51", "DOWEQ", "'0'"))
      do entry over sums
        R~append(em~calc("", "ADD", entry~col~name, entry~field))
      end
      R~append(em~calc("", "READ", pfRec, "", "", "", "    51"))
      R~append(em~calc("", "END", ""))
      end
      if dueing then self~dueCalc(R, em, pfRec, dueDays)
      if closing then self~closedCalc(R, em, pfRec, dueing)
      if addedRow > 0 then self~addedCalc(R, em, pfRec)
      do col over cols
        if col~text then R~append(em~calc("", "MOVE", col~work, col~name))
        else R~append(em~calc("", "Z-ADD", col~work, col~name))
      end
      do up over ups
        R~append(em~calc("", "Z-ADD", up~typed, up~field))
      end
      if keepDay then R~append(em~calc("", "Z-ADD", "DWDADD", "DADD"))
      if closing then R~append(em~calc("", "Z-ADD", "DWDCL", "DCLOS"))
    end
    if howMany \== .nil | openRow > 0 | ownSums~items > 0 then do
      if howMany \== .nil then R~append(em~calc("", "Z-ADD", "0", "HMANY", 7, 0))
      if openRow > 0 then R~append(em~calc("", "Z-ADD", "0", "HOPEN", 7, 0))
      do one over ownSums
        R~append(em~calc("", "Z-ADD", "0", one~shown, 13, one~decimals))
      end
      R~append(em~calc("SNUM", "IFGT", "0"))
      R~append(em~calc("SNUM", "CHAIN", xRec, "", "", "", "52"))
      R~append(em~calc("*IN52", "IFEQ", "'0'"))
      if howMany \== .nil then R~append(em~calc("", "Z-ADD", xCount, "HMANY"))
      if openRow > 0 then R~append(em~calc("", "Z-ADD", xOpen, "HOPEN"))
      do one over ownSums
        R~append(em~calc("", "Z-ADD", one~from, one~shown))
      end
      R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
    end
    do entry over worded
      R~append(em~calc("", "SETOF", "", "", "", "", entry~ind))
      R~append(em~calc(entry~col~name, "IFEQ", entry~value))
      R~append(em~calc("", "SETON", "", "", "", "", entry~ind))
      R~append(em~calc("", "END", ""))
    end
    if marks~items > 0 then do
      /* the mark of the record on the screen */
      R~append(em~calc("", "SETOF", "", "", "", "", "69"))
      R~append(em~calc("SNUM", "IFGT", "0"))
      R~append(em~calc("*IN60", "ANDEQ", "'0'"))
      R~append(em~calc("*IN63", "ANDEQ", "'0'"))
      do pair over marks
        compare = "IFEQ"
        if pair[2] == "over" then compare = "IFGT"
        if pair[2] == "under" then compare = "IFLT"
        R~append(em~calc(pair[1]~name, compare, pair[3]))
        R~append(em~calc("", "SETON", "", "", "", "", "69"))
        R~append(em~calc("", "END", ""))
      end
      R~append(em~calc("", "END", ""))
    end
    if dueing & lst~dueMark then do
      if marks~items == 0 then R~append(em~calc("", "SETOF", "", "", "", "", "69"))
      R~append(em~calc("DLATE", "IFEQ", "1"))
      R~append(em~calc("", "SETON", "", "", "", "", "69"))
      R~append(em~calc("", "END", ""))
    end
    R~append(em~calc("", "EXFMT", dRec))
    do while off \== ""
      R~append(em~calc("", "SETOF", "", "", "", "", off~left(6)))
      off = off~substr(7)
    end
    R~append(em~calc("", "SETOF", "", "", "", "", "406061"))
    R~append(em~calc("", "SETOF", "", "", "", "", "6263"))
    if kids~items > 0 then R~append(em~calc("", "SETOF", "", "", "", "", "64"))
    do up over ups
      R~append(em~calc("", "SETOF", "", "", "", "", up~missing))
      if up~shut then R~append(em~calc("", "SETOF", "", "", "", "", up~shutInd))
    end
    if closing then do
      R~append(em~calc("", "SETOF", "", "", "", "", "1617"))
      R~append(em~calc("", "SETOF", "", "", "", "", "18"))
    end
    do n = 20 to ruleInd
      R~append(em~calc("", "SETOF", "", "", "", "", n))
    end
    do one over calls
      do pair over one~inds
        R~append(em~calc("", "SETOF", "", "", "", "", pair[2]))
      end
    end
    do one over ruleCalls
      R~append(em~calc("", "SETOF", "", "", "", "", one~ind))
    end
    em~freshLogic
    do entry over acts
      R~append("      * F"entry~fkey":" entry~act~name "on the record with the number")
      R~append(em~calc("*IN"entry~fkey~right(2, "0"), "IFEQ", "'1'"))
      R~append(em~calc("SNUM", "CHAIN", pfRec, "", "", "", "50"))
      R~append(em~calc("*IN50", "IFEQ", "'1'"))
      R~append(em~calc("", "SETON", "", "", "", "", "60"))
      R~append(em~calc("", "ELSE", ""))
      if closing then do
        R~append(em~calc("DCLOS", "IFNE", "0"))
        R~append(em~calc("", "SETON", "", "", "", "", "16"))
        R~append(em~calc("", "ELSE", ""))
      end
      self~saveSums(R, em, ups)
      em~logic(R, entry~act, names, indicatorOf)
      R~append(em~calc("", "SETON", "", "", "", "", "62"))
      do n over entry~inds
        R~append(em~calc("*IN"n, "IFEQ", "'1'"))
        R~append(em~calc("", "SETOF", "", "", "", "", "62"))
        R~append(em~calc("", "END", ""))
      end
      R~append(em~calc("*IN62", "IFEQ", "'1'"))
      self~listSettle(R, em, lst, cls, cols)
      R~append(em~calc("", "UPDAT", pfRec))
      self~moveSums(R, em, ups)
      R~append(em~calc("", "END", ""))
      if closing then R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
    end
    if closing then self~closeCalc(R, em, closeKey, pfRec, xRec, xOpen, xShut, kids~items > 0, ups, calls, cols)
    if self~has(lst, "add") then do
      R~append("      * F6: add, with the next number")
      R~append(em~calc("*IN06", "IFEQ", "'1'"))
      R~append(em~calc("", "EXSR", "CHECK"))
      R~append(em~calc("*IN40", "IFEQ", "'0'"))
      adding = .false
      do one over ruleCalls
        R~append("      * the rule of the" one~r~owner~cls~name)
        R~append(em~calc("*IN40", "IFEQ", "'0'"))
        R~append(em~calc("", "Z-ADD", one~up~field, "PONO", 7, 0))
        R~append(em~calc("", "Z-ADD", "0", "PRC", 3, 0))
        R~append(em~calc("", "CALL", "'"one~r~rpgCall~program"'"))
        R~append(em~calc("", "PARM", "", "PONO"))
        R~append(em~calc("", "PARM", "", "PRC"))
        R~append(em~calc("PRC", "IFEQ", "1"))
        R~append(em~calc("", "SETON", "", "", "", "", one~ind"40"))
        R~append(em~calc("", "END", ""))
        R~append(em~calc("", "END", ""))
        adding = .true
      end
      if ruleCalls~items > 0 then R~append(em~calc("*IN40", "IFEQ", "'0'"))
      do one over calls
        if one~on \== "add" then iterate
        adding = .true
        self~callAction(R, em, one, cols, "40")
      end
      if ruleCalls~items > 0 then R~append(em~calc("", "END", ""))
      if adding then R~append(em~calc("*IN40", "IFEQ", "'0'"))
      R~append(em~calc("1", "CHAIN", nfRec, "", "", "", "52"))
      R~append(em~calc("", "Z-ADD", "NEXTNO", "NUM"))
      do col over cols
        if \col~given then R~append(em~calc("", "Z-ADD", col~f~initial, col~name))
      end
      self~listSettle(R, em, lst, cls, cols)
      if keepDay then do
        self~today(R, em)
        R~append(em~calc("", "Z-ADD", "TODAY", "DADD"))
      end
      if closing then R~append(em~calc("", "Z-ADD", "0", "DCLOS"))
      R~append(em~calc("", "WRITE", pfRec))
      if kids~items > 0 then do
        R~append(em~calc("", "Z-ADD", "NUM", xKey, 7, 0))
        R~append(em~calc("", "Z-ADD", "0", xCount))
        R~append(em~calc("", "Z-ADD", "0", xOpen, 7, 0))
        R~append(em~calc("", "Z-ADD", "0", xShut, 1, 0))
        do i = 1 to lst~ownerTotals~items
          R~append(em~calc("", "Z-ADD", "0", base~left(4)~strip"T"i, 13, lst~ownerTotals[i]~places))
        end
        R~append(em~calc("", "WRITE", xRec))
      end
      do up over ups
        self~countOwner(R, em, up, up~field, "ADD", .true)
      end
      R~append(em~calc("", "ADD", "1", "NEXTNO"))
      R~append(em~calc("", "ADD", "1", "CNT"))
      R~append(em~calc("", "UPDAT", nfRec))
      R~append(em~calc("", "Z-ADD", "NUM", "SNUM"))
      R~append(em~calc("", "SETON", "", "", "", "", "61"))
      R~append(em~calc("", "END", ""))
      if adding then R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
    end
    if self~has(lst, "change") then do
      R~append("      * F10: change the record; the typed values are kept over the read")
      R~append(em~calc("*IN10", "IFEQ", "'1'"))
      R~append(em~calc("", "EXSR", "CHECK"))
      R~append(em~calc("*IN40", "IFEQ", "'0'"))
      do col over cols
        if \col~given then iterate
        if col~text then R~append(em~calc("", "MOVE", col~name, col~work, col~length))
        else R~append(em~calc("", "Z-ADD", col~name, col~work, col~length, col~decimals))
      end
      do up over ups
        R~append(em~calc("", "Z-ADD", up~field, up~typed, 7, 0))
      end
      R~append(em~calc("SNUM", "CHAIN", pfRec, "", "", "", "50"))
      self~saveSums(R, em, ups)
      do up over ups
        R~append(em~calc("", "Z-ADD", up~field, up~old, 7, 0))
        R~append(em~calc("", "Z-ADD", up~typed, up~field))
      end
      R~append(em~calc("*IN50", "IFEQ", "'1'"))
      R~append(em~calc("", "SETON", "", "", "", "", "60"))
      R~append(em~calc("", "END", ""))
      do col over cols
        if \col~given then iterate
        if col~text then R~append(em~calc("", "MOVE", col~work, col~name))
        else R~append(em~calc("", "Z-ADD", col~work, col~name))
      end
      R~append(em~calc("*IN50", "IFEQ", "'0'"))
      if closing then do
        R~append(em~calc("DCLOS", "IFNE", "0"))
        R~append(em~calc("", "SETON", "", "", "", "", "16"))
        R~append(em~calc("", "ELSE", ""))
      end
      self~listSettle(R, em, lst, cls, cols)
      R~append(em~calc("", "UPDAT", pfRec))
      do up over ups
        /* a total moves with the value, whether or not the owner does */
        if up~sums~items == 0 then R~append(em~calc(up~old, "IFNE", up~field))
        self~countOwner(R, em, up, up~old, "SUB", .true, .false, .true)
        self~countOwner(R, em, up, up~field, "ADD", .true)
        if up~sums~items == 0 then R~append(em~calc("", "END", ""))
      end
      R~append(em~calc("", "SETON", "", "", "", "", "62"))
      if closing then R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
    end
    if self~has(lst, "remove") then do
      R~append("      * F11: remove the record with the number")
      R~append(em~calc("*IN11", "IFEQ", "'1'"))
      R~append(em~calc("SNUM", "CHAIN", pfRec, "", "", "", "50"))
      R~append(em~calc("*IN50", "IFEQ", "'1'"))
      R~append(em~calc("", "SETON", "", "", "", "", "60"))
      R~append(em~calc("", "ELSE", ""))
      if kids~items > 0 then do
        R~append(em~calc("", "Z-ADD", "0", xCount, 7, 0))
        R~append(em~calc("SNUM", "CHAIN", xRec, "", "", "", "56"))
        R~append(em~calc(xCount, "IFGT", "0"))
        R~append(em~calc("", "SETON", "", "", "", "", "64"))
        R~append(em~calc("", "ELSE", ""))
        R~append(em~calc("*IN56", "IFEQ", "'0'"))
        R~append(em~calc("", "DELET", xRec))
        R~append(em~calc("", "END", ""))
      end
      do up over ups
        if closing then do
          self~countOwner(R, em, up, up~field, "SUB")
          R~append(em~calc("DCLOS", "IFEQ", "0"))
          self~countOwner(R, em, up, up~field, "SUB", .true, .true)
          R~append(em~calc("", "END", ""))
        end
        else self~countOwner(R, em, up, up~field, "SUB", .true)
      end
      R~append(em~calc("", "DELET", pfRec))
      R~append(em~calc("1", "CHAIN", nfRec, "", "", "", "52"))
      R~append(em~calc("", "SUB", "1", "CNT"))
      R~append(em~calc("", "UPDAT", nfRec))
      do col over cols
        if col~text then R~append(em~calc("", "MOVE", "*BLANKS", col~name))
        else R~append(em~calc("", "Z-ADD", "0", col~name))
      end
      R~append(em~calc("", "SETON", "", "", "", "", "63"))
      if kids~items > 0 then R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
    end
    R~append("      * F5: show the record with the number")
    R~append(em~calc("*IN05", "IFEQ", "'1'"))
    R~append(em~calc("SNUM", "CHAIN", pfRec, "", "", "", "50"))
    R~append(em~calc("*IN50", "IFEQ", "'1'"))
    R~append(em~calc("", "SETON", "", "", "", "", "60"))
    R~append(em~calc("", "END", ""))
    R~append(em~calc("", "END", ""))
    if finds~items > 0 then do
      R~append("      * F4: the next record that has the typed text")
      R~append(em~calc("", "SETOF", "", "", "", "", "5859"))
      R~append(em~calc("*IN04", "IFEQ", "'1'"))
      R~append(em~calc("' '", "CHEKR", "FWHAT", "FLEN", 3, 0))
      R~append(em~calc("FLEN", "IFEQ", "0"))
      R~append(em~calc("", "SETON", "", "", "", "", "59"))
      R~append(em~calc("", "ELSE", ""))
      R~append(em~calc("FLO:FHI", "XLATE", "FWHAT", "FUP", findLength))
      R~append(em~calc("", "SETOF", "", "", "", "", "57"))
      R~append(em~calc("", "Z-ADD", "CNT", "FTRY", 7, 0))
      R~append(em~calc("SNUM", "SETGT", pfRec))
      R~append(em~calc("FTRY", "DOWGT", "0"))
      R~append(em~calc("*IN57", "ANDEQ", "'0'"))
      R~append(em~calc("", "READ", pfRec, "", "", "", "    51"))
      R~append(em~calc("*IN51", "IFEQ", "'1'"))
      R~append(em~calc("*LOVAL", "SETLL", pfRec))
      R~append(em~calc("", "READ", pfRec, "", "", "", "    51"))
      R~append(em~calc("", "END", ""))
      longest = 0
      do col over finds
        longest = max(longest, col~length)
      end
      do col over finds
        R~append(em~calc("*IN57", "IFEQ", "'0'"))
        if closing & lst~hideClosed then R~append(em~calc("DCLOS", "ANDEQ", "0"))
        R~append(em~calc("", "MOVE", "*BLANKS", "FHAY", longest))
        if col~text then do
          R~append(em~calc("FLO:FHI", "XLATE", col~name, "FHAY"))
          R~append(em~calc("FUP:FLEN", "SCAN", "FHAY", "FPOS", 3, 0, "    57"))
        end
        else do
          /* the digits end the field; the look starts at the first that is not a
             leading 0, and at the last digit when the number is 0 */
          R~append(em~calc("", "MOVE", col~name, "FHAY"))
          R~append(em~calc("'0 '", "CHECK", "FHAY", "FZ", 3, 0))
          R~append(em~calc("FZ", "IFEQ", "0"))
          R~append(em~calc("", "Z-ADD", longest, "FZ"))
          R~append(em~calc("", "END", ""))
          /* only when what was typed is no longer than the digits */
          R~append(em~calc("FZ", "ADD", "FLEN", "FEND", 3, 0))
          R~append(em~calc("FEND", "IFLE", longest + 1))
          R~append(em~calc("FUP:FLEN", "SCAN", "FHAY:FZ", "FPOS", 3, 0, "    57"))
          R~append(em~calc("", "END", ""))
        end
        R~append(em~calc("", "END", ""))
      end
      R~append(em~calc("", "SUB", "1", "FTRY"))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("*IN57", "IFEQ", "'1'"))
      R~append(em~calc("", "Z-ADD", "NUM", "SNUM"))
      R~append(em~calc("", "ELSE", ""))
      R~append(em~calc("", "SETON", "", "", "", "", "58"))
      R~append(em~calc("SNUM", "CHAIN", pfRec, "", "", "", "50"))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
    end
    R~append("      * F8: the next record of the list; behind the last one, the first")
    if closing & lst~hideClosed then do
      R~append(em~calc("*IN08", "IFEQ", "'1'"))
      R~append(em~calc("", "Z-ADD", "CNT", "FTRY", 7, 0))
      R~append(em~calc("SNUM", "SETGT", pfRec))
      R~append(em~calc("FTRY", "DOWGT", "0"))
      R~append(em~calc("", "READ", pfRec, "", "", "", "    51"))
      R~append(em~calc("*IN51", "IFEQ", "'1'"))
      R~append(em~calc("*LOVAL", "SETLL", pfRec))
      R~append(em~calc("", "READ", pfRec, "", "", "", "    51"))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("", "SUB", "1", "FTRY"))
      R~append(em~calc("*IN51", "IFEQ", "'0'"))
      R~append(em~calc("DCLOS", "ANDEQ", "0"))
      R~append(em~calc("", "Z-ADD", "NUM", "SNUM"))
      R~append(em~calc("", "Z-ADD", "0", "FTRY"))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("SNUM", "CHAIN", pfRec, "", "", "", "50"))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
    end
    else do
    R~append(em~calc("*IN08", "IFEQ", "'1'"))
    R~append(em~calc("SNUM", "SETGT", pfRec))
    R~append(em~calc("", "READ", pfRec, "", "", "", "    51"))
    R~append(em~calc("*IN51", "IFEQ", "'1'"))
    R~append(em~calc("*LOVAL", "SETLL", pfRec))
    R~append(em~calc("", "READ", pfRec, "", "", "", "    51"))
    R~append(em~calc("", "END", ""))
    R~append(em~calc("*IN51", "IFEQ", "'0'"))
    R~append(em~calc("", "Z-ADD", "NUM", "SNUM"))
    R~append(em~calc("", "END", ""))
    R~append(em~calc("", "END", ""))
    R~append(em~calc("", "END", ""))
    end
    R~append(em~calc("", "SETON", "", "", "", "", "LR"))
    R~append("      * the record with the next number and the count; made when it is not there")
    R~append(em~calc("COUNT", "BEGSR", ""))
    R~append(em~calc("1", "CHAIN", nfRec, "", "", "", "52"))
    R~append(em~calc("*IN52", "IFEQ", "'1'"))
    R~append(em~calc("", "Z-ADD", "1", "NEXTNO"))
    R~append(em~calc("", "Z-ADD", "0", "CNT"))
    R~append(em~calc("", "WRITE", nfRec))
    R~append(em~calc("", "END", ""))
    R~append(em~calc("", "ENDSR", ""))
    R~append("      * the rules of the given values; the first broken one is said")
    R~append(em~calc("CHECK", "BEGSR", ""))
    do col over cols
      if \col~given | col~said == "" then iterate
      /* dev59: a value that the screen has no room for cannot be typed; its rule would refuse every record */
      if col~ind == .nil then do
        em~notes~append("list of" lst~plural": '"col~f~name"' is not on the screen, so it stays empty and its rule is not checked in RPG III.")
        iterate
      end
      R~append(em~calc("*IN40", "IFEQ", "'0'"))
      if col~text then do
        R~append(em~calc(col~name, "IFEQ", "*BLANKS"))
        R~append(em~calc("", "SETON", "", "", "", "", col~ind"40"))
        R~append(em~calc("", "END", ""))
      end
      else do
        R~append(em~calc(col~name, "IFLT", col~low))
        R~append(em~calc("", "SETON", "", "", "", "", col~ind"40"))
        R~append(em~calc("", "END", ""))
        R~append(em~calc(col~name, "IFGT", col~high))
        R~append(em~calc("", "SETON", "", "", "", "", col~ind"40"))
        R~append(em~calc("", "END", ""))
      end
      R~append(em~calc("", "END", ""))
    end
    do up over ups
      R~append(em~calc("*IN40", "IFEQ", "'0'"))
      R~append(em~calc(up~field, "CHAIN", up~rec, "", "", "", up~nf))
      R~append(em~calc("*IN"up~nf, "IFEQ", "'1'"))
      R~append(em~calc("", "SETON", "", "", "", "", up~missing"40"))
      R~append(em~calc("", "END", ""))
      if up~shut then do
        R~append(em~calc("*IN"up~nf, "IFEQ", "'0'"))
        R~append(em~calc(up~flag, "IFEQ", "1"))
        R~append(em~calc("", "SETON", "", "", "", "", up~shutInd"40"))
        R~append(em~calc("", "END", ""))
        R~append(em~calc("", "END", ""))
      end
      R~append(em~calc("", "END", ""))
    end
    R~append(em~calc("", "ENDSR", ""))
    out~append(em~file(library"/"program".rpg", R))
    do pending over programs
      entry = pending~action
      call = pending~call
      em~freshLogic
      A = .array~new
      A~append("      *" em~header)
      A~append("      * Program" call~program": '"entry~act~name"' on the" cls~name "with the number given. RPG III.")
      A~append("     F"pf~left(7)" UF  E           K        DISK")
      do up over ups
        if up~sums~items > 0 then A~append("     F"up~file~left(7)" UF  E           K        DISK")
      end
      A~append(em~calc("*ENTRY", "PLIST", ""))
      A~append(em~calc("", "PARM", "", "PONO", 7, 0))
      if call~arg \== .nil then A~append(em~calc("", "PARM", "", call~arg~short, call~arg~digits, call~arg~decimals))
      A~append(em~calc("", "PARM", "", "PRC", 3, 0))
      A~append(em~calc("", "Z-ADD", "0", "PRC"))
      A~append(em~calc("PONO", "CHAIN", pfRec, "", "", "", "50"))
      A~append(em~calc("*IN50", "IFEQ", "'1'"))
      A~append(em~calc("", "Z-ADD", "60", "PRC"))
      A~append(em~calc("", "ELSE", ""))
      if closing then do
        A~append(em~calc("DCLOS", "IFNE", "0"))
        A~append(em~calc("", "Z-ADD", "16", "PRC"))
        A~append(em~calc("", "ELSE", ""))
      end
      self~saveSums(A, em, ups)
      em~logic(A, entry~act, names, indicatorOf)
      do n over entry~inds
        A~append(em~calc("*IN"n, "IFEQ", "'1'"))
        A~append(em~calc("", "Z-ADD", n, "PRC"))
        A~append(em~calc("", "END", ""))
      end
      A~append(em~calc("PRC", "IFEQ", "0"))
      self~listSettle(A, em, lst, cls, cols)
      A~append(em~calc("", "UPDAT", pfRec))
      self~moveSums(A, em, ups)
      A~append(em~calc("", "END", ""))
      if closing then A~append(em~calc("", "END", ""))
      A~append(em~calc("", "END", ""))
      A~append(em~calc("", "SETON", "", "", "", "", "LR"))
      A~append(em~calc("", "RETRN", ""))
      out~append(em~file(library"/"call~program".rpg", A))
    end

    do pending over ruleProgs
      r = pending~rule
      call = pending~call
      bad = "IFNE"
      if r~op == "not" then bad = "IFEQ"
      if r~op == "over" then bad = "IFGT"
      if r~op == "under" then bad = "IFLT"
      A = .array~new
      A~append("      *" em~header)
      A~append("      * Program" call~program": 1 when the" cls~name "with the number given breaks a rule. RPG III.")
      A~append("     F"pf~left(7)" IF  E           K        DISK")
      A~append(em~calc("*ENTRY", "PLIST", ""))
      A~append(em~calc("", "PARM", "", "PONO", 7, 0))
      A~append(em~calc("", "PARM", "", "PRC", 3, 0))
      A~append(em~calc("", "Z-ADD", "0", "PRC"))
      A~append(em~calc("PONO", "CHAIN", pfRec, "", "", "", "50"))
      A~append(em~calc("*IN50", "IFEQ", "'0'"))
      A~append(em~calc(call~column, bad, r~value))
      A~append(em~calc("", "Z-ADD", "1", "PRC"))
      A~append(em~calc("", "END", ""))
      A~append(em~calc("", "END", ""))
      A~append(em~calc("", "SETON", "", "", "", "", "LR"))
      A~append(em~calc("", "RETRN", ""))
      out~append(em~file(library"/"call~program".rpg", A))
    end

    /* ---- the test, on AlchemyOS4 */
    T = .array~new
    T~append("/* Test of" program", its records in" pf "and its screen" display "on AlchemyOS4:" em~header "*/")
    T~append("signal on syntax")
    T~append('root = SysTempFileName("/tmp/p42-os4-??????")')
    T~append("s = .As400System~new(root)")
    T~append('j = s~newJob("D", "QSECOFR")')
    T~append('made = s~attach(j, "'library'", "'library'")~toString')
    T~append('if made~pos("NOT created") > 0 | made~pos("'program' *PGM") == 0 | made~pos("'pf' *FILE") == 0 then do')
    T~append("  say made")
    T~append('  say "FAIL a file or the program is not created"')
    T~append("  exit 1")
    T~append("end")
    T~append('w = .As400Session~new(s, "DSP01")')
    T~append('ignore = w~send("USER=QSECOFR")')
    T~append('ignore = w~send("CMDLINE=CHGCURLIB' library'")')
    T~append("checks = 0")
    T~append('if w~state == "PROGRAM" then ignore = w~send("F3")')
    made = .directory~new
    do up over ups
      /* an owner, made with the program of its own list; its own owners first */
      self~makeOwner(T, up~owner, samples, made)
    end
    /* dev37: where adding one acts on the owner and a second is refused, each of
       the three is added to an owner of its own */
    ownOne = .nil
    do one over calls
      if one~on == "add" & one~w~twice == .true then ownOne = one~up
    end
    if ownOne \== .nil then do 2
      base = ownOne~base
      T~append('ignore = w~send("CMDLINE=CALL' base"L"'")')
      T~append('answer = w~send("'samples[ownOne~owner~cls~name]'; F6")')
      T~append('answer = w~send("F3")')
    end
    sets = .array~new
    if lst~hasEntry("RPGSETS") then sets = lst~rpgSets
    do set over sets
      T~append("ignore = w~send('CMDLINE=RUNSQL SQL(''"set"'') COMMIT(*NONE)')")
    end
    T~append('ignore = w~send("CMDLINE=CALL' program'")')
    T~append('call check w~state == "PROGRAM", "the program runs", w')
    T~append('call check count(w) = 0, "a new list is empty", w')
    first = .nil
    do col over cols
      if first == .nil & col~given & col~row > 0 then first = col
    end
    if self~has(lst, "add") & first \== .nil then do
      do n = 1 to 3
        own = ""
        if ownOne \== .nil then own = "; "ownOne~field"="n
        T~append('answer = w~send("'self~typed(lst, cols, lst~rows[n]) || own'; F6")')
        T~append('call check said(w, "'words["add"]'") & number(w) = 'n', "'cls~name n 'is added and gets the number' n'", w')
      end
      T~append('call check count(w) = 3, "three' lst~plural 'were added", w')
      if ownOne \== .nil then do
        T~append('answer = w~send("'self~typed(lst, cols, lst~rows[1])'; F6") /* the owner was acted on */')
        T~append('call check w~screen[22]~strip \== "" & \said(w, "'words["add"]'") & count(w) = 3, "a second' cls~name "of the same" ownOne~owner~cls~name 'is refused, with the reason", w')
      end
      do up over ups
        oname = up~owner~cls~name
        if up~shut then do
          /* dev35: nothing is added to a closed one */
          T~append('answer = w~send("F3")')
          T~append('ignore = w~send("CMDLINE=CALL' up~base"L"'")')
          T~append('answer = w~send("'samples[oname]'; F6")')
          T~append('shut = number(w)')
          T~append('answer = w~send("SNUM=" || shut || "; F'closeKeys[oname]'")')
          T~append('answer = w~send("F3")')
          T~append('ignore = w~send("CMDLINE=CALL' program'")')
          T~append('had = count(w)')
          T~append('answer = w~send("'self~typed(lst, cols, lst~rows[1])';' up~field'=" || shut || "; F6")')
          T~append('call check said(w, "'up~shutSaid'") & count(w) = had, "nothing is added to a closed' oname'", w')
          /* owner 1 has things */
          if self~blocksClose(lst) then do
            T~append('answer = w~send("F3")')
            T~append('ignore = w~send("CMDLINE=CALL' up~base"L"'")')
            T~append('answer = w~send("SNUM=1; F'closeKeys[oname]'")')
            T~append('call check said(w, "still has open"), "a' oname 'that still has open' lst~plural 'is not closed", w')
          end
          T~append('answer = w~send("F3")')
          T~append('ignore = w~send("CMDLINE=CALL' program'")')
        end
        /* typed() ends with the owners; the last value wins */
        T~append('answer = w~send("'self~typed(lst, cols, lst~rows[1])';' up~field'=9; F6")')
        T~append('call check said(w, "'up~said'") & count(w) = 3, "a' cls~name 'of a' oname 'that is not there is refused", w')
        /* an owner whose list has no remove has nothing to try */
        if self~has(up~owner, "remove") then do
          T~append('answer = w~send("F3")')
          T~append('ignore = w~send("CMDLINE=CALL' up~base"L"'")')
          T~append('had = count(w)')
          T~append('answer = w~send("SNUM=1; F11")')
          T~append('call check said(w, "still has") & count(w) = had, "a' oname 'that still has' lst~plural 'stays", w')
          /* dev33: how many, where the owner's screen says it */
          kinds = 0
          do other over c~lists
            do own over other~owners
              if own~cls~name == oname then kinds = kinds + 1
            end
          end
          if kinds == 1 & up~owner~counts~items == 1 then do
            T~append('answer = w~send("SNUM=1; F5")')
            T~append('many = ""')
            T~append('do line over w~screen')
            T~append('  if line~strip~pos("'self~capital(lst~plural)~left(17)~strip':") == 1 then many = line~strip~word(2)')
            T~append('end')
            T~append('call check many == "" | many > 0, "the screen says how many' lst~plural 'the' oname 'has", w')
          end
          T~append('answer = w~send("F3")')
          T~append('ignore = w~send("CMDLINE=CALL' program'")')
        end
      end
      T~append('answer = w~send("SNUM=2; F5")')
      i = 0
      do col over cols
        if \col~given then do
          if col~row > 0 then T~append('call check shown(w,' col~row',' col~col') =' col~f~initial', "a new' cls~name 'starts with a' col~f~name 'of' col~f~initial'", w')
          iterate
        end
        i = i + 1
        if col~row == 0 then iterate
        if col~text then T~append('call check text(w,' col~row',' col~col',' col~length') == "'lst~rows[2][i]'", "the' col~f~name 'that was added is read back from its record", w')
        else T~append('call check shown(w,' col~row',' col~col') =' lst~rows[2][i]', "the' col~f~name 'that was added is read back from its record", w')
      end
      /* dev29: the words of the choices of record 2 */
      do entry over worded
        col = entry~col
        value = col~f~initial
        if col~given then do
          i = 0
          do other over cols
            if \other~given then iterate
            i = i + 1
            if other~f~name == col~f~name then value = lst~rows[2][i]
          end
        end
        if value \= entry~value then iterate
        T~append('call check w~screen['col~row']~substr('entry~wcol')~strip = "'entry~word'", "the screen says' entry~word 'for the' col~f~name'", w')
      end
      /* dev32: F4 finds by a part of a text, in either case */
      do col over finds
        i = 0
        at = 0
        do other over cols
          if \other~given then iterate
          i = i + 1
          if other~name == col~name then at = i
        end
        if at == 0 then iterate
        part = self~partOf(lst~rows[3][at])
        if part~length == 0 | part~length > findLength then iterate
        /* F4 looks in every such field, from the first record on */
        hitAt = 3
        do n = 2 to 1 by -1
          k = 0
          do other over cols
            if other~given then iterate
            k = k + 1
            do also over finds
              if also~name == other~name then if lst~rows[n][k]~caselessPos(part) > 0 then hitAt = n
            end
          end
        end
        T~append('answer = w~send("SNUM=0; FWHAT='part~upper'; F4")')
        T~append('call check number(w) =' hitAt', "a' cls~name 'is found by a part of its' col~f~name'", w')
        none = "zzqqzz"~left(min(6, findLength))
        T~append('answer = w~send("SNUM=1; FWHAT='none'; F4")')
        T~append('call check said(w, "'noneSaid'") & number(w) = 1, "nothing is found when no' cls~name 'has the text", w')
      end
      /* the noughts before a number are not part of it */
      digits = .false
      noughts = .false
      do col over finds
        if \col~text then digits = .true
        k = 0
        do other over cols
          if other~given then iterate
          k = k + 1
          if other~name == col~name then do n = 1 to 3
            if lst~rows[n][k]~pos("0") > 0 then noughts = .true
          end
        end
      end
      if digits & \noughts then do
        T~append('answer = w~send("SNUM=1; FWHAT=0; F4")')
        T~append('call check said(w, "'noneSaid'") & number(w) = 1, "a 0 before a number is not found in it", w')
      end
      /* the order of the list, by F8 from the first record */
      T~append('answer = w~send("SNUM=0; F8")')
      T~append('order = number(w)')
      T~append('answer = w~send("F8")')
      T~append('order = order number(w)')
      T~append('answer = w~send("F8")')
      T~append('order = order number(w)')
      if lst~order == "newest" then T~append('call check order == "3 2 1", "the newest' cls~name 'comes first", w')
      else if lst~order == "oldest" then T~append('call check order == "1 2 3", "the oldest' cls~name 'comes first", w')
      else T~append('call check order == "1 2 3", "the records come in the order of their numbers", w')
      /* a broken rule */
      i = 0
      do col over cols
        if \col~given then iterate
        i = i + 1
        if col~row == 0 | col~said == "" then iterate
        row = lst~rows[1]~copy
        if col~text then row[i] = ""
        else row[i] = col~high + 1
        if \col~text then do
          /* a number over the limit may not fit the field at all: the field refuses it then */
          if (col~high + 1)~length > col~length - col~decimals then iterate
        end
        T~append('answer = w~send("'self~typed(lst, cols, row)'; F6")')
        T~append('call check said(w, "'col~said'") & count(w) = 3, "refused, and not in the list:' col~said'", w')
      end
      if self~has(lst, "change") then do
        T~append('answer = w~send("SNUM=2;' self~typed(lst, cols, lst~rows[4])'; F10")')
        T~append('call check said(w, "'words["change"]'"), "the' cls~name '2 is changed", w')
        T~append('answer = w~send("SNUM=1; F5")')
        T~append('answer = w~send("SNUM=2; F5")')
        i = 0
        do col over cols
          if \col~given then iterate
          i = i + 1
          if col~row == 0 then iterate
          if col~text then T~append('call check text(w,' col~row',' col~col',' col~length') == "'lst~rows[4][i]'", "the changed' col~f~name 'is in the record", w')
          else T~append('call check shown(w,' col~row',' col~col') =' lst~rows[4][i]', "the changed' col~f~name 'is in the record", w')
        end
        T~append('answer = w~send("SNUM=77;' self~typed(lst, cols, lst~rows[4])'; F10")')
        T~append('call check said(w, "'noSuch'") & count(w) = 3, "a' cls~name 'that is not there cannot be changed", w')
      end
      if self~has(lst, "remove") then do
        T~append('answer = w~send("SNUM=1; F11")')
        T~append('call check said(w, "'words["remove"]'") & count(w) = 2, "the' cls~name '1 is removed", w')
        T~append('answer = w~send("SNUM=1; F5")')
        T~append('call check said(w, "'noSuch'"), "the removed' cls~name 'is gone", w')
        T~append('answer = w~send("SNUM=1; F11")')
        T~append('call check said(w, "'noSuch'") & count(w) = 2, "it cannot be removed twice", w')
      end
      T~append("/* the records are kept: the program ends, and is called again */")
      T~append("was = count(w)")
      T~append('answer = w~send("F3")')
      T~append('ignore = w~send("CMDLINE=CALL' program'")')
      T~append('call check count(w) = was, "the records are there when the program is called again", w')
      T~append('answer = w~send("SNUM=3; F5")')
      if first~text then T~append('call check text(w,' first~row',' first~col',' first~length') == "'lst~rows[3][1]'", "the' cls~name '3 is read back as it was", w')
      else T~append('call check shown(w,' first~row',' first~col') =' lst~rows[3][1]', "the' cls~name '3 is read back as it was", w')
      free = ""
      if ownOne \== .nil then do
        /* a fourth owner that nothing was done to yet */
        T~append('answer = w~send("F3")')
        T~append('ignore = w~send("CMDLINE=CALL' ownOne~base"L"'")')
        T~append('answer = w~send("'samples[ownOne~owner~cls~name]'; F6")')
        T~append('spare = number(w)')
        T~append('answer = w~send("F3")')
        T~append('ignore = w~send("CMDLINE=CALL' program'")')
        free = '; 'ownOne~field'=" || spare || "'
      end
      T~append('answer = w~send("'self~typed(lst, cols, lst~rows[1]) || free'; F6")')
      T~append('call check number(w) = 4, "a number is not used twice, also after the program ended", w')
      /* dev27: a typed value that sets off a change by itself */
      added = 4
      if cls~autos~items > 0 then do a over cls~autos
        at = 0
        i = 0
        trigger = .nil
        target = .nil
        do col over cols
          if col~f~name == a~target then target = col
          if \col~given then iterate
          i = i + 1
          if col~f~name == a~field then do
            trigger = col
            at = i
          end
        end
        if trigger == .nil | target == .nil then iterate
        if trigger~text | target~row == 0 | trigger~row == 0 then iterate
        value = a~value
        step = 1
        if trigger~decimals > 0 then step = 1 / (10 ** trigger~decimals)
        if a~op == "over" then value = a~value + step
        if a~op == "under" then value = a~value - step
        if trigger~low \== .nil then if value < trigger~low | value > trigger~high then iterate
        row = lst~rows[1]~copy
        row[at] = value
        added = added + 1
        T~append('answer = w~send("'self~typed(lst, cols, row)'; F6")')
        T~append('call check number(w) = 'added' & shown(w,' target~row',' target~col') =' a~tvalue', "a' cls~name 'added with a' a~field 'of' value 'gets the' a~target 'of' a~tvalue'", w')
      end
      /* the actions add records of their own, so they come after the steps that count them */
      self~actionSteps(T, c, lst, cls, cols, acts, names, words["change"], noSuch)
      self~markSteps(T, c, lst, cols, acts, names, marks, words["change"])
      if addedRow > 0 then self~addedSteps(T, lst, cols, program, addedRow)
      if dueing then self~dueSteps(T, lst, cols, program, dueRow, marks~items)
      if sums~items > 0 then do
        T~append('/* dev33: each total is the sum over the records */')
        T~append('answer = w~send("SNUM=0; F8")')
        T~append('first = number(w)')
        do n = 1 to sums~items
          T~append('sum'n '= 0')
        end
        T~append('do 50 until number(w) == first')
        n = 0
        do entry over sums
          n = n + 1
          T~append('  sum'n '= sum'n '+ shown(w,' entry~col~row', 24)')
        end
        T~append('  answer = w~send("F8")')
        T~append('end')
        n = 0
        do entry over sums
          n = n + 1
          T~append('call check abs(shown(w,' entry~row', 24) - sum'n') < 0.005, "the total of the' entry~col~f~name 'is the sum over the records", w')
        end
      end
      if closing then self~closeSteps(T, lst, cls, cols, acts, closeKey, closeRow, closedSaid)
    end
    do up over ups
      if \self~has(lst, "remove") | \self~has(up~owner, "remove") then iterate
      /* when nothing belongs to it any more, the owner can be removed */
      T~append('do n = 1 to 40')
      T~append('  answer = w~send("SNUM=" || n || "; F11")')
      T~append('end')
      T~append('call check count(w) = 0, "every' cls~name 'can be removed", w')
      T~append('answer = w~send("F3")')
      T~append('ignore = w~send("CMDLINE=CALL' up~base"L"'")')
      T~append('had = count(w)')
      T~append('answer = w~send("SNUM=1; F11")')
      T~append('call check count(w) = had - 1, "a' up~owner~cls~name 'with no' lst~plural 'left can be removed", w')
      T~append('answer = w~send("F3")')
      T~append('ignore = w~send("CMDLINE=CALL' program'")')
      leave
    end
    /* dev32: the mark, on a new record */
    if first \== .nil & self~has(lst, "add") then do pair over marks
      col = pair[1]
      op = pair[2]
      if col~row == 0 then iterate
      yes = pair[3]
      no = pair[3]
      if op == "over" then yes = pair[3] + 1
      if op == "under" then yes = pair[3] - 1
      if op \== "over" & op \== "under" then no = pair[3] + 1
      if col~given then do
        i = 0
        at = 0
        do other over cols
          if \other~given then iterate
          i = i + 1
          if other~name == col~name then at = i
        end
        do want over .array~of(.array~of(yes, "> 0"), .array~of(no, "= 0"))
          if col~low \== .nil then if want[1] < col~low | want[1] > col~high then iterate
          row = lst~rows[1]~copy
          row[at] = want[1]
          T~append('answer = w~send("'self~typed(lst, cols, row)'; F6")')
          T~append('call check w~screen[2]~pos("** MARKED **")' want[2]', "the mark of a' cls~name 'with a' col~f~name 'of' want[1]'", w')
        end
        leave
      end
    end
    if first \== .nil & self~has(lst, "add") then samples[cls~name] = self~typed(lst, cols, lst~rows[1])
    /* dev38: what the owner's screen counts and adds up moves with one more */
    watched = .array~new
    routines = .array~new
    do up over ups
      owner = up~owner
      if \self~has(lst, "add") | \self~has(owner, "add") then iterate
      labels = .array~new
      froms = .array~new
      if owner~openCounts~items == 1 then if owner~openCounts[1]~cls~name == cls~name then do
        labels~append("Open" lst~plural":")
        froms~append(.nil)
      end
      do one over up~sums
        do tot over owner~ownerTotals
          col = self~column(cols, tot~field~name)
          if tot~kid~cls~name \== cls~name | col == .nil then iterate
          if col~name \== one~from then iterate
          labels~append(("Total" self~label(tot~kid~cls, tot~field~name) "of" tot~kid~plural)~left(32)~strip":")
          froms~append(col)
        end
      end
      if labels~items == 0 then iterate
      watched~append(up~base)
      name = "owned" || watched~items
      number = 1
      extra = ""
      if ownOne \== .nil then do
        if up~field == ownOne~field then number = "o"
        T~append('o = spare(w)')
        extra = "; " || ownOne~field"=' || o || '"
      end
      typedRow = self~typed(lst, cols, lst~rows[1])
      T~append('was = 'name'(w,' number')')
      T~append("answer = w~send('"typedRow || extra"; F6')")
      do j = 1 to labels~items
        if froms[j] \== .nil then T~append('one'j' = shown(w,' froms[j]~row',' froms[j]~col')')
        else T~append('one'j' = 1')
      end
      if closing then T~append('n = number(w)')
      T~append('now = 'name'(w,' number')')
      do j = 1 to labels~items
        T~append("call check now~word("j") = was~word("j") + one"j", ""the" owner~cls~name "screen adds the new one to" labels[j]~strip("T", ":")~lower""", w")
      end
      if closing then do
        T~append('answer = w~send("SNUM=" || n || "; F'closeKey'")')
        T~append('after = 'name'(w,' number')')
        do j = 1 to labels~items
          left = "now~word("j")"
          if froms[j] == .nil then left = "was~word("j")"
          T~append("call check after~word("j") =" left", ""closed, the" owner~cls~name "screen shows what it should for" labels[j]~strip("T", ":")~lower""", w")
        end
      end
      R = .array~new
      R~append(name": procedure")
      R~append("  use arg w, number")
      R~append('  answer = w~send("F3")')
      R~append('  ignore = w~send("CMDLINE=CALL' up~base"L"'")')
      R~append('  answer = w~send("SNUM=" || number || "; F5")')
      R~append('  out = ""')
      do j = 1 to labels~items
        R~append("  value = '?'")
        R~append('  do line over w~screen')
        R~append("    at = line~pos('"labels[j]"')")
        R~append("    if at > 0 then value = line~substr(at +" labels[j]~length")~word(1)~changestr(',', '')")
        R~append('  end')
        R~append("  out = out value")
      end
      R~append('  answer = w~send("F3")')
      R~append('  ignore = w~send("CMDLINE=CALL' program'")')
      R~append("  return out~strip")
      R~append("")
      routines~append(R)
    end
    /* dev40: each rule of a new thing is broken in the record of the thing it
       belongs to, tried, and put right */
    do one over ruleCalls
      r = one~r
      if r~breaks == .nil then iterate
      good = lst~ownerSets[r~slot][r~field]
      extra = ""
      if ownOne \== .nil then do
        T~append('o = spare(w)')
        extra = "; " || ownOne~field"=' || o || '"
      end
      typedRow = self~typed(lst, cols, lst~rows[1]) || extra
      set = "CMDLINE=RUNSQL SQL(''UPDATE" r~rpgCall~file "SET" r~rpgCall~column "="
      T~append("ignore = w~send('F3')")
      T~append("ignore = w~send('"set r~breaks "WHERE NUM = 1'') COMMIT(*NONE)')")
      T~append("ignore = w~send('CMDLINE=CALL" program"')")
      T~append("had = count(w)")
      T~append("answer = w~send('"typedRow"; F6')")
      T~append('call check said(w, "'one~said'") & count(w) = had, "refused by the rule of the' r~owner~cls~name'", w')
      T~append("ignore = w~send('F3')")
      T~append("ignore = w~send('"set good "WHERE NUM = 1'') COMMIT(*NONE)')")
      T~append("ignore = w~send('CMDLINE=CALL" program"')")
      T~append("answer = w~send('"typedRow"; F6')")
      T~append('call check count(w) = had + 1, "added when the' r~owner~cls~name 'fits the rule", w')
    end
    /* dev37: closing one does the owner's action: the same owner takes another */
    again = .false
    do one over calls
      if one~on == "close" & one~w~again == .true then again = .true
    end
    if ownOne \== .nil & again & closing then do
      T~append('o = spare(w)')
      T~append('answer = w~send("'self~typed(lst, cols, lst~rows[1])'; 'ownOne~field'=" || o || "; F6")')
      T~append('n = number(w)')
      T~append('had = count(w)')
      T~append('answer = w~send("'self~typed(lst, cols, lst~rows[1])'; 'ownOne~field'=" || o || "; F6") /* the owner was acted on */')
      T~append('call check count(w) = had, "while it is open, its' ownOne~owner~cls~name 'takes no second", w')
      T~append('answer = w~send("SNUM=" || n || "; F'closeKey'")')
      T~append('call check said(w, "'closedSaid'"), "it is closed", w')
      T~append('answer = w~send("'self~typed(lst, cols, lst~rows[1])'; 'ownOne~field'=" || o || "; F6") /* the owner was acted on */')
      T~append('call check count(w) = had + 1, "closed, its' ownOne~owner~cls~name 'can be taken again", w')
    end
    T~append("s~powerDown")
    T~append('say "PASS rpg3 records on AlchemyOS4:" checks "checks"')
    T~append("exit 0")
    T~append("")
    T~append("syntax:")
    T~append('  say "condition" rc "at line" sigl":" condition("C") condition("D")')
    T~append('  say condition("O")~message')
    T~append("  exit 9")
    T~append("")
    T~append("check: procedure expose checks")
    T~append("  use arg ok, what, w")
    T~append("  if \ok then do")
    T~append("    do line over w~screen")
    T~append('      if line~strip \== "" then say line')
    T~append("    end")
    T~append('    say "FAIL" what')
    T~append("    exit 1")
    T~append("  end")
    T~append("  checks = checks + 1")
    T~append("  return")
    T~append("")
    T~append("/* the rows of the record on the screen, without the message and the keys */")
    T~append("fields: procedure")
    T~append("  use arg w")
    T~append('  all = ""')
    T~append("  do r = 5 to 20")
    T~append('    all = all || "|" || w~screen[r]~strip')
    T~append("  end")
    T~append("  return all")
    T~append("")
    T~append("/* the number that stands in the field of a row */")
    T~append("shown: procedure")
    T~append("  use arg w, row, col")
    T~append('  text = w~screen[row]~substr(col)~word(1)~translate(" ", "_,")~space(0)')
    T~append('  if text~right(1) == "-" then text = "-" || text~left(text~length - 1)')
    T~append('  if text == "" then text = 0')
    T~append("  return text")
    T~append("")
    T~append("number: procedure")
    T~append("  use arg w")
    T~append("  return shown(w, 3, 24)")
    T~append("")
    T~append("count: procedure")
    T~append("  use arg w")
    T~append("  return shown(w, 3, 62)")
    T~append("")
    T~append("/* the text that stands in a field, which can go over more than one row */")
    T~append("text: procedure")
    T~append("  use arg w, row, col, length")
    T~append('  all = ""')
    T~append("  do r = row to 24")
    T~append("    all = all || w~screen[r]~left(80)")
    T~append("  end")
    T~append('  return all~substr(col, length)~translate(" ", "_")~strip')
    T~append("")
    T~append("said: procedure")
    T~append("  use arg w, message")
    T~append("  return w~screen[22]~pos(message) > 0")
    T~append("")
    if ownOne \== .nil then do
      /* dev37: an add that is meant to succeed goes to an owner nothing was
         done to yet: one that was acted on refuses the next */
      tail = ownOne~field'=1;'
      do i = 1 to T~items
        line = T[i]
        if line~pos(tail) == 0 | line~pos('F6")') == 0 | line~countStr(ownOne~field"=") \= 1 then iterate
        if line~pos("the owner was acted on") > 0 then iterate
        T[i] = line~changeStr(tail, ownOne~field'=" || spare(w) || ";')
      end
      T~append("spare: procedure")
      T~append("  use arg w")
      T~append('  ignore = w~send("F3")')
      T~append('  ignore = w~send("CMDLINE=CALL' ownOne~base"L"'")')
      T~append('  answer = w~send("'samples[ownOne~owner~cls~name]'; F6")')
      T~append("  n = number(w)")
      T~append('  ignore = w~send("F3")')
      do set over sets
        T~append("  ignore = w~send('CMDLINE=RUNSQL SQL(''"set"'') COMMIT(*NONE)')")
      end
      T~append('  ignore = w~send("CMDLINE=CALL' program'")')
      T~append("  return n")
      T~append("")
    end
    do R over routines
      T~appendAll(R)
    end
    T~append('::requires "As400System.cls"')
    T~append('::requires "As400Session.cls"')
    out~append(em~file("test_"program~lower"_os4.rex", T))
    em~addRun("", "rexx test_"program~lower"_os4.rex")
  end

::method libraryOf
  use arg lst
  if lst~cls~package == "" then return "P42"
  return lst~cls~package~upper~space(0)~left(10)~strip

::method kidWords
  use arg kids
  words = ""
  do k over kids
    if words \== "" then words = words "or"
    words = words k~plural
  end
  return words

/* dev31: one more, or one less, belongs to the owner with the number */
::method countOwner
  use arg R, em, up, number, op, openToo = .false, openOnly = .false, saved = .false
  R~append(em~calc(number, "CHAIN", up~rec, "", "", "", up~nf))
  R~append(em~calc("*IN"up~nf, "IFEQ", "'0'"))
  if \openOnly then R~append(em~calc("", op, "1", up~count))
  if (openToo | openOnly) & up~blocks then R~append(em~calc("", op, "1", up~open))
  if \openOnly then do one over up~sums
    if saved then R~append(em~calc("", op, one~save, one~into))
    else R~append(em~calc("", op, one~from, one~into))
  end
  R~append(em~calc("", "UPDAT", up~rec))
  R~append(em~calc("", "END", ""))

/* dev38: the values of the record as they were, and the owner's totals moved on */
::method saveSums
  use arg R, em, ups
  do up over ups
    do one over up~sums
      R~append(em~calc("", "Z-ADD", one~from, one~save, one~digits, one~decimals))
    end
  end

::method moveSums
  use arg R, em, ups
  do up over ups
    if up~sums~items == 0 then iterate
    R~append(em~calc(up~field, "CHAIN", up~rec, "", "", "", up~nf))
    R~append(em~calc("*IN"up~nf, "IFEQ", "'0'"))
    do one over up~sums
      R~append(em~calc("", "SUB", one~save, one~into))
      R~append(em~calc("", "ADD", one~from, one~into))
    end
    R~append(em~calc("", "UPDAT", up~rec))
    R~append(em~calc("", "END", ""))
  end

/* dev37: every action of these has a program the owner's list wrote */
::method callable
  use arg which, ups
  if which~items > 1 then return .false
  do w over which
    if w~rpgCall == .nil then return .false
    if w~kind == "field" then if w~field~type == "text" then return .false
    found = .false
    do up over ups
      if up~owner~cls~name == w~owner~cls~name then found = .true
    end
    if \found then return .false
  end
  return .true

/* dev37: call the program of the owner's action; a reason it gives is shown */
::method callAction
  use arg R, em, one, cols, errorInd
  w = one~w
  call = w~rpgCall
  R~append("      * '"w~act~name"' on the" w~owner~cls~name)
  R~append(em~calc("", "Z-ADD", one~up~field, "PONO", 7, 0))
  if call~arg \== .nil then do
    value = 1
    if w~kind == "number" then value = w~value
    if w~kind == "field" then value = self~column(cols, w~field~name)~name
    R~append(em~calc("", "Z-ADD", value, "PAR"w~rpgCall~program~right(2), call~arg~digits, call~arg~decimals))
  end
  R~append(em~calc("", "Z-ADD", "0", "PRC", 3, 0))
  R~append(em~calc("", "CALL", "'"call~program"'"))
  R~append(em~calc("", "PARM", "", "PONO"))
  if call~arg \== .nil then R~append(em~calc("", "PARM", "", "PAR"call~program~right(2)))
  R~append(em~calc("", "PARM", "", "PRC"))
  do pair over one~inds
    R~append(em~calc("PRC", "IFEQ", pair[1]))
    R~append(em~calc("", "SETON", "", "", "", "", pair[2] || errorInd))
    R~append(em~calc("", "END", ""))
  end

::method notInList
  use arg cls, act, names
  if act~effects~items == 0 then return "it changes nothing"
  if act~fee \== .nil then return "it takes a fee"
  if act~cond \== .nil then return "it reads a day"
  if act~args~items > 1 then return "it takes more than one value"
  arg = ""
  if act~args~items == 1 then arg = act~args[1]~name
  if arg \== "" & names~hasIndex(arg) then return "its value has the name of a field"
  do e over act~effects
    if e~thing \== .nil & e~thing \== "" then return "it changes another thing"
    if \names~hasIndex(e~field) then return "'"e~field"' is not held in the record"
    if names[e~field]~text then return "'"e~field"' is a text"
  end
  do chk over act~checks
    select
      when chk~kind == "places" then nop
      when chk~kind == "never" then return "it is never permitted"
      when chk~kind == "state" then if \names~hasIndex(chk~field) then return "a rule reads '"chk~field"', which the record does not hold"
      when chk~kind == "least" | chk~kind == "argrange" then if chk~arg \== arg then return "a rule reads a value that is not typed"
      when chk~kind == "argfield" then if \names~hasIndex(chk~field) then return "a rule reads '"chk~field"', which the record does not hold"
      otherwise do
        if \names~hasIndex(chk~field) then return "a rule reads '"chk~field"', which the record does not hold"
        if chk~terms \== .nil then do
          do t over chk~terms
            if t~name \== arg & \names~hasIndex(t~name) then return "a rule reads '"t~name"', which the record does not hold"
          end
        end
        if chk~kind \== "limit" then if \names~hasIndex(chk~bound) then return "a rule reads '"chk~bound"', which the record does not hold"
      end
    end
  end
  return ""

/* dev30: each action twice on a new record.  It is done, and then the record
   holds what the statements say it changes, or it is refused by a rule, and
   then the record is as it was. */
::method actionSteps
  use arg T, c, lst, cls, cols, acts, names, done, noSuch
  if acts~items == 0 then return
  if \self~has(lst, "add") then return
  autoTargets = .array~new
  if cls~autos \== .nil then do a over cls~autos
    autoTargets~append(a~target)
  end
  num = 0
  do entry over acts
    act = entry~act
    send = ""
    value = 1
    if entry~arg \== "" then do
      if names[entry~arg]~row == 0 then iterate
      if c~ranges~hasIndex(entry~arg) then do
        v = c~ranges[entry~arg]
        if v~low > 1 | v~high < 1 then value = v~low
      end
      send = names[entry~arg]~short"="value"; "
    end
    T~append("/* dev30:" act~name "*/")
    T~append('answer = w~send("'self~typed(lst, cols, lst~rows[1])'; F6")')
    T~append('n = number(w)')
    do twice = 1 to 2
      /* the typed value is on the screen before the record is read, so that the two screens compare */
      T~append('answer = w~send("SNUM=" || n || "; ' send'F5")')
      T~append('was = fields(w)')
      i = 0
      do e over act~effects
        i = i + 1
        col = self~column(cols, e~field)
        if col~row > 0 then T~append('b'i '= shown(w,' col~row',' col~col')')
      end
      T~append('answer = w~send("SNUM=" || n || ";' send'F'entry~fkey'")')
      T~append('if said(w, "'done'") then do')
      i = 0
      do e over act~effects
        i = i + 1
        col = self~column(cols, e~field)
        if col~row == 0 | autoTargets~hasItem(e~field) then iterate
        select
          when e~dir == "set" then want = e~value
          when e~dir == "down" then want = "b"i "-" value
          otherwise want = "b"i "+" value
        end
        T~append('  call check shown(w,' col~row',' col~col') =' want', "'act~name "changes the" e~field'", w')
      end
      T~append('  now = fields(w)')
      T~append('  answer = w~send("F8")')
      T~append('  answer = w~send("SNUM=" || n || "; F5")')
      T~append('  call check fields(w) == now, "what' act~name 'changed is kept in the record", w')
      T~append('end')
      T~append('else do')
      T~append('  call check w~screen[22]~strip \== "", "'act~name 'that is not done says why", w')
      T~append('  answer = w~send("SNUM=" || n || "; F5")')
      T~append('  call check fields(w) == was, "a refused' act~name 'leaves the record", w')
      T~append('end')
    end
    T~append('answer = w~send("SNUM=77;' send'F'entry~fkey'")')
    T~append('call check said(w, "'noSuch'"), "'act~name 'on a' cls~name 'that is not there is refused", w')
  end

/* dev32: a mark that only an action can bring about, then every record's mark against its values */
/* dev33: a thing of a list, and before it whatever it belongs to */
::method makeOwner
  use arg T, lst, samples, made
  name = lst~cls~name
  if made~hasIndex(name) | \samples~hasIndex(name) then return
  made[name] = .true
  do own over lst~owners
    self~makeOwner(T, own, samples, made)
  end
  base = lst~rpgBase
  T~append('ignore = w~send("CMDLINE=CALL' base"L"'")')
  T~append('answer = w~send("'samples[name]'; F6")')
  T~append('answer = w~send("F3")')

/* dev34: TODAY, as yyyymmdd, from the date of the job; a year under 40 is in this century */
::method today
  use arg R, em
  R~append(em~calc("", "Z-ADD", "UYEAR", "DY", 4, 0))
  R~append(em~calc("DY", "IFLT", "40"))
  R~append(em~calc("", "ADD", "2000", "DY"))
  R~append(em~calc("", "ELSE", ""))
  R~append(em~calc("", "ADD", "1900", "DY"))
  R~append(em~calc("", "END", ""))
  R~append(em~calc("DY", "MULT", "10000", "TODAY", 8, 0))
  R~append(em~calc("UMONTH", "MULT", "100", "DMD", 4, 0))
  R~append(em~calc("", "ADD", "DMD", "TODAY"))
  R~append(em~calc("", "ADD", "UDAY", "TODAY"))

/* dev34: the day the record with the number is due: as text, and whether it is past */
::method dueCalc
  use arg R, em, pfRec, days
  R~append(em~calc("", "Z-ADD", "0", "DLATE", 1, 0))
  R~append(em~calc("", "MOVE", "*BLANKS", "DUEX", 10))
  R~append(em~calc("SNUM", "IFGT", "0"))
  R~append(em~calc("*IN60", "ANDEQ", "'0'"))
  R~append(em~calc("*IN63", "ANDEQ", "'0'"))
  R~append(em~calc("SNUM", "CHAIN", pfRec, "", "", "", "49"))
  R~append(em~calc("*IN49", "IFEQ", "'0'"))
  R~append(em~calc("DADD", "DIV", "10000", "DY", 4, 0))
  R~append(em~calc("", "MVR", "", "DMD", 4, 0))
  R~append(em~calc("DMD", "DIV", "100", "DM", 2, 0))
  R~append(em~calc("", "MVR", "", "DN", 7, 0))
  R~append(em~calc("", "ADD", days, "DN"))
  /* a month at a time, until the day is in the month */
  R~append(em~calc("", "Z-ADD", "1", "DGO", 1, 0))
  R~append(em~calc("DGO", "DOWEQ", "1"))
  R~append(em~calc("", "Z-ADD", "31", "DML", 2, 0))
  R~append(em~calc("DM", "IFEQ", "4"))
  R~append(em~calc("DM", "OREQ", "6"))
  R~append(em~calc("DM", "OREQ", "9"))
  R~append(em~calc("DM", "OREQ", "11"))
  R~append(em~calc("", "Z-ADD", "30", "DML"))
  R~append(em~calc("", "END", ""))
  R~append(em~calc("DM", "IFEQ", "2"))
  R~append(em~calc("", "Z-ADD", "28", "DML"))
  R~append(em~calc("DY", "DIV", "4", "DQ", 4, 0))
  R~append(em~calc("", "MVR", "", "DR", 1, 0))
  R~append(em~calc("DR", "IFEQ", "0"))
  R~append(em~calc("", "Z-ADD", "29", "DML"))
  R~append(em~calc("", "END", ""))
  R~append(em~calc("", "END", ""))
  R~append(em~calc("DN", "IFGT", "DML"))
  R~append(em~calc("", "SUB", "DML", "DN"))
  R~append(em~calc("", "ADD", "1", "DM"))
  R~append(em~calc("DM", "IFGT", "12"))
  R~append(em~calc("", "Z-ADD", "1", "DM"))
  R~append(em~calc("", "ADD", "1", "DY"))
  R~append(em~calc("", "END", ""))
  R~append(em~calc("", "ELSE", ""))
  R~append(em~calc("", "Z-ADD", "0", "DGO"))
  R~append(em~calc("", "END", ""))
  R~append(em~calc("", "END", ""))
  R~append(em~calc("DY", "MULT", "10000", "DUEDT", 8, 0))
  R~append(em~calc("DM", "MULT", "100", "DMD"))
  R~append(em~calc("", "ADD", "DMD", "DUEDT"))
  R~append(em~calc("", "ADD", "DN", "DUEDT"))
  R~append(em~calc("", "MOVE", "DY", "DWY", 4))
  R~append(em~calc("", "MOVE", "DM", "DWM", 2))
  R~append(em~calc("", "MOVE", "DN", "DWD", 2))
  R~append(em~calc("", "MOVEL", "DWY", "DUEX"))
  R~append(em~calc("", "CAT", "'-':0", "DUEX"))
  R~append(em~calc("", "CAT", "DWM:0", "DUEX"))
  R~append(em~calc("", "CAT", "'-':0", "DUEX"))
  R~append(em~calc("", "CAT", "DWD:0", "DUEX"))
  self~today(R, em)
  R~append(em~calc("TODAY", "IFGT", "DUEDT"))
  R~append(em~calc("", "Z-ADD", "1", "DLATE"))
  R~append(em~calc("", "END", ""))
  R~append(em~calc("", "END", ""))
  R~append(em~calc("", "END", ""))

/* dev34: a new record, on the day it is due and the day after, by the date of the job */
::method dueSteps
  use arg T, lst, cols, program, dueRow, markCount
  days = ""
  if lst~due~how == "field" then do
    i = 0
    do col over cols
      if \col~given then iterate
      i = i + 1
      if col~f~name == lst~due~field~name then days = lst~rows[1][i]
    end
  end
  else days = lst~due~days
  if days == "" then return
  T~append('/* dev34: the day it is due, and overdue by the date of the job */')
  T~append('answer = w~send("'self~typed(lst, cols, lst~rows[1])'; F6")')
  T~append('n = number(w)')
  T~append('answer = w~send("SNUM=" || n || "; F5")')
  T~append('day = .DateTime~today~addDays('days')')
  if dueRow > 0 then T~append('call check w~screen['dueRow']~pos(day~isoDate~left(10)) > 0, "the screen says the day it is due", w')
  if dueRow > 0 then do
    /* over the end of a year, and over the end of February in a leap year */
    do start over .array~of("2027, 12, 31", "2028, 2, 28", "2027, 2, 28")
      T~append('answer = w~send("F3")')
      T~append('d = .DateTime~new('start')')
      T~append('ignore = w~send("CMDLINE=CHGJOB DATE(" || d~standardDate~substr(5, 4) || d~standardDate~substr(3, 2) || ")")')
      T~append('ignore = w~send("CMDLINE=CALL' program'")')
      T~append('answer = w~send("'self~typed(lst, cols, lst~rows[1])'; F6")')
      T~append('answer = w~send("SNUM=" || number(w) || "; F5")')
      T~append('call check w~screen['dueRow']~pos(d~addDays('days')~isoDate~left(10)) > 0, "due from" d~isoDate~left(10) "is on the right day", w')
    end
  end
  if \lst~dueMark then return
  do pass over .array~of(.array~of("day", "= 0", "on the day it is due it is not marked"), .array~of("day~addDays(1)", "> 0", "the day after, it is marked overdue"))
    T~append('answer = w~send("F3")')
    T~append('d = ('pass[1]')~standardDate')
    T~append('ignore = w~send("CMDLINE=CHGJOB DATE(" || d~substr(5, 4) || d~substr(3, 2) || ")")')
    T~append('ignore = w~send("CMDLINE=CALL' program'")')
    T~append('answer = w~send("SNUM=" || n || "; F5")')
    if markCount == 0 | pass[2] == "> 0" then T~append('call check w~screen[2]~pos("** MARKED **")' pass[2]', "'pass[3]'", w')
  end
  T~append('answer = w~send("F3")')
  T~append('d = .DateTime~today~standardDate')
  T~append('ignore = w~send("CMDLINE=CHGJOB DATE(" || d~substr(5, 4) || d~substr(3, 2) || ")")')
  T~append('ignore = w~send("CMDLINE=CALL' program'")')

/* dev39: the day the record with the number was added, as text */
::method addedCalc
  use arg R, em, pfRec
  R~append(em~calc("", "MOVE", "*BLANKS", "ADDX", 10))
  R~append(em~calc("SNUM", "IFGT", "0"))
  R~append(em~calc("*IN60", "ANDEQ", "'0'"))
  R~append(em~calc("*IN63", "ANDEQ", "'0'"))
  R~append(em~calc("SNUM", "CHAIN", pfRec, "", "", "", "49"))
  R~append(em~calc("*IN49", "IFEQ", "'0'"))
  R~append(em~calc("DADD", "ANDNE", "0"))
  R~append(em~calc("DADD", "DIV", "10000", "DY", 4, 0))
  R~append(em~calc("", "MVR", "", "DMD", 4, 0))
  R~append(em~calc("DMD", "DIV", "100", "DM", 2, 0))
  R~append(em~calc("", "MVR", "", "DN", 7, 0))
  R~append(em~calc("", "MOVE", "DY", "DWY", 4))
  R~append(em~calc("", "MOVE", "DM", "DWM", 2))
  R~append(em~calc("", "MOVE", "DN", "DWD", 2))
  R~append(em~calc("", "MOVEL", "DWY", "ADDX"))
  R~append(em~calc("", "CAT", "'-':0", "ADDX"))
  R~append(em~calc("", "CAT", "DWM:0", "ADDX"))
  R~append(em~calc("", "CAT", "'-':0", "ADDX"))
  R~append(em~calc("", "CAT", "DWD:0", "ADDX"))
  R~append(em~calc("", "END", ""))
  R~append(em~calc("", "END", ""))

/* dev39: added on a day that is not today, the screen still says that day later */
::method addedSteps
  use arg T, lst, cols, program, addedRow
  T~append('/* dev39: the day it was added is kept, by the date of the job */')
  T~append('answer = w~send("F3")')
  T~append('ignore = w~send("CMDLINE=CHGJOB DATE(022828)")')
  T~append('ignore = w~send("CMDLINE=CALL' program'")')
  T~append('answer = w~send("'self~typed(lst, cols, lst~rows[1])'; F6")')
  T~append('n = number(w)')
  T~append('answer = w~send("F3")')
  T~append('d = .DateTime~today~standardDate')
  T~append('ignore = w~send("CMDLINE=CHGJOB DATE(" || d~substr(5, 4) || d~substr(3, 2) || ")")')
  T~append('ignore = w~send("CMDLINE=CALL' program'")')
  T~append('answer = w~send("SNUM=" || n || "; F5")')
  T~append('call check w~screen['addedRow']~pos("2028-02-28") > 0, "the screen says the day it was added, on a later day too", w')

/* dev35: close the record with the number: refused when it is closed or has open things */
::method closeCalc
  use arg R, em, key, pfRec, xRec, xOpen, xShut, hasKids, ups, calls, cols
  R~append("      * F"key": close the record with the number")
  R~append(em~calc("*IN"key~right(2, "0"), "IFEQ", "'1'"))
  R~append(em~calc("SNUM", "CHAIN", pfRec, "", "", "", "50"))
  R~append(em~calc("*IN50", "IFEQ", "'1'"))
  R~append(em~calc("", "SETON", "", "", "", "", "60"))
  R~append(em~calc("", "ELSE", ""))
  R~append(em~calc("DCLOS", "IFNE", "0"))
  R~append(em~calc("", "SETON", "", "", "", "", "16"))
  R~append(em~calc("", "ELSE", ""))
  closingActs = .false
  do one over calls
    if one~on \== "close" then iterate
    closingActs = .true
    self~callAction(R, em, one, cols, "")
  end
  /* dev37: when an action is refused the thing stays open */
  if closingActs then R~append(em~calc("PRC", "IFEQ", "0"))
  if hasKids then do
    R~append(em~calc("", "Z-ADD", "0", xOpen, 7, 0))
    R~append(em~calc("SNUM", "CHAIN", xRec, "", "", "", "56"))
    R~append(em~calc(xOpen, "IFGT", "0"))
    R~append(em~calc("", "SETON", "", "", "", "", "18"))
    R~append(em~calc("", "ELSE", ""))
    R~append(em~calc("*IN56", "IFEQ", "'0'"))
    R~append(em~calc("", "Z-ADD", "1", xShut, 1, 0))
    R~append(em~calc("", "UPDAT", xRec))
    R~append(em~calc("", "END", ""))
  end
  self~today(R, em)
  R~append(em~calc("", "Z-ADD", "TODAY", "DCLOS"))
  R~append(em~calc("", "UPDAT", pfRec))
  do up over ups
    self~countOwner(R, em, up, up~field, "SUB", .true, .true)
  end
  R~append(em~calc("", "SETON", "", "", "", "", "17"))
  if hasKids then R~append(em~calc("", "END", ""))
  if closingActs then R~append(em~calc("", "END", ""))
  R~append(em~calc("", "END", ""))
  R~append(em~calc("", "END", ""))
  R~append(em~calc("", "END", ""))

/* dev35: the day the record with the number was closed, as text; a closed one is not overdue */
::method closedCalc
  use arg R, em, pfRec, dueing
  R~append(em~calc("", "MOVE", "*BLANKS", "CLOSX", 10))
  R~append(em~calc("SNUM", "IFGT", "0"))
  R~append(em~calc("*IN60", "ANDEQ", "'0'"))
  R~append(em~calc("*IN63", "ANDEQ", "'0'"))
  R~append(em~calc("SNUM", "CHAIN", pfRec, "", "", "", "49"))
  R~append(em~calc("*IN49", "IFEQ", "'0'"))
  R~append(em~calc("DCLOS", "ANDNE", "0"))
  if dueing then R~append(em~calc("", "Z-ADD", "0", "DLATE"))
  R~append(em~calc("DCLOS", "DIV", "10000", "DY", 4, 0))
  R~append(em~calc("", "MVR", "", "DMD", 4, 0))
  R~append(em~calc("DMD", "DIV", "100", "DM", 2, 0))
  R~append(em~calc("", "MVR", "", "DN", 7, 0))
  R~append(em~calc("", "MOVE", "DY", "DWY", 4))
  R~append(em~calc("", "MOVE", "DM", "DWM", 2))
  R~append(em~calc("", "MOVE", "DN", "DWD", 2))
  R~append(em~calc("", "MOVEL", "DWY", "CLOSX"))
  R~append(em~calc("", "CAT", "'-':0", "CLOSX"))
  R~append(em~calc("", "CAT", "DWM:0", "CLOSX"))
  R~append(em~calc("", "CAT", "'-':0", "CLOSX"))
  R~append(em~calc("", "CAT", "DWD:0", "CLOSX"))
  R~append(em~calc("", "END", ""))
  R~append(em~calc("", "END", ""))

/* dev35: a closed record stays, says when, and refuses a change, an action and a second close */
::method closeSteps
  use arg T, lst, cls, cols, acts, closeKey, closeRow, closedSaid
  shutSaid = "The" cls~name "with that number is closed"
  T~append('/* dev35: closing */')
  T~append('answer = w~send("'self~typed(lst, cols, lst~rows[1])'; F6")')
  T~append('n = number(w)')
  T~append('answer = w~send("SNUM=" || n || "; F'closeKey'")')
  T~append('call check said(w, "'closedSaid'"), "a' cls~name 'is closed", w')
  if closeRow > 0 then T~append('call check w~screen['closeRow']~pos(.DateTime~today~isoDate~left(10)) > 0, "the screen says when it was closed", w')
  T~append('answer = w~send("SNUM=" || n || "; F'closeKey'")')
  T~append('call check said(w, "'shutSaid'"), "a closed' cls~name 'is not closed again", w')
  if self~has(lst, "change") then do
    T~append('answer = w~send("SNUM=" || n || "; F10")')
    T~append('call check said(w, "'shutSaid'"), "a closed' cls~name 'is not changed", w')
  end
  do entry over acts
    T~append('answer = w~send("SNUM=" || n || "; F'entry~fkey'")')
    T~append('call check said(w, "'shutSaid'"), "'entry~act~name 'is refused on a closed' cls~name'", w')
  end
  if lst~hideClosed then do
    T~append('answer = w~send("SNUM=0; F8")')
    T~append('first = number(w)')
    T~append('seen = 0')
    T~append('do 60 until number(w) == first')
    T~append('  if number(w) = n then seen = 1')
    T~append('  answer = w~send("F8")')
    T~append('end')
    T~append('call check seen = 0, "F8 passes over a closed' cls~name'", w')
  end

::method capital
  use arg text
  return text~left(1)~upper || text~substr(2)

::method markSteps
  use arg T, c, lst, cols, acts, names, marks, done
  if marks~items == 0 | \self~has(lst, "add") then return
  do pair over marks
    col = pair[1]
    if col~given | col~row == 0 then iterate
    do entry over acts
      send = .nil
      do e over entry~act~effects
        if e~field \== col~f~name | send \== .nil then iterate
        if e~dir == "set" & pair[2] \== "over" & pair[2] \== "under" then do
          if c~choices~hasIndex(e~field) then do
            if c~choices[e~field][pair[3]]~lower == e~value~lower then send = ""
          end
          else if e~value == pair[3] then send = ""
        end
        if e~dir == "up" & pair[2] == "over" & entry~arg \== "" then do
          if names[entry~arg]~row > 0 then send = names[entry~arg]~short"="pair[3] + 1"; "
        end
      end
      if send == .nil then iterate
      T~append('answer = w~send("'self~typed(lst, cols, lst~rows[1])'; F6")')
      T~append('n = number(w)')
      T~append('answer = w~send("SNUM=" || n || "; ' send'F'entry~fkey'")')
      T~append('if said(w, "'done'") then do')
      T~append('  answer = w~send("SNUM=" || n || "; F5")')
      T~append('  call check w~screen[2]~pos("** MARKED **") > 0, "'entry~act~name 'brings the mark", w')
      T~append('end')
      leave
    end
  end
  T~append('/* dev32: the mark of each record says what its values say */')
  T~append('answer = w~send("SNUM=0; F8")')
  T~append('first = number(w)')
  T~append('do 50 until number(w) == first')
  test = ""
  do pair over marks
    col = pair[1]
    if col~row == 0 then return
    sign = "="
    if pair[2] == "over" then sign = ">"
    if pair[2] == "under" then sign = "<"
    if test \== "" then test = test "|"
    test = test "shown(w," col~row"," col~col") + 0" sign pair[3]
  end
  T~append('  call check (w~screen[2]~pos("** MARKED **") > 0) = ('test~strip'), "the mark of record" number(w) "says what it holds", w')
  T~append('  answer = w~send("F8")')
  T~append('end')

::method column
  use arg cols, name
  do col over cols
    if col~f~name == name then return col
  end
  return .nil

/* dev27: what changes by itself, on the fields of the record before it is written */
::method listSettle
  use arg R, em, lst, cls, cols
  if cls~autos~items == 0 then return
  byName = .directory~new
  do col over cols
    byName[col~f~name] = col~name
  end
  do cls~autos~items
    do a over cls~autos
      if \byName~hasIndex(a~field) | \byName~hasIndex(a~target) then do
        said = "list of" lst~plural": a change by itself of '"a~target"' is not in the list program: the record does not hold both values."
        if \em~notes~hasItem(said) then em~notes~append(said)
        iterate
      end
      compare = "IFEQ"
      if a~op == "over" then compare = "IFGT"
      if a~op == "under" then compare = "IFLT"
      R~append(em~calc(byName[a~field], compare, a~value))
      R~append(em~calc("", "Z-ADD", a~tvalue, byName[a~target]))
      R~append(em~calc("", "END", ""))
    end
  end

::method pfField
  use arg name, length, decimals
  line = "     A" || " "~copies(12) || name~left(10) || " " || length~right(5)
  if decimals == "" then return line"A"
  return line"S" || decimals~right(2)

/* the values of a row, as they are typed into the screen */
::method typed
  expose ownTail
  use arg lst, cols, values
  out = ""
  sep = ""
  i = 0
  do col over cols
    if \col~given then iterate
    i = i + 1
    if col~row == 0 then iterate
    out = out || sep || col~name"="values[i]
    sep = "; "
  end
  return out || ownTail

::requires "Plan42SignIn.cls"
::requires "Plan42Views.cls"

/* dev54: a test that puts a thing above its owner in the state that a rule wants */
::routine P42Stood
  use strict arg lines, language
  used = .false
  do line over lines
    if line~pos("stood(") > 0 then used = .true
  end
  if \used then return lines
  out = .array~new
  done = .false
  do line over lines
    if \done & ((language == "python" & line == "checks = 0") | (language == "rexx" & (line~abbrev("::routine ") | line~abbrev("::requires ")))) then do
      done = .true
      if language == "python" then out~appendAll(.array~of("", "def stood(listed, table, number, **values):", '    """The test puts a thing in the state that a rule wants; its number."""', "    for field, value in values.items():", '        listed._run("UPDATE " + table + " SET " + field + " = ? WHERE number = ?", (value, number))', "    return number", "", ""))
      else out~appendAll(.array~of("/* the test puts a thing in the state that a rule wants; its number */", "::routine stood", "  use arg listed, number", "  do i = 3 to arg() by 2", '    listed~get(number)~sendWith(arg(i)"=", .array~of(arg(i + 1)))', "  end", "  return number", ""))
    end
    out~append(line)
  end
  return out

/* words that can name no file: "from class import *" is no Python */
::routine P42Keywords public
  return "False None True and as assert async await break class continue def del elif else except finally for from global if import in is lambda nonlocal not or pass raise return try while with yield check refused print"

/* words of Python, of the derived code, and of SQL as MySQL 8 and sqlite3 have it:
   a value of that name is kept with a line under it, in both */
::routine P42PythonWords public
  return "number owner old False None True and as assert async await break class continue def del elif else except finally for" ,
    "from global if import in is lambda nonlocal not or pass raise return try while with yield self len" ,
    "str abs min max int float print check refused add all alter analyze asc before between both by call" ,
    "cascade case change character column condition constraint convert create cross cube cursor database" ,
    "databases dec decimal declare default delayed delete desc describe distinct div double drop dual each" ,
    "elseif empty enclosed escaped exists exit explain fetch force foreign fulltext function generated get" ,
    "grant group grouping groups having ignore index infile inner inout insert integer intersect interval" ,
    "into iterate join key keys kill lag lateral lead leading leave left like limit linear lines load" ,
    "localtime lock long loop match mod modifies natural null numeric of on optimize option optionally" ,
    "order out outer outfile over partition precision primary procedure purge range rank read reads real" ,
    "recursive references regexp release rename repeat replace require restrict revoke right row rows" ,
    "schema schemas select sensitive separator set show signal smallint spatial specific sql starting" ,
    "system table terminated then tinyint to trailing trigger undo union unique unlock unsigned update" ,
    "usage use using values varying virtual when where which window write xor zerofill" ,
    /* dev60: the rest of the reserved words of MySQL 8.4; a value "current date" read the day of today in sqlite3 */ ,
    "accessible asensitive bigint binary blob char collate cume_dist current_date current_time" ,
    "current_timestamp current_user day_hour day_microsecond day_minute day_second dense_rank" ,
    "deterministic distinctrow false first_value float4 float8 high_priority hour_microsecond" ,
    "hour_minute hour_second insensitive int1 int2 int3 int4 int8 io_after_gtids io_before_gtids" ,
    "json_table last_value localtimestamp longblob longtext low_priority manual maxvalue mediumblob" ,
    "mediumint mediumtext middleint minute_microsecond minute_second no_write_to_binlog nth_value" ,
    "ntile optimizer_costs parallel percent_rank qualify read_write resignal rlike row_number" ,
    "second_microsecond sqlexception sqlstate sqlwarning sql_big_result sql_calc_found_rows" ,
    "sql_small_result ssl stored straight_join tablesample tinyblob tinytext true utc_date utc_time" ,
    "utc_timestamp varbinary varchar varcharacter year_month autoincrement commit deferrable escape" ,
    "isnull notnull nothing returning transaction"

::routine P42Snake
  use strict arg name
  out = name~translate("_", " -")
  /* as the python emitter names the column */
  if P42PythonWords()~wordPos(out) > 0 then return out"_"
  return out

::routine P42Camel
  use strict arg name
  out = name~word(1)
  do i = 2 to name~words
    out = out || name~word(i)~left(1)~upper || name~word(i)~substr(2)
  end
  if P42RexxWords()~wordPos(out) > 0 then return out"_"
  return out

/* words of ooRexx, and the names that a derived list keeps its own things under */
::routine P42RexxWords public
  return "do end if then else select when otherwise call say return exit parse use expose signal loop leave iterate nop raise drop self super forward guard reply arg" ,
    "number next old things stamps said clock owner owners holders copy init uninit unknown"
